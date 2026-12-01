import 'package:flutter/material.dart';

import '../characters/character_view.dart';
import '../characters/idol_roster.dart';
import '../models/fortune.dart';
import '../services/storage.dart';
import '../theme/decor.dart';
import '../theme/hanok_theme.dart';
import '../widgets/fortune_view.dart';
import '../widgets/speech_bubble.dart';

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
  const HistoryScreen({super.key, required this.storage});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late List<Fortune> _items = widget.storage.history;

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
                      setState(() => _items = widget.storage.history);
                    },
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => _HistoryDetail(fortune: f, character: character),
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
                                  Text(_prettyDate(f.date),
                                      style: const TextStyle(fontFamily: Hanok.serif, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Text(f.summary,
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

class _HistoryDetail extends StatelessWidget {
  final Fortune fortune;
  final IdolCharacter character;
  const _HistoryDetail({required this.fortune, required this.character});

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
            SunMoonStage(
              height: 230,
              child: CharacterView(character: character, mood: fortune.mood, size: 190),
            ),
            const SizedBox(height: 10),
            SpeechBubble(speaker: character.name, text: fortune.buddy),
            const SizedBox(height: 22),
            FortuneView(fortune: fortune),
          ],
        ),
      ),
    );
  }
}
