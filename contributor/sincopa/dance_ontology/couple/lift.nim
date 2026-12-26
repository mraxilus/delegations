## Raise joined hands from one height to other, while neither dancer turns.
##
##   Turn changes facing of couple at one height (`turn`), and lift changes height at one facing.
##   Pose is carried on moment by moment, then whole band is relaxed at once, and proved clear
##       between each two moments, as turn that winds round body is.
##     Cost: pose goes up on side where it starts, and nobody looks at other side.
##   Some turns of chain above go only where hands come down as couple come Face-to-face (`dipped`).
##     Architect ruled so of swan (A09, issue 190), and hands are lifted again there.

{.experimental: "strictFuncs".}

import std/algorithm

import ./[ask, band, figure, settle, turn]


const  #  Lay out moments of lift, and firmness of band.
  MOMENTS_LIFT = 48  ## Take so many moments: heights asked for go up 1.8 cm in each at most.
  KEEPING = 0.3  ## Keep each moment near last by this weight as pose is carried on.
  STEPS_CARRY = 24
  PULLS = [(pull: 8.0, steps: 12), (pull: 5.0, steps: 14), (pull: 3.0, steps: 8)]
    ## Relax band so firm first, so that moments agree on side, and then let it ease.
  STEPS_GUARDED = 14  ## Relax band so long with each stretch that is clear kept so.
  BROKEN_MOST = 1.0  ## Let no limit miss by more than it may give.
  FACING = 1e-6  ## Take couple as Face-to-face within this, in radians.


func between(first, last: Guide, share: float): Guide =
  ## Go part way from one guide to other, by height that each connection keeps to.
  func mix(a, z: float): float = a * (1.0 - share) + z * share
    ## Go part way from one number to other.
  result = last
  for link in Side:
    result.floor[link] = mix(first.floor[link], last.floor[link])
    result.ceiling[link] = mix(first.ceiling[link], last.ceiling[link])
    result.seat[link].z = mix(first.seat[link].z, last.seat[link].z)


proc lifted*(desk: var Desk; hold: Hold; first, last: Guide; pose: Pose): Route =
  ## Carry pose from heights of one guide to those of other; not whole where something blocks it.
  var
    figure = initFigure(hold)
    band = initBand(Contact(hold: hold))
    at = pose
  band.lay(first, pose)
  band.is_free_first = false
  for k in 1..MOMENTS_LIFT:
    let guide = between(first, last, float(k) / MOMENTS_LIFT)
    at = desk.settle(figure, guide, at, at, KEEPING, STEPS_CARRY).pose
    band.lay(guide, at)
  for (pull, steps) in PULLS:
    band.pull = pull
    discard band.relax(steps)
  band.is_guarded = true
  discard band.relax(STEPS_GUARDED)
  result = Route(guides: band.guides, poses: band.poses, is_whole: true)
  for k in 0..band.poses.high:
    if band.broken(k).amount > BROKEN_MOST or (k > 0 and not band.isClear(k)):
      result.is_whole = false


proc dipped*(ask: Ask, who: Dancer, amount: float): Route =
  ## Walk turn whose hands rest lower where couple are Face-to-face, and lift them at such end.
  ##   Whole only where hands come up over heads at each end of it.
  var
    desk: Desk
    rested = ask
  rested.is_raised = false
  result = walk(rested, who, amount)
  for is_last in [false, true]:
    if not result.is_whole: return
    let k = if is_last: result.poses.high else: 0
    var over = ask
    over.turned = result.guides[k].turned
    if over.turned.away > FACING: continue
    var lift = desk.lifted(ask.hold, result.guides[k], over.guide, result.poses[k])
    result.is_whole = lift.is_whole
    if is_last:
      result.guides.add lift.guides[1..^1]
      result.poses.add lift.poses[1..^1]
    else:
      result.guides = lift.guides.reversed & result.guides[1..^1]
      result.poses = lift.poses.reversed & result.poses[1..^1]
