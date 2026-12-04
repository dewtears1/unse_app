import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../characters/idol_roster.dart';
import '../models/fortune.dart';
import '../models/profile.dart';
import '../utils/dates.dart';
import 'saju.dart';

/// AI가 풀어 준 오늘의 깊은 운세
class AiFortune {
  final String date;
  final String headline;
  final String reading;
  final String morning;
  final String afternoon;
  final String evening;
  final List<String> solutions;
  final String avoid;
  final String luckyTip;
  final String buddy;

  const AiFortune({
    required this.date,
    required this.headline,
    required this.reading,
    required this.morning,
    required this.afternoon,
    required this.evening,
    required this.solutions,
    required this.avoid,
    required this.luckyTip,
    required this.buddy,
  });

  static AiFortune fromJson(String date, Map<String, dynamic> j) {
    final flow = (j['flow'] as Map?) ?? const {};
    String s(Object? v) => v == null ? '' : v.toString();
    return AiFortune(
      date: date,
      headline: s(j['headline']),
      reading: s(j['reading']),
      morning: s(flow['morning']),
      afternoon: s(flow['afternoon']),
      evening: s(flow['evening']),
      solutions: [for (final e in (j['solutions'] as List? ?? const [])) s(e)],
      avoid: s(j['avoid']),
      luckyTip: s(j['luckyTip']),
      buddy: s(j['buddy']),
    );
  }

  Map<String, dynamic> toJson() => {
        'headline': headline,
        'reading': reading,
        'flow': {'morning': morning, 'afternoon': afternoon, 'evening': evening},
        'solutions': solutions,
        'avoid': avoid,
        'luckyTip': luckyTip,
        'buddy': buddy,
      };
}

/// 고민 상담 한 번 (질문과 답)
class AskEntry {
  final String question;
  final String answer;
  const AskEntry(this.question, this.answer);

  Map<String, dynamic> toJson() => {'q': question, 'a': answer};
  static AskEntry fromJson(Map<String, dynamic> j) => AskEntry('${j['q'] ?? ''}', '${j['a'] ?? ''}');
}

class AskResult {
  final String answer;
  final int remaining;
  const AskResult(this.answer, this.remaining);
}

/// 서버가 거절하거나 연결이 안 될 때. [message]는 사용자에게 그대로 보여 줘도 되는 문장이에요.
class PremiumException implements Exception {
  final String code;
  const PremiumException(this.code);

  String get message => switch (code) {
        'offline' => '인터넷 연결을 확인해 주세요.',
        'timeout' => '응답이 늦어지고 있어요. 잠시 후 다시 시도해 주세요.',
        'ask_limit' => '오늘 고민 상담 3번을 모두 썼어요. 내일 다시 만나요!',
        'not_premium' => '프리미엄 구독이 필요한 기능이에요.',
        'bad_profile' => '내 정보가 비어 있어요. 설정에서 정보를 다시 확인해 주세요.',
        'empty_question' => '고민을 두 글자 이상 적어 주세요.',
        _ => '지금 AI 풀이가 몰려 있어요. 잠시 후 다시 시도해 주세요.',
      };

  @override
  String toString() => 'PremiumException($code)';
}

/// 서버로 보내는 요청. 테스트에서는 가짜로 바꿔 끼울 수 있어요.
typedef PremiumTransport = Future<(int, Map<String, dynamic>)> Function(String path, Map<String, dynamic> body);

/// 프리미엄(AI) 기능 — Cloudflare 서버와 대화하고, 받은 결과를 기기에 보관합니다.
class PremiumApi {
  static const baseUrl =
      String.fromEnvironment('API_URL', defaultValue: 'https://kpop-unse-api.dewtears.workers.dev');
  static const askLimit = 3;

