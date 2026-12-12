## Carry typed reference objects into library's dense multivector and back.
##   Suites compare both implementations through these images. Reference result embedded must equal
##   library result on embedded operands. Extraction under `-d:testing` asserts every
##   component outside object's bases is zero. So library result of wrong grade fails
##   loudly rather than silently losing components.
##   Indexes follow library's `Basis` enum for this algebra, listed in header table of its
##   reference module. Algebra without typed reference exports scalar images alone.
##
##   Cost: images are built component by component through library's accessor. That is one
##     store per coefficient plus zero fill of rest. They run in suites only, never on timed path.

{.experimental: "strictFuncs".}

# Typed references name objects that P09, `object-names`, names in `pga`; reference wins.
import pga except Circle, Dipole, Flector, Line, LineFlat, Motor, Plane, PlaneFlat, Point,
  PointFlat, PointRound, Sphere

import ./reference/scalars

when IS_RIGID and DIMENSIONS == 4:
  import ./reference/rigid3

  export rigid3

when IS_CONFORMAL and DIMENSIONS == 5:
  import ./reference/conformal3

  export conformal3

when IS_RIGID and DIMENSIONS == 3:
  import ./reference/rigid2

  export rigid2

when IS_CONFORMAL and DIMENSIONS == 4:
  import ./reference/conformal2

  export conformal2

export scalars


func only(m: Multivector, bases: set[Basis]) =
  ## Assert, under `-d:testing`, that components outside bases are zero within tolerance.
  when defined(testing):
    for b in Basis:
      if b notin bases:
        doAssert abs(m[b]) <= TOLERANCE_ABS,
          "Component outside object's bases; got `" & $m & "` at `" & $b & "`."


func widen*(s: float): Multivector =
  ## Embed scalar as s𝟏.
  result[Basis.scalar] = s

func widen*[B: static Bases](m: MultivectorOf[B]): Multivector =
  ## Embed multivector over any bases into full one, coefficient for coefficient.
  ##   Pass full one as it is.
  for b in B: result[b] = m[b]

func toScalar*(m: Multivector): float =
  ## Extract scalar s𝟏; asserts nothing else present under `-d:testing`.
  m.only({Basis.scalar})
  m[Basis.scalar]


func widen*(t: Antiscalar): Multivector =
  ## Embed antiscalar as t𝟙.
  result[Basis.scalarAnti] = float(t)

func toAntiscalar*(m: Multivector): Antiscalar =
  ## Extract antiscalar t𝟙.
  m.only({Basis.scalarAnti})
  Antiscalar(m[Basis.scalarAnti])


func widen*(h: ScalarHomogeneous): Multivector =
  ## Embed homogeneous scalar as s𝟏 + t𝟙.
  result[Basis.scalar] = h.s
  result[Basis.scalarAnti] = h.t


when IS_RIGID and DIMENSIONS == 4:
  func widen*(p: Point): Multivector =
    ## Embed point into e₁ e₂ e₃ e₄.
    result[Basis.E1] = p.x
    result[Basis.E2] = p.y
    result[Basis.E3] = p.z
    result[Basis.E4] = p.w

  func toPoint*(m: Multivector): Point =
    ## Extract point from e₁ e₂ e₃ e₄.
    m.only({Basis.E1, Basis.E2, Basis.E3, Basis.E4})
    Point(x: m[Basis.E1], y: m[Basis.E2], z: m[Basis.E3], w: m[Basis.E4])

  func widen*(l: Line): Multivector =
    ## Embed line into e₄₁ e₄₂ e₄₃ and e₂₃ e₃₁ e₁₂.
    result[Basis.E41] = l.v.x
    result[Basis.E42] = l.v.y
    result[Basis.E43] = l.v.z
    result[Basis.E23] = l.m.x
    result[Basis.E31] = l.m.y
    result[Basis.E12] = l.m.z

  func toLine*(m: Multivector): Line =
    ## Extract line from grade-2 coefficients.
    m.only({Basis.E41, Basis.E42, Basis.E43, Basis.E23, Basis.E31, Basis.E12})
    Line(
      v: Vector3(x: m[Basis.E41], y: m[Basis.E42], z: m[Basis.E43]),
      m: Vector3(x: m[Basis.E23], y: m[Basis.E31], z: m[Basis.E12]),
    )

  func widen*(g: Plane): Multivector =
    ## Embed plane into e₄₂₃ e₄₃₁ e₄₁₂ e₃₂₁.
    result[Basis.E423] = g.x
    result[Basis.E431] = g.y
    result[Basis.E412] = g.z
    result[Basis.E321] = g.w

  func toPlane*(m: Multivector): Plane =
    ## Extract plane from grade-3 coefficients.
    m.only({Basis.E423, Basis.E431, Basis.E412, Basis.E321})
    Plane(x: m[Basis.E423], y: m[Basis.E431], z: m[Basis.E412], w: m[Basis.E321])

  func widen*(q: Motor): Multivector =
    ## Embed motor into grade-2 coefficients, 𝟙 and 𝟏.
    result[Basis.E41] = q.v.x
    result[Basis.E42] = q.v.y
    result[Basis.E43] = q.v.z
    result[Basis.E23] = q.m.x
    result[Basis.E31] = q.m.y
    result[Basis.E12] = q.m.z
    result[Basis.scalarAnti] = q.vw
    result[Basis.scalar] = q.mw

  func toMotor*(m: Multivector): Motor =
    ## Extract motor from even-grade coefficients.
    m.only(
      {
        Basis.E41, Basis.E42, Basis.E43, Basis.E23, Basis.E31, Basis.E12, Basis.scalarAnti,
        Basis.scalar,
      },
    )
    Motor(
      v: Vector3(x: m[Basis.E41], y: m[Basis.E42], z: m[Basis.E43]),
      m: Vector3(x: m[Basis.E23], y: m[Basis.E31], z: m[Basis.E12]),
      vw: m[Basis.scalarAnti],
      mw: m[Basis.scalar],
    )


