# Program that compares P07 under both compilers

This program prints `=~` and `grade` near their bounds. It builds over P07 for Nim 2, and over P07
on the port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `near.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one and the
line `{.feature: "assumeSync".}` there.

```nim
## Print comparison and grade of samples near their bounds, at each named type, special values too.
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
  ## Print verdicts over samples of one type.
  var line = name
  for round in 0..<400:
    var m, n = default(MultivectorOf[B])
    var largest = 1.0
    let as_plain = round mod 2 == 0
    for b in B:
      var c = sample(STATE)
      if as_plain and not (abs(float(c)) < 1.0e12): c = Coefficient(1.0)
      if round mod 4 == 1 and int(next(STATE) * 3.0) > 0: c = Coefficient(0.0)
      m[b] = c
      if abs(float(c)) > largest: largest = abs(float(c))
    for b in B:
      n[b] = m[b]
      if next(STATE) < 0.3:
        let scale = if next(STATE) < 0.5: largest else: 1.0
        n[b] = nudged(m[b], scale, STATE)
    let s = if next(STATE) < 0.5: Coefficient(0.0) else: sample(STATE)
    let g = m.grade
    line.add " "
    line.add (if m =~ n: "1" else: "0")
    line.add (if m =~ s: "1" else: "0")
    line.add (if s =~ m: "1" else: "0")
    line.add (if g.isNone: "n" else: $int(g.get))
    var small = m
    for b in B: small[b] = Coefficient(1.0e-15) * m[b]
    let h = small.grade
    line.add (if h.isNone: "n" else: $int(h.get))
  echo line

each("whole", default(Multivector))
each("scalars", default(MultivectorScalars))
each("even", default(MultivectorEven))
each("odd", default(MultivectorOdd))
each("zero", default(Multivector0))
each("one", default(Multivector1))
each("two", default(Multivector2))
```
