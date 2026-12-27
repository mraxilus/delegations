## Build browser page of this project: `nim r tools/build.nim <command>`.
##   Repository drives tests through koch, which holds no verb for assembling page.
##     So project carries its own compiled driver.
##     See CONTRIBUTOR.md, "Directories inside your project are yours".
##   Translation of retired `build_browser.sh`, step for step.
##   Rejected:
##     Shell script, which no checker reads.
##     Nimble task, which puts logic in compiler's virtual machine.
##     Extending koch, since verbs of one project belong to that project.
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
##   | desktop   | fetch SDL3 and Dear ImGui, compile desktop front-end into `binaries/`  |
##   | driven    | build desktop front-end, drive it through every scripted run, report   |
##   | assets    | fetch vendored font faces page embeds, and verify each against its pin |
##   | head      | hold library's pin to head of its repository; finding where head moved |
##   | system    | print system packages build needs, one per line, for caller to install |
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
##   Cost: driver runs from project directory, since every path here is relative to it.
##   Cost: `web` needs node and npm alongside Nim.
##   Cost: `assets` and `browser`, and `drive` through both, need network on cold tree.
##     Warm tree needs none.
##   Cost: `assets` and `web` need `sha256sum`, for reason `digestOf` gives.
##   Cost: `endian` needs network on cold tree, and cross compiler and QEMU that `system` names.
##   Cost: `desktop` needs system libraries `PACKAGES_SYSTEM` names, and network on cold tree.
##     It fetches SDL3 and Dear ImGui itself, and refuses to build against wrong version of either.
##   Cost: `driven` needs display; it borrows Xvfb where environment names none.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strutils, tables]

