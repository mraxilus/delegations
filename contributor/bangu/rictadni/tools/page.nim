## Build tag page and drive it: `nim r tools/page.nim <page|translations|drive|recount|shot>`,
##     from project directory.
##
##   |--------------|-------------------------------------------------------------------------|
##   | Command      | Effect                                                                  |
##   |--------------|-------------------------------------------------------------------------|
##   | page         | compile `app/page.nim` to JavaScript, inline it, shared style with its  |
##   |              | font faces of store, words of `app/words.nim`, worked example `alice`,  |
##   |              | each work fetched, and title and path of `koch name-pages` into         |
##   |              | `pages/tagger.html`, and write `build/page/tagger.html`                 |
##   | translations | fetch each work of `NAMES_WORKS` into `build/translations/`, and check  |
##   |              | its digest; exit 1 where work moved from its pin                        |
##   | drive        | build page, run `tests/browser/suite_page.nim` in it in each mode, and  |
##   |              | in page of stretched words at each width; hold its acts to what         |
##   |              | `tests/costs_page.nim` says that they cost; run collector on page and   |
##   |              | on control page of `koch drive` in Chromium, and write                  |
##   |              | `build/font-faces/written.json` for `koch drive`                        |
##   | recount      | build page, and write what its acts cost to `tests/costs_page.nim`      |
##   | shot         | build page, bring it to state of `tools/drive/shot.nim`, and write its  |
##   |              | screenshot to `build/page/shot.png`, for card of page of domain         |
##   |--------------|-------------------------------------------------------------------------|
##   Exit: 0 done, 1 build or drive failed, 2 usage error.
##
##   Runs as own program, so build script imports no package (header of `tools/build.nim` says why).
##   Style is `ricysoho/style`, one for each page of lojban projects, as #1605D4 ruled.
##   Work is sample of menu that git may hold no copy of, i.e. Alice, as #819D3 ruled.
##     Its text comes from `tools/translations` of `ricysoho`, and `tools/lines` lays it out.
##       Both come by path into its clone, as `tools/lists.nim` reads its lists.
##     Page of build on runner holds no work, since runner fetches none.
##     `works` takes nothing from build of page of `ricysoho`, as D1 on #1058 ruled (#2033).
##   Siblings: `ricysoho/tools/page.nim` and `ricysoho/tools/browser.nim`.
##   This file takes their steps of build and collection (II.9).
##   Each project drives its own pages, as D1 on #1058 ruled.
##   Copy takes fix of original when pin of `ricysoho` moves.
##   Page ships each font face whole, as `data:` source (Article X.8, CONTRIBUTOR.md, Pages and
##       assets).
##   It does so since store serves them and page loads nothing else.
##     Cost: page holds about 6.7 MiB, more than half of it font faces; ceiling of Artifact page is
##         16 MiB.
##   Script may never hold `</script`, since it would close element it stands in; build refuses.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[base64, json, options, os, osproc, sequtils, strutils, tables]

import ricysoho/style

from ../dependencies/ricysoho/contributor/bangu/ricysoho/tools/lines import toText
from ../dependencies/ricysoho/contributor/bangu/ricysoho/tools/translations import
  DIRECTORY_TRANSLATIONS, TRANSLATIONS, fetchTranslation, readTranslation
import ../app/words
import ../src/rictadni/suggestions
import ./[drive, examples]


type  #  Define what build compiles, and what it puts in menu.
  Job = object  ## Define one module to compile to JavaScript.
    source: string  ## Hold path of module.
    output: string  ## Hold path of script it becomes.
    flags: seq[string]  ## Hold flags of this compile alone.

  Work = object
    ## Define sample of menu that person fetched, as page shows it; suite builds one (`test_page`).
    name*: string  ## Hold its name, which thing takes too.
    text*: string  ## Hold its text, as `toText` lays it out; blank line parts two paragraphs.
    source*: string  ## Hold who made it, and where.

  Place = object
    ## Define place of page among pages of repository, as `koch name-pages` prints it; suite builds
    ##   one (`test_page`).
    title*: string  ## Hold its whole path in words, which tab of browser shows.
    path*: string  ## Hold path over its name as HTML, with link to each page above it.

