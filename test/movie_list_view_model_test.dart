// MovieListViewModel 테스트
//
// 9주차에 "최대 30개 수집" 이 **더 보기(페이지네이션)** 로 바뀌었다.
// 영화 page 조회는 PagedMoviesViewModel 이 맡고, 이 ViewModel 은 장르와
// 화면 상태만 맡는다. 여기서는 둘을 합친 화면 동작을 확인한다.

import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/data/preferences/genre_preference.dart';
import 'package:movielog/view_models/movie_list_view_model.dart';

import 'fakes/fake_tmdb_movie_service.dart';
import 'test_helpers.dart';

void main() {
  setUp(useInMemoryPreferences);

  MovieListViewModel build(FakeTmdbMovieService service) =>
      MovieListViewModel(service, genrePreference: GenrePreference());

  group('첫 page 와 더 보기', () {
    test('처음에는 첫 page 만 불러온다', () async {
      final service = FakeTmdbMovieService();
      final viewModel = build(service);

      await viewModel.loadInitial();

      // 5주차처럼 30개를 모으려고 page 2 를 미리 부르지 않는다.
      expect(service.discoverCalls.pages, equals([1]));
      expect(viewModel.movies, hasLength(service.pageSize));
      expect(viewModel.status, equals(MovieListLoadStatus.success));
      expect(viewModel.paged.hasMore, isTrue);
    });

    test('더 보기를 누르면 다음 page 를 뒤에 붙인다', () async {
      final service = FakeTmdbMovieService();
      final viewModel = build(service);

      await viewModel.loadInitial();
      await viewModel.loadNextPage();

      expect(service.discoverCalls.pages, equals([1, 2]));
      expect(viewModel.movies, hasLength(service.pageSize * 2));
    });

    test('page 사이에 중복이 있어도 TMDB id 기준으로 하나만 남긴다', () async {
      // page 마다 id 가 10개씩만 전진해 이전 page 와 절반이 겹친다.
      final service = FakeTmdbMovieService(duplicateAcrossPages: true);
      final viewModel = build(service);

      await viewModel.loadInitial();
      await viewModel.loadNextPage();

      final ids = viewModel.movies.ids;
      expect(ids.toSet(), hasLength(ids.length), reason: '중복된 id 가 남아 있다');
      expect(ids, hasLength(service.pageSize + service.pageSize ~/ 2));
    });

    test('다음 page 가 실패해도 목록을 지우지 않고 같은 page 를 다시 요청한다', () async {
      final service = FakeTmdbMovieService();
      final viewModel = build(service);

      await viewModel.loadInitial();
      final loaded = viewModel.movies.ids;

      service.mode = FakeTmdbMode.failure;
      await viewModel.loadNextPage();

      // 목록은 그대로고 오류는 하단에만 남는다.
      expect(viewModel.movies.ids, equals(loaded));
      expect(viewModel.status, equals(MovieListLoadStatus.success));
      expect(viewModel.paged.loadMoreError, isNotNull);

      service.mode = FakeTmdbMode.success;
      await viewModel.loadNextPage();

      // 실패한 page 번호를 건너뛰지 않는다.
      expect(service.discoverCalls.pages, equals([1, 2, 2]));
      expect(viewModel.paged.loadMoreError, isNull);
    });

    test('마지막 page 까지 받으면 더 받을 것이 없다', () async {
      final service = FakeTmdbMovieService(totalPages: 2);
      final viewModel = build(service);

      await viewModel.loadInitial();
      await viewModel.loadNextPage();

      expect(viewModel.paged.hasMore, isFalse);

      // 끝난 뒤에는 더 보기를 눌러도 요청하지 않는다.
      await viewModel.loadNextPage();
      expect(service.discoverCalls.pages, equals([1, 2]));
    });

    test('장르를 바꾸면 이전 page 와 목록을 버리고 1 부터 다시 받는다', () async {
      final service = FakeTmdbMovieService();
      final viewModel = build(service);

      await viewModel.loadInitial();
      await viewModel.loadNextPage();
      expect(viewModel.paged.nextPage, equals(3));

      await viewModel.selectGenres(const [878]);

      expect(viewModel.paged.nextPage, equals(2), reason: 'page 가 초기화되지 않았다');
      expect(service.discoverCalls.last.page, equals(1));
      expect(service.discoverCalls.last.genreIds, equals([878]));
    });
  });

  group('장르 필터', () {
    test('장르를 고르면 with_genres 로 page 1 부터 다시 요청한다', () async {
      final service = FakeTmdbMovieService();
      final viewModel = build(service);

      await viewModel.loadInitial();
      service.discoverCalls.clear();

      await viewModel.selectGenres(const [878]);

      // 이어붙이지 않고 page 1 부터 다시 모은다.
      expect(service.discoverCalls.first.page, equals(1));
      expect(service.discoverCalls.genreIds, everyElement(equals([878])));
      expect(viewModel.selectedGenreIds, equals([878]));
    });

    test('"전체" 를 고르면 with_genres 를 보내지 않는다', () async {
      final service = FakeTmdbMovieService();
      final viewModel = build(service);

      await viewModel.selectGenres(const [878]);
      service.discoverCalls.clear();

      await viewModel.selectGenres(const []);

      expect(service.discoverCalls.genreIds, everyElement(isNull));
      expect(viewModel.selectedGenreIds, isEmpty);
    });

    test('여러 장르를 고르면 그대로 Service 에 넘긴다', () async {
      final service = FakeTmdbMovieService();
      final viewModel = build(service);

      await viewModel.selectGenres(const [878, 16]);

      expect(service.discoverCalls.first.genreIds, equals([878, 16]));
    });

    test('요청 중에는 장르를 바꾸지 못한다', () async {
      final service = FakeTmdbMovieService(
        delay: const Duration(milliseconds: 50),
      );
      final viewModel = build(service);

      // await 하지 않고 첫 요청을 띄워 둔 상태에서
      final pending = viewModel.selectGenres(const [878]);
      expect(viewModel.isBusy, isTrue);

      // 두 번째 선택은 무시된다.
      await viewModel.selectGenres(const [16]);
      await pending;

      expect(viewModel.selectedGenreIds, equals([878]));
    });

    test('고른 장르는 기기에 저장되고 다시 열면 복원된다', () async {
      final preference = GenrePreference();
      final first = MovieListViewModel(
        FakeTmdbMovieService(),
        genrePreference: preference,
      );

      await first.selectGenres(const [878, 16]);
      expect(await preference.read(), equals([878, 16]));

      // 앱을 다시 띄웠다고 보고 복원되는지 확인한다.
      final second = MovieListViewModel(
        FakeTmdbMovieService(),
        genrePreference: preference,
      );
      await second.loadInitial();

      expect(second.selectedGenreIds, equals([878, 16]));
    });
  });

  group('상태', () {
    test('결과가 없으면 empty', () async {
      final viewModel = build(FakeTmdbMovieService(mode: FakeTmdbMode.empty));

      await viewModel.loadInitial();

      expect(viewModel.status, equals(MovieListLoadStatus.empty));
      expect(viewModel.movies, isEmpty);
    });

    test('첫 요청이 실패하면 error 와 안내 문구를 남긴다', () async {
      final viewModel = build(FakeTmdbMovieService(mode: FakeTmdbMode.failure));

      await viewModel.loadInitial();

      expect(viewModel.status, equals(MovieListLoadStatus.error));
      expect(viewModel.message, isNotNull);
      // 내부 예외 내용은 노출하지 않는다.
      expect(viewModel.message, isNot(contains('fake network failure')));
    });

    test('401 은 Token 문제임을 알려준다', () async {
      final viewModel = build(
        FakeTmdbMovieService(mode: FakeTmdbMode.unauthorized),
      );

      await viewModel.loadInitial();

      expect(viewModel.status, equals(MovieListLoadStatus.error));
      expect(viewModel.message, contains('Token'));
    });

    test('새로고침은 현재 장르로 page 1 부터 다시 받는다', () async {
      final service = FakeTmdbMovieService();
      final viewModel = build(service);

      await viewModel.loadInitial();
      await viewModel.loadNextPage();

      await viewModel.refresh();

      expect(service.discoverCalls.pages, equals([1, 2, 1]));
      expect(viewModel.paged.nextPage, equals(2));
      expect(viewModel.status, equals(MovieListLoadStatus.success));
    });

    test('장르 목록을 못 받아도 영화 목록은 보여준다', () async {
      final service = FakeTmdbMovieService(failGenresOnly: true);
      final viewModel = build(service);

      await viewModel.loadInitial();

      expect(viewModel.genres, isEmpty);
      expect(viewModel.status, equals(MovieListLoadStatus.success));
      expect(viewModel.movies, isNotEmpty);
    });
  });
}
