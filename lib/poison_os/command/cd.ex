defmodule PoisonOS.Command.Cd do
  @moduledoc """
  Implements the `cd` command.

  * With no arguments it changes the current directory to `/`.
  * With one argument it resolves the path, checks that the directory exists
    via `PoisonOS.FS.ls/2`, and updates the machine's `cwd` on success.
  * On failure it returns `{:error, message, machine}`.
  """
  @behaviour PoisonOS.Command

  @impl true
  @spec run([String.t()], map()) ::
          {String.t(), map()} | {:error, String.t(), map()}
  def run([], machine) do
    run(["/"], machine)
  end

  def run([path], machine) do
    resolved = PoisonOS.Machine.resolve(machine, path)

    cond do
      resolved == "/" ->
        {"", %{machine | cwd: resolved}}

      true ->
        case PoisonOS.FS.ls(PoisonOS.Path.split(resolved), machine.fs) do
          {:ok, _entries} ->
            {"", %{machine | cwd: resolved}}

          _error ->
            {:error, "no such directory: " <> path, machine}
        end
    end
  end
end
