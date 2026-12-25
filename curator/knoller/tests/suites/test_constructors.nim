## Replicate STYLE.md §5 on constructor package calls both ways.
##   Subject test gives one answer for one routine.
##     So check reports form fewer calls across package take, and fix writes none.
##   Case held (rule 15 of #443): `initElement(Basis.origin)` and `initElement(Basis.scalar, 𝐬 / 𝑡)`
##       beside four dotted calls.
##     Case is lines 398 of `pga/operators.nim` and 344 of `tests/suites.nim` of PGA library at
##         `3d9696e`.
##     Domain: each form, each tie, and each call of neither form.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[chain, constructors, reports, rules]


const  #  Quote modules of PGA library that declare constructor, and that call it.
  DECLARING = "func initElement*(b: Basis, scalar = 1.0): Multivector = discard\n"
    ## Declare constructor of package in module, as `pga/multivectors.nim` does.
  OPERATORS =
    "const e = initElement(Basis.origin)\n" &
    "let h = g.basis.initElement(if g.is_negated: -1 else: 1)\n" &
    "const f = Basis.infinity.initElement()\n"
    ## Quote calls of `pga/operators.nim`: one prefix, two by dot.
  SUITES =
    "for b in Basis: elements[b] = b.initElement(1)\n" &
    "let e = Basis.scalar.succ.initElement\n" &
    "check x =~ initElement(Basis.scalar, s / t) + y\n"
    ## Quote calls of `tests/suites.nim`: two by dot, one prefix.


func reported(sources: openArray[string]): seq[(int, int, string)] =
  ## Report each call of constructor in each source, as index of source, line and message.
  ##   Each report is of rule of conversion prefix, else message names rule it got.
  let calls = callsConstructor(sources)
  for k, source in sources:
    for report in checkConstructors("a.nim", source, calls):
      let message = if report.rule == Rule.PrefixConversion: report.brief else: $report.rule
      result.add (k, report.line, message)



suite "Style §5: Constructor":
  test "form fewer calls of constructor take across package reports, and fix writes none":
    let
      calls = callsConstructor([DECLARING, OPERATORS, SUITES])
      fixed = [DECLARING, OPERATORS, SUITES].mapIt(formatted("a.nim", it, Dialect.Module).source)
    check callsConstructor(fixed) == calls  # fix rewrites no call to other form
    check calls.mapIt((it.name, it.dotted, it.prefixed)) == @[("initElement", 4, 2)]
    let found = reported([DECLARING, OPERATORS, SUITES])
    check found.mapIt((it[0], it[1])) == @[(1, 1), (2, 3)]  # each prefix call
    check found[0][2] == "routine takes one call form on plain first argument across package, " &
      "where `4` calls take dot; got `initElement(Basis.origin)`; help: write the call by dot " &
      "on its first argument, as the package does"
    check found[1][2].endsWith("got `initElement(Basis.scalar, s / t)`; help: write the call by " &
      "dot on its first argument, as the package does")
    let fewer = reported([DECLARING, "let a = initElement(x)\nlet b = initElement(y, 2)\n" &
      "let c = z.initElement\n"])
    check fewer.mapIt(it[1]) == @[3]  # dotted call is one fewer
    check fewer[0][2].endsWith("`2` calls take prefix call; got `z.initElement`; help: write " &
      "the call as a prefix call, as the package does")
    let tie = reported([DECLARING, "let a = initElement(x)\nlet c = z.initElement(1)\n"])
    check tie.mapIt(it[1]) == @[1, 2]  # both forms where they tie
    check tie.allIt("`1` calls take each form" in it[2])


  test "call of neither form, constructor of no package, and routine of other verb count none":
    for neither in [
      "let a = initElement(x + y)\n",  # compound first argument
      "let a = initElement()\n",  # no argument
      "let a = initElement[float](x)\n",  # generic call
      "let a = initElement x\n",  # command call
      "let a = (x + y).initElement\n",  # compound receiver
      "import pga/multivectors\nlet a = multivectors.initElement(x)\n",  # module path
      "let a = initTable[string, int]()\nlet b = t.initTable\n",  # constructor no file declares
      "let a = initialize(x)\nlet b = x.initialize\n",  # `init` before no capital
      "let s = \"initElement(x)\"  # x.initElement\n",  # string and comment
    ]:
      let calls = callsConstructor([DECLARING, neither])
      check calls.mapIt(it.dotted + it.prefixed) == @[0]
    check callsConstructor(["let a = x.initFoo\nlet b = initFoo(y)\n"]).len == 0  # undeclared
