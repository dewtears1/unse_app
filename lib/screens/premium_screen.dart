import 'package:flutter/material.dart';

import '../characters/idol_roster.dart';
import '../models/fortune.dart';
import '../models/profile.dart';
import '../services/fortune_engine.dart';
import '../services/premium_api.dart';
import '../services/storage.dart';
import '../theme/decor.dart';
import '../theme/hanok_theme.dart';
import '../utils/dates.dart';
import '../utils/josa.dart';
import '../widgets/speech_bubble.dart';

/// 오늘 앱이 계산한 운세 (AI가 이걸 바탕으로 더 깊이 풀어요)
Fortune _localToday(Storage s, Profile p) =>
    s.fortuneOf(dateKey(kstNow())) ?? FortuneEngine.generate(p, kstNow());

// ══════════════════════ AI 깊은 운세 ══════════════════════

class PremiumScreen extends StatefulWidget {
  final Storage storage;
  final PremiumApi? api;
  const PremiumScreen({super.key, required this.storage, this.api});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  PremiumApi? _api;
  AiFortune? _fortune;
  PremiumException? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    _api = widget.api ?? await PremiumApi.open();
    await _load();
  }

  Future<void> _load() async {
    final profile = widget.storage.profile;
    if (profile == null || _api == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final f = await _api!.fetchFortune(profile, _localToday(widget.storage, profile));
      if (!mounted) return;
      setState(() {
        _fortune = f;
        _loading = false;
      });
    } on PremiumException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = const PremiumException('unknown');
        _loading = false;
      });
    }
  }

  void _openAsk() {
    final api = _api;
    if (api == null) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => AskScreen(storage: widget.storage, api: api)));
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.storage.profile!;
    final c = characterFor(profile.mbti, profile.gender);
    final nick = profile.nickname;

    final String speech;
    if (_loading) {
      speech = '$nick님의 사주와 ${profile.mbti} 성향을 엮어서 깊이 풀어보는 중이에요… 조금만 기다려 주세요!';
    } else if (_fortune != null) {
      speech = _fortune!.buddy;
    } else {
      speech = '${_error?.message ?? ''} 그동안 오늘의 기본 운세를 먼저 보여 드릴게요.';
    }

    return HanjiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [SealStamp('深', size: 28), SizedBox(width: 10), Text('AI 깊은 운세')],
          ),
          actions: [
            IconButton(
              tooltip: '프리미엄 안내',
              icon: const Icon(Icons.workspace_premium_rounded),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PremiumIntroScreen())),
            ),
          ],
          bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
          children: [
            const _BetaBanner(),
            const SizedBox(height: 14),
            SpeechBubble(speaker: c.name, text: speech),
            const SizedBox(height: 18),
            if (_loading)
              const _Thinking()
            else if (_fortune != null)
              AiFortuneView(fortune: _fortune!)
            else
              _Fallback(fortune: _localToday(widget.storage, profile), onRetry: _load),
            const SizedBox(height: 22),
            _AskCard(characterName: c.name, onTap: _openAsk),
          ],
        ),
      ),
    );
  }
}

class _BetaBanner extends StatelessWidget {
  const _BetaBanner();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Hanok.cheongrok.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Hanok.cheongrok.withValues(alpha: 0.35)),
        ),
        child: const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, size: 18, color: Hanok.cheongrok),
            SizedBox(width: 8),
            Expanded(
              child: Text('베타 기간에는 프리미엄 기능을 무료로 써 볼 수 있어요.',
                  style: TextStyle(fontSize: 13, color: Hanok.cheongrok, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
}

class _Thinking extends StatelessWidget {
  const _Thinking();

  @override
  Widget build(BuildContext context) => const HanjiCard(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 30),
          child: Column(
            children: [
              CircularProgressIndicator(color: Hanok.yeonji),
              SizedBox(height: 16),
              Text('사주 × MBTI 풀이를 쓰는 중…', style: TextStyle(color: Hanok.muted)),
              SizedBox(height: 4),
              Text('처음엔 10~20초쯤 걸려요', style: TextStyle(color: Hanok.muted, fontSize: 12)),
            ],
          ),
        ),
      );
}

