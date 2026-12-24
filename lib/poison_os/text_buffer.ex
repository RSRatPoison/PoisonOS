defmodule PoisonOS.TextBuffer do
  @moduledoc """
  An in‑memory text buffer used by the shell and editor components.

  The buffer stores a document as a list of lines (`String.t/0`). All
  operations are pure – they return a new buffer structure without
  mutating the original value.

  ## Public API

  * `new/1` – creates a buffer from a raw string, splitting on newline
    characters. An empty string results in a buffer containing a single
    empty line.

  * `insert/4` – inserts a single‑line string at a zero‑based line and
    column. Returns `{:ok, buffer}` on success or `{:error, :out_of_range}`
    when the line or column is outside the current buffer.

  * `delete_line/2` – removes the line at the given zero‑based index.
    Returns `{:ok, buffer}` or `{:error, :out_of_range}`.

  * `lines/1` – returns the list of lines stored in the buffer.

  * `text/1` – returns the full document as a single string with newline
    separators.
  """

  @typedoc "The text buffer structure."
  @type t :: %{lines: [String.t()]}

  @doc """
  Creates a new buffer from `text`.

  The text is split on newline characters. An empty string produces a
  buffer with a single empty line.

  ## Examples

      iex> PoisonOS.TextBuffer.new("")
      %{lines: [""]}

      iex> PoisonOS.TextBuffer.new("a\\nb")
      %{lines: ["a", "b"]}

  Returns a `PoisonOS.TextBuffer.t/0`.
  """
  @spec new(String.t()) :: t()
  def new(text) when is_binary(text) do
    lines =
      if text == "" do
        [""]
      else
        String.split(text, "\n")
      end

    %{lines: lines}
  end

  @doc """
  Inserts `text` at zero‑based `line` and `col`.

  `text` must be a single‑line string (it must not contain newline
  characters). The insertion happens at the given column within the
  specified line.

  Returns `{:ok, buffer}` on success or `{:error, :out_of_range}` if the
  line or column is outside the buffer.

  ## Parameters

    * `buf` – the buffer to modify.
    * `line` – zero‑based line index.
    * `col` – zero‑based column index within the line.
    * `text` – the string to insert.
  """
  @spec insert(t(), non_neg_integer(), non_neg_integer(), String.t()) ::
          {:ok, t()} | {:error, :out_of_range}
  def insert(buf, line, col, text) when is_binary(text) do
    lines = buf.lines

    cond do
      line < 0 or line >= length(lines) ->
        {:error, :out_of_range}

      col < 0 or col > String.length(Enum.at(lines, line)) ->
        {:error, :out_of_range}

      true ->
        current = Enum.at(lines, line)
        {before, rest} = split_at(current, col)
        new_line = before <> text <> rest
        new_lines = List.replace_at(lines, line, new_line)
        {:ok, %{buf | lines: new_lines}}
    end
  end

  @doc """
  Deletes the line at zero‑based index `line`.

  Returns `{:ok, buffer}` on success or `{:error, :out_of_range}` if the
  line index is outside the buffer.
  """
  @spec delete_line(t(), non_neg_integer()) :: {:ok, t()} | {:error, :out_of_range}
  def delete_line(buf, line) do
    lines = buf.lines

    if line < 0 or line >= length(lines) do
      {:error, :out_of_range}
    else
      new_lines = List.delete_at(lines, line)
      {:ok, %{buf | lines: new_lines}}
    end
  end

  @doc """
  Returns the list of lines in the buffer.
  """
  @spec lines(t()) :: [String.t()]
  def lines(buf), do: buf.lines

  @doc """
  Returns all lines joined by newline characters.
  """
  @spec text(t()) :: String.t()
  def text(buf), do: Enum.join(buf.lines, "\n")

  @doc false
  @spec split_at(String.t(), non_neg_integer()) :: {String.t(), String.t()}
  defp split_at(string, col) do
    {String.slice(string, 0, col), String.slice(string, col, String.length(string) - col)}
  end
end
