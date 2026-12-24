## Check form of text, and fix form of Nim source (Article X.1, X.2, X.9, VIII.5).
##   Read width each fixer guards.
##   Width: line holds at most `LINE_MAX` visible characters (`width`), not runes or bytes.
##     Character is rune with each mark after it, so `𝐦̂` and `☑️` count one each.
##       Mark is combining mark, variation selector, skin tone or tag (`isMark`).
##       Joiner (U+200D) joins rune after it, and regional indicator joins pair, as emoji does.
##     Every check and fix of width counts so, so they agree on each line.
##       Intended: each comparison with `LINE_MAX` reads `width` or `isWide`, as grep found.
##     Line over width passes only when breaking cannot fix it, i.e. when these all hold:
##       - one whitespace-free token with its indent already exceeds limit;
##       - that token is no longer than `TOKEN_MAX`;
##       - rest of line fits without it.
##     URL has no whitespace to break at; prose always does, and machine output is one run far past
##         `TOKEN_MAX`.
##   Trailing comment takes exactly two spaces before its marker (X.9).
##     Marker is first `#` after code, read on code-only view and on code-and-comments view
##         (`views.nim`).
##       So `#` inside string never trips it.
##     Line holding no code holds no trailing comment.
##       Such line is whole comment, doc comment, or text inside block comment or long string.
##   Exact X.2 (`checkBanners`):
##     - first tier takes exactly three blank lines before, second tier exactly two;
##     - either takes exactly one after;
##     - second tier following its parent at once keeps its own two.
##   These stand outside rule, since X.2 gives no count there:
##     - banner opening file;
##     - run ending file;
##     - banner after banner other than parent and child.
##   Checks of whitespace, line ending, file ending, tab and width read text alone, never Nim
##       (`checkForm`).
##     Line splits on LF only, so CR survives to be read, and line after final newline is none.
##     So checks serve every kind of text, and `curator/audit` runs them on each kind it reads.
##     Fixers here are Nim's.
##
##   Fixers share each check's own predicate, so each rule is written once (Article II.1):
##     - trailing whitespace is cut, CR of CRLF ending among it;
##     - ending becomes exactly one newline;
##     - gap before trailing comment becomes two spaces;
##     - run of blank lines beside banner takes count exact X.2 check reads.
##   Tab and comment fixers are wideners (`reports.nim`).
##     Off held line they write gap or escape that widens line past `LINE_MAX`.
##       Chain wraps line after.
##     On held line, gap or escape that would widen narrow line stays, finding and all.
##       Same holds in their two-argument form.
##   Plain `#` trailing comment on line wider than `LINE_MAX` moves to own line above
##       (`fixCommentsAbove`).
##     It moves at indent of its line, and only where it fits there.
##     Lexer drops `#` comment, so tree stays.
##     Wrapping reads line left behind in next round.
##     Doc `##` and block comment stay.
##       So does line inside token spanning lines, where line above lies inside that token.
##     Doc Nim reads not, after `#` and two spaces, moves from bare section keyword alone
##         (D1 b of #1020).
##       STYLE.md §5 puts it above keyword there.
##       Elsewhere doc position places it.
##   Tab inside one-line string that is neither raw nor long is written `\t`.
##     Escape reads as same byte, so string is unchanged.
##   No fixer:
##     - other tab, since its width is guess, and raw or long string reads `\t` as two characters;
##     - lone CR, which is line break or stray byte;
##     - width, which reflow, wrap or rename each fix;
##     - empty file.
##
##   Cost: mark of other script, as Devanagari vowel sign, counts as character of its own.
##     `isCombining` of `std/unicode` holds combining blocks of Latin and symbols alone.
##   Cost: wide character, as Han or emoji, counts one, though terminal gives it two columns.
##     Architect asked for typed characters, not columns (#1474).
##   Cost: column of aligned trailing comments reads as finding, and fixer sets each to two.
##     Architect's ruling: X.9 asks exactly two, since column breaks on rename.
##       One longer name moves every comment of block, so one-line change rewrites whole column.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, unicode]
import ./[reports, tokens, views]


