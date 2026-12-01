import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/fortune.dart';
import '../models/profile.dart';
import 'prompts.dart';
import 'saju.dart';

class FortuneException implements Exception {
  final String message;
  FortuneException(this.message);
  @override
  String toString() => message;
}

/// 한국 시간 기준 오늘 날짜
DateTime kstNow() => DateTime.now().toUtc().add(const Duration(hours: 9));

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

String koreanDate(DateTime d) =>
    '${d.year}년 ${d.month}월 ${d.day}일 (${_weekdays[d.weekday - 1]})';

/// 모델 응답에서 JSON 객체만 꺼냅니다. (```json 코드블록이 붙어 와도 처리)
Map<String, dynamic> extractJson(String text) {
  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start < 0 || end <= start) {
    throw FortuneException('운세 결과를 읽지 못했어요. 다시 시도해주세요.');
  }
  final decoded = jsonDecode(text.substring(start, end + 1));
  if (decoded is! Map<String, dynamic>) {
    throw FortuneException('운세 결과 형식이 올바르지 않아요.');
  }
  return decoded;
}

class ClaudeService {
  static final _endpoint = Uri.parse('https://api.anthropic.com/v1/messages');

  final String apiKey;
  final String model;
  final http.Client _client;

  ClaudeService({required this.apiKey, required this.model, http.Client? client})
      : _client = client ?? http.Client();

  Future<Fortune> todayFortune(Profile profile) async {
    final today = kstNow();
    final userPrompt = buildUserPrompt(
      p: profile,
      todayDate: koreanDate(today),
      todayGanji: todayGanji(today),
    );

    late final http.Response res;
    try {
      res = await _client
          .post(
            _endpoint,
            headers: {
              'x-api-key': apiKey,
              'anthropic-version': '2023-06-01',
              'content-type': 'application/json',
            },
            body: jsonEncode({
              'model': model,
              'max_tokens': 2000,
              'system': systemPrompt,
              'messages': [
                {'role': 'user', 'content': userPrompt},
              ],
            }),
          )
          .timeout(const Duration(seconds: 90));
    } catch (_) {
      throw FortuneException('인터넷 연결을 확인하고 다시 시도해주세요.');
    }

    final body = utf8.decode(res.bodyBytes);
    if (res.statusCode != 200) {
      throw FortuneException(_errorMessage(res.statusCode, body));
    }

    final data = jsonDecode(body) as Map<String, dynamic>;
    final text = [
      for (final block in (data['content'] as List? ?? const []))
        if (block is Map && block['type'] == 'text') block['text'] as String,
    ].join();

    return Fortune.fromJson(extractJson(text), date: dateKey(today));
  }

  String _errorMessage(int status, String body) {
    String? apiMsg;
    try {
      apiMsg = (jsonDecode(body)['error']?['message']) as String?;
    } catch (_) {}
    return switch (status) {
      401 => 'API 키가 올바르지 않아요. 설정에서 키를 확인해주세요.',
      403 => 'API 키에 이 기능을 쓸 권한이 없어요.',
      404 => '모델 이름을 찾을 수 없어요. 설정에서 모델을 확인해주세요.',
      429 => '요청이 많아 잠시 쉬어가요. 조금 뒤에 다시 시도해주세요.',
      529 || 503 => '지금 서버가 붐벼요. 잠시 후 다시 시도해주세요.',
      _ => '운세를 불러오지 못했어요 ($status)${apiMsg != null ? '\n$apiMsg' : ''}',
    };
  }
}
