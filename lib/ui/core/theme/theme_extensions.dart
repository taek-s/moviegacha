import 'package:material_ui/material_ui.dart';

import '../../../domain/grading/movie_grade.dart';

/// 등급(SSR/SR/R/N)별 배지·프레임·글로우 색. 값은 디자인 시스템 4.2절과 같습니다.
@immutable
class GradeStyle {
  const GradeStyle({
    required this.gradient,
    required this.foreground,
    required this.border,
    required this.glow,
    required this.tint,
    required this.accent,
    this.frameWidth = 1,
    this.glowBlur = 0,
    this.badgeGlowBlur = 0,
    this.hasShine = false,
  });

  /// 배지 배경(포일) 그라데이션
  final LinearGradient gradient;

  /// 배지 글자색
  final Color foreground;

  /// 배지 1px 테두리 / 카드 프레임 그라데이션의 시작색
  final Color border;

  /// 글로우 색 (알파 포함)
  final Color glow;

  /// 히어로 위 방사형 번짐 / 헤더 틴트 (알파 포함)
  final Color tint;

  /// 인용 막대, 강조 텍스트 등 포인트 색
  final Color accent;

  final double frameWidth;
  final double glowBlur;
  final double badgeGlowBlur;
  final bool hasShine;

  /// 카드 프레임용 그라데이션 (border → 중간 → 끝)
  LinearGradient get frameGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [border, gradient.colors[1], gradient.colors[2]],
  );

  GradeStyle lerp(GradeStyle other, double t) => GradeStyle(
    gradient: LinearGradient.lerp(gradient, other.gradient, t)!,
    foreground: Color.lerp(foreground, other.foreground, t)!,
    border: Color.lerp(border, other.border, t)!,
    glow: Color.lerp(glow, other.glow, t)!,
    tint: Color.lerp(tint, other.tint, t)!,
    accent: Color.lerp(accent, other.accent, t)!,
    frameWidth: frameWidth,
    glowBlur: glowBlur,
    badgeGlowBlur: badgeGlowBlur,
    hasShine: hasShine,
  );
}

@immutable
class GradeColors extends ThemeExtension<GradeColors> {
  const GradeColors({required this.ssr, required this.sr, required this.r, required this.n});

  final GradeStyle ssr;
  final GradeStyle sr;
  final GradeStyle r;
  final GradeStyle n;

  GradeStyle of(GradeTier tier) => switch (tier) {
    GradeTier.ssr => ssr,
    GradeTier.sr => sr,
    GradeTier.r => r,
    GradeTier.n => n,
  };

  @override
  GradeColors copyWith({GradeStyle? ssr, GradeStyle? sr, GradeStyle? r, GradeStyle? n}) =>
      GradeColors(ssr: ssr ?? this.ssr, sr: sr ?? this.sr, r: r ?? this.r, n: n ?? this.n);

  @override
  GradeColors lerp(ThemeExtension<GradeColors>? other, double t) {
    if (other is! GradeColors) return this;
    return GradeColors(
      ssr: ssr.lerp(other.ssr, t),
      sr: sr.lerp(other.sr, t),
      r: r.lerp(other.r, t),
      n: n.lerp(other.n, t),
    );
  }

