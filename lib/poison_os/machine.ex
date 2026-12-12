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

  @typedoc """
  The complete system state.

  All fields are pure data structures; no process is started by this
  struct. It is passed around and returned by the public functions.
  """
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

  ## Parameters

    * `machine` – the current machine state.
    * `pid` – the identifier that will be assigned to the new process.
    * `ticks` – the number of scheduler ticks allocated to the process.

  ## Return

    * `{:ok, pid, machine}` on success.
    * `{:error, :no_memory, machine}` when memory allocation fails.
  """
  @spec spawn_process(t(), term(), non_neg_integer()) ::
          {:ok, term(), t()} | {:error, :no_memory, t()}
  def spawn_process(machine, pid, ticks) do
    case PoisonOS.Memory.alloc(machine.mem, pid, ticks) do
      {:ok, mem, page} ->
        proc = PoisonOS.Process.new(pid, page)
        %{machine | mem: mem, procs: PoisonOS.Procs.add(machine.procs, proc)}

      :error ->
        {:error, :no_memory, machine}
    end
  end

  @doc """
  Executes a single scheduler step.

  The scheduler selects a runnable process, advances its execution and
  returns a tuple containing the list of finished process records and the
  updated machine state.

  ## Return

    * `{finished_records, machine}` – `finished_records` is a list of
      `PoisonOS.Process.record/0` structs for processes that have completed
      during this step.
  """
  @spec step(t()) :: {list(term()), t()}
  def step(machine) do
    {finished, sched, procs, mem} =
      PoisonOS.Scheduler.step(machine.sched, machine.procs, machine.mem)

    %{
      machine
      | sched: sched,
        procs: procs,
        mem: mem
    }
    |> then(fn updated -> {finished, updated} end)
  end

  @doc """
  Kills the process identified by `pid`.

  Frees the memory page associated with the process and removes it from the
  process table.

  ## Return

    * `{:ok, machine}` when the process existed and was removed.
    * `{:error, :no_such_process, machine}` when the pid is not present.
  """
  @spec kill_process(t(), term()) ::
          {:ok, t()} | {:error, :no_such_process, t()}
  def kill_process(machine, pid) do
    case PoisonOS.Procs.lookup(machine.procs, pid) do
      nil ->
        {:error, :no_such_process, machine}

      proc ->
        mem = PoisonOS.Memory.free(machine.mem, pid)
        procs = PoisonOS.Procs.remove(machine.procs, pid)

        {:ok, %{machine | mem: mem, procs: procs}}
    end
  end

  @doc """
  Adds a new user to the system.

  Only the `root` user may add accounts. The function creates a home
  directory for the new user and grants the appropriate permissions.

  ## Parameters

    * `machine` – the current machine state.
    * `name` – the new user's name.
    * `password` – the new user's password.

  ## Return

    * `{:ok, machine}` on success.
    * `{:error, :permission_denied}` if the current user is not `root`.
    * `{:error, reason}` where `reason` comes from `PoisonOS.Accounts.add/3`.
  """
  @spec add_user(t(), String.t(), String.t()) ::
          {:ok, t()} | {:error, :permission_denied} | {:error, term()}
  def add_user(machine, name, password) do
    if machine.user != "root" do
      {:error, :permission_denied}
    else
      case PoisonOS.Accounts.add(machine.accounts, name, password) do
        {:ok, accounts} ->
          fs = PoisonOS.FS.mkdir(machine.fs, ["/", "home", name])

          perms =
            machine.perms
            |> PoisonOS.Permissions.grant(name, "/home/#{name}", [:read, :write, :exec])
            |> PoisonOS.Permissions.grant(name, "/tmp", [:read, :write, :exec])
            |> PoisonOS.Permissions.grant(name, "/", [:read, :exec])

          {:ok, %{machine | accounts: accounts, fs: fs, perms: perms}}

        {:error, reason} ->
          {:error, reason}
      end
    end
  end

  @doc """
  Switches the current user.

  Verifies the supplied password and, on success, updates the `user` and
  `cwd` fields of the machine. The working directory is set to the user's
  home directory (`"/home/NAME"`) unless the user is `root`, in which case it
  becomes `"/"`.

  ## Return

    * `{:ok, machine}` on successful authentication.
    * `{:error, :bad_login}` when the password does not match.
  """
  @spec switch_user(t(), String.t(), String.t()) ::
          {:ok, t()} | {:error, :bad_login}
  def switch_user(machine, name, password) do
    case PoisonOS.Accounts.check(machine.accounts, name, password) do
      :ok ->
        cwd = if name == "root", do: "/", else: "/home/#{name}"
        {:ok, %{machine | user: name, cwd: cwd}}

      :error ->
        {:error, :bad_login}
    end
  end
end
