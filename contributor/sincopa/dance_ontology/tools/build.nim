## Build every page and script of this project: `nim r tools/build.nim <command>`.
##   Repository drives tests through koch, which holds no verb for this project's pages.
##     So project carries its own compiled driver, same pattern one level down (Article IX.6).
##   Rejected: make (its recipe tabs), and nimble tasks (compiler VM, second runner).
##   Rejected: extending koch, since verbs of one project do not belong to every project.
##
##   |-----------|-----------------------------------------------------------------------|
##   | Command   | Effect                                                                |
##   |-----------|-----------------------------------------------------------------------|
##   | pages     | fetch font faces, copy Explorer's shell, compile its script and fold  |
##   |           | it into one self-contained file, build Reference, then rig viewer,    |
##   |           | then recorder, which person opens from disk, and page of app          |
##   | assets    | fetch font faces pages embed from repository store into build/fonts   |
##   | types     | type-check harness `tools/drive/`, and emit it into build/drive       |
##   | kotlin    | compile Kotlin of app of phone against library of Android             |
##   | app       | make whole app of phone, signed: `tools/android.nim` says what        |
##   |           | person has to bring                                                   |
##   | drive     | build every page, then read each as publish host serves it, and       |
##   |           | control page koch drive writes, into build/font-faces/written.json;   |
##   |           | hold costs and keyboard focus of Explorer to clicks and keys, and     |
##   |           | recorder and page of app to bands that stand in for real ones         |
##   | snapshots | rewrite design/snapshots_review.json from page just built: run when   |
##   |           | Architect rules on cards, never to quiet check that says one moved    |
##   | confirmed | rewrite design/snapshots_confirmed.json from page just built: run when|
##   |           | Architect confirms stills, never to quiet check that says one moved   |
##   | watched   | rewrite design/snapshots_watched.json from design/rig.json: run in    |
##   |           | pull request that moves still C card shows, never to quiet watch      |
##   | modelled  | rewrite design/modelled.json: which Reference cards simulation        |
##   |           | reaches, stamped, and only where stamp changed                        |
##   | rig       | rewrite design/rig.json: sweeps rig viewer plays, and every still,    |
##   |           | stamped, and only where stamp changed                                 |
##   | record    | rig, modelled, verdicts and answers in one queue, slowest job first,  |
##   |           | each question asked once, each result kept as it comes, so run        |
##   |           | stopped part way goes on where it stopped                             |
##   | verdicts  | instrument run, not build: answers land in simulation/verdicts.md     |
##   | answers   | rewrite simulation/answers.json: where couple stand for rig's laws,   |
##   |           | stamped                                                               |
##   | floors    | instrument run, not build: how far plan carries each rig sweep at its |
##   |           | band, printed as rows of floors law of planned sweep reads            |
##   | states    | instrument run, not build: verdict of couple model on each state      |
##   | rises     | instrument run, not build: how couple changes height, going on from   |
##   |           | where last run stopped, some 30 min                                   |
##   | passages  | instrument run, not build: half turns and changes of height, joined   |
##   |           | at one pose of each state for page to play                            |
##   | boards    | program of band as sketch that Arduino IDE opens and loads on board,  |
##   |           | one for each board, into build/boards                                 |
##   | programs  | program of Nano that cable loads and app carries, by tools of Arduino |
##   | engine    | clone engine at its pinned commit, archive it into one library        |
##   | shot      | screenshot helper, for node and Playwright                            |
##   | system    | print every system package runner installs, one to line               |
##   | clean     | remove binaries, build, nimcache, testresults and testament binaries  |
##   |-----------|-----------------------------------------------------------------------|
##   Tool binaries land in `binaries/`, and pages under `build/`; root `.gitignore` covers both
##       at any depth.
##   Exit: 0 done, 1 command failed, 2 usage error.
##
##   Font faces are fetched by repository's shared store rather than by this driver.
##     Two projects pinned four of same files byte for byte before it existed
##         (repository issue 116).
##     Store holds digest and address.
##     This project holds which font faces it draws with, in `design/font_faces.nim`.
##     So `assets` names files and koch answers with their paths.
##   Cost: driver runs from project directory, since every path here is relative to it.
##   Cost: `assets` shells out to koch, so it needs repository above project, not project alone.
##     Routine `root` says how that is found and why.
##   Cost: `shot` needs node for its output to run; build itself needs only Nim.
##   Cost: `types` and `drive` need node and npm.
##     Verb `drive` needs Chromium too, which it fetches through Playwright.
##       It fetches none where `DANCE_CHROMIUM` names one.
##   Cost: `types` compiles this driver, and so project code it imports, on koch's compiler.
##     Routine `runJobsType` of `curator/overseer/src/plan.nim` does that compile.
##     So both pins must build them; both are 2.4.0.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, json, os, osproc, strutils]

