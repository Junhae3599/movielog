// lib/core/session/auth_session_bridge.dart
import 'package:flutter/foundation.dart';

import 'session_guard.dart';

/// 8주차 [AuthViewModel] 의 상태 변화를 [SessionGuard] 에 전달한다.
///
/// **인증 상태의 기준은 그대로 AuthViewModel 이다.** 이 클래스는 그것을
/// 대체하지 않고 연결만 한다. 그래서 인자로 ViewModel 타입이 아니라
/// Listenable 과 함수 두 개만 받는다. (테스트에서 가짜 값을 주기 쉽다)
class AuthSessionBridge {
  AuthSessionBridge({
    required this.authSignals,
    required this.sessionVersion,
    required this.verifiedEmail,
  }) {
    authSignals.addListener(_sync);
    _sync();
  }

  final Listenable authSignals;
  final int Function() sessionVersion;

  /// signedIn 이고 내 정보(GET me)가 도착하기 전까지는 null 을 돌려준다.
  /// 서버가 확인해 준 email 만 계정 식별자로 쓰기 위해서다.
  final String? Function() verifiedEmail;

  final guard = SessionGuard();

  int? _seenVersion;
  String? _seenEmail;
  bool _disposed = false;

  void _sync() {
    if (_disposed) return;

    final version = sessionVersion();
    final email = verifiedEmail();

    // 닉네임 변경처럼 세션과 무관한 알림으로는 세션을 다시 시작하지 않는다.
    if (version == _seenVersion && email == _seenEmail) return;

    _seenVersion = version;
    _seenEmail = email;

    guard.invalidate();
    if (email != null) guard.startSession(email);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    authSignals.removeListener(_sync);
    guard.invalidate();
  }
}
