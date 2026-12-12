## Hold names of geometric objects as aliases of basis-set types (`object-names`).
##   Evaluation compiles this against library with change applied, at each algebra its claim
##     names. Exit code is verdict: every law below holds, or program stops on assertion.
##   Object names stand at rga3d, rga4d, cga4d and cga5d, algebras of 2D and 3D space book uses.
##     Each name is alias of named basis-set type of library, so it adds no type. Product of P04
##     that reaches its bases is that object, and value is library's.
##   Laws: wedge of two points is line, and of three plane at rga4d. Wedge of two round points is
##     dipole, of three circle, and of four sphere at cga5d. Each wedge equals library's on whole
##     multivectors.
##   Parity laws, at all nine: `MultivectorEvenAnti` holds bases of even antigrade, n less
##     grade. `MultivectorOddAnti` holds those of odd. Each is alias of grade type of same bases.
##     Product of two of odd antigrade is of even antigrade, as type and as value.
##   Motion laws, at all four: `Motor` is `MultivectorEvenAnti` and `Flector` is
##     `MultivectorOddAnti`. So each names one parity at every dimension. Product of two
##     reflections lies in motor, and of one or three in flector. Reflection is in line at rga3d,
##     plane at rga4d, circle at cga4d and sphere at cga5d. Each type holds 2ⁿ⁻¹ coefficients.
##   At cga5d, bases of each operator of chapter 5 of book lie in type its text names:
##     - rigid motor, translation, circle rotation and dilation in motor;
##     - rigid flector and sphere in flector.
##   Flat laws, at cga4d and cga5d:
##     - round point wedge e₅ is flat point (e₄ at cga4d);
##     - round point wedge flat point is flat line;
##     - at cga5d round point wedge flat line is flat plane;
##     - flat line meets flat plane at flat point, or two flat lines meet at it at cga4d.
##     Each flat name holds bases of its object, spelled in runs as P04 spells its sets.
##       Nim matches static set by form its literal folds to, and literal list keeps its form.
##       So `{E41, E42, E43}` is no type product returns.
##   Prints name compiler gives type of wedge of two points, and of binding declared with object
##     name. It prints that name, since alias adds no type to print.
##   At compile time, holds that each name stands where guards of change declare it alone.
##     Claim runs it at all nine algebras, five where no object name stands. So each guard is
##     held both ways.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, strformat, typetraits]

import pga


const  # Fix algebras each set of names stands at, as guards of change give them.
  HAS_NAMES_RIGID = IS_RIGID and DIMENSIONS in 3..4  ## Guard rigid names: rga3d and rga4d.
  HAS_NAMES_CONFORMAL = IS_CONFORMAL and DIMENSIONS in 4..5  ## Guard round names: cga4d and cga5d.
  HAS_MOTORS = HAS_NAMES_RIGID or HAS_NAMES_CONFORMAL  ## Guard motor and flector: all four.

static:
  doAssert declared(MultivectorEvenAnti) and declared(MultivectorOddAnti),
    &"`MultivectorEvenAnti` and `MultivectorOddAnti` must stand at each algebra; got " &
    &"`{DIMENSIONS=}`, `{IS_CONFORMAL=}`."
  doAssert declared(Point) == HAS_NAMES_RIGID,
    &"`Point` must stand at rga3d and rga4d alone; got `{DIMENSIONS=}`, `{IS_CONFORMAL=}`."
  doAssert declared(Motor) == HAS_MOTORS and declared(Flector) == HAS_MOTORS,
    &"`Motor` and `Flector` must stand at rga3d, rga4d, cga4d and cga5d alone; got " &
    &"`{DIMENSIONS=}`, `{IS_CONFORMAL=}`."
  doAssert declared(Plane) == (HAS_NAMES_RIGID and DIMENSIONS == 4),
    &"`Plane` must stand at rga4d alone; got `{DIMENSIONS=}`, `{IS_CONFORMAL=}`."
  doAssert declared(PointRound) == HAS_NAMES_CONFORMAL,
    &"`PointRound` must stand at cga4d and cga5d alone; got `{DIMENSIONS=}`, `{IS_CONFORMAL=}`."
  doAssert declared(PointFlat) == HAS_NAMES_CONFORMAL and
      declared(LineFlat) == HAS_NAMES_CONFORMAL,
    &"`PointFlat` and `LineFlat` must stand at cga4d and cga5d alone; got `{DIMENSIONS=}`, " &
    &"`{IS_CONFORMAL=}`."
  doAssert declared(PlaneFlat) == (HAS_NAMES_CONFORMAL and DIMENSIONS == 5),
    &"`PlaneFlat` must stand at cga5d alone; got `{DIMENSIONS=}`, `{IS_CONFORMAL=}`."
  doAssert declared(Sphere) == (HAS_NAMES_CONFORMAL and DIMENSIONS == 5),
    &"`Sphere` must stand at cga5d alone; got `{DIMENSIONS=}`, `{IS_CONFORMAL=}`."

