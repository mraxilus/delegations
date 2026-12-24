## Enforce how Nim lists separate and wrap (Article X.3, STYLE.md §5), and fix it (`koch fix`).
##   Parameters: `,` between groups while every type appears once.
##     Where one group holds several names of one type (`a, b: X`), `;` stands between every group.
##       Trailing one is included.
##     Holds on one line and across several, in routine, routine type and lambda.
##   Tuple type: `,` between fields (STYLE.md §5).
##     `tuple[a, b: int, c: X]` and `;` form parse alike, so rewrite moves no reading.
##     Comment after field stays.
##   Signature: one fitting `LINE_MAX` stands on one line, and wrapped one that would fit is
##       joined.
##     Otherwise parameters take one line of their own, indented one level, where that line fits
##         (X.3).
##     Else each group takes own line, separator after each but last.
##     Either way `)` opens closing line with return type and pragmas.
##   Call: one fitting its line stays, and wrapped one that would fit is joined.
##     Otherwise each argument takes own line, indented one level, comma after each but last.
##     `)` opens line at call's indent.
##     Outermost call crossing `LINE_MAX` splits first; each line it leaves is read again.
##   Operator break (STYLE.md §5): line no call split fits breaks after binary operator.
##     Line breaks only after operator at its own depth.
##     Line breaks so only where hand gave it no line breaks.
##     Lowest precedence breaks first, as lexer reads it (`precedence.nim`).
##     Each line takes latest such operator that fits.
##     Break adds no parentheses.
##       Nim refuses line opening with binary operator, and after one parser reads next line on
##           (`optPar`).
##       So tree stays.
##     `in`, `notin`, `is`, `isnot`, `of` and `as` never break, nor operator glued on either side.
##     Line holding comment, `;` or block keyword after its head stays.
##     Line holding `:` before code other than type of binding stays too.
##   Continuation (STYLE.md §5):
##     Each line of expression past its statement line takes `STEP_CONTINUATION` spaces more than
##         that line.
##     Every such line takes them alike.
##     Statement line is line expression opens on.
##       For chain opening on line after `=` of binding or assignment, it is line of that `=`.
##       So chain takes step too, first line included.
##       Other value there keeps one level.
##     Expression whose first piece opens its own line, after opening bracket or comma, takes no
##         step.
##       Every line takes that line's indent (`isOwnLine`), so bracket and argument read flat.
##     Call and signature keep their one level.
##     Fixer re-indents hand's lines too, but these stay:
##       Run of lines whose bracket opens past its line.
##       Run holding comment line or token spanning lines.
##     Operator break follows same rule.
##   Block head: every continuation line of head moves by one step (`liftsHead`).
##     It moves only where line right above body stands at body's indent.
##     Body is that of `if`, `for`, `of` and other heads, or of routine signature.
##     So shallowest takes `STEP_CONTINUATION` past head's first line.
##   Mark: separator after last item of call or signature spanning lines marks split hand wants
##       (X.3, `isMarked`).
##     So list keeps one item to line though it fits.
##     Fixer never adds it, so split it makes joins again where list fits.
##       E.g. after rename that shortens it.
##     Nor does fixer insert it into other list, whose rows hand keeps either way.
##   Checks and fixers share one reading, so each rule is written once (Article II.1).
##     Reading is `separators`, `isMarked`, `rewritesSignature`, `rewritesCall` and
##         `shiftsContinuation`.
##
##   Left as written, check silent:
##     Parameter group without type or default, where `;` ends group.
##     Signature or call holding comment, long string spanning lines, or block.
##       Block is keyword opening block, `;` list, `do`, `:` ending line, or `:` after call
##           outside condition.
##     Signature whose group spans lines.
##     Signature fitting one line where body after `=` does not.
##       It stays since moving body and wrapping are two answers.
##     Outermost bracket crossing `LINE_MAX` that is no call, and argument fitting no line that
##         holds no such call.
##       Both stay only where hand wrapped neither and no operator break fits.
##     Line break inside call that follows operand and precedes operand or operator.
##       Joining it could move reading.
##   Bracket spanning lines that no call opens is never reflowed.
##     I.e. hand-shaped array, `seq`, set or tuple.
##     Such bracket moves with its argument, line breaks kept, re-indented.
##   Argument wrapped by hand that fits no line keeps its line breaks in same way.
##
##   Cost: scanner, never parser (`tokens.nim`); construct it cannot read surely stays as written.
##   Cost: fixer never writes line width check reports; rewrite that would, stays to hand.
##     Continuation fixer is widener (`reports.nim`).
##       Off held line, it writes rewrite that widens line past `LINE_MAX`.
##       Call layout wraps line after.
##   Cost: mark reads alike whether hand wants split or writes separator by habit.
##     Either way list keeps its split.
##   Cost: line broken at operator that later fits stays broken, as hand's break does.
##     Call layout joins only calls.
##   Hand-shaped call arguments, such as matrix rows, take one argument to line unless fenced
##       (`fixes.nim`, X.1).
##     Fenced line reads as comment, so call holding it stays as written.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, unicode]
import ./[form, precedence, reports, tokens, views]


type  #  Define list that wraps, its layout, and lines that change.
  Scan = object
    ## Define source as wrapping rules read it: lines, tokens, brackets, line each token ends.
    source: string
    lines: seq[string]
    starts: seq[int]  ## Locate each line by byte offset it opens at.
    tokens: seq[Token]
    partners: seq[int]  ## Pair each bracket with its partner; `-1` for every other token.
    lasts: seq[int]  ## Locate zero-based line each token closes on.

  Item = object
    ## Define one item of bracketed list: token span, comments left out, separator after it.
    first: int  ## Locate first token by index.
    last: int  ## Locate last token by index; closing bracket where item ends in one.
    separator: int  ## Locate `,` or `;` after item by index; `-1` where none follows.

  Flat = object
    ## Define tokens rendered on one line, with column each token opens and closes at (`width`).
    text: string
    opens: seq[int]  ## Locate column of each token's start, by index from first token.
    closes: seq[int]  ## Bound column after each token's end, by same index.

  Rewrite = object  ## Define lines to replace, lines replacing them, and rule rewrite holds.
    first: int  ## Locate zero-based first line replaced.
    last: int  ## Locate zero-based last line replaced.
    lines: seq[string]
    rule: Rule

  Laid = object  ## Define lines layout writes, and rule they hold: call split or operator break.
    lines: seq[string]
    rule: Rule

  Shift = object  ## Define continuation line to re-indent, and spaces it takes past its base.
    rewrite: Rewrite
    step: int
      ## Count `STEP_CONTINUATION` spaces past statement line, or none past line first piece opens.

  Lift = object  ## Define continuation line of block head to re-indent, and indent of head.
    rewrite: Rewrite
    base: int  ## Count indent of first line of head.


