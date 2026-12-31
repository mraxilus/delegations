## Name each Nim pin that lags.
##   Pin behind pin of `curator/overseer` shows in lines that fail nothing.
##   Pin behind latest release of its series that nim-lang.org serves shows in subcommand
##       `releases`.
##   Each project keeps up with patch releases of its series (GUIDE.md, Toolchain).
##   Nothing fails while pin lags (GUIDE.md, Toolchain).
##     Bump is work of project holding pin (CURATOR.md, duty 8).
##     So notice tells delegate of lag and blocks no branch, as notice of lock that lags does
##         (`lags.nim`).
##   Notice reads no network.
##     It compares release pin of each nimble file of project (`pinNim` of knoller) against pin of
##         `curator/overseer`.
##     Koch builds on that pin, and curators move it first.
##     Commit pin is skipped, since no order holds between commit and release.
##   `koch check` and `start` hook print it below notice of lock that lags.
##   Subcommand asks nim-lang.org whether each later release exists.
##     It asks by HEAD request for tarball koch fetches (`urlRelease` of knoller).
##     So release reads as published once koch can serve it.
##     Search is pure over answer of each ask (`searchReleases`), so suites run it offline.
##     Series of pin `X.Y.Z`: each patch from `Z + 1` up, until two in row read missing.
##       Between two releases of series, nim-lang.org leaves out at most one patch number.
##       That is odd one, which development builds carry.
##     Newer series: `X.(Y + 1).0`, `X.(Y + 2).0` and `(X + 1).0.0`, since odd minor number is
##         development series too.
##       Each served walks its patches as series of pin does, so each later patch changes verdict.
##       Move to it waits on Architect, and never moves exit of series of pin.
##     Each run asks only what its verdict reads: series of pin, or newer series alone.
##       So unread answer for one never fails verdict of other.
##     Pin itself is asked first.
##       Host that holds no tarball of it reads each later one as missing too.
##       So search would close issue for work it never did.
##     Platform of each ask is first that knoller fetches for, whichever machine asks.
##       So answer never varies with machine.
##   Exit 1 where pin of `curator/overseer` lags latest release of its series, else 0.
##     `nim.yml` reads it weekly, and keeps one issue open while it is 1.
##   `--newer` reads newer series instead: one finding for latest release of each, else exit 0.
##     `nim.yml` keeps second issue open while it exits 1.
##       So each release of newer series that search asks reaches curators.
##       They run test of each open fault of Nim again (CURATOR.md, duty 8).
##     Default run prints no line of newer series, so release of one never moves issue of other.
##     Checker of no release pin fails it, since no newer series can be read.
##       Default run finds that, and opens issue of lag.
##   Search that cannot stand exits 2, as usage error does.
##     Job goes red and `watch.yml` reports it.
##     So issue of `nim.yml` names lag alone, and failure of one week never overwrites it.
##   Ask answering neither 200 nor 404 is such failure.
##     Check lacking its tool likewise reports finding rather than skip (CURATOR.md, duty 8).
##     Read as missing, it would exit 0 for work never done.
##     Failure names version asked and answer: status host gave, or exit of curl.
##       So red run says whether host refused, failed or timed out.
##
##   Rejected: list of tags of `nim-lang/Nim`.
##     It names release by its tag rather than by tarball koch fetches, and reads second host.
##   Rejected: `cmp` of version text, which reads `2.4.10` below `2.4.2`.
##   Cost: run where nothing is newer asks three times: pin and two patches.
##     Run of `--newer` asks four: pin and three series.
##     Each newer series served adds two asks at least, its walk to two missing patches.
##   Cost: release of series past `X.(Y + 2)` changes no finding.
##     So its rerun waits until pin moves, or until it is noticed by hand.
##   Cost: release published at other address, or for other platform alone, reads as missing.
##   Cost: start hook reads checkout as it stands.
##     So branch forked before curators moved pin learns of lag at `koch check`.
##     That check judges merge with `origin/main`.

{.experimental: "strictFuncs".}

