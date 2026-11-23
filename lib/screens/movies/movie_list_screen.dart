// lib/screens/movies/movie_list_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/models/tmdb_genre_dto.dart';
import '../../view_models/movie_list_view_model.dart';
import '../../widgets/common_app_bar.dart';
import '../../widgets/movie_page_footer.dart';
import 'widgets/genre_filter_sheet.dart';
import 'widgets/movie_grid.dart';
import 'widgets/movie_list_empty.dart';
import 'widgets/movie_list_error.dart';
import 'widgets/movie_list_loading.dart';

/// 영화 목록 화면.
///
/// 9주차에 "최대 30개 수집" 을 **더 보기** 로 바꿨다. 첫 page 만 보여주고,
/// 아래 footer 의 버튼을 누를 때마다 다음 page 를 이어 붙인다.
///
/// 이 Widget 은 상태를 직접 갖지 않는다. API 호출·중복 제거·page 관리는
/// ViewModel 의 일이고, 여기서는 상태를 구독해 그리기만 한다.
class MovieListScreen extends StatefulWidget {
  const MovieListScreen({super.key});

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  Future<void> _openFilterSheet() async {
    final viewModel = context.read<MovieListViewModel>();

    // 요청 중에는 장르를 바꾸지 못하게 한다.
    if (viewModel.isBusy) return;

    final result = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => GenreFilterSheet(
        genres: viewModel.genres,
        initialSelection: viewModel.selectedGenreIds,
      ),
    );

    if (result == null || !mounted) return;
    await viewModel.selectGenres(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CommonAppBar(
        title: '영화',
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: '영화 검색',
            onPressed: () => context.push('/movies/search'),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: '장르 필터',
            onPressed: _openFilterSheet,
          ),
        ],
      ),
      body: SafeArea(
        child: Consumer<MovieListViewModel>(
          builder: (context, viewModel, child) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _GenreChips(
                  genres: viewModel.genres,
                  selectedGenreIds: viewModel.selectedGenreIds,
                  // 요청 중에는 Chip 을 눌러도 바뀌지 않게 비활성화한다.
                  enabled: !viewModel.isBusy,
                  onSelected: (genreId) => viewModel.selectGenres(
                    genreId == null ? const [] : [genreId],
                  ),
                ),
                Expanded(child: _body(context, viewModel)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, MovieListViewModel viewModel) {
    return switch (viewModel.status) {
      MovieListLoadStatus.idle ||
      MovieListLoadStatus.loading =>
        const MovieListLoading(),
      MovieListLoadStatus.error => MovieListError(
          message: viewModel.message,
          onRetry: () => context.read<MovieListViewModel>().retry(),
        ),
      // 새로고침 중에는 기존 목록을 지우지 않는다.
      MovieListLoadStatus.empty => RefreshIndicator(
          onRefresh: () => context.read<MovieListViewModel>().refresh(),
          child: _scrollable(
            MovieListEmpty(
              onReset: viewModel.selectedGenreIds.isEmpty
                  ? null
                  : () => viewModel.selectGenres(const []),
            ),
          ),
        ),
      // Grid 와 footer 가 **한 스크롤** 안에 있어야 목록 끝까지 내렸을 때
      // 더 보기가 따라 나온다. 화면 아래에 고정하면 카드가 그 뒤로 숨는다.
      MovieListLoadStatus.success => RefreshIndicator(
          onRefresh: () => context.read<MovieListViewModel>().refresh(),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              MovieGrid(
                movies: viewModel.movies,
                genres: viewModel.genres,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
              ),
              MoviePageFooter(viewModel: viewModel.paged),
            ],
          ),
        ),
    };
  }

  /// 내용이 짧아도 당겨서 새로고침이 되도록 스크롤 가능하게 감싼다.
  Widget _scrollable(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }
}

/// 가로로 스크롤되는 장르 Chip 목록.
///
/// 첫 Chip 은 "전체"(필터 없음)이고, 선택하면 `with_genres` 를 보내지 않는다.
class _GenreChips extends StatelessWidget {
  const _GenreChips({
    required this.genres,
    required this.selectedGenreIds,
    required this.enabled,
    required this.onSelected,
  });

  final List<TmdbGenreDto> genres;
  final List<int> selectedGenreIds;
  final bool enabled;

  /// null 이면 "전체".
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        // 맨 앞의 "전체" 한 칸을 더한다.
        itemCount: genres.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            return ChoiceChip(
              label: const Text('전체'),
              selected: selectedGenreIds.isEmpty,
              onSelected: enabled ? (_) => onSelected(null) : null,
            );
          }

          final genre = genres[index - 1];
          return ChoiceChip(
            label: Text(genre.name),
            selected: selectedGenreIds.contains(genre.id),
            onSelected: enabled ? (_) => onSelected(genre.id) : null,
          );
        },
      ),
    );
  }
}
