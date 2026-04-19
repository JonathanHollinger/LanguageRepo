class Runtime
  def initialize
    @vars = {}
  end

  def set_var(name, value)
    @vars[name] = value
  end

  def get_var(name)
    raise "Undefined variable '#{name}'" unless @vars.key?(name)
    @vars[name]
  end
end