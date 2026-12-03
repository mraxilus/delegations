## Hold names of geometric objects as aliases of basis-set types (`object-names`).
##   Evaluation compiles this against library with change applied, at each algebra its claim
##     names; exit code is verdict: every law below holds, or program stops on assertion.
##   Names stand at rga3d, rga4d, cga4d and cga5d, algebras of 2D and 3D space book uses. Each
##     name is alias of named basis-set type of library, so it adds no type: product of P04 that
##     reaches its bases is that object, and value is library's.
##   Laws: wedge of two points is line, and of three plane at rga4d; wedge of two round points is
##     dipole, of three circle, and of four sphere at cga5d. Each wedge equals library's on whole
##     multivectors. Product of two reflections lies in motor, and of one or three in flector,
##     so motor is odd at rga3d and even at rga4d; each holds 2ⁿ⁻¹ coefficients.
##   Prints name compiler gives type of wedge of two points, and of binding declared with object
##     name, since alias adds no type to print.
##   At compile time, holds that each name stands where guards of change declare it alone;
##     `Motor` and `Flector` stand at rigid algebras alone (D23).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, strformat, typetraits]

import pga


const  # Fix algebras each set of names stands at, as guards of change give them.
  HAS_NAMES_RIGID = IS_RIGID and DIMENSIONS in 3..4  ## Rigid names stand: rga3d and rga4d.
  HAS_NAMES_CONFORMAL = IS_CONFORMAL and DIMENSIONS in 4..5  ## Round names: cga4d and cga5d.

static:
  doAssert declared(Point) == HAS_NAMES_RIGID and declared(Motor) == HAS_NAMES_RIGID,
    &"`Point` and `Motor` must stand at rga3d and rga4d alone; got `{DIMENSIONS=}`, " &
    &"`{IS_CONFORMAL=}`."
  doAssert declared(Plane) == (HAS_NAMES_RIGID and DIMENSIONS == 4),
    &"`Plane` must stand at rga4d alone; got `{DIMENSIONS=}`, `{IS_CONFORMAL=}`."
  doAssert declared(PointRound) == HAS_NAMES_CONFORMAL,
    &"`PointRound` must stand at cga4d and cga5d alone; got `{DIMENSIONS=}`, `{IS_CONFORMAL=}`."
  doAssert declared(Sphere) == (HAS_NAMES_CONFORMAL and DIMENSIONS == 5),
    &"`Sphere` must stand at cga5d alone; got `{DIMENSIONS=}`, `{IS_CONFORMAL=}`."

const  # Fix samples each law checks, and seed that draws them.
  SAMPLES = 256  ## Seeded samples each law is checked on.
  SEED = 0  ## Seed of sample generator, so every run checks same samples.



#[ Laws ]#

func bases[B: static Bases](t: typedesc[MultivectorOf[B]]): Bases = B
  ## Get bases basis-set type holds.


proc sample[B: static Bases](t: typedesc[MultivectorOf[B]]): MultivectorOf[B] =
  ## Sample basis-set type with each coefficient uniform in [-1, 1], narrowed from multivector.
  var m: Multivector
  for basis in B: m[basis] = Coefficient(rand(-1.0..1.0))
  toMultivectorOf[bases(Multivector), B](m)


func holdParity(m: Multivector, is_even: bool) =
  ## Hold that widened multivector lies in grades of one parity alone.
  for basis in Basis:
    if (int(basis.grade) mod 2 == 0) != is_even:
      doAssert m[basis] == 0,
        &"Basis-set type of one parity must hold no basis of other; got `{m[basis]}` at `{basis}`."


func holdWithin(m: Multivector, b: Bases, what: string) =
  ## Hold that widened multivector holds no basis outside bases of named type.
  for basis in Basis:
    if basis notin b:
      doAssert m[basis] == 0, &"{what}; got `{m[basis]}` at `{basis}`."


