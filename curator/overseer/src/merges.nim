## Merge pull requests in order given, each into result of those before, as GitHub merges them.
##   `koch merges 1800 1792` prints which of them merge, and each conflict of rest.
##     Skill `triage` calls it before delegate gives order of merges.
##     Hook `stop` asks for run of it beside message giving two merges or more (`hooks.nim`).
##   Branch can hold each commit of other one, as last branch of group does (row 67 of #1525).
##     Run names each such pair, since merge of holder alone then lands both.
##     Holder that conflicts lands nothing, so no pair names it.
##     Cost: two heads on one commit hold each other, so no pair names them, and both merge.
##   Pair of branches tested on `main` as it stands misses conflict that earlier merge brings.
##     Merge can add common ancestor, and GitHub merges from one ancestor alone.
##     So each head merges here into result of merges before it, never into `main` as it stands.
##     Case is row 61 of #1525, whose shape `suites/test_merges.nim` builds.
##
##   Head merges from each best common ancestor alone, and conflict from any one counts.
##     Git joins those ancestors first, and joined one hides conflict that GitHub finds.
##     Which one GitHub takes is unknown, so run can name conflict that GitHub would not.
##       So line says where some ancestors alone conflict (`PROVENANCE.md`, Merges in order).
##   No merge driver runs, as GitHub runs none, so attributes come from empty tree.
##     Settings of clone that would change verdict take their default (`SETTINGS`).
##   Head that conflicts is left out, and each one after it merges without it.
##     So one run also gives order of those that merge.
##
##   Each merge is commit, so git finds ancestors of next one itself.
##     Commits go into object store in temporary folder, which run removes.
##     So clone keeps none of them, and coordinator, which makes no commit, runs it too.
##     Fetch moves `origin/main` alone, and brings heads named, which no ref holds.
##     Rejected: merged tree kept in memory over `git merge-file`, which reads rename as delete and
##         add, and works out ancestors itself.
##   Shallow clone hides ancestors behind its cut, so run fetches whole history there first.
##
##   Costs:
##     Where ancestors merge clean into different trees, tree of first one goes on.
##     State and base of pull request go unread, so closed one merges as any other.
##     Whether GitHub finds renames as git does is unread.
##     Run that signal ends leaves its folder behind, since no `finally` runs then.
##     File `info/attributes` of git dir still names drivers, as git gives no switch for it.
##     `--attr-source` needs git 2.41, and `--merge-base` of `merge-tree` 2.40. Assumed from release
##         notes of git.

{.experimental: "strictFuncs".}

import std/[envvars, os, sequtils, strutils, sugar, tempfiles]
from ../../knoller/src/knoller/command import runGit
import ./[domains, tree]


const
  TREE_EMPTY = "4b825dc642cb6eb9a060e54bf8d69288fbee4904"
    ## Name tree that holds no file, which git knows in each repository of SHA-1.
  SETTINGS = [
    "-c", "core.attributesFile=/dev/null", "-c", "merge.default=text", "-c",
    "merge.directoryRenames=conflict", "--attr-source=" & TREE_EMPTY,
  ]
    ## Give arguments of git that keep attributes and merge settings of clone out of merge.
  VARIABLE_STORE = "GIT_OBJECT_DIRECTORY"  ## Name store where git writes each new object.
  VARIABLE_STORES = "GIT_ALTERNATE_OBJECT_DIRECTORIES"
    ## Name stores where git reads each object that first one lacks.
  OPENING_STORE* = "koch-merges-"
    ## Open name of temporary folder of store; id of process follows, so runs at once stay apart.
  LENGTH_SHORT = 8  ## Count digits of commit that line prints.
  LENGTH_NUMBER = 6
    ## Bound digits of number of pull request, so commit of digits alone reads as commit.
  LABEL_TESTED = "Order tested on "
    ## Open line that gives each pull request of run, in order, after base and colon.
  LABEL_MERGING = "Order that merges on "
    ## Open line that gives those of them that merge, in same form.
  LABEL_HELD = "Held on "
    ## Open line that gives each pull request that other one of run holds, as `#7 by #10`.
    ##   It stands above both orders, so last line of run stays order that merges.
  JOINT_HELD = " by "  ## Stand between pull request held and one that holds it.
  BASE_PULL* = "origin/" & MAIN  ## Name base that each pull request merges into.
  NONE_MERGING = "none"  ## Stand for empty order.


