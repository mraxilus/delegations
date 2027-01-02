## Drive window that glazier opens, from its directory: `nim r tools/window.nim <subcommand>`.
##   |------------|------------------------------------------------------------------------|
##   | Subcommand | Does                                                                   |
##   |------------|------------------------------------------------------------------------|
##   | drive      | build SDL3, then run each suite of `tests/window` on screen of its own |
##   | windows    | build those suites as one program, which runner starts on Windows      |
##   | wine       | do same as `drive` for Windows, under Wine                             |
##   |------------|------------------------------------------------------------------------|
##   Exit: 0 done, 1 build or suite failed, 2 usage error.
##
##   Suite of window runs once for each scale that people set most; dialogs know no scale.
##     1.25 and 1.5 leave fractions of pixel, and 3 is larger than any that laptop starts with.
##   Program stands apart from build script, which imports standard library alone (`build.nim`).
##   Cost: no runner runs `wine`, since its compiler and Wine take 1.1 GB of its disk.
##     It starts what `windows` built instead, on scale 1 alone (GUIDE.md, How to run programs on
##         Windows).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, strformat]

import ../src/glazier/builds


const  #  Fix usage, and which suite runs where.
  USAGE = "Usage: nim r tools/window.nim <drive|windows|wine>\n"
    ## Hold text printed on usage error.
  FOLDER = "build" / "window"  ## Name folder where suites land.
  HANDED = "build" / "windows"  ## Name folder that runner takes program from, as its job asks.
  SCALES = ["1", "1.25", "1.5", "2", "3"]
  RUNS = [
    ("suite_lines", {Host.Linux}, @["1"]),
    ("suite_refusals", {Host.Linux}, @["1"]),
    ("suite_controls", {Host.Linux, Host.Windows}, @SCALES),
    ("suite_dialogs", {Host.Linux, Host.Windows}, @["1"]),
    ("suite_fields", {Host.Linux, Host.Windows}, @SCALES),
    ("suite_lists", {Host.Linux, Host.Windows}, @SCALES),
    ("suite_numbers", {Host.Linux, Host.Windows}, @SCALES),
    ("suite_panes", {Host.Linux, Host.Windows}, @SCALES),
    ("suite_textures", {Host.Linux, Host.Windows}, @SCALES),
    ("suite_window", {Host.Linux, Host.Windows}, @SCALES),
  ]  ## List suites, each with systems and scales that it runs at.
  FACES = [
    "commit-mono-latin-400-normal.woff2", "commit-mono-latin-700-normal.woff2",
    "CommitMonoV142-400Regular.otf", "NotoSans-Bold.ttf", "NotoSans-Regular.ttf",
    "NotoSans-SemiBold.ttf", "NotoSansMath-Regular.ttf", "NotoSansSymbols2-Regular.ttf",
    "NotoSerif-Italic.ttf", "NotoSerif-Regular.ttf", "NotoSerif-SemiBold.ttf",
  ]  ## List font faces of store, which `suite_fields`, `suite_lines`,
    ##     `suite_numbers` and `suite_panes` read.


proc build(host: Host; suite, program: string) =
  ## Compile suite of window into program for system, once SDL3 stands.
  let cache = "--nimcache:" & FOLDER / "nimcache" / $host / suite
  run("nim", @["c", "--hints:off", "-d:testing", cache, "-o:" & program] & flagsWindow(host) &
    ("tests" / "window" / suite & ".nim"))


proc handOver() =
  ## Lay out folder as person gets it, with suites as its program, and one run of them.
  ##   That run holds each suite, and tells them that screen there has scale 1.
  let (program, fonts) = (FOLDER / "suites_windows.exe", FOLDER / "fonts")
  prepareSdl3(Host.Windows)
  build(Host.Windows, "suites_windows", program)
  fetchFaces(fonts, ["commit-mono-latin-400-normal.woff2", "NotoSans-Regular.ttf"])
  handWindows(Handed(
    name: "glazier",
    program: program,
    folders: @[fonts],
    readme: "This program tests glazier on Windows.\nIt has no use of its own.\n"
  ))
  writeFile(HANDED / "runs.txt", "GLAZIER_SCALE=1\n")


proc drive(host: Host): int =
  ## Build each suite for system and run it at each of its scales; count runs that failed.
  prepareSdl3(host)
  fetchFaces(FOLDER / "fonts", FACES)
  for (suite, hosts, scales) in RUNS:
    if host notin hosts: continue
    let program = FOLDER / suite & (if host == Host.Windows: ".exe" else: "")
    build(host, suite, program)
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
  ## Run subcommand that first argument names.
  case (if paramCount() == 1: paramStr(1) else: "")
  of "drive": (if drive(Host.Linux) == 0: 0 else: 1)
  of "windows":
    handOver()
    0
  of "wine": (if drive(Host.Windows) == 0: 0 else: 1)
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
