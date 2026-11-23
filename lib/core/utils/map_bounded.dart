// lib/core/utils/map_bounded.dart

/// [values] 를 [convert] 로 바꾸되 **동시에 [concurrency] 개까지만** 실행한다.
///
/// 즐겨찾기 50건의 TMDB 정보를 `Future.wait` 로 한 번에 보내면 요청 50개가
/// 동시에 나간다. TMDB 가 429(Too Many Requests)를 돌려주거나 기기 쪽에서
/// 먼저 막힌다. 그렇다고 하나씩 보내면 50번을 기다린다.
///
/// 결과 순서는 입력 순서와 같다. 먼저 끝난 순서가 아니라 index 자리에
/// 넣기 때문이다. (즐겨찾기 목록의 정렬이 뒤섞이면 안 된다)
Future<List<R>> mapBounded<T, R>(
  Iterable<T> values,
  int concurrency,
  Future<R> Function(T value) convert,
) async {
  final input = values.toList(growable: false);
  if (input.isEmpty) return <R>[];
  if (concurrency <= 0) {
    throw ArgumentError.value(concurrency, 'concurrency', 'must be positive');
  }

  final output = List<R?>.filled(input.length, null);
  var next = 0;

  Future<void> worker() async {
    while (true) {
      final index = next++;
      if (index >= input.length) return;
      output[index] = await convert(input[index]);
    }
  }

  await Future.wait(
    List.generate(concurrency.clamp(1, input.length), (_) => worker()),
  );

  return output.cast<R>();
}
