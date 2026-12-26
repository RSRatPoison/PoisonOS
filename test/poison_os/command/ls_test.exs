defmodule PoisonOS.Command.LsTest do
  use ExUnit.Case, async: true

  test "ls with no args lists cwd" do
    machine = %{cwd: "/", fs: %{}}
    {output, _} = PoisonOS.Command.Ls.run([], machine)
    assert output == "bin\netc\nusr"
  end

  test "ls with path argument lists that directory" do
    machine = %{cwd: "/", fs: %{}}
    {output, _} = PoisonOS.Command.Ls.run(["/"], machine)
    assert output == "bin\netc\nusr"
  end
end
