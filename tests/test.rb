require "../visitor/nodes"


ast = Print.new(Modulo.new(Multiply.new(IntegerPrimitive.new(2), FloatPrimitive.new(5.5)), IntegerPrimitive.new(2)))
runtime = Runtime.new
evaluator = EvaluatorVisitor.new(runtime)
translator = TranslaterVisitor.new

p ast.accept(translator)
ast.accept(evaluator)