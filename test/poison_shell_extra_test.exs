defmodule PoisonShellExtraTest do
  use ExUnit.Case, async: true

  @moduletag :tmp_dir

  setup do
    # Clean up any existing PoisonOS.REPL module to avoid conflicts
    :code.purge(PoisonOS.REPL)
    :code.delete(PoisonOS.REPL)
    :ok
  end

  test "run/1 returns :ok when REPL module exists with start/0 returning a value" do
    test_pid = self()
    Process.put(:test_pid, test_pid)

    # Define PoisonOS.REPL at runtime with exported start/0
    Module.create(
      PoisonOS.REPL,
      quote do
        def start do
          send(Process.get(:test_pid), :repl_started)
          :some_value
        end
      end,
      file: "test/poison_shell_extra_test.exs"
    )

    assert :ok = Mix.Tasks.Poison.Shell.run([])
    assert_receive :repl_started, 500

    :code.purge(PoisonOS.REPL)
    :code.delete(PoisonOS.REPL)
  end

  test "run/1 returns :ok when REPL module is loaded but start/0 is not exported (private)" do
    # Define PoisonOS.REPL at runtime with private start/0
    Module.create(
      PoisonOS.REPL,
      quote do
        defp start, do: :ok
      end,
      file: "test/poison_shell_extra_test.exs"
    )

    refute function_exported?(PoisonOS.REPL, :start, 0)

    assert :ok = Mix.Tasks.Poison.Shell.run([])
    # No message should be sent because start/0 is not exported
    refute_receive :repl_started

    :code.purge(PoisonOS.REPL)
    :code.delete(PoisonOS.REPL)
  end
end
