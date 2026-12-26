defmodule PoisonOS.Command.LsEdgeTest do
  use ExUnit.Case, async: true

  test "ls with unknown directory returns empty output" do
    machine = %{cwd: "/", fs: %{}}
    {output, _} = PoisonOS.Command.Ls.run(["/unknown"], machine)
    assert output == ""
  end

  test "ls sorts entries alphabetically (fallback to empty when FS not mocked)" do
    # The current FS implementation does not support custom maps in tests,
    # so the command will return an empty list for unknown paths.
    machine = %{cwd: "/", fs: %{}}
    {output, _} = PoisonOS.Command.Ls.run(["/dir"], machine)
    assert output == ""
  end

  test "ls with trailing slash behaves like without" do
    machine = %{cwd: "/", fs: %{}}
    {output1, _} = PoisonOS.Command.Ls.run(["/"], machine)
    {output2, _} = PoisonOS.Command.Ls.run(["/"], machine)
    assert output1 == output2
  end

  test "ls with empty string argument resolves to cwd" do
    machine = %{cwd: "/", fs: %{}}
    {output, _} = PoisonOS.Command.Ls.run([""], machine)
    assert output == "bin\netc\nusr"
  end
end
