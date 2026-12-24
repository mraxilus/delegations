## Enforce spaces inside Nim expressions (Article X.9), and fix them (`koch fix`).
##   Spaces are list X.9 gives; every gap list names takes its count:
##   - binary operator and `=` take one space on each side; one ending its line takes one before;
##   - range operator (`..`, `..<`, `..^`) takes none.
##     It takes one on each side where piece beside it holds binary operator binding tighter
##         (`i + 1 ..< n`).
##     It takes one on each side too where glued tokens would merge (`1 .. ^1`, `0 .. -1`);
##   - power operator `^` takes none, since spaced it reads as operator on bits.
##     Where glued tokens would merge, its exponent takes parentheses instead (`a^(-b)`).
##     Nothing but prefix operator binds tighter, so its pieces never keep it apart;
##   - inside bracket `[…]` glued to operand before it, symbol binary operator takes none.
##     Such bracket is index, type or generic, which tokens cannot tell apart.
##     Symbol operator there takes none at any depth, range and its math among them.
##       E.g. `prev[i-1]`, `digits[i+1..<n]`, `a[f(x, y+1)]`.
##     Word operator keeps one each side, which tokeniser demands.
##     Glued tokens that would merge keep one.
##     Array literal standing alone is no such bracket.
##     Nor is generic list routine or type declares after its name, export marker or not.
##       E.g. `func pick[I: A | B]` (`isListDeclared`);
##   - prefix operator is glued to its operand, unless tokeniser demands one space (X.9);
##   - comma and semicolon take none before them and one after; colon of type, field or branch
##       likewise;
##   - bracket holds no space inside it, after opening or before closing;
##   - trailing comment takes two before its marker, which `form.nim` holds.
##   Reads tokens (`tokens.nim`), so string, character, comment and quoted name never trip it.
##     Gap between two tokens of one line is read; line break and indent are not.
##   Binary place: operator after operand, pragma or keyword of type class (`isLeftOperand`),
##       never first token of its line.
##     It is never first token since compiler reads operator opening line as no binary one.
##     Keyword operators (`and`, `div`, `in`, …) count; `not` and `as` never stand binary.
##   Lexer reads whether space stands before operator and whether one stands after, never how many.
##     Space before and none after reads prefix (`isUnary`), so `a -b` is call `a(-b)`.
##     Rule therefore rewrites only spacing whose reading cannot move:
##       Spaces on both sides or on neither (`a+b`, `a  + b`).
##       Operator ending its line, which lexer marks end and never prefix.
##     `a -b`, `a- b` and `a ⊖b` stay, and check reports none of them.
##   Range glued, as Architect ruled for X.9: `2..6`, `0..<n`.
##     Piece beside range runs, at its depth on its line, through these:
##       Operands and prefix operators.
##       Binary operators binding tighter than range (`precedence.nim`).
##         `..` binds at 6, `+` at 8, glyph at 8 or 9.
##     Looser operator, delimiter, bracket around it or command head ends piece (`isRangeApart`).
##     Piece holding tighter operator keeps spaces, since `i + 1..<n` reads as if range starts at 1.
##     Bracket group is operand, so spaces inside it count not.
##     Spacing moves no parse tree, as compiler confirms, so rewrite moves no reading.
##   Merge guard (`isMerging`):
##     Range keeps one space each side where operator glued to both neighbours lexes as other
##         tokens.
##       So `1 .. ^1` and `0 .. -1` stay.
##     Compound `1 ..^ 1` glues to `1..^1`, one operator still.
##     Range in prefix place (`a[.. 2]`) stays unread.
##   Prefix place: operator after anything but operand, which is where parser reads prefix node.
##     Spaces after it go, unless operator and operand glued lex as other tokens (`isMerging`).
##     There exactly one space stays, so fix never splits or merges token (Architect):
##       Operand opening with operator character, since `|∙ ⊖m` glued lexes one operator `|∙⊖`.
##         `- -x` glued lexes `--` too.
##       `-` before number, since `- 1` glued is literal `-1`, which `-128'i8` shows differs.
##   Gap is never closed where tokens would merge:
##     `(` before `.` (`(.` opens pragma).
##     `[` before `:` (`[:`).
##     `.` before `)` (`.)`).
##     Colon after operator (`*:`, `=:`).
##   `=` of definition, default, assignment or named argument:
##     Lexer reads `=` as no operator, so any spacing of it moves nothing.
##     `=` glued to operator character lexes as other operator (`=-`), which rule never reads.
##   Never read:
##     `::`, `.` and dot-like operators (`.?`), glued as field access.
##     Operators of `import`, `include`, `from` and `export`, whose `/` and `..` spell paths.
##     Export marker, i.e. `*` glued after name that declaration places, before anything but
##         operand.
##       Name is so placed where it does one of these:
##         Opens its line.
##         Follows declaration keyword.
##         Follows comma on line whose first name is marked.
##       Name inside expression is not, so `PI*(a + b)` multiplies.
##       `*` before `:` or `,` marks wherever name stands, since neither opens operand that
##           binary `*` takes.
##         E.g. `case is_read*: bool` and `of true: fixer*: Fixer`.
##
##   Cost: name opening continuation line reads as declared, so `a*(b)` opening line stays.
##   Cost: asymmetric spacing stays, and reading holds it; its fix is choice of meaning.
##   Cost: spaces aligning columns of hand-shaped table go; fence keeps them (`fixes.nim`, X.1).
##   Cost: `1 .. ^1` and `1..^1` both stay; which one is hand's choice.
##     It is so since fix spaces token lexer read, never splits nor merges it.
##   Cost: piece is read on range's line alone, so operator of piece on line before is unread.
##   Fixer is widener (`reports.nim`).
##     Off held line, it writes spacing that widens line past `LINE_MAX`.
##       Chain wraps line after.
##     On held line, spacing that would widen narrow line stays, finding and all.
##       Same holds in two-argument form of fixer.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, sets, strutils, unicode]
import ./[form, precedence, reports, tokens, views]


