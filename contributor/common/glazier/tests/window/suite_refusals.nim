## Hold that window which system cannot give is told by value, and why.
##   Linux alone lets suite take screen or version away, so Windows has no such run.
##   Nothing here makes system refuse window alone, so suite answers that call in place of SDL3.

{.experimental: "strictFuncs".}
{.passC: "-D_GNU_SOURCE".}  # `RTLD_NEXT` stands behind it.

when compileOption("profiler"):
  import std/nimprof

import std/[cmdline, envvars, options, os, osproc, strutils, unittest]

import ../../src/glazier/[sdl3, windows]

type Words {.nodecl, importc: "const char *".} = distinct pointer
  ## Define text as header of SDL3 spells it, since routine in its place has to agree.

let NEXT {.header: "<dlfcn.h>", importc: "RTLD_NEXT".}: pointer
  ## Name each library after this program, where search for routine begins.

const WORD_ONCE = "once"  ## Name word by which program opens one window and says how that went.

var IS_REFUSED = false  ## Set whether window alone is refused; mutable, since test sets it.

proc setError(words: cstring): bool {.discardable, header: "<SDL3/SDL.h>", importc: "SDL_SetError".}
  ## Say why call of SDL3 failed, as SDL3 itself does.

proc symbolOf(library: pointer, name: cstring): pointer {.header: "<dlfcn.h>", importc: "dlsym".}
  ## Find routine that library after this program holds under name.


proc windowMade(title: Words; width, height: cint; flags: uint64): HandleWindow
  {.cdecl, exportc: "SDL_CreateWindow".} =
  ## Refuse window where test says so, and else let SDL3 make it.
  if IS_REFUSED:
    setError("Window is refused")
    return nil
  let own = NEXT.symbolOf("SDL_CreateWindow")
  cast[typeof(windowMade)](own)(title, width, height, flags)


proc hold() =
  ## Run suite inside routine, so window that opens after all closes at end of its test.
  suite "Internal: Refusals":
    test "no window opens where OpenGL is older than 3.3, and the reason is said":
      # Ask second run of this program, since Mesa keeps version that it told once.
      let (said, code) = execCmdEx(
        "MESA_GL_VERSION_OVERRIDE=3.2 " & getAppFilename().quoteShell & " " & WORD_ONCE
      )
      check code == 0
      check said.startsWith("refused: ") and "GL" in said  # So reason is not one of its end.


    test "no window opens where no screen is there, and the reason is said":
      let screen = getEnv("DISPLAY")
      putEnv("DISPLAY", ":4242")
      check openWindow("Window", (640, 400)).isNone
      check failure().len > 0
      putEnv("DISPLAY", screen)


    test "no window opens where the system refuses it alone, and the reason is said":
      IS_REFUSED = true
      check openWindow("Window", (640, 400)).isNone
      check failure() == "Window is refused"
      IS_REFUSED = false


    test "a refused window leaves nothing of SDL3 behind, and the next one opens":
      check not isStarted(INIT_VIDEO)
      check openWindow("Window", (640, 400)).isSome


proc openOnce() =
  ## Open window and say how that went, for run that asks this program again.
  let opened = openWindow("Window", (640, 400))
  echo if opened.isSome: "opened" else: "refused: " & failure()


if commandLineParams() == @[WORD_ONCE]: openOnce() else: hold()
