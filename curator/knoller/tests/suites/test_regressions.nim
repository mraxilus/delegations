## Hold each case that review of PGA library and delegate reports found, end to end.
##   Each holds source as found, or example of ruling, and comment naming where it came from.
##   Source runs through whole chain as `koch fix` runs it (`formatted`), to exact output.
##   Second run writes nothing.
##   Parser of compiler building this suite, at pin, proves needless parentheses in each case.
##     It proves them in glyph cases too.
##     On each, commit `27763495` gave same verdict (checked 2026-10-05).
##   Lines quoted from file are as found, and its doc names lines and commit.
##     `strictFuncs` and enclosing suite, routine or block around them only give them place to
##         stand.
##   Rulings cited are those of #533, PGA review of knoller, and of rules of #443.
##     Each case of rules of #443 names its rule.
##   Each case keeps its domain test in suite of its rule; this suite adds end-to-end form.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, tables, unittest]
import ../../src/knoller/[chain, command, proofs, reports]
import ./sources


const  #  Quote lines where past fixer erred, and open module that holds them.
  NIM = getCurrentCompilerExe()  ## Locate compiler building suite, at pin, whose parser answers.
  HEAD = "{.experimental: \"strictFuncs\".}\n\n"  ## Open module chain writes nothing to.
  DISTANCES =
    HEAD &
    "suite \"S\":\n" &
    "  test \"Equation 2.97-98\":\n" &
    "    when IS_RIGID:\n" &
    "      for 𝐦, 𝐧, _ in randMultivectors():\n" &
    "        let \n" &
    "          distance_a = (|∙ ⊖(𝐦 ∧ 𝐧)) div (|∙ (⊖𝐦 ∧ ⊖𝐧))\n" &
    "          distance_b = (|∙ ⊖(𝐦 ∧ 𝐧)) + (|∘ (𝐦 ∧ ⊖𝐧))\n" &
    "          distance_b_unitized = (^distance_b){Grade.scalar}\n" &
    "        check distance_a =~ distance_b_unitized\n"
    ## Quote lines 325 to 332 of `tests/suites.nim` of PGA library at `d9be8ae`, in suite.
  PRODUCT =
    HEAD &
    "func constructAnti(cayley: Cayley2D; complements: Chiral[Cayley1D]): Cayley2D" &
    " {.compileTime.} =\n" &
    "  ## Construct anti version of 2D cayley table by applying right (left) complement" &
    " before (after).\n" &
    "  for m in Basis:\n" &
    "    let m_from = complements.right[m].toSigned\n" &
    "    for n in Basis:\n" &
    "      let n_from = complements.right[n].toSigned\n" &
    "\n" &
    "      for term in cayley[m_from.basis][n_from.basis]:\n" &
    "        let product_to = complements.left[term.basis].toSigned\n" &
    "        result[m][n].add BasisSigned(\n" &
    "          basis: product_to.basis,\n" &
    "          is_negated: (\n" &
    "            m_from.is_negated xor\n" &
    "            n_from.is_negated xor\n" &
    "            term.is_negated xor\n" &
    "            product_to.is_negated\n" &
    "          )\n" &
    "        )\n"
    ## Quote lines 262 to 279 of `pga/cayleys.nim` at `d9be8ae`: chain of `xor` in call of line 271.
  ASSERTS =
    HEAD &
    "static:\n" &
    "  doAssert DIMENSIONS in 2..6,\n" &
    "    &\"Dimensionality should be in the range 2..6; got `{DIMENSIONS}`.\"\n" &
    "  doAssert IS_RIGID or DIMENSIONS >= 3,\n" &
    "    &\"Conformal Geometric Algebras must have dimensionality of 3 or more \" &\n" &
    "    &\"(2 Conformal + 1 Euclidean); got `{DIMENSIONS}`.\"\n"
    ## Quote lines 93 to 98 of `pga/algebra.nim` at `d9be8ae`: messages as chains of `&`.
  FILTERS =
    HEAD &
    "proc p() =\n" &
    "  ## Do.\n" &
    "  block:\n" &
    "    for f in factors:\n" &
    "      let flags_overlap = f.toFlags and b_flags\n" &
    "      if ((as_exclusions and int(flags_overlap) != 0) or\n" &
    "          (not as_exclusions and int(flags_overlap) == 0)):\n" &
    "        should_filter = true\n"
    ## Quote lines 727 to 731 of `pga/cayleys.nim` at `d9be8ae`, in routine.
  TABLE =
    "## Property operators:\n" &
    "##   |-----|-------------------|-------------|\n" &
    "##   |Oper.| Name              | Lengyel     |\n" &
    "##   |-----|-------------------|-------------|\n" &
    "##   | ⊖  | attitude          | att(𝐦)      |\n" &
    "##   | ⊟  | carrier         † | car(𝐦)      |\n" &
    "##   | ⊞  | cocarrier       † | ccr(𝐦)      |\n" &
    "##   | ⊙  | center          † | cen(𝐦)      |\n" &
    "##   | ⊡  | container       † | con(𝐦)      |\n" &
    "##   | ⊛  | partner         † | par(𝐦)      |\n" &
    "##   | ∩   | support           | sup(𝐦)      |\n" &
    "##   | ∪   | supportAnti       | asp(𝐦)      |\n" &
    "##   |-----|-------------------|-------------|\n" &
    "\n" &
    "{.experimental: \"strictFuncs\".}\n"
    ## Quote lines 89 to 101 of `pga.nim` at `d9be8ae`, operator table of module doc (#526).
  DIGITS =
    HEAD &
    "func toDigits(b: Basis): BasisDigits {.compileTime, noinit.} =\n" &
    "  ## Convert basis to ordered digit representation.\n" &
    "  toBasisDigits(($b)[1 .. ^1])\n"
    ## Quote lines 268 to 270 of `pga/algebra.nim` at `d9be8ae`.
  PARITY =
    HEAD &
    "func isNegatedFromOrderLexicographic(b: Basis): bool {.compileTime.} =\n" &
    "  ## Determine if canonically ordered basis is negated relative to lexicographical" &
    " order.\n" &
    "  const lut_parity_by_basis = block:\n" &
    "    var lut: array[Basis, bool]\n" &
    "    for basis in Basis:\n" &
    "      let digits = basis.toDigits\n" &
    "      var inversions = 0\n" &
    "      for i in 0..<len(digits):\n" &
    "        for j in i + 1 ..< len(digits):\n" &
    "          if digits[i] > digits[j]:\n" &
    "            inversions += 1\n" &
    "      result[basis] = inversions mod 2 == 1\n" &
    "    lut\n" &
    "  lut_parity_by_basis[b]\n"
    ## Quote lines 800 to 810 of `pga/cayleys.nim` at `d9be8ae`, routine closed after.
  ELEMENTS =
    HEAD &
    "var MULTIVECTORS: array[SAMPLES, Multivector]\n" &
    "for i in 1 .. len(ELEMENTS): MULTIVECTORS[i] = ELEMENTS[Basis(i - 1)]\n"
    ## Quote lines 29 and 30 of `tests/suites.nim` at `d9be8ae`.
  SCALAR =
    HEAD &
    "template scalar*[I: Basis | Grade | GradeAnti](t: typedesc[I]): I = I.low\n" &
    "  ## Alias scalar's basis and (anti)grade indices (e.g. `Basis.low`).\n"
    ## Quote lines 312 and 313 of `pga/algebra.nim` at `d9be8ae`.
  BORROWS =
    HEAD &
    "# Borrow functions for performing basic operations on grades.\n" &
    "template borrowGradeOperations(T: typedesc) =\n" &
    "  func `-`*(g, h: T): T {.borrow.}\n" &
    "  func `*`*(g, h: T): T {.borrow.}\n" &
    "  func `+`*(g, h: T): T {.borrow.}\n" &
    "  func `<`*(g, h: T): bool {.borrow.}\n" &
    "  func `<=`*(g, h: T): bool {.borrow.}\n" &
    "  func `==`*(g, h: T): bool {.borrow.}\n" &
    "borrowGradeOperations(Grade)\n" &
    "borrowGradeOperations(GradeAnti)\n"
    ## Quote lines 125 to 134 of `pga/algebra.nim` at `d9be8ae` (ruling 4 of #533).
  ENUM =
    HEAD &
    "func emitEnumBasis(vectors: seq[BasisDigits]): NimNode {.compileTime, noinit.} =\n" &
    "  ## Emit enum to represent bases for a `dimensions`-dimensional PGA.\n" &
    "  newEnum(\n" &
    "    ident\"Basis\",\n" &
    "    fields = vectors.map(b => ident(b.toBasisName)),\n" &
    "    public = true,\n" &
    "    pure = true,\n" &
    "  )\n"
    ## Quote lines 209 to 216 of `pga/algebra.nim` at `d9be8ae`: `newEnum(` call of line 211.
  ANTI =
    HEAD &
    "func constructAnti(cayley: Cayley1D; complements: Chiral[Cayley1D]): Cayley1D" &
    " {.compileTime.} =\n" &
    "  ## Construct anti version of 1D cayley table by applying right (left) complement" &
    " before (after).\n" &
    "  for b in Basis:\n" &
    "    let b_from = complements.right[b].toSigned\n" &
    "\n" &
    "    for term in cayley[b_from.basis]:\n" &
    "      let b_to = complements.left[term.basis].toSigned\n" &
    "      result[b].add BasisSigned(\n" &
    "        basis: b_to.basis, is_negated: b_from.is_negated xor term.is_negated xor" &
    " b_to.is_negated\n" &
    "      )\n"
    ## Quote lines 250 to 259 of `pga/cayleys.nim` at `d9be8ae`: `BasisSigned(` call of line 257.
  INTERIOR =
    HEAD &
    "proc p() =\n" &
    "  ## Do.\n" &
    "  block:\n" &
    "    block:\n" &
    "      for term in product:\n" &
    "        result[a][b].add(BasisSigned(\n" &
    "          basis: term.basis,\n" &
    "          is_negated: dual_signed.is_negated xor term.is_negated,\n" &
    "        ))\n"
    ## Quote lines 389 to 393 of `pga/cayleys.nim` at `d9be8ae`, in routine.
  ALGEBRAS =
    HEAD &
    "proc p() =\n" &
    "  ## Do.\n" &
    "  block:\n" &
    "      for i in 1 ..< len(prev):\n" &
    "        curr.add(prev[i] & prev[i-1].map(digits => digits & digit_new))\n"
    ## Quote lines 179 and 180 of `pga/algebra.nim` at `d9be8ae`, in routine.
  WEDGES =
    HEAD &
    "proc p() =\n" &
    "  ## Do.\n" &
    "  block:\n" &
    "        check (∙𝐦 + ∘𝐦 + ■𝐦 + □𝐦) ∧ (∙𝐧 + ∘𝐧 + ■(𝐧) + □(𝐧)) =~ 𝐦 ∧ 𝐧  # 2.68\n"
    ## Quote line 258 of `tests/suites.nim` at `d9be8ae`, in routine.
  MASK =
    HEAD &
    "proc p() =\n" &
    "    ## Do.\n" &
    "    let\n" &
    "      mask = not ((2'u^(DIMENSIONS)) - 1)\n" &
    "      digits_invalid = (flags and mask)\n"
    ## Quote lines 256 to 258 of `pga/algebra.nim` at `d9be8ae`, in routine.
  FLAGS =
    HEAD &
    "  ## Convert digits to binary flag representation of present 1-vectors.\n" &
    "  var flags = 0'u\n" &
    "  for i in 1 .. DIMENSIONS:\n" &
    "    if char(ord('0')+i) in b:\n" &
    "      flags = flags or (1'u shl (i-1))\n" &
    "  toBasisFlags(flags)\n"
    ## Quote lines 284 to 289 of `pga/algebra.nim` at `d9be8ae`.
  COMPLEMENTS =
    HEAD &
    "proc p() =\n" &
    "  ## Do.\n" &
    "  for b, 𝐮 in enumerateBasis():\n" &
    "      check \\(/𝐮) =~ 𝐮  # 2.22a\n"
    ## Quote line 194 of `tests/suites.nim` at `d9be8ae`, in its loop.
  NORMALIZED =
    HEAD &
    "proc p() =\n" &
    "  ## Do.\n" &
    "  block:\n" &
    "    block:\n" &
    "        if 𝑡 != 0:\n" &
    "          check ^(|𝐦) =~ initElement(Basis.scalar, 𝐬/𝑡) + 𝟙  # 2.94\n"
    ## Quote lines 319 and 320 of `tests/suites.nim` at `d9be8ae`, in routine.
  LINKS =
    HEAD &
    "proc p() =\n" &
    "  ## Do.\n" &
    "  block:\n" &
    "    while true:\n" &
    "      let\n" &
    "        task = SETTLES[i]\n" &
    "        links = @(PAIRS[task.pair][0])\n" &
    "        is_away = PAIRS[task.pair][1]\n"
    ## Quote lines 77 to 80 of `tests/test_read.nim` of `dance_ontology` (#539), in routine.
  ANTISCALAR =
    HEAD &
    "proc p() =\n" &
    "  ## Do.\n" &
    "  block:\n" &
    "      var 𝐮̅ = /𝐮\n" &
    "      for c in Basis:\n" &
    "        𝐮̅[c] = float(-1^(int(b.grade) * int(b.gradeAnti))) * 𝐮̅[c]\n" &
    "      check \\𝐮 =~ 𝐮̅\n"
    ## Quote lines 186 to 189 of `tests/suites.nim` at `d9be8ae`, in routine.
  BARE = HEAD & "func f(): bool =\n  ## Decide.\n  a or\n      b\n"
    ## Quote form that Architect gave in answer on ruling 2 (#533), as value of routine.
  HEADED =
    HEAD & "proc p() =\n  ## Do.\n" &
    "  if check(a_long_name, first_condition or second_condition or\n" &
    "    second_condition and first_condition):\n    echo a_long_name\n"
    ## Quote worked example of ruling 10 in #533, whose last line stands at body's indent.
  SIGILS =
    HEAD & "let\n  s = @(x.items)  ## Items.\n  t = @(f(a))  ## Call.\n" &
    "  u = @@(x[0])  ## Element.\n  v = @(x)  ## Value.\n"
    ## Gather cases of #541, test commit `8bb10aea`, under one `let`.
  POWERS =
    HEAD & "let\n  p = -1 ^ (k)  ## Sign.\n  q = -1 ^ (a * b)  ## Sign.\n" &
    "  r = a ^ -b  ## Power.\n"
    ## Gather examples of ruling 12 (#533), as Architect corrected them, under one `let`.
  MESH =HEAD &
    "proc p() =\n" &
    "  block:\n" &
    "    for _ in 0 ..< samples_views:\n" &
    "      # Plane through centre near origin, arms square to its normal at radius one to" &
    " eight.\n" &
    "      let\n" &
    "        normal_unit = unitDrawn(generator)\n" &
    "        along = normalize(cross(normal_unit, unitDrawn(generator))).get\n" &
    "        radius = generator.rand(1.0 .. 8.0)\n" &
    "        arm_first = radius*along\n" &
    "        arm_second = radius*cross(normal_unit, along)\n" &
    "        centre = Position(\n" &
    "          x: generator.rand(-5.0 .. 5.0), y: generator.rand(-5.0 .. 5.0),\n" &
    "          z: generator.rand(-5.0 .. 5.0),\n" &
    "        )\n" &
    "        record = DiscRecord(\n" &
    "          centre_x: float32(centre.x), centre_y: float32(centre.y), centre_z:" &
    " float32(centre.z),\n" &
    "          arm_first_x: float32(arm_first.x), arm_first_y: float32(arm_first.y),\n" &
    "          arm_first_z: float32(arm_first.z), arm_second_x: float32(arm_second.x),\n" &
    "          arm_second_y: float32(arm_second.y), arm_second_z: float32(arm_second.z),\n" &
    "          fill_alpha: 1.0,\n" &
    "        )\n" &
    "      # Eye over or under plane, low in half of views, so vanishing line runs through" &
    " view.\n" &
    "      let\n" &
    "        height = (if generator.rand(1.0) < 0.5: generator.rand(0.001 .. 0.5)\n" &
    "          else: generator.rand(0.5 .. 3.0))*radius*(if generator.rand(1.0) < 0.5: -1.0" &
    " else: 1.0)\n" &
    "        offset_across = generator.rand(-1.5 .. 1.5)*radius\n" &
    "        offset_along = generator.rand(-1.5 .. 1.5)*radius\n"
    ## Quote lines 516 to 540 of `tests/suites/test_mesh.nim` of `rga_visualiser` (#521).
    ##   Lines are at `a440fb8`, and stand in routine here.
    ##   Line 538 of file is line 27 here.
  STUB =
      "discard \"\"\"\n" &
      "action: run\n" &
      "cmd: \"nim c -r --hints:on -d:testing -d:nimUnittestAbortOnError:on $options $file\"\n" &
      "matrix: \"-d:pga.dimensions=3 -d:pga.is_conformal=false\"\n" &
      "\"\"\"\n" &
      "include \"../suites.nim\""
    ## Quote whole `tests/rga3d/test_rga3d.nim` of PGA library at `d9be8ae`, no newline after its
    ##     last line (#443).

  USED_IN =
    HEAD &
    "# Borrow necessary functions for using distinct types (i.e. for added type safety).\n" &
    "#   Ideally Nim would have feature to auto borrow everything, but prevent interop.\n" &
    "func `&`(a, b: BasisDigits): BasisDigits {.borrow, compileTime.}\n" &
    "func `and`(a, b: BasisFlags): BasisFlags {.borrow, compileTime, used.}  # Used in" &
    " cayleys.nim.\n" &
    "func `not`(a: BasisFlags): BasisFlags {.borrow, compileTime, used.}  # Used in" &
    " cayleys.nim.\n" &
    "func `xor`(a, b: BasisFlags): BasisFlags {.borrow, compileTime, used.}  # Used in" &
    " cayleys.nim.\n" &
    "func countSetBits(b: BasisFlags): int {.borrow, compileTime.}\n" &
    "func len(b: BasisDigits): int {.borrow, compileTime.}\n" &
    "iterator items(b: BasisDigits): char = (for d in string(b): yield d)\n" &
    "template `[]`(b: BasisDigits, i: int): char {.used.} = string(b)[i]  # Used in" &
    " cayleys.nim.\n" &
    "template `in`(c: char, b: BasisDigits): bool = c in string(b)\n"
    ## Quote lines 118 to 128 of `pga/algebra.nim` of PGA library at `3d9696e` (rule 2 of #443).
  PRIMITIVES =
    HEAD &
    "# TODO: Represent multivector primitives using more compact data types.\n" &
    "#   E.g. Point, Line, Plane, Volume, Motor, Flector.\n" &
    "#   At cost of additional meta-programming, this affords:\n" &
    "#     - More optimization with SoA (how much more over SIMD of multivectors?),\n" &
    "#     - Simpler reasoning about objects resulting from operations.\n" &
    "#     - IDE support for recognizing resulting objects from operations.\n" &
    "#   Perhaps base library should only contain full multivector operations for simplicity?\n" &
    "#     I.e. to serve more as learning reference, optimising where necessary.\n" &
    "# TODO: Implement SIMD cayley table based macros for operating on arrays of Multivectors.\n"
    ## Quote lines 3 to 11 of `pga/multivectors.nim` at `3d9696e` (rule 3 of #443).
  EXOMORPHISM =
    HEAD &
    "func constructExomorphismMetric(metric: Cayley1D): Cayley1D {.compileTime, noinit.} =\n" &
    "  ## Construct metric exomorphism 𝐆 from metric 𝖌 simplified as 1D cayley table.\n" &
    "  ##   𝖌 expands to 𝐆 via 𝐆(𝐦 ∧ 𝐧) = (𝐆𝐦) ∧ (𝐆𝐧).\n" &
    "  ##   Likewise with `constructAnti` applied on output:\n" &
    "  ##     𝔾 via 𝔾𝐦 = 𝐆̲𝐦̲̅, i.e. right complement of 𝐦, left complement of result.\n" &
    "  ##     Equivalent to expanding as 𝔾 via 𝔾(𝐦 ∨ 𝐧) = (𝔾𝐦) ∨ (𝔾𝐧).\n" &
    "  result = metric\n" &
    "\n" &
    "  for operand in Basis:\n" &
    "    if operand.grade <= Grade.vector: continue\n" &
    "    var\n" &
    "      bases: seq[BasisSigned]\n" &
    "      is_degenerate = false\n" &
    "\n" &
    "    # Determine if any vector component of basis is degenerate.\n" &
    "    for d in operand.toDigits:\n" &
    "      let basis = BasisDigits($d).toBasis\n" &
    "      if result[basis].len == 0:\n" &
    "        is_degenerate = true\n" &
    "        break\n" &
    "      bases.add(result[basis])\n" &
    "    if is_degenerate: continue\n" &
    "\n" &
    "    # Reconstruct resulting signed basis from vector components.\n" &
    "    var product = multiplyExterior(bases[0], bases[1])\n" &
    "    assert not product.is_degenerate\n" &
    "    if len(bases) > 2:\n" &
    "      for i in 2..<bases.len:\n" &
    "        product = multiplyExterior(product.basis, bases[i])\n" &
    "\n" &
    "    result[operand] = @[product.basis]\n"
    ## Quote lines 357 to 387 of `pga/cayleys.nim` at `3d9696e` (rule 4 of #443).
  BASIS_FLAGS =
    HEAD &
    "func toBasis(b: BasisFlags): Basis {.compileTime, noinit.} =\n" &
    "  ## Convert binary flag representation of basis to associated basis.\n" &
    "  const lut_basis_by_flags = block:\n" &
    "    const size_of_flags = BasisFlags(1 shl DIMENSIONS)\n" &
    "    var lut: array[size_of_flags, Option[Basis]]\n" &
    "    for b in Basis: lut[b.toFlags] = some(b)\n" &
    "    lut\n" &
    "\n" &
    "  doAssert lut_basis_by_flags[b].isSome, &\"Found invalid basis flags: {int(b):b}\"\n" &
    "  lut_basis_by_flags[b].get\n"
    ## Quote lines 235 to 244 of `pga/algebra.nim` at `3d9696e` (rule 6 of #443).
  ORDER =
    HEAD &
    "## Define type definition for transwedge order.\n" &
    "type Order = distinct range[0..DIMENSIONS]\n" &
    "#func `<=`(a, b: Order): bool {.borrow.}\n"
    ## Quote lines 46 to 48 of `pga/cayleys.nim` at `3d9696e` (rule 5 of #443).
  COMPLEMENT =
    HEAD &
    "func complement(b: Basis, chirality: Chirality): BasisSigned {.compileTime.} =\n" &
    "  ## Get complement of basis (right by default).\n" &
    "  let\n" &
    "    mask = Basis.scalarAnti.toFlags\n" &
    "    antibasis = (not b.toFlags and mask).toBasis.toSigned\n" &
    "    antiscalar = case chirality\n" &
    "      of Chirality.Left: multiplyExterior(antibasis, b.toSigned)\n" &
    "      of Chirality.Right: multiplyExterior(b.toSigned, antibasis)\n" &
    "  BasisSigned(basis: antibasis.basis, is_negated: antiscalar.basis.is_negated)\n"
    ## Quote lines 613 to 621 of `pga/cayleys.nim` at `3d9696e` (rules 8 and 15 of #443).
  TARGET_COMPOUND =
    HEAD &
    "proc p() =\n" &
    "  ## Check.\n" &
    "  for 𝐦, _, _ in sampleMultivectors():\n" &
    "    if 𝑡 != 0:\n" &
    "      check ^((|𝐦).toMultivector) =~ initElement(Basis.scalar, 𝐬 / 𝑡) + 𝟙  # 2.94\n"
    ## Quote lines 338, 343 and 344 of `tests/suites.nim` at `3d9696e`, in routine
    ##     (rule 15 of #443).
  GRADES =
    HEAD &
    "suite \"Chapter 2\":\n" &
    "  test \"Equation 2.1\":\n" &
    "    for b, 𝐮 in enumerateBasis():\n" &
    "      if b.grade == Grade(1):\n" &
    "        check 𝐮 ∧ 𝐮 =~ 0\n" &
    "\n\n" &
    "  test \"Equation 2.2-4\":\n" &
    "    for b, c, 𝐮, 𝐯 in enumerateBasisPair():\n" &
    "      if b.grade == Grade(1) and c.grade == Grade(1):\n" &
    "        check (𝐮 + 𝐯) ∧ (𝐮 + 𝐯) =~ 0  # 2.2a\n" &
    "\n\n" &
    "  test \"Equation 2.31\":\n" &
    "    for b, c, 𝐮, 𝐯 in enumerateBasisPair():\n" &
    "      if b.gradeAnti == GradeAnti(1) and c.gradeAnti == GradeAnti(1):\n" &
    "        check 𝐮 ∨ 𝐯 =~ -(𝐯 ∨ 𝐮)\n"
    ## Quote lines 140 to 149 and 259 to 262 of `tests/suites.nim` at `3d9696e` (rule 9 of #443).
  CUTS =
    HEAD &
    "type\n" &
    "  Chiral*[T] = object  ## Pair.\n" &
    "    left*, right*: T  ## Side.\n" &
    "\n\n" &
    "func emitTerm*(\n" &
    "  left_name: string,\n" &
    "  left_basis: Basis,\n" &
    "  operator: string,\n" &
    "  right_name: string,\n" &
    "  right_basis: Basis,\n" &
    "  as_negated = false,\n" &
    "): NimNode {.compileTime.} =\n" &
    "  ## Emit AST of signed term for multivector basis assignment.\n" &
    "  let\n" &
    "    left = emitSubscript(left_name, left_basis)\n" &
    "    right = emitSubscript(right_name, right_basis)\n" &
    "  infix(left, operator, right)\n" &
    "\n\n" &
    "func normalized*(m: Multivector): Multivector =\n" &
    "  ## Normalize multivector.\n" &
    "  let\n" &
    "    m_norm_bulk = (`|∙²`m)[Basis.scalar].sqrt\n" &
    "    reciprocal = if m_norm_bulk != 0: 1.0 / m_norm_bulk else: 1.0\n" &
    "  const 𝐞ₙ = initElement(Basis.origin)\n" &
    "  h.basis.initElement(reciprocal) + Basis.infinity.initElement() + 𝐞ₙ\n" &
    "\n\n" &
    "func initElement*(b: Basis, scalar = 1.0): Multivector =\n" &
    "  ## Construct element.\n" &
    "  let 𝐦_grade = b.grade\n" &
    "  Multivector(𝐦_grade)\n"
    ## Quote names and calls of lines at `3d9696e`, in one module (rules 8 and 15 of #443).
    ##   Lines are 34 and 35 of `pga/cayleys.nim`, and 44 to 55 of `pga/emitters.nim`.
    ##   Lines are 371, 372, 398, 405 and 411 of `pga/operators.nim`, and 392 of `tests/suites.nim`.
    ##   Module declares wrapper and constructor as library does, so one package holds them.

