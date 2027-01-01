## Test names of scripts and plain objects of readings; browser holds frames (`tools/drive/`).

{.experimental: "strictFuncs".}

import std/[jsffi, options, random, unittest]

import ../../src/tallier
import ../../src/tallier/[clocks, pages, routines, stacks_page, tallies]


type Stage {.pure.} = enum Pick, DrawAll
  ## Define stages of suite.


const
  FRAMES_TIED = 200  ## Count frames that open in same step of clock as task that draws them.
  STARTS_SEARCHING = 4  ## Count starts that search for step of clock, as `STARTS_STEP` bounds them.


var
  TALLY_SUITE: Tally[Stage]  ## Hold tally of suite; global, as importer holds its own.
  LIST_FROM = @[1, 2, 3]  ## Hold list that copy reads.
  LIST_INTO: seq[int]


proc text(value: JsObject): cstring {.importjs: "JSON.stringify(#)".}
  ## Write plain object as text.
proc passed(value: JsObject): JsObject {.importjs: "structuredClone(#)".}
  ## Copy object as message between worker and page does.
proc has(value: JsObject, key: cstring): bool {.importjs: "(#).hasOwnProperty(#)".}
  ## Tell whether object holds key.


proc textCopy(): cstring {.importjs: "String(nimCopy)@".}
  ## Give text of routine that copies, as page now has it.
proc hookCopies() {.importjs: """(function () {
  var plain = nimCopy;
  globalThis.COPIES_SEEN = 0;
  globalThis.unhookCopies = function () { nimCopy = plain; };
  nimCopy = function (into, source, type) {
    globalThis.COPIES_SEEN += 1;
    return plain(into, source, type);
  };
})()@""".}
  ## Count each copy from outside, those that tallier hides from its own counts too.
proc unhookCopies(): int {.importjs: "(unhookCopies(), COPIES_SEEN)@".}
  ## Put routine back that stood there, and get copies seen.


proc errorSettings(): cstring {.importjs: """
(Object.keys(Object.getOwnPropertyDescriptors(Error)).join() + Error.stackTraceLimit +
  Error.prepareStackTrace)@""".}
  ## Write what page holds for its errors, and which of it stands at all.
proc lockLimit(is_locked: bool) {.importjs:
  "Object.defineProperty(Error, 'stackTraceLimit', {writable: !#})".}
  ## Lock count of frames, as page does that freezes `Error`.
proc lockReader(is_locked: bool) {.importjs: """
(# ? Object.defineProperty(Error, 'prepareStackTrace', {
  value: function (error, frames) { return 'text of page'; }, writable: false, configurable: true,
}) : delete Error.prepareStackTrace)""".}
  ## Lock routine that reads frames, to one that gives text of its own, or take it away.
proc ownSettings() {.importjs: """
(Error.stackTraceLimit = 7, Error.prepareStackTrace = function (error, frames) { return frames; })@
""".}
  ## Give page count of frames of its own, and routine that reads them.


proc closeFrame(tally: var Tally[Stage]) = tally.frame
  ## Close frame, as handler of importer does.


const CLOSE_FRAME: proc(tally: var Tally[Stage]) {.gcsafe, nimcall, raises: [], tags: [].} =
    closeFrame
  ## Hold compiler to that `frame` is safe for thread, and tells no effect, on page too.
  ##   Found by reviewer on 2026-12-25: `frame` took both from routine that page gave.


proc copyTraced() {.noinline.} = LIST_INTO = LIST_FROM
  ## Copy one list.
proc makeTraced(): array[16, float] {.noinline.} = result[3] = 1.0
  ## Make typed array of 128 bytes.


