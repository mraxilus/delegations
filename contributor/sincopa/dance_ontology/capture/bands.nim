## Hold what band and its recorder agree on beside packets: names over radio, limbs, lights.
##
##   |-------------------|-----------------------------------------------------------------|
##   | Code              | Meaning                                                         |
##   |-------------------|-----------------------------------------------------------------|
##   | Limb              | what band is strapped to, by number that recorder writes to it  |
##   | LUT_LIGHT_BY_LIMB | red, green and blue of light that band then shows               |
##   | NAME_SERVICE      | name by which recorder finds bands, and no other device         |
##   | NAME_PACKETS      | name of what tells each packet                                  |
##   | NAME_LIMB         | name of what limb is written to, and read from                  |
##   | NAME_REST         | name of what minutes are written to that band stays awake       |
##   | NAME_HEALTH       | name of what is read to hear how band does, in words            |
##   | NAME_MISSING      | name of what gaps are written to that band closes               |
##   | NAME_UPDATE       | name of what new program is written to, piece by piece          |
##   | NAME_UPDATED      | name of what tells how far band is with it                      |
##   | Gaps              | packets that never came, by number of first one and mask        |
##   | toBytes, toGaps   | gaps as they are written to band, and back                      |
##   | REWIND            | how many packets band sends again after link broke              |
##   | minutesAwake      | minutes after which band that nobody listens to may sleep       |
##   |-------------------|-----------------------------------------------------------------|
##
##   Board and page both compile this module, so band lights up as its card on page says.
##   Lead is cold and follow is warm, as in each picture of this project, left before right.
##     Cost: eight colours are near all that eye tells apart on one light.

{.experimental: "strictFuncs".}


type
  Limb* {.pure.} = enum
    ## Define limb that band is strapped to; band knows none as it wakes.
    ##   Recorder writes its number to band and to file, so new limb joins at end alone.
    ##   Architect asked for wrists and ankles alone (issue 2061).
    None,
    LeadWristLeft, LeadWristRight, FollowWristLeft, FollowWristRight,
    LeadAnkleLeft, LeadAnkleRight, FollowAnkleLeft, FollowAnkleRight

  Gaps* = object  ## Define packets that never came, among 64 that follow one another.
    first*: uint32  ## Hold number of first one.
    mask*: uint64  ## Hold bit for each one that never came: lowest one is first.

  Light* = tuple[red, green, blue: uint8]  ## Define how bright each part of light is.


const
  LUT_LIGHT_BY_LIMB*: array[Limb, Light] = [
    Limb.None: (40'u8, 40'u8, 40'u8),  # Dim white.
    Limb.LeadWristLeft: (0'u8, 0'u8, 255'u8),  # Blue.
    Limb.LeadWristRight: (0'u8, 160'u8, 255'u8),  # Sky.
    Limb.FollowWristLeft: (255'u8, 0'u8, 0'u8),  # Red.
    Limb.FollowWristRight: (255'u8, 110'u8, 0'u8),  # Orange.
    Limb.LeadAnkleLeft: (110'u8, 0'u8, 255'u8),  # Violet.
    Limb.LeadAnkleRight: (0'u8, 255'u8, 90'u8),  # Green.
    Limb.FollowAnkleLeft: (255'u8, 0'u8, 90'u8),  # Pink.
    Limb.FollowAnkleRight: (255'u8, 220'u8, 0'u8),  # Yellow.
  ]
    ## Set light of band by its limb.
  NAME_SERVICE* = "7a1c0001-5d2e-4b0f-9a57-0d64616e6365"  ## Name service of band, at random.
  NAME_PACKETS* = "7a1c0002-5d2e-4b0f-9a57-0d64616e6365"  ## Name what tells packets.
  NAME_LIMB* = "7a1c0003-5d2e-4b0f-9a57-0d64616e6365"  ## Name what limb is written to.
  NAME_REST* = "7a1c0004-5d2e-4b0f-9a57-0d64616e6365"
    ## Name what minutes are written to, as 16 bits, lowest byte first.
  NAME_HEALTH* = "7a1c0005-5d2e-4b0f-9a57-0d64616e6365"
    ## Name what tells how band does, in words for whoever mends it. No program reads them.
  NAME_MISSING* = "7a1c0006-5d2e-4b0f-9a57-0d64616e6365"
    ## Name what gaps are written to, which band then closes from what it still holds.
    ##   Program 6 is first one that has it.
  NAME_UPDATE* = "7a1c0007-5d2e-4b0f-9a57-0d64616e6365"
    ## Name what new program is written to (`updates.Act`). Small board has none.
  NAME_UPDATED* = "7a1c0008-5d2e-4b0f-9a57-0d64616e6365"
    ## Name what tells how far band is: `updates.Standing`, then bytes that came, lowest first.
    ##   Last byte says which slot is free (`slots`).
  PROGRAM_BAND* = 10
    ## Tell program of band from others; raise it with each change to what band tells, or how.
    ##   App gives it to each band whose number is lower.
    ##   Programs up to 3 told no number, and up to 2 left older chip its left-handed axes.
    ##   Programs up to 4 could freeze, and lose packets before they did.
    ##   Programs up to 5 lost every second packet of heap, and sent none of them again.
    ##   Program 6 would have copied next one over itself, and no band ever ran it.
    ##   Program 7 takes next one also where memory refused mark that keeps 7 itself.
  BYTES_GAPS* = 12  ## Count bytes in which gaps are written.
  REWIND* = 8
    ## Send so many packets again once somebody listens anew.
    ##   Radio of board holds four at most, and program holds one more; rest is margin.
  MINUTES_NEW* = 5  ## Let band sleep so soon where nobody listened since it woke.
  MINUTES_AWAKE* = 120
    ## Let band sleep so long after somebody listened last, where recorder told no other time.
    ##   Dancer who comes back from break finds band awake, since only two taps wake it.
    ##   Architect set these two hours, and that person can change them (issue 2061).
    ##     No recorder writes other time yet.


func minutesAwake*(is_proven: bool; told: uint16): int =
  ## Say after how many minutes band may sleep; it is proven once somebody listened to it.
  ##   Nought is told where recorder said nothing.
  if not is_proven: MINUTES_NEW
  elif told == 0: MINUTES_AWAKE
  else: int(told)


func toBytes*(gaps: Gaps): array[BYTES_GAPS, uint8] =
  ## Lay gaps out as they are written to band: number, then mask, lowest byte first.
  for i in 0..3: result[i] = uint8((gaps.first shr (8 * i)) and 0xFF)
  for i in 0..7: result[4+i] = uint8((gaps.mask shr (8 * i)) and 0xFF)


func toGaps*(bytes: array[BYTES_GAPS, uint8]): Gaps =
  ## Read gaps as recorder wrote them.
  for i in countdown(3, 0): result.first = (result.first shl 8) or uint32(bytes[i])
  for i in countdown(7, 0): result.mask = (result.mask shl 8) or uint64(bytes[4+i])