const  #  List keywords that fix where line may break, and steps of indent.
  KEYWORDS_BLOCK = [
    "block", "case", "converter", "do", "for", "func", "if", "iterator", "macro", "method",
    "proc", "template", "try", "when", "while",
  ]
    ## List keywords opening block; call or list holding one is left as written.
  KEYWORDS_CONDITION* = ["case", "elif", "except", "for", "if", "of", "when", "while"]
    ## List keywords whose `:` ends line after call they hold, so `:` opens no block argument.
    ##   `idioms.nim` reads them too.
  KEYWORDS_CONTINUING = [
    "and", "div", "in", "is", "isnot", "mod", "notin", "of", "or", "shl", "shr", "xor",
  ]
    ## List keyword operators line may end on, continuing expression on next line.
  STEP_INDENT = 2  ## Count spaces one level of wrapping indents (Article X.1).
  STEP_CONTINUATION = 4
    ## Count spaces continuation takes beyond line opening it (STYLE.md §5).
    ##   Continuation is line continuing expression after operator.
    ##   So it reads apart from block body one level in.
    ##   Count is none where first piece opens its own line.
    ##     It is none since bracket or comma before that piece already sets line apart.
  KEYWORDS_UNBROKEN = ["as", "in", "is", "isnot", "notin", "of"]
    ## List keyword operators no break follows: membership, type test and conversion read as one.
  KEYWORDS_NAMING = ["const", "let", "var"]  ## List keywords whose name's `:` types binding.
  KEYWORDS_HEAD = [
    "block", "case", "elif", "except", "for", "if", "of", "try", "when", "while",
  ]
    ## List keywords opening block head whose `:` ending line opens body on next line.
  KEYWORDS_SIGNATURE = ["converter", "func", "iterator", "macro", "method", "proc", "template"]
    ## List keywords opening routine signature whose `=` ending line opens body on next line.
  OPERATORS_IGNORED = [".", ":", "::", "="]
    ## List operator tokens ending line that continue no expression: field, type, assignment.
  PASSES_MAX = 16
    ## Bound passes call fixer takes; one rewrite can let call sharing its line be read.


func scan(source: string): Scan =
  ## Read source once for every wrapping rule.
  result = Scan(
    source: source,
    lines: source.split('\n'),
    starts: source.lineStarts,
    tokens: source.tokens,
  )
  result.partners = result.tokens.partners
  for t in result.tokens: result.lasts.add t.lineLast(source)


func spelling(s: Scan, k: int): string =
  ## Read text of token `k`.
  s.tokens[k].spelling(s.source)


func offset(s: Scan, k: int): int =
  ## Count bytes before token `k` on its line.
  s.tokens[k].first - s.starts[s.tokens[k].line]


func isLineFirst(s: Scan, k: int): bool =
  ## Decide whether token `k` opens its line, no token spanning lines ending there.
  k == 0 or s.lasts[k - 1] < s.tokens[k].line


func isLineLast(s: Scan, k: int): bool =
  ## Decide whether token `k` ends its line, comment after it aside.
  k == s.tokens.high or s.tokens[k + 1].line > s.lasts[k] or
    (s.tokens[k + 1].kind == KindToken.Comment and s.isLineLast(k + 1))


func isMultiline(s: Scan, k: int): bool =
  ## Decide whether bracket `k` opens closes on later line.
  s.partners[k] > k and s.tokens[s.partners[k]].line > s.tokens[k].line


func items(s: Scan, o: int): seq[Item] =
  ## Read items of list bracket `o` opens, split at separators outside nested brackets.
  var
    k = o + 1
    item = Item(first: -1, last: -1, separator: -1)
  while k < s.partners[o]:
    case s.tokens[k].kind
    of KindToken.Comma, KindToken.Semicolon:
      item.separator = k
      if item.first >= 0: result.add item
      item = Item(first: -1, last: -1, separator: -1)
    of KindToken.Comment: discard
    else:
      if item.first < 0: item.first = k
      if s.tokens[k].kind == KindToken.Open and s.partners[k] > k: k = s.partners[k]
      item.last = k
    inc k
  if item.first >= 0: result.add item


func isMarked(s: Scan, o: int): bool =
  ## Decide whether list bracket `o` opens spans lines with separator after its last item.
  ##   Separator stands on line before its closing bracket.
  ##   It is mark of split hand wants (X.3), which no fixer writes.
  if not s.isMultiline(o): return false
  let items = s.items(o)
  items.len > 0 and items[^1].separator >= 0 and
    s.tokens[s.partners[o]].line > s.tokens[items[^1].separator].line


func isHolding(s: Scan, item: Item, spellings: openArray[string]): bool =
  ## Decide whether item holds token of spellings outside its nested brackets.
  var k = item.first
  while k <= item.last:
    if s.spelling(k) in spellings: return true
    if s.tokens[k].kind == KindToken.Open and s.partners[k] > k: k = s.partners[k]
    inc k


func applied(path, source: string; rewrites: openArray[Rewrite]): Fix =
  ## Replace lines of each rewrite, last first; each new line traces to line it replaced.
  var
    lines = source.split('\n')
    origin = toSeq(1 .. lines.len)
  for rewrite in rewrites.reversed:
    let
      span = rewrite.last - rewrite.first
      traced = toSeq(0 ..< rewrite.lines.len).mapIt(origin[rewrite.first + min(it, span)])
    lines = lines[0 ..< rewrite.first] & rewrite.lines & lines[rewrite.last + 1 .. ^1]
    origin = origin[0 ..< rewrite.first] & traced & origin[rewrite.last + 1 .. ^1]
  result.source = lines.join("\n")
  for rewrite in rewrites: result.fixed.add initReport(path, rewrite.first + 1, rewrite.rule)
  if origin != toSeq(1 .. origin.len): result.origin = origin



#[ Parameter Separators ]#

func groups(s: Scan, items: openArray[Item]): seq[seq[Item]] =
  ## Group parameters sharing one type: names up to one typed or defaulted, or up to `;`.
  ##   Empty where any group lacks type and default, which no rule here reads.
  var group: seq[Item]
  for item in items:
    group.add item
    let is_typed = s.isHolding(item, [":", "="])
    if is_typed or (item.separator >= 0 and s.tokens[item.separator].kind == KindToken.Semicolon):
      if not is_typed: return @[]
      result.add group
      group = @[]
  if group.len > 0: return @[]


func separator(groups: openArray[seq[Item]]): string =
  ## Read separator groups take: `;` where one group holds several names, `,` otherwise.
  if groups.anyIt(it.len > 1): ";" else: ","


func separators(s: Scan): seq[int] =
  ## Find each separator between parameter groups, trailing one included, of wrong kind.
  for o in 0 ..< s.tokens.len:
    if s.tokens.signature(s.partners, o, s.source).isNone or s.partners[o] < o: continue
    let groups = s.groups(s.items(o))
    if groups.len == 0: continue
    let wanted = groups.separator
    for group in groups:
      let separator = group[^1].separator
      if separator >= 0 and s.spelling(separator) != wanted: result.add separator