  static const GradeColors dark = GradeColors(
    ssr: GradeStyle(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFE9A6), Color(0xFFF7C948), Color(0xFFE0A21B)],
      ),
      foreground: Color(0xFF2A1C00),
      border: Color(0xFFFFE9A6),
      glow: Color.fromRGBO(247, 201, 72, 0.42),
      tint: Color.fromRGBO(247, 201, 72, 0.08),
      accent: Color(0xFFF7C948),
      frameWidth: 1.5,
      glowBlur: 26,
      badgeGlowBlur: 14,
      hasShine: true,
    ),
    sr: GradeStyle(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF8A4DF2), Color(0xFF7C3AED), Color(0xFF6D28D9)],
      ),
      foreground: Color(0xFFFFFFFF),
      border: Color(0xFFCDB2FF),
      glow: Color.fromRGBO(157, 92, 255, 0.4),
      tint: Color.fromRGBO(157, 92, 255, 0.09),
      accent: Color(0xFFB58CFF),
      frameWidth: 1.5,
      glowBlur: 22,
      badgeGlowBlur: 11,
    ),
    r: GradeStyle(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2F6FE8), Color(0xFF2563EB), Color(0xFF1D4ED8)],
      ),
      foreground: Color(0xFFFFFFFF),
      border: Color(0xFF9CC8FF),
      glow: Color.fromRGBO(59, 130, 246, 0.36),
      tint: Color.fromRGBO(59, 130, 246, 0.08),
      accent: Color(0xFF6FB0FF),
      frameWidth: 1,
      glowBlur: 16,
      badgeGlowBlur: 7,
    ),
    n: GradeStyle(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF4A4A53), Color(0xFF3F3F46), Color(0xFF3A3A41)],
      ),
      foreground: Color(0xFFE4E4E7),
      border: Color(0xFF6A6A75),
      glow: Color.fromRGBO(0, 0, 0, 0),
      tint: Color.fromRGBO(255, 255, 255, 0),
      accent: Color(0xFF8E8E9A),
      frameWidth: 1,
      glowBlur: 0,
      badgeGlowBlur: 0,
    ),
  );

  static const GradeColors light = GradeColors(
    ssr: GradeStyle(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFE9A6), Color(0xFFF7C948), Color(0xFFE0A21B)],
      ),
      foreground: Color(0xFF2A1C00),
      border: Color(0xFF9A6F00),
      glow: Color.fromRGBO(224, 162, 27, 0.3),
      tint: Color.fromRGBO(247, 201, 72, 0.14),
      accent: Color(0xFF8A5E00),
      frameWidth: 1.5,
      glowBlur: 26,
      badgeGlowBlur: 14,
      hasShine: true,
    ),
    sr: GradeStyle(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF8A4DF2), Color(0xFF7C3AED), Color(0xFF6D28D9)],
      ),
      foreground: Color(0xFFFFFFFF),
      border: Color(0xFF7C3AED),
      glow: Color.fromRGBO(124, 58, 237, 0.26),
      tint: Color.fromRGBO(157, 92, 255, 0.08),
      accent: Color(0xFF6D28D9),
      frameWidth: 1.5,
      glowBlur: 22,
      badgeGlowBlur: 11,
    ),
    r: GradeStyle(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2F6FE8), Color(0xFF2563EB), Color(0xFF1D4ED8)],
      ),
      foreground: Color(0xFFFFFFFF),
      border: Color(0xFF2563EB),
      glow: Color.fromRGBO(37, 99, 235, 0.24),
      tint: Color.fromRGBO(59, 130, 246, 0.07),
      accent: Color(0xFF1D4ED8),
      frameWidth: 1,
      glowBlur: 16,
      badgeGlowBlur: 7,
    ),
    n: GradeStyle(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF6B6B78), Color(0xFF5F5F6C), Color(0xFF55555F)],
      ),
      foreground: Color(0xFFFFFFFF),
      border: Color(0xFF8A8A98),
      glow: Color.fromRGBO(0, 0, 0, 0),
      tint: Color.fromRGBO(0, 0, 0, 0),
      accent: Color(0xFF5F5F6C),
      frameWidth: 1,
      glowBlur: 0,
      badgeGlowBlur: 0,
    ),
  );
}

/// 평점 출처 포인트 색. 점/바 같은 작은 면에만 쓰고 글자색으로는 쓰지 않아요.
@immutable
class RatingAccents extends ThemeExtension<RatingAccents> {
  const RatingAccents({
    required this.imdb,
    required this.rottenTomatoes,
    required this.metacritic,
    required this.tmdb,
  });

  final Color imdb;
  final Color rottenTomatoes;
  final Color metacritic;
  final Color tmdb;

