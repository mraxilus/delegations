## Hold what routines cost machine to counts that were taken before.
##   Importer writes small program of probes (`probes.nim`), and command writes its baseline.
##     Each routine marked `{.apart.}` is one probe, also where it stands in other module.
##     Test then calls `guard`, which counts program again and tells each count that rose.
##   Baseline is module of typed constants, so compiler reads it, and importer needs no package.
##     Cost: test that reads it is compiled again wherever baseline was written again.
##   Count of code of program itself takes no band: same build runs same instructions anywhere.
##     That holds for routine that reads no address, no time and no random number.
##   Work inside allocator of Nim is left out, and calls into it are held in its place.
##     It hangs on each block that program took before, so neighbour moves it.
##       Routine that adds 20 numbers to list read 3,159 instructions alone, and 1,477 beside one.
##     Guard knows it by names of its routines, so gcc may put none of them inline (`inspectApart`).
##       Body put inline has no name, and its work counted as that of program.
##       So list read 2,182 instructions, and 2,720 beside lists of three other kinds (#2266).
##   Copy, comparison and search of memory run in program itself, by `walks_tallier.nim`.
##     So they take no band either, and call that copies more shows in each count of its work.
##     C library would read more or less by place of its text (#2218), and pick code by processor.
##     Cost: these walks take more instructions than library does, so loop beside them weighs less.
##   Other calls into shared library take no band, and bytes there take band for each call.
##     Library picks code by processor, whose registers can pass end of copy by their width.
##       Over 124 calls of 1 to 70,000 bytes, with nine sets of features hidden from C library,
##           bytes moved by up to 128 for each call, whatever its size (2026-12-25).
##       Instructions there moved by up to 95%, so nobody holds them.
##   Three counts tell slow call apart from slow routine: first, middle and dearest call (#1949).
##     One call in ten that does more leaves middle one as it was, and person still feels it.
##     First stands apart, since it can fill what later ones read, and would hide slow later one.
##     They count instructions alone, and in program itself, so they take no band either.
##     Cost: calls must take equal input, else dearest one tells of its input.
##   Build is part of baseline, and count of other build is told as such, and never compared.
##   Compiler of C limits its work over whole file, so new probe can move count of old one.
##     Four flags of guard keep gcc from that.
##       One has it treat routine with one caller as any other, and one has it split no routine.
##       One lets file grow as far as routines put inline take it.
##         Without it, `answerMessage` of overseer read 189,953 instructions, and 211,575 once
##             file of runtime held other types, as gcc then put `realloc` inline (#2017).
##       One has it copy no routine for fixed operands, since it weighs those of all callers.
##     Cost: program that ships keeps limit and copies, so it can hold calls that guard has not.
##     Cost: gcc puts small routines inline in order that hangs on all callers, so neighbour can
##         still move probe that shares some with it: 2 of 240, over 30 generated programs.
##     Cost: two routines that share hook of compiler, as `=sink` of list, can still move by some
##         instructions, and clang takes none of these flags.

{.experimental: "strictFuncs".}

import std/[algorithm, os, sequtils, strutils, tempfiles]

import ./[inspections, routines, traces]


const
  FLAGS_GUARD* = FLAGS_DEFAULT & " --passC:-fkeep-inline-functions --passC:-fno-partial-inlining" &
      " --passC:--param=large-unit-insns=1000000000 --passC:-fno-ipa-cp-clone"
    ## Name flags of build where importer gives none.
    ##   Number lifts what gcc lets one file grow, and no file here comes near it.
  BAND_LIBRARY* = 160
    ## Give bytes by which each call into shared library can move unseen: 128, with margin.
  FLAG_WALKS = " --import:" & quoteShell(currentSourcePath().parentDir / "walks_tallier.nim")
    ## Build program so that it walks its memory by `walks_tallier.nim`, in place of C library.
    ##   Baseline names no flag that holds path of one machine, so its tracer says this.
  TRACER_APART = ", over plain walks of memory, with allocator apart"  ## Close name of tracer.
  WIDTH_LINE = 100  ## Bound line of baseline, as each file here is bound.


