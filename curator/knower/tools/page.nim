## Build page of forecasts and drive it: `nim r tools/page.nim <page|drive>`, from project
##     directory.
##
##   |---------|----------------------------------------------------------------------------|
##   | Command | Effect                                                                     |
##   |---------|----------------------------------------------------------------------------|
##   | page    | read logs of claims of tree, fill their figures, words of `app/shown.nim`, |
##   |         | title and path of tables of pages and each font face of store into         |
##   |         | `pages/forecasts.html`, and write `build/page/forecasts.html`              |
##   | drive   | build page, one in false voice and one of figures at their ends, hold      |
##   |         | title of page to one that `koch name-pages` prints, run                    |
##   |         | `tests/browser/suite_page.nim` in each mode, collect strings that page     |
##   |         | draws, and write `build/font-faces/written.json` for `koch drive`          |
##   |---------|----------------------------------------------------------------------------|
##   Exit: 0 done, 1 build or drive failed, 2 usage error.
##
##   Sibling: `curator/teacher/tools/page.nim`, whose steps of build and collection this file
##       takes.
##     Each project drives its own pages, as D1 on #1058 ruled (II.9).
##     Fix to one is finished only when other is checked.
##     This page runs no script, so its build compiles none, and draws each part itself.
##
##   Page ships each font face whole, as `data:` source (Article X.8, CONTRIBUTOR.md, Pages and
##       assets), since it loads nothing else.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

from std/xmltree import escape
import std/[base64, json, options, os, osproc, sequtils, tables]
import std/strutils except escape

from ../../overseer/src/homes import above, bar, pagesProject, titlePath
from ../../overseer/src/tree import readTree
import ../app/[drawing, shown]
import ../src/knower/claims_page
import ../tests/browser/figures_extreme
import ./drive


type
  Kind {.pure.} = enum  ## Define pages of build: one that ships, and two that drive alone reads.
    Shipped, False, Extreme

  Place = object
    ## Define place of page among pages of repository, as tables of pages give it.
    path: string  ## Hold path over its name as HTML, with link to each page above it.
    title: string  ## Hold its title, which is its whole path as text.
    name: string  ## Hold its own name, which closes its title.

const  #  Fix paths, tokens and names of page build and drive.
  USAGE = "Usage: nim r tools/page.nim <page|drive>\n"  ## Hold text printed on usage error.
  ROOT_TREE = ".." / ".."  ## Hold root of repository, whose logs and tables of pages page reads.
  DIRECTORY_PROJECT = "curator/knower"  ## Hold folder of project under that root.
  ROOT_BUILT = "build"  ## Hold root of each file page build and drive write; git ignores it.
  PATH_SHELL = "pages" / "forecasts.html"  ## Hold source of page, with tokens build fills.
  PATH_COLLECTOR = "tools" / "drive" / "collector.nim"
    ## Hold source of collector drive runs in page.
  PATH_SUITE = "tests" / "browser" / "suite_page.nim"  ## Hold source of suite drive runs on page.
  DIRECTORY_PAGE = ROOT_BUILT / "page"  ## Hold directory of built page.
  PATH_PAGE = DIRECTORY_PAGE / "forecasts.html"  ## Hold page as built, which ships.
  LUT_PATH_BY_KIND: array[Kind, string] = [
    PATH_PAGE,
    DIRECTORY_PAGE / "forecasts_false.html",
    DIRECTORY_PAGE / "forecasts_extreme.html",
  ]  ## Hold page of each kind as built: in words of table, in false voice, and of `figuresExtreme`.
  DIRECTORY_DRIVE = ROOT_BUILT / "drive"
    ## Hold directory drive serves files of, collector among them.
  DIRECTORY_FONT_FACES = ROOT_BUILT / "font-faces"  ## Hold directory `koch drive` reads.
  PATH_CONTROL = DIRECTORY_FONT_FACES / "control.html"  ## Hold control page `koch drive` writes.
  PATH_WRITTEN = DIRECTORY_FONT_FACES / "written.json"
    ## Hold path of what collector read, for `koch drive`.
  DIRECTORY_FILES = "files"  ## Hold directory of font files, under `DIRECTORY_FONT_FACES`.
  PAGE_CONTROL = "control"  ## Name `written.json` gives control page.
  PAGE_FORECASTS = "forecasts"  ## Name `written.json` gives page of forecasts.
  PATH_KOCH = ".." / ".." / "koch.nim"  ## Hold koch, which serves store.
  SEPARATOR = " › "  ## Hold mark between two names of title, as `homes.nim` of overseer writes it.
  VARIABLE_CHROMIUM = "KNOWER_CHROMIUM"  ## Hold variable that names Chromium to drive with.
  FILE_CHROMIUM = "chrome-headless-shell-linux64-153.0.8010.12.zip"  ## Hold Chromium of store.
  DIRECTORY_CHROMIUM = ROOT_BUILT / "chromium"  ## Hold directory Chromium of store unpacks into.
  PATH_CHROMIUM_UNPACKED = DIRECTORY_CHROMIUM / "chrome-headless-shell-linux64" /
      "chrome-headless-shell"
    ## Hold binary of Chromium of store, once unpacked.
  TOKEN_EMBED = "@EMBED:"  ## Hold token of font face in shell: `@EMBED:<file>@`.
  TOKEN_WORD = "@WORD:"  ## Hold token of words in shell: `@WORD:<Message>@`.
  TOKEN_PART = "@PART:"  ## Hold token of part that `app/drawing.nim` draws: `@PART:<Part>@`.
  TOKEN_LANGUAGE = "@LANGUAGE@"  ## Hold token of tag of language in shell.
  TOKEN_PATH = "@PATH@"  ## Hold token of path over name of page in shell (`Place`).
  TOKEN_TITLE = "@TITLE@"  ## Hold token of title of page in shell.
  TOKEN_NAME = "@NAME@"  ## Hold token of name of page in shell.
  RUNS_SUITE = [
    (mode: "words", kind: Kind.Shipped, width: 360, height: 780),
    (mode: "words", kind: Kind.Shipped, width: 720, height: 900),
    (mode: "words", kind: Kind.Shipped, width: 901, height: 900),
    (mode: "words", kind: Kind.Shipped, width: 1600, height: 1000),
    (mode: "marks", kind: Kind.Shipped, width: 360, height: 780),
    (mode: "marks", kind: Kind.Shipped, width: 1280, height: 900),
    (mode: "themes", kind: Kind.Shipped, width: 1280, height: 900),
    (mode: "false", kind: Kind.False, width: 360, height: 780),
    (mode: "false", kind: Kind.False, width: 901, height: 900),
    (mode: "words", kind: Kind.Extreme, width: 360, height: 780),
    (mode: "words", kind: Kind.Extreme, width: 720, height: 900),
    (mode: "words", kind: Kind.Extreme, width: 901, height: 900),
    (mode: "words", kind: Kind.Extreme, width: 1600, height: 1000),
    (mode: "marks", kind: Kind.Extreme, width: 360, height: 780),
    (mode: "marks", kind: Kind.Extreme, width: 901, height: 900),
  ]
    ## Hold each run of suite: mode, page and size of window.
    ##   Phone comes first, then pane beside chat, then narrowest window where rows of table stand
    ##       as rows, and widest one.



