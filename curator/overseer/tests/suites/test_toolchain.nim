## Replicate per-project pin and checker version rules of CURATOR.md duty 8.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]
import ../../src/[findings, toolchain]
import ./fixtures


const PATH_OTHER = ".github/workflows/role.yml"
  ## Locate second workflow installing compiler; checker's own is `PATH_WORKFLOW`.



suite "Toolchain":
  test "project without exact pin is finding, naming what it holds":
    check checkPin("p/p.nimble", TEXT_NIMBLE).len == 0  # exact pin passes
    let found = checkPin("p/p.nimble", "requires \"nim >= 2.2.4\"\n")
    check found.len == 1
    check found[0].path == "p/p.nimble"
    check found[0].brief.endsWith("got `nim >= 2.2.4`")  # Article IV.4 echoes value


  test "pin is written `nim == <pin>` alone, though knoller reads `nim#<commit>` too":
    check checkPin("p/p.nimble", "requires \"nim == " & COMMIT & "\"\n").len == 0  # duty 8
    let found = checkPin("p/p.nimble", "requires \"nim#" & COMMIT & "\"\n")
    check found.len == 1  # one form, which `.claude/hooks.sh` reads as text
    check found[0].brief.endsWith("got `nim#" & COMMIT & "`")
    check found.anyIt(it.rule == "koch.compiler-pin")
    check checkPin("p/p.nimble", "requires \"Nim#" & COMMIT & "\"\n").len == 1  # any case


  test "checker version is read from workflow, quotes either way":
    check TEXT_WORKFLOW.versionWorkflow == some(PIN)  # single quotes
    check versionWorkflow("  NIM_VERSION: \"2.2.6\"\n") == some("2.2.6")  # double quotes
    check versionWorkflow("  NIM_VERSION: 2.2.6\n") == some("2.2.6")  # bare
    check versionWorkflow("name: check\n").isNone  # absent


  test "checker pins version, never commit":
    let found = checkVersionChecker(PATH_WORKFLOW, TEXT_WORKFLOW, COMMIT)
    check found.len == 1  # setup action installs releases; every job waits on checker
    check found[0].brief.endsWith("got `" & COMMIT & "`")
    check found.anyIt(it.rule == "koch.checker-pin")
    check checkVersionChecker(PATH_OTHER, TEXT_WORKFLOW, COMMIT).len == 0  # named once


  test "every workflow stating version must equal checker project pin":
    for path in [PATH_WORKFLOW, PATH_OTHER]:  # checker's own, and second installing compiler
      check checkVersionChecker(path, TEXT_WORKFLOW, PIN).len == 0  # agreement
      let drifted = checkVersionChecker(path, TEXT_WORKFLOW, "2.2.6")
      check drifted.len == 1  # drift
      check drifted[0].path == path  # points at file that drifted
      check drifted[0].rule == "koch.checker-version"
    # Absent key: checker's own must state version; workflow installing no compiler states none.
    check checkVersionChecker(PATH_WORKFLOW, "name: check\n", PIN).len == 1  # unstated
    check checkVersionChecker(PATH_OTHER, "name: role\n", PIN).len == 0  # left alone


  test "each project that koch compiles by path pins checker version":
    check PROJECTS_IMPORTED == [
      DIRECTORY_KNOLLER, DIRECTORY_CRIER, DIRECTORY_BOUNCER, DIRECTORY_KNOWER, DIRECTORY_TALLIER
    ]
    for path in [
      DIRECTORY_KNOLLER & "/knoller.nimble",
      DIRECTORY_CRIER & "/crier.nimble",
      DIRECTORY_BOUNCER & "/bouncer.nimble",
      DIRECTORY_KNOWER & "/knower.nimble",
      DIRECTORY_TALLIER & "/tallier.nimble",
    ]:
      check checkPinImported(path, some(PIN), some(PIN)).len == 0  # agreement
      let drifted = checkPinImported(path, some("2.2.6"), some(PIN))
      check drifted.len == 1  # drift
      check drifted[0].path == path  # points at nimble file of project imported
      check drifted[0].brief.endsWith("got `2.2.6`; expect `" & PIN & "`")  # IV.4 echoes value
      check drifted.anyIt(it.rule == "koch.imported-pin")
      check checkPinImported(path, none(string), some(PIN)).len == 0  # absent is layout's finding
      check checkPinImported(path, some(PIN), none(string)).len == 0  # checker unpinned, same
