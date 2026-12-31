## Give suites their reader of PNG files, their pictures, and system that refuses bytes.
##   Reader takes file apart by text of Portable Network Graphics Specification, Third Edition.
##     It shares only zlib with writer, and works checksum out bit by bit, as 5.5 states it.

{.experimental: "strictFuncs".}

import std/[os, oserrors, random, sequtils, strutils, tempfiles, unittest]


{.passL: "-lz".}
proc uncompress2(into: ptr uint8, room: ptr culong, packed: ptr uint8, count: ptr culong): cint
  {.importc, header: "<zlib.h>".}
  ## Unpack whole stream of zlib, give 0 where it ends well, and count bytes that it took (10.1).


type  #  Define pixels of tests, and what file is taken apart into.
  Rgb* = object  ## Define pixel by its lights; writers take it as bytes or as number.
    red*, green*, blue*: uint8

  Part* = tuple[kind: string, data: seq[uint8]]  ## Define one chunk whose checksum holds.

  Picture* = object  ## Define picture as reader finds it, first row at top.
    width*, height*: int
    pixels*: seq[Rgb]
    parts*: seq[Part]
    packed*, rows*: seq[uint8]  ## Hold image data as file packs it, and as it unpacks.

  Look* {.pure.} = enum  ## Define what sample shows, from best packed to worst.
    Flat, Shaded, Noise

