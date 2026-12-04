import 'dart:math';

import 'package:flutter/material.dart';

import 'hanok_theme.dart';

/// 한지 질감 + 구름무늬 배경. 화면마다 Scaffold를 이걸로 감싸요.
class HanjiBackground extends StatelessWidget {
  final Widget child;
  const HanjiBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _HanjiPainter(),
        child: child,
      );
}

class _HanjiPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF8F2E5), Hanok.hanji, Color(0xFFF0E5CF)],
        ).createShader(rect),
    );
    // 한지 섬유
    final rnd = Random(7);
    final fiber = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;
    final count = (size.width * size.height / 2600).round();
    for (var i = 0; i < count; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final len = 6 + rnd.nextDouble() * 16;
      final a = rnd.nextDouble() * pi;
      fiber.color = const Color(0xFF9C8A66).withValues(alpha: 0.05 + rnd.nextDouble() * 0.06);
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + cos(a) * len / 2 + 3, y + sin(a) * len / 2 - 2, x + cos(a) * len, y + sin(a) * len),
        fiber,
      );
    }
    // 모서리 구름무늬
    final cloud = Paint()
      ..color = Hanok.geum.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    drawCloudMotif(canvas, Offset(size.width - 60, 150), 26, cloud);
    drawCloudMotif(canvas, Offset(46, size.height - 120), 30, cloud);
    drawCloudMotif(canvas, Offset(size.width - 40, size.height * 0.62), 18, cloud);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 전통 구름무늬 (소용돌이 + 꼬리)
void drawCloudMotif(Canvas canvas, Offset c, double r, Paint paint) {
  final path = Path();
  // 가운데 소용돌이
  for (var i = 0; i <= 40; i++) {
    final a = i / 40 * 2.2 * pi;
    final rr = r * 0.12 + r * 0.38 * i / 40;
    final p = c + Offset(cos(a), sin(a)) * rr;
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  canvas.drawPath(path, paint);
  // 양옆 봉우리
  canvas.drawArc(Rect.fromCircle(center: c.translate(-r * 0.75, r * 0.1), radius: r * 0.42), pi * 0.6, pi * 1.3, false, paint);
  canvas.drawArc(Rect.fromCircle(center: c.translate(r * 0.8, r * 0.05), radius: r * 0.38), -pi * 0.9, pi * 1.4, false, paint);
  // 흘러가는 꼬리
  canvas.drawPath(
    Path()
      ..moveTo(c.dx - r * 1.15, c.dy + r * 0.35)
      ..quadraticBezierTo(c.dx - r * 1.9, c.dy + r * 0.6, c.dx - r * 2.4, c.dy + r * 0.2),
    paint,
  );
}

/// 단청 띠 (머리초 문양을 단순화)
class DancheongBand extends StatelessWidget {
  final double height;
  const DancheongBand({super.key, this.height = 10});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(double.infinity, height), painter: _DancheongPainter());
}

class _DancheongPainter extends CustomPainter {
  static const _colors = [
    Hanok.cheongrok, Hanok.yeonji, Hanok.hwang, Hanok.jjok, Color(0xFFF8F4EA), Hanok.yeonji,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const unit = 30.0;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = Hanok.cheongrok);
    for (var x = 0.0; x < size.width; x += unit) {
      for (var i = 0; i < _colors.length; i++) {
        final w = unit / _colors.length;
        canvas.drawRect(Rect.fromLTWH(x + i * w, h * 0.2, w, h * 0.6), Paint()..color = _colors[i]);
      }
      // 꽃잎 점
      canvas.drawCircle(Offset(x + unit / 2, h / 2), h * 0.22, Paint()..color = Hanok.hwang);
      canvas.drawCircle(Offset(x + unit / 2, h / 2), h * 0.1, Paint()..color = Hanok.yeonji);
    }
    canvas.drawLine(Offset(0, 0.5), Offset(size.width, 0.5), Paint()..color = Hanok.meok.withValues(alpha: 0.5));
    canvas.drawLine(Offset(0, h - 0.5), Offset(size.width, h - 0.5), Paint()..color = Hanok.meok.withValues(alpha: 0.5));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 모서리에 창살 장식이 있는 한지 카드
class HanjiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  const HanjiCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color});

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _CornerPainter(),
        child: Container(
          decoration: BoxDecoration(
            color: color ?? Hanok.paper,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Hanok.geum.withValues(alpha: 0.45)),
            boxShadow: [
              BoxShadow(color: const Color(0xFF7A5C2E).withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 3)),
            ],
          ),
          padding: padding,
          child: child,
        ),
      );
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Hanok.yeonji.withValues(alpha: 0.7)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    const m = 5.0, l = 12.0, g = 3.5;
    for (final corner in [
      (Offset(m, m), 1.0, 1.0),
      (Offset(size.width - m, m), -1.0, 1.0),
      (Offset(m, size.height - m), 1.0, -1.0),
      (Offset(size.width - m, size.height - m), -1.0, -1.0),
    ]) {
      final (o, sx, sy) = corner;
      canvas.drawPath(
        Path()
          ..moveTo(o.dx + sx * l, o.dy)
          ..lineTo(o.dx, o.dy)
          ..lineTo(o.dx, o.dy + sy * l),
        p,
      );
      canvas.drawPath(
        Path()
          ..moveTo(o.dx + sx * (l - g), o.dy + sy * g)
          ..lineTo(o.dx + sx * g, o.dy + sy * g)
          ..lineTo(o.dx + sx * g, o.dy + sy * (l - g)),
        p..strokeWidth = 1.0,
      );
      p.strokeWidth = 1.6;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 매듭 장식이 달린 섹션 제목
class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 12, top: 4),
        child: Row(
          children: [
            Transform.rotate(
              angle: pi / 4,
              child: Container(width: 9, height: 9, color: Hanok.yeonji),
            ),
            const SizedBox(width: 10),
            Text(text,
                style: const TextStyle(
                    fontFamily: Hanok.serif, fontSize: 18, fontWeight: FontWeight.w700, color: Hanok.meok)),
            const SizedBox(width: 10),
            Expanded(child: Container(height: 1, color: Hanok.geum.withValues(alpha: 0.5))),
          ],
        ),
      );
}

