import 'dart:math' as math;

import 'package:flutter/material.dart';

class SplashWaterPainter extends CustomPainter {
  const SplashWaterPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final lightPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x7738D7C6), Color(0x152BD8C5), Color(0x0000AABB)],
        stops: [0.0, 0.58, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    for (var i = 0; i < 3; i++) {
      final sweep = math.sin(progress * math.pi * 2 + i * 1.1) * 14;
      final path = Path()
        ..moveTo(size.width * (0.22 + i * 0.2) + sweep, -size.height * 0.05)
        ..lineTo(size.width * (0.34 + i * 0.2) + sweep, size.height * 0.66)
        ..lineTo(size.width * (0.42 + i * 0.2) + sweep, size.height * 0.66)
        ..lineTo(size.width * (0.31 + i * 0.2) + sweep, -size.height * 0.05)
        ..close();
      canvas.drawPath(path, lightPaint);
    }

    final bubblePaint = Paint()
      ..color = const Color(0x4DA5FFF2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var i = 0; i < 7; i++) {
      final seed = i * 0.137;
      final x = size.width * (0.12 + ((seed * 1.73) % 0.76));
      final y =
          size.height * (1 - ((progress * (0.12 + i * 0.008) + seed) % 1));
      final radius = 1.2 + (i % 3) * 0.7;
      canvas.drawCircle(Offset(x, y), radius, bubblePaint);
    }

    final particlePaint = Paint()..color = const Color(0x55D8FFF9);
    for (var i = 0; i < 10; i++) {
      final seed = i * 0.091;
      final x = size.width * ((0.08 + seed * 1.9) % 1);
      final drift = math.sin(progress * math.pi * 2 + i) * 3.0;
      final y =
          size.height * (1 - ((progress * (0.05 + i * 0.003) + seed) % 1));
      canvas.drawCircle(
        Offset(x + drift, y),
        i.isEven ? 0.8 : 1.1,
        particlePaint,
      );
    }
  }

  @override
  bool shouldRepaint(SplashWaterPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
