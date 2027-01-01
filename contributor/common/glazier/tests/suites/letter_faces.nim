## Build whole font faces for suites, with letters that they draw, by text of specifications.
##   OpenType Specification 1.9.1 gives tables, and Technical Notes 5176 and 5177 of Adobe give
##       outlines of cubic ones.
##     So it shares no code and no count with readers.

{.experimental: "strictFuncs".}

import std/sequtils

import ./font_faces


type  #  Define what font face is built of.
  Dot* = tuple[x, y: int, is_on: bool]  ## Define point of outline, and whether it goes through.

  Placed* = object  ## Define part of glyph that is made of others: which, where and how turned.
    glyph, x, y: int
    shares: seq[int]  ## Hold one, two or four shares of turn, or none.

  Built* = object  ## Define what font face is built of.
    units*: int
    ascent*, descent*, gap*: int
    advances*: seq[int]  ## List advance of each glyph; rest share last one.
    indents*: seq[int]  ## List where each outline begins, as table `hmtx` states it.
    glyphs*: seq[seq[uint8]]  ## List outline of each glyph, as table `glyf` holds it.
    letters*: seq[uint8]  ## Hold part of table `cmap`, for Windows and letters up to 65535.
    maps*: seq[(int, int, seq[uint8])]  ## List parts of that table instead, by platform and kind.
    is_long*: bool  ## Tell whether places of outlines take four bytes.
    others*: seq[(string, seq[uint8])]  ## List more tables.

func bytesOfLong(value: int): seq[uint8] = words(value shr 16 and 0xffff, value and 0xffff)
  ## Write number of four bytes.


func segmented*(segments: openArray[(int, int, int)]): seq[uint8] =
  ## Map letters by segments: first letter, last one, and glyph of first, i.e. `cmap` format 4.
  let
    all = @segments & @[(0xffff, 0xffff, 0)]
    count = all.len
  result = words(4, 16 + 8 * count, 0, 2 * count, 0, 0, 0)
  for (_, last, _) in all: result.add words(last)
  result.add words(0)
  for (first, _, _) in all: result.add words(first)
  for (first, _, glyph) in all: result.add words((glyph - first) and 0xffff)
  for _ in all: result.add words(0)


func listedSegment*(first: int, glyphs: openArray[int], shift: int): seq[uint8] =
  ## Map one segment whose glyphs stand in list, each shifted by so many where it is none of zero.
  let last = first + glyphs.len - 1
  words(4, 32 + 2 * glyphs.len, 0, 4, 0, 0, 0) & words(last, 0xffff, 0, first, 0xffff) &
      words(shift and 0xffff, 1) & words(4, 0) & words(glyphs)


func ranging*(ranges: openArray[(int, int, int)]): seq[uint8] =
  ## Map letters by ranges of any length, i.e. `cmap` format 12.
  result = words(12, 0) & bytesOfLong(16 + 12 * ranges.len) & bytesOfLong(0) &
      bytesOfLong(ranges.len)
  for (first, last, glyph) in ranges:
    result.add bytesOfLong(first) & bytesOfLong(last) & bytesOfLong(glyph)


func mapping*(parts: openArray[(int, int, seq[uint8])]): seq[uint8] =
  ## Write table `cmap` of such parts, each with its platform and its kind.
  result = words(0, parts.len)
  var at = 4 + 8 * parts.len
  for (platform, kind, part) in parts:
    result.add words(platform, kind) & bytesOfLong(at)
    at += part.len
  for (_, _, part) in parts: result.add part


func outlined*(contours: openArray[seq[Dot]], x_least = low(int)): seq[uint8] =
  ## Write outline of points, each in two bytes, i.e. simple glyph of table `glyf`.
  let
    dots = contours.toSeq.concat
    least = if x_least == low(int): dots.mapIt(it.x).min else: x_least
  result = words(contours.len, least and 0xffff)
  result.add words(0, 0, 0)
  var last = -1
  for contour in contours:
    last += contour.len
    result.add words(last)
  result.add words(0)  # No rules of hinting.
  for dot in dots: result.add uint8(ord(dot.is_on))
  var before = 0
  for dot in dots:
    result.add words((dot.x - before) and 0xffff)
    before = dot.x
  before = 0
  for dot in dots:
    result.add words((dot.y - before) and 0xffff)
    before = dot.y

func share*(value: float): int = int(value * 16384) and 0xffff
  ## Write share of one as font faces do, in 1/16384.


func at*(glyph, x, y: int; shares: varargs[int]): Placed =
  ## Place glyph as part of other one.
  Placed(glyph: glyph, x: x, y: y, shares: @shares)


func composed*(parts: openArray[Placed], flags = 0, x_least = 0, is_short = false): seq[uint8] =
  ## Write glyph made of others, each with its place and with one, two or four shares of turn.
  ##   `is_short` writes both sides of place in one byte each.
  const (words_follow, are_places, has_more) = (1, 2, 32)
  result = words(0xffff, x_least and 0xffff, 0, 0, 0)
  for i, part in parts:
    let
      turn = case part.shares.len
        of 0: 0
        of 1: 8
        of 2: 64
        else: 128
      more = if i < parts.high: has_more else: 0
      size = if is_short: 0 else: words_follow
    result.add words(size or are_places or turn or flags or more, part.glyph)
    if is_short: result.add [uint8(part.x and 0xff), uint8(part.y and 0xff)]
    else: result.add words(part.x and 0xffff, part.y and 0xffff)
    result.add words(part.shares)


