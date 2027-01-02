## Show picked picture in window of system, by acts of page: `works_window [<file of settings>]`.
##   Core is that of page: studio draws each frame, and `picks.nim` holds what person chose.
##     One file of settings serves both, so key that person gives there acts here too
##         (`settings_window.nim`).
##   Each act changes state alone, and next frame shows it, so many acts cost one drawing.
##     Window that is paused, or that nobody can see, waits for next event and draws nothing.
##   Picture takes largest square that leaves room for panel, on ground of same picture.
##     Panel holds list of stages and controls of page (`panel_window.nim`).
##     Title says what page says beside picture: its name, its faults, and what frame costs.
##   Fault that stands in browser costs nothing here, since no browser draws window.
##     Window keeps it still, as part of file that serves page too.
##   Glazier is package (Article II.8), in clone that holds tallier too (`nim.cfg`).
##     It opens window, hands on its events and shows pixels; SDL3 stands under it.
##   Option `--try` asks for no person: window shows each picture once, holds what card drew against
##       what studio gave, and closes (`trial_window.nim`).
##   Exit: 0 once person closes window, 1 where none opens or card drew other picture, 2 where file
##       or usage is wrong.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, monotimes, options, os, sequtils, strformat, times]

import glazier/[acts, textures, windows]
import glazier/opengl as gl
import glazier/sdl3 except Event
import pkg/tallier

import ../src/works
import ./[
  counts,
  panel_window,
  picks,
  settings,
  settings_window,
  shown,
  texts_window,
  timeline,
  trial_window,
  undo_window,
]


const  #  Fix window, its pace and its usage.
  USAGE = "Usage: works_window" &
      " [<file of settings>]" &
      " [--try]" &
      "\n"
    ## Hold text printed on usage error.
  SIZE_OPENING = (width: 720 + int(WIDTH_PANEL), height: 720)
    ## Give window its size as it opens, in pixels of layout; picture has side of that on page.
  SIZE_LEAST = (width: 320, height: 480)
    ## Give smallest window, whose picture has 240 pixels to side, as least one of page.
  SECONDS_TITLE = 0.5  ## Give time from one title to next, so that person can read it.
  MS_IDLE = 1000
    ## Bound wait for next event of window that has nothing to draw.
    ##   Event ends wait at once, so this bounds only how long new scale of screen goes unseen.
  FRAMES_TIMED = 5
    ## Count frames before first figure, whose median then stands over two slow ones.

type View = object  ## Define what window knows beside what person picked.
  language: Language
  is_open, is_paused: bool
  is_unseen: bool  ## Tell whether nobody can see window, as far as system says so.
  is_asked: bool  ## Tell whether window has to draw again, though it is paused.
  turns: seq[float]  ## Hold each turn of colours that no frame has answered yet.
  seconds_title: float  ## Hold time since system got title that has figure.
  title: string  ## Hold title that system shows, so that same one is never sent again.
  figures: Option[TimesFrame]  ## Hold times that panel lists, none until frames enough came.

var  #  Hold works and what person chose; studio is too large for stack.
  STUDIO_WINDOW: Studio
  PICKED: Picked  ## Hold what person picked.
  SEEN = View(language: LANGUAGE_FIRST, is_open: true, is_asked: true)
    ## Hold what window shows; its first frame is asked for.
  TALLY_WINDOW: Tally[Stage]  ## Hold how long each frame took, since person picked last.

template timed(name: Stage, steps: untyped) = TALLY_WINDOW.stageCounted(name, steps)
  ## Run stage of work under clock of tally.

template sheet: untyped = STUDIO_WINDOW.sheet(PICKED.work)
  ## Alias sheet of picked work, never as copy.

func isDue(view: View): bool = view.is_asked or not (view.is_paused or view.is_unseen)
  ## Tell whether window has frame to draw.
  ##   Paused or unseen one has it only where person or system asked for something.



#[ Title ]#

proc showTitle(window: Window, milliseconds = none(float)) =
  ## Say in title what window shows; same title again costs no call.
  var title = SEEN.language.windowShown(PICKED.work, PICKED.faults.len, milliseconds)
  title = problemSettings(SEEN.language).get(title)
  if title == SEEN.title: return
  SEEN.title = title
  window.rename title


proc measureAgain() =
  ## Forget time of each frame so far, and take that of next ones where window plays.
  ##   Times alone are taken, since counts slow what they count (`costs.nim`).
  ##   Panel keeps its figures, so person who pauses can read them; pick alone drops them.
  TALLY_WINDOW.stop
  SEEN.seconds_title = 0
  if not SEEN.is_paused: TALLY_WINDOW.start(is_counting = false)


proc takeFigures(): TimesFrame =
  ## Give times that panel lists, over frames since person picked last.
  result.whole = TALLY_WINDOW.mean(Unit.Run, Measure.Time).get(0)
  for stage in StageShown.low..StageShown.high:
    result.mean[stage] = TALLY_WINDOW.mean(Unit.Run, stage, Measure.Time, as_own = true).get(0)
    result.longest[stage] = TALLY_WINDOW.most(Unit.Run, stage, Measure.Time, as_own = true).get(0)


