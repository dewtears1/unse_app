import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_app/models/profile.dart';
import 'package:unse_app/services/fortune_engine.dart';
import 'package:unse_app/services/premium_api.dart';
import 'package:unse_app/utils/dates.dart';

const sampleFortune = {
  'headline': '작은 용기가 큰 기회로',
  'reading': '풀이',
  'flow': {'morning': '아침', 'afternoon': '오후', 'evening': '저녁'},
  'solutions': ['하나', '둘', '셋'],
  'avoid': '과속',
  'luckyTip': '초록 소품',
  'buddy': '화이팅!',
};

final profile = Profile(
  nickname: '대권',
  gender: Gender.male,
  birthDate: DateTime(1994, 12, 30),
  birthHour: null,
  birthMinute: null,
  mbti: 'INTJ',
  bloodType: 'A',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('기기 번호는 한 번 만들면 그대로', () async {
    final api = PremiumApi(await SharedPreferences.getInstance(), transport: (_, __) async => (200, <String, dynamic>{}));
    final id = api.deviceId;
    expect(RegExp(r'^[A-Za-z0-9]{32}$').hasMatch(id), isTrue);
    expect(api.deviceId, id);
  });

  test('서버로 보내는 정보가 서버 검증을 통과하는 모양', () {
    final local = FortuneEngine.generate(profile, kstNow());
    final p = PremiumApi.payload(profile, local);
    expect(p['mbti'], 'INTJ');
    expect(p['gender'], 'male');
    expect((p['saju'] as String).isNotEmpty, isTrue);
    expect(p['characterTone'], contains('카리스마'));
    expect(p.containsKey('birthDate'), isFalse); // 생년월일 원본은 보내지 않아요
  });

  test('깊은 운세: 받아서 저장하고, 같은 날엔 다시 부르지 않음', () async {
    var calls = 0;
    final api = PremiumApi(await SharedPreferences.getInstance(), transport: (path, body) async {
      calls++;
      expect(path, '/v1/fortune');
      return (200, {'date': dateKey(kstNow()), 'cached': false, 'fortune': sampleFortune});
    });
    final local = FortuneEngine.generate(profile, kstNow());
    final f = await api.fetchFortune(profile, local);
    expect(f.headline, '작은 용기가 큰 기회로');
    expect(f.solutions.length, 3);
    await api.fetchFortune(profile, local);
    expect(calls, 1);
    expect(api.todayFortune?.evening, '저녁');
  });

  test('서버 오류는 알아듣기 쉬운 문장으로', () async {
    final api = PremiumApi(await SharedPreferences.getInstance(),
        transport: (_, __) async => (502, {'error': 'ai_unavailable'}));
    final local = FortuneEngine.generate(profile, kstNow());
    await expectLater(
      api.fetchFortune(profile, local),
      throwsA(isA<PremiumException>().having((e) => e.message, 'message', contains('잠시 후'))),
    );
  });

  test('고민 상담: 기록이 쌓이고 남은 횟수가 줄어듦, 한도면 0', () async {
    var n = 3;
    final api = PremiumApi(await SharedPreferences.getInstance(), transport: (path, body) async {
      if (n == 0) return (429, {'error': 'ask_limit', 'remaining': 0});
      n--;
      return (200, {'answer': '답 ${body['question']}', 'remaining': n, 'limit': 3});
    });
    final local = FortuneEngine.generate(profile, kstNow());
    expect(api.remainingAsks, 3);
    await api.ask(profile, local, '첫 질문');
    await api.ask(profile, local, '두번째 질문');
    expect(api.todayAsks.length, 2);
    expect(api.todayAsks.last.answer, '답 두번째 질문');
    expect(api.remainingAsks, 1);
    await api.ask(profile, local, '세번째');
    await expectLater(api.ask(profile, local, '네번째'), throwsA(isA<PremiumException>()));
    expect(api.remainingAsks, 0);
    await expectLater(api.ask(profile, local, ' '), throwsA(isA<PremiumException>()));
  });

  test('AI 운세 기록: 폰에 최근 90일만, 예전 저장 형식도 이어받음', () async {
    SharedPreferences.setMockInitialValues({
      'ai_fortune_v1': '{"date":"2026-01-01","body":{"headline":"예전 것"}}',
    });
    var day = DateTime(2026, 2, 1);
    final api = PremiumApi(await SharedPreferences.getInstance(), transport: (path, body) async {
      day = day.add(const Duration(days: 1));
      return (200, {'date': dateKey(day), 'fortune': sampleFortune});
    });
    expect(api.aiHistory.single.headline, '예전 것');
    final local = FortuneEngine.generate(profile, kstNow());
    for (var i = 0; i < 95; i++) {
      await api.fetchFortune(profile, local);
    }
    final h = api.aiHistory;
    expect(h.length, PremiumApi.maxAiHistory);
    expect(h.first.date, dateKey(day)); // 최신순
    expect(h.any((f) => f.headline == '예전 것'), isFalse); // 가장 오래된 것부터 밀려남
    await api.deleteAiFortune(h.first.date);
    expect(api.aiFortuneOf(h.first.date), isNull);
  });
}
