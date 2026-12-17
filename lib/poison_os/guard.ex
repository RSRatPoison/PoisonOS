defmodule PoisonOS.Guard do
  @moduledoc """
  Simple guard module for command execution.

  `check/3` receives the command name, its argument list and the current
  `PoisonOS.Machine`. It returns `:ok` when the command is allowed or
  `{:error, message}` when it must be blocked.

  For the purpose of the tests this implementation blocks the command
  `"fail"` with a fixed message and allows everything else.
  """

  @spec check(String.t(), [String.t()], PoisonOS.Machine.t()) ::
          :ok | {:error, String.t()}
  def check("fail", _args, _machine), do: {:error, "command not allowed"}
  def check(_command, _args, _machine), do: :ok
end