type
  Count* {.pure.} = enum  ## Define what guard holds of each routine, with what it calls.
    Calls, Instructions,  # in program itself, with its walks of memory and without allocator
    InstructionsFirst,  # of first call, which can do work that no later one repeats
    InstructionsMiddle, InstructionsMost,  # of middle call and of dearest one, first left out
    BytesRead, BytesWritten,  # in program itself too
    CallsAllocator,  # into allocator of Nim, whose own work hangs on whole program
    CallsLibrary, BytesReadLibrary, BytesWrittenLibrary  # into shared libraries, and there

  CostOf*[C: enum] = object
    ## Define what one routine costs, in counts that its instrument takes.
    ##   Compiled program and page have counts of their own, so neither is compared with other.
    name*: string
      ## Name routine and its module, as `join of shapes`; second one of same name ends with `#2`.
    counts*: array[C, int]
    uncounted*: set[C]  ## Name counts that nobody took here; each reads 0, and says nothing.

  BaselineOf*[C: enum] = object  ## Define counts of one program, with build that gave them.
    nim*, compiler*, flags*, tracer*: string
    costs*: seq[CostOf[C]]

  ChangeOf*[C: enum] = object  ## Define one count that moved.
    name*: string
    count*: C
    before*, after*: int

  VerdictOf*[C: enum] = object  ## Define what comparison found.
    builds*: seq[tuple[part, before, after: string]]
      ## List parts of build that differ; where any does, nothing else was compared.
    dearer*, cheaper*: seq[ChangeOf[C]]
    absent*: seq[string]  ## List routines of baseline that ran no more.
    unknown*: seq[string]  ## List routines that baseline does not hold.
    recounted*: seq[string]
      ## List routines whose `uncounted` differs, so only counts that both took were compared.

  Cost* = CostOf[Count]  ## Define what one compiled routine costs.
  Baseline* = BaselineOf[Count]  ## Define counts of one compiled program.
  Change* = ChangeOf[Count]  ## Define one count of compiled program that moved.
  Verdict* = VerdictOf[Count]  ## Define what comparison of two compiled programs found.



#[ Counts ]#

func splitCalls*(each: seq[int]): tuple[first, middle, most: int] =
  ## Give work of first call, then of middle and of dearest one of all later calls.
  ##   Reached by `guards_page.nim`, whose calls count words.
  ##   Routine that ran once gives its one call for each, since that is dearest one too.
  ##     Rejected: 0, which reads as call with no work, and as rise once routine runs twice.
  ##   Of even number of calls, lower of two middle ones counts, so figure is that of call that ran.
  if each.len == 0: return
  let later = if each.len == 1: each else: each[1..^1].sorted
  (each[0], later[(later.len-1) div 2], later[^1])


func numbered*(titles: var seq[string], routine: Routine): string =
  ## Name routine as baseline does, and remember its name: second one of same name ends with `#2`.
  ##   Reached by `guards_page.nim`.
  let title = routine.name & " of " & (if routine.module.len > 0: routine.module else: "C")
  titles.add title
  let number = titles.count(title)
  title & (if number > 1: "#" & $number else: "")


func toCounts(share: Share): array[Count, int] =
  ## Split what routine cost into part of program itself, of its allocator and of libraries.
  let
    (whole, shared, allocator) = (share.whole, share.shared, share.allocator)
    (first, middle, most) = share.instructions_each.splitCalls
  [
    Calls: share.calls,
    Instructions: whole.instructions - shared.instructions - allocator.instructions,
    InstructionsFirst: first,
    InstructionsMiddle: middle,
    InstructionsMost: most,
    BytesRead: whole.bytes_read - shared.bytes_read - allocator.bytes_read,
    BytesWritten: whole.bytes_written - shared.bytes_written - allocator.bytes_written,
    CallsAllocator: share.calls_allocator,
    CallsLibrary: share.calls_shared,
    BytesReadLibrary: shared.bytes_read,
    BytesWrittenLibrary: shared.bytes_written,
  ]


proc inspectApart*(program, flags: string): Inspection =
  ## Inspect program that walks its memory itself, and whose allocator stands apart.
  ##   Header of C does second one (`routines.nim`), and reaches C file of runtime alone.
  ##     Nim takes options of one module by its name, as `system` here.
  ##     Cost: project that gives `system.always` itself is counted without that.
  ##   Reached by `test_guards.nim`, which holds counts of guard beside whole ones.
  let (header, path) = createTempFile("tallier_allocator_", ".h")
  defer: removeFile(path)
  header.write HEADER_ALLOCATOR
  header.close
  let option = "-include " & quoteShell(path)  # Nim hands it to shell once more.
  inspect(program, flags = flags & FLAG_WALKS & " --system.always:" & quoteShell(option))


