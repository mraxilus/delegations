## gasnu ro da poi pa prenu cu denpa ke'a ku'o pa roi gi'e se ki'u bo curmi lo nu
##     `koch check-costs` cu kancu le nu gunka
##   .i pa prenu cu denpa le tricu ca ro nu vo'a danre pa batke
##   .i ro selci'a cu stodi
##   .i se ki'u bo pa klani cu cenba va'o po'o lo nu le samtci cu cenba
##
## ni'o le vi datnyvei cu kancu le jbezba po'o
##   .i `browser/suite_script.nim` cu kancu lo nu fukpi ca le mintu nu danre ne'i `JavaScript`
##   .i jdima fa lo nu no da kancu le nu le samtci pe lo papri cu skari le vidni

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import tallier/probes  # cuxna ro fancu poi se kancu gi'e sepli ro drata

import ../src/browser/tree
import ../src/ricysoho/[grammar, layers, live, prose, samples, stream, terms]


const WIDTHS_LABEL = block:
  ## le ni ro cmene be pa linji cu ganra ta'i `px`
  ##   .i pa lerfu cu ganra ji'i `6px` ne'i le papri
  var widths: array[Category, float]
  for category in Category: widths[category] = 6.0 * float(len($category))
  widths


type Typing = object  ## pa selci'a poi pa prenu cu ca'o ciska ke'a
  text: string
  at: int  ## le stuzi poi le bavla'i lerfu cu se jmina ke'a
  reader: ReaderLive
  parts: seq[Part]
  words_read: WordsRead
  drawn: LineDrawn  ## le pixra be le pamoi jufra


func linesParts(reader: ReaderLive): seq[string] =
  ## ro linji pe lo jufra
  for line in reader.toNif.splitLines:
    if line.len > 0 and not line.startsWith("(."): result.add line


func place(count: int): seq[Column] =
  ## le stuzi be lo valsi ne'i pa papri poi no da ka'e merli ke'a
  ##   .i pa linji be le selci'a cu vasru 20 valsi poi ganra `56px`
  ##   .i ro le namcu cu jibni le midju be la .gendlin. ne'i pa canko poi ganra `1280px`
  for w in 0 ..< count:
    let left = 62.5 * float(w mod 20)
    result.add (left, left + 56, 100.0 * float(w div 20))


func draw(typing: var Typing): string =
  ## zbasu le pixra be ro cnino valsi pe le pamoi jufra be'o .e le pixra be ro linji pe ri
  discard typing.parts.renew(typing.words_read, 0, typing.reader.linesParts)
  let bounds = typing.parts.bounds(typing.text)
  var drawn = typing.parts[0].toLineDrawn(typing.text, bounds[0], Language.English)
  let
    splice = typing.drawn.splice(drawn)
    words = if splice.isSome: splice.get.words else: 0 .. typing.parts[0].words.high
  typing.drawn.take(drawn)
  result = typing.parts[0].toHtmlWords(typing.text, bounds[0], words)
  let
    columns = place(typing.parts[0].words.len)
    labels = typing.parts[0].labels(columns, WIDTHS_LABEL)
  result.add typing.parts[0].toHtmlLayer(columns, labels, WIDTHS_LABEL, Language.English)


func initTyping(before: string, after = ""): Typing =
  ## tcidu gi'e pixra le selci'a pu lo nu pa prenu cu ciska pa lerfu
  ##   .i le prenu cu ciska bu'u lo jbini be `before` bei `after`
  result.text = before & after
  result.at = before.len
  discard result.reader.push(result.text)
  discard result.reader.finish
  discard result.draw


func typed(typing: var Typing, letter: char): int =
  ## tcidu pa lerfu poi pa prenu cu ciska ke'a gi'e dunda le ni le cnino `NIF` cu clani
  result = typing.reader.replace(typing.at, typing.at, $letter).text.len
  typing.text.insert($letter, typing.at)


func initStream(text: string): ReaderLive =
  ## tcidu lo valsi poi pu selbe'i ca lo nu ro bavla'i valsi cu denpa
  discard result.push(text)


func toTerminals(text: string): seq[Terminal] =
  ## dunda ro genvla pe le selci'a noi ro valsi cu vasru pa genvla
  text.readStream.occurrences.mapIt(it.reading.toTerminal.get)


func countWrong(typing: Typing): int =
  ## kancu ro jufra poi le gerna cu to'e curmi ke'a
  for part in typing.parts: result += ord(part.faults.len > 0)


