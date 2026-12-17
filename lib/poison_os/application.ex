defmodule PoisonOS.Application do
  @moduledoc """
  OTP application callback module for **PoisonOS**.

  This module defines the entry point for the PoisonOS OTP application.
  When the application is started, a supervision tree is built and started.
  The current supervision tree contains only the IPC subsystem, but the
  `children` list can be extended as new core services are added.

  The top‑level supervisor is started with a `:one_for_one` strategy and
  registered under the name `PoisonOS.Supervisor`.  All child processes are
  started under this supervisor.
  """

  use Application

  @doc """
  Starts the application supervision tree.

  This callback is invoked by the runtime when the application is started.
  It builds a list of child specifications and starts a supervisor with the
  given options.

  ## Parameters

    * `_type` – the start type, ignored in this implementation.
    * `_args` – start arguments, ignored in this implementation.

  ## Return value

  Returns `{:ok, pid}` on success where `pid` is the supervisor's PID, or
  `{:error, reason}` if the supervisor could not be started.
  """
  @spec start(term(), term()) :: {:ok, pid()} | {:error, term()}
  @impl true
  def start(_type, _args) do
    children = [
      PoisonOS.IPC
    ]

    opts = [strategy: :one_for_one, name: PoisonOS.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
