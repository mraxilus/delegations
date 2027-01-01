# Program that compares P04 under both compilers

This program prints each operator and alias over each named type. It builds over P04 for Nim 2, and
over P04 on the port. Two lines are equal where the library gives the same bits.

It stands here as Markdown for the reason that `regress.md` of P21 gives. To run it, save the fence
below as `typed.nim`. Then build it under each compiler, with `-d:pga.dimensions` and
`-d:pga.is_conformal` of each algebra. Nim 2 knows no `{.untyped.}`, so leave out each one there.

Each proposal above P04 runs this program too. `-d:pairs` adds every pair of named types.

```nim
## Print each operator over each named type, and each pair of them: bytes of result, then raw bits.
import std/[options, syncio]
import pga

proc bits(c: Coefficient): string = $cast[int64](float64(c) + 0.0)
  ## Spell coefficient as its raw bits, where both zeros read alike.

proc show[B: static Bases](name: string, m: MultivectorOf[B]) =
  ## Print size of value, then each coefficient as whole multivector holds it.
  var line = name & " " & $sizeof(m)
  let whole = m.toMultivector
  for b in Basis: line.add " " & bits(whole[b])
  echo line

var STATE = 88172645463325252'u64  ## Hold state of generator, from fixed seed.

proc next(state: var uint64): Coefficient =
  ## Draw coefficient in [−2, 2), by xorshift.
  state = state xor (state shl 13)
  state = state xor (state shr 7)
  state = state xor (state shl 17)
  Coefficient(float(state shr 11) / float(1'u64 shl 53) * 4.0 - 2.0)

proc fill[B: static Bases](m: var MultivectorOf[B]; state: var uint64) =
  ## Draw coefficient for each basis that type holds.
  for b in B: m[b] = next(state)

template unary(name: string; T: untyped) {.untyped.} =
  ## Print each operator of one operand, over sample of type.
  block:
    var m = default(T)
    m.fill(STATE)
    show(name & " bulk", ∙m)
    show(name & " weight", ∘m)
    show(name & " /", /m)
    show(name & " \\", \m)
    show(name & " ~", ~m)
    show(name & " ~∘", ~∘m)
    show(name & " ★", ★m)
    show(name & " ☆", ☆m)
    show(name & " ⊖", ⊖m)
    show(name & " |∙²", `|∙²`m)
    show(name & " |∘²", `|∘²`m)
    show(name & " |∙", |∙m)
    show(name & " |∘", |∘m)
    show(name & " |", |m)
    show(name & " ^∙", ^∙m)
    show(name & " ^∘", ^∘m)
    show(name & " ^", ^m)
    show(name & " s*", 2.5 * m)
    show(name & " *s", m * 2.5)
    show(name & " s∧", 2.5 ∧ m)
    show(name & " attitude", m.attitude)
    show(name & " reverse", m.reverse)
    show(name & " norm", m.norm)
    show(name & " unitize", m.unitize)
    when IS_RIGID:
      show(name & " ∩", ∩m)
      show(name & " ∪", ∪m)
      show(name & " support", m.support)
      show(name & " supportAnti", m.supportAnti)
    when IS_CONFORMAL:
      show(name & " ■", ■m)
      show(name & " □", □m)
      show(name & " |■²", `|■²`m)
      show(name & " |□²", `|□²`m)
      show(name & " |⊘²", `|⊘²`m)
      show(name & " ⊟", ⊟m)
      show(name & " ⊞", ⊞m)
      show(name & " ⊙", ⊙m)
      show(name & " ⊡", ⊡m)
      if m.toMultivector.grade.isSome: show(name & " ⊛", ⊛m)
      show(name & " center", m.center)

template binary(name: string; T, U: untyped) {.untyped.} =
  ## Print each operator of two operands, over sample of each type.
  block:
    var m = default(T)
    var n = default(U)
    m.fill(STATE)
    n.fill(STATE)
    show(name & " ∧", m ∧ n)
    show(name & " ∨", m ∨ n)
    show(name & " ∙", m ∙ n)
    show(name & " ∘", m ∘ n)
    show(name & " ⟑", m ⟑ n)
    show(name & " ⟇", m ⟇ n)
    show(name & " ∧★", m ∧★ n)
    show(name & " ∧☆", m ∧☆ n)
    show(name & " ∨★", m ∨★ n)
    show(name & " ∨☆", m ∨☆ n)

template aliased(name: string; T, U: untyped) {.untyped.} =
  ## Print each alias of two operands, over sample of each type.
  block:
    var m = default(T)
    var n = default(U)
    m.fill(STATE)
    n.fill(STATE)
    show(name & " wedgeDot", m.wedgeDot(n))
    show(name & " projectCentral", m.projectCentral(n))
    show(name & " projectOrthogonalAnti", m.projectOrthogonalAnti(n))

template right(name: string; T: untyped) {.untyped.} =
  ## Print operators of type with each named type on its right.
  binary(name & "x0", T, Multivector0)
  binary(name & "x1", T, Multivector1)
  binary(name & "x2", T, Multivector2)
  when DIMENSIONS >= 3: binary(name & "x3", T, Multivector3)
  when DIMENSIONS >= 4: binary(name & "x4", T, Multivector4)
  when DIMENSIONS >= 5: binary(name & "x5", T, Multivector5)
  binary(name & "xs", T, MultivectorScalars)
  binary(name & "xe", T, MultivectorEven)
  binary(name & "xo", T, MultivectorOdd)
  binary(name & "xa", T, Multivector)

template each(name: string; T: untyped) {.untyped.} =
  ## Print each operator over type, alone and with others.
  unary(name, T)
  when defined(pairs): right(name, T)
  else: binary(name & "x1", T, Multivector1)

each("0", Multivector0)
each("1", Multivector1)
each("2", Multivector2)
when DIMENSIONS >= 3: each("3", Multivector3)
when DIMENSIONS >= 4: each("4", Multivector4)
when DIMENSIONS >= 5: each("5", Multivector5)
each("s", MultivectorScalars)
each("e", MultivectorEven)
each("o", MultivectorOdd)
each("a", Multivector)
aliased("1_2", Multivector1, Multivector2)
aliased("1_e", Multivector1, MultivectorEven)
```
