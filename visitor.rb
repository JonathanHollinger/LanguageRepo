#TODO: Implement visitors and nodes.

class TokenVisitor
  def visit_integer_literal(node); end
  def visit_float_literal(node); end
  def visit_boolean_literal(node); end
  def visit_string_literal(node); end
  def visit_null_literal(node); end

  def visit_addition_operator(node); end
  def visit_subtraction_operator(node); end
  def visit_multiply_operator(node); end
  def visit_divide_operator(node); end
  def visit_modulo_operator(node); end
  def visit_exponent_operator(node); end
  def visit_negation_operator(node); end
end

class IntegerLiteral
  def accept(visitor)
    visitor.visit_integer_literal(self)
  end
end

class FloatLiteral
  def accept(visitor)
    visitor.visit_float_literal(self)
  end
end

class BooleanLiteral
  def accept(visitor)
    visitor.visit_boolean_literal(self)
  end
end

class StringLiteral
  def accept(visitor)
    visitor.visit_string_literal(self)
  end
end

class NullLiteral
  def accept(visitor)
    visitor.visit_null_literal(self)
  end
end
