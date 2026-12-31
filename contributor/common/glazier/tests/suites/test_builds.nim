## Hold what steps of build read and say, over text that `cmake` and SDL3 wrote.
##   Not covered here: fetch, build and run themselves, which `tools/window.nim` does.
##     Licences of compiler stand on machine that builds for Windows alone, so `windows` takes them.

{.experimental: "strictFuncs".}

import std/[algorithm, os, osproc, sequtils, strutils, tempfiles, times, unittest]

import ../../src/glazier/[builds {.all.}, faces]
import ./leaf


const  #  Hold what SDL3 3.4.22 wrote on 2026-12-31.
  LINES_NEEDED = [
    ("#define SDL_VIDEO_OPENGL 1", "libgl-dev"),
    ("#define SDL_VIDEO_OPENGL_GLX 1", "libgl-dev"),
    ("#define SDL_VIDEO_DRIVER_X11_XCURSOR 1", "libxcursor-dev"),
    ("#define SDL_VIDEO_DRIVER_X11_XFIXES 1", "libxfixes-dev"),
    ("#define SDL_VIDEO_DRIVER_X11_XINPUT2 1", "libxi-dev"),
    ("#define SDL_VIDEO_DRIVER_X11_XINPUT2_SUPPORTS_MULTITOUCH 1", "libxi-dev"),
    ("#define SDL_VIDEO_DRIVER_X11_XRANDR 1", "libxrandr-dev"),
  ]  ## Hold lines that window needs, each with package whose headers bring it.
  CONFIG = """
/* Enable OpenGL support */
#define SDL_VIDEO_OPENGL 1
/* #undef SDL_VIDEO_OPENGL_ES */
#define SDL_VIDEO_OPENGL_ES2 1
#define SDL_VIDEO_OPENGL_GLX 1
/* #undef SDL_VIDEO_OPENGL_WGL */
#define SDL_VIDEO_OPENGL_EGL 1
#define SDL_VIDEO_DRIVER_X11_DYNAMIC_XFIXES "libXfixes.so.3"
#define SDL_VIDEO_DRIVER_X11_DYNAMIC_XINPUT2 "libXi.so.6"
#define SDL_VIDEO_DRIVER_X11_DYNAMIC_XRANDR "libXrandr.so.2"
#define SDL_VIDEO_DRIVER_X11_XCURSOR 1
#define SDL_VIDEO_DRIVER_X11_XFIXES 1
#define SDL_VIDEO_DRIVER_X11_XINPUT2 1
#define SDL_VIDEO_DRIVER_X11_XINPUT2_SUPPORTS_MULTITOUCH 1
#define SDL_VIDEO_DRIVER_X11_XRANDR 1
"""  ## Hold what `cmake` writes of OpenGL and of X11 where each package is installed.
  DESCRIPTION = """
prefix=/usr/local
exec_prefix=${prefix}
libdir=${prefix}/lib
includedir=${prefix}/include

Name: sdl3
Version: 3.4.22
Requires.private:
Conflicts:
Libs: -L${libdir}  -lSDL3 -mwindows  -lm -lkernel32 -luser32 -lshell32
Libs.private:
Cflags: -I${includedir}
"""  ## Hold what SDL3 for Windows says of itself.
  KOCH = """
import std/os
if paramStr(1) != "fetch-assets": quit "Checker must be asked for font faces."
echo "Words of compiler."
for i in 2..paramCount():
  let path = currentSourcePath().parentDir / "store" / paramStr(i)
  if fileExists(path): echo path
if paramStr(paramCount()) == "Late.ttf": quit 1
"""  ## Serve font faces as checker of repository does, by path of each in order asked.
  LEAF_ROUND = LEAF_WOFF2[0..3] & "\0\1\0\0" & LEAF_WOFF2[8..^1]
    ## Hold leaf that states outlines of TrueType, so its file has other name.
  LONG_AGO = initTime(1_000_000_000, 0)  ## Mark file that nobody wrote since.
  FOLDER_LAID = "build/windows/leaf"  ## Name folder that person gets of project here.
  LAID = [
    "LICENSE.md", "README.txt", "fonts/Plain.ttf", "fonts/more/Deep.ttf", "leaf.exe",
    "licences/own.txt", "licences/skia.txt",
  ]  ## List what it holds.


