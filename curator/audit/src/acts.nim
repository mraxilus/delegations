## Derive number of each act that coordinator gives Architect, from messages it gave before.
##   Act is merge, decision or other step that waits on Architect (COORDINATOR.md, Give what waits).
##   New act takes lowest free number above each number given that day, in UTC (#1525D30).
##     Number is free where no open act holds it, so open act keeps its number over midnight.
##     So numbers of one day only rise, and highest one shows how much came that day.
##   Tables of transcript are only source, and each hook derives numbers from them again.
##     So no file holds state, and hook that never ran leaves no gap.
##     `hooks.nim` reads each table into `Given`, `prompt` prints `lineActs`, and `stop` logs what
##         `take` finds.
##   Cost: act that finished with no later sign-off counts as open, so new act passes its number.
##   Cost: act whose cell names no pull request or decision is told by its number alone.
##   Cost: first table of transcript opens count with highest number it holds, since numbers of
##       earlier conversation are unread. Next day counts from 1 again.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils]
import ./[checks, findings]


type
  Act* = object  ## Define act that waits on Architect.
    number*: int  ## Hold its number, from 1; 0 where its row gives none, as item put off may.
    name*: string  ## Name its pull request or decision, as `#1525D30`; empty where cell has none.
    is_put_off*: bool  ## Tell whether Architect put it off, so its number is never new.

  Given* = object  ## Define one table of acts that coordinator gave.
    day*: string  ## Give its day in UTC, as `2026-12-24`.
    is_whole*: bool  ## Tell whether it lists each open act, as table of sign-off does.
    acts*: seq[Act]  ## List its acts, in order of table.

  ActsOpen* = object  ## Define what tables so far leave: open acts, and count of last day.
    day: string  ## Give day of last table that gave number; empty before first one.
    highest: int  ## Hold highest number given that day; 0 where none.
    acts: seq[Act]  ## List each open act, in order it came.


const
  LETTER_ACT* = 'C'
    ## Open number of each act, as `C58`, so no number of item, decision or issue reads as act (row
    ##     47 of #1525).
  COUNT_NEXT = 5  ## Count free numbers that line of `prompt` gives, so coordinator counts none.


func spell(number: int): string = LETTER_ACT & $number
  ## Spell number of act as message gives it.


func onDay(open: ActsOpen; day: string): ActsOpen =
  ## Read state as it stands on day: each open act stays, and count starts again on new day.
  result = open
  if day != open.day: (result.day, result.highest) = (day, 0)


func numberNext(open: ActsOpen): int =
  ## Read lowest number above each one given that day that no open act holds.
  result = open.highest + 1
  while open.acts.anyIt(it.number == result): inc result


func numbersNext*(open: ActsOpen; day: string; count: Positive): seq[int] =
  ## Read numbers that next new acts of day take, in order.
  var later = open.onDay(day)
  for _ in 1..count:
    later.highest = later.numberNext
    result.add later.highest


func called(act: Act): string =
  ## Name act in finding, also where its cell names no pull request or decision.
  if act.name.len > 0: "`" & act.name & "`" else: "act with no name"


func faultAct(rule, got: string): Finding =
  ## Compose finding of number of act.
  finding("", 0, Check.ActNumber, rule & " (COORDINATOR.md, Give what waits); got " & got & ".")


func take*(open: var ActsOpen; given: Given): seq[Finding] =
  ## Take table into state, and report each number that rule gives otherwise.
  ##   New acts of table read in order of their numbers, since merges stand before decisions.
  let is_first = open.day.len == 0  # No earlier number, so none of this table can be judged.
  if is_first and given.acts.allIt(it.number == 0): return
  open = open.onDay(given.day)
  var numbers: seq[int]  # Numbers of this table read so far.
  for act in given.acts.sortedByIt(it.number):
    if act.number == 0: continue
    var known, holder = -1  # Index of same act by name, and of act that holds number.
    for i, other in open.acts:
      if act.name.len > 0 and other.name == act.name: known = i
      if other.number == act.number: holder = i
    let is_twice = act.number in numbers
    numbers.add act.number
    if known >= 0 and open.acts[known].number == act.number: continue

    # Tell act that moved, number that two acts hold, and new act.
    let is_shared = holder >= 0 and
      (is_twice or (act.name.len > 0 and open.acts[holder].name.len > 0))
    if known >= 0:
      result.add faultAct(
        "Open act keeps its number",
        "`" & act.number.spell & "` against `" & open.acts[known].number.spell & "` for " &
          act.called,
      )
      open.acts[known].number = act.number
    elif is_shared:
      result.add faultAct(
        "One number names one act",
        "`" & act.number.spell & "` for " & open.acts[holder].called & " and " & act.called,
      )
      open.acts.add act
    elif holder >= 0:  # Cell with no name, now or before, is told by its number.
      if act.name.len > 0: open.acts[holder].name = act.name
      continue
    elif act.is_put_off:  # Its number came in message that transcript lacks.
      open.acts.add act
      continue
    else:
      let next = open.numberNext
      if act.number != next and not is_first:
        result.add faultAct(
          "New act takes lowest free number above each number given that day",
          "`" & act.number.spell & "` against `" & next.spell & "` for " & act.called,
        )
      open.acts.add act
    open.highest = max(open.highest, act.number)

  # Close each act that whole table leaves out; item put off there is told by its name.
  if given.is_whole:
    let put_off = given.acts.filterIt(it.number == 0 and it.name.len > 0).mapIt(it.name)
    open.acts.keepItIf(it.number in numbers or it.name in put_off)


func lineActs*(open: ActsOpen; day: string): string =
  ## Compose line that `prompt` gives coordinator: next numbers, highest one, and each open act.
  ##   Empty before first table, since handover of earlier coordinator gives numbers then.
  if open.day.len == 0: return ""
  let
    today = open.onDay(day)
    next = open.numbersNext(day, COUNT_NEXT).mapIt("`" & it.spell & "`").join(", ")
    highest = if today.highest == 0: "none" else: "`" & today.highest.spell & "`"
    acts = open.acts.sortedByIt(it.number).mapIt(("`" & it.number.spell & "` " & it.name).strip)
  "Next new acts of " & day & " (UTC) take " & next & "; highest given that day: " & highest &
    "; open acts: " & (if acts.len == 0: "none" else: acts.join(", ")) &
    " (COORDINATOR.md, Give what waits)."