func system*(
  version, flags: int; own: tuple[ascent, descent, gap: int]; most: tuple[ascent, descent: int]
): seq[uint8] =
  ## Write table `OS/2`, of which its flags and two pairs of heights alone are read.
  result = words(version)
  for _ in 1..30: result.add words(0)
  result.add words(flags, 0, 0)
  result.add words(own.ascent and 0xffff, -own.descent and 0xffff, own.gap and 0xffff)
  result.add words(most.ascent, most.descent)


func build*(built: Built): seq[uint8] =
  ## Write font face with quadratic outlines.
  let
    units = if built.units == 0: 1000 else: built.units
    count = max(built.glyphs.len, 1)
  var
    advances: seq[uint8]
    places, shapes: seq[uint8]
  for i in 0..<count:
    let indent = (if i < built.indents.len: built.indents[i] else: 0) and 0xffff
    if i < built.advances.len: advances.add words(built.advances[i])
    advances.add words(indent)
  for i in 0..built.glyphs.len:
    places.add(if built.is_long: bytesOfLong(shapes.len) else: words(shapes.len div 2))
    if i < built.glyphs.len:
      shapes.add built.glyphs[i]
      if shapes.len mod 2 == 1: shapes.add 0
  var head = words(1, 0, 0, 0, 0, 0, 0, 0, 0, units)
  for _ in 1..15: head.add words(0)
  head.add words(ord(built.is_long), 0)
  var line = words(
    1,
    0,
    built.ascent and 0xffff,
    -built.descent and 0xffff,
    built.gap and 0xffff,
  )
  for _ in 1..12: line.add words(0)
  line.add words(built.advances.len)
  let letters = if built.letters.len == 0: segmented([]) else: built.letters
  fontFace(
    @{
      "cmap": mapping(if built.maps.len == 0: @[(3, 1, letters)] else: built.maps),
      "glyf": shapes,
      "head": head,
      "hhea": line,
      "hmtx": advances,
      "loca": places,
      "maxp": words(1, 0, count),
    } & built.others,
    has_head = false
  )



#[ Cubic Outlines ]#

func runs*(all: openArray[seq[uint8]]): seq[uint8] =
  ## Write list of byte runs, with places of two bytes, i.e. INDEX of Technical Note 5176, 5.
  if all.len == 0: return words(0)
  result = words(all.len) & @[2'u8]
  var at = 1
  for one in all:
    result.add words(at)
    at += one.len
  result.add words(at)
  for one in all: result.add one

func number*(value: int): seq[uint8] = @[28'u8] & words(value and 0xffff)
  ## Write number as both dictionaries and programs take it.

func numberLong(value: int): seq[uint8] = @[29'u8] & bytesOfLong(value)
  ## Write number in four bytes, as dictionaries alone take it.

func op*(codes: varargs[int]): seq[uint8] = codes.mapIt(uint8(it))
  ## Write operator of one byte or two.

func program*(parts: varargs[seq[uint8]]): seq[uint8] = parts.toSeq.concat
  ## Write program of letter.

func numbers*(values: varargs[int]): seq[uint8] = values.mapIt(number(it)).concat
  ## Write several numbers.


func cubicTable*(
  programs: openArray[seq[uint8]],
  shared: openArray[seq[uint8]] = [],
  own: openArray[seq[uint8]] = [],
  more: seq[uint8] = @[],
  length_name = 1,
): seq[uint8] =
  ## Write table `CFF ` of such programs, and of parts that they share.
  ##   `more` adds entries to its dictionary.
  ##   Name that is longer moves programs on, whose place then takes two bytes.
  let
    names = runs([newSeqWith(length_name, uint8(ord('T')))])
    is_short = length_name > 64
    texts = runs([])
    parts = runs(shared)
    length_top = (if is_short: 2 else: 5) + 1 + 3 + 5 + 1 + more.len
      # Place of programs, then length and place of private.
    at_programs = 4 + names.len + (2 + 1 + 4 + length_top) + texts.len + parts.len
    private = number(4) & op(19)
    at_private = at_programs + runs(programs).len
    (high, low) = ((at_programs - 108) div 256, (at_programs - 108) mod 256)
    place = if is_short: @[uint8(247 + high), uint8(low)] else: numberLong(at_programs)
    top = place & op(17) & number(private.len) & numberLong(at_private) & op(18) & more
  @[1'u8, 0, 4, 2] & names & runs([top]) & texts & parts & runs(programs) & private & runs(own)


func cubicFace*(table: seq[uint8], count: int): seq[uint8] =
  ## Write font face with such cubic outlines, whose glyphs are as wide as their em square.
  var built = Built(ascent: 800, descent: 200, advances: @[1000], others: @{"CFF ": table})
  for _ in 1..count: built.glyphs.add newSeq[uint8]()
  let whole = built.build
  # Leave table `glyf` out by other name, so reader looks for cubic one.
  result = whole
  for i in 0 ..< result.len - 3:
    if result[i..i+3] == @[uint8(ord('g')), uint8(ord('l')), uint8(ord('y')), uint8(ord('f'))]:
      result[i] = uint8(ord('x'))
      break
