## Do on library map of Progress what reader does there, so guard of tallier can count each act.
##   Program runs in built page, after script of that page (`tests/browser/guard_pages.nim`).
##   `probes.nim` counts rules behind tap as compiled, and this counts tap with work of browser.
##   Probe holds act and next picture alone, since its own words count too.
##   `costs_progress.nim` holds what each act took, and verb `recount` writes it.
##   Siblings: `probes_docket.nim` and `probes_proposals.nim`, for other two pages with acts.

{.experimental: "strictFuncs".}

import std/[dom, strutils]

import tallier/probes


const  #  Fix how often each act runs, and length of picture.
  CALLS = 4
    ## Count calls of each act: first one apart, then middle and dearest of later ones.
    ##   First tap reads map, and no later one does. Each later tap does same work.
  MS_PICTURE = 16.0  ## Move clock by one picture of usual screen.


proc tap(element: Element) {.
  importjs: "#.dispatchEvent(new MouseEvent('click', {bubbles: true}))"
.}
  ## Send tap to element of drawing, which has no `click` of its own.
proc pressEscape() {.
  importjs: "document.dispatchEvent(new KeyboardEvent('keydown', {key: 'Escape'}))@"
.}
  ## Press key that clears selection.


proc boxDearest(): Element =
  ## Find box of map whose lineage holds most members, since tap on it does most work.
  var most = -1
  for box in document.querySelectorAll("rect[data-hops]"):
    let count = ($box.getAttribute("data-hops")).count(' ')
    if count > most: (most, result) = (count, box)


let BOX = boxDearest()  ## Hold box that each tap takes, found once, outside probes.


proc tapMap() {.apart.} =
  ## Select box by tap, which lights its lineage and opens walker.
  tap(BOX)
  passTime(MS_PICTURE)


proc walkHop() {.apart.} =
  ## Walk one hop up, by arrow of walker.
  document.querySelector(".walker-arrow:not([disabled])").click()
  passTime(MS_PICTURE)


proc clearMap() {.apart.} =
  ## Clear selection, by key.
  pressEscape()
  passTime(MS_PICTURE)


probeLoad openPage
for _ in 1..CALLS:
  tapMap()
  walkHop()
  clearMap()
