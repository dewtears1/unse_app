import 'package:flutter/material.dart';

import '../models/fortune.dart';
import '../theme/decor.dart';
import '../theme/hanok_theme.dart';

/// 운세 결과 (요약 → 분야별 운세 → 행동 가이드 → 한마디)
class FortuneView extends StatelessWidget {
  final Fortune fortune;
  const FortuneView({super.key, required this.fortune});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 한 줄 요약 — 족자 느낌
        HanjiCard(
          color: const Color(0xFFFFF7E8),
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
          child: Column(
            children: [
              const Text('오늘의 한 줄',
                  style: TextStyle(fontFamily: Hanok.serif, color: Hanok.yeonji, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                fortune.summary,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: Hanok.serif, fontSize: 19, height: 1.5, fontWeight: FontWeight.w700, color: Hanok.meok),
              ),
              if (fortune.tenGod.isNotEmpty || fortune.luckyColor.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (fortune.tenGod.isNotEmpty) _Tag('오늘의 기운 · ${fortune.tenGod}'),
                    if (fortune.luckyColor.isNotEmpty) _Tag('행운의 색 · ${fortune.luckyColor}'),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),

        const SectionTitle('오늘의 운세'),
        for (final sec in fortune.sections) ...[
          _SectionCard(section: sec),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 14),

        const SectionTitle('오늘의 행동 가이드'),
        _ActionChecklist(actions: fortune.actions, date: fortune.date),
        const SizedBox(height: 26),

        const SectionTitle('오늘의 한마디'),
        HanjiCard(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
          child: Column(
            children: [
              Text(
                fortune.message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: Hanok.serif, fontSize: 18, height: 1.6, color: Hanok.meok),
              ),
              const SizedBox(height: 14),
              const Align(alignment: Alignment.centerRight, child: SealStamp('福', size: 28)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          fortune.note.isNotEmpty ? fortune.note : '이 운세는 재미로 보는 콘텐츠예요. 가볍게 참고만 해주세요.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12.5, color: Hanok.muted, height: 1.5),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          border: Border.all(color: Hanok.yeonji.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12.5, color: Hanok.yeonji, fontWeight: FontWeight.w600)),
      );
}

const _sectionIcons = {
  'overall': Icons.wb_sunny_rounded,
  'money': Icons.savings_rounded,
  'relationship': Icons.favorite_rounded,
  'work': Icons.menu_book_rounded,
  'health': Icons.spa_rounded,
};

class _SectionCard extends StatelessWidget {
  final FortuneSection section;
  const _SectionCard({required this.section});

  @override
  Widget build(BuildContext context) {
    return HanjiCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: Hanok.yeonji.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(_sectionIcons[section.key] ?? Icons.auto_awesome_rounded, size: 17, color: Hanok.yeonji),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(section.title,
                    style: const TextStyle(fontFamily: Hanok.serif, fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              Semantics(
                label: '5점 만점에 ${section.score}점',
                child: Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Padding(
                        padding: const EdgeInsets.only(left: 3),
                        child: Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i <= section.score ? Hanok.yeonji : Colors.transparent,
                            border: Border.all(color: Hanok.yeonji.withValues(alpha: 0.6), width: 1.2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(section.text, style: const TextStyle(fontSize: 15, height: 1.7)),
        ],
      ),
    );
  }
}

/// 행동 가이드 체크리스트 (체크는 화면에서만 유지)
class _ActionChecklist extends StatefulWidget {
  final List<String> actions;
  final String date;
  const _ActionChecklist({required this.actions, required this.date});

  @override
  State<_ActionChecklist> createState() => _ActionChecklistState();
}

class _ActionChecklistState extends State<_ActionChecklist> {
  late List<bool> _done = List.filled(widget.actions.length, false);

  @override
  void didUpdateWidget(_ActionChecklist old) {
    super.didUpdateWidget(old);
    if (old.date != widget.date || old.actions.length != widget.actions.length) {
      _done = List.filled(widget.actions.length, false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allDone = _done.isNotEmpty && _done.every((d) => d);
    return HanjiCard(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: Column(
        children: [
          for (var i = 0; i < widget.actions.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _done[i] = !_done[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(top: 2),
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _done[i] ? Hanok.yeonji : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Hanok.yeonji, width: 1.4),
                      ),
                      child: _done[i]
                          ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
                          : Text('一二三四'[i % 4],
                              style: const TextStyle(
                                  fontFamily: Hanok.serif, fontSize: 12, color: Hanok.yeonji, height: 1)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.actions[i],
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          decoration: _done[i] ? TextDecoration.lineThrough : null,
                          color: _done[i] ? Hanok.muted : Hanok.meok,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (allDone)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text('오늘의 미션 완료! 정말 멋져요 🎉',
                  style: TextStyle(fontFamily: Hanok.serif, color: Hanok.yeonji, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}