import std/[options, os, osproc, sequtils, strutils]
import ../../knoller/src/knoller
import ./[findings, layout, toolchain, tree]


const  #  Bound search for later release, and spell each answer that search reads.
  ASKS_SERIES_MAX* = 50
    ## Bound patch numbers search asks after pin.
    ##   Longest series nim-lang.org serves, 1.6, ends at `1.6.20`.
    ##   So host answering published past bound answers for what it lacks.
  MISSES_SERIES = 2
    ## Count patch numbers in row read missing that end series; series leaves out one at most.
  EXIT_UNFOUND = 127  ## Spell exit of shell that finds no command; curl gives none so high.
  SECONDS_ASK = 30
    ## Bound seconds one ask waits.
    ##   HEAD answers in under half second, so this marks host that does not answer.
  STATUS_SERVED = "200"  ## Spell status nim-lang.org answers for tarball it serves.
  STATUS_ABSENT = "404"  ## Spell status nim-lang.org answers for tarball it holds none of.
  PLATFORM_ASK = PLATFORMS[0][2]
    ## Name tarball platform each ask names, first knoller fetches for.
  WHY_UNSERVED = "nim-lang.org holds no tarball of pin itself, so it would read each later " &
    "release as missing"
    ## Explain failure of host that moved its tarballs, or never held pin.
  WHY_UNBOUNDED = "nim-lang.org reads each of " & $ASKS_SERIES_MAX & " patches after release " &
    "it serves as published, which no series holds, so it answers for what it lacks"
    ## Explain failure of host answering published for each address, as captive page does.


type  #  Define what search for later release asks, and what it learns.
  Presence* {.pure.} = enum  ## Define what one ask of nim-lang.org says of release.
    Published  ## Mark that host serves its tarball.
    Missing  ## Mark that host answers that it holds none.
    Unread  ## Mark that host answers neither way, or no answer arrives.

  Answer* = object  ## Define what one ask of nim-lang.org returned, and what it says of release.
    presence*: Presence  ## Read what answer says of release.
    reply*: string
      ## Spell status host gave, or exit of curl where curl failed, before or after any status.
      ##   Or say curl never ran.

  Search* = object  ## Define what asks read of releases after pin.
    latest*: string
      ## Name latest release of series of pin.
      ##   Pin itself where none is later, or where search reads newer series alone.
    newer*: seq[string]  ## List latest release of each newer series host serves, oldest first.
    failure*: string
      ## Say why search cannot stand, naming version asked, and answer where ask read neither way.
      ##   Empty where it stands.

  Pinned* = object  ## Define release pin of one project, as its nimble file names it.
    path*: string  ## Locate nimble file, repository-relative.
    pin*: string  ## Name release it pins, dotted.


func partsVersion(version: string): seq[int] =
  ## Read each number of dotted version, i.e. `2.4.10` as `@[2, 4, 10]`.
  ##   Number past `int` reads as `int.high`, so pin of any length raises nothing in `koch check`.
  for part in version.split('.'):
    result.add(
      try: part.parseInt
      except ValueError: int.high
    )


func version(parts: openArray[int]): string =
  ## Render numbers as dotted version, i.e. `@[2, 4, 10]` as `2.4.10`.
  parts.mapIt($it).join(".")


func isBelow*(version, other: string): bool =
  ## Decide whether version comes before other, number by number; absent number reads as 0.
  let (a, b) = (version.partsVersion, other.partsVersion)
  for i in 0 ..< max(a.len, b.len):
    let
      x = if i < a.len: a[i] else: 0
      y = if i < b.len: b[i] else: 0
    if x != y: return x < y
  false


func pinChecker(pins: openArray[Pinned]): Option[string] =
  ## Read release pin of `curator/overseer` among pins; none where it pins no release.
  for pinned in pins:
    if pinned.path == DIRECTORY_OVERSEER.pathNimble: return some(pinned.pin)
  none(string)


