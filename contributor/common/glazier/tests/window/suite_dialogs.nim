## Hold question for file, through dialog of system itself.
##   Linux: SDL3 asks through Zenity, for which suite puts script in its place.
##     Script keeps what it was asked, and answers as Zenity does once person has chosen.
##   Windows: suite types into dialog that Windows shows, as person does (`hands.nim`).
##   Suite imports umbrella, so whole of it builds and links here once.
##   Not covered: dialog that portal of desktop shows, which SDL3 asks for over D-Bus.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, unittest]

import ../../src/glazier

when defined(windows): import ./hands
else:
  import std/[strutils, tempfiles]

  import ../../src/glazier/sdl3


const  #  Fix window that asks, and how long suite listens for answer.
  TITLE = "Glazier under test"
  ROUNDS_MOST = 1500  ## Bound waits that bring no event while person answers.
  MILLISECONDS_ROUND = 20
    ## Wait so long in each; 1 is cut to 0 on Windows, and rounds then end before dialog is drawn.

when defined(windows):
  const  #  Bound how often suite presses key that dialog can lose.
    ROUNDS_PRESS = 50  ## Wait so many rounds for answer to one press.
    PRESSES_MOST = 30


proc await(window: Window, rounds_most = ROUNDS_MOST): Option[Answer] =
  ## Take answer as program does, once in each frame; none where none comes.
  var
    event: Event
    rounds = 0
  while rounds < rounds_most:
    if not window.awaitEvent(event, MILLISECONDS_ROUND): inc rounds
    result = answer()
    if result.isSome: return


proc open(): Window =
  ## Open window that asks, and stop where system gives none.
  var opened = openWindow(TITLE, (640, 400))
  doAssert opened.isSome, "Window must open; got `" & failure() & "`."
  result = move opened.get
  result.show

when not defined(windows):
  const SCRIPT = """
#!/bin/sh
# Stand in for Zenity: keep what was asked, and answer as files beside this one say.
if [ "$1" = --version ]; then echo 4.0.1; exit 0; fi
folder=$(dirname "$0")
printf '%s\n' "$@" > "$folder/asked.txt"
cat "$folder/answer.txt"
exit "$(cat "$folder/code.txt")"
"""  ## Hold program that stands in for Zenity.

  let FOLDER = createTempDir("glazier_", "")  ## Hold folder where suite looks for Zenity.


  # Stand in for queue of SDL3, so suite sees what program finds as answer wakes it.
  #   Linker takes this one before that of library, which it hands each event on to.
  {.passC: "-D_GNU_SOURCE".}
  let NEXT {.header: "<dlfcn.h>", importc: "RTLD_NEXT".}: pointer
    ## Name each library after this program, where search for routine begins.

  var  #  Hold what wake found; global, since it comes on thread of dialog.
    IS_WATCHING = false  ## Tell whether suite takes answer at its wake.
    ENDING_AT_WAKE = none(Ending)  ## Hold how question had ended by then.

  proc symbolOf(library: pointer, name: cstring): pointer {.header: "<dlfcn.h>", importc: "dlsym".}
    ## Find routine that library after this program holds under name.


  proc push(event: ptr Event): bool {.cdecl, exportc: "SDL_PushEvent".} =
    ## Take answer before event is on its queue, as fast program could, then hand event on.
    if IS_WATCHING and event.kind == EVENT_USER:
      let given = answer()
      if given.isSome: ENDING_AT_WAKE = some(given.get.ending)
    let own = NEXT.symbolOf("SDL_PushEvent")
    cast[proc (event: ptr Event): bool {.cdecl.}](own)(event)


  proc answerNext(words: string, code: int) =
    ## Say what script answers next, and how it ends.
    writeFile(FOLDER / "answer.txt", words)
    writeFile(FOLDER / "code.txt", $code)


  proc hold() =
    ## Run suite inside routine, so its window closes at its end.
    suite "Internal: Dialogs":
      putEnv("SDL_FILE_DIALOG_DRIVER", "zenity")  # So portal of machine answers nothing here.
      let (window, path_before) = (open(), getEnv("PATH"))
      writeFile(FOLDER / "zenity", SCRIPT)
      setFilePermissions(FOLDER / "zenity", {fpUserRead, fpUserWrite, fpUserExec})
      putEnv("PATH", FOLDER & ":" & path_before)


      test "a system with no dialog says so, and the next question is free":
        putEnv("PATH", FOLDER / "empty")
        check window.ask(Asked.Save, "Picture", "png")
        let given = window.await
        check given.isSome and given.get.ending == Ending.Absent
        check answer().isNone  # Answer is given once.
        putEnv("PATH", FOLDER & ":" & path_before)


      test "a path that a person chose comes whole, with blanks and letters past ASCII":
        for path in ["/tmp/a.png", "/tmp/my films/∧ über.png", "/" & repeat("d/", 2040) & "a.png"]:
          answerNext(path & "\n", 0)
          check window.ask(Asked.Save, "Picture", "png", "/tmp/proposed.png")
          let given = window.await
          check given.isSome and given.get.ending == Ending.Chosen
          check given.isSome and given.get.ending == Ending.Chosen and given.get.path == path


      test "a name that holds a line break comes whole, and never as the name of another file":
        # Zenity writes one name to line, so SDL3 takes such name for several.
        for path in ["/tmp/a\nb.png", "/tmp/\n\n.png", "/tmp/a.png\n"]:
          answerNext(path & "\n", 0)
          check window.ask(Asked.Save, "Picture", "png")
          let given = window.await
          check given.isSome and given.get.ending == Ending.Chosen
          if given.isSome and given.get.ending == Ending.Chosen: check given.get.path == path


      test "a dialog that a person dismissed gives no path":
        answerNext("", 1)
        check window.ask(Asked.Open, "Picture", "png")
        let given = window.await
        check given.isSome and given.get.ending == Ending.Dismissed


      test "a dialog that breaks, or a path longer than its room, counts as none":
        answerNext("", 5)
        check window.ask(Asked.Open, "Picture", "png")
        let broken = window.await
        check broken.isSome and broken.get.ending == Ending.Absent
        answerNext("/" & repeat("d", 5000) & "\n", 0)
        check window.ask(Asked.Open, "Picture", "png")
        let long = window.await
        check long.isSome and long.get.ending == Ending.Absent


      test "the dialog shows the words, the endings and the path that it was given":
        for (asked, words) in {Asked.Save: "--save", Asked.Open: "--file-selection"}:
          answerNext("/tmp/a.png\n", 0)
          block:  # Words end with block, and SDL3 reads them on thread of its own.
            var (name, endings) = ("Pict", "png")
            name.add "ures"
            endings.add ";apng"
            check window.ask(asked, name, endings, "/tmp/proposed.png")
          check window.await.isSome
          let lines = readFile(FOLDER / "asked.txt").splitLines
          check words in lines
          check ("--save" in lines) == (asked == Asked.Save)
          check "--multiple" notin lines
          check "/tmp/proposed.png" in lines
          # Ending counts in any case, as `.PNG` of camera.
          check "--file-filter=Pictures | *.[pP][nN][gG] *.[aA][pP][nN][gG]" in lines
          check "--attach" in lines  # So dialog stands over its window.


      test "an answer wakes a program that waits for an event":
        answerNext("/tmp/a.png\n", 0)
        check window.ask(Asked.Open, "Picture", "png")
        # Each wait is far longer than whole suite, so event alone ends it.
        var
          event: Event
          given = none(Answer)
        while given.isNone:
          check window.awaitEvent(event, 60_000)
          given = answer()
        check given.get.ending == Ending.Chosen


      test "an answer stands by the time it wakes the program, which else sleeps on":
        answerNext("", 1)  # Dismissed one holds no text, so thread of dialog makes none.
        IS_WATCHING = true
        check window.ask(Asked.Open, "Picture", "png")
        var event: Event
        while event.kind != EVENT_USER: check window.awaitEvent(event, 60_000)
        IS_WATCHING = false
        check ENDING_AT_WAKE == some(Ending.Dismissed)


      test "a second question waits until the first one is answered":
        answerNext("/tmp/a.png\n", 0)
        check window.ask(Asked.Open, "Picture", "png")
        check not window.ask(Asked.Save, "Picture", "png")
        check window.await.isSome
        check window.ask(Asked.Save, "Picture", "png")
        check window.await.isSome


      removeDir(FOLDER)
