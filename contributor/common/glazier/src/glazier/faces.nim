## Unpack font face of page, `.woff2`, into form that window reads, `.otf` or `.ttf`.
##   Page ships it packed, and reader of outlines, as `stb_truetype`, opens it unpacked alone.
##     So both draw letter from one file. Author of font face can give other version as `.otf`.
##   Authority is WOFF File Format 2.0 (W3C, 8 August 2024).
##   |---------------------|---------|-----------------------------------------------------|
##   | Part of file        | Section | What this does with it                              |
##   |---------------------|---------|-----------------------------------------------------|
##   | `UIntBase128`       | 3.1     | read, and refused where it is no shortest one       |
##   | order of parts      | 3       | held, so nothing stands between two or past last    |
##   | header              | 3.2     | read, but for size of font face and its version     |
##   | table directory     | 4.1     | read whole                                          |
##   | collection          | 4.2     | refused                                             |
##   | data                | 5       | unpacked, and each sum written anew                 |
##   | transformed tables  | 5.1-5.4 | refused by name                                     |
##   | metadata, private   | 6, 7    | left out, since OpenType has no place for them      |
##   |---------------------|---------|-----------------------------------------------------|
##   Tables of outlines that are transformed (`glyf`, `loca`) come from font faces of TrueType.
##     Store of repository has no `.woff2` of that kind, and holds those font faces as `.ttf`.
##   Data is one stream of Brotli, codec, which is external concern (Article II.8).
##     Library is loaded as routine runs, so program that never calls it needs none.
##     `curator/overseer/src/font_files.nim` reads stream so too, for `cmap` alone.
##   Build calls this, and no program that person runs. Cost: file of 300 KB beside program.

{.experimental: "strictFuncs".}

import std/[algorithm, dynlib, strutils]


type  #  Define how library of codec is called, and what file holds.
  Decoder = distinct pointer  ## Define state of `libbrotlidec` for one stream.

  Begin = proc (alloc, free, opaque: pointer): Decoder {.cdecl, gcsafe.}
    ## Define `BrotliDecoderCreateInstance`.

  Decode = proc (
    decoder: Decoder, left: ptr csize_t, next: ptr ptr uint8, room: ptr csize_t,
    at: ptr ptr uint8, total: ptr csize_t
  ): cint {.cdecl, gcsafe.}
    ## Define `BrotliDecoderDecompressStream`, which says what it left of stream.
    ##   Its shorter call says success, and hides bytes that stand behind stream.

  Finish = proc (decoder: Decoder) {.cdecl, gcsafe.}  ## Define `BrotliDecoderDestroyInstance`.

  Entry = object  ## Define table of font face: its tag, and its bytes in stream.
    tag: string
    at, length: int

const  #  Name parts of file, and what each number of tag means (3.2, 4.1).
  LIBRARY_BROTLI = "libbrotlidec.so(|.1)"  ## Name library that package `libbrotli1` installs.
  SIGNATURE = "wOF2"
  FLAVOR_COLLECTION = "ttcf"
  FLAVORS = ["OTTO", "\0\1\0\0", "true"]
    ## List kinds of font face: with cubic outlines, with those of TrueType, and same as Apple says.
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
  PLACES_BEHIND = [28, 40]
    ## Name places in header that say where words of author stand, and own data.
  STATUS_WHOLE = 1  ## Tell stream that ended, i.e. `BROTLI_DECODER_RESULT_SUCCESS`.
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

func padded(length: int): int = (length + 3) and not 3
  ## Give length up to next multiple of four, on which each part of file starts.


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
  if bytes[4..7] notin FLAVORS:
    raise newException(ValueError, "Kind of font face must be known; got `" & bytes[4..7] & "`.")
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
    for entry in result.entries:
      if entry.tag == tag:
        raise newException(ValueError, "Table must stand once; got `" & tag & "` twice.")
    result.entries.add Entry(tag: tag, at: result.size, length: length)
    result.size += length
    if result.size > SIZE_MOST:
      raise newException(ValueError, "Font face must hold `" & $SIZE_MOST &
        "` bytes at most; got more in its tables.")


func checkParts(bytes: string, at_last: int) =
  ## Raise unless parts of file follow each other to its end, with padding alone between them (3).
  ##   Stream of tables ends at `at_last`. Words of its author and own data can stand behind it.
  if bytes.number(8, 4) != bytes.len:
    raise newException(ValueError, "Header must state length `" & $bytes.len & "` of file; got `" &
      $bytes.number(8, 4) & "`.")
  var
    last = at_last
    is_whole = true
  for place in PLACES_BEHIND:
    let (at, length) = (bytes.number(place, 4), bytes.number(place + 4, 4))
    if at == 0 and length == 0: continue
    is_whole = is_whole and at == last.padded and at <= bytes.len and
        bytes[last..<at].allCharsInSet({'\0'})
    if not is_whole: break
    last = at + length
  # Own data ends file, and any other part can have padding behind it (7).
  let end_most = if bytes.number(PLACES_BEHIND[1], 4) != 0: last else: last.padded
  is_whole = is_whole and last <= bytes.len and bytes.len <= end_most and
      bytes[last..^1].allCharsInSet({'\0'})
  if not is_whole:
    raise newException(ValueError, "Parts of file must follow each other, with nothing between " &
      "them but padding; got other bytes, or part elsewhere.")


proc unpackBrotli(packed: string, size: int): string =
  ## Unpack stream of Brotli into exactly this many bytes, and refuse any that stand behind it.
  if len(packed) == 0 or size == 0:
    raise newException(ValueError, "Font face must hold some table; got none.")
  let library = loadLibPattern(LIBRARY_BROTLI)
  if library.isNil:
    raise newException(IOError, "Library `" & LIBRARY_BROTLI & "` must load; install `libbrotli1`.")
  defer: library.unloadLib
  let
    begin = cast[Begin](library.symAddr("BrotliDecoderCreateInstance"))
    decode = cast[Decode](library.symAddr("BrotliDecoderDecompressStream"))
    finish = cast[Finish](library.symAddr("BrotliDecoderDestroyInstance"))
    decoder = begin(nil, nil, nil)
  defer: finish(decoder)
  result = newString(size)
  var
    (left, room, total) = (csize_t(len(packed)), csize_t(size), csize_t(0))
    next = cast[ptr uint8](unsafeAddr packed[0])
    at = cast[ptr uint8](addr result[0])
  let status = decoder.decode(addr left, addr next, addr room, addr at, addr total)
  if status != STATUS_WHOLE or room != 0:
    raise newException(ValueError, "Stream must hold `" & $size & "` bytes, as its tables say; " &
      "got `" & $total & "` with status `" & $status & "`.")
  if left != 0:
    raise newException(ValueError, "Stream must fill its part of file; got `" & $left &
      "` bytes past its end.")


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
    at += len(bytes).padded
  result.add behind
  if place_head >= 0:
    let rest = toBytes(SUM_WHOLE - result.sum)
    for i, letter in rest: result[place_head+PLACE_SUM+i] = letter


proc unpackWoff2*(bytes: string): string =
  ## Give `.woff2` font face as OpenType file, with same tables byte for byte.
  ##   Raises `ValueError` where file is broken or holds table that is transformed.
  let
    (entries, at, size) = bytes.directory
    packed = bytes.part(at, bytes.number(20, 4))
  bytes.checkParts(at + len(packed))
  let stream = packed.unpackBrotli(size)
  var tables: seq[tuple[tag, bytes: string]]
  for entry in entries: tables.add (entry.tag, stream[entry.at..<entry.at+entry.length])
  assemble(bytes[4..7], tables)