suite "Internal: Pages":
  test "stage, count and frame copy nothing, where item of `for` over units copied each one":
    # Found on 2026-12-24 in first form of `left`: stage took 1.55 us with that copy, 0.36 without.
    TALLY_SUITE.start
    TALLY_SUITE.frame
    hookCopies()
    for _ in 0..<50:
      TALLY_SUITE.stage(Stage.Pick): TALLY_SUITE.stage(Stage.DrawAll): discard
      TALLY_SUITE.count(Stage.Pick)
      TALLY_SUITE.frame
    check unhookCopies() == 0
    TALLY_SUITE.stop


  test "start copies no list, however many readings importer keeps":
    # Found by `curator/teacher` on 2026-12-31: press that started tally copied 542,879 values.
    # First starts of tally also search for step of clock, and keep it, so they are held apart.
    proc countCopies(tally: var Tally[Stage], rows: int): int =
      ## Start tally that keeps so many frames, and give what that copied.
      tally.keep(Unit.Frame, rows = rows)
      hookCopies()
      tally.start(is_counting = false)
      result = unhookCopies()
      tally.stop

    var
      kept: Tally[Stage]
      first, later: seq[int]
    for _ in 1..STARTS_SEARCHING: discard kept.countCopies(1)
    for rows in [1, 500, 500, 2]:
      var fresh: Tally[Stage]
      first.add fresh.countCopies(rows)
      later.add kept.countCopies(rows)
    check first.min == first.max
    check later.min == later.max


  test "tally that takes times alone leaves routine that copies as it stands":
    let before = textCopy()
    TALLY_SUITE.start(is_counting = false)
    check textCopy() == before
    TALLY_SUITE.stop
    TALLY_SUITE.start
    check textCopy() != before
    TALLY_SUITE.stop
    check textCopy() == before


  test "script takes name of what invoked it":
    # Forms that Chromium 153 gave to pga_visualiser, and those of `test_pages` of drive.
    check nameScript("CANVAS#gl.onpointerdown", "event-listener", "self") == "CANVAS#gl pointerdown"
    check nameScript("#document.onclick", "event-listener", "self") == "#document click"
    check nameScript("TimerHandler:setTimeout", "user-callback", "self") == "setTimeout"
    check nameScript("FrameRequestCallback", "user-callback", "self") == "FrameRequestCallback"
    check nameScript("https://a.b/c.js", "classic-script", "self") == "classic-script"
    check nameScript("DIV.onclick", "event-listener", "ancestor") == "ancestor DIV click"
    check nameScript("", "event-listener", "") == "event-listener"


  test "plain object spells each key as form does, and drops what is absent":
    MS_SIMULATED = 0.0
    TALLY_SUITE.start
    TALLY_SUITE.frame
    TALLY_SUITE.stage(Stage.DrawAll): MS_SIMULATED += 2.0
    MS_SIMULATED += 1.0
    TALLY_SUITE.frame
    let frame = TALLY_SUITE.reading(Unit.Frame).get.toObject
    check frame["unit"].to(cstring) == "Frame"
    check frame["ms_start"].to(float) == 0.0
    check frame["whole"]["Time"].to(float) == 3.0
    check frame["rows"]["DrawAll"]["own"]["Time"].to(float) == 2.0
    check frame["rows"]["DrawAll"]["ms_longest"].to(float) == 2.0
    check frame["rows"]["Pick"]["calls"].to(int) == 0
    for key in [cstring"act", "task", "ms_browser"]: check not frame.has(key)
    check not frame["whole"].has("Fills")
    check not frame["whole"].has("Elements")
    TALLY_SUITE.act(Stage.Pick): MS_SIMULATED += 1.0
    check TALLY_SUITE.reading(Unit.Act).get.toObject["act"].to(cstring) == "Pick"
    let told = TALLY_SUITE.instrument.toObject
    check told["coverage"].text == cstring(
      """{"Time":"Whole","TimeProcessor":"Absent","Copies":"Least","BytesCopied":"Least",""" &
      """"Fills":"Absent","BytesFilled":"Absent","Allocations":"Least",""" &
      """"BytesAllocated":"Least","BytesHeld":"Absent","Elements":"Absent",""" &
      """"SizesRead":"Absent","TimeLayoutForced":"Absent"}""")
    check told["unseen"].text == cstring(  # Node reports neither long tasks nor scripts.
      """["Painting","Collection","Literals","Host","Tasks","Scripts"]""")
    check told["gaps"]["Fills"].text == cstring("""["Target"]""")
    check not told.has("ms_step")  # clock of suite stands still
    TALLY_SUITE.stop


  test "reading passes as message, and comes out as it went in":
    TALLY_SUITE.start
    TALLY_SUITE.hear(has_tasks = true, has_scripts = true)
    TALLY_SUITE.frame
    TALLY_SUITE.act(Stage.DrawAll): MS_SIMULATED += 3.0
    TALLY_SUITE.count(Stage.Pick, 4)
    TALLY_SUITE.browserTook(TALLY_SUITE.numberFrame, MS_SIMULATED - 1.0)
    TALLY_SUITE.frame
    TALLY_SUITE.taskTook(Source.Event, "click", TALLY_SUITE.reading(Unit.Frame).get.ms_start, 2.0)
    for unit in [Unit.Frame, Unit.Act]:
      let reading = TALLY_SUITE.reading(unit).get
      check reading.toObject.passed.toReading(Stage) == some(reading)
    let strange = TALLY_SUITE.reading(Unit.Frame).get.toObject
    strange["unit"] = cstring"Year"
    check strange.toReading(Stage).isNone
    TALLY_SUITE.stop


  test "script goes to frame that it ran in, and named one stands before nameless":
    MS_SIMULATED = 0.0
    TALLY_SUITE.start
    TALLY_SUITE.hear(has_tasks = true, has_scripts = true)
    for _ in 0..3:
      TALLY_SUITE.frame
      MS_SIMULATED += 100.0

    proc took(source: Source; name: string; ms_start, ms: float) =
      ## Report script.
      TALLY_SUITE.taskTook(source, name, ms_start, ms)

    # Three frames closed: 0 to 100, 100 to 200 and 200 to 300. Fourth stands open.
    took(Source.LongTask, "", 110.0, 60.0)
    took(Source.Script, "setTimeout", 112.0, 50.0)  # shorter, and named
    took(Source.Event, "click", 170.0, 20.0)  # shorter than one held
    took(Source.LongTask, "", 101.0, 5.0)
    took(Source.Script, "frame", 190.0, 60.0)  # runs past end, so closes its frame
    took(Source.LongTask, "", 250.0, 90.0)  # cut at end of its frame
    took(Source.Script, "late", 310.0, 5.0)  # its frame is open still, so nobody can tell it
    let (middle, last) = (
      TALLY_SUITE.reading(Unit.Frame, 1).get, TALLY_SUITE.reading(Unit.Frame, 0).get
    )
    check middle.task == some(Task(name: "setTimeout", ms: 50.0))
    check middle.ms_tasks == some(65.0)
    check middle.ms_scripts == some(50.0)  # event ran as script too, so it adds to neither
    check last.task == some(Task(name: "", ms: 50.0))
    check last.ms_tasks == some(50.0) and last.ms_scripts == some(0.0)
    check TALLY_SUITE.reading(Unit.Frame, 2).get.task.isNone
    check TALLY_SUITE.reading(Unit.Frame, 2).get.ms_tasks == some(0.0)  # heard, and none came
    TALLY_SUITE.stop


  test "task that draws frame stands in no frame, though both read same step of clock":
    # Found by pga_visualiser on 2026-12-25 (#1752): it counted 70 ms beside stage of 70 ms.
    #   Steps of 0.1 ms give sums that miss each other by last bit, as clock of Chromium does.
    randomize(3)
    TALLY_SUITE.start
    TALLY_SUITE.hear(has_tasks = true, has_scripts = true)
    MS_SIMULATED = 1000.3
    var starts: seq[float]
    for _ in 0..<FRAMES_TIED:
      starts.add MS_SIMULATED
      TALLY_SUITE.frame
      MS_SIMULATED += 0.1 * float(rand(600..900))
    TALLY_SUITE.frame

    # Script that engine names ran once frame opened, and so did event.
    for index, ms_start in starts:
      TALLY_SUITE.taskTook(Source.LongTask, "", ms_start, 55.0)
      let source = if index mod 2 == 0: Source.Script else: Source.Event
      TALLY_SUITE.taskTook(source, "drawn", ms_start, 54.0)
    for age in 0..<FRAMES_TIED:
      let reading = TALLY_SUITE.reading(Unit.Frame, age).get
      check reading.ms_tasks == some(0.0)
      check reading.ms_scripts == some(if reading.number mod 2 == 0: 54.0 else: 0.0)
      check reading.task == some(Task(name: "drawn", ms: 54.0))

    # Other tasks count: one that starts least step of any engine later, and part before frame.
    TALLY_SUITE.taskTook(Source.LongTask, "", starts[^1] + 0.005, 51.0)
    check TALLY_SUITE.reading(Unit.Frame).get.ms_tasks == some(51.0)
    for (ms_before, ms_told) in [(4.0, 0.0), (6.0, 6.0)]:
      TALLY_SUITE.taskTook(Source.LongTask, "", starts[^2] - ms_before, 55.0)
      check abs(TALLY_SUITE.reading(Unit.Frame, 2).get.ms_tasks.get - ms_told) < 0.01
    TALLY_SUITE.stop


  test "tally runs routine of page as each frame opens, and once more as it stops":
    var count = 0
    TALLY_SUITE.start
    TALLY_SUITE.hearFrames(proc() = inc count)
    for _ in 0..<3: CLOSE_FRAME(TALLY_SUITE)
    TALLY_SUITE.skipFrame
    check count == 4
    TALLY_SUITE.stop
    check count == 5
    TALLY_SUITE.stop
    TALLY_SUITE.start
    TALLY_SUITE.frame
    check count == 5
    TALLY_SUITE.stop


  test "frame that nobody heard scripts of holds no sum, and never 0":
    for (has_tasks, has_scripts) in [(false, false), (true, false), (false, true)]:
      TALLY_SUITE.start
      TALLY_SUITE.hear(has_tasks, has_scripts)
      for _ in 0..1: TALLY_SUITE.frame
      let reading = TALLY_SUITE.reading(Unit.Frame).get
      check reading.ms_tasks == (if has_tasks: some(0.0) else: none(float))
      check reading.ms_scripts == (if has_scripts: some(0.0) else: none(float))
      TALLY_SUITE.stop


  test "what follow heard lasts until next start, which nobody follows yet":
    # Found by reviewer on 2026-12-24: tally that nobody followed again claimed 0 ms of scripts.
    TALLY_SUITE.start
    TALLY_SUITE.hear(has_tasks = true, has_scripts = true)
    TALLY_SUITE.stop
    TALLY_SUITE.start
    for _ in 0..1: TALLY_SUITE.frame
    check TALLY_SUITE.reading(Unit.Frame).get.ms_tasks.isNone
    check TALLY_SUITE.reading(Unit.Frame).get.ms_scripts.isNone
    TALLY_SUITE.stop


  test "browser's share stops where its frame ends":
    MS_SIMULATED = 0.0
    TALLY_SUITE.start
    TALLY_SUITE.frame
    TALLY_SUITE.stage(Stage.Pick): MS_SIMULATED += 4.0
    MS_SIMULATED += 3.0
    TALLY_SUITE.browserTook(TALLY_SUITE.numberFrame, 1.0)  # posted at 1, but stage ran on until 4
    MS_SIMULATED += 3.0
    TALLY_SUITE.frame
    check TALLY_SUITE.reading(Unit.Frame).get.ms_browser == some(3.0)
    let number = TALLY_SUITE.numberFrame
    MS_SIMULATED += 6.0
    TALLY_SUITE.frame
    MS_SIMULATED += 50.0
    TALLY_SUITE.browserTook(number, 12.0)  # comes after its frame closed at 16
    check TALLY_SUITE.reading(Unit.Frame).get.ms_browser == some(4.0)

    # Found by reviewer on 2026-12-24: stage after posting stood in late share too, 20 of 20 ms.
    let (number_late, ms_posted) = (TALLY_SUITE.numberFrame, MS_SIMULATED)
    TALLY_SUITE.stage(Stage.DrawAll): MS_SIMULATED += 20.0
    MS_SIMULATED += 3.0
    TALLY_SUITE.frame
    TALLY_SUITE.stage(Stage.Pick): MS_SIMULATED += 1.0  # belongs to next frame, so changes nothing
    TALLY_SUITE.browserTook(number_late, ms_posted)
    let late = TALLY_SUITE.reading(Unit.Frame).get
    check late.rows[Stage.DrawAll].own[Measure.Time] == some(20.0)
    check late.ms_browser == some(3.0)
    TALLY_SUITE.stop


  test "browser's share starts where its frame does, though its message was posted before":
    # Found by reviewer on 2026-12-24: frame of 16 ms held share of 3,991 ms, after page was hidden.
    for is_late in [false, true]:
      MS_SIMULATED = 0.0
      TALLY_SUITE.start
      TALLY_SUITE.frame
      let number = TALLY_SUITE.numberFrame
      MS_SIMULATED += 4000.0
      TALLY_SUITE.skipFrame
      MS_SIMULATED += 10.0
      if not is_late: TALLY_SUITE.browserTook(number, 9.0)
      MS_SIMULATED += 6.0
      TALLY_SUITE.frame
      if is_late: TALLY_SUITE.browserTook(number, 9.0)
      let reading = TALLY_SUITE.reading(Unit.Frame).get
      check reading.whole[Measure.Time] == some(16.0)
      check reading.ms_browser == some(if is_late: 16.0 else: 10.0)
      TALLY_SUITE.stop


  test "frame that was skipped gives no reading":
    TALLY_SUITE.start
    TALLY_SUITE.frame
    MS_SIMULATED += 60_000.0
    TALLY_SUITE.skipFrame
    MS_SIMULATED += 5.0
    TALLY_SUITE.frame
    check TALLY_SUITE.len(Unit.Frame) == 1
    check TALLY_SUITE.reading(Unit.Frame).get.whole[Measure.Time] == some(5.0)
    TALLY_SUITE.leaveFrameOut  # page hid, and next frame closes this one as ever
    for count_kept in [1, 2]:
      MS_SIMULATED += 7.0
      TALLY_SUITE.frame
      check TALLY_SUITE.len(Unit.Frame) == count_kept
    TALLY_SUITE.leaveFrameOut
    TALLY_SUITE.stop
    TALLY_SUITE.start  # first frame forgets it
    for _ in 0..1: TALLY_SUITE.frame
    check TALLY_SUITE.len(Unit.Frame) == 1
    TALLY_SUITE.stop


  test "line of stack names its routine, as each engine writes it":
    for (line, symbol) in [
      ("copyPoints_u0__names", "copyPoints_u0__names"),  # Chromium 159, name alone
      ("get offsetWidth", "offsetWidth"),
      ("Panel.render", "render"),
      ("[Symbol.iterator]", "[Symbol.iterator]"),  # Found by reviewer: read as `iterator]`.
      ("get Panel.[Symbol.iterator]", "[Symbol.iterator]"),
      ("", ""),
      ("copyPoints_u0__names@http://a.b/c.js:12:3", "copyPoints_u0__names"),  # Firefox, documented
      ("draw/render@http://a.b/c.js:12:3", "render"),
      ("draw/<@http://a.b/c.js:12:3", ""),
      ("@http://a.b/c.js:12:3", ""),
    ]:
      check line.readSymbol == symbol


  test "trace leaves page as it found it, and page that locks its errors gets no wrong name":
    # Found by reviewer on 2026-12-24: locked page got parts of file names for routines, or raised.
    proc copyCounted(is_named: bool) =
      let before = errorSettings()
      TALLY_SUITE.start(should_trace = true)
      TALLY_SUITE.act(Stage.Pick): copyTraced()
      TALLY_SUITE.stop
      check errorSettings() == before
      check TALLY_SUITE.reading(Unit.Act).get.whole[Measure.Copies] == some(1.0)
      let callers = TALLY_SUITE.callers(Measure.Copies).get
      check callers.len == 1 and callers[0].count == 1
      if is_named: check callers[0].routines[0].name == "copyTraced"
      else: check callers[0].routines.len == 0
    copyCounted(is_named = true)
    ownSettings()
    copyCounted(is_named = true)
    lockReader(is_locked = true)
    copyCounted(is_named = false)
    lockLimit(is_locked = true)
    copyCounted(is_named = false)
    lockReader(is_locked = false)
    copyCounted(is_named = true)
    lockLimit(is_locked = false)


  test "typed array names routine that made it, with its bytes":
    TALLY_SUITE.start(should_trace = true)
    check makeTraced()[3] == 1.0
    TALLY_SUITE.stop
    let callers = TALLY_SUITE.callers(Measure.Allocations).get
    check callers.len == 1 and callers[0].routines[0].name == "makeTraced"
    check callers[0].bytes == some(128)


  test "caller reaches panel as plain object":
    let caller = Caller(
      routines: @[Routine(name: "∧", module: "algebra"), Routine(name: "render")],
      count: 3,
      bytes: some(24),
    )
    check caller.toObject.text == cstring(
      """{"count":3,"bytes":24,"routines":[{"name":"∧","module":"algebra"},""" &
      """{"name":"render","module":""}]}""")
    check not Caller(count: 1).toObject.has("bytes")
