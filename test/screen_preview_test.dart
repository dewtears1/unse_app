import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unse_app/characters/illustrated_avatar.dart';
import 'package:unse_app/models/fortune.dart';
import 'package:unse_app/models/profile.dart';
import 'package:unse_app/theme/decor.dart';
import 'package:unse_app/screens/gallery_screen.dart';
import 'package:unse_app/screens/home_screen.dart';
import 'package:unse_app/services/fortune_engine.dart';
import 'package:unse_app/services/storage.dart';
import 'package:unse_app/theme/hanok_theme.dart';
import 'package:unse_app/utils/dates.dart';

/// CI에서 RENDER_PREVIEW=1 일 때 화면 미리보기 PNG를 build/previews 에 만듭니다.
void main() {
  final enabled = Platform.environment['RENDER_PREVIEW'] == '1';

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

  for (final g in Gender.values) {
    testWidgets('홈 화면 미리보기 (${g.name})', (tester) async {
      if (!enabled) return;
      final profile = Profile(
        nickname: g == Gender.male ? '대권' : '서연',
        gender: g,
        birthDate: DateTime(1996, 1, 10),
        birthHour: 9,
        birthMinute: 30,
        mbti: g == Gender.male ? 'ENFP' : 'INFJ',
        bloodType: 'A',
      );
      final f = FortuneEngine.generate(profile, kstNow());
      SharedPreferences.setMockInitialValues({
        'profile': jsonEncode(profile.toJson()),
        'history_v2': jsonEncode([f.toJson()]),
      });
      final storage = await Storage.open();
      await _shoot(tester, HomeScreen(storage: storage), 'build/previews/home_${g.name}.png', 2700);
    });
  }

  testWidgets('일러스트 캐릭터 미리보기', (tester) async {
    if (!enabled) return;
    final male = MemoryImage(File('test/fixtures/sample_male.png').readAsBytesSync());
    final female = MemoryImage(File('test/fixtures/sample_female.png').readAsBytesSync());
    Widget stage(ImageProvider img, BuddyMood mood, bool energetic) => Padding(
          padding: const EdgeInsets.all(8),
          child: SunMoonStage(
            height: 360,
            child: IllustratedAvatar(image: img, mood: mood, height: 320, energetic: energetic),
          ),
        );
    await _shoot(
      tester,
      HanjiBackground(
        child: ListView(children: [
          stage(male, BuddyMood.great, true),
          stage(female, BuddyMood.care, false),
        ]),
      ),
      'build/previews/illustrated.png',
      780,
      precache: [male, female],
    );
  });

  testWidgets('도감 화면 미리보기', (tester) async {
    if (!enabled) return;
    await _shoot(tester, const GalleryScreen(), 'build/previews/gallery.png', 1500);
  });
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

Future<void> _shoot(WidgetTester tester, Widget screen, String path, double height,
    {List<ImageProvider> precache = const []}) async {
  const width = 400.0;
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
  // 애니메이션·타이핑 효과가 충분히 진행되도록
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  final boundary = tester.renderObject(find.byKey(key)) as RenderRepaintBoundary;
  ui.Image? image;
  await tester.runAsync(() async {
    image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image!.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  // 남은 타이머 정리
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 3));
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
  await tester.binding.setSurfaceSize(null);
}
