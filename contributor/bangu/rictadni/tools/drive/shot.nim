## Bring tag page to state that its screenshot shows: thing named, three tags, and card of last one.
##   Card of project on page of domain shows that screenshot, as `GUIDE.md` asks of visual program.
##   Runs once page loaded, and clicks as person does, so picture shows what page itself draws.
##   Compiled to JavaScript, as rest of page is (`tools/page.nim`).

{.experimental: "strictFuncs".}

import std/dom


const  #  Fix what person did before picture was taken; text is worked example, which page opens on.
  NAME = "books/alice.txt"  ## Hold name of thing in front.
  COUNT_KEPT = 3
    ## Hold count of gismu kept, likeliest first: enough for row of tags, and most stay to choose.


window.addEventListener("load", proc(event: Event) =
  let name = document.getElementById("name")
  name.value = cstring(NAME)
  name.dispatchEvent(newEvent("input"))
  for k in 0..<COUNT_KEPT: document.querySelectorAll("#tiles .tile")[k].click()

  # Go back to top once text wrapped beside sidebar, since Chromium draws scrolled page with gap.
  #   Focus goes too: script gave it, so browser rings gismu, where press of person gets no ring.
  discard window.requestAnimationFrame(proc(time: float) =
    discard window.requestAnimationFrame(proc(time: float) =
      document.activeElement.blur()
      window.scrollTo(0, 0))))
