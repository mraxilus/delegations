## Hold writer of FLAC to its standard, RFC 9639, by reader that knows nothing of writer.
##   Reader stands for part of standard that writer uses, and refuses all else.

{.experimental: "strictFuncs".}

import std/[math, random, unittest]

import ../../capture/flacs


const
  SEED = 9639
  RATE = 48_000


type Stream = object  #  Define file, and how far its bits are read.
  bytes: seq[byte]
  at: int


func take(stream: var Stream, count: int): uint64 =
  ## Take so many bits, highest first.
  for _ in 0..<count:
    let bit = (stream.bytes[stream.at div 8] shr (7 - stream.at mod 8)) and 1
    result = (result shl 1) or uint64(bit)
    inc stream.at


func remainder(bytes: openArray[byte]; top: int; polynomial: uint32): uint32 =
  ## Divide bytes by polynomial bit by bit, as standard words it.
  for value in bytes:
    result = result xor (uint32(value) shl (top - 8))
    for _ in 0..7:
      let is_over = (result shr (top - 1)) == 1
      result = (result shl 1) and ((1'u32 shl top) - 1)
      if is_over: result = result xor polynomial


func signed(value: uint64, count: int): int =
  ## Read bits as number with sign.
  if value shr (count - 1) == 1: int(value) - (1 shl count) else: int(value)


proc readFrame(stream: var Stream; number: int): seq[int16] =
  ## Read one frame, and hold each field of it to standard.
  let start = stream.at div 8
  check stream.take(15) == 0b111111111111100 and stream.take(1) == 0  # 9.1
  let
    size = stream.take(4)
    rate = stream.take(4)
  check stream.take(4) == 0 and stream.take(3) == 0b100 and stream.take(1) == 0  # 9.1.3, 9.1.4
  check rate == 0b1010  # Table 15.

  # Read coded number, whose first byte tells how many follow it.
  var
    head = stream.take(8)
    more = 0
  if head >= 0x80:
    while (head and (0x40'u64 shr more)) != 0: inc more
    head = head and (0x3F'u64 shr more)
    for _ in 0..<more:
      check stream.take(2) == 0b10  # Table 18.
      head = (head shl 6) or stream.take(6)
  check head == uint64(number)  # 9.1.5
  let count = case size
    of 0b1100: 4096
    of 0b0111: int(stream.take(16)) + 1  # 9.1.6
    else: 0
  check count > 0
  let sum = stream.bytes.toOpenArray(start, stream.at div 8 - 1).remainder(8, 0x07)
  check stream.take(8) == uint64(sum)  # 9.1.8

  # Read subframe: first samples as they are, and then what predictor missed.
  check stream.take(1) == 0  # 9.2.1
  let kind = int(stream.take(6))
  check kind in 0b001000..0b001100 and stream.take(1) == 0  # Table 19.
  let order = kind - 0b001000
  var samples: seq[int]
  for _ in 0..<order: samples.add stream.take(16).signed(16)
  check stream.take(2) == 0  # Table 23.
  let parts = 1 shl int(stream.take(4))
  check count mod parts == 0 and count div parts > order  # 9.2.7
  for part in 0..<parts:
    let parameter = int(stream.take(4))
    check parameter < 15  # 9.2.7.1
    for _ in 0 ..< count div parts - (if part == 0: order else: 0):
      var upper = 0'u64
      while stream.take(1) == 0: inc upper
      let
        folded = int((upper shl parameter) or stream.take(parameter))
        miss = if folded mod 2 == 0: folded div 2 else: -(folded + 1) div 2  # 9.2.7.2
        n = samples.len
      samples.add miss + (case order  # Table 20.
        of 0: 0
        of 1: samples[n-1]
        of 2: 2 * samples[n-1] - samples[n-2]
        of 3: 3 * samples[n-1] - 3 * samples[n-2] + samples[n-3]
        else: 4 * samples[n-1] - 6 * samples[n-2] + 4 * samples[n-3] - samples[n-4])
  while stream.at mod 8 != 0: check stream.take(1) == 0  # 9.3
  let whole = stream.bytes.toOpenArray(start, stream.at div 8 - 1).remainder(16, 0x8005)
  check stream.take(16) == uint64(whole)  # 9.3
  for sample in samples: result.add int16(sample)


proc read(bytes: seq[byte]): seq[int16] =
  ## Read file whole.
  var
    stream = Stream(bytes: bytes)
    number = 0
  for letter in "fLaC": check stream.take(8) == uint64(ord(letter))  # 6
  check stream.take(1) == 1 and stream.take(7) == 0 and stream.take(24) == 34  # 8.1
  check stream.take(16) == 4096 and stream.take(16) == 4096  # 8.2
  check stream.take(48) == 0
  check stream.take(20) == uint64(RATE) and stream.take(3) == 0 and stream.take(5) == 15
  check stream.take(36) == 0 and stream.take(64) == 0 and stream.take(64) == 0
  while stream.at < 8 * bytes.len:
    result.add stream.readFrame(number)
    inc number


proc written(samples: openArray[int16]; share: int): seq[byte] =
  ## Write samples that come so many at time.
  var flac = initFlac(RATE)
  result = flac.opening
  for start in countup(0, samples.high, share):
    result.add flac.add(samples.toOpenArray(start, min(start + share, samples.len) - 1))
  result.add flac.close


suite "RFC 9639":
  test "Section 9: samples come back as they were, quiet, loud, noisy and at their limits":
    var rng = initRand(SEED)
    for count in [1, 2, 4, 5, 4095, 4096, 4097, 9000]:
      for kind in 0..4:
        var samples: seq[int16]
        for i in 0..<count:
          samples.add(case kind
            of 0: 0'i16
            of 1: int16(20_000.0 * sin(float(i) * 0.06) + float(rng.rand(-30..30)))
            of 2: int16(rng.rand(-32_768..32_767))
            of 3: (if i mod 2 == 0: int16.low else: int16.high)
            else: int16(clamp((i - 2000) * 9, -32_768, 32_767)))
        check samples.written(4800).read == samples


  test "Section 9.1.5: number of frame is right past each length of its code":
    var
      flac = initFlac(RATE)
      stream = Stream(bytes: flac.opening)
    let frame = newSeq[int16](SAMPLES_FRAME)
    stream.at = 8 * stream.bytes.len
    for number in 0..2100:  # One byte ends at 127, and two at 2,047.
      stream.bytes.add flac.add(frame)
      let samples = stream.readFrame(number)
      if samples.len != SAMPLES_FRAME: check false


  test "Section 9.2.5: sound of room takes less than its samples, and silence takes almost nothing":
    var
      rng = initRand(SEED)
      tone, silence: seq[int16]
    for i in 0..<RATE:
      tone.add int16(8000.0 * sin(float(i) * 0.05) + float(rng.rand(-40..40)))
      silence.add 0
    check tone.written(4800).len < 2 * RATE * 60 div 100
    check silence.written(4800).len < 2 * RATE div 12
