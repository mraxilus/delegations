## Replicate scoped test selection of `plan.nim` header and CURATOR.md checks reference.

{.experimental: "strictFuncs".}

import std/[algorithm, json, os, sequtils, strutils, tables, tempfiles, unittest]
import ../../src/[
  domains, findings, font_stacks, layout, packages_node, plan, projects, prose_own, toolchain,
  tree,
]
import ./fixtures


const  #  List projects of fixture tree, and records that plan reads.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
    ## Locate root of this repository, whose tree plan reads.
  DIRECTORIES = [DIRECTORY_ALPHA, DIRECTORY_OVERSEER]
    ## List unlisted project directories fixture tree holds, in sorted order selection returns them.
    ##   Order holds since `contributor` sorts before `curator`.
  DIRECTORY_IMPORTING = CURATOR & "/assayer"
    ## Name curator project of fixture that imports knoller, besides checker, by path or as package.
  DIRECTORY_TEACHER = CURATOR & "/teacher"  ## Name curator project importing no knoller.
  RECORD_PROSE_OWN = "| Field  | Value |\n|--------|-------|\n| Rules  | 0000000000000000 |\n" &
    "\nmi cipra ti\n"
    ## Hold record of project keeping its own prose at merge base.
    ##   Header table with its stamp row, then line of prose.
  PATCH_HEAD = "diff --git R.md R.md\nindex 1..2 100644\n--- R.md\n+++ R.md\n@@ -3 +3 @@\n"
    ## Open patch of one record as `git diff -U0 --no-prefix` writes it, up to its first hunk.

  #  List directory of each project keeping its own prose, in order of its list.
  DIRECTORIES_PROSE_OWN = block:
    var directories: seq[string]
    for p in PROJECTS_PROSE_OWN: directories.add p.directory
    directories



