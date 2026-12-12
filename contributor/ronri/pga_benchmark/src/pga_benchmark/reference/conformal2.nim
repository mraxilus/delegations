## Derive Lengyel's typed objects and hand-rolled operations of 2D conformal geometric algebra.
##   Reference every dense library operation is measured against at cga4d. Each object holds
##   only components its grade can carry. Each operation spells only terms that survive.
##   Origin is e₃ and infinity e₄, as library's `Basis.origin` and `Basis.infinity` name them.
##   Scalar is `float`, as library's.
##
##   |------------|-------------------------------------------|-------------------------|
##   | Code       | Notation                                  | Library basis           |
##   |------------|-------------------------------------------|-------------------------|
##   | PointRound | 𝐚 = aˣe₁ + aʸe₂ + aʷe₃ + aᵘe₄             | E1 E2 E3 E4             |
##   | Dipole     | 𝐝 = carrier line 𝐠 + flat point 𝐩         | E23 E31 E12 E41 E42 E43 |
##   | Circle     | 𝐜 = cᵘe₃₂₁ + flat line (cˣ cʸ cʷ)         | E321 E423 E431 E412     |
##   | LineCarrier| 𝐠 = gˣe₂₃ + gʸe₃₁ + gʷe₁₂                 | E23 E31 E12             |
##   | PointFlat  | 𝐩 = pˣe₄₁ + pʸe₄₂ + pʷe₄₃                 | E41 E42 E43             |
##   | LineFlat   | 𝐥 = lˣe₄₂₃ + lʸe₄₃₁ + lʷe₄₁₂              | E423 E431 E412          |
##   | Antisc.    | t𝟙                                        | E1234                   |
##   |------------|-------------------------------------------|-------------------------|
##
##   Forms are derived, not transcribed. Each one expands its definition in Lengyel's
##     exterior algebra, on objects' components alone. Metric is e₁² = e₂² = 1 and e₃ ∙ e₄ = −1.
##     Expansion that derived them reproduced these maps of library before any form was read
##     off. They are every product, complement, dual, part, attitude, carrier, center, container
##     and partner. Terathon Math Library (MIT, Eric Lengyel) was read to cross-check layout;
##     nothing is copied from it.
##   Each operation's doc states multiply and add counts of its form, i.e. what optimal
##     code spends. Suite `Internal: Inspector` reads them back from emitted C.
##   No function calls another, and no form binds object. Under `--panics:off` call of Nim
##     function fills its result and checks error flag after it. Nim 2.4 zero-fills object
##     that `let` binds to result of template holding `let`. Hand code spends neither.
##   Each form building object reads its operands into scalars, named as table above names
##     components. It then writes its result from them alone. Result arrives by pointer, which
##     gcc must take as possible alias of operand. Each read before first write lets gcc
##     vectorise, as hand code returning by value lets it. Suite `Internal: Inspector` holds every
##     reference function to no fill, no copy and no check.
##   Norms of each part, center norm and radius norm follow Tables 4.28 and 4.29. They keep
##     order of book's terms, squared and as root.
##     Each square of round object equals Terathon's `Squared…Norm`, which spells no root.
##     Flat bulk and weight squares of flat object equal `SquaredBulkNorm` and
##       `SquaredWeightNorm` of `TSRigid2D.h`. Terathon spells no zero round square of flat.
##     Center norm squared is ‖𝐮‖∙² + ‖𝐮‖□², i.e. (4.43). Library declares `|⊙` as error, so
##       center norm pairs no library form. It stands in `MISSING` of catalogue as gap.
##     Radius root is homogeneous scalar. Real object holds root on 𝟙, imaginary one holds
##       root of negated square on 𝟏. Library roots 𝟙 alone, so imaginary object reads NaN there.
##   Cost: flat objects are operands of parts and norms alone. Every other typed map takes
##     round objects, and gives flats only as results, as carrier does.

{.experimental: "strictFuncs".}

import std/math

import ./scalars

export scalars


type  # Define round and flat objects of 2D CGA by their components.
  PointRound* = object
    ## Define round point 𝐚 with position x y, weight w and flat bulk u; grade 1.
    x*, y*, w*, u*: float
  LineCarrier* = object
    ## Define carrier line of dipole, i.e. its grade-2 part without e₄; normal x y, position w.
    x*, y*, w*: float
  PointFlat* = object  ## Define flat point 𝐩 with position x y and weight w; grade 2, contains e₄.
    x*, y*, w*: float
  Dipole* = object  ## Define dipole 𝐝 with carrier line g and flat part p; grade 2.
    g*: LineCarrier
    p*: PointFlat
  LineFlat* = object  ## Define flat line 𝐥 with normal x y and position w; grade 3, contains e₄.
    x*, y*, w*: float
  Circle* = object
    ## Define circle 𝐜 with carrier weight u, flat normal x y and flat position w; grade 3.
    u*, x*, y*, w*: float



#[ Exterior Products ]#

