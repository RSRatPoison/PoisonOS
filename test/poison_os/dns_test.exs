defmodule PoisonOS.DNSTest do
  use ExUnit.Case, async: true

  setup do
    name = :"dns_#{System.unique_integer([:positive])}"
    start_supervised!({PoisonOS.DNS, name: name})
    {:ok, name: name}
  end

  test "resolves localhost to 127.0.0.1", %{name: name} do
    # Ensure the resolver uses the started process
    assert {:ok, {127, 0, 0, 1}} = :erlang.apply(PoisonOS.DNS, :resolve, ["localhost"])
  end

  test "caches results", %{name: name} do
    # First call populates the cache
    assert {:ok, ip1} = PoisonOS.DNS.resolve("localhost")
    # Directly inspect the cache via the Agent
    cached = Agent.get(name, &Map.get(&1, "localhost"))
    assert cached == ip1

    # Second call should hit the cache (no external lookup)
    assert {:ok, ip2} = PoisonOS.DNS.resolve("localhost")
    assert ip2 == ip1
  end

  test "returns error for unknown host", %{name: _name} do
    assert {:error, :not_found} = PoisonOS.DNS.resolve("nonexistent.invalid")
  end
end
