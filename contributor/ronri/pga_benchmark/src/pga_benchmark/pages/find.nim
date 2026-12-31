## Filter docket rows by search box; compiled to JavaScript and embedded in docket page.
##   Only DOM wiring lives here; rules are `search.nim`, which suites run natively.
##   Runs once at load too, since browser may restore typed text.
##   Words of each row are read at load alone, since each read copies text letter by letter.
##   No check types in box yet, so nothing holds words to their rows but index of loop (#2103).
##
##   Cost: JavaScript backend brings its runtime into page, 28 KiB under `-d:release`. Source
##     stays Nim, so compiler checks script as it checks rest (Article II.9).

{.experimental: "strictFuncs".}

import std/dom

import ./search


var WORDS_ROWS: seq[string]
  ## Hold words of each row, in order of page; global, since script answers keys long after load.
  ##   Closure that captured them beside input would bring 65 KiB of type tables of browser.


proc filter(event: Event) =
  ## Hide each row whose words lack word typed, by class `unfound`.
  let words = toWords($InputElement(document.getElementById("find")).value)
  for at, row in document.querySelectorAll("details.row"):
    if isFound(WORDS_ROWS[at], words): row.classList.remove("unfound")
    else: row.classList.add("unfound")


for row in document.querySelectorAll("details.row"):
  WORDS_ROWS.add $row.getAttribute("data-find")
document.getElementById("find").addEventListener("input", filter)
filter(nil)
