## Judge branch as merged with base, by koch built from that merge, as runner judges merge ref
##     (#893).
##   Runner checks out merge ref for each job judging tree but `check-drift`, so checker of base
##       judges there.
##   `koch check` judges same merge, so drift names no checker (`base.nim`).
##
##   Clean checkout whose HEAD lacks base is merged with it in second tree.
##     Second tree stays in git dir of checkout, out of view of checkout.
##     Each checkout keeps its own, as worktree of subagent does.
##   Mark of `pre-push` hook, drift, branch name and hooks read checkout itself.
##   Static pass and suites alone read second tree.
##   HEAD of second tree is merge commit of its own, base its second parent.
##     So `linesOwned` there reads lines branch owns.
##     No branch holds commit.
##   Rejected: `git merge --no-commit`, which leaves HEAD at tip of branch.
##     So `linesOwned` diffs merged tree from old fork, and reads lines base gained as branch's.
##   Merge is read by `merge-tree --write-tree` before second tree moves, so conflict leaves it
##       as it was.
##   Conflict is finding asking for merge of base.
##     Assumed from GitHub documentation: GitHub runs no `pull_request` workflow on conflicting
##         pull request.
##     So runner agrees.
##   Second tree stays, so ignored state suites restore there is restored once.
##     That state holds `dependencies/`, `node_modules/` and `build/`.
##   Checkout is forced and untracked files are cleaned, ignored ones kept, so tree holds merge
##       exactly.
##     Clean runs only where git names second tree as top of its own worktree.
##   Koch of merge builds beside second tree, with cache of its own.
##     Cache is keyed on object ids of its sources in merge, as `.claude/hooks.sh` keys built koch.
##     Warm run builds nothing.
##     Its compiler is one pin of `curator/overseer` in merge names, as `NIM_VERSION` of merge
##         builds it on runner.
##     Rejected: `nim r` of merge, which turns each exit of koch into 1, so failed build reads as
##         findings.
##   Dirty checkout is judged in place, and its content is marked where HEAD holds base.
##     `readTree` reads uncommitted and untracked files, which merge of commits misses.
##   Checkout holding base is its own merge, so it is judged in place too.
##   Koch of merge is handed commit of base, which its HEAD holds.
##     So it judges in place and never merges again.
##   Detached HEAD records no mark on either path, since no branch holds its tree.
##     Second tree is detached, so its own run records none.
##
##   Cost: conflict blocks each push, since no mark is written.
##   Cost: hooks, `koch fix` and `koch stamp` keep checker of branch until it merges base.
##   Cost: second tree holds one more checkout and what suites restore there.
##   Cost: cold build of koch follows each change of checker on base.
##   Cost: two runs of `koch check` at once in one checkout share one second tree.
##   Cost: `merge-tree --write-tree` needs git 2.38 or newer. Assumed from release notes of git
##     2.38.0, which add that mode.
##   Cost: move of main checkout breaks link of its second tree.
##     `git worktree repair <second tree>` in checkout repairs it, and bare `repair` does not.
##     Moved linked worktree keeps second tree, since git dir holding it stays.

{.experimental: "strictFuncs".}

import std/[options, os, sequtils, strutils]
import ../../crier/src/crier
from ../../knoller/src/knoller/command import runGit
import ../../knoller/src/knoller
import ./[base, checker, compilers, findings, hooks, layout, plan, projects, toolchain, tree]


const  #  Name second tree where koch judges merge, and what it holds.
  DIRECTORY_MERGE* = "koch-merge"
    ## Name second tree, in git dir of checkout, where `koch check` judges branch merged with base.
  DIRECTORY_MERGE_BUILD = "koch-merge-build"
    ## Name folder holding koch of merge, its key and its cache, beside second tree in git dir.
  NAME_KOCH = "koch"  ## Name binary of koch of merge; its key sits beside it, with `.key` added.
  MESSAGE_MERGE = "Merge base, for koch check"
    ## Spell subject of merge commit, which no branch holds.