const  #  Fix paths, tokens and names of page build and drive.
  USAGE = "Usage: nim r tools/page.nim <page|translations|drive|recount|shot>\n"
    ## Hold text printed on usage error.
  ROOT_BUILT = "build"  ## Hold root of each file page build and drive write; git ignores it.
  PATH_SHELL = "pages" / "tagger.html"  ## Hold source of page, with tokens build fills.
  PATH_ENTRY = "app" / "page.nim"  ## Hold source of script of page.
  PATH_COLLECTOR = "tools" / "drive" / "collector.nim"
    ## Hold source of collector drive runs in page.
  PATH_ACTS_SHOT = "tools" / "drive" / "shot.nim"
    ## Hold source of what person did before screenshot was taken.
  PATH_SUITE = "tests" / "browser" / "suite_page.nim"  ## Hold source of suite drive runs on page.
  PATH_GUARD = "tests" / "browser" / "guard_page.nim"  ## Hold suite that holds costs of page.
  PATH_PROBES = "tests" / "probes_page.nim"  ## Hold program that works page, act by act.
  PATH_COSTS = "tests" / "costs_page.nim"  ## Hold counts that guard compares with.
  COMMAND_RECOUNT = "dependencies" / "ricysoho" / "contributor" / "common" / "tallier" / "tools" /
      "guard.nim"
    ## Hold command of `tallier` that writes counts; its folder stands in clone of `ricysoho`.
  MODES_SUITE = ["runtime", "answered", "none", "unread", "served", "server"]
    ## Hold each mode suite runs page in.
  DEFINE_STRETCHED = "-d:rictadni.stretched=true"
    ## Hold flag that gives each message longer and in brackets (`app/words.nim`).
  WIDTHS_STRETCHED = [1280, 390]
    ## Hold widths of window that suite reads stretched words at: small laptop, and phone.
    ##   Style of page changes at 760 px, so each form of it is read.
  HEIGHT_WINDOW = 844  ## Hold height of window of each run of suite, i.e. of phone 390 px wide.
  WIDTH_WINDOW = WIDTHS_STRETCHED[0]  ## Hold width of window of each run on page as it ships.
  DIRECTORY_PAGE = ROOT_BUILT / "page"  ## Hold directory of built page and its script.
  PATH_COMPILED = DIRECTORY_PAGE / "page.js"  ## Hold script of page, compiled.
  PATH_PAGE* = DIRECTORY_PAGE / "tagger.html"
    ## Hold page as built, which `suggester serve` serves.
  DIRECTORY_DRIVE = ROOT_BUILT / "drive"
    ## Hold directory drive serves files of, collector among them.
  PATH_SUITE_COMPILED = DIRECTORY_DRIVE / "suite.js"  ## Hold script of suite, compiled.
  PATH_SUITE_STRETCHED = DIRECTORY_DRIVE / "suite_stretched.js"
    ## Hold script of suite that expects stretched words.
  PATH_PAGE_STRETCHED = DIRECTORY_DRIVE / "page_stretched.js"
    ## Hold script of page that shows stretched words.
  PATH_PAGE_COUNTED = DIRECTORY_DRIVE / "page_counted.html"
    ## Hold page whose acts guard counts, as host wraps it.
  PLACE_COUNTED = Place(title: "rictadni", path: "<nav>rictadni</nav>")
    ## Hold place of that page, which stays where koch names other.
  PATH_SHOT = DIRECTORY_PAGE / "shot.png"
    ## Hold screenshot, which stands beside published page and never in repository.
  SIZE_SHOT = "1280,800"  ## Hold width and height of screenshot, as `GUIDE.md` gives them.
  MS_SHOT = 5_000
    ## Hold time that Chromium lets page have by its own clock, which runs as fast as it can.
  DIRECTORY_FONT_FACES = ROOT_BUILT / "font-faces"  ## Hold directory `koch drive` reads.
  PATH_CONTROL = DIRECTORY_FONT_FACES / "control.html"  ## Hold control page `koch drive` writes.
  PATH_WRITTEN = DIRECTORY_FONT_FACES / "written.json"
    ## Hold path of what collector read, for `koch drive`.
  DIRECTORY_FILES = "files"  ## Hold directory of font files, under `DIRECTORY_FONT_FACES`.
  PAGE_CONTROL = "control"  ## Name `written.json` gives control page.
  PAGE_TAGGER = "tagger"  ## Name `written.json` gives tag page.
  PATH_KOCH = ".." / ".." / ".." / "koch.nim"
    ## Hold koch, which serves store and names place of page.
  VARIABLE_CHROMIUM = "RICTADNI_CHROMIUM"  ## Hold variable that names Chromium to drive with.
  FILE_CHROMIUM = "chrome-headless-shell-linux64-153.0.8010.12.zip"  ## Hold Chromium of store.
  DIRECTORY_CHROMIUM = ROOT_BUILT / "chromium"  ## Hold directory Chromium of store unpacks into.
  PATH_CHROMIUM_UNPACKED = DIRECTORY_CHROMIUM / "chrome-headless-shell-linux64" /
      "chrome-headless-shell"
    ## Hold binary of Chromium of store, once unpacked.
  TOKEN_EMBED = "@EMBED:"  ## Hold token of font face in shared style: `@EMBED:<file>@`.
  TOKEN_STYLE = "@STYLE@"  ## Hold token of shared style in shell.
  STYLE_PAGE = STYLE_SHARED & STYLE_SIDE
    ## Hold style that page shares with other lojban pages: that of each one, then its sidebar.
  TOKEN_SCRIPT = "@SCRIPT@"  ## Hold token of script in shell.
  TOKEN_EXAMPLE_TEXT = "@EXAMPLE_TEXT@"  ## Hold token of text of worked example in shell.
  TOKEN_EXAMPLE_ANSWER = "@EXAMPLE_ANSWER@"  ## Hold token of answer of worked example in shell.
  TOKEN_WORKS = "@WORKS@"  ## Hold token of works fetched, as JSON, in shell.
  TOKEN_TITLE = "@TITLE@"  ## Hold token of title of page in shell (`Place`).
  TOKEN_PATH = "@PATH@"  ## Hold token of path over name of page in shell (`Place`).
  NAMES_WORKS = [("alis", "la .alis.")]
    ## Hold each work of menu: its name in `TRANSLATIONS`, and name that menu shows.
  NAME_EXAMPLE = "alice"  ## Hold worked example page shows before any text is asked.
  SKELETON_HOSTED = (
    "<!doctype html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" " &
    "content=\"width=device-width, initial-scale=1\"></head><body>",
    "</body></html>",
  )
    ## Hold skeleton host of Artifact wraps page in; shell holds none, so drive wraps it alike.


