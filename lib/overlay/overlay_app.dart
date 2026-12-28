import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import '../theme/app_theme.dart';

/// Root widget of the system-wide floating overlay engine (runs in its own isolate).
///
/// Collapsed: A Stark Arc Reactor holographic bubble with 3-state real-time colors:
///   - Electric Cyan: Idle / Standby
///   - Emerald Green: Listening / Speech active
///   - Solar Gold: Computing / Thinking / Summarizing / Speaking
///
/// Expanded: A Glassmorphic HUD panel featuring:
///   - One-tap "Summarize Screen Article" tool
///   - Quick actions for Sentry Watchdog, Hardware Specs, and Screen Time
///   - Live Screen Summary card
///   - Agent Task transcript & command controls
class OverlayApp extends StatefulWidget {
  const OverlayApp({super.key});

  @override
  State<OverlayApp> createState() => _OverlayAppState();
}

class _OverlayAppState extends State<OverlayApp>
    with SingleTickerProviderStateMixin {
  static const _bubbleSize = 110;
  static const _panelWidth = 330;
  static const _panelHeight = 360;

  StreamSubscription<dynamic>? _subscription;
  late final AnimationController _reactorController;

  bool _expanded = false;

  // Zero Real-Time Phase State
  String _jarvisPhase = 'idle';
  String _jarvisStatus = 'ESPERA // DI "HEY ZERO"';
  String? _screenSummary;
  String _summaryTitle = 'Resumen de Artículo en Pantalla';

  bool get _busy =>
      _jarvisPhase == 'thinking' ||
      _jarvisPhase == 'speaking' ||
      _jarvisPhase == 'executing';

  Color get _currentColor {
    if (_jarvisPhase == 'listening') {
      return const Color(0xFF00E676); // Emerald Green (Listening)
    }
    if (_busy) {
      return const Color(0xFFFFB300); // Solar Gold / Amber (Computing / Speaking)
    }
    return const Color(0xFF00E5FF); // Electric Cyan (Standby)
  }

  @override
  void initState() {
    super.initState();
    _reactorController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _subscription =
        FlutterOverlayWindow.overlayListener.listen(_onMainAppEvent);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _reactorController.dispose();
    super.dispose();
  }

  void _onMainAppEvent(dynamic event) {
    if (event is! String) return;
    try {
      final decoded = jsonDecode(event);
      if (decoded is! Map) return;

      final type = decoded['type'];
      if (type == 'jarvis_state') {
        setState(() {
          _jarvisPhase = decoded['phase']?.toString() ?? _jarvisPhase;
          _jarvisStatus = decoded['status']?.toString() ?? _jarvisStatus;
        });
      } else if (type == 'screen_summary') {
        setState(() {
          _screenSummary = decoded['summary']?.toString();
          _summaryTitle = decoded['title']?.toString() ?? 'Resumen de Artículo en Pantalla';
        });
        if (!_expanded) {
          _expand();
        }
      }
    } catch (_) {}
  }

  void _sendCommand(Map<String, dynamic> payload) {
    FlutterOverlayWindow.shareData(jsonEncode({
      'type': 'command',
      ...payload,
    }));
  }

  Future<void> _expand() async {
    setState(() => _expanded = true);
    await FlutterOverlayWindow.resizeOverlay(
        _panelWidth, _panelHeight, false);
    await FlutterOverlayWindow.updateFlag(OverlayFlag.focusPointer);
  }

  Future<void> _collapse() async {
    setState(() => _expanded = false);
    await FlutterOverlayWindow.updateFlag(OverlayFlag.defaultFlag);
    await FlutterOverlayWindow.resizeOverlay(_bubbleSize, _bubbleSize, true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: Material(
        type: MaterialType.transparency,
        child: _expanded ? _buildPanel() : _buildBubble(),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Floating Siri-Style Luminous Sphere
  // ------------------------------------------------------------------

  Widget _buildBubble() {
    final color = _currentColor;
    final isListening = _jarvisPhase == 'listening';
    final isComputing = _busy;

    return Center(
      child: GestureDetector(
        onTap: _expand,
        child: AnimatedBuilder(
          animation: _reactorController,
          builder: (context, child) {
            final t = _reactorController.value;
            return Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: isListening ? 0.80 : 0.45),
                    blurRadius: isListening ? 28 : 18,
                    spreadRadius: isListening ? 5 : 2,
                  ),
                  BoxShadow(
                    color: Colors.white.withValues(alpha: isListening ? 0.25 : 0.10),
                    blurRadius: 10,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: CustomPaint(
                painter: SiriSpherePainter(
                  coreColor: color,
                  animationValue: t,
                  isListening: isListening,
                  isComputing: isComputing,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Holographic Glassmorphism Panel (Dedicated Clean Summary View)
  // ------------------------------------------------------------------

  Widget _buildPanel() {
    final color = _currentColor;
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xEE080D1A),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.3),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _panelHeader(),
                const SizedBox(height: 10),
                Expanded(
                  child: _screenSummary != null
                      ? _buildSummaryContent()
                      : _buildEmptyPrompt(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panelHeader() {
    final color = _currentColor;
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.2),
            border: Border.all(color: color, width: 1.5),
          ),
          child: Icon(Icons.bolt, color: color, size: 14),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            children: [
              const Text(
                'Z E R O',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: color.withValues(alpha: 0.5), width: 0.8),
                ),
                child: Text(
                  _jarvisPhase.toUpperCase(),
                  style: TextStyle(color: color, fontSize: 8.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: 'Cerrar',
          icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 20),
          onPressed: _collapse,
        ),
      ],
    );
  }

  Widget _buildSummaryContent() {
    final color = _currentColor;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF00E5FF).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF00E5FF).withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFF00E5FF), size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _summaryTitle.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF00E5FF),
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Text(
                _screenSummary ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: color,
                    side: BorderSide(color: color.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                  ),
                  icon: const Icon(Icons.refresh, size: 14),
                  label: const Text('Re-escanear', style: TextStyle(fontSize: 11)),
                  onPressed: () => _sendCommand({'command': 'summarize_screen'}),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF).withValues(alpha: 0.25),
                    foregroundColor: const Color(0xFF00E5FF),
                    side: const BorderSide(color: Color(0xFF00E5FF)),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.volume_up, size: 14),
                  label: const Text('Leer en Voz Alta', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    if (_screenSummary != null) {
                      _sendCommand({'command': 'jarvis_command', 'goal': 'speak ${_screenSummary!}'});
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPrompt() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF00E5FF).withValues(alpha: 0.12),
              border: Border.all(color: const Color(0xFF00E5FF).withValues(alpha: 0.35)),
            ),
            child: const Icon(Icons.article_outlined, color: Color(0xFF00E5FF), size: 30),
          ),
          const SizedBox(height: 12),
          const Text(
            'Resumidor de Artículos en Pantalla',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Abre cualquier artículo o página web,\nluego toca abajo para un resumen ejecutivo.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 10.5, height: 1.4),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E5FF).withValues(alpha: 0.2),
              foregroundColor: const Color(0xFF00E5FF),
              side: const BorderSide(color: Color(0xFF00E5FF), width: 1.2),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.bolt, size: 16),
            label: const Text('Resumir Pantalla Actual', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            onPressed: () => _sendCommand({'command': 'summarize_screen'}),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------
// Siri-Style Luminous Sphere Custom Painter
// ------------------------------------------------------------------

class SiriSpherePainter extends CustomPainter {
  final Color coreColor;
  final double animationValue;
  final bool isListening;
  final bool isComputing;

  SiriSpherePainter({
    required this.coreColor,
    required this.animationValue,
    required this.isListening,
    required this.isComputing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    final t = animationValue * 2 * math.pi;

    // 1. Dark translucent halo backdrop
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF0A0E1A).withValues(alpha: 0.95),
          const Color(0xFF050810).withValues(alpha: 0.80),
          Colors.transparent,
        ],
        stops: const [0.0, 0.7, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius + 4));
    canvas.drawCircle(center, radius + 4, haloPaint);

    // 2. Multi-layer luminous sphere body with gradient
    final spherePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.2, -0.3),
        radius: 0.85,
        colors: [
          Colors.white.withValues(alpha: isListening ? 0.95 : 0.75),
          coreColor.withValues(alpha: 0.85),
          coreColor.withValues(alpha: 0.55),
          coreColor.withValues(alpha: 0.20),
          Colors.transparent,
        ],
        stops: const [0.0, 0.25, 0.50, 0.75, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius - 4, spherePaint);

    // 3. Fluid wave distortion bands (Siri-style organic motion)
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final waveCount = isListening ? 5 : (isComputing ? 4 : 3);
    final waveAmplitude = isListening ? 6.0 : (isComputing ? 4.5 : 2.5);

    for (int w = 0; w < waveCount; w++) {
      final waveOffset = w * (math.pi / waveCount);
      final waveAlpha = (0.4 + (w / waveCount) * 0.3).clamp(0.0, 1.0);
      final waveColor = w % 2 == 0
          ? coreColor.withValues(alpha: waveAlpha)
          : Colors.white.withValues(alpha: waveAlpha * 0.7);
      wavePaint.color = waveColor;

      final path = Path();
      final bandRadius = radius * (0.55 + w * 0.07);
      final speed = isComputing ? 2.5 : (isListening ? 1.8 : 1.0);

      for (int i = 0; i <= 60; i++) {
        final angle = (i / 60) * 2 * math.pi;
        final wave = math.sin(angle * 3 + t * speed + waveOffset) * waveAmplitude +
            math.sin(angle * 5 + t * speed * 1.3 + waveOffset) * (waveAmplitude * 0.4);
        final r = bandRadius + wave;
        final x = center.dx + r * math.cos(angle);
        final y = center.dy + r * math.sin(angle);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, wavePaint);
    }

    // 4. Inner bright core with pulsating glow
    final pulseScale = 1.0 + math.sin(t * 1.5) * (isListening ? 0.15 : 0.08);
    final coreRadius = radius * 0.22 * pulseScale;
    final corePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white,
          Colors.white.withValues(alpha: 0.85),
          coreColor.withValues(alpha: 0.6),
          Colors.transparent,
        ],
        stops: const [0.0, 0.3, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: coreRadius * 2.2));
    canvas.drawCircle(center, coreRadius * 2.2, corePaint);
    canvas.drawCircle(center, coreRadius * 0.5,
        Paint()..color = Colors.white.withValues(alpha: 0.95));

    // 5. Specular highlight (glass reflection)
    final specularCenter = Offset(center.dx - radius * 0.22, center.dy - radius * 0.28);
    final specularPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.50),
          Colors.white.withValues(alpha: 0.15),
          Colors.transparent,
        ],
        stops: const [0.0, 0.4, 1.0],
      ).createShader(Rect.fromCircle(center: specularCenter, radius: radius * 0.35));
    canvas.drawCircle(specularCenter, radius * 0.35, specularPaint);
  }

  @override
  bool shouldRepaint(covariant SiriSpherePainter oldDelegate) {
    return oldDelegate.coreColor != coreColor ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.isListening != isListening ||
        oldDelegate.isComputing != isComputing;
  }
}
