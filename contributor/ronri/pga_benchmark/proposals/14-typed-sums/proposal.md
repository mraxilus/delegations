# P14: Add and subtract any basis-set types

**What it is.** `+` and `-` take two multivectors of any basis-set types, or a scalar beside a
multivector of any type, and negation takes any type. Two operands of one type keep that type.
Two types give the exact union of their bases, as the named type with exactly those bases where
one exists. Each body writes one line for each basis, as `result[E1] = m[E1] + n[E1]`, so no set
and no index is read at run time.

**What it is for.** At pin, `+` takes two operands of one type, and `-` and each sum with a
scalar take whole multivectors alone. So a caller widens a vector and a bivector to add them, and
widens a line to negate it. On the JS backend, `+` of whole multivectors also copies its set of
bases at each call.

**What it costs.** A sum of two types can take a type that no alias names, as a scalar and a
vector at rga4d take a type of 5 bases. The library exports `zeroNamed`, which names each result
type. Under Nim 2, a whole sum at rga3d that nothing inlines takes 7.5 ns, against 4.6 at pin. With
32-bit floats it takes 7.6 ns, against 2.4. In the bench, negation at cga5d takes ×1.16 of the time
at pin.

## Problem

At pin the library declares `+` for two operands of one basis-set type, and `-` for `Multivector`
alone. Each sum and difference with a scalar takes a `Multivector` alone too. A product of P04
returns the exact bases that it reaches, so its results are often of two types. To add a vector
and a bivector, a caller converts each to `Multivector` first. Then it narrows the sum back.

The body of `+` at pin loops over every basis, and tests the set of the type for each one. On the
JS backend, each call of `+` on whole multivectors also copies that set through `nimCopy`.
pga_visualiser traced to this `+` the growth of the copies of its lattice at `3d9696e`. It counted
356 725 copies over 9 frames there, against 340 767 at `295bafc`.

## Idea

- **Result type.** One type keeps itself. Two types give the exact union of their bases, as each
  product of P04 returns the bases that it reaches. The Architect ruled the exact union on
  2026-11-17, in place of the named type with the fewest bases that holds both.
- **Names.** `zeroNamed[R]()` gives the zero of the named type whose bases are `R`. Where no named
  type has them, it gives `MultivectorOf[R]`, with `R` built again in the order of the bases. Nim
  compares two static sets as each is written, so equal sets then give one type.
