## lo cmene .e lo batke .e lo cmene be lo stuzi vu'o pe le papri pe lo nu ciska to `#1172` toi
##   .i le papri cu ciska ro cmene ta'i lo glico .a la lojban. ja'i `D2 c`
##   .i le batke be ro se zukte cu zvati `settings.nim` ja'i `D5`
##
##   |-------------------|------------------------------------------------------------------------|
##   | lo cmene          | lo smuni                                                               |
##   |-------------------|------------------------------------------------------------------------|
##   | `Language`        | le bangu pe le cmene pe le papri                                       |
##   | `Caption`         | pa cmene pe le papri                                                   |
##   | `Action`          | pa se cuxna be le prenu .a pa se zukte be le papri                     |
##   | `CAPTIONS`        | ro cmene ta'i re bangu                                                 |
##   | `KINDS`           | le cmene be ro girzu be lo valsi ta'i re bangu                         |
##   | `selbri`          | le valsi be le selbri poi lo cmavo be `SE` cu galfi pa brivla          |
##   | `ofSelbri`        | le cmene be pa stuzi be pa selbri ne'i lo tanxe be le tricu            |
##   | `described`       | lo jbocme be pa stuzi ja'i `CLL 9.4`                                   |
##   | `labeled`         | le cmene be pa stuzi ne'i lo linji                                     |
##   | `filled`          | le selci'a poi cusku le stuzi poi pa sumti cu zvati ke'a               |
##   | `tagged`          | le selci'a poi cusku lo nu pa cmavo be `FA` cu punji pa sumti pa stuzi |
##   | `statusLine`      | le linji poi cusku le se tcidu                                         |
##   | `isProblem`       | jdice lo du'u pa valsi poi to'e curmi cu srera                         |
##   | `summaryLine`     | le linji poi cusku le klani be lo jufra .e lo srera ne'i le sarji      |
##   | `problemsLine`    | le klani be lo srera ne'i le sarji                                     |
##   | `openLine`        | le klani be lo jufra poi na mulno ne'i le sarji                        |
##   | `problemTitle`    | le cmene be le karda be pa srera                                       |
##   | `removeLabel`     | le cmene be le batke poi vimcu le valsi poi srera                      |
##   | `plain`           | le sampu cmene be pa javni pe `CLL 21.1`                               |
##   | `examples`        | lo mupli be lo valsi poi le gerna cu ka'e tcidu ke'a                   |
##   | `waitedLine`      | le selci'a poi cusku le se denpa be le gerna                           |
##   | `unfinishedLine`  | le selci'a poi cusku pa jufra poi na mulno                             |
##   | `rawLine`         | le selci'a pe le gerna poi cusku pa srera                              |
##   | `asPlace`         | le stuzi poi pa sumti cu zvati ke'a ne'i le liste be lo se zukte       |
##   | `foundLine`       | le linji poi cusku pa valsi ne'i le se ciska                           |
##   | `treeTitle`       | le cmene be le tricu be pa ju'agri                                     |
##   | `interlinear`     | lo valsi .e lo glico valsi be ri ta'i re linji ro jufra                |
##   | `Mood`            | le klesi be pa jufra mu'u `claim`                                      |
##   | `glossFirst`      | le pamoi smuni be pa glico selci'a                                     |
##   | `arity`           | le klani be lo stuzi be pa selbri poi le linji cu jarco ke'a           |
##   | `dots`            | le sinxa be ro stuzi be pa selbri mu'u `●●○`                           |
##   | `placesSpelled`   | ro stuzi be pa selbri mu'u `● x1 seer ○ x2 seen thing`                 |
##   | `tense`           | le glico cmene be le temci pe zo pu .a zo ca .a zo ba                  |
##   | `placeModal`      | le brivla .e le stuzi poi pa sumti be pa cmavo be `BAI` cu zvati ke'a  |
##   | `conversion`      | le stuzi poi pa cmavo be `SE` cu galfi ke'a                            |
##   | `nounAbstraction` | le glico cmene be le klesi be pa se tadji mu'u `event`                 |
##   | `mood`            | le klesi be pa jufra ja'i le glico selci'a be ro valsi be ri           |
##   | `partsLujvo`      | ro valsi poi ro rafsi be pa lujvo cu sinxa ke'a                        |
##   | `unitsByByte`     | le stuzi pe `UTF-16` pe ro stuzi pe `UTF-8` ne'i pa selci'a            |
##   | `toParagraphs`    | le stuzi be ro ju'agri be pa selci'a                                   |
##   | `joinOpen`        | pa selci'a poi pa nenri selci'a cu zvati pa ju'agri po'o ne'i ke'a     |
##   |-------------------|------------------------------------------------------------------------|
##
## ni'o lo jbocme be pa stuzi cu du lo sumti poi le stuzi cu pamoi ne'i ke'a
##   .i mu'u zo klama .e le remoi stuzi cu jbocme lu le se klama li'u to `CLL 9.4` toi
##   .i lo glico cmene be pa stuzi cu krasi `names.nim`
##   .i lo stuzi poi zmadu li 5 cu ponse no jbocme ki'u lo nu no cmavo be `SE` cu galfi ke'a

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils]
from std/unicode import `$`, `==`, Rune, runeAt, runeLen, toRunes

import ricysoho/[layers, places, selmaho, tanru, terms]
from ricysoho/dictionary import `$`, wordRafsi, wordsStem
from ricysoho/lujvo import splitLujvo
from ricysoho/names import namePlace, namesPlaces
from ricysoho/samples import SAMPLES

export terms.Language


