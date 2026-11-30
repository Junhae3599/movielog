// lib/view_models/about_view_model.dart
import 'package:flutter/foundation.dart';

import '../core/utils/safe_notify.dart';
import '../data/services/app_info_service.dart';

/// 앱 정보 화면의 버전 문구 상태 (10주차).
///
/// 버전을 읽는 일은 네이티브 채널을 거치므로 비동기다. 읽는 동안 화면을
/// 벗어나면 dispose 된 ViewModel 에 알림이 가므로 [SafeNotify] 로 막는다.
///
/// 읽기에 실패해도 **문구만 바꾼다.** 앱 정보 화면 전체를 오류 화면으로
/// 만들면 정작 보여줘야 할 TMDB 출처 표기까지 사라진다.
class AboutViewModel extends ChangeNotifier with SafeNotify {
  AboutViewModel(this._service);

  final AppInfoService _service;

  String _versionLabel = '확인 중...';

  String get versionLabel => _versionLabel;

  Future<void> load() async {
    try {
      _versionLabel = await _service.getVersionLabel();
    } catch (_) {
      _versionLabel = '확인할 수 없음';
    }
    notifyIfAlive();
  }
}
