# Program that compares P15 under both compilers

This program prints one narrowing for each number that it takes. It builds over P15 for Nim 2, and
over P15 on the port. Two runs are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `narrow.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one and the
line `{.feature: "assumeSync".}` there.

Run it once for each number from 0 to 1 199. A sample that the library refuses ends its run with
exit code 1.

```nim
## Narrow one sample by number of its case, and print what type keeps; refused one stops program.
import std/[math, options, os, syncio]
import pga

{.feature: "assumeSync".}

var STATE = 88172645463325252'u64  ## Hold state of generator, from fixed seed.
proc next(state: var uint64): float =
  ## Draw number in [0, 1), by xorshift.
  state = state xor (state shl 13)
  state = state xor (state shr 7)
  state = state xor (state shl 17)
  float(state shr 11) / float(1'u64 shl 53)

proc sample(state: var uint64): Coefficient =
  ## Sample coefficient whose size spans many orders, and is special value now and then.
  let kind = int(next(state) * 40.0)
  let sign = if next(state) < 0.5: -1.0 else: 1.0
  if kind == 0: return Coefficient(Inf * sign)
  if kind == 1: return Coefficient(NaN)
  if kind < 14: return Coefficient(0.0)
  if kind < 22: return Coefficient(sign * pow(10.0, next(state) * 30.0 - 20.0))
  Coefficient(sign * next(state) * 4.0)

proc nudged(c: Coefficient; scale: float; state: var uint64): Coefficient =
  ## Move coefficient by about tolerance at scale.
  c + Coefficient((next(state) * 4.0 - 2.0) * float(TOLERANCE_ABS) * scale)

proc narrowed[A, B: static Bases](m: MultivectorOf[A]; like: MultivectorOf[B]) {.untyped.} =
  ## Narrow sample, and print what type holds; program stops where narrowing refuses it.
  let narrow = toMultivectorOf[A, B](m)
  var line = "kept"
  for b in B:
    let c = narrow[b]
    line.add " " & (if c != c: "nan" else: $cast[int64](float64(c)))
  echo line

proc tried[A: static Bases](like: MultivectorOf[A]; number: int) {.untyped.} =
  ## Draw sample of one type by number of case, and narrow it to type that number picks.
  var state = 88172645463325252'u64 + uint64(number) * 7919'u64
  for _ in 0..<9: discard next(state)
  var m = default(MultivectorOf[A])
  let
    grade = int(next(state) * float(DIMENSIONS + 1))
    size = (if number mod 3 == 0: 1.0 elif number mod 3 == 1: 1.0e6 else: 1.0e12)
    noise = (if number mod 5 < 2: 1.0e-13 elif number mod 5 < 4: 1.0e-10 else: 1.0e-15)
    as_special = number mod 11 == 0
  for b in A:
    let c = next(state) * 4.0 - 2.0
    if int(b.grade) == grade: m[b] = Coefficient(c * size)
    elif next(state) < 0.5: m[b] = Coefficient(c * size * noise)
  if as_special:
    for b in A:
      if next(state) < 0.2: m[b] = Coefficient(if next(state) < 0.5: Inf else: NaN)
  case number mod 7
  of 0: narrowed(m, default(Multivector1))
  of 1: narrowed(m, default(Multivector2))
  of 2: narrowed(m, default(MultivectorEven))
  of 3: narrowed(m, default(MultivectorOdd))
  of 4: narrowed(m, default(MultivectorScalars))
  of 5: narrowed(m, default(Multivector0))
  else: narrowed(m, default(Multivector))

var number = 0  ## Hold number of case, from command line.
for digit in paramStr(1): number = number * 10 + ord(digit) - ord('0')
case number mod 4
of 0: tried(default(Multivector), number div 4)
of 1: tried(default(MultivectorEven), number div 4)
of 2: tried(default(MultivectorOdd), number div 4)
else: tried(default(Multivector1), number div 4)
```
