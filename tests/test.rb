require "../visitor/nodes"
require "../parser"

parser = Parser.new("3 + 4")
ast = parser.parse

runtime = Runtime.new
eval = EvaluatorVisitor.new(runtime)

result = ast.accept(eval)
puts result.value