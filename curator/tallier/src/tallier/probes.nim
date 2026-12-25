## Mark work that Inspect counts alone, out of sight of optimiser (`inspections.nim`).
##   Compiler puts small routine inline, and then no machine code is its own.
##     It also skips work whose operands it knows, or whose result nobody reads.
##   Mark is `noipa` for gcc, which then sees neither through call nor into it.
##     Mark is `noinline` for clang, which has no other.
##     Page has no such mark, so routine stands there as it was, and engine alone decides.
##   Marked routine stands in section of its own, by which `guards.nim` knows it.
##   Cost: marked routine is not one that ships, where its caller can hold its code.

{.experimental: "strictFuncs".}

import std/macros

import ./symbols


const ATTRIBUTES = "__attribute__((section(\"" & SECTION_APART & "\"), " &
    (when defined(clang): "noinline, used" else: "noinline, noipa") & ")) $# $#$#"
  ## Spell mark in C, before type, name and parameters of routine.
  ##   Clang can leave out call whose result nobody reads, and then `used` keeps routine at least.
  ##     So guard can say that it never ran.


macro apart*(routine: untyped): untyped =
  ## Keep routine out of sight of its callers, as pragma: `proc join(m, n: M): M {.apart.}`.
  result = routine
  when defined(js): return
  result.addPragma newColonExpr(ident"codegenDecl", newLit(ATTRIBUTES))


template probe*(name, body: untyped) =
  ## Run body once, in routine of that name which is kept apart.
  ##   Operands stand in variables of module, so compiler knows none of them.
  proc name() {.apart.} = body
  name()
