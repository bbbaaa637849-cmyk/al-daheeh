import 'package:calculator_engine/src/tokenizer/tokens.dart';

sealed class ExpressionNode {
  const ExpressionNode(this.position);

  final int position;
}

final class NumberNode extends ExpressionNode {
  const NumberNode(this.raw, super.position);
  final String raw;
}

final class IdentifierNode extends ExpressionNode {
  const IdentifierNode(this.name, super.position);
  final String name;
}

final class UnaryNode extends ExpressionNode {
  const UnaryNode(this.operatorKind, this.operand, super.position);
  final TokenKind operatorKind;
  final ExpressionNode operand;
}

final class BinaryNode extends ExpressionNode {
  const BinaryNode(
    this.operatorKind,
    this.left,
    this.right,
    super.position,
  );
  final TokenKind operatorKind;
  final ExpressionNode left;
  final ExpressionNode right;
}

final class PostfixNode extends ExpressionNode {
  const PostfixNode(this.operatorKind, this.operand, super.position);
  final TokenKind operatorKind;
  final ExpressionNode operand;
}

final class CallNode extends ExpressionNode {
  const CallNode(this.name, this.arguments, super.position);
  final String name;
  final List<ExpressionNode> arguments;
}
