## Hold that window takes file that page saves, and that each key does here what it does there.
##   Dialog of system is answered by program that stands in for Zenity, through which SDL3 asks.
##   Not covered: dialog that portal of desktop shows, over D-Bus.

{.experimental: "strictFuncs".}

import std/[importutils, os, strutils, tempfiles, unittest]

import glazier/sdl3 except Event

import ../../app/window as program {.all.}
import ../../app/shown
import ./acts

privateAccess(program.View)  # Suite reads whether window is paused, and its language.


const  #  Fix what stands in for dialog, and waits for it.
  SCRIPT = """
#!/bin/sh
# Stand in for Zenity: answer with file beside this one, where it stands.
if [ "$1" = --version ]; then echo 4.0.1; exit 0; fi
cat "$(dirname "$0")/answer.txt"
"""
  ROUNDS_MOST = 1000  ## Bound waits for answer, each of `MS_ROUND`; answer ends them at once.
  MS_ROUND = 20
  TEXT = """
(.nif27)
(teacher 1
  (picture lace)
  (turn 0.25)
  (motion off)
  (filled on)
  (key "F" (copied flip))
  (key "Ctrl+Up" (turn +0.125))
  (key "Shift+K" (clear))
)
"""  ## Hold file with picture, turn, fault and keys that new person has not.


proc isShown(picks: Picks; work: WorkDrawn; faults: Faults; turn: float): bool =
  ## Tell whether picks are these ones.
  picks.work == work and picks.faults == faults and abs(picks.turns[work] - turn) < 1e-9


proc testKeys(bench: var Bench) =
  ## Hold each key of new person.
  test "each key of new person does what it does on page":
    program.restore(Picks(faults: {Fault.Copied, Fault.Grown}))
    for (key, work) in [
      (Scancode.Digit2, Work.Julia), (Scancode.Digit3, Work.Lace), (Scancode.Digit1, Work.Attractor)
    ]:
      bench.press(key)
      bench.step
      check PICKED.now.isShown(work, {Fault.Copied, Fault.Grown}, 0)
    bench.press(Scancode.KeyC)
    for count in 1..3: bench.press(Scancode.Period)
    bench.press(Scancode.Comma)
    bench.step
    check PICKED.now.isShown(Work.Attractor, {}, 0.1)
    for is_paused in [true, false]:
      bench.press(Scancode.KeyP)
      bench.step
      check SEEN.is_paused == is_paused
    for language in [Language.Lojban, Language.English]:  # Choice among languages.
      bench.press(Scancode.KeyJ)
      bench.step
      check SEEN.language == language  # Choice among languages.


  test "key of panel, which window has not, changes nothing":
    let (picks, seen) = (PICKED.now, SEEN)
    for key in [Scancode.KeyL, Scancode.KeyB, Scancode.KeyX]: bench.press(key)
    bench.step
    check PICKED.now == picks
    check (SEEN.is_paused, SEEN.language) == (seen.is_paused, seen.language)


  test "two keys that step one after other are two steps of undo":
    bench.press(Scancode.Digit3)
    bench.step
    let before = PICKED.turn
    for key in [Scancode.Period, Scancode.Period]: bench.press(key)
    bench.press(Scancode.KeyU)
    bench.step
    check abs(PICKED.turn - before - 0.05) < 1e-9
    bench.press(Scancode.KeyU)
    bench.step
    check abs(PICKED.turn - before) < 1e-9


  test "key that stays down steps on, flips once, and is one step of undo":
    bench.press(Scancode.Digit3)
    bench.step
    let before = PICKED.now
    for is_repeated in [false, true, true, true]: bench.hold(Scancode.Period, 0, is_repeated)
    bench.letGo(Scancode.Period)
    bench.step
    check PICKED.now.isShown(Work.Lace, {}, before.turns[Work.Lace] + 0.2)
    bench.press(Scancode.KeyU)
    bench.step
    check PICKED.now == before
    bench.press(Scancode.KeyR)
    bench.step
    check PICKED.now.isShown(Work.Lace, {}, before.turns[Work.Lace] + 0.2)
    bench.hold(Scancode.Period)
    bench.loseFocus  # Other window hears that key is let go, so next one begins step of its own.
    for key in [Scancode.Period, Scancode.KeyU]: bench.press(key)
    bench.step
    check PICKED.now.isShown(Work.Lace, {}, before.turns[Work.Lace] + 0.25)
    for is_repeated in [false, true]: bench.hold(Scancode.KeyP, 0, is_repeated)
    bench.letGo(Scancode.KeyP)
    bench.step
    check SEEN.is_paused
    bench.press(Scancode.KeyP)
    bench.step


