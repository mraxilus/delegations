# Program that compares P16 under both compilers

This program prints `=~` of two types near its bounds. It builds over P16 for Nim 2, and over P16 on
the port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `two.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one and the
line `{.feature: "assumeSync".}` there.

```nim
## Print comparison of samples of two types near their bounds, in both orders, special values too.
import std/[math, options, syncio]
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

proc pair[A, B: static Bases](
  name: string; like: MultivectorOf[A]; other: MultivectorOf[B]
) {.untyped.} =
  ## Print verdicts of comparison over samples of two types, where second is first near its bounds.
  var line = name
  for round in 0..<300:
    var m = default(MultivectorOf[A])
    var n = default(MultivectorOf[B])
    var largest = 1.0
    for b in A:
      var c = sample(STATE)
      if round mod 2 == 0 and not (abs(float(c)) < 1.0e12): c = Coefficient(1.0)
      if not (b in B) and next(STATE) < 0.7:
        c = Coefficient((next(STATE) * 4.0 - 2.0) * float(TOLERANCE_ABS))
      m[b] = c
      if abs(float(c)) > largest: largest = abs(float(c))
    for b in B:
      var c = Coefficient(0.0)
      if b in A: c = m[b]
      if next(STATE) < 0.15:
        let scale = if next(STATE) < 0.5: largest else: 1.0
        c = nudged(c, scale, STATE)
      n[b] = c
    line.add " "
    line.add (if m =~ n: "1" else: "0")
    line.add (if n =~ m: "1" else: "0")
    line.add (if m =~ Coefficient(0.0): "1" else: "0")
  echo line

pair("whole even", default(Multivector), default(MultivectorEven))
pair("even odd", default(MultivectorEven), default(MultivectorOdd))
pair("one odd", default(Multivector1), default(MultivectorOdd))
pair("two even", default(Multivector2), default(MultivectorEven))
pair("scalars zero", default(MultivectorScalars), default(Multivector0))
pair("one two", default(Multivector1), default(Multivector2))
pair("even even", default(MultivectorEven), default(MultivectorEven))
pair("whole whole", default(Multivector), default(Multivector))
```
