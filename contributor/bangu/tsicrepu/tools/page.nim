## Build page of speech and drive it: `nim r tools/page.nim <page|drive|recount>`, from project
##     directory.
##
##   |---------|----------------------------------------------------------------------------|
##   | Command | Effect                                                                     |
##   |---------|----------------------------------------------------------------------------|
##   | page    | compile `app/page/speech.nim` to JavaScript, inline it, shared style, each |
##   |         | font face of store, words of `app/page/words.nim` and path of page into    |
##   |         | `pages/speech.html`, and write `build/page/index.html`; put library and    |
##   |         | model beside it, model in parts (`app/page/files.nim`)                     |
##   | drive   | build page, run `tests/browser/suite_speech.nim` on it with recordings and |
##   |         | with false microphone, and on page of stretched words at each width; hold  |
##   |         | what its acts cost (`tests/browser/guard_page.nim`); run collector on page |
##   |         | and on control page of `koch drive` in Chromium, and write                 |
##   |         | `build/font-faces/written.json` for `koch drive`                           |
##   | recount | build page, and write what its acts cost to `tests/costs_page.nim`         |
##   |---------|----------------------------------------------------------------------------|
##   Exit: 0 done, 1 build or drive failed, 2 usage error.
##
##   Runs as own program, so `tools/build.nim` imports no package (its header says why).
##   Sibling: `rictadni/tools/page.nim`, whose steps of build and collection this file takes (II.9).
##     Each project drives its own pages, as D1 on #1058 ruled.
##   Page ships each font face whole, as `data:` source (Article X.8, CONTRIBUTOR.md, Pages and
##       assets).
##   Library and model stand beside page, since page loads them only once person asks for speech.
##     Cost: page works only where server gives those files, and never from file on disk.
##   Koch gives path above heading, from `README.md` of repository, domain and project.
##     So no address stands here.
##     Cost: each page built runs koch once more.
##   Script may never hold `</script`, since it would close element it stands in; build refuses.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[base64, json, options, os, osproc, strutils, tables]

import ricysoho/style

import ../app/page/[files, words]
import ./[build, drive, parts, writes]


type Job = object  ## Define one module to compile to JavaScript.
  source: string  ## Hold path of module.
  output: string  ## Hold path of script it becomes.
  flags: seq[string]  ## Hold flags of this compile alone.

