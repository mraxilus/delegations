## Roll rows of log of claims that can change no more into prior at its head (#1049).
##   Hold each log to its cap (#1049).
##   Role that writes log rolls it, as `D2 a` of #1049 rules (comment 7200192998).
##     Verb rolls log of project that branch of checkout writes in (`folderLog`).
##     So no branch rolls log of other project.
##     Roll joins file of each branch into `claims.txtpb`, and removes it, so few files stand.
##       Cost: branch that adds to its file after `main` holds it conflicts with roll once.
##   Figures read prior of each log (`logsTree`), so priors of tree sum to one prior of repository.
##   Prior holds one tally for each model, effort, project, kind, marker, band and doubt
##       (`talliesMarked`).
##     Each sum of tally is exact, and exact sum takes no order.
##     So each figure of each group but `delegate` reads same after roll, to last bit.
##   Prior keeps apart tallies of doubted claims, which roll marks over rows of log that count.
##     Roll marks them as table of base rates marks them (`talliesMarked`, #1191).
##     Rows of one call roll together, so no roll splits call whose lowest figure names its doubted
##         claim.
##   Rolled claim weighs as new one (`D4 a`).
##   Prior keeps first and last day it covers.
##   Row stays in log where it can still change, or where prior could name it no way (`isHeld`):
##     Claim that waits, until row of log before cutoff marks same claim, by same marker, in other
##         state.
##     Each mark of claim whose waiting row stays.
##       So rows of one claim roll together, and later roll still finds mark that settles it.
##     Row of no key, since prior names each row it holds by hash of its key.
##     Row of cutoff or later.
##       Cutoff is first day of month that holds day `DAYS_OPEN` before latest day of log
##           (`dateCutoff`).
##       Row stays since it may be written again.
##         Its delegate may write its reflection again, or replay of its transcript may feed `stop`
##             again.
##         `stop` writes each row whose key log lacks.
##     Row of no day, whose age reads no way, as day in form of date that calendar lacks, as
##         `2026-13-45` (`isDay`).
##     Row whose key opens with prefix verb names, as delegate of study that still reads its rows.
##     Each row of call whose other row stays, by delegate and id of call (`keyCall`, #1191).
##   Two branches that roll same rows write same line of prior, so git merges two rolls as one
##       change:
##     Cutoff falls on first day of month.
##       Cutoff of each branch whose latest day falls in one span of month falls there too.
##     Rule of row that stays reads rows before cutoff alone.
##     Prior names no field of branch, its keys and tallies sort, and each sum writes canonical
##         partials.
##   Rolls of other rows write other lines, since prior names hash of key of each row it holds.
##   Each key counts once, in prior that names it, else in its first row (`claimsCounted`).
##     Merge by `union` brings rolled row back after prior or before it, or joins two rolls.
##     `stop` writes rolled row again on replay, since log holds no key that prior names.
##     Roll drops each such copy, and writes one prior at head again.
##   Verb refuses log that differs from `HEAD`, so commit before roll holds each row roll takes.
##   Cap: log of project past `ROWS_LOG` rows, over its files, is finding at `claims.txtpb`
##       (`D3 a`), which its role clears by roll.
##   Form: log that reader of figures refuses is finding at its path too.
##     So merge that writes it fails branch that makes it, rather than `koch figures` and start of
##         whole tree.
##
##   Rejected: one prior in `curator/overseer` for whole tree.
##     It would make curator roll rows of contributor project, where curator writes only records
##         (`D2 a`).
##   Rejected: cutoff `DAYS_OPEN` days before latest day, and prior that names `HEAD`.
##     Latest day and `HEAD` differ on each branch, so two rolls of one log write two lines.
##     `union` joins them into two priors.
##   Rejected: guard that refused roll while branch stood whose base log ended in row roll takes.
##     Guard refused that roll since `union` then brings that row back.
##     Guard is rejected since it read only branches of its own clone.
##   Cost: group by delegate reads prior as one delegate, `DELEGATE_PRIOR`, since it keeps no
##       session.
##   Cost: rolled row stays in git, in each commit before roll that took it.
##   Cost: row stays from `DAYS_OPEN` days to `DAYS_OPEN` and month after its day.
##   Cost: two branches whose latest days fall on each side of month roll at two cutoffs.
##   Cost: row of call stays while any row of that call stays.
##     Row that stays may be mark of resolver in earlier row, or claim that waits.
##     So call rolls only once each of its rows can, and never while one stays for good, as row of
##         no key.
##   Cost: prior names one key for each row it holds, 20 digits at most in text.
##   Cost: two rolls whose rows neither holds other's merge into log that reader refuses.
##     That log is finding at its path.

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, sequtils, sets, strformat, strutils, tables, times]
import ../../../overseer/src/[checks, findings, tree]
import ./[claims_log, claims_scores]
from ../../../overseer/src/provenance import isDateIso


