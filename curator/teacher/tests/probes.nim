## Do once what person waits on teacher for, so `koch check-costs` can count it.
##   That is one frame of each work in its lean form, since each planted fault is slow on purpose.
##   Each probe takes same seconds and same turns, so it does same work in each run.
##   `probes.nim.cfg` gives sheet of 64 cells to side, so count of whole file ends in seconds.
##     Cost: cost that only sheet of page shows, 512 to side, stays unseen here.

{.experimental: "strictFuncs".}

import pkg/tallier/probes
import ../src/works


const  #  Fix what person asks of one frame.
  SECONDS = 0.1  ## Give time since last frame.
  TURNS = [1.0]  ## Turn colours once, as one drag of person does.
  QUERIES = ["c", "co", "cor"]  ## Give letters that person typed since last frame.


var  #  Hold state of works in globals, since their size would cross stack; probes write it.
  STUDIO: Studio
  TEXTS = initTexts()


proc draw(work: WorkDrawn) =
  ## Draw next frame of work, with census open, as page does while its reader is open.
  STUDIO.draw(work, SECONDS, TURNS, Form.Lean, is_census_open = true)


proc drawAttractor() {.apart.} = draw(Work.Attractor)
  ## Move each point and shade sheet, as page does in each frame.


proc drawJulia() {.apart.} = draw(Work.Julia)
  ## Compute next rows of picture and shade sheet, as page does in each frame.


proc drawLace() {.apart.} = draw(Work.Lace)
  ## Grow next round of lace and let it fade, as page does in each frame.


proc searchTexts() {.apart.} = TEXTS.draw(QUERIES, Form.Lean)
  ## Search each text for last query, as terminal does after letters that person typed.


proc main() =
  ## Run each probe once, and leave by failure where one draws or finds nothing.
  STUDIO.prepare
  for (probe, work) in {
    drawAttractor: Work.Attractor, drawJulia: Work.Julia, drawLace: Work.Lace
  }:
    let before = STUDIO.sheet(work).pixels
    probe()
    if STUDIO.sheet(work).pixels == before: quit "Frame must change picture of `" & $work & "`."
  searchTexts()
  if TEXTS.found == 0: quit "Search must find some text."


main()
