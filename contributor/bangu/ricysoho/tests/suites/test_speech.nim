## cipra lo du'u lo klina valsi poi lamji lo claxu slaka cu se tcidu to `#1577` toi
##
## ni'o `unreadTried` cu facki lo pagbu poi na se tcidu ta'i lo nu troci ro porsi be lo klina slaka
##   .i le fancu cu pilno `readStream` po'o
##   .i se ki'u bo le fancu cu cipra `piecesUnread` noi pilno pa liste be lo valsi

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, strutils, unittest]

import ../../src/ricysoho/[clusters, forms, nif, prose, stream {.all.}, tanru]
import ./reader_nif


const  # lo stodi pe le cipra pe lo nu tavla
  SEED = 1577  ## lo krasi be lo cunso
  SYLLABLES_TRIED = ["mi", "KLA", "ma", "'a", "by", "ci", "oi", "?", "Z¿A?", "¿'?a"]
    ## lo slaka poi le flalu pe `unreadTried` cu jmina ke'a fo lo selci'avla
    ##   .i ci le slaka cu claxu
  SYLLABLES_VARIED = @SYLLABLES_TRIED & @[
    "'e", "'y", "?y", "a", "b¿y?", "BLA", "ca", "cip", "cy", "djan", "i", "jbo", "kla", "la", "ly",
    "nu", "OI", "PRE", "ra", "TCI", "y", "ZBA",
  ]
    ## lo slaka pe lo cunso selci'avla
    ##   .i lo slaka cu ka'e porsi lo brivla poi vasru no barda lerfu
    ##   .i ji'a lo slaka cu ka'e porsi pa cmene .a lo karsna gunma poi slaka bu fendi ke'a
  SYLLABLES_MOST = 3  ## lo rairterkancu be lo slaka pe lo selci'avla poi ro ke'a se cipra
  SYLLABLES_LONG = 8  ## lo rairterkancu be lo slaka pe lo cunso selci'avla
  COUNT_SHORT_LEAST = 600  ## lo mecraiterkancu be lo selci'avla poi vasru su'e ci slaka
  COUNT_LONG = 1000  ## lo klani be lo cunso selci'avla
  EXAMPLES_BESIDE = [
    # lo klina valsi cu lidne le claxu
    (text: "mi.KLA,ma,le,?.do", words: "mi klama le do", unread: "?"),
    # lo se basna cu pagbu le valsi pe le claxu to `CLL 3.9` toi
    (text: "mi,KLA,ma,le,ZAR,?.", words: "mi klama le", unread: "ZAR,?"),
    (text: "mi,KLA,ma,le,Z¿A?,ci,do", words: "mi klama le do", unread: "Z¿A?,ci"),
    # lo slaka poi `y` karsna ke'a na se kancu to `CLL 3.9` toi
    (text: "LO,by,?", words: "", unread: "LO,by,?"),
    (text: "Z?,by,ci,do", words: "do", unread: "Z?,by,ci"),
    (text: "ZA,?y,ci.do", words: "do", unread: "ZA,?y,ci"),
    (text: "ZA,b¿y?,ci.do", words: "ci do", unread: "ZA,b¿y?"),
    # zoi gy. ' .gy. na krasi lo valsi to `CLL 3.3` toi
    (text: "do,ko'¿a?,mi", words: "do mi", unread: "ko'¿a?"),
    (text: "do.e'¿e?.mi", words: "do mi", unread: "e'¿e?"),
    (text: "do,ko,¿'?a,mi", words: "do mi", unread: "ko,¿'?a"),
    # lo denpa cu lidne lo valsi poi lo karsna cu krasi ke'a to `CLL 4.9` toi
    (text: "¿ci?,OI.do", words: "do", unread: "¿ci?,OI"),
    (text: "do,mi,oi,?", words: "do", unread: "mi,oi,?"),
    (text: "do,ma,i,?", words: "do", unread: "ma,i,?"),
    (text: "?.oi.do", words: "oi do", unread: "?"),
    # lo cmene cu se lidne lo klina valsi to `CLL 4.8` toi
    (text: "?,la,DJAN.do", words: "la djan do", unread: "?"),
    (text: "?,DJAN.do", words: "do", unread: "?,DJAN"),
    (text: "?,ci,djan.do", words: "do", unread: "?,ci,djan"),
    # lo denpa cu se lidne lo cmene to `CLL 4.9` toi
    (text: "la,djan,?.do", words: "la do", unread: "djan,?"),
    # lo brivla poi claxu lo barda lerfu cu na se tcidu
    (text: "kla,ma,?.do", words: "do", unread: "kla,ma,?"),
    (text: "?,ca,kla,by.do", words: "by do", unread: "?,ca,kla"),
    # slaka bu na zvati
    #   .i se ki'u bo lo korbi be le claxu slaka cu na se djuno
    (text: "mi klama?", words: "mi", unread: "klama?"),
    # lo na'e lojbo lerfu .e lo namcu
    (text: "mi,?q,do.ko", words: "ko", unread: "mi,?q,do"),
    (text: "do,¿dj?im,pe", words: "do pe", unread: "¿dj?im"),
  ]
    ## lo selci'a .e lo valsi poi se tcidu ku'o .e lo pagbu poi na se tcidu
    ##   .i ro le selci'a cu selfi'i
  TEXTS_ENDED = ["do,fa'o,?.mi", "do.fa'o,?,mi.mi", "do.?,fa'o,?", "fa'o,?"]
    ## lo selci'a poi lo claxu slaka cu jorne zo fa'o ke'a