const  #  Bound rows and days that log keeps, and form of its dates.
  ROWS_LOG* = 5000
    ## Bound rows log of claims may hold before its role rolls it, as `D3 a` of #1049 rules.
    ##   About 3 MB at 606 bytes of row, mean of log of overseer project on #1049.
    ##   Cap bounds rows alone.
    ##     Prior keeps key of about 26 bytes for each row it rolls.
    ##     So file, and read of each log at each start, grow by that with each roll, with no bound.
  DAYS_OPEN* = 30
    ## Count days before latest day of log whose month, and each later, stays at roll.
    ##   Month stays since delegate of its rows may still write.
    ##   Expected, and never measured past one case.
    ##     On #1049, log of overseer project holds rows of one delegate from 2026-11-21 to
    ##         2026-11-27.
    ##     That delegate still works, and 30 days holds four such.
  FORMAT_DATE = "uuuu-MM-dd"
    ## Format day of row, as `2026-11-20`, with astronomical year, since `yyyy` refuses year 0.
    ##   Year before year 0 formats with its sign, as `-0001`, so cutoff sorts before each day.
  FORMAT_MONTH = "uuuu-MM"  ## Format month of day, as `2026-11`.
  DAY_FIRST = "-01"  ## Name first day of month, after its form.


func isDay(date: string): bool =
  ## Decide whether date names day that calendar holds.
  ##   Date takes form of `isDateIso`, month from 1 to 12, and day from 1 to last of its month.
  ##     Leap year counts.
  ##   `2026-13-45` names none.
  if not date.isDateIso: return false
  let
    year = date[0..3].parseInt
    month = date[5..6].parseInt
    day = date[8..9].parseInt
  month in 1..12 and day in 1..getDaysInMonth(Month(month), year)


func isHeld*(claims: openArray[Claim]; cutoff: string; prefixes: openArray[string]): seq[bool] =
  ## Decide whether each row stays in log.
  ##   Row stays since it can still change, or since prior could name it no way:
  ##     Row of no key.
  ##     Row of no day that calendar holds (`isDay`), or of day `cutoff` or later.
  ##     Row whose key opens with one of prefixes.
  ##     Claim that waits, until row before cutoff marks same claim by same marker in other state.
  ##     Each row of claim whose waiting row stays.
  ##     Each row of call whose other row stays (#1191).
  ##   So rows of one claim, and of one call, roll together, in any order of log.
  ##   Rows before cutoff decide.
  var
    own: seq[bool]  # Whether row stays for reason of its own.
    settled: HashSet[string]  # Claims and markers that row before cutoff marks.
    waiting: HashSet[string]  # Claims and markers whose waiting row stays.
  for claim in claims:
    own.add claim.key.len == 0 or not claim.date.isDay or claim.date >= cutoff or
      prefixes.anyIt(claim.key.startsWith(it))
    if claim.state notin {State.Waiting, State.Unspecified} and claim.date.isDay and
        claim.date < cutoff:
      settled.incl claim.key.claimMarked
  for k, claim in claims:
    if claim.state == State.Waiting and (own[k] or claim.key.claimMarked notin settled):
      waiting.incl claim.key.claimMarked
  for k, claim in claims: result.add own[k] or claim.key.claimMarked in waiting

  # Keep each row of call that stays, so roll splits no call whose lowest figure names its doubt.
  var staying: HashSet[string]  # Calls of which some row stays.
  for k, claim in claims:
    if result[k] and claim.call.len > 0: staying.incl claim.keyCall
  for k, claim in claims:
    if claim.call.len > 0 and claim.keyCall in staying: result[k] = true


