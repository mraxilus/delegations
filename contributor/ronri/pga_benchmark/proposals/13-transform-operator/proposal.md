# P13: One operator for the transform of a multivector, built from the types of its operands

**What it is.** `m ⟇⟇~∘ n` transforms 𝐦 by 𝐧 in one call: the sandwich 𝐧 ⟇ 𝐦 ⟇ 𝐧̰, which pin spells
in three steps. It builds the terms of that sandwich from the types of both operands, when the code
compiles, and shares the sums that they have in common. So each value of each type transforms by its
own terms, and the result takes the bases that the terms reach. The alias `transform` of `pga.nim`
reads the operator.

**What it is for.** At pin a transform spells three steps, two antiproducts and an antireverse,
which is gap cause D08. With this proposal the transform by a motor type is one function. At rga4d
it spends 82 multiplies and 90 adds and subtractions, where the chain spends 384 and 352. Each
transform there then takes ×0.23 of the cycles of pin, and ×0.25 of its time. A typed point and
plane at rga4d spend the multiplies of Lengyel's code, and 4 adds fewer. A line spends 1 multiply
and 3 adds more, and takes ×1.15 of his time.

**What it costs.** Each pair of types builds its sum when a program first calls it, so
`import pga` builds none. The macro writes out two orders of each sum, and keeps the order of
fewer operations. At cga6d a full multivector by a motor type then adds about 2.7 s to the build
of a program, and two full multivectors add about 13 s. The macro holds 142 lines of Nim.

## Problem

The library has no operator for a transform. So the catalogue spells each transform by motor as
`((n ⟇ m) ⟇ (~∘ n))`. The gap list names the five transform measurands under D08. Each step
writes a whole multivector, and the next step reads it. Each antiproduct reads every pair of
bases, though a motor holds the bases of even antigrade alone.

At rga4d the reference transforms a point in 35 multiplies, a line in 52 and a plane in 35. The
chain spends 384 on each, and runs 71.5 ns against 6.8 to 9.5 ns of the reference, in the runtime
baselines.

## Idea

- **Terms from types.** `constructSandwich` expands 𝐧 ⟇ 𝐦 ⟇ 𝐧̰ term by term, from
  `CAYLEYS_WEDGE_DOT.anti` and `CAYLEYS_REVERSE.anti`. So each term follows the metric and the
  orientation of the library. It walks the bases of the type of 𝐦, and the pairs of bases of the
  type of 𝐧, when the code compiles. So a motor type reads only its pairs of bases of even
  antigrade, and a flector type only its pairs of bases of odd antigrade. The operator is then
  correct for each value of each type that it takes (IV.8), as the Architect ruled (D49 f).
- **Pairs.** The coefficients of 𝐧 commute, so the terms of 𝐧ᵢ𝐧ⱼ and 𝐧ⱼ𝐧ᵢ merge into one pair.
  A pair of two bases sums both orders, which comes out even in each of the nine algebras. Its
  product reads its second basis doubled, so each term of a rigid sum weighs ±1. The bases run by
  their vectors, so those that hold the last vector come last. The rigid metric drops each pair of
  two bases without that vector, so only the bases that hold it are doubled.
- **Result type.** The result takes the bases that the terms reach, through `zeroNamed` of P14.
  So a motor transforms a vector to a vector, and a full multivector to a full one.
