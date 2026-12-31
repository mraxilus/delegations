## Unpack font face of page, `.woff2`, into form that window reads, `.otf` or `.ttf`.
##   Page ships it packed, and reader of outlines, as `stb_truetype`, opens it unpacked alone.
##     So both draw letter from one file. Author of font face can give other version as `.otf`.
##   Authority is WOFF File Format 2.0 (W3C, 8 August 2024).
##   |---------------------|---------|-----------------------------------------------------|
##   | Part of file        | Section | What this does with it                              |
##   |---------------------|---------|-----------------------------------------------------|
##   | `UIntBase128`       | 3.1     | read, and refused where it is no shortest one       |
##   | header              | 3.2     | read for signature, flavor, tables and size of data |
##   | table directory     | 4.1     | read whole                                          |
##   | collection          | 4.2     | refused                                             |
##   | data                | 5       | unpacked, and each sum written anew                 |
##   | transformed tables  | 5.1-5.4 | refused by name                                     |
##   | metadata, private   | 6, 7    | left out, since OpenType has no place for them      |
##   |---------------------|---------|-----------------------------------------------------|
##   Tables of outlines that are transformed (`glyf`, `loca`) come from font faces of TrueType.
##     Each such one in store of repository ships as `.ttf` too, so nobody needs it unpacked.
##   Data is one stream of Brotli, codec, which is external concern (Article II.8).
##     Library is loaded as routine runs, so program that never calls it needs none.
##     `curator/overseer/src/font_files.nim` reads stream so too, for `cmap` alone.
##   Build calls this, and no program that person runs. Cost: file of 300 KB beside program.

{.experimental: "strictFuncs".}

import std/[algorithm, dynlib, strutils]


type  #  Define how library of codec is called, and what file holds.
  Decoder = proc (
    size_packed: csize_t, packed: ptr uint8, size: ptr csize_t, bytes: ptr uint8
  ): cint {.cdecl, gcsafe.}
    ## Define `BrotliDecoderDecompress` of `libbrotlidec`, which fills room of known size.

  Entry = object  ## Define table of font face: its tag, and its bytes in stream.
    tag: string
    at, length: int

const  #  Name parts of file, and what each number of tag means (3.2, 4.1).
  LIBRARY_BROTLI = "libbrotlidec.so(|.1)"  ## Name library that package `libbrotli1` installs.
  SIGNATURE = "wOF2"
  FLAVOR_COLLECTION = "ttcf"
  HEADER = 48  ## Count bytes of header.
  TAG_SPELLED = 63  ## Mark table whose tag follows in four letters.
  TAGS = [
    "cmap", "head", "hhea", "hmtx", "maxp", "name", "OS/2", "post", "cvt ", "fpgm", "glyf",
    "loca", "prep", "CFF ", "VORG", "EBDT", "EBLC", "gasp", "hdmx", "kern", "LTSH", "PCLT",
    "VDMX", "vhea", "vmtx", "BASE", "GDEF", "GPOS", "GSUB", "EBSC", "JSTF", "MATH", "CBDT",
    "CBLC", "COLR", "CPAL", "SVG ", "sbix", "acnt", "avar", "bdat", "bloc", "bsln", "cvar",
    "fdsc", "feat", "fmtx", "fvar", "gvar", "hsty", "just", "lcar", "mort", "morx", "opbd",
    "prop", "trak", "Zapf", "Silf", "Glat", "Gloc", "Feat", "Sill",
  ]
  VERSIONS_PLAIN = {"glyf": 3, "loca": 3}  ## List tables whose plain form has other version than 0.
  SUM_WHOLE = 0xB1B0AFBA'u32  ## Set what all numbers of OpenType file add up to.
  SIZE_MOST = 64 * 1024 * 1024  ## Bound font face, since file of few bytes can ask for 4 GB.
  PLACE_SUM = 8  ## Name place in table `head` where rest of that sum stands.


func part(bytes: string; at, length: int): string =
  ## Take bytes from place on, and refuse file that ends before them.
  if at > bytes.len - length:
    raise newException(ValueError, "Font face must hold `" & $length & "` bytes at `" & $at &
      "`; got `" & $bytes.len & "` in all.")
  bytes[at..<at+length]


func number(bytes: string; at, length: int): int =
  ## Read number of this many bytes, greatest first.
  for letter in bytes.part(at, length): result = result shl 8 or ord(letter)


func toBytes(value: uint32, length = 4): string =
  ## Write number in this many bytes, greatest first.
  for i in countdown(length - 1, 0): result.add chr(value shr (8 * i) and 0xff)


func sum(bytes: string): uint32 =
  ## Add numbers of four bytes, with zeros past end, as OpenType checks table.
  for i, letter in bytes: result += uint32(ord(letter)) shl (24 - 8 * (i and 3))


