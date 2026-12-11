import 'package:material_ui/material_ui.dart';

import '../../../domain/grading/movie_grade.dart';
import '../theme/app_tokens.dart';
import '../theme/theme_extensions.dart';

/// 결과 카드의 등급 프레임: 그라데이션 테두리(SSR·SR 1.5dp, R 1dp)와 바깥 글로우.
/// N 등급은 일반 카드와 같은 1dp `outlineVariant` 테두리에 그림자만 있습니다.
/// [tier]가 null(등급 없음)이어도 N과 같게 그립니다.
class GradeCardFrame extends StatelessWidget {
  const GradeCardFrame({super.key, required this.tier, required this.child});

  final GradeTier? tier;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final style = context.grades.of(tier ?? GradeTier.n);
    final plain = tier == null || tier == GradeTier.n;
    final outerRadius = AppRadius.xl + style.frameWidth;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(outerRadius),
        boxShadow: plain
            ? AppElevation.card(Theme.of(context).brightness)
            : AppElevation.gradeGlow(style),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(outerRadius),
          gradient: plain ? null : style.frameGradient,
          color: plain ? scheme.outlineVariant : null,
        ),
        child: Padding(
          padding: EdgeInsets.all(style.frameWidth),
          child: ClipRRect(borderRadius: AppRadius.xlAll, child: child),
        ),
      ),
    );
  }
}
