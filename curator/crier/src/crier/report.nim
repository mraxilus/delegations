## Render finding of any tool in one of two forms (STYLE.md §3).
##   Terminal form is for reader at terminal, and line form for pipe or log.
##   Finding holds only parts its check knows (ruling D3 of #1002, option `a`).
##     Location runs path, line and column, each only behind part before it.
##   Terminal form shows source line only where finding holds line and its text.
##     It shows marker only where finding holds column too.
##   Terminal form, block by block where held:
##     Location and rule.
##     Summary.
##     Source line under gutter of its number, then marker under its span.
##     `actual` and `expect` in two columns.
##     `help:` line.
##   Blank line stands between two blocks, and between two findings.
##   Line form: `path:line:column: rule: actual="…" expect="…" message="…" identity="…" help="…"`.
##     Each value is quoted and escaped.
##       So finding takes one line and each value parses back by its key.
##     Help stands last, so hook and log keep remedy each finding gives (ruling 7197275206 of
##         #1002).
##   Each finding takes one group, by who acts on it (#1127):
##     `auto`, which run of tool fixes.
##     `manual`, which person fixes, as its rule has no fix or its fix is refused there.
##     `note`, which asks no fix: fence, debug output, or check that could not run.
##   Note prints in both forms, with `note` after its rule, where D2 of #1002 gave `warning`.
##     Mark names group, so reader of either form sees no fix is asked.
##   Location is bold in default color of terminal, as summary is, and label `help` keeps cyan.
##     So label `help` differs from each other part, and location differs from rule.
##   Run in terminal form (`renderRows`, `renderTally`):
##     Findings of `auto` join into one row for each file and rule.
##     Path prints once for each file.
##     List of lines wraps under its column and is never cut.
##       So reader reads each line of each row.
##     Count reads `fixed` after run that writes fixes.
##     Table by rule and group, then one sentence, close run.
##       So reader sees size of what is left.
##     Sentence leaves out each group that holds none.
##     Sentence counts each file fixers do not settle.
##       Unsettled file is no finding, since fault is tool's, but fails run.
##   Run in line form closes on that sentence alone, with no table (`renderSentence`, ruling D2
##       of #1139).
##     So tool reading last line reads each group, and each file left unsettled.
##   Rewrite is no finding of line form, so its caller keeps its one line there.
##   Renderer stays pure, as each named routine is `func` under `strictFuncs`.
##     Caller reads terminal, flag, `NO_COLOR` and `TERM`, and passes what they say (`formOutput`,
##         `isColored`).
##     Caller does so, as color shows in terminal form on terminal alone.
##   Column and span count runes, as width of line counts them (`form.nim` of knoller).
##   Control character of ASCII in source line prints as its picture, one rune wide.
##     So marker stays under its rune.
##   Source line past `WIDTH_SOURCE` runes shows window around span, each cut edge marked `…`.
##     It does so since finding of width names line of hundreds of runes, and terminal wraps it.
##   Terminal form quotes these values, as line form does, so each stays visible (Article IV.4):
##     Value that is empty.
##     Value whose edge or control character would hide in column.
##   Five needs of ricysoho take optional part, in same style (ruling of 2026-11-30 on #1016).
##     Finding holding none prints core blocks alone.
##     Catalog of messages waits on second tool needing it (ruling D3 b of #1016).
##       Caller picks language and gives words as text, as ricysoho does.
##     Other span of line (`spans_secondary`) prints broken marker `┄` under its span, dim.
##       Primary is drawn over that marker.
##       Label of other span prints dim on line of its own, at its column, in order given.
##       Line form shows no marker, so no other span either.
##     Primary span takes label too (`label`), first of labels and in color of its marker.
##       So each span holds label, as ruling gives.
##       Empty label prints none, as ruling draws primary.
##     Incomplete, finding not finished yet, takes its name after rule in both forms, as note does.
##       Incomplete finding takes soft block too, yellow where wrong finding takes red.
##       Incomplete finding asks no fix yet, so table and sentence count it under `note`.
##     Expect may sum up items (`expected_items`), as rule sums up word classes.
##       Terminal form prints count of items after expect, dim, with noun in its number (`Noun`),
##           as `bridi-tail (43 word classes)`.
##       Terminal form lists items under value of expect where verbose.
##       Line form keeps summary.
##     Source that is no file takes its name (`source_name`).
##       Location prints that name in angle brackets, as `<live text>`, line and column after it,
##           as after path.
##       Sentence counts such source as no file.
##     Identity tells findings apart (`identity`), as hash caller gives.
##       Line form prints it after message, terminal form shows none, and short text leaves it out.
##
##   Cost: wide glyph, as of East Asian text or emoji, shifts marker right of its span.
##     It does so since marker counts each rune as one column.
##   Cost: other span lies on line of finding alone, so sentence opened on earlier line marks no
##       opening.
##   Cost: window keeps primary, so other span cuts at its edge, or shows none past it.
##   Cost: noun of items holds two numbers, as English counts them.
##     Language of more numbers waits on catalog of messages, so on second tool needing it.
##     Line form drops items, so pipe reads summary alone.
##   Cost: renderer adds angle brackets, so name given in them prints in two pairs.
##   Cost: path wins where finding names both, so name of source then shows nowhere.
##   Cost: path and rule print bare in line form, so path holding `: ` reads ambiguously there.
##     Each control character of ASCII in them still takes escape, so finding keeps one line.
##   Cost: summary is bold too, so location and summary differ by place alone.
##   Cost: each tool hashes its own parts, so two tools can form identity in two ways.
##     Only ricysoho holds part and offset now, so helper of crier would serve one tool.
##   Cost: table names group `auto` after run that fixes too, where row and sentence read `fixed`.
##     Table does so since its column names group.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, tables, unicode]