#[ ni'o ni'o ni'o lo tcidu ]#

func wordsRead(reading: ReadingMarked): string =
  ## dunda ro valsi poi se tcidu
  reading.occurrences.filterIt(it.reading.is_word).mapIt(it.text).join(" ")


func unreadTried(syllables: seq[string]): seq[string] =
  ## dunda lo pagbu poi na se tcidu ku'o ta'i lo nu troci ro porsi be lo klina slaka
  ##   .i lo porsi poi cliva lo mecrai cu se cuxna
  ##   .i va'o lo nu mintu kei lo porsi poi krasi pu ro drata cu se cuxna
  func isUnclear(syllable: string): bool = '?' in syllable

  func isCounted(syllable: string): bool =
    ## jdice lo du'u xu kau le slaka cu se kancu mu'i lo nu basna to `CLL 3.9` toi
    ##   .i lo klina `y` cu fanta va'o lo nu no klina drata karsna cu zvati
    let
      first = syllable.find("¿")
      clear =
        if first < 0: syllable.toLowerAscii
        else: syllable[0 ..< first].toLowerAscii & syllable[syllable.find('?', first) .. ^1]
    'y' notin clear or clear.anyIt(it in VOWELS)

  func isParting(k: int): bool =
    ## jdice lo du'u xu kau lo valsi cu ka'e fanmo pu le slaka po'u `k`
    if k == 0 or k == syllables.len: return true
    if syllables[k].strip(chars = {'\xC2', '\xBF'}).startsWith('\''): return false
    if syllables[k][0].toLowerAscii in VOWELS + {'y'}: return false  # `CLL 4.9`
    var before = syllables[0 ..< k]
    while before.len > 1 and not before[^1].isCounted: discard before.pop
    before[^1] == before[^1].toLowerAscii

  func isRead(first, last: int): bool =
    ## jdice lo du'u xu kau le slaka cu porsi lo mulno valsi
    let
      stretch = syllables[first .. last].join(",").replace(",'", "'")
      stream = stretch.readStream
    if not stream.is_read: return false
    for w, word in stream.occurrences:
      if word.reading.kind == Kind.Cmene and (w == 0 or last < syllables.high): return false
      if word.reading.kind notin {Kind.Cmavo, Kind.Cmene} and stretch == stretch.toLowerAscii:
        return false
    true

  var
    is_reads = newSeq[bool](syllables.len)
    k = 0
  while k < syllables.len:
    var last = k
    if not syllables[k].isUnclear:
      while last < syllables.high and not syllables[last + 1].isUnclear: inc last
      block search:
        for count in 0 .. last - k:
          for skipped in 0 .. count:
            let (a, b) = (k + skipped, last - count + skipped)
            if (k == 0 and skipped > 0) or (last == syllables.high and b < last): continue
            if not (isParting(a) and isParting(b + 1) and isRead(a, b)): continue
            for m in a .. b: is_reads[m] = true
            break search
    k = last + 1
  var piece: seq[string]
  for m in 0 .. syllables.len:
    if m < syllables.len and not is_reads[m]: piece.add syllables[m]
    elif piece.len > 0:
      result.add piece.join(",").replace(",'", "'")
      piece.setLen(0)


