defmodule PoisonOS.ThemeEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Theme

  test "colors/0 returns a map that can be independently modified" do
    first = Theme.colors()
    second = Theme.colors()
    assert is_map(first)
    assert is_map(second)
    assert first == second

    # Mutating the first map should not affect the second
    modified = Map.put(first, :new_key, "#FFFFFF")
    assert Map.has_key?(modified, :new_key)
    refute Map.has_key?(second, :new_key)
  end

  test "color/1 raises FunctionClauseError for non‑atom input" do
    assert_raise FunctionClauseError, fn -> Theme.color("primary") end
    assert_raise FunctionClauseError, fn -> Theme.color(123) end
  end

  test "rgb/1 raises FunctionClauseError for non‑atom input and returns :error for unknown atoms" do
    assert_raise FunctionClauseError, fn -> Theme.rgb("primary") end
    assert :error = Theme.rgb(:unknown_atom)
  end

  test "rgb/1 returns :error for a name not present in the palette" do
    assert :error = Theme.rgb(:nonexistent)
  end
end
