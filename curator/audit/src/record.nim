## Enforce record body shape (provenance guide, "Prune, never narrate"; Article VIII.6).
##   Body is read as `#` heading lines with fenced code blanked first.
##   Body is held to what guide states:
##     No section is headed by date.
##     `## Open questions` is last section.
##     No heading appears twice.
##     Headings are ATX, since every reader here sees `#` lines only.
##       Underlined title is invisible to all of them.
##   Length: record over `LINES_RECORD`, or `##` section over `LINES_SECTION`, is finding.
##     Finding asks for prune to log (provenance guide, "Prune, never narrate").
##     Section catches narration that whole-file ceiling misses.
##       One long section hides inside short record.
##     Header may carry `Pruned` row naming commit before last prune.
##       Its form is checked here.
##       Its existence is checked by koch against file's own log, since git is outside pure check.
##
##   Count: number before `files`, `suites`, `checks` or `tests` in prose is finding.
##     Count goes stale by next commit, and nothing reads it again (provenance guide).
##     Fenced code and code spans are skipped, so command and its output may quote count.
##
##   Cost: rules are line forms, never Markdown parse.
##     Heading inside HTML comment counts, and front matter is not skipped.
##     Governed record carries neither.
##   Cost: count spelled in words passes; reading holds it.

{.experimental: "strictFuncs".}

import std/[options, strutils, tables]
import ./[findings, markdown, provenance]


const  #  Bound size of record, and spell headings and words that rules on it read.
  LINES_SECTION* = 200
    ## Bound lines one `##` section may hold before prune to log is asked.
    ##   Record's own ceiling is crude: it punishes wide project and lets narrow one narrate
    ##       freely.
    ##     Measured over 93 sections of five records, median is 34 lines and p90 is 137.
    ##     Longest is 505, and holds 39% of its record.
    ##     Section is where narration collects, so section is where it is caught.
    ##   200 rather than 150: measured then, 150 flagged three sections of three projects.
    ##     200 flagged one, and both flagged same narration.
  LINES_RECORD* = 10000
    ## Bound lines record may hold before prune to log is asked.
    ##   `LINES_SECTION` is instrument that reads narration. This is only backstop.
    ##     Backstop that fires on ordinary work reports growth rather than narration.
    ##   10,000 is Architect's choice (`D1 a` of #1467).
    ##     At 5,000, records of `curator/audit` and `pga_visualiser` stood exactly at ceiling.
    ##     So every addition there had to prune first, and few cuts left lost no evidence.
    ##     Record of `curator/audit` grew 64 lines per day, 2026-10-20 to 2026-11-26 (git log).
    ##       Expected, never measured: at that rate, 10,000 lasts about 80 days.
    ##   Cost: whole-file prune is asked later.
    ##     So long record may grow further before anyone prunes it.
    ##     Section ceiling still catches narration inside it.
  COUNTED* = ["checks", "files", "suites", "tests"]
    ## List plurals whose number in prose is count that goes stale (provenance guide).
  OPEN_QUESTIONS* = "## Open questions"
    ## Spell heading of section that must come last; matched without case.
  PRUNED* = "Pruned"
    ## Name optional header row naming commit before last prune, 7 to 40 hex digits.


func isDated*(s: string): bool =
  ## Decide whether `s` holds `YYYY-MM-DD` anywhere, digits bounded by non-digits.
  for i in 0 .. s.len - 10:
    if s[i ..< i + 10].isDateIso and (i == 0 or s[i - 1] notin Digits) and
        (i + 10 == s.len or s[i + 10] notin Digits):
      return true
  false


func isUnderline(line: string): bool =
  ## Decide whether line is setext underline, i.e. only `=` or only `-`.
  let s = line.strip
  s.len > 0 and (s.allCharsInSet({'='}) or s.allCharsInSet({'-'}))


func textHeading(line: string): string =
  ## Read heading's text without its marks.
  line.strip(chars = {'#', ' ', '\t'})


