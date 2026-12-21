import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_design_system/design_system.dart';

void main() {
  test('shared themes expose matching scales and distinct accessible palettes',
      () {
    final light = StudyTheme.light();
    final dark = StudyTheme.dark();
    expect(light.colorScheme.brightness, Brightness.light);
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(light.cardTheme.shape, isA<RoundedRectangleBorder>());
    expect(light.cardTheme.elevation, StudyElevation.flat);
    expect(light.extension<StudyPalette>(), isNotNull);
    expect(dark.extension<StudyPalette>(), isNotNull);
    expect(light.extension<StudyPalette>()!.heroStart,
        isNot(dark.extension<StudyPalette>()!.heroStart));
    expect(light.colorScheme.primary, StudyColors.royalBlue);
    expect(light.colorScheme.secondary, StudyColors.skyBlue);
    expect(light.scaffoldBackgroundColor, StudyColors.lightCanvas);
    expect(dark.scaffoldBackgroundColor, StudyColors.darkNavy);
    expect(dark.colorScheme.surfaceContainer, StudyColors.darkSurface);
    expect(dark.colorScheme.outlineVariant, StudyColors.darkBorder);
    expect(dark.colorScheme.onSurface, StudyColors.darkText);
    expect(dark.colorScheme.onSurfaceVariant, StudyColors.darkMutedText);
    expect(dark.colorScheme.error, StudyColors.darkError);
    expect(dark.cardTheme.color, StudyColors.darkSurface);
    expect(dark.dialogTheme.backgroundColor, StudyColors.darkSurface);
    expect(dark.bottomSheetTheme.modalBackgroundColor, StudyColors.darkSurface);
    expect(dark.extension<StudyPalette>()!.cyan, StudyColors.cyan);
    expect(dark.extension<StudyPalette>()!.turquoise, StudyColors.turquoise);
    expect(light.extension<StudyPalette>()!.cyan, StudyColors.cyan);
    expect(light.extension<StudyPalette>()!.turquoise, StudyColors.turquoise);
    expect(light.textTheme.bodyMedium?.fontFamily, StudyTypography.fontFamily);
    expect(dark.textTheme.titleLarge?.fontFamily, StudyTypography.fontFamily);
    expect(StudyTheme.light(localeCode: 'en').textTheme.bodyMedium?.fontFamily,
        StudyTypography.interFontFamily);
    expect(StudyTheme.dark(localeCode: 'en').textTheme.titleLarge?.fontFamily,
        StudyTypography.interFontFamily);
    expect(StudySpace.md, 16);
    expect(StudyRadius.control, 14);
  });

  test('night text tokens remain readable on canvas, cards, and reader pages',
      () {
    double contrast(Color first, Color second) {
      final a = first.computeLuminance();
      final b = second.computeLuminance();
      final lighter = a > b ? a : b;
      final darker = a > b ? b : a;
      return (lighter + 0.05) / (darker + 0.05);
    }

    for (final surface in [
      StudyColors.darkNavy,
      StudyColors.darkSurface,
      StudyColors.darkReaderSurface,
    ]) {
      expect(
          contrast(StudyColors.darkText, surface), greaterThanOrEqualTo(4.5));
      expect(contrast(StudyColors.darkMutedText, surface),
          greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('brand components mirror safely in Arabic and dark mode',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: StudyTheme.dark(),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: StudyGradientPanel(
            child: StudySectionHeader(
              icon: Icons.school,
              title: 'المواد الدراسية',
            ),
          ),
        ),
      ),
    ));

    expect(find.text('المواد الدراسية'), findsOneWidget);
    expect(find.byType(StudyGradientPanel), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('state view keeps retry reachable at large text scale and RTL',
      (tester) async {
    var retried = false;
    await tester.pumpWidget(MaterialApp(
      theme: StudyTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: Scaffold(
          body: StudyStateView(
        icon: Icons.cloud_off_outlined,
        title: 'تعذر التحميل',
        actionLabel: 'إعادة المحاولة',
        onAction: () => retried = true,
      )),
    ));
    expect(find.text('تعذر التحميل'), findsOneWidget);
    await tester.tap(find.text('إعادة المحاولة'));
    expect(retried, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('state view scrolls instead of overflowing in a short pane',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: StudyTheme.light(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            height: 100,
            child: StudyStateView(
              icon: Icons.cloud_off,
              title: 'Could not load',
              actionLabel: 'Retry',
              onAction: () {},
            ),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.text('Could not load'), findsOneWidget);
  });
}
