## Enumerate repository through git and read registered files into `Tree`.
##   Git decides what exists: tracked plus untracked-unignored files.
##     So build products never reach checks, and every file that would commit does.
##   Paths arrive NUL-separated (`-z`), so no path is quoted, whatever it holds.
##   Patch that `linesOwned` reads is one exception.
##     There git quotes path holding quote, backslash or control character, and such path owns no
##         line.
##   Same door serves branch context:
##     Checkout holding directory.
##     Changed paths, and paths base gained.
##     File as revision holds it.
##     Commit subjects since base, and oldest commit outside `--recent` window.
##   It also points git at hooks of checkout, on each subcommand of koch.
##
##   Git runs as direct process with argument list, never through shell.
##     It runs through knoller's `runGit`, which command line of knoller lists directory with too.
##     So nothing is quoted.
##     `execCmdEx` is rejected because it reads by line, appends newline to NUL output, and joins
##         stderr to stdout.
##
##   Cost: needs git on PATH and repository root; tests build throwaway repositories.

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, sequtils, sets, strutils, tables]
from ../../knoller/src/knoller/chain import FILE_LOCK
from ../../knoller/src/knoller/command import runGit
import ./[commits, domains, english, kinds, layout, scope]

export layout.Entry, layout.Tree


const
  IDENTITY_KOCH* = ["-c", "user.name=koch", "-c", "user.email=koch@example.invalid"]
    ## Name author of commit that koch makes for its own reading, as arguments of git before its
    ##     subcommand; no branch holds such commit.
  LENGTH_COMMIT = 9  ## Count digits of commit that line shows, as `%h` of git gives them here.


func shorten*(commit: string): string = commit[0 ..< min(LENGTH_COMMIT, commit.len)]
  ## Read first digits of commit, as each line of koch shows it.


proc fieldsGit*(root: string, arguments: openArray[string]): seq[string] =
  ## Run git in root, return NUL-separated stdout fields; raise on non-zero exit.
  ##   Streams are read apart (`runGit`).
  ##     Git writes warning to stderr, ending it in newline rather than in NUL.
  ##     So stream carrying both would leave warning glued to first field.
  ##     `diff base...HEAD` warns whenever branch and base share two merge bases, which is ordinary.
  ##       Glued field then starts with `warning:` rather than with path.
  ##   Stderr is kept rather than dropped: it is where git says why it failed, and `IOError`
  ##     carries it.
  let (output, failure, code) = runGit(root, arguments)
  if code != 0: raise newException(IOError, "git failed; got `" & failure.strip & "`.")
  output.split('\0').filterIt(it.len > 0)


proc linesCommitted*(
  root, commit, opening: string; paths: openArray[string]
): seq[string] =
  ## Read each line that opens with text `opening`, over files at paths in commit or tree.
  ##   One call of git reads every file, and gives each line apart, also where file lacks its last
  ##       newline.
  ##   Each path is pathspec of git.
  ##   Empty where no line opens so; `IOError` where git fails.
  let (output, failure, code) = runGit(root, @[
    "grep", "--no-color", "--no-column", "--no-line-number", "-h", "-e", "^" & opening, commit,
    "--",
  ] & @paths)
  if code == 1 and failure.len == 0: return  # No line matches.
  if code != 0: raise newException(IOError, "git failed; got `" & failure.strip & "`.")
  output.splitLines.filterIt(it.len > 0)


proc fetchMain*(root: string) =
  ## Fetch `main` of origin, again where git could not lock its ref.
  ##   Worktrees of one clone share `refs/remotes/origin/main`, so two runs of koch meet there.
  ##     Git refuses fetch whose ref moved since it read it, and next try reads it as it stands.
  ##   Any other failure raises at once, as network that is gone.
  ##   Tries are three, so run loses to two others at once, as many as one machine runs beside it.
  ##   Cost: lock that git left behind, as one killed did, takes each try before it raises.
  ##   Cost: words of git are read, so git that words refusal otherwise gets one try.
  const
    tries = 3
    refusals = ["cannot lock ref", "fetching ref"]  # Second is of git 2.51 to 2.53.
  for i in 1..tries:
    try:
      discard fieldsGit(root, ["fetch", "-q", "origin", MAIN])
      return
    except IOError as error:
      if i == tries or not refusals.anyIt(it in error.msg): raise


