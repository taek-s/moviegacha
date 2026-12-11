import 'package:material_ui/material_ui.dart';

import '../../../domain/grading/movie_grade.dart';
import '../theme/app_text.dart';
import '../theme/app_tokens.dart';
import '../theme/theme_extensions.dart';

const List<FontFeature> tabularFigures = <FontFeature>[FontFeature.tabularFigures()];

enum GradeBadgeSize { sm, md, lg }

/// 등급 배지. 등급별 포일 그라데이션 + 같은 계열의 밝은 1dp 테두리(검은 테두리 없음).
///
/// 크기: lg 36 · md 28 · sm 24. "등급 | 점수" 형태이고 [score]가 없으면 등급만 보입니다.
/// [onTap]이 있으면 눌러서 점수 계산 방법을 볼 수 있습니다. SSR만 대각선 반짝임이 있습니다.
class GradeBadge extends StatelessWidget {
  const GradeBadge({
    super.key,
    required this.tier,
    this.score,
    this.size = GradeBadgeSize.md,
    this.onTap,
  });

  /// [MovieGrade]에서 바로 만듭니다.
  GradeBadge.fromGrade(
    MovieGrade grade, {
    super.key,
    this.size = GradeBadgeSize.md,
    this.onTap,
  }) : tier = grade.tier,
       score = grade.score;

  final GradeTier tier;
  final double? score;
  final GradeBadgeSize size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = context.grades.of(tier);
    final (double height, double fontSize, double padding) = switch (size) {
      GradeBadgeSize.sm => (24.0, 11.0, 8.0),
      GradeBadgeSize.md => (28.0, 12.5, 10.0),
      GradeBadgeSize.lg => (36.0, 15.0, 12.0),
    };
    final textStyle = AppText.gradeBadge.copyWith(fontSize: fontSize, color: style.foreground);
    final value = score;
    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(tier.label, style: textStyle),
        if (value != null) ...<Widget>[
          const SizedBox(width: 7),
          Container(width: 1, height: 12, color: style.foreground.withValues(alpha: 0.35)),
          const SizedBox(width: 7),
          Text(
            formatScore(value),
            style: textStyle.copyWith(fontFeatures: tabularFigures),
          ),
        ],
      ],
    );
    if (style.hasShine) {
      content = Stack(
        alignment: Alignment.center,
        children: <Widget>[
          content,
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: const Alignment(-0.6, -1),
                    end: const Alignment(0.2, 1),
                    colors: <Color>[
                      Colors.transparent,
                      Colors.white.withValues(alpha: 0.28),
                      Colors.transparent,
                    ],
                    stops: const <double>[0.30, 0.45, 0.60],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    final badge = DecoratedBox(
      decoration: BoxDecoration(
        gradient: style.gradient,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: style.border),
        boxShadow: AppElevation.badgeGlow(style),
      ),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: ClipRRect(
            borderRadius: AppRadius.smAll,
            child: Center(widthFactor: 1, child: content),
          ),
        ),
      ),
    );
    return Semantics(
      button: onTap != null,
      label: value == null ? '등급 ${tier.label}' : '등급 ${tier.label}, 종합 점수 ${formatScore(value)}점',
      excludeSemantics: true,
      onTap: onTap,
      child: onTap == null
          ? badge
          : GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: badge),
    );
  }
}

/// 87.0 → "87", 91.34 → "91.3"
String formatScore(double value) {
  final rounded = (value * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toInt().toString()
      : rounded.toStringAsFixed(1);
}

String _votes(int votes) {
  final text = votes.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(text[i]);
  }
  return buffer.toString();
}

/// 등급 계산 내역. 출처별 원래 점수 → 보정 점수, 출처 수 상한, 평가 부족 여부와 계산 방법을 보여 줍니다.
Future<void> showGradeExplanation(BuildContext context, MovieGrade grade) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      final theme = Theme.of(context);
      final small = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
      return AlertDialog(
        key: const Key('grade_explanation'),
        title: Text('${grade.tier.label} 등급 · 종합 ${formatScore(grade.score)}점'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final c in grade.components)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text.rich(
                    TextSpan(
                      children: <InlineSpan>[
                        TextSpan(
                          text: '${c.source}  ${c.raw}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (c.votes != null)
                          TextSpan(text: ' (${_votes(c.votes!)}표)', style: small),
                        TextSpan(
                          text: formatScore(c.score) == formatScore(c.adjusted)
                              ? '  → ${formatScore(c.adjusted)}'
                              : '  → ${formatScore(c.score)} → 보정 ${formatScore(c.adjusted)}',
                        ),
                      ],
                    ),
                  ),
                ),
              if (grade.capped)
                Padding(
                  key: const Key('grade_capped_note'),
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '점수로는 ${grade.uncappedTier!.label}이지만 평점 출처가 ${grade.components.length}개뿐이라 '
                    '${grade.tier.label}까지만 줍니다.',
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              if (grade.lowConfidence)
                Padding(
                  key: const Key('grade_low_confidence_note'),
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '평가 부족: 평점 출처가 하나뿐이거나 사용자 표가 적어 등급을 믿기 어렵습니다.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                '계산 방법\n'
                '1. 평점을 100점 만점으로 바꿉니다(IMDb·TMDB ×10, Rotten Tomatoes %, Metacritic 그대로).\n'
                '2. 표가 적은 평점은 플랫폼 평균 쪽으로 당깁니다(베이지안 평균). '
                'TMDB는 300표, IMDb는 3,000표를 평균값으로 더한 것처럼 계산하고, '
                '평론 점수(RT·Metacritic)는 리뷰 수를 몰라 75%만 반영합니다.\n'
                '3. 보정한 점수를 평균합니다.\n'
                '4. 출처가 1개면 최대 R, 2개면 최대 SR이고, SSR은 3개 이상일 때만 나옵니다.',
                style: small,
              ),
              const SizedBox(height: 8),
              Text(
                'SSR 85점 이상 · SR 75점 이상 · R 65점 이상 · N 65점 미만',
                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('확인')),
        ],
      );
    },
  );
}