func textRolled*(
  text, cutoff: string; prefixes: openArray[string]
): tuple[text: string, rolled: int] =
  ## Roll each row of log text that counts and can change no more into its prior.
  ##   Row counts as `claimsCounted` reads it, and can change no more as `isHeld` reads it.
  ##   Prior adds tally and key of each such row.
  ##   Drop each row that counts none, and each prior but one.
  ##   Text stays as it is where no line rolls or drops.
  ##   Comment lines of head stay first, prior follows, then each other line that stays, as written.
  let log = text.logText

  # Mark rows that count, as figures read them, then of those, rows that stay.
  var
    seen = (if log.prior.isSome: log.prior.get.keys.toHashSet else: initHashSet[uint64]())
    counted: seq[int]
  for k, claim in log.claims:
    if claim.key.len > 0:
      if claim.key.hashKey in seen: continue
      seen.incl claim.key.hashKey
    counted.add k
  let held = counted.mapIt(log.claims[it]).isHeld(cutoff, prefixes)
  var stays = newSeq[bool](log.claims.len)
  for i, k in counted: stays[k] = held[i]
  result.rolled = held.countIt(not it)
  var
    priors = 0
    is_after_row = false
    is_moved = false  # Whether prior stands after row, so roll writes it at head again.
  for line in text.splitLines:
    let stripped = line.strip
    if stripped.startsWith(OPENING_PRIOR):
      inc priors
      is_moved = is_moved or is_after_row
    elif stripped.startsWith(OPENING_ROW): is_after_row = true
  if result.rolled == 0 and counted.len == log.claims.len and priors <= 1 and not is_moved:
    return (text, 0)

  # Sum tally of each rolled row into tally of prior whose fields, band and doubt agree.
  #   Name key of each rolled row.
  #   Doubt reads each row that counts, as table of base rates reads log (#1191).
  let marked = counted.mapIt(log.claims[it]).talliesMarked
  var
    prior = log.prior.get(Prior())
    tallies = prior.tallies
    by_key: Table[(string, string, string, string, Marker, int, bool), Tally]
    hashes = prior.keys.toHashSet
  for i, k in counted:
    if held[i]: continue
    tallies.add marked[i]
    hashes.incl log.claims[k].key.hashKey
  prior.keys = hashes.toSeq.sorted
  for tally in tallies:
    let key = (tally.model, tally.effort, tally.project, tally.kind, tally.marker, tally.band,
      tally.is_doubted)
    if key in by_key: by_key[key].add tally
    else: by_key[key] = tally
  var keys = by_key.keys.toSeq
  keys.sort
  prior.tallies = keys.mapIt(by_key[it])
  for i, k in counted:
    if held[i]: continue  # Rolled row names its day, since row of no day stays.
    let date = log.claims[k].date
    if prior.date_first.len == 0 or date < prior.date_first: prior.date_first = date
    if date > prior.date_last: prior.date_last = date

  # Write head, one prior, then each line that stays, in order, as `logText` reads them.
  var
    lines: seq[string]
    row = 0
    is_head = true
  for line in text.splitLines:
    let stripped = line.strip
    if stripped.len == 0: continue
    if is_head and stripped[0] != '#':
      if log.prior.isSome or result.rolled > 0: lines.add prior.linePrior
      is_head = false
    if stripped.startsWith(OPENING_PRIOR): continue
    if stripped[0] == '#':
      lines.add line
      continue
    if stays[row]: lines.add line
    inc row
  result.text = lines.join("\n") & "\n"


