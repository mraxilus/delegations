## Hold what probes of each project cost machine to what they cost at base (#1949).
##   Probe is routine that does once what somebody waits for, as one frame or one run of command.
##     Project writes its probes in `tests/probes.nim`, and marks each one `{.apart.}`.
##     Guard of tallier counts program, so load of machine never moves verdict (Article VII.10).
##   Each side counts its own probes, by one koch and one compiler.
##     So repository holds no file of counts, and two branches that move one cost never conflict.
##     Cost: change to input of probe moves its counts too, up or down.
##     Rejected: baseline that each project commits, as Guard writes it for one importer.
##       Second branch would conflict on that file, and each new compiler would age all of them.
##   Count that rose is finding, unless commit of branch names probe and says what rise buys.
##     It does so by trailer, as `Cost: countUp, join: sign is read twice, so sum is exact`.
##     Trailer names routine alone, or routine of one module, as `join of shapes`.
##     Cost: routine alone names each one of that name, in each project that branch changes.
##     Cost: reason explains rise of any size, also one that later commit adds.
##   Probe that base holds and branch does not is finding too, since new name could hide rise.
##   Count that fell is no finding, and next branch meets lower one, since base holds it by then.
##   Probe that base lacks has nothing to rise from, so its first count passes.
##
##   Base is commit that branch forked from, so work that `main` gained since blames no branch.
##   It is checked out in second tree, in git dir of checkout, as merge is (`merge.nim`).
##     Cost: two runs in one checkout share that tree, so second one can fail or read other commit.
##   Cost: both sides are built and counted in each run, as many at once as machine holds cores.
##   Cost: probe that reads path, time or random number moves by itself (`guards.nim` of tallier).
##   Cost: probes see compiled program alone, and no page (#1951).

{.experimental: "strictFuncs".}

import std/[options, os, sequtils, strutils]
from ../../knoller/src/knoller/pools import mapParallel
import ../../../contributor/common/tallier/src/tallier/guards
import ./[commits, findings, layout, merge, plan, projects, tree]


const  #  Locate tree of base, and spell what run of probes prints and what commit answers.
  DIRECTORY_COSTS* = "koch-costs"
    ## Name second tree, in git dir of checkout, that holds base while its probes are counted.
  TRAILER_COST* = "Cost: "  ## Open trailer that gives reason of rise.
  MARK_LINE = "cost"  ## Open line of one probe, so output of compiler reads as none.
  WORD_END = "end"  ## Name line that closes counts, in place of probe.
  SEPARATOR_FIELD = '\t'  ## Separate fields of line; no name of routine holds it.
  LINK_MODULE = " of "  ## Join routine and its module in name that tallier gives.
  BAND_LIBRARY_BESIDE = 2
    ## Give bytes by which each call into shared library can move unseen, twice what was read.
    ##   Both sides run on one machine, so library picks one code for both, and only place of each
    ##       block on heap moves it.
    ##     Changes to file of probes alone moved 2,226 bytes over 2,674 calls (2026-12-27).
  BAND_READ_BESIDE = 8
    ## Give same for bytes that library reads, where place of constants counts too.
    ##   Library compares two texts by 32 bytes at once, and by fewer near end of page of memory.
    ##     So constant of other module moves what it reads, while program does same work.
    ##   Order of imports moved 94,228 bytes over 18,507 calls, i.e. 5.1 for each (#2218).
    ##     Length of one unused constant moved up to 3.6 (#2223).
    ##   Cost: rise of reads alone passes up to that, which is 12 to 24% for probes of those two.
  FOLDER_START = "/"  ## Name folder that each count starts in; it stands on each machine.
  LINES_FAILURE = 40
    ## Bound lines of failed run that finding quotes, from its end.
    ##   Compiler gives its error last, and program that dies its trace, so one screen holds either.


type
  Counted* = object  ## Define counts of probes of one project at one tree, or why there are none.
    baseline*: Baseline
    failure*: string  ## Say why nothing was counted; empty where counts stand.

  Side = object  ## Define one project to count in one tree, and koch that counts it.
    koch, directory, root: string


