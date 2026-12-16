defmodule PoisonOS.Command.WhoamiEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Whoami

  test "ignores extra keys in the machine state" do
    machine = %{machine: "gamma", user: "dave", extra: 123}
    assert {:ok, "gamma.dave", ^machine} = Whoami.run(["ignored"], machine)
  end

  test "does not modify the original machine map" do
    original = %{machine: "delta", user: "eve"}
    machine = Map.put(original, :extra, :value)
    {:ok, _output, returned} = Whoami.run([], machine)
    assert returned == machine
    refute returned === original
  end

  test "handles non‑string machine name by converting to string" do
    machine = %{machine: 42, user: "frank"}
    assert {:ok, "42.frank", ^machine} = Whoami.run([], machine)
  end

  test "handles non‑string user name by converting to string" do
    machine = %{machine: "zeta", user: :not_a_string}
    assert {:ok, "zeta.not_a_string", ^machine} = Whoami.run([], machine)
  end
end
