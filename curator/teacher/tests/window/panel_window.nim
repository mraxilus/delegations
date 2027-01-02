## Hold that panel beside picture shows and does what page does, by pointer, wheel and keys.
##   Each act stands at place where last frame showed its control, so box that moves moves act too.
##   What each key and button does to control of any window is held by suite of glazier.
##     This suite holds what program makes of it, and that each control of panel has its act.
##   Box of text holds longer words than table has, since other language may bring them (XIII.9).
##   Not covered: shape of letters and of round corners, which glazier holds.

{.experimental: "strictFuncs".}

import std/[
  hashes, importutils, math, options, sequtils, strformat, strutils, unicode, unittest,
]

import glazier/[controls, extents, glyphs, lines, panes]
import glazier/sdl3 except Event
import glazier/words as longer

import ../../app/window as program {.all.}
import ../../app/texts_window {.all.}
import ../../app/[counts, looks_window, shown]
import ./acts

privateAccess(program.View)  # Suite reads language, and whether window is paused.
privateAccess(Controls)  # Suite reads where controls stand, and which of them keys go to.
privateAccess(Panel)  # Suite scrolls panel back to its top, and reads how far it went.
privateAccess(typeof(Controls().shown[0]))
privateAccess(TextLaid)  # Suite reads where each text stands.


const
  SIZES = [
    (1092, 720), (884, 512), (700, 480), (420, 900), (372, 640), (320, 480), (1500, 620),
  ]
    ## Hold sizes of window: as it opens, smallest picture beside panel and under it, and wide ones.
  BAR = 54.0  ## Give height at which bar of stages stands in panel that opens.
  RING = 5.0  ## Give room that ring of focus takes around its control.


iterator textsShown(): tuple[words: string, frame: FrameLaid] =
  ## Walk over each text of last frame, with its box.
  for i in 0..<COUNT_TEXTS:
    let text = Text(i)
    if TEXTS[i].words.len > 0:
      yield (TEXTS[i].words, (TEXTS[i].x, TEXTS[i].y, text.width, text.height))


proc place(words: string): float =
  ## Give height at which text stands.
  for text, frame in textsShown():
    if text == words: return frame.y
  doAssert false, "Panel should show text; got none for `" & words & "`."


proc isHandle(bench: Bench; x, y: float): bool =
  ## Tell whether handle that says how far controls went stands at place.
  bench.pixel(x, y).isColoured(LUT_HUES_BY_WORK[PICKED.work][Hue.Line])


func isApart(a, b: FrameLaid): bool =
  ## Tell whether two boxes share no pixel; those that touch may share hundredth of it.
  const rest = 0.01
  a.x + a.width <= b.x + rest or b.x + b.width <= a.x + rest or
      a.y + a.height <= b.y + rest or b.y + b.height <= a.y + rest

func isInside(a, b: FrameLaid): bool =
  ## Tell whether first box stands whole in second one.
  const rest = 0.01
  a.x >= b.x - rest and a.y >= b.y - rest and a.x + a.width <= b.x + b.width + rest and
      a.y + a.height <= b.y + b.height + rest


proc testPlace() =
  ## Hold where picture and panel stand.
  test "picture is largest square that leaves panel its room, in window of any size":
    for width in countup(320, 1600, 20):
      for height in countup(480, 1200, 20):
        let placed = place((width, height))
        checkpoint $width & " by " & $height
        check placed.picture.isInside(placed.room)
        check placed.room.isApart(placed.panel)
        check placed.room.width * placed.room.height + placed.panel.width * placed.panel.height ==
          float(width * height)
        check placed.panel.width >= 320 and placed.panel.height >= HEIGHT_LEAST
        check placed.picture.width == max(
          min(float(width) - WIDTH_PANEL, float(height)),
          min(float(width), float(height) - HEIGHT_LEAST)
        )


