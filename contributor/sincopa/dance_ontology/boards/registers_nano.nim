## Set motion chip `LSM9DS1` of older Nano by its registers, and read its counts as packet has them.
##
##   Nothing here talks to chip, so tests hold each value to data sheet of its maker.
##   No wire leads from pin of chip to processor, so band asks chip whether it has new reading.
##   Chip reads 238 times each second: next slower rate of both instruments is 119, too few.
##     Cost: packet of fifteen readings spans 63 ms, so radio carries fifth more than of others.
##   It counts turn as small board does (`registers`), so same scale serves.
##   It counts pull by 0.732 thousandths of weight, where packet counts by half of 0.977.
##     So its counts are made larger by half, and pull past 16 weights stands at end of range.
##   Its axes are left-handed (`DocID025715`, Figure 1), and all else here is right-handed.
##     So `y` of both instruments is turned over, or each turn would count other way round.

{.experimental: "strictFuncs".}

import ./[gathering, registers]


const  #  Name chip on its wire, and set it.
  ADDRESS_NANO* = 0x6B'u8  ## Reach chip by this on its wire.
  IDENTITY_NANO*: Setting = (0x0F'u8, 0x68'u8)  ## Tell chip by this answer.
  FORGETS_NANO*: Setting = (0x22'u8, 0x05'u8)  ## Let chip forget what it was set to before.
  READS_NANO*: array[3, Setting] = [
    (0x22'u8, 0x44'u8),  # Change both bytes of count at once, and go on from register to register.
    (0x20'u8, 0x88'u8),  # Read pull 238 times each second, up to 16 times weight.
    (0x10'u8, 0x9B'u8),  # Read turn as often, up to 2,000 degrees per second; it starts both.
  ]
    ## Set chip to read motion.
  STATE_NANO* = 0x17'u8  ## Ask this register whether chip has new reading.
  IS_NEW_NANO* = 0x02'u8  ## Tell by this bit that turn is new; pull comes with it.
  FIRST_TURN_NANO* = 0x18'u8  ## Read turn from this register on.
  FIRST_PULL_NANO* = 0x28'u8  ## Read pull from this register on.

const  #  Read counts.
  BYTES_AXES* = 6  ## Read so many bytes for each instrument.
  STEP_PULL = 0.000732  ## Read one count of chip as so many times weight.
  SCALE_PULL = STEP_PULL / (RANGE_PULL / 32768.0)  ## Turn count of chip into one of packet.


func turnedOver(count: int16): int16 =
  ## Read count along axis that points other way; each end of range becomes other end.
  if count == int16.low: int16.high
  elif count == int16.high: int16.low
  else: -count


func toReading*(turn, pull: array[BYTES_AXES, uint8]): Reading =
  ## Read both instruments off bytes of chip, along axes that are right-handed.
  for k in 0..2:
    result.turn[k] = toCount(turn[2*k], turn[2*k+1]).scaled(SCALE_TURN)
    result.pull[k] = toCount(pull[2*k], pull[2*k+1]).scaled(SCALE_PULL)
  result.turn[1] = result.turn[1].turnedOver
  result.pull[1] = result.pull[1].turnedOver
