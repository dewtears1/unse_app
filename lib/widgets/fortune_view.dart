import 'package:flutter/material.dart';

import '../models/fortune.dart';

/// 운세 결과 전체(요약 → 분야별 운세 → 행동 가이드 → 한마디)를 보여줍니다.
class FortuneView extends StatelessWidget {
  final Fortune fortune;
  const FortuneView({super.key, required this.fortune});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. 한 줄 요약
        Card(
          color: scheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('오늘의 한 줄 요약',
                    style: text.labelLarge?.copyWith(color: scheme.onPrimaryContainer)),
                const SizedBox(height: 6),
                Text(fortune.summary,
                    style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                        color: scheme.onPrimaryContainer)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 2. 분야별 운세
        _Heading('오늘의 운세'),
        for (final sec in fortune.sections) ...[
          _SectionCard(section: sec),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),

        // 3. 행동 가이드
        _Heading('오늘의 행동 가이드'),
        _ActionChecklist(actions: fortune.actions, date: fortune.date),
        const SizedBox(height: 24),

        // 4. 한마디
        _Heading('오늘의 한마디'),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: Text(
              '“${fortune.message}”',
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(height: 1.55, fontStyle: FontStyle.italic),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          fortune.note.isNotEmpty
              ? fortune.note
              : '이 운세는 재미로 보는 콘텐츠예요. 가볍게 참고만 해주세요.',
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(color: scheme.outline),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String label;
  const _Heading(this.label);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(label,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
      );
}

class _SectionCard extends StatelessWidget {
  final FortuneSection section;
  const _SectionCard({required this.section});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(section.emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(section.title,
                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Semantics(
                  label: '5점 만점에 ${section.score}점',
                  child: Row(
                    children: [
                      for (var i = 1; i <= 5; i++)
                        Icon(
                          i <= section.score ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 18,
                          color: const Color(0xFFFFB531),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(section.text, style: text.bodyMedium?.copyWith(height: 1.6)),
          ],
        ),
      ),
    );
  }
}

/// 행동 가이드를 체크리스트로 보여줍니다. 체크는 화면에서만 유지돼요.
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
    final scheme = Theme.of(context).colorScheme;
    final allDone = _done.isNotEmpty && _done.every((d) => d);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            for (var i = 0; i < widget.actions.length; i++)
              CheckboxListTile(
                value: _done[i],
                onChanged: (v) => setState(() => _done[i] = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                title: Text(
                  widget.actions[i],
                  style: TextStyle(
                    height: 1.5,
                    decoration: _done[i] ? TextDecoration.lineThrough : null,
                    color: _done[i] ? scheme.outline : null,
                  ),
                ),
              ),
            if (allDone)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text('오늘의 미션 완료! 정말 멋져요 🎉',
                    style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
      ),
    );
  }
}
