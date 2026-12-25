## Measure frames of page, share of browser in each, and longest script that engine reports.
##   `follow` runs loop of animation frames of its own while tally measures, and none while stopped.
##     So page that draws only on demand reads as one that draws in each frame does.
##     Page with loop of its own can close its frames itself, first in its callback (#1752).
##       Else its callback can lie whole in one frame, and reads as long task beside its stages.
##       Cost: page that draws on demand then reads each wait as one long frame.
##     Tally itself runs what `follow` needs as each frame opens, so it asks for no callback after
##         that of page.
##     Frame in which page was hidden gives no reading, since engine then stops its frames.
##   Browser's share comes from message posted in frame: engine hands it over once style, layout
##       and paint of that frame are done.
##     Rejected: timer of 0 ms, which engine holds back 4 ms or more, and behind its rendering.
##     Cost: script that no stage names, and that runs between, counts in share too.
##   Longest script comes from three kinds of entry of `PerformanceObserver`, where engine has them.
##     | Entry                  | Names                                 | Comes for                |
##     |------------------------|---------------------------------------|--------------------------|
##     | `long-animation-frame` | each script of 5 ms or more           | frame over 50 ms         |
##     | `event`                | target and event of discrete input    | input to paint of 16 ms  |
##     | `longtask`             | nothing, so its name stays empty      | task of 50 ms or more    |
##     Copied from `diagnostics.ts` of pga_visualiser, which keeps its own until it imports this.
##       Fix to one is finished only when other is checked (Article II.9).
##     Cost: shorter script, move of pointer and turn of wheel get no entry, so they go unnamed.
##   `actPainted` times act from input to frame that shows its result, which is what person waits.
##   `toObject` gives reading to script of page as plain object, where absent figure has no key.
##     Such object passes from worker to page as message, and `toReading` makes it reading again.
##       So panel of page shows work of worker, which has tally of its own, by same code.

{.experimental: "strictFuncs".}

when not defined(js): {.error: "Import `tallier/pages` in program for page alone.".}

import std/[jsffi, options]

import ./[clocks, counters, measures, readings, routines, tallies]


const  #  Bound scripts that name frame.
  MS_EVENT_SPAN = 16  ## Ask for events from this span on, lowest that engine allows.
  MS_EVENT_NAMED = 5.0  ## Name handlers from this time on, as long frame lists scripts.
  CALLBACKS_KEPT = 64  ## Bound callbacks of page that its scripts are told from, 1 s of frames.
  KINDS_ENTRY = [cstring"longtask", cstring"long-animation-frame", cstring"event"]
    ## List kinds of entry that name script, or time task.


type  #  Define script that waits for its frame, and what loop asks of tally.
  Script* = object  ## Define script whose frame may still be open.
    source*: Source
    name*: string
    ms_start*, ms*: float

  Followed* = object  ## Define what page calls as frame opens, as `follow` binds it to one tally.
    is_live*: proc(): bool {.raises: [].}
    leave_out*: proc() {.raises: [].}
    number*: proc(): int {.raises: [].}
    browser_took*: proc(number: int, ms_posted: float) {.raises: [].}
    script_took*: proc(script: Script) {.raises: [].}



#[ Bindings ]#

proc requestFrame*(handler: proc(ms: float)) {.importjs: "requestAnimationFrame(#)".}
  ## Run handler at next animation frame.
proc afterCallback(handler: proc()) {.importjs: "queueMicrotask(#)".}
  ## Run handler once callback that runs now is over, and before any other one.
proc initChannel(): JsObject {.importjs: "new MessageChannel()".}
  ## Make channel whose message runs once engine painted.
proc onmessage(port: JsObject, handler: proc(event: JsObject)) {.importjs: "#.onmessage = #".}
  ## Run handler at each message of port.
proc initObserver(handler: proc(list: JsObject)): JsObject {.
  importjs: "new PerformanceObserver(#)"
.}
  ## Make observer that hands each list of entries on.
proc hearHidden(handler: proc()) {.
  importjs: "document.addEventListener('visibilitychange', #)"
.}
  ## Run handler as page hides or shows.
