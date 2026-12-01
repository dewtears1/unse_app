import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fortune.dart';
import '../models/profile.dart';

const defaultModel = 'claude-sonnet-5-5';
const modelOptions = {
  'claude-sonnet-5-5': 'Sonnet 5.5 (추천: 품질·속도 균형)',
  'claude-haiku-5-5': 'Haiku 5.5 (빠르고 저렴)',
  'claude-opus-5-5': 'Opus 5.5 (가장 깊이 있는 해석)',
};

/// 프로필·설정·운세 기록을 기기에 저장합니다.
/// API 키만 암호화 저장소(flutter_secure_storage)에 둡니다.
class Storage {
  static const _kProfile = 'profile';
  static const _kHistory = 'history';
  static const _kModel = 'model';
  static const _kNotifyOn = 'notify_on';
  static const _kNotifyHour = 'notify_hour';
  static const _kNotifyMinute = 'notify_minute';
  static const _kApiKey = 'anthropic_api_key';
  static const _maxHistory = 90;

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure = const FlutterSecureStorage();

  Storage._(this._prefs);

  static Future<Storage> open() async =>
      Storage._(await SharedPreferences.getInstance());

  // ── 프로필 ─────────────────────────
  Profile? get profile {
    final raw = _prefs.getString(_kProfile);
    if (raw == null) return null;
    try {
      return Profile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile(Profile p) =>
      _prefs.setString(_kProfile, jsonEncode(p.toJson()));

  // ── API 키 / 모델 ───────────────────
  Future<String?> readApiKey() => _secure.read(key: _kApiKey);
  Future<void> saveApiKey(String key) =>
      _secure.write(key: _kApiKey, value: key.trim());

  String get model => _prefs.getString(_kModel) ?? defaultModel;
  Future<void> saveModel(String m) => _prefs.setString(_kModel, m);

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
