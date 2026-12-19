defmodule PoisonOS.TimerEdgeTest do
  use ExUnit.Case, async: true

  alias PoisonOS.Timer

  test "schedule with time 0 fires immediately on tick" do
    timer = Timer.new() |> Timer.schedule(0, :now)
    {events, timer2} = Timer.tick(timer, 0)
    assert events == [:now]
    assert Timer.pending(timer2) == 0
  end

  test "tick with now greater than all scheduled times returns all events in order" do
    timer =
      Timer.new()
      |> Timer.schedule(2, :a)
      |> Timer.schedule(1, :b)
      |> Timer.schedule(3, :c)

    {events, timer2} = Timer.tick(timer, 10)
    assert events == [:b, :a, :c]
    assert Timer.pending(timer2) == 0
  end

  test "tick does not modify original timer (functional immutability)" do
    timer = Timer.new() |> Timer.schedule(5, :event)
    {events, _timer2} = Timer.tick(timer, 5)
    assert events == [:event]
    # original timer still has the event queued
    assert Timer.pending(timer) == 1
  end

  test "schedule multiple events with same timestamp preserves insertion order" do
    timer =
      Timer.new()
      |> Timer.schedule(7, :first)
      |> Timer.schedule(7, :second)
      |> Timer.schedule(7, :third)

    {events, timer2} = Timer.tick(timer, 7)
    assert events == [:first, :second, :third]
    assert Timer.pending(timer2) == 0
  end

  test "pending count reflects only events not yet ticked" do
    timer =
      Timer.new()
      |> Timer.schedule(4, :early)
      |> Timer.schedule(10, :later)

    {events, timer2} = Timer.tick(timer, 5)
    assert events == [:early]
    assert Timer.pending(timer2) == 1
  end

  test "tick with now less than any event leaves queue unchanged" do
    timer = Timer.new() |> Timer.schedule(100, :future)
    {events, timer2} = Timer.tick(timer, 50)
    assert events == []
    assert Timer.pending(timer2) == 1
    # ensure the same event is still present
    assert Timer.pending(timer) == 1
  end
end
