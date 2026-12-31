## Test counts of page, under Node, against values whose size is known.
##   Elements and sizes need document, so browser holds them (`tools/drive/`), and here both counts
##       are absent.

{.experimental: "strictFuncs".}

import std/unittest

import ../../src/tallier/[counters, measures]
import ./works


type
  Point = object
    x, y: float

  Item = object  ## Define value of each shape that Nim holds in another way.
    name: string
    at: Point
    ids: seq[int]
    letters: set[char]
    is_shown: bool
    next: ref Point


var  #  Hold values that copy reads and writes, global so Nim cannot leave copy out.
  ITEMS, ITEMS_TAKEN: seq[Item]
  GRID, GRID_TAKEN: array[262_144, int32]
  POINTS, POINTS_TAKEN: array[300, Point]


proc nameConstructor(): cstring {.importjs: "Float64Array.name + '|' + String(Float64Array)@".}
  ## Name constructor of typed array as page now has it.
proc textCopy(): cstring {.importjs: "String(nimCopy)@".}
  ## Give text of routine that copies, as page now has it.
proc hookOther() {.importjs: """(function () {
  const plain = nimCopy, Plain = Float64Array;
  globalThis.OTHER_SEEN = 0;
  const copy = function (into, source, type) {
    globalThis.OTHER_SEEN += 1;
    return plain(into, source, type);
  };
  const Made = new Proxy(Plain, {construct: function (target, given, asked) {
    globalThis.OTHER_SEEN += 1;
    return Reflect.construct(target, given, asked);
  }});
  nimCopy = copy;
  globalThis.Float64Array = Made;
  globalThis.isOtherWhole = () => nimCopy === copy && globalThis.Float64Array === Made;
  globalThis.unhookOther = () => { nimCopy = plain; globalThis.Float64Array = Plain; };
})()@""".}
  ## Put wrappers of other script on top, which count too, as second import of tallier does.
proc unhookOther() {.importjs: "unhookOther()@".}
  ## Put back what other script found, as it stops.
proc keepPlain() {.importjs: "(globalThis.PLAIN_KEPT = [nimCopy, Float64Array])@".}
  ## Remember routines as page has them before any script wraps them.
proc throwAway() {.
  importjs: "([nimCopy, globalThis.Float64Array] = PLAIN_KEPT)@"
.}
  ## Put those back past each wrapper, as script does that asks nobody.
proc isOtherWhole(): bool {.importjs: "isOtherWhole()@".}
  ## Tell whether wrappers of other script stand on top still.
proc countOther(): int {.importjs: "OTHER_SEEN@".}
  ## Count what other script saw.
proc isArray(): bool {.importjs: "(new Float64Array(2) instanceof Float64Array)@".}
  ## Tell whether typed array still knows its constructor.
proc isConstructorSame(): bool {.importjs: "(new Float64Array(1).constructor === Float64Array)@".}
  ## Tell whether typed array names constructor that its global name reaches.
proc countFrom(): int {.importjs: "Float64Array.from([1, 2, 3]).length@".}
  ## Make typed array by routine of its constructor.
proc viewBytes() {.importjs: "new Float64Array(new ArrayBuffer(64))@".}
  ## View bytes that stand already.
proc viewShared() {.importjs: "new Float64Array(new SharedArrayBuffer(64), 8, 2)@".}
  ## View bytes that workers share.
proc copyView() {.importjs: "new Float64Array(new Float64Array(new ArrayBuffer(64)))@".}
  ## Copy view into typed array of its own.
proc made(): array[16, float] = result[3] = 1.0
  ## Make array of 128 bytes.


keepPlain()



