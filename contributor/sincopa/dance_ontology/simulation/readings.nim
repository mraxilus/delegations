## Read what report says off simulation once, on every core, and keep it with stamp of physics.
##
##   Report (`verdicts`) is words over numbers.  Numbers take sweeps and stills that walk turn
##       through engine from each distance couple may stand at.  They take 33 minutes on one
##       core, measured 2026-09-26, where words take none.
##   So numbers are read here into plain readings and kept in `simulation/verdicts.json`, and
##       report renders words from them.  Change to words alone renders again in seconds.
##   Readings are held to physics by stamp.  Stamp is digest of engine's pinned commit, and of
##       each `simulation/*.nim` but those of `LEAVING`.  Those only say words or ask laws'
##       questions.
##     Other stamp reads nothing kept, and everything is read again.
##   Readings are plain values, with no string and no sequence in them.  So each worker
##       writes its own into place allotted before any thread starts, as `answers` does.
##   Report says which readings it wants by rendering.  Reading it lacks is asked for,
##       and render that lacked any is thrown away.  List of what report asks is never
##       written twice.

{.experimental: "strictFuncs".}

import std/[algorithm, json, jsonutils, options, os, sequtils, tables]

import ./[answers, body, hold, limb, read, rig, rigid, walk]
from ./engine import HERE
from ../src/dance_ontology/measure import `$`, `'turnsSimulation`, `*`, `/`, `<`, Metres,
  TurnsSimulation


const  #  Locate kept readings, and bound what stamp and report read.
  KEPT_READINGS* = HERE / "simulation" / "verdicts.json"
    ## Locate where readings are kept, beside report they render.
  LEAVING* = ["verdicts.nim", "words.nim", "answers.nim"]
    ## List files stamp leaves out: report's words, words themselves, and laws' questions.
  HALVES* = [-4, -3, -2, -1, 0, 1, 2, 3, 4]  ## List turns report reads each sweep at, in halves.
  CROSSED = 8  ## Bound crossings one moment keeps, at most: two turns wound make four.

type  #  Define what report reads of sweeps and rungs, and what it asks for.
  Glance* = object  ## Define one moment of sweep, as report reads it.
    is_reached*: bool  ## Tell whether sweep reached this moment at all.
    lies*: array[2, array[Body, Option[Lying]]]
      ## Locate where each connection's arm lies on its own body, by body.
    strain*: float
      ## Hold discomfort of tightest joint (`tightest`), under key of `verdicts.json`.
      ##   Key keeps older word, since new one would change shape of format in JSON.
      ##     Format then has to move to Protocol Buffers (`PROVENANCE.md`, Open questions).
    hand_height*: Metres  ## Hold height first connection's hand is carried at (`pointCarried`).
    crossed*: int  ## Count how many times connections cross in plan.
    over*: array[CROSSED, int]  ## Name which connection is over, at each crossing.

  WayRead* = object  ## Define one way of sweep, as report reads it.
    is_stopped*: bool
    at*: TurnsSimulation
    apart*: Metres
    why*: Stop
    whose*: Option[Hand]  ## Name whose hand it gave at, or none where nothing gave.

  SweepRead* = object  ## Define sweep of one hold, as report reads it.
    found_rest*: bool
    negative*, positive*: WayRead
    glances*: array[HALVES.len, Glance]

  RungRead* = object  ## Define one rung of chain asked still, as report reads it.
    found_pose*: bool  ## Tell whether pose holds there from any distance.
    apart*: Metres  ## Hold first distance it holds from.
    strain*: float  ## Hold discomfort of tightest joint, as `Glance` holds it.
    crossed*: int

  SweepAsk* = object  ## Define sweep report asks for, as plain values.
    band*: Band
    links*: array[2, Link]
    count*: int  ## Count how many of `links` hold.
    who*: Body
    is_away*: bool
    apart*: Metres

  RungAsk* = object  ## Define rung of cross-name chain report asks for.
    band*: Band
    turn*: TurnsSimulation

  Readings* = object  ## Define every reading kept, by what it is of, and stamp of physics.
    stamp*: string
    sweeps*: OrderedTable[string, SweepRead]
    rungs*: OrderedTable[string, RungRead]


func linksAsked*(ask: SweepAsk): seq[Link] =
  ## List connections sweep asks for.
  for i in 0..<ask.count: result.add ask.links[i]


func initSweepAsk*(band: Band, links: seq[Link], who: Body, is_away: bool, apart: Metres):
    SweepAsk =
  ## Build sweep ask as plain values.
  result = SweepAsk(band: band, count: links.len, who: who, is_away: is_away, apart: apart)
  for i, link in links: result.links[i] = link


func key*(ask: SweepAsk): string =
  ## Name sweep by all it is of.
  result = $ord(ask.who) & "|" & $ord(ask.band) & "|" & $ask.is_away & "|" & $ask.apart
  for link in ask.linksAsked:
    result.add "|" & $ord(link.ends[0].arm) & $ord(link.ends[1].arm)

