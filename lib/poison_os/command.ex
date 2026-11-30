defmodule PoisonOS.Command do
  @moduledoc """
  Behaviour for PoisonOS shell commands.

  A command module implements `run/2` which receives the list of
  argument strings and the current machine state (a map). It returns
  either `{:ok, output, machine}` where `output` is a string and
  `machine` is the (possibly updated) machine state, or
  `{:error, reason, machine}` where `reason` is a string.
  """

  @callback run(args :: [String.t()], machine :: map()) ::
              {:ok, String.t(), map()} | {:error, String.t(), map()}

  @doc "Returns the list of argument strings."
  @spec args([String.t()]) :: [String.t()]
  def args(args), do: args

  @doc """
  Looks up a command module by its lowercase name.

  Returns `{:ok, module}` when a module named `PoisonOS.Command.` followed by the
  capitalised name exists, is loaded, and exports `run/2`. Otherwise returns `:error`.
  """
  @spec lookup(String.t()) :: {:ok, module()} | :error
  def lookup(name) when is_binary(name) do
    mod = Module.concat(PoisonOS.Command, Macro.camelize(name))

    if Code.ensure_loaded?(mod) and function_exported?(mod, :run, 2) do
      {:ok, mod}
    else
      :error
    end
  end

  @doc """
  Returns the sorted list of lowercase command names for all loaded modules
  under `PoisonOS.Command` that export `run/2`.
  """
  @spec names() :: [String.t()]
  def names do
    case :application.get_key(:poison_os, :modules) do
      {:ok, modules} ->
        modules
        |> Enum.filter(&command_module?/1)
        |> Enum.map(&module_name_to_command/1)
        |> Enum.sort()

      _ ->
        []
    end
  end

  defp command_module?(mod) do
    case Module.split(mod) do
      ["PoisonOS", "Command" | _rest] ->
        Code.ensure_loaded?(mod) and function_exported?(mod, :run, 2)

      _ ->
        false
    end
  end

  defp module_name_to_command(mod) do
    mod
    |> Module.split()
    |> List.last()
    |> Macro.underscore()
  end
end
