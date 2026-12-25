## Replicate scope rules of `scope.nim` header and CONTRIBUTOR.md boundaries.

{.experimental: "strictFuncs".}

import std/[sequtils, sets, strutils, tables, unittest]
import ../../src/[domains, findings, scope]
import ./fixtures


const OUTSIDE = @[
  "README.md", "curator/overseer/src/overseer.nim", "curator/teacher/README.md",
  "contributor/ronri/beta/x.nim", "contributor/bangu/other/x.nim",
]
  ## List paths outside `contributor/<domain>/alpha/` for every domain.



suite "Scope":
  test "main passes every path":
    check checkScope(MAIN, OUTSIDE).len == 0  # main is merge target


  test "contributor branch confined to project prefix":
    for d in DOMAINS:  # 5 domains, exhaustive
      let
        prefix = "contributor/" & d.folder & "/alpha/"
        inside = @[prefix & "x.nim", prefix & "tests/t.nim"]
      check checkScope("contributor/" & d.folder & "/alpha/work", inside).len == 0  # inside
      let found = checkScope("contributor/" & d.folder & "/alpha/work", inside & OUTSIDE)
      check found.mapIt(it.path) == OUTSIDE  # each outside path named
      check found.allIt(it.rule == "koch.branch-scope")
      check found.allIt(it.brief == "path outside branch scope `" & prefix & "`")  # prefix
    check checkScope("contributor/ronri/alpha/work", ["contributor/ronri/alpha_2/x.nim"]).len ==
      1  # prefix is whole folder


  test "curator project branch confined to its folder":
    let paths = [
      "curator/overseer/src/x.nim", "README.md", "curator/teacher/README.md",
      "contributor/ronri/alpha/x.nim", "curator/overseer_2/x.nim",
    ]
    let found = checkScope("curator/overseer/work", paths)
    check found.mapIt(it.path) == paths[1 .. ^1].toSeq  # everything but its own folder
    check found.allIt(it.brief == "path outside branch scope `curator/overseer/`")  # prefix


  test "branch outside grammar is one finding naming branch":
    for branch in ["claude/setup", "ronri/alpha/work"]:  # harness name, old form
      let found = checkScope(branch, ["README.md"])
      check found.len == 1 and found[0].path.len == 0  # branch-level
      check found[0].brief.endsWith("got `" & branch & "`")  # IV.4 echo value
      check found.anyIt(it.rule == "koch.branch-name")


  test "curator writes only records inside contributor project":
    # Rules propagation reaches every project; it does not reach their code.
    let records = [
      CONTRIBUTOR & "/ronri/alpha/PROVENANCE.md",
      CONTRIBUTOR & "/ronri/alpha/GLOSSARY.md",
      CONTRIBUTOR & "/ronri/alpha/README.md",
    ]
    check checkScope("curator/rules", records).len == 0  # stamp, terms, invalidated prose

    # Indexes above project are curator's outright, per repository map and duty 6.
    #   Duty 6 has curator write domain README whenever domain is added.
    check checkScope("curator/rules", [CONTRIBUTOR & "/README.md"]).len == 0
    check checkScope("curator/rules", [CONTRIBUTOR & "/ronri/README.md"]).len == 0
    check checkScope("curator/rules", ["CONTRIBUTOR.md", "koch.nim"]).len == 0  # own files
    check checkScope("curator/rules", [CURATOR & "/overseer/src/scope.nim"]).len == 0  # own root

    # Contributor's code stays contributor's, even for curator propagating rule.
    for path in [
      CONTRIBUTOR & "/ronri/alpha/src/alpha.nim",
      CONTRIBUTOR & "/ronri/alpha/tests/tall.nim",
      CONTRIBUTOR & "/ronri/alpha/alpha.nimble",
      CONTRIBUTOR & "/ronri/alpha/pages/index.html",
    ]:
      let found = checkScope("curator/rules", [path])
      check found.len == 1
      check found[0].path == path

    # Project branches are unaffected: their prefix already decides.
    check checkScope(
      "contributor/ronri/alpha/work", [CONTRIBUTOR & "/ronri/alpha/src/alpha.nim"]
    ).len == 0


  test "content-preserving move is exempt for curator root alone":
    let
      alpha = CONTRIBUTOR & "/ronri/alpha/src/alpha.nim"
      beta = CONTRIBUTOR & "/ronri/alpha/src/beta.nim"
    check checkScope("curator/rules", [alpha]).len == 1  # edit to contributor code is finding
    check checkScope("curator/rules", [alpha], [alpha]).len == 0  # same path moved is not
    check checkScope("curator/rules", [alpha, beta], [alpha]).mapIt(it.path) ==
      @[beta]  # exemption covers moved path alone
    # Move never widens project branch: its prefix decides before exemption is read.
    check checkScope("contributor/ronri/beta/work", [alpha], [alpha]).len == 1  # other project
    check checkScope("curator/overseer/work", [alpha], [alpha]).len == 1  # curator project


  test "finding inside project blocks only branch of role that owns it (D1 a of #871)":
    # Check that reddens project lands at once, and project clears finding in its next pull
    #     request.
    #   Finding outside every project, or propagation, blocks each branch.
    let
      source = finding(CONTRIBUTOR & "/ronri/alpha/src/alpha.nim", 4, "Broke.")
      record = finding(CONTRIBUTOR & "/ronri/alpha/PROVENANCE.md", 9, "Count in prose.")
      stamp = finding(CONTRIBUTOR & "/ronri/alpha/PROVENANCE.md", 0, "Stale.", true)
      index = finding(CONTRIBUTOR & "/ronri/README.md", 1, "Broke.")
      own = finding(CURATOR & "/overseer/src/scope.nim", 2, "Broke.")
      other = finding(CURATOR & "/knoller/src/knoller.nim", 3, "Broke.")
      root = finding("koch.nim", 7, "Broke.")
      branch_level = finding("", 0, "Broke.")
      found = @[source, record, stamp, index, own, other, root, branch_level]

    # Root curator owns each curator project, and holds contributor projects alone.
    var (held, blocking) = splitHeld("curator/rules", found)
    check held == @[source, record]  # project's code and records alike
    check blocking == @[stamp, index, own, other, root, branch_level]

    # Curator of one project holds other curator projects too.
    (held, blocking) = splitHeld("curator/overseer/work", found)
    check held == @[source, record, other]
    check blocking == @[stamp, index, own, root, branch_level]

    # Contributor blocks on its own project, and holds every other one.
    (held, blocking) = splitHeld("contributor/ronri/alpha/work", found)
    check held == @[own, other]
    check blocking == @[source, record, stamp, index, root, branch_level]
    (held, blocking) = splitHeld("contributor/ronri/beta/work", found)
    check held == @[source, record, own, other]
    check blocking == @[stamp, index, root, branch_level]  # propagation stays curator's

    # Main holds each project, so check that landed leaves it green.
    (held, blocking) = splitHeld("main", found)
    check held == @[source, record, own, other]
    check blocking == @[stamp, index, root, branch_level]
    for branch in [
      "curator/rules", "curator/overseer/work", "contributor/ronri/alpha/work",
      "contributor/ronri/beta/work",
    ]:  # main holds what any branch holds, so green branch merges into green main
      check splitHeld(branch, found).held.allIt(it in held)

    # Branch outside grammar holds nothing, so its scope finding still blocks.
    check splitHeld("claude/setup", found).held.len == 0


  test "finding on line branch changed blocks it wherever it lies (D1 a of #876)":
    # Case as found: curator writes long sentence into contributor record.
    #   There check that landed left finding on line curator did not change.
    let
      record = CONTRIBUTOR & "/ronri/alpha/README.md"
      written = finding(record, 12, "Sentence must hold at most 25 words.")
      landed = finding(record, 30, "Line exceeds 100 characters.")
      whole = finding(record, 0, "File holds no heading.")  # whole file, on no line
      owned = {record: [12].toHashSet}.toTable
    let (held, own) = splitHeld("curator/rules", [written, landed, whole], owned)
    check own == @[written]
    check held == @[landed, whole]
    check splitHeld("curator/rules", [written, landed]).held.len == 2  # branch changed nothing


  test "path outside branch scope blocks wherever it lies":
    # Scope finding is branch's own change, which no project clears, as on runner's `check-scope`.
    #   Case as found: contributor branch writing into other project.
    for (branch, path) in [
      ("contributor/ronri/beta/work", CONTRIBUTOR & "/ronri/alpha/README.md"),
      ("curator/overseer/work", CURATOR & "/knoller/src/knoller.nim"),
      ("curator/rules", CONTRIBUTOR & "/ronri/alpha/src/alpha.nim"),  # curator writing code
    ]:
      let found = checkScope(branch, [path])
      check found.len == 1
      check splitHeld(branch, found).held.len == 0


  test "curator move changes lock line naming nimble copy, and nothing else":
    # Case held: move of `rga_visualiser` to `pga_visualiser` renames nimble file after folder.
    #   Yet `atlas.lock` stored `"filename": "rga_visualiser.nimble"`, which `atlas rep` writes
    #       back.
    #   No order of two branches moved both (#631).
    #   Domain: that line to new name, to other name, unchanged, beside second edit, in place.
    #     Domain also holds file other than lock.
    let
      alpha = CONTRIBUTOR & "/ronri/alpha/atlas.lock"
      beta = CONTRIBUTOR & "/ronri/beta/atlas.lock"
      lock_alpha = lockWith(TEXT_NIMBLE).replace("\"teacher.nimble\"", "\"alpha.nimble\"")
      lock_beta = lock_alpha.replace("\"alpha.nimble\"", "\"beta.nimble\"")
      lock_gamma = lock_alpha.replace("\"alpha.nimble\"", "\"gamma.nimble\"")
    check isLockMoved(alpha, beta, lock_alpha, lock_beta)  # name follows folder
    check not isLockMoved(alpha, beta, lock_alpha, lock_gamma)  # name of no folder
    check not isLockMoved(alpha, beta, lock_alpha, lock_alpha)  # exact rename, `pathsMoved`'s
    check not isLockMoved(
      alpha, beta, lock_alpha, lock_beta.replace("0.1.0", "0.2.0")
    )  # second edit stays edit
    check not isLockMoved(alpha, alpha, lock_alpha, lock_beta)  # edit in place is no move
    check not isLockMoved(
      alpha.replace("atlas.lock", "alpha.nimble"),
      beta.replace("atlas.lock", "beta.nimble"),
      lock_alpha,
      lock_beta,
    )  # lock alone carries copy