func key*(ask: RungAsk): string = $ord(ask.band) & "|" & $ask.turn
  ## Name rung by band and turn.

func `==`*(a, b: SweepAsk): bool = key(a) == key(b)
  ## Compare sweeps asked by key, as readings keep them: one key, one sweep.

func `==`*(a, b: RungAsk): bool = key(a) == key(b)
  ## Compare rungs asked by key, as readings keep them: one key, one rung.



#[ Single Reading ]#

func momentAt*(sweep: Swept, at: TurnsSimulation): Option[Moment] =
  ## Find moment nearest `at` turns, from whichever way reaches it; none where neither does.
  ##   Way that passes `at` holds moment within half of walk's step of it.
  ##     That holds since walk steps, and plan strides at most one step.
  let
    way = (if at < 0'turnsSimulation: sweep.negative else: sweep.positive)
    nearest = nearestWithin(way.moments, at, STEP / 2)
  if nearest.isSome: result = some(way.moments[nearest.get])


func readGlance(band: Band, links: seq[Link], moment: Moment): Glance =
  ## Read one moment as report reads it.
  result.is_reached = true
  for k in 0..<links.len:
    for who in Body:
      result.lies[k][who] = lyingOn(HUMAN, band, links, moment.stance, moment.arms, k, who)
  result.strain = tightest(HUMAN, moment.stance, links, moment.arms).discomfort
  result.hand_height = Metres(pointCarried(HUMAN, moment.arms[0][0]).z)
  for crossing in crossings(moment.arms):
    if result.crossed < CROSSED: result.over[result.crossed] = crossing.over
    inc result.crossed


func toWayRead(walk: Walk): WayRead =
  ## Read one way of sweep as report reads it.
  WayRead(
    is_stopped: walk.is_stopped,
    at: walk.at,
    apart: walk.apart,
    why: walk.why,
    whose: walk.whose,
  )


proc readSweep*(ask: SweepAsk): SweepRead =
  ## Sweep hold, and read it as report reads it.
  let
    links = ask.linksAsked
    sweep = swept(
      HUMAN,
      ask.band,
      links,
      who = ask.who,
      most = MOST,
      is_away = ask.is_away,
      apart = ask.apart,
    )
  result.found_rest = sweep.found_rest
  result.negative = sweep.negative.toWayRead
  result.positive = sweep.positive.toWayRead
  for i, half_turns in HALVES:
    let moment = momentAt(sweep, float(half_turns) * 0.5'turnsSimulation)
    if moment.isSome: result.glances[i] = readGlance(ask.band, links, moment.get)

type RungTry = tuple[band: Band, turn: TurnsSimulation, apart: Metres]
  ## Define rung stood from one distance.


proc rungAt(ask: RungTry): RungRead {.gcsafe, nimcall.} =
  ## Read rung as stood from one distance: what report reads of it, where pose holds there.
  {.cast(gcsafe).}:
    let
      links = CHAIN_CROSS_NAME
      (is_holding, couple) =
        stood(HUMAN, ask.band, links, ask.turn, is_away = false, head = Body.Two, apart = ask.apart)
    if is_holding:
      var arms: Arms
      for i in 0..<links.len: arms.add couple.poseLink(i).arms
      result = RungRead(
        found_pose: true,
        apart: ask.apart,
        strain: tightest(HUMAN, couple.stance, links, arms).discomfort,
        crossed: crossings(arms).len,
      )
    couple.free()


proc readRung*(ask: RungAsk): RungRead =
  ## Read rung from first distance pose holds at, of every distance couple may stand at.
  ##   Distances are stood on every core at once, batch by batch, and taken in their order.
  var tries: seq[RungTry]
  for apart in stands(HUMAN): tries.add (ask.band, ask.turn, apart)
  var first = 0
  while first < tries.len:
    let batch = tries.batchFrom(first)
    for got in onEveryCore(batch, rungAt):
      if got.found_pose: return got
    first += batch.len



#[ Kept Readings ]#

proc physics*(directory = HERE): string = stamp(directory, LEAVING)
  ## Stamp what readings depend on.


proc keptReadings*(path = KEPT_READINGS): Readings =
  ## Load readings as kept, or none where file is missing or stamp is other.
  ##   Stamp is read before shape: readings of other physics may be of other shape.
  if not fileExists(path): return
  let node = parseFile(path)
  if node{"stamp"}.getStr == physics(): node.jsonTo(Readings) else: Readings()


proc keep*(readings: Readings, path = KEPT_READINGS) =
  ## Write readings, sorted by key so file changes only where readings do.
  var
    sorted = Readings(stamp: readings.stamp)
    keys = readings.sweeps.keys.toSeq
  keys.sort
  for key in keys: sorted.sweeps[key] = readings.sweeps[key]
  keys = readings.rungs.keys.toSeq
  keys.sort
  for key in keys: sorted.rungs[key] = readings.rungs[key]
  writeFile(path, pretty(sorted.toJson) & "\n")