type  #  Define finding as renderer takes it, and forms that it prints in.
  Form* {.pure.} = enum  ## Define form finding prints in (STYLE.md §3).
    Terminal  ## Print blocks over several lines, for reader at terminal; colored where caller asks.
    Line  ## Print one line, for pipe or log, each value quoted.

  GroupNotice* {.pure.} = enum
    ## Define who acts on finding: person, run of tool, none, or none yet; first is default of
    ##   `Notice`.
    Manual = "manual"  ## Mark finding person fixes: rule has no fix, or its fix is refused there.
    Auto = "auto"  ## Mark finding run of tool fixes.
    Note = "note"  ## Mark finding asking no fix: fence, debug output, or check that could not run.
    Incomplete = "incomplete"
      ## Mark finding not finished yet, in place of wrong.
      ##   More text can complete it, so it asks no fix yet, and table counts it under `note`.

  Notice* = object  ## Define finding as renderer reads it, with each part its check holds.
    path*: string  ## Locate file by path, `/` separated; empty where finding names no file.
    source_name*: string
      ## Name source that is no file, as `live text`.
      ##   Location prints that name in angle brackets where finding names no path.
      ##   Empty where finding names none.
    line*: Natural  ## Locate finding by one-based line; `0` where finding names none.
    column*: Natural  ## Locate finding by one-based column, in runes; `0` where finding names none.
    span*: Natural  ## Count runes marker underlines from column; one where `0`.
    label*: string  ## Name what primary span holds, as `found cu`; empty where it names nothing.
    spans_secondary*: seq[Span]  ## Mark each span of its line beside primary, in order given.
    rule*: string  ## Name rule broken by id, as `name-cut`, or `koch.line-width` of check of koch.
    summary*: string  ## State in lowercase what breaks rule.
    actual*: Option[string]  ## Show value in source, empty one too; none where finding names none.
    expected*: Option[string]  ## Show value rule asks for; none where finding names none.
    expected_items*: seq[string]  ## List each item `expected` sums up; empty where it sums none.
    expected_noun*: Noun  ## Name items of `expected` after their count; count alone where empty.
    help*: string  ## Tell what reader does about finding; empty where it gives none.
    source*: Option[string]  ## Quote text of line finding names; none where caller read none.
    group*: GroupNotice  ## Name who acts on finding; `note` and `incomplete` follow rule, as mark.
    identity*: string
      ## Tell findings apart, as hash caller gives.
      ##   So log drops duplicate and page keeps card in place.
      ##   Empty where caller gives none.

  Span* = object  ## Define span of line of finding beside primary one, as where sentence opened.
    column*: Natural  ## Locate span by one-based column, in runes; `0` where it names none.
    span*: Natural  ## Count runes marker underlines from column; one where `0`.
    label*: string  ## Name what span holds, as `opened`; empty where it names nothing.

  Noun* = object  ## Define noun in each number, so count of one and of several each reads right.
    singular*: string  ## Spell noun after count of one, as `word class`.
    plural*: string  ## Spell noun after each other count, as `word classes`.

  Row = object  ## Define findings of group `auto` of one rule in one file, as row shows them.
    path: string  ## Locate file by path, or source that is no file by its name (`origin`).
    rule: string  ## Name rule by id.
    first: int  ## Order rows of file by least line of findings; `0` where one names whole file.
    lines: seq[int]  ## List each line findings name, sorted, once each; whole file names none.
    count: int  ## Count findings row joins, two of one line among them.


