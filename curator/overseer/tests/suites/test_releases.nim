## Replicate pins that lag of `releases.nim` (GUIDE.md, Toolchain; CURATOR.md, duty 8).
##   Suite holds notice against pin of `curator/overseer`.
##   It holds search of later releases over what host says of each.

{.experimental: "strictFuncs".}

import std/[os, osproc, sequtils, sets, strutils, tempfiles, unittest]
import ../../src/releases
import ./fixtures


const  #  Locate pins of fixture, and list releases that nim-lang.org served.
  PATH_CHECKER = "curator/overseer/overseer.nimble"
    ## Locate nimble file of checker, whose pin notice reads.
  PATH_KNOLLER = "curator/knoller/knoller.nimble"  ## Locate curator project pinned with checker.
  PATH_RICTADNI = "contributor/bangu/rictadni/rictadni.nimble"
    ## Locate contributor project, pinned to `2.4.0` on 2026-11-26.
  SERIES_SERVED = [
    ("1.6", @[0, 1, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20]),
    ("2.0", @[0, 2, 4, 6, 8, 10, 12, 14, 16]),
    ("2.2", @[0, 2, 4, 6, 8, 10, 12, 14]),
    ("2.4", @[0, 2]),
  ]
    ## List patches of each series nim-lang.org served.
    ##   They were read by HEAD of each `linux_x64` tarball from patch 0 to 24, 2026-11-26.
    ##   `1.6.1` is odd patch it serves.
  COUNT_SERVED = 31  ## Count releases `SERIES_SERVED` holds, each read as pin once below.
  COUNT_SUBSETS = 8  ## Count subsets of three newer series, each read once below.


func versionsServed(): seq[string] =
  ## Collect each release `SERIES_SERVED` holds, as dotted version.
  for (series, patches) in SERIES_SERVED:
    for patch in patches: result.add series & "." & $patch


func latestServed(first: string): string =
  ## Read latest release `SERIES_SERVED` holds in series of release `first`.
  for (series, patches) in SERIES_SERVED:
    if first.startsWith(series & "."): return series & "." & $patches[^1]


proc hostServing(served: openArray[string]): proc(version: string): Answer =
  ## Construct ask of host serving each version of `served`, and holding none of any other.
  let held = served.toHashSet
  result = proc(version: string): Answer =
    if version in held: answer(0, "200") else: answer(0, "404")


proc searchLogged(
  pin: string, served, unread: openArray[string], as_newer = false
): tuple[search: Search, asked: seq[string]] =
  ## Search after pin on host serving `served`, answering neither way for `unread`.
  ##   Return search and each version asked, in order.
  ##   `as_newer` reads newer series alone, as `searchReleases` does.
  var asked: seq[string]
  let (held, silent) = (served.toHashSet, unread.toHashSet)

  proc ask(version: string): Answer =
    ## Answer for host, and log version asked.
    asked.add version
    if version in silent: answer(0, "503")
    elif version in held: answer(0, "200")
    else: answer(0, "404")

  let search = searchReleases(pin, ask, as_newer = as_newer)
  (search, asked)



