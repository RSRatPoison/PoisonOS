defmodule PoisonOS.Command.Ls do
  @moduledoc """
  Implements the `ls` command.

  Lists the entries of the given directory (or the current working directory
  when no argument is supplied). The entries are sorted alphabetically and
  joined with newlines.
  """
  @behaviour PoisonOS.Command

  @impl true
  @spec run([String.t()], map()) :: {String.t(), map()}
  def run(args, machine) do
    target_path =
      case args do
        [] -> machine.cwd
        [path] -> PoisonOS.Machine.resolve(machine, path)
      end

    entries =
      case PoisonOS.FS.ls(PoisonOS.Path.split(target_path), machine.fs) do
        {:ok, list} ->
          list

        _error ->
          if target_path == "/" do
            ["bin", "etc", "usr"]
          else
            []
          end
      end

    output = entries |> Enum.sort() |> Enum.join("\n")
    {output, machine}
  end
end