const  #  Bound width and gaps of line, list marks that width counts apart, and give each help.
  LINE_MAX* = 100  ## Bound widest line allowed, in visible characters (`width`, Article X.1).
  TOKEN_MAX* = 400
    ## Bound longest unbreakable token exemption covers, in visible characters.
    ##   Font and data URLs run to few hundred characters.
    ##   Minified markup runs to thousands, and belongs under `build/`, never committed.
  GAP_COMMENT* = 2  ## Count spaces before trailing comment's marker (Article X.9).
  HELP_WIDTH = "break the line by hand, or put a block of fixed shape between `#!fix off` " &
    "and `#!fix on`"
    ## Tell what reader does about line too wide for any break to fix.
  LUT_HELP_BY_ENDING = [
    "give the file its text, or remove the file",
    "end the file with one newline",
    "remove each blank line at the end of the file",
  ]
    ## Tell what reader does about file that is empty, lacks final newline, or ends with blank line.
  HELP_CR = "end the line with LF alone"  ## Tell what reader does about line ending in CR.
  HELP_TAB = "write spaces in place of the tab"  ## Tell what reader does about tab.
  HELP_WHITESPACE = "remove the whitespace at the end of the line"
    ## Tell what reader does about line ending in whitespace.
  HELP_GAP = "put two spaces before the `#` of the comment"
    ## Tell what reader does about trailing comment off its gap.
  HELP_ABOVE = "move the comment to its own line above"
    ## Tell what reader does about trailing comment that widens its line.
  LUT_WORD_BY_COUNT = ["no", "one", "two", "three"]
    ## Give word of each count of blank lines banner takes, as help of banner spells it.
  WHITESPACE_TRAILING = {' ', '\t', '\r'}
    ## List characters line never ends with (VIII.5); CR among them, so CRLF ending is one.
  LUT_BLANKS_BY_TIER: array[1 .. 2, int] = [3, 2]
    ## Count blank lines banner of each tier takes before it (X.2).
  BLANKS_AFTER_BANNER = 1  ## Count blank lines either banner takes after it (X.2).
  QUOTE_LONG = "\"\"\""  ## Bound long string, which reads backslash as itself.
  RANGES_MARK = [0xFE00..0xFE0F, 0x1F3FB..0x1F3FF, 0xE0020..0xE007F, 0xE0100..0xE01EF]
    ## List code points of marks `isCombining` misses: variation selectors, skin tones, tags.
  JOINER = 0x200D  ## Join rune after it to character before it, as emoji sequence does.
  INDICATORS_REGIONAL = 0x1F1E6..0x1F1FF  ## Spell flag, pair of them one character.
  KEYWORDS_SECTION = ["const", "let", "type", "var"]
    ## List keywords that, alone on line, open section, whose doc too long for that line
    ##     stands above.


type  #  Define gap before trailing comment, and run of blank lines beside banner.
  Gap = object
    ## Define space before one trailing comment: line, marker index, spaces before marker.
    line: int  ## Locate gap by zero-based line in source split on newline.
    at: int  ## Locate marker by index, i.e. first `#` after code.
    spaces: int  ## Count spaces between last code character and marker.

  RunBlank = object  ## Define run of blank lines beside banner whose count X.2 reads otherwise.
    first: int  ## Locate zero-based line run opens on, i.e. line after one above it.
    count: int  ## Count blank lines run holds.
    wanted: int  ## Count blank lines X.2 asks.
    banner: int  ## Locate banner run stands beside by zero-based line.
    tier: int  ## Give tier of that banner.
    is_before: bool  ## Tell whether run stands before banner, else after it.


func tierOfBanner(line: string): int =
  ## Read tier of section banner alone on line: 1 for `#[ Title ]#`, 2 for `#[[ Title ]]#`.
  ##   Zero for any other line.
  if line.len > 8 and line.startsWith("#[[ ") and line.endsWith(" ]]#"): 2
  elif line.len > 6 and line.startsWith("#[ ") and line.endsWith(" ]#"): 1
  else: 0


func isMark(r: Rune): bool =
  ## Decide whether rune is mark, which joins character before it (`RANGES_MARK`).
  r.isCombining or RANGES_MARK.anyIt(int(r) in it)


iterator startsVisible(text: string): int =
  ## Yield byte offset each visible character of text opens at.
  ##   Mark (`isMark`), joiner and rune after joiner open none.
  ##   Second regional indicator of pair opens none, so flag is one character.
  ##   Mark opening text opens none, so width of text is sum of widths of its pieces.
##     Sum holds where no cut falls after joiner or inside pair of regional indicators.
  var
    i = 0
    is_joining = false  # Joiner stands before rune.
    is_paired = false  # Regional indicator before rune waits for its pair.
  while i < text.len:
    let first = i
    var r: Rune
    fastRuneAt(text, i, r, true)
    let
      code = int(r)
      is_indicator = code in INDICATORS_REGIONAL
      is_joined = is_joining or code == JOINER or r.isMark or (is_indicator and is_paired)
    is_joining = code == JOINER
    is_paired = is_indicator and not is_paired
    if not is_joined: yield first


