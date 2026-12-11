import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 화면 아래에 떠 있는 "뽑기" 버튼(알약 모양).
///
/// - [extended]가 true면 아이콘과 "뽑기" 글자, false면 아이콘만 있는 동그란 버튼입니다.
///   홈 화면이 스크롤을 내리면 접고, 올리거나 맨 위에 있으면 펼칩니다.
/// - 쉬는 동안 은은하게 빛나는 효과가 [pulseCycles]번 재생되고 멈춥니다(배터리와 테스트를 위해
///   무한 반복하지 않습니다). 새 영화가 나오면([pulseTrigger] 변경) 다시 재생합니다.
///   시스템의 "애니메이션 줄이기"가 켜져 있으면 재생하지 않습니다.
/// - [busy]면 스피너와 "뽑는 중", [enabled]가 false면 흐리게 보이고 눌리지 않습니다.
class DrawButton extends StatefulWidget {
  const DrawButton({
    super.key,
    required this.onPressed,
    required this.extended,
    required this.busy,
    required this.enabled,
    this.pulseTrigger,
    this.pulseCycles = 3,
  });

  final VoidCallback onPressed;
  final bool extended;
  final bool busy;
  final bool enabled;
  final Object? pulseTrigger;
  final int pulseCycles;

  static const Color gradientStart = Color(0xFF4F46E5);
  static const Color gradientEnd = Color(0xFF9333EA);
  static const double height = 56;

  @override
  State<DrawButton> createState() => _DrawButtonState();
}

class _DrawButtonState extends State<DrawButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  int _cycle = 0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _pulse.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed && mounted) {
        _cycle += 1;
        if (_cycle < widget.pulseCycles && widget.enabled && !widget.busy) {
          _pulse.forward(from: 0);
        }
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_cycle == 0 && !_pulse.isAnimating) {
      _startPulse();
    }
  }

  @override
  void didUpdateWidget(covariant DrawButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final becameIdle = (widget.enabled && !widget.busy) && !(oldWidget.enabled && !oldWidget.busy);
    if (widget.pulseTrigger != oldWidget.pulseTrigger || becameIdle) {
      _startPulse();
    }
  }

  void _startPulse() {
    if (_reduceMotion || !widget.enabled || widget.busy || widget.pulseCycles <= 0) {
      return;
    }
    _cycle = 0;
    _pulse.forward(from: 0);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clickable = widget.enabled && !widget.busy;
    final label = widget.busy ? '뽑는 중' : '뽑기';
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 24,
          height: 24,
          child: widget.busy
              ? const Padding(
                  padding: EdgeInsets.all(1),
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                )
              : const Icon(Icons.auto_awesome, color: Colors.white, size: 24),
        ),
        if (widget.extended) ...<Widget>[
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ],
    );
    return Semantics(
      button: true,
      enabled: clickable,
      label: label,
      excludeSemantics: true,
      onTap: clickable ? widget.onPressed : null,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (BuildContext context, Widget? child) {
          final glow = _pulse.isAnimating ? math.sin(_pulse.value * math.pi) : 0.0;
          return Opacity(
            opacity: widget.enabled || widget.busy ? 1 : 0.55,
            child: Transform.scale(
              scale: 1 + 0.035 * glow,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(DrawButton.height / 2),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: DrawButton.gradientEnd.withValues(alpha: 0.30 + 0.25 * glow),
                      blurRadius: 14 + 12 * glow,
                      spreadRadius: 2 * glow,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          );
        },
        child: Material(
          key: const Key('recommend_button'),
          type: MaterialType.transparency,
          child: Ink(
            height: DrawButton.height,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[DrawButton.gradientStart, DrawButton.gradientEnd],
              ),
              borderRadius: BorderRadius.circular(DrawButton.height / 2),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(DrawButton.height / 2),
              onTap: clickable
                  ? () {
                      HapticFeedback.selectionClick();
                      widget.onPressed();
                    }
                  : null,
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.center,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: DrawButton.height),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: widget.extended ? 22 : 16),
                    child: Center(widthFactor: 1, child: content),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
