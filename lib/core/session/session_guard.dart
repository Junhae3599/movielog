// lib/core/session/session_guard.dart

/// "지금 도착한 응답이 **현재 로그인 세션**의 것인가" 를 판정한다.
///
/// 8주차의 `AuthViewModel.sessionVersion` 과 역할이 겹쳐 보이지만 보는 것이
/// 다르다. sessionVersion 은 인증 상태 자체의 번호이고, 이 Guard 는 거기에
/// **계정(email)** 을 묶어 둔다. 즐겨찾기처럼 사용자별 데이터는 "세션이 같은가"
/// 만으로는 부족하고 "같은 사람인가" 까지 맞아야 화면에 반영할 수 있다.
///
/// memberId 를 새로 추측하지 않는다. v8 로그인·내 정보 응답에 memberId 가
/// 없으므로, 서버가 확인해 준 email 을 계정 식별자로 쓴다.
class SessionGuard {
  int _generation = 0;
  String? _accountId;

  int get generation => _generation;
  String? get accountId => _accountId;

  /// 인증 쪽이 **검증을 마친** 새 세션을 시작할 때만 부른다.
  ///
  /// 화면이나 ViewModel 에서 부르지 않고, build 마다 부르지도 않는다.
  /// 같은 계정이라도 Token 이 새로 발급되면 새 세션이다.
  int startSession(String accountId) {
    _accountId = accountId;
    return ++_generation;
  }

  void invalidate() {
    _accountId = null;
    _generation++;
  }

  bool isCurrent(int generation, String accountId) =>
      _generation == generation && _accountId == accountId;
}
