## Replicate git enumeration of `tree.nim` header: real repository, real git, paths read back.

{.experimental: "strictFuncs".}

import std/[
  algorithm, options, os, osproc, sequtils, sets, strutils, tables, tempfiles, times, unittest,
]
from std/posix import close, dup, dup2, STDERR_FILENO, STDOUT_FILENO
import ../../src/[domains, layout, tree]
import ./fixtures



suite "Tree":
  test "git lists tracked and untracked files, never ignored ones":
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto(".gitignore", "bin/\n")
    root.writeInto("contributor/sincopa/alpha/src/x.nim", "discard\n")
    root.writeInto("bin/audit", "binary")
    root.writeInto("data.csv", "1,2\n")
    discard root.git("add .gitignore")
    check root.listPaths ==
      @[".gitignore", "contributor/sincopa/alpha/src/x.nim", "data.csv"]  # sorted, unquoted
    let entries = root.readTree
    check entries.mapIt(it.path) == root.listPaths  # same order
    check entries[1].kind.isSome and entries[1].content == "discard\n"  # registered kind read
    check entries[2].kind.isNone and entries[2].content.len == 0  # unregistered kind unread


  test "binary file gives its size and no content, so no check reads its bytes as text (#2123)":
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto("contributor/sincopa/alpha/a.3mf", "PK\x03\x04\0\xFF\t\n")
    root.writeInto("contributor/sincopa/alpha/a.nim", "discard\n")
    let entries = root.readTree
    check entries.mapIt(it.size) == @[8, 0]  # text keeps `0`, since its content tells
    check entries.mapIt(it.content) == @["", "discard\n"]


  test "changed paths and subjects since base":
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto(DIRECTORY_ALPHA & "/README.md", "# a\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(alpha): add readme'")
    discard root.git("checkout -q -b contributor/ronri/alpha/work")
    root.writeInto(DIRECTORY_ALPHA & "/x.nim", "discard\n")
    root.writeInto(DIRECTORY_ALPHA & "/README.md", "# b\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(alpha): add x'")
    discard root.git("mv " & DIRECTORY_ALPHA & "/x.nim " & DIRECTORY_ALPHA & "/y.nim")
    discard root.git("commit -q -m 'refactor(alpha): rename x'")
    check pathsChanged(root, "main") ==
      @[DIRECTORY_ALPHA & "/README.md", DIRECTORY_ALPHA & "/y.nim"]  # net change since base
    check subjects(root, "main") ==
      @["refactor(alpha): rename x", "feat(alpha): add x"]  # newest first, base excluded


  test "names of projects come from tree of commit, or from index where none is named":
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto(DIRECTORY_ALPHA & "/alpha.nimble", "version = \"0.1.0\"\n")
    root.writeInto("curator/audit/README.md", "# audit\n")
    root.writeInto("curator/README.md", "# curator\n")
    check root.namesProject.sorted == newSeq[string]()  # no file is in index yet
    discard root.git("add -A")
    check root.namesProject.sorted == @["alpha", "audit"]  # index of `curator` is no project
    discard root.git("commit -q -m 'feat(audit): add it'")
    discard root.git("mv curator/audit curator/overseer")
    check root.namesProject.sorted == @["alpha", "overseer"]  # move that is staged counts
    check root.namesProject(some("HEAD")).sorted == @["alpha", "audit"]  # commit keeps its names
    discard root.git("commit -q -m 'refactor(overseer): move audit'")
    root.writeInto("contributor/gone/beta/a.nim", "discard\n")  # domain that list of today lacks
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(beta): add it'")
    check commitsBranch(root, "main~2").mapIt(it.projects.sorted) ==
      @[@["alpha", "beta", "overseer"], @["alpha", "overseer"]]  # each by its own tree
    check commitsBranch(root, "main~2", "main~1").mapIt(it.projects.sorted) ==
      @[@["alpha", "overseer"]]


  test "content of working files reads as commit of them would, and leaves checkout as it was":
    # Case as found: reviewer of #1551 saw check of edit not committed plan no suite, since planner
    #     read HEAD, and still mark content that no suite ran on.
    #   Domain: clean checkout, edit, file git does not track, edit in second of its index, folder
    #       that git cannot stage.
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto(DIRECTORY_ALPHA & "/README.md", "# a\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(alpha): add readme'")
    discard root.git("checkout -q -b contributor/ronri/alpha/work")
    check root.treeWorking == root.git("rev-parse HEAD^{tree}").strip
    check commitWorking(root, root.treeWorking) == "HEAD"  # clean, so HEAD holds it
    root.writeInto(DIRECTORY_ALPHA & "/README.md", "# b\n")
    root.writeInto(DIRECTORY_ALPHA & "/x.nim", "discard\n")
    let status = root.git("status --porcelain")
    check pathsChanged(root, "main").len == 0  # HEAD alone holds neither edit
    check pathsChanged(root, "main", commitWorking(root, root.treeWorking)) ==
      @[DIRECTORY_ALPHA & "/README.md", DIRECTORY_ALPHA & "/x.nim"]
    check root.git("status --porcelain") == status and root.git("branch").count('\n') == 2

    # Read edit of same size and time as entry of index, which git reads again as index is no newer.
    #   Case as found: copy of index took time of its own, so git trusted entry and missed edit.
    #   Times are set, so test waits for no second to pass.
    let past = fromUnix(1_000_000_000)
    discard root.git("config core.trustctime false")
    root.writeInto("race.txt", "1\n")
    setLastModificationTime(root / "race.txt", past)
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(alpha): race'")
    root.writeInto("race.txt", "2\n")
    for path in [root / "race.txt", root / ".git" / "index"]: setLastModificationTime(path, past)
    check root.treeWorking != root.git("rev-parse HEAD^{tree}").strip

    # Fail where git cannot stage, and leave neither copy of index nor variable of it.
    createDir(root / "nested")
    discard (root / "nested").git("init -q")
    expect IOError: discard root.treeWorking
    check getEnv("GIT_INDEX_FILE").len == 0
    check toSeq(walkFiles(root / ".git" / "index.*")).len == 0


  test "subjects keep each line of history together, so test stands right below its fix":
    # Case found on #980: merge of branch built at same time.
    #   Merge put its commit, by date, between test and its fix.
    #   Ladder of `commits.nim` refused fix.
    let root = repoTemp()
    defer: removeDir(root)
    proc commitAt(subject, path, date: string) =
      ## Commit one file at committer date, which `git log` orders by unless told otherwise.
      root.writeInto(DIRECTORY_ALPHA & "/" & path, subject & "\n")
      discard root.git("add -A")
      putEnv("GIT_COMMITTER_DATE", date)
      defer: delEnv("GIT_COMMITTER_DATE")
      discard root.git("commit -q -m '" & subject & "'")
    discard root.git("checkout -q -b left")
    commitAt("test(alpha): hold x", "a.nim", "2026-01-01T00:00:01Z")
    discard root.git("checkout -q main")
    discard root.git("checkout -q -b right")
    commitAt("docs(alpha): note y", "b.md", "2026-01-01T00:00:02Z")
    discard root.git("checkout -q left")
    commitAt("fix(alpha): correct x", "a.nim", "2026-01-01T00:00:03Z")
    discard root.git("merge -q --no-edit right")
    for found in [subjects(root, "main"), commitsBranch(root, "main").mapIt(it.subject)]:
      check found.len == 3
      check found.find("test(alpha): hold x") == found.find("fix(alpha): correct x") + 1


  test "newest commit outside window, empty when none is that old":
    let root = repoTemp()
    defer: removeDir(root)
    let head = root.git("rev-parse HEAD").strip
    check root.revBefore(0) == head  # every commit lies before now
    check root.revBefore(3650) == ""  # nothing ten years old, so window holds whole history


  test "a warning git writes is never read as a field":
    # Two merge bases make git warn on `diff base...HEAD`.
    #   Warning ends in newline rather than in NUL, so stream carrying both glues it to first path.
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto(DIRECTORY_ALPHA & "/README.md", "# a\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(alpha): add readme'")
    discard root.git("checkout -q -b left")
    root.writeInto(DIRECTORY_ALPHA & "/left.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(alpha): add left'")
    let left = root.git("rev-parse HEAD").strip
    discard root.git("checkout -q main")
    discard root.git("checkout -q -b right")
    root.writeInto(DIRECTORY_ALPHA & "/right.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(alpha): add right'")
    let right = root.git("rev-parse HEAD").strip
    discard root.git("checkout -q left")
    discard root.git("merge -q --no-edit " & right)
    discard root.git("checkout -q right")
    discard root.git("merge -q --no-edit " & left)
    discard root.git("checkout -q left")
    root.writeInto(DIRECTORY_ALPHA & "/scoped.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(alpha): add scoped'")
    for path in pathsChanged(root, "right"):
      check not path.contains("warning")  # warning reaches no field
      check path.startsWith(DIRECTORY_ALPHA)  # every field is still path, and path alone
    check DIRECTORY_ALPHA & "/scoped.nim" in pathsChanged(root, "right")


  test "exact rename alone is move, and what base gained is read apart":
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto("a.nim", "discard 1\n")
    root.writeInto("b.nim", "discard 2\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(x): add a and b'")
    discard root.git("checkout -q -b work")
    discard root.git("mv a.nim c.nim")
    discard root.git("mv b.nim d.nim")
    root.writeInto("d.nim", "discard 2\ndiscard 3\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'refactor(x): move a, move and edit b'")
    discard root.git("checkout -q main")
    root.writeInto("NEW.md", "# New\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(x): add new'")
    discard root.git("checkout -q work")
    check pathsMoved(root, "main") == @["a.nim", "c.nim"]  # edited rename absent
    check pathsGained(root, "main") == @["NEW.md"]  # base's own commit, never branch's
    let changed = pathsChanged(root, "main")
    check changed == @["a.nim", "b.nim", "c.nim", "d.nim"]  # both sides of every rename
    check "NEW.md" notin changed  # base's gain is no change of branch


  test "lines each hunk of diff adds are read by path after change":
    # Body line opening `++` is content, never header of file.
    let diff = [
      "diff --git a.md a.md", "index 1111111..2222222 100644", "--- a.md", "+++ a.md",
      "@@ -3,0 +4,2 @@ heading", "+one", "+++ two", "@@ -9 +11 @@", "-old", "+new",
      "diff --git gone.md gone.md", "deleted file mode 100644", "--- gone.md", "+++ /dev/null",
      "@@ -1 +0,0 @@", "-gone",
    ].join("\n")
    let lines = diff.linesHunks
    check lines.len == 1  # deleted file adds none
    check lines["a.md"] == [4, 5, 11].toHashSet


  test "branch owns each line it changed, widened to opening of its prose block":
    let root = repoTemp()
    defer: removeDir(root)
    let readme = DIRECTORY_ALPHA & "/README.md"
    root.writeInto(readme, "# Alpha\n\nFirst line\nsecond line.\n\n- item\n")
    root.writeInto("a.nim", "discard 1\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(alpha): add readme'")
    discard root.git("checkout -q -b curator/rules")
    discard root.git("mv a.nim b.nim")  # exact rename changes no line
    root.writeInto(readme, "# Alpha\n\nFirst line\nsecond line, longer.\n\n- item\n")  # unstaged
    let owned = linesOwned(root, root.readTree, "main")
    check owned.len == 1
    check owned[readme] == [3, 4].toHashSet  # paragraph opens on 3


  test "deletion owns lines beside it, and path holding space keeps its name":
    # Case as found: blank line deleted between two paragraphs joins them into one block.
    #   Its finding names line that block opens on.
    let diff = ["diff --git a b.md a b.md", "--- a b.md\t", "+++ a b.md\t", "@@ -5 +4,0 @@", "-"]
    check diff.join("\n").linesHunks.getOrDefault("a b.md") == [4, 5].toHashSet
    let root = repoTemp()
    defer: removeDir(root)
    let readme = DIRECTORY_ALPHA & "/README.md"
    root.writeInto(readme, "# Alpha\n\nOne.\nTwo.\n\nThree.\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(alpha): add readme'")
    discard root.git("checkout -q -b curator/rules")
    root.writeInto(readme, "# Alpha\n\nOne.\nTwo.\nThree.\n")  # blank line deleted
    check 3 in linesOwned(root, root.readTree, "main").getOrDefault(readme)  # joined block


  test "git failure raises with output":
    expect IOError: discard fieldsGit("/nonexistent_delegations", ["status"])  # non-zero exit
    let root = repoTemp()
    defer: removeDir(root)
    try:
      discard fieldsGit(root, ["cat-file", "-p", "0123456789abcdef0123456789abcdef01234567"])
      check false  # unreachable: missing object exits non-zero
    except IOError as failure:
      check failure.msg.contains("Not a valid object name")  # git's own reason, from stderr


  test "directory of other repository holds no checkout of root (#380)":
    # Case as found: commit in scratch repository was held to branch of root.
    #   It was refused while root sat on detached head.
    let
      root = repoTemp()
      other = repoTemp()
      plain = createTempDir("delegations_", "_plain")
      tree = root & "_worktree"
    defer: removeDir(root)
    defer: removeDir(other)
    defer: removeDir(plain)
    defer: removeDir(tree)
    root.writeInto("sub/x.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(curator): add x'")
    discard root.git("worktree add -q -b work " & tree.quoteShell)
    discard root.git("checkout -q --detach")
    check checkoutAt(root, other).isNone  # other repository keeps its own branch
    check checkoutAt(root, other / "unwritten" / "deeper").isNone  # read from nearest that exists
    # Domain: each checkout of this repository reads its own top, and no repository reads root.
    check checkoutAt(root, root) == some(root)
    check checkoutAt(root, root / "sub") == some(root)  # subdirectory reads top
    check checkoutAt(root, root / "sub" / "unwritten") == some(root)
    check checkoutAt(root, tree / "sub") == some(tree)  # worktree holds its own branch
    check checkoutAt(root, plain) == some(root)  # git fails, so root's rule still holds


  test "root reached through link reads by its real path where git fails too (#883)":
    # Case as found on #883: folder in no repository read as root spelt through link.
    #   Yet git names each other top by real path, and `pathReal` reads file by real path.
    let
      root = repoTemp()
      links = createTempDir("delegations_", "_links")
      plain = createTempDir("delegations_", "_plain")
    defer: removeDir(root)
    defer: removeDir(links)
    defer: removeDir(plain)
    createSymlink(root, links / "root")
    check checkoutAt(links / "root", plain) == some(root)  # git fails, so fallback reads root
    # Domain: git names real top through same link, and root spelt real reads as it is.
    check checkoutAt(links / "root", links / "root") == some(root)
    check checkoutAt(root, plain) == some(root)


  test "each subcommand points git at hooks of checkout, quietly, and fails on nothing (#891)":
    # Case: only start hook of Claude Code set `core.hooksPath`.
    #   So other harness committed and pushed past git hooks, and runner alone held them.
    #   Domain:
    #     Path unset, other path, and same path.
    #     Lock that run at once holds.
    #     Directory in no repository, and git missing from `PATH`.
    #     Worktree.
    let
      root = repoTemp()
      plain = createTempDir("delegations_", "_plain")
      tree = root & "_worktree"
      config = root / ".git" / "config"
      (streams, path_streams) = createTempFile("delegations_", "_streams")
    defer: removeDir(root)
    defer: removeDir(plain)
    defer: removeDir(tree)
    defer: removeFile(path_streams)
    proc named(): string =
      ## Read hooks path git names in root; empty where unset.
      execCmdEx("git -C " & root.quoteShell & " config --get core.hooksPath").output.strip

    root.setPathHooks
    check named() == DIRECTORY_HOOKS  # unset, so written
    let written = getFileInfo(config).id.file
    root.setPathHooks
    check getFileInfo(config).id.file == written  # same path, so read alone and never written
    discard root.git("config core.hooksPath hooks_of_harness")
    root.setPathHooks
    check named() == DIRECTORY_HOOKS  # other path, so written over

    # Lock of run at once fails write, and subcommand goes on.
    #   So do git outside any repository, and git missing from `PATH`.
    #     `startProcess` reports missing git as `OSError`, never `IOError`.
    #   Descriptors 1 and 2 go to file around those calls, since child process inherits them.
    #     So line either one takes is read back.
    #     CI reads output of `list-projects`, and hook answers on stdout.
    discard root.git("config core.hooksPath hooks_of_harness")
    writeFile(config & ".lock", "")
    let
      (copy_output, copy_error) = (dup(STDOUT_FILENO), dup(STDERR_FILENO))
      path_saved = getEnv("PATH")
    var is_raised = false
    flushFile(stdout)
    flushFile(stderr)
    discard dup2(streams.getFileHandle, STDOUT_FILENO)
    discard dup2(streams.getFileHandle, STDERR_FILENO)
    try:
      root.setPathHooks
      plain.setPathHooks
      putEnv("PATH", "")
      root.setPathHooks
    except CatchableError: is_raised = true
    finally:
      putEnv("PATH", path_saved)
      flushFile(stdout)
      flushFile(stderr)
      discard dup2(copy_output, STDOUT_FILENO)
      discard dup2(copy_error, STDERR_FILENO)
      discard close(copy_output)
      discard close(copy_error)
      streams.close
    check not is_raised  # git missing from `PATH` fails no subcommand either
    check readFile(path_streams).len == 0  # neither descriptor took line
    check named() == "hooks_of_harness"
    removeFile(config & ".lock")
    check not dirExists(plain / ".git")

    # Real git runs hook that path names from top of each worktree, so one write serves each.
    root.setPathHooks
    root.writeInto(DIRECTORY_HOOKS & "/commit-msg", "#!/bin/sh\ntouch ran\n")
    inclFilePermissions(root / DIRECTORY_HOOKS / "commit-msg", {fpUserExec})
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): add hook'")
    check fileExists(root / "ran")
    discard root.git("worktree add -q -b work " & tree.quoteShell)
    discard tree.git("commit -q --allow-empty -m 'chore(curator): run hook'")
    check fileExists(tree / "ran")


  test "lock that moved with its project and follows its name is move":
    # Case held: `pathsMoved` read exact renames alone.
    #   So lock whose one line follows moved nimble file read as edit, and `check-scope` refused it
    #       (#631).
    #   Domain: that lock, and lock moved with second edit, which stays edit.
    let
      root = repoTemp()
      gamma = CONTRIBUTOR & "/ronri/gamma"
      nimble_gamma = TEXT_NIMBLE & "\nrequires \"jsony\"\nbin = @[\"gamma\"]\n"
    defer: removeDir(root)
    root.writeInto(
      DIRECTORY_ALPHA & "/atlas.lock", lockWith(TEXT_NIMBLE).replace("teacher", "alpha")
    )
    root.writeInto(gamma & "/atlas.lock", lockWith(nimble_gamma).replace("teacher", "gamma"))
    discard root.git("add -A")
    discard root.git("commit -q -m 'build(alpha): pin'")
    discard root.git("checkout -q -b curator/move")
    discard root.git("mv " & DIRECTORY_ALPHA & " " & CONTRIBUTOR & "/ronri/beta")
    discard root.git("mv " & gamma & " " & CONTRIBUTOR & "/ronri/delta")
    let
      beta = CONTRIBUTOR & "/ronri/beta/atlas.lock"
      delta = CONTRIBUTOR & "/ronri/delta/atlas.lock"
    root.writeInto(beta, readFile(root / beta).replace("alpha.nimble", "beta.nimble"))
    root.writeInto(
      delta,
      readFile(root / delta).replace("gamma.nimble", "delta.nimble").replace("jsony", "yaml"),
    )
    discard root.git("add -A")
    discard root.git("commit -q -m 'chore(curator): move alpha and gamma'")
    check pathsMoved(root, "main") == @[DIRECTORY_ALPHA & "/atlas.lock", beta]  # delta edited


  test "fetch of main passes where other run moves its ref meanwhile, and names lock that stays":
    # Case found on 2026-12-22 (#1549): two runs of `koch check` met on ref worktrees share.
    #   Program serving upstream moves that ref once, after it served, as other run does.
    #   Domain: ref moved once, refusal in words of git 2.51 to 2.53, lock that stays, and upstream
    #       that fails with words of its own.
    let
      origin = repoTemp()
      root = createTempDir("delegations_", "_clone")
      folder = root / ".git"
      serve = folder / "serve"
    defer:
      removeDir(origin)
      removeDir(root)
    discard origin.git("checkout -q -b aside")
    discard origin.git("commit -q --allow-empty -m 'docs(curator): stand aside'")
    discard origin.git("checkout -q main")
    discard root.git("clone -q " & origin.quoteShell & " .")
    discard origin.git("commit -q --allow-empty -m 'docs(curator): move main'")
    let (aside, moved) = (origin.git("rev-parse aside").strip, origin.git("rev-parse main").strip)

    template fetches(script: string): int =
      ## Count tries of one fetch of `main`, where upstream is served by script.
      writeFile(serve, "cd " & folder.quoteShell & "\necho >> tries\n" & script)
      removeFile(folder / "tries")
      try: root.fetchMain
      except IOError as e: failure = e.msg
      readFile(folder / "tries").countLines - 1

    var failure = ""
    discard root.git("config remote.origin.uploadpack " & ("sh " & serve.quoteShell).quoteShell)

    # Move ref once, so second try passes, and takes `main` alone.
    discard origin.git("branch later")
    check fetches("git-upload-pack \"$@\"\n[ $(wc -l < tries) = 1 ] || exit 0\n" &
      "git --git-dir=. update-ref refs/remotes/origin/main " & aside & "\n") == 2
    check failure == ""
    check root.git("rev-parse origin/main").strip == moved
    check root.git("branch -r --list origin/later").strip.len == 0

    # Print refusal once as git 2.51 to 2.53 words it, since git that runs here words it otherwise.
    check fetches("[ $(wc -l < tries) = 1 ] || exec git-upload-pack \"$@\"\n" &
      "echo 'error: fetching ref refs/remotes/origin/main failed: incorrect old value provided' " &
      ">&2\nexit 1\n") == 2
    check failure == ""

    # Leave lock in place, so each try fails, and last one names it.
    discard origin.git("commit -q --allow-empty -m 'docs(curator): move main again'")
    writeFile(folder / "refs" / "remotes" / "origin" / "main.lock", "")
    check fetches("git-upload-pack \"$@\"\n") == 3
    check "main.lock" in failure

    # Fail with other words that name ref, so first try is last.
    check fetches("echo 'error: upstream lost its ref' >&2\nexit 1\n") == 1
    check "upstream lost its ref" in failure
