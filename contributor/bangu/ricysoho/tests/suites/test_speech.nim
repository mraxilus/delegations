## cipra lo du'u lo pezli pe lo nu tavla cu zvati le tricu pe le selci'a pe vo'a gi'e galfi no da le
##     tricu to `#1577` toi
##   .i ji'a cipra lo du'u lo klina valsi poi lamji lo claxu slaka cu se tcidu
##
## ni'o `speech_spoken.nim` tavla lo selci'a pe le selci'agri
##   .i lo cunso sance cu na klina
##   .i lo pamoi lifri be lo cunso cu mintu ca ro nu cipra
##
## ni'o `unreadTried` cu facki lo pagbu poi na se tcidu ta'i lo nu troci ro porsi be lo klina slaka
##   .i le fancu cu pilno `readStream` po'o
##   .i se ki'u bo le fancu cu cipra `piecesUnread` noi pilno pa liste be lo valsi

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, random, sequtils, strutils, unittest]

import ../../src/ricysoho/[
  clusters, forms, live, merge, nif, nif_read, prose, speech {.all.}, stream {.all.}, tanru,
]
import ./[corpora, reader_nif, speech_spoken, texts_built]
from ./reader_prose import errorsMessage


const  # lo stodi pe le cipra pe lo nu tavla
  SEED = 1577  ## lo krasi be lo cunso
  STEP_CORPORA = 12
    ## lo vujnu be lo namcu pe pa selci'a poi se tavla bei lo namcu pe lo bavla'i
  RATE_UNCLEAR = 0.232
    ## lo cumki be lo nu pa sance cu na klina
    ##   .i la tsicrepu cu tirna lo nu tavla fi la'e di'u to `#1577` toi
  COUNT_SPOKEN_LEAST = 120  ## lo mecraiterkancu be lo selci'a poi se tavla
  SHARE_BACK_LEAST = 0.98
    ## lo mecrai pagbu be lo klina valsi be'o poi se tcidu
    ##   .i ca lo nu jmina le cipra kei le pagbu cu du li 0.99
  SHARE_RIGHT_LEAST = 0.90
    ## lo mecrai pagbu be lo valsi poi se tcidu be'o poi drani
    ##   .i ca lo nu jmina le cipra kei le pagbu cu du li 0.94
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
  COUNT_TYPED = 400  ## lo klani be lo selci'a poi vasru lo se ciska .e lo se tavla
  COUNT_MERGED_LEAST = 50  ## lo mecraiterkancu be lo selci'a poi lo pagbu be ke'a cu se jmina
  PIECES_TYPED = 1 .. 4  ## lo klani be lo spisa be ro le selci'a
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
  SPEECH_EXAMPLE = """(.nif27)
(.lang "cll-21.1")
(denpa 0 1 "." 0 90)
(slaka 1 3 "mi" 90 200)
(denpa 3 4 "." 200 260)
(slaka 4 7 "KLA" 260 480 (basna 88))
(slaka 8 10 "ma" 480 640 (basna 12))
(claxu 11 15 "¿e?" 640 790 (basna 20) (savru 60) (smaji 40))
(denpa 15 16 "." 790 800)
(slaka 16 18 "ko" 800 900)
(slaka 18 20 "ha" 900 990)
(denpa 20 21 "." 990 990)
"""
    ## lo se ciska be la tsicrepu
  TREE_EXAMPLE = """(.nif27)
(.lang "cll-21.1")
(sentence 0 (sumti_6 80 (KOhA 1 3 "mi" (denpa 0 1 "." 0 90) (slaka 1 3 "mi" 90 200) """ &
    """(denpa 3 4 "." 200 260))) (bridi_tail_3 50 (tanru_unit_2 130 (BRIVLA 4 10 "klama" """ &
    """(slaka 4 7 "KLA" 260 480 (basna 88)) (slaka 8 10 "ma" 480 640 (basna 12)))) """ &
    """(rivbi Stream Letter 11 15 "¿e?" (claxu 11 15 "¿e?" 640 790 (basna 20) (savru 60) """ &
    """(smaji 40)) (denpa 15 16 "." 790 800)) (sumti_6 71 (KOhA 16 20 "koha" """ &
    """(slaka 16 18 "ko" 800 900) (slaka 18 20 "ha" 900 990) (denpa 20 21 "." 990 990)))))
"""
    ## le tricu poi vasru ro pezli pe `SPEECH_EXAMPLE`
  SYLLABLES_SPOKEN = [
    "'a", "?", "bu", "by", "ci", "DJAN", "do", "fa'o", "gy", "i", "KLA", "la", "le'u", "LO", "lo'u",
    "ma", "mi", "ni'o", "sa", "si", "su", "to", "toi", "u'i", "y", "Z¿A?", "zei", "zo", "zoi",
    "¿'?a",
  ]
    ## lo slaka pe lo cunso nu tavla
    ##   .i so'i valsi cu galfi lo pu valsi gi'a sitna lo bavla'i valsi
    ##   .i lo claxu slaka cu lamji le valsi
  LEAVES_MOST = 8  ## lo rairterkancu be lo slaka pe pa spisa be lo cunso nu tavla
  TEXTS_ENDED = ["do,fa'o,?.mi", "do.fa'o,?,mi.mi", "do.?,fa'o,?", "fa'o,?"]
    ## lo selci'a poi lo claxu slaka cu jorne zo fa'o ke'a
  PIECES_SPOKEN = [
    # lo koivla poi zo zoi nitcu ke'a cu to'e curmi
    @["i , zoi . su , la , ? , by .", "do ."],
    @["i , zoi . las . mi , ci , ? , by .", "ku ."],
    # lo denpa cu lidne zo su
    @[". su , to , mi ."],
    @[". su , mi .", "do ."],
  ]
    ## lo spisa be lo nu tavla
    ##   .i lo kutle'u cu fendi ro pezli
    ##   .i slaka bu cu sinxa lo nu no denpa cu zvati
  TEXTS_MERGED = [
    # le gerna cu sisti bu'u le fanmo be le selci'a poi pa denpa cu fanmo ke'a
    "ko ni'o", "mi klama ni'o",
    # zo le'u poi zo si vimcu ke'a fanmo zo lo'u to `CLL 19.9` toi
    "lo'u mi le'u si su ko", "lo'u su ko", "zo le'u lo'u mi su ko",
  ]
    ## lo selci'a poi lo nu jmina lo pagbu be ke'a cu tcidu lo stuzi be lo valsi
    ##   .i ro le selci'a cu selfi'i
  LINES_REFUSED = [
    "(KOhA 0 2 \"mi\")",  # lo valsi cu na pezli
    "(slaka 0 2 \"mi\")",  # le pezli cu claxu lo temci
    "(slaka 0 2 \"mi\" 0 200 basna)",  # lo cumki cu nitcu lo namcu
    "(slaka 0 2 \"mi\" 0 200 (basna 7 8))",  # pa namcu po'o
    "(denpa \".\" 0 0 0 0)",  # lo stuzi cu lidne lo lerfu
    "(slaka 0 0 \"\" 0 200)",  # lo lerfu na kunti
    "(slaka 0 2 \"mi\" 0 200 (basna 101))",  # lo cumki cu pagbu li 100
    "(slaka 0 2 \"mi\" 0 200 (savru -4))",
    "(slaka 0 2 \"mi\" 0 200 (basna 9) (basna 7))",  # pa cumki be lo nu basna po'o
  ]
    ## lo jgena poi `toLeaves` cu to'e curmi ke'a



