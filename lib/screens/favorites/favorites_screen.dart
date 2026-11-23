// lib/screens/favorites/favorites_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/favorite_list_item.dart';
import '../../data/models/tmdb_movie_dto.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/favorites_view_model.dart';
import '../../view_models/load_phase.dart';
import '../../widgets/common_app_bar.dart';
import '../../widgets/movie_log_button.dart';
import '../../widgets/tmdb_poster_image.dart';

/// 내 즐겨찾기 화면.
///
/// 상세로 갔다가 **돌아올 때마다 다시 조회한다.** 거기서 즐겨찾기를 해제하고
/// 왔을 수 있기 때문이다. 목록을 메모리에서 지우는 대신 서버에 다시 묻는
/// 이유는, 상세에서 무엇을 했는지 이 화면이 추측하지 않기 위해서다.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, required this.onOpenMovie});

  /// 카드를 눌렀을 때 상세로 보내는 일. Route 가 주입한다.
  final Future<void> Function(TmdbMovieDto movie) onOpenMovie;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    // build() 에서 조회하지 않는다. 다시 그려질 때마다 요청이 나간다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FavoritesViewModel>().refresh();
    });
  }

  /// 상세로 갔다가 **돌아온 뒤** 목록을 다시 조회한다.
  ///
  /// 거기서 즐겨찾기를 해제했을 수 있다. 돌아올 때 다시 묻지 않으면 이미
  /// 해제된 영화가 목록에 남는다.
  Future<void> _openMovie(TmdbMovieDto movie) async {
    final viewModel = context.read<FavoritesViewModel>();

    await widget.onOpenMovie(movie);
    if (!mounted) return;

    await viewModel.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CommonAppBar(
        title: '내 즐겨찾기',
        centerTitle: true,
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: Consumer<FavoritesViewModel>(
          builder: (context, viewModel, child) => switch (viewModel.phase) {
            LoadPhase.idle || LoadPhase.loading => const Center(
                child: CircularProgressIndicator(),
              ),
            LoadPhase.empty => _Empty(onRefresh: viewModel.refresh),
            LoadPhase.error => _Error(
                message: viewModel.errorMessage,
                onRetry: viewModel.refresh,
              ),
            LoadPhase.ready => RefreshIndicator(
                onRefresh: viewModel.refresh,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: viewModel.items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _FavoriteTile(
                    item: viewModel.items[index],
                    onOpenMovie: _openMovie,
                    onRetryMovie: viewModel.refresh,
                  ),
                ),
              ),
          },
        ),
      ),
    );
  }
}

/// 즐겨찾기 한 건. 영화 정보를 못 받은 카드는 다른 모양으로 그린다.
class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({
    required this.item,
    required this.onOpenMovie,
    required this.onRetryMovie,
  });

  final FavoriteListItem item;
  final Future<void> Function(TmdbMovieDto movie) onOpenMovie;
  final VoidCallback onRetryMovie;

  @override
  Widget build(BuildContext context) {
    final movie = item.movie;

    // 즐겨찾기는 받았지만 TMDB 정보만 못 받은 경우.
    // 카드를 지우면 사용자는 즐겨찾기가 사라졌다고 오해한다.
    if (movie == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardFill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.broken_image_outlined, color: AppColors.gray),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('영화 #${item.favorite.movieId}',
                      style: AppTextStyles.bodyMedium),
                  const SizedBox(height: 4),
                  Text(
                    item.errorMessage ?? '영화 정보를 불러오지 못했어요.',
                    style: AppTextStyles.label,
                  ),
                ],
              ),
            ),
            MovieLogButton(
              label: '정보 재조회',
              width: 110,
              height: 40,
              onPressed: onRetryMovie,
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: () => onOpenMovie(movie),
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 56,
              height: 80,
              child: TmdbPosterImage(posterPath: movie.posterPath),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(movie.title, style: AppTextStyles.titleMedium),
                if (movie.releaseYear != null) ...[
                  const SizedBox(height: 4),
                  Text('${movie.releaseYear}', style: AppTextStyles.label),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.gray),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  '아직 즐겨찾기한 영화가 없어요.\n영화 상세에서 북마크를 눌러 추가해 보세요.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message ?? '내 즐겨찾기 목록을 불러오지 못했어요.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 16),
            MovieLogButton(label: '다시 시도', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
