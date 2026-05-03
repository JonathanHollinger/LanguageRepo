class EvaluatorVisitor

  class BreakSignal < StandardError; end

  def initialize(runtime)
    @runtime = runtime
    @functions = {}
    @scopes = [runtime] # stack of runtimes
  end

  def visit(n)
    n.accept(self)
  end
  # -------------------
  # Scope Helpers
  # -------------------
  def current_scope
    @scopes.last
  end

  def push_scope
    @scopes.push(Runtime.new)
  end

  def pop_scope
    @scopes.pop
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
    @scopes.reverse_each do |scope|
      begin
        return scope.get_var(n.name)
      rescue
        next
      end
    end
    raise "Undefined variable '#{n.name}'"
  end

  def visit_assign(n)
    val = visit(n.value)

    # find scope where variable already exists
    @scopes.reverse_each do |scope|
      if scope.instance_variable_defined?(:@vars) && scope.instance_variable_get(:@vars).key?(n.name)
        scope.set_var(n.name, val)
        return val
      end

      # fallback: Runtime API check
      begin
        scope.get_var(n.name)
        scope.set_var(n.name, val)
        return val
      rescue
        next
      end
    end

    # if not found, define in current scope
    current_scope.set_var(n.name, val)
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

  def visit_program(n)
    last = NullPrimitive.new

    n.statements.each do |stmt|
      last = visit(stmt)
    end

    last
  end

  # -------------------
  # Print
  # -------------------


  def visit_print(n)
    val = visit(n.value)

    puts val.value

    NullPrimitive.new
  end

  # -------------------
  # Control Flow
  # -------------------

  def visit_block(node)
    push_scope
    begin
      visit(node.program)
    ensure
      pop_scope
    end
  end

  def visit_if(n)
    cond = visit(n.condition)

    if cond.value
      visit(n.then_block)
    elsif n.else_branch
      visit(n.else_branch)
    else
      NullPrimitive.new
    end
  end

  def visit_while(node)
    result = NullPrimitive.new

    while visit(node.condition).value
      begin
        result = visit(node.block)
      rescue BreakSignal
        break
      end
    end

    result
  end

  def visit_for(node)
    push_scope

    visit(node.init)
    result = NullPrimitive.new

    while visit(node.condition).value
      begin
        result = visit(node.block)
      rescue BreakSignal
        break
      end

      visit(node.step)
    end

    pop_scope
    result
  end
  # -------------------
  # Functions
  # -------------------
  def visit_function_decl(n)
    @functions[n.name] = n
    NullPrimitive.new
  end

  def visit_function_call(n)
    fn = @functions[n.name]
    raise "Undefined function '#{n.name}'" unless fn

    raise "Argument count mismatch" unless fn.params.length == n.args.length

    push_scope

    fn.params.zip(n.args).each do |param, arg|
      value = visit(arg)
      current_scope.set_var(param, value)
    end

    result = visit(fn.body)

    pop_scope
    result
  end

  def visit_break(_n)
    raise BreakSignal
  end

  # -------------------
  # Arrays
  # -------------------
  def visit_array_primitive(n)
    ArrayPrimitive.new(n.value.map { |v| visit(v) })
  end

  def visit_array_access(n)
    arr = visit(n.array)
    idx = visit(n.index)

    unless arr.is_a?(ArrayPrimitive)
      raise "Trying to index non-array"
    end

    arr.value[idx.value]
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
