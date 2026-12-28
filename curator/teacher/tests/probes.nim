## Do once what person waits on teacher for, so `koch check-costs` can count it.
##   That is one frame of each work in its lean form, since each planted fault is slow on purpose.
##   Each probe takes same seconds and same turns, so it does same work in each run.
##   `probes.nim.cfg` gives sheet of 64 cells to side, so count of whole file ends in seconds.
##     Cost: cost that only sheet of page shows, 512 to side, stays unseen here.

{.experimental: "strictFuncs".}

import std/math

import pkg/tallier/probes
import ../src/works


const  #  Fix what person asks of one frame.
  SECONDS = 0.1  ## Give time since last frame.
  TURNS = [1.0]  ## Turn colours once, as one drag of person does.
  QUERIES = ["c", "co", "cor"]  ## Give letters that person typed since last frame.
  FRAMES_BEFORE = int(SECONDS_ROUND / SECONDS) - 1
    ## Count frames before each probe, so that frame of probe brings next round of lace.


var  #  Hold state of works in globals, since their size would cross stack; probes write it.
  STUDIO: Studio
  TEXTS = initTexts()


proc draw(work: WorkDrawn) =
  ## Draw next frame of work, with census open, as page does while its reader is open.
  STUDIO.draw(work, SECONDS, TURNS, Form.Lean, is_census_open = true)


proc drawAttractor() {.apart.} = draw(Work.Attractor)
  ## Move each point and shade sheet, as page does in each frame.


proc drawJulia() {.apart.} = draw(Work.Julia)
  ## Compute whole picture anew and shade sheet, as page does in each frame.


proc drawLace() {.apart.} = draw(Work.Lace)
  ## Bring next round of lace and colour it, as page does once in 1.6 seconds.


proc searchTexts() {.apart.} = TEXTS.draw(QUERIES, Form.Lean)
  ## Search each text for last query, as terminal does after letters that person typed.


proc main() =
  ## Run each probe once, and leave by failure where one leaves out part of its work.
  ##   Frames before probe are its own, so picture that changes is work of its frame.
  STUDIO.prepare
  for (probe, work) in {
    drawAttractor: Work.Attractor, drawJulia: Work.Julia, drawLace: Work.Lace
  }:
    for _ in 1..FRAMES_BEFORE: STUDIO.draw(work, SECONDS, [], Form.Lean, is_census_open = false)
    let (levels, round) = (STUDIO.sheet(work).levels, STUDIO.lace.round)
    probe()
    if STUDIO.sheet(work).levels == levels: quit "Frame must move picture of `" & $work & "`."
    if work == Work.Lace and STUDIO.lace.round == round: quit "Frame must bring next round."
    if STUDIO.sheet(work).census.sum != CELLS: quit "Frame must count levels of `" & $work & "`."
  searchTexts()
  if TEXTS.found == 0: quit "Search must find some text."


main()
