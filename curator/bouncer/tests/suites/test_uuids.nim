## Replicate RFC 9562, "Universally Unique IDentifiers (UUIDs)", IETF, May 2024, on `uuids.nim`.
##   Each suite is section of RFC, and each assertion cites its clause, figure or table.
##   Figures 1-5, 13, 14 and 26, and example of Method 3 (§6.2), are transcribed.
##     So suite reads no network.
##   Laws run over seeded samples (`SAMPLES`), and over every value where domain is small.
##     Corpus of identifiers comes from `samples.nim`: Nil, Max and each single bit first.
##   `{.all.}` reaches three fields of version 7, fraction of Method 3, and halves.
##     Callers reach fields and fraction through time alone, so suite tests each apart.
##   Out of scope: versions of §5 other than 7, which package reads by number and never makes.
##   Suite `Internal: Maker of Now` calls maker that reads wall clock and random source.
##     No verdict there depends on speed, so slow machine reaches same verdict (IX.12).
##     Clock can step back between two reads, so test of clock skips such sample, down to floor.

{.experimental: "strictFuncs".}

import std/[options, random, sets, strutils, times, unittest]
import ../../src/bouncer/uuids {.all.}
import ./samples


const  #  Bound samples, and transcribe each identifier and field RFC prints.
  SAMPLES = 1000  ## Count random samples of each law.
  SAMPLES_NOW = 100  ## Count identifiers maker of now makes for each law.
  SAMPLES_NOW_FLOOR = 50  ## Bound samples of clock from below, past each where clock stepped back.
  SEED = 9562  ## Fix generator of samples, so each run draws same ones.
  GAP_MIN = 245  ## Bound gap in ns from below, past one tick, i.e. 1 ms / 4096 = 244.140625 ns.
  SECONDS_MAX = 253_402_300_799  ## Bound drawn time by end of year 9999, far below wrap in 10889.
  OCTET_VERSION = 6  ## Locate octet whose 4 leading bits hold version (§4.2).
  OCTET_VARIANT = 8  ## Locate octet whose leading bits hold variant (§4.1).
  TEXT_FIGURE_1 = "f81d4fae-7dec-11d0-a765-00a0c91e6bf6"
  BITS_FIGURE_2 =
      "111110000001110101001111101011100111110111101100000100011101000" &
      "01010011101100101000000001010000011001001000111100110101111110110"
  DECIMAL_FIGURE_3 = "329800735698586629295641978511506172918"
  TEXT_FIGURE_4 = "urn:uuid:f81d4fae-7dec-11d0-a765-00a0c91e6bf6"
  TEXTS_FIGURE_5 = [
    "00000000-0000-4000-8000-000000000000",
    "00000000-0000-4000-9000-000000000000",
    "00000000-0000-4000-A000-000000000000",
    "00000000-0000-4000-B000-000000000000"
  ]
  TEXT_FIGURE_13 = "00000000-0000-0000-0000-000000000000"
  TEXT_FIGURE_14 = "FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF"
  MILLISECONDS_FIGURE_26 = 0x017F22E279B0'u64
  RANDOM_A_FIGURE_26 = 0xCC3'u64
  RANDOM_B_FIGURE_26 = 0b01'u64 shl 60 or 0x8C4DC0C0C07398F'u64
    ## Join 2 bits and 60 bits, as Figure 26 splits `rand_b`.
  TEXT_FIGURE_26 = "017F22E2-79B0-7CC3-98C4-DC0C0C07398F"

  #  Construct place of each dash from groups of octets in ABNF of §4: 4, 2, 2, 2, then 6.
  POSITIONS_DASH_GRAMMAR = block:
    var
      positions: seq[int]
      position = 0
    for octets in [4, 2, 2, 2]:
      position += 2 * octets
      positions.add position
      inc position
    positions


