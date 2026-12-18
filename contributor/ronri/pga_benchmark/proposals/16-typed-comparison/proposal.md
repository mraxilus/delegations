# P16: Compare multivectors of any two types

**What it is.** `=~` takes two multivectors of any two basis-set types. It compares them over the
bases that either type holds, by the rule of P07, and a basis that one type lacks reads zero. `==`
takes any two types too, and stays poisoned. So exact equality of two typed values fails at build
time, and its message names `=~`.

**What it is for.** A caller compares a typed result with a value of another type, and widens
neither by hand. Each typed form that follows in step 6 holds a law against its whole form, and
that law compares two types. Exact `==` of two typed values no longer reaches the `==` of Nim for
objects, which compares computed floats exactly.

**What it costs.** A comparison with a scalar takes ×0.32 to ×0.60 the time of P07. Against the
route of P07 that widens both operands to the whole type, a comparison of two types takes ×0.65 to
×2.22 the time. The slow end is rga4d at 32 bits, and the cause is unmeasured.

## Problem

At P07, `=~` of two multivectors takes two operands of one type. So `p =~ q` of the type of grade 1
and the odd type fails at build time, and the caller widens both first. One set of bases spelled in
two ways also gives two types. `m =~ s` widens m by hand, since `toMultivectorOf` inside
`pga/multivectors.nim` finds its private helper of P04 undeclared.