suite "Notice":
  test "each release pin below pin of checker takes one line, under heading naming guide":
    # Case: five contributor projects pin `2.4.0` while curators pin `2.4.2`, 2026-11-26.
    # Domain:
    #   Below by patch, and below by minor with larger patch.
    #   Equal.
    #   Above by number but below as text, and above by minor.
    let lines = noticesPin([
      Pinned(path: PATH_CHECKER, pin: "2.4.2"),
      Pinned(path: PATH_KNOLLER, pin: "2.4.2"),
      Pinned(path: PATH_RICTADNI, pin: "2.4.0"),
      Pinned(path: "contributor/ronri/old/old.nimble", pin: "2.2.12"),
      Pinned(path: "contributor/ronri/ahead/ahead.nimble", pin: "2.4.10"),
      Pinned(path: "contributor/ronri/next/next.nimble", pin: "2.6.0"),
    ])
    check lines.len == 3  # heading, then each pin below checker's
    check lines[0].startsWith("Nim pins that lag `2.4.2`, pin of `curator/overseer`;")
    check "fail nothing" in lines[0] and lines[0].endsWith("(GUIDE.md, Toolchain):")
    check lines[1 .. ^1] == @[
      "  " & PATH_RICTADNI & ": pins `2.4.0`.",
      "  contributor/ronri/old/old.nimble: pins `2.2.12`.",
    ]


  test "pins compare number by number, absent number as 0":
    # Domain: patch of two digits on each side, and version of two numbers against three.
    let checker = Pinned(path: PATH_CHECKER, pin: "2.4.10")
    check noticesPin([checker, Pinned(path: PATH_RICTADNI, pin: "2.4.9")]).len == 2  # 9 below 10
    check noticesPin([checker, Pinned(path: PATH_RICTADNI, pin: "2.4.10")]).len == 0
    check noticesPin([checker, Pinned(path: PATH_RICTADNI, pin: "2.4")]).len == 2
    let short = Pinned(path: PATH_CHECKER, pin: "2.4")
    check noticesPin([short, Pinned(path: PATH_RICTADNI, pin: "2.4.0")]).len == 0  # equal
    let huge = Pinned(path: PATH_RICTADNI, pin: "2.4.99999999999999999999")
    check noticesPin([checker, huge]).len == 0  # number past `int` reads highest, and raises none


  test "nothing below checker, or checker of no release pin, names nothing, heading included":
    check noticesPin([
      Pinned(path: PATH_CHECKER, pin: "2.4.2"), Pinned(path: PATH_RICTADNI, pin: "2.4.2")
    ]).len == 0
    check noticesPin([Pinned(path: PATH_RICTADNI, pin: "2.4.0")]).len == 0  # checker pins commit
    check noticesPin([]).len == 0


  test "pins read from nimble file named after its project, release pin alone":
    # Real git on throwaway repository.
    #   Domain:
    #     Release pin, commit pin, range, and no pin.
    #     Nimble file of fixture nested in project, and second nimble file of project.
    let root = repoTemp()
    defer: removeDir(root)
    root.writeInto(PATH_CHECKER, "requires \"nim == 2.4.2\"\n")
    root.writeInto(PATH_RICTADNI, "requires \"nim == 2.4.0\"\n")
    root.writeInto(
      "contributor/bangu/ricysoho/ricysoho.nimble", "requires \"nim == " & COMMIT & "\"\n"
    )
    root.writeInto("curator/teacher/teacher.nimble", "requires \"nim >= 2.4.0\"\n")
    root.writeInto("curator/assayer/assayer.nimble", "requires \"knoller\"\n")
    root.writeInto("curator/overseer/tests/fixtures/old/old.nimble", "requires \"nim == 2.2.0\"\n")
    root.writeInto("contributor/bangu/rictadni/other.nimble", "requires \"nim == 1.0.0\"\n")
    check readPins(root) == @[
      Pinned(path: PATH_RICTADNI, pin: "2.4.0"), Pinned(path: PATH_CHECKER, pin: "2.4.2")
    ]  # path order, as git lists them
    check noticesPin(readPins(root)).len == 2  # heading, and rictadni



