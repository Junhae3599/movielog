// lib/view_models/favorite_detail_view_model.dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/network/api_error.dart';
import '../core/session/session_guard.dart';
import '../core/utils/safe_notify.dart';
import '../data/services/favorite_api_service.dart';

/// 영화 상세 화면의 즐겨찾기 버튼 상태.
///
/// 상태를 넷으로 나눈다. [isLoading](첫 여부 조회), [isSaving](등록·해제 중),
/// [isFavorite](서버가 확인해 준 값), [errorMessage].
///
/// **낙관적 갱신(optimistic update)을 하지 않는다.** 누르자마자 아이콘을
/// 바꾸면 빨라 보이지만, 요청이 실패했을 때 되돌리는 사이 사용자는 이미
/// "등록됐다" 고 믿는다. 서버 성공을 확인한 뒤에만 바꾼다.
class FavoriteDetailViewModel extends ChangeNotifier with SafeNotify {
  FavoriteDetailViewModel({
    required this.movieId,
    required this.favoriteApi,
    required this.sessionGuard,
    required this.accountId,
  });

  /// TMDB 영화 id. 즐겨찾기 경로에는 favoriteId 가 아니라 이 값을 쓴다.
  final int movieId;

  final FavoriteApiService favoriteApi;
  final SessionGuard sessionGuard;

  /// 이 ViewModel 이 만들어질 때의 계정(email). 응답을 반영하기 전에
  /// 지금 로그인한 계정과 같은지 확인한다.
  final String accountId;

  /// 서버가 확인해 준 즐겨찾기 여부.
  bool isFavorite = false;

  /// 첫 여부 조회에 성공했는지. 이 값이 false 면 버튼을 누를 수 없다.
  /// 모르는 상태에서 토글하면 등록인지 해제인지 정할 수 없기 때문이다.
  bool hasLoadedStatus = false;

  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;

  /// 요청을 시작할 때의 세션 번호를 들고, 응답을 반영하기 전에 다시 비교한다.
  bool _isCurrent(int generation) =>
      !isDisposed && sessionGuard.isCurrent(generation, accountId);

  /// 화면이 열릴 때 한 번. 서버의 현재 여부를 받아 온다.
  Future<void> load() async {
    if (isLoading || isSaving) return;

    final generation = sessionGuard.generation;
    if (!_isCurrent(generation)) return;

    isLoading = true;
    errorMessage = null;
    notifyIfAlive();

    try {
      final result = await favoriteApi.checkFavorite(movieId: movieId);
      if (!_isCurrent(generation)) return;

      isFavorite = result.isFavorite;
      hasLoadedStatus = true;
    } catch (_) {
      if (!_isCurrent(generation)) return;
      errorMessage = '즐겨찾기 여부를 확인하지 못했어요.';
    } finally {
      if (_isCurrent(generation)) {
        isLoading = false;
        notifyIfAlive();
      }
    }
  }

  /// 북마크를 누른 경우. 등록되어 있으면 해제하고, 아니면 등록한다.
  ///
  /// 실패하면 [isFavorite] 를 누르기 전 값으로 되돌린다. 화면이 서버보다
  /// 앞서가지 않게 하는 것이 이 메서드의 전부다.
  Future<void> toggle() async {
    if (isSaving || isLoading || !hasLoadedStatus) return;

    final generation = sessionGuard.generation;
    if (!_isCurrent(generation)) return;

    final before = isFavorite;
    isSaving = true;
    errorMessage = null;
    notifyIfAlive();

    try {
      if (before) {
        await favoriteApi.deleteFavorite(movieId: movieId);
        if (!_isCurrent(generation)) return;
        isFavorite = false;
      } else {
        await favoriteApi.addFavorite(movieId: movieId);
        if (!_isCurrent(generation)) return;
        isFavorite = true;
      }
    } on DioException catch (error) {
      if (!_isCurrent(generation)) return;

      // 이미 등록(409)·이미 해제(404)는 "요청이 틀렸다" 가 아니라 **화면이
      // 서버와 어긋났다**는 신호다. 같은 요청을 다시 보내지 않고 현재 여부를
      // 물어 화면을 서버 쪽으로 맞춘다.
      final code = apiErrorCode(error);
      if (code == 'FAVORITE409_1' || code == 'FAVORITE404_1') {
        await _syncWithServer(generation, before);
      } else {
        isFavorite = before;
        errorMessage = before ? '즐겨찾기 해제에 실패했어요.' : '즐겨찾기 등록에 실패했어요.';
      }
    } catch (_) {
      if (!_isCurrent(generation)) return;
      isFavorite = before;
      errorMessage = before ? '즐겨찾기 해제에 실패했어요.' : '즐겨찾기 등록에 실패했어요.';
    } finally {
      if (_isCurrent(generation)) {
        isSaving = false;
        notifyIfAlive();
      }
    }
  }

  Future<void> _syncWithServer(int generation, bool before) async {
    try {
      final synced = await favoriteApi.checkFavorite(movieId: movieId);
      if (!_isCurrent(generation)) return;

      isFavorite = synced.isFavorite;
      errorMessage = null;
    } catch (_) {
      if (!_isCurrent(generation)) return;

      isFavorite = before;
      errorMessage = '서버 상태를 다시 확인하지 못했어요.';
    }
  }
}
