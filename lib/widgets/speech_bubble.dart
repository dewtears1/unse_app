import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/hanok_theme.dart';

/// 캐릭터 말풍선. 위쪽 꼬리가 캐릭터를 가리키고, 글자가 한 글자씩 나타나요.
class SpeechBubble extends StatefulWidget {
  final String speaker;
  final String text;
  const SpeechBubble({super.key, required this.speaker, required this.text});

  @override
  State<SpeechBubble> createState() => _SpeechBubbleState();
}

class _SpeechBubbleState extends State<SpeechBubble> {
  Timer? _timer;
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(SpeechBubble old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _start();
  }

  void _start() {
    _timer?.cancel();
    _shown = 0;
    final total = widget.text.characters.length;
    _timer = Timer.periodic(const Duration(milliseconds: 35), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _shown++);
      if (_shown >= total) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 16, height: 1.6, color: Hanok.meok, fontWeight: FontWeight.w500);
    return GestureDetector(
      onTap: () => setState(() => _shown = widget.text.characters.length),
      child: CustomPaint(
        painter: _BubblePainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.speaker,
                  style: const TextStyle(
                      fontFamily: Hanok.serif, fontWeight: FontWeight.w700, color: Hanok.yeonji, fontSize: 14)),
              const SizedBox(height: 4),
              Stack(
                children: [
                  Opacity(opacity: 0, child: Text(widget.text, style: style)),
                  Text(widget.text.characters.take(_shown).toString(), style: style),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const tail = 10.0;
    final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, tail, size.width, size.height - tail), const Radius.circular(14));
    final path = Path()
      ..addRRect(body)
      ..moveTo(size.width / 2 - 10, tail + 0.5)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width / 2 + 10, tail + 0.5)
      ..close();
    canvas.drawShadow(path, const Color(0xFF7A5C2E), 3, false);
    canvas.drawPath(path, Paint()..color = Hanok.paper);
    canvas.drawRRect(
        body.deflate(4),
        Paint()
          ..color = Hanok.geum.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    canvas.drawRRect(
        body,
        Paint()
          ..color = Hanok.geum.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4);
    // 꼬리 위에 덮어 테두리 이음새 감추기
    canvas.drawRect(Rect.fromLTWH(size.width / 2 - 9, tail - 1, 18, 3), Paint()..color = Hanok.paper);
    canvas.drawPath(
        Path()
          ..moveTo(size.width / 2 - 10, tail)
          ..lineTo(size.width / 2, 0)
          ..lineTo(size.width / 2 + 10, tail),
        Paint()
          ..color = Hanok.geum.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
