defmodule PoisonOS.Command.SaveTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Save
  alias PoisonOS.Machine

  setup do
    path = Path.join(System.tmp_dir!(), "save_test_#{System.unique_integer([:positive])}.snap")
    on_exit(fn -> File.rm(path) end)
    %{path: path}
  end

  test "saves machine state to path", %{path: path} do
    machine = Machine.new()
    result = Save.run([path], machine)

    assert {:ok, "", ^machine} = result
    assert File.exists?(path)
  end

  test "returns error for missing argument", %{path: _path} do
    machine = Machine.new()
    assert {:error, "usage: save <path>", ^machine} = Save.run([], machine)
  end

  test "returns error for too many arguments", %{path: _path} do
    machine = Machine.new()
    assert {:error, "usage: save <path>", ^machine} = Save.run(["a", "b"], machine)
  end
end
