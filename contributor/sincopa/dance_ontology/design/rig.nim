## Record sweeps for rig viewer, as `design/rig.json`.
##
##   Run at build time, natively: engine is C, page is script in browser, so every
##     figure page draws is found here and played there.
##   Written beside source rather than under `build/`, and recorded by verb of its own, as
##     `design/modelled.json` is: recording costs eight sweeps and one stance search for each
##     still card that mirrors no other, and every `pages` run would pay for it.  `rig_page`
##     folds it into page, which is published as single document and so may leave nothing to
##     fetch.  Its jobs share one queue with modelled's (`design/record`).
##   Each sweep is planned way, at band of its hold, however far walk would carry it
##     (`seen.shown`), and says so (`planned`): it keeps no moment that gave, and its last moment
##     stands.
##   What is constant through sweep is written once -- radius and owner of each
##     capsule, and each joint's two ends -- and only what moves is written per
##     moment.  Straight transcription ran to four megabytes; this is fifth of
##     that and says exactly as much.
##
##   Every still card of Reference is recorded beside sweeps, one moment each,
##     wound to its facing as `walk.stood` winds it, so viewer can lay simulation's
##     answer beside each cell.
##   Each answered still is kept once.  Reflected twin card (`walk.twinAnswering`) keeps none of
##     its own: it names card that keeps still it mirrors (`mirror`), and page mirrors that
##     still (`design/twins`).  Twin whose answer no card asks keeps answer itself, under its
##     own name.
##
##   Recording is kept with stamp of physics, jobs and this verb (`design/stamps`), and verb
##     whose stamp is unchanged records nothing again.  Page leaves stamp out, so page changes
##     only where recording does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, os, sequtils, strformat, strutils]

import ../simulation/[body, hold, rig, seen]
from ../simulation/rigid import Mark
from ../simulation/walk import mirrored, Swan, twinAnswering
from ../simulation/words import BANDS
from ../src/dance_ontology/measure import `'turns`, `<`, Turns
import ./[asks, stamps]


const PATH_RIG* = currentSourcePath().parentDir / "rig.json"
  ## Name file where recording is kept, with its stamp.
  ##   `design/rig_page` copies it, since importing this module compiles engine into page's verb.


type  #  Define sweep worth watching, and one recording.
  Cut = tuple[name: string, arms: seq[(Arm, Arm)], is_away: bool, band: Band]
    ## Define one sweep worth watching: its name, hands joined, rest and band.

  Job* = object  ## Define one recording: sweep by its place in `SHOWN`, or still by its ask.
    cut: int
    ask: StillAsk
    is_still: bool

const  #  List sweeps worth watching, round figures of recording, and name level of each band.
  SHOWN: seq[Cut] = @[
    ("One hand, same name", @[(Arm.Left, Arm.Left)], false, Band.Crown),
    ("One hand, cross name", @[(Arm.Left, Arm.Right)], false, Band.Crown),
    ("Chain, cross name", @[(Arm.Left, Arm.Right), (Arm.Right, Arm.Left)],
     false, Band.Crown),
    ("Chain, same name", @[(Arm.Left, Arm.Left), (Arm.Right, Arm.Right)],
     true, Band.Crown),
    ("Chain, cross name", @[(Arm.Left, Arm.Right), (Arm.Right, Arm.Left)],
     false, Band.Neck),
    ("Chain, same name", @[(Arm.Left, Arm.Left), (Arm.Right, Arm.Right)],
     true, Band.Neck),
    ("Chain, cross name", @[(Arm.Left, Arm.Right), (Arm.Right, Arm.Left)],
     false, Band.Torso),
    ("Chain, same name", @[(Arm.Left, Arm.Left), (Arm.Right, Arm.Right)],
     true, Band.Torso)]
    ## List eight sweeps worth watching: four holds above, and two chains at each lower level,
    ##   where floor and engine still argue.
    ##   Above is where sections `B` to `G` are drawn, and where section `A`, which draws no
    ##     level, is asked.
    ##   Reached by `design/floors`, which plans each at band of its hold, and by
    ##     `tests/suites/test_asks`, which counts them.
  PLACE = 4  ## Count decimal places kept.
            ##   Tenth of millimetre on lengths, and finer than any reading on angles; more is noise
            ##     from solver's own jitter.
            ##   Reached by `tests/suites/test_asks` through `{.all.}`.

  #  Name level each band holds, as pages and record say it: viewer and its picker show these.
  #    Read off `words.BANDS`, which pairs each word with its band, so no word is written twice.
  #    Reached by `design/floors` and `tests/suites/test_asks` through `{.all.}`.
  LUT_WORD_BY_BAND = block:
    var lut: array[Band, string]
    for (word, band) in BANDS: lut[band] = word
    for band in Band:
      doAssert lut[band].len > 0, &"Band takes no word in `words.BANDS`; got `{band}`."
    lut


