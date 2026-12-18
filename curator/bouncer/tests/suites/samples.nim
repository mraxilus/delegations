## Draw identifiers each suite samples, and write their bits as RFC 9562 prints them.
##   `test_uuids.nim` and `test_typeids.nim` read both, so neither copies them (Article II.9).
##   Corpus opens with Nil, Max and each single bit, then seeded random identifiers (IX.3).
##     Seed is argument, so each suite draws same identifiers on each run.

{.experimental: "strictFuncs".}

import std/[random, strutils]
import ../../src/bouncer/uuids


func toBinary*(uuid: Uuid): string =
  ## Write 128 bits of identifier as `0` and `1`, octet 0 first, as Figure 2 of RFC 9562 does.
  for octet in uuid.octets: result.add int(octet).toBin(8)


proc drawUuids*(count: Natural, seed: int64): seq[Uuid] =
  ## Draw identifiers to sample: Nil, Max and each single bit first, then `count` random ones.

  # Bias corpus to structured identifiers, as IX.3 asks.
  var uuid_max: Uuid
  for octet in uuid_max.octets.mitems: octet = byte.high
  result = @[Uuid(), uuid_max]
  for index in 0..<uuid_max.octets.len:
    for k in 0..7:
      var uuid: Uuid
      uuid.octets[index] = 1'u8 shl k
      result.add uuid

  # Draw rest from generator of seed, so each run samples same identifiers.
  var generator = initRand(seed)
  for _ in 1..count:
    var uuid: Uuid
    for octet in uuid.octets.mitems: octet = generator.rand(byte)
    result.add uuid
