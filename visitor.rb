class TokenVisitor:
  def visit(lexer)
      raise NotImplementedError

  end
end

    
class IntegerLiteralVisitor < TokenVisitor
  def visit(lexer)
    # integer recognition logic goes here
  end
end
