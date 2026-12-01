import 'package:flutter_test/flutter_test.dart';
import 'package:unse_app/services/saju.dart';
import 'package:unse_app/services/zodiac.dart';
import 'package:unse_app/utils/josa.dart';

void main() {
  test('사주 4기둥 (1995-03-15 07시)', () {
    expect(sajuPillars(DateTime(1995, 3, 15), 7),
        '연주 을해(乙亥), 월주 기묘(己卯), 일주 을사(乙巳), 시주 경진(庚辰)');
    expect(dayMaster(DateTime(1995, 3, 15)), '을목(乙)');
  });

  test('태어난 시간 미상', () {
    expect(sajuPillars(DateTime(1990, 8, 20), null),
        '연주 경오(庚午), 월주 갑신(甲申), 일주 정사(丁巳), 시주 미상');
  });

  test('오늘의 간지 (2026-12-01)', () {
    expect(todayGanji(DateTime(2026, 12, 1)), '병오(丙午)년 기해(己亥)월 기유(己酉)일');
  });

  test('별자리', () {
    expect(zodiacOf(DateTime(1995, 3, 15)).name, '물고기자리');
    expect(zodiacOf(DateTime(2000, 1, 5)).name, '염소자리');
    expect(zodiacOf(DateTime(2000, 12, 25)).name, '염소자리');
  });

  test('조사', () {
    expect(josa('초록', '을', '를'), '초록을');
    expect(josa('황토', '을', '를'), '황토를');
  });
}
