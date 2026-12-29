## Hold separators and wrapping of lists (Article X.3, STYLE.md §5).
##   Each breach is reported and fixed into its one layout.
##   What rule leaves to hand is neither reported nor fixed.
##   Fix changes nothing else, and nothing second time.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[reports, wrapping]
import ./readings


const  #  Quote examples of STYLE.md §5, and name that pushes line past its limit.
  EXAMPLE_PARAMETERS_LINE =
    "func filterFactors(\n" &
    "  cayley: var Cayley1D, factors: seq[Basis], as_exclusions = false\n" &
    ") {.compileTime.} =\n" &
    "  discard\n"
    ## Quote STYLE.md §5, first signature example, as written there.
  EXAMPLE_GROUPS =
    "func constructProductsTransitional(\n" &
    "  complement, dual: Cayley1D; wedges: Spatial[Cayley2D]; chirality: Chirality; " &
    "space: Space\n" &
    "): array[Order, Cayley2D] {.compileTime.} =\n" &
    "  discard\n"
    ## Quote STYLE.md §5, second signature example, as written there.
  EXAMPLE_CALL =
    "const\n" &
    "  CAYLEY_EXPAND_BULK_RIGHT* = constructProductInterior(\n" &
    "    CAYLEYS_DUAL.base.right,\n" &
    "    CAYLEYS_WEDGE.base,\n" &
    "    Chirality.Right\n" &
    "  )\n"
    ## Quote STYLE.md §5 call example, as written there.
  EXAMPLE_DECLARATIVE =
    "defineOperator(\n" &
    "  symbols = \"∧\",\n" &
    "  docs = \"Multiply multivectors through exterior product, i.e. 𝐦 ∧ 𝐧.\",\n" &
    "  cayley = CAYLEYS_WEDGE.base\n" &
    ")\n"
    ## Quote Article X example of declarative call, as written there.
  EXAMPLE_CONTINUATION =
    "result.add BasisSigned(\n" &
    "  basis: product.basis,\n" &
    "  is_negated: (\n" &
    "    m_from.is_negated xor\n" &
    "    n_from.is_negated xor\n" &
    "    term.is_negated\n" &
    "  )\n" &
    ")\n"
    ## Quote STYLE.md §5 example of call whose argument opens its own line, as written there.
  NAME_LONG = "constructProductsAcrossEveryOrderOfGradeAndChirality"
    ## Name long enough to push signature or call past `LINE_MAX`.


func fixed(source: string): string =
  ## Fix wrapping of source, as `koch fix` does.
  fixWrapping("a.nim", source).source


func reported(source: string): seq[Report] =
  ## Collect reports of every wrapping check over source.
  checkSeparators("a.nim", source) & checkSignatures("a.nim", source) & checkCalls("a.nim", source)

func messages(source: string): seq[string] = source.reported.mapIt(it.brief)
  ## Collect messages every wrapping check reports over source.


func isSettled(source: string): bool =
  ## Decide whether source reports no wrapping finding and fixes to itself again.
  source.isSettledBy(source.reported, fixWrapping("a.nim", source))


func isBrokenAlone(source: string): bool =
  ## Decide whether fix breaks lines alone.
  ##   Operator tokens read same in same order, and fixed source settles.
  source.fixed.operators == source.operators and source.fixed.isSettled



