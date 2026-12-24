## Hold spaces inside expressions to X.9 list.
##   Each breach whose rewrite moves no reading is reported and fixed.
##   Asymmetric spacing, which lexer reads, is neither reported nor fixed.
##   Fix changes nothing else, and nothing second time.
##   Fix never splits or merges token (Architect).

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[reports, spacing, tokens]


const  #  Hold expression of stacked operators, and one breach of each rule.
  STACKED =
    "let d = (|∙ ⊖(m ∧ n)) div (|∙ (⊖m ∧ ⊖n))\nlet x = - -y\nlet z = -  -y + (+ -1)\n"
    ## Hold prefix operator before operand opening with operator character, which glued would merge:
    ##     glyph form of `suites.nim` of PGA library, and ASCII form.
  FIXTURES = [
    "let x = a+b*c  -  d\nlet t = a  and  b\n",
    "let r = 0..<n\nlet s = x[1..2]\nfor i in 0  ..  3: discard\nlet t = x[1..^1]\n",
    "let s = x[1 .. ^ 1]\nlet x = - y\nf(@ [1], ^ 2)\nlet y = - 1\n",
    "f(a,b ,c,  d)\nproc f(x:int, y :string) = discard\nlet t = {\"a\":1}\n",
    "func f(a, b: int;c: string ; d: char): int = a\n",
    "f( a, b )\nlet s = @[ 1 ]\nproc g() {. inline .}\nlet u = ( |∙ x)\n",
    "f(a=1, b  =  2)\nproc g(a=1)= discard\nx=1\nlet y  =2\nx=-1\n",
    "let z = PI*(a + b)\nf(c, d*[1])\n",
    STACKED,
  ]
    ## List breaches suite fixes, one of each rule, stacked prefix operators among them.


func fixed(source: string): string =
  ## Fix spacing of source, as `koch fix` does.
  fixSpacing("a.nim", source).source


func isSettled(source: string): bool =
  ## Decide whether source reports no spacing finding and fixes to itself again.
  checkSpacing("a.nim", source).len == 0 and fixSpacing("a.nim", source).source == source and
    fixSpacing("a.nim", source).fixed.len == 0


func spellings(source: string): seq[string] =
  ## Read spelling of each token of source, in order, operator tokens among them.
  source.tokens.mapIt(it.spelling(source))



