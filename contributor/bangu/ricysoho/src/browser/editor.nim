## lo cmene .e lo batke .e lo cmene be lo stuzi vu'o pe le papri pe lo nu ciska to `#1172` toi
##   .i le papri cu ciska ro cmene ta'i lo glico .a la lojban. ja'i `D2 c`
##   .i ro se zukte pe le papri cu ponse pa batke ja'i `D5`
##   .i no batke cu pilno lo sinxa pe pa samtci po'o mu'u `⌘`
##
##   |----------------|-------------------------------------------------------------------------|
##   | lo cmene       | lo smuni                                                                |
##   |----------------|-------------------------------------------------------------------------|
##   | `Language`     | le bangu pe le cmene pe le papri                                        |
##   | `Caption`      | pa cmene pe le papri                                                    |
##   | `Action`       | pa se zukte poi ponse pa batke                                          |
##   | `CAPTIONS`     | ro cmene ta'i re bangu                                                  |
##   | `SHORTCUTS`    | le batke be ro se zukte                                                 |
##   | `KINDS`        | le cmene be ro girzu be lo valsi ta'i re bangu                          |
##   | `PLAINS`       | le sampu cmene be ro klesi be lo linji ta'i re bangu                    |
##   | `ofBrivla`     | le cmene be pa stuzi be pa brivla ne'i lo tanxe be le tricu             |
##   | `described`    | lo jbocme be pa stuzi ja'i `CLL 9.4`                                    |
##   | `labeled`      | le cmene be pa stuzi ne'i lo linji                                      |
##   | `filled`       | le selci'a poi cusku le stuzi poi pa sumti cu zvati ke'a                |
##   | `tagged`       | le selci'a poi cusku lo nu pa cmavo be `FA` cu punji pa sumti pa stuzi  |
##   | `statusLine`   | le linji poi cusku le se tcidu                                          |
##   | `summaryLine`  | le linji poi cusku le klani be lo jufra .e lo srera ne'i le sarji       |
##   | `ariaKeys`     | le batke ta'i le javni pe `aria-keyshortcuts`                           |
##   |----------------|-------------------------------------------------------------------------|
##
## ni'o lo jbocme be pa stuzi cu du lo sumti poi le stuzi cu pamoi ne'i ke'a
##   .i mu'u zo klama .e le remoi stuzi cu jbocme lu le se klama li'u to `CLL 9.4` toi
##   .i lo glico cmene be pa stuzi cu krasi `names.nim`
##   .i lo stuzi poi zmadu li 5 cu ponse no jbocme ki'u lo nu no cmavo be `SE` cu galfi ke'a

{.experimental: "strictFuncs".}

import std/[options, strutils]

import ../ricysoho/[layers, places]