func toLines*(baseline: Baseline): seq[string] =
  ## Write counts of each probe on one line, for person who reads and for run that reads it back.
  ##   Last line counts them, so output that full disk cut short reads as cut (`toCounted`).
  for cost in baseline.costs:
    var fields = @[MARK_LINE, cost.name]
    for count in Count: fields.add $count & "=" & $cost.counts[count]
    result.add fields.join($SEPARATOR_FIELD)
  result.add [MARK_LINE, WORD_END, $baseline.costs.len].join($SEPARATOR_FIELD)


func toCosts*(output: string): seq[Cost] =
  ## Read probes back from output of run, line by line; other line is passed.
  for line in output.splitLines:
    let fields = line.split(SEPARATOR_FIELD)
    if fields.len != Count.high.ord + 3 or fields[0] != MARK_LINE: continue
    var cost = Cost(name: fields[1])
    for count in Count:
      cost.counts[count] = fields[count.ord + 2].split('=')[^1].parseInt
    result.add cost


func toCounted*(output: string): Counted =
  ## Read counts of run that ended well, and say why where line that closes them is not last.
  ##   Shell writes output to file, and full disk cuts that file while run still ends with 0.
  let
    costs = output.toCosts
    closing = Baseline(costs: costs).toLines[^1]
  if output.strip.splitLines[^1] == closing: Counted(baseline: Baseline(costs: costs))
  else: Counted(failure: "output of counts ends before its last line, as full disk cuts it")


func routine(name: string): string =
  ## Name routine alone, as trailer spells it.
  name.split(LINK_MODULE)[0]


func namesExplained*(body: string): seq[string] =
  ## Read probes whose rise trailers of commit explain; trailer with no reason explains none.
  for line in body.linesTrailer:
    if not line.startsWith(TRAILER_COST): continue
    let parts = line[TRAILER_COST.len..^1].split(": ", maxsplit = 1)
    if parts.len == 2 and parts[1].strip.len > 0:
      result.add parts[0].split(',').mapIt(it.strip)


func checkCosts*(
  directory: string; before, after: openArray[Cost]; explained: openArray[string]
): seq[Finding] =
  ## Report each probe that costs more than it did at base, or that is gone, with no reason.
  ##   One finding names each count of probe that rose, since one cause moves several.
  let
    path = directory & "/" & PATH_PROBES
    (old, new) = (Baseline(costs: before.toSeq), Baseline(costs: after.toSeq))
    verdict = compare(old, new, BAND_LIBRARY_BESIDE)
    past_wide = compare(old, new, BAND_READ_BESIDE).dearer
    dearer = verdict.dearer.filterIt(it.count != Count.BytesReadLibrary or it in past_wide)
  for name in dearer.mapIt(it.name).deduplicate:
    if name in explained or name.routine in explained: continue
    let rises = dearer.filterIt(it.name == name).mapIt(
      "`" & $it.after & "` for `" & $it.before & "` in " & $it.count)
    result.add finding(
      path,
      0,
      Check.CostRise,
      "Probe costs more than it does at base; got " & rises.join(", ") & " for `" & name & "`.",
      help = "find cause by GUIDE.md, How to profile code, or give reason in commit, as `" &
        TRAILER_COST & name.routine & ": <what rise buys>`",
    )
  for name in verdict.absent:
    if name in explained or name.routine in explained: continue
    result.add finding(
      path,
      0,
      Check.CostAbsent,
      "Probe that base holds must stand in branch too; got none for `" & name & "`.",
      help = "keep it under its name, or give reason in commit, as `" & TRAILER_COST &
        name.routine & ": <why nobody waits on it now>`",
    )


proc countCosts*(root, directory: string): Counted =
  ## Count probes of project in tree at root; failure says why where Guard refuses or build fails.
  let program = root / directory / PATH_PROBES
  if not fileExists(program):
    return Counted(failure: "project holds no `" & PATH_PROBES & "`")
  try: Counted(baseline: takeBaseline(program))
  except CatchableError as error: Counted(failure: error.msg.strip)


