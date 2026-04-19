require "../visitor/runtime"
require "../visitor/evaluator"
require "../visitor/translator"
# -------------------
# Primitive Nodes
# -------------------

class IntegerPrimitive
  attr_reader :value

  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_integer_primitive(self)
  end
end


class FloatPrimitive
  attr_reader :value

  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_float_primitive(self)
  end
end


class BooleanPrimitive
  attr_reader :value

  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_boolean_primitive(self)
  end
end


class StringPrimitive
  attr_reader :value

  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_string_primitive(self)
  end
end


class NullPrimitive
  def accept(visitor)
    visitor.visit_null_primitive(self)
  end
end

# -------------------
# Base AST Nodes
# -------------------

class BinaryOperator
  attr_reader :left, :right

  def initialize(left, right)
    raise ArgumentError, "Operands must be AST nodes" unless left.respond_to?(:accept) && right.respond_to?(:accept)

    @left = left
    @right = right
  end
end


class UnaryOperator
  attr_reader :operand

  def initialize(operand)
    raise ArgumentError, "Operand must be AST node" unless operand.respond_to?(:accept)

    @operand = operand
  end
end

# -------------------
# Arithmetic
# -------------------

class Add < BinaryOperator
  def accept(visitor) = visitor.visit_add(self)
end

class Subtract < BinaryOperator
  def accept(visitor) = visitor.visit_subtract(self)
end

class Multiply < BinaryOperator
  def accept(visitor) = visitor.visit_multiply(self)
end

class Divide < BinaryOperator
  def accept(visitor) = visitor.visit_divide(self)
end

class Exponent < BinaryOperator
  def accept(visitor) = visitor.visit_exponent(self)
end

class Modulo < BinaryOperator
  def accept(visitor) = visitor.visit_modulo(self)
end

class Negation < UnaryOperator
  def accept(visitor) = visitor.visit_negation(self)
end

# -------------------
# Bitwise
# -------------------

class BitAnd < BinaryOperator
  def accept(visitor) = visitor.visit_bit_and(self)
end

class BitOr < BinaryOperator
  def accept(visitor) = visitor.visit_bit_or(self)
end

class BitNot < UnaryOperator
  def accept(visitor) = visitor.visit_bit_not(self)
end

class ShiftLeft < BinaryOperator
  def accept(visitor) = visitor.visit_shift_left(self)
end

# -------------------
# Comparison
# -------------------

class Equals < BinaryOperator
  def accept(visitor) = visitor.visit_equals(self)
end

class LessThan < BinaryOperator
  def accept(visitor) = visitor.visit_less(self)
end

class LessEqual < BinaryOperator
  def accept(visitor) = visitor.visit_less_equal(self)
end

class GreaterThan < BinaryOperator
  def accept(visitor) = visitor.visit_greater_than(self)
end

class GreaterEqual < BinaryOperator
  def accept(visitor) = visitor.visit_greater_equal(self)
end

# -------------------
# Logical
# -------------------

class Not < UnaryOperator
  def accept(visitor) = visitor.visit_not(self)
end

class And < BinaryOperator
  def accept(visitor) = visitor.visit_and(self)
end

class Or < BinaryOperator
  def accept(visitor) = visitor.visit_or(self)
end

# -------------------
# Variables / Program
# -------------------

class Var
  attr_reader :name

  def initialize(name)
    @name = name
  end

  def accept(visitor)
    visitor.visit_var(self)
  end
end


class Assign
  attr_reader :name, :value

  def initialize(name, value)
    @name = name
    @value = value
  end

  def accept(visitor)
    visitor.visit_assign(self)
  end
end


class Print
  attr_reader :value

  def initialize(value)
    @value = value
  end

  def accept(visitor)
    visitor.visit_print(self)
  end
end


class Program
  attr_reader :statements

  def initialize(statements)
    @statements = statements
  end

  def accept(visitor)
    visitor.visit_program(self)
  end
end

# -------------------
# Casting
# -------------------

class Cast < UnaryOperator
  attr_reader :target_type

  def initialize(type, operand)
    super(operand)
    @target_type = type # :int, :double, :bool, :string
  end

  def accept(visitor)
    visitor.visit_cast(self)
  end
end

# -------------------
# Runtime (kept minimal, no evaluation logic)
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