type  #  Define merge of branch with base, and verdict on it.
  Merge* = object  ## Define merge of branch with base, as second tree holds it.
    directory*: string  ## Locate top of second tree, in git dir of checkout.
    base*: string  ## Name commit of base, second parent of merge; koch of merge compares with it.
    tree*: string  ## Name tree of branch at HEAD, which mark records once merge passes.
    findings*: seq[Finding]
      ## List what stops judgement, such as conflict; second tree stays as it was.

  Verdict* = object  ## Define what judgement of checkout as merged with base gives `koch check`.
    is_merged*: bool  ## Tell whether second tree judged checkout; else checkout is judged in place.
    code*: int
      ## Hold exit code of `koch check`: that of koch of merge, else 1 where findings stop it.
    findings*: seq[Finding]  ## List drift, conflict, compiler or build that stops judgement.


proc fileMark*(root: string): string =
  ## Read path of check mark, in git dir git names for this checkout.
  pathMark(root, fieldsGit(root, ["rev-parse", "--git-dir"])[0].strip)


proc isDetached(root: string): bool =
  ## Decide whether HEAD of checkout is detached, i.e. no branch holds its tree.
  fieldsGit(root, ["rev-parse", "--abbrev-ref", "HEAD"])[0].strip == "HEAD"


proc isDirty(root: string): bool =
  ## Decide whether checkout holds edit not committed, or file git neither tracks nor ignores.
  fieldsGit(root, ["status", "--porcelain"]).len > 0


proc isBehind(root, base: string): bool =
  ## Decide whether HEAD lacks base.
  let (_, failure, code) = runGit(root, ["merge-base", "--is-ancestor", base, "HEAD"])
  if code > 1: raise newException(IOError, "git failed; got `" & failure.strip & "`.")
  code == 1


proc isMerging*(root, base: string): bool =
  ## Decide whether `koch check` judges checkout in second tree: working tree clean, and HEAD
  ##   lacking base.
  not root.isDirty and root.isBehind(base)


proc isTop(directory: string): bool =
  ## Decide whether git names directory as top of worktree of its own, so clean stays inside it.
  try: sameFile(fieldsGit(directory, ["rev-parse", "--show-toplevel"])[0].strip, directory)
  except IOError, OSError: false


proc placeSecond(root, directory, commit: string): seq[Finding] =
  ## Put second tree at commit exactly, untracked files cleaned and ignored ones kept.
  ##   Directory git names as no top of its own is left to person.
  ##     Clean there would reach files of other tree.
  if not dirExists(directory):
    discard fieldsGit(root, ["worktree", "add", "-q", "--force", "--detach", directory, commit])
  elif directory.isTop:
    discard fieldsGit(directory, ["checkout", "-q", "--force", "--detach", commit])
    discard fieldsGit(directory, ["clean", "-q", "-f", "-d"])
  else:
    result.add finding(
      directory,
      0,
      Check.TreeSecond,
      "Second tree is no worktree of its own; got `" & directory & "`.",
      help = "remove it, then check again",
    )


proc writeSecond*(root, commit, name: string): (string, seq[Finding]) =
  ## Check commit out in second tree of that name, in git dir of checkout; give its top.
  let directory = fieldsGit(root, ["rev-parse", "--absolute-git-dir"])[0].strip / name
  (directory, placeSecond(root, directory, commit))