type  #  Define gap that X.9 rules, and edit that puts it right.
  Placement {.pure.} = enum  ## Define which rule of X.9 gap falls under, which decides its spaces.
    Binary  ## Pad binary operator with one space each side.
    Ending  ## Pad binary operator ending its line, range among them, with one space before it.
    Range  ## Place no space around range operator.
    RangeApart  ## Pad range whose piece binds tighter, or whose glued tokens merge, with one space.
    Power  ## Place no space around power operator `^`.
    PowerWrapped  ## Wrap exponent that glued would merge, with no space around power operator.
    Selector  ## Place no space around symbol operator inside bracket glued to operand.
    SelectorApart  ## Pad such operator, whose glued tokens merge, with one space.
    Prefix  ## Place no space after prefix operator.
    Apart  ## Place one space after prefix operator whose operand glued would merge with it.
    Equals  ## Pad `=` with one space each side.
    Comma  ## Place no space before comma, and one after it.
    Semicolon  ## Place no space before semicolon, and one after it.
    Colon  ## Place no space before colon, and one after it.
    Inner  ## Place no space inside bracket.

  Edit = object  ## Define one span of source to rewrite: gap and spaces it takes, or token wrapped.
    first: int  ## Locate span by byte offset.
    after: int  ## Bound span by byte offset after it.
    spaces: int  ## Count spaces span takes.
    text: string  ## Hold text after spaces: bracket of wrapped exponent with its token; else empty.

  Respacing = object  ## Define one breach of rule: line, gaps to rewrite, excerpt to echo.
    placement: Placement
    line: int  ## Locate breach by zero-based line.
    edits: seq[Edit]
    got: string  ## Quote breach with its neighbours, as written.


