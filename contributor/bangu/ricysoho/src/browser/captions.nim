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
##   |-------------|-------------------------------------------------------------------------------|
##
## ni'o pa fancu cu ciska ro se cusku poi vasru pa namcu to `XIII.3` toi
##   .i lo lojbo cu ciska ta'i le tarmi po'u `cmene: namcu`
##   .i ki'u bo le tarmi cu mapti ro namcu
##
## ni'o no te fanva pu cipra le lojbo to `XIII.10` toi
##   .i le genturfa'i cu tcidu ro le lojbo ne'i lo cipra

{.experimental: "strictFuncs".}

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
  Tree  ## le cmene be le stuzi be le tricu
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
  Message.Tree: ["Tree of the text", "tricu"],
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