func separatorsTuple(s: Scan): seq[int] =
  ## Find each `;` between fields of tuple type, which takes `,` (STYLE.md §5).
  for o in 1 ..< s.tokens.len:
    if s.spelling(o) != "[" or s.spelling(o - 1) != "tuple" or s.partners[o] < o: continue
    for item in s.items(o):
      if item.separator >= 0 and s.tokens[item.separator].kind == KindToken.Semicolon:
        result.add item.separator


func checkSeparators*(path, source: string): seq[Report] =
  ## Report separator between parameter groups breaking STYLE.md §5, and `;` of tuple type.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  let s = source.scan
  for k in s.separators:
    let
      (column, span) = source.placedIn(s.tokens[k].first, s.tokens[k].after)
      other = if s.spelling(k) == ";": "," else: ";"
    result.add initReport(
      path,
      s.tokens[k].line + 1,
      Rule.SeparatorsParameter,
      "Parameters take `;` between groups where one group shares its type, and `,` " &
        "otherwise; got `" & s.spelling(k) & "`.",
      expected = some(other),
      help = "write `" & other & "` there",
      column = column,
      span = span,
    )
  for k in s.separatorsTuple:
    let (column, span) = source.placedIn(s.tokens[k].first, s.tokens[k].after)
    result.add initReport(
      path,
      s.tokens[k].line + 1,
      Rule.SeparatorsTuple,
      "Tuple type takes `,` between fields; got `;`.",
      expected = some(","),
      help = "write `,` between the fields of the tuple",
      column = column,
      span = span,
    )


func fixSeparators*(path, source: string): Fix =
  ## Rewrite each separator check reports; `,` and `;` share width, so no line moves.
  let s = source.scan
  result.source = source
  for k in s.separators:
    result.source[s.tokens[k].first] = if s.spelling(k) == ",": ';' else: ','
    result.fixed.add initReport(path, s.tokens[k].line + 1, Rule.SeparatorsParameter)
  for k in s.separatorsTuple:
    result.source[s.tokens[k].first] = ','
    result.fixed.add initReport(path, s.tokens[k].line + 1, Rule.SeparatorsTuple)



#[ Signature Wrapping ]#

func rewritesSignature(s: Scan): seq[Rewrite] =
  ## Lay out each routine signature as X.3 wraps it, one rewrite to each it changes.
  for o in 0 ..< s.tokens.len:
    let found = s.tokens.signature(s.partners, o, s.source)
    if found.isNone or found.get == o - 1 or not s.isLineFirst(found.get): continue
    let
      keyword = found.get
      c = s.partners[o]
    if c < o or s.tokens[keyword].line != s.tokens[o].line: continue
    let (line_first, line_last) = (s.tokens[keyword].line, s.tokens[c].line)

    # Read closing line through `=` and body after it; leave what spans lines or holds comment.
    var
      k = keyword
      is_unread = false
      equals = -1
    while k < s.tokens.len and s.tokens[k].line <= line_last:
      let t = s.tokens[k]
      if t.kind == KindToken.Comment or s.lasts[k] > t.line: is_unread = true
      if k > c and t.kind == KindToken.Open:
        if s.partners[k] < 0 or s.tokens[s.partners[k]].line != line_last: is_unread = true
        else: k = s.partners[k]
      elif k > c and equals < 0 and s.spelling(k) == "=": equals = k
      inc k
    let
      items = s.items(o)
      groups = s.groups(items)
    if is_unread or groups.len == 0: continue
    if groups.anyIt(s.tokens[it[0].first].line != s.lasts[it[^1].last]): continue

    # Build each layout from head, groups and tail as written.
    #   Last group takes separator only where hand marked split.
    #     Split then stays one group to line (X.3).
    let
      line = s.lines[line_first]
      closing = s.lines[line_last]
      head = line[0 ..< s.offset(o) + 1]
      tail = closing[s.offset(c) .. ^1]
      signature_tail = if equals < 0: tail else: closing[s.offset(c) .. s.offset(equals)]
      texts = groups.mapIt(s.source[s.tokens[it[0].first].first ..< s.tokens[it[^1].last].after])
      separator = groups.separator
      joined = texts.join(separator & " ")
      margin = ' '.repeat(line.indentWidth)
      inner = ' '.repeat(line.indentWidth + STEP_INDENT)
      one = head & joined & tail
      line_parameters = @[head, inner & joined, margin & tail]
      is_marked = s.isMarked(o)
    var lines_group = @[head]
    for k, text in texts:
      lines_group.add inner & text & (if k < texts.high or is_marked: separator else: "")
    lines_group.add margin & tail
    var canonical: seq[string]
    if is_marked:
      if lines_group.anyIt(it.isWide): continue
      canonical = lines_group
    elif not one.isWide: canonical = @[one]
    elif signature_tail != tail and not (head & joined & signature_tail).isWide: continue
    elif not line_parameters.anyIt(it.isWide): canonical = line_parameters
    elif not lines_group.anyIt(it.isWide): canonical = lines_group
    else: continue
    if canonical != s.lines[line_first .. line_last]:
      result.add Rewrite(
        first: line_first,
        last: line_last,
        lines: canonical,
        rule: Rule.WrappingSignature,
      )


func checkSignatures*(path, source: string): seq[Report] =
  ## Report signature laid out against X.3 and STYLE.md §5.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  for rewrite in source.scan.rewritesSignature:
    result.add initReport(
      path,
      rewrite.first + 1,
      Rule.WrappingSignature,
      "Signature stays on one line where it fits, else wraps its parameters onto one line of " &
        "their own, else one group to line; got `" &
        $(rewrite.last - rewrite.first + 1) & "` lines.",
      expected = some($rewrite.lines.len),
      help = "keep the signature on one line where it fits, else put its parameters on one " &
        "line of their own, else one group on each line",
    )


func fixSignatures*(path, source: string): Fix =
  ## Rewrite each signature check reports into its layout.
  applied(path, source, source.scan.rewritesSignature)



#[ Call Wrapping ]#

func isCallEligible(s: Scan, o: int): bool =
  ## Decide whether `(` at `o` opens call wrapping reads.
  ##   Such call holds no comment, long string spanning lines or block among arguments.
  ##   No block argument stands after it.
  if not s.tokens.isCallOpen(s.partners, o, s.source) or s.partners[o] < o: return false
  let c = s.partners[o]
  for k in o + 1 ..< c:
    let t = s.tokens[k]
    if t.kind in {KindToken.Comment, KindToken.Semicolon} or s.lasts[k] > t.line: return false
    if t.kind == KindToken.Word and s.spelling(k) in KEYWORDS_BLOCK: return false
    if s.spelling(k) == ":" and s.isLineLast(k): return false
  if c == s.tokens.high or s.tokens[c + 1].line > s.lasts[c]: return true
  let after = s.spelling(c + 1)
  if after == "do": return false
  if after != ":" or not s.isLineLast(c + 1): return true

  # `:` ends condition of keyword opening line, or opens block argument of call.
  var first = o
  while not s.isLineFirst(first): dec first
  s.spelling(first) in KEYWORDS_CONDITION


