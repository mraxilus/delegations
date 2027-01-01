# Program that compares P11 under both compilers

This program prints `unitize` of single and mixed grades. It builds over P11 for Nim 2, and over P11
on the port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `unit.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one and the
line `{.feature: "assumeSync".}` there.

```nim
## Print unitized samples of each named type: single and mixed grades, and special values.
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

proc power(exponent: float): float =
  ## Get exact power of two near ten to exponent, so sample is one number in both compilers.
  result = 1.0
  let factor = if exponent < 0.0: 0.5 else: 2.0
  for _ in 0 ..< int(abs(exponent) * 3.3): result = result * factor

proc sample(state: var uint64): Coefficient =
  ## Sample coefficient whose size spans many orders, and is special value now and then.
  let kind = int(next(state) * 40.0)
  let sign = if next(state) < 0.5: -1.0 else: 1.0
  if kind == 0: return Coefficient(Inf * sign)
  if kind == 1: return Coefficient(NaN)
  if kind < 14: return Coefficient(0.0)
  if kind < 22: return Coefficient(sign * power(next(state) * 30.0 - 20.0))
  Coefficient(sign * next(state) * 4.0)

proc bits(c: Coefficient): string = (if c != c: "nan" else: $cast[int64](float64(c) + 0.0))
  ## Spell coefficient as its raw bits, where both zeros read alike.

proc each[B: static Bases](name: string, like: MultivectorOf[B]) {.untyped.} =
  ## Print unitized samples of one type: single grades, mixed ones, and weights near bound.
  for round in 0..<300:
    var m = default(MultivectorOf[B])
    let grade = int(next(STATE) * 7.0)
    let shrink = power(-next(STATE) * 12.0)
    for b in B:
      if round mod 3 != 0 and int(b.grade) != grade mod (DIMENSIONS + 1): continue
      var c = sample(STATE)
      if round mod 10 != 9 and not (abs(float(c)) < 1.0e12): c = Coefficient(1.0)
      m[b] = c
      for digit in $b:
        if digit == ($Basis.origin)[1]: m[b] = Coefficient(float(c) * shrink)
    let u = ^m
    var line = name
    for b in B: line.add " " & bits(u[b])
    echo line

each("whole", default(Multivector))
each("scalars", default(MultivectorScalars))
each("even", default(MultivectorEven))
each("odd", default(MultivectorOdd))
each("zero", default(Multivector0))
each("one", default(Multivector1))
each("two", default(Multivector2))
```
