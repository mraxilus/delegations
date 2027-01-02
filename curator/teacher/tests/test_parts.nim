discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Verify that project can leave out each part that `README.md` lists, by what it says there alone.
##   Test copies project, does what text says, and lets compiler check each program that is left.
##     Test reads `README.md` itself, so person and test follow one text (Article II.1).
##   Rest has to compile, and to hold nothing that served part alone:
##       no word that marks no line, no module that no program reads, no path of configuration that
##       leads to none, and no line that names file which is gone.
##     So file or word that `README.md` forgets fails here too.
##   Rest is compiled and not run, since its code is same that other stubs run.
##     Cost: compiler takes seconds for each part, on each core that machine has.
##     Cost: line that is dead for another reason passes, as option that no code reads.
##   Abort define is left out, so each part reports, and each copy goes.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, sets, strformat, strutils, tempfiles, unittest]


type  #  Define part of project, and program that compiler checks.
  Part = object  ## Define files of part, and words of its lines in other files.
    name: string
    paths, words: seq[string]

  Program = tuple[path, backend, options: string]

const  #  Locate project, its list of parts, and files that hold lines of them.
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir
  NAME_SELF = currentSourcePath().lastPathPart
  HEADING_PARTS = "## Parts, and how to leave one out"
  LABEL_FILES = "- **Files:**"
  LABEL_WORDS = "- **Words:**"
  COMMAND_FILES = "git ls-files -z --cached --others --exclude-standard"
    ## List files of project, and nothing that build or test makes, since git ignores each of those.
  EXTENSIONS_LINES = [".nim", ".nimble", ".cfg", ".html"]
  LINE_ATLAS = "############# begin Atlas config section ##########"
    ## Hold line of `nim.cfg` from which Atlas writes paths of its own.
  PACKAGES_ALWAYS = ["gcc", "nodejs"]  ## Hold packages that every rest compiles and runs with.
  OPTIONS_CHECK = "--verbosity:1 --hint:all:off --warnings:off --hint:Processing:on " &
      "--processing:filenames"
    ## Ask compiler for name of each module that it reads, and for nothing else beside errors.
  OPTIONS_INSPECTED = "-d:teacher.modulus=5"  ## Hold options of program that is inspected.
  OPTIONS_WINDOW = "-d:teacher.modulus=5 -d:testing"  ## Hold options of `suite_window.nim`.
  MARK_MODULE = " [Processing]"  ## Close each line by which compiler names module.
  PROGRAMS = [
    (path: "app/page.nim", backend: "js", options: ""),
    (path: "app/poster_terminal.nim", backend: "c", options: ""),
    (path: "app/terminal.nim", backend: "c", options: ""),
    (path: "app/window.nim", backend: "c", options: ""),
    (path: "tests/browser/guard_page.nim", backend: "c", options: ""),
    (path: "tests/browser/suite_page.nim", backend: "js", options: "-d:teacher.modulus=5"),
    (path: "tests/probes.nim", backend: "c", options: ""),
    (path: "tests/probes_page.nim", backend: "js", options: "-d:tallier.is_page_guarded=true"),
    (path: "tests/programs/frame.nim", backend: "c", options: OPTIONS_INSPECTED),
    (path: "tests/window/suite_window.nim", backend: "c", options: OPTIONS_WINDOW),
    (path: "tools/build.nim", backend: "c", options: ""),
    (path: "tools/drive/collector.nim", backend: "js", options: ""),
    (path: "tools/page.nim", backend: "c", options: ""),
    (path: "tools/window.nim", backend: "c", options: ""),
  ]
    ## List programs beside stubs of suites, each of which says its own options.


func quoted(text: string): seq[string] =
  ## Read each piece of text that stands in backticks.
  let pieces = text.split('`')
  for at in countup(1, pieces.high, 2): result.add pieces[at]


proc parts(): seq[Part] =
  ## Read each part of `README.md`: heading of its own, then points for its files and its words.
  let
    lines = readFile(FOLDER_PROJECT / "README.md").splitLines
    head = lines.find(HEADING_PARTS)
  doAssert head >= 0, &"Parts should stand under their heading; got no `{HEADING_PARTS}`."
  var label = ""
  for line in lines[head+1..^1]:
    if line.startsWith("## "): break
    if line.startsWith("### "): result.add Part(name: line["### ".len..^1])
    if line.startsWith("- ") or line.len == 0: label = line.split(":**")[0] & ":**"
    if label == LABEL_FILES: result[^1].paths.add line.quoted
    elif label == LABEL_WORDS: result[^1].words.add line.quoted


