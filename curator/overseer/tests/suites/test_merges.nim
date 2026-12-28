## Replicate rules of `merges.nim` header over real git on throwaway repositories.
##   Repository of `repoCrossed` holds shape of case that row 61 of #1525 records.
##     Its commits stand in history of this repository alone, which clone of runner need not hold.

{.experimental: "strictFuncs".}

import std/[envvars, os, sequtils, strutils, tempfiles, unittest]
import ../../src/[merges, tree]
import ./fixtures


const COMMIT_HEAD = "0123456789abcdef0123456789abcdef01234567"
  ## Name commit of each head and base that suite of lines gives.


proc write(root, branch, path, content: string) =
  ## Commit one file on branch, which is made from commit checked out where it is new.
  let is_new = root.git("branch --list " & branch).len == 0
  discard root.git("checkout -q " & (if is_new: "-b " else: "") & branch)
  root.writeInto(path, content)
  discard root.git("add -A")
  discard root.git("commit -q -m 'feat(overseer): write " & path & "'")


proc repoCrossed(has_moved = true): string =
  ## Create repository where merge of `versions` gives `depth` second common ancestor with `main`.
  ##   `depth` grew from first commit of `versions`, and merged `main` as it stood then.
  ##   Both `versions` and `main` then moved line that `depth` holds as it was.
  ##     Where `has_moved` is false, `main` stays, so one ancestor alone gives conflict.
  result = repoTemp()
  result.writeInto("claims.txt", "0\n")
  result.writeInto("record.txt", "0\n")
  discard result.git("add -A")
  discard result.git("commit -q -m 'feat(overseer): write both files'")
  result.write("versions", "claims.txt", "1\n")
  discard result.git("checkout -q main")
  result.write("main", "record.txt", "1\n")
  discard result.git("checkout -q versions")
  discard result.git("checkout -q -b depth")
  discard result.git("merge -q --no-ff -m 'Merge main' main")
  result.write("depth", "depth.txt", "own\n")
  result.write("versions", "claims.txt", "2\n")
  if has_moved: result.write("main", "record.txt", "2\n")
  result.write("other", "other.txt", "own\n")
  discard result.git("checkout -q main")


proc heads(root: string; names: varargs[string]): seq[Head] = root.readHeads(names)
  ## Read heads of branches named.


proc merging(trials: openArray[Trial]): seq[string] =
  ## List name of each head that merges.
  trials.filterIt(it.isMerging).mapIt(it.head.name)


proc paths(trial: Trial): seq[seq[string]] =
  ## List files that conflict from each ancestor, sorted by first one.
  trial.conflicts.mapIt(it.paths)


proc state(root: string): string =
  ## Read each ref and each object that clone holds.
  root.git("for-each-ref") & root.git("count-objects -v") & root.git("rev-parse HEAD") &
    root.git("status --porcelain")


proc countStores(): int =
  ## Count folders that runs of this process left in folder of temporary files.
  toSeq(walkDirs(getTempDir() / OPENING_STORE & $getCurrentProcessId() & "-*")).len



