## Enforce parentheses where reader may misread precedence of condition (Article X.4).
##   Fix what parser's own grouping settles (`koch fix`).
##   Condition mixing `and` with `or`:
##     Each run of operands `and` joins, between two `or` (or `xor`), takes parentheses.
##     Parser already groups it so, since `and` binds tighter than `or`.
##     So parentheses move no reading: `a and b or c` becomes `(a and b) or c`.
##   `not` over binary expression: check alone, no fixer. Nim reads `not a == b` as
##       `(not a) == b`, so which parentheses are right depends on intent, and reading holds it.
##     Operator binding looser than comparison (`and`, `or`) reads as reader expects, and is
##         no finding.
##   Expression is read on tokens (`tokens.nim`), at one bracket depth, between delimiters:
##     Comma, semicolon, `:`, `=` or bracket.
##     Keyword opening statement or branch (`if`, `return`, …).
##     `in` of `for` head.
##     Operator binding looser than `or` (arrow, assignment, `@`, `?`).
##     Line break that ends statement.
##   Command call (`check a and b or c`) holds expression after its head: two operands apart by
##       space, no operator between.
##   Operator precedence is lexer's (Nim manual, Operators; `getPrecedence` of
##       `compiler/lexer.nim`).
##     Precedence comes from first character, keyword, and `=` or arrow ending.
##     Glyph opening operator binds as `+` where lexer files it so (`GLYPHS_PLUS`), else as `*`.
##     Conditions read only whether operator binds looser than `or`, as `or`, as `and`, or tighter.
##     Operator break of `wrapping.nim` reads every level.
##   Checks and fixer share one reading (`mixtures`), so each rule is written once (Article II.1).
##   Elements of one depth (`elements`) are exported.
##     It is so since message shape reads operators of its value there (`messages.nim`).
##   Expressions of each depth (`segments`, `tailCommand`) are exported too.
##     Join of interpolations reads them by precedence.
##
##   Cost: scanner, never parser.
##     Command call nested inside operand (`a and f b or c`) reads from its last head.
##     So such expression may stay unreported.
##   Fixer is widener (`reports.nim`).
##     Off held lines, it writes parentheses that widen line past `LINE_MAX`.
##       Chain wraps line after.
##     On held line, parentheses that would widen narrow line stay to hand, finding and all.
##       Same holds in two-argument form of fixer.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, unicode]
import ./[form, reports, tokens]


type  #  Define elements of expression, and mixtures that X.4 parenthesises.
  KindElement* {.pure.} = enum  ## Define what one element of expression is to its neighbours.
    Operand  ## Name, literal or bracket group, with call, index and field glued after it.
    Binary  ## Mark operator between two operands.
    Prefix  ## Mark operator before its operand.
    Delimiter  ## Mark token ending expression: separator, `:`, `=`, statement keyword.

  Element* = object  ## Define one element of expression: tokens it spans, kind, precedence.
    first*: int  ## Locate first token by index.
    last*: int  ## Locate last token by index; closing bracket where element ends in one.
    kind*: KindElement
    precedence*: int  ## Rank operator by precedence; `-1` for any other kind.

  Mixture = object  ## Define runs of `and` that one expression mixing `and` with `or` holds.
    runs: seq[(int, int)]  ## Bound each run to parenthesise by first and last token.
    got: string  ## Quote expression as written, cut to `RUNES_EXCERPT`.

  Negation = object  ## Define `not` whose operand binary operator follows.
    line: int  ## Locate `not` by zero-based line.
    got: string  ## Quote `not`, operand and operator, as written.


