import 'package:flutter/material.dart';

import '../models/fortune.dart';
import '../services/storage.dart';
import '../widgets/fortune_buddy.dart';
import '../widgets/fortune_view.dart';

const _moodEmoji = {
  BuddyMood.great: '🌟',
  BuddyMood.good: '😊',
  BuddyMood.calm: '🌙',
  BuddyMood.care: '🫶',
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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('지난 운세')),
      body: _items.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FortuneBuddy(mood: BuddyMood.calm, size: 120),
                    SizedBox(height: 12),
                    Text('아직 기록이 없어요.\n오늘의 운세부터 차곡차곡 모아볼까요?',
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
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
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(Icons.delete_rounded, color: scheme.onErrorContainer),
                  ),
                  onDismissed: (_) async {
                    await widget.storage.deleteFortune(f.date);
                    setState(() => _items = widget.storage.history);
                  },
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      leading: Text(_moodEmoji[f.mood]!, style: const TextStyle(fontSize: 28)),
                      title: Text(_prettyDate(f.date),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(f.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => _HistoryDetail(fortune: f),
                      )),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _HistoryDetail extends StatelessWidget {
  final Fortune fortune;
  const _HistoryDetail({required this.fortune});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_prettyDate(fortune.date))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          Center(child: FortuneBuddy(mood: fortune.mood, size: 120)),
          const SizedBox(height: 8),
          BuddySpeech(text: fortune.buddy),
          const SizedBox(height: 20),
          FortuneView(fortune: fortune),
        ],
      ),
    );
  }
}