import ../design/[font_faces, reference_page, render, rig_recording, watch]


type  #  Define packages and clones build needs present.
  Package = object  ## Define one system package build needs present before it runs.
    name {.requiresInit.}: string
    should_install {.requiresInit.}: bool  ## Say whether runner installs it.
    purpose {.requiresInit.}: string  ## Say what build needs it for.

  Clone = object  ## Define one source clone no package manager carries, pinned by its commit.
    name {.requiresInit.}: string  ## Name directory clone lands in, under `dependencies/`.
    url {.requiresInit.}: string
    commit {.requiresInit.}: string
    reason {.requiresInit.}: string  ## Say why project depends on it.
    licence {.requiresInit.}: string

const  #  Locate and set up build: directories, options, usage, packages, clones, paths.
  BUILD = "build"  ## Name directory every page and script lands in.
  BINARIES = "binaries"  ## Name directory tool binaries land in.
  DANGER = @["-d:danger", "--hints:off"]  ## Set options of runs whose speed is point, i.e. sweeps.
  RELEASE = @["-d:release", "--hints:off"]  ## Set options of browser scripts shipped with pages.
  QUIET = @["--hints:off"]  ## Set options of runs whose output is their product.
  DIRECTORY_FONTS = BUILD / "fonts"
    ## Name directory font faces land in.
    ##   Never committed: font faces are unregistered kind.
    ##     So lock is committed and checkout is not, as Atlas does for packages.
  USAGE = "Usage: nim r tools/build.nim " &
      "<pages|assets|types|kotlin|app|drive|snapshots|confirmed|watched|modelled|rig|record|" &
      "verdicts|answers|floors|states|rises|passages|boards|programs|engine|shot|system|clean>\n"
    ## Hold text printed on usage error.
    ##   Verbs stand here as well as in dispatch.
    ##     Koch reads dispatch's quoted labels for verbs this project carries.
    ##       That is `verbsDispatch` of `curator/overseer/src/checker.nim`.
    ##     So no enum of verbs can stand in for them.
    ##   No test trips on verb one list misses: koch's parser is in package nimble file lacks.
  SYSTEM = [
    Package(
      name: "git",
      should_install: true,
      purpose: "clone engine's source at its pinned commit; `engine` shells out to it",
    ),
    Package(
      name: "binutils",
      should_install: true,
      purpose: "archive engine's objects into one library; `engine` runs `ar`",
    ),
    Package(
      name: "nodejs",
      should_install: true,
      purpose: "run type-checker `types` drives and harness `drive` runs",
    ),
    Package(
      name: "libbrotli1",
      should_install: true,
      purpose: "decode `woff2` font faces pages ship; `koch drive` reads their `cmap`",
    ),
    Package(
      name: "default-jre-headless",
      should_install: true,
      purpose: "run compiler of Kotlin, which `kotlin` calls",
    ),
    Package(
      name: "unzip",
      should_install: true,
      purpose: "open compiler of Kotlin and library of Android, which `kotlin` calls",
    ),
    Package(
      name: "chromium",
      should_install: false,
      purpose: "browser `shot` drives; helper takes its path from environment",
    ),
    Package(
      name: "ffmpeg",
      should_install: true,
      purpose: "decode films of recording for `tools/rooms.nim`, which `test_films` drives",
    ),
  ]
    ## List system packages this build needs present before it runs, with what each is for.
    ##   CONTRIBUTOR.md, "System dependencies", asks for this list as data.
    ##   Nim packages are in nimble file.
    ##     Type-checker and Playwright are node packages, pinned by `package-lock.json`.
    ##   No version is pinned and none is invented.
    ##     Package's version is whatever machine carries, which is honest limit, not omission.
    ##   `should_install` says whether runner installs it: it installs what `system` prints.
    ##     It opens nothing else.
    ##   `engine` needs first two and C compiler.
    ##     Nim brings C compiler already, so it is not named twice.
    ##     Each suite compiled to C builds engine.
    ##   `types` and `drive` need node.
    ##   `libbrotli1` serves `koch drive`, which reads `cmap` of each font face pages ship.
    ##     Commit Mono ships as `woff2`, whose tables are one Brotli stream.
    ##       CONTRIBUTOR.md, Pages and assets, gives this.
    ##   Chromium that `drive` renders with is Playwright's own.
    ##     Verb `drive` fetches it at revision lock pins, so runner installs no browser.
    ##   `chromium` here is `shot`'s, which person runs by hand.
    ##     Verb `shot` prints it where it builds.
    ##   `pages`, `snapshots`, `confirmed`, `watched` and `clean` need Nim alone.
    ##   `verdicts` compiles engine, as `rig`, `modelled`, `answers`, `record` and `floors` do.
    ##     So each needs what `engine` needs.
  SOURCES = [
    Clone(
      name: "box3d",
      url: "https://github.com/erincatto/box3d",
      commit: "47d7f7cc7e091142c08d11dc7d2e493c5d34f536",
      reason: "rigid body solver with contacts that slide; pose search this project had could " &
          "not wind chain past half turn without arms passing through each other",
      licence: "MIT",
    ),
  ]
    ## List source clones no package manager carries, each pinned by its commit.
    ##   Commit stands where checksum stands for fetched file (CONTRIBUTOR.md, "System
    ##       dependencies").
    ##   Never vendored: root `.gitignore` ignores `dependencies/`, and `engine` clones there.
  DIRECTORY_DEPENDENCIES = "dependencies"
    ## Name directory source clones land in. Never committed, as Atlas checkouts are not.
  LIBRARY_ENGINE = BINARIES / "libbox3d.a"
    ## Locate engine archived into one library, which `simulation/engine.nim` links.
  PATH_TSCONFIG = "tsconfig.json"  ## Locate type-checker configuration of harness.
  PATH_HARNESS = "tools" / "drive" / "main.ts"  ## Locate harness source, where its finding points.
  ENTRY_HARNESS = BUILD / "drive" / "main.js"  ## Name harness as `types` emits it, which node runs.
  BANDS = [
    ("Nano", "arduino:mbed_nano", @["Arduino_BMI270_BMM150.h", "ArduinoBLE.h", "PDM.h"]),
    ("Xiao", "Seeeduino:mbed", @["ArduinoBLE.h", "PDM.h", "Wire.h"]),
  ]
    ## List boards that band can be made of: name in `boards/band.nim`, core that Arduino builds it
    ##     with, and headers by which Arduino finds libraries that program needs.
  DIRECTORIES_PAGES = ["app", "design", "phone", "recorder"]
    ## List directories under `build/` that `pages` writes pages into, and dresses
    ##     and `drive` reads.
    ##   Named rather than walked from `build/`.
    ##     Suites write undressed pages under `build/suites/`.
    ##     Verb `drive` writes hosted copies under `build/hosted/`.
  BUILD_HOSTED = BUILD / "hosted"
    ## Name directory each page lands in as publish host serves it, for harness to render.
  DIRECTORY_FONT_FACES = BUILD / "font-faces"
    ## Name directory `koch drive` writes control page into, and reads `written.json` from.
    ##   Command `koch drive` writes `found.json` beside it.
    ##     Routine lives in `curator/overseer/src/font_stacks.nim`.
  PATH_CONTROL = DIRECTORY_FONT_FACES / "control.html"
    ## Locate control page `koch drive` writes before this verb; absent where verb runs alone on
    ##     fresh build.
  PATH_WRITTEN = DIRECTORY_FONT_FACES / "written.json"
    ## Locate what collector read on each page and on control page, for `koch drive` to resolve.
  DIRECTORY_RECORDER = BUILD / "recorder"
    ## Name directory of recorder: page, bands that stand in for drive, and what drive saved.
  DIRECTORY_PHONE = BUILD / "phone"
    ## Name directory of app of phone: its page, and core and bands that stand in for drive.
  FILES_ANDROID = @["kotlin-compiler-2.5.0.zip", "android-platform-35_r02.zip"]
    ## Name compiler of Kotlin and library of Android, as shared store does.
  RECORDINGS = [("drive.bands", 45, 1), ("drive_short.bands", 20, 2)]
    ## List recordings that page saved under drive, for `tools/heard.nim`: each with its seconds,
    ##     and with how often some band sent packets again.
    ##   Copied in `tools/drive/recorder.ts`. In each of them, one band lost its link once.
    ##   In second one, other band also got late asks, as drive lets whole second go by at once.
  PAGE_UNBUNDLED = BUILD / "app" / "index.html"
    ## Locate Explorer before `bundle` folds its script in. Not driven: it loads `app.js` beside it,
    ##     which hosted copy has not, and `app/artifact.html` is same page as published.
  VARIABLE_CHROMIUM = "DANCE_CHROMIUM"
    ## Name environment variable naming Chromium to drive; empty fetches Playwright's own.
    ##   Copied in `design/shot.nim` and `tools/drive/main.ts`, which read same variable.
    ##     So one browser serves all three.
    ##     Copy, not import: `shot` needs `asyncjs`, which C lacks, and harness is TypeScript.


