## Drive built page of works in Chromium, in each mode that `data-mode` of `body` names.
##   `tools/page.nim drive` runs this script before script of page.
##
##   |-------------|----------------------------------------------------------------------------|
##   | Mode        | What it holds                                                              |
##   |-------------|----------------------------------------------------------------------------|
##   | `laws`      | canvas shows what library draws, for each work, fault and turn of colours, |
##   |             | and panel shows what frames took, on clock that suite moves by hand        |
##   | `names`     | panel names each fault by what it did, over each picture                   |
##   | `ghosts`    | curves of picture without fault stay behind those of its fault             |
##   | `still`     | page of person who asked for less motion opens paused, with contrast alike |
##   | `words`     | in each language, words of table stay inside their boxes, page never       |
##   |             | scrolls sideways, and cost of frame stays in view beside each fault        |
##   |             | contrast of text and of figures is what WCAG 2.2 asks                      |
##   |             | title alone gives path of page                                             |
##   | `false`     | same, over page in false language: each shown word comes from table        |
##   | `languages` | page opens in language that serves person, and one press changes it all    |
##   | `settings`  | text of settings and page never disagree, over five visits                 |
##   | `lines…`    | typed line does what control does, and spoken one too, by browser, by host |
##   |             | or by neither                                                              |
##   | `views`     | page keeps views, over four visits, and gives and takes them as file       |
##   | `poster…`   | poster of picture reaches person by link, by host of page, or by no button |
##   | `measure`   | no law: time of frame for each work and fault, on real clock               |
##   |-------------|----------------------------------------------------------------------------|
##
##   Suite draws reference with library of its own, so page and suite share no state.
##   Each act of suite is event that page listens for: click and `input` (IX.5).
##   Clock stands still between steps, so no verdict depends on speed of machine (IX.12).

{.experimental: "strictFuncs".}

import std/[algorithm, jsffi, math, sequtils, strutils]

import pkg/glazier/words as longer
import pkg/tallier

import ../../app/shown
import ../../src/works
import ./[
  acts,
  contrast_page,
  language_page,
  lines_page,
  poster_page,
  report,
  settings_page,
  undo_page,
  views_page,
]


const  #  Fix steps of clock, and acts of suite.
  FRAMES_PICTURE = 6  ## Count frames that suite compares for each work.
  FRAMES_MEASURED = 48
    ## Count frames of each pick of mode `measure`; its figures are medians of last 30 or so.
  GHOST_PUT = 4.0  ## Give time of code in each frame that ghosts are checked with.
  FRAMES_FAULT = 3  ## Count frames that suite compares for each fault.
  HEIGHT_LOW = 560  ## Give height of window up to which panel scrolls away, since it takes 200.
  WIDTH_WIDE = 1180  ## Give width of window from which panel stands under picture as whole.
  SELECTOR_WORDS = "body *:not(script):not(style):not([data-notation]):not(.heard)"
    ## Select elements whose text comes from table; notation of picture is no word.




proc takeTimeToPut(milliseconds: float) {.importjs: "(HELD.put = #)".}
  ## Move held clock by so much whenever page puts pixels.

proc takeTimeToTurn(milliseconds: float) {.importjs: "(HELD.turn = #)".}
  ## Move held clock by so much whenever page takes cosine.
  ##   Julia set takes one for its number, and one for each palette that it turns.

proc countReadings() {.importjs:
    "(() => { HELD.sizes = 0; HELD.elements = 0; " &
        "const size = Object.getOwnPropertyDescriptor(HTMLElement.prototype, 'offsetWidth'); " &
        "Object.defineProperty(HTMLElement.prototype, 'offsetWidth', {...size, " &
        "get() { HELD.sizes += 1; return size.get.call(this); }}); " &
        "const make = document.createElement; document.createElement = function (...given) { " &
        "HELD.elements += 1; return make.apply(this, given); }; })()".}
  ## Count each size that page reads from now on, and each element that it makes.

proc sizesRead(): int {.importjs: "(HELD.sizes)".}
  ## Read count of sizes so far.

proc elementsMade(): int {.importjs: "(HELD.elements)".}
  ## Read count of elements so far.

proc framesAsked(): int {.importjs: "(HELD.asked.length)".}
  ## Count frames that page asked for and that have not run.

proc askLessMotion() {.importjs:
    "(window.matchMedia = (query) => ({matches: query.includes('prefers-reduced-motion')}))".}
  ## Answer page as system of person who asked for less motion does.

proc isShowing(canvas: JsObject; pixels: openArray[uint32]; width, height: int): bool {.importjs:
    "((c, p, w, h) => { const shown = new Uint32Array(c.getContext('2d')" &
        ".getImageData(0, 0, w, h).data.buffer); return c.width === w && c.height === h && " &
        "shown.every((pixel, i) => pixel === p[i]); })(#, #, #, #)".}
  ## Tell whether canvas shows pixels, each of them.

proc countColours(canvas: JsObject): int {.importjs:
    "((c) => new Set(new Uint32Array(c.getContext('2d')" &
        ".getImageData(0, 0, c.width, c.height).data.buffer)).size)(#)".}
  ## Count colours that canvas shows.




proc textLeaves(element: JsObject): bool {.importjs:
    "((e) => { const box = e.getBoundingClientRect(); " &
        "const over = parseFloat(getComputedStyle(e).fontSize) / 4; " &
        "return Array.from(e.childNodes)" &
        ".filter((n) => n.nodeType === 3 && n.data.trim()).some((n) => { " &
        "const r = document.createRange(); r.selectNodeContents(n); " &
        "const t = r.getBoundingClientRect(); return t.width > 0 && (t.left < box.left - 1 || " &
        "t.right > box.right + 1 || t.bottom > box.bottom + over || t.right > innerWidth + 1); " &
        "}); })(#)".}
  ## Tell whether text of element leaves box of element, or window.
  ##   Glyphs of tight line reach past its box by up to quarter of font size, and nothing is cut.

proc scrollToMiddle(element: JsObject) {.importjs: "#.scrollIntoView({block: 'center'})".}
  ## Scroll page until element stands in middle of window.

proc isUnder(element, other: JsObject): bool {.importjs:
    "((e, o) => { const [a, b] = [e.getBoundingClientRect(), o.getBoundingClientRect()]; " &
        "return a.top < b.bottom - 1 && a.bottom > b.top + 1 && a.left < b.right && " &
        "a.right > b.left; })(#, #)".}
  ## Tell whether box of other element covers part of box of element.

