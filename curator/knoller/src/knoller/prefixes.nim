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

import std/[algorithm, options, sequtils, strutils]
import ./[conversions {.all.}, reports, rules, targets {.all.}, tokens]


type Prefix = object  ## Define dotted `to<Target>` call of compound argument.
  line: int  ## Locate `.` by zero-based line.
  first: int  ## Locate group's `(` by byte offset.
  after: int  ## Bound call by byte offset after its `)`, or after name where it takes none.
  shaped: string  ## Spell call as prefix call; empty where fixer reaches none.
  got: string  ## Quote call as written.


const PASSES_MAX = 8  ## Bound passes fixer takes; each writes calls whose spans hold none.


func isCompound(
  tokens: openArray[Token]; partners: openArray[int]; a, b: int; source: string
): bool =
  ## Decide whether tokens `a` to `b` hold expression with operator.
  ##   Such tokens are neither one plain operand nor one literal.
  if a > b: return false
  if a == b and tokens[a].kind in {KindToken.Number, KindToken.Text, KindToken.Character}:
    return false
  not tokens.isPlain(partners, a, b, source)


func prefixes(source: string): seq[Prefix] =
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
    let open = partners[close]
    if open < 0 or tokens.isCallOpen(partners, open, source): continue
    if open > 0 and tokens[open-1].kind == KindToken.Close and
        tokens[open-1].after == tokens[open].first:
      continue  # Value of `cast[T](…)` is no group.
    if not isGroup(tokens, partners, open, close, source): continue
    if not tokens.isCompound(partners, open + 1, close - 1, source): continue

    # Shape prefix call: group's text opens arguments, then call's own where it takes some.
    let
      first = tokens.openerSigil(open, source)
      callee = tokens.leadWord(first) & name.spelling(source)
      inner =
        if first == open: source[tokens[open].after..<tokens[close].first]
        else: source[tokens[first].first..<tokens[close].after]
      o = k + 2
      is_glued = o < tokens.len and tokens[o].first == name.after
      opening = if is_glued: tokens[o].spelling(source) else: ""
      is_command = tokens.isArgumentCommand(o, source)
    var prefix = Prefix(line: t.line, first: tokens[first].first, after: name.after)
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
  ## Write each call check reports as prefix call, where fixer reaches it.
  ##   Call whose span holds another waits for next pass.
  ##     So inner one is written first, and its text carries outward.
  result.source = source
  for pass in 1 .. PASSES_MAX:
    let found = result.source.prefixes.filterIt(it.shaped.len > 0)
    if found.len == 0: break
    var
      shaped = result.source
      step: Fix
    for prefix in found.sortedByIt(-it.first):
      if found.anyIt(it.first >= prefix.first and it.after <= prefix.after and
          it.after - it.first < prefix.after - prefix.first):
        continue
      shaped = shaped[0 ..< prefix.first] & prefix.shaped & shaped[prefix.after .. ^1]
      step.fixed.add initReport(path, prefix.line + 1, Rule.PrefixConversion)
    step.source = shaped
    step.fixed.reverse
    result = result.chain(step)
