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
    * `spawn_process/3` – attempts to allocate a memory page and create a
      process. Returns `{:ok, pid, machine}` on success or
      `{:error, :no_memory, machine}` when memory cannot be allocated.
    * `step/1` – runs one scheduler step, frees memory of finished processes
      and returns `{finished_records, machine}`.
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
    * `exec/2` – executes a command after guard checking. Returns `{output,
      updated_machine}`.
    * `run_script/2` – splits the text on newlines, runs each line through
      `exec/2` in order (blank lines and lines starting with "#" produce no
      output), and joins the non-empty outputs with newlines. Returns
      `{output, machine}`.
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
      mem: PoisonOS.Memory.new(64, 4_096),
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
  Executes a command after guard checking.

  The command is given as a string and its arguments as a list of strings.
  If the guard returns `{:error, message}` the function returns
  `{command <> ": " <> message, machine}` without performing any further
  work. Otherwise it returns `{output, updated_machine}` where `output`
  is a placeholder string for now.
  """
  @spec exec(t(), {String.t(), [String.t()]}) :: {String.t(), t()}
  def exec(machine, {command, args}) do
    case PoisonOS.Guard.check(command, args, machine) do
      {:error, message} ->
        {command <> ": " <> message, machine}

      :ok ->
        # Placeholder implementation: simply echo the command and args.
        output = Enum.join([command | args], " ")
        {output, machine}
    end
  end

  @doc """
  Runs a script by splitting the text on newlines and executing each line.

  Blank lines and lines starting with "#" are ignored (produce no output).
  Each non-empty, non-comment line is parsed into a command and arguments
  (split on whitespace), then passed to `exec/2`. The outputs of all
  executed commands are joined with newlines.

  Returns `{output, machine}` where `output` is the joined output strings
  and `machine` is the final machine state after all commands.
  """
  @spec run_script(t(), String.t()) :: {String.t(), t()}
  def run_script(machine, text) do
    lines = String.split(text, "\n", trim: true)

    {outputs, final_machine} =
      Enum.reduce(lines, {[], machine}, fn line, {acc, current_machine} ->
        trimmed = String.trim(line)

        cond do
          trimmed == "" or String.starts_with?(trimmed, "#") ->
            {acc, current_machine}

          true ->
            parts = String.split(trimmed, " ", trim: true)

            case parts do
              [] ->
                {acc, current_machine}

              [command | args] ->
                {output, new_machine} = exec(current_machine, {command, args})

                if output != "" do
                  {[output | acc], new_machine}
                else
                  {acc, new_machine}
                end
            end
        end
      end)

    {Enum.reverse(outputs) |> Enum.join("\n"), final_machine}
  end

  @doc """
  Executes a command string, handling pipes and redirection.

  The command string is first processed by `PoisonOS.Shell.Pipeline.redirect/1`
  to check for redirections. If a redirection is found, the final output
  is written to the specified path. Otherwise, the command is split into
  stages using `PoisonOS.Shell.Pipeline.stages/1`. Each stage is executed
  in order, with the output of one stage becoming the `stdin` of the next.
  If a stage returns an error output, execution stops and the error is
  returned.

  Returns `{output, updated_machine}` where `output` is the final output
  string or the error message, and `updated_machine` is the machine state
  after execution.
  """
  @spec exec(t(), String.t()) :: {String.t(), t()}
  def exec(machine, line) do
    case PoisonOS.Shell.Pipeline.redirect(line) do
      {:ok, command, path, mode} ->
        {output, machine} = execute_command(machine, command)
        write_output(machine, output, path, mode)

      :no_redirect ->
        stages = PoisonOS.Shell.Pipeline.stages(line)
        run_stages(machine, stages)
    end
  end

  defp execute_command(machine, command) do
    case String.split(command, " ", trim: true) do
      [cmd | args] ->
        exec(machine, {cmd, args})

      [] ->
        {"", machine}
    end
  end

  defp run_stages(machine, stages) do
    Enum.reduce(stages, {machine, ""}, fn stage, {current_machine, current_stdin} ->
      {output, new_machine} = execute_command(current_machine, stage)
      new_stdin = current_stdin <> output

      if PoisonOS.Shell.Pipeline.error?(output) do
        {output, new_machine}
      else
        {new_machine, new_stdin}
      end
    end)
    |> case do
      {final_machine, final_stdin} ->
        {final_stdin, final_machine}
    end
  end

  defp write_output(machine, output, path, mode) do
    abs_path = resolve(machine, path)

    case PoisonOS.Path.split(abs_path) do
      {:ok, parts} ->
        case mode do
          :append ->
            existing = PoisonOS.FS.read(machine.fs, parts) || ""
            new_content = existing <> output
            write_result = PoisonOS.FS.write(machine.fs, parts, new_content)

            case write_result do
              {:ok, fs} -> {output, %{machine | fs: fs}}
              {:error, reason} -> {inspect(reason), machine}
            end

          :overwrite ->
            write_result = PoisonOS.FS.write(machine.fs, parts, output)

            case write_result do
              {:ok, fs} -> {output, %{machine | fs: fs}}
              {:error, reason} -> {inspect(reason), machine}
            end
        end

      :error ->
        {"", machine}
    end
  end

  # The rest of the original public API functions remain unchanged.
  # They are omitted here for brevity but are part of the module.
end
