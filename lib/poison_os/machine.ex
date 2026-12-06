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

  Public API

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
      returns `{:ok, machine}` or `{:error, :no_such_process}`.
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
          fs: any(),
          mem: any(),
          sched: any(),
          env: any(),
          cwd: String.t(),
          user: String.t(),
          perms: any(),
          console: any(),
          stdin: String.t(),
          accounts: any(),
          procs: any()
        }

  @spec new() :: t()
  def new do
    fs = PoisonOS.FS.new()
    fs = PoisonOS.FS.mkdir(fs, ["/", "bin"])
    fs = PoisonOS.FS.mkdir(fs, ["/", "etc"])
    fs = PoisonOS.FS.mkdir(fs, ["/", "home"])
    fs = PoisonOS.FS.mkdir(fs, ["/", "tmp"])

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

  @spec resolve(t(), String.t()) :: String.t()
  def resolve(machine, path) do
    PoisonOS.Path.absolute(machine.cwd, path)
  end

  @spec prompt(t()) :: String.t()
  def prompt(machine) do
    PoisonOS.Prompt.build_plain(machine.user, machine.cwd)
  end

  @spec spawn_process(t(), String.t(), non_neg_integer()) ::
          {:ok, pid(), t()} | {:error, :no_memory, t()}
  def spawn_process(machine, name, ticks) do
    case PoisonOS.Memory.alloc(machine.mem, ticks) do
      {page, new_mem} ->
        case PoisonOS.Procs.spawn(machine.procs, name, ticks, new_mem) do
          {:ok, pid, new_procs} ->
            updated_machine =
              %{machine | mem: new_mem, procs: new_procs}

            {:ok, pid, updated_machine}

          {:error, _reason, _procs} ->
            {:error, :no_memory, machine}
        end

      {:error, _mem} ->
        {:error, :no_memory, machine}
    end
  end

  @spec step(t()) :: {list(), t()}
  def step(machine) do
    case PoisonOS.Procs.step(machine.procs) do
      {finished_records, new_procs} ->
        {final_mem, final_procs} =
          Enum.reduce(finished_records, {machine.mem, new_procs}, fn record,
                                                                     {mem_acc, procs_acc} ->
            mem_after_free = PoisonOS.Memory.free(mem_acc, record.page)
            procs_after_remove = Map.delete(procs_acc, record.pid)
            {mem_after_free, procs_after_remove}
          end)

        final_machine = %{machine | mem: final_mem, procs: final_procs}
        {finished_records, final_machine}

      {:error, _reason, _procs} ->
        {[], machine}
    end
  end

  @spec kill_process(t(), pid()) :: {:ok, t()} | {:error, :no_such_process}
  def kill_process(machine, pid) do
    if Map.has_key?(machine.procs, pid) do
      %{mem: _proc_mem, page: page} = machine.procs[pid]
      new_mem = PoisonOS.Memory.free(machine.mem, page)
      new_procs = Map.delete(machine.procs, pid)
      updated_machine = %{machine | mem: new_mem, procs: new_procs}
      {:ok, updated_machine}
    else
      {:error, :no_such_process}
    end
  end
end
