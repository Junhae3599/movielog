// lib/view_models/load_phase.dart

/// 9주차 화면들이 공유하는 로딩 상태.
///
/// 6주차 `CheckStatus`, 8주차 `AuthStatus` 처럼 상태를 문자열이나 bool 조합이
/// 아니라 enum 하나로 구분한다. bool 두 개(`isLoading`, `isError`)로 두면
/// "로딩이면서 오류" 같은 불가능한 조합이 코드상 가능해진다.
enum LoadPhase {
  /// 아직 요청하지 않았다. (검색 화면의 첫 진입)
  idle,

  /// 첫 로딩 중. 장르·검색어가 바뀐 새 조건의 첫 page 도 여기에 들어간다.
  loading,

  /// 보여줄 목록이 있다.
  ready,

  /// 요청은 성공했지만 결과가 없다. 실패가 아니다.
  empty,

  /// 첫 조회에 실패했다. 보여줄 목록이 없다.
  error,
}

// 다음 page 를 불러오는 중에는 ready 목록을 지우지 않는다.
// 그 상태는 ViewModel 의 isLoadingMore 로 따로 구분한다.
