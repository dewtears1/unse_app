import 'package:flutter_test/flutter_test.dart';
import 'package:unse_app/services/claude_service.dart';
import 'package:unse_app/services/saju.dart';
import 'package:unse_app/services/zodiac.dart';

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

  test('코드블록이 붙은 응답에서도 JSON 추출', () {
    final j = extractJson('```json\n{"summary": "좋은 날", "mood": "great"}\n```');
    expect(j['summary'], '좋은 날');
  });
}
