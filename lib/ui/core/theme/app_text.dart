import 'package:material_ui/material_ui.dart';

/// 타이포그래피. 본문과 제목 모두 Pretendard(400/500/600/700)만 씁니다.
///
/// - 크기는 sp(텍스트 크기 설정을 따라갑니다), height는 `TextStyle.height` 배수입니다.
/// - 숫자가 세로로 정렬돼야 하는 곳(점수, 등급 점수)은 사용하는 쪽에서 `tabularFigures`를 켭니다.
abstract final class AppText {
  static const String sans = 'Pretendard';

  /// 디자인 시스템은 디스플레이용으로 Gmarket Sans를 제안했지만, 라이선스 근거가 약해서 쓰지 않습니다.
  /// 같은 자리(앱 타이틀, 카드 제목, 점수 숫자, 등급 배지, 뽑기 버튼)에 Pretendard Bold(w700)를 씁니다.
  static const String display = sans;

  // 앱 전용 역할
  static const TextStyle appBarTitle = TextStyle(
    fontFamily: display,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.3,
  );
  static const TextStyle cardTitle = TextStyle(
    fontFamily: display,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.4,
  );
  static const TextStyle originalTitle = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: 0,
  );
  static const TextStyle meta = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0,
  );
  static const TextStyle sectionHeader = TextStyle(
    fontFamily: sans,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.2,
  );
  static const TextStyle synopsis = TextStyle(
    fontFamily: sans,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.65,
    letterSpacing: -0.15,
  );
  static const TextStyle reviewBody = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
    letterSpacing: -0.1,
  );
  static const TextStyle quote = TextStyle(
    fontFamily: sans,
    fontSize: 14.5,
    fontWeight: FontWeight.w500,
    height: 1.6,
    letterSpacing: -0.1,
  );
  static const TextStyle filterChipLabel = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0,
  );
  static const TextStyle tagChipLabel = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0,
  );
  static const TextStyle gradeBadge = TextStyle(
    fontFamily: display,
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    height: 1.0,
    letterSpacing: 0.4,
  );
  static const TextStyle scoreNumber = TextStyle(
    fontFamily: display,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.0,
    letterSpacing: -0.3,
  );
  static const TextStyle scoreLabel = TextStyle(
    fontFamily: sans,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.2,
  );
  static const TextStyle fabLabel = TextStyle(
    fontFamily: display,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    height: 1.0,
    letterSpacing: 0.2,
  );

  static const TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: display,
      fontSize: 40,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.6,
    ),
    displayMedium: TextStyle(
      fontFamily: display,
      fontSize: 34,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: -0.5,
    ),
    displaySmall: TextStyle(
      fontFamily: display,
      fontSize: 28,
      fontWeight: FontWeight.w700,
      height: 1.25,
      letterSpacing: -0.4,
    ),
    headlineLarge: TextStyle(
      fontFamily: sans,
      fontSize: 28,
      fontWeight: FontWeight.w700,
      height: 1.3,
      letterSpacing: -0.4,
    ),
    headlineMedium: TextStyle(
      fontFamily: sans,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      height: 1.3,
      letterSpacing: -0.3,
    ),
    headlineSmall: TextStyle(
      fontFamily: sans,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.35,
      letterSpacing: -0.2,
    ),
    titleLarge: TextStyle(
      fontFamily: sans,
      fontSize: 18,
      fontWeight: FontWeight.w700,
      height: 1.35,
      letterSpacing: -0.2,
    ),
    titleMedium: TextStyle(
      fontFamily: sans,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.4,
      letterSpacing: -0.1,
    ),
    titleSmall: TextStyle(
      fontFamily: sans,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.4,
      letterSpacing: 0,
    ),
    bodyLarge: TextStyle(
      fontFamily: sans,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.6,
      letterSpacing: -0.15,
    ),
    bodyMedium: TextStyle(
      fontFamily: sans,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.55,
      letterSpacing: -0.1,
    ),
    bodySmall: TextStyle(
      fontFamily: sans,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.5,
      letterSpacing: 0,
    ),
    labelLarge: TextStyle(
      fontFamily: sans,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: 0,
    ),
    labelMedium: TextStyle(
      fontFamily: sans,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: 0.1,
    ),
    labelSmall: TextStyle(
      fontFamily: sans,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      height: 1.25,
      letterSpacing: 0.2,
    ),
  );
}
