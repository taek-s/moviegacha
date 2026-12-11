import 'package:material_ui/material_ui.dart';

import '../../../../domain/use_cases/archive_query.dart';

/// 0.5 단위 별점 고르기. 별의 왼쪽 절반을 누르면 .5, 오른쪽 절반을 누르면 정수 점수입니다.
class StarRatingPicker extends StatelessWidget {
  const StarRatingPicker({super.key, required this.value, required this.onChanged, this.size = 40});

  /// 0이면 아직 고르지 않음
  final double value;
  final ValueChanged<double> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: value <= 0 ? '별점 고르기' : '별점 ${formatStars(value)}점',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var star = 1; star <= 5; star++)
            SizedBox(
              width: size,
              height: size,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: StarIcon(fill: (value - (star - 1)).clamp(0, 1).toDouble(), size: size),
                  ),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: GestureDetector(
                          key: Key('star_pick_${star - 0.5}'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(star - 0.5),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          key: Key('star_pick_${star.toDouble()}'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(star.toDouble()),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// [fill] 0, 0.5, 1에 맞춘 별 아이콘.
class StarIcon extends StatelessWidget {
  const StarIcon({super.key, required this.fill, this.size = 18});

  final double fill;
  final double size;

  @override
  Widget build(BuildContext context) {
    final IconData icon;
    if (fill >= 1) {
      icon = Icons.star_rounded;
    } else if (fill >= 0.5) {
      icon = Icons.star_half_rounded;
    } else {
      icon = Icons.star_outline_rounded;
    }
    // 별은 골드 포인트(tertiary)를 씁니다. 다크 #F6C453, 라이트 #8A5E00.
    return Icon(icon, size: size, color: Theme.of(context).colorScheme.tertiary);
  }
}

/// 읽기 전용 별 다섯 개
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.value, this.size = 16});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var star = 1; star <= 5; star++)
          StarIcon(fill: (value - (star - 1)).clamp(0, 1).toDouble(), size: size),
      ],
    );
  }
}
