// lib/data/services/favorite_api_service.dart
import 'package:dio/dio.dart';

import '../models/common_response.dart';
import '../models/favorite_check_dto.dart';
import '../models/favorite_response_dto.dart';

/// MovieLog 즐겨찾기 API(`/v8/favorites`).
///
/// 네 메서드가 **모두 보호 API** 다. 그래서 평점 Service 와 달리 Dio 를 하나만
/// 받는다. 받는 것은 8주차에서 만든 보호용 Client(`createAuthMovieLogClient`)
/// 이고, 요청자는 Authorization Header 의 Token 으로만 식별된다.
/// **memberId 를 보낼 자리가 어디에도 없다.**
class FavoriteApiService {
  FavoriteApiService(this._dio);

  final Dio _dio;

  /// POST /v8/favorites — 성공은 201 + result 에 FavoriteResponseDto.
  ///
  /// 이미 등록된 영화면 409(`FAVORITE409_1`) 다. 그때 같은 POST 를 자동으로
  /// 다시 보내지 않는다. 서버에는 이미 있으므로 보낼수록 409 만 쌓인다.
  Future<FavoriteResponseDto> addFavorite({required int movieId}) async {
    final response = await _dio.post(
      '/v8/favorites',
      data: {'movieId': movieId},
    );

    final body = CommonResponse<FavoriteResponseDto>.fromJson(
      response.data as Map<String, dynamic>,
      FavoriteResponseDto.fromJson,
    );

    final result = body.result;
    if (result == null) throw const FormatException('즐겨찾기 result 가 없습니다.');
    return result;
  }

  /// GET /v8/favorites — 성공은 200 + result 에 배열.
  ///
  /// 즐겨찾기가 하나도 없으면 빈 배열이다. 실패가 아니다.
  /// 이 API 에는 page 파라미터가 없다. 페이지네이션은 TMDB 쪽 이야기다.
  Future<List<FavoriteResponseDto>> fetchMyFavorites() async {
    final response = await _dio.get('/v8/favorites');

    final body = CommonResponse<List<FavoriteResponseDto>>.fromJson(
      response.data as Map<String, dynamic>,
      (value) => (value as List<dynamic>)
          .map(FavoriteResponseDto.fromJson)
          .toList(growable: false),
    );

    return body.result ?? const [];
  }

  /// GET /v8/favorites/{movieId} — 성공은 200 + result 에 `{isFavorite}`.
  ///
  /// 응답에 movieId 가 없어서 요청에 쓴 값을 파싱에 함께 넘긴다.
  Future<FavoriteCheckDto> checkFavorite({required int movieId}) async {
    final response = await _dio.get('/v8/favorites/$movieId');

    final body = CommonResponse<FavoriteCheckDto>.fromJson(
      response.data as Map<String, dynamic>,
      (value) => FavoriteCheckDto.fromJson(value, movieId: movieId),
    );

    final result = body.result;
    if (result == null) throw const FormatException('즐겨찾기 여부 result 가 없습니다.');
    return result;
  }

  /// DELETE /v8/favorites/{movieId} — 성공은 **200 + result null**.
  ///
  /// 평점 삭제(7주차의 204)와 다르다. 그리고 result 가 null 인 것이 정상이라
  /// 응답 body 를 DTO 로 파싱하지 않는다. DioException 이 없으면 성공이다.
  /// 여기서 body 를 파싱하면 성공한 해제가 실패로 보인다.
  Future<void> deleteFavorite({required int movieId}) async {
    await _dio.delete('/v8/favorites/$movieId');
  }
}