proc run(program: string, arguments: openArray[string], failure = "") =
  ## Run program with args from project directory; raise on non-zero exit.
  ##   Named rather than shelled through string.
  ##     So no argument needs quoting, and no path with space in it can split.
  ##   `failure` opens message in place of program's name, where finding points at source.
  let
    process = startProcess(program, args = arguments, options = {poUsePath, poParentStreams})
    code = process.waitForExit
  process.close
  if code != 0:
    let opening = if failure.len > 0: failure else: "Program `" & program & "` failed"
    raise newException(OSError, opening & "; got exit `" & $code & "`.")


proc nim(arguments: openArray[string]) =
  ## Run compiler with args from project directory; raise on non-zero exit.
  run("nim", arguments)


proc compileRun(arguments: openArray[string]) =
  ## Compile and run program with args, quietly, binary into `binaries/`.
  nim(@["c", "-r"] & QUIET & @["--outdir:" & BINARIES] & @arguments)


proc compileRunDanger(arguments: openArray[string]) =
  ## Compile and run program with args, at full speed, binary into `binaries/`.
  nim(@["c", "-r"] & DANGER & @["--outdir:" & BINARIES] & @arguments)



#[ Commands ]#

proc root(): string =
  ## Read repository root, which is nearest directory above holding koch.
  ##   Walked rather than counted from project depth, so path holds if project moves.
  result = getCurrentDir()
  while not fileExists(result / "koch.nim"):
    let above = result.parentDir
    if above == result:
      raise newException(
        OSError,
        "No repository root above project, so shared store cannot be reached; got `" &
        getCurrentDir() & "`.",
      )
    result = above


