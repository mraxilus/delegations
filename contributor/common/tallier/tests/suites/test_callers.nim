## Test that each count names routine that asked for it, on both targets.
##   Each routine here ends with work of its own, since compiler makes jump of call that stands
##       last, and routine that jumped stands in no stack.

{.experimental: "strictFuncs".}

import std/[options, strutils, unittest]

import ../../src/tallier/[allocators, counters, measures, readings, routines, tallies]
when not defined(js): import ../../src/tallier/symbols


type
  Stage {.pure.} = enum Work
    ## Define stage of suite.

  Point = object  ## Define value that each target copies by call: with text, so with list on JS.
    x, y: float
    tag: string

  Pool[T] = object  ## Define generic type, whose routines are instances.
    items: seq[T]


const
  BITS_STEP = when defined(js): 1 else: 2  ## Count bits of path that tell one step apart.
  DEPTH_BRANCHES = 14 div BITS_STEP  ## Bound steps, few enough for each to stand in frames read.
  PATHS = 9_000  ## Count paths through them, past two turns in which table grows.


var  #  Hold work of suite, global so compiler cannot leave it out.
  TALLY_SUITE: Tally[Stage]
  POINTS, POINTS_TAKEN: seq[Point]
  POOL_FROM, POOL_INTO: Pool[Point]
  STEPS {.volatile.} = 0  ## Count calls, as work that stands last in each routine.
  HANDLER {.volatile.}: proc()  ## Hold routine with no name, which compiler else puts inline.


proc copyNear() {.noinline.} =
  ## Copy list of points.
  POINTS_TAKEN = POINTS
  inc STEPS


proc `∧`(a, b: Point): Point {.noinline.} =
  ## Join two points; operator, whose sign each target spells its own way.
  result = a
  result.tag = b.tag
  inc STEPS


proc take[T](pool: var Pool[T], other: Pool[T]) {.noinline.} =
  ## Copy one pool into other; generic, so stack names instance.
  pool = other
  inc STEPS


proc copyFar() {.noinline.} =
  ## Copy through each routine above, and through one with no name.
  copyNear()
  copyNear()
  POINTS[0] = POINTS[1] ∧ POINTS[2]
  POOL_INTO.take(POOL_FROM)
  HANDLER = proc() =
    POINTS_TAKEN = POINTS
    inc STEPS
  HANDLER()
  inc STEPS


when not defined(js):
  var
    BLOCK: array[4096, byte]  ## Hold bytes that fill writes.
    SIZE_FILLED {.volatile.} = 1_600  ## Hold size that compiler cannot see.


  proc fillNear() {.noinline.} =
    ## Fill bytes in one call.
    zeroMem(addr BLOCK, SIZE_FILLED)
    inc STEPS


  proc fillFar() {.noinline.} =
    ## Fill through routine above.
    fillNear()
    inc STEPS


proc copyFurther() {.noinline.} =
  ## Copy through routine that copies through others.
  copyFar()
  inc STEPS


proc branchLeft(depth, path: int) {.noinline.}
  ## Copy at end of path of its own through this routine and next one.
proc branchRight(depth, path: int) {.noinline.}
  ## Do same.


template branch(depth, path: int) =
  ## Take next step of path, by name of routine and by line that calls it.
  ##   Page tells stacks apart by names, and compiled program by addresses, so by lines too.
  ##   Calls differ in work after them, else compiler makes one call of both.
  if depth == 0: copyNear()
  elif path mod 4 == 0: branchLeft(depth - 1, path shr BITS_STEP)
  elif path mod 4 == 1: branchRight(depth - 1, path shr BITS_STEP)
  elif path mod 4 == 2:
    branchLeft(depth - 1, path shr BITS_STEP)
    dec STEPS
  else:
    branchRight(depth - 1, path shr BITS_STEP)
    dec STEPS
  inc STEPS


proc branchLeft(depth, path: int) = branch(depth, path)
proc branchRight(depth, path: int) = branch(depth, path)


