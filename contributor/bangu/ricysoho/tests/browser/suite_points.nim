## cipra lo du'u `codePoints` pe `tools/drive/points.nim` cu dunda ro lerna'u poi `runes` cu dunda
##     ke'a to `Article IX.2` toi
##   .i le crepu pu tcidu ro lerna'u sepi'o `runes` gi'e ca tcidu le lerna'u sepi'o `codePoints`
##   .i ro selci'a cu krasi lo selci'a pe `JavaScript` mu'u `textContent` gi'e binxo lo selci'a pe
##       `Nim` ta'i lo nu le crepu cu tcidu le selci'a
##   .i le selci'a cu vasru lo lerfu pe `ASCII` .e lo lerfu pe `BMP` .e lo lerfu poi zmadu `U+FFFF`
##       .e lo pagbu pe `UTF-16` poi sepli

{.experimental: "strictFuncs".}

import std/[random, sequtils, unicode, unittest]

import ../../tools/drive/points
import ./report


const  # lo stodi pe le cipra pe lo lerna'u
  SEED = 1186  ## lo tsiju be le selci'a poi selzba
  COUNT_TEXTS = 2000  ## lo klani be le selci'a poi selzba
  LENGTH_MOST = 48  ## lo traji klani be lo lerfu pe pa selci'a poi selzba
  POOLS = [(0x20, 0x7E), (0xA0, 0xD7FF), (0xE000, 0xFFFD), (0x10000, 0x10FFFF),
      (0xD800, 0xDFFF)]
    ## ro girzu be lo lerna'u poi le selci'a cu cuxna ke'a
    ##   .i le romoi girzu cu vasru lo pagbu pe `UTF-16` poi sepli
  TEXTS_FIXED = ["", "a", "mi klama", "Größe", "😀", "a😀b", "€5 ½"]
    ## lo selci'a poi le cipra cu cipra ke'a ro roi


proc fromUnits(units: seq[int]): cstring {.importjs: "String.fromCharCode.apply(null, #)".}
  ## le selci'a pe `JavaScript` poi vasru ro pagbu pe `UTF-16` po'u `units`


func toUnits(point: int): seq[int] =
  ## le pagbu pe `UTF-16` pe pa lerna'u
  ##   .i lo lerna'u poi zmadu `U+FFFF` cu ponse re pagbu
  if point < 0x10000: return @[point]
  let offset = point - 0x10000
  @[0xD800 + (offset shr 10), 0xDC00 + (offset and 0x3FF)]


func runed(text: string): seq[int] =
  ## ro lerna'u pe `text` ta'i `runes` poi le crepu pu pilno ke'a
  text.runes.toSeq.mapIt(int(it))


proc read(text: cstring): string =
  ## le selci'a pe `Nim` poi le crepu cu zbasu ke'a lo selci'a pe `JavaScript`
  ##   .i `collector.nim` cu tcidu `textContent` ta'i la'e di'u
  $text


initReporter()


suite "Internal: Code points of collector":
  test "Each fixed text gives the code points that runes gives":
    for text in TEXTS_FIXED:
      checkpoint text
      check codePoints(cstring(text)) == text.runed

  test "Each seeded text, lone halves of UTF-16 included, gives the code points that runes gives":
    var rng = initRand(SEED)
    for k in 0 ..< COUNT_TEXTS:
      var units: seq[int]
      for n in 0 ..< rng.rand(LENGTH_MOST):
        let (low, high) = POOLS[rng.rand(POOLS.high)]
        units.add rng.rand(low .. high).toUnits
      let text = fromUnits(units).read
      if codePoints(cstring(text)) != text.runed:
        checkpoint "le " & $k & " moi selci'a cu vasru `" & $units & "`"
        check false


# lo famna'u pe le nu cipra ba lo nu ro cipra cu selsku
reportEnd(if countFailures() > 0: 1 else: 0)