proc unhearHidden(handler: proc()) {.
  importjs: "document.removeEventListener('visibilitychange', #)"
.}
  ## Stop to run handler as page hides or shows.
proc observe(observer: JsObject, kind: cstring, ms_span: int) {.
  importjs: "#.observe({type: #, durationThreshold: #})"
.}
  ## Ask for entries of one kind.



#[ Names ]#

func nameScript*(invoker, kind, window: string): string =
  ## Name script by what invoked it: target and event of listener, call that set it, or its kind.
  ##   Listener reads `CANVAS#gl.onpointerdown`, and callback `TimerHandler:setTimeout`.
  ##   Script of other window says which one it ran in.
  var tail = invoker.high
  while tail >= 0 and invoker[tail] notin {'.', ':'}: dec tail
  let
    called = invoker[tail+1..^1]
    name =
      if kind == "event-listener" and called.len > 2 and called[0..1] == "on":
        (if tail >= 0: invoker[0..<tail] & " " else: "") & called[2..^1]
      elif kind == "user-callback": called
      else: kind
  if window in ["", "self"]: name else: window & " " & name


proc nameEvent(event: JsObject): string =
  ## Name event by its target and type, as `CANVAS#gl pointerup`.
  ##   Target that left document reads as null, so type alone names it.
  let kind = $event.name.to(cstring)
  if event.target == nil: return kind
  let id = event.target.id
  result = $event.target.nodeName.to(cstring)
  if not id.isUndefined and id != nil and id.to(cstring).len > 0:
    result.add "#" & $id.to(cstring)
  result.add " " & kind



#[ Loop ]#

proc findScripts(entry: JsObject): seq[Script] =
  ## Read each script that entry names, with its start and its time.
  case $entry.entryType.to(cstring)
  of "longtask":
    result.add Script(
      source: Source.LongTask,
      name: "",
      ms_start: entry.startTime.to(float),
      ms: entry.duration.to(float),
    )
  of "event":
    let ms = entry.processingEnd.to(float) - entry.processingStart.to(float)
    if ms >= MS_EVENT_NAMED:
      result.add Script(
        source: Source.Event,
        name: entry.nameEvent,
        ms_start: entry.processingStart.to(float),
        ms: ms,
      )
  else:
    for script in entry.scripts:
      let name = nameScript(
        $script.invoker.to(cstring),
        $script.invokerType.to(cstring),
        $script.windowAttribution.to(cstring),
      )
      result.add Script(
        source: Source.Script,
        name: name,
        ms_start: script.startTime.to(float),
        ms: script.duration.to(float),
      )


proc observed(hear: proc(script: Script)): JsObject =
  ## Report each script that engine names from now on; undefined where it names none.
  for kind in KINDS_ENTRY:
    if not kind.isObservable: continue
    if result == nil:
      result = initObserver(proc(list: JsObject) =
        quietly:
          for entry in list.getEntries():
            for script in entry.findScripts: hear(script))
    result.observe(kind, MS_EVENT_SPAN)


proc listen*(followed: Followed): proc() {.raises: [].} =
  ## Listen to page, and give routine that tally runs as each frame opens.
  ##   It asks when engine painted that frame, and hands on each script told since last one.
  ##   Once tally stopped, it takes back each listener.
  ##   Callback that closes frame is left out, since stages of page tell its work.
  ##     That callback ran as frame opened, and still ran one step of clock later.
  ##     Rejected: each script that starts with frame, which left out other callback after short one
  ##         of page: 23 of 48 frames of 60 ms told nobody (found by reviewer on 2026-12-25).
  var
    waiting: seq[Script]
    number_posted = 0
    ms_posted, ms_called = 0.0
    is_posted = false
    callbacks: array[CALLBACKS_KEPT, float]  # Clock inside each last callback of step or more.
    count_callbacks = 0

  proc isOwn(script: Script): bool =
    ## Tell whether script is callback that closed frame.
    if script.source != Source.Script: return false
    for index in 0..<min(count_callbacks, CALLBACKS_KEPT):
      let ms = callbacks[index]
      if script.ms_start <= ms and ms < script.ms_start + script.ms: return true

  let
    channel = initChannel()
    observer = observed(proc(script: Script) = waiting.add script)
    hide = proc() = followed.leave_out()
    note = proc() =
      if nowMilliseconds() <= ms_called: return
      callbacks[count_callbacks mod CALLBACKS_KEPT] = ms_called
      inc count_callbacks
  channel.port1.onmessage(proc(event: JsObject) =
    is_posted = false
    followed.browser_took(number_posted, ms_posted))
  hearHidden(hide)

  proc tellFrame() =
    ## Take listeners back, or hand scripts on and post message.
    if not followed.is_live():
      if observer != nil: discard observer.disconnect()
      discard channel.port1.close()
      unhearHidden(hide)
      return
    ms_called = nowMilliseconds()
    afterCallback(note)
    if waiting.len > 0: quietly:  # Each began before this frame, so its frame has closed.
      for script in waiting:
        if not script.isOwn: followed.script_took(script)
      waiting.setLen(0)
    if not is_posted:
      is_posted = true
      number_posted = followed.number()
      ms_posted = nowMilliseconds()
      discard channel.port2.postMessage(0)

  tellFrame


