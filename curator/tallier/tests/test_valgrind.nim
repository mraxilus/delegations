discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
"""
## Test counts of compiled program, and their cost while stopped, against tools of valgrind.
##   DHAT watches each call from outside, and sees whole process, so run that does nothing is
##       taken off each figure.
##     Its argument is as long as name of work, since DHAT sees Nim copy that name too.
##   Both miss copy that compiler writes inline, so they agree on calls, and not on each copy.
##     Two of its four works stand in table of pga_benchmark on #1698, read on 2026-12-24.
##   Callgrind counts instructions, so cost of stopped import is exact, and no clock is read.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, strutils, unittest]


const  #  Locate programs, and name what they do.
  FOLDER_PROGRAMS = currentSourcePath().parentDir / "programs"
  WORKS = ["loop", "grid", "texts", "late"]  ## List ways to copy.
  ROUTINES = [
    "memcpy", "memmove", "memset", "__memcpy_chk", "__memmove_chk", "__memset_chk", "malloc",
    "calloc", "realloc",
  ]
    ## List routines that tallier wraps, each of which program of second test must call.
  COPIES_FEW = 10_000  ## Count copies of shorter run, whose cost is taken off longer one.
  COPIES_MANY = 30_000


type Counted = tuple[copies, bytes, allocations: int]
  ## Define counts of one run.


proc run(command: string): string =
  ## Run command, and give what it printed; suite stops where it failed.
  let (output, code) = execCmdEx(command)
  doAssert code == 0, "Command must pass; got `" & command & "` with:\n" & output
  output


proc compile(program, binary, flags: string) =
  ## Compile program of suite into binary, with `malloc` so each block makes call.
  discard run("nim c --hints:off -d:release -d:useMalloc " & flags & " --nimcache:" &
      quoteShell(binary & "_cache") & " -o:" & quoteShell(binary) & " " &
      quoteShell(FOLDER_PROGRAMS / program))


proc totals(output: string): tuple[bytes, blocks: int] =
  ## Read line `Total: <bytes> bytes in <blocks> blocks` of DHAT.
  for line in output.splitLines:
    let at = line.find("Total:")
    if at < 0: continue
    let words = line[at..^1].replace(",", "").splitWhitespace
    return (parseInt(words[1]), parseInt(words[4]))
  doAssert false, "DHAT must print its total; got:\n" & output


proc instructions(output: string): int =
  ## Read line `Collected : <instructions>` of callgrind.
  for line in output.splitLines:
    let at = line.find("Collected :")
    if at >= 0: return parseInt(line[at..^1].splitWhitespace[2])
  doAssert false, "Callgrind must print its count; got:\n" & output


suite "Internal: Valgrind":
  setup:
    let folder = getTempDir() / "tallier_valgrind_" & $getCurrentProcessId()
    createDir(folder)

  teardown:
    removeDir(folder)


  test "copies, bytes and allocations equal those of DHAT for each way to copy":
    let binary = folder / "copier"
    compile("copier.nim", binary, "")
    let tool = "valgrind --tool=dhat --dhat-out-file=/dev/null "

    proc counted(work: string): Counted =
      ## Read what copier printed of its own counts.
      let words = run(binary & " " & work).splitWhitespace
      doAssert words.len == 4 and words[0] == "counted", "Copier must print counts; got: " & $words
      (parseInt(words[1]), parseInt(words[2]), parseInt(words[3]))

    proc watched(work: string): Counted =
      ## Read what DHAT counted over whole process.
      let
        copied = run(tool & "--mode=copy " & binary & " " & work & " silent").totals
        allocated = run(tool & binary & " " & work & " silent").totals
      (copied.blocks, copied.bytes, allocated.blocks)

    for work in WORKS:
      let
        nothing = "-".repeat(work.len)
        own = counted(work)
        other = watched(work)
        idle = watched(nothing)
      checkpoint work
      check own.copies == other.copies - idle.copies
      check own.bytes == other.bytes - idle.bytes
      check own.allocations == other.allocations - idle.allocations
      check counted(nothing) == (0, 0, 0)
      check own.copies > 0  # both would agree on nothing too


  test "import that is stopped adds no instruction to any routine that it wraps":
    let tool = "valgrind --tool=callgrind --callgrind-out-file=/dev/null "
    var costs: array[2, int]
    for index, flags in ["", "-d:is_imported"]:
      let binary = folder / "stopped" & $index
      compile("stopped.nim", binary, flags)
      let
        few = run(tool & binary & " " & $COPIES_FEW).instructions
        many = run(tool & binary & " " & $COPIES_MANY).instructions
      costs[index] = many - few
    check costs[0] > COPIES_MANY - COPIES_FEW  # each round runs at least one instruction
    let taken = run("nm " & quoteShell(folder / "stopped0"))
    for routine in ROUTINES: check (" U " & routine & "@") in taken  # program calls it for real
    check costs[1] == costs[0]
