# Program that compares P10 under both compilers

This program prints each function of a homogeneous scalar. It builds over P10 for Nim 2, and over
P10 on the port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `pairs.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one there.

Its lines differ in their last places, since Nimony has its own `sin`, `cos` and `exp`.

```nim
## Print each function of homogeneous scalar over grid and samples, as raw bits.
import std/[math, options, syncio]
import pga

proc bits(c: Coefficient): string = (if c != c: "nan" else: $cast[int64](float64(c) + 0.0))
  ## Spell coefficient as its raw bits, where both zeros read alike.
proc text(m: MultivectorScalars): string = bits(m[Basis.scalar]) & "," & bits(m[Basis.scalarAnti])
  ## Spell both parts of homogeneous scalar, or `none` where it is absent.
proc text(m: Option[MultivectorScalars]): string = (if m.isNone: "none" else: text(m.get))
  ## Spell both parts of homogeneous scalar, or `none` where it is absent.

proc next(state: var uint64): float =
  ## Draw number in [0, 1), by xorshift.
  state = state xor (state shl 13)
  state = state xor (state shr 7)
  state = state xor (state shl 17)
  float(state shr 11) / float(1'u64 shl 53)

proc show(s, t: float) =
  ## Print each function of pair of parts.
  let m = initMultivectorScalars(Coefficient(s), Coefficient(t))
  echo "pair ", text(m)
  for n in [0, 1, 2, 5]: echo "power ", n, " ", text(power(m, n)), " ", text(powerAnti(m, n))
  echo "inverse ", text(inverse(m)), " ", text(inverseAnti(m))
  echo "sqrt ", text(sqrt(m)), " ", text(sqrtAnti(m))
  echo "sqrtInverse ", text(sqrtInverse(m)), " ", text(sqrtInverseAnti(m))
  echo "exp ", text(exp(m)), " ", text(expAnti(m))
  echo "sin ", text(sin(m)), " ", text(sinAnti(m))
  echo "cos ", text(cos(m)), " ", text(cosAnti(m))
  echo "tan ", text(tan(m)), " ", text(tanAnti(m))
  echo "sinh ", text(sinh(m)), " ", text(sinhAnti(m))
  echo "cosh ", text(cosh(m)), " ", text(coshAnti(m))
  echo "tanh ", text(tanh(m)), " ", text(tanhAnti(m))
  let n = initMultivectorScalars(Coefficient(t - 0.5), Coefficient(s + 0.25))
  echo "div ", text(m / n)
  let p = default(Multivector1)
  var q = p
  q[Basis.E1] = Coefficient(s)
  let r = q / n
  echo "div typed ", r.isNone, " ", (if r.isNone: "" else: bits(r.get.toMultivector[Basis.E1]))
  when IS_CONFORMAL:
    var whole = default(Multivector)
    whole[Basis.E1] = Coefficient(s)
    whole[Basis.vectorLast] = Coefficient(t)
    whole[Basis.vectorLast.pred] = Coefficient(0.75)
    echo "radius ", text(|⊘whole), " ", text(whole.normRadius)

echo "squares ", bits(SQUARES_WEDGE_DOT.base), " ", bits(SQUARES_WEDGE_DOT.anti)
let grid = [0.0, 1.0, -1.0, 0.25, -0.75, 1.0e-8, 3.0, -12.5, 0.7853981633974483, 40.0]
for s in grid:
  for t in grid: show(s, t)
var state = 88172645463325252'u64  ## Hold state of generator, from fixed seed.
for _ in 0..<300:
  let s = next(state) * 8.0 - 4.0
  show(s, next(state) * 8.0 - 4.0)
```
