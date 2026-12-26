## Lead couple from state to state with no jump: half turns and changes of height, moment by moment.
##
##   State has pose where passages into it end, and passages out of it start: its station.
##     Map finds each turn from whatever pose is easiest there, so two turns of it rarely meet.
##     State whose two connections lie over each other in more ways has station for each way.
##       Nothing here says whether couple who stand still can go from one such way to other.
##     State that is its own twin has pose of its station and twins of that pose.
##       So pose is named by station and change together (`Place`), and never by state alone.
##   Passage is kept in state that map asks, and played through change that couple are seen by
##       (`twin`), forward or back.  So one file serves all four twins of state, and both ways.
##   File keeps poses to millimetre, since they are looked at, and laws prove them as kept.
##     Search that finds them takes minutes (`join`), so file is made by instrument.
##   This module searches nothing, so script of page holds no solver: compiler leaves out what
##       nothing calls.  Nothing checks that.

{.experimental: "strictFuncs".}

import std/[base64, json, math, sequtils, strformat, strutils]

import ./[ask, figure, states, twin]


type
  Station* = object  ## Define pose of state, where its two connections lie one way over each other.
    state*: State  ## Hold state as map asks it.
    crossing*: int  ## Say how its two connections cross, from above.
    pose*: Pose

  Kind* {.pure.} = enum  ## Define what couple do on passage.
    Turn, Rise

  Passage* = object  ## Define way from one station to other, in terms of state that it starts from.
    first*, last*: int  ## Name both stations by their place.
    twin*: Twin  ## Hold change that last station is seen through at its end.
    kind*: Kind
    who*: Dancer  ## Name dancer who turns.
    way*: int  ## Hold which way: 1 is anticlockwise, and -1 is clockwise.
    link*: Side  ## Name connection that rises, by hand of lead.
    poses*: seq[Pose]
    shares*: seq[float]  ## Hold how much of its half turn is done at each moment.

  Passages* = object  ## Define all stations, and what joins them.
    stations*: seq[Station]
    ways*: seq[Passage]

  Place* = object  ## Define where couple are: station, and change that they are seen through.
    station*: int
    twin*: Twin

  Choice* = object  ## Define what couple can do from place, as it is seen there.
    passage*: int
    is_back*: bool  ## Say whether passage is played from its end.
    kind*: Kind
    who*: Dancer
    way*: int  ## Hold which way dancer turns, or 1 for rise and -1 for its way down.
    link*: Side

  Placing* = object  ## Define how couple stand at one moment, as page shows them.
    ##   Turns of two passages in row may differ by whole turns, so none is drawn between them.
    pose*: Pose
    turned*: array[Dancer, float]

const  #  Pack poses, and write them.
  PER_METRE = 1000.0  ## Keep numbers in thousandths: millimetres, and milliradians at waists.
  STEP_MOST = 127  ## Write step up to this in one byte, and further one in several.
  WIDTH_LINE = 76  ## Break packed poses so that line of file keeps to its limit.


func state*(passages: Passages, place: Place): State =
  ## Say which state couple are in.
  passages.stations[place.station].state.seen(place.twin)


func hold*(passages: Passages, place: Place): Hold = passages.state(place).hold
  ## Say which hands are joined there.


func moment*(passages: Passages, place: Place): Placing =
  ## Stand couple in station.
  let station = passages.stations[place.station]
  Placing(
    pose: station.pose.seen(station.state.hold, place.twin),
    turned: station.state.toAsk.turned.seen(place.twin),
  )


func frame(passage: Passage; place: Place; is_back: bool): Twin =
  ## Say through which change passage is seen, whose one end couple stand in.
  if is_back: place.twin.then(passage.twin) else: place.twin


func choices*(passages: Passages, place: Place): seq[Choice] =
  ## List what couple can do from place, each once.
  ##   One turn, or one way down, may stand here more than once, since it can end otherwise.
  for i, passage in passages.ways:
    for is_back in [false, true]:
      if (if is_back: passage.last else: passage.first) != place.station: continue
      let
        twin = passage.frame(place, is_back)
        hold = passages.stations[passage.first].state.hold
        sense = if is_back: -1 else: 1
      var choice = Choice(passage: i, is_back: is_back, kind: passage.kind)
      case passage.kind
      of Kind.Turn:
        choice.who = passage.who.seen(twin)
        choice.way = (sense * passage.way).seenWay(twin)
      of Kind.Rise:
        choice.link = passage.link.seen(hold, twin)
        choice.way = sense
      result.add choice


func target*(passages: Passages; place: Place; choice: Choice): Place =
  ## Say where choice leads.
  let
    passage = passages.ways[choice.passage]
    twin = passage.frame(place, choice.is_back)
  if choice.is_back: Place(station: passage.first, twin: twin)
  else: Place(station: passage.last, twin: twin.then(passage.twin))