proc testButtons(bench: var Bench) =
  ## Hold what press on each control does.
  test "each picture has its button, and press on it shows that one":
    for work in [Work.Lace, Work.Julia, Work.Attractor]:
      bench.click("picture", ord(work))
      check PICKED.work == work
      check bench.title.startsWith(LUT_NAME_BY_WORK[work].words(Language.English))
      for other in WorkDrawn.low..WorkDrawn.high:
        let frame = bench.frame("picture", ord(other))
        check bench.pixel(frame.x + 8, frame.middle.y).isColoured(
          LUT_HUES_BY_WORK[work][Hue.Accent]) == (other == work)


  test "each fault of picture has its row, and press on it plants that one and takes it away":
    for fault in Fault.low..<Fault.LaidOut:
      checkpoint $fault
      for faults in [Faults({fault}), {}]:
        bench.click("fault", ord(fault))
        check PICKED.faults == faults
        var count = 0
        for text, _ in textsShown():
          count += ord(text == LUT_LINE_BY_FAULT[fault].words(Language.English))
        check count == faults.len  # Line of fault stands only while it is planted.


  test "fault of browser has row only where file planted it, and goes by press":
    for fault in Fault.LaidOut..Fault.high:
      check bench.frames("fault", ord(fault)).whole.height == 0
      program.restore(Picks(faults: {fault}))
      bench.step
      bench.click("fault", ord(fault))
      check PICKED.faults == {}


  test "button takes every fault away, and rests where none is planted":
    for fault in [Fault.Copied, Fault.Filled]: bench.click("fault", ord(fault))
    check PICKED.faults == {Fault.Copied, Fault.Filled}
    bench.click("clear")
    check PICKED.faults == {}
    let revision = PICKED.revision
    bench.click("clear")
    check PICKED.revision == revision


  test "button stops motion and starts it again, and says which of both it does":
    for (is_paused, message) in [(true, Message.NamePlay), (false, Message.NamePause)]:
      bench.click("motion")
      check SEEN.is_paused == is_paused
      var found = 0
      for text, _ in textsShown(): found += ord(text == message.words(Language.English))
      check found == 1


  test "drag of slider turns colours as far as pointer goes, and stops at both ends":
    bench.seek("turn")
    let
      frame = bench.frame("turn")
      y = frame.middle.y
    bench.holdButton(frame.middle.x, y)
    bench.step
    check abs(PICKED.turn - 0.5) < 0.005
    for (x, place) in [(frame.x - 50, 0.0), (frame.x + 2 * frame.width, 1.0)]:
      bench.movePointer(x, y)
      bench.step(frames = 2)
      check PICKED.turn == place
      check STUDIO_WINDOW.attractor.sheet.turn == place
    bench.holdButton(frame.middle.x, y, is_down = false)
    bench.step
    program.restore(Picks())


  test "list gives time of each stage that ran, and none before window drew frames enough":
    program.restore(Picks(faults: {Fault.Copied}))  # New pick begins new figures.
    program.restore(Picks())
    bench.step
    check SEEN.figures.isNone
    bench.step(frames = 60)
    check SEEN.figures.isSome
    let figures = SEEN.figures.get
    check figures.mean[Stage.Light] > 0 and figures.longest[Stage.Report] > 0
    check figures.mean[Stage.Census] == 0
    for stage in StageShown.low..StageShown.high:
      check figures.longest[stage] >= figures.mean[stage]
    check toSeq(StageShown.low..StageShown.high).anyIt(figures.longest[it] > figures.mean[it])
    check sum(figures.mean) <= figures.whole * 1.0001

    # Read each row: name, mean and longest time follow each other.
    bench.step
    var texts: seq[string]
    for text, _ in textsShown(): texts.add text
    for stage in StageShown.low..StageShown.high:
      let at = texts.find(LUT_NAME_BY_STAGE[stage].words(Language.English))
      checkpoint $stage
      if figures.longest[stage] == 0: continue
      check at >= 0
      check texts[at+1..at+2] == [
        Language.English.numberShown(figures.mean[stage]),
        Language.English.numberShown(figures.longest[stage]),
      ]

    # Read bar, whose pieces are shares of whole frame.
    var x = bench.frame("turn").x
    for stage in StageShown.low..StageShown.high:
      let width = bench.frame("turn").width * figures.mean[stage] / figures.whole
      if width > 6:
        check bench.pixel(x + width / 2, BAR).isColoured(LUT_COLOUR_BY_STAGE[stage])
      x += width