static:  # Refuse work that parser has no translation of, as where it renames one.
  for (name_translation, _) in NAMES_WORKS:
    doAssert TRANSLATIONS.anyIt(it.name == name_translation),
      "Work should be translation of `ricysoho`; got `" & name_translation & "`."



#[ Build ]#

proc compileJs(jobs: openArray[Job]): bool =
  ## Compile each module to JavaScript in release mode, all at once; false where one fails.
  ##   JavaScript backend writes no cache, so two jobs of one module share nothing.
  var processes: seq[Process]
  for job in jobs:
    createDir(job.output.parentDir)
    processes.add startProcess(
      getCurrentCompilerExe(),
      args = @["js", "--hints:off", "-d:release", "--out:" & job.output] & job.flags &
          @[job.source],
      options = {poParentStreams},
    )
  result = true
  for k, process in processes:
    let code = process.waitForExit
    process.close
    if code == 0: continue
    stderr.writeLine "Compile of `" & jobs[k].source & "` failed; got exit `" & $code & "`."
    result = false


proc digestText(text: string): string =
  ## Read SHA-256 of text, as `sha256sum` prints it.
  let (output, code) = execCmdEx("sha256sum", input = text)
  if code != 0: raise newException(OSError, "Digest should be read; got `" & output & "`.")
  output.splitWhitespace[0]


