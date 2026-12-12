## Hold Cayley cell to its bound, order, equality and exports, as `cayley-cells` builds it.
##   Evaluation runs this at each algebra its claim names; exit code is verdict of every law.
##     Library is pin with change of proposal, or stack of proposal that builds on it.
##     P01, P08 and P03 run this on their own stacks, so walk reads each table they derive or add.
##   Size law: `add` stops build where cell overflows, so every table fits its cells.
##     Law holds size tight too: some cell of ⟑ and of ⟇ holds `TERMS_CELL` terms.
##       So smaller cell holds no table.
##     Conformal 𝐞ₙ₋₁ ⟑ 𝐞ₙ = 𝐞ₙ₋₁ₙ − 𝟏 holds two terms; rigid product of bases holds one or none.
##   Order law: `delete` of first of two terms keeps second in place.
##     Derivation deletes last term alone, so no table runs that shift.
##     Rigid cell holds one term, so law is conformal alone.
##   Equality laws: cells compare by equality of objects, which reads each slot, past count too.
##     Each writer leaves default term in each slot past count.
##       So same terms compare equal, and other terms, order or count do not.
##     Every slot past count of every cell of each table that stack exports holds default term.
##       Walk runs at run time, so it also holds reads of cell callable there.
##       Walk reads tables of pin by name, and tables P08 and P03 add where stack declares them.
##   Read law: `len`, `[]` and `items` of each cell read its terms.
##     `$` reads as `seq` of same terms reads, so caller of `$` sees no change.
##   Surface law: umbrella exports four reads of cell and no builder, as D34 b of #921 rules.
##     Laws reach builders through `{.all.}` alone, and slots of cell through `privateAccess`.

{.experimental: "strictFuncs".}

import std/[importutils, strformat]

import pga
import pga/[algebra, cayleys {.all.}]

privateAccess(BasesSigned)


const  #  Fix terms that laws of writers build cells from.
  TERM_FIRST = BasisSigned(basis: Basis.scalarAnti, is_negated: true)
    ## Fix first term, unlike default term, so slot that keeps it reads stale.
  TERM_SECOND = BasisSigned(basis: Basis.vectorLast)
    ## Fix second term, unlike first term and default term.


func holdTable[T](table: T, name: string): int =
  ## Hold each cell of 1D or 2D table to equality and read laws; count cells held.

  func holdCell(cell: BasesSigned, name, key: string) =
    ## Hold one cell: reads agree with `seq` of its terms, and slots past count hold default.
    var terms: seq[BasisSigned]
    for term in cell: terms.add term
    doAssert cell.len == terms.len and $cell == $terms,
      &"Reads of cell `{key}` of `{name}` must agree; got `{$cell}` against `{terms}`."
    for i, term in terms:
      doAssert cell[i] == term, &"Term `{i}` of cell `{key}` of `{name}` must read `{term}`."
    for i in cell.len..<TERMS_CELL:
      doAssert cell.terms[i] == default(BasisSigned),
        &"Slot `{i}` past count of cell `{key}` of `{name}` must hold default; got `{cell.terms}`."

  # Hold each cell, by row and column where table is 2D.
  for a in Basis:
    when table[a] is array:
      for b in Basis:
        holdCell(table[a][b], name, $a & "," & $b)
        inc result
    else:
      holdCell(table[a], name, $a)
      inc result


static:
  # Hold size of cell tight: some cell of each geometric product fills it.
  for (name, table) in [("⟑", CAYLEYS_WEDGE_DOT.base), ("⟇", CAYLEYS_WEDGE_DOT.anti)]:
    var most = 0
    for m in Basis:
      for n in Basis: most = max(most, table[m][n].len)
    doAssert most == TERMS_CELL,
      &"Most terms cell of `{name}` holds must be `{TERMS_CELL}`; got `{most}`."

  # Hold equality of cells against each writer: same terms equal, other count or terms not.
  let single = TERM_FIRST.toBasesSigned
  var emptied, copied = single
  emptied.delete(0)
  doAssert emptied == default(BasesSigned),
    &"Delete must reset slot it frees; got `{emptied.terms}` of count `{emptied.count}`."
  copied = default(BasesSigned)
  copied.add(single)
  doAssert copied == single, &"Cell added to empty cell must equal it; got `{copied}`."
  doAssert single != TERM_SECOND.toBasesSigned and single != default(BasesSigned),
    &"Cells of other terms or count must differ; got `{single}`."

  # Hold order of rest where delete takes first of two terms.
  when IS_CONFORMAL:
    var pair, swapped, kept, kept_first = single
    pair.add(TERM_SECOND)
    swapped = TERM_SECOND.toBasesSigned
    swapped.add(TERM_FIRST)
    doAssert pair != swapped and pair != single,
      &"Order and count of terms must count; got `{pair}`."
    kept = pair
    kept.delete(0)
    doAssert kept == TERM_SECOND.toBasesSigned,
      &"Delete of first term in cell must keep second; got `{kept.terms}` of count `{kept.count}`."
    kept_first = pair
    kept_first.delete(1)
    doAssert kept_first == single,
      &"Delete of last term must reset its slot; got `{kept_first.terms}`."

  # Hold surface: umbrella exports reads of cell, and no builder.
  var cell = single
  doAssert compiles(pga.len(cell)) and compiles(pga.`[]`(cell, 0)) and
    compiles(pga.`$`(cell)) and compiles(for term in pga.items(cell): discard term),
    "Umbrella must export `len`, `[]`, `items` and `$` of cell."
  doAssert not compiles(pga.add(cell, TERM_SECOND)) and not compiles(pga.add(cell, cell)),
    "Umbrella must not export `add` of cell (D34 b)."
  doAssert not compiles(pga.toBasesSigned(TERM_SECOND)),
    "Umbrella must not export `toBasesSigned` (D34 b)."
  doAssert not compiles((pga.`[]`(cell, 0)).is_negated = true),
    "Umbrella must not export `[]` of `var` cell (D34 b)."