func isFlattenable(s: Scan; a, b: int): bool =
  ## Decide whether tokens `a` to `b` may join on one line.
  ##   They may where both hold:
  ##     Every bracket spanning lines opens call wrapping reads.
  ##     Each line break follows bracket, comma or operator, or precedes closing bracket.
  ##   So joining moves no reading.
  for k in a .. b:
    let t = s.tokens[k]
    if t.kind == KindToken.Comment or s.lasts[k] > t.line: return false
    if t.kind == KindToken.Open and s.isMultiline(k) and not s.isCallEligible(k): return false
    if k == a or t.line == s.lasts[k - 1]: continue
    let
      previous = s.tokens[k - 1]
      is_continued = previous.kind == KindToken.Operator or
        (previous.kind == KindToken.Word and s.spelling(k - 1) in KEYWORDS_CONTINUING)
    if t.kind == KindToken.Close or previous.kind in {KindToken.Open, KindToken.Comma}: continue
    if not is_continued or t.kind == KindToken.Operator: return false
  true


func flatten(s: Scan; a, b: int): Flat =
  ## Render tokens `a` to `b` on one line.
  ##   Gap inside line is kept.
  ##   Line break is dropped after opening bracket and before closing one, and is space elsewhere.
  ##   Trailing comma is dropped before closing bracket on later line.
  ##     In range `isFlattenable` passes, that bracket closes call.
  var
    column = 0  # Visible characters before token, in line flattened.
    previous = -1
  for k in a .. b:
    let
      t = s.tokens[k]
      is_trailing = t.kind == KindToken.Comma and k < b and
        s.tokens[k + 1].kind == KindToken.Close and s.tokens[k + 1].line > t.line
    if is_trailing:
      result.opens.add column
      result.closes.add column
      continue
    if previous >= 0:
      let gap =
        if t.line == s.lasts[previous]: s.source[s.tokens[previous].after ..< t.first]
        elif s.tokens[previous].kind == KindToken.Open or t.kind == KindToken.Close: ""
        else: " "
      result.text.add gap
      column += gap.width
    result.opens.add column
    result.text.add s.spelling(k)
    column += s.spelling(k).width
    result.closes.add column
    previous = k


func kept(s: Scan; lead: string; a, b: int; trail: string): Option[seq[string]] =
  ## Keep line breaks hand gave tokens `a` to `b`, re-indented as their first line moves.
  ##   `none` where they span one line, or hold call spanning lines, which rule lays out.
  let (line_first, line_last) = (s.tokens[a].line, s.lasts[b])
  if line_first == line_last: return none(seq[string])
  for k in a .. b:
    let t = s.tokens[k]
    if t.kind == KindToken.Comment or (t.kind == KindToken.Text and s.lasts[k] > t.line):
      return none(seq[string])
    if t.kind == KindToken.Open and s.isMultiline(k) and
        s.tokens.isCallOpen(s.partners, k, s.source):
      return none(seq[string])
    if k > a and t.line > s.lasts[k - 1] and t.kind == KindToken.Operator:
      return none(seq[string])
  let shift = lead.len - s.lines[line_first].indentWidth
  var shaped = @[lead & s.lines[line_first][s.offset(a) .. ^1]]
  for line in line_first + 1 .. line_last:
    let
      text = s.lines[line]
      stop = if line == line_last: s.tokens[b].after - s.starts[line] else: text.len
      indent = text.indentWidth + shift
    if indent < 0: return none(seq[string])
    shaped.add ' '.repeat(indent) & text[text.indentWidth ..< stop]
  shaped[^1].add trail
  some(shaped)


func isRunClosing(s: Scan; a, b: int): bool =
  ## Decide whether tokens `a` to `b` are closing brackets, separators and `:` alone.
  toSeq(a .. b).allIt(
    s.tokens[it].kind in {KindToken.Close, KindToken.Comma, KindToken.Semicolon} or
      s.spelling(it) == ":",
  )


func isCallWhole(s: Scan; a, b: int): bool =
  ## Decide whether tokens `a` to `b` are one call with its callee chain.
  ##   Call is named where argument or field names it (`name = f(…)`, `name: f(…)`).
  ##   No other operator stands outside brackets but `.`.
  ##   Argument of other shape has no one split.
  var k = a
  while k <= b:
    let
      t = s.tokens[k]
      is_naming = k == a + 1 and s.spelling(k) in ["=", ":"] and s.tokens[a].kind == KindToken.Word
    if t.kind == KindToken.Operator and s.spelling(k) != "." and not is_naming: return false
    if t.kind == KindToken.Word and s.spelling(k) in KEYWORDS_CONTINUING: return false
    if t.kind == KindToken.Open and s.partners[k] > k: k = s.partners[k]
    inc k
  true


func isContinuing(s: Scan, k: int): bool =
  ## Decide whether token `k`, ending its line, is binary operator, so next line continues it.
  let text = s.spelling(k)
  if k == 0 or not s.tokens.isOperandEnd(k - 1, s.source): return false
  if s.tokens[k].kind == KindToken.Word: text in KEYWORDS_CONTINUING
  else: s.tokens[k].kind == KindToken.Operator and text notin OPERATORS_IGNORED


func continued(s: Scan, k: int): Option[int] =
  ## Read index of operator line-first token `k` continues, on line right above it.
  ##   Comment after operator stands aside.
  ##   Return none where none stands, where `k` is comment, or where comment line stands between.
  if k == 0 or not s.isLineFirst(k) or s.tokens[k].kind == KindToken.Comment: return none(int)
  var j = k - 1
  if s.tokens[j].kind == KindToken.Comment and j > 0 and s.tokens[j].line == s.lasts[j - 1] and
      s.lasts[j] == s.tokens[j].line:
    dec j
  if s.lasts[j] + 1 != s.tokens[k].line or not s.isContinuing(j): none(int) else: some(j)


