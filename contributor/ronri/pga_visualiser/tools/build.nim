## Build browser page of this project: `nim r tools/build.nim <command>`.
##   Repository drives tests through koch, which holds no subcommand for assembling page.
##     So project carries its own compiled build script.
##     See CONTRIBUTOR.md, "Directories inside your project are yours".
##   Translation of retired `build_browser.sh`, step for step.
##   Rejected:
##     Shell script, which no checker reads.
##     Nimble task, which puts logic in compiler's virtual machine.
##     Extending koch, since subcommands of one project belong to that project.
##
##   |-----------|------------------------------------------------------------------------|
##   | Command   | Effect                                                                 |
##   |-----------|------------------------------------------------------------------------|
##   | declare   | derive `bridge.d.ts` and `bridge_mockup.d.ts` from `exportc` lines     |
##   | types     | declare, then type-check page's scripts, comparison panel and harness  |
##   | web       | declare, compile bridge through JS backend, type-check and emit        |
##   |           | TypeScript, inline font faces, fold everything into one self-contained |
##   |           | page                                                                   |
##   | stretched | web, with each word longer than catalogue holds it, into its own page  |
##   | mockup    | web, with bridge under `-d:mockup` and comparison panel appended, into |
##   |           | its own page; see README, Comparison mockups                           |
##   | drive     | fetch font faces and browser, build page, drive it, report every check |
##   | desktop   | fetch SDL3, Dear ImGui and AccessKit, compile desktop front-end into   |
##   |           | `binaries/`                                                            |
##   | driven    | build desktop front-end, drive it through every scripted run, report   |
##   | windows   | cross-compile window for Windows, zip it with all that it needs, and   |
##   |           | list its scripted runs for runner of Windows                           |
##   | wine      | windows, then drive it under Wine, and compare it with page            |
##   | assets    | fetch vendored font faces page embeds, and verify each against its pin |
##   | head      | hold library's pin to head of its repository; finding where head moved |
##   | system    | print system packages build needs, one per line, for caller to install |
##   | system-   | print those that `windows` needs beside them, likewise                 |
##   |   windows |                                                                        |
##   | endian    | run C suite on big-endian host: cross-compile it for s390x, run it     |
##   |           | under QEMU                                                             |
##   | clean     | remove `build`, `binaries` and `nimcache`                              |
##   |-----------|------------------------------------------------------------------------|
##   Everything lands under `build/`, which root `.gitignore` covers at any depth.
##   Exit: 0 done, 1 command failed, 2 usage error.
##
##   Page is one file, so it opens from `file://` or artefact host reaching no font host
##     and no script host. That is why font faces are inlined and why scripts concatenate.
##   Scripts share one global scope rather than importing each other.
##     TypeScript 7 removed `outFile`, so compiler no longer bundles.
##     Page cannot resolve ES imports without server.
##     Files therefore carry no top-level `import` or `export`.
##     Compiler checks them as one program, and `SCRIPTS` below is order they concatenate in.
##     `const` is not hoisted, so that order is load-bearing.
##
##   Cost: build script runs from project directory, since every path here is relative to it.
##   Cost: `web` needs node and npm alongside Nim.
##   Cost: `assets` and `browser`, and `drive` through both, need network on cold tree.
##     Warm tree needs none.
##   Cost: `assets` and `web` need `sha256sum`, for reason `digestOf` gives.
##   Cost: `endian` needs network on cold tree, and cross compiler and QEMU that `system` names.
##   Cost: `desktop` needs system libraries `PACKAGES_SYSTEM` names, and network on cold tree.
##     It fetches SDL3, Dear ImGui and AccessKit itself, and refuses wrong version of each.
##   Cost: `driven` needs display; it borrows Xvfb where environment names none.
##   Cost: `windows` needs cross compiler, and `wine` needs Wine too, as `system` does not name.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strutils, tables]

# Catalogue and bridge read as text, never imported.
#   Type check runs this build script on koch's compiler, which must compile no project code (#385).
#   Suite holds both readings.
import ./[
  alike, catalogue, declarations, front_ends, head, literals, sdl3, stretch, wander, windows, woff2
]


