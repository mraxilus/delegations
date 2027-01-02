## Hold window of works: what it shows, what each act of person does, and how program ends.
##   `tools/window.nim` runs suite on screen of its own, once for each scale of screen.
##     Last tests run program that it built, and not its routines (IX.6).
##   Rest of suite takes routines of program one by one, so that it moves time by hand.
##   Not covered: real card and real screen, whose pace `run` then takes.
##   Not covered: window that person minimises or covers whole, since no window manager runs here.
##   Not covered: screen too small for opening size (`fit`), and window that moves to screen of
##       other scale (`followScale`); suite of glazier holds both.
##   Not covered: finger, which reaches panel by same routine as pointer does (`glazier/acts`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, monotimes, options, os, osproc, strutils, tempfiles, unittest]
from std/times import inMilliseconds

import pkg/tallier

import glazier/sdl3 except Event

import ../../app/window as program {.all.}
import ../../app/trial_window
import ./[
  acts,
  panel_window,
  settings_window,
  undo_window,
]

privateAccess(program.View)  # Suite opens window again, once loop of program ended.


const  #  Fix window under test, and waits for other program.
  MS_WAITED = 60_000  ## Bound wait for program, which answers within second.
  MS_PLAYED = 300  ## Give time that loop of program runs, which holds some 18 frames.
  MS_FRAME = 16  ## Give least time of one frame, as screen of 60 Hz has; screen of runner is such.
  SIZE_PICTURE = (width: SIDE + int(WIDTH_PANEL), height: SIDE)
    ## Give window whose picture has one pixel of layout for each pixel of studio.
  SIZES = [SIZE_PICTURE, (1000, 480), (400, 700)]
    ## Hold sizes of window in pixels of layout: picture itself, one that lies, and one that stands.

let  #  Hold what `tools/window.nim` tells suite; no argument does, since `unittest` takes those.
  SCALE = getEnv("TEACHER_SCALE").parseFloat  ## Hold scale of screen.
  PATH_PROGRAM = getEnv("TEACHER_WINDOW").absolutePath  ## Hold program that it built.


proc open(): Bench =
  ## Open window as program does; stop where system gives none.
  doAssert program.prepare(), "Window should need no file."
  var opened = program.open()
  doAssert opened.isSome, "Window should open; got `" & failure() & "`."
  result.window = move opened.get
  result.window.show
  result.window.waitScreen(false)  # Suite moves time by hand, so no frame of it waits.
  result.texture = initTexture()
  result.panel = initPanel()


proc testPicture(bench: var Bench) =
  ## Hold what window shows.
  test "window shows each picture as studio draws it, beside panel in window of any shape":
    for (width, height) in SIZES:
      bench.resize(width, height)
      check bench.window.sizeLaid == (width, height)
      for work in WorkDrawn.low..WorkDrawn.high:
        STUDIO_WINDOW.restart(work)
        bench.press([Scancode.Digit1, Scancode.Digit2, Scancode.Digit3][ord(work)])
        bench.step(frames = 3)
        drawReference(work, [SECONDS, SECONDS, SECONDS])
        checkpoint $work & " in window of " & $width & " by " & $height
        check bench.apart(work) == ALIKE
    check SCALE == bench.window.scale
    bench.resize(1, 1)
    check bench.window.sizeLaid == program.SIZE_LEAST
    bench.resize(SIZE_PICTURE.width, SIZE_PICTURE.height)  # Tests below see figure at its full size.


  test "frame that came late moves picture by tenth of second at most":
    STUDIO_WINDOW.restart(Work.Julia)
    bench.press(Scancode.Digit2)
    bench.step(seconds = 5)
    drawReference(Work.Julia, [0.1])
    check bench.apart(Work.Julia) == ALIKE


  test "wheel turns colours by one twentieth for each notch, and stops at both ends":
    STUDIO_WINDOW.restart(Work.Lace)
    bench.press(Scancode.Digit3)
    for (notches, place) in [(3.0, 0.15), (-1.0, 0.1), (-9.0, 0.0), (50.0, 1.0), (-15.0, 0.25)]:
      bench.turnWheel(notches)
      bench.step(seconds = 0)
      check abs(PICKED.turn - place) < 1e-9
    bench.step(seconds = 0)  # No turn is answered twice.
    drawReference(Work.Lace, [], turn = 0.25)
    check bench.apart(Work.Lace) == ALIKE


  test "turns of one frame come out alike, whether frame answers them once or each by itself":
    for faults in [Faults({}), {Fault.Bursting}]:
      STUDIO_WINDOW.restart(Work.Attractor)
      program.restore(Picks(work: Work.Attractor, faults: faults))
      for notches in [1.0, 2.0, -0.5]: bench.turnWheel(notches)
      bench.step(seconds = 0)
      drawReference(Work.Attractor, [], turn = 0.125)
      check bench.apart(Work.Attractor) == ALIKE


  test "program that holds its own picture tells when it parts from studio":
    program.restore(Picks(work: Work.Lace))
    bench.step(seconds = 0)
    check bench.window.isAsDrawn("Lace", STUDIO_WINDOW.lace.sheet)
    check not bench.window.isAsDrawn("Lace", STUDIO_WINDOW.julia.sheet)


  test "trial gives 1 where card draws nothing, and 0 once it draws again":
    for (is_let, code) in [(false, 1), (true, 0)]:
      bench.colour(is_let)
      check program.tryPictures(bench.window) == code


