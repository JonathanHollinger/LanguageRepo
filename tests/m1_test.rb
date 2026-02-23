require_relative "../visitor"

# -------------------
# Simple assert helper
# -------------------
def assert(msg, &block)
  raise "Assertion failed: #{msg}" unless block.call
end

# -------------------
# Setup runtime and visitors
# -------------------
runtime = Runtime.new
evaluator = EvaluatorVisitor.new(runtime)
translator = TranslaterVisitor.new

# -------------------
# 1. Expression Tests
# -------------------

# (7 * 4 + 3) % 12
expr1 = Modulo.new(
  Add.new(
    Multiply.new(IntegerPrimitive.new(7), IntegerPrimitive.new(4)),
    IntegerPrimitive.new(3)
  ),
  IntegerPrimitive.new(12)
)
result1 = expr1.accept(evaluator)
translation1 = expr1.accept(translator)

assert("expr1 value") { result1.value == 7 }
assert("expr1 translation") { translation1 == "(((7 * 4) + 3) % 12)" }

# a * b with variables
runtime.set_var("a", IntegerPrimitive.new(5))
runtime.set_var("b", IntegerPrimitive.new(6))
expr2 = Multiply.new(Var.new("a"), Var.new("b"))
result2 = expr2.accept(evaluator)
translation2 = expr2.accept(translator)
assert("expr2 value") { result2.value == 30 }
assert("expr2 translation") { translation2 == "(a * b)" }

# i << 3
runtime.set_var("i", IntegerPrimitive.new(2))
expr3 = ShiftLeft.new(Var.new("i"), IntegerPrimitive.new(3))
result3 = expr3.accept(evaluator)
translation3 = expr3.accept(translator)
assert("expr3 value") { result3.value == 16 }
assert("expr3 translation") { translation3 == "(i << 3)" }

# j == j + 0
runtime.set_var("j", IntegerPrimitive.new(10))
expr4 = Equals.new(Var.new("j"), Add.new(Var.new("j"), IntegerPrimitive.new(0)))
result4 = expr4.accept(evaluator)
translation4 = expr4.accept(translator)
assert("expr4 value") { result4.value == true }
assert("expr4 translation") { translation4 == "(j == (j + 0))" }

# !(3.3 > 3.2)
expr5 = Not.new(GreaterThan.new(FloatPrimitive.new(3.3), FloatPrimitive.new(3.2)))
result5 = expr5.accept(evaluator)
translation5 = expr5.accept(translator)
assert("expr5 value") { result5.value == false }
assert("expr5 translation") { translation5 == "(!(3.3 > 3.2))" }

# --(6 * 8)
expr6 = Negation.new(Negation.new(Multiply.new(IntegerPrimitive.new(6), IntegerPrimitive.new(8))))
result6 = expr6.accept(evaluator)
translation6 = expr6.accept(translator)
assert("expr6 value") { result6.value == 48 }
assert("expr6 translation") { translation6 == "(-(-(6 * 8)))" }

# ~5 | ~8
expr7 = BitOr.new(BitNot.new(IntegerPrimitive.new(5)), BitNot.new(IntegerPrimitive.new(8)))
result7 = expr7.accept(evaluator)
translation7 = expr7.accept(translator)
assert("expr7 value") { result7.value == -1 }
assert("expr7 translation") { translation7 == "((~5) | (~8))" }

Float(7) / 2
expr8 = Divide.new(Cast.new(FloatPrimitive, IntegerPrimitive.new(7)), IntegerPrimitive.new(2))
result8 = expr8.accept(evaluator)
translation8 = expr8.accept(translator)
assert("expr8 value") { result8.value == 3.5 }
assert("expr8 translation") { translation8 == "((float(7)) / 2)" }

# n = 9 & 3
expr9 = Assign.new("n", BitAnd.new(IntegerPrimitive.new(9), IntegerPrimitive.new(3)))
result9 = expr9.accept(evaluator)
translation9 = expr9.accept(translator)
assert("expr9 value") { result9.value == 1 }
assert("expr9 translation") { translation9 == "(n = (9 & 3))" }

# -------------------
# 2. Multi-statement Programs
# -------------------

# x = 17; print x
prog1 = Program.new([
  Assign.new("x", IntegerPrimitive.new(17)),
  Print.new(Var.new("x"))
])
prog1_result = prog1.accept(evaluator)
prog1_translation = prog1.accept(translator)
assert("prog1 last value") { prog1_result.value == 17 }
assert("prog1 translation") { prog1_translation == "(x = 17); (print(x))" }

# count = 6 << 1; delta = 3; count = count + delta; print count
prog2 = Program.new([
  Assign.new("count", ShiftLeft.new(IntegerPrimitive.new(6), IntegerPrimitive.new(1))),
  Assign.new("delta", IntegerPrimitive.new(3)),
  Assign.new("count", Add.new(Var.new("count"), Var.new("delta"))),
  Print.new(Var.new("count"))
])
prog2_result = prog2.accept(evaluator)
prog2_translation = prog2.accept(translator)
assert("prog2 last value") { prog2_result.value == 15 }
assert("prog2 translation") { prog2_translation == "(count = (6 << 1)); (delta = 3); (count = (count + delta)); (print(count))" }

# n = 18; print n <= 18; print 13 <= n && n <= 16; print -(n ** 2)
prog3 = Program.new([
  Assign.new("n", IntegerPrimitive.new(18)),
  Print.new(LessEqual.new(Var.new("n"), IntegerPrimitive.new(18))),
  Print.new(And.new(LessEqual.new(IntegerPrimitive.new(13), Var.new("n")), LessEqual.new(Var.new("n"), IntegerPrimitive.new(16)))),
  Print.new(Negation.new(Multiply.new(Var.new("n"), Var.new("n"))))
])
prog3_result = prog3.accept(evaluator)
prog3_translation = prog3.accept(translator)
assert("prog3 last value") { prog3_result.value == -324 }
assert("prog3 translation") do
  prog3_translation == "(n = 18); (print((n <= 18))); (print(((13 <= n) && (n <= 16)))); (print((-(n * n))))"
end

# -------------------
# 3. Typecheck Failures
# -------------------
type_errors = []

begin
  ShiftLeft.new(FloatPrimitive.new(7.5), IntegerPrimitive.new(2)).accept(evaluator)
rescue
  type_errors << "7.5 << 2"
end

begin
  GreaterEqual.new(BooleanPrimitive.new(true), IntegerPrimitive.new(10)).accept(evaluator)
rescue
  type_errors << "true >= 10"
end

begin
  Divide.new(StringPrimitive.new("fooo"), IntegerPrimitive.new(3)).accept(evaluator)
rescue
  type_errors << '"fooo" / 3'
end

# Build AST
ast = Cast.new(
  IntegerPrimitive,                 # target type
  FloatPrimitive.new(3.7)           # expression being cast
)


r = ast.accept(evaluator)

puts r.class        # => IntegerPrimitive
puts r.value        # => 3

p ['"fooo" / 3', '7.5 << 2', 'true >= 10'].sort 
assert("type errors detected") { type_errors.sort == ['"fooo" / 3', '7.5 << 2', 'true >= 10'].sort }

puts "All tests passed ✅"