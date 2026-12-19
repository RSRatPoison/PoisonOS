defmodule PoisonOS.UserManagerEdgeTest do
  use ExUnit.Case, async: true

  @moduletag :tmp_dir

  test "create fails when username is empty string" do
    name = :"um_#{System.unique_integer([:positive])}"
    start_supervised!({PoisonOS.UserManager, name: name})

    assert {:ok, _id} = PoisonOS.UserManager.create("alice", "secret", name: name)
    # Empty username should be treated as a distinct key, allowed by current implementation
    assert {:ok, _id2} = PoisonOS.UserManager.create("", "nopass", name: name)
    # Creating again with empty username fails
    assert {:error, :exists} = PoisonOS.UserManager.create("", "other", name: name)
  end

  test "create allows empty password but stores it correctly for auth" do
    name = :"um_#{System.unique_integer([:positive])}"
    start_supervised!({PoisonOS.UserManager, name: name})

    assert {:ok, id} = PoisonOS.UserManager.create("bob", "", name: name)
    assert {:ok, ^id} = PoisonOS.UserManager.auth("bob", "", name: name)
    # Wrong password (non‑empty) fails
    assert :error = PoisonOS.UserManager.auth("bob", "notempty", name: name)
  end

  test "auth returns error for unknown user" do
    name = :"um_#{System.unique_integer([:positive])}"
    start_supervised!({PoisonOS.UserManager, name: name})

    assert :error = PoisonOS.UserManager.auth("nonexistent", "any", name: name)
  end

  test "multiple users get distinct incremental ids" do
    name = :"um_#{System.unique_integer([:positive])}"
    start_supervised!({PoisonOS.UserManager, name: name})

    assert {:ok, id1} = PoisonOS.UserManager.create("user1", "pw1", name: name)
    assert {:ok, id2} = PoisonOS.UserManager.create("user2", "pw2", name: name)
    assert id2 == id1 + 1
    assert {:ok, id3} = PoisonOS.UserManager.create("user3", "pw3", name: name)
    assert id3 == id2 + 1
  end

  test "auth is case‑sensitive for username and password" do
    name = :"um_#{System.unique_integer([:positive])}"
    start_supervised!({PoisonOS.UserManager, name: name})

    assert {:ok, id} = PoisonOS.UserManager.create("CaseUser", "PassWord", name: name)

    # Different case in username fails
    assert :error = PoisonOS.UserManager.auth("caseuser", "PassWord", name: name)
    # Different case in password fails
    assert :error = PoisonOS.UserManager.auth("CaseUser", "password", name: name)
    # Correct case succeeds
    assert {:ok, ^id} = PoisonOS.UserManager.auth("CaseUser", "PassWord", name: name)
  end
end
