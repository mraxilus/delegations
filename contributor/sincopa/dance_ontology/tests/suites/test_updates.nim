## Hold band to program that it took: each byte once and in order, over links that break.

{.experimental: "strictFuncs".}

import std/[options, random, unittest]

import ../../capture/[packets, updates]


const
  SEED = 2131
  ROOM = 480 * 1024'u32  ## Give band room for so many bytes.
  STEPS = 1_000  ## Write no more pieces than that, where program takes 164.
  HEAD = Head(model: Model.NanoFirst, program: 7, length: 37 * 1024 + 4, checksum: 0xDEAD_BEEF'u32)


suite "Internal: Updates":
  test "program comes whole, each byte once and in order, though answers go missing":
    var rng = initRand(SEED)
    for _ in 0..<40:
      var
        progress: Progress
        came: seq[bool]
        place = 0'u32
      progress.begin HEAD, Model.NanoFirst, 6, ROOM, is_open = true
      for _ in 0..<STEPS:
        if progress.isWhole: break
        # Link breaks at times, and recorder then asks band how far it came.
        #   Band can be open to no new program by then, and still goes on with this one.
        if rng.rand(1.0) < 0.02:
          progress.begin HEAD, Model.NanoFirst, 6, ROOM, is_open = rng.rand(1.0) < 0.5
          place = progress.next
        let count = min(uint32(BYTES_PIECE), HEAD.length - place)
        if progress.take(place, count):
          check int(place) == came.len
          for _ in 0..<count: came.add true
        if rng.rand(1.0) < 0.9: place += count  # Else answer went missing, and piece goes again.
        place = min(place, progress.next)
      check progress.isWhole and came.len == int(HEAD.length)


  test "band refuses program of other board, of no higher number, and of length that does not fit":
    proc standing(
      head: Head;
      model = Model.NanoFirst;
      program = 6'u32;
      is_open = true
    ): Standing =
      ## Say how band stands once it has head.
      var progress: Progress
      progress.begin head, model, program, ROOM, is_open
      progress.standing
    check HEAD.standing == Standing.Taking
    check HEAD.standing(model = Model.NanoSecond) == Standing.Refused
    check HEAD.standing(program = 7) == Standing.Refused
    check HEAD.standing(is_open = false) == Standing.Refused
    for length in [0'u32, 6, ROOM + 4, uint32.high]:
      check Head(model: Model.NanoFirst, program: 7, length: length).standing == Standing.Refused
    check Head(model: Model.NanoFirst, program: 7, length: ROOM).standing == Standing.Taking


  test "piece out of its place, past end or of part of word is not taken":
    var progress: Progress
    check not progress.take(0, 4)  # Nothing began.
    progress.begin HEAD, Model.NanoFirst, 6, ROOM, is_open = true
    for (place, count) in [
      (4'u32, 4'u32), (0'u32, 0'u32), (0'u32, 6'u32), (0'u32, HEAD.length + 4),
      (0'u32, uint32.high - 3),
    ]:
      check not progress.take(place, count)
    # Sum of place and such count passes end of number, and comes round to nought.
    check progress.take(0, 4) and not progress.take(4, uint32.high - 3)
    check progress.take(4, HEAD.length - 4) and progress.isWhole
    check not progress.take(0, 4) and not progress.take(HEAD.length, 4)


  test "head is written to band and read back whole, and no other bytes are one":
    check HEAD.toBytes.toHead == some(HEAD)
    check HEAD.toBytes == [1'u8, 7, 0, 0, 0, 4, 0x94, 0, 0, 0xEF, 0xBE, 0xAD, 0xDE]
    check newSeq[uint8](BYTES_HEAD).toHead.isNone  # No board has number nought.
    check HEAD.toBytes[0..^2].toHead.isNone
    var other = HEAD.toBytes
    other[0] = 200
    check other.toHead.isNone
