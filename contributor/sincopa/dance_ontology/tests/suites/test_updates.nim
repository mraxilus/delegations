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
      check progress.begin(HEAD, Model.NanoFirst, 6, ROOM, is_open = true) == Standing.Taking
      for _ in 0..<STEPS:
        if progress.isWhole: break
        # Link breaks at times, and recorder then asks band how far it came.
        #   Band can be open to no new program by then, and still goes on with this one.
        if rng.rand(1.0) < 0.02:
          let is_open = rng.rand(1.0) < 0.5
          check progress.begin(HEAD, Model.NanoFirst, 6, ROOM, is_open) == Standing.Taking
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
      progress.begin(head, model, program, ROOM, is_open)
    check HEAD.standing == Standing.Taking
    check HEAD.standing(model = Model.NanoSecond) == Standing.Refused
    check HEAD.standing(program = 7) == Standing.Refused
    check HEAD.standing(is_open = false) == Standing.Refused
    for length in [0'u32, 4, 0xFC, 0x102, ROOM + 4, uint32.high]:
      check Head(model: Model.NanoFirst, program: 7, length: length).standing == Standing.Refused
    for length in [0x100'u32, ROOM]:
      check Head(model: Model.NanoFirst, program: 7, length: length).standing == Standing.Taking


  test "head that is refused ends no update that is under way, or one that is whole":
    var progress: Progress
    check progress.begin(HEAD, Model.NanoFirst, 6, ROOM, is_open = true) == Standing.Taking
    check progress.take(0, 232)
    var other = HEAD
    other.checksum = 1
    for (head, is_open) in [(other, false), (Head(model: Model.NanoFirst, program: 5), true)]:
      for standing in [Standing.Taking, Standing.Whole]:
        progress.standing = standing
        check progress.begin(head, Model.NanoFirst, 6, ROOM, is_open) == Standing.Refused
        check progress == Progress(head: HEAD, standing: standing, next: 232)
        check progress.begin(HEAD, Model.NanoFirst, 6, ROOM, is_open) == standing
    # Newer one that is let in takes its place.
    progress.standing = Standing.Taking
    check progress.begin(other, Model.NanoFirst, 6, ROOM, is_open = true) == Standing.Taking
    check progress.head == other and progress.next == 0


  test "each page is erased once, before its first byte is written":
    for size in [4'u32, 232, 4096, 9000]:
      var erased: set[uint16]
      let length = 40_000'u32 div size * size
      for place in countup(0'u32, length - size, size):
        for page in pages(place, size):
          check uint16(page) notin erased and page * BYTES_PAGE in place ..< place + size
          erased.incl uint16(page)
        for at in [place, place + size - 1]: check uint16(at div BYTES_PAGE) in erased
      check erased.card == int((length - 1) div BYTES_PAGE + 1)


  test "only bytes that can start board are taken for program":
    let (start, length) = (0x1_0000'u32, 372_624'u32)
    check isBootable(0x2004_0000, start + 0x201, start, length)
    for (stack, entry) in [
      (0x2004_0000'u32, start + 0x200),  # Lowest bit says how processor reads code.
      (0x2004_0000'u32, 0x201'u32),  # Bootloader stands before program.
      (0x2004_0000'u32, start + length + 1), (0x2004_0008'u32, start + 0x201),
      (0x1000_0000'u32, start + 0x201), (0x2003_FFFC'u32, start + 0x201),
      (0'u32, 0'u32), (uint32.high, uint32.high), (0x3031_3A3A'u32, 0x3030_3030'u32),
    ]:
      check not isBootable(stack, entry, start, length)


  test "piece out of its place, past end or of part of word is not taken":
    var progress: Progress
    check not progress.take(0, 4) and not progress.isWhole  # Nothing began.
    discard progress.begin(HEAD, Model.NanoFirst, 6, ROOM, is_open = true)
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
