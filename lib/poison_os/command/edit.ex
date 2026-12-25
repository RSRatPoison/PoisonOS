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

  @impl true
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

  def run(_args, machine), do: {:error, "invalid arguments", machine}
end
