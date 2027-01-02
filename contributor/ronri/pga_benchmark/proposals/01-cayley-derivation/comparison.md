# Program that compares P01 with the port before it

This program prints each term of every Cayley table.

Its name is `tables.nim`. `proposals/21-nimony-port/regress.md`, How to run it, says how to write
the libraries, build this program over each and compare the outputs.

It builds over the port with P01 and over the port before it, since the evidence of P01 is that the
tables stay. `apply cayley-derivation-nimony` writes both, the second one in `base/`. Two lines are
equal where a cell holds the same term in the same place. At cga4d and above, sort the lines first,
since some cells of ⩔ₖ hold their terms in another order.

```nim
## Print each term of every Cayley table, so library with P01 compares with library before it.
import std/syncio
import pga
import pga/[cayleys, tables]

proc spell(term: BasisSigned): string = (if term.is_negated: " -" else: " +") & $term.basis
  ## Spell term as its sign, then its basis.

proc show(name: string; table: Cayley1D) =
  ## Print each term of table of one operand, one to line, in order of its cell.
  for m in Basis:
    for term in table[m]: echo name, " ", m, spell(term)

proc show(name: string; table: Cayley2D) =
  ## Print each term of table of two operands, one to line, in order of its cell.
  for m in Basis:
    for n in Basis:
      for term in table[m][n]: echo name, " ", m, " ", n, spell(term)

template showPair(name: string; table: untyped) {.untyped.} =
  ## Print table of both spaces.
  show(name & " base", table.base)
  show(name & " anti", table.anti)

template showSides(name: string; table: untyped) {.untyped.} =
  ## Print table of both sides of complement.
  show(name & " left", table.left)
  show(name & " right", table.right)

showSides("complement", CAYLEYS.complement)
show("metric", CAYLEYS.metric)
show("attitude", CAYLEY_ATTITUDE)
showPair("exomorphism", CAYLEYS.exomorphism_metric)
showPair("reverse", CAYLEYS.reverse)
showPair("wedge", CAYLEYS.wedge)
showPair("dot", CAYLEYS.dot)
showPair("wedge_dot", CAYLEYS.wedge_dot)
showSides("dual base", CAYLEYS.dual.base)
showSides("dual anti", CAYLEYS.dual.anti)
for k in Order:
  show("transwedge base " & $int(k), CAYLEYS.wedges_trans.base[k])
  show("transwedge anti " & $int(k), CAYLEYS.wedges_trans.anti[k])
showSides("interior base bulk", CAYLEYS.interior.base.bulk)
showSides("interior base weight", CAYLEYS.interior.base.weight)
showSides("interior anti bulk", CAYLEYS.interior.anti.bulk)
showSides("interior anti weight", CAYLEYS.interior.anti.weight)
show("bulk round", CAYLEYS.parts.bulk.round)
show("weight round", CAYLEYS.parts.weight.round)
show("norm bulk round", CAYLEYS.norm_squared.bulk.round)
show("norm weight round", CAYLEYS.norm_squared.weight.round)
when IS_CONFORMAL:
  show("carrier", CAYLEY_CARRIER)
  show("norm radius", CAYLEYS_NORM_SQUARED_RADIUS)
  show("bulk flat", CAYLEYS.parts.bulk.flat)
  show("weight flat", CAYLEYS.parts.weight.flat)
  show("norm bulk flat", CAYLEYS.norm_squared.bulk.flat)
  show("norm weight flat", CAYLEYS.norm_squared.weight.flat)
```