const  #  Rank operators by how tightly they bind.
  PRECEDENCE_OR = 3  ## Rank `or` and `xor` (Nim manual, Operators).
  PRECEDENCE_AND = 4  ## Rank `and`.
  PRECEDENCE_COMPARISON = 5  ## Rank `==`, `in`, `is` and `of`, tightest `not` misleads.
  LUT_PRECEDENCE_BY_KEYWORD = [
    ("or", 3), ("xor", 3), ("and", 4), ("in", 5), ("notin", 5), ("is", 5), ("isnot", 5),
    ("of", 5), ("as", 5), ("div", 9), ("mod", 9), ("shl", 9), ("shr", 9),
  ]
    ## List keywords lexer reads as binary operators, with their precedence.
  LUT_PRECEDENCE_BY_FIRST = [
    ('$', 10), ('^', 10), ('*', 9), ('%', 9), ('\\', 9), ('/', 9), ('~', 8), ('+', 8),
    ('-', 8), ('|', 8), ('&', 7), ('.', 6), ('=', 5), ('<', 5), ('>', 5), ('!', 5), ('@', 2),
    (':', 2), ('?', 2),
  ]
    ## Rank symbol operator by its first character (Nim manual, Operators).
  ARROWS = ["->", "~>", "=>"]  ## List endings of arrow-like operator, which binds loosest.
  GLYPHS_PLUS = ["±", "∨", "∪", "⊔", "⊕", "⊖", "⊞", "⊟"]
    ## List glyphs lexer files with `+` (`unicodeOprLen`); every other glyph binds as `*`.
  PRECEDENCE_PLUS = 8  ## Rank `+`, and operator opening with glyph of `GLYPHS_PLUS`.
  PRECEDENCE_TIMES = 9  ## Rank `*`, and operator opening with any other glyph.
  COMPARING_FIRST = {'<', '>', '!', '=', '~', '?'}
    ## List first characters whose operator ending with `=` compares rather than assigns.
  KEYWORDS_STATEMENT = [
    "asm", "bind", "block", "break", "case", "const", "continue", "converter", "defer",
    "discard", "do", "elif", "else", "except", "export", "finally", "for", "from", "func",
    "if", "import", "include", "iterator", "let", "macro", "method", "mixin", "proc", "raise",
    "return", "template", "try", "using", "var", "when", "while", "yield",
  ]
    ## List keywords opening statement, branch or expression, which bound expression around them.
  KEYWORDS_OPERAND = ["addr", "cast", "false", "nil", "static", "true", "type"]
    ## List keywords and words standing as operands.
    ##   Nim reads `addr`, `static` and `type` as names of routines inside expression.
    ##   `cast` opens operand that holds its type and value (`elements`).
  RUNES_EXCERPT = 40  ## Bound runes of expression echoed in finding.


func precedenceOperator(t: Token, source: string): Option[int] =
  ## Read precedence of operator token; none where token is no binary operator.
  let text = t.spelling(source)
  if t.kind == KindToken.Word:
    for (keyword, precedence) in LUT_PRECEDENCE_BY_KEYWORD:
      if text == keyword: return some(precedence)
    return none(int)
  if t.kind != KindToken.Operator: return none(int)
  if ARROWS.anyIt(text.endsWith(it)): return some(0)
  if text.len > 1 and text.endsWith("=") and text[0] notin COMPARING_FIRST: return some(1)
  for (first, precedence) in LUT_PRECEDENCE_BY_FIRST:
    if text[0] == first: return some(precedence)
  some(if GLYPHS_PLUS.anyIt(text.startsWith(it)): PRECEDENCE_PLUS else: PRECEDENCE_TIMES)


func isTokenOperand(tokens: openArray[Token], k: int, source: string): bool =
  ## Decide whether token `k` stands as operand.
  ##   Operand is name, literal, quoted name, `nil`, or keyword glued after `.`.
  ##     Keyword there names field (`x.type`).
  let t = tokens[k]
  case t.kind
  of KindToken.Quoted, KindToken.Number, KindToken.Text, KindToken.Character: true
  of KindToken.Word:
    let is_field = k > 0 and tokens[k - 1].spelling(source) == "." and
      tokens[k - 1].after == t.first
    t.spelling(source) in KEYWORDS_OPERAND or not t.isKeyword(source) or is_field
  else: false


