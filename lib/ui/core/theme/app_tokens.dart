import 'package:material_ui/material_ui.dart';

import 'theme_extensions.dart';

/// 간격 토큰(4pt 그리드). 디자인 시스템 5.1절.
abstract final class AppSpacing {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x12 = 48;
  static const double x14 = 56;

  /// 화면 좌우 여백
  static const double screenH = 16;

  /// 결과 카드 안쪽 좌우 여백
  static const double cardPad = 16;

  /// 섹션과 섹션 사이(헤더 위)
  static const double sectionGap = 24;

  /// 섹션 헤더와 본문 사이
  static const double sectionHeaderGap = 12;

  /// 칩, 타일 사이
  static const double chipGap = 8;

  static const double fabHeight = 56;
  static const double fabBottomGap = 16;

  /// 스크롤 맨 아래 여백: 뽑기 버튼 56 + 여백 56. 실제 화면에서는 시스템 하단 인셋을 더합니다.
  static const double fabClearance = 112;

  /// 뽑기 버튼 뒤에서 글자가 부드럽게 사라지게 하는 하단 스크림 높이
  static const double scrimHeight = 128;
}

/// 모서리 반경 토큰. 눌러야 하는 것은 둥글게(알약·12), 읽기만 하는 것은 각지게(8).
abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 8; // 정보 칩, 등급 배지
  static const double md = 12; // 버튼, 포스터
  static const double lg = 16; // 점수 타일, OTT 타일
  static const double xl = 20; // 결과 카드
  static const double sheet = 28; // 바텀시트, 뽑기 버튼(높이/2)
  static const double pill = 999; // 필터 칩

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
}

/// 그림자 토큰. M3 틴트 엘리베이션 대신 그림자·테두리·글로우로 층을 만듭니다.
abstract final class AppElevation {
  static List<BoxShadow> card(Brightness brightness) => brightness == Brightness.dark
      ? const <BoxShadow>[
          BoxShadow(color: Color(0x47000000), blurRadius: 18, offset: Offset(0, 6)),
        ]
      : const <BoxShadow>[
          BoxShadow(color: Color(0x1417171C), blurRadius: 16, offset: Offset(0, 4)),
        ];

  static List<BoxShadow> gradeGlow(GradeStyle style) => style.glowBlur <= 0
      ? const <BoxShadow>[]
      : <BoxShadow>[BoxShadow(color: style.glow, blurRadius: style.glowBlur)];

  static List<BoxShadow> badgeGlow(GradeStyle style) => style.badgeGlowBlur <= 0
      ? const <BoxShadow>[]
      : <BoxShadow>[BoxShadow(color: style.glow, blurRadius: style.badgeGlowBlur)];

  static List<BoxShadow> fab(Color glow, {bool pressed = false}) => <BoxShadow>[
    BoxShadow(
      color: pressed ? glow.withValues(alpha: glow.a * 0.5) : glow,
      blurRadius: pressed ? 12 : 28,
      offset: Offset(0, pressed ? 4 : 10),
    ),
    const BoxShadow(color: Color(0x73000000), blurRadius: 8, offset: Offset(0, 3)),
  ];
}