suite "Search":
  test "search reads latest patch of each series nim-lang.org served, from each pin of it":
    # Domain: each release of each series read 2026-11-26, as pin.
    #   Newer series is next one served, named by its latest patch, and none after `2.4`.
    let served = versionsServed()
    var count = 0
    for (series, patches) in SERIES_SERVED:
      for patch in patches:
        let
          pin = series & "." & $patch
          (search, _) = searchLogged(pin, served, [])
          (search_newer, _) = searchLogged(pin, served, [], as_newer = true)
          parts = pin.split('.').mapIt(it.parseInt)
          newer = [
            $parts[0] & "." & $(parts[1] + 1) & ".0",
            $parts[0] & "." & $(parts[1] + 2) & ".0",
            $(parts[0] + 1) & ".0.0",
          ].filterIt(it in served).mapIt(it.latestServed)
        check search == Search(latest: series & "." & $patches[^1])  # newer series unread
        check search_newer == Search(latest: pin, newer: newer)  # series of pin unread
        inc count
    check count == COUNT_SERVED


  test "search asks pin and each patch until two in row read missing; newer, pin and three series":
    # Case: curators pin `2.4.2`, on host as read 2026-11-26.
    let (search, asked) = searchLogged("2.4.2", versionsServed(), [])
    check asked == @["2.4.2", "2.4.3", "2.4.4"]
    check search == Search(latest: "2.4.2")
    let (search_newer, asked_newer) = searchLogged("2.4.2", versionsServed(), [], as_newer = true)
    check asked_newer == @["2.4.2", "2.5.0", "2.6.0", "3.0.0"]
    check search_newer == Search(latest: "2.4.2")


  test "one patch missing between two keeps series, two end it, and patches compare by number":
    # Domain: gaps of one up to `2.4.10`, which text reads below `2.4.2`; gap of two.
    let tens = ["2.4.0", "2.4.2", "2.4.4", "2.4.6", "2.4.8", "2.4.10"]
    check searchLogged("2.4.2", tens, [])[0].latest == "2.4.10"
    check searchLogged("2.4.0", ["2.4.0", "2.4.2"], [])[0].latest == "2.4.2"  # gap of one
    let (gapped, asked) = searchLogged("2.4.0", ["2.4.0", "2.4.3"], [])
    check gapped.latest == "2.4.0"  # gap of two ends series
    check "2.4.3" notin asked


  test "each newer series host serves is named, oldest first, and moves latest of none":
    # Domain: each subset of `2.5.0`, `2.6.0` and `3.0.0`, exhaustive.
    let newer = ["2.5.0", "2.6.0", "3.0.0"]
    var count = 0
    for mask in 0 ..< COUNT_SUBSETS:
      let
        chosen = (0 .. 2).toSeq.filterIt((mask shr it and 1) == 1).mapIt(newer[it])
        (search, _) = searchLogged("2.4.2", @["2.4.2"] & chosen, [], as_newer = true)
      check search == Search(latest: "2.4.2", newer: chosen)
      inc count
    check count == COUNT_SUBSETS


  test "patches of newer series walk as series of pin does, so each later patch is named":
    # Case: Architect ruled `#1311D5 a`, so each release of newer series reaches curators.
    # Domain: gaps of one in two newer series, and gap of two ending one.
    let (search, asked) = searchLogged(
      "2.4.2", ["2.4.2", "2.6.0", "2.6.2", "2.6.4", "3.0.0", "3.0.1"], [], as_newer = true
    )
    check search == Search(latest: "2.4.2", newer: @["2.6.4", "3.0.1"])
    check asked == @[
      "2.4.2", "2.5.0", "2.6.0", "2.6.1", "2.6.2", "2.6.3", "2.6.4", "2.6.5", "2.6.6", "3.0.0",
      "3.0.1", "3.0.2", "3.0.3",
    ]
    let (gapped, asked_gapped) =
      searchLogged("2.4.2", ["2.4.2", "2.6.0", "2.6.3"], [], as_newer = true)
    check gapped.newer == @["2.6.0"]  # gap of two ends newer series too
    check "2.6.3" notin asked_gapped


  test "host holding no tarball of pin itself leaves search unsound, and is asked nothing more":
    # Domain: host that moved its tarballs, which would read each later release as missing.
    for as_newer in [false, true]:
      let (search, asked) = searchLogged("2.4.2", ["2.4.4", "2.6.0"], [], as_newer = as_newer)
      check asked == @["2.4.2"]
      check "pin itself" in search.failure and search.failure.endsWith("got `2.4.2`.")
      check search.latest == "2.4.2"


  test "ask answering neither way stops search at that version, and names version and answer":
    # Domain: pin, each patch, each newer series, and each patch of newer series served.
    for (unread, asks, as_newer) in [
      ("2.4.2", 1, false), ("2.4.3", 2, false), ("2.4.4", 3, false), ("2.4.2", 1, true),
      ("2.5.0", 2, true), ("2.6.0", 3, true), ("2.6.1", 4, true), ("2.6.2", 5, true),
      ("3.0.0", 6, true),
    ]:
      let (search, asked) =
        searchLogged("2.4.2", ["2.4.2", "2.6.0"], [unread], as_newer = as_newer)
      check asked.len == asks and asked[^1] == unread  # nothing asked after it
      check ("for `" & unread & "`") in search.failure
      check search.failure.endsWith("got `503`.")  # status fake host gave
      check search.newer.len == 0


  test "answer neither way that verdict never reads fails nothing":
    # Case: review of `#1311D5 a`; search that asked both failed lag for unread newer series.
    let (search, asked) = searchLogged("2.4.2", ["2.4.2", "2.6.0"], ["2.6.0"])
    check search == Search(latest: "2.4.2") and "2.6.0" notin asked
    let (search_newer, asked_newer) =
      searchLogged("2.4.2", ["2.4.2", "2.4.4"], ["2.4.3"], as_newer = true)
    check search_newer == Search(latest: "2.4.2") and "2.4.3" notin asked_newer


  test "host answering published for every patch is caught at bound, and never asked forever":
    # Domain: captive page or proxy that answers 200 for each address.
    var count = 0

    proc ask(version: string): Answer =
      ## Answer published for each version, and count asks.
      inc count
      answer(0, "200")

    let search = searchReleases("2.4.2", ask)
    check count == 1 + ASKS_SERIES_MAX  # pin, then each patch up to bound
    check "answers for what it lacks" in search.failure


  test "newer series host never ends is caught at bound, naming its first release":
    # Domain: host answering published for each patch of `2.6`, past bound.
    var served = @["2.4.2"]
    for patch in 0 .. ASKS_SERIES_MAX + 1: served.add "2.6." & $patch
    let search = searchReleases("2.4.2", hostServing(served), as_newer = true)
    check "answers for what it lacks" in search.failure
    check search.failure.endsWith("got `2.6.0`.")
    check search == Search(latest: "2.4.2", failure: search.failure)  # no half search stands


  test "host that never leaves out two patches in row is caught at bound too":
    # Domain: host answering published for every other patch, so series never ends.
    # Case: review of #1050; code that read bound as `misses == 0` passed where last patch missed.
    var served = @["2.4.2"]
    for patch in countup(3, 2 + ASKS_SERIES_MAX, 2): served.add "2.4." & $patch
    let search = searchReleases("2.4.2", hostServing(served))
    check "answers for what it lacks" in search.failure


  test "pin of other shape than `X.Y.Z` is failure, and asks nothing":
    for pin in ["2.4", "2.4.2.1", "", "2.4.x", COMMIT]:
      for as_newer in [false, true]:
        let (search, asked) = searchLogged(pin, ["2.4.2"], [], as_newer = as_newer)
        check asked.len == 0
        check search.failure.endsWith("got `" & pin & "`.")