#[ Program ]#

proc main(): int =
  ## Hold equality and read laws on each cell of each exported table, through `pga`; exit zero.

  template hold(table: untyped) =
    ## Hold each cell of one table, and count table and its cells.
    cells += holdTable(table, astToStr(table))
    inc tables

  # Walk each table library exports at this algebra, counting tables and cells held.
  var tables, cells = 0
  hold CAYLEYS_COMPLEMENT.left
  hold CAYLEYS_COMPLEMENT.right
  hold CAYLEYS_PARTS.bulk.round
  hold CAYLEYS_PARTS.weight.round
  hold CAYLEYS_REVERSE.base
  hold CAYLEYS_REVERSE.anti
  hold CAYLEY_METRIC
  hold CAYLEYS_EXOMORPHISM_METRIC.base
  hold CAYLEYS_EXOMORPHISM_METRIC.anti
  hold CAYLEYS_WEDGE.base
  hold CAYLEYS_WEDGE.anti
  hold CAYLEYS_DUAL.base.left
  hold CAYLEYS_DUAL.base.right
  hold CAYLEYS_DUAL.anti.left
  hold CAYLEYS_DUAL.anti.right
  hold CAYLEYS_INTERIOR.base.bulk.left
  hold CAYLEYS_INTERIOR.base.bulk.right
  hold CAYLEYS_INTERIOR.base.weight.left
  hold CAYLEYS_INTERIOR.base.weight.right
  hold CAYLEYS_INTERIOR.anti.bulk.left
  hold CAYLEYS_INTERIOR.anti.bulk.right
  hold CAYLEYS_INTERIOR.anti.weight.left
  hold CAYLEYS_INTERIOR.anti.weight.right
  hold CAYLEYS_DOT.base
  hold CAYLEYS_DOT.anti
  hold CAYLEYS_WEDGE_DOT.base
  hold CAYLEYS_WEDGE_DOT.anti
  hold CAYLEYS_NORM_SQUARED.bulk.round
  hold CAYLEYS_NORM_SQUARED.weight.round
  hold CAYLEY_ATTITUDE
  for order in Order:
    hold CAYLEYS_WEDGES_TRANS.base[order]
    hold CAYLEYS_WEDGES_TRANS.anti[order]
  when IS_RIGID and declared(CAYLEYS_SUPPORT):  # P08 adds it.
    hold CAYLEYS_SUPPORT.base
    hold CAYLEYS_SUPPORT.anti
  when IS_CONFORMAL:
    hold CAYLEY_CARRIER
    hold CAYLEYS_PARTS.bulk.flat
    hold CAYLEYS_PARTS.weight.flat
    hold CAYLEYS_NORM_SQUARED.bulk.flat
    hold CAYLEYS_NORM_SQUARED.weight.flat
    hold CAYLEYS_NORM_SQUARED_RADIUS
    when declared(CAYLEY_CARRIER_CO): hold CAYLEY_CARRIER_CO  # P08 adds it.
    when declared(CAYLEY_CENTER): hold CAYLEY_CENTER  # P08 adds it.
    when declared(CAYLEY_CONTAINER): hold CAYLEY_CONTAINER  # P08 adds it.
    when declared(CAYLEY_PARTNER_CONTAINER): hold CAYLEY_PARTNER_CONTAINER  # P03 adds it.
    when declared(CAYLEY_PARTNER_MEET): hold CAYLEY_PARTNER_MEET  # P03 adds it.
  echo &"cayley-cells: laws hold at {cells} cells of {tables} tables, at {DIMENSIONS}D, " &
    &"conformal {IS_CONFORMAL}"
  0


when isMainModule:
  quit main()