proc makeRepository(): tuple[root, project: string] =
  ## Lay out repository with checker, licence and store of font faces, and project inside it.
  result.root = createTempDir("glazier_", "").expandFilename
  result.project = result.root / "contributor" / "leaf"
  createDir result.project
  createDir result.root / "store"
  writeFile(result.root / "koch.nim", KOCH)
  # Compiler keeps one cache for each name of program, and that of true checker stays its own.
  writeFile(result.root / "nim.cfg", "--nimcache:\"" & result.root / "nimcache" & "\"\n")
  writeFile(result.root / "LICENSE.md", "Terms of repository.\n")
  writeFile(result.root / "store" / "leaf.woff2", LEAF_WOFF2)
  writeFile(result.root / "store" / "round.woff2", LEAF_ROUND)
  for name in ["Plain.ttf", "Late.ttf"]: writeFile(result.root / "store" / name, "plain")


template within(folder: string, body: untyped) =
  ## Run code from folder, and come back.
  let before = getCurrentDir()
  setCurrentDir(folder)
  try: body
  finally: setCurrentDir(before)


proc with(handed: Handed, change: proc (handed: var Handed)): Handed =
  ## Give what is handed over, changed so.
  result = handed
  change(result)


func names(folder: string): seq[string] =
  ## List each file below folder, by its path from there.
  {.cast(noSideEffect).}:
    for path in walkDirRec(folder, relative = true): result.add path
  sort result



