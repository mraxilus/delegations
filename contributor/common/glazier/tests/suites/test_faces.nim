## Hold how `woff2` font face is unpacked, by WOFF File Format 2.0 (W3C, 8 August 2024).
##   Nothing here packs font face, so each broken file is leaf of `leaf.nim`, changed.
##   Not covered: tables that format transforms, as reader refuses them by name.

{.experimental: "strictFuncs".}

import std/[algorithm, strutils, unittest]

import ../../src/glazier/faces
import ./leaf


const  #  Name tables of leaf, and place where directory of them starts.
  TAGS_LEAF = ["CFF ", "OS/2", "cmap", "head", "hhea", "hmtx", "maxp", "name", "post"]
  DIRECTORY = 48  ## Name place where directory of tables starts, past header.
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
      LEAF_WOFF2[0..DIRECTORY] & length & LEAF_WOFF2[DIRECTORY+2..^1]
    check "leading zero" in refusal(unpackWoff2(long("\x80\x57")))
    check "five bytes" in refusal(unpackWoff2(long("\x81\x80\x80\x80\x80\x00")))
    check "32 bits" in refusal(unpackWoff2(long("\x90\x80\x80\x80\x00")))
    # Largest one is read whole, and then refused as size, before anything takes room for it.
    check "`4294967295`" in refusal(unpackWoff2(long("\x8F\xFF\xFF\xFF\x7F")))
    check "more in its tables" in refusal(unpackWoff2(long("\xA0\x80\x80\x00")))


  test "3.2: the signature names the format, and a reserved field is no reason to refuse":
    check "`woff2`" in refusal(unpackWoff2(LEAF_WOFF2.with(0, "wOFF")))
    check "`woff2`" in refusal(unpackWoff2(LEAF_OTF))
    check unpackWoff2(LEAF_WOFF2.with(14, "\x01\x02")) == unpackWoff2(LEAF_WOFF2)
    check unpackWoff2(LEAF_WOFF2.with(16, "\x00\x00\x00\x09")) == unpackWoff2(LEAF_WOFF2)



suite "4 Font directory":
  test "4.1: a table keeps its tag, whether by number or by letters":
    func spelled(tag: string): string =
      ## Give file whose first table names its tag by letters.
      LEAF_WOFF2[0..<DIRECTORY] & "\x3F" & tag & LEAF_WOFF2[DIRECTORY+1..^1]
    check unpackWoff2(LEAF_WOFF2).tags == TAGS_LEAF
    check unpackWoff2(spelled("CFF ")) == unpackWoff2(LEAF_WOFF2)
    for number in 0..62:
      let
        tag = TAGS_KNOWN[4*number..<4*number+4]
        flags = number or (if tag in ["glyf", "loca"]: 0xC0 else: 0)  # Plain form of both is 3.
        given = unpackWoff2(LEAF_WOFF2.with(DIRECTORY, $chr(flags)))
      check given.tags == sorted(TAGS_LEAF[1..^1] & tag)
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
    check unpackWoff2(LEAF_WOFF2.with(4, "\0\1\0\0"))[0..3] == "\0\1\0\0"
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
    for at in DIRECTORY + 20 ..< LEAF_WOFF2.len:
      # Each bit of stream counts, though change can by chance give other letters of same count.
      let changed = LEAF_WOFF2.with(at, $chr(LEAF_WOFF2[at].ord xor 0xff))
      discard refusal(unpackWoff2(changed))  # Refused, or read; never past its end.



suite "Internal: Faces":
  test "a file with no table is refused, as nothing could be read of it":
    check "none" in refusal(unpackWoff2(LEAF_WOFF2.with(12, "\0\0")))


  test "a file that ends early is refused at each length":
    for length in 0..<LEAF_WOFF2.len: check refusal(unpackWoff2(LEAF_WOFF2[0..<length])).len > 0