proc testFile(bench: var Bench, folder: string) =
  ## Hold file that person names as program starts.
  test "window opens on picture, faults, turn and keys of file":
    let path = folder / "teacher.nif.txt"
    writeFile(path, TEXT)
    check program.prepare(path)
    check PICKED.now.isShown(Work.Lace, {Fault.Filled}, 0.25)
    check SEEN.is_paused
    bench.press(Scancode.KeyF)
    bench.press(Scancode.ArrowUp, MODIFIER_CONTROL)
    bench.press(Scancode.Digit1)  # File gives this key nothing.
    bench.step
    check PICKED.now.isShown(Work.Lace, {Fault.Copied, Fault.Filled}, 0.375)
    drawReference(Work.Lace, [], turn = 0.375)
    check bench.apart(Work.Lace) == ALIKE
    bench.press(Scancode.KeyK, MODIFIER_SHIFT)
    bench.step
    check PICKED.faults == {}
    for count in 1..9: bench.press(Scancode.KeyZ, MODIFIER_CONTROL)
    bench.step
    check PICKED.now.isShown(Work.Lace, {Fault.Filled}, 0.25)  # Undo ends where window opened.


  test "file with line that nobody can read, and one that is not there, leave all as it is":
    let (path, picks) = (folder / "broken.nif.txt", PICKED.now)
    writeFile(path, TEXT.replace("lace", "lase").replace("0.25", "0.5"))
    for name in [path, folder / "none.nif.txt"]:
      check not program.prepare(name)
      check PICKED.now == picks


proc testDialog(bench: var Bench, folder: string) =
  ## Hold file that person chooses in dialog.
  let (path, path_before) = (folder / "chosen.nif.txt", getEnv("PATH"))
  writeFile(folder / "zenity", SCRIPT)
  setFilePermissions(folder / "zenity", {fpUserExec, fpUserRead, fpUserWrite})
  writeFile(folder / "answer.txt", path & "\n")
  putEnv("SDL_FILE_DIALOG_DRIVER", "zenity")  # So portal of machine answers nothing here.
  putEnv("PATH", folder & ":" & path_before)
  defer: putEnv("PATH", path_before)

  template choose(text: string, is_over: untyped) =
    ## Press Ctrl+O, choose file that holds text, and draw frames until window took it.
    writeFile(path, text)
    bench.press(Scancode.KeyO, MODIFIER_CONTROL)
    for round in 0..<ROUNDS_MOST:
      bench.step(seconds = 0)
      if is_over: break
      bench.await(MS_ROUND)


  test "Ctrl+O asks for file, and window takes one that person chose as step of undo":
    check program.prepare()
    bench.press(Scancode.Digit3)
    bench.turnWheel(4)
    bench.press(Scancode.Digit1)
    bench.step
    let before = PICKED.now
    check before.turns[Work.Lace] > 0
    choose(TEXT.replace("lace", "julia"), PICKED.now != before)
    check PICKED.now.isShown(Work.Julia, {Fault.Filled}, 0.25)
    check PICKED.now.turns[Work.Lace] == 0  # File speaks for each picture, so no old turn stays.
    bench.turnWheel(1)  # Wheel is step of its own, so undo ends at what file gave.
    bench.press(Scancode.KeyZ, MODIFIER_CONTROL)
    bench.step
    check PICKED.now.isShown(Work.Julia, {Fault.Filled}, 0.25)
    bench.press(Scancode.KeyZ, MODIFIER_CONTROL)
    bench.step
    check PICKED.now == before


  test "title names line that nobody can read in chosen file, until next key":
    let picks = PICKED.now
    choose(TEXT.replace("lace", "lase"), bench.title.startsWith("Line "))
    check bench.title == "Line 3: This takes one of these: Attractor, Julia set, Lace."
    check PICKED.now == picks
    bench.press(Scancode.KeyX)
    bench.step
    check bench.title == "Attractor"


  test "title says that nobody can read chosen file, and that no dialog opens, until next key":
    let picks = PICKED.now
    for (answer, path_programs, message) in [
      (folder, getEnv("PATH"), Message.LineFileUnread),  # Folder is no file that opens.
      (path, folder / "nowhere", Message.LineDialogAbsent),
    ]:
      let words = message.words(Language.English)
      writeFile(folder / "answer.txt", answer & "\n")
      putEnv("PATH", path_programs)
      choose(TEXT, bench.title == words)
      check bench.title == words
      check PICKED.now == picks
      bench.press(Scancode.KeyX)
      bench.step
      check bench.title == "Attractor"


proc testSettings*(bench: var Bench) =
  ## Hold keys, file and dialog, and leave window as new person has it.
  let folder = createTempDir("teacher_", "")
  defer: removeDir(folder)
  testKeys(bench)
  testFile(bench, folder)
  testDialog(bench, folder)
  check program.prepare()
