## Hold that person can undo and redo each pick on page, by button and by key.
##   State of page is what person sees there: picture, faults, slider and words.

{.experimental: "strictFuncs".}

import std/[algorithm, jsffi, random, sequtils, strutils]

import ../../app/timeline
import ./[acts, report]


const  #  Fix walk of person over page.
  ACTS = 40  ## Count random picks, fewer than page keeps.
  KEYS_HELD = 70  ## Count turns of slider by one held key, more than page keeps steps.
  WORKS = ["Attractor", "Julia", "Lace"]
  FAULTS = ["Copied", "Filled", "Bursting"]

proc pixels(canvas: JsObject): cstring {.importjs: "#.toDataURL()".}
  ## Read what canvas shows, as one text.

proc pressKey(key: cstring; is_ctrl, is_meta, is_shift: bool; is_alt = false): bool {.importjs:
    "(!document.activeElement.dispatchEvent(new KeyboardEvent('keydown', {key: #, ctrlKey: #, " &
        "metaKey: #, shiftKey: #, altKey: #, bubbles: true, cancelable: true})))".}
  ## Press key where focus stands, and tell whether page took it for itself.

proc initKey(kind, key: cstring; is_repeat: bool): JsObject {.importjs:
    "new KeyboardEvent(#, {key: #, repeat: #, bubbles: true})".}
  ## Make event of key as browser makes it.


proc button(name: string): JsObject =
  ## Find button by its words.
  all("#acts button").filterIt(it.text == name)[0]

proc isOff(name: string): bool = $button(name).getAttribute("aria-disabled").to(cstring) == "true"
  ## Tell whether button says that it has nothing to do.


proc state(): string =
  ## Read what page shows of picks.
  let checked = all("input:checked").mapIt($it.id.to(cstring))
  [$DOCUMENT.documentElement.dataset.work.to(cstring), checked.join(" "), byId("planted").text,
    $byId("turn").value.to(cstring), byId("about").text].join("; ")


proc change(fault: string) =
  ## Click check box of fault, so that it joins those planted or leaves them.
  discard byId("fault-" & fault).click()


proc slide(place: string) =
  ## Move slider to place and let go, as person does.
  turnTo(place)
  discard byId("turn").dispatchEvent(initEvent("change"))


proc checkSteps() =
  ## Hold that undo and redo give each state again, over random picks.
  while not isOff("Undo"): discard button("Undo").click()  # Checks before this one left steps.
  var
    random = initRand(0)
    states = @[state()]
  for _ in 1..ACTS:
    case random.rand(4)
    of 0: pick("work", random.sample(WORKS))
    of 1, 2: change(random.sample(FAULTS))
    of 3: discard byId("clear").click()
    else: slide($(random.rand(20) / 20))
    if state() != states[^1]: states.add state()
  for expected in states[0..^2].reversed:
    discard button("Undo").click()
    expectThat state() == expected, "undo gives `" & expected & "`; got `" & state() & "`"
  expectThat isOff("Undo") and not isOff("Redo"), "oldest step has none before it"
  for expected in states[1..^1]:
    discard button("Redo").click()
    expectThat state() == expected, "redo gives `" & expected & "`; got `" & state() & "`"
  expectThat isOff("Redo") and not isOff("Undo"), "newest step has none after it"
  ended "Undo and redo show each pick again, in order"


proc checkClear() =
  ## Hold that one press takes each fault out, and that one undo plants them again.
  plant(FAULTS)
  slide("0.3")
  let planted = state()
  expectThat all("#faults input:checked").len == FAULTS.len, "page plants many faults at once"
  expectThat $byId("clear").getAttribute("aria-disabled").to(cstring) == "false", "button can act"
  discard byId("clear").click()
  let cleared = state()
  expectThat all("#faults input:checked").len == 0, "button takes each fault out"
  expectThat $byId("turn").value.to(cstring) == "0.3", "button leaves colours as they are"
  expectThat $byId("clear").getAttribute("aria-disabled").to(cstring) == "true",
    "button says that it has nothing to do"
  discard byId("clear").click()  # Leaves no step, since nothing changed.
  discard button("Undo").click()
  expectThat state() == planted, "one undo plants each fault again; got `" & state() & "`"
  discard button("Redo").click()
  expectThat state() == cleared, "redo clears them again"
  ended "One press clears each fault, and one undo brings all back"


