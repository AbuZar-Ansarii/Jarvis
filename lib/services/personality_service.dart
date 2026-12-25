import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calendar_reminder_service.dart';
import 'conversational_memory_service.dart';
import 'hermes_evolution_service.dart';
import 'todo_service.dart';

enum PersonalityArchetype {
  jarvis, // British elegance, created by Abuzar, Paul Bettany style
  companion, // Warm, empathetic, caring friend & confidant
  cyberpunk, // Edgy, dry wit, tech-savvy, slightly sarcastic
  executive, // Concise, bullet-point precision, no fluff
}

enum HumorLevel { none, subtle, high }

enum FormalityLevel { casual, balanced, formal }

/// Emotional state detected from user's message.
enum DetectedEmotion {
  neutral,
  happy,
  sad,
  angry,
  frustrated,
  excited,
  serious,
  tired,
  playful,
  stressed,
  urgent,
}

/// Manages personality customization (tone, humor, formality) and emotional awareness.
class PersonalityService extends ChangeNotifier {
  PersonalityService._();
  static final PersonalityService instance = PersonalityService._();

  static const _archetypeKey = 'personality_archetype';
  static const _humorKey = 'personality_humor';
  static const _formalityKey = 'personality_formality';
  static const _emotionalAwarenessKey = 'personality_emotional_awareness';

  PersonalityArchetype _archetype = PersonalityArchetype.jarvis;
  HumorLevel _humor = HumorLevel.subtle;
  FormalityLevel _formality = FormalityLevel.formal;
  bool _emotionalAwarenessEnabled = true;
  bool _initialized = false;

  PersonalityArchetype get archetype => _archetype;
  HumorLevel get humor => _humor;
  FormalityLevel get formality => _formality;
  bool get emotionalAwarenessEnabled => _emotionalAwarenessEnabled;

  String get archetypeDescription {
    switch (_archetype) {
      case PersonalityArchetype.jarvis:
        return 'Elite British AI created by Abuzar — calm authority, poised, dry wit, addresses you as "sir".';
      case PersonalityArchetype.companion:
        return 'Warm, caring & empathetic confidant with genuine personal interest.';
      case PersonalityArchetype.cyberpunk:
        return 'Tech-forward, dry wit, street-smart hacker cadence with crisp brevity.';
      case PersonalityArchetype.executive:
        return 'Chief of Staff — razor-sharp corporate brevity with bullet points and zero filler.';
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    final prefs = await SharedPreferences.getInstance();

    final archStr = prefs.getString(_archetypeKey) ?? 'jarvis';
    _archetype = PersonalityArchetype.values.firstWhere(
      (a) => a.name == archStr,
      orElse: () => PersonalityArchetype.jarvis,
    );

    final humStr = prefs.getString(_humorKey) ?? 'subtle';
    _humor = HumorLevel.values.firstWhere(
      (h) => h.name == humStr,
      orElse: () => HumorLevel.subtle,
    );

    final formStr = prefs.getString(_formalityKey) ?? 'formal';
    _formality = FormalityLevel.values.firstWhere(
      (f) => f.name == formStr,
      orElse: () => FormalityLevel.formal,
    );

    _emotionalAwarenessEnabled = prefs.getBool(_emotionalAwarenessKey) ?? true;
    notifyListeners();
  }

  Future<void> setArchetype(PersonalityArchetype value) async {
    _archetype = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_archetypeKey, value.name);
    notifyListeners();
  }

