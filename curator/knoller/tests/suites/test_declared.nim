## Replicate declaration scanner of `declared.nim` header.
##   Scanner reads kind and reach of each name, and which parameter is generic.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/declared
import ./sources


func names(source: string): seq[string] =
  ## Read declared names of source, in order.
  source.declarations.mapIt(it.name)



suite "Internal: Declared Names":
  test "declarations of every kind are read":
    # List is whole, so name no line declares fails too, as `ctx` of comment would.
    let found = SOURCE.declarations
    check found.mapIt((it.line, it.name, it.kind)) == @[
      (4, "Chiral", KindName.Type),
      (4, "T", KindName.Placeholder),  # V.12
      (6, "base", KindName.Field),
      (7, "dir_hint", KindName.Field),
      (8, "Space", KindName.Type),
      (9, "Base", KindName.Member),  # V.11
      (9, "Anti", KindName.Member),
      (11, "LUT_GRADE_BY_BASIS", KindName.Binding),
      (12, "lut", KindName.Binding),
      (16, "ALGEBRA", KindName.Binding),
      (17, "tmp_count", KindName.Binding),
      (19, "m", KindName.Parameter),
      (19, "buf", KindName.Parameter),
      (19, "getGrade", KindName.Routine),  # follows its parameters
      (21, "text", KindName.Binding),
      (22, "i", KindName.Binding),
      (22, "err", KindName.Binding),
      (26, "x", KindName.Parameter),
      (26, "dest", KindName.Parameter),
      (26, "toJSON", KindName.Routine),
      (28, "cayley", KindName.Parameter),
      (28, "factors", KindName.Parameter),
      (28, "as_exclusions", KindName.Parameter),
      (28, "constructTable", KindName.Routine),
      (32, "Algebra", KindName.Type),
      (33, "args", KindName.Field),
    ]
    check found.filterIt(it.reach == Reach.Global).mapIt(it.name) ==
      @["LUT_GRADE_BY_BASIS", "ALGEBRA", "tmp_count"]
    check found.allIt(it.reach != Reach.Entry)  # source holds no entry block


  test "routine keeps its keyword, type it returns before pragmas, and `compileTime` among them":
    const source = """
func constructTable(count: int): seq[int] {.compileTime.} = discard
macro defineOperator(
  symbols: static string
): untyped =
  discard
proc emitObject*(meshes: var MeshSet): Outcome =
  discard
proc emitTestSkipped(): NimNode
    {.compileTime.} =
  discard
template borrowOperationsGrade(T: typedesc) = discard
func wedge*(m, n: Multivector): Multivector {.inline.} = m
"""
    let found = source.declarations
    check found.filterIt(it.kind == KindName.Routine).mapIt(
      (it.name, it.keyword, it.type_return, it.is_compile_time)
    ) == @[
      ("constructTable", "func", "seq[int]", true),
      ("defineOperator", "macro", "untyped", false),  # signature across lines
      ("emitObject", "proc", "Outcome", false),
      ("emitTestSkipped", "proc", "NimNode", true),  # pragma on own line
      ("borrowOperationsGrade", "template", "", false),  # returns none
      ("wedge", "func", "Multivector", false),  # body on same line
    ]
    check found.filterIt(it.kind != KindName.Routine).allIt(
      it.keyword.len == 0 and it.type_return.len == 0 and not it.is_compile_time
    )  # parameter and placeholder read none


  test "binding keeps value of its own line and chain below, its element where tuple gives one":
    const source = """
let (a_flags, _, b_flags) = (a.toFlags, skipped, b.toFlags)
let (left, right) = pair
let
  b_string = $b
  call = run(
    first = 1,
  )
var a, b: int = 0
for k in keys: discard
proc f(x = 1) = discard
let flags_c = c
  .dual
  .toFlags
"""
    check source.declarations.mapIt((it.name, it.value)) == @[
      ("a_flags", "a.toFlags"), ("b_flags", "b.toFlags"), ("left", ""), ("right", ""),
      ("b_string", "$b"), ("call", ""), ("a", ""), ("b", ""), ("k", ""), ("x", ""), ("f", ""),
      ("flags_c", "c.dual.toFlags"),
    ]  # tuple of no one value to each name, value past its line, shared value, no binding, chain


  test "type keeps value of its line, so alias names type it takes":
    const source = """
type
  MultivectorOf*[B: static Bases] = object
    elements: array[4, float]
  Multivector* = MultivectorOf[BASES_ALL]
type ProverOf = proc (pin: string): Prover {.closure.}
type Space {.pure.} = enum
  Base, Anti
"""
    check source.declarations.filterIt(it.kind == KindName.Type).mapIt((it.name, it.value)) == @[
      ("MultivectorOf", "object"),
      ("Multivector", "MultivectorOf[BASES_ALL]"),  # alias of instance (V.13)
      ("ProverOf", "proc (pin: string): Prover {.closure.}"),
      ("Space", "enum"),
    ]
    check source.declarations.filterIt(it.kind != KindName.Type).allIt(it.value.len == 0)


  test "bare keyword opens section, which keeps reach its names take":
    # Reach of section reads as `reach` reads binding on keyword's line (V.1, V.10).
    #   `when` opens no scope, routine, block and entry block do.
    const source = """
const
  A = 1
type  # Doc.
  B = int
when true:
  var
    c = 2
proc f() =
  let
    d = 3
when isMainModule:
  let
    e = 4
const G = 5
block:
  type
    H = int
"""
    check source.sectionsBare.mapIt((it.line, it.keyword, it.reach)) == @[
      (1, "const", Reach.Global), (3, "type", Reach.Global), (6, "var", Reach.Global),
      (9, "let", Reach.Local), (12, "let", Reach.Entry), (16, "type", Reach.Local),
    ]


  test "line of code stands inside body where `nim doc` reads no doc of its declaration":
    # Ruling D1 b of #1020 marks such doc `#` and two spaces.
    #   Suite "Article VI.9" of `test_declarations.nim` holds what `nim doc` reads:
    #     None in body of routine, block opening scope, macro or `static:`.
    #     Doc of global declaration, of entry block and in body of template, where template expands.
    #   Body of type and of `when` opens none.
    const source = """
const A = 1
type
  T = object
    x: int
when true:
  let b = 2
proc f() =
  let c = 3
  type L = object
    y: int
template t() =
  let d = 4
  block:
    let e = 5
when isMainModule:
  let g = 6
static:
  let h = 7
type K = enum
  M
"""
    let bodied = source.linesBodied
    check bodied.len == source.count('\n') + 1
    check toSeq(0 ..< bodied.len).filterIt(bodied[it]) == @[7, 8, 9, 13, 17]
      # `c`, `L` and its field, `e` in block of template, and `h`


  test "operator is backticked and never read as name":
    let found = OPERATORS.names
    check "∧" notin found and "[]" notin found  # III.5
    check "m" in found and "n" in found and "b" in found  # parameters of operator are read
    check "i" notin found  # call in body of routine without parameters is no parameter
    check "Code" in found and "Str_Raw" in found  # V.11, enum on one line


  test "parameter of type `typedesc` or `type` alone is generic, and its group shares it":
    const signature = "proc f(A, b: typedesc; c: int, D: typedesc[I], e: type, G: type int,\n" &
        "    h: typeDesc = int, k = int) = discard\n"
    let parameters = signature.declarations.filterIt(it.kind == KindName.Parameter)
    check parameters.mapIt((it.name, it.is_generic)) == @[
      ("A", true), ("b", true), ("c", false), ("D", false), ("e", true), ("G", false),
      ("h", true), ("k", false),
    ]  # V.12: `typedesc[I]` and `type int` name their type, and default alone shows none
    check SOURCE.declarations.allIt(not it.is_generic)  # V.12, no other declaration is generic
