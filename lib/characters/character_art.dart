import 'dart:convert';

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
  static Set<String> _backgrounds = const {};
  static Map<String, dynamic> _layouts = const {};

  static Future<void> load() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final all = manifest.listAssets();
      _assets = all.where((a) => a.startsWith('assets/characters/')).toSet();
      _backgrounds = all.where((a) => a.startsWith('assets/backgrounds/')).toSet();
      if (_backgrounds.contains('assets/backgrounds/layout.json')) {
        _layouts = jsonDecode(await rootBundle.loadString('assets/backgrounds/layout.json')) as Map<String, dynamic>;
      }
    } catch (_) {
      _assets = const {};
      _backgrounds = const {};
    }
  }

  static String _key(IdolCharacter c) => '${c.gender.name}_${c.mbti.toLowerCase()}';

  static String? _findBg(String stem) {
    for (final ext in const ['.webp', '.png', '.jpg']) {
      final p = 'assets/backgrounds/$stem$ext';
      if (_backgrounds.contains(p)) return p;
    }
    return null;
  }

  /// 낮(06~18시) / 밤 — 한국 시간 기준
  static bool isDay(DateTime kst) => kst.hour >= 6 && kst.hour < 18;

  /// 오늘 쓸 배경 그림.
  /// 1순위: 성별·낮밤·운세 분위기별 배경 (male_day_great_1 ~ _4). 4장 중 날짜에 따라 하나를 골라요.
  /// 2순위: 캐릭터 전용 배경 (male_enfp). 없으면 null → 기본 일월오봉도 무대.
  static String? backgroundFor(IdolCharacter c, {BuddyMood mood = BuddyMood.good, DateTime? kst}) {
    final now = kst ?? DateTime.now().toUtc().add(const Duration(hours: 9));
    final time = isDay(now) ? 'day' : 'night';
    final prefix = '${c.gender.name}_${time}_${mood.name}_';
    final options = [
      for (var i = 1; i <= 9; i++)
        if (_findBg('$prefix$i') case final p?) p,
    ];
    if (options.isNotEmpty) {
      final dayOfYear = now.difference(DateTime.utc(now.year)).inDays;
      return options[dayOfYear % options.length];
    }
    return _findBg(_key(c));
  }

  static String _stem(String path) => path.split('/').last.split('.').first;

  /// 배경마다 캐릭터를 세울 위치. layout.json 에서 바꿀 수 있어요.
  /// ground: 발이 닿는 높이(0=위, 1=아래), x: 가로 위치(0=왼쪽, 1=오른쪽), scale: 무대 높이 대비 캐릭터 키
  static StageLayout layoutFor(IdolCharacter c, {String? background}) {
    final j = ((background != null ? _layouts[_stem(background)] : null) ??
        _layouts[_key(c)] ??
        _layouts['default']) as Map<String, dynamic>?;
    double v(String k, double d) => (j?[k] as num?)?.toDouble() ?? d;
    return StageLayout(ground: v('ground', 0.95), x: v('x', 0.5), scale: v('scale', 0.86));
  }

  static String _base(IdolCharacter c) => 'assets/characters/${_key(c)}';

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

class StageLayout {
  final double ground;
  final double x;
  final double scale;
  const StageLayout({required this.ground, required this.x, required this.scale});
}
