## Replicate list of `prose_own.nim` header: projects whose prose stays in their own language.
##   Check holds each entry to tree (VI.5, VI.8).

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]
import ../../src/[domains, findings, prose_own, toolchain]
import ./fixtures


const SUITE = "tests/suites/test_prose_own.nim"
  ## Locate suite entry names, relative to its project.



suite "Article VI":
  test "VI.5, VI.8 path inside listed project keeps its own prose, at any depth, and no other":
    for path in [
      DIRECTORY_PARSER & "/README.md",
      DIRECTORY_PARSER & "/src/lojban_parser/prose.nim",
      DIRECTORY_PARSER & "/" & SUITE,
    ]:
      check path.isProseOwn  # record, source and suite alike
    for path in [
      DIRECTORY_TAGGER & "/README.md",
      DIRECTORY_PARSER & "_extra/README.md",
      CONTRIBUTOR & "/bangu/README.md",
      DIRECTORY_PARSER,
      "README.md",
    ]:
      check not path.isProseOwn  # other project, longer name, domain index, bare folder, root

    # Name each project ruled, since fixture tree follows list, and so misses entry that goes.
    var names: seq[string]
    for entry in PROJECTS_PROSE_OWN: names.add entry.directory.lastPathPart
    check names == @["ricysoho", "rictaigau"]  # #818, #1643


  test "VI.5, VI.8 entry whose project tree lacks is finding at list, naming its directory":
    let
      listed = ProjectProseOwn(
        directory: DIRECTORY_PARSER,
        issue: 818,
        suite: SUITE,
      )
      found = entriesProject(DIRECTORY_ALPHA, "x").checkProjectsProseOwn([listed])
      held = entriesProject(DIRECTORY_PARSER, "x")
        .with(entry(DIRECTORY_PARSER & "/" & SUITE, "## Hold prose.\n"))
    check held.checkProjectsProseOwn([listed]).len == 0  # project and its suite stand
    check found.mapIt((it.path, it.line)) == @[(PATH_PROSE_OWN, 0)]  # entry is what to change
    check found[0].brief.endsWith(
      "got `" & DIRECTORY_PARSER & "`; help: remove its entry, or name project where it moved",
    )  # IV.4 echo value
    check found.anyIt(it.rule == "koch.own-prose")


  test "VI.5, VI.8 suite of entry is finding where tree lacks it, at that suite":
    let
      listed = ProjectProseOwn(
        directory: DIRECTORY_PARSER,
        issue: 818,
        suite: SUITE,
      )
      tree = entriesProject(DIRECTORY_PARSER, "x")
      found = tree.checkProjectsProseOwn([listed])
    check found.mapIt(it.path) == @[DIRECTORY_PARSER & "/" & SUITE]  # inside project (duty 3)
    check found[0].brief.endsWith(
      "got `" & DIRECTORY_PARSER & "/" & SUITE & "`; help: write it, since entry of `" &
        PATH_PROSE_OWN & "` names it",
    )
    let written = tree.with(entry(DIRECTORY_PARSER & "/" & SUITE, "## Hold prose.\n"))
    check written.checkProjectsProseOwn([listed]).len == 0  # suite present
    let elsewhere = tree.with(entry(DIRECTORY_OVERSEER & "/" & SUITE, "## Hold prose.\n"))
    check elsewhere.checkProjectsProseOwn([listed]).len == 1  # same name elsewhere holds none


  test "VI.5, VI.8 path finding at list names is path of this module":
    # Finding on entry whose project tree lacks names `PATH_PROSE_OWN`.
    #   Moved module would leave it naming file that does not exist, and each test above would
    #       still pass.
    let root = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
    check fileExists(root / PATH_PROSE_OWN)  # constant leads to this module
