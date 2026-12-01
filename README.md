# 오늘의 운세 (Flutter · Android)

사주 · MBTI · 혈액형 · 별자리로 오늘의 운세를 만들고, MBTI와 성별에 맞는 **도령·선녀 캐릭터**가 결과에 맞춰 응원하거나 위로해주는 앱입니다.

## 특징
- **인터넷·API 없이 동작**: 운세는 앱 안의 엔진(`lib/services/fortune_engine.dart`)이 만듭니다. 일간과 오늘 일진의 십신 관계, 일지와의 합·충, 별자리, MBTI(E/I·J/P), 혈액형을 조합합니다. 같은 사람·같은 날짜면 결과가 항상 같습니다. API 비용이 들지 않습니다.
- **캐릭터 32명**: MBTI 16종마다 갓 쓴 도령 1명, 선녀 1명이 있습니다(`lib/characters/idol_roster.dart`). 모두 코드로 그린 2등신 캐릭터입니다(`idol_avatar.dart`).
- **운세에 따른 애니메이션**
  - 아주 좋은 날: 두 팔을 들고 폴짝폴짝, 매화 꽃잎이 날립니다.
  - 좋은 날: 손을 흔들며 살랑살랑, 반짝이가 납니다.
  - 무난한 날: 숨 쉬듯 잔잔하게 움직입니다.
  - 위로가 필요한 날: 하트를 안고 토닥토닥, 고개를 기울입니다.
  - 탭하면 캐릭터가 점프합니다.
- **전통 테마**: 한지 배경, 단청 띠, 일월오봉도 무대, 낙관 도장을 썼습니다. 글꼴은 고운바탕·고운돋움(OFL)입니다.
- 지난 운세 기록(90일), 매일 아침 알림, 캐릭터 도감을 제공합니다.

## 빌드
`main`에 푸시하면 GitHub Actions가 빌드를 진행합니다(`.github/workflows/build-apk.yml`).
1. android 폴더 생성과 설정 패치(`tool/patch_android.py`)
2. 글꼴 다운로드(`tool/fetch_fonts.sh`)
3. 테스트와 캐릭터·화면 미리보기 PNG 생성(`previews` 브랜치에 게시)
4. APK를 Releases에 게시

로컬에서 빌드하려면 다음 명령을 실행하세요.
```bash
flutter create --org com.kongbyul --project-name unse_app --platforms android .
python3 tool/patch_android.py
bash tool/fetch_fonts.sh
flutter run
```

## 알아둘 점
- 사주의 월이 바뀌는 절기는 근사 날짜로 계산합니다. 진태양시 보정은 하지 않습니다. 생일은 양력만 받습니다.
- 운세는 엔터테인먼트용입니다.
