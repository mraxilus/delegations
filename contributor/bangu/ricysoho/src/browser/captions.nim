## ralte ro valsi poi le papri pe lo tricu cu jarco ke'a to `XIII.1` toi
##   .i le cmene be ro klesi .e ro krinu cu zvati `terms.nim` ki'u lo nu ro papri cu pilno ri
##
##   |-------------|-------------------------------------------------------------------------------|
##   | lo cmene    | lo smuni                                                                      |
##   |-------------|-------------------------------------------------------------------------------|
##   | `Message`   | pa se cusku be le papri                                                       |
##   | `MESSAGES`  | le selci'a be ro se cusku ta'i ro bangu                                       |
##   | `counted`   | le te kancu be lo valsi .e lo jufra                                           |
##   | `errors`    | le te kancu be lo srera                                                       |
##   | `reading`   | lo ni le selci'a pu se tcidu ta'i lo cenpi'u                                  |
##   | `number`    | pa namcu poi lo prenu cu tcidu ke'a                                           |
##   | `duration`  | pa temci poi lo prenu cu tcidu ke'a                                           |
##   | `late`      | le te kancu be lo valsi poi lerci to `speed.nim` toi                          |
##   |-------------|-------------------------------------------------------------------------------|
##
## ni'o pa fancu cu ciska ro se cusku poi vasru pa namcu to `XIII.3` toi
##   .i lo lojbo cu ciska ta'i le tarmi po'u `cmene: namcu`
##   .i ki'u bo le tarmi cu mapti ro namcu
##
## ni'o no te fanva pu cipra le lojbo to `XIII.10` toi
##   .i le genturfa'i cu tcidu ro le lojbo ne'i lo cipra

{.experimental: "strictFuncs".}

import std/[math, strutils]

import ../ricysoho/terms


type Message* {.pure.} = enum  ## pa se cusku be le papri ja'i le smuni be ri
  Title  ## le cmene be le papri
  Search  ## le velski be le papri be'o poi lo sabji be le papri cu sisku ne'i ke'a
  Field  ## le cmene be le stuzi be lo nu ciska
  Hint  ## le se cusku be le kunti stuzi be lo nu ciska
  Stream  ## le batke be lo nu benji ro valsi
  Halt  ## le batke be lo nu sisti lo nu benji
  Clear  ## le batke be lo nu vimcu le selci'a
  Examples  ## le cmene be le girzu be lo mupli
  Forms  ## le cmene be le girzu be lo tarmi
  Bars  ## le tarmi poi lo linji cu cnita lo valsi
  Boxes  ## le tarmi poi lo tanxe cu nenri lo tanxe
  Nif  ## le tarmi poi lo samtci cu tcidu ke'a
  Languages  ## le cmene be le girzu be lo bangu
  Empty  ## le se cusku ca lo nu no selci'a cu zvati
  Refused  ## le cmene be pa srera
  Unfinished  ## le cmene be pa jufra poi na mulno
  Note  ## le cmene be pa notci
  Waits  ## le se cusku poi lidne lo cmene be lo se denpa
  Colours  ## le cmene be le liste be lo skari
  Sources  ## le cmene be le liste be lo krasi
  Credit  ## le krasi .e le javni be le mupli pe `Wikipedia`
  Revision  ## le judri be le mupli pe `Wikipedia`
  History  ## le judri be le liste be ro finti be le mupli pe `Wikipedia`
  Speed  ## le cmene be le pagbu poi cusku lo temci
  WordsTimed  ## le cmene be le pixra be lo temci be ro valsi
  WordsWithin  ## le cmene be le kruvi be lo temci be ro valsi
  StretchesTimed  ## le cmene be le pixra be lo ni ro pagbu cu se tcidu sutra
  StretchesWithin  ## le cmene be le kruvi be lo temci be ro pagbu
  PartReads  ## le smuni be le skari be lo nu tcidu
  PartDraws  ## le smuni be le skari be lo nu pixra
  Arrives  ## le temci poi le bavla'i valsi cu klama ca ke'a
  EachSecond  ## lo valsi poi se tcidu ca pa snidu
  SlowestWords  ## le cmene be le cartu be lo valsi
  SlowestStretches  ## le cmene be le cartu be lo pagbu
  Word  ## le stedu be le valsi
  Place  ## le stedu be le namcu be le valsi
  Reads  ## le stedu be le temci be lo nu tcidu
  Draws  ## le stedu be le temci be lo nu pixra
  Stretch  ## le stedu be pa pagbu
  FirstWord  ## le cmene be le zunle fanmo be pa pixra
  LastWord  ## le cmene be le pritu fanmo be pa pixra
  Untimed  ## le se cusku ca lo nu no da pu se merli
  Timing  ## le se cusku ca lo nu ca'o merli
  Unpainted  ## le nu gunka poi no temci cu vasru ke'a


