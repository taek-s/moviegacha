import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/translation/translation_service.dart';
import '../../app_providers.dart';
import 'clamped_text.dart';

/// 영어 글을 자동으로(설정에 따라) 한국어로 번역해 보여 주는 텍스트.
///
/// - 글에 이미 한글이 충분하면 번역하지 않고 그대로 보여 줍니다.
/// - 자동 번역이 켜져 있으면 처음 화면에 나올 때 번역을 요청하고, 그동안 원문을 보여 줍니다.
/// - 번역문 아래에 "자동 번역" 표시와 "원문 보기"/"번역 보기" 토글이 붙습니다.
/// - 번역에 실패하면(한도 초과, 네트워크, 서버 오류) 원문을 그대로 두고 이유와 "다시 시도"를 보여 줍니다.
/// - 자동 번역이 꺼져 있으면 원문과 "번역 보기" 버튼만 보이고, 누를 때 번역합니다.
class TranslatableText extends ConsumerStatefulWidget {
  const TranslatableText({
    super.key,
    required this.text,
    required this.section,
    this.style,
    this.translate = true,
    this.collapsedLines,
  });

  final String text;

  /// false면 번역 대상에서 뺍니다(점수 문구처럼 번역할 필요가 없는 글).
  final bool translate;

  /// 값이 있으면 그 줄 수까지만 보이고 "더보기"로 펼칩니다(줄거리).
  final int? collapsedLines;

  /// 테스트와 접근성 키에 쓰는 구역 이름(overview, tagline, review_0 ...)
  final String section;
  final TextStyle? style;

  @override
  ConsumerState<TranslatableText> createState() => _TranslatableTextState();
}

enum _Phase { idle, loading, done, failed }

class _TranslatableTextState extends ConsumerState<TranslatableText> {
  _Phase _phase = _Phase.idle;
  String? _translated;
  TranslationFailure? _failure;

  /// 사용자가 이 구역에서 직접 고른 보기. null이면 자동 번역 설정을 따릅니다.
  bool? _wantTranslated;
  int _generation = 0;

  bool get _translatable => widget.translate && needsKoreanTranslation(widget.text);

  bool _auto() => ref.read(autoTranslateProvider).asData?.value ?? false;

  bool get _showTranslated => _wantTranslated ?? _auto();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStart());
  }

  @override
  void didUpdateWidget(covariant TranslatableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _generation += 1;
      _phase = _Phase.idle;
      _translated = null;
      _failure = null;
      _wantTranslated = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStart());
    }
  }

  void _maybeStart() {
    if (!mounted || !_translatable || _phase != _Phase.idle || !_showTranslated) {
      return;
    }
    _start();
  }

  Future<void> _start() async {
    final generation = ++_generation;
    setState(() {
      _phase = _Phase.loading;
      _failure = null;
    });
    try {
      final result = await ref.read(translationServiceProvider).translate(widget.text);
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _translated = result;
        _phase = _Phase.done;
      });
    } on TranslationException catch (error) {
      _fail(generation, error.failure);
    } on Object {
      _fail(generation, TranslationFailure.unavailable);
    }
  }

  void _fail(int generation, TranslationFailure failure) {
    if (!mounted || generation != _generation) {
      return;
    }
    setState(() {
      _phase = _Phase.failed;
      _failure = failure;
    });
  }

  void _toggle() {
    final next = !_showTranslated;
    setState(() => _wantTranslated = next);
    if (next && (_phase == _Phase.idle || _phase == _Phase.failed)) {
      _start();
    }
  }

  @override
  Widget build(BuildContext context) {
    // 설정이 나중에 켜지거나 늦게 읽혀도 따라갑니다.
    ref.listen<AsyncValue<bool>>(autoTranslateProvider, (_, AsyncValue<bool> next) {
      if (next.asData?.value == true && _wantTranslated == null) {
        _maybeStart();
      }
    });
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    if (!_translatable) {
      return _body(widget.text, null);
    }
    final translated = _phase == _Phase.done ? _translated : null;
    final showing = _showTranslated && translated != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _body(showing ? translated : widget.text, Key('${widget.section}_text')),
        const SizedBox(height: 2),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: <Widget>[
            if (_phase == _Phase.loading && _showTranslated)
              Row(
                key: Key('${widget.section}_loading'),
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 1.6),
                  ),
                  const SizedBox(width: 6),
                  Text('번역 중…', style: small),
                ],
              ),
            if (showing)
              DecoratedBox(
                key: Key('${widget.section}_label'),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  child: Text(
                    '자동 번역',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
            if (_phase == _Phase.failed && _showTranslated)
              Text(_failure?.messageKo ?? '', key: Key('${widget.section}_error'), style: small),
            if (_phase != _Phase.loading || !_showTranslated) _button(small),
          ],
        ),
      ],
    );
  }

  Widget _body(String text, Key? key) {
    final lines = widget.collapsedLines;
    if (lines == null) {
      return Text(text, key: key, style: widget.style);
    }
    return ClampedText(
      text,
      key: key,
      style: widget.style,
      collapsedLines: lines,
      toggleKey: Key('${widget.section}_more'),
    );
  }

  Widget _button(TextStyle? small) {
    final String label;
    if (_phase == _Phase.failed && _showTranslated) {
      label = '다시 시도';
    } else {
      label = _showTranslated ? '원문 보기' : '번역 보기';
    }
    return InkWell(
      key: Key('${widget.section}_toggle'),
      onTap: _phase == _Phase.failed && _showTranslated ? _start : _toggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          label,
          style: small?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
