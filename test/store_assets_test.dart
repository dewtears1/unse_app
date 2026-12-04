import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_app/characters/character_art.dart';
import 'package:unse_app/characters/idol_roster.dart';
import 'package:unse_app/models/fortune.dart';
import 'package:unse_app/models/profile.dart';
import 'package:unse_app/screens/gallery_screen.dart';
import 'package:unse_app/screens/home_screen.dart';
import 'package:unse_app/services/fortune_engine.dart';
import 'package:unse_app/services/storage.dart';
import 'package:unse_app/theme/hanok_theme.dart';
import 'package:unse_app/utils/dates.dart';

/// CI에서 RENDER_PREVIEW=1 일 때 스토어용 스크린샷(1080×1920)과 대표 이미지(1024×500)를
/// build/previews/store 에 만듭니다.
void main() {
  final enabled = Platform.environment['RENDER_PREVIEW'] == '1';
  const out = 'build/previews/store';

  setUpAll(() async {
    if (!enabled) return;
    await _font('GowunBatang', ['assets/fonts/GowunBatang-Regular.ttf', 'assets/fonts/GowunBatang-Bold.ttf']);
    await _font('GowunDodum', ['assets/fonts/GowunDodum-Regular.ttf']);
    await _font('NotoSerifCJK', ['/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc']);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      await _font('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
    }
  });

  Future<void> home(WidgetTester tester, Gender g, String mbti, String nick, String name, String caption,
      {double scrollTo = 0}) async {
    await tester.runAsync(CharacterArt.load);
    final profile = Profile(
      nickname: nick,
      gender: g,
      birthDate: DateTime(1997, 5, 21),
      birthHour: 9,
      birthMinute: 0,
      mbti: mbti,
      bloodType: 'O',
    );
    final f = FortuneEngine.generate(profile, kstNow());
    SharedPreferences.setMockInitialValues({
      'profile': jsonEncode(profile.toJson()),
      'history_v2': jsonEncode([f.toJson()]),
    });
    final storage = await Storage.open();
    final c = characterFor(mbti, g);
    final img = await _capture(tester, HomeScreen(storage: storage), 1500,
        precache: [
          for (final p in [CharacterArt.pathFor(c, f.mood), CharacterArt.backgroundFor(c, mood: f.mood)])
            if (p != null) AssetImage(p),
        ]);
    await _storeShot(tester, img, caption, '$out/$name.png', srcTop: scrollTo);
  }

  testWidgets('스토어 스크린샷 1 — 도령', (tester) async {
    if (!enabled) return;
    await home(tester, Gender.male, 'INTJ', '지훈', 'shot1_home_male', '나만의 K-pop 아이돌이\n오늘의 운세를 전해줘요');
  });

  testWidgets('스토어 스크린샷 2 — 선녀', (tester) async {
    if (!enabled) return;
    await home(tester, Gender.female, 'ENFP', '서연', 'shot2_home_female', '사주 × MBTI × 별자리로\n나에게 꼭 맞는 하루');
  });

  testWidgets('스토어 스크린샷 3 — 운세 내용', (tester) async {
    if (!enabled) return;
    await home(tester, Gender.female, 'INFJ', '하은', 'shot3_fortune', '분야별 운세와\n오늘 바로 할 행동 4가지',
        scrollTo: 700);
  });

  testWidgets('스토어 스크린샷 4 — 도감', (tester) async {
    if (!enabled) return;
    await tester.runAsync(CharacterArt.load);
    final imgs = [
      for (final c in idolRoster.where((c) => c.gender == Gender.female).take(6))
        if (CharacterArt.pathFor(c, BuddyMood.good) case final p?) AssetImage(p),
    ];
    final img = await _capture(tester, const GalleryScreen(), 1500, precache: imgs);
    await _storeShot(tester, img, 'MBTI별 도령·선녀\n아이돌 32명', '$out/shot4_gallery.png');
  });

  testWidgets('대표 이미지 1024×500', (tester) async {
    if (!enabled) return;
    await tester.runAsync(() async {
      Future<ui.Image?> load(String path) async {
        final f = File(path);
        if (!f.existsSync()) return null;
        final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
        return (await codec.getNextFrame()).image;
      }

      final picks = [
        await load('assets/characters/male_entj.webp'),
        await load('assets/characters/female_enfp.webp'),
        await load('assets/characters/male_enfp.webp'),
      ];
      const w = 1024.0, h = 500.0;
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec);
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, w, h),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFC4483E), Color(0xFF8E2C2A)],
          ).createShader(const Rect.fromLTWH(0, 0, w, h)),
      );
      canvas.drawCircle(const Offset(760, 250), 230, Paint()..color = const Color(0x22FFE2A0));
      // 캐릭터 3명 (가운데가 앞)
      final slots = [(640.0, 0.92), (880.0, 0.92), (760.0, 1.0)];
      final order = [0, 2, 1];
      for (final i in order) {
        final im = picks[i];
        if (im == null) continue;
        final (cx, k) = slots[i];
        final th = h * 0.98 * k;
        final tw = im.width * th / im.height;
        canvas.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
            Rect.fromLTWH(cx - tw / 2, h - th, tw, th), Paint()..filterQuality = FilterQuality.high);
      }
      _text(canvas, 'K-pop idol 운세', const Offset(56, 150), 64, Colors.white, bold: true);
      _text(canvas, '사주 × MBTI 아이돌이 전하는\n오늘의 운세', const Offset(58, 250), 30, const Color(0xFFFFEBC8));
      final pic = rec.endRecording();
      final img = await pic.toImage(w.toInt(), h.toInt());
      await _save(img, '$out/feature_graphic.png');
    });
  });
}

