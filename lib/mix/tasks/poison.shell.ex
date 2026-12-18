defmodule Mix.Tasks.Poison.Shell do
  @moduledoc false

  use Mix.Task

  @shortdoc "Starts the PoisonOS REPL if available"

  @impl true
  def run(_args) do
    # Ensure the REPL module is compiled and loaded before checking for start/0
    case Code.ensure_compiled(PoisonOS.REPL) do
      {:module, _mod} ->
        if function_exported?(PoisonOS.REPL, :start, 0) do
          # Call start/0 dynamically to avoid compile‑time warnings when the function is absent
          _ = apply(PoisonOS.REPL, :start, [])
          :ok
        else
          # REPL exists but does not export start/0; still consider the task successful
          :ok
        end

      {:error, _reason} ->
        # No REPL module available; the task does nothing but succeeds
        :ok
    end
  end
end