type  # lo klesi pe lo cmene .e lo batke
  Caption* {.pure.} = enum  ## pa cmene pe le papri
    Heading
      ## le cmene poi le papri cu jarco ke'a bu'u le gapru be vo'a
      ##   .i ri cfari le cmene be le selgu'a
      ##   .i ki'u bo le papri pe le sorcu cu jarco le cmene be ro selgu'a to `#2008` toi
      ##   .i ku'i le samtci poi kalri le papri cu jarco le mulno pluta to `<title>` toi
    Menu  ## le batke poi kalri le liste be lo se zukte
    Text  ## le cmene be le stuzi be lo nu ciska
    Typed  ## le cmene be le tanxe poi le prenu cu ciska ne'i ke'a
    Blank  ## le selci'a poi le kunti tanxe cu jarco ke'a
    Unfinished  ## le cmene poi lidne `unfinishedLine`
    Samples  ## le cmene be lo mupli
    Texts  ## le cmene be ro se ciska be le prenu
    Show  ## le cmene be lo batke poi jarco lo pagbu be le pixra
    Meaning  ## cmene le batke poi jarco lo smuni be ro linji
    Role  ## cmene le batke poi jarco le klesi be ro linji
    LabelsBar  ## cmene le re batke poi cuxna lo smuni .a lo klesi
    Lines  ## cmene le re batke poi cuxna le stuzi be le se ciska va'o lo nu le mlana cu kalri
    Wraps  ## cmene le batke poi rinka lo nu le se ciska cu se katna bu'u le mlana
    Behind  ## cmene le batke poi rinka lo nu le se ciska cu cnita le mlana
    Letters  ## cmene le re batke poi cuxna le lerfu be le se ciska to `#2342` toi
    Latin  ## cmene le batke poi jarco lo latmo lerfu
    Zbalermorna  ## cmene le batke poi jarco lo lerfu pe `zbalermorna`
    Font  ## cmene ro batke poi cuxna le lertai be lo lerfu pe la zbalermorna to `#2342D1` toi
    Balvi  ## cmene le batke poi cuxna le lertai po'u la'o gy. Balvi .gy.
    Crisa  ## cmene le batke poi cuxna le lertai po'u la'o gy. Crisa .gy.
    Manri  ## cmene le batke poi cuxna le lertai po'u la'o gy. Manri .gy.
    Dunda  ## cmene le batke poi cuxna le lertai po'u la'o gy. Dunda .gy.
    Drakono  ## cmene le batke poi cuxna le lertai po'u la'o gy. Drakono .gy.
    Spelling  ## le batke poi jarco lo latmo lerfu bu'u le gapru be lo lerfu pe la zbalermorna
    Bars  ## le batke poi jarco lo linji
    Quotes  ## le batke poi jarco lo linji ne'a le zunle be lo clani se sitna to `#2311D1` toi
    Glosses  ## le batke poi jarco lo glico valsi be ro valsi
    Classes  ## le batke poi jarco lo selma'o
    Colours  ## le batke poi jarco lo skari be lo valsi .e lo linji to `#2368` toi
    Labels  ## le batke poi cuxna le bangu pe lo cmene
    Start  ## le selci'a pe le ctuca pu lo nu le prenu cu cuxna da
    StartKey  ## cusku le batke poi rinka le mintu
    Here  ## le cmene be le liste be ro stuzi be pa brivla
    NotSaid  ## le selci'a pe pa stuzi poi no sumti cu zvati ke'a
    Parts  ## le cmene be le liste be ro pagbu be pa linji
    In  ## le valsi poi lidne ro linji poi vasru le se cuxna
    None  ## le selci'a va'o lo nu le liste cu vasru no smuni be pa valsi
    Wider  ## le batke poi cuxna le barda pagbu
    Narrower  ## le batke poi cuxna le cmalu pagbu
    Earlier  ## cmene le batke poi cuxna le pagbu poi prula'i le se cuxna
    Later  ## cmene le batke poi cuxna le pagbu poi bavla'i le se cuxna
    Close  ## le batke poi ganlo le ctuca
    Lesson  ## le cmene be le stuzi be le ctuca
    Entry  ## le cmene be le smuni pe le liste
    HintParts  ## cusku le batke pe le barda pagbu
    Structure  ## le batke poi jarco le tricu
    View  ## le cmene be ro batke poi cuxna le tarmi be le tricu
    Path  ## le cmene be le pluta be le pagbu pe le korbi
    Boxes  ## le cmene be le tanxe be le tricu
    Tree  ## le cmene be le pixra be le tricu to `draw.nim` toi
    Nif  ## le cmene be le selci'a be fi `NIF`
    StructureHint  ## le selci'a poi skicu le tricu
    Sentence  ## le cmene be pa jufra ne'i le pluta be le tricu
    NextProblem  ## le batke poi cuxna le bavla'i srera
    Waited  ## le cmene be le se denpa be le gerna ne'i le karda be pa srera
    ShowStructure  ## le batke poi jarco le srera ne'i le tricu
    Palette  ## le cmene be le liste be lo se zukte
    Search  ## le cmene be le stuzi be lo nu sisku
    WordGroup  ## le cmene be le girzu be lo valsi poi se sisku
    ShowMeaning  ## cmene le se zukte poi cuxna lo smuni .a lo klesi be ro linji
    ShowLetters  ## cmene le se zukte poi cuxna le lerfu be le se ciska
    ShowFont  ## cmene le se zukte poi cuxna le lertai be lo lerfu pe la zbalermorna
    ShowSpelling  ## le se zukte poi jarco ja mipri lo latmo lerfu bu'u le gapru
    ShowBars  ## le se zukte poi jarco ja mipri lo linji
    ShowQuotes  ## le se zukte poi jarco ja mipri lo linji ne'a le zunle be lo clani se sitna
    ShowGlosses  ## le se zukte poi jarco ja mipri lo glico valsi
    ShowClasses  ## le se zukte poi jarco ja mipri lo selma'o
    ShowColours  ## le se zukte poi jarco ja mipri lo skari
    ShowSentence  ## le se zukte poi jarco ja mipri le tricu
    NewText  ## le se zukte poi kunti le tanxe
    OnlyNew  ## le se zukte poi jarco lo glico valsi be lo valsi poi le prenu na pu kalri po'o
    Explain  ## le se zukte poi ctuca le jufra
    GoNext  ## le se zukte poi cuxna le bavla'i srera
    CopyGloss  ## le se zukte poi fukpi lo valsi .e lo glico valsi
    CopyNif  ## le se zukte poi fukpi le selci'a be fi `NIF`
    On  ## le cmene be pa batke poi jarco
    Off  ## le cmene be pa batke poi mipri
    OpenCard  ## le se zukte pe le linji be pa valsi
    GoTo  ## le se zukte pe pa linji be pa stuzi ne'i le se ciska
    Opens  ## cusku le batke poi kalri le liste be lo se zukte
    Walks  ## cusku le batke poi cuxna ne'i le liste
    Slash  ## cusku le batke poi ciska le lerfu po'u `/`
    Paragraphs  ## cusku le batke poi muvdu le korbi pa ju'agri
    Keeps  ## cusku le batke poi ralte le se ciska
    About  ## le cmene be ro batke .e ro skari .e ro krasi
    SettingsText  ## le cmene be le selci'a poi vasru ro se cuxna .e ro batke to `settings.nim` toi
    SettingsHint  ## ctuca lo nu pilno le selci'a poi vasru ro se cuxna
    SettingsFirst  ## le batke poi xruti ro pamoi se cuxna
    SettingsBefore  ## le batke poi xruti le selci'a poi le pamoi se cuxna pu basti ke'a
    SettingsCopy  ## le batke poi fukpi le selci'a be ro se cuxna
    SettingsSave  ## le batke poi dunda le selci'a ta'i pa datnyvei
    SettingsOpen  ## le batke poi cpacu pa datnyvei be lo se cuxna
    CopySettings  ## le se zukte poi fukpi le selci'a be ro se cuxna
    SaveSettings  ## le se zukte poi dunda ro se cuxna ta'i pa datnyvei
    OpenSettings  ## le se zukte poi cpacu ro se cuxna fi pa datnyvei
    SettingsForeign  ## le selci'a poi cusku lo nu pa datnyvei cu vasru no se cuxna
    Saved  ## le selci'a poi cusku lo nu le samtci cu ponse le datnyvei
    Unsaved  ## le selci'a poi cusku lo nu no datnyvei cu se dunda
    Repository  ## le selci'a be le linji poi klama le papri pe le sorcu to `#2008` toi
    Copied  ## le selci'a poi cusku lo nu fukpi
    Uncopied  ## le selci'a poi cusku lo nu le samtci cu to'e curmi lo nu fukpi
    Kept  ## le selci'a poi cusku lo nu le samtci cu ralte le se ciska
    Given  ## le selci'a poi cusku lo nu le mupli cu stali le liste
    Unkept  ## le selci'a poi cusku lo nu le samtci na ralte le se ciska
    Hollow  ## le selci'a poi cusku lo nu le se ciska cu kunti gi'e na se ralte
    Addressee
      ## le cmene be le linji be pa sumti poi lidne pa valsi be `COI` .a `DOI`
      ##   .i le sumti cu cmene le se tavla to `CLL 6.64` .e `CLL 6.69` toi
    ShowFrames  ## le se zukte poi jarco ja mipri le liste be lo temci be lo pixra to `#1489` toi
    FramesLogarithm  ## le batke poi jarco le liste ta'i le dugri be le klani
    FramesUnder  ## le cmene be le dizlo pe le liste be lo temci be lo pixra
    OneInHundred  ## le cmene be le temci poi pa lo 100 pixra cu dunli ja zmadu ke'a
    FramesCounted  ## le cmene be le klani be lo pixra poi le liste cu ralte ke'a
    FramesEvery  ## le cmene be le gunka be ro pixra
    FramesOver  ## le cmene be le gunka be ro pixra poi zmadu le temci pe `RATE_LEAST`
    FramesSlowest  ## le cmene be le gunka be le traji masno pixra
    TasksWork  ## le cmene be le klesi be lo nu gunka pe pa linji be le liste
    TasksCalls  ## le cmene be le klani be lo nu gunka
    TasksMost  ## le cmene be le traji clani nu gunka
    MadeFrame  ## le cmene be le mijyzmi be lo se zbasu be pa pixra to `#1489D12 a` toi
    MadeMost  ## le cmene be le traji klani be ro klesi be lo nu gunka ca pa pixra
    CountCopies  ## le cmene be le klani be lo nu fukpi to `Count` toi
    CountObjects  ## le cmene be le klani be lo dacti poi pa nu fukpi cu zbasu ke'a
    CountElements  ## le cmene be le klani be lo dacti be le papri
    WorkTyping  ## le cmene be lo nu ciska to `Work` toi
    WorkPointing  ## le cmene be lo nu pilno le pevycpu ne'i le selci'a
    WorkScrolling  ## le cmene be lo nu muvdu le papri
    WorkControls  ## le cmene be lo nu pilno lo batke
    WorkReading  ## le cmene be lo nu jmina lo se spuda be le gunka
    WorkDrawing  ## le cmene be lo nu pixra lo pagbu
    WorkLoading  ## le cmene be lo nu pixra ja vimcu lo pagbu poi jibni le se viska
    WorkProfiling  ## le cmene be lo nu pixra le liste be lo temci
    WorkBrowser  ## le cmene be lo nu le skami cu ganra gi'e pixra
    WorkUntimed  ## le cmene be le temci poi na se ralte

  Action* {.pure.} = enum
    ## pa se cuxna be le prenu .a pa se zukte be le papri to `D5` .e `#1935` toi
    ##   .i ro cmene cu du pa valsi ne'i le vreji to `settings.nim` toi
    ##   .i le pamoi girzu cu vasru ro se cuxna
    Names = "names"  ## cuxna lo smuni .a lo klesi be ro linji
    Bars = "bars"  ## jarco ja mipri lo linji
    Quotes = "quotations"
      ## jarco ja mipri lo linji ne'a le zunle be lo clani se sitna to `#2311D1` toi
    Glosses = "glosses"  ## jarco ja mipri lo glico valsi
    Classes = "classes"  ## jarco ja mipri lo selma'o
    Colours = "colours"  ## jarco ja mipri lo skari be lo valsi .e lo linji to `#2368` toi
    Spelling = "spelling"
      ## jarco ja mipri lo latmo lerfu bu'u le gapru be lo lerfu pe la zbalermorna to `#2398` toi
    Structure = "structure"  ## jarco ja mipri le tricu
    Lines = "lines"  ## cuxna le stuzi be le se ciska ne'a le mlana to `#1920` toi
    Letters = "letters"  ## cuxna le lerfu be le se ciska to `#2342` toi
    Font = "font"  ## cuxna le lertai be lo lerfu pe la zbalermorna to `#2342D1` toi
    Speech = "language"  ## cuxna le bangu be ro cmene
    View = "view"  ## cuxna le tarmi be le tricu
    Fresh = "fresh"
      ## jarco ja mipri le glico valsi be lo valsi poi le prenu pu kalri le karda be ke'a
    Times = "times"  ## jarco ja mipri le liste be lo temci be lo pixra to `#1489` toi
    Scale = "log"  ## jdice lo du'u le liste be lo temci cu pilno le dugri
    New = "new"  ## cfari pa kunti selci'a
    Explain = "explain"  ## ctuca le jufra
    Next = "next"  ## cuxna le bavla'i srera
    CopyGloss = "copygloss"  ## fukpi lo valsi .e lo glico valsi
    CopyNif = "copynif"  ## fukpi le selci'a be fi `NIF`
    Keep = "keep"  ## ralte le se ciska gi'e cusku ri
    Wider = "wider"  ## cuxna le barda pagbu
    Narrower = "narrower"  ## cuxna le cmalu pagbu
    Earlier = "earlier"  ## cuxna le pagbu poi prula'i le se cuxna
    Later = "later"  ## cuxna le pagbu poi bavla'i le se cuxna
    Settings = "settings"  ## kalri le stuzi be le vreji be ro se cuxna
    CopySettings = "copysettings"  ## fukpi le vreji
    SaveSettings = "savesettings"  ## dunda le vreji ta'i pa datnyvei
    OpenSettings = "opensettings"  ## cpacu le vreji fi pa datnyvei
    FirstSettings = "firstsettings"  ## xruti ro pamoi se cuxna
    OwnSettings = "ownsettings"  ## xruti le vreji poi se basti
    Menu = "menu"  ## kalri ja ganlo le liste be lo se zukte to le vomoi pixra toi
    Close = "close"  ## ganlo le ctuca .a le liste be lo se zukte

  Mood* {.pure.} = enum  ## le klesi be pa jufra poi le linji be ri cu jarco ke'a to `#1256` toi
    Claim = "claim"  ## pa jufra poi xusra
    Question = "question"  ## pa jufra poi preti
    Command = "command"  ## pa jufra poi minde

  Cell* = tuple[left, top: float]  ## le stuzi be pa dacti be le liste ne'i le se viska


