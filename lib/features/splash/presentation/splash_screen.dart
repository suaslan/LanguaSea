import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/network/friendly_error.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../onboarding/data/profile_repository.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  Timer? _navigationTimer;
  String? _routingError;
  bool _isRouting = false;
  late final AnimationController _raysController;
  late final AnimationController _brandController;
  late final AnimationController _sparkleController;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _wordmarkOpacity;

  @override
  void initState() {
    super.initState();
    _raysController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _brandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1850),
    );
    _logoOpacity = CurvedAnimation(
      parent: _brandController,
      curve: const Interval(0, 0.53, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(
        parent: _brandController,
        curve: const Interval(0, 0.53, curve: Curves.easeOutCubic),
      ),
    );
    _wordmarkOpacity = CurvedAnimation(
      parent: _brandController,
      curve: const Interval(0.53, 0.8, curve: Curves.easeOut),
    );

    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    unawaited(_brandController.forward());
    unawaited(_sparkleController.repeat());

    _navigationTimer = Timer(const Duration(seconds: 3), () {
      unawaited(_navigateFromSplash());
    });
  }

  Future<void> _navigateFromSplash() async {
    if (!mounted || _isRouting) return;
    setState(() {
      _isRouting = true;
      _routingError = null;
    });

    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        if (mounted) context.go(AppRoutes.login);
        return;
      }

      final profile = await ref.read(profileRepositoryProvider).getMyProfile();
      if (!mounted) return;
      final destination = !profile.onboardingCompleted
          ? AppRoutes.onboarding
          : profile.needsAssessment
          ? AppRoutes.assessment
          : AppRoutes.home;
      context.go(destination);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 404) {
        context.go(AppRoutes.onboarding);
        return;
      }
      setState(() {
        _routingError = 'Profil bilgileri yüklenemedi. ${error.message}';
        _isRouting = false;
      });
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _routingError = 'Oturum kontrol edilemedi. ${friendlyError(error)}';
        _isRouting = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _routingError = 'Uygulama başlatılamadı. ${friendlyError(error)}';
        _isRouting = false;
      });
    }
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _sparkleController.dispose();
    _brandController.dispose();
    _raysController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/splash/ocean_background.jpg',
              fit: BoxFit.cover,
            ),

            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _UnderwaterEffectsPainter(progress: _raysController),
                ),
              ),
            ),

            LayoutBuilder(
              builder: (context, constraints) {
                final logoSize = math.min(
                  220.0,
                  math.min(
                    constraints.maxWidth * 0.68,
                    constraints.maxHeight * 0.38,
                  ),
                );

                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: logoSize,
                        height: logoSize,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: FadeTransition(
                                opacity: _logoOpacity,
                                child: ScaleTransition(
                                  scale: _logoScale,
                                  child: Image.asset(
                                    'assets/images/splash/langusea_logo.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: -9,
                              top: logoSize * 0.24,
                              child: FadeTransition(
                                opacity: _logoOpacity,
                                child: _Sparkle(
                                  animation: _sparkleController,
                                  phase: 0,
                                  size: 14,
                                ),
                              ),
                            ),
                            Positioned(
                              right: -10,
                              top: logoSize * 0.39,
                              child: FadeTransition(
                                opacity: _logoOpacity,
                                child: _Sparkle(
                                  animation: _sparkleController,
                                  phase: math.pi * 0.72,
                                  size: 12,
                                ),
                              ),
                            ),
                            Positioned(
                              left: logoSize * 0.27,
                              top: -8,
                              child: FadeTransition(
                                opacity: _logoOpacity,
                                child: _Sparkle(
                                  animation: _sparkleController,
                                  phase: math.pi * 1.35,
                                  size: 11,
                                ),
                              ),
                            ),
                            Positioned(
                              right: logoSize * 0.25,
                              bottom: -9,
                              child: FadeTransition(
                                opacity: _logoOpacity,
                                child: _Sparkle(
                                  animation: _sparkleController,
                                  phase: math.pi * 1.82,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Transform.translate(
                        offset: Offset(0, -logoSize * 0.24),
                        child: FadeTransition(
                          opacity: _wordmarkOpacity,
                          child: const Text(
                            'LanguaSea',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'BricolageGrotesque',
                              fontSize: 40,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (_routingError case final error?)
              Positioned(
                left: 24,
                right: 24,
                bottom: 36,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF102D3A),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF76D9D4).withValues(alpha: .3),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _isRouting ? null : _navigateFromSplash,
                        child: const Text('Tekrar dene'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Sparkle extends StatelessWidget {
  const _Sparkle({
    required this.animation,
    required this.phase,
    required this.size,
  });

  final Animation<double> animation;
  final double phase;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final pulse = (math.sin(animation.value * math.pi * 2 + phase) + 1) / 2;
        return Opacity(
          opacity: 0.16 + pulse * 0.68,
          child: Transform.scale(scale: 0.72 + pulse * 0.36, child: child),
        );
      },
      child: Icon(
        Icons.auto_awesome,
        size: size,
        color: const Color(0xFFD8FFFF),
      ),
    );
  }
}

class _UnderwaterEffectsPainter extends CustomPainter {
  _UnderwaterEffectsPainter({required this.progress})
    : super(repaint: progress);

  final Animation<double> progress;

  static const List<_RaySpec> _rays = [
    _RaySpec(
      x: 0.04,
      angle: 0.05,
      width: 0.12,
      reach: 0.56,
      opacity: 0.15,
      color: Color(0xFFFFFFFF),
    ),
    _RaySpec(
      x: 0.21,
      angle: -0.07,
      width: 0.16,
      reach: 0.62,
      opacity: 0.12,
      color: Color(0xFFCAF9FF),
    ),
    _RaySpec(
      x: 0.40,
      angle: 0.04,
      width: 0.13,
      reach: 0.52,
      opacity: 0.10,
      color: Color(0xFFB6F5F0),
    ),
    _RaySpec(
      x: 0.61,
      angle: -0.05,
      width: 0.15,
      reach: 0.58,
      opacity: 0.12,
      color: Color(0xFFDDFBFF),
    ),
    _RaySpec(
      x: 0.81,
      angle: 0.07,
      width: 0.17,
      reach: 0.64,
      opacity: 0.14,
      color: Color(0xFFBAF3FF),
    ),
    _RaySpec(
      x: 0.98,
      angle: -0.04,
      width: 0.12,
      reach: 0.54,
      opacity: 0.11,
      color: Color(0xFFE8FFFF),
    ),
  ];

  static const List<_BubbleSpec> _bubbles = [
    _BubbleSpec(
      x: 0.08,
      phase: 0.02,
      radius: 0.011,
      riseCycles: 4,
      sway: 0.012,
    ),
    _BubbleSpec(
      x: 0.22,
      phase: 0.08,
      radius: 0.021,
      riseCycles: 2,
      sway: 0.022,
    ),
    _BubbleSpec(
      x: 0.39,
      phase: 0.14,
      radius: 0.013,
      riseCycles: 3,
      sway: 0.016,
    ),
    _BubbleSpec(
      x: 0.58,
      phase: 0.19,
      radius: 0.032,
      riseCycles: 1,
      sway: 0.018,
    ),
    _BubbleSpec(
      x: 0.78,
      phase: 0.25,
      radius: 0.016,
      riseCycles: 3,
      sway: 0.025,
    ),
    _BubbleSpec(
      x: 0.93,
      phase: 0.31,
      radius: 0.010,
      riseCycles: 4,
      sway: 0.012,
    ),
    _BubbleSpec(
      x: 0.14,
      phase: 0.36,
      radius: 0.015,
      riseCycles: 3,
      sway: 0.020,
    ),
    _BubbleSpec(
      x: 0.31,
      phase: 0.41,
      radius: 0.028,
      riseCycles: 1,
      sway: 0.014,
    ),
    _BubbleSpec(
      x: 0.49,
      phase: 0.46,
      radius: 0.009,
      riseCycles: 4,
      sway: 0.018,
    ),
    _BubbleSpec(
      x: 0.70,
      phase: 0.52,
      radius: 0.019,
      riseCycles: 2,
      sway: 0.022,
    ),
    _BubbleSpec(
      x: 0.87,
      phase: 0.57,
      radius: 0.013,
      riseCycles: 3,
      sway: 0.015,
    ),
    _BubbleSpec(
      x: 0.04,
      phase: 0.62,
      radius: 0.025,
      riseCycles: 2,
      sway: 0.020,
    ),
    _BubbleSpec(
      x: 0.25,
      phase: 0.67,
      radius: 0.010,
      riseCycles: 4,
      sway: 0.013,
    ),
    _BubbleSpec(
      x: 0.44,
      phase: 0.72,
      radius: 0.018,
      riseCycles: 3,
      sway: 0.024,
    ),
    _BubbleSpec(
      x: 0.64,
      phase: 0.77,
      radius: 0.012,
      riseCycles: 4,
      sway: 0.016,
    ),
    _BubbleSpec(
      x: 0.83,
      phase: 0.82,
      radius: 0.034,
      riseCycles: 1,
      sway: 0.018,
    ),
    _BubbleSpec(
      x: 0.17,
      phase: 0.87,
      radius: 0.014,
      riseCycles: 3,
      sway: 0.022,
    ),
    _BubbleSpec(
      x: 0.36,
      phase: 0.91,
      radius: 0.022,
      riseCycles: 2,
      sway: 0.014,
    ),
    _BubbleSpec(
      x: 0.55,
      phase: 0.95,
      radius: 0.011,
      riseCycles: 4,
      sway: 0.021,
    ),
    _BubbleSpec(
      x: 0.75,
      phase: 0.99,
      radius: 0.016,
      riseCycles: 3,
      sway: 0.017,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final progressValue = progress.value;
    final cycle = progressValue * math.pi * 2;

    _paintSunRays(canvas, size, cycle);
    _paintBubbles(canvas, size, progressValue, cycle);
  }

  void _paintSunRays(Canvas canvas, Size size, double cycle) {
    for (var index = 0; index < _rays.length; index++) {
      final ray = _rays[index];
      final offset = index * 0.9;
      final sway = math.sin(cycle + offset) * size.width * 0.018;
      final breathing = 0.76 + 0.24 * math.sin(cycle + offset + 1.2).abs();
      final topCenter = size.width * ray.x + sway * 0.35;
      final bottomCenter = topCenter + size.width * ray.angle + sway;
      final bottomY = size.height * ray.reach;
      final topHalfWidth = math.max(size.width * 0.004, 1.0);
      final bottomHalfWidth = size.width * ray.width * 0.5;

      final path = Path()
        ..moveTo(topCenter - topHalfWidth, 0)
        ..lineTo(topCenter + topHalfWidth, 0)
        ..lineTo(bottomCenter + bottomHalfWidth, bottomY)
        ..lineTo(bottomCenter - bottomHalfWidth, bottomY)
        ..close();

      final alpha = (255 * ray.opacity * breathing).round();
      final color = ray.color;
      final paint = Paint()
        ..isAntiAlias = true
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          math.max(size.width * 0.012, 3),
        )
        ..shader = ui.Gradient.linear(
          Offset(topCenter, 0),
          Offset(bottomCenter, bottomY),
          [
            color.withAlpha(0),
            color.withAlpha((alpha * 0.5).round()),
            color.withAlpha(alpha),
            color.withAlpha((alpha * 0.35).round()),
            color.withAlpha(0),
          ],
          const [0, 0.16, 0.52, 0.82, 1],
        );

      canvas.drawPath(path, paint);
    }
  }

  void _paintBubbles(
    Canvas canvas,
    Size size,
    double progressValue,
    double cycle,
  ) {
    for (var index = 0; index < _bubbles.length; index++) {
      final bubble = _bubbles[index];
      final rise = (progressValue * bubble.riseCycles + bubble.phase) % 1;
      final radius = (size.shortestSide * bubble.radius)
          .clamp(2.2, size.shortestSide * 0.06)
          .toDouble();
      final sway =
          math.sin(cycle * bubble.riseCycles + bubble.phase * math.pi * 2) *
          size.width *
          bubble.sway;
      final centerX = (size.width * bubble.x + sway)
          .clamp(radius, size.width - radius)
          .toDouble();
      final center = Offset(centerX, size.height * (1 - rise));

      _paintBubble(canvas, center, radius, 0.25 + bubble.radius * 4);
    }
  }

  void _paintBubble(
    Canvas canvas,
    Offset center,
    double radius,
    double opacity,
  ) {
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final alpha = (opacity * 255).round();

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(radius * 0.12, 0.8)
        ..color = const Color(0xFFBFFAFF).withAlpha((alpha * 0.3).round())
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.3),
    );

    canvas.drawCircle(
      center,
      radius * 0.94,
      Paint()
        ..shader = ui.Gradient.radial(
          center.translate(-radius * 0.25, -radius * 0.3),
          radius * 1.25,
          [
            const Color(0xFFECFFFF).withAlpha((alpha * 0.12).round()),
            const Color(0xFF8BEAFF).withAlpha((alpha * 0.08).round()),
            const Color(0xFF8BEAFF).withAlpha(0),
          ],
          const [0, 0.58, 1],
        ),
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(radius * 0.065, 0.65)
        ..shader = ui.Gradient.linear(
          bounds.topLeft,
          bounds.bottomRight,
          [
            const Color(0xFFE9FFFF).withAlpha(alpha),
            const Color(0xFF8BEAFF).withAlpha((alpha * 0.3).round()),
            const Color(0xFFB6FFF8).withAlpha((alpha * 0.75).round()),
          ],
          const [0.0, 0.5, 1.0],
        ),
    );

    canvas.drawArc(
      bounds.deflate(radius * 0.16),
      math.pi * 1.12,
      math.pi * 0.38,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(radius * 0.1, 0.7)
        ..color = Colors.white.withAlpha((alpha * 0.85).round()),
    );

    canvas.drawCircle(
      center.translate(-radius * 0.3, -radius * 0.48),
      math.max(radius * 0.075, 0.6),
      Paint()..color = Colors.white.withAlpha((alpha * 0.72).round()),
    );
  }

  @override
  bool shouldRepaint(covariant _UnderwaterEffectsPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _RaySpec {
  const _RaySpec({
    required this.x,
    required this.angle,
    required this.width,
    required this.reach,
    required this.opacity,
    required this.color,
  });

  final double x;
  final double angle;
  final double width;
  final double reach;
  final double opacity;
  final Color color;
}

class _BubbleSpec {
  const _BubbleSpec({
    required this.x,
    required this.phase,
    required this.radius,
    required this.riseCycles,
    required this.sway,
  });

  final double x;
  final double phase;
  final double radius;
  final int riseCycles;
  final double sway;
}
