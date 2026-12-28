## Fold page's script into its markup, as one file that carries whole page.
##   Usage: `bundle <dir> <name>` reads `<dir>/index.html` and `<dir>/<name>.js`, writes
##       `<dir>/artifact.html`.
##   Bundle drops document wrapper too: it is written for embedding in page that supplies its own.
##     That is what publishing it expects.
##   Published page is titled by its whole path, and same path stands above its heading.
##     Page served locally keeps its own plain name, and stands alone.
##   Cost: runs once per build, so no hot path exists (unmeasured).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils]

import ./title

proc bundle(directory, name: string) =
  ## Write `<dir>/artifact.html` from markup and script beside it.
  let
    path_markup = directory / "index.html"
    markup = readFile(path_markup)
    script = readFile(directory / (name & ".js"))
    tag = "<script src=\"" & name & ".js\"></script>"
  # Find each mark that bounds head and body, so absent one fails by name and slices nothing.
  for mark in ["<title>", "</style>", "<body>", "</body>"]:
    doAssert mark in markup,
      "Markup should hold `" & mark & "` as bundle expects; got none in `" & path_markup & "`."
  let
    head_first = markup.find("<title>")
    head_end = markup.find("</style>") + "</style>".len
    body_first = markup.find("<body>") + "<body>".len
    body_end = markup.find("</body>")
  var head = markup[head_first..<head_end]
  head = head.replace("<title>", "<title>" & toTitle(""))
  var body = markup[body_first..<body_end]
  doAssert body.contains(tag),
    "Markup should load its script as bundle expects; got `" & path_markup & "`."
  body = "\n" & PATH_PAGE & body.replace(tag, "<script>\n" & script & "\n</script>")
  writeFile(directory / "artifact.html", head & body)
  echo "wrote ", directory / "artifact.html"


when isMainModule:
  doAssert paramCount() == 2, "Usage: bundle <dir> <name>; got `" & $paramCount() & "` arguments."
  bundle(paramStr(1), paramStr(2))
