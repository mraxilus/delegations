## Drive every project's tests through testament (Article IX.6) and run tools in projects.
##   One run per test file: `testament pattern tests/test_<name>.nim` in project directory.
##     Compiler is named by absolute path, so testament resolves it from any cwd.
##     Output of each file prints whole as it ends; failure becomes finding at that file.
##   Rejected: per-project build file (make, `config.nims`), which repeats one line per project.
##     It adds second toolchain or compiler-VM glue.
##     Koch holds subcommand once.
##
##   Each project carries `Target`, i.e. its directory and `bin` of toolchain serving its
##       pin.
##     Tools come from that `bin`, never from PATH.
##       Two projects on two pins would otherwise share one compiler silently, which is defect
##           this replaced.
##     Empty `bin` names PATH, which is what CI installs per job.
##   Testament and Atlas come from same `bin` as compiler, since each Nim ships its own.
##     Atlas records compiler it ran under.
##     Mixing them reports environment mismatch.
##
##   Test files run `FILES_BESIDE` at once, whichever project each belongs to.
##     So project with several files waits for longest one, and no longer for their sum.
##     File that builds what others of its project link runs before them (`LUT_FIRST_BY_PROJECT`).
##     Each file gets temporary folder of its own (`runHeld`), so fixed name in it meets none.
##     Runs of one project share `testresults/pattern.json`, which nobody reads.
##     Cost: two files that write to one path of their project break each other.
##       Nothing checks for it, and run that passes shows nothing, since fault depends on moment.
##   Drives of projects run `DRIVES_BESIDE` at once too, but for those of `DRIVES_ALONE`.
##   Cost: project in other language needs its own runner arm here (none exists yet).

{.experimental: "strictFuncs".}

import std/[algorithm, os, osproc, sequtils, streams, strtabs, strutils, tables, tempfiles]
from ../../knoller/src/knoller import NIM
from ../../knoller/src/knoller/pools import mapParallel
import ./findings