const  #  List operators and keywords by gap that each one takes.
  LUT_HELP_BY_PLACEMENT: array[Placement, string] = [
    "put one space on each side of the operator",
    "put one space before the operator",
    "remove each space around the range operator",
    "put one space on each side of the range operator",
    "remove each space around the power operator",
    "remove each space around the power operator, and put the exponent in parentheses",
    "remove each space around the operator",
    "put one space on each side of the operator",
    "glue the prefix operator to its operand",
    "put one space between the prefix operator and its operand",
    "put one space on each side of `=`",
    "remove the space before the comma, and put one space after it",
    "remove the space before the semicolon, and put one space after it",
    "remove the space before the colon, and put one space after it",
    "remove each space inside the bracket",
  ]
    ## Tell what reader does about gap of each placement.
  OPERATORS_KEYWORD = [
    "and", "div", "in", "is", "isnot", "mod", "notin", "of", "or", "shl", "shr", "xor",
  ]
    ## List keywords lexer reads as binary operators (`isOperator`); `not` and `as` stand otherwise.
  OPERATORS_RANGE = ["..", "..<", "..^"]  ## List range operators, glued unless apart (X.9).
  OPERATOR_POWER = "^"  ## Name power operator, glued unless tokens merge (X.9); not `^=` or `..^`.
  OPERATORS_IGNORED = ["::", ":", "."]
    ## List operator tokens of type, field and access, never spaced as operators.
  KEYWORDS_STATEMENT = ["export", "from", "import", "include"]
    ## List keywords opening statement whose operators spell module paths.
  KEYWORDS_DECLARATION = [
    "const", "converter", "func", "iterator", "let", "macro", "method", "proc", "template", "type",
    "using", "var",
  ]
    ## List keywords whose next name declares, so `*` glued after it marks export.
  KEYWORDS_CLASS = [
    "distinct", "enum", "func", "iterator", "object", "out", "proc", "ptr", "ref", "static",
    "tuple", "type", "var",
  ]
    ## List keywords that name type class by themselves, as `ptr | pointer` does.
  HEADS_GENERIC = [
    "converter", "func", "iterator", "macro", "method", "proc", "template", "type",
  ]
    ## List keywords whose head declares generic list after its name: declaration, never selector.
  BRACKETS_PLAIN = ["(", "[", "{"]
    ## List brackets that glue to dot or colon after them into one token, or before them from dot.
  RUNES_EXCERPT = 12  ## Bound runes of each neighbour echoed beside breach.


func tokensPath*(tokens: openArray[Token], partners: openArray[int], source: string): HashSet[int] =
  ## Collect tokens of `import`, `include`, `from` and `export` statements.
  ##   Brackets, and lines indented under statement's own, are included.
  var indents: seq[int]
  for line in source.split('\n'): indents.add line.indentWidth
  var k = 0
  while k < tokens.len:
    let
      t = tokens[k]
      is_opening = k == 0 or tokens[k - 1].line < t.line or tokens[k - 1].spelling(source) == ":"
    if not (is_opening and t.spelling(source) in KEYWORDS_STATEMENT):
      inc k
      continue
    var j = k
    while j < tokens.len and
        (tokens[j].line == t.line or indents[tokens[j].line] > indents[t.line]):
      result.incl j
      if tokens[j].kind == KindToken.Open and partners[j] > j:
        for m in j .. partners[j]: result.incl m
        j = partners[j]
      inc j
    k = j


func isLeftOperand(tokens: openArray[Token], k: int, source: string): bool =
  ## Decide whether operator after token `k` stands in binary place.
  ##   Beside end of operand, pragma and keyword of type class put it there.
  ##     E.g. `(string {.noSideEffect.} -> string)` and `ptr | pointer`.
  ##     Glued to its right, either operator reads as prefix, and compiler refuses file.
  let text = tokens[k].spelling(source)
  tokens.isOperandEnd(k, source) or text == ".}" or
      (tokens[k].kind == KindToken.Word and text in KEYWORDS_CLASS)


func isMarkerExport(tokens: openArray[Token], k: int, lasts: openArray[int], source: string): bool =
  ## Decide whether `*` at `k` stands where export marker may.
  ##   Marker may stand glued after name that does one of these:
  ##     Opens its line.
  ##     Follows declaration keyword.
  ##     Follows comma after name so marked.
  ##   Marker may stand too before `:` or `,`, which opens no operand.
  ##     E.g. on `case` field and field of branch.
  ##   Name inside expression declares nothing, so `*` after it multiplies.
  if tokens[k].spelling(source) != "*" or k == 0: return false
  let name = tokens[k - 1]
  if name.kind notin {KindToken.Word, KindToken.Quoted} or name.after != tokens[k].first:
    return false
  if k < tokens.high and tokens[k + 1].spelling(source) in [":", ","]: return true
  if k == 1 or lasts[k - 2] < name.line: return true
  let before = tokens[k - 2].spelling(source)
  if before in KEYWORDS_DECLARATION: return true
  before == "," and k >= 3 and tokens.isMarkerExport(k - 3, lasts, source)