func fontFacesAsked(shell: string): seq[string] =
  ## Read file of each font face shell asks for, once each, in order.
  var at = shell.find(TOKEN_EMBED)
  while at >= 0:
    let close = shell.find('@', at + TOKEN_EMBED.len)
    if close < 0: break
    let name = shell[at+TOKEN_EMBED.len..<close]
    if name.len > 0 and '<' notin name and name notin result: result.add name
    at = shell.find(TOKEN_EMBED, close + 1)


func mediaType(name: string): string =
  ## Give media type of font file by its extension.
  if name.endsWith(".woff2"): "font/woff2" else: "font/ttf"


proc fontFaces(shell: string): Table[string, string] =
  ## Fetch each font face shell asks for from store, by `koch fetch-assets`; bytes by file.
  let
    names = shell.fontFacesAsked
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
  ## Ask `koch name-pages` for title of page and path over its name.
  ##   It prints title, address and path of each page, and project has one.
  ##   Sibling: `placePage` of `ricysoho/tools/page.nim` (II.9).
  let
    root = PATH_KOCH.parentDir.absolutePath
    (output, code) = execCmdEx("nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) &
        " name-pages " & quoteShell(getCurrentDir().relativePath(root)) & " " &
        quoteShell("--root:" & root))
    lines = output.strip.splitLines.mapIt(it.strip)
  if code != 0 or lines.len != 3 or lines.anyIt(it.len == 0):
    raise newException(OSError, "`koch name-pages` should print title, address and path of one " &
        "page; got exit `" & $code & "`: `" & output.strip & "`.")
  Place(title: lines[0], path: lines[2])


func filledWords(shell: string, language: Language): string =
  ## Write words of message that each mark of shell names: in its attribute, or in its element.
  ##   Refuse mark that names no message, and marked element that is not empty.
  result = shell
  for attribute in ATTRIBUTES_WORDS:
    let mark = " data-word-" & attribute & "=\""
    var at = result.find(mark)
    while at >= 0:
      let
        close = result.find('"', at + mark.len)
        message = parseEnum[Message](result[at+mark.len..<close])
        filled = " " & attribute & "=\"" & message.words(language).escapeMarkup & "\""
      result.insert(filled, close + 1)
      at = result.find(mark, close + filled.len)
  const mark = " data-word=\""
  var at = result.find(mark)
  while at >= 0:
    let
      close = result.find('"', at + mark.len)
      message = parseEnum[Message](result[at+mark.len..<close])
      start = result.find('>', close) + 1
    if not result.continuesWith("</", start):
      raise newException(ValueError, "Element of message should be empty, since build writes its " &
          "words; got `" & $message & "`.")
    result.insert(message.words(language).toMarkup, start)
    at = result.find(mark, start)


func filledTokens(shell, script, works: string; place: Place): string =
  ## Fill shared style, script, works as JSON, place of page and worked example `NAME_EXAMPLE` into
  ##   shell, each as content of its element.
  ##   Refuse shell that holds token other than once in header comment and once in element.
  ##   Apart from font faces, so suite fills real shell with no store (`test_page.nim`).
  var example = EXAMPLES[0]
  for each in EXAMPLES:
    if each.name == NAME_EXAMPLE: example = each
  result = shell
  for (token, text) in {
    TOKEN_STYLE: STYLE_PAGE,
    TOKEN_SCRIPT: script,
    TOKEN_EXAMPLE_TEXT: example.argument.escapeMarkup,
    TOKEN_EXAMPLE_ANSWER: example.answer.escapeMarkup,
    TOKEN_WORKS: works.escapeMarkup,
    TOKEN_TITLE: place.title.escapeMarkup,
    TOKEN_PATH: place.path,
  }:
    if result.count(">" & token & "<") != 1 or result.count(token) != 2:
      raise newException(ValueError, "Shell should hold token `" & token & "` once in header " &
          "comment and once as content of its element.")
    result = result.replace(">" & token & "<", ">" & text & "<")