proc touches(a, b: JsObject): bool {.importjs:
    "((a, b) => { const text = (e) => { const r = document.createRange(); " &
        "r.selectNodeContents(e); return r.getBoundingClientRect(); }; " &
        "const [m, n] = [text(a), text(b)]; return m.left < n.right && n.left < m.right && " &
        "m.top < n.bottom && n.top < m.bottom; })(#, #)".}
  ## Tell whether words of two elements stand over each other.


proc onFrameReal(handler: proc ()) {.importjs: "requestAnimationFrame(#)".}
  ## Run handler at next frame of real clock.

proc nowReal(): float {.importjs: "performance.now()".}
  ## Read real clock, in milliseconds.


var  #  Hold reference, and language that page shows, since mode `words` takes each one in turn.
  STUDIO_SUITE: Studio
  SPOKEN = Language.English








proc stepBoth(work: WorkDrawn, turns: varargs[float]) =
  ## Move page and reference by one frame.
  stepClock(STEP)
  STUDIO_SUITE.draw(work, STEP / 1000, turns, {}, false)



proc stepLace(milliseconds: float) =
  ## Move page and reference by one frame of that length, while page shows lace.
  stepClock(milliseconds)
  STUDIO_SUITE.draw(Work.Lace, min(milliseconds / 1000, 0.1), [], {}, false)


iterator plantings(): Faults =
  ## Yield no fault, then each one alone, then all at once, and plant each set before.
  for faults in @[Faults({})] & toSeq(Fault).mapIt({it}) & @[{Fault.low..Fault.high}]:
    plant(faults.mapIt($it))
    yield faults
  plant()


proc expectPicture(work: WorkDrawn, claim: string) =
  ## Expect canvas to show what reference drew.
  expectThat byId("picture").isShowing(STUDIO_SUITE.sheet(work).pixels, SIDE, SIDE), claim



#[ Laws ]#

proc checkPictures() =
  ## Hold that page draws what library draws, for each picture that person picks.
  for work in Work.Attractor..Work.Lace:
    pick("work", $work)
    for frame in 1..FRAMES_PICTURE:
      stepBoth(work)
      expectPicture(work, "frame `" & $frame & "` of `" & $work & "` equals its reference")
    expectThat byId("picture").countColours > 4, "`" & $work & "` shows more than its ground"
    expectThat $DOCUMENT.documentElement.dataset.work.to(cstring) == $work, "page wears `" & $work &
        "`"
    let name = $byId("picture").getAttribute("aria-label").to(cstring)
    expectThat name == LUT_NAME_BY_WORK[work].words(SPOKEN), "picture has name of `" & $work & "`"
    ended "Picture `" & $work & "` equals what library draws"


proc checkFaults() =
  ## Hold that no fault changes picture, on page itself, and that all at once do not either.
  for faults in plantings():
    for work in Work.Attractor..Work.Lace:
      pick("work", $work)
      for _ in 1..FRAMES_FAULT: stepBoth(work)
      expectPicture(work, "`" & $faults & "` leaves `" & $work & "` as it is")
    let is_blurred = $byId("veil").styleOf.display.to(cstring) != "none"
    expectThat is_blurred == (Fault.Blurred in faults), "veil stands under `Blurred` alone"
    expectThat byId("planted").text == SPOKEN.plantedShown(faults.card), "page counts faults"
    ended "Faults `" & $faults & "` change no picture"


proc checkReadings() =
  ## Hold that page reads sizes under one fault alone, and makes elements under one alone.
  countReadings()
  for faults in plantings():
    let
      (sizes, elements) = (sizesRead(), elementsMade())
      row = all("#faults label")[0]
      margin = $row.style.marginRight.to(cstring)
    stepBoth(Work.Lace)
    expectThat (sizesRead() > sizes) == (Fault.LaidOut in faults), "sizes read under `" &
        $faults & "`"
    expectThat (elementsMade() > elements) == (Fault.Rebuilt in faults), "elements made under `" &
        $faults & "`"

    # Layout that nothing asks for costs nothing, so margin differs from frame to frame.
    expectThat ($row.style.marginRight.to(cstring) != margin) == (Fault.LaidOut in faults),
      "margin of row changes under `" & $faults & "`"
  ended "Page reads sizes and makes elements under fault of each alone"


proc checkTurns() =
  ## Hold that slider turns colours, in next frame or at once.
  for faults in [Faults({}), {Fault.Bursting}, {Fault.low..Fault.high}]:
    plant(faults.mapIt($it))
    for work in Work.Attractor..Work.Lace:
      pick("work", $work)
      stepBoth(work)
      let before = STUDIO_SUITE.sheet(work).turn
      for place in ["0.25", "1", "0.35"]: turnTo(place)  # end of slider among them
      expectPicture(work, "moves of slider wait for frame of `" & $work & "`")
      stepBoth(work, 0.35 - before)
      expectPicture(work, "colours of `" & $work & "` turn under `" & $faults & "`")
      turnTo("0")
      stepBoth(work, 0 - STUDIO_SUITE.sheet(work).turn)
      expectPicture(work, "colours of `" & $work & "` turn back under `" & $faults & "`")
  plant()
  ended "Slider turns colours, and picture takes many moves of it in one frame"


proc rowsShown(): seq[tuple[name, steps, found: string]] =
  ## Read rows of list that stand: name of stage, its steps, and what it copied, built or read.
  for row in all("#stages tr:not(.found)"):
    if not row.isShown: continue
    result.add (row.firstElementChild.text, row.lastElementChild.text, row.nextElementSibling.text)


proc cellsShown(message: Message): seq[string] =
  ## Read cells of row by name of its stage: mean, longest and steps; none where it is hidden.
  for row in all("#stages tr:not(.found)"):
    if row.firstElementChild.text != message.words(SPOKEN) or not row.isShown: continue
    for cell in 1..3: result.add row.children[cell].text


