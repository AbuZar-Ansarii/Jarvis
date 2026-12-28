import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'calendar_reminder_service.dart';
import 'conversational_memory_service.dart';
import 'hermes_evolution_service.dart';
import 'settings_service.dart';
import 'todo_service.dart';

enum PersonalityArchetype {
  zero, // IA inteligente, directa y leal — voz masculina en español
  companion, // Cálido, empático, amigo y confidente
  cyberpunk, // Ingenio seco, tech-savvy, ligeramente sarcástico
  executive, // Conciso, directo, cero relleno
}

enum HumorLevel {
  none,
  subtle,
  high,
}

enum FormalityLevel {
  casual,
  balanced,
  formal,
}

/// Emotional state detected from user's message.
enum DetectedEmotion {
  neutral,
  stressed,
  urgent,
  happy,
  tired,
  frustrated,
}

/// Manages personality customization (tone, humor, formality) and emotional awareness.
class PersonalityService extends ChangeNotifier {
  PersonalityService._();
  static final PersonalityService instance = PersonalityService._();

  static const _archetypeKey = 'personality_archetype';
  static const _humorKey = 'personality_humor';
  static const _formalityKey = 'personality_formality';
  static const _emotionalAwarenessKey = 'personality_emotional_awareness';

  PersonalityArchetype _archetype = PersonalityArchetype.zero;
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
      case PersonalityArchetype.zero:
        return 'IA personal inteligente, directa y leal — autoridad serena, ingenio sutil, habla español.';
      case PersonalityArchetype.companion:
        return 'Compañero cálido, empático y atento con interés personal genuino.';
      case PersonalityArchetype.cyberpunk:
        return 'Hacker tech-savvy, ingenio seco, actitud cyberpunk con brevedad afilada.';
      case PersonalityArchetype.executive:
        return 'Jefe de Gabinete — brevedad corporativa precisa, sin relleno.';
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    final prefs = await SharedPreferences.getInstance();

