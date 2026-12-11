import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/grading/movie_grade.dart';
import '../../../core/theme/theme_extensions.dart';

/// 등급에 따라 카드가 나타날 때의 연출.
///
/// - SSR: 금색 광채, 터지는 입자, 흔들림, 강한 진동
/// - SR: 보라색 광채, 적은 입자, 약한 진동
/// - R: 파란색 빛줄기(shimmer)
/// - N(또는 등급 없음): 효과 없음
///
/// 애니메이션은 한 번만 돌고 끝납니다. 시스템의 "애니메이션 줄이기"가 켜져 있으면
/// 움직임 없이 테두리 광채만 남깁니다.
class GradeReveal extends StatefulWidget {
  const GradeReveal({
    super.key,
    required this.tier,
    required this.revealId,
    required this.borderRadius,
    required this.child,
    this.enabled = true,
  });

  final GradeTier? tier;

  /// 바뀌면 연출을 다시 재생합니다(영화 id).
  final Object revealId;
  final double borderRadius;
  final Widget child;

  /// false인 동안은 연출을 시작하지 않고 기다립니다. 카드가 스크롤로 맨 위에 올라온 뒤 true로 바꿉니다.
  final bool enabled;

  @override
  State<GradeReveal> createState() => _GradeRevealState();
}

class _GradeRevealState extends State<GradeReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _reduceMotion = false;
  bool _started = false;
  bool _pending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_started) {
      _started = true;
      _play();
    }
  }

  @override
  void didUpdateWidget(covariant GradeReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revealId != widget.revealId || oldWidget.tier != widget.tier) {
      _pending = false;
      _play();
    } else if (_pending && widget.enabled) {
      _play();
    }
  }

  void _play() {
    if (!widget.enabled) {
      // 아직 스크롤 중이거나 화면 밖입니다. 켜질 때까지 정지 상태로 기다립니다.
      _pending = true;
      _controller.value = 1;
      return;
    }
    _pending = false;
    final tier = widget.tier;
    final duration = _durationFor(tier);
    if (_reduceMotion || duration == Duration.zero) {
      _controller.value = 1;
      return;
    }
    _controller
      ..duration = duration
      ..forward(from: 0);
    if (tier == GradeTier.ssr) {
      HapticFeedback.heavyImpact();
    } else if (tier == GradeTier.sr) {
      HapticFeedback.mediumImpact();
    }
  }

  Duration _durationFor(GradeTier? tier) {
    switch (tier) {
      case GradeTier.ssr:
        return const Duration(milliseconds: 1400);
      case GradeTier.sr:
        return const Duration(milliseconds: 1000);
      case GradeTier.r:
        return const Duration(milliseconds: 900);
      case GradeTier.n:
      case null:
        return Duration.zero;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tier = widget.tier;
    if (tier == null || tier == GradeTier.n) {
      return widget.child;
    }
    final style = context.grades.of(tier);
    // 파티클·빛줄기는 배지 테두리와 같은 밝은 계열, 글로우는 등급 글로우 색(테마 확장)을 씁니다.
    final color = style.border;
    final radius = BorderRadius.circular(widget.borderRadius);
    final seed = widget.revealId.hashCode;
    return AnimatedBuilder(
      animation: _controller,
      child: RepaintBoundary(child: widget.child),
      builder: (BuildContext context, Widget? child) {
        final t = _controller.value;
        final animating = _controller.isAnimating && !_reduceMotion;
        // 처음에 밝게 퍼졌다가 은은한 광채로 남습니다.
        final pulse = animating ? math.sin(t * math.pi) : 0.0;
        // 가만히 있을 때의 글로우는 GradeCardFrame이 그립니다. 여기서는 등장 순간의 번쩍임만 더합니다.
        final glow = tier == GradeTier.r ? 0.0 : pulse;
        var dx = 0.0;
        if (tier == GradeTier.ssr && animating && t < 0.45) {
          final local = t / 0.45;
          dx = math.sin(local * math.pi * 8) * 7 * (1 - local);
        }
        return Transform.translate(
          offset: Offset(dx, 0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: glow <= 0
                  ? null
                  : <BoxShadow>[
                      BoxShadow(
                        color: style.glow.withValues(
                          alpha: (style.glow.a * 1.3 * glow).clamp(0.0, 0.7),
                        ),
                        blurRadius: 10 + 26 * glow,
                        spreadRadius: 1 + 4 * glow,
                      ),
                    ],
            ),
            child: Stack(
              children: <Widget>[
                child!,
                if (animating && tier == GradeTier.r)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ClipRRect(
                        borderRadius: radius,
                        child: CustomPaint(
                          painter: _ShimmerPainter(progress: t, color: color),
                        ),
                      ),
                    ),
                  ),
                if (animating && (tier == GradeTier.ssr || tier == GradeTier.sr))
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _BurstPainter(
                          progress: t,
                          color: color,
                          count: tier == GradeTier.ssr ? 36 : 16,
                          seed: seed,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 카드를 대각선으로 훑고 지나가는 빛줄기.
class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final band = size.width * 0.5;
    final center = -band + (size.width + band * 2) * progress;
    final rect = Rect.fromLTWH(center - band, 0, band * 2, size.height);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          color.withValues(alpha: 0),
          color.withValues(alpha: 0.28),
          Colors.white.withValues(alpha: 0.32),
          color.withValues(alpha: 0.28),
          color.withValues(alpha: 0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _ShimmerPainter oldDelegate) => oldDelegate.progress != progress;
}

/// 포스터 가운데에서 바깥으로 터지는 입자.
class _BurstPainter extends CustomPainter {
  _BurstPainter({
    required this.progress,
    required this.color,
    required this.count,
    required this.seed,
  });

  final double progress;
  final Color color;
  final int count;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) {
      return;
    }
    final random = math.Random(seed);
    final origin = Offset(size.width / 2, math.min(140, size.height / 2));
    final eased = Curves.easeOutCubic.transform(progress);
    final fade = (1 - progress).clamp(0.0, 1.0);
    final paint = Paint();
    final reach = math.min(size.width, 420.0) * 0.75;
    for (var i = 0; i < count; i++) {
      final angle = random.nextDouble() * math.pi * 2;
      final distance = reach * (0.35 + random.nextDouble() * 0.65) * eased;
      final radius = 2.0 + random.nextDouble() * 3.5;
      final sparkle = i.isEven ? color : Colors.white;
      paint.color = sparkle.withValues(alpha: 0.9 * fade);
      canvas.drawCircle(
        origin + Offset(math.cos(angle) * distance, math.sin(angle) * distance),
        radius * (1 - progress * 0.5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) => oldDelegate.progress != progress;
}
