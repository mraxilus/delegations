## cipra lo du'u `grammar.nim` tcidu lo mupli pe `CLL 5` ja'i le ci'erge'a pe `CLL 21.1` simsa lo nu
##     `CLL 5` tcidu le mupli
##   .i cipra ji'a lo flalu poi ro tricu cu mapti ke'a
##
## ni'o lo mupli cu selfu'i fi lo selci'a pe `CLL` gi'e no roi selfu'i fi lo selja'o be le
##     genturfa'i
##   .i lo linji pe pa jufra cu seljo'e
##   .i lo selci'a poi no krasi cu vasru ke'a se tcita lu se finti li'u
##   .i lo kurfa grile'u pe `CLL` sinxa lo valsi poi lo selci'a cu ka'e claxu ke'a to `CLL 5.5` toi
##   .i se ki'u bo ro mupli cu se tcidu ta'i lo nu vasru le valsi kei .e lo nu claxu le valsi
##
## ni'o le se sitna pe le cipra cu du lo valsi poi `CLL` gunma ke'a ne'i lo prosa .e lo vlafanva
##     ta'i lo selku'e be lo javni ku'o .e lo famvla poi `CLL 21.1` ciska ke'a fi lo jbini be re `/`
##   .i le vi datnyvei cu liste le se sitna gi'e sepli `grammar.nim`
##
## ni'o `test_corpus.nim` tcidu ro mupli pe `CLL 1.1` fi lo selcpa poi seljva le notci pe `CLL`
##   .i le vi cipra cu cipra le tricu pe le mupli poi le vi cipra cu sitna ke'a
##   .i `test_prose.nim` cipra lo nu sitna .e lo nu vimcu .e zo zei .e zo bu vu'o noi galfi pu lo nu
##       le gerna cu tcidu
##
## ni'o le flalu pe le nu tcidu ro pagbu cu cipra lo du'u `readGrammar` noi tcidu ro pagbu be le
##     selci'a cu mintu `readWhole` noi tcidu le mulselci'a pa roi
##   .i le flalu cu tcidu ro selci'a pe le selci'agri zi'e poi selka'a ku'o .e le selci'a poi jorne
##       lo ju'agri pe pa prosa to `#849` toi

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[
  algorithm, importutils, math, options, random, sequtils, sets, strutils, tables, unittest,
]

import ../../src/ricysoho/[grammar {.all.}, prose, selmaho, stream]
import ../../src/ricysoho/lists/cmavo
import ../articles_wikipedia/articles
import ../cll/examples
import ../sample_tatoeba/sentences
import ./texts_built


type  # lo klesi pe lo mupli pe `CLL`
  Example = object
    ## skicu pa mupli pe `CLL` sepi'o le ckupaupau poi vasru le mupli ku'o .e le namcu .e le
    ##     jboselci'a pe le mupli
    section: string
    number: string
    text: string
      ## le jboselci'a pe le mupli
      ##   .i lo kurfa grile'u cu sinxa lo valsi poi lo selci'a cu ka'e claxu ke'a

  Fault {.pure.} = enum
    ## lo frica be `readGrammar` bei lo nu tcidu le mulselci'a pa roi
    None,
    Accepted,  ## le gerna cu to'e curmi le se tcidu
    Refused,  ## le gerna cu curmi le selci'a poi se to'e curmi
    Leaves,  ## le tricu na vasru ro genvla pa roi
    Tree,  ## le tricu na mintu le tricu poi vasru ro famvla
    Place,  ## le genvla poi se to'e curmi na pamoi
    Rule,  ## le javni poi se cusku na mintu
    Marks  ## `readGrammarMarked` cu frica `readGrammar`


