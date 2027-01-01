## Pack sound of one microphone without loss as FLAC (RFC 9639), frame by frame.
##
##   |---------|-----------------------------------------------------------|----------|
##   | Code    | Meaning                                                   | RFC 9639 |
##   |---------|-----------------------------------------------------------|----------|
##   | Flac    | sound that waits for its frame to be full                 | 9        |
##   | opening | first bytes of file: its mark, and facts of its samples   | 8.2      |
##   | add     | frames that these samples fill                            | 9.1      |
##   | close   | last frame, which may be short                            | 9.1.6    |
##   | misses  | what fixed predictor of each order misses                 | 9.2.5    |
##   | rice    | misses as Rice codes, in partitions                       | 9.2.7    |
##   |---------|-----------------------------------------------------------|----------|
##
##   One channel of 16 bits. Each frame needs none of others, so file that breaks off still plays.
##   File says neither how many samples it holds nor their digest, since it is written as it comes.
##   Best of five fixed predictors is taken for each frame.
##     Cost: fitted predictors would save some more, unmeasured, and need far more code.
##   Android has writer of its own, whose file is whole only once it is closed.

{.experimental: "strictFuncs".}


const
  SAMPLES_FRAME* = 4096  ## Hold so many samples in frame: 85 ms at 48,000 each second.
  BITS_SAMPLE = 16  ## Give each sample so many bits.
  ORDERS = 5  ## Try so many predictors: orders nought to four.
  ORDER_PARTS = 4  ## Cut whole frame into 2 to this many partitions.
  PARAMETER_MOST = 14  ## Take no larger Rice parameter, since 15 says that none is used.


type
  Flac* = object  ## Define sound that waits for its frame to be full.
    rate: int
    frame: int  ## Count frames that were written.
    held: seq[int32]  ## Hold samples of next frame.

  Bits = object  ## Define bits that go on end of bytes.
    bytes: seq[byte]
    word: uint64  ## Hold bits that fill no byte yet, in lowest `count` of them.
    count: int


