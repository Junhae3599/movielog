// lib/view_models/favorites_view_model.dart
import 'package:flutter/foundation.dart';

import '../core/session/session_guard.dart';
import '../core/utils/map_bounded.dart';
import '../core/utils/safe_notify.dart';
import '../data/models/favorite_list_item.dart';
import '../data/services/favorite_api_service.dart';
import '../data/services/tmdb_movie_service.dart';
import 'load_phase.dart';

/// 내 즐겨찾기 화면의 상태.
///
/// 한 화면이 **서버 두 곳**을 쓴다. 즐겨찾기 목록은 MovieLog 가 주고, 제목과
/// 포스터는 TMDB 가 준다. 그래서 실패도 두 종류다.
///
/// - 목록 조회 자체가 실패 → 보여줄 게 없다. [LoadPhase.error]
/// - 영화 한 건의 정보만 실패 → 그 카드만 placeholder. 목록은 그대로 둔다.
///
/// 둘을 같은 실패로 묶으면 영화 하나가 TMDB 에서 지워졌다는 이유로 즐겨찾기
/// 전체가 빈 화면이 된다.
class FavoritesViewModel extends ChangeNotifier with SafeNotify {
  FavoritesViewModel({
    required this.favoriteApi,
    required this.tmdbApi,
    required this.sessionGuard,
    required this.accountId,
    this.enrichmentConcurrency = 5,
  });

  final FavoriteApiService favoriteApi;
  final TmdbMovieService tmdbApi;
  final SessionGuard sessionGuard;
  final String accountId;

  /// TMDB 보충 조회를 동시에 몇 개까지 보낼지.
  final int enrichmentConcurrency;

  LoadPhase phase = LoadPhase.idle;
  List<FavoriteListItem> items = const [];
  String? errorMessage;

  /// 새로고침 번호. 상세에서 돌아올 때마다 다시 부르므로, 늦게 끝난 이전
  /// 새로고침이 최신 목록을 덮어쓰지 않게 한다.
  int _refreshGeneration = 0;

  Future<void> refresh() async {
    final sessionGeneration = sessionGuard.generation;
    if (isDisposed ||
        !sessionGuard.isCurrent(sessionGeneration, accountId)) {
      return;
    }

    final refreshGeneration = ++_refreshGeneration;
    phase = LoadPhase.loading;
    errorMessage = null;
    notifyIfAlive();

    try {
      final favorites = await favoriteApi.fetchMyFavorites();
      if (_isStale(sessionGeneration, refreshGeneration)) return;

      // 50건이면 요청 50개가 한 번에 나간다. 다섯 개씩 끊어 보낸다.
      final enriched = await mapBounded(
        favorites,
        enrichmentConcurrency,
        (favorite) async {
          try {
            final movie = await tmdbApi.fetchMovieDetail(favorite.movieId);
            return FavoriteListItem(favorite: favorite, movie: movie);
          } catch (_) {
            // 한 건의 실패가 목록 전체를 실패로 만들지 않는다.
            return FavoriteListItem(
              favorite: favorite,
              errorMessage: '영화 정보를 불러오지 못했어요.',
            );
          }
        },
      );
      if (_isStale(sessionGeneration, refreshGeneration)) return;

      items = enriched;
      phase = items.isEmpty ? LoadPhase.empty : LoadPhase.ready;
    } catch (_) {
      if (_isStale(sessionGeneration, refreshGeneration)) return;

      phase = LoadPhase.error;
      errorMessage = '내 즐겨찾기 목록을 불러오지 못했어요.';
    } finally {
      if (!_isStale(sessionGeneration, refreshGeneration)) notifyIfAlive();
    }
  }

  bool _isStale(int sessionGeneration, int refreshGeneration) =>
      isDisposed ||
      refreshGeneration != _refreshGeneration ||
      !sessionGuard.isCurrent(sessionGeneration, accountId);
}
