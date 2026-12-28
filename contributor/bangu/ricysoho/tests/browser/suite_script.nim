## cipra lo du'u le genturfa'i pe `JavaScript` to `src/javascript/bridge.nim` toi cu mintu le jbezba
##     ne'i `headless Chromium` noi lo minde po'u `drive` rinka lo nu ke'a cfari to
##     `tools/drive.nim` toi
##   .i ro jufra pe le stomupli pe `Tatoeba` cpacu le seljdi poi le jbezba cu dunda ke'a ca lo nu
##       ciska le mupli
##   .i lo dacti pe `parseLojban` mintu `ReadingText` ro datnypau
##
## ni'o va'o lo nu ro boi vomoi jufra pe le mupli cu se tcidu kei `JS` ciska lo selci'a be fi `NIF`
##     be'o pe le jufra
##   .i le selci'a cu se tcidu ta'i le velski be le tarmi gi'e rapyzba le multricu pe le jufra
##       sepi'o le tcidu pe le jbena cipra to `suites/reader_nif.nim` toi
##   .i `parseLojbanToNif` dunda lo selci'a be fi `NIF` be'o poi mintu le selci'a pe le mupli poi le
##       jbecipra cu vasru ke'a ku'o ro stuzi
##
## ni'o jdima fa lo nu lo nu tcidu ro jufra cu nitcu ji'i `70 ms` ne'i `JS`
##   .i se ki'u bo va'o lo nu tcidu le mulmupli kei le temci cu zenba fi ji'i `13 s`
##   .i le jbecipra cu tcidu ro selci'a pe lo selci'agri
##
## ni'o le mupli cu pilno 86 lo 88 javni poi selcme ne'i `CLL 21.1`
##   .i le gerna .e le tcidu be lo porsi be lo valsi cu to'e curmi su'o le jufra
##   .i le se to'e curmi cu du 49 jufra
##   .i se ki'u bo pa nu cipra cu cipra lo so'e pagbu be le genturfa'i ne'i `JavaScript` to
##       `sample_tatoeba/sentences.nim` toi
##
## ni'o le seljdi cu vasru lo nu to'e curmi .e le javni ta'i lo nu `tools/tatoeba.nim` ciska kei
##     gi'e kunti va'o lo nu le jufra cu se tcidu
##
## ni'o le cipra cu fasnu ne'i lo papri gi'e sepli `test_suites.nim`
##   .i ki'u bo le cripu cu pencu lo dacti pe `JavaScript` sepi'o `std/jsffi` noi le jbezba na ka'e
##       fanva ke'a
##
## ni'o le cusku cu benji ro cipra le sabji samtci
##   .i ba bo le cusku cu benji lo famna'u pe le nu cipra
##   .i se ki'u bo pa xusra poi fliba cu rinka lo nu `drive` fliba to `report.nim` toi
##
## ni'o `node` na pilno le cipra to lo seljdi bu'u `#859` toi
##   .i se ki'u bo le samtci cu se cipra ne'i le papri noi le samtci cu fasnu ne'i ke'a
##
## ni'o le cipra cu se fanva sepi'o `-d:release` ta'i lo nu lo minde po'u `javascript` zbasu le
##     samtci
##   .i se ki'u bo le cipra cu cipra le selzba poi se benji to `IX.6` toi
##   .i pa xusra poi fliba cu cusku ji'a lo linji pe vo'a
##   .i `check` jdice le linji ca lo nu fanva
##
## ni'o pa minde po'u `-d:` pe lo nu sisti cu na selpli
##   .i se ki'u bo ro jufra poi lo seljdi be fi ke'a cu cenba cu selsku ne'i pa nu cipra

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options, strutils, unittest]

import ../../src/ricysoho/samples/citri_lo_glibau
import ../../src/javascript/bridge
import ../../src/browser/tree
import ../../src/ricysoho/[layers, live, nif, places, prose]
import ../sample_tatoeba/sentences
import ../suites/reader_nif
import ./report