#[ ni'o ni'o ni'o lo tcidu ]#

func stripped(node: TreeNif): TreeNif =
  ## vimcu ro pezli pe lo nu tavla lo jgena
  result = TreeNif(kind: node.kind, text: node.text, number: node.number)
  for child in node.children:
    if child.text notin KindSpeech.mapIt($it): result.children.add child.stripped


func leavesHeld(module: ModuleNif): seq[LeafSpeech] =
  ## dunda ro pezli pe lo nu tavla poi zvati le jgena ku'o ta'i le porsi pe le selci'a be fi `NIF`
  for k in 0 ..< module.nodes.len:
    if module.isLeaf(k): result.add module.toLeaf(k)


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


proc leavesBuilt(text: string, rng: var Rand): seq[LeafSpeech] =
  ## tavla lo cunselci'a ta'i lo nu ro valsi pe le selci'a cu du pa slaka
  ##   .i so'i valsi cu lidne lo denpa
  ##   .i le romoi valsi cu lidne lo denpa ro roi
  let words = text.splitWhitespace
  for w, word in words:
    result.add LeafSpeech(kind: KindSpeech.Syllable, letters: word.replace(".", ""))
    if w == words.high or rng.rand(4) > 0:
      result.add LeafSpeech(kind: KindSpeech.Pause, letters: ".")