proc fetch(files: seq[string]): seq[string] =
  ## Fetch files from repository's shared store, and get where each one stands.
  let (written, code) = execCmdEx(
    "nim r --hints:off koch fetch-assets " & files.join(" "),
    workingDir = root(),
  )
  if code != 0:
    raise newException(
      OSError,
      "Shared store did not serve every file asked for; got:\n`" & written & "`",
    )
  for line in written.splitLines:
    if line.startsWith('/') and fileExists(line):
      result.add line
  if result.len != files.len:
    raise newException(
      OSError,
      "Store answered with `" & $result.len & "` paths for `" & $files.len &
      "` files asked for, so which is which cannot be told; got:\n`" & written & "`",
    )


proc assets() =
  ## Fetch font faces pages embed from repository's shared store into `build/fonts`.
  ##   Digests are curator's and choice is this project's (repository issue 116).
  ##     Store says what bytes each font face is.
  ##     File `design/font_faces.nim` says which font faces are drawn with.
  ##     Neither writes what other holds.
  ##   Store keys entries by digest, so name is restored here.
  ##     Rest of build reads font faces by name.
  ##     Page embedding one wants to say which it embedded.
  createDir(DIRECTORY_FONTS)
  var wanted: seq[string]
  for (file, _, _, _) in FONT_FACES:
    wanted.add file
  let paths = fetch(wanted)
  for i, file in wanted:
    copyFile(paths[i], DIRECTORY_FONTS / file)
  echo "Font faces in ", DIRECTORY_FONTS, ": ", wanted.len, ", every one from repository store."


