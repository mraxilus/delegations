## gasnu ro da poi pa prenu cu denpa ke'a ku'o pa roi gi'e se ki'u bo curmi lo nu
##     `koch check-costs` cu kancu le nu gunka to `Article VII.14` toi
##   .i pa prenu cu denpa le linji .e le tricu ca ro nu danre pa batke
##   .i ro selci'a cu stodi
##   .i se ki'u bo pa klani cu cenba va'o po'o lo nu le samtci cu cenba
##
##   |--------------------|----------------------------------------------------------------------|
##   | lo cmene           | lo smuni                                                             |
##   |--------------------|----------------------------------------------------------------------|
##   | `typeLetter`       | pa lerfu ne'i pa ju'agri poi le gunka cu tcidu ta'i lo mulno         |
##   | `typeLetterLong`   | pa lerfu ne'i pa ju'agri poi le gunka cu tcidu ta'i ro jufra be ri   |
##   | `deleteLetterLong` | pa lerfu cu se vimcu gi'e rinka pa srera ne'i le mintu ju'agri       |
##   | `openError`        | le karda poi cusku le se denpa be le gerna ca lo nu cuxna pa srera   |
##   | `findParagraphs`   | pa lerfu ne'i pa clani selci'a pu lo nu tcidu pa ju'agri             |
##   | `openTree`         | le tricu be pa ju'agri                                               |
##   | `scrollTree`       | le bavla'i pagbu be le tricu ca lo nu le prenu cu muvdu le pixra     |
##   | `searchLetter`     | pa lerfu ne'i le stuzi be lo nu sisku                                |
##   | `copyGlosses`      | lo valsi .e lo glico valsi ca lo nu fukpi ri                         |
##   | `openSettings`     | le vreji be ro se cuxna be le prenu ca lo nu le papri cu cfari       |
##   | `chooseSetting`    | pa se cuxna cu cenba gi'e klama le vreji                             |
##   |--------------------|----------------------------------------------------------------------|
##
## ni'o le vi datnyvei cu kancu le jbezba po'o
##   .i `text_layers.nim` cu se fanva fi `JavaScript` po'o
##   .i se ki'u bo `readParagraph` .e `readParted` cu gunka ta'i `toParagraph` .e
##       `paragraphParted` pe ri to `Article II.9` toi
##   .i jdima fa lo nu no da kancu le nu le papri cu pixra kei .e le nu le gunka cu benji
##   .i `browser/suite_editor.nim` cu kancu lo nu le papri cu gunka
##
## ni'o no cipra cu kancu ti
##   Unprobed: faults, initKey, initSettings, toFile: le samtci cu pilno ri ca lo nu se fanva po'o
##   Unprobed: rootMissing: ri gunka pa roi po'o ca lo nu le prenu cu kalri pa datnyvei
##   Unprobed: grow, placeFree, readCorner: ri karbi so'u namcu po'o gi'e tcidu no liste

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, tables]

import ricysoho/[layers, names, places, prose, samples, terms]
from ricysoho/grammar import `$`
from ricysoho/nif import toNif
import tallier/probes  # cuxna ro fancu poi se kancu gi'e sepli ro drata

import ../src/browser/[draw, editor, lessons, search, sentences, settings]


type  # lo selci'a poi pa prenu cu ca'o ciska ke'a
  Held = Table[string, Sentence]  ## ro jufra poi le gunka pu tcidu ke'a

  Outcome = object  ## pa ju'agri poi se tcidu ta'i ro jufra be ri
    count_read: int  ## lo klani be lo jufra poi se cnino tcidu
    nodes: int
    stop: Option[StopNamed]  ## le stuzi be le pamoi srera


const  # lo selci'a poi ro cipra cu tcidu ke'a
  LENGTH_WHOLE = 1100
    ## le traji klani be pa ju'agri poi le gunka cu tcidu ke'a ta'i lo mulno
    ##     to `LENGTH_WHOLE_MOST` pe `text_layers.nim` toi
  TALE = TEXT_TALE.splitWhitespace.join(" ")
  LONG = TALE[0 ..< TALE.rfind(" .i ", last = 1500)]
    ## pa ju'agri poi zmadu `LENGTH_WHOLE` gi'e vasru 15 jufra
  SPAN_LETTER = LONG.find("jivna cu cfari") + "jivn".len
    ## le stuzi be le lerfu poi le prenu cu ciska gi'a vimcu ke'a
    ##   .i le jufra be ri cu na pamoi
    ##   .i se ki'u bo le stuzi be le srera cu sarcu le prula'i jufra
  LONG_CUT = LONG[0 ..< SPAN_LETTER] & LONG[SPAN_LETTER + 1 .. ^1]  ## `LONG` secau le lerfu
  COUNT_TEXTS = 10
    ## lo klani be lo nu `TEXT_TALE` cu krefu ne'i le clani selci'a
    ##   .i le clani selci'a cu vasru ji'i 28 ki'o lerfu .e 80 ju'agri
  TEXT_LONG = [TEXT_TALE].cycle(COUNT_TEXTS).join("\n\n")
  VIEW_LONG = 4000 .. 5000  ## le se viska pagbu be le clani selci'a
  WIDTH_VIEW = 1200  ## le ni le se viska pagbu be le tricu cu ganra to `px` toi
  LETTER = "t"
    ## le lerfu poi le nu sisku ri cu traji lo ka masno kei le ro lerfu
    ##   .i la'e di'u cu se merli de'i `2026-12-28`
  FOUND_MOST = 50  ## le traji klani be lo se facki pe pa nu sisku
  CHOICES_PERSON = CHOICES_FIRST.picked(Action.Glosses).picked(Action.Quotes)
    ## ro se cuxna be pa prenu poi pu galfi re se cuxna
  TEXT_PERSON = TEXT_FIRST.written(CHOICES_FIRST, CHOICES_PERSON)  ## le vreji be le mintu prenu