- **Bodies.** `combineByBasis` writes one line for each basis of the union. A basis that one operand
  lacks reads as zero, so its line copies the other operand or negates it. `negateByBasis` writes
  each negation the same way. Each index is a number in the code, so the compiler works out its
  place at build time. The Architect ruled this form on 2026-12-31, on
  [the sums of this proposal (#2222)](https://github.com/mraxilus/delegations/issues/2222).
- **Index checks.** The lines stand between `{.push boundChecks: off.}` and `{.pop.}`, since the
  build has checked each index. Nim 2.4.4 keeps such a check on the JS backend. With it, a whole
  difference at cga5d takes 1 154 ns on a page, against 641 without it and 751 at pin (Evidence).
- **Signatures.** `+` and `-` of two operands take `MultivectorOf[A]` and `MultivectorOf[B]`, and
  negation takes `MultivectorOf[B]`. Each sum and difference with a scalar takes
  `MultivectorOf[B]`, and reads the scalar as a value of the type of the scalar basis alone. So
  each routine here takes every instance of `MultivectorOf`, as the rule that a routine is
  correct for each value of each type that it takes asks (IV.8).
- **Tests.** The tests stand in a new suite `Arithmetic` of the library. They hold the type, the
  bases and each coefficient of each sum and difference, on 512 samples. One test holds that two
  operands give one type in either order.

The edits start from
[the patch of D3](https://github.com/mraxilus/delegations/pull/702#issuecomment-6611854105) of
pga_visualiser, as it applies to pin through `git am`. They take the exact union in place of its
named type with the fewest bases, and drop the index checks. They also add the sums with a scalar.
At rga4d, `Multivector1 + Multivector2` returns `MultivectorOf[{E1, E2, E3, E4, E41, ..., E12}]`, of
10 bases. `MultivectorOf[{E1}] + Multivector1` returns `Multivector1`.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| Named type with the fewest bases that holds both | The Architect ruled the exact union |
| Loop over the set, as at pin | It reads the set at run time, and copies it on JS |
| One loop for each run of consecutive bases | Inlined, even types take ×1.7 to ×2.5 of pin |
| Each value in a `let`, then each write | Faster alone under Nim 2, equal under Nimony |
| One array literal | For whole multivectors on a page it takes ×1.8 to ×2.1 of the lines |
| No sum of two types | A caller widens both operands, then narrows the result |
| Sums with a scalar for `Multivector` alone | Each routine takes every instance (IV.8) |

## Costs

- **Unnamed results.** A sum of two types takes the union of their bases, which no alias may
  name. So a scalar and a vector at rga4d add to a type of 5 coefficients, and a compiler message
  prints that type with its bases.
- **Export.** `pga/multivectors.nim` exports `zeroNamed`, since the patch of D1 reads its result
  types through it.
- **Build.** In the evaluation, `import pga` at cga5d peaks at 215.9 MiB, against 215.7 MiB at pin.
  At cga6d it takes 9.05 s against 8.69 s, a median ratio of ×1.03.
- **A sum that nothing inlines, under Nim 2.** Of 36 operations timed alone, 11 are slower than at
  pin. They are the three of whole multivectors in the first three rows, and two more sums. Each
  figure is a median of 7 runs by hand on 2026-12-31, on the Xeon of model 167. A range spans the
  sum, the difference and the negation:

  | Alone, in ns | Bits | Pin | This change | Each value in a `let` |
  |--------------|-----:|----:|------------:|----------------------:|
  | whole, rga3d | 64 | 3.7 to 4.6 | 7.3 to 7.5 | 3.7 to 4.5 |
  | whole, rga3d | 32 | 2.2 to 2.4 | 7.0 to 7.6 | 2.2 to 2.4 |
  | whole, rga4d | 32 | 4.3 to 4.6 | 8.4 to 8.5 | 3.8 to 4.8 |
  | `MultivectorEven` `+`, rga3d | 32 | 6.5 | 12.1 | 12.4 |
  | `Multivector1` `+`, rga4d | 32 | 6.5 | 13.1 | 13.1 |

  - **Whole multivectors.** Nim passes a pointer to a result of more than 24 bytes, and that memory
    can overlap an operand for all that gcc knows. At pin the body is a loop, so gcc tests for the
    overlap as it runs, then adds two numbers at once, or four at 32 bits. It makes no such test for
    the lines, and adds one at a time. With each value in a `let`, the overlap does not matter. Then
    gcc adds two or four again. Under Nimony no such pointer exists, since it returns a multivector
    by value, and both forms are equal.
  - **The two sums of 16 bytes.** Nim returns them by value, and gcc adds four numbers at once. So
    the cause is another one. It is likely a load of 16 bytes from two stores of 8, which a
    processor does not forward (not measured).
  - **Inlined,** one of 36 is slower: a whole sum at rga3d at 32 bits, 1.16 ns against 1.07.
- **Negation at cga5d.** gcc reads all 16 pairs of a whole multivector before it writes one, and
  keeps the mask of the sign too. SSE2 has 16 registers, so one pair goes through the stack. Where
  the result goes to a fixed array, as in the bench, that costs ×1.16. Where it goes to a `seq`, the
  negation of pin passes through the stack, and one line for each basis drops that copy. There this
  change takes 6.9 ns against 9.1.
- **Overloads.** `+` and `-` of two whole multivectors, and each sum with a scalar, become
  instances of the generic forms.

## Open decisions

None. The Architect ruled the exact union of two types (D53 b) and the export of `zeroNamed`
(D54 a), on [the list of decisions (#921)](https://github.com/mraxilus/delegations/issues/921).

## Landing

- **P04, `basis-set-forms`.** It edits the type of `pga/multivectors.nim`, and this proposal edits
  its arithmetic. The code of the patch of D1, which P04 takes (D51 b), reads `zeroNamed`. So P04
  builds on this proposal.
- **P01, P10 and P11.** They edit `tests/suites.nim` elsewhere. This proposal adds its suite after
  the last suite of pin, which no other edit quotes.
- **Change `code-reordering-drop`.** It drops the pragma `codeReordering` from
  `pga/multivectors.nim`. This proposal places each routine after each routine that it reads, so
  either order holds.
- **P21, `nimony-port`.** The port takes these sums, with the same types and the same numbers. A
  plugin gives the type of a sum there, so the five routines that find the named type of a set go,
  `zeroNamed` among them.
- **This project.** `copies.nim` builds for Node through the field `backend` of a program claim.
  `copies.nim` of P17 and `laws.nim` of P18 mirror its counter, so a fix to one reaches each.

## Evidence

`laws.nim` holds each sum, difference and negation of every pair of named types, at each of the
nine algebras. It also holds each sum and difference of a scalar and each named type. It reads
each coefficient against the coefficients of the operands, and each type against the rule. Where
a named type has exactly the bases of a result, the result must take that type. A copy whose sum
takes the named type with the fewest bases that holds both fails it at rga4d.

The suites of the change run at 64 and at 32 bits. The reference of a scalar sum rounds the scalar
to `Coefficient`, as the library does, so each comparison stays exact at both widths. A reference
in float64 fails at 32 bits, at each algebra.

No law holds a result that is also an operand, as `a = a + n`, since none could fail. Nim 2.4.4
writes such a result into a temporary, and then copies it. So a copy whose body clears the result
before it reads the operands passed such a law, in debug, in release and under `-d:danger`.

`copies.nim` counts each `nimCopy` call that an operation adds to the assignment of its result,
on Node. With the change, no operation adds one at rga3d, rga4d, cga4d and cga5d. There it holds
136, 171, 171 and 210 operations. At pin it fails at each of those algebras on `Multivector +`,
one copy for each call, and on no other operation.

Its evaluation of 2027-01-01, on a Xeon of family 6 model 167, moves three functions at each of
four algebras: `+`, `-` and negation of whole multivectors. At rga4d each one takes 16 lines of C,
against 26 to 30 at pin. These are the ratios of their times to pin, then those of each other
measurand, whose code stays as it is:

| Algebra | `+` | `-` | Negation | Other measurands |
|---------|----:|----:|---------:|-----------------:|
| rga3d | ×1.00 | ×1.00 | ×1.00 | ×0.97 to ×1.01 |
| rga4d | ×1.01 | ×1.00 | ×1.01 | ×0.96 to ×1.01 |
| cga4d | ×1.00 | ×1.00 | ×1.01 | ×0.94 to ×1.06 |
| cga5d | ×1.00 | ×1.01 | ×1.16 | ×0.97 to ×1.04 |

The bench adds whole multivectors alone, from fixed arrays to a fixed array. So it shows neither the
gain on narrow types nor the copy through the stack that a `seq` costs at pin.

`timing.nim` times each operation in two settings, on the C and on the JS backend. *Inlined* is a
loop of a caller over a `seq`. *Alone* is a call through a volatile pointer, so the compiler sees
neither the caller nor its memory. These are runs by hand on 2026-12-31, at pin `681633c`, on the
Xeon of model 167. Each figure is the median of 7 runs, in ns for one sum:

| Sum in C, 64 bits | Pin | One loop for each run | One line for each basis |
|-------------------|----:|----------------------:|------------------------:|
| whole, rga4d, inlined | 5.4 | 6.4 | 5.5 |
| whole, cga5d, inlined | 11.3 | 11.4 | 10.8 |
| `MultivectorEven`, rga4d, inlined | 13.5 | 22.9 | 3.5 |
| `MultivectorEven`, cga5d, inlined | 26.1 | 65.3 | 5.5 |
| `Multivector1`, rga4d, inlined | 6.1 | 6.0 | 1.1 |
| whole, rga4d, alone | 19.9 | 20.0 | 12.7 |
| whole, cga5d, alone | 21.9 | 22.3 | 17.0 |
| `MultivectorEven`, rga4d, alone | 13.2 | 42.4 | 7.5 |

The loop asks three times at each step for the place of a basis in a narrow type. It reads that
place in a table, which Nim puts in the C file of the library. So gcc cannot work it out where a
caller inlines the sum.

On a page, the same program gives these times in ns for one sum. They are medians of 7 runs by hand
on 2027-01-01, in Chromium 159, over 16 384 objects, since the clock of a page is coarse:

| Sum on a page | Pin | One loop for each run | One line for each basis |
|---------------|----:|----------------------:|------------------------:|
| whole, rga4d | 983 | 629 | 555 |
| whole, cga5d | 1 440 | 696 | 629 |
| `MultivectorEven`, rga4d | 165 | 153 | 67 |
| `MultivectorEven`, cga5d | 665 | 629 | 580 |

An array literal takes 1 147 and 1 227 ns for the two whole sums. Each whole sum makes a new array,
and that likely takes most of its time (not measured). In Node held to one core, where the collector
of garbage costs less, a whole sum at rga4d takes 862 ns at pin and 241 with this change.

**Under Nimony 6.0.0** the lines and the `let`s give the same machine code, under `-d:danger` and
under `-d:release`. Both forms were built on the port of P21 on 2026-12-31, at rga3d and rga4d, for
three types. Under `-d:danger`, a whole sum at rga4d takes 4.6 ns inlined and 6.0 alone, as medians
of 7 runs. On a page in Chromium 159, where Nimony writes the WebAssembly itself, it takes 28 ns,
and the loop that the port had before it took this change 41.
