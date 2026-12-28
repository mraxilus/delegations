## Read counts of motion chip `LSM6DS3TR-C` off its bytes, as packet holds them.
##
##   Chip gives turn before pull, each count as low byte and then high one.
##   Packet counts turn by 2,000 degrees each second over 32,768 counts (`capture/packets`).
##     This chip counts by 0.07 degrees each second, so its counts are made larger by 1.147.
##       Its own range ends at 2,293 then, and what packet cannot hold stands at end of range.
##       Reader takes such one as none, since limb was faster than packet says.
##     Cost: count is off by half of its step at most, where chip itself is off by many.
##   Pull has same step in both, 16 times weight over 32,768 counts.

{.experimental: "strictFuncs".}

import std/math

import ./gathering


const
  BYTES_READING* = 12  ## Read so many bytes of chip for each reading.
  STEP_TURN = 0.07  ## Read one count of chip as so many degrees per second.
  SCALE_TURN = STEP_TURN / (RANGE_TURN / 32768.0)  ## Turn count of chip into one of packet.


func toCount(low, high: uint8): int16 = cast[int16](uint16(low) or (uint16(high) shl 8))
  ## Read count off its two bytes.


func toCountTurn(count: int16): int16 =
  ## Get count of packet, which stands at end of its range where limb was faster.
  let scaled = round(float(count) * SCALE_TURN)
  if scaled >= float(int16.high): int16.high
  elif scaled <= float(int16.low): int16.low
  else: int16(scaled)


func toReading*(bytes: array[BYTES_READING, uint8]): Reading =
  ## Read both instruments off bytes of chip.
  for k in 0..2:
    result.turn[k] = toCount(bytes[2*k], bytes[2*k+1]).toCountTurn
    result.pull[k] = toCount(bytes[2*k+6], bytes[2*k+7])
