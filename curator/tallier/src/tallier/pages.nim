## Measure frames of page, share of browser in each, and longest script that engine reports.
##   `follow` runs loop of animation frames of its own while tally measures, and none while stopped.
##     So page that draws only on demand reads as one that draws in each frame does.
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
##   `toObject` gives reading to script of page as plain object, where absent figure has no key.

{.experimental: "strictFuncs".}

when not defined(js): {.error: "Import `tallier/pages` in program for page alone.".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options]

import ./[clocks, counters, measures, readings, tallies]


const  #  Bound scripts that name frame.
  MS_EVENT_SPAN = 16  ## Ask for events from this span on, lowest that engine allows.
  MS_EVENT_NAMED = 5.0  ## Name handlers from this time on, as long frame lists scripts.
  KINDS_ENTRY = [cstring"longtask", cstring"long-animation-frame", cstring"event"]
    ## List kinds of entry that name script, or time task.


type  #  Define script that waits for its frame, and what loop asks of tally.
  Script* = object  ## Define script whose frame may still be open.
    name*: string
    ms_start*, ms*: float

  Followed* = object  ## Define what loop of frames calls, as `follow` binds it to one tally.
    is_live*: proc(): bool
    frame*: proc()
    skip*: proc()
    number*: proc(): int
    browser_took*: proc(number: int, ms_posted: float)
    script_took*: proc(script: Script): bool



#[ Bindings ]#

proc requestFrame*(handler: proc(ms: float)) {.importjs: "requestAnimationFrame(#)".}
  ## Run handler at next animation frame.
proc initChannel(): JsObject {.importjs: "new MessageChannel()".}
  ## Make channel whose message runs once engine painted.
proc onmessage(port: JsObject, handler: proc(event: JsObject)) {.importjs: "#.onmessage = #".}
  ## Run handler at each message of port.
proc isObservable(kind: cstring): bool {.importjs: """
(typeof PerformanceObserver === 'function' &&
  (PerformanceObserver.supportedEntryTypes || []).includes(#))""".}
  ## Tell whether engine gives entries of that kind.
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
      name: "",
      ms_start: entry.startTime.to(float),
      ms: entry.duration.to(float),
    )
  of "event":
    let ms = entry.processingEnd.to(float) - entry.processingStart.to(float)
    if ms >= MS_EVENT_NAMED:
      result.add Script(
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


proc runLoop*(followed: Followed) =
  ## Close frame at each animation frame while tally lives, for `follow` below.
  var
    waiting: seq[Script]
    number_posted = 0
    ms_posted = 0.0
    is_posted = false
    has_hidden = false
  let
    channel = initChannel()
    observer = observed(proc(script: Script) = waiting.add script)
    hide = proc() = has_hidden = true

  proc step(ms: float) =
    ## Close last frame, open next one, and ask when engine painted it.
    if not followed.is_live():
      if observer != nil: discard observer.disconnect()
      discard channel.port1.close()
      unhearHidden(hide)
      return
    if has_hidden: followed.skip()
    else: followed.frame()
    has_hidden = false
    if waiting.len > 0: quietly:
      var waiting_next: seq[Script]
      for script in waiting:
        if not followed.script_took(script): waiting_next.add script
      waiting = waiting_next
    if not is_posted:
      is_posted = true
      number_posted = followed.number()
      ms_posted = nowMilliseconds()
      discard channel.port2.postMessage(0)
    requestFrame(step)

  channel.port1.onmessage(proc(event: JsObject) =
    is_posted = false
    followed.browser_took(number_posted, ms_posted))
  hearHidden(hide)
  requestFrame(step)


template follow*(tally: untyped) =
  ## Measure each animation frame of page while `tally` measures; call it right after `start`.
  ##   Tally is global of importer, since loop outlives routine that starts it.
  let number_start = tally.countStarts
  runLoop(Followed(
    is_live: proc(): bool = tally.isMeasuring and tally.countStarts == number_start,
    frame: proc() = tally.frame(),
    skip: proc() = tally.skipFrame(),
    number: proc(): int = tally.numberFrame,
    browser_took: proc(number: int, ms_posted: float) = tally.browserTook(number, ms_posted),
    script_took: proc(script: Script): bool =
      tally.taskTook(script.name, script.ms_start, script.ms),
  ))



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