const  #  Name paths, sources, pins, tokens, records and font faces that build reads.
  BUILD = "build"  ## Name directory every product lands in.
  PATH_LOCK = "atlas.lock"  ## Lock naming commit library is pinned at, which `head` reads.
  DIRECTORY_REPLICATIONS = "dependencies" / "replications"
    ## Name Atlas checkout of repository library sits in, at pin; never committed (Article XI.3).
  PATH_LIBRARY = "lengyel/projective_geometric_algebra_illuminated"
    ## Name library's directory inside that repository, as git names tree; `nim.cfg` names it too.
  BINARIES = "binaries"  ## Name directory compiled binaries land in.
  BUILD_BROWSER = BUILD / "browser"  ## Name directory browser products land in.
  DIRECTORY_FONTS = BUILD / "fonts"
    ## Name directory vendored font faces land in; never committed (Article XI.3).
  PATH_KOCH = ".." / ".." / ".." / "koch.nim"
    ## Name command of repository, which `assets` asks for font faces through.
    ##   Relative to this project rather than absolute.
    ##     Derived from where project sits in repository, which is what CONTRIBUTOR.md allows.
    ##     CONTRIBUTOR.md does not allow naming one machine's layout.
  PATH_FONT_FACES_FROM = DIRECTORY_FONTS / "store.list"
    ## Tell which store entry each font face was copied from, written by `assets` and read by `web`.
    ##   Under `build/` because it is derived rather than declared.
    ##   Under `build/` also because it holds paths into one machine's own store.
  PATH_BRIDGE_NIM = "src" / "browser" / "bridge.nim"
    ## Bridge whose own `exportc` signatures `declare` reads.
  PATH_PANEL_NIM = "src" / "desktop" / "panel.nim"
    ## Name panel, swept for shown text written where it is drawn.
  PATH_WORDING_NIM = "src" / "pga_visualiser" / "wording.nim"
    ## Name catalogue of shown text, read for its keys and words; see `catalogue`.
  PATH_HELP_NIM = "src" / "pga_visualiser" / "help.nim"
    ## Name help tables, swept for shown text written where they are composed.
  PATH_FINGERS_NIM = "src" / "pga_visualiser" / "fingers.nim"
    ## Name rules of fingers, read for enums page names likewise.
  PATH_INTERACTION_NIM = "src" / "pga_visualiser" / "interaction.nim"
    ## Name gesture rules, read for enums page names beside wording's keys; see `declare`.
  PATH_SCENE_NIM = "src" / "pga_visualiser" / "scene.nim"
    ## Name scene, whose kinds, operations and scene file outcomes reader meets.
  PATH_SHADERS_NIM = "src" / "pga_visualiser" / "shaders.nim"
    ## Name shaders both front-ends compile, read for enums page compiles them by; see `declare`.
  PATH_MARKING_NIM = "src" / "pga_visualiser" / "marking.nim"
    ## Name rule of marked text, read for rows that head list; see `declare`.
  PATH_TIMINGS_NIM = "src" / "pga_visualiser" / "timings.nim"
    ## Name stages of frame and sides of boundary, read for enums page's rows name; see `declare`.
  PATH_BRIDGE_JS = BUILD_BROWSER / "bridge.js"  ## Name compiled bridge, first script on page.
  PATH_BRIDGE_JS_STRETCHED = BUILD_BROWSER / "bridge_stretched.js"
    ## Bridge that gives each word out longer than catalogue holds it; see `stretched`.
  PATH_BRIDGE_JS_MOCKUP = BUILD_BROWSER / "bridge_mockup.js"
    ## Bridge compiled under `-d:mockup`, which includes comparison of `PATH_MOCKUP_NIM`.
  PATH_MOCKUP_NIM = "src" / "browser" / "mockup.nim"
    ## Name comparison mockup carries: options, scenarios, and title `TITLE_MOCKUP` names.
  PATH_EXPORTS_MOCKUP = "src" / "browser" / "exports_mockup.nim"
    ## Name four exports comparison panel calls, read for `PATH_DECLARATIONS_MOCKUP`.
  PATH_DECLARATIONS = BUILD / "bridge.d.ts"
    ## Name derived declarations of bridge's exports, read by type-checker alone.
    ##   Outside `outDir`, which TypeScript excludes from its own inputs by default.
  PATH_DECLARATIONS_MOCKUP = BUILD / "bridge_mockup.d.ts"
    ## Name derived declarations of exports only page built with `-d:mockup` carries.
    ##   Apart from `PATH_DECLARATIONS`.
    ##     So page's own scripts cannot call export reader's page lacks.
    ##     Only `PATH_TSCONFIG_MOCKUP` reads it.
  PATH_TSCONFIG = "tsconfig.json"  ## Name page's own type-checker configuration, targeting browser.
  PATH_DRIVE_TS = "tools" / "drive" / "main.ts"  ## Name harness that drives page.
  PATH_TSCONFIG_DRIVE = "tsconfig.drive.json"
    ## Name harness's own type-checker configuration, targeting node not browser.
    ##   Reads declarations of panel's measure, which `PATH_TSCONFIG_MOCKUP` emits.
  PATH_TSCONFIG_MOCKUP = "tsconfig.mockup.json"
    ## Name comparison panel's type-checker configuration: page's scripts and panel, as one program.
    ##   Emits under `build/panel/`, so its run never writes scripts reader's page carries.
    ##   Emits declarations too, so harness checks its calls of panel's measure against them.
  DRIVES = [
    "keys", "sky", "undo", "select", "drag", "search", "menu", "font-faces", "edit", "wheel",
    "escape", "chords", "bulk", "fields", "hover", "load", "acts", "turn", "speech",
  ]
    ## List scripted runs entry point carries, each reporting checks of its own.
    ##   Help's runs are not here: one per tab, and tabs are read from source of `help.nim`.
    ##     Tabs are not listed again, so `help.HelpPath` stays their one home (Article I.4).
  DIRECTORY_LOGS = BUILD / "logs"  ## Name directory where each of runs that go at once writes log.
  DIRECTORY_ALIKE = BUILD / "alike"
    ## Name directory that both front ends log scripts of states into, by scale of screen and side.
  STATES_WANDER = 30  ## Walk chance through so many states, for four minutes or so.
  FRAMES_ALIKE = 40000  ## Bound window's walk of one, which ends by itself once script does.
  PATH_DESKTOP_NIM = "src" / "desktop" / "main.nim"
    ## Name desktop entry point `desktop` compiles, which shows one piece of text: window's caption.
  PATH_DESKTOP_BINARY = BINARIES / "pga_visualiser"
    ## Name desktop binary; never committed, since `.gitignore` covers `binaries/`.
  ENV_FONT = "PGA_FONT"
    ## Name environment variable overriding font face front-end sets its interface in.
    ##   Declared by `src/desktop/main.nim`, which says what all four are for.
    ##   Named again here rather than imported, since build script compiles no project code.
  ENV_SCALE = "SDL_VIDEO_X11_SCALING_FACTOR"
    ## Name environment variable that SDL takes scale of screen from, before it asks display.
  PATH_FONT_ABSENT = "/nonexistent/no-such-font-face.ttf"
    ## Name path no machine carries, so run with no font face asks same question everywhere.
  DIRECTORY_IMGUI = "dependencies" / "imgui"
    ## Name Dear ImGui checkout desktop front-end compiles into itself; see `gui.PATH_IMGUI`.
  URL_IMGUI = "https://github.com/ocornut/imgui.git"
    ## Name origin `imgui` clones from; PROVENANCE.md records it with licence.
  BRANCH_IMGUI = "docking"  ## Name branch with `COMMIT_IMGUI`; master lacks docking `gui` asks for.
  DIRECTORY_SDL3 = "dependencies" / "sdl3"
    ## Name SDL3 checkout `sdl3` builds, beside Dear ImGui's and never committed (Article XI.3).
  DIRECTORY_SDL3_BUILD = BUILD / "sdl3-build"  ## Name directory cmake configures SDL3 into.
  PATH_SDL3_CONFIG =
      DIRECTORY_SDL3_BUILD / "include-config-release" / "build_config" / "SDL_build_config.h"
    ## Name header where cmake writes what SDL3 compiles in, which `sdl3.nim` reads.
  DIRECTORY_SDL3_PREFIX = BUILD / "sdl3"
    ## Name prefix SDL3 installs into, so build needs no root and writes nothing outside tree.
  PATH_SDL3_CONFIG_KEPT = DIRECTORY_SDL3_PREFIX / "SDL_build_config.h"
    ## Name copy of that header beside SDL3 it describes, since SDL3 installs no such file.
  URL_SDL3 = "https://github.com/libsdl-org/SDL.git"
    ## Name origin `sdl3` clones from; PROVENANCE.md records it with licence.
  VERSION_SDL3 = "3.2.30"
    ## Release SDL3 must report through `pkg-config`, zlib licence.
    ##   Names tag rather than version alone: `release-` & this is `release-3.2.30`, which
    ##       `git clone --branch` resolves.
    ##   That series releases on even patch numbers alone, so odd one names no tag and no bytes.
    ##     Version 3.2.31 did that, which was repository issue 90.
    ##   Built from source rather than installed: Ubuntu 24.04 packages SDL2 alone.
    ##     `apt-get install libsdl3-dev` fails on it outright.
    ##     Distributions carrying package exist, but build cannot depend on which one runs it.
    ##   Pinned exactly rather than as floor.
    ##     This is what desktop front-end was compiled and drawn against.
    ##     Floor would claim reach across releases nothing here has tried.
  COMMIT_SDL3 = "f5e5f6588921eed3d7d048ce43d9eb1ff0da0ffc"
    ## Commit `release-3.2.30` resolved to when it was read, and what checkout must stand at.
    ##   Neither of two things beside it binds bytes.
    ##     Tag is mutable, and version is what SDL says of itself.
    ##     So tag moved upstream would fetch other sources.
    ##     `pkg-config` would then answer `3.2.30` still.
    ##   Commit cannot move, for reason `COMMIT_IMGUI` gives.
    ##     This is what `checkSdl3` holds clone against (repository issue 126).
    ##   Tag stays beside it rather than giving way to it.
    ##     `--depth 1 --branch` needs ref to fetch, and one it fetches is this commit.
    ##     Tag says where to look, commit says what must arrive.
  BUILD_ACCESSKIT = BUILD / "accesskit"
    ## Name directory that AccessKit's header, archives and licences land in.
  VERSION_ACCESSKIT = "0.24.0"
    ## Release of AccessKit's C library that window links, so screen reader of system reads it.
    ##   Prebuilt archives rather than source: source is Rust, whose toolchain nothing else needs.
    ##     Cost: 72 MB once for each cold tree, for 60 MB of archives that build reads.
  DIGEST_ACCESSKIT = "648da01c966ad94aef91d15b3af3ffb1f988c137368608b441e3ca4e949cc186"
    ## Pin its zip by SHA-256, as GitHub states it beside release.
  URL_ACCESSKIT = "https://github.com/AccessKit/accesskit-c/releases/download/"
  FILES_ACCESSKIT = [
    ("include/accesskit.h", "include"),
    ("lib/linux/x86_64/static/libaccesskit.a", "linux"),
    ("lib/windows/x86_64/mingw/static/libaccesskit.a", "windows"),
    ("LICENSE-APACHE", "licences"),
    ("LICENSE.chromium", "licences"),
  ]
    ## List files that build takes from that zip, by directory of `BUILD_ACCESSKIT` each lands in.
  BUILD_WINDOWS = BUILD / "windows"  ## Name directory that products for Windows land in.
  PATH_WINDOWS_BINARY = BUILD_WINDOWS / "pga_visualiser" / "pga_visualiser.exe"
    ## Name window for Windows, in folder that zip holds whole.
  BYTES_STACK_WINDOWS = 8 * 1024 * 1024
    ## Give window as much stack on Windows as Linux gives it, so runs there speak for both.
    ##   Linker gives 2 MiB where none is told, which full scene overruns.
  PATH_RUNS_WINDOWS = BUILD_WINDOWS / "runs.txt"
    ## Name list of scripted runs that job `drive-windows` of repository takes, one on each line.
  PATH_LICENCE = ".." / ".." / ".." / "LICENSE.md"
    ## Name licence of repository, whose terms want its text beside each copy of program.
  LICENCES_WINDOWS = [
    ("accesskit", BUILD_ACCESSKIT / "licences" / "LICENSE-APACHE"),
    ("accesskit_chromium", BUILD_ACCESSKIT / "licences" / "LICENSE.chromium"),
    ("dear_imgui", DIRECTORY_IMGUI / "LICENSE.txt"),
    ("gcc", "/usr/share/doc/gcc-mingw-w64-base/copyright"),
    ("mingw_w64", "/usr/share/doc/mingw-w64-common/copyright"),
    ("pga", DIRECTORY_REPLICATIONS / "LICENSE.md"),
    ("sdl3", DIRECTORY_SDL3 / "LICENSE.txt"),
    ("sdl3_hidapi", DIRECTORY_SDL3 / "src" / "hidapi" / "LICENSE-orig.txt"),
    ("sdl3_yuv2rgb", DIRECTORY_SDL3 / "src" / "video" / "yuv2rgb" / "LICENSE"),
    ("zlib", "/usr/share/doc/libz-mingw-w64-dev/copyright"),
  ]
    ## List licences of parts that others wrote and that window for Windows holds, by part.
    ##   Nim's stands beside its compiler, and each font face that folder holds names its own.
    ##     Two more stand inside Dear ImGui, whose licence `licenceFaces` composes.
    ##   AccessKit's covers Rust that program takes from its archive, which offers same licence.
    ##     One part is under zlib's instead, which asks nothing of binary.
    ##   HIDAPI of SDL3 gives choice of three, and this one asks least.
    ##   `checkLicences` refuses folder of SDL3 whose own licence no row names.
  PACKAGES_SYSTEM_WINDOWS = [
    ("g++-mingw-w64-x86-64-posix", "x86_64-w64-mingw32-g++", "compile the window for Windows"),
    ("libz-mingw-w64-dev", "/usr/x86_64-w64-mingw32/lib/libz.a", "deflate pictures it writes"),
    ("wine", "wine", "run the window for Windows on this machine"),
  ]
    ## List system packages `windows` and `wine` alone need, with file each gives and what for.
    ##   Kept out of `PACKAGES_SYSTEM`, for reason `PACKAGES_SYSTEM_BIG_ENDIAN` is.
  COMMIT_IMGUI = "fd13a1e8923a0a7077b404fc36fd063b25a0c0b5"
    ## Commit that checkout must stand at, i.e. `v1.92.9b-docking-35-gfd13a1e`, MIT licence.
    ##   Pinned for reason `FONT_FACES` are.
    ##     This is fetched at build time and compiled into binary reader runs.
    ##     So which commit it is has to be stated rather than taken.
    ##   Docking branch rather than master: `gui` asks for docking, which master lacks.
  PATH_SHELL = "pages" / "shell.html"
    ## Name committed markup, carrying `@EMBED:<font face>@` and `@SCRIPT@` tokens.
  PATH_PAGE = BUILD / "pga_visualiser.html"  ## Name assembled page.
  PATH_PAGE_STRETCHED = BUILD / "pga_visualiser_stretched.html"
    ## Name page whose every word is longer than catalogue holds it, for drive alone.
  PATH_PAGE_MOCKUP = BUILD / "pga_visualiser_mockup.html"  ## Name assembled comparison mockup.
  PATH_PANEL_MOCKUP = "pages" / "mockup.html"
    ## Name comparison panel, appended to mockup's page; reads comparison from bridge at load.
  PATH_PANEL_JS_MOCKUP = BUILD / "panel" / "mockup" / "panel.js"
    ## Name panel's script `tsc` emits and `mockup` fills at `@SCRIPT@` of `PATH_PANEL_MOCKUP`.
  PATH_MEASURE_JS_MOCKUP = BUILD / "panel" / "mockup" / "measure.js"
    ## Name panel's measure `tsc` emits and `mockup` fills before panel, since panel calls it.
  TOKEN_SCRIPT = "@SCRIPT@"
    ## Spell token every script replaces, so committed shell stays whole document.
  TOKEN_EMBED = "@EMBED:"  ## Spell opening of token one font face replaces.
  TOKEN_WORD = "@WORD:"
    ## Spell opening of token one catalogue entry replaces, closed by `@`.
    ##   Page's own labels sit in markup rather than in script.
    ##   So they cannot be assigned at load without emptying every element and inventing id for it.
    ##   Filled here instead: reader meets real words with first paint.
    ##     Catalogue stays their only home, and page with scripts refused still reads.
  HEADER_GATE = "// Not Nim because generated from Nim: declarations of bridge's exports,\n" &
      "//   derived so no second copy of signature can drift from it (Article II.9).\n"
    ## Spell header derived declarations carry, since `.ts` is gated kind.
  RECORDS = ["OperationResult", "DragResult", "FrameData", "FrameKept", "FrameSlowest",
    "FramesShared"]
    ## List object types crossing boundary, whose fields page reads by name.
  SCRIPTS = [
    "dom", "gl", "state", "download", "drawer", "marking", "keyboard", "view_section",
    "construct_section", "objects_section", "scene_file", "sizes", "diagnostics", "overlay",
    "pointer", "tooltip", "number", "resize", "frame",
  ]
    ## Order scripts concatenate in, i.e. order they must run in.
    ##   Each names what it holds.
    ##   `dom` first because every later script looks elements up through it.
    ##   `gl` next because every later script draws through it.
    ##   `frame` last because it starts loop everything else has to be ready for.
  FONT_FACES = [
    "commit-mono-latin-400-normal.woff2",
    "NotoSans-Regular.ttf",
    "NotoSans-SemiBold.ttf",
    "NotoSansMath-Regular.ttf",
    "NotoSansSymbols2-Regular.ttf",
    "NotoSerif-SemiBold.ttf",
  ]
    ## List font faces page embeds.
    ##   Names alone: what bytes each name is, and where they come from, is
    ##       `curator/overseer/src/assets.nim`.
    ##   `koch fetch-assets` fetches and checks them.
    ##   **Choice is this project's; digest is repository's**.
    ##     These six are what this page draws.
    ##       Three of Article X.8's families, plus maths and symbols no other target asks for.
    ##     That stays here because it differs per target.
    ##     What left is version and SHA-256.
    ##       Two projects had written them identically (repository issue 116).
    ##   Store keeps entries by digest.
    ##     So font face this project shares with another is one file on disk rather than two.
    ##     So pin that moves is different entry rather than stale one.
    ##   Each Noto font face ships whole, as TrueType of its own release (Article X.8).
    ##     Subset drew any character past its range from viewer's system (repository issue 411).
    ##   Commit Mono is no Noto, and stays Latin `woff2`.
  FONT_FACES_DESKTOP = [
    "NotoSans-Regular.ttf",
    "NotoSans-SemiBold.ttf",
    "NotoSerif-SemiBold.ttf",
    "NotoSansMath-Regular.ttf",
    "NotoSansSymbols2-Regular.ttf",
  ]
    ## List font faces desktop front-end loads, named same way and from same store.
    ##   `FONT_FACE_UNPACKED` stands beside them.
    ##   Five of them, and that one, set three roles that page draws too.
    ##     `NotoSans` regular and bold for interface and for name labels.
    ##     `NotoSerif` semibold for headings.
    ##     `CommitMono` for notation and figures.
    ##     Two supplementary Noto font faces merged into whichever carries notation.
    ##   Lists overlap where both draw one file, and `assets` asks once.
  FONT_FACE_UNPACKED = (
    "commit-mono-latin-400-normal.woff2", "commit-mono-latin-400-normal.otf"
  )
    ## Name font face that window cannot read as page ships it, and file `assets` unpacks it to.
    ##   Its author's own `otf` is of another version, whose figure 1 has other shape.
  PACKAGES_SYSTEM = [
    ("curl", "fetch AccessKit, and font faces of shared store, down through `koch fetch-assets`"),
    ("coreutils", "`base64` inlining those font faces, and `sha256sum` that holds both to pins"),
    ("nodejs", "run type-checker `types` drives and harness `drive` runs"),
    ("libbrotli1", "decode `woff2` font face page ships, for window and for `koch drive`"),
    ("git", "clone Dear ImGui and SDL3, read commits `desktop` holds them at, and library head"),
    ("cmake", "build SDL3 from source, since Ubuntu 24.04 lacks it, and unpack AccessKit"),
    ("pkg-config", "read version of that SDL3, which `desktop` checks before compiling"),
    ("libx11-dev", "X11 headers SDL3 builds its video backend from; window is X11 one"),
    ("libxext-dev", "X extensions that backend also needs, and without which build refuses"),
    ("libxfixes-dev", "X extension that tells window of text that another program copied"),
    ("libxi-dev", "X extension that brings fingers to window, and that one above needs"),
    ("libgl-dev", "OpenGL headers and loader `src/desktop/opengl.nim` binds"),
    ("zlib1g-dev", "deflate and CRC PNG export in `src/desktop/image.nim` writes"),
    ("xvfb", "display headless `--drive-*` runs push real SDL events at"),
    ("libgl1-mesa-dri", "software GL those headless runs render through"),
  ]
    ## List system packages build needs present before it runs, with what each is for.
    ##   See CONTRIBUTOR.md, "System dependencies".
    ##   Nim packages are in nimble file and pinned by `atlas.lock`.
    ##   Node packages are in `package.json`, pinned by its lock.
    ##   These have neither.
    ##   No version is pinned and none is invented: package's version is whatever machine carries.
    ##     That is honest limit rather than omission.
    ##   What *is* pinned is every byte fetched at build time.
    ##     See `FONT_FACES`, `COMMIT_IMGUI`, `COMMIT_SDL3` and `DIGEST_ACCESSKIT`.
    ##     That is what keeps unpinned download out of merge process.
    ##   Dear ImGui and SDL3 are absent deliberately: neither arrives as package.
    ##     Dear ImGui is compiled from source into binary.
    ##     Ubuntu 24.04 carries no `libsdl3-dev` at all -- only SDL2.
    ##     So SDL3 is built and installed from source too.
    ##   Both are pinned to commit rather than to package manager.
    ##     See `COMMIT_IMGUI` and `COMMIT_SDL3`.
  USAGE = "Usage: nim r tools/build.nim " &
      "<declare|types|web|stretched|mockup|drive|desktop|driven|windows|wine|alike|assets|head|" &
      "system|system-windows|endian|clean|wander <seed>>\n"
    ## Hold text printed on usage error.


