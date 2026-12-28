## Hold registers and counts of small board to data sheet of its chip, `DocID030071` Rev 3.

{.experimental: "strictFuncs".}

import std/[math, tables, unittest]

import ../../boards/registers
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


func toTable(settings: openArray[Setting]): Table[uint8, uint8] =
  ## Get value that each register is left with, once settings were made in order.
  for setting in settings: result[setting.register] = setting.value


suite "Internal: Registers":
  test "chip reads both instruments 208 times each second over full ranges, and says so on pin":
    check READS.toTable == {
      0x10'u8: 0b0101_01_0_0'u8,  # Table 51-52: 208 Hz, 16 weights.
      0x11'u8: 0b0101_11_0_0'u8,  # Table 54-55: 208 Hz, 2,000 degrees per second.
      0x12'u8: 0b0_1_0_0_0_1_0_0'u8,  # Table 56-57: whole counts, high pin, next register.
      0x0D'u8: 0b0000_0010'u8,  # Table 45-46: gyroscope alone on first pin.
    }.toTable
    check 0x0B'u8 notin READS.toTable  # Table 44: pin then stays high until reading is fetched.
    check FORGETS == (0x12'u8, 0b0000_0001'u8)  # Table 57
    check IDENTITY == (0x0F'u8, 0b0110_1010'u8)  # Table 49
    check FIRST_COUNT == 0x22  # Section 9.29: turn along x, low byte.


  test "chip that sleeps feels two taps along any axis, and nothing else":
    let left = FEELS.toTable
    check left == {
      0x0D'u8: 0'u8,  # Table 46: no reading on first pin.
      0x11'u8: 0'u8,  # Table 55: gyroscope is off.
      0x10'u8: 0b0110_00_0_0'u8,  # Table 51-52: 416 Hz, 2 weights.
      0x58'u8: 0b1_00_0_111_0'u8,  # Table 183-184: taps, each axis, no latch.
      0x59'u8: 0b0_00_01000'u8,  # Table 185-186: eight parts in 32 of range.
      0x5A'u8: 0b1000_11_11'u8,  # Table 188-189: gap, quiet and shock.
      0x5B'u8: 0b1_0_000000'u8,  # Table 190-191: two taps too.
      0x5E'u8: 0b0000_1000'u8,  # Table 197-198: two taps on first pin.
    }.toTable
    check 2.0 * float(left[0x59]) / 32.0 == 0.5  # Table 186: half of weight.
    check abs(32.0 * float(left[0x5A] shr 4) / 416.0 - 0.6) < 0.02  # Table 189: seconds of gap.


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