func elements*(
  tokens: openArray[Token]; partners: openArray[int]; first, last: int; source: string
): seq[Element] =
  ## Read tokens `first` to `last` of one bracket depth as elements.
  ##   Bracket group, and `.` with name, glued after operand join it as call, index or field.
  ##     String glued after name joins it too, as raw string `r"x"` and call `fmt"x"`.
  var k = first
  while k <= last:
    let t = tokens[k]
    if t.kind == KindToken.Comment:
      inc k
      continue
    var e = Element(first: k, last: k, kind: KindElement.Delimiter, precedence: -1)
    let
      previous = if result.len > 0: result[^1] else: Element(kind: KindElement.Delimiter)
      is_after_operand = previous.kind == KindElement.Operand
    if t.kind == KindToken.Open:
      e.last = if partners[k] > k and partners[k] <= last: partners[k] else: last
      let is_glued = is_after_operand and tokens[previous.last].after == t.first
      if t.spelling(source) notin ["(", "[", "{"]: e.kind = KindElement.Delimiter
      elif is_glued:
        result[^1].last = e.last
        k = e.last + 1
        continue
      else: e.kind = KindElement.Operand
    elif t.spelling(source) == "." and is_after_operand and k < last and
        tokens[previous.last].after == t.first and tokens[k + 1].first == t.after and
        tokens[k + 1].kind in {KindToken.Word, KindToken.Quoted}:
      # Field or method glued after operand joins it, as call and index do.
      result[^1].last = k + 1
      k += 2
      continue
    elif t.kind == KindToken.Text and is_after_operand and
        tokens[previous.last].kind == KindToken.Word and tokens[previous.last].after == t.first:
      result[^1].last = k
      inc k
      continue
    elif tokens.isTokenOperand(k, source):
      e.kind = KindElement.Operand
      if t.spelling(source) == "cast":
        # Space can stand before either bracket, as in `cast [T] (x)`.
        for _ in 1..2:
          if e.last < last and partners[e.last+1] > e.last: e.last = min(partners[e.last+1], last)
    elif t.kind == KindToken.Word and t.spelling(source) == "not":
      e.kind = KindElement.Prefix
    elif t.kind in {KindToken.Operator, KindToken.Word} and t.precedenceOperator(source).isSome:
      let
        text = t.spelling(source)
        is_spaced_before = k > 0 and tokens[k - 1].after < t.first
        is_glued_after = k < last and tokens[k + 1].first == t.after
        is_prefix = not is_after_operand or (is_spaced_before and is_glued_after and
          t.kind == KindToken.Operator and text != ".")
      if text in [":", "="]: e.kind = KindElement.Delimiter
      elif is_prefix and t.kind == KindToken.Operator: e.kind = KindElement.Prefix
      elif is_prefix: e.kind = KindElement.Delimiter
      else:
        e.kind = KindElement.Binary
        e.precedence = t.precedenceOperator(source).get
        if e.precedence < PRECEDENCE_OR: e.kind = KindElement.Delimiter
    result.add e
    k = e.last + 1


func isBreakStatement(tokens: openArray[Token], k: int, source: string): bool =
  ## Decide whether line break before token `k` ends statement.
  ##   Break ends statement where token before it is none of these:
  ##     Operator or keyword operator.
  ##     Separator.
  ##     Opening bracket.
  if k == 0 or tokens[k - 1].lineLast(source) == tokens[k].line: return false
  var previous = k - 1
  while previous > 0 and tokens[previous].kind == KindToken.Comment: dec previous
  let before = tokens[previous]
  if before.kind in {KindToken.Operator, KindToken.Comma, KindToken.Open}: return false
  before.precedenceOperator(source).isNone


