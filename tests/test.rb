require "../visitor/nodes"
require "../parser"
lexer = Lexer.new("x = 2 ^ int(3.7)")
lexer.tokens.each do |t|
  p [t.type, t.value, t.start_pos, t.end_pos]
end