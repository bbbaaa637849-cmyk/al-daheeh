import 'package:calculator_engine/src/errors.dart';
import 'package:calculator_engine/src/tokenizer/tokens.dart';

final class Tokenizer {
  const Tokenizer();

  List<Token> tokenize(String source) {
    final normalized = _normalize(source);
    final tokens = <Token>[];
    var index = 0;
    while (index < normalized.length) {
      final character = normalized[index];
      if (_isWhitespace(character)) {
        index += 1;
        continue;
      }
      if (_isDigit(character) || character == '.') {
        final start = index;
        var hasDigits = false;
        while (index < normalized.length && _isDigit(normalized[index])) {
          hasDigits = true;
          index += 1;
        }
        if (index < normalized.length && normalized[index] == '.') {
          index += 1;
          while (index < normalized.length && _isDigit(normalized[index])) {
            hasDigits = true;
            index += 1;
          }
        }
        if (!hasDigits) {
          throw CalculationException(
            CalculationErrorCode.invalidExpression,
            'A decimal point must be part of a number.',
            position: start,
          );
        }
        if (index < normalized.length &&
            (normalized[index] == 'e' || normalized[index] == 'E')) {
          final exponentMarker = index;
          index += 1;
          if (index < normalized.length &&
              (normalized[index] == '+' || normalized[index] == '-')) {
            index += 1;
          }
          final exponentStart = index;
          while (index < normalized.length && _isDigit(normalized[index])) {
            index += 1;
          }
          if (exponentStart == index) {
            throw CalculationException(
              CalculationErrorCode.invalidExpression,
              'Scientific notation requires an exponent.',
              position: exponentMarker,
            );
          }
        }
        tokens.add(
            Token(TokenKind.number, normalized.substring(start, index), start));
        continue;
      }
      if (_isIdentifierStart(character)) {
        final start = index;
        index += 1;
        while (
            index < normalized.length && _isIdentifierPart(normalized[index])) {
          index += 1;
        }
        tokens.add(
          Token(
            TokenKind.identifier,
            normalized.substring(start, index).toLowerCase(),
            start,
          ),
        );
        continue;
      }
      final kind = switch (character) {
        '+' => TokenKind.plus,
        '-' => TokenKind.minus,
        '*' => TokenKind.multiply,
        '/' => TokenKind.divide,
        '^' => TokenKind.power,
        '!' => TokenKind.factorial,
        '%' => TokenKind.percent,
        '(' => TokenKind.leftParenthesis,
        ')' => TokenKind.rightParenthesis,
        ',' => TokenKind.comma,
        _ => null,
      };
      if (kind == null) {
        throw CalculationException(
          CalculationErrorCode.invalidExpression,
          'Unsupported character "$character".',
          position: index,
        );
      }
      tokens.add(Token(kind, character, index));
      index += 1;
    }
    tokens.add(Token(TokenKind.end, '', normalized.length));
    return tokens;
  }

  String _normalize(String source) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    const easternDigits = '۰۱۲۳۴۵۶۷۸۹';
    final output = StringBuffer();
    for (final rune in source.runes) {
      final character = String.fromCharCode(rune);
      final arabicIndex = arabicDigits.indexOf(character);
      final easternIndex = easternDigits.indexOf(character);
      if (arabicIndex >= 0) {
        output.write(arabicIndex);
      } else if (easternIndex >= 0) {
        output.write(easternIndex);
      } else {
        output.write(
          switch (character) {
            '×' || '·' => '*',
            '÷' => '/',
            '−' || '–' => '-',
            'π' => 'pi',
            '²' => '^2',
            '³' => '^3',
            _ => character,
          },
        );
      }
    }
    return output.toString();
  }

  bool _isDigit(String value) =>
      value.codeUnitAt(0) >= 48 && value.codeUnitAt(0) <= 57;
  bool _isWhitespace(String value) => value.trim().isEmpty;
  bool _isIdentifierStart(String value) {
    final code = value.codeUnitAt(0);
    return code == 95 ||
        (code >= 65 && code <= 90) ||
        (code >= 97 && code <= 122);
  }

  bool _isIdentifierPart(String value) =>
      _isIdentifierStart(value) || _isDigit(value);
}