suite "Internal: Builds":
  test "a config of SDL3 passes only where it holds each part that a window needs":
    check findingParts(CONFIG) == ""
    for (line, package) in LINES_NEEDED:
      let name = line.splitWhitespace[1]
      for lacking in [CONFIG.replace(line & "\n", ""),
          CONFIG.replace(line & "\n", "/* #undef " & name & " */\n")]:
        let finding = findingParts(lacking)
        check "`" & name & "`" in finding and "`" & package & "`" in finding
    check findingParts("") != ""  # So config that nobody wrote never passes.
    check findingParts(CONFIG.splitLines.reversed.join("\n")) == ""  # Longer name comes first.
    # Finding quotes line that says so, as person then looks for it.
    let line = "/* #undef SDL_VIDEO_OPENGL */"
    check "`" & line & "`" in findingParts(CONFIG.replace("#define SDL_VIDEO_OPENGL 1", line))


  test "where one missing header takes two parts along, the finding names its package":
    # Header of XInput2 brings XFixes too, and `libxfixes-dev` can stand already.
    var config = CONFIG
    for part in ["XINPUT2", "XINPUT2_SUPPORTS_MULTITOUCH", "XFIXES"]:
      config = config.replace("#define SDL_VIDEO_DRIVER_X11_" & part & " 1\n", "")
    check "`libxi-dev`" in findingParts(config)


  test "a file is taken only where its digest binds each byte, and else none stands there":
    let
      folder = createTempDir("glazier_", "")
      (source, path) = (folder / "source", folder / "into" / "file")
      url = "file://" & source
    writeFile(source, "whole")
    let digest_whole = source.digest
    expect OSError: fetch(url, path, "0".repeat(64))
    check not fileExists(path)  # So no later step takes it for good one.
    fetch(url, path, digest_whole)
    check readFile(path) == "whole"
    # File that stands is not fetched again, and one that somebody changed is.
    removeFile(source)
    fetch(url, path, digest_whole)
    writeFile(path, "changed")
    expect OSError: fetch(url, path, digest_whole)
    removeDir(folder)


  test "SDL3 in its prefix is trusted only where it says that it was made from the pin":
    let
      folder = createTempDir("glazier_", "")
      before = getCurrentDir()
    setCurrentDir(folder)
    for (host, prefix) in {Host.Linux: "build/sdl3", Host.Windows: "build/windows/sdl3"}:
      check not host.isStanding
      createDir prefix
      check not host.isStanding
      let other = if host == Host.Linux: Host.Windows else: Host.Linux
      for words in ["", host.made[0 ..< ^1], host.made.replace(VERSION_SDL3, "3.2.30"), other.made]:
        writeFile(prefix / "made.txt", words)
        check not host.isStanding
      writeFile(prefix / "made.txt", host.made)
      check host.isStanding
    setCurrentDir(before)
    removeDir(folder)


  test "no other line of a config stands in for one that a window needs":
    for line in CONFIG.splitLines:
      check findingParts(line) != ""
      if len(line) == 0: continue
      var is_needed = false
      for (needed, _) in LINES_NEEDED: is_needed = is_needed or needed == line
      check (findingParts(CONFIG.replace(line & "\n", "")) == "") == not is_needed


  test "a program for Windows links each library that SDL3 names, and no folder of its own":
    check DESCRIPTION.flagsLibraries ==
        ["-lSDL3", "-mwindows", "-lm", "-lkernel32", "-luser32", "-lshell32"]
    check "".flagsLibraries.len == 0


  test "a folder whose name holds a blank reaches the compiler as one word":
    let
      folder = createTempDir("glazier with blank ", "")
      before = getCurrentDir()
    setCurrentDir(folder)
    createDir "build/windows/sdl3/lib/pkgconfig"  # Flags for Windows read what SDL3 says there.
    writeFile("build/windows/sdl3/lib/pkgconfig/sdl3.pc", "Libs: -lSDL3\n")
    for host in Host:
      var count = 0
      for flag in flagsWindow(host):
        # Compiler hands words after its own mark to shell, so shell itself splits them here.
        if "glazier with" notin flag: continue
        let words = execCmdEx("printf '%s\\n' " & flag[flag.find(':')+1 .. ^1])[0].strip.splitLines
        check words.len == 1 and folder in words[0]
        inc count
      check count == 3  # Headers, library, and place where Linux loads it, or path that is cut.
    setCurrentDir(before)
    removeDir(folder)


  test "a scale of the screen reaches Windows as dots to the inch":
    for (scale, density) in {"1": 96, "1.25": 120, "1.5": 144, "2": 192, "3": 288}:
      check densityScreen(scale) == density


  test "a borrowed screen stays between two windows of one program":
    for host in Host: check "-noreset" in host.commandWindow("program")


  test "the build script of glazier names each package that a window needs":
    # Script imports no module, so it lists them itself, and list for users stands in `builds`.
    const script = staticRead("../../tools/build.nim")
    for (package, reason) in PACKAGES[Host.Linux]:
      check "(\"" & package & "\", \"" & reason & "\")" in script


  test "each program that a step runs, and each library that it loads, comes with a package":
    # Commands stand on one side, since package of each one has name of its own.
    for (host, package) in {
      Host.Linux: "cmake", Host.Linux: "coreutils", Host.Linux: "curl", Host.Linux: "gcc",
      Host.Linux: "libbrotli1", Host.Linux: "libc6-dev", Host.Linux: "make", Host.Linux: "xvfb",
      Host.Windows: "g++-mingw-w64-x86-64-posix", Host.Windows: "libz-mingw-w64-dev",
      Host.Windows: "wine",
    }:
      var is_found = false
      for (name, _) in PACKAGES[host]:
        if name == package: is_found = true
      checkpoint package
      check is_found


  test "the build script of glazier spells its subcommands as koch reads them":
    # Koch reads this one line, and passes any other form by in silence, so no runner would drive.
    const script = staticRead("../../tools/build.nim").splitLines
    let opening = script.find("  case paramStr(1)")
    check opening >= 0
    for subcommand in ["drive", "system", "system-windows"]:
      var is_found = false
      for line in script[max(opening, 0) .. ^1]:
        if line.startsWith("  of \"" & subcommand & "\":"): is_found = true
      check is_found


  test "a version is read off the nimble file, and nothing stands in for a missing one":
    check versionPackage("# version = \"9\"\n\nversion = \"0.8.0\"  # Later.\nauthor=\"A\"") ==
        "0.8.0"
    check versionPackage("version=\"1.2\"") == "1.2"
    for package in ["", "author = \"version\"", "version", "versions = \"3\""]:
      check versionPackage(package) == ""



