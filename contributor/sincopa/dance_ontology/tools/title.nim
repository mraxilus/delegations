## Name body of work that pages carry where they are published, and link each to home page.
##
##   Every page published from this project puts name of work in front of its own name.
##     So gallery holding work from several places sorts them together.
##     Reader can then tell one of these from somebody else's at one glance.
##   One form: `WORK`, space, then page's own name, with no dash, as `Dance Ontology Explorer`.
##     Project stands behind every page it publishes (Explorer, Reference, rig viewer).
##       So every title takes this one form.
##   Name of work is spelt once in whole project (Article II.1); every title derives from `WORK`.
##   Every title reads in title case, so published set is one consistent form.
##   Address of home page is read off table of pages in `README.md`, which holds each one once.
##     Cost: page built from tree without that table does not compile.

{.experimental: "strictFuncs".}

import std/[strformat, strutils]


func addressHome(readme: string): string =
  ## Read address of home page off line of `README.md` that names it.
  const mark = "\n[home]: "
  let at = readme.find(mark)
  doAssert at >= 0, "README.md must name address of home page on line of its own, as `[home]: …`."
  result = readme[at+mark.len..<readme.find('\n', at + mark.len)]
  doAssert result.startsWith("https://"), &"Home page must have address; got `{result}`."


const  #  Name work every title of project derives from, and link to page that lists all others.
  WORK* = "Dance Ontology"  ## Name body of work, titling every page this project publishes.
  ADDRESS_HOME = staticRead("../README.md").addressHome
  LINK_HOME* =
    "<nav style=\"font:.875rem/1.5 var(--sans);padding-bottom:.25rem\">" &
    &"<a href=\"{ADDRESS_HOME}\" style=\"color:inherit\">{WORK}</a></nav>"
    ## Link page to home page of project, above its heading (`GUIDE.md`, How to build home pages).