func joined(syllables: seq[string]): string = syllables.join(",").replace(",'", "'")
  ## jmina lo slaka fo pa selci'avla


func isPieced(syllables: seq[string]): bool =
  ## jdice lo du'u `piecesUnread` cu dunda lo mintu be lo jalge be `unreadTried`
  let text = syllables.joined
  text.piecesUnread(0, text.len).mapIt(text[it]) == syllables.unreadTried


suite "Internal: Words beside an unclear sound":
  test "Clear words beside missing syllable read, and rest of written word stays in one piece":
    for (text, words, unread) in EXAMPLES_BESIDE:
      checkpoint text
      let reading = text.readTextMarked
      check reading.wordsRead == words  # `#1577`
      check reading.occurrences.filterIt(not it.reading.is_word).mapIt(it.text) == @[unread]
      check reading.isCovering(text)  # ro stuzi pe ro valsi cu zvati pa pezli


  test "Search beside unclear sound leaves what trial of each run leaves, over each short row":
    var count = 0
    for size in 1 .. SYLLABLES_MOST:
      var picks = newSeq[int](size)
      while true:
        let syllables = picks.mapIt(SYLLABLES_TRIED[it])
        if syllables.anyIt('?' in it) and syllables[0] != "'a":
          checkpoint syllables.join(",")
          check syllables.isPieced  # le krapinka pe `stream.nim`
          inc count
        var k = 0
        while k < size and picks[k] == SYLLABLES_TRIED.high:
          picks[k] = 0
          inc k
        if k == size: break
        inc picks[k]
    check count >= COUNT_SHORT_LEAST  # `IX.3`


  test "Search beside unclear sound leaves what trial of each run leaves, over long rows":
    var rng = initRand(SEED)
    for _ in 1 .. COUNT_LONG:
      var syllables = newSeqWith(rng.rand(SYLLABLES_MOST .. SYLLABLES_LONG),
        rng.sample(SYLLABLES_VARIED))
      if syllables[0][0] == '\'': syllables[0] = "do"
      if not syllables.anyIt('?' in it): syllables.add "?"
      checkpoint syllables.join(",")
      check syllables.isPieced  # le krapinka pe `stream.nim`


  test "Text after last `fa'o` stands once, where unclear sound stands in word beside it":
    for text in TEXTS_ENDED:
      checkpoint text
      var reading = text.readTextMarked
      check reading.isCovering(text)  # `CLL 19.15`
      check reading.occurrences[^1].reading.refusal == Refusal.Faho
      check reading.isReadBack  # le morna be le tarmi
      check reading.toNif.count("(rivbi FAhO") == 1


  test "Piece beside unclear sound keeps pause that text writes before it":
    let pieces = "mi.?,do ?,mi".readTextMarked.occurrences.filterIt(not it.reading.is_word)
    check pieces.mapIt(it.pause) == [Pause.Written, Pause.Absent]  # le krapinka pe `prose.nim`