const  #  Fix paths, tokens and names of page build and drive.
  USAGE = "Usage: nim r tools/page.nim <page|drive|recount>\n"  ## Hold text printed on usage error.
  PATH_SHELL* = "pages" / "speech.html"  ## Hold source of page, with tokens build fills.
  PATH_ENTRY = "app" / "page" / "speech.nim"  ## Hold source of script of page.
  PATH_COLLECTOR = "tools" / "drive" / "collector.nim"
    ## Hold source of collector drive runs in page.
  PATH_SUITE = "tests" / "browser" / "suite_speech.nim"
    ## Hold source of suite drive runs on page.
  PATH_GUARD = "tests" / "browser" / "guard_page.nim"  ## Hold suite that holds costs of page.
  PATH_PROBES = "tests" / "probes_page.nim"  ## Hold program that works page, act by act.
  PATH_COSTS = "tests" / "costs_page.nim"  ## Hold counts that guard compares with.
  COMMAND_RECOUNT = "dependencies" / "ricysoho" / "contributor" / "common" / "tallier" / "tools" /
      "guard.nim"
    ## Hold command of `tallier` that writes counts; its folder stands in clone of `ricysoho`.
  DIRECTORY_PAGE* = "build" / "page"  ## Hold directory of built page and of each file beside it.
  PATH_PAGE = DIRECTORY_PAGE / "index.html"  ## Hold page as built.
  PATH_COMPILED = "build" / "page_script.js"  ## Hold script of page, compiled.
  PATH_PAGE_COUNTED = "build" / "page_counted.html"  ## Hold page whose acts guard counts.
  PLACE_COUNTED = "<nav>tsicrepu</nav>"
    ## Hold path of that page, which stays where koch gives other one.
  DIRECTORY_DRIVE = DIRECTORY_PAGE / "drive"
    ## Hold directory of what drive alone reads; page beside it serves it.
  DIRECTORY_MISSING = "build" / "page_missing"
    ## Hold directory that serves page one recording, and no model.
  DEFINE_STRETCHED = "-d:tsicrepu.stretched=true"
    ## Hold flag that gives each message longer and in brackets (`app/page/words.nim`).
  WIDTHS_STRETCHED = [2560, 1920, 1280, 390]
    ## Hold widths of window that suite reads stretched words at: two wide screens, laptop, phone.
  HEIGHT_WINDOW = 844  ## Hold height of window of each run of suite.
  WIDTH_WINDOW = 1280  ## Hold width of window of each run on page as it ships.
  FILE_SPOKEN = "Jbo-xu_do_se_glibau,jbobau.ogg"  ## Name recording that false microphone plays.
  FLAG_SOUND = "--autoplay-policy=no-user-gesture-required"
    ## Hold flag that lets page play sound with no person to press anything.
  FLAGS_MICROPHONE = [
    FLAG_SOUND, "--use-fake-device-for-media-stream", "--use-fake-ui-for-media-stream",
  ]
    ## Hold flags that give page false microphone, and let it be heard with no person to allow it.
  DIRECTORY_FONT_FACES = "build" / "font-faces"  ## Hold directory `koch drive` reads.
  PATH_CONTROL = DIRECTORY_FONT_FACES / "control.html"  ## Hold control page `koch drive` writes.
  PATH_WRITTEN = DIRECTORY_FONT_FACES / "written.json"
    ## Hold path of what collector read, for `koch drive`.
  DIRECTORY_FILES = "files"  ## Hold directory of font files, under `DIRECTORY_FONT_FACES`.
  PAGE_CONTROL = "control"  ## Name `written.json` gives control page.
  PAGE_SPEECH = "speech"  ## Name `written.json` gives page of speech.
  VARIABLE_CHROMIUM = "LOJBAN_CHROMIUM"
    ## Hold variable that names Chromium to drive with, as drive of `ricysoho` does.
  FILE_CHROMIUM = "chrome-headless-shell-linux64-153.0.8010.12.zip"  ## Hold Chromium of store.
  DIRECTORY_CHROMIUM = "build" / "chromium"  ## Hold directory Chromium of store unpacks into.
  PATH_CHROMIUM_UNPACKED = DIRECTORY_CHROMIUM / "chrome-headless-shell-linux64" /
      "chrome-headless-shell"
    ## Hold binary of Chromium of store, once unpacked.
  TOKEN_EMBED = "@EMBED:"  ## Hold token of font face in style: `@EMBED:<file>@`.
  TOKEN_STYLE* = "@STYLE@"  ## Hold token of shared style in shell.
  TOKEN_SCRIPT* = "@SCRIPT@"  ## Hold token of script in shell.
  TOKEN_PATH* = "@PATH@"  ## Hold token of path that leads to page, in shell.
  SEPARATOR_PATH = " › "  ## Hold what koch puts between two names of path.
  ATTRIBUTES_WORDS* = ["aria-label", "content"]
    ## Hold each attribute that shows words; mark `data-word-<attribute>` names its message.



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


func fontFacesAsked(style: string): seq[string] =
  ## Read file of each font face style asks for, once each, in order.
  var at = style.find(TOKEN_EMBED)
  while at >= 0:
    let close = style.find('@', at + TOKEN_EMBED.len)
    if close < 0: break
    let name = style[at+TOKEN_EMBED.len..<close]
    if name.len > 0 and '<' notin name and name notin result: result.add name
    at = style.find(TOKEN_EMBED, close + 1)


func mediaType(name: string): string =
  ## Give media type of font file by its extension.
  if name.endsWith(".woff2"): "font/woff2" else: "font/ttf"


proc fontFaces(style: string): Table[string, string] =
  ## Fetch each font face style asks for from store; bytes by file.
  let
    names = style.fontFacesAsked
    paths = findFiles(names, should_fall_back = true)
  if paths.len != names.len:
    raise newException(OSError, "Store should serve each font face; got `" & $paths.len &
        "` of `" & $names.len & "`.")
  for i, name in names: result[name] = readFile(paths[i])


func escapeMarkup(text: string): string =
  ## Escape `&`, `<`, `>` and `"` as character references, so words can close no element.
  text.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))


