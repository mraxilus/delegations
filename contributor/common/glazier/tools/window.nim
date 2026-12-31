## Drive window that glazier opens: `nim r tools/window.nim <verb>`, from directory of project.
##   |-------|--------------------------------------------------------------------------|
##   | Verb  | Does                                                                     |
##   |-------|--------------------------------------------------------------------------|
##   | drive | build SDL3, then run each suite of `tests/window` on screen of its own   |
##   | wine  | do same for Windows, under Wine                                          |
##   |-------|--------------------------------------------------------------------------|
##   Exit: 0 done, 1 build or suite failed, 2 usage error.
##
##   Suite of window runs once for each scale that people set most; dialogs know no scale.
##     1.25 and 1.5 leave fractions of pixel, and 3 is larger than any that laptop starts with.
##   Program stands apart from driver, which imports nothing past standard library (`build.nim`).
##   Cost: no runner runs `wine`, since its compiler and Wine take 1.1 GB of its disk.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, strformat]

import ../src/glazier/builds


const  #  Fix usage, and which suite runs where.
  USAGE = "Usage: nim r tools/window.nim <drive|wine>\n"  ## Hold text printed on usage error.
  FOLDER = "build" / "window"  ## Name folder where suites land.
  SCALES = ["1", "1.25", "1.5", "2", "3"]
  RUNS = [
    ("suite_refusals", {Host.Linux}, @["1"]),
    ("suite_dialogs", {Host.Linux, Host.Windows}, @["1"]),
    ("suite_textures", {Host.Linux, Host.Windows}, @SCALES),
    ("suite_window", {Host.Linux, Host.Windows}, @SCALES),
  ]  ## List suites, each with systems and scales that it runs at.


proc drive(host: Host): int =
  ## Build each suite for system and run it at each of its scales; count runs that failed.
  prepareSdl3(host)
  for (suite, hosts, scales) in RUNS:
    if host notin hosts: continue
    let
      program = FOLDER / suite & (if host == Host.Windows: ".exe" else: "")
      cache = "--nimcache:" & FOLDER / "nimcache" / $host / suite
    run("nim", @["c", "--hints:off", "-d:testing", cache, "-o:" & program] & flagsWindow(host) &
      ("tests" / "window" / suite & ".nim"))
    for scale in scales:
      echo &"== {suite} on {host}, at scale {scale}"
      if host == Host.Windows: prepareWine(scale)
      let command = host.commandWindow(
        program,
        scale = scale,
        settings = ["GLAZIER_SCALE=" & scale]
      )
      if execCmd(command) != 0: inc result
  if result > 0: stderr.write &"Each suite of window must pass; got `{result}` failed runs.\n"


proc main(): int =
  ## Run verb that first argument names.
  case (if paramCount() == 1: paramStr(1) else: "")
  of "drive": (if drive(Host.Linux) == 0: 0 else: 1)
  of "wine": (if drive(Host.Windows) == 0: 0 else: 1)
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