proc run(command: string, arguments: openArray[string]) =
  ## Run command with arguments from project directory; raise on non-zero exit.
  let
    process = startProcess(command, args = arguments, options = {poUsePath, poParentStreams})
    code = process.waitForExit
  process.close
  if code != 0:
    raise newException(OSError, command & " failed; got exit `" & $code & "`.")



#[ Pinned Archives ]#

proc digest(path: string): string =
  ## Read SHA-256 of file, as `sha256sum` prints it; empty where file is absent or unread.
  if not fileExists(path): return ""
  let (output, code) = execCmdEx("sha256sum " & quoteShell(path))
  if code != 0: return ""
  output.split(' ')[0]


proc fetch(url, path, digest_pinned: string) =
  ## Fetch file once, and refuse any byte that its pin does not name.
  if digest(path) == digest_pinned: return
  createDir path.parentDir
  run("curl", ["--fail", "--silent", "--show-error", "--location", "--output", path, url])
  if digest(path) != digest_pinned:
    raise newException(
      OSError, "File `" & url & "` is not what its pin names; got `" & digest(path) & "`."
    )


proc accesskit() =
  ## Lay out what window links of AccessKit, from zip of its release, unless it stands already.
  ##   Zip goes once it is unpacked, since it holds each system that library serves.
  ##   Mark is written last, so unpacking that stopped halfway leaves none, and is redone.
  ##     It names each file taken too, so list that grows is taken anew.
  let
    path_mark = BUILD_ACCESSKIT / "taken.txt"
    mark = DIGEST_ACCESSKIT & "\n" & FILES_ACCESSKIT.mapIt(it[0]).join("\n") & "\n"
  if fileExists(path_mark) and readFile(path_mark) == mark:
    echo "Kept AccessKit ", VERSION_ACCESSKIT, ", already unpacked"
    return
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


proc flagsSpeaking(directory: string): seq[string] =
  ## Fetch AccessKit, and give flags that let window tell screen reader of system what it shows.
  accesskit()
  let folder = getCurrentDir() / BUILD_ACCESSKIT
  @[
    "-d:visualiser.is_speaking", "--passC:-I" & folder / "include",
    "--passL:-L" & folder / directory,
  ]



#[ Declarations ]#

proc declare() =
  ## Write derived declarations of every bridge export type-checker needs.
  ##   Read from bridge itself rather than kept beside it.
  ##     So signature has one home and stale copy cannot pass check (Article I.4).
  ##   Exports of comparison panel land in file of their own, which page's scripts never read.
  let
    lines = readFile(PATH_BRIDGE_NIM).splitLines
    declarations = lines.renderDeclarations
    declarations_mockup = readFile(PATH_EXPORTS_MOCKUP).splitLines.renderDeclarations

  # Page names shown text by key, and key is Nim enum, as is what Escape sheds.
  #   So are shader, dialect and stage page compiles each source by.
  #   Emitted here rather than written twice.
  #     Renaming member and not re-deriving then fails type check.
  #     Renamed export fails exactly so (repository issue 47).
  #   `declare const enum` and not plain enum: ambient const enum is inlined at every use site.
  #     So page carries numbers rather than lookup object, and nothing new joins `SCRIPTS`.
  #   Both configurations already read this file.
  let keys = keysWording(readFile(PATH_WORDING_NIM))
  var enums = ""
  for (name, members) in [
    ("Wording", keys),
    ("FilePart", keysEnum(readFile(PATH_WORDING_NIM), "FilePart")),
    ("BackOut", keysEnum(readFile(PATH_INTERACTION_NIM), "BackOut")),
    ("FingerLifting", keysEnum(readFile(PATH_FINGERS_NIM), "FingerLifting")),
    ("FingerTap", keysEnum(readFile(PATH_FINGERS_NIM), "FingerTap")),
    ("Shader", keysEnum(readFile(PATH_SHADERS_NIM), "Shader")),
    ("Dialect", keysEnum(readFile(PATH_SHADERS_NIM), "Dialect")),
    ("Stage", keysEnum(readFile(PATH_SHADERS_NIM), "Stage")),
    ("StageFrame", keysEnum(readFile(PATH_TIMINGS_NIM), "Stage")),
    ("SideFrame", keysEnum(readFile(PATH_TIMINGS_NIM), "Side")),
    ("Act", keysEnum(readFile(PATH_TIMINGS_NIM), "Act")),
    ("Head", keysEnum(readFile(PATH_MARKING_NIM), "Head")),
  ]:
    enums.add "declare const enum " & name & " {\n"
    for ordinal, member in members: enums.add "  " & member & " = " & $ordinal & ",\n"
    enums.add "}\n"

  var records: seq[string]
  for name in RECORDS:
    let rendered = lines.renderRecord(name)
    if rendered.len == 0:
      raise newException(OSError, "Bridge carries no record `" & name & "`.")
    records.add rendered

  createDir BUILD
  writeFile(
    PATH_DECLARATIONS,
    HEADER_GATE &
    "//   Regenerate with `nim r tools/build.nim declare`; never edit by hand.\n\n" &
    enums & "\n" & records.join("\n") & "\n" & declarations.join("\n") & "\n",
  )
  writeFile(
    PATH_DECLARATIONS_MOCKUP,
    HEADER_GATE &
    "//   Regenerate with `nim r tools/build.nim declare`; never edit by hand.\n\n" &
    declarations_mockup.join("\n") & "\n",
  )
  echo "Wrote ", PATH_DECLARATIONS, " (", declarations.len, " declarations, ",
    keys.len, " wording keys) and ", PATH_DECLARATIONS_MOCKUP, " (",
    declarations_mockup.len, " declarations)."



#[ Commands ]#

const DECLARATION_CAPTION = "TITLE* ="
  ## Name declaration desktop's window caption is read from, and only shown text entry point holds.


proc namesKey(text, key: string): bool =
  ## Report whether text names this key rather than one key's name merely starting another's.
  ##   `NameMenuSave` reads inside `NameMenuSaveScene`.
  ##     So plain substring would count one key as use of other and let unused row through.
  var at = text.find(key)
  while at >= 0:
    let after = at + key.len
    if after >= text.len or not (text[after].isAlphaNumeric or text[after] == '_'): return true
    at = text.find(key, after)
  false


proc gapsFrontEnds(): seq[string] =
  ## List each shown word that page or window alone shows; see `tools/front_ends.nim`.
  ##   `shown.nim` lists words for test of them, and renders none.
  let source = readFile(PATH_WORDING_NIM)
  var
    page = readFile(PATH_SHELL) & withoutComments(readFile(PATH_BRIDGE_NIM), "#")
    window, core = ""
  for path in walkFiles("src" / "browser" / "*.ts"): page.add withoutComments(readFile(path), "//")
  for path in walkFiles("src" / "desktop" / "*.nim"):
    window.add withoutComments(readFile(path), "#")
  for path in walkFiles("src" / "pga_visualiser" / "*.nim"):
    if path.splitPath.tail notin ["shown.nim", "wording.nim"]:
      core.add withoutComments(readFile(path), "#")
  findingsFrontEnds(keysWording(source) & routinesShown(source), page, window, core)


