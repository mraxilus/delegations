# Program that compares P20 under both compilers

This program prints the text, the antigrade and `isMixed` of each named type.

Its name is `text.nim`. `proposals/21-nimony-port/regress.md`, How to run it, says how to write the
libraries, build this program over each and compare the outputs.

```nim
## Print text of samples of each named type, its antigrade, and whether it mixes grades.
import std/[options, syncio]
import pga

{.feature: "assumeSync".}

var STATE = 88172645463325252'u64  ## Hold state of generator, from fixed seed.
proc next(state: var uint64): float =
  ## Draw number in [0, 1), by xorshift.
  state = state xor (state shl 13)
  state = state xor (state shr 7)
  state = state xor (state shl 17)
  float(state shr 11) / float(1'u64 shl 53)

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
when DIMENSIONS >= 3: each("three", default(Multivector3))
when DIMENSIONS >= 4: each("four", default(Multivector4))
when DIMENSIONS >= 5: each("five", default(Multivector5))
when DIMENSIONS >= 6: each("six", default(Multivector6))
```
