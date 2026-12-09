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
    * `:accounts` – user accounts, defaults to `nil`.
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
      accounts: nil,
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
      {:ok, new_mem} ->
        # `PoisonOS.Procs.spawn/3` returns `{pid, new_procs}` on success.
        case apply(PoisonOS.Procs, :spawn, [machine.procs, name, ticks]) do
          {pid, new_procs} when is_pid(pid) ->
            updated = %{machine | mem: new_mem, procs: new_procs}
            {:ok, pid, updated}

          _ ->
            {:error, :no_memory, machine}
        end

      {:error, _reason} ->
        {:error, :no_memory, machine}
    end
  end

  @doc """
  Executes a single scheduler step.

  Returns a tuple `{finished_records, updated_machine}` where
  `finished_records` is a list of process records that have completed,
  and `updated_machine` reflects freed memory and removed processes.
  """
  @spec step(t()) :: {list(term()), t()}
  def step(machine) do
    {finished, new_sched, new_procs, new_mem} =
      cond do
        function_exported?(PoisonOS.Scheduler, :step, 3) ->
          PoisonOS.Scheduler.step(machine.sched, machine.procs, machine.mem)

        function_exported?(PoisonOS.Scheduler, :step, 2) ->
          {finished, new_sched, new_procs} = PoisonOS.Scheduler.step(machine.sched, machine.procs)
          {finished, new_sched, new_procs, machine.mem}

        true ->
          {[], machine.sched, machine.procs, machine.mem}
      end

    updated = %{machine | sched: new_sched, procs: new_procs, mem: new_mem}
    {finished, updated}
  end

  @doc """
  Kills a process identified by `pid`.

  Frees the memory page associated with the process and removes it from
  the process table. Returns `{:ok, updated_machine}` on success or
  `{:error, :no_such_process, machine}` if the process does not exist.
  """
  @spec kill_process(t(), pid()) :: {:ok, t()} | {:error, :no_such_process, t()}
  def kill_process(machine, pid) do
    case PoisonOS.Procs.kill(machine.procs, pid) do
      {:ok, new_procs, freed_mem} ->
        new_mem = PoisonOS.Memory.free(machine.mem, freed_mem)
        {:ok, %{machine | procs: new_procs, mem: new_mem}}

      :error ->
        {:error, :no_such_process, machine}
    end
  end
end