class AiFortuneView extends StatelessWidget {
  final AiFortune fortune;
  const AiFortuneView({super.key, required this.fortune});

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(fontSize: 15, height: 1.7, color: Hanok.meok);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HanjiCard(
          color: const Color(0xFFFFF7E8),
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
          child: Column(
            children: [
              const Text('오늘의 깊은 한 줄',
                  style: TextStyle(fontFamily: Hanok.serif, color: Hanok.yeonji, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(fortune.headline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: Hanok.serif,
                      fontFamilyFallback: Hanok.fallback,
                      fontSize: 19,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: Hanok.meok)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionTitle('사주 × MBTI 풀이'),
        HanjiCard(
            child: Text(fortune.reading,
                style: body.copyWith(fontFamilyFallback: Hanok.fallback))),
        const SizedBox(height: 22),
        const SectionTitle('하루의 흐름'),
        HanjiCard(
          child: Column(
            children: [
              _FlowRow(icon: Icons.wb_twilight_rounded, label: '아침', text: fortune.morning),
              const Divider(height: 22),
              _FlowRow(icon: Icons.wb_sunny_rounded, label: '오후', text: fortune.afternoon),
              const Divider(height: 22),
              _FlowRow(icon: Icons.nightlight_round, label: '저녁', text: fortune.evening),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionTitle('나만의 솔루션'),
        for (var i = 0; i < fortune.solutions.length; i++) ...[
          HanjiCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SealStamp('${i + 1}', size: 26),
                const SizedBox(width: 12),
                Expanded(child: Text(fortune.solutions[i], style: body)),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: _MiniCard(
                    icon: Icons.do_not_disturb_on_outlined, title: '오늘은 피해요', text: fortune.avoid, color: Hanok.yeonji)),
            const SizedBox(width: 10),
            Expanded(
                child: _MiniCard(
                    icon: Icons.local_florist_outlined, title: '행운 팁', text: fortune.luckyTip, color: Hanok.cheongrok)),
          ],
        ),
      ],
    );
  }
}

class _FlowRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String text;
  const _FlowRow({required this.icon, required this.label, required this.text});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Hanok.geum),
          const SizedBox(width: 8),
          SizedBox(
            width: 34,
            child: Text(label,
                style: const TextStyle(fontFamily: Hanok.serif, fontWeight: FontWeight.w700, color: Hanok.meok)),
          ),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.6, color: Hanok.meok))),
        ],
      );
}

class _MiniCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Color color;
  const _MiniCard({required this.icon, required this.title, required this.text, required this.color});

  @override
  Widget build(BuildContext context) => HanjiCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(title, style: TextStyle(fontFamily: Hanok.serif, fontWeight: FontWeight.w700, color: color)),
            ]),
            const SizedBox(height: 8),
            Text(text, style: const TextStyle(fontSize: 13.5, height: 1.55, color: Hanok.meok)),
          ],
        ),
      );
}

/// AI 서버가 안 될 때 — 앱이 계산한 오늘 운세를 대신 보여 주고, 다시 시도할 수 있게 해요.
class _Fallback extends StatelessWidget {
  final Fortune fortune;
  final VoidCallback onRetry;
  const _Fallback({required this.fortune, required this.onRetry});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HanjiCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('오늘의 기본 운세',
                    style: TextStyle(fontFamily: Hanok.serif, color: Hanok.yeonji, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(fortune.summary,
                    style: const TextStyle(
                        fontFamily: Hanok.serif, fontSize: 17, fontWeight: FontWeight.w700, color: Hanok.meok)),
                const SizedBox(height: 10),
                Text(fortune.message, style: const TextStyle(fontSize: 14.5, height: 1.65, color: Hanok.meok)),
                if (fortune.actions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final a in fortune.actions)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('· $a', style: const TextStyle(fontSize: 14, height: 1.5, color: Hanok.meok)),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('AI 풀이 다시 받기'),
            ),
          ),
        ],
      );
}

