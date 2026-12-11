import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/grading/movie_grade.dart';
import '../../../../domain/models/archive_entry.dart';
import '../../../../domain/links/korean_rating_links.dart';
import '../../../../domain/models/movie_detail.dart';
import '../../../../domain/use_cases/archive_query.dart';
import '../../../../domain/watch/watch_link_resolver.dart';
import '../../../core/catalog/filter_options.dart';
import '../../../app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/translatable_text.dart';
import '../../../core/watch/external_watch_opener.dart';
import '../../../core/widgets/grade_badge.dart';
import '../../../core/widgets/justwatch_attribution.dart';
import '../../archive/views/star_rating_picker.dart';
import 'grade_reveal.dart';

class MovieResultCard extends StatelessWidget {
  const MovieResultCard({
    super.key,
    required this.movie,
    this.archived,
    this.onMarkWatched,
    this.controller,
    this.bottomPadding = 12,
    this.revealEnabled = true,
  });

  final MovieDetail movie;

  /// 아카이브에 이미 있으면 내 별점을 보여 줍니다.
  final ArchiveEntry? archived;

  /// "이미 본 영화" 또는 "내 별점 수정"
  final VoidCallback? onMarkWatched;

  /// 홈 화면이 "뽑으면 맨 위로" 스크롤하려고 넘기는 컨트롤러
  final ScrollController? controller;

  /// 목록 맨 아래 여백. 떠 있는 뽑기 버튼과 시스템 바에 가려지지 않게 홈이 넉넉히 줍니다.
  final double bottomPadding;

  /// 등급 연출을 지금 시작해도 되는지(카드가 화면에 올라왔는지)
  final bool revealEnabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meta = <String>[
      if (movie.year != null) '${movie.year}',
      formatRuntime(movie.runtimeMinutes),
    ];
    final place = <String>[
      labelFor(originCountries, movie.originCountryCode),
      labelFor(originalLanguages, movie.originalLanguageCode),
    ].where((String value) => value.isNotEmpty).toList();

