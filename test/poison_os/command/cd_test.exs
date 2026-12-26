defmodule PoisonOS.Command.CdTest do
  use ExUnit.Case, async: true

  test "cd with no args goes to root" do
    machine = %{cwd: "/some/dir", fs: %{}}
    {output, new_machine} = PoisonOS.Command.Cd.run([], machine)
    assert output == ""
    assert new_machine.cwd == "/"
  end

  test "cd to existing directory updates cwd" do
    machine = %{cwd: "/", fs: %{}}
    {output, new_machine} = PoisonOS.Command.Cd.run(["/"], machine)
    assert output == ""
    assert new_machine.cwd == "/"
  end

  test "cd to non‑existent directory returns error" do
    machine = %{cwd: "/", fs: %{}}
    result = PoisonOS.Command.Cd.run(["/nope"], machine)
    assert {:error, msg, ^machine} = result
    assert msg == "no such directory: /nope"
  end
end
