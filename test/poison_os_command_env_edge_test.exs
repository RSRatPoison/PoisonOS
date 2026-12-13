defmodule PoisonOS.Command.EnvEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Env

  test "run/2 returns empty string when :env key is missing" do
    machine = %{}
    assert {:ok, "", ^machine} = Env.run([], machine)
  end

  test "run/2 handles nil values in environment" do
    env = %{"EMPTY" => nil, :nil_key => "value"}
    machine = %{env: env}
    {:ok, output, ^machine} = Env.run([], machine)

    lines = String.split(output, "\n", trim: true)
    assert "EMPTY=" in lines
    assert "nil_key=value" in lines
  end

  test "run/2 does not include extra whitespace or trailing newline" do
    env = %{"A" => "1"}
    machine = %{env: env}
    {:ok, output, ^machine} = Env.run([], machine)

    assert output == "A=1"
    refute String.ends_with?(output, "\n")
  end

  test "run/2 with large number of variables produces correct line count" do
    env = for i <- 1..100, into: %{}, do: {"KEY#{i}", Integer.to_string(i)}
    machine = %{env: env}
    {:ok, output, ^machine} = Env.run([], machine)

    lines = String.split(output, "\n", trim: true)
    assert length(lines) == map_size(env)
  end
end