const MESSAGES*: array[Message, array[Language, string]] = [
  Message.Title: ["Lojban parse tree", "tricu be lo lojbo selci'a"],
  Message.Search: ["A parser of Lojban text that draws the tree of each sentence while a person " &
    "types, pastes or streams it word by word. One tree shows as bars under the words, as boxes " &
    "in boxes, or as NIF text that programs read. Each error stands at its word, with what the " &
    "grammar waits for there. A quiet page in light and dark, in English and Lojban.",
    "le papri cu pixra le tricu be ro lojbo jufra ca lo nu lo prenu cu ciska ja punji .i pa " &
    "tricu cu ka'e se jarco ta'i lo linji .a lo tanxe .a la nif. .i ro srera cu zvati le valsi"],
  Message.Field: ["Lojban text", "lo lojbo selci'a"],
  Message.Hint: ["Write or paste Lojban text of any length.",
    "ko ciska gi'a punji lo lojbo selci'a"],
  Message.Stream: ["Stream by word", "benji ro valsi"],
  Message.Halt: ["Stop", "sisti"],
  Message.Clear: ["Clear", "vimcu"],
  Message.Examples: ["Examples", "mupli"],
  Message.Forms: ["Form of the tree", "tarmi be le tricu"],
  Message.Bars: ["Bars", "linji"],
  Message.Boxes: ["Boxes", "tanxe"],
  Message.Nif: ["NIF text", "selci'a be fi la nif."],
  Message.Languages: ["Language of the page", "bangu be le papri"],
  Message.Empty: ["Write a text above, or pick an example.", "ko ciska gi'a cuxna pa mupli"],
  Message.Refused: ["Error", "srera"],
  Message.Unfinished: ["Unfinished", "na mulno"],
  Message.Note: ["Note", "notci"],
  Message.Waits: ["The grammar waits for one of these here:", "le gerna cu denpa pa di'e"],
  Message.Colours: ["Colours", "skari"],
  Message.Sources: ["Sources of the examples", "krasi be lo mupli"],
  Message.Credit: ["The example citri lo glibau is an article of the Lojban Wikipedia without " &
    "its headings and markup, by the authors in its history, under CC BY-SA 4.0.",
    "le mupli po'u lu citri lo glibau li'u cu papri la .uikipedias. secau le cmene be ro pagbu " &
    ".i le finti cu zvati le citri .i le javni cu du la'o gy. CC BY-SA 4.0 .gy."],
  Message.Revision: ["Revision 113344", "lo papri pe li 113344"],
  Message.History: ["History", "citri"],
  Message.Speed: ["Speed", "ni sutra"],
  Message.WordsTimed: ["Stream: from the arrival of each word to its tree",
    "temci be lo nu pa valsi cu klama kei bei lo nu le tricu be le valsi cu se pixra"],
  Message.WordsWithin: ["How many words stood within each time",
    "klani be lo valsi poi se pixra ca'o ro temci"],
  Message.StretchesTimed: ["Text: words read in a second, along the text",
    "klani be lo valsi poi se tcidu ca pa snidu ne'i ro pagbu"],
  Message.StretchesWithin: ["How many stretches were read within each time",
    "klani be lo pagbu poi se tcidu ca'o ro temci"],
  Message.PartReads: ["Reading, in the parser, with any wait for the word before",
    "nu le genturfa'i cu tcidu kei ja nu denpa le purci valsi"],
  Message.PartDraws: ["Drawing, on the page", "nu le papri cu pixra"],
  Message.Arrives: ["next word arrives", "nu le bavla'i valsi cu klama"],
  Message.EachSecond: ["words a second", "klani be lo valsi be'o ca pa snidu"],
  Message.SlowestWords: ["The slowest words", "lo valsi poi traji lo ka masno"],
  Message.SlowestStretches: ["The slowest stretches", "lo pagbu poi traji lo ka masno"],
  Message.Word: ["Word", "valsi"],
  Message.Place: ["Place", "namcu"],
  Message.Reads: ["Reading", "nu tcidu"],
  Message.Draws: ["Drawing", "nu pixra"],
  Message.Stretch: ["Stretch", "pagbu"],
  Message.FirstWord: ["first word", "pamoi valsi"],
  Message.LastWord: ["last word", "romoi valsi"],
  Message.Untimed: ["Nothing is timed yet. Pick or paste a whole text, or stream one.",
    "no da pu se merli .i ko cuxna gi'a punji gi'a benji pa mulno selci'a"],
  Message.Timing: ["The parser reads the text now. Its times stand here at the end.",
    "le genturfa'i ca'o tcidu .i le temci ba se jarco"],
  Message.Unpainted: ["No time here holds the work of the browser as it paints.",
    "no temci cu vasru lo nu le samtci pe lo papri cu skari le vidni"],
]
  ## le selci'a be ro se cusku ta'i ro bangu