proc dateCutoff*(claims: openArray[Claim]): string =
  ## Find first day of month that holds day `DAYS_OPEN` before latest day of claims.
  ##   Latest day counts only days that calendar holds (`isDay`).
  ##   E.g. `2026-10-01` for latest day `2026-11-27`.
  ##   Empty where no claim names such day, so parse never meets day that calendar lacks.
  var latest = ""
  for claim in claims:
    if claim.date.isDay and claim.date > latest: latest = claim.date
  if latest.len == 0: return ""
  (latest.parse(FORMAT_DATE, utc()) - initDuration(days = DAYS_OPEN)).format(FORMAT_MONTH) &
      DAY_FIRST


proc rollLog*(
  root, branch: string; prefixes: openArray[string]
): tuple[rolled: int, path: string] =
  ## Roll each row of log of project of branch that can change no more into its prior
  ##     (`textRolled`).
  ##   Roll takes rows before cutoff of its rows (`dateCutoff`), and drops each copy.
  ##   File of each branch joins `claims.txtpb` and goes, whether its rows roll or stay.
  ##   Count rows rolled, with path of `claims.txtpb` of project from root.
  ##   `IOError` for branch outside grammar, and for log that differs from `HEAD`.
  let own = branch.pathLog
  if own.len == 0:
    raise newException(IOError, &"Branch outside grammar owns no log of claims; got `{branch}`.")
  let
    folder = own.folderLog
    paths = pathsLog(root, folder)
  result.path = folder / FILE_LOG
  if paths.len == 0: return
  let differing = fieldsGit(root, @["status", "--porcelain", "-z", "--"] & paths)
  if differing.len > 0:
    raise newException(IOError, "Log differs from `HEAD`, so no commit holds each row that roll " &
      &"takes; commit it first; got `{differing[0]}`.")

  # Write joined log first, so stop between two steps leaves copy of row and loses none.
  #   Where roll makes `claims.txtpb`, file of branch stays with its head alone.
  #     Git reads folder that goes as one starts as rename of folder.
  #     So new file that other branch adds there would conflict.
  let
    text = textProject(root, folder)
    (written, rolled) = textRolled(text, text.claimsLog.dateCutoff, prefixes)
  if paths != @[result.path] or written != text: writeFile(root / result.path, written)
  for path in paths:
    if path != result.path: removeFile(root / path)
  if result.path notin paths: writeFile(root / own, HEADER_LOG)
  result.rolled = rolled


func checkCap*(folder: string; count: int): seq[Finding] =
  ## Report log of claims of project at folder past `ROWS_LOG` rows (`D3 a` of #1049).
  ##   Count holds rows of each of its files, and finding stands at `claims.txtpb`, which roll
  ##       writes.
  if count > ROWS_LOG:
    result.add finding(
      folder / FILE_LOG,
      0,
      Check.LengthLog,
      "Log of claims over " & $ROWS_LOG & " rows (#1049); got `" & $count & "`.",
      expected = some("at most " & $ROWS_LOG),
      help = "roll it on branch of its project: `nim r koch roll`",
    )


func checkFormLog*(path, source: string): seq[Finding] =
  ## Report file of log of claims that reader of figures and start refuses (`logText`), at its path.
  ##   So merge that joins two rolls fails branch that makes it, and never tree that reads it later.
  try: discard source.logText
  except ValueError as error:
    result.add finding(
      path,
      0,
      Check.FormLog,
      "Log of claims reads no way (#1049); got `" & error.msg & "`.",
      help = "fix line it names; where merge joined two rolls, revert one, merge, and " &
        "roll again",
    )