proc countSide(side: Side): Counted {.gcsafe.} =
  ## Count probes of project in one tree, in run of koch of its own.
  ##   Each run holds Guard of branch, so change of instrument moves all sides alike.
  ##   Each run starts in one folder, whichever tree it reads.
  ##     Shell writes its folder into environment, which stands above stack of each program.
  ##     So its length moves place of stack, and that moved bytes that library reads (#2159).
  let
    (output, code) = runCaptured(
      FOLDER_START, side.koch.absolutePath,
      ["count-costs", side.directory, "--root:" & side.root.absolutePath])
    lines = output.strip.splitLines
  if code == 0: output.toCounted
  else: Counted(failure: lines[max(lines.len - LINES_FAILURE, 0)..^1].join("\n"))


proc fork(root, base: string): string =
  ## Name commit that HEAD forked from base at.
  fieldsGit(root, ["merge-base", base, "HEAD"])[0].strip


proc jobsProbes*(root, base: string; jobs: openArray[Job]): tuple[now, before: seq[Job]] =
  ## Keep jobs whose project holds probes in tree of root, and those that held them at fork.
  ##   Git answers for fork, so tree of base is checked out only where something is counted.
  if jobs.len == 0: return
  let
    paths = jobs.mapIt(it.directory & "/" & PATH_PROBES)
    held = fieldsGit(
      root, @["ls-tree", "-r", "-z", "--name-only", fork(root, base), "--"] & paths)
  (
    jobs.filterIt(fileExists(root / it.directory / PATH_PROBES)),
    jobs.filterIt(it.directory & "/" & PATH_PROBES in held),
  )


proc runCosts*(
  koch, root, base: string; jobs: openArray[Job]; commits: openArray[Commit]
): seq[Finding] =
  ## Compare what probes of each project cost at fork from base and at tree of root.
  ##   Base that gives no counts is named, and nothing is compared there.
  ##   Dependencies are restored on both sides, each from its own lock.
  ##   Tree of root that holds probes no more counts none, so each one of base is finding.
  let (jobs_now, jobs_base) = jobsProbes(root, base, jobs)
  if jobs_now.len + jobs_base.len == 0: return
  let (tree_base, found) = writeSecond(root, fork(root, base), DIRECTORY_COSTS)
  result = found & restoreJobs(root, jobs_now)
  if result.len > 0: return

  # Restore base of each project; lock of base that restores no more is no fault of branch.
  var
    sides: seq[Side]
    unrestored = newSeq[string](jobs.len)  # Why base of project restores not; empty where it does.
  for k, job in jobs:
    if job in jobs_now: sides.add Side(koch: koch, directory: job.directory, root: root)
    if job notin jobs_base: continue
    let failed = restoreJobs(tree_base, [job])
    if failed.len > 0: unrestored[k] = failed[0].message
    else: sides.add Side(koch: koch, directory: job.directory, root: tree_base)

  # Count sides beside each other, since load moves no count, then compare in order of jobs.
  let
    counted = sides.mapParallel(countSide)
    explained = commits.mapIt(it.body.namesExplained).concat
  var next = 0  # Place among `counted` of next side.
  for k, job in jobs:
    if job notin jobs_now and job notin jobs_base: continue
    let directory = job.directory
    var
      after = Counted()
      before = Counted(failure: "it holds no probes")
    if job in jobs_now:
      after = counted[next]
      inc next
    if unrestored[k].len > 0: before.failure = unrestored[k]
    elif job in jobs_base:
      before = counted[next]
      inc next

    echo "== costs of " & directory
    if after.failure.len > 0:
      result.add finding(
        directory & "/" & PATH_PROBES,
        0,
        Check.CostCount,
        "Probes must build and run; got `" & after.failure & "`.",
        help = "run `nim r koch count-costs " & directory & "`",
      )
      continue
    for line in after.baseline.toLines: echo line
    if before.failure.len > 0:
      echo "Base gives no counts of " & directory & ", so nothing is compared; got `" &
        before.failure & "`."
      continue
    result.add checkCosts(directory, before.baseline.costs, after.baseline.costs, explained)