    final opener = externalWatchOpener();
    final grade = computeMovieGrade(movie.ratings);
    final mine = archived;
    final borderColor = grade == null || grade.tier == GradeTier.n
        ? AppTheme.emerald
        : gradeColor(grade.tier);
    return ListView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
      children: <Widget>[
        GradeReveal(
          tier: grade?.tier,
          revealId: movie.id,
          enabled: revealEnabled,
          borderRadius: 24,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: AppTheme.cardColor(context),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: borderColor,
                width: grade?.tier == GradeTier.ssr ? 2.5 : 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Stack(
                  children: <Widget>[
                    _Poster(url: movie.posterUrl, title: movie.title),
                    if (grade != null)
                      Positioned(
                        left: 12,
                        top: 12,
                        child: GradeBadge(key: const Key('grade_badge'), grade: grade),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        movie.title,
                        key: const Key('movie_title'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (movie.originalTitle.isNotEmpty &&
                          movie.originalTitle != movie.title) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          movie.originalTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(meta.join(' · '), style: theme.textTheme.bodyMedium),
                      if (mine != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Row(
                          key: const Key('my_stars'),
                          children: <Widget>[
                            Text('내 별점', style: theme.textTheme.labelLarge),
                            const SizedBox(width: 8),
                            StarRow(value: mine.stars, size: 20),
                            const SizedBox(width: 6),
                            Text(formatStars(mine.stars), style: theme.textTheme.labelLarge),
                          ],
                        ),
                        if (mine.memo.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text('“${mine.memo}”', style: theme.textTheme.bodyMedium),
                          ),
                      ],
                      if (onMarkWatched != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            key: const Key('mark_watched_button'),
                            onPressed: onMarkWatched,
                            icon: Icon(
                              mine == null ? Icons.check_circle_outline : Icons.star_rate_rounded,
                            ),
                            label: Text(mine == null ? '이미 본 영화' : '내 별점 수정'),
                          ),
                        ),
                      ],
                      if (place.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          place.join(' / '),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (movie.genres.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final genre in movie.genres) Chip(label: Text(genre)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      _Line(
                        label: '감독',
                        value: movie.directors.isEmpty ? '정보 없음' : movie.directors.join(', '),
                      ),
                      const SizedBox(height: 8),
                      _Line(label: '출연', value: _castLine(movie.cast)),
                      const SizedBox(height: 16),
                      if (movie.tagline.isNotEmpty) ...<Widget>[
                        TranslatableText(
                          text: movie.tagline,
                          section: 'tagline',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      TranslatableText(
                        text: movie.overview,
                        section: 'overview',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 20),
                      const _SectionTitle('평점'),
                      const SizedBox(height: 8),
                      if (movie.ratings.isEmpty)
                        const Text('평점 정보가 없습니다.')
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final rating in movie.ratings)
                              _ScoreChip(source: rating.source, value: rating.value),
                          ],
                        ),
                      if (movie.omdbQuotaExceeded)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'OMDb 일일 한도에 도달했습니다. 저장된 점수가 없으면 TMDB 평점만 보여 줍니다.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),
                      const _SectionTitle('평론 한줄'),
                      const SizedBox(height: 8),
                      if (movie.criticQuotes.isEmpty)
                        Text(
                          '표시할 한줄평이 없습니다.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        for (var i = 0; i < movie.criticQuotes.length; i++) ...<Widget>[
                          _QuoteTile(quote: movie.criticQuotes[i], index: i),
                          const SizedBox(height: 8),
                        ],
                      const SizedBox(height: 12),
                      const _SectionTitle('사용자 리뷰'),
                      const SizedBox(height: 8),
                      if (movie.reviews.isEmpty)
                        Text(
                          '등록된 리뷰가 없습니다.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        )
                      else
                        _ReviewList(key: ValueKey<int>(movie.id), reviews: movie.reviews),
                      const SizedBox(height: 12),
                      const _SectionTitle('국내 평점·평론'),
                      const SizedBox(height: 4),
                      Text(
                        '점수를 앱으로 가져오지 않고, 각 사이트의 검색 결과를 엽니다.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _KoreanRatingSection(movie: movie),
                      const SizedBox(height: 12),
                      const _SectionTitle('어디서 볼까'),
                      const SizedBox(height: 8),
                      _WatchGroup(
                        title: '스트리밍',
                        offers: movie.flatrate,
                        movieTitle: movie.title,
                        tmdbWatchLink: movie.justWatchLink,
                        opener: opener,
                      ),
                      _WatchGroup(
                        title: '대여',
                        offers: movie.rent,
                        movieTitle: movie.title,
                        tmdbWatchLink: movie.justWatchLink,
                        opener: opener,
                      ),
                      _WatchGroup(
                        title: '구매',
                        offers: movie.buy,
                        movieTitle: movie.title,
                        tmdbWatchLink: movie.justWatchLink,
                        opener: opener,
                      ),
                      if (movie.flatrate.isEmpty && movie.rent.isEmpty && movie.buy.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            '한국에서 제공 중인 정보를 찾지 못했습니다.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      if (movie.justWatchLink != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            key: const Key('tmdb_watch_link'),
                            onPressed: () => _openTmdb(context, opener, movie.justWatchLink),
                            child: const Text('TMDB/JustWatch에서 보기'),
                          ),
                        ),
                      JustWatchAttribution(
                        key: const Key('justwatch_attribution'),
                        link: movie.justWatchLink,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _castLine(List<CastMember> cast) {
    if (cast.isEmpty) {
      return '정보 없음';
    }
    return cast
        .map((CastMember member) {
          final character = member.character;
          if (character == null || character.isEmpty) {
            return member.name;
          }
          return '${member.name} ($character)';
        })
        .join(', ');
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.url, required this.title});

  final String? url;
  final String title;

  @override
  Widget build(BuildContext context) {
    final placeholder = _PosterFallback(title: title);
    final imageUrl = url;
    if (imageUrl == null) {
      return placeholder;
    }
    return SizedBox(
      height: 280,
      width: double.infinity,
      child: Image.network(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
          return placeholder;
        },
        loadingBuilder: (BuildContext context, Widget child, ImageChunkEvent? progress) {
          if (progress == null) {
            return child;
          }
          return const ColoredBox(
            color: AppTheme.zinc900,
            child: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 280,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF312E81), AppTheme.zinc900],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.movie_outlined, size: 42, color: Colors.white70),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: '$label  ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  const _ScoreChip({required this.source, required this.value});

  final String source;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text('$source $value'));
  }
}

class _QuoteTile extends StatelessWidget {
  const _QuoteTile({required this.quote, required this.index});

  final CriticQuote quote;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final author = quote.author;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              author == null || author.isEmpty ? quote.source : '${quote.source} · $author',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            // 점수 문구("Metacritic 96/100")는 번역하지 않고, 리뷰 발췌 같은 영어 문장만 번역합니다.
            TranslatableText(
              text: quote.text,
              section: 'quote_$index',
              translate: quote.source != 'Metacritic',
            ),
          ],
        ),
      ),
    );
  }
}