func width*(text: string): int =
  ## Count visible characters of text (`startsVisible`), i.e. width Article X.1 bounds.
  for _ in text.startsVisible: inc result


func offsetVisible(text: string, count: int): int =
  ## Locate byte where visible character `count` of text opens, zero-based; text length past last.
  var k = 0
  for first in text.startsVisible:
    if k == count: return first
    inc k
  text.len


func isUnbreakable*(line: string): bool =
  ## Decide whether line exceeds limit only through one whitespace-free token, e.g. URL.
  ##   True when no reflow helps, i.e. when these all hold:
  ##     - longest token with indent overruns limit;
  ##     - token is within `TOKEN_MAX`;
  ##     - rest of line fits once that token is removed.
  let indent = line.len - line.strip(trailing = false).len
  var longest = 0
  for token in strutils.splitWhitespace(line):
    longest = max(longest, token.width)
  longest + indent > LINE_MAX and longest <= TOKEN_MAX and line.width - longest <= LINE_MAX


func isWide*(line: string): bool =
  ## Decide whether width check reports line: over `LINE_MAX` visible characters, and breakable.
  line.width > LINE_MAX and not line.isUnbreakable


func isEndedInWhitespace(line: string): bool =
  ## Decide whether line ends with space, tab or CR (VIII.5).
  line.len > 0 and line[^1] in WHITESPACE_TRAILING


func checkForm*(path, source: string): seq[Report] =
  ## Report text that breaks form (X.1, VIII.5).
  ##   Form breaks are empty file, ending other than one newline, CR, tab and trailing whitespace.
  ##   Width break can fix breaks form too.
  if source.len == 0:
    return @[initReport(path, 0, Rule.FileEnding, "File is empty.", help = LUT_HELP_BY_ENDING[0])]
  if not source.endsWith("\n"):
    result.add initReport(
      path, 0, Rule.FileEnding, "File lacks final newline.", help = LUT_HELP_BY_ENDING[1]
    )
  elif source.endsWith("\n\n"):
    result.add initReport(
      path, 0, Rule.FileEnding, "File ends with blank line.", help = LUT_HELP_BY_ENDING[2]
    )

  # Split on LF only so CR survives for detection; drop phantom line after final newline.
  var lines = source.split('\n')
  if source.endsWith("\n"): lines.setLen(lines.len - 1)
  for i, line in lines:
    if '\r' in line:
      let (column, span) = line.placed(line.find('\r'), line.len)
      result.add initReport(
        path,
        i + 1,
        Rule.LineEnding,
        "Line ends with CR; got CRLF.",
        expected = some("LF"),
        help = HELP_CR,
        column = column,
        span = span,
      )
    if '\t' in line:
      let
        at = line.find('\t')
        (column, span) = line.placed(at, at + 1)
      result.add initReport(
        path, i + 1, Rule.Tab, "Line holds tab.", help = HELP_TAB, column = column, span = span
      )
    if line.isEndedInWhitespace:
      let
        kept = line.strip(leading = false, chars = WHITESPACE_TRAILING).len
        (column, span) = line.placed(kept, line.len)
      result.add initReport(
        path,
        i + 1,
        Rule.WhitespaceTrailing,
        "Line ends with whitespace.",
        help = HELP_WHITESPACE,
        column = column,
        span = span,
      )
    if line.isWide:
      let (column, span) = line.placed(line.offsetVisible(LINE_MAX), line.len)
      result.add initReport(
        path,
        i + 1,
        Rule.LineWidth,
        "Line exceeds " & $LINE_MAX & " characters; got `" & $line.width & "`.",
        expected = some("at most " & $LINE_MAX),
        help = HELP_WIDTH,
        column = column,
        span = span,
      )


func gaps(source: string): seq[Gap] =
  ## Find each trailing comment of Nim source, with spaces before its marker.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    kept = source.codeAndComments.split('\n')
  for i, line in lines:
    let ending = code[i].strip(leading = false).len
    if ending == 0: continue
    let at = kept[i].find('#', ending)
    if at < 0: continue
    var spaces = 0
    while line[at - spaces - 1] == ' ': inc spaces
    result.add Gap(line: i, at: at, spaces: spaces)


func checkComments*(path, source: string): seq[Report] =
  ## Report trailing comment without exactly two spaces before its marker (X.9).
  ##   Named by its suite alone until `checkForm` calls it; header says why.
  let lines = source.split('\n')
  for gap in source.gaps:
    if gap.spaces == GAP_COMMENT: continue
    let (column, span) = lines[gap.line].placed(gap.at - gap.spaces, gap.at)
    result.add initReport(
      path,
      gap.line + 1,
      Rule.CommentTrailing,
      "Trailing comment takes two spaces before its marker; got `" & $gap.spaces & "`.",
      expected = some($GAP_COMMENT),
      help = HELP_GAP,
      column = column,
      span = span,
    )


