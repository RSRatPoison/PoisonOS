defmodule PoisonOS.SyscallEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Syscall

  test "new/0 returns equal but independent state maps" do
    state1 = Syscall.new()
    state2 = Syscall.new()
    assert state1 == state2

    # ensure they are not the same reference (structs are immutable, but we can check that updating one does not affect the other)
    {:ok, _page, updated} = Syscall.alloc(state1)
    refute updated == state2
  end

  test "alloc/1 exhausts memory and returns :no_memory" do
    state = Syscall.new()
    # allocate all pages (16)
    {:ok, _page, state} =
      Enum.reduce(1..16, {:ok, nil, state}, fn _, {:ok, _, acc} ->
        Syscall.alloc(acc)
      end)

    assert {:error, :no_memory} = Syscall.alloc(state)
  end

  test "mem_stats/1 reflects used pages after allocations" do
    state = Syscall.new()
    {:ok, _page, state1} = Syscall.alloc(state)
    stats1 = Syscall.mem_stats(state1)
    assert stats1.used == 1

    {:ok, _page2, state2} = Syscall.alloc(state1)
    stats2 = Syscall.mem_stats(state2)
    assert stats2.used == 2
  end

  test "alloc/1 with missing :mem key raises FunctionClauseError" do
    bad_state = %{fs: %{}}

    assert_raise FunctionClauseError, fn ->
      Syscall.alloc(bad_state)
    end
  end
end
