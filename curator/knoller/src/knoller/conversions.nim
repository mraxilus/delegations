## Enforce type conversion as prefix call STYLE.md §5 gives (`Grade(x)`, never `x.Grade`).
##   Fix it through semantic pass (`symbols.nim`); caller resolves what `queryConversion` asks.
##   `to<Target>` call, which takes its plain subject first, is knoller's (`targets.nim`).
##   Type conversion `x.T`: text cannot tell it from field or module path (`rigid3.Point`,
##       `Kind.Nim`).
##     So compiler's semantic pass decides (`symbols.nim`).
##     Candidate is name after `.` glued to receiver, builtin type or capitalised.
##       It is candidate only where its receiver is neither capitalised name nor module file
##           imports.
##     Global, i.e. `SCREAMING_SNAKE_CASE` name of two characters or more, is value (V.1).
##       It is never type or module, so it stays receiver of candidate (`FLOAT_TOLERANCE.float`,
##           rule 15 of #443).
##       One capital is placeholder's (V.12).
##     Candidate converts where name resolves to type, and receiver to value.
##       Receiver is value where either holds:
##         - its last name resolves to variable, constant, parameter, field, enum member or routine;
##         - it ends on bracket or literal.
##     Receiver is name with calls, indexes and fields glued after it, or bracket group.
##     `x.T` becomes `T(x)`, `.` binding tighter than any prefix operator before it.
##     Parenthesised receiver gives call its parentheses, tuple aside.
##       `(a + b).float` becomes `float(a + b)`.
##     Conversion inside receiver of another nests (`x.float.int` becomes `int(float(x))`).
##   Check and fixer share one reading (`conversions`), so rule is written once (Article II.1).
##     Check passes over conversion of global until static pass reads its rule (step 4 of #443).
##       So fix writes it, and `koch check` reports none in any project meanwhile.
##
##   No fixer, check silent:
##     - conversion followed by bracket glued after it (`x.T(y)`, two arguments);
##     - receiver spanning lines;
##     - name in file semantic pass cannot compile.
##   Cost: conversion inside `template` resolves nothing, since template body is not checked,
##       and stays to hand.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, sets, strutils, tables]
import ./[edits, form, reports, rules, spacing, symbols, tokens]


type  #  Define conversion before and after semantic pass settles it.

  Candidate = object  ## Define `x.T` text cannot settle: receiver, dot and type name tokens.
    first: int  ## Locate receiver's first token by index.
    last: int  ## Locate receiver's last token by index.
    dot: int  ## Locate `.` by index.
    name: int  ## Locate type name by index.
    is_global: bool
      ## Tell whether receiver ends on name of global, which check passes over for now.

  Conversion = object  ## Define `x.T` semantic pass settles: line, edits writing `T(x)`.
    line: int  ## Locate `.` by zero-based line.
    first: int  ## Locate conversion as written by byte offset.
    after: int  ## Bound conversion as written by byte offset after it.
    edits: seq[Edit]
    got: string  ## Quote conversion as written.
    is_global: bool
      ## Tell whether receiver ends on name of global, which check passes over for now.


const  #  List types and kinds of symbol that make `x.T` conversion.
  KINDS_INDEXED = {
    KindToken.Close, KindToken.Number, KindToken.Text, KindToken.Character,
  }
    ## List kinds of token that end operand no name ends, so bracket glued after one indexes it.
  TYPES_BUILTIN = [
    "bool", "byte", "cchar", "cdouble", "cfloat", "char", "cint", "clong", "clonglong",
    "cshort", "csize_t", "cstring", "cuint", "culong", "float", "float32", "float64", "int",
    "int16", "int32", "int64", "int8", "Natural", "Positive", "string", "uint", "uint16",
    "uint32", "uint64", "uint8",
  ]
    ## List lowercase types `system` declares; capitalised name is candidate on its case alone.
  KINDS_TYPE = ["skType", "skGenericParam"]  ## List symbol kinds conversion name resolves to.
  KINDS_VALUE = [
    "skConst", "skConverter", "skEnumField", "skField", "skForVar", "skFunc", "skIterator",
    "skLet", "skMacro", "skMethod", "skParam", "skProc", "skResult", "skTemplate", "skVar",
  ]
    ## List symbol kinds receiver's last name resolves to where it is value, or call yielding one.
  KEYWORDS_JOINING = [
    "and", "as", "div", "do", "elif", "else", "except", "finally", "in", "is", "isnot", "mod",
    "notin", "of", "or", "shl", "shr", "xor",
  ]
    ## List keywords that join text after name to it, or end its expression.
    ##   Every other keyword after name opens argument of command call, as `cast` and `if` do.


