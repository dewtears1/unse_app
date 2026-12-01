import 'package:flutter/services.dart';

import '../models/fortune.dart';
import 'idol_roster.dart';

/// assets/characters/ 에 들어 있는 일러스트를 찾아줍니다.
///
/// 파일 이름 규칙 (모두 소문자, .webp 또는 .png):
/// - 기본 그림:        male_enfp.webp, female_infj.webp
/// - 월별 그림(선택):   male_enfp_m01.webp ~ male_enfp_m12.webp
/// - 기분별 그림(선택): male_enfp_great.webp / _good / _calm / _care
/// 우선순위: 이번 달 그림 → 기분별 그림 → 기본 그림 → 코드로 그린 캐릭터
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

  static String? _find(String stem) {
    for (final ext in const ['.webp', '.png']) {
      if (_assets.contains('$stem$ext')) return '$stem$ext';
    }
    return null;
  }

  static String? pathFor(IdolCharacter c, BuddyMood mood, {DateTime? date}) {
    final base = _base(c);
    final month = (date ?? DateTime.now()).month.toString().padLeft(2, '0');
    return _find('${base}_m$month') ?? _find('${base}_${mood.name}') ?? _find(base);
  }

  /// 도감용: 이 캐릭터의 월별 그림 (월 → 경로)
  static Map<int, String> monthlyOf(IdolCharacter c) => {
        for (var m = 1; m <= 12; m++)
          if (_find('${_base(c)}_m${m.toString().padLeft(2, '0')}') case final p?) m: p,
      };

  static int get count => _assets.where((a) => a.endsWith('.png') || a.endsWith('.webp')).length;
}
