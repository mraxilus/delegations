## Show what each act on Explorer costs, while reader has that part of page open.
##   `curator/tallier` times stages that `app.nim` names, and this module turns readings into table.
##   Shut, nothing runs: tally is stopped, no frame is asked for, and no figure is written
##       (Article VII.4).
##     Check of `tools/drive/costs.ts` holds it on built page.
##   Counts stay off, since small copy takes about three times as long while tallier counts it.
##     Cost: table names slow stage and never its copies, which probe outside tree counts.
##   Frames are read only while move plays.
##     Between moves page draws nothing, and wait for reader would read as long frame.
##   Figures are written once move ended and page was painted, so they never slow what they tell.

{.experimental: "strictFuncs".}

import std/[dom, options]

import tallier  # Times stages, which project does not exist to understand (Article II.8).

import ./words


type  #  Define what page measures, and row that tells it.
  Stage* {.pure.} = enum  ## Define acts of reader first, then stages that act runs.
    View, Filter, Start, Drawing, Leave, Land, Undo, Reset,
    Picture, Lists, Text, Parse, Restore

  Cost* = object  ## Define one row of table: act or stage, and times it took.
    name*: Message
    runs*: Option[int]  ## Count runs of act; none for stage, which runs inside each act.
    ms_median*, ms_slowest*: float

const  #  Bound acts, stages and readings, and name each stage and each element.
  LANGUAGE_PAGE* = Language.English  ## Name language of page, which has one so far.
  ACTS = Stage.View..Stage.Reset  ## Bound acts of reader.
  STAGES = Stage.Picture..Stage.Restore  ## Bound stages inside act.
  ACTS_KEPT = 512
    ## Give newest acts that median and slowest time read, where tallier keeps 64 by itself.
    ##   Column of runs counts every act, so it passes what they read only past this many.
    ##   Cost: about 1.4 MB, held from first opening on, since shut part frees none.
  FRAMES_KEPT = 480
    ## Give newest frames of moves that line below tables reads, as many as tallier keeps by itself.
    ##   Cost: slow frame leaves line after some 8 s of moves, and line names how many it reads.
  LUT_MESSAGE_BY_STAGE: array[Stage, Message] = [
    Stage.View: Message.ActView,
    Stage.Filter: Message.ActFilter,
    Stage.Start: Message.ActStart,
    Stage.Drawing: Message.ActDrawing,
    Stage.Leave: Message.ActLeave,
    Stage.Land: Message.ActLand,
    Stage.Undo: Message.ActUndo,
    Stage.Reset: Message.ActReset,
    Stage.Picture: Message.StagePicture,
    Stage.Lists: Message.StageLists,
    Stage.Text: Message.StageText,
    Stage.Parse: Message.StageParse,
    Stage.Restore: Message.StageRestore,
  ]
  ID_COSTS = "costs"  ## Name element that shell holds for this part of page.
  ID_FIGURES = "figures"  ## Name element inside it that each act writes again.


#  Hold readings of page, which each act and each frame reaches.
#    Browser calls both with nothing of their own, so state lives here.
var
  TALLY_PAGE*: Tally[Stage]
  RUNS: array[Stage, int]  ## Count acts since part opened, which tallier gives by no name.
  IS_FOLLOWING = false  ## Tell whether loop of frames runs, so second move starts no second one.


func say(message: Message): string = LUT_WORDS_BY_MESSAGE[message][LANGUAGE_PAGE]
  ## Get words of message in language of page.



#[ Figures ]#

func renderRows*(head: Message, costs: seq[Cost]): string =
  ## Write one table, row for each act or stage that ran; empty where none did.
  if costs.len == 0: return ""
  let has_runs = costs[0].runs.isSome
  result = "<table class=\"figures\"><thead><tr><th scope=\"col\">" & head.say & "</th>"
  if has_runs: result.add "<th scope=\"col\">" & Message.Runs.say & "</th>"
  for column in [Message.Slowest, Message.Median]:  # Slowest is what reader notices (VII.13).
    result.add "<th scope=\"col\">" & column.say & "</th>"
  result.add "</tr></thead><tbody>"
  for cost in costs:
    result.add "<tr data-cost=\"" & $cost.name & "\"><th scope=\"row\">" & cost.name.say & "</th>"
    if has_runs: result.add "<td>" & LANGUAGE_PAGE.countShown(cost.runs.get) & "</td>"
    for ms in [cost.ms_slowest, cost.ms_median]:
      result.add "<td>" & LANGUAGE_PAGE.millisecondsShown(ms) & "</td>"
    result.add "</tr>"
  result.add "</tbody></table>"