# Catalogue and bridge read as text, never imported.
#   Type check runs this driver on koch's compiler, which must compile no project code (#385).
#   Suite holds both readings.
import ./[alike, catalogue, declarations, front_ends, head, literals, sdl3, stretch, woff2]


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
    ## Name repository's own driver, which `assets` asks for font faces through.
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
  PATH_TSCONFIG_DRIVE = "tsconfig.drive.json"
    ## Name harness's own type-checker configuration, targeting node not browser.
    ##   Reads declarations of panel's measure, which `PATH_TSCONFIG_MOCKUP` emits.
  PATH_TSCONFIG_MOCKUP = "tsconfig.mockup.json"
    ## Name comparison panel's type-checker configuration: page's scripts and panel, as one program.
    ##   Emits under `build/panel/`, so its run never writes scripts reader's page carries.
    ##   Emits declarations too, so harness checks its calls of panel's measure against them.
  DRIVES = [
    "keys", "sky", "undo", "select", "drag", "search", "menu", "font-faces", "edit", "wheel",
    "escape", "chords", "bulk", "fields", "hover", "diagnostics", "load", "picks",
    "acts", "turn",
  ]
    ## List scripted runs entry point carries, each reporting checks of its own.
    ##   Help's runs are not here: one per tab, and tabs are read from binary.
    ##     Tabs are not listed again, so `help.HelpPath` stays their one home (Article I.4).
  DIRECTORY_ALIKE = BUILD / "alike"
    ## Name directory that both front ends log scripts of states into, by scale of screen and side.
  FRAMES_ALIKE = 40000  ## Bound window's walk of one, which ends by itself once script does.
  PATH_DESKTOP_NIM = "src" / "desktop" / "main.nim"
    ## Name desktop entry point `desktop` compiles, which shows one piece of text: window's caption.
  PATH_DESKTOP_BINARY = BINARIES / "pga_visualiser"
    ## Name desktop binary that verb writes; never committed, since `.gitignore` covers `binaries/`.
  ENV_FONT = "PGA_FONT"
    ## Name environment variable overriding font face front-end sets its interface in.
    ##   Declared by `src/desktop/main.nim`, which says what all four are for.
    ##   Named again here rather than imported, since driver compiles no project code.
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
  MARKER_GATE = "// Not Nim because generated from Nim: declarations of bridge's exports,\n" &
      "//   derived so no second copy of signature can drift from it (Article II.9).\n"
    ## Spell header derived declarations carry, since `.ts` is gated kind.
  RECORDS = ["OperationResult", "DragResult", "FrameData", "FrameKept", "FrameSlowest",
    "FramesShared"]
    ## List object types crossing boundary, whose fields page reads by name.
  SCRIPTS = [
    "dom", "gl", "state", "download", "drawer", "keyboard", "view_section",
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
    ("curl", "fetch font faces asked of shared store, one level down through `koch fetch-assets`"),
    ("coreutils", "`base64` inlining those font faces, and `sha256sum` store checks them with"),
    ("nodejs", "run type-checker `types` drives and harness `drive` runs"),
    ("libbrotli1", "decode `woff2` font face page ships, for window and for `koch drive`"),
    ("git", "clone Dear ImGui and SDL3, read commits `desktop` holds them at, and library head"),
    ("cmake", "build SDL3 from source, since no package of it exists on Ubuntu 24.04"),
    ("pkg-config", "read version of that SDL3, which `desktop` checks before compiling"),
    ("libx11-dev", "X11 headers SDL3 builds its video backend from; window is X11 one"),
    ("libxext-dev", "X extensions that backend also needs, and without which build refuses"),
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
    ##     See `FONT_FACES`, `COMMIT_IMGUI` and `COMMIT_SDL3`.
    ##     That is what keeps unpinned download out of merge process.
    ##   Dear ImGui and SDL3 are absent deliberately: neither arrives as package.
    ##     Dear ImGui is compiled from source into binary.
    ##     Ubuntu 24.04 carries no `libsdl3-dev` at all -- only SDL2.
    ##     So SDL3 is built and installed from source too.
    ##   Both are pinned to commit rather than to package manager.
    ##     See `COMMIT_IMGUI` and `COMMIT_SDL3`.
  USAGE = "Usage: nim r tools/build.nim " &
      "<declare|types|web|stretched|mockup|drive|desktop|driven|alike|assets|head|system|" &
      "endian|clean>\n"
    ## Hold text printed on usage error.


proc run(command: string, arguments: openArray[string]) =
  ## Run command with arguments from project directory; raise on non-zero exit.
  let
    process = startProcess(command, args = arguments, options = {poUsePath, poParentStreams})
    code = process.waitForExit
  process.close
  if code != 0:
    raise newException(OSError, command & " failed; got exit `" & $code & "`.")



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
    MARKER_GATE &
    "//   Regenerate with `nim r tools/build.nim declare`; never edit by hand.\n\n" &
    enums & "\n" & records.join("\n") & "\n" & declarations.join("\n") & "\n",
  )
  writeFile(
    PATH_DECLARATIONS_MOCKUP,
    MARKER_GATE &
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


proc fontFacesFromStore(names: openArray[string]): seq[string] =
  ## Ask `koch fetch-assets` for each font face named, and read back path it holds in shared store.
  ##   Repository's verb is `fetch-assets` and this project's own verb below is `assets`.
  ##     They are different drivers, and one asks other.
  ##   Store serves any file fetched at build time, of which font faces are only instances today.
  ##   Store is repository's (`curator/overseer/src/assets.nim`), keyed by digest.
  ##     Verb fetches what is missing and refuses bytes no row declares.
  ##     So verifying here as well would be checking answer against question it was derived from.
  ##   Paths come back one per line in order asked, and count is asserted rather than trusted.
  ##     Verb prints nothing for font face it could not serve.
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
  ##     This verb is how contributor gets them (CONTRIBUTOR.md, "Pages and assets").
  ##   Fetching and checking is `koch fetch-assets`, not this.
  ##     Digest belongs to repository, since two projects draw same files.
  ##     This verb names which font faces, not what bytes they are (repository issues 116 and 124).
  ##   Copied rather than read from store where they sit.
  ##     Desktop binary finds its font faces beside itself.
  ##     Page's build reads them from one directory whether store is warm or cold.
  ##   Font face already identical to its store entry is left alone.
  ##     So verb stays idempotent and second run copies nothing.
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
  ##   Verb fetches what it compiles rather than asking caller to.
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
  ##     Verb fetching what it compiles is same rule `assets` follows for font faces.
  ##   Installs into tree rather than over `/usr/local`.
  ##     Build needing root is build CI cannot run unattended without granting it.
  ##     Prefix under `build/` is removed by `clean` like any other product.
  ##     Cost is `-rpath` below, since loader would not find library there otherwise.
  ##   `--depth 1` is safe here where it is not for Dear ImGui.
  ##     Commit pinned is one tag names, which is exactly what shallow clone fetches.
  ##     Dear ImGui's sits behind branch head, where no shallow clone reaches it.
  ##   Costs nothing warm: already-built prefix reports pinned version, holds OpenGL by copy of
  ##       its build config, and is left alone.
  let
    is_built_here = dirExists(DIRECTORY_SDL3_PREFIX / "lib")
    config_kept =
      if fileExists(PATH_SDL3_CONFIG_KEPT): readFile(PATH_SDL3_CONFIG_KEPT)
      else: ""
  if isKept(versionSdl3(), VERSION_SDL3, is_built_here, config_kept):
    echo "Kept SDL3 ", VERSION_SDL3, ", already reported by pkg-config"
    return
  if not dirExists(DIRECTORY_SDL3):
    run(
      "git",
      [
        "clone", "--depth", "1", "--branch", "release-" & VERSION_SDL3, URL_SDL3, DIRECTORY_SDL3,
      ],
    )
  # Held before cmake rather than after: build is minutes.
  #   Sources this refuses are sources none of those minutes should be spent on.
  checkCommit(DIRECTORY_SDL3, COMMIT_SDL3, "SDL3")
  # Configured fresh, since cmake keeps each probe that failed after its header arrives.
  #   Flag needs cmake 3.24, and Ubuntu 24.04 carries 3.28.
  run(
    "cmake",
    [
      "--fresh", "-S", DIRECTORY_SDL3, "-B", DIRECTORY_SDL3_BUILD, "-DCMAKE_BUILD_TYPE=Release",
    ],
  )
  # Refused before build and install, so nothing without OpenGL reaches prefix.
  let finding = findingOpengl(readFile(PATH_SDL3_CONFIG))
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
  ##     This driver owns every compiler invocation.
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
  ##   No `-d:release`, unlike `web`: this binary is driven and read rather than shipped.
  ##     Every check it carries is `--drive-*` run reporting through assertions release removes.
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
  arguments.add PATH_DESKTOP_NIM
  run("nim", arguments)
  echo "Wrote ", PATH_DESKTOP_BINARY, "."


proc under(program: string; flags: openArray[string]): (string, seq[string]) =
  ## Name command and arguments that run program, borrowing display where none is set.
  ##   Checks are headless by nature, and machine running them may have no screen at all.
  ##   `xvfb-run -a` picks free display number rather than colliding with one in use.
  if getEnv("DISPLAY").len > 0: (program, @flags)
  else: ("xvfb-run", @["-a", program] & @flags)


proc reported(flags: openArray[string]): bool =
  ## Run desktop binary with flags, streaming what it says; report whether it passed.
  ##   Does not raise on failure, unlike `run`.
  ##     Caller drives every scripted run and reports all of them.
  ##     First failure must not hide rest.
  ##   Holds scale of screen at 1, so verdict is same on machine whose own screen is denser.
  putEnv(ENV_SCALE, "1")
  defer: delEnv(ENV_SCALE)
  let
    (command, arguments) = under(PATH_DESKTOP_BINARY, flags)
    process = startProcess(command, args = arguments, options = {poUsePath, poParentStreams})
    code = process.waitForExit
  process.close
  code == 0


proc tabsHelp(): seq[string] =
  ## Ask binary which help tabs it has, one per line.
  let
    (command, arguments) = under(PATH_DESKTOP_BINARY, ["--help-tabs"])
    (written, code) = execCmdEx(command & " " & arguments.quoteShellCommand)
  if code != 0:
    raise newException(OSError, "Cannot read help tabs; got exit `" & $code & "`.")
  for line in written.splitLines:
    if line.strip.len > 0: result.add line.strip


proc driven() =
  ## Drive desktop front-end through every scripted run, and report every check each runs.
  ##   Builds first, for reason `drive` does: checks against stale binary check build nobody
  ##   has.
  ##   Runs every scripted mode rather than one, since each drives different wiring.
  ##     No caller should have to know list.
  ##   Help is driven once per tab binary reports.
  ##   Exit follows checks: non-zero where any failed, so one command is whole answer.
  ##   Every failure is reported before exit rather than first one raising.
  ##     Run takes seconds, and knowing which three broke beats knowing that one did.
  ##   Fetches font faces first, for reason `drive` does.
  ##     Front-end draws in font faces this project ships.
  ##     Run against absent one checks nothing anybody would ship.
  assets()
  desktop()
  var failed: seq[string]
  for drive in DRIVES:
    echo "== --drive-", drive
    if not reported(["--hidden", "--drive-" & drive]): failed.add "drive-" & drive
  # Fingers make twelve gestures, and view eases to rest after each.
  echo "== --drive-touch"
  if not reported(["--hidden", "--drive-touch", "--frames:1100"]): failed.add "drive-touch"
  for tab in tabsHelp():
    echo "== --drive-help:", tab
    if not reported(["--hidden", "--drive-help:" & tab]): failed.add "drive-help:" & tab
  # Scene at capacity, driven once, since panel's own layout is what fills first.
  #   `--fill` tops scene up before first frame, so list is longest this build can hold.
  #     So verdict about what fits under it has run to fire in.
  #   Keys drive is carrier: it asks nothing of list.
  #     So anything it reports about one is layout's doing rather than its.
  echo "== --drive-keys, with the scene filled to capacity"
  if not reported(["--hidden", "--fill", "--drive-keys"]): failed.add "drive-keys filled"
  # List itself is driven there too, since rows left out are its whole question.
  echo "== --drive-list, with the scene filled to capacity"
  if not reported(["--hidden", "--fill", "--drive-list", "--frames:690"]):
    failed.add "drive-list filled"

  # Asked for row stands thousands down list there, and full scene has no room for one more.
  for flag in ["--drive-reveal", "--drive-reveal:diagnostics"]:
    echo "== ", flag, ", with the scene filled to capacity"
    if not reported(["--hidden", "--fill", flag, "--frames:700"]): failed.add flag & " filled"

  # Machine carrying no font face, driven once, since that is machine this had never been run on.
  #   `PGA_FONT` names path no machine has rather than one this machine happens to lack.
  #     So run asks same question everywhere.
  #   Interface font face alone is hidden: it is one Dear ImGui asserted on.
  #     Other three are reached through same code.
  echo "== --drive-keys, with no font face to load"
  putEnv(ENV_FONT, PATH_FONT_ABSENT)
  if not reported(["--hidden", "--drive-keys"]): failed.add "drive-keys without font face"
  delEnv(ENV_FONT)
  if failed.len > 0:
    raise newException(OSError,
      "Driven runs failed; got `" & $failed.len & "` -- `" & failed.join(", ") & "`.")
  echo "\nEvery scripted run passed."


func directoryAlike(scale: string): string = DIRECTORY_ALIKE / scale
  ## Name directory that both sides log one walk at this scale of screen into.


proc walkWindow(): bool =
  ## Walk whole script of states in window, logging each text and box; report whether run passed.
  echo "== --drive-alike"
  reported([
    "--hidden", "--novsync", "--frames:" & $FRAMES_ALIKE, "--drive-alike:" & directoryAlike("1")
  ])


proc walkPage() =
  ## Walk it on page, logging each text and box; raise where it finds no control.
  ##   Borrows display: page draws its scene on driver of machine there, as window does.
  let (command, arguments) = under("node", [BUILD / "drive" / "main.js", "alike"])
  run(command, arguments)


proc walkScaled() =
  ## Walk shorter script at each other scale of screen, both sides at once; raise where one fails.
  ##   Both keep simulated clock, so neither verdict moves with load of machine.
  ##   Browser takes scale as it starts, since page that is emulated at one is laid out otherwise.
  var walks: seq[string]
  for scale in SCALES_SCREEN:
    let
      (command_page, arguments_page) = under("node", [BUILD / "drive" / "main.js", "alike", scale])
      (command_window, arguments_window) = under(PATH_DESKTOP_BINARY, [
        "--hidden", "--novsync", "--frames:" & $FRAMES_ALIKE,
        "--drive-alike:" & directoryAlike(scale),
      ])
    walks.add quoteShellCommand(command_page & arguments_page)
    walks.add quoteShellCommand(
      @["env", ENV_SCALE & "=" & scale, command_window] & arguments_window
    )
  echo "== --drive-alike at scales ", SCALES_SCREEN.join(", ")
  let code = execProcesses(walks, {poStdErrToStdOut, poUsePath, poParentStreams}, n = walks.len)
  if code != 0:
    raise newException(OSError, "Walk at another scale failed; got exit `" & $code & "`.")


proc walkReady() =
  ## Lay each script where both walks read it, and drop logs of last ones.
  removeDir DIRECTORY_ALIKE
  for (scale, script) in @[("1", SCRIPT_ALIKE)] & SCALES_SCREEN.mapIt((it, SCRIPT_SCALED)):
    createDir directoryAlike(scale) / "window"
    writeFile(directoryAlike(scale) / "script.txt", script)


proc compareAlike(scale, script: string) =
  ## Compare what both front ends drew in each state; raise where reader would see difference.
  ##   Page and window are one product, so difference is fault of one of them (issue 1760).
  var count = 0
  for (state, is_moving) in script.states:
    let findings = compareState(
      readFile(directoryAlike(scale) / "page" / state & ".txt"),
      readFile(directoryAlike(scale) / "window" / state & ".txt"), is_moving, script.wordsAlone,
    )
    echo (if findings.len == 0: "  ok   " else: " FAIL  "),
      "the window draws `", state, "` at scale ", scale, " as the page does -- ", findings.len,
      " differences"
    for finding in findings: echo "         ", finding
    count += findings.len
  # Hold pictures too, since log names no ring, curve, mark or letter, and no part of scene.
  let is_drawn_alike = execCmd(
    quoteShellCommand(["node", BUILD / "drive" / "main.js", "pictures", scale])
  ) == 0
  if count > 0 or not is_drawn_alike:
    raise newException(OSError,
      "Page and window must look as one; got `" & $count & "` differences in what they log, and " &
      "pictures alike `" & $is_drawn_alike & "`. Pictures of each state stand under `" &
      directoryAlike(scale) & "`.")


proc walkAlike() =
  ## Walk both front ends through each script, and compare them.
  walkReady()
  walkPage()
  if not walkWindow(): raise newException(OSError, "Window's walk of the script failed.")
  compareAlike("1", SCRIPT_ALIKE)
  walkScaled()
  for scale in SCALES_SCREEN: compareAlike(scale, SCRIPT_SCALED)


proc alikeAlone() =
  ## Build both front ends, walk them and compare; for person at work on look of either.
  assets()
  web()
  browser()
  desktop()
  walkAlike()


proc drive() =
  ## Drive assembled page through real events, and report every check it runs.
  ##   Builds page first: harness against stale page checks build nobody has.
  ##     `web` runs `types`, which type-checks this harness too.
  ##   Exit follows harness: non-zero where any check failed, so one command is whole answer.
  ##   Fetches font faces first, so verb satisfies its own precondition.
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
  ##   Both then walk one script of states, and what they drew is compared (`tools/alike.nim`).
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
  run("node", [BUILD / "drive" / "main.js"])
  driven()
  walkAlike()

proc clean() =
  ## Remove every product, leaving only what git holds.
  for directory in [BUILD, BINARIES, "nimcache"]:
    removeDir directory
    echo "Removed ", directory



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


proc digest(path: string): string =
  ## Read SHA-256 of file, as `sha256sum` prints it; empty where file is absent or unread.
  if not fileExists(path): return ""
  let (output, code) = execCmdEx("sha256sum " & quoteShell(path))
  if code != 0: return ""
  output.split(' ')[0]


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
  let root = BUILD_BIG_ENDIAN / "root"
  createDir root

  # Name each program missing, and package that gives it, before any fetch.
  for (package, program, _) in PACKAGES_SYSTEM_BIG_ENDIAN:
    if findExe(program).len == 0:
      raise newException(
        OSError, "Program `" & program & "` is missing; install package `" & package & "`."
      )

  # Fetch each package once, and refuse any byte its pin does not name.
  for (name, digest_pinned) in PACKAGES_ZLIB_BIG_ENDIAN:
    let path = BUILD_BIG_ENDIAN / name
    if digest(path) != digest_pinned:
      run("curl", [
        "--fail", "--silent", "--show-error", "--output", path, URL_ZLIB_BIG_ENDIAN & name,
      ])
    if digest(path) != digest_pinned:
      raise newException(
        OSError,
        "Package `" & name & "` is not what its pin names; got `" & digest(path) & "`.",
      )
    run("dpkg-deb", ["-x", path, root])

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
  ##   Raises on finding, so verb exits 1 and `head.yml` posts what it says.
  ##   Reads network: `ls-remote` names head, and `fetch` brings head's tree only where head is
  ##   not pin. Checkout is Atlas's own at pin, which `koch head` restores before verb runs.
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
  ## Run verb named on command line; exit code, 2 on usage error and 1 on failure.
  if paramCount() != 1:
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
    of "alike": alikeAlone()
    of "assets": assets()
    of "head": head()
    of "system": system()
    of "endian": endian()
    of "clean": clean()
    else:
      stderr.write USAGE
      return 2
  except CatchableError as e:
    stderr.write e.msg & "\n"
    return 1
  0


when isMainModule:
  quit main()