const  # lo selci'a poi ro cipra cu tcidu ke'a
  TALE_WHOLE = TEXT_TALE.splitWhitespace.join(" ")
  TALE = TALE_WHOLE[0 ..< TALE_WHOLE.rfind(" .i ", last = 1000)]
    ## pa ju'agri poi lo jibni be 200 valsi cu cmima ke'a
    ##   .i lo nu kancu le mulno ju'agri cu nitcu `6 min`
    ##   .i lo nu kancu le pagbu cu nitcu `2 min`
  FIRST = TALE[0 ..< TALE.find(" .i ")]  ## le pamoi jufra
  REST = TALE[FIRST.len .. ^1]
  NAMED = FIRST & " fi la djan"
    ## le pamoi jufra poi pa lerfu cu ka'e se jmina ke'a secau lo nu le gerna cu to'e curmi
  SAID = "mi cusku "
  OPENER = "lu "
  OPENED = SAID & OPENER
  CLOSER = "li'u"
  CLOSED = " " & CLOSER
  SAYING = "le do cusku be lu le nanmu cu klama be'o cu barda mi"
  LACKING = (OPENED & FIRST & " le").toTerminals
    ## pa selci'a poi zo lu ca'o kalri ne'i ke'a zi'e poi no fanmo ka'e cikre ke'a
  NESTED = (OPENER & ([SAYING].cycle(12) & "mi cusku lu lo nu do").join(" .i ")).toTerminals
    ## pa selci'a poi ro jufra be ke'a cu vasru pa nenri nu sitna poi claxu le famvla
    ##   .i le romoi jufra po'o cu se to'e curmi
  DEEP = ["mi djica lo nu to do"].cycle(26).join(" .i ").toTerminals
    ## pa selci'a poi vasru 26 nenri selci'a zi'e poi ro sruri be ke'a cu claxu lo valsi
    ##   .i li 26 cu jimte to `NESTS_MOST` toi
  PARTED = [".i ni'o tu'e mi klama lu je"].cycle(8).join(" ").toTerminals
    ## pa selci'a poi ro pagbu be ke'a cu vasru pa zo tu'e poi ca'o kalri
    ##   .i ro srera cu rinka lo nu sisku za'u re'u ne'i lo pagbu poi lidne
  TRIED = "mi lo klama nu .i cu be do ni'o li'u ja poi".splitWhitespace.mapIt(
    FIRST & " .i " & OPENED & FIRST & " " & it & " mi klama" & CLOSED)
    ## lo selci'a poi simsa gi'e frica pa valsi
    ##   .i le pamoi jufra cu vasru no nenri selci'a
    ##   .i lo samtci poi cikre pa selci'a cu troci lo valsi pe ro selma'o bu'u pa stuzi


var  # ro da cu cenba ki'u lo nu pa cipra cu ciska pa lerfu
  TYPING_PLAIN = initTyping(NAMED, REST)
  TYPING_QUOTED = initTyping(OPENED & NAMED, REST & CLOSED)
  TYPING_BREAKING = initTyping(OPENED & FIRST, REST & CLOSED)
    ## le jufra cu to'e curmi ba po'o lo nu pa lerfu cu se jmina
  TYPING_DELETED = initTyping(OPENED & FIRST, REST & CLOSED)
  READER_STREAM = initStream(OPENED & TALE & " ")
  WRITTEN = 0
    ## lo ni ro jalge cu clani
    ##   .i ri fanta lo nu le samtci cu vimcu pa cipra


proc typeLetter() {.apart.} =
  ## tcidu pa lerfu poi se ciska bu'u le krasi be pa clani ju'agri
  WRITTEN += TYPING_PLAIN.typed('s')


proc typeLetterQuoted() {.apart.} =
  ## tcidu pa lerfu poi se ciska bu'u le krasi be pa clani nu sitna
  WRITTEN += TYPING_QUOTED.typed('s')


proc typeLetterBreaking() {.apart.} =
  ## tcidu pa lerfu poi rinka lo nu pa jufra pe pa clani nu sitna cu se to'e curmi
  WRITTEN += TYPING_BREAKING.typed('k')


proc drawLetterQuoted() {.apart.} =
  ## zbasu le pixra ba lo nu `typeLetterQuoted` cu tcidu
  WRITTEN += TYPING_QUOTED.draw.len


