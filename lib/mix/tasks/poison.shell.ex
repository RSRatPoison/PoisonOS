defmodule Mix.Tasks.Poison.Shell do
  @moduledoc """
  Starts the PoisonOS shell.

  Runs the `app.start` Mix task to boot the PoisonOS application, then
  launches the interactive REPL via `PoisonOS.REPL.start/0` if the module
  is available.
  """

  use Mix.Task

  @shortdoc "Starts the PoisonOS shell"

  @impl Mix.Task
  def run(_args) do
    Mix.Task.run("app.start")

    if Code.ensure_loaded?(PoisonOS.REPL) and function_exported?(PoisonOS.REPL, :start, 0) do
      PoisonOS.REPL.start()
    end
  end
end
