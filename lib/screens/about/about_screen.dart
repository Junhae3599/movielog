// lib/screens/about/about_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../view_models/about_view_model.dart';
import '../../widgets/common_app_bar.dart';

/// 앱 정보 화면 (10주차).
///
/// TMDB FAQ 는 API 를 쓰는 앱에 About/Credits 성격의 자리를 만들어 TMDB 를
/// 썼다는 사실을 밝히라고 안내한다. 중요한 것은 두 가지다.
///
/// 1. 사용자가 **찾을 수 있는 자리**에 있을 것 (마이페이지 → ⓘ)
/// 2. TMDB 가 MovieLog 를 **보증하는 것처럼 보이지 않을** 것
///
/// 그래서 문구는 TMDB 가 정한 문장을 그대로 쓰고, TMDB 로고는 공식 SVG 를
/// 색·비율·방향을 바꾸지 않고 그대로 쓰되 MovieLog 로고보다 크게 두지 않는다.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const routePath = '/my/about';

  /// TMDB 가 FAQ 에서 쓰라고 정한 문장. 번역하거나 고쳐 쓰지 않는다.
  static const attribution =
      'This product uses the TMDB API but is not endorsed or certified by TMDB.';

  @override
  Widget build(BuildContext context) {
    final versionLabel = context.watch<AboutViewModel>().versionLabel;

    return Scaffold(
      appBar: CommonAppBar(
        title: '앱 정보',
        centerTitle: true,
        onBack: () => context.pop(),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 32),
          Center(
            child: SvgPicture.asset('assets/logos/movielog_logo.svg', width: 84),
          ),
          const SizedBox(height: 32),
          const Text(
            'MovieLog',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            // 화면에 적은 상수가 아니라 설치된 패키지에서 읽어 온 값이다.
            '버전 $versionLabel',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: 36),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '영화 정보 · TMDB',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.violet,
                  ),
                ),
                const SizedBox(height: 12),
                // TMDB 가 배포하는 공식 로고(blue_short) 를 그대로 쓴다.
                // 위 MovieLog 로고(84) 보다 크게 보이지 않도록 폭을 제한한다.
                SvgPicture.asset('assets/logos/tmdb_logo.svg', width: 120),
                const SizedBox(height: 16),
                const Text(attribution, style: AppTextStyles.bodyMedium),
                const SizedBox(height: 10),
                // 길게 눌러 복사할 수 있게 둔다. 링크로 열지는 않는다.
                const SelectableText(
                  'https://www.themoviedb.org',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text('오픈소스 라이선스', style: AppTextStyles.titleMedium),
          const SizedBox(height: 16),
          // 에셋으로 직접 넣은 폰트/아이콘은 showLicensePage 가 자동으로
          // 찾아 주지 않으므로, 이름만이라도 여기에 적어 둔다.
          const Text(
            'Manrope · Material Symbols',
            style: AppTextStyles.bodyMedium,
          ),
          TextButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'MovieLog',
            ),
            child: const Text('Flutter/패키지 라이선스 보기'),
          ),
        ],
      ),
    );
  }
}
