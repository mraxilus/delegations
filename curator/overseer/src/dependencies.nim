## Read nimble requirements and drive Atlas per project (Articles II.8, XI.3).
##   Requirements live in `<project>.nimble` as `requires "..."` lines.
##   `nim` itself is not package, and knoller reads its pin from same literals (`pins.nim`).
##     This module imports that scan (`requireLiterals`).
##   Project requiring packages carries `atlas.lock` (`atlas pin`).
##   `deps/` stays out of repository and `atlas rep` restores it from lock.
##   Pure part parses text and compares commits.
##   Effect part runs Atlas in project directory with `--noexec`, and reads commit of each
##       checkout through git.
##   Clone made before commit of lock lacks it, and `rep` fetches no whole commit (#1797).
##     Atlas 0.16.3 fetches one under its flag `--shallow` alone (`checkoutGitCommitFull` of
##         `gitops.nim`).
##     So `rep` would leave clone at its older commit, and suites would build older code.
##     Commit is therefore fetched first, alone, from address lock holds (`fetchCommits`).
##   Exit of `rep` is discarded, since it can fail where each checkout matches lock.
##     Atlas 0.14.7 exits 1 where it cannot read its list of packages.
##     It caches that list in `.cache` of `dependencies/`.
##   Success is judged by each checkout lock names, then by `atlas changed` exiting 0.
##   `atlas changed` exits 0 when checkout is absent entirely, warning only.
##     So existence of every directory lock names is demanded first.
##     Without it, restore that fetched nothing reports success (Atlas 0.14.7, 2026-11-16).
##   `atlas changed` exits 0 too while it warns that commit differs (Atlas 0.14.7, 2026-11-16;
##       #947).
##     So commit each present checkout stands at is held to commit lock holds for it.
##     Without it, checkout that `rep` cannot move to commit of lock gives no finding (#947).
##     Directory holding no commit git reads is finding too, since nothing shows it matches.
##     Item naming no commit is finding too, as `atlas changed` warns commit differs there
##         (Atlas 0.14.7).
##   Cost: two runs of git for each item of each lock, at each restore.
##
##   Lock also stores whole nimble file, and `atlas rep` writes that copy back over project's
##       file.
##     So requirement edited without regenerating lock is reverted, and silently.
##     Compilation never reads nimble, so nothing fails when edit is lost.
##     What fails is later check, on reverted line contributor never wrote.
##     Copy is therefore compared against committed file, and difference is finding.
##   Lock stores name of copy too, and `atlas rep` writes copy under it.
##     Name of other file writes second nimble file, so name is held to nimble file of project
##         (#631).
##   Comparison belongs to static pass, over tree as git holds it.
##     Run after restore, it would compare file against copy it was just written from.
##     It would then pass always, and cover nothing.
##
##   Cost: lock storing no copy is compared against nothing, for two reasons:
##     One lock is thin evidence for demanding key.
##     Lock with no copy reverts nothing either way.
##   Restore needs network only where checkout is absent or lacks commit of lock, since verdict
##       reads no cache.
##     Over warm checkouts with network cut, `atlas changed` exits 0 (Atlas 0.14.7, 2026-11-16).
##     So does `atlas --noexec rep` where its cache stands too (Atlas 0.14.7, 2026-11-16).
##     PROVENANCE.md, Dependencies, has time.
##     Project holding no lock has nothing to restore, and Atlas exits 1 there, reading no lock.
##     So runner touches only projects holding lock file.
##     So layout demands lock where packages are required.
##   Cost: cold restore clones each package, so it needs network.

{.experimental: "strictFuncs".}

import std/[json, options, os, sequtils, strutils, tables]
from ../../knoller/src/knoller/command import runGit
import ../../knoller/src/knoller
import ./[findings, projects]


const  #  Name files that hold dependencies of project, and keys that check reads there.
  DIRECTORY_DEPS = "deps"  ## Name directory Atlas restores into when `atlas.config` names none.
  ATLAS_CONFIG = "atlas.config"
    ## Name file where project names its checkout directory, under `deps`.
  MANIFEST_NODE* = "package.json"  ## Name Node manifest, naming tools project type-checks with.
  LOCK_NODE* = "package-lock.json"  ## Name Node lock, pinning every one of those to exact version.
  KEY_FILENAME* = "\"filename\":"  ## Spell key of lock line naming nimble copy, as Atlas writes it.
  COMMIT_SHORT = 5  ## Count fewest digits read as commit, as Atlas 0.16.3 does (`MinCommitLen`).
  COMMIT_WHOLE = 40  ## Count digits of whole commit, as Atlas 0.16.3 does (`isFull`).
  UNREADABLE = "Lock unreadable as JSON; got `"
    ## Spell opening of finding both lock readers report when JSON will not parse.


