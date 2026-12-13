defmodule PoisonOS.Command.EchoEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Echo

  test "handles arguments that are empty strings" do
    machine = %{state: :idle}
    args = ["", "", ""]
    assert {:ok, "  ", ^machine} = Echo.run(args, machine)
  end

  test "preserves machine map identity for complex map" do
    machine = %{a: 1, b: %{c: 2}, d: [:x, :y]}
    args = ["foo", "bar"]
    {:ok, _out, returned} = Echo.run(args, machine)
    assert returned == machine
    assert :erlang.phash2(returned) == :erlang.phash2(machine)
  end

  test "joins a large number of arguments efficiently" do
    machine = %{}
    args = Enum.map(1..1_000, &Integer.to_string/1)
    expected = Enum.join(args, " ")
    assert {:ok, ^expected, ^machine} = Echo.run(args, machine)
  end

  test "trims no whitespace when arguments contain leading/trailing spaces" do
    machine = %{}
    args = ["  leading", "trailing  "]
    assert {:ok, "  leading trailing  ", ^machine} = Echo.run(args, machine)
  end
end
