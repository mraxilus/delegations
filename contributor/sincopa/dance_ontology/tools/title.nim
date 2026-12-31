## Name each page by its path, from repository down, in one place.
##
##   |------------|---------------------------------------------------------------------|
##   | Code       | Meaning                                                             |
##   |------------|---------------------------------------------------------------------|
##   | toTitle    | whole path of page: what tab of browser and list of pages show      |
##   | LINKS_PATH | same path without page itself, as links that stand above heading    |
##   | STYLE_PATH | look of those links, which each page puts into its style sheet      |
##   |------------|---------------------------------------------------------------------|
##
##   Path opens with name of repository, so list that holds pages of several projects sorts them.
##   Heading of page stays short, since its path stands above it.
##   `koch name-pages` prints both for each page of table in `README.md`, by names of folders.
##     Hook on each publish refuses another title, and page that lacks one of two addresses.
##       It reads neither words of path nor its place, so `test_marks.nim` holds both.
##   Addresses are read as this compiles: of home page off that table, of page of repository off
##       `README.md` at root, where koch finds it too.
##     Cost: build stops where either file no longer names its page so.

{.experimental: "strictFuncs".}

import std/[strformat, strutils]


func addressAfter(readme, mark: string; closing: char): string =
  ## Read address that follows `mark` in text of `README.md`, up to `closing`.
  let at = readme.find(mark)
  doAssert at >= 0, &"`README.md` should name page behind `{mark.strip}`; got no such line."
  result = readme[at+mark.len..<readme.find(closing, at + mark.len)]
  doAssert result.startsWith("https://"), &"Page should have address; got `{result}`."


const  #  Hold path that every page of project shares.
  NAMES_ABOVE = ["Delegations", "Síncopa", "Dance Ontology"]
    ## Name repository, domain and project, from outside in.
  STEP = " › "  ## Hold what stands between two steps of path.
  STEP_LINKS = "<span aria-hidden=\"true\">" & STEP & "</span>"  ## Keep it from screen reader.
  ADDRESS_REPOSITORY =
      staticRead("../../../../README.md").addressAfter("\n[Delegations](", closing = ')')
    ## Hold address of page that links home page of each project.
  ADDRESS_HOME = staticRead("../README.md").addressAfter("\n[home]: ", closing = '\n')
    ## Hold address of home page of project.
  LINKS_PATH* = "<nav><a href=\"" & ADDRESS_REPOSITORY & "\" lang=\"en\">" & NAMES_ABOVE[0] &
      "</a>" & STEP_LINKS & NAMES_ABOVE[1] & STEP_LINKS & "<a href=\"" & ADDRESS_HOME & "\">" &
      NAMES_ABOVE[2] & "</a></nav>"
    ## Hold path above heading, whose steps are links where page stands behind them.
    ##   Domain has no page, so it is word alone.
  STYLE_PATH* = """
nav { font-size: 0.875rem; color: var(--dim); margin-bottom: 0.5rem; }
nav a { color: inherit; }
"""
    ## Hold look of path; `--dim` is colour that each style sheet here gives to quiet words.


func toTitle*(name: string): string = NAMES_ABOVE.join(STEP) & STEP & name
  ## Get title of page off its own name.