const  # lo stodi pe le cipra pe le gerna
  TERMINATORS_ELIDABLE = {
    Selmaho.Beho, Selmaho.Boi, Selmaho.Dohu, Selmaho.Fehu, Selmaho.Gehu, Selmaho.Kehe,
    Selmaho.Kei, Selmaho.Ku, Selmaho.Kuhe, Selmaho.Kuho, Selmaho.Lihu, Selmaho.Loho,
    Selmaho.Luhu, Selmaho.Mehu, Selmaho.Nuhu, Selmaho.Sehu, Selmaho.Tehu, Selmaho.Toi,
    Selmaho.Tuhu, Selmaho.Vau, Selmaho.Veho,
  }
    ## lo selma'o poi `CLL 21.1` ciska ke'a fi lo jbini be re `/` ta'i lo famvla poi lo selci'a cu
    ##     ka'e claxu ke'a
  COUNT_ELIDED = 12
    ## lo te kancu be lo mupli pe le vi datnyvei zi'e poi ciska lo fanmo valsi po'o ne'i lo kurfa
    ##     grile'u
  COUNTS_DEEP = [20, 28, 36, 90]
    ## lo te kancu be lo mintu gensu'a poi selvau lo mintu gensu'a to `textsNested` toi
  WORDS_FAR = WORDS_NEAR_MOST + 8
    ## lo te kancu be lo genvla be pa selci'a poi le nu sisku cu basti so'o pagbu be ke'a to `solve`
    ##     toi
  COUNT_NESTS = 26  ## lo te kancu be lo lamji me zo lu poi `DEPTH_MOST` cu curmi ke'a
  COUNT_NESTS_MORE = 40
    ## lo te kancu be lo kalri nenri selci'a poi pa nu tcidu cu dukse fi ke'a
    ##   .i ku'i le genturfa'i cu curmi ri
  COUNT_PLACES = 6  ## lo te kancu be lo stuzi be lo cunso porsi poi cipra `isFewer`
  COUNT_TRACES = 400  ## lo te kancu be lo cunso porsi poi se zbasu tezu'e lo nu cipra `isFewer`
  COUNT_PAIRS_LEAST = 2000  ## lo te kancu be lo remei poi tcidu lo mintu klani be lo genvla
  COUNT_OPENED = 12
    ## lo te kancu be lo jufra poi bavla'i re kravla poi ca'o kalri be'o .e lo kravla to `bounds`
    ##     toi
  TEXTS_LONG = [
    ("lu ", ".i mi klama ", 150, [39_242, 78_392]),
    ("lu ", ".ije mi klama ", 150, [43_159, 86_209]),
    ("mi klama ", ".i ba bo mi klama ", 60, [26_119, 73_699]),
  ]
    ## lo krasi be pa clani selci'a be'o .e lo jufra poi rapli ku'o .e lo te kancu be lo jufra be'o
    ##     pe le cmalu selci'a to `#1846` toi
    ##   .i le barda selci'a cu vasru re fukpi be ro jufra pe le cmalu selci'a
    ##   .i le romoi remei cu te kancu lo cmima be ro selcmi ca lo nu tcidu le re selci'a
    ##   .i le te kancu na ckini le samtci to `VII.12` toi
    ##   .i lo te kancu pe lo jufra poi zo bo jorne ke'a cu jmina ji'i 3 cmima ro remei be lo jufra
    ##   .i ki'u bo ro jufra cu vasru lo jufra poi bavla'i gi'e mulno ca ro nu le romoi cu mulno
    ##   .i `DEPTH_MOST` cu jimte lo te kancu be lo jufra poi jorne
    ##   .i le barda selci'a poi zo lu krasi ke'a cu dukse fi `DEPTH_MOST` va'o lo nu ro jufra cu
    ##       jmina lo te kancu be lo jvasni
  PERCENT_WORK_MOST = 225
    ## lo jimte be lo te kancu be lo gunka be'o va'o lo nu le te kancu pe le cmalu selci'a cu du li
    ##     100
    ##   .i li 200 cu sinxa lo nu le gunka cu zensmi lo ni le selci'a cu clani
  COUNT_DEEP_LEAST = 12  ## lo te kancu be lo selci'a poi dukse gi'e se cipra
  COUNT_KEYS_LEAST = 5000
    ## lo klani be lo cmima pe le romoi selcmi poi le cipra be lo nu sisku cu tcidu ke'a
  COUNT_TURNS = 40  ## lo te kancu be lo selcmi poi le cipra be `KeysSeen` cu tisna ke'a
  KEYS_TURN_MOST = 400  ## lo traji be lo te kancu be lo ckiku pe pa selcmi ne'i le cipra
  COUNT_EMPTIES_LEAST = 190
    ## lo dzijimte be lo te kancu be lo jvasni poi ka'e binxo lo kutpoi gi'e se cipra
  COUNT_CHOSEN_LEAST = 30
    ## lo dzijimte be lo te kancu be lo jvasni poi `choose` cu cuxna lo kutpoi be ke'a ne'i le cipra
    ##   .i le mulcmi pe lo kunti selci'a cu kanpe le jvasni
  PARTS_OPEN_LEAST = 4
    ## lo namcu poi lo cmima be ro selcmi cu mleca lo cmima be le jicmu selcmi fi ke'a
    ##   .i le jufra pe `CLL` cu ralte ji'i `20%` lo cmima
  PROBES_KEY_MOST = 3
    ## le klani be lo nu sisku poi pa namcu cu ka'e nitcu ke'a
    ##   .i lo cunso namcu cu nitcu su'e li 2 va'o lo nu lo re fi'u ci pagbu be le porsi cu culno
  EXAMPLES = [
    Example(section: "5.1", number: "5.1", text: "do mamta mi"),
    Example(section: "5.1", number: "5.5", text: "ta blotrskunri"),
    Example(section: "5.2", number: "5.6", text: "tu pelnimre tricu"),
    Example(section: "5.2", number: "5.7", text: "la djan. barda nanla"),
    Example(section: "5.3", number: "5.19", text: "ta cmalu nixli bo ckule"),
    Example(section: "5.3", number: "5.20", text: "ta cmalu bo nixli ckule"),
    Example(section: "5.3", number: "5.21", text: "ta cmalu nixli ckule"),
    Example(section: "5.4", number: "5.25", text: "do mutce bo barda gerku bo kavbu"),
    Example(section: "5.4", number: "5.29", text: "ta melbi cmalu bo nixli bo ckule"),
    Example(section: "5.4", number: "5.30", text: "ta cmalu bo nixli bo ckule"),
    Example(section: "5.5", number: "5.32", text: "ta ke ke melbi cmalu ke'e nixli ke'e ckule"),
    Example(section: "5.5", number: "5.33", text:
      "ta ke ke ke melbi cmalu ke'e nixli ke'e ckule ke'e"
    ),
    Example(section: "5.5", number: "5.35", text: "ta melbi cmalu ke nixli ckule [ke'e]"),
    Example(section: "5.5", number: "5.36", text: "ta melbi ke cmalu nixli ckule [ke'e]"),
    Example(section: "5.5", number: "5.37", text: "ta melbi ke cmalu ke nixli ckule [ke'e] [ke'e]"),
    Example(section: "5.6", number: "5.41", text: "barda je xunre gerku"),
    Example(section: "5.6", number: "5.43", text: "barda je pelxu bo xunre gerku"),
    Example(section: "5.6", number: "5.43", text: "barda je ke pelxu xunre ke'e gerku"),
    Example(section: "5.6", number: "5.61", text: "gu'e barda gi xunre gerku"),
    Example(section: "5.6", number: "5.62", text: "gu'e barda je xunre gi gerku ja mlatu"),
    Example(section: "5.7", number: "5.64", text: "ti xamgu be do bei mi [be'o] zdani"),
    Example(section: "5.7", number: "5.65", text:
      "ti cmalu be le ka canlu bei lo'e ckule be'o nixli be li mu bei lo merko be'o bo ckule la " &
      "bryklyn. loi pemci le mela nu,IORK. prenu le jecta"
    ),
    Example(section: "5.7", number: "5.73", text: "le xamgu be do noi barda cu zdani"),
    Example(section: "5.7", number: "5.74", text: "le xamgu be do be'o noi barda cu zdani"),
    Example(section: "5.7", number: "5.75", text: "le xamgu be le ctuca [ku] be'o zdani"),
    Example(section: "5.8", number: "5.77", text: "ta zdani co blanu"),
    Example(section: "5.8", number: "5.80", text: "ta nixli [bo] ckule co cmalu"),
    Example(section: "5.8", number: "5.81", text: "ta cmalu ke nixli ckule [ke'e] co melbi"),
    Example(section: "5.9", number: "5.90", text: "la djan. go'i troci"),
    Example(section: "5.9", number: "5.92", text: "li vo nu'a su'i li re li re"),
    Example(section: "5.9", number: "5.94", text: "la prim. palvr. pamoi cusku"),
    Example(section: "5.9", number: "5.96", text: "ti nu zdile kei kumfa"),
    Example(section: "5.10", number: "5.99", text: "la BALtazar. cu me le ci nolraitru"),
    Example(section: "5.10", number: "5.104", text: "ta me lai kraislr. [me'u] karce"),
    Example(section: "5.10", number: "5.106", text:
      "re me le ci nolraitru me'u .e la djan. cu blabi"
    ),
    Example(section: "5.11", number: "5.110", text: "do se prami mi"),
    Example(section: "5.11", number: "5.112", text:
      "le zarci cu se ke cadzu klama [ke'e] la .alis."
    ),
    Example(section: "5.12", number: "5.116", text:
      "la .alis. cu na'e ke cadzu klama [ke'e] le zarci"
    ),
    Example(section: "5.12", number: "5.120", text:
      "mi na'e ke sutra cadzu be fi le birka [be'o] ke'e klama le zarci"
    ),
    Example(section: "5.12", number: "5.126", text:
      "mi na'e ke sutra cadzu be fi le birka je masno klama [be'o] [ke'e] le zarci"
    ),
    Example(section: "5.13", number: "5.127", text: "mi pu klama le zarci"),
    Example(section: "5.13", number: "5.131", text: "mi na pu na ca klama le zarci"),
    Example(section: "5.16", number: "5.151", text: "ke melbi cmalu bo nixli ke'e je ckule"),
    Example(section: "5.16", number: "5.151", text: "melbi bo cmalu bo nixli je ckule"),
    Example(section: "5.16", number: "5.163", text: "melbi jebo cmalu jebo nixli jebo ckule"),
    Example(section: "5.16", number: "5.171", text: "melbi je ke cmalu je nixli je ckule [ke'e]"),
  ]
    ## lo mupli pe ro ckupaupau pe `CLL 5` ne'i `CLL 1.1`
    ##   .i lo linji pe pa jufra cu seljo'e
  TEXTS_PASSES = [
    "mi klama .i do cadzu .ije do bajra ni'o la .alis. cusku lu mi citka .i do pinxe li'u",
    "mi klama .i tu'e do klama .i mi cadzu ni'o do cadzu",
    "lu do klama .i mi klama cu xamgu .i do cadzu",
    "mi to do klama .i do cadzu cu klama .i mi klama",
    ".i .i mi klama", "ni'o mi klama .i do klama", "mi klama ni'o", ".i ni'o mi klama",
    "mi klama .i", "ni'o ni'o mi klama ni'o ni'o do klama", "mi klama .ibabo do klama",
    "mi klama .i ba bo do klama", "mi klama .i ba do klama", "mi klama .i na je do klama",
    "ro da zo'u da klama .ije da cadzu .i da bajra", "tu'e mi klama .i do klama tu'u .i mi cadzu",
    "tu'e doi djan mi klama .i do klama", "ba tu'e mi klama .i do cadzu",
    "mi klama .i doi djan do cadzu", "mi klama ni'o doi djan do cadzu",
    "mi klama .i do cadzu ni'o ni'o mi bajra .i",
    "mi klama .i tu'e do klama .i tu'e mi cadzu .i do bajra",
    "mi klama .i tu'e do klama .i lu mi cadzu", "mi klama .i tu'e ni'o do klama .i mi cadzu",
    "mi klama .i .i do klama", "ni'o .i mi klama", "mi klama .i je", "mi klama .ije .i do klama",
    "mi klama .i pu ba bo do klama", "mi klama .i pu mi klama .i ba do klama",
    ".ije mi klama .i do klama", "mi klama .i tu'e .i do klama .i mi cadzu", "mi klama .i tu'e .i",
    "le .i mi klama", "mi klama le .i do klama", "mi klama .i lu do cadzu .i mi klama",
  ]
    ## lo selci'a poi vasru ro stuzi poi le nu tcidu ro pagbu cu katna bu'u ke'a gi'a tcidu le
    ##     mulselci'a bu'u ke'a
    ##   .i le selci'a cu vasru zo .i poi jorne no da ku'o .e zo .i poi jorne ku'o .e zo ni'o gi'e
    ##       selfi'i
    ##   .i ne'i le selci'a zo tu'e .e zo lu .e zo to cu ca'o kalri gi'a selfa'o
  CUTTING = {Selmaho.I, Selmaho.Niho, Selmaho.Tuhe, Selmaho.Lu, Selmaho.To}
    ## lo selma'o poi le nu tcidu ro pagbu cu katna bu'u ke'a ku'o .a lo selma'o poi krasi lo
    ##     selci'a ne'i lo selci'a
    ##   .i lo selci'a poi vasru no le selma'o cu vasru pa pagbu po'o
  COUNT_PASSES_LEAST = 300
    ## lo dzijimte be lo te kancu be lo se ciska poi le flalu pe le nu tcidu ro pagbu cu tcidu ke'a
    ##   .i le selci'a cu du lo selci'a poi pagbu le selci'agri gi'e vasru pa cmima be `CUTTING`
    ##       ku'o .e lo selci'a pe le vi datnyvei ge'u .e le selci'a poi jorne lo ju'agri pe pa
    ##       prosa to `Article IX.3` toi
  COUNT_KEPT_LEAST = 500
    ## lo dzijimte be lo te kancu be lo se ciska poi le flalu pe lo mulcmi poi stali cu tcidu ke'a
    ##   .i ro le selci'a cu cimoi lo selci'a gi'e vasru su'o ci genvla to `Article IX.3` toi
  STRIDE_KEPT = 3
    ## lo te kancu be lo selci'a poi le flalu pe lo mulcmi poi stali cu tcidu pa ke'a
    ##   .i le flalu cu tcidu ro boi cimoi selci'a ki'u lo jdima be le cipra
  SEED_KEPT = 975
    ## lo tsiju be lo cunso stuzi poi le flalu pe lo mulcmi poi stali cu vimcu lo genvla bu'u ke'a
  COUNT_PARTS_JOINED = 75
    ## lo te kancu be lo pagbu poi le nu tcidu ro pagbu cu katna le se ciska poi jorne lo ju'agri pe
    ##     pa prosa ku'o fi ke'a
  TEXTS_HELD = [
    ("to na broda", 1 .. 2), ("lu na broda .i mi klama", 1 .. 5),
    ("mi klama to na sutra", 3 .. 4), ("mi cusku lu na pu broda", 3 .. 5),
    ("lu na broda li'u cu xamgu", 1 .. 2), ("mi klama ni'o doi lu na broda", 5 .. 6),
    ("mi klama ni'o doi lu do to na broda li'u", 7 .. 8),
  ]
    ## lo selci'a poi vasru pa kravla ku'o .e lo selku'e be lo nenri selci'a
    ##   .i zo na poi zvati lo nenri selci'a ka'e du pa mulno spisa to le javni pe li 20 toi
    ##   .i se ki'u bo da'i lo mecraijva poi mulno cu fanmo le nenri selci'a ba zo na
    ##   .i le romoi re selci'a cu se tcidu pa roi
    ##   .i ki'u bo le romoi pagbu be ri cu vasru zo ni'o .e lo zifre galfi po'o to `assemble` toi
  TEXTS_LEFT = [
    ("lu do klama cu xamgu", @[1 .. 2]), ("lu mi klama do broda", @[1 .. 3]),
    ("lu do klama le zarci cu xamgu", @[1 .. 4]),
    ("to na broda .i lu do klama cu xamgu", @[1 .. 8, 5 .. 6]),
    ("lu mi klama .i do klama cu xamgu .i ko cliva", @[1 .. 5]),
    ("mi djica lo nu lu do klama broda", @[5 .. 6]),
    ("lu mi klama to do cadzu cu xamgu", @[1 .. 5, 4 .. 5]),
    ("lu lu do klama cu xamgu li'u cu xamgu", @[1 .. 5, 2 .. 3]),
    ("lu ni'o ni'o .i mi klama", @[1 .. 2]),
    ("mi djica lo nu lu do klama broda .i ko'a", @[5 .. 6]),
    ("mi djica lo nu lu mi djica lo nu lu do klama broda broda", @[5 .. 12, 10 .. 11]),
    ("mi djica lo nu lu mi djica lo nu lu do klama broda .i ko'a broda", @[5 .. 14, 10 .. 11]),
    ("na'e to klama to klama .i ko'a .i ko'a", @[2 .. 3]),
    ("mi ni'o to mi do klama ni'o tu'e", @[3 .. 4]),
    ("la lu .i mi klama ni'o lu ni'o ni'o .i la klama ko'a", @[2 .. 3, 7 .. 8]),
    ("la to do mi klama ni'o tu'e to mi klama ni'o", @[2 .. 3, 8 .. 9]),
    ("coi noi to do go'a klama", @[3 .. 4]),
    ("sei doi cu'e to do klama klama", @[4 .. 5]),
    ("to tu'e .i .i ko'a .i ja .i ja ni'o ko'a .i to", @[1 .. 12]),
  ]
    ## lo selci'a poi pa kravla cu fanmo pu le fanmo be lo selci'a ku'o .e lo selku'e be ro nenri
    ##     selci'a
    ##   .i ro kravla cu vasru so'i da'i valsi poi le gerna cu curmi
    ##   .i le bimoi zo'u zo li'u cu fanmo le pamoi me zo lu
    ##   .i ki'u bo zo cu na ka'e nenri le remoi me zo lu
    ##   .i ne'i le romoi ci selci'a le sruri cu nitcu zo broda poi se lidne le nenri selci'a
  TEXTS_CLOSED = [
    ("lu mi cusku lu do klama li'u li'u", @[1 .. 6, 4 .. 5]),
    ("lu mi cusku lu do klama li'u", @[1 .. 6, 4 .. 5]),
    ("lu lu do klama cu xamgu li'u", @[1 .. 5, 2 .. 3]),
    ("to mi to do klama cu xamgu toi", @[1 .. 6, 3 .. 4]),
    ("lu to mi klama li'u cu xamgu", @[1 .. 3, 2 .. 3]),
    ("mi to lo zarci to ku toi cu xamgu", @[2 .. 5]),
  ]
    ## lo selci'a poi pa famvla cu ka'e srana re kravla ku'o .e lo selku'e be ro nenri selci'a
    ##   .i le nenri selci'a cu fanmo bu'u le famvla va'o lo nu ri se tcidu
    ##   .i va'o lo drata le famvla cu srana le sruri kravla
  TEXTS_FREE = [
    ("tu'e to do toi mi klama tu'u", true), ("tu'e je mi klama tu'u", false),
    ("tu'e ja broda tu'u", false),
  ]
    ## lo selci'a poi pa pagbu cu zvati lo jbini be zo tu'e be'o .e lo jufra ku'o .e lo du'u xu kau
    ##     le selci'a cu se tcidu
    ##   .i lo zifre galfi po'o ka'e jbini to le javni pe li 14 toi
  TEXTS_CHAINED = [
    ("lu " & "ni'o mi klama ".repeat(800) & "li'u", true),
    ("lu " & "ni'o mi klama ".repeat(900) & "li'u", false),
    (("lu " & "ni'o mi klama ".repeat(350)).repeat(2), true),
    (("lu " & "ni'o mi klama ".repeat(450)).repeat(2), false),
    (("lo " & "nu ".repeat(20) & "klama lu ").repeat(2) & "klama", true),
    (("lo " & "nu ".repeat(20) & "klama lu ").repeat(3) & "klama", false),
    ("lo " & "nu ".repeat(30) & "klama lu mi klama li'u", false),
  ]
    ## lo selci'a poi le tricu be ke'a cu condi ki'u lo te kancu be lo ju'agri .a lo te kancu be zo
    ##     tu'e ku'o .e lo du'u xu kau le selci'a cu se tcidu
  COUNT_GREETINGS = 200  ## lo te kancu be lo ju'agri poi vasru lu coi do li'u po'o
  COUNT_DERIVED = 3000  ## lo te kancu be lo cunso selci'a poi le gerna cu zbasu ke'a
  COUNT_DERIVED_LEAST = 150
    ## lo dzijimte be lo te kancu be lo selci'a poi le gerna cu zbasu ku'o poi curmi ke'a zi'e poi
    ##     ro kravla pe ke'a cu ponse lo famvla to `Article IX.3` toi
  TEXTS_COMPLETED = ["cu", "vei fu'a pa cu", "to klama cu", "lo nu lu do li'u ku'o"]
    ## lo selci'a poi to'e se curmi
    ##   .i zo boi cu sepli le re namcu va'o lo nu zo fu'a cu lidne
  COUNT_COMPLETED_LEAST = 500
    ## lo dzijimte be lo te kancu be lo to'e se curmi poi lo mecraigenvla cu mulno gau ke'a to
    ##     `Article IX.3` toi
  HEADS_WIDE = [
    "text", "text-1", "paragraphs", "paragraph", "statement", "statement-1", "statement-2",
    "statement-3", "free", "fragment",
  ].mapIt(GRAMMAR_EBNF.headNamed(it))
    ## le jvasni poi `addDerived` cu cuxna ro basyjva pe ke'a ta'i lo dunli cunso
  SEED_NESTED = 1931  ## lo tsiju be lo cunso selci'a poi vasru lo nenri selci'a
  COUNT_NESTED = 1000  ## lo te kancu be lo cunso selci'a poi vasru lo nenri selci'a
  TEXTS_AFTER = [
    "lu mi cu cu klama .i ni'o do citka li'u", "to mi cu cu klama ni'o ni'o do citka toi",
    "lu mi cu cu klama .i do citka li'u",
  ]
    ## lo nu sitna be lo jufra poi se to'e curmi be'o .e lo jufra poi se curmi
    ##   .i lo cmavo be `I` be'o po'o ka'e se lidne lo cmavo be `NIhO` va'o po'o lo nu lo jufra cu
    ##       lidne
  TEXT_AFTER = "lu mi cu cu klama .i coi melbi .i ba bo mi citka li'u"
    ## lo nu sitna be lo jufra poi zo melbi cu jufra ne'i ke'a va'o po'o lo nu lo jufra cu lidne
  TEXT_AFTER_TUHE = "mi cu cu klama .i tu'e coi do .i ni'o cu klama"
    ## lo selci'a poi zo tu'e cu ca'o kalri ne'i ke'a zi'e poi vasru re srera
    ##   .i le remoi srera cu zvati zo cu .e nai zo ni'o
    ##   .i ki'u bo zo do cu jufra ne'i le selci'a pe zo tu'e
  TEXTS_INNER = [
    "tu'e sei klama je broda do .i je tu'e", "tu'e sei klama je broda do .i je tu'e vau",
    "tu'e coi do joi do cu broda .i je tu'e", "tu'e coi do joi do cu broda .i je tu'e do cu",
    "tu'e la lu ko'a broda pa lu li'u ko'a broda la .djan. .i ja la .djan. broda cu tu'u",
  ]
    ## lo selci'a poi zo tu'e da'i ka'e fanmo bu'u lo drata stuzi ne'i ke'a
    ##   .i bu'u le pamoi .e le remoi zo'u zo tu'e cu fanmo pu le romoi jufra
    ##   .i bu'u le cimoi .e le vomoi zo'u le romoi zo tu'e da'i ka'e cpacu le famvla pe le pamoi
    ##   .i bu'u le romoi zo'u zo tu'u cu fanmo zo tu'e poi da'i ka'e fanmo pu ri
  TEXTS_WANTING = ["tu'e cu", "tu'e .i toi joi je klama"]
    ## lo selci'a poi zo tu'e ka'e fanmo pu le srera ne'i ke'a
    ##   .i ji'a lo valsi poi ka'e bavla'i le fanmo be zo tu'e cu se denpa
  PARTS_INNER = [
    "be do", "coi do", "coi do joi do cu broda", "coi do joi do vau", "coi do vau", "cu", "do",
    "doi do joi do", "mi klama", "mi klama le broda", "ni'o", "sei klama do",
    "sei klama je broda", "sei klama je broda do", "sei klama je broda do vau", "to do", "tu'e",
  ]
    ## lo pagbu be lo cunso selci'a
    ##   .i so'o ri ka'e cfari po'o lo nenri be zo tu'e .a lo mulno selci'a
    ##   .i ki'u bo zo joi .a zo je cu jorne re valsi ne'i zo tu'e gi'e cfari lo mulno selci'a
  JOINTS_INNER = [
    "", ".i", ".i ba bo tu'e", ".i bo", ".i je", ".i je tu'e", ".i tu'e", "ni'o", "ni'o tu'e",
    "tu'e", "tu'u", "tu'u .i",
  ]
    ## lo valsi poi jbini re pagbu pe `PARTS_INNER`
  COUNT_INNER = 1000  ## lo te kancu be lo cunso selci'a poi lo pagbu pe `PARTS_INNER` cu cmima ke'a
  COUNT_INNER_LEAST = 200
    ## lo dzijimte be lo te kancu be lo se curmi .e lo te kancu be lo se to'e curmi
  TEXTS_WITH = [
    "mi klama ni'o coi broda", "lu mi klama ni'o coi broda li'u", "tu'e mi klama ni'o coi broda",
    "tu'e .i ni'o mi klama", "lu .i ni'o mi klama", "ni'o coi do .i mi klama",
    "ni'o doi la djan. .i ko klama", "lu ni'o coi rodo .i mi klama li'u",
    "ni'o coi do ni'o mi klama", ".i coi do ni'o coi do .i mi klama", "na ni'o coi do to broda",
    "tu'e do .i je tu'e mi klama", "tu'e mi klama .i do .i bo tu'e mi klama",
    "mi klama .i tu'e mi klama .i do .i je tu'e mi klama", "tu'e tu'u .i ki bi'i ki bo",
    "la'e lu ni'o coi do .i mi klama cu melbi", "mi klama to ni'o coi do .i je mi citka",
    "lu mi klama ni'o coi broda li'u .i lu mi klama ni'o coi broda .a li'u",
    "coi la djan. .i ni'o mi klama",
    "mi'e la djan. .i ni'o do", "lu coi do .i ni'o mi klama li'u",
    "coi do .i coi la djan. .i ni'o mi klama", "tu'e coi do .i ni'o mi klama",
    "mi klama .i coi melbi .i ba bo mi citka", "to do .i coi do .i je",
    "coi do .i ni'o lo prenu to broda ku .i mi klama",
    "lu coi do .i ni'o lo prenu to broda ku .i mi klama li'u",
    "coi lu lu do klama cu xamgu li'u .i ni'o mi klama",
    "to coi lu lu do klama cu xamgu li'u .i ni'o mi klama toi",
    "coi do .i ni'o tu'e mi klama .i do .i bo tu'e mi klama", "tu'e coi do joi do vau",
    "tu'e coi do joi do vau tu'u", "tu'e coi la djan. joi la djan. cu broda",
  ]
    ## lo selci'a poi pa pagbu be ke'a cu se to'e curmi ta'i lo nu sepli gi'a na ka'e jorne ta'i le
    ##     tricu poi le pagbu po'o cu dunda ke'a
    ##   .i zo do poi se lidne zo coi cu jufra va'o po'o lo nu lo jufra .a lo cmavo be `NIhO` cu
    ##       jersi
    ##   .i zo tu'e cu ka'e fanmo pu zo ni'o .a zo .i
    ##   .i zo joi poi se lidne zo coi ne'i zo tu'e cu ka'e jorne lo jufra va'o po'o lo nu zo
    ##       tu'e na lidne
  TEXTS_AGAINST = [
    ".i ni'o mi klama", "ni'o .i mi klama", "ni'o coi ni'o mi klama",
    "ni'o .i mi klama ni'o .i mi klama", "tu'e do .i bo tu'u", "tu'e ni'o .i bo tu'u",
    "coi do .i bo ni'o mi klama", "coi do .i ni'o", "coi do .i ni'o cu klama",
    "tu'e coi do .i ni'o tu'u", "to ni'o .i ni'o", "lu to ni'o .i ni'o li'u",
    "coi do to cu toi .i ni'o", "to coi do to cu toi .i ni'o toi",
  ]
    ## lo selci'a poi pa pagbu be ke'a na ka'e jorne le selci'a poi lidne
  WORDS_LISTED = "coi do .i ni'o je bo"
    ## lo valsi poi ro cmalu selci'a poi selzba fi ke'a cu se cipra
    ##   .i zo coi cu cpacu lo jufra
    ##   .i ro drata valsi cu fendi gi'a jorne lo jufra
  COUNT_LISTED = 5
    ## lo traji be lo te kancu be lo genvla pe pa cmalu selci'a
    ##   .i lo drata selci'a cu nenri ji'a pa kravla
  TEXTS_FITTED = [
    "to le to broda toi", "to nu lu broda .i .i bo", "coi lu pa coi",
    "coi lo prenu to broda ku .i ni'o mi klama", "lu ".repeat(12) & "mi klama cu xamgu",
    "coi ko'a .i to .i ni'o klama",
    "lu coi lu to coi lu cu klama ko'a zo'u ni'o", "lu coi nu to klama ni'o .i to ke klama",
    "coi lu ".repeat(COUNT_NESTS_MORE) & "mi klama cu xamgu",
  ]
    ## lo selci'a poi po'o lo stuzi poi cizra cu mapti le fanmo be lo nenri selci'a
    ##   .i bu'u le pamoi zo'u zo toi cu fanmo le pamoi me zo to
    ##   .i bu'u le pamoi zo'u no valsi cu nenri le remoi me zo to
    ##   .i bu'u le remoi zo'u no valsi cu nenri zo lu
    ##   .i bu'u le cimoi zo'u zo coi cu jersi le fanmo gi'e na ka'e galfi ri
    ##   .i bu'u le vomoi zo'u le jufra poi vasru le kravla cu jorne lo ju'agri
    ##   .i bu'u le xamoi zo'u zo ko'a cu jufra ki'u lo nu zo ni'o cu jersi le kravla
    ##   .i bu'u le zemoi zo'u le romoi zo ni'o cu fanmo le re kravla bu'u pa drata pagbu
    ##   .i bu'u le bimoi zo'u ro sruri be le pamoi me zo to cu nitcu lo valsi poi bavla'i zo ni'o
    ##   .i bu'u le romoi zo'u le genvla pe ro nenri selci'a cu vasru lo gensu'a poi dukse
  TEXTS_ERRED = [
    ("lu mi cu cu klama .i do klama cu xamgu", @[1 .. 4], @[(0, 8)]),
    ("mi klama to lo zarci to ku toi cu xamgu", @[6 .. 6], @[(2, 10)]),
    ("mi klama to mi sutra to ku toi .i do cadzu", @[6 .. 6], @[(2, 11)]),
    ("to mi sutra .i lu mi cu cu klama toi do klama", @[5 .. 8], @[(4, 9)]),
    ("be to ko'a .i ko'a to cu toi", @[6 .. 6], @[(1, 4)]),
    ("na'e to klama to ku toi .i ko'a klama .i klama", @[4 .. 4], @[(1, 10)]),
    ("to mi zarci do tu'e to le ku", @[6 .. 7], @[(0, 4), (4, 8), (5, 8)]),
    ("nu to klama .i li'u .i klama", @[3 .. 4], @[(1, 6)]),
    ("to ke klama to ke'e toi to cu", @[7 .. 7], @[(3, 4), (6, 8)]),
    ("to to cu toi .i ke klama to ke'e toi", @[2 .. 2], @[(7, 8)]),
    ("to klama tu'e .i ni'o", @[0 .. 4], @[(0, 2), (2, 4)]),
    ("lu to le ni'o li'u", @[2 .. 2], @[(1, 3)]),
    ("to cu ni'o to le", @[0 .. 4, 1 .. 1, 4 .. 4], @[(0, 2), (3, 5)]),
    ("ko'a ni'o to tu'e le", @[0 .. 4, 4 .. 4], @[(2, 3), (3, 5)]),
    ("le to klama tu'e klama", @[0 .. 4, 2 .. 4], @[(1, 5), (3, 5)]),
    ("cu to to ko'a ni'o", @[0 .. 4], @[(1, 5), (2, 4)]),
    ("tu'e .i ni'o lu le", @[4 .. 4], @[(0, 2), (3, 5)]),
    ("ni'o to la lu klama to klama toi ni'o", @[8 .. 8], @[(1, 9), (3, 4)]),
    (".i lu klama la lu to klama ni'o to", @[7 .. 8], @[(1, 9), (4, 6), (5, 6), (8, 9)]),
    ("tu'e la to tu'e .i ni'o ko'a", @[0 .. 6, 1 .. 6], @[(0, 1), (2, 7), (3, 5)]),
    ("to lu klama le klama to ku toi za'o klama le to klama toi", @[0 .. 13], @[(1, 7), (5, 6)]),
    (
      "to nu to le ni'o klama klama .i klama ko'a go'a toi", @[1 .. 11, 3 .. 3, 7 .. 10],
      @[(0, 12)]
    ),
    (".i coi ko'a ni'o tu'e ja ja ko'a cu .i", @[5 .. 8], @[(4, 10)]),
    ("tu'e to do .i bo tu'e tu'u .i je tu'e tu'u lu", @[1 .. 11], @[(0, 12), (1, 3), (11, 12)]),
    ("tu'e lu to ni'o .i ni'o", @[0 .. 5], @[(0, 1), (1, 5), (2, 4)]),
    (
      "lu to klama lu cu klama ni'o tu'e nu lu klama li'u .i .i ja tu'e", @[0 .. 15],
      @[(1, 3), (3, 4), (7, 11), (9, 10), (15, 16)]
    ),
    (
      "lu to klama lu lu le to klama ni'o klama ko'a klama vau klama li'u lu cu klama tu'e nu " &
      "lu klama li'u",
      @[1 .. 22, 19 .. 22], @[(0, 23), (1, 15), (4, 13), (6, 11), (15, 16), (18, 23)]
    ),
    ("ko'a tu'e lu ni'o .i bo tu'e", @[0 .. 6, 0 .. 1, 2 .. 6], @[(1, 2), (2, 4), (6, 7)]),
    ("tu'e sei klama je broda do .i je cu", @[0 .. 8], @[(0, 6)]),
    (
      "tu'e to do .i ni'o .i je tu'e tu'e sei do" &
        " .i do".repeat(WORDS_FAR div 2 - 5),
      @[9 .. 10], @[(0, 5), (1, 4), (7, 209), (8, 209)]
    ),
    ("lu to klama ni'o to klama toi .i je to do ni'o li'u", @[11 .. 11], @[(4, 5), (9, 12)]),
    ("tu'e li'u .i noi", @[0 .. 3, 1 .. 1, 2 .. 3], @[(0, 1)]),
    ("lu cu .i tu'e do .i bo", @[0 .. 6, 0 .. 1], @[(0, 1), (3, 5)]),
    ("ni'o to toi ni'o tu'e ni'o .i", @[0 .. 6], @[(4, 5)]),
    (
      ".i tu'e to lu ko'a joi coi coi ni'o .i", @[0 .. 9, 4 .. 7, 8 .. 8],
      @[(1, 2), (2, 10), (3, 10)]
    ),
    ("lu mi klama to lu .i ja ni'o cu ni'o lo nu", @[7 .. 8, 9 .. 11], @[(0, 12), (3, 12), (4, 7)]),
    (
      "coi do li'u lu to klama lu cu klama ni'o to klama .i ni'o .i la lu do klama",
      @[0 .. 18, 13 .. 13], @[(3, 19), (4, 6), (6, 7), (10, 15), (16, 18)]
    ),
    (
      "doi cu'e lu to klama lu cu klama .i klama .i je lu mi klama .i .i je", @[0 .. 17],
      @[(2, 6), (3, 6), (5, 6), (12, 14)]
    ),
  ]
    ## lo selci'a poi vasru su'o srera .e lo kravla poi claxu lo famvla ku'o .e le genvla pe ro
    ##     srera ge'u .e le stuna'u be ro le kravla be'o .e le stuzi poi se lidne le nenri selci'a
    ##     pe ro le kravla
    ##   .i bu'u le remoi zo'u zo toi ka'e fanmo le pamoi me zo to po'o
    ##   .i ba bo le mulno jufra ku'i na mapti le gerna
    ##   .i se ki'u bo zo toi fanmo le jibni
    ##   .i le selci'a poi vasru 209 genvla cu cipra `passed`
    ##   .i le vo selci'a poi lidne le romoi cu cipra `isInner` .e `stops`
    ##   .i bu'u le romoi zo'u ro pagbu poi lidne zo ni'o cu se tcidu za'u re'u
  TEXT_RULE = "ga'o bi'i ga'o .i coi broda .i nai"
    ## lo selci'a poi le javni pe le re nu tcidu cu frica ne'i ke'a
    ##   .i krinu fa lo nu lo cmalu genvla po'o cu sinxa ro pagbu poi lidne le romoi pagbu
  TEXT_TRIED = "lu lu lu cu klama klama li'u ni'o " & "lu ".repeat(8) & "ni'o lu lu lu pa pa " &
    "lu ".repeat(9) & "pa ni'o .i li'u"
    ## lo selci'a poi 22 kravla cu ca'o kalri ne'i ke'a zi'e poi ro nenri selci'a pe ke'a cu ka'e
    ##     fanmo bu'u so'i stuzi
  TEXT_INCOMPLETE = "mi djica lo nu lu do"
    ## lo selci'a poi le sruri pe ke'a cu nitcu lo selbri gi'e penmi no selbri
    ##   .i ki'u la'e di'u ro jufra pe le nenri selci'a cu se troci
  COUNT_SENTENCES = 100  ## lo te kancu be lo jufra poi se jmina `TEXT_INCOMPLETE` .a `TEXT_EARLY`
  TEXT_EARLY = "lu do klama cu xamgu"
    ## lo jufra poi le nenri selci'a pe ke'a cu fanmo pu zo cu
  TEXT_CLOSER = "lu to klama lu cu klama ni'o tu'e nu lu klama li'u"
    ## lo selci'a poi zo li'u pe ke'a cu fanmo le pamoi me zo lu
    ##   .i le jibni me zo lu cu fanmo pu zo klama
  TEXTS_BOUND = [
    "doi cu'e to klama ni'o", "lu lu le to klama ni'o klama mi klama vau klama li'u",
    "tu'e doi cu'e to klama ni'o", "tu'e doi cu'e to klama ni'o .i",
    "tu'e lu to klama lu cu klama ni'o nu lu klama li'u",
    "tu'e lu to klama lu cu klama .i nu lu klama li'u",
    "tu'e lu to klama lu cu klama ni'o lu cu klama li'u",
    "lu to klama lu cu klama ni'o to klama ni'o nu lu klama li'u",
    "lu to klama lu cu klama ni'o to klama ni'o lu vau li'u",
    "tu'e lu lu le to klama .i klama mi klama vau klama li'u .i je",
  ]
    ## lo selci'a poi le bavla'i pagbu .a lo famvla cu galfi le fanmo be lo nenri selci'a pe ke'a
  TEXT_EDGE = "tu'e lu do klama .i .i bo tu'e " & "klama ".repeat(WORDS_FAR - 12) &
      "lu do klama ku"
    ## lo selci'a poi vasru 208 genvla gi'e se to'e curmi bu'u le romoi
  TEXTS_AGAIN = [
    "le nu lu do klama" & " do".repeat(WORDS_FAR - 4) & " cu cu",
    "le nu lu do klama" & " .i do klama".repeat(WORDS_FAR div 3) & " noi",
    "doi cu'e to" & " klama".repeat(WORDS_FAR div 2) & " ni'o cu",
  ]
    ## lo clani selci'a poi se tcidu za'u re'u
  TEXTS_CHANGED = [
    "lu do klama joi mi", "to na sutra", "tu'e to do doi je", "la to klama ni'o tu'e to klama ni'o",
    "lu do klama cu xamgu", "tu'e mi klama .i do cadzu", "mi cusku lu do klama", ".i je tu'e",
    "ni'o tu'e", ".i", "ni'o", "coi ko'a .i to .i ni'o klama", "lu coi nu lu klama",
  ]
    ## lo pagbu be lo cunso selci'a be'o poi so'o valsi pe ke'a cu cenba
  TEXT_JOINED = "lu do klama joi "
    ## lo pagbu be lo jufra be'o poi le nenri selci'a pe ke'a cu fanmo pu zo joi
  TEXT_WIDE = "lu do klama .i " & "klama ".repeat(WORDS_FAR * 2) & ".i do klama cu xamgu"
    ## lo selci'a poi le remoi jufra pe ke'a cu dukse `ITEMS_ENDING_MOST` gi'e fanmo no da
    ##   .i le nenri selci'a cu fanmo ne'i le romoi jufra
  TEXTS_FAR = [
    "to to lu to do toi ni'o .i bo" & " .i do klama".repeat(COUNT_SENTENCES) & " toi",
    "to .i je to" & " klama".repeat(WORDS_FAR) & " .i",
    "mi djica lo nu lu do klama .i mi djica lo nu lu la .djan. cu klama .i mi cusku lu" &
      " .i do klama".repeat(WORDS_FAR),
  ]
    ## lo selci'a poi le fanmo be lo nenri selci'a be ri cu se jdice lo darno valsi
    ##   .i ro me ri dukse `ITEMS_ENDING_MOST`
  TEXTS_DENSE = [
    "doi cu'e to" & " klama".repeat(50) & " ni'o",
    "to" & " .i coi do".repeat(50) & " .i je do klama tu'e",
    "to" & " .i".repeat(WORDS_FAR) & " je do klama tu'e",
    "lu" & " .i coi do".repeat(66) & " .i je do klama cu xamgu",
    "tu'e" & " .i do klama".repeat(64) & " .i la lu do klama ni'o sei klama je broda do .i bo",
    "coi lu .i coi lu .i tu'e la lu " & "do klama ni'o do klama .i ".repeat(34) &
      "do klama .i mi klama .i tu'e coi do joi do vau .i je ko'a zo'u .i ko'a zo'u",
  ]
    ## lo selci'a poi lo mulcmi cu dukse `ITEMS_ENDING_MOST` zi'e poi lo drata selci'a cu ka'e fanmo
    ##     ne'i le romoi pagbu be ke'a
    ##   .i zo ni'o pe le pamoi cu fanmo lo selci'a poi vasru lo jufra po'o
    ##   .i ne'i ro drata le fanmo be le kravla cu se jdice lo darno pagbu
  TEXT_DENSE_REFUSED = "la lu" & " .i coi do".repeat(109) &
    " .i ba bo tu'e sei klama do .i je tu'e mi'e do joi do ni'o tu'e coi do .i je .i tu'e coi do" &
    " .i je .i je coi do joi do vau"
    ## lo selci'a poi simsa gi'e se to'e curmi
  TEXTS_PAST = [
    ("do cu cu " & "lu ".repeat(300) & "do cu cu", 2),
    ("toi lu to klama lu" & " klama".repeat(240) & " to .i tu'e ku noi .i lu mi klama", 0),
    ("lu ".repeat(56) & "do cu cu", 58), ("lu to ".repeat(50) & "do cu cu", 102),
    ("lu ".repeat(1000) & "do cu cu", 1002),
  ]
    ## lo selci'a poi lo tricu .a lo mulcmi cu dukse lo jimte ku'o .e le stuna'u be le srera be ri
    ##   .i le srera cu lidne le stuzi poi dukse gi'a se facki secau lo mulcmi
  TEXTS_ENDED = [
    "lu mi klama to lu .i ja ni'o cu ni'o lo nu",
    "coi do li'u lu to klama lu cu klama ni'o to klama .i ni'o .i la lu do klama",
    "li'u coi do vau ni'o coi lu to" & " .i je do klama".repeat(51) &
      " .i bo mi klama tu'e tu'u ni'o tu'e ja .i je coi do .i je lu to klama lu cu klama",
    "lo nu ni'o tu'e lu to klama lu cu klama ni'o tu'e coi do .i je" & " .i coi do".repeat(68) &
      " ni'o lu do klama cu xamgu ni'o ni'o tu'e to do .i tu'e doi cu'e",
    "ja .i doi cu'e toi ni'o tu'e ko'a zo'u" & " klama".repeat(205) &
      " coi do vau .i lu .i la lu do klama .i ko'a zo'u .i bo coi do joi do vau",
  ]
    ## lo selci'a poi se to'e curmi gi'e vasru so'o selci'a poi no famvla cu fanmo ke'a
    ##   .i ro me ri cu pu frica le mulcmi ne'i pa nu cipra pe `solve` .e `settleAnew`
  TEXTS_EDITED = [
    ("cu .i tu'e to la sei ni'o ni'o", "cu .i tu'e to la sei ni'o ni'o .i"),
    (
      ".i .i sei joi do .i to ni'o .i cu je ja ni'o zo'u lu lu",
      ".i .i sei joi do .i to ni'o .i cu je ja ni'o zo'u toi lu"
    ),
  ]
    ## lo selci'a .e lo cnino selci'a poi lo nu pa valsi cu se ciska cu rinka lo nu le pamoi cu
    ##     binxo ke'a
    ##   .i le cnino valsi cu galfi le fanmo be lo purci jufra
  TEXT_INNER = "mi djica lo nu to do "
    ## lo pagbu be lo jufra be'o poi le nenri selci'a pe ke'a na ka'e fanmo pu le bavla'i pagbu
  TEXT_CLOSED = "tu'e pu .i joi tu'u"
    ## lo selci'a poi le srera pe ke'a cu lidne zo tu'u
  TEXTS_TUHE = [("tu'e to do .i je ni'o tu'u", 5), ("tu'e lu klama .i bo .i je bo tu'u", 7)]
    ## lo selci'a poi zo tu'u cu fanmo ke'a ku'o .e le stuna'u be le srera to `#2308` toi
  TEXT_MOVED = "lu coi nu lu klama lu ko'a .i ko'a klama ni'o"
    ## lo selci'a poi le nu to'e curmi le ci moi be lo jufra pe ke'a cu cenba le fanmo pe le pamoi
  TEXTS_REACHED = [
    ("ko'a pu to zo'u gi'e ja", 4, 4), ("le nu lu do klama cu melbi noi", 8, 8),
    ("mi nelci be to lu do klama bei ti ge", 10, 10),
    ("to tu'e ja ja", 3, 3), ("ko'a .i tu'e .i ja .i ni'o", 7, 7),
    ("lu re cu nanmu li'u prami do soi vo'a", 2, 4),
    (
      "to tu'e lu klama lu bo li'u tu'u" & " .i do klama".repeat(4 * COUNT_SENTENCES) &
        " .i do cu cu ni'o .i",
      5, 5
    ),
    ("lu la lu do klama li'u .i cu", 7, 7),
    ("lu cusku la lu .em. mi klama li'u ni'o mi cu cu", 11, 11),
  ]
    ## lo selci'a poi to'e se curmi ku'o .e `ReadingGrammar.at` .e `reach`
    ##   .i ne'i le pamoi be lo xa selci'a le valsi poi cfari le srera cu nenri le kravla
    ##   .i ku'i le nenri selci'a ka'e fanmo pu le valsi
    ##   .i zo li'u ne'i le xamoi selci'a cu fanmo le kravla
    ##   .i le mulcmi pe le clani selci'a cu dukse `ITEMS_WHOLE_MOST`
    ##   .i zo li'u ne'i le romoi be lo re selci'a cu fanmo le bartu me zo lu to `#2305` toi
  COUNTS_PARTS_LETTER = [(COUNT_SENTENCES, 2), (2 * COUNT_SENTENCES, 2)]
    ## lo te kancu be lo jufra pe pa selci'a be'o .e lo jimte be lo te kancu be lo porsi poi le
    ##     gerna cu tcidu ke'a va'o lo nu pa jufra cu cenba
    ##   .i le jufra cu se tcidu ta'i lo nu sepli gi'e se tcidu fi'o kansa le sruri
  WORDS_ENDED = [
    "klama", "klama", "ko'a", "to", "to", "lu", ".i", ".i", "na'e", "le", "cu", "ni'o", "la", "coi",
    "tu'e",
  ]
    ## lo valsi poi lo cunso selci'a cu selzba fi ke'a ca lo nu cipra le stuzi be lo fanmo
  WORDS_CHANGED = @WORDS_ENDED & @["li'u", "toi", "tu'u", "joi", "je", "nu", "doi", "cu'e", "vau"]
    ## lo valsi poi basti lo drata ne'i lo cunso selci'a
  COUNT_CHANGED = 1000  ## lo te kancu be lo cunso selci'a poi so'o valsi pe ke'a cu cenba
  COUNT_CHANGED_LEAST = 200
    ## lo dzijimte be lo te kancu be lo se curmi .e lo te kancu be lo se to'e curmi
  LENGTHS_ENDED = 6 .. 9
    ## lo te kancu be lo valsi pe pa cunso selci'a
    ##   .i pa tordu selci'a na ka'e vasru re kravla .e ci jufra
    ##   .i lo te kancu be lo stuzi be lo fanmo be lo clani selci'a cu mutce zenba
  COUNT_ENDED = 1500
    ## lo te kancu be lo cunso selci'a poi ro stuzi be lo fanmo be ke'a cu se troci
  COUNT_ENDED_LEAST = 100
    ## lo dzijimte be lo te kancu be lo cunso selci'a poi le gerna cu curmi ke'a zi'e poi lo kravla
    ##     cu nenri ke'a to `Article IX.3` toi
  TEXTS_WHOLE = [
    "to klama lu ko'a .i .i ja .i ko'a ni'o", "klama ni'o to klama to to klama klama .i .i ni'o",
    "to ni'o ko'a .i to .i to ko'a .i ja .i ko'a ni'o",
    "to .i to ko'a .i ja .i .i klama .i .i ni'o",
    ".i ko'a to .i .i ni'o to to .i lu to lu ko'a .i ni'o",
    "la to klama klama .i tu'e lu lu to to tu'e klama .i ni'o",
    "la lu klama joi to joi klama .i coi lu to to .i joi",
    "lu ni'o ko'a ni'o to ja lu .i .i to to lu ni'o .i ni'o",
    "to ni'o klama to tu'e ja to klama ni'o to ja",
    "to .i klama ni'o klama to klama .i .i ja .i to ja ni'o ja",
    "to klama lu lu ko'a ko'a .i ja klama ni'o .i klama",
    "to klama ja to klama ni'o", "to ko'a ni'o to lu klama ni'o", "to la to klama to klama ni'o",
    "to lu li'u .i ko'a zo'u lu klama ni'o na ko'a", "tu'e lu ko'a .i ja",
    "tu'e tu'e ni'o .i .i ja tu'e tu'e", "ni'o tu'e ni'o to tu'e tu'e tu'u ko'a klama klama tu'u",
    "coi nu lu klama lu klama ni'o", "coi nu lu klama lu ko'a .i ko'a klama ni'o",
    "lu to klama lu cu klama ni'o to klama ni'o nu lu" & " .i do klama".repeat(WORDS_FAR div 3) &
      " klama li'u",
  ]
    ## lo selci'a poi lo fanmo be lo nenri selci'a cu zvati lo pagbu poi na jibni lo valsi poi le
    ##     gerna cu to'e curmi ke'a
    ##   .i le 11 moi po'o cu se to'e curmi
  PIECES_WHOLE = [
    "ko'a klama", "ko'a klama", ".i", ".i", "ni'o", "ko'a le nu lu", "ko'a le nu to", "to", "lu",
    "coi lu", "coi", "tu'e", "ko'a cu cu klama", "cu klama", "klama", "klama", "ko'a", "coi ko'a",
    "joi", ".i ni'o", "ko'a zo'u", "le nu lu ko'a klama .i", "lu ko'a .i ko'a klama ni'o",
    "lu ko'a klama cu klama .i", "nu lu klama", "le",
  ]
    ## lo pagbu be lo jufra be'o poi lo cunso selci'a cu selzba fi ke'a
    ##   .i lo fanmo pe lo selci'a poi selzba fi pa valsi cu cafne cuntu'i simsa
  LENGTHS_PIECES = 2 .. 9  ## lo te kancu be lo pagbu pe pa cunso selci'a
  COUNT_WHOLE = 6000  ## lo te kancu be lo cunso selci'a poi pa mulcmi cu cipra ke'a
  LENGTHS_WHOLE = 6 .. 14
    ## lo te kancu be lo valsi pe pa cunso selci'a poi pa mulcmi cu cipra ke'a
    ##   .i lo te kancu be lo nu troci ro stuzi cu dukse va'o lo nu za'u 9 valsi cu zvati
  COUNT_WHOLE_LEAST = 150
    ## lo dzijimte be lo te kancu be lo cunso selci'a poi le gerna cu curmi ke'a zi'e poi lo kravla
    ##     cu claxu lo famvla ne'i ke'a to `Article IX.3` toi
  COUNT_STOPPED = 2000  ## lo te kancu be lo cunso selci'a poi re genvla pe ke'a cu basti simxu
  COUNT_STOPPED_LEAST = 150
    ## lo dzijimte be lo te kancu be lo cunso selci'a poi vasru lo srera .e lo kravla to
    ##     `Article IX.3` toi
  COUNT_EARLY_LEAST = 12
    ## lo dzijimte be lo te kancu be lo cunso selci'a poi pa kravla cu fanmo pu le fanmo be ke'a to
    ##     `Article IX.3` toi
  COUNT_REFUSED_LEAST = 100
    ## lo dzijimte be lo te kancu be lo cunso selci'a poi le gerna cu to'e curmi ke'a zi'e poi ro
    ##     kravla pe ke'a cu ponse lo famvla to `Article IX.3` toi
  WORDS_REFUSED = "mi cu cu klama"  ## lo jufra poi no nu fanmo cu cikre ke'a
  COUNT_QUOTES = 200  ## lo te kancu be lo cunso nu sitna poi pa jufra be ke'a cu se to'e curmi
  WORDS_NESTED_MOST = 60  ## lo rairterkancu be lo genvla pe pa cunso selci'a
  COUNT_LONG = 160
    ## lo te kancu be lo jufra pe pa nu sitna poi lo te kancu be lo genvla pe ke'a cu zmadu
    ##     `TERMINALS_KEPT_MOST`
  COUNT_EDITS_LONG = 5  ## lo te kancu be lo nu galfi pa jufra pe le nu sitna
  STRIDE_SWEPT = 5  ## lo te kancu be lo cunso selci'a poi jbini re nu `sweep` cu vimcu lo jalge
  COUNT_CHAINS = 400  ## lo te kancu be lo cunso selci'a poi jibni `DEPTH_MOST`
  COUNT_CHAINS_LEAST = 10
    ## lo dzijimte be lo te kancu be lo selci'a poi dukse fi `DEPTH_MOST` ku'o .e lo te kancu be lo
    ##     selci'a poi na dukse to `Article IX.3` toi
  WORDS_DIGITS = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"]
    ## lo cmavo pe `PA` poi sinxa lo lerfu pe `0` bi'o `9` to `CLL 18.2` toi
  COUNT_PA = 46
    ## lo te kancu be lo cmavo pe `PA` ne'i le liste pe `cmavo.nim`
  COUNT_HELD_LEAST = 2100
    ## lo dzijimte be lo te kancu be lo selcmi poi lo valsi pe `PA` .a lo lerfu valsi cu se lidne
    ##     ke'a zi'e poi le flalu pe lo nu fanta cu tcidu ke'a to `Article IX.3` toi
  WORDS_BU = [".abu", "slaka bu"]  ## lo lerfu valsi poi zo bu cu lidne ke'a to `CLL 17.4` toi
  COUNT_BY = 27  ## lo te kancu be lo cmavo pe `BY` ne'i le liste pe `cmavo.nim`
  SELMAHO_JOINING = [Selmaho.Pa, Selmaho.By, Selmaho.Bu, Selmaho.Lau, Selmaho.Tei]
    ## lo selma'o be lo valsi poi ka'e jorne lo namcu .a lo lerfu porsi poi lidne ke'a
    ##   .i ro valsi pe `PA` .e ro lerfu valsi cu cfari pa cmima to le javni pe li 812 .e li 817
    ##       .e li 987 toi
  TEXTS_FIRST = [
    ("lu go'i sei la", 4, 1, false), ("lu le nanmu cu klama le zarci le", 8, 1, false),
    ("lu lu lu mi klama lo", 6, 1, false), ("to mi klama lo", 4, 1, false),
    ("lu do do cu cu klama", 4, 1, false),
    ("mi cusku lu do klama .i do cu cu klama", 8, 3, false),
    ("lu mi nelci lo nu ko'a", 6, 1, true), ("to mi djica lo nu do", 6, 1, true),
    ("lu le nanmu ku ku klama", 4, 1, true), ("lu mi klama .i lo nu ko'a", 7, 3, true),
    ("to do klama ni'o mi djica lo nu do ni'o do", 9, 3, true),
    ("lu mi klama .i mi cusku lu lo nu ko'a li'u .i do klama", 10, 5, true),
    (
      "lu mi klama ni'o lo do cusku be to ko'a klama je citka be'o cu barda ni'o mi klama", 13, 2,
      true,
    ),
  ]
    ## lo selci'a poi pa kravla pe ke'a cu ca'o kalri gi'e sisti bu'u lo genvla poi no fanmo cu
    ##     cikre ke'a ku'o .e le stuna'u pe le genvla ku'o .e lo te kancu be lo pagbu poi se tcidu
    ##   .i le romoi cmima cu jdice lo du'u xu kau le genvla ka'e bavla'i le purci
    ##   .i va'o lo nu na ka'e go'i kei no mulcmi cu nitcu to `isFitting` toi
  TEXTS_LAST = [
    "lu le nanmu cu klama le zarci .i lo nu ko'a", "to do tavla mi le zarci ni'o mi djica lo nu do",
  ]
    ## lo selci'a poi simsa gi'e vasru lo jufra poi lidne le srera gi'e sisti bu'u le fanmo be ke'a
  TEXTS_STOPPED = [
    "tu'e .i .i ni'o tu'e cu", "ni'o tu'e ni'o .i tu'e toi",
    "lu .i doi ko'a ni'o ko'a to cu toi klama li'u",
    "coi tu'e tu'e ni'o .i tu'e tu'e li'u ko'a coi", "doi ko'a .i ni'o lu ko'a ni'o toi",
    ".i doi ko'a doi ni'o lu coi ni'o cu cu", "lu ni'o coi klama .i coi lu doi to cu",
    ".i coi ko'a ni'o cu ko'a klama to .djan. .i", "ni'o doi ni'o to be to .i tu'u nu .i",
    "tu'e klama li'u toi le tu'u tu'e li'u nu toi",
    "to ko'a .i bo ni'o tu'u tu'u to ni'o bo be ko'a",
    "lu tu'e ja to cu bo ni'o nu be cu", "tu'e lu tu'e to nu toi .djan.",
    "lu ko'a lu cu ja li'u klama joi", "tu'e ni'o coi ni'o to cu", "tu'e ni'o doi ni'o to li'u",
    "tu'e ni'o coi ko'a .i toi lu ni'o", "tu'e ni'o .i to .i ni'o lu",
    "tu'e ni'o .i to .i ni'o tu'e",
    "klama ni'o to lu nu", "lu .i ni'o to tu'e .i le lu doi", "to ko'a ni'o .i coi cu to lu be",
    "tu'e ni'o .i tu'e .djan. li'u ni'o to klama",
  ]
    ## lo selci'a poi lo nu sisti bu'u le pamoi srera cu ka'e cusku lo drata srera ne'i ke'a
    ##   .i ro le selci'a cu vasru pa kravla poi ca'o kalri .e lo pagbu poi vasru no jufra
  WORDS_LACKING =
    "lu to tu'e .i .i ni'o ni'o klama ko'a cu le coi doi nu ja joi bo li'u toi tu'u .djan. be"
    ## lo valsi poi lo cunso selci'a cu selzba fi ke'a
  LENGTHS_LACKING = 4 .. 12  ## lo te kancu be lo valsi pe lo cunso selci'a
  COUNT_LACKING = 9000  ## lo te kancu be lo cunso selci'a poi re nu sisku cu se karbi fi ke'a
  COUNT_LACKING_LEAST = 1900
    ## lo dzijimte be lo te kancu be lo selci'a poi le genturfa'i cu sisti secau lo nu sisku
  COUNT_SEARCHED_LEAST = 2100
    ## lo dzijimte be lo te kancu be lo selci'a poi le genturfa'i cu sisti ba lo nu sisku
  COUNT_CHARTS_KEPT = 4000
    ## lo te kancu be lo selci'a poi pa mulcmi poi stali cu tcidu ke'a to `readTree` toi
  COUNT_NEXTS_LEAST = 2500  ## lo dzijimte be lo te kancu be lo remei be lo genvla poi se cipra
  COUNT_NEXTS_REFUSED_LEAST = 5900
    ## lo dzijimte be lo te kancu be lo remei be lo genvla poi no selci'a cu curmi lo nu ke'a lamji