const  # lo stodi pe le cipra pe le samtci
  STRIDE_NIF = 4  ## le flalu pe `NIF` tcidu ro boi vomoi jufra pe le mupli
  COUNT_TREES_LEAST = 40
    ## lo du'u xo kau lo 519 jufra poi le flalu cu cuxna ke'a se tcidu
    ##   .i le flalu cu tcidu le tricu pe ro le jufra
  COUNT_PAIRS_WIDE = 2000
    ## lo te kancu be lu mi klama li'u ne'i le selci'a pe le cipra pe lo barda pagbu
    ##   .i le pagbu cu vasru 4002 genvla gi'e zmadu li 2542
  COUNT_SECTIONS = 4
    ## le klani be lo pagbu be le clani mupli be'o poi le cipra be lo nu fukpi cu tcidu ke'a
  COPIES_WORD_MOST = 496
    ## le klani be lo nu fukpi pe `nimCopy` poi pa nu tcidu cu ka'e rinka ke'a ki'u pa valsi
    ##   .i le klani cu selkancu le vi samtci to `VII.12` toi
    ##   .i va'o lo nu `walkChildren` cu cmene ro panzi ta'i `for` kei le klani cu du li 905
    ##   .i va'o lo nu `readTextMarked` cu fukpi le tricu pa roi kei le klani cu du li 584
    ##   .i va'o lo nu `join` cu fukpi le jufra pe lo ju'agri kei le klani cu du li 560
  COPIES_WORD_MOST_LETTER = 190
    ## le klani va'o lo nu pa lerfu cu se ciska ne'i pa clani selsku
    ##   .i le genturfa'i cu gunka
    ##   .i va'o lo nu `WordsKept` cu ralte no valsi kei le klani cu du li 510
  COPIES_WORD_MOST_RENEWED = 85
    ## le klani va'o lo nu pa lerfu cu se ciska ne'i pa clani selsku
    ##   .i le papri cu gunka
    ##   .i va'o lo nu `WordsRead` cu ralte no valsi kei le klani cu du li 385
  COPIES_WORD_MOST_BROKEN = 343
    ## le klani va'o lo nu le gerna cu to'e curmi pa jufra ne'i pa clani selsku
    ##   .i va'o lo nu `join` cu fukpi le jufra pe lo ju'agri kei le klani cu du li 406


proc workWatched() {.importjs: "(function() { var copy = nimCopy, big = BigInt; " &
  "self.workHeld = [copy, big]; self.workDone = [0, 0]; " &
  "nimCopy = function(d, s, t) { self.workDone[0] += 1; return copy(d, s, t); }; " &
  "BigInt = function(x) { self.workDone[1] += 1; return big(x); }; " &
  "BigInt.asIntN = big.asIntN; BigInt.asUintN = big.asUintN; })()".}
  ## cfari lo nu kancu ro nu fukpi pe `nimCopy`
  ##   .i ji'a kancu ro nu zbasu pa namcu pe `BigInt`
  ##   .i kancu ji'a ro nu fukpi pe `nimCopy` poi lo drata nu fukpi cu vasru ke'a
proc workCounted(): tuple[copies, bigs: int] {.importjs: "(function() { " &
  "nimCopy = self.workHeld[0]; BigInt = self.workHeld[1]; " &
  "return {Field0: self.workDone[0], Field1: self.workDone[1]}; })()".}
  ## sisti lo nu kancu gi'e dunda le re klani


func sections(): string = TEXT_ARTICLE.split("\nni'o")[0..<COUNT_SECTIONS].join("\nni'o")
  ## dunda le pagbu be le clani mupli be'o poi le cipra be lo nu fukpi cu tcidu ke'a


proc verdict(reading: JsObject): string =
  ## ciska lo jalge be `parseLojban` ta'i lo seljdi pe le mupli
  ##   .i lo kunti lerpoi va'o lo nu le selci'a cu se tcidu
  if reading.is_read.to(bool): return ""
  let rule = $reading.rule.to(cstring)
  $reading.refusal.to(cstring) & (if rule.len > 0: " " & rule else: "")



initReporter()