func counted*(language: Language, words, parts: int): string =
  ## le te kancu be lo valsi .e lo jufra vu'o pe le selci'a
  case language
  of Language.English:
    $words & (if words == 1: " word, " else: " words, ") & $parts &
        (if parts == 1: " statement" else: " statements")
  of Language.Lojban: "valsi: " & $words & " · jufra: " & $parts


func errors*(language: Language, count: int): string =
  ## le te kancu be lo srera pe le selci'a
  case language
  of Language.English: $count & (if count == 1: " error" else: " errors")
  of Language.Lojban: "srera: " & $count


func reading*(language: Language, percent: int): string =
  ## lo ni le selci'a pu se tcidu ta'i lo cenpi'u
  case language
  of Language.English: "Reading: " & $percent & "%"
  of Language.Lojban: "ca'o tcidu: " & $percent & "%"



#[ ni'o ni'o ni'o lo temci ]#

func number*(language: Language, value: float): string =
  ## pa namcu poi lo prenu cu tcidu ke'a to `XIII.8` toi
  ##   .i `,` cu sepli ro ci lerfu
  ##   .i le re bangu cu ciska ta'i le mintu to `CLL 18.3` toi
  ##   .i pa namcu poi mleca li 10 cu se ciska ji'a pa lerfu poi se lidne lo pagbu slaka bu
  ##   .i pa namcu cu se jibri'e pu lo nu cuxna le tarmi
  ##   .i se ki'u bo li 9.96 cu se ciska ta'i li 10
  case language
  of Language.English, Language.Lojban:
    let tenths = round(value * 10) / 10
    if tenths < 10 and tenths != floor(tenths): return formatFloat(tenths, ffDecimal, 1)
    ($int(round(value))).insertSep(',')


func duration*(language: Language, ms: float): string =
  ## pa temci poi lo prenu cu tcidu ke'a
  ##   .i `ms` .a `s` cu te merli to `SI` toi
  ##   .i pa temci poi mleca `100 s` cu se ciska ji'a pa lerfu poi se lidne lo pagbu slaka bu
  let tenths = round(ms / 100) / 10
  if round(ms) < 1000: language.number(ms) & " ms"
  elif tenths < 100: formatFloat(tenths, ffDecimal, 1) & " s"
  else: language.number(ms / 1000) & " s"


func stretch*(language: Language; first, last: int): string =
  ## le namcu be le pamoi valsi .e le romoi valsi be pa pagbu
  let (a, b) = (language.number(float(first)), language.number(float(last)))
  case language
  of Language.English: (if first == last: "word " & a else: "words " & a & " to " & b)
  of Language.Lojban: a & " bi'o " & b


func resolved*(language: Language, ms_step: float): string =
  ## le temci poi mecrai lo ka le junla cu ka'e cusku ce'u
  ##   .i le te kancu be lo lerfu poi se lidne lo pagbu slaka bu cu banzu lo nu le namcu na du li 0
  ##   .i `ms_step` no roi du li 0 ki'u lo nu `tallier` cu dunda no da va'o la'e di'u
  var step = formatFloat(ms_step, ffDecimal, max(1, int(ceil(-log10(ms_step) - 1e-3))))
  step.trimZeros
  case language
  of Language.English: "The clock of this browser moves in steps of " & step & " ms."
  of Language.Lojban: "le temci poi mecrai fi le junla: " & step & " ms"