const  #  Set color, mark and width of each part that renderer prints.
  COLOR_LOCATION = "\e[1m"  ## Show location, and path and lines of row, bold in default color.
  COLOR_RULE = "\e[2m"  ## Tint rule dim.
  COLOR_SUMMARY = "\e[1m"  ## Show summary bold.
  COLOR_GUTTER = "\e[34m"  ## Tint number of source line and its bar blue.
  COLOR_ACTUAL = "\e[31m"  ## Tint value source holds and its span in source line red.
  COLOR_MARKER = "\e[1;31m"  ## Tint marker and label `actual` bold red.
  COLOR_EXPECTED = "\e[32m"  ## Tint value rule asks for green.
  COLOR_LABEL_EXPECTED = "\e[1;32m"  ## Tint label `expect` bold green.
  COLOR_HELP = "\e[1;36m"  ## Tint label `help` bold cyan.
  COLOR_NOTE = "\e[1;33m"  ## Tint mark of note, and of incomplete, bold yellow.
  COLOR_SOFT = "\e[33m"
    ## Tint span, marker and `actual` of incomplete yellow, where wrong finding takes red, so its
    ##   block reads soft.
  COLOR_TOTAL = "\e[1m"  ## Show total row of table, and count of closing sentence, bold.
  COLOR_RESET = "\e[0m"  ## Reset each color.
  WIDTH_GUTTER = 4  ## Count runes gutter gives number of source line at least, right-aligned.
  WIDTH_TERMINAL = 80  ## Count columns of terminal at its usual width, past which it wraps line.
  WIDTH_SOURCE = WIDTH_TERMINAL
    ## Bound runes of source line terminal form shows at most.
    ##   Cost: gutter stands before them, so line of full width wraps in such terminal.
  WIDTH_BEFORE = WIDTH_SOURCE div 4
    ## Count runes window shows before span, where line runs on past window.
    ##   Reader finds place by words before span, and span with its label takes rest.
  MARK_CUT = "…"  ## Mark edge where window cuts source line.
  GLYPH_PRIMARY = "─"  ## Draw marker of primary span.
  GLYPH_SECONDARY = "┄"  ## Draw marker of each other span, broken, so it reads apart from primary.
  WIDTH_ITEMS = WIDTH_TERMINAL  ## Bound runes of each line listing items, indent included.
  INDENT_ITEMS = ' '.repeat("  expect  ".len)  ## Pad each line listing items under its value.
  WIDTH_LINES = 22
    ## Bound runes list of lines of row takes at most before it wraps.
    ##   List wraps as mock of PGA library ruled on #1127 wraps it.
    ##   Row of path of 20 runes, rule of 23 runes and count of two digits stays within 80 runes.
  INDENT_LINES = "  "  ## Pad each line list of row wraps onto, under its `:`.
  MARK_EMPTY = "·"  ## Mark cell of table that holds no finding.
  RULE_TABLE = "─"  ## Draw rule under rows of table, above its total.
  WORD_TOTAL = "total"  ## Name total row of table.
  WORD_FIXED = "fixed"  ## Name group `auto` after run that writes its fixes.
  GROUPS_MARKED = {GroupNotice.Note, GroupNotice.Incomplete}
    ## Name each group whose name follows rule in both forms, as asking no fix.
  GROUPS_TABLE = [GroupNotice.Auto, GroupNotice.Manual, GroupNotice.Note]
    ## Order columns of table by who acts: run of tool, person, none.
  PICTURE_DELETE = "␡"  ## Show delete, `\x7F`, as control picture.



#[ Values ]#

func painted(text, color: string, is_colored: bool): string =
  ## Wrap text in color and its reset where colored and not empty; text alone elsewhere.
  if is_colored and text.len > 0: color & text & COLOR_RESET else: text


func isControl(c: char): bool =
  ## Decide whether byte is control character of ASCII, delete included.
  c < ' ' or c == '\x7F'


func escaped(c: char): string =
  ## Spell control character of ASCII as line form escapes it, as `\x1B`; other byte as written.
  case c
  of '\n': "\\n"
  of '\r': "\\r"
  of '\t': "\\t"
  elif c.isControl: "\\x" & c.ord.toHex(2)
  else: $c


