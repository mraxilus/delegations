## Stand ready what program with window is built from, and lay out what person gets of it.
##   SDL3 stands in no package of Ubuntu 24.04, so it is built here from sources of its release.
##     Archive comes from site of its publisher, and its digest binds each byte.
##     Rejected: clone at tag, which can move, and which holds history that nobody reads.
##     Rejected: library files that publisher built for Windows, since program would then need one
##         beside it, and person can move program without that.
##   Everything lands under `build/` of project, so no step needs root, and other project sees none.
##   Program of project runs these steps, as `tools/window.nim` here does.
##     Build script cannot, since it runs before any package stands (CONTRIBUTOR.md, Dependencies).
##     Cost: `system` of build script names packages itself; `PACKAGES` here says which and why.
##   Cost: cold tree fetches 16 MB, and takes about 40 s for Linux and 57 s for Windows, on 4 cores
##       (2026-12-31).
##   Steps run on Linux, for Linux and for Windows.
##
##   Order: `prepareSdl3` -> `flagsWindow` -> build of program -> `prepareWine` -> `commandWindow`.
##     `fetchFaces` stands before that build, and `handWindows` after it.

{.experimental: "strictFuncs".}

import std/[math, os, osproc, sequtils, strformat, strutils]
from std/unicode import toLower

import ./faces


type  #  Define what person gets, and system that it runs on.
  Handed* = object  ## Define what person on Windows gets, as one folder and as zip of it.
    name*: string  ## Name that folder, program in it and zip.
    program*: string  ## Name program that build wrote, which stands outside that folder.
    folders*: seq[string]  ## Name each folder that program reads beside itself.
    readme*: string  ## Hold text for person, as how to start program and where its source is.
    licences*: seq[(string, string)]
      ## List licence of each part that program holds and glazier does not, by name of part.

  Host* {.pure.} = enum  ## Define system that program is built for.
    Linux,
    Windows,  ## Run program under Wine on this machine.