const  #  Name subcommands of build script of project, and packages of koch, and bound runs.
  FILE_SCRIPT* = "tools/build.nim"
    ## Name build script project carries, holding subcommands koch has none of.
  SUBCOMMAND_TYPES = "types"
    ## Name subcommand type-checking project's own scripts, before anything needing browser.
    ##   It derives what scripts read first. Named here and in CONTRIBUTOR.md.
  SUBCOMMAND_DRIVEN* = "drive"
    ## Name subcommand building project's page and driving it through real events.
    ##   Project gains driven checks by carrying this subcommand and nothing else (`plan.nim`,
    ##   `directoriesSubcommand`).
  SUBCOMMAND_HEAD* = "head"
    ## Name subcommand holding project's pin to outside reference that moves without commit here.
    ##   One such reference is head of library repository.
    ##   Its verdict varies with that reference.
    ##     So it runs daily in `head.yml` and never where merge waits (CONTRIBUTOR.md, Tests are
    ##         paramount).
  SUBCOMMAND_SYSTEM* = "system"
    ## Name subcommand printing system packages project needs, one bare name per line.
    ##   Caller installs them. Named here and in CONTRIBUTOR.md, "System dependencies".
  SUBCOMMAND_SYSTEM_WINDOWS* = "system-windows"
    ## Name subcommand printing what project's `windows` subcommand needs beside packages of
    ##     `SUBCOMMAND_SYSTEM`.
    ##   Project that carries it is built for Windows and driven there at each change of it.
    ##     Subcommand `windows` alone selects nothing, since runner then lacks its cross compiler.
    ##   Packages stand apart since they weigh 450 MB, which no other job of project needs.
  DEVICE_EMPTY = "/dev/null"  ## Locate device that reads as empty.
  ARGUMENTS_SCRIPT = ["r", "--hints:off", "--nimcache:nimcache/tools", FILE_SCRIPT]
    ## Compile build script into folder of its own project, then run it; subcommand follows.
    ##   Nim names default folder `build_d` after file, and every checkout then shares it.
    ##   Two compiles at once mix their objects there, and one fails to link.
  SYSTEM_KOCH* = [
    ("git", "tree and line endings are what git reports, `check` fetches base, and pin is cloned"),
    ("curl", "compiler pin nothing on machine serves is downloaded"),
    ("tar", "that download is archive, and unpacking it is what makes it toolchain"),
    ("coreutils", "`sha256sum` checking it against digest published beside it"),
    ("valgrind", "`check-costs` counts instructions of each probe under it"),
    ("binutils", "`objdump` naming routine that each instruction stands in, for same count"),
    ("libbrotli1", "`drive` reads `cmap` of `woff2` font face page ships, in one Brotli stream"),
  ]
    ## List system packages koch itself needs, whatever any project declares.
    ##   Same shape rule asks of every project, kept by checker that enforces it.
    ##     Declaration is data carrying its reason, and `koch list-packages` prints it.
    ##   Nim is not here: it is toolchain koch runs under rather than package machine installs.
    ##     `compilers.nim` of knoller resolves each pin itself.
    ##   Nor is npm here: it is needed where project carries node manifest.
    ##     So it belongs to that project rather than to koch.
    ##     `restoreNode` reports its absence by name.
    ##   `libbrotli1` serves koch's `drive`, which reads font faces each project's pages ship.
    ##     It serves suite of `assets.nim` too (`font_files.nim`).
    ##     Drive job installs what project declares, so project whose pages ship `woff2` declares it
    ##         as well.


  FILES_BESIDE = 4
    ## Count test files that run at once.
    ##   Machine of delegate and runner of GitHub hold 4 cores each.
  LUT_FIRST_BY_PROJECT* = {
    "contributor/sincopa/dance_ontology": "tests/test_engine.nim"
  }.toTable
    ## Give test file of project that builds what its other ones link, so it runs before them.
    ##   Each file of `dance_ontology` that links engine builds it where it is absent.
    ##     Two of them at once clone it into one folder, and one fails, as seen on 2026-12-28.
    ##   Project whose row names file that it lacks runs its files in turn.
    ##     So rename of file breaks none, and suite names row that is out of date.


  DRIVES_BESIDE = 3
    ## Count projects whose drives run at once.
    ##   Drive waits on one browser at time, so it leaves most of four cores idle.
  DRIVES_ALONE* = ["contributor/bangu/tsicrepu", "contributor/ronri/pga_visualiser"]
    ## List projects whose drive runs with no other one beside it.
    ##   Each holds its page to times of real clock, so load of others moves its verdict.
  FOLDER_CACHES = "nimcache/drive"
    ## Locate caches of drive that runs beside others, in its project, where git reads none.
  VARIABLE_CACHE = "XDG_CACHE_HOME"
    ## Name variable that gives folder of each default cache of Nim.
  VARIABLE_CACHE_KOCH = "KOCH_CACHE_DIR"  ## Name variable that gives cache of koch (`koch.nims`).
  VARIABLE_BROWSERS = "PLAYWRIGHT_BROWSERS_PATH"
    ## Name variable that gives browsers of Playwright, which it seeks in folder of caches else.


type
  Target* = object  ## Define one project to run, with toolchain serving its pin.
    directory*: string  ## Name project directory, repository-relative.
    bin*: string  ## Name directory holding compiler and its tools; empty names PATH.

  Testing = object  ## Define one run of testament beside others.
    root: string
    target: Target
    files: seq[string]
      ## List test files that it runs in turn, relative to project; one, but where row of
      ##     `LUT_FIRST_BY_PROJECT` names none of them.

  Running = object  ## Define one run of program in project beside others.
    root: string
    target: Target
    name: string  ## Name run in lines that tell its start and its end.
    caches: string  ## Locate its caches of builds, relative to project; empty leaves those given.
    program: string
    arguments: seq[string]


func pathTool*(bin, tool: string): string =
  ## Read path tool would have inside toolchain; bare name when `bin` names PATH.
  if bin.len == 0: tool else: bin / tool


proc toolIn*(bin, tool: string): string =
  ## Read program to run for tool, falling back to PATH when toolchain carries none.
  ##   Source build carries whatever tools Nim's own `koch` produced.
  ##     That set moves between Nim versions.
  ##   Naming absent file would raise rather than report.
  ##   PATH tool still works, announcing its own mismatch where one matters.
  let path = bin.pathTool(tool)
  if bin.len == 0 or fileExists(path): path else: tool


proc pathNim*(bin: string): string =
  ## Read compiler path testament must be told, absolute so any cwd resolves it.
  if bin.len == 0: findExe(NIM) else: bin / NIM


