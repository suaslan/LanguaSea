import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Dalış planı kartının üstündeki denizaltı penceresi görseli. Altına doğru
/// kartın rengine karışır; cam ve görsel çok hafif hareket eder.
class PortholeBanner extends StatefulWidget {
  const PortholeBanner({super.key});

  @override
  State<PortholeBanner> createState() => _PortholeBannerState();
}

class _PortholeBannerState extends State<PortholeBanner>
    with SingleTickerProviderStateMixin {
  static const _asset = 'assets/images/splash/porthole_hero.jpg';
  static const _aspect = 2576 / 1449;
  static const _wall = Color(0xFF0A1118);

  // Camın görsel üzerindeki merkezi ve yarıçapı (genişliğe göre oran).
  static const _glassX = 0.656;
  static const _glassY = 0.505;
  static const _glassR = 0.136;
  static const _maxHeight = 196.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Testlerde sonsuz animasyon pumpAndSettle'ın bitmesini engeller.
    final inTest = WidgetsBinding.instance.runtimeType.toString().contains(
      'TestWidgetsFlutterBinding',
    );
    if (inTest || MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final h = math.min(constraints.maxWidth / _aspect, _maxHeight);
        final w = h * _aspect;
        return SizedBox(
          height: h,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
              stops: [0.0, 0.72, 1.0],
            ).createShader(rect),
            child: Stack(
              children: [
                const Positioned.fill(child: ColoredBox(color: _wall)),
                Positioned(
                  right: 0,
                  top: 0,
                  width: w,
                  height: h,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (rect) => const LinearGradient(
                      colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF)],
                      stops: [0.0, 0.22],
                    ).createShader(rect),
                    child: _scene(w, h),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _scene(double w, double h) => ClipRect(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final turn = 2 * math.pi * _controller.value;
        final breathe = 1.0 + 0.025 * (0.5 - 0.5 * math.cos(turn));
        final glow = 0.05 + 0.04 * math.sin(turn * 2);
        final glassSize = w * _glassR * 1.92;
        return Transform.scale(
          scale: breathe,
          alignment: Alignment(_glassX * 2 - 1, _glassY * 2 - 1),
          child: Stack(
            children: [
              Image.asset(
                _asset,
                width: w,
                height: h,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => const SizedBox.expand(),
              ),
              Positioned(
                left: w * _glassX - glassSize / 2,
                top: h * _glassY - glassSize / 2,
                width: glassSize,
                height: glassSize,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.5),
                      colors: [
                        Colors.white.withValues(alpha: glow * 2),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
