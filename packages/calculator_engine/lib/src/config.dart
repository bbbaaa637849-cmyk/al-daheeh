enum AngleUnit { degrees, radians }

enum DisplayMode { automatic, decimal, scientific }

enum FractionDisplay { improper, mixed }

final class CalculationConfig {
  const CalculationConfig({
    this.angleUnit = AngleUnit.degrees,
    this.displayMode = DisplayMode.automatic,
    this.fractionDisplay = FractionDisplay.improper,
    this.allowComplex = false,
    this.significantDigits = 12,
    this.variables = const {},
  }) : assert(significantDigits >= 3 && significantDigits <= 15);

  final AngleUnit angleUnit;
  final DisplayMode displayMode;
  final FractionDisplay fractionDisplay;
  final bool allowComplex;
  final int significantDigits;
  final Map<String, double> variables;

  CalculationConfig copyWith({
    AngleUnit? angleUnit,
    DisplayMode? displayMode,
    FractionDisplay? fractionDisplay,
    bool? allowComplex,
    int? significantDigits,
    Map<String, double>? variables,
  }) {
    return CalculationConfig(
      angleUnit: angleUnit ?? this.angleUnit,
      displayMode: displayMode ?? this.displayMode,
      fractionDisplay: fractionDisplay ?? this.fractionDisplay,
      allowComplex: allowComplex ?? this.allowComplex,
      significantDigits: significantDigits ?? this.significantDigits,
      variables: variables ?? this.variables,
    );
  }
}