func escaped(text: string): string =
  ## Escape each control character of text, as line form prints bare part.
  ##   So path, name of source and rule keep finding on one line.
  for c in text: result.add c.escaped


func quoted*(value: string): string =
  ## Quote value as line form quotes it.
  ##   `"` goes around value, with `\`, `"` and each control character of ASCII escaped.
  ##     So value spans one line and parses back.
  ##   Text beyond ASCII stays as written.
  result = "\""
  for c in value:
    case c
    of '\\': result.add "\\\\"
    of '"': result.add "\\\""
    else: result.add c.escaped
  result.add '"'


func shown(value: string): string =
  ## Print value as terminal form shows it: bare, or quoted where empty.
  ##   Value is quoted too where blank edge or control character of ASCII would hide it.
  let is_hidden = value.len == 0 or value[0] in Whitespace or value[^1] in Whitespace or
    value.anyIt(it.isControl)
  if is_hidden: value.quoted else: value


func pictured(text: string): string =
  ## Print each control character of ASCII in text as its control picture, one rune wide.
  ##   I.e. tab as `␉` and CR as `␍`.
  ##   Other text prints as written.
  for c in text:
    if c == '\x7F': result.add PICTURE_DELETE
    elif c.isControl: result.add Rune(0x2400 + c.ord).toUTF8
    else: result.add c


func pictured(runes: openArray[Rune]): string =
  ## Print runes as text, each control character as its picture.
  var text = ""
  for r in runes: text.add r
  text.pictured



#[ Forms ]#

func origin(notice: Notice): string =
  ## Read where finding stands: its path, else name of its source in angle brackets.
  ##   Name in angle brackets reads as `<live text>`.
  ##   Path comes first, since file locates more exactly.
  ##   Empty where finding names neither.
  if notice.path.len > 0: notice.path
  elif notice.source_name.len > 0: "<" & notice.source_name & ">"
  else: ""


func location(notice: Notice): string =
  ## Join parts of location finding holds.
  ##   Parts are path or name of source (`origin`), then line, then column.
  ##   Each part stands only behind part before it.
  result = notice.origin
  if result.len == 0 or notice.line == 0: return
  result.add ":" & $notice.line
  if notice.column > 0: result.add ":" & $notice.column


func window(count, start: int): Slice[int] =
  ## Pick runes of source line terminal form shows.
  ##   Whole line where it fits `WIDTH_SOURCE`.
  ##   Else that many runes:
  ##     `WIDTH_BEFORE` of them before span where line runs on past window.
  ##     Up to end of line where it does not.
  if count <= WIDTH_SOURCE: return 0 ..< count
  let first = min(max(start - WIDTH_BEFORE, 0), count - WIDTH_SOURCE)
  first ..< first + WIDTH_SOURCE


func marked(start, span, count: int; shown: Slice[int]): Slice[int] =
  ## Pick runes of source line marker of span stands under.
  ##   Span cut to window, or one rune past end of line where span opens there.
  ##   Empty where span lies outside window.
  let
    first = max(start, shown.a)
    stop = min(start + min(max(span, 1), count), shown.b + 1)  # Cut first, so sum fits `int`.
  if first < stop: first..<stop
  elif start == count and count == shown.b + 1: start..start
  else: start..<start


func colors(notice: Notice): tuple[value, marker: string] =
  ## Pick colors of span, marker and `actual`.
  ##   Red where finding is wrong.
  ##   Soft yellow where finding is incomplete, so nothing in its block reads wrong.
  if notice.group == GroupNotice.Incomplete: (COLOR_SOFT, COLOR_SOFT)
  else: (COLOR_ACTUAL, COLOR_MARKER)


func markers(glyphs: openArray[string], color_primary: string, is_colored: bool): string =
  ## Render glyph under each rune as line of markers, each run of one glyph colored once.
  ##   Primary in its color, other span dim, blank plain.
  var first = 0
  while first < glyphs.len:
    var stop = first
    while stop < glyphs.len and glyphs[stop] == glyphs[first]: inc stop
    let run = glyphs[first..<stop].join
    result.add(
      if glyphs[first] == GLYPH_PRIMARY: run.painted(color_primary, is_colored)
      elif glyphs[first] == GLYPH_SECONDARY: run.painted(COLOR_RULE, is_colored)
      else: run
    )
    first = stop