proc writeMerge*(root, base: string): Merge =
  ## Merge HEAD with base into second tree, as merge commit of its own whose second parent is base.
  ##   Conflict names each path, and leaves second tree as it was.
  let head = fieldsGit(root, ["rev-parse", "HEAD"])[0].strip
  result = Merge(
    directory: fieldsGit(root, ["rev-parse", "--absolute-git-dir"])[0].strip / DIRECTORY_MERGE,
    base: fieldsGit(root, ["rev-parse", base & "^{commit}"])[0].strip,
    tree: fieldsGit(root, ["rev-parse", "HEAD^{tree}"])[0].strip,
  )

  # Read merge before second tree moves: exit 1 with tree written is conflict, else failure.
  let (output, failure, code) = runGit(
    root,
    ["merge-tree", "--write-tree", "-z", "--name-only", "--no-messages", head, result.base],
  )
  let fields = output.split('\0').filterIt(it.len > 0)
  if code == 1 and fields.len > 0:
    result.findings.add finding(
      "",
      0,
      Check.ConflictMerge,
      "Branch conflicts with base, so no merge of them can be judged; got `" &
        fields[1 .. ^1].join(", ") & "`.",
      help = "merge base, resolve each conflict, then check again, as /sync says",
    )
    return
  if code != 0: raise newException(IOError, "git failed; got `" & failure.strip & "`.")

  # Write merge commit, then put second tree at it exactly.
  let commit = fieldsGit(
    root,
    @IDENTITY_KOCH &
      @["commit-tree", fields[0].strip, "-p", head, "-p", result.base, "-m", MESSAGE_MERGE],
  )[0].strip
  result.findings = placeSecond(root, result.directory, commit)


proc keyKoch(directory: string): string =
  ## Read object ids of sources koch builds from at HEAD of second tree.
  ##   Paths are those `.claude/hooks.sh` keys built koch with.
  ##   Empty where HEAD holds none, so build runs.
  ##   `ls-tree` lists each path HEAD holds and skips one it lacks.
  ##     `rev-parse` instead stops at first path HEAD lacks.
  ##     So no path that exists drops out of key.
  let paths = @FILES_CHECKER & @[DIRECTORY_OVERSEER.pathNimble, DIRECTORY_CHECKER] &
    @FILES_KNOLLER & @FILES_CRIER & @FILES_BOUNCER & @FILES_KNOWER & @FILES_TALLIER
  fieldsGit(directory, @["ls-tree", "-z", "HEAD", "--"] & paths).join("\n")


proc runMerge*(
  merge: Merge, branch: string, toolchains: var Toolchains, form = ""
): tuple[code: int, found: seq[Finding]] =
  ## Run `check` of koch of merge in second tree for branch, against base merge holds.
  ##   Build that koch first where its sources moved, on compiler pin of merge names.
  ##   Exit code of that run, else finding where no compiler serves pin or build fails.
  ##   Form `--form` named passes on, so both kochs print alike.
  ##   None named leaves that koch to read its own terminal.
  let
    nimble = merge.directory / DIRECTORY_OVERSEER.pathNimble
    pin = if fileExists(nimble): readFile(nimble).pinNim else: none(string)
    bin = if pin.isSome: toolchains.fetchBin(pin.get) else: some("")
  if bin.isNone:
    return (1, missing(DIRECTORY_OVERSEER, pin.get, binCached(toolchains.root, pin.get)))

  # Build beside binary, then rename, so no run takes half-written file.
  #   Failed build keeps one it had, under its own key, so next run builds again.
  let
    built = merge.directory.parentDir / DIRECTORY_MERGE_BUILD
    binary = built / NAME_KOCH
    key = merge.directory.keyKoch
    is_current =
      key.len > 0 and fileExists(binary) and fileExists(binary & ".key") and
        readFile(binary & ".key") == key
  if not is_current:
    createDir(built)
    let
      building = binary & "." & $getCurrentProcessId()
      code = runIn(
        merge.directory,
        bin.get.pathNim,
        ["c", "--hints:off", "--nimcache:" & built / "nimcache", "-o:" & building, PATH_KOCH],
        bin.get,
      )
    if code != 0:
      removeFile(building)
      return (1, @[finding(
        PATH_KOCH,
        0,
        Check.BuildMerge,
        "Koch of merge with base failed to build, as compiler says above; got exit `" & $code &
          "`.",
        help = "merge base, then fix what breaks it",
      )])
    moveFile(building, binary)
    writeFile(binary & ".key", key)
  var arguments = @[
    "check", "--root:" & merge.directory, "--branch:" & branch, "--base:" & merge.base,
  ]
  if form.len > 0: arguments.add "--form:" & form
  (runIn(merge.directory, binary, arguments, bin.get), @[])


