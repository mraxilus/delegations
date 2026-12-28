## Derive number of each act that coordinator gives Architect, from messages it gave before.
##   Act is merge, decision or other step that waits on Architect (COORDINATOR.md, Give what waits).
##     Charter and each message on them say step, since Architect asked what act is (#1967).
##     Code keeps act, since step is next step of sign-off there (`LABELS_STEP` of `hooks.nim`).
##   New act takes lowest free number above each number given that day, in UTC (#1525D30).
##     Number is free where no open act holds it, so open act keeps its number over midnight.
##     So numbers of one day only rise, and highest one shows how much came that day.
##     Number that act left, finished or moved, stays used until day ends, so it names one act.
##   Act that Architect puts off takes lowest number from C900 up that no open act holds, so its
##       number alone tells it (row 63 of #1525).
##     Such number raises no count of day, and is free at once where its act leaves it.
##     Act taken up again takes number as new one does.
##     Table that frees such number holds it still, since `prompt` passed it by.
##   Number tells act, since coordinator copies it: row with number of open act is that act.
##     Links and names of its cell judge that alone, so two acts on one issue stay apart.
##     Act that moved is told by its verb and its links, where its old number is gone from table.
##       Act with neither link nor name is told by its text.
##   Tables of transcript are only source, and each hook derives numbers from them again.
##     So no file holds state, and hook that never ran leaves no gap.
##     `hooks.nim` reads each table into `Given`, `prompt` prints `lineActs`, and `stop` logs what
##         `take` finds.
##   Costs, each logged and refusing nothing:
##     Act that finished with no later sign-off counts as open, so new act passes its number.
##     Number of earlier conversation is unread, so no new number is judged on first day of one.
##       Line of `prompt` says so, and handover gives numbers of that day.
##     Turn that opens before midnight and gives new act after it draws finding, as `prompt` printed
##         number of day before.
##     Two acts on one issue that take one number pass, since their cells share its name.
##     Day of 900 new acts would run into numbers of acts put off, and nothing refuses it.
##     Act that is put off and whose verb or links change too stands twice until next sign-off.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils]
import ./[checks, findings]


type
  Act* = object  ## Define act that waits on Architect, as row of table gives it.
    number*: int  ## Hold its number, from 1; 0 where its row gives none.
    verb*: string  ## Hold first word of its cell, lowercase, as `merge`.
    links*: seq[string]  ## List address of each link of its cell, in order.
    names*: seq[string]  ## List each issue, pull request or decision it names, as `#1525D30`.
    text*: string  ## Hold short text of its cell, suffix left out, as line of `prompt` shows it.
    has_suffix*: bool  ## Tell whether its cell ends with `(put off)`.

  Given* = object  ## Define one table of acts that coordinator gave.
    day*: string  ## Give its day in UTC, as `2026-12-24`.
    is_whole*: bool  ## Tell whether it lists each open act, as table of sign-off does.
    acts*: seq[Act]  ## List its acts, in order of table.

  ActsOpen* = object  ## Define what tables so far leave: open acts, and count of last day.
    day_first: string  ## Give day of first table that gave number; empty before it.
    day: string  ## Give day of last table that gave number; empty before first one.
    highest: int  ## Hold highest number given that day; 0 where none.
    freed: seq[int]  ## List each number that act left that day, which is free on next one alone.
    acts: seq[Act]  ## List each open act, in order it came.


const
  LETTER_ACT* = 'C'
    ## Open number of each act, as `C58`, so no number of item, decision or issue reads as act (row
    ##     47 of #1525).
  NUMBER_OFF = 900  ## Set lowest number of act that Architect put off (row 63 of #1525).
  COUNT_NEXT = 10  ## Count free numbers that line of `prompt` gives, so coordinator counts none.
  COUNT_NEXT_OFF = 3  ## Count free numbers for acts put off, which are few.


func spell(number: int): string = LETTER_ACT & $number
  ## Spell number of act as message gives it.


func isOff*(act: Act): bool = act.has_suffix or act.number >= NUMBER_OFF
  ## Decide whether row says that Architect put its act off, by its suffix or by its number.


func onDay(open: ActsOpen; day: string): ActsOpen =
  ## Read state as it stands on day: each open act stays, and count starts again on new day.
  result = open
  if day == open.day: return
  (result.day, result.highest) = (day, 0)
  result.freed.setLen(0)


func numberNext(open: ActsOpen; is_off: bool; held: openArray[int] = []): int =
  ## Read lowest number that no open act holds, above each one given that day.
  ##   Act put off takes it from `NUMBER_OFF` up instead, whatever day gave.
  ##   Number that act left that day stays used, and so does each number that caller holds.
  result = if is_off: NUMBER_OFF else: open.highest + 1
  while result in held or result in open.freed or open.acts.anyIt(it.number == result): inc result


func numbersNext*(open: ActsOpen; day: string; count: Positive; is_off = false): seq[int] =
  ## Read numbers that next new acts of day take, in order, or next acts put off.
  var later = open.onDay(day)
  for _ in 1..count:
    let number = later.numberNext(is_off)
    later.acts.add Act(number: number)  # Holds number, so next one passes it.
    result.add number


func issues(act: Act): seq[string] =
  ## Read issue of each name of act, so `#1525D30` and `#1525` meet.
  act.names.mapIt(it.split('D')[0])


func isBlank(act: Act): bool = act.links.len == 0 and act.names.len == 0
  ## Decide whether cell of act gives neither link nor name.