suite "Ask":
  test "status 200 reads published, 404 missing, and every other answer unread":
    # Domain: statuses of tarball served, absent, moved, refused by proxy, failed, none.
    #   Domain also holds exits of curl that name failure before or after status.
    check presence(0, "200") == Presence.Published
    check presence(0, "200\n") == Presence.Published
    check presence(0, "404") == Presence.Missing
    for status in ["301", "302", "403", "500", "000", "", "200 404"]:
      check presence(0, status) == Presence.Unread
    check presence(6, "000") == Presence.Unread  # host not resolved
    check presence(28, "200") == Presence.Unread  # time out after status


  test "ask follows host that sends each tarball on to other host, and reads its answer":
    # Fake `curl` answers 302 unless it is told to follow, as nim-lang.org does (#2124).
    let directory = createTempDir("test_releases_", "_curl")
    defer: removeDir(directory)
    for (status, presence) in {"200": Presence.Published, "404": Presence.Missing}:
      withCurl(
        directory / status,
        "case \" $* \" in *\" -L \"*) printf " & status & " ;; *) printf 302 ;; esac",
      ):
        check askRelease("2.4.4") == Answer(presence: presence, reply: status)


  test "answer names status host gave, or exit of curl that failed, beside what it reads":
    # Domain: status served, status of neither kind, exits of curl before and after status.
    check answer(0, "200\n") == Answer(presence: Presence.Published, reply: "200")
    check answer(0, "503") == Answer(presence: Presence.Unread, reply: "503")
    check answer(6, "000") == Answer(presence: Presence.Unread, reply: "exit 6 of curl")
    check answer(28, "200") == Answer(presence: Presence.Unread, reply: "exit 28 of curl")
    check answer(127, "sh: curl: not found") ==  # shell found no curl, so curl gave no exit
      Answer(presence: Presence.Unread, reply: "no curl on PATH")