  static const _kDevice = 'device_id';
  static const _kAiFortuneOld = 'ai_fortune_v1'; // 예전(오늘 하루치만) 저장 형식
  static const _kAiHistory = 'ai_history_v1';
  static const maxAiHistory = 90; // 폰에 남기는 AI 운세 기록 (일)
  static const _kAskLog = 'ask_log_v1';

  final SharedPreferences _prefs;
  final PremiumTransport _send;

  PremiumApi(this._prefs, {PremiumTransport? transport}) : _send = transport ?? _httpSend;

  static Future<PremiumApi> open() async => PremiumApi(await SharedPreferences.getInstance());

  /// 이 기기를 구분하는 무작위 번호 (개인정보 아님). 처음 한 번 만들어 저장합니다.
  String get deviceId {
    final saved = _prefs.getString(_kDevice);
    if (saved != null && saved.length >= 16) return saved;
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final r = Random.secure();
    final id = List.generate(32, (_) => chars[r.nextInt(chars.length)]).join();
    _prefs.setString(_kDevice, id);
    return id;
  }

  // ── AI 깊은 운세 (폰에 최근 90일 보관) ──
  List<Map<String, dynamic>> get _aiRaw {
    final out = <Map<String, dynamic>>[];
    try {
      final raw = _prefs.getString(_kAiHistory);
      if (raw != null) {
        for (final e in jsonDecode(raw) as List) {
          out.add(e as Map<String, dynamic>);
        }
      }
      final old = _prefs.getString(_kAiFortuneOld);
      if (old != null) {
        final j = jsonDecode(old) as Map<String, dynamic>;
        if (!out.any((e) => e['date'] == j['date'])) out.add(j);
      }
    } catch (_) {}
    out.sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
    return out;
  }

  /// 저장된 AI 운세 전체 (최신순)
  List<AiFortune> get aiHistory {
    final out = <AiFortune>[];
    for (final e in _aiRaw) {
      try {
        out.add(AiFortune.fromJson(e['date'] as String, e['body'] as Map<String, dynamic>));
      } catch (_) {}
    }
    return out;
  }

  AiFortune? aiFortuneOf(String date) {
    for (final f in aiHistory) {
      if (f.date == date) return f;
    }
    return null;
  }

  AiFortune? get todayFortune => aiFortuneOf(dateKey(kstNow()));

  Future<void> _saveAi(List<Map<String, dynamic>> list) async {
    list.sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
    await _prefs.setString(_kAiHistory, jsonEncode(list.take(maxAiHistory).toList()));
    await _prefs.remove(_kAiFortuneOld);
  }

  Future<void> deleteAiFortune(String date) =>
      _saveAi(_aiRaw.where((e) => e['date'] != date).toList());

  Future<AiFortune> fetchFortune(Profile profile, Fortune local) async {
    final cached = todayFortune;
    if (cached != null) return cached;
    final j = await _post('/v1/fortune', {'deviceId': deviceId, 'profile': payload(profile, local)});
    final body = j['fortune'];
    if (body is! Map<String, dynamic>) throw const PremiumException('bad_response');
    final date = j['date'] as String? ?? dateKey(kstNow());
    final f = AiFortune.fromJson(date, body);
    await _saveAi([
      ..._aiRaw.where((e) => e['date'] != date),
      {'date': date, 'body': body},
    ]);
    return f;
  }

  // ── 고민 상담 ───────────────────────
  Map<String, dynamic> get _askLog {
    try {
      final j = jsonDecode(_prefs.getString(_kAskLog) ?? '{}') as Map<String, dynamic>;
      if (j['date'] == dateKey(kstNow())) return j;
    } catch (_) {}
    return {'date': dateKey(kstNow()), 'items': <dynamic>[], 'remaining': askLimit};
  }

  List<AskEntry> get todayAsks =>
      [for (final e in (_askLog['items'] as List? ?? const [])) AskEntry.fromJson(e as Map<String, dynamic>)];

  int get remainingAsks => (_askLog['remaining'] as int?) ?? askLimit;

