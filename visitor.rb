# Base Node class
class Node
  def accept(visitor)
    raise NotImplementedError, "Subclasses must implement accept"
  end
end

# -------------------
# Primitive Nodes
# -------------------
class IntegerPrimitive < Node
  attr_reader :value
  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_integer_primitive(self)
  end
end

class FloatPrimitive < Node
  attr_reader :value
  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_float_primitive(self)
  end
end

class BooleanPrimitive < Node
  attr_reader :value
  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_boolean_primitive(self)
  end
end

class StringPrimitive < Node
  attr_reader :value
  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_string_primitive(self)
  end
end

class NullPrimitive < Node
  def accept(visitor)
    visitor.visit_null_primitive(self)
  end
end

# -------------------
# Operator Nodes
# -------------------
class BinaryOperator < Node
  attr_reader :left, :right
  def initialize(left, right)
    raise ArgumentError, "Operands must be AST nodes" unless left.is_a?(Node) && right.is_a?(Node)
    @left = left
    @right = right
  end
end

class UnaryOperator < Node
  attr_reader :operand
  def initialize(operand)
    raise ArgumentError, "Operand must be AST node" unless operand.is_a?(Node)
    @operand = operand
  end
end

# Arithmetic
class Add < BinaryOperator
  def accept(visitor)
    visitor.visit_add(self)
  end
end

class Subtract < BinaryOperator
  def accept(visitor)
    visitor.visit_subtract(self)
  end
end

class Multiply < BinaryOperator
  def accept(visitor)
    visitor.visit_multiply(self)
  end
end

class Divide < BinaryOperator
  def accept(visitor)
    visitor.visit_divide(self)
  end
end

class Negation < UnaryOperator
  def accept(visitor)
    visitor.visit_negation(self)
  end
end

# -------------------
# Runtime
# -------------------
class Runtime
  def initialize
    @variables = {}
  end

  def set_var(name, value)
    @variables[name] = value
  end

  def get_var(name)
    @variables[name] || raise("Undefined variable '#{name}'")
  end
end

# -------------------
# Evaluator Visitor
# -------------------
class EvaluatorVisitor
  def initialize(runtime)
    @runtime = runtime
  end

  # --- Primitives ---
  def visit_integer_primitive(node)
    node
  end

  def visit_float_primitive(node)
    node
  end

  def visit_boolean_primitive(node)
    node
  end

  def visit_string_primitive(node)
    node
  end

  def visit_null_primitive(node)
    node
  end

  # --- Arithmetic Operators ---
  def visit_add(node)
    left = node.left.accept(self)
    right = node.right.accept(self)

    if [left, right].all? { |n| n.is_a?(IntegerPrimitive) }
      IntegerPrimitive.new(left.value + right.value)
    else
      # Promote to float if either operand is float
      left_val = left.value.to_f
      right_val = right.value.to_f
      FloatPrimitive.new(left_val + right_val)
    end
  end

  def visit_subtract(node)
    left = node.left.accept(self)
    right = node.right.accept(self)
    if [left, right].all? { |n| n.is_a?(IntegerPrimitive) }
      IntegerPrimitive.new(left.value - right.value)
    else
      FloatPrimitive.new(left.value.to_f - right.value.to_f)
    end
  end

  def visit_multiply(node)
    left = node.left.accept(self)
    right = node.right.accept(self)
    if [left, right].all? { |n| n.is_a?(IntegerPrimitive) }
      IntegerPrimitive.new(left.value * right.value)
    else
      FloatPrimitive.new(left.value.to_f * right.value.to_f)
    end
  end

  def visit_divide(node)
    left = node.left.accept(self)
    right = node.right.accept(self)
    # Always float division
    FloatPrimitive.new(left.value.to_f / right.value.to_f)
  end

  def visit_negation(node)
    operand = node.operand.accept(self)
    if operand.is_a?(IntegerPrimitive)
      IntegerPrimitive.new(-operand.value)
    elsif operand.is_a?(FloatPrimitive)
      FloatPrimitive.new(-operand.value)
    else
      raise "Negation only supports numeric operands"
    end
  end
end

# -------------------
# Translater Visitor
# -------------------
class TranslaterVisitor
  # --- Primitives ---
  def visit_integer_primitive(node)
    node.value.to_s
  end

  def visit_float_primitive(node)
    node.value.to_s
  end

  def visit_boolean_primitive(node)
    node.value.to_s
  end

  def visit_string_primitive(node)
    "\"#{node.value}\""
  end

  def visit_null_primitive(node)
    "null"
  end

  # --- Arithmetic Operators ---
  def visit_add(node)
    left = node.left.accept(self)
    right = node.right.accept(self)
    "(#{left} + #{right})"
  end

  def visit_subtract(node)
    left = node.left.accept(self)
    right = node.right.accept(self)
    "(#{left} - #{right})"
  end

  def visit_multiply(node)
    left = node.left.accept(self)
    right = node.right.accept(self)
    "(#{left} * #{right})"
  end

  def visit_divide(node)
    left = node.left.accept(self)
    right = node.right.accept(self)
    "(#{left} / #{right})"
  end

  def visit_negation(node)
    operand = node.operand.accept(self)
    "(-#{operand})"
  end
end

# -------------------
# Example Usage
# -------------------
tree = Add.new(
  IntegerPrimitive.new(3),
  Multiply.new(IntegerPrimitive.new(2), IntegerPrimitive.new(5))
)

translator = TranslaterVisitor.new
puts tree.accept(translator)  # => (3 + (2 * 5))