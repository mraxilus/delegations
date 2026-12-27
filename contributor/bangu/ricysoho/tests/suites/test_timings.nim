## cipra lo nu ro jufra cu ponse le temci be lo nu le gerna cu tcidu le jufra to `timings.nim`
##     toi
##   .i le cipra cu cuxna `TIMER` gi'e dunda le namcu be le nu merli ta'i lo temci
##   .i se ki'u bo no cipra cu tcidu pa junla to `IX.12` toi
##   .i ji'a ro temci cu frica ro drata
##   .i se ki'u bo pa temci poi zvati pa drata jufra cu se viska
##
## ni'o `test_timed.nim` cu pilno le vi datnyvei ta'i `ricysoho.timed`
##   .i le fadni cipra cu cusku lo du'u ri na ka'e gunka

{.experimental: "strictFuncs".}

import std/unittest

import ../../src/ricysoho/timings

when IS_TIMED:
  import std/[random, sequtils]

  import ../../src/browser/[speed, tree]
  import ../../src/ricysoho/live
  import ./[corpora, texts_built]


  const  # lo stodi pe le cipra
    SEED = 1764  ## le krasi be lo cunso
    COUNT_BUILT = 300  ## lo ni lo selci'a cu vasru lo valsi poi galfi lo pu valsi
    BYTES_MOST = 40  ## lo ni pa spisa cu clani ta'i lo lerfu
    TIMES_LEAST = 5000  ## lo te kancu be lo temci poi le cipra cu catlu
    NAMES_PINNED = [
      ("mi klama .i do si si .i mi cadzu .i ko sipna", @["mi klama", ".i mi cadzu", ".i ko sipna"]),
      ("mi klama sa .i do cadzu .i ko sipna", @[".i do cadzu", ".i ko sipna"]),
      ("mi klama to do cadzu .i ko sipna toi .i lu mi klama .i do cadzu li'u",
        @["mi klama to do cadzu .i…", ".i lu mi klama .i do…"]),
      ("mi klama tu'e do cadzu .i ko sipna tu'u", @["mi klama tu'e do cadzu .i…"]),
      ("ni'o mi klama ni'o do cadzu", @["ni'o mi klama", "ni'o do cadzu"]),
    ]
      ## pa selci'a .e le cmene be ro jufra poi ponse pa temci
      ##   .i lo se vimcu valsi cu ponse no temci


  type Reading = object  ## le jalge be lo nu tcidu pa selci'a
    changes: seq[ChangeNif]  ## ro cenba ta'i lo porsi
    times: seq[tuple[start: int, ms: float]]  ## ro temci pe `combine`
    parts: seq[Part]  ## ro jufra ca le fanmo


  var
    ## le namcu be le nu merli poi le junla cu ralte ke'a
    ##   .i `TIMER` cu minde gi'e na ralte pa da
    ##   .i se ki'u bo ro prucenba cu gubni ne'i le vi cipra
    COUNT_TIMED = 0
    IS_BEGUN = false  ## xu pa temci cu cfari gi'e na fanmo


  proc timeCounted(is_over: bool): float {.nimcall.} =
    ## le namcu be le nu merli ta'i lo temci
    ##   .i `NaN` cu sinxa pa temci poi pu na cfari
    if is_over and IS_BEGUN: inc COUNT_TIMED
    result = if is_over and not IS_BEGUN: NaN else: float(COUNT_TIMED)
    IS_BEGUN = not is_over


  proc read(text: string, pieces: openArray[string]): Reading =
    ## tcidu ro spisa .e le fanmo
    COUNT_TIMED = 0
    var reader = initReaderLive()
    for piece in pieces: result.changes.add reader.push(piece)
    result.changes.add reader.finish
    result.times = result.changes.combine(reader.toNif).times
    result.parts = toParts(reader.toNif & result.changes[^1].tail)


  proc toTimed(reading: Reading, text: string): seq[Timed] =
    ## le temci poi le papri cu cusku ke'a
    reading.parts.toTimed(text, reading.times.mapIt(Spent(start: it.start, ms: it.ms)), 0)


  proc texts(rng: var Rand): seq[string] =
    ## ro selci'a poi se cipra
    result = textsCorpora().mapIt(it[1])
    for _ in 0 ..< COUNT_BUILT: result.add textBuilt(rng)


  func cut(text: string, rng: var Rand): seq[string] =
    ## fendi le selci'a lo cunso spisa
    var at = 0
    while at < text.len:
      let next = min(text.len, at + rng.rand(1 .. BYTES_MOST))
      result.add text[at ..< next]
      at = next


suite "Internal: Time of each statement":
  test "Each statement has a time, and each time a statement, however the text is cut":
    when not IS_TIMED: skip()  # `ricysoho.timed` cu se nitcu to `test_timed.nim` toi
    else:
      TIMER = timeCounted
      var
        rng = initRand(SEED)
        count = 0
      for text in rng.texts:
        for pieces in [@[text], text.cut(rng)]:
          let reading = text.read(pieces)
          checkpoint text
          var last = 0.0
          for change in reading.changes:
            for k, (start, ms) in change.times:
              check ms > last  # le krapinka pe `ChangeNif.times`
              check k == 0 or start > change.times[k-1].start  # le krapinka pe `ChangeNif.times`
              last = ms
          # le romoi nu tcidu cu dunda le jufra be le fanmo
          for (start, _) in reading.changes[^1].times:
            # le krapinka pe `ChangeNif.times`
            check reading.parts.anyIt(it.isRead and it.words.len > 0 and it.words[0].start == start)
          # le krapinka pe `combine`
          check reading.times == reading.changes.mapIt(it.times).concat
          check reading.toTimed(text).allIt(it.ms_reading > 0)  # `#1764D2`
          count += reading.times.len
      check count > TIMES_LEAST  # `IX.3`
      TIMER = nil


  test "Erased words, and statements inside another one, take no time of their own":
    when not IS_TIMED: skip()  # `ricysoho.timed` cu se nitcu to `test_timed.nim` toi
    else:
      TIMER = timeCounted
      for (text, names) in NAMES_PINNED:
        let
          reading = text.read([text])
          timed = reading.toTimed(text)
        checkpoint text
        check timed.mapIt(it.name) == names  # `#1764D2`
        check timed.foldl(a + b.ms_reading, 0.0) == reading.times.foldl(a + b.ms, 0.0)
      TIMER = nil


  test "Reader without a timer gives each statement a time of nothing":
    when not IS_TIMED: skip()  # `ricysoho.timed` cu se nitcu to `test_timed.nim` toi
    else:
      TIMER = nil
      let reading = NAMES_PINNED[0][0].read([NAMES_PINNED[0][0]])
      check reading.times.len > 0 and reading.times.allIt(it.ms == 0)  # `Article VII.4`
