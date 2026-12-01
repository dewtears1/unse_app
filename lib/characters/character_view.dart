import 'package:flutter/material.dart';

import '../models/fortune.dart';
import 'character_art.dart';
import 'idol_avatar.dart';
import 'idol_roster.dart';
import 'illustrated_avatar.dart';

/// 일러스트가 있으면 일러스트 캐릭터, 없으면 코드로 그린 캐릭터를 보여줍니다.
class CharacterView extends StatelessWidget {
  final IdolCharacter character;
  final BuddyMood mood;
  final bool thinking;
  final double size; // 차지할 높이

  const CharacterView({
    super.key,
    required this.character,
    this.mood = BuddyMood.good,
    this.thinking = false,
    this.size = 250,
  });

  @override
  Widget build(BuildContext context) {
    final path = CharacterArt.pathFor(character, mood);
    if (path != null) {
      return IllustratedAvatar(
        image: AssetImage(path),
        mood: mood,
        thinking: thinking,
        height: size,
        energetic: character.energetic,
      );
    }
    return IdolAvatar(character: character, mood: mood, thinking: thinking, size: size);
  }
}
