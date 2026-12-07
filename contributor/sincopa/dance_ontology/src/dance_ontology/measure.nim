## Name each count of rotation this project keeps, so count of one grain cannot reach slot of
##   another (Article IV.2).
##
##   Half turn is grain of workbook, and quarter turn is grain facing needs.  Both were plain
##     `int`, so count of quarters passed where count of halves was meant reads twice as far, and
##     nothing refused it.  Each is now `distinct`, and no operation crosses between them.
##   Each operation granted is one some routine uses, with its reason beside it.  Quarter turns
##     are only read, so they are granted their literal alone.
##   Cost: explicit conversion, as `HalfTurns(x)`, still takes float or count of quarters, since
##     Nim lets distinct type refuse no conversion.

{.experimental: "strictFuncs".}

import std/strutils


type
  HalfTurns* = distinct int  ## Define count of rotation in half turns, grain workbook uses.
  QuarterTurns* = distinct int  ## Define count of rotation in quarter turns, grain facing needs.

const
  NO_TURN* = HalfTurns(0)  ## Count rotation of nothing at all.
  HALF_TURN* = HalfTurns(1)  ## Count rotation of half turn, grain of workbook.
  WHOLE_TURN* = HalfTurns(2)  ## Count rotation of one whole turn.


func `'ht`*(digits: string): HalfTurns {.compileTime.} =
  ## Read literal count of half turns, as `3'ht`.
  HalfTurns(parseInt(digits))


func `'qt`*(digits: string): QuarterTurns {.compileTime.} =
  ## Read literal count of quarter turns, as `2'qt`.
  QuarterTurns(parseInt(digits))


func `+`*(a, b: HalfTurns): HalfTurns {.borrow.}
  ## Add two turns, since twist couple stores is sum of what each dancer turned.
func `-`*(a, b: HalfTurns): HalfTurns {.borrow.}
  ## Subtract twist from twist, since turn is how far landing lies from start.
func `-`*(a: HalfTurns): HalfTurns {.borrow.}
  ## Negate turn, since each turn has twin other way and mirror twin turns back.
func `*`*(by: int, amount: HalfTurns): HalfTurns = HalfTurns(by * int(amount))
  ## Scale turn by way or count, since each size is offered either way.
func `mod`*(amount: HalfTurns, by: int): int {.borrow.}
  ## Read remainder, since parity of twist says whether couple faces.
func `==`*(a, b: HalfTurns): bool {.borrow.}
  ## Compare counts exactly, since counts are whole.
func `<`*(a, b: HalfTurns): bool {.borrow.}
  ## Order turns, since hold and arm each bound twist.
func `<=`*(a, b: HalfTurns): bool {.borrow.}
  ## Order turns, since hold and arm each bound twist.
func abs*(amount: HalfTurns): HalfTurns {.borrow.}
  ## Measure size of turn, since bound holds either way.
func `$`*(amount: HalfTurns): string {.borrow.}
  ## Write count, since key of frame state and name of turn carry it.
