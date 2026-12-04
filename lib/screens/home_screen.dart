import 'package:flutter/material.dart';

import '../characters/character_stage.dart';
import '../characters/idol_roster.dart';
import '../models/fortune.dart';
import '../services/fortune_engine.dart';
import '../services/saju.dart';
import '../services/storage.dart';
import '../theme/decor.dart';
import '../theme/hanok_theme.dart';
import '../utils/dates.dart';
import '../utils/josa.dart';
import '../widgets/fortune_view.dart';
import '../widgets/speech_bubble.dart';
import 'history_screen.dart';
import 'premium_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final Storage storage;
  const HomeScreen({super.key, required this.storage});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Fortune? _today;
  bool _reading = false;
  late String _todayKey;

  Storage get _storage => widget.storage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 다음 날 앱으로 돌아오면(알림을 눌렀을 때 포함) 새 운세를 만듭니다.
    if (state != AppLifecycleState.resumed) return;
    if (dateKey(kstNow()) != _todayKey) {
      _load();
    } else {
      setState(() {}); // 낮·밤이 바뀌었으면 배경도 바뀌도록
    }
  }

  Future<void> _load() async {
    _todayKey = dateKey(kstNow());
    final saved = _storage.fortuneOf(_todayKey);
    if (saved != null) {
      setState(() => _today = saved);
      return;
    }
    final profile = _storage.profile;
    if (profile == null) return;
    // 캐릭터가 잠깐 "생각하는" 연출
    setState(() {
      _today = null;
      _reading = true;
    });
    final f = FortuneEngine.generate(profile, kstNow());
    await _storage.saveFortune(f);
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    setState(() {
      _today = f;
      _reading = false;
    });
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SettingsScreen(storage: _storage)));
    if (!mounted) return;
    // 정보를 바꿨다면 오늘 운세가 지워져 있으니 다시 만듭니다.
    if (_storage.fortuneOf(dateKey(kstNow())) == null) {
      _load();
    } else {
      setState(() {});
    }
  }

  String _speech(String nick) {
    if (_reading) return '$nick님의 사주와 별자리를 살펴보는 중이에요… 잠시만요!';
    return _today?.buddy ?? '$nick님, 오늘의 기운을 같이 볼까요?';
  }

  @override
  Widget build(BuildContext context) {
    final profile = _storage.profile!;
    final character = characterFor(profile.mbti, profile.gender);
    final today = kstNow();

    return HanjiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [SealStamp('運', size: 28), SizedBox(width: 10), Text('오늘의 운세')],
          ),
          actions: [
            IconButton(
              tooltip: '지난 운세',
              icon: const Icon(Icons.history_edu_rounded),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => HistoryScreen(storage: _storage))),
            ),
            IconButton(tooltip: '설정', icon: const Icon(Icons.tune_rounded), onPressed: _openSettings),
          ],
          bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
          children: [
            Center(
              child: Text(koreanDate(today),
                  style: const TextStyle(fontFamily: Hanok.serif, fontSize: 15, color: Hanok.muted)),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(todayGanji(today),
                  style: const TextStyle(fontSize: 12.5, color: Hanok.muted, letterSpacing: 0.3)),
            ),
            const SizedBox(height: 12),
            CharacterStage(
              character: character,
              mood: _today?.mood ?? BuddyMood.good,
              thinking: _reading,
              height: 400,
            ),
            const SizedBox(height: 10),
            Center(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: '${character.title} ',
                      style: const TextStyle(color: Hanok.muted, fontSize: 13)),
                  TextSpan(
                      text: character.name,
                      style: const TextStyle(
                          fontFamily: Hanok.serif, fontWeight: FontWeight.w700, fontSize: 17, color: Hanok.meok)),
                  TextSpan(
                      text: '  ${character.mbti}',
                      style: const TextStyle(color: Hanok.yeonji, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            SpeechBubble(speaker: character.name, text: _speech(profile.nickname)),
            const SizedBox(height: 14),
            if (_today != null && !_reading) ...[
              _PremiumEntry(
                characterName: character.name,
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => PremiumScreen(storage: _storage))),
              ),
              const SizedBox(height: 22),
            ],
            if (_today != null && !_reading)
              FortuneView(fortune: _today!)
            else
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator(color: Hanok.yeonji)),
              ),
          ],
        ),
      ),
    );
  }
}

/// 홈에서 AI 깊은 운세로 들어가는 버튼
class _PremiumEntry extends StatelessWidget {
  final String characterName;
  final VoidCallback onTap;
  const _PremiumEntry({required this.characterName, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(colors: [Hanok.yeonji, Color(0xFF8E2F2C)]),
              boxShadow: [
                BoxShadow(color: Hanok.yeonji.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: Hanok.hwang),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('AI 깊은 운세 · 고민 상담',
                          style: TextStyle(
                              fontFamily: Hanok.serif, fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      const SizedBox(height: 2),
                      Text('${josa(characterName, '이', '가')} 사주 × MBTI로 더 깊이 풀어 드려요',
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFFFBE3D6))),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      );
}