else:
  proc await(window: Window, condition: proc (): bool, rounds_most = ROUNDS_MOST): bool =
    ## Wait until condition holds, and tell whether it came to that.
    var
      event: Event
      rounds = 0
    while rounds < rounds_most:
      if not window.awaitEvent(event, MILLISECONDS_ROUND): inc rounds
      if condition(): return true


  proc hold() =
    ## Run suite inside routine, so its window closes at its end.
    suite "Internal: Dialogs":
      let window = open()


      test "a path that a person types into the dialog of Windows comes whole":
        let path = getTempDir() / "glazier films" / "a.png"
        createDir path.parentDir
        check window.ask(Asked.Save, "Picture", "png")
        check window.await(proc (): bool = textOfField().isSome)
        # Write until field holds it, as person does, since dialog that still opens drops letters.
        #   Windows Server 2025 lost last twelve of them once.
        for _ in 1..PRESSES_MOST:
          selectField()
          write(path)
          if window.await(proc (): bool = textOfField() == some(path), ROUNDS_PRESS): break
        check textOfField() == some(path)
        press(Hand.Enter)
        let given = window.await
        check given.isSome and given.get.ending == Ending.Chosen
        if given.isSome and given.get.ending == Ending.Chosen: check given.get.path == path


      test "a dialog that a person dismissed gives no path":
        check window.await(proc (): bool = textOfField().isNone)  # First dialog is gone.
        check window.ask(Asked.Open, "Picture", "png")
        check window.await(proc (): bool = textOfField().isSome)
        # Press key until dialog goes, as person does, since one that still opens drops it.
        #   Nothing on screen says that it takes keys now: Windows Server 2025 lost first one.
        var given = none(Answer)
        for _ in 1..PRESSES_MOST:
          press(Hand.Escape)
          given = window.await(ROUNDS_PRESS)
          if given.isSome: break
        check given.isSome and given.get.ending == Ending.Dismissed


hold()
