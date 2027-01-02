## Build page of works, drive it and time it: `nim r tools/page.nim <command>`, from project
##     directory.
##
##   |----------|---------------------------------------------------------------------------|
##   | Command  | Effect                                                                    |
##   |----------|---------------------------------------------------------------------------|
##   | page     | compile `app/page.nim` to JavaScript, fill it, words of `app/shown.nim`   |
##   |          | each font face of store and each address that koch gives into             |
##   |          | `pages/works.html`, and write `build/page/works.html`                     |
##   | drive    | build page, and second one in false language, run                         |
##   |          | `tests/browser/suite_page.nim` in each mode, collect strings that both    |
##   |          | draw, and write `build/font-faces/written.json` for `koch drive`          |
##   | measure  | build page, and print median time of frame for each work and fault        |
##   | recount  | build page, and write what its acts cost to `tests/costs_page.nim`        |
##   |----------|---------------------------------------------------------------------------|
##   Exit: 0 done, 1 build or drive failed, 2 usage error.
##
##   Sibling: `contributor/bangu/rictadni/tools/page.nim`, whose steps of build and collection this
##       file takes.
##     Curator project imports no contributor project, and each drives its own pages, as D1 on
##         #1058 ruled (II.9).
##     Fix to one is finished only when other is checked.
##
##   Script is release build with checks of bounds, ranges and overflow off.
##     Those checks take over half of frame on page, and suite runs same code with them on.
##     Cost: fault of index on page alone reads `undefined`, and nothing stops there.
##     Rejected: `-d:danger`, which drops assertions too.
##   Page ships each font face whole, as `data:` source (Article X.8, CONTRIBUTOR.md, Pages and
##       assets), since it loads nothing else.
##   Script may never hold `</script`, since it would close element it stands in; build refuses.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[base64, json, os, osproc, sequtils, strformat, strutils, tables, xmlparser, xmltree]

import ../app/shown
import ./drive


type  #  Define run of suite, and place of page among others.
  Route = object  ## Define what koch says of page.
    title: string  ## Hold names of pages above it, and then its own.
    addresses: Table[string, string]  ## Hold address of each page above it, by its name.

  RunSuite = tuple[mode: string, is_false: bool, width, height: int]
    ## Define one run of suite: its mode, whether page speaks false language, and its window.

