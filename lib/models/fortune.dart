/// 캐릭터 표정·색을 정하는 오늘의 기분
enum BuddyMood { great, good, calm, care }

BuddyMood moodFromString(String? s) => switch (s) {
      'great' => BuddyMood.great,
      'good' => BuddyMood.good,
      'care' => BuddyMood.care,
      _ => BuddyMood.calm,
    };

class FortuneSection {
  final String key;
  final String title;
  final String emoji;
  final int score; // 1~5
  final String text;

  const FortuneSection(this.key, this.title, this.emoji, this.score, this.text);
}

class Fortune {
  final String date; // yyyy-MM-dd (KST)
  final String summary;
  final Map<String, String> fortune;
  final Map<String, int> scores;
  final List<String> actions;
  final String message;
  final BuddyMood mood;
  final String buddy;
  final String note;
  final String tenGod; // 오늘의 십신 (예: 상관)
  final String luckyColor; // 오늘의 행운 색

  const Fortune({
    required this.date,
    required this.summary,
    required this.fortune,
    required this.scores,
    required this.actions,
    required this.message,
    required this.mood,
    required this.buddy,
    required this.note,
    this.tenGod = '',
    this.luckyColor = '',
  });

  static const _sectionMeta = [
    ('overall', '종합운', '🌈'),
    ('money', '재물운', '💰'),
    ('relationship', '연애·인간관계운', '💞'),
    ('work', '직장·학업운', '📚'),
    ('health', '건강운', '🍀'),
  ];

  List<FortuneSection> get sections => [
        for (final (key, title, emoji) in _sectionMeta)
          if ((fortune[key] ?? '').isNotEmpty)
            FortuneSection(key, title, emoji, scores[key] ?? 3, fortune[key]!),
      ];

  Map<String, dynamic> toJson() => {
        'date': date,
        'summary': summary,
        'fortune': fortune,
        'scores': scores,
        'actions': actions,
        'message': message,
        'mood': mood.name,
        'buddy': buddy,
        'note': note,
        'tenGod': tenGod,
        'luckyColor': luckyColor,
      };

  factory Fortune.fromJson(Map<String, dynamic> j, {String? date}) {
    final f = (j['fortune'] as Map?) ?? const {};
    final s = (j['scores'] as Map?) ?? const {};
    return Fortune(
      date: date ?? j['date'] as String? ?? '',
      summary: (j['summary'] ?? '').toString(),
      fortune: {for (final e in f.entries) e.key.toString(): e.value.toString()},
      scores: {
        for (final e in s.entries)
          e.key.toString(): (int.tryParse(e.value.toString()) ?? 3).clamp(1, 5).toInt(),
      },
      actions: [for (final a in (j['actions'] as List? ?? const [])) a.toString()],
      message: (j['message'] ?? '').toString(),
      mood: moodFromString(j['mood']?.toString()),
      buddy: (j['buddy'] ?? '').toString(),
      note: (j['note'] ?? '').toString(),
      tenGod: (j['tenGod'] ?? '').toString(),
      luckyColor: (j['luckyColor'] ?? '').toString(),
    );
  }
}