const  #  Pin sources, and name where products land.
  VERSION_SDL3* = "3.4.22"
    ## Name release of SDL3 of 2026-12-01, newest of series 3.4; its licence is zlib's.
    ##   Series 3.2 got none since 2026-01-01, so it gets no fix for fault of security either.
    ##   Its archive states commit `4efb4a0d9`.
  URL_SDL3 = "https://www.libsdl.org/release/SDL3-" & VERSION_SDL3 & ".tar.gz"
  DIGEST_SDL3 = "60311d7eb782ba4db8dcf29c01c25e04071973a464a31dd96016dcdbe3ec9427"
    ## Bind archive by SHA-256, as it came on 2026-12-31.
  BUILD = "build"
  BUILD_WINDOWS = BUILD / "windows"
  PREFIXES_SDL3: array[Host, string] = [BUILD / "sdl3", BUILD_WINDOWS / "sdl3"]
    ## Name where SDL3 is installed for each system; cache of runner holds first one.
  FILE_MADE = "made.txt"  ## Name file that says what prefix was made from.
  STACK_BYTES = 8 * 1024 * 1024
    ## Give program as much stack on Windows as Linux gives, so run on one speaks for other.
    ##   Linker gives 2 MiB where nobody tells it.
  DENSITY_WHOLE = 96  ## Count dots to inch at which Windows calls scale of screen 100%.
  SCREEN_BORROWED = "-screen 0 3000x1900x24 -noreset"
    ## Give run screen that holds each window it asks for, since Wine cuts window to its screen.
    ##   Screen that last window leaves starts itself anew else, and next window can find none.

  LICENCES_SDL3 = [
    ("sdl3", "LICENSE.txt"),
    ("sdl3_hidapi", "src/hidapi/LICENSE-orig.txt"),
    ("sdl3_yuv2rgb", "src/video/yuv2rgb/LICENSE"),
  ]
    ## List licence of SDL3, and of each part of others that it holds under one of its own.
    ##   Path is that in archive. Terms of `yuv2rgb` ask for their text beside program.
    ##   HIDAPI gives choice of three, and this one asks least.

  PARTS_SDL3 = [
    ("SDL_VIDEO_OPENGL", "libgl-dev"),
    ("SDL_VIDEO_OPENGL_GLX", "libgl-dev"),
    ("SDL_VIDEO_DRIVER_X11_XCURSOR", "libxcursor-dev"),
    ("SDL_VIDEO_DRIVER_X11_XINPUT2", "libxi-dev"),
    ("SDL_VIDEO_DRIVER_X11_XINPUT2_SUPPORTS_MULTITOUCH", "libxi-dev"),
    ("SDL_VIDEO_DRIVER_X11_XFIXES", "libxfixes-dev"),
    ("SDL_VIDEO_DRIVER_X11_XRANDR", "libxrandr-dev"),
  ]
    ## List parts that window needs of SDL3 on Linux, each with package whose headers give it.
    ##   `cmake` leaves out OpenGL where its header is missing, and says nothing.
    ##     It stops for each part of X11 so, and names option that turns part off.
    ##   GLX is how X11 opens window of OpenGL. Xcursor draws pointer of theme that person chose.
    ##     XInput2 brings fingers. XFixes tells of text that other program copied, by XInput2 too.
    ##     XRandR tells one screen from next one.

  PACKAGES*: array[Host, seq[(string, string)]] = [
    @[
      ("cmake", "configures and builds SDL3, and unpacks its archive"),
      ("coreutils", "`sha256sum`, which holds that archive to its digest"),
      ("curl", "fetches that archive"),
      ("gcc", "compiles SDL3 and each program"),
      ("libbrotli1", "unpacks font face of page into form that window reads"),
      ("libc6-dev", "headers of C, which compiler only recommends"),
      ("libgl-dev", "headers of OpenGL, and library that window links"),
      ("libgl1-mesa-dri", "OpenGL in software, for machine with no card"),
      ("libx11-dev", "headers of X11, from which SDL3 opens its window"),
      ("libxcursor-dev", "headers by which window takes pointer of theme that person chose"),
      ("libxext-dev", "headers of extensions that this part of SDL3 asks for"),
      ("libxfixes-dev", "headers by which window hears of text that other program copied"),
      ("libxi-dev", "headers by which window takes fingers"),
      ("libxrandr-dev", "headers by which window tells one screen from next one"),
      ("make", "runs build that `cmake` configured"),
      ("xvfb", "screen for run on machine that has none"),
    ],
    @[
      ("g++-mingw-w64-x86-64-posix", "compiles SDL3 and program for Windows"),
      ("libz-mingw-w64-dev", "deflate and checksum of PNG file, for program on Windows"),
      ("wine", "runs that program on this machine"),
    ],
  ]
    ## List packages of Ubuntu that steps need, each with its reason.
    ##   Those for Windows come on top of those for Linux.



#[ Commands ]#

proc run*(command: string, arguments: openArray[string]) =
  ## Run command from folder of project, and raise where it fails.
  let
    process = startProcess(command, args = arguments, options = {poParentStreams, poUsePath})
    code = process.waitForExit
  process.close
  if code != 0: raise newException(OSError, &"`{command}` failed; got exit code `{code}`.")


proc digest*(path: string): string =
  ## Read SHA-256 of file; empty where no file can be read there.
  if not fileExists(path): return ""
  let (written, code) = execCmdEx("sha256sum " & quoteShell(path))
  if code == 0: written.split(' ')[0] else: ""


proc fetch*(url, path, digest_pinned: string) =
  ## Fetch file once, and refuse each byte that its digest does not bind.
  ##   File takes its place once it is whole and right, so what stands there is never other one.
  if path.digest == digest_pinned: return
  let part = &"{path}.{getCurrentProcessId()}"  # So two runs write two files.
  createDir path.parentDir
  defer: removeFile(part)
  run("curl", ["--fail", "--silent", "--show-error", "--location", "--output", part, url])
  let digest_got = part.digest
  if digest_got != digest_pinned:
    raise newException(OSError, &"File `{url}` must have digest `{digest_pinned}`; got " &
      &"`{digest_got}`.")
  moveFile(part, path)



#[ SDL3 ]#

func findingParts*(config: string): string =
  ## Say which part SDL3 leaves out of window, by config that `cmake` wrote; empty where none.
  for (name, package) in PARTS_SDL3:
    var line_found = ""
    for line in config.splitLines:
      if name in line.splitWhitespace:
        line_found = line.strip
        break
    if line_found != "#define " & name & " 1":
      return &"SDL3 must hold `{name}` for window; got `{line_found}`. Install `{package}`."
  ""