suite "Merges":
  test "head that merges alone conflicts once merge before it brings second ancestor":
    let root = repoCrossed()
    defer: removeDir(root)
    # Each head merges into `main` as it stands, which is all that test of pairs reads.
    for name in ["versions", "depth", "other"]:
      check root.tryMerges("main", root.heads(name)).merging == @[name]
    let trials = root.tryMerges("main", root.heads("versions", "depth"))
    check trials.merging == @["versions"]
    # Each ancestor alone conflicts, in file that its own side left behind.
    let found = trials[1].paths
    check found.len == 2
    check @["claims.txt"] in found
    check @["record.txt"] in found
    # Ancestors that git joins hide both, so plain merge of git shows none.
    discard root.git("merge -q --no-ff -m 'Merge versions' versions")
    check root.git("merge-base --all HEAD depth").strip.splitLines.len == 2
    discard root.git("merge -q --no-ff -m 'Merge depth' depth")


  test "other order of same heads merges":
    let root = repoCrossed()
    defer: removeDir(root)
    let trials = root.tryMerges("main", root.heads("depth", "versions"))
    check trials.merging == @["depth", "versions"]


  test "conflict from one ancestor of two counts":
    let root = repoCrossed(has_moved = false)
    defer: removeDir(root)
    let trials = root.tryMerges("main", root.heads("versions", "depth"))
    check trials.merging == @["versions"]
    check trials[1].paths == @[@["claims.txt"]]
    check trials[1].count_ancestors == 2


  test "head that conflicts is left out of merges after it":
    let root = repoCrossed()
    defer: removeDir(root)
    # Head grown from `depth` holds its conflict, and head that `depth` lacks part in merges.
    discard root.git("checkout -q depth")
    root.write("above", "above.txt", "own\n")
    let trials = root.tryMerges("main", root.heads("versions", "depth", "other", "above"))
    check trials.merging == @["versions", "other"]
    check trials.allIt(not it.is_held)


  test "head that merges before it brought is held":
    let root = repoCrossed()
    defer: removeDir(root)
    let trials = root.tryMerges("main", root.heads("depth", "main", "versions~1"))
    check trials.mapIt(it.is_held) == @[false, true, true]
    check trials.allIt(it.isMerging)


  test "head that other head of run holds names it, before it and after it (row 67 of #1525)":
    # Last branch of group holds each commit of others, so merge of it alone lands them.
    #   Domain: one holder, chain, two holders apart, holder first, head named twice, head that base
    #       holds, and heads apart.
    let root = repoCrossed()
    discard root.git("checkout -q -b above depth")
    root.write("above", "above.txt", "own\n")
    discard root.git("checkout -q -b left depth")
    root.write("left", "left.txt", "own\n")
    discard root.git("checkout -q main")
    proc holders(names: varargs[string]): string =
      ## List holders of each head named, in order.
      root.tryMerges("main", root.heads(names)).mapIt(it.holders.join(" ")).join(", ")
    check holders("depth", "above") == "above, "
    check holders("above", "depth") == ", above"
    check holders("versions~1", "depth", "above") == "depth above, above, "
    check holders("depth", "above", "left") == "above left, , "
    check holders("depth", "depth") == ", "
    check holders("main~1", "depth") == ", "  # landed already
    check holders("versions", "depth", "other") == ", , "
    check holders("depth") == ""


  test "merge driver of attributes joins no lines, as on GitHub":
    let root = repoTemp()
    defer: removeDir(root)
    root.write("main", ".gitattributes", "claims.txtpb merge=union\n")
    root.write("main", "claims.txtpb", "row\n")
    root.write("first", "claims.txtpb", "row\nfirst\n")
    discard root.git("checkout -q main")
    root.write("second", "claims.txtpb", "row\nsecond\n")
    discard root.git("checkout -q main")
    let trials = root.tryMerges("main", root.heads("first", "second"))
    check trials.merging == @["first"]
    check trials[1].paths == @[@["claims.txtpb"]]
    # Driver joins both rows in merge that git makes in checkout.
    discard root.git("merge -q --no-ff -m 'Merge first' first")
    discard root.git("merge -q --no-ff -m 'Merge second' second")


  test "settings of clone change no verdict":
    # Clone of person can name drivers and rename rules that GitHub never reads.
    let
      root = repoCrossed()
      attributes = createTempDir("delegations_", "_attributes")
    defer:
      removeDir(root)
      removeDir(attributes)
    attributes.writeInto("all", "* merge=union\n")
    for setting in [
      "merge.default union", "core.attributesFile " & (attributes / "all").quoteShell,
    ]:
      discard root.git("config " & setting)
      let trials = root.tryMerges("main", root.heads("versions", "depth"))
      check trials.merging == @["versions"]
      check trials[1].conflicts.len == 2
      discard root.git("config --unset " & setting.split(' ')[0])
    # Folder that one side renames moves file that other side adds only where setting asks for it.
    root.write("before", "old/a.txt", "a\n")
    discard root.git("checkout -q -b renamed")
    discard root.git("mv old new")
    discard root.git("commit -q -m 'feat(overseer): move folder'")
    discard root.git("checkout -q before")
    root.write("added", "old/b.txt", "b\n")
    let given = root.tryMerges("before", root.heads("renamed", "added")).mapIt(it.isMerging)
    discard root.git("config merge.directoryRenames true")
    check root.tryMerges("before", root.heads("renamed", "added")).mapIt(it.isMerging) == given


  test "file that one side renames and other side edits merges":
    let root = repoTemp()
    defer: removeDir(root)
    root.write("main", "long.txt", toSeq(1..40).join("\n") & "\n")
    root.write("edited", "long.txt", "0\n" & toSeq(1..40).join("\n") & "\n")
    discard root.git("checkout -q main")
    discard root.git("checkout -q -b moved")
    discard root.git("mv long.txt far.txt")
    discard root.git("commit -q -m 'feat(overseer): move file'")
    discard root.git("checkout -q main")
    check root.tryMerges("main", root.heads("edited", "moved")).merging == @["edited", "moved"]


  test "run reads store of clone from linked worktree, and from path that holds colon":
    let
      root = repoCrossed()
      folder = createTempDir("delegations_", ":\"_clone")
    defer:
      removeDir(root)
      removeDir(folder)
    let linked = folder / "linked"
    discard root.git("worktree add -q --detach " & linked.quoteShell)
    discard folder.git("clone -q " & root.quoteShell & " whole")
    check linked.tryMerges("main", root.heads("versions", "depth")).merging == @["versions"]
    let whole = folder / "whole"
    for name in ["versions", "depth"]: discard whole.git("branch -q " & name & " origin/" & name)
    check whole.tryMerges("main", whole.heads("versions", "depth")).merging == @["versions"]


  test "run needs no identity of git, and merge that git cannot make fails":
    let root = repoCrossed()
    defer: removeDir(root)
    discard root.git("config user.useConfigOnly true")
    for name in ["GIT_CONFIG_GLOBAL", "GIT_CONFIG_SYSTEM"]: putEnv(name, "/dev/null")
    defer:
      for name in ["GIT_CONFIG_GLOBAL", "GIT_CONFIG_SYSTEM"]: delEnv(name)
    check root.tryMerges("main", root.heads("versions")).merging == @["versions"]
    # Text of file that both sides changed is gone, so git ends with no verdict.
    let blob = root.git("rev-parse versions:claims.txt").strip
    removeFile(root / ".git" / "objects" / blob[0..1] / blob[2..^1])
    expect IOError: discard root.tryMerges("main", root.heads("versions", "depth"))
    check countStores() == 0


  test "clone gains no commit, ref or edit, and environment stays as it was":
    let
      root = repoCrossed()
      before = root.state
    defer: removeDir(root)
    check root.tryMerges("main", root.heads("versions", "depth", "other")).len == 3
    check root.state == before
    check countStores() == 0
    check getEnv("GIT_OBJECT_DIRECTORY").len == 0
    check getEnv("GIT_ALTERNATE_OBJECT_DIRECTORIES").len == 0
    # Run that fails leaves nothing either: head with no history of base has no ancestor.
    #   Commit that git lacks is no head that merges, though it stands outside history of `main`.
    expect IOError: discard root.tryMerges("main", [Head(name: "gone", commit: COMMIT_HEAD)])
    discard root.git("checkout -q --orphan alone")
    discard root.git("commit -q -m 'feat(overseer): write alone'")
    discard root.git("checkout -q main")
    let alone = root.heads("alone")
    expect IOError: discard root.tryMerges("main", alone)
    expect IOError: discard root.tryMerges("missing", alone)
    check countStores() == 0
    check getEnv("GIT_OBJECT_DIRECTORY").len == 0


  test "store that caller names stays readable":
    # Git sets such variable for hook that reads objects of push before they land.
    let
      root = repoCrossed()
      other = createTempDir("delegations_", "_clone")
    defer:
      removeDir(root)
      removeDir(other)
    discard other.git("clone -q " & root.quoteShell & " .")
    other.write("far", "far.txt", "own\n")
    let far = Head(name: "far", commit: other.git("rev-parse far").strip)
    expect IOError: discard root.tryMerges("main", [far])
    putEnv("GIT_ALTERNATE_OBJECT_DIRECTORIES", other / ".git" / "objects")
    defer: delEnv("GIT_ALTERNATE_OBJECT_DIRECTORIES")
    check root.tryMerges("main", [far]).merging == @["far"]
    check getEnv("GIT_ALTERNATE_OBJECT_DIRECTORIES") == other / ".git" / "objects"



