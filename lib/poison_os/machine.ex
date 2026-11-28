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
    * `:procs` – process table, defaults to `nil`.

  Public API

    * `new/0` – returns a fresh machine with all defaults and initialised
      subsystems.
    * `resolve/2` – resolves a path relative to the machine's current
      working directory using `PoisonOS.Path.absolute/2`.
    * `prompt/1` – builds a plain prompt string using the current user
      and working directory via `PoisonOS.Prompt.build_plain/2`.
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
    # create standard directories
    fs = PoisonOS.FS.mkdir(fs, ["/", "bin"])
    fs = PoisonOS.FS.mkdir(fs, ["/", "etc"])
    fs = PoisonOS.FS.mkdir(fs, ["/", "home"])
    fs = PoisonOS.FS.mkdir(fs, ["/", "tmp"])

    %__MODULE__{
      fs: fs,
      mem: PoisonOS.Memory.new(64, 4096),
      sched: PoisonOS.Scheduler.new(),
      env: PoisonOS.Env.new(),
      perms: PoisonOS.Permissions.new(),
      console: PoisonOS.Console.new()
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
end
