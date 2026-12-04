import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/notification_service.dart';
import '../services/premium_api.dart';
import '../services/storage.dart';
import '../theme/decor.dart';
import '../theme/hanok_theme.dart';
import 'gallery_screen.dart';
import 'profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  final Storage storage;
  const SettingsScreen({super.key, required this.storage});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _notifyOn = widget.storage.notifyOn;
  late TimeOfDay _notifyTime = widget.storage.notifyTime;
  String? _deviceId;

  @override
  void initState() {
    super.initState();
    PremiumApi.open().then((api) {
      if (mounted) setState(() => _deviceId = api.deviceId);
    });
  }

  Storage get _storage => widget.storage;

  void _toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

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
    if (on) _toast('매일 ${_notifyTime.format(context)}에 알려드릴게요');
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
    final p = _storage.profile;
    return HanjiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('설정'),
          bottom: const PreferredSize(preferredSize: Size.fromHeight(10), child: DancheongBand()),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
          children: [
            const SectionTitle('내 정보'),
            HanjiCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.person_rounded, color: Hanok.yeonji),
                title: Text(p?.nickname ?? '', style: const TextStyle(fontFamily: Hanok.serif)),
                subtitle: Text(p == null ? '' : '${p.mbti} · ${p.bloodType}형 · ${p.zodiac.name}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final changed = await Navigator.of(context)
                      .push<bool>(MaterialPageRoute(builder: (_) => ProfileScreen(storage: _storage)));
                  if (changed == true) setState(() {});
                },
              ),
            ),
            const SizedBox(height: 22),
            const SectionTitle('캐릭터'),
            HanjiCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.auto_awesome_rounded, color: Hanok.yeonji),
                title: const Text('도령 · 선녀 도감', style: TextStyle(fontFamily: Hanok.serif)),
                subtitle: const Text('MBTI별 32명의 캐릭터를 모두 만나보세요'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GalleryScreen())),
              ),
            ),
            const SizedBox(height: 22),
            const SectionTitle('매일 아침 알림'),
            HanjiCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_active_rounded, color: Hanok.yeonji),
                    title: const Text('오늘의 운세 알림 받기'),
                    value: _notifyOn,
                    activeTrackColor: Hanok.yeonji,
                    onChanged: _setNotify,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    enabled: _notifyOn,
                    leading: const Icon(Icons.alarm_rounded, color: Hanok.yeonji),
                    title: const Text('알림 시간'),
                    trailing: Text(_notifyTime.format(context),
                        style: const TextStyle(fontFamily: Hanok.serif, color: Hanok.yeonji, fontSize: 16)),
                    onTap: _pickNotifyTime,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionTitle('개인정보'),
            HanjiCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.fingerprint_rounded, color: Hanok.yeonji),
                title: const Text('기기 번호'),
                subtitle: Text(_deviceId ?? '…',
                    style: const TextStyle(fontSize: 12, letterSpacing: 0.3, color: Hanok.muted)),
                trailing: const Icon(Icons.copy_rounded, size: 20),
                onTap: _deviceId == null
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: _deviceId!));
                        if (mounted) _toast('기기 번호를 복사했어요. 서버 기록 삭제를 요청할 때 함께 보내 주세요.');
                      },
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              '기본 운세는 인터넷 없이 이 휴대폰 안에서 만들어져요. AI 깊은 운세·고민 상담을 쓸 때만 '
              '필요한 정보가 서버로 전송되고, 서버 기록은 7일 뒤 자동으로 지워져요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Hanok.muted, fontSize: 12.5, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