func filledWords*(shell: string, language: Language, as_stretched = false): string =
  ## Write words of message that each mark of shell names: in its attribute, or in its element.
  ##   Drive asks for them stretched, since this program is built once, for page as it ships.
  ##   Refuse mark that names no message, and marked element that is not empty.
  func given(message: Message): string =
    let words = message.words(language)
    escapeMarkup(if as_stretched: words.stretched else: words)

  result = shell
  for attribute in ATTRIBUTES_WORDS:
    let mark = " data-word-" & attribute & "=\""
    var at = result.find(mark)
    while at >= 0:
      let
        close = result.find('"', at + mark.len)
        message = parseEnum[Message](result[at+mark.len..<close])
        filled = " " & attribute & "=\"" & message.given & "\""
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
    result.insert(message.given, start)
    at = result.find(mark, start)


func pathPrinted*(printed, title: string): string =
  ## Read path that koch printed for page of title, as links; empty where it printed none.
  ##   Koch prints three lines for each page: whole title, address, then path without page itself.
  let lines = printed.splitLines
  for i in 0 .. lines.high - 2:
    if lines[i].endsWith(SEPARATOR_PATH & title): return lines[i+2].strip


proc readPath(): string =
  ## Ask koch for path of page of speech, as links.
  ##   Siblings: `placePage` of `rictadni/tools/page.nim` and of `ricysoho/tools/page.nim` (II.9).
  let
    title = Message.PageTitle.words(LANGUAGE_PAGE)
    root = PATH_KOCH.parentDir
    project = getCurrentDir().relativePath(root.absolutePath)
    (output, code) = execCmdEx("nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) &
        " name-pages " & quoteShell(project) & " " & quoteShell("--root:" & root))
  if code == 0: result = output.pathPrinted(title)
  if not result.startsWith("<nav>"):
    raise newException(OSError, "Koch should print path of page `" & title & "`; got exit `" &
        $code & "`: `" & output.strip & "`.")


proc builtPage(script, path: string, as_stretched = false): string =
  ## Fill shell: words, path, shared style, each font face as `data:` source, then script.
  ##   Refuse shell that holds token other than once, and font face left unfilled.
  if "</script" in script.toLowerAscii:
    raise newException(ValueError, "Script should never close its element; it would close " &
        "element it stands in.")
  let shell = readFile(PATH_SHELL)
  for token in [TOKEN_PATH, TOKEN_SCRIPT, TOKEN_STYLE]:
    if shell.count(token) != 1:
      raise newException(ValueError, "Shell should hold token `" & token & "` once.")
  var style = STYLE_SHARED & STYLE_SIDE
  for name, bytes in style.fontFaces:
    style = style.replace("url(" & TOKEN_EMBED & name & "@)",
        "url(data:" & mediaType(name) & ";base64," & encode(bytes) & ")")
  if TOKEN_EMBED in style: raise newException(ValueError, "Style should hold no token any more.")
  shell.filledWords(LANGUAGE_PAGE, as_stretched)
    .replace(TOKEN_PATH, path)
    .replace(TOKEN_STYLE, style)
    .replace(TOKEN_SCRIPT, script)


proc writeBeside(): string =
  ## Put library and parts of model beside page, and give path of list of symbols; empty on failure.
  let paths = findFiles([MODELS[Model.Taught], SYMBOLS, LIBRARY, ARCHIVE_LIBRARY])
  if paths.len != 4: return
  let whole = paths[0].completeModel(DIRECTORY_RECOGNISER)  # Model tells stress too.
  if whole.isNone: return
  for (path, bytes) in [(whole.get, BYTES_MODEL), (paths[2], BYTES_LIBRARY)]:
    if path.getFileSize != bytes:
      stderr.writeLine "File `" & path & "` should hold `" & $bytes &
          "` bytes, as `app/page/files.nim` says; got `" & $path.getFileSize & "`."
      return
  let (licence, code) = execCmdEx(["tar", "-xzOf", paths[3], NAME_LIBRARY & "/LICENSE",
      NAME_LIBRARY & "/ThirdPartyNotices.txt"].quoteShellCommand)
  if code != 0:
    stderr.writeLine "Archive should hold licence of library; got `" & licence & "`."
    return
  if not writeWhole(DIRECTORY_PAGE / LICENCE, licence): return
  if not writeWhole(DIRECTORY_PAGE / LIBRARY, files = [paths[2]]): return
  let model = readFile(whole.get)
  for part in PARTS:
    let bytes = model[part.first ..< part.first+part.bytes]
    if not writeWhole(DIRECTORY_PAGE / part.name, part.bytes.header & bytes): return
  paths[1].absolutePath


