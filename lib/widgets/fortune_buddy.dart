import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/fortune.dart';

/// 운세 응원 캐릭터 "콩별이".
/// 머리에 작은 별을 단 동글동글한 찹쌀떡 모양이고, 기분(mood)에 따라
/// 색·표정·동작이 바뀝니다. 탭하면 폴짝 뛰어요.
class FortuneBuddy extends StatefulWidget {
  final BuddyMood mood;
  final bool thinking;
  final double size;

  const FortuneBuddy({
    super.key,
    this.mood = BuddyMood.good,
    this.thinking = false,
    this.size = 160,
  });

  @override
  State<FortuneBuddy> createState() => _FortuneBuddyState();
}

class _FortuneBuddyState extends State<FortuneBuddy>
    with TickerProviderStateMixin {
  late final AnimationController _loop;
  late final AnimationController _jump;
  Timer? _blinkTimer;
  bool _blinking = false;
  final _rand = Random();

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat();
    _jump = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 550));
    _scheduleBlink();
  }

  void _scheduleBlink() {
    _blinkTimer = Timer(Duration(milliseconds: 2200 + _rand.nextInt(2800)), () {
      if (!mounted) return;
      setState(() => _blinking = true);
      Timer(const Duration(milliseconds: 140), () {
        if (!mounted) return;
        setState(() => _blinking = false);
        _scheduleBlink();
      });
    });
  }

  @override
  void didUpdateWidget(FortuneBuddy old) {
    super.didUpdateWidget(old);
    // 결과가 막 나왔을 때 기쁘게 한 번 점프
    if (old.thinking && !widget.thinking) _jump.forward(from: 0);
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _loop.dispose();
    _jump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '응원 캐릭터 콩별이',
      child: GestureDetector(
        onTap: () => _jump.forward(from: 0),
        child: AnimatedBuilder(
          animation: Listenable.merge([_loop, _jump]),
          builder: (context, _) => CustomPaint(
            size: Size.square(widget.size),
            painter: _BuddyPainter(
              t: _loop.value,
              jump: _jump.isAnimating ? _jump.value : 0,
              blinking: _blinking,
              mood: widget.mood,
              thinking: widget.thinking,
            ),
          ),
        ),
      ),
    );
  }
}

class _Palette {
  final Color body;
  final Color bodyLight;
  final Color outline;
  const _Palette(this.body, this.bodyLight, this.outline);
}

const _palettes = {
  BuddyMood.great: _Palette(Color(0xFFFFD45E), Color(0xFFFFF1B8), Color(0xFFE0A82E)),
  BuddyMood.good: _Palette(Color(0xFFFFBFA0), Color(0xFFFFE4D6), Color(0xFFE08E6A)),
  BuddyMood.calm: _Palette(Color(0xFFC9B8F5), Color(0xFFEDE6FF), Color(0xFF9A86D6)),
  BuddyMood.care: _Palette(Color(0xFFB4D5F5), Color(0xFFE3F0FD), Color(0xFF7FA9D6)),
};

class _BuddyPainter extends CustomPainter {
  final double t; // 0~1 반복
  final double jump; // 0~1 (점프 진행)
  final bool blinking;
  final BuddyMood mood;
  final bool thinking;

  _BuddyPainter({
    required this.t,
    required this.jump,
    required this.blinking,
    required this.mood,
    required this.thinking,
  });

  static const _ink = Color(0xFF4A3B52);
  static const _blush = Color(0x66FF8FA3);
  static const _star = Color(0xFFFFC83D);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final pal = _palettes[mood]!;
    final wave = sin(t * 2 * pi);
    final speed = mood == BuddyMood.great ? 2.0 : 1.0;
    final bob = sin(t * 2 * pi * speed) * s * 0.025;
    final hop = -sin(jump * pi) * s * 0.16;
    // 착지할 때 살짝 납작해지는 느낌
    final squash = 1 + min(0.0, sin(jump * pi * 2)) * 0.08;

    final cx = s / 2;
    final cy = s * 0.6 + bob + hop;
    final w = s * 0.7;
    final h = s * 0.58 * squash;

