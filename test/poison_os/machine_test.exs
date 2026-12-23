defmodule PoisonOS.MachineTest do
  use ExUnit.Case

  alias PoisonOS.Machine

  @tag :machine
  test "run_script/2 executes multiple commands and joins outputs" do
    machine = Machine.new()
    script = "echo hello\necho world"

    {output, _machine} = Machine.run_script(machine, script)

    assert output == "echo hello\necho world"
  end

  @tag :machine
  test "run_script/2 skips blank lines" do
    machine = Machine.new()
    script = "echo first\n\necho second"

    {output, _machine} = Machine.run_script(machine, script)

    assert output == "echo first\necho second"
  end

  @tag :machine
  test "run_script/2 skips comment lines starting with #" do
    machine = Machine.new()
    script = "echo first\n# this is a comment\necho second"

    {output, _machine} = Machine.run_script(machine, script)

    assert output == "echo first\necho second"
  end

  @tag :machine
  test "run_script/2 skips lines with only whitespace" do
    machine = Machine.new()
    script = "echo first\n   \n\techo second"

    {output, _machine} = Machine.run_script(machine, script)

    assert output == "echo first\necho second"
  end

  @tag :machine
  test "run_script/2 handles commands with arguments" do
    machine = Machine.new()
    script = "echo hello world\necho foo bar baz"

    {output, _machine} = Machine.run_script(machine, script)

    assert output == "echo hello world\necho foo bar baz"
  end

  @tag :machine
  test "run_script/2 returns empty output for empty script" do
    machine = Machine.new()
    script = ""

    {output, _machine} = Machine.run_script(machine, script)

    assert output == ""
  end

  @tag :machine
  test "run_script/2 returns empty output for only comments and blanks" do
    machine = Machine.new()
    script = "# comment\n\n# another\n   "

    {output, _machine} = Machine.run_script(machine, script)

    assert output == ""
  end

  @tag :machine
  test "run_script/2 passes machine state through commands" do
    machine = Machine.new()
    script = "echo first\necho second"

    {_output, final_machine} = Machine.run_script(machine, script)

    # Machine should be returned (state threaded through)
    assert final_machine.__struct__ == Machine
  end
end
