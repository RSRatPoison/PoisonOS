defmodule PoisonOS.Pipe do
  @moduledoc """
  A bounded FIFO (first‑in, first‑out) byte buffer used for inter‑process
  communication.

  The pipe stores its contents as a single binary in memory.  It is
  intentionally simple – the whole buffer is kept in a binary, which is
  sufficient for the short‑lived, small‑capacity pipes used throughout
  PoisonOS.

  ## Design

  * **Capacity** – a positive integer that limits the total number of bytes
    the pipe can hold.
  * **Buffer** – the current contents of the pipe, stored as a binary.
  * **FIFO semantics** – data is written to the end of the buffer and read
    from the front.

  The implementation does not perform any blocking; attempts to write
  data that would exceed the capacity simply return an error.

  ## Public API

  * `new/1` – creates a pipe with the given capacity.
  * `write/2` – appends a binary to the pipe.
  * `read/2` – removes up to `n` bytes from the front of the pipe.
  * `size/1` – returns the number of bytes currently stored.
  """

  @enforce_keys [:capacity, :buffer]
  defstruct [:capacity, :buffer]

  @typedoc """
  The pipe struct.

  * `:capacity` – maximum number of bytes the pipe can hold (a positive
    integer).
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
      %PoisonOS.Pipe{capacity: 5, buffer: "hello"}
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
      %PoisonOS.Pipe{capacity: 3, buffer: "ab"}
      iex> PoisonOS.Pipe.size(pipe)
      2
  """
  @spec size(t()) :: non_neg_integer()
  def size(%__MODULE__{buffer: buffer}), do: byte_size(buffer)
end