const  #  Fix paths, tokens and names of page build and drive.
  USAGE = "Usage: nim r tools/page.nim <page|drive|" &
      "recount|" &
      "measure>\n"
    ## Hold text printed on usage error.
  ROOT_BUILT = "build"  ## Hold root of each file page build and drive write; git ignores it.
  PATH_SHELL = "pages" / "works.html"  ## Hold source of page, with tokens build fills.
  PATH_ENTRY = "app" / "page.nim"  ## Hold source of script of page.
  PATH_COLLECTOR = "tools" / "drive" / "collector.nim"
    ## Hold source of collector drive runs in page.
  PATH_SUITE = "tests" / "browser" / "suite_page.nim"  ## Hold source of suite drive runs on page.
  PATH_GUARD = "tests" / "browser" / "guard_page.nim"  ## Hold suite that holds costs of page.
  DIRECTORY_PAGE = ROOT_BUILT / "page"  ## Hold directory of built page and its script.
  PATH_PAGE = DIRECTORY_PAGE / "works.html"  ## Hold page as built, which ships.
  PATH_PAGE_FALSE = DIRECTORY_PAGE / "works_false.html"
    ## Hold page in false language, which drive alone reads.
  DIRECTORY_DRIVE = ROOT_BUILT / "drive"
    ## Hold directory drive serves files of, collector among them.
  DIRECTORY_FONT_FACES = ROOT_BUILT / "font-faces"  ## Hold directory `koch drive` reads.
  PATH_CONTROL = DIRECTORY_FONT_FACES / "control.html"  ## Hold control page `koch drive` writes.
  PATH_WRITTEN = DIRECTORY_FONT_FACES / "written.json"
    ## Hold path of what collector read, for `koch drive`.
  DIRECTORY_FILES = "files"  ## Hold directory of font files, under `DIRECTORY_FONT_FACES`.
  PAGE_CONTROL = "control"  ## Name `written.json` gives control page.
  PAGE_WORKS = "works"  ## Name `written.json` gives page of works.
  PATH_KOCH = ".." / ".." / "koch.nim"  ## Hold koch, which serves store and names each page.
  PROJECT = "curator/teacher"  ## Name folder of this project, as koch takes it.
  VARIABLE_CHROMIUM = "TEACHER_CHROMIUM"  ## Hold variable that names Chromium to drive with.
  FILE_CHROMIUM = "chrome-headless-shell-linux64-153.0.8010.12.zip"  ## Hold Chromium of store.
  DIRECTORY_CHROMIUM = ROOT_BUILT / "chromium"  ## Hold directory Chromium of store unpacks into.
  PATH_CHROMIUM_UNPACKED = DIRECTORY_CHROMIUM / "chrome-headless-shell-linux64" /
      "chrome-headless-shell"
    ## Hold binary of Chromium of store, once unpacked.
  TOKEN_ADDRESS = "@ADDRESS@"  ## Hold token of address of page that link names by its words.
  TOKEN_EMBED = "@EMBED:"  ## Hold token of font face in shell: `@EMBED:<file>@`.
  TOKEN_WORD = "@WORD:"  ## Hold token of words that no element shows: `@WORD:<Message>@`.
  TOKEN_LANGUAGE = "@LANGUAGE@"  ## Hold token of tag of language in shell.
  TOKEN_SCRIPT = "@SCRIPT@"  ## Hold token of script in shell.
  TITLE_EMPTY = "<title lang=\"en\"></title>"  ## Hold title of shell, which build fills.
  OPTIONS_SCRIPT = [
    "-d:release", "--boundChecks:off", "--overflowChecks:off", "--rangeChecks:off",
    "-d:teacher.modulus=5",
  ]
    ## Hold options of each script; header says why checks are off.
  OPTION_FALSE = "-d:works.is_false_language=true"  ## Hold option that dresses words of script.
  RUNS_SUITE = [
    (mode: "names", is_false: false, width: 1280, height: 900),
    (mode: "laws", is_false: false, width: 1280, height: 900),
    (mode: "words", is_false: false, width: 360, height: 780),
    (mode: "words", is_false: false, width: 780, height: 360),
    (mode: "words", is_false: false, width: 1180, height: 820),
    (mode: "words", is_false: false, width: 1280, height: 900),
    (mode: "words", is_false: false, width: 1280, height: 480),
    (mode: "false", is_false: true, width: 360, height: 780),
    (mode: "false", is_false: true, width: 1180, height: 820),
    (mode: "still", is_false: false, width: 1280, height: 900),
    (mode: "languages", is_false: false, width: 1280, height: 900),
    (mode: "settings", is_false: false, width: 1280, height: 900),
    (mode: "lines", is_false: false, width: 1280, height: 900),
    (mode: "lines_host", is_false: false, width: 1280, height: 900),
    (mode: "lines_none", is_false: false, width: 1280, height: 900),
    (mode: "views", is_false: false, width: 1280, height: 900),
    (mode: "poster", is_false: false, width: 1280, height: 900),
    (mode: "poster_host", is_false: false, width: 1280, height: 900),
    (mode: "poster_none", is_false: false, width: 1280, height: 900),
    (mode: "poster_refused", is_false: false, width: 1280, height: 900),
  ]
    ## Hold each run of suite: mode, page and size of window.
    ##   Longest runs come first, since drive starts runs in this order (`runPages`).
    ##   Of words, phone comes first, then phone on its side, then narrowest window where panel
    ##       stands under picture as whole.



#[ Build ]#

type Script = tuple[source, output: string, options: seq[string]]
  ## Define one script to compile: its source, its output, and options beside those of each.


