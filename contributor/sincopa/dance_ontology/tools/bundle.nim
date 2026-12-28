## Fold page's script into its markup, as one file that carries whole page.
##   Usage: `bundle <dir> <name>` reads `<dir>/index.html` and `<dir>/<name>.js`, writes
##       `<dir>/artifact.html`.
##   Bundle drops document wrapper too: it is written for embedding in page that supplies its own.
##     That is what publishing it expects.
##   Published page is titled for body of work as well as for itself.
##     So gallery holding several sorts them together.
##     Page served locally keeps its own plain name.
##   It opens with link to home page of project too, as every published page does.
##   Cost: runs once per build, so no hot path exists (unmeasured).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils]

import ./title

const PREFIX_TITLE = WORK & " "
  ## Hold prefix published page's title carries, so gallery sorts body of work together.
  ##   Same form `page.document` gives: name of work, space, then page's own name.


func folded*(markup, script, name: string): string =
  ## Fold script into markup that loads it by name, and open page with link to home page.
  let tag = "<script src=\"" & name & ".js\"></script>"
  # Find each mark that bounds head and body, so absent one fails by name and slices nothing.
  for mark in ["<title>", "</style>", "<body>", "</body>"]:
    doAssert mark in markup,
      "Markup should hold `" & mark & "` as bundle expects; got none for `" & name & "`."
  let
    head_first = markup.find("<title>")
    head_end = markup.find("</style>") + "</style>".len
    body_first = markup.find("<body>") + "<body>".len
    body_end = markup.find("</body>")
  var head = markup[head_first..<head_end]
  head = head.replace("<title>", "<title>" & PREFIX_TITLE)
  var body = markup[body_first..<body_end]
  doAssert body.contains(tag),
    "Markup should load its script as bundle expects; got none named `" & name & "`."
  body = body.replace(tag, "<script>\n" & script & "\n</script>")
  head & "\n" & LINK_HOME & body


proc bundle(directory, name: string) =
  ## Write `<dir>/artifact.html` from markup and script beside it.
  writeFile(directory / "artifact.html",
    folded(readFile(directory / "index.html"), readFile(directory / (name & ".js")), name))
  echo "wrote ", directory / "artifact.html"


when isMainModule:
  doAssert paramCount() == 2, "Usage: bundle <dir> <name>; got `" & $paramCount() & "` arguments."
  bundle(paramStr(1), paramStr(2))
