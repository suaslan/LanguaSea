import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Sayfayı kaplayan sakin su altı arka planı: gerçek bir deniz görseli,
/// temaya göre renklendirme, çok yavaş kayma ve silik deniz karı.
class SeaBackground extends StatefulWidget {
  const SeaBackground({super.key});

  @override
  State<SeaBackground> createState() => _SeaBackgroundState();
}

class _SeaBackgroundState extends State<SeaBackground>
    with SingleTickerProviderStateMixin {
  static const _asset = 'assets/images/splash/underwater_background.jpg';
  static const _navy = Color(0xFF071B26);

  // Doygunluğu %85'e indirir; görsel uygulamanın renklerine yaklaşır.
  static const _desaturate = ColorFilter.matrix(<double>[
    0.88189, 0.10728, 0.01083, 0, 0, //
    0.03189, 0.95728, 0.01083, 0, 0, //
    0.03189, 0.10728, 0.86083, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 120),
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
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: _navy),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final turn = 2 * math.pi * t;
              final zoom = 1.08 + 0.05 * (0.5 - 0.5 * math.cos(turn));
              final pan = 0.3 * math.sin(turn);
              final glow = 0.035 + 0.03 * math.sin(turn * 3);
              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipRect(
                    child: Transform.scale(
                      scale: zoom,
                      child: ColorFiltered(
                        colorFilter: _desaturate,
                        child: Image.asset(
                          _asset,
                          fit: BoxFit.cover,
                          alignment: Alignment(pan, 0),
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, _, _) => const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: const Alignment(0, 0.2),
                        colors: [
                          Colors.white.withValues(alpha: glow),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                  CustomPaint(painter: _SnowPainter(t)),
                ],
              );
            },
          ),
          // Tema örtüsü: üstte ince (huzmeler görünsün), altta koyu.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66071B26),
                  Color(0x9E071B26),
                  Color(0xD9071B26),
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Suda asılı yavaşça yükselen çok silik parçacıklar (deniz karı).
class _SnowPainter extends CustomPainter {
  const _SnowPainter(this.t);

  final double t;

  static const _count = 22;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _count; i++) {
      final x0 = (i * 0.61803398875) % 1.0;
      final offset = (i * 0.38196601125 + 0.13) % 1.0;
      final radius = 0.8 + (i % 4) * 0.3;
      final p = (t + offset) % 1.0;
      final fade = math.sin(math.pi * p);
      final x = size.width * x0 + math.sin(2 * math.pi * (t * 2 + x0)) * 6;
      final y = size.height * (1.02 - 1.04 * p);
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()..color = Colors.white.withValues(alpha: 0.16 * fade),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) => oldDelegate.t != t;
}
