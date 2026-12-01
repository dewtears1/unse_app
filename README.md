# 콩별이 운세 (Flutter · Android)

사주 · MBTI · 혈액형 · 별자리로 오늘의 운세를 보여주고, 응원 캐릭터 **콩별이**가 결과에 맞춰 응원하거나 위로해주는 앱입니다.

## 기능
- **정보 입력**: 닉네임, 생년월일(양력), 태어난 시간(모름 가능), MBTI, 혈액형을 입력하면 별자리를 자동으로 계산합니다.
- **오늘의 운세**: 사주 간지를 앱에서 계산해 Claude API에 보냅니다. 결과는 한 줄 요약, 분야별 운세(별점 포함), 행동 가이드 체크리스트, 한마디로 보여줍니다.
- **콩별이**: 결과의 분위기(great / good / calm / care)에 따라 색, 표정, 동작이 바뀝니다. 응원이나 위로의 말은 말풍선에 타이핑되듯 나타나고, 캐릭터를 탭하면 폴짝 뜁니다.
- **내 정보 저장**: 한 번 입력하면 다음부터 바로 오늘의 운세로 시작합니다.
- **지난 운세**: 날짜별로 최대 90일치를 보관합니다. 옆으로 밀면 삭제됩니다.
- **매일 아침 알림**: 정한 시간에 알림이 오고, 누르면 그날 운세를 불러옵니다.

## 준비물
- Flutter **3.44 이상** (`flutter upgrade`). `flutter_local_notifications` 23.x가 이 버전을 요구합니다.
- Android Studio, Android SDK (compileSdk 37 이상)
- Anthropic API 키 (https://console.anthropic.com)

## 설치 순서

### 1) Flutter 프로젝트 만들고 코드 덮어쓰기
```bash
flutter create --org com.example --platforms android unse_app_project
cd unse_app_project
# 이 폴더의 lib/, test/, pubspec.yaml 을 프로젝트에 덮어쓰기
cp -r /path/to/unse_app/lib /path/to/unse_app/test /path/to/unse_app/pubspec.yaml .
flutter pub get
```
`pubspec.yaml`의 `name: unse_app`은 그대로 두세요. 테스트 코드의 import가 이 이름을 씁니다.

### 2) `android/app/build.gradle.kts` 수정 (알림 플러그인 필수 설정)
```kotlin
android {
    compileSdk = 37   // flutter.compileSdkVersion 이 37보다 낮으면 숫자로 지정

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    // 템플릿에 kotlinOptions(또는 kotlin { compilerOptions })가 있으면 JVM 타깃을 17로 맞춰주세요

    defaultConfig {
        minSdk = 24   // 암호화 저장소는 23 이상 필요
        multiDexEnabled = true
        // ...기존 설정 유지
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```
빌드할 때 Android Gradle Plugin 버전 오류가 나면 `android/settings.gradle.kts`의 `com.android.application` 버전을 **9.1.1 이상**으로 올리세요.

### 3) `android/app/src/main/AndroidManifest.xml` 수정
`<manifest>` 바로 아래에 권한을 추가합니다.
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```
`<application>` 안, `<activity>` 다음에 알림 리시버를 추가합니다.
```xml
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED"/>
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
        <action android:name="android.intent.action.QUICKBOOT_POWERON" />
        <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
    </intent-filter>
</receiver>
```
`INTERNET` 권한이 없으면 디버그 빌드에서는 동작해도 **릴리스 APK에서는 운세를 불러오지 못합니다.**

앱 이름을 바꾸려면 `<application android:label="콩별이 운세" ...>`로 수정하세요.

### 4) 실행
```bash
flutter test        # 사주 계산·별자리·JSON 파싱 테스트
flutter run         # 폰을 연결하거나 에뮬레이터를 켠 상태에서
flutter build apk --release   # 설치용 APK: build/app/outputs/flutter-apk/app-release.apk
```
앱을 처음 열면 정보 입력 화면이 나옵니다. 정보를 입력한 뒤 **설정 → Claude API**에 키를 넣으면 오늘의 운세가 바로 만들어집니다.

## 폴더 구조
```
lib/
  main.dart                      앱 시작, 테마, 첫 화면 분기
  models/profile.dart            사용자 정보
  models/fortune.dart            운세 결과 (JSON ↔ 객체)
  services/saju.dart             사주 간지 계산 (연·월·일·시주, 일간, 오늘의 일진)
  services/zodiac.dart           서양 별자리 + 궁·수호성 정보
  services/prompts.dart          시스템/유저 프롬프트 (JSON 출력 형식 포함)
  services/claude_service.dart   Claude Messages API 호출
  services/storage.dart          프로필·기록·설정 저장 (API 키는 암호화 저장소)
  services/notification_service.dart  매일 알림
  screens/                       홈, 정보 입력, 지난 운세, 설정
  widgets/fortune_buddy.dart     콩별이 캐릭터 (CustomPainter 애니메이션) + 말풍선
  widgets/fortune_view.dart      운세 결과 화면 구성
```

## 알아둘 점
- **API 키 보안**: 지금은 앱이 Claude API를 직접 부릅니다. 혼자 테스트할 때만 쓰고, 다른 사람에게 배포하기 전에는 서버(예: Cloudflare Workers)를 거치도록 바꿔야 합니다.
- **사주 정확도**: 월이 바뀌는 절기를 근사 날짜로 계산합니다. 절기 당일이나 전후 하루에 태어난 사람은 월주가 하루 차이로 틀릴 수 있습니다. 진태양시(약 30분) 보정도 하지 않습니다. 생일은 양력만 받습니다.
- **알림 시간**: 정확한 알람 권한 없이 동작하도록 inexact 방식을 써서 몇 분 늦게 올 수 있습니다.
- **비용**: 운세 1회에 입력 약 1.5천 토큰, 출력 약 1천 토큰이 듭니다. 하루 1번은 자동으로 만들고, 그 뒤로는 "운세 새로 받기"를 누를 때만 다시 호출합니다.
