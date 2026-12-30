defmodule PoisonOS.ProcessGroup do
  @moduledoc """
  An immutable collection of process identifiers (`pid`s).

  The struct stores its members in a list kept in *reverse* insertion order.
  This representation makes adding a new PID an `O(1)` operation because the
  PID is simply prepended to the internal list. The public `members/1`
  function returns the identifiers in the order they were added, i.e. the
  most recently added PID appears last.

  All functions return a new `%PoisonOS.ProcessGroup{}` value; the original
  group is never mutated.

  ## Example

      iex> group = PoisonOS.ProcessGroup.new()
      iex> group = PoisonOS.ProcessGroup.add(group, self())
      iex> PoisonOS.ProcessGroup.members(group)
      [self()]
  """

  @typedoc """
  The process‑group struct.

  * `members` – a list of PIDs stored in reverse insertion order.
    The public `members/1` function returns them in the order they were added.
  """
  @type t :: %__MODULE__{members: [member()]}

  @typedoc "A process identifier."
  @type member :: pid()

  @enforce_keys [:members]
  defstruct [:members]

  @doc """
  Creates an empty process group.

  ## Returns

  A `%PoisonOS.ProcessGroup{}` with no members.
  """
  @spec new() :: t()
  def new do
    %__MODULE__{members: []}
  end

  @doc """
  Adds a PID to the group.

  If the PID is already present, the original group is returned unchanged;
  otherwise a new group containing the PID is returned.

  ## Parameters

    * `group` – the process group to modify.
    * `pid` – the process identifier to add (must be a PID).

  ## Returns

  A new `%PoisonOS.ProcessGroup{}` with the PID added, or the original group
  if the PID was already a member.
  """
  @spec add(t(), member()) :: t()
  def add(%__MODULE__{members: members} = group, pid) when is_pid(pid) do
    if pid in members do
      group
    else
      %{group | members: [pid | members]}
    end
  end

  @doc """
  Removes a PID from the group.

  If the PID is not present, the original group is returned unchanged.

  ## Parameters

    * `group` – the process group to modify.
    * `pid` – the process identifier to remove (must be a PID).

  ## Returns

  A new `%PoisonOS.ProcessGroup{}` without the given PID.
  """
  @spec remove(t(), member()) :: t()
  def remove(%__MODULE__{members: members} = group, pid) when is_pid(pid) do
    %{group | members: List.delete(members, pid)}
  end

  @doc """
  Retrieves the members of the group.

  The list is returned in the order that PIDs were added, i.e. the most
  recently added PID appears last.

  ## Parameters

    * `group` – the process group.

  ## Returns

  A list of PIDs belonging to the group.
  """
  @spec members(t()) :: [member()]
  def members(%__MODULE__{members: members}) do
    Enum.reverse(members)
  end
end
