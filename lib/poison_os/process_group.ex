defmodule PoisonOS.ProcessGroup do
  @moduledoc """
  Management of immutable process groups.

  A *process group* is a simple immutable collection of process identifiers
  (`pid`s). The struct is deliberately lightweight – it only stores a list of
  members. All operations return a new `%PoisonOS.ProcessGroup{}` value; the
  original group is left untouched.

  The internal list stores members in reverse insertion order for efficient
  prepend operations. The public `members/1` function returns them in the order
  they were added.

  ## Example

      iex> group = PoisonOS.ProcessGroup.new()
      iex> group = PoisonOS.ProcessGroup.add(group, self())
      iex> PoisonOS.ProcessGroup.members(group)
      [self()]
  """

  @typedoc """
  The process group struct.

  * `members` – a list of process identifiers stored in reverse insertion order.
    The public `members/1` function returns them in the order they were added.
  """
  @type t :: %__MODULE__{members: [pid()]}

  @enforce_keys [:members]
  defstruct [:members]

  @doc false
  # The struct is internal; use the public API to create and manipulate groups.

  @doc """
  Creates an empty process group.

  ## Returns

    * A `%PoisonOS.ProcessGroup{}` with no members.
  """
  @spec new() :: t()
  def new do
    %__MODULE__{members: []}
  end

  @doc """
  Adds a PID to the group.

  If the PID is already present the group is returned unchanged; otherwise a
  new group containing the PID is returned.

  ## Parameters

    * `group` – the process group to modify.
    * `pid` – the process identifier to add (must be a PID).

  ## Returns

    * A new `%PoisonOS.ProcessGroup{}` with the PID added, or the original group
      if the PID was already a member.
  """
  @spec add(t(), pid()) :: t()
  def add(%__MODULE__{members: members} = group, pid) when is_pid(pid) do
    if pid in members do
      group
    else
      %{group | members: [pid | members]}
    end
  end

  @doc """
  Removes a PID from the group.

  If the PID is not present the group is returned unchanged.

  ## Parameters

    * `group` – the process group to modify.
    * `pid` – the process identifier to remove (must be a PID).

  ## Returns

    * A new `%PoisonOS.ProcessGroup{}` without the given PID.
  """
  @spec remove(t(), pid()) :: t()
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

    * A list of PIDs belonging to the group.
  """
  @spec members(t()) :: [pid()]
  def members(%__MODULE__{members: members}) do
    Enum.reverse(members)
  end
end
