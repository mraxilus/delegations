## Hold `tools/tally.nim`: it runs command line whole, and reports what each stage of run cost.
##   One command builds it from this source, then drives it (Article IX.6).
##   Build counts blocks too (`-d:nimAllocStats`), so each column of report stands.
##   Suite reads counts and never time, since counts of one run repeat on any machine (VII.10).
##     So neither `time` nor `cores` is held here.

{.experimental: "strictFuncs".}

import std/[os, osproc, sequtils, streams, strutils, tempfiles, unittest]
import ./folders


const  #  Give files that run reads, and columns of its report.
  NIM = getCurrentCompilerExe()  ## Locate compiler that builds suite, at pin.
  TOOL = currentSourcePath().parentDir.parentDir.parentDir / "tools" / "tally.nim"
  FILES = [
    ("p/p.nimble", "version = \"0.1.0\"\n"),
    ("p/a.nim", "{.experimental: \"strictFuncs\".}\n\nlet A = 1+2  ## Add.\n"),
    ("p/b.nim", "{.experimental: \"strictFuncs\".}\n\nlet B = 3  ## Keep.\n"),
  ]
    ## Lay out package with one change due.
  STAGES = ["read", "conversions", "pins", "renames", "fixers", "write"]
    ## Name each stage that run of fast rules takes, in order of run.
  COLUMN_COPIES = 2  ## Locate copies among figures of row, after time and cores.
  COLUMN_BLOCKS = 4  ## Locate blocks among them, after bytes copied.
  THREADS_STARTED = 3
    ## Count threads that run over `FILES` starts: one reads git, and two fix files.
    ##   Thread that starts after another ended takes over heap of that one, by one copy more
    ##       (`acquireMemRegion` of Nim).
    ##     So run can count so many copies more than another, as its threads fall.
  BLOCKS_KEPT = 4
    ## Count blocks that thread asks for on its first file alone: one for each reading it keeps
    ##     (`kept.nim`), since key of next file mostly fits block of last one.
    ##   So run can count so many blocks more for each thread, as files fall on its threads.
    ##   Cost: fault that asks for fewer blocks more, and on such thread alone, passes.
    ##     Fault that caller of pool shows too fails `FILES_ALONE`.
  FILES_ALONE = [
    ("alone.nimble", "version = \"0.1.0\"\n"),
    ("p/a.nim", "{.experimental: \"strictFuncs\".}\n\nlet A = 1+2  ## Add.\n"),
  ]
    ## Lay out folder of one file, which caller of pool fixes itself, so no thread moves count.
    ##   Nimble file ends search for package there.
    ##     Without it tool lists each folder up to `/`, temporary one of system among them.
    ##     So each file that other program writes there moves counts.


proc ran(binary, directory: string; arguments: openArray[string]): tuple[
  output, report: string, code: int
] =
  ## Run tool in directory, output and report apart.
  let process = startProcess(binary, directory, arguments, options = {})
  defer: process.close
  result.output = process.outputStream.readAll
  result.report = process.errorStream.readAll
  result.code = process.waitForExit


func figures(report: string): seq[(string, seq[string])] =
  ## Read name and figures of each row of report, units aside, but for its headings and its line.
  for line in report.splitLines:
    let cells = line.splitWhitespace.filterIt(it notin ["ms", "MB"])
    if cells.len < 2 or cells[0] in ["time", "Usage:"]: continue
    result.add (cells[0], cells[1..^1])


func column(rows: openArray[(string, seq[string])]; k: int): seq[int] =
  ## Read figure of each row in one column.
  rows.mapIt(it[1][k].replace(",", "").parseInt)



suite "Internal: Tally of One Run":
  test "tool gives output and code of command line, and report of each stage apart":
    let root = createTempDir("knoller_", "_tally")
    defer: removeDir(root)
    root.writeTree(FILES)
    root.trackTree
    when defined(windows):
      # Gap: tool reads clock of POSIX, and tallier counts nothing on Windows.
      #   Package is laid out first, since import that Windows leaves unused fails build.
      skip()
    else:
      let
        binary = root / "tally"
        build = @[
          NIM, "c", "--hints:off", "-d:nimAllocStats", "--nimcache:" & root / "cache",
          "-o:" & binary, TOOL,
        ]
      check execCmdEx(build.mapIt(it.quoteShell).join(" ")).exitCode == 0

      # Hold output and code to those of command line, whose lines `test_command.nim` holds.
      let (output, report, code) = binary.ran(root, ["--dry-run", "--nim:" & NIM, "p"])
      check output.splitLines == [
        "p/a.nim:3: expression-spacing to fix", "1 finding in 1 file: 1 auto.", "",
      ]
      check code == 1

      # Read each row: stages that ran, then rest and whole run, which holds sum of copies.
      let
        rows = report.figures
        (copies, blocks) = (rows.column(COLUMN_COPIES), rows.column(COLUMN_BLOCKS))
      check rows.mapIt(it[0]) == @STAGES & @["rest", "run"]
      check rows.allIt("·" notin it[1][COLUMN_COPIES..^1])  # build counts each measure
      check copies[^1] == copies[0..^2].foldl(a + b, 0)
      check copies[STAGES.find("fixers")] > 0  # counter rose, so its zero is believed

      # Counts of one run repeat, but for what its threads take over and keep.
      let
        again = binary.ran(root, ["--dry-run", "--nim:" & NIM, "p"]).report.figures
        blocks_again = again.column(COLUMN_BLOCKS)
      check again.mapIt(it[0]) == rows.mapIt(it[0])
      check abs(again.column(COLUMN_COPIES)[^1] - copies[^1]) <= THREADS_STARTED
      for k, (name, _) in rows:
        let band = if name in ["fixers", "run"]: BLOCKS_KEPT * THREADS_STARTED else: 0
        check abs(blocks_again[k] - blocks[k]) <= band

      # Counts repeat whole where run starts no thread that fixes.
      let other = createTempDir("knoller_", "_alone")
      defer: removeDir(other)
      other.writeTree(FILES_ALONE)
      other.trackTree
      let alone = (1..2).mapIt(
        binary.ran(other, ["--dry-run", "--nim:" & NIM, "p"]).report.figures)
      check alone[0].len == rows.len
      for column in [COLUMN_COPIES, COLUMN_BLOCKS]:
        check alone[0].column(column) == alone[1].column(column)

      # Row bears name of its own work, so rule that run skips takes its row away.
      let skipped = binary.ran(
        root, ["--dry-run", "--nim:" & NIM, "--skip:type-conversion", "p"]
      ).report.figures
      check skipped.mapIt(it[0]) == rows.mapIt(it[0]).filterIt(it != "conversions")

      # Usage error reaches no stage, so it reports none.
      let refused = binary.ran(root, ["--nope"])
      check refused.code == 2 and refused.output.len == 0
      check "Knoller takes no such option; got `--nope`." in refused.report
      check "fixers" notin refused.report
