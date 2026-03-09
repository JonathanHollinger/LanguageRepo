# ---------------------------
# Token
# ---------------------------
Token = Struct.new(:type, :value)

# ---------------------------
# Lexer
# ---------------------------
class Lexer
  KEYWORDS = {
    "print" => :PRINT,
    "true"  => :TRUE,
    "false" => :FALSE,
    "null"  => :NULL
  }

  #AI Geneerated REGEX table
  TOKEN_REGEX = [
    [:FLOAT,   /\d+\.\d+/],
    [:INTEGER, /\d+/],
    [:STRING,  /"[^"]*"/],
    [:LE,      /<=/],
    [:GE,      />=/],
    [:EQ,      /==/],
    #Inconsistency with and
    [:AND,     /and/],
    [:OR,      /or/],
    [:SHIFT,   /<</],
    [:PLUS,    /\+/],
    [:MINUS,   /-/],
    [:MUL,     /\*/],
    [:DIV,     /\//],
    [:MOD,     /%/],
    [:LT,      /</],
    [:GT,      />/],
    [:ASSIGN,  /=/],
    [:BITAND,  /&/],
    [:BITOR,   /\|/],
    [:BITNOT,  /~/],
    [:NOT,     /!/],
    [:LPAREN,  /\(/],
    [:RPAREN,  /\)/],
    [:IDENT,   /[a-zA-Z_][a-zA-Z0-9_]*/]
  ]

  def initialize(input)
    @input = input.strip
    @tokens = []
    tokenize
  end

  def tokenize
    until @input.empty?
      #removes whitespace
      if @input =~ /\A\s+/
        @input = $'
        next
      end

      matched = false

      TOKEN_REGEX.each do |type, regex|
        if @input =~ /\A#{regex}/
          #extract value, input goes to the point after the extracted value
          value = $&
          @input = $'

          if type == :IDENT && KEYWORDS[value]
            @tokens << Token.new(KEYWORDS[value], value)
          else
            @tokens << Token.new(type, value)
          end

          matched = true
          break
        end
      end

      raise ParseError, "Unexpected token near: #{@input[0..10]}" unless matched
    end
  end

  def tokens
    @tokens
  end
end