proc works(root: string): seq[Work] =
  ## Read each work that stands under root and has digest of its pin.
  ##   Sibling: `works` of `ricysoho/tools/page.nim`, whose page shows same works (II.9).
  ##   `toText` lays text out as each sample shared by Lojban pages is: line for each sentence.
  for (name_translation, name) in NAMES_WORKS:
    for translation in TRANSLATIONS:
      if translation.name != name_translation: continue
      let paragraphs = translation.readTranslation(root)
      if paragraphs.isNone: continue
      result.add Work(name: name, text: paragraphs.get.toText,
          source: translation.title & ", " & translation.url)


proc toJson(works: openArray[Work]): string =
  ## Write name, text and source of each work as JSON, for script of page.
  var nodes = newJArray()
  for work in works: nodes.add %*{"name": work.name, "text": work.text, "source": work.source}
  $nodes


proc refused(works: openArray[Work], root: string): seq[string] =
  ## List file of each work that stands under root and that reader left out, since its digest is
  ##   not that of its pin.
  for (name_translation, name) in NAMES_WORKS:
    let path = DIRECTORY_TRANSLATIONS / name_translation & ".html"
    var is_read = false
    for work in works:
      if work.name == name: is_read = true
    if fileExists(root / path) and not is_read: result.add path


proc builtPage(script: string, works: openArray[Work], place: Place): string =
  ## Fill shell: words and tokens, then each font face of shared style as `data:` source.
  ##   Refuse token left unfilled.
  ##   Font faces go last, so no other step reads their bytes.
  if "</script" in script.toLowerAscii:
    raise newException(ValueError, "Script should never close its element; it would close " &
        "element it stands in.")
  result = readFile(PATH_SHELL).filledWords(LANGUAGE_PAGE)
      .filledTokens(script, works.toJson, place)
  for name, bytes in result.fontFaces:
    result = result.replace("url(" & TOKEN_EMBED & name & "@)",
        "url(data:" & mediaType(name) & ";base64," & encode(bytes) & ")")
  if "url(" & TOKEN_EMBED in result:
    raise newException(ValueError, "Style should hold no font face build fills no more.")


proc writePage(): int =
  ## Compile script, build page, write it, and print its path, digest and size, and works it holds.
  ##   Page is right without work, as that of runner is, so work refused is named and fails nothing.
  if not compileJs([Job(source: PATH_ENTRY, output: PATH_COMPILED)]): return 1
  let
    works = works(getCurrentDir())
    page = builtPage(readFile(PATH_COMPILED), works, placePage())
  writeFile(PATH_PAGE, page)
  echo PATH_PAGE
  echo "sha256 ", page.digestText, ", bytes ", page.len
  echo "works fetched: ", (if works.len > 0: works.mapIt(it.name).join(", ") else: "none")
  for path in works.refused(getCurrentDir()):
    stderr.writeLine "Work should have digest of its pin in `ricysoho`; page leaves out `" & path &
        "`."