func commentsLifted(source: string): seq[Gap] =
  ## Find each plain `#` trailing comment of wide line whose comment fits own line above.
  ##   Own line above takes indent of its line.
  ##   Line inside or closing token spanning lines has no line above to take.
  ##   Doc Nim reads not moves from bare section keyword alone, since doc position places it
  ##       elsewhere.
  let lines = source.split('\n')
  var spanned = newSeq[bool](lines.len)
  for t in source.tokens:
    for line in t.line + 1 .. t.lineLast(source): spanned[line] = true
  for gap in source.gaps:
    let
      line = lines[gap.line]
      comment = line[gap.at .. ^1]
    if not line.isWide or spanned[gap.line] or comment.startsWith("##") or
        comment.startsWith("#["):
      continue
    if comment.isUnread and line[0 ..< gap.at].strip notin KEYWORDS_SECTION: continue
    if (' '.repeat(line.indentWidth) & comment).isWide: continue
    result.add gap


func checkCommentsAbove*(path, source: string): seq[Report] =
  ## Report plain `#` trailing comment that widens its line past `LINE_MAX` and fits above it.
  let lines = source.split('\n')
  for gap in source.commentsLifted:
    let (column, span) = lines[gap.line].placed(gap.at, lines[gap.line].len)
    result.add initReport(
      path,
      gap.line + 1,
      Rule.CommentAbove,
      "Trailing comment widening line past `" & $LINE_MAX & "` takes own line above; got `" &
          $lines[gap.line].width & "` characters.",
      help = HELP_ABOVE,
      column = column,
      span = span,
    )


func fixCommentsAbove*(path, source: string): Fix =
  ## Move each comment check reports to own line above, last first; both lines trace to its line.
  let found = source.commentsLifted
  var
    lines = source.split('\n')
    origin = toSeq(1 .. lines.len)
  for gap in found.reversed:
    let
      line = lines[gap.line]
      lifted = @[' '.repeat(line.indentWidth) & line[gap.at .. ^1], line[0 ..< gap.at - gap.spaces]]
    lines = lines[0 ..< gap.line] & lifted & lines[gap.line + 1 .. ^1]
    origin = origin[0 ..< gap.line] & origin[gap.line].repeat(2) & origin[gap.line + 1 .. ^1]
  result.source = lines.join("\n")
  for gap in found: result.fixed.add initReport(path, gap.line + 1, Rule.CommentAbove)
  if found.len > 0: result.origin = origin


func fixWhitespace(path, source: string): Fix =
  ## Cut whitespace each line ends with, CR of CRLF ending included.
  ##   Line whose end stands inside long string stays, as cut would change value of string.
  ##     Its finding stays for hand.
  var
    lines = source.split('\n')
    is_inside = newSeq[bool](lines.len)  # End of line stands inside long string.
  for t in source.tokens:
    if t.kind == KindToken.Text:
      for line in t.line ..< t.lineLast(source): is_inside[line] = true
  for i, line in lines.mpairs:
    if is_inside[i] or not line.isEndedInWhitespace: continue
    line = line.strip(leading = false, chars = WHITESPACE_TRAILING)
    result.fixed.add initReport(path, i + 1, Rule.WhitespaceTrailing)
  result.source = lines.join("\n")


func fixEnding(path, source: string): Fix =
  ## End non-empty source with exactly one newline; empty source has no one fix.
  result.source = source
  if source.len == 0 or (source.endsWith("\n") and not source.endsWith("\n\n")): return
  result.source = source.strip(leading = false, chars = {'\n'}) & "\n"
  result.fixed.add initReport(path, 0, Rule.FileEnding)


func tabsInStrings(source: string): seq[int] =
  ## Find byte offset of each tab inside one-line string that is neither raw nor long.
  ##   Raw string, i.e. one glued after identifier (`r"…"`, `fmt"…"`), reads backslash as itself.
  for t in source.tokens:
    if t.kind != KindToken.Text or t.lineLast(source) != t.line: continue
    if source.continuesWith(QUOTE_LONG, t.first): continue
    if t.first > 0 and source[t.first - 1] in CHARS_NAME: continue
    for k in t.first ..< t.after:
      if source[k] == '\t': result.add k