when IS_CONFORMAL and DIMENSIONS == 5:
  func widen*(a: PointRound): Multivector =
    ## Embed round point into e₁ e₂ e₃ e₄ e₅.
    result[Basis.E1] = a.x
    result[Basis.E2] = a.y
    result[Basis.E3] = a.z
    result[Basis.E4] = a.w
    result[Basis.E5] = a.u

  func toPointRound*(m: Multivector): PointRound =
    ## Extract round point from grade-1 coefficients.
    m.only({Basis.E1, Basis.E2, Basis.E3, Basis.E4, Basis.E5})
    PointRound(x: m[Basis.E1], y: m[Basis.E2], z: m[Basis.E3], w: m[Basis.E4], u: m[Basis.E5])

  func widen*(p: PointFlat): Multivector =
    ## Embed flat point into e₁₅ e₂₅ e₃₅ e₄₅.
    result[Basis.E15] = p.x
    result[Basis.E25] = p.y
    result[Basis.E35] = p.z
    result[Basis.E45] = p.w

  func widen*(d: Dipole): Multivector =
    ## Embed dipole into grade-2 coefficients.
    result[Basis.E41] = d.v.x
    result[Basis.E42] = d.v.y
    result[Basis.E43] = d.v.z
    result[Basis.E23] = d.m.x
    result[Basis.E31] = d.m.y
    result[Basis.E12] = d.m.z
    result[Basis.E15] = d.p.x
    result[Basis.E25] = d.p.y
    result[Basis.E35] = d.p.z
    result[Basis.E45] = d.p.w

  func toDipole*(m: Multivector): Dipole =
    ## Extract dipole from grade-2 coefficients.
    m.only(
      {
        Basis.E41, Basis.E42, Basis.E43, Basis.E23, Basis.E31, Basis.E12, Basis.E15, Basis.E25,
        Basis.E35, Basis.E45,
      },
    )
    Dipole(
      v: Vector3(x: m[Basis.E41], y: m[Basis.E42], z: m[Basis.E43]),
      m: Vector3(x: m[Basis.E23], y: m[Basis.E31], z: m[Basis.E12]),
      p: PointFlat(x: m[Basis.E15], y: m[Basis.E25], z: m[Basis.E35], w: m[Basis.E45]),
    )

  func widen*(l: LineFlat): Multivector =
    ## Embed flat line into e₄₁₅ e₄₂₅ e₄₃₅ and e₂₃₅ e₃₁₅ e₁₂₅.
    result[Basis.E415] = l.v.x
    result[Basis.E425] = l.v.y
    result[Basis.E435] = l.v.z
    result[Basis.E235] = l.m.x
    result[Basis.E315] = l.m.y
    result[Basis.E125] = l.m.z

  func widen*(c: Circle): Multivector =
    ## Embed circle into grade-3 coefficients.
    result[Basis.E423] = c.g.x
    result[Basis.E431] = c.g.y
    result[Basis.E412] = c.g.z
    result[Basis.E321] = c.g.w
    result[Basis.E415] = c.v.x
    result[Basis.E425] = c.v.y
    result[Basis.E435] = c.v.z
    result[Basis.E235] = c.m.x
    result[Basis.E315] = c.m.y
    result[Basis.E125] = c.m.z

  func toCircle*(m: Multivector): Circle =
    ## Extract circle from grade-3 coefficients.
    m.only(
      {
        Basis.E423, Basis.E431, Basis.E412, Basis.E321, Basis.E415, Basis.E425, Basis.E435,
        Basis.E235, Basis.E315, Basis.E125,
      },
    )
    Circle(
      g: PlaneCarrier(x: m[Basis.E423], y: m[Basis.E431], z: m[Basis.E412], w: m[Basis.E321]),
      v: Vector3(x: m[Basis.E415], y: m[Basis.E425], z: m[Basis.E435]),
      m: Vector3(x: m[Basis.E235], y: m[Basis.E315], z: m[Basis.E125]),
    )

  func widen*(g: PlaneFlat): Multivector =
    ## Embed flat plane into e₄₂₃₅ e₄₃₁₅ e₄₁₂₅ e₃₂₁₅.
    result[Basis.E4235] = g.x
    result[Basis.E4315] = g.y
    result[Basis.E4125] = g.z
    result[Basis.E3215] = g.w

  func widen*(s: Sphere): Multivector =
    ## Embed sphere into grade-4 coefficients.
    result[Basis.E1234] = s.u
    result[Basis.E4235] = s.x
    result[Basis.E4315] = s.y
    result[Basis.E4125] = s.z
    result[Basis.E3215] = s.w

  func toSphere*(m: Multivector): Sphere =
    ## Extract sphere from grade-4 coefficients.
    m.only({Basis.E1234, Basis.E4235, Basis.E4315, Basis.E4125, Basis.E3215})
    Sphere(
      u: m[Basis.E1234],
      x: m[Basis.E4235],
      y: m[Basis.E4315],
      z: m[Basis.E4125],
      w: m[Basis.E3215],
    )


