defmodule PoisonOS.Command.CdEdgeTest do
  use ExUnit.Case, async: true

  test "cd with '.' returns error and leaves cwd unchanged" do
    machine = %{cwd: "/home/user", fs: %{}}
    result = PoisonOS.Command.Cd.run(["."], machine)

    assert {:error, msg, ^machine} = result
    assert msg == "no such directory: ."
  end

  test "cd with empty string resolves to root directory" do
    machine = %{cwd: "/", fs: %{}}
    {output, new_machine} = PoisonOS.Command.Cd.run([""], machine)

    assert output == ""
    assert new_machine.cwd == "/"
  end

  test "cd with '..' returns error and leaves cwd unchanged" do
    machine = %{cwd: "/a/b", fs: %{}}
    result = PoisonOS.Command.Cd.run([".."], machine)

    assert {:error, msg, ^machine} = result
    assert msg == "no such directory: .."
  end
end
