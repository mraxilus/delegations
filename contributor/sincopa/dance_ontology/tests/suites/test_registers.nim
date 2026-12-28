## Hold registers and counts of small board to data sheet of its chip, `DocID030071` Rev 3.
##   Those of older Nano are held to data sheet of its own, `DocID025715` Rev 3.

{.experimental: "strictFuncs".}

import std/[math, options, random, tables, unittest]

import ../../boards/[registers, registers_nano]
import ../../capture/packets
import ../../simulation/vector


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



suite "Internal: Registers of older Nano":
  test "chip reads both instruments 238 times each second over full ranges":
    check READS_NANO.toTable == {
      0x22'u8: 0b0_1_0_0_0_1_0_0'u8,  # Table 72-73: whole counts, next register.
      0x20'u8: 0b100_01_0_00'u8,  # Table 66-68: 238 Hz, 16 weights.
      0x10'u8: 0b100_11_0_11'u8,  # Table 44-47: 238 Hz, 2,000 degrees per second, widest band.
    }.toTable
    check READS_NANO[^1].register == 0x10  # Section 3.1: writing turn last starts both.
    check FORGETS_NANO == (0x22'u8, 0b0000_0101'u8)  # Table 73
    check IDENTITY_NANO == (0x0F'u8, 0b0110_1000'u8)  # Section 7.11
    check STATE_NANO == 0x17 and IS_NEW_NANO == 0b10  # Section 7.18: new turn.
    check FIRST_TURN_NANO == 0x18 and FIRST_PULL_NANO == 0x28  # Section 7.19, 7.31.


  test "each count of older chip comes out as turn and pull that it means, or as end of range":
    const none_read = default(array[BYTES_AXES, uint8])
    for k, sign in [1.0, -1.0, 1.0]:  # Second axis of chip points other way.
      for count in int16.low..int16.high:
        var axes = none_read
        axes[2*k] = uint8(cast[uint16](count) and 0xFF)
        axes[2*k+1] = uint8(cast[uint16](count) shr 8)
        let
          (turn, pull) = (toReading(axes, none_read), toReading(none_read, axes))
          meant = sign * float(count) * STEP_CHIP
          weights = sign * float(count) * 0.732 / 1000.0  # Table 3.
          turned = float(turn.turn[k]) * LEAST_PACKET
        if abs(meant) < degToRad(1999.9): check abs(turned - meant) <= 0.501 * LEAST_PACKET
        elif abs(meant) > degToRad(2000.1):
          check turn.turn[k] == (if meant > 0.0: int16.high else: int16.low)
        if abs(weights) < 15.999:
          check abs(float(pull.pull[k]) * 16.0 / 32768.0 - weights) <= 0.501 * 16.0 / 32768.0
        elif abs(weights) > 16.001:
          check pull.pull[k] == (if weights > 0.0: int16.high else: int16.low)
        for other in 0..2:
          if other != k: check turn.turn[other] == 0 and pull.pull[other] == 0
        check turn.pull == [0'i16, 0, 0] and pull.turn == [0'i16, 0, 0]


  test "no axis of older chip takes that of other":
    let
      both = bytes([100'i16, -200, 300], [1000'i16, -2000, 3000])
      read = toReading(
        [both[0], both[1], both[2], both[3], both[4], both[5]],
        [both[6], both[7], both[8], both[9], both[10], both[11]])
    check read.turn == [115'i16, 229, 344]  # Second one is turned over.
    check read.pull == [1499'i16, 2998, 4497]


  test "turn of older chip carries its pull along, as body that turns under its weight does":
    # Seen from above, `y` of chip lies clockwise of its `x`, and `z` points up (Figure 1).
    const
      axes: array[3, Vector] = [(1.0, 0.0, 0.0), (0.0, -1.0, 0.0), (0.0, 0.0, 1.0)]
      seconds = 0.01
    var rng = initRand(2061)
    for _ in 0..<200:
      let
        turn: Vector = (rng.rand(-6.0..6.0), rng.rand(-6.0..6.0), rng.rand(-6.0..6.0))
        up = (rng.gauss(), rng.gauss(), rng.gauss()).unit.get * 9.80665
        later = up - cross(turn, up) * seconds  # Way that stands still turns back in body.
      func read(turn, pull: Vector): Reading =
        ## Take turn and pull through chip whose axes lie so.
        var counts: array[2, array[3, int16]]
        for k, axis in axes:
          counts[0][k] = int16(round(dot(turn, axis) / STEP_CHIP))
          counts[1][k] = int16(round(dot(pull, axis) / 9.80665 * 1000.0 / 0.732))
        let both = bytes(counts[0], counts[1])
        var halves: array[2, array[BYTES_AXES, uint8]]
        for at, value in both: halves[at div BYTES_AXES][at mod BYTES_AXES] = value
        toReading(halves[0], halves[1])
      let
        (first, second) = (read(turn, up), read(turn, later))
        told = first.pull.toPull - cross(first.turn.toTurn, first.pull.toPull) * seconds
      check norm(told - second.pull.toPull) < 0.03