type Checkout* = object  ## Define one checkout lock names, and commit lock holds for it.
  name*: string  ## Name item, as lock keys it.
  directory*: string  ## Name directory of checkout, project-relative, `$deps` resolved.
  commit*: string  ## Name commit lock holds for checkout; empty where item names none.
  address*: string
    ## Locate repository that checkout clones, query cut; empty where item names none.


func isWhole(commit: string): bool =
  ## Tell whether text is whole commit, as pin of Atlas holds it.
  commit.len == COMMIT_WHOLE and commit.allCharsInSet(HexDigits)


func requirements*(nimble: string): seq[string] =
  ## Collect required packages from nimble text, `nim` excluded.
  for requirement in nimble.requireLiterals:
    if requirement.namePackage.toLowerAscii != NIM: result.add requirement


proc checkoutsLock*(lock: string, directory_deps = DIRECTORY_DEPS): seq[Checkout] =
  ## Read checkouts lock names with their commits, `$deps` resolved to project-relative directory.
  let node = parseJson(lock)
  if "items" notin node: return
  for name, item in node["items"]:
    if "dir" notin item: continue
    result.add Checkout(
      name: name,
      directory: item["dir"].getStr.replace("$deps", directory_deps),
      commit: item{"commit"}.getStr,
      address: item{"url"}.getStr.split('?')[0],
    )


proc directoryDeps*(config: string): string =
  ## Read directory `atlas.config` restores into, i.e. its `deps` key; default when absent.
  ##   Project names it in full (`dependencies`, Article V.9) or keeps Atlas default `deps`.
  let node = parseJson(config)
  if "deps" notin node: return DIRECTORY_DEPS
  let named = node["deps"].getStr
  if named.len == 0: DIRECTORY_DEPS else: named


proc nimbleLock*(lock: string): Option[string] =
  ## Read nimble copy lock stores, i.e. text `atlas rep` writes back over project's file.
  ##   Copy is array of lines.
  ##   Joining on newline reproduces original file exactly.
  ##     Final empty element carries its trailing newline.
  let node = parseJson(lock)
  if "nimbleFile" notin node: return
  let stored = node["nimbleFile"]
  if "content" notin stored: return
  var lines: seq[string]
  for line in stored["content"]: lines.add line.getStr
  some(lines.join("\n"))


func differenceFirst(stored, nimble: string): int =
  ## Read one-based line where two texts first differ; `0` when they are identical.
  let
    held = stored.split('\n')
    committed = nimble.split('\n')
  for i in 0 ..< max(held.len, committed.len):
    let
      a = if i < held.len: held[i] else: ""
      b = if i < committed.len: committed[i] else: ""
    if a != b: return i + 1
  0


proc checkNimbleLock*(path_nimble, path_lock, lock, nimble: string): seq[Finding] =
  ## Report lock's stored nimble differing from committed one, naming line about to be lost.
  ##   Finding points at nimble file rather than at lock.
  ##     That is file restore overwrites, and its line numbers are real.
  ##     Numbers inside stored copy resolve nowhere.
  var stored: Option[string]
  try:
    stored = lock.nimbleLock
  except CatchableError as e:
    return @[finding(path_lock, 0, Check.LockUnreadable, UNREADABLE & e.msg & "`.")]
  if stored.isNone: return
  let line = differenceFirst(stored.get, nimble)
  if line == 0: return
  let
    committed = nimble.split('\n')
    held = if line <= committed.len: committed[line - 1] else: ""
  result.add finding(
    path_nimble,
    line,
    Check.NimbleLock,
    "Lock's stored nimble differs here, and `atlas rep` writes it back over this file; got `" &
      held & "`.",
    help = "regenerate lock, or make its stored copy match",
  )


proc checkNameNimble*(path_nimble, path_lock, lock: string): seq[Finding] =
  ## Report lock naming its nimble copy after other file than nimble file of its project.
  ##   `atlas rep` writes copy under that name, so other name writes second nimble file.
  ##     Layout refuses that file.
  ##     Project move left one such lock (#631).
  ##   Finding points at lock, at line naming copy, since regenerating lock is fix.
  ##   Lock that will not parse is `checkNimbleLock`'s to report, so it is reported once.
  var node: JsonNode
  try:
    node = parseJson(lock)
  except CatchableError:
    return
  if "nimbleFile" notin node or "filename" notin node["nimbleFile"]: return
  let (named, expected) = (node["nimbleFile"]["filename"].getStr, path_nimble.extractFilename)
  if named == expected: return

  # Locate line naming copy, so finding opens where fix lands.
  var line = 0
  let lines = lock.split('\n')
  for i, text in lines:
    if text.strip.startsWith(KEY_FILENAME) and named in text:
      line = i + 1
      break
  result.add finding(
    path_lock,
    line,
    Check.NameLock,
    "Lock names nimble copy after nimble file of project, or `atlas rep` writes second one " &
      "beside it; got `" & named & "`.",
    expected = some(expected),
    help = "regenerate lock",
  )