const  # ro cmene .e ro batke
  TOLERANCE_CELL = 12.0
    ## le traji barda nu frica fi lo gapru be re dacti pe pa linji to `px` toi
    ##   .i ri mleca le xadba be le ni re linji be lo batke cu darno po'u `38 px`
  CAPTIONS*: array[Caption, array[Language, string]] = [
    ["rictaigau: Lojban editor", "rictaigau ciska bau la .lojban."],
    ["Menu", "cuxna"],
    ["Text", "le se ciska"],
    ["Lojban text", "lo jboselci'a"],
    ["Type Lojban, or open the menu for a sample.",
      "ko ciska lo jboselci'a gi'a kalri le liste be lo mupli"],
    ["unfinished", "na mulno"],
    ["Samples", "mupli"],
    ["Your texts", "lo se ciska be do"],
    ["Show", "viska"],
    ["Meaning", "smuni"],
    ["Role", "klesi"],
    ["Bar labels", "lo cmene be lo linji"],
    ["Text beside the card", "le selci'a ne'a le karda"],
    ["Wraps", "jarco le mulno"],
    ["Runs on behind", "cnita le karda"],
    ["Letters", "lerfu"],
    ["Latin", "latmo"],
    ["Zbalermorna", "zbalermorna"],
    ["Font of zbalermorna", "le lertai be la zbalermorna"],
    ["Balvi", "balvi"],
    ["Crisa", "crisa"],
    ["Manri", "manri"],
    ["Dunda", "dunda"],
    ["Drakono", "drakono"],
    ["Latin above zbalermorna", "lo latmo bu'u le gapru be la zbalermorna"],
    ["Bars", "linji"],
    ["Quotations", "se sitna"],
    ["Glosses", "glico valsi"],
    ["Classes", "selma'o"],
    ["Colours", "skari"],
    ["Language", "bangu"],
    ["Click a word or a bar to see what it means here.", "ko cuxna pa valsi .a pa linji"],
    ["does it for the word at the cursor", "cuxna le valsi pe le korbi"],
    ["Here, in this sentence", "ne'i le vi bridi"],
    ["not said", "na se cusku"],
    ["Made of", "pagbu"],
    ["in", "ne'i"],
    ["The lists hold no meaning for this word.", "no liste cu vasru lo smuni be le vi valsi"],
    ["Wider part", "barda pagbu"],
    ["Narrower part", "cmalu pagbu"],
    ["Earlier part", "prula'i pagbu"],
    ["Later part", "bavla'i pagbu"],
    ["Close", "ganlo"],
    ["Lesson", "le ctuca"],
    ["Dictionary entry", "le smuni pe le liste"],
    ["Word at cursor, then wider part", "le valsi pe le korbi .e ba bo le barda pagbu"],
    ["Structure", "tricu"],
    ["View", "le tarmi be le tricu"],
    ["Path to the part under the cursor", "le pluta be le pagbu pe le korbi"],
    ["Boxes", "tanxe"],
    ["Tree", "pixra be le tricu"],
    ["NIF", "le selci'a be fi la .nif."],
    ["Point at a box to mark its words in the text, and move the cursor in the text to mark its " &
      "box. Each box gives its plain name first and its rule of CLL 21.1 after it.",
      "ko pencu pa tanxe .i ro valsi pe le tanxe cu carmi .i ko gasnu lo nu le korbi cu muvdu " &
      ".i le tanxe pe le valsi cu carmi .i ro tanxe cu ponse le sampu cmene .e ba bo le gerna " &
      "javni pe la'o gy. CLL 21.1 .gy."],
    ["sentence", "jufra"],
    ["Next problem", "le bavla'i srera"],
    ["The parser waited for", "le gerna cu denpa"],
    ["Show in structure", "jarco fi le tricu"],
    ["Command palette", "le liste be lo se zukte"],
    ["Search words and commands", "sisku lo valsi .e lo se zukte"],
    ["Word", "valsi"],
    ["Meaning or role on each bar", "lo smuni .a lo klesi be ro linji"],
    ["Letters of the text", "le lerfu be le se ciska"],
    ["Font of the text in zbalermorna", "le lertai be le se ciska va'o lo nu pilno la zbalermorna"],
    ["Latin letters above each character of zbalermorna",
      "lo latmo lerfu bu'u le gapru be ro lerfu pe la zbalermorna"],
    ["Bars under each phrase", "lo linji ni'a ro pagbu"],
    ["Lines beside each long quotation", "lo linji ne'a ro clani se sitna"],
    ["Glosses under each word", "lo glico valsi ni'a ro valsi"],
    ["Word classes", "lo selma'o be ro valsi"],
    ["Colours of words and bars", "lo skari be lo valsi .e lo linji"],
    ["Structure of this sentence", "le tricu be le vi jufra"],
    ["New text", "cnino selci'a"],
    ["Gloss only the words I have not opened",
      "lo glico valsi be lo valsi poi mi na pu kalri le karda be ke'a"],
    ["Explain this sentence", "skicu le vi jufra"],
    ["Go to next problem", "klama le bavla'i srera"],
    ["Copy as interlinear gloss", "fukpi ta'i lo glico valsi"],
    ["Copy as NIF", "fukpi ta'i la .nif."],
    ["on", "jarco"],
    ["off", "mipri"],
    ["open card", "kalri le karda"],
    ["go to", "klama"],
    ["This menu", "le vi liste"],
    ["Move in this menu, and choose", "muvdu ne'i le vi liste gi'e cuxna"],
    ["Type the sign itself", "ciska le lerfu"],
    ["Paragraph before or after", "le prula'i .a le bavla'i ju'agri"],
    ["Keep this text", "ralte le se ciska"],
    ["Keys, colours and sources", "lo batke .e lo skari .e lo krasi"],
    ["Settings and keys as text", "ro se cuxna .e ro batke ta'i lo selci'a"],
    ["Each line holds one setting or one key. Change a line, and the page follows at once.",
      "pa linji cu vasru pa se cuxna .a pa batke .i ko galfi pa linji .i le papri cu jersi ca ti"],
    ["Go back to the first settings", "xruti ro pamoi se cuxna"],
    ["Bring back my settings", "xruti ro se cuxna be mi"],
    ["Copy this text", "fukpi le selci'a"],
    ["Save as a file", "dunda pa datnyvei"],
    ["Open a file", "cpacu pa datnyvei"],
    ["Copy the text of the settings", "fukpi le selci'a be ro se cuxna"],
    ["Save the settings as a file", "dunda ro se cuxna ta'i pa datnyvei"],
    ["Open a file of settings", "cpacu ro se cuxna fi pa datnyvei"],
    ["That file holds no settings of this page", "le datnyvei cu vasru no se cuxna be le vi papri"],
    ["The browser has the file", "le samtci cu ponse le datnyvei"],
    ["The file was not saved", "no datnyvei cu se dunda"],
    ["Delegations, the page of the repository, which its owner alone can open",
        "la .delegations. noi papri le sorcu gi'e kalri fi le ponse po'o"],
    ["Copied", "se fukpi"],
    ["The browser refused the copy", "le samtci na curmi lo nu fukpi"],
    ["Kept in this browser", "le samtci cu ralte le se ciska"],
    ["The menu keeps each sample", "le liste cu ralte ro mupli"],
    ["This browser keeps no text", "le samtci na ralte le se ciska"],
    ["Nothing to keep yet", "le se ciska cu kunti"],
    ["addressee", "le se tavla"],
    ["Frame times", "lo temci be lo pixra"],
    ["log", "dugri"],
    ["frames under", "lo pixra poi cmalu"],
    ["1 in 100", "pa fi'u panono"],
    ["frames", "pixra"],
    ["every frame", "ro pixra"],
    ["over", "zmadu"],
    ["slowest", "le traji masno"],
    ["work", "gunka"],
    ["calls", "klani"],
    ["longest", "traji clani"],
    ["mean frame", "mijyzmi pixra"],
    ["most in any frame, by work", "traji klani be ro gunka ca ro pixra"],
    ["copies", "nu fukpi"],
    ["copied objects", "fukpi dacti"],
    ["elements", "papri dacti"],
    ["typing", "nu ciska"],
    ["pointing", "nu pevycpu"],
    ["scrolling", "nu muvdu"],
    ["controls", "nu batke"],
    ["reading", "nu tcidu"],
    ["drawing", "nu pixra"],
    ["loading", "nu jbini pixra"],
    ["profiling", "nu ralte"],
    ["style, layout, paint", "nu skami pixra"],
    ["untimed", "na se ralte"],
  ]
    ## ro cmene pe le papri ta'i lo glico .e la lojban.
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
  EXAMPLES_MOST = 5
    ## lo klani be lo cmavo poi `examples` cu ciska ke'a
    ##   .i le fanmo cu cusku lo du'u lo drata cu zasti
    ##   .i na se merli
  LINE_DEEP* = "du'e gensu'a"
    ## le krinu pe pa srera poi no valsi cu ka'e cikre ke'a ne'i le linji pe le gerna to `Depth` pe
    ##     `RefusalText` toi
  FOUND_MOST* = 5
    ## lo klani be lo stuzi be pa valsi ne'i le se ciska poi le liste cu jarco ke'a
    ##   .i ti na se merli gi'e se smadi
    ##   .i ti jo'u `WORDS_FOUND_MOST` cu clani `766 px` ca lo nu sisku `klama` bu'u pa barda canko
    ##   .i ri clani `868 px` bu'u pa fonxa poi ganra `390 px`
    ##   .i se ki'u bo le liste cu muvdu va'o lo canko poi clani `800 px`
  WORDS_FOUND_MOST* = 8
    ## lo traji klani be lo valsi pe le liste poi le se sisku cu facki ke'a to `FOUND_MOST` toi
  PAUSE_OPEN* = 1500
    ## lo ni le papri cu denpa ta'i lo milsnidu pu lo nu jarco pa jufra poi na mulno
    ##   .i le cimoi pixra pe le pixra be le papri cu cusku lo milsnidu be li 1500
  REVEAL_TOP* = 72.0
    ## lo ni le valsi cu dizlo le gapru be le papri ba lo nu le papri cu muvdu to `px` toi
    ##   .i ro le ci namcu pe `REVEAL` cu krasi `reveal()` pe `Main.dc.html` pe le pixra be le papri
  REVEAL_TOP_LEAST* = 64.0
    ## lo traji cmalu ni pa valsi poi na muvdu cu dizlo le gapru to `px` toi
  REVEAL_GAP_FOOT* = 16.0
    ## lo traji cmalu ni pa valsi poi na muvdu cu gapru le dizlo be le se viska to `px` toi
  CONVERSIONS = ["", "se ", "te ", "ve ", "xe "]
    ## le cmavo be `SE` poi galfi ro stuzi le pamoi stuzi to `CLL 9.4` toi
  DIGITS = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"]
    ## le cmavo be `PA` pe ro lerfu pe `0` bi'o `9`
  DOT_FILLED* = "●"  ## le sinxa be pa stuzi poi pa sumti cu zvati ke'a to `D1 b` pe `#1256` toi
  DOT_UNSAID* = "○"  ## le sinxa be pa stuzi poi no sumti cu zvati ke'a to `D1 b` pe `#1256` toi
  MARK_REPEAT* = "′"
    ## le sinxa be pa selbri poi le valsi be ke'a cu ralju pa pu selbri pe le tricu mu'u `c′1`
    ##     to `#1303D7 a` toi
  MARK_KIND* = " › "
    ## le sinxa poi fendi le klesi be pa jufra .e le selbri to `#1256` toi
    ##   .i le sinxa po'u `·` cu simsa pa sinxa be pa stuzi
  MARK_PLACES* = MARK_KIND
    ## le sinxa poi fendi le selci'a .e le sinxa be ro stuzi mu'u `see › ●●○` to `#1256` toi
    ##   .i le jatna cu cuxna le sinxa pe `MARK_KIND` ji'a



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


