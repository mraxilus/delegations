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
##   Importer of changed project is counted too, beside base and beside branch (`importers.nim`).
##     Both sides build importer of base, in tree of base, so its counts move by what it imports.
##     Rise there is told and fails nothing, so importer holds no project back (ruling on #2310D1).
##     Importer that fails beside either side gives no count, and run says so and goes on.
##   Routine that project imports and that none of its probes reaches is finding (`unprobed.nim`).
##   Cost: both sides are built and counted in each run, as many at once as machine holds cores.
##   Cost: probe that reads path, time or random number moves by itself (`guards.nim` of tallier).
##   Cost: probes see compiled program alone, and no page (#1951).

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, sequtils, strutils]
from ../../knoller/src/knoller/pools import mapParallel
import ../../../contributor/common/tallier/src/tallier/guards
import ./[commits, findings, importers, layout, merge, package, plan, projects, tree, unprobed]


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
  FOLDER_START = "/"  ## Name folder that each count starts in; it stands on each machine.
  PERCENT_IMPORTER = 5
    ## Bound rise of importer that nobody is told of.
    ##   Beside six merges of `ricysoho`, two rises of eight probes of `rickuhi` were felt: 48% and
    ##       18%. Each other one was at most 2.5% (2027-01-01).
    ##   Own run of importer holds smaller one too, once it moves its pin.
  LINES_FAILURE = 40
    ## Bound lines of failed run that finding quotes, from its end.
    ##   Compiler gives its error last, and program that dies its trace, so one screen holds either.


type
  Counted* = object  ## Define counts of probes of one project at one tree, or why there are none.
    baseline*: Baseline
    failure*: string  ## Say why nothing was counted; empty where counts stand.

  Compared* = object  ## Define what comparison with base found.
    own*: seq[Finding]  ## List findings of projects that branch changes, which fail its run.
    importers*: seq[Finding]
      ## List findings of importers beside branch, which fail nothing here (#2310D1).

  Side = object  ## Define one project to count in one tree, and koch that counts it.
    koch, directory, root: string
    beside: string  ## Locate tree whose projects stand in for pinned ones; empty where pins hold.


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
    verdict = compare(
      Baseline(costs: before.toSeq), Baseline(costs: after.toSeq), BAND_LIBRARY_BESIDE)
  for name in verdict.dearer.mapIt(it.name).deduplicate:
    if name in explained or name.routine in explained: continue
    let rises = verdict.dearer.filterIt(it.name == name).mapIt(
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


func checkImporter*(directory: string; before, after: openArray[Cost]): seq[Finding] =
  ## Report each probe of importer that runs more instructions beside branch, dearest rise first.
  ##   Instructions stand for wait alone, since other counts rise far with no wait (#2310).
  ##     Bytes that C library read for `findSlips` rose elevenfold, where its work rose by 1.3%.
  var rises: seq[tuple[percent: float, found: Finding]]
  for old in before:
    for new in after:
      if new.name != old.name: continue
      let (base, branch) = (old.counts[Count.Instructions], new.counts[Count.Instructions])
      if (branch - base) * 100 <= PERCENT_IMPORTER * base: continue
      let percent = (branch - base) / max(base, 1) * 100
      rises.add (percent, finding(
        directory & "/" & PATH_PROBES,
        0,
        Check.CostRise,
        "Probe of importer runs " & percent.formatFloat(ffDecimal, 1) &
          "% more beside branch than beside base; got `" & $branch & "` for `" & $base &
          "` instructions for `" & new.name & "`.",
        help = "find cause, or tell its delegate on shared issue (GUIDE.md, How to change a " &
          "project that others import); own run of importer fails once it moves its pin",
      ))
  rises.sortedByIt(-it.percent).mapIt(it.found)


proc countCosts*(root, directory: string; beside = ""): Counted =
  ## Count probes of project in tree at root; failure says why where Guard refuses or build fails.
  ##   Tree beside gives each project of this repository that build would take from its pin.
  let
    program = root / directory / PATH_PROBES
    flags =
      if beside.len == 0: FLAGS_GUARD
      else: FLAGS_GUARD & " " & flagsBeside(root, directory, beside)
  if not fileExists(program):
    return Counted(failure: "project holds no `" & PATH_PROBES & "`")
  try: Counted(baseline: takeBaseline(program, flags))
  except CatchableError as error: Counted(failure: error.msg.strip)


proc countSide(side: Side): Counted {.gcsafe.} =
  ## Count probes of project in one tree, in run of koch of its own.
  ##   Each run holds Guard of branch, so change of instrument moves all sides alike.
  ##   Each run starts in one folder, whichever tree it reads.
  ##     Shell writes its folder into environment, which stands above stack of each program.
  ##     So its length moves place of stack, and that moved bytes that library reads (#2159).
  let
    beside = if side.beside.len == 0: @[] else: @["--beside:" & side.beside.absolutePath]
    (output, code) = runCaptured(
      FOLDER_START, side.koch.absolutePath,
      @["count-costs", side.directory, "--root:" & side.root.absolutePath] & beside)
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


proc compareImporter(directory: string; before, after: Counted): seq[Finding] =
  ## Report each probe of importer that costs more beside branch than beside base.
  ##   Side that gives no counts is named, and nothing is compared.
  echo "== costs of " & directory & ", beside branch that changes what it imports"
  for (name, counted) in [("base", before), ("branch", after)]:
    if counted.failure.len == 0: continue
    let
      lines = counted.failure.splitLines
      errors = lines.filterIt(MARK_ERROR in it)
    echo "Importer gives no counts beside " & name & ", so nothing is compared; got `" &
      (if errors.len > 0: errors[0] else: lines[^1]) & "`."
    return
  for line in after.baseline.toLines: echo line
  checkImporter(directory, before.baseline.costs, after.baseline.costs)


proc runCosts*(
  koch, root, base: string; jobs: openArray[Job]; commits: openArray[Commit];
  importers: openArray[Job] = []
): Compared =
  ## Compare what probes of each project cost at fork from base and at tree of root.
  ##   Base that gives no counts is named, and nothing is compared there.
  ##   Dependencies are restored on both sides, each from its own lock.
  ##   Tree of root that holds probes no more counts none, so each one of base is finding.
  ##   Importers stand in tree of base on both sides, so branch that changes one too moves it not.
  let
    (jobs_now, jobs_base) = jobsProbes(root, base, jobs)
    jobs_importers = jobsProbes(root, base, importers).before
  if jobs_now.len + jobs_base.len + jobs_importers.len == 0: return
  let (tree_base, found) = writeSecond(root, fork(root, base), DIRECTORY_COSTS)
  result.own = found & restoreJobs(root, jobs_now)
  if result.own.len > 0: return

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

  # Set each importer beside base, then beside branch, in one build but for what it imports.
  var importers_restored: seq[string]
  for job in jobs_importers:
    let failed = restoreJobs(tree_base, [job])
    if failed.len > 0:
      echo "Importer restores not at base, so nothing is compared; got `" & failed[0].message &
        "` for `" & job.directory & "`."
      continue
    importers_restored.add job.directory
    for beside in [tree_base, root]:
      sides.add Side(koch: koch, directory: job.directory, root: tree_base, beside: beside)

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
      result.own.add finding(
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
    result.own.add checkCosts(directory, before.baseline.costs, after.baseline.costs, explained)
  for directory in importers_restored:
    result.importers.add compareImporter(directory, counted[next], counted[next+1])
    next += 2
  for job in jobs_now: result.own.add checkUnprobed(root, job.directory)
