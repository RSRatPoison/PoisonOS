defmodule PoisonOS.GuardTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Guard
  alias PoisonOS.Machine

  @machine %Machine{}

  test "allows a normal command with no arguments" do
    assert :ok = Guard.check("echo", [], @machine)
  end

  test "allows a normal command with multiple arguments" do
    assert :ok = Guard.check("run", ["arg1", "arg2"], @machine)
  end

  test "blocks the command named \"fail\" regardless of arguments" do
    assert {:error, "command not allowed"} = Guard.check("fail", [], @machine)
    assert {:error, "command not allowed"} = Guard.check("fail", ["any", "args"], @machine)
  end

  test "treats empty string as a normal command" do
    assert :ok = Guard.check("", [], @machine)
  end

  test "does not raise when command is a binary with whitespace" do
    assert :ok = Guard.check("  ", [], @machine)
  end
end