func selbri*(spoken: string, conversions: openArray[int]): string =
  ## le valsi be le selbri poi lo cmavo be `SE` cu galfi le brivla `spoken` mu'u lu se klama li'u
  ##   .i ro cmavo be `SE` cu zvati ta'i le porsi be `conversions` to `CLL 9.4` toi
  ##   .i le brivla cu se ciska ta'i le tarmi poi le genturfa'i cu tcidu ke'a to `Word.spoken` toi
  ##   .i se ki'u bo lo barda lerfu .e lo cmavo be `UI` .a `SEI` .a `KE` cu na pagbu le selbri
  for conversion in conversions: result.add CONVERSIONS[conversion - 1]
  result.add spoken


func ordinal(number: int): string =
  ## lo cmavo be `MOI` poi porsi le namcu po'u `number`
  for digit in $number: result.add DIGITS[ord(digit) - ord('0')]
  result.add "moi"


func quotation(unit: string): string =
  ## le se sitna be le selbri poi le valsi be ke'a cu du le se dunda be `selbri`
  ##   .i pa valsi po'o cu se sitna fi zo zo
  ##   .i su'o re valsi cu se sitna fi zo lu
  if ' ' in unit: "lu " & unit & " li'u" else: "zo " & unit


func numbered*(letters: string, position: int): string =
  ## le namcu be pa stuzi be lo selbri mu'u `k2` to `Place.position` toi
  ##   .i lo cmavo be `SE` cu galfi le namcu to `D3 b` pe `#1186` toi
  ##   .i `letters` cu lerfu le selbri poi ponse le stuzi mu'u `k` pe zo klama
  letters & $position