func blockSource(notice: Notice, is_colored: bool): seq[string] =
  ## Render source line of finding under gutter of its number.
  ##   Span of finding shows red, or soft where finding is incomplete.
  ##   Marker stands under span where finding holds column.
  ##     Marker comes with each other span finding marks, and label of each span.
  ##   None where finding holds no line or no text of line.
  if notice.line == 0 or notice.source.isNone: return
  let
    number = $notice.line
    cell = number.align(max(WIDTH_GUTTER, number.len))
    bar = "│".painted(COLOR_GUTTER, is_colored)
    gutter = "  " & cell.painted(COLOR_GUTTER, is_colored) & " " & bar & " "
    runes = notice.source.get.toRunes
    start = if notice.column == 0: 0 else: min(notice.column - 1, runes.len)
    shown = window(runes.len, start)
    cut_left = if shown.a > 0: MARK_CUT.painted(COLOR_RULE, is_colored) else: ""
    cut_right = if shown.b + 1 < runes.len: MARK_CUT.painted(COLOR_RULE, is_colored) else: ""
  if notice.column == 0: return @[gutter & cut_left & runes[shown].pictured & cut_right]

  # Split window at span, so its runes take red and marker stands under them.
  let
    stop = min(start + min(max(notice.span, 1), runes.len), shown.b + 1)  # Cut, so sum fits.
    text = runes[shown.a ..< start].pictured &
      runes[start ..< stop].pictured.painted(notice.colors.value, is_colored) &
      runes[stop .. shown.b].pictured
    margin = "  " & ' '.repeat(cell.len) & " " & bar & " "
    cut = if shown.a > 0: 1 else: 0
    spans = notice.spans_secondary.filterIt(it.column > 0).mapIt((it, GLYPH_SECONDARY)) &
      @[(Span(column: notice.column, span: notice.span, label: notice.label), GLYPH_PRIMARY)]
  result.add gutter & cut_left & text & cut_right

  # Draw each other span, then primary over it, so each rune under window takes one glyph.
  var
    glyphs: seq[string]
    labels: seq[string]
  for (span, glyph) in spans:
    let under = marked(min(span.column - 1, runes.len), span.span, runes.len, shown)
    if under.len == 0: continue
    for i in under:
      let offset = i - shown.a + cut  # Column of rune, past cut mark.
      while glyphs.len <= offset: glyphs.add " "
      glyphs[offset] = glyph
    if span.label.len == 0: continue
    let
      is_primary = glyph == GLYPH_PRIMARY
      color = if is_primary: notice.colors.marker else: COLOR_RULE
      label = margin & ' '.repeat(under.a - shown.a + cut) &
        span.label.pictured.painted(color, is_colored)
    labels.insert(label, if is_primary: 0 else: labels.len)  # Primary drawn last, labelled first.
  result.add margin & glyphs.markers(notice.colors.marker, is_colored)
  result.add labels


func ruled(notice: Notice, is_colored: bool): string =
  ## Render rule of finding, with name of its group after it where finding is note or incomplete.
  let mark =
    if notice.group in GROUPS_MARKED: ($notice.group).painted(COLOR_NOTE, is_colored) else: ""
  [notice.rule.painted(COLOR_RULE, is_colored), mark].filterIt(it.len > 0).join(" ")


func listed(items: openArray[string]): seq[string] =
  ## Join items as `a, b, c`, each shown as value is.
  ##   Items go in lines of at most `WIDTH_ITEMS` runes under `INDENT_ITEMS`.
  ##   Line wraps after comma, so no item is cut.
  ##   Item longer than line stands alone.
  var line = ""
  for k, item in items:
    let word = item.shown & (if k < items.high: "," else: "")
    if line.len == 0: line = word
    elif (INDENT_ITEMS & line & " " & word).runeLen <= WIDTH_ITEMS: line.add " " & word
    else:
      result.add line
      line = word
  if line.len > 0: result.add line


func blockValues(notice: Notice, is_colored, is_verbose: bool): seq[string] =
  ## Render `actual` and `expect` finding holds, in two columns; none where it holds neither.
  ##   Expect that sums up items shows their count dim, with noun in its number.
  ##   Such expect lists items under its value where verbose.
  if notice.actual.isSome:
    result.add "  " & "actual".painted(notice.colors.marker, is_colored) & "  " &
      notice.actual.get.shown.painted(notice.colors.value, is_colored)
  if notice.expected.isNone: return
  let
    count = notice.expected_items.len
    noun = if count == 1: notice.expected_noun.singular else: notice.expected_noun.plural
    phrase = [$count, noun].filterIt(it.len > 0).join(" ")
    suffix = if count == 0: "" else: " " & ("(" & phrase & ")").painted(COLOR_RULE, is_colored)
  result.add "  " & "expect".painted(COLOR_LABEL_EXPECTED, is_colored) & "  " &
    notice.expected.get.shown.painted(COLOR_EXPECTED, is_colored) & suffix
  if not is_verbose: return
  for line in notice.expected_items.listed:
    result.add INDENT_ITEMS & line.painted(COLOR_EXPECTED, is_colored)


