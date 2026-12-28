## Hold 128 bits of identifier of RFC 9562, read and write its text, and make each UUIDv7.
##
##   |-----------------|----------------|------------------------------------------------|
##   | Code            | RFC 9562       | Clause                                         |
##   |-----------------|----------------|------------------------------------------------|
##   | `Uuid`          | UUID           | §4: 128 bits, as 16 octets                     |
##   | `octets`        | octets 0-15    | §4: octet 0 most significant                   |
##   | `halves`        | bits 0-127     | §5.7, Figure 11: rows 1-2, then rows 3-4       |
##   | `version`       | ver            | §4.2: bits 48-51                               |
##   | `variant`       | var            | §4.1, Table 1: leading bits of octet 8         |
##   | `milliseconds`  | unix_ts_ms     | §5.7: bits 0-47                                |
##   | `random_a`      | rand_a         | §5.7: bits 52-63                               |
##   | `random_b`      | rand_b         | §5.7: bits 66-127                              |
##   | `fraction`      | Method 3       | §6.2: fraction of millisecond in `rand_a`      |
##   | `toUuid`, `$`   | hex-and-dash   | §4: ABNF, 8-4-4-4-12 hexadecimal digits        |
##   |-----------------|----------------|------------------------------------------------|
##
##   Octets keep network byte order, as §4 saves binary.
##     So equality reads all 16, and their order is order of time for UUIDv7 (§6.11).
##   Bits of version 7 work on two halves of 64 bits (`halves`), as Figure 11 lays them out.
##     So no octet of layout takes index of its own (V.8).
##   Text written is lowercase, so each identifier has one text; §4 allows either case.
##     Text read takes any case, as note under ABNF of §4 allows.
##   UUIDv7 fills `rand_a` with fraction of millisecond, as Method 3 of §6.2 does.
##     So identifiers one process makes sort by time to 1/4096 ms, about 244 ns.
##     Cost: 62 random bits stay, where 74 stand without method.
##       So two identifiers made in one tick of 244 ns match with chance 2^-62.
##     Cost: no counter (§6.2, Method 1 or 2), so two made in one tick sort at random.
##     Cost: clock that steps back breaks order; §6.1, Reliability, leaves that case to maker.
##       Maker keeps no last identifier, so skips SHOULD of §6.2, Monotonic Error Checking.
##   Clock is `getTime` of `std/times`: wall clock of system, from Unix epoch (§5.7).
##     Milliseconds keep low 48 bits, as §6.1 truncates, so clock past year 10889 wraps.
##   Random bits come from `urandom` of `std/sysrand`, source of operating system (§6.9).
##     Cost: maker raises `OSError` where that source fails, as `urandom` does.

{.experimental: "strictFuncs".}

import std/[options, strutils, sysrand, times]


type  #  Define identifier, its variant, and three fields of version 7.
  Uuid* = object  ## Define 128 bits of identifier, as 16 octets, octet 0 most significant (§4).
    octets*: array[16, byte]

  Variant* {.pure.} = enum  ## Define each row of Table 1 (§4.1), by leading bits of octet 8.
    NetworkComputingSystem  ## Mark bits `0xxx`, reserved; Nil UUID falls here (§5.9).
    Specified  ## Mark bits `10xx`, variant RFC 9562 specifies.
    Microsoft  ## Mark bits `110x`, reserved for Microsoft.
    Future  ## Mark bits `111x`, reserved for future; Max UUID falls here (§5.10).

  Milliseconds = range[0'u64..(1'u64 shl 48)-1]  ## Define `unix_ts_ms`: 48 bits of milliseconds.
  RandomA = range[0'u64..(1'u64 shl 12)-1]  ## Define `rand_a`: 12 bits.
  RandomB* = range[0'u64..(1'u64 shl 62)-1]  ## Define `rand_b`: 62 bits.

const  #  Spell text of identifier, and place fields of version 7 in their halves.
  DIGITS_HEXADECIMAL = "0123456789abcdef"  ## Spell each 4 bits as text writes them, lowercase.
  POSITIONS_DASH = [8, 13, 18, 23]  ## Locate each dash of text `8-4-4-4-12` (§4, ABNF).
  LENGTH_TEXT = 36  ## Count characters of text: 32 hexadecimal digits and 4 dashes.
  OCTETS_HALF = 8  ## Count octets of each half of 64 bits.
  BITS_HALF = 64  ## Count bits of each half.
  BITS_VARIANT = 3  ## Count leading bits of octet 8 that Table 1 reads at most (§4.1).
  VERSION_SEVEN = 7'u64  ## Fill `ver` of version 7 (§5.7), i.e. `0b0111`.
  VARIANT_SPECIFIED = 2'u64  ## Fill `var` of variant RFC 9562 specifies (§4.1), i.e. `0b10`.
  SHIFT_TIME = 16  ## Count bits of `ver` and `rand_a` below `unix_ts_ms`, in first half.
  SHIFT_VERSION = 12  ## Count bits of `rand_a` below `ver`, in first half.
  SHIFT_VARIANT = 62  ## Count bits of `rand_b` below `var`, in second half.
  NANOSECONDS_MILLISECOND = 1_000_000  ## Count nanoseconds of one millisecond.
  COUNT_FRACTION = 4096'u64  ## Count values 12 bits of `rand_a` hold (§6.2, Method 3).
  MILLISECONDS_SECOND = 1000'u64  ## Count milliseconds of one second.

  #  Construct LUT of 4 bits each hexadecimal digit spells, in either case; none for other one.
  LUT_NIBBLE_BY_CHARACTER = block:
    var lut: array[char, Option[byte]]
    for i, c in DIGITS_HEXADECIMAL:
      lut[c] = some(byte(i))
      lut[c.toUpperAscii] = some(byte(i))
    lut