func segments*(
  tokens: openArray[Token]; partners: openArray[int]; first, last: int; source: string
): seq[seq[Element]] =
  ## Split one bracket depth into expressions between delimiters, nested depths included.
  let elements = elements(tokens, partners, first, last, source)
  var
    segment: seq[Element]
    is_head_for = false
  for e in elements:
    let
      t = tokens[e.first]
      text = t.spelling(source)
      is_breaking = segment.len > 0 and first == 0 and tokens.isBreakStatement(e.first, source)
      is_keyword = t.kind == KindToken.Word and text in KEYWORDS_STATEMENT
      is_branch = t.kind == KindToken.Word and text == "of" and
        (e.first == 0 or tokens[e.first - 1].lineLast(source) < t.line)
      is_loop_in = is_head_for and t.kind == KindToken.Word and text == "in"
    if text == "for": is_head_for = true
    if is_loop_in or text == ":": is_head_for = false
    if e.kind == KindElement.Delimiter or is_keyword or is_branch or is_loop_in or is_breaking:
      if segment.len > 0: result.add segment
      segment = @[]
      if not (e.kind == KindElement.Delimiter or is_keyword or is_branch or is_loop_in):
        segment.add e
    else: segment.add e
  if segment.len > 0: result.add segment

  # Read every bracket group of this depth, glued or not, as depths of their own.
  var k = first
  while k <= last:
    if tokens[k].kind == KindToken.Open and partners[k] > k and partners[k] <= last:
      result.add segments(tokens, partners, k + 1, partners[k] - 1, source)
      k = partners[k]
    inc k


func isArgument*(elements: openArray[Element], k: int): bool =
  ## Decide whether element `k` opens argument of command call, i.e. stands after operand.
  ##   Element is operand, or prefix operator glued to its own operand.
  ##   Space parts both, since `elements` joins what stands glued after operand.
  k in 1..elements.high and elements[k-1].kind == KindElement.Operand and
      elements[k].kind in {KindElement.Operand, KindElement.Prefix}


func tailCommand*(segment: seq[Element]): seq[Element] =
  ## Read expression command call holds after its last head.
  ##   Expression is element after two operands apart by space with no operator between.
  ##   Or it is element after operand and prefix operator spaced so.
  var start = 0
  for j in 1 ..< segment.len:
    if segment.isArgument(j): start = j
  segment[start .. ^1]


func excerpt(source: string; tokens: openArray[Token]; first, last: int): string =
  ## Echo tokens `first` to `last` as written, lines joined, cut to `RUNES_EXCERPT`.
  let text = strutils.splitWhitespace(source[tokens[first].first ..< tokens[last].after]).join(" ")
  if text.runeLen <= RUNES_EXCERPT: text else: text.runeSubStr(0, RUNES_EXCERPT) & "…"


func mixtures(source: string): seq[Mixture] =
  ## Find each expression mixing `and` with `or`, and runs of `and` in it to parenthesise.
  let
    tokens = source.tokens
    partners = tokens.partners
  if tokens.len == 0: return
  for segment in segments(tokens, partners, 0, tokens.high, source):
    let expression = segment.tailCommand
    if expression.len == 0: continue
    let
      is_or = expression.anyIt(it.kind == KindElement.Binary and it.precedence == PRECEDENCE_OR)
      is_and = expression.anyIt(it.kind == KindElement.Binary and it.precedence == PRECEDENCE_AND)
    if not (is_or and is_and): continue
    var
      mixture = Mixture(got: excerpt(source, tokens, expression[0].first, expression[^1].last))
      run_first = 0
      is_read = true  # Each run opens on operand and ends on one, or expression is unread.
    for j in 0 .. expression.len:
      let is_end = j == expression.len or
          (expression[j].kind == KindElement.Binary and expression[j].precedence == PRECEDENCE_OR)
      if not is_end: continue
      let run = expression[run_first ..< j]
      run_first = j + 1
      if run.len == 0 or run[0].kind == KindElement.Binary or run[^1].kind != KindElement.Operand:
        is_read = false
        break
      if run.anyIt(it.kind == KindElement.Binary and it.precedence == PRECEDENCE_AND):
        mixture.runs.add (run[0].first, run[^1].last)
    if is_read: result.add mixture