proc checkOpening() =
  ## Hold that page counts steps from its first frame on, before person picks anything.
  ##   Until first figures, curve has no axis, so no mark of rate has place to stand at.
  var steps: array[Stage, int]
  expectThat all(".mark").len > 0 and not all(".mark").anyIt(it.isShown),
    "curve shows no mark before its first figures"

  template counted(stage: Stage, steps_stage: untyped) = steps[stage] = steps_stage
    ## Keep steps of stage in last frame; attractor takes same count in each one.

  for _ in 1..FRAMES_PANEL:
    stepClock(STEP)
    STUDIO_SUITE.drawStaged(Work.Attractor, STEP / 1000, [], {}, false, counted)
  for stage in [Stage.Compute, Stage.Light, Stage.Colour]:
    let shown = cellsShown(LUT_NAME_BY_STAGE[stage])
    expectThat shown.len == 3 and shown[2] == SPOKEN.countShown(steps[stage]),
      "first figures give steps of `" & $stage & "`; got `" & $shown & "`"
  expectThat all(".mark").anyIt(it.isShown), "first figures give marks their places"
  ended "Page counts steps from its first frame on"


proc points(id: string): seq[string] = ($byId(id).getAttribute("d").to(cstring)).split('L')
  ## Read points of curve, start of line first.


proc checkPoints(id: string, values: openArray[float], ms_axis: float, is_logarithmic: bool) =
  ## Hold height of each point of curve, in thousandths of its box, against count of values.
  let points = points(id)
  expectThat points.len > 100, "`" & id & "` has its points"
  for i, point in points[1..^1]:
    let
      height = 1000 - point.splitWhitespace[1].parseInt
      time = ms_axis * float(i + 1) / float(points.len - 1)
      over = float(values.countIt(it >= time)) / float(values.len)
      expected =
        if not is_logarithmic: 1 - over
        elif over == 0: 1.0
        else: ln(1 / over) / ln(1000.0)  # Three decades fill box.
    if abs(float(height) - 1000 * expected) <= 1: continue
    expectThat false, "`" & id & "` gives `" & $height & "` at `" & $time & "` ms, not `" &
        $(1000 * expected) & "` thousandths"
    break


proc checkCurve() =
  ## Hold that curve gives share of frames under each time, against count of frames themselves.
  plant($Fault.Overrun)
  plant()
  for _ in 1..FRAMES_COUNTED: stepLace(STEP)
  var spans: seq[float]
  for i in 0..<40: spans.add [10.0, 12.0, 50.0, 90.0, 200.0][i * i mod 5]
  spans.add 600.0  # Panel waits half second between two drawings, so this frame ends in one.
  for span in spans: stepLace(span)

  expectThat byId("axis").text == SPOKEN.axisShown(768), "axis doubles until it holds slowest"
  checkPoints("curve-frame", spans, 768, is_logarithmic = false)
  expectThat byId("slow").text == SPOKEN.fewShown(spans.len), "few frames give no hundredth"

  # Hold that each mark stands at its own time.
  for mark in all(".mark"):
    if not mark.isShown: continue
    let
      place = ($mark.style.left.to(cstring)).strip(chars = {'%'}).parseFloat / 100
      time = mark.lastElementChild.text.replace(",", "").parseFloat
    expectThat abs(place * 768 - time) <= 0.06, "mark of `" & $time & "` ms stands at its time"

  # Turn to logarithmic scale, where each decade of slow frames takes third of height.
  let points_linear = points("curve-frame")
  discard byId("log").click()
  checkPoints("curve-frame", spans, 768, is_logarithmic = true)
  expectThat $byId("log").getAttribute("aria-pressed").to(cstring) == "true", "button is pressed"
  expectThat all("#levels i").mapIt(it.text) == @["90", "99", "99.9"], "lines name their shares"
  discard byId("log").click()
  expectThat points("curve-frame") == points_linear, "second press brings first scale back"

  # Hold that slow frames count for as long as curve holds them, past frames that rows cover.
  for _ in 1..10: stepLace(200)
  for _ in 1..READINGS + 40: stepLace(STEP)
  expectThat byId("slow").text.startsWith(SPOKEN.slowShown(200, 1).split(',')[0]),
    "slow frames stay in curve; got `" & byId("slow").text & "`"
  expectThat byId("axis").text == SPOKEN.axisShown(768), "axis holds slowest frame of curve"
  ended "Curve gives share of frames under each time, on both scales"


proc countFrames(): int =
  ## Read how many frames last figures cover; none where they cover too few to speak of hundredth.
  let words = byId("slow").text.split(' ')
  if words.len > 2 and words[^1] == "frames": result = words[^2].replace(",", "").parseInt


proc stepMeasured(spans: openArray[float]): seq[float] =
  ## Move page by these spans in turn until panel shows figures of each frame so far, and give time
  ##     of each one; `GHOST_PUT` of it is code.
  const (least, most) = (100, 1000)  # Panel draws each half second, so it meets last frame soon.
  for _ in 1..FRAMES_COUNTED: stepClock(STEP)
  for frame in 0..<most:
    let span = spans[frame mod spans.len]
    stepClock(span)
    result.add span + GHOST_PUT
    if result.len >= least and countFrames() == result.len: return
  expectThat false, "panel shows figures of each frame so far"


