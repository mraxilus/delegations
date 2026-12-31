## Do in page what person waits on it for, so guard of tallier can count each act there.
##   `probes.nim` counts one frame of each work as compiled, and this program counts whole page.
##   Script runs in built page, after each script of page, and presses controls as person does.
##     Clock of page stands still, so each frame comes where probe asks for it (`passTime`).
##   Probe holds act and nothing else, since its own words count too.
##     So picks that come before frame stand outside probe.
##   `costs_page.nim` holds what each probe took, and `browser/guard_page.nim` compares it.

{.experimental: "strictFuncs".}

import std/dom

import pkg/tallier/probes


const  #  Fix acts of each probe, and fault that stands while they run.
  CALLS = 11
    ## Count calls of each probe, since guard reads first one apart, then middle and dearest one.
    ##   Eighth frame after pick ends counts of panel, so dearest one holds that work too.
  FRAMES_PANEL = 45
    ## Count frames of lace, which is cheapest work, so that panel shows its figures in two of them.
    ##   It shows first ones in fifth frame that it times, and next ones half second later.
  MS_FRAME = 1000 / 60  ## Move clock by one frame of usual screen.
  FAULT_PLANTED {.define: "probes.fault".} = ""
    ## Name fault that page plants before one probe, as `Called`; empty runs every probe.

var
  STEP_SLIDER = 0  ## Count moves of slider, so each one takes it to other place.
  COUNT_TYPED = 0  ## Count lines of `typeLine`, so each one changes fault again.

proc slide(id: cstring, place: float) {.importjs:
    "((e, place) => { e.value = place; e.dispatchEvent(new Event('input')); })" &
        "(document.getElementById(#), #)".}
  ## Move slider to place, and tell page so.


proc press(id: string) =
  ## Press control of that name, as person does.
  document.getElementById(cstring(id)).click()


proc drawAttractor() {.apart.} = passTime(MS_FRAME)
  ## Draw next frame of attractor.


proc drawJulia() {.apart.} = passTime(MS_FRAME)
  ## Draw next frame of Julia set.


proc drawLace() {.apart.} = passTime(MS_FRAME)
  ## Draw next frame of lace.


proc plantFault() {.apart.} = document.getElementById("fault-Filled").click()
  ## Switch one fault on, or off again, so page drops figures of picks before.


proc turnColours() {.apart.} =
  ## Move slider six times before one frame, as finger or wheel does, and draw that frame.
  for _ in 1..6:
    inc STEP_SLIDER
    slide("turn", 0.05 * float(STEP_SLIDER mod 20))
  passTime(MS_FRAME)


proc chooseLanguage() {.apart.} =
  ## Choose language that page does not show, so it says each word again.
  document.querySelector("[name=language]:not(:checked)").click()


proc typeLine(text: cstring) {.importjs:
    "((text) => { const field = document.getElementById('line'); field.value = text; " &
        "field.form.requestSubmit(); })(#)".}
  ## Send line as Enter does.


proc typeLine() {.apart.} =
  ## Send line that changes fault by one word of its name, so page searches names too.
  inc COUNT_TYPED  # For `typeLine` alone.
  typeLine(if COUNT_TYPED mod 2 == 1: "plant blur" else: "clear blur")


proc main() =
  ## Run each probe as often, with its work picked before.
  ##   Each pick starts tally of page anew, and first pick here is work that page did not open on.
  ##     Tally of opening hears of each task past 50 ms of real time, so its first frame can differ.
  ##   With fault planted, act on cheapest work alone, since it shows whether guard names fault.
  when FAULT_PLANTED.len > 0: press("fault-" & FAULT_PLANTED)
  else:
    press("work-Julia")
    for _ in 1..CALLS: drawJulia()
    press("work-Attractor")
    for _ in 1..CALLS: drawAttractor()
  press("work-Lace")
  for _ in 1..FRAMES_PANEL: drawLace()
  for _ in 1..CALLS: turnColours()
  when FAULT_PLANTED.len == 0:
    for _ in 1..CALLS: plantFault()
    for _ in 1..CALLS: chooseLanguage()
    for _ in 1..CALLS: typeLine()


probeLoad openPage  # Counts page from its first script on, though line stands last here.
main()
