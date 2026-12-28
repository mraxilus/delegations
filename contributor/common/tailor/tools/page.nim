## Build each page: compile its script, then fill it, style, font faces and path into its shell.
##   Run from directory of project: `nim r tools/page.nim`; writes `build/page/<name>.html`.
##   Page ships each font face whole, as `data:` source (Article X.8), since it loads nothing else.
##     `koch fetch-assets` serves them from store of repository.
##   Script may never hold `</script`, since it would close element it stands in; build refuses.
##   Comment that opens shell ships to nobody.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[base64, os, osproc, sequtils, strutils]

import ../programs/[frames_shown, styles]


type  #  Define what table of pages gives each page.
  Path = object  ## Define place of page among all published ones.
    title: string  ## Hold whole path as text, i.e. `Delegations › Common › Tailor › Desk proof`.
    links: string  ## Hold path as markup, up to page itself, which its heading names.


const  #  Name pages, tokens and paths.
  PAGES = [("desk", "programs" / "desks_page.nim"), ("editor", "programs" / "editors_page.nim")]
    ## List each page with source of its script.
  SUFFIX_FALSE = "_false"  ## Close name of page whose words are dressed, which drive alone reads.
  DIRECTORY_SHELLS = "pages"
  DIRECTORY_BUILT = "build" / "page"
  PROJECT = "contributor/common/tailor"  ## Name project as koch takes it.
  PATH_KOCH = ".." / ".." / ".." / "koch.nim"  ## Locate koch, which serves store and names pages.
  (TITLE_OPEN, TITLE_CLOSE) = ("<title>", "</title>")
  TOKEN_STYLE = "@STYLE@"
  TOKEN_SCRIPT = "@SCRIPT@"
  TOKEN_PATH = "@PATH@"
  TOKEN_EMBED = "@EMBED:"  ## Open token of font face, i.e. `@EMBED:<file>@`.


func namesEmbedded(text: string): seq[string] =
  ## Name each font file that text asks for, once.
  var at = text.find(TOKEN_EMBED)
  while at >= 0:
    let stop = text.find('@', at + 1)
    result.add text[at + TOKEN_EMBED.len ..< stop]
    at = text.find(TOKEN_EMBED, stop)
  result = result.deduplicate


proc embedded(text: string): string =
  ## Fill each font face from store.
  result = text
  let
    names = text.namesEmbedded
    command = "nim r --hints:off " & quoteShell(PATH_KOCH) & " fetch-assets "
    (output, code) = execCmdEx(command & names.quoteShellCommand)
    paths = output.splitLines.mapIt(it.strip).filterIt(it.len > 0 and it.fileExists)
  if code != 0 or paths.len != names.len:
    raise newException(OSError, "Store should serve each font face; got `" & output & "`.")
  for i, name in names:
    let kind = if name.endsWith(".woff2"): "font/woff2" else: "font/ttf"
    result = result.replace(TOKEN_EMBED & name & "@",
      "data:" & kind & ";base64," & encode(readFile(paths[i])))


proc readPaths(): seq[Path] =
  ## Read path of each page but home page from koch, which builds it from table of `README.md`.
  ##   So address stands in that table alone, and nobody types path.
  ##   Path holds names alone, which stay in each language, so it is data and no shown word (XIII).
  let
    command = "nim r --hints:off " & quoteShell(PATH_KOCH) & " name-pages " & PROJECT &
        " --root:" & quoteShell(PATH_KOCH.parentDir)
    (output, code) = execCmdEx(command)
    lines = output.splitLines
  if code != 0:
    raise newException(OSError, "Koch should name each page; got `" & output & "`.")

  # Take each three lines: title, address, and path as links; home page links repository alone.
  for i, line in lines:
    if i + 2 > lines.high or line.startsWith(' '): continue
    if not lines[i + 2].startsWith("  <nav>") or lines[i + 2].count("<a ") != 2: continue
    result.add Path(
      title: line,
      links: lines[i + 2].strip.replace("<nav>", "<nav lang=\"en\" data-is=\"data\">"),
    )


func titleShort(shell: string): string =
  ## Read title that shell gives its page, which closes whole path.
  shell[shell.find(TITLE_OPEN) + TITLE_OPEN.len ..< shell.find(TITLE_CLOSE)]


proc build(name, source, style: string, paths: openArray[Path], is_false: bool) =
  ## Compile script of page, and write page; false one dresses each word of it.
  let
    stem = DIRECTORY_BUILT / name & (if is_false: SUFFIX_FALSE else: "")
    (path_script, path_page) = (stem & ".js", stem & ".html")
    option = "-d:tailor.is_false_language=" & $is_false
    command = "nim js -d:release --hints:off " & option & " --nimcache:" &
        quoteShell(stem & ".cache") & " -o:" & quoteShell(path_script) & " "
  if execCmd(command & quoteShell(source)) != 0:
    raise newException(OSError, "Script of page should compile; got failure of `" & source & "`.")
  let script = readFile(path_script)
  if "</script" in script.toLowerAscii:
    raise newException(ValueError, "Script should never close its element; got `" & name & "`.")

  # Drop comment of shell, then fill title, style and path, and script last, so none of its text
  #   reads as token.
  let
    shell = readFile(DIRECTORY_SHELLS / name & ".html")
    (first, last) = (shell.find("<!--"), shell.find("-->"))
    bare = shell[0 ..< first] & shell[last + 4 .. ^1]
    title = shell.titleShort
    found = paths.filterIt(it.title.endsWith(SEPARATOR_PATH & title))
  if found.len != 1:
    raise newException(ValueError, "Table of pages should name page once; got `" & title & "`, " &
        $found.len & " times.")
  for token in [TOKEN_PATH, TOKEN_SCRIPT, TOKEN_STYLE]:
    if token notin bare:
      raise newException(ValueError, "Shell should hold each token; got no `" & token & "` in `" &
          name & "`.")
  writeFile(path_page,
    bare.replace(TITLE_OPEN & title, TITLE_OPEN & found[0].title).replace(TOKEN_STYLE, style)
      .replace(TOKEN_PATH, found[0].links).replace(TOKEN_SCRIPT, "(() => {\n" & script & "\n})();"))
  echo path_page, " ", getFileSize(path_page), " bytes"


proc main(): int =
  ## Build each page; exit 1 where one fails.
  createDir(DIRECTORY_BUILT)
  try:
    let (style, paths) = (STYLE_SHARED.embedded, readPaths())
    for (name, source) in PAGES:
      for is_false in [false, true]: build(name, source, style, paths, is_false)
  except CatchableError as error:
    stderr.write error.msg & "\n"
    return 1
  0


when isMainModule:
  quit main()
