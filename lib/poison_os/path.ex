defmodule PoisonOS.Path do
  @moduledoc """
  Utilities for handling POSIX‑style file system paths inside the PoisonOS
  environment.

  All functions operate on plain binary strings and never touch the file
  system. Paths are treated as absolute when they start with a forward slash
  (`/`). The module does **not** perform any I/O; it only manipulates the
  textual representation of a path.

  The public API consists of four pure functions:

    * `split/1` – break a path into its non‑empty components.
    * `join/1` – build an absolute path from a list of components.
    * `normalize/1` – resolve `.` and `..` segments, never escaping the root.
    * `absolute/2` – resolve a possibly relative path against a current working
      directory and normalise the result.

  All functions return a new binary and never raise.
  """

  @typedoc "A file system path represented as a binary."
  @type path :: String.t()

  @typedoc "A single segment of a path, without any slashes."
  @type segment :: String.t()

  @typedoc "A list of path segments."
  @type segments :: [segment]

  @doc """
  Splits an absolute or relative path into its non‑empty segments.

  Consecutive slashes are ignored and empty components are removed.

  ## Examples

      iex> PoisonOS.Path.split("/usr//local/")
      ["usr", "local"]

      iex> PoisonOS.Path.split("a/b/c")
      ["a", "b", "c"]
  """
  @spec split(path) :: segments
  def split(path) when is_binary(path) do
    path
    |> String.split("/", trim: true)
    |> Enum.reject(&(&1 == ""))
  end

  @doc """
  Joins a list of segments into an absolute path.

  An empty list results in the root path (`"/"`).

  ## Examples

      iex> PoisonOS.Path.join(["usr", "local"])
      "/usr/local"

      iex> PoisonOS.Path.join([])
      "/"
  """
  @spec join(segments) :: path
  def join([]), do: "/"

  def join(segments) when is_list(segments) do
    "/" <> Enum.join(segments, "/")
  end

  @doc """
  Normalises a path, resolving `.` and `..` components.

  The result is always an absolute path and never climbs above the root
  directory.

  ## Examples

      iex> PoisonOS.Path.normalize("/a/./b/../c")
      "/a/c"

      iex> PoisonOS.Path.normalize("/../a")
      "/a"
  """
  @spec normalize(path) :: path
  def normalize(path) when is_binary(path) do
    path
    |> split()
    |> Enum.reduce([], fn
      ".", acc -> acc
      "..", [] -> []
      "..", [_ | rest] -> rest
      segment, acc -> [segment | acc]
    end)
    |> Enum.reverse()
    |> join()
  end

  @doc """
  Returns an absolute, normalised path.

  If `path` is already absolute it is simply normalised.
  Otherwise it is interpreted relative to `cwd`.

  ## Examples

      iex> PoisonOS.Path.absolute("/home/user", "docs/file")
      "/home/user/docs/file"

      iex> PoisonOS.Path.absolute("/home/user", "/etc")
      "/etc"
  """
  @spec absolute(path, path) :: path
  def absolute(cwd, path) when is_binary(cwd) and is_binary(path) do
    if String.starts_with?(path, "/") do
      normalize(path)
    else
      normalize(cwd <> "/" <> path)
    end
  end
end