  Future<AskResult> ask(Profile profile, Fortune local, String question) async {
    final q = question.trim();
    if (q.length < 2) throw const PremiumException('empty_question');
    Map<String, dynamic> j;
    try {
      j = await _post('/v1/ask', {'deviceId': deviceId, 'profile': payload(profile, local), 'question': q});
    } on PremiumException catch (e) {
      if (e.code == 'ask_limit') await _saveAskLog(todayAsks, 0);
      rethrow;
    }
    final answer = (j['answer'] ?? '').toString();
    if (answer.isEmpty) throw const PremiumException('bad_response');
    final remaining = (j['remaining'] as num?)?.toInt() ?? max(0, remainingAsks - 1);
    await _saveAskLog([...todayAsks, AskEntry(q, answer)], remaining);
    return AskResult(answer, remaining);
  }

  Future<void> _saveAskLog(List<AskEntry> items, int remaining) => _prefs.setString(
      _kAskLog,
      jsonEncode({
        'date': dateKey(kstNow()),
        'items': [for (final e in items) e.toJson()],
        'remaining': remaining,
      }));

  // ── 서버로 보내는 정보 ─────────────────
  /// 서버에 보내는 건 별명·성별·사주 기둥·MBTI·혈액형·별자리와 앱이 계산한 오늘 운세뿐이에요.
  static Map<String, dynamic> payload(Profile p, Fortune f) {
    final c = characterFor(p.mbti, p.gender);
    const names = {'overall': '종합', 'money': '재물', 'relationship': '애정·관계', 'work': '일·학업', 'health': '건강'};
    final scores = [
      for (final e in names.entries)
        if (f.scores[e.key] != null) '${e.value} ${f.scores[e.key]}',
    ].join(' / ');
    return {
      'nickname': p.nickname,
      'gender': p.gender.name,
      'saju': p.sajuText,
      'dayMaster': p.dayMasterText,
      'mbti': p.mbti,
      'bloodType': p.bloodType,
      'zodiac': p.zodiac.name,
      'todayGanji': todayGanji(kstNow()),
      'tenGod': f.tenGod,
      'summary': f.summary,
      'scores': scores,
      'mood': f.mood.name,
      'luckyColor': f.luckyColor,
      'characterName': c.name,
      'characterTitle': c.title,
      'characterTone': toneFor(p.mbti),
    };
  }

  /// 캐릭터 말투 — T형은 자신감 있고 카리스마 있게, F형은 다정하게.
  static String toneFor(String mbti) {
    final m = mbti.toUpperCase();
    final t = m.length == 4 && m[2] == 'T';
    final e = m.startsWith('E');
    if (t) return e ? '자신감 넘치고 시원시원한 카리스마, 리드하는 말투' : '차분하고 든든한 카리스마, 확신 있는 말투';
    return e ? '밝고 다정한 응원, 친근한 말투' : '포근하고 섬세한 위로, 다정한 말투';
  }

  // ── 통신 ────────────────────────────
  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final (status, j) = await _send(path, body);
    if (status == 200) return j;
    throw PremiumException((j['error'] ?? 'http_$status').toString());
  }

  static Future<(int, Map<String, dynamic>)> _httpSend(String path, Map<String, dynamic> body) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.postUrl(Uri.parse('$baseUrl$path'));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(body)));
      final res = await req.close().timeout(const Duration(seconds: 60));
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 60));
      Map<String, dynamic> j;
      try {
        j = jsonDecode(text) as Map<String, dynamic>;
      } catch (_) {
        j = {'error': 'http_${res.statusCode}'};
      }
      return (res.statusCode, j);
    } on TimeoutException {
      throw const PremiumException('timeout');
    } on SocketException {
      throw const PremiumException('offline');
    } on HandshakeException {
      throw const PremiumException('offline');
    } on HttpException {
      throw const PremiumException('offline');
    } finally {
      client.close(force: true);
    }
  }
}
