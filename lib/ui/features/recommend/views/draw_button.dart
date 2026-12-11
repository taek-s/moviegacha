import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/theme_extensions.dart';

/// 화면 아래에 떠 있는 "뽑기" 버튼(알약 모양, 인디고→보라 그라데이션).
///
/// 디자인 시스템 6.3절의 상태를 따릅니다.
/// - 기본 136×56, 뽑는 중 156×56(스피너 + "뽑는 중…"), 축소 56×56 원형(아이콘만), 비활성은 회색 단색.
/// - 누르는 동안 scale 0.96(90ms)과 눌림 그라데이션, 글로우는 절반으로 줄어듭니다.
/// - 쉬는 동안 은은하게 빛나는 효과가 [pulseCycles]번 재생되고 멈춥니다(배터리와 테스트를 위해
///   무한 반복하지 않습니다). 새 영화가 나오면([pulseTrigger] 변경) 다시 재생합니다.
///   시스템의 "애니메이션 줄이기"가 켜져 있으면 재생하지 않습니다.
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

  /// false면 56×56 원형(아이콘만). 홈 화면이 스크롤을 내리면 접고 올리면 펼칩니다.
  final bool extended;
  final bool busy;

  /// false면 회색으로 흐려지고 눌리지 않습니다(필터를 불러오는 중).
  final bool enabled;
  final Object? pulseTrigger;
  final int pulseCycles;

  static const double height = AppSpacing.fabHeight;
  static const double idleWidth = 136;
  static const double busyWidth = 156;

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
  bool _down = false;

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

  void _setDown(bool value) {
    if (_down != value) {
      setState(() => _down = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.cs;
    final colors = context.fabColors;
    final clickable = widget.enabled && !widget.busy;
    final disabled = !widget.enabled && !widget.busy;
    final foreground = disabled ? scheme.onSurface.withValues(alpha: 0.38) : colors.foreground;
    final width = !widget.extended
        ? DrawButton.height
        : (widget.busy ? DrawButton.busyWidth : DrawButton.idleWidth);
    final icon = widget.busy
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: foreground,
              backgroundColor: foreground.withValues(alpha: 0.3),
            ),
          )
        : Icon(Icons.auto_awesome, size: widget.extended ? 22 : 24, color: foreground);
    final label = widget.busy ? '뽑는 중…' : '뽑기';

    return Semantics(
      button: true,
      enabled: clickable,
      label: widget.busy ? '영화를 뽑는 중' : '영화 뽑기',
      excludeSemantics: true,
      onTap: clickable ? widget.onPressed : null,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (BuildContext context, Widget? child) {
          final glow = _pulse.isAnimating ? math.sin(_pulse.value * math.pi) : 0.0;
          return Transform.scale(
            scale: (_down ? 0.96 : 1) * (1 + 0.035 * glow),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.sheet),
                boxShadow: disabled
                    ? null
                    : AppElevation.fab(
                        colors.glow.withValues(alpha: (colors.glow.a + 0.2 * glow).clamp(0, 1)),
                        pressed: _down,
                      ),
              ),
              child: child,
            ),
          );
        },
        child: GestureDetector(
          key: const Key('recommend_button'),
          behavior: HitTestBehavior.opaque,
          onTapDown: clickable ? (_) => _setDown(true) : null,
          onTapUp: clickable ? (_) => _setDown(false) : null,
          onTapCancel: clickable ? () => _setDown(false) : null,
          onTap: clickable
              ? () {
                  HapticFeedback.selectionClick();
                  widget.onPressed();
                }
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: width,
            height: DrawButton.height,
            decoration: BoxDecoration(
              gradient: disabled ? null : (_down ? colors.pressedGradient : colors.gradient),
              color: disabled ? scheme.surfaceContainerHighest : null,
              borderRadius: BorderRadius.circular(AppRadius.sheet),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: widget.extended
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          icon,
                          const SizedBox(width: AppSpacing.x2),
                          Text(label, style: AppText.fabLabel.copyWith(color: foreground)),
                        ],
                      )
                    : icon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
