## Replicate layout rules of `layout.nim` header, CURATOR.md and CONTRIBUTOR.md.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../../knoller/src/knoller
import ../../src/[domains, findings, layout, toolchain]
import ./fixtures


func paths(tree: Tree): seq[string] =
  ## Read finding paths of tree.
  tree.checkLayout.mapIt(it.path)


func messages(tree: Tree): seq[string] =
  ## Read finding messages of tree.
  tree.checkLayout.mapIt(it.brief)



suite "Layout":
  test "good tree passes and lists projects under both roots":
    check treeGood().checkLayout.len == 0  # fixture is smallest passing tree
    check treeGood().directoriesProject == DIRECTORIES_GOOD  # sorted project directories


  test "root holds only listed entries":
    check (treeGood() & @[entry("NOTES.md", "x\n")]).paths == @["NOTES.md"]  # root file
    for path in ["skills-lock.json", ".agents/skills/x/SKILL.md"]:
      check path in (treeGood() & @[entry(path, "x\n")]).paths  # installer of skills leaves both
    check (treeGood() & @[entry("NOTES.md", "x\n")]).checkLayout[0].rule == "koch.root-layout"
    check (treeGood() & @[entry("COORDINATOR.md", "# Coordinator\n")]).paths.len == 0  # prompt
    check (treeGood() & @[entry("tools/x.nim", "x\n")]).paths == @["tools/x.nim"]  # root directory


  test "root folders and domain folders hold README.md and folders only":
    check (treeGood() & @[entry("curator/stray.nim", "x\n")]).messages ==
      @["curator root holds README.md and project folders only; got `stray.nim`"]  # curator
    check (treeGood() & @[entry("curator/stray.nim", "x\n")]).checkLayout
      .anyIt(it.rule == "koch.entry-index")
    check (treeGood() & @[entry("contributor/stray.nim", "x\n")]).messages ==
      @["contributor root holds README.md and domain folders only; got `stray.nim`"]  # root
    check (treeGood() & @[entry("contributor/ronri/stray.nim", "x\n")]).messages ==
      @["domain folder holds README.md and project folders only; got `stray.nim`"]  # domain


  test "unregistered domain is reported and never becomes project":
    let tree = treeGood() & @[entry("contributor/nowhere/alpha/README.md", "# x\n")]
    check tree.messages == @["domain folder outside registry; got `nowhere`"]  # named
    check tree.checkLayout.anyIt(it.rule == "koch.domain-registry")
    check tree.directoriesProject == DIRECTORIES_GOOD  # silent skip would hide project


  test "curator folder outside registry of curator projects is reported (#1248)":
    # `curator/<project>` reads as rest branch only where registry names project.
    #   So folder outside it would let work branch of root curator, named as it, take commits.
    let tree = treeGood() & @[entry("curator/nowhere/README.md", "# x\n")]
    check tree.messages.anyIt(it.startsWith("curator project outside registry; got `nowhere`"))
    check tree.checkLayout.anyIt(it.rule == "koch.curator-registry")
    for project in PROJECTS_CURATOR:  # each registered project, exhaustive
      check not (treeGood() & @[entry("curator/" & project & "/README.md", "# x\n")])
        .checkLayout.anyIt(it.rule == "koch.curator-registry")


  test "unregistered kind is finding naming registry, under curator too":
    let found = (treeGood() & @[entry("curator/overseer/data.csv", "")]).checkLayout
    check found.len == 1 and "curator/overseer/src/kinds.nim" in found[0].brief  # VI.5
    check found.anyIt(it.rule == "koch.file-kind")
    check found[0].brief.endsWith(
      "got `data.csv`; help: register it in `curator/overseer/src/kinds.nim`",
    )  # IV.4 echo value


  test "Shell lives only where hooks live":
    check (treeGood() & @[entry(".claude/hooks.sh", "#!/bin/sh\n")]).checkLayout.len == 0  # glue
    check (treeGood() & @[entry(".githooks/pre-push", "#!/bin/sh\n")]).checkLayout.len == 0  # git
    let script = DIRECTORY_ALPHA & "/tools/run.sh"
    check (treeGood() & @[entry(script, "#!/bin/sh\n")]).messages ==
      @["shell is hook glue of curator, and lives only in `.claude/` or `.githooks/` " &
        "(CONTRIBUTOR.md, The language is Nim); got `" & script & "`"]  # project script
    check (treeGood() & @[entry(script, "#!/bin/sh\n")]).checkLayout
      .anyIt(it.rule == "koch.shell-place")


  test "build output and vendored source stay untracked at any depth":
    for directory in ["build", "dependencies", "node_modules"]:
      let
        path = "contributor/ronri/alpha/" & directory & "/x.nim"
        found = (treeGood() & @[entry(path, "")]).checkLayout
      check found.anyIt("Article XI.3" in it.brief and it.path == path)
      check found.anyIt(it.rule == "koch.tracked-build" and it.path == path)
    let module = (treeGood() & @[entry("curator/overseer/src/dependencies.nim", "")]).checkLayout
    check not module.anyIt("XI.3" in it.brief)  # file named so is no directory


  test "project folder names follow grammar under both roots":
    for directory in ["contributor/ronri/Beta", "curator/Beta"]:  # both roots
      let found = (treeGood() & entriesProject(directory, "x")).checkLayout
      check found.len == 6 and found.allIt("`Beta`" in it.brief)  # every file flagged
      check found.anyIt(it.rule == "koch.project-name")


  test "project shape is complete under both roots":
    for directory in [DIRECTORY_ALPHA, DIRECTORY_OVERSEER]:  # both roots, exhaustive
      for file in FILES_PROJECT:  # 3 files
        let path = directory & "/" & file
        check treeGood().without(path).paths == @[path]  # each missing file is one finding
      check treeGood().without(directory & "/tests/tall.nim").paths ==
        @[directory & "/tests"]  # tests
      let nimble = directory & "/" & directory.nameProject & EXTENSIONS[Dialect.Package]
      check treeGood().without(nimble).paths == @[nimble]  # nimble file required
      let
        probes = directory & "/tests/probes.nim"
        found = treeGood().without(probes).checkLayout
      check found.mapIt((it.path, it.rule)) == @[(probes, "koch.project-probes")]  # VII.14


  test "project that nobody runs holds no probe, and file of probes is no test":
    # Case: `curator/wayfarer` is text of charter, and its code is example inside that text.
    let unrun = treeGood() & entriesProject("curator/wayfarer", "x")
    check unrun.without("curator/wayfarer/tests/probes.nim").paths.len == 0
    # List stays this short, since project never joins it to clear its finding (duty 3).
    check DIRECTORIES_UNPROBED == ["curator/wayfarer"]
    # Domain: each other project keeps its finding, as example project does, and `alpha` above.
    let run = treeGood() & entriesProject("curator/teacher", "x")
    check run.without("curator/teacher/tests/probes.nim").paths ==
      @["curator/teacher/tests/probes.nim"]


  test "project with page names its languages in code, and mock-up needs none":
    const declared = "type Language {.pure.} = enum English\n"
    func with(tree: Tree, path, content: string): Tree = tree & @[entry(path, content)]
    # Domain: page of project under either root, and at any depth of its folder.
    for page in [
      DIRECTORY_ALPHA & "/pages/view.html", DIRECTORY_ALPHA & "/pages/deep/view.html",
      DIRECTORY_OVERSEER & "/pages/view.html",
    ]:
      let paged = treeGood().with(page, "<p>Text</p>\n")
      check paged.checkLayout.mapIt((it.path, it.rule)) == @[(page, "koch.words-table")]  # XIII.1
      check paged.with(page.replace("view", "wide"), "<p>Text</p>\n").paths == @[page]  # first

    # Domain: each place that can name enum, declared or imported, and each that proves nothing.
    let
      page = DIRECTORY_ALPHA & "/pages/view.html"
      paged = treeGood().with(page, "<p>Text</p>\n")
    for (path, content, is_held) in {
      "/app/words.nim": (declared, true),
      "/src/tests/words.nim": (declared, true),
      "/src/alpha/view.nim": ("import ../words\nlet shown = Language.English\n", true),
      "/app/colour.nim": ("const INK = \"#111\"; type Language = enum English\n", true),
      "/app/plain.nim": ("## Language of page.\ndiscard  # Language\n", false),
      "/app/block.nim": ("#[ Hold\n  Language. ]#\ndiscard\n", false),
      "/app/cited.nim": ("echo \"The Complete Lojban Language\"\n", false),
      "/app/long.nim": ("echo \"\"\"\n  Language\n\"\"\"\n", false),
      "/app/longer.nim": ("type LanguageShown = enum English\n", false),
      "/app/words.ts": ("enum Language { English }\n", false),
      "/tests/suites/test_words.nim": ("discard Language.English\n", false),
    }.mapIt((it[0], it[1][0], it[1][1])):
      check paged.with(DIRECTORY_ALPHA & path, content).paths.filterIt(it == page).len ==
        (if is_held: 0 else: 1)

    # Enum of other project holds none, not even where its name opens with name of this one.
    for other in [DIRECTORY_OVERSEER, DIRECTORY_ALPHA & "_two"]:
      check page in paged.with(other & "/src/words.nim", declared).paths
    check treeGood().with(DIRECTORY_ALPHA & "/mockups/try.html", "<p>Text</p>\n").paths.len == 0


  test "project may nest source directories to any depth":
    let deep = treeGood() & @[
      entry(DIRECTORY_ALPHA & "/app/app.nim", "## Drive app.\n\ndiscard\n"),
      entry(DIRECTORY_ALPHA & "/design/rules.nim", "## Hold rules.\n\ndiscard\n"),
      entry(DIRECTORY_ALPHA & "/src/alpha/draw/body.nim", "## Draw body.\n\ndiscard\n"),
      entry(DIRECTORY_ALPHA & "/tools/build.nim", "## Build pages.\n\ndiscard\n"),
    ]
    check deep.checkLayout.len == 0  # depth inside project is project's own business
    check deep.directoriesProject == DIRECTORIES_GOOD  # nesting adds no project


  test "nimble file is named after project and packages demand lock":
    let other = DIRECTORY_ALPHA & "/other.nimble"
    check (treeGood() & @[entry(other, TEXT_NIMBLE)]).messages ==
      @["nimble file not named after project; expect `" & DIRECTORY_ALPHA & "/alpha.nimble`"]
    check (treeGood() & @[entry(other, TEXT_NIMBLE)]).checkLayout
      .anyIt(it.rule == "koch.project-files")
    let
      nimble = DIRECTORY_ALPHA & "/alpha.nimble"
      requiring = treeGood().replaced(nimble, TEXT_NIMBLE & "requires \"malebolgia\"\n")
    check requiring.paths == @[DIRECTORY_ALPHA & "/atlas.lock"]  # lock demanded
    check requiring.messages[0].endsWith("got `malebolgia`; help: run `atlas pin`")  # package named
    check requiring.checkLayout[0].rule == "koch.missing-lock"
    check (requiring & @[entry(DIRECTORY_ALPHA & "/atlas.lock", "{}\n")]).checkLayout.len == 0  # ok


  test "nimble file of path is that of project holding it, and path at root takes none":
    # Knoller reads tests, stubs and umbrella below folder of this file.
    #   Its name names umbrella (#886).
    #   Domain: source, suite and umbrella of project under each root, and root.
    for (path, nimble) in [
      (DIRECTORY_ALPHA & "/src/alpha.nim", DIRECTORY_ALPHA & "/alpha.nimble"),  # umbrella
      (DIRECTORY_ALPHA & "/tests/suites/test_a.nim", DIRECTORY_ALPHA & "/alpha.nimble"),
      (DIRECTORY_OVERSEER & "/src/overseer/a.nim", DIRECTORY_OVERSEER & "/overseer.nimble"),
      ("koch.nim", ""),  # root lies in no project
      ("curator/README.md", ""),
    ]:
      check path.nimbleProject == nimble


  test "top-level glossary is required":
    check treeGood().without("GLOSSARY.md").paths == @["GLOSSARY.md"]  # required at root
    check treeGood().without("GLOSSARY.md").messages == @["top-level glossary missing"]  # named
    check treeGood().without("GLOSSARY.md").checkLayout.anyIt(it.rule == "koch.root-views")


  test "entry file stands at root, and CLAUDE.md imports it on line of its own, outside code":
    # Claude Code loads no import in code, and repository writes each path in backticks.
    #   So import in code span would load nothing.
    #   No suite runs on change to `CLAUDE.md` alone.
    #   Domain:
    #     Import missing, of other file, in code span, in fence, and indented as code.
    #     Entry file missing, beside `CLAUDE.md` or without it.
    const
      absent = "`CLAUDE.md` imports entry file on line `@AGENTS.md` of its own, outside code, " &
        "as Claude Code loads no import in code"
      lacking = [
        "# Claude Code\n\nRead rules.\n",  # none
        "# Claude Code\n\n@README.md\n",  # other file
        "# Claude Code\n\n`@AGENTS.md`\n",  # code span
        "# Claude Code\n\n```md\n@AGENTS.md\n```\n",  # fence
        "# Claude Code\n\n    @AGENTS.md\n",  # indented, so code
      ]
    for text in lacking:
      check treeGood().replaced("CLAUDE.md", text).messages == @[absent]
      check treeGood().replaced("CLAUDE.md", text).checkLayout.anyIt(it.rule == "koch.entry-file")
    check treeGood().replaced("CLAUDE.md", "# Claude Code\n\n@AGENTS.md\n").checkLayout.len == 0
    check treeGood().without("CLAUDE.md").checkLayout.len == 0  # Claude Code reads entry itself
    check treeGood().without("AGENTS.md").messages == @["entry file missing"]
    check treeGood().without("CLAUDE.md").without("AGENTS.md").messages ==
      @["entry file missing"]  # each harness reads it, Claude Code too


  test "committed pages live in page directories only":
    for directory_page in DIRECTORIES_PAGE:  # 2 directories, exhaustive
      let inside = treeGood() & @[
        entry(
          DIRECTORY_ALPHA & "/" & directory_page & "/index.html",
          "<!doctype html>\n<p>x</p>\n",
        ),
        entry(DIRECTORY_OVERSEER & "/" & directory_page & "/deep/frame.svg", "<svg></svg>\n"),
        entry(DIRECTORY_ALPHA & "/app/words.nim", "type Language = enum English\n"),  # XIII.1
      ]
      check inside.checkLayout.len == 0  # page in its place, at any depth
    let stray = treeGood() & @[entry(DIRECTORY_ALPHA & "/design/stray.html", "<p>x</p>\n")]
    check stray.checkLayout.len == 1  # page elsewhere inside project
    check "`pages/` or `mockups/`" in stray.checkLayout[0].brief  # names both
    check stray.checkLayout.anyIt(it.rule == "koch.page-place")
    let orphan = treeGood() & @[entry(CONTRIBUTOR & "/ronri/README.html", "<p>x</p>\n")]
    check orphan.checkLayout.anyIt("page outside" in it.brief)  # page outside any project


  test "README files are derived views":
    let stripped = textReadme().replace("| ronri | ronri | Computing. |\n", "")
    check treeGood().replaced("README.md", stripped).paths == @["README.md"]  # row missing
    for root in ROOTS:  # 2 roots, exhaustive
      let path = root & "/README.md"
      check treeGood().without(path).paths == @[path]  # README missing
      check treeGood().replaced(path, "# Other\n").paths == @[path]  # heading
    for d in DOMAINS:  # 5 domains, exhaustive
      let path = CONTRIBUTOR & "/" & d.folder & "/README.md"
      check treeGood().without(path).paths == @[path]  # README missing
      check treeGood().replaced(path, "# Other\n\n" & d.theme & "\n").paths == @[path]  # heading
      check treeGood().without(path).checkLayout[0].rule == "koch.domain-views"
      check treeGood().replaced(path, "# " & d.name & "\n\nOther.\n").paths == @[path]  # theme
