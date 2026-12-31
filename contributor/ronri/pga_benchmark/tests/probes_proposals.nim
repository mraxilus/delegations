## Do on page of Proposals what reader does there, so guard of tallier can count each act.
##   Program runs in built page, which holds no script (`tests/browser/guard_pages.nim`).
##     So each count is work of styles and layout alone, and none of script but that of program.
##   Probe holds act and next picture alone, since its own words count too.
##   `costs_proposals.nim` holds what each act took, and verb `recount` writes it.
##   Siblings: `probes_docket.nim` and `probes_progress.nim`, for other two pages with acts.

{.experimental: "strictFuncs".}

import std/dom

import tallier/probes


const MS_PICTURE = 16.0  ## Move clock by one picture of usual screen.


proc clickOn(card: Element) =
  ## Click card, or label that takes its place while it is picked.
  card.click()
  passTime(MS_PICTURE)


proc pickCard(card: Element) {.apart.} = clickOn(card)
  ## Pick card of layers, which lights it with cards it needs and cards that need it.


proc clearCard(card: Element) {.apart.} = clickOn(card)
  ## Click picked card once more, which clears it.


let  #  Read cards of layers once, outside probes.
  CARDS = document.querySelectorAll(".layers label.node:not(.unpick)")
  CARDS_PICKED = document.querySelectorAll(".layers label.node.unpick")
    ## Hold label that takes place of each card while it is picked, in same order.

# Pick each card once, since cards differ in how much they light.
for at, card in CARDS:
  pickCard(card)
  clearCard(CARDS_PICKED[at])
