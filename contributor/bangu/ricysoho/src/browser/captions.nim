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
##   | `paced`     | le cmene be pa linji poi cusku le temci be pa prenu to `pace.nim` toi         |
##   | `rated`     | le ni le re prenu cu sutra .e le smuni be le linji                            |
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

import std/[math, options, strutils]

import ../ricysoho/terms
import ./pace


type Message* {.pure.} = enum  ## pa se cusku be le papri ja'i le smuni be ri
  Heading  ## le stedu be le papri
  Search  ## le velski be le papri be'o poi lo sabji be le papri cu sisku ne'i ke'a
  Field  ## le cmene be le stuzi be lo nu ciska
  Hint  ## le se cusku be le kunti stuzi be lo nu ciska
  Stream  ## le batke be lo nu benji ro valsi
  Rest  ## le batke be lo nu jarco ro bavla'i valsi ca lo nu benji
  Paces  ## le cmene be le girzu be lo prenu poi le papri cu simsa ke'a lo ka sutra
  Speaker  ## le prenu poi traji lo ka sutra tavla
  Typist  ## le prenu poi traji lo ka sutra ciska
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
  Colours  ## le cmene be le liste be lo skari
  Sources  ## le cmene be le liste be lo krasi
  Credit  ## le krasi .e le javni be le mupli pe `Wikipedia`
  Revision  ## le judri be le mupli pe `Wikipedia`
  History  ## le judri be le liste be ro finti be le mupli pe `Wikipedia`
  Speed  ## le cmene be le pagbu poi cusku lo temci
  WordsTimed  ## le cmene be le pixra be lo temci be ro valsi
  WordsWithin  ## le cmene be le kruvi be lo temci be ro valsi
  StatementsTimed  ## le cmene be le pixra be lo temci be ro jufra
  StatementsWithin  ## le cmene be le kruvi be lo temci be ro jufra
  PartReads  ## le smuni be le skari be lo nu tcidu
  PartDraws  ## le smuni be le skari be lo nu pixra
  SlowestWords  ## le cmene be le cartu be lo valsi
  SlowestStatements  ## le cmene be le cartu be lo jufra
  Word  ## le stedu be le valsi
  Place  ## le stedu be le namcu be le valsi
  Reads  ## le stedu be le temci be lo nu tcidu
  Draws  ## le stedu be le temci be lo nu pixra
  Statement  ## le stedu be le jufra
  Size  ## le stedu be le te kancu be lo valsi pe pa jufra
  FirstWord  ## le cmene be le zunle fanmo be le pixra be lo valsi
  LastWord  ## le cmene be le pritu fanmo be le pixra be lo valsi
  FirstStatement  ## le cmene be le zunle fanmo be le pixra be lo jufra
  LastStatement  ## le cmene be le pritu fanmo be le pixra be lo jufra
  Untimed  ## le se cusku ca lo nu no da pu se merli
  Timing  ## le se cusku ca lo nu ca'o merli
  Unpainted  ## le nu gunka poi no temci cu vasru ke'a
  Shared  ## le nu gunka poi no temci be pa jufra cu vasru ke'a


