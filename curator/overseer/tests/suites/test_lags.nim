## Replicate notice of `lags.nim`, as D2 of #927 rules it.
##   Notice holds each commit of lock naming folder of this repository, against base.

{.experimental: "strictFuncs".}

import std/[options, os, sequtils, strutils, unittest]
import ../../src/[lags, layout]
import ./fixtures


const  #  Name locks, and commits that they name.
  LOCK = "curator/assayer/atlas.lock"  ## Locate lock that names knoller, as assayer holds it.
  LOCK_TAGGER = "contributor/bangu/lojban_tagger/atlas.lock"
    ## Locate lock that names lojban_parser.
  COMMIT_KNOLLER = "11403468a97c0d3ae922182d894606e2688504e9"
    ## Name commit that lock of fixture holds for knoller, i.e. merge of #899.
  COMMIT_OTHER = "29c11c7264289cc4c423f0e0662effbc5fdc6f61"  ## Name commit of package of no folder.
  COMMIT_LACKED = "0123456789abcdef0123456789abcdef01234567"  ## Name commit no repository holds.
  PARSER = "contributor/bangu/lojban_parser"  ## Name folder lojban_tagger locks.


func textLock(items: openArray[(string, string, string)]): string =
  ## Render lock holding items, each as name, address and commit, as Atlas writes them.
  var parts: seq[string]
  for (name, url, commit) in items:
    parts.add "    \"" & name & "\": {\n      \"dir\": \"$deps/" & name & "\",\n" &
      "      \"url\": \"" & url & "\",\n      \"commit\": \"" & commit & "\",\n" &
      "      \"version\": \"\"\n    }"
  "{\n  \"items\": {\n" & parts.join(",\n") & "\n  }\n}\n"



suite "Items":
  test "item names folder of this repository where its address, query cut, is this one":
    # Case: assayer locks knoller, and lojban_tagger locks lojban_parser.
    #   Each locks through name override with `?subdir=`, which Atlas writes percent-encoded
    #       (`atlas.config`).
    #   Domain:
    #     Address of this repository with folder, and without folder.
    #     Address of other repository with folder.
    #     Package of no folder, and lock that will not parse.
    let lock = textLock([
      ("knoller", ADDRESS_REPOSITORY & "?subdir=curator%2Fknoller", COMMIT_KNOLLER),
      ("nim-stew", "https://github.com/status-im/nim-stew", COMMIT_OTHER),
      ("whole", ADDRESS_REPOSITORY, COMMIT_KNOLLER),
      ("other", "https://github.com/o/r?subdir=curator%2Fknoller", COMMIT_KNOLLER),
      ("plain", ADDRESS_REPOSITORY & ".git/?subdir=" & PARSER, COMMIT_KNOLLER),
    ])
    check itemsRepository(LOCK, lock) == @[
      Locked(lock: LOCK, name: "knoller", folder: "curator/knoller", commit: COMMIT_KNOLLER),
      Locked(lock: LOCK, name: "plain", folder: PARSER, commit: COMMIT_KNOLLER),
    ]  # address without folder names no folder; other repository is no item of this one
    check itemsRepository(LOCK, "not json at all").len == 0  # `checkNimbleLock` reports it
    check itemsRepository(LOCK, "{}").len == 0  # lock of no items


  test "address of this repository whose query names no folder names no item":
    # Domain: query of other key alone, `subdir` empty, and `subdir` of separator alone.
    #   Each names whole repository, which Atlas reads as no one package.
    let lock = textLock([
      ("keyed", ADDRESS_REPOSITORY & "?ref=main", COMMIT_KNOLLER),
      ("empty", ADDRESS_REPOSITORY & "?subdir=", COMMIT_KNOLLER),
      ("root", ADDRESS_REPOSITORY & "?ref=main&subdir=%2F", COMMIT_KNOLLER),
    ])
    check itemsRepository(LOCK, lock).len == 0  # whole repository is no folder of it


  test "lock names package outside where one address is not this repository":
    # Case: tsicrepu locks ricysoho of this repository beside nim-stew, and rickuhi locks it alone.
    #   Domain: address of this one with folder and without, other one alone, no item, no JSON.
    let
      inside = ("knoller", ADDRESS_REPOSITORY & "?subdir=curator%2Fknoller", COMMIT_KNOLLER)
      whole = ("whole", ADDRESS_REPOSITORY & ".git", COMMIT_KNOLLER)
      outside = ("nim-stew", "https://github.com/status-im/nim-stew", COMMIT_OTHER)
    check textLock([inside, outside]).isNamingOutside and textLock([outside]).isNamingOutside
    check not textLock([inside, whole]).isNamingOutside
    for lock in ["{}", "[]", "{\"items\": 1}", "not json at all"]: check not lock.isNamingOutside



