## Hold how `woff2` font face is unpacked, by WOFF File Format 2.0 (W3C, 8 August 2024).
##   Broken file is leaf of `leaf.nim`, changed, or one that `pack` writes here with other tables.
##   Not covered: tables that format transforms, as reader refuses them by name.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils, unittest]

import ../../src/glazier/faces
import ./leaf


const  #  Name tables of leaf, and place where directory of them starts.
  TAGS_LEAF = ["CFF ", "OS/2", "cmap", "head", "hhea", "hmtx", "maxp", "name", "post"]
  DIRECTORY = 48  ## Name place where directory of tables starts, past header.
  REFUSED_LEAST = 230  ## Expect so many of 258 changes to its stream to be noticed; 236 were.
  COUNT_TABLES = 300  ## Take more tables than one byte counts.
  TAGS_KNOWN =
      "cmapheadhheahmtxmaxpnameOS/2postcvt fpgmglyflocaprepCFF VORGEBDTEBLCgasphdmxkernLTSH" &
      "PCLTVDMXvheavmtxBASEGDEFGPOSGSUBEBSCJSTFMATHCBDTCBLCCOLRCPALSVG sbixacntavarbdatbloc" &
      "bslncvarfdscfeatfmtxfvargvarhstyjustlcarmortmorxopbdproptrakZapfSilfGlatGlocFeatSill"
    ## Hold tag of each number from 0 on, four letters each, as table of format gives them (4.1).

func word(bytes: string, at: int): uint32 = uint32(bytes[at].ord shl 8 or bytes[at+1].ord)
  ## Read number of two bytes, greatest first.

func long(bytes: string, at: int): uint32 = bytes.word(at) shl 16 or bytes.word(at + 2)
  ## Read number of four bytes, greatest first.


func table(bytes, tag: string): tuple[sum: uint32, bytes: string] =
  ## Find table of OpenType file by its tag, as OpenType Specification lays directory out.
  for i in 0..<int(bytes.word(4)):
    let at = 12 + 16 * i
    if bytes[at..<at+4] == tag:
      let (place, length) = (int(bytes.long(at + 8)), int(bytes.long(at + 12)))
      return (bytes.long(at + 4), bytes[place..<place+length])
  doAssert false, "Font face must hold table `" & tag & "`."


func tags(bytes: string): seq[string] =
  ## List tag of each table of OpenType file, in order of its directory.
  for i in 0..<int(bytes.word(4)): result.add bytes[12+16*i..<16+16*i]


func sum(bytes: string): uint32 =
  ## Add numbers of four bytes, with zeros past end, as check of table does.
  for i in countup(0, bytes.high, 4):
    for j in 0..3: result += (if i + j < bytes.len: uint32(bytes[i+j].ord) else: 0) shl (24 - 8 * j)


func with(bytes: string, at: int, changed: string): string =
  ## Give bytes with these ones at place.
  result = bytes
  for i, letter in changed: result[at+i] = letter


func long(value: int): string =
  ## Write number in four bytes, greatest first.
  for shift in [24, 16, 8, 0]: result.add chr(value shr shift and 0xff)


func toBase128(length: int): string =
  ## Write length in as few bytes as it takes, seven bits to each (3.1).
  var left = length
  result = $chr(left and 0x7f)
  while left > 0x7f:
    left = left shr 7
    result = chr(0x80 or (left and 0x7f)) & result


func toStream(bytes: string): string =
  ## Write bytes as stream of Brotli that packs none of them (RFC 7932, 9.2).
  ##   Block of 65,536 bytes at most says its length, and that it is as it is.
  const length_most = 65536
  for start in countup(0, bytes.high, length_most):
    let piece = bytes[start..<min(start+length_most, bytes.len)]
    # Bits, lowest first: no last block, length in four halves of byte, length less one, plain.
    var bits = (piece.len - 1) shl 3 or 1 shl 19
    if start == 0: bits = bits shl 1  # Size of window comes first.
    for _ in 0..2:
      result.add chr(bits and 0xff)
      bits = bits shr 8
    result.add piece
  result.add (if bytes.len == 0: '\x06' else: '\x03')  # Last block, which is empty.


func pack(tables: openArray[(string, string)], flavor = "OTTO", behind = ""): string =
  ## Write font face with these tables; `behind` stands past them, inside stream.
  var directory, data: string
  for (tag, bytes) in tables:
    directory.add "\x3F" & tag & bytes.len.toBase128
    data.add bytes
  let stream = toStream(data & behind)
  result = "wOF2" & flavor & "\0\0\0\0" & chr(tables.len shr 8) & chr(tables.len and 0xff) &
      "\0\0" & "\0\0\0\0" & stream.len.long & repeat('\0', 24) & directory & stream
  result = result.with(8, result.len.long)