func bindingOpened(s: Scan, k: int): Option[int] =
  ## Read line of statement whose `=` ending its line opens value at line-first token `k`.
  ##   Statement is binding of `const`, `let` or `var`, or assignment.
  ##   Return none in these cases:
  ##     Line before ends otherwise.
  ##     Statement stands inside bracket, as named argument does.
  ##     `=` stands inside one.
  ##     Keyword other than section's stands before it, as head of routine, lambda or `type` does.
  if k == 0 or not s.isLineFirst(k) or s.tokens[k].kind == KindToken.Comment: return none(int)
  var j = k - 1
  if s.tokens[j].kind == KindToken.Comment and j > 0 and s.tokens[j].line == s.lasts[j - 1] and
      s.lasts[j] == s.tokens[j].line:
    dec j
  if s.spelling(j) != "=" or s.lasts[j] + 1 != s.tokens[k].line: return none(int)

  # Read statement through `=`: no bracket open around it or left open, no keyword but leading
  #     section's.
  var
    first = j
    depth = 0
  while not s.isLineFirst(first): dec first
  for m in 0 ..< first:
    if s.tokens[m].kind == KindToken.Open: inc depth
    elif s.tokens[m].kind == KindToken.Close: depth = max(depth - 1, 0)
  if depth != 0: return none(int)
  for m in first ..< j:
    let t = s.tokens[m]
    if t.kind == KindToken.Open: inc depth
    elif t.kind == KindToken.Close: dec depth
    if t.isKeyword(s.source) and not (m == first and s.spelling(m) in KEYWORDS_NAMING):
      return none(int)
  if depth != 0: return none(int)

  # Entry of `type` section declares type, never value.
  let
    line = s.tokens[first].line
    indent = s.lines[line].indentWidth
  var parent = first - 1
  while parent >= 0 and not (s.isLineFirst(parent) and
      s.tokens[parent].kind != KindToken.Comment and
      s.lines[s.tokens[parent].line].indentWidth < indent):
    dec parent
  if parent >= 0 and s.spelling(parent) == "type": none(int) else: some(line)


func isOwnLine(s: Scan; a, b: int): bool =
  ## Decide whether expression whose first line holds tokens `a` to `b` opens with its first piece.
  ##   Expression opens so where these hold:
  ##     Plain opening bracket or comma stands before `a`, comments aside.
  ##     Among tokens at their depth stands no delimiter (`=`, `:`, separator, keyword).
  ##     No command head stands there, i.e. two operands apart by space with no operator between.
  var j = a - 1
  while j >= 0 and s.tokens[j].kind == KindToken.Comment: dec j
  if j < 0 or not (s.tokens[j].kind == KindToken.Comma or s.spelling(j) in ["(", "[", "{"]):
    return false
  let elements = elements(s.tokens, s.partners, a, b, s.source)
  for m, e in elements:
    if e.kind == KindElement.Delimiter: return false
    if m == 0: continue
    let
      before = elements[m - 1]
      is_spaced = s.tokens[before.last].after < s.tokens[e.first].first
    if before.kind == KindElement.Operand and is_spaced and
        e.kind in {KindElement.Operand, KindElement.Prefix}:
      return false
  true


func broken(s: Scan; lead: string; a, b: int; trail: string; indent: int): Option[seq[string]] =
  ## Break tokens `a` to `b`, which stand on one line, after binary operators of lowest precedence.
  ##   Operators count only at depth of tokens, and each line takes latest one that fits.
  ##   Lines stand between lead and trail.
  ##   Return `none` where line holds what operator break leaves, or piece fits no line.
  ##   Continuation lines take `STEP_CONTINUATION` beyond indent.
  ##     They take indent itself where line does one of these:
  ##       Continues expression already.
  ##       Opens value after `=`.
  ##       Opens with first piece after bracket or comma (`isOwnLine`).
  ##     So every line of one expression past its statement line aligns, as `shiftsContinuation`
  ##         reads it.
  if s.tokens[a].line != s.lasts[b]: return none(seq[string])
  for k in a .. b:
    let t = s.tokens[k]
    if t.kind in {KindToken.Comment, KindToken.Semicolon}: return none(seq[string])
    if k > a and t.kind == KindToken.Word and s.spelling(k) in KEYWORDS_BLOCK:
      return none(seq[string])

  # Read operators of one depth; `:` before code passes only as type of name it follows.
  let elements = elements(s.tokens, s.partners, a, b, s.source)
  var breaks: seq[Element]
  for e in elements:
    let k = e.first
    if s.spelling(k) == ":" and k < b:
      let is_typing = s.tokens[k - 1].kind == KindToken.Word and
          not s.tokens[k - 1].isKeyword(s.source) and
          (k - 1 == a or (k - 2 == a and s.spelling(a) in KEYWORDS_NAMING))
      if not is_typing: return none(seq[string])
    if e.kind != KindElement.Binary or e.last >= b or s.spelling(k) in KEYWORDS_UNBROKEN: continue
    if s.tokens[k - 1].after == s.tokens[k].first or s.tokens[k].after == s.tokens[k + 1].first:
      continue
    breaks.add e
  if breaks.len == 0: return none(seq[string])
  let
    lowest = breaks.mapIt(it.precedence).min
    stops = breaks.filterIt(it.precedence == lowest).mapIt(it.first)
    is_continuing = s.continued(a).isSome or s.bindingOpened(a).isSome or
      (lead.strip.len == 0 and s.isOwnLine(a, b))
    margin = ' '.repeat(if is_continuing: indent else: indent + STEP_CONTINUATION)

  # Fill each line up to latest operator that fits; rest goes on next line.
  var
    lines: seq[string]
    start = a
    prefix = lead
  while true:
    let whole = prefix & s.source[s.tokens[start].first ..< s.tokens[b].after] & trail
    if not whole.isWide:
      lines.add whole
      return some(lines)
    var stop = -1
    for k in stops:
      if k < start: continue
      if (prefix & s.source[s.tokens[start].first ..< s.tokens[k].after]).isWide: break
      stop = k
    if stop < 0: return none(seq[string])
    lines.add prefix & s.source[s.tokens[start].first ..< s.tokens[stop].after]
    (start, prefix) = (stop + 1, margin)


func fallback(s: Scan; lead: string; a, b: int; trail: string; indent: int): Option[Laid] =
  ## Keep line breaks hand gave tokens `a` to `b`, else break their one line after operator.
  let hand = s.kept(lead, a, b, trail)
  if hand.isSome: return some(Laid(lines: hand.get, rule: Rule.WrappingCall))
  let operator = s.broken(lead, a, b, trail, indent)
  if operator.isNone: none(Laid)
  else: some(Laid(lines: operator.get, rule: Rule.WrappingOperator))


func isTrailed(s: Scan, o: int): bool =
  ## Decide whether call `(` at `o` carries mark of split hand wants (`isMarked`).
  ##   So call keeps one argument to line.
  s.isCallEligible(o) and s.isMarked(o)


func isHug(s: Scan, o: int): bool =
  ## Decide whether call `(` at `o` holds one argument, call spanning lines that hand hugs.
  ##   Its head is glued after `(`, and its `)` glued before `)` of `o` on one line.
  ##     E.g. `f(g(` … `))`.
  let items = s.items(o)
  if items.len != 1 or items[0].separator >= 0: return false
  let
    (first, last) = (items[0].first, items[0].last)
    inner = s.partners[last]
  s.tokens[first].first == s.tokens[o].after and
    s.tokens[last].after == s.tokens[s.partners[o]].first and inner > first and
    s.isMultiline(inner) and s.isCallEligible(inner) and s.isCallWhole(first, last)


