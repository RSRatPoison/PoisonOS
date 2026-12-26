defmodule PoisonOS.Command.PwdTest do
  use ExUnit.Case, async: true

  test "returns current working directory" do
    machine = %{cwd: "/home/user", fs: %{}}
    {output, _} = PoisonOS.Command.Pwd.run([], machine)
    assert output == "/home/user"
  end
end
