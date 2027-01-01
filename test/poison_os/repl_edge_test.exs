defmodule PoisonOS.ReplEdgeTest do
  use ExUnit.Case, async: true

  @moduletag :capture_log

  test "calling undefined function with zero arity raises UndefinedFunctionError" do
    assert_raise UndefinedFunctionError, fn ->
      PoisonOS.Repl.some_random_function()
    end
  end

  test "calling undefined function with one argument raises UndefinedFunctionError" do
    assert_raise UndefinedFunctionError, fn ->
      PoisonOS.Repl.some_random_function(:arg)
    end
  end

  test "calling undefined function with two arguments raises UndefinedFunctionError" do
    assert_raise UndefinedFunctionError, fn ->
      PoisonOS.Repl.some_random_function(:arg1, :arg2)
    end
  end

  test "apply/3 on undefined function raises UndefinedFunctionError" do
    assert_raise UndefinedFunctionError, fn ->
      apply(PoisonOS.Repl, :some_random_function, [])
    end
  end

  test "module has no callbacks or behaviours" do
    info = PoisonOS.Repl.module_info(:attributes)
    assert Keyword.get(info, :behaviour, []) == []
  end
end
