defmodule PoisonOS.Theme do
  @moduledoc """
  Utilities for working with the colour palette used by PoisonOS.

  The palette is a static map where each key is an atom identifying a colour
  and each value is a hexadecimal colour string (e.g. `\"#FF00AA\"`).  All
  functions are pure; they operate on this static data and never start a
  process.

  ## Public API

    * `colors/0` – returns the full palette map.
    * `color/1` – looks up a colour name and returns `{:ok, hex}` or `:error`.
    * `rgb/1` – converts a colour name to an `{r, g, b}` tuple, returning
      `{:ok, {r, g, b}}` or `:error`.

  The module also contains a private helper `hex_to_rgb/1` that parses a
  hexadecimal colour string into an RGB tuple.
  """

  import Bitwise

  @typedoc "An atom identifying a colour in the palette."
  @type colour_name :: atom()

  @typedoc "A hexadecimal colour string, e.g. `\"#FF00AA\"`."
  @type hex :: String.t()

  @typedoc """
  A tuple representing an RGB colour.

  Each component is an integer in the range `0..255`.
  """
  @type rgb :: {non_neg_integer(), non_neg_integer(), non_neg_integer()}

  @spec colors() :: %{required(colour_name()) => hex()}
  @doc """
  Returns the complete colour palette.

  The map keys are colour names (atoms) and the values are hexadecimal colour
  strings.  The palette is static and does not change at runtime.
  """
  def colors do
    %{
      primary: "#00D000",
      highlight: "#28F030",
      shade: "#008000",
      accent: "#00A800",
      background: "#000000",
      text: "#E6E6E6",
      error: "#FF3B30",
      warning: "#FFC107"
    }
  end

  @spec color(colour_name()) :: {:ok, hex()} | :error
  @doc """
  Looks up a colour by its name.

  Returns `{:ok, hex}` when the colour exists in the palette, otherwise `:error`.
  """
  def color(name) when is_atom(name) do
    case Map.fetch(colors(), name) do
      {:ok, hex} -> {:ok, hex}
      :error -> :error
    end
  end

  @spec rgb(colour_name()) :: {:ok, rgb()} | :error
  @doc """
  Retrieves the RGB tuple for a colour name.

  The function first looks up the hexadecimal representation with `color/1`
  and then converts it to an `{r, g, b}` tuple. Returns `{:ok, {r, g, b}}` on
  success or `:error` if the name is unknown or the hex value is invalid.
  """
  def rgb(name) when is_atom(name) do
    with {:ok, hex} <- color(name),
         {:ok, {r, g, b}} <- hex_to_rgb(hex) do
      {:ok, {r, g, b}}
    else
      _ -> :error
    end
  end

  @spec hex_to_rgb(hex()) :: {:ok, rgb()} | :error
  @doc false
  defp hex_to_rgb("#" <> rest) when byte_size(rest) == 6 do
    case Integer.parse(rest, 16) do
      {int, ""} ->
        r = int >>> 16 &&& 0xFF
        g = int >>> 8 &&& 0xFF
        b = int &&& 0xFF
        {:ok, {r, g, b}}

      _ ->
        :error
    end
  end

  defp hex_to_rgb(_), do: :error
end
