/// 양력 생일로 서양 별자리와 참고 정보를 구합니다.
class ZodiacSign {
  final String name;
  final String symbol;
  final String house;
  final String ruler;
  final String element;
  final String trait;

  const ZodiacSign(this.name, this.symbol, this.house, this.ruler,
      this.element, this.trait);

  String get info => '$house, 수호성 $ruler, $element의 별자리, $trait';
}

// (시작 월, 시작 일, 별자리) — 시작일 순서
const _signs = <(int, int, ZodiacSign)>[
  (1, 20, ZodiacSign('물병자리', '♒', '11궁', '천왕성', '공기', '독창성과 우정')),
  (2, 19, ZodiacSign('물고기자리', '♓', '12궁', '해왕성', '물', '직관과 공감')),
  (3, 21, ZodiacSign('양자리', '♈', '1궁', '화성', '불', '시작과 추진력')),
  (4, 20, ZodiacSign('황소자리', '♉', '2궁', '금성', '흙', '안정과 감각')),
  (5, 21, ZodiacSign('쌍둥이자리', '♊', '3궁', '수성', '공기', '호기심과 소통')),
  (6, 22, ZodiacSign('게자리', '♋', '4궁', '달', '물', '보살핌과 안식')),
  (7, 23, ZodiacSign('사자자리', '♌', '5궁', '태양', '불', '표현과 자신감')),
  (8, 23, ZodiacSign('처녀자리', '♍', '6궁', '수성', '흙', '세심함과 루틴')),
  (9, 23, ZodiacSign('천칭자리', '♎', '7궁', '금성', '공기', '조화와 관계')),
  (10, 23, ZodiacSign('전갈자리', '♏', '8궁', '명왕성', '물', '집중과 깊이')),
  (11, 22, ZodiacSign('사수자리', '♐', '9궁', '목성', '불', '탐험과 낙관')),
  (12, 22, ZodiacSign('염소자리', '♑', '10궁', '토성', '흙', '책임과 성취')),
];

ZodiacSign zodiacOf(DateTime d) {
  // 1/1~1/19는 염소자리
  var result = _signs.last.$3;
  for (final (m, day, sign) in _signs) {
    if (d.month > m || (d.month == m && d.day >= day)) result = sign;
  }
  return result;
}
