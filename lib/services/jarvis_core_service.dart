import 'package:flutter/foundation.dart';

import 'conversational_memory_service.dart';
import 'personality_service.dart';
import 'hermes_evolution_service.dart';

enum JarvisIntent { greeting, remember, recall, status, plan, unknown }

enum JarvisPriority { low, normal, high, urgent }

class JarvisDecision {
  final JarvisIntent intent;
  final JarvisPriority priority;
  final double confidence;
  final String response;
  final String reason;
  final bool requiresConfirmation;

  const JarvisDecision({
    required this.intent,
    required this.priority,
    required this.confidence,
    required this.response,
    required this.reason,
    this.requiresConfirmation = false,
  });
}

class JarvisCoreService extends ChangeNotifier {
  JarvisCoreService._();

  static final JarvisCoreService instance = JarvisCoreService._();

  final ConversationalMemoryService _memory =
      ConversationalMemoryService.instance;

  final PersonalityService _personality = PersonalityService.instance;

  final HermesEvolutionService _hermes = HermesEvolutionService.instance;

  Future<void>? _initialization;
  bool _initialized = false;
  int _processedCommands = 0;

  bool get isInitialized => _initialized;
  int get processedCommands => _processedCommands;

  Future<void> init() {
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    await Future.wait([_memory.init(), _personality.init(), _hermes.init()]);

    _initialized = true;
    notifyListeners();
  }

  String _normalize(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceFirst(
          RegExp(r'^(hey\s+jarvis|heyjarvis|jarvis)[\s,!.:;?-]*'),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  JarvisPriority _detectPriority(String text) {
    if (text.contains('acil') ||
        text.contains('çok önemli') ||
        text.contains('hemen şimdi')) {
      return JarvisPriority.urgent;
    }

    if (text.contains('önemli') || text.contains('öncelikli')) {
      return JarvisPriority.high;
    }

    if (text.contains('sonra') || text.contains('vaktim olunca')) {
      return JarvisPriority.low;
    }

    return JarvisPriority.normal;
  }

  String _extractMemory(String text) {
    const triggers = [
      'aklında tut',
      'bunu hatırla',
      'hatırla',
      'unutma',
      'hafızana kaydet',
      'hafızana yaz',
      'kaydet',
    ];

    for (final trigger in triggers) {
      final index = text.indexOf(trigger);

      if (index >= 0) {
        return text
            .substring(index + trigger.length)
            .replaceFirst(RegExp(r'^[\s:,.!?]+'), '')
            .trim();
      }
    }

    return '';
  }

  Future<JarvisDecision> process(String input) async {
    await init();

    final text = _normalize(input);
    _processedCommands++;

    if (text.isEmpty &&
        RegExp(
          r'^(hey\s+jarvis|heyjarvis|jarvis)[.!?\s]*$',
          caseSensitive: false,
        ).hasMatch(input.trim())) {
      return JarvisDecision(
        intent: JarvisIntent.greeting,
        priority: JarvisPriority.normal,
        confidence: 0.99,
        response: 'Buradayım. Seni dinliyorum.',
        reason: 'JARVIS uyandırma komutu algılandı',
      );
    }

    if (text.isEmpty) {
      return const JarvisDecision(
        intent: JarvisIntent.unknown,
        priority: JarvisPriority.normal,
        confidence: 0,
        response: 'Komut alamadım. Tekrar söyleyebilirsin.',
        reason: 'Boş giriş',
      );
    }

    final priority = _detectPriority(text);

    if ([
      'merhaba',
      'selam',
      'günaydın',
      'iyi akşamlar',
      'iyi geceler',
      'naber',
    ].any(text.startsWith)) {
      return JarvisDecision(
        intent: JarvisIntent.greeting,
        priority: priority,
        confidence: 0.98,
        response: 'Merhaba. Seni dinliyorum.',
        reason: 'Türkçe selamlama algılandı',
      );
    }

    if ([
      'ne hatırlıyorsun',
      'beni tanıyor musun',
      'hafızanda ne var',
      'hafızanı göster',
    ].any(text.contains)) {
      final context = _memory.buildMemoryContext();

      return JarvisDecision(
        intent: JarvisIntent.recall,
        priority: priority,
        confidence: 0.96,
        response: context.trim().isEmpty
            ? 'Henüz kayıtlı bir anım bulunmuyor.'
            : context,
        reason: 'Hafıza sorgusu algılandı',
      );
    }

    if ([
      'hatırla',
      'aklında tut',
      'unutma',
      'hafızana kaydet',
      'hafızana yaz',
      'kaydet',
    ].any(text.contains)) {
      final fact = _extractMemory(text);

      if (fact.isEmpty) {
        return JarvisDecision(
          intent: JarvisIntent.remember,
          priority: priority,
          confidence: 0.75,
          response: 'Kaydetmemi istediğin bilgiyi de söyle.',
          reason: 'Hafıza komutu algılandı ancak bilgi eksik',
        );
      }

      await _memory.addFact(fact, category: 'personal');

      return JarvisDecision(
        intent: JarvisIntent.remember,
        priority: priority,
        confidence: 0.99,
        response: 'Bilgiyi hafızama kaydettim.',
        reason: 'Bilgi yerel hafızaya kaydedildi',
      );
    }

    if ([
      'sistem durumu',
      'jarvis durumu',
      'durum raporu',
      'sistem nasıl',
    ].any(text.contains)) {
      return JarvisDecision(
        intent: JarvisIntent.status,
        priority: priority,
        confidence: 0.95,
        response:
            'JARVIS çekirdeği aktif. '
            'İşlenen komut: $_processedCommands. '
            'Kayıtlı hafıza: ${_memory.facts.length}.',
        reason: 'Sistem durumu sorgulandı',
      );
    }

    if ([
      'nasıl yaparım',
      'adım adım',
      'planla',
      'bir plan oluştur',
    ].any(text.contains)) {
      return JarvisDecision(
        intent: JarvisIntent.plan,
        priority: priority,
        confidence: 0.82,
        response:
            'Planlama isteğini algıladım. '
            'Hedefini ve ulaşmak istediğin sonucu belirt.',
        reason: 'Planlama isteği algılandı',
      );
    }

    return JarvisDecision(
      intent: JarvisIntent.unknown,
      priority: priority,
      confidence: 0.35,
      response:
          'Komutunu analiz ettim ancak henüz bu isteği '
          'çevrimdışı olarak çözecek bir kuralım yok. '
          'Yeni yetenekler öğrenebilirim.',
      reason: 'Bilinen komut kalıplarıyla eşleşmedi',
    );
  }

  Future<String> respondOffline(String input) async {
    final decision = await process(input);
    return decision.response;
  }

  String buildSystemContext() {
    return [
      _personality.buildPersonaPrompt(),
      _hermes.buildHermesSystemContext(),
      _memory.buildMemoryContext(),
    ].where((part) => part.trim().isNotEmpty).join('\n\n');
  }

  Future<void> learnFromCorrection(String correction) async {
    await init();

    final value = correction.trim();

    if (value.isEmpty) return;

    await _memory.addFact('Kullanıcı düzeltmesi: $value', category: 'learning');

    notifyListeners();
  }
}