func played*(passages: Passages; place: Place; choice: Choice): seq[Placing] =
  ## Lay out moments of choice, from place that couple stand in.
  let
    passage = passages.ways[choice.passage]
    twin = passage.frame(place, choice.is_back)
    state = passages.stations[passage.first].state
  for i in 0..passage.poses.high:
    let k = if choice.is_back: passage.poses.high - i else: i
    var turned = state.toAsk.turned
    if passage.kind == Kind.Turn:
      turned[passage.who] += PI * float(passage.way) * passage.shares[k]
    result.add Placing(
      pose: passage.poses[k].seen(state.hold, twin), turned: turned.seen(twin))



#[ File ]#

func rounded*(pose: Pose): Pose =
  ## Round pose as file keeps it.
  for q in 0..<SIZE: result[q] = round(pose[q] * PER_METRE) / PER_METRE


func packed(poses: seq[Pose]): string =
  ## Write each number as step from moment before, byte by byte.
  ##   Bytes at both ends of range say that step goes on, so no step is too long.
  var last: array[SIZE, int]
  for pose in poses:
    for q in 0..<SIZE:
      let number = int(round(pose[q] * PER_METRE))
      var step = number - last[q]
      last[q] = number
      while abs(step) >= STEP_MOST:
        result.add chr(STEP_MOST + sgn(step) * STEP_MOST)
        step -= sgn(step) * STEP_MOST
      result.add chr(STEP_MOST + step)


func unpacked(text: string): seq[Pose] =
  ## Read poses back.
  var
    last: array[SIZE, int]
    at = 0
  while at < text.len:
    var pose: Pose
    for q in 0..<SIZE:
      while true:
        let step = ord(text[at]) - STEP_MOST
        inc at
        last[q] += step
        if abs(step) < STEP_MOST: break
      pose[q] = float(last[q]) / PER_METRE
    result.add pose


func toLines(poses: seq[Pose]): string =
  ## Write poses as list of short strings.
  let text = encode(poses.packed)
  var lines: seq[string]
  for at in countup(0, text.high, WIDTH_LINE):
    lines.add "\"" & text[at..min(text.high, at + WIDTH_LINE - 1)] & "\""
  "[\n   " & lines.join(",\n   ") & "]"


func toJson*(passages: Passages): string =
  ## Write every station and every passage.
  var stations, ways: seq[string]
  for station in passages.stations:
    stations.add &"  {{\"state\": \"{station.state.name}\",\n   " &
      &"\"crossing\": {station.crossing}, \"pose\": " & @[station.pose].toLines & "}"
  for passage in passages.ways:
    var said: string
    case passage.kind
    of Kind.Turn: said = &"\"who\": {ord(passage.who)}, \"way\": {passage.way}"
    of Kind.Rise: said = &"\"link\": {ord(passage.link)}"
    var shares: seq[string]
    for at in countup(0, passage.shares.high, 15):
      shares.add passage.shares[at..min(passage.shares.high, at + 14)]
        .mapIt($int(round(it * PER_METRE))).join(", ")
    ways.add &"  {{\"first\": {passage.first}, \"last\": {passage.last}, " &
      &"\"twin\": {ord(passage.twin)}, {said},\n   \"shares\": [" &
      shares.join(",\n   ") & "],\n   \"poses\": " & passage.poses.toLines & "}"
  "{\"stations\": [\n" & stations.join(",\n") & "],\n \"ways\": [\n" & ways.join(",\n") & "]}\n"


proc readPassages*(text: string): Passages =
  ## Read stations and passages that file keeps.
  let
    whole = text.parseJson
    asked = states.states()
    names = asked.mapIt(it.name)
  func toText(lines: JsonNode): string =
    ## Join strings that packed poses were broken into.
    for line in lines: result.add line.getStr
    result = result.decode
  for row in whole["stations"]:
    let at = names.find(row["state"].getStr)
    doAssert at >= 0, &"Station stands in state of map; got `{row[\"state\"].getStr}`."
    result.stations.add Station(
      state: asked[at],
      crossing: row["crossing"].getInt,
      pose: row["pose"].toText.unpacked[0],
    )
  for row in whole["ways"]:
    var passage = Passage(
      first: row["first"].getInt,
      last: row["last"].getInt,
      twin: Twin(row["twin"].getInt),
      kind: (if row.hasKey("who"): Kind.Turn else: Kind.Rise),
      poses: row["poses"].toText.unpacked,
      shares: row["shares"].getElems.mapIt(float(it.getInt) / PER_METRE),
    )
    if passage.kind == Kind.Turn:
      (passage.who, passage.way) = (Dancer(row["who"].getInt), row["way"].getInt)
    else: passage.link = Side(row["link"].getInt)
    doAssert passage.poses.len == passage.shares.len,
      &"Each moment has its share of turn; got `{passage.shares.len}` for `{passage.poses.len}`."
    result.ways.add passage
