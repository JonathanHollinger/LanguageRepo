class EvaluatorVisitor
  def initialize(runtime)
    @runtime = runtime
  end

  # -------------------
  # Helpers (reduce redundancy)
  # -------------------

  def numeric?(node)
    node.is_a?(IntegerPrimitive) || node.is_a?(FloatPrimitive)
  end

  def ensure_numeric!(l, r=nil)
    raise "Type error: expected numeric" unless numeric?(l)
    if r
      raise "Type error: expected numeric" unless numeric?(r)
    end
  end

  def ensure_integer!(l, r=nil)
    raise "Type error: expected integer" unless l.is_a?(IntegerPrimitive)
    if r
      raise "Type error: expected integer" unless r.is_a?(IntegerPrimitive)
    end
  end

  def ensure_boolean!(node)
    raise "Type error: expected boolean" unless node.is_a?(BooleanPrimitive)
  end

  def numeric_result(l, r)
    if l.is_a?(IntegerPrimitive) && r.is_a?(IntegerPrimitive)
      yield(:int)
    else
      yield(:float)
    end
  end

  # -------------------
  # Primitives
  # -------------------

  def visit_integer_primitive(n); n; end
  def visit_float_primitive(n); n; end
  def visit_boolean_primitive(n); n; end
  def visit_string_primitive(n); n; end
  def visit_null_primitive(n); n; end

  # -------------------
  # Arithmetic
  # -------------------

  def visit_add(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_numeric!(l,r)

    numeric_result(l,r) do |type|
      if type == :int
        IntegerPrimitive.new(l.value + r.value)
      else
        FloatPrimitive.new(l.value.to_f + r.value.to_f)
      end
    end
  end

  def visit_subtract(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_numeric!(l,r)

    numeric_result(l,r) do |type|
      if type == :int
        IntegerPrimitive.new(l.value - r.value)
      else
        FloatPrimitive.new(l.value.to_f - r.value.to_f)
      end
    end
  end

  def visit_multiply(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_numeric!(l,r)

    numeric_result(l,r) do |type|
      if type == :int
        IntegerPrimitive.new(l.value * r.value)
      else
        FloatPrimitive.new(l.value.to_f * r.value.to_f)
      end
    end
  end

  def visit_divide(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_numeric!(l,r)
    FloatPrimitive.new(l.value.to_f / r.value.to_f)
  end

  def visit_negation(n)
    op = n.operand.accept(self)
    ensure_numeric!(op)

    if op.is_a?(IntegerPrimitive)
      IntegerPrimitive.new(-op.value)
    else
      FloatPrimitive.new(-op.value)
    end
  end

  def visit_modulo(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_integer!(l,r)
    IntegerPrimitive.new(l.value % r.value)
  end

  def visit_exponent(node)
    l = node.left.accept(self)
    r = node.right.accept(self)

    ensure_numeric!(l,r)

    result = l.value ** r.value

    if result.is_a?(Integer)
      IntegerPrimitive.new(result)
    else
      FloatPrimitive.new(result)
    end
  end

  # -------------------
  # Bitwise
  # -------------------

  def visit_bit_and(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_integer!(l,r)
    IntegerPrimitive.new(l.value & r.value)
  end

  def visit_bit_or(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_integer!(l,r)
    IntegerPrimitive.new(l.value | r.value)
  end

  def visit_bit_not(n)
    op = n.operand.accept(self)
    ensure_integer!(op)
    IntegerPrimitive.new(~op.value)
  end

  def visit_shift_left(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_integer!(l,r)
    IntegerPrimitive.new(l.value << r.value)
  end

  # -------------------
  # Comparison
  # -------------------

  def visit_equals(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    BooleanPrimitive.new(l.value == r.value)
  end

  def visit_less_equal(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_numeric!(l,r)
    BooleanPrimitive.new(l.value <= r.value)
  end

  def visit_greater_than(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_numeric!(l,r)
    BooleanPrimitive.new(l.value > r.value)
  end

  def visit_greater_equal(n)
    l = n.left.accept(self)
    r = n.right.accept(self)
    ensure_numeric!(l,r)
    BooleanPrimitive.new(l.value >= r.value)
  end

  # -------------------
  # Logical (short-circuit)
  # -------------------

  def visit_not(n)
    op = n.operand.accept(self)
    ensure_boolean!(op)
    BooleanPrimitive.new(!op.value)
  end

  def visit_and(n)
    l = n.left.accept(self)
    ensure_boolean!(l)

    return BooleanPrimitive.new(false) unless l.value

    r = n.right.accept(self)
    ensure_boolean!(r)

    BooleanPrimitive.new(r.value)
  end

  def visit_or(n)
    l = n.left.accept(self)
    ensure_boolean!(l)

    return BooleanPrimitive.new(true) if l.value

    r = n.right.accept(self)
    ensure_boolean!(r)

    BooleanPrimitive.new(r.value)
  end

  # -------------------
  # Variables / Program
  # -------------------

  def visit_var(n); @runtime.get_var(n.name); end

  def visit_assign(n)
    val = n.value.accept(self)
    @runtime.set_var(n.name, val)
    val
  end

  def visit_print(n)
    val = n.value.accept(self)
    puts val.value
    val
  end

  def visit_program(n)
    last = NullPrimitive.new
    n.statements.each { |s| last = s.accept(self) }
    last
  end

  # -------------------
  # Casting
  # -------------------

  def visit_cast(n)
    op = n.operand.accept(self)

    case n.target_type
    when FloatPrimitive
      FloatPrimitive.new(op.value.to_f)
    when IntegerPrimitive
      IntegerPrimitive.new(op.value.to_i)
    else
      raise "Unknown cast type"
    end
  end
end