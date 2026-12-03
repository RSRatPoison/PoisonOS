defmodule PoisonOS.Command.SaveEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Save
  alias PoisonOS.Machine

  setup do
    # Create a temporary directory to use as an invalid save target
    dir_path = Path.join(System.tmp_dir!(), "save_dir_#{System.unique_integer([:positive])}")
    File.mkdir_p!(dir_path)

    # Create a path inside a non‑existent parent directory
    missing_parent =
      Path.join(System.tmp_dir!(), "nonexistent_#{System.unique_integer([:positive])}")

    missing_path = Path.join(missing_parent, "file.snap")

    on_exit(fn ->
      File.rm_rf(dir_path)
      File.rm_rf(missing_parent)
    end)

    %{dir_path: dir_path, missing_path: missing_path}
  end

  test "returns error when path is a directory", %{dir_path: dir_path} do
    machine = Machine.new()
    assert {:error, reason, ^machine} = Save.run([dir_path], machine)
    assert is_binary(reason)
    # Ensure the directory still exists and no file was created inside it
    assert File.dir?(dir_path)
    assert [] = File.ls!(dir_path)
  end

  test "returns error when parent directory does not exist", %{missing_path: missing_path} do
    machine = Machine.new()
    assert {:error, reason, ^machine} = Save.run([missing_path], machine)
    assert is_binary(reason)
    # The parent directory should not have been created by the command
    assert not File.dir?(Path.dirname(missing_path))
  end
end