suite "Wrapping":
  test "parameters take `,` while each type appears once, and `;` where group shares one":
    let breach = "proc f(a: int; b: string) = discard\nproc g(a, b: int, c: string) = discard\n"
    check checkSeparators("a.nim", breach).len == 2
    check fixSeparators("a.nim", breach).source ==
      "proc f(a: int, b: string) = discard\nproc g(a, b: int; c: string) = discard\n"
    check breach.fixed.isSettled
    let wrapped = "proc g(\n  a, b: int,\n  c: string,\n) = discard\n"
    check fixSeparators("a.nim", wrapped).source ==
      "proc g(\n  a, b: int;\n  c: string;\n) = discard\n"  # trailing too, lines kept
    check wrapped.fixed == "proc g(\n  a, b: int;\n  c: string;\n) = discard\n"  # mark keeps split
    let typed = "type P = proc (a: int; b: int): int\nlet l = proc (a: int; b: int): int = a\n"
    check typed.fixed ==
      "type P = proc (a: int, b: int): int\nlet l = proc (a: int, b: int): int = a\n"
    let untyped = "template t(a; b: int) = discard\n"
    check untyped.fixed == untyped  # group without type is read by no rule


  test "tuple type takes `,` between fields, its comments kept":
    let tuples = "type T = tuple[a, b: int; c: string]\nlet u: tuple[\n  x: int;  # Why.\n" &
      "  y: int;\n] = (1, 2)\n"
    check checkSeparators("a.nim", tuples).mapIt(it.brief).allIt(it.startsWith("tuple type"))
    check fixSeparators("a.nim", tuples).source == "type T = tuple[a, b: int, c: string]\n" &
      "let u: tuple[\n  x: int,  # Why.\n  y: int,\n] = (1, 2)\n"
    check checkSeparators("a.nim", "let p = (a; b)\n").len == 0  # statement list, no tuple


  test "signature that fits joins one line; one that fits nowhere takes one group to line":
    let joined = "func f(\n    a: int, b: int\n): int =\n  a\n"
    check checkSignatures("a.nim", joined)[0].brief.endsWith("got `3` lines; expect `1`; help: " &
      "keep the signature on one line where it fits, else put its parameters on one line of " &
      "their own, else one group on each line")  # lines rewrite gives
    check fixSignatures("a.nim", joined).source == "func f(a: int, b: int): int =\n  a\n"
    check fixSignatures("a.nim", joined).fixed[0].rule == Rule.WrappingSignature
    let
      groups = ["alpha: Cayley1D", "beta: Spatial[Cayley2D]", "gamma: Chirality", "delta: Space",
                "epsilon: Grade", "zeta: Order"]
      wide = "func " & NAME_LONG & "(" & groups.join(", ") & "): int =\n  discard\n"
    check wide.fixed == "func " & NAME_LONG & "(\n" & groups.mapIt("  " & it).join(",\n") &
      "\n): int =\n  discard\n"  # parameters fit no line of their own either; none after last
    check wide.fixed.isSettled
    let marked = "func f(\n  a: int,\n  b: int,\n): int =\n  a\n"
    check marked.isSettled  # separator after last group marks split hand wants, though it fits
    check marked.replace("b: int,\n", "b: int\n").fixed == "func f(a: int, b: int): int =\n  a\n"
      # without it, split joins where it fits


  test "parameters take one line of their own where it fits, and mark keeps hand's split":
    check EXAMPLE_PARAMETERS_LINE.isSettled
    let indented = EXAMPLE_PARAMETERS_LINE.replace("\n  cayley", "\n    cayley")
    check indented.fixed == EXAMPLE_PARAMETERS_LINE  # re-indented one level
    let flat = "func filterFactors(cayley: var Cayley1D, factors: seq[Basis], as_exclusions = " &
      "false) {.compileTime.} =\n  discard\n"
    check flat.fixed == EXAMPLE_PARAMETERS_LINE  # 102 runes on one line
    check EXAMPLE_GROUPS.isSettled
    let lines_group = "func constructProductsTransitional(\n  complement, dual: Cayley1D;\n" &
      "  wedges: Spatial[Cayley2D];\n  chirality: Chirality;\n  space: Space\n" &
      "): array[Order, Cayley2D] {.compileTime.} =\n  discard\n"
    check lines_group.fixed == EXAMPLE_GROUPS  # parameters line of 91 runes fits
    check lines_group.replace("space: Space\n", "space: Space;\n").isSettled  # mark keeps it
    let operator = "macro defineOperator(\n  symbols, docs: static[string];\n" &
      "  cayley: static[Cayley2D];\n  as_unary: static[bool] = false;\n): untyped =\n  discard\n"
    check operator.isSettled  # `operators.nim:65` of PGA library: one group to line, as hand marked
    let mapping = "macro defineOperator(\n  symbols, docs: static[string];\n" &
      "  cayley: static[Cayley1D];\n): untyped =\n  discard\n"
    check mapping.isSettled  # `operators.nim:19`, which fits joined: mark keeps hand's split
    let single = "proc " & NAME_LONG & "(parameter_named_at_length: Multivector): Multivector =\n"
    check single.fixed == "proc " & NAME_LONG & "(\n  parameter_named_at_length: Multivector\n" &
      "): Multivector =\n"  # parameters line, no separator after last
    check single.fixed.isSettled


  test "signature holding comment, or fitting where body after `=` does not, stays":
    let commented = "func f(\n  a: int,  # Why.\n  b: int,\n): int = a\n"
    check commented.fixed == commented
    let body = "func f(a: int): int = " & "a + ".repeat(20) & "a\n"
    check checkSignatures("a.nim", body).len == 0  # moving body and wrapping are two answers


  test "call that fits joins; one that fits not takes one argument to line, none after last":
    check fixCalls("a.nim", "foo(\n  a,\n  b\n)\n").source == "foo(a, b)\n"  # no comma after last
    check fixCalls("a.nim", "x\nfoo(\n  a\n)\ny\n").fixed.mapIt(it.line) == @[2]  # line as given
    check "if foo(\n  a\n):\n  discard\n".fixed == "if foo(a):\n  discard\n"  # `:` of `if`
    let wide = "  result.add " & NAME_LONG & "(path, line, \"message long enough to cross " &
      "column one hundred\")\n"
    check wide.fixed == "  result.add " & NAME_LONG & "(\n    path,\n    line,\n" &
      "    \"message long enough to cross column one hundred\"\n  )\n"  # no comma after last
    let own_line = "  result.add finding(\n    path, 0, \"" & "x".repeat(84) & "\",\n  )\n"
    check own_line.fixed == "  result.add finding(\n    path,\n    0,\n    \"" & "x".repeat(84) &
      "\",\n  )\n"  # comma after last argument: one argument to line
    for example in [EXAMPLE_CALL, EXAMPLE_DECLARATIVE, EXAMPLE_CONTINUATION]:
      check example.isSettled


  test "call one argument to line with comma after last stays so, though it fits on one line":
    let enumerated = "  newEnum(\n    ident\"Basis\",\n" &
      "    fields = vectors.map(b => ident(b.toBasisName)),\n    public = true,\n" &
      "    pure = true,\n  )\n"
    check enumerated.isSettled  # `algebra.nim` of PGA library, comma marks split hand wants
    let bare = enumerated.replace("pure = true,", "pure = true")
    check bare.fixed == "  newEnum(ident\"Basis\", fields = vectors.map(b => " &
      "ident(b.toBasisName)), public = true, pure = true)\n"  # no comma after last: joins
    check bare.fixed.isSettled
    let wide = "  result.add " & NAME_LONG & "(path, line, \"message long enough to cross " &
      "column one hundred\")\n"
    check wide.fixed.isSettled  # split fits no line, so second run keeps it
    check wide.fixed.replace(NAME_LONG, "f").fixed == "  result.add f(path, line, \"message " &
      "long enough to cross column one hundred\")\n"  # split knoller made joins after rename
    let hugged = "  result[a][b].add(BasisSigned(\n    basis: term.basis,\n" &
      "    is_negated: dual_signed.is_negated xor term.is_negated,\n  ))\n"
    check hugged.isSettled  # call hand hugs keeps its hug, inner one to line


  test "call with no comma after last argument keeps hand's line breaks where each line fits":
    let shared = "      result[b].add BasisSigned(\n        basis: b_to.basis, is_negated: " &
      "b_from.is_negated xor term.is_negated xor b_to.is_negated\n      )\n"
    check shared.isSettled  # `cayleys.nim` of PGA library, arguments on one line of their own
    let crossing = shared.replace("b_to.is_negated\n", "b_to.is_negated_at_length\n")
    check crossing.fixed == "      result[b].add BasisSigned(\n        basis: b_to.basis,\n" &
      "        is_negated: b_from.is_negated xor term.is_negated xor " &
      "b_to.is_negated_at_length\n      )\n"  # shared line crosses `LINE_MAX`: one to line
    check crossing.fixed.isSettled
    let hand = "foo(alpha_argument_held_at_great_length, beta_argument_held_at_great_length,\n" &
      "    gamma_argument_held_at_great_length)\n"
    check hand.isSettled  # break after comma kept, each line fits


  test "outermost call crossing column splits first, then each line it leaves":
    let nested = "let x = outer(first_argument_of_outer, " & NAME_LONG & "(inner_first, " &
      "inner_second_argument))\n"
    check nested.fixed == "let x = outer(\n  first_argument_of_outer,\n  " & NAME_LONG &
      "(inner_first, inner_second_argument)\n)\n"
    check nested.fixed.isSettled


  test "argument wrapped by hand keeps its breaks, and hand-shaped list keeps its rows":
    let continued = "  result.add finding(\n    path, 0,\n    \"" & "x".repeat(90) & "\" &\n" &
      "      name,\n  )\n"
    check continued.fixed == "  result.add finding(\n    path,\n    0,\n    \"" & "x".repeat(90) &
        "\" &\n    name,\n  )\n"  # argument opens its line, so continuation stays flat
    let rows = "check foo(bar, @[\n  1, 2,\n  3, 4,\n])\n"
    check rows.fixed == "check foo(\n  bar,\n  @[\n    1, 2,\n    3, 4,\n  ]\n)\n"
    check rows.fixed.isSettled


  test "bracket spanning lines after split call keeps its indent":
    # Case as found (#1980): each pass moved list of `test_blocks.nim` of `knower` two further in.
    #   Passes ended at `LINE_MAX`, or at bound of passes, so list stood up to 14 spaces too deep.
    # Domain: list, table and group, after operator and after field, at each of two indents.
    let argument = "\"" & "x".repeat(60) & "\".replace(\"a\", \"b\")"
    for indent in ["", "    "]:
      for (between, opened, closed) in [
        (") == ", "@[", "]"), (") & ", "{", "}"), (") + ", "(", ")"), (").len == ", "@[", "]"),
      ]:
        let source = [
          "check " & NAME_LONG & "(", "  " & argument, between & opened, "  1,", "  2,", closed,
        ].mapIt(indent & it & "\n").join
        check source.isSettled


  test "line no call split fits breaks after operator of lowest precedence, latest that fits":
    let
      sum = "offset_x * bounds.forward.x + offset_y * bounds.forward.y + " &
          "offset_z * bounds.forward.z"
      statement = "  let depth = " & sum & "\n"  # 101 runes
    check statement.fixed == "  let depth = offset_x * bounds.forward.x + offset_y * " &
        "bounds.forward.y +\n      offset_z * bounds.forward.z\n"  # `+` before `*`, second `+`
    check checkCalls("a.nim", statement).mapIt(it.rule) == @[Rule.WrappingOperator]
    let mixed = "  check " & "a".repeat(40) & " + " & "b".repeat(20) & " and " &
        "c".repeat(30) & "\n"
    check mixed.fixed == "  check " & "a".repeat(40) & " + " & "b".repeat(20) & " and\n" &
        "      " & "c".repeat(30) & "\n"  # `and` binds loosest, so breaks first
    for source in [statement, mixed]: check source.isBrokenAlone


  test "report of operator break counts visible characters, so mark joins its character":
    let statement = "  let label = \"" & "𝐦̂".repeat(45) & "\" & \"" & "x".repeat(40) & "\"\n"
    check checkCalls("a.nim", statement).mapIt(it.message) == @[
      "Line fitting nowhere breaks after its operator of lowest precedence; got `106` characters."
    ]  # 151 runes, since each `𝐦̂` is rune and its mark


  test "operator break holds inside split call, under `if`, and on continuation line":
    let call = "  result.add finding(path, \"" & "x".repeat(60) & "\" & name & \"" &
        "y".repeat(30) & "\")\n"
    check call.fixed == "  result.add finding(\n    path,\n    \"" & "x".repeat(60) &
        "\" & name &\n    \"" & "y".repeat(30) & "\"\n  )\n"  # argument opens line: flat
    let condition = "  if " & "a".repeat(45) & " and " & "b".repeat(45) & ":\n    discard\n"
    check condition.fixed == "  if " & "a".repeat(45) & " and\n      " & "b".repeat(45) &
        ":\n    discard\n"  # condition four in, body two
    let continued = "  let x = first +\n      " & "a".repeat(45) & " + " & "b".repeat(47) & "\n"
    check continued.fixed == "  let x = first +\n      " & "a".repeat(45) & " +\n      " &
        "b".repeat(47) & "\n"  # continuation line keeps its indent
    let ranged = "  let r = " & "a".repeat(44) & " ..^ " & "b".repeat(45) & "\n"
    check ranged.fixed == "  let r = " & "a".repeat(44) & " ..^\n      " & "b".repeat(45) &
        "\n"  # compound operator stays whole
    for source in [call, condition, continued, ranged]: check source.isBrokenAlone


  test "call split comes before operator break, and line it cannot break stays":
    let split = "  let total = first_value + combine(alpha_argument, beta_argument, " &
        "gamma_argument, delta_argument_name)\n"  # 103 runes
    check split.fixed == "  let total = first_value + combine(\n    alpha_argument,\n" &
        "    beta_argument,\n    gamma_argument,\n    delta_argument_name\n  )\n"
    for kept in [
      "  let x = " & "a".repeat(45) & " + " & "b".repeat(45) & "  # Why.\n",  # comment
      "  let x = " & "a".repeat(30) & " + " & "b".repeat(48) & " * " & "c".repeat(48) & "\n",
      "foo(\n  " & "a".repeat(60) & " &\n  " & "b".repeat(60) & ",\n)\n",  # by hand
      "  let x = " & "a".repeat(45) & " in " & "b".repeat(45) & "\n",  # membership
      "  if a: " & "b".repeat(45) & " + " & "c".repeat(45) & "\n",  # `:` before code
    ]:
      check kept.fixed == kept
      check checkCalls("a.nim", kept).len == 0


  test "continuation takes four spaces more than line opening it; call keeps one level":
    let hand = "let x = a +\n  b\ncheck c ==\n  d +\n  e\n"
    check checkContinuations("a.nim", hand).mapIt(it.line) == @[2, 4, 5]
    check checkContinuations("a.nim", hand)[0].brief.endsWith("got `2`; expect `4`; help: indent " &
      "the line 4 spaces more than its statement line")
    check hand.fixed == "let x = a +\n    b\ncheck c ==\n    d +\n    e\n"
    check hand.fixed.isSettled
    # Last line of 100 runes two spaces in crosses `LINE_MAX` four spaces in.
    let packed = "let x = a +\n  b +\n  " & "c".repeat(48) & " * " & "d".repeat(47) & "\n"
    check packed.fixed == packed  # run stays whole where one line would widen
    check checkContinuations("a.nim", packed).mapIt(it.line) == @[2, 3]  # findings stay
    for kept in [
      "if a and\n    b:\n  discard\n",  # condition four in already
      EXAMPLE_CALL,  # arguments one level in
      "let x = a +\n  # Why.\n  b\n",  # comment line between
      "let x = a +\n  @[\n    1,\n  ]\n",  # last line leaves bracket open
    ]:
      check checkContinuations("a.nim", kept).len == 0
      check kept.fixed == kept


  test "chain opening after `=` takes four spaces past its statement line, every line alike":
    let ranges = "const\n  RANGES_NOTO_SANS_MATH =\n    \"20-7e a0 a7 33a 33f \" &\n" &
        "    \"346 34d 391-3a1 2016 \" &\n    \"2018-2019 201c-201d \"\n"
    check checkContinuations("a.nim", ranges).mapIt(it.line) == @[3, 4, 5]
    check ranges.fixed == "const\n  RANGES_NOTO_SANS_MATH =\n      \"20-7e a0 a7 33a 33f \" &\n" &
        "      \"346 34d 391-3a1 2016 \" &\n      \"2018-2019 201c-201d \"\n"  # flat
    check ranges.fixed.isSettled
    let staircase = "let s =\n  \"a \" &\n      \"b \" &\n      \"c\"\n"
    check staircase.fixed == "let s =\n    \"a \" &\n    \"b \" &\n    \"c\"\n"  # one indent
    check "result.origin =\n  a +\n    b\n".fixed == "result.origin =\n    a +\n    b\n"
    for kept in [
      "let x =\n  a\n",  # value of one line keeps one level
      "let x =\n  if c: a\n  else: b\n",  # `if` expression too
      "let x =\n  @[\n    1, 2,\n    3, 4,\n  ]\n",  # hand-shaped list too
      "let x =\n  foo(\n    \"" & "a".repeat(50) & "\",\n    \"" & "b".repeat(50) &
          "\",\n  )\n",  # call split over lines too
      "proc f() =\n  a\n",  # body of routine
      "let f = proc () =\n  a\n",  # body of lambda
      "type\n  T =\n    object\n",  # type
      "let x =\n    a +\n    # Why.\n    b\n",  # comment line inside value
    ]:
      check checkContinuations("a.nim", kept).len == 0
      check kept.fixed == kept
    check checkContinuations("a.nim", "foo(\n  name =\n    1,\n)\n").len == 0  # call's own


  test "expression whose first piece opens its own line keeps every piece at its indent":
    let
      argument = "static:\n  doAssert IS_RIGID or DIMENSIONS >= 3,\n" &
          "    &\"Conformal Geometric Algebras must have dimensionality of 3 or more \" &\n" &
          "    &\"(2 Conformal + 1 Euclidean); got `{DIMENSIONS}`.\"\n"
      bracket = "let p = BasisSigned(\n  basis: b,\n  is_negated: (\n" &
          "    m_from.is_negated xor\n    n_from.is_negated xor\n    term.is_negated\n  ),\n)\n"
      binding = "let\n  is_negated = (\n    c_dual.is_negated xor\n" &
          "    c_complement.is_negated\n  )\n"
      condition = "if products.len != 0 and cayley[b][0].basis notin products or\n" &
          "    (as_exclusions and cayley[b][0].basis in products):\n  discard\n"
    for kept in [argument, bracket, binding, condition]:
      check checkContinuations("a.nim", kept).len == 0  # shapes of PGA library, as written
      check kept.fixed == kept
    let stepped = "let x = (\n  a xor\n      b xor\n      c\n)\n"
    check checkContinuations("a.nim", stepped).mapIt(it.line) == @[3, 4]
    check checkContinuations("a.nim", stepped)[0].brief.endsWith("got `4`; expect `0`; help: " &
      "indent the line no deeper than the line where its first piece opens")
    check stepped.fixed == "let x = (\n  a xor\n  b xor\n  c\n)\n"  # flat at first piece
    check "doAssert c,\n  \"a \" &\n      \"b\"\n".fixed == "doAssert c,\n  \"a \" &\n  \"b\"\n"
    for kept in [
      "foo(\n  name = a +\n      b,\n)\n",  # named argument opens mid-line
      "foo(\n  x, a +\n      b,\n)\n",  # after other code
      "let x = a +\n    b\n",  # after statement head
      "func f(): bool =\n  a or\n      b\n",  # bare value opens its statement line
    ]:
      check checkContinuations("a.nim", kept).len == 0  # four spaces past statement line
    let bare = "func f(): bool =\n  a or\n  b\n"  # no bracket or comma sets value apart from body
    check bare.fixed == bare.replace("\n  b", "\n      b")
    check bare.fixed.isSettled


  test "block head whose last line would stand at body's indent takes four spaces past first":
    let
      head = "proc p() =\n  if check(a_long_name, first_condition or second_condition or\n" &
        "    second_condition and first_condition):\n    echo a_long_name\n"
      lifted = head.replace("\n    second_condition", "\n      second_condition")
    check checkContinuations("a.nim", head).mapIt(it.line) == @[3]
    check checkContinuations("a.nim", head)[0].brief.endsWith("got `2`; expect `4`; help: indent " &
      "the line 4 spaces more than the first line of the head")
    check head.fixed == lifted  # head reads apart from body
    check lifted.isSettled  # second run writes nothing
    let nested = "proc p() =\n  for x in (a, (b,\n      c),\n    d):\n    discard\n"
    check nested.fixed == "proc p() =\n  for x in (a, (b,\n        c),\n      d):\n    discard\n"
      # one step for every line, so hand's shape stays
    for kept in [
      "proc p() =\n  for b in x:\n    if (products.len != 0 and b.basis notin products) or\n" &
        "        (as_exclusions and b.basis in products):\n      cayley[bm][bn] = @[]\n",
      "proc p() =\n  if someCall(\n    argument_one,\n    argument_two,\n  ):\n    body()\n",
      EXAMPLE_PARAMETERS_LINE,  # signature layouts of STYLE.md §5
      EXAMPLE_GROUPS,
      "static:\n  doAssert IS_RIGID or DIMENSIONS >= 3,\n" &
        "    &\"Conformal Geometric Algebras must have dimensionality of 3 or more \" &\n" &
        "    &\"(2 Conformal + 1 Euclidean); got `{DIMENSIONS}`.\"\n",  # no body under it
    ]:
      check checkContinuations("a.nim", kept).len == 0
      check kept.fixed == kept


  test "block head lift held on no line widens it, and keeps width guard on held line":
    let
      wide = "proc p() =\n  if check(a, first or\n    " & "b".repeat(45) & " + " & "c".repeat(45) &
        "):\n    discard\n"  # line 3 of 99 runes; four spaces past first, 101
      lifted = wide.replace("\n    b", "\n      b")
    check STEPS_WRAPPING[3].run("a.nim", wide, Held()).source == lifted  # no line held: widens
    check STEPS_WRAPPING[3].run("a.nim", wide, Held(lines: @[3])).source == wide  # its line held


  test "call holding comment, long string spanning lines, or block stays":
    for kept in [
      "foo(\n  a,  # Why.\n  b\n)\n",
      "foo(\n  \"\"\"\ntext\n\"\"\",\n)\n",
      "foo(a,\n  proc () = discard)\n",
      "test(\"name\"):\n  discard\n",
      "foo(a) do (x: int):\n  discard\n",
    ]:
      check checkCalls("a.nim", kept).len == 0
    check "foo(\n  a,  # Why.\n  b\n)\n".isSettled  # no rule writes separator after last


  test "no list takes separator after its last item from fixer, and one hand wrote stays":
    let
      (x, y) = ("\"" & "x".repeat(50) & "\"", "\"" & "y".repeat(50) & "\"")
      lists = "let\n  a = @[\n    " & x & ",\n    " & y & "\n  ]\n  b = {\n    " & x & ",\n    " &
        y & "\n  }\n  c = (\n    " & x & ",\n    " & y & "\n  )\n  d = Foo(\n    x: 1,  # Why.\n" &
        "    y: 2\n  )\n"
      imported = "import ./[\n  " & "a".repeat(50) & ",\n  " & "b".repeat(50) & "\n]\n"
    for bare in [lists, imported]:
      check bare.isSettled  # array, set, tuple, constructor and import bracket take none
    check lists.replace(y & "\n", y & ",\n").replace("y: 2\n", "y: 2,\n").isSettled
    check imported.replace("b\n]", "b,\n]").isSettled  # separator hand wrote stays
    check "let a = @[\n  1,\n  2\n]\n".isSettled  # fits joined: rows kept, and no comma written
    check "foo(\n  a,\n  b\n)\n".fixed == "foo(a, b)\n"  # fits joined: call joins, no comma



  test "clean source passes through unchanged":
    let clean = "proc f(a: int, b: string): int =\n  foo(a, b)\n\nlet x = @[\n  1,\n  2,\n]\n"
    check clean.isSettled
