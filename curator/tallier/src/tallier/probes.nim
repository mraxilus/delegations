## Mark work that Inspect counts alone, out of sight of optimiser (`inspections.nim`).
##   Compiler puts small routine inline, and then no machine code is its own.
##     It also skips work whose operands it knows, or whose result nobody reads.
##   Mark is `noipa` for gcc, which then sees neither through call nor into it.
##     Mark is `noinline` for clang, which has no other.
##     Page has no such mark, so routine stands there as it was, and engine alone decides.
##   Cost: marked routine is not one that ships, where its caller can hold its code.

{.experimental: "strictFuncs".}

import std/macros


macro apart*(routine: untyped): untyped =
  ## Keep routine out of sight of its callers, as pragma: `proc join(m, n: M): M {.apart.}`.
  result = routine
  when defined(js): return
  result.addPragma newColonExpr(
    ident"codegenDecl",
    newLit(
      when defined(clang): "__attribute__((noinline)) $# $#$#"
      else: "__attribute__((noinline, noipa)) $# $#$#"
    ),
  )


template probe*(name, body: untyped) =
  ## Run body once, in routine of that name which is kept apart.
  ##   Operands stand in variables of module, so compiler knows none of them.
  proc name() {.apart.} = body
  name()