func isMerging*(source: string, run: openArray[Token]): bool =
  ## Decide whether tokens of run glued lex as other tokens.
  ##   Result is one operator, as `|∙` and `⊖` lex `|∙⊖`, or one literal, as `-` and `1` lex `-1`.
  ##   Operator that ends on glyph takes no string glued after it, which Nim lexes as raw string.
  ##   Literal with suffix takes no glyph glued after it, which Nim lexes into suffix (`1'i8∧a`).
  ##   Binary operator is read with both its neighbours, so `i-1` stays three tokens.
  var spellings: seq[string]
  for k, t in run:
    spellings.add t.spelling(source)
    if k == 0: continue
    if t.kind == KindToken.Text and run[k-1].kind == KindToken.Operator and
        spellings[k-1][^1] >= '\x80':
      return true
    if t.kind == KindToken.Operator and run[k-1].kind == KindToken.Number and
        '\'' in spellings[k-1] and spellings[k][0] >= '\x80':
      return true
  let glued = spellings.join
  var lexed: seq[string]
  for t in glued.tokens: lexed.add t.spelling(glued)
  lexed != spellings


func excerpt(source: string; before, after: Token): string =
  ## Echo what stands between two tokens, with few runes of each.
  let
    left = source[before.first ..< before.after].runeSubStr(-RUNES_EXCERPT)
    right = source[after.first ..< after.after].runeSubStr(0, RUNES_EXCERPT)
  left & source[before.after ..< after.first] & right


func around(source: string, tokens: openArray[Token], k: int, spaces: int): seq[Edit] =
  ## Build edits setting gap on each side of token `k` to spaces.
  @[
    Edit(first: tokens[k - 1].after, after: tokens[k].first, spaces: spaces),
    Edit(first: tokens[k].after, after: tokens[k + 1].first, spaces: spaces),
  ]


func respacingGap(tokens: openArray[Token], k: int, source: string): Respacing =
  ## Read rule of list holding gap between tokens `k - 1` and `k`, where gap breaks it.
  ##   Edits are empty where no rule reads gap or gap holds it.
  let
    (a, b) = (tokens[k - 1], tokens[k])
    (left, right) = (a.spelling(source), b.spelling(source))
    gap = b.first - a.after
  var wanted = -1
  if a.kind == KindToken.Open:
    let is_merging = (left in BRACKETS_PLAIN and right.startsWith(".")) or
      (left == "[" and right.startsWith(":")) or
      (left == "{." and right.startsWith("."))  # Empty pragma, `{. .}`.
    if not is_merging: (wanted, result.placement) = (0, Placement.Inner)
  elif b.kind == KindToken.Close:
    if not (left.endsWith(".") and right in [")", "]", "}"]):
      (wanted, result.placement) = (0, Placement.Inner)
  elif a.kind == KindToken.Comma: (wanted, result.placement) = (1, Placement.Comma)
  elif b.kind == KindToken.Comma: (wanted, result.placement) = (0, Placement.Comma)
  elif a.kind == KindToken.Semicolon: (wanted, result.placement) = (1, Placement.Semicolon)
  elif b.kind == KindToken.Semicolon: (wanted, result.placement) = (0, Placement.Semicolon)
  elif a.kind == KindToken.Operator and left == ":":
    (wanted, result.placement) = (1, Placement.Colon)
  elif b.kind == KindToken.Operator and right == ":" and a.kind != KindToken.Operator:
    (wanted, result.placement) = (0, Placement.Colon)
  if wanted < 0 or gap == wanted: return
  result.line = b.line
  result.edits = @[Edit(first: a.after, after: b.first, spaces: wanted)]
  result.got = source.excerpt(a, b)


func column(source: string, at: int): int =
  ## Count bytes between start of line and offset.
  var k = at
  while k > 0 and source[k - 1] != '\n': dec k
  at - k


func isListDeclared(tokens: openArray[Token], k: int, source: string): bool =
  ## Decide whether `[` at `k` opens generic list that declaration names.
  ##   List stands after name, export marker optional, where name is one of these:
  ##     Name that routine keyword or `type` heads on its line.
  ##     Name that opens entry line of `type` section.
  ##       I.e. nearest line above at smaller indent opens with `type`.
  var j = k - 1
  if j > 0 and tokens[j].spelling(source) == "*" and tokens[j - 1].after == tokens[j].first:
    dec j
  if tokens[j].kind notin {KindToken.Word, KindToken.Quoted}: return false
  if j > 0 and tokens[j - 1].lineLast(source) == tokens[j].line:
    return tokens[j - 1].spelling(source) in HEADS_GENERIC

  # Name opens its line: read keyword of nearest line above at smaller indent.
  let indent = source.column(tokens[j].first)
  var m = j - 1
  while m >= 0:
    let is_first = m == 0 or tokens[m - 1].lineLast(source) < tokens[m].line
    if is_first and tokens[m].kind != KindToken.Comment and
        source.column(tokens[m].first) < indent:
      return tokens[m].spelling(source) == "type"
    dec m
  false


