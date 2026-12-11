import 'package:material_ui/material_ui.dart';

import '../../../domain/models/movie_detail.dart';
import '../theme/app_text.dart';
import '../theme/app_tokens.dart';
import '../theme/theme_extensions.dart';
import 'grade_badge.dart' show tabularFigures;

enum RatingSource {
  tmdb('TMDB', 'TMDB'),
  imdb('IMDb', 'IMDb'),
  rottenTomatoes('Rotten Tomatoes', 'Rotten Tomatoes'),
  metacritic('Metacritic', 'Metacritic');

  const RatingSource(this.label, this.dataName);

  final String label;

  /// [RatingScore.source]에 들어 있는 이름
  final String dataName;
}

/// 점수 타일 하나: 출처 점 + 라벨, 큰 점수 숫자 + 단위, 아래 3dp 미터.
/// 값이 없으면([value]가 null) 점수 자리에 "—"를 보이고 미터는 숨깁니다.
class ScoreTile extends StatelessWidget {
  const ScoreTile({
    super.key,
    required this.source,
    required this.value,
    required this.max,
    required this.unit,
    this.height = 68,
  });

  final RatingSource source;
  final double? value; // 8.5, 99, 96 ...
  final double max; // 10, 100
  final String unit; // '/ 10', '%', '/ 100'
  final double height;

  Color _accent(BuildContext context) {
    final accents = context.ratingAccents;
    return switch (source) {
      RatingSource.tmdb => accents.tmdb,
      RatingSource.imdb => accents.imdb,
      RatingSource.rottenTomatoes => accents.rottenTomatoes,
      RatingSource.metacritic => accents.metacritic,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final accent = _accent(context);
    final number = value;
    final valueText = number == null
        ? '—'
        : (number == number.roundToDouble()
              ? number.toStringAsFixed(0)
              : number.toStringAsFixed(1));
    return Semantics(
      label: number == null ? '${source.label} 점수 없음' : '${source.label} $valueText$unit',
      excludeSemantics: true,
      child: DecoratedBox(
        key: Key('score_tile_${source.name}'),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: AppRadius.lgAll,
        ),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        source.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.scoreLabel.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(
                      valueText,
                      style: AppText.scoreNumber.copyWith(
                        color: number == null ? scheme.onSurfaceVariant : scheme.onSurface,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                    if (number != null) ...<Widget>[
                      const SizedBox(width: 3),
                      Text(
                        unit,
                        style: AppText.meta.copyWith(fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
                const Spacer(),
                if (number != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: SizedBox(
                      height: 3,
                      child: Stack(
                        children: <Widget>[
                          Positioned.fill(
                            child: ColoredBox(color: scheme.onSurface.withValues(alpha: 0.10)),
                          ),
                          FractionallySizedBox(
                            widthFactor: (number / max).clamp(0.0, 1.0),
                            heightFactor: 1,
                            child: ColoredBox(color: accent.withValues(alpha: 0.9)),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 2×2 고정 점수 그리드(TMDB, IMDb / Rotten Tomatoes, Metacritic). 칩 줄바꿈 대신 항상 같은 배치입니다.
/// 글자 크기가 커지면 타일 높이를 비례해서 늘리고(최대 1.3배), 1.3배를 넘으면 1열로 바꿉니다.
class ScoreGrid extends StatelessWidget {
  const ScoreGrid({super.key, required this.ratings});

  final List<RatingScore> ratings;

  static const double _baseHeight = 68;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final tileHeight = _baseHeight * scale.clamp(1.0, 1.3);
    final oneColumn = scale > 1.3;
    final tiles = <Widget>[
      for (final source in RatingSource.values)
        ScoreTile(
          source: source,
          value: parseRating(ratings, source)?.value,
          max: parseRating(ratings, source)?.max ?? 100,
          unit: parseRating(ratings, source)?.unit ?? '',
          height: tileHeight,
        ),
    ];
    if (oneColumn) {
      return Column(
        children: <Widget>[
          for (var i = 0; i < tiles.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AppSpacing.chipGap),
            tiles[i],
          ],
        ],
      );
    }
    return Column(
      children: <Widget>[
        for (var row = 0; row < 2; row++) ...<Widget>[
          if (row > 0) const SizedBox(height: AppSpacing.chipGap),
          Row(
            children: <Widget>[
              Expanded(child: tiles[row * 2]),
              const SizedBox(width: AppSpacing.chipGap),
              Expanded(child: tiles[row * 2 + 1]),
            ],
          ),
        ],
      ],
    );
  }
}

/// 점수 문구("8.5/10", "99%", "96/100")를 숫자·만점·단위로 나눈 값.
class ParsedRating {
  const ParsedRating(this.value, this.max, this.unit);

  final double value;
  final double max;
  final String unit;
}

ParsedRating? parseRating(List<RatingScore> ratings, RatingSource source) {
  for (final rating in ratings) {
    if (rating.source != source.dataName) {
      continue;
    }
    final text = rating.value.trim();
    final match = RegExp(r'^(\d+(?:\.\d+)?)\s*(%|/\s*(\d+(?:\.\d+)?))?$').firstMatch(text);
    if (match == null) {
      return null;
    }
    final value = double.parse(match.group(1)!);
    if (match.group(2) == '%') {
      return ParsedRating(value, 100, '%');
    }
    final maxText = match.group(3);
    final max = maxText == null
        ? (source == RatingSource.tmdb || source == RatingSource.imdb ? 10.0 : 100.0)
        : double.parse(maxText);
    final maxLabel = max == max.roundToDouble() ? max.toStringAsFixed(0) : max.toStringAsFixed(1);
    return ParsedRating(value, max, '/ $maxLabel');
  }
  return null;
}
