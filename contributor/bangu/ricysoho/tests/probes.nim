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

import std/[options, strutils]

import tallier/probes  # cuxna ro fancu poi se kancu gi'e sepli ro drata

import ../src/browser/tree
import ../src/ricysoho/[live, samples, terms]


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


func draw(typing: var Typing): string =
  ## zbasu le pixra be ro cnino valsi be le pamoi jufra
  discard typing.parts.renew(typing.words_read, 0, typing.reader.linesParts)
  let bounds = typing.parts.bounds(typing.text)
  var drawn = typing.parts[0].toLineDrawn(typing.text, bounds[0], Language.English)
  let
    splice = typing.drawn.splice(drawn)
    words = if splice.isSome: splice.get.words else: 0 .. typing.parts[0].words.high
  typing.drawn.take(drawn)
  typing.parts[0].toHtmlWords(typing.text, bounds[0], words, Language.English)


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


const  # lo selci'a poi ro cipra cu tcidu ke'a
  TALE_WHOLE = TEXT_TALE.splitWhitespace.join(" ")
  TALE = TALE_WHOLE[0 ..< TALE_WHOLE.rfind(" .i ", last = 1000)]
    ## pa ju'agri poi lo jibni be 200 valsi cu cmima ke'a
    ##   .i lo nu kancu le mulno ju'agri cu nitcu `6 min`
    ##   .i lo nu kancu le pagbu cu nitcu `2 min`
  FIRST = TALE[0 ..< TALE.find(" .i ")]  ## le pamoi jufra
  REST = TALE[FIRST.len .. ^1]
  OPENED = "mi cusku lu "
  CLOSED = " li'u"


var  # ro da cu cenba ki'u lo nu pa cipra cu ciska pa lerfu
  TYPING_PLAIN = initTyping(FIRST, REST)
  TYPING_QUOTED = initTyping(OPENED & FIRST, REST & CLOSED)
  TYPING_BREAKING = initTyping(OPENED & FIRST & " .i do le c", REST & CLOSED)
    ## le jufra cu to'e curmi ba lo nu pa lerfu cu se jmina
  WRITTEN = 0
    ## lo ni ro jalge cu clani
    ##   .i ri fanta lo nu le samtci cu vimcu pa cipra


proc typeLetter() {.apart.} =
  ## tcidu pa lerfu poi se ciska bu'u le krasi be pa clani ju'agri
  WRITTEN += TYPING_PLAIN.typed('k')


proc typeLetterQuoted() {.apart.} =
  ## tcidu pa lerfu poi se ciska bu'u le krasi be pa clani nu sitna
  WRITTEN += TYPING_QUOTED.typed('k')


proc typeLetterBreaking() {.apart.} =
  ## tcidu pa lerfu poi rinka lo nu pa jufra pe pa clani nu sitna cu se to'e curmi
  WRITTEN += TYPING_BREAKING.typed('u')


proc drawLetterQuoted() {.apart.} =
  ## zbasu le pixra ba lo nu `typeLetterQuoted` cu tcidu
  WRITTEN += TYPING_QUOTED.draw.len


proc readSentence() {.apart.} =
  ## tcidu gi'e pixra le pamoi jufra poi pa prenu cu ciska ke'a
  WRITTEN += initTyping(FIRST).drawn.words.len


proc main() =
  ## gunka ro cipra pa roi gi'e fliba va'o lo nu pa cipra cu zbasu no jalge
  for probe in [typeLetter, typeLetterQuoted, typeLetterBreaking, drawLetterQuoted, readSentence]:
    let before = WRITTEN
    probe()
    if WRITTEN == before: quit "ro cipra cu bilga lo ka ce'u zbasu su'o jalge"


main()
