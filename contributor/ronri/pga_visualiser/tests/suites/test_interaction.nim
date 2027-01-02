## Run `Interaction` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures


func angleTurned(was, now: FrameCamera): float =
  ## Read angle of turn carrying frame `was` onto frame `now`, off trace of rotation between.
  let trace = dot(now.axis_right, was.axis_right) + dot(now.axis_up, was.axis_up) +
      dot(now.forward, was.forward)
  arccos(clamp(0.5 * (trace - 1.0), -1.0, 1.0))


func enclosed(a, b, c: Direction): float =
  ## Read solid angle spherical triangle of unit directions encloses (Van Oosterom, Strackee).
  2.0 * arctan2(abs(dot(a, cross(b, c))), 1.0 + dot(a, b) + dot(b, c) + dot(c, a))



suite "Interaction":
  test "drag operation maps to the catalogue entry it names":
    check DragOperation.Join.toOperation == Operation.Wedge
    check DragOperation.Meet.toOperation == Operation.WedgeAnti
    check DragOperation.Project.toOperation == Operation.ProjectOrthogonal


  test "drag applies the proposal and appends the result":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.index_hover = some(1)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check scene.len == 3
    # Two points propose `join`, and object that lands is that join.
    #   It is not button's choice, which is what this used to be.
    check outcome.choice == some(DragChoice.Join)
    check scene[2].geometry =~ (POINTS[0] ∧ POINTS[1])
    check not interaction.is_dragging
    check "gave" in outcome.message
    check outcome.index_created == some(2)
    check outcome.operands == some((source: 0, destination: 1))


  test "a finger over a crowd starts no drag, so the press moves the view instead":
    # Touch has no hover ring to say which of several it is over.
    #   So where gesture is ambiguous movement wins and reader zooms in until it is not.
    #   Mouse saw its ring and keeps its drag over same crowd.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    interaction.count_hover_rivals = 2
    check not interaction.isConstructibleByTouch
    check not interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    check not interaction.is_dragging
    check interaction.beginDrag(arming = MenuArming.Never, now = 0.0)
    interaction.cancelDrag()
    check interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    interaction.cancelDrag()
    # Lone object under finger drags as ever.
    interaction.count_hover_rivals = 1
    check interaction.isConstructibleByTouch
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.cancelDrag()
    # Nothing hovered is not lone object either.
    interaction.index_hover = none(int)
    interaction.count_hover_rivals = 0
    check not interaction.isConstructibleByTouch


  test "the sky starts no drag, so a press on empty space still reaches the camera":
    # Regression this rule exists to prevent, held directly.
    #   `beginDrag` failing when nothing is hovered is *entire* mechanism.
    #     By it, press on empty space becomes orbit.
    #   Horizon plane is hovered wherever nothing else is.
    #     That is because it is drawn as dome over every direction.
    #   Were it to start drag, orbit and pan would stop working outright moment sky joined scene.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    var interaction = Interaction(is_enabled: true)

    interaction.index_hover = some(0)
    interaction.is_hover_backdrop = true
    check not interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    check not interaction.is_dragging

    # And same refusal at far end: release over sky commits nothing.
    #   It does not quietly take whole sky as operand.
    interaction.is_hover_backdrop = false
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.is_hover_backdrop = true
    check interaction.destination.isNone
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check outcome.index_created.isNone
    check outcome.message.len == 0

    # Finite plane filling view is backdrop too, read off scene by `updateHover`.
    #   From half unit above ground its disc spans frame.
    #     Press on it starting drag left view unmovable.
    #   From far off it is ordinary drag handle.
    var floor = initScene()
    floor.addObject(groundPlane(), "ground", Ink.Grid)
    for (distance, is_backdrop) in [(0.5, true), (40.0, false)]:
      let close = cameraAround(ORIGIN, distance, Direction(x: 4, y: 5, z: 8))
      var over = Interaction(is_enabled: true)
      over.updateCursor(400.0, 300.0)
      over.updateHover(
        floor,
        close,
        close.drawExtentFor(600, 0.0),
        close.initMatrixViewProjection(800.0 / 600.0),
        800,
        600,
      )
      check over.index_hover == some(0)
      check over.is_hover_backdrop == is_backdrop
      check over.beginDrag(arming = MenuArming.Never, now = 0.0) == not is_backdrop

    # Horizon *line* is ordinary drag pivot both ways: it is curve, not backdrop.
    interaction.is_hover_backdrop = false
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)


  test "a press that never moves is a click on what it came down on, not a drag":
    # Press over object has to start drag eagerly: press target chooses scheme.
    #   So whether it *was* one is only answerable at release.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 10.0)
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 10.0)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT, 10.5)
    check outcome.index_clicked == some(0)
    check outcome.index_created.isNone
    check scene.len == 2  # Nothing built; click picks, it does not construct.


  test "a press that moves past the click slop is a drag, however briefly it lasted":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 10.0)
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 10.0)
    interaction.updateCursor(200.0 + 2.0 * PIXELS_CLICK_SLOP, 200.0)
    # Back where it started: reading is latched.
    #   So pointer that swung out and returned is still drag.
    #   It is not click that happened to end where it began.
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(1)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT, 10.5)
    check outcome.index_clicked.isNone
    check outcome.index_created == some(2)


  test "a press that never moved stays a click however long it is held":
    # **Regression case for shipped fault**.
    #   Deadline of 0.35 s stood in `isClick` beside distance bound.
    #   So shift-clicking with press held even slightly long selected nothing at all.
    #     It answered "Released on its own source; nothing done".
    #   Measured on built page at 600 ms holds, three objects, none of them picked.
    #   Nothing separates click from hold on mouse: dwell is touch-only.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 10.0)
    check interaction.beginDrag(arming = MenuArming.Never, now = 10.0)
    for held in [0.05, 0.35, 0.6, 5.0, 60.0]:
      check interaction.isClick(10.0 + held)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT, 10.0 + 60.0)
    check outcome.index_clicked == some(0)
    check scene.len == 2  # Still selection, not construction.


  test "a right press that never opened a wheel reports a click":
    # It could not once: any drag armed `Always` was refused click outright.
    #   Reasoning was that it had asked for menu.
    #   But wheel only opens over pivot *other* than source.
    #     So press that never left its own object never asked for anything.
    #     Refusing it left right button doing nothing on plain click.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 10.0)
    check interaction.beginDrag(arming = MenuArming.Always, now = 10.0)
    check interaction.isClick(10.5)
    check interaction.endDrag(scene, LANGUAGE_DEFAULT, 10.5).index_clicked == some(0)


  test "a release with the wheel open commits the wheel, never a click":
    # Check other half of that rule.
    #   Once menu is open reader was offered choice.
    #   Answering with quiet selection instead would make button unreliable.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 10.0)
    check interaction.beginDrag(arming = MenuArming.Always, now = 10.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, now = 10.0)
    check interaction.menu.isSome  # Armed `Always`, and now over another object.
    check interaction.endDrag(scene, LANGUAGE_DEFAULT, 10.5).index_clicked.isNone


  test "the button that reveals the menu is the right one, and only it":
    # Both render paths and help panel read this; fourth copy anywhere is drift.
    check not isMenuRevealedOn(PointerButton.Left)
    check isMenuRevealedOn(PointerButton.Right)
    check not isMenuRevealedOn(PointerButton.Middle)


  test "a revealing click only reveals while a selection stands with its menu down":
    # Total over both booleans, so neither caller has unhandled case.
    check isRevealingWithoutPicking(has_selection = true, is_menu_shown = false)
    check not isRevealingWithoutPicking(has_selection = true, is_menu_shown = true)
    check not isRevealingWithoutPicking(has_selection = false, is_menu_shown = false)
    check not isRevealingWithoutPicking(has_selection = false, is_menu_shown = true)


  test "a wheel the cursor walks away from lets go, and re-aims onto the next object":
    # What makes wheel opened over wrong object recoverable. Before this it latched
    #   its destination for rest of drag, so only way out was to release.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    scene.addObject(POINTS[2], "c", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 0.0)
    check interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, now = 0.0)
    check interaction.menu.isSome
    let centre = interaction.menu.get

    # Still inside radius: ordinary overshoot past wedge keeps its menu.
    interaction.updateCursor(centre.x + 0.5 * PIXELS_MENU_DISENGAGE, centre.y)
    interaction.updateDrag(scene, now = 0.0)
    check interaction.menu.isSome

    # Past it: menu goes, and does not come back while cursor is still over that same object.
    #   Otherwise disengaging would do nothing but move menu.
    interaction.updateCursor(centre.x + 2.0 * PIXELS_MENU_DISENGAGE, centre.y)
    interaction.updateDrag(scene, now = 0.0)
    check interaction.menu.isNone
    interaction.updateDrag(scene, now = 0.0)
    check interaction.menu.isNone

    # On to third object: open again, for **original source** with new
    #   destination. Pair re-aims; it never chains off object just left.
    interaction.index_hover = some(2)
    interaction.updateDrag(scene, now = 0.0)
    check interaction.menu.isSome
    check interaction.index_source == 0
    check destination(interaction) == some(2)


  test "a wheel opens again on the object it was let go of, once the drag has left it":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 0.0)
    check interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, now = 0.0)
    let centre = interaction.menu.get
    interaction.updateCursor(centre.x + 2.0 * PIXELS_MENU_DISENGAGE, centre.y)
    interaction.updateDrag(scene, now = 0.0)
    check interaction.menu.isNone
    # Off it entirely, then back: hold at arm's length is released by leaving.
    interaction.index_hover = none(int)
    interaction.updateDrag(scene, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, now = 0.0)
    check interaction.menu.isSome


  test "the palette steps on every released construction, built or not":
    # Reader watched colour on band for whole drag.
    #   Offering it again to next attempt reads as gesture having never registered.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    let ink_first = scene.inkNext
    check scene.inkNext == ink_first  # Peeking never walks cycle.

    # Release back on its own source builds nothing, and still steps.
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 0.0)
    check interaction.beginDrag(arming = MenuArming.Never, now = 0.0)
    interaction.updateCursor(200.0 + 2.0 * PIXELS_CLICK_SLOP, 200.0)
    let refused = interaction.endDrag(scene, LANGUAGE_DEFAULT, 0.0)
    check refused.index_created.isNone
    check scene.inkNext != ink_first
    check scene.len == 2

    # Click is not construction, so it leaves cycle alone.
    let ink_after_refusal = scene.inkNext
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 1.0)
    check interaction.beginDrag(arming = MenuArming.Never, now = 1.0)
    check interaction.endDrag(scene, LANGUAGE_DEFAULT, 1.0).index_clicked == some(0)
    check scene.inkNext == ink_after_refusal


  test "a built object wears exactly the hue its drag was drawn in":
    # Band, comet and preview all read `inkOfDrag`, so what reader watched is
    #   what they get. It used to be operation's own colour, which said nothing about
    #   object about to exist.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    check interaction.beginDrag(arming = MenuArming.Never, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, now = 0.0)
    let promised = interaction.inkOfDrag(scene.inkNext)
    check promised == scene.inkNext
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT, 0.0)
    check outcome.index_created.isSome
    check scene[outcome.index_created.get].ink == promised


  test "a drag driven without a press is never mistaken for a click":
    # Safe default `is_press_still` exists for: caller that never went through.
    #   `beginPress` gets behaviour that predates clicks, whatever clock reads.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    check not interaction.isClick(0.0)
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.index_hover = some(1)
    check interaction.endDrag(scene, LANGUAGE_DEFAULT, 0.0).index_created == some(2)


  test "drag cannot start without a hovered object":
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = none(int)
    check not interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    check not interaction.is_dragging


  test "releasing over empty space adds nothing":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.index_hover = none(int)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check scene.len == 1
    check not interaction.is_dragging
    check outcome.index_created.isNone
    # **And says nothing about it**.
    #   Drag let go of over empty space is commonest thing reader does with gesture they
    #       thought better of.
    #   It is plain on screen that nothing arrived.
    #   Status line for it is message that fires all day.
    #   Refusals that *land on something* still speak, since those reader cannot read off screen.
    #     See case below.
    check outcome.message.len == 0

    # Release that lands on object and still builds nothing does earn its message.
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    let refused = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check refused.index_created.isNone
    check refused.message.len > 0


  test "releasing on its own source adds nothing":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check scene.len == 1
    check "own source" in outcome.message
    check outcome.index_created.isNone


  test "endDrag ignores a drag whose source was removed since it began":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)  # `index_source = 0`.
    scene.removeObject(0)  # Source vanishes mid-drag -- e.g. removed by another input path.
    interaction.index_hover = some(1)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check "no longer exists" in outcome.message
    check outcome.index_created.isNone
    check not interaction.is_dragging
    check scene.len == 1


  test "endDrag ignores a drag whose destination was removed since it began":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)  # `index_source = 0`.
    scene.removeObject(1)
    interaction.index_hover = some(1)  # Still reports now-dead handle as hovered.
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check "no longer exists" in outcome.message
    check outcome.index_created.isNone
    check scene.len == 1


  test "cancelDrag clears state without applying anything":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.cancelDrag()
    check not interaction.is_dragging
    check scene.len == 2


  test "endDrag with nothing dragging is a harmless no-op":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check outcome.message == ""
    check outcome.index_created.isNone
    check outcome.choice.isNone
    check scene.len == 1


  test "a drag onto a pair that makes nothing refuses rather than adding a blank":
    # Plane dragged onto point: join overflows grade 4, meet falls short of antigrade.
    #   4, and projecting plane onto point gives nothing drawable. One pair in
    #   nine that offers no operation at all, and reason `proposalFor` is `Option`.
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[2], "G", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "f", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.index_hover = some(1)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check scene.len == 2
    check outcome.index_created.isNone
    check outcome.choice.isNone
    check "nothing drawable" in outcome.message


  test "an insisted-on wedge that makes nothing refuses rather than adding a blank":
    # Two points at same place join to zero.
    #   Menu greys that wedge, so this is only reachable by releasing on it anyway.
    #   What happens then is message and no object, never handle holding geometry with no shape.
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_FIRST[0], "a again", Ink.Rose)
    check not isOffered(DragChoice.Join, GENERAL_FIRST[0], GENERAL_FIRST[0])
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.index_hover = some(1)
    let outcome = interaction.commitChoice(scene, LANGUAGE_DEFAULT, DragChoice.Join, 0.0)
    check scene.len == 2
    check outcome.index_created.isNone
    check "nothing drawable" in outcome.message


  test "at most one of join and meet is offered, over every ordered pair of shapes":
    # Property whole design rests on: join and meet are never both drawable.
    #   So `proposalFor` can be plain priority order rather than table of nine cases with tiebreak.
    #   Measured here rather than asserted in prose, over operands in general position.
    #   Earlier measurement used point lying *on* line it was crossed with.
    #     It read zeros that came from fixture, not algebra.
    for m in GENERAL_FIRST:
      for n in GENERAL_SECOND:
        check not (isOffered(DragChoice.Join, m, n) and isOffered(DragChoice.Meet, m, n))
        # Whatever is proposed is drawable, so plain release never adds blank object.
        let proposal = proposalFor(m, n)
        if proposal.isSome: check outcome(proposal.get, m, n).isSome
        # And `more…` is always there, which is what keeps menu from ever being empty.
        check isOffered(DragChoice.More, m, n)


  test "the proposal for each ordered pair of shapes is the measured one":
    # Table in `PROVENANCE.md`, pinned.
    #   Change to library's grades could move any cell.
    #     That would otherwise silently redefine what every plain drag builds.
    const lut_proposal_by_shapes = [
      # point -> point, line, plane.
      some(DragChoice.Join), some(DragChoice.Join), some(DragChoice.Project),
      # line -> point, line, plane.
      some(DragChoice.Join), some(DragChoice.Project), some(DragChoice.Meet),
      # plane -> point, line, plane.
      none(DragChoice), some(DragChoice.Meet), some(DragChoice.Meet),
    ]
    var index = 0
    for m in GENERAL_FIRST:
      for n in GENERAL_SECOND:
        check proposalFor(m, n) == lut_proposal_by_shapes[index]
        inc index


  test "a menu release picks the wedge the cursor is in, and nothing at its centre":
    for choice in DragChoice:
      let centre = ScreenPosition(x: 400.0, y: 300.0, depth: 0.0)
      check choiceAt(centre, anchorWedge(centre, choice)) == some(choice)
    # Back at middle is how reader changes their mind without letting go.
    let centre = ScreenPosition(x: 400.0, y: 300.0, depth: 0.0)
    check choiceAt(centre, centre).isNone
    check choiceAt(
      centre, ScreenPosition(x: 400.0, y: 300.0 - 0.9 * PIXELS_MENU_DEADZONE, depth: 0.0)
    ).isNone
    # Overshooting wedge still picks it, so fast throw is not punished.
    check choiceAt(
      centre, ScreenPosition(x: 400.0, y: 300.0 - 8.0 * PIXELS_MENU_REACH, depth: 0.0)
    ) == some(DragChoice.Join)


  test "an open menu commits the wedge under the cursor, over its latched destination":
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(400.0, 300.0)
    interaction.index_hover = some(0)
    check interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 0.0)
    check interaction.menu.isSome
    # Wheel opened under cursor, so nothing is chosen yet and nothing is previewed.
    check interaction.proposal.isNone
    check interaction.preview.isNone
    # Reaching for wedge takes cursor off object; destination must survive it.
    interaction.index_hover = none(int)
    let south = anchorWedge(interaction.menu.get, DragChoice.Project)
    interaction.updateCursor(south.x, south.y)
    interaction.updateDrag(scene, 0.0)
    check destination(interaction) == some(1)
    check interaction.proposal == some(DragChoice.Project)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check outcome.choice == some(DragChoice.Project)
    check outcome.index_created == some(2)
    check scene[2].geometry =~ projectOrthogonal(GENERAL_FIRST[0], GENERAL_SECOND[0])


  test "the preview is the wedge being aimed at, not what a plain release would make":
    # Complaint this answers: with wheel open, preview was `proposalFor`'s own answer.
    #   That held whatever wedge cursor was in.
    #   So reader reaching for `project` watched preview of `join`.
    #     They only found out what they had asked for after letting go.
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(400.0, 300.0)
    interaction.index_hover = some(0)
    check interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 0.0)
    let centre = interaction.menu.get
    # Take two points: `join` and `project` both make something, and different things.
    #   What lets preview be told apart from plain-release answer at all.
    check proposalFor(GENERAL_FIRST[0], GENERAL_SECOND[0]) == some(DragChoice.Join)
    check isOffered(DragChoice.Project, GENERAL_FIRST[0], GENERAL_SECOND[0])

    proc aimAt(interaction: var Interaction, scene: Scene, choice: DragChoice) =
      ## Aim cursor at wedge of `choice` in open menu, and update drag there.
      let at = anchorWedge(centre, choice)
      interaction.updateCursor(at.x, at.y)
      interaction.updateDrag(scene, 0.0)

    interaction.aimAt(scene, DragChoice.Project)
    check interaction.choosing == some(DragChoice.Project)
    check interaction.preview.get.geometry =~
        projectOrthogonal(GENERAL_FIRST[0], GENERAL_SECOND[0])
    interaction.aimAt(scene, DragChoice.Join)
    check interaction.preview.get.geometry =~ (GENERAL_FIRST[0] ∧ GENERAL_SECOND[0])
    # And each of those is exactly what letting go there commits: one rule, drawn and then obeyed.
    #   Checked by actually releasing rather than by re-deriving answer.
    for choice in [DragChoice.Join, DragChoice.Project]:
      var
        trial = interaction
        scene_trial = scene
      trial.aimAt(scene_trial, choice)
      let
        previewed = trial.preview.get.geometry
        outcome = trial.endDrag(scene_trial, LANGUAGE_DEFAULT)
      check outcome.index_created.isSome
      check scene_trial[outcome.index_created.get].geometry =~ previewed


  test "what a release would do has three answers, and the band's tint has three":
    # Reach all three effects over one pair with wheel open, without cursor leaving pivot.
    #   Two-way test could not carry it: centre and greyed wedge both have no answer.
    #   And they want opposite feedback.
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(400.0, 300.0)
    interaction.index_hover = some(0)
    check interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 0.0)
    let centre = interaction.menu.get

    # Back at wheel's own centre: releasing calls gesture off.
    #   So band goes neutral rather than warning about refusal that is not going to happen.
    check interaction.effectRelease == ReleaseEffect.Nothing
    check interaction.inkOfDrag(scene.inkNext) == Ink.Guide
    check interaction.preview.isNone

    for (choice, effect) in [
      (DragChoice.Join, ReleaseEffect.Builds),
      (DragChoice.Meet, ReleaseEffect.Refused),  # Two points meet in nothing drawable.
      (DragChoice.Project, ReleaseEffect.Builds),
      (DragChoice.More, ReleaseEffect.Builds),  # Builds nothing itself; picker will.
    ]:
      let at = anchorWedge(centre, choice)
      interaction.updateCursor(at.x, at.y)
      interaction.updateDrag(scene, 0.0)
      check isOffered(choice, GENERAL_FIRST[0], GENERAL_SECOND[0]) ==
          (effect == ReleaseEffect.Builds)
      check interaction.effectRelease == effect
      check interaction.inkOfDrag(scene.inkNext) ==
        (case effect
         of ReleaseEffect.Nothing: Ink.Guide
         of ReleaseEffect.Refused: Ink.Invalid
         of ReleaseEffect.Builds: scene.inkNext)
      # `More` builds nothing itself, so it previews nothing while still promising its hue.
      check interaction.preview.isSome ==
          (effect == ReleaseEffect.Builds and choice != DragChoice.More)


  test "with no wheel open the preview is still the plain-release answer":
    # Left button's own path, unchanged: it never opens wheel, so what it previews is.
    #   `proposalFor`'s answer exactly as before.
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(400.0, 300.0)
    interaction.index_hover = some(0)
    check interaction.beginDrag(arming = MenuArming.Never, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 0.0)
    check interaction.menu.isNone
    check interaction.proposal == some(DragChoice.Join)
    check interaction.preview.get.geometry =~ (GENERAL_FIRST[0] ∧ GENERAL_SECOND[0])
    check interaction.effectRelease == ReleaseEffect.Builds


  test "a previewed plane is centred where the committed one will be":
    # `mesh.addPlane` centres disc on object's own creation anchor.
    #   So preview drawn without one sits somewhere object is about to leave.
    #     Measured at 2.1 units here, against disc of radius 8.
    #   Jump lands at moment reader is watching hardest.
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[1], "L", Ink.Rose)  # Line ...
    scene.addObject(GENERAL_SECOND[0], "p", Ink.Rose)  # ... joined with point gives plane.
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(400.0, 300.0)
    interaction.index_hover = some(0)
    check interaction.beginDrag(arming = MenuArming.Never, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 0.0)
    check interaction.proposal == some(DragChoice.Join)
    check classify(interaction.preview.get.geometry) == some(Kind.Plane)
    check interaction.preview.get.anchor.isSome
    # Read before releasing: `endDrag` clears drag's whole state on its way out.
    let previewed = interaction.preview.get.anchor.get
    # Not support, or there would have been nothing to fix.
    check not (previewed =~ positionAnchor(interaction.preview.get.geometry).get)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check outcome.index_created.isSome
    check scene[outcome.index_created.get].anchorOverride.get =~ previewed


  test "a menu release back at the centre commits nothing":
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(400.0, 300.0)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 0.0)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check scene.len == 2
    check outcome.index_created.isNone
    check "without choosing" in outcome.message


  test "`more…` builds nothing and hands both operands over, in drag order":
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(400.0, 300.0)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 0.0)
    let west = anchorWedge(interaction.menu.get, DragChoice.More)
    interaction.updateCursor(west.x, west.y)
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT)
    check scene.len == 2
    check outcome.choice == some(DragChoice.More)
    check outcome.index_created.isNone
    check outcome.operands == some((source: 0, destination: 1))


  test "a touch drag waits out the dwell before offering the menu; a right one never does":
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 1000.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 1000.0)
    check interaction.menu.isNone
    interaction.updateDrag(scene, 1000.0 + 0.99 * SECONDS_DWELL_MENU)
    check interaction.menu.isNone
    interaction.updateDrag(scene, 1000.0 + SECONDS_DWELL_MENU)
    check interaction.menu.isSome

    var forced = Interaction(is_enabled: true)
    forced.index_hover = some(0)
    discard forced.beginDrag(arming = MenuArming.Always, now = 1000.0)
    forced.index_hover = some(1)
    forced.updateDrag(scene, 1000.0)
    check forced.menu.isSome

    # And left button, which is one mouse spends nearly every drag on, never reaches menu at all.
    #   That holds however long it is held still over its pivot.
    #   Dwell opening under hand that paused mid-gesture is exactly what it is for.
    var never = Interaction(is_enabled: true)
    never.index_hover = some(0)
    discard never.beginDrag(arming = MenuArming.Never, now = 1000.0)
    never.index_hover = some(1)
    never.updateDrag(scene, 1000.0)
    check never.menu.isNone
    never.updateDrag(scene, 1000.0 + 10.0 * SECONDS_DWELL_MENU)
    check never.menu.isNone


  test "a dwell wheel nobody entered does not veto the release":
    # Touch gesture as finger actually does it: drag onto pivot, pause there to aim, and lift.
    #   Wheel opens under finger, hidden by it.
    #   Measured on phone before this rule: that release built nothing every time.
    #     That read as drag itself being broken.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 0.0)
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.updateCursor(400.0, 200.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, now = 0.0)
    interaction.updateDrag(scene, now = SECONDS_DWELL_MENU + 0.1)
    check interaction.menu.isSome
    # Pair's own answer keeps standing under unentered wheel, preview included.
    #   So what band promises and what lift commits stay one thing.
    check interaction.proposal == some(DragChoice.Join)
    check interaction.preview.isSome
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT, SECONDS_DWELL_MENU + 0.2)
    check outcome.index_created == some(2)
    check scene.len == 3


  test "a wedge walked into and left again cancels the release, dwell wheel included":
    # Other half of rule: entering wheel is engaging with it.
    #   So coming back to centre afterwards is deliberate way out.
    #   That holds on dwell wheel exactly as on summoned one.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 0.0)
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.updateCursor(400.0, 200.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, now = 0.0)
    interaction.updateDrag(scene, now = SECONDS_DWELL_MENU + 0.1)
    check interaction.menu.isSome
    interaction.updateCursor(400.0 + PIXELS_MENU_REACH, 200.0)  # Into east wedge...
    interaction.updateDrag(scene, now = SECONDS_DWELL_MENU + 0.2)
    interaction.updateCursor(400.0, 200.0)  # ...and back to centre.
    interaction.updateDrag(scene, now = SECONDS_DWELL_MENU + 0.3)
    check interaction.proposal.isNone  # No preview: band already says this lift cancels.
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT, SECONDS_DWELL_MENU + 0.4)
    check outcome.index_created.isNone
    check scene.len == 2


  test "a summoned wheel still cancels at its own centre":
    # Arming distinction release rule turns on: right press asked for wheel.
    #   So lifting back at its centre withdraws gesture even though no wedge was ever entered.
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    scene.addObject(POINTS[1], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(200.0, 200.0)
    interaction.index_hover = some(0)
    interaction.beginPress(now = 0.0)
    check interaction.beginDrag(arming = MenuArming.Always, now = 0.0)
    interaction.updateCursor(400.0, 200.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, now = 0.0)
    check interaction.menu.isSome
    let outcome = interaction.endDrag(scene, LANGUAGE_DEFAULT, 0.5)
    check outcome.index_created.isNone
    check scene.len == 2


  test "an overlay run covers exactly what was added after it was marked":
    # Mechanism selected object is drawn over everything with.
    #   Held here because fault it guards against is silent.
    #   Mesh nobody marked has to draw *entirely* depth-tested.
    #   Sentinel index of zero would have said opposite.
    #     Every line of furniture would be drawn over scene, on every frame.
    let scale = algebraFilled(DrawExtent(scale: DrawScale(
      extent_furniture: 10.0,
      radius_horizon: 10.0,
      tangent_half_view: 0.5,
      height_pixels: 600,
      depth_near: 0.1,
      forward: Direction(x: 0, y: 0, z: -1),
    )))
    #   Mark is scalar, so default holds it too: mesh nobody cleared draws nothing over.
    var meshes: Meshes
    check meshes.points.index_overlay.isNone
    check meshes.veils.index_overlay.isNone
    clearMeshes(meshes)
    check meshes.points.index_overlay.isNone
    check meshes.ribbons.index_overlay.isNone
    check meshes.rings.index_overlay.isNone
    check meshes.veils.index_overlay.isNone
    discard meshes.addObject(SCRATCH, GENERAL_POINTS[0], Ink.Rose.colour, scale)
    let count_under = meshes.points.count_vertices
    check count_under > 0
    check meshes.points.index_overlay.isNone

    markOverlay(meshes)
    discard meshes.addObject(SCRATCH, GENERAL_POINTS[1], Ink.Jade.colour, scale)
    check meshes.points.index_overlay.get == count_under
    check meshes.points.count_vertices > count_under
    # Stream nothing was added to after mark still reports mark, with empty overlay.
    #   That makes "drawn over" property of order.
    #     It is not property of which stream object happens to tessellate into.
    check meshes.ribbons.index_overlay.get == 0
    check meshes.ribbons.count == 0
    check meshes.rings.index_overlay.get == 0
    check meshes.rings.count == 0
    check meshes.veils.index_overlay.get == 0
    check meshes.veils.count == 0

    # Veil run never straddles mark.
    #   Disc laid on each side of it lands in two runs of one record, and only second is overlay's.
    meshes.addDisc(
      ORIGIN,
      Direction(x: 1.0, y: 0.0, z: 0.0),
      Direction(x: 0.0, y: 1.0, z: 0.0),
      1.0,
      Ink.Olive.colour,
    )
    check meshes.veils.count == 1
    clearMeshes(meshes)
    meshes.addDisc(
      ORIGIN,
      Direction(x: 1.0, y: 0.0, z: 0.0),
      Direction(x: 0.0, y: 1.0, z: 0.0),
      1.0,
      Ink.Olive.colour,
    )
    markOverlay(meshes)
    meshes.addDisc(
      ORIGIN,
      Direction(x: 1.0, y: 0.0, z: 0.0),
      Direction(x: 0.0, y: 1.0, z: 0.0),
      1.0,
      Ink.Jade.colour,
    )
    check meshes.veils.count == 2
    check meshes.veils.index_overlay.get == 1
    check meshes.veils.runs[0].count == 1 and meshes.veils.runs[1].count == 1

    # **Plane's rim needs its own mark**.
    #   Its fill and its rim are two streams now.
    #   Selected plane is tessellated second time after mark.
    #   Without this split second rim would be drawn depth-tested.
    #     It would sit behind very translucent fill it is highlight for.
    #   Held on whole object rather than on `addRing` directly.
    #     That is since what must land on right side of mark is what `addObject` emits.
    clearMeshes(meshes)
    discard meshes.addObject(SCRATCH, PLANES[0], Ink.Olive.colour, scale)
    let count_rim_under = meshes.rings.count
    check count_rim_under == 1
    markOverlay(meshes)
    discard meshes.addObject(SCRATCH, PLANES[0], Ink.Jade.colour, scale)
    check meshes.rings.index_overlay.get == count_rim_under
    check meshes.rings.count == count_rim_under + 1

    # And clearing forgets it, so one frame's selection cannot outlive its own frame.
    clearMeshes(meshes)
    check meshes.points.index_overlay.isNone
    check meshes.ribbons.index_overlay.isNone
    check meshes.rings.index_overlay.isNone
    check meshes.veils.index_overlay.isNone


  test "a mouse never waits: left decides, right asks, middle starts nothing":
    # One rule both render paths and help panel read.
    #   Held here rather than left to three copies agreeing by inspection.
    check arming(PointerButton.Left) == some(MenuArming.Never)
    check arming(PointerButton.Right) == some(MenuArming.Always)
    check arming(PointerButton.Middle).isNone
    # And no button reaches dwell, which belongs to one pointer with no second
    #   button to ask with.
    for button in PointerButton:
      check arming(button) != some(MenuArming.OnDwell)


  test "stepping walks live handles in both directions and wraps at both ends":
    var scene = initScene()
    for i in 0..<4: scene.addObject(GENERAL_POINTS[i], "p", Ink.Rose)
    check scene.handleStepped(none(int), 1) == some(0)  # Nothing focused starts at first.
    check scene.handleStepped(none(int), -1) == some(3)  # ...and backwards, at last.
    check scene.handleStepped(some(0), 1) == some(1)
    check scene.handleStepped(some(3), 1) == some(0)  # Wraps rather than stopping dead: key
    check scene.handleStepped(some(0), -1) == some(3)  #   that quietly stops working is worse.


  test "stepping skips handles whose objects have gone":
    var scene = initScene()
    for i in 0..<4: scene.addObject(GENERAL_POINTS[i], "p", Ink.Rose)
    scene.removeObject(1)
    scene.removeObject(2)
    # Handles are sparse: free list reuses holes in any order.
    #   So this cannot be arithmetic on handle number.
    #   And hole must not be place keyboard lands.
    check scene.handleStepped(some(0), 1) == some(3)
    check scene.handleStepped(some(3), 1) == some(0)


  test "stepping an empty scene lands nowhere rather than on a freed handle":
    var scene = initScene()
    check scene.handleStepped(none(int), 1).isNone
    check scene.handleStepped(some(0), 1).isNone
    scene.addObject(GENERAL_POINTS[0], "p", Ink.Rose)
    scene.removeObject(0)
    check scene.handleStepped(none(int), 1).isNone


  test "every key answers the binding table, and answers exactly one half of it":
    # Table has to be total: each render path translates its own naming and then trusts this.
    #   So key with no answer would be case nobody handled.
    #   Halves also have to be disjoint.
    #     Key might both move view while held and do something at press.
    #     It would do second thing again on every auto-repeat.
    for key in Key:
      let (motion, action) = (motionFor(key), actionFor(key))
      check not (motion.isSome and action.isSome)
      if key == Key.Shift:
        # One key that is neither: it multiplies every rate rather than binding one.
        check motion.isNone and action.isNone
      else:
        check motion.isSome or action.isSome
    check motionFor(Key.W) == some(Motion.Forward)
    check motionFor(Key.Left) == some(Motion.OrbitLeft)
    check actionFor(Key.F) == some(KeyAction.FrameSelection)
    check actionFor(Key.Home) == some(KeyAction.ViewHome)


  test "with a selection a held key orbits the sphere, and never slides":
    # Slide across ground stood here, and it had no reading once camera stopped being tied
    #   to that plane. W and space rise over what is picked, S and control fall, and
    #   sideways keys swing round it.
    var interaction = Interaction(is_enabled: true)
    let opening = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
    var risen = opening
    interaction.holdKey(Key.W)
    interaction.driveHeld(risen, 1.0, has_selection = true)
    # Pivot and distance to it both stand, because both axes run through pivot.
    check risen.pivot =~ opening.pivot
    check risen.distance =~ opening.distance
    # Eye rose over it, by exactly rate asked for.
    check risen.elevation > opening.elevation
    check arccos(clamp(dot(risen.frame.forward, opening.frame.forward), -1.0, 1.0)) =~
        RISE_SECOND
    # Space mirrors W, so either hand reaches it.
    var mirrored = opening
    interaction.releaseKey(Key.W)
    interaction.holdKey(Key.Space)
    interaction.driveHeld(mirrored, 1.0, has_selection = true)
    check mirrored.frame.forward =~ risen.frame.forward
    # Control mirrors S, and falls where W rose.
    var fallen = opening
    interaction.releaseKey(Key.Space)
    interaction.holdKey(Key.Control)
    interaction.driveHeld(fallen, 1.0, has_selection = true)
    check fallen.elevation < opening.elevation
    check fallen.pivot =~ opening.pivot
    # Sideways swings round, and turns by its own rate rather than rise's.
    var swung = opening
    interaction.releaseKey(Key.Control)
    interaction.holdKey(Key.D)
    interaction.driveHeld(swung, 1.0, has_selection = true)
    check swung.pivot =~ opening.pivot
    check swung.distance =~ opening.distance
    check arccos(clamp(dot(swung.frame.forward, opening.frame.forward), -1.0, 1.0)) =~
        TURN_SECOND


  test "a left drag looks with nothing picked, and orbits with something picked":
    # Both front-ends called `orbit` outright, so free flight's own look never reached drag at all.
    #   Eye swung round pivot where reader meant to turn in place.
    #   Both mice and finger now drag through `turnFollowing`.
    const (wide, tall) = (1440, 900)
    let
      opening = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
      (before, after) =
        (ScreenPosition(x: 600.0, y: 400.0), ScreenPosition(x: 760.0, y: 470.0))
    # Nothing picked: eye stands exactly, and sight turns.
    var flying = opening
    flying.turnFollowing(before, after, wide, tall, has_selection = false)
    check flying.eye =~ opening.eye
    check not (flying.frame.forward =~ opening.frame.forward)
    # Something picked: pivot and distance to it stand, and eye is what swings.
    var orbiting = opening
    orbiting.turnFollowing(before, after, wide, tall, has_selection = true)
    check orbiting.pivot =~ opening.pivot
    check orbiting.distance =~ opening.distance
    check not (orbiting.eye =~ opening.eye)


  test "a look's drag holds its roll, and an orbit's drag turns as held keys do, by transport":
    # Turning about camera's own axes carries roll round by solid angle loop encloses.
    #   That is geometry rather than mistake.
    #   Look drags as turntable, so its loop leaves none.
    #   Orbit drags as trackball, by ruling of 2026-10-18, so it behaves alike at every height.
    #     Its loop leaves transport, as held keys' orbit does.
    const loop = [(0.3, 0.0), (0.0, 0.3), (-0.3, 0.0), (0.0, -0.3)]
    # Stance these figures are read at: 19 units off pivot one unit above origin, 24 degrees up.
    let stance = cameraAround(
      Position(x: 0, y: 0, z: 1), 19.0, Direction(x: 0.4543, y: 0.792, z: 0.4078)
    )
    for picked in [false, true]:
      # One loop leaves solid angle it encloses, which is what says this is geometry.
      var once = stance
      for (turn, rise) in loop:
        if picked: once.orbit(turn, rise) else: once.look(turn, rise)
      check once.rollHeld.isSome
      let enclosed = 0.3 * 0.3 * cos(stance.elevation)
      check abs(once.rollHeld.get - enclosed) < 0.02 * enclosed
      # Four of them leave four times as much: 0.324 radians, 18.6 degrees of tilt.
      var carried = stance
      for round in 1..4:
        for (turn, rise) in loop:
          if picked: carried.orbit(turn, rise) else: carried.look(turn, rise)
      check abs(carried.rollHeld.get - 0.3242) < 1.0e-3
    # Look's loop of pixels leaves none, and keeps roll reader set by twist.
    #   It brings camera back where it began.
    # Orbit turns as trackball, by ruling of 2026-10-18, so its loop is transport too.
    #   Point held at first corner comes back under it each round.
    #   So four rounds turn view about that point's direction.
    #     They turn it by four times solid angle that loop of held points encloses.
    const (wide, tall) = (390, 844)
    let corners = [
      ScreenPosition(x: 160.0, y: 390.0), ScreenPosition(x: 230.0, y: 390.0),
      ScreenPosition(x: 230.0, y: 460.0), ScreenPosition(x: 160.0, y: 460.0),
    ]
    for picked in [false, true]:
      for set_roll in [0.0, 0.5]:
        var opening = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
        opening.roll(set_roll)
        var held = opening
        for round in 1..4:
          for corner in 0..<4:
            held.turnFollowing(corners[corner], corners[(corner+1) mod 4], wide, tall,
              has_selection = picked)
        if not picked:
          check held.rollHeld.get =~ opening.rollHeld.get
          check held.eye =~ opening.eye
          check held.frame.forward =~ opening.frame.forward
          check held.frame.axis_up =~ opening.frame.axis_up
          continue
        let radius = opening.radiusHeld(wide, tall, 0.0)
        var off: array[4, Direction]
        for k in 0..<4:
          let at = pointHeld(opening.eye, opening.pivot,
            opening.headingThrough(opening.frame, wide, tall, corners[k]), radius) - opening.pivot
          off[k] = (1.0 / norm(at)) * at
        let
          excess = enclosed(off[0], off[1], off[2]) + enclosed(off[0], off[2], off[3])
          (was, now) = (opening.frame, held.frame)
          carried = dot(was.axis_right, off[0]) * now.axis_right +
              dot(was.axis_up, off[0]) * now.axis_up + dot(was.forward, off[0]) * now.forward
        check abs(angleTurned(was, now) - 4.0 * excess) < 1.0e-9
        check norm(carried + -1.0 * off[0]) < 1.0e-9
        check held.pivot =~ opening.pivot
        check held.distance =~ opening.distance


  test "a finger's orbit keeps the point it took hold of under it, pixel for pixel":
    # Rate turned orbit by angle that moved nothing under finger at its own pace.
    #   Only what stood at one depth in front of pivot kept up.
    #   Point held on sphere about pivot is carried from pixel finger left to pixel it reached
    #       instead.
    const (wide, tall) = (390, 844)
    proc heldUnder(camera: Camera, at: ScreenPosition, radius: float): Position =
      ## Place point finger holds under pixel.
      pointHeld(camera.eye, camera.pivot, camera.headingThrough(camera.frame, wide, tall, at),
        radius)
    var rolled = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    rolled.roll(0.5)
    let steep = cameraAround(ORIGIN, 19.0, Direction(x: 12, y: 21, z: -20))
    for opening in [initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED), rolled, steep]:
      # Single point, held by least sphere; and wide selection, held by its own reach.
      for reach_selection in [0.0, 6.0]:
        let radius = opening.radiusHeld(wide, tall, reach_selection)
        for (start, finish) in [
          (ScreenPosition(x: 195.0, y: 422.0), ScreenPosition(x: 250.0, y: 422.0)),
          (ScreenPosition(x: 170.0, y: 380.0), ScreenPosition(x: 220.0, y: 470.0)),
          (ScreenPosition(x: 240.0, y: 470.0), ScreenPosition(x: 160.0, y: 390.0)),
        ]:
          let taken = opening.heldUnder(start, radius)
          for steps in [1, 16]:
            var
              carried = opening
              at = start
            for step in 1..steps:
              let
                reached = float(step) / float(steps)
                next = ScreenPosition(
                  x: start.x + reached * (finish.x - start.x),
                  y: start.y + reached * (finish.y - start.y),
                )
              carried.turnFollowing(at, next, wide, tall, has_selection = true,
                reach_selection = reach_selection)
              at = next
            check carried.heldUnder(finish, radius) =~ taken
            check carried.pivot =~ opening.pivot
            check carried.distance =~ opening.distance
            # Trackball turns least, by ruling of 2026-10-18.
            #   One step turns by angle between point taken and point reached, about pivot.
            if steps == 1:
              let
                (taken_off, reached_off) =
                  (taken - opening.pivot, opening.heldUnder(finish, radius) - opening.pivot)
                between = arccos(clamp(
                  dot(taken_off, reached_off) / (norm(taken_off) * norm(reached_off)), -1.0, 1.0
                ))
              check abs(angleTurned(opening.frame, carried.frame) - between) < 1.0e-9
          # Drag that comes back brings camera back.
          var back = opening
          back.turnFollowing(start, finish, wide, tall, has_selection = true,
            reach_selection = reach_selection)
          back.turnFollowing(finish, start, wide, tall, has_selection = true,
            reach_selection = reach_selection)
          check back.eye =~ opening.eye
          check back.frame.axis_up =~ opening.frame.axis_up
    # Least sphere spans third of short side on screen; eye stays outside every one.
    let
      opened = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
      least = opened.radiusHeld(wide, tall, 0.0)
      rim = projectToScreen(
        opened.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        opened.pivot + least * opened.frame.axis_right,
      )
    check abs((rim.x - float(wide) / 2.0) - float(wide) / 3.0) < 1.0
    check opened.radiusHeld(wide, tall, 100.0) < opened.distance
    # Finger off sphere still turns view, with pivot standing.
    var outside = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    outside.turnFollowing(ScreenPosition(x: 20.0, y: 100.0), ScreenPosition(x: 60.0, y: 140.0),
      wide, tall, has_selection = true)
    check not (outside.eye =~ initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED).eye)
    check outside.pivot =~ initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED).pivot


  test "a finger's free aim keeps what it took hold of under it, pixel for pixel":
    # Rate turned sight by angle screen does not show: 3.6 times as far as finger on 1200
    #   by 900 page. Carrying sky under one pixel to other keeps it under finger instead.
    const (wide, tall) = (390, 844)
    proc seenThrough(camera: Camera, at: ScreenPosition): Direction =
      ## Read unit sight through pixel.
      let heading = camera.headingThrough(camera.frame, wide, tall, at)
      (1.0 / norm(heading)) * heading
    var rolled = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    rolled.roll(0.5)
    let steep = cameraAround(ORIGIN, 19.0, Direction(x: 12, y: 21, z: -20))
    for opening in [initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED), rolled, steep]:
      for (start, finish) in [
        (ScreenPosition(x: 195.0, y: 422.0), ScreenPosition(x: 300.0, y: 422.0)),
        (ScreenPosition(x: 100.0, y: 200.0), ScreenPosition(x: 160.0, y: 700.0)),
        (ScreenPosition(x: 350.0, y: 800.0), ScreenPosition(x: 40.0, y: 100.0)),
      ]:
        let taken = opening.seenThrough(start)
        for steps in [1, 16]:
          var
            carried = opening
            at = start
          for step in 1..steps:
            let
              reached = float(step) / float(steps)
              next = ScreenPosition(
                x: start.x + reached * (finish.x - start.x),
                y: start.y + reached * (finish.y - start.y),
              )
            carried.turnFollowing(at, next, wide, tall, has_selection = false)
            at = next
          check carried.seenThrough(finish) =~ taken
          check carried.eye =~ opening.eye
          check carried.rollHeld.get =~ opening.rollHeld.get
        # Drag that comes back brings camera back.
        var back = opening
        back.turnFollowing(start, finish, wide, tall, has_selection = false)
        back.turnFollowing(finish, start, wide, tall, has_selection = false)
        check back.frame.forward =~ opening.frame.forward
        check back.frame.axis_up =~ opening.frame.axis_up


  test "a finger's drag passes over the pole, and the picture follows the finger past it":
    # Across axis stays level through pole, so sight turns in its own upright plane.
    #   Camera comes down far side upside down, keeping its across.
    const (wide, tall) = (390, 844)
    proc dragged(camera: Camera; is_picked: bool; across, down: float): Camera =
      ## Drag finger from middle of canvas by these pixels, in one step.
      let middle = ScreenPosition(x: float(wide) / 2.0, y: float(tall) / 2.0)
      result = camera
      result.turnFollowing(middle, ScreenPosition(x: middle.x + across, y: middle.y + down),
        wide, tall, has_selection = is_picked)
    proc sweptBy(camera: Camera; across, down: float): (float, float) =
      ## Read how far orbit's drag carries near side, between eye and pivot, across screen.
      let
        near_side = camera.eye + 0.4 * camera.distance * camera.frame.forward
        aspect = float(wide) / float(tall)
        was = projectToScreen(camera.initMatrixViewProjection(aspect), wide, tall, near_side)
        swung = camera.dragged(true, across, down)
        now_at = projectToScreen(swung.initMatrixViewProjection(aspect), wide, tall, near_side)
      (now_at.x - was.x, now_at.y - was.y)
    let opening = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    # Orbit climbs past straight down in drags down from middle.
    #   Near side follows finger on both sides.
    var over = opening
    for step in 1..4: over = over.dragged(true, 0.0, 80.0)
    check dot(over.frame.axis_up, UP_WORLD) < 0.0
    check over.frame.axis_right =~ opening.frame.axis_right
    check over.pivot =~ opening.pivot
    for camera in [opening, over]:
      check camera.sweptBy(20.0, 0.0)[0] > 0.0
      check camera.sweptBy(0.0, 20.0)[1] > 0.0
    # Look passes under its feet same way: three drags up nearly whole canvas.
    var under = opening
    for step in 1..3:
      under.turnFollowing(ScreenPosition(x: 195.0, y: 800.0), ScreenPosition(x: 195.0, y: 44.0),
        wide, tall, has_selection = false)
    check dot(under.frame.axis_up, UP_WORLD) < 0.0
    check under.frame.axis_right =~ opening.frame.axis_right
    check under.eye =~ opening.eye
    # Sight exactly along world up names no level across, and camera's own stands in.
    let pole = initCamera(
      eye = opening.pivot + Direction(x: 0, y: 0, z: opening.distance),
      pivot = opening.pivot,
    )
    check abs(dot(pole.frame.forward, UP_WORLD)) =~ 1.0
    let past = pole.dragged(true, 0.0, 60.0)
    check abs(dot(past.frame.forward, UP_WORLD)) < 1.0 - 1.0e-3
    check past.frame.axis_right =~ pole.frame.axis_right
    check past.pivot =~ pole.pivot
    let spun = pole.dragged(true, 60.0, 0.0)
    check spun.pivot =~ pole.pivot
    check abs(dot(spun.frame.axis_right, spun.frame.forward)) < TOLERANCE_TEST
    check abs(norm(spun.frame.forward) - 1.0) < TOLERANCE_TEST


  test "an orbit's drag turns the view alike at every height, over the top too":
    # Case as found on published page, 2026-10-18:
    #   Architect's mouse orbit of picked point behaved oddly near top.
    #   Turntable yawed about world up, which near pole lies along sight.
    #     Drag spun picture about middle, and pitch could not reach height asked.
    #     Point grabbed slipped from under pointer.
    # Swept: heights from level to straight down and past it, two headings, rolled view.
    #   Drags at middle, near top edge, off sphere and down, in 1 step or 16.
    #   Seen from camera's own axes before it, each drag turns view same at every stance.
    #   Point taken at press stays under pointer.
    const (wide, tall) = (390, 844)
    let middle = ScreenPosition(x: float(wide) / 2.0, y: float(tall) / 2.0)
    proc heldUnder(camera: Camera, at: ScreenPosition, radius: float): Position =
      ## Place point drag holds under pixel.
      pointHeld(camera.eye, camera.pivot, camera.headingThrough(camera.frame, wide, tall, at),
        radius)
    proc turnSeen(before, after: Camera): array[9, float] =
      ## Read each axis after turn along each axis before it: turn as camera itself sees it.
      let (was, now) = (before.frame, after.frame)
      for i, a in [now.axis_right, now.axis_up, now.forward]:
        for j, b in [was.axis_right, was.axis_up, was.forward]:
          result[3*i+j] = dot(a, b)
    proc dragged(camera: Camera; start, finish: ScreenPosition; steps: int): Camera =
      ## Drag from `start` to `finish` in `steps` equal steps, with selection.
      result = camera
      var at = start
      for step in 1..steps:
        let
          reached = float(step) / float(steps)
          next = ScreenPosition(
            x: start.x + reached * (finish.x - start.x),
            y: start.y + reached * (finish.y - start.y),
          )
        result.turnFollowing(at, next, wide, tall, has_selection = true)
        at = next
    # Stances: level to straight down and past it, at two headings, and rolled.
    var stances: seq[Camera]
    for heading in [0.3, 2.1]:
      for degrees in [0.0, 45.0, 80.0, 88.0, 89.9, 90.0]:
        let height = degToRad(degrees)
        stances.add cameraAround(
          ORIGIN,
          19.0,
          Direction(x: cos(height) * cos(heading), y: cos(height) * sin(heading), z: sin(height)),
        )
    var rolled = stances[2]
    rolled.roll(0.5)
    stances.add rolled
    var over = stances[0]
    for step in 1..4:
      over = over.dragged(middle, ScreenPosition(x: middle.x, y: middle.y + 80.0), 1)
    check dot(over.frame.axis_up, UP_WORLD) < 0.0  # Past straight down, upside down.
    stances.add over
    let drags = [
      (middle, ScreenPosition(x: middle.x + 100.0, y: middle.y)),
      (ScreenPosition(x: 315.0, y: 170.0), ScreenPosition(x: 215.0, y: 170.0)),
      (ScreenPosition(x: 40.0, y: 100.0), ScreenPosition(x: 140.0, y: 160.0)),
      (middle, ScreenPosition(x: middle.x, y: middle.y + 100.0)),
    ]
    for (start, finish) in drags:
      for steps in [1, 16]:
        let seen_level = turnSeen(stances[0], stances[0].dragged(start, finish, steps))
        for stance in stances:
          let
            radius = stance.radiusHeld(wide, tall, 0.0)
            taken = stance.heldUnder(start, radius)
            carried = stance.dragged(start, finish, steps)
            seen = turnSeen(stance, carried)
          for k in 0..<9: check abs(seen[k] - seen_level[k]) < 1.0e-9
          # Direction off pivot is what turn carries; off sphere, distance slips by design.
          let
            off_taken = taken - stance.pivot
            off_now = carried.heldUnder(finish, radius) - carried.pivot
          check norm((1.0 / norm(off_now)) * off_now + -((1.0 / norm(off_taken)) * off_taken)) <
              1.0e-9
          check carried.pivot =~ stance.pivot
          check carried.distance =~ stance.distance


  test "a roll carries the picture the way the reader turns":
    # Sign is about what reader sees, so it is read off screen rather than off axes.
    #   Twist sent its screen angle through unturned, and picture rolled against
    #   fingers.
    const (wide, tall) = (1200, 900)
    var camera = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    let above = camera.pivot + 3.0 * camera.frame.axis_up
    proc seenAt(c: Camera): float =
      ## Read how far across screen point above pivot projects, for camera `c`.
      projectToScreen(c.initMatrixViewProjection(float(wide) / float(tall)), wide, tall, above).x
    let before = seenAt(camera)
    check before =~ float(wide) / 2.0  # Straight above middle, so any swing is roll's.
    camera.roll(0.2)
    # Point above middle swings left, which reads anticlockwise.
    #   Positive roll is anticlockwise, and pointer negates its clockwise screen angle to match.
    check seenAt(camera) < before
    # Eye and sight are untouched by it, which is what makes roll sixth freedom.
    check camera.eye =~ initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED).eye
    check camera.frame.forward =~ initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED).frame.forward


  test "held keys compose, and letting one go leaves the other running":
    var
      interaction = Interaction(is_enabled: true)
      camera = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
    # With selection W and space both rise over pivot.
    #   So held together they rise twice as fast, and pivot stands.
    #   Tenth of second keeps both well short of overhead.
    let (pivot, elevation) = (camera.pivot, camera.elevation)
    interaction.holdKey(Key.W)
    interaction.holdKey(Key.Space)
    interaction.driveHeld(camera, 0.1, has_selection = true)
    check camera.elevation =~ elevation + 2.0 * 0.1 * RISE_SECOND
    check camera.pivot =~ pivot

    interaction.releaseKey(Key.Space)
    interaction.driveHeld(camera, 0.1, has_selection = true)
    check camera.elevation =~ elevation + 3.0 * 0.1 * RISE_SECOND  # W still rises alone.
    check camera.pivot =~ pivot


  test "with no selection a held key flies along the camera's own axes":
    # Fly reading of movement key rather than map one: forward dives where sight dives.
    #   Up is camera's own up, so rolled camera rises toward its own ceiling.
    var
      interaction = Interaction(is_enabled: true, speed_ship: 20.0)
      camera = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 16))
    camera.roll(0.7)
    let (eye_start, axes_start, pivot_start) = (camera.eye, camera.frame, camera.pivot)
    interaction.holdKey(Key.W)
    interaction.driveHeld(camera, 1.0, has_selection = false)
    let step = camera.eye - eye_start
    # Whole step lies along sight, and sight is steeply down, so height is lost.
    check dot(step, axes_start.forward) =~ norm(step)
    check step.z < 0.0
    # Nothing turned: flight slides and never turns.
    check camera.frame.forward =~ axes_start.forward
    check camera.frame.axis_up =~ axes_start.axis_up
    # Pivot rides along, so distance to it stays: flight is ship's, and spends none of it.
    #   Spent, it ran down to near floor and flight stalled short of pivot (repository
    #   issue 535). Near clip takes its scale from nearest object in view instead.
    check camera.distance =~ 20.0
    check camera.pivot =~ pivot_start + step
    check camera.distanceNear =~ camera.distance * FACTOR_CLIP_NEAR

    # Strafe carries pivot along instead: what stands ahead keeps its depth.
    var strafed = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 16))
    interaction.releaseKey(Key.W)
    interaction.holdKey(Key.D)
    interaction.driveHeld(strafed, 1.0, has_selection = false)
    check strafed.distance =~ 20.0
    interaction.releaseKey(Key.D)
    interaction.holdKey(Key.W)

    # Space rises along camera's own up, which roll has tipped off world up.
    var lifted = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 16))
    lifted.roll(0.7)
    let axes_lifted = lifted.frame
    interaction.releaseKey(Key.W)
    interaction.holdKey(Key.Space)
    let eye_lifted = lifted.eye
    interaction.driveHeld(lifted, 1.0, has_selection = false)
    check dot(lifted.eye - eye_lifted, axes_lifted.axis_up) =~ norm(lifted.eye - eye_lifted)
    check abs(dot(lifted.eye - eye_lifted, UP_WORLD)) < norm(lifted.eye - eye_lifted)


  test "flight climbs toward the ship's own speed, whatever the pointer or the pivot":
    # Two halves of one hold cover more ground than first half twice over.
    #   That is because speed is still climbing.
    #   What reads as spaceship rather than as constant rate.
    var interaction = Interaction(is_enabled: true, speed_ship: 20.0, depth_pointer: some(20.0))
    interaction.holdKey(Key.W)
    var camera = cameraAround(ORIGIN, 20.0, Direction(x: 1, y: 0, z: 0))
    let eye_start = camera.eye
    interaction.driveHeld(camera, 0.5, has_selection = false)
    let
      first = norm(camera.eye - eye_start)
      eye_middle = camera.eye
    interaction.driveHeld(camera, 0.5, has_selection = false)
    let second = norm(camera.eye - eye_middle)
    check second > first
    check first + second =~ distanceTravelled(0.0, 1.0, 20.0)

    # Ship's speed is camera's alone.
    #   Pointer over something near, and distance to pivot at near floor, leave step as it was.
    #   Both set speed once, and flight crawled near pivot.
    for (depth, distance) in [(some(0.002), 20.0), (none(float), 1.0e-12)]:
      var ship = Interaction(is_enabled: true, speed_ship: 20.0, depth_pointer: depth)
      ship.holdKey(Key.W)
      var other = cameraAround(ORIGIN, distance, Direction(x: 1, y: 0, z: 0))
      let eye_other = other.eye
      ship.driveHeld(other, 1.0, has_selection = false)
      check norm(other.eye - eye_other) =~ distanceTravelled(0.0, 1.0, 20.0)

    # Letting go forgets speed reached, so flight taken up again starts from rest.
    interaction.releaseKey(Key.W)
    check interaction.seconds_travelling =~ 0.0


  test "a long flight keeps its pace, and never stalls short of the pivot":
    # Fault: flight ahead held pivot and spent distance to it, and that distance capped speed.
    #   So eye closed on pivot and stalled (repository issue 535):
    #     19 units in first ten seconds, then 2.2e-4, 2.3e-9 and 1.1e-12.
    #   Each later span now covers ship's speed times its length.
    var
      interaction = Interaction(is_enabled: true, speed_ship: 19.0)
      camera = cameraAround(ORIGIN, 19.0, Direction(x: 1, y: 2, z: 1))
    interaction.holdKey(Key.W)
    interaction.driveHeld(camera, 10.0, has_selection = false)
    for _ in 1..3:
      let eye_before = camera.eye
      for _ in 1..600:
        interaction.driveHeld(camera, 1.0 / 60.0, has_selection = false)
      check abs(norm(camera.eye - eye_before) - 190.0) < 1.0e-3
      check camera.distance =~ 19.0


  test "plus and minus set the ship's speed with no selection, and dolly with one":
    # Ship's speed is reader's alone, and these two keys are how reader sets it.
    #   Each second held scales it by `FACTOR_DOLLY_SECOND`, as each scales distance to pivot
    #       with selection.
    #   Nothing moves while they set it.
    var
      interaction = Interaction(is_enabled: true, speed_ship: 19.0)
      camera = cameraAround(ORIGIN, 19.0, Direction(x: 1, y: 2, z: 1))
    let stance = camera.stance
    interaction.holdKey(Key.Plus)
    interaction.driveHeld(camera, 1.0, has_selection = false)
    check interaction.speed_ship =~ 19.0 * FACTOR_DOLLY_SECOND
    check camera.stance == stance
    interaction.releaseKey(Key.Plus)
    interaction.holdKey(Key.Minus)
    interaction.driveHeld(camera, 2.0, has_selection = false)
    check interaction.speed_ship =~ 19.0 / FACTOR_DOLLY_SECOND
    # Shift hastens this rate as it does every other.
    interaction.holdKey(Key.Shift)
    interaction.driveHeld(camera, 0.25, has_selection = false)
    check interaction.speed_ship =~ 19.0 / pow(FACTOR_DOLLY_SECOND, 2.0)
    interaction.releaseKey(Key.Shift)
    interaction.releaseKey(Key.Minus)

    # Bounds hold however long either key is held.
    interaction.speed_ship = SPEED_CEILING
    interaction.holdKey(Key.Plus)
    interaction.driveHeld(camera, 3.0, has_selection = false)
    check interaction.speed_ship =~ SPEED_CEILING
    interaction.releaseKey(Key.Plus)
    interaction.speed_ship = SPEED_FLOOR
    interaction.holdKey(Key.Minus)
    interaction.driveHeld(camera, 3.0, has_selection = false)
    check interaction.speed_ship =~ SPEED_FLOOR
    interaction.releaseKey(Key.Minus)

    # With selection same key dollies, and speed stands.
    interaction.speed_ship = 19.0
    interaction.holdKey(Key.Plus)
    interaction.driveHeld(camera, 1.0, has_selection = true)
    check camera.distance =~ 19.0 / FACTOR_DOLLY_SECOND
    check interaction.speed_ship =~ 19.0


  test "the ship opens at the opening's distance to the pivot each second, and home leaves it":
    # Read once, at open, off frame opening fits: phone opens farther out, so faster.
    check speedOpening(WIDTH_OPENED, HEIGHT_OPENED) =~
        initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED).distance
    check speedOpening(390, 844) > speedOpening(WIDTH_OPENED, HEIGHT_OPENED)
    # Home returns stance, and leaves speed reader set, as it leaves lens.
    var
      interaction = Interaction(is_enabled: true, speed_ship: 4.0)
      camera = cameraAround(ORIGIN, 3.0, Direction(x: 1, y: 2, z: 1))
    discard interaction.applyAction(
      camera, initScene(), KeyAction.ViewHome, WIDTH_OPENED, HEIGHT_OPENED
    )
    check interaction.speed_ship =~ 4.0


  test "roll reaches the camera in either state, and free turning in one":
    # `camera.orbit` composes motion now and carries roll through, so roll is granted
    #   with selection as without one.
    var interaction = Interaction(is_enabled: true)
    interaction.holdKey(Key.E)
    var
      flying = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
      held = flying
    interaction.driveHeld(flying, 0.5, has_selection = false)
    interaction.driveHeld(held, 0.5, has_selection = true)
    let upright = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
    # Both rolled, by exactly as much, and neither turned sight or moved eye.
    check flying.frame.axis_up =~ held.frame.axis_up
    check abs(dot(flying.frame.axis_up, upright.frame.axis_right)) > TOLERANCE_TEST
    check flying.eye =~ held.eye
    check flying.frame.forward =~ upright.frame.forward
    check held.frame.forward =~ upright.frame.forward
    # Roll then orbit keeps that roll, which is what earns it selected state.
    held.orbit(0.3, 0.1)
    check abs(dot(held.frame.axis_right, UP_WORLD)) > TOLERANCE_TEST

    # Arrows turn in place with no selection, and orbit about pivot with one.
    interaction.releaseKeysAll()
    interaction.holdKey(Key.Left)
    var
      turning = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
      orbiting = turning
    let eye_start = turning.eye
    interaction.driveHeld(turning, 0.5, has_selection = false)
    interaction.driveHeld(orbiting, 0.5, has_selection = true)
    check turning.eye =~ eye_start
    check norm(orbiting.eye - eye_start) > TOLERANCE_TEST
    # Both swing sight same way, so one key reads same in either state.
    check dot(turning.frame.forward, orbiting.frame.forward) > 0.0


  test "how far a hold travels depends on how long it was held":
    # Whole point of driving movement per frame:
    #   Rate stated per second, multiplied by frame's own elapsed time.
    #   So fast machine and slow one agree.
    var interaction = Interaction(is_enabled: true)
    interaction.holdKey(Key.W)
    var
      once = cameraAround(ORIGIN, 20.0, Direction(x: 10, y: 0, z: 3))
      twice = cameraAround(ORIGIN, 20.0, Direction(x: 10, y: 0, z: 3))
    interaction.driveHeld(once, 0.5, has_selection = true)
    interaction.driveHeld(twice, 1.0, has_selection = true)
    check norm(twice.pivot - ORIGIN) =~ 2.0 * norm(once.pivot - ORIGIN)

    # Dolly is one that compounds rather than adding.
    #   So it takes rate to power of elapsed seconds: two half-seconds must equal one whole one.
    interaction.releaseKey(Key.W)
    interaction.holdKey(Key.Minus)
    var
      halves = cameraAround(ORIGIN, 20.0, Direction(x: 10, y: 0, z: 3))
      whole = cameraAround(ORIGIN, 20.0, Direction(x: 10, y: 0, z: 3))
    interaction.driveHeld(halves, 0.5, has_selection = true)
    interaction.driveHeld(halves, 0.5, has_selection = true)
    interaction.driveHeld(whole, 1.0, has_selection = true)
    check halves.distance =~ whole.distance
    check whole.distance =~ 20.0 * FACTOR_DOLLY_SECOND


  test "shift makes every movement key faster, and changes none of them":
    var interaction = Interaction(is_enabled: true)
    interaction.holdKey(Key.W)
    var
      plain = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
      hastened = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
    interaction.driveHeld(plain, 0.25, has_selection = true)
    interaction.holdKey(Key.Shift)
    interaction.driveHeld(hastened, 0.25, has_selection = true)
    # W orbits with selection, so read swing of sight rather than step of pivot.
    let
      upright = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4)).frame.forward
      risen = arccos(clamp(dot(plain.frame.forward, upright), -1.0, 1.0))
      risen_fast = arccos(clamp(dot(hastened.frame.forward, upright), -1.0, 1.0))
    check risen_fast =~ FACTOR_HASTE * risen
    # Same direction, not different binding -- which is what shift+arrow used to mean.
    check hastened.elevation > plain.elevation

    var
      turned = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
      turned_fast = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
    interaction.releaseKeysAll()
    interaction.holdKey(Key.Left)
    interaction.driveHeld(turned, 0.25, has_selection = true)
    interaction.holdKey(Key.Shift)
    interaction.driveHeld(turned_fast, 0.25, has_selection = true)
    # Read swing of sight itself, not azimuth.
    #   Orbit turns about camera's own up, which is not world up once elevation is off level.
    #   So azimuth is no longer linear in it.
    #   Frame is orthonormal, so sight sweeps exactly angle asked for.
    let
      forward_start = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4)).frame.forward
      swung = arccos(clamp(dot(turned.frame.forward, forward_start), -1.0, 1.0))
      swung_fast = arccos(clamp(dot(turned_fast.frame.forward, forward_start), -1.0, 1.0))
    check swung_fast =~ FACTOR_HASTE * swung


  test "letting go of everything at once stops the camera, however it lost the release":
    # Window that loses focus never sees key up.
    #   Key left held moves camera forever with no press able to stop it.
    var
      interaction = Interaction(is_enabled: true)
      camera = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 4))
    interaction.holdKey(Key.W)
    interaction.holdKey(Key.Shift)
    check interaction.keys_held.len == 2
    interaction.releaseKeysAll()
    check interaction.keys_held.len == 0
    let standing = camera.pivot
    interaction.driveHeld(camera, 1.0, has_selection = true)
    check camera.pivot =~ standing


  test "each key that acts at a press does its own thing, and moves nothing while held":
    var scene = initScene()
    scene.addObject(GENERAL_POINTS[0], "a", Ink.Rose)
    var
      interaction = Interaction(is_enabled: true)
      camera = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    let opening = camera

    # Home returns to placement both builds open at, from wherever reader has gone.
    #   Stance alone: lens reader set stays theirs.
    camera.travel(3.0, 2.0, 1.0)
    camera.orbit(0.5, 0.2)
    camera.degrees_field_of_view = 70.0
    discard interaction.applyAction(camera, scene, KeyAction.ViewHome, WIDTH_OPENED, HEIGHT_OPENED)
    check camera.pivot =~ opening.pivot
    check camera.distance =~ opening.distance
    check camera.azimuth =~ opening.azimuth
    check camera.elevation =~ opening.elevation
    check camera.degrees_field_of_view =~ 70.0

    # Framing is standing offer's own job, so key itself moves nothing.
    #   Each front end releases its tween's goal and `framing.offerAim` aims afresh next frame.
    check interaction.applyAction(
      camera, scene, KeyAction.FrameSelection, WIDTH_OPENED, HEIGHT_OPENED
    ).isNone
    check camera.pivot =~ opening.pivot
    check camera.distance =~ opening.distance

    # And key held down is not action at all, however long it is held.
    interaction.holdKey(Key.F)
    interaction.driveHeld(camera, 1.0, has_selection = true)
    check camera.pivot =~ opening.pivot


  test "enter reports the focused handle for the caller to select, and nothing before then":
    var scene = initScene()
    scene.addObject(GENERAL_POINTS[0], "a", Ink.Rose)
    scene.addObject(GENERAL_POINTS[1], "b", Ink.Rose)
    var
      interaction = Interaction(is_enabled: true)
      camera = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    # Pressing enter before stepping anywhere is no-op, not select of handle zero.
    check interaction.applyAction(
      camera, scene, KeyAction.SelectFocused, WIDTH_OPENED, HEIGHT_OPENED
    ).isNone
    discard interaction.applyAction(camera, scene, KeyAction.FocusNext, WIDTH_OPENED, HEIGHT_OPENED)
    check interaction.index_focus == some(0)
    check interaction.applyAction(
      camera, scene, KeyAction.SelectFocused, WIDTH_OPENED, HEIGHT_OPENED
    ) == some(0)


  test "a focus whose object is removed is dropped rather than left pointing at freed storage":
    var scene = initScene()
    scene.addObject(GENERAL_POINTS[0], "a", Ink.Rose)
    var
      interaction = Interaction(is_enabled: true)
      camera = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    discard interaction.applyAction(camera, scene, KeyAction.FocusNext, WIDTH_OPENED, HEIGHT_OPENED)
    check interaction.index_focus == some(0)
    scene.removeObject(0)
    interaction.pruneFocus(scene)
    check interaction.index_focus.isNone


  test "a camera move is not a hover, however much it sweeps the pointer past":
    # Hover is recomputed from cursor every frame.
    #   So pan drags ring across every object it sweeps.
    #   Held W lights up whatever slides under cursor standing still.
    #   Neither gesture is pointing at anything.
    var scene = initScene()
    let pivot = Position(x: 0, y: 0, z: 0)
    scene.addObject(pivot.toMultivector, "p", Ink.Rose)
    var
      interaction = Interaction(is_enabled: true)
      camera = cameraAround(pivot, 10.0, Direction(x: 1, y: 0, z: 0))
    let view_projection = camera.initMatrixViewProjection(800.0 / 600.0)
    proc hovering(interaction: var Interaction): Option[int] =
      ## Update hover over scene where cursor stands, and report object hovered.
      interaction.updateHover(
        scene,
        camera,
        camera.drawExtentFor(600, 0.0),
        view_projection,
        800,
        600,
      )
      interaction.index_hover
    interaction.updateCursor(400.0, 300.0)  # Straight at object.
    check interaction.hovering == some(0)

    interaction.is_dragging_camera = true
    check interaction.hovering.isNone
    interaction.is_dragging_camera = false
    check interaction.hovering == some(0)  # And back frame gesture ends.

    interaction.holdKey(Key.W)
    check interaction.hovering.isNone
    interaction.releaseKey(Key.W)
    check interaction.hovering == some(0)

    # Shift alone moves nothing, so it is not camera move and hover stands.
    interaction.holdKey(Key.Shift)
    check interaction.hovering == some(0)
    interaction.releaseKey(Key.Shift)

    # *construction* drag is opposite case: what it points at is whole gesture.
    check interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    check interaction.hovering == some(0)


  test "keyboard focus is not hover, and a pointer moving does not erase it":
    # Whole reason `index_focus` is its own field:
    #   `updateHover` recomputes hover from cursor every frame.
    #   So focus stored there would be gone before it was drawn.
    var scene = initScene()
    let pivot = Position(x: 0, y: 0, z: 0)
    scene.addObject(pivot.toMultivector, "p", Ink.Rose)
    scene.addObject(GENERAL_POINTS[5], "far", Ink.Rose)
    var
      interaction = Interaction(is_enabled: true)
      camera = cameraAround(pivot, 10.0, Direction(x: 1, y: 0, z: 0))
    discard interaction.applyAction(camera, scene, KeyAction.FocusNext, WIDTH_OPENED, HEIGHT_OPENED)
    check interaction.index_focus == some(0)
    interaction.updateCursor(799.0, 1.0)  # Corner, away from everything.
    interaction.updateHover(
      scene,
      camera,
      camera.drawExtentFor(600, 0.0),
      camera.initMatrixViewProjection(800.0 / 600.0),
      800,
      600,
    )
    check interaction.index_hover != interaction.index_focus
    check interaction.index_focus == some(0)


  test "a drag that keeps moving never opens its menu, however long it stays on pivot":
    # Dwell measures being *still*, not being over something.
    #   It once ran on presence alone.
    #     Slow finger crossing one large object then had menu open on it mid-gesture.
    #     Plane's disc spans most of phone screen.
    #     Construction it was in middle of then released into menu and built nothing.
    #   Found by driving real touch drag, not by reading code.
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(100.0, 100.0)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.index_hover = some(1)
    for step in 1..20:
      # Three times dwell, and never still for two frames together.
      interaction.updateCursor(100.0 + 2.0 * PIXELS_TAP_SLOP * float(step), 100.0)
      interaction.updateDrag(scene, 0.15 * SECONDS_DWELL_MENU * float(step))
      check interaction.menu.isNone
    # Stop moving, and same drag opens it dwell later.
    #   Clock is restarted, not disabled, so gesture reader actually wanted still works.
    #   Dwell past last movement with room to spare.
    #     What is being checked here is that clock restarts rather than stops.
    #     It is not where its own boundary lies, and two tests below pin that boundary exactly.
    interaction.updateDrag(scene, 0.15 * SECONDS_DWELL_MENU * 20.0 + 1.5 * SECONDS_DWELL_MENU)
    check interaction.menu.isSome


  test "a drift smaller than the tap slop still counts as holding still":
    # Other half of rule: hand shakes.
    #   Dwell that any tremor could restart is dwell nobody can ever reach.
    #   So threshold is same fingertip slop that decides press from drag rather than exact equality.
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(100.0, 100.0)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    interaction.index_hover = some(1)
    for step in 1..4:
      interaction.updateCursor(100.0 + 0.2 * PIXELS_TAP_SLOP * float(step), 100.0)
      interaction.updateDrag(scene, 0.2 * SECONDS_DWELL_MENU * float(step))
    interaction.updateDrag(scene, SECONDS_DWELL_MENU)
    check interaction.menu.isSome


  test "leaving the pivot restarts the dwell, so pausing on the way across never opens":
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[0], "a", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "b", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 1000.0)
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 1000.0 + 0.9 * SECONDS_DWELL_MENU)
    check interaction.menu.isNone
    interaction.index_hover = none(int)  # Slipped off pivot.
    interaction.updateDrag(scene, 1000.0 + 0.95 * SECONDS_DWELL_MENU)
    check interaction.preview.isNone
    interaction.index_hover = some(1)  # And back on, with dwell owed in full again.
    interaction.updateDrag(scene, 1000.0 + 1.5 * SECONDS_DWELL_MENU)
    check interaction.menu.isNone


  test "the rubber-band warns before the release, never after it":
    var scene = initScene()
    scene.addObject(GENERAL_FIRST[2], "G", Ink.Rose)
    scene.addObject(GENERAL_SECOND[0], "f", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.index_hover = some(0)
    discard interaction.beginDrag(arming = MenuArming.OnDwell, now = 0.0)
    # Crossing empty space says nothing either way.
    interaction.index_hover = none(int)
    interaction.updateDrag(scene, 0.0)
    check interaction.inkOfDrag(scene.inkNext) == Ink.Guide
    # Standing over pair that makes nothing wears reserved magenta, and shows no preview.
    #   Two signals, so warning is never colour alone.
    interaction.index_hover = some(1)
    interaction.updateDrag(scene, 0.0)
    check interaction.inkOfDrag(scene.inkNext) == Ink.Invalid
    check interaction.preview.isNone


  test "disabled interaction never hovers":
    var scene = initScene()
    scene.addObject(POINTS[0], "a", Ink.Rose)
    var interaction = Interaction(is_enabled: false)
    let camera = cameraAround(PLACES[0], 10.0, Direction(x: 1, y: 0, z: 0))
    interaction.updateCursor(400.0, 300.0)
    interaction.updateHover(
      scene,
      camera,
      camera.drawExtentFor(600, 0.0),
      camera.initMatrixViewProjection(800.0 / 600.0),
      800,
      600,
    )
    check interaction.index_hover.isNone


  test "enabled interaction hovers the object under the cursor":
    var scene = initScene()
    let pivot = Position(x: 0, y: 0, z: 0)
    scene.addObject(pivot.toMultivector, "p", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    let camera = cameraAround(pivot, 10.0, Direction(x: 1, y: 0, z: 0))
    interaction.updateCursor(400.0, 300.0)
    interaction.updateHover(
      scene,
      camera,
      camera.drawExtentFor(600, 0.0),
      camera.initMatrixViewProjection(800.0 / 600.0),
      800,
      600,
    )
    check interaction.index_hover == some(0)


  test "a cursor away from the view hovers nothing, until it moves over the view again":
    var scene = initScene()
    let pivot = Position(x: 0, y: 0, z: 0)
    scene.addObject(pivot.toMultivector, "p", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    let camera = cameraAround(pivot, 10.0, Direction(x: 1, y: 0, z: 0))
    template hover(): Option[int] =
      ## Pick under cursor as frame does, and read what it hovers.
      interaction.updateHover(
        scene,
        camera,
        camera.drawExtentFor(600, 0.0),
        camera.initMatrixViewProjection(800.0 / 600.0),
        800,
        600,
      )
      interaction.index_hover
    interaction.updateCursor(400.0, 300.0)
    check hover() == some(0)
    interaction.leaveView()
    check interaction.index_hover.isNone
    check not interaction.isHoverPicking
    check hover().isNone  # Cursor last read still stands over point.
    interaction.updateCursor(400.0, 300.0)
    check hover() == some(0)


  test "a hold reports no progress until one is begun, and none again once cancelled":
    var interaction = Interaction(is_enabled: true)
    check progressHold(interaction, 1000.0) == 0.0
    check not isHoldMature(interaction, 1000.0)
    interaction.beginHold(3, 1000.0)
    # Measured past grow, which fill starts after; see `swellHold`.
    const full = 1000.0 + SECONDS_SWELL_GROW + SECONDS_LONG_PRESS
    check progressHold(interaction, full) == 1.0
    interaction.cancelHold()
    check progressHold(interaction, full) == 0.0
    check not isHoldMature(interaction, full)


  test "a hold fills linearly, is clamped at both ends, and is due exactly when full":
    var interaction = Interaction(is_enabled: true)
    interaction.beginHold(0, 1000.0)
    # Fill starts once outline has grown clear of finger.
    #   So every time below is measured from end of that grow rather than from press.
    const filling = 1000.0 + SECONDS_SWELL_GROW
    # Linear, not eased: half wait is half fill.
    #   This is property that makes outline clock reader can judge remaining time from.
    #   It is what `easeOutCubic` here would break -- see `progressHold`'s own doc comment.
    check progressHold(interaction, filling + 0.5 * SECONDS_LONG_PRESS) =~ 0.5
    check progressHold(interaction, filling + 0.25 * SECONDS_LONG_PRESS) =~ 0.25
    # Nothing fills while outline is still getting out of way.
    check progressHold(interaction, 1000.0 + 0.5 * SECONDS_SWELL_GROW) == 0.0
    var previous = 0.0
    for step in 0..20:
      let progress = progressHold(interaction, filling + float(step) / 20.0 * SECONDS_LONG_PRESS)
      check progress >= previous
      previous = progress
    # Clamped below, so clock that steps backward cannot un-fill outline.
    #   Clamped above, so frame arriving late still draws whole one.
    #     It does not overshoot past it.
    check progressHold(interaction, 900.0) == 0.0
    check progressHold(interaction, filling + 10.0 * SECONDS_LONG_PRESS) == 1.0
    # Maturity lands exactly where fill completes, never frame either side of it.
    check not isHoldMature(interaction, filling + 0.999 * SECONDS_LONG_PRESS)
    check isHoldMature(interaction, filling + SECONDS_LONG_PRESS)


  test "the swell grows, waits out the whole hold, and settles only once the finger lifts":
    # Defect this pins: swell used to be half sine over fill.
    #   So outline was back to its true size at exactly moment selection landed.
    #   It shrank while reader was still deciding, and was gone when it mattered.
    var interaction = Interaction(is_enabled: true)
    interaction.beginHold(0, 1000.0)
    check swellHold(interaction, 1000.0) =~ 0.0
    check swellHold(interaction, 1000.0 + SECONDS_SWELL_GROW) =~ 1.0
    # Fully out before fill starts, so outline fills at size it will fill at.
    check swellHold(interaction, 1000.0 + SECONDS_SWELL_GROW) >=
        swellHold(interaction, 1000.0 + 0.5 * SECONDS_SWELL_GROW)

    # Check swell stays out for whole fill, past maturity, and while finger stays down.
    #   Unreleased hold never settles, however long it is held.
    const matured = 1000.0 + SECONDS_SWELL_GROW + SECONDS_LONG_PRESS
    for now in [matured - 0.5 * SECONDS_LONG_PRESS, matured, matured + 60.0]:
      check swellHold(interaction, now) =~ 1.0
      check not isHoldSpent(interaction, now)

    # And settles exactly one shrink after lift, not before and not later.
    interaction.releaseHold(matured + 5.0)
    check swellHold(interaction, matured + 5.0) =~ 1.0
    check swellHold(interaction, matured + 5.0 + SECONDS_SWELL_SHRINK) =~ 0.0
    check not isHoldSpent(interaction, matured + 5.0 + 0.5 * SECONDS_SWELL_SHRINK)
    # Frame past shrink rather than exactly on it.
    #   Subtracting two large timestamps does not land on boundary exactly.
    #   No caller asks at exact instant -- they ask once frame.
    #   What matters is that it is not spent early and is spent.
    check isHoldSpent(interaction, matured + 5.0 + 1.1 * SECONDS_SWELL_SHRINK)
    # Second lift is not second settle: first one owns clock.
    interaction.releaseHold(matured + 900.0)
    check isHoldSpent(interaction, matured + 5.0 + 1.1 * SECONDS_SWELL_SHRINK)


  test "a matured hold is taken once, and never again however long it is held":
    # Regression this pins, measured:
    #   Hold of 1.62 s selected its object and then lost it within 50 ms of lift.
    #   Caller asked "is it mature" beside its own flag for "have I acted on that".
    #   It cleared flag on release.
    #   Then still-settling hold, still mature, selected second time.
    #     It toggled it straight back off.
    var interaction = Interaction(is_enabled: true)
    interaction.beginHold(4, 1000.0)
    const matured = 1000.0 + SECONDS_SWELL_GROW + SECONDS_LONG_PRESS
    # Nothing to take while it is still filling.
    check takeHold(interaction, matured - 0.01).isNone
    check takeHold(interaction, matured) == some(4)
    # Not second time, at any later moment of hold...
    for now in [matured, matured + 0.001, matured + 5.0, matured + 600.0]:
      check takeHold(interaction, now).isNone
    # ...nor across release and its whole settle, which is exactly where it fired.
    interaction.releaseHold(matured + 5.0)
    for now in [matured + 5.0, matured + 5.0 + 0.5 * SECONDS_SWELL_SHRINK,
                matured + 5.0 + 2.0 * SECONDS_SWELL_SHRINK]:
      check takeHold(interaction, now).isNone
    # Taking it does not end it: swell still has settle to run out.
    check swellHold(interaction, matured + 5.0) =~ 1.0

    # And fresh press is fresh hold, takeable on its own terms.
    #   Asked frame past boundary rather than exactly on it.
    #     Summing large base with two small durations does not land there.
    #   Same arithmetic reads 0.9999999999997817 from base of 2000 and 1.000000000000009 from 1000.
    #   No caller asks at instant anyway -- they ask once frame.
    interaction.beginHold(7, 2000.0)
    check takeHold(interaction, 2000.0).isNone
    check takeHold(interaction, 2000.0 + SECONDS_SWELL_GROW + 1.01 * SECONDS_LONG_PRESS) == some(7)


  test "a menu opened with no pointer hangs centred above its object, inside view":
    # Point is menu's bottom middle; both front-ends hang menu from it (repository issue 632).
    let
      (width, height) = (1200.0, 900.0)
      (wide, tall) = (200.0, 40.0)
      hung = pointMenuHung(ScreenPosition(x: 400.0, y: 300.0), width, height, wide, tall)
    check hung.x == 400.0
    check hung.y == 300.0 - PIXELS_LIFT_MENU_SELECTION
    check hung.y < 300.0
    # Object near edge moves menu only as far as keeps all of it margin inside view.
    #   Point alone kept inside would leave half of menu off view, or all of it above.
    let margin = PIXELS_MARGIN_MENU_SELECTION
    check pointMenuHung(ScreenPosition(x: 400.0, y: 10.0), width, height, wide, tall).y ==
      margin + tall
    check pointMenuHung(ScreenPosition(x: 400.0, y: 2000.0), width, height, wide, tall).y ==
      height - margin
    check pointMenuHung(ScreenPosition(x: -50.0, y: 300.0), width, height, wide, tall).x ==
      margin + wide / 2
    check pointMenuHung(ScreenPosition(x: 1199.0, y: 300.0), width, height, wide, tall).x ==
      width - margin - wide / 2
    # Menu wider than view keeps its left edge inside, where its buttons begin.
    check pointMenuHung(ScreenPosition(x: 60.0, y: 300.0), 100.0, height, wide, tall).x ==
      margin + wide / 2


  test "a menu that a pointer opened, and the words beside it, stay inside the view":
    let
      (width, height) = (1200.0, 900.0)
      margin = PIXELS_MARGIN_MENU_SELECTION
      beside = pointMenuBeside(ScreenPosition(x: 400.0, y: 300.0), width, height)
    check (beside.x, beside.y) == (400.0, 300.0)
    check pointMenuBeside(ScreenPosition(x: -20.0, y: -20.0), width, height).x == margin
    let far = pointMenuBeside(ScreenPosition(x: 1190.0, y: 890.0), width, height)
    check far.x < 1190.0 and far.y < 890.0
    # Words stand under pointer, over it where view ends too soon, and never under pointer itself.
    let (wide, tall) = (200.0, 40.0)
    for (x, y) in [(400.0, 300.0), (1190.0, 300.0), (400.0, 890.0), (1190.0, 890.0), (0.0, 0.0)]:
      let corner = pointTipBeside(ScreenPosition(x: x, y: y), width, height, wide, tall)
      check corner.x >= margin and corner.x + wide <= width - margin
      check corner.y >= margin and corner.y + tall <= height - margin
      check corner.y > y or corner.y + tall < y
    # View too small for words keeps their start inside.
    check pointTipBeside(ScreenPosition(x: 50.0, y: 20.0), 100.0, 60.0, wide, tall).x == margin


  test "an arrow key moves each number to the next multiple of its step, and the other one back":
    func toRead(number: float): float = parseFloat(formatFloat(number, ffDecimal, 1))
      ## Read number back off text of field, whose last bits are its own.
    const
      samples_scale = 200  # Take this many numbers of each size and step, either side of zero.
      exponents = -3..14  # Take sizes up to `10^14` steps, last whole power under bound of them.
    var
      random = initRand(2063)
      count_parted = 0  # Count numbers whose text and product part, where naive rule fails.
    for step in [STEP_COEFFICIENT, STEP_DISTANCE, STEP_LENS]:
      for exponent in exponents:
        for _ in 1..samples_scale:
          let
            multiple = round(random.rand(-1.0..1.0) * pow(10.0, float(exponent)))
            number = toRead(step * multiple)
            up = number.stepped(step, is_up = true)
          # Number on multiple goes to its neighbour, and comes back.
          check up == step * (multiple + 1.0)
          check number.stepped(step, is_up = false) == step * (multiple - 1.0)
          check toRead(toRead(up).stepped(step, is_up = false)) == number
          if number != step * multiple: inc count_parted
          # Number between two goes to nearer end of its own gap on either side.
          let between = step * (multiple + random.rand(0.1..0.9))
          if exponent > 12: continue  # Tenth of step is under last bit of larger number.
          check between.stepped(step, is_up = true) == step * (multiple + 1.0)
          check between.stepped(step, is_up = false) == step * multiple
    check count_parted > 500

    # What reader meets: tenth over 1,000, which four figures once hid.
    check formatFloat(stepped(1000.0, STEP_COEFFICIENT, is_up = true), ffDecimal, 1) == "1000.1"
    check stepped(0.25, STEP_COEFFICIENT, is_up = true) =~ 0.3
    # Number that no step moves stays, and so does what is no number.
    for number in [1.0e14, 1.0e60, -1.0e60, Inf, -Inf]:
      check stepped(number, STEP_COEFFICIENT, is_up = true) == number
      check stepped(number, STEP_COEFFICIENT, is_up = false) == number
    check stepped(NaN, STEP_COEFFICIENT, is_up = true).isNaN


  test "text of a number stands for what its owner holds of it, and for no other number":
    for (said, number) in [(0.0, 0.0), (1000.1, 1000.1), (45.123, 45.12300109863281),
        (1235.5, 1235.5000000000002), (-2.5, -2.5), (1.0e60, 1.0e60)]:
      check said.isStanding(number)
    for (said, number) in [(1235.0, 1234.56), (0.0, 1.0e-20), (1.0e-9, 0.0), (2.5, -2.5),
        (NaN, 0.0), (0.0, NaN), (1000.1, 1000.2), (1.0, 1.0 + 2.0e-7)]:
      check not said.isStanding(number)


  test "a number field takes each letter that a number can go on with, and no other":
    func typed(text: string): string =
      ## Give what field takes of letters typed at its end.
      for letter in text:
        if isLetterTaken(result, "", letter): result.add letter
    # Whatever field shows can be typed again.
    var random = initRand(20630)
    for _ in 1..500:
      let shown = formatMagnitude(random.rand(-1.0..1.0) * pow(10.0, random.rand(-300.0..300.0)))
      check typed(shown) == shown
    for letter in char.low..char.high:
      check isLetterTaken("", "", letter) == (letter in {'0'..'9', '.', 'e', 'E', '+', '-'})
    # One point, one power, and one sign beside each.
    check typed("6-1*2/3.4.5e2e") == "6-123.45e2"
    check typed("1e-5.5") == "1e-55"
    check typed("1e+5-") == "1e+5"
    check typed("---1") == "--1"
    # Letter lands between two parts of text too.
    for (left, right, letter) in [("", "1e5", '-'), ("1e", "5", '+'), ("1", "e5", '.'),
        ("-", "5", '1'), ("1.5", "", 'e'), ("1e-", "5", '1'), ("", "2e-5", '.')]:
      check isLetterTaken(left, right, letter)
    for (left, right, letter) in [("", "1e5", '+'), ("1", "e5", '-'), ("", "-5", '1'),
        ("", "-5", '-'), ("1e", "-5", '2'), ("", "1.5", 'e'), ("", "-5", '.'), ("1e", "5", '.'),
        ("1.5", "2", '.'), ("1", "2e5", 'E')]:
      check not isLetterTaken(left, right, letter)


  test "a cancelled hold snaps away rather than settling":
    # Cancelling is press that stopped being one: moved into camera gesture, or interrupted.
    #   So there is nothing left for settle to be about.
    var interaction = Interaction(is_enabled: true)
    interaction.beginHold(0, 1000.0)
    check swellHold(interaction, 1000.0 + SECONDS_SWELL_GROW) =~ 1.0
    interaction.cancelHold()
    check swellHold(interaction, 1000.0 + SECONDS_SWELL_GROW) =~ 0.0
    check not isHoldSpent(interaction, 1000.0 + 10.0)


  test "escape sheds one thing for each press, in one order, until nothing stands":
    # Order is ruling both front-ends ask (repository issue 632):
    #   Help, top menu, drag or hold, edit, selection menu, then selection.
    #   Walked press by press from everything standing.
    #     So order is read off what each press sheds rather than off enum.
    var
      standing = {BackOut.low .. BackOut.high}
      shed: seq[BackOut]
    while backOut(standing).isSome:
      shed.add backOut(standing).get
      standing.excl shed[^1]
    check shed == @[
      BackOut.Help, BackOut.MenuTop, BackOut.Gesture, BackOut.Edit, BackOut.MenuSelection,
      BackOut.Selection,
    ]
    check backOut({}).isNone
    # Selection menu goes before selection it hangs from, so one press never sheds both.
    check backOut({BackOut.MenuSelection, BackOut.Selection}) == some(BackOut.MenuSelection)


  test "a drag or a hold under finger is a gesture escape abandons, and a settling hold is not":
    var interaction = Interaction(is_enabled: true)
    check not interaction.isGesturing
    interaction.beginHold(0, 1000.0)
    check interaction.isGesturing
    # Lifted hold only settles its outline; escape then passes to what stands under it.
    interaction.releaseHold(1000.0 + SECONDS_SWELL_GROW)
    check not interaction.isGesturing
    interaction.cancelHold()
    interaction.is_dragging = true
    check interaction.isGesturing


  test "the panel's speed is the ship's own, held or not, and haste multiplies it":
    # Reader reads speed plus and minus set before flying, not only while flying.
    var interaction = Interaction(is_enabled: true, speed_ship: 19.0)
    check interaction.speedFlying =~ 19.0
    interaction.keys_held = {Key.W}
    interaction.seconds_travelling = SECONDS_SPEED_RISE
    check interaction.speedFlying =~ 19.0
    # Shift is one multiplier on every rate, speed included.
    interaction.keys_held = {Key.W, Key.Shift}
    check interaction.speedFlying =~ FACTOR_HASTE * 19.0


  func movedAbout(
    fingers: array[2, ScreenPosition]; spread, turn: float; slide: ScreenPosition
  ): array[2, ScreenPosition] =
    ## Move two fingers as one hand: spread and turn about their middle, then slide.
    let
      middle_x = 0.5 * (fingers[0].x + fingers[1].x)
      middle_y = 0.5 * (fingers[0].y + fingers[1].y)
    for index, finger in fingers:
      let (across, down) = (finger.x - middle_x, finger.y - middle_y)
      result[index] = ScreenPosition(
        x: middle_x + slide.x + spread * (cos(turn) * across - sin(turn) * down),
        y: middle_y + slide.y + spread * (sin(turn) * across + cos(turn) * down),
      )


  func missedBy(
    camera: Camera; width, height: int; place: Position; finger: ScreenPosition
  ): float =
    ## Measure pixels between where camera shows world `place` and where finger stands.
    let at = projectToScreen(
      camera.initMatrixViewProjection(float(width) / float(height)),
      width,
      height,
      place.toView(camera.originView),
    )
    hypot(at.x - finger.x, at.y - finger.y)


  func angleFingers(fingers: array[2, ScreenPosition]): float =
    ## Read angle of line from first finger to second, in radians.
    arctan2(fingers[1].y - fingers[0].y, fingers[1].x - fingers[0].x)


  func gapFingers(fingers: array[2, ScreenPosition]): float =
    ## Read pixels between two fingers.
    hypot(fingers[1].x - fingers[0].x, fingers[1].y - fingers[0].y)


  func toScreen(
    camera: Camera; width, height: int; places: array[2, Position]
  ): array[2, ScreenPosition] =
    ## Project two world places onto screen pixels.
    for index, place in places:
      result[index] = projectToScreen(
        camera.initMatrixViewProjection(float(width) / float(height)),
        width,
        height,
        place.toView(camera.originView),
      )


  func rollBetween(before, after: Camera): float =
    ## Measure angle camera's up axis turned through, in radians.
    arccos(clamp(dot(before.frame.axis_up, after.frame.axis_up), -1.0, 1.0))


  func depthHeld(camera: Camera, grip: GripFingers, index: int): float =
    ## Read depth along sight of place finger `index` holds.
    let (eye, frame) = camera.sight
    depthAlong(eye, frame.forward, grip.fingers[index].place.toView(camera.originView))


  test "two fingers hold the points they touched past slop, through a spread, a slide and a twist":
    # Ruling on repository issue 592: each finger stays on what it touched, as mouse does.
    #   Points at two depths, so no slide alone holds both. Zoom and twist count from slop's
    #   edge, so each point stands under pixel `fingersHeld` names.
    const (wide, tall) = (1200, 900)
    let
      opened = cameraAround(ORIGIN, 12.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      near = Position(x: 2.0, y: -1.5, z: 0.5)
      far = Position(x: -3.0, y: 2.0, z: -1.0)
      landed = [
        projectToScreen(opened.initMatrixViewProjection(aspect), wide, tall, near),
        projectToScreen(opened.initMatrixViewProjection(aspect), wide, tall, far),
      ]
    var scene = initScene()
    scene.addObject(near.toMultivector, "near", Ink.Rose)
    scene.addObject(far.toMultivector, "far", Ink.Jade)
    var
      camera = opened
      grip = gripFingers(
        camera,
        scene,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = false,
      )
      fingers = landed
    check grip.fingers[0].floor > 0.0 and grip.fingers[1].floor > 0.0
    for step in 1..10:
      let along = float(step) / 10.0
      fingers = movedAbout(
        landed, 1.0 + 0.5 * along, 0.3 * along, ScreenPosition(x: 40.0 * along, y: -25.0 * along)
      )
      grip.carryGrip(camera, fingers, wide, tall)
    let held = grip.fingersHeld(fingers)
    check missedBy(camera, wide, tall, near, held[0]) < 0.05
    check missedBy(camera, wide, tall, far, held[1]) < 0.05
    # Slop costs its own share and no more: gap scales from its edge, and angle turns from it.
    check grip.gap_from.isSome and grip.angle_from.isSome
    check gapFingers(held) =~
        gapFingers(landed) * gapFingers(fingers) / (gapFingers(landed) + PIXELS_TAP_SLOP)
    check abs(wrapAngle(angleFingers(held) - angleFingers(landed) - (0.3 - RADIANS_TWIST_SLOP))) <
        1.0e-9
    # Fingers back where they landed: zoom and twist still count from slop's edge.
    grip.carryGrip(camera, landed, wide, tall)
    let back = grip.fingersHeld(landed)
    check missedBy(camera, wide, tall, near, back[0]) < 0.05
    check missedBy(camera, wide, tall, far, back[1]) < 0.05


  test "two fingers on empty sky in free flight hold places at the pivot's depth, and keep it":
    # Fault: they held sky itself, which no slide moves.
    #   So spread and slide over it moved nothing.
    #   Once zoom out shrank objects from under fingers, no pinch moved anything.
    #   Spread over nothing at all carries pivot along, so distance to pivot holds (repository
    #       issue 535).
    const (wide, tall) = (1200, 900)
    let
      opened = cameraAround(ORIGIN, 12.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      landed = [ScreenPosition(x: 420.0, y: 450.0), ScreenPosition(x: 780.0, y: 450.0)]
    var
      camera = opened
      grip = gripFingers(
        camera,
        initScene(),
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = false,
      )
      fingers = landed
    # Nothing is drawn near pivot's depth, so places stand at it.
    check grip.is_open
    check abs(depthHeld(opened, grip, 0) - opened.distance) < 1.0e-9
    check abs(depthHeld(opened, grip, 1) - opened.distance) < 1.0e-9
    for step in 1..10:
      let along = float(step) / 10.0
      fingers = movedAbout(
        landed, 1.0 + 0.8 * along, 0.0, ScreenPosition(x: 60.0 * along, y: 30.0 * along)
      )
      grip.carryGrip(camera, fingers, wide, tall)
    let held = grip.fingersHeld(fingers)
    check missedBy(camera, wide, tall, grip.fingers[0].place, held[0]) < 0.05
    check missedBy(camera, wide, tall, grip.fingers[1].place, held[1]) < 0.05
    # Places stand at one depth, square to sight, so their depth scales as gap held does.
    let ratio = gapFingers(held) / gapFingers(landed)
    check abs(depthHeld(camera, grip, 0) - opened.distance / ratio) < 1.0e-4
    check camera.distance =~ opened.distance
    # No twist asked, so sight neither turns nor rolls.
    check norm(camera.frame.forward + -opened.frame.forward) < 1.0e-9
    check norm(camera.frame.axis_up + -opened.frame.axis_up) < 1.0e-9
    # Twist about middle of frame turns picture by what lies past slop, and moves eye nowhere.
    #   Roll alone holds both places.
    var
      turning = opened
      twist = gripFingers(
        turning,
        initScene(),
        turning.drawExtentFor(tall, 0.0),
        turning.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = false,
      )
    for step in 1..10:
      twist.carryGrip(
        turning, movedAbout(landed, 1.0, 0.04 * float(step), ScreenPosition()), wide, tall
      )
    check norm(turning.eye - opened.eye) < 1.0e-4
    check abs(rollBetween(opened, turning) - (0.4 - RADIANS_TWIST_SLOP)) < 1.0e-4


  test "two fingers carried together, wobbling inside slop, slide and neither zoom nor roll":
    # Fault: grip without slop read every wobble of gap as zoom, and of angle as roll.
    #   Places at one depth, square to sight, so slide alone holds both.
    const (wide, tall) = (1200, 900)
    let
      opened = cameraAround(ORIGIN, 12.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      landed = [ScreenPosition(x: 420.0, y: 450.0), ScreenPosition(x: 780.0, y: 450.0)]
    var
      camera = opened
      grip = gripFingers(
        camera,
        initScene(),
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = false,
      )
      fingers = landed
    for step in 1..12:
      let
        along = float(step) / 12.0
        wobble = if step mod 2 == 0: 1.0 else: -1.0
      fingers = movedAbout(
        landed,
        1.0 + wobble * 10.0 / gapFingers(landed),
        wobble * 0.15,
        ScreenPosition(x: 80.0 * along, y: -50.0 * along),
      )
      grip.carryGrip(camera, fingers, wide, tall)
    check grip.gap_from.isNone and grip.angle_from.isNone
    check norm(camera.eye - opened.eye) > 0.5
    check abs(depthHeld(camera, grip, 0) - opened.distance) < 1.0e-6
    check abs(depthHeld(camera, grip, 1) - opened.distance) < 1.0e-6
    check norm(camera.frame.forward + -opened.frame.forward) < 1.0e-9
    check norm(camera.frame.axis_up + -opened.frame.axis_up) < 1.0e-9
    let held = grip.fingersHeld(fingers)
    check missedBy(camera, wide, tall, grip.fingers[0].place, held[0]) < 0.05
    check missedBy(camera, wide, tall, grip.fingers[1].place, held[1]) < 0.05


  test "past slop, zoom and twist count from its edge, so crossing it jumps nothing":
    const (wide, tall) = (1200, 900)
    let
      opened = cameraAround(ORIGIN, 12.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      landed = [ScreenPosition(x: 420.0, y: 450.0), ScreenPosition(x: 780.0, y: 450.0)]
      edge = gapFingers(landed) + PIXELS_TAP_SLOP
      parted = (edge + 0.5) / gapFingers(landed)
    var
      camera = opened
      grip = gripFingers(
        camera,
        initScene(),
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = false,
      )
    # Half pixel past zoom's slop: places come nearer by that half pixel's share alone.
    grip.carryGrip(camera, movedAbout(landed, parted, 0.0, ScreenPosition()), wide, tall)
    check grip.gap_from.isSome and grip.angle_from.isNone
    check abs(depthHeld(camera, grip, 0) - opened.distance * edge / (edge + 0.5)) < 1.0e-3
    # Hundredth of radian past twist's slop: picture turns by that hundredth alone.
    grip.carryGrip(
      camera, movedAbout(landed, parted, RADIANS_TWIST_SLOP + 0.01, ScreenPosition()), wide, tall
    )
    check grip.angle_from.isSome
    check abs(rollBetween(opened, camera) - 0.01) < 1.0e-4


  test "with a selection two fingers orbit, dolly and roll about it, and the pivot stays":
    # Ruling on repository issue 592: orbit stays on what is picked.
    #   Both fingers stand off picked point, on sphere left drag's orbit holds.
    #   Gap and angle of places follow fingers exactly.
    #   Dolly scales about pivot, so what middle holds drifts by zoom alone.
    const (wide, tall) = (1200, 900)
    let
      opened = cameraAround(ORIGIN, 12.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      landed = [ScreenPosition(x: 480.0, y: 470.0), ScreenPosition(x: 730.0, y: 420.0)]
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "picked", Ink.Rose)
    var
      camera = opened
      grip = gripFingers(
        camera,
        scene,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = true,
        reach_selection = 2.0,
      )
      fingers = landed
    check grip.is_orbit
    check grip.fingers[0].floor == 0.0 and grip.fingers[1].floor == 0.0
    for step in 1..10:
      let along = float(step) / 10.0
      fingers = movedAbout(
        landed, 1.0 + 0.4 * along, -0.25 * along, ScreenPosition(x: 30.0 * along, y: 20.0 * along)
      )
      grip.carryGrip(camera, fingers, wide, tall)
    let
      held = grip.fingersHeld(fingers)
      seen = toScreen(camera, wide, tall, [grip.fingers[0].place, grip.fingers[1].place])
      ratio = gapFingers(held) / gapFingers(landed)
      centre = ScreenPosition(x: 0.5 * float(wide), y: 0.5 * float(tall))
      middle_held =
        ScreenPosition(x: 0.5 * (held[0].x + held[1].x), y: 0.5 * (held[0].y + held[1].y))
      middle_seen =
        ScreenPosition(x: 0.5 * (seen[0].x + seen[1].x), y: 0.5 * (seen[0].y + seen[1].y))
    check norm(camera.pivot - opened.pivot) < 1.0e-9
    check camera.distance < opened.distance
    check abs(gapFingers(seen) - gapFingers(held)) < 0.01
    check abs(wrapAngle(angleFingers(seen) - angleFingers(held))) < 1.0e-9
    check hypot(middle_seen.x - middle_held.x, middle_seen.y - middle_held.y) <=
        (ratio - 1.0) * hypot(middle_held.x - centre.x, middle_held.y - centre.y) + 1.0


  test "with a selection two fingers pinched in away from middle zoom out by their ratio":
    # Fault: one solve of four unknowns against both places spent orbit's foreshortening on gap.
    #   Pinch fivefold away from middle zoomed out by 1.18 to 1.32 on page.
    #   Or it turned view 74 degrees and dollied in.
    #   Orbit follows middle's travel now, and dolly meets gap.
    const (wide, tall) = (1200, 900)
    let
      opened = cameraAround(ORIGIN, 12.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      landed = [ScreenPosition(x: 700.0, y: 200.0), ScreenPosition(x: 1100.0, y: 200.0)]
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "picked", Ink.Rose)
    var
      camera = opened
      grip = gripFingers(
        camera,
        scene,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = true,
        reach_selection = 2.0,
      )
      fingers = landed
    for step in 1..10:
      fingers = movedAbout(landed, 1.0 - 0.08 * float(step), 0.0, ScreenPosition())
      grip.carryGrip(camera, fingers, wide, tall)
    let
      held = grip.fingersHeld(fingers)
      seen = toScreen(camera, wide, tall, [grip.fingers[0].place, grip.fingers[1].place])
    check abs(gapFingers(seen) - gapFingers(held)) < 0.01
    check abs(wrapAngle(angleFingers(seen) - angleFingers(held))) < 1.0e-9
    # Places stood nearer than pivot, so distance grows by less than gap shrinks.
    check camera.distance > 3.0 * opened.distance
    check norm(camera.pivot - opened.pivot) < 1.0e-6


  test "two fingers spread over one point stop the eye at its floor, and then slip":
    # Wheel's floor holds for fingers too: nearer, point fills frame and shows no more.
    #   Both fingers on one point hold two places at its depth, so spread zooms toward it.
    const (wide, tall) = (1200, 900)
    let
      opened = cameraAround(ORIGIN, 12.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      middle = projectToScreen(opened.initMatrixViewProjection(aspect), wide, tall, ORIGIN)
      landed = [
        ScreenPosition(x: middle.x - 10.0, y: middle.y),
        ScreenPosition(x: middle.x + 10.0, y: middle.y),
      ]
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "point", Ink.Rose)
    var
      camera = opened
      grip = gripFingers(
        camera,
        scene,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = false,
      )
    check grip.fingers[0].floor > 0.0
    for step in 1..40:
      let spread = movedAbout(landed, 1.0 + 5.0 * float(step), 0.0, ScreenPosition())
      grip.carryGrip(camera, spread, wide, tall)
    let
      (eye, frame) = camera.sight
      depth = depthAlong(eye, frame.forward, grip.fingers[0].place.toView(camera.originView))
    check depth >= grip.fingers[0].floor * (1.0 - 1.0e-6)
    check depth < 1.01 * grip.fingers[0].floor


  test "pinches about a small planet come in to where it fills, past lines drawn through it":
    # Case as found (repository issue 745, on its fix):
    #   On phone, pinch after pinch about Earth stopped 0.08 off it.
    #   Each finger took line through Earth, which passed nearest finger's ray just short of it.
    #   Line's floor was its radius, 0.08 unless chosen.
    const
      (wide, tall) = (412, 915)
      radius = 4.0e-5
    let aspect = float(wide) / float(tall)
    var camera = cameraAround(ORIGIN, 0.5, Direction(x: 10, y: 4, z: 3))
    let (_, frame) = camera.sight
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "planet", Ink.Cobalt, radius = radius)
    # Each line runs out across frame and toward eye, so beside planet it stands nearer.
    for side in [1.0, -1.0]:
      let toward = ORIGIN + side * frame.axis_right - 0.3 * frame.forward
      scene.addObject(ORIGIN.toMultivector ∧ toward.toMultivector, "line", Ink.Jade)
    for _ in 1..10:
      let
        at = projectToScreen(
          camera.initMatrixViewProjection(aspect), wide, tall, ORIGIN.toView(camera.originView)
        )
        landed = [ScreenPosition(x: at.x - 30.0, y: at.y), ScreenPosition(x: at.x + 30.0, y: at.y)]
      var grip = gripFingers(
        camera,
        scene,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = false,
      )
      for step in 1..10:
        grip.carryGrip(
          camera, movedAbout(landed, 1.0 + 0.4 * float(step), 0.0, ScreenPosition()), wide, tall
        )
    let
      filling = radius * float(tall) / (
        tan(0.5 * degToRad(camera.degrees_field_of_view)) * hypot(float(wide), float(tall))
      )
      reach = norm(camera.sight[0] - ORIGIN.toView(camera.originView))
    check reach >= filling * (1.0 - 1.0e-6)
    check reach < 1.05 * filling


  test "two fingers landed beside a near point, past a fingertip of it, zoom in to it":
    # Case as found (repository issue 745, on its fix):
    #   On phone, pinch with fingers more than 72 px off solar system took star behind each finger.
    #   It flew eye out past it.
    #   Pinch lands each finger beside object reader means, so finger reaches two fingertips.
    const (wide, tall) = (412, 915)
    let
      opened = cameraAround(ORIGIN, 10.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      (eye, frame) = opened.sight
      middle = projectToScreen(opened.initMatrixViewProjection(aspect), wide, tall, ORIGIN)
      landed = [
        ScreenPosition(x: middle.x - 50.0, y: middle.y + 90.0),
        ScreenPosition(x: middle.x + 50.0, y: middle.y + 90.0),
      ]
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "near", Ink.Rose, radius = 0.001)
    # Star 10 px beside each finger, 10,000 times deeper than near point; point 103 px off.
    for finger in landed:
      let heading = opened.headingThrough(
        frame, wide, tall, ScreenPosition(x: finger.x + 10.0, y: finger.y)
      )
      scene.addObject((eye + 1.0e5 * heading).toMultivector, "star", Ink.Jade, radius = 0.001)
    var
      camera = opened
      grip = gripFingers(
        camera,
        scene,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = false,
      )
    for step in 1..10:
      grip.carryGrip(
        camera, movedAbout(landed, 1.0 + 0.15 * float(step), 0.0, ScreenPosition()), wide, tall
      )
    let reach = norm(camera.sight[0] - ORIGIN.toView(camera.originView))
    check reach < 10.0
    check reach > 1.0


  test "two fingers pinched in over empty sky zoom out every time, about what is drawn there":
    # Fault: zoom out shrank objects from under fingers, so next pinch landed on sky.
    #   Grip held sky still, and no pinch after it moved anything.
    #   Pivot follows depth held, so point drawn there stays near pivot's depth for next pinch.
    const (wide, tall) = (1200, 900)
    let
      opened = cameraAround(ORIGIN, 12.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      landed = [ScreenPosition(x: 400.0, y: 160.0), ScreenPosition(x: 800.0, y: 160.0)]
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "middle", Ink.Rose)
    var camera = opened
    for _ in 1..5:
      let before = norm(camera.eye - ORIGIN.toView(camera.originView))
      var grip = gripFingers(
        camera,
        scene,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        landed,
        has_selection = false,
      )
      for step in 1..10:
        grip.carryGrip(
          camera, movedAbout(landed, 1.0 - 0.08 * float(step), 0.0, ScreenPosition()), wide, tall
        )
      check norm(camera.eye - ORIGIN.toView(camera.originView)) > 4.0 * before
      check not grip.is_open
      check abs(camera.distance - depthHeld(camera, grip, 0)) < 1.0e-9 * camera.distance


  test "two fingers on empty sky hold depth of what is shown nearest them, near pivot's depth":
    # Faults:
    #   Places at nearest object ahead zoomed out by 1.14 about solar system under fingers.
    #     Far out in orrery, that nearest object was star off to side.
    #   Places at object shown nearest at any depth took background star.
    #     One pinch carried eye out 3637 times.
    const (wide, tall) = (1200, 900)
    let
      opened = cameraAround(ORIGIN, 12.0, Direction(x: 10, y: 4, z: 3))
      aspect = float(wide) / float(tall)
      (eye, frame) = opened.sight
      aside = eye + 3.0 * frame.forward + 1.5 * frame.axis_right
      behind = eye + 100.0 * frame.forward + 20.0 * frame.axis_right
      middle = projectToScreen(opened.initMatrixViewProjection(aspect), wide, tall, behind)
      landed = [
        ScreenPosition(x: middle.x - 100.0, y: middle.y),
        ScreenPosition(x: middle.x + 100.0, y: middle.y),
      ]
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "cluster", Ink.Rose)
    scene.addObject(aside.toMultivector, "near star", Ink.Jade)
    scene.addObject(behind.toMultivector, "far star", Ink.Jade)
    var camera = opened
    # Frame stamps nearest reach ahead, which is near star aside.
    camera.reach_near = depthAlong(eye, frame.forward, aside)
    check camera.scaleLocal < 0.5 * opened.distance
    let grip = gripFingers(
      camera,
      scene,
      camera.drawExtentFor(tall, 0.0),
      camera.initMatrixViewProjection(aspect),
      wide,
      tall,
      landed,
      has_selection = false,
    )
    check not grip.is_open
    check abs(depthHeld(camera, grip, 0) - opened.distance) < 1.0e-9
    check abs(depthHeld(camera, grip, 1) - opened.distance) < 1.0e-9
