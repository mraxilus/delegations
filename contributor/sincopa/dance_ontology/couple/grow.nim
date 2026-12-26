## Grow trees of poses out of both states of rise until they meet, where carried pose finds no way.
##
##   Carried pose goes up on side where it starts (`rise`), and body may be in way there.
##     Tree goes to random places instead, so it finds way round side that nobody named.
##   Each step pulls joined hands few centimetres toward random place, from pose nearest to it.
##     Pose is kept where it stands and nothing meets on way to it.
##     Rejected: random joints.  Links and grips hold then nowhere, so nearly every pose is lost.
##   Now and then newest pose is joined to nearest one of other tree, as strand that is relaxed.
##     Pose that stands in other state already ends route too.
##   Route found so is long and crooked, so it is thinned to few poses that still hold it strung.
##     Cost: trees are random, so none found after many poses is no proof that none exists.
##   Instruments alone grow trees (`tools/rises.nim`, and `join` with parts of this), and laws
##       string what they kept.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, random]

import ../simulation/vector
import ./[ask, clear, figure, rise, settle, states, trace]


type Tree* = object  ## Define poses reached from one state, each with one it was reached from.
  poses*: seq[Pose]
  places: seq[Places]
  parents: seq[int]

const  #  Bound trees, their steps, and how often they are joined.
  ROOTS = 12  ## Set off from so many poses of each state.
  LAYS_ROOT = 120  ## Lay state out so many ways to find them.
  STEP_LEAST = 0.04  ## Pull hands at least so far in one step.
  STEP_MOST = 0.09
  FIRM_STEP = 6.0  ## Pull them so firmly, for each metre.
  HEIGHTS_FREE = (floor: 0.75, ceiling: 2.05)  ## Let hands go this low and high on way.
  AIMED = 0.25  ## Aim this share of steps at heights of other state.
  LOOSE = 0.30  ## Step this share from any pose, rather than from nearest.
  SPARED = 0.30  ## Move other connection aside in this share of steps.
  JOINED_EVERY = 100  ## Join trees once in so many poses.
  THINNED = @[2, 3, 4, 5, 7, 9, 13, 17, 25]  ## Hold route by so many poses, fewest first.
  THINNED_JOINED = @[3, 5, 9]  ## Hold it so where trees are joined, since most joins fail.


proc add*(tree: var Tree; pose: Pose; places: Places; parent = -1) =
  ## Keep one more pose: root of tree where it has no parent.
  tree.poses.add pose
  tree.places.add places
  tree.parents.add parent


func path*(tree: Tree, at: int): seq[Pose] =
  ## List poses from state that tree grows from up to one of them.
  var at = at
  while at >= 0:
    result.add tree.poses[at]
    at = tree.parents[at]
  result.reverse


proc planted(desk: var Desk; figure: var Figure; state: State; off: Off): Tree =
  ## Stand couple in state, some ways, with its connections above over heads.
  for lay in 0..<LAYS_ROOT:
    if result.poses.len == ROOTS: return
    let pose = desk.stoodOver(figure, state, off, lay)
    if pose.isSome: result.add(pose.get, figure.places)