func toDecimal(uuid: Uuid): string =
  ## Write 128 bits of identifier as unsigned integer in decimal, as Figure 3 prints it.
  var digits = @[0]  # Least significant first.
  for octet in uuid.octets:
    var carry = int(octet)
    for digit in digits.mitems:
      let value = digit * 256 + carry
      digit = value mod 10
      carry = value div 10
    while carry > 0:
      digits.add carry mod 10
      carry = carry div 10
  for i in countdown(digits.high, 0): result.add $digits[i]


proc drawTime(): Time =
  ## Draw time between Unix epoch and end of year 9999, to nanosecond.
  initTime(rand(SECONDS_MAX), rand(NanosecondRange))


func toMilliseconds(time: Time): uint64 =
  ## Count milliseconds of time since Unix epoch, as `unix_ts_ms` holds them (§5.7).
  uint64(time.toUnix) * 1000 + uint64(time.nanosecond div 1_000_000)



suite "Section 4: UUID Format":
  test "Figure 1-3: text, bits and integer of one identifier":
    let uuid = TEXT_FIGURE_1.toUuid
    check uuid.isSome  # Figure 1
    check uuid.get.toBinary == BITS_FIGURE_2  # Figure 2
    check uuid.get.toDecimal == DECIMAL_FIGURE_3  # Figure 3
    check $uuid.get == TEXT_FIGURE_1  # Figure 1


  test "ABNF: text reads in each case, and reads back what it wrote":
    let uuid_figure = TEXT_FIGURE_1.toUuid
    check TEXT_FIGURE_1.toUpperAscii.toUuid == uuid_figure  # §4: all uppercase
    check "F81d4FAE-7dEC-11D0-a765-00A0c91e6BF6".toUuid == uuid_figure  # §4: mixed case
    for uuid in drawUuids(SAMPLES, SEED):
      check toUuid($uuid) == some(uuid)  # §4: text of identifier


  test "ABNF: text with one character changed reads only where ABNF still holds":
    for position in 0..<TEXT_FIGURE_1.len:
      for c in char.low..char.high:
        var text = TEXT_FIGURE_1
        text[position] = c
        let is_grammatical =
          if position in POSITIONS_DASH_GRAMMAR: c == '-'
          else: c in HexDigits
        check text.toUuid.isSome == is_grammatical  # §4: ABNF


  test "ABNF: other forms of §4 read as none":
    check TEXT_FIGURE_4.toUuid.isNone  # Figure 4
    check toUuid("{" & TEXT_FIGURE_1 & "}").isNone  # §4: braces of Python and Microsoft
    check TEXT_FIGURE_1.replace("-", "").toUuid.isNone  # §4: ABNF, dashes
    check "".toUuid.isNone  # §4: ABNF



suite "Section 4.1: Variant Field":
  test "Table 1: leading bits of octet 8 name variant":
    for octet in byte.low..byte.high:
      var uuid: Uuid
      uuid.octets[OCTET_VARIANT] = octet
      let variant_table =
        case octet shr 4
        of 0x0..0x7: Variant.NetworkComputingSystem  # Column prints `1-7`; bits `0xxx` hold `0`.
        of 0x8..0xB: Variant.Specified
        of 0xC..0xD: Variant.Microsoft
        else: Variant.Future
      check uuid.variant == variant_table  # Table 1



suite "Section 4.2: Version Field":
  test "Table 2: four leading bits of octet 6 hold version":
    for number in 0..15:
      for bits_low in 0..15:
        var uuid: Uuid
        uuid.octets[OCTET_VERSION] = byte(number shl 4 or bits_low)
        check uuid.version == number  # §4.2: bits 48-51


  test "Figure 5: UUIDv4 in each hexadecimal digit of variant `10xx`":
    for text in TEXTS_FIGURE_5:
      let uuid = text.toUuid.get
      check uuid.version == 4  # Figure 5: `M`
      check uuid.variant == Variant.Specified  # Figure 5: `N`