type
  Head* = object  ## Define head that run merges.
    name*: string  ## Name it as run prints it: `#1800`, or commit as given.
    commit*: string  ## Name its commit whole.

  Conflict* = object  ## Define conflict of head from one common ancestor.
    ancestor*: string  ## Name commit that both sides grew from.
    paths*: seq[string]  ## List each file that conflicts.

  Trial* = object  ## Define merge of one head into result of merges before it.
    head*: Head
    is_held*: bool  ## Tell whether that result holds head already.
    holders*: seq[string]
      ## Name each other head of run that holds each commit of it, in order of run.
      ##   Empty where base holds head already, as it landed then.
    count_ancestors*: int  ## Count best common ancestors; 0 where result holds head.
    conflicts*: seq[Conflict]  ## List conflict from each ancestor; empty where head merges.

  Order* = object  ## Define what one run printed, as hook reads it.
    tested*: seq[int]  ## List number of each pull request, in order of run.
    merging*: seq[int]  ## List those of them that merge, in same order.
    held*: seq[tuple[part, whole: int]]  ## Pair each one held with each of run that holds it.


func isMerging*(trial: Trial): bool = trial.conflicts.len == 0
  ## Decide whether head merges from each ancestor.


func numberPull(name: string): string =
  ## Read digits of pull request that argument names, as `1800` or `#1800`; empty for commit.
  let digits = name.strip(trailing = false, chars = {'#'})
  if digits.len in 1..LENGTH_NUMBER and digits.allCharsInSet(Digits): digits else: ""


proc commitsPulls(root: string; numbers: openArray[string]): seq[tuple[number, commit: string]] =
  ## Read commit of each pull request that origin holds, as `refs/pull/<number>/head`.
  if numbers.len == 0: return
  let refs = numbers.mapIt("refs/pull/" & it & "/head")
  for line in fieldsGit(root, @["ls-remote", "origin"] & refs).join.splitLines:
    let cells = line.split('\t')
    if cells.len == 2: result.add (number: cells[1].split('/')[2], commit: cells[0])


proc readHeads*(root: string; names: openArray[string]): seq[Head] =
  ## Read commit of each head named, and fetch history that clone lacks.
  ##   Pull request reads from origin, which holds its head as `refs/pull/<number>/head`.
  ##   Fetch writes no ref, and leaves `FETCH_HEAD` of delegate as it was.
  ##   Raise `IOError` where origin holds no such pull request, or git no such commit.
  let
    refs = names.mapIt(it.numberPull).filterIt(it.len > 0).mapIt("refs/pull/" & it & "/head")
    is_shallow = root.isShallow
  if refs.len > 0 or is_shallow:
    discard fieldsGit(
      root,
      @["fetch", "-q", "--no-tags", "--no-write-fetch-head", "--refmap="] &
        (if is_shallow: @["--unshallow"] else: @[]) & @["origin", MAIN] & refs,
    )
  let listed = root.commitsPulls(names.mapIt(it.numberPull).filterIt(it.len > 0))
  for name in names:
    let number = name.numberPull
    if number.len == 0:
      let commit = fieldsGit(root, ["rev-parse", "--verify", name & "^{commit}"])[0].strip
      result.add Head(name: name, commit: commit)
      continue
    let found = listed.filterIt(it.number == number)
    if found.len == 0:
      raise newException(IOError, "origin holds no pull request; got `" & name & "`.")
    result.add Head(name: "#" & number, commit: found[0].commit)


proc pullsLanded*(root: string; numbers: openArray[int]): seq[int] =
  ## List each pull request whose head `main` of origin holds, as clone last read it.
  ##   So part that landed through merge of other pull request counts, with no request of API.
  ##   Commit that clone lacks stands in no `main` that it read, and failure of git gives none.
  ##     So shallow clone, whose cut hides history, can give none of them.
  try:
    for (number, commit) in root.commitsPulls(numbers.mapIt($it)):
      if runGit(root, ["merge-base", "--is-ancestor", commit, BASE_PULL]).code == 0:
        result.add number.parseInt
  except IOError: discard