func lettered*(frames: openArray[string]): seq[string] =
  ## le lerfu be ro selbri pe pa tricu mu'u `zv` pe zo zvati to `#1303` toi
  ##   .i ro selbri pe `frames` cu ponse le pamoi lerfu be le valsi poi ralju ke'a
  ##       to `#1303D5 a` toi
  ##   .i ku'i re selbri poi ponse pa lerfu cu jmina lo lerfu pa roi gi'e frica to `#1303D6 a` toi
  ##   .i pa selbri poi le valsi be ke'a cu ralju pa pu selbri cu jmina `MARK_REPEAT`
  ##       to `#1303D7 a` toi
  ##   .i pa valsi poi na selbri cu ponse no lerfu to `text_layers.lettersHead` .e `#1303D12 b` toi
  ##   .i lo kunti valsi cu ponse lo kunti lerfu
  func letters(word: seq[Rune], words: openArray[seq[Rune]]): string =
    ## le traji cmalu pamoi pagbu be `word` poi no drata valsi pe `words` cu cfari fi ke'a
    var width = 1
    for other in words:
      if other == word: continue
      var common = 0
      while common < min(word.len, other.len) and word[common] == other[common]: inc common
      width = max(width, common + 1)
    $word[0 ..< min(width, word.len)]

  let words_frames = frames.mapIt(it.toRunes).deduplicate
  for frame in frames:
    var label = letters(frame.toRunes, words_frames)
    while label in result: label.add MARK_REPEAT
    result.add label


func ofSelbri*(language: Language, letters: string, position: int, unit: string): string =
  ## le cmene be pa stuzi be pa selbri ne'i lo tanxe be le tricu mu'u `k1 of se klama`
  ##   .i `letters` cu lerfu le selbri to `numbered` toi
  ##   .i le namcu cu namcu le stuzi be le selbri poi lo cmavo be `SE` cu galfi ke'a
  ##       to `D4 b` pe `#1186` toi
  ##   .i `unit` cu du le se dunda be `selbri` mu'u lu se klama li'u
  if language == Language.English: numbered(letters, position) & " of " & unit
  else: "le " & ordinal(position) & " stuzi be " & quotation(unit)


func scrollAbove*(top, bottom, foot: float): Option[float] =
  ## le ni le papri cu muvdu lo nu pa valsi cu zvati lo gapru be `foot` po'u le dizlo be le se viska
  ##   .i ro le ci se pilno cu stuzi ne'i le papri to `px` toi
  ##   .i no da va'o lo nu le valsi cu zvati lo midju be `REVEAL_TOP_LEAST` .e `foot`
  ##   .i ji'a ro drata le valsi cu klama `REVEAL_TOP` to le mumoi pixra toi
  if top >= REVEAL_TOP_LEAST and bottom <= foot - REVEAL_GAP_FOOT: none(float)
  else: some(top - REVEAL_TOP)


func wordClass*(selmaho: string): string =
  ## le klesi be pa valsi ne'i le karda to le pamoi pixra toi
  ##   .i zo brivla .e zo cmene cu valsi gi'e se ciska ta'i lo cmalu lerfu
  ##   .i ro selma'o cu se ciska ta'i lo barda lerfu to `CLL 2.2` toi
  case selmaho
  of "BRIVLA": "brivla"
  of "CMENE": "cmene"
  else: selmaho


func partsLujvo*(word: string): seq[string] =
  ## dunda lo valsi poi ro rafsi be le lujvo po'u `word` cu sinxa ke'a ta'i le porsi to `#1415` toi
  ##   .i lo kunti liste va'o lo nu le valsi cu se fendi no porsi be lo rafsi .a su'o re porsi
  ##   .i no lujvo pe le jvoste cu se fendi su'o re porsi to `test_meanings.nim` toi
  ##   .i pa rafsi poi sinxa no valsi .a su'o re valsi cu sinxa vo'a mu'u `brod`
  ##   .i le pagbu cu se fendi ta'i le tarmi be lo rafsi to `CLL 4.5` .e `CLL 4.6` toi
  ##   .i le jvoste na krasi le pagbu
  ##   .i 26 lo 3049 lujvo pe le jvoste cu ponse lo pagbu poi le jvoste na ciska ke'a
  ##       to `COUNT_PARTS_LOJBAN` .e `COUNT_PARTS_SAME` pe `test_meanings.nim` toi
  let splits = splitLujvo(word)
  if splits.len != 1: return
  for piece in splits[0]:
    let
      short = wordRafsi(piece.rafsi)
      stems = wordsStem(piece.rafsi)
      whole = dictionary.word(piece.rafsi)
    result.add(if short.isSome: $short.get
        elif stems.len == 1: $stems[0]
        elif whole.isSome: $whole.get
        else: piece.rafsi)


func unitsByByte*(text: string): seq[int] =
  ## le stuzi pe `UTF-16` pe ro stuzi pe `UTF-8` ne'i le selci'a
  ##   .i le pamoi bivjetka pe pa lerfu cu jarco le klani be lo bivjetka pe le lerfu
  ##   .i pa lerfu be su'o vo bivjetka cu se tcidu ta'i `runeAt` po'o
  ##   .i `runeLenAt` na se pilno ki'u lo nu ke'a fukpi le selci'a ro roi ne'i `JavaScript`
  ##   .i pa lerfu poi le selci'a cu katna ke'a cu klani pa pagbu
  result = newSeq[int](text.len + 1)
  var (at, units) = (0, 0)
  while at < text.len:
    let
      lead = ord(text[at])
      size =
        if lead < 0x80: 1
        elif lead shr 5 == 0b110: 2
        elif lead shr 4 == 0b1110: 3
        elif lead shr 3 == 0b11110: 4
        elif lead shr 2 == 0b111110: 5
        elif lead shr 1 == 0b1111110: 6
        else: 1
      ending = min(at + size, text.len)
    for k in at..<ending: result[k] = units
    units += (if size < 4 or ending - at < size or int32(text.runeAt(at)) <= 0xFFFF: 1 else: 2)
    at = ending
  result[text.len] = units


func toParagraphs*(text: string): seq[Slice[int]] =
  ## dunda le stuzi be ro ju'agri be `text` ta'i le porsi to `#1277D4` toi
  ##   .i pa linji poi vasru lo kunti lerfu po'o cu fendi lo ju'agri
  ##   .i lo kunti lerfu cu du `' '` .a `'\t'` .a `'\r'`
  ##   .i pa linji poi kunti ja vasru lo kunti lerfu po'o cu cmima no ju'agri
  ##   .i ro ju'agri cu cfari bu'u le cfari be pa linji gi'e fanmo bu'u le fanmo be pa linji
  ##   .i `startsParagraph` pe `browser/text_layers.nim` cu fendi pa selci'a bu'u le mintu stuzi
  ##   .i se ki'u bo pa nu cenba be pa ri cu sarcu pa nu cenba be le drata
  ##       to `browser/suite_layers.nim` toi
  var
    first = -1  # le cfari be le ca ju'agri
    last = -1  # le fanmo be le romoi linji poi na kunti
    line = 0  # le cfari be le ca linji
  for at in 0..text.len:
    if at < text.len and text[at] != '\n': continue

    # facki lo du'u le linji cu vasru lo kunti lerfu po'o
    var is_blank = true
    for k in line..<at:
      if text[k] notin {' ', '\t', '\r'}:
        is_blank = false
        break

    # fanmo le ju'agri bu'u pa kunti linji gi'a jmina le linji le ju'agri
    if is_blank:
      if first >= 0: result.add first..last
      first = -1
    else:
      if first < 0: first = line
      last = at - 1
    line = at + 1
  if first >= 0: result.add first..last