func toFigure(value: float): string =
  ## Write shortest text that still says figure to `PLACE`, with no trailing nought.
  ##   Nought is written `0` rather than `0.0000`: file holds tens of thousands
  ##     of them and page reads both same way.
  if abs(value) < 0.5 / (10.0^PLACE):
    return "0"
  result = formatFloat(value, ffDecimal, PLACE)
  result = result.strip(leading = false, chars = {'0'})
  if result.endsWith('.'): result.setLen(result.len - 1)

func toJsonArray(values: seq[float]): string =
  ## Write figures as JSON array, each to `PLACE` decimal places.
  var bits: seq[string]
  for value in values: bits.add toFigure(value)
  "[" & bits.join(",") & "]"

func toJsonArray[E: enum](members: typedesc[E]): string =
  ## Write name of each member of `members` as JSON array, lowercase, so viewer reads names enum
  ##   gives and never copy of them.
  var bits: seq[string]
  for member in members: bits.add "\"" & toLowerAscii($member) & "\""
  "[" & bits.join(",") & "]"

func wrap(text: string, width = 96): string =
  ## Wrap whole field, name and all, breaking long run of figures across lines after commas.
  ##   Rejected: wrapping after its name, which runs first line past hundred columns.
  ##   Charter holds every committed file to hundred columns, and one sweep's points on one line
  ##     runs to hundreds of thousands.
  ##   Break is decided before piece is written, not after: deciding after lets
  ##     line run one whole figure past width.
  ##   Only figures go through here, never text: hold's name carries comma of its
  ##     own, and breaking inside it would be breaking inside string.
  var
    line = 0
    i = 0
  while i < text.len:
    var j = i
    while j < text.len and text[j] != ',': j += 1
    if j < text.len: j += 1
    let piece = text[i..<j]
    if line > 0 and line + piece.len > width:
      result.add '\n'
      line = 0
    result.add piece
    line += piece.len
    i = j


func flat(moment: Still): seq[float] =
  ## List every capsule's two ends, one after another.
  for bar in moment.bars:
    result.add [bar.a.x, bar.a.y, bar.a.z, bar.z.x, bar.z.y, bar.z.z]

func angles(moment: Still): seq[float] =
  ## List every arm's five joints, one arm after another.
  for arm in moment.arms:
    for dof in Dof: result.add float(arm.read[dof])

func looking(moment: Still): seq[float] =
  ## List each dancer's axis and which way they look, one after other.
  for who in Body:
    result.add [moment.faces[who].at.x, moment.faces[who].at.y,
                moment.faces[who].fore.x, moment.faces[who].fore.y]

func joined(moment: Still): seq[float] =
  ## List every join's three coordinates, one join after another.
  for join in moment.joins: result.add [join.x, join.y, join.z]