template refusal(body: untyped): string =
  ## Give words by which file is refused, and none where it is not.
  var said = ""
  try: discard body
  except ValueError as failed: said = failed.msg
  said



suite "3 Overall file structure and basic data types":
  test "3.1: a length has no leading zero, five bytes at most, and 32 bits":
    # First table is `CFF `, whose length stands in one byte past its flags.
    check LEAF_WOFF2[DIRECTORY].ord == 13 and LEAF_WOFF2[DIRECTORY+1].ord == 87
    func long(length: string): string =
      ## Give file whose first length is written so.
      let bytes = LEAF_WOFF2[0..DIRECTORY] & length & LEAF_WOFF2[DIRECTORY+2..^1]
      bytes.with(8, bytes.len.long)
    check "leading zero" in refusal(unpackWoff2(long("\x80\x57")))
    check "five bytes" in refusal(unpackWoff2(long("\x81\x80\x80\x80\x80\x00")))
    check "32 bits" in refusal(unpackWoff2(long("\x90\x80\x80\x80\x00")))
    # Largest one is read whole, and then refused as size, before anything takes room for it.
    check "`4294967295`" in refusal(unpackWoff2(long("\x8F\xFF\xFF\xFF\x7F")))
    check "more in its tables" in refusal(unpackWoff2(long("\xA0\x80\x80\x00")))


  test "3.2: the signature names the format, and a reserved field is no reason to refuse":
    check "`woff2`" in refusal(unpackWoff2(LEAF_WOFF2.with(0, "wOFF")))
    check "`woff2`" in refusal(unpackWoff2(LEAF_OTF))
    for flavor in ["\0\1\0\0", "true"]:
      check unpackWoff2(LEAF_WOFF2.with(4, flavor))[0..3] == flavor
    check "`ABCD`" in refusal(unpackWoff2(LEAF_WOFF2.with(4, "ABCD")))
    check unpackWoff2(LEAF_WOFF2.with(14, "\x01\x02")) == unpackWoff2(LEAF_WOFF2)
    check unpackWoff2(LEAF_WOFF2.with(16, "\x00\x00\x00\x09")) == unpackWoff2(LEAF_WOFF2)


  test "3: nothing stands between two parts of a file or past the last one, but padding":
    func sized(bytes: string): string = bytes.with(8, bytes.len.long)
      ## Give file that states length that it has.
    check "length" in refusal(unpackWoff2(LEAF_WOFF2 & "\0"))  # Header states another length.
    for count in 5..8:  # Each place where file can end, against multiple of four.
      let
        plain = pack({"a   ": repeat('a', count)})
        whole = unpackWoff2(plain)
        padding = repeat('\0', -plain.len and 3)
        at_words = plain.len + padding.len
        words = sized((plain & padding & "words").with(28, at_words.long & long(5) & long(9)))
        own = sized((words & "\0\0\0" & "own").with(40, long(at_words + 8) & long(3)))
      check unpackWoff2(sized(plain & padding)) == whole
      check "nothing" in refusal(unpackWoff2(sized(plain & padding & "\0\0\0\0")))
      if padding.len > 0:
        check "nothing" in refusal(unpackWoff2(sized(plain & repeat('x', padding.len))))
      # Words about font face and data of its author stand behind it, in this order (6, 7).
      check unpackWoff2(words) == whole and unpackWoff2(own) == whole
      check "nothing" in refusal(unpackWoff2(sized(own & "\0")))
      for between in [repeat('x', max(padding.len, 4)), padding & "\0\0\0\0"]:
        let at = plain.len + between.len
        check "nothing" in refusal(unpackWoff2(
          sized((plain & between & "words").with(28, at.long & long(5) & long(9)))
        ))
      if padding.len > 0:
        check "nothing" in refusal(unpackWoff2(words.with(plain.len, repeat('x', padding.len))))
      for (place, value) in {28: at_words + 4, 28: at_words - 4, 32: 100, 40: at_words, 44: 100}:
        check "nothing" in refusal(unpackWoff2(own.with(place, value.long)))



