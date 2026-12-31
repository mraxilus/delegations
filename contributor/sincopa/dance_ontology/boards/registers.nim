## Set motion chip `LSM6DS3TR-C` by its registers, and read its counts as packet holds them.
##
##   Nothing here talks to chip, so tests hold each value to data sheet of its maker.
##   Pin that says that reading is ready stays high until reading is fetched, as chip is born.
##     Rejected: pulse of 75 us, which can end before processor looks at pin.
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


type Setting* = tuple[register, value: uint8]  ## Define what one register of chip is set to.

const  #  Name chip on its wire, and set it.
  ADDRESS* = 0x6A'u8  ## Reach chip by this on its wire.
  IDENTITY*: Setting = (0x0F'u8, 0x6A'u8)  ## Tell chip by this answer.
  FORGETS*: Setting = (0x12'u8, 0x01'u8)  ## Let chip forget what band that slept had set.
  FIRST_COUNT* = 0x22'u8  ## Read counts from this register on.
  READS*: array[4, Setting] = [
    (0x12'u8, 0x44'u8),  # Change both bytes of count at once, and go on from register to register.
    (0x0D'u8, 0x02'u8),  # Raise first pin as gyroscope has reading.
    (0x10'u8, 0x54'u8),  # Read pull 208 times each second, up to 16 times weight.
    (0x11'u8, 0x5C'u8),  # Read turn 208 times each second, up to 2,000 degrees per second.
  ]
    ## Set chip to read motion.
  FEELS*: array[8, Setting] = [
    (0x0D'u8, 0x00'u8),  # Raise first pin for no reading.
    (0x11'u8, 0x00'u8),  # Let gyroscope rest, since it draws most.
    (0x10'u8, 0x60'u8),  # Read pull 416 times each second, up to twice weight, as taps need.
    (0x58'u8, 0x8E'u8),  # Feel taps along each axis.
    (0x59'u8, 0x08'u8),  # Take jolt of half weight as tap.
    (0x5A'u8, 0x8F'u8),  # Let second tap come within 0.6 s of first.
    (0x5B'u8, 0x80'u8),  # Tell two taps from one.
    (0x5E'u8, 0x08'u8),  # Raise first pin at two taps.
  ]
    ## Set chip to feel two taps, and nothing else.

const  #  Read counts.
  BYTES_READING* = 12  ## Read so many bytes of chip for each reading.
  STEP_TURN = 0.07  ## Read one count of chip as so many degrees per second.
  SCALE_TURN* = STEP_TURN / (RANGE_TURN / 32768.0)  ## Turn count of chip into one of packet.


func toCount*(low, high: uint8): int16 = cast[int16](uint16(low) or (uint16(high) shl 8))
  ## Read count off its two bytes.


func scaled*(count: int16, scale: float): int16 =
  ## Get count of packet, which stands at end of its range where limb was faster.
  let scaled = round(float(count) * scale)
  if scaled >= float(int16.high): int16.high
  elif scaled <= float(int16.low): int16.low
  else: int16(scaled)


func toReading*(bytes: array[BYTES_READING, uint8]): Reading =
  ## Read both instruments off bytes of chip.
  for k in 0..2:
    result.turn[k] = toCount(bytes[2*k], bytes[2*k+1]).scaled(SCALE_TURN)
    result.pull[k] = toCount(bytes[2*k+6], bytes[2*k+7])
