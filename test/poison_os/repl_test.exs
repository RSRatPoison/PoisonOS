defmodule PoisonOS.ReplTest do
  use ExUnit.Case, async: true

  @moduletag :capture_log

  test "module is defined" do
    assert Code.ensure_loaded?(PoisonOS.Repl)
  end

  test "module defines no public functions" do
    exported = PoisonOS.Repl.__info__(:functions)
    assert exported == []
  end

  test "module defines no macros" do
    macros = PoisonOS.Repl.__info__(:macros)
    assert macros == []
  end

  test "calling any function raises UndefinedFunctionError" do
    assert_raise UndefinedFunctionError, fn ->
      PoisonOS.Repl.some_random_function()
    end
  end
end