func leavesSpelled(text: string): seq[LeafSpeech] =
  ## tavla ro valsi pe le selci'a ta'i pa slaka
  ##   .i denpa bu cu denpa
  ##   .i slaka bu cu sinxa no pezli
  for word in text.splitWhitespace:
    if word == ",": continue
    result.add LeafSpeech(
      kind: (
        if word == ".": KindSpeech.Pause
        elif '?' in word: KindSpeech.Missing
        else: KindSpeech.Syllable
      ),
      letters: word,
    )


proc leavesRandom(rng: var Rand): seq[LeafSpeech] =
  ## tavla lo cunso slaka ta'i lo nu lo denpa cu se lidne ji'i pa lo re slaka
  var words: seq[string]
  for _ in 1 .. rng.rand(LEAVES_MOST):
    words.add rng.sample(SYLLABLES_SPOKEN)
    if rng.rand(1) == 0: words.add "."
  words.join(" ").leavesSpelled


func whole(text: string, leaves: seq[LeafSpeech], is_live = false): string =
  ## tcidu lo mulselci'a .e ro pezli gi'e dunda lo selci'a be fi `NIF` be'o pe ro pagbu
  ##   .i va'o lo nu `is_live` jetnu kei lo romoi valsi poi no korbi cu fanmo ke'a na se tcidu
  var ending = text.len
  if is_live:
    while ending > 0 and not text.isBoundarySettled(ending - 1): dec ending
    if ending == 0: return initReaderLive().toNif
  var reading = text[0 ..< ending].readTextParts(is_live).reading
  reading.leaves = leaves.filterIt(it.start < ending)
  reading.toNifParts


func readLive(pieces: openArray[seq[LeafSpeech]]): string =
  ## tcidu ro pezli ta'i lo mivyselci'a gi'e dunda lo selci'a be fi `NIF` be'o ca lo fanmo
  var reader = initReaderLive()
  result = reader.toNif
  for piece in pieces:
    let change = reader.push(piece)
    result = result[0 ..< change.at] & change.text
  let change = reader.finish
  result = result[0 ..< change.at] & change.text



#[ ni'o ni'o ni'o lo se tavla ]#

proc speakCorpora(): seq[Spoken] =
  ## tavla su'o selci'a pe le selci'agri
  var
    rng = initRand(SEED)
    k = 0
  for (key, text) in textsCorpora():
    inc k
    if k mod STEP_CORPORA != 0: continue
    let spoken = text.speak(RATE_UNCLEAR, rng)
    if spoken.isSome: result.add spoken.get


let SPOKEN = speakCorpora()
  ## lo selci'a pe le selci'agri zi'e poi se tavla gi'e vasru lo claxu slaka
  ##   .i ro cipra cu tcidu le mintu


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


  test "Text with unclear sound is refused whole at its first mark, where each error is not marked":
    for spoken in SPOKEN:
      let marks = toSeq(0 ..< spoken.text.len).filterIt(spoken.text.isUnclearAt(it))
      if marks.len == 0: continue
      checkpoint spoken.text
      let reading = spoken.text.readText
      check not reading.is_read and reading.rule == "Letter" and reading.start == marks[0]
        # `CLL 3.1`


  test "Speech of corpora with unclear sounds gives most clear words back, and few false ones":
    var clear, right, wrong = 0
    for spoken in SPOKEN:
      let reading = spoken.leaves.readTextMarked
      for word in spoken.words:
        if word.is_clear: inc clear
      for w in 0 ..< reading.occurrences.len:
        if not reading.occurrences[w].reading.is_word: continue
        let held = reading.spanLeaves(w).toSeq.filterIt(
          reading.leaves[it].kind != KindSpeech.Pause
        )
        let is_right = spoken.words.anyIt(
          it.text == reading.occurrences[w].text and it.leaves == held[0] .. held[^1]
        )
        if is_right: inc right else: inc wrong
    checkpoint $(clear, right, wrong)
    check SPOKEN.len >= COUNT_SPOKEN_LEAST  # `IX.3`
    check float(right) >= SHARE_BACK_LEAST * float(clear)  # `#1577`
    check float(right) >= SHARE_RIGHT_LEAST * float(right + wrong)  # `#1577`