func renderTerminal(notice: Notice, is_colored, is_verbose: bool): string =
  ## Render finding in terminal form: each block it holds, blank line between two.
  ##   Items of `expect` are listed where verbose.
  var blocks: seq[seq[string]]
  let head = [notice.location.painted(COLOR_LOCATION, is_colored), notice.ruled(is_colored)]
  if head.anyIt(it.len > 0): blocks.add @[head.filterIt(it.len > 0).join("  ")]
  if notice.summary.len > 0:
    blocks.add @["  " & notice.summary.painted(COLOR_SUMMARY, is_colored)]
  for lines in [notice.blockSource(is_colored), notice.blockValues(is_colored, is_verbose)]:
    if lines.len > 0: blocks.add lines
  if notice.help.len > 0:
    blocks.add @["  " & "help".painted(COLOR_HELP, is_colored) & ": " & notice.help]
  blocks.mapIt(it.join("\n")).join("\n\n")


func renderLine(notice: Notice): string =
  ## Render finding in line form: location parts held, rule, then each value held, quoted, help
  ##   last.
  var
    parts: seq[string]
    values: seq[string]
  for part in [notice.location, notice.ruled(is_colored = false)]:
    if part.len > 0: parts.add part.escaped  # Bare part takes escape too, so finding is one line.
  if notice.actual.isSome: values.add "actual=" & notice.actual.get.quoted
  if notice.expected.isSome: values.add "expect=" & notice.expected.get.quoted
  values.add "message=" & notice.summary.quoted
  if notice.identity.len > 0: values.add "identity=" & notice.identity.quoted
  if notice.help.len > 0: values.add "help=" & notice.help.quoted
  parts.add values.join(" ")
  parts.join(": ")



#[ Runs ]#

func padded(text: string, width: int): string =
  ## Pad text right with spaces to width in runes, as column of row or table takes it.
  text & ' '.repeat(max(width - text.runeLen, 0))


func aligned(text: string, width: int): string =
  ## Pad text left with spaces to width in runes, as count of row or table takes it.
  ' '.repeat(max(width - text.runeLen, 0)) & text


func rows(notices: openArray[Notice]): seq[Row] =
  ## Join each finding of group `auto` into row of its file and rule.
  ##   Files go in order of path.
  ##   Rows of one file go in order of first line, then id of rule.
  ##   Source that is no file takes row by its name (`origin`).
  var at: Table[(string, string), int]
  for notice in notices:
    if notice.group != GroupNotice.Auto: continue
    let key = (notice.origin, notice.rule)
    if key notin at:
      at[key] = result.len
      result.add Row(path: notice.origin, rule: notice.rule, first: notice.line)
    let k = at[key]
    result[k].first = min(result[k].first, notice.line)
    if notice.line > 0 and notice.line notin result[k].lines: result[k].lines.add notice.line
    inc result[k].count
  for row in result.mitems: row.lines.sort
  result.sort(proc (a, b: Row): int = cmp((a.path, a.first, a.rule), (b.path, b.first, b.rule)))


func wrapped(lines: openArray[int]): seq[string] =
  ## Join lines of row as `:a, b, c`, each piece at most `WIDTH_LINES` runes.
  ##   List wraps after comma onto piece under `INDENT_LINES`, so list is never cut.
  ##   Whole file shows empty piece.
  if lines.len == 0: return @[""]
  var piece = ":"
  for k, line in lines:
    let
      word = $line & (if k < lines.high: "," else: "")
      is_open = piece == ":" or piece == INDENT_LINES
      trial = if is_open: piece & word else: piece & " " & word
    if trial.runeLen > WIDTH_LINES and not is_open:
      result.add piece
      piece = INDENT_LINES & word
    else: piece = trial
  result.add piece


func wordAuto(is_fixed: bool): string =
  ## Read word of group `auto`: `fixed` after run that writes fixes, `auto` elsewhere.
  if is_fixed: WORD_FIXED else: $GroupNotice.Auto