suite "Heads":
  proc cloneAt(origin: string; options = ""): string =
    ## Clone origin whose pull requests 7 and 8 are `versions` and `depth`.
    ##   Clone holds neither branch, as clone of delegate need not.
    discard origin.git("update-ref refs/pull/7/head versions")
    discard origin.git("update-ref refs/pull/8/head depth")
    result = createTempDir("delegations_", "_clone")
    discard result.git(
      "clone -q --single-branch -b main " & options & " file://" & origin.quoteShell & " ."
    )


  test "pull request reads from origin by its number, and fetch writes no ref":
    let
      origin = repoCrossed()
      root = cloneAt(origin)
      refs = root.git("for-each-ref")
    defer:
      removeDir(origin)
      removeDir(root)
    let read = root.readHeads(["7", "#8", "main"])
    check read.mapIt(it.name) == @["#7", "#8", "main"]
    check read.mapIt(it.commit) ==
      ["versions", "depth", "main"].mapIt(origin.git("rev-parse " & it).strip)
    check root.git("for-each-ref") == refs
    check not fileExists(root / ".git" / "FETCH_HEAD")
    check root.tryMerges("origin/main", read).merging == @["#7", "main"]
    # Head moves on origin, and next run reads it as it stands there.
    discard origin.git("update-ref refs/pull/8/head other")
    check root.readHeads(["8"])[0].commit == origin.git("rev-parse other").strip


  test "pull request landed once `main` holds its head, whichever merge brought it (row 67)":
    # Part of group lands through merge of its last branch, whose subject names that one alone.
    let
      origin = repoCrossed()
      root = cloneAt(origin)
    defer:
      removeDir(origin)
      removeDir(root)
    check root.pullsLanded([7, 8]).len == 0
    discard origin.git("merge -q --no-ff -m 'Merge pull request #8 from depth' depth~1")
    discard root.git("fetch -q origin main")
    check root.pullsLanded([7, 8]).len == 0  # clone holds commits of 8, and not its head
    discard origin.git("update-ref refs/pull/9/head depth~1")
    check root.pullsLanded([7, 9, 10]) == @[9]
    check root.pullsLanded([]).len == 0
    # Origin that is gone gives none, so group stays.
    discard root.git("remote set-url origin " & (root / "gone").quoteShell)
    check root.pullsLanded([9]).len == 0


  test "number that origin lacks, and commit that git lacks, each fail":
    let
      origin = repoCrossed()
      root = cloneAt(origin)
    defer:
      removeDir(origin)
      removeDir(root)
    expect IOError: discard root.readHeads(["9"])
    expect IOError: discard root.readHeads(["7", "missing"])
    # Commit of seven digits is no pull request.
    expect IOError: discard root.readHeads(["1234567"])


  test "shallow clone fetches whole history first, since its cut hides ancestors":
    let
      origin = repoCrossed()
      root = cloneAt(origin, "--depth 1")
    defer:
      removeDir(origin)
      removeDir(root)
    check root.isShallow
    # Fetch names `main` there, and moves no ref of clone, though `main` moved on origin.
    let refs = root.git("for-each-ref")
    origin.write("main", "later.txt", "own\n")
    let read = root.readHeads(["7", "8"])
    check not root.isShallow
    check root.git("for-each-ref") == refs
    let trials = root.tryMerges("origin/main", read)
    check trials.merging == @["#7"]
    check trials[1].conflicts.len == 2


  test "commit named in shallow clone fetches whole history too, and moves no ref":
    let
      origin = repoCrossed()
      root = cloneAt(origin, "--depth 1")
      refs = root.git("for-each-ref")
    defer:
      removeDir(origin)
      removeDir(root)
    origin.write("main", "later.txt", "own\n")
    check root.readHeads(["main"])[0].commit == root.git("rev-parse main").strip
    check not root.isShallow
    check root.git("for-each-ref") == refs



