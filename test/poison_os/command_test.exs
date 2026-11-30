defmodule PoisonOS.CommandTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command

  test "lookup returns ok tuple for existing command" do
    assert {:ok, PoisonOS.Command.Calc} = Command.lookup("calc")
  end

  test "lookup returns error for unknown command" do
    assert :error = Command.lookup("nonexistent")
  end

  test "names returns sorted list of command names" do
    names = Command.names()
    # Ensure known commands are present
    assert "calc" in names
    assert "echo" in names
    assert "env" in names
    assert "set" in names
    assert "unset" in names
    assert "whoami" in names

    # Verify the list is sorted
    assert names == Enum.sort(names)
  end
end
