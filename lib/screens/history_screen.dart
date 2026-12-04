import 'package:flutter/material.dart';

import '../characters/character_stage.dart';
import '../characters/character_view.dart';
import '../characters/idol_roster.dart';
import '../models/fortune.dart';
import '../services/premium_api.dart';
import '../services/storage.dart';
import '../theme/decor.dart';
import '../theme/hanok_theme.dart';
import '../widgets/fortune_view.dart';
import '../widgets/speech_bubble.dart';
import 'premium_screen.dart';

const _moodLabel = {
  BuddyMood.great: '大吉',
  BuddyMood.good: '吉',
  BuddyMood.calm: '平',
  BuddyMood.care: '安',
};

String _prettyDate(String key) {
  final p = key.split('-');
  if (p.length != 3) return key;
  return '${p[0]}년 ${int.parse(p[1])}월 ${int.parse(p[2])}일';
}

class HistoryScreen extends StatefulWidget {
  final Storage storage;
  final PremiumApi? api;
  const HistoryScreen({super.key, required this.storage, this.api});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late List<Fortune> _items = widget.storage.history;
  PremiumApi? _api;
  Map<String, AiFortune> _ai = const {};

  @override
  void initState() {
    super.initState();
    _loadAi();
  }

  Future<void> _loadAi() async {
    final api = widget.api ?? await PremiumApi.open();
    if (!mounted) return;
    setState(() {
      _api = api;
      _ai = {for (final f in api.aiHistory) f.date: f};
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.storage.profile;
    final character = profile == null ? idolRoster.first : characterFor(profile.mbti, profile.gender);
    return HanjiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('지난 운세'),
          bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
        ),
        body: _items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CharacterView(character: character, mood: BuddyMood.calm, size: 150),
                      const SizedBox(height: 12),
                      const Text('아직 기록이 없어요.\n오늘의 운세부터 차곡차곡 모아볼까요?', textAlign: TextAlign.center),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final f = _items[i];
                  return Dismissible(
                    key: ValueKey(f.date),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      decoration: BoxDecoration(
                        color: Hanok.yeonji.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.delete_rounded, color: Hanok.yeonji),
                    ),
                    onDismissed: (_) async {
                      await widget.storage.deleteFortune(f.date);
                      await _api?.deleteAiFortune(f.date);
                      setState(() {
                        _items = widget.storage.history;
                        _ai = {for (final a in _api?.aiHistory ?? const <AiFortune>[]) a.date: a};
                      });
                    },
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => _HistoryDetail(fortune: f, ai: _ai[f.date], character: character),
                      )),
                      child: HanjiCard(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                        child: Row(
                          children: [
                            SealStamp(_moodLabel[f.mood]!, size: 40),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Text(_prettyDate(f.date),
                                        style: const TextStyle(fontFamily: Hanok.serif, fontWeight: FontWeight.w700)),
                                    if (_ai.containsKey(f.date)) ...[
                                      const SizedBox(width: 8),
                                      const _AiBadge(),
                                    ],
                                  ]),
                                  const SizedBox(height: 4),
                                  Text(_ai[f.date]?.headline ?? f.summary,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Hanok.muted, height: 1.4)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _AiBadge extends StatelessWidget {
  const _AiBadge();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Hanok.yeonji.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Hanok.yeonji.withValues(alpha: 0.5)),
        ),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.auto_awesome_rounded, size: 11, color: Hanok.yeonji),
          SizedBox(width: 3),
          Text('AI', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Hanok.yeonji)),
        ]),
      );
}

class _HistoryDetail extends StatelessWidget {
  final Fortune fortune;
  final AiFortune? ai;
  final IdolCharacter character;
  const _HistoryDetail({required this.fortune, required this.character, this.ai});

  @override
  Widget build(BuildContext context) {
    return HanjiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(_prettyDate(fortune.date)),
          bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 40),
          children: [
            CharacterStage(character: character, mood: fortune.mood, height: 300),
            const SizedBox(height: 10),
            SpeechBubble(speaker: character.name, text: ai?.buddy ?? fortune.buddy),
            const SizedBox(height: 22),
            if (ai != null) ...[
              AiFortuneView(fortune: ai!),
              const SizedBox(height: 30),
              const SectionTitle('그날의 기본 운세'),
            ],
            FortuneView(fortune: fortune),
          ],
        ),
      ),
    );
  }
}