proc deleteQuotation() {.apart.} =
  ## tcidu ba lo nu zo lu cu se vimcu
  ##   .i se ki'u bo ro jufra pe le nu sitna cu cnino
  WRITTEN += TYPING_DELETED.reader.replace(SAID.len, OPENED.len, "").text.len


proc streamWord() {.apart.} =
  ## tcidu zo li'u poi fanmo pa clani nu sitna gi'e se benji ba ro drata valsi
  ##   .i zo li'u traji lo ka masno kei fo ro valsi to `PROVENANCE.md` toi
  ##   .i le papri cu benji ro valsi .e le kutle'u poi jersi ri
  WRITTEN += READER_STREAM.push(CLOSER & " ").tail.len  # le pagbu ca'o kalri


proc readSentence() {.apart.} =
  ## tcidu gi'e pixra le pamoi jufra poi pa prenu cu ciska ke'a
  ##   .i le cartu poi se zbasu pa roi cu na se kancu ki'u lo nu lo drata selci'a pu se tcidu
  WRITTEN += initTyping(FIRST).drawn.words.len


proc readAlone() {.apart.} =
  ## tcidu pa jufra gi'e ralte no pagbu be ri
  ##   .i lo nu ralte cu nitcu lo temci gi'e sidju po'o lo bavla'i nu tcidu
  WRITTEN += ord(FIRST.readText.is_read)


proc judgeQuotation() {.apart.} =
  ## jdice lo du'u pa selci'a poi zo lu ca'o kalri ne'i ke'a cu se to'e curmi
  ##   .i lo samtci poi cikre pa selci'a cu troci so'i selci'a pu lo nu vo'a dafsku
  WRITTEN += LACKING.readGrammar.at


proc judgeNested() {.apart.} =
  ## facki le fanmo be ro nenri nu sitna pe pa clani nu sitna
  ##   .i da'i lo nu ro genvla cu se tcidu za'u re'u ca ro srera cu jmina so'i jbezba
  WRITTEN += NESTED.readGrammar.at


proc judgeDeep() {.apart.} =
  ## sisku lo fanmo be so'i nenri selci'a poi ro sruri be ke'a cu na'e mulno
  ##   .i ro nenri selci'a cu se troci
  WRITTEN += DEEP.readGrammar.at


proc markParted() {.apart.} =
  ## zbasu le tricu pe lo selci'a poi pa srera cu zvati ro pagbu be ke'a
  WRITTEN += 1 + ord(PARTED.readGrammarMarked.is_terminal)


proc tryWords() {.apart.} =
  ## jdice lo du'u xu kau ro selci'a poi simsa cu se curmi
  ##   .i pa `TextsKept` cu ralte lo valsi .e lo pagbu pe ro lidne selci'a
  var texts: TextsKept
  for text in TRIED: WRITTEN += 1 + ord(texts.readText(text).is_read)


proc main() =
  ## gunka ro cipra pa roi gi'e fliba va'o lo nu pa cipra cu zbasu no jalge
  ##   .i ji'a fliba va'o lo nu pa lerfu cu rinka lo na'e se skicu
  if TYPING_PLAIN.countWrong + TYPING_QUOTED.countWrong + TYPING_BREAKING.countWrong > 0:
    quit "ro selci'a pu lo nu ciska pa lerfu cu bilga lo ka le gerna cu curmi ce'u"
  for probe in [
    typeLetter, typeLetterQuoted, typeLetterBreaking, drawLetterQuoted, deleteQuotation, streamWord,
    readSentence, readAlone, judgeQuotation, judgeNested, judgeDeep, markParted, tryWords,
  ]:
    let before = WRITTEN
    probe()
    if WRITTEN == before: quit "ro cipra cu bilga lo ka ce'u zbasu su'o jalge"
  for terminals in [LACKING, NESTED, DEEP, PARTED]:
    if terminals.readGrammar.is_read: quit "le cipra cu bilga lo nu tcidu pa srera"
  discard TYPING_PLAIN.draw
  discard TYPING_BREAKING.draw
  if TYPING_PLAIN.countWrong + TYPING_QUOTED.countWrong > 0:
    quit "le lerfu poi galfi le cmene cu bilga lo ka rinka no srera"
  if TYPING_BREAKING.countWrong == 0:
    quit "le lerfu poi galfi zo bajyjvi cu bilga lo ka rinka pa srera"


main()