func isAgreeing(a, b: Act): bool =
  ## Decide whether two rows of one number can give one act.
  ##   Rows that both give links, or both give names, share one of them.
  ##   Other two rows hold nothing to compare, so number alone tells their act.
  let is_comparable = (a.links.len > 0 and b.links.len > 0) or
    (a.names.len > 0 and b.names.len > 0)
  not is_comparable or a.links.anyIt(it in b.links) or a.issues.anyIt(it in b.issues)


func isSame(a, b: Act): bool =
  ## Decide whether two rows of two numbers give one act: same verb over same links.
  ##   Row with no link is told by its names, and row with neither by its text.
  if a.verb != b.verb: false
  elif a.links.len > 0 and b.links.len > 0: a.links.sorted == b.links.sorted
  elif a.isBlank and b.isBlank: a.text == b.text
  else: a.names.len > 0 and a.names.sorted == b.names.sorted


func called(act: Act): string =
  ## Name act in finding and in line of `prompt`: by its first name, else by its text.
  if act.names.len > 0: act.names[0] else: act.text


func faultAct(rule, got: string): Finding =
  ## Compose finding of number of act.
  finding("", 0, Check.ActNumber, rule & " (COORDINATOR.md, Give what waits); got " & got & ".")


func against(act: Act; number: int): string =
  ## Compose number of act against number that rule gives it.
  "`" & act.number.spell & "` against `" & number.spell & "` for `" & act.called & "`"


func free(open: var ActsOpen; number: int) =
  ## Hold number that act left until day ends; number of act put off is free at once.
  if number < NUMBER_OFF: open.freed.add number


func take*(open: var ActsOpen; given: Given): seq[Finding] =
  ## Take table into state, and report each number that rule gives otherwise.
  ##   New acts of table read in order of their numbers, since merges stand before decisions.
  ##   Act that moves across `NUMBER_OFF` was put off or taken up again, so it reads as new one.
  if given.acts.allIt(it.number == 0) and open.day.len == 0: return  # No number to start from.
  if open.day_first.len == 0: open.day_first = given.day
  open = open.onDay(given.day)
  let
    numbers = given.acts.mapIt(it.number)
    held = open.acts.mapIt(it.number)  # Numbers that `prompt` passed by before this table.
    is_judged = given.day != open.day_first
  var before = 0  # Number of row above, in order of numbers.
  for act in given.acts.sortedByIt(it.number):
    if act.number == 0: continue
    var holder, moved = -1  # Index of open act with this number, and of same act with other one.
    for i, other in open.acts:
      if other.number == act.number: holder = i
      if other.number notin numbers and other.isSame(act): moved = i

    # Tell number that two acts hold, act put off under number of day, act that moved, and new act.
    let
      is_twice = act.number == before
      is_low = act.has_suffix and act.number < NUMBER_OFF
      is_kept = moved >= 0 and
        (open.acts[moved].number >= NUMBER_OFF) == (act.number >= NUMBER_OFF)
      next = open.numberNext(act.isOff, held)
    before = act.number
    if holder >= 0 and (is_twice or not open.acts[holder].isAgreeing(act)):
      result.add faultAct(
        "One number names one step",
        "`" & act.number.spell & "` for `" & open.acts[holder].called & "` and `" & act.called &
          "`",
      )
    elif is_low or (act.isOff and holder < 0 and not is_kept and act.number != next and is_judged):
      result.add faultAct(
        "Step put off takes lowest number from `" & NUMBER_OFF.spell & "` up that no open step " &
          "holds",
        act.against(next),
      )
    elif holder < 0 and is_kept:
      result.add faultAct("Open step keeps its number", act.against(open.acts[moved].number))
    elif holder < 0 and act.number != next and is_judged:
      result.add faultAct(
        "New step takes lowest free number above each number given that day",
        act.against(next),
      )

    # Take act into state; number of act put off raises no count of day.
    if holder >= 0:
      if open.acts[holder].isBlank or not act.isBlank: open.acts[holder] = act
      continue
    if moved >= 0:
      open.free(open.acts[moved].number)
      open.acts[moved] = act
    else: open.acts.add act
    if not act.isOff: open.highest = max(open.highest, act.number)

  # Close each act that whole table leaves out.
  #   Row with no number keeps act that its cell names, as `Put off` did before row 63 of #1525.
  if given.is_whole:
    let named = given.acts.filterIt(it.number == 0 and not it.isBlank)
    var kept: seq[Act]
    for act in open.acts:
      if act.number in numbers or (not act.isBlank and named.anyIt(it.isAgreeing(act))):
        kept.add act
      else: open.free(act.number)
    open.acts = kept


func lineActs*(open: ActsOpen; day: string): string =
  ## Compose line that `prompt` gives coordinator: next numbers, highest one, and each open act.
  ##   Empty before first table.
  ##   First day of conversation sends reader to handover, since it can hold higher numbers.
  if open.day.len == 0: return ""
  let
    today = open.onDay(day)
    next = open.numbersNext(day, COUNT_NEXT).mapIt("`" & it.spell & "`").join(", ")
    next_off = open.numbersNext(day, COUNT_NEXT_OFF, is_off = true)
      .mapIt("`" & it.spell & "`").join(", ")
    highest = if today.highest == 0: "none" else: "`" & today.highest.spell & "`"
    acts = open.acts.sortedByIt(it.number).mapIt("`" & it.number.spell & "` " & it.called)
  "Next new steps of " & day & " (UTC) take " & next & "; steps put off take " & next_off &
    "; highest given that day: " & highest & "; open steps: " &
    (if acts.len == 0: "none" else: acts.join(", ")) & " (COORDINATOR.md, Give what waits)." &
    (if day != open.day_first: "" else: " This conversation began that day, so take higher " &
      "numbers where handover gives them (COORDINATOR.md, How many coordinators).")
