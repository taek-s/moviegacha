import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/grading/movie_grade.dart';
import '../../../../domain/links/korean_rating_links.dart';
import '../../../../domain/models/archive_entry.dart';
import '../../../../domain/models/movie_detail.dart';
import '../../../../domain/use_cases/archive_query.dart';
import '../../../../domain/watch/watch_link_resolver.dart';
import '../../../app_providers.dart';
import '../../../core/catalog/filter_options.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/catalog/record_labels.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/watch/external_watch_opener.dart';
import '../../../core/widgets/grade_badge.dart';
import '../../../core/widgets/grade_card_frame.dart';
import '../../../core/widgets/info_chip.dart';
import '../../../core/widgets/justwatch_attribution.dart';
import '../../../core/widgets/score_tile.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/translatable_text.dart';
import '../../archive/views/star_rating_picker.dart';
import 'grade_reveal.dart';

/// 뽑힌 영화 한 장. 위에서 아래로: 히어로(백드롭 + 등급 배지) · 포스터와 제목 · 티켓 절취선 ·
/// 국가/장르/감독/출연 · 줄거리(5줄) · 2×2 평점 · 평론 한줄 · 리뷰 · 국내 링크 · 어디서 볼까.
class MovieResultCard extends StatelessWidget {
  const MovieResultCard({
    super.key,
    required this.movie,
    this.archived,
    this.onMarkWatched,
    this.wishlisted = false,
    this.onToggleWishlist,
    this.controller,
    this.bottomPadding = AppSpacing.fabClearance,
    this.revealEnabled = true,
  });

  final MovieDetail movie;

  /// 아카이브에 이미 있으면 내 별점을 보여 줍니다.
  final ArchiveEntry? archived;

  /// "봤어요 · 평가하기" 또는 "평가 수정"
  final VoidCallback? onMarkWatched;

  /// "보고 싶어요"에 담겨 있는지
  final bool wishlisted;

  /// "보고 싶어요" 담기/빼기
  final VoidCallback? onToggleWishlist;

  /// 홈 화면이 "뽑으면 맨 위로" 스크롤하려고 넘기는 컨트롤러
  final ScrollController? controller;

  /// 목록 맨 아래 여백. 떠 있는 뽑기 버튼과 시스템 바에 가려지지 않게 홈이 넉넉히 줍니다.
  final double bottomPadding;

  /// 등급 연출을 지금 시작해도 되는지(카드가 화면에 올라왔는지)
  final bool revealEnabled;