proc readPins*(root: string): seq[Pinned] =
  ## Read release pin of each nimble file of project in tree at root, in path order.
  ##   Commit pin and absent pin name none.
  for path in root.listPaths:
    if path.nimbleProject != path: continue
    let pin = readFile(root / path).pinNim
    if pin.isSome and not pin.get.isCommit: result.add Pinned(path: path, pin: pin.get)


func noticesPin*(pins: openArray[Pinned]): seq[string] =
  ## Render heading, then one line for each release pin below pin of `curator/overseer`.
  ##   Empty where none lags, or where that project pins no release.
  let checker = pins.pinChecker
  if checker.isNone: return
  for pinned in pins:
    if pinned.pin.isBelow(checker.get):
      result.add "  " & pinned.path & ": pins `" & pinned.pin & "`."
  if result.len == 0: return
  result.insert(
    "Nim pins that lag `" & checker.get & "`, pin of `" & DIRECTORY_OVERSEER & "`; they fail " &
      "nothing, and project moves its pin once its suites pass on new one (GUIDE.md, Toolchain):",
    0,
  )


func presence*(code: int, status: string): Presence =
  ## Read what one ask says of release, from exit of curl and status it printed.
  if code != 0: return Presence.Unread
  case status.strip
  of STATUS_SERVED: Presence.Published
  of STATUS_ABSENT: Presence.Missing
  else: Presence.Unread


func answer*(code: int, status: string): Answer =
  ## Read what one ask returned, from exit of curl and status it printed.
  ##   Output of curl that failed holds its error too, so reply names exit alone.
  let reply =
    if code == EXIT_UNFOUND: "no curl on PATH"
    elif code != 0: "exit " & $code & " of curl"
    else: status.strip
  Answer(presence: presence(code, status), reply: reply)


func whyUnread(asked: string): string =
  ## Explain failure of ask answering neither way for version asked, which search cannot read past.
  "nim-lang.org answered neither " & STATUS_SERVED & " nor " & STATUS_ABSENT & " for `" & asked &
    "`, so search stops"


func renderFailure(why, got: string): string =
  ## Render failure of search, echoing value it got.
  why & "; got `" & got & "`."


proc askRelease*(version: string): Answer =
  ## Ask nim-lang.org by HEAD request whether it serves tarball of release koch would fetch.
  ##   Host sends each name on to release on GitHub, also one it lacks, so ask follows it (`-L`).
  let command = "curl -sS -I -L -o /dev/null --max-time " & $SECONDS_ASK & " -w " &
    quoteShell("%{http_code}") & " " & quoteShell(urlRelease(version, PLATFORM_ASK))
  let (output, code) =
    try: execCmdEx(command)
    except OSError: return Answer(presence: Presence.Unread, reply: "curl did not start")
  answer(code, output)


func latestSeries(
  first: string, ask: proc(version: string): Answer
): tuple[latest, failure: string] {.effectsOf: ask.} =
  ## Read latest release of series of release `first` host serves, from each later patch.
  ##   Walk ends where two patches in row read missing.
  ##   Failure names version whose answer leaves walk unsound; latest is then `first`.
  let parts = first.partsVersion
  result.latest = first
  var misses = 0
  for patch in parts[2] + 1 .. parts[2] + ASKS_SERIES_MAX:
    let
      asked = version([parts[0], parts[1], patch])
      answered = ask(asked)
    case answered.presence
    of Presence.Published:
      result.latest = asked
      misses = 0
    of Presence.Missing:
      inc misses
      if misses == MISSES_SERIES: return
    of Presence.Unread: return (first, renderFailure(whyUnread(asked), answered.reply))
  (first, renderFailure(WHY_UNBOUNDED, first))