func linesHand(s: Scan; lead: string; a, b: int; trail: string): Option[seq[string]] =
  ## Keep line breaks hand gave call of tokens `a` to `b`.
  ##   Each line moves as indent of its first moves.
  ##   Return `none` in these cases:
  ##     Tokens span one line.
  ##     They hold comment or token spanning lines.
  ##     They hold bracket spanning lines other than one call.
  ##     Line would cross `LINE_MAX`.
  let (line_first, line_last) = (s.tokens[a].line, s.lasts[b])
  if line_first == line_last: return none(seq[string])
  var spanning: seq[int]
  for k in a..b:
    let t = s.tokens[k]
    if t.kind == KindToken.Comment or s.lasts[k] > t.line: return none(seq[string])
    if t.kind == KindToken.Open and s.isMultiline(k): spanning.add k
  if spanning.len != 1 or not s.isCallEligible(spanning[0]): return none(seq[string])
  let shift = lead.indentWidth - s.lines[line_first].indentWidth
  var shaped = @[lead & s.lines[line_first][s.offset(a)..^1]]
  for line in line_first + 1 .. line_last:
    let
      text = s.lines[line]
      stop = if line == line_last: s.tokens[b].after - s.starts[line] else: text.len
      indent = text.indentWidth + shift
    if indent < 0: return none(seq[string])
    shaped.add ' '.repeat(indent) & text[text.indentWidth ..< stop]
  shaped[^1].add trail
  if shaped.anyIt(it.isWide): none(seq[string]) else: some(shaped)


func layout(
  s: Scan; lead: string; a, b: int; trail: string; indent: int; is_argument: bool
): Option[Laid] =
  ## Lay out tokens `a` to `b` between lead and trail as X.3 wraps calls.
  ##   Return `none` where rule leaves them as written.
  ##   Layout takes first of these that holds:
  ##     One line, where they fit.
  ##     Line breaks hand gave call, where each line fits and only that call spans lines
  ##         (`linesHand`).
  ##     Split of outermost call crossing `LINE_MAX`, one argument to line, each laid out again.
  ##     Wrapping hand gave, re-indented.
  ##     Line breaks after operator, which split that fits no line falls back on too.
  ##   Split writes comma after each argument but last, so it joins again once it fits.
  ##     It writes one after last too where hand marked call.
  ##   Call spanning lines with comma after its last argument is never joined (`isTrailed`).
  ##     Outermost call spanning lines splits instead.
  ##     Call hand hugs around it keeps its hug (`isHug`), so `x.add(Y(` … `))` keeps `))`.
  ##   Argument splits its crossing call only where that call is whole argument.
  ##   Expression holding call has no one split.
  ##     So its hand wrapping stays, or it breaks after operator, or call is left.
  ##   Bracket spanning lines that no call opens is never joined.
  ##     Outermost call spanning lines splits around it instead.
  var
    target = -1
    is_trailed = false
  for k in a..b:
    if s.tokens[k].kind == KindToken.Open and s.isTrailed(k): is_trailed = true
  if s.isFlattenable(a, b) and not is_trailed:
    let
      flat = s.flatten(a, b)
      one = lead & flat.text & trail
      start = lead.width
    if not one.isWide: return some(Laid(lines: @[one], rule: Rule.WrappingCall))
    let hand = s.linesHand(lead, a, b, trail)
    if hand.isSome: return some(Laid(lines: hand.get, rule: Rule.WrappingCall))

    # Find outermost bracket crossing `LINE_MAX`, else last one before it ending line.
    var
      k = a
      open_last = -1
    while k <= b:
      let p = s.partners[k]
      if s.tokens[k].kind == KindToken.Open and p > k and p <= b:
        if start + flat.opens[k - a] < LINE_MAX:
          open_last = k
          if start + flat.closes[p - a] > LINE_MAX:
            target = k
            break
        k = p
      inc k
    if target < 0 and open_last >= 0 and
        (s.partners[open_last] == b or s.isRunClosing(s.partners[open_last] + 1, b)):
      target = open_last
  else:
    var k = a
    while k <= b:
      if s.tokens[k].kind == KindToken.Open and s.partners[k] > k and s.partners[k] <= b:
        if s.isMultiline(k):
          target = k
          break
        k = s.partners[k]
      inc k
  if target < 0 or not s.isCallEligible(target) or not s.isFlattenable(a, target):
    return s.fallback(lead, a, b, trail, indent)
  if is_argument and not s.isCallWhole(a, b): return s.fallback(lead, a, b, trail, indent)

  # Split call: head through `(`, one argument to line, `)` opening closing line.
  block split:
    let
      c = s.partners[target]
      arguments = s.items(target)
      closer = ' '.repeat(indent) & ")"
      is_marked = s.isTrailed(target)
    if arguments.len == 0: break split
    if c == b and s.isHug(target):
      let hug = s.layout(
        lead & s.flatten(a, target).text,
        arguments[0].first,
        arguments[0].last,
        ")" & trail,
        indent,
        is_argument = true,
      )
      if hug.isSome: return hug
    var lines = @[lead & s.flatten(a, target).text]
    for k, item in arguments:
      let
        comma = if k < arguments.high or is_marked: "," else: ""
        argument = s.layout(
          ' '.repeat(indent + STEP_INDENT),
          item.first,
          item.last,
          comma,
          indent + STEP_INDENT,
          is_argument = true,
        )
      if argument.isNone: break split
      lines.add argument.get.lines
    if c == b: lines.add closer & trail
    else:
      if s.tokens[c + 1].line != s.tokens[c].line: break split
      let
        gap = s.source[s.tokens[c].after ..< s.tokens[c + 1].first]
        rest = s.layout(closer & gap, c + 1, b, trail, indent, is_argument)
      if rest.isNone: break split
      lines.add rest.get.lines
    if lines.anyIt(it.isWide): break split
    return some(Laid(lines: lines, rule: Rule.WrappingCall))

  # Break at operator where split fits no line.
  let operator = s.broken(lead, a, b, trail, indent)
  if operator.isSome: some(Laid(lines: operator.get, rule: Rule.WrappingOperator))
  else: none(Laid)


