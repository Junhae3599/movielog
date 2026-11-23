// 9주차 즐겨찾기 API 의 Fake.
//
// 서버 대신 메모리의 Set 하나를 쓴다. "등록했으면 여부 조회에서도 true 가
// 나온다" 는 서버의 당연한 규칙을 Fake 도 지켜야, 화면이 서버 응답을 믿고
// 움직이는지 확인할 수 있다.
import 'package:dio/dio.dart';
import 'package:movielog/data/models/favorite_check_dto.dart';
import 'package:movielog/data/models/favorite_response_dto.dart';
import 'package:movielog/data/services/favorite_api_service.dart';

class FakeFavoriteApiService implements FavoriteApiService {
  FakeFavoriteApiService({Set<int>? favorites})
      : favorites = favorites ?? <int>{};

  /// 서버에 저장돼 있다고 가정할 movieId 목록.
  final Set<int> favorites;

  /// null 이 아니면 그 메서드가 이 예외로 실패한다.
  DioException? addError;
  DioException? deleteError;
  Object? checkError;
  Object? listError;

  /// 호출 횟수. "409 를 받고 같은 POST 를 다시 보내지 않는다" 를 확인한다.
  int addCount = 0;
  int deleteCount = 0;
  int checkCount = 0;

  /// 마지막으로 여부를 물어본 movieId. 화면이 어느 영화를 보고 있는지
  /// 테스트가 알아내는 통로다.
  int? lastCheckedMovieId;
  int listCount = 0;

  /// 응답을 늦추고 싶을 때. (요청 중 상태 확인용)
  Duration delay = Duration.zero;

  int _nextFavoriteId = 1;

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  @override
  Future<FavoriteResponseDto> addFavorite({required int movieId}) async {
    addCount++;
    await _wait();

    final error = addError;
    if (error != null) throw error;

    favorites.add(movieId);
    return FavoriteResponseDto(
      favoriteId: _nextFavoriteId++,
      movieId: movieId,
      createdAt: DateTime.utc(2026, 11, 23),
    );
  }

  @override
  Future<void> deleteFavorite({required int movieId}) async {
    deleteCount++;
    await _wait();

    final error = deleteError;
    if (error != null) throw error;

    favorites.remove(movieId);
  }

  @override
  Future<FavoriteCheckDto> checkFavorite({required int movieId}) async {
    checkCount++;
    lastCheckedMovieId = movieId;
    await _wait();

    final error = checkError;
    if (error != null) throw error;

    return FavoriteCheckDto(
      movieId: movieId,
      isFavorite: favorites.contains(movieId),
    );
  }

  @override
  Future<List<FavoriteResponseDto>> fetchMyFavorites() async {
    listCount++;
    await _wait();

    final error = listError;
    if (error != null) throw error;

    var id = 1;
    return favorites
        .map((movieId) => FavoriteResponseDto(
              favoriteId: id++,
              movieId: movieId,
              createdAt: DateTime.utc(2026, 11, 23),
            ))
        .toList(growable: false);
  }
}

/// 공통 응답 형식의 실패를 만든다. (code 분기를 확인할 때 쓴다)
DioException favoriteError(String code, {int status = 409}) {
  final options = RequestOptions(path: '/v8/favorites');
  return DioException(
    requestOptions: options,
    response: Response<Map<String, dynamic>>(
      requestOptions: options,
      statusCode: status,
      data: {'isSuccess': false, 'code': code, 'message': '테스트 오류'},
    ),
  );
}