proc fetchWorks(): int =
  ## Fetch each work of `NAMES_WORKS`, and check its digest; 1 where one moved from its pin.
  ##   Sibling: `writeWorks` of `rictaigau/tools/page.nim`, whose page shows same work (II.9).
  for translation in TRANSLATIONS:
    if not NAMES_WORKS.anyIt(it[0] == translation.name): continue
    let digest = translation.fetchTranslation(getCurrentDir())
    echo translation.name, " ", digest
    if digest == translation.digest: continue
    stderr.writeLine "Work should have digest of its pin in `ricysoho`; got `" & digest &
        "` for `" & translation.name & "`."
    result = 1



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
    run = chromium.runPage(page.replace("</body>", script & "</body>"), DIRECTORY_DRIVE)
  for line in run.lines: echo line
  if run.code != 0 or "/collected" notin run.posted: return nil
  run.posted["/collected"].parseJson


proc passesSuite(chromium, page, suite: string, width: int): bool =
  ## Run suite on page in each mode, before script of page, in window of width; each passes.
  ##   Print what suite logged.
  ##   Suite runs inside function of its own.
  ##     It does so since each program Nim compiles to JavaScript declares same global names.
  ##     So second program on page would replace those of first.
  result = true
  let
    at = page.rfind("<script>")
    script = "<script>(function () {\n" & suite & "\n})();</script>"
    window = "--window-size=" & $width & "," & $HEIGHT_WINDOW
  for mode in MODES_SUITE:
    let
      body = "<body data-mode=\"" & mode & "\" data-width=\"" & $width & "\">"
      hosted = SKELETON_HOSTED[0].replace("<body>", body) & page[0..<at] &
          script & page[at .. ^1] & SKELETON_HOSTED[1]
      run = chromium.runPage(hosted, DIRECTORY_DRIVE, flags = [window])
    for line in run.lines: echo line
    if run.code != 0:
      stderr.writeLine "Suite of page should pass in mode `" & mode & "` at width `" & $width &
          "`; got exit `" & $run.code & "`."
      result = false


proc passesSuites(chromium: string): bool =
  ## Run suite on page as it ships, then on page of stretched words at each width.
  ##   Second page is first with script of other words, which draws them over those of build.
  let
    page = readFile(PATH_PAGE)
    page_stretched = page.replace(readFile(PATH_COMPILED), readFile(PATH_PAGE_STRETCHED))
    suite_stretched = readFile(PATH_SUITE_STRETCHED)
  result = chromium.passesSuite(page, readFile(PATH_SUITE_COMPILED), WIDTH_WINDOW)
  for width in WIDTHS_STRETCHED:
    if not chromium.passesSuite(page_stretched, suite_stretched, width): result = false


proc writePageCounted() =
  ## Write page whose acts are counted: as it ships, but with no work fetched and with fixed place.
  ##   Work stands on machine of person alone, and place comes from koch, so neither moves count.
  writeFile(PATH_PAGE_COUNTED, SKELETON_HOSTED[0] &
      builtPage(readFile(PATH_COMPILED), [], PLACE_COUNTED) & SKELETON_HOSTED[1])


proc runGuard(chromium: string): int =
  ## Hold acts of page to what they cost before; exit code of guard.
  ##   Baseline is of Chromium of store, so guard says that it did not run where person names other.
  if getEnv(VARIABLE_CHROMIUM).len > 0:
    echo "Guard counts in Chromium of store alone, so it did not run in that of `" &
        VARIABLE_CHROMIUM & "`."
    return 0
  writePageCounted()
  execCmd("nim r --hints:off " & [PATH_GUARD, chromium, PATH_PAGE_COUNTED].quoteShellCommand)


proc recount(): int =
  ## Build page, and write what its acts cost to `PATH_COSTS`, by command of `tallier`.
  if writePage() != 0: return 1
  delEnv(VARIABLE_CHROMIUM)  # Counts are of Chromium of store.
  let chromium = findChromium()
  if chromium.len == 0: return 1
  createDir(DIRECTORY_DRIVE)
  writePageCounted()
  result = execCmd("nim r --hints:off " & [
    COMMAND_RECOUNT, "--chromium:" & chromium.absolutePath, "--page:" & PATH_PAGE_COUNTED,
    PATH_PROBES, PATH_COSTS,
  ].quoteShellCommand)
  if result != 0: return

  # Break line that names browser, since `tallier` writes it wider than 100 characters (#2221).
  const flag = "--font-render-hinting"
  writeFile(PATH_COSTS, readFile(PATH_COSTS).replace(flag, "\" &\n    \"" & flag))