#[ Build ]#

proc digestText(text: string): string =
  ## Read SHA-256 of text, as `sha256sum` prints it.
  let (output, code) = execCmdEx("sha256sum", input = text)
  if code != 0: raise newException(OSError, "Digest should be read; got `" & output & "`.")
  output.splitWhitespace[0]


proc commitLogs(): string =
  ## Name commit whose tree holds logs that page reads.
  ##   Cost: row that no commit holds yet is read too, and page then names commit before it.
  let (output, code) = execCmdEx("git -C " & quoteShell(ROOT_TREE) & " rev-parse --short=9 HEAD")
  if code != 0: raise newException(OSError, "Commit should be read; got `" & output & "`.")
  output.strip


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


proc placePage(): Place =
  ## Read title of page from tables of pages of tree, path over its name, and that name.
  ##   Title and path are those that `koch name-pages` prints, since both come from `homes.nim`.
  let
    tree = ROOT_TREE.readTree
    (pages, above) = (tree.pagesProject(DIRECTORY_PROJECT), tree.above(DIRECTORY_PROJECT))
  if pages.len == 0 or above.repository.len == 0:
    raise newException(ValueError, "Tables should name this page and page of repository; got `" &
        $pages.len & "` pages and address `" & above.repository & "`.")
  let title = DIRECTORY_PROJECT.titlePath(pages, 0)
  Place(
    path: DIRECTORY_PROJECT.bar(pages, 0, above),
    title: title,
    name: title.split(SEPARATOR)[^1],
  )


proc filledPage(
  shell: string;
  place: Place;
  page: FiguresPage;
  voice: Voice;
  commit: string;
  faces: Table[string, string]
): string =
  ## Fill shell: place of page, words, parts, tag of language and font faces; refuse token left
  ##     unfilled.
  # Drop comment that opens shell, since it spells tokens and ships to nobody.
  let (opens, closes) = (shell.find("<!--"), shell.find("-->"))
  result = shell[0..<opens] & shell[closes+4..^1]

  # Fill place of page, words, parts and tag of language; name typed in place of token is refused.
  for token in [TOKEN_PATH, TOKEN_TITLE, TOKEN_NAME]:
    if token notin result: raise newException(ValueError, "Shell should hold `" & token & "`.")
  result = result.multiReplace((TOKEN_PATH, place.path), (TOKEN_TITLE, escape(place.title)),
    (TOKEN_NAME, escape(place.name)))
  for name in result.tokensAsked(TOKEN_WORD):
    let words = voice.words(parseEnum[Message](name))
    result = result.replace(TOKEN_WORD & name & "@", escape(words))
  for name in result.tokensAsked(TOKEN_PART):
    let drawn = parseEnum[Part](name).draw(page, voice, commit)
    result = result.replace(TOKEN_PART & name & "@", drawn)
  result = result.replace(TOKEN_LANGUAGE, $voice.language)

  # Fill font faces last, so that no search reads their bytes.
  for token in [TOKEN_WORD, TOKEN_PART, TOKEN_LANGUAGE, TOKEN_PATH, TOKEN_TITLE, TOKEN_NAME]:
    if token in result: raise newException(ValueError, "Token `" & token & "` should be filled.")
  for name, bytes in faces:
    result = result.replace("url(" & TOKEN_EMBED & name & "@)",
        "url(data:" & mediaType(name) & ";base64," & encode(bytes) & ")")
  if TOKEN_EMBED in result:
    raise newException(ValueError, "Token `" & TOKEN_EMBED & "` should be filled.")


