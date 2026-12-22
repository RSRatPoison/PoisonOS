defmodule PoisonOS.Snapshot do
  @moduledoc """
  Utilities for persisting and restoring the complete state of a `PoisonOS`
  machine.

  The snapshot is stored using Erlang's external term format
  (`:erlang.term_to_binary/1`).  This format is binary, compact and can be
  safely round‑tripped with `:erlang.binary_to_term/2` using the `[:safe]`
  option, which prevents execution of potentially unsafe code.

  Two pure functions are provided:

  * `save/2` – Serialises a machine term and writes the binary to a file.
  * `load/1` – Reads a file and deserialises the binary back to the original
    term.

  Both functions delegate to the standard `File` module and therefore return
  the same result shapes (`:ok` or `{:error, reason}`) that `File` uses.  This
  makes them easy to compose with other Elixir code that works with file I/O.

  ## Types

  * `machine/0` – any term representing the complete state of a `PoisonOS`
    machine.
  * `path/0` – a filesystem path accepted by the `File` module.
  * `reason/0` – a term describing why an operation failed; typically an atom
    or a more descriptive value.
  """

  @typedoc "An arbitrary term representing the full machine state."
  @type machine :: term()

  @typedoc "A filesystem path, as accepted by the `File` module."
  @type path :: Path.t()

  @typedoc "A reason for failure, typically an atom or a descriptive term."
  @type reason :: term()

  @doc """
  Serialises `machine` and writes the resulting binary to `path`.

  The function delegates to `File.write/2`. It returns `:ok` on success
  or `{:error, reason}` if the write fails.

  ## Examples

      iex> :ok = PoisonOS.Snapshot.save(%{foo: :bar}, "tmp.bin")
      :ok
  """
  @spec save(machine(), path()) :: :ok | {:error, reason()}
  def save(machine, path) do
    binary = :erlang.term_to_binary(machine)
    File.write(path, binary)
  end

  @doc """
  Reads a snapshot file from `path` and deserialises its contents.

  The file is read with `File.read/1`. If the read succeeds, the binary
  is converted back to a term using `:erlang.binary_to_term/2` in safe
  mode. Errors during reading or deserialisation are returned as
  `{:error, reason}`.

  ## Examples

      iex> {:ok, state} = PoisonOS.Snapshot.load("tmp.bin")
      {:ok, %{foo: :bar}}
  """
  @spec load(path()) :: {:ok, machine()} | {:error, reason()}
  def load(path) do
    case File.read(path) do
      {:ok, binary} ->
        try do
          {:ok, :erlang.binary_to_term(binary, [:safe])}
        rescue
          _ -> {:error, :invalid_binary}
        end

      {:error, reason} ->
        {:error, reason}
    end
  end
end