suite "Spacing":
  test "binary operator spaced on neither side or wider on both takes one space each side":
    let breach = "let x = a+b*c  -  d\nlet t = a  and  b\n"
    check checkSpacing("a.nim", breach).len == 4  # `+`, `*`, `-`, `and`
    let got = breach.fixed
    check got == "let x = a + b * c - d\nlet t = a and b\n"
    check got.isSettled
    check checkSpacing("a.nim", "m∧n")[0].brief.endsWith(
      "got `m∧n`; help: put one space on each side of the operator"
    )  # glyph operator


  test "range operator takes no space, unless piece binds tighter or glued tokens would merge":
    for (breach, wanted) in [
      ("let r = 2 .. 6\n", "let r = 2..6\n"),
      ("let r = 0 ..< n\n", "let r = 0..<n\n"),
      ("let r = x in 2 .. 6\n", "let r = x in 2..6\n"),  # looser `in` ends piece
      ("let r = a.b .. c.d\n", "let r = a.b..c.d\n"),  # field stands inside piece
      ("let r = range[0 .. 3]\n", "let r = range[0..3]\n"),
      ("let r = x == b .. c\n", "let r = x == b..c\n"),  # looser `==` ends piece
      ("let r = i + 1..<n\n", "let r = i + 1 ..< n\n"),  # `+` binds tighter than range
      ("let r = s[1 ..^ 1]\n", "let r = s[1..^1]\n"),  # compound operator stays whole
      ("let r = 'a'  ..  'z'\n", "let r = 'a'..'z'\n"),
      ("let r = y + f a .. b\n", "let r = y + f a..b\n"),  # head of command call ends piece
    ]:
      check checkSpacing("a.nim", breach).len == 1
      check breach.fixed == wanted
      check wanted.isSettled
    check checkSpacing("a.nim", "let r = 2 .. 6\n")[0].brief.startsWith(
      "range operator takes no space",
    )
    check checkSpacing("a.nim", "let r = i + 1..<n\n")[0].brief.startsWith(
      "range operator takes one space on each side where",
    )
    for kept in [
      "let r = i + 1 ..< len(d)\n",  # `+` binds tighter than range
      "let r = m ∧ n .. k\n",  # glyph binds at 9
      "let s = x[1 .. ^1]\n",  # glued, `..^` would lex one operator
      "let s = 0 .. -1\n",  # glued, `..-` would lex one operator
      "let r = f(i + 1)..n\n",  # spaces inside bracket do not count
    ]:
      check kept.isSettled
    check "let s = a..\n  b\n".fixed == "let s = a ..\n  b\n"  # range ending line takes one before
    check "let s = x[1 .. ^ 1]\n".fixed == "let s = x[1 .. ^1]\n"  # `^` after range is prefix
    for kept in ["echo a ..b\n", "let s = a.. b\n"]:
      check checkSpacing("a.nim", kept).len == 0  # asymmetric, as for binary operator
      check kept.fixed == kept


  test "power operator is always tight, and exponent that would merge with it is wrapped":
    for (breach, wanted) in [
      ("let p = -1 ^ k\n", "let p = -1^k\n"),
      ("let p = -1 ^ (a * b)\n", "let p = -1^(a * b)\n"),  # exponent holding math keeps its group
      ("let p = a + b ^ 2\n", "let p = a + b^2\n"),  # no exception for math in piece
      ("let p = (a + b) ^ 2\n", "let p = (a + b)^2\n"),
      ("let m = 2'u ^ DIMENSIONS\n", "let m = 2'u^DIMENSIONS\n"),
      ("let p = a ^ -b\n", "let p = a^(-b)\n"),  # glued, `^-` would lex one operator: wrapped
      ("let p = x ^ ~y\n", "let p = x^(~y)\n"),
      ("let p = a ^ -f(x).y + c\n", "let p = a^(-f(x).y) + c\n"),  # exponent is whole prefix term
      ("let p = a ^ -1\n", "let p = a^(-1)\n"),  # literal `-1`
      ("let p = a ^ -b  # Note.\nf(p)\n", "let p = a^(-b)  # Note.\nf(p)\n"),
      ("let p = a ^ -r\"b\".len\n", "let p = a^(-r\"b\".len)\n"),  # raw string is one operand
    ]:
      check checkSpacing("a.nim", breach).len == 1
      check breach.fixed == wanted
      check wanted.isSettled  # second run writes nothing
    check checkSpacing("a.nim", "let p = b ^ 2\n")[0].brief.startsWith(
      "power operator takes no space",
    )
    check checkSpacing("a.nim", "let p = a ^ -b\n")[0].brief.startsWith(
      "power operator takes no space, and exponent",
    )
    for kept in [
      "x ^= 2\n",  # assignment, no power operator
      "let l = s[^1]\n",  # prefix `^` of backwards index
      "let r = s[1 .. ^1]\n",
      "let p = float(-1^(int(b.grade) * int(b.gradeAnti)))\n",  # `suites.nim` of PGA library
      # Cases as found (review of #1700): exponent over lines was split at its first bracket.
      "let p = 2 ^ -f(b,\n  c)\n",
      "let p = 2 ^ -a[\n  1]\n",
      "let p = 2 ^ -b\n    .c\n",
      "let p = 2 ^ -b #[ Note. ]# c\n",
      "let p = 2 ^ -b c\n",  # command call (K27 of #1549): `2^(-b) c` would call `^` on `b` alone
    ]:
      check kept.isSettled
    check "let p = a ^\n  b\n".fixed == "let p = a ^\n  b\n"  # ending line: one space before
    check "let p = a^\n  b\n".fixed == "let p = a ^\n  b\n"


  test "symbol operator inside bracket glued to operand takes no space, range and math alike":
    for (breach, wanted) in [
      ("let a = prev[i - 1]\n", "let a = prev[i-1]\n"),
      ("curr.add(prev[i] & prev[i - 1].map(f))\n", "curr.add(prev[i] & prev[i-1].map(f))\n"),
      ("let a = cayley[dimension - 1]\n", "let a = cayley[dimension-1]\n"),
      ("let a = MULTIVECTORS[Basis(i - 1)]\n", "let a = MULTIVECTORS[Basis(i-1)]\n"),  # call inside
      ("let b = a[f(x, y + 1)]\n", "let b = a[f(x, y+1)]\n"),  # comma keeps its space
      ("type T = array[N + 1, int]\n", "type T = array[N+1, int]\n"),  # type bracket alike
      ("let a = s[1  ..^  1]\n", "let a = s[1..^1]\n"),
    ]:
      check checkSpacing("a.nim", breach).len == 1
      check breach.fixed == wanted
      check wanted.isSettled  # second run writes nothing
    let ranged = "let a = digits[i + 1 ..< n]\n"
    check checkSpacing("a.nim", ranged).len == 2  # `+` and range, math included
    check ranged.fixed == "let a = digits[i+1..<n]\n"
    check ranged.fixed.isSettled
    check checkSpacing("a.nim", "let a = prev[i - 1]\n")[0].brief.startsWith(
      "symbol operator inside bracket glued to operand takes no space",
    )
    for kept in [
      "let a = [a + b, c]\n",  # array literal stands alone
      "let a = f([a + b], @[c - d])\n",
      "let a = x[i div 2]\n",  # word operator keeps spaces tokeniser demands
      "let a = x[f(n = 1)]\n",  # `=` of named argument as X.9 gives
      "let a = s[1 .. ^1]\n",  # glued, `..^` would lex one operator
      "let a = x[0 .. -1]\n",  # glued, `..-` would lex one operator
    ]:
      check kept.isSettled


  test "generic list that routine or type declares keeps its spaces, since it selects nothing":
    for kept in [
      "func scalar*[I: Basis | Grade | GradeAnti](t: typedesc[I]): I = I.low\n",  # STYLE.md §1
      "func pick[I: Basis | Grade](t: typedesc[I]): I = I.low\n",  # private: no export marker
      "proc `+`*[T: A | B](a, b: T): T = a\n",
      "type Foo[T: A | B] = object\n",
      "type\n  Bar[T: A | B] = object\n    x: T\n",  # entry of `type` section
    ]:
      check kept.isSettled
    check "proc f() =\n  x[i - 1] = 5\n".fixed == "proc f() =\n  x[i-1] = 5\n"  # selector still
    check "func p[T](a: seq[T]): T = a[a.len - 1]\n".fixed ==
      "func p[T](a: seq[T]): T = a[a.len-1]\n"


  test "asymmetric spacing stays, since lexer reads it: `a -b` is call of prefix operand":
    for kept in ["echo -b\n", "a- b\n", "echo $x & y\n", "f(x)  -y\n", "a ⊖b\n"]:
      check checkSpacing("a.nim", kept).len == 0  # neither reported
      check kept.fixed == kept  # nor rewritten


  test "operator ending line takes one space before it":
    check "let s = \"a\"&\n  \"b\"\n".fixed == "let s = \"a\" &\n  \"b\"\n"
    check "let s = a  &  # Why.\n  b\n".fixed == "let s = a &  # Why.\n  b\n"  # comment ends line


  test "prefix operator is glued to its operand, but minus before number stays":
    check "let x = - y\nf(@ [1], ^ 2)\n".fixed == "let x = -y\nf(@[1], ^2)\n"
    check checkSpacing("a.nim", "let x = - 1\n").len == 0  # glued would be literal `-1`


  test "operator after pragma or keyword of type class stands binary, so it takes both spaces":
    # Case held: `lib/pure/sugar.nim` and `lib/pure/concurrency/atomics.nim` of Nim 2.4.4.
    #   Fix glued operator to its right, and compiler then refused file.
    # Domain: pragma, and each keyword that names type class by itself.
    let arrow = "type F = (string {.noSideEffect.} -> string)\n"
    check arrow.isSettled
    check "let f = (a: int) {.closure.}  =>  a\n".fixed == "let f = (a: int) {.closure.} => a\n"
    for keyword in [
      "distinct", "enum", "func", "iterator", "object", "out", "proc", "ptr", "ref", "static",
      "tuple", "type", "var",
    ]:
      let class = "type T = int | " & keyword & " | pointer\n"
      check class.isSettled
      check class.replace(" | ", "|").fixed == class
    check "return - x\n".fixed == "return -x\n"  # other keyword opens operand


  test "empty pragma keeps its space, since glued pair opens no pragma":
    # Case held: `{. .}` in `tests/effects/teffects1.nim` of Nim 2.4.4, which fix wrote `{..}`.
    check "proc f: int {. .}\n".isSettled
    check "proc f: int {.  .}\n".fixed == "proc f: int {.  .}\n"  # never read
    check "proc f: int {. raises: [] .}\n".fixed == "proc f: int {.raises: [].}\n"


  test "prefix operator before operator keeps one space, since glued pair lexes one operator":
    check STACKED.fixed ==
        "let d = (|∙ ⊖(m ∧ n)) div (|∙(⊖m ∧ ⊖n))\nlet x = - -y\nlet z = - -y + (+ -1)\n"
    check STACKED.fixed.isSettled  # spaced form passes check
    for kept in ["let d = (|∙ ⊖(m ∧ n))\n", "let x = - -y\n", "let x = + -1\n", "f($ -x)\n"]:
      check kept.isSettled  # `|∙⊖`, `--`, `+-` and `$-` would each lex as one operator
    # Case as found (review of #1700): `t[f(s∧"t")-2]` compiled nowhere.
    #   Nim lexes string glued after glyph as raw string of that name (`std/macros`, 2.4.4).
    for kept in [
      "let x = t[f(s ∧ \"t\")]\n", "let x = ⊖ \"t\"\n", "let x = t[s ∧ \"\"\"t\"\"\"]\n",
      "let x = t[1'i8 ∧ s]\n",  # Nim lexes `i8∧s` as one suffix
    ]:
      check kept.isSettled
    for (breach, wanted) in [
      ("let x = t[s ∧ u & \"t\"]\n", "let x = t[s∧u&\"t\"]\n"),  # ASCII operator before string
      ("let x = t[1 ∧ s + 1'i8 * 2]\n", "let x = t[1∧s+1'i8*2]\n"),
        # literal without suffix before glyph, and one with suffix before ASCII operator
    ]:
      check breach.fixed == wanted
    let found = checkSpacing("a.nim", "let x = -  -y\n")
    check found.len == 1
    check found[0].brief.startsWith("prefix operator takes one space before operand it would")
    check found[0].brief.endsWith(
      "got `-  -y`; help: put one space between the prefix operator and its operand"
    )


  test "fix reads every token as written, operator tokens among them, so splits and merges none":
    for source in FIXTURES:
      check source.fixed.spellings == source.spellings
      check source.fixed.isSettled


  test "comma and colon take no space before them and one after":
    check "f(a,b ,c,  d)\n".fixed == "f(a, b, c, d)\n"
    check "proc f(x:int, y :string) = discard\nlet t = {\"a\":1}\n".fixed ==
      "proc f(x: int, y: string) = discard\nlet t = {\"a\": 1}\n"
    check checkSpacing("a.nim", "f(a,b)\n")[0].brief.startsWith("comma takes")
    check checkSpacing("a.nim", "let a: int\nlet e = {:}\n").len == 0  # empty table stays


  test "semicolon takes no space before it and one after, as comma does":
    check "func f(a, b: int;c: string ; d: char): int = a\n".fixed ==
      "func f(a, b: int; c: string; d: char): int = a\n"
    check "a = 1;b = 2\n".fixed == "a = 1; b = 2\n"
    check checkSpacing("a.nim", "f(a, b: int;c: X)\n")[0].brief.startsWith("semicolon takes")
    check "proc f(a, b: int;\n       c: X) = discard\n".isSettled  # line break is not gap


  test "bracket holds no space inside it, and prefix operator after it glues":
    check "f( a, b )\nlet s = @[ 1 ]\nproc g() {. inline .}\nlet u = ( |∙ x)\n".fixed ==
      "f(a, b)\nlet s = @[1]\nproc g() {.inline.}\nlet u = (|∙x)\n"
    check checkSpacing("a.nim", "f( a)\n")[0].brief.startsWith("bracket holds")


  test "gap that would merge two tokens stays: `[:`, colon after operator":
    for kept in ["let a = b[ : c]\n", "type T = object\n  x* : int\n"]:
      check kept.fixed == kept


  test "`=` takes one space each side, wherever it stands":
    check "f(a=1, b  =  2)\nproc g(a=1)= discard\nx=1\nlet y  =2\n".fixed ==
      "f(a = 1, b = 2)\nproc g(a = 1) = discard\nx = 1\nlet y = 2\n"
    check checkSpacing("a.nim", "x=1\n")[0].brief.startsWith("`=` takes one space")
    for kept in ["Foo(a: 1)\n", "proc f() =\n  discard\n"]:
      check kept.fixed == kept
    check "x=-1\n".fixed == "x =- 1\n"  # `=-` is one operator, as lexer reads it


  test "never read: export marker, type colon, field dot, paths of imports, strings, comments":
    let kept = "import std/os, ../a\nexport b/c\nproc f*(x: int): int = x.y\n" &
      "type T* = object\n  a*, b*: int\nlet s = \"a+b\"  # c+d\nlet q = `+`(1, 2)\n" &
      "proc `+`*(a, b: T): T = a\nvar u*, v*: int\n"
    check checkSpacing("a.nim", kept).len == 0
    check kept.fixed == kept


  test "glued `*` after name inside expression multiplies, since such name declares nothing":
    check "let z = PI*(a + b)\nf(c, d*[1])\n".fixed == "let z = PI * (a + b)\nf(c, d * [1])\n"


  test "glued `*` before `:` or `,` marks export, after `case` and in branch as elsewhere":
    let kept = "type\n  Step* = object\n    case is_read*: bool\n    of true: a*, b*: int\n" &
      "    else: fixer*: Fixer\n"  # Case of #781, and form of `reports.nim`.
    check kept.isSettled
    check "case n*m\nof 0: discard\nelse: discard\n".fixed ==
      "case n * m\nof 0: discard\nelse: discard\n"  # Operand follows: `*` multiplies.


  test "fix never writes wide line; finding stays for hand":
    let line = "let a = " & "x".repeat(89) & "+y\n"  # 99 runes; spaced, 101
    check checkSpacing("a.nim", line).len == 1
    check line.fixed == line


  test "fix held on no line widens it, and keeps width guard on held line":
    let
      line = "let a = " & "x".repeat(89) & "+y\n"  # 99 runes; spaced, 101
      spaced = "let a = " & "x".repeat(89) & " + y\n"
    check fixSpacing("a.nim", line, Held()).source == spaced  # no line held: widens
    check fixSpacing("a.nim", line, Held(lines: @[2])).source == spaced  # other line held
    check fixSpacing("a.nim", line, Held(lines: @[1])).source == line  # its line held
    check fixSpacing("a.nim", line, EVERY).source == line  # every line held, as two arguments


  test "clean source passes through unchanged":
    let clean = "let x = a + b\nfor i in 0..<n: echo -i\nf(name = 1, b: 2)\n"
    check clean.isSettled
    check fixSpacing("a.nim", clean).fixed.mapIt(it.line).len == 0