const  # Fix samples each law checks, and seed that draws them.
  SAMPLES = 256  ## Count seeded samples each law is checked on.
  SEED = 0  ## Fix seed of sample generator, so every run checks same samples.



#[ Laws ]#

func bases[B: static Bases](t: typedesc[MultivectorOf[B]]): Bases = B
  ## Get bases basis-set type holds.


proc sample[B: static Bases](t: typedesc[MultivectorOf[B]]): MultivectorOf[B] =
  ## Sample basis-set type with each coefficient uniform in [-1, 1], narrowed from multivector.
  var m: Multivector
  for basis in B: m[basis] = Coefficient(rand(-1.0..1.0))
  toMultivectorOf[bases(Multivector), B](m)


func isEvenAnti(basis: Basis): bool =
  ## Tell whether antigrade of basis, n less its grade, is even.
  (DIMENSIONS - int(basis.grade)) mod 2 == 0


func basesParityAnti(is_even: bool): Bases =
  ## Collect each basis whose antigrade has parity asked.
  for basis in Basis:
    if basis.isEvenAnti == is_even: result.incl basis


func holdParityAnti(m: Multivector, is_even: bool) =
  ## Hold that widened multivector lies in antigrades of one parity alone.
  for basis in Basis:
    if basis.isEvenAnti != is_even:
      doAssert m[basis] == 0,
        &"Type of one antigrade parity must hold no basis of other; got `{m[basis]}` at `{basis}`."


proc holdParityNames() =
  ## Hold that each parity named by antigrade holds its bases, as alias of grade type.
  ##   Hold too that product of two of odd antigrade is of even antigrade, and of three of odd.
  doAssert bases(MultivectorEvenAnti) == basesParityAnti(is_even = true),
    &"`MultivectorEvenAnti` must hold bases of even antigrade; got `{bases(MultivectorEvenAnti)}`."
  doAssert bases(MultivectorOddAnti) == basesParityAnti(is_even = false),
    &"`MultivectorOddAnti` must hold bases of odd antigrade; got `{bases(MultivectorOddAnti)}`."
  when DIMENSIONS mod 2 == 0:
    doAssert MultivectorEvenAnti is MultivectorEven and MultivectorOddAnti is MultivectorOdd,
      "At even n, each antigrade parity must be alias of grade type of same parity."
  else:
    doAssert MultivectorEvenAnti is MultivectorOdd and MultivectorOddAnti is MultivectorEven,
      "At odd n, each antigrade parity must be alias of grade type of other parity."
  for _ in 1..SAMPLES:
    let (a, b, c) =
      (sample(MultivectorOddAnti), sample(MultivectorOddAnti), sample(MultivectorOddAnti))
    doAssert (a ⟇ b) is MultivectorEvenAnti,
      "Product of two of odd antigrade must be type of even antigrade."
    doAssert (a ⟇ b ⟇ c) is MultivectorOddAnti,
      "Product of three of odd antigrade must be type of odd antigrade."
    doAssert (a ⟇ b).toMultivector =~ (a.toMultivector ⟇ b.toMultivector),
      &"Product of two of odd antigrade must equal library's; got `{(a ⟇ b).toMultivector}`."


func holdWithin(m: Multivector, b: Bases, what: string) =
  ## Hold that widened multivector holds no basis outside bases of named type.
  for basis in Basis:
    if basis notin b:
      doAssert m[basis] == 0, &"{what}; got `{m[basis]}` at `{basis}`."