    // 그림자
    final shadowScale = 1 - (-hop / (s * 0.16)) * 0.35;
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, s * 0.93),
          width: w * 0.75 * shadowScale,
          height: s * 0.06 * shadowScale),
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );

    // 반짝이 (좋은 날)
    if (!thinking && (mood == BuddyMood.great || mood == BuddyMood.good)) {
      final spots = [
        Offset(s * 0.12, s * 0.32),
        Offset(s * 0.88, s * 0.28),
        Offset(s * 0.9, s * 0.62),
      ];
      for (var i = 0; i < spots.length; i++) {
        final tw = (sin((t + i / 3) * 2 * pi) + 1) / 2;
        _sparkle(canvas, spots[i], s * (0.025 + 0.025 * tw),
            _star.withValues(alpha: 0.4 + 0.6 * tw));
      }
    }

    // 팔 (몸 뒤)
    final armPaint = Paint()..color = pal.body;
    final armOutline = Paint()
      ..color = pal.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.012;
    final armUp = mood == BuddyMood.great && !thinking;
    for (final side in [-1, 1]) {
      final base = Offset(cx + side * w * 0.46, cy + h * 0.05);
      final angle = armUp
          ? side * (-0.9 + 0.35 * sin(t * 2 * pi * 2 + side))
          : side * (0.5 + 0.08 * wave);
      canvas.save();
      canvas.translate(base.dx, base.dy);
      canvas.rotate(angle);
      final arm = Rect.fromCenter(
          center: Offset(side * s * 0.05, 0), width: s * 0.13, height: s * 0.08);
      canvas.drawOval(arm, armPaint);
      canvas.drawOval(arm, armOutline);
      canvas.restore();
    }

    // 몸통
    final body = Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);
    final bodyPath = Path()
      ..addRRect(RRect.fromRectAndRadius(body, Radius.elliptical(w * 0.5, h * 0.55)));
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.bodyLight, pal.body],
        ).createShader(body),
    );
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = pal.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.014,
    );
    // 하이라이트
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx - w * 0.24, cy - h * 0.28),
          width: w * 0.16,
          height: h * 0.1),
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );

    // 머리 위 별 (줄기 + 반짝이는 별)
    final top = Offset(cx, cy - h / 2);
    final starPos = Offset(cx + sin(t * 2 * pi) * s * 0.03, top.dy - s * 0.12);
    canvas.drawLine(
      top,
      starPos,
      Paint()
        ..color = pal.outline
        ..strokeWidth = s * 0.012
        ..strokeCap = StrokeCap.round,
    );
    canvas.save();
    canvas.translate(starPos.dx, starPos.dy);
    canvas.rotate(sin(t * 2 * pi) * 0.25);
    final starR = s * (0.07 + 0.008 * sin(t * 4 * pi));
    canvas.drawPath(_starPath(starR), Paint()..color = _star);
    canvas.drawPath(
      _starPath(starR),
      Paint()
        ..color = const Color(0xFFE0A21A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.01
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    // 얼굴
    final eyeY = cy - h * 0.04;
    final eyeDx = w * 0.17;
    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.018
      ..strokeCap = StrokeCap.round;
    final inkFill = Paint()..color = _ink;

    for (final side in [-1, 1]) {
      final eye = Offset(cx + side * eyeDx, eyeY);
      if (blinking) {
        canvas.drawLine(eye.translate(-s * 0.025, 0), eye.translate(s * 0.025, 0), ink);
      } else if (thinking) {
        // 위를 올려다보는 눈
        canvas.drawCircle(eye.translate(side * s * 0.006, -s * 0.012), s * 0.024, inkFill);
      } else if (mood == BuddyMood.great) {
        // ^ ^ 웃는 눈
        final p = Path()
          ..moveTo(eye.dx - s * 0.03, eye.dy + s * 0.012)
          ..quadraticBezierTo(eye.dx, eye.dy - s * 0.035, eye.dx + s * 0.03, eye.dy + s * 0.012);
        canvas.drawPath(p, ink);
      } else {
        canvas.drawCircle(eye, s * 0.026, inkFill);
        canvas.drawCircle(eye.translate(-s * 0.008, -s * 0.009), s * 0.009,
            Paint()..color = Colors.white);
      }
      // 볼터치
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx + side * w * 0.28, eyeY + h * 0.13),
            width: s * 0.08,
            height: s * 0.045),
        Paint()..color = _blush,
      );
      // 걱정 눈썹 (위로하는 날)
      if (mood == BuddyMood.care && !thinking) {
        canvas.drawLine(
          Offset(eye.dx - side * s * 0.03, eyeY - s * 0.05),
          Offset(eye.dx + side * s * 0.02, eyeY - s * 0.065),
          ink..strokeWidth = s * 0.012,
        );
        ink.strokeWidth = s * 0.018;
      }
    }

    // 입
    final mouthY = eyeY + h * 0.14;
    if (thinking) {
      canvas.drawCircle(Offset(cx, mouthY + s * 0.005), s * 0.014,
          Paint()
            ..color = _ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.012);
    } else if (mood == BuddyMood.great) {
      final p = Path()
        ..moveTo(cx - s * 0.05, mouthY - s * 0.005)
        ..quadraticBezierTo(cx, mouthY + s * 0.07, cx + s * 0.05, mouthY - s * 0.005)
        ..close();
      canvas.drawPath(p, Paint()..color = const Color(0xFFE5677A));
      canvas.drawPath(p, ink..strokeWidth = s * 0.012);
    } else {
      final wide = mood == BuddyMood.good ? 0.045 : 0.03;
      final p = Path()
        ..moveTo(cx - s * wide, mouthY)
        ..quadraticBezierTo(cx, mouthY + s * 0.035, cx + s * wide, mouthY);
      canvas.drawPath(p, ink..strokeWidth = s * 0.014);
    }

    // 위로하는 날엔 작은 하트를 안고 있어요
    if (mood == BuddyMood.care && !thinking) {
      final beat = 1 + 0.08 * sin(t * 2 * pi * 2);
      canvas.save();
      canvas.translate(cx, cy + h * 0.3);
      canvas.scale(beat);
      canvas.drawPath(_heartPath(s * 0.07), Paint()..color = const Color(0xFFFF7A93));
      canvas.restore();
    }

    // 생각 중 말줄임표
    if (thinking) {
      for (var i = 0; i < 3; i++) {
        final phase = (t * 3 - i * 0.3) % 1.0;
        final up = max(0.0, sin(phase * pi)) * s * 0.03;
        canvas.drawCircle(
          Offset(cx + s * 0.26 + i * s * 0.07, s * 0.2 - up),
          s * 0.022,
          Paint()..color = pal.outline.withValues(alpha: 0.8),
        );
      }
    }
  }

  Path _starPath(double r) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.48;
      final a = -pi / 2 + i * pi / 5;
      final pt = Offset(cos(a) * rad, sin(a) * rad);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    return p..close();
  }

  Path _heartPath(double r) => Path()
    ..moveTo(0, r * 0.9)
    ..cubicTo(-r * 1.3, 0, -r * 0.7, -r * 1.0, 0, -r * 0.35)
    ..cubicTo(r * 0.7, -r * 1.0, r * 1.3, 0, 0, r * 0.9)
    ..close();

  void _sparkle(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BuddyPainter old) => true;
}