/// 붉은 낙관(도장)
class SealStamp extends StatelessWidget {
  final String text;
  final double size;
  const SealStamp(this.text, {super.key, this.size = 30});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Hanok.yeonji,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF8E2F2C), width: 1.2),
        ),
        child: Text(text,
            style: TextStyle(
                fontFamily: Hanok.serif,
                fontFamilyFallback: Hanok.fallback,
                color: const Color(0xFFFFF4E6),
                fontSize: size * 0.55,
                fontWeight: FontWeight.w700,
                height: 1)),
      );
}

/// 일월오봉도 무대 — 캐릭터 뒤 배경. 아래쪽은 캐릭터가 설 수 있는 돌마당이에요.
class SunMoonStage extends StatelessWidget {
  final Widget? child;
  final List<Widget> children;
  final double height;
  const SunMoonStage({super.key, this.child, this.children = const [], this.height = 280});

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          border: Border.all(color: Hanok.geum, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _SunMoonPainter())),
              if (child != null)
                Positioned(left: 0, right: 0, bottom: height * 0.04, child: Center(child: child)),
              ...children,
            ],
          ),
        ),
      );
}

class _SunMoonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDCE8EE), Color(0xFFF3EEDC)],
        ).createShader(rect),
    );
    // 해(붉은 원)와 달(흰 원)
    canvas.drawCircle(Offset(w * 0.15, h * 0.2), h * 0.08, Paint()..color = const Color(0xFFD2503F));
    canvas.drawCircle(Offset(w * 0.85, h * 0.2), h * 0.08, Paint()..color = Colors.white);
    canvas.drawCircle(
        Offset(w * 0.85, h * 0.2),
        h * 0.08,
        Paint()
          ..color = const Color(0xFFC8D3DA)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    // 다섯 봉우리 (뒤 → 앞)
    void peak(double cx, double top, double halfW, Color color) {
      canvas.drawPath(
        Path()
          ..moveTo(cx - halfW, h * 0.86)
          ..quadraticBezierTo(cx - halfW * 0.35, top + h * 0.05, cx, top)
          ..quadraticBezierTo(cx + halfW * 0.35, top + h * 0.05, cx + halfW, h * 0.86)
          ..close(),
        Paint()..color = color,
      );
    }

    peak(w * 0.5, h * 0.22, w * 0.26, const Color(0xFF6FA592));
    peak(w * 0.27, h * 0.36, w * 0.2, const Color(0xFF8DBBA6));
    peak(w * 0.73, h * 0.36, w * 0.2, const Color(0xFF8DBBA6));
    peak(w * 0.08, h * 0.5, w * 0.16, const Color(0xFFA9CDB9));
    peak(w * 0.92, h * 0.5, w * 0.16, const Color(0xFFA9CDB9));
    // 물결 (봉우리 아래 멀리)
    final waveFill = Paint()..color = const Color(0xFF9CC3D4);
    canvas.drawRect(Rect.fromLTRB(0, h * 0.8, w, h * 0.86), waveFill);
    final wave = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var x = -6.0; x < w + 12; x += 14) {
      canvas.drawArc(Rect.fromCircle(center: Offset(x, h * 0.835), radius: 5), pi, pi, false, wave);
    }
    // 돌마당 (캐릭터가 서는 바닥)
    final floor = Rect.fromLTRB(0, h * 0.86, w, h);
    canvas.drawRect(
      floor,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE6D8BC), Color(0xFFD4C29E)],
        ).createShader(floor),
    );
    final joint = Paint()
      ..color = const Color(0xFFB9A57E).withValues(alpha: 0.7)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, h * 0.86), Offset(w, h * 0.86), joint..strokeWidth = 1.6);
    joint.strokeWidth = 1;
    for (final y in [0.905, 0.955]) {
      canvas.drawLine(Offset(0, h * y), Offset(w, h * y), joint);
    }
    // 원근감 있는 세로 줄눈
    for (var i = -6; i <= 6; i++) {
      final topX = w / 2 + i * w * 0.09;
      final botX = w / 2 + i * w * 0.15;
      canvas.drawLine(Offset(topX, h * 0.86), Offset(botX, h), joint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