proc checkWording() =
  ## Refuse shown text written anywhere but `wording.nim`.
  ##   Refuse word too that one front-end alone shows with no reason; see `gapsFrontEnds`.
  ##   Catalogue is only useful while it is whole.
  ##     One label left as literal beside it is exactly copy that drifted before.
  ##       See repository issue 145.
  ##     Nothing else can see it.
  ##   Named key is allowed and quoted text is not.
  ##     Key stands for one entry, literal is its own home and answers to nothing.
  var found: seq[string]
  for path in [PATH_PANEL_NIM, PATH_HELP_NIM, PATH_INTERACTION_NIM, PATH_SCENE_NIM]:
    for (line, text) in wordsModule(readFile(path)): found.add path & ":" & $line & ": " & text
  for (line, text) in wordsWindow(readFile(PATH_DESKTOP_NIM)):
    found.add PATH_DESKTOP_NIM & ":" & $line & ": " & text
  for (line, text) in wordsBridge(readFile(PATH_BRIDGE_NIM)):
    found.add PATH_BRIDGE_NIM & ":" & $line & ": " & text
  for (line, text) in wordsMarkup(readFile(PATH_SHELL)):
    found.add PATH_SHELL & ":" & $line & ": " & text
  for path in walkFiles("src" / "browser" / "*.ts"):
    for (line, text) in wordsScript(readFile(path)): found.add path & ":" & $line & ": " & text
  # Window caption is one piece of shown text that no call above hands over.
  #   Entry point is read at its calls and for sentences, and not swept whole.
  #     It is full of option names, paths and error text, which no reader of window ever sees.
  #   Its one showing declaration is read instead, and held to *naming* where caption comes from.
  #   Positive rather than prohibiting: rule forbidding one spelling reads whole file.
  #     So comment naming product fails build, and split literal walks straight past it.
  #   Declaration absent at all is itself finding -- caption cannot go unnamed.
  let caption = readFile(PATH_DESKTOP_NIM)
  block:
    var is_declared = false
    let lines = caption.splitLines
    for i, line in lines:
      if not line.strip.startsWith(DECLARATION_CAPTION): continue
      is_declared = true
      if not line.namesKey("captionWindow"):
        found.add PATH_DESKTOP_NIM & ":" & $(i + 1) & ": caption must name `captionWindow`; got `" &
            line.strip & "`."
    if not is_declared:
      found.add PATH_DESKTOP_NIM & ": no `" & DECLARATION_CAPTION & "` for caption to read from"

  # Catalogue may not grow rows nothing shows either.
  #   Entry no front-end names is words written for nobody.
  #   Next reader cannot tell it from one still in use.
  var shown = readFile(PATH_SHELL) & caption
  for path in [
    PATH_BRIDGE_NIM, PATH_PANEL_NIM, PATH_HELP_NIM, PATH_INTERACTION_NIM, PATH_SCENE_NIM,
    PATH_TIMINGS_NIM,
  ]:
    shown.add readFile(path)
  for path in walkFiles("src" / "browser" / "*.ts"): shown.add readFile(path)
  for key in keysWording(readFile(PATH_WORDING_NIM)):
    if not shown.namesKey(key):
      found.add "wording.nim: `" & key & "` is shown by neither front-end"
  found.add gapsFrontEnds()
  if found.len > 0:
    raise newException(
      OSError,
      "Shown text belongs in `wording.nim`, named by key; got `" & $found.len & "`:\n  `" &
      found.join("\n  ") & "`.",
    )


proc types() =
  ## Derive bridge's declarations, then type-check every script against them.
  ##   Whole of what checker reaches without browser.
  ##     `declare` is Nim alone, and both configurations check against derived `build/bridge.d.ts`.
  ##     So export renamed without re-deriving fails here, not at run time (repository issue 47).
  ##   Three configurations rather than one.
  ##   Page's scripts target browser and harness targets node, and neither's lib set admits other's.
  ##   Comparison panel calls exports reader's page lacks.
  ##   So it checks with page's scripts in program of its own.
  ##     Panel checks whether comparison is open or not, since its exports' signatures have
  ##     one home; see `exports_mockup.nim`.
  ##     Cost: third run of `tsc`, which checks page's scripts again and emits declarations.
  ##       Measured 0.57 to 0.61 s in 3 runs, on 4 cores of Xeon at 2.30 GHz, 2026-11-29.
  ##         Against 0.59 to 0.67 s for page's own run between them.
  ##   Panel's program runs before harness's.
  ##     Harness reads declarations of panel's measure, which panel's program emits.
  ##     See `tools/drive/measure.ts`.
  ##   `web` and `drive` both call this, so no step is written twice.
  declare()
  checkWording()
  run("npx", ["tsc", "--project", PATH_TSCONFIG])
  run("npx", ["tsc", "--project", PATH_TSCONFIG_MOCKUP])
  run("npx", ["tsc", "--project", PATH_TSCONFIG_DRIVE])


proc system() =
  ## Print every system package this build needs, one per line and nothing else.
  ##   Prints rather than installs.
  ##     Which package manager serves them is machine's business and varies by distribution.
  ##     List is this project's.
  ##   Caller pipes it: `nim r tools/build.nim system | xargs sudo apt-get install -y`.
  ##     So CI installs from this declaration rather than from names written into workflow.
  ##   Reason each carries stays in `PACKAGES_SYSTEM` above, where reader looks.
  ##     Keeping it out of this output is what makes output machine-readable.
  for (package, _) in PACKAGES_SYSTEM: echo package


proc systemWindows() =
  ## Print packages that `windows` needs beside those of `system`, one per line and nothing else.
  ##   Wine is left out, since `wine` alone needs it, and no runner takes that.
  ##   Repository finds project by line of its dispatch, and then builds and drives it on Windows.
  for (package, program, _) in PACKAGES_SYSTEM_WINDOWS:
    if program != "wine": echo package


proc fontFacesFromStore(names: openArray[string]): seq[string] =
  ## Ask `koch fetch-assets` for each font face named, and read back path it holds in shared store.
  ##   That subcommand is of koch, and `assets` below is of this build script, which asks it.
  ##   Store serves any file fetched at build time, of which font faces are only instances today.
  ##   Store is repository's (`curator/overseer/src/assets.nim`), keyed by digest.
  ##     Subcommand fetches what is missing and refuses bytes no row declares.
  ##     So verifying here as well would be checking answer against question it was derived from.
  ##   Paths come back one per line in order asked, and count is asserted rather than trusted.
  ##     Subcommand prints nothing for font face it could not serve.
  ##     Silently short list would leave copy below pairing wrong bytes with right name.
  ##   Compiler chatter is turned off rather than filtered, since paths are what is parsed.
  let (written, code) = execCmdEx(
    "nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) & " fetch-assets " &
    names.quoteShellCommand,
  )
  if code != 0:
    raise newException(
      OSError,
      "`koch fetch-assets` would not serve every font face; got exit `" & $code & "` --\n`" &
      written & "`.",
    )
  for line in written.strip.splitLines:
    let path = line.strip
    if path.len > 0 and fileExists(path): result.add path
  if result.len != names.len:
    raise newException(
      OSError,
      "`koch fetch-assets` named " & $result.len & " paths for " & $names.len &
      " font faces asked for.",
    )


proc assets() =
  ## Copy every font face both front-ends draw with out of shared store into `build/fonts`.
  ##   Font faces are binary, which audit cannot read, so they are never committed.
  ##     This subcommand is how contributor gets them (CONTRIBUTOR.md, "Pages and assets").
  ##   Fetching and checking is `koch fetch-assets`, not this.
  ##     Digest belongs to repository, since two projects draw same files.
  ##     This one names which font faces, and not their bytes (repository issues 116 and 124).
  ##   Copied rather than read from store where they sit.
  ##     Desktop binary finds its font faces beside itself.
  ##     Page's build reads them from one directory whether store is warm or cold.
  ##   Font face already identical to its store entry is left alone.
  ##     So subcommand stays idempotent and second run copies nothing.
  createDir DIRECTORY_FONTS
  let
    names = deduplicate(@FONT_FACES & @FONT_FACES_DESKTOP)
    paths = fontFacesFromStore(names)
  var
    manifest: seq[string]
    copied = 0
  for i, font_face in names:
    let (source, destination) = (paths[i], DIRECTORY_FONTS / font_face)
    manifest.add font_face & " " & source
    if fileExists(destination) and sameFileContent(source, destination):
      echo "Kept ", font_face, ", already what the store holds"
      continue
    copyFile(source, destination)
    copied += 1
    echo "Copied ", font_face, " from store"
  writeFile(PATH_FONT_FACES_FROM, manifest.join("\n") & "\n")

  # Unpack font face that window reads in other form, from bytes just copied.
  let (packed, unpacked) = FONT_FACE_UNPACKED
  writeFile(DIRECTORY_FONTS / unpacked, readFile(DIRECTORY_FONTS / packed).unpackWoff2)
  echo "Unpacked ", packed, " for window"
  echo "Wrote ", DIRECTORY_FONTS, " (", names.len, " font faces, ", copied, " copied)."


proc storePathsCopied(): Table[string, string] =
  ## Read which store entry each font face in `build/fonts` was copied from.
  ##   Written by `assets` rather than derived here.
  ##     So nothing in this project has to know where store lives or what digest names its entries.
  ##     Both are `assets.nim`'s.
  if not fileExists(PATH_FONT_FACES_FROM): return
  for line in readFile(PATH_FONT_FACES_FROM).strip.splitLines:
    let parts = line.strip.split(' ', 1)
    if parts.len == 2: result[parts[0]] = parts[1]


func mediaType(font_face: string): string =
  ## Name media type data URL of `font_face` declares, read off its extension.
  ##   Browser reads TrueType, OpenType and WOFF2 alike.
  ##   Type stated is what `format()` beside it in shell says, so two never disagree about one file.
  case font_face.splitFile.ext
  of ".ttf": "font/ttf"
  of ".otf": "font/otf"
  of ".woff2": "font/woff2"
  else: raise newException(
    ValueError,
    "Font face is TrueType, OpenType or WOFF2; got `" & font_face & "`.",
  )


proc checkFontFace(font_face: string, copied: Table[string, string]) =
  ## Raise unless font face on disk is still byte for byte what store served for it.
  ##   Second reading, at moment bytes are embedded rather than only when they were copied.
  ##     `assets` may have run long ago, and what this embeds is what every reader downloads.
  ##   Compared against store's own file rather than against digest written down here.
  ##     That is what adopting store means.
  ##     There is one declaration of these bytes and it is not this file.
  let path = DIRECTORY_FONTS / font_face
  if font_face notin copied:
    raise newException(
      OSError,
      "Font face `" & font_face & "` names no store entry; run `assets` first.",
    )
  if not fileExists(copied[font_face]):
    raise newException(
      OSError,
      "Store no longer holds `" & copied[font_face] & "` for `" & font_face &
      "`; run `assets` again.",
    )
  if not sameFileContent(path, copied[font_face]):
    raise newException(
      OSError,
      "Font face `" & font_face & "` is not what the store served; compare `" & path &
      "` against `" & copied[font_face] & "`.",
    )


proc browser() =
  ## Fetch Chromium Playwright pins, unless environment names browser outright.
  ##   Harness drives Playwright's own build by default.
  ##     `tools/drive/main.ts` says in what order.
  ##   Nothing else on machine installs it.
  ##     So this satisfies its own precondition exactly as `assets` does for font faces.
  ##   Pin is version rather than digest.
  ##     `package-lock.json` fixes `@playwright/test`, and version fixes browser revision.
  ##     But Playwright publishes no checksum for archive it serves.
  ##   So bytes arrive on TLS alone, as compiler tarballs do.
  ##     PROVENANCE.md records that rather than implying pin stronger than one there is.
  ##   Skipped where `PGA_CHROMIUM` names one.
  ##     Harness reads that first, so second browser would be fetched for nobody (Article VII.3).
  ##   Wrong guess here costs fetch, never wrong browser.
  ##     Harness resolves, and this only provides.
  ##   Costs nothing warm: `playwright install` keeps build already at pinned revision.
  let named = getEnv("PGA_CHROMIUM")
  if named.len > 0:
    echo "Kept ", named, ", named by PGA_CHROMIUM"
    return
  run("npx", ["playwright", "install", "chromium"])