func isGlobal(name: string): bool =
  ## Decide whether name is global's: `SCREAMING_SNAKE_CASE` of two characters or more (V.1).
  name.len > 1 and name[0] in {'A' .. 'Z'} and not name.anyIt(it in {'a' .. 'z'})


func namesImported(
  tokens: openArray[Token], partners: openArray[int], source: string
): HashSet[string] {.used.} =  # Used in `generations.nim`.
  ## Collect names standing in `import`, `include`, `from` and `export` statements.
  ##   They are modules file may qualify name with.
  for k in tokens.tokensPath(partners, source):
    if tokens[k].kind == KindToken.Word: result.incl tokens[k].spelling(source)


func openerSigil(
  tokens: openArray[Token], first: int, source: string
): int {.used.} =  # Used in `prefixes.nim`.
  ## Read index of token opening operand at `first`: prefix operator of `@`, else `first` itself.
  ##   Such operator alone binds tighter than `.`, so `@x.y` reads `(@x).y`.
  if first == 0 or tokens[first-1].kind != KindToken.Operator or
      not tokens[first-1].spelling(source).startsWith("@") or
      tokens[first-1].after != tokens[first].first:
    return first
  let is_binary = first > 1 and tokens[first-2].after == tokens[first-1].first and
      tokens.isOperandEnd(first - 2, source)
  if is_binary: first else: first - 1


func isArgumentCommand(
  tokens: openArray[Token], k: int, source: string
): bool {.used.} =  # Used in `generations.nim` and `prefixes.nim`.
  ## Decide whether token `k` opens argument of command call, i.e. stands apart after its name.
  ##   Token is operand or opening bracket on line of name, or prefix operator glued to its operand.
  ##   String glued after name is argument too, and comment between them hides none.
  if k notin 1..tokens.high: return false
  if tokens[k].first == tokens[k-1].after: return tokens[k].kind == KindToken.Text
  var at = k
  while at < tokens.high and tokens[at].kind == KindToken.Comment: inc at
  let t = tokens[at]
  if t.line != tokens[k-1].line: return false
  case t.kind
  of KindToken.Quoted, KindToken.Number, KindToken.Text, KindToken.Character: true
  of KindToken.Open: t.spelling(source) in ["(", "[", "{"]
  of KindToken.Word: t.spelling(source) notin KEYWORDS_JOINING
  of KindToken.Operator: at < tokens.high and tokens[at+1].first == t.after
  else: false


func leadWord(
  tokens: openArray[Token], first: int
): string {.used.} =  # Used in `generations.nim` and `prefixes.nim`.
  ## Spell space that call written at token `first` needs, where word or bracket is glued before it.
  ##   Bracket stands glued after word, as in `not(a + b).float`, and string after bracket.
  if first > 0 and tokens[first-1].kind in {KindToken.Word, KindToken.Close} and
      tokens[first-1].after == tokens[first].first: " "
  else: ""


func isNamed(
  tokens: openArray[Token], k: int, source: string
): bool {.used.} =  # Used by `receiver` alone, which `generations.nim` reaches.
  ## Decide whether word at token `k` names what stands glued after it: no keyword, or field.
  ##   `addr`, `static` and `type` name routine there, as `addr(x)[]` calls it.
  let
    t = tokens[k]
    is_field = k > 0 and tokens[k-1].spelling(source) == "." and tokens[k-1].after == t.first
  if t.kind == KindToken.Quoted or is_field: return true
  t.kind == KindToken.Word and
      (not t.isKeyword(source) or t.spelling(source) in ["addr", "static", "type"])


func castBefore(
  tokens: openArray[Token], partners: openArray[int], open: int, source: string
): int {.used.} =  # Used by `receiver` alone, which `generations.nim` reaches.
  ## Read index of `cast` whose value bracket at `open` holds; `-1` where bracket holds none.
  ##   Space can stand before either bracket of it, as in `cast [T] (x)`.
  let kind = if open > 0: partners[open-1] else: -1
  if kind > 0 and tokens[kind-1].spelling(source) == "cast": kind - 1 else: -1