func checkMixtures*(path, source: string): seq[Report] =
  ## Report expression mixing `and` with `or` without parentheses around each `and` (X.4).
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  let tokens = source.tokens
  for mixture in source.mixtures:
    let
      (first, last) = mixture.runs[0]
      (column, span) = source.placedIn(tokens[first].first, tokens[last].after)
    result.add initReport(
      path,
      tokens[first].line + 1,
      Rule.AndWithOr,
      "Condition mixing `and` with `or` parenthesises each `and`; got `" & mixture.got & "`.",
      help = "put each run of `and` in parentheses",
      column = column,
      span = span,
    )


func fixMixtures*(path, source: string; held: Held): Fix =
  ## Parenthesise each run of `and` check reports, as parser groups it.
  ##   Leave run bare where held line would be wide.
  ##   Expression whose parentheses cannot all fit stays whole.
  let tokens = source.tokens
  var inserts: seq[(int, string)]
  for mixture in source.mixtures:
    var planned: seq[(int, string)]
    for (first, last) in mixture.runs:
      # String glued after call is argument of command, so `(` takes space there, and calls nothing.
      let is_glued = first > 0 and tokens[first-1].kind == KindToken.Close and
          tokens[first-1].after == tokens[first].first
      planned.add (tokens[first].first, if is_glued: " (" else: "(")
      planned.add (tokens[last].after, ")")
    var shaped = source
    for (at, text) in planned.sortedByIt(-it[0]): shaped.insert(text, at)
    let
      lines = tokens[mixture.runs[0][0]].line .. tokens[mixture.runs[^1][1]].lineLast(source)
      before = source.split('\n')
      after = shaped.split('\n')
    if lines.toSeq.anyIt(held.isHeld(it + 1) and after[it].isWide and not before[it].isWide):
      continue
    inserts.add planned
    result.fixed.add initReport(path, tokens[mixture.runs[0][0]].line + 1, Rule.AndWithOr)
  result.source = source
  for (at, text) in inserts.sortedByIt(-it[0]): result.source.insert(text, at)


func fixMixtures*(path, source: string): Fix =
  ## Parenthesise each run of `and` check reports, unless line would be wide.
  fixMixtures(path, source, EVERY)


func negations(source: string): seq[Negation] =
  ## Find each `not` whose operand binary operator binding as tight as comparison follows.
  let
    tokens = source.tokens
    partners = tokens.partners
  if tokens.len == 0: return
  for segment in segments(tokens, partners, 0, tokens.high, source):
    for j, e in segment:
      if e.kind != KindElement.Prefix or tokens[e.first].spelling(source) != "not": continue
      var operand = j + 1
      while operand < segment.len and segment[operand].kind == KindElement.Prefix: inc operand
      if operand + 1 >= segment.len or segment[operand].kind != KindElement.Operand: continue
      let after = segment[operand + 1]
      if after.kind != KindElement.Binary or after.precedence < PRECEDENCE_COMPARISON: continue
      if tokens[after.first].spelling(source) == ".": continue
      let stop = if operand + 2 < segment.len: segment[operand + 2].last else: after.last
      result.add Negation(line: tokens[e.first].line, got: excerpt(source, tokens, e.first, stop))


func checkNegations*(path, source: string): seq[Report] =
  ## Report `not` over binary expression without parentheses (X.4); reading holds fix.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  for negation in source.negations:
    result.add initReport(
      path,
      negation.line + 1,
      Rule.NotOverBinary,
      "`not` over binary expression takes parentheses, since Nim reads `not a == b` as " &
        "`(not a) == b`; got `" & negation.got & "`.",
      help = "put the expression that `not` reads in parentheses, as `not (a == b)`",
    )