func joinOpen*(text: string): string =
  ## basti ro kunti linji poi pa nenri selci'a ca'o kalri bu'u ke'a ta'i pa fanmo be pa linji
  ##   .i pa nenri selci'a cu kalri zo lu .a zo to gi'e ganlo zo li'u .a zo toi
  ##   .i ki'u bo `toParagraphs` cu fendi pa nenri selci'a to `#1277D4` toi
  ##   .i se ki'u bo zo li'u ne'i le romoi ju'agri cu srera
  ##   .i ti kancu lo valsi gi'e na tcidu ta'i le gerna
  ##   .i se ki'u bo ti drani fi lo mupli po'o to `SAMPLES_SHOWN` toi
  let parts = text.split("\n\n")
  var depth = 0  # le klani be lo nenri selci'a poi ca'o kalri
  for k, part in parts:
    if k > 0: result.add (if depth > 0: "\n" else: "\n\n")
    result.add part
    for word in part.splitWhitespace:
      case word.strip(chars = {'.'})
      of "lu", "to": inc depth
      of "li'u", "toi": dec depth


const SAMPLES_SHOWN* = SAMPLES.mapIt((it[0], it[1].joinOpen))
  ## ro mupli poi le papri cu jarco ke'a .e le cmene be ke'a
  ##   .i ro ju'agri be ro mupli cu se tcidu ta'i lo nu sepli gi'e vasru no srera
  ##       to `suites/test_samples.nim` toi


func orderRead*(paragraphs: seq[Slice[int]], view: Slice[int]): seq[int] =
  ## le porsi be lo nu le gunka cu tcidu ro ju'agri to `#1430` .e `#1457D4 a` toi
  ##   .i ro ju'agri poi pa lerfu be ke'a cu zvati `view` cu lidne ta'i le porsi pe le selci'a
  ##   .i ba bo ro drata ju'agri cu se tcidu ta'i le ni darno be ke'a bei `view`
  ##   .i va'o lo nu re ju'agri cu mintu le ni darno kei le ju'agri poi cnita cu lidne
  ##   .i ki'u bo le tcidu cu tcidu ta'i le porsi pe le selci'a
  ##   .i se ki'u bo le gunka cu tcidu le jibni be le se viska pu lo nu le prenu cu muvdu le papri
  ##   .i ro stuzi cu stuzi ta'i `UTF-16` gi'e vasru le fanmo
  var above, below: seq[int]
  for k, paragraph in paragraphs:
    if paragraph.a <= view.b and paragraph.b >= view.a: result.add k
    elif paragraph.b < view.a: above.add k
    else: below.add k

  # ro ju'agri poi gapru ja cnita cu se tcidu ta'i le ni darno
  #   .i le liste pe `above` cu se porsi ta'i le selci'a gi'e se tcidu fi le romoi
  var (up, down) = (above.high, 0)
  while up >= 0 or down < below.len:
    let is_below = up < 0 or (down < below.len and
        paragraphs[below[down]].a - view.b <= view.a - paragraphs[above[up]].b)
    if is_below:
      result.add below[down]
      inc down
    else:
      result.add above[up]
      dec up


func called*(
  language: Language, place: int, spoken: string, name: Option[string]
): Option[string] =
  ## le cmene be pa stuzi be lo brivla poi na vasru le namcu to `#1186` toi
  ##   .i lo glico cmene cu krasi `names.nim`
  ##   .i lo jbocme cu krasi `described`
  if language == Language.English: name else: spoken.described(place)


func labeled*(
  language: Language, letters: string, position, place: int, spoken: string, name: Option[string]
): string =
  ## le cmene be pa stuzi ne'i lo linji
  ##   .i le namcu cu du le stuzi be le selbri to `Place.position` .e `D3 b` pe `#1186` toi
  ##   .i le cmene cu cmene le stuzi be le brivla to `Place.place` toi
  ##   .i ki'u bo le linji .e le liste pe le ctuca cu cusku pa namcu
  result = numbered(letters, position)
  let word = called(language, place, spoken, name)
  if word.isSome: result.add " " & word.get


func filled*(language: Language, letters: string, position, place: int, unit, spoken: string,
    name: Option[string]): string =
  ## le selci'a poi cusku le stuzi poi pa sumti cu zvati ke'a
  ##   .i `unit` cu du le se dunda be `selbri` mu'u lu se klama li'u
  if language == Language.English:
    result = "fills " & numbered(letters, position) & " of " & unit
    if unit != spoken: result.add ", " & numbered(letters, place) & " of " & spoken
    if name.isSome: result.add ", the " & name.get
  else:
    result = "le " & ordinal(position) & " stuzi be " & quotation(unit)
    let word = spoken.described(place)
    if word.isSome: result.add " · " & word.get


func tagged*(language: Language, tag, sumti: string, position: int, unit: string,
    name: Option[string]): string =
  ## le selci'a poi cusku lo nu pa cmavo be `FA` cu punji pa sumti pa stuzi to `CLL 9.3` toi
  ##   .i `unit` cu du le se dunda be `selbri` mu'u lu se klama li'u
  if language == Language.English:
    result = tag & " puts " & sumti & " in place " & $position & " of " & unit
    if name.isSome: result.add ": the " & name.get
    result.add "."
  else:
    result = "zo " & tag & " punji lu " & sumti & " li'u le " & ordinal(position) &
        " stuzi be " & quotation(unit)


func statusLine*(language: Language, words, sentences, nodes, bars, refused: int,
    stop: Option[int]): string =
  ## le linji poi cusku le se tcidu
  ##   .i `stop` cu du le stuzi poi le gerna cu sisti bu'u ke'a
  ##   .i lo glico cu pilno lo pa namcu .a lo so'i namcu ja'i le klani
  case language
  of Language.English:
    result = $words & (if words == 1: " word · " else: " words · ") & $sentences & " bridi · " &
        $nodes & (if nodes == 1: " node · " else: " nodes · ") & $bars &
        (if bars == 1: " bar" else: " bars")
    if refused > 0:
      result = $refused & (if refused == 1: " word" else: " words") & " refused · " & result
    if stop.isSome: result = "grammar stops at letter " & $(stop.get + 1) & " · " & result
  of Language.Lojban:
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


func cellBeyond*(cells: openArray[Cell], at: int, is_down: bool): int =
  ## le dacti poi zvati le bavla'i .a le prula'i linji be le liste gi'e traji jibni le dacti `at`
  ##   .i li -1 va'o lo nu no linji cu zvati
  ##   .i pa linji cu girzu lo dacti poi lo gapru be ke'a cu jibni simxu to `TOLERANCE_CELL` toi
  result = -1
  for k in 0..<cells.len:
    let ahead = if is_down: cells[k].top - cells[at].top else: cells[at].top - cells[k].top
    if ahead <= TOLERANCE_CELL: continue
    if result < 0:
      result = k
      continue
    let
      nearer = abs(cells[k].top - cells[at].top) - abs(cells[result].top - cells[at].top)
      is_same = abs(nearer) <= TOLERANCE_CELL
    if (not is_same and nearer < 0) or (is_same and
        abs(cells[k].left - cells[at].left) < abs(cells[result].left - cells[at].left)): result = k


func languageFirst*(kept: string, asked: openArray[string]): Language =
  ## le bangu poi le papri cu cfari ta'i ke'a
  ##   .i `kept` cu du le bangu poi le prenu pu cuxna ke'a .a lo kunti selci'a
  ##   .i `asked` cu liste ro bangu poi le samtci cu cpedu ke'a mu'u `en-GB`
  ##   .i le pamoi bangu poi zvati `CAPTIONS` cu se cuxna
  ##   .i va'o lo nu no bangu cu go'i kei lo glico cu se cuxna
  for name in @[kept] & @asked:
    let code = name.toLowerAscii.split('-')[0]
    for language in Language:
      if code == $language: return language
  Language.English



#[ ni'o ni'o ni'o le selci'a be lo linji ]#

func glossFirst*(gloss: string): string =
  ## le pamoi smuni be pa glico selci'a poi ka'e vasru su'o re smuni to `#1256` toi
  ##   .i lo smuni cu se fendi fi `,` .a `;` mu'u `tomorrow, the next day`
  ##   .i se ki'u bo pa linji cu jarco pa smuni po'o
  for i, c in gloss:
    if c in {',', ';'}: return gloss[0 ..< i].strip
  gloss.strip