when HAS_MOTORS:
  proc holdMotors(T: typedesc) =
    ## Hold size and parity of motor and flector.
    ##   Hold too that product of two reflections lies in motor, and of one or three in flector.
    ##   `T` is object each reflection is in: line at rga3d, plane at rga4d, circle at cga4d,
    ##     sphere at cga5d. Motor holds even antigrades at each, as book gives it.
    doAssert Motor is MultivectorEvenAnti and Flector is MultivectorOddAnti,
      "Motor must be type of even antigrade, and flector of odd, at every dimension."
    const coefficients = 1 shl (DIMENSIONS - 1)  #  Count coefficients of one parity: half of 2ⁿ.
    doAssert sizeof(Motor) == coefficients * sizeof(Coefficient),
      &"Motor must hold {coefficients} coefficients; got `{sizeof(Motor)}` bytes."
    doAssert sizeof(Flector) == coefficients * sizeof(Coefficient),
      &"Flector must hold {coefficients} coefficients; got `{sizeof(Flector)}` bytes."
    for _ in 1..SAMPLES:
      holdParityAnti(sample(Motor).toMultivector, is_even = true)
      holdParityAnti(sample(Flector).toMultivector, is_even = false)
      let (a, b, c) = (sample(T).toMultivector, sample(T).toMultivector, sample(T).toMultivector)
      holdWithin(a, bases(Flector), "One reflection must lie in flector")
      holdWithin(a ⟇ b, bases(Motor), "Product of two reflections must lie in motor")
      holdWithin(a ⟇ b ⟇ c, bases(Flector), "Product of three reflections must lie in flector")


when HAS_NAMES_CONFORMAL and DIMENSIONS == 5:
  func holdOperatorsOfBook() =
    ## Hold that bases of each operator of chapter 5 of book lie in type its text names.
    ##   Text calls general motor 16 components of even antigrade. It calls dilation operator
    ##     motor, and sphere flector. Rigid motor and flector are rigid ones times e₅.
    const
      rigid_motor = {Basis.E415, Basis.E425, Basis.E435, Basis.E12345, Basis.E235, Basis.E315,
        Basis.E125, Basis.E5}  #  Quote Equation 5.1.
      rigid_flector = {Basis.E15, Basis.E25, Basis.E35, Basis.E45, Basis.E4235, Basis.E4315,
        Basis.E4125, Basis.E3215}  #  Quote Equation 5.2.
      translation = {Basis.E235, Basis.E315, Basis.E125, Basis.E12345}  #  Quote Equation 5.4.
      rotation = bases(Circle) + {Basis.E12345}  #  Quote Equations 5.8 to 5.10: circle and 𝟙.
      dilation = {Basis.E235, Basis.E315, Basis.E125, Basis.E321, Basis.E12345}
        #  Quote Equation 5.19.
    for (name, b) in [("rigid motor", rigid_motor), ("translation", translation),
        ("circle rotation", rotation), ("dilation", dilation)]:
      doAssert b <= bases(Motor), &"Bases of {name} must lie in motor; got `{b - bases(Motor)}`."
    for (name, b) in [("rigid flector", rigid_flector), ("sphere", bases(Sphere))]:
      doAssert b <= bases(Flector),
        &"Bases of {name} must lie in flector; got `{b - bases(Flector)}`."


