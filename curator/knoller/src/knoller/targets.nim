## Write `to<Target>` call with its plain subject first, as STYLE.md §5 gives (`b.toDigits`).
##   Fix it (`koch fix`).
##   `to<Target>` call: one argument, on one line, callee `to` and capital.
##     Call is neither generic (`toX[T](y)`) nor already method call.
##   Argument is plain: name, then any call, index or field glued after it (`a.b(c)[i]`).
##   Compound argument (`toMultivector(a + b)`, `-v`, literal) stays prefix call, so no
##       parentheses hide it (STYLE.md §5).
##   Call followed by bracket glued after it stays too, since `y.toX(z)` and `y.toX[T]` read
##       otherwise.
##   Rewrite moves no reading: `toX(y)` and `y.toX` are one call.
##     `.` also binds tighter than any prefix operator before it.
##   Cost: field named as routine (`to_x`) would capture method call, since `to<Target>` text
##       reads no symbol.
##     Tree proof compares symbol each call resolves to, before and after.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils]
import ./[reports, tokens]


type  #  Define `to<Target>` call whose subject moves first.
  Target = object  ## Define one `to<Target>` call to write subject first.
    line: int  ## Locate call by zero-based line.
    first: int  ## Locate callee by byte offset.
    after: int  ## Bound call by byte offset after closing parenthesis.
    shaped: string  ## Spell call as rule writes it: argument, `.`, callee.
    got: string  ## Quote call as written.


const  #  Bound passes that fixer takes.
  PASSES_MAX = 8  ## Bound passes target fixer takes; each writes calls nesting none.


func isNameTarget(text: string): bool =
  ## Decide whether name is `to<Target>`: `to`, then capital.
  text.len > 2 and text.startsWith("to") and text[2] in {'A' .. 'Z'}


func isPlain(tokens: openArray[Token]; partners: openArray[int]; a, b: int; source: string): bool =
  ## Decide whether tokens `a` to `b` are name with call, index or field glued after it.
  if a > b or tokens[a].kind != KindToken.Word or tokens[a].isKeyword(source): return false
  var k = a + 1
  while k <= b:
    let t = tokens[k]
    if t.first != tokens[k - 1].after: return false
    if t.kind == KindToken.Open and t.spelling(source) in ["(", "["] and partners[k] in k .. b:
      k = partners[k] + 1
    elif t.spelling(source) == "." and k + 1 <= b and tokens[k + 1].kind == KindToken.Word and
        tokens[k + 1].first == t.after:
      k += 2
    else: return false
  true


func targets(source: string): seq[Target] =
  ## Find each one-argument `to<Target>` prefix call whose argument is plain.
  let
    tokens = source.tokens
    partners = tokens.partners
  for k in 0 ..< tokens.len - 1:
    let t = tokens[k]
    if t.kind != KindToken.Word or not t.spelling(source).isNameTarget: continue
    if k > 0 and tokens[k - 1].spelling(source) == "." and tokens[k - 1].after == t.first:
      continue
    let o = k + 1
    if not tokens.isCallOpen(partners, o, source) or partners[o] <= o + 1: continue
    let c = partners[o]
    if tokens[c].line != t.line or toSeq(o .. c).anyIt(tokens[it].lineLast(source) != t.line):
      continue
    if not tokens.isPlain(partners, o + 1, c - 1, source): continue
    if c + 1 < tokens.len and tokens[c + 1].first == tokens[c].after and
        tokens[c + 1].kind == KindToken.Open:
      continue
    let argument = source[tokens[o + 1].first ..< tokens[c - 1].after]
    result.add Target(
      line: t.line,
      first: t.first,
      after: tokens[c].after,
      shaped: argument & "." & t.spelling(source),
      got: source[t.first ..< tokens[c].after],
    )


func checkTargets*(path, source: string): seq[Report] =
  ## Report `to<Target>` prefix call whose plain subject could come first (STYLE.md §5).
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  for target in source.targets:
    let (column, span) = source.placedIn(target.first, target.after)
    result.add initReport(
      path,
      target.line + 1,
      Rule.SubjectTarget,
      "`to<Target>` takes its plain subject first, as `b.toDigits`; got `" & target.got & "`.",
      expected = some(target.shaped),
      help = "write the subject first, then `.` and the call",
      column = column,
      span = span,
    )


func fixTargets*(path, source: string): Fix =
  ## Write each call check reports subject first.
  ##   Call holding another such call waits for next pass.
  ##     So inner one is written first, and its text carries into outer one.
  result.source = source
  for pass in 1 .. PASSES_MAX:
    let found = result.source.targets
    if found.len == 0: break
    var
      shaped = result.source
      step: Fix
    for target in found.sortedByIt(-it.first):
      if found.anyIt(it.first > target.first and it.after <= target.after): continue
      shaped = shaped[0 ..< target.first] & target.shaped & shaped[target.after .. ^1]
      step.fixed.add initReport(path, target.line + 1, Rule.SubjectTarget)
    step.source = shaped
    step.fixed.reverse
    result = result.chain(step)
