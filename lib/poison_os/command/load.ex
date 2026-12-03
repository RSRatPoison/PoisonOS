defmodule PoisonOS.Command.Load do
  @moduledoc """
  The `load` command.

  Usage: `load <path>`

  Loads a machine state from the given path, replacing the current machine.
  Returns `{:ok, "", loaded_machine}` on success, or `{:error, reason, machine}` on failure.
  """

  @behaviour PoisonOS.Command

  @impl true
  def run(args, machine) do
    case args do
      [path] ->
        case PoisonOS.Snapshot.load(path) do
          {:ok, loaded_machine} -> {:ok, "", loaded_machine}
          {:error, reason} -> {:error, to_string(reason), machine}
        end

      _ ->
        {:error, "usage: load <path>", machine}
    end
  end
end
