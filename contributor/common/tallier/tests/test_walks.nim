discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
"""
## Test plain walks of memory against walks of one byte after other, which each law here names.
##   Suite imports them, so this whole program runs on them in place of those of C library.
##   Each run of bytes ends where page ends that nobody may read, so read past its end stops suite.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[posix, random, sequtils, unittest]

import ../src/tallier/walks_tallier {.all.}


const
  SIZES = toSeq(0..41) & toSeq(60..75) & toSeq(124..141)
    ## List lengths of runs: each below six words, then those about one step and about two.
  SIZE_MAX = SIZES[^1]
  PLACES = 9  ## Count places that run is moved by: each one within word, then next word.
  BYTES_PAGE = 4096
  SEED = 2218  ## Fix texts drawn at random, so each run draws same ones.
  TEXTS = 20_000  ## Count texts that are searched for part.
  VALUES = [0, 1, 0x7f, 0x80, 0x81, 0xff]  ## List bytes at which signs and borrows of word turn.


type
  Bytes = seq[uint8]  ## Define run of bytes, as walk of one byte after other reads it.
  Copying {.pure.} = enum Copy, CopyChecked, Move, MoveChecked  ## Define routines that copy.


proc reservePage(): uint =
  ## Reserve page that anybody may read and write, before one that nobody may, and give its end.
  let start = mmap(
    nil, 2 * BYTES_PAGE, PROT_READ or PROT_WRITE, MAP_PRIVATE or MAP_ANONYMOUS, -1, 0)
  doAssert start != MAP_FAILED, "System must give two pages."
  result = cast[uint](start) + BYTES_PAGE
  doAssert mprotect(cast[pointer](result), BYTES_PAGE, PROT_NONE) == 0, "System must guard page."


let (END_A, END_B) = (reservePage(), reservePage())
  ## Hold ends of two pages, for two runs of bytes.


proc put(bytes: Bytes; finish, place: uint): pointer =
  ## Put bytes right before end of page, or so many places before that, and give their start.
  result = cast[pointer](finish - place - uint(bytes.len))
  for index, byte in bytes: cast[ptr UncheckedArray[uint8]](result)[index] = byte


proc read(start: pointer, size: int): Bytes =
  ## Read bytes from place on.
  for index in 0..<size: result.add cast[ptr UncheckedArray[uint8]](start)[index]


func numbered(size: int): Bytes = toSeq(1..size).mapIt(uint8(it))
  ## Give bytes that all differ.


func toSign(difference: cint): int = cmp(difference, 0)
  ## Give sign of comparison, since C says no more.



suite "Internal: Walks":
  test "copy gives each byte, wherever both runs stand, and changes none beside them":
    for size in SIZES:
      for place in 0..<PLACES:
        for place_other in 0..<PLACES:
          for routine in Copying:
            let
              bytes = size.numbered
              source = bytes.put(END_A, uint(place))
              beside = repeat(0xee'u8, size + 2).put(END_B, uint(place_other))
              into = cast[pointer](cast[uint](beside) + 1)
              count = csize_t(size)
              given = case routine
                of Copying.Copy: copyPlain(into, source, count)
                of Copying.CopyChecked: copyChecked(into, source, count, count)
                of Copying.Move: movePlain(into, source, count)
                of Copying.MoveChecked: moveChecked(into, source, count, count)
            require given == into
            require beside.read(size + 2) == @[0xee'u8] & bytes & @[0xee'u8]


  test "copy or fill that passes its room stops program, as C library does":
    for work in 0..2:
      let child = fork()  # Program that stops is its own process, so suite goes on.
      if child == 0:
        discard close(STDERR_FILENO)  # Else it tells stop that is meant.
        var into, source: array[2, uint64]
        case work
        of 0: discard copyChecked(addr into, addr source, 9, 8)
        of 1: discard moveChecked(addr into, addr source, 9, 8)
        else: discard fillChecked(addr into, 1, 9, 8)
        exitnow(0)
      var status: cint
      check waitpid(child, status, 0) == child
      check WIFSIGNALED(status) and WTERMSIG(status) == SIGABRT


  test "move gives each byte, however far both runs share their places":
    for size in SIZES:
      for shift in -SIZE_MAX..SIZE_MAX:
        let
          bytes = toSeq(0..<3 * SIZE_MAX).mapIt(uint8(it mod 251))
          start = bytes.put(END_A, 0)
          source = cast[pointer](cast[uint](start) + uint(SIZE_MAX))
          into = cast[pointer](cast[uint](start) + uint(SIZE_MAX + shift))
        var moved = bytes
        for index in 0..<size: moved[SIZE_MAX+shift+index] = bytes[SIZE_MAX+index]
        require movePlain(into, source, csize_t(size)) == into
        require start.read(bytes.len) == moved


  test "fill writes lowest byte of its value to each place, and to none beside them":
    for size in SIZES:
      for place in 0..<PLACES:
        for value in VALUES.mapIt(cint(it)) & @[cint(-1), cint(0x1_02)]:
          for is_checked in [false, true]:
            let
              beside = repeat(0xee'u8, size + 2).put(END_A, uint(place))
              into = cast[pointer](cast[uint](beside) + 1)
              given =
                if is_checked: fillChecked(into, value, csize_t(size), csize_t(size))
                else: fillPlain(into, value, csize_t(size))
            require given == into
            require beside.read(size + 2) ==
              @[0xee'u8] & repeat(cast[uint8](value), size) & @[0xee'u8]


  test "comparison tells first byte that differs, as number with no sign":
    for size in SIZES:
      for place in 0..<PLACES:
        let a = size.numbered.put(END_A, uint(place))
        require comparePlain(a, size.numbered.put(END_B, 0), csize_t(size)) == 0
        require compareEqual(a, size.numbered.put(END_B, 0), csize_t(size)) == 0
        for index in 0..<size:
          for value in VALUES:
            var bytes = size.numbered
            bytes[index] = uint8(value)
            if index < size - 1: bytes[^1] = 0  # Later byte that differs too says nothing.
            let
              b = bytes.put(END_B, 0)
              sign = cmp(index + 1, value)
            if sign == 0: continue
            require comparePlain(a, b, csize_t(size)).toSign == sign
            require comparePlain(b, a, csize_t(size)).toSign == -sign
            require compareEqual(a, b, csize_t(size)) != 0


  test "text of C ends at its first byte of 0, and comparison of two goes no further":
    for size in SIZES:
      for place in 0..<PLACES:
        let a = (size.numbered & @[0'u8]).put(END_A, uint(place))
        require measureText(a) == csize_t(size)
        for size_other in SIZES:
          let b = (size_other.numbered & @[0'u8]).put(END_B, 0)
          require compareTexts(a, b).toSign == cmp(size, size_other)
        for index in 0..<size:
          for value in VALUES:
            var bytes = size.numbered
            bytes[index] = uint8(value)
            require compareTexts(a, (bytes & @[0'u8]).put(END_B, 0)).toSign == cmp(index + 1, value)


  test "search finds first place of byte, and none past end of its run":
    for size in SIZES:
      for place in 0..<PLACES:
        for value in VALUES:
          for beside in VALUES:  # Borrow of one byte can hide or feign next one in word.
            if beside == value: continue
            for index in 0..size:
              var bytes = repeat(uint8(beside), size)
              for later in index..<size: bytes[later] = uint8(value)
              let
                text = bytes.put(END_A, uint(place))
                found = findByte(text, cint(value), csize_t(size))
              if index == size: require found == nil
              else: require cast[uint](found) == cast[uint](text) + uint(index)


  test "search stops at its byte, though its size passes end of memory":
    for size in SIZES:
      for more in [csize_t(1), 64, csize_t.high - csize_t(size) - 1]:
        let text = (size.numbered & @[0'u8]).put(END_A, 0)
        require cast[uint](findByte(text, 0, csize_t(size) + 1 + more)) ==
          cast[uint](text) + uint(size)


  test "search finds first place of part, as walk that tries each place does":
    var
      random = initRand(SEED)
      count_found = 0
    for _ in 1..TEXTS:
      let
        text = newSeqWith(random.rand(SIZE_MAX), uint8(random.rand(1)))
        part = newSeqWith(random.rand(12), uint8(random.rand(1)))
        start = text.put(END_A, 0)
        found = findPart(start, csize_t(text.len), part.put(END_B, 0), csize_t(part.len))
      var place = -1
      for index in 0..text.len-part.len:
        if text[index..<index+part.len] == part:
          place = index
          break
      if place < 0: require found == nil
      else: require cast[uint](found) == cast[uint](start) + uint(place)
      count_found += ord(place >= 0)
    check count_found in TEXTS div 4..3 * TEXTS div 4  # Both answers come up often.
