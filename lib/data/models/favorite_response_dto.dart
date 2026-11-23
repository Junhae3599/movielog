// lib/data/models/favorite_response_dto.dart

/// 즐겨찾기 한 건. 등록(POST) 응답과 목록(GET) 배열의 원소가 같은 모양이다.
///
/// **제목과 포스터가 없다.** 가진 것은 `movieId` 뿐이므로, 목록 화면은 이
/// 값으로 TMDB 를 한 번 더 조회해 영화 정보를 보충해야 한다.
class FavoriteResponseDto {
  const FavoriteResponseDto({
    required this.favoriteId,
    required this.movieId,
    required this.createdAt,
  });

  factory FavoriteResponseDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('즐겨찾기 응답은 JSON 객체여야 합니다.');
    }

    return FavoriteResponseDto(
      favoriteId: (json['favoriteId'] as num).toInt(),
      movieId: (json['movieId'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// MovieLog 가 부여한 즐겨찾기 행의 id.
  ///
  /// 해제 경로에는 이 값이 아니라 [movieId] 를 쓴다. 상세 화면이 들고 있는
  /// 값이 TMDB movieId 이기 때문이다.
  final int favoriteId;

  /// TMDB 영화 id.
  final int movieId;

  final DateTime createdAt;
}
