defmodule PoisonOS.Machine do
  @moduledoc """
  Pure representation of the whole system state.

  The struct contains the following fields:

    * `:fs` – the file system, created with `PoisonOS.FS.new/0` and
      populated with the standard directories.
    * `:mem` – memory manager, created with `PoisonOS.Memory.new/2`.
    * `:sched` – scheduler, created with `PoisonOS.Scheduler.new/0`.
    * `:env` – environment variables, created with `PoisonOS.Env.new/0`.
    * `:cwd` – current working directory, defaults to `"/"`.
    * `:user` – current user name, defaults to `"root"`.
    * `:perms` – permissions manager, created with `PoisonOS.Permissions.new/0`.
    * `:console` – console interface, created with `PoisonOS.Console.new/0`.
    * `:stdin` – accumulated standard input, defaults to `""`.
    * `:accounts` – user accounts, defaults to a `PoisonOS.Accounts` value
      containing the user `"root"` with the password `"root"`.
    * `:procs` – process table, created with `PoisonOS.Procs.new/0`.

  ## Public API

    * `new/0` – returns a fresh machine with all defaults and initialised
      subsystems.
    * `resolve/2` – resolves a path relative to the machine's current
      working directory using `PoisonOS.Path.absolute/2`.
    * `prompt/1` – builds a plain prompt string using the current user
      and working directory via `PoisonOS.Prompt.build_plain/2`.
    * `spawn_process/3` – allocates a memory page, spawns a process and
      returns `{:ok, pid, machine}` or `{:error, :no_memory, machine}`.
    * `step/1` – runs one scheduler step, frees memory of finished
      processes and returns `{finished_records, machine}`.
    * `kill_process/2` – kills a process, frees its memory page and
      returns `{:ok, machine}` or `{:error, :no_such_process, machine}`.
    * `add_user/3` – as root only, adds the account, creates the
      directory `/home/NAME` in the filesystem, and grants that user
      `:read`, `:write` and `:exec` on `"/home/NAME"` and on `"/tmp"`,
      and `:read` and `:exec` on `"/"`, using `PoisonOS.Permissions.grant/4`.
      Returns `{:ok, machine}`, `{:error, :permission_denied}` when the
      current user is not root, or `{:error, reason}` from the accounts.
    * `switch_user/3` – checks the password with `PoisonOS.Accounts.check/3`,
      then sets `user` and sets `cwd` to `"/home/NAME"` (or `"/"` for root).
      Returns `{:ok, machine}` or `{:error, :bad_login}`.
  """

  defstruct fs: nil,
            mem: nil,
            sched: nil,
            env: nil,
            cwd: "/",
            user: "root",
            perms: nil,
            console: nil,
            stdin: "",
            accounts: nil,
            procs: nil

  @type t :: %__MODULE__{
          fs: PoisonOS.FS.t(),
          mem: PoisonOS.Memory.t(),
          sched: PoisonOS.Scheduler.t(),
          env: PoisonOS.Env.t(),
          cwd: String.t(),
          user: String.t(),
          perms: PoisonOS.Permissions.t(),
          console: PoisonOS.Console.t(),
          stdin: String.t(),
          accounts: PoisonOS.Accounts.t() | nil,
          procs: PoisonOS.Procs.t()
        }

  @doc """
  Creates a new `PoisonOS.Machine` with all subsystems initialised and
  default values for the working directory, user, and standard input.
  """
  @spec new() :: t()
  def new do
    fs =
      PoisonOS.FS.new()
      |> PoisonOS.FS.mkdir(["/", "bin"])
      |> PoisonOS.FS.mkdir(["/", "etc"])
      |> PoisonOS.FS.mkdir(["/", "home"])
      |> PoisonOS.FS.mkdir(["/", "tmp"])

    accounts =
      PoisonOS.Accounts.new()
      |> PoisonOS.Accounts.add("root", "root")
      |> elem(1)

    %__MODULE__{
      fs: fs,
      mem: PoisonOS.Memory.new(64, 4096),
      sched: PoisonOS.Scheduler.new(),
      env: PoisonOS.Env.new(),
      cwd: "/",
      user: "root",
      perms: PoisonOS.Permissions.new(),
      console: PoisonOS.Console.new(),
      stdin: "",
      accounts: accounts,
      procs: PoisonOS.Procs.new()
    }
  end

  @doc """
  Resolves `path` relative to the machine's current working directory.

  Returns an absolute path string.
  """
  @spec resolve(t(), String.t()) :: String.t()
  def resolve(machine, path) do
    PoisonOS.Path.absolute(machine.cwd, path)
  end

  @doc """
  Builds a plain prompt string using the current user and working directory.
  """
  @spec prompt(t()) :: String.t()
  def prompt(machine) do
    PoisonOS.Prompt.build_plain(machine.user, machine.cwd)
  end

  @doc """
  Attempts to spawn a new process.

  Allocates a memory page for the process with `ticks` as its time slice.
  On success returns `{:ok, pid, updated_machine}` where `pid` is the
  process identifier and `updated_machine` contains the new memory and
  process table. If there is not enough memory, returns
  `{:error, :no_memory, machine}`.
  """
  @spec spawn_process(t(), String.t(), non_neg_integer()) ::
          {:ok, pid(), t()} | {:error, :no_memory, t()}
  def spawn_process(machine, name, ticks) do
    case PoisonOS.Memory.alloc(machine.mem) do
      {:ok, page, new_mem} ->
        {:ok, pid, new_procs} =
          PoisonOS.Procs.spawn(machine.procs, name, page, ticks)

        {:ok, pid, %{machine | mem: new_mem, procs: new_procs}}

      {:error, _reason} ->
        {:error, :no_memory, machine}
    end
  end

  @doc """
  Runs one scheduler step.

  Returns `{finished_records, machine}` where `finished_records` is the
  list of process records that finished during this step and `machine`
  has its scheduler, memory and process table updated.
  """
  @spec step(t()) :: {list(), t()}
  def step(machine) do
    new_sched = PoisonOS.Scheduler.tick(machine.sched)
    finished = PoisonOS.Scheduler.finished(new_sched)

    new_mem =
      Enum.reduce(finished, machine.mem, fn record, mem ->
        PoisonOS.Memory.free(mem, record.page)
      end)

    new_procs = PoisonOS.Procs.remove_finished(machine.procs, finished)

    {finished, %{machine | sched: new_sched, mem: new_mem, procs: new_procs}}
  end

  @doc """
  Kills a process by its pid.

  Frees the process's memory page and removes it from the process table.
  Returns `{:ok, machine}` on success or
  `{:error, :no_such_process, machine}` if the pid is not found.
  """
  @spec kill_process(t(), pid()) :: {:ok, t()} | {:error, :no_such_process, t()}
  def kill_process(machine, pid) do
    case PoisonOS.Procs.kill(machine.procs, pid) do
      {:ok, record, new_procs} ->
        new_mem = PoisonOS.Memory.free(machine.mem, record.page)
        {:ok, %{machine | mem: new_mem, procs: new_procs}}

      {:error, :no_such_process} ->
        {:error, :no_such_process, machine}
    end
  end

  @doc """
  Adds a new user account as root.

  Creates the `/home/NAME` directory in the filesystem and grants the
  user `:read`, `:write` and `:exec` on `"/home/NAME"` and `"/tmp"`,
  and `:read` and `:exec` on `"/"`.

  Returns `{:ok, machine}`, `{:error, :permission_denied}` when the
  current user is not root, or `{:error, reason}` from the accounts.
  """
  @spec add_user(t(), String.t(), String.t()) ::
          {:ok, t()} | {:error, :permission_denied} | {:error, term()}
  def add_user(machine, name, password) do
    if machine.user != "root" do
      {:error, :permission_denied}
    else
      case PoisonOS.Accounts.add(machine.accounts, name, password) do
        {:ok, new_accounts} ->
          home = "/home/" <> name

          new_fs = PoisonOS.FS.mkdir(machine.fs, ["/", "home", name])

          new_perms =
            machine.perms
            |> PoisonOS.Permissions.grant(name, home, [:read, :write, :exec])
            |> PoisonOS.Permissions.grant(name, "/tmp", [:read, :write, :exec])
            |> PoisonOS.Permissions.grant(name, "/", [:read, :exec])

          {:ok, %{machine | accounts: new_accounts, fs: new_fs, perms: new_perms}}

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  @doc """
  Switches the current user after verifying the password.

  Sets `user` to `name` and `cwd` to `"/home/NAME"` (or `"/"` for root).
  Returns `{:ok, machine}` on success or `{:error, :bad_login}` if the
  password is incorrect or the user does not exist.
  """
  @spec switch_user(t(), String.t(), String.t()) :: {:ok, t()} | {:error, :bad_login}
  def switch_user(machine, name, password) do
    case PoisonOS.Accounts.check(machine.accounts, name, password) do
      :ok ->
        cwd = if name == "root", do: "/", else: "/home/" <> name
        {:ok, %{machine | user: name, cwd: cwd}}

      :error ->
        {:error, :bad_login}
    end
  end
end