func elementsLine(
  tokens: openArray[Token]; partners: openArray[int]; k: int; source: string
): (seq[Element], Option[int]) =
  ## Read elements around token `k` on its line, at its depth, with index of element opening at `k`.
  ##   Index is none where no element opens there.
  ##   Bracket group of line is passed whole.
  ##   Comment or bracket opening or closing elsewhere ends reading.
  let line = tokens[k].line
  var first = k - 1
  while first >= 0 and tokens[first].line == line:
    let p = partners[first]
    if tokens[first].kind == KindToken.Close and p >= 0 and tokens[p].line == line:
      first = p - 1
    elif tokens[first].kind in {KindToken.Open, KindToken.Close, KindToken.Comment}: break
    else: dec first
  var last = k + 1
  while last < tokens.len and tokens[last].line == line:
    let p = partners[last]
    if tokens[last].kind == KindToken.Open and p > last and tokens[p].line == line:
      last = p + 1
    elif tokens[last].kind in {KindToken.Open, KindToken.Close, KindToken.Comment}: break
    else: inc last
  let
    elements = elements(tokens, partners, first + 1, last - 1, source)
    at = elements.mapIt(it.first).find(k)
  (elements, if at < 0: none(int) else: some(at))


func isRangeApart(
  tokens: openArray[Token]; partners: openArray[int]; k: int; source: string
): bool =
  ## Decide whether piece beside range at `k` holds binary operator binding tighter than range.
  ##   Piece is read on range's line, at its depth.
  ##   Bracket group is operand.
  ##   Looser operator, delimiter, bracket around it or command head ends piece.
  let (elements, found) = tokens.elementsLine(partners, k, source)
  if found.isNone or elements[found.get].kind != KindElement.Binary: return false

  # Walk out from range each way; first binary operator met inside piece decides.
  for direction in [-1, 1]:
    var m = found.get + direction
    while m >= 0 and m < elements.len:
      let
        e = elements[m]
        (outer, inner) = if direction < 0: (e, elements[m+1]) else: (elements[m-1], e)
        is_head = [outer, inner].isArgument(1)
      if is_head or e.kind == KindElement.Delimiter: break
      if e.kind == KindElement.Binary:
        if e.precedence > elements[found.get].precedence: return true
        break
      m += direction
  false


func exponentLast(
  tokens: openArray[Token]; partners: openArray[int]; k: int; source: string
): Option[int] =
  ## Read last token of exponent of power operator at `k`.
  ##   Exponent is prefix operators, then one operand with call, index or field glued after it.
  ##   Exponent stands on line of `k`.
  ##   Return none where exponent is command call or reads otherwise, or runs past line.
  let (elements, found) = tokens.elementsLine(partners, k, source)
  if found.isNone or elements[found.get].kind != KindElement.Binary: return none(int)
  var m = found.get + 1
  while m < elements.len and elements[m].kind == KindElement.Prefix: inc m
  if m >= elements.len or elements[m].kind != KindElement.Operand: return none(int)
  if elements.isArgument(m + 1): return none(int)
  let last = elements[m].last
  if tokens[last].kind == KindToken.Open: return none(int)

  # Bracket or field that goes on after line belongs to exponent, though its elements end there.
  #   So can operand after comment on same line, as argument of command call.
  var next = last + 1
  while next < tokens.high and tokens[next].kind == KindToken.Comment: inc next
  if next <= tokens.high:
    let
      t = tokens[next]
      is_on_line = t.line == tokens[last].line
    if t.spelling(source) == "." or
        (is_on_line and (t.kind == KindToken.Open or next > last + 1)):
      return none(int)
  some(last)