suite "Section 5.7: UUID Version 7":
  test "Figure 11: each field stands at its bits, beside `ver` and `var`":
    # Take each corner of three ranges first, then seeded samples.
    var fields: seq[(Milliseconds, RandomA, RandomB)]
    for milliseconds in [Milliseconds.low, Milliseconds.high]:
      for random_a in [RandomA.low, RandomA.high]:
        for random_b in [RandomB.low, RandomB.high]: fields.add (milliseconds, random_a, random_b)
    randomize(SEED)
    for _ in 1..SAMPLES: fields.add (rand(Milliseconds), rand(RandomA), rand(RandomB))

    # Read each field back at bits Figure 11 gives it.
    for (milliseconds, random_a, random_b) in fields:
      let bits = initUuidV7(milliseconds, random_a, random_b).toBinary
      check bits[0..47] == int(milliseconds).toBin(48)  # Figure 11: `unix_ts_ms`
      check bits[48..51] == "0111"  # Figure 11: `ver`
      check bits[52..63] == int(random_a).toBin(12)  # Figure 11: `rand_a`
      check bits[64..65] == "10"  # Figure 11: `var`
      check bits[66..127] == int(random_b).toBin(62)  # Figure 11: `rand_b`


  test "each identifier made of time reads as version 7 of specified variant":
    randomize(SEED)
    for _ in 1..SAMPLES:
      let uuid = initUuidV7(drawTime(), rand(RandomB))
      check uuid.version == 7  # §5.7: `ver`
      check uuid.variant == Variant.Specified  # §5.7: `var`



suite "Section 5.9: Nil UUID":
  test "Figure 13: Nil UUID holds 128 bits of zero, in first row of Table 1":
    let uuid = TEXT_FIGURE_13.toUuid.get
    check uuid.toBinary == '0'.repeat(128)  # Figure 13
    check uuid == Uuid()  # §5.9: all 128 bits zero
    check uuid.variant == Variant.NetworkComputingSystem  # §5.9: note



suite "Section 5.10: Max UUID":
  test "Figure 14: Max UUID holds 128 bits of one, in last row of Table 1":
    let uuid = TEXT_FIGURE_14.toUuid.get
    check uuid.toBinary == '1'.repeat(128)  # Figure 14
    check uuid.variant == Variant.Future  # Table 1: row 4



suite "Section 6.1: Timestamp Considerations":
  test "Length: time before year 10889 keeps each of its milliseconds":
    randomize(SEED)
    for _ in 1..SAMPLES:
      let
        time = drawTime()
        milliseconds = time.toUnix * 1000 + time.nanosecond div 1_000_000
      check initUuidV7(time, 0).toBinary[0..47] == milliseconds.toBin(48)  # §6.1: Length


  test "Padding: milliseconds below 48 bits take zero bits before them":
    let time = initTime(1, 0)  # 1000 ms after epoch.
    check initUuidV7(time, 0).toBinary[0..47] == 1000.toBin(48)  # §6.1: Padding


  test "Truncating: milliseconds past 48 bits keep their 48 low bits":
    let time = initTime(281_474_976_710, 661_000_000)  # 2^48 + 5 ms after epoch.
    check initUuidV7(time, 0).toBinary[0..47] == 5.toBin(48)  # §6.1: Truncating



suite "Section 6.2: Monotonicity and Counters":
  test "Method 3: example of 1 Jan 2023 fills `rand_a` with 1870":
    check fraction(456_700) == 1870  # §6.2, Method 3: 0.4567 of millisecond
    let time = dateTime(2023, mJan, 1, 12, 34, 56, 123_456_700, utc()).toTime  # §6.2 gives no zone.
    check initUuidV7(time, 0).toBinary[52..63] == "011101001110"  # §6.2, Method 3: `0x74E`


  test "Method 3: fraction rises with time inside millisecond, from 0 to 4095":
    check fraction(0) == 0  # §6.2, Method 3: round down
    check fraction(999_999) == 4095  # §6.2, Method 3: 4096 values of 12 bits
    var is_rising = true
    for nanoseconds in 1..999_999:
      is_rising = is_rising and fraction(nanoseconds) >= fraction(nanoseconds - 1)
    check is_rising  # §6.2, Method 3: sorts monotonically


  test "Method 3: identifier of later time sorts after, past one tick":
    randomize(SEED)
    for _ in 1..SAMPLES:
      let
        before = drawTime()
        after = before + initDuration(nanoseconds = GAP_MIN + rand(1_000_000_000))
      check $initUuidV7(before, rand(RandomB)) < $initUuidV7(after, rand(RandomB))  # §6.11