suite "Internal: Leaves of speech":
  test "Worked example writes tree that holds each leaf in its word, byte for byte":
    check SPEECH_EXAMPLE.toLeaves.readTextMarked.toNif == TREE_EXAMPLE  # `#1577`


  test "Tree of speech without its leaves is tree of its text":
    for spoken in SPOKEN:
      checkpoint spoken.text
      let nif = spoken.leaves.readTextMarked.toNif
      check nif.readModule.nested.mapIt(it.stripped) ==
        spoken.text.readTextMarked.toNif.readModule.nested
        # `#1577`


  test "Each leaf stands once in tree, in word that holds its first letter or ends before it":
    for spoken in SPOKEN:
      let
        reading = spoken.leaves.readTextMarked
        held = reading.toNif.readModule.leavesHeld
      # lo cnivla poi se lidne lo claxu cu kansa lo valsi poi lidne le claxu
      #   .i se ki'u bo lo pezli cu ka'e na porsi ta'i le selci'a
      check held.sortedByIt(it.start) == reading.leaves  # `#1577`
      for w in 0 ..< reading.occurrences.len:
        for n in reading.spanLeaves(w):
          let start = reading.leaves[n].start
          check start >= reading.occurrences[w].start or w == 0  # le krapinka pe `prose.nim`
          check w == reading.occurrences.high or start < reading.occurrences[w + 1].start


  test "Leaf holds bytes of its letters in text, and leaves that listener placed keep their places":
    for spoken in SPOKEN:
      for leaf in spoken.leaves:
        check spoken.text[leaf.start ..< leaf.finish] == leaf.letters  # `#1577`
      var again = ""
      check again.addLeaves(spoken.leaves) == spoken.leaves  # le krapinka pe `speech.nim`
      check again == spoken.text


  test "NIF of speech reads back whole, and rebuilds its words with their leaves":
    for spoken in SPOKEN: check spoken.leaves.readTextMarked.isReadBack  # le morna be le tarmi


  test "Pause after pause stands nowhere, and pause that opens text stands in first word":
    let
      pause = LeafSpeech(kind: KindSpeech.Pause, letters: ".")
      word = LeafSpeech(kind: KindSpeech.Syllable, letters: "mi")
    var text = ""
    check text.addLeaves([pause, pause, word, pause, pause]).len == 3  # `CLL 3.3`
    check text == ".mi."
    let reading = [pause, word].readTextMarked
    check reading.spanLeaves(0) == 0 ..< 2  # le krapinka pe `prose.nim`
    check "(denpa" notin [pause].readTextMarked.toNif  # no valsi cu vasru le denpa


  test "Letters and reasons that NIF escapes read back":
    var leaf = LeafSpeech(kind: KindSpeech.Missing, letters: "m\"?\\")
    leaf.reasons = @[(name: "na klina", percent: ChanceSpeech(7))]
    let reading = [leaf].readTextMarked
    check reading.toNif.readModule.leavesHeld == reading.leaves
      # `String literals`


  test "Leaf with no letters, and reason that takes tag of stress, are refused":
    var text = ""
    expect AssertionDefect: discard text.addLeaves([LeafSpeech(kind: KindSpeech.Syllable)])
    for name in ["", TAG_STRESSED]:
      let leaf = LeafSpeech(letters: "?", reasons: @[(name: name, percent: ChanceSpeech(1))])
      expect AssertionDefect: discard text.addLeaves([leaf])


  test "Reader of leaves refuses each other node, in lojban":
    for line in LINES_REFUSED:
      checkpoint line
      var message = ""
      try: discard (HEADER & line).toLeaves
      except ValueError as error: message = error.msg
      check message.len > 0  # le krapinka pe `speech.nim`
      check message.errorsMessage.len == 0  # lo jboselci'a