func made*(host: Host): string =
  ## Say what prefix is made from, so one that says other words is made anew.
  ##   Suite reads it too, as `test_builds.nim`.
  result = &"SDL3 {VERSION_SDL3}, {DIGEST_SDL3}, {host}\n"
  case host
  of Host.Linux:
    for (name, _) in PARTS_SDL3: result.add name & "\n"
  of Host.Windows:
    for (part, _) in LICENCES_SDL3: result.add part & "\n"

proc flagPathsCut(): string = "-ffile-prefix-map=" & getCurrentDir().quoteShell & "=."
  ## Give flag that begins each path in program at project, so it names no folder of this machine.
  ##   Path alone is quoted: `cmake` hands flag to shell, and strips quotes around whole of it.


proc isStanding*(host: Host): bool =
  ## Tell whether SDL3 stands in its prefix, made from what is pinned here.
  let path = PREFIXES_SDL3[host] / FILE_MADE
  fileExists(path) and readFile(path) == host.made


proc prepareSdl3*(host: Host) =
  ## Build SDL3 for system into its prefix, unless it stands there already.
  ##   Linux loads it as library, and program for Windows holds it whole.
  ##   Run works in folder of its own, and prefix takes its place whole at end.
  ##     So run that is cut leaves none that later one trusts, and one beside it spoils neither.
  ##     Cost: run that is killed leaves its folder in `build/`, of about 100 MB.
  if host.isStanding: return
  let
    archive = BUILD / "archives" / URL_SDL3.extractFilename
    root = getCurrentDir() / BUILD / &"sdl3_{toLowerAscii($host)}_{getCurrentProcessId()}"
    sources = root / "SDL3-" & VERSION_SDL3
    prefix = root / "prefix"
  fetch(URL_SDL3, archive, DIGEST_SDL3)
  removeDir root  # Process of same number can have left it.
  createDir root
  defer: removeDir root
  run("cmake", ["-E", "chdir", root, "cmake", "-E", "tar", "xf", getCurrentDir() / archive])

  # Read what `cmake` found before anything is compiled, since it can lack part and go on.
  var options = @["-S", sources, "-B", root / "made", "-DCMAKE_BUILD_TYPE=Release",
    "-DSDL_TEST_LIBRARY=OFF", "-DSDL_X11_XSCRNSAVER=OFF", "-DSDL_X11_XTEST=OFF"]
  if host == Host.Windows:
    options.add [
      "-DCMAKE_TOOLCHAIN_FILE=" &
      sources / "build-scripts" / "cmake-toolchain-mingw64-x86_64.cmake",
      "-DCMAKE_C_FLAGS=" & flagPathsCut(), "-DSDL_SHARED=OFF", "-DSDL_STATIC=ON",
    ]
  run("cmake", options)
  if host == Host.Linux:
    let finding = findingParts(readFile(
      root / "made" / "include-config-release" / "build_config" / "SDL_build_config.h"
    ))
    if len(finding) > 0: raise newException(OSError, finding)

  # Build and install in folder of run, with what says how it was made.
  run("cmake", ["--build", root / "made", "-j", $countProcessors()])
  run("cmake", ["--install", root / "made", "--prefix", prefix])
  createDir prefix / "licences"
  for (part, path) in LICENCES_SDL3: copyFile(sources / path, prefix / "licences" / part & ".txt")
  writeFile(prefix / FILE_MADE, host.made)

  # Take place of older one, whose words go first, so half of it is trusted by nobody.
  if host.isStanding: return
  removeFile(PREFIXES_SDL3[host] / FILE_MADE)
  removeDir PREFIXES_SDL3[host]
  createDir PREFIXES_SDL3[host].parentDir
  moveDir(prefix, PREFIXES_SDL3[host])


func flagsLibraries*(description: string): seq[string] =
  ## Read which libraries SDL3 for Windows calls, off description that it installs of itself.
  ##   It names dozen, and list moves with its version.
  ##   Flag that names its own prefix is left out, since that one is where it was configured for.
  for line in description.splitLines:
    if not line.startsWith("Libs:"): continue
    for flag in line["Libs:".len .. ^1].splitWhitespace:
      if "${" notin flag: result.add flag