proc worded(page: string, is_stretched: bool): string =
  ## Report page with every `@WORD:<Key>@` replaced by what catalogue holds for that key.
  ##   In default language: markup reaches reader before any script can ask which one they read.
  ##   Raises on key catalogue does not carry, as missing `@SCRIPT@` raises.
  ##     Token naming nothing would otherwise ship to reader as its own text.
  ##   Whole document is swept rather than attribute or element kind.
  ##     Token is written wherever page shows words.
  result = page
  let source = readFile(PATH_WORDING_NIM)
  for key, words in source.wordsByKey(source.languageDefault):
    result = result.replace(
      TOKEN_WORD & key & "@", if is_stretched: words.lengthen else: words
    )
  var unfilled: seq[string]
  # Bound first: bare `splitLines` in `for` resolves to iterator, which yields no index.
  let lines = result.splitLines
  for i, line in lines:
    if TOKEN_WORD in line: unfilled.add $(i + 1) & ": " & line.strip
  if unfilled.len > 0:
    raise newException(
      OSError,
      "Shell names wording catalogue does not carry, at " & PATH_SHELL & ":\n  " &
      unfilled.join("\n  "),
    )


proc assemble(
  defines: openArray[string], path_bridge: string, is_stretched = false
): string =
  ## Assemble whole page: declarations, type-check, bridge, scripts, font faces, markup.
  ##   Fails with reason rather than emitting broken page.
  ##     Absent font face renders as box, and absent script as blank canvas.
  ##     Neither reports itself.
  ##   `types` runs first, and emits every script this reads, under flags curator ratified
  ##   (repository issue 27).
  ##   `defines` reach bridge alone, compiled to `path_bridge`; `mockup` passes `-d:mockup`.
  ##   `is_stretched` fills markup with longer words, as `stretched` has bridge give them out.
  types()
  createDir BUILD_BROWSER

  # Compile every shared module desktop runs, through JS backend.
  #   `-d:release` belongs to this artefact rather than to `nim.cfg`.
  #     Suite's JS build keeps its checks and stack traces, page must not carry them.
  #   `-d:danger` rejected: buys tenth of frame by removing every bounds, range and field check.
  #     It removes them from one build reader runs.
  run("nim", @["js", "--hints:off", "-d:release"] & @defines &
    @["-o:" & path_bridge, PATH_BRIDGE_NIM])

  var scripts = readFile(path_bridge)
  for name in SCRIPTS:
    let path = BUILD_BROWSER / name & ".js"
    if not fileExists(path):
      raise newException(OSError, "Missing script `" & path & "`; type-check emitted none.")
    scripts.add "\n" & readFile(path)

  var page = readFile(PATH_SHELL)
  let copied = storePathsCopied()
  for font_face in FONT_FACES:
    let token = TOKEN_EMBED & font_face & "@"
    if token notin page: continue
    let path = DIRECTORY_FONTS / font_face
    if not fileExists(path):
      raise newException(OSError, "Missing font face `" & path & "`; run `assets` first.")
    # Read again here, not only where copied.
    #   `assets` may have run long ago, and what this embeds is what every reader downloads.
    #   Wrong byte stops build rather than ships.
    checkFontFace(font_face, copied)
    run("bash", ["-c", "base64 -w0 " & quoteShell(path) & " > " & quoteShell(path & ".b64")])
    page = page.replace(
      token,
      "data:" & mediaType(font_face) & ";base64," & readFile(path & ".b64").strip,
    )

  page = page.worded(is_stretched)

  if TOKEN_SCRIPT notin page:
    raise newException(OSError, "Shell carries no `" & TOKEN_SCRIPT & "`; nothing to fill.")
  page.replace(TOKEN_SCRIPT, "\n" & scripts & "\n")


proc web() =
  ## Assemble page reader runs, and write it to `PATH_PAGE`.
  let page = assemble([], PATH_BRIDGE_JS)
  createDir BUILD
  writeFile(PATH_PAGE, page)
  echo "Wrote ", PATH_PAGE, " (", page.len, " bytes)."


proc stretched() =
  ## Assemble page whose every word is longer than catalogue holds it, for drive to measure.
  ##   Another language runs longer, and box that English just fills would cut it (XIII.9).
  ##   Page of its own, under flag that page which ships never carries.
  ##     Rejected: member of `Language` for it, which would ship, and ask every sentence for branch.
  let page = assemble(
    ["-d:visualiser.is_words_stretched"], PATH_BRIDGE_JS_STRETCHED, is_stretched = true
  )
  writeFile(PATH_PAGE_STRETCHED, page)
  echo "Wrote ", PATH_PAGE_STRETCHED, " (", page.len, " bytes)."


proc titleMockup(): string =
  ## Read comparison's name off `TITLE_MOCKUP` in `PATH_MOCKUP_NIM`, for page title.
  ##   No file is no comparison open: README, Comparison mockups, says how to open one.
  if not fileExists(PATH_MOCKUP_NIM):
    raise newException(OSError, "No comparison is open; wanted `" & PATH_MOCKUP_NIM &
      "`. See README, Comparison mockups.")
  for line in readFile(PATH_MOCKUP_NIM).splitLines:
    let stripped = line.strip
    if stripped.startsWith("TITLE_MOCKUP = \""):
      return stripped.split('"')[1]
  raise newException(OSError, "Comparison names no title; wanted `TITLE_MOCKUP` in `" &
    PATH_MOCKUP_NIM & "`.")


proc mockup() =
  ## Assemble comparison mockup: page, bridge under `-d:mockup`, and comparison panel.
  ##   Its own file, so page reader runs is never built with comparison in it.
  ##   Title names comparison, so each mockup published stands apart from page.
  ##   Panel's scripts are TypeScript, which `types` checks and emits.
  ##     Filled at panel's own `@SCRIPT@` as shell's scripts are at shell's.
  ##     Measure first, since panel calls it.
  let title = titleMockup()
  var page = assemble(["-d:mockup"], PATH_BRIDGE_JS_MOCKUP)
  let (opening, closing) = (page.find("<title>"), page.find("</title>"))
  if opening < 0 or closing < opening:
    raise newException(OSError, "Shell carries no `<title>`; mockup cannot name itself.")
  page = page[0 ..< opening + "<title>".len] & title & " Mockup" & page[closing .. ^1]

  # Fill panel's scripts, failing where panel or emitted script is missing.
  let panel = readFile(PATH_PANEL_MOCKUP)
  if TOKEN_SCRIPT notin panel:
    raise newException(OSError, "Panel carries no `" & TOKEN_SCRIPT & "`; nothing to fill.")
  var scripts = ""
  for path in [PATH_MEASURE_JS_MOCKUP, PATH_PANEL_JS_MOCKUP]:
    if not fileExists(path):
      raise newException(OSError, "Missing script `" & path & "`; type-check emitted none.")
    scripts.add readFile(path) & "\n"
  page = page.strip(leading = false) & "\n" & panel.replace(TOKEN_SCRIPT, "\n" & scripts)
  createDir BUILD
  writeFile(PATH_PAGE_MOCKUP, page)
  echo "Wrote ", PATH_PAGE_MOCKUP, " (", page.len, " bytes)."


proc checkCommit(directory, commit, what: string) =
  ## Raise unless checkout in directory stands at commit pinned for it.
  ##   Shared by both sources build fetches.
  ##     Each is compiled into binary reader runs, so wrong commit is wrong binary.
  ##     One reading holds both rather than two that could part (Article II.9).
  let (written, code) = execCmdEx("git -C " & quoteShell(directory) & " rev-parse HEAD")
  if code != 0:
    raise newException(OSError,
      "Cannot read commit of `" & directory & "`; got exit `" & $code & "`.")
  let got = written.strip
  if got != commit:
    raise newException(OSError,
      what & " is not at commit pinned for it; wanted `" & commit & "`, got `" & got & "`.")


proc imgui() =
  ## Clone Dear ImGui at pinned commit, unless checkout already stands somewhere.
  ##   Subcommand fetches what it compiles rather than asking caller to.
  ##     `drive` fetches font faces for same reason.
  ##     Check that first wants command run by hand is check runner will not run.
  ##       See CONTRIBUTOR.md, TypeScript and Node.
  ##   Leaves existing checkout alone rather than resetting it.
  ##     `checkImgui` reads what is there next and refuses wrong commit by name.
  ##     So contributor pointing this at their own clone is told rather than overwritten.
  ##   `--filter=blob:none` rather than `--depth`: pinned commit is not branch head, and
  ##   shallow clone cannot reach it. Partial clone fetches blobs that checkout needs alone.
  if dirExists(DIRECTORY_IMGUI): return
  run("git", ["clone", "--filter=blob:none", "--branch", BRANCH_IMGUI, URL_IMGUI, DIRECTORY_IMGUI])
  run("git", ["-C", DIRECTORY_IMGUI, "checkout", "--detach", COMMIT_IMGUI])


proc checkImgui() =
  ## Raise unless Dear ImGui checkout stands at commit pinned for it.
  ##   Refuses by name rather than compiling whatever is there, for reason `checkFontFace` gives.
  ##     These sources are compiled into binary reader runs, so wrong commit is wrong binary.
  ##     C++ differing by one release fails far from here with no word of why.
  if not dirExists(DIRECTORY_IMGUI):
    raise newException(OSError,
      "Missing Dear ImGui at `" & DIRECTORY_IMGUI & "`; clone it with `git clone --branch docking" &
      " https://github.com/ocornut/imgui.git " & DIRECTORY_IMGUI & " && git -C " & DIRECTORY_IMGUI &
      " checkout " & COMMIT_IMGUI & "`.")
  checkCommit(DIRECTORY_IMGUI, COMMIT_IMGUI, "Dear ImGui")


proc fetchSdl3() =
  ## Clone SDL3 at pinned tag, unless checkout already stands, and hold it to its commit.
  ##   `--depth 1` is safe here where it is not for Dear ImGui.
  ##     Commit pinned is one tag names, which is exactly what shallow clone fetches.
  ##     Dear ImGui's sits behind branch head, where no shallow clone reaches it.
  if not dirExists(DIRECTORY_SDL3):
    run(
      "git",
      [
        "clone", "--depth", "1", "--branch", "release-" & VERSION_SDL3, URL_SDL3, DIRECTORY_SDL3,
      ],
    )
  checkCommit(DIRECTORY_SDL3, COMMIT_SDL3, "SDL3")


proc versionSdl3(): string =
  ## Read version `pkg-config` reports for SDL3, workspace prefix first; empty where none.
  ##   `pkg-config` rather than header read: SDL3 installs its own `.pc`.
  ##     That is where version it was built as is stated rather than inferred.
  ##   Prefix leads search path so build this drove wins over one machine happens to carry.
  ##   Machine already carrying pinned version is served by it.
  ##     That is what keeps `sdl3` from rebuilding what contributor installed.
  let
    path_config = getCurrentDir() / DIRECTORY_SDL3_PREFIX / "lib" / "pkgconfig"
    (written, code) = execCmdEx(
      "PKG_CONFIG_PATH=" & quoteShell(path_config) &
      ":$PKG_CONFIG_PATH pkg-config --modversion sdl3",
    )
  if code != 0: "" else: written.strip