func checkHeadings(path, source: string): seq[Finding] =
  ## Report dated heading, `## Open questions` not last, heading twice, and underlined title.
  let lines = source.fencedOut.splitLines
  var
    seen: seq[string]
    open_at, last_at = 0
  for i, line in lines:
    if line.isLineHeading:
      let text = line.textHeading
      if line.isDated:
        result.add finding(
          path,
          i + 1,
          Check.HeadingsRecord,
          "Section is headed by date; record describes what is and log holds when " &
            "(provenance guide); got `" & line & "`.",
        )
      if text in seen:
        result.add finding(
          path,
          i + 1,
          Check.HeadingsRecord,
          "Heading appears twice; got `" & line & "`.",
        )
      seen.add text
      if line.startsWith("## "):
        last_at = i + 1
        if line.toLowerAscii.startsWith(OPEN_QUESTIONS.toLowerAscii): open_at = i + 1
    elif i + 1 < lines.len and lines[i + 1].isUnderline:
      let s = line.strip
      if s.len > 0 and not s.startsWith("|"):
        let mark = if lines[i + 1].strip[0] == '=': "# " else: "## "
        result.add finding(
          path,
          i + 1,
          Check.HeadingsRecord,
          "Heading is underlined, which no reader here sees.",
          help = "write `" & mark & s & "`",
        )
  if open_at > 0 and open_at != last_at:
    result.add finding(
      path, open_at,
      Check.HeadingsRecord,
      "`## Open questions` must be last section (provenance guide); got section at line `" &
        $last_at & "` after it.",
    )


func checkLength(path, source: string): seq[Finding] =
  ## Report record over `LINES_RECORD`, lines counted as `wc -l` counts them.
  let count = source.count('\n') + (if source.len > 0 and source[^1] != '\n': 1 else: 0)
  if count > LINES_RECORD:
    result.add finding(
      path,
      0,
      Check.LengthRecord,
      "Record over " & $LINES_RECORD & " lines (provenance guide); got `" & $count & "`.",
      expected = some("at most " & $LINES_RECORD),
      help = "prune to log and set `" & PRUNED & "` row",
    )


func checkSections*(path, source: string): seq[Finding] =
  ## Report `##` section over `LINES_SECTION`, since narration collects inside one section.
  let lines = source.fencedOut.splitLines
  # Final newline leaves empty last element; counting it would charge last section one line.
  let body = if lines.len > 0 and lines[^1].len == 0: lines.len - 1 else: lines.len
  var opened: seq[int]
  for i, line in lines:
    if line.startsWith("## "): opened.add i
  for k, start in opened:
    let
      stop = if k + 1 < opened.len: opened[k + 1] else: body
      count = stop - start - 1
    if count > LINES_SECTION:
      result.add finding(
        path,
        start + 1,
        Check.LengthSection,
        "Section over " & $LINES_SECTION & " lines (provenance guide); got `" & $count & "`.",
        expected = some("at most " & $LINES_SECTION),
        help = "prune to log or split it",
      )


func isIdCommit*(s: string): bool =
  ## Decide whether `s` is 7 to 40 lowercase hex digits, as git abbreviates commits.
  s.len in 7 .. 40 and s.allCharsInSet({'0' .. '9', 'a' .. 'f'})


func pruned*(source: string): string =
  ## Read `Pruned` row's value; empty when row is absent.
  let fields = source.fieldsHeader
  if PRUNED in fields: fields[PRUNED] else: ""


func checkRowPruned(path, source: string): seq[Finding] =
  ## Report `Pruned` row whose value is not commit id.
  let value = source.pruned
  if value.len > 0 and not value.isIdCommit:
    result.add finding(
      path,
      0,
      Check.RowPruned,
      "`" & PRUNED & "` must name commit as 7 to 40 hex digits; got `" & value & "`.",
    )


func checkCounts*(path, source: string): seq[Finding] =
  ## Report number written before counted plural in prose, code spans and fences skipped.
  let lines = source.fencedOut.splitLines
  for i, line in lines:
    var
      prose = ""
      is_span = false
    for c in line:
      if c == '`': is_span = not is_span
      elif not is_span: prose.add c
    let words = prose.splitWhitespace
    for k in 0 ..< words.len - 1:
      let next = words[k + 1].strip(chars = {',', '.', ';', ':', ')'})
      if words[k].allCharsInSet({'0' .. '9'}) and next in COUNTED:
        result.add finding(
          path,
          i + 1,
          Check.CountProse,
          "Count is never number in prose (provenance guide); got `" & words[k] & " " & next &
            "`.",
          help = "name command that counts",
        )


func checkRecord*(path, source: string): seq[Finding] =
  ## Run every body-shape check over one record.
  result = checkHeadings(path, source)
  result.add checkCounts(path, source)
  result.add checkLength(path, source)
  result.add checkSections(path, source)
  result.add checkRowPruned(path, source)