func wedge*(a, b: PointRound): Dipole {.inline.} =
  ## Join round points into dipole, i.e. 𝐚 ∧ 𝐛; 12 mul, 6 sub.
  let
    (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
    (bˣ, bʸ, bʷ, bᵘ) = (b.x, b.y, b.w, b.u)
  Dipole(
    g: LineCarrier(x: aʸ * bʷ - aʷ * bʸ, y: aʷ * bˣ - aˣ * bʷ, w: aˣ * bʸ - aʸ * bˣ),
    p: PointFlat(x: aᵘ * bˣ - aˣ * bᵘ, y: aᵘ * bʸ - aʸ * bᵘ, w: aᵘ * bʷ - aʷ * bᵘ),
  )

func wedge*(d: Dipole, a: PointRound): Circle {.inline.} =
  ## Join dipole and round point into circle, i.e. 𝐝 ∧ 𝐚; 12 mul, 8 add.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
    (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
  Circle(
    u: -(aˣ * dᵍˣ) - aʸ * dᵍʸ - aʷ * dᵍʷ,
    x: aᵘ * dᵍˣ + aʷ * dᵖʸ - aʸ * dᵖʷ,
    y: aᵘ * dᵍʸ - aʷ * dᵖˣ + aˣ * dᵖʷ,
    w: aᵘ * dᵍʷ - aˣ * dᵖʸ + aʸ * dᵖˣ,
  )

func wedge*(a: PointRound, d: Dipole): Circle {.inline.} =
  ## Join round point and dipole, i.e. 𝐚 ∧ 𝐝 = 𝐝 ∧ 𝐚 since grades 1 and 2 commute; 12 mul, 8 add.
  let
    (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  Circle(
    u: -(dᵍˣ * aˣ) - dᵍʸ * aʸ - dᵍʷ * aʷ,
    x: dᵍˣ * aᵘ + dᵖʸ * aʷ - dᵖʷ * aʸ,
    y: dᵍʸ * aᵘ - dᵖˣ * aʷ + dᵖʷ * aˣ,
    w: dᵍʷ * aᵘ - dᵖʸ * aˣ + dᵖˣ * aʸ,
  )

func wedge*(c: Circle, a: PointRound): Antiscalar {.inline.} =
  ## Join circle and round point in antiscalar measuring incidence, i.e. 𝐜 ∧ 𝐚; 4 mul, 3 add.
  Antiscalar(-(a.x * c.x) - a.y * c.y - a.w * c.w - a.u * c.u)

func wedge*(a: PointRound, c: Circle): Antiscalar {.inline.} =
  ## Join round point and circle, i.e. 𝐚 ∧ 𝐜 = −(𝐜 ∧ 𝐚); 4 mul, 3 add.
  Antiscalar(a.x * c.x + a.y * c.y + a.w * c.w + a.u * c.u)

func wedge*(d, f: Dipole): Antiscalar {.inline.} =
  ## Join dipoles in antiscalar measuring their crossing, i.e. 𝐝 ∧ 𝐟; 6 mul, 5 add.
  Antiscalar(
    -(d.g.x * f.p.x) - d.g.y * f.p.y - d.g.w * f.p.w - d.p.x * f.g.x - d.p.y * f.g.y -
    d.p.w * f.g.w,
  )

func wedgeAnti*(c, o: Circle): Dipole {.inline.} =
  ## Meet circles in dipole, i.e. 𝐜 ∨ 𝐨; 12 mul, 6 sub.
  let
    (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
    (oᵘ, oˣ, oʸ, oʷ) = (o.u, o.x, o.y, o.w)
  Dipole(
    g: LineCarrier(x: cˣ * oᵘ - cᵘ * oˣ, y: cʸ * oᵘ - cᵘ * oʸ, w: cʷ * oᵘ - cᵘ * oʷ),
    p: PointFlat(x: cʷ * oʸ - cʸ * oʷ, y: cˣ * oʷ - cʷ * oˣ, w: cʸ * oˣ - cˣ * oʸ),
  )

func wedgeAnti*(c: Circle, d: Dipole): PointRound {.inline.} =
  ## Meet circle and dipole in round point, i.e. 𝐜 ∨ 𝐝; 12 mul, 8 add.
  let
    (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  PointRound(
    x: cᵘ * dᵖˣ + cʷ * dᵍʸ - cʸ * dᵍʷ,
    y: cᵘ * dᵖʸ - cʷ * dᵍˣ + cˣ * dᵍʷ,
    w: cᵘ * dᵖʷ - cˣ * dᵍʸ + cʸ * dᵍˣ,
    u: -(cˣ * dᵖˣ) - cʸ * dᵖʸ - cʷ * dᵖʷ,
  )

func wedgeAnti*(d: Dipole, c: Circle): PointRound {.inline.} =
  ## Meet dipole and circle, i.e. 𝐝 ∨ 𝐜 = 𝐜 ∨ 𝐝 since antigrades 2 and 1 commute; 12 mul, 8 add.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
    (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
  PointRound(
    x: dᵖˣ * cᵘ + dᵍʸ * cʷ - dᵍʷ * cʸ,
    y: dᵖʸ * cᵘ - dᵍˣ * cʷ + dᵍʷ * cˣ,
    w: dᵖʷ * cᵘ - dᵍʸ * cˣ + dᵍˣ * cʸ,
    u: -(dᵖˣ * cˣ) - dᵖʸ * cʸ - dᵖʷ * cʷ,
  )

func wedgeAnti*(d, f: Dipole): float {.inline.} =
  ## Meet dipoles in scalar measuring their crossing, i.e. 𝐝 ∨ 𝐟; 6 mul, 5 add.
  -(d.g.x * f.p.x) - d.g.y * f.p.y - d.g.w * f.p.w - d.p.x * f.g.x - d.p.y * f.g.y -
      d.p.w * f.g.w

func wedgeAnti*(c: Circle, a: PointRound): float {.inline.} =
  ## Meet circle and round point in scalar measuring incidence, i.e. 𝐜 ∨ 𝐚; 4 mul, 3 add.
  -(a.x * c.x) - a.y * c.y - a.w * c.w - a.u * c.u

func wedgeAnti*(a: PointRound, c: Circle): float {.inline.} =
  ## Meet round point and circle, i.e. 𝐚 ∨ 𝐜 = −(𝐜 ∨ 𝐚); 4 mul, 3 add.
  a.x * c.x + a.y * c.y + a.w * c.w + a.u * c.u



#[ Inner Products ]#

func dot*(a, b: PointRound): float {.inline.} =
  ## Multiply round points through inner product, i.e. 𝐚 ∙ 𝐛; 4 mul, 3 add.
  a.x * b.x + a.y * b.y - a.w * b.u - a.u * b.w

func dot*(d, f: Dipole): float {.inline.} =
  ## Multiply dipoles through inner product, i.e. 𝐝 ∙ 𝐟; 6 mul, 5 add.
  d.g.w * f.g.w + d.g.x * f.p.y - d.g.y * f.p.x - d.p.w * f.p.w - d.p.x * f.g.y + d.p.y * f.g.x

func dot*(c, o: Circle): float {.inline.} =
  ## Multiply circles through inner product, i.e. 𝐜 ∙ 𝐨; 4 mul, 3 add.
  c.u * o.w + c.w * o.u - c.x * o.x - c.y * o.y

func dotAnti*(a, b: PointRound): Antiscalar {.inline.} =
  ## Multiply round points through inner antiproduct, i.e. 𝐚 ∘ 𝐛; 4 mul, 3 add.
  Antiscalar(a.u * b.w + a.w * b.u - a.x * b.x - a.y * b.y)

func dotAnti*(d, f: Dipole): Antiscalar {.inline.} =
  ## Multiply dipoles through inner antiproduct, i.e. 𝐝 ∘ 𝐟; 6 mul, 5 add.
  Antiscalar(
    d.p.w * f.p.w + d.p.x * f.g.y - d.p.y * f.g.x - d.g.w * f.g.w - d.g.x * f.p.y + d.g.y * f.p.x,
  )

func dotAnti*(c, o: Circle): Antiscalar {.inline.} =
  ## Multiply circles through inner antiproduct, i.e. 𝐜 ∘ 𝐨; 4 mul, 3 add.
  Antiscalar(c.x * o.x + c.y * o.y - c.u * o.w - c.w * o.u)



#[ Complements ]#

func complementRight*(a: PointRound): Circle {.inline.} =
  ## Get right complement 𝐚̅, i.e. same components read as circle; 0 mul.
  let (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
  Circle(u: aᵘ, x: aˣ, y: aʸ, w: aʷ)

func complementLeft*(a: PointRound): Circle {.inline.} =
  ## Get left complement 𝐚̲, i.e. components negated and read as circle; 0 mul.
  let (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
  Circle(u: -aᵘ, x: -aˣ, y: -aʸ, w: -aʷ)

func complementRight*(d: Dipole): Dipole {.inline.} =
  ## Get right complement 𝐝̅, i.e. carrier and flat parts swapped and negated; 0 mul.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  Dipole(
    g: LineCarrier(x: -dᵖˣ, y: -dᵖʸ, w: -dᵖʷ),
    p: PointFlat(x: -dᵍˣ, y: -dᵍʸ, w: -dᵍʷ),
  )

func complementLeft*(d: Dipole): Dipole {.inline.} =
  ## Get left complement 𝐝̲, equal to right one at grade 2 here; 0 mul.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  Dipole(
    g: LineCarrier(x: -dᵖˣ, y: -dᵖʸ, w: -dᵖʷ),
    p: PointFlat(x: -dᵍˣ, y: -dᵍʸ, w: -dᵍʷ),
  )

func complementRight*(c: Circle): PointRound {.inline.} =
  ## Get right complement 𝐜̅, i.e. components negated and read as round point; 0 mul.
  let (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
  PointRound(x: -cˣ, y: -cʸ, w: -cʷ, u: -cᵘ)

func complementLeft*(c: Circle): PointRound {.inline.} =
  ## Get left complement 𝐜̲, i.e. same components read as round point; 0 mul.
  let (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
  PointRound(x: cˣ, y: cʸ, w: cʷ, u: cᵘ)



#[ Reverses ]#

func reverse*(a: PointRound): PointRound {.inline.} =
  ## Get reverse 𝐚̃, i.e. round point unchanged at grade 1; 0 mul.
  let (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
  PointRound(x: aˣ, y: aʸ, w: aʷ, u: aᵘ)

func reverse*(d: Dipole): Dipole {.inline.} =
  ## Get reverse 𝐝̃, i.e. dipole negated at grade 2; 0 mul.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  Dipole(
    g: LineCarrier(x: -dᵍˣ, y: -dᵍʸ, w: -dᵍʷ),
    p: PointFlat(x: -dᵖˣ, y: -dᵖʸ, w: -dᵖʷ),
  )

func reverse*(c: Circle): Circle {.inline.} =
  ## Get reverse 𝐜̃, i.e. circle negated at grade 3; 0 mul.
  let (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
  Circle(u: -cᵘ, x: -cˣ, y: -cʸ, w: -cʷ)

func reverseAnti*(a: PointRound): PointRound {.inline.} =
  ## Get antireverse 𝐚̰, i.e. round point negated at antigrade 3; 0 mul.
  let (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
  PointRound(x: -aˣ, y: -aʸ, w: -aʷ, u: -aᵘ)

func reverseAnti*(d: Dipole): Dipole {.inline.} =
  ## Get antireverse 𝐝̰, i.e. dipole negated at antigrade 2; 0 mul.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  Dipole(
    g: LineCarrier(x: -dᵍˣ, y: -dᵍʸ, w: -dᵍʷ),
    p: PointFlat(x: -dᵖˣ, y: -dᵖʸ, w: -dᵖʷ),
  )

func reverseAnti*(c: Circle): Circle {.inline.} =
  ## Get antireverse 𝐜̰, i.e. circle unchanged at antigrade 1; 0 mul.
  let (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
  Circle(u: cᵘ, x: cˣ, y: cʸ, w: cʷ)



#[ Duals ]#

func dualBulk*(a: PointRound): Circle {.inline.} =
  ## Get bulk dual 𝐚★; 0 mul.
  let (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
  Circle(u: -aʷ, x: aˣ, y: aʸ, w: -aᵘ)

func dualWeight*(a: PointRound): Circle {.inline.} =
  ## Get weight dual 𝐚☆; 0 mul.
  let (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
  Circle(u: aʷ, x: -aˣ, y: -aʸ, w: aᵘ)

func dualBulk*(d: Dipole): Dipole {.inline.} =
  ## Get bulk dual 𝐝★; 0 mul.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  Dipole(
    g: LineCarrier(x: dᵍʸ, y: -dᵍˣ, w: dᵖʷ),
    p: PointFlat(x: -dᵖʸ, y: dᵖˣ, w: -dᵍʷ),
  )

func dualWeight*(d: Dipole): Dipole {.inline.} =
  ## Get weight dual 𝐝☆; 0 mul.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  Dipole(
    g: LineCarrier(x: -dᵍʸ, y: dᵍˣ, w: -dᵖʷ),
    p: PointFlat(x: dᵖʸ, y: -dᵖˣ, w: dᵍʷ),
  )

func dualBulk*(c: Circle): PointRound {.inline.} =
  ## Get bulk dual 𝐜★; 0 mul.
  let (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
  PointRound(x: cˣ, y: cʸ, w: -cᵘ, u: -cʷ)

func dualWeight*(c: Circle): PointRound {.inline.} =
  ## Get weight dual 𝐜☆; 0 mul.
  let (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
  PointRound(x: -cˣ, y: -cʸ, w: cᵘ, u: cʷ)



#[ Bulks and Weights ]#

func bulk*(a: PointRound): PointRound {.inline.} =
  ## Get round bulk 𝐚∙, i.e. position alone; 0 mul.
  let (aˣ, aʸ) = (a.x, a.y)
  PointRound(x: aˣ, y: aʸ, w: 0.0, u: 0.0)

func weight*(a: PointRound): PointRound {.inline.} =
  ## Get round weight 𝐚∘, i.e. weight alone; 0 mul.
  let aʷ = a.w
  PointRound(x: 0.0, y: 0.0, w: aʷ, u: 0.0)

func bulkFlat*(a: PointRound): PointRound {.inline.} =
  ## Get flat bulk 𝐚■, i.e. component on infinity alone; 0 mul.
  let aᵘ = a.u
  PointRound(x: 0.0, y: 0.0, w: 0.0, u: aᵘ)

func weightFlat*(a: PointRound): PointRound {.inline.} =
  ## Get flat weight 𝐚□, zero since no component holds both origin and infinity; 0 mul.
  PointRound(x: 0.0, y: 0.0, w: 0.0, u: 0.0)

func bulk*(d: Dipole): Dipole {.inline.} =
  ## Get round bulk 𝐝∙, i.e. carrier position alone; 0 mul.
  let dᵍʷ = d.g.w
  Dipole(g: LineCarrier(x: 0.0, y: 0.0, w: dᵍʷ), p: PointFlat(x: 0.0, y: 0.0, w: 0.0))

func weight*(d: Dipole): Dipole {.inline.} =
  ## Get round weight 𝐝∘, i.e. carrier normal alone; 0 mul.
  let (dᵍˣ, dᵍʸ) = (d.g.x, d.g.y)
  Dipole(g: LineCarrier(x: dᵍˣ, y: dᵍʸ, w: 0.0), p: PointFlat(x: 0.0, y: 0.0, w: 0.0))

func bulkFlat*(d: Dipole): Dipole {.inline.} =
  ## Get flat bulk 𝐝■, i.e. flat position alone; 0 mul.
  let (dᵖˣ, dᵖʸ) = (d.p.x, d.p.y)
  Dipole(g: LineCarrier(x: 0.0, y: 0.0, w: 0.0), p: PointFlat(x: dᵖˣ, y: dᵖʸ, w: 0.0))

func weightFlat*(d: Dipole): Dipole {.inline.} =
  ## Get flat weight 𝐝□, i.e. flat weight alone; 0 mul.
  let dᵖʷ = d.p.w
  Dipole(g: LineCarrier(x: 0.0, y: 0.0, w: 0.0), p: PointFlat(x: 0.0, y: 0.0, w: dᵖʷ))

func bulk*(c: Circle): Circle {.inline.} =
  ## Get round bulk 𝐜∙, zero since every component holds origin or infinity; 0 mul.
  Circle(u: 0.0, x: 0.0, y: 0.0, w: 0.0)

func weight*(c: Circle): Circle {.inline.} =
  ## Get round weight 𝐜∘, i.e. carrier weight alone; 0 mul.
  let cᵘ = c.u
  Circle(u: cᵘ, x: 0.0, y: 0.0, w: 0.0)

func bulkFlat*(c: Circle): Circle {.inline.} =
  ## Get flat bulk 𝐜■, i.e. flat position alone; 0 mul.
  let cʷ = c.w
  Circle(u: 0.0, x: 0.0, y: 0.0, w: cʷ)

func weightFlat*(c: Circle): Circle {.inline.} =
  ## Get flat weight 𝐜□, i.e. flat normal alone; 0 mul.
  let (cˣ, cʸ) = (c.x, c.y)
  Circle(u: 0.0, x: cˣ, y: cʸ, w: 0.0)

func bulk*(p: PointFlat): PointFlat {.inline.} =
  ## Get round bulk 𝐩∙, none for flat point by Table 4.27; 0 mul.
  PointFlat(x: 0.0, y: 0.0, w: 0.0)

func weight*(p: PointFlat): PointFlat {.inline.} =
  ## Get round weight 𝐩∘, none for flat point by Table 4.27; 0 mul.
  PointFlat(x: 0.0, y: 0.0, w: 0.0)

func bulkFlat*(p: PointFlat): PointFlat {.inline.} =
  ## Get flat bulk 𝐩■, i.e. position alone; 0 mul.
  let (pˣ, pʸ) = (p.x, p.y)
  PointFlat(x: pˣ, y: pʸ, w: 0.0)

func weightFlat*(p: PointFlat): PointFlat {.inline.} =
  ## Get flat weight 𝐩□, i.e. weight alone; 0 mul.
  let pʷ = p.w
  PointFlat(x: 0.0, y: 0.0, w: pʷ)

func bulk*(l: LineFlat): LineFlat {.inline.} =
  ## Get round bulk 𝐥∙, none for line by Table 4.27; 0 mul.
  LineFlat(x: 0.0, y: 0.0, w: 0.0)

func weight*(l: LineFlat): LineFlat {.inline.} =
  ## Get round weight 𝐥∘, none for line by Table 4.27; 0 mul.
  LineFlat(x: 0.0, y: 0.0, w: 0.0)

func bulkFlat*(l: LineFlat): LineFlat {.inline.} =
  ## Get flat bulk 𝐥■, i.e. position alone; 0 mul.
  let lʷ = l.w
  LineFlat(x: 0.0, y: 0.0, w: lʷ)

func weightFlat*(l: LineFlat): LineFlat {.inline.} =
  ## Get flat weight 𝐥□, i.e. normal alone; 0 mul.
  let (lˣ, lʸ) = (l.x, l.y)
  LineFlat(x: lˣ, y: lʸ, w: 0.0)



#[ Norms ]#

func normBulkSquared*(a: PointRound): float {.inline.} =
  ## Get squared round bulk norm, i.e. ‖𝐚‖∙², by Table 4.28; 2 mul, 1 add.
  a.x * a.x + a.y * a.y

func normWeightSquared*(a: PointRound): float {.inline.} =
  ## Get squared round weight norm, i.e. ‖𝐚‖∘² = aʷ², by Table 4.28; 1 mul.
  a.w * a.w

func normBulkFlatSquared*(a: PointRound): float {.inline.} =
  ## Get squared flat bulk norm, i.e. ‖𝐚‖■² = aᵘ², by Table 4.28; 1 mul.
  a.u * a.u

func normWeightFlatSquared*(a: PointRound): float {.inline.} =
  ## Get squared flat weight norm, i.e. ‖𝐚‖□² = 0 for round point, by Table 4.28; 0 mul.
  0.0

func normRadiusSquared*(a: PointRound): float {.inline.} =
  ## Get squared radius norm, i.e. ‖𝐚‖⊘² = 2aʷaᵘ - aˣ² - aʸ², by Table 4.29; 4 mul, 2 sub.
  2.0 * a.w * a.u - a.x * a.x - a.y * a.y

func normCenterSquared*(a: PointRound): float {.inline.} =
  ## Get squared center norm, i.e. ‖𝐚‖⊙² = aˣ² + aʸ², by Table 4.29; 2 mul, 1 add.
  a.x * a.x + a.y * a.y

func normBulk*(a: PointRound): float {.inline.} =
  ## Get round bulk norm, i.e. ‖𝐚‖∙, by Table 4.28; 2 mul, 1 add, 1 sqrt.
  sqrt(a.x * a.x + a.y * a.y)

func normWeight*(a: PointRound): Antiscalar {.inline.} =
  ## Get round weight norm, i.e. ‖𝐚‖∘ = |aʷ|, by Table 4.28; 1 abs.
  Antiscalar(abs(a.w))

func normBulkFlat*(a: PointRound): float {.inline.} =
  ## Get flat bulk norm, i.e. ‖𝐚‖■ = |aᵘ|, by Table 4.28; 1 abs.
  abs(a.u)

func normWeightFlat*(a: PointRound): Antiscalar {.inline.} =
  ## Get flat weight norm, i.e. ‖𝐚‖□ = 0 for round point, by Table 4.28; 0 mul.
  Antiscalar(0.0)

func normRadius*(a: PointRound): ScalarHomogeneous {.inline.} =
  ## Get radius norm, i.e. ‖𝐚‖⊘, by Table 4.29; 4 mul, 2 sub, 1 abs, 1 sqrt.
  ##   Root of square lands on 𝟙 where square is not negative, else root of its negation on 𝟏.
  ##     𝟏 ⟇ 𝟏 = -𝟙 here, so either root squares back under ⟇ to square on 𝟙.
  let
    square = 2.0 * a.w * a.u - a.x * a.x - a.y * a.y
    root = sqrt(abs(square))
  if square >= 0.0: ScalarHomogeneous(s: 0.0, t: root) else: ScalarHomogeneous(s: root, t: 0.0)

func normCenter*(a: PointRound): float {.inline.} =
  ## Get center norm, i.e. ‖𝐚‖⊙, by Table 4.29; 2 mul, 1 add, 1 sqrt.
  sqrt(a.x * a.x + a.y * a.y)

func normBulkSquared*(d: Dipole): float {.inline.} =
  ## Get squared round bulk norm, i.e. ‖𝐝‖∙² = dᵍʷ², by Table 4.28; 1 mul.
  d.g.w * d.g.w

func normWeightSquared*(d: Dipole): float {.inline.} =
  ## Get squared round weight norm of carrier line, i.e. ‖𝐝‖∘², by Table 4.28; 2 mul, 1 add.
  d.g.x * d.g.x + d.g.y * d.g.y

func normBulkFlatSquared*(d: Dipole): float {.inline.} =
  ## Get squared flat bulk norm of flat position, i.e. ‖𝐝‖■², by Table 4.28; 2 mul, 1 add.
  d.p.x * d.p.x + d.p.y * d.p.y

func normWeightFlatSquared*(d: Dipole): float {.inline.} =
  ## Get squared flat weight norm, i.e. ‖𝐝‖□² = dᵖʷ², by Table 4.28; 1 mul.
  d.p.w * d.p.w

func normRadiusSquared*(d: Dipole): float {.inline.} =
  ## Get squared radius norm, i.e. ‖𝐝‖⊘², by Table 4.29; 5 mul, 3 sub.
  ##   I.e. dᵖʷ² - dᵍʷ² - 2(dᵍˣdᵖʸ - dᵍʸdᵖˣ).
  d.p.w * d.p.w - d.g.w * d.g.w - 2.0 * (d.g.x * d.p.y - d.g.y * d.p.x)

func normCenterSquared*(d: Dipole): float {.inline.} =
  ## Get squared center norm, i.e. ‖𝐝‖⊙² = dᵍʷ² + dᵖʷ², by Table 4.29; 2 mul, 1 add.
  d.g.w * d.g.w + d.p.w * d.p.w

func normBulk*(d: Dipole): float {.inline.} =
  ## Get round bulk norm, i.e. ‖𝐝‖∙ = |dᵍʷ|, by Table 4.28; 1 abs.
  abs(d.g.w)

func normWeight*(d: Dipole): Antiscalar {.inline.} =
  ## Get round weight norm, i.e. ‖𝐝‖∘, by Table 4.28; 2 mul, 1 add, 1 sqrt.
  Antiscalar(sqrt(d.g.x * d.g.x + d.g.y * d.g.y))

func normBulkFlat*(d: Dipole): float {.inline.} =
  ## Get flat bulk norm, i.e. ‖𝐝‖■, by Table 4.28; 2 mul, 1 add, 1 sqrt.
  sqrt(d.p.x * d.p.x + d.p.y * d.p.y)

func normWeightFlat*(d: Dipole): Antiscalar {.inline.} =
  ## Get flat weight norm, i.e. ‖𝐝‖□ = |dᵖʷ|, by Table 4.28; 1 abs.
  Antiscalar(abs(d.p.w))

func normRadius*(d: Dipole): ScalarHomogeneous {.inline.} =
  ## Get radius norm, i.e. ‖𝐝‖⊘, by Table 4.29; 5 mul, 3 sub, 1 abs, 1 sqrt.
  ##   Root of square lands on 𝟙 where square is not negative, else root of its negation on 𝟏.
  ##     𝟏 ⟇ 𝟏 = -𝟙 here, so either root squares back under ⟇ to square on 𝟙.
  let
    square = d.p.w * d.p.w - d.g.w * d.g.w - 2.0 * (d.g.x * d.p.y - d.g.y * d.p.x)
    root = sqrt(abs(square))
  if square >= 0.0: ScalarHomogeneous(s: 0.0, t: root) else: ScalarHomogeneous(s: root, t: 0.0)

func normCenter*(d: Dipole): float {.inline.} =
  ## Get center norm, i.e. ‖𝐝‖⊙, by Table 4.29; 2 mul, 1 add, 1 sqrt.
  sqrt(d.g.w * d.g.w + d.p.w * d.p.w)

func normBulkSquared*(c: Circle): float {.inline.} =
  ## Get squared round bulk norm, i.e. ‖𝐜‖∙² = 0 for circle, by Table 4.28; 0 mul.
  0.0

func normWeightSquared*(c: Circle): float {.inline.} =
  ## Get squared round weight norm, i.e. ‖𝐜‖∘² = cᵘ², by Table 4.28; 1 mul.
  c.u * c.u

func normBulkFlatSquared*(c: Circle): float {.inline.} =
  ## Get squared flat bulk norm, i.e. ‖𝐜‖■² = cʷ², by Table 4.28; 1 mul.
  c.w * c.w

func normWeightFlatSquared*(c: Circle): float {.inline.} =
  ## Get squared flat weight norm of flat normal, i.e. ‖𝐜‖□², by Table 4.28; 2 mul, 1 add.
  c.x * c.x + c.y * c.y

func normRadiusSquared*(c: Circle): float {.inline.} =
  ## Get squared radius norm, i.e. ‖𝐜‖⊘² = cˣ² + cʸ² - 2cʷcᵘ, by Table 4.29; 4 mul, 1 add, 1 sub.
  c.x * c.x + c.y * c.y - 2.0 * c.w * c.u

func normCenterSquared*(c: Circle): float {.inline.} =
  ## Get squared center norm, i.e. ‖𝐜‖⊙² = cˣ² + cʸ², by Table 4.29; 2 mul, 1 add.
  c.x * c.x + c.y * c.y

func normBulk*(c: Circle): float {.inline.} =
  ## Get round bulk norm, i.e. ‖𝐜‖∙ = 0 for circle, by Table 4.28; 0 mul.
  0.0

func normWeight*(c: Circle): Antiscalar {.inline.} =
  ## Get round weight norm, i.e. ‖𝐜‖∘ = |cᵘ|, by Table 4.28; 1 abs.
  Antiscalar(abs(c.u))

func normBulkFlat*(c: Circle): float {.inline.} =
  ## Get flat bulk norm, i.e. ‖𝐜‖■ = |cʷ|, by Table 4.28; 1 abs.
  abs(c.w)

func normWeightFlat*(c: Circle): Antiscalar {.inline.} =
  ## Get flat weight norm, i.e. ‖𝐜‖□, by Table 4.28; 2 mul, 1 add, 1 sqrt.
  Antiscalar(sqrt(c.x * c.x + c.y * c.y))

func normRadius*(c: Circle): ScalarHomogeneous {.inline.} =
  ## Get radius norm, i.e. ‖𝐜‖⊘, by Table 4.29; 4 mul, 1 add, 1 sub, 1 abs, 1 sqrt.
  ##   Root of square lands on 𝟙 where square is not negative, else root of its negation on 𝟏.
  ##     𝟏 ⟇ 𝟏 = -𝟙 here, so either root squares back under ⟇ to square on 𝟙.
  let
    square = c.x * c.x + c.y * c.y - 2.0 * c.w * c.u
    root = sqrt(abs(square))
  if square >= 0.0: ScalarHomogeneous(s: 0.0, t: root) else: ScalarHomogeneous(s: root, t: 0.0)

func normCenter*(c: Circle): float {.inline.} =
  ## Get center norm, i.e. ‖𝐜‖⊙, by Table 4.29; 2 mul, 1 add, 1 sqrt.
  sqrt(c.x * c.x + c.y * c.y)

func normBulkSquared*(p: PointFlat): float {.inline.} =
  ## Get squared round bulk norm, i.e. ‖𝐩‖∙² = 0 for flat point, by Table 4.28; 0 mul.
  0.0

func normWeightSquared*(p: PointFlat): float {.inline.} =
  ## Get squared round weight norm, i.e. ‖𝐩‖∘² = 0 for flat point, by Table 4.28; 0 mul.
  0.0

func normBulkFlatSquared*(p: PointFlat): float {.inline.} =
  ## Get squared flat bulk norm, i.e. ‖𝐩‖■² = pˣ² + pʸ², by Table 4.28; 2 mul, 1 add.
  p.x * p.x + p.y * p.y

func normWeightFlatSquared*(p: PointFlat): float {.inline.} =
  ## Get squared flat weight norm, i.e. ‖𝐩‖□² = pʷ², by Table 4.28; 1 mul.
  p.w * p.w

func normBulk*(p: PointFlat): float {.inline.} =
  ## Get round bulk norm, i.e. ‖𝐩‖∙ = 0 for flat point, by Table 4.28; 0 mul.
  0.0

func normWeight*(p: PointFlat): Antiscalar {.inline.} =
  ## Get round weight norm, i.e. ‖𝐩‖∘ = 0 for flat point, by Table 4.28; 0 mul.
  Antiscalar(0.0)

func normBulkFlat*(p: PointFlat): float {.inline.} =
  ## Get flat bulk norm, i.e. ‖𝐩‖■, by Table 4.28; 2 mul, 1 add, 1 sqrt.
  sqrt(p.x * p.x + p.y * p.y)

func normWeightFlat*(p: PointFlat): Antiscalar {.inline.} =
  ## Get flat weight norm, i.e. ‖𝐩‖□ = |pʷ|, by Table 4.28; 1 abs.
  Antiscalar(abs(p.w))

func normBulkSquared*(l: LineFlat): float {.inline.} =
  ## Get squared round bulk norm, i.e. ‖𝐥‖∙² = 0 for line, by Table 4.28; 0 mul.
  0.0

func normWeightSquared*(l: LineFlat): float {.inline.} =
  ## Get squared round weight norm, i.e. ‖𝐥‖∘² = 0 for line, by Table 4.28; 0 mul.
  0.0

func normBulkFlatSquared*(l: LineFlat): float {.inline.} =
  ## Get squared flat bulk norm, i.e. ‖𝐥‖■² = lʷ², by Table 4.28; 1 mul.
  l.w * l.w

func normWeightFlatSquared*(l: LineFlat): float {.inline.} =
  ## Get squared flat weight norm, i.e. ‖𝐥‖□² = lˣ² + lʸ², by Table 4.28; 2 mul, 1 add.
  l.x * l.x + l.y * l.y

func normBulk*(l: LineFlat): float {.inline.} =
  ## Get round bulk norm, i.e. ‖𝐥‖∙ = 0 for line, by Table 4.28; 0 mul.
  0.0

func normWeight*(l: LineFlat): Antiscalar {.inline.} =
  ## Get round weight norm, i.e. ‖𝐥‖∘ = 0 for line, by Table 4.28; 0 mul.
  Antiscalar(0.0)

func normBulkFlat*(l: LineFlat): float {.inline.} =
  ## Get flat bulk norm, i.e. ‖𝐥‖■ = |lʷ|, by Table 4.28; 1 abs.
  abs(l.w)

func normWeightFlat*(l: LineFlat): Antiscalar {.inline.} =
  ## Get flat weight norm, i.e. ‖𝐥‖□, by Table 4.28; 2 mul, 1 add, 1 sqrt.
  Antiscalar(sqrt(l.x * l.x + l.y * l.y))



#[ Attitudes ]#

func attitude*(a: PointRound): float {.inline.} =
  ## Get attitude of round point, i.e. 𝐚 ∨ 𝐞̅₃, its weight as scalar; 0 mul.
  a.w

func attitude*(d: Dipole): PointRound {.inline.} =
  ## Get attitude of dipole, i.e. its direction and flat weight as round point; 0 mul.
  let
    (dᵍˣ, dᵍʸ) = (d.g.x, d.g.y)
    dᵖʷ = d.p.w
  PointRound(x: dᵍʸ, y: -dᵍˣ, w: 0.0, u: -dᵖʷ)

func attitude*(c: Circle): Dipole {.inline.} =
  ## Get attitude of circle, i.e. its carrier weight and flat normal as dipole; 0 mul.
  let (cᵘ, cˣ, cʸ) = (c.u, c.x, c.y)
  Dipole(g: LineCarrier(x: 0.0, y: 0.0, w: -cᵘ), p: PointFlat(x: -cʸ, y: cˣ, w: 0.0))



#[ Carriers ]#

func carrier*(a: PointRound): PointFlat {.inline.} =
  ## Get carrier of round point, i.e. 𝐚 ∧ 𝐞₄, flat point at its position; 0 mul.
  let (aˣ, aʸ, aʷ) = (a.x, a.y, a.w)
  PointFlat(x: -aˣ, y: -aʸ, w: -aʷ)

func carrier*(d: Dipole): LineFlat {.inline.} =
  ## Get carrier of dipole, i.e. 𝐝 ∧ 𝐞₄, line through both its points; 0 mul.
  let (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
  LineFlat(x: dᵍˣ, y: dᵍʸ, w: dᵍʷ)

func carrier*(c: Circle): Antiscalar {.inline.} =
  ## Get carrier of circle, i.e. 𝐜 ∧ 𝐞₄, whole plane scaled by carrier weight; 0 mul.
  Antiscalar(-c.u)

func carrierCo*(a: PointRound): Antiscalar {.inline.} =
  ## Get cocarrier of round point, i.e. 𝐚☆ ∧ 𝐞₄; 0 mul.
  Antiscalar(-a.w)

func carrierCo*(d: Dipole): LineFlat {.inline.} =
  ## Get cocarrier of dipole, i.e. 𝐝☆ ∧ 𝐞₄, line through center normal to carrier; 0 mul.
  let
    (dᵍˣ, dᵍʸ) = (d.g.x, d.g.y)
    dᵖʷ = d.p.w
  LineFlat(x: -dᵍʸ, y: dᵍˣ, w: -dᵖʷ)

func carrierCo*(c: Circle): PointFlat {.inline.} =
  ## Get cocarrier of circle, i.e. 𝐜☆ ∧ 𝐞₄, flat point at its center; 0 mul.
  let (cᵘ, cˣ, cʸ) = (c.u, c.x, c.y)
  PointFlat(x: cˣ, y: cʸ, w: -cᵘ)



#[ Centers ]#

func center*(a: PointRound): PointRound {.inline.} =
  ## Get center of round point, i.e. 𝐚⊞ ∨ 𝐚, same point scaled by −w; 4 mul.
  let (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
  PointRound(x: -(aʷ * aˣ), y: -(aʷ * aʸ), w: -(aʷ * aʷ), u: -(aʷ * aᵘ))

func center*(d: Dipole): PointRound {.inline.} =
  ## Get center of dipole as round point with its radius; 9 mul, 5 add.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  PointRound(
    x: -(dᵍʷ * dᵍˣ) - dᵍʸ * dᵖʷ,
    y: dᵍˣ * dᵖʷ - dᵍʷ * dᵍʸ,
    w: dᵍˣ * dᵍˣ + dᵍʸ * dᵍʸ,
    u: dᵖʷ * dᵖʷ + dᵍʸ * dᵖˣ - dᵍˣ * dᵖʸ,
  )

func center*(c: Circle): PointRound {.inline.} =
  ## Get center of circle as round point with its radius; 6 mul, 2 add.
  let (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
  PointRound(x: cᵘ * cˣ, y: cᵘ * cʸ, w: -(cᵘ * cᵘ), u: cᵘ * cʷ - cˣ * cˣ - cʸ * cʸ)



#[ Containers ]#

func container*(a: PointRound): Circle {.inline.} =
  ## Get container of round point, i.e. 𝐚 ∧ (𝐚⊟)☆, circle of its radius; 6 mul, 2 add.
  let (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
  Circle(u: -(aʷ * aʷ), x: aʷ * aˣ, y: aʷ * aʸ, w: aᵘ * aʷ - aˣ * aˣ - aʸ * aʸ)

func container*(d: Dipole): Circle {.inline.} =
  ## Get container of dipole, i.e. circle on both its points about its center; 9 mul, 5 add.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
  Circle(
    u: dᵍˣ * dᵍˣ + dᵍʸ * dᵍʸ,
    x: dᵍʷ * dᵍˣ + dᵍʸ * dᵖʷ,
    y: dᵍʷ * dᵍʸ - dᵍˣ * dᵖʷ,
    w: dᵍʷ * dᵍʷ + dᵍˣ * dᵖʸ - dᵍʸ * dᵖˣ,
  )

func container*(c: Circle): Circle {.inline.} =
  ## Get container of circle, i.e. same circle scaled by −u; 4 mul.
  let (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
  Circle(u: -(cᵘ * cᵘ), x: -(cᵘ * cˣ), y: -(cᵘ * cʸ), w: -(cᵘ * cʷ))



#[ Partners ]#

func partner*(a: PointRound): PointRound {.inline.} =
  ## Get partner of round point, i.e. same point with squared radius negated; 8 mul, 2 add.
  let
    (aˣ, aʸ, aʷ, aᵘ) = (a.x, a.y, a.w, a.u)
    w2 = aʷ * aʷ
  PointRound(x: aˣ * w2, y: aʸ * w2, w: aʷ * w2, u: (aˣ * aˣ + aʸ * aʸ - aᵘ * aʷ) * aʷ)

func partner*(d: Dipole): Dipole {.inline.} =
  ## Get partner of dipole; 15 mul, 6 add.
  ##   Carrier and flat weight scale by ‖carrier normal‖². Flat position takes
  ##   f = gʷ² − pʷ² + gˣpʸ − gʸpˣ along normal and gʷpʷ across it.
  let
    (dᵍˣ, dᵍʸ, dᵍʷ) = (d.g.x, d.g.y, d.g.w)
    (dᵖˣ, dᵖʸ, dᵖʷ) = (d.p.x, d.p.y, d.p.w)
    s = dᵍˣ * dᵍˣ + dᵍʸ * dᵍʸ
    f = dᵍʷ * dᵍʷ - dᵖʷ * dᵖʷ + dᵍˣ * dᵖʸ - dᵍʸ * dᵖˣ
    h = dᵍʷ * dᵖʷ
  Dipole(
    g: LineCarrier(x: dᵍˣ * s, y: dᵍʸ * s, w: dᵍʷ * s),
    p: PointFlat(x: dᵍʸ * f - dᵍˣ * h, y: -(dᵍˣ * f) - dᵍʸ * h, w: dᵖʷ * s),
  )

func partner*(c: Circle): Circle {.inline.} =
  ## Get partner of circle, i.e. same circle with squared radius negated; 8 mul, 2 add.
  let
    (cᵘ, cˣ, cʸ, cʷ) = (c.u, c.x, c.y, c.w)
    u2 = cᵘ * cᵘ
  Circle(u: cᵘ * u2, x: cˣ * u2, y: cʸ * u2, w: (cˣ * cˣ + cʸ * cʸ - cᵘ * cʷ) * cᵘ)
