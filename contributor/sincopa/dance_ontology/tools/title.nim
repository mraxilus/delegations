## Name each page by its path, from repository down, in one place.
##
##   |-----------|--------------------------------------------------------------------|
##   | Code      | Meaning                                                            |
##   |-----------|--------------------------------------------------------------------|
##   | WORK      | name of this project, which pages and headings share               |
##   | toTitle   | whole path of page: what tab of browser and list of pages show      |
##   | PATH_PAGE | same path without page itself, as links that stand above heading    |
##   |-----------|--------------------------------------------------------------------|
##
##   Path opens with name of repository, so list that holds pages of several projects sorts them.
##   Heading of page stays short, since its path stands above it.
##   `koch name-pages` prints both for each page of table in `README.md`, by names of folders.
##     Hook on each publish holds page to that, so path here that drifts is refused there.
##     Address of home page comes from that table.
##     Cost: address of page of repository stands here, since no file of project holds it.
##   Every title reads in title case, so published set is one consistent form.

{.experimental: "strictFuncs".}

import std/[strformat, strutils]


func addressHome(readme: string): string =
  ## Read address of home page off line of `README.md` that names it.
  const mark = "\n[home]: "
  let at = readme.find(mark)
  doAssert at >= 0, "README.md must name address of home page on line of its own, as `[home]: …`."
  result = readme[at+mark.len..<readme.find('\n', at + mark.len)]
  doAssert result.startsWith("https://"), &"Home page must have address; got `{result}`."


const  #  Hold path that every page of project shares.
  WORK* = "Dance Ontology"  ## Name body of work, which stands behind each page here.
  ABOVE = ["Delegations", "Síncopa"]  ## Name repository and domain, from outside in.
  STEP = " › "  ## Hold what stands between two steps of path.
  ADDRESS_REPOSITORY = "https://claude.ai/artifact/6GF2uGVac5PPzAhY5Cnf1c"
    ## Hold address of page that links home page of each project.
  ADDRESS_HOME = staticRead("../README.md").addressHome  ## Hold address of home page of project.
  PATH_PAGE* = "<nav><a href=\"" & ADDRESS_REPOSITORY & "\" lang=\"en\">" & ABOVE[0] & "</a>" &
    "<span aria-hidden=\"true\">" & STEP & "</span>" & ABOVE[1] &
    "<span aria-hidden=\"true\">" & STEP & "</span><a href=\"" & ADDRESS_HOME & "\">" & WORK &
    "</a></nav>"
    ## Hold path above heading, whose steps are links where page stands behind them.
    ##   Domain has no page, so it is word alone.


func toTitle*(name: string): string = ABOVE[0] & STEP & ABOVE[1] & STEP & WORK & STEP & name
  ## Get title of page off its own name.