proc takeBaseline*(program: string, flags = FLAGS_GUARD): Baseline =
  ## Count each routine that is marked `{.apart.}`, and name build that gave counts.
  ##   Others stand out, since compiler decides which of them it puts inline.
  ##   Raises where guard would hold less than its reader thinks: no mark, marked routine that never
  ##       ran, second thread, or program that failed.
  let
    inspection = program.inspectApart(flags)
    build = inspection.build
  if inspection.code_exit != 0:
    raise newException(OSError, "Program must end with no error; got exit `" &
      $inspection.code_exit & "` with:\n" & inspection.output)
  if inspection.has_other_stack:
    raise newException(ValueError, "Program must run on one thread, since counts of two mix.")
  result = Baseline(
    nim: build.nim, compiler: build.compiler, flags: flags, tracer: build.tracer & TRACER_APART)

  # Take marked routines in order of their source, so number of overload stays.
  var titles: seq[string]
  let marked = inspection.routines.filterIt(it.is_apart).sortedByIt(
    (it.routine.module, it.routine.name, it.symbol.numberSource, it.symbol))
  for inspected in marked:
    let name = titles.numbered(inspected.routine)
    if inspected.share.calls == 0:
      raise newException(ValueError, "Marked routine must run; got none for `" & name & "`.")
    result.costs.add Cost(name: name, counts: inspected.share.toCounts)
  if result.costs.len == 0:
    raise newException(ValueError, "Program must mark routine with `{.apart.}`; got none in `" &
      program & "`.")



#[ Comparison ]#

func isOfCall*(count: Count): bool = count in InstructionsFirst..InstructionsMost
  ## Tell whether count is that of one call: first, middle or dearest one.


func compare*[C: enum](
  before, after: BaselineOf[C], band_library = BAND_LIBRARY
): VerdictOf[C] =
  ## Tell what moved between two counts of one program.
  ##   Bytes in library are told only past their band, up or down; each other count takes none.
  ##   Routine that ran once in both is told by its whole count, and not by its one call again.
  mixin isOfCall  # Page has routine of its own, for counts of its own.
  for (part, old, new) in [
    ("nim", before.nim, after.nim), ("compiler", before.compiler, after.compiler),
    ("flags", before.flags, after.flags), ("tracer", before.tracer, after.tracer),
  ]:
    if old != new: result.builds.add (part, old, new)
  if result.builds.len > 0: return
  for new in after.costs:
    var is_known = false
    for old in before.costs:
      if old.name != new.name: continue
      is_known = true
      if old.uncounted != new.uncounted: result.recounted.add new.name
      for count in {C.low..C.high} - old.uncounted - new.uncounted:
        let
          change = ChangeOf[C](
            name: new.name, count: count, before: old.counts[count], after: new.counts[count])
          band =
            when C is Count:
              if count <= CallsLibrary: 0
              else: band_library * max(old.counts[CallsLibrary], new.counts[CallsLibrary])
            else: 0
        if count.isOfCall and old.counts[C.Calls] == 1 and new.counts[C.Calls] == 1: continue
        if change.after > change.before + band: result.dearer.add change
        elif change.after < change.before - band: result.cheaper.add change
    if not is_known: result.unknown.add new.name
  for old in before.costs:
    if not after.costs.anyIt(it.name == old.name): result.absent.add old.name


func findings*[C: enum](verdict: VerdictOf[C]): seq[string] =
  ## Write each thing that fails guard as line for person who works on code; none where it holds.
  ##   Count that fell is no finding, so read `cheaper` and write baseline again where it is meant.
  for (part, before, after) in verdict.builds: result.add(
    "Baseline is of other build, so write it again; got " & part & " `" & after & "` for `" &
      before & "`.")
  for change in verdict.dearer: result.add(
    "`" & change.name & "` got dearer in " & $change.count & "; got `" & $change.after & "` for `" &
      $change.before & "`.")
  for name in verdict.absent: result.add "`" & name & "` ran no more; baseline holds it."
  for name in verdict.unknown: result.add "`" & name & "` is new; baseline holds no count of it."
  for name in verdict.recounted:
    result.add "`" & name & "` takes other counts than its baseline, so write that again."


