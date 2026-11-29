import 'package:material_ui/material_ui.dart';

import 'package:vinovim/core/theme/vv_colors.dart';

/// VINOVIM dark theme: Sora for display text, Inter for everything else.
abstract final class VvTheme {
  static const String display = 'Sora';
  static const String body = 'Inter';

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: VvColors.primary,
      onPrimary: VvColors.text,
      secondary: VvColors.magenta,
      onSecondary: VvColors.text,
      tertiary: VvColors.cyan,
      surface: VvColors.canvas,
      onSurface: VvColors.text,
      surfaceContainerLowest: VvColors.void_,
      surfaceContainerLow: VvColors.surface,
      surfaceContainer: VvColors.surface,
      surfaceContainerHigh: VvColors.surfaceHigh,
      surfaceContainerHighest: VvColors.surfaceHigher,
      onSurfaceVariant: VvColors.textMuted,
      outline: VvColors.strokeStrong,
      outlineVariant: VvColors.stroke,
      error: VvColors.danger,
      onError: VvColors.text,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: body,
      scaffoldBackgroundColor: VvColors.canvas,
      splashFactory: InkSparkle.splashFactory,
    );

    TextStyle? sora(TextStyle? s, FontWeight w, {double? spacing}) =>
        s?.copyWith(fontFamily: display, fontWeight: w, letterSpacing: spacing, color: VvColors.text);

    final text = base.textTheme;
    final textTheme = text.copyWith(
      displayLarge: sora(text.displayLarge, FontWeight.w700, spacing: -1.2),
      displayMedium: sora(text.displayMedium, FontWeight.w700, spacing: -1),
      displaySmall: sora(text.displaySmall, FontWeight.w700, spacing: -0.6),
      headlineLarge: sora(text.headlineLarge, FontWeight.w700, spacing: -0.5),
      headlineMedium: sora(text.headlineMedium, FontWeight.w700, spacing: -0.4),
      headlineSmall: sora(text.headlineSmall, FontWeight.w600, spacing: -0.3),
      titleLarge: sora(text.titleLarge, FontWeight.w600, spacing: -0.2),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: text.bodyMedium?.copyWith(color: VvColors.textMuted, height: 1.45),
      bodySmall: text.bodySmall?.copyWith(color: VvColors.textFaint),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );

    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: VvColors.canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: VvColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: VvColors.stroke),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: VvColors.text,
          foregroundColor: VvColors.void_,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: rounded,
          textStyle: const TextStyle(fontFamily: body, fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: VvColors.text,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: const BorderSide(color: VvColors.strokeStrong),
          shape: rounded,
          textStyle: const TextStyle(fontFamily: body, fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: VvColors.pink, shape: rounded),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: VvColors.surfaceHigh,
        hintStyle: const TextStyle(color: VvColors.textFaint),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: VvColors.stroke),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: VvColors.violet, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: VvColors.surfaceHigh,
        selectedColor: VvColors.violet.withValues(alpha: 0.28),
        side: const BorderSide(color: VvColors.stroke),
        labelStyle: const TextStyle(fontFamily: body, fontWeight: FontWeight.w600, color: VvColors.text),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        showCheckmark: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: VvColors.void_,
        surfaceTintColor: Colors.transparent,
        indicatorColor: VvColors.violet.withValues(alpha: 0.24),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontFamily: body, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: VvColors.void_,
        indicatorColor: VvColors.violet.withValues(alpha: 0.24),
        selectedIconTheme: const IconThemeData(color: VvColors.text),
        unselectedIconTheme: const IconThemeData(color: VvColors.textFaint),
        selectedLabelTextStyle: const TextStyle(fontFamily: body, fontWeight: FontWeight.w700, color: VvColors.text),
        unselectedLabelTextStyle: const TextStyle(fontFamily: body, color: VvColors.textFaint),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? VvColors.text : VvColors.textFaint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? VvColors.violet : VvColors.surfaceHigher,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: VvColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: VvColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: VvColors.surfaceHigher,
        contentTextStyle: const TextStyle(fontFamily: body, color: VvColors.text),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: VvColors.pink),
      dividerTheme: const DividerThemeData(color: VvColors.stroke, space: 1),
      popupMenuTheme: PopupMenuThemeData(
        color: VvColors.surfaceHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