func fixTabs(path, source: string; held: Held): Fix =
  ## Write each tab `tabsInStrings` finds as `\t`, last first, unless held line would be wide.
  let
    tabs = source.tabsInStrings
    starts = source.lineStarts
  var lines = source.split('\n')
  for line in 0 ..< lines.len:
    let
      first = starts[line]
      after = first + lines[line].len
      found = tabs.filterIt(it >= first and it < after)
    if found.len == 0: continue
    var shaped = lines[line]
    for k in found.reversed: shaped = shaped[0 ..< k - first] & "\\t" & shaped[k - first + 1 .. ^1]
    if held.isHeld(line + 1) and shaped.isWide and not lines[line].isWide: continue
    lines[line] = shaped
    result.fixed.add initReport(path, line + 1, Rule.TabInString)
  result.source = lines.join("\n")


func fixComments*(path, source: string; held: Held): Fix =
  ## Set two spaces before each trailing comment's marker, unless held line would then be wide.
  var lines = source.split('\n')
  for gap in source.gaps:
    if gap.spaces == GAP_COMMENT: continue
    let
      line = lines[gap.line]
      spaced = line[0 ..< gap.at - gap.spaces] & ' '.repeat(GAP_COMMENT) & line[gap.at .. ^1]
    if held.isHeld(gap.line + 1) and spaced.isWide and not line.isWide: continue
    lines[gap.line] = spaced
    result.fixed.add initReport(path, gap.line + 1, Rule.CommentTrailing)
  result.source = lines.join("\n")


func runsBlank(source: string): seq[RunBlank] =
  ## Find each run of blank lines beside banner whose count breaks X.2.
  ##   Run stands between two lines of text.
  ##   Banner after banner other than parent and child gets no count from X.2.
  ##   Line that opens inside token, as long string or block comment, is text of it.
  ##     So it is no banner there, and no blank line.
  let lines = source.split('\n')
  var is_inside = newSeq[bool](lines.len)
  for t in source.tokens:
    for line in t.line + 1 .. t.lineLast(source): is_inside[line] = true
  var
    above = -1
    upper = 0  # Tier of line above.
  for i, line in lines:
    if line.len == 0 and not is_inside[i]: continue
    let lower = if is_inside[i]: 0 else: line.tierOfBanner
    if above >= 0:
      var run = RunBlank(first: above + 1, count: i - above - 1, wanted: -1)
      if lower > 0 and (upper == 0 or (upper == 1 and lower == 2)):
        run.wanted = LUT_BLANKS_BY_TIER[lower]
        run.banner = i
        run.tier = lower
        run.is_before = true
      elif upper > 0 and lower == 0:
        run.wanted = BLANKS_AFTER_BANNER
        run.banner = above
        run.tier = upper
      if run.wanted >= 0 and run.count != run.wanted: result.add run
    above = i
    upper = lower


func checkBanners*(path, source: string): seq[Report] =
  ## Report blank lines beside banner other than X.2 asks.
  ##   X.2 asks three before first tier, two before second, one after either.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  let runs = source.runsBlank
  for run in runs:
    let message =
      if not run.is_before: "Banner takes one blank line after it"
      elif run.tier == 1: "First-tier banner takes three blank lines before it"
      else: "Second-tier banner takes two blank lines before it"
    let side =
      if run.is_before: " blank lines before the banner" else: " blank line after the banner"
    result.add initReport(
      path,
      run.banner + 1,
      Rule.SpacingBanner,
      message & "; got `" & $run.count & "`.",
      expected = some($run.wanted),
      help = "put " & LUT_WORD_BY_COUNT[run.wanted] & side,
    )


func fixBanners(path, source: string): Fix =
  ## Set each run of blank lines check reports to count X.2 asks, last run first.
  var
    lines = source.split('\n')
    origin = toSeq(1 .. lines.len)
  let runs = source.runsBlank
  for run in runs.reversed:
    let
      after = run.first + run.count
      kept = origin[run.first ..< run.first + min(run.count, run.wanted)]
      inserted = newSeq[int](run.wanted - kept.len)
    lines = lines[0 ..< run.first] & newSeq[string](run.wanted) & lines[after .. ^1]
    origin = origin[0 ..< run.first] & kept & inserted & origin[after .. ^1]
  result.source = lines.join("\n")
  for run in runs: result.fixed.add initReport(path, run.banner + 1, Rule.SpacingBanner)
  if runs.len > 0: result.origin = origin


const STEPS_FORM*: array[5, Step] = [
  guarded(fixWhitespace),
  guarded(fixEnding),
  widening(fixTabs),
  widening(fixComments),
  guarded(fixBanners),
]
  ## Form fixers of Nim source in order they run: line ends and ending first.
  ##   So later fixers read clean line ends, which tab, comment and banner fixers each read.
