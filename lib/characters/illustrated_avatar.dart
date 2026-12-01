import 'dart:math';

import 'package:flutter/material.dart';

import '../models/fortune.dart';
import 'mood_fx.dart';

/// 일러스트(PNG) 캐릭터에 움직임을 입힙니다.
/// - great: 폴짝폴짝 뛰며 들썩, 꽃잎·반짝이
/// - good : 살랑살랑 좌우로 흔들
/// - calm : 숨 쉬듯 잔잔하게
/// - care : 살짝 기울여 다가오듯, 분홍빛 온기와 하트
/// - thinking: 고개를 갸웃, 말줄임표
/// 탭하면 점프해요.
class IllustratedAvatar extends StatefulWidget {
  final ImageProvider image;
  final BuddyMood mood;
  final bool thinking;
  final double height;
  final bool energetic;

  const IllustratedAvatar({
    super.key,
    required this.image,
    this.mood = BuddyMood.good,
    this.thinking = false,
    this.height = 340,
    this.energetic = true,
  });

  @override
  State<IllustratedAvatar> createState() => _IllustratedAvatarState();
}

class _IllustratedAvatarState extends State<IllustratedAvatar> with TickerProviderStateMixin {
  late final AnimationController _loop;
  late final AnimationController _jump;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(vsync: this, duration: _duration)..repeat();
    _jump = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  }

  Duration get _duration => Duration(milliseconds: widget.energetic ? 2400 : 3200);

  @override
  void didUpdateWidget(IllustratedAvatar old) {
    super.didUpdateWidget(old);
    if (old.energetic != widget.energetic) {
      _loop.duration = _duration;
      _loop.repeat();
    }
    if ((old.thinking && !widget.thinking) || old.mood != widget.mood) _jump.forward(from: 0);
  }

  @override
  void dispose() {
    _loop.dispose();
    _jump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final w = h * 0.8;
    return GestureDetector(
      onTap: () => _jump.forward(from: 0),
      child: SizedBox(
        width: w,
        height: h,
        child: AnimatedBuilder(
          animation: Listenable.merge([_loop, _jump]),
          builder: (context, _) {
            final m = _motion(_loop.value, _jump.isAnimating ? _jump.value : 0, h);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // 바닥 그림자
                Positioned(
                  left: w * 0.24,
                  right: w * 0.24,
                  bottom: 0,
                  height: h * 0.045,
                  child: Transform.scale(
                    scale: (1 + m.dy / (h * 0.3)).clamp(0.55, 1.0).toDouble(),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.rectangle,
                        borderRadius: const BorderRadius.all(Radius.elliptical(200, 40)),
                        gradient: RadialGradient(
                          radius: 0.6,
                          colors: [Colors.black.withValues(alpha: 0.16), Colors.black.withValues(alpha: 0)],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: MoodFxPainter(
                        t: _loop.value, mood: widget.mood, thinking: widget.thinking, front: false),
                  ),
                ),
                Positioned.fill(
                  bottom: h * 0.02,
                  child: Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.identity()
                      ..translateByDouble(0, m.dy, 0, 1)
                      ..rotateZ(m.rotate)
                      ..scaleByDouble(m.sx, m.sy, 1, 1),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: Image(
                        key: ValueKey(widget.image),
                        image: widget.image,
                        fit: BoxFit.contain,
                        alignment: Alignment.bottomCenter,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: MoodFxPainter(
                          t: _loop.value, mood: widget.mood, thinking: widget.thinking, front: true),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  _Motion _motion(double t, double jump, double h) {
    final T = t * 2 * pi; // ignore: non_constant_identifier_names
    final amp = widget.energetic ? 1.0 : 0.65;
    double dy = 0, rot = 0, sx = 1, sy = 1;
    if (widget.thinking) {
      dy = sin(T) * h * 0.004;
      rot = -0.025 + sin(T) * 0.01;
    } else {
      switch (widget.mood) {
        case BuddyMood.great:
          {
            final up = max(0.0, sin(T * 2));
            final land = max(0.0, -sin(T * 2));
            dy = -up * h * 0.05 * amp;
            rot = sin(T * 2) * 0.025 * amp;
            sy = 1 - land * 0.025;
            sx = 1 + land * 0.015;
          }
        case BuddyMood.good:
          dy = -sin(T * 2).abs() * h * 0.008;
          rot = sin(T) * 0.035 * amp;
        case BuddyMood.calm:
          sy = 1 + sin(T) * 0.012;
          sx = 1 - sin(T) * 0.006;
          dy = sin(T) * h * 0.004;
        case BuddyMood.care:
          rot = 0.04 + sin(T) * 0.015;
          dy = sin(T * 2) * h * 0.004;
      }
    }
    dy += -sin(jump * pi) * h * 0.1;
    return _Motion(dy, rot, sx, sy);
  }
}

class _Motion {
  final double dy, rotate, sx, sy;
  const _Motion(this.dy, this.rotate, this.sx, this.sy);
}
