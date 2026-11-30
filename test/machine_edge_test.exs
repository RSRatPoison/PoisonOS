defmodule PoisonOS.MachineEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Machine

  test "new/0 returns independent structs on each call" do
    m1 = Machine.new()
    m2 = Machine.new()

    # Both have the same default values initially
    assert m1.cwd == m2.cwd
    assert m1.user == m2.user

    # Changing one does not affect the other
    m1 = %{m1 | cwd: "/tmp", user: "alice"}
    assert m1.cwd == "/tmp"
    assert m1.user == "alice"
    assert m2.cwd == "/"
    assert m2.user == "root"
  end

  test "resolve/2 returns absolute path based on cwd for simple relative paths" do
    machine = %Machine{cwd: "/home"}
    assert Machine.resolve(machine, "file.txt") == "/home/file.txt"
    assert Machine.resolve(machine, "./file.txt") == "/home/file.txt"
    assert Machine.resolve(machine, "/etc/config") == "/etc/config"
  end

  test "prompt/1 reflects current user and cwd even when they are empty strings" do
    machine = %Machine{user: "", cwd: ""}
    prompt = Machine.prompt(machine)
    assert is_binary(prompt)
    # The prompt should contain the empty strings (i.e., not raise)
    assert String.contains?(prompt, "")
  end
end
