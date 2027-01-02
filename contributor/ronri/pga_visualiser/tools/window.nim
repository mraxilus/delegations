## Build window, and say how to run it: `nim r tools/window.nim <command>`, from project directory.
##
##   |-------------------------|-------------------------------------------------------------|
##   | Command                 | Effect                                                      |
##   |-------------------------|-------------------------------------------------------------|
##   | desktop                 | build SDL3, fetch Dear ImGui, AccessKit and font faces, and |
##   |                         | compile window into `binaries/`                             |
##   | windows                 | build same window for Windows, and lay out folder and zip   |
##   |                         | that person there gets                                      |
##   | command <host> <scale>  | print command that runs window of `linux` or `windows` on   |
##   |                         | screen of its own at this scale, e.g. `1.5`                 |
##   |-------------------------|-------------------------------------------------------------|
##   Exit: 0 done, 1 command failed, 2 usage error.
##
##   Steps are those of `glazier/builds`, so this program imports package, and build script none.
##     `tools/build.nim` calls it, and holds what page needs and list of scripted runs.
##   Person calls build script, whose `desktop`, `driven`, `windows` and `wine` lead here.
##   Cost: Dear ImGui and AccessKit are fetched here too, since glazier brings neither.
##   Cost: cold tree fetches 16 MB for SDL3 and 72 MB for AccessKit.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strutils]

import glazier/builds

import ./windows


const  #  Name paths, pins, font faces and licences that build of window reads.
  USAGE = "Usage: nim r tools/window.nim <desktop|windows|command <linux|windows> <scale>>\n"
    ## Hold text printed on usage error.
  BUILD = "build"  ## Name directory every product lands in.
  PATH_ENTRY = "src" / "desktop" / "main.nim"
  PATHS_PROGRAM: array[Host, string] = [
    "binaries" / "pga_visualiser", BUILD / "window" / "pga_visualiser.exe",
  ]  ## Name program of each system; folder of person then takes copy of second one.
  DIRECTORY_FONT_FACES = BUILD / "window" / "fonts"
    ## Name folder of font faces, which window finds beside itself (`main.DIRECTORY_FONT_FACES`).
    ##   Zip holds it whole, so its last name is that of folder there.
  FONT_FACES = [
    "NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf", "NotoSerif-SemiBold.ttf",
    "NotoSansMath-Regular.ttf", "NotoSansSymbols2-Regular.ttf",
    "commit-mono-latin-400-normal.woff2",
  ]
    ## List font faces window loads, each same file of store that page embeds.
    ##   Two of Noto Sans set interface and labels, Noto Serif sets headings, and Commit Mono
    ##     notation and figures. Other two hold signs that those lack.
    ##   Last one comes as page ships it, and `fetchFaces` unpacks it for window.
    ##     Its author's own `otf` is of another version, whose figure 1 has other shape.
  DIRECTORY_IMGUI = "dependencies" / "imgui"
    ## Name Dear ImGui checkout that window compiles into itself; see `gui.PATH_IMGUI`.
  URL_IMGUI = "https://github.com/ocornut/imgui.git"
    ## Name origin it is cloned from; PROVENANCE.md records it with licence.
  BRANCH_IMGUI = "docking"  ## Name branch with `COMMIT_IMGUI`; master lacks docking `gui` asks for.
  COMMIT_IMGUI = "fd13a1e8923a0a7077b404fc36fd063b25a0c0b5"
    ## Commit that checkout must stand at, i.e. `v1.92.9b-docking-35-gfd13a1e`, MIT licence.
    ##   It is compiled into binary that reader runs, so which one it is has to be stated.
  BUILD_ACCESSKIT = BUILD / "accesskit"
    ## Name directory that AccessKit's header, archives and licences land in.
  VERSION_ACCESSKIT = "0.24.0"
    ## Release of AccessKit's C library that window links, so screen reader of system reads it.
    ##   Prebuilt archives rather than source: source is Rust, whose toolchain nothing else needs.
    ##     Cost: 72 MB once for each cold tree, for 60 MB of archives that build reads.
  DIGEST_ACCESSKIT = "648da01c966ad94aef91d15b3af3ffb1f988c137368608b441e3ca4e949cc186"
    ## Pin its zip by SHA-256, as GitHub states it beside release.
  URL_ACCESSKIT = "https://github.com/AccessKit/accesskit-c/releases/download/"
  FOLDERS_ACCESSKIT: array[Host, string] = ["linux", "windows"]
    ## Name directory of `BUILD_ACCESSKIT` that archive of each system lands in.
  FILES_ACCESSKIT = [
    ("include/accesskit.h", "include"),
    ("lib/linux/x86_64/static/libaccesskit.a", FOLDERS_ACCESSKIT[Host.Linux]),
    ("lib/windows/x86_64/mingw/static/libaccesskit.a", FOLDERS_ACCESSKIT[Host.Windows]),
    ("LICENSE-APACHE", "licences"),
    ("LICENSE.chromium", "licences"),
  ]
    ## List files that build takes from that zip, by directory of `BUILD_ACCESSKIT` each lands in.
  PATH_LICENCE_FACES = BUILD / "window" / "dear_imgui_font_faces.txt"
    ## Name licence of two font faces inside Dear ImGui, which `licenceFaces` composes.
  LICENCES = [
    ("accesskit", BUILD_ACCESSKIT / "licences" / "LICENSE-APACHE"),
    ("accesskit_chromium", BUILD_ACCESSKIT / "licences" / "LICENSE.chromium"),
    ("dear_imgui", DIRECTORY_IMGUI / "LICENSE.txt"),
    ("dear_imgui_font_faces", PATH_LICENCE_FACES),
    ("pga", "dependencies" / "replications" / "LICENSE.md"),
  ]
    ## List licence of each part that window for Windows holds and glazier does not bring.
    ##   AccessKit's covers Rust that program takes from its archive, which offers same licence.
    ##     One part is under zlib's instead, which asks nothing of binary.