func renderRows*(notices: openArray[Notice], is_fixed = false, is_colored = false): seq[string] =
  ## Render findings of group `auto` as one row for each file and rule, columns aligned.
  ##   Columns are these, in order:
  ##     Path, once for each file, and list of lines, both bold.
  ##     Rule, dim.
  ##     Count and `auto`, or `fixed` after run that writes fixes (`is_fixed`).
  ##   List of lines wraps under its column.
  let found = notices.rows
  if found.len == 0: return
  var
    pieces: seq[seq[string]]
    width_path, width_lines, width_rule, width_count: int
  for row in found:
    pieces.add row.lines.wrapped
    width_path = max(width_path, row.path.runeLen)
    width_rule = max(width_rule, row.rule.runeLen)
    width_count = max(width_count, ($row.count).len)
    for piece in pieces[^1]: width_lines = max(width_lines, piece.runeLen)
  var last = ""
  for k, row in found:
    let
      shown = if k > 0 and row.path == last: "" else: row.path
      lines = pieces[k][0]
    last = row.path
    result.add shown.painted(COLOR_LOCATION, is_colored) &
      ' '.repeat(width_path + 2 - shown.runeLen) & lines.painted(COLOR_LOCATION, is_colored) &
      ' '.repeat(width_lines - lines.runeLen) & "  " & row.rule.painted(COLOR_RULE, is_colored) &
      ' '.repeat(width_rule + 2 - row.rule.runeLen) & ($row.count).aligned(width_count) & " " &
      is_fixed.wordAuto
    for piece in pieces[k][1 .. ^1]:
      result.add ' '.repeat(width_path + 2) & piece.painted(COLOR_LOCATION, is_colored)


func column(group: GroupNotice): GroupNotice =
  ## Read group whose column of table and sentence counts finding of group.
  ##   `note` for incomplete, which asks no fix yet, and group itself for each other.
  if group == GroupNotice.Incomplete: GroupNotice.Note else: group


func renderTable(notices: openArray[Notice], is_colored: bool): seq[string] =
  ## Render count of findings of each rule in each group (`GROUPS_TABLE`).
  ##   Head and rule names show dim, and empty cell shows dim `·`.
  ##   Then rule and total row follow, bold where total row counts any.
  ##   Rules holding findings of group `auto` come first, most first, then `manual`, then `note`.
  ##     Ties take order of id.
  ##   Incomplete counts under `note` (`column`).
  var
    counts: Table[string, array[GroupNotice, int]]
    total: array[GroupNotice, int]
    keys: seq[(int, int, string)]  # First group holding findings of rule, most first, then id.
  for notice in notices:
    counts.mgetOrPut(notice.rule, default(array[GroupNotice, int]))[notice.group.column] += 1
    total[notice.group.column] += 1
  for rule, each in counts:
    for k, group in GROUPS_TABLE:
      if each[group] == 0: continue
      keys.add (k, -each[group], rule)
      break
  let
    ruled = keys.sorted.mapIt(it[2])
    width_rule = max(ruled.mapIt(it.runeLen) & @[WORD_TOTAL.len])
    widths = GROUPS_TABLE.mapIt(max(($it).len, ($total[it]).len))
    width = width_rule + 2 + widths.foldl(a + b) + 2 * (widths.len - 1)
  var names: seq[string]
  for k, group in GROUPS_TABLE: names.add ($group).aligned(widths[k])  # Name over its column.
  result.add (' '.repeat(width_rule + 2) & names.join("  ")).painted(COLOR_RULE, is_colored)
  for rule in ruled:
    var cells: seq[string]
    for k, group in GROUPS_TABLE:
      let count = counts[rule][group]
      cells.add(
        if count == 0: MARK_EMPTY.aligned(widths[k]).painted(COLOR_RULE, is_colored)
        else: ($count).aligned(widths[k])
      )
    result.add rule.padded(width_rule).painted(COLOR_RULE, is_colored) & "  " & cells.join("  ")
  result.add RULE_TABLE.repeat(width).painted(COLOR_RULE, is_colored)
  var cells: seq[string]
  for k, group in GROUPS_TABLE:
    let cell = ($total[group]).aligned(widths[k])
    cells.add cell.painted(if total[group] == 0: COLOR_RULE else: COLOR_TOTAL, is_colored)
  result.add WORD_TOTAL.padded(width_rule).painted(COLOR_TOTAL, is_colored) & "  " &
    cells.join("  ")