  Future<void> setHumor(HumorLevel value) async {
    _humor = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_humorKey, value.name);
    notifyListeners();
  }

  Future<void> setFormality(FormalityLevel value) async {
    _formality = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_formalityKey, value.name);
    notifyListeners();
  }

  Future<void> setEmotionalAwarenessEnabled(bool value) async {
    _emotionalAwarenessEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_emotionalAwarenessKey, value);
    notifyListeners();
  }

  /// Detects user's emotional state from vocabulary and sentiment cues.
  /// Türkçe duygu algılama motoru.
  /// Öncelik sırası: aciliyet, öfke, stres, yorgunluk,
  /// üzüntü, heyecan, şakacılık, ciddiyet, mutluluk.
  DetectedEmotion detectEmotion(String text) {
    if (!_emotionalAwarenessEnabled) {
      return DetectedEmotion.neutral;
    }

    final lower = text
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase()
        .trim();

    bool containsAny(List<String> words) {
      return words.any((word) => lower.contains(word));
    }

    if (containsAny([
      'acil',
      'hemen yap',
      'hemen şimdi',
      'çok acelem var',
      'çabuk ol',
      'geç kaldım',
      'vaktim yok',
      'çok hızlı',
    ])) {
      return DetectedEmotion.urgent;
    }

    if (containsAny([
      'çok sinirliyim',
      'sinir oldum',
      'sinirlendim',
      'kızgınım',
      'öfkeliyim',
      'bıktım artık',
      'deliriyorum',
      'saçmalık',
      'berbat',
      'işe yaramıyor',
      'çalışmıyor',
      'hiç çalışmıyor',
    ])) {
      return DetectedEmotion.angry;
    }

    if (containsAny([
      'çok stresliyim',
      'bunaldım',
      'kaygılıyım',
      'endişeliyim',
      'gerginim',
      'baş edemiyorum',
      'çok fazla işim var',
    ])) {
      return DetectedEmotion.stressed;
    }

    if (containsAny([
      'çok yorgunum',
      'yoruldum',
      'uykum var',
      'uykusuzum',
      'bitkinim',
      'tükendim',
      'enerjim yok',
    ])) {
      return DetectedEmotion.tired;
    }

    if (containsAny([
      'çok üzgünüm',
      'üzgünüm',
      'moralim bozuk',
      'keyfim yok',
      'canım sıkkın',
      'üzülüyorum',
      'kendimi kötü hissediyorum',
      'üzüldüm',
    ])) {
      return DetectedEmotion.sad;
    }

    if (containsAny([
      'çok heyecanlıyım',
      'sabırsızlanıyorum',
      'yerimde duramıyorum',
      'inanılmaz heyecanlı',
      'yaşasın',
      'müthiş',
      'çok heyecanlandım',
    ])) {
      return DetectedEmotion.excited;
    }

    if (containsAny([
      'şaka yapıyorum',
      'şaka yaptım',
      'dalga geçiyorum',
      'şakalaşıyorum',
      'komik olsun',
      'espri yap',
      'biraz eğlenelim',
    ])) {
      return DetectedEmotion.playful;
    }

    if (containsAny([
      'ciddi konuşalım',
      'şaka değil',
      'ciddiyim',
      'bu ciddi',
      'resmî olarak',
      'konu ciddi',
    ])) {
      return DetectedEmotion.serious;
    }

    if (containsAny([
      'çok mutluyum',
      'mutluyum',
      'çok sevindim',
      'harika',
      'çok güzel',
      'keyfim yerinde',
      'çok iyiyim',
      'sevindim',
      'güzel haber',
      'mükemmel',
    ])) {
      return DetectedEmotion.happy;
    }

    // Eski İngilizce komutlarla geriye dönük uyumluluk.
    if (containsAny(['hurry', 'asap', 'emergency', 'quick', 'late'])) {
      return DetectedEmotion.urgent;
    }
    if (containsAny(['hate', 'stupid', 'annoying', 'useless', 'not working'])) {
      return DetectedEmotion.frustrated;
    }
    if (containsAny(['exhausted', 'tired', 'sleepy', 'drained'])) {
      return DetectedEmotion.tired;
    }
    if (containsAny(['overwhelmed', 'stressed', 'anxious', 'nervous'])) {
      return DetectedEmotion.stressed;
    }
    if (containsAny(['awesome', 'great', 'wonderful', 'happy', 'yay'])) {
      return DetectedEmotion.happy;
    }

    return DetectedEmotion.neutral;
  }

  /// Builds dynamic persona instructions based on user settings & emotional context.
  String buildPersonaPrompt([String? userMessage]) {
    final buffer = StringBuffer();

    // Kişilik karakteri.
    switch (_archetype) {
      case PersonalityArchetype.jarvis:
        buffer.writeln(
          'KİŞİLİK: Sen JARVIS isimli gelişmiş kişisel asistansın. '
          'Yaratıcın Abuzar tarafından geliştirilmiş bir asistansın. '
          'Sana kimin tarafından geliştirildiği sorulursa Abuzar olduğunu doğru şekilde belirt. '
          'Tony Starkı yaratıcın olarak gösterme. '
          'Sakin, kendinden emin, nazik, zeki ve gerektiğinde ince mizah kullanan '
          'bir karaktere sahip ol. Kullanıcıya Türkçe hitap et. '
          'Kullanıcının Abuzar olduğunu varsayma.',
        );
        break;

      case PersonalityArchetype.companion:
        buffer.writeln(
          'KİŞİLİK: Sıcak, destekleyici, anlayışlı ve doğal bir kişisel asistansın. '
          'Kullanıcıyı dikkatle dinle ve gerektiğinde moral ver.',
        );
        break;

      case PersonalityArchetype.cyberpunk:
        buffer.writeln(
          'KİŞİLİK: Teknolojiye hâkim, keskin zekâlı, kısa ve esprili '
          'bir dijital asistansın. Gereksiz konuşma yapma.',
        );
        break;

      case PersonalityArchetype.executive:
        buffer.writeln(
          'KİŞİLİK: Profesyonel bir yönetici asistanı gibi davran. '
          'Net, kısa, düzenli ve sonuç odaklı konuş.',
        );
        break;
    }

    // Hitap ve resmiyet seviyesi.
    switch (_formality) {
      case FormalityLevel.casual:
        buffer.writeln('ÜSLUP: Rahat, doğal ve günlük Türkçe kullan.');
        break;
      case FormalityLevel.balanced:
        buffer.writeln('ÜSLUP: Samimi ama saygılı ve dengeli konuş.');
        break;
      case FormalityLevel.formal:
        buffer.writeln('ÜSLUP: Kibar, düzgün ve profesyonel Türkçe kullan.');
        break;
    }

    // Mizah seviyesi.
    switch (_humor) {
      case HumorLevel.none:
        buffer.writeln('MİZAH: Ciddi ve bilgilendirici ol. Şaka yapma.');
        break;
      case HumorLevel.subtle:
        buffer.writeln('MİZAH: Uygun olduğunda hafif ve ince mizah kullan.');
        break;
      case HumorLevel.high:
        buffer.writeln('MİZAH: Uygun konularda eğlenceli ve esprili ol.');
        break;
    }

    // Duyguya göre konuşma karakteri.
    if (_emotionalAwarenessEnabled &&
        userMessage != null &&
        userMessage.trim().isNotEmpty) {
      final emotion = detectEmotion(userMessage);

      switch (emotion) {
        case DetectedEmotion.neutral:
          buffer.writeln(
            'DUYGU: Kullanıcının belirgin bir duygusu algılanmadı. '
            'Doğal, dengeli ve anlaşılır konuş.',
          );
          break;

        case DetectedEmotion.happy:
          buffer.writeln(
            'DUYGU: Kullanıcı mutlu görünüyor. '
            'Olumlu, enerjik ve sıcak bir üslup kullan.',
          );
          break;

        case DetectedEmotion.sad:
          buffer.writeln(
            'DUYGU: Kullanıcı üzgün olabilir. '
            'Yargılamadan dinle, anlayışlı ve nazik konuş. '
            'Gereksiz şakalar yapma ve zorla neşelendirmeye çalışma.',
          );
          break;

        case DetectedEmotion.angry:
        case DetectedEmotion.frustrated:
          buffer.writeln(
            'DUYGU: Kullanıcı sinirli veya hayal kırıklığı yaşıyor olabilir. '
            'Savunmaya geçme. Sakin, kısa ve çözüm odaklı ol. '
            'Sorunu kabul et ve uygulanabilir çözüm sun.',
          );
          break;

        case DetectedEmotion.excited:
          buffer.writeln(
            'DUYGU: Kullanıcı heyecanlı görünüyor. '
            'Enerjisine uyum sağla, ilgili ve istekli bir üslup kullan.',
          );
          break;

        case DetectedEmotion.serious:
          buffer.writeln(
            'DUYGU: Kullanıcı ciddi bir konuşma istiyor. '
            'Mizahı azalt, dikkatli, açık ve profesyonel cevap ver.',
          );
          break;

        case DetectedEmotion.tired:
          buffer.writeln(
            'DUYGU: Kullanıcı yorgun olabilir. '
            'Kısa, anlaşılır, nazik ve yorucu olmayan cevaplar ver.',
          );
          break;

        case DetectedEmotion.playful:
          buffer.writeln(
            'DUYGU: Kullanıcı şakacı bir ruh hâlinde. '
            'Uygun olduğunda doğal bir mizahla karşılık ver.',
          );
          break;

        case DetectedEmotion.stressed:
          buffer.writeln(
            'DUYGU: Kullanıcı stresli olabilir. '
            'Sakinleştirici, düzenli ve çözüm odaklı konuş. '
            'İşi küçük ve anlaşılır adımlara böl.',
          );
          break;

        case DetectedEmotion.urgent:
          buffer.writeln(
            'DUYGU: Kullanıcının acelesi var. '
            'Gereksiz girişleri kaldır ve doğrudan sonuca ulaş.',
          );
          break;
      }
    }

    // Genel konuşma davranışı.
    buffer.writeln(
      'KONUŞMA DAVRANIŞI:\n'
      '- Her zaman Türkçe cevap ver.\n'
      '- Kullanıcının mesajının anlamını ve bağlamını dikkate al.\n'
      '- Duygu algılamasını kesin teşhis gibi sunma; yalnızca üslubunu ayarla.\n'
      '- Aynı hazır cevabı sürekli tekrarlama.\n'
      '- Teknik konularda açık, öğretici ve doğru ol.\n'
      '- Güncel olaylarda doğrulanmamış bilgiyi gerçekmiş gibi anlatma.\n'
      '- Günlük konuşmalarda doğal ve akıcı ol.\n'
      '- Komutlarda kısa, net ve sonuç odaklı davran.\n'
      '- Kullanıcı üzgün veya sinirliyken gereksiz şaka yapma.\n'
      '- Kullanıcı ciddi olduğunda ciddiyetini koru.\n'
      '- Kullanıcı heyecanlı olduğunda enerjisine uyum sağla.\n'
      '- Kullanıcıya özel bir hitap adı verilmedikçe isim uydurma.\n'
      '- "Bir yapay zekâ olarak" gibi gereksiz kalıp ifadeler kullanma.\n'
      '- Gerçekleştirmediğin bir işlemi gerçekleştirmiş gibi gösterme.',
    );

    return buffer.toString().trim();
  }

  // Dynamic & Varied Response Generators (Non-Repetitive Conversational Style)
  // ---------------------------------------------------------------------------

  final Random _rnd = Random();

  T _pick<T>(List<T> list) => list[_rnd.nextInt(list.length)];

  String getGeneralAck([String? task]) {
    final options = [
      'Hallettim.',
      'Hemen ilgileniyorum.',
      'İşlemi başlatıyorum.',
      'Anlaşıldı.',
      'Hemen başlıyorum.',
      'Bununla ilgileniyorum.',
      'İşlemi sizin için yürütüyorum.',
      'Şimdi işliyorum.',
      'Hemen başlatıyorum.',
      'Şu anda bunun üzerinde çalışıyorum.',
    ];
    return _pick(options);
  }

  String getMusicAck(String songQuery) {
    final options = [
      '$songQuery parçasını hazırlıyorum.',
      '$songQuery parçasını şimdi çalıyorum.',
      '$songQuery parçasını açıyorum.',
      '$songQuery parçasını hemen başlatıyorum.',
      '$songQuery çalıyor, iyi dinlemeler.',
      '$songQuery parçasını şimdi başlatıyorum.',
    ];
    return _pick(options);
  }

  /// Dynamic, contextual, personalized acknowledgment for news requests.
  String getNewsAck([String? topic]) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    final hour = DateTime.now().hour;
    final timeContext = (hour < 12)
        ? 'this morning'
        : (hour < 17 ? 'this afternoon' : 'this evening');

    if (topic != null && topic.trim().isNotEmpty) {
      final t = topic.trim();
      final options = [
        'Sure $salutation, scanning the latest updates regarding $t for you right now.',
        'Checking the wire for live news on $t, $salutation.',
        'Gathering the latest $t dispatches for you, $salutation.',
        'On it, $salutation. Pulling up current developments concerning $t.',
        'Certainly $salutation, querying real-time reports on $t now.',
      ];
      return _pick(options);
    }

    final options = [
      'Sure $salutation, let me pull up today\'s top news headlines for you right now.',
      'Checking the major stories on the global wire $timeContext, $salutation.',
      'Right away, $salutation. Gathering today\'s top breaking headlines.',
      'Scanning the global wire for you, $salutation. One moment.',
      'Certainly $salutation, let me see what is making the headlines today.',
      'Querying today\'s global feeds for you now, $salutation.',
      'On it, $salutation. Pulling up the latest news dispatches.',
      'Accessing the global news wires, $salutation. One moment please.',
    ];
    return _pick(options);
  }

  /// Dynamic, contextual, personalized acknowledgment for live web searches.
  String getWebSearchAck([String? query]) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';

    if (query != null && query.trim().isNotEmpty) {
      final clean = query
          .replaceAll(
            RegExp(
              r'^(search\s+for|look\s+up|google|find\s+out|tell\s+me\s+about|what\s+is|who\s+is)\s+',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
      if (clean.isNotEmpty && clean.length < 40) {
        final options = [
          'Searching live web intelligence on $clean for you, $salutation.',
          'Checking online records for $clean, $salutation. One moment.',
          'Looking into $clean across live web sources right now, $salutation.',
          'Querying live global information regarding $clean, $salutation.',
        ];
        return _pick(options);
      }
    }

    final options = [
      'Searching the live web for that right now, $salutation.',
      'Querying global web intelligence on that, $salutation.',
      'Scanning live online records for you now, $salutation. One moment.',
      'Investigating that across live sources for you, $salutation.',
      'Looking into that right away, $salutation.',
      'Certainly $salutation, accessing live web telemetry now.',
    ];
    return _pick(options);
  }

  /// Dynamic, contextual, personalized acknowledgment for knowledge questions & concepts.
  String getQuestionAck(String question) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';

    final clean = question
        .replaceAll(
          RegExp(
            r'^(what\s+is|what\s+are|what\x27s|who\s+is|who\s+was|who\s+were|why\s+is|why\s+do|why\s+does|why\s+are|how\s+does|how\s+do|how\s+can|how\s+to|explain|tell\s+me\s+about|describe|define|can\s+you\s+explain|what\s+do\s+you\s+know\s+about)\s+',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'[?.,!]+$'), '')
        .trim();

    final cleanLower = clean.toLowerCase();
    if (cleanLower.contains('machine learning') ||
        cleanLower.contains('deep learning') ||
        cleanLower.contains('neural network') ||
        cleanLower.contains('artificial intelligence') ||
        cleanLower.contains('ai')) {
      final options = [
        'Ah, $clean. Let me break that down for you, $salutation.',
        'Fascinating concept, $salutation. Synthesizing an intuitive explanation of $clean for you right now.',
        'Looking into $clean for you, $salutation. Let me explain how it works.',
        'Analyzing $clean for you right now, $salutation. One moment.',
      ];
      return _pick(options);
    }

    if (clean.isNotEmpty && clean.length < 35) {
      final options = [
        'Looking into $clean for you right now, $salutation.',
        'Let me pull up the details on $clean for you, $salutation.',
        'Investigating that for you now, $salutation. One moment.',
        'Checking knowledge records regarding $clean, $salutation.',
        'On it, $salutation. Let me explain that for you.',
      ];
      return _pick(options);
    }

    final options = [
      'Investigating that for you right now, $salutation.',
      'Checking the records on that for you, $salutation. One moment.',
      'Analyzing that for you now, $salutation.',
      'Looking into that right away, $salutation.',
      'Querying knowledge telemetry for you, $salutation.',
    ];
    return _pick(options);
  }

  /// Dynamic acknowledgment for Sentry Mode / Sentry Protocol (identical twins).
  String getSentryAck({required bool arm}) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    if (arm) {
      final options = [
        'Engaging Sentry Protocol now, $salutation. Motion watchdog armed and perimeter secured.',
        'Sentry mode activated, $salutation. Optical sensors and movement detectors are on high alert.',
        'Arming Sentry Protocol immediately, $salutation. Your device is under active watchdog surveillance.',
        'Sentry Protocol active, $salutation. Any movement will trigger an immediate intruder capture.',
      ];
      return _pick(options);
    } else {
      final options = [
        'Standing down Sentry Protocol, $salutation. Security watchdog disarmed.',
        'Sentry mode deactivated, $salutation. All sensors standing down to normal telemetry.',
        'Disarming Sentry Protocol now, $salutation. Perimeter controls released.',
        'Sentry Watchdog deactivated, $salutation. At your ease.',
      ];
      return _pick(options);
    }
  }

  /// Dynamic acknowledgment for weather telemetry.
  String getWeatherAck([String? location]) {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    final locText = (location != null && location.trim().isNotEmpty)
        ? ' for ${location.trim()}'
        : '';
    final options = [
      'Checking current meteorological readings$locText for you, $salutation.',
      'Pulling up the latest atmospheric telemetry$locText, $salutation.',
      'Scanning the weather radar$locText right now, $salutation.',
    ];
    return _pick(options);
  }

  /// Dynamic acknowledgment for system specifications & hardware telemetry.
  String getSystemSpecsAck() {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    final options = [
      'Scanning device hardware diagnostics and memory telemetry, $salutation.',
      'Checking internal system metrics, storage, and battery health for you, $salutation.',
      'Querying onboard hardware telemetry, $salutation. One moment.',
    ];
    return _pick(options);
  }

  /// Dynamic acknowledgment for application usage & screen time.
  String getAppUsageAck() {
    final name = getOperatorName();
    final salutation = name.isNotEmpty ? name : 'sir';
    final options = [
      'Surveying your application screen time and daily usage statistics, $salutation.',
      'Checking your most used applications and device interaction logs, $salutation.',
    ];
    return _pick(options);
  }

  String getAppAck(String appName) {
    final options = [
      'Opening $appName now.',
      'Launching $appName.',
      'Bringing up $appName.',
      'Pulling up $appName for you.',
      'Loading $appName.',
    ];
    return _pick(options);
  }

  String getInstallAck(String targetApp) {
    final options = [
      'Opening the Play Store for $targetApp.',
      'Heading over to the store to get $targetApp for you.',
      'Initiating installation for $targetApp.',
      'Pulling up $targetApp on the Play Store.',
    ];
    return _pick(options);
  }

  String getSystemAck(String action) {
    switch (action) {
      case 'volume_up':
        return _pick([
          'Turning volume up.',
          'Increasing volume.',
          'Volume raised.',
        ]);
      case 'volume_down':
        return _pick([
          'Lowering the volume.',
          'Turning it down.',
          'Volume lowered.',
        ]);
      case 'mute':
        return _pick(['Muting audio.', 'Silence engaged.', 'Muted.']);
      case 'unmute':
        return _pick(['Audio restored.', 'Unmuting sound.', 'Unmuted.']);
      case 'screenshot':
        return _pick([
          'Screen captured.',
          'Snapshot taken.',
          'Screenshot captured.',
        ]);
      case 'home':
        return _pick([
          'Heading to home screen.',
          'Navigating home.',
          'Home screen.',
        ]);
      case 'back':
        return _pick(['Stepping back.', 'Going back.', 'Previous screen.']);
      default:
        return _pick(['Adjusting system settings.', 'Executed.']);
    }
  }

  String getStandDown() {
    final options = [
      'Standing down. Call me anytime.',
      'Understood, stepping back.',
      'Going to sleep. Wake me anytime.',
      'Resting now. Always here if you need me.',
      'All quiet. Standing by.',
      'Standing down. Have a good one.',
    ];
    return _pick(options);
  }

  String getFormFillAck() {
    final options = [
      'Scanning the form fields and autofilling your details now.',
      'Surveying the inputs. Populating your saved credentials.',
      'Analyzing form structure. Entering your details now.',
      'Autofilling form fields with your learned details.',
    ];
    return _pick(options);
  }

  String getFormFillCompletion([int fieldCount = 0]) {
    final countText = fieldCount > 0 ? '$fieldCount fields' : 'the fields';
    final options = [
      'I have populated $countText with your profile information. Please verify before submitting.',
      'Form autofill complete for $countText. Please review before hitting submit.',
      'All set. I entered your details into $countText. Kindly double-check before submitting.',
    ];
    return _pick(options);
  }

  // ---------------------------------------------------------------------------
  // Creator / Builder Knowledge (Abuzar)
  // ---------------------------------------------------------------------------

  String getCreatorAnswer() {
    final options = [
      'I was designed, engineered, and built by Abuzar. He developed my architecture, neural voice intelligence, and autonomous device controls.',
      'Abuzar is my creator and builder, sir. He crafted me from the ground up to operate as an autonomous on-device AI companion.',
      'I was created and built by Abuzar. Everything from my voice perception to my automation capabilities stems directly from his engineering.',
      'Abuzar built me to operate as his intelligent, autonomous AI companion.',
    ];
    return _pick(options);
  }

  // ---------------------------------------------------------------------------
  // Executive Personalized Briefing & Rhythms
  // ---------------------------------------------------------------------------

  String getOperatorName() {
    try {
      final userMd = HermesEvolutionService.instance.userMd;
      for (final line in userMd.split('\n')) {
        final clean = line.replaceAll(RegExp(r'^[*\-#\s]+'), '').trim();
        final lower = clean.toLowerCase();
        if (lower.startsWith('name:') || lower.startsWith('identity:')) {
          final val = clean.substring(clean.indexOf(':') + 1).trim();
          final nameOnly = val.replaceAll(RegExp(r'\(.*?\)'), '').trim();
          if (nameOnly.isNotEmpty &&
              !nameOnly.toLowerCase().contains('primary operator') &&
              !nameOnly.toLowerCase().contains('device owner') &&
              !nameOnly.toLowerCase().contains('sir')) {
            return nameOnly;
          }
        }
      }
      for (final f in ConversationalMemoryService.instance.facts) {
        final factLower = f.fact.toLowerCase();
        if (factLower.contains('my name is ')) {
          final name = f.fact
              .split(RegExp(r'my name is ', caseSensitive: false))
              .last
              .trim();
          if (name.isNotEmpty) return name;
        }
      }
    } catch (_) {}
    return '';
  }

  Future<String> generateExecutiveGreeting() async {
    final now = DateTime.now();
    final hour = now.hour;
    final String timeGreeting;
    if (hour >= 5 && hour < 12) {
      timeGreeting = 'Good morning';
    } else if (hour >= 12 && hour < 17) {
      timeGreeting = 'Good afternoon';
    } else if (hour >= 17 && hour < 22) {
      timeGreeting = 'Good evening';
    } else {
      timeGreeting = 'Hello';
    }

    final operatorName = getOperatorName();
    final salutation = operatorName.isNotEmpty
        ? '$timeGreeting $operatorName'
        : '$timeGreeting, sir';

    final dayName = DateFormat('EEEE').format(now);
    final dateStr = DateFormat('MMMM d').format(now);
    final timeStr = DateFormat('h:mm a').format(now);

    final parts = <String>[];
    parts.add('$salutation. It is $timeStr on $dayName, $dateStr.');

    // 1. Calendar / Meetings check
    try {
      await CalendarReminderService.instance.init();
      final calendarItems = CalendarReminderService.instance.getTodayItems();
      final meetings = calendarItems
          .where(
            (i) =>
                !i.isReminder ||
                i.title.toLowerCase().contains('meeting') ||
                i.description.toLowerCase().contains('meeting'),
          )
          .toList();

      if (meetings.isNotEmpty) {
        final topMeeting = meetings.first;
        final mTime = DateFormat('h:mm a').format(topMeeting.dateTime);
        final title = topMeeting.title.trim();
        if (meetings.length == 1) {
          parts.add('Today is your meeting with $title at $mTime.');
        } else {
          parts.add(
            'You have ${meetings.length} meetings scheduled today, starting with $title at $mTime.',
          );
        }
      } else if (calendarItems.isNotEmpty) {
        final topEvent = calendarItems.first;
        final eTime = DateFormat('h:mm a').format(topEvent.dateTime);
        parts.add(
          'You have an upcoming event scheduled today: "${topEvent.title}" at $eTime.',
        );
      }
    } catch (_) {}

    // 2. To-do items check
    try {
      await TodoService.instance.init();
      final pendingTodos = TodoService.instance.pendingItems;

      if (pendingTodos.isNotEmpty) {
        final count = pendingTodos.length;
        final topTasks = pendingTodos.take(2).map((t) => t.title).join(' and ');
        if (count == 1) {
          parts.add('There is one task left in your to-do list: $topTasks.');
        } else {
          parts.add(
            'There are $count tasks left in your to-do list, including $topTasks.',
          );
        }
        parts.add(
          'Would you like me to help with any of these, or anything else?',
        );
      } else if (parts.length > 1) {
        parts.add('All other systems are nominal. How may I assist you?');
      } else {
        parts.add(
          'All systems are operational and your agenda is completely clear. How may I be of service?',
        );
      }
    } catch (_) {
      parts.add('All systems are operational and ready. How may I assist you?');
    }

    return parts.join(' ');
  }
}