class _AskCard extends StatelessWidget {
  final String characterName;
  final VoidCallback onTap;
  const _AskCard({required this.characterName, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: HanjiCard(
            color: const Color(0xFFFBEFEA),
            child: Row(
              children: [
                const Icon(Icons.forum_rounded, color: Hanok.yeonji, size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${josa(characterName, '과', '와')} 고민 상담',
                          style: const TextStyle(
                              fontFamily: Hanok.serif, fontSize: 16.5, fontWeight: FontWeight.w700, color: Hanok.meok)),
                      const SizedBox(height: 4),
                      const Text('연애·일·인간관계, 무엇이든 하루 3번까지 물어보세요',
                          style: TextStyle(fontSize: 12.5, color: Hanok.muted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Hanok.muted),
              ],
            ),
          ),
        ),
      );
}

// ══════════════════════ 고민 상담 ══════════════════════

class AskScreen extends StatefulWidget {
  final Storage storage;
  final PremiumApi api;
  const AskScreen({super.key, required this.storage, required this.api});

  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late List<AskEntry> _items = widget.api.todayAsks;
  late int _remaining = widget.api.remainingAsks;
  String? _pending; // 답을 기다리는 질문
  String? _error;

  static const _examples = [
    '썸 타는 사람에게 먼저 연락해도 될까요?',
    '이직을 고민 중인데 지금 움직여도 될까요?',
    '친구와 서운한 일이 있었는데 어떻게 풀까요?',
  ];

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? text]) async {
    final q = (text ?? _input.text).trim();
    if (q.length < 2 || _pending != null || _remaining <= 0) return;
    final profile = widget.storage.profile!;
    FocusScope.of(context).unfocus();
    setState(() {
      _pending = q;
      _error = null;
      _input.clear();
    });
    _toBottom();
    try {
      final r = await widget.api.ask(profile, _localToday(widget.storage, profile), q);
      if (!mounted) return;
      setState(() {
        _items = widget.api.todayAsks;
        _remaining = r.remaining;
        _pending = null;
      });
    } on PremiumException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        if (e.code == 'ask_limit') _remaining = 0;
        if (e.code != 'ask_limit') _input.text = q; // 다시 보낼 수 있게 질문을 돌려놓아요
        _pending = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = const PremiumException('unknown').message;
        _input.text = q;
        _pending = null;
      });
    }
    _toBottom();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.storage.profile!;
    final c = characterFor(profile.mbti, profile.gender);
    final canAsk = _remaining > 0 && _pending == null;

    return HanjiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text('${c.name}의 고민 상담'),
          bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  _Bubble.character(
                    name: c.name,
                    text: '${profile.nickname}님, 요즘 마음에 걸리는 일이 있나요? '
                        '오늘의 사주 기운과 ${profile.mbti} 성향을 함께 보고 이야기해 드릴게요.',
                  ),
                  if (_items.isEmpty && _pending == null) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final e in _examples)
                          ActionChip(
                            label: Text(e, style: const TextStyle(fontSize: 12.5)),
                            onPressed: canAsk ? () => _send(e) : null,
                          ),
                      ],
                    ),
                  ],
                  for (final e in _items) ...[
                    _Bubble.me(text: e.question),
                    _Bubble.character(name: c.name, text: e.answer),
                  ],
                  if (_pending != null) ...[
                    _Bubble.me(text: _pending!),
                    _Bubble.character(name: c.name, text: '음… 오늘의 기운을 살펴보는 중이에요', typing: true),
                  ],
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(_error!,
                          textAlign: TextAlign.center, style: const TextStyle(color: Hanok.yeonji, fontSize: 13)),
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    '재미와 참고용 상담이에요. 건강·법률·돈 문제는 꼭 전문가와 상의해 주세요.\n'
                    '마음이 너무 힘들 땐 109(자살예방상담) 또는 1577-0199(정신건강상담)에 전화해 주세요.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, height: 1.5, color: Hanok.muted),
                  ),
                ],
              ),
            ),
            _InputBar(
              controller: _input,
              enabled: canAsk,
              remaining: _remaining,
              onSend: () => _send(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String text;
  final String? name;
  final bool mine;
  final bool typing;
  const _Bubble.me({required this.text})
      : mine = true,
        name = null,
        typing = false;
  const _Bubble.character({required String this.name, required this.text, this.typing = false}) : mine = false;

  @override
  Widget build(BuildContext context) {
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: mine ? Hanok.jjok : Hanok.paper,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(14),
          topRight: const Radius.circular(14),
          bottomLeft: Radius.circular(mine ? 14 : 3),
          bottomRight: Radius.circular(mine ? 3 : 14),
        ),
        border: mine ? null : Border.all(color: Hanok.geum.withValues(alpha: 0.45)),
      ),
      child: typing
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(
                  width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Hanok.yeonji)),
              const SizedBox(width: 10),
              Flexible(child: Text(text, style: const TextStyle(color: Hanok.muted, fontSize: 14))),
            ])
          : Text(text,
              style: TextStyle(
                  color: mine ? Colors.white : Hanok.meok,
                  fontSize: 14.5,
                  height: 1.6,
                  fontFamilyFallback: Hanok.fallback)),
    );
    if (mine) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Align(alignment: Alignment.centerRight, child: bubble),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SealStamp(name!.characters.first, size: 32),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name!, style: const TextStyle(fontSize: 12, color: Hanok.muted, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                bubble,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final int remaining;
  final VoidCallback onSend;
  const _InputBar({required this.controller, required this.enabled, required this.remaining, required this.onSend});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Hanok.hanjiDeep,
          border: Border(top: BorderSide(color: Hanok.geum.withValues(alpha: 0.4))),
        ),
        padding: EdgeInsets.fromLTRB(12, 8, 8, 8 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(remaining > 0 ? '오늘 남은 상담 $remaining/${PremiumApi.askLimit}번' : '오늘 상담을 모두 썼어요. 내일 다시 만나요!',
                style: const TextStyle(fontSize: 12, color: Hanok.muted)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    enabled: remaining > 0,
                    maxLength: 300,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    decoration: const InputDecoration(
                      hintText: '고민을 적어 주세요',
                      counterText: '',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  onPressed: enabled ? onSend : null,
                  style: IconButton.styleFrom(backgroundColor: Hanok.yeonji),
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ],
            ),
          ],
        ),
      );
}