proc testTitle(bench: var Bench) =
  ## Hold what title says.
  test "title names picture and its faults at once, and time of frame after half second":
    for (faults, words) in [
      (Faults({}), "Lace"), ({Fault.Copied}, "Lace, 1 fault"),
      ({Fault.Copied, Fault.Filled}, "Lace, 2 faults"),
    ]:
      program.restore(Picks(work: Work.Lace, faults: faults))
      bench.step
      check bench.title == words
      bench.step(frames = 60)
      check bench.title.startsWith(words & ": ") and bench.title.endsWith("ms in each frame")


  test "paused window gives no time in its title":
    program.switchMotion(is_paused = true)
    bench.loseFocus
    bench.step
    check bench.title == "Lace, 2 faults"
    program.switchMotion(is_paused = false)
    program.restore(Picks())


proc testPace(bench: var Bench) =
  ## Hold when window draws, and that it waits meanwhile; each bound here is one that wait keeps.
  ##   Slow machine waits longer, so none of them fails there.
  test "window that nobody sees or that is paused waits for event, and draws nothing meanwhile":
    for is_paused in [true, false]:
      if is_paused: program.switchMotion(is_paused = true) else: bench.hide
      for frame in 1..3:  # Frame that change asked for is drawn, and each event is taken.
        bench.movePointer
        bench.step
      bench.wipe
      bench.movePointer  # Pointer over picture changes nothing in window.
      bench.step
      let time = getMonoTime()
      bench.step
      check (getMonoTime() - time).inMilliseconds >= program.MS_IDLE div 2
      check bench.isWiped
      bench.loseFocus  # Any other event asks for frame.
      bench.step
      check not bench.isWiped
      if is_paused: program.switchMotion(is_paused = false) else: bench.window.show
      bench.step(frames = 2)
      check SEEN.isDue


  test "window that plays draws one frame in each sixtieth of second, where driver waits for none":
    check not bench.window.waitScreen(true)  # Driver in software has no screen to wait for.
    let time = getMonoTime()
    closeAfter(MS_PLAYED)
    program.run(bench.window)
    check TALLY_WINDOW.len(Unit.Run) in 2..(getMonoTime() - time).inMilliseconds div MS_FRAME + 1
    bench.window.waitScreen(false)
    SEEN.is_open = true


proc wait(command: string): string =
  ## Run command on screen until it ends, and give what it prints.
  let (output, code) = execCmdEx("timeout " & $(MS_WAITED div 1000) & " " & command)
  doAssert code == 0, "`" & command & "` should end well; got `" & output.strip & "`."
  output.strip


proc testProgram() =
  ## Hold built program as person runs it, by keys that pass through system.
  test "program opens, answers key of board, and ends once system asks it to":
    let
      process = startProcess(PATH_PROGRAM)
      window = wait("xdotool search --sync --onlyvisible --name Attractor").splitLines[0]
    discard wait("xdotool windowfocus --sync " & window & " key 3")
    check wait("xdotool search --sync --onlyvisible --name Lace") == window
    process.terminate  # SDL3 hands this on as it does closed window.
    check process.waitForExit(MS_WAITED) == 0  # Process that outlives wait gives other code.
    process.close


  test "program opens on settings of file that person names":
    let (file, path) = createTempFile("teacher_", ".nif.txt")
    file.write "(teacher 1 (picture julia) (copied on) (motion off))\n"  # File of settings.
    file.close
    defer: removeFile(path)
    let process = startProcess(PATH_PROGRAM, args = [path])
    discard wait("xdotool search --sync --onlyvisible --name '^Julia set, 1 fault$'")
    process.terminate
    check process.waitForExit(MS_WAITED) == 0
    process.close


  test "program names key of file that can never act, and opens all the same":
    let (file, path) = createTempFile("teacher_", ".nif.txt")
    file.write "(teacher 1 (key \"Nokey\" (copied flip)))\n"  # File of settings.
    file.close
    defer: removeFile(path)
    let (output, code) = execCmdEx(PATH_PROGRAM.quoteShell & " --try " & path)
    check code == 0
    check output.startsWith("Key Nokey: No key has this name.")


  test "program shows each picture with nobody at it, and ends with 0 where card drew them all":
    let (output, code) = execCmdEx(PATH_PROGRAM.quoteShell & " --try")
    check code == 0
    check output == "Attractor: window shows it as it was drawn.\n" &
      "Julia: window shows it as it was drawn.\nLace: window shows it as it was drawn.\n"


  test "program that finds no screen says so, and ends with 1":
    let (output, code) = execCmdEx("env -u DISPLAY SDL_VIDEO_DRIVER=x11 " & PATH_PROGRAM.quoteShell)
    check code == 1
    check output.startsWith("Window should open; got `")


  test "program refuses settings that nobody can read, and ends with 2":  # File of settings.
    let (output, code) = execCmdEx("timeout 60 " & PATH_PROGRAM.quoteShell & " nowhere.nif")
    check code == 2
    check output.strip.endsWith("Refused: `nowhere.nif` cannot be read.")


  test "program refuses more than one argument":
    let (output, code) = execCmdEx(PATH_PROGRAM.quoteShell & " a b")
    check code == 2
    check output.startsWith("Usage: works_window")


proc main() =
  ## Run suite inside routine, so that its window closes at its end.
  suite "Window":
    var bench = open()
    testPicture(bench)
    testTitle(bench)
    testPace(bench)
    testPanel(bench)
    testSettings(bench)
    testUndo(bench)
    bench = Bench()  # Program below opens window of its own.
    testProgram()


when isMainModule:
  main()
