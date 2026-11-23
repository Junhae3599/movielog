// lib/view_models/movie_list_view_model.dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../data/models/tmdb_genre_dto.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/preferences/genre_preference.dart';
import '../data/services/tmdb_movie_service.dart';
import 'load_phase.dart';
import 'paged_movies_view_model.dart';

/// 영화 목록 화면의 네 가지 상태.
enum MovieListLoadStatus { idle, loading, success, empty, error }

/// 영화 목록 화면 전용 ViewModel.
///
/// 9주차에 역할이 둘로 갈렸다. **영화를 몇 개 어떻게 가져오는가**는
/// [PagedMoviesViewModel] 이 맡고, 이 클래스는 **장르**(목록·선택·기기 저장)와
/// 화면 상태 변환만 맡는다.
///
/// 5주차의 `fetchUpToLimit`(Discover 를 여러 번 불러 최대 30개 수집)은 지웠다.
/// 사용자가 보지도 않을 30개를 미리 받는 대신, "더 보기" 를 누를 때 한 page 씩
/// 받는다. 그래서 중복 제거·page 관리는 모두 [paged] 로 옮겼다.
class MovieListViewModel extends ChangeNotifier {
  MovieListViewModel(
    this._service, {
    GenrePreference? genrePreference,
    PagedMoviesViewModel? paged,
  })  : _genrePreference = genrePreference ?? GenrePreference(),
        paged = paged ?? PagedMoviesViewModel(_service) {
    // page 상태가 바뀌면 이 화면도 다시 그려야 한다.
    this.paged.addListener(_onPagedChanged);
  }

  final TmdbMovieService _service;

  /// 마지막으로 고른 장르를 기기에 남겨 다시 실행해도 복원되게 한다.
  final GenrePreference _genrePreference;

  /// 영화 page 조회를 맡는다. 검색 화면도 같은 클래스를 다른 인스턴스로 쓴다.
  final PagedMoviesViewModel paged;

  /// Genre API 로 받아 온 장르. Chip 과 BottomSheet 가 함께 쓴다.
  List<TmdbGenreDto> genres = const [];

  /// 선택된 장르 ID. 비어 있으면 "전체"(`with_genres` 를 보내지 않음).
  List<int> selectedGenreIds = const [];

  /// 장르 목록 조회에 실패한 경우의 문구. 영화 목록 실패와 구분한다.
  String? _genreError;

  bool _disposed = false;

  /// 지금 보여주는 영화. 실제 목록은 [paged] 가 들고 있다.
  List<TmdbMovieDto> get movies => paged.movies;

  /// 화면이 그릴 상태. 영화 쪽 상태를 그대로 옮기고, 영화도 장르도 못 받은
  /// 경우만 error 로 본다.
  MovieListLoadStatus get status => switch (paged.phase) {
        LoadPhase.idle => MovieListLoadStatus.idle,
        LoadPhase.loading => MovieListLoadStatus.loading,
        LoadPhase.ready => MovieListLoadStatus.success,
        LoadPhase.empty => MovieListLoadStatus.empty,
        LoadPhase.error => MovieListLoadStatus.error,
      };

  String? get message => paged.errorMessage ?? _genreError;

  /// 요청 중에는 장르를 바꾸지 못하게 한다.
  bool get isBusy => paged.phase == LoadPhase.loading;

  /// 화면에 처음 들어왔을 때. 저장된 장르를 복원하고 장르·영화를 불러온다.
  Future<void> loadInitial() async {
    if (selectedGenreIds.isEmpty) {
      selectedGenreIds = await _genrePreference.read();
    }
    await _load(loadGenres: true);
  }

  /// 장르 Chip / BottomSheet 선택.
  ///
  /// 빈 목록은 "전체" 를 뜻하고, 그때는 `with_genres` 를 보내지 않는다.
  Future<void> selectGenres(List<int> genreIds) async {
    if (isBusy) return;

    selectedGenreIds = List.unmodifiable(genreIds);

    // 저장을 기다리는 사이에 다른 장르가 선택되지 않도록 먼저 요청 중으로
    // 바꾼다. (`_load` 에만 맡기면 await 하는 동안 isBusy 가 false 다)
    paged.markLoading();
    notifyListeners();

    await _genrePreference.save(selectedGenreIds);
    await _load();
  }

  /// 실패한 요청을 현재 장르 조건으로 처음부터 다시 실행한다.
  Future<void> retry() => _load();

  /// 당겨서 새로고침. 현재 장르로 page 1 부터 다시 부른다.
  Future<void> refresh() async {
    if (isBusy) return;
    await _load();
  }

  /// 다음 page 를 이어 붙인다. 화면의 "더 보기" 가 부른다.
  Future<void> loadNextPage() => paged.loadNextPage();

  Future<void> _load({bool loadGenres = false}) async {
    // 장르 이름은 Chip 에만 쓰이므로, 못 받아도 영화 목록은 그대로 보여준다.
    if (loadGenres || genres.isEmpty) {
      try {
        genres = await _service.fetchGenres();
        _genreError = null;
      } on DioException {
        _genreError = '장르 목록을 불러오지 못했어요.';
      }
      if (_disposed) return;
    }

    await paged.loadInitial(
      genreIds: selectedGenreIds.isEmpty ? null : selectedGenreIds,
    );
  }

  void _onPagedChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    paged.removeListener(_onPagedChanged);
    paged.dispose();
    super.dispose();
  }
}
