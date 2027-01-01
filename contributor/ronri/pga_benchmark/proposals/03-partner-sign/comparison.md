# Program that compares P03 under both compilers

This program prints the partner of each grade. It builds over P03 for Nim 2, and over P03 on the
port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `partners.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one there.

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
```
