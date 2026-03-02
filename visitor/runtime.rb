class Runtime
  def initialize
    @variables = {}
  end

  def set_var(name, value)
    @variables[name] = value
  end

  def get_var(name)
    @variables[name] || raise("Undefined variable '#{name}'")
  end
end