defmodule PoisonOS.FS.PermissionsEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.FS.Permissions

  @empty_fs %{}

  @fs_with_extra %{
    "/extra" => %{size: 42, mode: 0o644, owner: "root", created: ~U[2020-01-01 00:00:00Z]}
  }

  test "chmod on empty filesystem returns :error" do
    assert :error = Permissions.chmod(@empty_fs, "/any", 0o600)
  end

  test "stat on empty filesystem returns :error" do
    assert :error = Permissions.stat(@empty_fs, "/any")
  end

  test "chmod does not modify the original filesystem map" do
    original = %{
      "/file" => %{size: 10, mode: 0o644}
    }

    {:ok, new_fs} = Permissions.chmod(original, "/file", 0o600)
    # original map unchanged
    assert %{mode: 0o644} = original["/file"]
    # new map has updated mode
    assert %{mode: 0o600} = new_fs["/file"]
    # ensure they are different maps
    refute original == new_fs
  end

  test "stat returns only mode and size even if entry has extra keys" do
    assert {:ok, %{mode: 0o644, size: 42}} = Permissions.stat(@fs_with_extra, "/extra")
  end

  test "chmod updates mode while preserving other entry fields" do
    {:ok, new_fs} = Permissions.chmod(@fs_with_extra, "/extra", 0o600)
    entry = new_fs["/extra"]
    assert entry.mode == 0o600
    assert entry.size == 42
    assert entry.owner == "root"
    assert entry.created == ~U[2020-01-01 00:00:00Z]
  end
end