const  #  Fix form of file, and bounds that writers state.
  SIGNATURE = @[0x89'u8, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
  SIDE_MOST* = 1_431_655_765
    ## Bound sides that writers take: row past it holds 2^32 bytes or more.
  BYTES_CHUNK_MOST* = 32768  ## Bound data of one chunk, as header of writer says.



randomize(0)  # Each suite does so again, so its samples stay as they are where suites move.



#[ Reader ]#

func number*(bytes: openArray[uint8], at: int): uint32 =
  ## Read number of four bytes, greatest first (7.1).
  for i in 0..3: result = result shl 8 or uint32(bytes[at+i])


func checksum(bytes: openArray[uint8]): uint32 =
  ## Compute checksum bit by bit (5.5).
  result = 0xffffffff'u32
  for one in bytes:
    result = result xor uint32(one)
    for _ in 1..8:
      result = if (result and 1) == 1: 0xedb88320'u32 xor (result shr 1) else: result shr 1
  result = not result


func takeApart(file: seq[uint8]): seq[Part] =
  ## Split file into chunks, and stop where one breaks layout of 5.3.
  doAssert file[0..<8] == SIGNATURE  # 5.2
  var at = 8
  while at < file.len:
    let
      count = int(file.number(at))
      named = file[at+4..<at+8+count]
    doAssert file.number(at + 8 + count) == named.checksum  # 5.3, 5.5
    result.add (named[0..3].mapIt(char(it)).foldl(a & b, ""), named[4..^1])
    at += 12 + count
  doAssert at == file.len  # 5.3


proc unpack*(packed: seq[uint8]; width, height: int): seq[uint8] =
  ## Unpack rows of picture, each behind its filter.
  result = newSeq[uint8]((3 * width + 1) * height)
  var (room, count) = (culong(result.len), culong(packed.len))
  let status = uncompress2(addr result[0], addr room, addr packed[0], addr count)
  doAssert status == 0  # 10.1
  doAssert int(count) == packed.len  # 11.2.3: no byte trails stream.
  doAssert int(room) == result.len  # 7.2


func unfilter*(rows: seq[uint8]; width, height: int): seq[Rgb] =
  ## Take filter off each row.
  let stride = 3 * width + 1
  for y in 0..<height:
    doAssert rows[y*stride] == 0  # 9.2, type 0: each byte stands as it is.
    for x in 0..<width:
      let at = y * stride + 1 + 3 * x
      result.add Rgb(red: rows[at], green: rows[at+1], blue: rows[at+2])


proc readPicture*(path: string): Picture =
  ## Read picture back by text of authority, as viewer that knows no films.
  result.parts = cast[seq[uint8]](readFile(path)).takeApart
  let header = result.parts[0].data
  result.width = int(header.number(0))
  result.height = int(header.number(4))
  for (kind, data) in result.parts:
    if kind == "IDAT": result.packed.add data  # 10.2
  result.rows = result.packed.unpack(result.width, result.height)
  result.pixels = result.rows.unfilter(result.width, result.height)



#[ Pictures ]#

proc sample*(look: Look; width, height: int): seq[Rgb] =
  ## Draw picture of so many pixels.
  let tone = rand(255)
  for y in 0..<height:
    for x in 0..<width:
      result.add case look
        of Look.Flat: Rgb(red: uint8(tone), green: 7, blue: 200)
        of Look.Shaded: Rgb(red: uint8((x * 3 + tone) and 255), green: uint8(y and 255), blue: 9)
        of Look.Noise: Rgb(red: uint8(rand(255)), green: uint8(rand(255)), blue: uint8(rand(255)))


func flipped*(pixels: seq[Rgb], width: int): seq[Rgb] =
  ## Turn order of rows round, as OpenGL reads window back.
  for row in countdown(pixels.len div width - 1, 0):
    result.add pixels[row*width..<(row+1)*width]


func bytes*(pixels: seq[Rgb]): seq[uint8] =
  ## Put lights of each pixel in row, as OpenGL reads window back.
  for pixel in pixels: result.add [pixel.red, pixel.green, pixel.blue]


proc numbers*(pixels: seq[Rgb]): seq[uint32] =
  ## Put each pixel in one number, as canvas of page holds it, under any alpha.
  pixels.mapIt(
    uint32(it.red) or uint32(it.green) shl 8 or uint32(it.blue) shl 16 or uint32(rand(255)) shl 24
  )

func isIn*(words, message: string): bool = words in message
  ## Tell whether message holds those words.


template expectStop*(words: string, body: untyped) =
  ## Fail test unless body stops program with message that holds those words.
  ##   Check stands here, since `check` in routine fails program and still calls its test good.
  block:
    var message = ""
    try: body
    except AssertionDefect as defect: message = defect.msg
    check words.isIn(message)


template withFolder*(folder, body: untyped) =
  ## Run body with folder of its own, which goes afterwards.
  block:
    let folder = createTempDir("glazier_", "")
    defer: removeDir folder
    body



#[ Digests ]#

type  #  Define numbers and digests that suites share with scripts.
  Lots* = object  ## Define generator of numbers that script beside suite shares.
    state: int64

  Digest* = distinct uint64  ## Define digest of many pictures, by FNV-1a over eight bytes at once.

func initLots*(): Lots = Lots(state: 1)
  ## Begin generator, which is that of Lehmer with factor 48271.


func next*(lots: var Lots, most: int): int =
  ## Draw next number of 0 .. `most`.
  lots.state = lots.state * 48271 mod 2147483647
  int(lots.state mod (most + 1))

func initDigest*(): Digest = Digest(0xcbf29ce484222325'u64)
  ## Begin digest.


func add*(digest: var Digest, pixels: openArray[uint8]) =
  ## Add picture, whose bytes come in eights.
  for at in countup(0, pixels.high, 8):
    var eight = 0'u64
    for i in countdown(7, 0): eight = eight shl 8 or pixels[at+i]
    digest = Digest((uint64(digest) xor eight) * 0x100000001b3'u64)


func `==`*(a, b: Digest): bool {.borrow.}

func `$`*(digest: Digest): string = "0x" & uint64(digest).toHex
  ## Write digest as code spells it.



#[ System ]#

when defined(windows):
  const MEMORY_MISSING* = OSErrorCode(8)  ## Spell `ERROR_NOT_ENOUGH_MEMORY`.
else:
  from std/posix import ENOMEM

  let MEMORY_MISSING* = OSErrorCode(ENOMEM)  ## Name want of memory, as each other system does.

when defined(posix):
  import std/posix

  const OWNER_OTHER* = Uid(65534)  ## Name owner who may do least, i.e. nobody.


  template withoutRoot*(folder: string, body: untyped) =
    ## Run body as owner whom rights bind, since root writes whatever they say.
    ##   Folder and what it holds go to that owner, and come back.
    ##   So does folder of temporary files where root alone may enter it, as `koch` gives each test
    ##       file one.
    block:
      let
        is_root = geteuid() == 0
        folder_shared = getTempDir().normalizedPath
        is_private = is_root and fpOthersWrite notin folder_shared.getFilePermissions
      proc giveAll(owner: Uid) =
        ## Give owner folders, and all that first one holds.
        if is_private: doAssert chown(cstring(folder_shared), owner, Gid(owner)) == 0
        for path in walkDirRec(folder).toSeq & folder:
          doAssert chown(cstring(path), owner, Gid(owner)) == 0
      if is_root:
        giveAll(OWNER_OTHER)
        doAssert seteuid(OWNER_OTHER) == 0
      try: body
      finally:
        if is_root:
          doAssert seteuid(0) == 0
          giveAll(Uid(0))
else:
  template withoutRoot*(folder: string, body: untyped) = body
    ## Run body, since read-only file binds each owner there.

when defined(linux):
  import std/options
  export posix.chown, posix.EFBIG, posix.EISDIR, posix.ELOOP, posix.ENAMETOOLONG, posix.ENOENT,
    posix.ENOSPC, posix.ESPIPE, posix.geteuid, posix.Gid, posix.stat, posix.Stat, posix.Uid


  proc isGiven*(path, name, value: cstring; count: csize_t): bool =
    ## Give file attribute, and tell whether file system holds such.

    proc setxattr(path, name, value: cstring; count: csize_t; flags: cint): cint {.
      header: "<sys/xattr.h>", importc
    .}
      ## Give file attribute, with answer 0 where system did.

    setxattr(path, name, value, count, 0) == 0


  proc attribute*(path, name: string): Option[string] =
    ## Read attribute of file, or nothing where it has none of that name.

    proc getxattr(path, name: cstring; value: ptr char; room: csize_t): int {.
      header: "<sys/xattr.h>", importc
    .}
      ## Write value of attribute, and count its bytes.

    var value: array[256, char]
    let count = getxattr(cstring(path), cstring(name), addr value[0], csize_t(value.len))
    if count >= 0: some(value.toOpenArray(0, count - 1).substr) else: none(string)


  proc isGivenList*(folder: string): bool =
    ## Give folder list of more people who may read each new file in it, where its disk holds such.
    ##   List is that of `acl(5)`: version, then tag, rights and number of each entry.
    var list = @[2'u8, 0, 0, 0]
    for (tag, rights, id) in [(1, 7, -1), (2, 4, 1234), (4, 5, -1), (16, 5, -1), (32, 0, -1)]:
      list.add [uint8(tag), 0, uint8(rights), 0]
      for shift in [0, 8, 16, 24]: list.add uint8(int32(id) shr shift and 0xff)
    isGiven(
      cstring(folder), "system.posix_acl_default", cast[cstring](addr list[0]), csize_t(list.len)
    )


  proc rightsWhole*(path: string): int =
    ## Read rights of file with bits that name its owner to each run, which library leaves out.
    var status: Stat
    doAssert stat(cstring(path), status) == 0
    int(status.st_mode) and 0o7777


  type Usage {.header: "<malloc.h>", importc: "struct mallinfo2".} = object
    ## Define what C library says of its memory.
    uordblks, hblkhd: csize_t

  proc mallinfo2(): Usage {.importc, header: "<malloc.h>".}
    ## Read what C library has in use, in blocks of its own and in blocks of system.


  proc bytesInUse*(): int =
    ## Count bytes that C library has given out, which is where zlib takes its own.
    let usage = mallinfo2()
    int(usage.uordblks) + int(usage.hblkhd)

  proc filesOpen*(): int = walkDir("/proc/self/fd").toSeq.len
    ## Count files that program holds open.


  let  #  Name bound on size of file, and signal that system sends past it.
    RLIMIT_FSIZE {.importc, header: "<sys/resource.h>".}: cint
    SIGXFSZ {.importc, header: "<signal.h>".}: cint

  var LIMIT_BEFORE: RLimit  ## Hold bound of run; mutable, for handler of signal.

  proc lift(signal: cint) {.noconv.} = discard setrlimit(RLIMIT_FSIZE, LIMIT_BEFORE)
    ## Take bound away as system refuses first bytes, as disk that somebody frees meanwhile.


  template bounded*(bytes: int, is_lifted: bool, body: untyped) =
    ## Run body while system refuses each byte of file past so many, or first ones alone.
    block:
      doAssert getrlimit(RLIMIT_FSIZE, LIMIT_BEFORE) == 0
      var during = LIMIT_BEFORE
      during.rlim_cur = bytes
      signal(SIGXFSZ, if is_lifted: lift else: SIG_IGN)
      doAssert setrlimit(RLIMIT_FSIZE, during) == 0
      body
      doAssert setrlimit(RLIMIT_FSIZE, LIMIT_BEFORE) == 0


  template withPipe*(path: string, body: untyped) =
    ## Run body while pipe stands at path, whose other end is open and read by nobody.
    ##   It takes 64 KiB before writer waits, so body writes less.
    block:
      doAssert mkfifo(cstring(path), 0o600) == 0
      let reader = posix.open(cstring(path), O_RDWR)
      doAssert reader >= 0
      body
      doAssert posix.close(reader) == 0