when not defined(js):
  func toBytes(number, count: int): string =
    ## Write number in so many bytes, lowest first.
    for index in 0..<count: result.add chr((number shr (8 * index)) and 255)


  func fileWith(symbols: openArray[(string, int, int, int)]): string =
    ## Write file of 64 bits as ELF has it, whose symbols have name, kind, start and size.
    var names, table = ""
    for (name, kind, start, size) in symbols:
      table.add names.len.toBytes(4) & kind.toBytes(1) & 0.toBytes(3)
      table.add start.toBytes(8) & size.toBytes(8)
      names.add name & '\0'
    let
      at_names = 64 + table.len
      sections = at_names + names.len
    result = "\x7FELF\2\1" & 0.toBytes(34) & sections.toBytes(8) & 0.toBytes(10)
    result.add 64.toBytes(2) & 2.toBytes(2) & 0.toBytes(2) & table & names
    # Describe table of symbols, which names section 1, and then names themselves.
    for (kind, at, size, link) in [(2, 64, table.len, 1), (3, at_names, names.len, 0)]:
      result.add 0.toBytes(4) & kind.toBytes(4) & 0.toBytes(16)
      result.add at.toBytes(8) & size.toBytes(8) & link.toBytes(4) & 0.toBytes(20)


proc total(callers: seq[Caller]): tuple[count, bytes: int] =
  ## Add up what callers asked for.
  for caller in callers:
    result.count += caller.count
    result.bytes += caller.bytes.get(0)


func find(callers: seq[Caller], name: string): seq[Caller] =
  ## Find callers whose nearest routine has that name.
  for caller in callers:
    if caller.routines.len > 0 and caller.routines[0].name == name: result.add caller


template holdsTotal(measure, measure_bytes: Measure) =
  ## Check that callers sum to what last act took; template, so failed check fails its test.
  let
    whole = TALLY_SUITE.reading(Unit.Act).get.whole
    sum = TALLY_SUITE.callers(measure).get.total
  check some(float(sum.count)) == whole[measure]
  check some(float(sum.bytes)) == whole[measure_bytes]