proc tryHead(root, current: string; head: Head): tuple[trial: Trial, commit: string] =
  ## Merge head into commit that merges before it left, and name commit that next one starts from.
  ##   Commit stays as it was where head conflicts, or where it stands in history already.
  result = (trial: Trial(head: head), commit: current)
  if runGit(root, ["merge-base", "--is-ancestor", head.commit, current]).code == 0:
    result.trial.is_held = true
    return
  let (listing, failure, code) = runGit(root, ["merge-base", "--all", current, head.commit])
  if code != 0:  # Commit that git lacks fails here too, with words of git.
    raise newException(
      IOError,
      "head shares no history with base; got `" & (head.name & " " & failure.strip).strip & "`.",
    )

  # Merge from each ancestor alone; exit 1 with tree written is conflict, else failure.
  var tree = ""  # Tree of first ancestor that merges clean.
  let ancestors = listing.strip.splitLines
  result.trial.count_ancestors = ancestors.len
  for ancestor in ancestors:
    let
      (output, failure, code) = runGit(root, @SETTINGS & @[
        "merge-tree", "--write-tree", "-z", "--name-only", "--no-messages",
        "--merge-base=" & ancestor, current, head.commit,
      ])
      fields = output.split('\0').filterIt(it.len > 0)
    if code notin 0..1:
      raise newException(IOError, "git failed; got `" & failure.strip & "`.")
    if code == 1: result.trial.conflicts.add Conflict(ancestor: ancestor, paths: fields[1..^1])
    elif tree.len == 0: tree = fields[0].strip
  if not result.trial.isMerging: return
  result.commit = fieldsGit(
    root,
    @IDENTITY_KOCH &
      @["commit-tree", tree, "-p", current, "-p", head.commit, "-m", "Merge " & head.name],
  )[0].strip


func quoteStore(path: string): string =
  ## Quote path of store where it holds mark that parts two stores, as git reads list of them.
  if PathSep notin path: path
  else: "\"" & path.multiReplace(("\\", "\\\\"), ("\"", "\\\"")) & "\""


proc tryMerges*(root, base: string; heads: openArray[Head]): seq[Trial] =
  ## Merge each head in order into base and those before it, and read what each merge gives.
  ##   Name also heads that hold each one, as they can stand before it or after it.
  ##   Each new object goes into store of its own, which goes with its folder once run ends.
  ##     Git reads store of clone beside it, and store that caller named, as inside git hook.
  let
    store = createTempDir(OPENING_STORE & $getCurrentProcessId() & "-", "")
    objects = fieldsGit(
      root, ["rev-parse", "--path-format=absolute", "--git-path", "objects"]
    )[0].strip
    before = [VARIABLE_STORE, VARIABLE_STORES].mapIt((name: it, value: getEnv(it)))
  putEnv(VARIABLE_STORE, store)
  putEnv(
    VARIABLE_STORES,
    @[objects.quoteStore, before[1].value].filterIt(it.len > 0).join($PathSep),
  )
  try:
    proc isIn(commit, whole: string): bool =
      ## Decide whether history of whole holds commit.
      runGit(root, ["merge-base", "--is-ancestor", commit, whole]).code == 0
    let start = fieldsGit(root, ["rev-parse", "--verify", base & "^{commit}"])[0].strip
    var current = start
    for head in heads:
      var (trial, commit) = root.tryHead(current, head)
      current = commit
      if not head.commit.isIn(start):  # Head named twice holds itself, so it counts none.
        for other in heads:
          if other.commit != head.commit and head.commit.isIn(other.commit):
            trial.holders.add other.name
      result.add trial
  finally:
    for (name, value) in before:
      if value.len > 0: putEnv(name, value) else: delEnv(name)
    removeDir(store)


func shorten(commit: string): string = commit[0 ..< min(LENGTH_SHORT, commit.len)]
  ## Read first digits of commit, as line prints it.


