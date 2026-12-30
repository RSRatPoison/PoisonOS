defmodule PoisonOS.DNSEdgeTest do
  use ExUnit.Case, async: true

  test "resolve with empty string returns not_found" do
    name = :"dns_#{System.unique_integer([:positive])}"
    start_supervised!({PoisonOS.DNS, name: name})

    assert {:error, :not_found} = PoisonOS.DNS.resolve("")
  end

  test "resolve with non‑binary argument raises FunctionClauseError" do
    name = :"dns_#{System.unique_integer([:positive])}"
    start_supervised!({PoisonOS.DNS, name: name})

    assert_raise FunctionClauseError, fn ->
      PoisonOS.DNS.resolve(:atom_name)
    end
  end
end