var KNOWN = Proofs()  ## Cache answers of parser by source across cases, as one run holds them.


func staged(source: string): string =
  ## Write what compile-time family writes on snippet.
  ##   `noinit` goes from compile-time routine (STYLE.md §2, rule 10 of #443).
  source.replace("{.compileTime, noinit.}", "{.compileTime.}")


proc fixedBy(source: string; prover: Prover): Fix =
  ## Fix module source by whole chain, as `koch fix` does.
  ##   Ask parser what chain asks, and fix again, until chain asks nothing.
  for ask in 0 .. 8:
    result = formatted("a.nim", source, Dialect.Module, KNOWN)
    if result.asked.len == 0: return
    let failure = KNOWN.answered(result.asked, prover)
    doAssert failure.len == 0, failure  # unasked parser would keep each group, as proof would
  doAssert false, "Chain still asks parser after its last round; got `" & $result.asked.len & "`."


template holds(found, wanted: string; prover: Prover = proverCompiler(NIM)) =
  ## Check that found fixes to wanted, and that wanted fixes to itself, reporting nothing.
  block:
    check fixedBy(found, prover).source == wanted
    let again = fixedBy(wanted, prover)
    check again.source == wanted and again.fixed.len == 0  # second run writes nothing



suite "Regressions":
  test "1. prefix operators never merge (#521)":
    holds DISTANCES, DISTANCES.replace("let \n", "let\n").replace(
      "(|∙ ⊖(𝐦 ∧ 𝐧)) div (|∙ (⊖𝐦 ∧ ⊖𝐧))", "|∙ ⊖(𝐦 ∧ 𝐧) div |∙(⊖𝐦 ∧ ⊖𝐧)",
    ).replace(
      "(|∙ ⊖(𝐦 ∧ 𝐧)) + (|∘ (𝐦 ∧ ⊖𝐧))", "|∙ ⊖(𝐦 ∧ 𝐧) + |∘(𝐦 ∧ ⊖𝐧)",
    )  # `|∙⊖` would lex one operator, so space stays
    # `- -x` became `--x` (#521), one token
    holds HEAD & "let y = - -x  ## Value.\n", HEAD & "let y = - -x  ## Value.\n"
    # domain of that case: `-1` would lex one literal
    holds HEAD & "let y = - 1  ## Value.\n", HEAD & "let y = - 1  ## Value.\n"


  test "2. comment table with glyphs stays as written (#526)":
    holds TABLE, TABLE  # rows `| ⊖  |` and `| ∩   |`, padded as hand's font shows them


  test "3. chains stay flat at their first piece, and block head keeps four spaces":
    holds ASSERTS, ASSERTS  # message chain of `doAssert IS_RIGID or DIMENSIONS >= 3,` (ruling 2)
    holds PRODUCT, PRODUCT.replace("Cayley2D; complements", "Cayley2D, complements")
      # chain of `xor` after `is_negated: (` stays flat (ruling 2)
    holds FILTERS, FILTERS  # `if (...) or` keeps four spaces (ruling 10)
    holds BARE, BARE  # bare value opening its statement line keeps four spaces
    holds HEADED, HEADED.replace(
      "    second_condition and first_condition):",
      "      (second_condition and first_condition)):",
    )  # gap moves to four spaces, and `and` beside `or` takes parentheses (X.4)


  test "4. range takes no space, but beside binary piece or before prefix (ruling 3)":
    holds HEAD & "let r = 2 .. 6  ## Value.\n", HEAD & "let r = 2..6  ## Value.\n"
    holds HEAD & "let b = x in 2 .. 6  ## Value.\n", HEAD & "let b = x in 2..6  ## Value.\n"
    holds DIGITS, DIGITS.staged  # `[1 .. ^1]`: `..^` would lex one operator
    holds PARITY, PARITY  # `for j in i + 1 ..< len(digits)`: piece holds binary `+`


  test "5. symbol operator in bracket glued to operand takes no space (ruling 5)":
    holds HEAD & "let a = prev[i - 1]  ## Value.\n", HEAD & "let a = prev[i-1]  ## Value.\n"
    holds ELEMENTS, ELEMENTS.replace("1 .. len", "1..len").replace("(i - 1)", "(i-1)").replace(
      "Multivector]\n", "Multivector]  ## TODO: Document.\n",
    )  # binding as found takes doc (VI.1)
    holds SCALAR, SCALAR  # generic list of routine is declaration, so `|` keeps its spaces


  test "6. one-line routines stay stacked, with no blank line (ruling 4)":
    # template `borrowGradeOperations` of `algebra.nim`, which takes doc (VI.1, STYLE.md §2)
    holds BORROWS, BORROWS.replace("(T: typedesc) =\n", "(T: typedesc) =\n  ## TODO: Document.\n")


  test "7. call keeps hand's breaks, and group one item to line takes no comma from fixer":
    holds ENUM, ENUM.staged.replace(" for a `", " for `")  # split by trailing comma; X.9 articles
    holds ANTI, ANTI.replace("Cayley1D; complements", "Cayley1D, complements")  # breaks kept
    holds PRODUCT, PRODUCT.replace("Cayley2D; complements", "Cayley2D, complements")
      # block of line 271 keeps its flat chain, and gains no comma


  test "8. dotted call statement takes command form, where its argument is one call":
    holds INTERIOR, INTERIOR.replace(".add(BasisSigned(", ".add BasisSigned(").replace(
      "        ))\n", "        )\n",
    )
    holds ALGEBRAS, ALGEBRAS.replace("1 ..< len", "1..<len")  # `curr.add(a & b)` stays


  test "9. parentheses go where parser proves it, three kinds, and stay where it does not":
    holds WEDGES, WEDGES.replace("■(𝐧) + □(𝐧)", "■𝐧 + □𝐧")  # after prefix
    holds MASK, MASK.replace("2'u^(DIMENSIONS)", "2'u^DIMENSIONS")  # beside binary operator
    holds LINKS, LINKS  # `@PAIRS[task.pair][0]` reads `(@PAIRS)[task.pair][0]` (#539)
    holds SIGILS,
      SIGILS.replace("@(x)  ##", "@x  ##").replace("let\n", "let  #  TODO: Document.\n")
      # bare operand alone goes; section takes its doc (D1 c of #1020), marked as D1 b asks
    holds FLAGS, FLAGS.replace("1 .. DIM", "1..DIM").replace("'0')+i", "'0') + i").replace(
      "(i-1)", "(i - 1)",
    ).replace("toBasisFlags(flags)", "flags.toBasisFlags")  # `1'u shl (i-1)` group stays
    # literal `-1` (ruling 11)
    holds HEAD & "let x = b + -(1)  ## Value.\n", HEAD & "let x = b + -(1)  ## Value.\n"
    holds COMPLEMENTS, COMPLEMENTS  # `\/` would lex one operator
    holds NORMALIZED, NORMALIZED.replace("𝐬/𝑡", "𝐬 / 𝑡")  # `^(|𝐦)` stays
    # callee of command
    holds HEAD & "let z = a - (-b) -1  ## Value.\n", HEAD & "let z = a - (-b) -1  ## Value.\n"


  test "10. power operator is tight, and exponent that would merge takes parentheses (ruling 12)":
    holds POWERS, HEAD & "let  #  TODO: Document.\n  p = -1^k  ## Sign.\n" &
        "  q = -1^(a * b)  ## Sign.\n  r = a^(-b)  ## Power.\n"  # section takes its doc (D1 b)
    holds ANTISCALAR, ANTISCALAR  # `float(-1^(int(b.grade) * int(b.gradeAnti)))`


  test "11. each report prints at its line in file as given (#521)":
    let outcome = outcome([("tests/suites/test_mesh.nim", MESH)], [], is_dry_run = true)
    check outcome.lines == @[
      "tests/suites/test_mesh.nim:3: missing-doc to fix",  # routine giving place
      "tests/suites/test_mesh.nim:5: expression-spacing to fix",
      "tests/suites/test_mesh.nim:10: expression-spacing to fix",
      "tests/suites/test_mesh.nim:11: expression-spacing to fix",
      "tests/suites/test_mesh.nim:12: expression-spacing to fix",
      "tests/suites/test_mesh.nim:13: call-wrapping to fix",
      "tests/suites/test_mesh.nim:14: expression-spacing to fix",
      "tests/suites/test_mesh.nim:14: expression-spacing to fix",
      "tests/suites/test_mesh.nim:15: expression-spacing to fix",
      "tests/suites/test_mesh.nim:17: call-wrapping to fix",
      "tests/suites/test_mesh.nim:26: expression-spacing to fix",
      "tests/suites/test_mesh.nim:27: expression-spacing to fix",
      "tests/suites/test_mesh.nim:27: expression-spacing to fix",
      "tests/suites/test_mesh.nim:27: expression-spacing to fix",
      "tests/suites/test_mesh.nim:28: expression-spacing to fix",
      "tests/suites/test_mesh.nim:28: expression-spacing to fix",
      "tests/suites/test_mesh.nim:29: expression-spacing to fix",
      "tests/suites/test_mesh.nim:29: expression-spacing to fix",
      "18 findings in 1 file: 18 auto.",
    ]  # line 538 prints as 27, where fixed text holds it at 34, after seven lines inserted
    let written = outcome([("tests/suites/test_mesh.nim", MESH)], [], is_dry_run = false).written
    check written[0][1].splitLines[33].startsWith("          else: generator.rand(0.5..3.0)) * ")
    check outcome(written, [], is_dry_run = false).lines == @["0 findings."]  # second run


  test "12. stub inside category of `tests` takes stub rules, as testament reads it (#443)":
    # Stub takes profiler import from `tests/suites.nim`, by ruling on report of PGA library
    #     (STYLE.md §3).
    #   Stub includes that file, and that file carries import.
    let wanted =
      STUB.replace(" -r ", " ").replace("\"\"\"\ninclude", "\"\"\"\n\n" & HEAD & "include") & "\n"
    for path in ["tests/rga3d/test_rga3d.nim", "tests/test_rga3d.nim"]:
      let nimbles = {path: "pga.nimble"}.toTable  # nimble file of PGA library, at its root
      check outcome([(path, STUB)], [], is_dry_run = true, nimbles = nimbles).lines == @[
        path & ": file-ending to fix",
        path & ": strictfuncs to fix",
        path & ":3: stub-keys to fix",
        "3 findings in 1 file: 3 auto.",
      ]  # stub of category reports as stub directly under `tests` does
      let written = outcome([(path, STUB)], [], is_dry_run = false, nimbles = nimbles).written
      check written == @[(path, wanted)]
      let again = outcome(written, [], is_dry_run = false, nimbles = nimbles)
      check again.lines == @["0 findings."]  # second run


  test "13. path in comment takes backticks, and labels of borrows keep their form (#443)":
    holds USED_IN, USED_IN.replace("# Used in cayleys.nim.", "# Used in `cayleys.nim`.")
      # rule 2: lines 121, 122, 123 and 127 of `pga/algebra.nim`


  test "14. nuance under tag stands two spaces past where tag starts (#1020)":
    holds PRIMITIVES.replace("\n#   ", "\n#         "), PRIMITIVES
      # Lines 4 to 10 of `pga/multivectors.nim` move back to where library writes them.
      #   They stand six spaces past tag, as rule 3 of #443 read it.


  test "15. paragraph of routine that comments stage takes placeholder (#443)":
    holds EXOMORPHISM, EXOMORPHISM.staged.replace(
      "  result = metric\n\n", "  result = metric\n\n  # TODO: Describe stage's purpose.\n"
    )  # rule 4: paragraph of line 365 of `pga/cayleys.nim`, which holds no stage comment


  test "16. doc above type joins its line (#443)":
    holds ORDER, HEAD & "type Order = distinct range[0..DIMENSIONS]  ## Define type definition " &
      "for transwedge order.\n#func `<=`(a, b: Order): bool {.borrow.}\n"
      # rule 5: line 47 of `pga/cayleys.nim`; commented code below it stays


  test "17. bare value of message takes backticks (#443)":
    holds BASIS_FLAGS, BASIS_FLAGS.staged.replace(": {int(b):b}\"", ": `{int(b):b}`\"")
      # rule 6: line 243 of `pga/algebra.nim`, whose value stands bare


  test "18. dotted `to<Target>` of compound argument becomes prefix call (#443)":
    holds COMPLEMENT, COMPLEMENT.replace(
      "(not b.toFlags and mask).toBasis", "toBasis(not b.toFlags and mask)"
    )  # rule 15: line 617 of `pga/cayleys.nim`; rename of its `antibasis` is planner's
    holds TARGET_COMPOUND,
      TARGET_COMPOUND.replace("^((|𝐦).toMultivector)", "^toMultivector(|𝐦)")
      # rule 15: line 344 of `tests/suites.nim`; group around call goes in same run


  test "19. landmark index written bare takes alias package declares (#443)":
    let
      files = [("pga/algebra.nim", HEAD & ALIASES), ("tests/suites.nim", GRADES)]
      nimbles = {"pga/algebra.nim": "pga.nimble", "tests/suites.nim": "pga.nimble"}.toTable
      outcome = outcome(files, [], is_dry_run = false, nimbles = nimbles)
      written = outcome.written.toTable["tests/suites.nim"]
    check outcome.lines.filterIt("landmark-alias" in it) == @[
      "tests/suites.nim:6: landmark-alias fixed",
      "tests/suites.nim:12: landmark-alias fixed",
      "tests/suites.nim:12: landmark-alias fixed",
      "tests/suites.nim:18: landmark-alias fixed",
      "tests/suites.nim:18: landmark-alias fixed",
    ]  # rule 9: lines 142, 148 and 261 of `tests/suites.nim`
    check written.count("Grade.vector") == 3 and written.count("GradeAnti.vectorAnti") == 2
    check "Grade(1)" notin written
    let again = outcome(outcome.written, [], is_dry_run = false, nimbles = nimbles)
    check not again.lines.anyIt("landmark-alias" in it)  # second run


  test "20. name breaking cut and constructor called both ways stay for hand (#443)":
    let
      outcome = outcome([("pga/a.nim", CUTS)], [], is_dry_run = true,
        nimbles = {"pga/a.nim": "pga.nimble"}.toTable)
      left = outcome.lines.filterIt("name-cut: " in it or "conversion-prefix: " in it)
    const cut = " help=\"rename it to put its words in the order of the cut\""
    check left == @[
      "pga/a.nim:8: name-cut: actual=\"left_basis\" expect=\"basis_left\" message=\"name opens " &
        "with head, axis value `left` last\"" & cut,
      "pga/a.nim:8: name-cut: actual=\"left_name\" expect=\"name_left\" message=\"name opens " &
        "with head, axis value `left` last\"" & cut,
      "pga/a.nim:8: name-cut: actual=\"right_basis\" expect=\"basis_right\" message=\"name " &
        "opens with head, axis value `right` last\"" & cut,
      "pga/a.nim:8: name-cut: actual=\"right_name\" expect=\"name_right\" message=\"name opens " &
        "with head, axis value `right` last\"" & cut,  # parameters below line 8, so no column
      "pga/a.nim:26:5: name-cut: actual=\"m_norm_bulk\" expect=\"norm_bulk_m\" message=\"" &
        "property leads name, value it belongs to last\"" & cut,
      "pga/a.nim:28:14: conversion-prefix: actual=\"initElement(Basis.origin)\" message=\"" &
        "routine takes one call form on plain first argument across package, where `2` calls " &
        "take dot\" help=\"write the call by dot on its first argument, as the package does\"",
      "pga/a.nim:34:7: name-cut: actual=\"𝐦_grade\" expect=\"grade_𝐦\" message=\"property " &
        "leads name, value it belongs to last\"" & cut,
    ]  # rule 8 renames through semantic pass (`test_packages.nim`); rule 15 writes no form