proc sdl3() =
  ## Build SDL3 at pinned tag into `build/`, unless machine already reports that version.
  ##   No package carries it (see `VERSION_SDL3`), so this is how machine gets one.
  ##     Subcommand fetching what it compiles is same rule `assets` follows for font faces.
  ##   Installs into tree rather than over `/usr/local`.
  ##     Build needing root is build CI cannot run unattended without granting it.
  ##     Prefix under `build/` is removed by `clean` like any other product.
  ##     Cost is `-rpath` below, since loader would not find library there otherwise.
  ##   Costs nothing warm: already-built prefix reports pinned version, holds each part by copy of
  ##       its build config, and is left alone.
  let
    is_built_here = dirExists(DIRECTORY_SDL3_PREFIX / "lib")
    config_kept =
      if fileExists(PATH_SDL3_CONFIG_KEPT): readFile(PATH_SDL3_CONFIG_KEPT)
      else: ""
  if isKept(versionSdl3(), VERSION_SDL3, is_built_here, config_kept):
    echo "Kept SDL3 ", VERSION_SDL3, ", already reported by pkg-config"
    return
  # Held before cmake rather than after: build is minutes.
  #   Sources this refuses are sources none of those minutes should be spent on.
  fetchSdl3()
  # Configured fresh, since cmake keeps each probe that failed after its header arrives.
  #   Flag needs cmake 3.24, and Ubuntu 24.04 carries 3.28.
  run(
    "cmake",
    [
      "--fresh", "-S", DIRECTORY_SDL3, "-B", DIRECTORY_SDL3_BUILD, "-DCMAKE_BUILD_TYPE=Release",
    ],
  )
  # Refused before build and install, so nothing that lacks part reaches prefix.
  let finding = findingParts(readFile(PATH_SDL3_CONFIG))
  if finding.len > 0: raise newException(OSError, finding)
  run("cmake", ["--build", DIRECTORY_SDL3_BUILD, "-j", $countProcessors()])
  # Removed first and copied last, so install that stopped halfway leaves none, and is redone.
  removeFile(PATH_SDL3_CONFIG_KEPT)
  run(
    "cmake",
    [
      "--install", DIRECTORY_SDL3_BUILD, "--prefix", getCurrentDir() / DIRECTORY_SDL3_PREFIX,
    ],
  )
  copyFile(PATH_SDL3_CONFIG, PATH_SDL3_CONFIG_KEPT)
  echo "Built SDL3 ", VERSION_SDL3, " into ", DIRECTORY_SDL3_PREFIX


proc checkSdl3() =
  ## Raise unless SDL3 this build reaches reports version pinned for it.
  ##   Raise also unless clone it was built from stands at commit pinned for it.
  ##   Runs after `sdl3`, so it reads what that built or what machine already carried.
  ##     It refuses either where version misses.
  ##     Wrong SDL3 is wrong binary, for reason `checkImgui` gives about wrong commit.
  ##   Commit is read here as well as in `sdl3`, so warm tree is held too.
  ##     `sdl3` returns on version alone where prefix already reports it.
  ##     Clone it once built from is then never looked at again.
  ##   Machine carrying its own SDL3 has no clone to read, and version is all there is of it.
  ##   That is limit of this check rather than case it waves through.
  ##     It says aloud which of two it held.
  let got = versionSdl3()
  if got.len == 0:
    raise newException(OSError,
      "No SDL3 found by `pkg-config`, and `sdl3` did not build one; needs `cmake`, `git` and " &
      "network, all of which `system` declares.")
  if got != VERSION_SDL3:
    raise newException(OSError,
      "SDL3 is not version pinned for it; wanted `" & VERSION_SDL3 & "`, got `" & got & "`.")
  if not dirExists(DIRECTORY_SDL3):
    echo "Kept SDL3 ", VERSION_SDL3, " from machine; no clone here to read commit of"
    return
  checkCommit(DIRECTORY_SDL3, COMMIT_SDL3, "SDL3")


proc desktop() =
  ## Compile desktop front-end into `binaries/`, through backend Dear ImGui needs.
  ##   `cpp` rather than `c`: shim over Dear ImGui is C++, for reason its own header gives.
  ##   Flags live here rather than in `.nim.cfg` beside entry point.
  ##     This build script owns every compiler invocation.
  ##     So reader finds them where builds are run rather than in file they must know to look for.
  ##   Algebra and library path stay in `nim.cfg`.
  ##     Every target, test and front-end wants same two.
  ##   Library flags (`-lSDL3`, `-lGL`, `-lz`) stay in modules needing them.
  ##     So test binary importing one links without repeating anything here.
  ##   Where `sdl3` built into tree, header, library and run-time paths are added here.
  ##     They are not added in those modules, since which prefix holds SDL3 is this build's answer.
  ##     That answer changes with checkout, while `-lSDL3` is module's and does not.
  ##   `-rpath` is absolute and derived, never written down.
  ##     Loader takes no relative path it can trust.
  ##     Committing one machine's layout is what CONTRIBUTOR.md forbids.
  ##   Binary is build product beside prefix it names, so pair moves or is rebuilt together.
  ##   No `-d:release`, unlike `web` and `windows`: sampler reads stack that release drops.
  ##   Machine that AccessKit has no archive for gets window that tells screen reader nothing.
  sdl3()
  checkSdl3()
  imgui()
  checkImgui()
  createDir BINARIES
  var arguments = @["cpp", "--hints:off", "-o:" & PATH_DESKTOP_BINARY]
  if dirExists(DIRECTORY_SDL3_PREFIX):
    let prefix = getCurrentDir() / DIRECTORY_SDL3_PREFIX
    arguments.add "--passC:-I" & prefix / "include"
    arguments.add "--passL:-L" & prefix / "lib"
    arguments.add "--passL:-Wl,-rpath," & prefix / "lib"
  if (hostOS, hostCPU) == ("linux", "amd64"): arguments.add flagsSpeaking("linux")
  else: echo "Left out what tells screen reader, since AccessKit has no archive for this machine"
  arguments.add PATH_DESKTOP_NIM
  run("nim", arguments)
  echo "Wrote ", PATH_DESKTOP_BINARY, "."



#[ Driven Windows ]#

type
  Host {.pure.} = enum  ## Define system that window is built for, and driven on here.
    Linux,
    Windows,  ## Run it under Wine.

  Work = tuple  ## Define programs that run at once, and name of each.
    names: seq[string]
    commands: seq[string]


proc under(program: string; flags: openArray[string]): seq[string] =
  ## Compose command that runs program, borrowing display where none is set.
  ##   Checks are headless by nature, and machine running them may have no screen at all.
  ##   `xvfb-run -a` picks free display number rather than colliding with one in use.
  result = @[program] & @flags
  if getEnv("DISPLAY").len == 0: result = @["xvfb-run", "-a"] & result


proc directoryWine(scale: string): string =
  ## Name folder where Wine keeps system whose screen has this scale, whole, as Wine asks.
  getCurrentDir() / BUILD_WINDOWS / "wine_" & scale


proc settingsWine(scale: string): seq[string] =
  ## Give environment that Wine runs in, on screen of this scale.
  ##   Letters past ASCII can then name files, as on Windows.
  ##   Wine says nothing of itself, and asks for neither .NET nor browser as it starts.
  @[
    "WINEPREFIX=" & directoryWine(scale), "LC_ALL=C.UTF-8", "WINEDEBUG=-all",
    "WINEDLLOVERRIDES=mscoree,mshtml=",
  ]


proc commandWindow(
  host: Host; scale: string; flags: openArray[string]; settings: seq[string] = @[]
): string =
  ## Compose command that runs window of host on screen of this scale, with settings in its
  ##     environment.
  ##   Scale is always told, so verdict is same on machine whose own screen is denser.
  let words =
    case host
    of Host.Linux:
      @["env", ENV_SCALE & "=" & scale] & settings & under(PATH_DESKTOP_BINARY, flags)
    of Host.Windows:
      # Wine cuts window to its screen, so screen holds largest window that any run asks for.
      @["env"] & settingsWine(scale) & settings &
          @["xvfb-run", "-a", "-s", "-screen 0 3000x1900x24", "wine", PATH_WINDOWS_BINARY] & @flags
  words.quoteShellCommand


func pathLog(index: int): string = DIRECTORY_LOGS / "run_" & $index & ".txt"
  ## Name log that run at this place of its list writes.


proc runAtOnce(work: Work): seq[string] =
  ## Run programs, as many at once as machine has cores, and give names of those that failed.
  ##   Prints whole log of each as it ends, since lines of several would mix.
  createDir DIRECTORY_LOGS
  var
    failed: seq[string]
    commands_logged: seq[string]
  for index, command in work.commands:
    commands_logged.add command & " >" & quoteShell(pathLog(index)) & " 2>&1"
  proc report(index: int; process: Process) =
    ## Print log of run that ended, and keep its name where it failed.
    echo "== ", work.names[index]
    stdout.write readFile(pathLog(index))
    if process.peekExitCode != 0: failed.add work.names[index]
  discard execProcesses(commands_logged, options = {}, afterRunEvent = report)
  failed


proc runsDriven(): seq[RunDriven] =
  ## List every scripted run of window that needs no hand from outside it, each window unseen.
  ##   Runs every scripted mode rather than one, since each drives different wiring.
  ##     No caller should have to know list.
  ##   Help is driven once for each tab that its source declares, so run needs no window to ask.
  func composeRun(flags: openArray[string]; told = ""; settings: seq[string] = @[]): RunDriven =
    ## Compose run of these flags, whose name adds what else is told of it.
    (name: flags[0] & told, settings: settings, flags: @["--hidden"] & @flags)

  for drive in DRIVES: result.add composeRun(["--drive-" & drive])
  # Fingers make twelve gestures, and view eases to rest after each.
  result.add composeRun(["--drive-touch", "--frames:1100"])
  # Clicks on names stand half second apart each, or window would take two for pair.
  result.add composeRun(["--drive-picks", "--frames:640"])
  # Diagnostics settle for 220 frames in it, after drawer has glided twice.
  result.add composeRun(["--drive-diagnostics", "--frames:500"])
  # Drawer takes twelve asks, and has to come to rest after each.
  result.add composeRun(["--drive-glide", "--frames:620"])
  for tab in readFile(PATH_HELP_NIM).keysEnum("HelpPath"):
    result.add composeRun(["--drive-help:" & tab.toLowerAscii])
  # Scene at capacity, driven once, since panel's own layout is what fills first.
  #   `--fill` tops scene up before first frame, so list is longest this build can hold.
  #     So verdict about what fits under it has run to fire in.
  #   Keys drive is carrier: it asks nothing of list.
  #     So anything it reports about one is layout's doing rather than its.
  const told_full = ", with the scene filled to capacity"
  result.add composeRun(["--drive-keys", "--fill"], told_full)
  # List itself is driven there too, since rows left out are its whole question.
  result.add composeRun(["--drive-list", "--fill", "--frames:1040"], told_full)
  # Asked for row stands thousands down list there, and full scene has no room for one more.
  for flag in ["--drive-reveal", "--drive-reveal:diagnostics"]:
    result.add composeRun([flag, "--fill", "--frames:700"], told_full)
  # Machine carrying no font face, driven once, since that is machine this had never been run on.
  #   `PGA_FONT` names path no machine has rather than one this machine happens to lack.
  #     So run asks same question everywhere.
  #   Interface font face alone is hidden: it is one Dear ImGui asserted on.
  #     Other three are reached through same code.
  result.add composeRun(
    ["--drive-keys"], ", with no font face to load", @[ENV_FONT & "=" & PATH_FONT_ABSENT]
  )