proc treeWorking*(root: string): string =
  ## Write tree of working files, as commit of each of them would hold it, and read its hash.
  ##   File git does not track counts, and file git ignores does not, as `readTree` reads them.
  ##   Clean checkout gives tree of HEAD.
  ##   Git stages into copy of index, so what delegate staged stays as it is.
  ##     Copy is named by process, so two runs at once in one checkout never share it.
  ##     It keeps time of index, since git reads file again only where its time is no older than
  ##         that, as after edit in second in which index was written.
  ##   Raise `IOError` where git cannot stage file, as folder that holds repository with no commit.
  ##   Cost: git keeps object of each file that moved, until it collects garbage.
  const variable = "GIT_INDEX_FILE"
  let
    named = fieldsGit(root, ["rev-parse", "--git-path", "index"])[0].strip
    index = if named.isAbsolute: named else: root / named
    copied = index & "." & $getCurrentProcessId()
    before = getEnv(variable)
  if index.fileExists:
    copyFile(index, copied)
    setLastModificationTime(copied, getLastModificationTime(index))
  putEnv(variable, copied.absolutePath)
  try:
    discard fieldsGit(root, ["add", "-A"])
    result = fieldsGit(root, ["write-tree"])[0].strip
  finally:
    if before.len > 0: putEnv(variable, before) else: delEnv(variable)
    removeFile(copied)


proc commitWorking*(root, tree: string): string =
  ## Commit tree of working files on top of HEAD, and name that commit; HEAD where it holds tree.
  ##   So diff against base reads edit not committed, as diff of its commit would.
  ##   No branch names commit made here, so git drops it in time.
  if fieldsGit(root, ["rev-parse", "HEAD^{tree}"])[0].strip == tree: return "HEAD"
  fieldsGit(
    root, @IDENTITY_KOCH & @["commit-tree", tree, "-p", "HEAD", "-m", "working files"]
  )[0].strip


proc checkoutAt*(root, directory: string): Option[string] =
  ## Read top of checkout of this repository holding directory.
  ##   None where git places directory in other repository, which keeps its own branch.
  ##     Hook holds this repository alone.
  ##   Worktree shares root's git store, so both name one common directory. Directory in no
  ##     repository, or git failing, reads as root, so failure still holds root's rule. Path not
  ##     yet written is read from nearest directory that exists.
  ##   Root reads by its real path there too, as git names each other top.
  ##     So file whose links `pathReal` resolved compares with it whichever way root is spelt
  ##         (#883).
  var at = directory
  while at.len > 1 and not dirExists(at): at = at.parentDir
  const common = ["rev-parse", "--path-format=absolute", "--git-common-dir"]
  try:
    if fieldsGit(at, common)[0].strip != fieldsGit(root, common)[0].strip: return none(string)
    return some(fieldsGit(at, ["rev-parse", "--show-toplevel"])[0].strip)
  except IOError: discard
  try: some(expandFilename(root))
  except OSError: some(root)


proc setPathHooks*(root: string) =
  ## Set `core.hooksPath` of checkout to `DIRECTORY_HOOKS` where git names other path or none.
  ##   Each subcommand of koch calls it, so each harness running koch gets git hooks.
  ##     None has to remember step, as Architect ruled on #891.
  ##   Read comes first, and write only where value differs.
  ##     So hooks running at once take no lock of `.git/config` once it is set.
  ##   Nothing prints, since `runGit` reads both streams.
  ##     CI reads output of `list-projects`, and hook answers on stdout.
  ##   Failure of git, lock held included, fails no subcommand.
  ##   Path is relative, so git finds it at top of each worktree, and one write serves each one.
  ##   Cost: one read of git on each run of koch.
  ##     Person who removes value gets it back at next subcommand.
  ##     Harness that sets global hooks path of its own loses it in this checkout.
  let named =
    try: fieldsGit(root, ["config", "--get", "core.hooksPath"]).join.strip
    except IOError, OSError: ""  # Unset key fails, as no repository and no git do.
  if named == DIRECTORY_HOOKS: return
  try: discard fieldsGit(root, ["config", "core.hooksPath", DIRECTORY_HOOKS])
  except IOError, OSError: discard  # Lock of run at once, or no repository: subcommand goes on.


proc listPaths*(root: string): seq[string] =
  ## List files git sees, i.e. cached plus others minus ignored, existing on disk, sorted.
  fieldsGit(root, ["ls-files", "-z", "--cached", "--others", "--exclude-standard"])
    .filterIt(fileExists(root / it))
    .deduplicate
    .sorted


proc readTree*(root: string): Tree =
  ## Read every listed file whose kind is registered; unregistered entries carry no content.
  ##   Binary carries its size in place of content, since each check of tree reads content as text.
  for path in root.listPaths:
    var e = Entry(path: path, kind: path.classify)
    if e.kind.isSome:
      if e.kind.get.rule.syntax == Syntax.Binary: e.size = int(getFileSize(root / path))
      else: e.content = readFile(root / path)
    result.add e