const MESSAGES*: array[Message, array[Language, string]] = [
  Message.Heading: ["ricyso'o: Lojban trees", "ricyso'o .i lo lojbo tricu"],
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
  Message.Rest: ["Show the rest", "jarco ro bavla'i"],
  Message.Paces: ["Pace of the stream", "ni sutra fa lo nu benji"],
  Message.Speaker: ["Fastest speaker", "sutrai tavla"],
  Message.Typist: ["Fastest typist", "sutrai ciska"],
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
  Message.Colours: ["Colours", "skari"],
  Message.Sources: ["Sources of the examples", "krasi be lo mupli"],
  Message.Credit: ["The example citri lo glibau is an article of the Lojban Wikipedia without " &
    "its headings and markup, by the authors in its history, under CC BY-SA 4.0.",
    "le mupli po'u lu citri lo glibau li'u cu papri la .uikipedias. secau le cmene be ro pagbu " &
    ".i le finti cu zvati le citri .i le javni cu du la'o gy. CC BY-SA 4.0 .gy."],
  Message.Revision: ["Revision 113344", "lo papri pe li 113344"],
  Message.History: ["History", "citri"],
  Message.Speed: ["Speed", "ni sutra"],
  Message.WordsTimed: ["Stream: the time until each word had its tree, from when it was due",
    "temci be lo nu pa valsi cu bilga lo ka klama kei bei lo nu le tricu be le valsi cu se pixra"],
  Message.WordsWithin: ["How many words stood within each time",
    "klani be lo valsi poi se pixra ca'o ro temci"],
  Message.StatementsTimed: ["Text: the time that the grammar took for each statement",
    "temci be lo nu le gerna cu tcidu ro jufra"],
  Message.StatementsWithin: ["How many statements were read within each time",
    "klani be lo jufra poi se tcidu ca'o ro temci"],
  Message.PartReads: ["Reading, in the parser, with any wait before it",
    "nu le genturfa'i cu tcidu kei ja nu denpa le nu tcidu"],
  Message.PartDraws: ["Drawing, on the page", "nu le papri cu pixra"],
  Message.SlowestWords: ["The slowest words", "lo valsi poi traji lo ka masno"],
  Message.SlowestStatements: ["The slowest statements", "lo jufra poi traji lo ka masno"],
  Message.Word: ["Word", "valsi"],
  Message.Place: ["Place", "namcu"],
  Message.Reads: ["Reading", "nu tcidu"],
  Message.Draws: ["Drawing", "nu pixra"],
  Message.Statement: ["Statement", "jufra"],
  Message.Size: ["Words", "valsi"],
  Message.FirstWord: ["first word", "pamoi valsi"],
  Message.LastWord: ["last word", "romoi valsi"],
  Message.FirstStatement: ["first statement", "pamoi jufra"],
  Message.LastStatement: ["last statement", "romoi jufra"],
  Message.Untimed: ["Nothing is timed yet. Pick or paste a whole text, or stream one.",
    "no da pu se merli .i ko cuxna gi'a punji gi'a benji pa mulno selci'a"],
  Message.Timing: ["The parser reads the text now. Its times stand here at the end.",
    "le genturfa'i ca'o tcidu .i le temci ba se jarco"],
  Message.Unpainted: ["No time here holds the work of the browser as it paints.",
    "no temci cu vasru lo nu le samtci pe lo papri cu skari le vidni"],
  Message.Shared: ["The time of a statement is that of its tree. A statement that is read more " &
    "than once holds the time of each reading. Words that no tree holds have no dot. The time of " &
    "the text also holds the cut into words, the messages between the page and its parser, and " &
    "the drawing.",
    "le temci be pa jufra cu temci lo nu zbasu le tricu .i pa jufra poi za'u roi se tcidu cu " &
    "ponse le sumji be lo temci .i lo valsi poi no tricu cu vasru ke'a cu ponse no mokca .i le " &
    "temci be le selci'a cu vasru ji'a lo nu fendi lo valsi .e lo nu benji .e lo nu pixra"],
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


func resolved*(language: Language, ms_step: float): string =
  ## le temci poi mecrai lo ka le junla cu ka'e cusku ce'u
  ##   .i le te kancu be lo lerfu poi se lidne lo pagbu slaka bu cu banzu lo nu le namcu na du li 0
  ##   .i `ms_step` no roi du li 0 ki'u lo nu `tallier` cu dunda no da va'o la'e di'u
  var step = formatFloat(ms_step, ffDecimal, max(1, int(ceil(-log10(ms_step) - 1e-3))))
  step.trimZeros
  case language
  of Language.English: "The clock of this browser moves in steps of " & step & " ms."
  of Language.Lojban: "le temci poi mecrai fi le junla: " & step & " ms"


func message*(pace: Pace): Message =
  ## le cmene be pa prenu poi le papri cu simsa ke'a
  case pace
  of Pace.Speaker: Message.Speaker
  of Pace.Typist: Message.Typist


func paced*(language: Language, pace: Pace): string =
  ## le cmene be pa linji poi cusku le temci be pa prenu to `XIII.3` toi
  MESSAGES[pace.message][language] & ": " & language.duration(float(pace.pause))


func rated*(language: Language): string =
  ## le ni le re prenu cu sutra .e le smuni be le linji
  let
    speaker = language.number(float(RATES[Pace.Speaker]))
    typist = language.number(float(RATES[Pace.Typist]))
  case language
  of Language.English:
    "Each line is the time that a record holder has for one word. The speaker says " & speaker &
      " words a minute, and the typist writes " & typist & " on a steno machine. Both records " &
      "are of Guinness. The solid line is the pace of this stream."
  of Language.Lojban:
    "ro linji cu cusku le temci be pa valsi be pa prenu .i le sutrai tavla cu cusku " & speaker &
      " valsi ca pa mentu .i le sutrai ciska cu ciska " & typist & " valsi ca pa mentu sepi'o lo " &
      "cabra poi pa nu danre ke'a cu ka'e ciska pa mulno valsi .i la'o gy. Guinness World " &
      "Records .gy. krasi le re namcu .i le linji poi na se katna cu cusku le temci pe le vi nu " &
      "benji"


func strong(text: string): string = "<b>" & text & "</b>"
  ## pa namcu poi le prenu cu viska ke'a ca le pamoi


func wordsTimed*(
  language: Language, count: int, median, slowest: float, word: string, place: int
): string =
  ## le te kancu be lo valsi .e le zmaraitemci .e le midju temci
  ##   .i le zmaraitemci cu pamoi ki'u lo nu lo prenu cu sanji ri
  ##   .i le jalge .e `word` cu selci'a be fi `HTML`
  case language
  of Language.English:
    strong(language.number(float(count)) & (if count == 1: " word." else: " words.")) &
      " The slowest word took " & strong(language.duration(slowest)) & ": " & word & ", word " &
      language.number(float(place)) & ". The middle one took " &
      strong(language.duration(median)) & "."
  of Language.Lojban:
    "valsi: " & strong(language.number(float(count))) & " · zmaraitemci: " &
      strong(language.duration(slowest)) & " · masno valsi: " & word & " · namcu: " &
      language.number(float(place)) & " · midju temci: " & strong(language.duration(median))


func textTimed*(
  language: Language; words, statements: int; ms: float; speed: Option[float];
  median, slowest: float; statement: string; place: int
): string =
  ## le te kancu be lo valsi .e lo jufra be'o .e le mulno temci .e le zmaraitemci .e le midju
  ##   .i `speed` cu kancu lo valsi poi se tcidu ca pa snidu
  ##   .i no da va'o lo nu le junla na cenba
  ##   .i le jalge .e `statement` cu selci'a be fi `HTML`
  let
    (size, count) = (language.number(float(words)), language.number(float(statements)))
    pace = (if speed.isSome: language.number(speed.get) else: "")
  case language
  of Language.English:
    strong(size & (if words == 1: " word" else: " words")) & " in " & strong(count &
      (if statements == 1: " statement" else: " statements")) & " took " &
      strong(language.duration(ms)) &
      (if speed.isSome: ", so " & pace & " words a second" else: "") &
      ". The slowest statement took " & strong(language.duration(slowest)) & ": " & statement &
      ", statement " & language.number(float(place)) & ". The middle one took " &
      strong(language.duration(median)) & "."
  of Language.Lojban:
    "valsi: " & strong(size) & " · jufra: " & strong(count) & " · temci: " &
      strong(language.duration(ms)) & (if speed.isSome: " · valsi ca pa snidu: " & pace else: "") &
      " · zmaraitemci: " & strong(language.duration(slowest)) & " · masno jufra: " & statement &
      " · namcu: " & language.number(float(place)) & " · midju temci: " &
      strong(language.duration(median))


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


func statementTimed*(
  language: Language, statement: string; place, words: int; ms: float
): string =
  ## pa jufra .e le namcu be le jufra .e le te kancu be lo valsi .e le temci
  ##   .i le jalge .e `statement` cu selci'a be fi `HTML`
  let (place, size) = (language.number(float(place)), language.number(float(words)))
  case language
  of Language.English:
    statement & "<br>statement " & place & ", " & size & (if words == 1: " word" else: " words") &
      ": <b>" & language.duration(ms) & "</b>"
  of Language.Lojban:
    statement & "<br>namcu: " & place & " · valsi: " & size & " · temci: <b>" &
      language.duration(ms) & "</b>"


func pointed*(language: Language, size: int): string =
  ## le te kancu be lo jufra poi pa notci cu cusku le traji be ke'a bei lo ka masno
  case language
  of Language.English:
    "Each dot is one statement. Point at the chart to read the slowest of " &
      language.number(float(size)) & " there."
  of Language.Lojban:
    "ro mokca cu sinxa pa jufra .i pa notci cu cusku le masno traji be " &
      language.number(float(size)) & " jufra"


func gathered*(language: Language, size: int): string =
  ## le te kancu be lo valsi poi pa linji cu sinxa ke'a
  case language
  of Language.English:
    "Each bar shows the slowest of " & language.number(float(size)) &
      (if size == 1: " word." else: " words.")
  of Language.Lojban: "valsi pe ro linji: " & language.number(float(size))


func late*(language: Language, counts: array[Pace, int], count: int): string =
  ## le te kancu be lo valsi poi le temci be ke'a na mleca le temci be pa prenu
  let
    speaker = language.number(float(counts[Pace.Speaker]))
    typist = language.number(float(counts[Pace.Typist]))
    all = language.number(float(count))
  case language
  of Language.English:
    speaker & " of " & all & (if count == 1: " word" else: " words") & " took " &
      language.duration(float(Pace.Speaker.pause)) & " or longer, and " & typist & " took " &
      language.duration(float(Pace.Typist.pause)) & " or longer."
  of Language.Lojban:
    "valsi: " & all & " · valsi poi le temci be ke'a na mleca le temci be le sutrai tavla: " &
      speaker & " · valsi poi le temci be ke'a na mleca le temci be le sutrai ciska: " & typist