proc showTimes(window: Window, seconds: float) =
  ## Say what frame costs in title and panel, `SECONDS_TITLE` apart; neither has figure before.
  SEEN.seconds_title += seconds
  if SEEN.seconds_title < SECONDS_TITLE or TALLY_WINDOW.len(Unit.Run) < FRAMES_TIMED: return
  SEEN.seconds_title = 0
  window.showTitle(TALLY_WINDOW.median(Unit.Run, Measure.Time))
  SEEN.figures = some(takeFigures())



#[ Acts ]#

proc turnColours(place: float) =
  ## Turn colours to place in next frame, as slider of page does.
  ##   Lean frame answers all turns since last one at once, and `Fault.Bursting` each by itself.
  let by = place - sheet.turn - sum(SEEN.turns)
  if abs(by) > TURN_LEAST: SEEN.turns.add by


proc restore(chosen: Picks) =
  ## Show picks in place of those before, as act of person, undo and redo all do.
  ##   Time in title is dropped where picture or faults are others.
  let revision = PICKED.revision
  SEEN.turns.setLen(0)
  PICKED.put(chosen)
  turnColours(PICKED.turn)
  if PICKED.revision == revision: return
  SEEN.figures = none(TimesFrame)
  measureAgain()


proc pick(chosen: Picks) =
  ## Take picks that person made.
  recordUndo(chosen)
  restore(chosen)


proc turnWheel(notches: float) =
  ## Turn colours by notches of wheel, from end of slider to other end at most.
  PICKED.turnTo(clamp(PICKED.turn + TURN_STEP * notches, 0, 1))
  turnColours(PICKED.turn)


proc switchMotion(is_paused: bool) =
  ## Stop or start motion, and measure from its start.
  SEEN.is_paused = is_paused
  measureAgain()


proc speak(language: Language) =  # Choice among languages.
  ## Show words of this language from next frame on, those of title too.
  if language != SEEN.language: SEEN.seconds_title = SECONDS_TITLE
  SEEN.language = language


proc settingsNow(): Kept =
  ## Read each setting as window shows it; panel of page stands nowhere here.
  result = KEPT_FIRST
  result.put(PICKED.now)
  result.values[Setting.Motion] = toSwitch(not SEEN.is_paused)
  result.values[Setting.Speech] = $SEEN.language  # Choice among languages.


proc showSettings(kept: Kept, is_act: bool, extent: settings.Extent) =
  ## Show each setting that key or file gave, and change nothing that stands so already.
  ##   Picks of whole act are step of undo; those of act that goes on are none yet.
  let picks = kept.toPicks(PICKED.now, extent)
  if is_act: pick(picks) else: restore(picks)
  if kept.isOn(Setting.Motion) == SEEN.is_paused: switchMotion(not SEEN.is_paused)
  for language in Language:  # Choice among languages.
    if $language == kept.values[Setting.Speech]: language.speak


proc answer(asked: Asked) =
  ## Do what person asked for in panel, once its frame is drawn.
  if asked.place.isSome:
    PICKED.turnTo(asked.place.get)
    turnColours(PICKED.turn)
  if asked.is_turned: endActUndo()
  if asked.picks.isSome: pick(asked.picks.get)
  if asked.is_switched: switchMotion(not SEEN.is_paused)
  if asked.language.isSome: asked.language.get.speak  # Choice among languages.
  if asked.way.isSome: goUndo(asked.way.get)


proc take(window: Window, panel: var Panel, event: Event) =
  ## Do what person asks by one event.
  ##   Key that person set goes before control in focus, as on page.
  ##   Wheel over panel scrolls its controls, and turns colours elsewhere.
  let kind = event.kind.toEventKind
  if kind != EventKind.MouseMotion: SEEN.is_asked = true  # Panel says itself what pointer changes.
  case kind
  of EventKind.KeyDown:
    turnKeyUndo(is_down = true)
    if takeKeySettings(window, event.key, SEEN.language): return
    if takeKeyUndo(event.key): return
  of EventKind.KeyUp, EventKind.WindowFocusLost:
    endKeySettings()
    turnKeyUndo(is_down = false)
  else: discard
  if panel.take(window, event): return
  case kind
  of EventKind.Quit: SEEN.is_open = false
  of EventKind.MouseWheel: turnWheel(float(event.wheel.y))
  else: discard



#[ Frame ]#

proc drawPicture(window: Window, texture: var Texture, frame: FrameLaid) =
  ## Put picked picture into its square, on its own ground.
  let ground = sheet.palette[0]
  gl.clearColor(
    float32(ground and 0xff) / 255,
    float32(ground shr 8 and 0xff) / 255,
    float32(ground shr 16 and 0xff) / 255,
    1,
  )
  gl.clear(gl.COLOR_BUFFER_BIT)
  texture.fill(SIDE, SIDE, sheet.pixels)
  window.draw(texture, frame)