proc engine() =
  ## Clone engine at its pinned commit and archive it into one library.
  ##   Built by C compiler and `ar` rather than by engine's own CMake.
  ##     CMake would be third build driver in one project, where registry admits no second.
  ##     Nothing in library's fifty files needs generating.
  ##     Cost: build flags are this file's, `-O2 -std=c17`, rather than upstream's.
  ##       Upstream's Linux release build sets `-O3 -DNDEBUG -std=gnu17 -ffp-contract=off`
  ##           (`PROVENANCE.md`, Rigid body engine).
  ##   Rebuilt only where library is absent, since fifty files cost twenty seconds.
  ##   Cloned whole rather than shallow at ref: engine's history is 41 commits and 4.6 MB.
  ##     So whole clone costs nothing, and reaches any commit without ref to fetch.
  ##     Pin is therefore commit alone, with no tag beside it.
  ##       That is measurement rather than taste.
  for clone in SOURCES:
    let into = DIRECTORY_DEPENDENCIES / clone.name
    if not dirExists(into):
      createDir(DIRECTORY_DEPENDENCIES)
      run("git", ["clone", "--quiet", clone.url, into])
      run("git", ["-C", into, "checkout", "--quiet", clone.commit])
    let (written, code) = execCmdEx("git -C " & quoteShell(into) & " rev-parse HEAD")
    if code != 0:
      raise newException(OSError, "Cannot read commit of `" & into & "`; got exit `" & $code & "`.")
    let got = written.strip
    if got != clone.commit:
      raise newException(
        OSError,
        "Clone of `" & clone.name & "` stands at `" & got & "`, not pinned `" & clone.commit & "`.",
      )
  if fileExists(LIBRARY_ENGINE):
    echo "Engine already archived: ", LIBRARY_ENGINE
    return
  createDir(BINARIES)
  let src = DIRECTORY_DEPENDENCIES / "box3d" / "src"
  var objects: seq[string]
  for path in walkFiles(src / "*.c"):
    let object_file = BINARIES / path.extractFilename.changeFileExt("o")
    run(
      "cc",
      ["-O2", "-std=c17", "-I" & DIRECTORY_DEPENDENCIES / "box3d" / "include", "-I" & src,
                 "-c", path, "-o", object_file],
    )
    objects.add object_file
  if objects.len == 0:
    raise newException(OSError, "Engine's source holds no `.c` file; got `" & src & "`.")
  run("ar", @["rcs", LIBRARY_ENGINE] & objects)
  for object_file in objects:
    removeFile(object_file)
  echo "Engine archived: ", LIBRARY_ENGINE, ", from ", objects.len, " files."


proc pagesBuilt(): seq[string] =
  ## List every page `pages` wrote, in `DIRECTORIES_PAGES`, sorted so order is same each run.
  for directory in DIRECTORIES_PAGES:
    for path in walkDirRec(BUILD / directory):
      if path.endsWith(".html"): result.add path
  result.sort


proc dress() =
  ## Put font faces into every page build wrote, once every writer has run.
  ##   Done here rather than in each writer.
  ##     So suites which write page need neither network nor fetched byte.
  ##     Page they write is evidence about markup.
  ##     Page shipped is what has to carry its font faces (Article X.8).
  ##   Font face block is built once, since it is same for every page.
  let style = fontFaceStyle()
  var dressed = 0
  for path in pagesBuilt():
    writeFile(path, dressPage(readFile(path), style))
    inc dressed
  echo "Font faces put into ", dressed, " pages."


proc pages() =
  ## Write every page and script under `build/`.
  ##   Font faces first: every page embeds them.
  ##     Check that wants verb run by hand first is check runner will not run.
  assets()
  for directory in DIRECTORIES_PAGES: createDir(BUILD / directory)

  # Clear pages earlier builds wrote: dress and `drive` walk every page there, retired ones too.
  for page in pagesBuilt(): removeFile(page)

  # Write Explorer, Reference and rig viewer, in order rig viewer reads them, recorder, and app.
  compileRun(["tools/pages.nim", BUILD])
  nim(@["js"] & RELEASE & @["-o:" & BUILD / "app" / "app.js", "app/app.nim"])
  compileRun(["tools/bundle.nim", BUILD / "app", "app"])
  compileRun(["design/marks.nim", BUILD / "design"])
  nim(
    @["js"] & RELEASE & @[
      "-o:" & BUILD / "design" / "rig_view.js", "design/rig_view.nim",
    ],
  )
  compileRun(["design/rig_page.nim", BUILD / "design"])
  nim(@["js"] & RELEASE & @["-o:" & DIRECTORY_RECORDER / "recorder.js", "recorder/recorder.nim"])
  compileRun(["recorder/page.nim", DIRECTORY_RECORDER])
  nim(@["js"] & RELEASE & @["-o:" & DIRECTORY_PHONE / "phone.js", "phone/view.nim"])
  compileRun(["phone/page.nim", DIRECTORY_PHONE])
  dress()


