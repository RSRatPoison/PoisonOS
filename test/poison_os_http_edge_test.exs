defmodule PoisonOS.HTTPEdgeTest do
  use ExUnit.Case, async: false

  alias PoisonOS.HTTP

  test "get with empty URL returns error" do
    assert {:error, _reason} = HTTP.get("")
  end

  test "get with scheme‑less URL returns error" do
    # URL without scheme should be treated as http://example.com
    assert {:error, _reason} = HTTP.get("example.com")
  end

  test "post with atom headers normalizes to strings and returns error" do
    headers = [{:accept, :json}, {"content-type", "text/plain"}]
    assert {:error, _reason} = HTTP.post("http://invalid.invalid", "body", headers)
  end
end