func rewritesCall(s: Scan): seq[Rewrite] =
  ## Lay out each region calls span: line call opens on to line it closes on, or one wide line.
  ##   Region rewritten is passed whole.
  ##   Region kept or left is read again from its next line.
  ##     So call inside hand-shaped list or inside call left as written is still read.
  var
    firsts = newSeqWith(s.lines.len, -1)
    line = 0
  for k in 0 ..< s.tokens.len:
    if s.isLineFirst(k) and firsts[s.tokens[k].line] < 0: firsts[s.tokens[k].line] = k
  while line < s.lines.len:
    let first = firsts[line]
    if first < 0:
      inc line
      continue

    # Region reaches last line every bracket and token opened inside it reaches.
    var
      line_last = line
      k = first
    while k < s.tokens.len and s.tokens[k].line <= line_last:
      line_last = max(line_last, s.lasts[k])
      if s.tokens[k].kind == KindToken.Open and s.partners[k] > k:
        line_last = max(line_last, s.tokens[s.partners[k]].line)
      inc k
    if line_last == line and not s.lines[line].isWide:
      inc line
      continue
    let
      indent = s.lines[line].indentWidth
      laid = s.layout(' '.repeat(indent), first, k - 1, "", indent, is_argument = false)
    if laid.isSome and laid.get.lines != s.lines[line .. line_last]:
      result.add Rewrite(first: line, last: line_last, lines: laid.get.lines, rule: laid.get.rule)
      line = line_last + 1
    else: inc line


func checkCalls*(path, source: string): seq[Report] =
  ## Report call laid out against X.3 and STYLE.md §5.
  ##   Report line no call split fits that breaks after operator too.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  let s = source.scan
  for rewrite in s.rewritesCall:
    if rewrite.rule == Rule.WrappingOperator:
      result.add initReport(
        path,
        rewrite.first + 1,
        rewrite.rule,
        "Line fitting nowhere breaks after its operator of lowest precedence; got `" &
          $s.lines[rewrite.first].width & "` characters.",
        help = "break the line after its operator of lowest precedence",
      )
    else:
      result.add initReport(
        path,
        rewrite.first + 1,
        rewrite.rule,
        "Call stays on its line where it fits, else takes one argument to line; got `" &
          $(rewrite.last - rewrite.first + 1) & "` lines.",
        expected = some($rewrite.lines.len),
        help = "keep the call on its line where it fits, else put one argument on each line",
      )


func fixCalls*(path, source: string): Fix =
  ## Rewrite each call check reports, and each operator break, pass after pass until none is
  ##     left.
  result.source = source
  for pass in 1 .. PASSES_MAX:
    let rewrites = result.source.scan.rewritesCall
    if rewrites.len == 0: break
    result = result.chain(applied(path, result.source, rewrites))



#[ Continuation Indent ]#

func isOpening(s: Scan, k: int): bool =
  ## Decide whether line-first token `k` opens expression.
  ##   Token opens expression where code token before it, comments aside, ends no line on operator.
  var j = k - 1
  while j >= 0 and s.tokens[j].kind == KindToken.Comment: dec j
  j < 0 or s.lasts[j] == s.tokens[k].line or not s.isContinuing(j)


func shiftsContinuation(s: Scan, held: Held): seq[Shift] =
  ## Re-indent each line of expression past its statement line, `STEP_CONTINUATION` past that line.
  ##   All lines move alike, one rewrite to each line.
  ##   Expression holding line whose indent would widen held line is left whole.
  ##     So lines of one expression never part.
  ##   Expression whose first piece opens statement line after bracket or comma (`isOwnLine`) takes
  ##       no step.
  ##     Every line takes indent of that line.
  ##   Statement line is line expression opens on.
  ##     Or it is line whose `=` ends it, where value opens on next line (`bindingOpened`) and goes
  ##         on after operator.
  ##       Such chain takes one indent, first line included.
  ##     Value of other shape there keeps one level under its statement, and stays as written.
  ##       E.g. split call, `if` expression or value of one line.
  ##   Run of continuations is read whole where these hold:
  ##     No token spans lines.
  ##     Each line but last ends at depth first line opens at.
  ##     Each line but last closes no bracket opened before it.
  ##     Last leaves none open.
  ##   Value is read where no token spans its lines and no comment line stands in it.
  var
    firsts = newSeqWith(s.lines.len, -1)  # Line-first token of each line.
    opened: seq[int]  # Brackets open after each token.
    depth = 0
  for k, t in s.tokens:
    if s.isLineFirst(k) and firsts[t.line] < 0: firsts[t.line] = k
    if t.kind == KindToken.Open: inc depth
    elif t.kind == KindToken.Close: depth = max(depth - 1, 0)
    opened.add depth
  for k, t in s.tokens:
    if firsts[t.line] != k or t.kind == KindToken.Comment or not s.isOpening(k): continue

    # Walk lines while each next one continues; read run whole.
    var run = @[k]
    while t.line + run.len < s.lines.len:
      let next = firsts[t.line + run.len]
      if next < 0 or s.continued(next).isNone: break
      run.add next
    if run.len == 1: continue
    let
      statement = s.bindingOpened(k)
      floor = if k == 0: 0 else: opened[k - 1]
    var after = run[^1]
    while after < s.tokens.len and s.tokens[after].line == s.tokens[run[^1]].line: inc after
    var is_read = opened[after - 1] <= floor
    for j in k ..< after:
      if s.lasts[j] > s.tokens[j].line: is_read = false
      if j < run[^1] and opened[j] < floor: is_read = false
    for first in run[1 .. ^1]:
      if opened[first - 1] != floor: is_read = false
    if not is_read: continue

    # Plan indent of each line of run: past statement line, at line first piece opens, or past
    #     line `=` ends.
    var
      planned: seq[(int, int)]  # Line and its indent.
      step = STEP_CONTINUATION
    if statement.isNone:
      if s.isOwnLine(k, s.continued(run[1]).get): step = 0
      let wanted = s.lines[t.line].indentWidth + step
      for first in run[1 .. ^1]: planned.add (s.tokens[first].line, wanted)
    else:
      # Value runs down while code opens line at its own indent or deeper; chain must be all of it.
      let
        wanted = s.lines[statement.get].indentWidth + STEP_CONTINUATION
        base = s.lines[t.line].indentWidth
      var
        last = t.line
        line = t.line + 1
      while line < s.lines.len:
        let first = firsts[line]
        if first < 0:
          # Blank line passes; line inside token spanning lines leaves value unread.
          if s.lines[line].strip.len > 0:
            is_read = false
            break
          inc line
          continue
        if s.lines[line].indentWidth < base: break
        if s.tokens[first].kind == KindToken.Comment:
          # Comment ends value, unless code at its depth follows.
          var next = line
          while next < s.lines.len and
              (firsts[next] < 0 or s.tokens[firsts[next]].kind == KindToken.Comment):
            inc next
          if next < s.lines.len and s.lines[next].indentWidth >= base: is_read = false
          break
        last = line
        inc line
      var stop = k
      while stop < s.tokens.len and s.tokens[stop].line <= last:
        if s.lasts[stop] > s.tokens[stop].line: is_read = false
        inc stop
      if s.tokens[run[^1]].line != last: is_read = false
      if not is_read: continue
      for first in run: planned.add (s.tokens[first].line, wanted)

    # Set each line to its indent, or none where held line would widen.
    var shifts: seq[Shift]
    for (line, indent) in planned:
      let
        text = s.lines[line]
        shaped = ' '.repeat(indent) & text[text.indentWidth .. ^1]
        rewrite = Rewrite(first: line, last: line, lines: @[shaped], rule: Rule.IndentContinuation)
      if shaped == text: continue
      if held.isHeld(line + 1) and shaped.isWide and not text.isWide:
        shifts.setLen(0)
        break
      shifts.add Shift(rewrite: rewrite, step: step)
    result.add shifts


