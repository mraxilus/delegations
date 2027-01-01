## Hold comparison of costs with base, over counts written here and over real git.
##   Script stands for koch that counts, so suite holds which tree each side reads, and no compiler.
##     It prints what file `counts` of tree at `--root` holds.
##   Count itself is held by `test_guards.nim` of tallier, over real programs.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]
import ../../../../contributor/common/tallier/src/tallier/guards
import ../../src/[commits, costs, findings, layout, plan]
import ./fixtures


const  #  Name project of cases, and script that stands for koch.
  PROJECT = "contributor/bangu/reader"  ## Name project whose probes are counted.
  PROBES = PROJECT & "/" & PATH_PROBES  ## Locate its probes.
  COUNTS = PROJECT & "/counts"  ## Locate file that script reads in place of count.
  FAILING = "none"  ## Stand for counts of probes that fail.
  SCRIPT = """
#!/bin/sh
env | grep -v '^_=' > "${3#--root:}/environment"
project="${3#--root:}/$2"
if [ ! -f "$project/counts" ]; then
  i=0
  while [ $i -lt 3000 ]; do
    echo "line $i of failed run, long enough to fill pipe" >&2
    i=$((i+1))
  done
  echo "probe left with exit 3" >&2
  exit 1
fi
echo "Hint: line of compiler, as it stands between counts"
cat "$project/counts"
"""
    ## Print counts that project holds in tree at `--root`, or fail as koch does.
    ##   It leaves its environment in that tree, but for `_`, which some shells set.
    ##   Failure writes more than pipe holds, so check that reads streams in turn never ends.


const  #  Fix projects that one run counts side by side, and place of each that differs from base.
  COUNT_PROJECTS = 24  ## Count projects, so each core starts and closes several programs.
  COUNT_ROUNDS = 4  ## Count runs over them, since fault of threads shows in some alone.
  ADDED = 2  ## Place project whose base holds no probes.
  DEARER = 5  ## Place project whose probe costs more.
  DROPPED = 11  ## Place project that holds probes no more.
  BROKEN = 17  ## Place project whose probes fail.


func cost(
  name: string; instructions: int; allocations = 0; library = (0, 0); written = 0
): Cost =
  ## Write cost of probe that runs so many instructions, and asks allocator so often.
  ##   Pair gives calls into shared libraries, and bytes read there; last one gives bytes written.
  result.name = name
  result.counts[Count.Calls] = 1
  result.counts[Count.Instructions] = instructions
  result.counts[Count.CallsAllocator] = allocations
  (result.counts[Count.CallsLibrary], result.counts[Count.BytesReadLibrary]) = library
  result.counts[Count.BytesWrittenLibrary] = written


func text(costs: varargs[Cost]): string =
  ## Write lines that koch prints for probes.
  Baseline(costs: costs.toSeq).toLines.join("\n") & "\n"


proc forkWork(root: string) =
  ## Write script into tree, commit all on `main`, and move to new branch `work`.
  root.writeInto("koch", SCRIPT)
  setFilePermissions(root / "koch", {fpUserRead, fpUserWrite, fpUserExec})
  discard root.git("add -A")
  discard root.git("commit -q -m 'feat(reader): add probes'")
  discard root.git("checkout -q -b work")


proc repoCounted(before, after: string): string =
  ## Create repository whose `main` holds counts, and whose branch `work` holds other ones.
  ##   Side `FAILING` holds probes and no counts, and empty base holds no probes either.
  result = repoTemp()
  if before.len > 0: result.writeInto(PROBES, "discard\n")
  if before notin ["", FAILING]: result.writeInto(COUNTS, before)
  result.forkWork
  result.writeInto(PROBES, "discard\n")
  if after != FAILING: result.writeInto(COUNTS, after)
  else: removeFile(result / COUNTS)


proc moveMain(root: string; files: openArray[(string, string)]) =
  ## Commit files on `main` after branch `work` forked, and return to branch as it stands.
  discard root.git("stash -q -u")
  discard root.git("checkout -q main")
  for (path, content) in files: root.writeInto(path, content)
  discard root.git("add -A")
  discard root.git("commit -q -m 'perf(reader): read once'")
  discard root.git("checkout -q work")
  discard root.git("stash pop -q")


proc found(root: string; bodies: varargs[string]): seq[Finding] =
  ## Compare work of repository with its `main`.
  let commits = bodies.mapIt(Commit(subject: "perf(reader): read once", body: it))
  runCosts(root / "koch", root, "main", [Job(directory: PROJECT, pin: NimVersion)], commits)


