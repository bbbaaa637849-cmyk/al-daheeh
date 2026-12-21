enum TokenKind {
  number,
  identifier,
  plus,
  minus,
  multiply,
  divide,
  power,
  factorial,
  percent,
  leftParenthesis,
  rightParenthesis,
  comma,
  end,
}

final class Token {
  const Token(this.kind, this.lexeme, this.position);

  final TokenKind kind;
  final String lexeme;
  final int position;
}
