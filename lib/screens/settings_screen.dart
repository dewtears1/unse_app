import 'package:flutter/material.dart';

import '../services/notification_service.dart';
import '../services/storage.dart';
import 'profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  final Storage storage;
  const SettingsScreen({super.key, required this.storage});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _keyCtrl = TextEditingController();
  bool _obscure = true;
  late String _model = widget.storage.model;
  late bool _notifyOn = widget.storage.notifyOn;
  late TimeOfDay _notifyTime = widget.storage.notifyTime;

  Storage get _storage => widget.storage;

  @override
  void initState() {
    super.initState();
    _storage.readApiKey().then((k) {
      if (mounted && k != null) setState(() => _keyCtrl.text = k);
    });
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _saveKey() async {
    final k = _keyCtrl.text.trim();
    if (!k.startsWith('sk-ant-')) {
      _toast('Anthropic API 키는 보통 sk-ant- 로 시작해요. 다시 확인해주세요.');
      return;
    }
    await _storage.saveApiKey(k);
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    _toast('API 키를 저장했어요 🔑');
  }

  Future<void> _setNotify(bool on) async {
    if (on) {
      final granted = await NotificationService.instance.requestPermission();
      if (!granted) {
        if (mounted) _toast('알림 권한이 꺼져 있어요. 휴대폰 설정에서 알림을 허용해주세요.');
        return;
      }
      await NotificationService.instance.scheduleDaily(_notifyTime);
    } else {
      await NotificationService.instance.cancelDaily();
    }
    await _storage.saveNotify(on, _notifyTime);
    if (!mounted) return;
    setState(() => _notifyOn = on);
    if (on) _toast('매일 ${_notifyTime.format(context)}에 알려드릴게요 ⏰');
  }

  Future<void> _pickNotifyTime() async {
    final t = await showTimePicker(context: context, initialTime: _notifyTime);
    if (t == null) return;
    setState(() => _notifyTime = t);
    await _storage.saveNotify(_notifyOn, t);
    if (_notifyOn) {
      await NotificationService.instance.scheduleDaily(t);
      if (mounted) _toast('알림 시간을 ${t.format(context)}로 바꿨어요');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          _Group(title: '내 정보', children: [
            ListTile(
              leading: const Icon(Icons.person_rounded),
              title: Text(_storage.profile?.nickname ?? ''),
              subtitle: Text(_storage.profile == null
                  ? ''
                  : '${_storage.profile!.mbti} · ${_storage.profile!.bloodType}형 · ${_storage.profile!.zodiac.name}'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
                  builder: (_) => ProfileScreen(storage: _storage),
                ));
                if (changed == true) setState(() {});
              },
            ),
          ]),

          _Group(title: '매일 아침 알림', children: [
            SwitchListTile(
              secondary: const Icon(Icons.notifications_active_rounded),
              title: const Text('오늘의 운세 알림 받기'),
              value: _notifyOn,
              onChanged: _setNotify,
            ),
            ListTile(
              enabled: _notifyOn,
              leading: const Icon(Icons.alarm_rounded),
              title: const Text('알림 시간'),
              trailing: Text(_notifyTime.format(context),
                  style: text.titleSmall?.copyWith(color: scheme.primary)),
              onTap: _pickNotifyTime,
            ),
          ]),

          _Group(title: 'Claude API', children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _keyCtrl,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: 'API 키',
                  hintText: 'sk-ant-...',
                  fillColor: scheme.surfaceContainerLow,
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(onPressed: _saveKey, child: const Text('키 저장')),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: DropdownButtonFormField<String>(
                initialValue: modelOptions.containsKey(_model) ? _model : defaultModel,
                decoration: const InputDecoration(labelText: '모델', filled: false),
                items: [
                  for (final e in modelOptions.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _model = v);
                  _storage.saveModel(v);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(
                '키는 이 휴대폰의 암호화 저장소에만 보관돼요. 다만 앱에서 API를 직접 부르는 방식이라 '
                '혼자 테스트할 때만 쓰고, 다른 사람에게 배포할 때는 서버를 거치도록 바꿔주세요.',
                style: text.bodySmall?.copyWith(color: scheme.outline, height: 1.5),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Group({required this.title, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            Card(child: Column(children: children)),
          ],
        ),
      );
}
