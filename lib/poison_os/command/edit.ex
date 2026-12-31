defmodule PoisonOS.Command.Edit do
  @moduledoc """
  Implements the `PoisonOS.Command` behaviour for editing text files.

  Supported forms:

    * `Edit path insert LINE TEXT...` – inserts `TEXT...` as a new line at
      zero‑based line number `LINE`.

    * `Edit path delete LINE` – deletes the line at zero‑based line number `LINE`.

  Returns `{:ok, machine}` on success or `{:error, message, machine}` on failure.
  """

  @behaviour PoisonOS.Command

  @type path :: String.t()
  @type line_number :: non_neg_integer()
  @type text :: String.t()
  @type machine :: any()
  @type error_message :: String.t()
  @type run_result :: {:ok, machine()} | {:error, error_message(), machine()}

  @doc """
  Executes the edit command.

  ## Arguments

    * `args` – a list of strings representing the command arguments.
      Expected forms are:

        * `[path, "insert", line_str | text_parts]`
        * `[path, "delete", line_str]`

    * `machine` – the current machine state passed through unchanged on success
      or returned with an error tuple.

  ## Returns

    * `{:ok, machine}` – when the file is successfully edited.
    * `{:error, message, machine}` – when an error occurs, with a human‑readable
      `message` describing the failure.

  The function validates the line number, reads the file, performs the
  insertion or deletion, and writes the updated content back to `path`.
  """
  @spec run([String.t()], machine()) :: run_result()
  def run([path, "insert", line_str | text_parts], machine) do
    with {line, ""} <- Integer.parse(line_str),
         {:ok, content} <- File.read(path) do
      lines = String.split(content, "\n", trim: false)

      if line < 0 or line > length(lines) do
        {:error, "line out of range", machine}
      else
        new_line = Enum.join(text_parts, " ")
        new_lines = List.insert_at(lines, line, new_line)
        new_content = Enum.join(new_lines, "\n")

        case File.write(path, new_content) do
          :ok -> {:ok, machine}
          {:error, reason} -> {:error, "write error: #{inspect(reason)}", machine}
        end
      end
    else
      :error -> {:error, "invalid line number", machine}
      {:error, reason} -> {:error, "read error: #{inspect(reason)}", machine}
    end
  end

  @spec run([String.t()], machine()) :: run_result()
  def run([path, "delete", line_str], machine) do
    with {line, ""} <- Integer.parse(line_str),
         {:ok, content} <- File.read(path) do
      lines = String.split(content, "\n", trim: false)

      if line < 0 or line >= length(lines) do
        {:error, "line out of range", machine}
      else
        new_lines = List.delete_at(lines, line)
        new_content = Enum.join(new_lines, "\n")

        case File.write(path, new_content) do
          :ok -> {:ok, machine}
          {:error, reason} -> {:error, "write error: #{inspect(reason)}", machine}
        end
      end
    else
      :error -> {:error, "invalid line number", machine}
      {:error, reason} -> {:error, "read error: #{inspect(reason)}", machine}
    end
  end

  @spec run([any()], machine()) :: run_result()
  def run(_args, machine), do: {:error, "invalid arguments", machine}
end
