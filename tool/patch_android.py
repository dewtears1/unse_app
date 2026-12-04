"""flutter create 로 만든 android/ 폴더에 알림·저장소 플러그인에 필요한 설정을 적용합니다."""
import re
from pathlib import Path

gradle = Path("android/app/build.gradle.kts")
g = gradle.read_text()

# Java 17 + desugaring
g = re.sub(r"JavaVersion\.VERSION_\d+", "JavaVersion.VERSION_17", g)
g = re.sub(r"JvmTarget\.JVM_\d+", "JvmTarget.JVM_17", g)
if "isCoreLibraryDesugaringEnabled" not in g:
    g = g.replace("compileOptions {", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", 1)

# compileSdk 37 이상, minSdk 24 이상
g = re.sub(r"compileSdk\s*=\s*flutter\.compileSdkVersion", "compileSdk = maxOf(flutter.compileSdkVersion, 37)", g)
g = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = maxOf(flutter.minSdkVersion, 24)\n        multiDexEnabled = true", g)

# 스토어용 앱 ID (한 번 출시하면 바꿀 수 없음)
g = re.sub(r'applicationId\s*=\s*"[^"]*"', 'applicationId = "com.dewtears.kpopidolunse"', g)

# 업로드 키 서명: android/key.properties 가 있으면 그 키로, 없으면 디버그 키로 서명
if "keystoreProperties" not in g:
    # import 는 맨 위, 변수 선언은 plugins { } 블록 다음에 (Gradle 규칙)
    loader = (
        "\nval keystoreProperties = Properties()\n"
        "val keystorePropertiesFile = rootProject.file(\"key.properties\")\n"
        "if (keystorePropertiesFile.exists()) {\n"
        "    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n"
        "}\n"
    )
    start = g.index("plugins {")
    end = g.index("\n}\n", start) + 3
    g = "import java.io.FileInputStream\nimport java.util.Properties\n\n" + g[:end] + loader + g[end:]
    g = g.replace(
        "android {",
        "android {\n"
        "    signingConfigs {\n"
        "        create(\"release\") {\n"
        "            if (keystorePropertiesFile.exists()) {\n"
        "                keyAlias = keystoreProperties[\"keyAlias\"] as String\n"
        "                keyPassword = keystoreProperties[\"keyPassword\"] as String\n"
        "                storeFile = file(keystoreProperties[\"storeFile\"] as String)\n"
        "                storePassword = keystoreProperties[\"storePassword\"] as String\n"
        "            }\n"
        "        }\n"
        "    }\n",
        1,
    )
    g = re.sub(
        r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
        'signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")',
        g,
    )

if "desugar_jdk_libs" not in g:
    g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
gradle.write_text(g)

manifest = Path("android/app/src/main/AndroidManifest.xml")
m = manifest.read_text()
perms = (
    '\n    <uses-permission android:name="android.permission.INTERNET"/>'
    '\n    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>'
)
if "android.permission.INTERNET" not in m:
    m = re.sub(r"(<manifest[^>]*>)", r"\1" + perms, m, count=1)

receivers = """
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
    </application>"""
if "ScheduledNotificationReceiver" not in m:
    m = m.replace("</application>", receivers.lstrip("\n").replace("        <receiver", "        <receiver", 1), 1)

m = re.sub(r'android:label="[^"]*"', 'android:label="K-pop idol 운세"', m, count=1)
manifest.write_text(m)
print("Android 설정 적용 완료")
