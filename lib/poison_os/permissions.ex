defmodule PoisonOS.Permissions do
  @moduledoc """
  Simple, pure permission handling for PoisonOS.

  A permission set is represented by an immutable `%PoisonOS.Permissions{}` struct
  that stores a list of *grants*.  Each grant is a three‑tuple:

      {user, path_prefix, action}

  * `user` – any term that identifies a user (e.g. a username string or an atom).
  * `path_prefix` – a string representing the beginning of a filesystem path.
    The prefix is stored without a trailing slash (except for the root `/`).
  * `action` – one of `:read`, `:write` or `:exec`.

  All functions are pure; they return a new struct and never mutate the original
  one.

  ## Public API

  * `new/0` – returns an empty permission set.
  * `grant/4` – returns a new permission set with the specified grant added.
  * `revoke/4` – returns a new permission set with the matching grant removed.
  * `allowed?/4` – returns `true` if there exists a grant for `user` and `action`
    whose `path_prefix` covers `path` on a whole‑segment boundary.

  A prefix `"/home/ann"` matches `"/home/ann"` and `"/home/ann/notes"` but not
  `"/home/annie"`.

  The module contains only pure functions; no process is started.
  """

  @typedoc "Supported permission actions."
  @type action :: :read | :write | :exec

  @typedoc """
  Identifier for a user.

  The type is deliberately generic – any term can be used to identify a user,
  such as a string username, an atom, or a more complex struct.
  """
  @type user :: term()

  @typedoc """
  A grant tuple `{user, path_prefix, action}`.

  * `user` – any term used to identify a user.
  * `path_prefix` – a normalized path prefix (no trailing slash unless it is `/`).
  * `action` – the permitted action.
  """
  @type grant :: {user(), String.t(), action()}

  @typedoc "The permission set struct."
  @type t :: %__MODULE__{grants: [grant()]}

  defstruct grants: []

  @doc """
  Returns a new, empty permission set.

  ## Examples

      iex> PoisonOS.Permissions.new()
      %PoisonOS.Permissions{grants: []}
  """
  @spec new() :: t()
  def new do
    %__MODULE__{}
  end

  @doc """
  Adds a grant to the permission set.

  The returned permission set contains the new grant in addition to any
  existing ones.

  ## Parameters

    * `perms` – the current permission set.
    * `user` – the identifier of the user to grant permission to.
    * `path_prefix` – the path prefix the grant applies to.
    * `action` – the action being granted (`:read`, `:write` or `:exec`).

  ## Returns

  A new permission set with the grant added.

  ## Example

      iex> perms = PoisonOS.Permissions.new()
      iex> perms = PoisonOS.Permissions.grant(perms, "alice", "/home/alice", :read)
      %PoisonOS.Permissions{grants: [{"alice", "/home/alice", :read}]}
  """
  @spec grant(t(), user(), String.t(), action()) :: t()
  def grant(%__MODULE__{grants: grants} = perms, user, path_prefix, action)
      when is_binary(path_prefix) and action in [:read, :write, :exec] do
    %__MODULE__{perms | grants: [{user, normalize_prefix(path_prefix), action} | grants]}
  end

  @doc """
  Removes a matching grant from the permission set.

  If no matching grant exists, the original permission set is returned unchanged.

  ## Parameters

    * `perms` – the current permission set.
    * `user` – the identifier of the user whose grant should be removed.
    * `path_prefix` – the path prefix of the grant to remove.
    * `action` – the action of the grant to remove.

  ## Returns

  A new permission set without the specified grant.

  ## Example

      iex> perms = PoisonOS.Permissions.grant(PoisonOS.Permissions.new(), "bob", "/tmp", :write)
      iex> perms = PoisonOS.Permissions.revoke(perms, "bob", "/tmp", :write)
      %PoisonOS.Permissions{grants: []}
  """
  @spec revoke(t(), user(), String.t(), action()) :: t()
  def revoke(%__MODULE__{grants: grants} = perms, user, path_prefix, action)
      when is_binary(path_prefix) and action in [:read, :write, :exec] do
    normalized = normalize_prefix(path_prefix)

    new_grants =
      Enum.reject(grants, fn {u, p, a} ->
        u == user and p == normalized and a == action
      end)

    %__MODULE__{perms | grants: new_grants}
  end

  @doc """
  Checks whether `user` is allowed to perform `action` on `path`.

  Returns `true` only if there exists a grant whose `path_prefix` is a whole‑segment
  prefix of `path`. A prefix matches when `path` is exactly the prefix or when it
  starts with the prefix followed by a `/`.

  ## Parameters

    * `perms` – the permission set to check.
    * `user` – the identifier of the user.
    * `path` – the absolute path being accessed.
    * `action` – the action to check (`:read`, `:write` or `:exec`).

  ## Returns

  `true` if the action is permitted, otherwise `false`.

  ## Example

      iex> perms = PoisonOS.Permissions.grant(PoisonOS.Permissions.new(), "carol", "/var", :exec)
      iex> PoisonOS.Permissions.allowed?(perms, "carol", "/var/log/syslog", :exec)
      true
  """
  @spec allowed?(t(), user(), String.t(), action()) :: boolean()
  def allowed?(%__MODULE__{grants: grants}, user, path, action)
      when is_binary(path) and action in [:read, :write, :exec] do
    Enum.any?(grants, fn {u, prefix, a} ->
      u == user and a == action and prefix_match?(prefix, path)
    end)
  end

  @doc false
  @spec normalize_prefix(String.t()) :: String.t()
  defp normalize_prefix("/") do
    "/"
  end

  defp normalize_prefix(prefix) do
    String.trim_trailing(prefix, "/")
  end

  @doc false
  @spec prefix_match?(String.t(), String.t()) :: boolean()
  defp prefix_match?(prefix, path) do
    cond do
      prefix == "/" ->
        true

      path == prefix ->
        true

      String.starts_with?(path, prefix <> "/") ->
        true

      true ->
        false
    end
  end
end
