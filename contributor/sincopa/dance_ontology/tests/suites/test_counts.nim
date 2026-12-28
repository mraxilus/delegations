## Hold counts of small board to degrees and weights that its chip means by them.

{.experimental: "strictFuncs".}

import std/[math, unittest]

import ../../boards/counts
import ../../capture/packets


const
  STEP_CHIP = degToRad(0.07)  ## Read one count of chip as so many radians per second.
  LEAST_PACKET = degToRad(2000.0 / 32768.0)  ## Read one count of packet so.


func bytes(turn, pull: array[3, int16]): array[BYTES_READING, uint8] =
  ## Write counts as chip gives them: turn first, and low byte before high one.
  for k in 0..2:
    for (at, count) in [(2 * k, turn[k]), (2 * k + 6, pull[k])]:
      result[at] = uint8(cast[uint16](count) and 0xFF)
      result[at+1] = uint8(cast[uint16](count) shr 8)


suite "Internal: Counts":
  test "each count of chip comes out as turn that it means, or as end of range":
    for count in int16.low..int16.high:
      let
        turn = bytes([count, 0, 0], [0'i16, 0, 0]).toReading.turn
        meant = float(count) * STEP_CHIP
      if abs(meant) < degToRad(1999.9):
        check abs(turn.toTurn.x - meant) <= 0.501 * LEAST_PACKET
      elif abs(meant) > degToRad(2000.1): check turn[0] in [int16.low, int16.high]
      check turn[1] == 0 and turn[2] == 0


  test "pull keeps its counts, and no axis takes that of other":
    let read = bytes([100'i16, -200, 300], [1'i16, -2, 32767]).toReading
    check read.pull == [1'i16, -2, 32767]
    check read.turn == [115'i16, -229, 344]