func paragraphWithQuotation(): string =
  ## le ju'agri be le lisri be'o poi pa nu sitna be ke'a cu vasru so'i jufra
  for span in TEXT_TALE.toParagraphs:
    if "dapsku" in TEXT_TALE[span]: return TEXT_TALE[span]


func initEntries(): seq[Entry] =
  ## ro gismu .e lo cmene be lo stuzi be ri ta'i lo valsi pe le liste
  ##   .i le liste pe le papri cu se cpacu lo drata bakfu poi le vi cipra na tcidu ke'a
  for entry in LIST_NAMES:
    let gloss = if entry.names.len > 0: entry.names[0] else: ""
    result.add toEntry(entry.word, gloss, entry.names.join(" "))


var WRITTEN = 0
  ## lo ni ro jalge cu clani
  ##   .i ri fanta lo nu le samtci cu vimcu pa cipra



#[ ni'o ni'o ni'o le nu tcidu ta'i le gunka ]#

proc readParagraph(text: string): ReadingMarked =
  ## tcidu pa ju'agri .a pa jufra ta'i `toParagraph` pe `text_layers.nim`
  result = text.readTextMarked
  WRITTEN += result.toLayers.bars.len + text.unitsByByte.len + result.toConverted.len
  for occurrence in result.occurrences:
    WRITTEN += ord(occurrence.reading.toGroup) + occurrence.reading.toGloss.len +
        occurrence.toSpoken.len
  for found in result.toPlaces:
    WRITTEN += namePlace(result.occurrences[found.head].toSpoken, found.place).get("").len


proc readParted(held: var Held, text: string): Outcome =
  ## tcidu pa clani ju'agri ta'i `paragraphParted` .e `sentencesJoined` pe `text_layers.nim`
  ##   .i ro jufra poi zvati `held` cu na se tcidu
  let spans = text.toSentences
  template sentenceRead(span: Slice[int]): Sentence =
    ## pa jufra .a pa girzu poi se tcidu pa roi
    let key = text[span]
    if key notin held:
      held[key] = key.readParagraph.toSentence
      inc result.count_read
    held[key]
  let
    sentences = spans.mapIt(sentenceRead(it))
    groups = sentences.toGroups.mapIt(sentenceRead(spans[it.a].a .. spans[it.b].b))
  if groups.len == 0 or not groups.isJoinable: return
  WRITTEN += text.unitsByByte.len
  result.nodes = groups.nodesJoined
  for k in 1..<groups.len:
    if groups[k].isRefused:
      result.stop = groups[k - 1].stopAfter(groups[k], is_first = k == 1)
      break



#[ ni'o ni'o ni'o ro da poi pa prenu cu denpa ke'a ]#

let  # lo selci'a poi no cipra cu kancu le nu zbasu ke'a
  PARAGRAPH = paragraphWithQuotation()
  READING = PARAGRAPH.readParagraph
  ENTRIES = initEntries()
  SPOKEN = LONG.toSentences.mapIt(LONG[it].readTextMarked.occurrences.mapIt(
      (it.toSpoken, it.reading.toGloss)))
    ## ro valsi .e lo glico valsi be ri pe ro jufra be le clani ju'agri

var  # ro da cu cenba ki'u lo nu pa cipra cu ciska pa lerfu gi'a zbasu pa tricu
  HELD_TYPED: Held  ## ro jufra pu lo nu le prenu cu ciska pa lerfu
  HELD_CUT: Held  ## ro jufra pu lo nu le prenu cu vimcu pa lerfu
  OUTCOME_LAST: Outcome
  TREE: PartDrawn


proc typeLetter() {.apart.} =
  ## tcidu pa ju'agri poi pa nu sitna be ke'a cu vasru so'i jufra ba lo nu ciska pa lerfu
  WRITTEN += PARAGRAPH.readParagraph.units.len