proc guard*(program: string, baseline: Baseline, band_library = BAND_LIBRARY): Verdict =
  ## Count program again with flags of baseline, and tell what moved.
  compare(baseline, takeBaseline(program, baseline.flags), band_library)



#[ File ]#

func splitSigns(text: string): seq[string] =
  ## Split text into signs, each as literal of Nim spells it.
  ##   Bytes that go on sign stay with it, up to four that UTF-8 gives one.
  ##     So text that is no UTF-8 breaks too, and keeps each of its bytes.
  for sign in text:
    if (ord(sign) and 0xc0) == 0x80 and result.len > 0 and result[^1].len < 4: result[^1].add sign
    elif sign in {'"', '\\'}: result.add "\\" & sign
    elif sign < ' ': result.add "\\x" & ord(sign).toHex(2)
    else: result.add $sign


func quoted(text, opening, closing, margin: string): string =
  ## Write text as literal of Nim, between what its first line and its last one hold beside it.
  ##   Text breaks after space, so reader finds each flag whole, over as many lines as it needs.
  ##     Word that no line holds breaks inside, since each line of file is bound.
  ##   Line is bound by its bytes, which are never fewer than its signs.
  const joining = "\" &"
  let
    width = WIDTH_LINE - max(joining.len, 1 + closing.len)  # Of line before sign that ends text.
    words = text.split(' ')
  var line = opening & "\""
  template breakLine() =
    ## Close line, and open next one.
    result.add line & joining & "\n"
    line = margin & "\""
  for index, word in words:
    let
      signs = (word & (if index < words.high: " " else: "")).splitSigns
      is_empty = line.len == margin.len + 1  # First line can hold less than next one would.
    if line.len + signs.join.len > width and not is_empty: breakLine()
    for sign in signs:
      if line.len + sign.len > width: breakLine()
      line.add sign
  result.add line & "\"" & closing


func filled(parts: openArray[string], margin: string): string =
  ## Write parts one after other, over as many lines as width of file asks for.
  var line = margin
  for part in parts:
    if line.len + part.len > WIDTH_LINE and line.len > margin.len:
      result.add line.strip(leading = false) & "\n"
      line = margin
    line.add part & " "
  result.add line.strip(leading = false) & "\n"


func toModuleOf*[C: enum](baseline: BaselineOf[C]; program, guards, ending: string): string =
  ## Write baseline as module of Nim, which holds it as `COSTS`.
  ##   Module imports that one of guard, whose types close with that ending.
  ##   Nim reads `BASELINE` and `Baseline` as one name, so constant takes other word.
  ##   Reached by `guards_page.nim`.
  const margin = "      "  # Of what stands inside cost.
  result = "## Hold what routines of `" & program.extractFilename & """` cost machine.
##   `tools/guard.nim` of tallier wrote it, so edit nothing here.
##     Write it again where change is meant, or where compiler or tracer moved.

{.experimental: "strictFuncs".}

import tallier/""" & guards & """



const COSTS* = Baseline""" & ending & """(  ## Hold build, then each routine.
"""
  for (part, text) in [
    ("nim", baseline.nim), ("compiler", baseline.compiler), ("flags", baseline.flags),
    ("tracer", baseline.tracer),
  ]:
    result.add text.quoted("  " & part & ": ", ",", "    ") & "\n"
  result.add "  costs: @[\n"
  for cost in baseline.costs:
    result.add cost.name.quoted("    Cost" & ending & "(name: ", ", counts: [", margin) & "\n"
    var counts: seq[string]
    for count in C: counts.add $count & ": " & insertSep($cost.counts[count], '_') & ","
    result.add counts.filled(margin) & "    ]"
    let uncounted = if cost.uncounted == {}: "" else: ", uncounted: " & $cost.uncounted
    if uncounted.len <= WIDTH_LINE - "    ]),".len: result.add uncounted & "),\n"
    else: result.add ", uncounted: {\n" &
        cost.uncounted.toSeq.mapIt($it & ",").filled(margin) & "    }),\n"
  result.add "  ],\n)\n"


func toModule*(baseline: Baseline, program: string): string =
  ## Write baseline of compiled program as module of Nim.
  baseline.toModuleOf(program, "guards", "")