suite "Costs beside base":
  test "counts of each probe survive their lines, and other lines give none":
    let costs = @[cost("read of probes", 27, 3), cost("join of shapes#2", 1_218_442)]
    check toCosts("Hint: used config\n" & text(costs) & "cost\tshort\n") == costs


  test "output of counts that ends before its last line gives no counts":
    # Case: full disk cut output of run at 65,536 bytes, while run ended with 0 (review of #1971).
    #   Domain: whole output, and output cut after each of its lines, and inside last one.
    let whole = text([cost("read of probes", 27, 3), cost("join of shapes", 40)])
    check whole.toCounted.failure == "" and whole.toCounted.baseline.costs.len == 2
    let lines = whole.strip.splitLines
    for count in 0..<lines.len:
      check lines[0..<count].join("\n").toCounted.failure.len > 0
    check whole.strip[0..^2].toCounted.failure.len > 0
    check text([]).toCounted == Counted()  # project whose probes all went holds none


  test "probe that costs more is named once, with each count that rose":
    let
      before = [cost("read of probes", 27, 3), cost("join of probes", 40)]
      after = [cost("read of probes", 30, 4), cost("join of probes", 40)]
      found = checkCosts(PROJECT, before, after, []).mapIt(it.render)
    check found.len == 1
    check "`30` for `27` in Instructions, `4` for `3` in CallsAllocator" in found[0]
    check "read of probes" in found[0]
    check PROBES in found[0]


  test "same probe, cheaper one and one that base lacks each pass":
    let before = [cost("read of probes", 27), cost("join of probes", 40)]
    check checkCosts(PROJECT, before, before, []).len == 0
    check checkCosts(PROJECT, before, [cost("read of probes", 26), before[1]], []).len == 0
    check checkCosts(PROJECT, before, @before & cost("cut of probes", 900), []).len == 0


  test "probe that base holds and branch does not is finding, so new name hides no rise":
    let
      before = [cost("read of probes", 27), cost("join of probes", 40)]
      after = [cost("scan of probes", 900), cost("join of probes", 40)]
      found = checkCosts(PROJECT, before, after, [])
    check found.mapIt(it.rule) == ["koch.cost-absent"]
    check "read of probes" in found[0].render
    check checkCosts(PROJECT, before, after, ["read"]).len == 0


  test "each call into shared library may move two bytes written and eight read, and no more":
    # Case as found: order of imports alone moved 5.1 bytes read for each call (#2218).
    let before = [cost("read of probes", 27, library = (100, 5_000), written = 3_000)]
    for (read, written, rises) in [
      (5_510, 3_000, @[]),
      (5_800, 3_200, @[]),
      (5_801, 3_000, @["`5801` for `5000` in BytesReadLibrary"]),
      (5_000, 3_201, @["`3201` for `3000` in BytesWrittenLibrary"]),
      (5_800, 3_800, @["`3800` for `3000` in BytesWrittenLibrary"]),
      (20_000, 9_000, @[
        "`20000` for `5000` in BytesReadLibrary", "`9000` for `3000` in BytesWrittenLibrary",
      ]),
    ]:
      checkpoint $(read, written)
      let
        after = [cost("read of probes", 27, library = (100, read), written = written)]
        found = checkCosts(PROJECT, before, after, [])
      check found.len == min(rises.len, 1)
      for rise in rises: check rise in found[0].render
      if rises.len == 1: check found[0].render.count(" for `") == 2  # one count, then probe


  test "trailer explains probes that it names, and only with reason":
    check namesExplained("Body.\n\nCost: read, join: sign is read twice\n") == @["read", "join"]
    check namesExplained("Body.\n\nCost: read: twice\nCo-Authored-By: A <a@b.c>\n") == @["read"]
    check namesExplained("Cost: read:   \nCost: read\n").len == 0
    check namesExplained("The Cost: read: stands in sentence.\n").len == 0
    check namesExplained("Cost: read: sign is read twice.\n\nBody ends message.\n").len == 0
    let
      before = [cost("read of probes", 27), cost("join of probes", 40)]
      after = [cost("read of probes", 28), cost("join of probes", 41)]
      found = checkCosts(PROJECT, before, after, ["read"]).mapIt(it.render)
    check found.len == 1
    check "join of probes" in found[0]
    # Trailer that names module too explains probe of that module alone.
    check checkCosts(PROJECT, before, after, ["read of probes", "join of shapes"]).len == 1


  test "each side is counted in its own tree, base from commit and branch as it stands":
    let root = repoCounted(text(cost("read of probes", 27)), text(cost("read of probes", 28)))
    defer: removeDir(root)
    let named = found(root)
    check named.mapIt(it.rule) == ["koch.cost-rise"]
    check "`28` for `27`" in named[0].render
    check found(root, "Cost: read: sign is read too").len == 0
    check fileExists(root / ".git" / DIRECTORY_COSTS / COUNTS)


  test "both sides run in one environment, so length of folder moves no count (#2159)":
    # Case as found (glazier, 2026-12-31): variable of 17 bytes moved count by 128 bytes read.
    #   Environment stands above stack, so its length moves place of stack.
    #   Shell writes its folder into `PWD`, and tree of base stands deeper than tree of branch.
    let root = repoCounted(text(cost("countUp", 100)), text(cost("countUp", 100)))
    defer: removeDir(root)
    check root.found.len == 0
    let (now, before) = (root / "environment", root / ".git" / DIRECTORY_COSTS / "environment")
    check readFile(now).len > 0 and readFile(now) == readFile(before)


  test "branch is held to commit it forked from, so probe that `main` made cheaper blames it not":
    let
      now = text(cost("read of probes", 27), cost("cut of probes", 900))
      root = repoCounted(text(cost("read of probes", 27)), now)
    defer: removeDir(root)
    root.moveMain({COUNTS: text(cost("read of probes", 20))})
    check found(root).len == 0


  test "probes that branch drops are named one by one":
    let root = repoCounted(text(cost("read of probes", 27)), text(cost("read of probes", 27)))
    defer: removeDir(root)
    removeFile(root / PROBES)
    check jobsProbes(root, "main", [Job(directory: PROJECT)]).before.len == 1
    let named = found(root)
    check named.mapIt(it.rule) == ["koch.cost-absent"]
    check found(root, "Cost: read: nobody waits on it now").len == 0


  test "base with no probes compares nothing, and probes that fail are named by their last lines":
    let first = repoCounted("", text(cost("read of probes", 28)))
    defer: removeDir(first)
    check found(first).len == 0
    let failing = repoCounted(text(cost("read of probes", 27)), FAILING)
    defer: removeDir(failing)
    let named = found(failing)
    check named.mapIt(it.rule) == ["koch.cost-count"]
    check "probe left with exit 3" in named[0].render
    check "line 2990 of" in named[0].render
    check "line 2900 of" notin named[0].render


  test "base whose probes fail, or whose lock restores no more, compares nothing":
    let failing = repoCounted(FAILING, text(cost("read of probes", 28)))
    defer: removeDir(failing)
    check found(failing).len == 0
    # Branch repairs lock that base holds broken, so finding on it would blame repair.
    let locked = repoCounted(text(cost("read of probes", 27)), text(cost("read of probes", 28)))
    defer: removeDir(locked)
    discard locked.git("stash -q")
    discard locked.git("checkout -q main")
    locked.writeInto(PROJECT & "/atlas.lock", "{\n")
    discard locked.git("add -A")
    discard locked.git("commit -q -m 'chore(reader): break lock'")
    discard locked.git("checkout -q -B work")
    discard locked.git("stash pop -q")
    removeFile(locked / PROJECT / "atlas.lock")
    check found(locked).len == 0


  test "many projects are counted side by side, and each one answers for itself alone":
    # Each project costs count of its own, so side that reads other one shows as rise.
    #   Script ends within few milliseconds, so threads start and close programs at once.
    let root = repoTemp()
    defer: removeDir(root)
    var jobs: seq[Job]
    for k in 0..<COUNT_PROJECTS:
      let directory = PROJECT & "_" & $k
      jobs.add Job(directory: directory, pin: NimVersion)
      root.writeInto(directory & "/README.md", "Reader.\n")
      if k == ADDED: continue
      root.writeInto(directory & "/" & PATH_PROBES, "discard\n")
      root.writeInto(directory & "/counts", text(cost("read of probes", 100 + k)))
    root.forkWork
    for (k, instructions) in [(ADDED, 900), (DEARER, 901)]:
      root.writeInto(jobs[k].directory & "/" & PATH_PROBES, "discard\n")
      root.writeInto(jobs[k].directory & "/counts", text(cost("read of probes", instructions)))
    removeFile(root / jobs[DROPPED].directory / PATH_PROBES)
    removeFile(root / jobs[BROKEN].directory / "counts")
    for _ in 1..COUNT_ROUNDS:
      let found = runCosts(root / "koch", root, "main", jobs, [])
      check found.mapIt((it.rule, it.path)) == [
        ("koch.cost-rise", jobs[DEARER].directory & "/" & PATH_PROBES),
        ("koch.cost-absent", jobs[DROPPED].directory & "/" & PATH_PROBES),
        ("koch.cost-count", jobs[BROKEN].directory & "/" & PATH_PROBES),
      ]
      check found.len > 0 and "`901` for `" & $(100 + DEARER) & "`" in found[0].render


  test "project with no probes gives reason in place of counts, and is left out":
    let root = repoTemp()
    defer: removeDir(root)
    check PATH_PROBES in countCosts(root, PROJECT).failure
    check found(root).len == 0
