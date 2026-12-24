## Test names of scripts and plain objects of readings; browser holds frames (`tools/drive/`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options, unittest]

import ../../src/tallier
import ../../src/tallier/[clocks, pages]


type Stage {.pure.} = enum Pick, DrawAll
  ## Define stages of suite.


var TALLY: Tally[Stage]  ## Hold tally of suite; global, as importer holds its own.


proc text(value: JsObject): cstring {.importjs: "JSON.stringify(#)".}
  ## Write plain object as text.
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


suite "Internal: Pages":
  test "stage, count and frame copy nothing, where item of `for` over units copied each one":
    # Found on 2026-12-24 in first form of `left`: stage took 1.55 us with that copy, 0.36 without.
    TALLY.start
    TALLY.frame
    hookCopies()
    for _ in 0..<50:
      TALLY.stage(Stage.Pick): TALLY.stage(Stage.DrawAll): discard
      TALLY.count(Stage.Pick)
      TALLY.frame
    check unhookCopies() == 0
    TALLY.stop


  test "tally that takes times alone leaves routine that copies as it stands":
    let before = textCopy()
    TALLY.start(is_counting = false)
    check textCopy() == before
    TALLY.stop
    TALLY.start
    check textCopy() != before
    TALLY.stop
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
    TALLY.start
    TALLY.frame
    TALLY.stage(Stage.DrawAll): MS_SIMULATED += 2.0
    MS_SIMULATED += 1.0
    TALLY.frame
    let frame = TALLY.reading(Unit.Frame).get.toObject
    check frame["unit"].to(cstring) == "Frame"
    check frame["ms_start"].to(float) == 0.0
    check frame["whole"]["Time"].to(float) == 3.0
    check frame["rows"]["DrawAll"]["own"]["Time"].to(float) == 2.0
    check frame["rows"]["DrawAll"]["ms_longest"].to(float) == 2.0
    check frame["rows"]["Pick"]["calls"].to(int) == 0
    for key in [cstring"act", "task", "ms_browser"]: check not frame.has(key)
    check not frame["whole"].has("Fills")
    check not frame["whole"].has("Elements")
    TALLY.act(Stage.Pick): MS_SIMULATED += 1.0
    check TALLY.reading(Unit.Act).get.toObject["act"].to(cstring) == "Pick"
    let told = TALLY.instrument.toObject
    check told["coverage"].text == cstring(
      """{"Time":"Whole","Copies":"Least","BytesCopied":"Least","Fills":"Absent",""" &
      """"BytesFilled":"Absent","Allocations":"Least","BytesAllocated":"Least",""" &
      """"Elements":"Absent"}""")
    check told["gaps"]["Fills"].text == cstring("""["Target"]""")
    check not told.has("ms_step")  # clock of suite stands still
    TALLY.stop


  test "script goes to frame that it ran in, and named one stands before nameless":
    MS_SIMULATED = 0.0
    TALLY.start
    for _ in 0..3:
      TALLY.frame
      MS_SIMULATED += 100.0
    # Three frames closed: 0 to 100, 100 to 200 and 200 to 300. Fourth stands open.
    check TALLY.taskTook("", 110.0, 60.0)
    check TALLY.taskTook("setTimeout", 112.0, 50.0)  # shorter, and named
    check TALLY.taskTook("click", 170.0, 20.0)  # shorter than one held
    check TALLY.taskTook("", 101.0, 90.0)  # longer, and nameless
    check TALLY.taskTook("frame", 190.0, 60.0)  # runs past end, so closes its frame
    check TALLY.taskTook("", 250.0, 90.0)  # nameless, so cut at end of its frame
    check not TALLY.taskTook("late", 310.0, 5.0)  # its frame is open still
    check TALLY.reading(Unit.Frame, 1).get.task == some(Task(name: "setTimeout", ms: 50.0))
    check TALLY.reading(Unit.Frame, 0).get.task == some(Task(name: "", ms: 50.0))
    check TALLY.reading(Unit.Frame, 2).get.task.isNone
    TALLY.stop


  test "browser's share stops where its frame ends":
    MS_SIMULATED = 0.0
    TALLY.start
    TALLY.frame
    TALLY.stage(Stage.Pick): MS_SIMULATED += 4.0
    MS_SIMULATED += 3.0
    TALLY.browserTook(TALLY.numberFrame, 1.0)  # posted at 1, but stage ran on until 4
    MS_SIMULATED += 3.0
    TALLY.frame
    check TALLY.reading(Unit.Frame).get.ms_browser == some(3.0)
    let number = TALLY.numberFrame
    MS_SIMULATED += 6.0
    TALLY.frame
    MS_SIMULATED += 50.0
    TALLY.browserTook(number, 12.0)  # comes after its frame closed at 16
    check TALLY.reading(Unit.Frame).get.ms_browser == some(4.0)
    TALLY.stop


  test "frame that was skipped gives no reading":
    TALLY.start
    TALLY.frame
    MS_SIMULATED += 60_000.0
    TALLY.skipFrame
    MS_SIMULATED += 5.0
    TALLY.frame
    check TALLY.len(Unit.Frame) == 1
    check TALLY.reading(Unit.Frame).get.whole[Measure.Time] == some(5.0)
    TALLY.stop
