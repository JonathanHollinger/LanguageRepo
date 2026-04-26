class EvaluatorVisitor
  def initialize(runtime)
    @runtime = runtime
  end

  def visit(node)
    node.accept(self)
  end

  # -------------------
  # Primitives
  # -------------------
  def visit_integer_primitive(n) = n
  def visit_float_primitive(n) = n
  def visit_boolean_primitive(n) = n
  def visit_string_primitive(n) = n
  def visit_null_primitive(n) = n

  # -------------------
  # Variables
  # -------------------
  def visit_var(n)
    @runtime.get_var(n.name)
  end

  def visit_assign(n)
    val = visit(n.value)
    @runtime.set_var(n.name, val)
    val
  end

  # -------------------
  # Arithmetic
  # -------------------
  def visit_add(n)
    l = visit(n.left)
    r = visit(n.right)
    numeric(l, r) { |a,b| a + b }
  end

  def visit_subtract(n)
    l = visit(n.left)
    r = visit(n.right)
    numeric(l, r) { |a,b| a - b }
  end

  def visit_multiply(n)
    l = visit(n.left)
    r = visit(n.right)
    numeric(l, r) { |a,b| a * b }
  end

  def visit_divide(n)
    l = visit(n.left)
    r = visit(n.right)

    lv = l.value.to_f
    rv = r.value.to_f

    result = if rv == 0.0
              Float::NAN
            else
              lv / rv
            end

    FloatPrimitive.new(result)
  end

  def visit_exponent(n)
    l = visit(n.left)
    r = visit(n.right)
    numeric(l, r) { |a,b| a ** b }
  end

  # -------------------
  # Comparison
  # -------------------
  def visit_equals(n)
    BooleanPrimitive.new(visit(n.left).value == visit(n.right).value)
  end

  def visit_less_than(n)
    BooleanPrimitive.new(visit(n.left).value < visit(n.right).value)
  end

  def visit_less_equal(n)
    BooleanPrimitive.new(visit(n.left).value <= visit(n.right).value)
  end

  def visit_greater_than(n)
    BooleanPrimitive.new(visit(n.left).value > visit(n.right).value)
  end

  def visit_greater_equal(n)
    BooleanPrimitive.new(visit(n.left).value >= visit(n.right).value)
  end

  # -------------------
  # Logical
  # -------------------
  def visit_and(n)
    l = visit(n.left)
    return BooleanPrimitive.new(false) unless l.value
    BooleanPrimitive.new(visit(n.right).value)
  end

  def visit_or(n)
    l = visit(n.left)
    return BooleanPrimitive.new(true) if l.value
    BooleanPrimitive.new(visit(n.right).value)
  end

  def visit_not(n)
    BooleanPrimitive.new(!visit(n.operand).value)
  end

  # -------------------
  # Unary
  # -------------------
  def visit_negation(n)
    v = visit(n.operand)
    numeric(v) { |a| -a }
  end

  # -------------------
  # Cast
  # -------------------
  def visit_cast(n)
    v = visit(n.operand)

    case n.target_type
    when :int
      IntegerPrimitive.new(v.value.to_i)
    when :double
      FloatPrimitive.new(v.value.to_f)
    when :bool
      BooleanPrimitive.new(!!v.value)
    when :string
      StringPrimitive.new(v.value.to_s)
    else
      raise "Invalid cast type: #{n.target_type}"
    end
  end

  # -------------------
  # Program
  # -------------------

  def visit_program(node)
    last = NullPrimitive.new

    node.statements.each do |stmt|
      last = visit(stmt)
    end

    last
  end

  # -------------------
  # Print
  # -------------------


  def visit_print(n)
    val = visit(n.value)

    # Send output to stdout (your TUI captures this)
    puts val.value

    NullPrimitive.new
  end

  private

  def numeric(l, r=nil)
    a = l.value
    b = r&.value

    if r
      if l.is_a?(FloatPrimitive) || r.is_a?(FloatPrimitive)
        FloatPrimitive.new(yield(a.to_f, b.to_f))
      else
        IntegerPrimitive.new(yield(a, b))
      end
    else
      yield(a)
    end
  end
end

