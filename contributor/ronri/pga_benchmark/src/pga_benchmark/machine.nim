## Run every measurand's library expression once, each in function of its own.
##   So tracer counts machine's work per measurand: `machine [entries.tsv]`.
##   Run under valgrind's `lackey` by `inspect`, which reads trace with `trace.nim`. Writes
##     runtime entry of every wrapper, and of driver calling them. So reader knows where each
##     wrapper's work starts and ends. Trace alone names no function.
##     Without path it calls them alone, for inspector of tallier, which hands over no argument.
##   Each wrapper has copy, later in same C file, on same operands. Copy must read counts of its
##     original. So `guard` finds wrapper whose count moves with code around it (`guard.nim`).
##     Rejected: twin of same C over other operands, since twins then read apart.
##       Operator such as `⊛` branches on kind of its operand, so twins have no coupling.
##   Each wrapper holds one expression. It is called across boundary optimiser cannot see
##     through (VII.9). Attribute `noipa` of gcc keeps caller from inlining, cloning or dropping
##     call. It keeps wrapper from knowing its operands too. Library inlines each operator into
##     every caller. So count of bench names no operator, and count of wrapper does (VII.10).
##   Wrapper is `noinit` and returns expression as `result`. So work counted is operator's own
##     plus what its call site pays there. Call site pays temporaries, fills and copies of
##     returning by pointer.
##   Every wrapper shares one C file, so `inspect` builds it with no limit gcc sets over whole
##     file. Then what gcc inlines into one wrapper depends on that wrapper alone (`verbs.nim`).
##   Operands come from pools of `OBJECTS` each, seeded as bench seeds them. `m` is first and `n`
##     last, so binary measurand never reads one object twice.
##   Library implementation alone: reference and dense forms move with no library change.
##
##   Cost: build is not one that ships, since shipped caller inlines operator. Counts are
##     evidence for this build alone (VII.11, IX.6), and driver names it.
##   Cost: `noipa` is gcc's; clang ignores it and may inline wrapper, so build pins gcc.

{.experimental: "strictFuncs".}

import std/[macros, os, strutils]

# Typed references name objects that P09, `object-names`, names in `pga`; reference wins.
import pga except Circle, Dipole, Flector, Line, LineFlat, Motor, Plane, PlaneFlat, Point,
  PointFlat, PointRound, Sphere

import ./[catalogue, kinds, pools, trace]


const DECLARATION = "__attribute__((noinline, noipa)) $1 $2$3"
  ## Declare wrapper and driver in C: return type, name, parameters, behind boundary.


macro defineWrapper(name: untyped; measurand: static Measurand): untyped =
  ## Define wrapper of one measurand's library expression, under name given.
  let
    body = parseExpr(measurand.expression)
    (m, n) = (ident"m", ident"n")  # plain idents, so expression binds them
    pool_m = parseExpr(
      namePoolLibrary(measurand.operands[0], measurand.grade, 0 in measurand.typed))
    pool_n = parseExpr(
      namePoolLibrary(measurand.operands[1], measurand.grade, 1 in measurand.typed))
  if measurand.arity == 2:
    quote do:
      proc `name`(`m`: typeof(`pool_m`[0]); `n`: typeof(`pool_n`[0])): auto {.
          noinit, codegenDecl: DECLARATION.} =
        `body`
  else:
    quote do:
      proc `name`(`m`: typeof(`pool_m`[0])): auto {.noinit, codegenDecl: DECLARATION.} =
        `body`


macro defineWrappers(): untyped =
  ## Define every wrapper and its copy, and driver calling each once.
  ##   Define `entries` too, listing runtime entry of each, driver's first.
  ##   Originals come in catalogue order, then copies in same order, in definition, call and list
  ##     alike. So each copy stands later in same C file than its original.
  result = newStmtList()
  let
    calls = newStmtList()
    listed = nnkBracket.newTree()
  for is_copy in [false, true]:
    for index in 0..<CATALOGUE.len:
      let
        measurand = CATALOGUE[index]
        name = ident((if is_copy: "copy" else: "wrapper") & $index)
        pool_m = parseExpr(
          namePoolLibrary(measurand.operands[0], measurand.grade, 0 in measurand.typed))
        pool_n = parseExpr(
          namePoolLibrary(measurand.operands[1], measurand.grade, 1 in measurand.typed))
        id = newLit(measurand.id)
        copy = newLit(is_copy)
      result.add newCall(
        bindSym"defineWrapper",
        name,
        newTree(nnkBracketExpr, ident"CATALOGUE", newLit(index)),
      )
      if measurand.arity == 2:
        calls.add quote do:
          discard `name`(`pool_m`[0], `pool_n`[OBJECTS - 1])
      else:
        calls.add quote do:
          discard `name`(`pool_m`[0])
      listed.add quote do:
        Entry(name: `id`, address: cast[uint](`name`), is_copy: `copy`)
  let symbol = newLit(SYMBOL_DRIVER)
  result.add quote do:
    proc drive() {.exportc: `symbol`, codegenDecl: DECLARATION.} =
      ## Run every wrapper once, then every copy; results are dropped, and boundary keeps each.
      `calls`

    proc entries*(): seq[Entry] =
      ## List runtime entry of driver, then of every wrapper by measurand id, then every copy.
      result = @[Entry(name: SYMBOL_DRIVER, address: cast[uint](drive))]
      result.add @`listed`


defineWrappers()


proc main(): int =
  ## Fill pools, write entries to path where one is given, then call every wrapper once.
  if paramCount() > 1:
    stderr.write "Usage: machine [entries.tsv]\n"
    return 2
  fillPools(0)
  if paramCount() == 1:
    var text = ""
    for entry in entries():
      text.add entry.name & "\t" & entry.address.toHex.toLowerAscii & "\t" &
          (if entry.is_copy: "copy" else: "") & "\n"
    writeFile(paramStr(1), text)
  drive()
  0


when isMainModule:
  quit main()