suite "Internal: JavaScript build":
  test "Each sentence of Tatoeba sample takes verdict native build gave it":
    var count = 0
    for sentence in SENTENCES_TATOEBA:
      # le seljdi cu seldu'a ca lo nu ciska le mupli
      check parseLojban(cstring(sentence.text)).verdict == sentence.verdict  # le jbezba
      inc count
    check count == SENTENCES_TATOEBA.len  # `IX.3` to lo bandu cu ralte ro jufra toi


  test "Object of text that reads holds occurrences, units and tree":
    let reading = parseLojban("mi klama le zarci")  # `Example 2.1` pe `CLL 1.1`
    check reading.is_read.to(bool)  # `prose.nim` to le selci'a cu se tcidu toi
    check reading.occurrences.length.to(int) == 4  # ro valsi cu se tcidu pa roi
    # le cmene cu mintu le selci'a be le cukta
    check reading.occurrences[0].reading.selmaho.to(cstring) == "KOhA"  # `CLL 20`
    check reading.occurrences[1].reading.kind.to(cstring) == "Gismu"  # `CLL 4.4` to zo klama toi
    check reading.occurrences[1].stress == jsNull  # no brale'u cu sinxa lo nu basna
    # lo stuzi poi zo klama cfari bu'u ke'a
    check reading.occurrences[1].start.to(int) == 3  # `stream.nim`
    # lo stuzi poi se lidne le romoi lerfu be zo klama
    check reading.occurrences[1].finish.to(int) == 8  # `stream.nim`
    check reading.units.length.to(int) == 4  # ro valsi cu selvau pa genvla
    # le genvla pe lo brivla
    check reading.units[1].terminal.to(cstring) == "BRIVLA"  # `CLL 21.1`
    # le javni pe li 0 cu krasi le tricu
    check reading.tree.rule.to(cstring) == "text"  # `CLL 21.1`
    check reading.tree.number.to(int) == 0


  test "Object of text refused holds refusal, its byte and rule, and stream before it":
    let typo = parseLojban("mi klama le zarc")  # zo zarci claxu le romoi lerfu to selfi'i toi
    check not typo.is_read.to(bool)
    check typo.refusal.to(cstring) == "Grammar"  # `CLL 21.1` to'e curmi
    check typo.start.to(int) == 12  # lo stuzi poi zoi gy. zarc .gy. cfari bu'u ke'a
    # le javni cu ca'o kalri vi gi'e traji lo ka nenri
    check typo.rule.to(cstring) == "sumti-6 97"  # le javni pe li 97
    # lo zunsna cu romoi
    check typo.stream.occurrences[3].reading.kind.to(cstring) == "Cmene"  # `CLL 4.8`
    # `.i.ai` .a `.ia.i`
    #   .i selfi'i
    let tie = parseLojban("iai")  # `CLL 4.9` le javni pe li 3
    check tie.refusal.to(cstring) == "Stream"
    # re fendi cu nitcu lo mecraide'a
    check tie.stream.refusal.to(cstring) == "Split"  # `CLL 3.3`
    check tie.stream.detail.to(cstring) == "ia i, or i ai"


  test "Byte of refusal counts text in UTF-8, apart from index of JavaScript string":
    let
      # `CLL 19.10`
      #   .i zo la'o sitna pa cmene
      #   .i selfi'i
      text = "la'o gy. Größe .gy. cu barda le zarc"
      start = parseLojban(cstring(text)).start.to(int)
    # le stuzi cu se kancu ta'i `Nim`
    check start == text.find("zarc")  # lo stuzi poi zoi gy. zarc .gy. cfari bu'u ke'a
    check start == 34
    check cstring(text).toJs.indexOf(cstring("zarc")).to(int) == 32  # `ö` .e `ß` du pa pagbu


  test "NIF of every fourth sentence of sample that reads reads back, and rebuilds tree whole":
    var count = 0
    for k in countup(0, SENTENCES_TATOEBA.high, STRIDE_NIF):
      if SENTENCES_TATOEBA[k].verdict.len > 0: continue  # lo nu to'e curmi cu vasru no tricu
      let reading = SENTENCES_TATOEBA[k].text.readText
      check reading.isReadBack  # `test_nif.nim` to le flalu pe le jbezba toi
      inc count
    check count >= COUNT_TREES_LEAST  # `IX.3` to lo bandu cu ralte lo jufra poi se tcidu toi


  test "parseLojbanToNif gives module native build writes, and null where text is refused":
    check $parseLojbanToNif(cstring(EXAMPLE_NIF.text)) == EXAMPLE_NIF.module  # `test_nif.nim`
    # le selci'a cu selfi'i
    check parseLojbanToNif("mi klama le zarc").isNil  # lo nu to'e curmi cu vasru no tricu
    # zo la'o
    #   .i selfi'i
    let quoted = $parseLojbanToNif("la'o gy. Größe .gy.")  # `CLL 19.10`
    # lo stuzi poi na mleca li 128 cu pagre lo lerpoi pe `JavaScript`
    check "\"Größe\"" in quoted  # le stuzi pe `UTF-8` na selga'i


  test "Number at each end of what `int` holds reads in script as nested reader reads it":
    # `int` cu cmalu ne'i `JavaScript`
    #   .i lo mulna'u poi dukse cu bilga lo ka se to'e curmi gi'e na sisti le samtci
    for digits in NUMBERS_ENDS:
      checkpoint digits
      check digits.isNumberAsNested  # `Numbers` pe le velski


  test "Part wider than 2,542 words that islands mark reads in JavaScript, as natively":
    # le gerna cu sisti ba zo cu gi'e tcidu le drata ta'i `addIslands`
    #   .i pa namcu poi sinxa pa jvasni .e pa krasi .e pa fanmo cu zmadu li 2 te'a 31 gi'e dukse
    #   .i le papri cu pu dukse ca lo nu tcidu le mulno cukta pe la .alis. to `#1382` toi
    let reading = ("mi cu" & " mi klama".repeat(COUNT_PAIRS_WIDE)).readTextMarked
    check reading.occurrences.len == 2 + 2 * COUNT_PAIRS_WIDE  # ro valsi cu se tcidu pa roi
    check reading.tree.stop.isSome  # `CLL 21.1` to zo mi na ka'e selbri toi
    if reading.tree.stop.isSome:
      check reading.tree.stop.get.at == 2  # le jbezba cu sisti bu'u le valsi poi zo cu lidne ke'a


  test "Read of text copies no more values for each word than its baseline, and no big number":
    # le klani be lo nu fukpi cu na zenba ta'i lo ni le tricu cu condi to `VII.10` toi
    #   .i pa nu fukpi pa jgena cu fukpi ro jgena poi zvati ne'i ri
    #   .i se ki'u bo pa nu fukpi ca ro nu pagre pa jgena cu fukpi pa jgena ta'i le ni ri cu condi
    #   .i `BigInt` cu masno
    #   .i se ki'u bo no ckiku be lo mulcmi cu pilno ri
    let text = sections()
    workWatched()
    let
      reading = text.readTextMarked
      bars = reading.toLayers.bars.len
      places = reading.toPlaces.len
      converted = reading.toConverted.len
      work = workCounted()
      words = reading.occurrences.len
    checkpoint "lo valsi .e lo linji .e lo stuzi .e lo selgalfi cu klani `" &
        $(words, bars, places, converted) & "`"
    check words >= 440  # `IX.3` to lo bandu toi
    check bars >= 300  # `IX.3`
    check places >= 100  # `IX.3`
    check converted >= 1  # `IX.3`
    check work.copies > 0  # le kancu cu viska lo nu fukpi
    checkpoint "le samtci cu zbasu " & $(work.copies div words) &
        " fukpi ca lo nu tcidu pa valsi .i zbasu " & $work.bigs & " me `BigInt`"
    check work.copies <= COPIES_WORD_MOST * words
    check work.bigs == 0


  test "Read of quotation with one broken sentence copies no more values than its baseline":
    # le tricu pe ro drata jufra ne'i le selsku na bilga lo nu se fukpi
    let text = "mi cusku lu " & sections() & " .i mi klama le .i mi klama li'u"
    workWatched()
    let
      reading = text.readTextMarked
      work = workCounted()
      words = reading.occurrences.len
    check words >= 450  # `IX.3` to lo bandu toi
    check reading.tree.stop.isNone  # le srejge cu nenri le selsku
    checkpoint "le samtci cu zbasu " & $(work.copies div words) &
        " fukpi ca lo nu tcidu pa valsi"
    check work.copies > 0  # le kancu cu viska lo nu fukpi
    check work.copies <= COPIES_WORD_MOST_BROKEN * words


  test "Letter typed in a quotation copies no more values than its baseline, and nor does its page":
    # lo srera poi le lerfu cu rinka ke'a cu selsnuji fi le selci'a
    func linesParts(nif: string): seq[string] =
      ## ro linji pe lo jufra
      for line in nif.splitLines:
        if line.len > 0 and not line.startsWith("(."): result.add line

    let
      text = "mi cusku lu " & sections()
      at = text.find(" .i ", text.len div 2) + " .i ".len
      words = text.splitWhitespace.len
    var
      reader = initReaderLive()
      parts: seq[Part]
      words_read: WordsRead
    discard reader.push(text)
    discard reader.finish
    let before = parts.renew(words_read, 0, reader.toNif.linesParts)
    workWatched()
    let
      change = reader.replace(at, at, "k")
      read = workCounted()
      lines = reader.toNif.linesParts
    workWatched()
    let
      renewal = parts.renew(words_read, 0, lines)
      renewed = workCounted()
    check change.finish == text.len + 1 and words >= 420  # `IX.3` to lo bandu toi
    check before.fresh == 1 and renewal.fresh == 1  # le selsku cu vasru ro valsi
    checkpoint "le genturfa'i cu zbasu " & $(read.copies div words) &
        " fukpi ca lo nu tcidu pa valsi .i le papri cu zbasu " & $(renewed.copies div words) &
        " fukpi ca lo nu pixra pa valsi"
    check min(read.copies, renewed.copies) > 0  # le kancu cu viska lo nu fukpi
    check read.copies <= COPIES_WORD_MOST_LETTER * words
    check renewed.copies <= COPIES_WORD_MOST_RENEWED * words


# lo famna'u pe le nu cipra ba lo nu ro cipra cu selsku
reportEnd(if countFailures() > 0: 1 else: 0)
