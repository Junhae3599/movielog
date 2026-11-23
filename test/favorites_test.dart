// 즐겨찾기 ViewModel 테스트 (상세 버튼 + 내 즐겨찾기 목록)
//
// 두 ViewModel 모두 "서버가 확인해 준 것만 화면에 반영한다" 는 한 규칙을
// 지킨다. 여기서는 그 규칙이 실패·세션 전환에서도 유지되는지 본다.

import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/core/session/session_guard.dart';
import 'package:movielog/core/utils/map_bounded.dart';
import 'package:movielog/view_models/favorite_detail_view_model.dart';
import 'package:movielog/view_models/favorites_view_model.dart';
import 'package:movielog/view_models/load_phase.dart';

import 'fakes/fake_favorite_api_service.dart';
import 'fakes/fake_tmdb_movie_service.dart';

void main() {
  const account = 'movie@example.com';

  /// 이미 로그인을 마친 세션.
  SessionGuard signedInGuard() => SessionGuard()..startSession(account);

  FavoriteDetailViewModel buildDetail(
    FakeFavoriteApiService api, {
    SessionGuard? guard,
    int movieId = 550,
  }) =>
      FavoriteDetailViewModel(
        movieId: movieId,
        favoriteApi: api,
        sessionGuard: guard ?? signedInGuard(),
        accountId: account,
      );

  group('상세 즐겨찾기 버튼', () {
    test('첫 조회로 서버의 여부를 받아 온다', () async {
      final api = FakeFavoriteApiService(favorites: {550});
      final viewModel = buildDetail(api);

      await viewModel.load();

      expect(viewModel.isFavorite, isTrue);
      expect(viewModel.hasLoadedStatus, isTrue);
      expect(viewModel.errorMessage, isNull);
    });

    test('여부를 모르면 토글하지 않는다', () async {
      final api = FakeFavoriteApiService()..checkError = StateError('down');
      final viewModel = buildDetail(api);

      await viewModel.load();
      expect(viewModel.hasLoadedStatus, isFalse);
      expect(viewModel.errorMessage, isNotNull);

      await viewModel.toggle();

      // 등록인지 해제인지 정할 수 없으므로 요청을 보내지 않는다.
      expect(api.addCount, isZero);
      expect(api.deleteCount, isZero);
    });

    test('등록은 서버 성공 뒤에 화면이 바뀐다', () async {
      final api = FakeFavoriteApiService();
      final viewModel = buildDetail(api);
      await viewModel.load();

      final pending = viewModel.toggle();
      // 요청 중에는 아직 바뀌지 않는다. (낙관적 갱신을 하지 않는다)
      expect(viewModel.isSaving, isTrue);

      await pending;

      expect(viewModel.isFavorite, isTrue);
      expect(api.favorites, contains(550));
    });

    test('실패하면 누르기 전 상태로 되돌린다', () async {
      final api = FakeFavoriteApiService()
        ..addError = favoriteError('COMMON500', status: 500);
      final viewModel = buildDetail(api);
      await viewModel.load();

      await viewModel.toggle();

      expect(viewModel.isFavorite, isFalse);
      expect(viewModel.errorMessage, equals('즐겨찾기 등록에 실패했어요.'));
    });

    test('409 면 POST 를 다시 보내지 않고 서버 여부로 맞춘다', () async {
      final api = FakeFavoriteApiService()
        ..addError = favoriteError('FAVORITE409_1');
      final viewModel = buildDetail(api);
      await viewModel.load();

      // 서버에는 이미 있다. (이전 요청이 timeout 으로 응답만 못 받은 상황)
      api.favorites.add(550);
      await viewModel.toggle();

      expect(api.addCount, equals(1));
      expect(viewModel.isFavorite, isTrue);
      expect(viewModel.errorMessage, isNull);
    });

    test('404 면 해제 요청을 반복하지 않고 서버 여부로 맞춘다', () async {
      final api = FakeFavoriteApiService(favorites: {550})
        ..deleteError = favoriteError('FAVORITE404_1', status: 404);
      final viewModel = buildDetail(api);
      await viewModel.load();
      expect(viewModel.isFavorite, isTrue);

      // 서버에서는 이미 지워졌다.
      api.favorites.remove(550);
      await viewModel.toggle();

      expect(api.deleteCount, equals(1));
      expect(viewModel.isFavorite, isFalse);
    });

    test('세션이 바뀌면 늦게 온 응답을 반영하지 않는다', () async {
      final api = FakeFavoriteApiService(favorites: {550})
        ..delay = const Duration(milliseconds: 30);
      final guard = signedInGuard();
      final viewModel = buildDetail(api, guard: guard);

      final pending = viewModel.load();
      // 응답이 오기 전에 로그아웃했다.
      guard.invalidate();
      await pending;

      expect(viewModel.isFavorite, isFalse);
      expect(viewModel.hasLoadedStatus, isFalse);
    });

    test('저장 중에는 같은 요청을 다시 보내지 않는다', () async {
      final api = FakeFavoriteApiService()
        ..delay = const Duration(milliseconds: 30);
      final viewModel = buildDetail(api);
      await viewModel.load();

      final first = viewModel.toggle();
      await viewModel.toggle();
      await first;

      expect(api.addCount, equals(1));
    });
  });

  group('내 즐겨찾기 목록', () {
    FavoritesViewModel buildList(
      FakeFavoriteApiService api,
      FakeTmdbMovieService tmdb, {
      SessionGuard? guard,
    }) =>
        FavoritesViewModel(
          favoriteApi: api,
          tmdbApi: tmdb,
          sessionGuard: guard ?? signedInGuard(),
          accountId: account,
        );

    test('movieId 로 TMDB 정보를 붙여 카드를 만든다', () async {
      final api = FakeFavoriteApiService(favorites: {11, 22});
      final tmdb = FakeTmdbMovieService();
      final viewModel = buildList(api, tmdb);

      await viewModel.refresh();

      expect(viewModel.phase, equals(LoadPhase.ready));
      expect(viewModel.items, hasLength(2));
      expect(viewModel.items.every((item) => item.hasMovie), isTrue);
      expect(tmdb.movieDetailCalls.toSet(), equals({11, 22}));
    });

    test('즐겨찾기가 없으면 empty 이고 오류가 아니다', () async {
      final viewModel = buildList(
        FakeFavoriteApiService(),
        FakeTmdbMovieService(),
      );

      await viewModel.refresh();

      expect(viewModel.phase, equals(LoadPhase.empty));
      expect(viewModel.errorMessage, isNull);
    });

    test('목록 조회가 실패하면 error 다', () async {
      final api = FakeFavoriteApiService()..listError = StateError('down');
      final viewModel = buildList(api, FakeTmdbMovieService());

      await viewModel.refresh();

      expect(viewModel.phase, equals(LoadPhase.error));
      expect(viewModel.errorMessage, isNotNull);
    });

    test('영화 한 건의 정보만 실패하면 그 카드만 비워 둔다', () async {
      final api = FakeFavoriteApiService(favorites: {11, 22});
      // 22 는 TMDB 에 없다.
      final tmdb = FakeTmdbMovieService(missingMovieIds: {22});
      final viewModel = buildList(api, tmdb);

      await viewModel.refresh();

      // 목록 전체가 실패로 바뀌지 않는다.
      expect(viewModel.phase, equals(LoadPhase.ready));
      expect(viewModel.items, hasLength(2));

      final broken = viewModel.items.firstWhere(
        (item) => item.favorite.movieId == 22,
      );
      expect(broken.hasMovie, isFalse);
      expect(broken.errorMessage, isNotNull);
    });

    test('세션이 바뀌면 이전 계정의 목록을 반영하지 않는다', () async {
      final api = FakeFavoriteApiService(favorites: {11})
        ..delay = const Duration(milliseconds: 30);
      final guard = signedInGuard();
      final viewModel = buildList(api, FakeTmdbMovieService(), guard: guard);

      final pending = viewModel.refresh();
      guard.invalidate();
      await pending;

      expect(viewModel.items, isEmpty);
    });
  });

  group('mapBounded', () {
    test('입력 순서를 그대로 지킨다', () async {
      final result = await mapBounded([3, 1, 2], 2, (value) async {
        await Future<void>.delayed(Duration(milliseconds: value * 10));
        return value * 10;
      });

      expect(result, equals([30, 10, 20]));
    });

    test('동시에 정해진 개수만 실행한다', () async {
      var running = 0;
      var peak = 0;

      await mapBounded(List.generate(10, (index) => index), 3, (value) async {
        running++;
        peak = running > peak ? running : peak;
        await Future<void>.delayed(const Duration(milliseconds: 5));
        running--;
        return value;
      });

      expect(peak, lessThanOrEqualTo(3));
    });

    test('빈 입력은 요청을 보내지 않는다', () async {
      var calls = 0;
      final result = await mapBounded(<int>[], 3, (value) async {
        calls++;
        return value;
      });

      expect(result, isEmpty);
      expect(calls, isZero);
    });
  });
}