proc checkGhosts() =
  ## Hold that both curves of same picture without fault stay behind those of fault.
  ##   Lean times fall between points of longer axis, so point that is read beside its own shows.
  const (spans_lean, spans_slow) = ([11.0, 12.5, 21.0, 30.0, 39.0], [60.0, 90.0, 200.0])

  proc paths(name: string): seq[seq[string]] = ["-frame", "-code"].mapIt(points(name & it))
    ## Read both curves, or both ghosts.

  proc isGhostShown(): bool = $byId("ghosts").styleOf.visibility.to(cstring) == "visible"
    ## Tell whether line that names ghosts is there to see.

  proc openCensus(is_open: bool) =
    ## Open census or close it, as person does.
    byId("census").open = is_open
    discard byId("census").dispatchEvent(initEvent("toggle"))

  const none_drawn = @[@[""], @[""]]
  takeTimeToPut(GHOST_PUT)
  pick("work", $Work.Julia)
  let
    lean = stepMeasured(spans_lean)
    before = paths("curve")
  expectThat paths("ghost") == none_drawn and not isGhostShown(), "lean frame has no ghost"

  # Hold that count that begins again, at first turn of colours or after pause, costs no ghost.
  turnTo("0.5")
  stepPanel()
  for _ in 1..2: discard byId("pause").click()
  stepPanel()
  expectThat paths("curve") != before, "curves stand for few frames now"

  # Hold that curves become ghosts in act that plants fault, and stand on axis that holds both.
  plant($Fault.Copied)
  expectThat paths("curve") == none_drawn and paths("ghost") == before,
    "curves of lean frame stay as ghosts"
  expectThat byId("axis").text == SPOKEN.axisShown(48), "ghost keeps its axis"
  let interval = lean.sorted[lean.len div 2]
  expectThat isGhostShown() and byId("ghost").text == SPOKEN.ghostShown(GHOST_PUT, interval),
    "line gives both times of lean frame; got `" & byId("ghost").text & "`"
  let slow = stepMeasured(spans_slow)
  for is_logarithmic in [false, true]:
    checkPoints("ghost-frame", lean, 384, is_logarithmic)
    checkPoints("ghost-code", [GHOST_PUT], 384, is_logarithmic)
    checkPoints("curve-frame", slow, 384, is_logarithmic)
    discard byId("log").click()
  expectThat byId("axis").text == SPOKEN.axisShown(384), "axis holds slowest frame of both"

  # Hold that few frames never take place of many, and that each picture has ghost of its own.
  plant()
  expectThat paths("ghost") == none_drawn and not isGhostShown(), "ghosts go with last fault"
  stepPanel()
  expectThat paths("curve") != none_drawn, "panel shows few frames"
  plant($Fault.Copied)
  expectThat paths("ghost") == before, "ghosts of many frames stay"
  pick("work", $Work.Lace)
  expectThat paths("ghost") == none_drawn, "picture that never ran lean has no ghost"
  pick("work", $Work.Julia)
  expectThat paths("ghost") == before, "picture finds its ghosts again"

  # Hold that open census takes no ghost of shut one, since it costs time of its own.
  for (is_open, drawn) in [(true, none_drawn), (false, before)]:
    openCensus(is_open)
    expectThat paths("ghost") == drawn, "ghosts belong to census as it stands"

  # Hold that page that is paused keeps its figures as census opens, until person plays it.
  plant()
  let many = stepMeasured(spans_lean)
  discard byId("pause").click()
  openCensus(true)
  checkPoints("curve-frame", many, 48, is_logarithmic = false)
  discard byId("pause").click()
  expectThat paths("curve") == none_drawn, "figures of shut census go as page plays on"
  openCensus(false)

  # Hold that axis stays long where lean frames were slower ones.
  let lean_slow = stepMeasured(spans_slow)
  plant($Fault.Copied)
  let fast = stepMeasured(spans_lean)
  checkPoints("ghost-frame", lean_slow, 384, is_logarithmic = false)
  checkPoints("curve-frame", fast, 384, is_logarithmic = false)
  plant()
  takeTimeToPut(0)
  ended "Curves of same picture without fault stay behind those of fault"


proc checkNames() =
  ## Hold that list names each fault by count, and that lean frame has none of them.
  ##   Steps of page equal those of reference, or pass them where fault does more.
  type Sign = enum Copied, Built, Made, Read, Again, Further, Added
    ## Define signs of fault: value copied, array built, element made, size read, stage that runs
    ##     again, stage that takes more steps, and stage that no lean frame runs.
  const
    lut_words_by_sign: array[Copied..Again, seq[string]] = [
      @["copy", "copies"], @["array"], @["element"], @["size"], @["runs"]
    ]  # Words by which list says each sign.
    lut_signs_by_fault: array[Fault, set[Sign]] = [
      Fault.Copied: {Copied}, Fault.Built: {Built}, Fault.Grown: {Copied, Further},
      Fault.Filled: {Further}, Fault.Called: {}, Fault.Overrun: {Further},
      Fault.Repeated: {Further}, Fault.Unchanged: {Further}, Fault.Searched: {Further},
      Fault.Unread: {Added}, Fault.Clocked: {Again}, Fault.Bursting: {Again},
      Fault.Hoarded: {Copied, Added}, Fault.LaidOut: {Read, Added},
      Fault.Rebuilt: {Made, Added}, Fault.Blurred: {}, Fault.ReadBack: {Again}
    ]
  for work in Work.Attractor..Work.Lace:
    pick("work", $work)
    var names_lean: seq[string]
    for faults in plantings():

      # Run page and reference, and keep most steps that reference takes in one frame.
      #   Stage that took none in some frame gives none, as round of lace that comes seldom.
      var steps, steps_least: array[Stage, int]
      for stage in Stage: steps_least[stage] = high(int)
      for frame in 1..FRAMES_COUNTED:
        var steps_frame: array[Stage, int]

        template counted(stage: Stage, steps_stage: untyped) = steps_frame[stage] += steps_stage
          ## Add steps of stage to those of frame.

        if Fault.Bursting in faults:  # Two moves, of which second one takes colours back.
          for place in ["0.5", "0"]: turnTo(place)
        stepClock(STEP)
        STUDIO_SUITE.drawStaged(WorkDrawn(work), STEP / 1000, [], {}, false, counted)
        if frame <= FRAMES_COUNTED - 2:
          for stage in Stage:
            steps[stage] = max(steps[stage], steps_frame[stage])
            steps_least[stage] = min(steps_least[stage], steps_frame[stage])

      for stage in Stage:
        if steps_least[stage] == 0: steps[stage] = 0

      # Read signs from rows.
      var signs: set[Sign]
      let rows = rowsShown()
      for (name, shown, found) in rows:
        for sign in Copied..Again:
          if lut_words_by_sign[sign].anyIt(it in found): signs.incl sign
        for stage in [Stage.Compute, Stage.Light, Stage.Colour]:
          if name != LUT_NAME_BY_STAGE[stage].words(SPOKEN): continue
          let count = (if shown.len == 0: 0 else: shown.replace(",", "").parseInt)
          expectThat count >= steps[stage], "`" & $faults & "` count steps of `" & $work & "`"
          if count > steps[stage]: signs.incl Further
      if faults == {}: names_lean = rows.mapIt(it.name)
      elif rows.anyIt(it.name notin names_lean): signs.incl Added
      var expected: set[Sign]
      for fault in faults: expected.incl lut_signs_by_fault[fault]
      expectThat (Copied in signs) == (Copied in expected), "fault that copies nothing shows none"
      expectThat expected <= signs, "list names `" & $faults & "` in `" & $work & "`; got `" &
          $signs & "`"
      if expected == {}:
        expectThat signs == {}, "list names nothing under `" & $faults & "`; got `" & $signs & "`"
  ended "List names each fault that tallier can count"
  report "  [SKIPPED] list names `Called`: no engine tells page how often it calls routine"
  report "  [SKIPPED] list names `Blurred`: graphics process paints, and no page can count there"