proc compileScripts(scripts: openArray[Script]): int =
  ## Compile each script to JavaScript, all at once; exit code of first that failed.
  var compilers: seq[Process]
  for (source, output, options) in scripts:
    createDir(output.parentDir)
    compilers.add startProcess(
      getCurrentCompilerExe(),
      args = @["js", "--hints:off", "--out:" & output, "--nimcache:" & output & ".cache"] &
          @OPTIONS_SCRIPT & options & @[source],
      options = {poParentStreams},
    )
  for i, compiler in compilers:
    let code = compiler.waitForExit
    compiler.close
    if code == 0: continue
    stderr.writeLine "Compile of `" & scripts[i].source & "` failed; got exit `" & $code & "`."
    if result == 0: result = code


proc digestText(text: string): string =
  ## Read SHA-256 of text, as `sha256sum` prints it.
  let (output, code) = execCmdEx("sha256sum", input = text)
  if code != 0: raise newException(OSError, "Digest should be read; got `" & output & "`.")
  output.splitWhitespace[0]


func tokensAsked(shell, opening: string): seq[string] =
  ## Read what each token of one kind names in shell, once each, in order.
  ##   Token of comment holds `<`, so it names nothing.
  var at = shell.find(opening)
  while at >= 0:
    let close = shell.find('@', at + opening.len)
    if close < 0: break
    let name = shell[at+opening.len..<close]
    if name.len > 0 and '<' notin name and name notin result: result.add name
    at = shell.find(opening, close + 1)


func mediaType(name: string): string =
  ## Give media type of font file by its extension.
  if name.endsWith(".woff2"): "font/woff2" else: "font/ttf"


proc fontFaces(shell: string): Table[string, string] =
  ## Fetch each font face shell asks for from store, by `koch fetch-assets`; bytes by file.
  let
    names = shell.tokensAsked(TOKEN_EMBED)
    (output, code) = execCmdEx("nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) &
        " fetch-assets " & names.quoteShellCommand)
  if code != 0:
    raise newException(OSError, "`koch fetch-assets` should serve every font face; got exit `" &
        $code & "`: `" & output.strip & "`.")
  var paths: seq[string]
  for line in output.strip.splitLines:
    if line.strip.len > 0 and fileExists(line.strip): paths.add line.strip
  if paths.len != names.len:
    raise newException(OSError, "`koch fetch-assets` should name one path for each of `" &
        $names.len & "` font faces; got `" & $paths.len & "`.")
  for k in 0..<names.len: result[names[k]] = readFile(paths[k])


proc readRoute(): Route =
  ## Ask koch for title of page, and for address of each page that stands above it, by its name.
  ##   So record of each page holds both, and nobody types one here.
  let (output, code) = execCmdEx("nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) &
      " name-pages " & PROJECT & " --root:" & quoteShell(PATH_KOCH.parentDir))
  if code != 0:
    raise newException(OSError, "`koch name-pages` should name page; got exit `" & $code & "`: `" &
        output.strip & "`.")

  # Take three lines of page: its title, its address, and path to it as links.
  let lines = output.strip.splitLines
  if lines.len != 3:
    raise newException(ValueError, "Koch should name one page of `" & PROJECT & "`; got `" &
        output.strip & "`.")
  result.title = lines[0]
  for link in lines[2].strip.parseXml.findAll("a"):
    result.addresses[link.innerText] = link.attr("href")