proc pathsChanged*(root, base: string; tip = "HEAD"): seq[string] =
  ## List paths differing between merge base of `base` and tip; renames show as two paths.
  ##   Tip is commit: HEAD, commit that push sends, or one that holds working files.
  fieldsGit(root, ["diff", "-z", "--name-only", "--no-renames", base & "..." & tip])


proc patchPath*(root, base, path: string; tip = "HEAD"): string =
  ## Read `-U0` patch of one path between merge base of `base` and tip, as `pathsChanged` spans.
  ##   Output is patch text rather than NUL-separated fields, so it joins back whole.
  fieldsGit(root, [
    "diff", "-U0", "--no-color", "--no-prefix", "--no-renames", base & "..." & tip, "--", path,
  ]).join


func linesHunks*(diff: string): Table[string, HashSet[int]] =
  ## Read lines each hunk of `git diff -U0 --no-prefix` adds, by path after change.
  ##   Deleted file adds none.
  ##   Hunk that only deletes owns line on each side of it, which may now join.
  ##   Header of file runs from `diff --git` to its first hunk, so body line opening `+++` is
  ##     content, never path. Git ends path holding space with tab, which is cut.
  var
    path = ""
    is_header = false
  for line in diff.splitLines:
    if line.startsWith("diff --git "): (path, is_header) = ("", true)
    elif is_header and line.startsWith("+++ "):
      let named = line["+++ ".len .. ^1].strip(leading = false, chars = {'\t'})
      path = if named == "/dev/null": "" else: named
    elif line.startsWith("@@ "):
      is_header = false
      if path.len == 0: continue
      let
        span = line.split(' ')[2][1 .. ^1].split(',')  # `+start[,count]` of new side
        start = span[0].parseInt
        count = if span.len > 1: span[1].parseInt else: 1
        lines =
          if count == 0: toSeq(max(start, 1) .. start + 1)  # deletion: line on each side
          else: toSeq(start ..< start + count)
      for n in lines: result.mgetOrPut(path, initHashSet[int]()).incl n


proc linesOwned*(root: string, tree: Tree, base: string): Table[string, HashSet[int]] =
  ## Read lines branch changed since merge base of `base`, working tree included.
  ##   Each is widened to opening of its prose block (`linesOpening`).
  ##   Exact rename changes no line.
  ##   Working tree is read, as `readTree` reads it, so line of finding and of change agree.
  ##   Cost: file git does not track yet owns no line, until it is added.
  let
    fork = fieldsGit(root, ["merge-base", base, "HEAD"])[0].strip
    (output, failure, code) = runGit(root, [
      "-c", "core.quotePath=false", "diff", "-U0", "--no-color", "--no-prefix",
      "--find-renames", fork,
    ])
  if code != 0: raise newException(IOError, "git failed; got `" & failure.strip & "`.")
  result = output.linesHunks
  for entry in tree:
    if entry.kind == some(Kind.Markdown) and entry.path in result:
      result[entry.path] = linesOpening(entry.content, result[entry.path])


proc revBefore*(root: string, days: int): string =
  ## Read newest commit older than window; empty when no commit is that old.
  ##   Output is newline-terminated rather than NUL-separated, so field is stripped.
  let fields = fieldsGit(root, ["rev-list", "-1", "--before=" & $days & " days ago", "HEAD"])
  if fields.len == 0: "" else: fields[0].strip


proc pathsMoved*(root, base: string; tip = "HEAD"): seq[string] =
  ## List paths on both sides of rename that scope exempts, old path then new one.
  ##   `--name-status` reports score, old path, new path.
  ##   Exact rename (`R100`) is file moved and not edited.
  ##     Git pairs exact renames before any other, so edited file is never mistaken for moved one.
  ##   Lock renamed at lower score is read at merge base and at tip.
  ##     It passes only where its one edit is name of its nimble copy (`isLockMoved`, #631).
  ##   Cost: merge base and two reads of git for each such lock; branch moving none pays nothing.
  let fields = fieldsGit(
    root, ["diff", "-z", "--name-status", "--find-renames", base & "..." & tip]
  )
  var
    fork = ""  # Merge base, read on first lock that needs it.
    i = 0
  while i + 2 < fields.len:
    if not fields[i].startsWith("R"):
      i += 2
      continue
    let (score, path_from, path_to) = (fields[i], fields[i+1], fields[i+2])
    i += 3
    if score != "R100":
      if not path_from.endsWith("/" & FILE_LOCK): continue
      if fork.len == 0: fork = fieldsGit(root, ["merge-base", base, tip])[0].strip
      let
        lock_from = fieldsGit(root, ["show", fork & ":" & path_from]).join
        lock_to = fieldsGit(root, ["show", tip & ":" & path_to]).join
      if not isLockMoved(path_from, path_to, lock_from, lock_to): continue
    result.add path_from
    result.add path_to


