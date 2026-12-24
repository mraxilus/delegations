## Read and write floating numbers of 16 bits, i.e. those of IEEE 754 (`binary16`).
##   File of network holds them, while no kind of number in Nim does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/math


func toFloat32*(half: uint16): float32 =
  ## Widen number of 16 bits, which holds it exactly.
  let
    sign = if (half and 0x8000) != 0: -1'f32 else: 1'f32
    exponent = int(half shr 10 and 0x1f)
    fraction = float32(half and 0x3ff)
  case exponent
  of 0: sign * fraction * pow(2'f32, -24)
  of 0x1f: (if fraction == 0: sign * Inf else: NaN)
  else: sign * (1024 + fraction) * pow(2'f32, float32(exponent - 25))


func toHalf*(number: float32): uint16 =
  ## Round number to nearest one of 16 bits, and to even one of two that are as near.
  ##   Number past greatest one of 16 bits becomes infinite.
  let
    bits = cast[uint32](number)
    sign = uint16(bits shr 16 and 0x8000)
    size = abs(number)
  if number != number: return sign or 0x7e00
  if size == 0: return sign
  if size >= 65520: return sign or 0x7c00
  let (_, power) = size.frexp
  let
    exponent = max(power - 1, -14)  # Least exponent also serves numbers below it.
    scaled = float64(size) * pow(2.0, float(10 - exponent))
    low = floor(scaled)
    rest = scaled - low
    up = rest > 0.5 or (rest == 0.5 and int(low) mod 2 == 1)
    count = int(low) + int(up)  # Reaches 2048 where rounding carries, which next line takes.
  sign or uint16((exponent + 14) shl 10 + count)


func toBytes*(numbers: openArray[float32], is_half: bool): seq[byte] =
  ## Write numbers as file of network holds them, in 16 or 32 bits, lowest byte first.
  for number in numbers:
    if is_half: result.add cast[array[sizeof(uint16), byte]](number.toHalf)
    else: result.add cast[array[sizeof(float32), byte]](number)
