# TODO: Implement visitors and nodes.

class TokenVisitor
  def visit_integer_primative(node); end
  def visit_float_primative(node); end
  def visit_boolean_primative(node); end
  def visit_string_primative(node); end
  def visit_null_primative(node); end

  def visit_add(node); end
  def visit_subtract(node); end
  def visit_multiply(node); end
  def visit_divide(node); end
  def visit_modulo(node); end
  def visit_exponent(node); end
  def visit_negation(node); end
end

class Node
  def accept(visitor)
    raise NotImplementedError, "Subclasses must implement accept"
  end
end

class IntegerPrimative < Node
  attr_reader :value

  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_integer_primative(self)
  end
end

class FloatPrimative < Node
  attr_reader :value

  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_float_primative(self)
  end
end

class BooleanPrimative < Node
  attr_reader :value

  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_boolean_primative(self)
  end
end

class StringPrimative < Node
  attr_reader :value

  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_string_primative(self)
  end
end

class NullPrimative < Node
  def accept(visitor)
    visitor.visit_null_primative(self)
  end
end

class BinaryOperator < Node
  attr_reader :left, :right

  def initialize(left, right)
    unless left.is_a?(Node) && right.is_a?(Node)
      raise ArgumentError, "Operands must be AST nodes"
    end

    @left = left
    @right = right
  end
end

class UnaryOperator < Node
  attr_reader :operand

  def initialize(operand)
    unless operand.is_a?(Node)
      raise ArgumentError, "Operand must be an AST node"
    end

    @operand = operand
  end
end

class Add < BinaryOperator
  def accept(visitor)
    visitor.visit_addition_operator(self)
  end
end

class Subtract < BinaryOperator
  def accept(visitor)
    visitor.visit_subtraction_operator(self)
  end
end

class Multiply < BinaryOperator
  def accept(visitor)
    visitor.visit_multiply_operator(self)
  end
end

class Divide < BinaryOperator
  def accept(visitor)
    visitor.visit_divide_operator(self)
  end
end

class Modulo < BinaryOperator
  def accept(visitor)
    visitor.visit_modulo_operator(self)
  end
end

class Exponent < BinaryOperator
  def accept(visitor)
    visitor.visit_exponent_operator(self)
  end
end

class Negation < UnaryOperator
  def accept(visitor)
    visitor.visit_negation_operator(self)
  end
end

class EvaluatorVisitor < TokenVisitor
  def visit_integer_primative(node)
    node.value
  end

  def visit_float_primative(node)
    node.value
  end

  def visit_boolean_primative(node)
    node.value
  end

  def visit_string_primative(node)
    node.value
  end

  def visit_null_primative(node)
    nil
  end

  def visit_addition_operator(node)
    node.left.accept(self) + node.right.accept(self)
  end

  def visit_subtraction_operator(node)
    node.left.accept(self) - node.right.accept(self)
  end

  def visit_multiply_operator(node)
    node.left.accept(self) * node.right.accept(self)
  end

  def visit_divide_operator(node)
    node.left.accept(self) / node.right.accept(self)
  end

  def visit_modulo_operator(node)
    node.left.accept(self) % node.right.accept(self)
  end

  def visit_exponent_operator(node)
    node.left.accept(self) ** node.right.accept(self)
  end

  def visit_negation_operator(node)
    -node.operand.accept(self)
  end
end