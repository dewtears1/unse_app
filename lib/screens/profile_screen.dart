import 'package:flutter/material.dart';

import '../characters/character_view.dart';
import '../characters/idol_roster.dart';
import '../models/fortune.dart';
import '../models/profile.dart';
import '../services/storage.dart';
import '../services/zodiac.dart';
import '../theme/decor.dart';
import '../theme/hanok_theme.dart';
import 'home_screen.dart';

const _mbtiTypes = [
  'INTJ', 'INTP', 'ENTJ', 'ENTP', 'INFJ', 'INFP', 'ENFJ', 'ENFP',
  'ISTJ', 'ISFJ', 'ESTJ', 'ESFJ', 'ISTP', 'ISFP', 'ESTP', 'ESFP',
];
const _bloodTypes = ['A', 'B', 'O', 'AB'];

/// 내 정보 입력·수정 화면. 성별과 MBTI를 고르면 함께할 캐릭터가 바로 나타나요.
class ProfileScreen extends StatefulWidget {
  final Storage storage;
  final bool isFirstRun;
  const ProfileScreen({super.key, required this.storage, this.isFirstRun = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nickname = TextEditingController();
  Gender? _gender;
  DateTime? _birthDate;
  TimeOfDay? _birthTime;
  bool _timeUnknown = false;
  String? _mbti;
  String? _blood;

  @override
  void initState() {
    super.initState();
    final p = widget.storage.profile;
    if (p != null) {
      _nickname.text = p.nickname;
      _gender = p.gender;
      _birthDate = p.birthDate;
      _timeUnknown = p.birthHour == null;
      if (p.birthHour != null) _birthTime = TimeOfDay(hour: p.birthHour!, minute: p.birthMinute ?? 0);
      _mbti = p.mbti;
      _blood = p.bloodType;
    } else {
      // 예전 버전에서 입력한 정보가 있으면 미리 채워둡니다 (성별만 새로 고르면 돼요).
      final j = widget.storage.legacyProfile;
      if (j != null) {
        try {
          _nickname.text = j['nickname'] as String? ?? '';
          _birthDate = DateTime.parse(j['birthDate'] as String);
          final h = j['birthHour'] as int?;
          _timeUnknown = h == null;
          if (h != null) _birthTime = TimeOfDay(hour: h, minute: j['birthMinute'] as int? ?? 0);
          _mbti = j['mbti'] as String?;
          _blood = j['bloodType'] as String?;
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  bool get _valid =>
      _nickname.text.trim().isNotEmpty &&
      _gender != null &&
      _birthDate != null &&
      (_timeUnknown || _birthTime != null) &&
      _mbti != null &&
      _blood != null;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(1995, 1, 1),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
      helpText: '생년월일 (양력)',
    );
    if (d != null) setState(() => _birthDate = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _birthTime ?? const TimeOfDay(hour: 12, minute: 0),
      helpText: '태어난 시간',
    );
    if (t != null) setState(() => _birthTime = t);
  }

  Future<void> _save() async {
    final p = Profile(
      nickname: _nickname.text.trim(),
      gender: _gender!,
      birthDate: DateTime(_birthDate!.year, _birthDate!.month, _birthDate!.day),
      birthHour: _timeUnknown ? null : _birthTime!.hour,
      birthMinute: _timeUnknown ? null : _birthTime!.minute,
      mbti: _mbti!,
      bloodType: _blood!,
    );
    await widget.storage.saveProfile(p);
    if (!mounted) return;
    if (widget.isFirstRun) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => HomeScreen(storage: widget.storage)));
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zodiac = _birthDate == null ? null : zodiacOf(_birthDate!);
    final preview = (_gender != null && _mbti != null) ? characterFor(_mbti!, _gender!) : null;

    return HanjiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(widget.isFirstRun ? '반가워요!' : '내 정보 수정'),
          bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            if (widget.isFirstRun) ...[
              const HanjiCard(
                child: Text(
                  '성별과 MBTI를 고르면 32명의 도령·선녀 중 나와 꼭 맞는 캐릭터가 매일 운세를 전해드려요.',
                  style: TextStyle(height: 1.6),
                ),
              ),
              const SizedBox(height: 20),
            ],
            const SectionTitle('닉네임'),
            TextField(
              controller: _nickname,
              maxLength: 12,
              decoration: const InputDecoration(hintText: '캐릭터가 불러줄 이름', counterText: ''),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),

            const SectionTitle('성별'),
            SegmentedButton<Gender>(
              segments: const [
                ButtonSegment(value: Gender.male, label: Text('남자 · 도령')),
                ButtonSegment(value: Gender.female, label: Text('여자 · 선녀')),
              ],
              selected: {if (_gender != null) _gender!},
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _gender = s.isEmpty ? null : s.first),
            ),
            const SizedBox(height: 20),

            const SectionTitle('MBTI'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in _mbtiTypes)
                  ChoiceChip(
                    label: Text(m),
                    selected: _mbti == m,
                    onSelected: (_) => setState(() => _mbti = m),
                  ),
              ],
            ),
            if (preview != null) ...[
              const SizedBox(height: 16),
              SunMoonStage(
                height: 260,
                child: CharacterView(character: preview, mood: BuddyMood.great, size: 230),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text('${preview.title} ${preview.name}',
                    style: const TextStyle(fontFamily: Hanok.serif, fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              Center(
                child: Text(preview.intro, style: const TextStyle(color: Hanok.muted, fontSize: 13)),
              ),
            ],
            const SizedBox(height: 22),

            const SectionTitle('생년월일 (양력)'),
            _PickerTile(
              icon: Icons.cake_rounded,
              text: _birthDate == null
                  ? '날짜 선택'
                  : '${_birthDate!.year}년 ${_birthDate!.month}월 ${_birthDate!.day}일',
              onTap: _pickDate,
            ),
            if (zodiac != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: Text('${zodiac.symbol} ${zodiac.name} · ${zodiac.house}',
                    style: const TextStyle(color: Hanok.yeonji, fontSize: 13)),
              ),
            const SizedBox(height: 20),

            const SectionTitle('태어난 시간'),
            _PickerTile(
              icon: Icons.schedule_rounded,
              text: _timeUnknown
                  ? '모름'
                  : _birthTime == null
                      ? '시간 선택'
                      : _birthTime!.format(context),
              onTap: _timeUnknown ? null : _pickTime,
            ),
            CheckboxListTile(
              value: _timeUnknown,
              onChanged: (v) => setState(() => _timeUnknown = v ?? false),
              title: const Text('태어난 시간을 몰라요'),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
            const SizedBox(height: 12),

            const SectionTitle('혈액형'),
            SegmentedButton<String>(
              segments: [for (final b in _bloodTypes) ButtonSegment(value: b, label: Text('$b형'))],
              selected: {if (_blood != null) _blood!},
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _blood = s.isEmpty ? null : s.first),
            ),
            const SizedBox(height: 32),

            FilledButton(
              onPressed: _valid ? _save : null,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              child: Text(widget.isFirstRun ? '시작하기' : '저장'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  const _PickerTile({required this.icon, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: Hanok.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: Hanok.geum.withValues(alpha: 0.45)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(icon, color: enabled ? Hanok.yeonji : Hanok.muted),
              const SizedBox(width: 12),
              Text(text, style: TextStyle(color: enabled ? Hanok.meok : Hanok.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
