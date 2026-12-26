defmodule PoisonOS.Command.PwdEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Pwd

  test "ignores arguments and returns cwd unchanged" do
    machine = %{cwd: "/var/log", fs: %{}}
    {output, new_machine} = Pwd.run(["unused", "args"], machine)
    assert output == "/var/log"
    assert new_machine == machine
  end

  test "handles empty cwd string" do
    machine = %{cwd: "", fs: %{}}
    {output, _} = Pwd.run([], machine)
    assert output == ""
  end

  test "handles cwd with spaces and special characters" do
    cwd = "/path/with spaces/and-!@#$%^&*()"
    machine = %{cwd: cwd, fs: %{}}
    {output, _} = Pwd.run([], machine)
    assert output == cwd
  end

  test "raises when cwd key is missing from machine map" do
    machine = %{fs: %{}}

    assert_raise KeyError, fn ->
      Pwd.run([], machine)
    end
  end
end
