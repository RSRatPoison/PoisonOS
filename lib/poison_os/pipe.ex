defmodule PoisonOS.Pipe do
  @moduledoc """
  A bounded byte buffer used for inter‑process communication.

  The pipe stores a binary buffer up to a fixed `capacity`. Data can be
  written to the end of the buffer and read from the front in a first‑in,
  first‑out (FIFO) manner.

  The implementation is deliberately simple: the whole buffer is kept as a
  binary in memory. This is sufficient for the tests and for the typical
  use‑cases within PoisonOS where pipes are short‑lived and relatively small.

  ## Public API

  * `new/1` – creates a pipe with the given positive integer `capacity`.
  * `write/2` – appends a binary to the pipe, returning `{:ok, pipe}` on
    success or `{:error, :full}` when the data would exceed the capacity.
  * `read/2` – removes up to `n` bytes from the front of the pipe,
    returning `{data, pipe}` where `data` is the extracted binary.
  * `size/1` – returns the number of bytes currently stored in the pipe.
  """

  @enforce_keys [:capacity, :buffer]
  defstruct [:capacity, :buffer]

  @typedoc """
  The pipe struct.

  * `:capacity` – maximum number of bytes the pipe can hold (positive integer).
  * `:buffer` – the current contents of the pipe as a binary.
  """
  @type t :: %__MODULE__{
          capacity: pos_integer(),
          buffer: binary()
        }

  @doc """
  Creates a new pipe with the given positive integer `capacity`.

  The returned pipe has an empty buffer.

  ## Examples

      iex> pipe = PoisonOS.Pipe.new(10)
      %PoisonOS.Pipe{capacity: 10, buffer: <<>>}
  """
  @spec new(pos_integer()) :: t()
  def new(capacity) when is_integer(capacity) and capacity > 0 do
    %__MODULE__{capacity: capacity, buffer: <<>>}
  end

  @doc """
  Appends `data` to the pipe.

  If the binary fits within the remaining capacity the pipe is updated and
  `{:ok, pipe}` is returned. If the data would exceed the capacity the pipe
  remains unchanged and `{:error, :full}` is returned.

  ## Examples

      iex> {:ok, pipe} = PoisonOS.Pipe.new(5) |> PoisonOS.Pipe.write("abc")
      {:ok, %PoisonOS.Pipe{capacity: 5, buffer: "abc"}}
  """
  @spec write(t(), binary()) :: {:ok, t()} | {:error, :full}
  def write(%__MODULE__{capacity: capacity, buffer: buffer} = pipe, data)
      when is_binary(data) do
    if byte_size(data) <= capacity - byte_size(buffer) do
      {:ok, %{pipe | buffer: buffer <> data}}
    else
      {:error, :full}
    end
  end

  @doc """
  Reads up to `n` bytes from the front of the pipe.

  Returns a tuple `{data, pipe}` where `data` is the binary that was removed
  (possibly empty) and `pipe` is the updated pipe with the remaining buffer.

  ## Examples

      iex> pipe = PoisonOS.Pipe.new(5) |> PoisonOS.Pipe.write("hello") |> elem(1)
      {:ok, %PoisonOS.Pipe{capacity: 5, buffer: "hello"}}
      iex> {data, pipe} = PoisonOS.Pipe.read(pipe, 2)
      {"he", %PoisonOS.Pipe{capacity: 5, buffer: "llo"}}
  """
  @spec read(t(), non_neg_integer()) :: {binary(), t()}
  def read(%__MODULE__{buffer: buffer} = pipe, n)
      when is_integer(n) and n >= 0 do
    take = min(n, byte_size(buffer))
    <<data::binary-size(take), rest::binary>> = buffer
    {data, %{pipe | buffer: rest}}
  end

  @doc """
  Returns the number of bytes currently stored in the pipe.

  ## Examples

      iex> pipe = PoisonOS.Pipe.new(3) |> PoisonOS.Pipe.write("ab") |> elem(1)
      {:ok, %PoisonOS.Pipe{capacity: 3, buffer: "ab"}}
      iex> PoisonOS.Pipe.size(pipe)
      2
  """
  @spec size(t()) :: non_neg_integer()
  def size(%__MODULE__{buffer: buffer}), do: byte_size(buffer)
end