func receiver(
  tokens: openArray[Token], partners: openArray[int], dot: int, source: string
): Option[int] {.used.} =  # Used in `generations.nim` and `prefixes.nim`.
  ## Read index of first token of receiver ending before `.` at `dot`; none where no receiver does.
  ##   Receiver is name with calls, indexes and fields glued after it, or bracket group.
  ##   It is `cast` with its type and value too, and generalized raw string, as `fmt"x"`.
  ##   Prefix operator of `@` before any of these belongs to it (`openerSigil`).
  var j = dot - 1
  while j >= 0:
    let t = tokens[j]
    if t.kind == KindToken.Close and partners[j] >= 0:
      let
        open = partners[j]
        cast_at = tokens.castBefore(partners, open, source)
      if cast_at >= 0: return some(tokens.openerSigil(cast_at, source))
      if open > 0 and tokens[open-1].after == tokens[open].first and
          (tokens[open-1].kind in KINDS_INDEXED or tokens.isNamed(open - 1, source)):
        j = open - 1
        continue
      if tokens[open].spelling(source) notin ["(", "["]: return none(int)
      return some(tokens.openerSigil(open, source))
    if t.kind == KindToken.Word and not tokens.isNamed(j, source): return none(int)
    if t.kind notin {KindToken.Word, KindToken.Quoted, KindToken.Number, KindToken.Text,
                     KindToken.Character}:
      return none(int)
    if j >= 2 and tokens[j - 1].spelling(source) == "." and tokens[j - 1].after == t.first and
        tokens[j - 2].after == tokens[j - 1].first:
      j -= 2
      continue
    if j > 0 and tokens[j-1].spelling(source) == ".": return none(int)  # Chain over lines.
    if t.kind == KindToken.Text and j > 0 and tokens[j-1].kind == KindToken.Word and
        tokens[j-1].after == t.first:
      dec j
      continue
    return some(tokens.openerSigil(j, source))
  none(int)


func candidates(source: string): seq[Candidate] =
  ## Find each `x.T` text cannot settle: type-like name glued after `.` glued to receiver.
  let
    tokens = source.tokens
    partners = tokens.partners
    skipped = tokens.tokensPath(partners, source)
    modules = namesImported(tokens, partners, source)
  for k in 1 ..< tokens.len - 1:
    let t = tokens[k]
    if t.kind != KindToken.Operator or t.spelling(source) != "." or k in skipped: continue
    let name = tokens[k + 1]
    if tokens[k - 1].after != t.first or name.first != t.after: continue
    if name.kind != KindToken.Word or name.isKeyword(source): continue
    let text = name.spelling(source)
    if text notin TYPES_BUILTIN and text[0] notin {'A' .. 'Z'}: continue
    if k + 2 < tokens.len and tokens[k + 2].first == name.after and
        tokens[k + 2].kind == KindToken.Open:
      continue
    let
      last = tokens[k - 1]
      found = receiver(tokens, partners, k, source)
      spelled = last.spelling(source)
      is_global = last.kind == KindToken.Word and spelled.isGlobal
    if found.isNone or tokens[found.get].line != name.line: continue
    if last.kind == KindToken.Word and not is_global and
        (spelled[0] in {'A' .. 'Z'} or spelled in modules):
      continue
    result.add Candidate(first: found.get, last: k - 1, dot: k, name: k + 1, is_global: is_global)


func queryConversion*(path, source: string): Query =
  ## Build what conversion check asks semantic pass of file.
  ##   Ask each candidate's type name, and receiver's last name where it ends on one.
  result.path = path
  let
    tokens = source.tokens
    starts = source.lineStarts
  for c in source.candidates:
    for k in [c.name, c.last]:
      if tokens[k].kind != KindToken.Word: continue
      let site = (tokens[k].line + 1, tokens[k].first - starts[tokens[k].line])
      if site notin result.sites: result.sites.add site