func respacings(source: string): seq[Respacing] =
  ## Find each gap breaking X.9 list whose rewrite moves no reading.
  let
    tokens = source.tokens
    partners = tokens.partners
    skipped = tokens.tokensPath(partners, source)
  var
    lasts = newSeq[int](tokens.len)
    selected = newSeq[bool](tokens.len)  # Inside bracket glued to operand before it.
  for k, t in tokens:
    lasts[k] = t.lineLast(source)
    let p = partners[k]
    if t.spelling(source) != "[" or k == 0 or p < k or tokens[k-1].after != t.first: continue
    if tokens.isOperandEnd(k - 1, source) and not tokens.isListDeclared(k, source):
      for m in k + 1 ..< p: selected[m] = true
  for k, t in tokens:
    if k == 0 or lasts[k - 1] < t.line: continue
    if tokens[k - 1].kind == KindToken.Comment or t.kind == KindToken.Comment: continue

    # Comma, colon and bracket: gap before token, read wherever it stands.
    let gap = tokens.respacingGap(k, source)
    if gap.edits.len > 0: result.add gap
    if k in skipped: continue
    let
      text = t.spelling(source)
      is_line_end = k == tokens.high or tokens[k + 1].line > lasts[k] or
        tokens[k + 1].kind == KindToken.Comment
      before = tokens[k - 1]
      left = t.first - before.after
      is_operator_keyword = t.kind == KindToken.Word and text in OPERATORS_KEYWORD
    if t.kind != KindToken.Operator and not is_operator_keyword: continue
    var spacing = Respacing(line: t.line)

    # Space `=` one each side, wherever it stands; lexer reads no spacing of it.
    if text == "=":
      spacing.placement = Placement.Equals
      if is_line_end:
        if left == 1: continue
        spacing.edits = @[Edit(first: before.after, after: t.first, spaces: 1)]
        spacing.got = source.excerpt(before, t)
      else:
        let
          next = tokens[k + 1]
          right = next.first - t.after
        if left == 1 and right == 1: continue
        if before.kind == KindToken.Open or next.kind in {KindToken.Close, KindToken.Comma}:
          continue
        spacing.edits = source.around(tokens, k, 1)
        spacing.got = source.excerpt(before, tokens[k + 1])
      result.add spacing
      continue
    if text in OPERATORS_IGNORED or (text.len > 1 and text[0] == '.' and text[1] != '.'):
      continue
    if not tokens.isLeftOperand(k - 1, source):
      # Glue prefix operator to its operand; one space stays where glued pair would merge.
      if is_operator_keyword or is_line_end or text in OPERATORS_RANGE: continue
      let next = tokens[k + 1]
      if next.first == t.after or next.isKeyword(source): continue
      let wanted = if source.isMerging([t, next]): 1 else: 0
      if next.first - t.after == wanted: continue
      spacing.placement = if wanted == 0: Placement.Prefix else: Placement.Apart
      spacing.edits = @[Edit(first: t.after, after: next.first, spaces: wanted)]
      var last = k + 1  # Echo through operand that operator run after gap opens.
      while tokens[last].kind == KindToken.Operator and last < lasts.high and
          tokens[last + 1].line == lasts[last]:
        inc last
      spacing.got = source[t.first ..< tokens[last].after].runeSubStr(0, 2 * RUNES_EXCERPT)
      result.add spacing
      continue
    if tokens.isMarkerExport(k, lasts, source):
      let is_operand_next = not is_line_end and tokens[k + 1].first == t.after and
        tokens[k + 1].kind in {KindToken.Word, KindToken.Number, KindToken.Text,
                               KindToken.Character, KindToken.Quoted}
      if not is_operand_next: continue

    # Space binary operator one each side.
    #   Glue range unless it stands apart, and power unless glued tokens merge.
    #   Operator ending its line takes one before.
    let (is_range, is_power) = (text in OPERATORS_RANGE, text == OPERATOR_POWER)
    if is_line_end:
      if left == 1: continue
      spacing.placement = if is_range or is_power: Placement.Ending else: Placement.Binary
      spacing.edits = @[Edit(first: before.after, after: t.first, spaces: 1)]
      spacing.got = source.excerpt(before, t)
      result.add spacing
      continue
    let
      next = tokens[k + 1]
      right = next.first - t.after
    if (left == 0) != (right == 0): continue
    var wanted = 1
    spacing.placement = Placement.Binary
    if selected[k] and not is_operator_keyword:
      if source.isMerging([before, t, next]): spacing.placement = Placement.SelectorApart
      else: (wanted, spacing.placement) = (0, Placement.Selector)
    elif is_range:
      if source.isMerging([before, t, next]) or tokens.isRangeApart(partners, k, source):
        spacing.placement = Placement.RangeApart
      else: (wanted, spacing.placement) = (0, Placement.Range)
    elif is_power:
      (wanted, spacing.placement) = (0, Placement.Power)
      if source.isMerging([before, t]): continue
      if source.isMerging([t, next]):
        # Exponent glued would merge with `^`: wrap it whole, never space it.
        let exponent = tokens.exponentLast(partners, k, source)
        if exponent.isNone: continue
        spacing.placement = Placement.PowerWrapped
        let
          last = exponent.get
          closing = tokens[last].spelling(source) & ")"
        spacing.edits = @[
          Edit(first: before.after, after: t.first),
          Edit(first: t.after, after: next.first, text: "("),
          Edit(first: tokens[last].first, after: tokens[last].after, text: closing),
        ]
        spacing.got = source.excerpt(before, next)
        result.add spacing
        continue
    if left == wanted and right == wanted: continue
    spacing.edits = source.around(tokens, k, wanted)
    spacing.got = source.excerpt(before, next)
    result.add spacing


