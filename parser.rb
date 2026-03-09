require_relative "lexer"

class ParseError < StandardError; end

# ---------------------------
# Parser
# ---------------------------
class Parser

  UNARY_OPERATORS = {
    MINUS: Negation,
    NOT: Not,
    BITNOT: BitNot
  }

  def initialize(input)
    lexer = Lexer.new(input)
    @tokens = lexer.tokens
    @pos = 0
  end

  def parse
    expr = parse_assignment
    if current
      raise ParseError, "Unexpected token '#{current.value}'"
    end
    expr
  end

  # ---------------------------
  # Helpers
  # ---------------------------

  def current
    @tokens[@pos]
  end

  def eat(type)
    if current && current.type == type
      tok = current
      @pos += 1
      tok
    else
      raise ParseError, "Expected #{type}, got #{current&.type}"
    end
  end

  def match(type)
    return false unless current
    if current.type == type
      @pos += 1
      true
    else
      false
    end
  end

  #debug tool, may find use later
  def check(*types)
    current && types.include?(current.type)
  end

  def parse_binary(subrule, operators)
    left = send(subrule)

    while current && operators.key?(current.type)
      op = current.type
      eat(op)
      right = send(subrule)

      left = operators[op].new(left, right)
    end

    left
  end

  # ---------------------------
  # Grammar
  # ---------------------------

  def parse_assignment
    expr = parse_or

    if match(:ASSIGN)
      unless expr.is_a?(Var)
        raise ParseError, "Left side of assignment must be variable"
      end

      value = parse_assignment
      return Assign.new(expr.name, value)
    end

    expr
  end


  def parse_or
    parse_binary(:parse_and, {
      BITOR: BitOr
    })
  end


  def parse_and
    parse_binary(:parse_equality, {
      AND: And
    })
  end


  def parse_equality
    parse_binary(:parse_comparison, {
      EQ: Equals
    })
  end


  def parse_comparison
    parse_binary(:parse_shift, {
      LE: LessEqual,
      GE: GreaterEqual,
      GT: GreaterThan,
      LT: LessThan
    })
  end


  def parse_shift
    parse_binary(:parse_term, {
      SHIFT: ShiftLeft
    })
  end


  def parse_term
    parse_binary(:parse_factor, {
      PLUS: Add,
      MINUS: Subtract
    })
  end


  def parse_factor
    parse_binary(:parse_unary, {
      MUL: Multiply,
      DIV: Divide,
      MOD: Modulo,
      BITAND: BitAnd
    })
  end


  def parse_unary
    if current && UNARY_OPERATORS[current.type]
      op = current.type
      eat(op)
      return UNARY_OPERATORS[op].new(parse_unary)
    end

    parse_primary
  end


  def parse_primary
    tok = current
    raise ParseError, "Unexpected end of input" unless tok

    case tok.type

    when :INTEGER
      eat(:INTEGER)
      IntegerPrimitive.new(tok.value.to_i)

    when :FLOAT
      eat(:FLOAT)
      FloatPrimitive.new(tok.value.to_f)

    when :STRING
      eat(:STRING)
      StringPrimitive.new(tok.value[1..-2])

    when :TRUE
      eat(:TRUE)
      BooleanPrimitive.new(true)

    when :FALSE
      eat(:FALSE)
      BooleanPrimitive.new(false)

    when :NULL
      eat(:NULL)
      NullPrimitive.new

    when :IDENT
      eat(:IDENT)
      Var.new(tok.value)

    when :PRINT
      eat(:PRINT)
      eat(:LPAREN)
      value = parse_assignment
      eat(:RPAREN)
      Print.new(value)

    when :LPAREN
      eat(:LPAREN)
      expr = parse_assignment
      eat(:RPAREN)
      expr

    else
      raise ParseError, "Unexpected token '#{tok.value}'"
    end
  end

end