proc flagsWindow*(host: Host): seq[string] =
  ## Give flags by which Nim compiles program with window, once SDL3 stands.
  ##   Program for Windows holds each library, that of its compiler too, so it runs from any folder.
  ##   Nim hands each one to shell, so one that names folder is quoted whole.
  let prefix = getCurrentDir() / PREFIXES_SDL3[host]
  result = @[
    "--passC:" & quoteShell("-I" & prefix / "include"),
    "--passL:" & quoteShell("-L" & prefix / "lib"),
  ]
  case host
  of Host.Linux: result.add "--passL:" & quoteShell("-Wl,-rpath," & prefix / "lib")
  of Host.Windows:
    let description = readFile(prefix / "lib" / "pkgconfig" / "sdl3.pc")
    result.add [
      "--excessiveStackTrace:off",  # Nim then names file alone where assertion fails.
      "-d:mingw", "--passC:" & flagPathsCut(),
      "--passL:-static -Wl,--stack," & $STACK_BYTES & " " & description.flagsLibraries.join(" "),
    ]



#[ Runs ]#

func densityScreen*(scale: string): int =
  ## Give scale of screen, as `1.5`, in dots to inch, as registry of Windows holds it.
  int(round(float(DENSITY_WHOLE) * scale.parseFloat))


proc settingsWine(scale: string): seq[string] =
  ## Give environment of Wine whose screen has this scale.
  ##   Letters past ASCII name files then, as on Windows itself.
  ##   Wine keeps its own notes back, and asks for neither .NET nor browser as it starts.
  @[
    "LC_ALL=C.UTF-8", "WINEDEBUG=-all", "WINEDLLOVERRIDES=mscoree,mshtml=",
    "WINEPREFIX=" & getCurrentDir() / BUILD_WINDOWS / "wine_" & scale,
  ]


proc prepareWine*(scale: string) =
  ## Make system of Wine whose screen has this scale, and wait until no program runs in it.
  ##   Call it before each run. Wine ties programs of one system to screen of first one.
  ##     So window of next one, on screen of its own, stops program as it closes (Wine 9.0).
  let
    prefix = BUILD_WINDOWS / "wine_" & scale
    path_whole = prefix / FILE_MADE
    folder_server = "/run/user/" & execCmdEx("id -u")[0].strip
    settings = settingsWine(scale)
  if not dirExists(folder_server):
    raise newException(OSError, &"Wine of Ubuntu must have folder `{folder_server}` for its " &
      &"server; got none. Make it by `mkdir -p -m 700 {folder_server}`.")
  if not fileExists(path_whole):
    removeDir prefix
    createDir BUILD_WINDOWS
    let command = settings & @["xvfb-run", "-a", "wine"]
    run("env", command & @["wineboot", "--init"])
    run("env", command & @[
      "reg", "add", "HKCU\\Control Panel\\Desktop", "/v", "LogPixels", "/t", "REG_DWORD", "/d",
      $densityScreen(scale), "/f",
    ])
    writeFile(path_whole, scale & "\n")
  run("env", settings & @["wineserver", "--wait"])


proc commandWindow*(
  host: Host,
  program: string,
  arguments: openArray[string] = [],
  scale = "1",
  settings: openArray[string] = [],
): string =
  ## Compose command that runs program on screen of its own, whose scale is this one.
  ##   Screen is never that of person, since run can move pointer and take keyboard.
  ##   `settings` are words of environment, as `NAME=value`.
  let borrowed = @["xvfb-run", "-a", "-s", SCREEN_BORROWED]
  quoteShellCommand(
    case host
    of Host.Linux:
      @["env", "SDL_VIDEO_X11_SCALING_FACTOR=" & scale] & @settings & borrowed & program
    of Host.Windows: @["env"] & settingsWine(scale) & @settings & borrowed & @["wine", program]
  ) & " " & arguments.quoteShellCommand



#[ Font Faces ]#

