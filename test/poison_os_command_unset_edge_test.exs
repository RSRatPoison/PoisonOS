defmodule PoisonOS.Command.UnsetEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Unset

  test "handles machine without :env key gracefully" do
    machine = %{}
    {:ok, output, new_machine} = Unset.run(["ANY"], machine)
    assert output == ""
    assert Map.get(new_machine, :env) == %{}
    # original machine unchanged
    assert Map.has_key?(machine, :env) == false
  end

  test "removes key when env map contains non‑string keys" do
    machine = %{env: %{123 => :value, :atom => :val}}
    {:ok, "", new_machine} = Unset.run([123], machine)
    assert new_machine.env == %{atom: :val}
  end

  test "does not modify machine when key is nil" do
    machine = %{env: %{"A" => "1"}}
    {:ok, "", new_machine} = Unset.run([nil], machine)
    # nil key not present, env unchanged
    assert new_machine.env == %{"A" => "1"}
  end

  test "preserves other machine fields unchanged" do
    machine = %{env: %{"X" => "x"}, cwd: "/tmp", pid: self()}
    {:ok, "", new_machine} = Unset.run(["X"], machine)
    assert new_machine.env == %{}
    assert new_machine.cwd == "/tmp"
    assert new_machine.pid == self()
  end
end