proc checkSeldom() =
  ## Hold that stage which works in some frames alone gives no steps, whichever frames count.
  var rounds = 0
  for i in 1..12:  # Each pick starts at another place of round, which takes 1.6 s.
    if i mod 2 == 1: plant($Fault.Overrun) else: plant()
    let round_before = STUDIO_SUITE.lace.round
    for _ in 1..4: stepLace(100)  # Tally counts for 0.4 s, where frames are so long.
    if STUDIO_SUITE.lace.round != round_before: inc rounds
    for _ in 1..FRAMES_PANEL: stepLace(STEP)
    expectThat cellsShown(Message.StageCompute)[2] == "", "round of lace gives no steps"
  expectThat rounds > 0, "round came while tally counted"
  plant()
  ended "Stage that rests in some frames gives no steps"


proc checkMove() =
  ## Hold that one move of slider is counted, also once panel shows its figures.
  for faults in [Faults({}), {Fault.Bursting}]:
    plant(faults.mapIt($it))
    for _ in 1..FRAMES_PANEL: stepLace(STEP)
    expectThat rowsShown().allIt("runs" notin it.found), "no stage ran again before any move"
    for place in ["0.5", "0"]: turnTo(place)
    for _ in 1..FRAMES_PANEL: stepLace(STEP)
    let found = rowsShown().filterIt(it.name == Message.StageColour.words(SPOKEN))[0].found
    expectThat found == (if faults == {}: "" else: SPOKEN.runsShown(3)),
      "two moves and one frame are three runs under `Bursting` alone; got `" & found & "`"

  # Hold same after each act that has tally begin again.
  proc checkAgain(act: string) =
    ## Move slider twice, and expect its runs.
    for _ in 1..FRAMES_PANEL: stepLace(STEP)
    for place in ["0.5", "0"]: turnTo(place)
    for _ in 1..FRAMES_PANEL: stepLace(STEP)
    let found = rowsShown().filterIt(it.name == Message.StageColour.words(SPOKEN))[0].found
    expectThat found == SPOKEN.runsShown(3), "list counts moves after " & act

  for _ in 1..2: discard byId("pause").click()
  checkAgain("pause")
  discard byId("pause").click()
  stepClock(STEP)  # Page draws once and rests, so play finds no frame that page asked for.
  discard byId("pause").click()
  for _ in 1..FRAMES_PANEL: stepLace(STEP)
  expectThat cellsShown(Message.StageColour)[2] != "", "list counts steps after page rested"
  for is_open in [true, false]:
    byId("census").open = is_open
    discard byId("census").dispatchEvent(initEvent("toggle"))
    checkAgain("census")
  plant()
  ended "List counts each move of slider"


proc checkPause() =
  ## Hold that paused page asks for no frame, and draws once for each act.
  discard byId("pause").click()
  expectThat byId("pause").text == Message.NamePlay.words(SPOKEN), "button offers to play"
  stepClock(STEP)
  expectThat framesAsked() == 0, "paused page asks for no frame"
  turnTo("0.1")
  turnTo("0.2")
  expectThat framesAsked() == 1, "two acts of paused page ask for one frame"
  stepClock(STEP)
  expectThat framesAsked() == 0, "paused page rests after its act"

  # Pick each work and fault, and see that no picture moves.
  turnTo($STUDIO_SUITE.sheet(Work.Lace).turn)
  stepClock(STEP)
  for work in Work.Attractor..Work.Lace:
    pick("work", $work)
    for faults in plantings():
      stepClock(STEP)
      expectPicture(work, "`" & $work & "` stands still while paused, under `" & $faults & "`")
      expectThat byId("script").text.len == 0, "no figure stays from fault before `" & $faults & "`"
      expectThat byId("waits").isShown, "page says when cost comes"
  plant()
  stepClock(STEP)
  discard byId("pause").click()
  expectThat byId("pause").text == Message.NamePause.words(SPOKEN), "button offers to pause"
  stepClock(STEP)
  expectThat framesAsked() == 2, "page moves again, and tally follows its frames"
  ended "Paused page draws once for each act, and rests"


proc checkCensus() =
  ## Hold that chart of census draws only while person has it open.

  proc open(is_open: bool) =
    ## Open census or close it, as person does.
    byId("census").open = is_open
    discard byId("census").dispatchEvent(initEvent("toggle"))
    stepLace(STEP)

  let chart = byId("chart")
  for _ in 1..FRAMES_PANEL: stepLace(STEP)
  expectThat chart.countColours == 1, "closed census draws nothing"
  open(true)
  expectThat chart.countColours > 4, "open census draws its chart"
  expectThat chart.clientHeight.to(float) / chart.height.to(float) < 2,
    "row of chart takes less than two pixels"
  expectThat byId("census-line").text.len > 0 and byId("census-line").offsetHeight.to(float) > 0,
    "open census says in words what its bars count"
  expectThat $chart.getAttribute("aria-labelledby").to(cstring) == "census-line",
    "person who hears page gets same words as name of chart"

  # Hold that list counts stage of census while it is open, and drops its row after.
  let name = Message.StageCensus.words(SPOKEN)
  for _ in 1..FRAMES_PANEL: stepLace(STEP)
  expectThat rowsShown().anyIt(it.name == name and it.steps.len > 0), "list counts open census"
  expectThat rowsShown().allIt("runs" notin it.found), "open census is no fault"
  open(false)
  for _ in 1..FRAMES_PANEL: stepLace(STEP)
  expectThat not rowsShown().anyIt(it.name == name), "list has no row of closed census"
  ended "Census draws while it is open, and never before"


proc shareShown(bar: int, stage: string): float =
  ## Read share of bar that stage takes, 0 for bar of mean frame and 1 for that of slowest.
  let piece = all(".split")[bar].querySelector(cstring("[data-stage=" & stage & "]"))
  ($piece.style.width.to(cstring)).strip(chars = {'%'}).parseFloat / 100


