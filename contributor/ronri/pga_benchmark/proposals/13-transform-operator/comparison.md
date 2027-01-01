# Program that compares P13 under both compilers

This program prints `⟇⟇~∘` and `transform` over 16 pairs of types. It builds over P13 for Nim 2, and
over P13 on the port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `motor.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one there.

```nim
## Print transform of each named type by each other one: size, then raw bits.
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

template pair(name: string; T, U: untyped) {.untyped.} =
  ## Print transform of sample of one type by sample of other one, by symbol and by alias.
  block:
    var m = default(T)
    var n = default(U)
    m.fill(STATE)
    n.fill(STATE)
    show(name, m ⟇⟇~∘ n)
    show(name & " transform", transform(m, n))

pair("one by even", Multivector1, MultivectorEven)
pair("one by odd", Multivector1, MultivectorOdd)
pair("two by even", Multivector2, MultivectorEven)
pair("two by odd", Multivector2, MultivectorOdd)
pair("even by even", MultivectorEven, MultivectorEven)
pair("odd by odd", MultivectorOdd, MultivectorOdd)
pair("one by one", Multivector1, Multivector1)
pair("two by two", Multivector2, Multivector2)
pair("scalars by even", MultivectorScalars, MultivectorEven)
pair("whole by even", Multivector, MultivectorEven)
pair("whole by odd", Multivector, MultivectorOdd)
pair("whole by whole", Multivector, Multivector)
pair("one by whole", Multivector1, Multivector)
pair("even by whole", MultivectorEven, Multivector)
pair("zero by one", Multivector0, Multivector1)
pair("one by zero", Multivector1, Multivector0)
```