type  # lo klesi pe lo cmene .e lo batke
  Language* {.pure.} = enum  ## le bangu pe le cmene pe le papri
    English  ## lo glico
    Lojban  ## la lojban.

  Caption* {.pure.} = enum  ## pa cmene pe le papri
    Title  ## le cmene be le papri
    Views  ## le cmene be le liste be ro papri
    Lede  ## le selci'a poi cusku le se zukte pe le papri
    Text  ## le cmene be le stuzi be lo nu ciska
    Typed  ## le cmene be le tanxe poi le prenu cu ciska ne'i ke'a
    Samples  ## le cmene be lo mupli
    Show  ## le cmene be lo batke poi jarco lo pagbu be le pixra
    Places  ## le batke poi jarco lo stuzi
    Bars  ## le batke poi jarco lo linji
    Glosses  ## le batke poi jarco lo glico valsi be ro valsi
    Classes  ## le batke poi jarco lo selma'o
    Labels  ## le batke poi cuxna le bangu pe lo cmene
    Start  ## le selci'a pe le ctuca pu lo nu le prenu cu cuxna da
    Here  ## le cmene be le liste be ro stuzi be pa brivla
    NotSaid  ## le selci'a pe pa stuzi poi no sumti cu zvati ke'a
    Parts  ## le cmene be le liste be ro pagbu be pa linji
    In  ## le valsi poi lidne ro linji poi vasru le se cuxna
    None  ## le selci'a va'o lo nu le liste cu vasru no smuni be pa valsi
    Wider  ## le batke poi cuxna le barda pagbu
    Narrower  ## le batke poi cuxna le cmalu pagbu
    Close  ## le batke poi ganlo le ctuca
    Lesson  ## le cmene be le stuzi be le ctuca
    Colours  ## le cmene be le stuzi be lo skari
    Words  ## le cmene be lo skari be lo valsi
    Entry  ## le cmene be le smuni pe le liste
    HintWord  ## le selci'a pe le dizlo poi cusku lo nu samcu'a pa valsi
    HintBar  ## le selci'a pe le dizlo poi cusku lo nu samcu'a pa linji
    HintParts  ## le selci'a pe le dizlo poi cusku le batke pe lo barda .a lo cmalu pagbu
    HintShow  ## le selci'a pe le dizlo poi cusku le batke pe lo pagbu be le pixra
    Structure  ## le batke poi jarco le tricu
    Boxes  ## le cmene be le tanxe be le tricu
    Tree  ## le cmene be le pixra be le tricu pe `pages/live.html`
    Nif  ## le cmene be le selci'a be fi `NIF`
    StructureHint  ## le selci'a poi skicu le tricu
    Sentence  ## le cmene be pa jufra ne'i le pluta be le tricu

  Action* {.pure.} = enum  ## pa se zukte poi ponse pa batke ja'i `D5`
    Places  ## jarco ja mipri lo stuzi
    Bars  ## jarco ja mipri lo linji
    Glosses  ## jarco ja mipri lo glico valsi
    Classes  ## jarco ja mipri lo selma'o
    Structure  ## jarco ja mipri le tricu
    Labels  ## cuxna le drata bangu
    Wider  ## cuxna le barda pagbu
    Narrower  ## cuxna le cmalu pagbu
    Close  ## ganlo le ctuca

  Shortcut* = object  ## pa batke
    code*: string  ## le cmene be le batke ja'i `KeyboardEvent.code`
    is_alt*: bool  ## le batke cu nitcu `Alt`
    shown*: string  ## le cmene be le batke poi le papri cu jarco ke'a


const  # ro cmene .e ro batke
  CAPTIONS*: array[Caption, array[Language, string]] = [
    ["Lojban editor", "ciska bau la lojban."],
    ["Pages", "lo papri"],
    ["Write Lojban in the box. The parser reads it as you type, and each word and bar can " &
      "tell you what it does here.", "ko ciska lo jboselci'a ne'i le tanxe .i le genturfa'i " &
      "cu tcidu ri ca lo nu do ciska"],
    ["Text", "le se ciska"],
    ["Lojban text", "lo jboselci'a"],
    ["Samples", "mupli"],
    ["Show", "viska"],
    ["Places", "stuzi"],
    ["Bars", "linji"],
    ["Glosses", "glico valsi"],
    ["Classes", "selma'o"],
    ["Labels", "cmene"],
    ["Click a word or a bar to see what it means here.", "ko cuxna pa valsi .a pa linji"],
    ["Here, in this sentence", "ne'i le vi bridi"],
    ["not said", "na se cusku"],
    ["Made of", "pagbu"],
    ["in", "ne'i"],
    ["The lists hold no meaning for this word.", "no liste cu vasru lo smuni be le vi valsi"],
    ["Wider part", "barda pagbu"],
    ["Narrower part", "cmalu pagbu"],
    ["Close", "ganlo"],
    ["Lesson", "le ctuca"],
    ["Colours", "lo skari"],
    ["Words", "valsi"],
    ["Dictionary entry", "le smuni pe le liste"],
    ["Click a word: the bars that hold it light up and name themselves",
      "ko samcu'a pa valsi .i ro linji poi vasru ke'a cu carmi gi'e cusku le cmene"],
    ["Click a bar: that part and its pieces", "ko samcu'a pa linji .i le pagbu .e ro pagbu be ri"],
    ["wider or narrower part", "lo barda .a lo cmalu pagbu"],
    ["show or hide", "jarco ja mipri"],
    ["Structure", "tricu"],
    ["Boxes", "tanxe"],
    ["Tree", "pixra be le tricu"],
    ["NIF", "le selci'a be fi la .nif."],
    ["Point at a box to mark its words in the text, and move the cursor in the text to mark its " &
      "box. Each box gives its plain name first and its rule of CLL 21.1 after it.",
      "ko pencu pa tanxe .i ro valsi pe ke'a cu carmi .i ko muvdu le korbi .i le tanxe pe ke'a cu " &
      "carmi"],
    ["sentence", "jufra"],
  ]
    ## ro cmene pe le papri ta'i lo glico .e la lojban.
  SHORTCUTS*: array[Action, Shortcut] = [
    Shortcut(code: "KeyP", is_alt: true, shown: "Alt+P"),
    Shortcut(code: "KeyR", is_alt: true, shown: "Alt+R"),
    Shortcut(code: "KeyG", is_alt: true, shown: "Alt+G"),
    Shortcut(code: "KeyC", is_alt: true, shown: "Alt+C"),
    Shortcut(code: "KeyU", is_alt: true, shown: "Alt+U"),
    Shortcut(code: "KeyL", is_alt: true, shown: "Alt+L"),
    Shortcut(code: "ArrowUp", is_alt: true, shown: "Alt+↑"),
    Shortcut(code: "ArrowDown", is_alt: true, shown: "Alt+↓"),
    Shortcut(code: "Escape", is_alt: false, shown: "Esc"),
  ]
    ## le batke be ro se zukte
    ##   .i `Alt` cu zvati ro samtci pe lo skami
    ##   .i ki'u bo no batke cu pilno `⌘` .a `⌥`
    ##   .i lo samtci poi jarco lo papri cu pilno `Alt+B` .e `Alt+D` .e `Alt+F`
    ##   .i se ki'u bo le batke pe lo linji cu du `Alt+R`
  KINDS*: array[Group, array[Language, string]] = [
    ["predicate word", "selbri"],
    ["sumti word", "sumti"],
    ["number word", "namcu"],
    ["tag", "tcita"],
    ["link word", "jorne"],
    ["free word", "zifre"],
    ["structure word", "morna"],
    ["refused word", "srera"],
  ]
    ## le cmene be ro girzu be lo valsi ta'i re bangu
    ##   .i lo jbocme cu du le cmene pe lo skari pe le papri
  PLAINS*: array[Category, array[Language, string]] = [
    ["sentence", "bridi"],
    ["predicate", "romoi"],
    ["argument", "sumti"],
    ["relation", "selbri"],
    ["compound relation", "tanru"],
    ["compound part", "tanru pagbu"],
    ["relative clause", "poi"],
    ["abstraction", "nu"],
    ["link", "be"],
    ["tagged argument", "tcita sumti"],
    ["tag", "tcita"],
    ["number", "namcu"],
    ["free part", "zifre"],
  ]
    ## le sampu cmene be ro klesi be lo linji ta'i re bangu ne'i le tanxe be le tricu
    ##   .i lo jbocme cu du le cmene pe le ctuca to `lessons.nim` toi
  CONVERSIONS = ["", "se ", "te ", "ve ", "xe "]
    ## le cmavo be `SE` poi galfi ro stuzi le pamoi stuzi to `CLL 9.4` toi
  DIGITS = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"]
    ## le cmavo be `PA` pe ro lerfu pe `0` bi'o `9`