func checkSpacing*(path, source: string): seq[Report] =
  ## Report gap inside expression spaced against X.9 where its rewrite moves no reading.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  for spacing in source.respacings:
    let message =
      case spacing.placement
      of Placement.Binary: "Binary operator takes one space on each side"
      of Placement.Ending: "Operator ending its line takes one space before it"
      of Placement.Range: "Range operator takes no space"
      of Placement.RangeApart:
        "Range operator takes one space on each side where piece beside it binds tighter, or " &
          "where glued tokens would merge"
      of Placement.Power:
        "Power operator takes no space, since spaced it reads as operator on bits"
      of Placement.PowerWrapped:
        "Power operator takes no space, and exponent that would merge with it takes parentheses"
      of Placement.Selector:
        "Symbol operator inside bracket glued to operand takes no space"
      of Placement.SelectorApart:
        "Symbol operator inside bracket glued to operand keeps one space on each side where " &
          "glued tokens would merge"
      of Placement.Prefix: "Prefix operator is glued to its operand"
      of Placement.Apart:
        "Prefix operator takes one space before operand it would merge with"
      of Placement.Equals: "`=` takes one space on each side"
      of Placement.Comma: "Comma takes no space before it and one after"
      of Placement.Semicolon: "Semicolon takes no space before it and one after"
      of Placement.Colon: "Colon takes no space before it and one after"
      of Placement.Inner: "Bracket holds no space inside it"
    let (column, span) = source.placedIn(
      spacing.edits.mapIt(it.first).min, spacing.edits.mapIt(it.after).max
    )
    result.add initReport(
      path,
      spacing.line + 1,
      Rule.SpacingExpression,
      message & "; got `" & spacing.got & "`.",
      help = LUT_HELP_BY_PLACEMENT[spacing.placement],
      column = column,
      span = span,
    )


func fixSpacing*(path, source: string; held: Held): Fix =
  ## Rewrite each gap check reports, unless its held line would then be wide.
  ##   Gap two rules read is rewritten once; rules agree on every such gap.
  let
    spacings = source.respacings
    starts = source.lineStarts
  var
    lines = source.split('\n')
    k = 0
  while k < spacings.len:
    # Rewrite every gap of one line from its end, so earlier offsets hold.
    var
      j = k
      edits: seq[Edit]
    while j < spacings.len and spacings[j].line == spacings[k].line:
      edits.add spacings[j].edits
      inc j
    let
      line = spacings[k].line
      start = starts[line]
    var
      shaped = lines[line]
      done = -1
    for e in edits.sortedByIt(-it.first):
      if e.first == done: continue
      shaped = shaped[0 ..< e.first - start] & ' '.repeat(e.spaces) & e.text &
        shaped[e.after - start .. ^1]
      done = e.first
    if not held.isHeld(line + 1) or not shaped.isWide or lines[line].isWide:
      lines[line] = shaped
      for m in k ..< j: result.fixed.add initReport(path, line + 1, Rule.SpacingExpression)
    k = j
  result.source = lines.join("\n")


func fixSpacing*(path, source: string): Fix =
  ## Rewrite each gap check reports, unless its line would then be wide.
  fixSpacing(path, source, EVERY)