proc snapshots() =
  ## Write what every ruled card is drawn as now into `design/snapshots_review.json`.
  ##   Second step on purpose.
  ##     Ruling and snapshot are added together or not at all.
  ##     Check may say ruled card moved.
  ##       Running this to quiet that check would hand approval to picture nobody approved.
  let page = BUILD / "design" / "reference.html"
  if not fileExists(page):
    quit("No Reference to read; run `pages` first.", 1)
  writeFile("design/snapshots_review.json", readFile(page).toSnapshotsReview)
  echo "wrote design/snapshots_review.json"


proc confirmed() =
  ## Write which still every confirmed card stands for into `design/snapshots_confirmed.json`.
  ##   Second step, as `snapshots` is, and for like reason.
  ##     Confirmation and snapshot are added together.
  ##     So build that says confirmed still moved is never quieted by running this alone.
  let page = BUILD / "design" / "reference.html"
  if not fileExists(page):
    quit("No Reference to read; run `pages` first.", 1)
  writeFile("design/snapshots_confirmed.json", readFile(page).toSnapshotsConfirmed)
  echo "wrote design/snapshots_confirmed.json"


proc watched() =
  ## Write every capsule end of still each C card shows, as page shows it.
  ##   Ends land in `design/snapshots_watched.json`, read from `design/rig.json` (`design/watch`).
  ##   Second step, as `snapshots` is, and for like reason.
  ##     It runs by hand in pull request that moves those stills.
  ##       So its diff shows each end before and after.
  ##     Run to quiet watch that says one moved, it would hide move nobody saw.
  let recording = PATH_RIG
  if not fileExists(recording):
    quit("No rig recording to read; run `rig` first: got `" & recording & "`.", 1)
  writeFile(PATH_WATCHED, parseFile(recording).toSnapshotsWatched)
  echo "wrote design/snapshots_watched.json"


proc modelled() =
  ## Rewrite `design/modelled.json`: which cards simulation reaches.
  ##   Second step, as `snapshots` is, and for like reason.
  ##     Badge saying model agrees is claim, and it is added deliberately.
  ##     Build does not refresh it into agreeing with whatever model happens to say today.
  ##   Verb asks nothing again where its stamp is unchanged (`design/stamps`).
  compileRunDanger(["design/record.nim", "modelled"])


proc rig() =
  ## Rewrite `design/rig.json`: sweeps rig viewer plays, and every still it lays
  ##     beside Reference.
  ##   Own verb, as `modelled` is, and for like reason.
  ##     Recording costs eight stance searches over every distance couple may stand at.
  ##     Every `pages` run would pay for it otherwise.
  ##     Page folds in whatever was last recorded.
  ##   Verb records nothing again where its stamp is unchanged (`design/stamps`).
  compileRunDanger(["design/record.nim", "rig"])


proc record() =
  ## Rewrite every recording from one queue (`design/record`): answers, report, rig and
  ##     modelled.
  ##   One pool for all, slowest job first: four workers end near same time.
  ##     Verbs run one after other leave cores idle.
  ##   One run asks each question once.
  ##     Every job that asks it again reads answer kept (`walk.keepAnswers`).
  ##   Each result is kept as it comes, so run stopped part way asks only what is left.
  compileRunDanger(["design/record.nim"])


proc verdicts() =
  ## Rewrite `simulation/verdicts.md` from model; instrument run, not build.
  compileRunDanger(["design/record.nim", "verdicts"])


proc states() =
  ## Rewrite `couple/states.md`: what couple model says of each state; instrument run, not build.
  compileRunDanger(["tools/states.nim"])


proc rises() =
  ## Rewrite `couple/rises.json` and `couple/rises.md`: how couple changes height; instrument run,
  ##     not build.
  compileRunDanger(["tools/rises.nim"])


proc passages() =
  ## Rewrite `couple/passages.json`: passages that page plays; instrument run, not build.
  compileRunDanger(["tools/passages.nim"])