when IS_RIGID and DIMENSIONS == 3:
  func widen*(p: Point): Multivector =
    ## Embed point into e₁ e₂ e₃.
    result[Basis.E1] = p.x
    result[Basis.E2] = p.y
    result[Basis.E3] = p.w

  func toPoint*(m: Multivector): Point =
    ## Extract point from grade-1 coefficients.
    m.only({Basis.E1, Basis.E2, Basis.E3})
    Point(x: m[Basis.E1], y: m[Basis.E2], w: m[Basis.E3])

  func widen*(g: Line): Multivector =
    ## Embed line into e₂₃ e₃₁ e₁₂.
    result[Basis.E23] = g.x
    result[Basis.E31] = g.y
    result[Basis.E12] = g.w

  func toLine*(m: Multivector): Line =
    ## Extract line from grade-2 coefficients.
    m.only({Basis.E23, Basis.E31, Basis.E12})
    Line(x: m[Basis.E23], y: m[Basis.E31], w: m[Basis.E12])

  func widen*(q: Motor): Multivector =
    ## Embed motor into grade-1 coefficients and 𝟙.
    result[Basis.E1] = q.x
    result[Basis.E2] = q.y
    result[Basis.E3] = q.z
    result[Basis.scalarAnti] = q.w

  func toMotor*(m: Multivector): Motor =
    ## Extract motor from coefficients of even antigrade.
    m.only({Basis.E1, Basis.E2, Basis.E3, Basis.scalarAnti})
    Motor(x: m[Basis.E1], y: m[Basis.E2], z: m[Basis.E3], w: m[Basis.scalarAnti])


when IS_CONFORMAL and DIMENSIONS == 4:
  func widen*(a: PointRound): Multivector =
    ## Embed round point into e₁ e₂ e₃ e₄.
    result[Basis.E1] = a.x
    result[Basis.E2] = a.y
    result[Basis.E3] = a.w
    result[Basis.E4] = a.u

  func toPointRound*(m: Multivector): PointRound =
    ## Extract round point from grade-1 coefficients.
    m.only({Basis.E1, Basis.E2, Basis.E3, Basis.E4})
    PointRound(x: m[Basis.E1], y: m[Basis.E2], w: m[Basis.E3], u: m[Basis.E4])

  func widen*(p: PointFlat): Multivector =
    ## Embed flat point into e₄₁ e₄₂ e₄₃.
    result[Basis.E41] = p.x
    result[Basis.E42] = p.y
    result[Basis.E43] = p.w

  func widen*(d: Dipole): Multivector =
    ## Embed dipole into grade-2 coefficients.
    result[Basis.E23] = d.g.x
    result[Basis.E31] = d.g.y
    result[Basis.E12] = d.g.w
    result[Basis.E41] = d.p.x
    result[Basis.E42] = d.p.y
    result[Basis.E43] = d.p.w

  func toDipole*(m: Multivector): Dipole =
    ## Extract dipole from grade-2 coefficients.
    m.only({Basis.E23, Basis.E31, Basis.E12, Basis.E41, Basis.E42, Basis.E43})
    Dipole(
      g: LineCarrier(x: m[Basis.E23], y: m[Basis.E31], w: m[Basis.E12]),
      p: PointFlat(x: m[Basis.E41], y: m[Basis.E42], w: m[Basis.E43]),
    )

  func widen*(l: LineFlat): Multivector =
    ## Embed flat line into e₄₂₃ e₄₃₁ e₄₁₂.
    result[Basis.E423] = l.x
    result[Basis.E431] = l.y
    result[Basis.E412] = l.w

  func widen*(c: Circle): Multivector =
    ## Embed circle into grade-3 coefficients.
    result[Basis.E321] = c.u
    result[Basis.E423] = c.x
    result[Basis.E431] = c.y
    result[Basis.E412] = c.w

  func toCircle*(m: Multivector): Circle =
    ## Extract circle from grade-3 coefficients.
    m.only({Basis.E321, Basis.E423, Basis.E431, Basis.E412})
    Circle(u: m[Basis.E321], x: m[Basis.E423], y: m[Basis.E431], w: m[Basis.E412])
