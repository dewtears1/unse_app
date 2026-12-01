import 'package:flutter/services.dart';

import '../models/fortune.dart';
import 'idol_roster.dart';

/// assets/characters/ 에 들어 있는 일러스트를 찾아줍니다.
///
/// 파일 이름 규칙 (모두 소문자):
/// - 기본 그림:      male_enfp.png, female_infj.png
/// - 기분별 그림(선택): male_enfp_great.png, male_enfp_good.png, male_enfp_calm.png, male_enfp_care.png
/// 기분별 그림이 없으면 기본 그림을 쓰고, 기본 그림도 없으면 코드로 그린 캐릭터를 보여줘요.
class CharacterArt {
  CharacterArt._();
  static Set<String> _assets = const {};

  static Future<void> load() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _assets = manifest.listAssets().where((a) => a.startsWith('assets/characters/')).toSet();
    } catch (_) {
      _assets = const {};
    }
  }

  static String _base(IdolCharacter c) => 'assets/characters/${c.gender.name}_${c.mbti.toLowerCase()}';

  static String? pathFor(IdolCharacter c, BuddyMood mood) {
    final base = _base(c);
    final moodPath = '${base}_${mood.name}.png';
    if (_assets.contains(moodPath)) return moodPath;
    final basePath = '$base.png';
    if (_assets.contains(basePath)) return basePath;
    return null;
  }

  static int get count => _assets.where((a) => a.endsWith('.png')).length;
}
