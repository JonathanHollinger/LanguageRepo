require 'curses'
require 'stringio'
require_relative "../visitor/nodes"
require_relative "../parser"

include Curses

class SimpleTUI
  HEIGHT = 5
  MAX_CASES = 5

  ESC = 27
  ENTER = 10
  BACKSPACE = 127

  def initialize(problem_file)
    @problem_path = File.join("mystery_functions", problem_file)
    raise "Problem file not found" unless File.exist?(@problem_path)

    @test_path = File.join("cases", problem_file.gsub(".txt", "Test.txt"))
    raise "Test file not found" unless File.exist?(@test_path)

    load_problem
    load_tests

    @lines = Array.new(HEIGHT) { "" }

    @cursor_y = 0
    @cursor_x = 0

    @results = []
    @output_log = ""

    @mode = :command
    @case_input = ""

    @cursor_visible = true

    @user_ast = nil
    @runtime = Runtime.new
  end

  # -------------------
  # FIX: clean display formatting (IMPORTANT)
  # -------------------
  def display_value(v)
    case v
    when Array
      "[" + v.map { |x| display_value(x) }.join(", ") + "]"
    when ArrayPrimitive
      display_value(v.value)
    when IntegerPrimitive, FloatPrimitive, BooleanPrimitive, StringPrimitive
      v.value.to_s
    else
      v.to_s
    end
  end

  # -------------------
  # Wrap primitives (runtime output)
  # -------------------
  def wrap(val)
    case val
    when Integer
      IntegerPrimitive.new(val)
    when Float
      FloatPrimitive.new(val)
    when TrueClass, FalseClass
      BooleanPrimitive.new(val)
    when Array
      ArrayPrimitive.new(val.map { |v| wrap(v) })
    else
      StringPrimitive.new(val.to_s)
    end
  end

  # -------------------
  # Load problem
  # -------------------
  def load_problem
    lines = File.read(@problem_path).lines.map(&:strip)

    @types = lines.first.split
    program_code = lines[1..-1].join("\n")

    raise "Empty program in problem file" if program_code.strip.empty?

    @solution_ast = Parser.new(program_code).parse
    @vars = []
  end

  # -------------------
  # Load tests
  # -------------------
  def load_tests
    lines = File.read(@test_path).lines.map(&:strip)
    n, _p = lines.first.split.map(&:to_i)

    raw_cases = lines[1..n]

    p = raw_cases.first.split.length
    @vars = (0...p).map { |i| ("a".ord + i).chr }

    @cases = raw_cases.map do |line|
      parts = line.strip.scan(/\[[^\]]*\]|[^\s]+/)
      values = parts.map { |v| parse_case_value(v) }
      Hash[@vars.zip(values)]
    end
  end

  # -------------------
  # FIXED: case parsing (arrays preserved)
  # -------------------
  def parse_case_value(v)
    v = v.strip

    if v.start_with?("[") && v.end_with?("]")
      inner = v[1..-2]

      arr = inner.split(",").map do |x|
        x.strip.include?(".") ? x.strip.to_f : x.strip.to_i
      end

      return arr
    end

    v.to_f
  end

  # -------------------
  # Save tests
  # -------------------
  def save_tests
    File.open(@test_path, "w") do |f|
      f.puts "#{@cases.size} #{@vars.size}"

      @cases.each do |c|
        line = @vars.map { |v| c[v] }.join(" ")
        f.puts line
      end
    end
  end

  # -------------------
  # CORE EXECUTION
  # -------------------
  def run_ast(ast, vars)
    @runtime = Runtime.new

    vars.each do |k, v|
      @runtime.set_var(k, wrap(v))
    end

    result = ast.accept(EvaluatorVisitor.new(@runtime))
    result.respond_to?(:value) ? result.value : result
  end

  # -------------------
  # RUN USER CODE
  # -------------------
  def run_code
    @results = []
    @output_log = ""

    code = @lines.join("\n")

    begin
      @user_ast = Parser.new(code).parse
    rescue => e
      @output_log = "Parse Error: #{e.message}"
      return
    end

    old_stdout = $stdout
    buffer = StringIO.new
    $stdout = buffer

    @cases.each do |c|
      begin
        expected = run_ast(@solution_ast, c)
        actual = run_ast(@user_ast, c)

        passed =
          if actual.is_a?(Numeric) && expected.is_a?(Numeric)
            (actual - expected).abs < 0.01
          else
            actual == expected
          end

        @results << {
          expected: expected,
          actual: actual,
          passed: passed
        }

      rescue => e
        @results << {
          expected: "ERR",
          actual: "ERR",
          passed: false
        }

        @output_log += "Runtime Error: #{e.message}\n"
      end
    end

    @output_log = buffer.string + @output_log

  rescue => e
    @output_log = "Error: #{e.message}"

  ensure
    $stdout = old_stdout
  end

  # -------------------
  # DRAW UI
  # -------------------
  def draw
    clear

    setpos(0, 0)
    addstr("Cases:")

    header = (@vars + ["exp", "act"]).map { |v| v.ljust(10) }.join
    setpos(1, 0)
    addstr(header)

    @cases.each_with_index do |c, i|
      setpos(2 + i, 0)

      row = @vars.map { |v| display_value(c[v]).ljust(10) }

      if @results[i]
        r = @results[i]
        row << display_value(r[:expected]).ljust(10)
        row << display_value(r[:actual]).ljust(10)
        row << (r[:passed] ? "Correct" : "Incorrect")
      end

      addstr(row.join)
    end

    base = 5 + @cases.size

    setpos(base, 0)
    addstr("-" * 60)

    setpos(base + 1, 0)
    addstr("Code (#{@mode.upcase})")

    HEIGHT.times do |i|
      setpos(base + 2 + i, 0)
      prefix = (i == @cursor_y) ? "> " : "  "
      addstr(prefix + @lines[i].ljust(56))
    end

    out_base = base + HEIGHT + 3

    setpos(out_base, 0)
    addstr("-" * 60)

    setpos(out_base + 1, 0)
    addstr("Output:")

    @output_log.split("\n").first(6).each_with_index do |line, i|
      setpos(out_base + 2 + i, 0)
      addstr(line)
    end


    setpos(out_base + 10, 0)
    addstr("ESC: command | e: edit | r: run | a: add case | q: quit")

    refresh
  end

  def add_case_from_input
    parts = @case_input.strip.scan(/\[[^\]]*\]|[^\s]+/)

    values = parts.map { |v| parse_case_value(v) }

    unless values.size == @vars.size
      @output_log = "Invalid case: expected #{@vars.size} values"
      return
    end

    new_case = Hash[@vars.zip(values)]
    @cases << new_case

    save_tests
    run_code
    @case_input = ""
  end

  # -------------------
  # INPUT LOOP
  # -------------------
  def run
    init_screen
    cbreak
    noecho
    stdscr.keypad(true)

    begin
      loop do
        draw
        ch = getch

        case ch

        when ESC
          @mode = :command

        when 'e'
          @mode = :edit

        when 'r'
          run_code

        when 'a'
          @mode = :add_case
          @case_input = ""

        when 'q'
          break

        # ---------------------------
        # ADD CASE INPUT MODE
        # ---------------------------
        else
          if @mode == :add_case
            if ch == ENTER || ch == 13
              add_case_from_input
              @mode = :command

            elsif ch == BACKSPACE || ch == 127 || ch == 8
              @case_input = @case_input[0..-2]

            else
              @case_input << ch.to_s
            end
          end
        end
      end

    rescue => e
      close_screen
      puts "Fatal Error: #{e.message}"
      puts e.backtrace
    ensure
      close_screen
    end
  end
end

file = ARGV[0] || "problem1.txt"
SimpleTUI.new(file).run