func counted*(count: int, word: string): string =
  ## Render count before word, plural where count is not one.
  ##   Exported for `hooks.nim` of overseer, whose lines count findings of one file.
  $count & " " & word & (if count == 1: "" else: "s")


func renderSentence*(
  notices: openArray[Notice], is_fixed = false, is_colored = false, unsettled = 0
): string =
  ## Render closing sentence of run in either form.
  ##   Findings in files come first, then count of each group that holds any, as
  ##       `38 findings in 6 files: 33 auto, 5 manual.`.
  ##   Files count paths alone, and run of no finding reads `0 findings.`.
  ##   Count of files fixers do not settle closes sentence, as `0 findings; 1 file unsettled.`.
  ##     So no clean count stands beside exit 1.
  ##   Incomplete counts as note, as table counts it (`column`).
  let
    files = notices.mapIt(it.path).filterIt(it.len > 0).deduplicate.len
    head = counted(notices.len, "finding").painted(COLOR_TOTAL, is_colored)
    tail = (if unsettled == 0: "" else: "; " & counted(unsettled, "file") & " unsettled") & "."
  if notices.len == 0: return head & tail
  var groups: seq[string]
  for group in GROUPS_TABLE:
    let count = notices.countIt(it.group.column == group)
    if count == 0: continue
    groups.add(
      case group
      of GroupNotice.Auto: $count & " " & is_fixed.wordAuto
      of GroupNotice.Manual: $count & " " & $group
      of GroupNotice.Note: counted(count, $group)
      of GroupNotice.Incomplete:
        raiseAssert "`GROUPS_TABLE` holds no `incomplete`, since `column` folds it into note"
    )
  let place = if files == 0: "" else: " in " & counted(files, "file")
  head & place & ": " & groups.join(", ") & tail


func renderTally*(
  notices: openArray[Notice], is_fixed = false, is_colored = false, unsettled = 0
): seq[string] =
  ## Render end of run in terminal form: table by rule and group, blank line, then one sentence.
  ##   Sentence (`renderSentence`) counts `unsettled` files too.
  ##   Sentence alone where run finds nothing.
  if notices.len > 0: result.add notices.renderTable(is_colored) & @[""]
  result.add notices.renderSentence(is_fixed, is_colored, unsettled)



#[ Output ]#

func render*(notice: Notice, form: Form, is_colored = false, is_verbose = false): string =
  ## Render finding in form: terminal form colored where `is_colored`, and line form never.
  ##   Items of `expect` listed in terminal form where `is_verbose`, as `--verbose` of tool asks.
  case form
  of Form.Terminal: notice.renderTerminal(is_colored, is_verbose)
  of Form.Line: notice.renderLine


func render*(
  notices: openArray[Notice], form: Form, is_colored = false, is_verbose = false
): string =
  ## Render findings in form, in order given.
  ##   Blank line goes between two in terminal form, and line break alone in line form.
  let gap = if form == Form.Terminal: "\n\n" else: "\n"
  notices.mapIt(it.render(form, is_colored, is_verbose)).join(gap)


func spanned(value: string): string =
  ## Wrap value in backticks as code span, so empty value shows.
  ##   Value holding code span of its own prints bare, as text around code.
  if '`' in value: value else: "`" & value & "`"


func brief*(notice: Notice): string =
  ## Read short text of each part finding holds (ruling D3 of #1002, option `c`).
  ##   Test of each check compares that text.
  ##   Text holds these, in order, each where held:
  ##     Summary.
  ##     Actual after `; got`.
  ##     Value after `; expect`.
  ##     Text after `; help:`.
  ##   Rule and location stand apart, so text reads as message.
  result = notice.summary
  if notice.actual.isSome: result.add "; got " & notice.actual.get.spanned
  if notice.expected.isSome: result.add "; expect " & notice.expected.get.spanned
  if notice.help.len > 0: result.add "; help: " & notice.help


func formOutput*(is_terminal: bool, forced = none(Form)): Form =
  ## Pick form of output: one flag forces where given.
  ##   Else terminal form at terminal, and line form in pipe or log.
  if forced.isSome: forced.get
  elif is_terminal: Form.Terminal
  else: Form.Line


func isColored*(is_terminal: bool; no_color, term: string): bool =
  ## Decide whether output shows color: on terminal alone, and on none that `TERM` calls `dumb`.
  ##   Color shows only where `NO_COLOR` is unset or empty, as no-color.org reads it.
  ##   `isColoredBy` of assayer copies this rule, since its package takes no crier.
  is_terminal and no_color.len == 0 and term != "dumb"