proc writePage(): string =
  ## Build page and each file beside it, and print their directory, digest and size of page.
  ##   Give flag that names list of symbols, which each script of page takes; empty on failure.
  removeDir(DIRECTORY_PAGE)
  createDir(DIRECTORY_PAGE)
  let symbols = writeBeside()
  if symbols.len == 0: return
  let flag = "-d:tsicrepu.symbols=" & symbols
  if not compileJs([Job(source: PATH_ENTRY, output: PATH_COMPILED, flags: @[flag])]): return
  let page = builtPage(readFile(PATH_COMPILED), readPath())
  if not PATH_PAGE.writeWhole(page): return
  echo PATH_PAGE
  echo "sha256 ", page.digestText, ", bytes ", page.len
  flag



#[ Drive ]#

proc findChromium(): string =
  ## Give Chromium that `VARIABLE_CHROMIUM` names, else unpack that of store; empty where neither.
  let named = getEnv(VARIABLE_CHROMIUM)
  if named.len > 0:
    if named.fileExists: return named
    stderr.writeLine "Chromium `" & VARIABLE_CHROMIUM & "` names should exist; got `" & named & "`."
    return ""
  let paths = findFiles([FILE_CHROMIUM], should_fall_back = true)
  if paths.len == 0: return ""
  removeDir(DIRECTORY_CHROMIUM)
  createDir(DIRECTORY_CHROMIUM)
  let (unpacked, code_unzip) = execCmdEx(
    "unzip -q " & quoteShell(paths[0]) & " -d " & quoteShell(DIRECTORY_CHROMIUM))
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
    script = "<script src=\"/drive/collector.js\"></script>"
    run = chromium.runPage(page.replace("</body>", script & "</body>"), DIRECTORY_PAGE)
  for line in run.lines: echo line
  if run.code != 0 or "/collected" notin run.posted: return nil
  run.posted["/collected"].parseJson


proc passesSuite(
  chromium, page, suite, mode: string;
  width: int;
  flags: openArray[string] = [];
  root: string = DIRECTORY_PAGE
): bool =
  ## Run suite on page in one mode, before script of page, in window of width; print what it logged.
  ##   Suite runs inside function of its own, since each program Nim compiles to JavaScript declares
  ##       same global names, so second one on page would replace those of first.
  let
    at = page.rfind("<script id=\"script\">")
    script = "<script>(function () {\n" & suite & "\n})();</script>\n"
    body = "<body data-mode=\"" & mode & "\" data-width=\"" & $width & "\">"
    window = "--window-size=" & $width & "," & $HEIGHT_WINDOW
    run = chromium.runPage(
      (page[0..<at] & script & page[at..^1]).replace("<body>", body), root,
      flags = @flags & @[window]
    )
  for line in run.lines: echo line
  result = run.code == 0
  if not result:
    stderr.writeLine "Suite of page should pass in mode `" & mode & "` at width `" & $width &
        "`; got exit `" & $run.code & "`."


proc unpackRecordings(): bool =
  ## Unpack recordings that suite gives page, and turn one into WAV for false microphone.
  ##   Same one goes to page that has no model.
  let archive = findArchive()
  if archive.isNone: return
  let command = ["tar", "-xf", archive.get, "-C", DIRECTORY_DRIVE, "--strip-components=1"]
  if execCmd(command.quoteShellCommand) != 0: return
  let path = DIRECTORY_DRIVE / FILE_SPOKEN
  removeDir(DIRECTORY_MISSING)
  createDir(DIRECTORY_MISSING / DIRECTORY_DRIVE.lastPathPart)
  copyFile(path, DIRECTORY_MISSING / DIRECTORY_DRIVE.lastPathPart / FILE_SPOKEN)
  execCmd(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", "file:" & path, "-c:a", "pcm_s16le",
      path & ".wav"].quoteShellCommand) == 0


proc writePageCounted() =
  ## Write page whose acts are counted: as it ships, but with fixed path.
  ##   Path comes from koch, which names each folder above, so other page there moves no count.
  writeFile(PATH_PAGE_COUNTED, builtPage(readFile(PATH_COMPILED), PLACE_COUNTED))


proc runGuard(chromium: string): int =
  ## Hold acts of page to what they cost before; exit code of guard.
  ##   Baseline is of Chromium of store, so guard says that it did not run where person names other.
  if getEnv(VARIABLE_CHROMIUM).len > 0:
    echo "Guard counts in Chromium of store alone, so it did not run in that of `" &
        VARIABLE_CHROMIUM & "`."
    return 0
  writePageCounted()
  execCmd("nim r --hints:off " & [
    PATH_GUARD, chromium.absolutePath, PATH_PAGE_COUNTED,
  ].quoteShellCommand)