suite "Internal: Live leaves of speech":
  test "Words that wait on word before them, and pause that opens speech, read as whole text does":
    for pieces in PIECES_SPOKEN:
      checkpoint $pieces
      let spoken = pieces.mapIt(it.leavesSpelled)
      var
        text = ""
        reader = initReaderLive()
        nif = reader.toNif
        placed: seq[LeafSpeech]
      for piece in spoken:
        placed.add text.addLeaves(piece)
        let change = reader.push(piece)
        nif = nif[0 ..< change.at] & change.text
        check nif & change.tail == text.whole(placed, is_live = true)
          # le flalu pe le krapinka be `live.nim`
      check spoken.readLive == text.whole(placed)


  test "Live reader takes no leaf after its end":
    var reader = initReaderLive()
    discard reader.finish
    expect AssertionDefect: discard reader.push("mi .".leavesSpelled)


  test "Typed word and spoken word stand apart, where no boundary stands between them":
    var reader = initReaderLive()
    discard reader.push("mi klama")
    discard reader.push("do".leavesSpelled)
    discard reader.push("")
    discard reader.push("zarci")
    discard reader.push("? .".leavesSpelled)
    discard reader.push(" ko")
    discard reader.finish
    check reader.toNif.readModule.nested.mapIt(it.stripped) ==
      "mi klama do zarci ?. ko".whole(@[]).readModule.nested  # le krapinka pe `live.nim`


  test "Pause that somebody speaks between typed digits is no decimal point":
    var reader = initReaderLive()
    discard reader.push("li 5")
    discard reader.push(".".leavesSpelled)
    discard reader.push("5 ")
    discard reader.finish
    check reader.toNif.readModule.nested.mapIt(it.stripped) ==
      "li 5. 5 ".whole(@[]).readModule.nested  # le krapinka pe `live.nim`


  test "Leaves taken in any pieces give NIF of their parts read whole":
    var rng = initRand(SEED)
    for spoken in SPOKEN:
      var pieces = @[newSeq[LeafSpeech]()]
      for leaf in spoken.leaves:
        if rng.rand(2) == 0: pieces.add newSeq[LeafSpeech]()
        pieces[^1].add leaf
      checkpoint spoken.text
      check pieces.readLive == spoken.text.whole(spoken.leaves)
        # le flalu pe le krapinka be `live.nim`


  test "Typed text beside speech, with words that reach back, gives NIF of both at each piece":
    var rng = initRand(SEED)
    for _ in 1 .. COUNT_TYPED:
      var
        reader = initReaderLive()
        nif = reader.toNif
        text = ""
        placed: seq[LeafSpeech]

      for _ in 1 .. rng.rand(PIECES_TYPED):
        # lo kutle'u cu fendi lo se tavla .e lo se ciska to `part` pe `live.nim` toi
        template part(is_boundary: bool) =
          if text.len > 0 and not (is_boundary or text.isBoundarySettled(text.high)): text.add ' '

        var change: ChangeNif
        let is_spoken = placed.len > 0 and placed[^1].finish == text.len
        if rng.rand(3) == 0:
          let piece = rng.sample(["", " "]) & rng.textBuilt & rng.sample(["", " "])
          if is_spoken: part(is_boundary = piece.isBoundary(0))
          text.add piece
          change = reader.push(piece)
        else:
          var leaves = if rng.rand(1) == 0: rng.leavesRandom else: rng.textBuilt.leavesBuilt(rng)
          if rng.rand(3) == 0: leaves.insert(LeafSpeech(kind: KindSpeech.Pause, letters: "."), 0)
          if leaves.len > 0 and not is_spoken: part(is_boundary = leaves[0].letters == ".")
          placed.add text.addLeaves(leaves)
          change = reader.push(leaves)
        checkpoint text
        nif = nif[0 ..< change.at] & change.text
        check nif == reader.toNif  # le krapinka pe `live.nim`
        check nif & change.tail == text.whole(placed, is_live = true)
          # le flalu pe le krapinka be `live.nim`
      let change = reader.finish
      nif = nif[0 ..< change.at] & change.text
      check nif == text.whole(placed)

      # lo nu jmina lo pagbu cu mintu va'o lo nu ro pezli cu selvi'u
      let (merged, plain) = (nif.mergeParts, text.whole(@[]).mergeParts)
      check merged.is_whole == plain.is_whole  # le krapinka pe `merge.nim`
      check merged.nif.readModule.nested.mapIt(it.stripped) == plain.nif.readModule.nested


  test "Merge of parts reads place of words alone, and never of leaves beside them":
    for text in TEXTS_MERGED:
      checkpoint text
      var spoken: seq[LeafSpeech]
      for word in text.splitWhitespace:
        spoken.add LeafSpeech(kind: KindSpeech.Syllable, letters: word)
        spoken.add LeafSpeech(kind: KindSpeech.Pause, letters: ".")
      var heard = ""
      let
        placed = heard.addLeaves(spoken)
        plain = heard.whole(@[]).mergeParts
      check heard.whole(placed).mergeParts.nif.readModule.nested.mapIt(it.stripped) ==
        plain.nif.readModule.nested  # le krapinka pe `merge.nim`


  test "Merge drops leaves of each word that it drops, and no other leaf":
    var text = ""
    let
      placed = text.addLeaves("mi KLA ma . mi si do .".leavesSpelled)
      held = text.whole(placed).mergeParts.nif.readModule.leavesHeld
    check held.mapIt(it.letters).join(" ") == "mi KLA ma . do ."  # `CLL 19.13`


  test "Parts of speech merge into tree that whole reading gives, with each leaf":
    var count = 0
    for spoken in SPOKEN:
      let reading = spoken.leaves.readTextMarked
      if "(srera" in reading.toNif: continue
      check spoken.text.whole(spoken.leaves).mergeParts.nif == reading.toNif
        # le flalu pe le krapinka be `merge.nim`
      inc count
    check count >= COUNT_MERGED_LEAST  # `IX.3`