#[ Parts ]#

proc checkImgui() =
  ## Raise unless Dear ImGui checkout stands at commit pinned for it.
  ##   Wrong commit is wrong binary, and C++ of other release fails far from here with no word why.
  let (written, code) = execCmdEx("git -C " & quoteShell(DIRECTORY_IMGUI) & " rev-parse HEAD")
  if code != 0 or written.strip != COMMIT_IMGUI:
    raise newException(OSError, "Dear ImGui must stand in `" & DIRECTORY_IMGUI & "` at commit `" &
      COMMIT_IMGUI & "`; got `" & written.strip & "`.")


proc imgui() =
  ## Clone Dear ImGui at pinned commit, unless checkout already stands, and hold it to that commit.
  ##   Leaves checkout of contributor alone rather than resetting it, and names its commit.
  ##   `--filter=blob:none` rather than `--depth`: pinned commit is not branch head, and
  ##     shallow clone cannot reach it. Partial clone fetches blobs that checkout needs alone.
  if not dirExists(DIRECTORY_IMGUI):
    run(
      "git",
      ["clone", "--filter=blob:none", "--branch", BRANCH_IMGUI, URL_IMGUI, DIRECTORY_IMGUI]
    )
    run("git", ["-C", DIRECTORY_IMGUI, "checkout", "--detach", COMMIT_IMGUI])
  checkImgui()


proc accesskit() =
  ## Lay out what window links of AccessKit, from zip of its release, unless it stands already.
  ##   Zip goes once it is unpacked, since it holds each system that library serves.
  ##   Mark is written last, so unpacking that stopped halfway leaves none, and is redone.
  ##     It names each file taken too, so list that grows is taken anew.
  let
    path_mark = BUILD_ACCESSKIT / "taken.txt"
    mark = DIGEST_ACCESSKIT & "\n" & FILES_ACCESSKIT.mapIt(it[0]).join("\n") & "\n"
  if fileExists(path_mark) and readFile(path_mark) == mark: return
  let
    name = "accesskit-c-" & VERSION_ACCESSKIT
    path_zip = BUILD_ACCESSKIT / "release.zip"
  removeDir BUILD_ACCESSKIT
  fetch(URL_ACCESSKIT & VERSION_ACCESSKIT & "/" & name & ".zip", path_zip, DIGEST_ACCESSKIT)
  run("cmake", @[
    "-E", "chdir", BUILD_ACCESSKIT, "cmake", "-E", "tar", "xf", path_zip.extractFilename, "--",
  ] & FILES_ACCESSKIT.mapIt(name & "/" & it[0]))
  for (path, directory) in FILES_ACCESSKIT:
    createDir BUILD_ACCESSKIT / directory
    moveFile(
      BUILD_ACCESSKIT / name / path, BUILD_ACCESSKIT / directory / path.extractFilename
    )
  removeDir BUILD_ACCESSKIT / name
  removeFile path_zip
  writeFile(path_mark, mark)
  echo "Unpacked AccessKit ", VERSION_ACCESSKIT, " into ", BUILD_ACCESSKIT


