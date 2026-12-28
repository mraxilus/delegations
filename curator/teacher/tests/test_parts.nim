discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Verify that project can leave out each part that `README.md` lists, by what it says there alone.
##   Test copies project, does what text says, and lets compiler check each program that is left.
##     Test reads `README.md` itself, so person and test follow one text (Article II.1).
##   Rest is compiled and not run, since its code is same that other stubs run.
##     Cost: compiler takes seconds for each part, on each core that machine has.
##   Abort define is left out, so each part reports, and each copy goes.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strformat, strutils, tempfiles, unittest]


type  #  Define part of project, and program that compiler checks.
  Part = object  ## Define files of part, and words of its lines in other files.
    name: string
    paths, words: seq[string]

  Program = tuple[path, backend, options: string]

const  #  Locate project, its list of parts, and files that hold lines of them.
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir
  HEADING_PARTS = "## Parts, and how to leave one out"
  LABEL_FILES = "- **Files:**"
  LABEL_WORDS = "- **Words:**"
  FOLDERS_LEFT = ["dependencies", "build", "binaries", "nimcache", "testresults"]
    ## Hold folders that no copy takes, since each is made again.
  EXTENSIONS_LINES = [".nim", ".nimble", ".cfg"]
  PROGRAMS = [
    (path: "app/page.nim", backend: "js", options: ""),
    (path: "app/poster_terminal.nim", backend: "c", options: ""),
    (path: "app/terminal.nim", backend: "c", options: ""),
    (path: "tests/browser/suite_page.nim", backend: "js", options: "-d:teacher.modulus=5"),
    (path: "tests/programs/frame.nim", backend: "c", options: "-d:teacher.modulus=5"),
    (path: "tools/build.nim", backend: "c", options: ""),
    (path: "tools/page.nim", backend: "c", options: ""),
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
  for kind, path in walkDir(FOLDER_PROJECT):
    let name = path.lastPathPart
    if name in FOLDERS_LEFT: continue
    if kind == pcDir: copyDir(path, folder / name) else: copyFile(path, folder / name)
  createSymlink(FOLDER_PROJECT / "dependencies", folder / "dependencies")


func isMarked(line: string, words: openArray[string]): bool =
  ## Tell whether line holds one of words, with case ignored.
  let line_small = line.toLowerAscii
  words.anyIt(it.toLowerAscii in line_small)


proc leaveOut(folder: string, part: Part) =
  ## Do in copy what `README.md` says: delete files of part, then each line that holds its word.
  for path in part.paths:
    let found =
      if path.endsWith("/"): walkDirs(folder / path[0..^2]).toSeq
      else: walkFiles(folder / path).toSeq
    doAssert found.len > 0, &"Part should name file that exists; got `{path}` of `{part.name}`."
    for each in found:
      if path.endsWith("/"): removeDir(each) else: removeFile(each)
  for path in walkDirRec(folder):
    if path.splitFile.ext notin EXTENSIONS_LINES: continue
    let
      lines = readFile(path).splitLines
      left = lines.filterIt(not it.isMarked(part.words))
    if left.len < lines.len: writeFile(path, left.join("\n"))


proc programs(folder: string): seq[Program] =
  ## List programs that stand in copy, with options that stub gives in its head.
  for program in PROGRAMS:
    if fileExists(folder / program.path): result.add program
  for path in walkFiles(folder / "tests" / "test_*.nim"):
    var stub = (path: path.relativePath(folder), backend: "c", options: "")
    for line in path.lines:
      if line == "\"\"\"": break
      if line.startsWith("targets: \"js\""): stub.backend = "js"
      if line.startsWith("matrix: "): stub.options = line.split('"')[1].split(';')[0]
    result.add stub



suite "Parts":
  test "compiler takes rest of project once any one part is left out":
    let parts = parts()
    check parts.len > 0
    for part in parts: check part.paths.len > 0 and part.words.len > 0
    for part in @[Part(name: "nothing")] & parts:
      let folder = createTempDir("teacher_parts_", "")
      defer: removeDir(folder)
      copyProject(folder)
      folder.leaveOut(part)

      # Check each program that is left, as many at once as machine has cores.
      let programs = folder.programs
      var commands: seq[string]
      for at, program in programs:
        commands.add &"cd {folder} && nim check --backend:{program.backend} --hints:off " &
            &"--warnings:off {program.options} {program.path} > {folder}/{at}.txt 2>&1"
      var codes = newSeq[int](commands.len)
      discard execProcesses(
        commands,
        options = {poEvalCommand},
        afterRunEvent = proc (at: int, process: Process) = codes[at] = process.peekExitCode,
      )
      for at, code in codes:
        if code == 0: continue
        checkpoint &"Program `{programs[at].path}` without `{part.name}` fails with:\n" &
            readFile(folder / &"{at}.txt")
        fail()
