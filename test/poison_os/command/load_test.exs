defmodule PoisonOS.Command.LoadTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Load
  alias PoisonOS.Machine
  alias PoisonOS.Snapshot

  setup do
    path = Path.join(System.tmp_dir!(), "load_test_#{System.unique_integer([:positive])}.snap")
    on_exit(fn -> File.rm(path) end)
    %{path: path}
  end

  test "loads machine state from path", %{path: path} do
    original = Machine.new()
    :ok = Snapshot.save(original, path)

    current = Machine.new()
    result = Load.run([path], current)

    assert {:ok, "", loaded} = result
    assert loaded == original
  end

  test "returns error for missing argument", %{path: _path} do
    machine = Machine.new()
    assert {:error, "usage: load <path>", ^machine} = Load.run([], machine)
  end

  test "returns error for too many arguments", %{path: _path} do
    machine = Machine.new()
    assert {:error, "usage: load <path>", ^machine} = Load.run(["a", "b"], machine)
  end

  test "returns error when file does not exist", %{path: path} do
    machine = Machine.new()
    assert {:error, _reason, ^machine} = Load.run([path], machine)
  end
end
