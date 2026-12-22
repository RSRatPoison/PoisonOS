defmodule PoisonOS.Snapshot do
  @moduledoc """
  Persistence helpers for a full `PoisonOS` machine state.

  The module offers two pure functions that work with the file system:

  * `save/2` – Serialises a machine term to a binary and writes it to a file.
  * `load/1` – Reads a file, deserialises the binary and returns the original term.

  Both functions return the same shape of result that the underlying
  `File` module uses, making them easy to compose with other Elixir code.
  """

  @type machine :: term()
  @type path :: Path.t()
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