proc pathsGained*(root, base: string): seq[string] =
  ## List paths base holds that branch does not, i.e. what base gained since branch forked.
  ##   Mirror of `pathsChanged`: same three-dot range, other way round.
  fieldsGit(root, ["diff", "-z", "--name-only", "--no-renames", "HEAD..." & base])


proc textAt*(root, revision, path: string): string =
  ## Read file as revision holds it; empty where revision holds none.
  ##   Output is bytes of file rather than NUL-separated fields, so text file joins back whole.
  try: fieldsGit(root, ["show", revision & ":" & path]).join
  except IOError: ""


proc isAfter*(root, later, earlier: string): bool =
  ## Decide whether commit `later` is `earlier` or descends from it.
  ##   True where git reads either commit as none.
  ##     Shallow clone lacks old commits, and `findingsPruned` reads row naming commit log lacks
  ##         apart (`isReached`).
  runGit(root, ["merge-base", "--is-ancestor", earlier, later]).code != 1


proc isShallow*(root: string): bool =
  ## Decide whether history of checkout is cut, as clone of fixed depth cuts it.
  ##   Git that cannot answer reads as whole history, so check keeps its finding.
  try: fieldsGit(root, ["rev-parse", "--is-shallow-repository"]).join.strip == "true"
  except IOError: false


proc isReached*(root, commit: string): bool =
  ## Decide whether HEAD holds commit in history git has.
  ##   False where git lacks commit, or where cut of shallow clone parts it from HEAD.
  runGit(root, ["merge-base", "--is-ancestor", commit, "HEAD"]).code == 0


proc subjects*(root, base: string): seq[string] =
  ## List commit subjects reachable from HEAD but not `base`, merges excluded.
  ##   Each line of history stays together (`--topo-order`).
  ##     By date, merge of branch built at same time would put its commits between test and its fix.
  ##     Ladder of `commits.nim` reads test and its fix as neighbours.
  fieldsGit(root, ["log", "-z", "--format=%s", "--no-merges", "--topo-order", base & "..HEAD"])


proc namesProject*(root: string; commit = none(string)): seq[string] =
  ## List name of each project that commit holds; those of index where no commit is named.
  ##   Index holds project that commit about to land adds, and lacks one that it moves away.
  ##   Project is read by depth of its folder, and not by list of domains of today.
  ##     So commit from before domain took new name keeps its projects.
  ##   Cost: file that `git add -N` names counts, though commit leaves it out. Push hook reads tree.
  let paths =
    if commit.isSome:
      fieldsGit(root, ["ls-tree", "-r", "-z", "--name-only", commit.get, CURATOR, CONTRIBUTOR])
    else: fieldsGit(root, ["ls-files", "-z", "--", CURATOR, CONTRIBUTOR])
  for path in paths:
    let
      parts = path.split('/')
      depth = if parts[0] == CURATOR: 1 else: 2  # `curator/<name>`, `contributor/<domain>/<name>`.
    if parts.len > depth + 1 and parts[depth] notin result: result.add parts[depth]


proc commitsBranch*(root, base: string; tip = "HEAD"): seq[Commit] =
  ## Read commits reachable from tip but not `base`, newest first, merges excluded.
  ##   Each line of history stays together, as `subjects` reads them.
  ##   Paths come from `diff-tree` of each commit, so rename reads as both of its paths.
  ##   Projects are those of its own tree, so commit from before move keeps name it had.
  for hash in fieldsGit(
    root, ["log", "-z", "--format=%H", "--no-merges", "--topo-order", base & ".." & tip]
  ):
    let
      name = hash.strip
      message = fieldsGit(root, ["log", "-1", "-z", "--format=%s%x1f%b", name])[0]
      parts = message.split('\x1f', 1)
    result.add Commit(
      subject: parts[0],
      body: (if parts.len > 1: parts[1] else: ""),
      paths: fieldsGit(root, ["diff-tree", "-z", "--no-commit-id", "--name-only", "-r", name]),
      projects: root.namesProject(some(name)),
    )