- **Full operator.** `Multivector` is the instance of `MultivectorOf` over every basis, so a full 𝐧
  takes the same function as each other type (#1015D3 a). At rga4d a full 𝐦 by a full 𝐧 spends 204
  multiplies and 272 adds, where the chain spends 384 and 352.
  A typed 𝐦 by a full 𝐧 takes the bases that it reaches, as 10 of 16 for a vector at rga4d.
- **Two orders.** Each coefficient of the result is one sum of terms ±𝐧ᵢ𝐦ₖ𝐧ⱼ. The sum has two
  orders: multiply 𝐧 by 𝐧 first, or 𝐧 by 𝐦 first. The macro writes out both, counts the
  multiplies and adds of each, and keeps the order of fewer. A tie keeps the matrix. The count reads
  the Cayley tables alone, so the choice reads no time and holds on every machine. So no order is
  written by hand for one object or one algebra, as the Architect ruled (#1056D1 a, #1015D2 a).
- **Matrix.** It multiplies 𝐧 by 𝐧 first. In a coefficient, the factor of a basis of 𝐦 is an entry,
  a signed sum of products of pairs. The coefficient sums each entry times its basis of 𝐦. So the
  matrix pays one product for each pair of 𝐧, and one multiply for each entry.
- **Shared sums.** Many entries sum the same pairs under other signs. Two such entries agree on one
  group of pairs, and differ by one sign on the other group. So both read the same two sums, and
  each spends one add. `combineEntry` splits each group again in the same way. Where no such entry
  differs, it splits into halves. It tries no other grouping, so its work stays within the loop
  bound of the compiler at each of the nine algebras.
- **Values.** `combine` names each product and each sum once, right before the code first reads it.
  So few values are live at once. With each entry as a sum of its own, that place alone takes the
  code of a line at rga4d from 39 reads and writes of the stack to 17. With shared sums it has 16.
- **Chain.** It multiplies 𝐧 by 𝐦 first: 𝐭 = 𝐧 ⟇ 𝐦, then 𝐭 ⟇ 𝐧̰. It spells both antiproducts
  from `CAYLEYS_WEDGE_DOT.anti`, as `emitMultipliedByBasis` of P04 spells one. 𝐭 holds only the
  bases that some coefficient of the result reads, and the sign of the antireverse folds into
  each term. One 𝐭 serves each coefficient, but the chain reads each cross pair twice.
- **Neither order wins on every pair.** At cga5d a bivector by a motor keeps the chain, at 614
  operations against 695. A full multivector by the same motor keeps the matrix, at 1 067 against
  1 984. Of 146 pairs of types by a motor or a flector part, at the nine algebras, 24 keep
  the chain. Each stands at five or six dimensions.
- **Place.** The operator carries `inline` and `noinit`, as each form of P04 does. It stands in
  the typed section of `pga/operators.nim`, and edits no table of `pga/cayleys.nim`. Each order
  is a function nested in the macro, since the macro alone calls it, and each reads `emitSum`
  and `emitBasis` of P04.
- **Symbol.** The compound operators of `pga.nim` join their steps outer first, as `∨∧★` stands
  for 𝐧 ∨ (𝐦 ∧ 𝐧★). So `⟇⟇~∘` stands for 𝐧 ⟇ (𝐦 ⟇ 𝐧̰), as the Architect ruled on 2026-11-15.
  Nim 2.4.0 reads `⟇`, `~` and `∘` as characters of one operator.
- **Alias.** `transform(m, n)` reads `m ⟇⟇~∘ n`, as the Architect ruled (D50 a). Its row joins the
  compound operators of the header of `pga.nim`.
- **Tests.** Two tests join the suite `Typed operators` of P04. One holds the operator near the
  chain for ten pairs of typed operands, and its type to the bases that the chain reaches. The other
  holds it near the chain on the samples of the suite, which are mostly of one grade. It also holds
  the alias to the operator. The operator and the chain sum their terms in other orders, so they
  agree within the tolerance of `=~` alone.

Each cell gives multiplies, and adds with subtractions, for a full 𝐦 by a motor type. The chain
is counted from its two tables, and the operator as the evaluation reads its C:

| Algebra | Chain | This proposal | Reference, point | Cycles and time, of pin |
|---------|-------|---------------|------------------|-------------------------|
| rga3d | 96 and 80 | 23 and 16 | 14 and 10 | ×0.27 and ×0.27 |
| rga4d | 384 and 352 | 82 and 90 | 35 and 40 | ×0.23 and ×0.25 |

## Alternatives

| Option | Why it lost |
|--------|-------------|
| Matrix alone | 83 lines, but a bivector by a motor at cga5d takes ×1.22 of the time (#1015D2 a) |
| Chain alone | It spends more on 118 of 146 pairs of types, up to ×2.7 |
| Three steps of pin for a full 𝐧 | Two functions, and ×1.87 of the time at rga4d (#1015D3 a) |
| Pairs of bases of even antigrade for any 𝐧 | Each reflection operator gives zero (D49 f) |
| Chain as one function | Closes D08, but spends what the chain spends |
| Each entry as a sum of its own | 7 adds more for a point at rga4d, and 13 more for a line |
| Each entry split into halves | More operations on 60 of 146 pairs, as 4 adds for a line at rga4d |
| Shared sums found by a search | Past the loop bound of the compiler at 48 of 148 pairs (#1056) |
| Each value at the top of the code | A line at rga4d then reads and writes the stack more often |
| Bases of 𝐧 in the order of the enum | 3 adds more for a point at rga4d |
| Cross form of #1056 | A third order, for 1 multiply and 5 adds less on a line at rga4d |
| Weight folded first | Same counts, but bulk comes first by convention (#1056) |
| Choice by time, or by cycles | It reads the cores of some machines, which the goal keeps out |
| Line through quaternion 𝐤 | Lengyel's form for one object, which no rule of the tables gives |

## Costs

- **Build of a call.** Each pair of types builds both orders once in the virtual machine of the
  compiler, the first time a program calls it. At cga6d a full multivector by a motor type adds
  2.7 s to the build of a program, and 43 MiB to the peak of the compiler. Two full multivectors add
  13.1 s and 218 MiB. Each is the median of five builds in turns on 2027-01-01, on a Xeon of
  family 6 model 167.
- **Build of `import pga`.** It builds no sum. In the evaluation, it takes 9.6 s at cga6d against
  9.1 s at pin, so ×1.05, with P04 and P14 under it. Two more runs, which are not committed, read
  ×0.98 and ×1.08, so the machine moves this figure. The claim holds it to ×1.2. At cga5d it peaks
  at 216.0 MiB, against 215.6 MiB at pin.
- **Imports.** The macro names its values in a table of `std/tables`, and `pga/operators.nim`
  imports three names of it alone. An import of the whole module would also bring its `[]`, which
  each `[]` of a generated operator would then try. That would add 3.3 s to the build of
  `import pga` at cga6d, a third of it.
- **Loop bound.** Two full multivectors at cga6d take 9.0 million iterations of that machine, where
  the compiler allows 10 million. So a seventh dimension needs a higher bound.
- **Full by full at six dimensions.** One sum takes ×1.95 of the time of the chain at rga6d, and
  ×1.14 at cga6d. It is thousands of operations in one piece of code, which likely no longer fits
  the instruction cache. At each other algebra but rga2d, which was not timed, it takes ×0.53 to
  ×0.93.
- **Type of a result.** A typed 𝐦 by a full 𝐧 gives a typed result, where the chain gives a
  `Multivector`. So code that wants a `Multivector` there widens it with `toMultivector`.
- **Size.** At rga4d the function holds 168 lines of C, inline in each caller. The macro holds
  142 lines of Nim, and runs only when the code compiles.
- **A line at rga4d.** It spends 1 multiply and 3 adds more than Lengyel's code, and takes ×1.15 of
  his time. Two forms that spend less stand under Alternatives: his own, and the cross form.
- **Dimensions.** For a full 𝐦 by a motor type, the macro keeps the matrix at each algebra. It
  spends 408 multiplies and 659 adds at cga5d, where the chain of pin spends 2 048 and 1 984. At
  cga6d it spends 1 584 and 3 095, against 8 192 and 8 064.

## Open decisions

None. The Architect ruled #1015D2 a and #1015D3 a on [the adds of P13
(#1015)](https://github.com/mraxilus/delegations/issues/1015) on 2027-01-01. So the macro shares the
sums of its matrix and keeps both orders, and one function serves each type of operator.

D1 a on [the transform of P13 by two orders
(#1056)](https://github.com/mraxilus/delegations/pull/1056) chose the two orders and their count. It
also asked that the macro follow the style of the pga library, and that one example show each step
from the macro to the assembly. The Evidence below holds that example.

The Architect ruled D48 a, D49 f and D50 a on
[the list of decisions (#921)](https://github.com/mraxilus/delegations/issues/921).

## Landing

- **P04, `basis-set-forms`.** This proposal builds on it. Its operator stands beside the forms of
  P04, reads their helpers, and names its result through `zeroNamed` of P14. Every edit quotes
  text of pin as P04 leaves it.
- **P21, `nimony-port`.** `change_nimony.md` holds this proposal as edits to the port, above P04.
  There the plugin writes the sum of each pair of types, in the order that spends fewer operations.
- **P01, `cayley-derivation`.** It replaces `pga/cayleys.nim` whole, and keeps
  `CAYLEYS_WEDGE_DOT`, `CAYLEYS_REVERSE` and the fields of each term. This proposal edits no line
  of that file, so either order applies.
- **P12, `cayley-cells`.** It gives each cell a fixed array, and keeps `items` over it.
  `constructSandwich` and the chain read each cell through `items`, so either order applies.
- **P09, `object-names`.** It names `Motor`, the basis-set type of the bases of even antigrade. So
  `transform(p, motor)` reads the sum of this proposal at the type `Motor`.
- **Change `doc-comments`.** It writes in the header of `pga.nim` that `pga/operators.nim` holds
  two macros. P04 adds three, and this proposal one. It also moves the four rows of the
  projections out of the table of that header. This proposal adds its row after the last of them,
  so whichever of the two lands second quotes the other.
- **This project.** The catalogue spells each transform as `(m ⟇⟇~∘ n)` where the library
  declares the operator, and as the chain at pin. Where the operator takes a motor at its type,
  the motor reads the typed pool of motors, so the measurands time and count this sum. Against
  the library of this proposal, the suites of this project pass at rga3d and rga4d. At cga4d and
  cga5d, the suites that hold its symbols and aliases to the exports fail. The catalogue holds
  transforms under the rigid metric alone, so its conformal part then needs a measurand of `⟇⟇~∘`
  and `transform`.

## Evidence

`laws.nim` holds the operator equal to the chain on 256 seeded samples of ten pairs of types, at
each of the nine algebras. The pairs take a full multivector by a motor part, a flector part and
a vector. They take a vector, a bivector and a motor part by a motor part, and a vector by a
vector. They take a vector, a motor part and a full multivector by a full multivector. Across the
nine algebras they reach both orders: a bivector by a motor part takes the matrix at rga3d and
rga4d, and the chain at cga5d.

The laws also hold the type of each result to the bases that the chain reaches, and the alias equal
to the chain. Fifteen count claims hold the multiplies, adds and subtractions of each transform
measurand. They are 82, 67 and 23 at rga4d, and 23, 13 and 3 at rga3d. The operator spends no zero
fill, intermediate or error check there.

A value shows neither which order the operator keeps nor which sums its entries share. So `laws.nim`
also counts the operations of the code: of each transform of Lengyel's reference below, and of a
dipole by a motor at cga5d, which keeps the chain. Three wrong forms of the macro pass each other
law, and fail a count. One splits each entry into halves alone, one keeps the order of more
operations, and one runs the bases of 𝐧 in the order of the enum.

Its evaluation of 2027-01-01 times the transforms at one clock of 4 GHz. At rga4d they take ×0.23 of
the cycles of pin, 15.9 ns against 69.6 ns. Their code lowers the clock there, from 3.88 to
3.58 GHz. So in wall time they take ×0.25. At rga3d they take ×0.27, 4.4 ns against 16.0 to 16.1 ns,
and the clock stays.

Negation at cga5d takes ×1.16, as P14 explains. The rest read ×0.94 to ×1.06. The suites pass at the
four algebras, with the two tests of this proposal. It ran on a Xeon of family 6 model 167, and pin
ran in the same run, so each ratio compares one machine.

**One example, from the macro to the assembly.** A point by a motor at rga3d is the smallest
transform of Lengyel's reference. The motor 𝐧 = 0.25𝐞₁ + 0.5𝐞₂ + 0.6𝐞₃ + 0.8𝐞₃₂₁ rotates about a
point, with cos θ = 0.28 and sin θ = 0.96. It moves the point 𝐦 = 𝐞₁ + 2𝐞₂ + 𝐞₃, at (1, 2), to
(−0.54, 1.72).

```nim
const
  POINT = {Basis.E1, Basis.E2, Basis.E3}
  MOTOR = {Basis.E1, Basis.E2, Basis.E3, Basis.E321}

proc transformPoint(p: ptr MultivectorOf[POINT], q: ptr MultivectorOf[MOTOR],
                    r: ptr MultivectorOf[POINT]) {.noinline, exportc: "transform_point".} =
  r[] = p[] ⟇⟇~∘ q[]
```

The macro writes out both orders and counts each. The matrix spends 14 multiplies and 10 adds,
and the chain 18 and 11. So the macro keeps the matrix. Nim prints the code that it emits as
below, where each value stands right before its first read:

```nim
let pair_E3_E3 = n[Basis.E3] * n[Basis.E3]
let pair_E321_E321 = n[Basis.E321] * n[Basis.E321]
let sum_10 = pair_E3_E3 - pair_E321_E321
let doubled_E321 = n[Basis.E321] + n[Basis.E321]
let pair_E3_E321 = n[Basis.E3] * doubled_E321
let doubled_E3 = n[Basis.E3] + n[Basis.E3]
let pair_E1_E3 = n[Basis.E1] * doubled_E3
let pair_E2_E321 = n[Basis.E2] * doubled_E321
let sum_16 = pair_E1_E3 + pair_E2_E321
result[Basis.E1] = -(sum_10 * m[Basis.E1]) +
    -(pair_E3_E321 * m[Basis.E2]) +
    sum_16 * m[Basis.E3]
let pair_E1_E321 = n[Basis.E1] * doubled_E321
let pair_E2_E3 = n[Basis.E2] * doubled_E3
let sum_19 = pair_E1_E321 - pair_E2_E3
result[Basis.E2] = pair_E3_E321 * m[Basis.E1] +
    -(sum_10 * m[Basis.E2]) +
    -(sum_19 * m[Basis.E3])
let sum_20 = pair_E3_E3 + pair_E321_E321
result[Basis.E3] = sum_20 * m[Basis.E3]
```

The chain that the macro drops reads 𝐭 = 𝐧 ⟇ 𝐦 first. Each coefficient of the result then
multiplies 𝐭 by 𝐧 again, so it reads the pair of 𝐞₃ and 𝐞₃₂₁ twice, where the matrix names it once:

```nim
let
  t_E1 = n[Basis.E2] * m[Basis.E3] + -(n[Basis.E3] * m[Basis.E2]) + n[Basis.E321] * m[Basis.E1]
  t_E2 = -(n[Basis.E1] * m[Basis.E3]) + n[Basis.E3] * m[Basis.E1] + n[Basis.E321] * m[Basis.E2]
  t_E3 = n[Basis.E321] * m[Basis.E3]
  t_E321 = -(n[Basis.E3] * m[Basis.E3])
result[Basis.E1] = t_E1 * n[Basis.E321] + -(t_E2 * n[Basis.E3]) + t_E3 * n[Basis.E2] +
    -(t_E321 * n[Basis.E1])
result[Basis.E2] = t_E1 * n[Basis.E3] + t_E2 * n[Basis.E321] + -(t_E3 * n[Basis.E1]) +
    -(t_E321 * n[Basis.E2])
result[Basis.E3] = t_E3 * n[Basis.E321] + -(t_E321 * n[Basis.E3])
```

On the example, the sums are the matrix of a rigid motion of the plane. Sum 10 is −cos θ, the
pair of 𝐞₃ and 𝐞₃₂₁ is sin θ, and sums 16 and 19 are the translation:

| Name | Value | Name | Value |
|---|---|---|---|
| `doubled_E3` | 1.2 | `sum_10` | −0.28 |
| `doubled_E321` | 1.6 | `sum_16` | 1.1 |
| `pair_E3_E3` | 0.36 | `sum_19` | −0.2 |
| `pair_E321_E321` | 0.64 | `sum_20` | 1.0 |
| `pair_E3_E321` | 0.96 | `result[E1]` | 0.28 − 1.92 + 1.1 = −0.54 |
| `pair_E1_E321` | 0.4 | `result[E2]` | 0.96 + 0.56 + 0.2 = 1.72 |
| `pair_E2_E3` | 0.6 | `result[E3]` | 1.0 |

Nim writes the C below for gcc. Each `let` is a local, and each subscript is a constant index:

```c
pair_E3_E3_1 = (((NF) (*n_p1).elements[(((NI) 2) - 0)]) * ((NF) (*n_p1).elements[(((NI) 2) - 0)]));
/* … the other six products of pairs, both doubles and the other three sums, one line each … */
sum20_1 = (((NF) pair_E3_E3_1) + ((NF) pair_E321_E321_1));
result.elements[(((NI) 2) - 0)] = (((NF) sum20_1) * ((NF) m_p0.elements[(((NI) 2) - 0)]));
```

gcc at `-O3` then computes one value in each instruction:

```asm
endbr64                       # landing pad of an indirect branch
movsd  0x10(%rsi),%xmm2       # n.E3
movsd  0x18(%rsi),%xmm0       # n.E321
movsd  0x8(%rdi),%xmm8        # m.E2
movsd  (%rdi),%xmm12          # m.E1
movapd %xmm2,%xmm4            # n.E3
movapd %xmm0,%xmm6            # n.E321
movapd %xmm2,%xmm1            # n.E3
movsd  (%rsi),%xmm10          # n.E1
mulsd  %xmm2,%xmm4            # pair_E3_E3
movapd %xmm8,%xmm3            # m.E2
movapd %xmm2,%xmm7            # n.E3
movsd  0x8(%rsi),%xmm9        # n.E2
mulsd  %xmm0,%xmm6            # pair_E321_E321
addsd  %xmm0,%xmm0            # doubled_E321
addsd  %xmm2,%xmm7            # doubled_E3
movsd  0x10(%rdi),%xmm5       # m.E3
mov    $0xffffffffffffff98,%rax  # address of the error flag of Nim
mulsd  %xmm0,%xmm1            # pair_E3_E321
movapd %xmm0,%xmm13           # doubled_E321
cmpb   $0x0,%fs:(%rax)        # test the error flag
mulsd  %xmm10,%xmm0           # pair_E1_E321
movapd %xmm4,%xmm11           # pair_E3_E3
subsd  %xmm6,%xmm11           # sum_10
mulsd  %xmm9,%xmm13           # pair_E2_E321
addsd  %xmm6,%xmm4            # sum_20
mulsd  %xmm1,%xmm3            # pair_E3_E321 · m.E2
movapd %xmm11,%xmm2           # sum_10
mulsd  %xmm12,%xmm2           # sum_10 · m.E1
mulsd  %xmm12,%xmm1           # pair_E3_E321 · m.E1
xorpd  0x85b(%rip),%xmm2      # −(sum_10 · m.E1), the one negation
mulsd  %xmm11,%xmm8           # sum_10 · m.E2
subsd  %xmm3,%xmm2            # first two terms of result[E1]
movapd %xmm7,%xmm3            # doubled_E3
mulsd  %xmm9,%xmm7            # pair_E2_E3
mulsd  %xmm10,%xmm3           # pair_E1_E3
subsd  %xmm8,%xmm1            # first two terms of result[E2]
subsd  %xmm7,%xmm0            # sum_19
addsd  %xmm13,%xmm3           # sum_16
mulsd  %xmm5,%xmm0            # sum_19 · m.E3
mulsd  %xmm5,%xmm3            # sum_16 · m.E3
subsd  %xmm0,%xmm1            # result[E2]
movapd %xmm4,%xmm0            # sum_20
mulsd  %xmm5,%xmm0            # result[E3]
addsd  %xmm3,%xmm2            # result[E1]
jne    fce2 <transform_point+0xe2>  # error path of Nim, where the flag is set
movsd  %xmm2,(%rdx)           # store result[E1]
movsd  %xmm1,0x8(%rdx)        # store result[E2]
movsd  %xmm0,0x10(%rdx)       # store result[E3]
ret
```

The 14 multiply instructions are the 14 multiplies of the emitted code, and the 10 adds and
subtractions are its 10 adds. One `xorpd` negates the first term of a coefficient, since the
compiler keeps the order of each sum. The test of the error flag comes from the wrapper, since Nim
tests its flag after each call that the wrapper makes.

**The same example for shared sums.** At rga3d each entry holds two pairs at most, so no two entries
share a group. At rga4d four entries sum the same four squares. Take the motor with coefficients
0.2, 0.4, 0.4 and 0.8 at 𝐞₄₁, 𝐞₄₂, 𝐞₄₃ and 𝟙. Its squares are p = 0.04, q = 0.16, r = 0.16 and s =
0.64:

| Factor | Sum of its own, 12 adds | Shared, 8 adds | Value |
|---|---|---|---|
| 𝐞₁ into 𝐞₁ | p − q − r + s | (p − q) − (r − s) | 0.36 |
| 𝐞₂ into 𝐞₂, up to its sign | p − q + r − s | (p − q) + (r − s) | −0.60 |
| 𝐞₃ into 𝐞₃, up to its sign | p + q − r − s | (p + q) − (r + s) | −0.60 |
| 𝐞₄ into 𝐞₄ | p + q + r + s | (p + q) + (r + s) | 1.00 |

It moves the point at (1, 2, 3) to (1.8, 2, 2.6), as the chain does.

**Lengyel's five transforms.** A typed object by a typed motor reads the sum of its own two types.
Each takes the matrix:

| Algebra | Object | Operator: multiplies, adds | Lengyel: multiplies, adds | Of his time |
|---|---|---|---|---|
| rga4d | point | 35, 36 | 35, 40 | ×0.98 |
| rga4d | line | 53, 57 | 52, 54 | ×1.15 |
| rga4d | plane | 35, 36 | 35, 40 | ×0.90 |
| rga3d | point | 14, 10 | 14, 10 | ×0.96 |
| rga3d | line | 14, 10 | 14, 10 | ×0.97 |

`laws.nim` holds each count of the operator. Each time is the median of nine runs in turns on
2027-01-01, on a Xeon of family 6 model 167, in a copy of the timed loop of `measurements.nim`. Each
ratio is the time of the operator against the time of Lengyel's code in the same program.

**136 pairs of types.** The same runs timed 136 pairs of types, at each algebra but rga2d.
They take each grade, a motor part and a flector part, by a motor type and by a flector type. The
table gives each rule against a matrix that shares no sum, or the chain where that spends fewer
operations:

| Rule | Geometric mean | 90th percentile | Worst over 3 ns |
|---|---|---|---|
| Shared sums and both orders, this proposal | ×0.93 | ×1.02 | ×1.07 |
| Shared sums, matrix alone | ×0.94 | ×1.15 | ×1.24 |

- **Gains.** A motor by a motor takes ×0.66 at rga5d and ×0.68 at cga6d. A point by a motor takes
  ×0.86 at rga4d, and a line ×0.88.
- **Losses.** An object of grade 3 at rga6d takes ×1.04 by a motor and ×1.07 by a flector. Six pairs
  of 1 to 3 ns take 0.4 to 1.2 cycles more, at 4 GHz.

**A full operator.** The same runs timed one sum. Each cell gives its time, of the three steps of
pin:

| Algebra | Vector by a full operator | Full by a full operator |
|---|---|---|
| rga3d | ×0.46 | ×0.57 |
| rga4d | ×0.39 | ×0.53 |
| rga5d | ×0.26 | ×0.81 |
| rga6d | ×0.27 | ×1.95 |
| cga3d | ×0.59 | ×0.57 |
| cga4d | ×0.48 | ×0.93 |
| cga5d | ×0.41 | ×0.74 |
| cga6d | ×0.32 | ×1.14 |

The counts of the chain, of each other pair of types and of the forms that lost come from programs
that read the tables or the emitted code. Those programs and the one that timed these tables are not
committed, so these figures are assumed until a claim holds them.