`==` is poisoned for the whole multivector alone. So `==` of two typed values builds, and it
compares computed floats exactly. A curator found this on
[the order of work on basis sets (#959)](https://github.com/mraxilus/delegations/issues/959).
Step 6 of that order asks for `=~` across two types, and the ruling #959D5 a puts it next.

## Idea

- **Two types.** `=~` takes `MultivectorOf[A]` and `MultivectorOf[B]`. In each part of
  `CAYLEYS_PARTS`, it compares the bases that both types hold. Then it compares each basis that one
  type alone holds against zero. All three sets are known at build time, so no read reaches a basis
  that its type lacks.
- **One rule.** The bound of each part is the tolerance times the largest absolute value of that
  part in either operand, and at least the tolerance, as in P07. A basis that one type lacks reads
  zero, so the result is that of both operands widened to the whole type. A law holds that
  equality.
- **Parts that compare nothing.** A part that holds no basis of either type reads no scale. Its
  bound would be finite, so the result is the same.
- **Scalar.** `m =~ s` compares m with s as a multivector of the scalar alone. So the widening by
  hand goes.
- **Exact equality.** `==` takes any two types, and stays poisoned with the message of pin.
- **Not finite.** A NaN fails each comparison, and an infinite coefficient makes the bound of its
  part infinite, as in P07.

## Alternatives

- **Widen inside `=~`.** `=~` would widen both operands to the whole type, then compare as P07 does.
  Rejected: it copies each operand to the whole type, 16 coefficients at rga4d and 32 at cga5d, and
  compares bases that neither type holds. Speed picks neither form. The whole route is faster in
  three builds of six, and slower in the other three (Evidence, Speed).
- **Compare the shared bases alone.** Rejected: a coefficient that one type alone holds would go
  unchecked. So a point would equal an odd value that holds a large stray beside it.
- **Poison `==` in a later proposal.** Rejected: the poison names `=~`, which works for each pair of
  types only from this proposal on. So both land together.

## Costs

- **Time of a comparison of two types.** Against the whole route of P07, it is slower at rga4d and
  at cga4d, 32 bits, by ×1.12 to ×2.22. Evidence, Speed, gives the figures.
  - The typed comparison of P07 is as slow there. At rga4d, two odd values take 48 to 52 ns under
    P07 and under P16, and the whole route takes 17 to 35 ns.
  - So the cost likely lies in the typed reads that P07 already makes (75%), and not in the rule of
    this proposal. What makes those reads slow is unmeasured.
- **Compile time.** Each pair of types instantiates `=~` anew. The laws walk up to 169 pairs. Their
  compile and run took 13.7 s at rga3d and 23.7 to 25.7 s at cga5d, with no other load. The part
  that the pairs add is unmeasured.
- **Exact equality fails at build time.** A caller that compared typed values with `==` now gets the
  message of the poison. The suites of the library hold no such call, and they pass.
- **`$` of a typed value.** It still reaches the `$` of Nim for objects, and prints the raw storage
  of the value. The curator found this too. The typed forms of the other routines take it, and this
  proposal does not.

## Open decisions

None.

## Landing

- **P07, `part-scale`.** This proposal builds on P07, and so on P04 and P14 below it. It quotes
  `=~` of two multivectors and `m =~ s` as P07 writes them, and reads `scale` and `bases` of P07.
- **P15, `narrow-scale`.** P15 adds `rounding` and `boundZero` after `scale`, and changes
  `convertByBasis` and `grade`. This proposal quotes `==` and `=~` alone, so both apply together. A
  run by hand on 2026-12-17 applied this change to the library with P15 applied.
- **P99, `nimony-port`.** The port copies `==` of pin, and its `=~` of one type and of a scalar.
  Once this proposal lands, the copy keeps them until the port takes this change.

## Evidence

### Before and after

At rga4d, a point `p` of type `Multivector1` holds 3, 4 and 1 at `E1`, `E2` and `E4`. An odd value
`q` of type `MultivectorOdd` holds the same coefficients. Runs by hand on 2026-12-17:

- **Before, on P07.** `p =~ q` fails at build time with `Error: type mismatch`. `p == r` of two
  `Multivector1`, with 0.1 + 0.2 and 0.3 at `E1`, builds and prints `false`.
- **After, with this proposal.** `p =~ q` prints `true`. With 0.5 at `E423` of `q`, it prints
  `false`. `p == r` fails at build time: `Use approximate comparison, =~, or compare elements
  directly.`

### Laws

`laws.nim` walks each ordered pair of up to 13 types at each algebra: each k-vector, the even and
odd types, the scalars, the whole multivector, the type of no bases, and two irregular sets. Runs by
hand on 2026-12-17 pass at rga3d, rga4d, cga4d and cga5d, at 64 and at 32 bits.

- `m =~ n` equals the rule of P07 on both operands widened, and equals `n =~ m`.
- Each pair draws one of eight modes. A copy, a difference under the bound and a stray under it
  read equal. A difference over the bound, a stray over it, a NaN and an infinity read unequal. A
  mode that cannot apply to a pair falls back to a copy.
- `m =~ s` and `s =~ m` equal the rule of P07 on widened m and the scalar s.
- A finite multivector equals itself, and `==` of each pair fails at build time.
- A difference on the bound of its part counts as equal, and twice that does not.
- A type of grade 1 spelled as a range compares with `Multivector1`.

Each build counts 2 647 to 3 778 comparisons equal and 3 161 to 4 334 unequal. It compares 4 895 to
6 930 values with themselves, and draws each mode 362 times at least. Floors of 1 000, 2 000 and 200
hold these counts, so a guard cannot skip nearly every sample. The corpus does not cover subnormal
coefficients, coefficients near overflow, or -0 yet.

Three mutants of the change fail the laws. One drops the check of the bases of the left type alone.
One reads the bound as strict. One skips each part that holds no basis of the left type. A reviewer
wrote six more, and five fail. The sixth bounds each part by the scale of m alone. It changes a
verdict only where a difference lies within about the square of the tolerance of its bound.

### Speed

`timing.nim` compares 1 024 pairs of each case, and gives the median of 41 rounds. Each rule runs in
a wrapper behind the gcc attributes `noinline` and `noipa`. Two runs by hand on 2026-12-17, with no
other load, give each time under P16 over that of P07. They ran on a Xeon of family 6 model 167,
with Nim 2.4.0, gcc 13.3.0 and `-d:release`:

| Build          | Cross, whole    | Cross, narrow   | Same            | Scalar          |
| -------------- | --------------- | --------------- | --------------- | --------------- |
| rga4d, 64 bits | ×1.13 to ×1.14  | ×0.71 to ×0.73  | ×1.01 to ×1.02  | ×0.59 to ×0.60  |
| cga4d, 64 bits | ×0.65 to ×0.67  | ×1.09           | ×0.94 to ×0.95  | ×0.35 to ×0.37  |
| cga5d, 64 bits | ×0.89 to ×0.92  | ×0.62 to ×0.63  | ×1.02           | ×0.34 to ×0.36  |
| rga4d, 32 bits | ×1.99 to ×2.22  | ×0.70           | ×1.03           | ×0.49 to ×0.50  |
| cga4d, 32 bits | ×1.12 to ×1.14  | ×0.80           | ×0.98 to ×0.99  | ×0.35 to ×0.36  |
| cga5d, 32 bits | ×0.93           | ×0.69 to ×0.70  | ×1.02 to ×1.03  | ×0.32 to ×0.33  |

- **Cases.** Cross compares a point type with the odd type. P07 widens both to the whole type
  (whole), or the point to the odd type (narrow). Same compares two odd values. Scalar compares a
  point type with scalar zero.
- **Band.** A twin of each wrapper of P16 runs the same code. Of its 36 readings, 35 read ×0.96 to
  ×1.05 of P16. One, the same case at cga5d, 64 bits, read ×1.20.
- **Scalar.** It runs faster in each build, beyond the band.
- **Same.** It stays within the band of 35 readings.
- **Cross.** Against the whole route, it runs faster at cga4d, 64 bits, and at cga5d, and slower at
  rga4d and at cga4d, 32 bits. Against the narrow route, it runs faster in five builds of six.
- **Every run.** Each range spans both runs, and a single figure means both runs agree. The whole
  route at rga4d reads 34 to 35 ns at 64 bits and 17 to 19 ns at 32 bits. P16 reads 38 to 40 ns
  there at both widths.
