import 'package:flutter/material.dart';

import '../models/fortune.dart';
import '../models/profile.dart';
import '../services/zodiac.dart';
import '../services/storage.dart';
import '../widgets/fortune_buddy.dart';
import 'home_screen.dart';

const _mbtiTypes = [
  'INTJ', 'INTP', 'ENTJ', 'ENTP', 'INFJ', 'INFP', 'ENFJ', 'ENFP',
  'ISTJ', 'ISFJ', 'ESTJ', 'ESFJ', 'ISTP', 'ISFP', 'ESTP', 'ESFP',
];
const _bloodTypes = ['A', 'B', 'O', 'AB'];

/// 내 정보 입력·수정 화면. 처음 실행할 때와 설정에서 수정할 때 같이 씁니다.
class ProfileScreen extends StatefulWidget {
  final Storage storage;
  final bool isFirstRun;
  const ProfileScreen({super.key, required this.storage, this.isFirstRun = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nickname = TextEditingController();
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
      _birthDate = p.birthDate;
      _timeUnknown = p.birthHour == null;
      if (p.birthHour != null) {
        _birthTime = TimeOfDay(hour: p.birthHour!, minute: p.birthMinute ?? 0);
      }
      _mbti = p.mbti;
      _blood = p.bloodType;
    }
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  bool get _valid =>
      _nickname.text.trim().isNotEmpty &&
      _birthDate != null &&
      (_timeUnknown || _birthTime != null) &&
      _mbti != null &&
      _blood != null;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(1995, 1, 1),
      firstDate: DateTime(1920),
      lastDate: now,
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
      birthDate: DateTime(_birthDate!.year, _birthDate!.month, _birthDate!.day),
      birthHour: _timeUnknown ? null : _birthTime!.hour,
      birthMinute: _timeUnknown ? null : _birthTime!.minute,
      mbti: _mbti!,
      bloodType: _blood!,
    );
    await widget.storage.saveProfile(p);
    if (!mounted) return;
    if (widget.isFirstRun) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => HomeScreen(storage: widget.storage),
      ));
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final zodiac = _birthDate == null ? null : zodiacOf(_birthDate!);

    return Scaffold(
      appBar: AppBar(title: Text(widget.isFirstRun ? '반가워요!' : '내 정보 수정')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          if (widget.isFirstRun) ...[
            const Center(child: FortuneBuddy(mood: BuddyMood.great, size: 130)),
            const SizedBox(height: 8),
            const BuddySpeech(
                text: '안녕하세요, 저는 콩별이예요! 몇 가지만 알려주시면 매일 운세와 응원을 전해드릴게요 ✨'),
            const SizedBox(height: 24),
          ],
          _label('닉네임'),
          TextField(
            controller: _nickname,
            maxLength: 12,
            decoration: const InputDecoration(hintText: '콩별이가 부를 이름', counterText: ''),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 18),

          _label('생년월일 (양력)'),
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
                  style: text.bodySmall?.copyWith(color: scheme.primary)),
            ),
          const SizedBox(height: 18),

          _label('태어난 시간'),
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
          const SizedBox(height: 10),

          _label('MBTI'),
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
          const SizedBox(height: 22),

          _label('혈액형'),
          SegmentedButton<String>(
            segments: [
              for (final b in _bloodTypes) ButtonSegment(value: b, label: Text('$b형')),
            ],
            selected: {if (_blood != null) _blood!},
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _blood = s.isEmpty ? null : s.first),
          ),
          const SizedBox(height: 32),

          FilledButton(
            onPressed: _valid ? _save : null,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(widget.isFirstRun ? '시작하기' : '저장'),
          ),
        ],
      ),
    );
  }

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(s, style: const TextStyle(fontWeight: FontWeight.w700)),
      );
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  const _PickerTile({required this.icon, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(icon, color: onTap == null ? scheme.outline : scheme.primary),
              const SizedBox(width: 12),
              Text(text,
                  style: TextStyle(color: onTap == null ? scheme.outline : null)),
            ],
          ),
        ),
      ),
    );
  }
}
