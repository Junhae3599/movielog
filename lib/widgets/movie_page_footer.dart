// lib/widgets/movie_page_footer.dart
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../view_models/load_phase.dart';
import '../view_models/paged_movies_view_model.dart';
import 'movie_log_button.dart';

/// 목록 아래에 붙는 "더 보기 / 다시 시도 / 끝" 한 칸.
///
/// 세 가지를 한 Widget 에 둔 이유는 셋이 **같은 자리**를 쓰기 때문이다.
/// 화면마다 따로 조립하면 "마지막 page 인데 더 보기가 남아 있는" 조합이 생긴다.
class MoviePageFooter extends StatelessWidget {
  const MoviePageFooter({super.key, required this.viewModel});

  final PagedMoviesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    // 더 받을 page 가 없고 조용한 상태 = 끝.
    if (!viewModel.hasMore &&
        !viewModel.isLoadingMore &&
        viewModel.loadMoreError == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Text(
          '더 이상 불러올 영화가 없어요.',
          textAlign: TextAlign.center,
          style: AppTextStyles.label,
        ),
      );
    }

    final hasError = viewModel.loadMoreError != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        children: [
          if (hasError) ...[
            Text(
              viewModel.loadMoreError!,
              textAlign: TextAlign.center,
              style: AppTextStyles.label.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 12),
          ],
          MovieLogButton(
            // 실패했을 때도 **같은 page** 를 다시 요청한다. 문구만 바뀐다.
            label: hasError ? '다시 시도' : '더 보기',
            width: double.infinity,
            isLoading: viewModel.isLoadingMore,
            onPressed: viewModel.phase == LoadPhase.ready
                ? viewModel.loadNextPage
                : null,
          ),
        ],
      ),
    );
  }
}