suite "Notice":
  test "notice names count, folder gone and commit git lacks, and nothing where folder holds still":
    let
      knoller =
        Locked(lock: LOCK, name: "knoller", folder: "curator/knoller", commit: COMMIT_KNOLLER)
      lags = [
        Lag(locked: knoller, count: some(5), is_held: true),
        Lag(locked: knoller, count: some(1), is_held: true),
        Lag(locked: knoller, count: some(0), is_held: true),
        Lag(locked: knoller, count: some(2), is_held: false, gone: some("72a00713c")),
        Lag(locked: knoller, count: none(int), is_held: false),
        Lag(locked: knoller, count: none(int), is_held: true),
      ]
      lines = noticesLag(lags, "origin/main")
    check lines.len == 6  # heading, then each item that lags; folder that holds still is silent
    check lines[0].startsWith("Commits of `atlas.lock` ") and "fail nothing" in lines[0]
    check "run `atlas update <name>` there before `atlas install`" in lines[0]  # step of #1797
    check lines[1 .. ^1] == @[
      "  " & LOCK & ": `knoller` at `11403468a` lags `origin/main` by 5 commits that change " &
        "`curator/knoller` outside its records.",
      "  " & LOCK & ": `knoller` at `11403468a` lags `origin/main` by 1 commit that changes " &
        "`curator/knoller` outside its records.",
      "  " & LOCK & ": `knoller` at `11403468a` names `curator/knoller`, which `origin/main` " &
        "no longer holds: it moved or went at `72a00713c`.",
      "  " & LOCK & ": `knoller` at `11403468a` names `curator/knoller`, which `origin/main` " &
        "no longer holds: it moved or went, at commit git cannot name.",
      "  " & LOCK & ": `knoller` at `11403468a` names commit git lacks, so its lag behind " &
        "`origin/main` is unread.",
    ]
    check noticesLag([lags[2]], "origin/main").len == 0  # nothing lags, so no heading either