proc testPaused(bench: var Bench) =
  ## Hold what pause leaves in panel.
  test "list keeps its figures while window is paused, until new ones come or person picks":
    bench.openAnew
    bench.step(frames = 60)
    check SEEN.figures.isSome
    for is_paused in [true, false]:
      bench.click("motion")
      check SEEN.is_paused == is_paused and SEEN.figures.isSome
    bench.click("picture", ord(Work.Lace))
    check SEEN.figures.isNone


proc testKeysPanel(bench: var Bench) =
  ## Hold way through panel without pointer.
  test "Tab reaches each control in order of page, and keys act on one in focus":
    bench.openAnew
    bench.press(Scancode.Tab)  # Language, which is one stop.
    bench.press(Scancode.Tab)  # Pictures.
    bench.step
    for work in [Work.Julia, Work.Lace, Work.Attractor]:
      bench.press(Scancode.ArrowRight)
      bench.step(frames = 2)
      check PICKED.work == work
    bench.press(Scancode.Tab)  # Slider.
    bench.press(Scancode.ArrowRight)
    bench.step(frames = 2)
    check abs(PICKED.turn - 0.005) < 1e-9
    let frame = bench.frame("turn")
    check bench.pixel(frame.middle.x, frame.y - RING + 1).isColoured(
      LUT_HUES_BY_WORK[Work.Attractor][Hue.Accent])
    bench.press(Scancode.Tab)
    bench.press(Scancode.Space)  # Pause.
    bench.step(frames = 2)
    check SEEN.is_paused
    bench.press(Scancode.Space)
    bench.step(frames = 2)
    check not SEEN.is_paused
    bench.press(Scancode.Tab)
    bench.press(Scancode.Tab)  # Clear rests, so first fault comes next; undo stands before it.
    bench.press(Scancode.Space)
    bench.step(frames = 2)
    check PICKED.faults == {Fault.low}


  test "control that keys reach stands in view, in lowest panel too":
    bench.resize(SIZE_LEAST.width, SIZE_LEAST.height)
    let panel = place(SIZE_LEAST).panel
    for stop in 1..30:
      bench.press(Scancode.Tab)
      bench.rest
      let focus = bench.panel.controls.focus
      check focus.isSome
      for box in bench.panel.controls.shown:
        if box.id == focus.get: check box.frame.isInside(panel)


proc testWheel(bench: var Bench) =
  ## Hold which of two takes wheel.
  test "wheel over controls scrolls them, and turns colours over picture":
    bench.openAnew
    bench.turnWheel(5)
    bench.rest
    check bench.panel.top == 0
    check abs(PICKED.turn - 0.25) < 1e-9
    let (x, y) = bench.frame("controls").middle
    bench.turnWheel(-3, x, y)
    bench.rest
    check bench.panel.top > 0
    check abs(PICKED.turn - 0.25) < 1e-9
    let top = bench.panel.top
    bench.turnWheel(1, x, 20)  # List stands there, and hands wheel on to controls.
    bench.rest
    check bench.panel.top < top
    check abs(PICKED.turn - 0.25) < 1e-9


  test "list stays over controls that scroll, and scrolls with them where panel is low":
    for (height, is_list_still) in [(720, true), (480, false)]:
      bench.openAnew
      bench.resize(1000, height)
      bench.rest
      let
        heading = Message.HeadSpent.words(Language.English)
        before = place(heading)
        part = bench.frame("controls")
        x = part.x + part.width - 6  # Handle stands there.
      check bench.isHandle(x, part.y + 4)
      check not bench.isHandle(x, part.y + part.height - 4)
      bench.turnWheel(-50, part.middle.x, part.middle.y)
      bench.rest
      check (place(heading) == before) == is_list_still
      check not bench.isHandle(x, part.y + 4)
      check bench.isHandle(x, part.y + part.height - 4)


