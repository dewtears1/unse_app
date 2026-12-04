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
import 'package:unse_app/screens/history_screen.dart';
import 'package:unse_app/screens/home_screen.dart';
import 'package:unse_app/screens/premium_screen.dart';
import 'package:unse_app/services/premium_api.dart';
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
  testWidgets('프리미엄 화면 미리보기', (tester) async {
    if (!enabled) return;
    final profile = Profile(
      nickname: '대권',
      gender: Gender.male,
      birthDate: DateTime(1994, 12, 30),
      birthHour: null,
      birthMinute: null,
      mbti: 'INTJ',
      bloodType: 'A',
    );
    final f = FortuneEngine.generate(profile, kstNow());
    SharedPreferences.setMockInitialValues({
      'profile': jsonEncode(profile.toJson()),
      'history_v2': jsonEncode([f.toJson()]),
      'ask_log_v1': jsonEncode({
        'date': dateKey(kstNow()),
        'remaining': 2,
        'items': [
          {
            'q': '요즘 이직을 고민 중인데 지금 움직여도 될까요?',
            'a': '대권님, 오늘은 편관의 기운이라 서두르기보다 상황을 정확히 읽는 쪽이 INTJ 성향과 잘 맞아요. '
                '원하는 조건과 시장 정보를 충분히 모은 뒤 움직이세요. 오늘은 관심 있는 회사 3곳을 메모해 두는 것부터!'
          }
        ],
      }),
    });
    final storage = await Storage.open();
    final prefs = await SharedPreferences.getInstance();
    final api = PremiumApi(prefs, transport: (path, body) async => (200, {
          'date': dateKey(kstNow()),
          'fortune': {
            'headline': '오늘은 차분히 쌓은 신뢰가 힘이 되는 날입니다',
            'reading': '대권님은 일주 경오의 금(金) 기운을 지닌 분이라 원래 단단하고 원칙을 중시해요. 오늘 들어온 편관은 '
                '쇠를 달구고 다듬는 역할에 가까워서, 급하게 밀어붙이기보다 완성도를 높일수록 큰 성과로 이어져요.',
            'flow': {
              'morning': '머릿속 계획을 한 줄씩 정리하면 생각이 선명해져요.',
              'afternoon': '신뢰를 쌓는 말 한마디가 분위기를 바꿔요.',
              'evening': '하루를 돌아보며 스스로를 다독여 주세요.',
            },
            'solutions': [
              '가장 믿을 만한 한 사람에게 진행 중인 생각을 짧게 공유해 보세요.',
              '떠오른 아이디어 하나를 오늘 안에 할 수 있는 작은 단계로 나눠 적어 보세요.',
              '오늘 할 일 세 가지만 우선순위대로 정해 끝까지 마무리하세요.',
            ],
            'avoid': '확인되지 않은 정보로 누군가를 단정 짓는 일',
            'luckyTip': '책상 위 물건 하나를 제자리에 두기',
            'buddy': '서두르기보다 믿음을 쌓는 편이 결국 가장 빠른 길입니다. 제가 든든히 지켜보죠.',
          },
        }));
    await _shoot(tester, PremiumScreen(storage: storage, api: api), 'build/previews/premium.png', 2300);
    await _shoot(tester, AskScreen(storage: storage, api: api), 'build/previews/ask.png', 900);
    await _shoot(tester, const PremiumIntroScreen(), 'build/previews/premium_intro.png', 1200);
    await _shoot(tester, HistoryScreen(storage: storage, api: api), 'build/previews/history_ai.png', 500);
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
