## Keep picks that person made, in order, so that each one can be undone and redone.
##   Step is whole value of picks, and no difference, since value is small (`picks.nim`).
##     Entry at cursor is what page showed at last step.
##       Caller records act that goes on, as drag of slider, before it goes back or forward.
##   New pick after undo drops steps that were undone, as person expects of any editor.
##   Storage is fixed ring, so person who picks all day takes no more memory (Article IV.6).
##     Cost: first steps go once ring is full.

{.experimental: "strictFuncs".}

import std/options

import ./picks

const STEPS_MAX* = 64
  ## Bound steps that ring keeps, one that page shows among them.
  ##   Person seldom goes back so far by hand, and whole ring takes 2 KB.

type  #  Define steps, and way over them.
  Timeline* = object  ## Define steps in ring: live ones, and cursor among them.
    steps: array[STEPS_MAX, Picks]
    first: int  ## Name slot of oldest step.
    bound: int  ## Count live steps.
    at: int  ## Count steps before one that page shows.

  Way* {.pure.} = enum  ## Define way that key goes over steps.
    Undo, Redo

func slot(timeline: Timeline, step: int): int = (timeline.first + step) mod STEPS_MAX
  ## Give slot of step, counted from oldest one.


func initTimeline*(picks: Picks): Timeline =
  ## Make timeline whose one step is what page opens on.
  result.steps[0] = picks
  result.bound = 1

func isUndoable*(timeline: Timeline): bool = timeline.at > 0
  ## Tell whether step stands before one that page shows.

func isRedoable*(timeline: Timeline): bool = timeline.at < timeline.bound - 1
  ## Tell whether step stands after it.


func isAt*(timeline: Timeline, picks: Picks): bool =
  ## Tell whether picks are those of step at cursor, so no act came since.
  timeline.steps[timeline.slot(timeline.at)] == picks


func record*(timeline: var Timeline, picks: Picks) =
  ## Take new step after one that page shows; same picks again are no step.
  if timeline.isAt(picks): return
  if timeline.at == STEPS_MAX - 1: timeline.first = timeline.slot(1)  # Oldest step goes.
  else: inc timeline.at
  timeline.steps[timeline.slot(timeline.at)] = picks
  timeline.bound = timeline.at + 1


func undo*(timeline: var Timeline): Option[Picks] =
  ## Go back by one step, and give it; none where page shows oldest one.
  if not timeline.isUndoable: return
  dec timeline.at
  some(timeline.steps[timeline.slot(timeline.at)])


func redo*(timeline: var Timeline): Option[Picks] =
  ## Go forward by one step, and give it; none where page shows newest one.
  if not timeline.isRedoable: return
  inc timeline.at
  some(timeline.steps[timeline.slot(timeline.at)])


func toWay*(letter: string, is_shift: bool): Option[Way] =
  ## Give way of key that person holds Ctrl with: undo at Z, and redo at Shift+Z or Y.
  ##   Command stands for Ctrl on Mac, and caller knows both.
  ##   Person who knows no file of settings finds undo where each editor has it.
  case letter
  of "z", "Z": some(if is_shift: Way.Redo else: Way.Undo)
  of "y", "Y": some(Way.Redo)
  else: none(Way)