proc judgeMerged*(
  root, base, branch: string, toolchains: var Toolchains, form = ""
): Verdict =
  ## Judge clean checkout lacking base as merged with it, as `koch check` does.
  ##   Drift of checkout runs first, then merge in second tree, then `check` of koch of that merge
  ##       for branch.
  ##   Mark of `pre-push` hook records tree of branch where that run exits 0 on branch checked out.
  ##     It records it in no other case.
  ##   Checkout judged in place gives verdict not merged.
  ##   Detached HEAD records no mark, as in place: no branch holds its tree.
  if not root.isMerging(base): return
  result = Verdict(is_merged: true, code: 1, findings: checkBase(readDrift(root, base)))
  if result.findings.len > 0: return
  let merged = writeMerge(root, base)
  result.findings = merged.findings
  if result.findings.len > 0: return
  echo "Koch of merge with base judges branch, in `" & merged.directory & "`."
  let (code, found) = runMerge(merged, branch, toolchains, form)
  (result.code, result.findings) = (code, found)
  if code != 0 or found.len > 0: return
  if root.isDetached:
    echo "Detached HEAD holds no branch; nothing recorded for pre-push hook."
    return
  writeFile(root.fileMark, merged.tree & "\n")
  echo "Tree hash of branch recorded for pre-push hook, as its merge passed."


proc judgeCheckout*(
  root, base, branch: string,
  toolchains: var Toolchains,
  judge_in_place: proc(): int,
  form_named = "",
  form = Form.Line,
  is_colored = false,
): int =
  ## Judge checkout as `koch check` does, and give its exit code.
  ##   Judge it as merged with base where clean HEAD lacks base (`judgeMerged`).
  ##   Else judge it in place through `judge_in_place`, which koch holds.
  ##   Finding that stops merge is reported here, at exit 1, in form koch reads.
  ##   Form `--form` named passes on to koch of merge.
  let verdict = judgeMerged(root, base, branch, toolchains, form_named)
  if not verdict.is_merged: return judge_in_place()
  if verdict.findings.len > 0:
    verdict.findings.report(form, is_colored)
    echo "Merge with base not judged; fix findings above, then run again."
  verdict.code


proc contentJudged*(root: string): Option[string] =
  ## Read tree of working files as run begins, for mark; none, with its reason, where git cannot.
  try: some(root.treeWorking)
  except IOError as error:
    echo "Working files unread, so nothing will be recorded for pre-push hook: " & error.msg
    none(string)


proc recordMark*(root, base: string; judged: Option[string]) =
  ## Record tree that green run in place judged, for `pre-push` hook, or say why none is.
  ##   Tree is content that run found as it began (`contentJudged`), with each edit not committed.
  ##     So commit that holds same content keeps pass, and check runs once for both.
  ##   Record nothing where HEAD is detached, as second tree is, since no branch holds its tree.
  ##   Nor where content moved while run went on, since suites read files late.
  ##   Nor where HEAD lacks base, since nothing judged its merge with base.
  if root.isDetached:
    echo "Detached HEAD holds no branch; nothing recorded for pre-push hook here."
  elif judged.isNone or root.contentJudged != judged:
    echo "Working files moved while check ran, or git cannot read them; nothing recorded for " &
      "pre-push hook."
  elif root.isBehind(base):
    echo "HEAD lacks `" & base & "`, so nothing judged their merge; nothing recorded for " &
      "pre-push hook. Merge it, or commit and run again."
  else:
    writeFile(root.fileMark, judged.get & "\n")
    echo "Tree hash recorded for pre-push hook; commit of same content keeps it."
