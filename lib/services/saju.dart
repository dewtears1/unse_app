/// 사주 간지 계산 (프롬프트 변수용)
///
/// - 연주: 입춘(2/4 근사) 기준으로 해가 바뀜
/// - 월주: 절입일 근사값 기준. 절기 당일·전후 하루 출생자는 ±1일 오차 가능
/// - 일주: 2000-01-01 = 戊午일 기준
/// - 시주: 23~01시 = 子시, 당일 일간 기준 (단순 방식, 진태양시 보정 없음)
library;

const _stems = '甲乙丙丁戊己庚辛壬癸';
const _branches = '子丑寅卯辰巳午未申酉戌亥';
const _stemsKo = '갑을병정무기경신임계';
const _branchesKo = '자축인묘진사오미신유술해';
const _elements = '목목화화토토금금수수';

/// (월, 일, 월지 인덱스) — 각 절기가 시작하는 근사 날짜
const _jeolgi = [
  [1, 6, 1], [2, 4, 2], [3, 6, 3], [4, 5, 4], [5, 6, 5], [6, 6, 6],
  [7, 7, 7], [8, 8, 8], [9, 8, 9], [10, 8, 10], [11, 7, 11], [12, 7, 0],
];

class Pillar {
  final int stem;
  final int branch;
  const Pillar(this.stem, this.branch);

  String get label =>
      '${_stemsKo[stem]}${_branchesKo[branch]}(${_stems[stem]}${_branches[branch]})';
}

bool _onOrAfter(DateTime d, int month, int day) =>
    d.month > month || (d.month == month && d.day >= day);

int _mod(int a, int n) => ((a % n) + n) % n;

Pillar yearPillar(DateTime d) {
  final y = _onOrAfter(d, 2, 4) ? d.year : d.year - 1;
  final i = _mod(y - 4, 60); // 서기 4년 = 甲子년
  return Pillar(i % 10, i % 12);
}

Pillar monthPillar(DateTime d) {
  var branch = 0; // 1월 소한 이전 = 전년 子월
  for (final j in _jeolgi) {
    if (_onOrAfter(d, j[0], j[1])) branch = j[2];
  }
  final yinStem = (yearPillar(d).stem % 5) * 2 + 2; // 寅월의 천간
  final stem = _mod(yinStem + _mod(branch - 2, 12), 10);
  return Pillar(stem, branch);
}

Pillar dayPillar(DateTime d) {
  final base = DateTime.utc(2000, 1, 1);
  final target = DateTime.utc(d.year, d.month, d.day);
  final days = target.difference(base).inDays;
  final i = _mod(54 + days, 60); // 2000-01-01 = 戊午(54)
  return Pillar(i % 10, i % 12);
}

Pillar hourPillar(DateTime d, int hour) {
  final branch = ((hour + 1) ~/ 2) % 12;
  final stem = ((dayPillar(d).stem % 5) * 2 + branch) % 10;
  return Pillar(stem, branch);
}

/// 예: "연주 을해(乙亥), 월주 기묘(己卯), 일주 을사(乙巳), 시주 경진(庚辰)"
String sajuPillars(DateTime birth, int? hour) {
  final parts = [
    '연주 ${yearPillar(birth).label}',
    '월주 ${monthPillar(birth).label}',
    '일주 ${dayPillar(birth).label}',
    hour == null ? '시주 미상' : '시주 ${hourPillar(birth, hour).label}',
  ];
  return parts.join(', ');
}

/// 예: "을목(乙)"
String dayMaster(DateTime birth) {
  final s = dayPillar(birth).stem;
  return '${_stemsKo[s]}${_elements[s]}(${_stems[s]})';
}

/// 예: "병오(丙午)년 기해(己亥)월 기유(己酉)일"
String todayGanji(DateTime d) =>
    '${yearPillar(d).label}년 ${monthPillar(d).label}월 ${dayPillar(d).label}일';

String stemKo(int s) => _stemsKo[s];
String stemHanja(int s) => _stems[s];
String branchKo(int b) => _branchesKo[b];
String branchHanja(int b) => _branches[b];

/// 천간 오행: 0목 1화 2토 3금 4수
int stemElement(int s) => s ~/ 2;

/// 지지 오행
const _branchElements = [4, 2, 0, 0, 2, 1, 1, 2, 3, 3, 2, 4];
int branchElement(int b) => _branchElements[b];

/// 지지 음양: 0 양, 1 음 (子양 丑음 寅양 卯음 ...)
int branchPolarity(int b) => b % 2;