void _text(Canvas canvas, String s, Offset at, double size, Color color, {bool bold = false, double maxWidth = 560}) {
  final pb = ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: Hanok.serif, fontSize: size, height: 1.35))
    ..pushStyle(ui.TextStyle(color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400))
    ..addText(s);
  final p = pb.build()..layout(ui.ParagraphConstraints(width: maxWidth));
  canvas.drawParagraph(p, at);
}

Future<void> _save(ui.Image img, String path) async {
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final path in files) {
    final file = File(path);
    if (!file.existsSync()) return;
    final bytes = file.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

/// 화면을 폭 360 기준으로 그려 3배(1080px)로 캡처
Future<ui.Image> _capture(WidgetTester tester, Widget screen, double height,
    {List<ImageProvider> precache = const []}) async {
  const width = 360.0;
  await tester.binding.setSurfaceSize(Size(width, height));
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  final key = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(
    key: key,
    child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildHanokTheme(), home: screen),
  ));
  if (precache.isNotEmpty) {
    final ctx = tester.element(find.byKey(key));
    await tester.runAsync(() async {
      for (final p in precache) {
        await precacheImage(p, ctx);
      }
    });
  }
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  final boundary = tester.renderObject(find.byKey(key)) as RenderRepaintBoundary;
  late ui.Image image;
  await tester.runAsync(() async => image = await boundary.toImage(pixelRatio: 3));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 3));
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
  await tester.binding.setSurfaceSize(null);
  return image;
}

/// 위에 홍보 문구, 아래에 앱 화면을 넣은 1080×1920 스토어 스크린샷
Future<void> _storeShot(WidgetTester tester, ui.Image app, String caption, String path, {double srcTop = 0}) async {
  await tester.runAsync(() async {
    const w = 1080.0, h = 1920.0;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC4483E), Color(0xFF9E3330)],
        ).createShader(const Rect.fromLTWH(0, 0, w, h)),
    );
    final pb = ui.ParagraphBuilder(ui.ParagraphStyle(
        fontFamily: Hanok.serif, fontSize: 68, height: 1.35, textAlign: TextAlign.center))
      ..pushStyle(ui.TextStyle(color: Colors.white, fontWeight: FontWeight.w700))
      ..addText(caption);
    final p = pb.build()..layout(const ui.ParagraphConstraints(width: w - 120));
    canvas.drawParagraph(p, Offset(60, 120 + (220 - p.height) / 2));
    // 앱 화면 (둥근 테두리 액자)
    const frame = Rect.fromLTWH(90, 420, w - 180, h - 420 + 40);
    final rr = RRect.fromRectAndRadius(frame, const Radius.circular(48));
    canvas.drawRRect(rr.inflate(10), Paint()..color = const Color(0xFF2D2A26));
    canvas.save();
    canvas.clipRRect(rr);
    final scale = frame.width / app.width;
    final srcH = frame.height / scale;
    final top = (srcTop * 3).clamp(0.0, app.height - srcH).toDouble();
    canvas.drawImageRect(app, Rect.fromLTWH(0, top, app.width.toDouble(), srcH), frame,
        Paint()..filterQuality = FilterQuality.high);
    canvas.restore();
    final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
    await _save(img, path);
  });
}