when HAS_NAMES_RIGID:
  proc holdReflections(t: typedesc) =
    ## Hold that product of two reflections lies in motor, and of one or three in flector.
    ##   `t` is object each reflection is in: line at rga3d, plane at rga4d.
    for _ in 1..SAMPLES:
      let (a, b, c) = (sample(t).toMultivector, sample(t).toMultivector, sample(t).toMultivector)
      holdWithin(a, bases(Flector), "One reflection must lie in flector")
      holdWithin(a ⟇ b, bases(Motor), "Product of two reflections must lie in motor")
      holdWithin(a ⟇ b ⟇ c, bases(Flector), "Product of three reflections must lie in flector")


proc main(): int =
  ## Hold laws on seeded samples; print where they hold and name compiler prints, and exit zero.
  randomize(SEED)
  when HAS_NAMES_RIGID:
    const COEFFICIENTS = 1 shl (DIMENSIONS - 1)  ## Coefficients of one parity: half of 2ⁿ.
    doAssert sizeof(Motor) == COEFFICIENTS * sizeof(Coefficient),
      &"Motor must hold {COEFFICIENTS} coefficients; got `{sizeof(Motor)}` bytes."
    doAssert sizeof(Flector) == COEFFICIENTS * sizeof(Coefficient),
      &"Flector must hold {COEFFICIENTS} coefficients; got `{sizeof(Flector)}` bytes."
    for _ in 1..SAMPLES:
      let (p, q) = (sample(Point), sample(Point))
      doAssert (p ∧ q) is Line, "Point wedge point must be line."
      doAssert (p ∧ q).toMultivector =~ (p.toMultivector ∧ q.toMultivector),
        &"Line must equal library's wedge; got `{(p ∧ q).toMultivector}`."
      when DIMENSIONS == 4:
        let r = sample(Point)
        doAssert (p ∧ q ∧ r) is Plane, "Wedge of three points must be plane."
        doAssert (p ∧ q ∧ r).toMultivector =~
            (p.toMultivector ∧ q.toMultivector ∧ r.toMultivector),
          &"Plane must equal library's wedge; got `{(p ∧ q ∧ r).toMultivector}`."
      holdParity(sample(Motor).toMultivector, is_even = DIMENSIONS mod 2 == 0)
      holdParity(sample(Flector).toMultivector, is_even = DIMENSIONS mod 2 == 1)
    when DIMENSIONS == 3: holdReflections(Line)
    else: holdReflections(Plane)
    let
      (p, q) = (sample(Point), sample(Point))
      line: Line = p ∧ q
    echo &"object-names: laws hold at {DIMENSIONS}D rigid; type of point wedge point prints as ",
      name(typeof(p ∧ q)), ", and binding declared as line prints as ", name(typeof(line))
  elif HAS_NAMES_CONFORMAL:
    for _ in 1..SAMPLES:
      let (a, b, c) = (sample(PointRound), sample(PointRound), sample(PointRound))
      doAssert (a ∧ b) is Dipole, "Round point wedge round point must be dipole."
      doAssert (a ∧ b ∧ c) is Circle, "Wedge of three round points must be circle."
      doAssert (a ∧ b).toMultivector =~ (a.toMultivector ∧ b.toMultivector),
        &"Dipole must equal library's wedge; got `{(a ∧ b).toMultivector}`."
      doAssert (a ∧ b ∧ c).toMultivector =~
          (a.toMultivector ∧ b.toMultivector ∧ c.toMultivector),
        &"Circle must equal library's wedge; got `{(a ∧ b ∧ c).toMultivector}`."
      when DIMENSIONS == 5:
        let d = sample(PointRound)
        doAssert (a ∧ b ∧ c ∧ d) is Sphere, "Wedge of four round points must be sphere."
        doAssert (a ∧ b ∧ c ∧ d).toMultivector =~
            (a.toMultivector ∧ b.toMultivector ∧ c.toMultivector ∧ d.toMultivector),
          &"Sphere must equal library's wedge; got `{(a ∧ b ∧ c ∧ d).toMultivector}`."
    let
      (a, b) = (sample(PointRound), sample(PointRound))
      dipole: Dipole = a ∧ b
    echo &"object-names: laws hold at {DIMENSIONS}D conformal; type of round point wedge ",
      "round point prints as ", name(typeof(a ∧ b)), ", and binding declared as dipole prints ",
      "as ", name(typeof(dipole))
  else:
    echo "object-names: no name stands at this algebra"
  0


when isMainModule:
  quit main()
