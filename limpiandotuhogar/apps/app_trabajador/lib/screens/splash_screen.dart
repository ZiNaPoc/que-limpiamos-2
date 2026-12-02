import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../navigation/app_routes.dart';
import '../services/app_scope.dart';
import '../services/modo_demo.dart';
import '../services/session.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/wave_background.dart';
import 'main_shell.dart';
import 'welcome_screen.dart';

/// Pantalla de carga: el logotipo entra con rebote sobre un halo que respira,
/// ondas expansivas, burbujas de jabón que suben y puntos que saltan.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  /// Línea de tiempo de la entrada (logo, palabras, subtítulo, puntos) y de
  /// la salida suave de los textos antes de pasar a la siguiente pantalla.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..forward();

  /// Ciclo continuo (6 s) que mueve burbujas, ondas, halo, flote y puntos.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 6000),
  );

  Animation<double> _interval(double begin, double end, Curve curve) =>
      CurvedAnimation(
          parent: _intro, curve: Interval(begin, end, curve: curve));

  late final Animation<double> _rise = _interval(0, 0.55, Curves.easeOutCubic);
  late final Animation<double> _logoFade = _interval(0, 0.25, Curves.easeOut);
  late final Animation<double> _logoScale = Tween<double>(begin: 0.3, end: 1)
      .animate(_interval(0, 0.55, Curves.elasticOut));
  late final Animation<double> _logoTurns = Tween<double>(begin: -0.04, end: 0)
      .animate(_interval(0, 0.5, Curves.easeOutBack));
  late final List<Animation<double>> _words = [
    _interval(0.28, 0.5, Curves.easeOutCubic),
    _interval(0.36, 0.58, Curves.easeOutCubic),
  ];
  late final Animation<double> _subIn =
      _interval(0.5, 0.78, Curves.easeOutCubic);
  late final Animation<double> _loaderIn = _interval(0.62, 0.82, Curves.easeOut);
  late final Animation<double> _textOut = Tween<double>(begin: 1, end: 0)
      .animate(_interval(0.88, 1, Curves.easeIn));

  bool _reduce = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2800), _goNext);
  }

  Future<void> _goNext() async {
    if (!mounted) return;
    final state = AppScope.read(context);
    var loggedIn = state.isLoggedIn;
    if (loggedIn && state.workerId != null) {
      // Cuenta del backend: el token guardado debe seguir siendo válido.
      loggedIn = await Session.instance.restaurar();
      if (!loggedIn) state.logout();
    } else if (loggedIn && !modoDemo) {
      // Sesión solo local (datos de demostración) fuera del modo demo: no vale.
      state.logout();
      loggedIn = false;
    }
    if (!mounted) return;
    AppRoutes.resetTo(
        context, loggedIn ? const MainShell() : const WelcomeScreen());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce) {
      _intro.value = 0.8;
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _loop.dispose();
    _intro.dispose();
    super.dispose();
  }

  Widget _word(String text, Animation<double> a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.6), end: Offset.zero)
              .animate(a),
          child: Text(text, style: AppText.display.copyWith(fontSize: 28)),
        ),
      );

  Widget _dots() => FadeTransition(
        opacity: _loaderIn,
        child: AnimatedBuilder(
          animation: _loop,
          builder: (context, _) {
            final t = _loop.value * 6 * 2 * math.pi;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Transform.translate(
                      offset: Offset(0, -7 * math.max(0.0, math.sin(t - i * 0.9))),
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryStrong,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final logoSize = (size.width * 0.5).clamp(150.0, 240.0).toDouble();
    final haloSize = logoSize * 1.5;

    return Scaffold(
      body: AnimatedBuilder(
        animation: _rise,
        builder: (context, child) => WaveBackground(
          // Las ondas suben con la entrada y se asientan bien arriba.
          headerHeight: size.height * (0.28 + 0.18 * _rise.value),
          bottomWaves: true,
          child: child,
        ),
        child: Stack(
          children: [
            if (!_reduce)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _BubblesPainter(_loop)),
                  ),
                ),
              ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: haloSize,
                    height: haloSize,
                    child: AnimatedBuilder(
                      animation: _loop,
                      builder: (context, _) {
                        final t = _loop.value;
                        final wave = math.sin(t * math.pi * 4);
                        return Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            if (!_reduce)
                              FadeTransition(
                                opacity: _logoFade,
                                child: CustomPaint(
                                  size: Size(haloSize, haloSize),
                                  painter: _RipplePainter(t, logoSize),
                                ),
                              ),
                            FadeTransition(
                              opacity: _logoFade,
                              child: Transform.scale(
                                scale: 0.94 + 0.08 * (0.5 + 0.5 * wave),
                                child: Container(
                                  width: haloSize,
                                  height: haloSize,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(colors: [
                                      AppColors.fade(Colors.white, 0.85),
                                      AppColors.fade(AppColors.aqua, 0),
                                    ]),
                                  ),
                                ),
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(0, wave * 5),
                              child: FadeTransition(
                                opacity: _logoFade,
                                child: RotationTransition(
                                  turns: _logoTurns,
                                  child: ScaleTransition(
                                    scale: _logoScale,
                                    child: AppLogo(size: logoSize, hero: true),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  FadeTransition(
                    opacity: _textOut,
                    child: Column(
                      children: [
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          children: [
                            _word('¿Qué', _words[0]),
                            _word('limpiamos?', _words[1]),
                          ],
                        ),
                        const SizedBox(height: 6),
                        FadeTransition(
                          opacity: _subIn,
                          child: AnimatedBuilder(
                            animation: _subIn,
                            builder: (context, _) => Text(
                              'Colaboradores',
                              style: AppText.subtitle.copyWith(
                                color: AppColors.inkSoft,
                                letterSpacing: 7 * (1 - _subIn.value) + 0.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  _dots(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble {
  const _Bubble(this.x, this.r, this.offset, this.sway, this.phase);

  final double x;
  final double r;
  final double offset;
  final double sway;
  final double phase;
}

/// Burbujas de jabón que suben despacio y se desvanecen en los extremos.
class _BubblesPainter extends CustomPainter {
  _BubblesPainter(this.t) : super(repaint: t);

  final Animation<double> t;

  static const _bubbles = [
    _Bubble(0.08, 9, 0.00, 10, 0.0),
    _Bubble(0.20, 14, 0.38, 14, 0.3),
    _Bubble(0.31, 7, 0.71, 8, 0.7),
    _Bubble(0.43, 11, 0.12, 12, 0.1),
    _Bubble(0.55, 16, 0.55, 16, 0.5),
    _Bubble(0.66, 8, 0.86, 9, 0.9),
    _Bubble(0.77, 12, 0.27, 13, 0.4),
    _Bubble(0.88, 10, 0.64, 11, 0.2),
    _Bubble(0.95, 15, 0.93, 15, 0.8),
    _Bubble(0.14, 6, 0.49, 7, 0.6),
    _Bubble(0.50, 6, 0.95, 8, 0.35),
    _Bubble(0.82, 7, 0.05, 8, 0.15),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final glint = Paint()..style = PaintingStyle.fill;

    for (final b in _bubbles) {
      final p = (t.value + b.offset) % 1.0;
      final a = math.sin(p * math.pi).clamp(0.0, 1.0);
      final cx = size.width * b.x +
          math.sin((p * 2 + b.phase) * math.pi * 2) * b.sway;
      final cy = size.height * (1.06 - p * 1.14);
      final c = Offset(cx, cy);
      fill.color = AppColors.fade(Colors.white, 0.30 * a);
      stroke.color = AppColors.fade(AppColors.lagoon, 0.55 * a);
      glint.color = AppColors.fade(Colors.white, 0.75 * a);
      canvas.drawCircle(c, b.r, fill);
      canvas.drawCircle(c, b.r, stroke);
      canvas.drawCircle(c.translate(-b.r * 0.35, -b.r * 0.35), b.r * 0.2, glint);
    }
  }

  @override
  bool shouldRepaint(_BubblesPainter old) => false;
}

/// Dos ondas que se expanden desde el logotipo y se desvanecen.
class _RipplePainter extends CustomPainter {
  _RipplePainter(this.t, this.logoSize);

  final double t;
  final double logoSize;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var k = 0; k < 2; k++) {
      final p = (t * 2 + k * 0.5) % 1.0;
      final radius = logoSize * (0.42 + 0.62 * Curves.easeOut.transform(p));
      paint.color = AppColors.fade(AppColors.lagoon, 0.40 * (1 - p));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t;
}