suite "4 Font directory":
  test "4.1: a table keeps its tag, whether by number or by letters":
    func spelled(tag: string): string =
      ## Give file whose first table names its tag by letters.
      let bytes = LEAF_WOFF2[0..<DIRECTORY] & "\x3F" & tag & LEAF_WOFF2[DIRECTORY+1..^1]
      bytes.with(8, bytes.len.long)
    check unpackWoff2(LEAF_WOFF2).tags == TAGS_LEAF
    check unpackWoff2(spelled("CFF ")) == unpackWoff2(LEAF_WOFF2)
    for number in 0..62:
      let
        tag = TAGS_KNOWN[4*number..<4*number+4]
        flags = number or (if tag in ["glyf", "loca"]: 0xC0 else: 0)  # Plain form of both is 3.
        changed = LEAF_WOFF2.with(DIRECTORY, $chr(flags))
      if tag in TAGS_LEAF[1..^1]: check "`" & tag & "` twice" in refusal(unpackWoff2(changed))
      else: check unpackWoff2(changed).tags == sorted(TAGS_LEAF[1..^1] & tag)
    check "twice" in refusal(unpackWoff2(spelled("post")))
    # Directory of OpenType runs by tag, wherever table stood before.
    let last = unpackWoff2(spelled("zzzz"))
    check last.tags == TAGS_LEAF[1..^1] & "zzzz"
    check last.table("zzzz").bytes == LEAF_OTF.table("CFF ").bytes
    check last.table("post") == LEAF_OTF.table("post")


  test "4.1: a table that is transformed, or by a way that nobody knows, is refused by its name":
    for (flags, tag) in [("\x0A", "glyf"), ("\x0B", "loca"), ("\x43", "hmtx"), ("\x4D", "CFF ")]:
      check "`" & tag & "`" in refusal(unpackWoff2(LEAF_WOFF2.with(DIRECTORY, flags)))
    check "collection" in refusal(unpackWoff2(LEAF_WOFF2.with(4, "ttcf")))



suite "5 Compressed data format":
  test "5: each table comes back byte for byte, and each sum of the file is right":
    let unpacked = unpackWoff2(LEAF_WOFF2)
    check unpacked[0..<12] == LEAF_OTF[0..<12]  # Flavor, count of tables, and three from count.
    check unpacked.sum == 0xB1B0AFBA'u32
    for tag in TAGS_LEAF:
      let (given, wanted) = (unpacked.table(tag), LEAF_OTF.table(tag))
      if tag != "head":
        check given == wanted
      else:
        # Encoder marks face as packed once (bit 11 of flags), and sum of whole file follows.
        check given.bytes[0..7] == wanted.bytes[0..7]
        check given.bytes[12..15] == wanted.bytes[12..15]
        check given.bytes.word(16) == (wanted.bytes.word(16) or 0x800)
        check given.bytes[18..^1] == wanted.bytes[18..^1]
        check given.sum == given.bytes.with(8, "\0\0\0\0").sum


  test "5: tables that do not fill the stream are refused, and so is a stream that is broken":
    for length in ["\x56", "\x58"]:
      check "bytes" in refusal(unpackWoff2(LEAF_WOFF2.with(DIRECTORY + 1, length)))
    let start = LEAF_WOFF2.len - int(LEAF_WOFF2.long(20))
    var refused = 0
    for at in start..<LEAF_WOFF2.len:
      # Change can by chance give other letters of same count, which nobody can tell from others.
      let said = refusal(unpackWoff2(LEAF_WOFF2.with(at, $chr(LEAF_WOFF2[at].ord xor 0xff))))
      if said.len > 0: inc refused
    checkpoint $refused & " of " & $(LEAF_WOFF2.len - start)
    check refused >= REFUSED_LEAST
    check "bytes" in refusal(unpackWoff2({"a   ": "one"}.pack(behind = "more")))
    # Stream ends before its room does, and what stands behind it is no part of it.
    let longer = LEAF_WOFF2 & "\0\0\0\0"
    check "past its end" in
      refusal(
        unpackWoff2(longer.with(8, longer.len.long).with(20, long(int(LEAF_WOFF2.long(20)) + 4)))
      )



suite "Internal: Faces":
  test "a file with no table is refused, as nothing could be read of it":
    check "none" in refusal(unpackWoff2(pack([])))


  test "a file that ends early is refused at each length":
    for length in 0..<LEAF_WOFF2.len: check refusal(unpackWoff2(LEAF_WOFF2[0..<length])).len > 0


  test "a font face of many tables, and of more than 65,536 bytes, comes back whole":
    # Each count of file takes more bytes here than it does for leaf.
    var tables: seq[(string, string)]
    for i in 0..<COUNT_TABLES:
      tables.add ("t" & align($i, 3, '0'), repeat(chr(i and 0xff), 401 + i))
    let unpacked = unpackWoff2(tables.pack)
    check unpacked.len > 65536
    check unpacked.tags == tables.mapIt(it[0])
    for (tag, bytes) in tables: check unpacked.table(tag) == (bytes.sum, bytes)