proc stepped*(
  desk: var Desk;
  figure: var Figure;
  tree: var Tree;
  guide, aim: Guide;
  link: Side;
  chance: var Rand;
): bool =
  ## Pull hands toward random place from pose near it, and keep pose where nothing is in way.
  # Choose place, and pose to set off from.
  var place: Vector =
    (chance.rand(-0.7..0.7), chance.rand(-0.6..1.4),
     chance.rand(HEIGHTS_FREE.floor..HEIGHTS_FREE.ceiling))
  if chance.rand(1.0) < AIMED:
    place = (
      chance.rand(-0.3..0.3), chance.rand(-0.1..0.8),
      0.5 * (aim.floor[link] + aim.ceiling[link]))
  var at = chance.rand(tree.poses.high)
  if chance.rand(1.0) >= LOOSE:
    var nearest = Inf
    for i in 0..tree.poses.high:
      let apart = distance(tree.poses[i].point(link.grip), place)
      if apart < nearest: (nearest, at) = (apart, i)

  # Ask for short way there, with couple as far apart and as turned at waist as chance has it.
  let
    here = tree.poses[at].point(link.grip)
    way = place - here
    far = max(1e-6, norm(way))
  var asked = guide
  (asked.floor[link], asked.ceiling[link]) = HEIGHTS_FREE
  asked.seat[link] = here + way * (min(far, chance.rand(STEP_LEAST..STEP_MOST)) / far)
  (asked.pull[link], asked.pull_up[link]) = (FIRM_STEP, FIRM_STEP)
  asked.apart = chance.rand(0.34..0.80)
  for who in Dancer: asked.waists[who] = degToRad(chance.rand(-30.0..30.0))
  let other = Side(1 - ord(link))
  if figure.hold[other].isSome and chance.rand(1.0) < SPARED:
    let there = tree.poses[at].point(other.grip)
    asked.seat[other] = there + (
      chance.rand(-STEP_MOST..STEP_MOST), chance.rand(-STEP_MOST..STEP_MOST),
      chance.rand(-STEP_MOST..STEP_MOST))
    (asked.pull[other], asked.pull_up[other]) = (FIRM_STEP, FIRM_STEP)
  let settled = desk.settle(
    figure, asked, tree.poses[at], tree.poses[at], KEEPING, STEPS_CARRY)
  if not settled.is_standing: return false
  figure.place(guide.turned, settled.pose)
  let places = figure.places
  if not clearance(figure, tree.places[at], places).is_clear: return false
  tree.add(settled.pose, places, at)
  true


func thinned*(poses: seq[Pose], count: int): seq[Pose] =
  ## Keep so many poses of route, evenly by how far its points go, first and last among them.
  var along = @[0.0]
  for i in 1..poses.high: along.add along[^1] + stride(poses[i-1], poses[i])
  for k in 0..<count:
    let at = along[^1] * float(k) / float(count - 1)
    result.add poses[min(poses.high, along.lowerBound(at))]


func rounded(pose: Pose): Pose =
  ## Round pose as file writes it, so that it is strung now as it will be later.
  for q in 0..<SIZE: result[q] = round(pose[q], 4)


proc strand(first, last: State; off: Off; poses: seq[Pose]; counts: seq[int]): seq[Pose] =
  ## Find fewest poses of route that still hold it, once strung; none where no count does.
  for count in counts:
    var strand: seq[Pose]
    for pose in poses.thinned(count): strand.add pose.rounded
    if strung(first, last, off, strand).is_whole: return strand


proc grown*(
  desk: var Desk; first, last: State; link: Side; off: Off; most: int; seed: int
): tuple[strand: seq[Pose], count: int] =
  ## Grow both trees until route between them is found, or until they hold so many poses.
  ##   Gives poses that hold it, none where none was found, and how many poses were grown.
  var
    chance = initRand(seed)
    figure = initFigure(first.hold)
  let
    guides = [first.guideOver(off), last.guideOver(off)]
    ends = [first, last]
  var trees = [desk.planted(figure, first, off), desk.planted(figure, last, off)]
  if trees[0].poses.len == 0 or trees[1].poses.len == 0: return
  func line(trees: array[2, Tree]; i, at, at_other: int): seq[Pose] =
    ## List poses from below up, through pose of one tree and then pose of other.
    let halves = [trees[i].path(at), trees[1 - i].path(at_other)]
    halves[i] & halves[1 - i].reversed
  var tries = 0
  while result.count < most and tries < 3 * most:
    # Grow each tree in turn, smaller one first where one has little room.
    let i = tries mod 2
    inc tries
    if not desk.stepped(figure, trees[i], guides[i], guides[1-i], link, chance): continue
    inc result.count
    let at = trees[i].poses.high

    # End where newest pose stands in other state already.
    figure.place(guides[1-i].turned, trees[i].poses[at])
    if figure.isIn(trees[i].poses[at], ends[1-i], guides[1-i]):
      var poses = trees[i].path(at)
      if i == 1: poses.reverse
      result.strand = strand(first, last, off, poses, THINNED)
      if result.strand.len > 0: return

    # Join newest pose to nearest one of other tree, once in while.
    if result.count mod JOINED_EVERY != 0: continue
    var
      at_other = 0
      nearest = Inf
    for k in 0..trees[1-i].poses.high:
      let apart = stride(trees[i].poses[at], trees[1-i].poses[k])
      if apart < nearest: (nearest, at_other) = (apart, k)
    result.strand = strand(first, last, off, trees.line(i, at, at_other), THINNED_JOINED)
    if result.strand.len > 0: return
