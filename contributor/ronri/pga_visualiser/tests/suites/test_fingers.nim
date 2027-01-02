## Run `Fingers` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures


const
  SEQUENCES_FINGERS = 2_000  ## Walk this many random gestures of fingers, from first to last lift.
  EVENTS_GESTURE = 24  ## Give each gesture this many events before every finger lifts.
  SEED_FINGERS = 20_261_226  ## Start generator here, so that each run walks same gestures.


func at(x, y: float): ScreenPosition = ScreenPosition(x: x, y: y)
  ## Place finger on view.


func interactionOver(handle: Option[int], count_rivals = 1): Interaction =
  ## Stand cursor over object `handle`, as hover picked under finger would.
  Interaction(
    is_enabled: true, index_hover: handle,
    count_hover_rivals: if handle.isSome: count_rivals else: 0,
  )


proc pressAlone(interaction: var Interaction, now = 0.0): Fingers =
  ## Land one finger at middle of view, and press what `interaction` hovers.
  doAssert result.land(interaction, 7, at(100.0, 100.0)) == FingerLanding.Lone
  result.press(interaction, now)



suite "Fingers":
  test "a short still press is a tap, and a long one is not":
    for (seconds, wanted) in [
      (0.0, FingerLifting.Tapped), (0.34, FingerLifting.Tapped), (0.36, FingerLifting.Nothing),
    ]:
      var
        interaction = interactionOver(some(3))
        fingers = interaction.pressAlone
      check fingers.lift(interaction, 7, seconds) == wanted
      check fingers.count == 0


  test "a press that matures selects once, and its lift is no tap":
    var
      interaction = interactionOver(some(3))
      fingers = interaction.pressAlone
    let due = SECONDS_SWELL_GROW + SECONDS_LONG_PRESS
    check fingers.mature(interaction, 0.5 * due).isNone
    check fingers.mature(interaction, due + 0.01) == some(3)
    check fingers.mature(interaction, due + 0.02).isNone
    check fingers.lift(interaction, 7, due + 0.03) == FingerLifting.Nothing
    # Outline settles after lift, then hold is retired.
    check interaction.hold.isSome
    check fingers.mature(interaction, due + 0.04 + SECONDS_SWELL_SHRINK).isNone
    check interaction.hold.isNone


  test "a finger on a lone object builds once it leaves the slop, and never turns the view":
    var
      interaction = interactionOver(some(3))
      fingers = interaction.pressAlone
    check fingers.move(interaction, 7, at(100.0 + PIXELS_TAP_SLOP, 100.0), 0.1).motion ==
      FingerMotion.Nothing
    check not interaction.is_dragging_camera
    check interaction.hold.isSome
    check fingers.move(interaction, 7, at(101.0 + PIXELS_TAP_SLOP, 100.0), 0.2).motion ==
      FingerMotion.Building
    check interaction.hold.isNone
    check interaction.is_dragging
    check interaction.index_source == 3
    check interaction.arming == MenuArming.OnDwell
    check interaction.cursor.x == 101.0 + PIXELS_TAP_SLOP
    check not interaction.is_dragging_camera
    # Release leaves drag standing, since `endDrag` resolves it.
    check fingers.lift(interaction, 7, 0.3) == FingerLifting.Built
    check interaction.is_dragging


  test "a finger over empty space, or over a crowd, turns the view from its first pixel":
    for interaction_opening in [interactionOver(none(int)), interactionOver(some(3), 2)]:
      var
        interaction = interaction_opening
        fingers = interaction.pressAlone
      let (motion, before) = fingers.move(interaction, 7, at(103.0, 100.0), 0.1)
      check motion == FingerMotion.Turning
      check (before.x, before.y) == (100.0, 100.0)
      check interaction.is_dragging_camera
      check fingers.move(interaction, 7, at(150.0, 100.0), 0.2).before.x == 103.0
      check not interaction.is_dragging
      check fingers.lift(interaction, 7, 0.3) == FingerLifting.Nothing


  test "a second finger ends the press and the drag of the first, and both grip in order":
    for x in [100.0, 150.0]:
      var
        interaction = interactionOver(some(3))
        fingers = interaction.pressAlone
      discard fingers.move(interaction, 7, at(x, 100.0), 0.1)
      check interaction.is_dragging == (x == 150.0)
      check fingers.land(interaction, 2, at(200.0, 90.0)) == FingerLanding.Pair
      check not interaction.is_dragging
      check interaction.hold.isNone
      check fingers.pair.get[0].x == x
      check fingers.pair.get[1].x == 200.0
      # Pair is read once after either finger moved, and not before.
      check fingers.takePair.isNone
      check fingers.move(interaction, 2, at(210.0, 90.0), 0.2).motion == FingerMotion.Nothing
      check fingers.move(interaction, 7, at(x - 10.0, 100.0), 0.2).motion == FingerMotion.Nothing
      check interaction.is_dragging_camera
      let pair = fingers.takePair
      check (pair.get[0].x, pair.get[1].x) == (x - 10.0, 210.0)
      check fingers.takePair.isNone
      check fingers.lift(interaction, 2, 0.3) == FingerLifting.Nothing
      # One left turns view, though it once came down on object.
      check fingers.move(interaction, 7, at(x, 100.0), 0.4).motion == FingerMotion.Turning


  test "a third finger rests the view, and the pair goes on only where both of it still stand":
    for id_lifted in [7, 2, 5]:
      var
        interaction = interactionOver(none(int))
        fingers = interaction.pressAlone
      discard fingers.land(interaction, 2, at(200.0, 90.0))
      interaction.grip = some(GripFingers())
      check fingers.land(interaction, 5, at(300.0, 90.0)) == FingerLanding.Crowd
      check fingers.move(interaction, 5, at(310.0, 90.0), 0.1).motion == FingerMotion.Nothing
      check fingers.takePair.isNone
      discard fingers.lift(interaction, id_lifted, 0.2)
      check fingers.pair.isSome == (id_lifted == 5)
      check interaction.grip.isSome


  test "a finger that the system takes builds nothing and taps nothing":
    var
      interaction = interactionOver(some(3))
      fingers = interaction.pressAlone
    check fingers.lift(interaction, 7, 0.1, is_cancelled = true) == FingerLifting.Nothing
    interaction = interactionOver(some(3))
    fingers = interaction.pressAlone
    discard fingers.move(interaction, 7, at(150.0, 100.0), 0.1)
    check interaction.is_dragging
    check fingers.lift(interaction, 7, 0.2, is_cancelled = true) == FingerLifting.Nothing
    check not interaction.is_dragging


  test "a drag that Escape ends under the finger builds nothing, and turns nothing either":
    var
      interaction = interactionOver(some(3))
      fingers = interaction.pressAlone
    discard fingers.move(interaction, 7, at(150.0, 100.0), 0.1)
    interaction.cancelDrag()
    check fingers.move(interaction, 7, at(160.0, 100.0), 0.2).motion == FingerMotion.Nothing
    check fingers.lift(interaction, 7, 0.3) == FingerLifting.Nothing


  test "a tap drops the selection on empty space, and changes it on an object where one stands":
    check interactionOver(none(int)).tapped(has_selection = true) == FingerTap.Clear
    check interactionOver(some(3)).tapped(has_selection = true) == FingerTap.Toggle
    check interactionOver(some(3)).tapped(has_selection = false) == FingerTap.Nothing
    var interaction = interactionOver(some(3))
    interaction.is_hover_backdrop = true
    check interaction.tapped(has_selection = true) == FingerTap.Clear


  test "no gesture leaves anything behind once every finger has lifted":
    var
      random = initRand(SEED_FINGERS)
      count_built = 0
      count_tapped = 0
      count_paired = 0
    for sequence in 1..SEQUENCES_FINGERS:
      var
        interaction = interactionOver(none(int))
        fingers: Fingers
        standing: seq[int]
        now = 0.0
      for event in 1..EVENTS_GESTURE:
        now += random.rand(0.3)
        let place = at(random.rand(400.0), random.rand(400.0))
        case random.rand(5)
        of 0, 1:
          if standing.len == FINGERS_MAX: continue  # Own test covers finger past bound.
          let id = 100 * sequence + event
          standing.add id
          case fingers.land(interaction, id, place)
          of FingerLanding.Lone:
            interaction.index_hover = if random.rand(1) == 0: some(3) else: none(int)
            interaction.count_hover_rivals = 1
            fingers.press(interaction, now)
          of FingerLanding.Pair: inc count_paired
          of FingerLanding.Crowd: check fingers.pair.isNone
        of 2, 3, 4:
          if standing.len > 0:
            discard fingers.move(interaction, random.sample(standing), place, now)
        else:
          if standing.len > 0:
            let index = random.rand(standing.high)
            case fingers.lift(interaction, standing[index], now, random.rand(3) == 0)
            of FingerLifting.Built:
              inc count_built
              interaction.cancelDrag()  # `endDrag` ends drag whatever it builds.
            of FingerLifting.Tapped: inc count_tapped
            of FingerLifting.Nothing: discard
            standing.delete(index)
            fingers.rest(interaction)
        discard fingers.mature(interaction, now)
        check fingers.count == standing.len
      for id in standing:
        if fingers.lift(interaction, id, now) == FingerLifting.Built: interaction.cancelDrag()
      fingers.rest(interaction)
      discard fingers.mature(interaction, now + SECONDS_SWELL_SHRINK + 0.01)
      check fingers.count == 0
      check not (interaction.is_dragging or interaction.is_dragging_camera)
      check interaction.hold.isNone and interaction.grip.isNone and interaction.index_hover.isNone
      check fingers.takePair.isNone
    check count_built > 100
    check count_tapped > 100
    check count_paired > 1_000


  test "a finger past the bound is not followed":
    var
      interaction = interactionOver(none(int))
      fingers: Fingers
    for id in 1..FINGERS_MAX+1: discard fingers.land(interaction, id, at(float(id), 0.0))
    check fingers.count == FINGERS_MAX
    check fingers.lift(interaction, FINGERS_MAX + 1, 0.1) == FingerLifting.Nothing
    check fingers.count == FINGERS_MAX


  test "a finger that lands again without a lift stands once, and where it landed last":
    # Its lift can go missing, as where window loses focus under it.
    var
      interaction = interactionOver(none(int))
      fingers = interaction.pressAlone
    check fingers.land(interaction, 7, at(300.0, 200.0)) == FingerLanding.Lone
    fingers.press(interaction, 1.0)
    check fingers.count == 1
    let step = fingers.move(interaction, 7, at(301.0, 200.0), 1.1)
    check step.motion == FingerMotion.Turning
    check step.before == at(300.0, 200.0)


  test "only a finger that landed on the view stands on it":
    var
      interaction = interactionOver(none(int))
      fingers = interaction.pressAlone
    check fingers.isStanding(7)
    check not fingers.isStanding(8)
    discard fingers.lift(interaction, 7, 0.1)
    check not fingers.isStanding(7)


  test "a finger that lands again gives up the drag of its lost press":
    var
      interaction = interactionOver(some(3))
      fingers = interaction.pressAlone
    check fingers.move(interaction, 7, at(150.0, 100.0), 0.1).motion == FingerMotion.Building
    interaction.index_hover = none(int)
    check fingers.land(interaction, 7, at(300.0, 200.0)) == FingerLanding.Lone
    fingers.press(interaction, 1.0)
    check not interaction.is_dragging
    check fingers.move(interaction, 7, at(303.0, 200.0), 1.1).motion == FingerMotion.Turning
    check fingers.lift(interaction, 7, 1.2) == FingerLifting.Tapped  # Short, and inside slop.


  test "fingers whose lifts went elsewhere are let go of at once, and nothing of them stays":
    var
      interaction = interactionOver(some(3))
      fingers = interaction.pressAlone
    discard fingers.move(interaction, 7, at(150.0, 100.0), 0.1)
    fingers.drop(interaction, 0.2)
    check fingers.count == 0
    check not (interaction.is_dragging or interaction.is_dragging_camera)
    # Next finger is alone again, and not second of two.
    check fingers.land(interaction, 8, at(100.0, 100.0)) == FingerLanding.Lone
    check fingers.land(interaction, 9, at(200.0, 100.0)) == FingerLanding.Pair
    fingers.drop(interaction, 0.3)
    check fingers.count == 0
    check fingers.lift(interaction, 8, 0.4) == FingerLifting.Nothing


  test "a finger that never stood on the view leaves the hover and the drag of a mouse alone":
    var
      interaction = interactionOver(some(3))
      fingers: Fingers
    interaction.is_dragging_camera = true
    check fingers.lift(interaction, 7, 0.1) == FingerLifting.Nothing
    fingers.rest(interaction)
    check interaction.is_dragging_camera
    check interaction.index_hover == some(3)