proc filledPage(
  shell, script: string; faces: Table[string, string]; route: Route; is_false: bool
): string =
  ## Fill shell: title, words, tag of language, addresses and font faces, then script.
  ##   Refuse token left unfilled, and page above that no link of shell names.
  if "</script" in script.toLowerAscii:
    raise newException(ValueError, "Script should never close its element; it would close " &
        "element it stands in.")

  # Drop comment that opens shell, since it spells tokens and ships to nobody.
  let (opens, closes) = (shell.find("<!--"), shell.find("-->"))
  result = shell[0..<opens] & shell[closes+4..^1]

  # Fill title, which is path of page, and so no word of table.
  if result.count(TITLE_EMPTY) != 1:
    raise newException(ValueError, "Shell should hold `" & TITLE_EMPTY & "` once.")
  result = result.replace(TITLE_EMPTY,
      TITLE_EMPTY.replace("></", ">" & xmltree.escape(route.title) & "</"))

  # Fill words and tag of language.
  #   Mark of element stays beside its words, since script reads it (`app/wording.nim`).
  for message in Message:
    let
      words = xmltree.escape(message.words(LANGUAGE_FIRST, is_false))
      (mark_word, mark_label) = (&"data-word=\"{message}\"", &"data-label=\"{message}\"")
    result = result.multiReplace(
      (&"{TOKEN_WORD}{message}@", words),
      (&"{mark_word}>", &"{mark_word}>{words}"),
      (mark_label, &"{mark_label} aria-label=\"{words}\""),
    )
    if result.count(mark_word) != result.count(&"{mark_word}>{words}"):
      raise newException(ValueError, &"Mark `{mark_word}` should close its tag and take its words.")
    if result.count(mark_label) != result.count(&"{mark_label} aria-label=\"{words}\""):
      raise newException(ValueError, &"Mark `{mark_label}` should take name for who hears page.")
  result = result.replace(TOKEN_LANGUAGE, $LANGUAGE_FIRST)

  # Fill address of each link by name that link shows, so that no link opens page of other name.
  for message in Message:
    let
      link = &"{TOKEN_ADDRESS}\" data-word=\"{message}\""
      name = message.words(LANGUAGE_FIRST)
    if name in route.addresses:
      result = result.replace(link, link.replace(
        TOKEN_ADDRESS, xmltree.escape(route.addresses[name])
      ))
  for name, address in route.addresses:
    if xmltree.escape(address) notin result:
      raise newException(ValueError, "Shell should link `" & name & "`.")

  # Fill font faces, which hold most bytes of page.
  for name, bytes in faces:
    result = result.replace("url(" & TOKEN_EMBED & name & "@)",
        "url(data:" & mediaType(name) & ";base64," & encode(bytes) & ")")

  # Fill script last, so that no text of it reads as token.
  for token in [TOKEN_ADDRESS, TOKEN_EMBED, TOKEN_WORD, TOKEN_LANGUAGE]:
    if token in result: raise newException(ValueError, "Token `" & token & "` should be filled.")
  if result.count(TOKEN_SCRIPT) != 1:
    raise newException(ValueError, "Shell should hold token `" & TOKEN_SCRIPT & "` once.")
  result = result.replace(TOKEN_SCRIPT, script)


func path(is_false: bool): string = (if is_false: PATH_PAGE_FALSE else: PATH_PAGE)
  ## Give path of built page, in language of table or in false one.


func scriptPage(is_false: bool): Script =
  ## Give script of page to compile, in language of table or in false one.
  (PATH_ENTRY, is_false.path.changeFileExt("js"), if is_false: @[OPTION_FALSE] else: @[])


proc writePages(kinds: openArray[bool]) =
  ## Build page of each kind from its compiled script, write it, and print its path and digest.
  let
    shell = readFile(PATH_SHELL)
    (faces, route) = (shell.fontFaces, readRoute())
  for is_false in kinds:
    let page = shell.filledPage(readFile(is_false.scriptPage.output), faces, route, is_false)
    writeFile(is_false.path, page)
    echo is_false.path
    echo "sha256 ", page.digestText, ", bytes ", page.len


proc writePage(): int =
  ## Build page alone.
  if compileScripts([scriptPage(is_false = false)]) != 0: return 1
  writePages([false])



#[ Drive ]#

