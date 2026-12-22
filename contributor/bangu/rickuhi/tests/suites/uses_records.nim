## Hold each `ri` that records of parser held at `76d5df67`, beside sumti it repeats by CLL 7.6.
##   Writer of records meant other sumti in many of them (`PROVENANCE.md`, Uses in records).
##   So each one tests count, and none of them tests guess of what writer meant.
##   Text is cut to sentences from antecedent to `ri`, so each one reads alone.
##     Cost: text before antecedent, which count never reaches, goes untested here.
##     Suite `test_laws.nim` reads whole records of parser at its pin.

{.experimental: "strictFuncs".}


type Use* = object  ## Define one passage of record that holds `ri`.
  place* {.requiresInit.}: string  ## Name record and line of first `ri`, at `76d5df67`.
  text* {.requiresInit.}: string  ## Hold sentences from first antecedent to last `ri`.
  antecedents* {.requiresInit.}: seq[string]  ## Hold sumti that each `ri` repeats, in order.


const  #  List uses, in order of record.
  COUNT_USES* = 55  ## Count `ri` of records at `76d5df67` (#918).
  USES* = [
    Use(
      place: "README.md:5",
      text: ".i le genturfa'i cu ka'e tcidu ro drani lojbo se ciska .i ri tcidu lo lojbo valsi " &
          ".e lo porsi be lo valsi .e lo se ciska",
      antecedents: @["ro drani lojbo se ciska"]
    ),
    Use(
      place: "README.md:10",
      text: ".i le genturfa'i cu to'e curmi ro drata se ciska gi'e cusku lo javni poi to'e " &
          "curmi ri",
      antecedents: @["ro drata se ciska"]
    ),
    Use(
      place: "README.md:42",
      text: ".i ro valsi cu ponse lo denpa poi lidne ri .e lo nu basna poi lo barda lerfu cu " &
          "sinxa ke'a",
      antecedents: @["ro valsi"]
    ),
    Use(
      place: "README.md:86",
      text: ".i le genturfa'i cu tcidu lo'u mibro da le'u fi zoi gy. MIbroda .gy. noi lo barda " &
          "lerfu be ri cu sinxa lo nu basna zo mibro",
      antecedents: @["lo'u mibro da le'u"]
    ),
    Use(
      place: "README.md:115",
      text: ".i vi lo sumti pe zo le cu denpa lo selbri be ri",
      antecedents: @["zo le"]
    ),
    Use(
      place: "README.md:153",
      text: "ro gerna valsi cu vasru lo klesi be ri mu'u la'o gy. LI .gy. .a la'o gy. PA .gy. " &
          ".i ba bo ri vasru lo namcu pe lo krasi be ro valsi be'o .e lo namcu pe lo fanmo be " &
          "ri .e lo lerfu be ri",
      antecedents: @["ro gerna valsi", "la'o gy. PA .gy", "ro valsi", "ro valsi"]
    ),
    Use(
      place: "README.md:158",
      text: ".i lo javni poi se cmene cu vasru no namcu pe lo pagbu be lo se ciska ki'u lo nu " &
          "lo pezli be ri cu jarco lo pagbu",
      antecedents: @["lo se ciska"]
    ),
    Use(
      place: "README.md:170",
      text: "la'o gy. readTextMarked .gy. cu tcidu lo se ciska .i ri simsa la'o gy. readText " &
          ".gy. .i ku'i ri tcidu ji'a lo valsi poi se lidne ro srera",
      antecedents: @["lo se ciska", "la'o gy. readText .gy"]
    ),
    Use(
      place: "README.md:172",
      text: ".i se ki'u bo lo drata samtci cu ka'e cikre lo se ciska ja'i lo tricu be ri",
      antecedents: @["lo se ciska"]
    ),
    Use(
      place: "README.md:179",
      text: ".i vi lo nu le gerna cu sisti kei lo srera jgena cu vasru lo namcu pe lo stuzi .e " &
          "lo javni poi sisti vi .i ri vasru ji'a lo klesi be ro gerna valsi poi le gerna ka'e " &
          "tcidu ke'a vi",
      antecedents: @["lo javni poi sisti vi"]
    ),
    Use(
      place: "README.md:211",
      text: ".i le srera jgena cu vasru lu mi klama li'u noi jufra .i ba bo ri vasru zo le po'o",
      antecedents: @["lu mi klama li'u noi jufra"]
    ),
    Use(
      place: "README.md:218",
      text: ".i zo su cu fanmo lo se ciska poi lidne ri",
      antecedents: @["zo su"]
    ),
    Use(
      place: "README.md:224",
      text: ".i ro se ciska valsi poi se lidne zo fa'o cu se tcita zoi gy. Stream .gy. gi'e " &
          "ralte lo stuzi be ri",
      antecedents: @["zoi gy. Stream .gy"]
    ),
    Use(
      place: "README.md:226",
      text: ".i ro pagbu be le genturfa'i cu se cmene lo valsi pe la'o gy. CLL .gy. .i lo lerfu " &
          "be ri cu mintu lo lerfu poi la'o gy. CLL .gy. cu ciska ke'a",
      antecedents: @["la'o gy. CLL .gy"]
    ),
    Use(
      place: "README.md:247",
      text: "la'o gy. initReaderLive .gy. cu zbasu lo tcidu be lo jmive se ciska .i ri tcidu ro " &
          "pagbu be lo se ciska ca lo nu le pagbu cu klama to la'o gy. #859 .gy. toi",
      antecedents: @["lo jmive se ciska"]
    ),
    Use(
      place: "README.md:248",
      text: ".i ro jufra cu se benji fi la'o gy. NIF .gy. ca lo nu lo jufra poi se lidne ri cu " &
          "cfari",
      antecedents: @["la'o gy. NIF .gy"]
    ),
    Use(
      place: "README.md:254",
      text: ".i ro cenba pe la'o gy. push .gy. cu jarco lo stuzi poi le se ciska be fi la'o gy. " &
          "NIF .gy. cu se katna bu'u ke'a .e lo stuzi poi le katna cu cfari bu'u ke'a ne'i lo " &
          "lojbo se ciska .i ba bo ri jarco lo jgena poi se benji .e lo rebla",
      antecedents: @["lo lojbo se ciska"]
    ),
    Use(
      place: "README.md:298",
      text: "la'o gy. mergeParts .gy. cu jmina lo pagbu ja'i lo se ciska be fi la'o gy. NIF " &
          ".gy. po'o noi lo papri .a lo cikre cu ponse ke'a .i ri vimcu ro valsi poi se vimcu " &
          ".e zo fa'o .e ro valsi poi se lidne zo fa'o .e ro pagbu poi lidne zo su noi romoi .i " &
          "ba bo ri jmina ro porsi be lo pagbu poi vasru no srera ta'i lo nu tcidu le mulno se " &
          "ciska",
      antecedents: @["lo cikre", "zo su noi romoi"]
    ),
    Use(
      place: "README.md:301",
      text: ".i va'o lo nu no srera cu stali kei ri jarco lo se ciska be fi la'o gy. NIF .gy. " &
          "pe lo nu tcidu le mulno se ciska ro lerfu",
      antecedents: @["no srera"]
    ),
    Use(
      place: "README.md:345",
      text: ".i ne'i le cimoi se ciska zo le cu denpa lo selbri be ri ba lo fanmo",
      antecedents: @["zo le"]
    ),
    Use(
      place: "README.md:349",
      text: ".i se ki'u bo le pagbu cu stali .i lo pagbu poi sruri ri cu se jmina",
      antecedents: @["le pagbu"]
    ),
    Use(
      place: "README.md:358",
      text: ".i lo nu jmina cu to'e curmi lo se ciska be fi la'o gy. NIF .gy. po'o poi na se " &
          "tcidu gi'a vasru lo tarmi poi le ciska be fi la'o gy. NIF .gy. cu na ciska ke'a .i " &
          "ba bo ri cusku lo namcu be lo jgena be'o noi krasi li no ba le re minde .e lo krinu " &
          "to la'o gy. suites/test_merge.nim .gy. toi",
      antecedents: @["la'o gy. NIF .gy"]
    ),
    Use(
      place: "README.md:363",
      text: ".i lo papri cu cpacu ri sepi'o lo jgena po'u la'o gy. script .gy.",
      antecedents: @["lo papri"]
    ),
    Use(
      place: "README.md:370",
      text: ".i va'o lo nu le se ciska cu se to'e curmi kei ri jarco la'o gy. null .gy.",
      antecedents: @["le se ciska"]
    ),
    Use(
      place: "README.md:372",
      text: ".i la'o gy. push(piece) .gy. .e la'o gy. finish() .gy. pe ri cu jarco lo nupre be " &
          "lo cenba po'u la'o gy. {at, start, text, tail} .gy. simsa lo nu la'o gy. push .gy. " &
          "cu jarco ri ne'i la'o gy. Nim .gy. .i la'o gy. nif() .gy. pe ri cu jarco lo nupre be " &
          "lo se ciska be fi la'o gy. NIF .gy. ca",
      antecedents: @["la'o gy. push(piece) .gy", "la'o gy. push .gy", "la'o gy. Nim .gy"]
    ),
    Use(
      place: "README.md:378",
      text: ".i va'o lo drata ri tcidu pa jufra ca ro nu la'o gy. event loop .gy. cu carna",
      antecedents: @["lo drata"]
    ),
    Use(
      place: "README.md:387",
      text: ".i lo samtci pe la'o gy. Nim .gy. cu sabji ri",
      antecedents: @["la'o gy. Nim .gy"]
    ),
    Use(
      place: "README.md:391",
      text: ".i la'o gy. koch drive .gy. cu pilno le minde .i ba bo ri jdice lo lerfu tarmi pe " &
          "lo jitro papri",
      antecedents: @["le minde"]
    ),
    Use(
      place: "README.md:440",
      text: ".i ro xusra cu sitna lo krasi be ri",
      antecedents: @["ro xusra"]
    ),
    Use(
      place: "README.md:447",
      text: ".i le vi se gunka cu ralte le re liste ta'i lo samtci pagbu pe la'o gy. Nim .gy. " &
          "ne'i la'o gy. src/lojban_parser/lists/ .gy. .i ri ralte lo valsi .e lo rafsi be ro " &
          "gismu .e lo valsi .e lo selma'o be ro cmavo",
      antecedents: @["la'o gy. src/lojban_parser/lists/ .gy"]
    ),
    Use(
      place: "README.md:502",
      text: ".i lo minde po'u la'o gy. drive .gy. cu nitcu la'o gy. Chromium .gy. poi la'o gy. " &
          "LOJBAN_CHROMIUM .gy. cu cmene ke'a .i ri ka'e du la'o gy. Chrome .gy. .a la'o gy. " &
          "headless shell .gy. pe ri",
      antecedents: @["la'o gy. LOJBAN_CHROMIUM .gy", "la'o gy. Chrome .gy"]
    ),
    Use(
      place: "README.md:503",
      text: ".i va'o lo drata ri cpacu la'o gy. headless shell .gy. pe la'o gy. Chrome for " &
          "Testing 153.0.8010.12 .gy. lo vreji be le vi se gunka .i ri kalri la'o gy. headless " &
          "shell .gy. fi la'o gy. unzip .gy. noi lo minde po'u la'o gy. system .gy. cu cusku ke'a",
      antecedents: @["lo drata", "le vi se gunka"]
    ),
    Use(
      place: "README.md:521",
      text: ".i lo valsi poi galfi lo pu valsi mu'u zo si .a zo li'u cu katna lo se ciska be fi " &
          "la'o gy. NIF .gy. bu'u lo stuzi be lo se galfi be ri",
      antecedents: @["la'o gy. NIF .gy"]
    ),
    Use(
      place: "README.md:556",
      text: ".i lo se ciska be fi la'o gy. NIF .gy. pe le genturfa'i cu jorne ro valsi lo stuzi " &
          "be ri ne'i lo lojbo se ciska",
      antecedents: @["ro valsi"]
    ),
    Use(
      place: "README.md:561",
      text: ".i le genturfa'i cu ralte ro srera bu'u lo stuzi be ri",
      antecedents: @["ro srera"]
    ),
    Use(
      place: "README.md:587",
      text: ".i la'o gy. PROVENANCE.md .gy. cu cmene ro klesi kansa lo javni .e lo namcu be ri",
      antecedents: @["lo javni"]
    ),
    Use(
      place: "GLOSSARY.md:4",
      text: "le vi se gunka cu genturfa'i .i ri tcidu lo lojbo valsi ja'i la'o gy. The Complete " &
          "Lojban Language .gy. noi se cmene zoi gy. CLL .gy.",
      antecedents: @["le vi se gunka"]
    ),
    Use(
      place: "GLOSSARY.md:37",
      text: ".i lo rafsi cu vasru ci lerfu gi'a du pa gismu .iju lo fanmo karsna be ri cu se " &
          "vimcu",
      antecedents: @["pa gismu"]
    ),
    Use(
      place: "GLOSSARY.md:42",
      text: ".i ro valsi cu galfi lo valsi poi se lidne ri",
      antecedents: @["ro valsi"]
    ),
    Use(
      place: "GLOSSARY.md:47",
      text: "pa valsi pe lo tanru ge'u joi lo cmavo poi jorne ri",
      antecedents: @["lo tanru"]
    ),
    Use(
      place: "PROVENANCE.md:2265",
      text: "zo su cu fanmo lo se ciska poi lidne ri",
      antecedents: @["zo su"]
    ),
    Use(
      place: "PROVENANCE.md:2272",
      text: ".i lo genja be le se ciska poi se lidne zo su noi romoi cu vasru lo tricu pe ro se " &
          "ciska poi lidne ri ca lo krasi",
      antecedents: @["zo su noi romoi"]
    ),
    Use(
      place: "PROVENANCE.md:2336",
      text: ".i la'o gy. suites/test_grammar.nim .gy. cu cipra ji'a .i ri tcidu zo lu poi stali " &
          "lo ka kalri ba lo nu katna",
      antecedents: @["la'o gy. suites/test_grammar.nim .gy"]
    ),
    Use(
      place: "PROVENANCE.md:2582",
      text: ".i le valsi cu zvati pa jgena poi vasru le valsi po'o .i le jgena poi se lidne ri " &
          "cu ponse le mintu se kuspe",
      antecedents: @["le valsi po'o"]
    ),
    Use(
      place: "PROVENANCE.md:2616",
      text: "zo su cu fanmo lo se ciska poi lidne ri",
      antecedents: @["zo su"]
    ),
    Use(
      place: "PROVENANCE.md:4066",
      text: ".i la'o gy. readText .gy. cu to'e curmi le se ciska bu'u lo fanmo be ri ze'a la'o " &
          "gy. 84 ms .gy. .e la'o gy. 81 ms .gy.",
      antecedents: @["le se ciska"]
    ),
  ]
