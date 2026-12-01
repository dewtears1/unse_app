import 'package:flutter/material.dart';

import '../models/fortune.dart';
import '../services/claude_service.dart';
import '../services/prompts.dart';
import '../services/saju.dart';
import '../services/storage.dart';
import '../widgets/fortune_buddy.dart';
import '../widgets/fortune_view.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final Storage storage;
  const HomeScreen({super.key, required this.storage});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Fortune? _today;
  bool _loading = false;
  String? _error;
  bool _needsKey = false;
  late String _todayKey;

  Storage get _storage => widget.storage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshForToday(auto: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 알림을 눌러 다음 날 앱으로 돌아왔을 때도 새 날짜의 운세를 불러옵니다.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && dateKey(kstNow()) != _todayKey) {
      _refreshForToday(auto: true);
    }
  }

  void _refreshForToday({required bool auto}) {
    _todayKey = dateKey(kstNow());
    setState(() {
      _today = _storage.fortuneOf(_todayKey);
      _error = null;
    });
    if (_today == null && auto) _generate();
  }

  Future<void> _generate() async {
    final profile = _storage.profile;
    if (profile == null || _loading) return;
    final key = await _storage.readApiKey();
    if (key == null || key.isEmpty) {
      setState(() => _needsKey = true);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _needsKey = false;
    });
    try {
      final f = await ClaudeService(apiKey: key, model: _storage.model)
          .todayFortune(profile);
      await _storage.saveFortune(f);
      if (!mounted) return;
      setState(() => _today = f);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is FortuneException ? e.message : '알 수 없는 오류가 생겼어요.\n$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SettingsScreen(storage: _storage),
    ));
    if (!mounted) return;
    // 키를 새로 넣었거나 프로필을 바꿨을 수 있으니 상태를 다시 확인
    final key = await _storage.readApiKey();
    setState(() => _needsKey = key == null || key.isEmpty);
    if (_today == null && !_needsKey) _generate();
  }

  Future<void> _confirmRegenerate() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('운세를 새로 받을까요?'),
        content: const Text('오늘의 운세를 다시 만들어요. 지금 결과는 새 결과로 바뀌어요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('새로 받기')),
        ],
      ),
    );
    if (ok == true) _generate();
  }

  String get _speech {
    final name = _storage.profile?.nickname ?? '';
    if (_loading) return '$name님의 오늘 별자리를 읽고 있어요… 잠깐만요! 🔭';
    if (_needsKey) return '앗, 운세를 보려면 설정에서 API 키를 먼저 넣어주세요!';
    if (_error != null) return '이런, 별빛이 잠깐 흐려졌어요. 다시 한번 시도해볼까요?';
    if (_today != null) return _today!.buddy;
    return '안녕하세요, $name님! 오늘의 운세를 같이 볼까요?';
  }

  @override
  Widget build(BuildContext context) {
    final today = kstNow();
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('오늘의 운세', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: '지난 운세',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => HistoryScreen(storage: _storage),
            )),
          ),
          IconButton(
            tooltip: '설정',
            icon: const Icon(Icons.settings_rounded),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (_today == null) await _generate();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            Center(
              child: Text(koreanDate(today),
                  style: text.titleSmall?.copyWith(color: scheme.outline)),
            ),
            const SizedBox(height: 4),
            Center(
              child: Chip(
                label: Text(todayGanji(today), style: text.labelMedium),
                visualDensity: VisualDensity.compact,
                side: BorderSide.none,
                backgroundColor: scheme.secondaryContainer,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: FortuneBuddy(
                mood: _today?.mood ?? BuddyMood.good,
                thinking: _loading,
                size: 170,
              ),
            ),
            Center(
              child: Text(buddyName,
                  style: text.labelLarge?.copyWith(color: scheme.primary)),
            ),
            const SizedBox(height: 10),
            BuddySpeech(text: _speech),
            const SizedBox(height: 20),
            if (_needsKey)
              FilledButton.icon(
                onPressed: _openSettings,
                icon: const Icon(Icons.key_rounded),
                label: const Text('API 키 넣으러 가기'),
              )
            else if (_error != null) ...[
              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: scheme.error)),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _generate,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('다시 시도'),
              ),
            ] else if (_today == null && !_loading)
              FilledButton.icon(
                onPressed: _generate,
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text('오늘의 운세 보기'),
              ),
            if (_today != null && !_loading) ...[
              FortuneView(fortune: _today!),
              const SizedBox(height: 16),
              Center(
                child: TextButton.icon(
                  onPressed: _confirmRegenerate,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('운세 새로 받기'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
