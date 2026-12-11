import 'package:material_ui/material_ui.dart';

import '../../../domain/grading/movie_grade.dart';

/// 등급별 색.
Color gradeColor(GradeTier tier) {
  switch (tier) {
    case GradeTier.ssr:
      return const Color(0xFFF5B301);
    case GradeTier.sr:
      return const Color(0xFFA855F7);
    case GradeTier.r:
      return const Color(0xFF3B82F6);
    case GradeTier.n:
      return const Color(0xFF9CA3AF);
  }
}

/// 결과 카드의 등급 배지. 누르면 점수 계산 방법을 보여 줍니다.
class GradeBadge extends StatelessWidget {
  const GradeBadge({super.key, required this.grade, this.compact = false});

  final MovieGrade grade;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = gradeColor(grade.tier);
    final label = compact ? grade.tier.label : '${grade.tier.label}  ${_score(grade.score)}';
    return Semantics(
      button: !compact,
      label: '등급 ${grade.tier.label}, 종합 점수 ${_score(grade.score)}점',
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(compact ? 8 : 12),
        elevation: compact ? 0 : 3,
        child: InkWell(
          borderRadius: BorderRadius.circular(compact ? 8 : 12),
          onTap: compact ? null : () => showGradeExplanation(context, grade),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 12, vertical: compact ? 2 : 6),
            child: Text(
              label,
              style: TextStyle(
                color: grade.tier == GradeTier.ssr ? const Color(0xFF3B2600) : Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: compact ? 12 : 16,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 작은 등급 배지. 아카이브처럼 [MovieGrade] 없이 라벨만 있을 때.
class TierChip extends StatelessWidget {
  const TierChip({super.key, required this.tier});

  final GradeTier tier;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: gradeColor(tier), borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          tier.label,
          style: TextStyle(
            color: tier == GradeTier.ssr ? const Color(0xFF3B2600) : Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

Future<void> showGradeExplanation(BuildContext context, MovieGrade grade) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      final theme = Theme.of(context);
      return AlertDialog(
        key: const Key('grade_explanation'),
        title: Text('${grade.tier.label} 등급 · 종합 ${_score(grade.score)}점'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final component in grade.components)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${component.source}  ${component.raw} → ${_score(component.score)}점'),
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

String _score(double value) {
  final rounded = (value * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toInt().toString()
      : rounded.toStringAsFixed(1);
}