suite "Lag":
  test "lag counts commits of base that changed folder since commit of lock (D2 of #927)":
    # Real git on throwaway repository.
    #   Domain: change to folder, change elsewhere, and folder moved by commit that git names.
    #     Domain also holds commit of lock that git lacks.
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto("curator/knoller/src/knoller.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(knoller): open'")
    let locked = root.git("rev-parse HEAD").strip
    root.writeInto(LOCK, textLock([
      ("knoller", ADDRESS_REPOSITORY & "?subdir=curator%2Fknoller", locked),
      ("lost", ADDRESS_REPOSITORY & "?subdir=curator%2Fknoller", COMMIT_LACKED),
    ]))
    discard root.git("add -A")
    discard root.git("commit -q -m 'build(assayer): lock knoller'")
    check readLags(root, "main").mapIt((it.locked.name, it.count, it.is_held)) ==
      @[("knoller", some(0), true), ("lost", none(int), true)]  # change outside folder counts none
    root.writeInto("curator/knoller/src/knoller.nim", "discard 1\n")
    discard root.git("commit -q -a -m 'fix(knoller): change'")
    root.writeInto("curator/knoller/src/knoller.nim", "discard 2\n")
    discard root.git("commit -q -a -m 'fix(knoller): change again'")
    check readLags(root, "main")[0].count == some(2)
    discard root.git("mv curator/knoller curator/kneader")
    discard root.git("commit -q -m 'refactor(curator): move knoller'")
    let
      moved = root.git("rev-parse --short HEAD").strip
      gone = readLags(root, "main")[0]
    check not gone.is_held
    check gone.gone == some(moved)  # commit of base that moved folder


  test "lag counts no commit that changes only records of folder, and each that changes code":
    # Case: re-stamp `22dd79185` wrote stamp row into `PROVENANCE.md` of each project, and no
    #     code.
    #   So plain count made lock of lojban_tagger lag lojban_parser by commit.
    #     That commit changes nothing lock builds.
    #   Domain: each record alone, records together, nested README, which is code, and record
    #       beside code.
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto(PARSER & "/src/lojban_parser.nim", "discard\n")
    for record in FILES_PROJECT: root.writeInto(PARSER & "/" & record, "# lojban_parser\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(lojban_parser): open'")
    let locked = root.git("rev-parse HEAD").strip
    root.writeInto(LOCK_TAGGER, textLock([
      ("lojban_parser", ADDRESS_REPOSITORY & "?subdir=" & PARSER.replace("/", "%2F"), locked),
    ]))
    discard root.git("add -A")
    discard root.git("commit -q -m 'build(lojban_tagger): lock lojban_parser'")
    for record in FILES_PROJECT:
      root.writeInto(PARSER & "/" & record, "# lojban_parser\n\nStamp row.\n")
      discard root.git("commit -q -a -m 'chore(curator): re-stamp each project'")
      check readLags(root, "main")[0].count == some(0)  # record alone changes nothing lock builds
    for record in FILES_PROJECT: root.writeInto(PARSER & "/" & record, "# lojban_parser\n")
    discard root.git("commit -q -a -m 'chore(curator): re-stamp each project again'")
    check readLags(root, "main")[0].count == some(0)  # records together
    root.writeInto(PARSER & "/design/README.md", "# Design\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'docs(lojban_parser): describe design'")
    check readLags(root, "main")[0].count == some(1)  # nested README is code, as plan reads it
    root.writeInto(PARSER & "/PROVENANCE.md", "# lojban_parser\n\nChange.\n")
    root.writeInto(PARSER & "/src/lojban_parser.nim", "discard 1\n")
    discard root.git("commit -q -a -m 'fix(lojban_parser): change'")
    check readLags(root, "main")[0].count == some(2)  # record beside code counts, as code changed
    check noticesLag(readLags(root, "main"), "main")[1].endsWith(
      "lags `main` by 2 commits that change `" & PARSER & "` outside its records."
    )


  test "lag reads base alone, and never HEAD of branch that moved past it":
    # Domain: two commits of branch that change folder, which count none.
    #   Domain also holds branch that still holds folder base moved.
    #     It reads as moved at commit of base.
    #   Two commits of HEAD against one of base tell count of base from count of HEAD.
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto("curator/knoller/src/knoller.nim", "discard\n")
    discard root.git("add -A")
    discard root.git("commit -q -m 'feat(knoller): open'")
    let locked = root.git("rev-parse HEAD").strip
    root.writeInto(LOCK, textLock([
      ("knoller", ADDRESS_REPOSITORY & "?subdir=curator%2Fknoller", locked),
    ]))
    discard root.git("add -A")
    discard root.git("commit -q -m 'build(assayer): lock knoller'")
    discard root.git("checkout -q -b curator/work")
    root.writeInto("curator/knoller/src/knoller.nim", "discard 1\n")
    discard root.git("commit -q -a -m 'fix(knoller): change on branch'")
    root.writeInto("curator/knoller/src/knoller.nim", "discard 2\n")
    discard root.git("commit -q -a -m 'fix(knoller): change again on branch'")
    check readLags(root, "main")[0].count == some(0)  # commits of HEAD past base count none
    discard root.git("checkout -q main")
    discard root.git("mv curator/knoller curator/kneader")
    discard root.git("commit -q -m 'refactor(curator): move knoller'")
    let moved = root.git("rev-parse --short HEAD").strip
    discard root.git("checkout -q curator/work")
    let lag = readLags(root, "main")[0]
    check not lag.is_held  # base moved folder that HEAD still holds
    check lag.gone == some(moved)  # commit of base that moved it, and never of HEAD
    check lag.count == some(1)  # move counts, and neither commit of HEAD does


  test "base git lacks names no lag, rather than each commit of lock as one git lacks":
    # Case: start hook runs in checkout whose fetch failed, or that has no `origin` at all.
    #   Each item then read as commit git lacks, which named wrong cause.
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto(LOCK, textLock([
      ("knoller", ADDRESS_REPOSITORY & "?subdir=curator%2Fknoller", COMMIT_LACKED),
    ]))
    discard root.git("add -A")
    discard root.git("commit -q -m 'build(assayer): lock knoller'")
    check readLags(root, "main").len == 1  # base git holds reads each item
    check readLags(root, "origin/main").len == 0  # base git lacks reads none