#[ ni'o ni'o ni'o lo tcidu ]#

func countItems(chart: Chart): int =
  ## kancu ro cmima be ro selcmi pe `chart`
  privateAccess(Chart)
  for items in chart.sets: result += items.len



func occurrencesRead(text: string): seq[Occurrence] =
  ## tcidu lo porsi be lo valsi gi'e liste le valsi
  ##   .i lo porsi be lo valsi pe ro mupli pe `CLL` cu se tcidu ro roi
  let reading = text.readStream
  doAssert reading.is_read, "le porsi be lo valsi pe le mupli cu bilga lo ka se tcidu .i ku'i `" &
      text & "`"
  reading.occurrences


func readingRead(text: string): ReadingGrammar =
  ## tcidu lo valsi pe lo porsi be lo valsi ta'i lo genvla
  ##   .i tcidu le genvla ja'i le gerna pe `CLL 21.1`
  var terminals: seq[Terminal]
  for occurrence in text.occurrencesRead:
    let terminal = occurrence.reading.toTerminal
    doAssert terminal.isSome, "ro valsi pe le mupli cu bilga lo ka genvla .i ku'i `" &
        occurrence.text & "`"
    terminals.add terminal.get
  terminals.readGrammar


func treeRead(text: string): Option[Node] =
  ## tcidu lo selci'a ja'i le gerna gi'e dunda le tricu pe le selci'a
  ##   .i va'o lo nu le gerna cu to'e curmi le selci'a kei dunda no da
  let reading = text.readingRead
  if reading.is_read: some(reading.tree) else: none(Node)


func terminalsStream(text: string): Option[seq[Terminal]] =
  ## dunda ro valsi pe lo porsi be lo valsi pe le selci'a ta'i lo genvla
  ##   .i va'o lo nu lo porsi be lo valsi cu se to'e curmi kei .a lo nu pa valsi cu vasru no genvla
  ##       kei dunda no da
  let stream = text.readStream
  if not stream.is_read: return none(seq[Terminal])
  var terminals: seq[Terminal]
  for occurrence in stream.occurrences:
    let terminal = occurrence.reading.toTerminal
    if terminal.isNone: return none(seq[Terminal])
    terminals.add terminal.get
  some(terminals)


func terminalsRead(text: string): Option[seq[Terminal]] =
  ## dunda le genvla poi `readText` ralte ke'a ku'o va'o lo nu le selci'a cu se tcidu
  ##   .i va'o lo drata ku dunda ro valsi pe le porsi be lo valsi
  let reading = text.readText
  if reading.is_read: some(reading.units.mapIt(it.terminal)) else: text.terminalsStream


func partsRead(text: string): Option[seq[Slice[int]]] =
  ## tcidu le genvla pe le selci'a gi'e dunda ro pagbu poi le nu tcidu ro pagbu cu katna le selci'a
  ##     fi ke'a
  let
    terminals = text.terminalsRead.get
    split = terminals.toParts(0, terminals.len)
  some(split.parts)


func isCutting(text: string): bool =
  ## jdice lo du'u xu kau lo porsi be lo valsi pe le selci'a cu vasru pa cmima be `CUTTING`
  ##   .i le valsi cu se tcidu ja'i lo tarmi be vo'a po'o pu lo nu le gerna cu tcidu
  let stream = text.readStream
  stream.is_read and stream.occurrences.anyIt(
    it.reading.toTerminal.isSome and it.reading.toTerminal.get.isAmong(CUTTING)
  )


func textJoined(): string =
  ## zbasu pa selci'a lo ju'agri poi se tcidu ba zo ni'o zi'e pe le prosa po'u `lo jbobau`
  ##   .i lo sinxa be lo ju'agri .a lo jufra be'o poi krasi le ju'agri cu selvi'u
  ##   .i zo ni'o zvati lo jbini be ro boi remei be lo lamji ju'agri
  ##
  ## ni'o le 23moi ju'agri pe le prosa cu selfa'o zo tu'e
  ##   .i le 29moi ju'agri cu vasru zo tu'u po'o gi'e na se tcidu
  ##   .i se ki'u bo zo tu'e cu ca'o kalri vi le fanmo be le selci'a
  var paragraphs: seq[string]
  for paragraph in PARAGRAPHS_WIKIPEDIA:
    if paragraph.article != "lo jbobau" or paragraph.verdict.len > 0: continue
    var text = paragraph.text
    for mark in ["ni'o ", ".i ", "i "]:
      if text.startsWith(mark): text = text[mark.len .. ^1]
    if ("ni'o " & text).readText.is_read: paragraphs.add text
  paragraphs.join(" ni'o ")


func refusalRead(text: string): Option[(int, string)] =
  ## tcidu lo selci'a ja'i le gerna gi'e dunda le stuzi .e le javni vu'o poi to'e curmi le selci'a
  ##   .i va'o lo nu le gerna cu tcidu le selci'a kei dunda no da
  let reading = text.readingRead
  if reading.is_read: none((int, string)) else: some((reading.at, reading.rule))


func leaves(node: Node): seq[int] =
  ## liste lo stuna'u pe ro genvla poi selvau le jgena ku'o ja'i le porsi pe le tricu
  if node.is_terminal: return @[node.at]
  for child in node.children: result.add child.leaves


func leavesParts(terminals: openArray[Terminal]): seq[int] =
  ## liste le stuna'u pe ro genvla pe ro jgena poi `readGrammarParts` dunda ke'a
  ##   .i pa genvla poi zvati re jgena cu rapli
  for part in terminals.readGrammarParts.parts: result.add part.leaves


func spans(node: Node, rule: string): seq[Slice[int]] =
  ## liste lo selku'e be ro jgena pe `rule` be'o poi vasru su'o re valsi ku'o ja'i lo porsi be lo nu
  ##     le jgena cu cfari
  if node.is_terminal: return
  let leaves = node.leaves
  if node.rule == rule and leaves.len >= 2: result.add leaves[0] .. leaves[^1]
  for child in node.children: result.add child.spans(rule)


func spansRead(text, rule: string): seq[Slice[int]] =
  ## tcidu lo selci'a ja'i le gerna gi'e liste lo selku'e be ro jgena pe `rule` be'o poi vasru su'o
  ##     re valsi
  let tree = text.treeRead
  doAssert tree.isSome, "le gerna cu bilga lo ka tcidu le mupli .i ku'i `" & text & "`"
  tree.get.spans(rule)


func numbers(node: Node): seq[Slice[int]] =
  ## liste lo selku'e be ro jgena pe `number` ja'i le porsi pe le tricu
  ##   .i le jgena cu ka'e vasru pa valsi po'o
  if node.is_terminal: return
  if node.rule == "number": return @[node.leaves[0] .. node.leaves[^1]]
  for child in node.children: result.add child.numbers


func numbersRead(text: string): seq[Slice[int]] =
  ## tcidu lo selci'a ja'i le gerna gi'e liste lo selku'e be ro jgena pe `number`
  let tree = text.treeRead
  doAssert tree.isSome, "le gerna cu bilga lo ka tcidu le mupli .i ku'i `" & text & "`"
  tree.get.numbers


