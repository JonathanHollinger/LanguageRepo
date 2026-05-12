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

    @user_ast = nil
    @runtime = Runtime.new
  end

  # -------------------
  # DISPLAY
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
  # WRAP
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
      ArrayPrimitive.new(val.compact.map { |v| wrap(v) })
    else
      StringPrimitive.new(val.to_s)
    end
  end

  # -------------------
  # PARSER
  # -------------------
  def parse_value(v)
    v = v.strip

    if v.start_with?("[") && v.end_with?("]")
      inner = v[1..-2].strip
      return [] if inner.empty?
      return inner.split(",").map { |x| parse_value(x) }
    end

    return v.to_i if v.match?(/\A-?\d+\z/)
    return v.to_f if v.match?(/\A-?\d+\.\d+\z/)

    v
  end

  # -------------------
  # LOAD PROBLEM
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
  # LOAD TESTS
  # -------------------
  def load_tests
    lines = File.read(@test_path).lines.map(&:strip)
    n, _p = lines.first.split.map(&:to_i)

    raw_cases = lines[1..n]

    p = raw_cases.first.split.length
    @vars = (0...p).map { |i| ("a".ord + i).chr }

    @cases = raw_cases.map do |line|
      parts = line.strip.scan(/\[[^\]]*\]|[^\s]+/)
      values = parts.map { |v| parse_value(v) }
      Hash[@vars.zip(values)]
    end
  end

  # -------------------
  # SAVE TESTS
  # -------------------
  def save_tests
    File.open(@test_path, "w") do |f|
      f.puts "#{@cases.size} #{@vars.size}"

      @cases.each do |c|
        line = @vars.map do |v|
          val = c[v]
          val.is_a?(Array) ? "[" + val.join(",") + "]" : val.to_s
        end
        f.puts line.join(" ")
      end
    end
  end

  # -------------------
  # EXECUTION
  # -------------------
  def run_ast(ast, vars)
    @runtime = Runtime.new

    vars.each do |k, v|
      @runtime.set_var(k, wrap(v))
    end

    result = ast.accept(EvaluatorVisitor.new(@runtime))
    result.respond_to?(:value) ? result.value : result
  end

  def run_code
    @results = []
    @output_log = ""

    code = @lines.join("\n")

    begin
      user_ast = Parser.new(code).parse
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
        actual = run_ast(user_ast, c)

        passed =
          if actual.nil? || expected.nil?
            false
          elsif actual.is_a?(Numeric) && expected.is_a?(Numeric)
            (actual - expected).abs < 0.01
          else
            actual == expected
          end

        @results << { expected: expected, actual: actual, passed: passed }

      rescue => e
        @results << { expected: "ERR", actual: "ERR", passed: false }
        @output_log += "Runtime Error: #{e.message}\n"
      end
    end

    @output_log = buffer.string + @output_log

  # ensure
  #   $stdout = old_stdout
  end

  # -------------------
  # INPUT HELPERS
  # -------------------
  def printable?(ch)
    ch.is_a?(String) && ch.length == 1 && ch.ord >= 32
  end

  def backspace?(ch)
    [Curses::KEY_BACKSPACE, 127, 8].include?(ch)
  end

  # -------------------
  # EDIT INPUT
  # -------------------
  def handle_edit_input(ch)
    

    if ch == ESC || ch == 13
      @mode = :command

    elsif backspace?(ch)
      line = @lines[@cursor_y]

      if @cursor_x > 0
        line[@cursor_x - 1] = ""
        @cursor_x -= 1
      end

    elsif ch == Curses::KEY_LEFT
      @cursor_x = [@cursor_x - 1, 0].max

    elsif ch == Curses::KEY_RIGHT
      @cursor_x = [@cursor_x + 1, @lines[@cursor_y].length].min

    elsif ch == Curses::KEY_UP
      @cursor_y = [@cursor_y - 1, 0].max
      @cursor_x = [@cursor_x, @lines[@cursor_y].length].min

    elsif ch == Curses::KEY_DOWN
      @cursor_y = [@cursor_y + 1, HEIGHT - 1].min
      @cursor_x = [@cursor_x, @lines[@cursor_y].length].min

    elsif printable?(ch)
      line = @lines[@cursor_y]
      @lines[@cursor_y] = line[0...@cursor_x] + ch + line[@cursor_x..-1].to_s
      @cursor_x += 1
    end
  end

  # -------------------
  # ADD CASE INPUT
  # -------------------
  def handle_add_case_input(ch)
    return if ch == ESC

    if ch == ENTER || ch == 13
      add_case_from_input
      @mode = :command

    elsif backspace?(ch)
      @case_input = @case_input.chop

    elsif printable?(ch)
      @case_input << ch
    end
  end

  def add_case_from_input
    parts = @case_input.strip.scan(/\[[^\]]*\]|[^\s]+/)
    values = parts.map { |v| parse_value(v) }

    return if values.size != @vars.size

    @cases << Hash[@vars.zip(values)]
    save_tests
    run_code
    @case_input = ""
  end

  # -------------------
  # DRAW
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

    mode_label =
      case @mode
      when :edit then "EDIT"
      when :add_case then "ADD CASE"
      else "COMMAND"
      end

    setpos(base + 1, 0)
    addstr("Code (#{mode_label})")

    HEIGHT.times do |i|
      setpos(base + 2 + i, 0)
      prefix = (i == @cursor_y && @mode == :edit) ? "> " : "  "
      addstr(prefix + @lines[i].ljust(56))
    end

    if @mode == :add_case
      setpos(base + HEIGHT + 3, 0)
      addstr("Input: #{@case_input}")
    end

    out_base = base + HEIGHT + 5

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

    # ---- CURSOR FIX ----
    if @mode == :edit
      curs_set(1)
      base = 5 + @cases.size
      setpos(base + 2 + @cursor_y, 2 + @cursor_x)
    else
      curs_set(0)
    end

    refresh
  end

  # -------------------
  # MAIN LOOP
  # -------------------
  def run
    init_screen
    cbreak
    noecho
    stdscr.keypad(true)

    curs_set(1)

    begin
      loop do
        draw
        ch = getch

        case @mode
        when :command
          case ch
          when 'e'
            @mode = :edit
            @cursor_x = [@cursor_x, @lines[@cursor_y].length].min
          when 'r'
            run_code
          when 'a'
            @mode = :add_case
            @case_input = ""
          when 'q'
            break
          end

        when :edit
          handle_edit_input(ch)

        when :add_case
          handle_add_case_input(ch)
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