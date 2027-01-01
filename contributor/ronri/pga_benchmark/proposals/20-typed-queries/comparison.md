# Program that compares P20 under both compilers

This program prints the text, the antigrade and `isMixed` of each named type. It builds over P20 for
Nim 2, and over P20 on the port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `text.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one and the
line `{.feature: "assumeSync".}` there.

```nim
## Print text of samples of each named type, its antigrade, and whether it mixes grades.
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

proc each[B: static Bases](name: string, like: MultivectorOf[B]) {.untyped.} =
  ## Print text and antigrade of samples of one type.
  for round in 0..<60:
    var m = default(MultivectorOf[B])
    for b in B:
      var c = Coefficient(0.0)
      if round mod 3 == 0 or next(STATE) < 0.4:
        c = Coefficient(float(int(next(STATE) * 64.0)) / 8.0 - 4.0)
      m[b] = c
    let g = m.gradeAnti
    echo name, " ", $m, " | ", (if g.isNone: "none" else: $int(g.get)), " ", m.isMixed

each("whole", default(Multivector))
each("scalars", default(MultivectorScalars))
each("even", default(MultivectorEven))
each("odd", default(MultivectorOdd))
each("zero", default(Multivector0))
each("one", default(Multivector1))
each("two", default(Multivector2))
```
