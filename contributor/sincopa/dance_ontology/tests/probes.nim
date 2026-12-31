## Do once what somebody waits on this project for, so `koch check-costs` can count it.
##
##   |--------------|---------------------------------------------------------------------|
##   | Probe        | Who waits, and for what                                             |
##   |--------------|---------------------------------------------------------------------|
##   | drawMap      | reader of Explorer, for overview once move has landed               |
##   | drawSpokes   | same reader, for close drawing once they click move                 |
##   | settlePose   | whoever lays dance out, for one pose of couple                      |
##   | settleWindow | whoever films dance, for two seconds of one arm off every source    |
##   | followBand   | same, for band that says how it stood                               |
##   | readPacket   | page that records, for each packet: four bands send some 55 each    |
##   |              |     second                                                          |
##   |--------------|---------------------------------------------------------------------|
##
##   Each probe takes slow case of its kind, and same input in each run.
##     Formulas give that input, since probe reads no path, time or random number.
##   Cost: page runs in JavaScript, and count is of C. So what is dear in page alone stays unseen.
##   Cost: match of film to song stays out, since half minute of sound would take count minutes.
##     Whole plays and maps of couple stay out as well: they take minutes themselves.

{.experimental: "strictFuncs".}

import std/[math, options]

import pkg/tallier/probes

from ../src/dance_ontology import fromKey, Motion, moves, renderMap, renderSpokes
import ../capture/[attitudes, poses]
import ../capture/packets except Reading
from ../capture/motions import Instrument
import ../couple/[ask, braid, settle, turn]
import ../couple/figure except Bone, Part, place
import ../simulation/vector


type Part {.pure.} = enum  #  Define arm of one dancer, and hand of other that it holds.
  Shoulder, Elbow, Hand, Held


const  #  Fix what probes read.
  SOURCE = "-r."  ## Name frame that couple hold, by its key: its drawing of ways out is longest.
  MOMENTS = 21  ## Settle two seconds of ten moments each, as window of couple holds.
  READINGS = 1_000  ## Follow band for five seconds.
  STEP = 0.005  ## Read band each so many seconds.
  WEIGHT = 9.80665  ## Pull band up by so much at rest, in metres per second squared.
  BONES = [
    Bone[Part](base: Part.Shoulder, tip: Part.Elbow, length: 0.29),
    Bone[Part](base: Part.Elbow, tip: Part.Hand, length: 0.31)]
  SOLIDS = [
    Solid[Part](base: Part.Elbow, tip: Part.Hand, thick: 0.04),
    Solid[Part](base: Part.Shoulder, tip: Part.Held, thick: 0.10)]
  FOOTINGS = [Footing[Part](
    feet: [Part.Shoulder, Part.Held],
    shares: [Part.Shoulder: 0.0, Part.Elbow: 0.7, Part.Hand: 0.3, Part.Held: 0.0])]
    ## Balance arm as if it were dancer, so that balance pulls as well.
  CAMERAS: array[2, Vector] = [(0.0, -4.0, 1.4), (4.0, 0.0, 1.4)]
  TURNED = 1.25 * PI  ## Turn follow so far: of half, five eighths and whole turn, it took longest.
  CHAIN: Hold = [some(Side.Right), some(Side.Left)]  ## Join both hands, each to one across.


var FOUND = 0.0  ## Add up what probes found, so compiler drops none; mutable since they write it.



#[ Inputs ]#

func placed(moment: int): array[Part, Vector] =
  ## Say where arm that swings stands at one moment of window.
  let
    turn = 0.8 * sin(0.3 * float(moment))
    bend = turn + 0.5 + 0.4 * cos(0.2 * float(moment))
  result[Part.Shoulder] = (0.0, 0.0, 1.4)
  result[Part.Elbow] =
    result[Part.Shoulder] + (cos(turn), sin(turn), 0.0) * BONES[0].length
  result[Part.Hand] = result[Part.Elbow] + (cos(bend), sin(bend), 0.0) * BONES[1].length
  result[Part.Held] = result[Part.Hand] + (0.0, 0.0, 0.05)


