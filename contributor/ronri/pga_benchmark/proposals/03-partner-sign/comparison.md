# Program that compares P03 under both compilers

This program prints the partner of each grade.

Its name is `partners.nim`. `proposals/21-nimony-port/regress.md`, How to run it, says how to write
the libraries, build this program over each and compare the outputs.

With `-d:mixed`, it then takes the partner of two grades, which stops it with exit code 1.

```nim
## Print partner of each grade, whole and typed.
import std/syncio
import pga

proc bits(c: Coefficient): string = $cast[int64](float64(c) + 0.0)
  ## Spell coefficient as its raw bits, where both zeros read alike.

proc show[B: static Bases](name: string, m: MultivectorOf[B]) =
  ## Print size of value, then each coefficient as whole multivector holds it.
  var line = name & " " & $sizeof(m)
  let whole = m.toMultivector
  for b in Basis: line.add " " & bits(whole[b])
  echo line

proc next(state: var uint64): Coefficient =
  ## Draw coefficient in [−2, 2), by xorshift.
  state = state xor (state shl 13)
  state = state xor (state shr 7)
  state = state xor (state shl 17)
  Coefficient(float(state shr 11) / float(1'u64 shl 53) * 4.0 - 2.0)

proc fill[B: static Bases](m: var MultivectorOf[B]; state: var uint64) =
  ## Draw coefficient for each basis that type holds.
  for b in B: m[b] = next(state)

var STATE = 88172645463325252'u64  ## Hold state of generator, from fixed seed.

when IS_CONFORMAL:
  template each(name: string; T: untyped) {.untyped.} =
    ## Print partner of 20 samples of type: typed, whole and by alias.
    block:
      for _ in 0..<20:
        var m = default(T)
        m.fill(STATE)
        show(name & " typed", ⊛m)
        show(name & " whole", ⊛(m.toMultivector))
        show(name & " alias", partner(m))
  each("zero", Multivector0)
  each("one", Multivector1)
  each("two", Multivector2)
  when DIMENSIONS >= 3: each("three", Multivector3)
  when DIMENSIONS >= 4: each("four", Multivector4)
  when DIMENSIONS >= 5: each("five", Multivector5)
  when DIMENSIONS >= 6: each("six", Multivector6)
  var g = default(MultivectorEven)
  for b in Basis:
    if int(b.grade) == 2: g[b] = next(STATE)
  show("even", ⊛g)
  when defined(mixed): echo ⊛(1.0.e1 + 1.0.e12)  # Two grades have no one partner, so this stops.
```
