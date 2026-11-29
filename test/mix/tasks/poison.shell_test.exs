defmodule Mix.Tasks.Poison.ShellTest do
  use ExUnit.Case, async: true

  @moduletag :tmp_dir

  test "run/1 returns :ok and starts the REPL when present" do
    Process.put(:test_pid, self())

    # Define the REPL module at the top level to be discovered by the task
    defmodule :"Elixir.PoisonOS.REPL" do
      def start do
        send(Process.get(:test_pid), :repl_started)
      end
    end

    # Ensure the module is loaded
    :code.ensure_loaded(PoisonOS.REPL)

    assert :ok = Mix.Tasks.Poison.Shell.run([])
    assert_receive :repl_started, 500

    # Cleanup
    :code.purge(PoisonOS.REPL)
    :code.delete(PoisonOS.REPL)
  end

  test "run/1 returns :ok and does not crash when REPL module is absent" do
    # Ensure the REPL module is not loaded
    :code.purge(PoisonOS.REPL)
    :code.delete(PoisonOS.REPL)

    assert :ok = Mix.Tasks.Poison.Shell.run(["unexpected", "args"])
  end

  test "run/1 returns :ok when REPL module exists without start/0" do
    # Define a REPL module without a start/0 function
    defmodule :"Elixir.PoisonOS.REPL" do
      def not_start, do: :ok
    end

    :code.ensure_loaded(PoisonOS.REPL)

    assert :ok = Mix.Tasks.Poison.Shell.run([])
    # No message should be sent
    refute_received :repl_started

    # Cleanup
    :code.purge(PoisonOS.REPL)
    :code.delete(PoisonOS.REPL)
  end

  test "run/1 ignores its arguments" do
    Process.put(:test_pid, self())

    defmodule :"Elixir.PoisonOS.REPL" do
      def start do
        send(Process.get(:test_pid), :repl_started)
      end
    end

    :code.ensure_loaded(PoisonOS.REPL)

    assert :ok = Mix.Tasks.Poison.Shell.run(["foo", "bar", "baz"])
    assert_receive :repl_started, 500

    # Cleanup
    :code.purge(PoisonOS.REPL)
    :code.delete(PoisonOS.REPL)
  end
end