suite "Internal: Callers":
  setup:
    for index in 0..<20:
      POINTS.add Point(x: float(index), tag: "point " & $index)
      POOL_FROM.items.add POINTS[^1]
    TALLY_SUITE.start(should_trace = true)

  teardown:
    TALLY_SUITE.stop
    POINTS = @[]
    POINTS_TAKEN = @[]  # Else next copy finds room for each text, and allocates none.
    POOL_FROM = Pool[Point]()
    POOL_INTO = Pool[Point]()


  test "each copy names routine that made it, and those that called it":
    TALLY_SUITE.act(Stage.Work): copyFurther()
    TALLY_SUITE.stop
    let callers = TALLY_SUITE.callers(Measure.Copies).get
    holdsTotal(Measure.Copies, Measure.BytesCopied)
    for name in ["copyNear", "∧", "take", ":anonymous"]:
      let found = callers.find(name)
      checkpoint name & " in " & $callers
      check found.len == 1
      check found[0].routines[0].module.endsWith("suites/test_callers")
      check found[0].routines.len == 3
      check found[0].routines[1].name == "copyFar"
      check found[0].routines[2].name == "copyFurther"
      check found[0].bytes.get > 0
    check callers.find("copyNear")[0].count == 2 * callers.find(":anonymous")[0].count
    for index in 1..<callers.len: check callers[index-1].count >= callers[index].count
    check TALLY_SUITE.callers(Measure.BytesCopied) == TALLY_SUITE.callers(Measure.Copies)


  test "work that no wrapper sees, or that nobody asked about, names nobody":
    check TALLY_SUITE.callers(Measure.Time).isNone
    check TALLY_SUITE.callers(Measure.BytesHeld).isNone
    check TALLY_SUITE.callers(Measure.Allocations).isSome ==
      (defined(js) or defined(useMalloc))  # Nim that counts its blocks itself tells no caller.
    TALLY_SUITE.stop
    TALLY_SUITE.start
    TALLY_SUITE.act(Stage.Work): copyFar()
    check TALLY_SUITE.callers(Measure.Copies).isNone
    TALLY_SUITE.stop
    TALLY_SUITE.start(is_counting = false, should_trace = true)
    check TALLY_SUITE.callers(Measure.Copies).isNone


  test "callers stay after stop, and next start forgets them":
    copyNear()
    TALLY_SUITE.stop
    copyNear()
    let callers = TALLY_SUITE.callers(Measure.Copies).get
    check callers.len == 1
    TALLY_SUITE.start(should_trace = true)
    check TALLY_SUITE.callers(Measure.Copies) == some(newSeq[Caller]())


  test "tally names nobody once other one began trace of its own":
    # Found by reviewer on 2026-12-24: it gave callers of other tally as its own.
    var second: Tally[Stage]
    copyNear()
    TALLY_SUITE.stop
    check TALLY_SUITE.callers(Measure.Copies).get.len == 1
    second.start(should_trace = true)
    copyFar()
    second.stop
    check TALLY_SUITE.callers(Measure.Copies).isNone
    check second.callers(Measure.Copies).get.len > 1
    TALLY_SUITE.start(should_trace = true)
    check second.callers(Measure.Copies).isNone


  test "tally that starts beside one that traces adds no caller, and ends no trace":
    var second: Tally[Stage]
    second.start
    second.stop
    second.start(should_trace = true)
    second.stop
    check TALLY_SUITE.callers(Measure.Copies) == some(newSeq[Caller]())
    copyNear()
    check TALLY_SUITE.callers(Measure.Copies).get.find("copyNear").len == 1


  test "list of callers, taken while tally traces, adds none":
    copyNear()
    for _ in 0..<3: discard TALLY_SUITE.callers(Measure.Copies)
    TALLY_SUITE.stop
    let callers = TALLY_SUITE.callers(Measure.Copies).get
    check callers.len == 1 and callers[0].routines[0].name == "copyNear"


  test "trace names each stack, however many there are":
    # Trace held 4,096 stacks at first, and 53% of copies of knoller stood with no name (#1698).
    POINTS.setLen(1)
    TALLY_SUITE.act(Stage.Work):
      for path in 0..<PATHS: branchLeft(DEPTH_BRANCHES, path)
    TALLY_SUITE.stop
    holdsTotal(Measure.Copies, Measure.BytesCopied)

    # Work out from bits of each path which two routines stood behind its copy.
    var paths: array[2, array[2, int]]
    for path in 0..<PATHS:
      let bits = path shr ((DEPTH_BRANCHES - 2) * BITS_STEP)
      inc paths[(bits shr BITS_STEP) and 1][bits and 1]
    let
      callers = TALLY_SUITE.callers(Measure.Copies).get
      total = callers.total.count
      copies = total div PATHS  # Collector of `--mm:refc` copies list by several calls.
    check copies * PATHS == total
    for caller in callers:
      check caller.routines.len == 3 and caller.routines[0].name == "copyNear"
      let
        last = ord(caller.routines[1].name == "branchRight")
        before = ord(caller.routines[2].name == "branchRight")
      check caller.count == paths[last][before] * copies
    TALLY_SUITE.start(should_trace = true)
    check TALLY_SUITE.callers(Measure.Copies) == some(newSeq[Caller]())


  test "fill names its routine where wrapper sees it":
    when defined(js): check TALLY_SUITE.callers(Measure.Fills).isNone
    else:
      for _ in 0..<3: fillFar()
      TALLY_SUITE.stop
      let found = TALLY_SUITE.callers(Measure.Fills).get.find("fillNear")
      check found.len == 1 and found[0].routines[1].name == "fillFar"
      check found[0].count == 3 and found[0].bytes == some(3 * SIZE_FILLED)


  test "allocation names its routine where wrapper sees it":
    if TALLY_SUITE.callers(Measure.Allocations).isNone or defined(js): skip()  # Literal on page.
    else:
      TALLY_SUITE.act(Stage.Work): copyFar()
      TALLY_SUITE.stop
      holdsTotal(Measure.Allocations, Measure.BytesAllocated)
      check TALLY_SUITE.callers(Measure.Allocations).get.find("copyNear").len == 1


