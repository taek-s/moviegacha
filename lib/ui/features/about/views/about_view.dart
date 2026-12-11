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
          padding: EdgeInsets.fromLTRB(20, 12, 20, 32 + bottomSafeInset(context)),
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
              'IMDb, Rotten Tomatoes, Metacritic 점수는 IMDb ID로 OMDb API를 조회합니다. OMDb 하루 한도를 넘기면 이 점수는 빠지고 TMDB 평점만 남습니다.',
              style: muted,
            ),
            const SizedBox(height: 24),
            Text('번역', style: theme.textTheme.titleMedium),
            SwitchListTile(
              key: const Key('auto_translate_switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('영어 글 자동 번역'),
              subtitle: const Text('한국어 줄거리가 없을 때의 영어 줄거리, 한줄 문구, 영어 리뷰를 한국어로 번역합니다.'),
              value: ref.watch(autoTranslateProvider).asData?.value ?? true,
              onChanged: (bool value) => ref.read(autoTranslateProvider.notifier).set(value),
            ),
            Text(
              '번역할 글은 무비가챠 프록시(Cloudflare Workers AI)로 보내 기계 번역하며, 결과에는 "자동 번역" 표시가 붙습니다. '
              '글마다 "원문 보기"로 원문을 볼 수 있습니다. 기계 번역이라 어색하거나 틀릴 수 있고, 하루 무료 한도를 넘으면 원문이 보입니다.',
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
                  ? '지금 데모 모드입니다. DEMO_MODE가 켜져 있거나 API_BASE_URL이 비어 있습니다.'
                  : 'TMDB 실데이터로 동작합니다. 키는 앱에 없고, 무비가챠 프록시 서버가 TMDB와 OMDb를 대신 호출합니다.',
              style: muted,
            ),
          ],
        ),
      ),
    );
  }
}
