defmodule PoisonOS.Signal do
  @moduledoc """
  Simple signal handling for processes.

  This module provides a lightweight mechanism to register and invoke
  callbacks (handlers) associated with arbitrary signals on a given process.
  It is implemented as an `Agent` that stores a map where the key is a
  `{pid, signal}` tuple and the value is a list of zero‑arity functions.

  The internal agent is started lazily on first use and is registered under
  the module name (`PoisonOS.Signal`). It can therefore be located with
  `Process.whereis/1`.

  ## Public API

  * `register/3` – Register a handler for a signal on a process.
  * `send/2` – Send a signal to a process, invoking all registered handlers.
  * `list/1` – List all handlers registered for a process.
  """

  use Agent

  @typedoc "Arbitrary signal identifier."
  @type signal :: term()

  @typedoc "Zero‑arity function to be executed when a signal is received."
  @type handler :: (-> any())

  @doc """
  Starts the internal `Agent` that stores signal handlers.

  The agent holds a map with keys `{pid, signal}` and values `list(handler)`.
  It is started with an empty map.

  ## Options

    * `:name` – the registered name of the agent (defaults to the module name).

  Returns `{:ok, pid}` on success.
  """
  @spec start_link(keyword()) :: {:ok, pid()}
  def start_link(opts \\ []) do
    Agent.start_link(fn -> %{} end, opts)
  end

  @doc """
  Registers a zero‑arity function as a handler for `signal` on `pid`.

  If the same `{pid, signal}` pair already has handlers, the new handler is
  prepended to the list.

  Returns `:ok`.
  """
  @spec register(pid(), signal(), handler()) :: :ok
  def register(pid, signal, fun) when is_function(fun, 0) do
    ensure_agent!()

    Agent.update(__MODULE__, fn state ->
      Map.update(state, {pid, signal}, [fun], &[fun | &1])
    end)
  end

  @doc """
  Sends `signal` to `pid`, invoking all registered handlers.

  If the target process is alive, each handler is called in turn.
  Returns `:ok` on success, or `{:error, :noproc}` if the process does not exist.
  """
  @spec send(pid(), signal()) :: :ok | {:error, :noproc}
  def send(pid, signal) do
    if Process.alive?(pid) do
      ensure_agent!()

      handlers = Agent.get(__MODULE__, fn state -> Map.get(state, {pid, signal}, []) end)
      Enum.each(handlers, fn fun -> fun.() end)
      :ok
    else
      {:error, :noproc}
    end
  end

  @doc """
  Returns a list of `{signal, handler}` tuples registered for `pid`.

  The list is built from the internal map and contains all handlers for the
  given process, regardless of the signal they are associated with.
  """
  @spec list(pid()) :: [{signal(), handler()}]
  def list(pid) do
    ensure_agent!()

    Agent.get(__MODULE__, fn state ->
      state
      |> Enum.filter(fn {{p, _sig}, _fun} -> p == pid end)
      |> Enum.flat_map(fn {{_p, sig}, funs} -> Enum.map(funs, &{sig, &1}) end)
    end)
  end

  # Ensures the internal agent is started and registered under the module name.
  @spec ensure_agent!() :: :ok
  defp ensure_agent! do
    case Process.whereis(__MODULE__) do
      nil -> {:ok, _} = start_link(name: __MODULE__)
      _pid -> :ok
    end
  end
end
