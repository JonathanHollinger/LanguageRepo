class TranslatorVisitor

  def visit_integer_primitive(n); n.value.to_s; end
  def visit_float_primitive(n); n.value.to_s; end
  def visit_boolean_primitive(n); n.value ? "True" : "False"; end
  def visit_string_primitive(n); "\"#{n.value}\""; end
  def visit_null_primitive(n); "None"; end

  def binary(n, op)
    "(#{n.left.accept(self)} #{op} #{n.right.accept(self)})"
  end

  def visit_add(n); binary(n, "+"); end
  def visit_subtract(n); binary(n, "-"); end
  def visit_multiply(n); binary(n, "*"); end
  def visit_divide(n); binary(n, "/"); end
  def visit_modulo(n); binary(n, "%"); end
  def visit_exponent(n); binary(n, "^"); end
  def visit_shift_left(n); binary(n, "<<"); end
  def visit_bit_and(n); binary(n, "&"); end
  def visit_bit_or(n); binary(n, "|"); end
  def visit_equals(n); binary(n, "=="); end
  def visit_less_equal(n); binary(n, "<="); end
  def visit_greater_than(n); binary(n, ">"); end
  def visit_greater_equal(n); binary(n, ">="); end
  def visit_and(n); binary(n, "and"); end
  def visit_or(n); binary(n, "or"); end

  def visit_negation(n); "(-#{n.operand.accept(self)})"; end
  def visit_not(n); "(not #{n.operand.accept(self)})"; end
  def visit_bit_not(n); "(~#{n.operand.accept(self)})"; end

  def visit_var(n); n.name; end
  def visit_assign(n); "#{n.name} = #{n.value.accept(self)}"; end
  def visit_print(n); "print(#{n.value.accept(self)})"; end
  def visit_program(n)
    n.statements.map { |s| s.accept(self) }.join("\n")
  end

  def visit_cast(n)
    if n.target_type == FloatPrimitive
      "float(#{n.operand.accept(self)})"
    else
      "int(#{n.operand.accept(self)})"
    end
  end
end