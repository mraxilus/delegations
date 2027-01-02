## Show picked picture in window of system, by acts of page: `works_window [<file of settings>]`.
##   Core is that of page: studio draws each frame, and `picks.nim` holds what person chose.
##     One file of settings serves both, so key that person gives there acts here too
##         (`settings_window.nim`).
##   Each act changes state alone, and next frame shows it, so many acts cost one drawing.
##     Window that is paused, or that nobody can see, waits for next event and draws nothing.
##   Window shows picture alone, in largest square that fits, on ground of same picture.
##     Title says what page says beside picture: its name, its faults, and what frame costs.
##     Reason: glazier draws no words in window so far (#2025), so list and curve of page wait.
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

import glazier/[textures, windows]
import glazier/opengl as gl
import glazier/sdl3 except Event
import pkg/tallier

import ../src/works
import ./[
  picks,
  settings,
  settings_window,
  shown,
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
  SIDE_OPENING = 720  ## Count pixels of layout to side as window opens, as picture of page has.
  SIDE_LEAST = 240  ## Count them to side of smallest window, as page does for its picture.
  SECONDS_TITLE = 0.5  ## Give time from one title to next, so that person can read it.
  MS_IDLE = 1000
    ## Bound wait for next event of window that has nothing to draw.
    ##   Event ends wait at once, so this bounds only how long new scale of screen goes unseen.
  MS_FRAME = 16
    ## Give time from one frame to next where driver waits for no screen, as screen of 60 Hz has.
  FRAMES_TIMED = 5
    ## Count frames before first figure, whose median then stands over two slow ones.

type View = object  ## Define what window knows beside what person picked.
  language: Language
  is_open, is_paused: bool
  is_unseen: bool  ## Tell whether nobody can see window (`isUnseen`).
  is_asked: bool  ## Tell whether window has to draw again, though it is paused.
  turns: seq[float]  ## Hold each turn of colours that no frame has answered yet.
  seconds_title: float  ## Hold time since system got title that has figure.
  title: string  ## Hold title that system shows, so that same one is never sent again.

let  #  Take flags of window that `sdl3.nim` of glazier leaves out; header gives their numbers.
  WINDOW_MINIMIZED {.header: "<SDL3/SDL.h>", importc: "SDL_WINDOW_MINIMIZED".}: uint64
  WINDOW_OCCLUDED {.header: "<SDL3/SDL.h>", importc: "SDL_WINDOW_OCCLUDED".}: uint64

var  #  Hold works and what person chose; studio is too large for stack.
  STUDIO_WINDOW: Studio
  PICKED: Picked  ## Hold what person picked.
  SEEN = View(language: LANGUAGE_FIRST, is_open: true, is_asked: true)
    ## Hold what window shows; its first frame is asked for.
  TALLY_WINDOW: Tally[Stage]  ## Hold how long each frame took, since person picked last.

template sheet: untyped = STUDIO_WINDOW.sheet(PICKED.work)
  ## Alias sheet of picked work, never as copy.

func isDue(view: View): bool = view.is_asked or not (view.is_paused or view.is_unseen)
  ## Tell whether window has frame to draw.
  ##   Paused or unseen one has it only where person or system asked for something.



#[ Title ]#

proc nameWindow(window: HandleWindow, title: cstring): bool
  {.discardable, header: "<SDL3/SDL.h>", importc: "SDL_SetWindowTitle", sideEffect.}
  ## Give window its title; `sdl3.nim` of glazier leaves this call out.


proc showTitle(window: Window, milliseconds = none(float)) =
  ## Say in title what window shows; same title again costs no call.
  var title = SEEN.language.windowShown(PICKED.work, PICKED.faults.len, milliseconds)
  title = problemSettings(SEEN.language).get(title)
  if title == SEEN.title: return
  SEEN.title = title
  window.handle.nameWindow(cstring(title))


proc measureAgain() =
  ## Forget time of each frame so far, and take that of next ones where window plays.
  ##   Times alone are taken, since counts slow what they count (`costs.nim`).
  TALLY_WINDOW.stop
  SEEN.seconds_title = 0
  if not SEEN.is_paused: TALLY_WINDOW.start(is_counting = false)


proc showTimes(window: Window, seconds: float) =
  ## Say in title what frame costs, `SECONDS_TITLE` apart; title has no figure before first one.
  SEEN.seconds_title += seconds
  if SEEN.seconds_title < SECONDS_TITLE or TALLY_WINDOW.len(Unit.Run) < FRAMES_TIMED: return
  SEEN.seconds_title = 0
  window.showTitle(TALLY_WINDOW.median(Unit.Run, Measure.Time))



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
  if PICKED.revision != revision: measureAgain()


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
    if $language == kept.values[Setting.Speech]: SEEN.language = language


proc take(window: Window, event: Event) =
  ## Do what person asks by one event.
  let kind = event.kind.toEventKind
  if kind != EventKind.MouseMotion: SEEN.is_asked = true  # Nothing here follows pointer.
  case kind
  of EventKind.Quit: SEEN.is_open = false
  of EventKind.MouseWheel: turnWheel(float(event.wheel.y))
  of EventKind.KeyDown:
    if takeKeySettings(window, event.key, SEEN.language): return
    discard takeKeyUndo(event.key)
  of EventKind.KeyUp, EventKind.WindowFocusLost: endKeySettings()
  else: discard



#[ Frame ]#

func square(size: windows.Extent): FrameLaid =
  ## Give largest square of window, in its middle, in pixels of layout.
  let side = float(min(size.width, size.height))
  ((float(size.width) - side) / 2, (float(size.height) - side) / 2, side, side)


proc drawFrame(window: Window, texture: var Texture, seconds: float) =
  ## Draw next frame of picked picture, on ground of that picture; `present` then shows it.
  ##   Time in title covers work on frame alone, and no wait for screen.
  TALLY_WINDOW.run:
    STUDIO_WINDOW.draw(PICKED.work, seconds, SEEN.turns, PICKED.faults, is_census_open = false)
  SEEN.turns.setLen(0)
  SEEN.is_asked = false
  let ground = sheet.palette[0]
  gl.clearColor(
    float32(ground and 0xff) / 255,
    float32(ground shr 8 and 0xff) / 255,
    float32(ground shr 16 and 0xff) / 255,
    1,
  )
  gl.clear(gl.COLOR_BUFFER_BIT)
  texture.fill(SIDE, SIDE, sheet.pixels)
  window.draw(texture, window.sizeLaid.square)


proc isUnseen(window: Window): bool =
  ## Tell whether window is hidden, minimised or covered whole, as far as system says so.
  let hidden = WINDOW_HIDDEN or WINDOW_MINIMIZED or WINDOW_OCCLUDED
  (window.handle.getWindowFlags and hidden) != 0


proc hear(window: var Window) =
  ## Take each event that waits; window with nothing to draw waits for one.
  var event: Event
  SEEN.is_unseen = window.isUnseen
  if window.followScale: SEEN.is_asked = true
  if not SEEN.isDue and window.awaitEvent(event, MS_IDLE): window.take(event)
  while window.takeEvent(event): window.take(event)
  if answerSettings(): SEEN.is_asked = true


proc step(window: var Window, texture: var Texture, seconds: float) =
  ## Take acts of person, then draw frame that moves picture by seconds, where anything is new.
  window.hear
  if not (SEEN.is_open and SEEN.isDue): return
  window.drawFrame(texture, if SEEN.is_paused: 0.0 else: min(seconds, SECONDS_FRAME_MOST))
  window.present
  if SEEN.is_paused or TALLY_WINDOW.len(Unit.Run) < FRAMES_TIMED: window.showTitle
  else: window.showTimes(seconds)



#[ Entry ]#

proc run(window: var Window) =
  ## Draw frame after frame until person closes window.
  ##   Screen sets pace, as `present` waits for it. Driver in software may have no screen to wait
  ##       for, so program then waits by clock.
  let is_waited = window.waitScreen(true)
  var
    texture = initTexture()
    time = getMonoTime()
  measureAgain()
  while SEEN.is_open:
    let time_prev = time
    time = getMonoTime()
    window.step(texture, float(inNanoseconds(time - time_prev)) / 1e9)
    if not is_waited: sleep(max(0, MS_FRAME - int(inMilliseconds(getMonoTime() - time))))


proc tryPictures(window: var Window): int =
  ## Show each picture once with nobody at window, and tell what card drew; 1 where any one parts.
  ##   Window is as large as picture in pixels of layout, so screen of scale 1 smooths nothing.
  window.resize((SIDE, SIDE))
  var texture = initTexture()
  for work in WorkDrawn.low..WorkDrawn.high:
    restore(Picks(work: work))
    for frame in 1..FRAMES_TRIED:
      window.drawFrame(texture, SECONDS_TRIED)
      if frame == FRAMES_TRIED and not window.isAsDrawn($work, sheet): result = 1
      window.present


proc prepare(path_settings = ""): bool =
  ## Prepare works and picks, as file of settings says; tell whether that file could be read.
  STUDIO_WINDOW.prepare
  hearSignals(proc (signal: Signal) =  # Key of settings file.
    case signal
    of Signal.Undo: goUndo(Way.Undo)
    of Signal.Redo: goUndo(Way.Redo)
    else: discard)
  result = prepareSettings(path_settings, settingsNow, showSettings)
  prepareUndo(proc (): Picks = PICKED.now, restore)


proc open(): Option[Window] =
  ## Open window that is hidden still, under title of what it will show; none where system has none.
  SEEN.title = SEEN.language.windowShown(PICKED.work, PICKED.faults.len, none(float))
  openWindow(SEEN.title, (SIDE_OPENING, SIDE_OPENING), (SIDE_LEAST, SIDE_LEAST))


proc main(): int =
  ## Open window on what person named, and draw until they close it.
  var arguments = commandLineParams()
  let is_trial = TRIAL in arguments
  arguments.keepItIf(it != TRIAL)
  let path_settings = (if arguments.len > 0: arguments.pop else: "")
  if arguments.len > 0:
    stderr.write USAGE
    return 2
  if not prepare(path_settings): return 2
  var opened = open()
  if opened.isNone:
    stderr.writeLine &"Window should open; got `{failure()}`."
    return 1
  var window = move opened.get
  window.show
  if is_trial: return tryPictures(window)
  window.fit((SIDE_OPENING, SIDE_OPENING))
  window.run


when isMainModule:
  quit main()
