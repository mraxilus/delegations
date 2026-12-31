## Run `Scene` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
# Opened with `{.all.}`, so suite holds `applyOperation` to library's own `operated`.
#   It also holds `OPERATIONS_SLIDING` to operations that commute with slide.
import ../../src/pga_visualiser/scene {.all.}



suite "Scene":
  test "the startup scene gives every seed point a colour of its own":
    # Four points wearing one hue say they are one kind of thing.
    #   That is opposite of what categorical palette is for.
    #   Hand-added object takes next hue, so these should too.
    #   `ground` and `o` keep hues reader learns to find them by.
    var scene = initScene()
    addSeeds(scene)
    var inks: seq[Ink]
    for handle in 0..<scene.len:
      case scene.labelAt(handle).toText
      of "ground": check scene.inkAt(handle) == INK_SEED_GROUND
      of "o": check scene.inkAt(handle) == INK_SEED_ORIGIN
      else: inks.add(scene.inkAt(handle))
    check inks.len == 3
    for i in 0..<inks.len:
      check inks[i] notin [INK_SEED_GROUND, INK_SEED_ORIGIN]
      for j in i + 1 ..< inks.len: check inks[i] != inks[j]


  test "objects are held in order added":
    var scene = initScene()
    for i in 0..<5:
      scene.addObject(POINTS[i], "p" & $i, inkCycled(i))
    check scene.len == 5
    var count_seen = 0
    for one in scene:
      check one.geometry =~ POINTS[count_seen]
      check one.isVisible
      inc count_seen
    check count_seen == 5


  test "removeObject drops one handle without moving any other object":
    var scene = initScene()
    for i in 0..<5:
      scene.addObject(POINTS[i], "p" & $i, inkCycled(i))
    scene.removeObject(2)
    check scene.len == 4
    check not scene.isAlive(2)
    for handle in [0, 1, 3, 4]:
      check scene.isAlive(handle)
      check scene[handle].geometry =~ POINTS[handle]


  test "freed handle is reused by the next addObject, most recently freed first":
    var scene = initScene()
    for i in 0..<5:
      scene.addObject(POINTS[i], "p" & $i, inkCycled(i))
    scene.removeObject(2)
    scene.removeObject(0)
    check scene.addObject(POINTS[5 mod SAMPLES], "p5", Ink.Rose) == 0
    check scene.addObject(POINTS[6 mod SAMPLES], "p6", Ink.Rose) == 2


  test "scene drains to empty regardless of removal order":
    var scene = initScene()
    for i in 0..<5:
      scene.addObject(POINTS[i], "p" & $i, inkCycled(i))
    for handle in [2, 0, 4, 1, 3]:
      scene.removeObject(handle)
    check scene.len == 0
    check not scene.isFull


  test "isAlive rejects a removed handle and any handle out of range":
    var scene = initScene()
    discard scene.addObject(POINTS[0], "a", Ink.Rose)
    check scene.isAlive(0)
    scene.removeObject(0)
    check not scene.isAlive(0)
    check not scene.isAlive(-1)
    check not scene.isAlive(OBJECTS_MAX)


  test "a geometry read by handle cannot be written through":
    # Every writer sits inside `scene`, so revision counts each edit. Read must refuse write
    #   on both backends: `lent` func on C, template ending in `block` on JS.
    # Inner parentheses turn each write into statement.
    #   In `compiles`, bare `a = b` is named argument: check reads false, so cannot fail.
    #   Writable copy holds that form: same write through it compiles.
    var scene = initScene()
    discard scene.addObject(POINTS[0], "a", Ink.Rose)
    var geometry = scene.geometryAt(0)
    check compiles((geometry = POINTS[1]))
    check not compiles((scene.geometryAt(0) = POINTS[1]))
    check not compiles((scene.geometryAt(0)[Basis.E1] = 1.0))


  test "an anchor read by handle cannot be written through":
    # Same refusal as geometry read above, for same reason, on both backends.
    #   Same inner parentheses, and same writable copy.
    var scene = initScene()
    discard scene.addObject(POINTS[0], "a", Ink.Rose)
    var anchor = scene.anchorOverrideAt(0)
    check compiles((anchor = none(Position)))
    check not compiles((scene.anchorOverrideAt(0) = none(Position)))
    check not compiles((scene.anchorOverrideAt(0).get.x = 1.0))


  test "scene fills to capacity and reports it":
    var scene = initScene()
    for i in 0..<OBJECTS_MAX:
      check not scene.isFull
      scene.addObject(POINTS[i mod SAMPLES], "p", Ink.Rose)
    check scene.isFull
    check scene.len == OBJECTS_MAX


  test "unary operations ignore their second operand":
    const operations_unary_floor = 13
      #  Bound below how many operations law runs over: all thirteen unary ones catalogue holds.
      #    Guard that lets fewer through leaves law held over part of catalogue only.
    var passed = 0
    for operation in Operation:
      if LUT_ARITY_BY_OPERATION[operation] != Arity.One: continue
      inc passed
      for i in 0..<SAMPLES:
        let (m, n, o) = (POINTS[i], LINES[i], PLANES[i])
        check applyOperation(operation, m, n) =~ applyOperation(operation, m, o)
    check passed >= operations_unary_floor


  test "each operation on two objects of a scene answers finite value, and object in range":
    # Fault: product of coefficients past 1e154 is infinite, and object of it ended program.
    # Domain: each operation over each pair of point, line, plane and mixed value, held as in scene.
    #   Each stands at largest scale scene holds object in, at least one, and at end of doubles.
    #   Mixed value names no object, so scene keeps its size, and its product can leave doubles.
    let mixed = 1.0.e1234 + 0.5.e1 + initElement(Basis.scalar, 2.0)
    for operation in Operation:
      for m in [POINTS[0], LINES[0], PLANES[0], mixed]:
        for n in [POINTS[1], LINES[1], PLANES[1], mixed]:
          for exponents in [(59, 59), (-59, -59), (59, -59), (300, 300), (300, -300), (300, 0)]:
            checkpoint &"{operation} at 1e{exponents[0]} and 1e{exponents[1]}"
            let
              m_held = coefficientsHeld(pow(10.0, float(exponents[0])) * m)
              n_held = coefficientsHeld(pow(10.0, float(exponents[1])) * n)
              answer = applyOperation(operation, m_held, n_held)
            if m_held.classify.isSome and n_held.classify.isSome: check answer.isFinite
            check classify(answer).isNone or
                answer.coefficientLargest in COEFFICIENT_LEAST..COEFFICIENT_MOST


  test "a scene and a preview hold each object in range, whatever number it is given":
    # Fault: 1e300 typed into coefficient ended program (repository issue 1999).
    for m in [POINTS[0], LINES[0], PLANES[0]]:
      for exponent in [-300, -61, 0, 59, 300]:
        checkpoint &"{m} at 1e{exponent}"
        let scaled = pow(10.0, float(exponent)) * m
        var scene = initScene()
        let handle = scene.addObject(scaled, "added", Ink.Rose)
        template checkHeld(held: Multivector) =
          ## Check that `held` stands in range, and names object that `m` does.
          check held.coefficientLargest in COEFFICIENT_LEAST..COEFFICIENT_MOST
          check held.scaleFree =~ m.scaleFree
        checkHeld(scene.geometryAt(handle))
        checkHeld(previewStaging(scaled, RADIUS_OBJECT_DEFAULT).geometry)
        scene.setGeometryAt(handle, m)
        scene.setGeometryAt(handle, scaled)
        checkHeld(scene.geometryAt(handle))


  test "every operation is offered under symbols and a name of its own":
    # Name is key of catalogue beside symbols, so copied row would name one operation twice.
    for language in Language:
      var names, symbols: HashSet[string]
      for operation in Operation:
        names.incl notationNamed(language, operation)
        symbols.incl notationSymbolic(operation)
      check names.len == COUNT_OPERATION
      check symbols.len == COUNT_OPERATION
    check COUNT_OPERATION == ord(Operation.high) + 1


  test "every ink a reader may pick is named after itself in the catalogue":
    # Names stand in table in order of `Ink`, and nothing but this reads both.
    for index in 0..<COUNT_INK_CATEGORICAL:
      let ink = inkCategorical(index)
      check $nameInk(Language.English, ink) == $ink


  test "join and meet recover the geometry they are named for":
    for i in 0..<SAMPLES:
      let
        j = (i + 1) mod SAMPLES
        line = applyOperation(Operation.Wedge, POINTS[i], POINTS[j])
        plane = applyOperation(Operation.Wedge, line, POINTS[(i+2) mod SAMPLES])
        crossed = applyOperation(Operation.WedgeAnti, plane, PLANES[(i+7) mod SAMPLES])
      check classify(line) == some(Kind.Line)
      check classify(plane) == some(Kind.Plane)
      check classify(crossed) == some(Kind.Line)
      # Both seed points must lie on line joining them.
      check POINTS[i] ∧ line =~ 0
      check POINTS[j] ∧ line =~ 0


  test "points that coincide, and a point lying on its line, join to nothing, near and far":
    # Coincident pair joins to exact zero.
    #   Point met on line joins with it to rounding of zero, never exact zero.
    #     Classification reads object at its own scale.
    #     So rounding standing alone would read as plane.
    #   Operation answers zero for it instead.
    #   Far out is two million units from world origin, as demo's HD 222237 b stands.
    #     Point met there stands up to 2e-8 off line it was met on.
    #     That is rounding of where it stood, which judgement about that point scales by.
    #   Line, plane and meet are catalogue's own there, as reader builds them.
    #     Library's join about world origin cancels line's moment.
    #     Point met then stands up to 7e-4 off it.
    const rounded_floor = SAMPLES div 2
      #  Bound below how many joins carry rounding rather than exact zero.
      #    Law is about rounding; exact zeros alone would hold it vacuously.
    for offset in [
      Direction(x: 0.0, y: 0.0, z: 0.0),
      Direction(x: 698390.5, y: -953804.3, z: -2043454.9),
    ]:
      var rounded = 0
      for i in 0..<SAMPLES:
        proc at(index: int): Multivector = (PLACES[index mod SAMPLES] + offset).toMultivector
          ## Lift sample place `index`, moved by `offset`, into point.
        let
          point = at(i)
          line = applyOperation(Operation.Wedge, point, at(i + 1))
          plane = applyOperation(
            Operation.Wedge, applyOperation(Operation.Wedge, at(i + 7), at(i + 8)), at(i + 9)
          )
          crossing = applyOperation(Operation.WedgeAnti, line, plane)
        check classify(applyOperation(Operation.Wedge, point, point)).isNone
        if classify(crossing) != some(Kind.Point) or isHorizon(crossing): continue
        let on_line = unitize(crossing)
        for b in Basis:
          if wedge(line, on_line)[b] != 0.0:
            inc rounded
            break
        check classify(applyOperation(Operation.Wedge, line, on_line)).isNone
        check outcome(DragChoice.Join, line, on_line).isNone
      check rounded >= rounded_floor


  test "the catalogue's joins, meets and projections give what the library gives, near and far":
    # Read at scale of result, i.e. scale-free copies compared.
    #   Rounding of product stands against its operands' scales.
    #     It never stands against its smallest coefficient.
    #   Far out is two million units from world origin, as demo's HD 222237 b stands.
    for offset in [
      Direction(x: 0.0, y: 0.0, z: 0.0),
      Direction(x: 698390.5, y: -953804.3, z: -2043454.9),
    ]:
      for i in 0..<SAMPLES:
        let
          (j, k) = ((i + 1) mod SAMPLES, (i + 2) mod SAMPLES)
          (p, q, r) = (
            (PLACES[i] + offset).toMultivector,
            (PLACES[j] + offset).toMultivector,
            (PLACES[k] + offset).toMultivector,
          )
          line = applyOperation(Operation.Wedge, p, q)
          plane = applyOperation(Operation.Wedge, line, r)
          other = applyOperation(
            Operation.Wedge,
            applyOperation(Operation.Wedge, q, r),
            (PLACES[(i+5) mod SAMPLES] + offset).toMultivector,
          )
        check line.scaleFree =~ wedge(p, q).scaleFree
        check plane.scaleFree =~ wedge(line, r).scaleFree
        check applyOperation(Operation.WedgeAnti, line, other).scaleFree =~
            wedgeAnti(line, other).scaleFree
        check applyOperation(Operation.ProjectOrthogonal, p, other).scaleFree =~
            projectOrthogonal(p, other).scaleFree


  test "the catalogue runs about a local origin exactly the operations that commute with a slide":
    # Run about world origin, and about origin slid away then slid back.
    #   Commuting operation gives same result either way.
    #     Results agree to billionth of operands' and result's scale.
    #   Every operation outside set differs for some pair.
    #     So set is no wider and no narrower than library allows.
    #   Never scale-free: scalar's copy is its sign, which slide keeps.
    #   Rounding of zero is passed over, as noise either way.
    let
      shift = Direction(x: 0.7, y: -1.3, z: 2.1).toMultivector
      (slide, back) = (motorSliding(shift), motorSliding(-shift))
    for operation in Operation:
      var (compared, differs) = (0, false)
      for i in 0..<SAMPLES:
        # Second triple shares no point with first, so no pair lies on each other.
        let k = (i + 7) mod SAMPLES
        for m in [POINTS[i], LINES[i], PLANES[i]]:
          for n in [POINTS[k], LINES[k], PLANES[k]]:
            let about_sol = operated(operation, m, n)
            if about_sol.isRounding(m.coefficientLargest * n.coefficientLargest): continue
            inc compared
            let
              about_moved =
                operated(operation, m.carried(slide), n.carried(slide)).carried(back)
              scale = max(
                m.coefficientLargest * n.coefficientLargest,
                max(about_sol.coefficientLargest, about_moved.coefficientLargest),
              )
            if subtract(about_sol, about_moved).coefficientLargest > TOLERANCE_ABS * scale:
              differs = true
      check compared >= SAMPLES
      check differs == (operation notin OPERATIONS_SLIDING)


  test "a sum or a difference of two scales of one object is zero only where it cancels":
    # Guards against break on purpose that no case caught (repository issue 970):
    #   Difference read off scale-free copies, as product is.
    #     That reading takes point less twice itself for zero.
    for i in 0..<SAMPLES:
      for m in [POINTS[i], LINES[i], PLANES[i]]:
        for ratio in [2.0, 0.5, 1.0e3, -4.0]:
          check applyOperation(Operation.Subtract, m, ratio * m) =~ (1.0 - ratio) * m
          check applyOperation(Operation.Add, m, ratio * m) =~ (1.0 + ratio) * m
        check applyOperation(Operation.Subtract, m, m).coefficientLargest == 0.0
        check applyOperation(Operation.Add, m, -1.0 * m).coefficientLargest == 0.0


  test "meet finds where a line crosses a plane even far outside its own drawn disc":
    # `mesh.addPlane`'s disc is only rendering choice.
    #   Plane it represents is same infinite object algebraically either way.
    #   `WedgeAnti` (meet) reads straight off that Multivector.
    #     It never consults `EXTENT_PLANE_F` or anything drawn.
    #   Crossing plane three disc-radii out from its own drawn centre exercises that directly.
    #     That crossing stands well outside circle `mesh.addPlane` actually fills.
    for i in 0..<SAMPLES:
      let
        plane = PLANES[i]
        anchor = positionAnchor(plane)
        axes = frame(plane)
      check anchor.isSome
      check axes.isSome
      let
        far_on_plane = anchor.get + (3.0 * EXTENT_PLANE_F) * axes.get.axis_first
        off_plane = toMultivector(far_on_plane + axes.get.normal)
        line = far_on_plane.toMultivector ∧ off_plane
        crossing = applyOperation(Operation.WedgeAnti, line, plane)
      check classify(crossing) == some(Kind.Point)
      let place = position(crossing)
      check place.isSome
      check place.get =~ far_on_plane


  test "orthogonal projection lands on the object projected onto":
    for i in 0..<SAMPLES:
      # Point must not be one of three that built plane, or it lies on it already.
      let
        plane = PLANES[i]
        point = POINTS[(i+9) mod SAMPLES]
        projected = applyOperation(Operation.ProjectOrthogonal, point, plane)
      check classify(projected) == some(Kind.Point)
      let place = position(projected)
      check place.isSome
      check place.get.toMultivector ∧ plane =~ 0


  test "creation anchor for a plane wedged from a line and a point sits at their midpoint":
    for i in 0..<SAMPLES:
      let
        line = LINES[i]
        point = POINTS[(i+5) mod SAMPLES]
        plane = applyOperation(Operation.Wedge, line, point)
        anchor = creationAnchor(Operation.Wedge, line, point, plane)
        anchor_swapped = creationAnchor(Operation.Wedge, point, line, plane)
        expected = position(add(unitize(point), unitize(projectOrthogonal(point, line))))
      check anchor.isSome
      check anchor_swapped.isSome
      check expected.isSome
      check anchor.get =~ expected.get
      check anchor_swapped.get =~ expected.get


  test "creation anchor for a perpendicular plane sits where its line pierces it":
    for i in 0..<SAMPLES:
      let
        point = POINTS[i]
        line = LINES[(i+11) mod SAMPLES]
        plane = applyOperation(Operation.ExpandWeight, point, line)
        anchor = creationAnchor(Operation.ExpandWeight, point, line, plane)
        anchor_swapped = creationAnchor(Operation.ExpandWeight, line, point, plane)
        expected = position(wedgeAnti(line, plane))
      check anchor.isSome
      check anchor_swapped.isSome
      check expected.isSome
      check anchor.get =~ expected.get
      check anchor_swapped.get =~ expected.get


  test "creation anchor is none for operations or shapes it does not special-case":
    check creationAnchor(Operation.WedgeAnti, PLANES[0], PLANES[1], LINES[0]).isNone
    check creationAnchor(Operation.Wedge, POINTS[0], POINTS[1], LINES[0]).isNone
    check creationAnchor(Operation.Wedge, PLANES[0], POINTS[0], PLANES[0]).isNone
    check creationAnchor(Operation.ProjectOrthogonal, POINTS[0], PLANES[0], POINTS[0]).isNone


  test "notation substitutes real operand names for the table's own bold placeholders":
    # One table serves both render paths, so this is also what browser's own.
    #   `nimOperationNotation` hands out -- there is no second table to keep in step.
    check notationSubstituted(Operation.Wedge, "a", "b") == "a ∧ b"
    check notationSubstituted(Operation.Attitude, "L", "unused") == "L⊖"
    # English name after symbols is full of ordinary m's and n's and must never reach label.
    #   Only symbolic prefix is substituted.
    check notationSubstituted(Operation.DualWeight, "g", "unused") == "g☆"
    check "weight dual" notin notationSubstituted(Operation.DualWeight, "g", "unused")
    # `𝐧` appears twice in projections, and both occurrences take operand name.
    check notationSubstituted(Operation.ProjectCentral, "a", "G") == "G ∨ (a ∧ G★)"
    # Operand whose own name contains placeholder letters survives untouched.
    check notationSubstituted(Operation.Wedge, "mn", "nm") == "mn ∧ nm"


  test "a composite operand is parenthesised where the formula needs it, flat where not":
    # Bug this guards: derived name was substituted bare, naming other objects.
    #   Meet of `a ∧ b` with `c` read `a ∧ b ∨ c`.
    #   Expansion of `p` by `L ∨ G` read `p ∧ L ∨ G★`.
    # Chain of one associative operator stays flat; any other binding wraps.
    check notationSubstituted(Operation.Wedge, "a ∧ b", "c") == "a ∧ b ∧ c"
    check notationSubstituted(Operation.Wedge, "a", "b ∧ c") == "a ∧ b ∧ c"
    check notationSubstituted(Operation.WedgeAnti, "a ∧ b", "c") == "(a ∧ b) ∨ c"
    check notationSubstituted(Operation.Wedge, "L ∨ G", "p") == "(L ∨ G) ∧ p"
    check notationSubstituted(Operation.WedgeAnti, "P ∨ Q", "R ∨ S") == "P ∨ Q ∨ R ∨ S"
    check notationSubstituted(Operation.Add, "a + b", "c") == "a + b + c"
    # Subtraction is not associative: both sides wrap.
    check notationSubstituted(Operation.Subtract, "a - b", "c") == "(a - b) - c"
    check notationSubstituted(Operation.Subtract, "a", "b - c") == "a - (b - c)"
    # Postfix binds tighter than anything: composite under it always wraps.
    check notationSubstituted(Operation.ExpandBulk, "p", "L ∨ G") == "p ∧ (L ∨ G)★"
    check notationSubstituted(Operation.Attitude, "a ∧ b", "unused") == "(a ∧ b)⊖"
    check notationSubstituted(Operation.DualWeight, "a + b", "unused") == "(a + b)☆"
    # Negation wraps composite, and negated name wraps under anything.
    check notationSubstituted(Operation.Negate, "a + b", "unused") == "−(a + b)"
    check notationSubstituted(Operation.Negate, "a", "unused") == "−a"
    check notationSubstituted(Operation.DualBulk, "−a", "unused") == "(−a)★"
    check notationSubstituted(Operation.Wedge, "−a", "b") == "(−a) ∧ b"
    # Projection binds `𝐧` twice, once by meet and once by star.
    check notationSubstituted(Operation.ProjectCentral, "p ∧ q", "a ∨ b") ==
        "a ∨ b ∨ (p ∧ q ∧ (a ∨ b)★)"
    check notationSubstituted(Operation.ProjectOrthogonal, "p", "G") == "G ∨ (p ∧ G☆)"
    # Postfix name is atomic, and name already wrapped is not wrapped again.
    check notationSubstituted(Operation.Wedge, "L⊖", "p") == "L⊖ ∧ p"
    check notationSubstituted(Operation.WedgeAnti, "(a ∧ b)", "c") == "(a ∧ b) ∨ c"
    check notationSubstituted(Operation.WedgeAnti, "(a ∧ b) ∧ (c ∧ d)", "e") ==
        "((a ∧ b) ∧ (c ∧ d)) ∨ e"
    # Name with spaces but no operator is atomic: reader's own label stays bare.
    check notationSubstituted(Operation.Wedge, "my point", "q") == "my point ∧ q"


  test "labels truncate and stay terminated":
    var storage: Label
    toChars("short", storage)
    check storage.toText == "short"
    toChars('x'.repeat(LABEL_MAX * 2), storage)
    check len(storage.toText) <= LABEL_MAX - 1
    check storage.toText.endsWith("…")  # Says it was shortened rather than reading whole.


  test "a truncated label never splits a character, whatever the buffer lands on":
    # Bug this pins: bytes were copied until buffer filled, so three-byte
    #     operator could be cut in half.
    #   Invalid tail reached browser as literal `%e2%8a` where glyph belonged.
    #     Nim's JS backend percent-escapes what it cannot decode.
    #     That is how it was found, in screenshot of objects list.
    #   Every offset is walked, so whichever byte of operator cut lands on is covered.
    #     Not just whichever one this test's own text happens to produce.
    for pad in 0..6:
      var storage: Label
      let text = 'x'.repeat(pad) & "∧∨⊖".repeat(LABEL_MAX)
      toChars(text, storage)
      let kept = storage.toText
      check kept.validateUtf8 == -1  # -1 is "valid throughout"; any other value is index.
      check kept.endsWith("…")
      check len(kept) <= LABEL_MAX - 1

    # Text that fits exactly is left alone: no mark, nothing dropped.
    var storage: Label
    let exact = "∧".repeat((LABEL_MAX - 1) div 3)
    toChars(exact, storage)
    check storage.toText == exact


  test "name keeps no blank that nobody sees, however object is given it":
    var scene = initScene()
    for (given, kept) in [
      ("  one   two ", "one two"), ("   ", ""), ("a ∧ b", "a ∧ b"), ("a\t b", "a b"),
      ("a\u00A0 b", "a\u00A0 b"),  # Browser draws this blank wherever it stands.
    ]:
      let handle = scene.addObject(POINTS[0], given, Ink.Rose)
      check scene.labelAt(handle).toText == kept
      scene.setLabelAt(handle, "x" & given & "y")
      check scene.labelAt(handle).toText == ("x" & given & "y").tidied
      check kept.tidied == kept


  # Every magnitude two front-ends show has to read same in both.
  #   Values most likely to break that are exact binary ties.
  #     Such is coefficient of 10.125 or 12345, which user can simply type.
  #   C rounds tie to even and JavaScript rounds it away from zero.
  #     So formatter that delegates to runtime disagrees with itself across backends.
  #   Measured before rule was stated here: 330 of 7000 values differed.
  const magnitudes = [
    0.0, 1.0, -1.0, 3.5, -2.0, 0.25, 1664.0, 1234567.0, 0.00012345, 1e-7, 1e7,
    99999.0, 0.099999, 123.456, -0.0001, 1e-5, 9.9999e-5, 1000.0, 999.95, 6.02e23,
    10.125, 12345.0, 0.125, 1.0005, 9999.6, -10.125, 2.5, 0.5, 1.5, 1012.5,
  ]


  test "magnitudes read the same whichever backend formats them":
    # Pinned as text rather than against reference backend supplies, because that is
    #   exactly what differs. These are what C's own `%.4g` writes, verified against it.
    check formatMagnitude(10.125) == "10.12"  # Tie, rounds to even.
    check formatMagnitude(-10.125) == "-10.12"
    check formatMagnitude(12345.0) == "1.234e+04"
    check formatMagnitude(0.125) == "0.125"
    check formatMagnitude(2.5) == "2.5"
    check formatMagnitude(1012.5) == "1012"  # Tie at fourth digit, rounds to even.
    check formatMagnitude(9999.6) == "1e+04"  # Rounding carries into another digit.
    check formatMagnitude(0.0) == "0"
    check formatMagnitude(-0.0) == "0"  # Sign on nothing reads as bug.


  test "magnitudesAgree: the browser's own formatter answers what C's does":
    # One rule, two mechanisms: desktop reaches C's `%.4g` through `snprintf`.
    #   Browser build has no runtime for it, so `formatMagnitude` states same rule in plain Nim.
    #   Only this test holds two together -- run it before changing either.
    #   Skipped on JS backend, which has no `snprintf` to compare against.
    #     Test above is what runs there, and it pins text rather than second mechanism.
    when not defined(js):
      for value in magnitudes:
        var
          storage: array[64, char]
          cursor = 0
        appendMagnitude(storage, cursor, value)
        check formatMagnitude(value) == storage.toText


  test "each power of two and of ten under 1e-300 reads as C writes it, down to least subnormal":
    # Fault: scale to four digits took power of ten past 1e308, which is infinite.
    #   So `5e-324` wrote `-.9223372036854775808e-323` under C.
    #   It threw `RangeError` on page (repository issue 970).
    # Domain: each power of two from 2^-1074 to 2^-1000, and of ten from 1e-323 to 1e-300.
    #   Of each sign, against C's `%.4g`.
    #   Text pinned for four, which page runs too.
    check formatMagnitude(5.0e-324) == "4.941e-324"
    check formatMagnitude(-5.0e-324) == "-4.941e-324"
    check formatMagnitude(2.2250738585072014e-308) == "2.225e-308"
    check formatMagnitude(1.0e-310) == "1e-310"
    when not defined(js):
      var tiny: seq[float]
      for k in 1000..1074: tiny.add pow(2.0, -float(k))
      for k in 300..323: tiny.add pow(10.0, -float(k))
      for value in tiny:
        for signed in [value, -value]:
          var
            storage: array[64, char]
            cursor = 0
          appendMagnitude(storage, cursor, signed)
          checkpoint &"{signed}"
          check formatMagnitude(signed) == storage.toText


  test "a magnitude within an ulp of a tie of four digits rounds as C rounds it":
    # Fault: product of value and power of ten rounded to exactly .5.
    #   So side of tie that value stood on was lost.
    #   `2.3335` read `2.334`, where C reads `2.333` (repository issue 1053).
    # Domain: tie `d.ddd5` of each 101st mantissa from 9999 down to 1000.
    #   Each at each seventh decade from 1e-323 to 1e300, of each sign, against C's `%.4g`.
    #   Beside each tie:
    #     Double on each side.
    #     Value 2^-41 and 2^-39 of it on each side, inside margin and out.
    #   Text pinned for eight, which page runs too:
    #     Two stand nearest any tie, within 1.1e-22 of it.
    #     One is exact tie.
    #     One stands under tie that carry to 1e-10 hides.
    const
      step_mantissa = 101
      step_decade = 7
      count_values = 90 * 90 * 7 * 2
        #  Count values compared: 90 mantissas, 90 decades, seven beside each tie, two signs.
    check formatMagnitude(2.3335) == "2.333"
    check formatMagnitude(-2.3335) == "-2.333"
    check formatMagnitude(0.0031905) == "0.003191"
    check formatMagnitude(8.7065e-311) == "8.707e-311"
    check formatMagnitude(4.3495e-273) == "4.35e-273"
    check formatMagnitude(4.6345e-42) == "4.635e-42"
    check formatMagnitude(9999.5) == "1e+04"
    check formatMagnitude(9.9995e-11) == "9.999e-11"
    when not defined(js):
      var count = 0
      for mantissa in countdown(9999, 1000, step_mantissa):
        for decade in countup(-323, 304, step_decade):
          let
            tie = parseFloat(&"{mantissa}5e{decade - 4}")
            bits = cast[uint64](tie)
            (inside, outside) = (pow(2.0, -41.0), pow(2.0, -39.0))
          for near in [
            cast[float](bits - 1), tie, cast[float](bits + 1), tie * (1.0 - inside),
            tie * (1.0 + inside), tie * (1.0 - outside), tie * (1.0 + outside),
          ]:
            for signed in [near, -near]:
              var
                storage: array[64, char]
                cursor = 0
              appendMagnitude(storage, cursor, signed)
              checkpoint &"{signed}"
              check formatMagnitude(signed) == storage.toText
              inc count
      check count == count_values


  test "multivectors print every term they carry, and nothing else":
    # Significant digits, not fixed decimal places.
    #   Whole number reads as one, and coefficient keeps only digits it actually carries.
    #   Basis elements are named as library's own `$` names them, which is what keeps two GUIs 1-1.
    check formatMultivectorString(initElement(Basis.scalar, 0.0)) == "0 𝟏"
    check formatMultivectorString(Position(x: 2, y: 0, z: -3).toMultivector) ==
        "2 𝐞₁ - 3 𝐞₃ + 1 𝐞₄"
    check formatMultivectorString(Position(x: 3.5, y: 0, z: 0).toMultivector) ==
        "3.5 𝐞₁ + 1 𝐞₄"
    check formatMultivectorString(initElement(Basis.scalar, 0.00012345)) == "0.0001234 𝟏"
    # Match every basis name against what library writes for that element on its own.
    #   Never trusted to table transcribed by hand.
    for b in Basis:
      let named = ($initElement(b, 1.0)).strip()
      check LUT_NAME_BY_BASIS[b] == named
    for i in 0..<SAMPLES:
      check kindSaid(POINTS[i]) == "point"
      check kindSaid(LINES[i]) == "line"
      check kindSaid(PLANES[i]) == "plane"
      # Attitude of line is its direction, which is point lying in horizon.
      check kindSaid(⊖LINES[i]) == "horizon point"
    check kindSaid(1.0 + POINTS[0]) == "mixed grade, nothing to draw"


  test "every basis element says a name of its own, with its digits apart":
    # Eye reads small digits, and ear would hear two of them as one number.
    var names: HashSet[string]
    for b in Basis:
      let said = basisSaid(LANGUAGE_DEFAULT, b)
      names.incl said
      if b notin [Basis.scalar, Basis.scalarAnti]:
        check said.len == 1 + 2 * int(b.grade)
        check "e" & said[1 .. ^1].replace(" ", "") == ($b).toLowerAscii
    check names.len == ord(Basis.high) + 1


  test "a multivector prints each coefficient that is not finite, and each term beside it":
    # Fault: infinite coefficient set floor of what prints at infinity.
    #   So `-inf 𝐞₁ + 1 𝐞₄` printed `0 𝟏` (repository issue 970).
    #   NaN never set floor, and printed.
    # Domain: each value that is not finite, at each basis element.
    #   Each stands beside 2 on another and rounding of 1e-12 on third.
    #     That rounding stands under billionth of finite largest.
    for b in Basis:
      let
        other = if b == Basis.E4: Basis.E1 else: Basis.E4
        third = if b == Basis.E2: Basis.E3 else: Basis.E2
      for (value, word) in [(Inf, "inf "), (-Inf, "inf "), (NaN, "nan ")]:
        let
          term = word & LUT_NAME_BY_BASIS[b]
          beside = "2 " & LUT_NAME_BY_BASIS[other]
          expected =
            if b < other: (if value < 0.0: "- " else: "") & term & " + " & beside
            else: beside & (if value < 0.0: " - " else: " + ") & term
          text = formatMultivectorString(
            initElement(b, value) + initElement(other, 2.0) + initElement(third, 1.0e-12))
        checkpoint &"{b} at {value}"
        check text == expected


  test "a value of no kind is named for what it is, and mixed grade only where it is mixed":
    # Fault: zero, scalar and antiscalar each read "mixed grade, nothing to draw".
    #   So dot of two points said it gave mixed grade (repository issue 970).
    for scale in [1.0e-6, 1.0, -3.0, 1.0e6]:
      check kindSaid(initElement(Basis.scalar, scale)) == "scalar, nothing to draw"
      check kindSaid(initElement(Basis.E1234, scale)) == "antiscalar, nothing to draw"
      check kindSaid(scale * (1.0 + POINTS[0])) == "mixed grade, nothing to draw"
      # Rounding on other grades, under billionth of largest, reads as grade it stands on.
      check kindSaid(initElement(Basis.scalar, scale) + (1.0e-12 * scale) * POINTS[0]) ==
          "scalar, nothing to draw"
    for zero in [0.0, -0.0]:
      check kindSaid(initElement(Basis.scalar, zero)) == "zero, nothing to draw"
    check kindSaid(applyOperation(Operation.Dot, POINTS[0], POINTS[1])) ==
        "scalar, nothing to draw"
    check kindSaid(applyOperation(Operation.Wedge, POINTS[0], POINTS[0])) ==
        "zero, nothing to draw"
    # Storyboard step `10_wedge_volume` stands for antiscalar, as record says.
    var seeded = initScene()
    addSeeds(seeded)
    for step in STEPS:
      if step.stem == "10_wedge_volume":
        check kindSaid(seeded.applyStep(step)) == "antiscalar, nothing to draw"


  test "a value that is not finite says so, and a subnormal one reads its grade and draws nothing":
    # Fault: value with NaN, infinite or subnormal coefficient read "zero, nothing to draw".
    #   So subnormal antiscalar said it was zero (repository issue 970, D5).
    for m in [initElement(Basis.scalar, NaN), initElement(Basis.E1234, NaN),
        initElement(Basis.scalar, Inf), initElement(Basis.E1234, -Inf),
        initElement(Basis.scalar, Inf) + POINTS[0], POINTS[0] + initElement(Basis.E1, NaN),
        LINES[0] + initElement(Basis.E12, Inf), PLANES[0] + initElement(Basis.E321, NaN)]:
      check kindSaid(m) == "not finite, nothing to draw"
    for scale in [1.0e-310, -1.0e-310, 5.0e-324]:
      check kindSaid(initElement(Basis.scalar, scale)) == "scalar, nothing to draw"
      check kindSaid(initElement(Basis.E1234, scale)) == "antiscalar, nothing to draw"
    check kindSaid(1.0e-310 * (1.0 + POINTS[0])) == "mixed grade, nothing to draw"
    # Subnormal object names its kind, and draws nothing, as `classify` gives it no kind.
    for i in 0..<SAMPLES:
      for (m, word) in [(POINTS[i], "point"), (LINES[i], "line"), (PLANES[i], "plane"),
          (⊖LINES[i], "horizon point")]:
        let tiny = 1.0e-310 * m
        check classify(tiny).isNone
        check kindSaid(tiny) == word & ", nothing to draw"


  test "a line a metre long prints the terms it carries, and no rounding beside them":
    # Its coefficients stand near 1e-12 one unit out, under library's absolute tolerance.
    #   Term prints against largest coefficient instead, as `classify` reads it.
    #     So line reads as line in panel rather than as zero.
    let
      metre = 1.0 / (1000.0 * KILOMETRES_PER_ASTRONOMICAL_UNIT)
      base = Position(x: 0.2512598425822558, y: 0.9679196720314863, z: 0.0)
      line = base.toMultivector ∧ (base + Direction(x: 0.0, y: 0.0, z: metre)).toMultivector
    check kindSaid(line) == "line"
    check formatMultivectorString(line) == "6.685e-12 𝐞₄₃ + 6.47e-12 𝐞₂₃ - 1.68e-12 𝐞₃₁"
    # Rounding under billionth of largest term stays unprinted, beside large term or small.
    let point = Position(x: 2, y: 0, z: -3).toMultivector
    check formatMultivectorString(point + initElement(Basis.E23, 1.0e-12)) ==
        "2 𝐞₁ - 3 𝐞₃ + 1 𝐞₄"
    check formatMultivectorString(line + initElement(Basis.E12, 1.0e-24)) ==
        "6.685e-12 𝐞₄₃ + 6.47e-12 𝐞₂₃ - 1.68e-12 𝐞₃₁"


  test "handlesCreated walks creation order, whatever order the handles fell in":
    # Arena reuses most recently freed handle.
    #   So handle order stops being creation order moment anything is removed.
    #   This is what save path walks, and what `born`-sorted list could not answer:
    #     Two objects added in one frame share reading.
    #     Replayed object's own born is stamped into future.
    var scene = initScene()
    for i in 0..<6:
      discard scene.addObject(POINTS[i], "p" & $i, inkCycled(i))
    scene.removeObject(4)
    scene.removeObject(1)
    let
      handle_first = scene.addObject(POINTS[6], "seventh", Ink.Rose)  # lands in handle 1
      handle_second = scene.addObject(POINTS[7], "eighth", Ink.Rose)  # lands in handle 4
    check handle_first == 1
    check handle_second == 4

    var handles: array[OBJECTS_MAX, int]
    let count = scene.handlesCreated(handles)
    check count == scene.len
    var labels: seq[string]
    for position in 0..<count:
      labels.add(scene.labelAt(handles[position]).toText)
    check labels == @["p0", "p2", "p3", "p5", "seventh", "eighth"]
    # Which is ordinals in order, and every one of them distinct.
    for position in 1..<count:
      check scene.orderAt(handles[position]) > scene.orderAt(handles[position-1])

    # Empty scene fills nothing rather than reporting handle that is not there.
    let empty = initScene()
    check empty.handlesCreated(handles) == 0


  test "handlesCreated orders a scrambled arena of hundreds, not just a handful":
    # Heapsort has cases insertion sort never exercised:
    #   Many objects, handles freed and refilled throughout.
    #   So ordinals sit nowhere near their handles.
    var scene = initScene()
    let count_wanted = min(OBJECTS_MAX, 300)
    for i in 0..<count_wanted:
      discard scene.addObject(POINTS[i mod SAMPLES], "p", Ink.Rose)
    var rng = initRand(7)
    for _ in 0 ..< count_wanted div 2:
      let handle = rng.rand(count_wanted - 1)
      if scene.isAlive(handle): scene.removeObject(handle)
    for i in 0 ..< count_wanted div 3:
      discard scene.addObject(POINTS[i mod SAMPLES], "r", Ink.Rose)
    var handles: array[OBJECTS_MAX, int]
    let count = scene.handlesCreated(handles)
    check count == scene.len
    for position in 1..<count:
      check scene.orderAt(handles[position]) > scene.orderAt(handles[position-1])


  test "a search finds each word in label or kind word, whatever its case":
    # List of five thousand is searched for one body by part of its name.
    #   It is searched for one kind by kind word too.
    #   Every word of search has to stand, each in either place.
    var scene = initScene()
    let
      jupiter = scene.addObject(POINTS[0], "Jupiter", Ink.Rose)
      moon = scene.addObject(POINTS[1], "Io", Ink.Rose)
      axis = scene.addObject(LINES[0], "m1", Ink.Rose)
      far = scene.addObject(⊖LINES[1], "m12", Ink.Rose)  # Horizon point.
      wall = scene.addObject(PLANES[0], "wall", Ink.Rose)
    check scene.isMatchingSearch(jupiter, "jup", LANGUAGE_DEFAULT)
    check scene.isMatchingSearch(jupiter, "PITER", LANGUAGE_DEFAULT)
    check not scene.isMatchingSearch(moon, "jup", LANGUAGE_DEFAULT)
    check scene.isMatchingSearch(axis, "line", LANGUAGE_DEFAULT)
    check scene.isMatchingSearch(wall, "Plane", LANGUAGE_DEFAULT)
    check scene.isMatchingSearch(far, "horizon", LANGUAGE_DEFAULT)
    check not scene.isMatchingSearch(jupiter, "horizon", LANGUAGE_DEFAULT)
    check scene.isMatchingSearch(far, "horizon m1", LANGUAGE_DEFAULT)
    check scene.isMatchingSearch(far, "  m12 \t point ", LANGUAGE_DEFAULT)
    check not scene.isMatchingSearch(axis, "horizon m1", LANGUAGE_DEFAULT)
    # Blank search answers every object, since list with nothing typed is whole list.
    for handle in [jupiter, moon, axis, far, wall]:
      check scene.isMatchingSearch(handle, "", LANGUAGE_DEFAULT)
      check scene.isMatchingSearch(handle, "  ", LANGUAGE_DEFAULT)
    # Fixed buffer desktop types into reads to its terminator, as string does to its end.
    var typed: array[LABEL_MAX, char]
    toChars("io", typed)
    check scene.isMatchingSearch(moon, typed, LANGUAGE_DEFAULT)
    check not scene.isMatchingSearch(jupiter, typed, LANGUAGE_DEFAULT)
    # Search of blanks alone narrows nothing, so front-end shows no count for it.
    check isSearching(typed)
    check isSearching(" io ")
    check not isSearching("")
    check not isSearching(" \t ")
    toChars("  ", typed)
    check not isSearching(typed)


  test "handlesMatching keeps creation order, and keeps the selection and edit row listed":
    # Handle order parts from creation order once anything is removed.
    #   List reads in creation order.
    #   Selection and row being edited stay under reader searching past them.
    var scene = initScene()
    for i in 0..<6:
      let parity = if i mod 2 == 0: "even" else: "odd"
      discard scene.addObject(POINTS[i], parity & $i, inkCycled(i))
    scene.removeObject(2)
    check scene.addObject(POINTS[6], "even6", Ink.Rose) == 2
    var handles: array[OBJECTS_MAX, int]
    proc labelled(scene: var Scene, handles: openArray[int], count: int): seq[string] =
      ## Read labels of first `count` handles filled, in order filled.
      for position in 0..<count: result.add(scene.labelAt(handles[position]).toText)
    var counts = scene.handlesMatching("EVEN", LANGUAGE_DEFAULT, handles, [])
    check scene.labelled(handles, counts.count_shown) == @["even0", "even4", "even6"]
    check counts.count_matched == 3
    # Kept rows sit where they sit without search, whatever order they were picked in.
    #   Kept row that matches anyway is counted once, as match.
    counts = scene.handlesMatching("even", LANGUAGE_DEFAULT, handles, [5, 1, 4, 1])
    check scene.labelled(handles, counts.count_shown) ==
        @["even0", "odd1", "even4", "odd5", "even6"]
    check counts.count_matched == 3
    # Nothing matched, and kept rows still stand: count matched is what says so.
    counts = scene.handlesMatching("nothing here", LANGUAGE_DEFAULT, handles, [3])
    check scene.labelled(handles, counts.count_shown) == @["odd3"]
    check counts.count_matched == 0
    check scene.handlesMatching("", LANGUAGE_DEFAULT, handles, []) ==
        (count_shown: scene.len, count_matched: scene.len)
    check scene.handlesMatching("nothing here", LANGUAGE_DEFAULT, handles, []) ==
        (count_shown: 0, count_matched: 0)


  test "revisionPlacingAt stamps the handle an edit touched, and every handle after a restore":
    # Front-end re-places only handles stamped past what it holds.
    #   So stamp must move for exactly handles whose placing inputs did.
    var scene = initScene()
    for i in 0..<4: discard scene.addObject(POINTS[i], "p" & $i, inkCycled(i))
    let revision_built = scene.revision
    for handle in 0..<4: check scene.revisionPlacingAt(handle) <= revision_built
    scene.setGeometryAt(2, POINTS[5])
    check scene.revisionPlacingAt(2) == scene.revision
    for handle in [0, 1, 3]: check scene.revisionPlacingAt(handle) < scene.revision
    # Ink and visibility change nothing about placement.
    scene.setInk(1, Ink.Rose)
    scene.setVisible(3, false)
    for handle in [0, 1, 3]: check scene.revisionPlacingAt(handle) < scene.revision
    # Restore may change any handle, so every live one is stamped at new revision.
    var snapshot = initScene()
    for i in 0..<3: discard snapshot.addObject(POINTS[i+5], "s" & $i, inkCycled(i))
    scene.restoreFrom(snapshot)
    check scene.len == 3
    for handle in 0..<3: check scene.revisionPlacingAt(handle) == scene.revision


  test "restoreFrom lands on a revision no earlier state carried":
    # Assignment restored snapshot's own revision.
    #   Bump after it landed on very number of edit being undone.
    #   So front-end holding meshes on it drew undone object until camera moved.
    #   Measured on built page.
    var scene = initScene()
    discard scene.addObject(POINTS[0], "a", Ink.Rose)
    let snapshot = scene
    discard scene.addObject(POINTS[1], "b", Ink.Rose)
    let revision_edit = scene.revision
    scene.restoreFrom(snapshot)
    check scene.len == 1
    check scene.revision > revision_edit
    # And from snapshot ahead of live scene, past that snapshot's own.
    var ahead = snapshot
    for i in 0..<5: discard ahead.addObject(POINTS[i], "x" & $i, Ink.Rose)
    scene.restoreFrom(ahead)
    check scene.len == 6
    check scene.revision > ahead.revision
    check scene.revision > revision_edit


  # Where versions 2 to 5 wrote `Rose`: one past today's.
  #   Palette then held retired structural ink `Algebra` at ordinal 7 before every hue.
  #   See `scene.upgradedFrom5`.
  const
    ordinal_ink_rose_v5 = ord(Ink.Rose) + 1
    ordinal_ink_algebra_v5 = 7

  proc savedWith(ordinal: int, radius = RADIUS_OBJECT_DEFAULT): ObjectSaved =
    ## Build object differing from its neighbours only in palette index and radius.
    ##   Two fields version boundaries have ever changed and kept.
    ##   Radius defaults, since most cases care about palette alone.
    ObjectSaved(
      ink_ordinal: ordinal,
      is_visible: true,
      label: "x",
      geometry: POINTS[0],
      radius: radius,
    )


  test "an object already at this version is carried up unchanged":
    # Chain has to be no-op on file this build wrote.
    #   Else every save/load round trip quietly rewrites something.
    for ordinal in ord(Ink.low)..ord(Ink.high):
      let carried = objectUpgraded(savedWith(ordinal), VERSION_SCENE)
      check carried.isSome
      check carried.get.ink_ordinal == ordinal
      check carried.get.is_visible
      check carried.get.label == "x"
      check carried.get.geometry =~ POINTS[0]
      check carried.get.radius == RADIUS_OBJECT_DEFAULT
    # And ordinal no palette answers to is refused rather than clamped into one.
    check objectUpgraded(savedWith(ord(Ink.high) + 1), VERSION_SCENE).isNone
    check objectUpgraded(savedWith(-1), VERSION_SCENE).isNone
    # Radius this build keeps is whatever file said, so long as it could draw something.
    #   Past most that editor gives it stops there: infinite one left horizon without number.
    check objectUpgraded(savedWith(0, 2.5), VERSION_SCENE).get.radius == 2.5
    for radius in [RADIUS_OBJECT_MOST, 1.0e300, Inf]:
      check objectUpgraded(savedWith(0, radius), VERSION_SCENE).get.radius == RADIUS_OBJECT_MOST
    check objectUpgraded(savedWith(0, 0.0), VERSION_SCENE).isNone
    check objectUpgraded(savedWith(0, -1.0), VERSION_SCENE).isNone
    check objectUpgraded(savedWith(0, NaN), VERSION_SCENE).isNone


  test "a version-3 object is given the radius version 3 drew everything at":
    # Version 3 wrote no radius, so whatever reader had in field is overwritten, not trusted.
    #   Parser passing garbage or zero there must still land on default.
    for stale in [0.0, -1.0, 7.0, NaN]:
      let carried = objectUpgraded(savedWith(ordinal_ink_rose_v5, stale), 3'u8)
      check carried.isSome
      check carried.get.radius == RADIUS_OBJECT_DEFAULT
      check carried.get.ink_ordinal == ord(Ink.Rose)
    # Same for every older version: radius joins chain at its boundary, once.
    for version in VERSION_SCENE_LEAST..<VERSION_SCENE_RADIUS:
      check not isCarryingRadius(version)
      # First hue in each version's own palette; see `ordinal_ink_rose_v5`.
      let ordinal = if version == 1'u8: ORDINAL_INK_CATEGORICAL_V1 else: ordinal_ink_rose_v5
      check objectUpgraded(savedWith(ordinal, 0.0), version).get.radius == RADIUS_OBJECT_DEFAULT
    check isCarryingRadius(VERSION_SCENE)


  test "only versions 5 and 6 carry a shines byte, and this build writes none":
    # Byte is skipped on reading and nothing is carried from it.
    #   So whole of what version pair means is which offsets bytes after it parse from.
    #   See `encodeSceneFile`.
    for version in VERSION_SCENE_LEAST..<VERSION_SCENE_SHINE:
      check not isCarryingShine(version)
    for version in VERSION_SCENE_SHINE..VERSION_SCENE_SHINE_LAST:
      check isCarryingShine(version)
      check objectUpgraded(savedWith(ordinal_ink_rose_v5), version).isSome
    check not isCarryingShine(VERSION_SCENE)
    check VERSION_SCENE > VERSION_SCENE_SHINE_LAST


  test "a version-5 hue past the retired debug ink moves one down, and that ink is refused":
    # Version 6 dropped structural `Algebra` from palette.
    #   Ordinals past it shift, and ones before it stand.
    #   Byte naming ink no build ever assigned is corrupt.
    for ordinal in 0..<ordinal_ink_algebra_v5:
      check objectUpgraded(savedWith(ordinal), 5'u8).get.ink_ordinal == ordinal
    check objectUpgraded(savedWith(ordinal_ink_algebra_v5), 5'u8).isNone
    for ordinal in ordinal_ink_algebra_v5 + 1 .. ord(Ink.high) + 1:
      check objectUpgraded(savedWith(ordinal), 5'u8).get.ink_ordinal == ordinal - 1
    check objectUpgraded(savedWith(ordinal_ink_rose_v5), 5'u8).get.ink_ordinal == ord(Ink.Rose)
    # Past what version 5 could name is refused, as ever.
    check objectUpgraded(savedWith(ord(Ink.high) + 2), 5'u8).isNone


  test "a version-2 object needs nothing doing to it but is walked all the same":
    # Version 2 and 3 differ only in what object *sequence* promises.
    #   So object's own fields come through untouched -- and must not be folded by version-1 step.
    #   Compared field by field rather than through `==`.
    #     `Multivector` makes it compile error on purpose.
    #   Geometry is checked with approximate operator.
    # Palette ordinals are version 5's, one past today's beyond retired ink.
    #   So both walks land on same hue only where they start from what each wrote.
    for ordinal in ord(Ink.low) .. ord(Ink.high) + 1:
      if ordinal == ordinal_ink_algebra_v5: continue
      let
        today = if ordinal > ordinal_ink_algebra_v5: ordinal - 1 else: ordinal
        from_two = objectUpgraded(savedWith(ordinal), 2'u8)
        from_three = objectUpgraded(savedWith(today), VERSION_SCENE)
      check from_two.isSome
      check from_three.isSome
      check from_two.get.ink_ordinal == today
      check from_two.get.ink_ordinal == from_three.get.ink_ordinal
      check from_two.get.is_visible == from_three.get.is_visible
      check from_two.get.label == from_three.get.label
      check from_two.get.geometry =~ from_three.get.geometry


  test "a version-1 object is carried onto today's palette, hue by hue":
    # Version 1 had no `Invalid` and three more hues.
    #   So every ordinal it could hold is walked here rather than only two ends.
    for ordinal in 0..<ORDINAL_INK_CATEGORICAL_V1:
      # Structural inks are unmoved to this day.
      let carried = objectUpgraded(savedWith(ordinal), 1'u8)
      check carried.isSome
      check carried.get.ink_ordinal == ordinal
    for step in 0..<8:
      # Its eight hues all land on hue -- never on `Invalid`, never off end.
      let carried = objectUpgraded(savedWith(ORDINAL_INK_CATEGORICAL_V1 + step), 1'u8)
      check carried.isSome
      let ink = Ink(carried.get.ink_ordinal)
      check ink == inkCycled(step)
      check ink != Ink.Invalid
      check ink in inkCategorical(0)..inkCategorical(COUNT_INK_CATEGORICAL - 1)
    # Deliberately *not* pinned to fixed shift from version 1's own start.
    #   Structural ink reserved since moves every hue along by one more while leaving fold correct.
    #     That ink is `Invalid`, then `Algebra`.
    #   So such assertion fails on legitimate palette change and catches no real fault.
    #   Where each hue lands is stated above, through `inkCycled`.
    #     That is what fold actually promises.
    # Ordinals version 1 could never have written are corrupt file, not another hue.
    check objectUpgraded(savedWith(ORDINAL_INK_HIGH_V1 + 1), 1'u8).isNone
    check objectUpgraded(savedWith(-1), 1'u8).isNone
    # Everything that is not palette rides through whole chain untouched.
    let carried = objectUpgraded(savedWith(ORDINAL_INK_HIGH_V1), 1'u8)
    check carried.get.label == "x"
    check carried.get.geometry =~ POINTS[0]


  test "a version outside what this build reads is refused by the chain itself":
    # Guard lives with walk rather than only at each call site.
    #   Caller may forget to check `isSceneVersionReadable`.
    #     It still cannot get half-upgraded object.
    check objectUpgraded(savedWith(ord(Ink.Rose)), 0'u8).isNone
    check objectUpgraded(savedWith(ord(Ink.Rose)), VERSION_SCENE + 1'u8).isNone
    for version in VERSION_SCENE_LEAST..VERSION_SCENE:
      check isSceneVersionReadable(version)
      # First hue in each version's own palette; see `ordinal_ink_rose_v5`.
      let ordinal =
        if version == 1'u8: ORDINAL_INK_CATEGORICAL_V1
        elif version < VERSION_SCENE: ordinal_ink_rose_v5
        else: ord(Ink.Rose)
      check objectUpgraded(savedWith(ordinal), version).isSome


  test "bornReplaying staggers an arrival in order and never runs past the cap":
    const clock = 12.5
    # Handful of objects get full beat: legible, and short enough to still overlap.
    check bornReplaying(0, 4, clock) =~ clock
    for index in 1..<4:
      check bornReplaying(index, 4, clock) =~ clock + float(index) * SECONDS_REPLAY_STEP
    # Single object arriving alone has nothing to stagger against.
    check bornReplaying(0, 1, clock) =~ clock
    # However many arrive, last of them lands within cap -- and in order.
    for count in 1..OBJECTS_MAX:
      var previous = low(float)
      for index in 0..<count:
        let born = bornReplaying(index, count, clock)
        check born > previous
        check born >= clock
        previous = born
      check previous - clock <= SECONDS_REPLAY_WHOLE + TOLERANCE_TEST
    # And beat only ever shortens to make that fit, never lengthens.
    check bornReplaying(1, OBJECTS_MAX, clock) - clock < SECONDS_REPLAY_STEP


  test "replayFrom restamps a whole scene into an arrival, in creation order":
    # What opening scene and demo preset both go through:
    #   Built all at once, then handed to reader as construction it is.
    #   Handle order is scrambled first.
    #     So this pins that restamp follows creation order rather than arena's layout.
    var scene = initScene()
    for i in 0..<5:
      discard scene.addObject(POINTS[i], "p" & $i, inkCycled(i), 99.0)
    scene.removeObject(1)
    let handle_late = scene.addObject(POINTS[5], "late", Ink.Rose, 99.0)
    check handle_late == 1

    const clock = 7.5
    scene.replayFrom(clock)
    var handles: array[OBJECTS_MAX, int]
    let count = scene.handlesCreated(handles)
    check count == 5
    check scene.bornAt(handles[0]) =~ clock
    for position in 1..<count:
      check scene.bornAt(handles[position]) > scene.bornAt(handles[position-1])
    check scene.labelAt(handles[count-1]).toText == "late"
    check scene.bornAt(handles[count-1]) - clock <= SECONDS_REPLAY_WHOLE + TOLERANCE_TEST
    # Same beat file of this size would arrive on -- one rule, not two.
    for position in 0..<count:
      check scene.bornAt(handles[position]) =~ bornReplaying(position, count, clock)

    # Empty scene has nothing to restamp and must not fall over reaching for handle zero.
    var empty = initScene()
    empty.replayFrom(clock)
    check empty.len == 0


  test "the opening scene arrives as a replay rather than all at once":
    # Startup seeds are construction somebody else made, exactly as loaded file is.
    #   So both front-ends stagger them.
    #   `addSeeds` itself deliberately does not.
    #     `runStoryboard` calls it too and sweeps each step on clock of its own.
    const clock = 4.0
    var placed = initScene()
    addSeeds(placed, clock)
    for handle in 0..<placed.len:
      check placed.bornAt(handle) == clock  # Untouched by constructor itself.

    var opened = initScene()
    addSeeds(opened, clock)
    opened.replayFrom(clock)
    check opened.len >= 2
    for handle in 1..<opened.len:
      check opened.bornAt(handle) > opened.bornAt(handle - 1)
    # Still on screen quickly.
    #   Opening scene reader waits through is worse opening scene than one that simply appeared.
    check opened.bornAt(opened.len - 1) - clock <= SECONDS_REPLAY_WHOLE + TOLERANCE_TEST


  test "a replay stamp in the future draws its object at no size yet":
    # What makes stagger visible rather than merely recorded:
    #   `mesh.animationProgress` reads born clock has not reached as zero progress.
    #   So object waiting its turn is drawn at nothing and grows in when its beat arrives.
    const clock = 3.0
    let born_second = bornReplaying(1, 4, clock)
    check animationProgress(clock, born_second) == 0.0
    check animationProgress(born_second, born_second) == 0.0
    check animationProgress(born_second + ANIMATION_SECONDS, born_second) == 1.0
    check animationProgress(clock, bornReplaying(0, 4, clock)) == 0.0


  test "the tips of save and load name the extension saved, and each one read":
    # Tips are words of their own, so format's extensions reach them only through here.
    check EXTENSION_SCENE in said(TipMenuSaveScene)
    for extension in EXTENSIONS_SCENE_READ:
      checkpoint extension
      check extension in said(TipMenuLoadScene)


  # Saving and loading name filesystem, which browser has none of.
  #   `scene.nim` declares that pair for desktop backend alone, so their tests are guarded to match.
  #   Every other invariant in this suite holds on both backends and is checked on both.
  when not defined(js):
    test "a load raises the revision, so nothing keyed on the last scene stands":
      # Fault: load assigned scene it read over live one, so revision fell to that scene's own.
      #   List and placements of window key on it, and two files of one size gave them one key.
      var original = initScene()
      for index in 0..2: discard original.addObject(POINTS[index], "a", Ink.Rose)
      let path = getTempDir() / "visualiser_suite_scene_revision.pgascene"
      check saveScene(original, path, LANGUAGE_DEFAULT).contains("Saved 3")
      defer: removeFile(path)

      var
        live = initScene()
        revision = live.revision
      for _ in 1..3:
        check loadScene(live, path, LANGUAGE_DEFAULT).contains("Loaded 3")
        check live.revision > revision
        for handle, _ in live.pairs: check live.revisionPlacingAt(handle) > revision
        revision = live.revision

      # File that is refused leaves scene at its revision, which panel reads as nothing loaded.
      check loadScene(live, path & ".absent", LANGUAGE_DEFAULT).contains("No such file")
      check live.revision == revision


    test "save then load reproduces every live object, compacting freed handles":
      var original = initScene()
      discard original.addObject(POINTS[0], "a", Ink.Rose)
      discard original.addObject(POINTS[1], "bb", Ink.Jade, radius = 0.6)
      let handle_doomed = original.addObject(POINTS[2], "doomed", Ink.Olive)
      original.removeObject(handle_doomed)  # leaves hole fresh load must not reproduce
      let handle_last = original.addObject(POINTS[3], "d", Ink.Cobalt)
      original.setVisible(handle_last, false)

      let path = getTempDir() / "visualiser_suite_scene.pgascene"
      check saveScene(original, path, LANGUAGE_DEFAULT).contains("Saved 3")
      defer: removeFile(path)

      var loaded = initScene()
      discard loaded.addObject(POINTS[9], "stale", Ink.Cobalt)  # load must replace, not merge
      check loadScene(loaded, path, LANGUAGE_DEFAULT).contains("Loaded 3")
      check loaded.inkNext == inkCycled(3)  # Next object does not repeat first hue.
      check loaded.len == 3

      # Freed handle 2 is compacted away: loaded objects land at handles 0, 1, 2 in save order.
      check loaded[0].geometry =~ POINTS[0]
      check loaded[0].label.toText == "a"
      check loaded[0].ink == Ink.Rose
      check loaded[0].isVisible
      check loaded[0].born == 0.0  # dawn of time, not mid-appear-in-animation
      check loaded[0].radius == RADIUS_OBJECT_DEFAULT

      check loaded[1].geometry =~ POINTS[1]
      check loaded[1].label.toText == "bb"
      check loaded[1].ink == Ink.Jade
      check loaded[1].isVisible
      check loaded[1].radius == 0.6

      check loaded[2].geometry =~ POINTS[3]
      check loaded[2].label.toText == "d"
      check loaded[2].ink == Ink.Cobalt
      check not loaded[2].isVisible


    test "a scene saved as .pgascene loads again as .rgascene, as older builds named it":
      # Desktop reads by path, and extension decides nothing.
      #   File older build saved, under its old extension, opens as one this build saves.
      var original = initScene()
      discard original.addObject(POINTS[0], "a", Ink.Rose)
      discard original.addObject(POINTS[1], "b", Ink.Jade)
      let
        path_new = getTempDir() / "visualiser_suite_scene_named.pgascene"
        path_old = getTempDir() / "visualiser_suite_scene_named.rgascene"
      check saveScene(original, path_new, LANGUAGE_DEFAULT).contains("Saved 2")
      defer: removeFile(path_new)
      copyFile(path_new, path_old)
      defer: removeFile(path_old)

      var loaded = initScene()
      check loadScene(loaded, path_old, LANGUAGE_DEFAULT).contains("Loaded 2")
      check loaded.len == 2
      check loaded[0].label.toText == "a"
      check loaded[1].label.toText == "b"
      check loaded[1].geometry =~ POINTS[1]


    test "a scene saves with the magic PGAS, and one that opens with RGAS still loads":
      # Fault: each scene saved opened with `RGAS`, old name of project (repository issue 978).
      #   Architect ruled on rename that tools write new name and readers take old one
      #   (repository issue 946). Bytes after magic did not change.
      var original = initScene()
      discard original.addObject(POINTS[0], "a", Ink.Rose)
      discard original.addObject(POINTS[1], "b", Ink.Jade)
      let
        path_new = getTempDir() / "visualiser_suite_scene_magic.pgascene"
        path_old = getTempDir() / "visualiser_suite_scene_magic_old.pgascene"
      check saveScene(original, path_new, LANGUAGE_DEFAULT).contains("Saved 2")
      defer: removeFile(path_new)
      let bytes = readFile(path_new)
      check bytes[0..<4] == "PGAS"
      writeFile(path_old, "RGAS" & bytes[4..^1])
      defer: removeFile(path_old)
      for path in [path_new, path_old]:
        var loaded = initScene()
        check loadScene(loaded, path, LANGUAGE_DEFAULT).contains("Loaded 2")
        check loaded.len == 2
        check loaded[0].label.toText == "a"
        check loaded[1].geometry =~ POINTS[1]


    test "a scene loads under each magic read, and is refused under each change of one byte":
      # Domain of magic, whole: each magic read loads.
      #   Each change of one byte of one that is no magic read is refused.
      #   Stated here, not read off `scene`, so list there is held.
      const
        magics_read = ["PGAS", "RGAS"]  #  List magics reader takes: name PGA, and name before it.
        changes_refused = 2 * 4 * 255 - 2
          #  Count changes of one byte of each magic read that read none: P and R swap twice.
      var original = initScene()
      discard original.addObject(POINTS[0], "a", Ink.Rose)
      let
        path_saved = getTempDir() / "visualiser_suite_scene_magic_saved.pgascene"
        path_changed = getTempDir() / "visualiser_suite_scene_magic_changed.pgascene"
      check saveScene(original, path_saved, LANGUAGE_DEFAULT).contains("Saved 1")
      defer: removeFile(path_saved)
      defer: removeFile(path_changed)
      let body = readFile(path_saved)[4..^1]
      var refused = 0
      for magic in magics_read:
        writeFile(path_changed, magic & body)
        var loaded = initScene()
        check loadScene(loaded, path_changed, LANGUAGE_DEFAULT).contains("Loaded 1")
        for at in 0..<len(magic):
          for code in 0..255:
            var changed = magic
            changed[at] = char(code)
            if changed in magics_read: continue
            writeFile(path_changed, changed & body)
            var kept = initScene()
            discard kept.addObject(POINTS[1], "keep", Ink.Jade)
            let told = loadScene(kept, path_changed, LANGUAGE_DEFAULT)
            if told.contains("not a scene file") and kept.len == 1:
              inc refused
      check refused == changes_refused


    test "every multi-byte field is written little-endian, whatever the host":
      # Bytes themselves, not round trip.
      #   Round trip passes on any byte order as long as one build writes and reads it.
      #   Second implementation of this format is browser scripts.
      #     It hands `DataView` explicit `true` at every call.
      #     It cannot be asked what desktop felt like doing.
      #   Pinning layout here is what keeps two from drifting apart on host that is not
      #       little-endian.
      var
        scene = initScene()
        geometry: Multivector
      geometry[Basis.low] = 2.0  # `0x4000000000000000`, whose bytes are unambiguous either way
      discard scene.addObject(geometry, "e", Ink.Rose)
      let path = getTempDir() / "visualiser_suite_scene_endian.pgascene"
      check saveScene(scene, path, LANGUAGE_DEFAULT).contains("Saved 1")
      defer: removeFile(path)

      let bytes = readFile(path)
      check bytes[0..<len(MAGIC_SCENE)] == MAGIC_SCENE
      check uint8(bytes[len(MAGIC_SCENE)]) == VERSION_SCENE

      # Object count, four bytes straight after magic, version and basis count.
      let start_count = len(MAGIC_SCENE) + 2
      check uint8(bytes[start_count]) == 1'u8
      for offset in 1..3: check uint8(bytes[start_count+offset]) == 0'u8

      # First coefficient, past these:
      #   Count, and this object's ink, visibility, label length and one byte of label itself.
      let start_first = start_count + 4 + 3 + 1
      check uint8(bytes[start_first+6]) == 0x00'u8
      check uint8(bytes[start_first+7]) == 0x40'u8  # High byte last: little-endian.


    test "empty scene round-trips":
      let
        original = initScene()
        path = getTempDir() / "visualiser_suite_scene_empty.pgascene"
      check saveScene(original, path, LANGUAGE_DEFAULT).contains("Saved 0")
      defer: removeFile(path)

      var loaded = initScene()
      discard loaded.addObject(POINTS[0], "will be cleared", Ink.Rose)
      check loadScene(loaded, path, LANGUAGE_DEFAULT).contains("Loaded 0")
      check loaded.len == 0


    test "loading a foreign file leaves scene untouched and reports why":
      var scene = initScene()
      discard scene.addObject(POINTS[0], "keep", Ink.Rose)
      let path = getTempDir() / "visualiser_suite_scene_bogus.pgascene"
      writeFile(path, "not a scene file at all")
      defer: removeFile(path)

      check loadScene(scene, path, LANGUAGE_DEFAULT).contains("not a scene file")
      check scene.len == 1
      check scene[0].label.toText == "keep"


    test "loading a file saved under a different PGA dimension is rejected":
      var scene = initScene()
      discard scene.addObject(POINTS[0], "keep", Ink.Rose)
      let path = getTempDir() / "visualiser_suite_scene_wrongbasis.pgascene"
      writeFile(path, "RGAS" & char(2) & char(99))  # no build here carries 99 basis terms
      defer: removeFile(path)

      check loadScene(scene, path, LANGUAGE_DEFAULT).contains("different PGA dimension")
      check scene.len == 1


    proc encodeSceneFile(version: uint8, saved: seq[(int, bool, string, Multivector)]): string =
      ## Build bytes of scene file by hand, at whatever version is asked for.
      ##   Hand-built rather than saved by this build.
      ##     Point of cases below is to read version this build can no longer *write*.
      ##     Asking `saveScene` for one would only ever produce today's.
      ##     Reading it exercised would be its own writing spelled backwards.
      ##   Ink is taken as raw ordinal for same reason.
      ##     Old file's ordinals name enum that is gone.
      # Magic as such file holds: builds before name PGA wrote `RGAS` at each older version.
      result = (if version < VERSION_SCENE: "RGAS" else: MAGIC_SCENE) & char(version) &
          char(ord(Basis.high) + 1)
      var
        count = uint32(len(saved))
        count_bytes = newString(4)
      littleEndian32(addr count_bytes[0], addr count)
      result &= count_bytes
      for (ordinal, is_visible, label, geometry) in saved:
        result &= char(ordinal) & char(ord(is_visible)) & char(len(label)) & label
        for b in Basis:
          var
            coefficient = geometry[b]
            bytes = newString(8)
          littleEndian64(addr bytes[0], addr coefficient)
          result &= bytes
        # Radius only from version that carries one; older bytes stop at geometry.
        if isCarryingRadius(version):
          var
            radius = 2.0 * RADIUS_OBJECT_DEFAULT
            bytes = newString(8)
          littleEndian64(addr bytes[0], addr radius)
          result &= bytes
        # Shine byte only from version that carries one, set so reader can tell.
        if isCarryingShine(version): result &= char(1)


    test "a scene file from before the palette changed is read, not refused":
      # Object's ink is stored as `Ink`'s own ordinal, and reserving `Invalid` renumbered that enum.
      #   Version-1 file's bytes name different colours now.
      #   Reading it through palette it was written under is what keeps somebody's scene.
      #   Three hues that no longer exist fold onto ones that do.
      #     That is recoverable wrong colour rather than unrecoverable refusal.
      var scene = initScene()
      discard scene.addObject(POINTS[9], "replaced", Ink.Rose)
      let path = getTempDir() / "visualiser_suite_scene_v1.rgascene"
      writeFile(path, encodeSceneFile(1'u8, @[
        (4, true, "grid-hued", POINTS[0]),  # Structural ink, unmoved between palettes.
        (7, true, "was rose", POINTS[1]),  # First categorical hue of old palette.
        (11, false, "was cobalt", POINTS[2]),
        (13, true, "was magenta", POINTS[3]),  # Retired; folds onto hue that survives.
      ]))
      defer: removeFile(path)

      check loadScene(scene, path, LANGUAGE_DEFAULT).contains("Loaded 4")
      check scene.len == 4
      check scene[0].ink == Ink.Grid
      check scene[1].ink == Ink.Rose
      check scene[2].ink == Ink.Cobalt
      check scene[3].ink == inkCycled(13 - ORDINAL_INK_CATEGORICAL_V1)
      # Everything but colour of retired hue comes back exactly.
      for handle in 0..<4:
        check scene[handle].geometry =~ POINTS[handle]
      check scene[1].label.toText == "was rose"
      check scene[1].isVisible
      check not scene[2].isVisible


    test "a version-2 file's hues come down past the retired debug ink, nothing folded":
      # Version 2 and 3 differ only in what object *sequence* promises.
      #   So version-2 file's ordinals must not be folded through version-1 rule.
      #   They are version 5's, one past today's beyond retired `Algebra` ink.
      #   `upgradedFrom5` alone takes them down.
      var scene = initScene()
      let path = getTempDir() / "visualiser_suite_scene_v2.rgascene"
      writeFile(
        path,
        encodeSceneFile(
          2'u8,
          @[
            (ord(Ink.Grid), true, "structural", POINTS[0]),
            (ord(Ink.Rose) + 1, true, "first hue", POINTS[1]),
            (ord(Ink.Cobalt) + 1, false, "last hue", POINTS[2]),
          ],
        ),
      )
      defer: removeFile(path)

      check loadScene(scene, path, LANGUAGE_DEFAULT).contains("Loaded 3")
      check scene[0].ink == Ink.Grid
      check scene[1].ink == Ink.Rose
      check scene[2].ink == Ink.Cobalt
      check not scene[2].isVisible


    test "a version-3 file is read with every object at the default radius":
      # Version 3 stopped at geometry.
      #   So bytes run straight from one object's last coefficient into next object's ink.
      #   Reading radius there would parse whole rest of file from wrong offset.
      var scene = initScene()
      let path = getTempDir() / "visualiser_suite_scene_v3.rgascene"
      writeFile(
        path,
        encodeSceneFile(
          3'u8,
          @[
            (ord(Ink.Rose), true, "first", POINTS[0]),
            (ord(Ink.Cobalt), false, "second", POINTS[1]),
          ],
        ),
      )
      defer: removeFile(path)

      check loadScene(scene, path, LANGUAGE_DEFAULT).contains("Loaded 2")
      check scene[0].radius == RADIUS_OBJECT_DEFAULT
      check scene[1].radius == RADIUS_OBJECT_DEFAULT
      check scene[1].geometry =~ POINTS[1]
      check scene[1].label.toText == "second"
      check not scene[1].isVisible
      # And today's file carries radius through, wherever writer put it.
      let path_now = getTempDir() / "visualiser_suite_scene_v4.pgascene"
      writeFile(
        path_now,
        encodeSceneFile(
          VERSION_SCENE,
          @[
            (ord(Ink.Rose), true, "sized", POINTS[0]),
          ],
        ),
      )
      defer: removeFile(path_now)
      check loadScene(scene, path_now, LANGUAGE_DEFAULT).contains("Loaded 1")
      check scene[0].radius == 2.0 * RADIUS_OBJECT_DEFAULT
      # Version-4 file stops at radius, and bytes parse from right offset.
      let path_four = getTempDir() / "visualiser_suite_scene_v4_only.rgascene"
      writeFile(
        path_four,
        encodeSceneFile(
          4'u8,
          @[
            (ord(Ink.Rose), true, "sized", POINTS[0]),
            (ord(Ink.Cobalt), false, "second", POINTS[1]),
          ],
        ),
      )
      defer: removeFile(path_four)
      check loadScene(scene, path_four, LANGUAGE_DEFAULT).contains("Loaded 2")
      check scene[0].radius == 2.0 * RADIUS_OBJECT_DEFAULT
      check not scene[1].isVisible
      # Version-6 file carries shines byte after radius: skipped.
      #   Every object after it still parses from right offset.
      #   That is whole of what reading it costs.
      let path_six = getTempDir() / "visualiser_suite_scene_v6_shine.rgascene"
      writeFile(
        path_six,
        encodeSceneFile(
          VERSION_SCENE_SHINE_LAST,
          @[
            (ord(Ink.Rose), true, "shone", POINTS[0]),
            (ord(Ink.Cobalt), false, "second", POINTS[1]),
          ],
        ),
      )
      defer: removeFile(path_six)
      check loadScene(scene, path_six, LANGUAGE_DEFAULT).contains("Loaded 2")
      check scene[0].radius == 2.0 * RADIUS_OBJECT_DEFAULT
      check scene[1].label.toText == "second"
      check scene[1].geometry =~ POINTS[1]
      check not scene[1].isVisible


    test "a file from a version this build predates is refused rather than guessed at":
      # Floor never rises, so only ceiling can refuse.
      #   Later format may mean anything at all by these bytes.
      #   There is nothing honest to do but say so.
      var scene = initScene()
      discard scene.addObject(POINTS[0], "keep", Ink.Rose)
      let path = getTempDir() / "visualiser_suite_scene_ahead.pgascene"
      writeFile(
        path,
        encodeSceneFile(
          VERSION_SCENE + 1'u8,
          @[
            (ord(Ink.Rose), true, "future", POINTS[1]),
          ],
        ),
      )
      defer: removeFile(path)

      check loadScene(scene, path, LANGUAGE_DEFAULT).contains("version this build cannot read")
      check scene.len == 1
      check scene[0].label.toText == "keep"
      check not isSceneVersionReadable(0'u8)  # Version byte of zero was never written either.


    test "a saved scene keeps creation order however its handles were reused":
      # What version 3 is for.
      #   Removing and re-adding drops new object into freed handle.
      #   So handle order and creation order disagree.
      #   It is creation order replay has to walk.
      #     Else file plays back construction that never happened.
      var original = initScene()
      for i in 0..<4:
        discard original.addObject(POINTS[i], "p" & $i, inkCycled(i))
      original.removeObject(1)
      discard original.addObject(POINTS[4], "late", Ink.Rose)  # reuses handle 1
      check original.len == 4

      let path = getTempDir() / "visualiser_suite_scene_order.pgascene"
      check saveScene(original, path, LANGUAGE_DEFAULT).contains("Saved 4")
      defer: removeFile(path)

      var loaded = initScene()
      check loadScene(loaded, path, LANGUAGE_DEFAULT).contains("Loaded 4")
      check loaded[0].label.toText == "p0"
      check loaded[1].label.toText == "p2"
      check loaded[2].label.toText == "p3"
      check loaded[3].label.toText == "late"
      # And order survives second trip, since loading rebuilds ordinals from file's own sequence.
      #   It does not rebuild them from wherever handles landed.
      check saveScene(loaded, path, LANGUAGE_DEFAULT).contains("Saved 4")
      var again = initScene()
      check loadScene(again, path, LANGUAGE_DEFAULT).contains("Loaded 4")
      for handle in 0..<4:
        check again[handle].label.toText == loaded[handle].label.toText


    test "a loaded scene arrives one object at a time, replaying its construction":
      # Load stamps borns from caller's clock forward.
      #   That makes each object still be growing in when next arrives.
      #     `mesh.animationProgress` reads born in future as zero size.
      #   Checked against file, not against scene it came from.
      #     Whole point is that replay is reconstructed from sequence.
      #     It is not reconstructed from clock reading nobody saved.
      var original = initScene()
      for i in 0..<5:
        discard original.addObject(POINTS[i], "p" & $i, inkCycled(i))
      let path = getTempDir() / "visualiser_suite_scene_replay.pgascene"
      check saveScene(original, path, LANGUAGE_DEFAULT).contains("Saved 5")
      defer: removeFile(path)

      const clock = 40.0
      var loaded = initScene()
      check loadScene(loaded, path, LANGUAGE_DEFAULT, clock).contains("Loaded 5")
      check loaded[0].born =~ clock
      for handle in 1..<5:
        check loaded[handle].born > loaded[handle-1].born
        # Still growing in as next one lands, rather than queue of separate pop-ins.
        check loaded[handle].born - loaded[handle-1].born < ANIMATION_SECONDS
      check loaded[4].born - loaded[0].born <= SECONDS_REPLAY_WHOLE

      # No clock, no replay: caller with nothing to animate for gets grown scene.
      var batched = initScene()
      check loadScene(batched, path, LANGUAGE_DEFAULT).contains("Loaded 5")
      check batched[0].born == 0.0


    test "loading a missing path reports cleanly and leaves scene untouched":
      var scene = initScene()
      discard scene.addObject(POINTS[0], "keep", Ink.Rose)
      let path = getTempDir() / "visualiser_suite_scene_does_not_exist.pgascene"

      check loadScene(scene, path, LANGUAGE_DEFAULT).contains("No such file")
      check scene.len == 1


    test "loading a file naming more objects than this build's capacity is rejected":
      var scene = initScene()
      discard scene.addObject(POINTS[0], "keep", Ink.Rose)

      var
        count = uint32(OBJECTS_MAX + 1)
        count_bytes = newString(4)
      copyMem(addr count_bytes[0], addr count, 4)
      let path = getTempDir() / "visualiser_suite_scene_toobig.pgascene"
      writeFile(path, "RGAS" & char(2) & char(ord(Basis.high) + 1) & count_bytes)
      defer: removeFile(path)

      check loadScene(scene, path, LANGUAGE_DEFAULT).contains("more than")
      check scene.len == 1