proc envChild(bin: string; folder_temporary, folder_caches = ""): StringTableRef =
  ## Build environment putting toolchain first on PATH; `nil` inherits this process's own.
  ##   Folders are where child writes its temporary files and its caches.
  ##     Empty leaves either to machine.
  ##   Browsers of Playwright lie in folder of caches by default, so they stay where they were.
  ##   Naming tool by path is not enough: Atlas resolves `nim` through PATH.
  ##     So toolchain's own Atlas still reads whichever compiler PATH holds.
  ##     It reports environment mismatch against lock.
  ##       Measured 2026-09-06, same Atlas warning appearing under one PATH and silent under other.
  if bin.len == 0 and folder_temporary.len == 0 and folder_caches.len == 0: return nil
  result = newStringTable(modeCaseSensitive)
  for key, value in envPairs(): result[key] = value
  if bin.len > 0: result["PATH"] = bin & PathSep & getEnv("PATH")
  if folder_temporary.len > 0: result["TMPDIR"] = folder_temporary
  if folder_caches.len == 0: return
  let caches_given = getEnv(VARIABLE_CACHE, getHomeDir() / ".cache")
  result[VARIABLE_BROWSERS] = getEnv(VARIABLE_BROWSERS, caches_given / "ms-playwright")
  result[VARIABLE_CACHE] = folder_caches
  result[VARIABLE_CACHE_KOCH] = folder_caches / "koch"


proc runIn*(directory, program: string; arguments: openArray[string]; bin = ""): int =
  ## Run program with arguments in directory, output streamed; return exit code.
  ##   Toolchain `bin` leads child's PATH, so tools it shells out to are its own.
  let process = startProcess(
    program,
    args = arguments,
    workingDir = directory,
    env = envChild(bin),
    options = {poUsePath, poParentStreams},
  )
  result = process.waitForExit
  process.close


proc runCaptured*(
  directory, program: string;
  arguments: openArray[string];
  bin, folder_temporary, folder_caches = ""
): tuple[output: string, code: int] =
  ## Run program with arguments in directory, and hold all that it prints, with its exit code.
  ##   Temporary files of program go to one folder and its caches to other, where caller gives one.
  ##   It reads no input, since nobody writes any.
  ##   Threads may call it side by side, so shell moves into directory and writes to file.
  ##     `workingDir` of `startProcess` moves whole process, so other thread would start there too.
  ##     Pipe goes to each program that starts at same moment, so its reader waits for those to end.
  ##     `poStdErrToStdOut` makes `close` end one handle twice.
  ##       By second time, other thread may hold that handle, and its run then loses its output.
  ##   Cost: one shell and one file for each run.
  let
    (written, path) = createTempFile("koch_", "_output")
    words = (@[program] & @arguments).mapIt(it.quoteShellPosix).join(" ")
  written.close
  defer: removeFile(path)
  let process = startProcess(
    "cd " & directory.quoteShellPosix & " && exec " & words & " < " & DEVICE_EMPTY & " > " &
      path.quoteShellPosix & " 2>&1",
    env = envChild(bin, folder_temporary, folder_caches),
    options = {poEvalCommand, poParentStreams},
  )
  defer: process.close
  result.code = process.waitForExit
  result.output = readFile(path)


proc runHeld(running: Running): int {.gcsafe.} =
  ## Run program beside others, and give its exit code.
  ##   Prints line as it starts, then all that program printed, in one write once it ends.
  ##     So two runs never mix their lines, and koch that is stopped has shown each ended one.
  ##   Each run writes its temporary files to folder of its own.
  ##     Two files of `pga_visualiser` run same suite, which writes fixed names there.
  ##       In one folder, 3 of 42 pairs broke each other, and none in two (container, 2026-12-28).
  ##     Folder of run that failed stays where it holds anything, for reader of what it left.
  ##     So does one that program left behind, as browser that dies, still writes to.
  ##       Removal raises there, and verdict of each run beside it would go too.
  ##   Run that names caches builds there, and each other one in those of machine.
  let
    folder = createTempDir("koch_", "_run")
    bin = running.target.bin
    directory = running.root / running.target.directory
    caches = if running.caches.len > 0: directory.absolutePath / running.caches else: ""
  echo "== " & running.name & " starts"
  let (output, code) = runCaptured(
    directory, running.program, running.arguments, bin, folder, caches
  )
  var
    said = "== " & running.name & "\n" & output
    is_kept = code != 0 and toSeq(walkDir(folder)).len > 0
  if not is_kept:
    try: removeDir(folder)
    except OSError: is_kept = true
  if is_kept: said.add "Temporary files of `" & running.name & "` stay in `" & folder & "`.\n"
  stdout.write said
  stdout.flushFile
  code


