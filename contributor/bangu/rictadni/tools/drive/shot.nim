## Bring tag page to state that its screenshot shows: thing named, three tags, and card of last one.
##   Card of project on page of domain shows that screenshot, as `GUIDE.md` asks of visual program.
##   Runs once page loaded, and clicks as person does, so picture shows what page itself draws.
##   Compiled to JavaScript, as rest of page is (`tools/page.nim`).

{.experimental: "strictFuncs".}

import std/dom


const  #  Fix what person did before picture was taken; text is worked example, which page opens on.
  NAME = "books/alice.txt"  ## Hold name of thing in front.
  GISMU_KEPT = ["cukta", "nixli", "ractu"]
    ## Hold gismu kept of those suggested for text; card shows last one.


proc keep(gismu: string) =
  ## Click toggle of gismu suggested.
  for tile in document.querySelectorAll("#tiles .tile"):
    if tile.querySelector("b").textContent == cstring(gismu): tile.click()


window.addEventListener("load", proc(event: Event) =
  let name = document.getElementById("name")
  name.value = cstring(NAME)
  name.dispatchEvent(newEvent("input"))
  for gismu in GISMU_KEPT: keep(gismu))
