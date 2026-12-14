defmodule PoisonOS.Command.LoadEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Load
  alias PoisonOS.Machine
  alias PoisonOS.Snapshot

  setup do
    tmp_dir = System.tmp_dir!()
    # valid snapshot path
    valid_path = Path.join(tmp_dir, "load_edge_valid_#{System.unique_integer([:positive])}.snap")
    # corrupted snapshot path
    corrupt_path =
      Path.join(tmp_dir, "load_edge_corrupt_#{System.unique_integer([:positive])}.snap")

    # directory path
    dir_path = Path.join(tmp_dir, "load_edge_dir_#{System.unique_integer([:positive])}")

    File.mkdir_p!(dir_path)

    on_exit(fn ->
      File.rm(valid_path)
      File.rm(corrupt_path)
      File.rmdir(dir_path)
    end)

    %{valid_path: valid_path, corrupt_path: corrupt_path, dir_path: dir_path}
  end

  test "error when snapshot file is corrupted", %{corrupt_path: path} do
    # write nonsense data that Snapshot.load cannot parse
    :ok = File.write(path, "not a valid snapshot")
    machine = Machine.new()
    assert {:error, _reason, ^machine} = Load.run([path], machine)
  end

  test "error when path points to a directory", %{dir_path: path} do
    machine = Machine.new()
    assert {:error, _reason, ^machine} = Load.run([path], machine)
  end

  test "loading from a valid snapshot does not modify original machine", %{valid_path: path} do
    original = Machine.new()
    :ok = Snapshot.save(original, path)

    # mutate current machine before load to ensure it gets replaced
    current = Machine.new() |> Map.put(:some_key, :some_value)
    {:ok, "", loaded} = Load.run([path], current)

    assert loaded == original
    refute Map.has_key?(loaded, :some_key)
  end
end
