defmodule PoisonOS.Command.EditTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Command.Edit

  setup do
    tmp_dir = System.tmp_dir!()
    file_path = Path.join(tmp_dir, "edit_test_#{System.unique_integer([:positive])}.txt")
    on_exit(fn -> File.rm(file_path) end)
    {:ok, file_path: file_path}
  end

  test "inserts a line at given position", %{file_path: path} do
    File.write!(path, "line1\nline2")
    machine = %{}
    assert {:ok, ^machine} = Edit.run([path, "insert", "1", "new", "line"], machine)
    assert File.read!(path) == "line1\nnew line\nline2"
  end

  test "deletes a line at given position", %{file_path: path} do
    File.write!(path, "a\nb\nc")
    machine = %{}
    assert {:ok, ^machine} = Edit.run([path, "delete", "1"], machine)
    assert File.read!(path) == "a\nc"
  end

  test "returns error for out of range insert", %{file_path: path} do
    File.write!(path, "only")
    machine = %{}

    assert {:error, "line out of range", ^machine} =
             Edit.run([path, "insert", "5", "oops"], machine)
  end

  test "returns error for out of range delete", %{file_path: path} do
    File.write!(path, "single")
    machine = %{}
    assert {:error, "line out of range", ^machine} = Edit.run([path, "delete", "2"], machine)
  end
end
