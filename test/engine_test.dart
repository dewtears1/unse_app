import 'package:flutter_test/flutter_test.dart';
import 'package:unse_app/characters/idol_roster.dart';
import 'package:unse_app/models/fortune.dart';
import 'package:unse_app/models/profile.dart';
import 'package:unse_app/services/fortune_engine.dart';

Profile _p(String mbti, String blood, Gender g, DateTime birth) => Profile(
      nickname: '테스트',
      gender: g,
      birthDate: birth,
      birthHour: null,
      birthMinute: null,
      mbti: mbti,
      bloodType: blood,
    );

void main() {
  test('같은 사람·같은 날은 같은 운세', () {
    final p = _p('INFJ', 'A', Gender.female, DateTime(1995, 3, 15));
    final a = FortuneEngine.generate(p, DateTime(2026, 12, 1));
    final b = FortuneEngine.generate(p, DateTime(2026, 12, 1));
    expect(a.toJson(), b.toJson());
  });

  test('모든 조합에서 형식이 올바름 + 기분이 골고루 나옴', () {
    final moods = <BuddyMood, int>{};
    const mbtis = ['INTJ', 'ENFP', 'ISTJ', 'ESFP'];
    const bloods = ['A', 'B', 'O', 'AB'];
    for (var d = 0; d < 60; d++) {
      for (var i = 0; i < 4; i++) {
        final p = _p(mbtis[i], bloods[(i + d) % 4], i.isEven ? Gender.male : Gender.female,
            DateTime(1980 + i * 7, 1 + i * 3, 3 + i * 5));
        final f = FortuneEngine.generate(p, DateTime(2026, 1, 1).add(Duration(days: d)));
        expect(f.actions.length, 4);
        expect(f.actions.every((a) => a.startsWith('오늘은')), isTrue);
        expect(f.sections.length, 5);
        expect(f.scores.values.every((s) => s >= 1 && s <= 5), isTrue);
        expect(f.buddy.contains('{nick}'), isFalse);
        expect(f.summary.isNotEmpty && f.message.isNotEmpty, isTrue);
        moods[f.mood] = (moods[f.mood] ?? 0) + 1;
      }
    }
    // ignore: avoid_print
    print('기분 분포: $moods');
    expect(moods.length, greaterThanOrEqualTo(3));
  });

  test('캐릭터 32명, MBTI·성별마다 하나씩', () {
    expect(idolRoster.length, 32);
    for (final g in Gender.values) {
      expect(idolRoster.where((c) => c.gender == g).map((c) => c.mbti).toSet().length, 16);
    }
  });
}