proc drawFrame(window: Window; texture: var Texture; panel: var Panel; seconds: float): Asked =
  ## Draw next frame of picked picture with panel beside it; `present` then shows it.
  ##   Give what person asked for in panel, which window does once tally has whole frame.
  ##   Times cover work on frame alone, and no wait for screen. Panel has row of its own there.
  let placed = window.sizeLaid.place
  TALLY_WINDOW.run:
    STUDIO_WINDOW.drawStaged(PICKED.work, seconds, SEEN.turns, PICKED.faults, false, timed)
    SEEN.turns.setLen(0)
    TALLY_WINDOW.stage(Stage.Canvas): window.drawPicture(texture, placed.picture)
    TALLY_WINDOW.stage(Stage.Report):
      result = panel.draw(window, placed.panel, Shown(
        picks: PICKED.now, language: SEEN.language, is_paused: SEEN.is_paused,
        figures: SEEN.figures
      ))
  SEEN.is_asked = panel.isMoving


proc hear(window: var Window, panel: var Panel) =
  ## Take each event that waits; window with nothing to draw waits for one.
  ##   Round ends at press in panel, which next frame answers before any later act.
  var event: Event
  SEEN.is_unseen = not window.isSeen
  if window.followScale: SEEN.is_asked = true
  var is_waiting = not SEEN.isDue
  while (
    if is_waiting: panel.controls.awaitEvent(window, event, MS_IDLE)
    else: panel.controls.takeEvent(window, event)
  ):
    is_waiting = false
    window.take(panel, event)
  if panel.isMoving: SEEN.is_asked = true
  if answerSettings(): SEEN.is_asked = true


proc step(window: var Window; texture: var Texture; panel: var Panel; seconds: float) =
  ## Take acts of person, then draw frame that moves picture by seconds, where anything is new.
  window.hear(panel)
  if not (SEEN.is_open and SEEN.isDue): return
  let asked = window.drawFrame(
    texture, panel, if SEEN.is_paused: 0.0 else: min(seconds, SECONDS_FRAME_MOST))
  window.present
  asked.answer
  if SEEN.is_paused or TALLY_WINDOW.len(Unit.Run) < FRAMES_TIMED: window.showTitle
  else: window.showTimes(seconds)



#[ Entry ]#

proc run(window: var Window) =
  ## Draw frame after frame until person closes window.
  ##   Screen sets pace, as `present` waits for it, or counts time where driver waits for none.
  var
    texture = initTexture()
    panel = initPanel()
    time = getMonoTime()
  measureAgain()
  while SEEN.is_open:
    let time_prev = time
    time = getMonoTime()
    window.step(texture, panel, float(inNanoseconds(time - time_prev)) / 1e9)


proc tryPictures(window: var Window): int =
  ## Show each picture once with nobody at window, and tell what card drew; 1 where any one parts.
  ##   Window is as large as picture in pixels of layout, so screen of scale 1 smooths nothing.
  window.resize((SIDE + int(WIDTH_PANEL), SIDE))
  var
    texture = initTexture()
    panel = initPanel()
  for work in WorkDrawn.low..WorkDrawn.high:
    restore(Picks(work: work))
    for frame in 1..FRAMES_TRIED:
      discard window.drawFrame(texture, panel, SECONDS_TRIED)
      if frame == FRAMES_TRIED and not window.isAsDrawn($work, sheet): result = 1
      window.present


proc prepare(path = ""): bool =
  ## Prepare works, texts and picks; tell whether file that person named could be read.
  STUDIO_WINDOW.prepare
  prepareTexts()
  hearSignals(proc (signal: Signal) =  # Key of settings file.
    case signal
    of Signal.Undo: goUndo(Way.Undo)
    of Signal.Redo: goUndo(Way.Redo)
    else: discard)
  result = path.len == 0
  if prepareSettings(path, settingsNow, showSettings): result = true
  prepareUndo(proc (): Picks = PICKED.now, restore)


proc open(): Option[Window] =
  ## Open window that is hidden still, under title of what it will show; none where system has none.
  SEEN.title = SEEN.language.windowShown(PICKED.work, PICKED.faults.len, none(float))
  openWindow(SEEN.title, SIZE_OPENING, SIZE_LEAST)


proc main(): int =
  ## Open window on what person named, and draw until they close it.
  var arguments = commandLineParams()
  let is_trial = TRIAL in arguments
  arguments.keepItIf(it != TRIAL)
  var path = ""
  if arguments.len > 0: path = arguments.pop  # File of settings.
  if arguments.len > 0:
    stderr.write USAGE
    return 2
  if not prepare(path): return 2
  var opened = open()
  if opened.isNone:
    stderr.writeLine &"Window should open; got `{failure()}`."
    return 1
  var window = move opened.get
  window.show
  if is_trial: return tryPictures(window)
  window.fit(SIZE_OPENING)
  window.run


when isMainModule:
  quit main()