func liftsHead(s: Scan, held: Held): seq[Lift] =
  ## Re-indent continuation lines of each block head, so head reads apart from body (STYLE.md §5).
  ##   Re-indent them only where head's line right above its body stands at body's indent.
  ##   Every such line moves by one step.
  ##     So shallowest takes `STEP_CONTINUATION` past head's first line, and hand's shape of rest
  ##         stays.
  ##   Head whose line would widen held line is left whole.
  ##   Head opens line with `KEYWORDS_HEAD`, ending on `:`, or `KEYWORDS_SIGNATURE`, ending on `=`.
  ##     It ends at depth it opens at.
  ##     Each line before ends inside bracket, or on binary operator or comma.
  ##   Body is next code line, deeper than head.
  ##   Head holding comment line or token spanning lines stays.
  var firsts = newSeqWith(s.lines.len, -1)  # Line-first token of each line.
  for k in 0 ..< s.tokens.len:
    if s.isLineFirst(k) and firsts[s.tokens[k].line] < 0: firsts[s.tokens[k].line] = k
  for k, t in s.tokens:
    if firsts[t.line] != k: continue
    let
      word = s.spelling(k)
      is_signature = word in KEYWORDS_SIGNATURE
    if word notin KEYWORDS_HEAD and not is_signature: continue

    # Walk head to its line-ending `:` or `=` at depth it opens at; anything else ends no head.
    var
      depth = 0
      m = k
      last = -1  # Last line of head.
    while m < s.tokens.len:
      let tm = s.tokens[m]
      if tm.kind == KindToken.Comment:
        inc m
        continue
      if s.lasts[m] > tm.line: break
      if tm.kind == KindToken.Open: inc depth
      elif tm.kind == KindToken.Close: dec depth
      if depth < 0: break
      if s.isLineLast(m) and depth == 0:
        let text = s.spelling(m)
        if (is_signature and text == "=") or (not is_signature and text == ":"):
          last = tm.line
          break
        if tm.kind != KindToken.Comma and not s.isContinuing(m): break
      inc m
    if last <= t.line: continue

    # Body: next code line, deeper than head; head's last line at its indent lifts.
    var body = last + 1
    while body < s.lines.len and
        (firsts[body] < 0 or s.tokens[firsts[body]].kind == KindToken.Comment):
      if firsts[body] < 0 and s.lines[body].strip.len > 0: break
      inc body
    if body >= s.lines.len or firsts[body] < 0: continue
    let (base, deep) = (s.lines[t.line].indentWidth, s.lines[body].indentWidth)
    if deep <= base or s.lines[last].indentWidth != deep: continue
    var shallowest = high(int)
    for line in t.line + 1 .. last:
      if firsts[line] < 0 or s.tokens[firsts[line]].kind == KindToken.Comment:
        shallowest = -1
        break
      shallowest = min(shallowest, s.lines[line].indentWidth)
    let step = base + STEP_CONTINUATION - shallowest
    if shallowest < 0 or step <= 0: continue

    # Move each line by one step, or none where held line would widen.
    var lifts: seq[Lift]
    for line in t.line + 1 .. last:
      let
        text = s.lines[line]
        shaped = ' '.repeat(text.indentWidth + step) & text[text.indentWidth .. ^1]
        rewrite = Rewrite(first: line, last: line, lines: @[shaped], rule: Rule.IndentContinuation)
      if held.isHeld(line + 1) and shaped.isWide and not text.isWide:
        lifts.setLen(0)
        break
      lifts.add Lift(rewrite: rewrite, base: base)
    result.add lifts


func checkContinuations*(path, source: string): seq[Report] =
  ## Report line of expression past its statement line at other indent than STYLE.md §5 gives.
  ##   Line whose indent would widen it is among them, so finding stays where fixer holds line.
  ##   Report line of block head that continuations leave at body's indent too (`liftsHead`).
  let
    s = source.scan
    shifts = s.shiftsContinuation(Held())
    moved = applied(path, source, shifts.mapIt(it.rewrite)).source.scan
    reported = shifts.mapIt(it.rewrite.first)
  for lift in moved.liftsHead(Held()):
    let line = lift.rewrite.first
    if line in reported: continue
    result.add initReport(
      path,
      line + 1,
      Rule.IndentContinuation,
      "Line of block head right above its body takes " & $STEP_CONTINUATION & " spaces more " &
          "than head's first line, so it stands apart from body; got `" &
          $(s.lines[line].indentWidth - lift.base) & "`.",
      expected = some($STEP_CONTINUATION),
      help = "indent the line " & $STEP_CONTINUATION & " spaces more than the first line of " &
        "the head",
    )
  for shift in shifts:
    let
      line = shift.rewrite.first
      relative = s.lines[line].indentWidth - shift.rewrite.lines[0].indentWidth + shift.step
      message =
        if shift.step == 0:
          "Line of expression whose first piece opens its own line takes no spaces more than " &
              "that line; got `" & $relative & "`."
        else:
          "Line of expression past its statement line takes " & $STEP_CONTINUATION & " spaces " &
              "more than that line; got `" & $relative & "`."
    result.add initReport(
      path,
      line + 1,
      Rule.IndentContinuation,
      message,
      expected = some($shift.step),
      help =
        if shift.step == 0: "indent the line no deeper than the line where its first piece opens"
        else: "indent the line " & $STEP_CONTINUATION & " spaces more than its statement line",
    )


func fixContinuations(path, source: string; held: Held): Fix =
  ## Re-indent each line check reports, but held line its indent would widen.
  ##   Continuations go first, then block heads of text they leave.
  ##     So head reads indent continuation gave it.
  ##   Each rewrite keeps its line, so held lines keep their numbers between both stages.
  result = applied(path, source, source.scan.shiftsContinuation(held).mapIt(it.rewrite))
  result = result.chain(applied(path, result.source, result.source.scan.liftsHead(held).mapIt(
    it.rewrite
  )))


const STEPS_WRAPPING*: array[4, Step] = [
  guarded(fixSeparators),
  guarded(fixSignatures),
  guarded(fixCalls),
  widening(fixContinuations),
]
  ## List wrapping fixers in order they run.
  ##   Separators come first, since layouts join groups with separator they read.
  ##   Continuations come after calls, since these hold:
  ##     Hand's line breaks that call layout keeps move with their argument.
  ##     Same round sets their indent.


func fixWrapping*(path, source: string): Fix =
  ## Rewrite separators, signatures, calls, then continuations, each line held.
  result.source = source
  for step in STEPS_WRAPPING: result = result.chain(step.run(path, result.source, EVERY))