  @override
  Widget build(BuildContext context) {
    final grade = computeMovieGrade(movie.ratings);
    final style = context.grades.of(grade?.tier ?? GradeTier.n);
    return ListView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(AppSpacing.screenH, 12, AppSpacing.screenH, bottomPadding),
      children: <Widget>[
        GradeReveal(
          tier: grade?.tier,
          revealId: movie.id,
          enabled: revealEnabled,
          borderRadius: AppRadius.xl + style.frameWidth,
          child: GradeCardFrame(
            tier: grade?.tier,
            child: ColoredBox(
              color: AppTheme.cardColor(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _HeroHeader(
                    movie: movie,
                    grade: grade,
                    archived: archived,
                    onMarkWatched: onMarkWatched,
                    wishlisted: wishlisted,
                    onToggleWishlist: onToggleWishlist,
                  ),
                  const _TicketDivider(),
                  _CardDetails(movie: movie, grade: grade),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── 히어로 + 포스터/제목 헤더 ────────────────────────────────

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.movie,
    required this.grade,
    required this.archived,
    required this.onMarkWatched,
    this.wishlisted = false,
    this.onToggleWishlist,
  });

  final MovieDetail movie;
  final MovieGrade? grade;
  final ArchiveEntry? archived;
  final VoidCallback? onMarkWatched;
  final bool wishlisted;
  final VoidCallback? onToggleWishlist;

  static const double heroHeight = 176;
  static const double posterOverlap = 64;
  static const double posterWidth = 108;
  static const double posterHeight = 162;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final mine = archived;
    final meta = <String>[
      if (movie.year != null) '${movie.year}',
      formatRuntime(movie.runtimeMinutes),
    ].where((String value) => value.isNotEmpty).join(' · ');
    return Stack(
      children: <Widget>[
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: heroHeight,
          child: _Hero(movie: movie, tier: grade?.tier),
        ),
        if (grade != null)
          Positioned(
            left: 12,
            top: 12,
            child: Row(
              children: <Widget>[
                GradeBadge.fromGrade(
                  grade!,
                  key: const Key('grade_badge'),
                  size: GradeBadgeSize.md,
                  onTap: () => showGradeExplanation(context, grade!),
                ),
                if (grade!.lowConfidence) ...<Widget>[
                  const SizedBox(width: 6),
                  _LowConfidenceTag(onTap: () => showGradeExplanation(context, grade!)),
                ],
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: heroHeight - posterOverlap),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.cardPad),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                _Poster(url: movie.posterUrl, title: movie.title),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        movie.title,
                        key: const Key('movie_title'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.cardTitle.copyWith(color: scheme.onSurface),
                      ),
                      if (movie.originalTitle.isNotEmpty &&
                          movie.originalTitle != movie.title) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          movie.originalTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.originalTitle.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                      if (meta.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Row(
                          children: <Widget>[
                            Icon(Icons.schedule, size: 15, color: scheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                meta,
                                style: AppText.meta.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (mine == null && onMarkWatched != null) ...<Widget>[
                        const SizedBox(height: 8),
                        _CardActions(
                          onRate: onMarkWatched!,
                          wishlisted: wishlisted,
                          onToggleWishlist: onToggleWishlist,
                        ),
                      ],
                      if (mine != null) ...<Widget>[
                        const SizedBox(height: 4),
                        Row(
                          key: const Key('my_stars'),
                          children: <Widget>[
                            StarRow(value: mine.stars, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              formatStars(mine.stars),
                              style: AppText.meta.copyWith(
                                color: scheme.onSurface,
                                fontFeatures: tabularFigures,
                              ),
                            ),
                            const Spacer(),
                          ],
                        ),
                        if (mine.memo.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '“${mine.memo}”',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.meta.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                        if (onMarkWatched != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              key: const Key('edit_stars_button'),
                              onPressed: onMarkWatched,
                              child: const Text('평가 수정'),
                            ),
                          ),
                      ],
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
}

/// 히어로: TMDB 백드롭 → 없으면 흐린 포스터 → 없으면 그라데이션. 아래 90dp는 카드 면 색으로 사라지고,
/// 왼쪽 위에서 등급 색 빛이 퍼집니다.
class _Hero extends StatelessWidget {
  const _Hero({required this.movie, required this.tier});

  final MovieDetail movie;
  final GradeTier? tier;

  @override
  Widget build(BuildContext context) {
    final style = context.grades.of(tier ?? GradeTier.n);
    final card = AppTheme.cardColor(context);
    final scheme = context.cs;
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[scheme.primaryContainer, scheme.surfaceContainerHigh],
        ),
      ),
    );
    final backdrop = movie.backdropUrl;
    final poster = movie.posterUrl;
    Widget image = fallback;
    if (backdrop != null) {
      image = Image.network(
        backdrop,
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) => fallback,
      );
    } else if (poster != null) {
      image = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Image.network(
          poster,
          fit: BoxFit.cover,
          errorBuilder: (BuildContext context, Object error, StackTrace? stack) => fallback,
        ),
      );
    }
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          image,
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.8, -0.9),
                radius: 1.1,
                colors: <Color>[
                  style.glow.withValues(alpha: style.glow.a * 0.55 + style.tint.a),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, card],
                stops: const <double>[0.48, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.url, required this.title});

  final String? url;
  final String title;

  @override
  Widget build(BuildContext context) {
    final fallback = _PosterFallback(title: title);
    final imageUrl = url;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x73000000), blurRadius: 20, offset: Offset(0, 8)),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.md - 1)),
        child: SizedBox(
          width: _HeroHeader.posterWidth,
          height: _HeroHeader.posterHeight,
          child: imageUrl == null
              ? fallback
              : Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) => fallback,
                  loadingBuilder: (BuildContext context, Widget child, ImageChunkEvent? progress) {
                    if (progress == null) {
                      return child;
                    }
                    return ColoredBox(
                      color: context.cs.surfaceContainerHighest,
                      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  const _PosterFallback({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[scheme.primaryContainer, scheme.surfaceContainerHighest],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.movie_outlined, size: 32, color: scheme.onPrimaryContainer),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppText.originalTitle.copyWith(color: scheme.onPrimaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}

/// 결과 카드의 기록 버튼: "봤어요 · 평가하기"(별점 시트를 열어 평가와 함께 저장)와 "보고 싶어요"(위시리스트 담기/빼기).
class _CardActions extends StatelessWidget {
  const _CardActions({required this.onRate, required this.wishlisted, this.onToggleWishlist});

  final VoidCallback onRate;
  final bool wishlisted;
  final VoidCallback? onToggleWishlist;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final toggle = onToggleWishlist;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        FilledButton.tonalIcon(
          key: const Key('mark_watched_button'),
          onPressed: onRate,
          style: _compactStyle,
          icon: const Icon(Icons.star_rounded, size: 18),
          label: const Text(watchedActionLabel),
        ),
        if (toggle != null)
          Semantics(
            toggled: wishlisted,
            child: wishlisted
                ? FilledButton.icon(
                    key: const Key('wishlist_button'),
                    onPressed: toggle,
                    style: _compactStyle.merge(
                      FilledButton.styleFrom(
                        backgroundColor: scheme.secondaryContainer,
                        foregroundColor: scheme.onSecondaryContainer,
                      ),
                    ),
                    icon: const Icon(Icons.bookmark_rounded, size: 18),
                    label: const Text('보고 싶어요'),
                  )
                : OutlinedButton.icon(
                    key: const Key('wishlist_button'),
                    onPressed: toggle,
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.bookmark_border_rounded, size: 18),
                    label: const Text('보고 싶어요'),
                  ),
          ),
      ],
    );
  }

  static final ButtonStyle _compactStyle = FilledButton.styleFrom(
    visualDensity: VisualDensity.compact,
    minimumSize: const Size(0, 36),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
}

/// 등급 배지 옆 "평가 부족" 표시. 누르면 계산 내역이 열립니다.
class _LowConfidenceTag extends StatelessWidget {
  const _LowConfidenceTag({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    return Semantics(
      button: true,
      label: '평가 부족. 등급 계산 내역 보기',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('low_confidence_tag'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 24,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.85),
            borderRadius: AppRadius.smAll,
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Text(
            '평가 부족',
            style: AppText.meta.copyWith(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

// ── 티켓 절취선 ──────────────────────────────────────────────

/// 헤더와 상세 정보를 나누는 점선 1.5dp와 양쪽 가장자리의 반원 홈.
class _TicketDivider extends StatelessWidget {
  const _TicketDivider();

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final background = Theme.of(context).scaffoldBackgroundColor;
    return SizedBox(
      key: const Key('ticket_divider'),
      height: 20,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(painter: _DashedLinePainter(color: scheme.outlineVariant)),
          ),
          Positioned(left: -8, top: 2, child: _Notch(color: background)),
          Positioned(right: -8, top: 2, child: _Notch(color: background)),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    var x = 14.0;
    while (x < size.width - 14) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 6, size.width - 14), y), paint);
      x += 11;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) => oldDelegate.color != color;
}

// ── 상세 정보 ────────────────────────────────────────────────

class _CardDetails extends StatelessWidget {
  const _CardDetails({required this.movie, required this.grade});

  final MovieDetail movie;
  final MovieGrade? grade;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final place = <String>[
      labelFor(originCountries, movie.originCountryCode),
      labelFor(originalLanguages, movie.originalLanguageCode),
    ].where((String value) => value.isNotEmpty).toList();
    final cast = movie.cast.take(5).map((CastMember member) => member.name).join(', ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.cardPad, 0, AppSpacing.cardPad, AppSpacing.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (place.isNotEmpty)
            Row(
              children: <Widget>[
                Icon(Icons.public, size: 15, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    place.join(' · '),
                    style: AppText.meta.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          if (movie.genres.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 8,
              children: <Widget>[for (final genre in movie.genres) InfoChip(genre)],
            ),
          ],
          const SizedBox(height: 16),
          _KeyValue(
            label: '감독',
            value: movie.directors.isEmpty ? '정보 없음' : movie.directors.join(', '),
          ),
          const SizedBox(height: 8),
          _KeyValue(label: '출연', value: cast.isEmpty ? '정보 없음' : cast),
          if (movie.tagline.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            TranslatableText(
              text: movie.tagline,
              section: 'tagline',
              style: AppText.quote.copyWith(
                fontStyle: FontStyle.italic,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SectionHeader('줄거리'),
          TranslatableText(
            text: movie.overview,
            section: 'overview',
            collapsedLines: 5,
            style: AppText.synopsis.copyWith(color: scheme.onSurface),
          ),
          const SectionHeader('평점'),
          if (movie.ratings.isEmpty)
            Text(
              '평점 정보가 없습니다.',
              style: AppText.meta.copyWith(color: scheme.onSurfaceVariant),
            )
          else
            ScoreGrid(ratings: movie.ratings),
          if (movie.omdbQuotaExceeded)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'OMDb 일일 한도에 도달했습니다. 저장된 점수가 없으면 TMDB 평점만 보여 줍니다.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (movie.criticQuotes.isEmpty)
            Text(
              '표시할 한줄평이 없습니다.',
              style: AppText.meta.copyWith(color: scheme.onSurfaceVariant),
            )
          else
            for (var i = 0; i < movie.criticQuotes.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 12),
              _QuoteTile(quote: movie.criticQuotes[i], index: i, tier: grade?.tier),
            ],
          const SectionHeader('리뷰'),
          if (movie.reviews.isEmpty)
            Text(
              '등록된 리뷰가 없습니다.',
              style: AppText.meta.copyWith(color: scheme.onSurfaceVariant),
            )
          else
            _ReviewList(key: ValueKey<int>(movie.id), reviews: movie.reviews),
          const SectionHeader('국내 평점·평론'),
          _KoreanRatingSection(movie: movie),
          _WatchSection(movie: movie),
        ],
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 36,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ),
        Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }
}

/// 평론 한줄: 왼쪽 2dp 막대(등급 포인트 색) + 본문 + 출처. 따옴표 아이콘은 쓰지 않습니다.
class _QuoteTile extends StatelessWidget {
  const _QuoteTile({required this.quote, required this.index, required this.tier});

  final CriticQuote quote;
  final int index;
  final GradeTier? tier;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final author = quote.author;
    final accent = tier == null || tier == GradeTier.n
        ? scheme.primary
        : context.grades.of(tier!).accent;
    final source = author == null || author.isEmpty ? quote.source : '${quote.source} · $author';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            width: 2,
            decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(1)),
          ),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // 점수 문구("Metacritic 96/100")는 번역하지 않고, 리뷰 발췌 같은 영어 문장만 번역합니다.
                TranslatableText(
                  text: quote.text,
                  section: 'quote_$index',
                  translate: quote.source != 'Metacritic',
                  style: AppText.quote.copyWith(color: scheme.onSurface),
                ),
                const SizedBox(height: 4),
                Text(
                  '평론 한줄 · $source',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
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
          if (i > 0) const Divider(height: 25),
          _ReviewTile(review: visible[i], index: i),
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
    final scheme = context.cs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            for (var i = 0; i < links.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Semantics(
                  label: '${links[i].label}에서 검색 결과 열기',
                  excludeSemantics: true,
                  child: OutlinedButton.icon(
                    key: Key('kr_link_${links[i].id}'),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final opened = await ref.read(externalUrlLauncherProvider)(links[i].uri);
                      if (!opened) {
                        messenger.showSnackBar(const SnackBar(content: Text('링크를 열지 못했습니다.')));
                      }
                    },
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.open_in_new),
                    label: Text(links[i].label, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '점수를 앱으로 가져오지 않고, 누르면 검색 결과가 브라우저에서 열려요.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
            color: scheme.onSurfaceVariant,
          ),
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
    final scheme = context.cs;
    final rating = review.rating;
    final content = review.content.length > 400
        ? '${review.content.substring(0, 400).trim()}…'
        : review.content;
    final initial = review.author.isEmpty ? '?' : String.fromCharCode(review.author.runes.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            CircleAvatar(
              radius: 16,
              backgroundColor: scheme.primaryContainer,
              child: Text(
                initial.toUpperCase(),
                style: AppText.meta.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    review.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.meta.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (rating != null)
                    Semantics(
                      label: '별점 ${rating.toStringAsFixed(1)} / 10',
                      excludeSemantics: true,
                      // TMDB 리뷰 점수는 10점 만점이라 별 5개로 바꿔서 보여 줍니다.
                      child: StarRow(value: (rating / 2).clamp(0, 5).toDouble(), size: 13),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TranslatableText(
          text: content,
          section: 'review_$index',
          style: AppText.reviewBody.copyWith(color: scheme.onSurface),
        ),
      ],
    );
  }
}

// ── 어디서 볼까 ──────────────────────────────────────────────

class _OfferEntry {
  const _OfferEntry(this.offer, this.mine);

  final WatchOffer offer;
  final bool mine;

  String get typeLabel => switch (offer.type) {
    WatchOfferType.flatrate => '구독',
    WatchOfferType.rent => '대여',
    WatchOfferType.buy => '구매',
  };
}

class _WatchSection extends ConsumerStatefulWidget {
  const _WatchSection({required this.movie});

  final MovieDetail movie;

  @override
  ConsumerState<_WatchSection> createState() => _WatchSectionState();
}

class _WatchSectionState extends ConsumerState<_WatchSection> {
  static const int _initialCount = 3;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final scheme = context.cs;
    final opener = externalWatchOpener();
    final mineIds = ref.watch(filterViewModelProvider).asData?.value.providerIds ?? const <int>[];
    final entries = <_OfferEntry>[
      for (final offer in <WatchOffer>[...movie.flatrate, ...movie.rent, ...movie.buy])
        _OfferEntry(offer, offer.providerId != null && mineIds.contains(offer.providerId)),
    ];
    // 내 OTT를 맨 위로(순서는 유지).
    final sorted = <_OfferEntry>[
      ...entries.where((_OfferEntry e) => e.mine),
      ...entries.where((_OfferEntry e) => !e.mine),
    ];
    final visible = _expanded ? sorted : sorted.take(_initialCount).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(
          '어디서 볼까',
          trailing: entries.any((_OfferEntry e) => e.mine)
              ? Text(
                  '내 OTT 우선',
                  style: AppText.meta.copyWith(fontSize: 12, color: scheme.onSurfaceVariant),
                )
              : null,
        ),
        if (sorted.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '한국에서 제공 중인 정보를 찾지 못했습니다.',
              style: AppText.meta.copyWith(color: scheme.onSurfaceVariant),
            ),
          )
        else
          for (var i = 0; i < visible.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AppSpacing.x2),
            _OfferTile(
              entry: visible[i],
              movieTitle: movie.title,
              tmdbWatchLink: movie.justWatchLink,
              opener: opener,
            ),
          ],
        if (!_expanded && sorted.length > _initialCount)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('watch_more'),
              onPressed: () => setState(() => _expanded = true),
              child: Text('${sorted.length - _initialCount}개 더 보기'),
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
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: JustWatchAttribution(
            key: const Key('justwatch_attribution'),
            link: movie.justWatchLink,
          ),
        ),
      ],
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

/// OTT 타일: 로고 36 + 이름(+ "내 OTT" 태그) + 구독/대여/구매, 오른쪽에 "바로가기 ↗".
class _OfferTile extends StatelessWidget {
  const _OfferTile({
    required this.entry,
    required this.movieTitle,
    required this.tmdbWatchLink,
    required this.opener,
  });

  final _OfferEntry entry;
  final String movieTitle;
  final String? tmdbWatchLink;
  final WatchLinkOpener opener;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final offer = entry.offer;
    final logo = offer.logoUrl;
    return Material(
      color: scheme.surfaceContainerHigh,
      borderRadius: AppRadius.lgAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            child: Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: logo == null
                        ? _Letter(name: offer.providerName)
                        : Image.network(
                            logo,
                            fit: BoxFit.cover,
                            errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                                _Letter(name: offer.providerName),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              offer.providerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.meta.copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          if (entry.mine) ...<Widget>[
                            const SizedBox(width: 6),
                            DecoratedBox(
                              key: const Key('my_ott_tag'),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(AppRadius.xs + 2),
                              ),
                              child: SizedBox(
                                height: 18,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: Center(
                                    child: Text(
                                      '✓ 내 OTT',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        height: 1,
                                        color: scheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        entry.typeLabel,
                        style: AppText.meta.copyWith(fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '바로가기',
                  style: AppText.meta.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.open_in_new, size: 14, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await opener.open(
      providerId: entry.offer.providerId,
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
    final scheme = context.cs;
    final letter = name.isEmpty ? '?' : String.fromCharCode(name.runes.first);
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: Text(
          letter,
          style: TextStyle(fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