func isGroup(
  tokens: openArray[Token]; partners: openArray[int]; first, last: int; source: string
): bool {.used.} =  # Used in `generations.nim`, `messages.nim` and `prefixes.nim`.
  ## Decide whether tokens `first` to `last` are one parenthesis holding one expression, no tuple.
  ##   No comma, semicolon or `:` stands at its own depth.
  if tokens[first].spelling(source) != "(" or partners[first] != last or last <= first + 1:
    return false
  var k = first + 1
  while k < last:
    if tokens[k].kind in {KindToken.Comma, KindToken.Semicolon}: return false
    if tokens[k].spelling(source) == ":": return false
    if tokens[k].kind == KindToken.Open and partners[k] > k: k = partners[k]
    inc k
  true


func conversions(source: string, answer: Answer): seq[Conversion] =
  ## Find each candidate semantic pass settles as conversion, with edits writing `T(x)`.
  if answer.reason.len > 0: return
  let
    tokens = source.tokens
    partners = tokens.partners
    starts = source.lineStarts

  func kindAt(k: int): string =
    let site = (tokens[k].line + 1, tokens[k].first - starts[tokens[k].line])
    if site in answer.symbols: answer.symbols[site].kind else: ""

  var converted: seq[int]  # Name token of each conversion so far; its call is value too.
  for c in source.candidates.sortedByIt(it.name):
    if kindAt(c.name) notin KINDS_TYPE: continue
    if tokens[c.last].kind == KindToken.Word and kindAt(c.last) notin KINDS_VALUE and
        c.last notin converted:
      continue
    converted.add c.name
    let
      name = tokens.leadWord(c.first) & tokens[c.name].spelling(source)
      span = tokens[c.name].after - tokens[c.first].first
    var conversion = Conversion(
      line: tokens[c.dot].line,
      first: tokens[c.first].first,
      after: tokens[c.name].after,
      got: source[tokens[c.first].first ..< tokens[c.name].after],
      is_global: c.is_global,
    )
    if isGroup(tokens, partners, c.first, c.last, source):
      conversion.edits = @[
        Edit(first: tokens[c.first].first, after: tokens[c.first].after, text: name & "("),
        Edit(first: tokens[c.last].first, after: tokens[c.name].after, text: ")"),
      ]
    else:
      conversion.edits = @[
        Edit(
          first: tokens[c.first].first,
          after: tokens[c.first].first,
          text: name & "(",
          rank: -span,
        ),
        Edit(first: tokens[c.dot].first, after: tokens[c.name].after, text: ")"),
      ]
    result.add conversion


func checkConversions*(path, source: string; answer: Answer): seq[Report] =
  ## Report type conversion written `x.T`, as semantic pass settles it (STYLE.md §5).
  ##   Conversion of global waits for static pass (#443), so none reports yet.
  for conversion in conversions(source, answer):
    if conversion.is_global: continue
    let
      (column, span) = source.placedIn(conversion.first, conversion.after)
      shaped = source[0 ..< conversion.after].applied(conversion.edits)[conversion.first .. ^1]
    result.add initReport(
      path,
      conversion.line + 1,
      Rule.Conversion,
      "Type conversion is prefix call, as `Grade(x)`; got `" & conversion.got & "`.",
      expected = some(shaped),
      help = "write the conversion as a prefix call",
      column = column,
      span = span,
    )


func editsConversion*(
  path, source: string; answer: Answer; fenced: openArray[int]; held: openArray[Edit] = []
): (seq[Edit], seq[Report]) =
  ## Read edits writing each conversion check reports, and one report per conversion.
  ##   Fenced line (X.1) keeps every conversion on it for hand.
  ##   So does line conversions would widen beside `held` edits of other fixers.
  ##   Conversion touching span held edit writes stays for hand too.
  var found = conversions(source, answer).filterIt(it.line notin fenced)
  found = found.filterIt(not it.edits.anyIt((let e = it; held.anyIt(it.isTouching(e)))))
  let before = source.split('\n')
  while true:
    let
      after = source.applied(found.mapIt(it.edits).concat & held.toSeq).split('\n')
      widened = toSeq(0 ..< before.len).filterIt(after[it].isWide and not before[it].isWide)
    if widened.len == 0: break
    found = found.filterIt(it.line notin widened)
  result[0] = found.mapIt(it.edits).concat
  for conversion in found: result[1].add initReport(path, conversion.line + 1, Rule.Conversion)
