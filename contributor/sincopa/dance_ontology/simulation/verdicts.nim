## Write what simulation says, as report, in words sheet uses.
##
##   Instrument run, not build step: `nim r tools/build.nim verdicts` writes
##       `simulation/verdicts.md`.  Everything here is asked of `walk`.  It stands couple
##       for turn they are about to take, and walks them until something gives.
##     Report only translates, once, and shows its translation table first.
##   Report renders from readings (`readings`), kept with stamp of physics in
##       `simulation/verdicts.json`.  So words alone render in seconds, and physics changed is
##       read again on every core.
##   Figures in report are whatever simulation answers at stamp of its readings.

{.experimental: "strictFuncs".}

import std/[json, jsonutils, math, options, sets, strformat, strutils, tables, wordwrap]

import ./[body, hold, read, readings, rig, rigid, walk, words]
from ../src/dance_ontology/measure import `'turnsSimulation`, `*`, `-`, Metres, Radians, toDegrees,
  TurnsSimulation


const  #  Name rungs and sides report says, and set width its prose wraps at.
  RUNGS =
    [(0.5'turnsSimulation, "cross"), (1'turnsSimulation, "diamond"), (1.5'turnsSimulation, "swan")]
    ## Name each rung of chain, in glossary's own words.
    ##   `tests/suites/test_glossary` reads these and `design/parts`, so one chain has one naming.
  WIDTH = 100  ## Set columns report's prose wraps at.
  SEEN = ["ahead", "at right", "behind", "at left"]
    ## Say where one has other, by quarters clockwise (`body.quartersTo`).


func oneLink(lead_arm, follow_arm: Arm): seq[Link] =
  ## Build one connection, One's `lead_arm` to Two's `follow_arm`.
  @[Link(ends: [(Body.One, lead_arm), (Body.Two, follow_arm)])]


func twoLinks(lead_first, follow_first, lead_second, follow_second: Arm): seq[Link] =
  ## Join both hands: One's `lead_first` to Two's `follow_first`, One's `lead_second`
  ##     to Two's `follow_second`.
  @[Link(ends: [(Body.One, lead_first), (Body.Two, follow_first)]),
    Link(ends: [(Body.One, lead_second), (Body.Two, follow_second)])]


func prose(text: string): string =
  ## Wrap paragraph at `WIDTH` columns, closing it with blank line.
  wrapWords(text, WIDTH, splitLongWords = false) & "\n\n"

func decimals(value: float): string = formatFloat(value, ffDecimal, 2)
  ## Render figure to two places: turns or metres.

func toDegreesWhole(angle: Radians): int = int(round(float(angle.toDegrees)))
  ## Round angle to whole degrees, as report gives each end of joint.


func half(half_turns: int): string =
  ## Render count of half turns as signed turns, e.g. `+1 1/2`.
  let
    sign = if half_turns < 0: "-" elif half_turns > 0: "+" else: ""
    magnitude = abs(half_turns)
  sign & (if magnitude mod 2 == 0: $(magnitude div 2)
          else: (if magnitude > 1: $(magnitude div 2) & " 1/2" else: "1/2"))


func discomfortWord(discomfort: float): string =
  ## Render discomfort with its nearness to edge.
  let text = formatFloat(discomfort, ffDecimal, 2)
  if discomfort >= 1.0: text & " (at edge)" elif discomfort >= 0.7: text & " (near it)" else: text


func whyText(way: WayRead): string =
  ## Say what refuses, as `words.why` says it of walk.
  why(Walk(is_stopped: way.is_stopped, at: way.at, why: way.why, whose: way.whose))


func blockLine(way: WayRead, sign: string, should_say_apart = true): string =
  ## Say where sweep blocks one way and why, and how far apart couple stood for it.
  ##   Kept short: two of these sit in one table row under audit's hundred columns.
  ##   Stance is dropped where row names it, since repeating it there says nothing.
  let stood = if should_say_apart: &", {decimals(float(way.apart))} m apart" else: ""
  if not way.is_stopped:
    return &"{sign}: free to {decimals(float(MOST))} turns{stood}"
  &"{sign}{decimals(float(way.at))}{stood}: {whyText(way)}"


func blocks(sweep: SweepRead): string =
  ## Say both blocks of sweep as one wrapped paragraph.
  prose(&"Blocks: {blockLine(sweep.negative, \"-\")}; {blockLine(sweep.positive, \"+\")}.")


func restName(is_away: bool): string =
  ## Name facing couple rest at, read off stance simulation stands them in.
  ##   Distance puts no one at other side of other, so any distance names it.
  facingName(restStance(Metres(1.0), is_away)).get



#[ Rendered Readings ]#

#  Hold what render reads and lacks.
#    Mutable and global: render reads kept readings and gathers asks it lacks.
#      Report renders through many routines, so each would carry them otherwise.
var
  READINGS_KEPT*: Readings  ## Hold readings report renders from.
  SWEEPS_WANTED: seq[SweepAsk]  ## List sweeps render asked for and `READINGS_KEPT` lacks, in order.
  RUNGS_WANTED: seq[RungAsk]
  KEYS_USED: HashSet[string]  ## Collect keys render read, so file keeps nothing no render reads.


proc sweepReading(band: Band, links: seq[Link], is_away = false, apart = Metres(0.0)): SweepRead =
  ## Get kept reading of sweep, follow turning; lacking it, ask for it and render blank for now.
  let
    ask = initSweepAsk(band, links, Body.Two, is_away, apart)
    key = key(ask)
  KEYS_USED.incl key
  if key in READINGS_KEPT.sweeps: return READINGS_KEPT.sweeps[key]
  if ask notin SWEEPS_WANTED: SWEEPS_WANTED.add ask


proc rungReading(band: Band, turn: TurnsSimulation): RungRead =
  ## Get kept reading of rung; lacking it, ask for it and render blank for now.
  let
    ask = RungAsk(band: band, turn: turn)
    key = key(ask)
  KEYS_USED.incl key
  if key in READINGS_KEPT.rungs: return READINGS_KEPT.rungs[key]
  if ask notin RUNGS_WANTED: RUNGS_WANTED.add ask



#[ Sections ]#

func rigTable(): string =
  ## Tabulate rig's measurements.
  result.add "## The rig\n\n"
  result.add prose(
    "Every measurement is a mixed-sex midpoint of ANSUR II medians.  The joints are the " &
    "AAOS ranges, held to what a dancer does without pain.",
  )
  result.add "| measure | value |\n|---|---|\n"
  result.add &"| torso round | {float(HUMAN.round[Part.Torso])} m, an ellipse " &
      &"{decimals(float(2 * halfBreadth(HUMAN, Part.Torso)))} across and " &
      &"{decimals(float(2 * halfDepth(HUMAN, Part.Torso)))} deep, hip {float(HUMAN.hip)} to " &
      &"{float(HUMAN.top[Part.Torso])} m |\n"
  result.add &"| neck round | {float(HUMAN.round[Part.Neck])} m, radius " &
      &"{formatFloat(float(halfBreadth(HUMAN, Part.Neck)), ffDecimal, 3)}, to " &
      &"{float(HUMAN.top[Part.Neck])} m |\n"
  result.add &"| head round | {float(HUMAN.round[Part.Head])} m, radius " &
      &"{formatFloat(float(halfBreadth(HUMAN, Part.Head)), ffDecimal, 3)}, to " &
      &"{float(HUMAN.top[Part.Head])} m |\n"
  result.add &"| shoulders | {float(HUMAN.shoulder_out)} m out, {float(HUMAN.shoulder_up)} m up |\n"
  result.add &"| arm | upper {float(HUMAN.upper)}, forearm {float(HUMAN.fore)}, " &
      &"hand {float(HUMAN.hand)}: span {decimals(float(span(HUMAN)))} m to join of finger grip; " &
      &"limb radius {float(HUMAN.limb)} |\n"
  result.add &"| hand | carried {float(HUMAN.carry)} and held " &
      &"{formatFloat(float(gripAtPalm(HUMAN)), ffDecimal, 3)} to " &
      &"{formatFloat(float(gripAtTips(HUMAN)), ffDecimal, 3)} past wrist |\n"
  let
    behind = HUMAN.range[Dof.Extend].upper.toDegreesWhole
    twist_in = toDegreesWhole(-HUMAN.range[Dof.Twist].lower)
    twist_out = HUMAN.range[Dof.Twist].upper.toDegreesWhole
    bend = HUMAN.range[Dof.Bend].upper.toDegreesWhole
    wrist = HUMAN.range[Dof.Wrist].upper.toDegreesWhole
    waist = HUMAN.waist.upper.toDegreesWhole
  result.add &"| shoulder | {behind} degrees behind the frontal plane; across, trunk stops " &
      &"it; twist {twist_in} in to {twist_out} out |\n"
  result.add &"| elbow | 0 to {bend} degrees |\n"
  result.add &"| wrist | a {wrist} degree cone |\n"
  result.add &"| waist | {waist} degrees each way, sprung to square |\n"
  let (torso, neck, crown) =
    (HUMAN.band[Band.Torso], HUMAN.band[Band.Neck], HUMAN.band[Band.Crown])
  result.add &"| hands | low {float(torso.lower)}-{float(torso.upper)}, " &
      &"high {float(neck.lower)}-{float(neck.upper)}, " &
      &"above {float(crown.lower)}-{float(crown.upper)} m |\n"
  result.add "| stance | chosen for each turn, from clear of each other outward |\n\n"


proc singleHolds(): string =
  ## Tabulate every one-hand hold at every band, follow turned.
  result.add "## One hand held, the follow turned\n\n"
  result.add prose(
    &"Counted from {restName(is_away = false)}, in turns.  A turn anticlockwise, seen from " &
    "above, is positive.  Each row is the pose that the arms carry to that turn.  *Discomfort* " &
    "is how far the worst joint is into the last stretch before its edge, where 1 is the edge.",
  )
  for (lead_arm, follow_arm, name) in [(Arm.Left, Arm.Left, "L-l"), (Arm.Right, Arm.Right, "R-r"),
                       (Arm.Left, Arm.Right, "L-r"), (Arm.Right, Arm.Left, "R-l")]:
    let links = oneLink(lead_arm, follow_arm)
    for band, word in LUT_WORD_BY_BAND:
      let sweep = sweepReading(band, links)
      result.add &"### {name}, {word}\n\n"
      if not sweep.found_rest:
        result.add "No pose holds at the rest.\n\n"
        continue
      result.add blocks(sweep)
      result.add "| turn | follow's arm | lead's arm | discomfort | hands at |\n" &
          "|---|---|---|---|---|\n"
      for i, half_turns in HALVES:
        let glance = sweep.glances[i]
        if not glance.is_reached:
          result.add &"| {half(half_turns)} | blocked | | | |\n"
          continue
        result.add &"| {half(half_turns)} | {said(glance.lies[0][Body.Two], band)} | " &
            &"{said(glance.lies[0][Body.One], band)} | {discomfortWord(glance.strain)} | " &
            &"{decimals(float(glance.hand_height))} m |\n"
      result.add "\n"


proc floorClaim(): string =
  ## Tabulate floor's claim beside simulation's answer.
  result.add "## The floor's claim\n\n"
  result.add prose("The floor: *everything gets a full turn before it blocks, except a low " &
    "wrap, which gets half.*  L-l and L-r, turning the follow, from " &
    &"{restName(is_away = false)}.  For L-l, the lock way is negative and the wrap way is " &
    "positive.  For L-r, the wrap way is negative and the lock way is positive.")
  result.add "| hold | level | way | floor says | simulation says | the simulation names |\n" &
      "|---|---|---|---|---|---|\n"
  for (lead_arm, follow_arm, name, lock_sign) in [(Arm.Left, Arm.Left, "L-l", -1.0),
                                 (Arm.Left, Arm.Right, "L-r", 1.0)]:
    for band, word in LUT_WORD_BY_BAND:
      let sweep = sweepReading(band, oneLink(lead_arm, follow_arm))
      for (way, sign) in [("lock way", lock_sign), ("wrap way", -lock_sign)]:
        let
          way_read = if sign < 0: sweep.negative else: sweep.positive
          floor = if band == Band.Crown: "no block"
                  elif band == Band.Torso and way == "wrap way": "half a turn"
                  else: "a whole turn"
          says =
            if way_read.is_stopped: &"blocks at {decimals(float(way_read.at))}" else: "no block"
          names = if way_read.is_stopped: whyText(way_read) else: ""
        result.add &"| {name} | {word} | {way} | {floor} | {says} | {names} |\n"
  result.add "\n"


proc pairHolds(): string =
  ## Tabulate both two-hand holds at every band, follow turned.
  result.add "## Both hands held\n\n"
  result.add prose(&"L-r.R-l rests {restName(is_away = false)}.  L-l.R-r rests " &
    &"{restName(is_away = true)}, where its two connections run parallel and cross nothing, " &
    "and its turns count from there.  " &
    &"{restName(is_away = false)}, the two connections cross, one over the other (rule 31).")
  for (links, is_away, name) in [
      (twoLinks(Arm.Left, Arm.Right, Arm.Right, Arm.Left), false, "L-r.R-l"),
      (twoLinks(Arm.Left, Arm.Left, Arm.Right, Arm.Right), true,
       "L-l.R-r, from " & restName(is_away = true))]:
    for band, word in LUT_WORD_BY_BAND:
      let sweep = sweepReading(band, links, is_away = is_away)
      result.add &"### {name}, {word}\n\n"
      if not sweep.found_rest:
        result.add "No pose holds at the rest.\n\n"
        continue
      result.add blocks(sweep)
      result.add "| turn | follow's first arm | follow's second arm | over at each crossing | " &
          "discomfort |\n" &
          "|---|---|---|---|---|\n"
      for i, half_turns in HALVES:
        let glance = sweep.glances[i]
        if not glance.is_reached:
          result.add &"| {half(half_turns)} | blocked | | | |\n"
          continue
        var cross = ""
        for crossing in 0..<min(glance.crossed, glance.over.len):
          cross.add (if cross.len > 0: ", " else: "") &
              (if glance.over[crossing] == 0: "1" else: "2")
        if cross.len == 0: cross = "none"
        result.add &"| {half(half_turns)} | {said(glance.lies[0][Body.Two], band)} | " &
            &"{said(glance.lies[1][Body.Two], band)} | {cross} | " &
            &"{discomfortWord(glance.strain)} |\n"
      result.add "\n"


proc chain(): string =
  ## Tabulate whether any pose holds at each rung of chain, asked still.
  result.add "## The chain, asked still\n\n"
  result.add prose(
    "L-r.R-l is wound to each rung, and asked whether the pose holds there, standing " &
    "still.  This is not whether the arms carry to the rung at the pace of the turn, which " &
    "the sweeps above say.  The couple are wound to the rung, and not built there, since a " &
    "rung is a winding of the arms, which no facing says.  So the couple are turned to it " &
    "with the hands lifted, and then left to stand.  Each rung is asked from every distance " &
    "that the couple may stand at, and shown from the first that holds.",
  )
  result.add "| level | rung | facing | holds | discomfort | crossings | standing |\n" &
      "|---|---|---|---|---|---|---|\n"
  for band, word in LUT_WORD_BY_BAND:
    for (turn, rung) in RUNGS:
      # Read off stance rung winds couple to, whether pose holds there or not.
      let
        facing = facingName(turned(restStance(Metres(1.0)), Body.Two, turn)).get
        rung_read = rungReading(band, turn)
      if rung_read.found_pose:
        result.add &"| {word} | {rung} ({decimals(float(turn))}) | {facing} | yes | " &
            &"{discomfortWord(rung_read.strain)} | {rung_read.crossed} | " &
            &"{decimals(float(rung_read.apart))} m |\n"
      else:
        result.add &"| {word} | {rung} ({decimals(float(turn))}) | {facing} | no | | | " &
            "no pose holds |\n"
  result.add "\n"


proc standing(): string =
  ## Tabulate block at three stances told, beside one couple choose.
  result.add "## Standing closer, and further\n\n"
  result.add prose(
    "L-l low, turning the follow, at three stances told rather than chosen: " &
    "what the block does when the couple are made to step in or out.  The row above them is " &
    "where they stand when left to choose.",
  )
  result.add "| apart | lock way | wrap way |\n|---|---|---|\n"
  let
    links = oneLink(Arm.Left, Arm.Left)
    chosen = sweepReading(Band.Torso, links)
  result.add &"| chosen | {blockLine(chosen.negative, \"-\")} | " &
      &"{blockLine(chosen.positive, \"+\")} |\n"
  for apart in [Metres(0.36), Metres(0.50), Metres(0.70)]:
    let sweep = sweepReading(Band.Torso, links, apart = apart)
    if not sweep.found_rest:
      result.add &"| {float(apart)} m | no rest | |\n"
      continue
    result.add &"| {float(apart)} m | " &
        &"{blockLine(sweep.negative, \"-\", should_say_apart = false)} | " &
        &"{blockLine(sweep.positive, \"+\", should_say_apart = false)} |\n"
  result.add "\n"


proc report(): string =
  ## Write whole report.
  result.add "# What the simulation says\n\n"
  result.add prose(
    "Generated by `nim r tools/build.nim verdicts` from `simulation/verdicts.nim`.  Do not " &
    "edit it by hand.  The simulation answers in its own physical words, and " &
    "`simulation/words.nim` translates them once.  The report says every pose below in the " &
    "words of that one table:",
  )
  result.add "| the simulation says | the sheet says |\n|---|---|\n"
  for (reading, word) in [
      ("the arm out in front, on neither face of its own body", WORD_OPEN),
      ("the hand across the front of its own body", LUT_WORD_BY_ASPECT[Aspect.Fore]),
      ("the hand behind its own back", LUT_WORD_BY_ASPECT[Aspect.Aft]),
      ("the hands in the torso band", LUT_WORD_BY_BAND[Band.Torso]),
      ("the hands in the neck band", LUT_WORD_BY_BAND[Band.Neck]),
      ("the hands over the crown", LUT_WORD_BY_BAND[Band.Crown]),
      ("the arm carried there but not pressing the body", WORD_LED),
      ("the elbow in front of the body, on an arm behind the back", WORD_ELBOW_FORE),
  ]:
    result.add &"| {reading} | {word} |\n"
  for by_lead, names in LUT_FACING_BY_QUARTERS:
    for by_follow, name in names:
      result.add &"| the lead has the follow {SEEN[by_lead]}, the follow has the lead " &
          &"{SEEN[by_follow]} | {name} |\n"
  result.add "\n"
  result.add prose(
    "Read the report with the limits of the model in mind.  The trunk twists at the waist, " &
    "and does not bend.  A torso is a stadium of its round.  The couple stand for each turn " &
    "wherever it carries furthest, and never inside each other.  So a *blocks* is a little " &
    "early, and a *holds* says that the pose exists without any of that help.",
  )
  result.add rigTable()
  result.add singleHolds()
  result.add floorClaim()
  result.add pairHolds()
  result.add chain()
  result.add standing()


proc render*(): string =
  ## Write whole report from `READINGS_KEPT`.
  ##   Reading it lacks is asked for (`lacking`), and rendered blank.
  SWEEPS_WANTED.setLen 0
  RUNGS_WANTED.setLen 0
  KEYS_USED.clear
  report().strip(leading = false) & "\n"

proc lacking*(): int = SWEEPS_WANTED.len + RUNGS_WANTED.len
  ## Count how many readings last render lacked.


proc wanted*(): tuple[sweeps: seq[SweepAsk], rungs: seq[RungAsk]] =
  ## List every reading report lacks, as kept readings stand: render asks for each one missing.
  READINGS_KEPT = keptReadings()
  discard render()
  (SWEEPS_WANTED, RUNGS_WANTED)

proc sweepText*(ask: SweepAsk): string = $readSweep(ask).toJson
  ## Read one sweep report lacks, as text its kept file holds.

proc rungText*(ask: RungAsk): string = $readRung(ask).toJson
  ## Read one rung report lacks, as text its kept file holds.


proc assembled*(
  sweeps: seq[SweepAsk], sweep_texts: seq[string], rungs: seq[RungAsk], rung_texts: seq[string]
): string =
  ## Assemble report from kept readings and those just read (`wanted`), as text.
  ##   Readings file is written keeping only what report reads.
  ##   Text is read back to reading it was written from.
  ##     Numbers are written shortest that reads back same.
  ##     So report is one readings themselves would render.
  READINGS_KEPT = keptReadings()
  if sweeps.len + rungs.len > 0:
    READINGS_KEPT.stamp = physics()
    for i, ask in sweeps:
      READINGS_KEPT.sweeps[key(ask)] = parseJson(sweep_texts[i]).jsonTo(SweepRead)
    for i, ask in rungs:
      READINGS_KEPT.rungs[key(ask)] = parseJson(rung_texts[i]).jsonTo(RungRead)
  result = render()
  doAssert lacking() == 0, "Report still lacks readings once all are read."
  # Keep only what report reads, so file holds no reading nothing renders.
  var keeping = Readings(stamp: READINGS_KEPT.stamp)
  for key, reading in READINGS_KEPT.sweeps:
    if key in KEYS_USED: keeping.sweeps[key] = reading
  for key, reading in READINGS_KEPT.rungs:
    if key in KEYS_USED: keeping.rungs[key] = reading
  keep(keeping)