// ══════════════════════ 프리미엄 안내 ══════════════════════

class PremiumIntroScreen extends StatelessWidget {
  const PremiumIntroScreen({super.key});

  static const _features = [
    (Icons.auto_awesome_rounded, 'AI 깊은 운세', '사주와 MBTI를 함께 엮어, 하루의 흐름과 나만의 솔루션 3가지를 매일 새로 풀어 드려요.'),
    (Icons.forum_rounded, '캐릭터 고민 상담', '연애·일·인간관계 고민을 내 캐릭터에게 하루 3번까지 물어볼 수 있어요.'),
    (Icons.chat_bubble_rounded, '카카오톡 운세 (준비 중)', '매일 아침 나에게 보내기로 오늘의 운세를 받아 볼 수 있게 준비하고 있어요.'),
    (Icons.insights_rounded, '주간 리포트 (준비 중)', '한 주의 운세 흐름을 모아 정리해 드릴 예정이에요.'),
  ];

  @override
  Widget build(BuildContext context) => HanjiBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text('프리미엄'),
            bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
            children: [
              const Center(child: SealStamp('福', size: 56)),
              const SizedBox(height: 14),
              const Text('내 캐릭터와 더 깊게, 매일',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: Hanok.serif, fontSize: 21, fontWeight: FontWeight.w700, color: Hanok.meok)),
              const SizedBox(height: 20),
              for (final (icon, title, desc) in _features) ...[
                HanjiCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: Hanok.yeonji),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                                style: const TextStyle(
                                    fontFamily: Hanok.serif, fontWeight: FontWeight.w700, color: Hanok.meok)),
                            const SizedBox(height: 4),
                            Text(desc, style: const TextStyle(fontSize: 13.5, height: 1.55, color: Hanok.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 10),
              HanjiCard(
                color: const Color(0xFFFFF7E8),
                child: Column(
                  children: [
                    const Text('월 2,900원 · 첫 7일 무료',
                        style: TextStyle(
                            fontFamily: Hanok.serif, fontSize: 18, fontWeight: FontWeight.w700, color: Hanok.yeonji)),
                    const SizedBox(height: 6),
                    const Text('정식 출시 후 Google Play에서 구독할 수 있어요.\n지금은 베타 기간이라 무료로 써 볼 수 있어요.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, height: 1.55, color: Hanok.muted)),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('베타로 계속 쓰기'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'AI 풀이를 위해 별명·성별·사주 기둥·MBTI·혈액형·별자리와 오늘의 운세 요약이 서버로 전송돼요. '
                '이름·연락처 같은 개인정보는 보내지 않고, 서버 기록은 7일 뒤 자동으로 지워져요. '
                '지난 AI 운세는 내 폰에 90일까지 보관돼요.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, height: 1.5, color: Hanok.muted),
              ),
            ],
          ),
        ),
      );
}
