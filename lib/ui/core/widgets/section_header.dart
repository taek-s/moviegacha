import 'package:material_ui/material_ui.dart';

import '../theme/app_text.dart';
import '../theme/app_tokens.dart';
import '../theme/theme_extensions.dart';

/// 섹션 헤더: 4×16dp 세로 막대(primary→secondary) + 제목 17/700 + 오른쪽 보조 정보.
/// 위 24, 아래 12 간격이 기본입니다. 화면 맨 위처럼 위 간격이 필요 없으면 [topGap]을 줄입니다.
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.trailing,
    this.topGap = AppSpacing.sectionGap,
    this.bottomGap = AppSpacing.sectionHeaderGap,
  });

  final String title;
  final Widget? trailing;
  final double topGap;
  final double bottomGap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    return Padding(
      padding: EdgeInsets.only(top: topGap, bottom: bottomGap),
      child: Row(
        children: <Widget>[
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[scheme.primary, scheme.secondary],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: AppText.sectionHeader.copyWith(color: scheme.onSurface)),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