proc findChromium(): string =
  ## Give Chromium that `VARIABLE_CHROMIUM` names, else unpack that of store; empty where neither.
  let named = getEnv(VARIABLE_CHROMIUM)
  if named.len > 0:
    if named.fileExists: return named
    stderr.writeLine "Chromium `" & VARIABLE_CHROMIUM & "` names should exist; got `" & named & "`."
    return ""
  let (output, code) = execCmdEx(
    "nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) & " fetch-assets " & FILE_CHROMIUM)
  if code != 0:
    stderr.writeLine "Chromium should come from `" & VARIABLE_CHROMIUM & "`, or from store of " &
        "repository, which `koch fetch-assets` serves as `" & FILE_CHROMIUM & "`; got exit `" &
        $code & "`: `" & output.strip & "`."
    return ""
  removeDir(DIRECTORY_CHROMIUM)
  createDir(DIRECTORY_CHROMIUM)
  let
    archive = output.strip.splitLines[^1]  # Path store gave archive at.
    (unpacked, code_unzip) = execCmdEx(
      "unzip -q " & quoteShell(archive) & " -d " & quoteShell(DIRECTORY_CHROMIUM))
  if code_unzip != 0:
    stderr.writeLine "Archive of Chromium should unpack; got exit `" & $code_unzip & "`: `" &
        unpacked & "`."
    return ""
  PATH_CHROMIUM_UNPACKED


proc toFile(source: string): string =
  ## Write font file of `data:` source beside `written.json`, named by its digest.
  ##   Return its name, or empty where source inlines no font.
  let
    opening = source.find("data:font/")
    marker = source.find(";base64,", opening)
  if opening < 0 or marker < 0: return ""
  let
    subtype = source[opening+"data:font/".len..<marker]
    payload = source[marker+";base64,".len..<source.find({'"', '\'', ')'}, marker)]
    bytes = payload.decode
    file = DIRECTORY_FILES / bytes.digestText & "." & subtype
  writeFile(DIRECTORY_FONT_FACES / file, bytes)
  file


proc collected(chromium, page: string): JsonNode =
  ## Run collector on page in Chromium; what it posted, or `nil` where run failed.
  let
    script = "<script src=\"/collector.js\"></script>"
    run = chromium.runPage(page.replace("</body>", script & "</body>"), DIRECTORY_DRIVE, 1280, 900)
  for line in run.lines: echo line
  if run.code != 0 or "/collected" notin run.posted: return nil
  run.posted["/collected"].parseJson


proc withSuite(page, mode: string): string =
  ## Put suite into page in mode, before script of page.
  ##   Suite runs inside function of its own.
  ##     It does so since each program Nim compiles to JavaScript declares same global names.
  ##     So second program on page would replace those of first.
  let
    at = page.rfind("<script>")
    suite = "<script>(function () {\n" & readFile(DIRECTORY_DRIVE / "suite_page.js") &
        "\n})();</script>"
  page[0..<at].replace("<body>", "<body data-mode=\"" & mode & "\">") & suite & page[at..^1]


proc runSuite(chromium: string, runs: openArray[RunSuite]): bool =
  ## Run suite in each mode, one page for each core at once, and print what each one logged.
  ##   Tell whether all passed; each one runs, so that one run of drive shows each failure.
  ##   No mode of drive waits span of real time, since suite holds clock.
  ##     So slow core changes no verdict.
  let
    kept = @runs
    sheets = kept.mapIt(Sheet(
      page: readFile(it.is_false.path).withSuite(it.mode), width: it.width, height: it.height
    ))
  var is_passed = true
  chromium.runPages(
    DIRECTORY_DRIVE, sheets, max(1, countProcessors()),
    proc (at: int, run: RunPage) =
      let (mode, _, width, height) = kept[at]
      echo "Mode `", mode, "`, window ", width, " by ", height, ":"
      for line in run.lines: echo line
      if run.code == 0: return
      is_passed = false
      stderr.writeLine "Suite of page should pass in mode `" & mode & "`; got exit `" &
          $run.code & "`."
  )
  is_passed


proc prepareDrive(): string =
  ## Build both pages, suite and collector, and give Chromium; empty where any of them fails.
  let scripts = [
    scriptPage(is_false = false),
    scriptPage(is_false = true),
    (PATH_COLLECTOR, DIRECTORY_DRIVE / "collector.js", @[]),
    (PATH_SUITE, DIRECTORY_DRIVE / "suite_page.js", @[]),
  ]
  if compileScripts(scripts) != 0: return ""
  writePages([false, true])
  findChromium()


proc runGuard(chromium: string): int =
  ## Hold acts of built page to what they cost before; exit code of suite.
  execCmd("nim r --hints:off " & [PATH_GUARD, chromium, PATH_PAGE].quoteShellCommand)


proc recount(): int =
  ## Build page, and write what its acts cost, by command of tallier.
  ##   This tool imports no old counts, so it writes new ones also where those compile no more.
  const command = "dependencies/tallier/contributor/common/tallier/tools/guard.nim"
  if writePage() != 0: return 1
  let chromium = findChromium()
  if chromium.len == 0: return 1
  execCmd("nim r --hints:off " & [
    command, "--chromium:" & chromium, "--page:" & PATH_PAGE, "tests/probes_page.nim",
    "tests/costs_page.nim",
  ].quoteShellCommand)


proc collectPage(chromium: string): JsonNode =
  ## Collect page, and write each font face it inlines beside `written.json`; `nil` where it fails.
  let page = chromium.collected(readFile(PATH_PAGE))
  if page.isNil:
    stderr.writeLine "Collector should post what page draws."
    return nil
  var declared = newJArray()
  for rule in page["rules"]:
    let file = rule["source"].getStr.toFile
    if file.len == 0:
      stderr.writeLine "Font face of page should be inlined as `data:` source of font; got `" &
          rule["source"].getStr[0..<min(60, rule["source"].getStr.len)] & "`."
      return nil
    declared.add %*{"family": rule["family"], "weight": rule["weight"], "range": rule["range"],
        "file": file}
  %*{"runs": page["runs"], "declared": declared, "refused": page["refused"]}


proc runDrive(): int =
  ## Build page, run its suite, collect it and control page of `koch drive`, and write
  ##     `written.json`. Exit 1 where build, suite, collector or control page fails.
  let chromium = prepareDrive()
  if chromium.len == 0: return 1

  # Run every mode, then count costs while nothing else runs.
  if not chromium.runSuite(RUNS_SUITE): result = 1
  if chromium.runGuard != 0: result = 1
  if result != 0: return result

  # Collect page, then control page that `koch drive` writes, which must declare no font face.
  removeDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)
  createDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)
  var written = newJObject()
  let works = chromium.collectPage
  if works.isNil: return 1
  written[PAGE_WORKS] = works
  if PATH_CONTROL.fileExists:
    let control = chromium.collected(PATH_CONTROL.readFile)
    if control.isNil:
      stderr.writeLine "Collector should post what control page draws."
      return 1
    if control["rules"].len > 0:
      stderr.writeLine "Control page should declare no font face; got `" & $control["rules"].len &
          "`."
      return 1
    written[PAGE_CONTROL] = %*{"runs": control["runs"], "declared": newJArray(),
        "refused": control["refused"]}
  else: echo "No control page: `koch drive` writes it, so `written.json` holds page alone."
  writeFile(PATH_WRITTEN, written.pretty & "\n")
  echo PATH_WRITTEN


proc runMeasure(): int =
  ## Build page, and print time of its frame for each work and fault, on real clock.
  let chromium = prepareDrive()
  if chromium.len == 0: return 1
  if chromium.runSuite([("measure", false, 1280, 900)]): 0 else: 1


proc main(): int =
  ## Dispatch command named as first argument.
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  case paramStr(1)
  of "page": writePage()
  of "drive": runDrive()
  of "measure": runMeasure()
  of "recount": recount()
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