proc checkFigures() =
  ## Hold that figures come from clock of page, one frame slower than others, and go at each pick.
  const
    put = 2.0  # Time that code takes in each frame, in milliseconds.
    put_slow = 20.0  # Time that it takes in one frame.
    paint = 3.0  # Time that browser takes after each frame.
  plant($Fault.Overrun)  # Each pick measures from its first frame.
  plant()
  takeTimeToPut(put)
  for frame in 1..200:
    takeTimeToPut(if frame == 60: put_slow else: put)
    stepClock(STEP, paint)
  let
    frames = byId("slow").text.split(' ')[^2].parseInt
    mean = (put * float(frames - 1) + put_slow) / float(frames)

  # Hold words beside curve, and curve of code.
  expectThat frames > 100, "curve covers frames so far"
  expectThat byId("interval").text == SPOKEN.millisecondsShown(STEP + put),
    "interval goes from frame to frame"
  expectThat byId("script").text == SPOKEN.millisecondsShown(put), "script is time of code"
  expectThat byId("slow").text == SPOKEN.slowShown(STEP + put_slow, frames),
    "one frame in hundred is slow one"
  expectThat not byId("waits").isShown, "figures stand in place of words that promise them"
  checkPoints("curve-code", repeat(put, frames - 1) & put_slow, 48, is_logarithmic = false)

  # Hold rows and bars.
  expectThat cellsShown(Message.StageCanvas)[0..1] == @[SPOKEN.numberShown(mean),
      SPOKEN.numberShown(put_slow)], "row of canvas holds mean and longest time of put"
  expectThat cellsShown(Message.StageBrowser)[0..1] == @[SPOKEN.numberShown(paint), ""],
    "row of browser holds mean time of paint, and no longest one"
  expectThat cellsShown(Message.StageWait)[0] == SPOKEN.numberShown(STEP - paint),
    "row of wait holds rest of frame"
  expectThat cellsShown(Message.StageColour)[0] == SPOKEN.numberShown(0), "other row takes none"
  let whole = STEP + mean
  expectThat abs(shareShown(0, "Canvas") - mean / whole) < 0.001, "bar of mean frame gives share"
  expectThat abs(shareShown(0, "Browser") - paint / whole) < 0.001, "bar gives browser its share"
  expectThat abs(shareShown(1, "Canvas") - put_slow / (STEP + put_slow)) < 0.001,
    "bar of slowest frame gives its share"

  # Hold sentence that person hears once, where each of its three times differs.
  plant($Fault.Overrun)
  plant()
  for frame in 1..FRAMES_PANEL:
    takeTimeToPut(if frame mod 3 == 0: put_slow else: put)
    stepClock(STEP, paint)
  expectThat byId("status").text == SPOKEN.figuresShown(STEP + put_slow, put, STEP + put),
    "page says slowest frame, code and whole frame; got `" & byId("status").text & "`"
  takeTimeToPut(put)

  # Hold that row of wait stays empty where mean of browser passes rest of frame, and bar too.
  plant($Fault.Overrun)
  plant()
  for _ in 1..FRAMES_PANEL: stepClock(STEP, STEP + paint)
  expectThat cellsShown(Message.StageBrowser)[0] == SPOKEN.numberShown(STEP + paint),
    "row of browser holds time past step"
  expectThat cellsShown(Message.StageWait)[0].len == 0, "row of wait holds no figure, and no 0"
  expectThat Message.StageWait.words(SPOKEN) notin
    $all(".split")[0].getAttribute("aria-label").to(cstring), "bar says no wait"
  takeTimeToPut(0)
  plant($Fault.Copied)
  for id in ["script", "interval"]:
    expectThat byId(id).text.len == 0, "`" & id & "` keeps no figure of fault before"
  for cell in all("#stages td, #bars dd"):
    expectThat cell.text.len == 0, "list keeps no figure of fault before"
  plant()
  ended "Figures come from clock of page, and go with each pick"


proc checkLong() =
  ## Hold curve of code over more frames than it keeps, and mean of browser over frames of rows.
  const
    frames = FRAMES_COUNTED + TIMES + 200  # So first frames leave curve, which keeps `TIMES`.
    (paint, paint_late) = (2.0, 6.0)  # Time of browser in first half of frames of rows, and after.
  plant($Fault.Overrun)
  plant()
  var puts: seq[float]
  for frame in 1..frames:
    puts.add (if frame < 100: 300.0 elif frame < 400: 90.0 elif frame mod 8 == 0: 30.0 else: 2.0)
    takeTimeToPut(puts[^1])
    let span = (if frame == frames: 600.0 else: STEP)  # Panel draws in frame that ends so late.
    stepClock(span, if frame <= frames - READINGS div 2: paint else: paint_late)

  # Hold points of curve; frame that ends in one step holds code of step before.
  let codes = puts[^(TIMES + 1) .. ^2]
  checkPoints("curve-code", codes, 768, is_logarithmic = false)
  discard byId("log").click()
  checkPoints("curve-code", codes, 768, is_logarithmic = true)
  discard byId("log").click()

  # Hold mean of browser, which page reads in some frames alone, so it can miss by one of them.
  let shown = cellsShown(Message.StageBrowser)[0].parseFloat
  expectThat abs(shown - (paint + paint_late) / 2) < 0.2,
    "row of browser holds mean over frames of rows; got `" & $shown & "`"
  takeTimeToPut(0)
  ended "Curve of code and mean of browser cover frames that they say"


proc checkCode() =
  ## Hold that time of code takes in answers to events, which run between frames.
  pick("work", $Work.Julia)
  plant($Fault.Bursting)
  stepPanel()
  takeTimeToTurn(1)
  for _ in 1..60:
    for place in ["0.3", "0.6", "0"]: turnTo(place)
    stepClock(STEP)

  # Each answer takes one cosine for its number and one for palette, and frame takes one.
  expectThat cellsShown(Message.StageCompute)[0] == SPOKEN.numberShown(4), "answers compute again"
  expectThat cellsShown(Message.StageColour)[0] == SPOKEN.numberShown(3), "answers colour again"
  expectThat byId("script").text == SPOKEN.millisecondsShown(7), "code holds answers; got `" &
      byId("script").text & "`"
  takeTimeToTurn(0)
  plant()
  ended "Time of code holds answers to events"


proc checkBars() =
  ## Hold that no piece of bar leaves it, however few stages take time.
  pick("work", $Work.Lace)
  takeTimeToPut(500)
  for _ in 1..FRAMES_PANEL: stepClock(1)
  for bar in all(".split"):
    expectThat bar.scrollWidth.to(int) <= bar.clientWidth.to(int), "pieces stay inside their bar"
  for piece in all(".split i"):
    expectThat piece.isShown == ($piece.style.width.to(cstring) != "0%"),
      "bar has no gap for stage that took no time"
  takeTimeToPut(0)
  ended "Pieces of each bar stay inside it"


