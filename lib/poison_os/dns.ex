defmodule PoisonOS.DNS do
  @moduledoc """
  Simple DNS resolver.

  The resolver keeps an in‑process cache of hostname → IP address mappings.
  The public API consists of a single function:

  * `resolve(name)` – Returns `{:ok, ip}` where `ip` is a tuple
    `{a, b, c, d}` for IPv4 addresses, or `{:error, :not_found}` if the
    hostname cannot be resolved.

  The cache is stored in an `Agent`. The process can be started with
  `start_link/1`, accepting an optional `:name` option (defaulting to the
  module name). The cache is scoped to the process, so tests start a
  supervised instance with a unique name.
  """

  use Agent

  @type ip :: {0..255, 0..255, 0..255, 0..255}
  @type cache :: %{optional(String.t()) => ip()}

  @spec start_link(keyword()) :: {:ok, pid()} | {:error, term()}
  def start_link(opts \\ []) do
    name = Keyword.get(opts, :name, __MODULE__)

    case Agent.start_link(fn -> %{} end, name: name) do
      {:ok, pid} ->
        # Store the chosen name in persistent term so that resolve/1 can locate it.
        :persistent_term.put({__MODULE__, :cache_name}, name)
        {:ok, pid}

      error ->
        error
    end
  end

  @doc """
  Resolves a hostname to an IPv4 address.

  Returns `{:ok, ip}` on success or `{:error, :not_found}` if the name cannot
  be resolved.
  """
  @spec resolve(String.t()) :: {:ok, ip()} | {:error, :not_found}
  def resolve(name) when is_binary(name) do
    cache_name = :persistent_term.get({__MODULE__, :cache_name}, __MODULE__)

    case get_cached(cache_name, name) do
      {:ok, ip} ->
        {:ok, ip}

      :miss ->
        case :inet.getaddr(String.to_charlist(name), :inet) do
          {:ok, ip_tuple} when is_tuple(ip_tuple) ->
            put_cached(cache_name, name, ip_tuple)
            {:ok, ip_tuple}

          {:error, _reason} ->
            {:error, :not_found}
        end
    end
  end

  defp get_cached(cache_name, name) do
    case Agent.get(cache_name, &Map.get(&1, name)) do
      nil -> :miss
      ip -> {:ok, ip}
    end
  end

  defp put_cached(cache_name, name, ip) do
    Agent.update(cache_name, &Map.put(&1, name, ip))
  end
end
