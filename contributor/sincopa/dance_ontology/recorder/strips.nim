## Hold last seconds of one band as columns of picture: how fast limb turned, how loud room was.
##
##   Column is 25 ms: five readings of motion, and two or three of loudness.
##     It keeps highest of each, so clap or jerk shows however short it was.
##   Columns are ring, so nothing moves in memory as time goes on, and nothing is allocated.
##   Hot path: each packet touches its own columns alone, some four of them.

{.experimental: "strictFuncs".}

import ../capture/packets
import ../simulation/vector


const
  COLUMNS* = 400  ## Hold so many columns: ten seconds.
  MICROS_COLUMN* = 25_000  ## Take so many microseconds to column.
  STEP_LEVEL = 10_000  ## Take so many microseconds from one level to next.


type
  Column* = object  ## Define highest that one column saw.
    turn*: float32  ## Hold how fast limb turned, in radians per second.
    level*: uint8  ## Hold how loud room was, in half decibels over nought.

  Strip* = object  ## Define last seconds of band.
    newest: int  ## Hold number of newest column since board woke; nought where none is.
    columns: array[COLUMNS, Column]


func goTo(strip: var Strip, number: int): bool =
  ## Open columns up to this one, and say whether it still stands in strip.
  ##   Band that woke anew counts from nought, so its strip starts anew too.
  if number < strip.newest - 2 * COLUMNS: strip = Strip()
  if number > strip.newest:
    for late in max(strip.newest + 1, number - COLUMNS + 1)..number:
      strip.columns[late mod COLUMNS] = Column()
    strip.newest = number
  number > strip.newest - COLUMNS


func add*(strip: var Strip, packet: Packet) =
  ## Put what packet tells into its columns.
  for i in 0..<packet.count:
    let
      along = if packet.count > 1: float(i) / float(packet.count - 1) else: 0.0
      number = int((float(packet.tick) + along * float(packet.span)) / MICROS_COLUMN) + 1
    if not strip.goTo(number): continue
    template turn: untyped = strip.columns[number mod COLUMNS].turn
      ## Alias turn of column, which reading may raise.
    turn = max(turn, float32(norm(packet.readings[i].turn.toTurn)))
  for i in 0..<packet.count_levels:
    let number = int(float(packet.tick_levels + uint64(i * STEP_LEVEL)) / MICROS_COLUMN) + 1
    if not strip.goTo(number): continue
    template level: untyped = strip.columns[number mod COLUMNS].level
      ## Alias level of column, which one that was heard may raise.
    level = max(level, packet.levels[i])


func `[]`*(strip: Strip, back: int): Column =
  ## Read column so many before newest one; empty where band was not awake yet.
  if back in 0 ..< min(COLUMNS, strip.newest): strip.columns[(strip.newest - back) mod COLUMNS]
  else: Column()