proc window(): Window[Part] =
  ## Open window in which model guesses arm decimetre off, and every source speaks of it.
  result = initWindow(
    MOMENTS, BONES, cameras = 2, straps = [1], pairs = [[Part.Hand, Part.Held]], solids = SOLIDS,
    aparts = [[0, 1]], footings = FOOTINGS)
  for i in 0..<MOMENTS:
    let places = placed(i)
    var row: Row[Part, 3]
    for part, at in places:
      row[part] = some(Reading[3](
        trust: toTrust(0.07), value: [float32(at.x + 0.1), float32(at.y - 0.1), float32(at.z)]))
    result.guess(i, row)
    for camera, at in CAMERAS:
      var sights: array[Part, Sight]
      for part, place in places:
        sights[part] = Sight(at: at, way: (place - at).unit.get, chance: 0.9)
      result.see(camera, i, sights)
    result.point(0, i, (places[Part.Hand] - places[Part.Elbow]).unit)
    result.join(0, i, 0.95)
    if i in 1..MOMENTS - 2:
      result.feel(Part.Hand, i, some(
        placed(i-1)[Part.Hand] + placed(i+1)[Part.Hand] - places[Part.Hand] * 2.0))


proc motion(): Stream[Instrument, 3] =
  ## Let band read slow swing about two axes, with weight that leans as it turns.
  result = initStream[Instrument, 3](READINGS, toSpan(0.05))
  for i in 0..<READINGS:
    let
      t = float(i) * STEP
      lean = 0.6 * sin(1.5 * t)
    var sample = Sample[Instrument, 3](at: Tick(0) + toSpan(t))
    sample.row[Instrument.Turn] = some(Reading[3](
      trust: toTrust(0.05), value: [float32(0.9 * cos(1.5 * t)), 0.0, float32(sin(2.0 * t))]))
    sample.row[Instrument.Pull] = some(Reading[3](
      trust: toTrust(0.4),
      value: [0.0, float32(WEIGHT * sin(lean)), float32(WEIGHT * cos(lean))]))
    doAssert result.add(sample) == Adding.Added, "Band must take each reading."


func packed(): Bytes =
  ## Pack fullest packet that band sends.
  var packet = Packet(
    sequence: 70_000, tick: 4_000_000_000'u64, span: 70_000, count: READINGS_MOST,
    tick_levels: 4_000_010_000'u64, count_levels: LEVELS_MOST)
  for i in 0..<READINGS_MOST:
    for k in 0..2:
      packet.readings[i].turn[k] = int16(300 * i * (k + 1))
      packet.readings[i].pull[k] = int16(2_000 - 90 * i * (k + 1))
  for i in 0..<LEVELS_MOST: packet.levels[i] = byte(60 + 5 * i)
  packet.pack



#[ Probes ]#

let  #  Lay inputs out before any probe runs, so none counts them.
  FRAME = SOURCE.fromKey.get
  MOTION_BAND = motion()
  PACKET = packed()
var  #  Hold what solvers write; mutable since they work in place.
  WINDOW = window()
  DESK: Desk
  FIGURE = initFigure(CHAIN)
  ASK = Ask(hold: CHAIN, level: [Level.Above, Level.Above]).turnedBy(Dancer.Follow, TURNED)
let POSE = laid(ASK, layout(ASK, 0))


proc drawMap() {.apart.} = FOUND += float(renderMap(some(FRAME), Motion.Arriving).len)
  ## Draw whole map, as Explorer does once move has landed.


proc drawSpokes() {.apart.} =
  ## Draw frame and every way out of it, as Explorer does once person clicks one of them.
  FOUND += float(renderSpokes(FRAME, Motion.Leaving, some(FRAME.moves[0].to)).len)


proc settlePose() {.apart.} = FOUND += DESK.settle(FIGURE, ASK.guide, POSE, POSE).cost
  ## Settle couple who hold both hands above, over half turn round, from way they are laid out.


proc settleWindow() {.apart.} = WINDOW.settle
  ## Settle one arm through two seconds, as whole couple is settled for each moment of film.


proc followBand() {.apart.} = FOUND += float(MOTION_BAND.stretches[0].attitudes.len)
  ## Say how band stood at each reading, forth and back.


proc readPacket() {.apart.} =
  ## Take packet apart, as page that records does for each one.
  let packet = PACKET.data.toOpenArray(0, PACKET.len - 1).unpack
  FOUND += float(packet.get.count)


proc main() =
  ## Run each probe once, and leave by failure where one finds nothing.
  template run(probe: untyped) =
    ## Run probe, and hold it to have found something.
    let before = FOUND
    probe()
    if FOUND <= before: quit "Probe `" & astToStr(probe) & "` must find something."
  run drawMap
  run drawSpokes
  run settlePose
  run followBand
  run readPacket
  settleWindow()
  if WINDOW[0][Part.Hand].isNone: quit "Window must hold hand once it is settled."


main()