proc folderRepository(): string =
  ## Find folder of repository above project, by its checker, `koch.nim`.
  for folder in getCurrentDir().parentDirs:
    if fileExists(folder / "koch.nim"): return folder
  raise newException(OSError, &"Project must stand in repository; got `{getCurrentDir()}`.")


proc writeChanged(path, bytes: string) =
  ## Write file, unless it holds these bytes already.
  if not fileExists(path) or readFile(path) != bytes: writeFile(path, bytes)


proc fetchFaces*(folder: string, names: openArray[string]) =
  ## Copy font faces from store of repository into folder, with form of each that window reads.
  ##   `koch fetch-assets` fetches and checks them, since repository names each one with its digest.
  ##   `.woff2` is unpacked beside itself, so page and window draw letter from one file.
  ##     Name ends in `.otf` or `.ttf` then, as its outlines are.
  ##   Licence of font faces lands beside them, as its terms ask, in `LICENSE.txt`.
  ##     Each one of store is under it. Cost: one under other terms would need this changed.
  ##   Run that finds each file right writes none.
  ##   Folder keeps what else it holds, so give it one under `build/` that nothing else fills.
  if names.len == 0: return  # Koch without name prints each row that it has.
  let (written, code) = execCmdEx("nim r --hints:off --warnings:off " &
    quoteShell(folderRepository() / "koch.nim") & " fetch-assets " & names.quoteShellCommand)

  # Take lines that name file, since compiler can add its own, and trust no short list of them.
  var paths: seq[string]
  for line in written.splitLines:
    if fileExists(line): paths.add line
  if code != 0 or paths.len != names.len:
    raise newException(OSError, &"Store must serve `{names.len}` font faces; got `{paths.len}`, " &
      &"exit code `{code}` and `{written.strip}`.")

  # Lay each one down, then form for window of one that is packed.
  createDir folder
  writeChanged(folder / "LICENSE.txt", readFile(currentSourcePath().parentDir / "FONTS.md"))
  for i, name in names:
    let bytes = readFile(paths[i])
    writeChanged(folder / name, bytes)
    if name.splitFile.ext != ".woff2": continue
    let unpacked = bytes.unpackWoff2
    writeChanged(
      folder / name.changeFileExt(if unpacked.startsWith("OTTO"): "otf" else: "ttf"),
      unpacked
    )



#[ Folder for Person ]#

func versionPackage*(package: string): string =
  ## Read version off text of nimble file; empty where it states none.
  for line in package.splitLines:
    let parts = line.split('"')
    if parts.len > 1 and parts[0].replace(" ", "") == "version=": return parts[1]


proc licencesLinked(): seq[(string, string)] =
  ## List licence of each part that glazier brings into program for Windows, by name of part.
  ##   That of Skia stands in this source, and that of Nim beside its compiler.
  ##   Those of compiler and of zlib come with their packages.
  result = @[
    ("gcc", "/usr/share/doc/gcc-mingw-w64-base/copyright"),
    ("mingw_w64", "/usr/share/doc/mingw-w64-common/copyright"),
    ("nim", findExe("nim").expandFilename.parentDir.parentDir / "copying.txt"),
    ("skia", currentSourcePath().parentDir / "NOTICE.md"),
    ("zlib", "/usr/share/doc/libz-mingw-w64-dev/copyright"),
  ]
  for (part, _) in LICENCES_SDL3:
    result.add (part, PREFIXES_SDL3[Host.Windows] / "licences" / part & ".txt")


proc versionProject(): string =
  ## Read version of project off its one nimble file.
  let paths = walkFiles("*.nimble").toSeq
  if paths.len == 1: result = readFile(paths[0]).versionPackage
  if result.len == 0:
    raise newException(OSError, "Project must state its version in one nimble file; got `" &
      paths.join(" ") & "`.")


proc checkNames(names: openArray[string]) =
  ## Raise unless each one names one file of its own in one folder, as Windows takes names.
  ##   Two of one name would leave one file, and licence that is lost so is told by nobody.
  var known: seq[string]
  for name in names:
    if not name.isValidFilename or name != name.extractFilename:
      raise newException(ValueError, &"Name must be one that file can have; got `{name}`.")
    if name.toLower in known:
      raise newException(ValueError, &"Name must stand once in its folder; got `{name}` twice.")
    known.add name.toLower


