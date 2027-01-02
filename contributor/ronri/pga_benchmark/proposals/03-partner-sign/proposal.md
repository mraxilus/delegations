# P03: Fold the sign of the partner into its first table

**What it is.** The partner `⊛` folds its sign into the first of its two generated tables, so it
scales nothing. It reads the grade of its operand only for a check under assertions. Its typed
form reads the same two tables.

**What it is for.** The partner of the conformal algebras runs as two generated tables, with no
scale and no zero fill. An operand of mixed grade stops with a message that shows it, and a type
of one grade does no scan in any build.

**What it costs.** Under assertions, the whole partner and the typed partner of several grades
scan the grade of the operand. Without assertions, an operand of mixed grade gets a value that
means nothing.

## Problem

The partner of the conformal algebra is the same object with its squared radius of opposite sign:
(−1)^(grade(𝐦) + 1) (𝐦☆)⊡ ∨ 𝐦⊟. At pin, `⊛` reads the grade of its operand at run time, through
`m.grade.get`. It then scales the container by that sign, and meets the scaled container with
the carrier. The scan reads every coefficient, the scale writes every coefficient, and each
product fills its result with zeros first. An operand of mixed grade stops on
``Can't obtain a value from a `none` ``, which does not name the grade.

P04, `basis-set-forms`, gives the partner a typed form for each basis-set type. That form keeps
the same chain and reads `.get` too. So a caller that does not import `std/options` cannot build a
typed partner.

## Idea

- **First table.** `CAYLEY_PARTNER_CONTAINER` is the container of the weight dual, read with 𝐦 as
  both operands. The sign (−1)^(grade(𝐦) + 1) rides the left read alone, by the grade of each
  term. A private constructor, `constructSignPartner`, builds that map of the sign. The signed
  container binds before the second map, since the compiler stops at cga6d with
  `VM problem: stack frame too large` where one chain holds both maps.
- **Second table.** `CAYLEY_PARTNER_MEET` is 𝐦 ∨ 𝐧⊟, the meet of its first operand with the
  carrier of its second. The carrier folds in, so the product reads only the coefficients that
  the carrier reaches. It takes two thirds of the multiplies of `∨`.
- **Operator.** `⊛` holds `partnerContainer(m)` in the variable `container`, declared `noinit`,
  and returns `partnerMeet(container, m)`. Both steps are private, through a new `as_private`
  argument of the Cayley2D overload of `defineOperator`, false by default. `⊛` takes `inline` and
  `noinit`, as each generated operator does, so its result takes no zero fill.
- **Check.** Under `when compileOption("assertions"):`, `⊛` stops where `m.isMixed`, with the
  message ``Partner requires multivector of single grade; got `𝐦`.``, as the Architect ruled
  (D4 a). `isMixed` reads `std/options` in `pga/multivectors.nim`, so `pga/operators.nim` no
  longer imports it, and a caller needs no import either.
- **Typed form.** The typed `⊛` reads the same two tables, through typed forms of the two steps.
  The templates `defineProductTyped` and `defineProductUnaryTyped` take `as_private`, so those
  forms stay private as the whole steps do. The type of the typed partner holds the bases that the
  two tables reach in turn. A type of one grade cannot hold a mixed value, so its partner compiles
  no scan. A type of several grades checks under assertions, as the whole form does. The type
  selects the form at build time, and no test of a value at run time does.

The container is quadratic in its operand, so a sign on both reads would square away. On one
read, the sign is exact when every term of the operand has the same grade.

## Alternatives

| Option | Why it lost |
|--------|-------------|
| Sign on both reads of the container | Squares away, since the container is quadratic |
| Sign on the right read of the second step | Exact and as cheap; one of the two must carry it |
| Scan of grade, unrolled at build | What the dense form does; still a branch for each coefficient |
| No check of grade | A mixed operand gets a value that means nothing in every build |
| Return of `Option[Multivector]` | Scans in every build, so the Architect rejected it (D4 a) |
| Check at types of one grade too | A type of one grade holds no mixed value, so it finds nothing |
| Message without the operand | The message must show the value that failed (IV.4) |
| `partnerMeet(partnerContainer(m), m)` | Zero-fills one intermediate at cga5d |

## Costs

- **Scan under assertions.** The whole partner and the typed partner of several grades read each
  coefficient once more, for the check. That adds about 18 ns to the 78 ns of the partner
  without the check at cga5d, and about 11 ns to 26 ns at cga4d (Evidence). A build under
  `-d:danger` drops the check, and then an operand of mixed grade gets a value that means nothing.
