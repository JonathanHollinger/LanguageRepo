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
# Operator Nodes
# -------------------
class BinaryOperator
  attr_reader :left, :right

  def initialize(left, right)
    unless left.respond_to?(:accept) && right.respond_to?(:accept)
      raise ArgumentError, "Operands must be AST nodes"
    end

    @left = left
    @right = right
  end
end

class UnaryOperator
  attr_reader :operand

  def initialize(operand)
    unless operand.respond_to?(:accept)
      raise ArgumentError, "Operand must be AST node"
    end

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

class Exponent < BinaryOperator
  def accept(visitor)
    visitor.visit_exponent(self)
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
  def visit_integer_primitive(node); node; end
  def visit_float_primitive(node); node; end
  def visit_boolean_primitive(node); node; end
  def visit_string_primitive(node); node; end
  def visit_null_primitive(node); node; end

  # --- Arithmetic Operators ---
  def visit_add(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    unless (l.is_a?(IntegerPrimitive) || l.is_a?(FloatPrimitive) && (r.is_a?(IntegerPrimitive) || r.is_a?(FloatPrimitive)))
      raise "Type error"
    end
    if [l,r].all?{|n| n.is_a?(IntegerPrimitive)}
      IntegerPrimitive.new(l.value + r.value)
    else
      FloatPrimitive.new(l.value.to_f + r.value.to_f)
    end
  end

  def visit_subtract(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    unless (l.is_a?(IntegerPrimitive) || l.is_a?(FloatPrimitive) && (r.is_a?(IntegerPrimitive) || r.is_a?(FloatPrimitive)))
      raise "Type error"
    end
    if [l,r].all?{|n| n.is_a?(IntegerPrimitive)}
      IntegerPrimitive.new(l.value - r.value)
    else
      FloatPrimitive.new(l.value.to_f - r.value.to_f)
    end
  end

  def visit_multiply(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    unless (l.is_a?(IntegerPrimitive) || l.is_a?(FloatPrimitive) && (r.is_a?(IntegerPrimitive) || r.is_a?(FloatPrimitive)))
      raise "Type error"
    end
    if [l,r].all?{|n| n.is_a?(IntegerPrimitive)}
      IntegerPrimitive.new(l.value * r.value)
    else
      FloatPrimitive.new(l.value.to_f * r.value.to_f)
    end
  end

  def visit_divide(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    unless (l.is_a?(IntegerPrimitive) || l.is_a?(FloatPrimitive) && (r.is_a?(IntegerPrimitive) || r.is_a?(FloatPrimitive)))
      raise "Type error"
    end
    FloatPrimitive.new(l.value.to_f / r.value.to_f)
  end

  def visit_negation(node)
    op = node.operand.accept(self)
    if op.is_a?(IntegerPrimitive)
      IntegerPrimitive.new(-op.value)
    elsif op.is_a?(FloatPrimitive)
      FloatPrimitive.new(-op.value)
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
  def visit_integer_primitive(node); node.value.to_s; end
  def visit_float_primitive(node); node.value.to_s; end
  def visit_boolean_primitive(node); node.value.to_s; end
  def visit_string_primitive(node); "\"#{node.value}\""; end
  def visit_null_primitive(node); "null"; end

  # --- Arithmetic Operators ---
  def visit_add(node)
    "(#{node.left.accept(self)} + #{node.right.accept(self)})"
  end

  def visit_subtract(node)
    "(#{node.left.accept(self)} - #{node.right.accept(self)})"
  end

  def visit_multiply(node)
    "(#{node.left.accept(self)} * #{node.right.accept(self)})"
  end

  def visit_divide(node)
    "(#{node.left.accept(self)} / #{node.right.accept(self)})"
  end

  def visit_negation(node)
    "(-#{node.operand.accept(self)})"
  end

    # Variables
  def visit_var(node)
    node.name
  end

  def visit_assign(node)
    "(#{node.name} = #{node.value.accept(self)})"
  end

  # Program / Print
  def visit_print(node)
    "(print(#{node.value.accept(self)}))"
  end

  def visit_program(node)
    node.statements.map { |s| s.accept(self) }.join("; ")
  end

  # Modulo
  def visit_modulo(node)
    "(#{node.left.accept(self)} % #{node.right.accept(self)})"
  end

  # Bitwise
  def visit_bit_and(node)
    "(#{node.left.accept(self)} & #{node.right.accept(self)})"
  end

  def visit_bit_or(node)
    "(#{node.left.accept(self)} | #{node.right.accept(self)})"
  end

  def visit_bit_not(node)
    "(~#{node.operand.accept(self)})"
  end

  def visit_shift_left(node)
    "(#{node.left.accept(self)} << #{node.right.accept(self)})"
  end

  # Comparison
  def visit_equals(node)
    "(#{node.left.accept(self)} == #{node.right.accept(self)})"
  end

  def visit_less_equal(node)
    "(#{node.left.accept(self)} <= #{node.right.accept(self)})"
  end

  def visit_greater_than(node)
    "(#{node.left.accept(self)} > #{node.right.accept(self)})"
  end

  def visit_greater_equal(node)
    "(#{node.left.accept(self)} >= #{node.right.accept(self)})"
  end

  # Logical
  def visit_not(node)
    "(!#{node.operand.accept(self)})"
  end

  def visit_and(node)
    "(#{node.left.accept(self)} && #{node.right.accept(self)})"
  end

  # Casting
  def visit_cast(node)
    "(float(#{node.operand.accept(self)}))"
  end
end

# -------------------
# -------------------
# Extensions: Variables, Assignment, Program, Print
# -------------------
# -------------------

class Var 
  attr_reader :name
  def initialize(name); @name = name; end
  def accept(visitor); visitor.visit_var(self); end
end

class Assign 
  attr_reader :name, :value
  def initialize(name, value); @name = name; @value = value; end
  def accept(visitor); visitor.visit_assign(self); end
end

class Print 
  attr_reader :value
  def initialize(value); @value = value; end
  def accept(visitor); visitor.visit_print(self); end
end

class Program 
  attr_reader :statements
  def initialize(statements); @statements = statements; end
  def accept(visitor); visitor.visit_program(self); end
end

# -------------------
# Extensions: Bitwise, Modulo, Comparison, Logical, Casting
# -------------------

class Modulo < BinaryOperator; def accept(visitor); visitor.visit_modulo(self); end; end
class ShiftLeft < BinaryOperator; def accept(visitor); visitor.visit_shift_left(self); end; end
class BitAnd < BinaryOperator; def accept(visitor); visitor.visit_bit_and(self); end; end
class BitOr < BinaryOperator; def accept(visitor); visitor.visit_bit_or(self); end; end
class BitNot < UnaryOperator; def accept(visitor); visitor.visit_bit_not(self); end; end

class Equals < BinaryOperator; def accept(visitor); visitor.visit_equals(self); end; end
class LessEqual < BinaryOperator; def accept(visitor); visitor.visit_less_equal(self); end; end
class LessThan < BinaryOperator; def accept(visitor); visitor.visit_less(self); end; end
class GreaterThan < BinaryOperator; def accept(visitor); visitor.visit_greater_than(self); end; end
class GreaterEqual < BinaryOperator; def accept(visitor); visitor.visit_greater_equal(self); end; end

class Not < UnaryOperator; def accept(visitor); visitor.visit_not(self); end; end
class And < BinaryOperator; def accept(visitor); visitor.visit_and(self); end; end
class Or < BinaryOperator; def accept(visitor); visitor.visit_or(self); end; end

class Cast < UnaryOperator
  attr_reader :target_type
  def initialize(target_type, operand)
    super(operand)
    @target_type = target_type
  end
  def accept(visitor); visitor.visit_cast(self); end
end

# -------------------
# Extend EvaluatorVisitor for all new nodes
# -------------------
class EvaluatorVisitor
  # Variables
  def visit_var(node); @runtime.get_var(node.name); end
  def visit_assign(node)
    val = node.value.accept(self)
    @runtime.set_var(node.name, val)
    val
  end

  # Program / Print
  def visit_print(node)
    val = node.value.accept(self)
    puts val.value
    val
  end

  def visit_program(node)
    last = NullPrimitive.new
    node.statements.each { |stmt| last = stmt.accept(self) }
    last
  end

  # Modulo
  def visit_modulo(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    IntegerPrimitive.new(l.value % r.value)
  end

  # Bitwise
  def visit_bit_and(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    IntegerPrimitive.new(l.value & r.value)
  end

  def visit_bit_or(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    IntegerPrimitive.new(l.value | r.value)
  end

  def visit_bit_not(node)
    op = node.operand.accept(self)
    IntegerPrimitive.new(~op.value)
  end

  def visit_shift_left(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    IntegerPrimitive.new(l.value << r.value)
  end

  # Comparison
  def visit_equals(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    BooleanPrimitive.new(l.value == r.value)
  end

  def visit_less(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    BooleanPrimitive.new(l.value < r.value)
  end

  def visit_less_equal(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    BooleanPrimitive.new(l.value <= r.value)
  end

  def visit_greater_than(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    BooleanPrimitive.new(l.value > r.value)
  end

  def visit_greater_equal(node)
    l = node.left.accept(self)
    r = node.right.accept(self)
    BooleanPrimitive.new(l.value >= r.value)
  end

  # Logical
  def visit_not(node)
    op = node.operand.accept(self)
    BooleanPrimitive.new(!op.value)
  end

  def visit_and(node)
    l = node.left.accept(self)
    if !l.value
      return BooleanPrimitive.new(l.value)
    end
    r = node.right.accept(self)
    BooleanPrimitive.new(l.value && r.value)
  end

  def visit_or(node)
    l = node.left.accept(self)
    if l.value
      return BooleanPrimitive.new(l.value)
    end
    r = node.right.accept(self)
    BooleanPrimitive.new(l.value || r.value)
  end

    # Casting
  def visit_cast(node)
    op = node.operand.accept(self)

    if node.target_type == FloatPrimitive
      FloatPrimitive.new(op.value.to_f)
    elsif node.target_type == IntegerPrimitive
      IntegerPrimitive.new(op.value.to_i)
    else
      raise "Unknown cast type: #{node.target_type}"
    end
  end
end