#[ Text ]#

func toUuid*(text: string): Option[Uuid] =
  ## Read identifier from hex-and-dash text in any case (§4, ABNF); none for other text.
  ##   No flaw is named, as `flaw` names one for TypeID, since that grammar is one rule.
  if text.len != LENGTH_TEXT: return none(Uuid)
  var
    uuid: Uuid
    count_nibbles = 0
  for i, c in text:
    if i in POSITIONS_DASH:
      if c != '-': return none(Uuid)
      continue
    let nibble = LUT_NIBBLE_BY_CHARACTER[c]
    if nibble.isNone: return none(Uuid)
    uuid.octets[count_nibbles div 2] = uuid.octets[count_nibbles div 2] shl 4 or nibble.get
    inc count_nibbles
  some(uuid)


func `$`*(uuid: Uuid): string =
  ## Write identifier as lowercase hex-and-dash text, `8-4-4-4-12` digits (§4).
  for octet in uuid.octets:
    if result.len in POSITIONS_DASH: result.add '-'
    result.add DIGITS_HEXADECIMAL[octet shr 4]
    result.add DIGITS_HEXADECIMAL[octet and 0x0f]



#[ Fields ]#

func halves(uuid: Uuid): tuple[high, low: uint64] =
  ## Read octets 0-7, then 8-15, as two halves of 64 bits (Figure 11).
  ##   Reached by `typeids.nim`, whose base32 reads 128 bits in groups of 5.
  for i in 0..<OCTETS_HALF:
    result.high = result.high shl 8 or uuid.octets[i]
    result.low = result.low shl 8 or uuid.octets[OCTETS_HALF+i]


func toUuid(high, low: uint64): Uuid =
  ## Write two halves of 64 bits as 16 octets, inverse of `halves`.
  ##   Reached by `typeids.nim`, whose base32 writes 128 bits back.
  for i in 0..<OCTETS_HALF:
    let shift = 8 * (OCTETS_HALF - 1 - i)
    result.octets[i] = byte(high shr shift and 0xff)
    result.octets[OCTETS_HALF+i] = byte(low shr shift and 0xff)


func version*(uuid: Uuid): range[0..15] =
  ## Read version from `ver`, bits 48-51 (§4.2, Table 2).
  int(uuid.halves.high shr SHIFT_VERSION and 0x0f)


func variant*(uuid: Uuid): Variant =
  ## Read variant from leading bits of octet 8 (§4.1, Table 1).
  let bits = uuid.halves.low shr (BITS_HALF - BITS_VARIANT)
  if bits < 0b100: Variant.NetworkComputingSystem
  elif bits < 0b110: Variant.Specified
  elif bits < 0b111: Variant.Microsoft
  else: Variant.Future



#[ Version 7 ]#

func initUuidV7(milliseconds: Milliseconds, random_a: RandomA, random_b: RandomB): Uuid =
  ## Lay out UUIDv7 from its three fields, with `ver` and `var` fixed (§5.7, Figure 11).
  let
    high = milliseconds shl SHIFT_TIME or VERSION_SEVEN shl SHIFT_VERSION or random_a
    low = VARIANT_SPECIFIED shl SHIFT_VARIANT or random_b
  toUuid(high, low)


func fraction(nanoseconds: range[0..NANOSECONDS_MILLISECOND-1]): RandomA =
  ## Scale nanoseconds inside millisecond to 12 bits, rounding down (§6.2, Method 3).
  uint64(nanoseconds) * COUNT_FRACTION div NANOSECONDS_MILLISECOND


func initUuidV7*(time: Time, random_b: RandomB): Uuid =
  ## Make UUIDv7 of time, with fraction of its millisecond in `rand_a` (§5.7; §6.2, Method 3).
  ##   Keeps low 48 bits of milliseconds since Unix epoch, as §6.1 truncates.
  ##     Unsigned arithmetic wraps, so time before epoch or past year 10889 wraps too.
  let
    nanoseconds = time.nanosecond
    milliseconds = cast[uint64](time.toUnix) * MILLISECONDS_SECOND +
        uint64(nanoseconds div NANOSECONDS_MILLISECOND)
  initUuidV7(
    milliseconds and Milliseconds.high,
    fraction(nanoseconds mod NANOSECONDS_MILLISECOND),
    random_b
  )


proc initUuidV7*(): Uuid {.raises: [OSError].} =
  ## Make UUIDv7 of now, from wall clock and random source of system (§5.7, §6.9).
  ##   Raises `OSError` where random source fails, as `urandom` does.
  var random = 0'u64
  for octet in urandom(OCTETS_HALF): random = random shl 8 or octet
  initUuidV7(getTime(), random and RandomB.high)