proc takeShot(): int =
  ## Build page, and write screenshot of it once person tagged thing there; exit code.
  ##   Drive runs Chromium (`runPage`), so profile is fresh, run is bounded and no process stays.
  ##     Tags of profile that stayed would turn each click of `shot.nim` into removal.
  ##   Cost: drive drops what Chromium prints, so failure names no reason.
  if writePage() != 0: return 1
  let acts = DIRECTORY_DRIVE / "shot.js"
  if not compileJs([Job(source: PATH_ACTS_SHOT, output: acts)]): return 1
  let chromium = findChromium()
  if chromium.len == 0: return 1

  # Add acts in function of their own, as suite of page is added, since both declare same names.
  #   Host of published page gives runtime, so empty one makes page name who answers it there.
  let page = SKELETON_HOSTED[0] & "<script>window.claude = {};</script>" & readFile(PATH_PAGE) &
      "<script>(function () {\n" & readFile(acts) & "\n})();</script>" & SKELETON_HOSTED[1]
  removeFile(PATH_SHOT)
  discard chromium.runPage(page, DIRECTORY_DRIVE, flags = [
    "--window-size=" & SIZE_SHOT, "--hide-scrollbars", "--virtual-time-budget=" & $MS_SHOT,
    "--screenshot=" & PATH_SHOT.absolutePath,
  ])
  if not PATH_SHOT.fileExists:
    stderr.writeLine "Chromium should write screenshot before " & $TIMEOUT_PAGE &
        "; got none at `" & PATH_SHOT & "`."
    return 1
  echo PATH_SHOT


proc runDrive(): int =
  ## Build page, run its suite and its guard, collect it and control page of `koch drive`, and
  ##   write `written.json`. Exit 1 where build, suite, guard, collector or control page fails.

  # Build page, then each script that drive adds, at once.
  if writePage() != 0: return 1
  if not compileJs([
    Job(source: PATH_COLLECTOR, output: DIRECTORY_DRIVE / "collector.js"),
    Job(source: PATH_SUITE, output: PATH_SUITE_COMPILED),
    Job(source: PATH_SUITE, output: PATH_SUITE_STRETCHED, flags: @[DEFINE_STRETCHED]),
    Job(source: PATH_ENTRY, output: PATH_PAGE_STRETCHED, flags: @[DEFINE_STRETCHED]),
  ]): return 1
  let chromium = findChromium()
  if chromium.len == 0: return 1
  if not chromium.passesSuites(): return 1
  if chromium.runGuard() != 0: return 1
  removeDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)
  createDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)

  # Collect page as host wraps it, and write each font face it inlines beside `written.json`.
  var written = newJObject()
  let tagger = chromium.collected(SKELETON_HOSTED[0] & readFile(PATH_PAGE) & SKELETON_HOSTED[1])
  if tagger.isNil:
    stderr.writeLine "Collector should post what tag page draws."
    return 1
  var declared = newJArray()
  for rule in tagger["rules"]:
    let file = rule["source"].getStr.toFile
    if file.len == 0:
      stderr.writeLine "Font face of page should be inlined as `data:` source of font; got `" &
          rule["source"].getStr[0..<min(60, rule["source"].getStr.len)] & "`."
      return 1
    declared.add %*{"family": rule["family"], "weight": rule["weight"], "range": rule["range"],
        "file": file}
  written[PAGE_TAGGER] = %*{"runs": tagger["runs"], "declared": declared,
      "refused": tagger["refused"]}

  # Collect control page that `koch drive` writes, which must declare no font face.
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
  of "page": writePage()
  of "translations": fetchWorks()
  of "drive": runDrive()
  of "recount": recount()
  of "shot": takeShot()
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
