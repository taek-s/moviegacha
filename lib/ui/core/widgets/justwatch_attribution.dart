import 'package:material_ui/material_ui.dart';

import '../../../core/config/attributions.dart';
import '../theme/app_text.dart';
import '../theme/theme_extensions.dart';

/// "시청 정보 제공 JustWatch". TMDB 시청 제공처 데이터를 쓰는 화면에는 이 표기를 꼭 둡니다.
class JustWatchAttribution extends StatelessWidget {
  const JustWatchAttribution({super.key, this.link});

  final String? link;

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final muted = AppText.meta.copyWith(
      fontSize: 11,
      height: 1.4,
      color: scheme.onSurfaceVariant,
    );
    return Text.rich(
      TextSpan(
        style: muted,
        children: <InlineSpan>[
          const TextSpan(text: '시청 정보 제공 '),
          TextSpan(
            text: justWatchAttributionLabel,
            style: muted.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface),
          ),
          if (link != null && link!.isNotEmpty) TextSpan(text: '\n$link'),
        ],
      ),
      textAlign: TextAlign.right,
    );
  }
}
