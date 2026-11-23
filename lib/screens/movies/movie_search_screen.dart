// lib/screens/movies/movie_search_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/load_phase.dart';
import '../../view_models/paged_movies_view_model.dart';
import '../../widgets/common_app_bar.dart';
import '../../widgets/movie_log_button.dart';
import '../../widgets/movie_page_footer.dart';
import 'widgets/movie_grid.dart';

/// 영화 검색 화면.
///
/// 목록 화면과 **같은 [PagedMoviesViewModel] 을 다른 인스턴스로** 쓴다.
/// 둘이 한 인스턴스를 공유하면 검색 결과가 영화 목록 탭에도 남는다.
///
/// 빈 검색어는 서버로 보내지 않는다. TMDB Search 는 `query` 가 비면 422 를
/// 돌려주므로, 그 422 를 "검색 실패" 로 보여주면 사용자는 서버 탓이라고
/// 오해한다.
///
/// Challenge: 글자를 칠 때마다 요청하지 않고, 입력이 멈춘 뒤 한 번만 보낸다
/// (debounce). 제출(키보드 검색·버튼)은 기다리지 않고 바로 보낸다.
class MovieSearchScreen extends StatefulWidget {
  const MovieSearchScreen({super.key});

  @override
  State<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends State<MovieSearchScreen> {
  final _controller = TextEditingController();

  /// 입력이 멈추기를 기다리는 타이머. 다음 글자가 들어오면 취소된다.
  Timer? _debounce;

  /// 입력이 멈춘 뒤 요청까지 기다리는 시간.
  static const _debounceDelay = Duration(milliseconds: 500);

  /// 마지막으로 **제출된** 검색어. 입력 중인 값과 구분한다.
  String _submittedQuery = '';
  String? _inputError;

  /// 글자가 바뀔 때마다 이전 타이머를 취소하고 새로 건다.
  ///
  /// "어벤져스" 를 치면 '어', '어벤', '어벤져', '어벤져스' 네 번이 나가는 것을
  /// 막는다. 늦게 도착한 응답이 섞이는 문제는 ViewModel 의 generation 이
  /// 따로 막는다.
  void _onChanged(String value) {
    _debounce?.cancel();

    final query = value.trim();
    if (query.isEmpty) {
      // 빈 입력은 요청하지 않는다. 지우는 중일 수 있으니 오류도 띄우지 않는다.
      if (_inputError != null) setState(() => _inputError = null);
      return;
    }

    _debounce = Timer(_debounceDelay, () {
      if (!mounted) return;
      _submit(query);
    });
  }

  void _submit(String value) {
    // 제출은 기다리지 않는다. 대기 중이던 타이머는 의미가 없어진다.
    _debounce?.cancel();

    final query = value.trim();

    if (query.isEmpty) {
      setState(() => _inputError = '검색어를 입력해 주세요.');
      return;
    }

    setState(() {
      _inputError = null;
      _submittedQuery = query;
    });

    // 새 검색은 언제나 page 1 부터. 이전 결과는 loadInitial 이 비운다.
    context.read<PagedMoviesViewModel>().loadInitial(query: query);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CommonAppBar(
        title: '영화 검색',
        centerTitle: true,
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: _onChanged,
                      onSubmitted: _submit,
                      decoration: InputDecoration(
                        hintText: '영화 제목을 입력해 주세요',
                        errorText: _inputError,
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  MovieLogButton(
                    label: '검색',
                    width: 80,
                    onPressed: () => _submit(_controller.text),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Consumer<PagedMoviesViewModel>(
                builder: (context, viewModel, child) => switch (
                    viewModel.phase) {
                  // 아직 아무것도 검색하지 않은 상태와 결과가 없는 상태는 다르다.
                  LoadPhase.idle => _Message(
                      text: '검색어를 입력하면 결과를 보여드릴게요.',
                    ),
                  LoadPhase.loading => const Center(
                      child: CircularProgressIndicator(),
                    ),
                  LoadPhase.empty => _Message(
                      text: '‘$_submittedQuery’ 에 대한 검색 결과가 없어요.',
                    ),
                  LoadPhase.error => _Message(
                      text: viewModel.errorMessage ?? '검색 결과를 불러오지 못했어요.',
                      onRetry: () => _submit(_submittedQuery),
                    ),
                  LoadPhase.ready => ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        MovieGrid(
                          movies: viewModel.movies,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                        ),
                        MoviePageFooter(viewModel: viewModel),
                      ],
                    ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              MovieLogButton(label: '다시 시도', onPressed: onRetry!),
            ],
          ],
        ),
      ),
    );
  }
}
