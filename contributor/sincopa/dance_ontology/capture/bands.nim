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
##   |-------------------|-----------------------------------------------------------------|
##
##   Board and page both compile this module, so band lights up as its card on page says.
##   Lead is cold and follow is warm, as in each picture of this project, left before right.

{.experimental: "strictFuncs".}


type
  Limb* {.pure.} = enum
    ## Define limb that band is strapped to; band knows none as it wakes.
    None, LeadLeft, LeadRight, FollowLeft, FollowRight

  Light* = tuple[red, green, blue: uint8]  ## Define how bright each part of light is.


const
  LUT_LIGHT_BY_LIMB*: array[Limb, Light] = [
    Limb.None: (40'u8, 40'u8, 40'u8),  # Dim white.
    Limb.LeadLeft: (0'u8, 0'u8, 255'u8),
    Limb.LeadRight: (0'u8, 160'u8, 255'u8),
    Limb.FollowLeft: (255'u8, 0'u8, 0'u8),
    Limb.FollowRight: (255'u8, 110'u8, 0'u8),
  ]
    ## Set light of band by its limb.
  NAME_SERVICE* = "7a1c0001-5d2e-4b0f-9a57-0d64616e6365"  ## Name service of band, at random.
  NAME_PACKETS* = "7a1c0002-5d2e-4b0f-9a57-0d64616e6365"  ## Name what tells packets.
  NAME_LIMB* = "7a1c0003-5d2e-4b0f-9a57-0d64616e6365"  ## Name what limb is written to.