suite "Lines of merges":
  func trial(name: string; paths: seq[seq[string]] = @[]; is_held = false; count = 0): Trial =
    ## Construct trial of head, with one ancestor for each list of files that conflict.
    ##   Count of ancestors is larger where some of them merge clean.
    Trial(
      count_ancestors: max(count, paths.len),
      head: Head(name: name, commit: COMMIT_HEAD),
      is_held: is_held,
      conflicts: paths.mapIt(Conflict(ancestor: COMMIT_HEAD, paths: it)),
    )


  test "lines name each head, each conflict and both orders":
    let lines = linesTrials(
      "origin/main",
      COMMIT_HEAD,
      [
        trial("#7"),
        trial("#8", @[@["a.txt", "b.txt"], @["c.txt"]]),
        trial("#9", is_held = true),
        trial("#10", @[@["c.txt"]], count = 2),
      ],
    )
    check lines == @[
      "Base `origin/main` stands at 012345678. Each head merges into result of those above it, " &
        "as GitHub merges.",
      "#7 at 012345678 merges.",
      "#8 at 012345678 conflicts, so each line below leaves it out.",
      "  From ancestor 012345678: `a.txt`, `b.txt`.",
      "  From ancestor 012345678: `c.txt`.",
      "#9 at 012345678 stands in that result already.",
      "#10 at 012345678 conflicts from 1 of 2 ancestors, so GitHub can refuse it, and each line " &
        "below leaves it out.",
      "  From ancestor 012345678: `c.txt`.",
      "Order tested on origin/main: #7, #8, #9, #10",
      "Order that merges on origin/main: #7, #9",
    ]
    check lines.join("\n").ordersIn == @[Order(tested: @[7, 8, 9, 10], merging: @[7, 9])]


  test "run where none merges gives order of none":
    let lines = linesTrials("origin/main", COMMIT_HEAD, [trial("#8", @[@["a.txt"]])])
    check lines[^1] == "Order that merges on origin/main: none"
    check lines.join("\n").ordersIn == @[Order(tested: @[8])]


  test "run on other base, or over commit, gives no order that hook reads":
    # Such run says nothing of pull requests on `main` of origin.
    check linesTrials("096a2d3e", COMMIT_HEAD, [trial("#7")]).join("\n").ordersIn.len == 0
    let lines = linesTrials("origin/main", COMMIT_HEAD, [trial("#7"), trial("versions")])
    check "versions merges." in lines
    check lines.join("\n").ordersIn.len == 0


  test "run names each head held above both orders, and hook reads each pair":
    func held(name: string; holders: seq[string]): Trial =
      ## Construct trial of head that others hold.
      result = trial(name)
      result.holders = holders
    let lines = linesTrials(
      "origin/main", COMMIT_HEAD, [held("#7", @["#9"]), trial("#8"), trial("#9")]
    )
    check "#7 at 012345678 merges. #9 holds it, so merge of #9 alone lands both." in lines
    check lines[^3 .. ^1] == @[
      "Held on origin/main: #7 by #9",
      "Order tested on origin/main: #7, #8, #9",
      "Order that merges on origin/main: #7, #8, #9",
    ]
    check lines.join("\n").ordersIn ==
      @[Order(tested: @[7, 8, 9], merging: @[7, 8, 9], held: @[(part: 7, whole: 9)])]
    # Pair belongs to run that prints it alone, and commit gives no pair.
    let later = linesTrials("origin/main", COMMIT_HEAD, [trial("#7"), trial("#9")])
    check (lines & later).join("\n").ordersIn.mapIt(it.held.len) == @[1, 0]
    check linesTrials(
      "origin/main", COMMIT_HEAD, [held("#7", @["versions"]), trial("versions")]
    ).join("\n").ordersIn.len == 0  # commit named gives no order at all

    # Chain gives each pair, and line of each head names top one (review of #1994).
    let chain = linesTrials(
      "origin/main", COMMIT_HEAD,
      [held("#7", @["#8", "#9"]), held("#8", @["#9"]), trial("#9")],
    )
    check chain.join("\n").ordersIn[0].held ==
      @[(part: 7, whole: 8), (part: 7, whole: 9), (part: 8, whole: 9)]
    check "#7 at 012345678 merges. #9 holds it, so merge of #9 alone lands both." in chain

    # Holder that conflicts lands nothing, so no line names it as one that does.
    let conflicting = linesTrials(
      "origin/main", COMMIT_HEAD, [held("#7", @["#9"]), trial("#9", @[@["a.txt"]])]
    )
    check "#7 at 012345678 merges." in conflicting
    check conflicting.join("\n").ordersIn[0].held.len == 0


  test "each run of text gives order of its own":
    let
      first = linesTrials("origin/main", COMMIT_HEAD, [trial("#7"), trial("#8")])
      second = linesTrials("origin/main", COMMIT_HEAD, [trial("#8"), trial("#7", @[@["a.txt"]])])
    check (first & second).join("\n").ordersIn.mapIt((it.tested, it.merging)) ==
      @[(@[7, 8], @[7, 8]), (@[8, 7], @[8])]
    # Line that stands inside other text gives none.
    check ("He wrote " & first[^2]).ordersIn.len == 0
    # Line of what merges reads alone, as `tail -1` leaves it, and line of what ran does not.
    check second[^1].ordersIn == @[Order(tested: @[8], merging: @[8])]
    check second[^2].ordersIn == @[Order(tested: @[8, 7])]
