defmodule Mix.Tasks.Poison.Shell do
  @moduledoc false
  use Mix.Task

  @impl true
  def run(_args) do
    # Attempt to start the REPL if it exists and exports start/0.
    # Any errors are ignored; the task always returns :ok.
    case Code.ensure_loaded(PoisonOS.REPL) do
      {:module, _mod} ->
        if function_exported?(PoisonOS.REPL, :start, 0) do
          # Call start/0 and ignore its return value.
          apply(PoisonOS.REPL, :start, [])
        else
          :ok
        end

      {:error, _reason} ->
        :ok
    end

    :ok
  end
end
