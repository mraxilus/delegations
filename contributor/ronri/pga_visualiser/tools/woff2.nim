## Unpack `woff2` font face into OpenType, so window draws letters from file that page ships.
##
## `stb_truetype`, which window reads outlines through, opens OpenType and TrueType alone.
##   Author of Commit Mono publishes `otf` of another version, whose figure 1 has other shape.
##   So window takes page's own bytes, and two front-ends cannot draw two letters for one.
## `woff2` keeps every table in one Brotli stream, and no Nim import decodes Brotli.
##   `libbrotlidec` is loaded at run, as `curator/overseer/src/font_files.nim` does.
##   Original stands there (Article II.9): it reads `cmap` alone, for check of characters.
## Tables that format transforms, `glyf`, `loca` and `hmtx`, are refused rather than rebuilt.
##   Commit Mono keeps its outlines in `CFF `, which is never transformed.
##
## Cost: file written is as large as font face unpacked, about 300 kB.

{.experimental: "strictFuncs".}

import std/[algorithm, dynlib, sequtils, strutils]



#[ Format ]#

type
  DecodeBrotli = proc (
    size_encoded: csize_t, encoded: ptr uint8, size_decoded: ptr csize_t, decoded: ptr uint8
  ): cint {.cdecl, gcsafe.}
    ## Define `BrotliDecoderDecompress` of `libbrotlidec`: one-shot decode into sized buffer.

  Entry = object  ## Define one table of font face: its name, and its bytes in stream.
    tag: string
    at, length: int

const
  LIBRARY_BROTLI = "libbrotlidec.so(|.1)"
    ## Name library that package `libbrotli1` installs, as `dynlib` names it.
  SIGNATURE_WOFF2* = "wOF2"  ## Spell bytes that `woff2` file opens with.
  HEADER_WOFF2 = 48  ## Count bytes before its directory of tables.
  TAGS = [
    "cmap", "head", "hhea", "hmtx", "maxp", "name", "OS/2", "post", "cvt ", "fpgm", "glyf",
    "loca", "prep", "CFF ", "VORG", "EBDT", "EBLC", "gasp", "hdmx", "kern", "LTSH", "PCLT",
    "VDMX", "vhea", "vmtx", "BASE", "GDEF", "GPOS", "GSUB", "EBSC", "JSTF", "MATH", "CBDT",
    "CBLC", "COLR", "CPAL", "SVG ", "sbix", "acnt", "avar", "bdat", "bloc", "bsln", "cvar",
    "fdsc", "feat", "fmtx", "fvar", "gvar", "hsty", "just", "lcar", "mort", "morx", "opbd",
    "prop", "trak", "Zapf", "Silf", "Glat", "Gloc", "Feat", "Sill",
  ]
    ## List tables that format names by number, in its own order.
  TRANSFORMED = [("glyf", 0), ("loca", 0), ("hmtx", 1)]
    ## List tables that format rewrites, with version that marks each so.


func wordAt(bytes: string, at: int): int = (bytes[at].ord shl 8) or bytes[at+1].ord
  ## Read number of two bytes, greatest first.


func longAt(bytes: string, at: int): int = (bytes.wordAt(at) shl 16) or bytes.wordAt(at + 2)
  ## Read number of four bytes, greatest first.


func toWord(value: int): string = $chr(value shr 8 and 0xff) & $chr(value and 0xff)
  ## Write number as two bytes, greatest first.


func toLong(value: int): string = (value shr 16 and 0xffff).toWord & (value and 0xffff).toWord
  ## Write number as four bytes, greatest first.



#[ Unpacking ]#

func base128(bytes: string, at: var int): int =
  ## Read `UIntBase128`, seven bits to byte while high bit is set, and step past it.
  for _ in 1..5:
    let byte = bytes[at].ord
    inc at
    result = (result shl 7) or (byte and 0x7f)
    if (byte and 0x80) == 0: return
  raise newException(ValueError, "`UIntBase128` must take five bytes at most; got more.")


func directory*(bytes: string): tuple[entries: seq[Entry], at: int] =
  ## Read each table that file holds, and where stream of their bytes starts.
  if not bytes.startsWith(SIGNATURE_WOFF2):
    raise newException(ValueError, "Font face must be `woff2`; got `" & bytes[0..3].escape & "`.")
  var
    at = HEADER_WOFF2
    offset = 0
  for _ in 0..<bytes.wordAt(12):
    let flags = bytes[at].ord
    inc at
    var tag: string
    if (flags and 0x3f) < TAGS.len: tag = TAGS[flags and 0x3f]
    else:
      tag = bytes[at..<at+4]
      at += 4
    if (tag, flags shr 6) in TRANSFORMED:
      raise newException(ValueError, "Table must stand as it is; got `" & tag & "` transformed.")
    let length = bytes.base128(at)
    result.entries.add Entry(tag: tag, at: offset, length: length)
    offset += length
  result.at = at


proc decodeBrotli(encoded: string, size: int): string =
  ## Decode Brotli stream into exactly `size` bytes through `libbrotlidec`, loaded at run.
  let library = loadLibPattern(LIBRARY_BROTLI)
  if library.isNil:
    raise newException(IOError, "Library `" & LIBRARY_BROTLI & "` must load; install `libbrotli1`.")
  defer: library.unloadLib
  let decode = cast[DecodeBrotli](library.symAddr("BrotliDecoderDecompress"))
  result = newString(size)
  var decoded = csize_t(size)
  let status = decode(
    csize_t(encoded.len), cast[ptr uint8](unsafeAddr encoded[0]), addr decoded,
    cast[ptr uint8](addr result[0]),
  )
  if status != 1 or int(decoded) != size:
    raise newException(
      IOError, "Stream must hold `" & $size & "` bytes; got `" & $decoded & "`.",
    )


func assembleOpenType*(signature: string, tables: seq[tuple[tag, bytes: string]]): string =
  ## Write tables as OpenType file: directory sorted by name, then each on multiple of 4 bytes.
  ##   Sums of check are left zero, since what reads this file asks for none.
  let sorted = tables.sortedByIt(it.tag)
  var power = 1
  while 2 * power <= sorted.len: power *= 2
  result = signature & sorted.len.toWord & (16 * power).toWord
  var steps = 0
  while 1 shl (steps + 1) <= sorted.len: inc steps
  result.add steps.toWord & (16 * (sorted.len - power)).toWord
  var at = 12 + 16 * sorted.len
  for table in sorted:
    result.add table.tag & 0.toLong & at.toLong & table.bytes.len.toLong
    at += (table.bytes.len + 3) div 4 * 4
  for table in sorted:
    result.add table.bytes & repeat('\0', (4 - table.bytes.len mod 4) mod 4)


proc unpackWoff2*(bytes: string): string =
  ## Write `woff2` font face as OpenType one, with same tables byte for byte.
  let
    (entries, at) = bytes.directory
    stream = bytes[at..<at+bytes.longAt(20)].decodeBrotli(entries.foldl(a + b.length, 0))
  assembleOpenType(
    bytes[4..7], entries.mapIt((tag: it.tag, bytes: stream[it.at..<it.at+it.length]))
  )