suite "Appendix A.6: Example of UUIDv7 Value":
  test "Figure 26: three fields lay out final identifier":
    check MILLISECONDS_FIGURE_26 == 1_645_557_742_000'u64  # A.6: timestamp in decimal
    let uuid = initUuidV7(MILLISECONDS_FIGURE_26, RANDOM_A_FIGURE_26, RANDOM_B_FIGURE_26)
    check $uuid == TEXT_FIGURE_26.toLowerAscii  # Figure 26: final
    check TEXT_FIGURE_26.toUuid == some(uuid)  # Figure 26: final
    check uuid.version == 7  # Figure 26: `ver`
    check uuid.variant == Variant.Specified  # Figure 26: `var`


  test "A.6: time of example lays out same 48 bits of `unix_ts_ms`":
    let time = dateTime(2022, mFeb, 22, 19, 22, 22, zone = utc()).toTime  # 2:22:22 PM at -05:00.
    check time == initTime(1_645_557_742, 0)  # A.6: timestamp
    let bits = initUuidV7(time, RANDOM_B_FIGURE_26).toBinary
    check bits[0..47] == int(MILLISECONDS_FIGURE_26).toBin(48)  # A.6: timestamp



suite "Internal: Text":
  test "text writes in lowercase, so each identifier has one text":
    for uuid in drawUuids(SAMPLES, SEED):
      check $uuid == toLowerAscii($uuid)  # §4: either case allowed



suite "Internal: Halves":
  test "two halves write back octets they read":
    for uuid in drawUuids(SAMPLES, SEED):
      let (high, low) = uuid.halves
      check toUuid(high, low) == uuid  # Figure 11: octets 0-7, then 8-15



suite "Internal: Maker of Time":
  test "time before epoch wraps to its 48 low bits of milliseconds":
    let time = initTime(-1, 0)  # 1000 ms before epoch.
    check initUuidV7(time, 0).toBinary[0..47] == toBin((1 shl 48) - 1000, 48)  # §6.1: Truncating



suite "Internal: Maker of Now":
  test "each identifier of now reads as version 7 of specified variant":
    for _ in 1..SAMPLES_NOW:
      let uuid = initUuidV7()
      check uuid.version == 7  # §5.7: `ver`
      check uuid.variant == Variant.Specified  # §5.7: `var`


  test "identifiers of now differ as text":
    var texts: HashSet[string]
    for _ in 1..SAMPLES_NOW: texts.incl $initUuidV7()
    check texts.len == SAMPLES_NOW  # §6.9: chance of any match here below 2^-49


  test "each identifier of now holds milliseconds of wall clock, read before and after it":
    var passed = 0
    for _ in 1..SAMPLES_NOW:
      let
        before = getTime().toMilliseconds
        milliseconds = initUuidV7().halves.high shr 16
        after = getTime().toMilliseconds
      if after < before: continue
      inc passed
      check milliseconds >= before and milliseconds <= after  # §5.7: `unix_ts_ms`
    check passed >= SAMPLES_NOW_FLOOR  # §5.7: `unix_ts_ms`


  test "each of 62 random bits of `rand_b` reads one and zero over identifiers of now":
    var
      randoms: HashSet[uint64]
      ones, zeros = 0'u64
    for _ in 1..SAMPLES_NOW:
      let random = initUuidV7().halves.low and RandomB.high
      randoms.incl random
      ones = ones or random
      zeros = zeros or not random
    check randoms.len == SAMPLES_NOW  # §6.9: chance of any match here below 2^-49
    check ones == RandomB.high  # §6.9: chance that any bit stays zero below 2^-94
    check (zeros and RandomB.high) == RandomB.high  # §6.9: same chance that any bit stays one