proc runLoop*(is_live: proc(): bool, frame: proc()) =
  ## Close frame at each animation frame while tally lives, for page with no loop of its own.

  proc step(ms: float) =
    ## Close last frame, open next one, and ask for one more.
    if not is_live(): return
    frame()
    requestFrame(step)

  requestFrame(step)


template follow*(tally: untyped, is_closed_by_page = false) =
  ## Measure each animation frame of page while `tally` measures; call it right after `start`.
  ##   Tally is global of importer, since loop outlives routine that starts it.
  ##   One loop follows each start, so second call before `stop` does nothing, in other mode too.
  ##   Page with loop of its own gives `is_closed_by_page = true`, and calls `frame` as first act of
  ##       its callback, once in each animation frame; `follow` then gives rest.
  if tally.isMeasuring and not tally.isFollowed:
    let
      number_start = tally.countStarts
      is_live = proc(): bool = tally.isMeasuring and tally.countStarts == number_start
    tally.hear(hasTasks(), hasScripts())
    tally.hearFrames(listen(Followed(
      is_live: is_live,
      leave_out: proc() = tally.leaveFrameOut(),
      number: proc(): int = tally.numberFrame,
      browser_took: proc(number: int, ms_posted: float) = tally.browserTook(number, ms_posted),
      script_took: proc(script: Script) =
        tally.taskTook(script.source, script.name, script.ms_start, script.ms),
    )))
    if not is_closed_by_page: runLoop(is_live, proc() = tally.frame())



proc afterPaint*(handler: proc()) =
  ## Run handler once engine painted next frame.
  ##   Message posted in frame comes after style, layout and paint of it.
  requestFrame(proc(ms: float) =
    let channel = initChannel()
    channel.port1.onmessage(proc(event: JsObject) =
      discard channel.port1.close()
      handler())
    discard channel.port2.postMessage(0))


template actPainted*(tally: untyped; name: untyped; event: JsObject; body: untyped) =
  ## Run body as stage of act, from time of its input until engine painted frame after it.
  ##   Tally is global of importer, since act ends after routine that opens it.
  let
    held = name
    opening = tally.begin(held, ms_from = event.timeStamp.to(float))
  tally.stage(held): body
  afterPaint(proc() = tally.finish(opening))



#[ Objects ]#

proc toObject*(figures: Figures): JsObject =
  ## View figures as plain object, with one key for each measure that could be taken.
  ##   Keys here are text, since Nim spells name after dot as it first met it anywhere.
  result = newJsObject()
  for measure in Measure:
    let figure = figures[measure]
    if figure.isSome: result[cstring($measure)] = figure.get


