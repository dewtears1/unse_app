import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fortune.dart';
import '../models/profile.dart';
import '../utils/dates.dart';

/// 프로필·알림 설정·운세 기록을 기기에 저장합니다.
class Storage {
  static const _kProfile = 'profile';
  static const _kHistory = 'history_v2';
  static const _kNotifyOn = 'notify_on';
  static const _kNotifyHour = 'notify_hour';
  static const _kNotifyMinute = 'notify_minute';
  static const _maxHistory = 90;

  final SharedPreferences _prefs;
  Storage._(this._prefs);

  static Future<Storage> open() async =>
      Storage._(await SharedPreferences.getInstance());

  // ── 프로필 ─────────────────────────
  Map<String, dynamic>? get _profileJson {
    final raw = _prefs.getString(_kProfile);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Profile? get profile {
    final j = _profileJson;
    if (j == null) return null;
    try {
      return Profile.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  /// 예전 버전 프로필(성별 없음)의 값 — 정보 입력 화면을 미리 채우는 데 씁니다.
  Map<String, dynamic>? get legacyProfile => _profileJson;

  Future<void> saveProfile(Profile p) async {
    await _prefs.setString(_kProfile, jsonEncode(p.toJson()));
    // 정보가 바뀌면 오늘 운세는 새로 계산되도록 오늘 기록만 지웁니다.
    await deleteFortune(dateKey(kstNow()));
  }

  // ── 알림 ───────────────────────────
  bool get notifyOn => _prefs.getBool(_kNotifyOn) ?? false;
  TimeOfDay get notifyTime => TimeOfDay(
        hour: _prefs.getInt(_kNotifyHour) ?? 8,
        minute: _prefs.getInt(_kNotifyMinute) ?? 0,
      );

  Future<void> saveNotify(bool on, TimeOfDay t) async {
    await _prefs.setBool(_kNotifyOn, on);
    await _prefs.setInt(_kNotifyHour, t.hour);
    await _prefs.setInt(_kNotifyMinute, t.minute);
  }

  // ── 운세 기록 (최신순) ──────────────
  List<Fortune> get history {
    final raw = _prefs.getString(_kHistory);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return [for (final e in list) Fortune.fromJson(e as Map<String, dynamic>)];
    } catch (_) {
      return [];
    }
  }

  Fortune? fortuneOf(String date) {
    for (final f in history) {
      if (f.date == date) return f;
    }
    return null;
  }

  Future<void> saveFortune(Fortune f) async {
    final list = history.where((e) => e.date != f.date).toList()
      ..insert(0, f)
      ..sort((a, b) => b.date.compareTo(a.date));
    final trimmed = list.take(_maxHistory).map((e) => e.toJson()).toList();
    await _prefs.setString(_kHistory, jsonEncode(trimmed));
  }

  Future<void> deleteFortune(String date) async {
    final list = history.where((e) => e.date != date).map((e) => e.toJson());
    await _prefs.setString(_kHistory, jsonEncode(list.toList()));
  }
}