proc costs(stages: Slice[Stage], has_runs: bool): seq[Cost] =
  ## List median and slowest time of each act or stage that ran.
  for stage in stages:
    let
      median = TALLY_PAGE.median(Unit.Act, stage, Measure.Time, as_own = stage in STAGES)
      slowest = TALLY_PAGE.most(Unit.Act, stage, Measure.Time, as_own = stage in STAGES)
    if median.isNone or slowest.isNone: continue
    result.add Cost(
      name: LUT_MESSAGE_BY_STAGE[stage],
      runs: (if has_runs: some(RUNS[stage]) else: none(int)),
      ms_median: median.get,
      ms_slowest: slowest.get,
    )


proc renderFigures(): string =
  ## Write everything that this part shows once open.
  let
    acts = costs(ACTS, has_runs = true)
    median = TALLY_PAGE.median(Unit.Frame, Measure.Time)
    slowest = TALLY_PAGE.most(Unit.Frame, Measure.Time)
    browser = TALLY_PAGE.median(Unit.Frame, Part.Browser, Measure.Time)
  result = "<p class=\"note\">" & Message.Hint.say & "</p>"
  if acts.len == 0: return
  result.add renderRows(Message.Act, acts) & renderRows(Message.Stage, costs(STAGES, false))
  if median.isSome and slowest.isSome and browser.isSome:
    result.add "<p class=\"note\" data-cost=\"Frames\">" & LANGUAGE_PAGE.framesShown(
      TALLY_PAGE.len(Unit.Frame), median.get, slowest.get, browser.get) & "</p>"


proc showCosts*() =
  ## Write figures again, once browser painted what they tell of; nothing while part is shut.
  ##   While move plays, nothing is written either, since loop of its frames writes at its end.
  if not TALLY_PAGE.isMeasuring or IS_FOLLOWING: return
  afterPaint(proc () =
    if TALLY_PAGE.isMeasuring and not IS_FOLLOWING:
      document.getElementById(ID_FIGURES).innerHTML = cstring(renderFigures()))



#[ Measuring ]#

template measureAct*(name: Stage, body: untyped) =
  ## Run body as act of reader, and count it while part is open.
  ##   Not `act` for name: parameter of that name would hide call of tallier.
  TALLY_PAGE.act(name): body
  if TALLY_PAGE.isMeasuring: inc RUNS[name]


proc followMove*(is_playing: proc (): bool) =
  ## Read each frame while move plays, then show figures; nothing while part is shut.
  ##   First frame closes wait before move, which tells nothing, so it leaves no reading.
  ##   Move starts it, and so does part that opens, since move can play then.
  if IS_FOLLOWING or not TALLY_PAGE.isMeasuring: return
  IS_FOLLOWING = true
  var is_first = true

  proc step(time: float) =
    ## Close one frame, and ask for next one until move ended or part was shut.
    if is_first: TALLY_PAGE.skipFrame else: TALLY_PAGE.frame
    is_first = false
    if TALLY_PAGE.isMeasuring and is_playing():
      discard window.requestAnimationFrame(step)
      return
    IS_FOLLOWING = false
    showCosts()

  discard window.requestAnimationFrame(step)


proc hearCosts*(is_playing: proc (): bool) =
  ## Name this part of page, and measure from when reader opens it until it is shut.
  let part = document.getElementById(ID_COSTS)
  part.setAttribute("lang", cstring($LANGUAGE_PAGE))
  part.querySelector("summary").textContent = cstring(Message.Costs.say)
  TALLY_PAGE.keep(Unit.Act, rows = ACTS_KEPT)
  TALLY_PAGE.keep(Unit.Frame, rows = FRAMES_KEPT)
  part.addEventListener("toggle", proc (event: Event) =
    if part.getAttribute("open") == nil:
      TALLY_PAGE.stop()
      document.getElementById(ID_FIGURES).innerHTML = ""
      return
    for runs in RUNS.mitems: runs = 0
    TALLY_PAGE.start(is_counting = false)
    TALLY_PAGE.follow(is_closed_by_page = true)
    followMove(is_playing))