func runs(node: Node): seq[Slice[int]] =
  ## liste lo selku'e be ro jgena pe `number` .a `lerfu-string` ja'i le porsi pe le tricu
  ##   .i le jgena cu ka'e vasru pa valsi po'o
  ##   .i lo jgena poi pagbu lo drata jgena pe le re javni cu na se liste
  if node.is_terminal: return
  if node.rule in ["number", "lerfu-string"]: return @[node.leaves[0] .. node.leaves[^1]]
  for child in node.children: result.add child.runs


func runsRead(text: string): seq[Slice[int]] =
  ## tcidu lo selci'a sepi'o `readText` gi'e liste lo selku'e be ro jgena pe `number` .a
  ##     `lerfu-string`
  ##   .i `readText` jorne ro valsi .e zo bu poi lidne ke'a ku'o lo lerfu valsi to `CLL 17.4` toi
  let reading = text.readText
  doAssert reading.is_read, "le mupli cu bilga lo ka se tcidu .i ku'i `" & text & "`"
  reading.tree.runs


func isJoining(terminal: Terminal): bool =
  ## jdice lo du'u xu kau le genvla cu cmima `SELMAHO_JOINING`
  SELMAHO_JOINING.anyIt(it.toTerminal == terminal)


func shape(node: Node, words: openArray[string], dropped: openArray[int]): string =
  ## ciska le tricu ta'i lo javni noi vasru lo valsi
  ##   .i lo valsi pe `dropped` na selci'a
  if node.is_terminal: return (if node.at in dropped: "" else: words[node.at])
  let parts = node.children.mapIt(it.shape(words, dropped)).filterIt(it.len > 0)
  node.rule & "(" & parts.join(" ") & ")"


func shape(node: Node, first = 0): string =
  ## ciska le tricu ta'i lo namcu pe lo javni noi vasru lo stuna'u pe lo genvla
  ##   .i `first` cu du le stuna'u poi se ciska ta'i li 0
  if node.is_terminal: return $(node.at - first)
  $node.number & "(" & node.children.mapIt(it.shape(first)).join(" ") & ")"


func errors(node: Node): seq[Node] =
  ## liste ro srejge ne'i le tricu
  if node.is_terminal: return
  if node.stop.isSome: result.add node
  for child in node.children: result.add child.errors


func siblingsAt(node: Node, at: int): seq[Node] =
  ## dunda ro jgena poi panzi le mamta be le genvla pe `at`
  if node.is_terminal: return
  if node.children.anyIt(it.is_terminal and it.at == at): return node.children
  for child in node.children:
    result = child.siblingsAt(at)
    if result.len > 0: return


func readWhole(chart: var Chart, terminals: openArray[Terminal]): ReadingGrammar =
  ## tcidu lo genvla ta'i pa nu tcidu
  var trees: seq[Node]
  result = chart.readWhole(terminals, trees)
  if result.is_read: result.tree = trees[0]


func readWhole(terminals: openArray[Terminal]): ReadingGrammar =
  ## tcidu lo genvla pe le selci'a sepi'o lo mulcmi poi cnino
  var chart: Chart
  chart.readWhole(terminals)


func islands(chart: var Chart, terminals: openArray[Terminal]): seq[Node] =
  ## gacri ro genvla ta'i lo nu `addIslands` gacri
  result.addIslands(chart, terminals, 0, terminals.len)


func remains(
    chart: var Chart, reading: ReadingGrammar, terminals: openArray[Terminal]
): seq[Node] =
  ## gacri ro genvla ta'i lo nu `addRemains` gacri
  result.addRemains(chart, reading, terminals, 0 .. terminals.high)


func marked(charts: var ChartsKept, terminals: openArray[Terminal], part: Slice[int]): Node =
  ## dunda le tricu .a le srejge pe pa pagbu ta'i lo nu `markPart` zbasu
  result = Node(is_terminal: false, number: 0)
  var marks: Marks
  charts.markPart(
    terminals, Joint.Empty, part, part.a, is_kept = false, is_joining = false, result, marks
  )


func countKept(terminals: openArray[Terminal], reading: ReadingGrammar): int =
  ## kancu lo genvla poi lo mulcmi cu ralte ke'a ba lo nu tcidu ro genvla
  ##   .i va'o lo nu to'e curmi kei le mulcmi cu ralte no genvla poi se lidne le stistu to
  ##       `openLast` toi
  if reading.is_read: terminals.len else: reading.at


func countFilled(previous, step: openArray[Terminal], count_kept: int): int =
  ## kancu lo selcmi poi `fillSets` cu bilga lo ka tisna ke'a ba lo nu tcidu `previous`
  ##   .i `count_kept` cu te kancu lo genvla poi le mulcmi cu ralte ke'a
  ##   .i pa selcmi cu nitcu lo genvla poi lidne le selcmi ku'o .e le bavla'i genvla
  ##   .i se ki'u bo le selcmi poi lidne le pamoi genvla poi cenba cu se tisna ji'a
  var same = 0  # lo te kancu be lo genvla poi stali
  while same < min(count_kept, step.len) and previous[same] == step[same]: inc same
  if same == step.len and same == count_kept: 0 else: step.len + 1 - same


func countEmpty(terminals: openArray[Terminal], reading: ReadingGrammar): int =
  ## kancu lo kunti selcmi poi `fillSets` na tisna ke'a ba lo nu tcidu ro genvla
  ##   .i le fancu cu fanmo bu'u le pamoi kunti selcmi
  ##   .i le selcmi cu se lidne le genvla poi na ka'e se tcidu
  ##   .i va'o lo nu le pamoi genvla na ka'e se tcidu kei le pamoi selcmi cu kunti
  if reading.is_read: 0
  elif reading.at == 0: terminals.len
  else: max(terminals.len - 1 - reading.at, 0)


func shape(reading: ReadingGrammar): string =
  ## ciska le se tcidu ta'i lo lerpoi
  ##   .i va'o lo nu le selci'a cu se tcidu kei ciska le tricu ta'i lo nu `shape` ciska
  ##   .i va'o lo drata ku ciska le stuzi .e le javni pe le nu to'e curmi
  if reading.is_read: reading.tree.shape else: "refused " & $reading.at & " " & reading.rule


func addEnds(node: Node, terminals: openArray[Terminal], ends: var seq[(int, int)]) =
  ## liste ro kravla poi no famvla poi se ciska cu fanmo ke'a ku'o .e le stuzi poi se lidne le nenri
  ##     selci'a
  if node.is_terminal: return
  for child in node.children:
    if child.is_terminal:
      let k = OPENERS.mapIt(it.toTerminal).find(terminals[child.at])
      if k >= 0 and not node.children.anyIt(
        it.is_terminal and terminals[it.at] == CLOSERS[k].toTerminal
      ): ends.add (child.at, node.leaves[^1] + 1)
    else: child.addEnds(terminals, ends)


func shapeClosed(tree: Node, terminals: openArray[Terminal]): string =
  ## tcidu le mulselci'a pa roi ta'i lo nu ro famvla cu se ciska bu'u lo stuzi poi `tree` jarco ke'a
  ##     kei gi'e ciska le se tcidu secau ro famvla poi se jmina
  ##   .i no nenri selci'a cu se tcidu ta'i lo nu sepli
  var
    ends: seq[(int, int)]
    closed: seq[Terminal]
    places: seq[int]  # le stuna'u pe ro genvla .a li -1
  tree.addEnds(terminals, ends)
  for i in 0 .. terminals.len:
    for k in countdown(ends.high, 0):  # le nenri kravla cu fanmo pu le sruri
      if ends[k][1] != i: continue
      closed.add TERMINAL_END
      places.add -1
    if i == terminals.len: break
    closed.add terminals[i]
    places.add i
  let reading = closed.readWhole
  func shapePlaced(node: Node): string =
    ## ciska le tricu secau ro famvla poi se jmina
    if node.is_terminal: return (if places[node.at] < 0: "" else: $places[node.at])
    $node.number & "(" & node.children.mapIt(it.shapePlaced).filterIt(it.len > 0).join(" ") & ")"
  if reading.is_read: reading.tree.shapePlaced else: "refused"


func endsLatest(
    chart: var Chart, terminals: openArray[Terminal], closed: seq[Terminal] = @[],
    opened: seq[int] = @[], ends: seq[(int, int)] = @[], at = 0
): Option[seq[(int, int)]] =
  ## troci ro stuzi be lo fanmo be ro kravla gi'e dunda le pamoi poi le gerna cu curmi ke'a
  ##   .i bu'u ro genvla lo nu so'u selci'a cu fanmo cu se troci pu lo nu so'i selci'a cu fanmo
  ##   .i se ki'u bo pa selci'a cu fanmo pu pa genvla va'o po'o lo nu le gerna cu to'e curmi lo nu
  ##       le genvla cu nenri le selci'a
  ##   .i ro nu troci cu tcidu le mulselci'a pa roi
  ##   .i va'o lo nu le gerna cu to'e curmi ro stuzi kei dunda no da
  ##
  ## ni'o `closed` cu vasru ro genvla poi lidne `at` ku'o .e pa famvla ta'i ro cmima be `ends`
  ##   .i `opened` cu liste ro kravla poi ca'o kalri
  ##   .i `chart` cu ralte lo selcmi pe lo genvla poi re nu troci cu cfari ke'a
  if at == terminals.len:
    var trees: seq[Node]
    if chart.readWhole(closed & newSeqWith(opened.len, TERMINAL_END), trees).is_read:
      result = some((ends & opened.mapIt((it, at))).sorted)
    return
  for count in 0 .. opened.len:
    var inner = opened[0 ..< opened.len - count]
    let ending = opened[inner.len .. ^1].mapIt((it, at))
    if terminals[at] in OPENERS.mapIt(it.toTerminal): inner.add at
    result = chart.endsLatest(
      terminals, closed & newSeqWith(count, TERMINAL_END) & terminals[at], inner, ends & ending,
      at + 1
    )
    if result.isSome: return


func refusalStrict(charts: var ChartsKept, terminals: openArray[Terminal]): string =
  ## ciska le pamoi srera ta'i lo nu `readTree` cu tcidu
  ##   .i va'o lo nu le gerna cu curmi kei ciska no da
  ##   .i va'o lo nu `charts.is_bare` na jetnu kei ro fanmo cu se sisku
  privateAccess(Marked)
  privateAccess(ReadingGrammar)
  var marked = charts.mark(terminals, is_strict = true, is_joining = true)
  if marked.clash.isSome: marked.refused.note(marked.clash.get)
  if marked.refused.isNone: return
  let refusal = marked.refused.get
  if refusal.is_deep: return "deep"
  [
    $refusal.at, refusal.rule, $refusal.opened, $refusal.expected.mapIt($it), $refusal.wanted,
  ].join(" ")


func isOuterTuhe(terminals: openArray[Terminal], ends: seq[(int, int)]): bool =
  ## jdice lo du'u xu kau zo tu'e poi no da fanmo cu nenri no drata kravla
  for (opener, at) in ends:
    if terminals[opener] == Selmaho.Tuhe.toTerminal and
        not ends.anyIt(it[0] < opener and it[1] > opener): return true


func isAfterBlank(terminals: openArray[Terminal], at: int): bool =
  ## jdice lo du'u xu kau le pagbu poi lidne `at` cu vasru no jufra
  ##   .i lo jufra poi no da ciska ke'a ka'e jersi po'o le pagbu poi go'i
  var start = at
  while start > 0 and terminals[start - 1] notin OPENERS.mapIt(it.toTerminal):
    dec start
    if terminals[start].isAmong({Selmaho.I, Selmaho.Niho}): break
  start < at and (terminals[start ..< at] & TERMINAL_STATEMENT).readWhole.is_read


func spansBroken(node: Node): seq[Slice[int]] =
  ## liste ro selku'e be lo jufra poi le gerna cu to'e curmi ke'a zi'e poi nenri no drata go'i
  if node.is_terminal: return
  if node.stop.isSome: return @[node.leaves[0] .. node.leaves[^1]]
  for child in node.children: result.add child.spansBroken


func isLawful(terminals: openArray[Terminal], span: Slice[int]): bool =
  ## jdice lo du'u xu kau lo jufra poi no da ciska ke'a ka'e basti le srera secau lo nu galfi lo
  ##     sruri
  ##   .i na go'i va'o lo nu le srera cu vasru no drata be lo cmavo be `I` be'o .a lo cmavo be
  ##       `NIhO`
  ##   .i ji'a na go'i va'o lo nu le pagbu poi lidne le srera cu vasru no jufra
  not terminals[span].allIt(it.isAmong({Selmaho.I, Selmaho.Niho})) and
    not terminals.isAfterBlank(span.a)


func toRepaired(
    terminals: openArray[Terminal], spans: seq[Slice[int]]
): tuple[terminals: seq[Terminal], starts: seq[int]] =
  ## basti ro srera pa jufra poi no da ciska ke'a
  ##   .i `starts` cu dunda le pamoi genvla poi ro cmima be `terminals` cu basti ke'a
  var at = 0
  while at < terminals.len:
    let
      k = spans.mapIt(it.a).find(at)
      is_joint = terminals[at].isAmong({Selmaho.I, Selmaho.Niho})
    if k < 0 or is_joint:
      result.terminals.add terminals[at]
      result.starts.add at
    if k >= 0:
      result.terminals.add TERMINAL_STATEMENT
      result.starts.add at + ord(is_joint)
    at = (if k < 0: at + 1 else: spans[k].b + 1)
  result.starts.add terminals.len


func isBalanced(terminals: openArray[Terminal]): bool =
  ## jdice lo du'u xu kau ro kravla cu ponse lo famvla pe vo'a
  var opened: seq[int]
  for terminal in terminals:
    let k = CLOSERS.mapIt(it.toTerminal).find(terminal)
    if terminal in OPENERS.mapIt(it.toTerminal):
      opened.add OPENERS.mapIt(it.toTerminal).find(terminal)
    elif k >= 0:
      if opened.len == 0 or opened.pop != k: return false
  opened.len == 0


func refusedFirst(terminals: openArray[Terminal]): int =
  ## dunda le stuna'u be le pamoi genvla poi le gerna cu to'e curmi ke'a
  ##   .i pa famvla poi se ciska cu fanmo le romoi kravla poi mapti ke'a
  ##   .i le sruri .e ro nenri selci'a poi ponse lo famvla cu se tcidu ta'i lo nu sepli
  ##   .i lo selci'a poi no famvla cu fanmo ke'a cu pagbu le sruri
  ##   .i ji'a ro nenri selci'a cu se tcidu fi'o kansa le kravla .e le famvla
  ##   .i ki'u bo le nenri selci'a cu ka'e fanmo pu le famvla
  ##   .i le stuna'u cu du le te kancu be ro genvla va'o lo nu no genvla cu se to'e curmi
  result = terminals.len
  var texts = newSeq[seq[int]](1)  # le stuna'u pe ro genvla pe ro selci'a poi ca'o kalri
  for i in 0 .. terminals.len:
    var n = 0  # le selci'a poi fanmo vi
    if i < terminals.len:
      let k = CLOSERS.mapIt(it.toTerminal).find(terminals[i])
      if k >= 0:
        n = texts.high
        while n > 0 and terminals[texts[n][0]] != OPENERS[k].toTerminal: dec n
      if n == 0:
        texts[^1].add i
        if terminals[i] in OPENERS.mapIt(it.toTerminal): texts.add @[i]
        continue
    while texts.high > n:
      let free = texts.pop
      texts[^1].add free[1 .. ^1]
    if n > 0: texts[^1].add i
    let places = texts.pop
    for ends in 0 .. ord(n > 0):
      let reading = places[ends .. ^(ends + 1)].mapIt(terminals[it]).readWhole
      if not reading.is_read and reading.at + ends < places.len:
        result = min(result, places[reading.at + ends])
    if n > 0: texts[^1].add i


func stopFirst(node: Node): int =
  ## dunda le stuna'u pe le pamoi genvla poi pa srejge ne'i le tricu cu sisti bu'u ke'a
  result = int.high
  if node.is_terminal: return
  if node.stop.isSome: result = node.stop.get.at
  for child in node.children: result = min(result, child.stopFirst)


func isStopInside(node: Node): bool =
  ## jdice lo du'u xu kau ro srejge cu sisti bu'u pa genvla pe vo'a .a le bavla'i genvla
  if node.is_terminal: return true
  if node.stop.isSome and node.leaves.len > 0 and
      node.stop.get.at notin node.leaves[0] .. node.leaves[^1] + 1: return false
  node.children.allIt(it.isStopInside)


func fault(terminals: openArray[Terminal]): Fault =
  ## karbi `readGrammar` lo nu tcidu le mulselci'a pa roi
  ##   .i lo mulselci'a poi dukse fi `DEPTH_MOST` cu cusku no da
  let
    (reading, whole) = (terminals.readGrammar, terminals.readWhole)
    is_deep = not whole.is_read and whole.is_deep
    marked = terminals.readGrammarMarked
  if marked.leaves != toSeq(0 .. terminals.high): return Fault.Leaves
  if not marked.isStopInside: return Fault.Marks
  if reading.is_read and marked.shape != reading.tree.shape: return Fault.Marks
  if not reading.is_read and marked.stopFirst != reading.at: return Fault.Marks
  if reading.is_read:
    if not whole.is_read and not is_deep: return Fault.Accepted
    if reading.tree.leaves != toSeq(0 .. terminals.high): return Fault.Leaves
    if is_deep or reading.tree.shape == reading.tree.shapeClosed(terminals):
      return Fault.None
    return Fault.Tree
  if whole.is_read: return Fault.Refused
  if is_deep: return Fault.None
  if reading.is_deep: return (if reading.at > whole.at: Fault.Place else: Fault.None)
  let first = terminals.refusedFirst
  if reading.at notin first .. (if terminals.isBalanced: first else: whole.at): return Fault.Place
  # no nenri selci'a cu zvati
  #   .i se ki'u bo le re nu tcidu cu cusku pa javni
  if not terminals.anyIt(it in OPENERS.mapIt(it.toTerminal)) and
      reading.shape != whole.shape: return Fault.Rule
  Fault.None


func poolSentences(): seq[seq[Terminal]] =
  ## liste le genvla pe ro tordu mupli pe `CLL` ge'u .e ro tordu jufra pe `Tatoeba`
  var texts: seq[string]
  for example in EXAMPLES_CLL: texts.add example.rows.join(" ")
  for sentence in SENTENCES_TATOEBA: texts.add sentence.text
  for text in texts:
    let read = text.terminalsRead
    if read.isSome and read.get.len in 1 .. 14: result.add read.get


proc addNested(terminals: var seq[Terminal], rng: var Rand, pool: seq[seq[Terminal]], depth: int) =
  ## jmina so'o cunso jufra poi pa kravla cu ka'e zvati ke'a
  ##   .i `depth` cu jimte lo te kancu be lo drata kravla poi ro ke'a cu nenri le pu kravla
  ##   .i lo famvla cu so'o roi na se ciska
  for k in 0 .. rng.rand(2):
    var part = pool[rng.rand(pool.high)]
    if rng.rand(3) == 0: part.setLen(rng.rand(part.len))
    if k > 0 and rng.rand(2) > 0:
      terminals.add (if rng.rand(4) == 0: Selmaho.Niho else: Selmaho.I).toTerminal
    let
      kind = rng.rand(OPENERS.high)
      at = (if depth > 0 and rng.rand(2) > 0: rng.rand(part.len) else: -1)
    for i in 0 .. part.len:
      if i == at:
        terminals.add OPENERS[kind].toTerminal
        terminals.addNested(rng, pool, depth - 1)
        if rng.rand(3) > 0: terminals.add CLOSERS[kind].toTerminal
      if i < part.len: terminals.add part[i]


proc addDerived(terminals: var seq[Terminal], rng: var Rand, head, depth, most, narrow: int) =
  ## jmina pa porsi poi le jvasni pe `head` cu binxo ke'a ta'i lo nu cuxna pa cunso basyjva
  ##   .i `narrow` cu te kancu lo nu cuxna le basyjva poi zbasu le tordu porsi kei ne'i lo 100 nu
  ##       cuxna
  ##   .i le basyjva cu selcu'a ji'a va'o lo nu le te kancu be le genvla cu zmadu `most` kei .a lo
  ##       nu so'i jvasni cu selvau
  ##   .i ku'i ro basyjva pe `HEADS_WIDE` cu dunli lo ka cumki
  privateAccess(Grammar)
  privateAccess(Production)
  privateAccess(Symbol)
  template production(k: int): untyped = GRAMMAR_EBNF.productions[k]
    ## datcme le basyjva po'u `k`
  let productions = GRAMMAR_EBNF.heads[head].filterIt(
    production(it).body.allIt(not it.is_terminal or it.code <= int(TERMINAL_CMENE))
  )
  var chosen = productions[rng.rand(productions.high)]
  let is_wide = head in HEADS_WIDE or GRAMMAR_EBNF.numbers[head].isNone
  if terminals.len > most or depth > 90 or (not is_wide and rng.rand(99) < narrow):
    for k in productions:
      if production(k).rests[0] < production(chosen).rests[0]: chosen = k
  for symbol in production(chosen).body:
    if symbol.is_terminal: terminals.add Terminal(symbol.code)
    else: terminals.addDerived(rng, symbol.code, depth + 1, most, narrow)


proc terminalsBalanced(terminals: openArray[Terminal], rng: var Rand): seq[Terminal] =
  ## jmina lo famvla pe ro kravla poi claxu ri bu'u lo cunso stuzi
  var opened: seq[int]
  for terminal in terminals:
    let k = CLOSERS.mapIt(it.toTerminal).find(terminal)
    if k >= 0:
      if k notin opened: continue
      while opened[^1] != k: result.add CLOSERS[opened.pop].toTerminal
      discard opened.pop
    result.add terminal
    if terminal in OPENERS.mapIt(it.toTerminal):
      opened.add OPENERS.mapIt(it.toTerminal).find(terminal)
    elif opened.len > 0 and rng.rand(9) == 0: result.add CLOSERS[opened.pop].toTerminal
  while opened.len > 0: result.add CLOSERS[opened.pop].toTerminal


proc terminalsChained(rng: var Rand): seq[Terminal] =
  ## zbasu pa pagbu poi vasru so'o porsi be zo nu be'o poi pa kravla cu ka'e jbini ke'a
  ##   .i le te kancu be lo jvasni poi selvau cu jibni `DEPTH_MOST`
  for k in 0 .. rng.rand(1 .. 4):
    if k > 0: result.add OPENERS[rng.rand(1 .. 2)].toTerminal
    result.add Selmaho.Le.toTerminal
    for _ in 0 .. rng.rand(13): result.add Selmaho.Nu.toTerminal
    result.add TERMINAL_BRIVLA



#[ ni'o ni'o ni'o lo se karbi ]#

func withBracketed(text: string): string =
  ## ciska le mupli poi vasru ro valsi poi lo kurfa grile'u cu sinxa ke'a
  text.multiReplace(("[", ""), ("]", ""))


func withoutBracketed(text: string): string =
  ## ciska le mupli poi vasru no valsi poi lo kurfa grile'u cu sinxa ke'a
  text.splitWhitespace.filterIt(not it.startsWith("[")).join(" ")


func bracketedAt(text: string): seq[int] =
  ## liste lo stuna'u pe ro valsi poi lo kurfa grile'u cu sinxa ke'a ku'o ne'i ro valsi pe le mupli
  ##     poi vasru le valsi
  ##   .i ro selci'avla pe `CLL 5` du pa valsi pe lo porsi be lo valsi
  let tokens = text.splitWhitespace
  for i, token in tokens:
    if token.startsWith("["): result.add i