proc checkStill() =
  ## Hold that page opens paused where person asked for less motion.
  expectThat byId("pause").text == Message.NamePlay.words(SPOKEN), "page opens paused"
  stepClock(STEP)
  STUDIO_SUITE.draw(Work.Attractor, 0, [], {}, false)
  expectPicture(Work.Attractor, "page shows picture that library opens with")
  expectThat byId("waits").isShown, "page says when cost comes"
  expectThat rowsShown().len == 0, "list has no row before its first figures"
  expectThat framesAsked() == 0, "page asks for no further frame"
  ended "Page opens paused where person asked for less motion"



#[ Words ]#

proc checkCost() =
  ## Hold that curve of frame times stays in view, wherever person picks fault, and that whole
  ##     panel does where window is wide; low window shows picture and fault alone.
  stepPanel()
  pick("work", $Work.Lace)
  for milliseconds in [STEP, 60.0, 100.0, 300.0, 700.0, 1500.0]:  # Slowest frame of each axis.
    stepClock(milliseconds)
    for _ in 0..int(500 / STEP): stepClock(STEP)  # Panel waits half second between two drawings.
    let labels = all(".mark b, #levels i").filterIt(it.isShown)
    for i, label in labels:
      for other in labels[i+1..^1]:
        expectThat not label.touches(other), "label `" & label.text & "` leaves `" &
            other.text & "` free on axis of `" & byId("axis").text & "`"
    expectThat labels.len >= 7, "curve keeps two marks at least, and its three shares"
  let
    is_wide = WINDOW.innerWidth.to(int) >= WIDTH_WIDE
    is_low = WINDOW.innerHeight.to(int) <= HEIGHT_LOW
  expectThat byId("picture").clientWidth.to(int) >= 240, "picture keeps size that shows it"
  for row in all("#faults label"):
    row.scrollToMiddle
    expectThat row.standsInWindow, "window shows fault that person picks"
    expectThat is_low or byId("times").standsInWindow, "window shows curve beside `" &
        $row.textContent.to(cstring) & "`"
    if is_wide and not is_low:
      expectThat byId("cost").standsInWindow, "wide window shows whole panel"
  if is_low:
    let head = byId("cost-head")
    head.scrollToMiddle
    let top = head.getBoundingClientRect().top.to(float)
    WINDOW.scrollBy(0, 100)
    expectThat abs(top - 100 - head.getBoundingClientRect().top.to(float)) <= 1,
      "panel scrolls away with rest of page"
  ended "Cost of frame stays in view beside each fault"

  # Walk controls as keyboard does, forwards and back, and see that panel never covers one.
  #   Page hides field for file, since button opens it, and button for text that nobody lost.
  #   Browser scrolls field of whole text to its caret, so no window has to show all of that one.
  for details in all("details"): details.open = true
  let controls = all("a, input, button, summary").filterIt(not it.hidden.to(bool))
  for control in controls & controls.reversed:
    control.focus()
    let name = $control.tagName.to(cstring) & " " & control.text
    expectThat control.standsInWindow, "window shows control that has focus: `" & name & "`"
    if $control.id.to(cstring) == "log": continue  # Stands in panel itself.
    expectThat not control.isUnder(byId("times")), "panel covers no control that has focus: `" &
        name & "`"
  ended "Control that has focus is never under panel"


proc checkHearing() =
  ## Hold that person who hears page hears what panel shows by colour or by place alone.
  takeTimeToPut(2)
  pick("work", $Work.Julia)
  for _ in 1..FRAMES_PANEL: stepClock(STEP, 3)
  for bar in all(".split"):
    let
      name = $bar.getAttribute("aria-label").to(cstring)
      expected = SPOKEN.splitShown([(Message.StageCanvas.words(SPOKEN), 2.0),
          (Message.StageBrowser.words(SPOKEN), 3.0),
          (Message.StageWait.words(SPOKEN), STEP - 3)], STEP + 2)
    expectThat name == expected, "bar says time of each part; got `" & name & "`"
  takeTimeToPut(0)
  pick("work", $Work.Lace)
  plant($Fault.LaidOut)
  stepPanel()
  let found = all("#stages .found td").filterIt(it.text.len > 0)
  expectThat found.len > 0, "list says what stage read"
  for cell in found:
    let head = byId($cell.headers.to(cstring))
    expectThat not head.isNull and head.text == cell.parentElement.previousElementSibling
        .firstElementChild.text, "cell names its stage as its head"
  let curve = all(".curve")[0]
  expectThat $curve.getAttribute("aria-labelledby").to(cstring) == "axis slow",
    "curve takes its words as its name"
  expectThat byId("status").text.len > 0, "page says once that figures came"
  expectThat $byId("planted").getAttribute("role").to(cstring) == "status",
    "page says how many faults stand, also while it is paused"
  let status = byId("status").text
  for _ in 1..60: stepClock(STEP)
  expectThat byId("status").text == status, "page says it once alone"
  plant()
  expectThat byId("status").text.len == 0, "words go with figures"
  ended "Person who hears page hears bars, rows and curve"


func isMarked(text: string): bool =
  ## Tell whether text holds no word, or stands between marks of false language.
  not text.isWords or (text.startsWith(MARK_OPENING) and text.endsWith(MARK_CLOSING))


proc checkBoxes(is_false: bool) =
  ## Hold that words stay in their boxes, over each picture and fault.
  ##   Under false language, hold too that each shown word stands between marks, as table gives it.
  ##   Boxes mean something only where browser keeps true width of each glyph (`tools/drive.nim`).
  let widths = all("#works span, .keys dt").mapIt(it.getBoundingClientRect().width.to(float))
  expectThat widths.anyIt(abs(it - round(it)) > 0.01),
    "browser keeps true width of each glyph; got `" & $widths & "`"
  for details in all("details"): details.open = true
  breakText()  # So words on lines of settings show too.
  askWhich()  # So question of lines_page shows too.
  keepOne()  # So row of views_page shows too.
  var seen: seq[string]  # Words that failed once, so one fault prints one line.
  for work in Work.Attractor..Work.Lace:
    pick("work", $work)
    for faults in plantings():
      if work == Work.Lace:  # Cheapest picture, so panel shows its figures for each fault there.
        for _ in 1..FRAMES_PANEL:
          if Fault.Bursting in faults: turnTo("0.5")
          stepClock(STEP)
      for element in all(SELECTOR_WORDS):
        let words = $element.ownText
        if words in seen or not element.isShown: continue
        if words.allCharsInSet({'0'..'9', '.', ','}): continue  # Bare number is no word.
        let
          is_inside = not element.textLeaves
          is_held = not is_false or words.isMarked
        if not (is_inside and is_held): seen.add words
        expectThat is_inside, "words stay in box: `" & words & "`"
        expectThat is_held, "table holds words `" & words & "`"
      let root = DOCUMENT.documentElement
      expectThat root.scrollWidth.to(int) <= root.clientWidth.to(int), "page never scrolls sideways"
  ended "Words stay in their boxes, and page never scrolls sideways"

  # Read words that person hears and never sees; last of them come with figures after last pick.
  stepPanel()
  for element in all(".heard"):
    let words = element.text
    expectThat not is_false or words.isMarked, "table holds words `" & words & "`"
  for element in all("[aria-label], [title], [placeholder], [alt]"):
    for name in ["aria-label", "title", "placeholder", "alt"]:
      let value = element.getAttribute(cstring(name))
      if value.isNull: continue
      let words = $value.to(cstring)
      expectThat not is_false or words.isMarked, "table holds name `" & words & "`"
  ended "Table holds each name that person hears"


