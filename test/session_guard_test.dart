// SessionGuard 와 AuthSessionBridge 테스트
//
// "지금 도착한 응답이 현재 세션의 것인가" 를 판정하는 한 곳이다.
// 이게 틀리면 로그아웃한 뒤에도 이전 계정의 즐겨찾기가 화면에 남는다.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movielog/core/session/auth_session_bridge.dart';
import 'package:movielog/core/session/session_guard.dart';

/// 인증 상태를 흉내 내는 최소한의 Listenable.
class _FakeAuthSignals extends ChangeNotifier {
  int version = 0;
  String? email;

  void change({int? version, String? email, bool clearEmail = false}) {
    if (version != null) this.version = version;
    if (clearEmail) {
      this.email = null;
    } else if (email != null) {
      this.email = email;
    }
    notifyListeners();
  }
}

void main() {
  group('SessionGuard', () {
    test('세션을 시작하면 그 계정의 응답만 현재로 본다', () {
      final guard = SessionGuard();
      final generation = guard.startSession('a@example.com');

      expect(guard.isCurrent(generation, 'a@example.com'), isTrue);
      // 같은 세션 번호라도 계정이 다르면 남의 응답이다.
      expect(guard.isCurrent(generation, 'b@example.com'), isFalse);
    });

    test('같은 계정으로 다시 시작해도 이전 세션의 응답은 버린다', () {
      final guard = SessionGuard();
      final first = guard.startSession('a@example.com');
      final second = guard.startSession('a@example.com');

      expect(second, greaterThan(first));
      // Token 이 새로 발급됐으므로 첫 세션의 응답은 더 이상 유효하지 않다.
      expect(guard.isCurrent(first, 'a@example.com'), isFalse);
      expect(guard.isCurrent(second, 'a@example.com'), isTrue);
    });

    test('무효화하면 계정이 사라지고 번호가 올라간다', () {
      final guard = SessionGuard();
      final generation = guard.startSession('a@example.com');

      guard.invalidate();

      expect(guard.accountId, isNull);
      expect(guard.isCurrent(generation, 'a@example.com'), isFalse);
    });
  });

  group('AuthSessionBridge', () {
    test('내 정보가 도착해야 세션이 시작된다', () {
      final signals = _FakeAuthSignals();
      final bridge = AuthSessionBridge(
        authSignals: signals,
        sessionVersion: () => signals.version,
        verifiedEmail: () => signals.email,
      );
      addTearDown(bridge.dispose);

      // 로그인은 했지만 GET me 전이라 email 이 없다.
      expect(bridge.guard.accountId, isNull);

      signals.change(email: 'a@example.com');

      expect(bridge.guard.accountId, equals('a@example.com'));
    });

    test('계정이 바뀌면 이전 세션을 무효화한다', () {
      final signals = _FakeAuthSignals()..email = 'a@example.com';
      final bridge = AuthSessionBridge(
        authSignals: signals,
        sessionVersion: () => signals.version,
        verifiedEmail: () => signals.email,
      );
      addTearDown(bridge.dispose);

      final before = bridge.guard.generation;
      signals.change(version: 1, email: 'b@example.com');

      expect(bridge.guard.isCurrent(before, 'a@example.com'), isFalse);
      expect(bridge.guard.accountId, equals('b@example.com'));
    });

    test('로그아웃하면 계정을 비운다', () {
      final signals = _FakeAuthSignals()..email = 'a@example.com';
      final bridge = AuthSessionBridge(
        authSignals: signals,
        sessionVersion: () => signals.version,
        verifiedEmail: () => signals.email,
      );
      addTearDown(bridge.dispose);

      signals.change(version: 1, clearEmail: true);

      expect(bridge.guard.accountId, isNull);
    });

    test('닉네임 변경처럼 세션과 무관한 알림으로는 세션을 다시 시작하지 않는다', () {
      final signals = _FakeAuthSignals()..email = 'a@example.com';
      final bridge = AuthSessionBridge(
        authSignals: signals,
        sessionVersion: () => signals.version,
        verifiedEmail: () => signals.email,
      );
      addTearDown(bridge.dispose);

      final before = bridge.guard.generation;
      signals.notifyListeners();
      signals.notifyListeners();

      expect(bridge.guard.generation, equals(before));
    });
  });
}
