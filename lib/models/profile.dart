import '../services/saju.dart';
import '../services/zodiac.dart';

enum Gender { male, female }

class Profile {
  final String nickname;
  final Gender gender;
  final DateTime birthDate; // 양력
  final int? birthHour; // null = 모름
  final int? birthMinute;
  final String mbti;
  final String bloodType;

  const Profile({
    required this.nickname,
    required this.gender,
    required this.birthDate,
    required this.birthHour,
    required this.birthMinute,
    required this.mbti,
    required this.bloodType,
  });

  ZodiacSign get zodiac => zodiacOf(birthDate);

  String get birthDateText =>
      '${birthDate.year}년 ${birthDate.month}월 ${birthDate.day}일 (양력)';

  String get birthTimeText {
    if (birthHour == null) return '미상';
    final h = birthHour!;
    final m = (birthMinute ?? 0).toString().padLeft(2, '0');
    final ampm = h < 12 ? '오전' : '오후';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$ampm $h12시 $m분';
  }

  String get sajuText => sajuPillars(birthDate, birthHour);
  String get dayMasterText => dayMaster(birthDate);

  Map<String, dynamic> toJson() => {
        'nickname': nickname,
        'gender': gender.name,
        'birthDate': birthDate.toIso8601String(),
        'birthHour': birthHour,
        'birthMinute': birthMinute,
        'mbti': mbti,
        'bloodType': bloodType,
      };

  /// 예전 버전에서 저장한 프로필(성별 없음)은 null을 돌려줘 다시 입력받습니다.
  static Profile? fromJson(Map<String, dynamic> j) {
    final g = j['gender'] as String?;
    if (g == null) return null;
    return Profile(
      nickname: j['nickname'] as String? ?? '',
      gender: g == 'male' ? Gender.male : Gender.female,
      birthDate: DateTime.parse(j['birthDate'] as String),
      birthHour: j['birthHour'] as int?,
      birthMinute: j['birthMinute'] as int?,
      mbti: j['mbti'] as String,
      bloodType: j['bloodType'] as String,
    );
  }
}