proc checkLanguage() =
  ## Hold that page names its language on its root, and on element that holds its words.
  expectThat $DOCUMENT.documentElement.lang.to(cstring) == $SPOKEN, "root names language"
  for element in all("main"):
    expectThat $element.lang.to(cstring) == $SPOKEN, "page names language on `main`"
  ended "Page names its language"


proc checkTitle() =
  ## Hold that title names pages above this one and then itself, and that page shows no such path.
  ##   Page is program, whose name stands at its top alone (GUIDE.md, How to build home pages).
  ##   Mark between names can come from style sheet, so text alone cannot tell that path is gone.
  let title = $DOCUMENT.title.to(cstring)
  expectThat title == "Delegations › Curator › Teacher",
    "title is path of page; got `" & title & "`"
  expectThat "›" notin all("main")[0].text and
      all("main nav, main .path, main a[href*='claude.ai/artifact']").len == 0,
    "page shows no path"
  ended "Title alone gives path of page"



#[ Measurement ]#

proc placeMeasured(): int =
  ## Give place of pick that this load of page measures, which hash of address holds.
  let hash = $WINDOW.location.hash.to(cstring)
  if hash.len > 1: hash[1..^1].parseInt else: 0


proc measure() =
  ## Report figures of page for one work and planting on real clock, then load page for next pick.
  ##   Page loads anew for each pick, so each one starts at opening of its picture.
  ##     Compiler of browser has then seen no other fault, as where person opens page and picks one.
  ##   Slider moves in each frame under `Fault.Bursting`, and its handler is timed too.
  ##   Counts of list stand beside them, since they say why.
  var
    picks: seq[(WorkDrawn, Faults)]
    frames = 0  # Frames since pick.
    answers: seq[float]
  for work in Work.Attractor..Work.Lace:
    for faults in plantings(): picks.add (WorkDrawn(work), faults)
  let
    at = placeMeasured()
    (work, faults) = picks[at]

  proc watch() =
    ## Wait until page writes its figures over enough frames, report them, and go on.
    inc frames
    if Fault.Bursting in faults:
      let start = nowReal()
      turnTo($(float(answers.len mod 90) / 100))
      answers.add nowReal() - start
    if frames < FRAMES_MEASURED or byId("script").text.len == 0:
      onFrameReal(watch)
      return

    # Give slowest frame first, since person feels that one (Article VII.13).
    var line = "    " & alignLeft($work, 10) & alignLeft(faults.named, 11) &
        "slowest " & alignLeft(all("#bars dd")[^1].text, 10) &
        "script " & alignLeft(byId("script").text, 10) & "interval " & byId("interval").text
    if Fault.Bursting in faults:
      let sorted = answers.sorted
      line.add "  handler " & formatFloat(sorted[^1], ffDecimal, 1) & " ms at most, " &
        formatFloat(sorted[sorted.len div 2], ffDecimal, 1) & " ms mostly"
    line.add "  " & all(".found span").mapIt(it.text).join(", ")
    report line

    # Load page for next pick, or end run.
    if at == picks.high:
      reportEnd(0)
      return
    WINDOW.location.hash = cstring($(at + 1))
    WINDOW.location.reload()

  pick("work", $work)
  plant(faults.mapIt($it))
  onFrameReal(watch)



#[ Entry ]#

proc runSuite(mode: string) =
  ## Check page in mode, then post end of run.
  if WINDOW.location.hash.to(cstring).len == 0: report "[Suite] Page of works, mode " & mode
  case mode
  of "laws":
    checkOpening()
    checkPictures()
    checkFaults()
    checkReadings()
    checkTurns()
    checkCurve()
    checkSeldom()
    checkCensus()
    checkMove()
    checkPause()
    checkFigures()
    checkLong()
    checkBars()
    checkCode()
    checkLanguage()
    checkUndo()
  of "ghosts": checkGhosts()
  of "names": checkNames()
  of "still":
    checkStill()
    checkContrast()
    ended "Contrast of paused page is what WCAG 2.2 asks"
  of "words":
    for language in Language:
      report "  In `" & $language & "`:"
      SPOKEN = language
      chooseLanguage(language)
      checkCost()
      checkHearing()
      checkTitle()
      checkBoxes(is_false = false)
      checkContrast()
      checkContrastBetween()
      ended "Contrast of each text and figure is what WCAG 2.2 asks"
  of "false": checkBoxes(is_false = true)
  of "languages": checkLanguages(); return
  of "settings": discard checkSettings(); return
  of "lines", "lines_host", "lines_none": discard checkLines(mode); return
  of "views": discard checkViews(); return
  of "poster", "poster_host", "poster_none", "poster_refused": discard checkPoster(mode); return
  of "measure":
    measure()
    return  # Run ends once last load gave its figures.
  else: expectThat false, "mode `" & mode & "` is known"
  reportEnd(if countFailures() > 0: 1 else: 0)


proc main() =
  ## Hold clock before script of page runs, and check page once it loaded.
  let mode = $DOCUMENT.body.dataset.mode.to(cstring)
  STUDIO_SUITE.prepare
  initReporter()
  if mode != "measure": holdClock()
  if mode == "still": askLessMotion()
  if mode == "languages": holdLanguages()
  if mode == "settings": holdSettings()
  if mode.startsWith("lines"): holdLines(mode)
  if mode == "views": holdViews()
  if mode.startsWith("poster"): holdFiles(mode)
  WINDOW.addEventListener(cstring("load"), proc (event: JsObject) = runSuite(mode))


main()