- **Count of the message.** The message prints the operand, so the partner calls `$` on the path
  where the check fails. A count of the emitted C folds each callee, so the count of `⊛` holds that
  `$` under assertions, although it runs only on a stop. At cga5d, `⊛` counts 1,751 checks,
  1,962 calls and 100,179 lines of C, and `$` gives 1,648 checks, 1,664 calls and 98,223 lines of
  those.
- **Two calls.** The chain still calls two functions. Its first step writes into a multivector
  declared `noinit`, since the compiler zero-fills the result of a call that is the operand of a
  second call. The plain composition `partnerMeet(partnerContainer(m), m)` zero-fills one
  intermediate in its C at cga5d, so `⊛` keeps the variable.
- **Private typed steps.** Each of the two templates writes the signature of its form twice, under
  `when as_private:`, since Nim puts the export marker in the signature.
- **No table of three operands.** The partner is cubic, so no one table of two operands holds it.
  One table of three operands would hold it (#921D56 c). On a whole operand it spends more
  multiplies than the two tables. On an operand of one grade it saves 1 multiply at most, and at
  grades 2 and 3 of cga5d it spends 13 to 28 more. That table expands both steps into one cubic
  sum, merges equal terms and drops the terms that cancel. It computes each product of a pair
  once, as P13 does (Evidence):

  | Operand        | Multiplies, two tables | Multiplies, one table |
  |----------------|------------------------|-----------------------|
  | cga3d, whole   | 36                     | 40 to 45              |
  | cga4d, whole   | 108                    | 144 to 183            |
  | cga5d, whole   | 324                    | 554 to 749            |
  | cga5d, grade 0 | 0                      | 0                     |
  | cga5d, grade 1 | 13                     | 13                    |
  | cga5d, grade 2 | 34                     | 47 to 62              |
  | cga5d, grade 3 | 34                     | 55 to 62              |
  | cga5d, grade 4 | 13                     | 12 to 13              |
  | cga5d, grade 5 | 1                      | 0                     |

  The two tables already compute each product of a pair once, and the second table reads it for
  each coefficient of the carrier. One table loses that reuse, and at cga5d its sum holds 957
  cubic terms. The range comes from three ways to split each cubic term into a pair and one
  factor. P13 keeps the order of fewer operations, which is the low end.

  A split chosen for each term can spend less than the low end, but no probe counted it, and no
  probe counted adds. Each row of one grade counts a typed form, which reads the two tables over
  the bases of that grade alone. The C of the suite holds the typed forms of grades 1 and 2, at 13
  and 34 multiplies. The count gives the other grades.
- **Products of zero.** The whole partner multiplies each pair of coefficients that its tables
  name, but an operand with a partner has one grade. So at cga5d, 229 of its 324 multiplies read a
  factor that is zero on each operand of one grade. A typed form of one grade spends 0 to 34 of
  them, by the table above. So a typed operand is expected to run faster, but no bench timed it.

## Open decisions

None. The Architect ruled on
[the list of decisions (#921)](https://github.com/mraxilus/delegations/issues/921) that the
partner checks its grade under assertions alone (D4 a). On
[this proposal (#1261)](https://github.com/mraxilus/delegations/pull/1261), the Architect ruled
that `partnerContainer` and `partnerMeet` stay private (#1261D1 a), since no caller reads either
step alone.

## Landing

- **Order.** P14, `typed-sums`, P04, `basis-set-forms`, P12, `cayley-cells`, P01,
  `cayley-derivation`, and P08, `compound-tables`, land first, in the order that P08 gives. This
  proposal reads `applyMap` of P01. It quotes `CAYLEY_CONTAINER`, the call of `⊡`, the two typed
  templates and the typed partner as P08 leaves them, and the test of the typed partner of P08's
  suite.
- **P12, `cayley-cells`.** It holds each cell of a table in place, and lands first (#1385D1 a).
  So `constructSignPartner` builds each cell of its map with `toBasesSigned` of P12.
- **P21, `nimony-port`.** `change_nimony.md` holds this proposal as edits to the port, above P08.
  There both steps are operators that the umbrella hides, and one constructor folds the sign.
- **Change `partner-guard`.** It quotes the same two lines of `⊛`, for a message on mixed grade.
  It is void once this proposal lands. If it lands first, this proposal quotes its lines, and so
  puts its own check in place of that assert.
- **Change `doc-comments`.** It adds a line on single grade to the doc of `partner` in `pga.nim`.
  Its clause on the grade read at run time is stale once this proposal lands. So whichever of the
  two lands second rewrites that line as
  `Requires single-grade multivector; assertions stop on mixed grade, which has no partner.`
- **Change `doc-comments-2`.** It adds to the doc of `grade` that `⊛` calls it per object. Once
  this proposal lands, `⊛` calls it under assertions alone. So whichever of the two lands second
  writes that clause as `` `⊛` calls it under assertions, at types of several grades``.
- **Change `imports-narrow`.** It names each symbol that `pga/operators.nim` imports. Whichever of
  the two lands second writes the merged import of P08, and adds both new tables to its conformal
  import of `cayleys`, as below. On 2026-12-12, under Nim 2.4.0, that import builds with P14, P04,
  P12, P01, P08 and this proposal at library commit `7ef9f4d`. The suites pass at rga4d and cga5d,
  and `laws.nim` passes at cga5d with and without assertions. No run checks that import at the other
  algebras.

```nim
when IS_CONFORMAL:
  from ./cayleys {.all.} import
    CAYLEY_CARRIER, CAYLEY_CARRIER_CO, CAYLEY_CENTER, CAYLEY_CONTAINER,
    CAYLEY_PARTNER_CONTAINER, CAYLEY_PARTNER_MEET, CAYLEYS_NORM_SQUARED_RADIUS
```

## Evidence

A claim runs the walk of P12 at cga3d to cga6d on the stack of this proposal. So each slot past the
count of `CAYLEY_PARTNER_CONTAINER` and `CAYLEY_PARTNER_MEET` holds the default term.

At cga5d the 324 multiplies of the partner are the bound of its chain: 162 for each folded table.
At pin the partner takes 518.

The count of one table of three operands is a probe outside the suites, on 2026-12-10, at commit
`802988393`, with Nim 2.4.0. It applied this proposal on its stack and emitted the C of the suite
at cga3d, cga4d and cga5d. It then read the terms of both steps from that C, and expanded them
into one cubic sum. On one operand of each grade from 1 to 4 at cga5d, the read chain gives the
value of `⊛` exactly. Its cubic sum gives that value within 10⁻¹⁴.

The cost of the check is a pair of builds of this proposal, with the check and without it, on one
machine. The bench of the project timed both, 41 runs in turn for each take, on 2026-12-08, on a
Xeon at 2.10GHz, with Nim 2.4.0, at commit `034a84a40`:

- At cga5d the check multiplies the time of the partner by 1.23 and by 1.24, in two takes.
- At cga4d it multiplies that time by 1.42, in both takes.
- In the same runs, the container and the cocarrier stay within 0.98 to 1.00, so the machine did
  not move.
- Under `-d:danger` the two builds give one binary, and they time within 0.3%.

The bench inlines the partner into the loop of its measurand. So a call that does not inline can
pay another cost, and no figure here measures that call.

With the check, the partner takes ×0.52 of the cycles of pin at cga5d and ×0.38 at cga4d, in the
evaluation of 2027-01-01, on a Xeon of family 6 model 167. At cga4d it runs at 3.58 GHz where pin
runs at 3.88, so its wall time there is ×0.41 of that of pin. Three evaluations under Nim 2.4.0, on
a Xeon of model 207, read ×0.45 to ×0.47 and ×0.39 to ×0.43.

At cga5d, the place of the code in the binary makes that difference, and not its work. The machine
code of the timed loop, and of the `grade` that it calls, is the same under Nim 2.4.0 and 2.4.4. Yet
a build under each reads ×0.45 and ×0.57 in the same runs. The processor does not make it either. An
evaluation under Nim 2.4.4 on the model 207, which the record does not keep, read ×0.56 on
2026-12-24.

The same objects, linked behind 0 to 4 080 bytes more, show it at ten places. This proposal runs the
partner in 71 or 82 ns, and pin in 145 or 158 ns, as the place in its 64 bytes gives. So the partner
takes ×0.45, ×0.49, ×0.52 or ×0.57 of pin, and the gain holds at each place. Each time is the median
of 21 runs by hand on 2026-12-25, on that model 167.

Two calls at cga5d show the change before and after. Before is this proposal at commit
`8cadea0eb` of `main`, on its stack there of P14, P04, P01 and P08. After is this proposal on its
stack here, which adds P12:

- `⊛point`, where `point: Multivector1` and the caller imports no `std/options`. Before, the build
  stops on `undeclared field: 'get'`. After, it builds, and its type is `Multivector1`.
- `⊛(𝟏 + 𝐞₄)`, an operand of mixed grade. Before, it returns `𝟏 + 𝐞₄ + 𝐞₅ + 𝐞₄₅`, a value that
  means nothing. After, it stops on
  ``Partner requires multivector of single grade; got `𝟏 + 𝐞₄`.``
