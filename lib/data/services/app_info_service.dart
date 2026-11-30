// lib/data/services/app_info_service.dart
import 'package:package_info_plus/package_info_plus.dart';

/// 설치된 앱의 버전 정보를 읽는다 (10주차).
///
/// 화면에 `1.0.0` 을 직접 적지 않는 이유는, `pubspec.yaml` 의 `version` 을
/// 올린 뒤 화면 문구를 같이 고치는 것을 깜빡하면 앱이 거짓말을 하기 때문이다.
/// 값의 출처를 **설치된 패키지 자신**으로 두면 어긋날 수가 없다.
///
/// `pubspec.yaml` 의 `version: 1.0.0+1` 이 Android 의 versionName/versionCode,
/// iOS 의 CFBundleShortVersionString/CFBundleVersion 으로 들어가고,
/// 이 service 는 그렇게 **빌드에 새겨진 값**을 다시 읽어 온다.
/// 그래서 Hot Reload 로는 바뀌지 않고 다시 빌드해야 반영된다.
class AppInfoService {
  /// "1.0.0 (1)" 형식의 문구를 만든다.
  Future<String> getVersionLabel() async {
    final info = await PackageInfo.fromPlatform();
    return '${info.version} (${info.buildNumber})';
  }
}