/// 캐릭터 말풍선. 글자가 한 글자씩 타이핑되듯 나타납니다.
class BuddySpeech extends StatefulWidget {
  final String text;
  const BuddySpeech({super.key, required this.text});

  @override
  State<BuddySpeech> createState() => _BuddySpeechState();
}

class _BuddySpeechState extends State<BuddySpeech> {
  Timer? _timer;
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(BuddySpeech old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _start();
  }

  void _start() {
    _timer?.cancel();
    _shown = 0;
    final chars = widget.text.characters.length;
    _timer = Timer.periodic(const Duration(milliseconds: 35), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _shown++);
      if (_shown >= chars) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visible = widget.text.characters.take(_shown).toString();
    return GestureDetector(
      // 탭하면 바로 전체 문장 보기
      onTap: () => setState(() => _shown = widget.text.characters.length),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.25), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // 최종 높이를 미리 잡아 두어 타이핑 중 레이아웃이 흔들리지 않게 함
            Opacity(opacity: 0, child: Text(widget.text, style: _style(context))),
            Text(visible, style: _style(context)),
          ],
        ),
      ),
    );
  }

  TextStyle? _style(BuildContext context) => Theme.of(context)
      .textTheme
      .bodyLarge
      ?.copyWith(height: 1.5, fontWeight: FontWeight.w500);
}
