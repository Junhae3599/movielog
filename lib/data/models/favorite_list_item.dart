// lib/data/models/favorite_list_item.dart
import 'favorite_response_dto.dart';
import 'tmdb_movie_dto.dart';

/// 내 즐겨찾기 목록의 카드 한 장.
///
/// 서버 두 곳에서 온 값을 한 자리에 묶는다. 즐겨찾기 자체는 MovieLog 가,
/// 제목·포스터는 TMDB 가 준다.
///
/// [movie] 가 null 인 것은 **목록 조회 실패가 아니다.** 즐겨찾기는 멀쩡히
/// 받았는데 그 영화의 TMDB 정보만 못 받은 상태다. 그래서 카드 한 장만
/// placeholder 로 두고 나머지는 그대로 보여준다.
class FavoriteListItem {
  const FavoriteListItem({
    required this.favorite,
    this.movie,
    this.errorMessage,
  });

  final FavoriteResponseDto favorite;
  final TmdbMovieDto? movie;

  /// 영화 정보 보충에 실패한 이유. [movie] 가 있으면 null 이다.
  final String? errorMessage;

  bool get hasMovie => movie != null;
}