/// 처음에는 리뷰 2개만 보여 줍니다. 번역은 리뷰 타일이 만들어질 때 시작하므로,
/// 펼치기 전의 리뷰는 번역하지 않습니다.
class _ReviewList extends StatefulWidget {
  const _ReviewList({super.key, required this.reviews});

  final List<UserReview> reviews;

  @override
  State<_ReviewList> createState() => _ReviewListState();
}

class _ReviewListState extends State<_ReviewList> {
  static const int _initialCount = 2;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final reviews = widget.reviews;
    final visible = _expanded ? reviews : reviews.take(_initialCount).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (var i = 0; i < visible.length; i++) ...<Widget>[
          _ReviewTile(review: visible[i], index: i),
          const SizedBox(height: 8),
        ],
        if (!_expanded && reviews.length > _initialCount)
          TextButton(
            key: const Key('reviews_expand'),
            onPressed: () => setState(() => _expanded = true),
            child: Text('리뷰 ${reviews.length - _initialCount}개 더 보기'),
          ),
      ],
    );
  }
}

class _KoreanRatingSection extends ConsumerWidget {
  const _KoreanRatingSection({required this.movie});

  final MovieDetail movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final links = KoreanRatingLinks.build(
      title: movie.title,
      originalTitle: movie.originalTitle,
      year: movie.year,
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final link in links)
          OutlinedButton.icon(
            key: Key('kr_link_${link.id}'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final opened = await ref.read(externalUrlLauncherProvider)(link.uri);
              if (!opened) {
                messenger.showSnackBar(const SnackBar(content: Text('링크를 열지 못했습니다.')));
              }
            },
            icon: const Icon(Icons.open_in_new, size: 16),
            label: Text(link.label),
          ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.index});

  final UserReview review;
  final int index;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rating = review.rating;
    final content = review.content.length > 400
        ? '${review.content.substring(0, 400).trim()}…'
        : review.content;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              rating == null ? review.author : '${review.author}  ${rating.toStringAsFixed(1)}',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            TranslatableText(text: content, section: 'review_$index'),
          ],
        ),
      ),
    );
  }
}

Future<void> _openTmdb(BuildContext context, WatchLinkOpener opener, String? link) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await opener.openTmdb(link);
  if (result == WatchOpenResult.failed || result == WatchOpenResult.unavailable) {
    messenger.showSnackBar(const SnackBar(content: Text('링크를 열지 못했습니다.')));
  }
}

class _WatchGroup extends StatelessWidget {
  const _WatchGroup({
    required this.title,
    required this.offers,
    required this.movieTitle,
    required this.tmdbWatchLink,
    required this.opener,
  });

  final String title;
  final List<WatchOffer> offers;
  final String movieTitle;
  final String? tmdbWatchLink;
  final WatchLinkOpener opener;

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final offer in offers)
                _ProviderChip(
                  offer: offer,
                  movieTitle: movieTitle,
                  tmdbWatchLink: tmdbWatchLink,
                  opener: opener,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProviderChip extends StatelessWidget {
  const _ProviderChip({
    required this.offer,
    required this.movieTitle,
    required this.tmdbWatchLink,
    required this.opener,
  });

  final WatchOffer offer;
  final String movieTitle;
  final String? tmdbWatchLink;
  final WatchLinkOpener opener;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logo = offer.logoUrl;
    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: logo == null
                      ? _Letter(name: offer.providerName)
                      : Image.network(
                          logo,
                          fit: BoxFit.cover,
                          errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
                            return _Letter(name: offer.providerName);
                          },
                        ),
                ),
              ),
              const SizedBox(width: 8),
              Text(offer.providerName),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await opener.open(
      providerId: offer.providerId,
      title: movieTitle,
      tmdbWatchLink: tmdbWatchLink,
    );
    if (result == WatchOpenResult.failed || result == WatchOpenResult.unavailable) {
      messenger.showSnackBar(const SnackBar(content: Text('링크를 열지 못했습니다.')));
    }
  }
}

class _Letter extends StatelessWidget {
  const _Letter({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final letter = name.isEmpty ? '?' : String.fromCharCode(name.runes.first);
    return ColoredBox(
      color: AppTheme.indigo,
      child: Center(
        child: Text(
          letter,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