proc copyProject(folder: string) =
  ## Copy project to folder, with link to packages that Atlas restored.
  ##   Git lists its files, since suites beside this one build programs in same folder meanwhile.
  ##     Walk would meet such program, which can go before its copy.
  ##     Cost: test needs git, as build does.
  let (listed, code) = execCmdEx(COMMAND_FILES, workingDir = FOLDER_PROJECT)
  doAssert code == 0, &"Git should list files of project; got `{listed}`."
  for path in listed.split('\0'):
    if not fileExists(FOLDER_PROJECT / path): continue  # File that person removed just now.
    createDir(folder / path.parentDir)
    copyFile(FOLDER_PROJECT / path, folder / path)
  createSymlink(FOLDER_PROJECT / "dependencies", folder / "dependencies")


func isMarked(line: string, words: openArray[string]): bool =
  ## Tell whether line holds one of words, with case ignored.
  let line_small = line.toLowerAscii
  words.anyIt(it.toLowerAscii in line_small)


func isCut(lines: openArray[string], at: int, words: openArray[string]): bool =
  ## Tell whether comment loses half of sentence, or routine its doc, where line at place goes.
  let line = lines[at].strip
  if not line.startsWith("#") or at in [0, lines.high]: return
  let (before, after) = (lines[at-1], lines[at+1])

  func isOpen(text: string): bool = text.strip.startsWith("#") and text.strip[^1] notin {'.', '|'}
    ## Tell whether line of comment leaves its sentence open for next one.

  if not before.isMarked(words) and before.isOpen: return true
  if not after.isMarked(words) and line.isOpen: return true
  not before.isMarked(words) and before.strip.split(' ')[0] in ["func", "proc", "template"] and
      not after.strip.startsWith("##")

proc files(folder: string): seq[string] = walkDirRec(folder).toSeq
  ## List each file of copy; link to packages is no folder of it.


func linesUnder(lines: openArray[string], at: int): int =
  ## Count lines under line at place that go with it: those that stand deeper, bracket that closes
  ##     them, and doc under that.

  func depth(line: string): int = line.len - line.strip(trailing = false).len
    ## Count spaces that open line.

  let depth_top = lines[at].depth
  for next in at+1..lines.high:
    let line = lines[next].strip
    if line.len == 0: continue  # Blank line goes only where deeper one comes after it.
    if lines[next].depth < depth_top: break
    if lines[next].depth == depth_top and line[0] notin {']', ')', '}'}: break
    result = next - at


proc leaveOut(folder: string, part: Part): seq[string] =
  ## Do in copy what `README.md` says: delete files of part, then each line that holds its word,
  ##     with lines that go with it.
  ##   Give each word that marks no line, each comment that is cut, and each line left that names
  ##       file that is gone.
  let before = folder.files
  for path in part.paths:
    let found =
      if path.endsWith("/"): walkDirs(folder / path[0..^2]).toSeq
      else: walkFiles(folder / path).toSeq
    doAssert found.len > 0, &"Part should name file that exists; got `{path}` of `{part.name}`."
    for each in found:
      if path.endsWith("/"): removeDir(each) else: removeFile(each)
  let
    left = folder.files
    names_left = left.mapIt(it.lastPathPart)
    names_gone = before.mapIt(it.lastPathPart).filterIt(it notin names_left).deduplicate

  # Take lines out, and find what still speaks of part.
  var words_used: HashSet[string]
  for path in left:
    if path.splitFile.ext notin EXTENSIONS_LINES: continue
    let lines = readFile(path).splitLines
    var
      lines_left: seq[string]
      count_going = 0  # Lines that go with line above them.
    for at, line in lines:
      if count_going == 0 and part.words.anyIt(line.isMarked([it])):
        count_going = 1 + lines.linesUnder(at)
      let words = part.words.filterIt(line.isMarked([it]))
      if words.len > 0 and lines.isCut(at, part.words):
        result.add &"`{path.relativePath(folder)}` loses half of comment: {line.strip}"
      if count_going > 0: dec count_going
      else: lines_left.add line
      for word in words: words_used.incl word
    writeFile(path, lines_left.join("\n"))
    if path.lastPathPart == NAME_SELF: continue  # This suite asks for each file before it reads it.
    for line in lines_left:
      for name in names_gone:
        if name in line: result.add &"`{path.relativePath(folder)}` names `{name}`: {line.strip}"
  for word in part.words:
    if word notin words_used: result.add &"word `{word}` marks no line"