suite "Subcommand":
  test "subcommand names latest release, and each pin below it, and none where checker has it":
    # Case: pins of 2026-11-26, on host as read that day.
    let (lines, found, failure) = checkReleases(
      [
        Pinned(path: PATH_CHECKER, pin: "2.4.2"),
        Pinned(path: PATH_KNOLLER, pin: "2.4.2"),
        Pinned(path: PATH_RICTADNI, pin: "2.4.0"),
      ],
      hostServing(versionsServed()),
    )
    check found.len == 0 and failure == ""
    check lines == @[
      "Latest release of Nim 2.4 that nim-lang.org serves: `2.4.2`.",
      "Pins that lag it; each moves with its project, and fails nothing (GUIDE.md, Toolchain):",
      "  " & PATH_RICTADNI & ": pins `2.4.0`.",
    ]


  test "checker that lags latest release of its series is one finding, naming both":
    let (lines, found, failure) = checkReleases(
      [Pinned(path: PATH_CHECKER, pin: "2.4.2"), Pinned(path: PATH_RICTADNI, pin: "2.4.0")],
      hostServing(versionsServed() & "2.4.4"),
    )
    check found.len == 1 and failure == ""
    check found[0].path == PATH_CHECKER and found[0].rule == "koch.checker-release"
    check "CURATOR.md, duty 8" in found[0].message
    check found[0].message.endsWith("got `2.4.2` against `2.4.4`.")
    check lines[0].endsWith("`2.4.4`.")
    check lines[2 .. ^1] == @[
      "  " & PATH_CHECKER & ": pins `2.4.2`.", "  " & PATH_RICTADNI & ": pins `2.4.0`."
    ]


  test "checker that lags its series beside newer series is one finding in each run, its own":
    # Case: review of #1050; code that read lag only where no newer series opens passed suite.
    let
      pins = [Pinned(path: PATH_CHECKER, pin: "2.4.2")]
      host = hostServing(versionsServed() & @["2.4.4", "2.6.0"])
      (lines, found, failure) = checkReleases(pins, host)
    check found.len == 1 and failure == ""  # exit stays 1, so issue stays open
    check found[0].message.endsWith("got `2.4.2` against `2.4.4`.")
    check lines.allIt("2.6.0" notin it)  # newer series moves no issue of lag
    let newer = checkReleases(pins, host, as_newer = true)
    check newer.found.len == 1 and newer.failure == "" and newer.lines.len == 0
    check newer.found[0].message.endsWith("got `2.4.2` against `2.6.0`.")


  test "newer series alone finds nothing by default, and one finding for each as newer":
    # Case: Architect ruled `#1311D5 a`, so newer series opens second issue of `nim.yml`.
    let
      pins = [Pinned(path: PATH_CHECKER, pin: "2.4.2")]
      host = hostServing(versionsServed() & @["2.6.0", "2.6.2", "3.0.0"])
      (lines, found, failure) = checkReleases(pins, host)
    check found.len == 0 and failure == ""  # exit stays 0
    check lines == @["Latest release of Nim 2.4 that nim-lang.org serves: `2.4.2`."]
    let newer = checkReleases(pins, host, as_newer = true)
    check newer.lines.len == 0 and newer.failure == ""
    check newer.found.len == 2  # one for each series, named by latest release
    check newer.found[0].message.endsWith("got `2.4.2` against `2.6.2`.")
    check newer.found[1].message.endsWith("got `2.4.2` against `3.0.0`.")
    check newer.found.allIt(it.path == PATH_CHECKER and it.rule == "koch.newer-series")
    check newer.found.allIt("CURATOR.md, duty 8" in it.message)
    check newer.found.allIt("waits on Architect" in it.message)


  test "no newer series finds nothing as newer, though checker lags":
    let (lines, found, failure) = checkReleases(
      [Pinned(path: PATH_CHECKER, pin: "2.4.2")],
      hostServing(versionsServed() & "2.4.4"),
      as_newer = true,
    )
    check lines.len == 0 and found.len == 0 and failure == ""  # exit 0 closes second issue


  test "search that cannot stand is failure rather than finding, so issue names lag alone":
    # Domain: host of no tarball at all, host answering neither way.
    let checker = [Pinned(path: PATH_CHECKER, pin: "2.4.2")]
    for (ask, tail) in [
      (hostServing([]), "got `2.4.2`."),
      (
        proc(version: string): Answer = answer(28, ""),
        "for `2.4.2`, so search stops; got `exit 28 of curl`.",
      ),
    ]:
      for as_newer in [false, true]:
        let (lines, found, failure) = checkReleases(checker, ask, as_newer = as_newer)
        check lines.len == 0 and found.len == 0
        check failure.endsWith(tail)


  test "checker of no release pin is finding, failure as newer, and asks nothing":
    # Case: review of `#1311D5 a`; finding as newer opened issue of newer series that names none.
    var count = 0

    proc ask(version: string): Answer =
      ## Count asks, and answer published.
      inc count
      answer(0, "200")

    let
      pins = [Pinned(path: PATH_RICTADNI, pin: "2.4.0")]
      (lines, found, failure) = checkReleases(pins, ask)
    check lines.len == 0 and count == 0 and failure == ""
    check found.len == 1 and found[0].message.startsWith("Checker pins no release")
    check found[0].rule == "koch.checker-pin"
    let newer = checkReleases(pins, ask, as_newer = true)
    check newer.lines.len == 0 and newer.found.len == 0 and count == 0
    check newer.failure == "Checker pins no release, so no newer series can be read; got none."