proc boards() =
  ## Write program of band as sketch for each board: C++ that Nim makes, beside file that Arduino
  ##     looks for.
  ##   Arduino's own tools build it and load it on board, with drivers that `BANDS` names.
  ##     Rejected: carrying those tools here. They take 2 GB, and no runner has board to try.
  ##       Cost: `koch check` holds what Nim makes, and never that C++ builds for board.
  ##   Names of files lose marks by which Nim tells folders, since not every system takes `@`.
  let (dumped, code) = execCmdEx("nim --hints:off dump --dump.format:json dump_paths")
  if code != 0: raise newException(OSError, "Compiler names no library; got exit `" & $code & "`.")
  for (board, core, headers) in BANDS:
    let
      name = "band_" & board.toLowerAscii
      sketch = BUILD / "boards" / name
      src = sketch / "src"
    removeDir(sketch)
    createDir(src)
    nim(["cpp", "--hints:off", "-d:band.board=" & board, "--nimcache:" & src, "boards/band.nim"])
    removeFile(src / "band.json")
    for path in walkFiles(src / "@*"):
      let bare =
        path.extractFilename.multiReplace(("@m", ""), ("@p", ""), ("@d", "up"), ("@s", "_"))
      moveFile(path, src / bare)
    copyFile(parseJson(dumped)["libpath"].getStr / "nimbase.h", src / "nimbase.h")
    var includes = ""
    for header in headers: includes.add "#include <" & header & ">\n"
    writeFile(sketch / name & ".ino", includes)
    echo "Sketch in ", sketch, ", which needs core `", core, "` and ", headers.join(", "), "."


proc programs() =
  ## Make program of Nano for cable and for app, with tools of Arduino (`tools/programs`).
  boards()
  compileRun(["tools/programs.nim", BUILD / "boards" / "band_nano"])


proc answers() =
  ## Rewrite `simulation/answers.json`: every search rig's laws read, and stamp of simulation that
  ##     answered them.
  ##   Own verb, as `rig` is, and for like reason: searches cost minutes.
  ##     Suite that read them from here would otherwise pay for them on every run.
  ##   Run whenever any `simulation/*.nim` changes, since law refuses answers whose stamp is
  ##       not that of tree.
  compileRunDanger(["design/record.nim", "answers"])


proc floors() =
  ## Print how far plan carries each rig sweep, at band of its hold (`design/floors`).
  ##   Rows are floors law of planned sweep holds rig's recording to
  ##       (`tests/suites/test_asks.TURNS_PLANNED`).
  ##   Instrument run, not build: it writes nothing.
  ##     It plans every style of each rig sweep, which costs minutes.
  ##     Run where planner or engine moves, and paste rows it prints.
  compileRunDanger(["design/floors.nim"])


func helpers(): seq[string] =
  ## List packages only hand-run helper needs, which runner is never asked to install.
  for package in SYSTEM:
    if not package.should_install: result.add package.name


proc shot() =
  ## Build screenshot helper, for node and Playwright.
  ##   Says what helper needs before building it.
  ##     These are packages runner never installs, since it never opens them.
  ##     So person running this is only reader told.
  echo "`shot` is run by hand and needs: ", helpers().join(", ")
  createDir(BUILD / "design")
  nim(
    @["js"] & QUIET & @[
      "-d:nodejs", "-o:" & BUILD / "design" / "shot.js", "design/shot.nim",
    ],
  )


proc types() =
  ## Type-check harness, and emit it into `build/drive/`; no browser, no page.
  run("npx", ["tsc", "--project", PATH_TSCONFIG])


proc kotlin() =
  ## Compile Kotlin of app against library of Android, so each call of Android is checked.
  ##   Both come from repository's shared store: 155 MB, once for each machine.
  compileRun(@["tools/android.nim", "kotlin"] & fetch(FILES_ANDROID))


proc app() =
  ## Make whole app, with page that this builds; `tools/android.nim` says what person has to bring.
  pages()
  compileRun(@["tools/android.nim", "app"] & fetch(FILES_ANDROID))


proc browser() =
  ## Fetch Chromium Playwright pins, unless `DANCE_CHROMIUM` names browser outright.
  ##   Pin is version: `package-lock.json` fixes `@playwright/test`, and version fixes browser
  ##       revision. Playwright publishes no checksum, so bytes arrive on TLS alone.
  ##   Costs nothing warm: `playwright install` keeps build already at pinned revision.
  let named = getEnv(VARIABLE_CHROMIUM)
  if named.len > 0:
    echo "Kept ", named, ", named by ", VARIABLE_CHROMIUM
    return
  run("npx", ["playwright", "install", "chromium"])


