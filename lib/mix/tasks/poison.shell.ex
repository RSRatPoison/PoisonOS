defmodule Mix.Tasks.Poison.Shell do
  @moduledoc """
  Mix task that starts the PoisonOS interactive shell.

  The task performs two steps:

  1. Runs the built‑in `app.start` Mix task to ensure the PoisonOS
     application and its supervision tree are started.
  2. If the `PoisonOS.REPL` module is compiled and exports a `start/0`
     function, it is invoked to launch the REPL.

  This task is intended to be used from the command line:

      mix poison.shell

  It does not accept any arguments; any provided arguments are ignored.
  """

  use Mix.Task

  @shortdoc "Starts the PoisonOS shell"

  @impl true
  @doc """
  Starts the PoisonOS application and, when available, the REPL.

  The function ignores its argument list, runs `Mix.Task.run/1` with
  `"app.start"` to boot the application, and then conditionally starts the
  REPL if the `PoisonOS.REPL` module is loaded and implements `start/0`.

  Returns `:ok` after the task has been executed.
  """
  @spec run([String.t()]) :: :ok
  def run(_args) do
    Mix.Task.run("app.start")

    if Code.ensure_loaded?(PoisonOS.REPL) and function_exported?(PoisonOS.REPL, :start, 0) do
      # Use `apply/3` to avoid compile‑time warnings when the module or function
      # may not be present at compilation time.
      apply(PoisonOS.REPL, :start, [])
    end

    :ok
  end
end
