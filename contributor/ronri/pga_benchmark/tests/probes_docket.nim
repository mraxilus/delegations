## Do on page of Performance what reader does there, so guard of tallier can count each act.
##   Program runs in built page, after script of that page (`tests/browser/guard_pages.nim`).
##   `probes.nim` counts rule behind key as compiled, and this counts key with work of browser.
##     Browser takes most of each wait: styles and layout (PROVENANCE.md, Costs of pages).
##   Probe holds act and next picture alone, since its own words count too.
##   `costs_docket.nim` holds what each act took, and verb `recount` writes it.
##   Siblings: `probes_progress.nim` and `probes_proposals.nim`, for other two pages with acts.

{.experimental: "strictFuncs".}

import std/dom

import tallier/probes


const  #  Fix how often each act runs, and length of picture.
  CALLS = 4
    ## Count calls of each act: first one apart, then middle and dearest of later ones.
    ##   Each act does same work each time, so more calls tell nothing.
  MS_PICTURE = 16.0  ## Move clock by one picture of usual screen.


proc typeWord(word: cstring) =
  ## Write word into search box, and tell page so, since event of script types no letter.
  let box = document.getElementById("find")
  box.value = word
  box.dispatchEvent(newEvent("input"))
  passTime(MS_PICTURE)


proc clickOn(id: cstring) =
  ## Click control of that name.
  document.getElementById(id).click()
  passTime(MS_PICTURE)


proc chooseOrder(key: cstring) =
  ## Choose order of rows by its key; styles read menu themselves, so page asks for no event.
  document.getElementById("sort").value = key
  passTime(MS_PICTURE)


proc pressKeyHiding() {.apart.} = typeWord("wedge")
  ## Press key that hides most rows.


proc pressKeyShowing() {.apart.} = typeWord("")
  ## Press key that shows each row again.


proc orderRows() {.apart.} = chooseOrder("time")
  ## Order rows by time.


proc showTyped() {.apart.} = clickOn("typed")
  ## Show typed rows.


proc chooseAlgebra() {.apart.} = clickOn("algebra-cga5d")
  ## Show rows of other algebra, which is slowest act of that page.


probeLoad openPage
for _ in 1..CALLS:
  pressKeyHiding()
  pressKeyShowing()
  orderRows()
  chooseOrder("bytes")  # Each act gives page back as it opened.
  showTyped()
  clickOn("typed")
  chooseAlgebra()
  clickOn("algebra-rga4d")
