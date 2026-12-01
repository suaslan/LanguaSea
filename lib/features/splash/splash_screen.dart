import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import 'splash_constants.dart';
import 'splash_painters.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _motionController;
  late final AnimationController _brandController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _nameOpacity;
  late final Animation<Offset> _nameOffset;
  bool _preloadingStarted = false;

  @override
  void initState() {
    super.initState();
    _motionController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _brandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    _logoScale = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(
        parent: _brandController,
        curve: const Interval(0.12, 0.58, curve: Curves.easeOutCubic),
      ),
    );
    _logoOpacity = CurvedAnimation(
      parent: _brandController,
      curve: const Interval(0.08, 0.48, curve: Curves.easeOut),
    );
    _nameOpacity = CurvedAnimation(
      parent: _brandController,
      curve: const Interval(0.62, 0.88, curve: Curves.easeOut),
    );
    _nameOffset = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _brandController,
            curve: const Interval(0.62, 0.92, curve: Curves.easeOutCubic),
          ),
        );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_preloadingStarted) return;
    _preloadingStarted = true;
    _preloadAndStart();
  }

  Future<void> _preloadAndStart() async {
    await Future.wait([
      precacheImage(const AssetImage(SplashAssets.background), context),
      precacheImage(const AssetImage(SplashAssets.logo), context),
      precacheImage(const AssetImage(SplashAssets.turtleShell), context),
    ]);
    if (!mounted) return;
    await _brandController.forward();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  void dispose() {
    _brandController.dispose();
    _motionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final systemOverlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: const Color(0xFF061F2A),
      systemNavigationBarIconBrightness: Brightness.light,
    );
    SystemChrome.setSystemUIOverlayStyle(systemOverlay);

    return Scaffold(
      backgroundColor: const Color(0xFF062B36),
      body: SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final logoWidth = (width * 0.34).clamp(118.0, 168.0);
            final turtleWidth = (width * 0.44).clamp(176.0, 238.0);
            final turtleHeight = turtleWidth * (350 / 400);

            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: Image.asset(
                    SplashAssets.background,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.high,
                  ),
                ),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _motionController,
                    builder: (context, child) {
                      return CustomPaint(
                        painter: SplashWaterPainter(
                          progress: _motionController.value,
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  left: (width - turtleWidth) * 0.5,
                  top: height * 0.435,
                  width: turtleWidth,
                  height: turtleHeight,
                  child: RepaintBoundary(
                    child: _TurtleLayer(
                      progress: _motionController,
                      turtleWidth: turtleWidth,
                      turtleHeight: turtleHeight,
                    ),
                  ),
                ),
                Positioned(
                  left: (width - logoWidth) * 0.5,
                  top: height * 0.675,
                  width: logoWidth,
                  child: AnimatedBuilder(
                    animation: _brandController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _logoOpacity.value,
                        child: Transform.scale(
                          scale: _logoScale.value,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                SplashAssets.logo,
                                width: logoWidth,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                              ),
                              const SizedBox(height: 10),
                              SlideTransition(
                                position: _nameOffset,
                                child: FadeTransition(
                                  opacity: _nameOpacity,
                                  child: const Text(
                                    'LanguaSea',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Color(0xFFF2FAF9),
                                      fontFamily: 'BricolageGrotesque',
                                      fontSize: 24,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.8,
                                      shadows: [
                                        Shadow(
                                          color: Color(0x336AF0DF),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TurtleLayer extends StatelessWidget {
  const _TurtleLayer({
    required this.progress,
    required this.turtleWidth,
    required this.turtleHeight,
  });

  final Animation<double> progress;
  final double turtleWidth;
  final double turtleHeight;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) {
        final value = progress.value * math.pi * 2;
        final bodyY = math.sin(value * 0.9) * 2.4;
        final bodyAngle = math.sin(value * 0.7) * 0.018;
        final frontAngle = math.sin(value * 1.35 + 0.4) * 0.105;
        final backLeftAngle = math.sin(value * 1.18 + 1.8) * 0.09;
        final backRightAngle = math.sin(value * 1.18 + 0.3) * 0.09;

        return Transform.translate(
          offset: Offset(math.sin(value * 0.45) * 3.0, bodyY),
          child: Transform.rotate(
            angle: bodyAngle,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  SplashAssets.turtleShell,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
                Image.asset(
                  SplashAssets.turtleHead,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
                Transform(
                  alignment: const Alignment(-0.65, -0.05),
                  transform: Matrix4.rotationZ(frontAngle),
                  child: Image.asset(
                    SplashAssets.turtleFrontLeft,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.high,
                  ),
                ),
                Transform(
                  alignment: const Alignment(0.05, -0.18),
                  transform: Matrix4.rotationZ(backLeftAngle),
                  child: Image.asset(
                    SplashAssets.turtleBackLeft,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.high,
                  ),
                ),
                Transform(
                  alignment: const Alignment(0.25, -0.15),
                  transform: Matrix4.rotationZ(backRightAngle),
                  child: Image.asset(
                    SplashAssets.turtleBackRight,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
