## Hold picture of last seconds to what packets told: highest of each column, and nothing older.

{.experimental: "strictFuncs".}

import std/[options, unittest]

import ../../boards/gathering
import ../../recorder/[stand_ins, strips]
import ../../simulation/vector


const SECONDS = 25  ## Let band read so long: more than strip holds.


iterator packets(band, awake, count: int): Packet =
  ## Walk packets of stand-in that read so many times, first of them at this microsecond.
  var gathering: Gathering
  for number in 0..<count:
    let micros = uint32(awake + number * MICROS_READING)
    if number mod (RATE div RATE_LEVEL) == 0:
      gathering.add(level(band, number div (RATE div RATE_LEVEL)), micros)
    let packet = gathering.add(reading(band, number), micros)
    if packet.len > 0: yield packet.data.toOpenArray(0, packet.len - 1).unpack.get


func column(micros: int): int = micros div MICROS_COLUMN
  ## Find column in which moment falls.


suite "Internal: Strips":
  test "each column holds highest that packets told of its time, and strip ends with newest":
    for band in 0..3:
      var
        strip: Strip
        told = 0
      for packet in packets(band, MICROS_AWAKE, SECONDS * RATE):
        strip.add packet
        told += packet.count
      let newest = column(MICROS_AWAKE + (told - 1) * MICROS_READING)
      var turns: array[COLUMNS, float32]
      for number in 0..<told:
        let back = newest - column(MICROS_AWAKE + number * MICROS_READING)
        if back < COLUMNS:
          turns[back] = max(turns[back], float32(norm(reading(band, number).turn.toTurn)))
      var seen = 0
      for back in 0..<COLUMNS:
        check strip[back].turn == turns[back]
        if strip[back].level > 0: inc seen
      check seen > COLUMNS - 10


  test "band that woke anew starts its strip anew, and one that is new shows nothing before it":
    var strip: Strip
    check strip[0] == Column() and strip[COLUMNS-1] == Column()
    for packet in packets(0, 60_000_000, 10 * RATE): strip.add packet
    check strip[COLUMNS-20].turn > 0
    for packet in packets(0, MICROS_AWAKE, RATE): strip.add packet
    check strip[5].turn > 0
    check strip[60] == Column()  # Band had not read yet, 1.5 s before its newest reading.
    check strip[COLUMNS] == Column()