suite "Internal: Routines":
  test "caller that asked most stands first, and equal ones stand by name":
    var works: seq[Caller]
    for (name, count) in [("later", 2), ("first", 1), ("often", 1), ("first", 1), ("often", 2)]:
      works.add Caller(routines: @[Routine(name: name)], count: count, bytes: some(8 * count))
    let callers = works.joinCallers
    var names: seq[string]
    for caller in callers: names.add caller.routines[0].name & " " & $caller.count
    check names == @["often 3", "first 2", "later 2"]
    check callers[0].bytes == some(24)


  when not defined(js):
    test "table of file names routine that holds call, up to its last byte":
      # Routines stand at 16 to 32 and 32 to 48, one after other; data stands over both.
      let symbols = fileWith([("later", 2, 32, 16), ("DATA", 1, 0, 64), ("first", 2, 16, 16)])
        .readSymbols
      var names: seq[string]
      for address in [0, 16, 17, 32, 33, 48, 49, 64]:
        names.add symbols.findCaller(uint(address)).get(Symbol(name: "-")).name
      check names == @["-", "-", "first", "first", "later", "later", "-", "-"]


    test "part that was moved away belongs to routine of its own file of C":
      # Two files hold `shared` each, and only one holds `alone`, which other files see.
      let symbols = fileWith([
        ("one.c", 4, 0, 0), ("shared", 2, 16, 8), ("shared.cold", 2, 64, 4),
        ("alone.cold", 2, 72, 4), ("two.c", 4, 0, 0), ("shared", 2, 32, 8),
        ("shared.cold", 2, 80, 4), ("alone", 2, 48, 8),
      ]).readSymbols
      check symbols.len == 6
      var owners: seq[(uint, uint)]
      for index, symbol in symbols:
        owners.add (symbol.start, symbols[symbols.findOwner(index)].start)
      check owners == @[(16'u, 16'u), (32'u, 32'u), (48'u, 48'u), (64'u, 16'u), (72'u, 48'u),
        (80'u, 32'u)]


    test "file of other form, or file cut short, names nobody and raises nothing":
      let file = fileWith([("first", 2, 16, 16)])
      check file.readSymbols.len == 1
      for (at, sign) in [(0, 'x'), (4, '\1'), (5, '\2')]:
        var other = file
        other[at] = sign
        check other.readSymbols.len == 0
      for bound in 0..<file.len: check file[0..<bound].readSymbols.len <= 1


  test "symbol of compiler gives name and module as source spells them":
    # Symbols of Nim 2.4.4, read on 2026-12-24 by `nm` and in emitted script.
    const cases =
      when defined(js): [
        ("copyPoints_u0__names", "copyPoints", "names"),
        ("HEX2B_u0__names", "+", "names"),
        ("HEXE2HEX88HEXA7_u0__names", "∧", "names"),
        ("HEX3Aanonymous_u0__names", ":anonymous", "names"),
        ("copyWrapped_u0__OOZsrcZtallierZcounters95page", "copyWrapped",
          "../src/tallier/counters_page"),
        ("copyHEXCEHEX94_u0__names", "copyΔ", "names"),
        ("work_u0__77y4580kgZ90oo1", "work", "My-Pkg/Zoo1"),
      ]
      else: [
        ("copyPoints_u0__names", "copyPoints", "names"),
        ("copyPoints_u0__names.constprop.0", "copyPoints", "names"),
        ("addInt_u1__stdZprivateZdigitsutils", "addInt", "std/private/digitsutils"),
        ("eqcopy__u3__names", "=copy", "names"),
        ("eqwasMoved__u2__names", "=wasMoved", "names"),
        ("eqeq__u4__names", "==", "names"),
        ("dollar__u1__systemZdollars", "$", "system/dollars"),
        ("colonanonymous__u0__names", ":anonymous", "names"),
        ("XE2X88XA7__u0__names", "∧", "names"),
        ("XE2X88XA7XE2X98X85__u0__names", "∧★", "names"),
        ("poseq__u0__names", "pos=", "names"),
        ("_ZN5names10copyPointsE3int", "copyPoints", "names"),
        ("_ZN5names13copyPoints_u7E3int", "copyPoints", "names"),
        # Found by reviewer on 2026-12-24: each name below read wrong.
        ("starteq__u0__names", "start=", "names"),  # opens with word of `*`
        ("dottedeq__u0__names", "dotted=", "names"),
        ("attributeeq__u0__names", "attribute=", "names"),
        ("copyXCEX94__u0__names", "copyΔ", "names"),
        ("X5BX5Deq__u0__names", "[]=", "names"),
        ("pluseq__u0__names", "+=", "names"),
        ("_ZN5names10XE2X88XA7_E3int", "∧", "names"),
        ("_ZN5names7eqcopy_E3int", "=copy", "names"),
        ("_ZN5names11starteq__u4E3int", "start=", "names"),
        ("_Z20copyPoints_u0__names3int", "copyPoints", "names"),  # C++ backend
        ("_ZN10exceptions33rttiDestroy_u4__systemZexceptionsE7pointer", "rttiDestroy",
          "system/exceptions"),  # holds whole symbol of C inside its own spelling
        ("_Z22XE2X88XA7__u0__algebraRKi", "∧", "algebra"),
        ("work_u0__77y4580kgZ90oo1", "work", "My-Pkg/Zoo1"),
        ("work_u0__x86Zbase64", "work", "x86/base64"),  # digits of name stay digits
      ]
    for (symbol, name, module) in cases:
      check symbol.toRoutine == some(Routine(name: name, module: module))


  test "symbol that no compiler of Nim spelled gives none, however it is cut":
    for symbol in [
      "", "_", "__", "main", "NimMainModule", "nimCopy", "alignedDealloc", "_ZN", "_ZN5", "_ZN9a",
      "a__b", "_u1__b", "a_u__b", "a_ux__b", "__libc_start_main", "_ZN5namesE", "_Z", "_Z3",
      "_Z99a", "_Z4main",
    ]:
      check symbol.toRoutine.isNone


  test "allocator of Nim is known by names of its modules, and number gives order of source":
    for symbol in ["rawAlloc_u0__system", "alloc_u1__system", "requestOsChunks_u0__system",
        "alignedRealloc_u0__system", "deallocShared", "rawNewObj_u3__system"]:
      if not defined(js): check symbol.isAllocator
    for symbol in ["alloc_u0__names", "add_u0__system", "prepareSeqAdd", "main"]:
      check not symbol.isAllocator
    check "gen_u10__names".numberSource == 10 and "gen_u2__names".numberSource == 2
    check "main".numberSource == 0


  test "routine of runtime, hook, and routine of tallier are passed by":
    for (name, module) in [
      ("=copy", "names"), ("add", "system"), ("alloc", "system/alloc"),
      ("copyWrapped", "../src/tallier/counters_page"), ("follow", "tallier/pages"),
      ("arrayConstr", ""), ("raiseException", ""), ("addInt", "std/private/digitsutils"),
      ("addPathComponent", "std/private/miscdollars"),
    ]:
      check not Routine(name: name, module: module).isShown
    for (name, module) in [
      ("copy", "names"), ("sort", "std/algorithm"), ("render", ""), ("work", "my/pages"),
      ("work", "systems"), ("work", "system/physics"),
      ("copyFile", "std/private/osfiles"), ("joinPath", "std/private/ospaths2"),
    ]:
      check Routine(name: name, module: module).isShown
