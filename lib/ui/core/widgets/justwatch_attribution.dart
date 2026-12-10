import 'package:material_ui/material_ui.dart';

import '../../../core/config/attributions.dart';

class JustWatchAttribution extends StatelessWidget {
  const JustWatchAttribution({super.key, this.link});

  final String? link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.4,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.live_tv_outlined, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: muted,
              children: <InlineSpan>[
                const TextSpan(text: '시청 정보 제공 '),
                TextSpan(
                  text: justWatchAttributionLabel,
                  style: muted?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (link != null && link!.isNotEmpty) TextSpan(text: '\n$link'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
