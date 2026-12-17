defmodule PoisonOS.MachineGuardTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Machine

  test "exec returns guard error without running command" do
    machine = Machine.new()
    {result, _machine} = Machine.exec(machine, {"fail", ["arg1"]})
    assert result == "fail: command not allowed"
  end

  test "exec runs command when guard passes" do
    machine = Machine.new()
    {result, _machine} = Machine.exec(machine, {"echo", ["hello", "world"]})
    assert result == "echo hello world"
  end
end
