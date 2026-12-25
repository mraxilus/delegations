## Run command line of knoller, then tell on stderr what each stage of that run cost.
##   It takes options and paths of knoller, and gives output and exit code of knoller.
##     So output still pipes, and report stands apart from it.
##     Exception that ends run ends this program too, with no report.
##   Report gives each stage that ran, in order of `Stage`.
##     Then come rest, which is what no stage holds, and whole run.
##   Columns are these:
##     |----------|---------------------------------------------------------------------|
##     | Column   | Figure                                                              |
##     |----------|---------------------------------------------------------------------|
##     | `time`   | time of clock, in milliseconds                                      |
##     | `cores`  | processor time of knoller over that time                            |
##     | `copies` | values copied, on every thread                                      |
##     | `copied` | bytes of those copies                                               |
##     | `blocks` | blocks asked of allocator, where build counts them                  |
##     |----------|---------------------------------------------------------------------|
##   `cores` stands for one millisecond and more, since shorter stage tells nothing.
##   It tells work from wait: stage that asks compiler reads near 0, as it waits on it.
##     Tallier holds no such figure, so this program reads processor time itself (`msProcessor`).
##   Figure that build cannot take is absent, and stands as `·`, never as 0.
##   Tallier is profiler of this repository, and package here alone (`knoller.nimble`).
##     So program of its own imports it: koch and overseer compile command line with no package.
##   Rejected: option `--tally` of command line. Koch compiles command line, before any restore.
##   Rejected: `-d:nimAllocStats` in configuration of this program.
##     Each thread then raises one counter, so run on four cores takes ×1.5 to ×2.0 of its time
##         (`PROVENANCE.md`, Stages of one run). Caller names flag where it wants blocks.
##   Cost: copies and blocks are least that program makes.
##     Compiler writes some copies inline, and list that grows in place counts no block.
##   Cost: it reads clock of POSIX, so it builds nowhere on Windows, where tallier counts nothing.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, posix, sequtils, strutils, unicode]
import tallier  # Counts of copies need linker, so no import of standard library gives them.
import ../src/knoller/command


const  #  Give report look that tables of knoller have.
  HEADINGS = ["", "time", "cores", "copies", "copied", "blocks"]  ## Name columns, first of stage.
  MEASURES = [Measure.Time, Measure.Copies, Measure.BytesCopied, Measure.Allocations]
    ## List measures of tallier that report shows.
  GAP = 2  ## Count spaces between columns.
  ABSENT = "·"  ## Mark figure build cannot take, as table of findings marks none.
  RULE = "─"  ## Draw line above whole run, as table of findings does.

type  #  Define watcher of run, and one line of its report.
  Watcher = object  ## Define watcher that hands each stage to tallier.
    tally: Tally[Stage]
    ms_busy: array[Stage, float]  ## Hold processor time of every thread, by stage.

  Row = typeof(HEADINGS)  ## Define cells of one line: name, then each figure.


proc msProcessor(): float =
  ## Read processor time that every thread of this program took, in milliseconds.
  ##   `cpuTime` of `std/times` reads thread that asks alone, so fixers read as idle there.
  var time: Timespec
  discard clock_gettime(CLOCK_PROCESS_CPUTIME_ID, time)
  float(time.tv_sec) * 1000 + float(time.tv_nsec) / 1e6


template stage(watcher: var Watcher, name: Stage, body: untyped): untyped =
  ## Run body as stage of tallier, and add processor time that it took.
  let ms_opened = msProcessor()
  try:
    watcher.tally.stage(name): body
  finally: watcher.ms_busy[name] += msProcessor() - ms_opened


func grouped(value: float): string =
  ## Write nearest whole number, with comma between each three digits.
  insertSep($int(round(value)), ',')


func shown(value: Option[float], unit = 1.0, digits = 0): string =
  ## Write figure in unit, or mark that it is absent.
  if value.isNone: ABSENT
  elif digits == 0: grouped(value.get / unit)
  else: formatFloat(value.get / unit, ffDecimal, digits)


func row(name: string, taken: openArray[Option[float]], ms_busy: float): Row =
  ## Write line of one stage, of rest, or of whole run, from figures in order of `MEASURES`.
  let
    (ms, copies, bytes, blocks) = (taken[0], taken[1], taken[2], taken[3])
    cores = if ms.isSome and ms.get >= 1: some(ms_busy / ms.get) else: none(float)
  [
    name,
    ms.shown & (if ms.isSome: " ms" else: ""),
    cores.shown(digits = 1),
    copies.shown,
    bytes.shown(unit = 1e6, digits = 1) & (if bytes.isSome: " MB" else: ""),
    blocks.shown,
  ]


func aligned(rows: openArray[Row]): seq[string] =
  ## Write rows with name on left and each figure on right, as wide as widest cell of column.
  var widths: array[Row.len, int]
  for row in rows:
    for i, cell in row: widths[i] = max(widths[i], cell.runeLen)
  for row in rows:
    var line = row[0].alignLeft(widths[0])
    for i in 1..row.high: line.add ' '.repeat(GAP) & row[i].align(widths[i])
    result.add line


func report(reading: Reading[Stage], ms_busy: array[Stage, float], ms_run: float): seq[string] =
  ## Write table of one run: each stage that ran, rest, then whole run under line.
  var rows = @[HEADINGS]
  for name in Stage:
    if reading.rows[name].calls == 0: continue
    let taken = MEASURES.mapIt(reading.rows[name].own[it])
    rows.add row(toLowerAscii($name), taken, ms_busy[name])
  rows.add row("rest", MEASURES.mapIt(reading.rest(it)), ms_run - ms_busy.foldl(a + b, 0.0))
  rows.add row("run", MEASURES.mapIt(reading.whole[it]), ms_run)
  result = rows.aligned
  result.insert(RULE.repeat(result[0].runeLen), result.high)


proc main(): int =
  ## Run command line of knoller under tallier, and print report where run reached stages.
  var watcher = Watcher()
  watcher.tally.start()
  let ms_opened = msProcessor()
  watcher.tally.run: result = command.main(watcher)
  let ms_run = msProcessor() - ms_opened
  watcher.tally.stop()

  # Leave out report where usage error ended run before its first stage.
  let reading = watcher.tally.reading(Unit.Run)
  if reading.isNone or reading.get.rows[Stage.Read].calls == 0: return
  stderr.write "\n" & reading.get.report(watcher.ms_busy, ms_run).join("\n") & "\n"


when isMainModule:
  quit main()
