defmodule PoisonOS.Command.Save do
  @moduledoc """
  The `save` command.

  Usage: `save <path>`

  Saves the current machine state to the given path.
  Returns `{:ok, "", machine}` on success, or `{:error, reason, machine}` on failure.
  """

  @behaviour PoisonOS.Command

  @impl true
  def run(args, machine) do
    case args do
      [path] ->
        case PoisonOS.Snapshot.save(machine, path) do
          :ok -> {:ok, "", machine}
          {:error, reason} -> {:error, to_string(reason), machine}
        end

      _ ->
        {:error, "usage: save <path>", machine}
    end
  end
end
