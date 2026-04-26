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
  # Wrapping
  # -------------------
  def wrap(val)
    case val
    when Integer then IntegerPrimitive.new(val)
    when Float then FloatPrimitive.new(val)
    when TrueClass, FalseClass then BooleanPrimitive.new(val)
    else StringPrimitive.new(val.to_s)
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
      values = line.split.map(&:to_f)
      Hash[@vars.zip(values)]
    end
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
        actual   = run_ast(@user_ast, c)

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
  # DRAW
  # -------------------
  def draw
    clear
    @cursor_visible = !@cursor_visible

    setpos(0, 0)
    addstr("Cases:")

    header = (@vars + ["exp", "act"]).map { |v| v.ljust(10) }.join
    setpos(1, 0)
    addstr(header)

    @cases.each_with_index do |c, i|
      setpos(2 + i, 0)

      row = @vars.map { |v| c[v].to_s.ljust(10) }

      if @results[i]
        r = @results[i]
        row << r[:expected].to_s.ljust(10)
        row << r[:actual].to_s.ljust(10)
        row << (r[:passed] ? " Correct" : " Incorrect")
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

    if @mode == :edit && @cursor_visible
      y = base + 2 + @cursor_y
      x = 2 + @cursor_x
      char = @lines[@cursor_y][@cursor_x] || " "

      setpos(y, x)
      attron(A_REVERSE) { addstr(char) }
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

    if @mode == :add_case
      setpos(out_base + 8, 0)
      addstr("New case: #{@case_input}")
    end

    setpos(out_base + 10, 0)
    addstr("ESC: command | e: edit | r: run | a: add case | q: quit")

    refresh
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

        if @mode == :add_case
          case ch
          when ENTER
            values = @case_input.split.map(&:to_f)

            if values.length == @vars.length
              @cases << Hash[@vars.zip(values)]
              @cases.shift if @cases.size > MAX_CASES

              save_tests
              @results.clear
              @output_log = "Case added."
            else
              @output_log = "Invalid case."
            end

            @mode = :command

          when ESC
            @mode = :command

          when KEY_BACKSPACE, BACKSPACE
            @case_input.chop!

          else
            @case_input << ch if ch.is_a?(String)
          end

          next
        end

        if @mode == :edit
          case ch
          when ESC
            @mode = :command

          when ENTER
            if @cursor_y < HEIGHT - 1
              @cursor_y += 1
              @cursor_x = 0
            end

          when KEY_BACKSPACE, BACKSPACE
            if @cursor_x > 0
              @lines[@cursor_y].slice!(@cursor_x - 1)
              @cursor_x -= 1
            end

          when KEY_LEFT
            @cursor_x = [@cursor_x - 1, 0].max

          when KEY_RIGHT
            @cursor_x = [@cursor_x + 1, @lines[@cursor_y].length].min

          when KEY_UP
            @cursor_y = [@cursor_y - 1, 0].max
            @cursor_x = [@cursor_x, @lines[@cursor_y].length].min

          when KEY_DOWN
            @cursor_y = [@cursor_y + 1, HEIGHT - 1].min
            @cursor_x = [@cursor_x, @lines[@cursor_y].length].min

          else
            if ch.is_a?(String)
              @lines[@cursor_y].insert(@cursor_x, ch)
              @cursor_x += 1
            end
          end

          next
        end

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