proc linesIn*(
  directory, program: string; arguments: openArray[string]; bin = ""
): tuple[lines: seq[string], code: int, failure: string] =
  ## Run program with arguments in directory.
  ##   Read its stdout as lines, empty on non-zero exit, its exit code, and last line of its stderr.
  ##   Streaming variant above is for checks, whose product is their verdict.
  ##   This is for subcommand whose product is its output.
  ##   Line carrying whitespace is dropped: contract is one bare name per line.
  ##     Only thing else reaching this stream is compiler complaining.
  ##     Compiler always spells position before its message.
  ##   Stderr is read once stdout ends, and its last line kept.
  ##     Compiler says there why build script failed, so caller names it.
  ##     Cost: program writing pipe's worth to stderr before it closes stdout waits on that pipe.
  ##       That pipe is read after.
  let process = startProcess(
    program,
    args = arguments,
    workingDir = directory,
    env = envChild(bin),
    options = {poUsePath},
  )
  defer: process.close
  let
    output = process.outputStream.readAll
    failure = process.errorStream.readAll
  result.code = process.waitForExit
  for line in failure.splitLines:
    if line.strip.len > 0: result.failure = line.strip
  if result.code != 0: return
  for line in output.splitLines:
    let s = line.strip
    if s.len > 0 and not s.contains({' ', '\t'}): result.lines.add s


proc runSubcommand(
  root: string; targets: openArray[Target]; subcommand, failed: string; threads = 1
): seq[Finding] =
  ## Run one subcommand of each project's build script, on toolchain its pin names.
  ##   Exit other than 0 is finding against build script, carrying that code.
  ##   At most `threads` run at once, and each prints whole as it ends (`runHeld`).
  ##     Each then builds in caches of its own project.
  ##       Nim names default cache after file, so pages of two projects share `page_d`.
  ##       Each drive calls koch too, which Nim links again for each folder that calls it.
  ##       Two builds at once in one cache mix their objects, and one fails to link.
  ##     Cost: first such drive of project builds koch from cold.
  ##     One that has no other beside it prints as it goes, so job of one project shows progress.
  let arguments = @ARGUMENTS_SCRIPT & subcommand
  var codes: seq[int]
  if min(threads, targets.len) > 1:
    var runs: seq[Running]
    for target in targets:
      runs.add Running(
        root: root,
        target: target,
        name: target.directory,
        program: target.bin.pathNim,
        arguments: arguments,
        caches: FOLDER_CACHES,
      )
    codes = runs.mapParallel(runHeld, threads)
  else:
    for target in targets:
      echo "== " & target.directory
      codes.add runIn(root / target.directory, target.bin.pathNim, arguments, target.bin)

  # Name each project whose subcommand failed, in order that caller gave.
  for k, target in targets:
    if codes[k] == 0: continue
    result.add finding(
      target.directory & "/" & FILE_SCRIPT,
      0,
      Check.SubcommandProject,
      failed & "; got exit `" & $codes[k] & "`.",
    )


proc runDrives*(root: string, targets: openArray[Target]): seq[Finding] =
  ## Drive pages of each project through real events, through build script that project carries.
  ##   Exported for `runDriven` of `plan.nim`, which reads tree this module cannot import.
  ##   `DRIVES_BESIDE` run at once, then each one of `DRIVES_ALONE` by itself.
  ##     So change that touches several projects waits for longest drive, and not for their sum.
  let failed = "Driven checks failed"
  result = root.runSubcommand(
    targets.filterIt(it.directory notin DRIVES_ALONE), SUBCOMMAND_DRIVEN, failed, DRIVES_BESIDE
  )
  result.add root.runSubcommand(
    targets.filterIt(it.directory in DRIVES_ALONE), SUBCOMMAND_DRIVEN, failed
  )


proc runTypes*(root: string, targets: openArray[Target]): seq[Finding] =
  ## Type-check each project's own scripts, through build script that project carries.
  ##   Subcommand is project's, never koch's: what type-checking needs differs per project.
  ##     Build script already derives its declarations first.
  ##     Koch names subcommand and nothing else.
  runSubcommand(root, targets, SUBCOMMAND_TYPES, "Type check failed")