  @override
  RatingAccents copyWith({Color? imdb, Color? rottenTomatoes, Color? metacritic, Color? tmdb}) =>
      RatingAccents(
        imdb: imdb ?? this.imdb,
        rottenTomatoes: rottenTomatoes ?? this.rottenTomatoes,
        metacritic: metacritic ?? this.metacritic,
        tmdb: tmdb ?? this.tmdb,
      );

  @override
  RatingAccents lerp(ThemeExtension<RatingAccents>? other, double t) {
    if (other is! RatingAccents) return this;
    return RatingAccents(
      imdb: Color.lerp(imdb, other.imdb, t)!,
      rottenTomatoes: Color.lerp(rottenTomatoes, other.rottenTomatoes, t)!,
      metacritic: Color.lerp(metacritic, other.metacritic, t)!,
      tmdb: Color.lerp(tmdb, other.tmdb, t)!,
    );
  }

  static const RatingAccents dark = RatingAccents(
    imdb: Color(0xFFF5C518),
    rottenTomatoes: Color(0xFFFA5A3C),
    metacritic: Color(0xFF6CC644),
    tmdb: Color(0xFF01B4E4),
  );

  static const RatingAccents light = RatingAccents(
    imdb: Color(0xFFA67F00),
    rottenTomatoes: Color(0xFFD63A1A),
    metacritic: Color(0xFF3F8F1F),
    tmdb: Color(0xFF0287AB),
  );
}

/// 뽑기 FAB 색 (그라데이션은 ColorScheme으로 표현할 수 없어서 확장으로 둬요)
@immutable
class GachaFabColors extends ThemeExtension<GachaFabColors> {
  const GachaFabColors({
    required this.gradient,
    required this.pressedGradient,
    required this.foreground,
    required this.glow,
  });

  final LinearGradient gradient;
  final LinearGradient pressedGradient;
  final Color foreground;
  final Color glow;

  @override
  GachaFabColors copyWith({
    LinearGradient? gradient,
    LinearGradient? pressedGradient,
    Color? foreground,
    Color? glow,
  }) => GachaFabColors(
    gradient: gradient ?? this.gradient,
    pressedGradient: pressedGradient ?? this.pressedGradient,
    foreground: foreground ?? this.foreground,
    glow: glow ?? this.glow,
  );

  @override
  GachaFabColors lerp(ThemeExtension<GachaFabColors>? other, double t) {
    if (other is! GachaFabColors) return this;
    return GachaFabColors(
      gradient: LinearGradient.lerp(gradient, other.gradient, t)!,
      pressedGradient: LinearGradient.lerp(pressedGradient, other.pressedGradient, t)!,
      foreground: Color.lerp(foreground, other.foreground, t)!,
      glow: Color.lerp(glow, other.glow, t)!,
    );
  }

  static const GachaFabColors dark = GachaFabColors(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF4F46E5), Color(0xFF7C3AED), Color(0xFF9333EA)],
    ),
    pressedGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF4338CA), Color(0xFF6D28D9), Color(0xFF7E22CE)],
    ),
    foreground: Color(0xFFFFFFFF),
    glow: Color.fromRGBO(124, 58, 237, 0.5),
  );

  static const GachaFabColors light = GachaFabColors(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF4F46E5), Color(0xFF7C3AED), Color(0xFF9333EA)],
    ),
    pressedGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF4338CA), Color(0xFF6D28D9), Color(0xFF7E22CE)],
    ),
    foreground: Color(0xFFFFFFFF),
    glow: Color.fromRGBO(124, 58, 237, 0.36),
  );
}

/// `context.cs`, `context.grades.of(tier)`, `context.fabColors` 처럼 테마 값을 짧게 읽습니다.
extension MovieGachaContext on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  TextTheme get tt => Theme.of(this).textTheme;
  GradeColors get grades => Theme.of(this).extension<GradeColors>()!;
  RatingAccents get ratingAccents => Theme.of(this).extension<RatingAccents>()!;
  GachaFabColors get fabColors => Theme.of(this).extension<GachaFabColors>()!;
  bool get isDarkTheme => Theme.of(this).brightness == Brightness.dark;
}