#[ ni'o ni'o ni'o lo cmene be lo stuzi ]#

func isBridiPlace*(basis: Basis): bool =
  ## jdice lo du'u pa sumti cu zvati le stuzi ne'i le bridi pe vo'a
  ##   .i lo sumti pe `Basis.Description` .a `Basis.Clause` cu zvati no stuzi pe le bridi
  basis in {Basis.Order, Basis.Tag, Basis.Linked}


func isBridiPlace*(basis: int): bool =
  ## jdice lo du'u pa sumti cu zvati le stuzi ne'i le bridi ja'i le namcu pe `Basis`
  basis in 0 .. ord(Basis.high) and Basis(basis).isBridiPlace


func described*(spoken: string, place: int): Option[string] =
  ## lo jbocme be pa stuzi be pa brivla
  ##   .i `place` cu stuzi le brivla po'u `spoken`
  ##   .i dunda no da va'o lo nu ga le stuzi cu zmadu li 5 gi le brivla cu kunti
  if place notin 1 .. CONVERSIONS.len or spoken.len == 0: return none(string)
  some("le " & CONVERSIONS[place - 1] & spoken)


func ordinal(number: int): string =
  ## lo cmavo be `MOI` poi porsi le namcu po'u `number`
  for digit in $number: result.add DIGITS[ord(digit) - ord('0')]
  result.add "moi"


func ofBrivla*(language: Language, place: int, spoken: string): string =
  ## le cmene be pa stuzi be pa brivla ne'i lo tanxe be le tricu mu'u lu x1 of barda li'u
  if language == Language.English: "x" & $place & " of " & spoken
  else: "le " & ordinal(place) & " stuzi be zo " & spoken