func arity*(spoken: string, conversions, filled: openArray[int]): int =
  ## le klani be lo stuzi be pa selbri poi le linji cu jarco ke'a to `#1256` toi
  ##   .i le klani cu du le traji be le klani be lo cmene pe `names.nim` .e le stuzi poi pa sumti
  ##       .a pa cmavo be `SE` cu pilno ke'a
  ##   .i se ki'u bo pa lujvo poi ponse no cmene cu ponse le stuzi poi pa sumti cu zvati ke'a po'o
  result = namesPlaces(spoken).len
  for position in conversions: result = max(result, position)
  for position in filled: result = max(result, position)


func dots*(count: int, filled: openArray[int]): string =
  ## le sinxa be ro stuzi be pa selbri ta'i le porsi mu'u `●●○` to `D1 b` pe `#1256` toi
  ##   .i `DOT_FILLED` cu sinxa pa stuzi poi pa sumti cu zvati ke'a
  ##   .i `DOT_UNSAID` cu sinxa pa stuzi poi no sumti cu zvati ke'a
  for position in 1..count: result.add(if position in filled: DOT_FILLED else: DOT_UNSAID)


func placesSpelled*(
  language: Language;
  spoken: string;
  conversions: seq[int];
  count: int;
  filled, kept: openArray[int];
  letters: string
): string =
  ## ro stuzi be pa selbri ta'i le porsi mu'u `● v1 seer ● v2 seen thing ○ v3 conditions`
  ##   .i ro stuzi cu ponse le sinxa be ke'a
  ##   .i ro stuzi poi no sumti cu zvati ke'a .e ro stuzi pe `kept` cu ponse ji'a le namcu .e le
  ##       cmene be ke'a to `#1256` toi
  ##   .i ro drata stuzi cu ponse le sinxa po'o mu'u `●● ○ v3 conditions` to `#1256D4` toi
  ##   .i ro stuzi poi ponse no cmene cu ponse le sinxa po'o mu'u `●●` pe zo du to `#1256D6 a` toi
  ##   .i ro sinxa po'o cu jorne le sinxa po'o poi lidne ke'a mu'i lo nu mintu `dots`
  var is_bare = false
  for position in 1..count:
    let
      is_filled = position in filled
      dot = if is_filled: DOT_FILLED else: DOT_UNSAID
      place = position.toPlace(conversions)
      word = called(language, place, spoken, namePlace(spoken, place))
    if word.isNone or (is_filled and position notin kept):
      if result.len > 0 and not is_bare: result.add " "
      result.add dot
      is_bare = true
      continue
    if result.len > 0: result.add " "
    result.add dot & " " & numbered(letters, position) & " " & word.get
    is_bare = false


func tense*(definition: string): Option[string] =
  ## le glico cmene be le temci poi pa cmavo be `PU` cu sinxa ke'a va'o lo nu ri tcita no sumti
  ##   .i le cmene cu krasi le romoi pagbu be le smuni pe `cmavo.txt` mu'u `default past tense`
  ##       to `#1256` toi
  ##   .i zo pu .e zo ca .e zo ba po'o cu ponse lo pagbu pe le tarmi
  ##   .i lo drata pagbu mu'u `defaults to time tense` cu cmene no temci
  let words = definition.split(';')[^1].splitWhitespace
  if words.len in 2..3 and words[^1] == "tense" and (words.len == 2 or words[0] == "default"):
    some(words[^2])
  else: none(string)


func placeModal*(definition: string): Option[(string, int)] =
  ## le brivla .e le stuzi be ke'a poi pa sumti be pa cmavo be `BAI` cu zvati ke'a to `#1256` toi
  ##   .i le smuni pe `cmavo.txt` cu cfari fi `<brivla> modal, <N>st place` mu'u
  ##       `tcika modal, 1st place`
  ##   .i dunda no da va'o lo nu le smuni cu drata
  let words = definition.splitWhitespace
  if words.len < 4 or words[1] != "modal," or not words[3].startsWith("place") or
      words[2].len < 3 or words[2][0] notin '1'..'5': return none((string, int))
  some((words[0], ord(words[2][0]) - ord('0')))


func conversion*(spoken: string): Option[int] =
  ## le stuzi poi pa cmavo be `SE` cu galfi ke'a le pamoi stuzi mu'u li 2 pe zo se to `CLL 9.4` toi
  let at = CONVERSIONS.find(spoken & " ")
  if at > 0: some(at + 1) else: none(int)


func nounAbstraction*(abstractor: string): Option[string] =
  ## le glico cmene be le klesi be le se tadji be pa cmavo be `NU` mu'u `event` to `#1256` toi
  ##   .i le jatna cu cuxna le liste
  ##   .i le glico selci'a pe le liste cu na go'i mu'u `bridi abstract` pe zo du'u
  ##   .i se ki'u bo le liste cu se ciska vi gi'e na se krasi le liste pe lo smuni
  case abstractor
  of "nu": some("event")
  of "ka": some("property")
  of "du'u": some("fact")
  of "ni": some("amount")
  of "si'o": some("idea")
  of "jei": some("truth")
  of "li'i": some("experience")
  of "pu'u": some("process")
  of "zu'o": some("activity")
  of "za'i": some("state")
  of "mu'e": some("achievement")
  of "su'u": some("abstraction")
  else: none(string)


func mood*(glosses: openArray[string]): Mood =
  ## le klesi be pa jufra ja'i le glico selci'a be ro valsi be ri to `D3 b` pe `#1256` toi
  ##   .i pa selci'a poi fanmo fi `?` cu krasi pa preti mu'u `true-false ?` pe zo xu
  ##   .i le selci'a po'u `imperative` pe zo ko cu krasi pa minde
  ##   .i pa preti cu traji pa minde ki'u lo nu lu ko klama xu li'u cu preti
  result = Mood.Claim
  for gloss in glosses:
    if gloss.endsWith("?"): return Mood.Question
    if gloss == "imperative": result = Mood.Command



#[ ni'o ni'o ni'o lo srera ]#

func isProblem*(refusal: Refusal): bool = refusal notin {Refusal.Foreign, Refusal.Faho}
  ## jdice lo du'u pa valsi poi to'e curmi cu srera
  ##   .i lo selci'a poi zo zoi sitna ke'a .e lo selci'a poi zo fa'o lidne ke'a cu na srera to
  ##       `draw.nim` toi


func problemsLine*(language: Language, problems: int): string =
  ## le klani be lo srera ne'i le sarji mu'u `2 problems`
  if language == Language.Lojban: $problems & " srera"
  elif problems == 1: "1 problem"
  else: $problems & " problems"


func openLine*(language: Language, count: int): string =
  ## le klani be lo jufra poi na mulno ne'i le sarji mu'u `2 unfinished`
  ##   .i ro ju'agri cu vasru pa jufra poi na mulno .a no da to `#1277D4` toi
  if language == Language.Lojban: $count & " na mulno" else: $count & " unfinished"


func waitingLine*(language: Language, count: int): string =
  ## le klani be lo ju'agri poi denpa lo nu le gunka cu tcidu mu'u `2 paragraphs to read`
  ##   .i pa pagbu be lo se spuda cu jarco ri to `#1430` toi
  if language == Language.Lojban: $count & " denpa"
  elif count == 1: "1 paragraph to read"
  else: $count & " paragraphs to read"


func problemTitle*(language: Language, word: string, is_refused: bool, is_deep = false): string =
  ## le cmene be le karda be pa srera mu'u `This cu has no place here`
  ##   .i pa valsi poi to'e curmi cu se cmene no da ta'i la lojban. ki'u lo nu ke'a na valsi
  ##   .i pa valsi poi `is_deep` cu mapti le stuzi
  ##   .i ku'i du'e gensu'a cu vasru le valsi
  if language == Language.English:
    if is_refused: word & " is not a Lojban word"
    elif is_deep: "This " & word & " is nested too deep"
    else: "This " & word & " has no place here"
  elif is_refused: "le vi selci'a na lojbo valsi"
  elif is_deep: "du'e gensu'a cu vasru zo " & word
  else: "zo " & word & " na mapti le stuzi"


func removeLabel*(language: Language, word: string, is_refused: bool): string =
  ## le cmene be le batke poi vimcu le valsi poi srera mu'u `Remove this cu`
  if language == Language.English: "Remove this " & word
  elif is_refused: "vimcu le vi selci'a"
  else: "vimcu zo " & word