suite "Chapter 5":
  test "Each example of each section reads, with words square brackets mark and without":
    var count = 0
    for example in EXAMPLES:
      check example.text.withBracketed.treeRead.isSome  # le mupli ta'i le nu le cukta cu ciska
      # lo valsi cu ka'e selcau
      check example.text.withoutBracketed.treeRead.isSome  # `CLL 5.5`
      inc count
    check count == EXAMPLES.len


  test "Section 5.3":
    check "ta cmalu nixli bo ckule".spansRead("selbri-6") == @[2 .. 4]  # lo tertau ne'i `CLL 5.19`
    check "ta cmalu bo nixli ckule".spansRead("selbri-6") == @[1 .. 3]  # lo seltau ne'i `CLL 5.20`
    check "ta cmalu nixli ckule".spansRead("selbri-6").len == 0  # `CLL 5.21` to claxu zo bo toi


  test "Section 5.4":
    check "do mutce bo barda gerku bo kavbu".spansRead("selbri-6") ==
        @[1 .. 3, 4 .. 6]  # lo seltau .e lo tertau ne'i `CLL 5.25`
    check "ta melbi cmalu bo nixli bo ckule".spansRead("selbri-6") ==
        @[2 .. 6, 4 .. 6]  # lo nu gunma bu'u lo pritu ne'i `CLL 5.29`
    check "ta cmalu bo nixli bo ckule".spansRead("selbri-6") ==
        @[1 .. 5, 3 .. 5]  # `CLL 5.30` to mintu `CLL 5.19` toi


  test "Section 5.5":
    check "ta ke ke melbi cmalu ke'e nixli ke'e ckule".spansRead("tanru-unit-2") ==
        @[1 .. 7, 2 .. 5]  # `CLL 5.32`
    check "ta ke ke ke melbi cmalu ke'e nixli ke'e ckule ke'e".spansRead("tanru-unit-2") ==
        @[1 .. 10, 2 .. 8, 3 .. 6]  # `CLL 5.33`
    check "ta melbi ke cmalu nixli ckule".spansRead("tanru-unit-2") ==
        @[2 .. 5]  # `CLL 5.36` to zo ke'e selcau bu'u lo fanmo be le selbri toi
    check "ta melbi ke cmalu ke nixli ckule".spansRead("tanru-unit-2") ==
        @[2 .. 6, 4 .. 6]  # `CLL 5.37` to zo ke'e cu re roi selcau toi


  test "Section 5.7":
    check "le xamgu be do noi barda cu zdani".spansRead("linkargs") ==
        # le me `relative-clauses` cu ckini le romoi sumti pe zo be
        @[2 .. 5]  # `CLL 5.73`
    check "le xamgu be do be'o noi barda cu zdani".spansRead("linkargs") ==
        @[2 .. 4]  # `CLL 5.74` to zo be'o fanmo le sumti pe zo be toi
    check "le xamgu be do be'o noi barda cu zdani".spansRead("relative-clause") ==
        # le me `relative-clauses` cu ckini le sumti poi vasru zo be
        @[5 .. 6]  # `CLL 5.74`
    check "le xamgu be le ctuca be'o zdani".spansRead("sumti-6") ==
        @[0 .. 6, 3 .. 4]  # `CLL 5.75` to zo be'o fanmo le sumti pe zo be toi
    # va'o lo nu claxu zo ku .e zo be'o kei zo zdani pagbu le sumti pe zo be
    #   .i selfi'i
    check "le xamgu be le ctuca zdani".spansRead("sumti-6") ==
        @[0 .. 5, 3 .. 5]  # `CLL 5.7`



suite "Chapter 17":
  test "Section 17.9":
    # zo boi fanmo lo lerfu porsi .e lo namcu
    #   .i va'o lo nu re le porsi cu lamji kei zo boi cu sarcu to `CLL 17.9` toi
    check ".abu dunda by. cy.".runsRead == @[0 .. 0, 2 .. 3]  # `CLL 17.25`
    check ".abu dunda by. boi cy.".runsRead == @[0 .. 0, 2 .. 2, 4 .. 4]  # `CLL 17.26`
    check "xy. boi ro prenu cu prami".runsRead == @[0 .. 0, 2 .. 2]  # `CLL 17.27`
    # lo nu claxu zo boi cu rinka lo nu lo'u xy. ro le'u cu du pa lerfu porsi
    check "xy. ro prenu cu prami".treeRead.isNone  # `CLL 17.27`
    check "mi viska re boi vy.".runsRead == @[2 .. 2, 4 .. 4]  # `CLL 17.9`
    # lo nu claxu zo boi cu rinka lo nu lo'u re vy. le'u cu du pa namcu
    check "mi viska re vy.".treeRead.isNone  # `CLL 17.9` .e le javni pe li 812
    check "le pa lau by. moi".runsRead == @[1 .. 3]  # le javni pe li 812 .e li 987
    check "le by. tei cy. dy. foi moi".runsRead == @[1 .. 5]  # le javni pe li 817 .e li 987


  test "Words that join a number or lerfu string are the first words of PA and of lerfu-word":
    # ro valsi pe `PA` .e ro lerfu valsi cu se krasi pa cmima be `SELMAHO_JOINING`
    check TERMINALS_JOINING.len == SELMAHO_JOINING.len  # le javni pe li 987
    for selmaho in SELMAHO_JOINING:
      checkpoint $selmaho
      check selmaho.toTerminal in TERMINALS_JOINING  # le javni pe li 812 .e li 817 .e li 987


  test "Each pair of letter and number words is one run before moi, and two where boi parts them":
    # lo lerfu porsi .e lo namcu cu na mulno pu lo valsi pe `PA` .a lo lerfu valsi
    #   .i zo boi fendi re porsi poi lamji to `CLL 17.9` toi
    var
      letters = @WORDS_BU  # ro lerfu valsi pe le liste .e `WORDS_BU`
      digits: seq[string]  # ro cmavo pe `PA` pe le liste
    for entry in LIST_CMAVO:
      if entry.selmaho == Selmaho.By: letters.add entry.word
      elif entry.selmaho == Selmaho.Pa: digits.add entry.word
    check letters.len == COUNT_BY + WORDS_BU.len  # le liste pe `cmavo.nim` .e `CLL 17.4`
    for a in letters & digits:
      for b in letters & digits:
        if a in digits and b in digits: continue  # le flalu pe `CLL 18.6` cu cipra le remei
        checkpoint a & " " & b
        check ("le " & a & " " & b & " moi").runsRead == @[1 .. 2]  # `CLL 17.9`
        check ("le " & a & " boi " & b & " moi").runsRead == @[1 .. 1, 3 .. 3]  # `CLL 17.9`



suite "Chapter 18":
  test "Section 18.6":
    # zo boi fendi re namcu poi lamji
    #   .i va'o lo drata ro porsi be lo valsi pe `PA` cu du pa namcu
    check "li su'i paboi reboi ci du li xa".numbersRead ==
        @[2 .. 2, 4 .. 4, 6 .. 6, 9 .. 9]  # `CLL 18.32`
    # lo nu claxu zo boi cu rinka lo nu tcidu li 123
    check "li su'i pareci du li xa".numbersRead == @[2 .. 4, 7 .. 7]  # `CLL 18.6`
    check "le pano moi".numbersRead == @[1 .. 2]  # `CLL 18.6`
    check "le 10moi".numbersRead == @[1 .. 2]  # `CLL 18.2` .e `CLL 18.6`
    check "le pa boi no moi".numbersRead == @[1 .. 1, 3 .. 3]  # `CLL 18.6`
    check "li mo'e voboi renomei te'u su'i ze".numbersRead ==
        @[2 .. 2, 4 .. 5, 9 .. 9]  # `CLL 18.147`


  test "Each pair of words of PA reads as one number before moi, and as two where boi parts them":
    # ro porsi be lo valsi pe `PA` cu du pa namcu
    #   .i zo boi fendi re namcu poi lamji to `CLL 18.6` toi
    var words: seq[string]  # ro cmavo pe `PA` pe le liste
    for entry in LIST_CMAVO:
      if entry.selmaho == Selmaho.Pa: words.add entry.word
    check words.len == COUNT_PA
    for a in words:
      for b in words:
        checkpoint a & " " & b
        check ("le " & a & " " & b & " moi").numbersRead == @[1 .. 2]  # `CLL 18.6`
        check ("le " & a & " boi " & b & " moi").numbersRead == @[1 .. 1, 3 .. 3]  # `CLL 18.6`
    # ro lerfu pe `0` bi'o `9` cu du pa valsi pe `PA` to `CLL 18.2` toi
    for a in '0' .. '9':
      for b in '0' .. '9':
        checkpoint a & b
        check ("le " & a & b & "moi").numbersRead == @[1 .. 2]  # `CLL 18.6`
        check ("le " & a & " boi " & b & "moi").numbersRead == @[1 .. 1, 3 .. 3]  # `CLL 18.6`


  test "Section 18.16":
    check "li fu'a reboi ci su'i du li mu".treeRead.isSome  # `CLL 18.110`
    # lo pu tadji be lo nu cuxna lo tricu pu cirko le mupli po'u `CLL 18.111`
    #   .i lo nu cipra ro mupli pe `CLL` pu facki la'e di'u
    check "li fu'a reboi ci pi'i voboi mu pi'i su'i du li rexa".treeRead.isSome  # `CLL 18.111`
    # zo boi fendi re namcu poi lamji to `CLL 18.6` toi
    #   .i se ki'u bo le mupli pe `CLL 18.110` cu ciska lo'u reboi ci su'i le'u
    for depth in 1 .. 5:
      var (left, right) = (@["li", "fu'a", "pa", "boi"], @["li", "fu'a", "pa"])
      for _ in 1 .. depth:
        left.add @["re", "su'i"]
        right.add @["boi", "re"]
      for _ in 1 .. depth: right.add "su'i"
      check left.join(" ").spansRead("rp-expression") ==
          # zo su'i ba lo namcu
          toSeq(countdown(depth, 1)).mapIt(2 .. 3 + 2 * it)  # `CLL 18.16`
      check right.join(" ").spansRead("rp-expression") ==
          # lo pritygunma
          toSeq(0 ..< depth).mapIt(2 + 2 * it .. 2 + 3 * depth - it)  # `CLL 18.16`



