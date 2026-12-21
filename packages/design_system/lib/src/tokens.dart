import 'package:flutter/material.dart';

/// Brand and semantic colors from the approved Student Learning UI/UX guide.
///
/// Feature code should normally consume [ColorScheme] or [StudyPalette]. These
/// constants are public for illustrations and data visualizations that need a
/// stable cross-app series.
abstract final class StudyColors {
  static const Color royalBlue = Color(0xFF0F4C81);
  static const Color skyBlue = Color(0xFF0284C7);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color turquoise = Color(0xFF14B8A6);
  static const Color darkNavy = Color(0xFF0B132B);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkReaderSurface = Color(0xFF111827);
  static const Color darkText = Color(0xFFF8FAFC);
  static const Color darkMutedText = Color(0xFF94A3B8);
  static const Color darkSky = Color(0xFF38BDF8);
  static const Color darkError = Color(0xFFF87171);
  static const Color darkDock = Color(0xD10F172A);
  static const Color dockLightSurface = Color(0xF2F6FBFF);
  static const Color dockLightBorder = Color(0xFF8BDDF1);
  static const Color dockLightSelected = Color(0xFF12CED2);
  static const Color dockLightUnselected = Color(0xFF20354E);
  static const Color dockLightShadow = Color(0xFF315D78);
  static const Color assistantLightBorder = Color(0xFFB9D6E3);
  static const Color assistantLightBubble = Color(0xFFD5E8FE);
  static const Color assistantDarkBubble = Color(0xFF273952);
  static const Color sessionLightDanger = Color(0xFFAA2525);
  static const Color sessionLightDangerSurface = Color(0xFFFFF1F2);
  static const Color sessionLightCurrentLabel = Color(0xFF075E57);
  static const Color questionDarkChoice = Color(0xFF164E63);
  static const Color questionDarkExplanation = Color(0xFF103B4B);
  static const Color quizLightAction = Color(0xFF0BAFC0);
  static const Color instructionsLightHeroStart = Color(0xFF2C4DE8);
  static const Color instructionsLightAction = Color(0xFF14B8C7);
  static const Color assistantOrbLightStart = Color(0xFF43D7DB);
  static const Color assistantOrbLightEnd = Color(0xFF6656DC);
  static const Color assistantOrbLightGlow = Color(0xFF35D7E0);
  // Inverted by [StudyColorFilters.pdfNight] into a bright cyan highlight.
  static const Color nightPdfSearchSource = Color(0xFFD44505);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static const Color lightCanvas = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOutline = Color(0xFFD6E4EE);

  static const Color softBlue = Color(0xFFE0F2FE);
  static const Color softCyan = Color(0xFFCFFAFE);
  static const Color softTurquoise = Color(0xFFCCFBF1);
  static const Color softViolet = Color(0xFFEDE9FE);
  static const Color softAmber = Color(0xFFFEF3C7);
}

/// Maps white PDF pages to the reader surface and dark ink to light text.
/// Raster images inside a PDF are transformed with the page.
abstract final class StudyColorFilters {
  static const ColorFilter pdfNight = ColorFilter.matrix(<double>[
    -0.906,
    0,
    0,
    0,
    248,
    0,
    -0.886,
    0,
    0,
    250,
    0,
    0,
    -0.835,
    0,
    252,
    0,
    0,
    0,
    1,
    0,
  ]);
}

/// A small scale used by both apps; feature layouts may combine adjacent steps.
abstract final class StudySpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

abstract final class StudyRadius {
  static const double control = 14;
  static const double card = 20;
  static const double dialog = 26;
  static const double hero = 30;
}

abstract final class StudyElevation {
  static const double flat = 0;
  static const double raised = 2;
  static const double floating = 8;
}

/// Stable Arabic/Latin typography bundled by the shared design-system package.
///
/// Cairo is distributed under the SIL Open Font License 1.1; the license text
/// is committed next to the font asset in `assets/fonts/OFL.txt`.
abstract final class StudyTypography {
  static const String fontFamily = 'packages/study_design_system/Cairo';
  static const String interFontFamily = 'packages/study_design_system/Inter';
}

@immutable
final class StudyPalette extends ThemeExtension<StudyPalette> {
  const StudyPalette({
    required this.heroStart,
    required this.heroEnd,
    required this.cyan,
    required this.turquoise,
    required this.info,
    required this.onInfo,
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.softBlue,
    required this.softCyan,
    required this.softTurquoise,
    required this.softViolet,
    required this.softAmber,
  });

  final Color heroStart;
  final Color heroEnd;
  final Color cyan;
  final Color turquoise;
  final Color info;
  final Color onInfo;
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color softBlue;
  final Color softCyan;
  final Color softTurquoise;
  final Color softViolet;
  final Color softAmber;

  static StudyPalette of(BuildContext context) =>
      Theme.of(context).extension<StudyPalette>()!;

  @override
  StudyPalette copyWith(
          {Color? heroStart,
          Color? heroEnd,
          Color? cyan,
          Color? turquoise,
          Color? info,
          Color? onInfo,
          Color? success,
          Color? onSuccess,
          Color? warning,
          Color? onWarning,
          Color? softBlue,
          Color? softCyan,
          Color? softTurquoise,
          Color? softViolet,
          Color? softAmber}) =>
      StudyPalette(
        heroStart: heroStart ?? this.heroStart,
        heroEnd: heroEnd ?? this.heroEnd,
        cyan: cyan ?? this.cyan,
        turquoise: turquoise ?? this.turquoise,
        info: info ?? this.info,
        onInfo: onInfo ?? this.onInfo,
        success: success ?? this.success,
        onSuccess: onSuccess ?? this.onSuccess,
        warning: warning ?? this.warning,
        onWarning: onWarning ?? this.onWarning,
        softBlue: softBlue ?? this.softBlue,
        softCyan: softCyan ?? this.softCyan,
        softTurquoise: softTurquoise ?? this.softTurquoise,
        softViolet: softViolet ?? this.softViolet,
        softAmber: softAmber ?? this.softAmber,
      );

  @override
  StudyPalette lerp(ThemeExtension<StudyPalette>? other, double t) {
    if (other is! StudyPalette) return this;
    return StudyPalette(
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      cyan: Color.lerp(cyan, other.cyan, t)!,
      turquoise: Color.lerp(turquoise, other.turquoise, t)!,
      info: Color.lerp(info, other.info, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      softBlue: Color.lerp(softBlue, other.softBlue, t)!,
      softCyan: Color.lerp(softCyan, other.softCyan, t)!,
      softTurquoise: Color.lerp(softTurquoise, other.softTurquoise, t)!,
      softViolet: Color.lerp(softViolet, other.softViolet, t)!,
      softAmber: Color.lerp(softAmber, other.softAmber, t)!,
    );
  }
}