func length(bytes: string, at: var int): int =
  ## Read `UIntBase128`, seven bits to byte while high bit is set, and step past it (3.1).
  if bytes.number(at, 1) == 0x80:
    raise newException(ValueError, "Length must have no leading zero; got one at `" & $at & "`.")
  var value = 0'i64
  for _ in 1..5:
    let byte = bytes.number(at, 1)
    inc at
    value = value shl 7 or (byte and 0x7f)
    if value > int64(high(uint32)):
      raise newException(ValueError, "Length must stay within 32 bits; got `" & $value & "`.")
    if (byte and 0x80) == 0:
      if value > SIZE_MOST:
        raise newException(ValueError, "Font face must hold `" & $SIZE_MOST &
          "` bytes at most; got table of `" & $value & "`.")
      return int(value)
  raise newException(ValueError, "Length must take five bytes at most; got more before `" & $at &
    "`.")


func directory(bytes: string): tuple[entries: seq[Entry], at, size: int] =
  ## Read each table that file holds, where stream of them starts, and how long they are (4.1).
  if bytes.len < 4 or bytes[0..3] != SIGNATURE:
    raise newException(ValueError, "Font face must be `woff2`; got `" &
      bytes[0..<min(4, len(bytes))].escape & "`.")
  if bytes.part(4, 4) == FLAVOR_COLLECTION:
    raise newException(ValueError, "File must hold one font face; got collection.")
  result.at = HEADER
  for _ in 0..<bytes.number(12, 2):
    let flags = bytes.number(result.at, 1)
    inc result.at
    var tag: string
    if (flags and 0x3f) != TAG_SPELLED: tag = TAGS[flags and 0x3f]
    else:
      tag = bytes.part(result.at, 4)
      result.at += 4
    var version = 0
    for (name, plain) in VERSIONS_PLAIN:
      if name == tag: version = plain
    if flags shr 6 != version:
      raise newException(ValueError, "Table must stand as it is; got `" & tag & "` transformed.")
    let length = bytes.length(result.at)
    result.entries.add Entry(tag: tag, at: result.size, length: length)
    result.size += length
    if result.size > SIZE_MOST:
      raise newException(ValueError, "Font face must hold `" & $SIZE_MOST &
        "` bytes at most; got more in its tables.")


proc unpackBrotli(packed: string, size: int): string =
  ## Unpack stream of Brotli into exactly this many bytes.
  if len(packed) == 0 or size == 0:
    raise newException(ValueError, "Font face must hold some table; got none.")
  let library = loadLibPattern(LIBRARY_BROTLI)
  if library.isNil:
    raise newException(IOError, "Library `" & LIBRARY_BROTLI & "` must load; install `libbrotli1`.")
  defer: library.unloadLib
  let decode = cast[Decoder](library.symAddr("BrotliDecoderDecompress"))
  result = newString(size)
  var count = csize_t(size)
  let status = decode(
    csize_t(len(packed)), cast[ptr uint8](unsafeAddr packed[0]), addr count,
    cast[ptr uint8](addr result[0])
  )
  if status != 1 or int(count) != size:
    raise newException(
      ValueError,
      "Stream must hold `" & $size & "` bytes, as its tables say; got " & "`" & $count & "`."
    )


func assemble(flavor: string, tables: seq[tuple[tag, bytes: string]]): string =
  ## Write tables as OpenType file: directory by tag, then each on multiple of four bytes (5).
  ##   Each sum is counted anew, since format asks for that.
  var steps = 0
  while 2 shl steps <= len(tables): inc steps
  let span = 16 shl steps
  result = flavor & toBytes(uint32(len(tables)), 2) & toBytes(uint32(span), 2) &
      toBytes(uint32(steps), 2) & toBytes(uint32(16 * len(tables) - span), 2)
  var
    at = 12 + 16 * len(tables)
    place_head = -1
    behind = ""
  for (tag, bytes) in tables.sortedByIt(it.tag):
    # Sum of `head` leaves out rest of whole one, which stands in it.
    var table = bytes
    if tag == "head" and len(table) >= PLACE_SUM + 4:
      for i in PLACE_SUM ..< PLACE_SUM + 4: table[i] = '\0'
      place_head = at
    result.add tag & table.sum.toBytes & uint32(at).toBytes & uint32(len(bytes)).toBytes
    behind.add table & repeat('\0', -len(bytes) and 3)
    at += (len(bytes) + 3) and not 3
  result.add behind
  if place_head >= 0:
    let rest = toBytes(SUM_WHOLE - result.sum)
    for i, letter in rest: result[place_head+PLACE_SUM+i] = letter


proc unpackWoff2*(bytes: string): string =
  ## Give `.woff2` font face as OpenType file, with same tables byte for byte.
  ##   Raises `ValueError` where file is broken or holds table that is transformed.
  let
    (entries, at, size) = bytes.directory
    stream = bytes.part(at, bytes.number(20, 4)).unpackBrotli(size)
  var tables: seq[tuple[tag, bytes: string]]
  for entry in entries: tables.add (entry.tag, stream[entry.at..<entry.at+entry.length])
  assemble(bytes[4..7], tables)