proc programs(folder: string): seq[Program] =
  ## List programs that stand in copy, with options that stub gives in its head.
  ##   Program whose line went with part is none, so its file has to go too.
  let own = readFile(folder / "tests" / NAME_SELF)
  for program in PROGRAMS:
    if fileExists(folder / program.path) and program.path in own: result.add program
  for path in walkFiles(folder / "tests" / "test_*.nim"):
    var stub = (path: path.relativePath(folder), backend: "c", options: "")
    for line in path.lines:
      if line == "\"\"\"": break
      if line.startsWith("targets: \"js\""): stub.backend = "js"
      if line.startsWith("matrix: "): stub.options = line.split('"')[1].split(';')[0]
    result.add stub


proc modulesRead(folder: string): tuple[modules: HashSet[string], wrong: seq[string]] =
  ## Check each program of copy, as many at once as machine has cores.
  ##   Give modules that programs read, and errors of each program that compiler refuses.
  let programs = folder.programs
  var
    commands: seq[string]
    codes = newSeq[int](programs.len)
  for at, program in programs:
    commands.add &"cd {folder} && nim check --backend:{program.backend} {OPTIONS_CHECK} " &
        &"{program.options} {program.path} > {folder}/{at}.txt 2>&1"
  discard execProcesses(
    commands,
    options = {poEvalCommand},
    afterRunEvent = proc (at: int, process: Process) = codes[at] = process.peekExitCode,
  )
  for at, code in codes:
    var errors: seq[string]
    for line in lines(folder / &"{at}.txt"):
      if line.endsWith(MARK_MODULE): result.modules.incl line.splitWhitespace[^2]
      else: errors.add line
    if code != 0: result.wrong.add &"`{programs[at].path}` fails with:\n" & errors.join("\n")


proc faultsLeft(folder: string): seq[string] =
  ## Find what fails in rest of project, or serves nothing there.
  let (modules, wrong) = folder.modulesRead
  result = wrong
  for path in folder.files:
    if path.endsWith(".nim") and path notin modules:
      result.add &"`{path.relativePath(folder)}` serves no program"

  # Read configuration: each path that project writes leads to module, and lock has package.
  if fileExists(folder / "nim.cfg"):
    for line in lines(folder / "nim.cfg"):
      if line == LINE_ATLAS: break
      if line.startsWith("--path:") and not modules.anyIt(line.split('"')[1] in it):
        result.add &"`nim.cfg` leads to no module: {line}"
  let count_packages = lines(folder / "teacher.nimble").toSeq.countIt(it.startsWith("requires "))
  for name in ["atlas.config", "atlas.lock"]:
    if fileExists(folder / name) != (count_packages > 1):  # First one is compiler.
      result.add &"`{name}` should stand where project requires package, and only there"

  # Read list of system packages, where project still has it.
  if not fileExists(folder / "tools" / "build.nim"): return
  let (listed, code) = execCmdEx(
    &"cd {folder} && nim r --hints:off --nimcache:{folder}/nimcache tools/build.nim system"
  )  # Cache of its own, since another copy may build same file at same time.
  if code != 0: result.add &"list of packages fails with:\n{listed}"
  for package in PACKAGES_ALWAYS:
    if package notin listed.splitLines: result.add &"list of packages lacks `{package}`"



suite "Parts":
  test "rest of project compiles and keeps nothing of part, once any one part is left out":
    let parts = parts()
    check parts.len > 0
    for part in parts: check part.paths.len > 0
    for part in @[Part(name: "nothing")] & parts:
      let folder = createTempDir("teacher_parts_", "").expandFilename
      defer: removeDir(folder)
      copyProject(folder)
      for wrong in folder.leaveOut(part) & folder.faultsLeft:
        checkpoint &"Without `{part.name}`, {wrong}."
        fail()