proc runHead*(root: string, targets: openArray[Target]): seq[Finding] =
  ## Hold each project's pin to its outside reference, through build script that project carries.
  ##   Subcommand prints its own finding.
  ##   Koch adds exit code alone, so workflow posting output posts what project said.
  runSubcommand(root, targets, SUBCOMMAND_HEAD, "Head check failed")


proc packagesSystem*(
  root: string, targets: openArray[Target], subcommand = SUBCOMMAND_SYSTEM
): tuple[packages: seq[string], failed: seq[Finding]] =
  ## Read system packages every project declares, through subcommand of each project's own build
  ##     script.
  ##   Also read finding naming each build script that fails.
  ##   Read rather than listed: workflow installing these names no project.
  ##     That is exactly as it names none for compiler matrix.
  ##     So package arrives by being declared.
  ##   Build script that fails gives no package and one finding, with its exit code and last line of
  ##       its stderr.
  ##     Nothing raises, since caller installs what each other build script declares.
  ##     Rejected: failure giving nothing and no finding.
  ##       `koch list-packages` then prints nothing and exits 0.
  ##       So run installs none and stops at tool it lacks (#934).
  for target in targets:
    let (lines, code, failure) = linesIn(
      root / target.directory,
      target.bin.pathNim,
      @ARGUMENTS_SCRIPT & subcommand,
      target.bin,
    )
    if code != 0:
      let said = if failure.len > 0: " and `" & failure & "`" else: ""
      result.failed.add finding(
        target.directory & "/" & FILE_SCRIPT,
        0,
        Check.PackagesSystem,
        "System packages unread, since build script failed; got exit `" & $code & "`" & said & ".",
      )
    for package in lines:
      if package notin result.packages: result.packages.add package


proc testFiles(testing: Testing): seq[int] {.gcsafe.} =
  ## Run testament over each file in turn, and give its exit codes.
  let target = testing.target
  for file in testing.files:
    result.add runHeld Running(
      root: testing.root,
      target: target,
      name: target.directory & "/" & file,
      program: target.bin.toolIn("testament"),
      arguments: @["--nim:" & target.bin.pathNim, "pattern", file],
    )


proc bytesTests(root: string, target: Target): int =
  ## Count bytes of test sources of project, which rank projects by time that their suites take.
  for path in walkDirRec(root / target.directory / "tests"):
    if path.endsWith(".nim"): result += int(getFileSize(path))


proc filesTest(root: string, target: Target): seq[string] =
  ## List test files of project, sorted, relative to it.
  ##   Pattern covers `test_<name>.nim` (Article V.9) and older `t<name>.nim` alike, until
  ##     every project carries full form.
  for path in walkFiles(root / target.directory / "tests/t*.nim"):
    result.add "tests/" & path.extractFilename
  result.sort


proc runTests*(root: string, targets: openArray[Target]): seq[Finding] =
  ## Run testament over each test file of each project, each on toolchain its pin names.
  ##   `FILES_BESIDE` files run at once, those of project with most tests first.
  ##     So long one seldom runs alone at end.
  ##     Cost: bytes rank time roughly, since testament runs no test of `tests/browser/`.
  ##   File that builds what others link runs before every other one.
  ##     Cost: files of other projects wait for it too.
  ##   Order of output varies, and that of findings follows targets, then files.
  ##   Cost: signal that stops koch stops no testament, so each one that runs goes on to its end.
  var first, runs: seq[Testing]
  for target in targets.sortedByIt(-root.bytesTests(it)):
    let
      files = root.filesTest(target)
      file_first = LUT_FIRST_BY_PROJECT.getOrDefault(target.directory)
    if files.len == 0: echo "== " & target.directory & " holds no test file"
    if file_first.len > 0 and file_first notin files:
      runs.add Testing(root: root, target: target, files: files)
      continue
    for file in files:
      let run = Testing(root: root, target: target, files: @[file])
      if file == file_first: first.add run else: runs.add run
  let codes = first.mapParallel(testFiles, threads = FILES_BESIDE) &
    runs.mapParallel(testFiles, threads = FILES_BESIDE)

  # Name each file that failed, by project in order that caller gave.
  for target in targets:
    for k, run in first & runs:
      if run.target.directory != target.directory: continue
      for i, code in codes[k]:
        if code == 0: continue
        result.add finding(
          target.directory & "/" & run.files[i],
          0,
          Check.Testament,
          "Testament failed; got exit `" & $code & "`.",
        )