proc main(): int =
  ## Hold laws on seeded samples; print where they hold and name compiler prints, and exit zero.
  randomize(SEED)
  holdParityNames()
  when HAS_NAMES_RIGID:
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
    when DIMENSIONS == 3: holdMotors(Line)
    else: holdMotors(Plane)
    let
      (p, q) = (sample(Point), sample(Point))
      line: Line = p ∧ q
    echo &"object-names: laws hold at {DIMENSIONS}D rigid; type of point wedge point prints as ",
      name(typeof(p ∧ q)), ", and binding declared as line prints as ", name(typeof(line))
  elif HAS_NAMES_CONFORMAL:
    when DIMENSIONS == 5:
      holdMotors(Sphere)
      holdOperatorsOfBook()
    else:
      holdMotors(Circle)
    when DIMENSIONS == 5:
      doAssert bases(PointFlat) == {Basis.E15, Basis.E25, Basis.E35, Basis.E45},
        &"Flat point must hold e₁₅ e₂₅ e₃₅ e₄₅; got `{bases(PointFlat)}`."
      doAssert bases(LineFlat) ==
          {Basis.E415, Basis.E425, Basis.E435, Basis.E235, Basis.E315, Basis.E125},
        &"Flat line must hold e₄₁₅ e₄₂₅ e₄₃₅ e₂₃₅ e₃₁₅ e₁₂₅; got `{bases(LineFlat)}`."
      doAssert bases(PlaneFlat) == {Basis.E4235, Basis.E4315, Basis.E4125, Basis.E3215},
        &"Flat plane must hold e₄₂₃₅ e₄₃₁₅ e₄₁₂₅ e₃₂₁₅; got `{bases(PlaneFlat)}`."
    else:
      doAssert bases(PointFlat) == {Basis.E41, Basis.E42, Basis.E43},
        &"Flat point must hold e₄₁ e₄₂ e₄₃; got `{bases(PointFlat)}`."
      doAssert bases(LineFlat) == {Basis.E423, Basis.E431, Basis.E412},
        &"Flat line must hold e₄₂₃ e₄₃₁ e₄₁₂; got `{bases(LineFlat)}`."
    for _ in 1..SAMPLES:
      let (a, b, c) = (sample(PointRound), sample(PointRound), sample(PointRound))
      when DIMENSIONS == 5:
        let e = sample(MultivectorOf[{Basis.E5}])  # e₅, which each flat object holds
      else:
        let e = sample(MultivectorOf[{Basis.E4}])  # e₄, which each flat object holds at cga4d
      let (p, l) = (sample(PointFlat), sample(LineFlat))
      doAssert (a ∧ e) is PointFlat, "Round point wedge e₅, or e₄ at cga4d, must be flat point."
      doAssert (a ∧ p) is LineFlat, "Round point wedge flat point must be flat line."
      doAssert (a ∧ b ∧ e) is LineFlat,
        "Two round points wedge e₅, or e₄ at cga4d, must be flat line."
      doAssert (a ∧ e).toMultivector =~ (a.toMultivector ∧ e.toMultivector),
        &"Flat point must equal library's wedge; got `{(a ∧ e).toMultivector}`."
      doAssert (a ∧ p).toMultivector =~ (a.toMultivector ∧ p.toMultivector),
        &"Flat line must equal library's wedge; got `{(a ∧ p).toMultivector}`."
      when DIMENSIONS == 5:
        let g = sample(PlaneFlat)
        doAssert (a ∧ l) is PlaneFlat, "Round point wedge flat line must be flat plane."
        doAssert (a ∧ b ∧ c ∧ e) is PlaneFlat, "Three round points wedge e₅ must be flat plane."
        doAssert (l ∨ g) is PointFlat, "Flat line meet flat plane must be flat point."
        doAssert (a ∧ l).toMultivector =~ (a.toMultivector ∧ l.toMultivector),
          &"Flat plane must equal library's wedge; got `{(a ∧ l).toMultivector}`."
        doAssert (l ∨ g).toMultivector =~ (l.toMultivector ∨ g.toMultivector),
          &"Flat point must equal library's antiwedge; got `{(l ∨ g).toMultivector}`."
      else:
        let k = sample(LineFlat)
        doAssert (l ∨ k) is PointFlat, "Flat line meet flat line must be flat point."
        doAssert (l ∨ k).toMultivector =~ (l.toMultivector ∨ k.toMultivector),
          &"Flat point must equal library's antiwedge; got `{(l ∨ k).toMultivector}`."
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
    let
      point = sample(PointFlat)
      line: LineFlat = a ∧ point
    echo "object-names: type of round point wedge flat point prints as ",
      name(typeof(a ∧ point)), ", and binding declared as flat line prints as ",
      name(typeof(line))
  else:
    echo "object-names: parity names hold at ", DIMENSIONS, "D ",
      if IS_CONFORMAL: "conformal" else: "rigid", "; no object name stands at this algebra"
  0


when isMainModule:
  quit main()