suite "Internal: Font Faces of Store":
  test "each font face comes from the store, and a packed one also in the form of a window":
    let (root, project) = makeRepository()
    within project:
      fetchFaces("build/fonts", ["leaf.woff2", "Plain.ttf", "round.woff2"])
      check names("build/fonts") ==
          ["LICENSE.txt", "Plain.ttf", "leaf.otf", "leaf.woff2", "round.ttf", "round.woff2"]
      # Terms of each font face ask for their text beside it, wherever its folder goes.
      check "SIL OPEN FONT LICENSE Version 1.1" in readFile("build/fonts/LICENSE.txt")
      check readFile("build/fonts/leaf.woff2") == LEAF_WOFF2
      check readFile("build/fonts/leaf.otf") == LEAF_WOFF2.unpackWoff2
      check readFile("build/fonts/Plain.ttf") == "plain"
    removeDir(root)


  test "a later run writes only what differs from the store":
    let (root, project) = makeRepository()
    within project:
      fetchFaces("fonts", ["leaf.woff2", "Plain.ttf"])
      for name in names("fonts"): setLastModificationTime("fonts" / name, LONG_AGO)
      fetchFaces("fonts", ["leaf.woff2", "Plain.ttf"])
      for name in names("fonts"): check getLastModificationTime("fonts" / name) == LONG_AGO
      # File that somebody changed comes right again, whichever form it has.
      writeFile("fonts/leaf.otf", "changed")
      writeFile("fonts/Plain.ttf", "changed")
      fetchFaces("fonts", ["leaf.woff2", "Plain.ttf"])
      check readFile("fonts/leaf.otf") == LEAF_WOFF2.unpackWoff2
      check readFile("fonts/Plain.ttf") == "plain"
      check getLastModificationTime("fonts/leaf.woff2") == LONG_AGO
    removeDir(root)


  test "a font face that the store lacks is refused, and nothing is written":
    let (root, project) = makeRepository()
    within project:
      expect OSError: fetchFaces("fonts", ["leaf.woff2", "Lost.ttf", "Plain.ttf"])
      # Checker can name each file, and still say at its end that something went wrong.
      expect OSError: fetchFaces("fonts", ["Plain.ttf", "Late.ttf"])
      check not dirExists("fonts")
      fetchFaces("fonts", [])  # Checker without name would print each row that it has.
      check not dirExists("fonts")
    removeDir(root)


  test "a project outside of the repository is refused":
    let folder = createTempDir("glazier_", "")
    within folder:
      expect OSError: fetchFaces("fonts", ["leaf.woff2"])
    removeDir(folder)



