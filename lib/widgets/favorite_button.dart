// lib/widgets/favorite_button.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../view_models/favorite_detail_view_model.dart';

/// 영화 상세의 제목 오른쪽에 두는 북마크 버튼.
///
/// 결과 안내(Snackbar)를 ViewModel 이 아니라 여기서 띄운다. 8주차 만료
/// Snackbar 와 같은 규칙이다. ViewModel 은 상태만 바꾸고 BuildContext 를
/// 들지 않는다.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key});

  Future<void> _toggle(
    BuildContext context,
    FavoriteDetailViewModel viewModel,
  ) async {
    await viewModel.toggle();
    if (!context.mounted) return;

    // 문구는 요청 결과를 따른다. 실패하면 실패 문구가, 성공하면 **바뀐 뒤의**
    // 상태에 맞는 문구가 나간다.
    final message = viewModel.errorMessage ??
        (viewModel.isFavorite ? '즐겨찾기에 추가했어요.' : '즐겨찾기에서 삭제했어요.');

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FavoriteDetailViewModel>(
      builder: (context, viewModel, child) {
        final isBusy = viewModel.isLoading || viewModel.isSaving;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 62,
              height: 56,
              // 요청 중에는 **북마크 자리에만** 인디케이터를 둔다. 화면 전체를
              // 덮으면 평점 남기기 같은 다른 동작까지 막힌다.
              child: isBusy
                  ? const Center(
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.violet,
                        ),
                      ),
                    )
                  : IconButton(
                      color: AppColors.violet,
                      tooltip: viewModel.isFavorite ? '즐겨찾기 해제' : '즐겨찾기 추가',
                      // 여부를 모르는 상태에서는 누를 수 없다.
                      onPressed: viewModel.hasLoadedStatus
                          ? () => _toggle(context, viewModel)
                          : null,
                      icon: Icon(
                        viewModel.isFavorite
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                      ),
                    ),
            ),
            Text('즐겨찾기', style: AppTextStyles.label),
            // 첫 여부 조회가 실패했을 때만 다시 확인 버튼을 준다.
            if (!viewModel.hasLoadedStatus && !viewModel.isLoading)
              SizedBox(
                width: 62,
                child: IconButton(
                  tooltip: '여부 다시 확인',
                  color: AppColors.violet,
                  onPressed: viewModel.load,
                  icon: const Icon(Icons.refresh),
                ),
              ),
          ],
        );
      },
    );
  }
}
