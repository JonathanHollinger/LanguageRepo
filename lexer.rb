# ---------------------------
# Token
# ---------------------------
Token = Struct.new(:type, :value, :start_pos, :end_pos)

# ---------------------------
# Lexer
# ---------------------------
class Lexer
  KEYWORDS = {
    "print" => :PRINT,
    "true"  => :TRUE,
    "false" => :FALSE,
    "null"  => :NULL,

    "if"    => :IF,
    "else"  => :ELSE,
    "while" => :WHILE,
    "for"   => :FOR,
    "func"  => :FUNC,
    "break" => :BREAK,
    "int"   => :INT,
    "double"=> :DOUBLE
  }

TOKEN_REGEX = [
  [:FLOAT,   /\d+\.\d+/],
  [:INTEGER, /\d+/],
  [:STRING,  /"[^"]*"/],
  [:LE,      /<=/],
  [:GE,      />=/],
  [:EQ,      /==/],
  [:SHIFT,   /<</],
  [:AND,     /\band\b/],
  [:OR,      /\bor\b/],
  [:PLUS,    /\+/],
  [:MINUS,   /-/],
  [:MUL,     /\*/],
  [:DIV,     /\//],
  [:MOD,     /%/],
  [:EXP,     /\^/],
  [:LT,      /</],
  [:GT,      />/],
  [:ASSIGN,  /=/],
  [:BITAND,  /&/],
  [:BITOR,   /\|/],
  [:BITNOT,  /~/],
  [:NOT,     /!/],
  [:LBRACE,  /\{/],
  [:RBRACE,  /\}/],
  [:LPAREN,  /\(/],
  [:RPAREN,  /\)/],
  [:COMMA,   /,/],
  [:LBRACKET, /\[/],
  [:RBRACKET, /\]/],
  [:SEMICOLON, /;/],
  [:IDENT,   /[a-zA-Z_][a-zA-Z0-9_]*/]
]

  def initialize(input)
    @input = input
    @tokens = []
    @pos = 0
    tokenize
  end

  def tokenize
    until @pos >= @input.size
      # skip whitespace
      if @input[@pos..] =~ /\A\s+/
        @pos += $&.size
        next
      end

      matched = false

      TOKEN_REGEX.each do |type, regex|
        if @input[@pos..] =~ /\A#{regex}/
          value = $&
          start_pos = @pos
          end_pos = start_pos + value.size
          @pos = end_pos  # move lexer position

          token_type = (type == :IDENT && KEYWORDS[value]) ? KEYWORDS[value] : type
          @tokens << Token.new(token_type, value, start_pos, end_pos)

          matched = true
          break
        end
      end

      unless matched
        raise ParseError, "Unexpected token near: #{@input[@pos, 10]}"
      end
    end
  end

  def tokens
    @tokens
  end
end