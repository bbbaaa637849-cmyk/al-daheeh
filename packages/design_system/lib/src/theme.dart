import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tokens.dart';

abstract final class StudyTheme {
  static ThemeData light({String localeCode = 'ar'}) =>
      _build(Brightness.light, localeCode);
  static ThemeData dark({String localeCode = 'ar'}) =>
      _build(Brightness.dark, localeCode);

  static ThemeData _build(Brightness brightness, String localeCode) {
    final dark = brightness == Brightness.dark;
    final generated = ColorScheme.fromSeed(
      seedColor: StudyColors.royalBlue,
      brightness: brightness,
    );
    final scheme = generated.copyWith(
      primary: dark ? StudyColors.darkSky : StudyColors.royalBlue,
      onPrimary: dark ? const Color(0xFF00344F) : Colors.white,
      primaryContainer: dark ? StudyColors.royalBlue : const Color(0xFFDCEEFF),
      onPrimaryContainer:
          dark ? const Color(0xFFE3F3FF) : const Color(0xFF062C4C),
      secondary: dark ? StudyColors.cyan : StudyColors.skyBlue,
      onSecondary: dark ? const Color(0xFF00363F) : Colors.white,
      secondaryContainer: dark ? const Color(0xFF075985) : StudyColors.softBlue,
      onSecondaryContainer:
          dark ? const Color(0xFFE0F7FF) : const Color(0xFF073B59),
      tertiary: dark ? StudyColors.turquoise : const Color(0xFF0F766E),
      onTertiary: dark ? const Color(0xFF003730) : Colors.white,
      tertiaryContainer:
          dark ? const Color(0xFF115E59) : StudyColors.softTurquoise,
      onTertiaryContainer:
          dark ? const Color(0xFFD7FFF8) : const Color(0xFF042F2E),
      error: dark ? StudyColors.darkError : const Color(0xFFD32F2F),
      onError: dark ? const Color(0xFF690005) : Colors.white,
      errorContainer: dark ? const Color(0xFF7F1D1D) : const Color(0xFFFFDAD6),
      onErrorContainer:
          dark ? const Color(0xFFFFDAD6) : const Color(0xFF410002),
      surface: dark ? StudyColors.darkNavy : StudyColors.lightCanvas,
      surfaceContainerLowest: dark ? StudyColors.darkNavy : Colors.white,
      surfaceContainerLow: dark ? StudyColors.darkSurface : Colors.white,
      surfaceContainer: dark ? StudyColors.darkSurface : Colors.white,
      surfaceContainerHigh:
          dark ? StudyColors.darkSurface : StudyColors.softBlue,
      surfaceContainerHighest:
          dark ? StudyColors.darkBorder : StudyColors.softBlue,
      onSurface: dark ? StudyColors.darkText : StudyColors.darkNavy,
      onSurfaceVariant:
          dark ? StudyColors.darkMutedText : const Color(0xFF475569),
      outline: dark ? const Color(0xFF64748B) : const Color(0xFF71869A),
      outlineVariant: dark ? StudyColors.darkBorder : StudyColors.lightOutline,
      shadow: dark ? Colors.black : const Color(0xFF1D4A68),
    );
    final base = ThemeData(
      colorScheme: scheme,
      fontFamily: localeCode == 'en'
          ? StudyTypography.interFontFamily
          : StudyTypography.fontFamily,
      fontFamilyFallback: const [StudyTypography.fontFamily],
      useMaterial3: true,
    );
    final textTheme = base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge
          ?.copyWith(fontWeight: FontWeight.w800, height: 1.16),
      headlineMedium: base.textTheme.headlineMedium
          ?.copyWith(fontWeight: FontWeight.w800, height: 1.18),
      headlineSmall: base.textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w700, height: 1.2),
      titleLarge: base.textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
      titleMedium: base.textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w600, height: 1.28),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.48),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.48),
      bodySmall: base.textTheme.bodySmall?.copyWith(height: 1.42),
      labelLarge:
          base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(StudyRadius.control),
    );
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(StudyRadius.card),
      side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: dark ? 0.45 : 0.7)),
    );
    final buttonMinimum = WidgetStateProperty.all(const Size(0, 48));
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      extensions: [
        StudyPalette(
          heroStart: dark ? const Color(0xFF0C2547) : StudyColors.royalBlue,
          heroEnd: dark ? const Color(0xFF0F766E) : StudyColors.turquoise,
          cyan: StudyColors.cyan,
          turquoise: StudyColors.turquoise,
          info: dark ? StudyColors.darkSky : StudyColors.skyBlue,
          onInfo: dark ? const Color(0xFF00344F) : Colors.white,
          success: StudyColors.success,
          onSuccess: dark ? const Color(0xFF052E24) : Colors.white,
          warning: StudyColors.warning,
          onWarning: dark ? const Color(0xFF422006) : StudyColors.darkNavy,
          softBlue: dark ? const Color(0xFF153A59) : StudyColors.softBlue,
          softCyan: dark ? const Color(0xFF164E63) : StudyColors.softCyan,
          softTurquoise:
              dark ? const Color(0xFF134E4A) : StudyColors.softTurquoise,
          softViolet: dark ? const Color(0xFF3B3264) : StudyColors.softViolet,
          softAmber: dark ? const Color(0xFF513A13) : StudyColors.softAmber,
        ),
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: StudyElevation.flat,
        scrolledUnderElevation: StudyElevation.raised,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
        systemOverlayStyle:
            dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: dark ? StudyColors.darkSurface : StudyColors.lightSurface,
        elevation: StudyElevation.flat,
        margin: const EdgeInsets.all(StudySpace.xxs),
        shape: cardShape,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(StudyRadius.control)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(StudyRadius.control),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(StudyRadius.control),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(StudyRadius.control),
          borderSide: BorderSide(color: scheme.error),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
            minimumSize: buttonMinimum,
            shape: WidgetStateProperty.all(controlShape)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
            minimumSize: buttonMinimum,
            shape: WidgetStateProperty.all(controlShape)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
            minimumSize: WidgetStateProperty.all(const Size(0, 44))),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
            minimumSize: WidgetStateProperty.all(const Size(48, 48))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(StudyRadius.dialog)),
        elevation: StudyElevation.floating,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(StudyRadius.dialog)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? StudyColors.darkDock : StudyColors.lightSurface,
        elevation: StudyElevation.raised,
        height: 76,
        indicatorColor: dark
            ? const Color(0xFF164E63)
            : StudyColors.cyan.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.all(
            textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor:
            dark ? StudyColors.darkSurface : StudyColors.lightSurface,
        indicatorColor: dark
            ? const Color(0xFF164E63)
            : StudyColors.cyan.withValues(alpha: 0.16),
        minWidth: 76,
        minExtendedWidth: 216,
      ),
      tabBarTheme: TabBarThemeData(
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: scheme.outlineVariant,
      ),
      chipTheme: base.chipTheme.copyWith(
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(StudyRadius.control)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle:
            textTheme.bodyMedium?.copyWith(color: scheme.onInverseSurface),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(StudyRadius.control)),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: StudySpace.md, vertical: StudySpace.xs),
        iconColor: scheme.primary,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(StudyRadius.control)),
      ),
      dividerTheme: DividerThemeData(
          color: scheme.outlineVariant, thickness: 1, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: StudyColors.cyan,
        linearTrackColor:
            dark ? StudyColors.darkBorder : const Color(0xFFDCEAF2),
        circularTrackColor:
            dark ? StudyColors.darkBorder : const Color(0xFFDCEAF2),
      ),
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