proc writePages(kinds: openArray[Kind]) =
  ## Build page of each kind, write it, and print its path and digest.
  let page = ROOT_TREE.figuresTree
  if page.isNone: raise newException(ValueError, "Logs of tree should hold one judgement.")
  let
    shell = readFile(PATH_SHELL)
    place = placePage()
    faces = shell.fontFaces
    commit = commitLogs()
  createDir(DIRECTORY_PAGE)
  for kind in kinds:
    let
      voice = Voice(language: LANGUAGE_PAGE, is_dressed: kind == Kind.False)
      figures = (if kind == Kind.Extreme: figuresExtreme() else: page.get)
      text = shell.filledPage(place, figures, voice, commit, faces)
      path = LUT_PATH_BY_KIND[kind]
    if (voice.countShown(CLAIMS_MOST) in text) != (kind == Kind.Extreme):
      raise newException(ValueError, "Page `" & $kind & "` should show figures of its own kind.")
    writeFile(path, text)
    echo path
    echo "sha256 ", text.digestText, ", bytes ", text.len



#[ Drive ]#

proc compileScripts(scripts: openArray[tuple[source, output: string]]): int =
  ## Compile each script of drive to JavaScript, all at once; exit code of first that failed.
  var compilers: seq[Process]
  for (source, output) in scripts:
    createDir(output.parentDir)
    compilers.add startProcess(
      getCurrentCompilerExe(),
      args = ["js", "--hints:off", "--out:" & output, "--nimcache:" & output & ".cache", source],
      options = {poParentStreams},
    )
  for i, compiler in compilers:
    let code = compiler.waitForExit
    compiler.close
    if code == 0: continue
    stderr.writeLine "Compile of `" & scripts[i].source & "` failed; got exit `" & $code & "`."
    if result == 0: result = code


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


proc runSuite(chromium: string; kind: Kind; mode: string; width, height: int): bool =
  ## Run suite on page of kind in mode, and print what it logged; tell whether it passed.
  ##   Suite is only script of page, and stands at its end.
  let
    suite = "<script>\n" & readFile(DIRECTORY_DRIVE / "suite_page.js") & "\n</script></body>"
    whole = readFile(LUT_PATH_BY_KIND[kind])
      .replace("<body>", "<body data-mode=\"" & mode & "\">")
      .replace("</body>", suite)
    run = chromium.runPage(whole, DIRECTORY_DRIVE, width, height)
  echo "Page `", kind, "`, mode `", mode, "`, window ", width, " by ", height, ":"
  for line in run.lines: echo line
  result = run.code == 0
  if not result:
    stderr.writeLine "Suite of page `" & $kind & "` should pass in mode `" & mode &
        "`; got exit `" & $run.code & "`."


proc isTitledByKoch(): bool =
  ## Tell whether page that ships has title that `koch name-pages` prints for it.
  ##   Build cuts last name of path from title, so suite of page compares that name with itself.
  ##     Here koch gives title, and suite then holds path to it.
  let
    (output, code) = execCmdEx("nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) &
      " name-pages " & DIRECTORY_PROJECT & " --root:" & quoteShell(ROOT_TREE))
    title = "<title>" & escape(output.splitLines[0]) & "</title>"
  result = code == 0 and title in readFile(PATH_PAGE)
  if not result:
    stderr.writeLine "Page should have title that `koch name-pages` prints; got exit `" & $code &
      "` and `" & output.strip & "`."


proc prepareDrive(): string =
  ## Build page of each kind, suite and collector, and give Chromium; empty where any of them fails.
  let scripts = [
    (PATH_COLLECTOR, DIRECTORY_DRIVE / "collector.js"),
    (PATH_SUITE, DIRECTORY_DRIVE / "suite_page.js"),
  ]
  if compileScripts(scripts) != 0: return ""
  writePages(toSeq(Kind))
  findChromium()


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

  # Hold title, then run every mode, so that one run of drive shows each failure.
  if not isTitledByKoch(): result = 1
  for run in RUNS_SUITE:
    if not chromium.runSuite(run.kind, run.mode, run.width, run.height): result = 1
  if result != 0: return result

  # Collect page, then control page that `koch drive` writes, which must declare no font face.
  removeDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)
  createDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)
  var written = newJObject()
  let page_collected = chromium.collectPage
  if page_collected.isNil: return 1
  written[PAGE_FORECASTS] = page_collected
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


proc main(): int =
  ## Dispatch command named as first argument.
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  case paramStr(1)
  of "page":
    writePages([Kind.Shipped])
    0
  of "drive": runDrive()
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