func constructPlain(): array[Category, array[Language, string]] {.compileTime.} =
  ## le sampu cmene be ro klesi be lo linji to `plain` toi
  ##   .i va'o lo nu pa cmavo cu cmene pa klesi mu'u zo poi kei la lojban. cu sitna ri
  for category in Category:
    let
      (english, lojban) = (NAMES_CATEGORY[category][Language.English],
        NAMES_CATEGORY[category][Language.Lojban])
      reading = lojban.readWord
      is_cmavo = reading.is_word and reading.selmaho.isSome
    result[category] = [(if english[0] in {'a', 'e', 'i', 'o', 'u'}: "an " else: "a ") & english,
      (if is_cmavo: "lo pagbu pe zo " else: "lo ") & lojban]


const NAMES_PLAIN = constructPlain()  ## le sampu cmene be ro klesi to `constructPlain` toi


func plain*(language: Language, rule: string): Option[string] =
  ## le sampu cmene be pa javni pe `CLL 21.1` mu'u `a predicate` pe `bridi-tail`
  ##   .i pa javni poi no klesi be lo linji cu mapti ke'a cu ponse no sampu cmene
  let category = rule.toCategory
  if category.isNone: none(string) else: some(NAMES_PLAIN[category.get][language])


func toExample(name: string): string =
  ## le cmavo poi le cmene be pa selma'o cu sinxa ke'a mu'u zo go'a pe `GOhA`
  ##   .i `CLL 20` cu cmene ro selma'o ta'i pa cmavo pe ke'a
  ##   .i `h` cu sinxa zoi gy. ' .gy.
  name.toLowerAscii.replace('h', '\'')


func examples*(language: Language, expected: openArray[string]): string =
  ## lo mupli be lo valsi poi le gerna cu ka'e tcidu ke'a mu'u `a brivla, or a word such as se`
  ##   .i lo brivla .e lo cmene cu lidne ro cmavo
  ##   .i ro cmavo cu se porsi ja'i le girzu .e le lerfu
  ##   .i le klani be lo cmavo poi se ciska cu na zmadu `EXAMPLES_MOST`
  ##   .i va'o lo nu zmadu kei le fanmo cu cusku lo du'u lo drata cu zasti
  var
    heads: seq[string]
    ranked: seq[(int, string)]
  let is_english = language == Language.English
  if "BRIVLA" in expected: heads.add(if is_english: "a brivla" else: "lo brivla")
  if "CMENE" in expected: heads.add(if is_english: "a name" else: "lo cmene")
  for name in expected:
    let selmaho = name.toSelmaho
    if selmaho.isSome: ranked.add (ord(selmaho.get.toGroup), name.toExample)
  ranked.sort
  var words: seq[string]
  for (group, word) in ranked[0 ..< min(ranked.len, EXAMPLES_MOST)]:
    words.add(if is_english: word else: "zo " & word)
  let is_more = ranked.len > EXAMPLES_MOST
  if not is_english: return (heads & words & (if is_more: @["lo drata"] else: @[])).join(" .a ")
  let more = if is_more: " …" else: ""
  if words.len > 0: heads.add "a word such as " & words.join(", ") & more
  if heads.len <= 1: heads.join("") else: heads[0 ..< ^1].join(", ") & ", or " & heads[^1]


func waitedLine*(language: Language, wanted, expected: openArray[string]): string =
  ## le se denpa be le gerna mu'u `a predicate: a brivla, or a word such as se`
  ##   .i lo javni poi ponse no sampu cmene cu se ciska no da
  ##   .i le selci'a pe le gerna cu cusku ri
  var names: seq[string]
  for rule in wanted:
    let name = language.plain(rule)
    if name.isSome and name.get notin names: names.add name.get
  let words = language.examples(expected)
  if names.len == 0: words
  elif language == Language.English: names.join(" or ") & ": " & words
  else: names.join(" .a ") & " mu'u " & words


func unfinishedLine*(language: Language, opened, rule: string,
    wanted, expected: openArray[string]): string =
  ## le selci'a poi cusku pa jufra poi na mulno mu'u `le starts an argument and waits for a brivla.`
  ##   .i `opened` cu du le valsi poi le javni po'u `rule` cu krasi bu'u ke'a
  ##   .i `Caption.Unfinished` cu lidne ri ne'i le papri
  ##   .i se ki'u bo no bangu cu rapcusku ri
  let
    waited = language.waitedLine(wanted, expected)
    name = language.plain(rule)
  if language == Language.English:
    opened & " starts " & name.get("a part") & " and waits for " & waited &
        (if waited.endsWith("…"): "" else: ".")
  else: "zo " & opened & " cfagau " & name.get("lo pagbu") & " gi'e denpa " & waited


func rawLine*(
    word: Option[string], wanted: openArray[string], rule: string, is_deep = false
): string =
  ## le selci'a pe le gerna poi cusku pa srera mu'u `srera · cu · nitcu bridi-tail`
  ##   .i pa jufra poi na mulno cu ponse no valsi gi'e se cmene zoi gy. na mulno .gy.
  var parts = @[if word.isSome: "srera · " & word.get else: "na mulno"]
  if wanted.len > 0: parts.add "nitcu " & wanted.join(" ")
  parts.add(if is_deep: LINE_DEEP else: "ne'i " & rule)
  parts.join(" · ")



#[ ni'o ni'o ni'o le liste be lo se zukte ]#

func asPlace*(
  language: Language, letters: string, position, place: int, unit, spoken: string,
  name: Option[string]
): string =
  ## le stuzi poi pa sumti cu zvati ke'a ne'i le liste be lo se zukte mu'u `as x1 of se klama`
  ##   .i le namcu cu namcu le stuzi be le selbri poi lo cmavo be `SE` cu galfi ke'a
  ##       to `D4 b` pe `#1186` toi
  ##   .i le cmene .e le jbocme cu cmene le stuzi be le brivla to `Place.place` toi
  if language == Language.English:
    result = "as " & numbered(letters, position) & " of " & unit
    if name.isSome: result.add ": the " & name.get
  else:
    result = "le " & ordinal(position) & " stuzi be " & quotation(unit)
    let word = spoken.described(place)
    if word.isSome: result.add " · " & word.get


func faultLine*(language: Language, line: int, reason: string): string =
  ## le linji poi cusku pa srera be le vreji be lo se cuxna to `settings.nim` toi
  case language
  of Language.English: "Line " & $line & ": " & reason
  of Language.Lojban: "le " & $line & "moi linji to'e drani .i " & reason


func foundLine*(language: Language, sentence: int, phrase, place: string): string =
  ## le linji poi cusku pa valsi ne'i le se ciska mu'u `In this text: sentence 3, in fi lo zarci`
  ##   .i `phrase` .a `place` cu kunti va'o lo nu no sumti cu vasru le valsi
  if language == Language.English:
    result = "In this text: sentence " & $sentence
    if phrase.len > 0: result.add ", in " & phrase
    if place.len > 0: result.add ", " & place
  else:
    result = "le " & ordinal(sentence) & " jufra ne'i le se ciska"
    if phrase.len > 0: result.add " · lu " & phrase & " li'u"
    if place.len > 0: result.add " · " & place


func treeTitle*(language: Language, at: int, rule: string): string =
  ## le cmene be le tricu be pa ju'agri mu'u `Paragraph 3 · text`
  ##   .i `rule` cu cmene le javni be le genja
  let (head, tail) = (at + 1, " · " & rule)
  if language == Language.English: "Paragraph " & $head & tail
  else: "le " & ordinal(head) & " ju'agri" & tail


func interlinear*(sentences: openArray[seq[(string, string)]]): string =
  ## le selci'a be lo valsi .e lo glico valsi ta'i re linji ro jufra
  ##   .i ro valsi .e le glico valsi be ri cu cfari pa stuzi
  ##   .i lo kunti linji cu sepli re jufra
  var blocks: seq[string]
  for sentence in sentences:
    var top, bottom: string
    for (word, gloss) in sentence:
      let width = max(word.runeLen, gloss.runeLen) + 1
      top.add word & ' '.repeat(width - word.runeLen)
      bottom.add gloss & ' '.repeat(width - gloss.runeLen)
    blocks.add top.strip(leading = false) & "\n" & bottom.strip(leading = false)
  blocks.join("\n\n")