func linesTrials*(base, commit: string; trials: openArray[Trial]): seq[string] =
  ## Compose lines that run prints: base, each merge, each conflict, heads held, then both orders.
  ##   Hook reads both orders back (`ordersIn`), and only those of run on `main` of origin.
  let
    merging = trials.filterIt(it.isMerging)
    orders = [trials.toSeq, merging].mapIt(
      if it.len == 0: NONE_MERGING else: it.mapIt(it.head.name).join(", ")
    )
    # Holder that conflicts lands nothing, and one that no other holds lands most.
    holders = merging.mapIt((name: it.head.name, is_top: it.holders.len == 0))
  result.add "Base `" & base & "` stands at " & commit.shorten &
    ". Each head merges into result of those above it, as GitHub merges."
  for trial in trials:
    let
      name = trial.head.name
      place = if name.numberPull.len > 0: " at " & trial.head.commit.shorten else: ""
    result.add name & place & (
      if trial.is_held: " stands in that result already."
      elif trial.isMerging: " merges."
      elif trial.conflicts.len == trial.count_ancestors:
        " conflicts, so each line below leaves it out."
      else:
        " conflicts from " & $trial.conflicts.len & " of " & $trial.count_ancestors &
          " ancestors, so GitHub can refuse it, and each line below leaves it out."
    )
    let tops = holders.filterIt(it.is_top and it.name in trial.holders)
    if tops.len > 0:
      result[^1].add " " & tops[0].name & " holds it, so merge of " & tops[0].name &
        " alone lands both."
    for conflict in trial.conflicts:
      result.add "  From ancestor " & conflict.ancestor.shorten & ": " &
        conflict.paths.mapIt("`" & it & "`").join(", ") & "."
  let pairs = collect:
    for trial in trials:
      for holder in holders:
        if holder.name in trial.holders: trial.head.name & JOINT_HELD & holder.name
  if pairs.len > 0: result.add LABEL_HELD & base & ": " & pairs.join(", ")
  result.add LABEL_TESTED & base & ": " & orders[0]
  result.add LABEL_MERGING & base & ": " & orders[1]


func numbersOrder(text: string): seq[int] =
  ## Read numbers of order that line gives, as `#1800, #1792`; empty where it names commit.
  let names = text.strip.split(", ")
  if not names.allIt(it.len > 1 and it[0] == '#' and it[1..^1].allCharsInSet(Digits)): return
  names.mapIt(it[1..^1].parseInt)


func pairsHeld(text: string): seq[tuple[part, whole: int]] =
  ## Read pairs that line of heads held gives, as `#7 by #10, #8 by #10`; pair of commit gives none.
  for pair in text.strip.split(", "):
    let numbers = pair.split(JOINT_HELD).mapIt(it.numbersOrder)
    if numbers.len == 2 and numbers.allIt(it.len == 1):
      result.add (part: numbers[0][0], whole: numbers[1][0])


func ordersIn*(text: string): seq[Order] =
  ## Read orders that each run of `koch merges` printed into text, in order.
  ##   Run on other base than `main` of origin gives none, since pull request merges there.
  ##   Line of what merges reads alone too, as `tail` can leave it, and then tested itself alone.
  ##     Cost: heads held then go unread.
  const
    tested = LABEL_TESTED & BASE_PULL & ": "
    merging = LABEL_MERGING & BASE_PULL & ": "
    held = LABEL_HELD & BASE_PULL & ": "
  var
    is_open = false  # Whether line of order tested stands above, with none of that merges yet.
    pairs: seq[tuple[part, whole: int]]  # Heads held that line above order gives.
  for line in text.splitLines:
    if line.startsWith(held): pairs = line[held.len..^1].pairsHeld
    elif line.startsWith(tested):
      let numbers = line[tested.len..^1].numbersOrder
      is_open = numbers.len > 0
      if is_open: result.add Order(tested: numbers, held: pairs)
      pairs = @[]
    elif line.startsWith(merging):
      let numbers = line[merging.len..^1].numbersOrder
      if is_open: result[^1].merging = numbers
      elif numbers.len > 0: result.add Order(tested: numbers, merging: numbers)
      is_open = false