func labeled*(language: Language, place: int, spoken: string, name: Option[string]): string =
  ## le cmene be pa stuzi be lo brivla ne'i lo linji
  ##   .i le namcu cu du le stuzi be lo brivla to `Place.place` toi
  ##   .i ki'u bo le linji .e le liste pe le ctuca cu cusku pa namcu
  ##   .i lo glico cmene cu krasi `names.nim`
  ##   .i lo jbocme cu krasi `described`
  result = "x" & $place
  let word = if language == Language.English: name else: spoken.described(place)
  if word.isSome: result.add " " & word.get


func filled*(language: Language, position, place: int, unit, spoken: string,
    name: Option[string]): string =
  ## le selci'a poi cusku le stuzi poi pa sumti cu zvati ke'a
  ##   .i `unit` cu du le valsi pe le pagbu poi galfi le brivla mu'u lu se klama li'u
  if language == Language.English:
    result = "fills x" & $position & " of " & unit
    if unit != spoken: result.add ", x" & $place & " of " & spoken
    if name.isSome: result.add ", the " & name.get
  else:
    result = "le " & ordinal(position) & " stuzi be lu " & unit & " li'u"
    let word = spoken.described(place)
    if word.isSome: result.add " · " & word.get


func tagged*(language: Language, tag, sumti: string, position: int, unit: string,
    name: Option[string]): string =
  ## le selci'a poi cusku lo nu pa cmavo be `FA` cu punji pa sumti pa stuzi to `CLL 9.3` toi
  ##   .i `unit` cu du le valsi pe le pagbu poi galfi le brivla mu'u lu se klama li'u
  if language == Language.English:
    result = tag & " puts " & sumti & " in place " & $position & " of " & unit
    if name.isSome: result.add ": the " & name.get
    result.add "."
  else:
    result = "zo " & tag & " punji lu " & sumti & " li'u le " & ordinal(position) &
        " stuzi be lu " & unit & " li'u"


func statusLine*(language: Language, words, sentences, nodes, bars, refused: int,
    stop: Option[int]): string =
  ## le linji poi cusku le se tcidu
  ##   .i `stop` cu du le stuzi poi le gerna cu sisti bu'u ke'a
  if language == Language.English:
    result = $words & " words · " & $sentences & " bridi · " & $nodes & " nodes · " & $bars &
        " bars"
    if refused > 0: result = $refused & " words refused · " & result
    if stop.isSome: result = "grammar stops at letter " & $(stop.get + 1) & " · " & result
  else:
    result = $words & " valsi · " & $sentences & " bridi · " & $nodes & " jgena · " & $bars &
        " linji"
    if refused > 0: result = $refused & " valsi cu srera · " & result
    if stop.isSome:
      result = "le gerna cu sisti bu'u le " & $(stop.get + 1) & "moi lerfu · " & result


func summaryLine*(language: Language, sentences, problems: int): string =
  ## le linji poi cusku le klani be lo jufra .e lo srera ne'i le sarji
  ##   .i lo glico cu pilno lo pa namcu .a lo so'i namcu ja'i le klani
  if language == Language.English:
    result = $sentences & (if sentences == 1: " sentence · " else: " sentences · ")
    result.add(if problems == 0: "no problems" elif problems == 1: "1 problem"
        else: $problems & " problems")
  else:
    result = $sentences & " jufra · " & (if problems == 0: "no srera" else: $problems & " srera")


func isShortcut*(action: Action, code: string, is_alt, is_control, is_meta: bool): bool =
  ## jdice lo du'u pa nu danre cu batke le se zukte
  ##   .i lo nu danre poi nitcu `Ctrl` .a `Meta` cu batke no se zukte
  let shortcut = SHORTCUTS[action]
  code == shortcut.code and is_alt == shortcut.is_alt and not is_control and not is_meta


func ariaKeys*(action: Action): string =
  ## le batke be `action` ta'i le javni pe `aria-keyshortcuts` mu'u `Alt+ArrowUp`
  ##   .i le javni cu cpedu le cmene pe `KeyboardEvent.key` gi'e na cpedu lo sinxa po'u `↑`
  let
    shortcut = SHORTCUTS[action]
    key = if shortcut.code.startsWith("Key"): shortcut.code[3 .. ^1] else: shortcut.code
  if shortcut.is_alt: "Alt+" & key else: key


func toLanguage*(text: string): Language =
  ## le bangu poi lo cmene be ke'a cu du `text`
  ##   .i lo glico cu se cuxna va'o lo nu `text` cu cmene no bangu
  if text.toLowerAscii == "jbo": Language.Lojban else: Language.English
