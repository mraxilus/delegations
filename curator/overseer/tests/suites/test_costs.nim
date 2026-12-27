## Hold comparison of costs with base, over counts written here and over real git.
##   Script stands for koch that counts, so suite holds which tree each side reads, and no compiler.
##     It prints what file `counts` of tree at `--root` holds.
##   Count itself is held by `test_guards.nim` of tallier, over real programs.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]
import ../../../tallier/src/tallier/guards
import ../../src/[commits, costs, findings, plan]
import ./fixtures


const  #  Name project of cases, and script that stands for koch.
  PROJECT = "contributor/bangu/reader"  ## Name project whose probes are counted.
  PROBES = PROJECT & "/" & PATH_PROBES  ## Locate its probes.
  FAILING = "none"  ## Stand for counts of probes that fail.
  SCRIPT = """
#!/bin/sh
root="${3#--root:}"
if [ ! -f "$root/counts" ]; then
  i=0
  while [ $i -lt 3000 ]; do
    echo "line $i of failed run, long enough to fill pipe" >&2
    i=$((i+1))
  done
  echo "probe left with exit 3" >&2
  exit 1
fi
echo "Hint: line of compiler, as it stands between counts"
cat "$root/counts"
"""
    ## Print counts that tree at `--root` holds, or fail as koch does where program fails.
    ##   Failure writes more than pipe holds, so check that reads streams in turn never ends.


func cost(name: string; instructions: int; allocations = 0; library = (0, 0)): Cost =
  ## Write cost of probe that runs so many instructions, and asks allocator so often.
  ##   Pair gives calls into shared libraries, and bytes read there.
  result.name = name
  result.counts[Count.Calls] = 1
  result.counts[Count.Instructions] = instructions
  result.counts[Count.CallsAllocator] = allocations
  (result.counts[Count.CallsLibrary], result.counts[Count.BytesReadLibrary]) = library


func text(costs: varargs[Cost]): string =
  ## Write lines that koch prints for probes.
  Baseline(costs: costs.toSeq).toLines.join("\n") & "\n"


proc repoCounted(before, after: string): string =
  ## Create repository whose `main` holds counts, and whose branch `work` holds other ones.
  ##   Side `FAILING` holds probes and no counts, and empty base holds no probes either.
  result = repoTemp()
  if before.len > 0: result.writeInto(PROBES, "discard\n")
  if before notin ["", FAILING]: result.writeInto("counts", before)
  result.writeInto("koch", SCRIPT)
  setFilePermissions(result / "koch", {fpUserRead, fpUserWrite, fpUserExec})
  discard result.git("add -A")
  discard result.git("commit -q -m 'feat(reader): add probes'")
  discard result.git("checkout -q -b work")
  result.writeInto(PROBES, "discard\n")
  if after != FAILING: result.writeInto("counts", after)
  else: removeFile(result / "counts")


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


  test "bytes in shared library may move by two for each call, and by no more":
    let before = [cost("read of probes", 27, library = (100, 5_000))]
    for (bytes, count) in [(5_200, 0), (5_201, 1), (20_000, 1)]:
      let after = [cost("read of probes", 27, library = (100, bytes))]
      check checkCosts(PROJECT, before, after, []).len == count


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
    check fileExists(root / ".git" / DIRECTORY_COSTS / "counts")


  test "branch is held to commit it forked from, so probe that `main` made cheaper blames it not":
    let
      now = text(cost("read of probes", 27), cost("cut of probes", 900))
      root = repoCounted(text(cost("read of probes", 27)), now)
    defer: removeDir(root)
    root.moveMain({"counts": text(cost("read of probes", 20))})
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


  test "project with no probes gives reason in place of counts, and is left out":
    let root = repoTemp()
    defer: removeDir(root)
    check PATH_PROBES in countCosts(root, PROJECT).failure
    check found(root).len == 0
