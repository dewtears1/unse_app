import 'package:flutter/material.dart';

import '../models/fortune.dart';
import '../theme/decor.dart';
import '../theme/hanok_theme.dart';
import 'character_art.dart';
import 'character_view.dart';
import 'idol_roster.dart';

/// 캐릭터 무대. 캐릭터 전용 배경 그림이 있으면 그 위에, 없으면 일월오봉도 무대 위에 세워요.
/// 발이 바닥 선(ground)에 닿도록 아래쪽에 맞춰 배치합니다.
class CharacterStage extends StatelessWidget {
  final IdolCharacter character;
  final BuddyMood mood;
  final bool thinking;
  final double height;

  const CharacterStage({
    super.key,
    required this.character,
    this.mood = BuddyMood.good,
    this.thinking = false,
    this.height = 380,
  });

  @override
  Widget build(BuildContext context) {
    final bg = CharacterArt.backgroundFor(character);
    final layout = CharacterArt.layoutFor(character);
    final hasArt = CharacterArt.pathFor(character, mood) != null;
    // 코드로 그린 캐릭터는 정사각형 그림 안에서 발이 아래 7% 위에 있어요
    final charSize = hasArt ? height * layout.scale : height * layout.scale * 0.95;
    final footGap = hasArt ? 0.0 : charSize * 0.06;
    final bottom = (height * (1 - layout.ground) - footGap).clamp(0.0, height);

    final figure = Positioned(
      left: 0,
      right: 0,
      bottom: bottom,
      child: Align(
        alignment: Alignment(layout.x * 2 - 1, 1),
        child: CharacterView(character: character, mood: mood, thinking: thinking, size: charSize),
      ),
    );

    if (bg == null) {
      return SunMoonStage(height: height, children: [figure]);
    }
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: Hanok.geum, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          children: [
            Positioned.fill(child: Image.asset(bg, fit: BoxFit.cover, alignment: Alignment.bottomCenter)),
            figure,
          ],
        ),
      ),
    );
  }
}
