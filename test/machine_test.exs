defmodule PoisonOS.MachineTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Machine

  test "new/0 returns a machine with defaults and initialized subsystems" do
    machine = Machine.new()

    assert %Machine{} = machine
    assert machine.cwd == "/"
    assert machine.user == "root"
    assert is_binary(machine.stdin)
    assert machine.stdin == ""

    # subsystems should be non-nil
    assert machine.fs != nil
    assert machine.mem != nil
    assert machine.sched != nil
    assert machine.env != nil
    assert machine.perms != nil
    assert machine.console != nil
  end

  test "resolve/2 returns absolute path based on cwd" do
    machine = %Machine{cwd: "/home"}
    assert Machine.resolve(machine, "file.txt") == "/home/file.txt"
    assert Machine.resolve(machine, "/etc/config") == "/etc/config"
  end

  test "prompt/1 returns a binary prompt string" do
    machine = %Machine{user: "alice", cwd: "/var"}
    prompt = Machine.prompt(machine)
    assert is_binary(prompt)
    # basic sanity check: contains user and cwd
    assert String.contains?(prompt, "alice")
    assert String.contains?(prompt, "/var")
  end
end
