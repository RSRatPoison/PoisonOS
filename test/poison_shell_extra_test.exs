defmodule PoisonShellExtraTest do
  use ExUnit.Case, async: true

  @moduletag :tmp_dir

  test "run/1 returns :ok when REPL module exists with start/0 returning a value" do
    Process.put(:test_pid, self())

    defmodule :"Elixir.PoisonOS.REPL" do
      def start do
        send(Process.get(:test_pid), :repl_started)
        :some_value
      end
    end

    :code.ensure_loaded(PoisonOS.REPL)

    assert :ok = Mix.Tasks.Poison.Shell.run([])
    assert_receive :repl_started, 500

    :code.purge(PoisonOS.REPL)
    :code.delete(PoisonOS.REPL)
  end

  test "run/1 returns :ok when REPL module is loaded but start/0 is not exported (private)" do
    defmodule :"Elixir.PoisonOS.REPL" do
      defp start, do: :ok
    end

    :code.ensure_loaded(PoisonOS.REPL)

    refute function_exported?(PoisonOS.REPL, :start, 0)

    assert :ok = Mix.Tasks.Poison.Shell.run([])
    # No message should be sent because start/0 is not exported
    refute_received :repl_started

    :code.purge(PoisonOS.REPL)
    :code.delete(PoisonOS.REPL)
  end
end
