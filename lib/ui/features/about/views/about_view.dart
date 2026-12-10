import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/attributions.dart';
import '../../../core/widgets/app_frame.dart';
import '../../../app_providers.dart';

class AboutView extends ConsumerWidget {
  const AboutView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.45,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('무비가챠')),
      body: AppFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: <Widget>[
            Text('MovieGacha', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              '필터를 고르고 가챠를 돌려, 조건에 맞는 영화 한 편을 뽑는 앱입니다. 결제는 없습니다.',
              style: muted,
            ),
            const SizedBox(height: 24),
            Text('데이터', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              tmdbAttributionNotice,
              key: Key('tmdb_notice'),
            ),
            const SizedBox(height: 8),
            Text(
              '영화 정보, 한국어 제목, 출연, 리뷰, 한국 시청 가능 정보는 TMDB API로 가져옵니다. 이 앱은 TMDB가 보증하거나 인증하지 않습니다.',
              style: muted,
            ),
            const SizedBox(height: 12),
            Text(
              '어디서 볼까 정보는 TMDB watch providers이며 제공자는 JustWatch입니다. 로고를 누르면 확인된 서비스는 제목 검색으로 열고, 그렇지 않으면 TMDB 시청 페이지로 이동합니다. 지역은 한국(KR)만 표시합니다.',
              style: muted,
            ),
            const SizedBox(height: 12),
            Text(
              'IMDb, Rotten Tomatoes, Metacritic 점수는 IMDb ID로 OMDb API를 조회합니다. OMDb 키가 없으면 이 점수는 빠지고 TMDB 평점만 남습니다.',
              style: muted,
            ),
            const SizedBox(height: 24),
            Text('평론 한줄', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '평론 원문을 주는 공식 무료 API는 없습니다. 지금은 TMDB 리뷰 발췌와 Metacritic 점수를 한줄 영역에 보여 줍니다. CriticQuoteProvider를 구현해 연결하면 다른 출처를 붙일 수 있습니다.',
              style: muted,
            ),
            const SizedBox(height: 24),
            Text('실행 모드', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              config.demoMode
                  ? '지금 데모 모드입니다. TMDB 토큰이 없거나 DEMO_MODE가 켜져 있습니다.'
                  : 'TMDB 실데이터로 동작합니다.',
              style: muted,
            ),
            if (!config.demoMode && !config.hasOmdbKey)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'OMDb 키가 없어 IMDb, Rotten Tomatoes, Metacritic은 표시하지 않습니다.',
                  style: muted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
