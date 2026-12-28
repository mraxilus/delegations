## Write `to<Target>` call of compound argument as prefix call, as STYLE.md §5 gives.
##   E.g. `toMultivector(a + b)`, never `(a + b).toMultivector`.
##   Fix it (`koch fix`).
##   Compound argument is bracket group holding expression with operator, as `(a + b)` or `(|𝐦)`.
##     Group of one plain operand, or of one literal, is none, and tuple is no group.
##     Plain is name with calls, indexes and fields glued after it, as `targets.nim` reads it.
##     `to<Target>` is `to` and capital, as there.
##       So `($rule).toLowerAscii` becomes `toLowerAscii($rule)`.
##   Fix gives parentheses of group to call, so `(a + b).toX(c)` becomes `toX(a + b, c)`.
##     `.` binding tighter than any prefix operator before it moves no reading.
##   Rewrite is reverse of `to<Target>` subject first, which leaves compound argument prefix call.
##     So neither undoes other.
##   `@` alone binds tighter than `.`, so `@(a & b).toX` becomes `toX(@(a & b))`.
##   No fixer, check reports still:
##     - generic call (`(a + b).toX[T]`);
##     - command call (`(a + b).toX c`);
##     - call spanning lines, whose layout hand chose.
##
##   Cost: field named as routine (`to_x`) would read as call, since text reads no symbol.
##     Field is `snake_case` (V.1), so none is.

{.experimental: "strictFuncs".}

import std/[options, strutils]
import ./[conversions {.all.}, nests, reports, rules, targets {.all.}, tokens]


func isCompound(
  tokens: openArray[Token]; partners: openArray[int]; a, b: int; source: string
): bool =
  ## Decide whether tokens `a` to `b` hold expression with operator.
  ##   Such tokens are neither one plain operand nor one literal.
  if a > b: return false
  if a == b and tokens[a].kind in {KindToken.Number, KindToken.Text, KindToken.Character}:
    return false
  not tokens.isPlain(partners, a, b, source)


func prefixes(source: string): seq[Call] =
  ## Find each `to<Target>` call glued by dot after group holding compound argument.
  ##   Find its rewrite too where fixer reaches it.
  let
    tokens = source.tokens
    partners = tokens.partners
  for k in 1 ..< tokens.len - 1:
    let t = tokens[k]
    if t.kind != KindToken.Operator or t.spelling(source) != ".": continue
    let
      close = k - 1
      name = tokens[k + 1]
    if tokens[close].spelling(source) != ")" or tokens[close].after != t.first: continue
    if name.first != t.after or name.kind != KindToken.Word: continue
    if not name.spelling(source).isNameTarget: continue
    let
      open = partners[close]
      found = receiver(tokens, partners, k, source)
    if open < 0 or found.isNone: continue
    let first = found.get
    if first != tokens.openerSigil(open, source): continue  # Arguments of call, or value of `cast`.
    if not isGroup(tokens, partners, open, close, source): continue
    if not tokens.isCompound(partners, open + 1, close - 1, source): continue

    # Shape prefix call: group's text opens arguments, then call's own where it takes some.
    let
      callee = tokens.leadWord(first) & name.spelling(source)
      inner =
        if first == open: source[tokens[open].after..<tokens[close].first]
        else: source[tokens[first].first..<tokens[close].after]
      o = k + 2
      is_glued = o < tokens.len and tokens[o].first == name.after
      opening = if is_glued: tokens[o].spelling(source) else: ""
      is_command = tokens.isArgumentCommand(o, source)
    var prefix = Call(line: t.line, first: tokens[first].first, after: name.after)
    if opening == "(" and partners[o] > o:
      prefix.after = tokens[partners[o]].after
      let arguments = source[tokens[o].after ..< tokens[partners[o]].first]
      prefix.shaped =
        if arguments.strip.len == 0: callee & "(" & inner & ")"
        else: callee & "(" & inner & ", " & arguments & ")"
    elif opening notin ["(", "["] and not is_command: prefix.shaped = callee & "(" & inner & ")"
    prefix.got = source[prefix.first ..< prefix.after]
    if '\n' in prefix.got: prefix.shaped = ""
    result.add prefix


func checkPrefixes*(path, source: string): seq[Report] =
  ## Report each `to<Target>` call written by dot after compound argument (STYLE.md §5).
  for prefix in source.prefixes:
    let (column, span) = source.placedIn(prefix.first, prefix.after)
    result.add initReport(
      path,
      prefix.line + 1,
      Rule.PrefixConversion,
      "Conversion of compound argument is prefix call, as `toMultivector(a + b)`; got `" &
        prefix.got & "`.",
      expected = if prefix.shaped.len > 0: some(prefix.shaped) else: none(string),
      help = "write the conversion as a prefix call",
      column = column,
      span = span,
    )


func fixPrefixes*(path, source: string): Fix =
  ## Write each call check reports as prefix call, where fixer reaches it, inner one first.
  fixNested(path, source, Rule.PrefixConversion, prefixes)
