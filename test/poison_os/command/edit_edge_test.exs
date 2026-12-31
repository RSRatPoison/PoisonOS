defmodule PoisonOS.Command.EditEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Edit

  setup do
    tmp_dir = System.tmp_dir!()
    file_path = Path.join(tmp_dir, "edit_edge_#{System.unique_integer([:positive])}.txt")
    on_exit(fn -> File.rm(file_path) end)
    {:ok, file_path: file_path}
  end

  test "inserts at end of file (line equals length)", %{file_path: path} do
    File.write!(path, "first\nsecond")
    machine = %{}
    # length is 2, inserting at line 2 appends
    assert {:ok, ^machine} = Edit.run([path, "insert", "2", "third"], machine)
    assert File.read!(path) == "first\nsecond\nthird"
  end

  test "deletes the last line", %{file_path: path} do
    File.write!(path, "one\ntwo\nthree")
    machine = %{}
    # delete line index 2 (last)
    assert {:ok, ^machine} = Edit.run([path, "delete", "2"], machine)
    assert File.read!(path) == "one\ntwo"
  end

  test "returns error for non‑integer line number on insert", %{file_path: path} do
    File.write!(path, "a")
    machine = %{}

    assert {:error, "invalid line number", ^machine} =
             Edit.run([path, "insert", "not_a_number", "text"], machine)
  end

  test "returns error for non‑integer line number on delete", %{file_path: path} do
    File.write!(path, "a")
    machine = %{}

    assert {:error, "invalid line number", ^machine} =
             Edit.run([path, "delete", "NaN"], machine)
  end

  test "returns error when file does not exist", %{file_path: path} do
    # ensure file is absent
    File.rm(path)
    machine = %{}
    assert {:error, message, ^machine} = Edit.run([path, "insert", "0", "text"], machine)
    assert message =~ "read error:"
  end

  test "returns error for completely invalid arguments", %{file_path: path} do
    machine = %{}
    assert {:error, "invalid arguments", ^machine} = Edit.run([path, "unknown", "0"], machine)
  end
end
