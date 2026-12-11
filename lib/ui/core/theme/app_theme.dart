import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';
import 'app_tokens.dart';
import 'theme_extensions.dart';

/// 무비가챠 테마. "심야 극장에서 뽑은 골든 티켓": 다크가 기본, 라이트는 같은 구조의 보조 테마입니다.
class AppTheme {
  const AppTheme._();

  static ThemeData light() => build(Brightness.light);

  static ThemeData dark() => build(Brightness.dark);

  /// 카드 면: 다크는 surfaceContainerLow, 라이트는 흰색(surfaceContainerLowest).
  static Color cardColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Theme.of(context).brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;
  }

  static ThemeData build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = isDark ? darkScheme : lightScheme;
    final textTheme = AppText.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final cardColor = isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: AppText.sans,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      extensions: <ThemeExtension<dynamic>>[
        isDark ? GradeColors.dark : GradeColors.light,
        isDark ? RatingAccents.dark : RatingAccents.light,
        isDark ? GachaFabColors.dark : GachaFabColors.light,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.x4,
        titleTextStyle: AppText.appBarTitle.copyWith(color: scheme.onSurface),
        iconTheme: IconThemeData(color: scheme.onSurfaceVariant, size: 24),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.xlAll,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      // 필터 칩(탭 가능, 알약). 정보 칩은 별도 위젯(InfoChip)으로 모양을 다르게 합니다.
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: scheme.secondaryContainer,
        disabledColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        pressElevation: 0,
        showCheckmark: true,
        checkmarkColor: scheme.onSecondaryContainer,
        iconTheme: IconThemeData(size: 16, color: scheme.onSurfaceVariant),
        shape: const StadiumBorder(),
        side: WidgetStateBorderSide.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return BorderSide.none;
          }
          return BorderSide(color: scheme.outlineVariant);
        }),
        labelStyle: AppText.filterChipLabel.copyWith(
          color: WidgetStateColor.resolveWith(
            (Set<WidgetState> states) => states.contains(WidgetState.selected)
                ? scheme.onSecondaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x1),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.x1),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x6),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: textTheme.labelLarge,
          elevation: 0,
        ),
      ),
      // 외부 링크 버튼(네이버/왓챠피디아/씨네21, OTT)에만 쓰는 아웃라인. 눌리면 primary 16%.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: scheme.onSurface,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x3),
              shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
              side: BorderSide(color: scheme.outline),
              textStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
              iconSize: 14,
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith(
                (Set<WidgetState> states) => states.contains(WidgetState.pressed)
                    ? scheme.primary.withValues(alpha: 0.16)
                    : null,
              ),
              side: WidgetStateProperty.resolveWith(
                (Set<WidgetState> states) => BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? scheme.onSurface.withValues(alpha: 0.12)
                      : states.contains(WidgetState.pressed)
                      ? scheme.primary
                      : scheme.outline,
                ),
              ),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(0, 32),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
          tapTargetSize: MaterialTapTargetSize.padded,
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        ),
      ),
      // 배경은 DrawButton이 그라데이션으로 그립니다. 다른 FAB를 추가할 때를 위한 기본값입니다.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const StadiumBorder(),
        extendedTextStyle: AppText.fabLabel,
        extendedPadding: const EdgeInsetsDirectional.only(
          start: AppSpacing.x4 + 2,
          end: AppSpacing.x5 + 2,
        ),
        extendedIconLabelSpacing: AppSpacing.x2,
        sizeConstraints: const BoxConstraints.tightFor(width: 56, height: 56),
        extendedSizeConstraints: const BoxConstraints.tightFor(height: 56),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> s) =>
              s.contains(WidgetState.selected) ? scheme.onPrimary : scheme.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> s) =>
              s.contains(WidgetState.selected) ? scheme.primary : Colors.transparent,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> s) =>
              s.contains(WidgetState.selected) ? Colors.transparent : scheme.outline,
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.lgAll,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.onInverseSurface),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
    );
  }
}