proc checkDrag() =
  ## Hold undo while person still drags slider, and key that they hold at it.
  plant("Copied")
  pick("work", "Julia")
  pick("work", "Lace")
  slide("0.1")
  let before = state()
  turnTo("0.5")  # Person has not let go.
  let dragged = state()
  expectThat pressKey("z", true, false, false), "page takes key in middle of drag"
  expectThat state() == before, "undo takes drag back alone; got `" & state() & "`"
  discard button("Redo").click()
  expectThat state() == dragged, "redo gives drag again; got `" & state() & "`"
  discard button("Undo").click()
  slide("0.6")  # Person drags on, and lets go.
  discard button("Undo").click()
  expectThat state() == before, "drag that goes on after undo is one step"

  # Hold key that moves slider again and again, as browser tells it, and then let it go.
  let slider = byId("turn")
  discard slider.focus()
  for step in 1..KEYS_HELD:
    discard slider.dispatchEvent(initKey("keydown", "ArrowRight", step > 1))
    slide($(0.1 + 0.005 * float(step)))
  discard slider.dispatchEvent(initKey("keyup", "ArrowRight", false))
  discard button("Undo").click()
  expectThat state() == before, "key that person holds is one step; got `" & state() & "`"

  # Leave slider while key is down, so that it ends elsewhere.
  discard slider.focus()
  discard slider.dispatchEvent(initKey("keydown", "ArrowRight", false))
  slide("0.7")
  discard slider.blur()
  slide("0.8")
  discard button("Undo").click()
  expectThat $slider.value.to(cstring) == "0.7", "act ends as focus leaves slider"
  ended "Undo in middle of drag and after held key takes one act back"


proc checkColours() =
  ## Hold that picture takes its colours back, and that each picture keeps its own turn.
  plant()
  pick("work", "Lace")
  discard byId("pause").click()  # Frame of no time moves nothing, so colours alone differ.
  stepClock(STEP)
  let lace = $byId("picture").pixels
  pick("work", "Julia")
  slide("0")
  stepClock(STEP)
  let plain = $byId("picture").pixels
  slide("0.4")
  stepClock(STEP)
  let turned = $byId("picture").pixels
  expectThat turned != plain, "slider turns colours"
  slide("0.405")  # One step of slider, least that person can turn.
  stepClock(STEP)
  expectThat $byId("picture").pixels != turned, "least step turns colours"
  discard button("Undo").click()
  stepClock(STEP)
  expectThat $byId("picture").pixels == turned, "undo takes least step back"
  slide("0.9")
  pick("work", "Lace")  # No frame answered that turn, and it is none of lace.
  stepClock(STEP)
  expectThat $byId("picture").pixels == lace, "turn of one picture leaves other one as it was"
  discard button("Undo").click()
  for expected in [turned, plain]:
    discard button("Undo").click()
    stepClock(STEP)
    expectThat $byId("picture").pixels == expected, "undo gives colours of step before"
  discard byId("pause").click()
  ended "Undo turns colours back on picture itself"


proc checkFigures() =
  ## Hold that figures belong to picks that page shows: undo drops those of other fault.
  plant("Copied")
  plant()
  stepPanel()
  slide("0.7")
  stepPanel()
  expectThat byId("script").text.len > 0, "panel shows figures after pick"
  discard button("Undo").click()
  expectThat byId("script").text.len > 0, "undo of colours keeps figures"
  discard button("Undo").click()
  expectThat byId("script").text.len == 0, "undo of fault drops figures of fault before"
  stepPanel()
  let found = all("#stages .found").mapIt(it.text).join
  expectThat "copies" in found, "figures after undo are those of `Copied`; got `" & found & "`"
  ended "Figures follow undo as they follow pick"


proc checkKeys() =
  ## Hold keys of both acts, and focus on button that has nothing more to do.
  pick("work", "Attractor")
  pick("work", "Lace")
  let (newest, now) = (state(), "Lace")
  expectThat newest.startsWith(now), "page shows last pick"
  for (is_ctrl, is_meta) in [(true, false), (false, true)]:
    expectThat pressKey("z", is_ctrl, is_meta, false), "page takes key of undo"
    expectThat state().startsWith("Attractor"), "key undoes pick"
    expectThat pressKey("Z", is_ctrl, is_meta, true), "page takes key of redo"
    expectThat state() == newest, "key redoes pick"
  discard pressKey("z", true, false, false)
  discard pressKey("y", true, false, false)
  expectThat state() == newest, "second key redoes pick too"
  expectThat not pressKey("z", false, false, false), "page leaves letter alone"
  expectThat not pressKey("z", true, false, false, is_alt = true), "page leaves AltGr alone"
  expectThat state() == newest, "letter alone does nothing"

  # Pick more than page keeps, then go back to oldest step by button that has focus.
  for step in 1 .. 2 * STEPS_MAX: slide($((step mod 100) / 100))
  discard button("Undo").focus()
  var count = 0
  while not isOff("Undo"):
    discard button("Undo").click()
    inc count
  expectThat count == STEPS_MAX - 1, "page goes back to its oldest step; got `" & $count & "`"
  expectThat DOCUMENT.activeElement.text == "Undo", "button keeps focus after its last step"
  expectThat not button("Undo").disabled.to(bool), "button without step still takes focus"
  ended "Keys of editors undo and redo, and focus stays"


proc checkUndo*() =
  ## Hold undo and redo on page, in its picks, its colours, its figures and its keys.
  checkSteps()
  checkClear()
  checkDrag()
  checkColours()
  checkFigures()
  checkKeys()