suite "Internal: Counters of page":
  setup:
    let (coverage, gaps) = startCounters()

  teardown:
    stopCounters()


  test "each measure of this target counts under control, and else says why not":
    check coverage[Measure.Time] == Coverage.Whole
    for measure in [Measure.Copies, Measure.BytesCopied, Measure.Allocations]:
      check coverage[measure] == Coverage.Least
      check gaps[measure] == {Gap.Compiler}
    for measure in [
      Measure.Fills, Measure.BytesFilled, Measure.Elements, Measure.SizesRead,
      Measure.TimeLayoutForced,
    ]:
      check coverage[measure] == Coverage.Absent
      check gaps[measure] == {Gap.Target}
    check coverage[Measure.BytesHeld] == Coverage.Absent
    check gaps[Measure.BytesHeld] == {Gap.Engine}


  test "copy counts once with all that it holds, and bytes of each part":
    quietly:
      ITEMS = @[]
      for index in 0..<100:
        ITEMS.add Item(name: "four", ids: @[1, 2, 3], letters: {'a', 'b'}, next: (ref Point)())
    let copied = taken: ITEMS_TAKEN = ITEMS
    check copied[Measure.Copies] == 1.0
    # Four characters, two numbers, three numbers, two members, one flag and one reference.
    check copied[Measure.BytesCopied] == 100.0 * 8.0 * 13.0
    let points = taken: POINTS_TAKEN = POINTS
    check points[Measure.Copies] == 1.0
    check points[Measure.BytesCopied] == 300.0 * 16.0


  test "one copy of grid counts its real length, which count of copies hides":
    let copied = taken: GRID_TAKEN = GRID
    check copied[Measure.Copies] == 1.0
    check copied[Measure.BytesCopied] == 1_048_576.0


  test "typed array counts as allocation, and view of bytes that stand does not":
    let allocated = taken:
      for _ in 0..<10: discard made()
    check allocated[Measure.Allocations] == 10.0
    check allocated[Measure.BytesAllocated] == 1_280.0
    let viewed = taken:
      viewBytes()
      viewShared()  # Found by reviewer on 2026-12-24: counted as 16 bytes allocated.
    check viewed[Measure.Allocations] == 0.0
    let copied = taken: copyView()  # makes view, then array of 64 bytes from it
    check copied[Measure.Allocations] == 1.0
    check copied[Measure.BytesAllocated] == 64.0


  test "typed array is still of its global name while counters run, and name keeps its routines":
    check isArray()
    check countFrom() == 3
    check not isConstructorSame()  # limit that header gives, found by reviewer on 2026-12-24
    stopCounters()
    check isConstructorSame()
    discard startCounters()


  test "each routine stands again once last reader stops, and none before":
    stopCounters()
    let (constructor, copy) = (nameConstructor(), textCopy())
    discard startCounters()
    check textCopy() != copy
    discard startCounters()
    stopCounters()
    check textCopy() != copy
    stopCounters()
    check nameConstructor() == constructor
    check textCopy() == copy
    stopCounters()  # stops once more than it started, which must do nothing
    discard startCounters()
    check textCopy() != copy


  test "other script on page keeps its wrappers, and tallier its counts, whoever stops first":
    # Found by reviewer on 2026-12-24: script that stopped first took away wrappers of other one,
    #   and other one then put wrappers of first back for good.
    stopCounters()
    let (constructor, copy) = (nameConstructor(), textCopy())
    discard startCounters()
    hookOther()
    for _ in 0..<3:
      stopCounters()
      check isOtherWhole()
      let
        seen = countOther()
        missed = taken: POINTS_TAKEN = POINTS
      check countOther() > seen
      check missed[Measure.Copies] == 0.0
      check startCounters().coverage[Measure.Copies] == Coverage.Least
      let copied = taken:
        POINTS_TAKEN = POINTS
        discard made()
      check copied[Measure.Copies] == 1.0
      check copied[Measure.Allocations] == 1.0
    stopCounters()
    unhookOther()
    discard startCounters()
    stopCounters()
    check nameConstructor() == constructor
    check textCopy() == copy
    discard startCounters()


  test "wrapper that other script threw away is put on again, and counts once":
    # Script that loads late brings `nimCopy` of its own, and so throws wrapper of tallier away.
    hookOther()
    stopCounters()  # leaves wrapper below that of other script
    throwAway()
    check startCounters().coverage[Measure.Copies] == Coverage.Least
    let copied = taken:
      POINTS_TAKEN = POINTS
      discard made()
    check copied[Measure.Copies] == 1.0
    check copied[Measure.Allocations] == 1.0


  test "copies in turn each count as outermost one":
    let copied = taken:
      for _ in 0..<7: POINTS_TAKEN = POINTS
    check copied[Measure.Copies] == 7.0
