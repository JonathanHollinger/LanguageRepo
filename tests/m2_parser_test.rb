require_relative "../visitor/nodes"
require_relative "../parser"
require_relative "../lexer"

# =====================================================
# Integrated Parser + Program Test Environment
# =====================================================

class TestRunner
  def initialize
    @runtime = Runtime.new
    @evaluator = EvaluatorVisitor.new(@runtime)
  end

  def run_program(title, lines)
    puts "\n===== #{title} ====="

    last_value = nil

    lines.each do |line|
      next if line.strip.empty?

      begin
        ast = Parser.new(line).parse
        result = ast.accept(@evaluator)

        last_value = result

      rescue ParseError => e
        puts "Parse error in '#{line}': #{e.message}"

      rescue => e
        puts "Runtime error in '#{line}': #{e.message}"
      end
    end

    if last_value
      puts "Final program value: #{last_value.value}"
    end
  end

  def expect_error(title, lines)
    puts "\n===== #{title} ====="

    runtime = Runtime.new
    evaluator = EvaluatorVisitor.new(runtime)

    lines.each do |line|
      begin
        ast = Parser.new(line).parse
        ast.accept(evaluator)

        puts "  Expected error but program executed:"
        puts "   #{line}"

      rescue ParseError => e
        puts "  Parse error:"
        puts "   #{line}"
        puts "   -> #{e.message}"

      rescue => e
        puts "  Runtime error:"
        puts "   #{line}"
        puts "   -> #{e.message}"
      end
    end
  end
end


runner = TestRunner.new


# =====================================================
# Arithmetic Tests
# =====================================================

runner.run_program("Arithmetic", [

  "print(5 + 2)",

  "print(10 * 6 - 10 % 4)",

  "print((5 + 2) * 3 % 4)",

  "print(~6)",

  "print(2 << 9)",

  "print(45 & ---(1 + 3))",

  "9 << 1"

])


# =====================================================
# Logic Tests
# =====================================================

runner.run_program("Logic", [

  "print(8 >= 7 + 1)",

  "print(!!!!false)",

  "print(false or !false)",

  "print((5 > 3) and !(2 > 8))"

])


# =====================================================
# Variables
# =====================================================

runner.run_program("Variables", [

  "x = 5",

  "print(x + x * x)",

  "x = 999",

  "print(x)"

])


# =====================================================
# Malformed Programs
# =====================================================

runner.expect_error("Malformed Programs", [

  "print(5 + )",

  "x = ",

  "print((5 + 3)",

  "5 + * 2",

  "true >= 3",

  "\"hello\" / 2",

  "print(x)"

])

runner.run_program("Less than", [
  "x = 5",

  "print(x < 3)",

  "print(x < 7)"
])

# =====================================================
# Exponentiation
# =====================================================

runner.run_program("Exponentiation", [

  # basic
  "print(2 ^ 3)",              # 8

  # right associativity
  "print(2 ^ 3 ^ 2)",          # 512

  # parentheses override
  "print((2 ^ 3) ^ 2)",        # 64

  # precedence over multiplication
  "print(2 * 3 ^ 2)",          # 18

  # precedence over addition
  "print(2 + 3 ^ 2)",          # 11

  # unary interaction (math/Python style)
  "print(-2 ^ 2)",             # -4

  # forced grouping
  "print((-2) ^ 2)",           # 4

  # chaining
  "print(2 ^ 2 ^ 3)",          # 256

])

# =====================================================
# Casting
# =====================================================

runner.run_program("Casting", [

  # basic casts
  "print(int(3.7))",           # 3
  "print(double(5))",          # 5.0

  # nested casts
  "print(int(double(5)))",     # 5

  # cast + arithmetic
  "print(int(3.7) + 2)",       # 5

  # cast + exponentiation
  "print(int(2.5) ^ 2)",       # 4

  # exponent inside cast
  "print(int(2.5 ^ 2))",       # 6 (since 2.5^2 = 6.25 → int = 6)

  # precedence check
  "print(int(2.5) ^ 2 + 1)",   # 5

  # unary + cast
  "print(-int(3.7))",          # -3

  # combined
  "print(-(int(2.5) ^ 2))",    # -4

])


puts "\nAll interpreter tests finished."