proc check(handed: Handed, licences: openArray[(string, string)], path_licence: string) =
  ## Raise unless folder for person can be laid out whole, before anything is written.
  let
    program = handed.name & ".exe"
    folder = BUILD_WINDOWS / handed.name
    home = expandFilename(BUILD_WINDOWS)
  checkNames([handed.name])
  checkNames(@[program, "LICENSE.md", "README.txt", "licences"] &
    handed.folders.mapIt(it.lastPathPart))
  checkNames(licences.mapIt(it[0] & ".txt"))
  for (part, path) in @licences & @[(program, handed.program), ("LICENSE.md", path_licence)]:
    if not fileExists(path):
      raise newException(OSError, &"File of `{part}` must stand at `{path}`; got none.")
  for other in handed.folders:
    if not dirExists(other):
      raise newException(OSError, &"Folder `{other}` must stand; got none.")
    if home.isRelativeTo(other.expandFilename):
      raise newException(ValueError, &"Folder must stand apart from `{BUILD_WINDOWS}`, where it " &
        &"is copied to; got `{other}`.")
  if dirExists(folder) and not fileExists(folder / program):
    raise newException(OSError, &"Folder `{folder}` must hold `{program}` of earlier run; got " &
      "folder of something else, so take it away by hand.")


proc copyFiles(source, target: string) =
  ## Copy folder with all that it holds, and with file or folder that link in it names.
  createDir target
  const every = {pcDir, pcFile, pcLinkToDir, pcLinkToFile}
  for path in walkDirRec(source, every, {pcDir, pcLinkToDir}, relative = true):
    if dirExists(source / path): createDir target / path
    else: copyFile(source / path, target / path)


proc layOut(handed: Handed, linked: openArray[(string, string)]) =
  ## Lay out folder for person on Windows, with these licences beside its own, and zip of it.
  ##   Run works in room of its own, and both take their places whole at end.
  ##     So run that fails or is cut leaves older ones, and takes nothing that it was handed.
  ##     Cost: run that is killed leaves its room in `build/windows/`.
  createDir BUILD_WINDOWS
  let
    licences = @linked & handed.licences
    path_licence = folderRepository() / "LICENSE.md"
    zip = &"{handed.name}_windows_{versionProject()}.zip"
    place = BUILD_WINDOWS / handed.name
    room = BUILD_WINDOWS / &"{handed.name}_{getCurrentProcessId()}"
    folder = room / handed.name
  handed.check(licences, path_licence)
  removeDir room  # Process of same number can have left it.
  defer: removeDir room

  # Lay out what program reads, what person reads, and licence of each part.
  createDir folder / "licences"
  copyFile(handed.program, folder / handed.name & ".exe")
  for other in handed.folders: copyFiles(other, folder / other.lastPathPart)
  copyFile(path_licence, folder / "LICENSE.md")
  writeFile(folder / "README.txt", handed.readme.splitLines.join("\r\n"))
  for (part, path) in licences: copyFile(path, folder / "licences" / part & ".txt")

  # Zip by `cmake`, which build needs anyway, and which reads names by language of machine.
  run(
    "env",
    ["LC_ALL=C.UTF-8", "cmake", "-E", "chdir", room,
      "cmake", "-E", "tar", "cf", zip, "--format=zip", "--", handed.name]
  )
  moveFile(room / zip, BUILD_WINDOWS / zip)
  if dirExists(place): moveDir(place, room / "before")
  moveDir(folder, place)
  echo &"Wrote `{BUILD_WINDOWS / zip}`."


proc handWindows*(handed: Handed) =
  ## Lay out `build/windows/<name>/`, which person on Windows gets, and zip of it beside.
  ##   It holds program, its folders, `README.txt`, licence of repository, and that of each part.
  ##     Glazier lists each part that it brings itself.
  ##   `drive-windows` of repository starts same folder on Windows, so run there tests what ships.
  ##   Version of zip is that of nimble file in folder of project.
  ##   Folder of program goes along whole. Cost: `.woff2` too, which no window reads, i.e. 48 KB for
  ##       Commit Mono.
  ##   Program is not signed, so Windows warns person before first run of it.
  handed.layOut licencesLinked()
