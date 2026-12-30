defmodule PoisonOS.Command.Echo do
  @moduledoc """
  Implements the `echo` command.

  The command concatenates its arguments separated by a single space and
  returns the resulting string as output. The machine state is passed
  through unchanged.

  The `run/2` function conforms to the `PoisonOS.Command` behaviour and
  returns a tuple in the form `{:ok, output, machine}`.
  """

  @behaviour PoisonOS.Command

  @doc """
  Executes the echo command.

  ## Parameters

    * `args` – a list of strings to be echoed.
    * `machine` – the current machine state, which is returned unchanged.

  ## Returns

  `{:ok, output, machine}` where `output` is the arguments joined by a
  single space.

  ## Examples

      iex> PoisonOS.Command.Echo.run(["hello", "world"], :state)
      {:ok, "hello world", :state}
  """
  @spec run([String.t()], any()) :: {:ok, String.t(), any()}
  @impl true
  def run(args, machine) do
    output = Enum.join(args, " ")
    {:ok, output, machine}
  end
end