proc typeLetterLong() {.apart.} =
  ## tcidu le jufra poi vasru le lerfu gi'e gunma ro jufra be pa clani ju'agri
  OUTCOME_LAST = HELD_TYPED.readParted(LONG)


proc deleteLetterLong() {.apart.} =
  ## tcidu ba lo nu le lerfu cu se vimcu gi'e facki le stuzi be le srera
  OUTCOME_LAST = HELD_CUT.readParted(LONG_CUT)


proc openError() {.apart.} =
  ## cusku le se denpa be le gerna ca lo nu pa prenu cu cuxna le srera
  ##   .i le prenu cu denpa le karda ca lo nu danre pa valsi
  let (rule, stop) = OUTCOME_LAST.stop.get
  for language in Language:
    WRITTEN += language.waitedLine(stop.wanted, stop.expected.mapIt($it)).len
    WRITTEN += language.unfinishedLine(LETTER, rule, stop.wanted, stop.expected.mapIt($it)).len


proc findParagraphs() {.apart.} =
  ## fendi pa clani selci'a lo ju'agri gi'e porsi ri ta'i `initJob` pe `text_layers.nim`
  ##   .i le gunka cu gasnu la'e di'u ca ro nu cenba
  let
    units = TEXT_LONG.unitsByByte
    paragraphs = TEXT_LONG.toParagraphs
    keys = paragraphs.mapIt(TEXT_LONG[it])
  WRITTEN += keys.len +
      paragraphs.mapIt(units[it.a] .. units[it.b + 1] - 1).orderRead(VIEW_LONG).len


proc openTree() {.apart.} =
  ## ciska le ju'agri fi `NIF` gi'e punji le tricu gi'e pixra le se viska pagbu
  TREE = figure(toNif(READING.tree, READING), Language.English).part
  WRITTEN += TREE.marks(0 .. WIDTH_VIEW).len


proc scrollTree() {.apart.} =
  ## pixra le bavla'i pagbu be le tricu
  WRITTEN += TREE.marks(WIDTH_VIEW .. 2 * WIDTH_VIEW).len


proc searchLetter() {.apart.} =
  ## sisku pa lerfu ne'i ro valsi pe le liste
  WRITTEN += LETTER.ranked(ENTRIES, FOUND_MOST).len


proc copyGlosses() {.apart.} =
  ## ciska lo valsi .e lo glico valsi be pa clani ju'agri
  WRITTEN += SPOKEN.interlinear.len


proc openSettings() {.apart.} =
  ## tcidu le vreji be ro se cuxna be pa prenu .e ro batke
  ##   .i le papri na spuda no batke gi'e na jarco no se cuxna be le prenu pu la'e di'u
  let taken = TEXT_PERSON.taken(CHOICES_FIRST)
  WRITTEN += taken.keys.len + taken.choices.values[Action.Glosses].len


proc chooseSetting() {.apart.} =
  ## pa se cuxna cu cenba gi'e klama le vreji
  WRITTEN += TEXT_PERSON.written(CHOICES_PERSON, CHOICES_PERSON.picked(Action.Bars)).len



#[ ni'o ni'o ni'o le nu gunka ]#

proc main() =
  ## gunka ro cipra pa roi gi'e fliba va'o lo nu pa cipra na gunka ta'i le se skicu be ri
  template check(is_right: bool, message: string) =
    ## fliba va'o lo nu `is_right` na jetnu
    if not is_right: quit message
  check PARAGRAPH.len in 1..LENGTH_WHOLE,
    "le gunka cu bilga lo ka tcidu le ju'agri ta'i lo mulno"
  check LONG_CUT.len > LENGTH_WHOLE,
    "le gunka cu bilga lo ka tcidu le clani ju'agri ta'i ro jufra be ri"
  discard HELD_TYPED.readParted(LONG_CUT)
  discard HELD_CUT.readParted(LONG)
  typeLetterLong()
  check OUTCOME_LAST.count_read == 1 and OUTCOME_LAST.nodes != 0 and OUTCOME_LAST.stop.isNone,
    "le lerfu poi se ciska cu bilga lo ka rinka lo nu tcidu pa jufra poi no srera cu zvati ke'a"
  deleteLetterLong()
  check OUTCOME_LAST.count_read == 1 and OUTCOME_LAST.stop.isSome,
    "le lerfu poi se vimcu cu bilga lo ka rinka lo nu tcidu pa jufra poi pa srera cu zvati ke'a"
  for probe in [
    typeLetter, openError, findParagraphs, openTree, scrollTree, searchLetter, copyGlosses,
    openSettings, chooseSetting,
  ]:
    let before = WRITTEN
    probe()
    check WRITTEN > before, "ro cipra cu bilga lo ka ce'u zbasu su'o jalge"


main()
