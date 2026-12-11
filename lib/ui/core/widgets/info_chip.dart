import 'package:material_ui/material_ui.dart';

import '../theme/app_text.dart';
import '../theme/app_tokens.dart';
import '../theme/theme_extensions.dart';

/// 정보 칩(탭 불가, 둥근 사각 r8, 높이 28). 눌러야 하는 필터 칩(알약)과 모양으로 구분합니다.
class InfoChip extends StatelessWidget {
  const InfoChip(this.label, {super.key, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    return DecoratedBox(
      decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: AppRadius.smAll),
      child: SizedBox(
        height: 28,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x3 - 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 14, color: scheme.onSurfaceVariant),
                const SizedBox(width: 4),
              ],
              Text(label, style: AppText.tagChipLabel.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