proc drive() =
  ## Build every page, then read each one and control page `koch drive` writes with one collector.
  ##   Result lands in `build/font-faces/written.json` (CONTRIBUTOR.md, Pages and assets).
  ##   Every page `pages` writes is read, but `PAGE_UNBUNDLED`, so page added later is read
  ##       without being named here. Name is its path under `build/`, `/` read as `-`.
  ##   Page is read as publish host serves it (`render.wrapHost`).
  ##   Control page is read as `koch drive` wrote it, outside skeleton.
  ##     It declares its own charset, and skeleton adds no place text stands in.
  ##   `koch drive` resolves file once this passes, and reports each finding on font faces.
  ##     Harness judges laws of its own, on costs, focus and choices of Explorer (`costs.ts`,
  ##         `focus.ts`, `choices.ts`).
  ##       It judges drags of simulation, and badges of Reference (`drags.ts`, `badges.ts`).
  ##       It also holds recorder and page of app to bands (`recorder.ts`, `phone.ts`).
  ##     Where no control page stands, file holds pages alone, and verb says so.
  ##       Verb running alone on fresh build is one such case.
  types()
  kotlin()
  browser()
  pages()
  nim(@["js"] & RELEASE & @["-o:" & DIRECTORY_RECORDER / "stand_ins.js", "recorder/stand_ins.nim"])
  nim(@["js"] & RELEASE & @["-o:" & DIRECTORY_PHONE / "stand_ins.js", "phone/stand_ins.nim"])
  removeDir(BUILD_HOSTED)
  createDir(BUILD_HOSTED)
  var paths: seq[string]
  for path in pagesBuilt():
    if path == PAGE_UNBUNDLED: continue
    let hosted_path = BUILD_HOSTED / path.relativePath(BUILD).changeFileExt("").replace('/', '-') &
        ".html"
    writeFile(hosted_path, wrapHost(readFile(path)))
    paths.add hosted_path
  let found_control = fileExists(PATH_CONTROL)
  if found_control: paths.add PATH_CONTROL
  createDir(DIRECTORY_FONT_FACES)
  removeFile(PATH_WRITTEN)
  run(
    "node",
    @[ENTRY_HARNESS, PATH_WRITTEN] & paths,
    failure = PATH_HARNESS & ":0: Render of pages failed, as harness printed above",
  )
  for (file, seconds, repeats) in RECORDINGS:
    compileRun(["tools/heard.nim", DIRECTORY_RECORDER / file, $seconds, $repeats])
  if found_control:
    echo "Wrote ", PATH_WRITTEN, " from ", paths.len - 1, " pages and control page."
  else:
    echo "Wrote ", PATH_WRITTEN, " from ", paths.len, " pages, and no control page: none ",
        "stands at ", PATH_CONTROL, "."
  echo "Findings on font faces are `koch drive`'s: it writes control page, runs this verb, ",
      "then resolves that file."


proc system() =
  ## Print every system package runner must install before this build runs, one per line.
  ##   It prints nothing else.
  ##   Prints rather than installs: which package manager serves them is machine's business.
  ##     It varies by distribution, while list is this project's.
  ##   Caller pipes it, so reason each carries stays in `SYSTEM` above and out of this output.
  ##     That is what makes output machine-readable.
  for package in SYSTEM:
    if package.should_install: echo package.name


proc clean() =
  ## Remove build products, caches and testament binaries.
  # `dependencies/` survives clean, as Atlas checkouts do: it is fetched source, not product.
  for directory in [BINARIES, BUILD, "nimcache", "testresults"]: removeDir(directory)
  for path in walkFiles("tests" / "*"):
    if not path.endsWith(".nim"): removeFile(path)



#[ Dispatch ]#

proc main(): int =
  ## Run command named by first argument; usage error exits 2.
  ##   Each branch is quoted label, which koch reads for verbs this project carries.
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  try:
    case paramStr(1)
    of "pages": pages()
    of "assets": assets()
    of "types": types()
    of "kotlin": kotlin()
    of "app": app()
    of "drive": drive()
    of "snapshots": snapshots()
    of "confirmed": confirmed()
    of "watched": watched()
    of "modelled": modelled()
    of "rig": rig()
    of "record": record()
    of "verdicts": verdicts()
    of "answers": answers()
    of "floors": floors()
    of "states": states()
    of "rises": rises()
    of "passages": passages()
    of "boards": boards()
    of "programs": programs()
    of "engine": engine()
    of "shot": shot()
    of "system": system()
    of "clean": clean()
    else:
      stderr.write USAGE
      return 2
  except OSError as error:
    stderr.write error.msg & "\n"
    return 1
  0


when isMainModule:
  quit main()
