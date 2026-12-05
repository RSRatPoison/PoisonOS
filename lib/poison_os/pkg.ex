defmodule PoisonOS.Pkg do
  @moduledoc """
  Simple in‑memory package manager.

  The manager stores packages in an `Agent` process. The internal state is a
  map where the key is the package name (`String.t/0`) and the value is the
  version (`String.t/0`). The process can be started under a custom name using
  the `:name` option; when omitted the module name `PoisonOS.Pkg` is used.

  All public functions accept an `opts` keyword list so callers can specify the
  process name they want to operate on. This makes the manager easy to use in
  tests where multiple isolated registries may be required.

  ## Options

  The only supported option is `:name`. It determines under which name the
  underlying `Agent` process is registered. The value can be any term that is
  valid for the `:name` option of `Agent.start_link/2` – typically an atom or a
  tuple such as `{:global, term}`.

  ## Example

      # Start a dedicated registry for a test
      {:ok, _pid} = PoisonOS.Pkg.start_link(name: :test_pkg)

      # Install a package
      :ok = PoisonOS.Pkg.install("elixir", "1.15.0", name: :test_pkg)

      # List installed packages
      [{"elixir", "1.15.0"}] = PoisonOS.Pkg.list(name: :test_pkg)
  """

  use Agent

  @typedoc "The name of a package."
  @type pkg_name :: String.t()

  @typedoc "The version string of a package."
  @type version :: String.t()

  @typedoc """
  Options passed to the public functions.

  Currently only the `:name` option is recognised. It specifies the name under
  which the `Agent` process is registered. If omitted, the module name
  `PoisonOS.Pkg` is used.

  The type is a keyword list where `:name` may be any term accepted by
  `Agent.start_link/2` (e.g. an atom or `{:global, term}`).
  """
  @type opts :: Keyword.t([{:name, term()}])

  @typedoc """
  Reason for a failed `install/3` call.

  * `:already_installed` – the package is already present in the registry.
  * `:invalid_name` – either the package name or version is not a binary.
  * `:invalid_version` – reserved for future validation of the version string.
  """
  @type reason :: :already_installed | :invalid_name | :invalid_version

  @doc """
  Starts the package manager.

  ## Options

    * `:name` – the name to register the process under (an atom or
      `{:global, term}`). Defaults to `PoisonOS.Pkg`.

  Returns `{:ok, pid}` on success or `{:error, {:already_started, pid}}` if a
  process with the given name is already running.
  """
  @spec start_link(opts()) :: {:ok, pid()} | {:error, {:already_started, pid()}}
  def start_link(opts \\ []) do
    name = Keyword.get(opts, :name, __MODULE__)
    Agent.start_link(fn -> %{} end, name: name)
  end

  @doc """
  Installs a package with the given version.

  The function validates that both `pkg_name` and `version` are binaries.
  If the package is already present the call fails with
  `{:error, :already_installed}`. If either argument is not a binary the call
  fails with `{:error, :invalid_name}`. The `:invalid_version` reason is reserved
  for future validation.

  ## Parameters

    * `pkg_name` – the name of the package to install.
    * `version` – the version string of the package.
    * `opts` – keyword list; currently only `:name` is used to select the
      registry process.

  Returns `:ok` on success or `{:error, reason}` on failure.
  """
  @spec install(pkg_name(), version(), opts()) :: :ok | {:error, reason()}
  def install(pkg_name, version, opts \\ [])

  def install(pkg_name, version, opts) when is_binary(pkg_name) and is_binary(version) do
    name = Keyword.get(opts, :name, __MODULE__)

    Agent.get_and_update(name, fn pkgs ->
      if Map.has_key?(pkgs, pkg_name) do
        {{:error, :already_installed}, pkgs}
      else
        {:ok, Map.put(pkgs, pkg_name, version)}
      end
    end)
    |> case do
      :ok -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  def install(_pkg_name, _version, _opts), do: {:error, :invalid_name}

  @doc """
  Returns a list of all installed packages.

  The result is a list of `{pkg_name, version}` tuples. The order follows the
  internal map order, which is undefined; callers should not rely on any
  particular ordering.

  ## Options

    * `opts` – keyword list; currently only `:name` is used to select the
      registry process.

  Returns a list of `{pkg_name, version}` tuples.
  """
  @spec list(opts()) :: [{pkg_name(), version()}]
  def list(opts \\ []) do
    name = Keyword.get(opts, :name, __MODULE__)
    Agent.get(name, fn pkgs -> Map.to_list(pkgs) end)
  end
end
