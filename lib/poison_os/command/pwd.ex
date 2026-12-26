defmodule PoisonOS.Command.Pwd do
  @moduledoc """
  Implements the `pwd` command.

  `run/2` returns `{output, machine}` where `output` is the current working
  directory as a string.
  """
  @behaviour PoisonOS.Command

  @impl true
  @spec run([String.t()], map()) :: {String.t(), map()}
  def run(_args, machine) do
    {machine.cwd, machine}
  end
end