proc bodyOfSweep(recording: Shown, key = "", mirror = ""): string =
  ## Write one sweep as page reads it, or one still, keyed by question it answers.
  ##   Twin card that keeps its own answer names itself as `mirror`.
  var bits: seq[string]
  if key.len > 0:
    bits.add &"\"key\":\"{key}\""
  if mirror.len > 0:
    bits.add &"\"mirror\":\"{mirror}\""
  bits.add &"\"hold\":\"{recording.hold}\""
  bits.add &"\"band\":\"{LUT_WORD_BY_BAND[recording.band]}\""
  bits.add &"\"apart\":{toFigure(float(recording.apart))}"
  bits.add &"\"turns\":{toFigure(float(recording.turns))}"
  bits.add &"\"stopped\":" & (if recording.is_stopped: "true" else: "false")
  bits.add &"\"why\":\"{recording.why}\""
  bits.add "\"says\":\"" & (if key.len > 0 and recording.stills.len == 0:
                             "no pose holds at any distance"
                           elif recording.is_planned and recording.is_stopped and
                               recording.why == Stop.None:
                             "no plan carries the turn further"
                           else: recording.why.says) & "\""
  let whose =
    if recording.whose.isSome:
      &"[{ord(recording.whose.get.body)},{ord(recording.whose.get.arm)}]"
    else: "null"
  bits.add &"\"whose\":{whose}"
  if recording.stills.len == 0:
    bits.add "\"stills\":[]"
    return "{" & bits.join(",\n") & "}"
  bits.add &"\"planned\":" & (if recording.is_planned: "true" else: "false")
  if key.len > 0:
    var tried: seq[string]
    for strain in recording.tried: tried.add (if strain.isSome: toFigure(strain.get) else: "null")
    bits.add &"\"strain\":{toFigure(recording.strain)}"
    bits.add wrap("\"tried\":[" & tried.join(",") & "]")
  let first = recording.stills[0]
  var tag, radii: seq[string]
  for bar in first.bars:
    tag.add &"[{ord(bar.who)},{ord(bar.arm)},{ord(bar.mark)}]"
    radii.add toFigure(float(bar.radius))
  bits.add wrap("\"tag\":[" & tag.join(",") & "]")
  bits.add wrap("\"radii\":[" & radii.join(",") & "]")
  var owner, lower, upper: seq[string]
  for arm in first.arms:
    owner.add &"[{ord(arm.who)},{ord(arm.arm)}]"
    for dof in Dof:
      lower.add toFigure(float(arm.lower[dof]))
      upper.add toFigure(float(arm.upper[dof]))
  bits.add wrap("\"arm\":[" & owner.join(",") & "]")
  bits.add wrap("\"lower\":[" & lower.join(",") & "]")
  bits.add wrap("\"upper\":[" & upper.join(",") & "]")
  var at, points, angles, joins, apart, look: seq[string]
  for moment in recording.stills:
    at.add toFigure(float(moment.at))
    look.add toJsonArray(moment.looking)
    points.add toJsonArray(moment.flat)
    angles.add toJsonArray(moment.angles)
    joins.add toJsonArray(moment.joined)
    apart.add toJsonArray(moment.apart.mapIt(float(it)))
  bits.add wrap("\"at\":[" & at.join(",") & "]")
  bits.add wrap("\"points\":[" & points.join(",") & "]")
  bits.add wrap("\"angles\":[" & angles.join(",") & "]")
  bits.add wrap("\"joins\":[" & joins.join(",") & "]")
  bits.add wrap("\"gaps\":[" & apart.join(",") & "]")
  bits.add wrap("\"faces\":[" & look.join(",") & "]")
  "{" & bits.join(",\n") & "}"


func jobs*(): seq[Job] =
  ## List every recording, sweeps first then every still card in page's own order.
  for i in 0..<SHOWN.len: result.add Job(cut: i, is_still: false)
  for ask in stillAsks(): result.add Job(ask: ask, is_still: true)

func toLinks(cut: Cut): seq[Link] =
  ## Join hands sweep `cut` holds: lead's arm to follow's, one link for each pair it names.
  ##   Reached by `design/floors`, which plans same sweeps, and `tests/suites/test_asks` through
  ##     `{.all.}`.
  for (lead_arm, follow_arm) in cut.arms:
    result.add Link(ends: [(Body.One, lead_arm), (Body.Two, follow_arm)])

func sweptSwan(links: seq[Link]): Option[Swan] =
  ## Name swan of hold on way rig sweeps it, which turns positive (`shown`): pair its card
  ##   draws straight, and turns it stands at (`asks.StillAsk`), or none where no card draws
  ##   swan.
  ##   Read off card, so sweep and still cannot wind two different swans.
  ##   Reached by `design/floors` through `{.all.}`.
  for ask in stillAsks():
    if ask.straight.isSome and ask.turns > 0'turns and ask.links == links:
      return some((ask.straight.get, ask.turns))

func nameJob*(job: Job): string =
  ## Name of one job: still by its card's key, sweep by its hold and band.
  if job.is_still: job.ask.key
  else: &"{SHOWN[job.cut].name}, {LUT_WORD_BY_BAND[SHOWN[job.cut].band]}"

