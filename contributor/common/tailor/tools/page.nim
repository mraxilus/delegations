## Build each page: compile its script, then fill it, style, font faces and way home into its shell.
##   Run from directory of project: `nim r tools/page.nim`; writes `build/page/<name>.html`.
##   Page ships each font face whole, as `data:` source (Article X.8), since it loads nothing else.
##     `koch fetch-assets` serves them from store of repository.
##   Script may never hold `</script`, since it would close element it stands in; build refuses.
##   Comment that opens shell ships to nobody.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[base64, os, osproc, sequtils, strutils]

import ../programs/styles


const  #  Name pages, tokens and paths.
  PAGES = [("desk", "programs" / "desks_page.nim"), ("editor", "programs" / "editors_page.nim")]
    ## List each page with source of its script.
  SUFFIX_FALSE = "_false"  ## Close name of page whose words are dressed, which drive alone reads.
  DIRECTORY_SHELLS = "pages"
  DIRECTORY_BUILT = "build" / "page"
  PATH_TABLE = "README.md"  ## Locate table of pages, whose first row names home page.
  PATH_KOCH = ".." / ".." / ".." / "koch.nim"  ## Locate koch, which serves store.
  TOKEN_STYLE = "@STYLE@"
  TOKEN_SCRIPT = "@SCRIPT@"
  TOKEN_HOME = "@HOME@"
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


proc readHome(): string =
  ## Write link to home page of project out of its row, so that table alone holds address.
  ##   Name of project is same in each language, so it is data and no shown word (XIII).
  let rows = readFile(PATH_TABLE).splitLines
  for row in rows:

    # Read title and name of address, as `| [Tailor][home] | home |` holds them.
    let cells = row.split('|').mapIt(it.strip)
    if cells.len < 4 or cells[2] != "home": continue
    let parts = cells[1].split({'[', ']'})
    if parts.len != 5: continue
    let opening = "[" & parts[3] & "]: "
    for line in rows:
      if line.startsWith(opening):
        return "<nav lang=\"en\" data-is=\"data\"><a href=\"" & line[opening.len .. ^1] & "\">" &
            parts[1] & "</a></nav>"
  raise newException(ValueError, "Table of pages should name home page; got none in `" &
      PATH_TABLE & "`.")


proc build(name, source, style, home: string, is_false: bool) =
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

  # Drop comment of shell, then fill style, and script last, so none of its text reads as token.
  let
    shell = readFile(DIRECTORY_SHELLS / name & ".html")
    (first, last) = (shell.find("<!--"), shell.find("-->"))
    bare = shell[0 ..< first] & shell[last + 4 .. ^1]
  writeFile(path_page,
    bare.replace(TOKEN_STYLE, style).replace(TOKEN_HOME, home)
      .replace(TOKEN_SCRIPT, "(() => {\n" & script & "\n})();"))
  echo path_page, " ", getFileSize(path_page), " bytes"


proc main(): int =
  ## Build each page; exit 1 where one fails.
  createDir(DIRECTORY_BUILT)
  try:
    let (style, home) = (STYLE_SHARED.embedded, readHome())
    for (name, source) in PAGES:
      for is_false in [false, true]: build(name, source, style, home, is_false)
  except CatchableError as error:
    stderr.write error.msg & "\n"
    return 1
  0


when isMainModule:
  quit main()
