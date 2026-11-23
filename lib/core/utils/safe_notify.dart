// lib/core/utils/safe_notify.dart
import 'package:flutter/foundation.dart';

/// dispose 된 뒤에는 알림을 보내지 않는 ChangeNotifier mixin.
///
/// 서버 응답은 화면을 떠난 뒤에 도착할 수 있다. 그때 이미 dispose 된
/// ViewModel 에 `notifyListeners()` 를 부르면 예외가 난다. 모든 ViewModel 이
/// 같은 방어를 해야 해서 한 번만 쓰고 공유한다.
///
/// 쓰는 법: `with SafeNotify` 를 붙이고, 알릴 때는 [notifyIfAlive] 를,
/// 응답을 반영하기 전에는 [isDisposed] 를 확인한다.
mixin SafeNotify on ChangeNotifier {
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void notifyIfAlive() {
    if (!_disposed) notifyListeners();
  }
}