proc toObject*[S](reading: Reading[S]): JsObject =
  ## View reading as plain object for script of page, where what is absent has no key.
  result = newJsObject()
  result["unit"] = cstring($reading.unit)
  result["number"] = reading.number
  result["calls"] = reading.calls
  result["ms_start"] = reading.ms_start
  result["whole"] = reading.whole.toObject
  if reading.act.isSome: result["act"] = cstring($reading.act.get)
  if reading.ms_browser.isSome: result["ms_browser"] = reading.ms_browser.get
  if reading.ms_tasks.isSome: result["ms_tasks"] = reading.ms_tasks.get
  if reading.ms_scripts.isSome: result["ms_scripts"] = reading.ms_scripts.get
  if reading.task.isSome:
    let task = newJsObject()
    task["name"] = cstring(reading.task.get.name)
    task["ms"] = reading.task.get.ms
    result["task"] = task
  let rows = newJsObject()
  for stage in S:
    let row = newJsObject()
    row["calls"] = reading.rows[stage].calls
    row["calls_over"] = reading.rows[stage].calls_over
    row["ms_longest"] = reading.rows[stage].ms_longest
    row["own"] = reading.rows[stage].own.toObject
    row["whole"] = reading.rows[stage].whole.toObject
    rows[cstring($stage)] = row
  result["rows"] = rows


proc toObject*(instrument: Instrument): JsObject =
  ## View what tallier can take as plain object, with coverage and gaps of each measure by name.
  result = newJsObject()
  if instrument.ms_step.isSome: result["ms_step"] = instrument.ms_step.get
  if instrument.ms_stage.isSome: result["ms_stage"] = instrument.ms_stage.get
  let (coverage, gaps) = (newJsObject(), newJsObject())
  for measure in Measure:
    coverage[cstring($measure)] = cstring($instrument.coverage[measure])
    var names: seq[cstring]
    for gap in instrument.gaps[measure]: names.add cstring($gap)
    gaps[cstring($measure)] = names
  var unseen: seq[cstring]
  for work in instrument.unseen: unseen.add cstring($work)
  result["unseen"] = unseen
  result["coverage"] = coverage
  result["gaps"] = gaps


proc toObject*(caller: Caller): JsObject =
  ## View caller as plain object, with no key for bytes where work has no size.
  result = newJsObject()
  result["count"] = caller.count
  if caller.bytes.isSome: result["bytes"] = caller.bytes.get
  var routines: seq[JsObject]
  for routine in caller.routines:
    let named = newJsObject()
    named["name"] = cstring(routine.name)
    named["module"] = cstring(routine.module)
    routines.add named
  result["routines"] = routines


proc toFigures(value: JsObject): Figures =
  ## Read figures of plain object, each absent where its key is.
  var
    values: Amounts
    coverage: Coverages
  for measure in Measure:
    let figure = value[cstring($measure)]
    if figure.isUndefined: continue
    values[measure] = figure.to(float)
    coverage[measure] = Coverage.Whole  # Says that figure stands; instrument says how far.
  initFigures(values, coverage)


proc toReading*[S: enum](value: JsObject, t: typedesc[S]): Option[Reading[S]] =
  ## Read plain object that `toObject` made, none where it names no unit or lacks stage of enum.
  var found = Reading[S]()
  let units = block:
    var units: seq[Unit]
    for unit in Unit:
      if value["unit"].to(cstring) == cstring($unit): units.add unit
    units
  if units.len == 0: return none(Reading[S])
  found.unit = units[0]
  found.number = value["number"].to(int)
  found.calls = value["calls"].to(int)
  found.ms_start = value["ms_start"].to(float)
  found.whole = value["whole"].toFigures
  if not value["ms_browser"].isUndefined: found.ms_browser = some(value["ms_browser"].to(float))
  if not value["ms_tasks"].isUndefined: found.ms_tasks = some(value["ms_tasks"].to(float))
  if not value["ms_scripts"].isUndefined: found.ms_scripts = some(value["ms_scripts"].to(float))
  if not value["task"].isUndefined:
    let task = value["task"]
    found.task = some(Task(name: $task["name"].to(cstring), ms: task["ms"].to(float)))
  for stage in S:
    let row = value["rows"][cstring($stage)]
    if row.isUndefined: return none(Reading[S])
    if value["act"].to(cstring) == cstring($stage): found.act = some(stage)
    found.rows[stage] = Row(
      calls: row["calls"].to(int),
      calls_over: row["calls_over"].to(int),
      ms_longest: row["ms_longest"].to(float),
      own: row["own"].toFigures,
      whole: row["whole"].toFigures,
    )
  some(found)