proc flagsSpeaking(host: Host): seq[string] =
  ## Fetch AccessKit, and give flags that let window tell screen reader of system what it shows.
  accesskit()
  let folder = getCurrentDir() / BUILD_ACCESSKIT
  @[
    "-d:visualiser.is_speaking", "--passC:" & quoteShell("-I" & folder / "include"),
    "--passL:" & quoteShell("-L" & folder / FOLDERS_ACCESSKIT[host]),
  ]



#[ Commands ]#

proc compile(host: Host; options: openArray[string]) =
  ## Compile window for system, once each part of it stands.
  ##   `cpp` rather than `c`: shim over Dear ImGui is C++, for reason its own header gives.
  ##   Algebra and paths of packages stay in `nim.cfg`, since each target wants same ones.
  prepareSdl3(host)
  imgui()
  fetchFaces(DIRECTORY_FONT_FACES, FONT_FACES)
  createDir PATHS_PROGRAM[host].parentDir
  run("nim", @["cpp", "--hints:off", "-o:" & PATHS_PROGRAM[host]] & @options &
    flagsWindow(host) & PATH_ENTRY)
  echo "Wrote ", PATHS_PROGRAM[host], "."


proc desktop() =
  ## Compile window for this machine.
  ##   No `-d:release`, unlike window for Windows: sampler reads stack that release drops.
  ##   Machine that AccessKit has no archive for gets window that tells screen reader nothing.
  if (hostOS, hostCPU) == ("linux", "amd64"): compile(Host.Linux, flagsSpeaking(Host.Linux))
  else:
    echo "Left out what tells screen reader, since AccessKit has no archive for this machine"
    compile(Host.Linux, [])


proc sourceBuilt(): string =
  ## Name commit that tree stands at, and say where tree holds more than it.
  let (commit, code) = execCmdEx("git rev-parse HEAD")
  if code != 0: raise newException(OSError, "Git must name the commit; got `" & commit & "`.")
  "https://github.com/mraxilus/delegations, commit " & commit.strip[0..8] &
      (if execCmdEx("git status --porcelain")[0].len > 0: ", changed since" else: "")


proc windows() =
  ## Compile window for Windows on this machine, and lay out folder and zip that person gets.
  ##   Release, unlike `desktop`: this one ships, and Windows has no sampler that reads stack.
  ##     Release of Nim keeps each check of ranges and each assertion, and `danger` drops them.
  ##   Program is not signed, which needs certificate that this project does not have.
  compile(Host.Windows, @[
    "--app:gui", "-d:release", "-d:strip",
    "-d:visualiser.directory_font_faces=" & DIRECTORY_FONT_FACES.lastPathPart,
    "--nimcache:" & BUILD / "window" / "nimcache",
  ] & flagsSpeaking(Host.Windows))
  writeFile(PATH_LICENCE_FACES, licenceFaces(
    readFile(DIRECTORY_IMGUI / "imgui_draw.cpp"), readFile(DIRECTORY_IMGUI / "LICENSE.txt")
  ))
  handWindows(Handed(
    name: "pga_visualiser",
    program: PATHS_PROGRAM[Host.Windows],
    folders: @[DIRECTORY_FONT_FACES],
    readme: readme(versionPackage(readFile("pga_visualiser.nimble")), sourceBuilt()),
    licences: @LICENCES,
  ))


proc tellCommand(host: Host, scale: string) =
  ## Print command that runs window on screen of its own at this scale, last of all lines.
  ##   Caller adds flags of run behind it, and settings before it.
  ##   Wine is made ready first, and holds no program of earlier run then.
  if host == Host.Windows: prepareWine(scale)
  echo commandWindow(
    host,
    case host
    of Host.Linux: PATHS_PROGRAM[host]
    of Host.Windows: BUILD / "windows" / "pga_visualiser" / "pga_visualiser.exe",
    scale = scale,
  )


proc main(): int =
  ## Dispatch command named on command line; exit code, 2 on usage error and 1 on failure.
  let words = commandLineParams()
  try:
    if words == @["desktop"]: desktop()
    elif words == @["windows"]: windows()
    elif words.len == 3 and words[0] == "command" and words[1] in ["linux", "windows"]:
      # Capital first, since `parseEnum` tells case of first letter apart.
      tellCommand(parseEnum[Host](words[1].capitalizeAscii), words[2])
    else:
      stderr.write USAGE
      return 2
  except CatchableError as e:
    stderr.write e.msg & "\n"
    return 1
  0


when isMainModule:
  quit main()