func keeperTwin(ask: StillAsk, links: seq[Link], turns: Turns): string =
  ## Find card that keeps answer to reflected twin `ask`: first card that asks it unreflected,
  ##   or `ask` itself where none does.
  for other in stillAsks():
    # Exact: one question, one count of turns, as key of its answer spells it to last bit.
    if not twinAnswering(other.links, other.turns, other.isRestAway).is_reflected and
        other.links == links and float(other.turns) == float(turns) and
        other.isRestAway == ask.isRestAway and other.head == ask.head and
        other.is_either_way == ask.is_either_way and other.who == ask.who and
        other.over == mirrored(ask.over) and other.straight == mirrored(ask.straight):
      return other.key
  ask.key

proc recordJob*(job: Job): tuple[note, text: string] =
  ## Record one job: line saying what it found, and its text as page reads it.
  ##   Still card is wound to its facing from distance that sits easiest, and kept as one moment;
  ##     card no distance holds is kept with no moment.
  ##   Reflected twin card names card that keeps its answer, and asks engine nothing.
  if job.is_still:
    let
      ask = job.ask
      twin = twinAnswering(ask.links, ask.turns, ask.isRestAway)
      keeper = (if twin.is_reflected: keeperTwin(ask, twin.links, twin.turns) else: ask.key)
    if keeper != ask.key:
      result.note = &"{ask.key}: mirror of {keeper}"
      result.text = &"{{\"key\":\"{ask.key}\",\n\"hold\":\"{ask.key}\",\n" &
          &"\"band\":\"{LUT_WORD_BY_BAND[Band.Crown]}\",\n\"mirror\":\"{keeper}\"}}"
      return
    let recording = still(
      HUMAN,
      Band.Crown,
      twin.links,
      ask.key,
      twin.turns,
      is_away = ask.isRestAway,
      head = ask.head,
      is_either_way = ask.is_either_way,
      who = ask.who,
      over = (if twin.is_reflected: mirrored(ask.over) else: ask.over),
      straight = (if twin.is_reflected: mirrored(ask.straight) else: ask.straight),
    )
    result.note =
      if recording.stills.len > 0:
        &"{ask.key}: {float(recording.turns):+.2f} turns, stood {float(recording.apart):.2f}, " &
            &"strain {recording.strain:.2f} of {recording.tried.len} tried"
      else: &"{ask.key}: {float(twin.turns):+.2f} turns, no pose holds"
    if twin.is_reflected: result.note &= ", kept to mirror"
    result.text = bodyOfSweep(recording, ask.key, (if twin.is_reflected: ask.key else: ""))
  else:
    let
      cut = SHOWN[job.cut]
      links = cut.toLinks
      recording =
        shown(HUMAN, cut.band, links, cut.name, is_away = cut.is_away, swan = sweptSwan(links))
    result.note =
      &"{cut.name}, {LUT_WORD_BY_BAND[cut.band]}: stood {float(recording.apart):.2f}, " &
          &"{recording.stills.len} moments, {float(recording.turns):.2f} {recording.why}"
    result.text = bodyOfSweep(recording)


proc stampRig*(): string =
  ## Stamp recording carries: physics, this verb, and every job.
  ##   Sweep job names only its place in `SHOWN`, and `SHOWN` is in this verb's source.
  stampRecording(currentSourcePath(), jobs().mapIt($it))


func assembleRig*(stamp: string, texts: seq[string]): string =
  ## Assemble whole recording as file keeps it: stamp, rig's measures, then each job's text.
  # Join head, sweeps, then stills, in order of jobs.
  let
    cuts = texts[0..<SHOWN.len]
    stills = texts[SHOWN.len..^1]
  var head: seq[string]
  head.add "\"stamp\":\"" & stamp & "\""
  head.add "\"upper\":" & toFigure(float(HUMAN.upper))
  head.add "\"fore\":" & toFigure(float(HUMAN.fore))
  head.add "\"hand\":" & toFigure(float(HUMAN.hand))
  head.add "\"dofs\":" & toJsonArray(Dof)
  head.add "\"marks\":" & toJsonArray(Mark)
  head.add "\"sweeps\":[\n" & cuts.join(",\n") & "]"
  head.add "\"stills\":[\n" & stills.join(",\n") & "]"
  "{" & head.join(",\n") & "}\n"
