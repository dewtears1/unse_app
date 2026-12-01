import 'dart:math';

import 'package:flutter/material.dart';

import '../models/fortune.dart';

/// 기분에 따른 주변 효과 (꽃잎, 반짝이, 하트, 바람, 생각 중 점). 100×100 좌표로 그립니다.
class MoodFxPainter extends CustomPainter {
  final double t;
  final BuddyMood mood;
  final bool thinking;
  final bool front; // true: 캐릭터 앞에 그리는 효과, false: 뒤에 그리는 효과

  MoodFxPainter({required this.t, required this.mood, required this.thinking, required this.front});

  double get _T => t * 2 * pi;
  double _yk = 1; // 세로/가로 비율 (원이 찌그러지지 않게 균일 배율로 그림)

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    _yk = size.height / size.width;
    if (!front) {
      if (!thinking && mood == BuddyMood.great) _petals(canvas);
      if (!thinking && mood == BuddyMood.care) _glow(canvas);
    } else if (thinking) {
      _dots(canvas);
    } else {
      switch (mood) {
        case BuddyMood.great:
          _sparkles(canvas, 5);
        case BuddyMood.good:
          _sparkles(canvas, 4);
        case BuddyMood.calm:
          _breeze(canvas);
        case BuddyMood.care:
          _hearts(canvas);
      }
    }
    canvas.restore();
  }

  void _petals(Canvas canvas) {
    for (var i = 0; i < 9; i++) {
      final phase = (t + i / 9) % 1.0;
      final x = 6 + i * 11 + sin(_T + i) * 4;
      final y = (-6 + phase * 108) * _yk;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(_T + i);
      final p = Paint()..color = const Color(0xFFF6A7B8).withValues(alpha: 0.85);
      for (var k = 0; k < 5; k++) {
        final a = -pi / 2 + k * 2 * pi / 5;
        canvas.drawCircle(Offset(cos(a), sin(a)) * 1.1, 1.0, p);
      }
      canvas.restore();
    }
  }

  void _glow(Canvas canvas) {
    final a = 0.18 + 0.08 * sin(_T);
    final center = Offset(50, 45 * _yk);
    canvas.drawCircle(
      center,
      38,
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFC7D4).withValues(alpha: a),
          const Color(0x00FFC7D4),
        ]).createShader(Rect.fromCircle(center: center, radius: 38)),
    );
  }

  void _sparkles(Canvas canvas, int n) {
    const spots = [Offset(10, 22), Offset(88, 18), Offset(90, 55), Offset(8, 60), Offset(80, 82)];
    for (var i = 0; i < n; i++) {
      final tw = (sin(_T * 2 + i * 1.7) + 1) / 2;
      final c = Offset(spots[i].dx, spots[i].dy * _yk);
      final r = 1.4 + 2.2 * tw;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
          ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
          ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
          ..close(),
        Paint()..color = const Color(0xFFE9B949).withValues(alpha: 0.35 + 0.65 * tw),
      );
    }
  }

  void _hearts(Canvas canvas) {
    for (var i = 0; i < 4; i++) {
      final phase = (t + i / 4) % 1.0;
      final c = Offset(12 + i * 25 + sin(_T * 2 + i) * 3, (80 - phase * 60) * _yk);
      final r = 2.6;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy + r * 0.9)
          ..cubicTo(c.dx - r * 1.3, c.dy, c.dx - r * 0.7, c.dy - r, c.dx, c.dy - r * 0.35)
          ..cubicTo(c.dx + r * 0.7, c.dy - r, c.dx + r * 1.3, c.dy, c.dx, c.dy + r * 0.9)
          ..close(),
        Paint()..color = const Color(0xFFFF8FA8).withValues(alpha: sin(phase * pi) * 0.85),
      );
    }
  }

  void _breeze(Canvas canvas) {
    final p = Paint()
      ..color = const Color(0xFF8FB8C9).withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final dx = ((t + i / 3) % 1.0) * 16;
      final y = (20.0 + i * 25) * _yk;
      final x = (i.isEven ? 4.0 : 78.0) + dx;
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + 3, y - 2.2, x + 6, y)
          ..quadraticBezierTo(x + 9, y + 2.2, x + 12, y),
        p,
      );
    }
  }

  void _dots(Canvas canvas) {
    for (var i = 0; i < 3; i++) {
      final phase = (t * 3 - i * 0.3) % 1.0;
      final up = max(0.0, sin(phase * pi)) * 2.5;
      canvas.drawCircle(Offset(74 + i * 6, 10 - up), 1.8, Paint()..color = const Color(0xFF8C6A9E));
    }
  }

  @override
  bool shouldRepaint(MoodFxPainter old) => true;
}
