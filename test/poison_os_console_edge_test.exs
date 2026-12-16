defmodule PoisonOS.ConsoleEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Console

  test "write with empty string leaves buffer unchanged" do
    console = Console.new() |> Console.write("")
    assert console.buffer == ""
    console = Console.write(console, "test")
    assert console.buffer == "test"
    console = Console.write(console, "")
    assert console.buffer == "test"
  end

  test "read more characters than present returns whole buffer and empties it" do
    console = Console.new() |> Console.write("short")
    {out, console} = Console.read(console, 10)
    assert out == "short"
    assert console.buffer == ""
  end

  test "reading from an empty buffer returns empty string and unchanged buffer" do
    console = Console.new()
    {out, console} = Console.read(console, 5)
    assert out == ""
    assert console.buffer == ""
  end

  test "read with negative count raises FunctionClauseError" do
    console = Console.new() |> Console.write("data")

    assert_raise FunctionClauseError, fn ->
      Console.read(console, -1)
    end
  end
end
