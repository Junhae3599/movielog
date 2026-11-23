// lib/view_models/paged_movies_view_model.dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/safe_notify.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/models/tmdb_movie_page_dto.dart';
import '../data/services/tmdb_movie_service.dart';
import 'load_phase.dart';

/// 한 page 씩 이어 붙이는 영화 목록.
///
/// 영화 목록 화면과 검색 화면이 **같은 클래스를 서로 다른 인스턴스로** 쓴다.
/// 둘의 차이는 조건 하나뿐이다. 검색어가 있으면 Search API, 없으면 Discover
/// API 를 부른다. 그 분기를 [_fetchPage] 한 곳에 모아 두면 "더 보기" 의
/// 나머지 규칙(중복 제거, 실패한 page 재시도, 늦은 응답 무시)을 한 번만 쓴다.
///
/// 5주차의 `fetchUpToLimit`(최대 30개를 한 번에 모으기)을 대신한다. 그쪽은
/// 사용자가 보든 말든 30개를 받았고, 이쪽은 사용자가 요청할 때만 20개를 더
/// 받는다.
class PagedMoviesViewModel extends ChangeNotifier with SafeNotify {
  PagedMoviesViewModel(this._service);

  final TmdbMovieService _service;

  /// TMDB 가 허용하는 page 의 끝. `total_pages` 가 이보다 커도 501 은 요청하지
  /// 않는다. 그때의 "마지막 page" 는 **조회할 수 있는 범위의 끝**이라는 뜻이다.
  static const maxTmdbPage = 500;

  LoadPhase phase = LoadPhase.idle;

  /// 지금까지 받은 영화. 다음 page 를 붙이는 동안에도 지우지 않는다.
  final List<TmdbMovieDto> movies = [];

  /// **다음에 요청할** page. 성공했을 때만 올린다.
  int nextPage = 1;

  int totalPages = 1;

  bool isLoadingMore = false;

  bool get hasMore => nextPage <= totalPages;

  /// 첫 조회 실패 문구. 이때는 보여줄 목록이 없다.
  String? errorMessage;

  /// 다음 page 조회 실패 문구. **기존 목록은 그대로 둔다.**
  String? loadMoreError;

  /// 조건(장르·검색어)이 바뀐 횟수. 늦게 도착한 이전 조건의 응답을 버린다.
  int _requestGeneration = 0;

  ({List<int>? genreIds, String query}) _condition = (
    genreIds: null,
    query: '',
  );

  /// 요청을 보내기 **전에** 로딩으로 바꾼다.
  ///
  /// 장르 선택은 기기 저장(await)을 거친 뒤에야 [loadInitial] 에 닿는다.
  /// 그 사이가 비어 있으면 "요청 중에는 장르를 못 바꾼다" 는 규칙이 뚫린다.
  void markLoading() {
    if (isDisposed) return;
    phase = LoadPhase.loading;
    notifyIfAlive();
  }

  /// 조건을 새로 정하고 첫 page 부터 다시 불러온다.
  ///
  /// 장르 변경·검색어 제출·새로고침이 모두 여기로 들어온다. 목록·page·추가
  /// 로딩 상태·오류를 **전부** 초기화하는 것이 중요하다. 하나라도 남기면
  /// 이전 조건의 하단 spinner 나 오류 문구가 새 목록에 붙어 있는다.
  Future<void> loadInitial({List<int>? genreIds, String query = ''}) async {
    if (isDisposed) return;

    _condition = (genreIds: genreIds, query: query.trim());
    final generation = ++_requestGeneration;

    phase = LoadPhase.loading;
    errorMessage = null;
    loadMoreError = null;
    isLoadingMore = false;
    movies.clear();
    nextPage = 1;
    totalPages = 1;
    notifyIfAlive();

    try {
      final page = await _fetchPage(1, _condition);
      if (_isStale(generation)) return;
      _applyFirstPage(page);
    } catch (error) {
      if (_isStale(generation)) return;
      phase = LoadPhase.error;
      errorMessage = _messageFor(error);
    } finally {
      if (!_isStale(generation)) notifyIfAlive();
    }
  }

  /// 다음 page 를 뒤에 붙인다.
  ///
  /// 실패해도 [nextPage] 를 올리지 않는다. 요청 전에 올려 두면 실패한 번호가
  /// 그대로 넘어가 **한 page 가 빠진 채** 다음 page 가 붙는다.
  Future<void> loadNextPage() async {
    if (isDisposed || isLoadingMore || !hasMore || phase != LoadPhase.ready) {
      return;
    }

    final generation = _requestGeneration;
    final pageToLoad = nextPage;

    isLoadingMore = true;
    loadMoreError = null;
    notifyIfAlive();

    try {
      final page = await _fetchPage(pageToLoad, _condition);
      if (_isStale(generation)) return;
      _appendPage(page);
    } catch (_) {
      if (_isStale(generation)) return;
      loadMoreError = '다음 페이지를 불러오지 못했어요. 같은 페이지를 다시 시도합니다.';
    } finally {
      if (!_isStale(generation)) {
        isLoadingMore = false;
        notifyIfAlive();
      }
    }
  }

  /// 실패 문구. 네트워크 실패와 **TMDB Token 문제**를 구분한다.
  ///
  /// 둘을 같은 문구로 묶으면 `.env` 에 Token 을 넣지 않은 사람이 "서버가
  /// 느린가" 하고 계속 재시도한다. (3주차 트러블슈팅 No.3)
  String _messageFor(Object error) {
    if (error is DioException && error.response?.statusCode == 401) {
      return 'TMDB 인증에 실패했어요. Token 설정을 확인해 주세요.';
    }
    return _condition.query.isEmpty
        ? '영화 목록을 불러오지 못했어요.'
        : '검색 결과를 불러오지 못했어요.';
  }

  /// 조건이 바뀌었거나 화면이 사라졌으면 이 응답은 버린다.
  bool _isStale(int generation) =>
      isDisposed || generation != _requestGeneration;

  Future<TmdbMoviePageDto> _fetchPage(
    int page,
    ({List<int>? genreIds, String query}) condition,
  ) async {
    final result = condition.query.isNotEmpty
        ? await _service.searchMovies(page: page, query: condition.query)
        : await _service.discoverMovies(
            page: page,
            genreIds: condition.genreIds,
          );

    // 요청한 page 와 다른 page 가 오면 이어 붙이는 순간 목록이 어긋난다.
    if (result.page != page || result.totalPages < 0) {
      throw const FormatException('TMDB page 정보가 요청과 맞지 않습니다.');
    }
    return result;
  }

  void _applyFirstPage(TmdbMoviePageDto page) {
    movies
      ..clear()
      ..addAll(_dedupe(page.results));
    totalPages = _cap(page.totalPages);
    nextPage = page.page + 1;
    phase = movies.isEmpty ? LoadPhase.empty : LoadPhase.ready;
  }

  void _appendPage(TmdbMoviePageDto page) {
    movies.addAll(_dedupe(page.results));
    totalPages = _cap(page.totalPages);
    nextPage = page.page + 1;
  }

  int _cap(int totalPages) =>
      totalPages > maxTmdbPage ? maxTmdbPage : totalPages;

  /// TMDB 는 page 가 바뀌어도 같은 영화를 다시 내려줄 수 있다.
  /// 이미 가진 id 를 Set 으로 모아 두고 붙이기 전에 걸러낸다.
  List<TmdbMovieDto> _dedupe(List<TmdbMovieDto> incoming) {
    final seen = movies.map((movie) => movie.id).toSet();
    return incoming
        .where((movie) => seen.add(movie.id))
        .toList(growable: false);
  }
}
