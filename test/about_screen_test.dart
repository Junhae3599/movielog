// 10주차: 앱 정보 화면과 버전 문구
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:movielog/data/services/app_info_service.dart';
import 'package:movielog/screens/about/about_screen.dart';
import 'package:movielog/theme/app_theme.dart';
import 'package:movielog/view_models/about_view_model.dart';

/// 버전을 바로 돌려주는 가짜 service.
///
/// 실제 [AppInfoService] 는 네이티브 채널을 거치므로 `flutter test` 에서는
/// MissingPluginException 이 난다. 화면이 확인해야 할 것은 "읽어 온 값을
/// 그대로 보여주는가" 이므로 읽는 수단만 바꾼다.
class _FakeAppInfoService implements AppInfoService {
  _FakeAppInfoService(this._label);

  final String _label;

  @override
  Future<String> getVersionLabel() async => _label;
}

/// 버전을 못 읽는 경우.
class _FailingAppInfoService implements AppInfoService {
  @override
  Future<String> getVersionLabel() async => throw Exception('no platform');
}

Widget _aboutScreen(AppInfoService service) {
  return ChangeNotifierProvider<AboutViewModel>(
    create: (_) => AboutViewModel(service)..load(),
    child: MaterialApp(theme: AppTheme.light, home: const AboutScreen()),
  );
}

void main() {
  group('AboutViewModel', () {
    test('읽어 온 버전을 그대로 문구로 쓴다', () async {
      final viewModel = AboutViewModel(_FakeAppInfoService('1.0.0 (1)'));

      // load 전에는 화면이 빈 칸이 아니라 '확인 중...' 을 보여준다.
      expect(viewModel.versionLabel, '확인 중...');

      await viewModel.load();

      expect(viewModel.versionLabel, '1.0.0 (1)');
    });

    test('읽지 못해도 화면 전체를 오류로 만들지 않고 문구만 바꾼다', () async {
      final viewModel = AboutViewModel(_FailingAppInfoService());

      await viewModel.load();

      expect(viewModel.versionLabel, '확인할 수 없음');
    });

    test('dispose 된 뒤 응답이 도착해도 알림을 보내지 않는다', () async {
      final viewModel = AboutViewModel(_FakeAppInfoService('1.0.0 (1)'));
      var notified = 0;
      viewModel.addListener(() => notified++);

      final pending = viewModel.load();
      viewModel.dispose();
      await pending;

      expect(notified, 0);
    });
  });

  group('앱 정보 화면', () {
    testWidgets('TMDB 출처 문구와 읽어 온 버전을 보여준다', (tester) async {
      await tester.pumpWidget(_aboutScreen(_FakeAppInfoService('1.0.0 (1)')));
      await tester.pumpAndSettle();

      expect(find.text('앱 정보'), findsOneWidget);
      expect(find.text('MovieLog'), findsOneWidget);
      // 화면에 적은 상수가 아니라 service 가 읽어 온 값이어야 한다.
      expect(find.text('버전 1.0.0 (1)'), findsOneWidget);
      // TMDB FAQ 가 정한 문장. 번역하거나 고쳐 쓰면 출처 표기로 인정되지 않는다.
      expect(find.text(AboutScreen.attribution), findsOneWidget);
      expect(find.text('https://www.themoviedb.org'), findsOneWidget);
    });

    testWidgets('버전을 못 읽어도 출처 표기는 그대로 보인다', (tester) async {
      await tester.pumpWidget(_aboutScreen(_FailingAppInfoService()));
      await tester.pumpAndSettle();

      expect(find.text('버전 확인할 수 없음'), findsOneWidget);
      expect(find.text(AboutScreen.attribution), findsOneWidget);
    });
  });
}
