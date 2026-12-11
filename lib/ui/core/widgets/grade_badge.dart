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

Future<void> showGradeExplanation(BuildContext context, MovieGrade grade) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      final theme = Theme.of(context);
      return AlertDialog(
        key: const Key('grade_explanation'),
        title: Text('${grade.tier.label} 등급 · 종합 ${formatScore(grade.score)}점'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final component in grade.components)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${component.source}  ${component.raw} → ${formatScore(component.score)}점',
                ),
              ),
            const SizedBox(height: 8),
            Text(
              '있는 평점만 100점 만점으로 바꿔 같은 비중으로 평균합니다. '
              'IMDb·TMDB는 ×10, Rotten Tomatoes는 %, Metacritic은 그대로입니다.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              'SSR 85점 이상 · SR 75점 이상 · R 65점 이상 · N 65점 미만',
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('확인')),
        ],
      );
    },
  );
}