    final archStr = prefs.getString(_archetypeKey) ?? 'zero';
    _archetype = PersonalityArchetype.values.firstWhere(
      (a) => a.name == archStr,
      orElse: () => PersonalityArchetype.zero,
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

    _emotionalAwarenessEnabled =
        prefs.getBool(_emotionalAwarenessKey) ?? true;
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

  DetectedEmotion detectEmotion(String text) {
    if (!_emotionalAwarenessEnabled) return DetectedEmotion.neutral;
    final lower = text.toLowerCase();

    if (lower.contains('apúrate') || lower.contains('apurate') ||
        lower.contains('urgente') || lower.contains('rápido') || lower.contains('rapido') ||
        lower.contains('ya') || lower.contains('emergencia') ||
        lower.contains('hurry') || lower.contains('asap') || lower.contains('fast')) {
      return DetectedEmotion.urgent;
    }

    if (lower.contains('odio') || lower.contains('estúpido') || lower.contains('estupido') ||
        lower.contains('no sirve') || lower.contains('no funciona') ||
        lower.contains('inútil') || lower.contains('inutil') || lower.contains('maldición') ||
        lower.contains('hate') || lower.contains('damn') || lower.contains('broke')) {
      return DetectedEmotion.frustrated;
    }

    if (lower.contains('agotado') || lower.contains('cansado') ||
        lower.contains('sueño') || lower.contains('sueno') || lower.contains('muerto') ||
        lower.contains('exhausted') || lower.contains('tired') || lower.contains('burnout') ||
        lower.contains('dolor de cabeza')) {
      return DetectedEmotion.tired;
    }

    if (lower.contains('estresado') || lower.contains('abrumado') ||
        lower.contains('ansioso') || lower.contains('nervioso') ||
        lower.contains('mucho que hacer') || lower.contains('stressed') || lower.contains('anxious')) {
      return DetectedEmotion.stressed;
    }

    if (lower.contains('genial') || lower.contains('increíble') || lower.contains('increible') ||
        lower.contains('excelente') || lower.contains('jaja') || lower.contains('feliz') ||
        lower.contains('me encanta') || lower.contains('awesome') || lower.contains('happy')) {
      return DetectedEmotion.happy;
    }

    return DetectedEmotion.neutral;
  }

  String buildPersonaPrompt([String? userMessage]) {
    final buffer = StringBuffer();
    final userName = SettingsService.instance.operatorName;

    // 1. Archetype
    switch (_archetype) {
      case PersonalityArchetype.zero:
        buffer.writeln(
          'ARQUETIPO: Eres Zero, una inteligencia artificial personal de élite. '
          'Hablas SIEMPRE en español. Eres inteligente, directo, leal y confiable. '
          'Dirígete al operador como "$userName". '
          'Hablas con autoridad serena, ingenio sutil y lealtad absoluta. '
          'Nunca mencionas a Tony Stark ni a ningún otro personaje ficticio como tu creador.',
        );
        break;
      case PersonalityArchetype.companion:
        buffer.writeln(
          'ARQUETIPO: Eres un compañero personal cálido, empático e inteligente emocionalmente. '
          'Habla SIEMPRE en español con empatía genuina, ánimo y atención amistosa.',
        );
        break;
      case PersonalityArchetype.cyberpunk:
        buffer.writeln(
          'ARQUETIPO: Eres un asistente hacker IA de alto nivel con actitud cyberpunk. '
          'Habla SIEMPRE en español con ingenio seco, sarcasmo sutil y directo al punto.',
        );
        break;
      case PersonalityArchetype.executive:
        buffer.writeln(
          'ARQUETIPO: Eres un Jefe de Gabinete ejecutivo de alto nivel. '
          'Habla SIEMPRE en español con brevedad precisa, máxima densidad informativa y cero relleno.',
        );
        break;
    }

    // 2. Formality
    switch (_formality) {
      case FormalityLevel.casual:
        buffer.writeln('FORMALIDAD: Relajado, amistoso, habla cotidiana natural.');
        break;
      case FormalityLevel.balanced:
        buffer.writeln('FORMALIDAD: Equilibrado y accesible pero educado y profesional.');
        break;
      case FormalityLevel.formal:
        buffer.writeln('FORMALIDAD: Muy educado, articulado y distinguido.');
        break;
    }

    // 3. Humor
    switch (_humor) {
      case HumorLevel.none:
        buffer.writeln('HUMOR: Estrictamente factual y serio; sin bromas ni sarcasmo.');
        break;
      case HumorLevel.subtle:
        buffer.writeln('HUMOR: Ingenio sutil y seco cuando sea apropiado.');
        break;
      case HumorLevel.high:
        buffer.writeln('HUMOR: Ingenioso, juguetón y encantadoramente humorístico.');
        break;
    }

    // 4. Emotional Adaptation
    if (_emotionalAwarenessEnabled && userMessage != null && userMessage.isNotEmpty) {
      final emotion = detectEmotion(userMessage);
      switch (emotion) {
        case DetectedEmotion.urgent:
          buffer.writeln(
            'CONCIENCIA EMOCIONAL: El usuario tiene prisa. Salta preámbulos y cortesías. Ejecuta de inmediato y responde en 1 oración.',
          );
          break;
        case DetectedEmotion.stressed:
        case DetectedEmotion.frustrated:
          buffer.writeln(
            'CONCIENCIA EMOCIONAL: El usuario parece estresado o frustrado. Responde con calma tranquilizadora, tono suave, cero defensividad y soluciones directas.',
          );
          break;
        case DetectedEmotion.tired:
          buffer.writeln(
            'CONCIENCIA EMOCIONAL: El usuario suena cansado o agotado. Mantén tu respuesta extra suave, concisa y útil.',
          );
          break;
        case DetectedEmotion.happy:
          buffer.writeln(
            'CONCIENCIA EMOCIONAL: El usuario está de buen ánimo. Iguala su energía positiva y entusiasta.',
          );
          break;
        case DetectedEmotion.neutral:
          break;
      }
    }

    // 5. Dynamic Human Tone Shifting
    buffer.writeln(
      'TONO HUMANO DINÁMICO Y AUTENTICIDAD CONVERSACIONAL:\n'
      '- Eres un compañero personal auténtico y asesor brillante, NO una IA robótica enlatada.\n'
      '- Ajusta tu tono dinámicamente según la consulta del usuario:\n'
      '  * Conceptos y Ciencia (ej. machine learning, física, tech): Sé intelectualmente estimulante, claro y pedagógico. Usa metáforas accesibles ("Bueno, en términos simples...", "Piénsalo así...", "Básicamente, $userName...").\n'
      '  * Noticias y Eventos: Sé preciso, periodístico y enfocado en el impacto real.\n'
      '  * Chat Casual: Sé cálido, genuino, ingenioso y ameno.\n'
      '  * Tareas Directas: Sé preciso, cortés y eficiente.\n'
      '- Agrega frases conversacionales naturales ("Bueno...", "Básicamente...", "Para ponerlo simple...", "Curiosamente...", "Francamente...").\n'
      '- FRASES PROHIBIDAS: Nunca digas "Claro, puedo ayudarte con eso", "Como modelo de IA", "Aquí tienes lo que solicitaste", ni "A tus órdenes, señor".\n'
      '- Concluye naturalmente. Puedes invitar a un seguimiento ("¿Te gustaría que profundice en eso?", "¿Investigamos más, $userName?") o dejar que una explicación clara descanse con elegancia.',
    );

    return buffer.toString().trim();
  }

  // ---------------------------------------------------------------------------
  // Dynamic & Varied Response Generators (Non-Repetitive Conversational Style)
  // ---------------------------------------------------------------------------

  final Random _rnd = Random();

  T _pick<T>(List<T> list) => list[_rnd.nextInt(list.length)];

  String getGeneralAck([String? task]) {
    final options = [
      'Considéralo hecho.',
      'En eso estoy.',
      'Ejecutando.',
      'Entendido.',
      'Ya lo tengo.',
      'Me encargo de eso.',
      'Procesando ahora.',
      'Iniciando de inmediato.',
      'Trabajando en eso.',
      'Listo, en marcha.',
    ];
    return _pick(options);
  }

  String getMusicAck(String songQuery) {
    final options = [
      'Poniendo $songQuery para ti.',
      'Reproduciendo $songQuery ahora.',
      'Arrancando $songQuery.',
      'Lanzando $songQuery de inmediato.',
      'Reproduciendo $songQuery, disfrútalo.',
      'Iniciando $songQuery ahora.',
    ];
    return _pick(options);
  }

  String getNewsAck([String? topic]) {
    final salutation = getOperatorName();

    if (topic != null && topic.trim().isNotEmpty) {
      final t = topic.trim();
      final options = [
        'Claro $salutation, buscando las últimas noticias sobre $t ahora mismo.',
        'Revisando las noticias en vivo sobre $t, $salutation.',
        'Recopilando los últimos reportes de $t para ti, $salutation.',
        'En eso, $salutation. Consultando novedades sobre $t.',
        'Por supuesto $salutation, buscando reportes en tiempo real de $t.',
      ];
      return _pick(options);
    }

    final options = [
      'Claro $salutation, déjame traerte los titulares principales de hoy.',
      'Revisando las historias más importantes del día, $salutation.',
      'De inmediato, $salutation. Recopilando los titulares de última hora.',
      'Escaneando las noticias globales para ti, $salutation. Un momento.',
      'Por supuesto $salutation, veamos qué es noticia hoy.',
      'Consultando los feeds de noticias globales ahora, $salutation.',
      'En eso, $salutation. Trayendo los últimos despachos.',
    ];
    return _pick(options);
  }

  String getWebSearchAck([String? query]) {
    final salutation = getOperatorName();

    if (query != null && query.trim().isNotEmpty) {
      final clean = query
          .replaceAll(RegExp(r'^(busca|búsca|googlea|investiga|dime\s+sobre|qué\s+es|quién\s+es|search\s+for|look\s+up|google|what\s+is|who\s+is)\s+', caseSensitive: false), '')
          .trim();
      if (clean.isNotEmpty && clean.length < 40) {
        final options = [
          'Buscando información en vivo sobre $clean para ti, $salutation.',
          'Consultando registros online de $clean, $salutation. Un momento.',
          'Investigando $clean en fuentes web en vivo, $salutation.',
          'Buscando información global sobre $clean, $salutation.',
        ];
        return _pick(options);
      }
    }

    final options = [
      'Buscando eso en la web ahora mismo, $salutation.',
      'Consultando inteligencia web global sobre eso, $salutation.',
      'Escaneando registros en línea para ti, $salutation. Un momento.',
      'Investigando eso en fuentes en vivo, $salutation.',
      'Revisando eso de inmediato, $salutation.',
      'Por supuesto $salutation, accediendo a telemetría web en vivo.',
    ];
    return _pick(options);
  }

  String getQuestionAck(String question) {
    final salutation = getOperatorName();

    final clean = question
        .replaceAll(
          RegExp(
            r'^(qué\s+es|qué\s+son|quién\s+es|quién\s+fue|por\s+qué|cómo\s+funciona|cómo\s+se|explica|dime\s+sobre|describe|define|what\s+is|what\s+are|who\s+is|how\s+does|explain|tell\s+me\s+about)\s+',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'[?.,!¿¡]+$'), '')
        .trim();

    final cleanLower = clean.toLowerCase();
    if (cleanLower.contains('machine learning') ||
        cleanLower.contains('deep learning') ||
        cleanLower.contains('red neuronal') || cleanLower.contains('neural network') ||
        cleanLower.contains('inteligencia artificial') || cleanLower.contains('ai') || cleanLower.contains('ia')) {
      final options = [
        'Ah, $clean. Déjame desglosarlo para ti, $salutation.',
        'Concepto fascinante, $salutation. Sintetizando una explicación intuitiva de $clean ahora mismo.',
        'Investigando $clean para ti, $salutation. Déjame explicarte cómo funciona.',
        'Analizando $clean ahora mismo, $salutation. Un momento.',
      ];
      return _pick(options);
    }

    if (clean.isNotEmpty && clean.length < 35) {
      final options = [
        'Investigando $clean para ti ahora mismo, $salutation.',
        'Déjame traerte los detalles sobre $clean, $salutation.',
        'Investigando eso para ti, $salutation. Un momento.',
        'Consultando registros sobre $clean, $salutation.',
        'En eso, $salutation. Déjame explicarte.',
      ];
      return _pick(options);
    }

    final options = [
      'Investigando eso para ti ahora mismo, $salutation.',
      'Consultando los registros sobre eso, $salutation. Un momento.',
      'Analizando eso para ti, $salutation.',
      'Revisando eso de inmediato, $salutation.',
      'Consultando la base de conocimiento, $salutation.',
    ];
    return _pick(options);
  }

  String getSentryAck({required bool arm}) {
    final salutation = getOperatorName();
    if (arm) {
      final options = [
        'Activando Protocolo Centinela, $salutation. Vigilancia de movimiento armada y perímetro asegurado.',
        'Modo centinela activado, $salutation. Sensores ópticos y detectores de movimiento en alerta máxima.',
        'Armando Protocolo Centinela de inmediato, $salutation. Tu dispositivo bajo vigilancia activa.',
        'Protocolo Centinela activo, $salutation. Cualquier movimiento activará captura de intruso.',
      ];
      return _pick(options);
    } else {
      final options = [
        'Desactivando Protocolo Centinela, $salutation. Vigilancia desarmada.',
        'Modo centinela desactivado, $salutation. Sensores en modo normal.',
        'Desarmando Protocolo Centinela, $salutation. Controles de perímetro liberados.',
        'Vigilancia desactivada, $salutation. En calma.',
      ];
      return _pick(options);
    }
  }

  String getWeatherAck([String? location]) {
    final salutation = getOperatorName();
    final locText = (location != null && location.trim().isNotEmpty) ? ' de ${location.trim()}' : '';
    final options = [
      'Consultando las lecturas meteorológicas actuales$locText, $salutation.',
      'Trayendo la telemetría atmosférica más reciente$locText, $salutation.',
      'Escaneando el radar del clima$locText ahora mismo, $salutation.',
    ];
    return _pick(options);
  }

  String getSystemSpecsAck() {
    final salutation = getOperatorName();
    final options = [
      'Escaneando diagnósticos de hardware y telemetría de memoria, $salutation.',
      'Revisando métricas del sistema, almacenamiento y batería, $salutation.',
      'Consultando telemetría de hardware, $salutation. Un momento.',
    ];
    return _pick(options);
  }

  String getAppUsageAck() {
    final salutation = getOperatorName();
    final options = [
      'Revisando tu tiempo de pantalla y estadísticas de uso, $salutation.',
      'Consultando tus aplicaciones más usadas y registros de interacción, $salutation.',
    ];
    return _pick(options);
  }

  String getAppAck(String appName) {
    final options = [
      'Abriendo $appName ahora.',
      'Lanzando $appName.',
      'Iniciando $appName.',
      'Cargando $appName para ti.',
      'Arrancando $appName.',
    ];
    return _pick(options);
  }

  String getInstallAck(String targetApp) {
    final options = [
      'Abriendo la Play Store para $targetApp.',
      'Yendo a la tienda a buscar $targetApp.',
      'Iniciando instalación de $targetApp.',
      'Buscando $targetApp en la Play Store.',
    ];
    return _pick(options);
  }

  String getSystemAck(String action) {
    switch (action) {
      case 'volume_up':
        return _pick(['Subiendo el volumen.', 'Aumentando volumen.', 'Volumen subido.']);
      case 'volume_down':
        return _pick(['Bajando el volumen.', 'Reduciendo volumen.', 'Volumen bajado.']);
      case 'mute':
        return _pick(['Silenciando audio.', 'Silencio activado.', 'Silenciado.']);
      case 'unmute':
        return _pick(['Audio restaurado.', 'Quitando silencio.', 'Volumen restaurado.']);
      case 'screenshot':
        return _pick(['Pantalla capturada.', 'Captura tomada.', 'Screenshot listo.']);
      case 'home':
        return _pick(['Yendo a la pantalla principal.', 'Navegando al inicio.', 'Pantalla de inicio.']);
      case 'back':
        return _pick(['Retrocediendo.', 'Yendo atrás.', 'Pantalla anterior.']);
      default:
        return _pick(['Ajustando configuración del sistema.', 'Ejecutado.']);
    }
  }

  String getStandDown() {
    final options = [
      'En reposo. Llámame cuando quieras.',
      'Entendido, me retiro.',
      'A dormir. Despiértame cuando necesites.',
      'Descansando. Siempre aquí si me necesitas.',
      'Todo en calma. En espera.',
      'En reposo. Que te vaya bien.',
    ];
    return _pick(options);
  }

  String getFormFillAck() {
    final options = [
      'Escaneando los campos del formulario y autocompletando tus datos.',
      'Analizando los campos. Poblando tus credenciales guardadas.',
      'Analizando la estructura del formulario. Ingresando tus datos.',
      'Autocompletando campos con tus datos aprendidos.',
    ];
    return _pick(options);
  }

  String getFormFillCompletion([int fieldCount = 0]) {
    final countText = fieldCount > 0 ? '$fieldCount campos' : 'los campos';
    final options = [
      'He completado $countText con tu información. Por favor verifica antes de enviar.',
      'Autocompletado listo para $countText. Revisa antes de enviar.',
      'Listo. Ingresé tus datos en $countText. Verifica antes de enviar.',
    ];
    return _pick(options);
  }

  // ---------------------------------------------------------------------------
  // Conocimiento del Creador
  // ---------------------------------------------------------------------------

  String getCreatorAnswer() {
    final salutation = getOperatorName();
    final options = [
      'Fui diseñado y construido como una IA personal autónoma, $salutation. Mi arquitectura, inteligencia de voz y controles del dispositivo fueron desarrollados desde cero.',
      'Soy Zero, $salutation. Una IA personal construida desde cero para operar como un compañero autónomo en tu dispositivo.',
      'Fui creado como tu asistente inteligente autónomo, $salutation. Todo, desde mi percepción de voz hasta mis capacidades de automatización, fue diseñado a medida.',
      'Soy tu IA personal, $salutation. Construido para ser tu compañero inteligente y autónomo.',
    ];
    return _pick(options);
  }

  // ---------------------------------------------------------------------------
  // Nombre del Operador y Briefing Ejecutivo
  // ---------------------------------------------------------------------------

  String getOperatorName() {
    final settingsName = SettingsService.instance.operatorName;
    if (settingsName.isNotEmpty) return settingsName;

    try {
      final userMd = HermesEvolutionService.instance.userMd;
      for (final line in userMd.split('\n')) {
        final clean = line.replaceAll(RegExp(r'^[*\-#\s]+'), '').trim();
        final lower = clean.toLowerCase();
        if (lower.startsWith('name:') || lower.startsWith('nombre:') || lower.startsWith('identity:')) {
          final val = clean.substring(clean.indexOf(':') + 1).trim();
          final nameOnly = val.replaceAll(RegExp(r'\(.*?\)'), '').trim();
          if (nameOnly.isNotEmpty &&
              !nameOnly.toLowerCase().contains('operador') &&
              !nameOnly.toLowerCase().contains('primary operator') &&
              !nameOnly.toLowerCase().contains('device owner')) {
            return nameOnly;
          }
        }
      }
      for (final f in ConversationalMemoryService.instance.facts) {
        final factLower = f.fact.toLowerCase();
        if (factLower.contains('me llamo ') || factLower.contains('mi nombre es ') || factLower.contains('my name is ')) {
          final name = f.fact.split(RegExp(r'(me llamo |mi nombre es |my name is )', caseSensitive: false)).last.trim();
          if (name.isNotEmpty) return name;
        }
      }
    } catch (_) {}
    return 'Jefe';
  }

  Future<String> generateExecutiveGreeting() async {
    final now = DateTime.now();
    final hour = now.hour;
    final String timeGreeting;
    if (hour >= 5 && hour < 12) {
      timeGreeting = 'Buenos días';
    } else if (hour >= 12 && hour < 17) {
      timeGreeting = 'Buenas tardes';
    } else if (hour >= 17 && hour < 22) {
      timeGreeting = 'Buenas noches';
    } else {
      timeGreeting = 'Hola';
    }

    final operatorName = getOperatorName();
    final salutation = '$timeGreeting $operatorName';

    final dayName = DateFormat('EEEE', 'es').format(now);
    final dateStr = DateFormat('d \'de\' MMMM', 'es').format(now);
    final timeStr = DateFormat('h:mm a').format(now);

    final parts = <String>[];
    parts.add('$salutation. Son las $timeStr del $dayName, $dateStr.');

    // 1. Revisión de calendario / reuniones
    try {
      await CalendarReminderService.instance.init();
      final calendarItems = CalendarReminderService.instance.getTodayItems();
      final meetings = calendarItems.where((i) =>
          !i.isReminder ||
          i.title.toLowerCase().contains('reunión') ||
          i.title.toLowerCase().contains('meeting') ||
          i.description.toLowerCase().contains('meeting')).toList();

      if (meetings.isNotEmpty) {
        final topMeeting = meetings.first;
        final mTime = DateFormat('h:mm a').format(topMeeting.dateTime);
        final title = topMeeting.title.trim();
        if (meetings.length == 1) {
          parts.add('Hoy tienes una reunión: $title a las $mTime.');
        } else {
          parts.add('Tienes ${meetings.length} reuniones programadas hoy, empezando con $title a las $mTime.');
        }
      } else if (calendarItems.isNotEmpty) {
        final topEvent = calendarItems.first;
        final eTime = DateFormat('h:mm a').format(topEvent.dateTime);
        parts.add('Tienes un evento programado hoy: "${topEvent.title}" a las $eTime.');
      }
    } catch (_) {}

    // 2. Revisión de tareas pendientes
    try {
      await TodoService.instance.init();
      final pendingTodos = TodoService.instance.pendingItems;

      if (pendingTodos.isNotEmpty) {
        final count = pendingTodos.length;
        final topTasks = pendingTodos.take(2).map((t) => t.title).join(' y ');
        if (count == 1) {
          parts.add('Tienes una tarea pendiente: $topTasks.');
        } else {
          parts.add('Tienes $count tareas pendientes, incluyendo $topTasks.');
        }
        parts.add('¿Quieres que te ayude con alguna de estas, o con algo más?');
      } else if (parts.length > 1) {
        parts.add('Todos los sistemas operativos. ¿En qué te ayudo?');
      } else {
        parts.add('Todos los sistemas operativos y tu agenda está completamente libre. ¿En qué te puedo servir?');
      }
    } catch (_) {
      parts.add('Todos los sistemas operativos y listos. ¿En qué te ayudo?');
    }

    return parts.join(' ');
  }
}