func constructRemainders(top: int; polynomial: uint32): array[256, uint16] {.compileTime.} =
  ## Compute remainder of each byte by polynomial, whose highest term is this bit.
  for i in 0..255:
    var value = uint32(i) shl (top - 8)
    for _ in 0..7:
      let is_over = (value and (1'u32 shl (top - 1))) != 0
      value = (value shl 1) and ((1'u32 shl top) - 1)
      if is_over: value = value xor polynomial
    result[i] = uint16(value)

const
  LUT_SMALL_BY_BYTE = constructRemainders(8, 0x07)  ## Hold remainders for head of frame (9.1.8).
  LUT_LARGE_BY_BYTE = constructRemainders(16, 0x8005)  ## Hold remainders for whole frame (9.3).


func put(bits: var Bits; value: uint32; count: int) =
  ## Put lowest bits of value on end, highest of them first; count is 32 at most.
  bits.word = (bits.word shl count) or (uint64(value) and ((1'u64 shl count) - 1))
  bits.count += count
  while bits.count >= 8:
    bits.count -= 8
    bits.bytes.add byte((bits.word shr bits.count) and 0xFF)


func putNumber(bits: var Bits, value: uint32) =
  ## Put number of frame, as UTF-8 writes sign of that number (9.1.5).
  if value < 0x80:
    bits.put value, 8
    return
  var more = 1
  while more < 5 and value >= 1'u32 shl (5 * more + 6): inc more
  bits.put ((0xFF00'u32 shr (more + 1)) and 0xFF) or (value shr (6 * more)), 8
  for k in countdown(more - 1, 0): bits.put 0x80'u32 or ((value shr (6 * k)) and 0x3F), 8


func fold(miss: int32): uint32 = (cast[uint32](miss) shl 1) xor cast[uint32](ashr(miss, 31))
  ## Give miss as number with no sign (9.2.7.2).


func putRice(bits: var Bits; misses: openArray[int32]; order, order_parts: int) =
  ## Put misses of predictor, each partition with parameter that suits it (9.2.7).
  bits.put 0, 2
  bits.put uint32(order_parts), 4
  let size = misses.len shr order_parts
  for part in 0 ..< 1 shl order_parts:
    let first = max(part * size, order)
    var sum = 0'u64
    for i in first ..< (part + 1) * size: sum += misses[i].fold

    # Take parameter near middle of misses, since most of code is then its lower part.
    let count = uint64((part + 1) * size - first)
    var parameter = 0
    while parameter < PARAMETER_MOST and count shl (parameter + 1) < sum: inc parameter
    bits.put uint32(parameter), 4
    for i in first ..< (part + 1) * size:
      let value = misses[i].fold
      var upper = int(value shr parameter)
      while upper >= 24:
        bits.put 0, 24
        upper -= 24
      bits.put 1, upper + 1
      bits.put value, parameter


func toFrame(samples: openArray[int32]; rate, number: int): seq[byte] =
  ## Write samples as one frame.
  ##   Hot path: 12 frames each second; linear in samples, and few allocations for each frame.
  let is_whole = samples.len == SAMPLES_FRAME
  var bits = Bits(bytes: newSeqOfCap[byte](2 * samples.len + 64))

  # Write head: how many samples, how many each second, one channel, and 16 bits to each.
  bits.put 0xFFF8, 16
  bits.put (if is_whole: 0b1100 else: 0b0111), 4  # Table 14.
  bits.put (case rate
    of 48_000: 0b1010
    of 44_100: 0b1001
    of 16_000: 0b0101
    else: 0), 4  # Table 15: nought reads rate off facts of file.
  bits.put 0b0000_100_0, 8
  bits.putNumber uint32(number)
  if not is_whole: bits.put uint32(samples.len - 1), 16
  var small = 0'u16
  for value in bits.bytes: small = LUT_SMALL_BY_BYTE[int(small xor uint16(value))]
  bits.put uint32(small), 8

  # Find order whose misses are smallest in sum; short frame may be too short for some.
  var
    misses = @samples
    best = misses
    order_best = 0
    least = uint64.high
  for order in 0 ..< min(ORDERS, samples.len):
    if order > 0:
      for i in countdown(misses.high, order): misses[i] -= misses[i-1]
    var sum = 0'u64
    for i in order..misses.high: sum += uint64(abs(misses[i]))
    if sum < least: (least, order_best, best) = (sum, order, misses)

  # Write first samples as they are, and then what predictor misses.
  bits.put uint32(0b001000 or order_best) shl 1, 8  # Table 19.
  for i in 0..<order_best: bits.put cast[uint32](samples[i]), BITS_SAMPLE
  bits.putRice best, order_best, if is_whole: ORDER_PARTS else: 0
  if bits.count > 0: bits.put 0, 8 - bits.count
  var large = 0'u16
  for value in bits.bytes:
    large = (large shl 8) xor LUT_LARGE_BY_BYTE[int((large shr 8) xor uint16(value))]
  bits.put uint32(large), 16
  bits.bytes


func initFlac*(rate: int): Flac = Flac(rate: rate)
  ## Start file of sound with so many samples each second.


func opening*(flac: Flac): seq[byte] =
  ## Write first bytes of file: its mark, and facts of its samples (8.2).
  var bits: Bits
  for letter in "fLaC": bits.put uint32(ord(letter)), 8
  bits.put 0x80, 8  # These facts are last ones before sound.
  bits.put 34, 24
  for _ in 0..1: bits.put SAMPLES_FRAME, 16
  for _ in 0..1: bits.put 0, 24  # Nobody knows yet how large frames are.
  bits.put uint32(flac.rate), 20
  bits.put 0, 3
  bits.put BITS_SAMPLE - 1, 5
  for _ in 0..1: bits.put 0, 18  # Nor how many samples come.
  for _ in 0..3: bits.put 0, 32  # Nor what their digest is.
  bits.bytes


func add*(flac: var Flac; samples: openArray[int16]): seq[byte] =
  ## Take samples, and give each frame that they fill.
  for sample in samples:
    flac.held.add int32(sample)
    if flac.held.len < SAMPLES_FRAME: continue
    result.add flac.held.toFrame(flac.rate, flac.frame)
    inc flac.frame
    flac.held.setLen 0


func close*(flac: var Flac): seq[byte] =
  ## Give samples that fill no frame as last one; no more may come after it.
  if flac.held.len == 0: return
  result = flac.held.toFrame(flac.rate, flac.frame)
  flac.held.setLen 0
