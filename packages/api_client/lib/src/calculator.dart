final class SymbolicValueDto {
  const SymbolicValueDto({
    required this.exact,
    required this.real,
    required this.imaginary,
  });

  factory SymbolicValueDto.fromJson(Map<String, Object?> json) {
    return SymbolicValueDto(
      exact: _string(json, 'exact'),
      real: _number(json, 'real'),
      imaginary: _number(json, 'imaginary'),
    );
  }

  final String exact;
  final double real;
  final double imaginary;
}

final class PolynomialSolveResultDto {
  const PolynomialSolveResultDto({
    required this.variable,
    required this.degree,
    required this.solutions,
  });

  factory PolynomialSolveResultDto.fromJson(Map<String, Object?> json) {
    return PolynomialSolveResultDto(
      variable: _string(json, 'variable'),
      degree: _integer(json, 'degree'),
      solutions: _objectList(json, 'solutions')
          .map(SymbolicValueDto.fromJson)
          .toList(growable: false),
    );
  }

  final String variable;
  final int degree;
  final List<SymbolicValueDto> solutions;
}

final class NamedSymbolicValueDto {
  const NamedSymbolicValueDto({required this.variable, required this.value});

  factory NamedSymbolicValueDto.fromJson(Map<String, Object?> json) {
    final value = json['value'];
    if (value is! Map<String, Object?>) {
      throw const FormatException('Expected "value" to be an object.');
    }
    return NamedSymbolicValueDto(
      variable: _string(json, 'variable'),
      value: SymbolicValueDto.fromJson(value),
    );
  }

  final String variable;
  final SymbolicValueDto value;
}

final class LinearSystemSolveResultDto {
  const LinearSystemSolveResultDto({required this.solutions});

  factory LinearSystemSolveResultDto.fromJson(Map<String, Object?> json) {
    return LinearSystemSolveResultDto(
      solutions: _objectList(json, 'solutions')
          .map(NamedSymbolicValueDto.fromJson)
          .toList(growable: false),
    );
  }

  final List<NamedSymbolicValueDto> solutions;
}

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

int _integer(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer.');
  }
  return value;
}

double _number(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! num) {
    throw FormatException('Expected "$key" to be a number.');
  }
  return value.toDouble();
}

List<Map<String, Object?>> _objectList(
  Map<String, Object?> json,
  String key,
) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('Expected "$key" to be an array.');
  }
  return value.map((item) {
    if (item is! Map<String, Object?>) {
      throw FormatException('Expected every "$key" item to be an object.');
    }
    return item;
  }).toList(growable: false);
}
