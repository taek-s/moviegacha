import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 화면 아래쪽에서 시스템 UI(내비게이션 바, 제스처 바, 키보드)가 차지하는 높이.
///
/// targetSdk 35 이상은 Android 15부터 앱이 화면 전체에 그려지고(edge-to-edge), Flutter도
/// 기본으로 edge-to-edge입니다. 그래서 `Scaffold` 본문이 내비게이션 바 밑까지 내려갑니다.
/// 스크롤 목록, 바텀 시트처럼 화면 맨 아래까지 닿는 내용은 아래 여백에 이 값을 더합니다.
/// - 3버튼 내비게이션: 바 높이(약 48dp)가 `viewPadding.bottom`으로 들어옵니다.
/// - 제스처 내비게이션: 얇은 제스처 바 높이가 들어옵니다.
/// - 키보드가 올라오면 `viewInsets.bottom`이 더 크므로 그 값을 씁니다.
double bottomSafeInset(BuildContext context) {
  final media = MediaQuery.of(context);
  return math.max(
    media.viewInsets.bottom,
    math.max(media.viewPadding.bottom, media.systemGestureInsets.bottom),
  );
}

class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 가로 모드에서 내비게이션 바나 컷아웃이 옆에 올 수 있어 좌우만 비웁니다.
    // 위는 AppBar가, 아래는 화면마다 [bottomSafeInset]이 맡습니다.
    return SafeArea(
      top: false,
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: child,
        ),
      ),
    );
  }
}
