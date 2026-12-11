## Draw each of Explorer's frames, through marks workbench settled.
##
##   Model says `Side` and `Site` -- hand of lead, hand of follow, told
##     apart by their types -- and drawing says `Arm` for either, told apart
##     by which dancer is holding it.  This translates one into other for
##     frame picture.  `map` does same for inks of its lines, and workbench
##     where it reads Explorer's frames (`design/asks`, `design/checks`,
##     `design/reference_page`).
##   It reaches model through `../frame` and **never** through
##     `../rotation`, which is not oversight: rotation names `Dancer` and
##     `Level` of its own, and its `Way` is clockwise against anticlockwise
##     where drawing's `Modifier` is lock against wrap.  Module that
##     imported both would have to say which it meant at every use, and would
##     eventually say wrong one.  So this takes two plain flags, `is_facing`
##     and `is_clockwise`, and lets `diagram` do arithmetic that needs
##     rotation's words.
##   Every scene is built **at compile time**.  Nothing here has side
##     effect, so whole chain -- settling hands, routing each
##     connection round bodies, breaking one that passes underneath
##     -- runs in compiler and what ships is twenty-four strings.
##     Which is worth more than speed: Explorer regenerates its whole page
##       on every interaction, and router that ran per draw would run
##       thousands of times per second for answer that never changes.  It
##       also keeps routing out of browser bundle entirely, and it
##       formats every coordinate once, in one backend, so JS build
##       cannot round last digit differently from C one.
##     Cost of building them all: every frame is drawn whether session
##       ever shows it or not.  Accepted -- there are twenty-four, seventeen
##       of them distinct, and whole table is expected to be smaller than code
##       that would make one, unmeasured.

{.experimental: "strictFuncs".}

import std/[options, strutils]

import ../[frame, measure]
import ./[figure, pose, route, terms]


type Shown {.pure.} = enum  ## Define each state frame picture draws follow in.
  ##   Follow's facing is only rotation frame picture carries: its parity, and
  ##     which way follow turned where two connections cross (`renderScene`).
  ##     So half turn and one and one-half turns same way draw alike.
  Facing,  ## Draw follow facing lead.
  Clockwise,  ## Draw follow turned away, having turned clockwise.
  Anticlockwise  ## Draw follow turned away, having turned anticlockwise.


func toArm(side: Side): Arm {.compileTime.} =
  ## Read hand of lead as side of body.
  case side
  of Side.Left: Arm.Left
  of Side.Right: Arm.Right

func toArm(site: Site): Arm {.compileTime.} =
  ## Read hand of follow same way.
  ##   Two are separate types in model so that nothing can hold one
  ##     where it means other; here they land on one word, because
  ##     drawing puts them on same two sides of two bodies.
  case site
  of Site.LeftHand: Arm.Left
  of Site.RightHand: Arm.Right


func toHolds(target: Frame): Holds {.compileTime.} =
  ## Say what each of lead's arms holds, as drawing takes it.
  for side in Side:
    if target.hold[side].isSome:
      result[side.toArm] = some target.hold[side].get.toArm


func poseFor(is_facing: bool): Pose {.compileTime.} =
  ## Stand couple up: lead facing up page, follow facing them
  ##   or facing away.
  ##   Canonicalised like every other pose, though at rest it changes nothing,
  ##     because that is what makes two poses of same configuration
  ##     same picture and this should not be one place it is skipped.
  canonicalise(spinAbout(rest(), Dancer.Follow, if is_facing: 0'deg else: 180'deg))


func renderScene(target: Frame; is_facing, is_clockwise: bool): string {.compileTime.} =
  ## Draw one frame: two bodies, their hands, and what joins them.
  ##   No level is said, because `Frame` does not carry one -- levels live
  ##     in `rotation.FrameState` and nothing hands them here yet.  So every
  ##     hand draws hollow, which is what unsaid level looks like, and
  ##     free hand is same outline at half strength.  What is held is
  ##     said by connection running out of it.
  ##   No captions: this picture is drawn as small as node on map, where
  ##     word beside hand is smudge.  Shape says whose hand it is and
  ##     colour says which side, and both survive any size.
  ##   Where frame says which connection is over, that stands.  Where it
  ##     says nothing and follow is turned, its two connections cross, and
  ##     which one is over follows which way follow turned -- by `overArm`,
  ##     same rule wound pair is drawn by (rules 27, 29).
  ##     Facing, nothing crosses, so there is nothing for way round to
  ##       decide and none is asked for.
  renderParts(poseFor(is_facing), target.toHolds, has_captions = false,
              over = (if target.over.isSome: some target.over.get.toArm
                      elif is_facing: none(Arm)
                      else: some overArm(if is_clockwise: 1'turns else: -1'turns))).join("")


func buildScenes(): array[FRAMES.len, array[Shown, string]] {.compileTime.} =
  ## Draw every frame model has, in every state it draws, once and for all.
  ##   Three states, not two: facing, turned one way, turned other.  Third
  ##     earns its place on one frame alone -- Explorer's own, which holds both
  ##     hands and says nothing about over and under -- and is duplicate of
  ##     second everywhere else.  Cost is seven strings nobody can tell
  ##     apart; other way is one frame drawn with its crossing unbroken,
  ##     and rule 14 has no exception in it.
  for i, target in FRAMES:
    for shown in Shown:
      result[i][shown] = renderScene(
        target,
        is_facing = shown == Shown.Facing,
        is_clockwise = shown != Shown.Anticlockwise
      )


const SCENES = buildScenes()  ## Hold every frame picture, drawn in compiler and shipped as text.


func sceneFor*(target: Frame; is_facing, is_clockwise: bool): string =
  ## Get picture of this frame, seen with follow facing or turned one way.
  ##   Invalid frame draws empty picture, i.e. `""`: it is not state, so there is
  ##     nothing to draw and nothing to make up (Article IV.4, empty value).
  ##   `is_clockwise` is read only where follow is turned, and says which way
  ##     follow turned to get there.  Caller does that arithmetic, since
  ##     naming it here would need `rotation`'s words.
  let at = frameIndex(target)
  if at.isNone:
    return ""
  SCENES[at.get][
    if is_facing: Shown.Facing
    elif is_clockwise: Shown.Clockwise
    else: Shown.Anticlockwise
  ]