func searchReleases*(
  pin: string, ask: proc(version: string): Answer, as_newer = false
): Search {.effectsOf: ask.} =
  ## Read latest release of series of pin `X.Y.Z` from what `ask` says of each version.
  ##   `as_newer` reads latest release of each newer series instead, and never walks series of pin.
  ##   Failure names version whose answer leaves search unsound.
  ##     Search then holds pin alone, so no reading of half search stands.
  func fail(text: string): Search =
    ## Construct search holding pin alone, and failure text.
    Search(latest: pin, failure: text)

  if not pin.isVersion or pin.partsVersion.len != 3:
    return fail(renderFailure("Search reads pin as `X.Y.Z` alone", pin))
  let parts = pin.partsVersion
  result.latest = pin

  # Hold search to host that serves pin itself, since one that does not reads each as missing.
  let answered = ask(pin)
  case answered.presence
  of Presence.Published: discard
  of Presence.Missing: return fail(renderFailure(WHY_UNSERVED, pin))
  of Presence.Unread: return fail(renderFailure(whyUnread(pin), answered.reply))

  # Walk patches of series of pin until two in row read missing.
  if not as_newer:
    let own = latestSeries(pin, ask)
    if own.failure.len > 0: return fail(own.failure)
    result.latest = own.latest
    return

  # Ask first release of each newer series, and walk patches of each that host serves.
  for asked in [
    version([parts[0], parts[1] + 1, 0]),
    version([parts[0], parts[1] + 2, 0]),
    version([parts[0] + 1, 0, 0]),
  ]:
    let answered = ask(asked)
    case answered.presence
    of Presence.Published:
      let newer = latestSeries(asked, ask)
      if newer.failure.len > 0: return fail(newer.failure)
      result.newer.add newer.latest
    of Presence.Missing: discard
    of Presence.Unread: return fail(renderFailure(whyUnread(asked), answered.reply))


func checkReleases*(
  pins: openArray[Pinned], ask: proc(version: string): Answer, as_newer = false
): tuple[lines: seq[string], found: seq[Finding], failure: string] {.effectsOf: ask.} =
  ## Read latest release of series of pin of `curator/overseer`, and of each newer one, via `ask`.
  ##   Return lines subcommand prints, and finding where that pin lags its series.
  ##   `as_newer` returns finding for latest release of each newer series instead, and no line.
  ##     Checker of no release pin is then failure, as default run finds it.
  ##   Return too failure of search that cannot stand, which prints no line and finds nothing.
  let
    path_checker = DIRECTORY_OVERSEER.pathNimble
    checker = pins.pinChecker
  if checker.isNone and as_newer:
    result.failure = "Checker pins no release, so no newer series can be read; got none."
    return
  if checker.isNone:
    result.found.add finding(
      path_checker,
      0,
      Check.PinChecker,
      "Checker pins no release, so no later one can be read; got none.",
    )
    return
  let search = searchReleases(checker.get, ask, as_newer = as_newer)
  if search.failure.len > 0:
    result.failure = search.failure
    return

  # Name latest release of each newer series, whose move waits on Architect.
  if as_newer:
    for latest in search.newer:
      result.found.add finding(
        path_checker,
        0,
        Check.SeriesNewer,
        "Nim serves newer series; run test of each open fault of Nim again on its latest " &
          "release (CURATOR.md, duty 8), and move to it waits on Architect (GUIDE.md, " &
          "Toolchain); got `" & checker.get & "` against `" & latest & "`.",
      )
    return

  # Name latest release of series, then each pin below it.
  let series = checker.get.partsVersion[0 .. 1].version
  result.lines.add "Latest release of Nim " & series & " that nim-lang.org serves: `" &
    search.latest & "`."
  let lagging = pins.filterIt(it.pin.isBelow(search.latest))
  if lagging.len > 0:
    result.lines.add "Pins that lag it; each moves with its project, and fails nothing " &
      "(GUIDE.md, Toolchain):"
    for pinned in lagging: result.lines.add "  " & pinned.path & ": pins `" & pinned.pin & "`."
  if checker.get.isBelow(search.latest):
    result.found.add finding(
      path_checker,
      0,
      Check.ReleaseChecker,
      "Pin of checker lags latest release of its series; move curator pins and `NIM_VERSION` " &
        "of each workflow together (CURATOR.md, duty 8); got `" & checker.get & "` against `" &
        search.latest & "`.",
    )
