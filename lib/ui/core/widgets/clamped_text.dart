import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// 긴 글을 [collapsedLines]줄로 접고 "더보기"/"접기" 버튼을 붙입니다.
///
/// - 접힌 상태에서는 문단을 공백으로 이어서 말줄임표(…)로 끝냅니다. 페이드 그라데이션은 쓰지 않습니다.
/// - 펼치면 문단 구분(빈 줄)을 되살리고 문단 사이를 10dp 띄웁니다(180ms, easeOutCubic).
/// - [collapsedLines]를 넘지 않으면 "더보기"는 숨깁니다.
class ClampedText extends StatefulWidget {
  const ClampedText(
    this.text, {
    super.key,
    required this.style,
    this.collapsedLines = 5,
    this.toggleKey,
  });

  final String text;
  final TextStyle? style;
  final int collapsedLines;
  final Key? toggleKey;

  @override
  State<ClampedText> createState() => _ClampedTextState();
}

class _ClampedTextState extends State<ClampedText> {
  bool _expanded = false;

  @override
  void didUpdateWidget(covariant ClampedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 다른 글(예: 원문 ↔ 번역문)로 바뀌면 접힌 상태로 돌아갑니다.
    if (oldWidget.text != widget.text && _expanded) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final flat = widget.text.replaceAll(RegExp(r'\s*\n\s*\n\s*'), ' ').replaceAll('\n', ' ');
        final painter = TextPainter(
          text: TextSpan(text: flat, style: style),
          maxLines: widget.collapsedLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();

        final Widget body;
        if (_expanded || !overflows) {
          final paragraphs = widget.text.split(RegExp(r'\n\s*\n'));
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var i = 0; i < paragraphs.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: AppSpacing.x2 + 2),
                Text(paragraphs[i], style: style),
              ],
            ],
          );
        } else {
          body = Text(
            flat,
            key: const Key('clamped_collapsed'),
            style: style,
            maxLines: widget.collapsedLines,
            overflow: TextOverflow.ellipsis,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: SizedBox(width: double.infinity, child: body),
            ),
            if (overflows)
              TextButton.icon(
                key: widget.toggleKey,
                onPressed: () => setState(() => _expanded = !_expanded),
                icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more, size: 18),
                iconAlignment: IconAlignment.end,
                label: Text(_expanded ? '접기' : '더보기'),
              ),
          ],
        );
      },
    );
  }
}