proc composeRuns(host: Host; is_full: bool): Work =
  ## Compose scripted runs of window of host whose scene is filled to capacity, or all others.
  let
    runs_host = if host == Host.Windows: runsDriven().runsWindows else: runsDriven()
    runs = runs_host.filterIt(("--fill" in it.flags) == is_full)
  (runs.mapIt(it.name), runs.mapIt(commandWindow(host, "1", it.flags, it.settings)))


func join(works: varargs[Work]): Work =
  ## Join work into one pool, in order that its programs then start in.
  for work in works:
    result.names.add work.names
    result.commands.add work.commands


proc runWork(work: Work) =
  ## Run all programs of work at once, and report every check that each runs.
  ##   Every failure is reported before exit rather than first one raising.
  ##     Run takes seconds, and knowing which three broke beats knowing that one did.
  let failed = runAtOnce(work)
  if failed.len > 0:
    raise newException(OSError,
      "Driven programs failed; got `" & $failed.len & "` -- `" & failed.join("`, `") & "`.")
  echo "\nEvery scripted run passed."


proc driven() =
  ## Drive desktop front-end through every scripted run.
  ##   Builds first, for reason `drive` does: checks against stale binary check build nobody
  ##   has.
  ##   Exit follows checks: non-zero where any failed, so one command is whole answer.
  ##   Fetches font faces first, for reason `drive` does.
  ##     Front-end draws in font faces this project ships.
  ##     Run against absent one checks nothing anybody would ship.
  assets()
  desktop()
  runWork(join(composeRuns(Host.Linux, is_full = true), composeRuns(Host.Linux, is_full = false)))


func directoryAlike(name: string): string = DIRECTORY_ALIKE / name
  ## Name directory that both sides log this walk into.


proc prepareWalks(host: Host, walks: openArray[WalkAlike]): Work =
  ## Lay out script of each walk, and compose page and window of host that walk it at its scale.
  ##   All walks run at once: both sides keep simulated clock, so no verdict moves with load.
  ##   Page borrows display too, since it draws its scene on driver of machine, as window does.
  ##   Browser takes scale as it starts, since page that is emulated at one is laid out otherwise.
  removeDir DIRECTORY_ALIKE
  for (name, scale, script) in walks:
    createDir directoryAlike(name) / "window"
    writeFile(directoryAlike(name) / "script.txt", script)
    result.names.add "page in walk `" & name & "`"
    result.commands.add(
      under("node", [BUILD / "drive" / "main.js", "alike", name, scale]).quoteShellCommand
    )
    result.names.add "--drive-alike in walk `" & name & "`"
    result.commands.add commandWindow(host, scale, [
      "--hidden", "--novsync", "--frames:" & $FRAMES_ALIKE,
      "--drive-alike:" & directoryAlike(name),
    ])


proc compareWalks(walks: openArray[WalkAlike]) =
  ## Compare what both front ends drew in each state; raise where reader would see difference.
  ##   Page and window are one product, so difference is fault of one of them (issue 1760).
  var count = 0
  for (name, scale, script) in walks:
    for (state, is_moving) in script.states:
      let findings = compareState(
        readFile(directoryAlike(name) / "page" / state & ".txt"),
        readFile(directoryAlike(name) / "window" / state & ".txt"), is_moving, script.wordsAlone,
      )
      echo (if findings.len == 0: "  ok   " else: " FAIL  "),
        "the window draws `", state, "` at scale ", scale, " as the page does -- ", findings.len,
        " differences"
      for finding in findings: echo "         ", finding
      count += findings.len
  # Hold pictures too, since log names no ring, curve, mark or letter, and no part of scene.
  let apart = runAtOnce((
    names: walks.mapIt("pictures of walk `" & it.name & "`"),
    commands: walks.mapIt(
      quoteShellCommand(["node", BUILD / "drive" / "main.js", "pictures", it.name, it.scale])
    ),
  ))
  if count > 0 or apart.len > 0:
    raise newException(OSError,
      "Page and window must look as one; got `" & $count & "` differences in what they log, and " &
      "pictures that part in `" & $apart.len & "` walks -- `" & apart.join("`, `") & "`. " &
      "Pictures of each state stand under `" & DIRECTORY_ALIKE & "`.")


func partsDrive(source: string): seq[string] =
  ## Read parts of page's drive from `PARTS_DRIVE` of its source, in order that they run in.
  const opening = "const PARTS_DRIVE = ["
  for line in source.splitLines:
    if line.startsWith(opening):
      return line[opening.len ..< line.find(']')].split(", ").mapIt(it.strip(chars = {'\''}))
  raise newException(ValueError, "Source of drive declares no `PARTS_DRIVE`.")


proc composePage(parts: openArray[string]): Work =
  ## Compose parts of page's drive that any other program can run beside.
  for part in parts:
    result.names.add "page, `" & part & "`"
    result.commands.add quoteShellCommand(["node", BUILD / "drive" / "main.js", part])


proc driveWindow(host: Host; beside = default(Work)) =
  ## Drive window of host through every scripted run and every walk, then compare it with page.
  ##   One pool holds them all, longest first, so that none is left to run alone at end:
  ##       work that runs beside them, runs over full scene, walks, and then every short run.
  runWork(join(
    beside,
    composeRuns(host, is_full = true),
    prepareWalks(host, WALKS_ALIKE),
    composeRuns(host, is_full = false),
  ))
  compareWalks(WALKS_ALIKE)


proc alikeAlone(walks: openArray[WalkAlike]) =
  ## Build both front ends, walk them and compare; for person at work on look of either.
  assets()
  web()
  browser()
  desktop()
  runWork(prepareWalks(Host.Linux, walks))
  compareWalks(walks)


proc wanderAlone(seed: string) =
  ## Walk both through script that chance wrote from seed; for person who seeks what no state holds.
  ##   No check runs it: each seed that shows fault gives state to `tools/alike.nim` instead.
  let count = if seed.len in 1..9 and seed.allCharsInSet(Digits): seed.parseInt else: 0
  if count == 0:
    raise newException(ValueError, "Seed must be whole number from 1; got `" & seed & "`.")
  alikeAlone([(name: "wander_" & seed, scale: "1", script: wander(count, STATES_WANDER))])


proc drive() =
  ## Drive assembled page through real events, and report every check it runs.
  ##   Builds page first: harness against stale page checks build nobody has.
  ##     `web` runs `types`, which type-checks this harness too.
  ##   Exit follows harness: non-zero where any check failed, so one command is whole answer.
  ##   Fetches font faces first, so subcommand satisfies its own precondition.
  ##     It does not assume someone ran `assets` by hand.
  ##   Cold checkout is where that assumption showed.
  ##     Runner builds every step and stops at embedding (repository issue 47).
  ##     That stop is one line to prevent.
  ##   `web` keeps refusing absent font face by name instead.
  ##     Caller reaching for it directly is asking to build page rather than to be given one.
  ##   Fetches browser for same reason it fetches font faces.
  ##     Harness drives Playwright's own pinned build by default.
  ##     Nothing else on machine installs it.
  ##   Costs nothing warm: `assets` skips every font face already carrying its pinned digest.
  ##     `browser` skips build already at pinned revision.
  ##   Drives desktop front-end too, and no longer conditionally.
  ##     Both front-ends draw same scene from same core.
  ##     Check that runs on one machine alone is check nobody runs.
  ##   `driven` alone drives desktop by itself.
  ##   Both walk one script of states too, and what they drew is compared (`tools/alike.nim`).
  ##     Shorter one follows at each other scale of screen. `alike` alone does all that by itself.
  ##   Harness also reads what page draws and declares, and control page `koch drive` writes.
  ##     It reads them into `build/font-faces/written.json`.
  ##     `koch drive` judges that file once this passes.
  ##     This judges no font face (`tools/drive/font_faces.ts`).
  ##   Skip is gone, and that is repository issue 91 ruled.
  ##     `0 finding(s)` over 156 checks and over 138 were two claims wearing one sentence.
  ##     Rule that check gives same verdict on same code forbids that.
  ##   Absent dependency now fails by name instead.
  ##     `desktop` fetches every one this project can fetch.
  ##     So failing means machine lacks what `system` declares.
  assets()
  web()
  stretched()
  browser()
  desktop()
  let parts = partsDrive(readFile(PATH_DRIVE_TS))
  driveWindow(Host.Linux, composePage(parts[0..^2]))
  # Checks that read real clock come last and alone: load of other programs would move them.
  run("node", [BUILD / "drive" / "main.js", parts[^1]])


proc clean() =
  ## Remove every product, leaving only what git holds.
  for directory in [BUILD, BINARIES, "nimcache"]:
    removeDir directory
    echo "Removed ", directory



#[ Window for Windows ]#

proc checkPrograms(packages: openArray[tuple[package, program, purpose: string]]) =
  ## Raise where machine lacks program or file of package, naming package that gives it.
  for (package, program, purpose) in packages:
    if findExe(program).len == 0 and not fileExists(program):
      raise newException(OSError,
        "`" & program & "` is missing, which must " & purpose & "; install package `" & package &
        "`.")


proc flagPathsCut(): string = "-ffile-prefix-map=" & getCurrentDir() & "=."
  ## Give flag that starts each path in program at project, so it names no folder of this machine.


proc sdl3Windows(): string =
  ## Build SDL3 for Windows as static library, unless prefix holds it, and give flags to link it.
  ##   Flags are those that SDL3 states of itself, since it calls libraries of Windows by dozen.
  ##   Prefix is told to `pkg-config`, since SDL3 states one that it was configured with.
  let
    prefix = getCurrentDir() / BUILD_WINDOWS / "sdl3"
    pkg_config = "PKG_CONFIG_LIBDIR=" & quoteShell(prefix / "lib" / "pkgconfig") &
        " pkg-config --define-variable=" & quoteShell("prefix=" & prefix) & " "
  if execCmdEx(pkg_config & "--modversion sdl3")[0].strip != VERSION_SDL3:
    fetchSdl3()
    let build = BUILD_WINDOWS / "sdl3-build"
    run("cmake", [
      "--fresh", "-S", DIRECTORY_SDL3, "-B", build, "-DCMAKE_BUILD_TYPE=Release",
      "-DCMAKE_TOOLCHAIN_FILE=" & getCurrentDir() / DIRECTORY_SDL3 / "build-scripts" /
          "cmake-toolchain-mingw64-x86_64.cmake",
      "-DCMAKE_C_FLAGS=" & flagPathsCut(),
      "-DSDL_SHARED=OFF", "-DSDL_STATIC=ON", "-DSDL_TEST_LIBRARY=OFF",
    ])
    run("cmake", ["--build", build, "-j", $countProcessors()])
    run("cmake", ["--install", build, "--prefix", prefix])
  let (flags, code) = execCmdEx(pkg_config & "--static --libs sdl3")
  if code != 0:
    raise newException(OSError, "SDL3 must stand in `" & prefix & "`; got `" & flags.strip & "`.")
  flags.strip


proc sourceBuilt(): string =
  ## Name commit that tree stands at, and say where tree holds more than it.
  let (commit, code) = execCmdEx("git rev-parse HEAD")
  if code != 0: raise newException(OSError, "Git must name the commit; got `" & commit & "`.")
  "https://github.com/mraxilus/delegations, commit " & commit.strip[0..8] &
      (if execCmdEx("git status --porcelain")[0].len > 0: ", changed since" else: "")


proc checkLicences() =
  ## Refuse part of SDL3 that holds licence of its own where `LICENCES_WINDOWS` names none.
  ##   So pin that moves brings its new part to person who builds, and not to one who gets zip.
  let folders = toSeq(walkDirRec(DIRECTORY_SDL3 / "src"))
    .foldersUnnamed(LICENCES_WINDOWS.mapIt(it[1]))
  doAssert folders.len == 0,
    "`LICENCES_WINDOWS` names no licence of `" & folders.join("`, `") & "`."


