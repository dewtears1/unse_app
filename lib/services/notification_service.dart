import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'prompts.dart';

/// 매일 아침 "오늘의 운세" 알림. 알림을 누르면 앱이 열리고 그날 운세를 불러옵니다.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  static const _dailyId = 1;
  final _plugin = FlutterLocalNotificationsPlugin();
  late final tz.Location _seoul;

  static const _lines = [
    '오늘의 별빛이 도착했어요! 같이 확인해볼까요? ✨',
    '좋은 아침이에요! 오늘 하루 힌트를 챙겨왔어요 🌟',
    '오늘은 어떤 하루일까요? 살짝 엿보러 가요 🔭',
    '오늘도 응원할 준비 완료! 운세 보러 와요 💫',
  ];

  Future<void> init() async {
    tzdata.initializeTimeZones();
    _seoul = tz.getLocation('Asia/Seoul');
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
  }

  /// Android 13+ 알림 권한 요청. 허용하면 true.
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  Future<void> scheduleDaily(TimeOfDay time) async {
    await cancelDaily();
    final now = tz.TZDateTime.now(_seoul);
    var next = tz.TZDateTime(
        _seoul, now.year, now.month, now.day, time.hour, time.minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));

    await _plugin.zonedSchedule(
      id: _dailyId,
      title: '$buddyName의 오늘의 운세',
      body: _lines[Random().nextInt(_lines.length)],
      scheduledDate: next,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_fortune',
          '오늘의 운세 알림',
          channelDescription: '매일 정해진 시간에 오늘의 운세를 알려드려요',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      // 정확한 알람 권한 없이도 동작하도록 inexact 사용 (몇 분 오차 가능)
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelDaily() => _plugin.cancelAll();
}
