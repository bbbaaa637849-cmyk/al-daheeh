import 'package:calculator_engine/src/errors.dart';
import 'package:calculator_engine/src/parser/ast.dart';
import 'package:calculator_engine/src/tokenizer/tokenizer.dart';
import 'package:calculator_engine/src/tokenizer/tokens.dart';

final class ExpressionParser {
  ExpressionParser(String source)
      : _tokens = const Tokenizer().tokenize(source);

  final List<Token> _tokens;
  var _index = 0;

  ExpressionNode parse() {
    if (_peek.kind == TokenKind.end) {
      throw const CalculationException(
        CalculationErrorCode.invalidExpression,
        'Enter an expression to calculate.',
        position: 0,
      );
    }
    final expression = _parseExpression(0);
    if (_peek.kind != TokenKind.end) {
      throw CalculationException(
        CalculationErrorCode.invalidExpression,
        'Unexpected token "${_peek.lexeme}".',
        position: _peek.position,
      );
    }
    return expression;
  }

  ExpressionNode _parseExpression(int minimumPrecedence) {
    var left = _parsePrefix();
    while (true) {
      if (_peek.kind == TokenKind.factorial ||
          _peek.kind == TokenKind.percent) {
        if (50 < minimumPrecedence) break;
        final operator = _advance();
        left = PostfixNode(operator.kind, left, operator.position);
        continue;
      }

      final explicit = _binaryPrecedence(_peek.kind);
      final implicit = explicit == null && _startsPrimary(_peek.kind);
      final precedence = explicit ?? (implicit ? 20 : null);
      if (precedence == null || precedence < minimumPrecedence) break;
      final operator = implicit
          ? Token(TokenKind.multiply, '*', _peek.position)
          : _advance();
      final rightAssociative = operator.kind == TokenKind.power;
      final right = _parseExpression(
        rightAssociative ? precedence : precedence + 1,
      );
      left = BinaryNode(operator.kind, left, right, operator.position);
    }
    return left;
  }

  ExpressionNode _parsePrefix() {
    final token = _advance();
    switch (token.kind) {
      case TokenKind.number:
        return NumberNode(token.lexeme, token.position);
      case TokenKind.identifier:
        if (_peek.kind != TokenKind.leftParenthesis) {
          return IdentifierNode(token.lexeme, token.position);
        }
        _advance();
        final arguments = <ExpressionNode>[];
        if (_peek.kind != TokenKind.rightParenthesis) {
          do {
            arguments.add(_parseExpression(0));
            if (_peek.kind != TokenKind.comma) break;
            _advance();
          } while (true);
        }
        _expect(TokenKind.rightParenthesis,
            'A function call requires a closing parenthesis.');
        return CallNode(token.lexeme, arguments, token.position);
      case TokenKind.plus:
      case TokenKind.minus:
        return UnaryNode(token.kind, _parseExpression(35), token.position);
      case TokenKind.leftParenthesis:
        final inner = _parseExpression(0);
        _expect(
            TokenKind.rightParenthesis, 'A closing parenthesis is missing.');
        return inner;
      default:
        throw CalculationException(
          CalculationErrorCode.invalidExpression,
          'Expected a number, constant, function, or parenthesis.',
          position: token.position,
        );
    }
  }

  int? _binaryPrecedence(TokenKind kind) => switch (kind) {
        TokenKind.plus || TokenKind.minus => 10,
        TokenKind.multiply || TokenKind.divide => 20,
        TokenKind.power => 40,
        _ => null,
      };

  bool _startsPrimary(TokenKind kind) =>
      kind == TokenKind.number ||
      kind == TokenKind.identifier ||
      kind == TokenKind.leftParenthesis;

  Token get _peek => _tokens[_index];
  Token _advance() => _tokens[_index++];

  void _expect(TokenKind kind, String message) {
    if (_peek.kind != kind) {
      throw CalculationException(
        CalculationErrorCode.invalidExpression,
        message,
        position: _peek.position,
      );
    }
    _advance();
  }
}
