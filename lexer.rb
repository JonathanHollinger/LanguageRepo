class Lexer
  def accept(visitor)
    visitor.visit(self)
  end
end
