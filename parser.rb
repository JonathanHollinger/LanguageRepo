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

  CAST_TYPES = {
    "int" => IntegerPrimitive,
    "double" => FloatPrimitive,
    "bool" => BooleanPrimitive,
    "string" => StringPrimitive
  }

  def initialize(input)
    lexer = Lexer.new(input)
    @tokens = lexer.tokens
    @pos = 0
  end

  def parse
    expr = parse_program
    error("Unexpected token") if current
    expr
  end

  # ---------------------------
  # Error handling
  # ---------------------------
  def error(message, tok = current)
    if tok
      raise ParseError, "#{message} at '#{tok.value}' (#{tok.start_pos}-#{tok.end_pos})"
    else
      raise ParseError, "#{message} at end of input"
    end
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
      error("Expected #{type}, got #{current&.type}")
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

  def check(*types)
    current && types.include?(current.type)
  end

  def parse_binary(subrule, operators)
    left = send(subrule)

    while current && operators.key?(current.type)
      op_token = current
      op = current.type
      eat(op)
      right = send(subrule)
      left = operators[op].new(left, right)
    end

    left
  end

  # ---------------------------
  # PROGRAM
  # ---------------------------
  def parse_program
    statements = []

    while current && current.type != :EOF
      statements << parse_statement
      match(:SEMICOLON)
    end

    Program.new(statements)
  end

  # ---------------------------
  # STATEMENTS
  # ---------------------------
  def parse_statement
    case current&.type
    when :PRINT
      parse_print
    when :IF
      parse_if
    when :WHILE
      parse_while
    when :FOR
      parse_for
    when :FUNC
      parse_function_decl
    when :BREAK
      eat(:BREAK)
      Break.new
    else
      parse_assignment
    end
  end

  def parse_print
    eat(:PRINT)
    eat(:LPAREN)
    value = parse_assignment
    eat(:RPAREN)
    Print.new(value)
  end

  # ---------------------------
  # BLOCKS
  # ---------------------------
  def parse_block
    eat(:LBRACE)
    statements = []

    until check(:RBRACE)
      statements << parse_statement
      match(:SEMICOLON)
    end

    eat(:RBRACE)
    Block.new(Program.new(statements))
  end

  # ---------------------------
  # CONTROL FLOW
  # ---------------------------
  def parse_if
    eat(:IF)
    condition = parse_assignment
    then_block = parse_block

    else_branch = nil

    if match(:ELSE)
      if check(:IF)
        else_branch = parse_if
      else
        else_branch = parse_block
      end
    end

    If.new(condition, then_block, else_branch)
  end

  def parse_while
    eat(:WHILE)
    condition = parse_assignment
    block = parse_block
    While.new(condition, block)
  end

  def parse_for
    eat(:FOR)
    eat(:LPAREN)

    init = parse_assignment
    eat(:SEMICOLON)

    condition = parse_assignment
    eat(:SEMICOLON)

    step = parse_assignment
    eat(:RPAREN)

    block = parse_block

    For.new(init, condition, step, block)
  end

  # ---------------------------
  # FUNCTIONS
  # ---------------------------
  def parse_function_decl
    eat(:FUNC)
    name = eat(:IDENT).value

    eat(:LPAREN)
    params = []

    unless check(:RPAREN)
      params << eat(:IDENT).value
      while match(:COMMA)
        params << eat(:IDENT).value
      end
    end

    eat(:RPAREN)

    body = parse_block

    FunctionDecl.new(name, params, body)
  end

  # ---------------------------
  # ASSIGNMENT / EXPRESSIONS
  # ---------------------------
  def parse_assignment
    expr = parse_or

    # array assignment: arr[0] = value
    if match(:LBRACKET)
      index = parse_assignment
      eat(:RBRACKET)

      if match(:ASSIGN)
        value = parse_assignment

        unless expr.is_a?(Var) || expr.is_a?(ArrayAccess)
          error("Left side of array assignment must be variable or array access")
        end

        return ArrayAssign.new(expr, index, value)
      else
        error("Expected '=' after array index")
      end
    end

    # normal assignment
    if match(:ASSIGN)
      unless expr.is_a?(Var)
        error("Left side of assignment must be a variable")
      end

      value = parse_assignment
      return Assign.new(expr.name, value)
    end

    expr
  end

  def parse_or
    parse_binary(:parse_and, { OR: Or })
  end

  def parse_and
    parse_binary(:parse_equality, { AND: And })
  end

  def parse_equality
    parse_binary(:parse_comparison, { EQ: Equals })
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
    parse_binary(:parse_term, { SHIFT: ShiftLeft })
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

    parse_power
  end

  def parse_power
    left = parse_cast

    if current && current.type == :EXP
      eat(:EXP)
      right = parse_power
      return Exponent.new(left, right)
    end

    left
  end

  # ---------------------------
  # CASTS
  # ---------------------------
  def parse_cast
    if current&.type == :IDENT
      type_name = current.value

      if [:int, :double, :bool, :string].include?(type_name.to_sym) &&
         @tokens[@pos + 1]&.type == :LPAREN

        eat(:IDENT)
        eat(:LPAREN)

        expr = parse_assignment
        eat(:RPAREN)

        return Cast.new(type_name.to_sym, expr)
      end
    end

    parse_primary
  end

  # ---------------------------
  # PRIMARY (variables, literals, calls)
  # ---------------------------
  def parse_primary
    tok = current
    error("Unexpected end of input") unless tok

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
      name = tok.value
      eat(:IDENT)

      node = Var.new(name)

      # function call
      if match(:LPAREN)
        args = []

        unless check(:RPAREN)
          args << parse_assignment
          while match(:COMMA)
            args << parse_assignment
          end
        end

        eat(:RPAREN)
        node = FunctionCall.new(name, args)
      end

      # array indexing (supports chaining like a[0][1])
      while match(:LBRACKET)
        index = parse_assignment
        eat(:RBRACKET)
        node = ArrayAccess.new(node, index)
      end

      node

    when :LPAREN
      eat(:LPAREN)
      expr = parse_assignment
      eat(:RPAREN)
      expr

    when :LBRACKET
      eat(:LBRACKET)

      elements = []

      unless check(:RBRACKET)
        elements << parse_assignment
        while match(:COMMA)
          elements << parse_assignment
        end
      end

      eat(:RBRACKET)
      ArrayPrimitive.new(elements)

    else
      error("Unexpected token", tok)
    end
  end
end