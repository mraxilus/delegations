# P16: Compare multivectors of any two types

**What it is.** `=~` takes two multivectors of any two basis-set types. It compares them over the
bases that either type holds, by the rule of P07, and a basis that one type lacks reads zero. `==`
takes any two types too, and stays poisoned. So exact equality of two typed values fails at build
time, and its message names `=~`.

**What it is for.** A caller compares a typed result with a value of another type, and widens
neither by hand. Each typed form that follows in step 6 holds a law against its whole form, and
that law compares two types. Exact `==` of two typed values no longer reaches the `==` of Nim for
objects, which compares computed floats exactly.

**What it costs.** Against the route of P07, which widens both operands to the whole type, a
comparison of two types takes ×0.54 to ×1.07 the time at 64 bits. At 32 bits it takes ×0.97 to
×2.24, and the slow end is rga4d alone. A comparison with a scalar takes ×0.25 to ×0.56 the time.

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
  Rejected: it copies each operand to the whole type, 16 coefficients at rga4d and 32 at cga5d. It
  also compares bases that neither type holds.
- **Compare the shared bases alone.** Rejected: a coefficient that one type alone holds would go
  unchecked. So a point would equal an odd value that holds a large stray beside it.
- **Poison `==` in a later proposal.** Rejected: the poison names `=~`, which works for each pair of
  types only from this proposal on. So both land together.

## Costs

- **Time of a comparison of two types.** Evidence, Speed, gives the figures. At rga4d, 32 bits, it
  is slower in four runs of four. Why is unmeasured. A likely cause is the check of `index` in each
  read of a type other than the whole one, which the route of P07 does not make.
- **Compile time.** Each pair of types instantiates `=~` anew. The laws walk up to 169 pairs, and
  their build at cga5d is unmeasured.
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
- **P99, `nimony-port`.** The port copies `==` and `=~` of pin for the whole multivector. Once this
  proposal lands, the copy keeps them until the port takes this change.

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
- `m =~ s` and `s =~ m` equal the rule of P07 on widened m and the scalar s.
- A finite multivector equals itself, and `==` of each pair fails at build time.
- A difference on the bound of its part counts as equal, and twice that does not.
- A type of grade 1 spelled as a range compares with `Multivector1`.
- Each build counts between 2 647 and 3 778 comparisons equal, and between 3 161 and 4 334 unequal.

Three mutants of the change fail the laws. They drop the check of the bases of the left type, read
the bound as strict, or skip each part that holds no basis of the left type.

### Speed

`timing.nim` compares 1 024 pairs of each case, and gives the median of 41 rounds. Each rule runs in
a wrapper behind the gcc attributes `noinline` and `noipa`. Two runs by hand on 2026-12-17, and two
more at rga4d, 32 bits, give each time under P16 over that of P07. They ran on a Xeon of family 6
model 167, with Nim 2.4.0, gcc 13.3.0 and `-d:release`:

| Build          | Cross           | Same            | Scalar          |
| -------------- | --------------- | --------------- | --------------- |
| rga4d, 64 bits | ×1.07           | ×0.99 to ×1.00  | ×0.56           |
| cga4d, 64 bits | ×0.54 to ×0.62  | ×1.03 to ×1.14  | ×0.38 to ×0.39  |
| cga5d, 64 bits | ×0.87 to ×0.99  | ×0.96 to ×1.01  | ×0.25 to ×0.26  |
| rga4d, 32 bits | ×1.24 to ×2.24  | ×0.99 to ×1.02  | ×0.49 to ×0.53  |
| cga4d, 32 bits | ×0.99 to ×1.01  | ×1.00 to ×1.03  | ×0.34 to ×0.35  |
| cga5d, 32 bits | ×0.97 to ×1.00  | ×1.01           | ×0.37 to ×0.43  |

- **Cases.** Cross compares a point type with the odd type, which P07 widens both of first. Same
  compares two odd values. Scalar compares a point type with scalar zero.
- **Band.** A twin of each wrapper of P16 runs the same code, and reads ×0.92 to ×1.09 of P16. So
  a ratio within that band shows no cost of the rule.
- **Scalar.** It runs faster in each build, beyond the band.
- **Same.** It stays within the band, but for one run at cga4d, 64 bits, which read ×1.14.
- **Cross.** It runs faster at cga4d, 64 bits, and slower at rga4d, 32 bits. Four runs there take
  about 38 ns under P16, against 17 to 31 ns under the route of P07.
