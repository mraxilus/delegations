## Replicate nimble requirement reading of `dependencies.nim` header and CONTRIBUTOR.md.

{.experimental: "strictFuncs".}

import std/[json, options, os, sequtils, strutils, tables, tempfiles, unittest]
import ../../src/[dependencies, findings, projects]
import ./fixtures


const  #  Quote lock and commits of #947.
  LOCK = "curator/assayer/atlas.lock"  ## Lock of #947, which names knoller.
  COMMIT_LACKED = "0123456789abcdef0123456789abcdef01234567"
    ## Commit lock of #947 named, which clone of knoller lacked.
  COMMIT_FOUND = "c5670c44cd00b01f709da5bb05530b8042828c7c"
    ## Commit checkout of #947 stayed at, which `atlas changed` found.


func textLock(items: openArray[tuple[name, commit, address: string]]): string =
  ## Render lock naming checkouts under `$deps`, each at commit, as Atlas writes its items.
  var node = newJObject()
  for (name, commit, address) in items:
    node[name] = %*{"dir": "$deps/" & name, "url": address, "commit": commit}
  pretty(%*{"items": node}) & "\n"


func textLock(name, commit: string): string = textLock([(name, commit, "")])
  ## Render lock naming one checkout at commit, with no address.



suite "Dependencies":
  test "requirements skip nim and read every literal on requires lines":
    check requirements(TEXT_NIMBLE).len == 0  # nim only
    check requirements("requires \"Nim >= 2.0\"\n").len == 0  # case-insensitive
    check requirements("requires \"malebolgia\", \"sunny >= 1\"\n") ==
      @["malebolgia", "sunny >= 1"]  # several literals
    check requirements("version = \"1\"\nrequires \"a\"  # note\n") == @["a"]  # comment after
    check requirements("when defined(windows):\n  requires \"winim\"\n") == @["winim"]  # cost


  test "lock names its checkouts, each at its commit, deps placeholder resolved":
    check TEXT_LOCK.checkoutsLock == @[Checkout(
      name: "replications.example.invalid",
      directory: "deps/replications.example.invalid",
      commit: "0123456789abcdef",
    )]  # one item
    check checkoutsLock("{}").len == 0  # no items table
    check checkoutsLock("{\"items\": {}}").len == 0  # empty items
    check TEXT_LOCK.checkoutsLock("dependencies").mapIt(it.directory) ==
      @["dependencies/replications.example.invalid"]
    check checkoutsLock("{\"items\": {\"a\": {\"dir\": \"$deps/a\"}}}").mapIt(it.commit) ==
      @[""]  # item naming no commit reads empty, so each commit found differs
    check directoryDeps("{\"deps\": \"dependencies\"}") == "dependencies"  # V.9 name
    check directoryDeps("{\"deps\": \"\"}") == "deps"  # empty name takes default
    check directoryDeps("{}") == "deps"  # no key takes default


  test "checkout absent after restore is finding, and only finding of its item":
    # `atlas changed` exits 0 while warning `repo missing!`, so restore fetching nothing
    #   reports success. Measured on Atlas 0.9.0, 2026-09-06, and on 0.14.7, 2026-11-16.
    #   Absent checkout reads no commit, so its item gives no second finding.
    let root = createTempDir("delegations_", "_lock")
    defer: removeDir(root)
    root.writeInto("curator/teacher/atlas.lock", TEXT_LOCK)
    check checkCheckouts(root, "curator/teacher").mapIt(it.brief) ==
      @["checkout absent after restore; got `deps/replications.example.invalid`"]  # absent, once
    check checkCheckouts(root, "curator/teacher").anyIt(it.rule == "koch.missing-checkout")
    let checkout = root / "curator/teacher/deps/replications.example.invalid"
    createDir(checkout.parentDir)
    moveDir(repoTemp(), checkout)
    root.writeInto(
      "curator/teacher/atlas.lock",
      textLock("replications.example.invalid", checkout.git("rev-parse HEAD").strip),
    )
    check checkCheckouts(root, "curator/teacher").len == 0  # present, at commit of lock


  test "checkout at other commit than lock holds is finding, naming lock, item and both commits":
    # Case as found (#947): lock of assayer named commit that clone of knoller lacked.
    #   So `rep` left checkout at its own commit.
    #   So `atlas changed` exited 0 while it warned that commit differs (Atlas 0.14.7, 2026-11-16).
    #   `koch fetch-deps curator/assayer` gave no finding.
    #   Domain: checkout at other commit, at commit of lock, and at none git reads.
    let knoller = Checkout(
      name: "knoller", directory: "dependencies/knoller", commit: COMMIT_LACKED
    )
    check checkCommitCheckout(LOCK, knoller, some(COMMIT_FOUND)).mapIt(
      (it.path, it.line, it.brief)
    ) == @[(
      LOCK,
      0,
      "checkout of `knoller` stands at other commit than lock holds after restore; got `" &
        COMMIT_FOUND & "`; expect `" & COMMIT_LACKED & "`",
    )]  # case as found, both commits named
    check checkCommitCheckout(LOCK, knoller, some(COMMIT_LACKED)).len == 0  # at commit of lock
    check checkCommitCheckout(LOCK, knoller, none(string)).mapIt(it.brief) ==
      @["checkout holds no commit git reads after restore; got `dependencies/knoller`"]
    check checkCommitCheckout(LOCK, knoller, none(string)).anyIt(it.rule == "koch.checkout-commit")


  test "restore reads commit of each checkout through git, never of repository holding it":
    # Same case where mechanism runs:
    #   Checkout at other commit.
    #   Plain directory under repository whose commit lock names.
    #     It would read commit of repository holding it, which for knoller is package's own.
    #   Repository of no commit.
    let root = repoTemp()  # Project stands in repository, as each project here does.
    defer: removeDir(root)
    let checkout = root / "curator/teacher/deps/knoller"
    createDir(checkout.parentDir)
    moveDir(repoTemp(), checkout)
    let
      commit_checkout = checkout.git("rev-parse HEAD").strip
      commit_root = root.git("rev-parse HEAD").strip
    root.writeInto("curator/teacher/atlas.lock", textLock("knoller", COMMIT_LACKED))
    check checkCheckouts(root, "curator/teacher").mapIt(it.brief) == @[
      "checkout of `knoller` stands at other commit than lock holds after restore; got `" &
        commit_checkout & "`; expect `" & COMMIT_LACKED & "`; help: run `git status` in `" &
        checkout & "`, as local edit stops checkout",
    ]  # other commit, read through git
    removeDir(checkout / ".git")
    root.writeInto("curator/teacher/atlas.lock", textLock("knoller", commit_root))
    let unread = @["checkout holds no commit git reads after restore; got `deps/knoller`"]
    check checkCheckouts(root, "curator/teacher").mapIt(it.brief) == unread  # plain directory
    discard checkout.git("init -q -b main")
    check checkCheckouts(root, "curator/teacher").mapIt(it.brief) == unread  # no commit yet


  test "restore moves each clone made before commit of lock to that commit, through Atlas":
    # Case as found (#1797): pin of sibling moved past clone, and Atlas fetched nothing.
    #   `rep` ended with "unable to convert to full clone", and suites built older code.
    #   Domain: two clones, second with `.git` as file, and `origin` of each naming no repository.
    #     So commit comes from address of lock alone.
    let root = createTempDir("delegations_", "_pin")
    defer: removeDir(root)
    let
      source = repoTemp()  # Repository that address of lock names.
      checkouts = ["knoller", "tallier"].mapIt(root / "curator/teacher/deps" / it)
    defer: removeDir(source)
    createDir(checkouts[0].parentDir)
    for i, checkout in checkouts:
      let separate = if i == 0: "" else: "--separate-git-dir " & quoteShell(root / "apart") & " "
      discard root.git("clone -q " & separate & source.quoteShell & " " & checkout.quoteShell)
      discard checkout.git("remote set-url origin file:///nowhere")
    discard source.git("commit -q --allow-empty -m 'chore(curator): move on'")
    let
      commit = source.git("rev-parse HEAD").strip
      address = "file://" & source & "?subdir=curator"
    root.writeInto(
      "curator/teacher/atlas.lock",
      textLock([("knoller", commit, address), ("tallier", commit, address)]),
    )
    root.writeInto("curator/teacher/teacher.nimble", TEXT_NIMBLE)
    let target = Target(directory: "curator/teacher", bin: getCurrentCompilerExe().parentDir)
    check restoreAll(root, [target]).mapIt(it.brief) == newSeq[string]()
    for checkout in checkouts:
      check checkout.git("rev-parse HEAD").strip == commit


  test "finding on clone restore left behind names its cause, never one that did not happen":
    # Domain: commit no repository holds, local edit that stops checkout, and commit not whole.
    let root = createTempDir("delegations_", "_cause")
    defer: removeDir(root)
    let
      source = repoTemp()
      checkout = root / "curator/teacher/deps/knoller"
      target = Target(directory: "curator/teacher", bin: getCurrentCompilerExe().parentDir)
    defer: removeDir(source)
    proc helped(commit: string): seq[string] =
      ## Restore from lock naming commit, and read help of each finding.
      root.writeInto(
        "curator/teacher/atlas.lock", textLock([("knoller", commit, "file://" & source)])
      )
      restoreAll(root, [target]).mapIt(it.help)

    createDir(checkout.parentDir)
    root.writeInto("curator/teacher/teacher.nimble", TEXT_NIMBLE)
    source.writeInto("kept.txt", "one")
    discard source.git("add kept.txt")
    discard source.git("commit -q -m 'chore(curator): add'")
    discard root.git("clone -q " & source.quoteShell & " " & checkout.quoteShell)
    source.writeInto("kept.txt", "two")
    discard source.git("commit -q -a -m 'chore(curator): move on'")
    let
      commit = source.git("rev-parse HEAD").strip
      lacked = helped(COMMIT_LACKED)
    check lacked.len == 1
    check lacked[0].startsWith("fetch of that commit failed, as git said `")
    check COMMIT_LACKED in lacked[0] and '\n' notin lacked[0]  # words of git, on one line
    checkout.writeInto("kept.txt", "edited by hand")
    check helped(commit) ==
      @["run `git status` in `" & checkout & "`, as local edit stops checkout"]
    check helped(commit[0..<9]) == @["pin again, since lock must hold whole commit"]


  test "fetch brings commit of lock alone into clone that lacks it, and moves no name there":
    # Domain of commit: lacked, held, held by no repository, not whole, and option of git.
    #   Domain of rest: address that is option of git, clone git cannot read, lock that is no JSON.
    let root = repoTemp()  # Project stands in repository, as each project here does.
    defer: removeDir(root)
    let
      source = repoTemp()
      checkout = root / "curator/teacher/deps/knoller"
      address = "file://" & source
      marker = root / "ran"
      option = "--upload-pack=touch " & marker & " #"
    defer: removeDir(source)
    proc fetched(commit: string, address = address): string =
      ## Fetch commit lock would name from address, and read what git said where it failed.
      root.writeInto("curator/teacher/atlas.lock", textLock([("knoller", commit, address)]))
      fetchCommits(root, "curator/teacher").getOrDefault("knoller")

    createDir(checkout.parentDir)
    discard root.git("clone -q " & source.quoteShell & " " & checkout.quoteShell)
    discard source.git("commit -q --allow-empty -m 'chore(curator): move on'")
    discard source.git("tag moved")  # tag git would follow
    let
      commit = source.git("rev-parse HEAD").strip
      names = checkout.git("for-each-ref") & checkout.git("rev-parse HEAD")
    check fetched(commit[0..<9]) == ""  # not whole, so no fetch
    check fetched("--upload-pack=x".alignLeft(40, 'x')) == ""  # 40 characters and no commit
    check fetched(commit, option).len > 0  # address stays address
    check not fileExists(marker)  # and runs nothing
    check checkout.git("cat-file --batch-all-objects --batch-check").count("commit") == 1
    check fetched(commit) == ""  # lacked, so fetched
    check checkout.git("cat-file -t " & commit).strip == "commit"
    check checkout.git("for-each-ref") & checkout.git("rev-parse HEAD") == names  # no name moved
    check checkout.git("rev-parse --is-shallow-repository").strip == "false"  # history whole
    check fetched(commit, "file:///nowhere") == ""  # held, so no address is read
    check COMMIT_LACKED in fetched(COMMIT_LACKED)  # no repository holds it
    root.writeInto("curator/teacher/atlas.lock", "not json at all")
    check fetchCommits(root, "curator/teacher").len == 0  # unreadable lock
    # Clone whose `.git` git cannot read never sends fetch to repository that holds project.
    removeDir(checkout / ".git")
    createDir(checkout / ".git")
    check fetched(root.git("rev-parse HEAD").strip, "file://" & root).len > 0


  test "unreadable lock is finding, never crash":
    let root = createTempDir("delegations_", "_lock")
    defer: removeDir(root)
    root.writeInto("curator/teacher/atlas.lock", "not json at all")
    check checkCheckouts(root, "curator/teacher").len == 1


  test "checkouts `atlas changed` finds apart from lock are finding at lock, naming its exit":
    check differing("curator/teacher", 1).mapIt((it.path, it.rule, it.brief)) == @[(
      "curator/teacher/atlas.lock",
      "koch.dependency-restore",
      "checkouts differ from lock; got exit `1`",
    )]


  test "node restore without npm on `PATH` is finding at manifest, never skip":
    let path = getEnv("PATH")
    putEnv("PATH", "")
    defer: putEnv("PATH", path)
    let found = restoreNode(getTempDir(), Target(directory: "curator/teacher"))
    check found.mapIt((it.rule, it.brief)) == @[(
      "koch.node-restore",
      "type check needs npm on `PATH`; help: install node, or drop this " &
        "project's manifest",
    )]


  test "projects without lock file need no atlas":
    let root = createTempDir("delegations_", "_deps")
    defer: removeDir(root)
    root.writeInto("curator/teacher/teacher.nimble", TEXT_NIMBLE)
    # Empty `bin` names PATH; project without lock runs no atlas either way.
    check restoreAll(root, [Target(directory: "curator/teacher")]).len == 0


  test "lock stores copy of nimble, read back whole":
    check nimbleLock(lockWith(TEXT_NIMBLE)) == some(TEXT_NIMBLE)  # round trip
    check nimbleLock(TEXT_LOCK).isNone  # lock storing no copy names none


  test "stored nimble differing from committed one is finding, naming line about to be lost":
    # `atlas rep` writes lock's copy back over nimble file.
    #   So pin edited without regenerating lock is reverted silently.
    #   Failure then surfaces as later finding on file contributor never touched.
    let
      stale = TEXT_NIMBLE.replace("nim == " & PIN, "nim >= " & PIN)
      found = checkNimbleLock("p/p.nimble", "p/atlas.lock", lockWith(stale), TEXT_NIMBLE)
    check found.len == 1
    check found[0].path == "p/p.nimble"  # file about to be overwritten, never lock
    check found[0].line == 6  # `requires` line of fixture
    check found[0].brief.endsWith(
      "got `requires \"nim == " & PIN & "\"`; help: regenerate lock, or make its stored copy match",
    )
    check found.anyIt(it.rule == "koch.lock-nimble")


  test "stored nimble matching committed one is clean, and absent copy compares nothing":
    let (path_nimble, path_lock) = ("p/p.nimble", "p/atlas.lock")
    check checkNimbleLock(path_nimble, path_lock, lockWith(TEXT_NIMBLE), TEXT_NIMBLE).len == 0
    check checkNimbleLock(path_nimble, path_lock, TEXT_LOCK, TEXT_NIMBLE).len == 0  # cost
    # Drift beyond pin is caught too, since lock stores whole file.
    let extra = TEXT_NIMBLE & "requires \"malebolgia\"\n"
    check checkNimbleLock(path_nimble, path_lock, lockWith(TEXT_NIMBLE), extra).len == 1


  test "unreadable lock is finding in static pass, not only at restore":
    let found = checkNimbleLock("p/p.nimble", "p/atlas.lock", "not json at all", TEXT_NIMBLE)
    check found.len == 1
    check found[0].path == "p/atlas.lock"  # fault is lock's, so finding points there
    check found[0].rule == "koch.unreadable-lock"


  test "lock names its nimble copy after nimble file of its project":
    # Case held: move of `rga_visualiser` to `pga_visualiser` left lock naming
    #     `rga_visualiser.nimble`.
    #   So `atlas rep` wrote stray copy beside `pga_visualiser.nimble` (#631).
    #   Domain: name that matches, name of other file, lock storing no name, and lock that will not
    #       parse.
    #     `checkNimbleLock` reports that last lock once already.
    let lock = lockWith(TEXT_NIMBLE)  # Names `teacher.nimble`.
    check checkNameNimble("teacher/teacher.nimble", "teacher/atlas.lock", lock).len == 0  # matches
    let found = checkNameNimble("p/p.nimble", "p/atlas.lock", lock)
    check found.mapIt((it.path, it.line, it.brief)) == @[(
      "p/atlas.lock",
      4,
      "lock names nimble copy after nimble file of project, or `atlas rep` writes second " &
        "one beside it; got `teacher.nimble`; expect `p.nimble`; help: regenerate lock",
    )]  # copy of other name, at its line
    check found[0].rule == "koch.lock-name"
    check checkNameNimble("p/p.nimble", "p/atlas.lock", TEXT_LOCK).len == 0  # no copy, no name
    check checkNameNimble("p/p.nimble", "p/atlas.lock", "not json at all").len == 0  # once


  test "commit that nimble file requires and no item of lock holds is finding":
    # Case found (#1549): nimble file named `3d9696e`, and lock held `7ef9f4d`.
    #   Domain: whole commit, short one, upper case, other one, tags, branch, range, lock with no
    #       item, and lock that will not parse.
    #   Lock holds second item, and nimble file names wrong commit after right one and before it.
    let lock = pretty(%*{"items": {
      "alpha": {"dir": "$deps/alpha", "commit": COMMIT},
      "knoller": {"dir": "$deps/knoller", "commit": COMMIT_FOUND},
    }})
    func required(versions: varargs[string]): string =
      TEXT_NIMBLE & versions.mapIt("requires \"knoller" & it & "\"\n").join
    template found(versions: varargs[string]): seq[(int, string)] =
      ## Read line and rule of each finding, where nimble file requires each version.
      checkCommitsLock("p/p.nimble", lock, required(versions)).mapIt((it.line, it.rule))
    let first = TEXT_NIMBLE.countLines  # Line of first requirement added.
    for held in [COMMIT_FOUND, COMMIT_FOUND[0..4], COMMIT_FOUND.toUpperAscii]:
      check found("#" & held).len == 0
    for other in [COMMIT_LACKED, COMMIT_LACKED[0..4], COMMIT_FOUND[1..8]]:  # Last is inside commit.
      check found("#" & other) == @[(first, "koch.lock-commit")]
      check found("#" & COMMIT_FOUND, "#" & other, "#" & COMMIT, "#" & other).mapIt(it[0]) ==
        @[first + 1, first + 3]
    for version in ["#v1.10.0-rc1", "#release-2", "#dead", " >= 1.0", ""]:  # None is commit.
      check found(version).len == 0
    let named = checkCommitsLock("p/p.nimble", lock, required("#" & COMMIT_LACKED))
    check named[0].path == "p/p.nimble"
    check "got `knoller#" & COMMIT_LACKED & "`" in named[0].brief
    check checkCommitsLock("p/p.nimble", "{}", required("#" & COMMIT_FOUND)).len == 1  # No item.
    check checkCommitsLock("p/p.nimble", "not json at all", required("#" & COMMIT_FOUND)).len == 0
