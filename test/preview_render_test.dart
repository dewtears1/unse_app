import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unse_app/characters/idol_avatar.dart';
import 'package:unse_app/characters/idol_roster.dart';
import 'package:unse_app/models/fortune.dart';
import 'package:unse_app/models/profile.dart';

/// CI에서 RENDER_PREVIEW=1 일 때 캐릭터 미리보기 PNG를 build/previews 에 만듭니다.
void main() {
  testWidgets('캐릭터 미리보기 이미지', (tester) async {
    if (Platform.environment['RENDER_PREVIEW'] != '1') return;
    await tester.runAsync(() async {
      for (final g in Gender.values) {
        final list = idolRoster.where((c) => c.gender == g).toList();
        await _sheet('build/previews/all_${g.name}.png',
            [for (final c in list) _Cell(c, BuddyMood.good, false, 0.15)], 4, 240);
      }
      final samples = [
        characterFor('ENFP', Gender.male),
        characterFor('INFJ', Gender.female),
        characterFor('ESTJ', Gender.male),
        characterFor('ESFP', Gender.female),
      ];
      final cells = <_Cell>[];
      for (final c in samples) {
        for (final m in BuddyMood.values) {
          cells.add(_Cell(c, m, false, 0.3));
        }
        cells.add(_Cell(c, BuddyMood.good, true, 0.3));
      }
      await _sheet('build/previews/moods.png', cells, 5, 240);
    });
  });
}

class _Cell {
  final IdolCharacter c;
  final BuddyMood mood;
  final bool thinking;
  final double t;
  _Cell(this.c, this.mood, this.thinking, this.t);
}

Future<void> _sheet(String path, List<_Cell> cells, int cols, double cell) async {
  final rows = (cells.length / cols).ceil();
  final w = cols * cell, h = rows * cell;
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFF5EEDF));
  for (var i = 0; i < cells.length; i++) {
    final x = (i % cols) * cell, y = (i ~/ cols) * cell;
    canvas.drawRect(
        Rect.fromLTWH(x + 2, y + 2, cell - 4, cell - 4),
        Paint()
          ..color = const Color(0x55C9A042)
          ..style = PaintingStyle.stroke);
    canvas.save();
    canvas.translate(x, y);
    IdolPainter(
      c: cells[i].c,
      t: cells[i].t,
      jump: 0,
      blinking: false,
      mood: cells[i].mood,
      thinking: cells[i].thinking,
    ).paint(canvas, Size(cell, cell));
    canvas.restore();
  }
  final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}
