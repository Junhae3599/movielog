// lib/data/models/favorite_check_dto.dart

/// `GET /v8/favorites/{movieId}` 의 `result`.
///
/// 응답 본문에는 `isFavorite` 하나뿐이고 **movieId 가 없다.** 그래서 요청에
/// 쓴 movieId 를 factory 인자로 함께 넘겨 둔다. 그래야 늦게 도착한 응답이
/// 어느 영화의 것인지 호출한 쪽에서 확인할 수 있다.
class FavoriteCheckDto {
  const FavoriteCheckDto({required this.movieId, required this.isFavorite});

  factory FavoriteCheckDto.fromJson(Object? json, {required int movieId}) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('즐겨찾기 여부 응답은 JSON 객체여야 합니다.');
    }
    if (json['isFavorite'] is! bool) {
      throw const FormatException('isFavorite 은 boolean 이어야 합니다.');
    }

    return FavoriteCheckDto(
      movieId: movieId,
      isFavorite: json['isFavorite'] as bool,
    );
  }

  final int movieId;
  final bool isFavorite;
}
