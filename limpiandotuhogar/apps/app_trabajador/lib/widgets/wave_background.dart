import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
class WaveBackground extends StatefulWidget {
  const WaveBackground({
    super.key,
    required this.headerHeight,
    this.bottomWaves = false,
    this.phase,
    this.child,
  });

  final double headerHeight;
  final bool bottomWaves;
  final double? phase;
  final Widget? child;

  @override
  State<WaveBackground> createState() => _WaveBackgroundState();
}

class _WaveBackgroundState extends State<WaveBackground>
    with SingleTickerProviderStateMixin {
  /// Desplazamiento máximo (px) que se refleja en el parallax de la onda.
  static const double _maxScroll = 240;

  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );
  final ValueNotifier<double> _scroll = ValueNotifier<double>(0);
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncMotion();
  }

  @override
  void didUpdateWidget(WaveBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  void _syncMotion() {
    final animate = widget.phase == null && !_reduceMotion;
    if (animate) {
      if (!_time.isAnimating) _time.repeat();
    } else {
      _time.stop();
    }
    if (_reduceMotion && _scroll.value != 0) _scroll.value = 0;
  }

  bool _onScroll(ScrollNotification n) {
    if (_reduceMotion || n.depth != 0 || n.metrics.axis != Axis.vertical) {
      return false;
    }
    final value = n.metrics.pixels.clamp(0.0, _maxScroll).toDouble();
    if (value != _scroll.value) _scroll.value = value;
    return false;
  }

  @override
  void dispose() {
    _time.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _WavePainter(
                headerHeight: widget.headerHeight,
                bottomWaves: widget.bottomWaves,
                fixedPhase: widget.phase,
                time: _time,
                scroll: _scroll,
              ),
            ),
          ),
        ),
        if (widget.child != null)
          Positioned.fill(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: widget.child!,
            ),
          ),
      ],
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.headerHeight,
    required this.bottomWaves,
    required this.fixedPhase,
    required this.time,
    required this.scroll,
  }) : super(repaint: Listenable.merge([time, scroll]));

  final double headerHeight;
  final bool bottomWaves;
  final double? fixedPhase;
  final Animation<double> time;
  final ValueListenable<double> scroll;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // La onda superior sube suavemente mientras se desplaza el contenido.
    final h = headerHeight - scroll.value * 0.38;
    final t = (fixedPhase ?? time.value) * math.pi * 2;

    // Dos armónicos con distinta fase: el movimiento nunca se siente
    // mecánico y el ciclo cierra sin saltos (frecuencias enteras).
    final slow = math.sin(t) * 13;
    final drift = math.sin(2 * t + 0.8) * 4.5;
    final backShift = slow + drift;
    final frontShift = math.sin(t + 1.9) * 12 - drift;
    final sway = math.sin(t + 0.9) * w * 0.025;

    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.background);

    if (h > 0) {
      // Onda trasera (profundidad).
      final back = Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h * 0.86 + backShift)
        ..cubicTo(w * 0.72 + sway, h * 0.70 - backShift, w * 0.38 + sway,
            h * 1.12 + backShift, 0, h * 1.04)
        ..close();
      canvas.drawPath(
          back, Paint()..color = AppColors.fade(AppColors.steel, 0.45));

      // Onda principal.
      final front = Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h * 0.76 - frontShift)
        ..cubicTo(w * 0.70 - sway, h * 0.60 + frontShift, w * 0.40 - sway,
            h * 1.06 - frontShift, 0, h * 0.96)
        ..close();
      canvas.drawPath(
        front,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.sky, AppColors.aqua],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
    }

    if (bottomWaves) {
      final fullH = size.height;
      _bottomWave(canvas, w, fullH, 0.84, AppColors.fade(AppColors.aqua, 0.55),
          slow, sway);
      _bottomWave(canvas, w, fullH, 0.89, AppColors.fade(AppColors.lagoon, 0.6),
          -slow + drift, -sway);
      _bottomWave(canvas, w, fullH, 0.94, AppColors.fade(AppColors.sky, 0.85),
          frontShift * 0.6, sway * 0.6);
    }
  }

  void _bottomWave(Canvas canvas, double w, double h, double level,
      Color color, double s, double sway) {
    final top = h * level;
    final path = Path()
      ..moveTo(0, top + 26 + s)
      ..cubicTo(w * 0.30 + sway, top - 14 - s, w * 0.62 + sway, top + 46 + s,
          w, top - 6)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.headerHeight != headerHeight ||
      old.bottomWaves != bottomWaves ||
      old.fixedPhase != fixedPhase;
}