proc checkCommitsLock*(path_nimble, lock, nimble: string): seq[Finding] =
  ## Report each requirement that names commit no item of lock holds, at its line.
  ##   Restore follows lock, so nimble file would name code that no build reads.
  ##   Requirement may shorten commit, and lock holds it whole, so start of commit matches.
  ##   Cost: item is found by commit and not by name, since lock keys item by name of its own.
  ##     So two requirements whose commits stand swapped pass.
  ##   Cost: tag or branch of hexadecimal digits alone reads as commit, as Atlas reads it too.
  ##   Cost: `requireLiterals` reads each line that opens with `requires`, alone.
  ##     So requirement on line after it passes, and one of block that build leaves out is held too.
  ##   Lock that will not parse is `checkNimbleLock`'s to report, so it is reported once.
  let
    lines = nimble.splitLines
    commits =
      try: lock.checkoutsLock.mapIt(it.commit)
      except CatchableError: return
  for i, line in lines:
    for requirement in line.requirements:
      let at = requirement.rfind('#')
      if at < 0: continue
      let commit = requirement[at+1..^1].strip
      if commit.len < COMMIT_SHORT or not commit.allCharsInSet(HexDigits): continue
      if commits.anyIt(it.startsWith(commit.toLowerAscii)): continue
      result.add finding(
        path_nimble,
        i + 1,
        Check.CommitLock,
        "Lock holds no item at commit that nimble file requires, and restore follows lock; got `" &
          requirement & "`.",
        help = "require commit that lock holds, or pin again",
      )


func helpCheckout(checkout: Checkout, path, failure: string): string =
  ## Name what left checkout at path apart from its lock, and what reader does about it.
  ##   Failure is what git said of its fetch; empty where fetch brought commit, or none ran.
  ##   Local edit is what is left then, and Atlas prints none of what git says of it.
  if failure.len > 0: "fetch of that commit failed, as git said `" & failure & "`"
  elif not checkout.commit.isWhole: "pin again, since lock must hold whole commit"
  else: "run `git status` in `" & path & "`, as local edit stops checkout"


func checkCommitCheckout*(
  path_lock: string, checkout: Checkout, commit_found: Option[string], help = ""
): seq[Finding] =
  ## Report checkout standing at other commit than lock holds for it, or at none git reads.
  ##   Finding names item and both commits, which `atlas changed` names only in its warning.
  if commit_found.isNone:
    return @[finding(
      path_lock,
      0,
      Check.CommitCheckout,
      "Checkout holds no commit git reads after restore; got `" & checkout.directory & "`.",
    )]
  if commit_found.get == checkout.commit: return
  result.add finding(
    path_lock,
    0,
    Check.CommitCheckout,
    "Checkout of `" & checkout.name & "` stands at other commit than lock holds after restore; " &
      "got `" & commit_found.get & "`.",
    expected = some(checkout.commit),
    help = help,
  )


proc readHead(directory: string): Option[string] =
  ## Read commit `HEAD` of checkout at directory names; none where git reads none there.
  ##   Git reads `.git` of directory alone.
  ##     Plain directory under project would read `HEAD` of repository holding it.
  ##     For knoller, that repository is package's own.
  ##   Exit decides, never output: git that reads no commit still prints `HEAD` it was given.
  let (output, _, code) = runGit(directory, ["--git-dir=.git", "rev-parse", "HEAD"])
  if code != 0: return
  some(output.strip)


proc readCheckouts(root, directory: string): seq[Checkout] =
  ## Read checkouts lock of project names, in directory its `atlas.config` names.
  ##   Raise where either file will not parse.
  let
    path_config = root / directory / ATLAS_CONFIG
    directory_deps =
      if fileExists(path_config): readFile(path_config).directoryDeps else: DIRECTORY_DEPS
  readFile(root / directory / FILE_LOCK).checkoutsLock(directory_deps)