proc testLooks() =
  ## Hold colours of panel, each against line of style sheet that names it.
  test "panel has colours of page, by picture and by stage":
    const
      shell = staticRead("../../pages/works.html")
      properties: array[Hue, string] = [
        "ground", "raised", "line", "ink", "soft", "accent", "on-accent",
      ]

    func line(property: string, colour: Colour): string =
      ## Write line of style sheet that gives property this colour.
      let (red, green, blue) = (
        int(255 * colour.red + 0.5), int(255 * colour.green + 0.5), int(255 * colour.blue + 0.5),
      )
      &"--{property}: #{red:02x}{green:02x}{blue:02x};"

    for work in WorkDrawn.low..WorkDrawn.high:
      let
        opening = (if work == WorkDrawn.low: "\n:root {" else: &"\n:root[data-work=\"{work}\"]")
        rule = shell.split(opening)[1].split('}')[0]
      for hue in Hue:
        checkpoint &"{work}, {hue}"
        check properties[hue].line(LUT_HUES_BY_WORK[work][hue]) in rule
    for stage in StageShown.low..StageShown.high:
      check ($stage).line(LUT_COLOUR_BY_STAGE[stage]) in shell


proc testWords(bench: var Bench) =
  ## Hold words of panel.
  test "text that is kept from frame to frame is drawn as one that is set anew":
    bench.openAnew
    program.switchMotion(is_paused = true)  # So no figure comes between two frames.
    for (width, height) in SIZES:
      bench.resize(width, height)
      for faults in [  # Rows come and go, and lines of one then take place of those of other.
        {Fault.ReadBack}, {}, {Fault.Hoarded, Fault.Clocked}, {Fault.Hoarded}, {Fault.ReadBack},
      ]:
        program.restore(Picks(faults: faults))
        var drawn: array[2, seq[string]]
        for is_anew in [false, true]:
          if is_anew:
            for i in TEXTS.low..TEXTS.high: TEXTS[i] = TextLaid()  # So frame sets each one anew.
          SEEN.is_asked = true
          bench.step
          for i in 0..<COUNT_TEXTS:
            if TEXTS[i].words.len == 0: continue  # Nobody draws that one.
            drawn[ord(is_anew)].add TEXTS[i].words & $(TEXTS[i].x, TEXTS[i].y)
            for line in TEXTS[i].first..<TEXTS[i].first+TEXTS[i].count:
              drawn[ord(is_anew)].add $LINES[line].letters
        checkpoint $(width, height, faults)
        check drawn[0] == drawn[1]
    program.switchMotion(is_paused = false)
    program.restore(Picks())


  test "each text stands in panel and over no other one, in each language and with longer words":
    for (width, height) in SIZES:
      bench.resize(width, height)
      let panel = bench.window.sizeLaid.place.panel
      for language in Language:
        SEEN.language = language
        for count in 0..2:  # Second time, button and head of column take more than one line too.
          LENGTHENINGS = count
          for faults in [Faults({}), {Fault.low..Fault.high}]:
            if count == 2 and faults != {}: continue  # Window keeps no room for so many lines.
            program.restore(Picks(faults: faults))
            bench.panel.top = 0
            bench.step(frames = FRAMES_TIMED + 2, seconds = SECONDS_TITLE)
            check SEEN.figures.isSome  # So rows of list hold their figures too.
            checkpoint $(width, height, language, count, faults.len)
            var texts: seq[tuple[words: string, frame: FrameLaid]]
            for words, frame in textsShown(): texts.add (words, frame)
            check texts.len > 30
            for i, text in texts:
              if text.frame.x < panel.x + 8 or
                  text.frame.x + text.frame.width > panel.x + panel.width - 8:
                checkpoint "text leaves panel: " & text.words
                fail()
              for other in texts[i+1..^1]:
                if text.frame.isApart(other.frame): continue
                checkpoint "text stands over other one: " & text.words & ", " & other.words
                fail()
    LENGTHENINGS = 0


  test "ring around control touches no other control and no other text":
    for (width, height) in SIZES:
      bench.resize(width, height)
      program.restore(Picks(faults: {Fault.low..Fault.high}))
      bench.panel.top = 0
      bench.step(frames = 2)
      for box in bench.panel.controls.shown:
        if box.id.name notin [hash("picture"), hash("turn"), hash("motion"), hash("undo")]: continue
        let ring: FrameLaid = (
          box.frame.x - RING, box.frame.y - RING, box.frame.width + 2 * RING,
          box.frame.height + 2 * RING
        )
        for words, frame in textsShown():
          checkpoint words
          check frame.isApart(ring) or frame.isInside(box.frame)


  test "press on language changes each word of panel":  # Choice among languages.
    bench.openAnew
    program.restore(Picks(faults: {Fault.low..Fault.high}))
    bench.step(frames = 60)
    bench.click("motion")  # So no figure changes meanwhile.
    let names = [Language.English.nameShown, Language.Lojban.nameShown]
    var texts: array[Language, seq[string]]
    for language in Language:
      bench.click("language", ord(language))  # Choice among languages.
      check SEEN.language == language
      for words, _ in textsShown(): texts[language].add words
    check texts[Language.English].len == texts[Language.Lojban].len
    for i, words in texts[Language.English]:
      let is_same = words == texts[Language.Lojban][i]
      checkpoint words
      check is_same == (words in names or not words.replace("ms", "").isWords)
    bench.click("language", ord(Language.English))  # Choice among languages.
    bench.click("motion")


  test "title takes other language at once, as panel does":  # Choice among languages.
    bench.openAnew
    bench.step(frames = 60)
    for language in [Language.Lojban, Language.English]:
      bench.seek("language", ord(language))  # Choice among languages.
      SEEN.seconds_title = 0  # As title that came just now.
      bench.click("language", ord(language))  # Choice among languages.
      check bench.title.startsWith(language.windowShown(Work.Attractor, 0, none(float)))


  test "font faces of window hold each character that it shows, in each language":
    for message in Message:
      for language in Language:
        for letter in message.words(language).runes:
          for look in Look:
            checkpoint $message & ": " & $letter
            check FACES[LUT_FACE_BY_LOOK[look]].glyph(letter).isSome


proc testRest(bench: var Bench) =
  ## Hold that panel asks for no frame without need.
  test "pointer over paused window asks for frame where control shows it, and for no other":
    bench.openAnew
    bench.click("motion")
    for x in [1.0, 2.0]:  # Event ends wait of window that rests, so no step takes second.
      bench.movePointer(x)
      bench.step
    let (x, y) = bench.frame("picture", ord(Work.Lace)).middle
    for (across, is_drawn) in [(0.0, true), (3.0, false)]:
      bench.wipe
      bench.movePointer(x + across, y)
      bench.step
      check bench.isWiped != is_drawn
    bench.click("motion")
    check not SEEN.is_paused


proc testPanel*(bench: var Bench) =
  ## Hold panel, and leave window as tests before had it.
  let size = bench.window.sizeLaid
  testPlace()
  bench.openAnew
  testButtons(bench)
  testPaused(bench)
  testKeysPanel(bench)
  testWheel(bench)
  testLooks()
  testWords(bench)
  testRest(bench)
  bench.openAnew
  bench.resize(size.width, size.height)
