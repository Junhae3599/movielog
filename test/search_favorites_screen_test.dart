// 9주차에 추가된 두 화면(영화 검색 / 내 즐겨찾기) 화면 테스트
//
// Router 를 그대로 띄워 실제 경로로 이동한다. 화면만 따로 올리면 Route 가
// 넣어 주는 Provider(ValueKey 로 세션을 묶은 ViewModel)를 건너뛰게 된다.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:movielog/router/app_router.dart';
import 'package:movielog/theme/app_theme.dart';
import 'package:movielog/view_models/auth_view_model.dart';
import 'package:movielog/widgets/movie_card.dart';
import 'package:movielog/widgets/movie_log_button.dart';

import 'fakes/fake_favorite_api_service.dart';
import 'fakes/fake_tmdb_movie_service.dart';
import 'test_helpers.dart';

void main() {
  setUp(useInMemoryPreferences);

  late AuthViewModel auth;
  late GoRouter router;

  Future<void> pumpAt(
    WidgetTester tester,
    String location, {
    FakeTmdbMovieService? tmdb,
    FakeFavoriteApiService? favorites,
  }) async {
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    auth = await signedInAuthViewModel();
    router = createRouter(auth);
    addTearDown(router.dispose);

    router.go(location);
    await tester.pumpWidget(
      withServices(
        tmdb ?? FakeTmdbMovieService(),
        favoriteApiService: favorites,
        authViewModel: auth,
        memberId: testMemberId,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('영화 검색', () {
    testWidgets('목록의 검색 아이콘으로 검색 화면에 들어간다', (tester) async {
      await pumpAt(tester, '/movies');

      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();

      expect(find.text('영화 검색'), findsOneWidget);
      // 처음에는 결과가 없는 것이 아니라 아직 검색하지 않은 상태다.
      expect(find.text('검색어를 입력하면 결과를 보여드릴게요.'), findsOneWidget);
    });

    testWidgets('빈 검색어는 서버로 보내지 않는다', (tester) async {
      final tmdb = FakeTmdbMovieService();
      await pumpAt(tester, '/movies/search', tmdb: tmdb);

      await tester.tap(find.widgetWithText(MovieLogButton, '검색'));
      await tester.pumpAndSettle();

      expect(tmdb.searchCalls, isEmpty);
      expect(find.text('검색어를 입력해 주세요.'), findsOneWidget);
    });

    testWidgets('검색어를 제출하면 결과를 page 1 부터 보여준다', (tester) async {
      final tmdb = FakeTmdbMovieService();
      await pumpAt(tester, '/movies/search', tmdb: tmdb);

      await tester.enterText(find.byType(TextField), '어벤져스');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(tmdb.searchCalls.single.query, equals('어벤져스'));
      expect(tmdb.searchCalls.single.page, equals(1));
      expect(find.byType(MovieCard), findsWidgets);
    });

    testWidgets('결과가 없으면 빈 결과를 안내한다', (tester) async {
      await pumpAt(tester, '/movies/search');

      // Fake 는 'none' 을 결과 없는 검색어로 다룬다.
      await tester.enterText(find.byType(TextField), 'none');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.textContaining('검색 결과가 없어요'), findsOneWidget);
    });

    testWidgets('입력이 멈춘 뒤에야 한 번만 요청한다 (Challenge · debounce)',
        (tester) async {
      final tmdb = FakeTmdbMovieService();
      await pumpAt(tester, '/movies/search', tmdb: tmdb);

      // 한 글자씩 이어서 입력한다.
      await tester.enterText(find.byType(TextField), '어');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), '어벤');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), '어벤져스');

      // 아직 입력이 멈춘 지 500ms 가 지나지 않았다.
      await tester.pump(const Duration(milliseconds: 300));
      expect(tmdb.searchCalls, isEmpty);

      await tester.pumpAndSettle(const Duration(milliseconds: 600));

      // 마지막 검색어로 한 번만 나간다.
      expect(tmdb.searchCalls.map((call) => call.query), equals(['어벤져스']));
    });

    testWidgets('검색어를 바꿔 다시 제출하면 이전 결과를 비운다', (tester) async {
      final tmdb = FakeTmdbMovieService();
      await pumpAt(tester, '/movies/search', tmdb: tmdb);

      await tester.enterText(find.byType(TextField), '첫번째');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'none');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      // 이전 검색 결과가 남아 있지 않다.
      expect(find.byType(MovieCard), findsNothing);
      expect(tmdb.searchCalls.map((call) => call.query), equals(['첫번째', 'none']));
    });
  });

  group('내 즐겨찾기', () {
    testWidgets('마이페이지에서 내 즐겨찾기로 들어가 목록을 본다', (tester) async {
      final favorites = FakeFavoriteApiService(favorites: {11});
      await pumpAt(tester, '/my', favorites: favorites);

      await tester.tap(find.text('내 즐겨찾기'));
      await tester.pumpAndSettle();

      expect(favorites.listCount, equals(1));
      expect(find.text('영화 11'), findsOneWidget);
    });

    testWidgets('즐겨찾기가 없으면 빈 목록 안내를 보여준다', (tester) async {
      await pumpAt(
        tester,
        '/my/favorites',
        favorites: FakeFavoriteApiService(),
      );

      expect(find.textContaining('아직 즐겨찾기한 영화가 없어요'), findsOneWidget);
    });

    testWidgets('목록 조회가 실패하면 다시 시도 버튼을 보여준다', (tester) async {
      final favorites = FakeFavoriteApiService()..listError = StateError('down');
      await pumpAt(tester, '/my/favorites', favorites: favorites);

      expect(find.widgetWithText(MovieLogButton, '다시 시도'), findsOneWidget);

      favorites.listError = null;
      favorites.favorites.add(11);
      await tester.tap(find.widgetWithText(MovieLogButton, '다시 시도'));
      await tester.pumpAndSettle();

      expect(find.text('영화 11'), findsOneWidget);
    });

    testWidgets('영화 정보를 못 받은 카드만 placeholder 로 남는다', (tester) async {
      await pumpAt(
        tester,
        '/my/favorites',
        tmdb: FakeTmdbMovieService(missingMovieIds: {22}),
        favorites: FakeFavoriteApiService(favorites: {11, 22}),
      );

      expect(find.text('영화 11'), findsOneWidget);
      expect(find.text('영화 #22'), findsOneWidget);
      expect(find.widgetWithText(MovieLogButton, '정보 재조회'), findsOneWidget);
    });

    testWidgets('상세에서 해제하고 뒤로 오면 목록에서 사라진다', (tester) async {
      final favorites = FakeFavoriteApiService(favorites: {11});
      await pumpAt(tester, '/my/favorites', favorites: favorites);
      expect(find.text('영화 11'), findsOneWidget);

      // 카드를 눌러 상세로 간다.
      await tester.tap(find.text('영화 11'));
      await tester.pumpAndSettle();

      // 상세에서 즐겨찾기를 해제한다.
      await tester.tap(find.byIcon(Icons.bookmark));
      await tester.pumpAndSettle();
      expect(favorites.favorites, isEmpty);

      // 뒤로 오면 목록을 다시 조회한다.
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await tester.pumpAndSettle();

      expect(favorites.listCount, equals(2));
      expect(find.text('영화 11'), findsNothing);
      expect(find.textContaining('아직 즐겨찾기한 영화가 없어요'), findsOneWidget);
    });
  });
}