proc fetchCommits*(root, directory: string): Table[string, string] =
  ## Fetch commit of lock into each clone that lacks it; read what git said where fetch failed.
  ##   Key is name of item, so `checkCheckouts` gives those words as cause of its finding.
  ##   Commit comes alone, by its name, from address of lock, so no name of clone moves.
  ##   Directory that Atlas has yet to clone fails here, and nothing reads that failure.
  ##   Commit not written whole is not fetched, and `checkCheckouts` reports it.
  ##     So text of lock never reaches git as option, and address follows `--`.
  ##   Lock that will not parse fetches nothing, and `checkCheckouts` reports it.
  ##   `--git-dir` holds git to clone, as in `readHead`.
  ##   Cost: one run of git for each item, and network only where clone lacks its commit.
  ##     Network that answers nothing holds each such clone until git gives up, one after other.
  var checkouts: seq[Checkout]
  try: checkouts = readCheckouts(root, directory)
  except CatchableError: return
  for checkout in checkouts:
    if not checkout.commit.isWhole: continue
    let path = root / directory / checkout.directory
    if runGit(path, ["--git-dir=.git", "cat-file", "-e", checkout.commit]).code == 0: continue
    let (_, failure, code) = runGit(
      path, ["--git-dir=.git", "fetch", "--quiet", "--", checkout.address, checkout.commit]
    )
    if code != 0: result[checkout.name] = failure.strip.splitLines.join("; ")


proc checkCheckouts*(
  root, directory: string, failures = initTable[string, string]()
): seq[Finding] =
  ## Report checkout lock names that is absent on disk or stands at other commit than lock holds.
  ##   Failures hold what git said of fetch, by name of item (`fetchCommits`).
  ##   Report lock that will not parse too.
  ##   One parse of lock serves both; absent checkout reads no commit, so it is one finding.
  let path_lock = directory & "/" & FILE_LOCK
  var checkouts: seq[Checkout]
  try:
    checkouts = readCheckouts(root, directory)
  except CatchableError as e:
    return @[finding(path_lock, 0, Check.LockUnreadable, UNREADABLE & e.msg & "`.")]
  for checkout in checkouts:
    let path = root / directory / checkout.directory
    if not dirExists(path):
      result.add finding(
        path_lock,
        0,
        Check.CheckoutMissing,
        "Checkout absent after restore; got `" & checkout.directory & "`."
      )
      continue
    let help = helpCheckout(checkout, path, failures.getOrDefault(checkout.name))
    result.add checkCommitCheckout(path_lock, checkout, path.readHead, help)


func differing*(directory: string, code: int): seq[Finding] =
  ## Report checkouts of project that `atlas changed` finds apart from lock, by its exit code.
  @[finding(
    directory & "/" & FILE_LOCK,
    0,
    Check.RestoreDependency,
    "Checkouts differ from lock; got exit `" & $code & "`.",
  )]


proc restoreDependencies(root: string, target: Target): seq[Finding] =
  ## Restore project's checkouts from lock through Atlas, judged by each checkout, then `changed`.
  ##   Atlas comes from same toolchain as compiler, since it records compiler it ran under.
  ##     It warns of environment mismatch when lock was written by another.
  echo "== " & target.directory
  let
    failures = fetchCommits(root, target.directory)
    atlas = target.bin.toolIn("atlas")
  discard runIn(root / target.directory, atlas, ["--noexec", "rep"], target.bin)
  result = checkCheckouts(root, target.directory, failures)
  let code = runIn(root / target.directory, atlas, ["changed"], target.bin)
  if code != 0: result.add differing(target.directory, code)


proc restoreAll*(root: string, targets: openArray[Target]): seq[Finding] =
  ## Restore every project holding lock file; project without one has nothing to restore.
  for target in targets:
    if fileExists(root / target.directory / FILE_LOCK):
      result.add restoreDependencies(root, target)


proc restoreNode*(root: string, target: Target): seq[Finding] =
  ## Restore project's node tools from its lock, as Atlas restores its Nim ones.
  ##   `npm ci` rather than `install`.
  ##     It installs exactly what lock names, and fails where manifest and lock disagree.
  ##     That is same contract `atlas changed` holds Nim side to.
  ##   Koch resolves Nim compiler it lacks and will not fetch node.
  ##     So absent npm is finding naming it rather than skip.
  ##     Check nobody notices doing nothing is worse than none.
  echo "== " & target.directory
  if findExe("npm").len == 0:
    return @[finding(
      target.directory & "/" & MANIFEST_NODE, 0,
      Check.RestoreNode,
      "Type check needs npm on `PATH`.",
      help = "install node, or drop this project's manifest",
    )]
  let code = runIn(root / target.directory, "npm", ["ci", "--no-audit", "--no-fund"], target.bin)
  if code != 0:
    result.add finding(
      target.directory & "/" & LOCK_NODE,
      0,
      Check.RestoreNode,
      "Node restore failed; got exit `" & $code & "`.",
    )