suite "Internal: Folder for a Person":
  let (root, project) = makeRepository()
  within project:
    createDir "build/fonts/more"
    writeFile("build/fonts/Plain.ttf", "plain")
    writeFile("build/fonts/more/Deep.ttf", "deep")
    writeFile("build/window.exe", "program")
    writeFile("build/skia.md", "Terms of Skia.\n")
    writeFile("build/own.md", "Terms of own part.\n")
    writeFile("leaf.nimble", "version = \"0.8.0\"\n")
  let handed = Handed(
    name: "leaf",
    program: "build/window.exe",
    folders: @["build/fonts"],
    readme: "First line.\nSecond line.\r\nThird line.\n",
    licences: @[("own", "build/own.md")]
  )


  test "a person gets the program, its folders, the text, and each licence":
    within project:
      handed.layOut({"skia": "build/skia.md"})
      check names(FOLDER_LAID) == LAID
      check readFile(FOLDER_LAID / "leaf.exe") == "program"
      check readFile(FOLDER_LAID / "fonts/more/Deep.ttf") == "deep"
      check readFile(FOLDER_LAID / "LICENSE.md") == "Terms of repository.\n"
      check readFile(FOLDER_LAID / "licences/skia.txt") == "Terms of Skia.\n"
      check readFile(FOLDER_LAID / "licences/own.txt") == "Terms of own part.\n"
      # Each line ends as Windows ends it, however caller wrote it.
      check readFile(FOLDER_LAID / "README.txt") == "First line.\r\nSecond line.\r\nThird line.\r\n"


  test "the zip holds that folder whole, and its name states the version of the project":
    within project:
      handed.layOut({"skia": "build/skia.md"})
      let zip = getCurrentDir() / "build/windows/leaf_windows_0.8.0.zip"
      check readFile(zip).startsWith("PK")  # Any other archive opens nowhere on Windows by itself.
      createDir "opened"
      check execCmd("cmake -E chdir opened cmake -E tar xf " & zip.quoteShell) == 0
      check names("opened/leaf") == LAID
      for name in LAID: check readFile("opened/leaf" / name) == readFile(FOLDER_LAID / name)
      removeDir("opened")


  test "a later run leaves nothing of the one before, and no room that it worked in":
    within project:
      handed.layOut({"skia": "build/skia.md"})
      writeFile(FOLDER_LAID / "old.txt", "old")
      handed.layOut({"skia": "build/skia.md"})
      check names(FOLDER_LAID) == LAID
      for kind, path in walkDir("build/windows", relative = true):
        check path in ["leaf", "leaf_windows_0.8.0.zip"]


  test "what a run takes may stand in the folder of the one before":
    within project:
      handed.layOut({"skia": "build/skia.md"})
      handed.with(proc (it: var Handed) = (
        it.program = FOLDER_LAID / "leaf.exe";
        it.folders = @[FOLDER_LAID / "fonts/"];
        it.licences = @[("own", FOLDER_LAID / "licences/own.txt")]
      )).layOut({"skia": FOLDER_LAID / "licences/skia.txt"})
      check names(FOLDER_LAID) == LAID and readFile(FOLDER_LAID / "leaf.exe") == "program"


  test "a folder that is a link to another one leaves that one whole":
    within project:
      handed.layOut({"skia": "build/skia.md"})
      moveDir(FOLDER_LAID, "build/elsewhere")
      createSymlink(getCurrentDir() / "build/elsewhere", FOLDER_LAID)
      handed.layOut({"skia": "build/skia.md"})
      check not symlinkExists(FOLDER_LAID) and names(FOLDER_LAID) == LAID
      check names("build/elsewhere") == LAID
      removeDir("build/elsewhere")


  test "a file behind a link comes as a file, and an empty folder comes too":
    within project:
      createDir "build/linked/empty"
      createSymlink("../fonts/Plain.ttf", "build/linked/Link.ttf")
      createSymlink("../fonts/more", "build/linked/deeper")
      handed.with(proc (it: var Handed) = it.folders = @["build/linked"]).layOut([])
      for path in ["Link.ttf", "deeper/Deep.ttf"]:
        check not symlinkExists(FOLDER_LAID / "linked" / path)
      check readFile(FOLDER_LAID / "linked/Link.ttf") == "plain"
      check readFile(FOLDER_LAID / "linked/deeper/Deep.ttf") == "deep"
      check dirExists(FOLDER_LAID / "linked/empty")
      removeDir("build/linked")


  test "a name past ASCII reaches the zip, whatever language the machine is set to":
    within project:
      let language = getEnv("LC_ALL")
      putEnv("LC_ALL", "C")
      createDir "build/schriften"
      writeFile("build/schriften/Größe.txt", "large")
      handed.with(proc (it: var Handed) = (
        it.name = "wör k"; it.folders = @["build/schriften"]
      )).layOut([])
      check fileExists("build/windows/wör k_windows_0.8.0.zip")
      check fileExists("build/windows/wör k/schriften/Größe.txt")
      removeDir("build/schriften")
      putEnv("LC_ALL", language)


  test "what is missing or wrong is refused by its name, and the folder of before stays whole":
    within project:
      handed.layOut({"skia": "build/skia.md"})
      let bytes_zip = readFile("build/windows/leaf_windows_0.8.0.zip")
      template refuse(words: string, change: untyped) =
        ## Expect that such change is refused in these words, and that nothing went.
        var said = ""
        try: handed.with(proc (it {.inject.}: var Handed) = change).layOut(
          {"skia": "build/skia.md"}
        )
        except OSError, ValueError: said = getCurrentExceptionMsg()
        checkpoint words & " in " & said
        check words in said
        check names(FOLDER_LAID) == LAID
        check readFile("build/windows/leaf_windows_0.8.0.zip") == bytes_zip
        for kind, path in walkDir("build/windows", relative = true): check "leaf_" notin path or
            path == "leaf_windows_0.8.0.zip" or kind == pcFile
      refuse("`build/lost.exe`"): it.program = "build/lost.exe"
      refuse("`build/lost`"): it.folders = @["build/lost"]
      refuse("`build/lost.md`"): it.licences = @[("own", "build/lost.md")]
      # Folder that holds place of result would copy itself into itself without end.
      for folder in ["build", "build/windows", getCurrentDir(), "../leaf"]:
        refuse("`" & folder & "`"): it.folders = @[folder]
      # Two entries of one name would leave one of them, and Windows takes `A` for `a`.
      refuse("`Skia.txt` twice"): it.licences = @[("Skia", "build/own.md")]
      refuse("`fonts` twice"): it.folders = @["build/fonts", "build/fonts"]
      createDir "build/licences"
      refuse("`licences` twice"): it.folders = @["build/licences"]
      # Name of file is no path, and none that Windows keeps for itself.
      refuse("`a/b.txt`"): it.licences = @[("a/b", "build/own.md")]
      refuse("`con.txt`"): it.licences = @[("con", "build/own.md")]
      for name in ["", ".", "..", "a/b", "nul"]:
        refuse("`" & name & "`"): it.name = name
      # Repository and nimble file of project have their part too.
      moveFile("leaf.nimble", "leaf.txt")
      refuse("version"): discard
      moveFile("leaf.txt", "leaf.nimble")
      writeFile("other.nimble", "version = \"9.9\"\n")
      refuse("one nimble file"): discard
      removeFile("other.nimble")
      moveFile(root / "LICENSE.md", root / "gone.md")
      refuse("LICENSE.md`"): discard
      moveFile(root / "gone.md", root / "LICENSE.md")


  test "a folder of something else is left alone":
    within project:
      createDir "build/windows/sdl3"
      writeFile("build/windows/sdl3/made.txt", "Library.")
      expect OSError: handed.with(proc (it: var Handed) = it.name = "sdl3").layOut([])
      check fileExists("build/windows/sdl3/made.txt")


  test "each part that glazier brings has its licence":
    check licencesLinked().mapIt(it[0]).sorted == [
      "gcc", "mingw_w64", "nim", "sdl3", "sdl3_hidapi", "sdl3_yuv2rgb", "skia", "zlib",
    ]
    # Prefix of before them is made anew, as folder for person would else lack them.
    for part in ["sdl3", "sdl3_hidapi", "sdl3_yuv2rgb"]:
      check part & "\n" in Host.Windows.made
      check part & "\n" notin Host.Linux.made  # That one stays on machine that built it.
    for (part, path) in licencesLinked():
      if part in ["nim", "skia"]: check fileExists(path)
      if not path.startsWith("/usr/share/doc"): continue
      checkpoint path
      if findExe("x86_64-w64-mingw32-gcc").len == 0: skip()  # It builds nothing for Windows.
      else: check "opyright" in readFile(path) or "icense" in readFile(path)
  removeDir(root)