suite "Internal: Grammar":
  test "Words of each tree, in order, are words of text, under rule text":
    var count = 0
    for example in EXAMPLES:
      for text in [example.text.withBracketed, example.text.withoutBracketed]:
        let tree = text.treeRead
        check tree.isSome
        if tree.isNone: continue
        # le javni pe li 0
        check tree.get.rule == "text" and tree.get.number == 0  # `CLL 21.1`
        check tree.get.leaves == toSeq(0 ..< text.occurrencesRead.len)  # `#815`
        inc count
    check count == 2 * EXAMPLES.len


  test "Completion key of each head of grammar and each start stays below 2^31 and names one pair":
    # pa namcu po'o cu sinxa pa jvasni .e pa krasi to `#1382` toi
    #   .i le papri cu pu dukse ca lo nu tcidu le mulno cukta pe la .alis.
    #   .i `fillSets` cu cipra lo du'u ro krasi .e ro fanmo cu mleca `WIDTH_KEY`
    #   .i le cipra cu tcidu ro jvasni pe le gerna .e le traji krasi
    #   .i se ki'u bo le cipra cu fliba va'o lo nu `WIDTH_KEY` cu zmadu lo mapti
    privateAccess(Grammar)
    let heads = GRAMMAR_EBNF.heads.len
    var
      keys = initHashSet[int]()
      count_over = 0
    for head in 0..<heads:
      for start in [0, 1, WIDTH_KEY - 2, WIDTH_KEY - 1]:
        let key = int(keyCompleted(head, start))
        if key > int(high(int32)): inc count_over
        keys.incl key
    check count_over == 0  # le namcu cu mleca li 2 te'a 31
    check keys.len == 4 * heads  # pa namcu cu sinxa pa jvasni .e pa krasi po'o


  test "Key of each item in widest part stays below 2^31 and names one item, and wider part stops":
    # pa pagbu cu ka'e vasru lo genvla poi mleca `WIDTH_KEY` to `#1398` toi
    #   .i le cipra cu tcidu ro basyjva .e ro stuzi ne'i pa basyjva .e le traji krasi
    privateAccess(Grammar)
    privateAccess(Chart)
    const widest = WIDTH_KEY - 1
    var
      keys = initHashSet[int]()
      count_over = 0
    for production in 0..<GRAMMAR_EBNF.productions.len:
      for dot in 0..<WIDTH_BODY:
        for origin in [0, widest]:
          let key = int(keySeen(production, dot, origin, widest))
          if key > int(high(int32)): inc count_over
          keys.incl key
    check count_over == 0  # le namcu cu mleca li 2 te'a 31
    check keys.len == 2 * WIDTH_BODY * GRAMMAR_EBNF.productions.len  # pa namcu cu sinxa pa cmima
    var chart: Chart
    let brivla = "klama".occurrencesRead[0].reading.toTerminal.get
    expect AssertionDefect:
      discard chart.fillSets(repeat(brivla, WIDTH_KEY), true)  # `Article IV.4`


  test "Keys of last set stand in table with few probes, where part holds 2^8 - 1 terminals":
    # lo cnita lerfu pe lo namcu pe `seen` cu vasru le krasi po'o va'o le vi klani
    #   .i lo namcu poi mintu le cnita lerfu cu sisku ne'i pa clani porsi
    #   .i se ki'u bo pa clani selci'a poi le gerna cu sisti bu'u le krasi be ke'a cu masno
    #   .i le cipra cu kancu lo nu sisku po'o gi'e merli no temci
    privateAccess(Chart)
    privateAccess(KeysSeen)
    var
      chart = default(Chart)
      seen = initKeysSeen()
    let brivla = "klama".occurrencesRead[0].reading.toTerminal.get
    check chart.fillSets(repeat(brivla, 255), true) == 256
    # le romoi selcmi cu vasru ro cmima ca lo nu to'e curmi
    chart.openLast
    let cmima = chart.sets[^1]
    for item in cmima:
      check not seen.containsOrIncl(keySeen(item.production, item.dot, item.origin, 255))
    # ro cmima cu nitcu lo nu cadzu ro stuzi poi jbini le ve sisku pamoi .e le stuzi pe le cmima
    let mask = seen.keys.high
    var count_probes = 0
    for slot in 0 .. mask:
      if seen.turns[slot] != seen.turn: continue
      count_probes += ((slot - (int(hash(seen.keys[slot])) and mask)) and mask) + 1
    check cmima.len > COUNT_KEYS_LEAST
    check count_probes <= PROBES_KEY_MOST * cmima.len


  test "Table of seen keys holds what a set holds, as it grows and as each turn clears it":
    # le jicmu tadji cu du `HashSet` pe `std/sets`
    privateAccess(KeysSeen)
    var
      rng = initRand(SEED_KEPT)
      seen = initKeysSeen()
      count_held = 0
    for turn in 0 ..< COUNT_TURNS:
      var held = initHashSet[int]()
      seen.clear
      # so'i ckiku cu rapli
      #   .i lo barda se ki'u cu lidne lo cmalu se ki'u ji'a
      let size = rng.rand(1 .. KEYS_TURN_MOST)
      for _ in 0 ..< size:
        let key = rng.rand(0 .. size)
        if key in held: inc count_held
        check seen.containsOrIncl(KeyChart(key)) == held.containsOrIncl(key)  # `KeysSeen`
      check seen.count == held.len  # `KeysSeen`
      check 2 * held.len < seen.keys.len  # `containsOrIncl` to ro nu sisku cu fanmo toi
    check seen.keys.len > COUNT_SEEN and count_held > 0  # `Article IX.3`


  test "Terminator text leaves out changes no tree, as square brackets of CLL mark":
    var count = 0
    for example in EXAMPLES:
      if '[' notin example.text: continue
      let
        text = example.text.withBracketed
        words = text.occurrencesRead
        dropped = example.text.bracketedAt
      if dropped.anyIt(words[it].reading.selmaho.get notin TERMINATORS_ELIDABLE): continue
      let (with_all, without) = (text.treeRead, example.text.withoutBracketed.treeRead)
      check with_all.isSome and without.isSome
      if with_all.isNone or without.isNone: continue
      let words_without = example.text.withoutBracketed.occurrencesRead.mapIt(it.text)
      # lo famvla cu selcau
      #   .i zoi gy. without change of meaning .gy.
      check with_all.get.shape(words.mapIt(it.text), dropped) ==
          without.get.shape(words_without, [])  # `CLL 21.1`
      inc count
    check count == COUNT_ELIDED


  test "Refusal names place where every derivation stops, and rule stopping there":
    # selfi'i
    check "mi klama le".refusalRead == some((3, "sumti-6 97"))  # fanmo ne'i lo sumti
    check "le".refusalRead == some((1, "sumti-6 97"))  # selfi'i
    check "cu".refusalRead == some((0, "text 0"))  # zo cu na krasi lo se ciska to selfi'i toi
    # selfi'i
    check "mi cu cu klama".refusalRead == some((2, "sentence 40"))  # zo cu poi remoi
    check "mi poi".refusalRead == some((2, "relative-clause 122"))  # selfi'i
    # selfi'i
    check "lo nu".refusalRead == some((2, "tanru-unit-2 152"))  # zo nu denpa lo bridi
    # zo ku fanmo no sumti
    check "mi klama ku".refusalRead == some((2, "bridi-tail 50"))  # selfi'i


  test "Rule 972 groups and/or of tense and CAhA inside NAhE and KI, as grammar.300 does":
    check "mi na'e ka'e tavla".spansRead("simple-tense-modal") == @[1 .. 2]  # `973` to selfi'i toi
    check "mi to'e ca'a tavla".spansRead("simple-tense-modal") == @[1 .. 2]  # `973` to selfi'i toi
    # selfi'i
    check "mi na'e pu ki tavla".spansRead("simple-tense-modal") == @[1 .. 3]  # `977`
    # lo cmavo be `NAhE` cu jorne lo temtcita .a lo cmavo be `BAI`
    check "mi na'e ki tavla".treeRead.isNone  # `973` to selfi'i toi
    check "mi ze'a pu ta'e tavla".spansRead("time") == @[1 .. 3]  # `1034` `ZEhA PU` to selfi'i toi
    check "mi ta'e tavla".treeRead.isSome  # `1034` to `interval-property` po'o toi to selfi'i toi


  test "Reader accepts what one pass accepts, and gives its tree or refusal, over all corpora":
    var texts = @TEXTS_PASSES
    for example in EXAMPLES_CLL: texts.add example.rows.join(" ")
    for sentence in SENTENCES_TATOEBA: texts.add sentence.text
    for paragraph in PARAGRAPHS_WIKIPEDIA: texts.add paragraph.text
    texts.add textJoined()
    var count = 0
    for text in texts:
      if not text.isCutting: continue
      let reading = text.readText
      var terminals = text.terminalsStream
      if reading.is_read:
        terminals = some(reading.units.mapIt(it.terminal))
        check reading.tree.shape == terminals.get.readGrammar.shape  # `readTree`
      if terminals.isNone: continue
      check terminals.get.fault == Fault.None  # `#849` to le nu tcidu pa roi cu te karbi toi
      inc count
    # le bandu cu ralte lo selci'a poi selka'a
    check count >= COUNT_PASSES_LEAST  # `Article IX.3`


  test "Passes cut before ni'o and before .i that joins nothing, where no opener is open":
    # lo'u .ije le'u jorne
    check TEXTS_PASSES[0].partsRead == some(@[0 .. 1, 2 .. 8, 9 .. 19])  # selfi'i
    # lo'u .i ba bo le'u jorne
    check TEXTS_PASSES[11].partsRead == some(@[0 .. 6])  # `statement-2` to selfi'i toi
    # no `BO` se lidne le tcita
    check TEXTS_PASSES[12].partsRead == some(@[0 .. 1, 2 .. 5])  # selfi'i
    # zo .i jorne ki'u lo me `jek` me'u poi selkra zo na
    check TEXTS_PASSES[13].partsRead == some(@[0 .. 6])  # `statement-1` to selfi'i toi
    # le nu katna cu zvati pu `NIhO ...`
    check TEXTS_PASSES[9].partsRead == some(@[0 .. 3, 4 .. 7])  # `paragraphs` to selfi'i toi
    # pa pagbu po'o
    check TEXTS_PASSES[2].partsRead == some(@[0 .. 10])  # zo lu kalri ca le krasi
    # zo to cu ca'o kalri
    #   .i no nu katna cu zvati pu zo to
    check TEXTS_PASSES[3].partsRead == some(@[0 .. 11])  # selfi'i
    # le nu katna cu zvati pu zo lu poi ca'o kalri
    check TEXTS_PASSES[^1].partsRead == some(@[0 .. 1, 2 .. 8])  # selfi'i
    let terminals = TEXTS_PASSES[1].terminalsRead.get
    # zo tu'e cu ca'o kalri
    check terminals.toParts(0, terminals.len) == (@[0 .. 1, 2 .. 3], 4)  # `statement-3`


  test "Chart filled from kept columns is chart filled anew, as words join and change":
    var texts = @TEXTS_PASSES
    for example in EXAMPLES_CLL: texts.add example.rows.join(" ")
    for sentence in SENTENCES_TATOEBA: texts.add sentence.text
    var
      whole, everywhere: Chart  # le mulcmi poi stali ca ro nu tcidu
      previous: seq[Terminal]  # le genvla pe le pu nu tcidu
      count_whole = 0  # lo te kancu be lo genvla poi `whole` cu ralte ke'a
      rng = initRand(SEED_KEPT)
      count = 0
    for k, text in texts:
      if k mod STRIDE_KEPT != 0: continue
      let terminals = text.terminalsRead
      if terminals.isNone or terminals.get.len < 3: continue
      let
        read = terminals.get
        cut = rng.rand(1 .. read.len - 2)  # le stuzi be le genvla poi se vimcu
        steps = [
          read[0 ..< 1], read[0 ..< read.len div 2], read[0 ..< read.len - 1], read,
          read[0 ..< read.len - 2] & read[^1], read[0 ..< cut] & read[cut + 1 .. ^1], read,
        ]
          ## le selci'a cu zenba gi'e ba bo cenba lo genvla poi lidne le romoi gi'e ba bo vimcu
          ##     lo genvla poi zvati le midju
      for step in steps:
        var whole_fresh, everywhere_fresh: Chart
        # ro spisa cu tisna po'o le selcmi poi lidne le pamoi genvla poi cenba ku'o .e lo selcmi poi
        #     se lidne le genvla
        let
          count_filled = whole.fillSets(step, is_everywhere = false)
          reading = whole.readWhole(step)
        check count_filled ==
          countFilled(previous, step, count_whole) - step.countEmpty(reading)  # `fillSets`
        check everywhere.fillSets(step, is_everywhere = true) ==
          countFilled(previous, step, previous.len)  # `fillSets`
        check reading.shape == whole_fresh.readWhole(step).shape
        check everywhere.islands(step).mapIt(it.shape) ==
          everywhere_fresh.islands(step).mapIt(it.shape)
        (previous, count_whole) = (step, step.countKept(reading))
      inc count
    check count >= COUNT_KEPT_LEAST  # `Article IX.3`


  test "Chart filled from kept columns is chart filled anew, as run grows word by word":
    # lo namcu .e lo lerfu porsi cu na mulno pu lo valsi pe `PA` .a lo lerfu valsi to `CLL 17.9`
    #     .e `CLL 18.6` toi
    #   .i se ki'u bo pa valsi poi se jmina cu cenba le selcmi poi lidne ke'a
    let words = @WORDS_DIGITS & @WORDS_BU & @["by", "lo'a"]  # lo valsi poi jorne lo porsi
    var texts = @["li su'i pa re ci du li xa", ".abu dunda by. cy. .i xy. boi ro prenu cu prami"]
    for a in words:
      for b in words:
        texts.add @["le " & a & " " & b & " moi", "le " & a & " boi " & b & " moi"]
    for text in texts:
      checkpoint text
      let read = text.terminalsRead.get
      var
        whole, everywhere: Chart  # le mulcmi poi stali ca ro nu tcidu
        count_whole = 0  # lo te kancu be lo genvla poi `whole` cu ralte ke'a
      for count in 1 .. read.len:
        let step = read[0 ..< count]
        var whole_fresh, everywhere_fresh: Chart
        # ro spisa cu tisna po'o le selcmi poi lidne le valsi poi se jmina ku'o .e le selcmi poi se
        #     lidne le valsi
        check whole.fillSets(step, is_everywhere = false) ==
          countFilled(read, step, count_whole)  # `fillSets`
        check everywhere.fillSets(step, is_everywhere = true) == 2  # `fillSets`
        let reading = whole.readWhole(step)
        check reading.shape == whole_fresh.readWhole(step).shape
        check everywhere.islands(step).mapIt(it.shape) ==
          everywhere_fresh.islands(step).mapIt(it.shape)
        count_whole = step.countKept(reading)


  test "Chart that keeps only items next word can go on with gives tree the whole chart gives":
    # le jicmu tadji cu tisna ro selcmi ta'i lo nu `is_open` jetnu
    #   .i ro cmima poi `isLeading` cu to'e curmi ke'a cu zvati le jicmu selcmi po'o
    #   .i lo cmima poi stali cu stali lo ka porsi ji'a
    privateAccess(Chart)
    privateAccess(Grammar)
    privateAccess(Production)
    var
      texts = @TEXTS_PASSES
      count_items, count_open, count = 0
    for k, example in EXAMPLES_CLL:
      if k mod STRIDE_KEPT == 0: texts.add example.rows.join(" ")
    for text in texts:
      let read = text.terminalsRead
      if read.isNone: continue
      checkpoint text
      for is_everywhere in [false, true]:
        let terminals = read.get
        var
          chart, whole: Chart
          seen = initKeysSeen()
        discard chart.fillSets(terminals, is_everywhere)
        discard whole.fillSets(terminals, is_everywhere)
        for head in 0 ..< COUNT_HEADS: whole.predicted[head] = -1
        # no selcmi poi bavla'i pa kunti selcmi cu se tisna
        let last = chart.firsts.len div COUNT_HEADS - 1
        check last == terminals.len or chart.sets[last].len == 0  # `fillSets`
        for i in 0 .. last:
          whole.clearSet(i)
          whole.fillSet(seen, i, is_open = true)
          let held = chart.sets[i].toHashSet
          check whole.sets[i].filterIt(it in held) == chart.sets[i]  # `fillSet`
          count_items += chart.sets[i].len
          count_open += whole.sets[i].len
        chart.fillCompletions
        whole.fillCompletions
        # ro selku'e poi le tricu ka'e vasru ke'a cu ponse le mintu selcu'a
        for head in 0 ..< COUNT_HEADS:
          for finish in 1 .. last:
            if not chart.columns[finish].isListed(keyCompleted(head, 0)): continue
            var nodes, nodes_whole: seq[Node]
            check chart.chooseTree(head, 0, finish) and whole.chooseTree(head, 0, finish)
            chart.addTree(head, 0, finish, nodes)
            whole.addTree(head, 0, finish, nodes_whole)
            check nodes.mapIt(it.shape) == nodes_whole.mapIt(it.shape)  # `fillSet`
            inc count
    check count >= COUNT_KEPT_LEAST  # `Article IX.3`
    checkpoint "le mulcmi cu ralte " & $count_items & " lo " & $count_open & " cmima"
    check PARTS_OPEN_LEAST * count_items <= count_open  # `fillSet` to lo cmima cu cliva toi


  test "Rule chosen for each empty run at build closes fewest rules, and is rule chart chooses":
    privateAccess(Chart)
    privateAccess(Choice)
    privateAccess(Grammar)
    privateAccess(Production)
    privateAccess(Symbol)
    # le jicmu tadji cu rapli jdika lo te kancu be lo javni sinxa poi mulno
    #   .i se ki'u bo le jicmu tadji cu xruti no roi vo'a
    const unknown = 1_000_000  # lo te kancu be lo jvasni poi na ka'e binxo lo kutpoi
    var
      closed = newSeqWith(COUNT_HEADS, unknown)
      is_changed = true
      count = 0
    func closing(production: Production, closed: openArray[int]): int =
      ## kancu lo javni sinxa poi mulno ne'i le basyjva poi binxo lo kutpoi
      for symbol in production.body:
        result += (if symbol.is_terminal: unknown else: closed[symbol.code])
      min(result + 1, unknown)
    while is_changed:
      is_changed = false
      for production in GRAMMAR_EBNF.productions:
        let least = min(closed[production.head], production.closing(closed))
        is_changed = is_changed or least < closed[production.head]
        closed[production.head] = least
    for head in 0 ..< COUNT_HEADS:
      let empty = LUT_EMPTY_BY_HEAD[head]
      checkpoint GRAMMAR_EBNF.names[head]
      check GRAMMAR_EBNF.nullable[head] == (closed[head] < unknown)  # `constructEmpties`
      check empty.closed == (if closed[head] < unknown: closed[head] else: 0)  # `addEmpty`
      if empty.closed == 0: continue
      # le pamoi basti javni cu jinga va'o lo nu dunli
      let least = GRAMMAR_EBNF.heads[head].filterIt(
        GRAMMAR_EBNF.productions[it].closing(closed) == empty.closed
      )
      check empty.production == least[0]  # `addEmpty`
      inc count
    check count >= COUNT_EMPTIES_LEAST  # `Article IX.3`

    # `choose` cu pilno `LUT_EMPTY_BY_HEAD` ro panzi gi'e cuxna le basti javni pe le jvasni
    var
      chart: Chart
      seen = initKeysSeen()
      count_chosen = 0
    discard chart.fillSets(newSeq[Terminal](), is_everywhere = true)
    for head in 0 ..< COUNT_HEADS: chart.predicted[head] = -1
    chart.clearSet(0)
    chart.fillSet(seen, 0, is_open = true)
    chart.fillCompletions
    for head in 0 ..< COUNT_HEADS:
      if not chart.columns[0].isListed(keyCompleted(head, 0)): continue
      let empty = LUT_EMPTY_BY_HEAD[head]
      checkpoint GRAMMAR_EBNF.names[head]
      let choice = chart.choices[chart.choose(head, 0, 0)]
      check (choice.production, chart.traces[choice.trace].size, choice.height) ==
        (empty.production, empty.closed, empty.height)  # `addEmpty`
      inc count_chosen
    check count_chosen >= COUNT_CHOSEN_LEAST  # `Article IX.3`


  test "Chart records no number or lerfu string closed before word that joins it, in either mode":
    # lo namcu .e lo lerfu porsi cu na mulno pu lo valsi pe `PA` .a lo lerfu valsi to `CLL 17.9`
    #     .e `CLL 18.6` toi
    #   .i le nu cuxna lo tricu .e lo ricpau cu tcidu `columns` po'o
    #   .i se ki'u bo `choose` cu cuxna no namcu .e no lerfu porsi poi mulno pu le valsi
    var texts = @TEXTS_PASSES
    for example in EXAMPLES_CLL: texts.add example.rows.join(" ")
    for sentence in SENTENCES_TATOEBA: texts.add sentence.text
    let words = @WORDS_DIGITS & @WORDS_BU & @["by"]  # lo valsi poi jorne lo porsi
    for a in words:
      for b in words: texts.add "le " & a & " " & b & " moi"
    var count = 0
    for text in texts:
      let read = text.terminalsRead
      if read.isNone: continue
      for is_everywhere in [false, true]:
        var chart: Chart
        discard chart.fillSets(read.get, is_everywhere)
        chart.fillCompletions
        for i in 1 ..< read.get.len:
          if not read.get[i].isJoining: continue
          checkpoint "`" & text & "` cu se cipra bu'u li " & $i
          # le nu cuxna cu facki no namcu .e no lerfu porsi poi fanmo pu le valsi
          var is_held = true
          for start in 0 ..< i:
            for head in [HEAD_NUMBER, HEAD_LERFU_STRING]:
              if chart.choose(head, start, i) != CHOICE_NONE: is_held = false
          check is_held
          inc count
    check count >= COUNT_HELD_LEAST  # `Article IX.3`


  test "Chart filled in one mode and then in the other is chart filled anew":
    # lo catlu be le mulcmi poi stali cu facki le srera
    #   .i le pamoi tadji cu tisna le mulcmi
    #   .i ba bo le drata tadji cu tisna le mulcmi
    #   .i ku'i le mulcmi cu ralte lo selcmi pe le pamoi tadji
    for text in TEXTS_PASSES:
      let read = text.terminalsRead.get
      var whole_first, islands_first, whole_fresh, everywhere_fresh: Chart
      discard whole_first.readWhole(read)
      check whole_first.islands(read).mapIt(it.shape) ==
        everywhere_fresh.islands(read).mapIt(it.shape)
      discard islands_first.islands(read)
      check islands_first.readWhole(read).shape == whole_fresh.readWhole(read).shape


  test "Deep nest of whole texts is read text by text, and no chart reads the whole of it":
    privateAccess(Chart)
    privateAccess(ChartsKept)
    for (opener, closer) in [("lu ", "li'u "), ("to ", "toi "), ("tu'e ", "tu'u ")]:
      for count in [COUNT_NESTS, COUNT_NESTS_MORE, LEVELS_MOST]:
        let opened = opener.repeat(count)
        for text in [opened, opened & "mi klama " & closer.repeat(count)]:
          checkpoint opener & $count
          let
            terminals = text.terminalsStream.get
            reading = terminals.readGrammar
          check reading.is_read == (count < LEVELS_MOST)  # `LEVELS_MOST`
          check reading.is_read or reading.is_deep  # `LEVELS_MOST`
          # le temci cu zensmi po'o lo ni le selci'a cu clani to `#1825` toi
          var charts: ChartsKept
          let node = charts.marked(terminals, 0 .. terminals.high)
          check charts.whole.sets.len == 0 and charts.everywhere.sets.len == 0  # `#1825`
          if reading.is_read: continue
          check node.stop.get.expected.len == 0
          check node.children.mapIt(it.at) == toSeq(0 ..< terminals.len)  # `D1 a` pe `#859`


  test "Part before last ends at each place where last part begins, and chart walks shorter list":
    privateAccess(Chart)
    privateAccess(Grammar)
    privateAccess(Production)
    privateAccess(Symbol)
    # ro boi remei be lo jvasni poi fanmo su'o basyjva cu se cipra pa roi
    var
      seen: HashSet[(int, int, bool)]
      bodies: seq[seq[Symbol]]
    for production in GRAMMAR_EBNF.productions:
      let body = production.body
      if body.len < 2 or body[^2].is_terminal: continue
      if not seen.containsOrIncl((body[^2].code, body[^1].code, body[^1].is_terminal)):
        bodies.add body[^2 .. ^1]
    let texts_opened =
      ["to to " & ".i mi klama ".repeat(COUNT_OPENED), "to ".repeat(COUNT_OPENED) & "mi klama"]
    var count_shorter = 0
    for text in @TEXTS_PASSES & @texts_opened:
      let terminals = text.terminalsStream.get
      var chart: Chart
      discard chart.fillSets(terminals, is_everywhere = false)
      chart.fillCompletions
      for body in bodies:
        for low in 0 .. terminals.len:
          let ends = toSeq(low .. terminals.len).filterIt(chart.isDerived(body[0], low, it))
          if ends.len == 0: continue
          for finish in low .. terminals.len:
            let starts_all =
              toSeq(countdown(finish, low)).filterIt(chart.isDerived(body[1], it, finish))
            for high in [finish, finish - 1, (low + finish) div 2]:
              if high < low: continue
              let
                starts = starts_all.filterIt(it <= high)
                walked = toSeq(chart.bounds(body, 0, low, high, finish))
                is_whole = walked.filterIt(it in ends) == starts.filterIt(it in ends)
              if not is_whole or walked.len > max(KEYS_WALKED, ends.len):
                checkpoint text & " " & $body & " " & $(low, high, finish, starts, ends, walked)
                check false  # `bounds`
              if walked.len < starts.len and starts.len > KEYS_WALKED: inc count_shorter
    check count_shorter > 0  # `Chart.ends`


  test "Shorter lists that chart chooses first are all lists that long list is built from":
    # le jicmu tadji cu cipra ro stuzi ca ro nu cadzu
    privateAccess(Chart)
    privateAccess(Grammar)
    privateAccess(Production)
    privateAccess(Symbol)
    var count_apart = 0
    for text in [
      "mi klama " & ".i ba bo mi klama ".repeat(4) & ".i do cadzu .ije mi klama",
      "to to " & ".i mi klama ".repeat(4), "li pa re ci vo mu", "mi .e do .a ti .o ta klama",
      "ta melbi ke cmalu nixli ckule ke'e",  # `CLL 5.36`
    ]:
      let terminals = text.terminalsStream.get
      var chart: Chart
      discard chart.fillSets(terminals, is_everywhere = false)
      chart.fillCompletions
      var chosen = chart  # lo mulcmi poi ro liste cu selcu'a ne'i ke'a
      for head in 0 ..< GRAMMAR_EBNF.names.len:
        if not GRAMMAR_EBNF.lists[head]: continue
        let list = Symbol(is_terminal: false, code: head)
        for start in 0 .. terminals.len:
          for finish in start + 1 .. terminals.len:
            if not chart.isDerived(list, start, finish): continue
            var reached = @[finish]
            for ending in countdown(finish, start + 1):
              if ending notin reached: continue
              for p in GRAMMAR_EBNF.heads[head]:
                let body = GRAMMAR_EBNF.productions[p].body
                if body.len != 2 or body[0] != list: continue
                for bound in countdown(ending - 1, start):
                  if not chart.columns[bound].isListed(keyCompleted(head, start)): continue
                  if chart.isDerived(body[1], bound, ending) and bound notin reached:
                    reached.add bound
            check chart.listsShorter(head, start, finish) == reached[1 .. ^1].sorted
              # `listsShorter`
            if not reached.isSorted(Descending): inc count_apart
            check chosen.choose(head, start, finish) > CHOICE_OPEN
            check chosen.listsShorter(head, start, finish).len == 0  # `listsShorter`
    check count_apart > 0  # su'o cnino stuzi cu jbini re stuzi poi pu se facki


  test "Trace with fewer closed rules at first difference is fewer, however its parts are joined":
    # le jicmu tadji cu liste lo stuzi be ro nu pa javni sinxa cu mulno gi'e karbi le liste
    #   .i ro porsi cu kuspe `start ..< finish`
    var
      rng = initRand(SEED_KEPT)
      traces: seq[Trace] = @[(0, 0, 0, 0, 0), (0, 0, 0, 0, 0)]
      written: seq[tuple[trace, start, finish: int, closed: seq[int]]]
      count, count_equal = 0
    for start in 0 ..< COUNT_PLACES: written.add (TRACE_TERMINAL, start, start + 1, newSeq[int]())
    while written.len < COUNT_TRACES:
      let first = written[rng.rand(written.high)]
      if rng.rand(1.0) < 0.5:
        let closed = rng.rand(1 .. 2)
        written.add (
          traces.close(first.trace, first.finish, closed), first.start, first.finish,
          first.closed & repeat(first.finish, closed)
        )
      else:
        let lasts = written.filterIt(it.start == first.finish)
        if lasts.len == 0: continue
        let last = lasts[rng.rand(lasts.high)]
        written.add (
          traces.join(first.trace, last.trace), first.start, last.finish, first.closed & last.closed
        )
      check traces[written[^1].trace].size == written[^1].closed.len
    for a in written:
      for b in written:
        if (a.start, a.finish) != (b.start, b.finish): continue
        var k = 0  # le pamoi frica
        while k < min(a.closed.len, b.closed.len) and a.closed[k] == b.closed[k]: inc k
        checkpoint $a & " " & $b
        check traces.isFewer(a.trace, b.trace) ==
          (k < b.closed.len and (k == a.closed.len or a.closed[k] > b.closed[k]))  # `isFewer`
        inc count
        if a.trace != b.trace and a.closed == b.closed: inc count_equal
    check count >= COUNT_PAIRS_LEAST and count_equal > 0  # `Article IX.3`


  test "Choice that ends where another ends stays only where it closes fewer rules first":
    # le selci'agri cu vasru no selci'a poi re na'e mulno selcu'a cu dunli ne'i ke'a
    privateAccess(Chart)
    let
      traces = @[(0, 0, 0, 0, 0), (0, 0, 0, 0, 0), (0, 0, 1, 1, 1), (0, 0, 1, 2, 2)]
      held = (trace: 3, bound: 9, pick: 0, previous: 0)  # `first` cu bavla'i le selcu'a
    # le remei cu fanmo le mintu stuzi gi'e dunli lo ka mulgau
    var partials = @[held, (2, 5, 0, 1), (2, 3, 0, 2), (2, 5, 0, 3)]
    partials.settle(1, traces)
    check partials == @[held, (2, 3, 0, 2), (2, 5, 0, 1)]  # `settle` to le pamoi cu stali toi
    # le remoi cu mleca lo ka mulgau
    partials = @[held, (3, 5, 0, 1), (2, 5, 0, 2), (3, 5, 0, 3)]
    partials.settle(1, traces)
    check partials == @[held, (2, 5, 0, 2)]  # `settle`


  test "Work on long text stays at its count, after open quotation and in sentences of BO":
    # le nu sitna cu ka'e fanmo bu'u ro stuzi poi jorne re jufra
    #   .i se ki'u bo da'i ro selcmi cu vasru lo cmima be ro stuzi poi lidne to `#1846` toi
    #   .i zo bo cu gunma ro jufra ta'i lo pritu
    #   .i se ki'u bo no clani liste cu pilno lo cmalu liste to `listsShorter` toi
    privateAccess(Chart)
    for (opener, sentence, count_sentences, counts_items) in TEXTS_LONG:
      var filled, chosen: seq[int]
      for count in [count_sentences, 2 * count_sentences]:
        let terminals = (opener & sentence.repeat(count)).terminalsStream.get
        var chart: Chart
        check chart.readWhole(terminals).is_read  # `#1846`
        filled.add chart.sets.mapIt(it.len).sum
        chosen.add chart.choices.len + chart.traces.len
      checkpoint opener & sentence & $filled & $chosen
      check filled[0] <= counts_items[0] and filled[1] <= counts_items[1]  # `#1846`
      check 100 * chosen[1] <= PERCENT_WORK_MOST * chosen[0]  # `#1846`


  test "Chart holds no trace after text too deep, and drops its traces past their limit":
    privateAccess(Chart)
    var chart: Chart
    for tail in ["klama", "klama lo zarci"]:
      let terminals = ("lo " & "nu ".repeat(DEPTH_MOST) & tail).terminalsStream.get
      check chart.readWhole(terminals).is_deep  # `DEPTH_MOST`
      check chart.traces.len == TRACE_TERMINAL + 1  # `clearChoices`
    let
      terminals = "mi klama lo zarci".terminalsStream.get
      shape = chart.readWhole(terminals).shape
    # le mulcmi cu vimcu lo porsi ca po'o lo nu su'o genvla cu cnino
    for count_traces in [TRACES_MOST, TRACES_MOST + 1]:
      check chart.readWhole("mi klama do".terminalsStream.get).is_read  # `fillSets`
      chart.traces.setLen(count_traces)
      check chart.readWhole(terminals).shape == shape  # `TRACES_MOST`
      check (chart.traces.len < TRACES_MOST) == (count_traces > TRACES_MOST)  # `TRACES_MOST`


  test "Open quotations that one pass cannot nest are read, and an error in them keeps its place":
    # `DEPTH_MOST` cu curmi le mintu te kancu be zo lu poi lamji
    check "lu ".repeat(COUNT_NESTS).terminalsStream.get.readWhole.is_read  # `DEPTH_MOST`
    let past = "lu ".repeat(COUNT_NESTS + 1).terminalsStream.get.readWhole
    check not past.is_read and past.is_deep  # `DEPTH_MOST`
    for (opener, count) in [("lu ", 54), ("to ", 200), ("tu'e ", 120)]:
      checkpoint opener
      check (opener.repeat(count) & "do klama").readText.is_read  # `LEVELS_MOST`
    for (opener, count) in [
      ("lu ", 200), ("to ", 200), ("tu'e ", 200), ("coi lu ", COUNT_NESTS_MORE),
      ("lu do klama joi ", COUNT_NESTS_MORE),
    ]:
      checkpoint opener
      let
        text = opener.repeat(count) & "mi klama ku ku"
        terminals = text.terminalsStream.get
        reading = terminals.readGrammar
      check not reading.is_read and not reading.is_deep  # `chooseEnding`
      check reading.at == terminals.reach  # `solveStopped`
      check terminals.readGrammarMarked.stopFirst == reading.at  # `markPart`
    # lo kravla poi fanmo ne'i pa jufra cu se curmi va'o ji'a lo nu le jufra cu clani
    for unit in ["klama be lu do broda be'o je ", "klama be lu do broda li'u be'o je "]:
      checkpoint unit
      let count = WORDS_FAR div unit.splitWhitespace.len + 1
      check (unit.repeat(count) & "klama").readText.is_read  # `chooseEnding`


  test "Part nested too deep gives its words alone, as islands of its chart do":
    # le pagbu cu dukse fi `DEPTH_MOST`
    #   .i se ki'u bo `addRemains` cu dunda le jalge be `addIslands` secau lo nu tcidu za'u re'u
    var count = 0
    for count_nested in COUNTS_DEEP:
      for text in textsNested(count_nested):
        let terminals = text.terminalsStream.get
        var whole, everywhere: Chart
        let reading = whole.readWhole(terminals)
        if reading.is_read or not reading.is_deep: continue
        checkpoint text
        let
          islands = everywhere.islands(terminals)
          remains = everywhere.remains(reading, terminals)
        check remains.mapIt(it.shape) == islands.mapIt(it.shape)
        inc count
    check count >= COUNT_DEEP_LEAST  # `Article IX.3`


  test "Passes read text of article joined part by part, its open tu'e too":
    let terminals = textJoined().terminalsRead.get
    check terminals.toParts(0, terminals.len).parts.len == COUNT_PARTS_JOINED  # `#849`
    check terminals.readGrammar.is_read


  test "Open quotation holds each word up to the last place where its text and the outer one read":
    for (text, held) in TEXTS_HELD:
      checkpoint text
      check held in text.spansRead("text")  # `settle`
    # ro nenri selci'a cu se cusku
    for (text, spans) in TEXTS_LEFT:
      checkpoint text
      let terminals = text.terminalsStream.get
      check terminals.fault == Fault.None
      check text.spansRead("text") == @[0 .. terminals.high] & spans  # `solve`


  test "Sentence after a broken one is read as after one that reads":
    for text in TEXTS_AFTER:
      checkpoint text
      let
        terminals = text.terminalsStream.get
        tree = terminals.readGrammarMarked
      check tree.leaves == toSeq(0 .. terminals.high)
      check tree.errors.len == 1 and tree.errors[0].leaves == toSeq(1 .. 4)  # `buildText`


  test "Sentence that reads only after another keeps the shape of one that begins a text":
    let
      tree = TEXT_AFTER.terminalsStream.get.readGrammarMarked
      text1 = tree.siblingsAt(0)[^2].children[^1]
    check text1.children[0].is_terminal and text1.children[1].isRule(RULE_FREE)  # `cutBefore`
    check text1.children.len == 3 and text1.children[2].isRule(RULE_PARAGRAPHS)  # `cutBefore`


  test "Error in an open tu'e stands where the text since that tu'e stops, after an error too":
    let errors = TEXT_AFTER_TUHE.terminalsStream.get.readGrammarMarked.errors
    # le pamoi srejge cu vasru le mulselci'a
    check errors[1 .. ^1].mapIt(it.stop.get.at) == @[2, 10]  # `mark`


  test "Closer ends the innermost open text of its kind, except where that text then reads not":
    for (text, spans) in TEXTS_CLOSED:
      checkpoint text
      check text.spansRead("text") == @[0 .. text.splitWhitespace.high] & spans  # `Harm.Closed`


  test "Free modifiers alone stand between TUhE and its first sentence":
    for (text, is_read) in TEXTS_FREE:
      checkpoint text
      let terminals = text.terminalsStream.get
      check terminals.readGrammar.is_read == is_read  # `statement-3`
      check terminals.fault == Fault.None  # `isInnerTuhe`


  test "Part inside a tu'e keeps each word, though a later tu'e could take the closer of the first":
    for text in TEXTS_INNER:
      checkpoint text
      check text.terminalsStream.get.fault == Fault.None  # `TERMINAL_INNER`


  test "Refusal just inside an open tu'e has the rule and the wanted words of one pass":
    privateAccess(ReadingGrammar)
    for text in TEXTS_WANTING:
      checkpoint text
      let
        terminals = text.terminalsStream.get
        (reading, whole) = (terminals.readGrammar, terminals.readWhole)
      check not reading.is_read and reading.at == whole.at  # `refusalAfter`
      check reading.rule == whole.rule and reading.expected == whole.expected  # `refusalAfter`


  test "Random text of parts that start only a tu'e, or a whole text, reads as one chart reads it":
    var
      rng = initRand(SEED_NESTED)
      count_read, count_refused = 0
    for _ in 0 ..< COUNT_INNER:
      var text = (if rng.rand(3) == 0: "" else: "tu'e ") & rng.sample(PARTS_INNER)
      for _ in 0 ..< rng.rand(4):
        text.add " " & rng.sample(JOINTS_INNER) & " " & rng.sample(PARTS_INNER)
      let terminals = text.terminalsStream.get
      if Selmaho.Tuhe.toTerminal notin terminals: continue
      checkpoint text
      check terminals.fault == Fault.None  # `readInner`
      if terminals.readGrammar.is_read: inc count_read else: inc count_refused
    checkpoint $count_read & " " & $count_refused
    check min(count_read, count_refused) >= COUNT_INNER_LEAST  # `Article IX.3`


  test "Part that reads only with sentence before it, or only past an open tu'e, is read so":
    for text in TEXTS_WITH:
      checkpoint text
      let terminals = text.terminalsStream.get
      check terminals.readGrammar.is_read  # `readJoined` .e `mark`
      check terminals.fault == Fault.None  # `readJoined` .e `mark`


  test "Greetings that no sentence stands between are read together once, and later ones alone":
    # da'i pa pagbu poi vasru ro rinsa poi lidne cu rinka lo nu tcidu ro ri za'u re'u
    privateAccess(ChartsKept)
    privateAccess(Marked)
    privateAccess(PartsKept)
    var charts: ChartsKept
    let
      text = "ni'o coi do ".repeat(COUNT_GREETINGS) & ".i mi klama"
      terminals = text.terminalsStream.get
      marked = charts.mark(terminals, is_joining = true)
    check marked.spans[0].len == 6 and marked.spans[1 .. ^2].allIt(it.len == 3)  # `isClash`
    check marked.nodes.len == COUNT_GREETINGS and marked.refused.isNone  # `readAfter`
    check charts.parts.count_terminals < 20  # `VII.10` to no pagbu cu clani toi


  test "Each short text of joining words reads as one pass reads it, alone and in each opener":
    let words = WORDS_LISTED.splitWhitespace.mapIt(it.terminalsStream.get[0])
    var found: seq[string]
    for count in 1 .. COUNT_LISTED:
      for n in 0 ..< words.len^count:
        let text = (0 ..< count).mapIt(words[n div words.len^it mod words.len])
        var listed = @[text]
        for k in 0 .. OPENERS.high:
          if count < COUNT_LISTED: listed.add OPENERS[k].toTerminal & text & CLOSERS[k].toTerminal
        for terminals in listed:
          let fault = terminals.fault
          if fault != Fault.None: found.add $fault & " " & $terminals
    check found == newSeq[string]()  # `CLL 21.1`


  test "Part that cannot follow the text before it is refused at place and by rule of one pass":
    privateAccess(ReadingGrammar)
    for text in TEXTS_AGAINST:
      checkpoint text
      let
        terminals = text.terminalsStream.get
        reading = terminals.readGrammar
      check not reading.is_read  # `joined`
      check terminals.fault == Fault.None  # `refusalAfter`
      if not reading.is_read: check reading.expected.len > 0  # `toContext`
      check reading.expected.allIt(int(it) <= int(TERMINAL_CMENE))  # `ADDITIONS`


  test "Open text ends where grammar lets it, though only one odd place fits, with its tree":
    for text in TEXTS_FITTED:
      checkpoint text
      let terminals = text.terminalsStream.get
      check terminals.readGrammar.is_read  # `solve`
      check terminals.fault == Fault.None  # `TERMINAL_END`


  test "Text counts as read, though its last error made an end move into an earlier sentence":
    privateAccess(Settled)
    let terminals = TEXT_MOVED.terminalsStream.get
    var charts: ChartsKept
    check charts.settle(terminals, Joint.Empty, 0 .. terminals.high, 0).is_read  # `settle`


  test "Error beside an open text stays in its own sentence, and the open text still ends early":
    for (text, errors, ends) in TEXTS_ERRED:
      checkpoint text
      let
        terminals = text.terminalsStream.get
        marked = terminals.readGrammarMarked
      var ends_read: seq[(int, int)]
      marked.addEnds(terminals, ends_read)
      check marked.errors.mapIt(it.leaves[0] .. it.leaves[^1]) == errors  # `solve`
      check ends_read.sorted == ends  # `isEarlier`


  test "Open text ends before a word only where grammar cannot read that word inside it":
    # zo tu'e poi no da fanmo cu vasru ro valsi poi le gerna cu curmi to `mark` toi
    var
      rng = initRand(SEED_NESTED)
      count = 0
    for _ in 0 ..< COUNT_ENDED:
      var chart: Chart
      let
        words = newSeqWith(rng.rand(LENGTHS_ENDED), rng.sample(WORDS_ENDED))
        terminals = words.join(" ").terminalsStream.get
        ends = chart.endsLatest(terminals)
        reading = terminals.readGrammar
      checkpoint words.join(" ")
      check reading.is_read == ends.isSome  # `solve`
      if not reading.is_read or ends.get.len == 0 or terminals.isOuterTuhe(ends.get): continue
      var ends_read: seq[(int, int)]
      reading.tree.addEnds(terminals, ends_read)
      check ends_read.sorted == ends.get  # `isEarlier`
      inc count
    checkpoint $count
    check count >= COUNT_ENDED_LEAST  # `Article IX.3`


  test "Each open text ends where one chart over the whole text ends it, in long texts too":
    # zo tu'e poi no da fanmo cu vasru ro valsi poi le gerna cu curmi to `mark` toi
    privateAccess(Chart)
    var
      rng = initRand(SEED_NESTED)
      count = 0
      texts = TEXTS_WHOLE.mapIt(it.terminalsStream.get)
    let pool = poolSentences()
    for n in 0 ..< COUNT_WHOLE:
      var terminals: seq[Terminal]
      if n mod 3 == 0: terminals.addNested(rng, pool, 2)
      else:
        let words =
          if n mod 3 == 1: newSeqWith(rng.rand(LENGTHS_WHOLE), rng.sample(WORDS_ENDED))
          else: newSeqWith(rng.rand(LENGTHS_PIECES), rng.sample(PIECES_WHOLE))
        terminals = words.join(" ").terminalsStream.get
      if terminals.len in 1 .. WORDS_NESTED_MOST: texts.add terminals
    for terminals in texts:
      var
        chart = Chart(is_ending: true)
        trees: seq[Node]
        ends, ends_whole: seq[(int, int)]
      let
        reading = terminals.readGrammar
        whole = chart.readWhole(terminals, trees)
      checkpoint $terminals.mapIt($it)
      check reading.is_read == whole.is_read  # `solve`
      if not reading.is_read or not whole.is_read: continue
      reading.tree.addEnds(terminals, ends)
      trees[0].addEnds(terminals, ends_whole)
      if ends_whole.len == 0 or terminals.isOuterTuhe(ends_whole): continue
      check ends.sorted == ends_whole.sorted  # `isEarlier`
      inc count
    checkpoint $count
    check count >= COUNT_WHOLE_LEAST  # `Article IX.3`


  test "Text that no end can save is refused at the word and by the rule that a whole search names":
    privateAccess(Chart)
    privateAccess(ChartsKept)
    var
      rng = initRand(SEED_NESTED)
      counts: array[bool, int]  # `true` sinxa lo nu no nu sisku cu fasnu
      texts = TEXTS_STOPPED.mapIt(it.terminalsStream.get)
    let (pool, words) = (poolSentences(), WORDS_LACKING.terminalsStream.get)
    for n in 0 ..< COUNT_LACKING:
      var terminals: seq[Terminal]
      case n mod 4
      of 0: terminals.addDerived(rng, HEADS_WIDE[0], 0, 3 + rng.rand(20), narrow = 70)
      of 1: terminals.addNested(rng, pool, 2)
      of 2: terminals = newSeqWith(rng.rand(LENGTHS_LACKING), rng.sample(words))
      else:
        terminals.add OPENERS[rng.rand(OPENERS.high)].toTerminal
        for _ in 0 .. rng.rand(2): terminals.add pool[rng.rand(pool.high)]
      # lo selci'a poi se katna cu so'e roi se to'e curmi
      if n mod 4 != 2: terminals.setLen(rng.rand(terminals.len))
      if terminals.len in 1 .. WORDS_NESTED_MOST: texts.add terminals
    for terminals in texts:
      checkpoint $terminals.mapIt($it)
      var
        bare = ChartsKept(is_bare: true)
        full: ChartsKept
      let refusal = bare.refusalStrict(terminals)
      # so'u selci'a cu cusku lo drata javni bu'u le mintu stuzi
      #   .i mupli fa lo'u nu to coi klama .i cu ni'o doi lu le'u
      check refusal == full.refusalStrict(terminals)  # `isFirst`
      let is_open = not terminals.isBalanced
      if is_open and refusal.len > 0: inc counts[bare.ending.sets.len == 0]
    checkpoint $counts
    check counts[true] >= COUNT_LACKING_LEAST  # `Article IX.3`
    check counts[false] >= COUNT_SEARCHED_LEAST  # `Article IX.3`


  test "Search for the first error stops there, and reads no word of a sentence after it":
    privateAccess(Chart)
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    for (text, at, count_parts, is_fitting) in TEXTS_FIRST:
      for rest in ["", " .i do cadzu .i mi citka"]:
        checkpoint text & rest
        let terminals = (text & rest).terminalsStream.get
        var charts = ChartsKept(is_bare: true)
        check charts.refusalStrict(terminals).startsWith($at & " ")
        check charts.parts.parts.len == count_parts  # `isFirst`
        check charts.ending.sets.len > 0 == is_fitting  # `isFitting`
    # pa clani selci'a cu se tcidu ta'i le mintu
    for text in TEXTS_LAST:
      checkpoint text
      let
        (opener, rest) = (text[0 .. 2], text[3 .. ^1])
        sentences = "do klama .i ".repeat(WORDS_FAR div 3 + 1)
        terminals = (opener & sentences & rest).terminalsStream.get
      var charts = ChartsKept(is_bare: true)
      check charts.refusalStrict(terminals).startsWith($terminals.len & " ")  # `settle`


  test "Text around an error is read with no tree, where an error says only where it stands":
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    for is_bare in [true, false]:
      var charts = ChartsKept(is_bare: is_bare)
      let terminals = "mi cusku lu le nanmu cu klama le li'u do".terminalsStream.get
      check charts.refusalStrict(terminals).startsWith("8 ")  # `placeAt`
      check charts.parts.parts.len == (if is_bare: 1 else: 2)  # `joinedPart`
    # le sruri pu se tcidu ca lo nu sisku le fanmo be le nenri selci'a
    #   .i se ki'u bo le sruri na se tcidu za'u re'u ta'i lo nu jorne
    for (text, count_parts) in [
      ("mi cusku lu mi klama .i do cusku lu lo nu ko'a", 2),
      ("mi cusku lu mi klama .i do cusku lu lo nu ko'a li'u li'u .i mi klama", 3),
    ]:
      checkpoint text
      var charts = ChartsKept(is_bare: true)
      check charts.refusalStrict(text.terminalsStream.get).len > 0
      check charts.parts.parts.len == count_parts  # `placeKept`


  test "Each pair of words in a text that reads may stand together, and its last word may end one":
    var
      rng = initRand(SEED_NESTED)
      found: HashSet[(int, int)]
    let pool = poolSentences()
    for n in 0 ..< COUNT_LACKING:
      var terminals: seq[Terminal]
      if n mod 3 == 0: terminals.addNested(rng, pool, 2)
      else: terminals.addDerived(rng, HEADS_WIDE[0], 0, 3 + rng.rand(20), narrow = 20)
      if terminals.len == 0 or not terminals.readGrammar.is_read: continue
      checkpoint $terminals.mapIt($it)
      check terminals[^1].isIn(LASTS_TEXT)  # `constructLasts`
      for i in 1 .. terminals.high:
        check terminals[i].isIn(LUT_NEXTS_BY_TERMINAL[int(terminals[i - 1])])  # `constructNexts`
        found.incl (int(terminals[i - 1]), int(terminals[i]))
    checkpoint $found.len
    check found.len >= COUNT_NEXTS_LEAST  # `Article IX.3`
    # va'o lo nu no da cipra lo remei poi to'e curmi kei le liste cu ka'e curmi ro remei
    var count = 0
    for nexts in LUT_NEXTS_BY_TERMINAL:
      for head in 0 ..< LUT_NEXTS_BY_TERMINAL.len: count += ord(not Terminal(head).isIn(nexts))
    checkpoint $count
    check count >= COUNT_NEXTS_REFUSED_LEAST  # `constructNexts`
    # zo le .e zo cu na ka'e fanmo pa selci'a gi'e na ka'e lidne zo cu
    for word in ["le", "cu"]:
      let terminal = word.terminalsStream.get[0]
      check not terminal.isIn(LASTS_TEXT)
      check not Selmaho.Cu.toTerminal.isIn(LUT_NEXTS_BY_TERMINAL[int(terminal)])


  test "Each open text ends where it ends once a whole sentence stands for each broken one":
    # zo tu'e poi no da fanmo cu vasru ro valsi poi le gerna cu curmi to `mark` toi
    var
      rng = initRand(SEED_NESTED)
      count = 0
    let pool = poolSentences()
    privateAccess(Marked)
    for _ in 0 ..< COUNT_STOPPED:
      var terminals: seq[Terminal]
      terminals.addNested(rng, pool, 2)
      terminals.keepItIf(it notin CLOSERS.mapIt(it.toTerminal))
      if terminals.len notin 2 .. WORDS_NESTED_MOST: continue
      if Selmaho.Tuhe.toTerminal in terminals: continue
      swap(terminals[rng.rand(terminals.high)], terminals[rng.rand(terminals.high)])
      var
        charts, charts_repaired: ChartsKept
        spans: seq[Slice[int]]
        ends, ends_repaired: seq[(int, int)]
      let marked = charts.mark(terminals, is_joining = true)
      for node in marked.nodes:
        spans.add node.spansBroken
        node.addEnds(terminals, ends)
      if spans.len == 0 or marked.clash.isSome or not spans.allIt(terminals.isLawful(it)): continue

      # tcidu le mulselci'a poi ro srera cu basti
      let
        (repaired, starts) = terminals.toRepaired(spans)
        marked_repaired = charts_repaired.mark(repaired, is_joining = true)
      if marked_repaired.refused.isSome or marked_repaired.clash.isSome: continue
      for node in marked_repaired.nodes: node.addEnds(repaired, ends_repaired)
      checkpoint $terminals.mapIt($it)
      var kept: seq[(int, int)]  # lo fanmo poi na nenri lo srera
      for item in ends:
        if not spans.anyIt(item[0] in it): kept.add item
      check kept.sorted == ends_repaired.mapIt((starts[it[0]], starts[it[1]])).sorted  # `solve`
      inc count, ord(kept.len > 0)
    checkpoint $count
    check count >= COUNT_STOPPED_LEAST  # `Article IX.3`


  test "Chart that refused a text reads each start of that text as a new chart does":
    # lo jufra poi no da ciska ke'a cu fanta lo nu le selci'a poi lidne cu mulno to `isHeld` toi
    let terminals = "to klama tu'e".terminalsStream.get & TERMINAL_STATEMENT & TERMINAL_STATEMENT
    for count in 0 .. terminals.high:
      var
        chart, chart_new: Chart
        trees: seq[Node]
      check not chart.readWhole(terminals, trees).is_read
      let
        start = terminals[0 ..< count]
        reading = chart.readWhole(start, trees)
      checkpoint $count
      check reading.is_read == chart_new.readWhole(start, trees).is_read  # `fillSets`


  test "Closing word that an outer text needs is left to it, though an inner text is nearer":
    # pa mulcmi cu tcidu ja'i le mintu fanmo
    check TEXT_CLOSER.readText.is_read  # `solve`
    check TEXT_CLOSER.terminalsStream.get.fault == Fault.None  # `solve`


  test "Refusal inside open `tu'e` names each word that can stand before its closing word":
    let stop = TEXT_CLOSED.terminalsStream.get.readGrammarMarked.errors[0].stop.get
    check stop.at == 4  # `refusalAfter`
    check TERMINAL_BRIVLA in stop.expected  # `refusalAfter`


  test "Refusal can name another rule than one pass names, at the same place":
    check TEXT_RULE.terminalsStream.get.fault == Fault.Rule  # `toContext`


  test "Refusal of an open text names the word where one pass stops, and a closed one its own":
    for (text, at, count) in TEXTS_REACHED:
      checkpoint text
      let terminals = text.terminalsStream.get
      check terminals.readGrammar.at == at  # `solveStopped`
      check terminals.reach == count  # `reach`
    for text in TEXTS_BOUND:
      let terminals = text.terminalsStream.get
      check terminals.reach == terminals.len  # `reach`


  test "Refusal inside `tu'e` stands at the first word that no end of it can save":
    # zo tu'e ka'e fanmo pu le srera
    #   .i ku'i le valsi poi lidne le srera cu curmi no fanmo ba vo'a
    for (text, at) in TEXTS_TUHE:
      checkpoint text
      let reading = text.terminalsStream.get.readGrammar
      check not reading.is_read and reading.at == at  # `judge`


  test "Open texts that each end early are read, though many of them stand in it":
    # ro me zo lu cu fanmo pu le bavla'i jufra
    #   .i se ki'u bo re kravla po'o ca'o kalri
    let text = [TEXT_EARLY].cycle(COUNT_SENTENCES).join(" .i ")
    check ("to " & text).readText.is_read  # `settle`


  test "Text whose quotations end where the search does not look is read by one chart":
    for text in TEXTS_BOUND:
      checkpoint text
      check text.readText.is_read  # `solve`
      check text.terminalsStream.get.fault == Fault.None  # `solve`


  test "Text reads or refuses as one chart does, and both readers agree, after words change":
    var
      rng = initRand(SEED_NESTED)
      count_read, count_refused = 0
    let parts = (@TEXTS_BOUND & @TEXTS_CHANGED & TEXT_CLOSER).mapIt(it.splitWhitespace)
    for _ in 0 ..< COUNT_CHANGED:
      var words: seq[string]
      for _ in 0 .. rng.rand(1 .. 3):
        words.insert(rng.sample(parts), (if rng.rand(2) == 0: rng.rand(words.len) else: words.len))
      for _ in 0 .. rng.rand(3):
        case rng.rand(2)
        of 0: words.delete rng.rand(words.high)
        of 1: words.insert(rng.sample(WORDS_CHANGED), rng.rand(words.len))
        else: words[rng.rand(words.high)] = rng.sample(WORDS_CHANGED)
      checkpoint words.join(" ")
      let terminals = words.join(" ").terminalsStream.get
      check terminals.fault == Fault.None  # `solve`
      if terminals.readGrammar.is_read: inc count_read else: inc count_refused
    checkpoint $count_read & " " & $count_refused
    check min(count_read, count_refused) >= COUNT_CHANGED_LEAST  # `Article IX.3`


  test "Words before an error are allowed once the shortest words that grammar wants follow them":
    privateAccess(Chart)
    var
      rng = initRand(SEED_NESTED)
      texts = TEXTS_COMPLETED.mapIt(it.terminalsStream.get)
      count = 0
    for _ in 0 ..< COUNT_DERIVED:
      var terminals: seq[Terminal]
      terminals.addDerived(rng, HEADS_WIDE[0], 0, 3 + rng.rand(20), 50 + rng.rand(45))
      if terminals.len notin 2 .. WORDS_NESTED_MOST: continue
      swap(terminals[rng.rand(terminals.high)], terminals[rng.rand(terminals.high)])
      texts.add terminals
    for k, terminals in texts:
      var
        chart: Chart
        trees: seq[Node]
      let refusal = chart.refusalWhole(terminals)
      check refusal.isSome or k > TEXTS_COMPLETED.high
      if refusal.isNone: continue
      checkpoint $terminals.mapIt($it)
      var completed = terminals[0 ..< refusal.get.at]
      completed.addRests(chart.sets)
      check chart.readWhole(completed, trees).is_read  # `addRests`
      inc count
    checkpoint $count
    check count >= COUNT_COMPLETED_LEAST  # `Article IX.3`


  test "Texts that end early in one sentence are read, though many stand there":
    # ro selci'a .e le fanmo cu vasru vo genvla
    const (ending, count_most) = ("mi noi klama ku'o", WORDS_FAR div 4 - 1)
    for count in [COUNT_NESTS, COUNT_NESTS_MORE, count_most]:
      checkpoint $count
      let text = TEXT_JOINED.repeat(count) & ending
      check text.readText.is_read  # `WORDS_FAR`
      check text.terminalsStream.get.fault == Fault.None  # `solve`
    for text in [
      TEXT_JOINED.repeat(count_most) & ending & " ku", TEXT_INNER.repeat(COUNT_NESTS_MORE),
    ]:
      checkpoint text
      let reading = text.readText
      check not reading.is_read and reading.refusal == RefusalText.Grammar  # `solveStopped`
    check TEXT_EDGE.terminalsStream.get.readGrammar.at == WORDS_FAR - 1  # `mark`


  test "Search reads the near words alone where its chart gets too large before them":
    privateAccess(Chart)
    privateAccess(ChartsKept)
    privateAccess(Run)
    let terminals = TEXT_WIDE.terminalsStream.get
    var charts: ChartsKept
    check not charts.fillEnding(Run(terminals: terminals))
    check charts.ending.isCut(terminals)  # `ITEMS_ENDING_MOST`
    check charts.ending.countItems < 2 * ITEMS_ENDING_MOST
    check TEXT_WIDE.readText.is_read  # `passed`
    # lo srera poi lidne le jimte cu cikre secau lo nu le mulcmi cu tcidu lo darno valsi
    let text = "to do .i " & TEXT_EARLY & " .i do klama".repeat(6 * COUNT_SENTENCES)
    check charts.readGrammarParts(text.terminalsStream.get).parts.allIt(it.stop.isNone)
    for chart in charts.endings:
      check chart.countItems < 2 * ITEMS_ENDING_MOST  # `solveStopped`


  test "Error far in an open text has grammar read the near words alone":
    privateAccess(Chart)
    privateAccess(ChartsKept)
    var charts: ChartsKept
    let text = "lu do klama" & " .i do klama".repeat(WORDS_FAR) & " .i do cu cu"
    discard charts.readGrammarParts(text.terminalsStream.get)
    for chart in charts.endings: check chart.terminals.len < WORDS_NEAR_MOST  # `passed`


  test "Text is read by its far words where no near word gives the end of a quotation":
    for text in TEXTS_FAR:
      checkpoint text
      let terminals = text.terminalsStream.get
      check terminals.len > WORDS_NEAR_MOST
      check text.readText.is_read  # `Search.Whole`
      check terminals.fault == Fault.None  # `mark`
    # le mulcmi cu dukse va'o ji'a lo nu le selci'a cu tordu
    for text in TEXTS_DENSE:
      checkpoint text
      check text.readText.is_read  # `Search.Whole`
      check text.terminalsStream.get.fault == Fault.None  # `isFitting`
    let terminals = TEXT_DENSE_REFUSED.terminalsStream.get
    check terminals.readGrammar.at == terminals.reach  # `Search.Whole`


  test "Error before a place where the limits stop a reader is the one that each reader names":
    for (text, at) in TEXTS_PAST:
      checkpoint text
      let
        terminals = text.terminalsStream.get
        reading = terminals.readGrammar
      check not reading.is_read and not reading.is_deep  # `solve`
      check reading.at == at  # `isFirst`
      check terminals.readGrammarMarked.stopFirst == at  # `markPart`


  test "Text nested too deep is refused at the word that goes too far, in each reader":
    for (text, at) in [
      ("coi " & "nu ".repeat(28) & "klama", 29),
      ("tu'e lo " & "nu ".repeat(28) & "klama cusku do", 30)
    ]:
      checkpoint text
      let
        terminals = text.terminalsStream.get
        reading = terminals.readGrammar
      check not reading.is_read and reading.is_deep  # `DEPTH_MOST`
      check reading.at == at  # `choose`
      check terminals.readGrammarMarked.stopFirst == at  # `choose`
    check ("coi " & "nu ".repeat(27) & "klama").readText.is_read  # `DEPTH_MOST`


  test "Each reader names one word in a refused text whose quotations end in more than one way":
    for text in TEXTS_ENDED:
      checkpoint text
      check text.terminalsStream.get.fault == Fault.None  # `solveStopped`


  test "Chart stops at the same word whether it read the words before or reads them anew":
    privateAccess(Chart)
    privateAccess(ChartsKept)
    privateAccess(Run)
    let terminals = TEXT_WIDE.terminalsStream.get
    var alone: ChartsKept
    discard alone.fillEnding(Run(terminals: terminals))
    let stopped = alone.ending.stopped
    check stopped in 1 ..< terminals.len  # `ITEMS_ENDING_MOST`
    for count in [stopped - 1, stopped + 1, terminals.len]:
      checkpoint $count
      var kept: ChartsKept
      discard kept.fillEnding(Run(terminals: terminals[0 ..< count]), most = int.high)
      check not kept.ending.isCut(terminals[0 ..< count])  # `isCut`
      discard kept.fillEnding(Run(terminals: terminals))
      check kept.ending.stopped == stopped  # `fillSets`
      check kept.ending.reached == stopped  # `reached`
      # lo selcmi poi se lidne le stuzi cu stali
      check kept.ending.sets.countIt(it.len > 0) == max(count, stopped) + 1  # `fillSets`


  test "Text whose open quotations are too many to search is refused as too deep":
    for opener in [Selmaho.Lu, Selmaho.To]:
      checkpoint $opener
      let opened = @[opener.toTerminal].cycle(10 * COUNT_SENTENCES)
      var reading = (opened & "le nanmu ku ku klama".terminalsStream.get).readGrammar
      check not reading.is_read and reading.is_deep  # `ITEMS_WHOLE_MOST`
      check reading.at > COUNT_SENTENCES  # `solve`
      # re zo cu na ka'e lamji ne'i no selci'a
      #   .i se ki'u bo no mulcmi cu nitcu
      reading = (opened & "do cu cu".terminalsStream.get).readGrammar
      check not reading.is_read and not reading.is_deep  # `isFitting`
      check reading.at == opened.len + 2  # `isFirst`


  test "Each of three charts for the ends stays with the text that it read":
    privateAccess(Chart)
    privateAccess(ChartsKept)
    privateAccess(Run)
    var
      charts: ChartsKept
      slots: seq[int]
    # le ci selci'a cu frica simxu to `CHANGED_MOST` toi
    let texts = ["do ", "klama ", "lo "].mapIt(it.repeat(4 * CHANGED_MOST).terminalsStream.get)
    for terminals in texts:
      discard charts.fillEnding(Run(terminals: terminals))
      slots.add charts.at_ending
    check slots.toHashSet.len == COUNT_ENDINGS  # `uses`
    for k in countdown(texts.high, 0):
      let
        (added, half) = ("do".terminalsStream.get, texts[k].len div 2)
        tail = added.cycle(CHANGED_MOST + 1)
      for terminals in [
        texts[k] & added, texts[k] & tail,
        texts[k][0 ..< half] & added & texts[k][half .. ^1] & tail,
      ]:
        # ro genvla poi se lidne le cnino genvla cu se tcidu za'u re'u
        check charts.endings[slots[k]].countShared(terminals) ==
          countPrefix(charts.endings[slots[k]].terminals, terminals)  # `countShared`
        discard charts.fillEnding(Run(terminals: terminals))
        check charts.at_ending == slots[k]  # `countShared`
    # le mulcmi poi pu se pilno pu ro drata cu se basti
    discard charts.fillEnding(Run(terminals: "nu ".repeat(4 * CHANGED_MOST).terminalsStream.get))
    check charts.at_ending == slots[^1]  # `uses`
    # le mulcmi poi ralte so'e lidne genvla cu se cuxna
    #   .i le drata cu frica le pamoi genvla po'o
    let changed = "mi".terminalsStream.get & texts[1][1 .. ^1]
    for slot in 0 ..< COUNT_ENDINGS:
      charts = ChartsKept()
      for k in 0 ..< COUNT_ENDINGS:
        charts.endings[k].terminals = (if k == slot: texts[1] else: changed)
      discard charts.fillEnding(Run(terminals: texts[1]))
      check charts.at_ending == slot  # `fillEnding`


  test "Search for the ends of a sentence is kept while no word that it looked at changes":
    privateAccess(ChartsKept)
    var charts: ChartsKept
    template countSearched(text: string): int =
      ## kancu lo nu pa mulcmi cu sisku ca lo nu tcidu `text`
      let
        terminals = text.terminalsStream.get
        count = charts.uses.max
        parts = charts.readGrammarParts(terminals).parts
      check parts.mapIt(it.shape) == terminals.readGrammarParts.parts.mapIt(it.shape)
      charts.uses.max - count
    # le mulcmi cu sisti bu'u le srera pe le remoi jufra
    const begun = "mi klama .i " & TEXT_EARLY & " .i do cu cu klama .i "
    check countSearched(begun & "do cadzu") > 0  # `Article IX.3`
    for rest in ["do bajra", "do .e mi cu cadzu .i mi klama"]:
      check countSearched(begun & rest) == 0  # `settled`
      check countSearched("do cadzu .i " & begun & rest) == 0  # `moved`
    # le pamoi jufra cu se tcidu ta'i lo nu sepli
    check countSearched(begun.replace("mi klama .i ", "") & "do cadzu") > 0  # `isSettled`
    check countSearched(begun.replace("lu do", "lu do .e mi") & "do cadzu") > 0  # `isSettled`
    # lo valsi pe lo jorne cu galfi le fanmo be le jufra
    for rest in [" .i ba klama", " .i ba bo klama"]:
      check countSearched(TEXT_EARLY & rest) > 0  # `lookedLast`


  test "Words that can join a sentence count as looked at, with the word after them":
    for (text, last) in [(".i klama", 1), (".i ba klama", 2), (".i je ba bo klama", 4)]:
      checkpoint text
      check text.terminalsStream.get.lookedLast(0) == last  # `lookedLast`


  test "Word that changes the ends of an earlier sentence starts a new search for them":
    for (before, after) in TEXTS_EDITED:
      checkpoint after
      var charts: ChartsKept
      discard charts.readGrammarParts(before.terminalsStream.get)
      let
        terminals = after.terminalsStream.get
        kept = charts.readGrammarParts(terminals).parts
      check kept.mapIt(it.shape) == terminals.readGrammarParts.parts.mapIt(it.shape)
        # `isSettled`


  test "Ends kept from a sentence that moved are those that a new search finds there":
    privateAccess(ChartsKept)
    privateAccess(Settled)
    const begun = "do cadzu .i "
    let by = begun.splitWhitespace.len
    for (text, _, _) in TEXTS_ERRED:
      checkpoint text
      let (terminals, moved) = (text.terminalsStream.get, (begun & text).terminalsStream.get)
      var charts, alone: ChartsKept
      discard charts.settle(terminals, Joint.Empty, 0 .. terminals.high, 0)
      let
        kept = charts.settle(moved, Joint.Empty, by .. moved.high, by)
        fresh = alone.settle(moved, Joint.Empty, by .. moved.high, by)
      check (kept.is_read, kept.finish, kept.at, kept.ends) ==
        (fresh.is_read, fresh.finish, fresh.at, fresh.ends)  # `moved`


  test "Ends kept from old sentences go once they hold too many words":
    privateAccess(ChartsKept)
    privateAccess(SettledKept)
    let terminals = (TEXT_EARLY & " .i do cu cu .i do klama").terminalsStream.get
    for (count, count_left) in [(TERMINALS_KEPT_MOST div 2, 2), (TERMINALS_KEPT_MOST, 1)]:
      checkpoint $count
      var charts: ChartsKept
      discard charts.readGrammarParts(terminals)
      check charts.settled.len == 1  # `settle`
      charts.settled.add SettledKept(terminals: newSeq[Terminal](count), turn: -1)
      discard charts.readGrammarParts(terminals)
      check charts.settled.len == count_left  # `startTurn`


  test "Charts for the ends stay between letters, and each other chart goes":
    privateAccess(ChartsKept)
    privateAccess(Chart)
    var charts: ChartsKept
    discard charts.readGrammarParts((TEXT_INCOMPLETE & " .i do cu").terminalsStream.get)
    check charts.ending.sets.len > 0  # `solve`
    charts.forgetSets
    check charts.ending.sets.len > 0 and charts.nested.sets.len == 0  # `forgetSets`


  test "Each error after a text that ends early has grammar read its own words alone":
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    let
      errors = newSeqWith(COUNT_SENTENCES, WORDS_REFUSED)
      terminals = (@[TEXT_EARLY] & errors).join(" .i ").terminalsStream.get
    var charts: ChartsKept
    discard charts.mark(terminals, is_joining = true)
    check charts.parts.count_terminals in 1 .. terminals.len  # `tried`


  test "Reader accepts what one pass accepts, and gives its tree or refusal, over random nests":
    var
      rng = initRand(SEED_NESTED)
      count_early, count_refused = 0
      charts: ChartsKept  # ro selci'a cu tcidu fi le mintu jalge
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    let pool = poolSentences()
    for n in 0 ..< COUNT_NESTED:
      var terminals: seq[Terminal]
      terminals.addNested(rng, pool, 2)
      if terminals.len notin 1 .. WORDS_NESTED_MOST: continue
      checkpoint $terminals.mapIt($it)
      check terminals.fault == Fault.None  # `settle`
      let reading = terminals.readGrammar
      if reading.is_read:
        var ends: seq[(int, int)]
        reading.tree.addEnds(terminals, ends)
        if ends.anyIt(it[1] < terminals.len): inc count_early
      elif terminals.isBalanced: inc count_refused
      # lo jalge poi stali cu mintu lo jalge poi cnino
      if n mod STRIDE_SWEPT == 0: charts.parts.sweep(rng.rand(WORDS_NESTED_MOST))
      let kept = charts.readGrammarParts(terminals, is_kept = true)
      check kept.parts.mapIt(it.shape) == terminals.readGrammarParts.parts.mapIt(it.shape)
        # `readKept`
      check charts.parts.places.len == charts.parts.parts.len  # `sweep`
    checkpoint $count_early & " " & $count_refused
    check count_early >= COUNT_EARLY_LEAST and count_refused >= COUNT_REFUSED_LEAST
      # `Article IX.3`


  test "Text that rules of grammar derive reads where each closer stands, and both readers agree":
    # lo selci'a poi selzba fi lo jufra cu ka'e claxu so'o basyjva
    var
      rng = initRand(SEED_NESTED)
      count_balanced = 0
    for _ in 0 ..< COUNT_DERIVED:
      var terminals: seq[Terminal]
      let narrow = [20, 50, 70, 85, 95][rng.rand(4)]
      terminals.addDerived(rng, HEADS_WIDE[0], 0, 3 + rng.rand(20), narrow)
      if rng.rand(1) == 0: terminals = terminals.terminalsBalanced(rng)
      if rng.rand(3) == 0 and terminals.len > 1:
        swap(terminals[rng.rand(terminals.high)], terminals[rng.rand(terminals.high)])
      if terminals.len notin 1 .. WORDS_NESTED_MOST: continue
      checkpoint $terminals.mapIt($it)
      check terminals.fault == Fault.None  # `CLL 21.1`
      let is_nested = terminals.anyIt(it in OPENERS.mapIt(it.toTerminal))
      if is_nested and terminals.isBalanced and terminals.readGrammar.is_read: inc count_balanced
    checkpoint $count_balanced
    check count_balanced >= COUNT_DERIVED_LEAST  # `Article IX.3`


  test "Broken sentence of a quotation is one error in its place, and its neighbours read alone":
    var
      rng = initRand(SEED_NESTED)
      pool: seq[seq[Terminal]]
    let broken = WORDS_REFUSED.terminalsStream.get
    for sentence in SENTENCES_TATOEBA:
      let read = sentence.text.terminalsRead
      if read.isNone or read.get.anyIt(it.isAmong(CUTTING)): continue
      let reading = read.get.readGrammar
      if reading.is_read and reading.tree.spans("statement") == @[0 .. read.get.high]:
        pool.add read.get
    for n in 0 ..< COUNT_QUOTES:
      let
        kind = rng.rand(OPENERS.high)
        count = rng.rand(1 .. 5)
        at = rng.rand(count)
        depth = rng.rand(2)
      var
        terminals: seq[Terminal]
        parts: array[3, Slice[int]]  # lo jufra poi lidne ku'o .e le srera .e lo bavla'i jufra
      # `depth` cu te kancu lo drata nenri selci'a poi sruri
      for _ in 0 ..< depth:
        terminals.add "mi cusku lu mi klama .i mi cusku lu".terminalsStream.get
      if OPENERS[kind] != Selmaho.Tuhe: terminals.add "mi klama".terminalsStream.get
      let opener = terminals.len
      terminals.add OPENERS[kind].toTerminal
      for k in 0 .. count:
        if k == at: parts[0] = opener + 1 .. terminals.high
        if k > 0: terminals.add Selmaho.I.toTerminal
        terminals.add (if k == at: broken else: rng.sample(pool))
        if k == at: parts[1] = parts[0].b + 1 .. terminals.high
      parts[2] = parts[1].b + 1 .. terminals.high
      # zo tu'e poi ca'o kalri gi'e nenri no selci'a cu fendi le mulselci'a to `mark` toi
      if rng.rand(1) == 0 or (depth == 0 and OPENERS[kind] == Selmaho.Tuhe):
        terminals.add CLOSERS[kind].toTerminal
        for _ in 0 ..< 2 * depth: terminals.add Selmaho.Lihu.toTerminal
      checkpoint $terminals.mapIt($it)
      let tree = terminals.readGrammarMarked
      check tree.leaves == toSeq(0 .. terminals.high)
      # le srera cu kuspe pa jufra po'o
      let errors = tree.errors
      check errors.len == 1 and errors[0].leaves == toSeq(parts[1])  # `buildText`
      check errors[0].stop.get.at == parts[1].b - 1  # le remoi me zo cu
      # ro drata jufra cu se tcidu ta'i lo nu sepli
      let siblings = tree.siblingsAt(opener)
      for part in [parts[0], parts[2]]:
        if part.len == 0: continue
        let
          alone = terminals[part].readGrammar
          nodes = siblings.filterIt(it.leaves.len > 0 and it.leaves[0] in part and it.stop.isNone)
          inner = nodes.mapIt(it.shape(part.a)).join(" ")
        check alone.is_read
        check alone.tree.shape == (if OPENERS[kind] == Selmaho.Tuhe: "0(" & inner & ")" else: inner)
          # `join`


  test "Sweep of kept trees drops those that no reading used for longest":
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    # re nu tcidu cu pilno lo'u mi klama le'u .e lo'u lu li'u le'u
    #   .i pa nu tcidu cu pilno lo'u klama do le'u
    for (most, count_left) in [(0, 2), (2, 2), (5, 2), (6, 3)]:
      checkpoint $most
      var charts: ChartsKept
      for text in ["lu mi klama li'u", "lu klama do li'u", "lu mi klama li'u"]:
        discard charts.readGrammarParts(text.terminalsStream.get)
      check charts.parts.count_terminals == 6
      charts.parts.sweep(most)
      check charts.parts.parts.len == count_left  # `sweep`
      # le jalge poi stali cu du le jalge poi le romoi nu tcidu cu pilno ke'a
      #   .i pa nu tcidu cu krasi lo nu `sweep` cu gunka va'o lo nu le te kancu cu dukse
      charts.parts.count_terminals = TERMINALS_KEPT_MOST + 1
      discard charts.readGrammarParts("lu mi klama li'u".terminalsStream.get)
      check charts.parts.parts.len == count_left  # `sweep`
      check charts.parts.count_terminals == 2 * count_left  # `readGrammarParts`


  test "Charts kept from one text to the next give each text the answer that new charts give":
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    privateAccess(ReadingGrammar)
    var
      rng = initRand(SEED_NESTED)
      charts: ChartsKept
      counts: array[bool, int]
      trees: seq[Node]
      terminals: seq[Terminal]
    let (pool, words) = (poolSentences(), WORDS_LACKING.terminalsStream.get)
    for n in 0 ..< COUNT_CHARTS_KEPT:
      # ro ci bavla'i selci'a cu frica le purci pa genvla
      if n mod 4 == 0 or terminals.len == 0:
        terminals.setLen(0)
        if n mod 3 == 0: terminals.addDerived(rng, HEADS_WIDE[0], 0, 3 + rng.rand(20), narrow = 40)
        else: terminals.addNested(rng, pool, 2)
      else:
        let at = rng.rand(terminals.high)
        case rng.rand(2)
        of 0: terminals.delete at
        of 1: terminals[at] = rng.sample(words)
        else: terminals.insert(rng.sample(words), at)
      if terminals.len > WORDS_NESTED_MOST: continue
      checkpoint $terminals.mapIt($it)
      trees.setLen(0)
      let
        kept = charts.readTree(terminals, trees, is_kept = true)
        alone = terminals.readGrammar
      check kept.is_read == alone.is_read
      inc counts[kept.is_read]
      if kept.is_read:
        check trees.len == 1 and trees[0].shape == alone.tree.shape
        continue
      check (kept.at, kept.rule, kept.opened) == (alone.at, alone.rule, alone.opened)
      check (kept.expected, kept.wanted) == (alone.expected, alone.wanted)
      check kept.is_deep == alone.is_deep
    checkpoint $counts
    for count in counts: check count >= COUNT_CHARTS_KEPT div 8  # `Article IX.3`

    # lo jalge poi no nu tcidu cu pilno ke'a cu se vimcu va'o lo nu le te kancu cu dukse
    charts.parts.count_terminals = 3 * max(TERMINALS_KEPT_MOST, charts.parts.count_stayed)
    discard charts.readTree(terminals, trees, is_kept = true)
    check charts.parts.count_terminals < 2 * TERMINALS_KEPT_MOST  # `startTurn`


  test "Text past a limit of the chart gets the same answer from charts that read it before":
    for text in TEXTS_AGAIN:
      checkpoint text
      let
        terminals = text.terminalsStream.get
        alone = terminals.readGrammar
      check not alone.is_read
      var
        charts: ChartsKept
        trees: seq[Node]
      for _ in 1 .. 3:
        let kept = charts.readTree(terminals, trees, is_kept = true)
        check (kept.is_read, kept.at, kept.rule, kept.is_deep) ==
          (alone.is_read, alone.at, alone.rule, alone.is_deep)  # `readTree`


  test "Sentence beside an open quotation stays for the next letter, in a whole text too":
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    for (text, count) in [
      ("mi klama .i do cusku lu ko'a", 3), ("mi klama .i do cusku lu ko'a li'u", 2)
    ]:
      checkpoint text
      var charts: ChartsKept
      discard charts.readGrammarParts(text.terminalsStream.get)
      check charts.parts.parts.len == count  # `unclosed`


  test "Sentence that stays is read once, though no quotation stands in it":
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    for is_kept in [true, false]:
      checkpoint $is_kept
      var
        charts: ChartsKept
        trees: seq[Node]
      for (text, count) in [
        ("mi klama .i do cadzu", 5), ("mi klama .i do sutra cadzu", 4), ("mi klama .i do cadzu", 0),
      ]:
        let before = charts.parts.count_terminals
        check charts.readTree(text.terminalsStream.get, trees, is_kept).is_read
        check charts.parts.count_terminals - before == (if is_kept: count else: 0)  # `readKept`


  test "Edit of a quotation past limit of kept trees drops no sentence that it does not change":
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    var sentences: seq[string]
    for k in 0 ..< COUNT_LONG: sentences.add "mi" & " .e do".repeat(k) & " klama"
    let
      at = COUNT_LONG * 4 div 5  # le stuna'u pe le jufra poi se galfi
      whole = ("lu " & sentences.join(" .i ")).terminalsStream.get
    check whole.len > TERMINALS_KEPT_MOST
    var charts: ChartsKept
    discard charts.readGrammarParts(whole)
    # pa nu galfi cu rinka re nu tcidu
    #   .i le pamoi cu tcidu le selci'a poi selfa'o le se galfi
    let count = charts.parts.parts.len
    for n in 1 .. COUNT_EDITS_LONG:
      sentences[at] = "do" & " .e mi".repeat(n) & " cu klama"  # le genvla be ri na se rapli
      for last in [at, sentences.high]:
        discard charts.readGrammarParts(
          ("lu " & sentences[0 .. last].join(" .i ")).terminalsStream.get)
      check charts.parts.parts.len == count + n  # `sweep`
    # lo tricu poi no nu tcidu cu pilno ke'a cu se vimcu va'o lo nu le te kancu cu dukse
    charts.parts.count_terminals = 3 * whole.len
    discard charts.readGrammarParts(whole)
    check charts.parts.parts.len == count + 1  # `sweep`


  test "Text whose open quotations could end in very many ways reads as one pass reads it":
    check TEXT_TRIED.terminalsStream.get.fault == Fault.None  # `solve`


  test "Edit in an open quotation of an incomplete sentence reads few runs of words again":
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    for (count_sentences, count_most) in COUNTS_PARTS_LETTER:
      var
        charts: ChartsKept
        sentences = newSeqWith(count_sentences, "do")
      template read() =
        ## tcidu le mulselci'a
        let text = TEXT_INCOMPLETE & " .i " & sentences.join(" .i ")
        discard charts.readGrammarParts(text.terminalsStream.get)
      read()
      for n, at in [0, count_sentences div 2, count_sentences - 1]:
        let count = charts.parts.parts.len
        sentences[at] = "do" & " .e do".repeat(n + 1)  # le genvla be ri na se rapli
        read()
        checkpoint $count_sentences & " " & $at & " " & $(charts.parts.parts.len - count)
        check charts.parts.parts.len - count in 1 .. count_most  # `readKept`


  test "Nested text is refused as too deep only where its whole tree passes the limit of levels":
    var
      rng = initRand(SEED_NESTED)
      count_read, count_deep = 0
    for _ in 0 ..< COUNT_CHAINS:
      let
        terminals = rng.terminalsChained
        reading = terminals.readGrammar
      checkpoint $terminals.mapIt($it)
      check terminals.fault == Fault.None  # `buildPart`
      check terminals.leavesParts == toSeq(0 .. terminals.high)  # `markPart`
      if reading.is_read:
        check reading.tree.levels <= LEVELS_MOST  # `LEVELS_MOST`
        inc count_read
      elif reading.is_deep: inc count_deep
    checkpoint $count_read & " " & $count_deep
    check min(count_read, count_deep) >= COUNT_CHAINS_LEAST  # `Article IX.3`
    for (text, is_read) in TEXTS_CHAINED:
      checkpoint text
      let
        terminals = text.terminalsStream.get
        reading = terminals.readGrammar
      check reading.is_read == is_read and (is_read or reading.is_deep)  # `LEVELS_MOST`
      check terminals.leavesParts == toSeq(0 .. terminals.high)  # `markPart`
      check terminals.readGrammarParts.parts.allIt(it.levels <= LEVELS_MOST)  # `buildPart`
      if is_read: check reading.tree.levels <= LEVELS_MOST
      elif text.startsWith("lu ni'o"):
        check reading.at > LEVELS_MOST and terminals[reading.at] == Selmaho.Niho.toTerminal
          # `buildText` le stuzi cu krasi le pamoi ju'agri poi dukse