suite "Plan":
  test "code change selects its project alone":
    check projectsTest(DIRECTORIES, [DIRECTORY_ALPHA & "/src/alpha.nim"]) ==
      @[DIRECTORY_ALPHA]  # source
    check projectsTest(DIRECTORIES, [DIRECTORY_ALPHA & "/tests/tall.nim"]) ==
      @[DIRECTORY_ALPHA]  # test
    check projectsTest(DIRECTORIES, [DIRECTORY_ALPHA & "/alpha.nimble"]) ==
      @[DIRECTORY_ALPHA]  # requirements
    check projectsTest(DIRECTORIES, [DIRECTORY_ALPHA & "/pages/index.html"]) ==
      @[DIRECTORY_ALPHA]  # page


  test "record change of unlisted project selects nothing, so rules propagation compiles none":
    check projectsTest(DIRECTORIES, [DIRECTORY_ALPHA & "/PROVENANCE.md"]).len == 0  # stamp only
    check projectsTest(DIRECTORIES, [DIRECTORY_ALPHA & "/GLOSSARY.md"]).len == 0  # terms only
    # README runs nothing.
    check projectsTest(DIRECTORIES, [DIRECTORY_ALPHA & "/README.md"]).len == 0
    # Nested README is code: only project's own three records describe project.
    check projectsTest(DIRECTORIES, [DIRECTORY_ALPHA & "/design/README.md"]) == @[DIRECTORY_ALPHA]
    for directory in DIRECTORIES:
      let records = [directory & "/PROVENANCE.md", directory & "/GLOSSARY.md"]
      check projectsTest(DIRECTORIES, records).len == 0
    # Record beside code still selects, since code changed.
    let mixed = [DIRECTORY_ALPHA & "/PROVENANCE.md", DIRECTORY_ALPHA & "/src/a.nim"]
    check projectsTest(DIRECTORIES, mixed) == @[DIRECTORY_ALPHA]


  test "record change of project keeping its own prose selects it, whose suite holds that prose":
    # Case: records of `lojban_parser` move to lojban, by ruling `D4 a` of #818, and no rule of
    #     English reads them.
    #   Domain: each record of listed project and of project of same domain list leaves out.
    #     Domain also holds rules propagation over both, and importer of listed project.
    let directories = [DIRECTORY_PARSER, DIRECTORY_TAGGER]
    for file in FILES_PROJECT:
      check projectsTest(directories, [DIRECTORY_PARSER & "/" & file]) == @[DIRECTORY_PARSER]
      check projectsTest(directories, [DIRECTORY_TAGGER & "/" & file]).len == 0  # left out
    check projectsTest(directories, directories.mapIt(it & "/PROVENANCE.md")) ==
      @[DIRECTORY_PARSER]  # prose change of each record compiles listed project alone
    let importers = {DIRECTORY_PARSER & "/src": @[DIRECTORY_TAGGER]}.toTable
    check projectsTest(directories, [DIRECTORY_PARSER & "/README.md"], importers) ==
      @[DIRECTORY_PARSER]  # importer reads no record


  test "patch of stamp rows alone is told from patch of any other line":
    check isStampAlone(PATCH_HEAD & "-| Rules  | 0000000000000000 |\n" &
      "+| Rules  | ffffffffffffffff |\n")  # rules propagation
    check not isStampAlone(PATCH_HEAD & "-mi cipra ti\n+mi cipra ta\n")  # prose
    check not isStampAlone(PATCH_HEAD & "-| Date   | 2026-11-10 |\n" &
      "+| Date   | 2026-12-18 |\n")  # other field
    check not isStampAlone(PATCH_HEAD & "+| Rules  | ffffffffffffffff |\n+mi cipra\n")  # both
    check not isStampAlone(PATCH_HEAD & "+| Rules  | ffffffffffffffff | x |\n")  # third cell
    check not isStampAlone(PATCH_HEAD & "-| Rules  | 0000000000000000 |\n" &
      "+| Rules  | mi cipra ti |\n")  # value of prose, as reviewer of #1498 found
    check not isStampAlone(PATCH_HEAD & "+| Rules  | 1 |\n")  # value too short
    check not isStampAlone(PATCH_HEAD & "+| Rules  | 000000000000000g |\n")  # digit not hex
    check isStampAlone(PATCH_HEAD & "+| Rules  | 0123456789abcdef |\n")  # row added
    check not isStampAlone(PATCH_HEAD & "+---\n")  # body line opening as header does
    check not isStampAlone("")  # no line changed, as change of mode alone


  test "stamp rows alone of record keeping its own prose select nothing, so re-stamp compiles none":
    # Case: rules change re-stamps record of `ricysoho`, by fact `D1 a` of curator on #1492.
    #   Its suite reads no table, so 16 new digits of stamp change nothing suite reads.
    #   Domain: each record of each project list names, so entry added later is held too.
    proc planned(root, branch, path, record: string): seq[string] =
      ## Commit record on new branch off `main`, then select projects that branch asks to compile.
      discard root.git("checkout -q -b " & branch & " main")
      root.writeInto(path, record)
      discard root.git("commit -q -am 'docs(project): change record'")
      projectsTest(DIRECTORIES_PROSE_OWN, pathsPlanned(root, "main"))

    check DIRECTORIES_PROSE_OWN.len >= 1  # list holds `ricysoho`, so loops below read it
    let root = repoTemp()
    defer: removeDir(root)
    for directory in DIRECTORIES_PROSE_OWN:
      for file in FILES_PROJECT: root.writeInto(directory & "/" & file, RECORD_PROSE_OWN)
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(project): add records'")
    let
      stamped = RECORD_PROSE_OWN.replace("0000000000000000", "ffffffffffffffff")
      prose = RECORD_PROSE_OWN.replace("ti\n", "ta\n")
    for directory in DIRECTORIES_PROSE_OWN:
      for file in FILES_PROJECT:
        let (path, branch) = (directory & "/" & file, directory.extractFilename & "-" & file)
        check root.planned("stamp-" & branch, path, stamped).len == 0  # rules propagation, port
        check root.planned("prose-" & branch, path, prose) == @[directory]  # suite reads prose
        check root.planned("both-" & branch, path, stamped.replace("ti\n", "ta\n")) ==
          @[directory]


  test "project gains type check by carrying node manifest and its lock":
    # Nothing lists which project is type-checked.
    #   `check.yml` names no project, exactly as it names none for compiler matrix.
    #   So derivation is only place truth lives.
    check treeGood().directoriesNode(DIRECTORIES).len == 0  # fixture carries neither file
    let manifest = treeGood().with(entry(DIRECTORY_ALPHA & "/package.json", "{}\n"))
    check manifest.directoriesNode(DIRECTORIES).len == 0  # manifest without lock pins no tool
    let both = manifest.with(entry(DIRECTORY_ALPHA & "/package-lock.json", "{}\n"))
    check both.directoriesNode(DIRECTORIES) == @[DIRECTORY_ALPHA]
    # Lock alone names no tools to install, so it selects nothing either.
    let lock_alone = treeGood().with(entry(DIRECTORY_ALPHA & "/package-lock.json", "{}\n"))
    check lock_alone.directoriesNode(DIRECTORIES).len == 0


  test "type check is scoped as compiling is":
    let both = treeGood().with(
      entry(DIRECTORY_ALPHA & "/package.json", "{}\n"),
      entry(DIRECTORY_ALPHA & "/package-lock.json", "{}\n"),
    )
    # `check` narrows to changed projects first, then to node ones.
    check both.directoriesNode(projectsTest(DIRECTORIES, [DIRECTORY_ALPHA & "/src/alpha.nim"])) ==
      @[DIRECTORY_ALPHA]
    # Change to other project selects that project alone, and it carries no manifest.
    let given = projectsTest(DIRECTORIES, [DIRECTORY_OVERSEER & "/tests/taudit.nim"])
    check both.directoriesNode(given).len == 0  # given only


  test "project gains driven checks by carrying that subcommand, read from its own build script":
    # Nothing lists which project is driven either.
    #   Koch reads checker's own dispatch, so subcommand arriving is what selects project.
    #     Manifest is exactly that for type check.
    const script = DIRECTORY_ALPHA & "/tools/build.nim"
    check treeGood().directoriesSubcommand(DIRECTORIES, "drive").len == 0  # fixture holds no script
    let quiet = treeGood().with(
      entry(script, "case paramStr(1)\n" & "of \"web\": web()\n" & "else:\n"),
    )
    check quiet.directoriesSubcommand(DIRECTORIES, "drive").len == 0  # script lacks it
    check quiet.directoriesSubcommand(DIRECTORIES, "web") == @[DIRECTORY_ALPHA]
    let driven = treeGood().with(
      entry(
        script,
        "case paramStr(1)\n" & "of \"web\": web()\n" & "of \"drive\": drive()\n" & "else:\n",
      ),
    )
    check driven.directoriesSubcommand(DIRECTORIES, "drive") == @[DIRECTORY_ALPHA]
    # Subcommand named past dispatch's `else` is another case's, never this project's.
    let after = treeGood().with(
      entry(
        script,
        "case paramStr(1)\n" & "of \"web\": web()\n" & "else:\n" & "of \"drive\": drive()\n",
      ),
    )
    check after.directoriesSubcommand(DIRECTORIES, "drive").len == 0


  test "driven set filters what plan already selected, so it inherits every scoping":
    const script = DIRECTORY_ALPHA & "/tools/build.nim"
    let
      tree = treeGood().with(
        entry(script, "case paramStr(1)\n" & "of \"drive\": drive()\n" & "else:\n"),
      )
      selected = tree.drivenOnly(tree.jobs([DIRECTORY_ALPHA & "/src/alpha.nim"]))
    check selected.len == 1
    check selected[0].directory == DIRECTORY_ALPHA
    check selected[0].pin == PIN  # drive job installs project's own pin, as `test` does
    # Change to project carrying no driven subcommand selects that project and drives nothing.
    check tree.drivenOnly(tree.jobs([DIRECTORY_OVERSEER & "/tests/taudit.nim"])).len == 0  # filters
    # Whole-repository run narrows to driven ones too, rather than driving all.
    check tree.drivenOnly(tree.jobsAll) == selected


  test "head set is projects whose build script carries `head`, filtered as driven set is":
    # Daily run asks `--all`, so filter over every project is what selects one.
    #   Build script carrying `drive` alone carries no reference to read.
    const script = DIRECTORY_ALPHA & "/tools/build.nim"
    let
      held = treeGood().with(
        entry(
          script,
          "case paramStr(1)\n" & "of \"drive\": drive()\n" & "of \"head\": head()\n" & "else:\n",
        ),
      )
      selected = held.carryingOnly(held.jobsAll, SUBCOMMAND_HEAD)
    check selected.mapIt(it.directory) == @[DIRECTORY_ALPHA]
    check selected[0].pin == PIN  # subcommand compiles project code, so it runs on project's pin
    check held.carryingOnly(held.jobs([DIRECTORY_OVERSEER & "/tests/taudit.nim"]),
      SUBCOMMAND_HEAD).len == 0  # filters what plan selected
    let driven = treeGood().with(
      entry(script, "case paramStr(1)\n" & "of \"drive\": drive()\n" & "else:\n"),
    )
    check driven.carryingOnly(driven.jobsAll, SUBCOMMAND_HEAD).len == 0  # `drive` alone
    check driven.carryingOnly(driven.jobsAll, SUBCOMMAND_DRIVEN) ==
      driven.drivenOnly(driven.jobsAll)


  test "drive writes control page before subcommand, then judges what it leaves (font_stacks.nim)":
    # Build script reads control page, so it fails where page stands nowhere yet.
    #   Plan file picks what subcommand leaves, so one script, compiled once, serves every case.
    let root = createTempDir("delegations_", "_drive")
    defer: removeDir(root)
    let directory = "contributor/ronri/pages"
    root.writeInto(directory & "/" & FILE_SCRIPT, """
import std/[os, strutils]
if paramStr(1) != "drive": quit(2)
let plan = readFile("plan.txt").strip
discard readFile("build" / "font-faces" / "control.html")
if plan == "fail": quit(1)
if plan != "none":
  writeFile("build" / "font-faces" / "written.json", readFile("written_" & plan & ".json"))
""")
    proc writeWritten(name: string; skipped, dropped: openArray[int] = []) =
      ## Write control page as collector leaves it, each place in run of its own, but `skipped`:
      ##   ASCII digit of numeral's value, then numeral, but digit of each numeral in `dropped`.
      var runs = newJArray()
      for index, (codepoint, place) in NUMERALS_CONTROL:
        if codepoint in skipped: continue
        let codepoints = if codepoint in dropped: @[codepoint] else: @[ord('1') + index, codepoint]
        runs.add %*{"element": place, "stack": "serif", "weight": 400, "codepoints": codepoints}
      root.writeInto(directory & "/written_" & name & ".json",
        $(%*{"control": {"runs": runs, "declared": [], "refused": []}}))
    writeWritten("all", [])
    writeWritten("skip", [0x4E09])
    writeWritten("drop", dropped = [0x4E09])
    let
      pages = Target(directory: directory)
      tree = @[entry(directory & "/pages/index.html", "<p>text</p>\n")]

    root.writeInto(directory & "/plan.txt", "none")
    let missing = runDriven(root, tree, [pages])
    check missing.len == 1  # subcommand wrote no file
    check missing[0].path == directory / DIRECTORY_FONT_FACES / FILE_WRITTEN
    check fileExists(root / directory / DIRECTORY_FONT_FACES / FILE_CONTROL)
    root.writeInto(directory & "/plan.txt", "all")
    check runDriven(root, tree, [pages]).len == 0  # each string collected whole
    check fileExists(root / directory / DIRECTORY_FONT_FACES / FILE_FOUND)
    root.writeInto(directory & "/plan.txt", "skip")
    let skipped = runDriven(root, tree, [pages])
    check skipped.len == 1
    check "`U+4E09` in `::before` uncollected" in skipped[0].brief
    root.writeInto(directory & "/plan.txt", "drop")
    let dropped = runDriven(root, tree, [pages])
    check dropped.len == 1  # digit beside numeral, which `found.json` never holds (#822)
    check "`U+0033` in `::before` unwritten" in dropped[0].brief
    root.writeInto(directory & "/plan.txt", "fail")
    let failed = runDriven(root, tree, [pages])
    check failed.len == 1  # subcommand's own exit, and no verdict over file it left before
    check failed[0].path == directory & "/" & FILE_SCRIPT


  test "drive that fails is found once among several, and page of each other one is judged":
    let root = createTempDir("delegations_", "_drive_two")
    defer: removeDir(root)
    const
      directories = ["contributor/ronri/fails", "contributor/ronri/passes"]
      pages = directories.mapIt(entry(it & "/pages/index.html", "<p>text</p>\n"))
    for (directory, code) in {directories[0]: "3", directories[1]: "0"}:
      root.writeInto(directory & "/" & FILE_SCRIPT, "quit(" & code & ")\n")
    let found = runDriven(root, pages, directories.mapIt(Target(directory: it)))
    check found.mapIt((it.path, it.rule)) ==
      @[(directories[0] & "/" & FILE_SCRIPT, "koch.project-subcommand"),
        (directories[1] / DIRECTORY_FONT_FACES / FILE_WRITTEN, "koch.written-font-faces")]


  test "drive of project with no page runs subcommand alone, and judges no font face":
    # Subcommand of `tsicrepu` hears recordings, so no `written.json` can stand (#1588).
    let root = createTempDir("delegations_", "_drive_bare")
    defer: removeDir(root)
    let
      directory = "contributor/ronri/bare"
      bare = Target(directory: directory)
      other = entry("contributor/ronri/pages/pages/index.html", "<p>text</p>\n")
      tree = @[entry(directory & "/src/bare.nim", "discard\n"), other]  # pages of other project
      paged = tree.with(entry(directory & "/pages/index.html", "<p>text</p>\n"))
    root.writeInto(directory & "/" & FILE_SCRIPT, """
import std/[os, strutils]
if paramStr(1) != "drive": quit(2)
writeFile("ran.txt", "")
quit(readFile("exit.txt").strip.parseInt)
""")
    root.writeInto(directory & "/exit.txt", "0")
    check runDriven(root, tree, [bare]).len == 0  # no page, so no file is asked for
    check fileExists(root / directory / "ran.txt")  # subcommand itself ran
    check not dirExists(root / directory / DIRECTORY_FONT_FACES)  # nothing reads control page
    check runDriven(root, paged, [bare]).mapIt(it.rule) == @["koch.written-font-faces"]
    root.writeInto(directory & "/exit.txt", "3")
    let failed = runDriven(root, tree, [bare])
    check failed.len == 1  # subcommand's own exit still counts
    check failed[0].path == directory & "/" & FILE_SCRIPT


  test "checker change selects the checker's project alone, never every project":
    check projectsTest(DIRECTORIES, ["koch.nim"]) == @[DIRECTORY_OVERSEER]  # its suites read it
    check projectsTest(DIRECTORIES, ["koch.nim.cfg"]) == @[DIRECTORY_OVERSEER]  # build script flags
    check projectsTest(DIRECTORIES, ["koch.nims"]) == @[DIRECTORY_OVERSEER]  # and its cache
    check projectsTest(DIRECTORIES, ["delegations.nimble"]) == @[DIRECTORY_OVERSEER]  # its suite
    check projectsTest(DIRECTORIES, [DIRECTORY_CHECKER & "/layout.nim"]) ==
      @[DIRECTORY_OVERSEER]  # code of that project
    check projectsTest(DIRECTORIES, ["koch.nim", DIRECTORY_CHECKER & "/plan.nim"]) ==
      @[DIRECTORY_OVERSEER]  # once


  test "change of mod alone selects checker's project, whose suite asks engine for its verdict":
    # Case: plan selected nothing for branch that changes mod alone, so `test_mods.nim` never ran.
    #   Domain: each file of mod, then path that opens alike and is no mod.
    for file in ["hooks/register.ts", "tests/register.test.ts", ".claude-plugin/plugin.json"]:
      check projectsTest(DIRECTORIES, [DIRECTORY_MODS & "m/" & file]) == @[DIRECTORY_OVERSEER]
    for path in [".claude/mods.md", ".claude/skills/m/SKILL.md", "x/" & DIRECTORY_MODS & "a.ts"]:
      check projectsTest(DIRECTORIES, [path]).len == 0


  test "knoller source selects checker's project, which imports it, and knoller itself":
    let directories = [DIRECTORY_ALPHA, DIRECTORY_KNOLLER, DIRECTORY_OVERSEER]
    check projectsTest(directories, [FILES_KNOLLER[0] & "/knoller/tokens.nim"]) ==
      @[DIRECTORY_KNOLLER, DIRECTORY_OVERSEER]  # source both read
    check projectsTest(directories, [FILES_KNOLLER[1]]) ==
      @[DIRECTORY_KNOLLER, DIRECTORY_OVERSEER]  # nimble file names pin
    check projectsTest(directories, [DIRECTORY_KNOLLER & "/tests/suites/test_tokens.nim"]) ==
      @[DIRECTORY_KNOLLER]  # knoller's suite alone, which build script never reads
    check projectsTest(directories, [DIRECTORY_KNOLLER & "/PROVENANCE.md"]).len == 0  # record
    check projectsTest(directories, [DIRECTORY_KNOLLER & "/srcs/x.nim"]) ==
      @[DIRECTORY_KNOLLER]  # folder sharing prefix is no source


  test "bouncer source selects knower, which imports it, checker's project and bouncer itself":
    let directories = [DIRECTORY_ALPHA, DIRECTORY_BOUNCER, DIRECTORY_KNOWER, DIRECTORY_OVERSEER]
    check projectsTest(directories, [FILES_BOUNCER[0] & "/bouncer/typeids.nim"]) ==
      @[DIRECTORY_BOUNCER, DIRECTORY_KNOWER, DIRECTORY_OVERSEER]  # source each reads
    check projectsTest(directories, [FILES_BOUNCER[1]]) ==
      @[DIRECTORY_BOUNCER, DIRECTORY_KNOWER, DIRECTORY_OVERSEER]  # nimble file names pin
    check projectsTest(directories, [DIRECTORY_BOUNCER & "/PROVENANCE.md"]).len == 0  # record


  test "knower source selects checker's project, and checker's source knower: each imports other":
    let directories = [DIRECTORY_ALPHA, DIRECTORY_KNOWER, DIRECTORY_OVERSEER]
    check projectsTest(directories, [FILES_KNOWER[0] & "/knower/claims_log.nim"]) ==
      @[DIRECTORY_KNOWER, DIRECTORY_OVERSEER]  # source both read
    check projectsTest(directories, [FILES_KNOWER[1]]) ==
      @[DIRECTORY_KNOWER, DIRECTORY_OVERSEER]  # nimble file names pin
    check projectsTest(directories, [DIRECTORY_KNOWER & "/PROVENANCE.md"]).len == 0  # record
    check projectsTest(directories, [DIRECTORY_OVERSEER & "/src/hooks.nim"]) ==
      @[DIRECTORY_KNOWER, DIRECTORY_OVERSEER]  # folder knower imports, for transcript and checks


  test "crier source selects checker's project and knoller, which import it, and crier itself":
    let directories = [DIRECTORY_ALPHA, DIRECTORY_CRIER, DIRECTORY_KNOLLER, DIRECTORY_OVERSEER]
    check projectsTest(directories, [FILES_CRIER[0] & "/crier/report.nim"]) ==
      @[DIRECTORY_CRIER, DIRECTORY_KNOLLER, DIRECTORY_OVERSEER]  # source each reads
    check projectsTest(directories, [FILES_CRIER[1]]) ==
      @[DIRECTORY_CRIER, DIRECTORY_KNOLLER, DIRECTORY_OVERSEER]  # nimble file names pin
    check projectsTest(directories, [DIRECTORY_CRIER & "/tests/suites/test_report.nim"]) ==
      @[DIRECTORY_CRIER]  # crier's suite alone, which no importer reads
    check projectsTest(directories, [DIRECTORY_CRIER & "/PROVENANCE.md"]).len == 0  # record
    check projectsTest(directories, [FILES_KNOLLER[0] & "/knoller/tokens.nim"]) ==
      @[DIRECTORY_KNOLLER, DIRECTORY_OVERSEER]  # importer of crier reaches no crier


  test "knoller source selects each project importing it by path, as its source reads":
    let
      directories = [DIRECTORY_IMPORTING, DIRECTORY_KNOLLER, DIRECTORY_OVERSEER, DIRECTORY_TEACHER]
      tree = @[
        entry(DIRECTORY_OVERSEER & "/src/plan.nim", "import ../../knoller/src/knoller\n"),
        entry(DIRECTORY_IMPORTING & "/src/assayer/command.nim",
            "import ../../../knoller/src/knoller/[compilers, pins]\n"),
        entry(DIRECTORY_KNOLLER & "/src/knoller.nim", "import ./knoller/[pins]\n"),
        entry(DIRECTORY_TEACHER & "/src/teacher.nim", "## import ../../knoller/src/knoller\n"),
      ]
      importers = tree.importersByPath(directories)
      from_import = @[entry(DIRECTORY_TEACHER & "/src/teacher.nim",
          "from ../../knoller/src/knoller import NIM\n")]
    check importers ==
      {FILES_KNOLLER[0]: @[DIRECTORY_IMPORTING, DIRECTORY_OVERSEER]}.toTable  # comment, own path
    check from_import.importersByPath([DIRECTORY_TEACHER]) ==
      {FILES_KNOLLER[0]: @[DIRECTORY_TEACHER]}.toTable  # `from` too
    check projectsTest(directories, [FILES_KNOLLER[0] & "/knoller/pins.nim"], importers) ==
        @[DIRECTORY_IMPORTING, DIRECTORY_KNOLLER, DIRECTORY_OVERSEER]  # each importer, and knoller
    check projectsTest(directories, [FILES_KNOLLER[1]], importers) ==
        @[DIRECTORY_IMPORTING, DIRECTORY_KNOLLER, DIRECTORY_OVERSEER]  # nimble file names pin
    check projectsTest(directories, ["koch.nim"], importers) == @[DIRECTORY_OVERSEER]


  test "importers of project are those that name its folder by path or in search path":
    let
      nimble = "version = \"0.1.0\"\n"
      clone = "--path:\"dependencies/other/" & DIRECTORY_KNOLLER & "/src\"\n"
      clone_teacher = clone.replace(DIRECTORY_KNOLLER, DIRECTORY_TEACHER)
      tree = @[
        entry(DIRECTORY_ALPHA & "/alpha.nimble", nimble),
        entry(DIRECTORY_ALPHA & "/nim.cfg", "--path:\"src\"\n" & clone),  # clone of other package
        entry(DIRECTORY_OVERSEER & "/overseer.nimble", nimble),
        entry(DIRECTORY_OVERSEER & "/tools/build.nim.cfg", clone),  # beside main module
        entry(DIRECTORY_IMPORTING & "/tests/probes.nim",
            "import ../../../" & DIRECTORY_KNOLLER & "/src/knoller\n"),
        entry(DIRECTORY_IMPORTING & "/importing.nimble", nimble),
        entry(DIRECTORY_KNOLLER & "/knoller.nimble", nimble),
        entry(DIRECTORY_KNOLLER & "/nim.cfg", clone),  # its own folder, so none
        entry(DIRECTORY_KNOWER & "/app/nim.cfg", "# " & clone_teacher & clone),  # below its root
        entry(DIRECTORY_KNOWER & "/knower.nimble", nimble),
        entry(DIRECTORY_TEACHER & "/teacher.nimble", nimble),
        entry(DIRECTORY_TEACHER & "/nim.cfg",
            clone.replace("knoller/", "knoller2/") & clone.replace("curator/", "xcurator/")),
      ]
    check tree.importers(DIRECTORY_KNOLLER) ==
      @[DIRECTORY_ALPHA, DIRECTORY_OVERSEER, DIRECTORY_KNOWER, DIRECTORY_IMPORTING].sorted
    check tree.importers(DIRECTORY_TEACHER).len == 0  # comment names it, and nothing else


  test "importer whose clone holds project in its folder of before stays importer after move":
    # Case held (#2000): 12 projects pin commit that holds tallier under `curator/`.
    #   Move of tallier would have left 5 names of its 16 importers.
    # Domain: folder of before in either root, name that only looks alike, and folder of no project.
    let nimble = "version = \"0.1.0\"\n"
    for (folder, is_importer) in [
      ("curator/tallier", true), ("contributor/ronri/tallier", true), (DIRECTORY_TALLIER, true),
      ("curator/tallier2", false), ("xcurator/tallier", false), ("curator/src/tallier", false),
      ("contributor/tallier", false),
    ]:
      checkpoint folder
      let tree = @[
        entry(DIRECTORY_ALPHA & "/alpha.nimble", nimble),
        entry(DIRECTORY_ALPHA & "/nim.cfg", "--path:\"dependencies/other/" & folder & "/src\"\n"),
        entry(DIRECTORY_TALLIER & "/tallier.nimble", nimble),
      ]
      check tree.importers(DIRECTORY_TALLIER) == (if is_importer: @[DIRECTORY_ALPHA] else: @[])


  test "suite of overseer or knower selects both, since suites of each import fixtures of other":
    let
      directories = [DIRECTORY_ALPHA, DIRECTORY_KNOWER, DIRECTORY_OVERSEER]
      tree = @[
        entry(DIRECTORY_OVERSEER & "/tests/suites/test_hooks.nim",
            "import ../../../knower/tests/suites/fixtures_claims\n"),
        entry(DIRECTORY_KNOWER & "/tests/suites/test_claims_log.nim",
            "import ../../../overseer/tests/suites/fixtures\n"),
      ]
      importers = tree.importersByPath(directories)
    check projectsTest(directories, [DIRECTORY_OVERSEER & "/tests/suites/test_plan.nim"],
        importers) ==
      @[DIRECTORY_KNOWER, DIRECTORY_OVERSEER]  # suites of knower import folder of overseer suites
    check projectsTest(directories, [DIRECTORY_KNOWER & "/tests/suites/test_sums_exact.nim"],
        importers) ==
      @[DIRECTORY_KNOWER, DIRECTORY_OVERSEER]  # and overseer that of knower


  test "file that suite reads as it compiles selects project of that suite":
    # Case as found: change to figures of sample in `GUIDE.md` broke suite of knower.
    #   No run compiled that suite, so push run on `main` stayed green over red suite.
    let
      directories = [DIRECTORY_ALPHA, DIRECTORY_KNOWER, DIRECTORY_OVERSEER]
      tree = @[
        entry(DIRECTORY_ALPHA & "/tests/suites/test_all.nim",
            "const README = staticRead(\"../../README.md\")\n"),
        entry(DIRECTORY_OVERSEER & "/tests/suites/test_role.nim",
            "const PULL = staticRead(\"../../../../.github/pull_request_template.md\")\n"),
        entry(DIRECTORY_KNOWER & "/tests/suites/test_blocks.nim",
            "const GUIDE = staticRead(\"../../../../GUIDE.md\")\n" &
            "const FAR = staticRead(\"../../../../../GUIDE.md\")\n"),
      ]
      importers = tree.importersByPath(directories)
    check importers == {
      DIRECTORY_ALPHA & "/README.md": @[DIRECTORY_ALPHA],
      ".github/pull_request_template.md": @[DIRECTORY_OVERSEER],
      "GUIDE.md": @[DIRECTORY_KNOWER],
    }.toTable  # path that climbs past root names nothing
    check projectsTest(directories, ["GUIDE.md"], importers) == @[DIRECTORY_KNOWER]
    check projectsTest(directories, [".github/pull_request_template.md"], importers) ==
      @[DIRECTORY_OVERSEER]
    check projectsTest(directories, [DIRECTORY_ALPHA & "/README.md"], importers) ==
      @[DIRECTORY_ALPHA]  # record that suite of its own project reads
    for path in ["STYLE.md", "GUIDE.md.txt", DIRECTORY_ALPHA & "/PROVENANCE.md"]:
      check projectsTest(directories, [path], importers).len == 0  # file no source reads
    let imported = tree & @[entry(DIRECTORY_OVERSEER & "/src/form.nim",
      "from ../../knower/src/knower import isLog\n")]
    check projectsTest(directories, ["GUIDE.md"], imported.importersByPath(directories)) ==
      @[DIRECTORY_KNOWER, DIRECTORY_OVERSEER]  # importer of reader is selected too


  test "each suite of tree that reads sample of `GUIDE.md` keeps its read in sight of plan":
    # Read that moves behind expression names no file, so case as found could return in silence.
    let
      tree = ROOT.readTree
      importers = tree.importersByPath(tree.directoriesProject)
    check importers.getOrDefault("GUIDE.md") == @[DIRECTORY_KNOWER, DIRECTORY_OVERSEER]


  test "folder that suite reads as it runs selects project of that suite":
    # Case as found: no change of workflow or of template of subagent compiled suite reading it.
    let directories = [DIRECTORY_ALPHA, DIRECTORY_KNOWER, DIRECTORY_OVERSEER]
    for (path, reader) in [
      (".github/workflows/watch.yml", DIRECTORY_OVERSEER),
      (".claude/mods/m/hooks/register.ts", DIRECTORY_OVERSEER),
      (".claude/agents/builder.md", DIRECTORY_KNOWER),
    ]:
      check projectsTest(directories, [path]) == @[reader]
    for path in [".github/dependabot.yml", ".claude/agents.md", "x/.claude/agents/builder.md"]:
      check projectsTest(directories, [path]).len == 0  # beside folder, or below other one
    for (folder, _) in LUT_READER_BY_FOLDER: check dirExists(ROOT / folder)  # no dead row


  test "`README.md` of domain selects each project there that shows path of its page":
    # Case as found: domain gained page of its own, so path of each page gained second link.
    #   Drive of `rictadni` held that path has one, and no run of that change drove it.
    let
      other = CONTRIBUTOR & "/common/other"
      silent = DIRECTORY_ALPHA.parentDir & "/silent"
      tree = @[
        entry(DIRECTORY_ALPHA & "/alpha.nimble", TEXT_NIMBLE),
        entry(DIRECTORY_ALPHA & "/tools/page.nim", "let command = \"koch name-pages \"\n"),
        entry(silent & "/silent.nimble", TEXT_NIMBLE),
        entry(silent & "/tools/page.nim", "let command = \"koch build-home \"\n"),
        entry(other & "/other.nimble", TEXT_NIMBLE),
        entry(other & "/pages/index.html", "<!-- Copy what `koch name-pages` prints. -->\n"),
        entry(other & "/notes.md", "Run `koch name-pages`.\n"),
        entry(DIRECTORY_TEACHER & "/teacher.nimble", TEXT_NIMBLE),
        entry(DIRECTORY_TEACHER & "/app/path.nim",
          "## Copy rule of `curator/overseer/src/homes.nim`.\n"),
        entry(DIRECTORY_OVERSEER & "/overseer.nimble", TEXT_NIMBLE),
        entry(DIRECTORY_OVERSEER & "/src/command.nim", "const NAMES = [\"name-pages\"]\n"),
      ]
    for (path, selected) in {
      DIRECTORY_ALPHA.parentDir & "/README.md": @[DIRECTORY_ALPHA],
      other.parentDir & "/README.md": @[other],  # comment in page, beside copy by hand
      CURATOR & "/README.md": @[DIRECTORY_TEACHER],  # and never koch itself, which prints path
      "README.md": @[],
      DIRECTORY_ALPHA.parentDir & "/PROVENANCE.md": @[],
    }:
      checkpoint path
      check tree.jobs([path]).mapIt(it.directory) == selected

    # Judge each project of domain on real tree by its own files, and name none but case as found.
    #   Case as found: page of `tsicrepu` dropped its path, and suite that named it here failed once
    #       change of overseer ran it, on `main`.
    let
      real = ROOT.readTree
      readers = real.jobs([CONTRIBUTOR & "/bangu/README.md"]).mapIt(it.directory)
    check CONTRIBUTOR & "/bangu/rictadni" in readers
    for directory in real.directoriesProject:
      if not directory.startsWith(CONTRIBUTOR & "/bangu/"): continue
      let is_shown = real.anyIt(
        it.path.startsWith(directory & "/") and it.path.splitFile.ext in [".html", ".nim"] and
          ("name-pages" in it.content or "curator/overseer/src/homes.nim" in it.content)
      )
      checkpoint directory
      check (directory in readers) == is_shown


  test "knoller source selects no project requiring it as package, whose lock pins its commit":
    # Case as found (#888): assayer imported knoller by path.
    #   So it built from checkout of this repository alone.
    #   As package it compiles commit its lock pins, which change to knoller leaves as it is.
    let
      required = TEXT_NIMBLE & "requires \"knoller#11403468a97c0d3ae922182d894606e2688504e9\"\n"
      tree = @[
        entry(DIRECTORY_OVERSEER & "/overseer.nimble", TEXT_NIMBLE),
        entry(DIRECTORY_OVERSEER & "/src/overseer.nim", "import ../../knoller/src/knoller\n"),
        entry(DIRECTORY_KNOLLER & "/knoller.nimble", TEXT_NIMBLE),
        entry(DIRECTORY_IMPORTING & "/assayer.nimble", required),
        entry(DIRECTORY_IMPORTING & "/atlas.lock", "{}\n"),
        entry(DIRECTORY_IMPORTING & "/src/assayer/command.nim",
          "import knoller/[compilers, pins]\n"),
      ]
    for changed in [FILES_KNOLLER[0] & "/knoller/pins.nim", FILES_KNOLLER[1]]:
      let planned = tree.jobs([changed]).mapIt(it.directory)
      check DIRECTORY_OVERSEER in planned  # build script imports knoller by path
      check DIRECTORY_IMPORTING notin planned  # assayer compiles knoller its lock pins
    check tree.jobs([DIRECTORY_IMPORTING & "/atlas.lock"]).mapIt(it.directory) ==
      @[DIRECTORY_IMPORTING]  # lock moving to newer knoller compiles assayer
    let pathed = tree & @[entry(DIRECTORY_IMPORTING & "/src/assayer/runs.nim",
      "import ../../../knoller/src/knoller/compilers\n")]
    check DIRECTORY_IMPORTING in pathed.jobs([FILES_KNOLLER[0] & "/knoller/pins.nim"])
      .mapIt(it.directory)  # import by path, as found, compiles importer


  test "source of project selects each project importing it by path, and their importers":
    # Case as found (#832): lojban_tagger imports lojban_parser by relative path.
    #   Change to parser compiled no suite of tagger, so break of tagger merged unseen (#878).
    let
      parser = CONTRIBUTOR & "/ronri/parser"
      tagger = CONTRIBUTOR & "/ronri/tagger"
      reader = CONTRIBUTOR & "/ronri/reader"
      tree = @[
        entry(parser & "/parser.nimble", TEXT_NIMBLE),
        entry(parser & "/src/parser.nim", "import ./parser/[nif]\n"),
        entry(tagger & "/tagger.nimble", TEXT_NIMBLE),
        entry(tagger & "/src/tagger/runs.nim",
          "import std/strutils, tagger/../../../../parser/src/parser\n"),  # `..` inside path too
        entry(reader & "/reader.nimble", TEXT_NIMBLE),
        entry(reader & "/src/reader.nim", "from ../../tagger/src/tagger/runs import nil\n"),
      ]
    check tree.jobs([parser & "/src/parser/nif.nim"]).mapIt(it.directory) ==
      @[parser, reader, tagger]  # importer of importer too
    check tree.jobs([parser & "/parser.nimble"]).mapIt(it.directory) ==
      @[parser, reader, tagger]  # nimble file names pin
    check tree.jobs([tagger & "/src/tagger/runs.nim"]).mapIt(it.directory) == @[reader, tagger]
    check tree.jobs([parser & "/tests/suites/test_nif.nim"]).mapIt(it.directory) ==
      @[parser]  # suite alone, which no importer reads
    check tree.jobs([parser & "/PROVENANCE.md"]).len == 0  # record


  test "folder importer imports selects it, in each form of import, and comment none":
    # Case as found: `tools/lists.nim` of lojban_tagger imports `tools/lists` of lojban_parser.
    #   Its suite imports that tool, so change to that tool compiled no suite of tagger.
    let
      parser = CONTRIBUTOR & "/ronri/parser"
      tagger = CONTRIBUTOR & "/ronri/tagger"
      pinned = @[entry(parser & "/parser.nimble", TEXT_NIMBLE),
          entry(tagger & "/tagger.nimble", TEXT_NIMBLE)]
      tool = pinned & @[entry(tagger & "/tools/lists.nim", "import ../../parser/tools/lists\n")]
    check tool.jobs([parser & "/tools/lists.nim"]).mapIt(it.directory) == @[parser, tagger]
    check tool.jobs([parser & "/tests/test_lists.nim"]).mapIt(it.directory) ==
      @[parser]  # folder no importer imports
    for source in [
      "import\n  std/strutils,\n  ../../parser/src/parser\n",  # statement on several lines
      "import ../../parser/src/[\n  nif,\n  merge,\n]\n",  # list of modules in brackets
      "when defined(js): import ../../parser/src/parser\n",  # behind guard
      "import \"../../parser/src/parser\"\n",  # quoted path
      "include \"../../parser/src/parser.nim\"\n",  # include, which compiles what it names
    ]:
      let imported = pinned & @[entry(tagger & "/src/tagger.nim", source)]
      check imported.jobs([parser & "/src/parser.nim"]).mapIt(it.directory) == @[parser, tagger]
    for source in [
      "# import ../../parser/src/parser\n",  # comment
      "let path = \"../../parser/src/parser\"\n",  # string outside import
      "const page = \"\"\"\nimport ../../parser/src/parser\n\"\"\"\n",  # line of long string
    ]:
      let named = pinned & @[entry(tagger & "/src/tagger.nim", source)]
      check named.jobs([parser & "/src/parser.nim"]).mapIt(it.directory) == @[parser]


  test "path inside no project selects nothing by itself":
    check projectsTest(DIRECTORIES, ["CONSTITUTION.md"]).len == 0  # rules reach projects by stamp
    check projectsTest(DIRECTORIES, ["README.md", "LICENSE.md"]).len == 0  # root prose
    check projectsTest(DIRECTORIES, newSeq[string]()).len == 0  # empty change


  test "jobs carry each project's own pin, and skip project pinning none":
    let
      tree = treeGood()
      selected = tree.jobs([DIRECTORY_ALPHA & "/src/alpha.nim"])
    check selected.len == 1
    check selected[0].directory == DIRECTORY_ALPHA
    check selected[0].pin == PIN
    check tree.jobsAll.mapIt(it.directory) == DIRECTORIES_GOOD  # `--all` names every project
    let unpinned = tree.replaced(DIRECTORY_ALPHA & "/alpha.nimble", "requires \"nim >= 2.2.4\"\n")
    check unpinned.jobs([DIRECTORY_ALPHA & "/src/alpha.nim"]).len == 0  # nothing to install


  test "base is one given, else env `BASE`, else `origin/main`, and empty one counts as none":
    # Case as found: weekly run gives `BASE` empty, since no push stands before it (#2125).
    let (had, held) = (existsEnv("BASE"), getEnv("BASE"))
    defer:
      if had: putEnv("BASE", held) else: delEnv("BASE")
    for (given, stated, base) in [
      ("a1b2", "origin/x", "a1b2"), ("", "origin/x", "origin/x"), ("", "", "origin/main"),
      ("a1b2", "", "a1b2"),
    ]:
      putEnv("BASE", stated)
      checkpoint given & " " & stated
      check given.baseNamed == base
    delEnv("BASE")
    check baseNamed() == "origin/main"


  test "recent window runs what merged in it, or nothing at all":
    let root = repoTemp()
    defer: removeDir(root)
    let tree = treeGood()
    # Repository younger than window holds no commit to diff from, so it sweeps whole.
    check recentFor(root, tree, 7) == tree.jobsAll  # every project
    # Window holding no merge has nothing to find, so it compiles nothing.
    check recentFor(root, tree, 0).len == 0  # quiet week


  test "recent window skips record keeping its own prose whose stamp rows alone changed":
    # Case: weekly run plans through `pathsPlanned`, as each caller in `koch.nim` does.
    #   Reviewer of #1498 found no test holding that wiring.
    #   Domain: record of each project list names.
    proc planned(root: string; paths: openArray[string]; record: string): seq[string] =
      ## Commit each record now, then select projects that window of `DAYS_RECENT` compiles.
      for path in paths: root.writeInto(path, record)
      discard root.git("commit -q -am 'docs(project): change records'")
      recentFor(root, treeGood(), DAYS_RECENT).mapIt(it.directory)

    let
      root = repoTemp()
      paths = DIRECTORIES_PROSE_OWN.mapIt(it & "/PROVENANCE.md")
      stamped = RECORD_PROSE_OWN.replace("0000000000000000", "ffffffffffffffff")
    defer: removeDir(root)
    for path in paths: root.writeInto(path, RECORD_PROSE_OWN)
    discard root.git("add -A")
    putEnv("GIT_COMMITTER_DATE", "2000-01-01T00:00:00Z")  # older than any window
    discard root.git("commit -q -m 'docs(project): add records'")
    delEnv("GIT_COMMITTER_DATE")
    check root.planned(paths, stamped).len == 0  # re-stamp inside window
    check root.planned(paths, stamped.replace("ti\n", "ta\n")) ==
      DIRECTORIES_PROSE_OWN.sorted  # then prose


  test "koch declares what it needs, as the rule it enforces asks of every project":
    # No project here declares anything, so what comes back is koch's own alone.
    #   That makes this readable without running any project's subcommand.
    check systemRepository(".", treeGood(), newSeq[string]()) ==
      (
        packages: @["binutils", "coreutils", "curl", "git", "libbrotli1", "tar", "valgrind"],
        failed: newSeq[Finding](),
      )
    check SYSTEM_KOCH.mapIt(it[0]).deduplicate.len == SYSTEM_KOCH.len  # each package once
    for (package, why) in SYSTEM_KOCH:
      check package.len > 0
      check why.len > 0  # reason in field outlives one in comment (CONTRIBUTOR.md)
      check ' ' notin package  # subcommand prints bare names; reason would arrive as package name


  test "build script that fails is finding through tree, so `list-packages` cannot exit 0 (#934)":
    # Case: `koch list-packages` reads build scripts through tree form of `packagesSystem`.
    #   It reads them through `systemRepository` too, where it names no project.
    #   No suite read either form, so finding of build script that fails could drop there.
    #     Subcommand could then print nothing and exit 0 again.
    #   Domain: build script that prints and build script compiler refuses, each read through both
    #       forms.
    let root = createTempDir("delegations_", "_system")
    defer: removeDir(root)
    const
      prints = CONTRIBUTOR & "/ronri/prints"
      refuses = CONTRIBUTOR & "/ronri/refuses"
      dispatch =
        "case paramStr(1)\nof \"" & SUBCOMMAND_SYSTEM & "\": echo \"curl\"\nelse: quit(2)\n"
    let tree = @[
      entry(prints & "/" & FILE_SCRIPT, "import std/os\n" & dispatch),
      entry(refuses & "/" & FILE_SCRIPT, "import std/os\nimport lists_absent\n" & dispatch),
    ]
    for e in tree: root.writeInto(e.path, e.content)
    let (packages, failed) = packagesSystem(root, tree, [prints, refuses])
    check packages == @["curl"]  # build script that runs still declares
    check failed.mapIt(it.path) == @[refuses & "/" & FILE_SCRIPT]  # script that fails is named
    let whole = systemRepository(root, tree, [prints, refuses])
    check "git" in whole.packages and "curl" in whole.packages  # koch's own beside project's
    check whole.failed.mapIt(it.path) == @[refuses & "/" & FILE_SCRIPT]  # so subcommand exits 1


  test "build for Windows adds packages of its own subcommand, and selects project that carries it":
    # Domain: build script with both subcommands, with each one alone, and one whose subcommand for
    #     Windows fails.
    let root = createTempDir("delegations_", "_windows")
    defer: removeDir(root)
    const
      both = CONTRIBUTOR & "/ronri/both"
      one = CONTRIBUTOR & "/ronri/one"
      other = CONTRIBUTOR & "/ronri/other"
      fails = CONTRIBUTOR & "/ronri/fails"
      system = "import std/os\ncase paramStr(1)\nof \"" & SUBCOMMAND_SYSTEM & "\": echo \"curl\"\n"
      windows = "of \"" & SUBCOMMAND_SYSTEM_WINDOWS & "\": echo \"curl\\nbinutils\"\n"
    let tree = @[
      entry(both & "/" & FILE_SCRIPT, system & windows & "else: quit(2)\n"),
      entry(one & "/" & FILE_SCRIPT, system & "else: quit(2)\n"),
      entry(
        other & "/" & FILE_SCRIPT,
        "import std/os\ncase paramStr(1)\n" & windows & "else: quit(2)\n",
      ),
      entry(
        fails & "/" & FILE_SCRIPT,
        system & "of \"" & SUBCOMMAND_SYSTEM_WINDOWS & "\": quit(1)\nelse: quit(2)\n",
      ),
    ]
    for e in tree: root.writeInto(e.path, e.content)
    for (directory, is_windows, packages) in {
      both: (false, @["curl"]), both: (true, @["binutils", "curl"]), one: (true, @["curl"]),
      other: (true, @["binutils", "curl"]),
    }.mapIt((it[0], it[1][0], it[1][1])):
      let read = packagesProject(root, tree, directory, is_windows)
      check read.packages == packages  # package named twice is asked for once
      check read.failed.len == 0
    let failing = packagesProject(root, tree, fails, is_windows = true)
    check failing.failed.mapIt(it.path) == @[fails & "/" & FILE_SCRIPT]  # so koch exits 1 (#934)
    let jobs = @[Job(directory: both, pin: PIN), Job(directory: one, pin: PIN)]
    check tree.carryingOnly(jobs, SUBCOMMAND_SYSTEM_WINDOWS).mapIt(it.directory) == @[both]


  test "plan renders as matrix entries CI reads":
    let node = parseJson(treeGood().jobs([DIRECTORY_ALPHA & "/src/alpha.nim"]).render)
    check node.kind == JArray
    check node.len == 1
    check node[0]["dir"].getStr == DIRECTORY_ALPHA
    check node[0]["nim"].getStr == PIN
    check node[0]["kind"].getStr == "version"  # CI branches on this
    check treeGood().jobs(newSeq[string]()).render == "[]"  # empty plan skips matrix

    # Non-ASCII domain folder survives JSON, since matrix reads path back verbatim.
    let built = @[Job(directory: "p", pin: COMMIT)]
    check parseJson(built.render)[0]["kind"].getStr == "commit"  # built from source

    let accented = @[Job(directory: "contributor/síncopa/dance_ontology", pin: "2.2.6")]
    check parseJson(accented.render)[0]["dir"].getStr ==
      "contributor/síncopa/dance_ontology"