func arrives*(language: Language, limit: float): string =
  ## le cmene be le temci poi le bavla'i valsi cu klama ca ke'a
  case language
  of Language.English: "next word arrives, " & language.duration(limit)
  of Language.Lojban: "nu le bavla'i valsi cu klama: " & language.duration(limit)


func strong(text: string): string = "<b>" & text & "</b>"
  ## pa namcu poi le prenu cu viska ke'a ca le pamoi


func wordsTimed*(
  language: Language, count: int, median, slowest: float, word: string, place: int
): string =
  ## le te kancu be lo valsi .e le midju temci .e le zmaraitemci
  ##   .i le jalge .e `word` cu selci'a be fi `HTML`
  case language
  of Language.English:
    strong(language.number(float(count)) & (if count == 1: " word." else: " words.")) &
      " The middle word took " & strong(language.duration(median)) & ". The slowest took " &
      strong(language.duration(slowest)) & ": " & word & ", word " &
      language.number(float(place)) & "."
  of Language.Lojban:
    "valsi: " & strong(language.number(float(count))) & " · midju temci: " &
      strong(language.duration(median)) & " · zmaraitemci: " &
      strong(language.duration(slowest)) & " · masno valsi: " & word & " · namcu: " &
      language.number(float(place))


func textTimed*(
  language: Language, words: int, ms, speed, speed_least: float; first, last: int
): string =
  ## le te kancu be lo valsi .e le mulno temci .e le pagbu poi traji lo ka masno
  ##   .i le jalge cu selci'a be fi `HTML`
  case language
  of Language.English:
    strong(language.number(float(words)) & (if words == 1: " word" else: " words")) & " in " &
      strong(language.duration(ms)) & ", so " & language.number(speed) &
      " words a second. The slowest stretch read " &
      strong(language.number(speed_least) & " a second") & ": " &
      language.stretch(first, last) & "."
  of Language.Lojban:
    "valsi: " & strong(language.number(float(words))) & " · temci: " &
      strong(language.duration(ms)) & " · valsi ca pa snidu: " & language.number(speed) &
      " · mecrai: " & strong(language.number(speed_least)) & " · pagbu: " &
      language.stretch(first, last)


func wordTimed*(language: Language, word: string, place: int; reading, drawing: float): string =
  ## pa valsi .e le namcu be le valsi .e le re temci be le valsi
  ##   .i le jalge .e `word` cu selci'a be fi `HTML`
  let
    (place, reading, drawing) =
      (language.number(float(place)), language.duration(reading), language.duration(drawing))
  case language
  of Language.English:
    word & " word " & place & "<br>reading " & reading & ", drawing " & drawing
  of Language.Lojban:
    word & " namcu: " & place & "<br>nu tcidu: " & reading & " · nu pixra: " & drawing


func stretchTimed*(language: Language; first, last: int; speed: float): string =
  ## pa pagbu .e le te kancu be lo valsi poi se tcidu ca pa snidu
  ##   .i le jalge cu selci'a be fi `HTML`
  case language
  of Language.English:
    strong(language.number(speed) & " words a second") & "<br>" & language.stretch(first, last)
  of Language.Lojban:
    "valsi ca pa snidu: " & strong(language.number(speed)) & "<br>" & language.stretch(first, last)


func gathered*(language: Language, size: int): string =
  ## le te kancu be lo valsi poi pa linji cu sinxa ke'a
  case language
  of Language.English:
    "Each bar shows the slowest of " & language.number(float(size)) &
      (if size == 1: " word." else: " words.")
  of Language.Lojban: "valsi pe ro linji: " & language.number(float(size))


func late*(
  language: Language; count_late, count: int; limit: float, is_whole: bool
): string =
  ## le te kancu be lo valsi poi se pixra ba lo nu le bavla'i valsi cu klama
  ##   .i va'o lo nu `is_whole` na jetnu kei `count` cu te kancu lo romoi valsi po'o
  let (late, all) = (language.number(float(count_late)), language.number(float(count)))
  case language
  of Language.English:
    late & " of " & (if is_whole: "" else: "the last ") & all &
      (if count == 1: " word" else: " words") & " took " & language.duration(limit) &
      " or longer."
  of Language.Lojban:
    "lerci valsi: " & late & " · " & (if is_whole: "" else: "romoi ") & "valsi: " & all &
      " · jimte: " & language.duration(limit)
