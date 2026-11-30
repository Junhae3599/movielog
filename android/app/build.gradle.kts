import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 10주차: 서명키 정보는 android/key.properties 에서 읽는다.
// 이 파일과 .jks 는 .gitignore 로 커밋에서 제외한다. 서명키를 잃어버리면
// 같은 앱의 다음 버전을 업데이트로 설치할 수 없으므로 저장소 밖에 보관한다.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasKeystore = keystorePropertiesFile.exists()
if (hasKeystore) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.makeus.movielog"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // 기기와 스토어가 앱을 구분하는 이름. Play 에 올린 뒤에는 바꾸기 어렵다.
        // namespace(소스 패키지) 와 달라도 되며, 여기서는 끝에 .app 을 붙였다.
        applicationId = "com.makeus.movielog.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        // key.properties 가 없으면 이 설정 자체를 만들지 않는다.
        // 빈 값으로 만들어 두면 "Keystore file not set for signing config release"
        // 가 빌드 끝에서야 터진다.
        if (hasKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // upload keystore 가 준비돼 있으면 그 키로 서명한다.
            // 없으면 debug 키로 서명해 `flutter run --release` 는 되게 두되,
            // 제출용 APK 는 반드시 key.properties 를 만든 뒤에 빌드한다.
            // (apksigner verify --print-certs 로 어느 키인지 확인할 수 있다)
            signingConfig = if (hasKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
