import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/fortune.dart';
import 'idol_roster.dart';

/// 갓 쓴 도령 / 선녀 아이돌 캐릭터 (2등신, 코드로 직접 그림).
///
/// 기분(mood)에 따라 동작이 바뀝니다.
/// - great: 두 팔 번쩍 들고 폴짝폴짝 + 매화 꽃잎
/// - good : 한 손 흔들며 살랑살랑 + 반짝이
/// - calm : 숨 쉬듯 잔잔하게
/// - care : 하트를 안고 토닥토닥, 고개를 기울여 위로
/// - thinking: 턱에 손 대고 생각 중
/// 외향형(E) 캐릭터는 동작이 크고 빠르며, 탭하면 폴짝 뜁니다.
class IdolAvatar extends StatefulWidget {
  final IdolCharacter character;
  final BuddyMood mood;
  final bool thinking;
  final double size;
  final bool animate;

  const IdolAvatar({
    super.key,
    required this.character,
    this.mood = BuddyMood.good,
    this.thinking = false,
    this.size = 200,
    this.animate = true,
  });

  @override
  State<IdolAvatar> createState() => _IdolAvatarState();
}

class _IdolAvatarState extends State<IdolAvatar> with TickerProviderStateMixin {
  late final AnimationController _loop;
  late final AnimationController _jump;
  Timer? _blinkTimer;
  bool _blinking = false;
  final _rand = Random();

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(vsync: this, duration: _loopDuration);
    _jump = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    if (widget.animate) {
      _loop.repeat();
      _scheduleBlink();
    }
  }

  Duration get _loopDuration =>
      Duration(milliseconds: widget.character.energetic ? 2200 : 3000);

  void _scheduleBlink() {
    _blinkTimer = Timer(Duration(milliseconds: 2000 + _rand.nextInt(3000)), () {
      if (!mounted) return;
      setState(() => _blinking = true);
      Timer(const Duration(milliseconds: 130), () {
        if (!mounted) return;
        setState(() => _blinking = false);
        _scheduleBlink();
      });
    });
  }

  @override
  void didUpdateWidget(IdolAvatar old) {
    super.didUpdateWidget(old);
    if (old.character.energetic != widget.character.energetic) {
      _loop.duration = _loopDuration;
      if (widget.animate) _loop.repeat();
    }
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
    final c = widget.character;
    return Semantics(
      label: '${c.title} ${c.name}',
      child: GestureDetector(
        onTap: () => _jump.forward(from: 0),
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([_loop, _jump]),
            builder: (context, _) => CustomPaint(
              size: Size.square(widget.size),
              painter: IdolPainter(
                c: c,
                t: _loop.value,
                jump: _jump.isAnimating ? _jump.value : 0,
                blinking: _blinking,
                mood: widget.mood,
                thinking: widget.thinking,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Pose { cheer, wave, rest, comfort, think }

class IdolPainter extends CustomPainter {
  final IdolCharacter c;
  final double t;
  final double jump;
  final bool blinking;
  final BuddyMood mood;
  final bool thinking;

  IdolPainter({
    required this.c,
    required this.t,
    required this.jump,
    required this.blinking,
    required this.mood,
    required this.thinking,
  });

  static const _skin = Color(0xFFFFE6D5);
  static const _skinLine = Color(0xFFE9B9A2);
  static const _ink = Color(0xFF2B2230);
  static const _blush = Color(0x70FF8FA3);
  static const _gat = Color(0xFF1D1C22);
  static const _saekdong = [
    Color(0xFFE2574C), Color(0xFFF4C74F), Color(0xFF63B77B),
    Color(0xFF4E7CC9), Color(0xFFF29BB5), Color(0xFFF8F4EA),
  ];

  double get _T => t * 2 * pi;
  double get _amp => c.energetic ? 1.0 : 0.6;

  _Pose get _pose {
    if (thinking) return _Pose.think;
    return switch (mood) {
      BuddyMood.great => _Pose.cheer,
      BuddyMood.good => _Pose.wave,
      BuddyMood.calm => _Pose.rest,
      BuddyMood.care => _Pose.comfort,
    };
  }

  Color get _hairColor =>
      c.isMale && c.mbti.endsWith('P') && c.energetic ? const Color(0xFF5B3A2C) : const Color(0xFF29252F);

  Color _shade(Color col, double amount) {
    final hsl = HSLColor.fromColor(col);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);

    final T = _T; // ignore: non_constant_identifier_names
    final pose = _pose;

    // ── 몸 전체 움직임 ──
    double bob = 0, tilt = 0, headTilt = 0;
    switch (pose) {
      case _Pose.cheer:
        bob = -max(0.0, sin(T * 2)) * 7 * _amp;
        tilt = sin(T) * 0.04 * _amp;
        headTilt = sin(T * 2) * 0.06;
      case _Pose.wave:
        bob = sin(T * 2) * 1.2;
        tilt = sin(T) * 0.07 * _amp;
        headTilt = sin(T) * 0.08;
      case _Pose.rest:
        bob = sin(T) * 0.8;
        headTilt = sin(T) * 0.03;
      case _Pose.comfort:
        bob = sin(T) * 0.6;
        tilt = 0.03;
        headTilt = 0.14 + sin(T * 2) * 0.05; // 고개를 갸웃, 끄덕끄덕
      case _Pose.think:
        bob = sin(T) * 0.5;
        headTilt = -0.1 + sin(T) * 0.03;
    }
    final float = c.isMale ? 0.0 : sin(T + 1) * 1.4; // 선녀는 둥실둥실
    final hop = -sin(jump * pi) * 12;
    final lift = bob + hop + float;

    // 그림자
    final shadowK = (1 + (bob + hop) / 30).clamp(0.5, 1.0).toDouble();
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 96.5), width: 40 * shadowK, height: 4.5 * shadowK),
      Paint()..color = Colors.black.withValues(alpha: 0.10),
    );

    // 효과 (몸 뒤)
    if (!thinking && mood == BuddyMood.great) _petals(canvas, T);

    canvas.save();
    canvas.translate(0, lift);
    canvas.translate(50, 92);
    canvas.rotate(tilt);
    canvas.translate(-50, -92);

    if (!c.isMale) _cloud(canvas, T);
    if (!c.isMale) _shawlBack(canvas, T);
    _hairBack(canvas, T, behindBody: true, headTilt: headTilt);

    if (c.isMale) {
      _maleLegs(canvas);
      _maleTop(canvas, T);
    } else {
      _skirt(canvas, T);
      _femaleTop(canvas, T);
    }

    // 팔
    final arms = _armAngles(pose, T);
    final left = _arm(canvas, -1, arms.$1);
    // 생각 중일 땐 오른손을 뺨에 대므로 머리를 그린 뒤에 그려요.
    final right = pose == _Pose.think ? Offset.zero : _arm(canvas, 1, arms.$2);

    if (pose == _Pose.comfort) {
      final mid = Offset((left.dx + right.dx) / 2, (left.dy + right.dy) / 2 - 2);
      final beat = 1 + 0.1 * sin(T * 4);
      _heart(canvas, mid, 6 * beat, const Color(0xFFFF6F8E));
    } else if (pose == _Pose.cheer) {
      _item(canvas, right.translate(0, -2), small: true);
    } else if (pose == _Pose.wave) {
      _item(canvas, left, small: false);
    } else if (pose == _Pose.rest) {
      _item(canvas, right, small: false);
    }

    if (!c.isMale) _shawlFront(canvas, T);

    // 머리
    canvas.save();
    canvas.translate(50, 53);
    canvas.rotate(headTilt);
    canvas.translate(-50, -53);
    _hairBack(canvas, T, behindBody: false, headTilt: headTilt);
    _face(canvas, T);
    _hairFront(canvas, T);
    if (c.isMale) _gatHat(canvas, T);
    canvas.restore();
    if (pose == _Pose.think) _arm(canvas, 1, arms.$2);

    canvas.restore();

    // 효과 (앞)
    if (thinking) {
      _thinkingDots(canvas, T);
    } else {
      switch (mood) {
        case BuddyMood.great:
        case BuddyMood.good:
          _sparkles(canvas, T);
        case BuddyMood.care:
          _risingHearts(canvas, T);
        case BuddyMood.calm:
          _breeze(canvas, T);
      }
    }
    canvas.restore();
  }

  // ───────────────────────── 팔 ─────────────────────────
  /// 0 = 아래로 내림, 양수 = 바깥·위로, 음수 = 몸 안쪽으로
  (double, double) _armAngles(_Pose pose, double T) {
    final a = _amp;
    return switch (pose) {
      _Pose.cheer => (1.95 + 0.35 * a * sin(T * 4 + 1), 1.95 + 0.35 * a * sin(T * 4)),
      _Pose.wave => (0.32, 2.2 + 0.38 * a * sin(T * 4)),
      _Pose.rest => (0.3 + 0.05 * sin(T), 0.3 + 0.05 * sin(T + 1.5)),
      _Pose.comfort => (-0.62, -0.62 + 0.22 * max(0.0, sin(T * 3))),
      _Pose.think => (0.3, -2.94),
    };
  }

  /// 팔을 그리고 손 위치를 돌려줍니다.
  Offset _arm(Canvas canvas, int side, double a) {
    final shoulder = Offset(50 + side * 10.5, c.isMale ? 57 : 56.5);
    final theta = -side * a;
    const len = 13.0;
    canvas.save();
    canvas.translate(shoulder.dx, shoulder.dy);
    canvas.rotate(theta);
    // 넓은 한복 소매 (배래)
    final sleeve = Path()
      ..moveTo(-3.4, 0)
      ..quadraticBezierTo(-5.6, len * 0.6, -5.0, len)
      ..lineTo(5.0, len)
      ..quadraticBezierTo(4.4, len * 0.4, 3.4, 0)
      ..close();
    if (c.saekdong) {
      canvas.save();
      canvas.clipPath(sleeve);
      for (var i = 0; i < 6; i++) {
        canvas.drawRect(Rect.fromLTWH(-7, i * len / 6, 14, len / 6 + 0.3),
            Paint()..color = _saekdong[i]);
      }
      canvas.restore();
    } else {
      canvas.drawPath(sleeve, Paint()..color = c.top);
    }
    canvas.drawPath(
        sleeve,
        Paint()
          ..color = _shade(c.top, 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7);
    // 끝동
    canvas.drawRect(Rect.fromLTRB(-5.0, len - 2.4, 5.0, len), Paint()..color = c.accent);
    // 손
    canvas.drawCircle(Offset(0, len + 2.4), 3.0, Paint()..color = _skin);
    canvas.drawCircle(
        Offset(0, len + 2.4),
        3.0,
        Paint()
          ..color = _skinLine
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5);
    canvas.restore();
    final dir = Offset(-sin(theta), cos(theta));
    return shoulder + dir * (len + 2.4);
  }

  // ───────────────────────── 몸 (도령) ─────────────────────────
  void _maleLegs(Canvas canvas) {
    final pants = Paint()..color = c.bottom;
    final line = Paint()
      ..color = _shade(c.bottom, 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    for (final x in [44.0, 56.0]) {
      final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, 81), width: 11.5, height: 17), const Radius.circular(5));
      canvas.drawRRect(r, pants);
      canvas.drawRRect(r, line);
      // 대님
      canvas.drawRect(Rect.fromCenter(center: Offset(x, 88), width: 8, height: 1.8),
          Paint()..color = c.accent);
      // 흑혜
      final shoe = Path()
        ..moveTo(x - 4.6, 92.5)
        ..quadraticBezierTo(x - 4.6, 88.8, x, 88.8)
        ..quadraticBezierTo(x + 4.2, 88.8, x + 5.4, 90.6)
        ..lineTo(x + 4.6, 92.5)
        ..close();
      canvas.drawPath(shoe, Paint()..color = _gat);
    }
  }

  void _maleTop(Canvas canvas, double T) {
    final body = Path()
      ..moveTo(39.5, 54)
      ..quadraticBezierTo(50, 51.5, 60.5, 54)
      ..lineTo(64.5, 75)
      ..quadraticBezierTo(50, 78.5, 35.5, 75)
      ..close();
    canvas.drawPath(body, Paint()..color = c.top);
    canvas.drawPath(
        body,
        Paint()
          ..color = _shade(c.top, 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7);
    _collar(canvas, bottomY: 65);
    // 세조대 (허리띠)
    canvas.drawLine(const Offset(37, 69.5), const Offset(63, 69.5),
        Paint()
          ..color = c.shawl
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round);
    final sway = sin(T) * 1.2;
    _tassel(canvas, Offset(59, 69.5), sway, c.shawl);
    _otgoreum(canvas, const Offset(53.5, 63), T, long: 11);
  }

  // ───────────────────────── 몸 (선녀) ─────────────────────────
  void _skirt(Canvas canvas, double T) {
    final swish = sin(T) * 1.6;
    final skirt = Path()
      ..moveTo(38.5, 60)
      ..quadraticBezierTo(50, 58, 61.5, 60)
      ..quadraticBezierTo(70 + swish, 76, 73 + swish, 92)
      ..quadraticBezierTo(50 + swish, 96, 27 + swish, 92)
      ..quadraticBezierTo(30 + swish, 76, 38.5, 60)
      ..close();
    canvas.drawPath(skirt, Paint()..color = c.bottom);
    // 주름
    final pleat = Paint()
      ..color = _shade(c.bottom, 0.12)
      ..strokeWidth = 0.6
      ..style = PaintingStyle.stroke;
    for (final dx in [-12.0, -6.0, 0.0, 6.0, 12.0]) {
      canvas.drawLine(Offset(50 + dx * 0.4, 62), Offset(50 + dx + swish * 0.8, 91), pleat);
    }
    // 스란단 (금박 띠)
    canvas.save();
    canvas.clipPath(skirt);
    canvas.drawRect(Rect.fromLTRB(20, 85.5, 80, 88.5), Paint()..color = const Color(0xFFE4B95B));
    for (var x = 24.0; x < 78; x += 4) {
      canvas.drawCircle(Offset(x + swish * 0.9, 87), 0.6, Paint()..color = const Color(0xFFFFF1C4));
    }
    canvas.restore();
    canvas.drawPath(
        skirt,
        Paint()
          ..color = _shade(c.bottom, 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7);
  }

  void _femaleTop(Canvas canvas, double T) {
    final body = Path()
      ..moveTo(39.5, 53.5)
      ..quadraticBezierTo(50, 51.5, 60.5, 53.5)
      ..lineTo(62, 62)
      ..quadraticBezierTo(50, 65.5, 38, 62)
      ..close();
    canvas.drawPath(body, Paint()..color = c.saekdong ? const Color(0xFFF8F4EA) : c.top);
    canvas.drawPath(
        body,
        Paint()
          ..color = _shade(c.top, 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7);
    _collar(canvas, bottomY: 61);
    _otgoreum(canvas, const Offset(53, 60.5), T, long: 16);
  }

  /// 깃과 하얀 동정 (오른쪽 섶이 왼쪽을 덮는 V자)
  void _collar(Canvas canvas, {required double bottomY}) {
    final band = Paint()
      ..color = _shade(c.top, 0.25)
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(45.5, 53), Offset(53, bottomY), band);
    canvas.drawLine(const Offset(54.5, 53), const Offset(51, 58), band);
    canvas.drawLine(
        const Offset(45.2, 52.6),
        Offset(52.4, bottomY - 0.8),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.0
          ..strokeCap = StrokeCap.round);
  }

  void _otgoreum(Canvas canvas, Offset knot, double T, {required double long}) {
    final sway = sin(T + 0.5) * 1.5;
    final p = Paint()
      ..color = c.accent
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final longPath = Path()
      ..moveTo(knot.dx, knot.dy)
      ..quadraticBezierTo(knot.dx + 2 + sway * 0.4, knot.dy + long * 0.5, knot.dx + 3 + sway, knot.dy + long);
    final shortPath = Path()
      ..moveTo(knot.dx, knot.dy)
      ..quadraticBezierTo(knot.dx + 4, knot.dy + long * 0.3, knot.dx + 6 + sway * 0.6, knot.dy + long * 0.6);
    canvas.drawPath(longPath, p);
    canvas.drawPath(shortPath, p);
    canvas.drawOval(Rect.fromCenter(center: knot, width: 4.2, height: 2.6), Paint()..color = _shade(c.accent, 0.1));
  }

  void _tassel(Canvas canvas, Offset top, double sway, Color color) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(top.translate(0, 1.2), 1.4, Paint()..color = color);
    for (var i = -1; i <= 1; i++) {
      canvas.drawLine(top.translate(i * 0.7, 2.2), top.translate(i * 1.1 + sway, 8), p);
    }
  }

  // ───────────────────────── 선녀 장식 ─────────────────────────
  void _cloud(Canvas canvas, double T) {
    final drift = sin(T) * 1.0;
    final fill = Paint()..color = Colors.white.withValues(alpha: 0.92);
    final edge = Paint()
      ..color = const Color(0xFFBFD3E6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    final puffs = [
      Offset(34 + drift, 94), Offset(42 + drift, 91.5), Offset(50 + drift, 92.5),
      Offset(58 + drift, 91), Offset(66 + drift, 93.5),
    ];
    for (final p in puffs) {
      canvas.drawCircle(p, 5.2, edge);
    }
    for (final p in puffs) {
      canvas.drawCircle(p, 5.0, fill);
    }
    // 구름 소용돌이 무늬
    canvas.drawArc(Rect.fromCircle(center: Offset(42 + drift, 92), radius: 2), 0, pi * 1.4, false, edge);
    canvas.drawArc(Rect.fromCircle(center: Offset(60 + drift, 92), radius: 2), pi, pi * 1.4, false, edge);
  }

  void _shawlBack(Canvas canvas, double T) {
    final w = sin(T) * 2;
    final p = Paint()
      ..color = c.shawl.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(30, 72 + w)
      ..quadraticBezierTo(28, 50, 50, 47.5)
      ..quadraticBezierTo(72, 50, 70, 72 - w);
    canvas.drawPath(path, p);
  }

  void _shawlFront(Canvas canvas, double T) {
    final p = Paint()
      ..color = c.shawl.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      final wave = sin(T * 1.5 + side) * 3;
      final path = Path()
        ..moveTo(50 + side * 20, 70)
        ..cubicTo(50 + side * 26, 76 + wave, 50 + side * 24, 82 - wave, 50 + side * 31, 88 + wave);
      canvas.drawPath(path, p);
    }
  }

  // ───────────────────────── 머리카락 ─────────────────────────
  void _hairBack(Canvas canvas, double T, {required bool behindBody, required double headTilt}) {
    final hair = Paint()..color = _hairColor;
    if (behindBody) {
      if (c.hair == HairStyle.longFlow) {
        final sway = sin(T) * 2;
        final path = Path()
          ..moveTo(31, 36)
          ..quadraticBezierTo(28, 62, 31 + sway, 79)
          ..quadraticBezierTo(50 + sway, 83, 69 + sway, 79)
          ..quadraticBezierTo(72, 62, 69, 36)
          ..close();
        canvas.drawPath(path, hair);
      }
      return;
    }
    // 머리 뒤쪽 볼륨
    canvas.drawOval(Rect.fromCenter(center: const Offset(50, 34), width: 41, height: 39), hair);
    switch (c.hair) {
      case HairStyle.bun:
        // 높이 올린 상투머리 + 금비녀
        canvas.drawCircle(const Offset(50, 13), 7.5, hair);
        canvas.drawLine(const Offset(40, 14.5), const Offset(60, 11.5),
            Paint()
              ..color = const Color(0xFFE2B451)
              ..strokeWidth = 1.6
              ..strokeCap = StrokeCap.round);
        canvas.drawCircle(const Offset(60.5, 11.4), 1.6, Paint()..color = c.accent);
      case HairStyle.twinBuns:
        for (final x in [35.0, 65.0]) {
          canvas.drawCircle(Offset(x, 17), 6.3, hair);
          final ribbon = Paint()..color = c.accent;
          final sway = sin(T + x) * 1.2;
          canvas.drawPath(
              Path()
                ..moveTo(x, 22)
                ..lineTo(x - 2.5 + sway, 28)
                ..lineTo(x + 0.5 + sway, 27)
                ..close(),
              ribbon);
          canvas.drawPath(
              Path()
                ..moveTo(x, 22)
                ..lineTo(x + 3 + sway, 27.5)
                ..lineTo(x + 0.8 + sway, 28)
                ..close(),
              ribbon);
        }
      default:
        break;
    }
  }

  void _hairFront(Canvas canvas, double T) {
    final hair = Paint()..color = _hairColor;
    final shine = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    switch (c.hair) {
      case HairStyle.neat:
        final p = Path()
          ..moveTo(31.5, 34)
          ..quadraticBezierTo(31, 19, 50, 18)
          ..quadraticBezierTo(69, 19, 68.5, 34)
          ..lineTo(66, 30)
          ..lineTo(62, 31)
          ..lineTo(58, 29.5)
          ..lineTo(54, 31)
          ..lineTo(50, 29.5)
          ..lineTo(46, 31)
          ..lineTo(42, 29.5)
          ..lineTo(38, 31)
          ..lineTo(34, 30)
          ..close();
        canvas.drawPath(p, hair);
      case HairStyle.curtain:
        final p = Path()
          ..moveTo(31.5, 38)
          ..quadraticBezierTo(30, 18, 50, 18)
          ..quadraticBezierTo(70, 18, 68.5, 38)
          ..quadraticBezierTo(64, 27, 51, 24)
          ..quadraticBezierTo(50.5, 23, 49, 24)
          ..quadraticBezierTo(36, 27, 31.5, 38)
          ..close();
        canvas.drawPath(p, hair);
      case HairStyle.sidePart:
        final p = Path()
          ..moveTo(31.5, 36)
          ..quadraticBezierTo(30, 18, 52, 18)
          ..quadraticBezierTo(70, 19, 68.5, 33)
          ..quadraticBezierTo(64, 25, 58, 24.5)
          ..quadraticBezierTo(46, 26, 36, 33.5)
          ..quadraticBezierTo(33, 35, 31.5, 36)
          ..close();
        canvas.drawPath(p, hair);
      case HairStyle.messy:
        final p = Path()
          ..moveTo(31, 35)
          ..quadraticBezierTo(29, 17, 50, 17)
          ..quadraticBezierTo(71, 17, 69, 35)
          ..lineTo(66, 28.5)
          ..lineTo(63.5, 32)
          ..lineTo(60, 26.5)
          ..lineTo(56, 31.5)
          ..lineTo(52, 26)
          ..lineTo(48, 31)
          ..lineTo(44, 26.5)
          ..lineTo(40.5, 31.5)
          ..lineTo(37, 27.5)
          ..lineTo(34.5, 32)
          ..close();
        canvas.drawPath(p, hair);
      case HairStyle.bun:
      case HairStyle.twinBuns:
      case HairStyle.braid:
      case HairStyle.longFlow:
        // 가르마를 탄 단정한 앞머리
        final p = Path()
          ..moveTo(31, 40)
          ..quadraticBezierTo(29, 16, 50, 16.5)
          ..quadraticBezierTo(71, 16, 69, 40)
          ..quadraticBezierTo(66, 26, 50.8, 22.5)
          ..lineTo(49.2, 22.5)
          ..quadraticBezierTo(34, 26, 31, 40)
          ..close();
        canvas.drawPath(p, hair);
        if (c.hair == HairStyle.longFlow) {
          // 어깨 앞으로 내려오는 옆머리
          final sway = sin(T) * 0.8;
          for (final side in [-1.0, 1.0]) {
            canvas.drawPath(
                Path()
                  ..moveTo(50 + side * 18.5, 36)
                  ..quadraticBezierTo(50 + side * 20.5, 48, 50 + side * 17.5 + sway, 60)
                  ..lineTo(50 + side * 14.5 + sway, 59)
                  ..quadraticBezierTo(50 + side * 16, 46, 50 + side * 15.5, 38)
                  ..close(),
                hair);
          }
        }
        if (c.hair == HairStyle.braid) {
          final sway = sin(T) * 1.2;
          for (var i = 0; i < 6; i++) {
            final y = 46.0 + i * 4.6;
            canvas.drawOval(
                Rect.fromCenter(center: Offset(66 + i * 0.5 + sway * i / 6, y), width: 5.4 - i * 0.25, height: 5.2),
                hair);
          }
          // 댕기
          final end = Offset(69 + sway, 74.5);
          final ribbon = Paint()..color = c.accent;
          canvas.drawPath(
              Path()
                ..moveTo(end.dx - 2.2, end.dy)
                ..lineTo(end.dx + 2.2, end.dy)
                ..lineTo(end.dx + 3 + sway, end.dy + 7)
                ..lineTo(end.dx + 0.4, end.dy + 5.5)
                ..lineTo(end.dx - 2.4 + sway, end.dy + 7.5)
                ..close(),
              ribbon);
        }
        // 떨잠 (머리 장식)
        _flower(canvas, const Offset(64.5, 22.5), 2.4, c.accent);
        canvas.drawCircle(const Offset(64.5, 22.5), 0.9, Paint()..color = const Color(0xFFFFE08A));
        final dangle = sin(T * 2) * 0.8;
        canvas.drawLine(const Offset(64.5, 24.5), Offset(65 + dangle, 29),
            Paint()
              ..color = const Color(0xFFE2B451)
              ..strokeWidth = 0.6);
        canvas.drawCircle(Offset(65 + dangle, 29.5), 0.9, Paint()..color = const Color(0xFFE2B451));
    }
    canvas.drawArc(Rect.fromCenter(center: const Offset(44, 24), width: 12, height: 8), pi * 1.1, 0.7, false, shine);
  }

  // ───────────────────────── 갓 ─────────────────────────
  void _gatHat(Canvas canvas, double T) {
    // 갓끈 (구슬)
    final swing = sin(T) * 0.12;
    final bead = Paint()..color = c.accent;
    final beadShine = Paint()..color = Colors.white.withValues(alpha: 0.6);
    void beads(Offset a, Offset b, int n) {
      for (var i = 0; i <= n; i++) {
        final p = Offset.lerp(a, b, i / n)!;
        canvas.drawCircle(p, 1.05, bead);
        canvas.drawCircle(p.translate(-0.3, -0.3), 0.35, beadShine);
      }
    }

    // 얼굴을 가리지 않도록 뺨 바깥으로 둘러 턱 아래에서 모이게
    void curve(Offset a, Offset ctrl, Offset b, int n) {
      for (var i = 0; i <= n; i++) {
        final u = i / n;
        final p = a * ((1 - u) * (1 - u)) + ctrl * (2 * (1 - u) * u) + b * (u * u);
        canvas.drawCircle(p, 1.05, bead);
        canvas.drawCircle(p.translate(-0.3, -0.3), 0.35, beadShine);
      }
    }

    curve(const Offset(33.5, 25), const Offset(27.5, 47), const Offset(47.5, 53), 11);
    curve(const Offset(66.5, 25), const Offset(72.5, 47), const Offset(52.5, 53), 11);
    final hang = Offset(50 + sin(swing) * 12, 52.5 + cos(swing) * 12);
    beads(const Offset(50, 52.5), hang, 5);
    _tassel(canvas, hang, sin(T) * 0.8, c.accent);

    // 모정 (갓의 윗부분)
    final crown = RRect.fromRectAndCorners(
      const Rect.fromLTRB(41, 4, 59, 20.5),
      topLeft: const Radius.circular(7),
      topRight: const Radius.circular(7),
      bottomLeft: const Radius.circular(1.5),
      bottomRight: const Radius.circular(1.5),
    );
    canvas.drawRRect(crown, Paint()..color = _gat.withValues(alpha: 0.96));
    // 갓 띠
    canvas.drawRect(const Rect.fromLTRB(41, 17.2, 59, 19.6), Paint()..color = const Color(0xFF3A3842));
    // 양태 (넓은 챙) — 살짝 비치는 말총 느낌
    final brim = Rect.fromCenter(center: const Offset(50, 21), width: 64, height: 10);
    canvas.drawOval(brim, Paint()..color = _gat.withValues(alpha: 0.88));
    final weave = Paint()
      ..color = Colors.white.withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.4;
    for (var i = 1; i < 4; i++) {
      canvas.drawOval(Rect.fromCenter(center: const Offset(50, 21), width: 64 - i * 12, height: 10 - i * 1.9), weave);
    }
    canvas.drawOval(
        brim,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6);
    // 모정 하이라이트
    canvas.drawLine(const Offset(44, 8), const Offset(44, 15),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round);
  }

  // ───────────────────────── 얼굴 ─────────────────────────
  void _face(Canvas canvas, double T) {
    // 목
    canvas.drawRect(const Rect.fromLTRB(46.5, 48, 53.5, 54), Paint()..color = _skin);
    // 귀
    for (final x in [32.5, 67.5]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 39), width: 4.5, height: 6), Paint()..color = _skin);
    }
    final face = Rect.fromCenter(center: const Offset(50, 37), width: 35, height: 32.5);
    canvas.drawOval(face, Paint()..color = _skin);
    canvas.drawOval(
        face,
        Paint()
          ..color = _skinLine
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6);

    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    final inkFill = Paint()..color = _ink;
    final white = Paint()..color = Colors.white;

    final happyEyes = !thinking &&
        (mood == BuddyMood.great || (c.eyes == EyeStyle.smile && mood != BuddyMood.care));
    for (final side in [-1.0, 1.0]) {
      final e = Offset(50 + side * 7, 38.5);
      if (blinking) {
        canvas.drawArc(Rect.fromCenter(center: e, width: 5, height: 2.6), 0.1, pi - 0.2, false, ink);
      } else if (happyEyes) {
        canvas.drawArc(Rect.fromCenter(center: e.translate(0, 0.8), width: 5.4, height: 4.4), pi + 0.15, pi - 0.3, false,
            ink..strokeWidth = 1.2);
        ink.strokeWidth = 1.0;
      } else {
        final look = thinking ? const Offset(0.4, -0.9) : Offset.zero;
        final h = c.eyes == EyeStyle.sharp ? 4.0 : 4.6;
        canvas.drawOval(Rect.fromCenter(center: e + look, width: 3.6, height: h), inkFill);
        canvas.drawCircle(e + look + const Offset(-0.7, -1.1), 0.95, white);
        canvas.drawCircle(e + look + const Offset(0.8, 0.9), 0.45, white);
        switch (c.eyes) {
          case EyeStyle.sharp:
            // 눈꼬리가 올라간 속눈썹
            canvas.drawLine(e + Offset(-side * 2.2, -1.6), e + Offset(side * 2.8, -2.6), ink);
          case EyeStyle.gentle:
            canvas.drawArc(Rect.fromCenter(center: e.translate(0, -0.4), width: 5.2, height: 5.0), pi + 0.2, pi - 0.4,
                false, ink..strokeWidth = 0.8);
            ink.strokeWidth = 1.0;
          default:
            break;
        }
      }
      // 눈썹
      final browY = 32.4;
      final worried = mood == BuddyMood.care && !thinking;
      final inner = Offset(50 + side * 4.4, browY + (worried ? -1.4 : 0.2));
      final outer = Offset(50 + side * 9.2, browY + (worried ? 0.6 : (c.eyes == EyeStyle.sharp ? -0.9 : -0.3)));
      canvas.drawLine(inner, outer, Paint()
        ..color = _hairColor
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round);
      // 볼터치
      canvas.drawOval(Rect.fromCenter(center: Offset(50 + side * 10.2, 43.6), width: 5.2, height: 2.6),
          Paint()..color = _blush);
    }

    // 입
    if (thinking) {
      canvas.drawCircle(const Offset(51, 45.5), 0.9, ink..strokeWidth = 0.8);
    } else {
      switch (mood) {
        case BuddyMood.great:
          final m = Path()
            ..moveTo(46.6, 44.2)
            ..quadraticBezierTo(50, 50.2, 53.4, 44.2)
            ..close();
          canvas.drawPath(m, Paint()..color = const Color(0xFFD9566E));
          canvas.drawOval(Rect.fromCenter(center: const Offset(50, 47.4), width: 3, height: 1.6),
              Paint()..color = const Color(0xFFFF9BAE));
        case BuddyMood.good:
          canvas.drawPath(
              Path()
                ..moveTo(46.6, 44.4)
                ..quadraticBezierTo(50, 47.8, 53.4, 44.4),
              ink..strokeWidth = 1.0);
        case BuddyMood.calm:
          canvas.drawPath(
              Path()
                ..moveTo(47.8, 44.9)
                ..quadraticBezierTo(50, 46.6, 52.2, 44.9),
              ink..strokeWidth = 0.9);
        case BuddyMood.care:
          canvas.drawPath(
              Path()
                ..moveTo(47.6, 45.2)
                ..quadraticBezierTo(50, 46.8, 52.4, 45.2),
              ink..strokeWidth = 0.9);
      }
    }
  }

  // ───────────────────────── 소품 ─────────────────────────
  void _item(Canvas canvas, Offset hand, {required bool small}) {
    final k = small ? 0.8 : 1.0;
    canvas.save();
    canvas.translate(hand.dx, hand.dy);
    canvas.scale(k);
    final wobble = sin(_T * 2) * 0.12;
    switch (c.item) {
      case Accessory.fan:
        canvas.rotate(-0.3 + wobble);
        final rect = Rect.fromCircle(center: Offset.zero, radius: 11);
        canvas.drawArc(rect, -pi * 0.85, pi * 0.7, true, Paint()..color = c.shawl);
        canvas.drawArc(
            Rect.fromCircle(center: Offset.zero, radius: 4), -pi * 0.85, pi * 0.7, true, Paint()..color = const Color(0xFFF8F4EA));
        final rib = Paint()
          ..color = _shade(c.shawl, 0.25)
          ..strokeWidth = 0.4;
        for (var i = 0; i <= 6; i++) {
          final a = -pi * 0.85 + pi * 0.7 * i / 6;
          canvas.drawLine(Offset.zero, Offset(cos(a) * 11, sin(a) * 11), rib);
        }
        _flower(canvas, Offset(cos(-pi / 2) * 7.5, sin(-pi / 2) * 7.5), 1.6, c.accent);
      case Accessory.scroll:
        canvas.rotate(-0.4);
        canvas.drawRect(const Rect.fromLTRB(-2.2, -9, 2.2, 3), Paint()..color = const Color(0xFFF5ECD7));
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-3.2, -10.5, 3.2, -8.5), const Radius.circular(1)),
            Paint()..color = const Color(0xFF8B5A2B));
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-3.2, 2.5, 3.2, 4.5), const Radius.circular(1)),
            Paint()..color = const Color(0xFF8B5A2B));
        final txt = Paint()
          ..color = _ink.withValues(alpha: 0.6)
          ..strokeWidth = 0.4;
        for (var y = -7.0; y < 1; y += 2) {
          canvas.drawLine(Offset(-1.2, y), Offset(1.2, y), txt);
        }
      case Accessory.brush:
        canvas.rotate(0.5 + wobble);
        canvas.drawLine(const Offset(0, 4), const Offset(0, -9),
            Paint()
              ..color = const Color(0xFF8B5A2B)
              ..strokeWidth = 1.4
              ..strokeCap = StrokeCap.round);
        canvas.drawPath(
            Path()
              ..moveTo(-1.3, -9)
              ..quadraticBezierTo(0, -14, 1.3, -9)
              ..close(),
            Paint()..color = _ink);
      case Accessory.flute:
        canvas.rotate(-1.0 + wobble);
        canvas.drawLine(const Offset(0, 8), const Offset(0, -12),
            Paint()
              ..color = const Color(0xFFB8874A)
              ..strokeWidth = 1.8
              ..strokeCap = StrokeCap.round);
        for (var y = -9.0; y < 4; y += 2.6) {
          canvas.drawCircle(Offset(0, y), 0.35, Paint()..color = _ink);
        }
        _tassel(canvas, const Offset(0, 8), 0.5, c.accent);
      case Accessory.flower:
        canvas.drawLine(const Offset(0, 3), const Offset(0, -6),
            Paint()
              ..color = const Color(0xFF5C9A5C)
              ..strokeWidth = 0.9);
        _flower(canvas, const Offset(0, -8), 3.4, c.accent == const Color(0xFFF8F4EA) ? const Color(0xFFF7BCCB) : c.accent);
        canvas.drawCircle(const Offset(0, -8), 1.2, Paint()..color = const Color(0xFFFFE08A));
      case Accessory.lantern:
        // 청사초롱
        final swing = sin(_T * 2) * 0.15;
        canvas.rotate(swing);
        canvas.drawLine(Offset.zero, const Offset(0, 4), Paint()
          ..color = const Color(0xFF6B4A2B)
          ..strokeWidth = 0.6);
        final body = RRect.fromRectAndRadius(const Rect.fromLTRB(-4.5, 4, 4.5, 15), const Radius.circular(3));
        canvas.save();
        canvas.clipRRect(body);
        canvas.drawRect(const Rect.fromLTRB(-5, 4, 5, 9.5), Paint()..color = const Color(0xFFD2443A));
        canvas.drawRect(const Rect.fromLTRB(-5, 9.5, 5, 15), Paint()..color = const Color(0xFF3B5BA5));
        canvas.restore();
        canvas.drawRRect(body, Paint()
          ..color = const Color(0xFFFFE8A3).withValues(alpha: 0.35 + 0.2 * sin(_T * 3)));
        canvas.drawRect(const Rect.fromLTRB(-3, 3, 3, 4.5), Paint()..color = const Color(0xFF6B4A2B));
        _tassel(canvas, const Offset(0, 15), swing * 3, const Color(0xFFD2443A));
      case Accessory.norigae:
        canvas.drawCircle(const Offset(0, 3), 2.2, Paint()..color = const Color(0xFF9FD8C8));
        canvas.drawCircle(const Offset(0, 3), 1.0, Paint()..color = const Color(0xFFDDA83F));
        _tassel(canvas, const Offset(0, 4.5), sin(_T * 2) * 1.0, c.accent);
      case Accessory.moon:
        canvas.translate(0, -7);
        final moon = Path()
          ..addOval(Rect.fromCircle(center: Offset.zero, radius: 5))
          ..addOval(Rect.fromCircle(center: const Offset(2.4, -1.4), radius: 4.2));
        moon.fillType = PathFillType.evenOdd;
        canvas.drawPath(moon, Paint()..color = const Color(0xFFF4D774));
      case Accessory.star:
        canvas.translate(0, -7);
        canvas.rotate(_T * 0.5);
        canvas.drawPath(_starPath(5), Paint()..color = const Color(0xFFF4C74F));
      case Accessory.peach:
        canvas.translate(0, -4);
        canvas.drawPath(
            Path()
              ..moveTo(0, 4)
              ..cubicTo(-6, 2, -5, -5, 0, -3.6)
              ..cubicTo(5, -5, 6, 2, 0, 4)
              ..close(),
            Paint()..color = const Color(0xFFFFA8A0));
        canvas.drawOval(Rect.fromCenter(center: const Offset(2.6, -4.6), width: 4, height: 2),
            Paint()..color = const Color(0xFF6DAE6D));
    }
    canvas.restore();
  }

  // ───────────────────────── 효과 ─────────────────────────
  void _petals(Canvas canvas, double T) {
    for (var i = 0; i < 7; i++) {
      final phase = (t + i / 7) % 1.0;
      final x = 8 + i * 13.5 + sin(T + i) * 4;
      final y = -5 + phase * 100;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(T + i);
      _flower(canvas, Offset.zero, 2.2, const Color(0xFFF6A7B8).withValues(alpha: 0.85));
      canvas.restore();
    }
  }

  void _sparkles(Canvas canvas, double T) {
    const spots = [Offset(10, 34), Offset(90, 28), Offset(88, 62), Offset(14, 66)];
    for (var i = 0; i < spots.length; i++) {
      final tw = (sin(T * 2 + i * 1.7) + 1) / 2;
      _sparkle(canvas, spots[i], 1.6 + 2.2 * tw, const Color(0xFFE9B949).withValues(alpha: 0.35 + 0.65 * tw));
    }
  }

  void _risingHearts(Canvas canvas, double T) {
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1.0;
      final x = 16 + i * 34 + sin(T * 2 + i) * 3;
      final y = 70 - phase * 50;
      final alpha = sin(phase * pi);
      _heart(canvas, Offset(x, y), 3.2, const Color(0xFFFF8FA8).withValues(alpha: alpha * 0.8));
    }
  }

  void _breeze(Canvas canvas, double T) {
    final p = Paint()
      ..color = const Color(0xFF8FB8C9).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 2; i++) {
      final dx = ((t + i * 0.5) % 1.0) * 14;
      final y = 30.0 + i * 30;
      final x = i == 0 ? 6 + dx : 80 + dx * 0.6;
      canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..quadraticBezierTo(x + 3, y - 2.5, x + 6, y)
            ..quadraticBezierTo(x + 9, y + 2.5, x + 12, y),
          p);
    }
  }

  void _thinkingDots(Canvas canvas, double T) {
    for (var i = 0; i < 3; i++) {
      final phase = (t * 3 - i * 0.3) % 1.0;
      final up = max(0.0, sin(phase * pi)) * 3;
      canvas.drawCircle(Offset(72 + i * 6.5, 12 - up), 2, Paint()..color = const Color(0xFF8C6A9E));
    }
  }

  // ───────────────────────── 도형 ─────────────────────────
  void _flower(Canvas canvas, Offset c0, double r, Color color) {
    final p = Paint()..color = color;
    for (var i = 0; i < 5; i++) {
      final a = -pi / 2 + i * 2 * pi / 5;
      canvas.drawCircle(c0 + Offset(cos(a), sin(a)) * r * 0.55, r * 0.5, p);
    }
  }

  void _heart(Canvas canvas, Offset c0, double r, Color color) {
    canvas.drawPath(
        Path()
          ..moveTo(c0.dx, c0.dy + r * 0.9)
          ..cubicTo(c0.dx - r * 1.3, c0.dy, c0.dx - r * 0.7, c0.dy - r, c0.dx, c0.dy - r * 0.35)
          ..cubicTo(c0.dx + r * 0.7, c0.dy - r, c0.dx + r * 1.3, c0.dy, c0.dx, c0.dy + r * 0.9)
          ..close(),
        Paint()..color = color);
  }

  void _sparkle(Canvas canvas, Offset c0, double r, Color color) {
    canvas.drawPath(
        Path()
          ..moveTo(c0.dx, c0.dy - r)
          ..quadraticBezierTo(c0.dx, c0.dy, c0.dx + r, c0.dy)
          ..quadraticBezierTo(c0.dx, c0.dy, c0.dx, c0.dy + r)
          ..quadraticBezierTo(c0.dx, c0.dy, c0.dx - r, c0.dy)
          ..quadraticBezierTo(c0.dx, c0.dy, c0.dx, c0.dy - r)
          ..close(),
        Paint()..color = color);
  }

  Path _starPath(double r) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.48;
      final a = -pi / 2 + i * pi / 5;
      if (i == 0) {
        p.moveTo(cos(a) * rad, sin(a) * rad);
      } else {
        p.lineTo(cos(a) * rad, sin(a) * rad);
      }
    }
    return p..close();
  }

  @override
  bool shouldRepaint(IdolPainter old) => true;
}