proc windows() =
  ## Compile window for Windows on this machine, and zip folder of it with font faces and licences.
  ##   Release, unlike `desktop`: this one ships, and Windows has no sampler that reads stack.
  ##     Release of Nim keeps each check of ranges and each assertion, and `danger` drops them.
  ##   Linked static, so folder holds no library: that of compiler, zlib and SDL3 are inside.
  ##   Stack is told, since program keeps its scene there; see `BYTES_STACK_WINDOWS`.
  ##   Program is not signed, which needs certificate that this project does not have.
  checkPrograms(PACKAGES_SYSTEM_WINDOWS.filterIt(it[1] != "wine"))
  assets()
  imgui()
  checkImgui()
  let
    folder = PATH_WINDOWS_BINARY.parentDir
    flags_sdl3 = sdl3Windows()
    version = versionPackage(readFile("pga_visualiser.nimble"))
  checkLicences()
  removeDir folder
  createDir folder / "fonts"
  run("nim", @[
    "cpp", "--hints:off", "-d:mingw", "-d:release", "-d:strip", "--app:gui",
    "-d:visualiser.directory_font_faces=fonts",
    "--passC:" & flagPathsCut(),
    "--passC:-I" & getCurrentDir() / BUILD_WINDOWS / "sdl3" / "include",
    "--passL:-static -Wl,--stack," & $BYTES_STACK_WINDOWS & " " & flags_sdl3,
    "--nimcache:" & BUILD_WINDOWS / "nimcache", "-o:" & PATH_WINDOWS_BINARY,
  ] & flagsSpeaking("windows") & PATH_DESKTOP_NIM)

  # Lay beside it what it reads, what person reads, and licence of each part.
  for font_face in @FONT_FACES_DESKTOP & FONT_FACE_UNPACKED[1]:
    copyFile(DIRECTORY_FONTS / font_face, folder / "fonts" / font_face)
  writeFile(folder / "README.txt", readme(version, sourceBuilt()))
  copyFile(PATH_LICENCE, folder / "LICENSE.md")
  createDir folder / "licences"
  let path_nim = findExe("nim").expandFilename.parentDir.parentDir / "copying.txt"
  for (part, path) in @LICENCES_WINDOWS & ("nim", path_nim):
    copyFile(path, folder / "licences" / part & ".txt")
  writeFile(folder / "licences" / "dear_imgui_font_faces.txt", licenceFaces(
    readFile(DIRECTORY_IMGUI / "imgui_draw.cpp"), readFile(DIRECTORY_IMGUI / "LICENSE.txt")
  ))

  # Zip by cmake, which this build needs anyway.
  let zip = "pga_visualiser_windows_" & version & ".zip"
  removeFile BUILD_WINDOWS / zip
  run("cmake", [
    "-E", "chdir", BUILD_WINDOWS,
    "cmake", "-E", "tar", "cf", zip, "--format=zip", folder.lastPathPart,
  ])
  echo "Wrote ", BUILD_WINDOWS / zip, "."
  writeFile(PATH_RUNS_WINDOWS, runsDriven().runsWindows.toLines)


proc prepareWine(scale: string) =
  ## Make system for Wine whose screen has this scale, unless its folder stands whole.
  ##   Last act leaves file that says so, since act before it can stop halfway.
  let path_whole = directoryWine(scale) / "whole.txt"
  if fileExists(path_whole): return
  let command = settingsWine(scale) & @["xvfb-run", "-a", "wine"]
  run("env", command & @["wineboot", "--init"])
  run("env", command & @[
    "reg", "add", "HKCU\\Control Panel\\Desktop", "/v", "LogPixels",
    "/t", "REG_DWORD", "/d", $densityScreen(scale), "/f",
  ])
  writeFile(path_whole, scale & "\n")


proc wine() =
  ## Build window for Windows, drive it under Wine, and compare it with page at each scale.
  ##   Same runs, script and comparison as `drive` asks of window for Linux.
  ##   Cost: no runner holds it, since its packages weigh more than all others that build needs.
  ##   Cost: Wine draws through Mesa of this machine, so graphics driver of Windows is untested.
  checkPrograms(PACKAGES_SYSTEM_WINDOWS)
  let folder_server = "/run/user/" & execCmdEx("id -u")[0].strip
  if not dirExists(folder_server):
    raise newException(OSError,
      "Folder `" & folder_server & "` is missing, where Wine of Ubuntu keeps its server; make it " &
      "with `mkdir -p -m 700 " & folder_server & "`.")
  windows()
  web()
  browser()
  for (_, scale, _) in WALKS_ALIKE: prepareWine(scale)
  driveWindow(Host.Windows)



#[ Big-Endian Host ]#

const  #  Pin zlib of s390x, and name where big-endian products land.
  URL_ZLIB_BIG_ENDIAN = "https://ports.ubuntu.com/ubuntu-ports/pool/main/z/zlib/"
    ## Name pool of Ubuntu ports that carries zlib built for s390x.
  PACKAGES_ZLIB_BIG_ENDIAN = [
    ("zlib1g-dev_1.3.dfsg-3.1ubuntu2.3_s390x.deb",
      "30f56b104808839b435e777c9a0adccdbdbb8e6428dd28d84368ea08ac77c7d3"),
  ]
    ## Pin zlib C suite links on big-endian host, by file and SHA-256 that ports index gives.
    ##   Development package alone: it holds headers and `libz.a`, all static link reads.
    ##   Unpacked under `build/` and never installed, so apt adds no architecture to machine.
  PACKAGES_SYSTEM_BIG_ENDIAN = [
    ("dpkg", "dpkg-deb", "unpack zlib of s390x that suite links against"),
    ("gcc-s390x-linux-gnu", "s390x-linux-gnu-gcc", "cross-compile C suite for big-endian s390x"),
    ("qemu-user", "qemu-s390x", "run that suite on big-endian host it emulates"),
  ]
    ## List system packages `endian` alone needs, with program each gives and what for.
    ##   Kept out of `PACKAGES_SYSTEM`, so CI installs no cross compiler that no runner runs.
  BUILD_BIG_ENDIAN = BUILD / "big_endian"  ## Name directory big-endian products land in.


proc endian() =
  ## Run C suite on big-endian host: cross-compile it for s390x, then run it under QEMU.
  ##   Scene file is little-endian by rule, so only big-endian host reaches its byte swap.
  ##     PNG and GIF encoders write fixed byte orders too, and whole suite holds them alike.
  ##   Target is `s390x`: Ubuntu carries cross compiler and QEMU for it, and it is big-endian.
  ##   Linked static, so QEMU needs no loader and no library of s390x beside binary.
  ##   Fetches zlib itself, not through shared store.
  ##     Store serves rows of `curator/overseer/src/assets.nim` alone, which no contributor writes.
  ##     Cost: second fetch path, which checks its own pins.
  ##   Cost: measured once, 2026-12-10, on 4-core Intel Xeon at 2.10 GHz.
  ##     Compile 36 s, then 2 min 45 s under QEMU 8.2.2.
  ##   Cost: `drive` does not run it, so no runner holds it (`PROVENANCE.md`, Known limitations).
  checkPrograms(PACKAGES_SYSTEM_BIG_ENDIAN)
  let root = BUILD_BIG_ENDIAN / "root"
  createDir root

  # Fetch each package once, and refuse any byte its pin does not name.
  for (name, digest_pinned) in PACKAGES_ZLIB_BIG_ENDIAN:
    fetch(URL_ZLIB_BIG_ENDIAN & name, BUILD_BIG_ENDIAN / name, digest_pinned)
    run("dpkg-deb", ["-x", BUILD_BIG_ENDIAN / name, root])

  # Cross-compile whole C suite for s390x, against zlib just unpacked.
  run("nim", [
    "c", "--hints:off", "-d:testing", "--cpu:s390x", "--os:linux",
    "--gcc.exe:s390x-linux-gnu-gcc", "--gcc.linkerexe:s390x-linux-gnu-gcc", "--passL:-static",
    "--passC:-I" & root / "usr" / "include",
    "--passL:-L" & root / "usr" / "lib" / "s390x-linux-gnu",
    "--nimcache:" & BUILD_BIG_ENDIAN / "nimcache", "-o:" & BUILD_BIG_ENDIAN / "test_4d",
    "tests" / "test_4d.nim",
  ])

  # Run suite on big-endian host; `run` raises where any test fails.
  run("qemu-s390x", [BUILD_BIG_ENDIAN / "test_4d"])



#[ Library Head ]#

proc git(arguments: openArray[string]): (string, int) =
  ## Run git in library checkout; what it prints, and its exit code.
  execCmdEx(
    "git -C " & quoteShell(DIRECTORY_REPLICATIONS) & " " &
        arguments.mapIt(quoteShell(it)).join(" ")
  )


proc lineGit(arguments: openArray[string], ending = ""): string =
  ## Read last line git prints in library checkout that ends with `ending`.
  ##   Empty where none does, or where git fails.
  ##   Last rather than first: git prints notices, as of redirect, ahead of what it read.
  let (output, code) = git(arguments)
  if code != 0: return ""
  for line in output.splitLines:
    if line.strip.len > 0 and line.strip.endsWith(ending): result = line.strip


proc head() =
  ## Hold library's pin to head of its repository, by tree of library's directory.
  ##   Raises on finding, so subcommand exits 1 and `head.yml` posts what it says.
  ##   Reads network: `ls-remote` names head, and `fetch` brings head's tree only where head is
  ##   not pin. Checkout is Atlas's own at pin, which `koch head` restores before subcommand runs.
  let
    pin = commitPinned(readFile(PATH_LOCK))
    tree_pin = lineGit(["rev-parse", pin & ":" & PATH_LIBRARY])
    commit_head = lineGit(["ls-remote", "origin", "HEAD"], ending = "\tHEAD").split('\t')[0]
    is_fetched = commit_head.len > 0 and commit_head != pin and
        git(["fetch", "--quiet", "origin", "HEAD"])[1] == 0
    tree_head =
      if commit_head.len > 0 and commit_head == pin: tree_pin
      elif is_fetched: lineGit(["rev-parse", "FETCH_HEAD:" & PATH_LIBRARY])
      else: ""
    finding = findingHead(pin, tree_pin, commit_head, tree_head)
  if finding.len > 0: raise newException(OSError, finding)
  echo "Library at pin `", pin, "` is library at head `", commit_head, "`."



#[ Entry Point ]#

proc main(): int =
  ## Run subcommand named on command line; exit code, 2 on usage error and 1 on failure.
  if paramCount() == 0 or paramCount() != (if paramStr(1) == "wander": 2 else: 1):
    stderr.write USAGE
    return 2
  try:
    case paramStr(1)
    of "declare": declare()
    of "types": types()
    of "web": web()
    of "stretched": stretched()
    of "mockup": mockup()
    of "drive": drive()
    of "desktop": desktop()
    of "driven": driven()
    of "windows": windows()
    of "wine": wine()
    of "alike": alikeAlone(WALKS_ALIKE)
    of "wander": wanderAlone(paramStr(2))
    of "assets": assets()
    of "head": head()
    of "system": system()
    of "endian": endian()
    of "clean": clean()
    of "system-windows": systemWindows()
    else:
      stderr.write USAGE
      return 2
  except CatchableError as e:
    stderr.write e.msg & "\n"
    return 1
  0


when isMainModule:
  quit main()
