# Program that compares P04 under both compilers

This program prints each operator and alias of one operand over each named type. It prints each
operator of two operands over each named type with a vector on its right, and each alias of two
operands over two pairs of types.

Its name is `typed.nim`. `proposals/21-nimony-port/regress.md`, How to run it, says how to write the
libraries, build this program over each and compare the outputs.

Each proposal above P04 runs this program too. So its last lines also name each helper that one of
them hides. `-d:pairs` adds every pair of named types.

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

proc show(name: string, m: Option[MultivectorScalars]) =
  ## Print value of form that can be absent, or `none`.
  if m.isSome: show(name, m.get)
  else: echo name & " none"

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
    show(name & " ∙", ∙m)
    show(name & " ∘", ∘m)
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
    show(name & " -", -m)
    show(name & " s+", 2.5 + m)
    show(name & " +s", m + 2.5)
    show(name & " s-", 2.5 - m)
    show(name & " -s", m - 2.5)
    show(name & " s*", 2.5 * m)
    show(name & " *s", m * 2.5)
    show(name & " s∧", 2.5 ∧ m)
    show(name & " ∧s", m ∧ 2.5)
    echo name & " =~ " & $(m =~ m) & " " & $(m =~ -m)
    show(name & " add", m.add(2.5))
    show(name & " attitude", m.attitude)
    show(name & " complementLeft", m.complementLeft)
    show(name & " complementRight", m.complementRight)
    show(name & " dualBulk", m.dualBulk)
    show(name & " dualWeight", m.dualWeight)
    show(name & " negate", m.negate)
    show(name & " norm", m.norm)
    show(name & " normalizeBulk", m.normalizeBulk)
    show(name & " normalizeWeight", m.normalizeWeight)
    show(name & " reverse", m.reverse)
    show(name & " reverseAnti", m.reverseAnti)
    show(name & " subtract", m.subtract(2.5))
    show(name & " unitize", m.unitize)
    when IS_RIGID:
      show(name & " ∩", ∩m)
      show(name & " ∪", ∪m)
      show(name & " bulk", m.bulk)
      show(name & " weight", m.weight)
      show(name & " normBulk", m.normBulk)
      show(name & " normWeight", m.normWeight)
      show(name & " support", m.support)
      show(name & " supportAnti", m.supportAnti)
    when IS_CONFORMAL:
      show(name & " ■", ■m)
      show(name & " □", □m)
      show(name & " |■²", `|■²`m)
      show(name & " |□²", `|□²`m)
      show(name & " |⊘²", `|⊘²`m)
      show(name & " |■", |■m)
      show(name & " |□", |□m)
      show(name & " |⊘", |⊘m)
      show(name & " ⊟", ⊟m)
      show(name & " ⊞", ⊞m)
      show(name & " ⊙", ⊙m)
      show(name & " ⊡", ⊡m)
      if m.toMultivector.grade.isSome:
        show(name & " ⊛", ⊛m)
        show(name & " partner", m.partner)
      show(name & " bulkFlat", m.bulkFlat)
      show(name & " bulkRound", m.bulkRound)
      show(name & " carrier", m.carrier)
      show(name & " carrierCo", m.carrierCo)
      show(name & " center", m.center)
      show(name & " container", m.container)
      show(name & " normBulkFlat", m.normBulkFlat)
      show(name & " normBulkRound", m.normBulkRound)
      show(name & " normRadius", m.normRadius)
      show(name & " normWeightFlat", m.normWeightFlat)
      show(name & " normWeightRound", m.normWeightRound)
      show(name & " weightFlat", m.weightFlat)
      show(name & " weightRound", m.weightRound)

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
    show(name & " +", m + n)
    show(name & " -", m - n)

template aliased(name: string; T, U: untyped) {.untyped.} =
  ## Print each alias of two operands, over sample of each type.
  block:
    var m = default(T)
    var n = default(U)
    m.fill(STATE)
    n.fill(STATE)
    show(name & " add", m.add(n))
    show(name & " contractBulk", m.contractBulk(n))
    show(name & " contractWeight", m.contractWeight(n))
    show(name & " dot", m.dot(n))
    show(name & " dotAnti", m.dotAnti(n))
    show(name & " expandBulk", m.expandBulk(n))
    show(name & " expandWeight", m.expandWeight(n))
    show(name & " projectCentral", m.projectCentral(n))
    show(name & " projectCentralAnti", m.projectCentralAnti(n))
    show(name & " projectOrthogonal", m.projectOrthogonal(n))
    show(name & " projectOrthogonalAnti", m.projectOrthogonalAnti(n))
    show(name & " subtract", m.subtract(n))
    show(name & " wedge", m.wedge(n))
    show(name & " wedgeAnti", m.wedgeAnti(n))
    show(name & " wedgeDot", m.wedgeDot(n))
    show(name & " wedgeDotAnti", m.wedgeDotAnti(n))

template right(name: string; T: untyped) {.untyped.} =
  ## Print operators of type with each named type on its right.
  binary(name & "x0", T, Multivector0)
  binary(name & "x1", T, Multivector1)
  binary(name & "x2", T, Multivector2)
  when DIMENSIONS >= 3: binary(name & "x3", T, Multivector3)
  when DIMENSIONS >= 4: binary(name & "x4", T, Multivector4)
  when DIMENSIONS >= 5: binary(name & "x5", T, Multivector5)
  when DIMENSIONS >= 6: binary(name & "x6", T, Multivector6)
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
when DIMENSIONS >= 6: each("6", Multivector6)
each("s", MultivectorScalars)
each("e", MultivectorEven)
each("o", MultivectorOdd)
each("a", Multivector)
aliased("1_2", Multivector1, Multivector2)
aliased("1_e", Multivector1, MultivectorEven)

# Name each helper that proposal above port hides, which importer must not see.
echo "hidden stored ", declared(stored)
echo "hidden reached ", declared(reached)
echo "hidden computeTerms ", declared(computeTerms)
echo "hidden elementOrigin ", declared(elementOrigin)
echo "hidden coefficientOr ", declared(coefficientOr)
echo "hidden widened ", declared(widened)
echo "hidden partnerContainer ", declared(partnerContainer)
echo "hidden partnerMeet ", declared(partnerMeet)
```