proc recount(): int =
  ## Build page, and write what its acts cost to `PATH_COSTS`, by command of `tallier`.
  if writePage().len == 0: return 1
  delEnv(VARIABLE_CHROMIUM)  # Counts are of Chromium of store.
  let chromium = findChromium()
  if chromium.len == 0: return 1
  writePageCounted()
  result = execCmd("nim r --hints:off " & [
    COMMAND_RECOUNT, "--chromium:" & chromium.absolutePath, "--page:" & PATH_PAGE_COUNTED,
    PATH_PROBES, PATH_COSTS,
  ].quoteShellCommand)
  if result != 0: return

  # Break line that names browser, since `tallier` writes it wider than 100 characters (#2221).
  const flag = "--font-render-hinting"
  writeFile(PATH_COSTS, readFile(PATH_COSTS).replace(flag, "\" &\n    \"" & flag))


proc runDrive(): int =
  ## Build page, run its suite and its guard, collect it and control page of `koch drive`, and
  ##   write `written.json`. Exit 1 where build, suite, guard, collector or control page fails.

  # Build page, then each script that drive adds, at once.
  let flag = writePage()
  if flag.len == 0: return 1
  createDir(DIRECTORY_DRIVE)
  if not compileJs([
    Job(source: PATH_COLLECTOR, output: DIRECTORY_DRIVE / "collector.js"),
    Job(source: PATH_SUITE, output: "build" / "suite.js"),
    Job(source: PATH_SUITE, output: "build" / "suite_stretched.js", flags: @[DEFINE_STRETCHED]),
    Job(
      source: PATH_ENTRY, output: "build" / "page_stretched.js", flags: @[DEFINE_STRETCHED, flag]
    ),
  ]): return 1
  let chromium = findChromium()
  if chromium.len == 0 or not unpackRecordings(): return 1

  # Run suite with recordings, with false microphone, and on stretched words at each width.
  let
    page = readFile(PATH_PAGE)
    suite = readFile("build" / "suite.js")
    page_stretched = builtPage(
      readFile("build" / "page_stretched.js"), readPath(), as_stretched = true)
    suite_stretched = readFile("build" / "suite_stretched.js")
    microphone = "--use-file-for-fake-audio-capture=" &
        (DIRECTORY_DRIVE / FILE_SPOKEN & ".wav").absolutePath
  var is_passed = true
  for mode in ["recordings", "refused"]:
    if not chromium.passesSuite(page, suite, mode, WIDTH_WINDOW, [FLAG_SOUND]): is_passed = false
  for mode in ["microphone", "first", "cleared", "paced", "lost", "missing", "asked"]:
    let
      root = if mode in ["missing", "asked"]: DIRECTORY_MISSING else: DIRECTORY_PAGE
      ending = if mode == "cleared": "" else: "%noloop"  # Microphone goes on while suite clears.
      flags = @FLAGS_MICROPHONE & @[microphone & ending]
    if not chromium.passesSuite(page, suite, mode, WIDTH_WINDOW, flags, root): is_passed = false
  for width in WIDTHS_STRETCHED:
    is_passed = chromium.passesSuite(page_stretched, suite_stretched, "stretched", width) and
        is_passed
  if not is_passed or runGuard(chromium) != 0: return 1
  removeDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)
  createDir(DIRECTORY_FONT_FACES / DIRECTORY_FILES)

  # Collect page, and write each font face it inlines beside `written.json`.
  var written = newJObject()
  let speech = chromium.collected(page)
  if speech.isNil:
    stderr.writeLine "Collector should post what page of speech draws."
    return 1
  var declared = newJArray()
  for rule in speech["rules"]:
    let file = rule["source"].getStr.toFile
    if file.len == 0:
      stderr.writeLine "Font face of page should be inlined as `data:` source of font; got `" &
          rule["source"].getStr[0..<min(60, rule["source"].getStr.len)] & "`."
      return 1
    declared.add %*{"family": rule["family"], "weight": rule["weight"], "range": rule["range"],
        "file": file}
  written[PAGE_SPEECH] = %*{"runs": speech["runs"], "declared": declared,
      "refused": speech["refused"]}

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
  of "page": ord(writePage().len == 0)
  of "drive": runDrive()
  of "recount": recount()
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
