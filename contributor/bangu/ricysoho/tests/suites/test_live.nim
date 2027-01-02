## cipra lo du'u lo tcidu be lo mivyselci'a cu mapti lo flalu pe vo'a to `#859` toi
##   .i ca lo fanmo lo selci'a poi ro spisa be ke'a cu se tcidu ta'i lo porsi cu jarco `NIF` pe lo
##       pagbu be le selci'a poi se tcidu ta'i lo mulno to `toNifParts` pe `readTextParts` toi
##   .i ro stuzi pe le re selci'a be fi `NIF` cu mintu va'o ro nu le spisa cu katna le selci'a
##
## ni'o lo spisa cu jalge lo cunso nu katna poi seljdi lo tsiju
##   .i le nu katna cu ka'e zvati ne'i lo valsi
##   .i le cipra cu katna ro boi remoi se ciska pe le selci'aste ge'u .e lo selci'a poi selzba fi lo
##       valsi poi galfi lo pu valsi to `texts_built.nim` toi
##   .i ki'u bo le selci'aste cu vasru so'u le valsi
##   .i ne'i le flalu pe lo jdima ro selci'avla cu spisa
##
## ni'o ro cenba cu katna `NIF` ne'i le se ralte po'o
##   .i `NIF` poi stali ba le cenba cu mintu `NIF` poi le tcidu cu ralte ke'a
##   .i pu lo fanmo `NIF` .e le rebla pe ro cenba cu mintu `NIF` pe lo pagbu be lo selci'a poi ca
##       zvati gi'e fanmo bu'u lo romoi sinxa poi jbini lo valsi be'o poi se tcidu ta'i pa
##       mulji'eselci'a
##   .i se ki'u bo le tricu cu zenba ta'i lo nu le selci'a poi ca zvati cu jarco le tricu
##
## ni'o ro cenba cu jorne le selci'a
##   .i ro valsi pe `NIF` poi le cenba cu ralte ke'a fanmo bu'u lo stuzi poi na se lidne le krasi be
##       le cenba
##   .i ro valsi pe lo jgena poi le cenba cu jarco ke'a krasi bu'u lo stuzi poi na lidne le krasi be
##       le cenba
##
## ni'o le pagbu be le selci'a cu cirko no pagbu be le tricu
##   .i `assembleText` zbasu lo tricu poi `readGrammar` jarco ke'a ku'o fi le pagbu
##
## ni'o lo spisa poi selka'a fi lo jufra to `toSentences` toi zi'e poi ro jufra pe ke'a se tcidu
##     ta'i lo porsi cu jarco ne'i pa cenba to `combine` toi lo selja'o be lo spisa poi se tcidu
##     ta'i lo mulno
##   .i le selja'o cu vasru `NIF` pe lo pagbu be le selci'a ca lo fanmo
##   .i ji'a `NIF` selra'e gi'e zenba
##   .i ji'a le cenba cu jorne le selci'a
##
## ni'o le spisa cu jalge lo nu jmina ro le jufra
##   .i ro jufra cu vasru pa cmavo be zoi gy. I .gy. .a zoi gy. NIhO .gy. be'o noi pamoi valsi be le
##       jufra
##
## ni'o jdima fa lo nu lo stuzi poi se tcidu ca ro nu tcidu cu zenba ca lo nu le selci'a cu zmadu lo
##     ka clani
##   .i va'o lo nu ro valsi pe lo seljonju'a pe `Tatoeba` spisa kei lo stuzi poi se tcidu cu na
##       zmadu lo pilji be `COST_MOST` bei lo stuzi pe le jufra
##   .i va'o lo nu le selci'a cu clani re roi kei lo stuzi poi se tcidu cu du lo pilji be li 2 bei
##       lo stuzi poi pu se tcidu
##
## ni'o lo mupli cu jarco lo cenba pe ro spisa
##   .i ro stuzi pe le cenba cu se cipra
##   .i le mupli cu cipra lo nu lo jufra cu selbe'i kei .e lo nu lo valsi cu selka'a kei .e lo nu zo
##       si katna `NIF` kei .e lo nu zo su fanmo lo selci'a gi'e katna no da gi'a fanmo zo lu poi
##       lidne zo su kei .e lo nu lo famvla cu raptcidu lo nu sitna kei .e lo nu zo le'u sitna zo su
##       kei .e lo nu zo zei jorne zo .i

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[importutils, math, options, random, sequtils, strutils, unittest]

import ../../src/ricysoho/[grammar, live {.all.}, nif, prose, selmaho, stream]
from ../../src/ricysoho/grammar {.all.} import Chart, LEVELS_MOST, PartsKept, assembleText
import ../sample_tatoeba/sentences
import ./[corpora, reader_nif, texts_built]


type  # lo klesi pe le cipra pe lo mivyselci'a
  Change = tuple[at, start: int, text, tail: string]
    ## lo cenba poi pa spisa cu jarco ke'a ne'i `NIF`

  ReadingLive = object  ## lo jalge be lo nu tcidu ro spisa be lo selci'a ta'i lo porsi
    nif: string  ## `NIF` poi selra'e ca lo fanmo gi'e selga'i ro cenba
    changes: seq[Change]  ## lo cenba pe ro spisa ge'u .e ba bo lo cenba pe lo fanmo
    is_held: bool
      ## lo du'u ro cenba cu katna `NIF` ne'i le selra'e gi'e se lidne lo nu le tcidu cu ralte le
      ##     selra'e
    is_grown: bool
      ## lo du'u pu lo fanmo `NIF` .e le rebla pe ro cenba cu mintu `NIF` pe lo pagbu be le selci'a
      ##     poi ca zvati
    is_tied: bool
      ## lo du'u ro valsi pe `NIF` poi ro cenba cu ralte ke'a fanmo bu'u lo stuzi poi na se lidne le
      ##     krasi be le cenba
      ##   .i ji'a ro valsi pe lo jgena poi le cenba cu jarco ke'a krasi bu'u lo stuzi poi na lidne
      ##       le krasi be le cenba
    is_cut: bool
      ## lo du'u ro spisa cu jalge lo nu jmina lo jufra poi le spisa cu selka'a fi ke'a kei kei .e
      ##     lo du'u ro jufra poi le porsi be lo valsi cu tcidu ke'a po'o vasru pa cmavo be zoi gy.
      ##     I .gy. .a zoi gy. NIhO .gy. be'o noi pamoi valsi be le jufra
      ##   .i ji'a la'e di'u jetnu va'o lo nu ro spisa cu se tcidu ta'i lo mulno
    count_sentences: int
      ## lo klani be lo jufra poi le porsi be lo valsi cu tcidu ke'a po'o
      ##   .i `is_cut` cipra le jufra
    count_read: int  ## lo sumji be lo stuzi poi se tcidu ca ro nu tcidu


const  # lo stodi pe le cipra pe lo mivyselci'a
  SEED = 859  ## lo tsiju be lo cunso nu katna .e lo selci'a poi selzba
  COUNT_BUILT = 300  ## lo klani be lo selci'a poi selzba fi lo valsi poi galfi lo pu valsi
  SEED_CUT = 1764  ## lo tsiju be lo cunso stuzi poi `rewind` cu katna le selci'a bu'u ke'a
  CUTS_PINNED = [
    ("su gy", 4, true, ""),  # pa jufra pu le katna na banzu
    ("lo'u html la'o tu'e xyz", 22, true, ""),  # le nu tcidu lo fanmo cu cfari pu le re romoi
    ("tu'e mi nai .i ni'o su toi", 16, false, ""),  # le nu katna cu vimcu zo su
    ("toisi suuitu'eni'onai ", 16, true, "n "),  # le nu katna cu fendi pa selci'avla
    ("nu.i jevauni'osukei", 18, false, ""),  # le selci'avla cu vasru za'u jufra
    ("tu'e do .i .i zoi gy. su mi", 25, false, "gy."),  # lo bavla'i valsi cu sitna zo su
    ("tu'e klama .i .i su sa", 17, false, ""),  # zo su cu stali gi'e na za'u re'u fanmo zo tu'e
    ("tu'e .i tu'u bu zei su zoi .i", 20, true, "ni'o"),  # ji'a le selci'avla cu vasru zo su
    ("lo'u mi si le'u .i .i .i sa si sa", 25, false, ""),  # zo si cu galfi lo'u mi si le'u
  ]
    ## pa selci'a .e le stuzi poi `rewind` cu katna ri bu'u ke'a .e lo du'u xu kau le fanmo pu se
    ##     tcidu .e le bavla'i spisa
    ##   .i ro ri cu cipra pa javni pe `rewind`
    ##   .i lo cunso stuzi cu fliba lo nu cipra ri ca so'e roi
  EDITS_PINNED = [
    @[" .i", ".i  .i"],  # le pamoi jgena cu na ralte lo purci
    @[".i d .i sa nai ni'o .i", ".i d .i ui sa .i nai ni'o .i"],  # pa pezli cu lidne le jufra
    @["lo'u ni'o .i zoi", "lo'u ni'o .i zoi bu"],  # le nu tcidu lo fanmo cu cfari pu le jufra
    @["je html lo'u to sa si .i zarci .i klama .i nai bo cu cadzu le'u si tu'u",
        "je html lo'u to si klama le .i zarci .i klama .i nai bo cu cadzu si le'u si tu'u"],
      # le nu tcidu lo fanmo cu klama lo jufra poi clani lidne ri
    @["tu'e .i su tu'u", "tu'e .i klama tu'u"],  # le nu galfi cu vimcu zo su
    @["gyxyz .i .i sa bu .i .i cadzu", "gyxyz bu .i .i sa bu .i .i cadzu"],  # zo sa cu denpa
    @["su .i je", "su le .i je"],  # zo je cu jorne le jufra lo purci
    @["le'u su zei .i", "su zei .i"],  # zo zei cu jorne lo valsi poi se lidne ri
    @["tu'u .i cadzu", "sa to xyz tu'u .i cadzu"],  # zo to cu denpa lo famvla
    @["cu mi .i tu'e .i sa zoi .i ", "cu .i tu'e .i sa zoi .i ", "cu tu' .i sa zoi .i sa"],
      # le nu tcidu lo fanmo cu vimcu lo valsi
    @[".i .i .i su ko", ". .i .i su ko", ". .iu .i su .i su ko"],  # zo su cu fanmo pa nu tcidu
    @["do .i .i nai", ".i do . .i nai"],  # lo jgena be fi lo se kancu cu muvdu
    @["mi do ni'o le", "do ni'o le"],  # lo stuzi be lo nu sisti cu muvdu
    @["ko .i .i su", "ko mi .i su"],  # no jgena cu vasru pa pagbu poi se tcidu
    @["do .i fa'o bu", "doi .i .i fa'o bu"],  # zo fa'o cu fanmo le selci'a poi stali
    @[".i b lo'u si .i .i le'u sa .i .i", ".i b lo'u mi si .i .i le'u sa .i .i"],
      # lo valsi poi se vimcu cu sepli zo sa noi vimcu ke'a
    @["lo'u sa le'u .i .i sa lo'u le'u .i .i lo'u",
        "lo'u lo'u le'u .i .i sa lo'u le'u .i .i lo'u"],
      # le pamoi nu tcidu po'o cu vimcu zo lo'u
    @["mi b lo'u sa .i .i le'u sa .i .i .i", "mi b lo'u sa .i .i le'u .i .i .i"],
      # le nu vimcu zo sa cu galfi zo lo'u
    @[".i .i .i .i", ".i si .i .i .i", ".i si .i .i lo'u"],  # le stuzi be le nu fanmo cu muvdu
    @[".i .i .i su", "zoi .i .i .i .i su", "zoi .i .i .i .i"],  # le krasi be lo nu tcidu cu muvdu
    @["zo tu'e do .i fa'o .i .i su b", "zo tu'e do .i .i .i su b", "zo tu'e zoi .i .i .i su b",
        "zo tu'e zoi .i .i .i ui su b"],  # le krasi be lo nu tcidu cu zvati le se galfi
    @["si .i mi sa si mi do .i klama .i do .i klama",
        "zo si .i mi sa si mi do .i klama .i do .i klama"],
      # zo zo cu rinka lo nu zo sa cu facki lo sinxa poi clani lidne ri
    @["la'oui (ui .i mi klama .i ui mi", "la'oui (ui .i mi klama .i unui mi"],
      # le koivla poi se cenba cu pu jdice lo du'u le sinxa cu zvati lo se sitna
    @["la'oui ui la'oui", "su la'oui"],  # le krasi be lo nu tcidu cu muvdu secau lo nu jdice
  ]
    ## pa selci'a ce'o ro jalge be lo nu galfi ri
    ##   .i ro ri cu cipra pa javni pe `replace`
    ##   .i lo cunso nu galfi cu fliba lo nu cipra ri ca so'e roi
  STARTS_DEEP = ["", "u .i ", "mi klama .i do cadzu .i mi citka .i "]
    ## lo selci'a poi lidne `TEXT_DEEP`
    ##   .i le te kancu be le valsi pe ri na jdice lo stuzi be le srera
  TEXT_DEEP = "lu ".repeat(LEVELS_MOST div 10) & "mi klama"
    ## pa selci'a poi lo te kancu be lo jgena pe ke'a cu dukse
    ##   .i ro kravla cu dunda za'u 10 jgena
  TEXTS_JUDGED = [
    ".i lo'u le'u .i lo'u sa le'u si le'u sa .i", "zo zoi si lu su e .i sa lu sa klama",
    "sa zo zoi si su zo si si si", "mi b lo'u si le'u si le'u si .i sa si",
    "zo zoi si klama su sa klama sa mi", "le'u lo'u le'u lo'u le'u sa lo'u le'u .i sa le'u",
    "zo lo'u si zoi zo .i zo le'u le'u", "zo zoi si b zoi le'u le'u zo si si",
    "lu zosu si si .i",  # zo su krasi pa jgena gi'e nenri pa selci'avla
    "lo'u zo html zo le'u do",  # zo le'u fanmo zo lo'u pu lo nu le selci'a cu fanmo
  ]
    ## pa selci'a poi lo nu jdice pa valsi pe ke'a cu ckini lo valsi poi clani se lidne ri
    ##   .i le nu jdice cu cenba ca lo nu lo bavla'i spisa cu klama
  NESTS_LIVE = [(0, 32), (1, 64), (3, 140)]
    ## le stuna'u be pa cmima be `NESTS` .e le te kancu be lo nu rapli
    ##   .i ro valsi cu rinka pa nu tcidu ro le selci'a
    ##   .i se ki'u bo ro te kancu cu zmadu le jimte lo cmalu po'o
  PIECES_DEEP = [
    "la'e lo " & "nu ".repeat(27) & "klama " & "kei ".repeat(27) & "ku", " klama", " mi",
  ]
    ## lo spisa poi zenba pa selci'a poi jibni le jimte be lo gensu'a poi selvau lo gensu'a
    ##   .i lo selcu'a pe pa nu tcidu cu ka'e zvati lo mulcmi ca lo nu tcidu le bavla'i spisa
  COUNT_CUT_BUILT = 120  ## lo klani be lo selci'a poi selzba gi'e se katna
  LENGTH_CUT_MOST = 1000
    ## lo ni pa selci'a pe le selci'agri poi se katna cu clani
    ##   .i ro nu katna cu rinka pa nu tcidu ro le selci'a
  ROUNDS_CUT = 6  ## lo ni ro selci'a cu se katna
  COUNT_CUT_LEAST = 2500
    ## lo klani be lo nu karbi
  SEED_EDIT = 1917  ## lo tsiju be lo cunso nu `replace` cu galfi lo selci'a
  COUNT_EDIT_BUILT = 200  ## lo klani be lo selci'a poi selzba gi'e se galfi
  SENTENCES_EDIT = 12  ## lo ni pa se galfi cu vasru jufra pe `Tatoeba`
  ROUNDS_EDIT = 6  ## lo ni ro selci'a cu se galfi
  COUNT_EDIT_LEAST = 1800  ## lo klani be lo nu galfi
  COUNT_KEPT_LEAST = 400
    ## lo klani be lo nu galfi be'o poi le stuzi poi se tcidu ca ke'a cu mleca lo xadba be le
    ##     selci'a
    ##   .i le flalu cu cipra lo du'u lo jufra cu stali ca lo nu galfi
  COUNT_STOPPED_LEAST = 5
    ## lo klani be lo nu galfi be'o poi `replace` cu sisti pu lo fanmo ca ke'a
  COUNTS_TYPED = [1, 2, 4]
    ## lo ni lo selci'a poi pa prenu cu ciska fi ke'a cu vasru le mintu jufra pe `textTyped`
    ##   .i no kravla poi le jufra cu vasru ke'a denpa lo famvla
    ##   .i ki'u bo pa kravla poi denpa cu rinka lo nu lo fanmo cu rapkra bu'u ke'a
  LETTERS_TYPED = "do klama .i mi sutra cadzu .i ti mo "
    ## lo lerfu poi se ciska
    ##   .i zo sutra cu cfari lo lerfu pe zo su
  LETTERS_BROKEN = "mi cu cu klama .i do le cu mi "
    ## lo lerfu poi se ciska zi'e poi rinka lo nu le gerna cu to'e curmi pa jufra
  WAITS_TYPED = ["", "lo'u ", "zo lo'u si ", "zoi ", "zo zoi si ", "lu ", "to ", "si ", "sa "]
    ## lo selci'a poi krasi zi'e poi se denpa ja se to'e curmi
  TIMES_READ_MOST = 12
    ## lo ni pa stuzi cu se tcidu ca lo nu pa valsi ba pa valsi cu klama
    ##   .i ca lo nu le flalu cu se jmina kei le namcu cu mleca li 9
  READ_TYPED_MOST = 200
    ## lo stuzi poi se tcidu ca lo nu pa lerfu cu se ciska
    ##   .i ca lo nu le flalu cu se jmina kei le namcu cu mleca li 150
  QUOTES_TYPED = [
    ("mi cusku lu ", ""), ("mi cusku lu ", " li'u"), ("mi klama to ", " toi"), ("tu'e ", ""),
    ("tu'e ", " tu'u"), ("lu to tu'e ", ""), ("lo'u ", ""), ("zoi gy. ", ""),
  ]  ## lo krasi be pa selci'a poi vasru pa clani nenri selci'a be'o .e lo fanmo be ri
  PARTS_TYPED_MOST = [false: 2, true: 8]
    ## lo jimte be lo te kancu be lo pagbu poi le gerna cu tcidu ke'a ca lo nu pa lerfu cu se ciska
    ##   .i pa cnino jufra cu jalge pa lerfu
    ##   .i zo si .a lo na'e mulno valsi cu ka'e fendi le jufra
    ##   .i va'o lo nu no famvla cu fanmo le nenri selci'a kei `solve` cu sisku ji'a lo drata fanmo
    ##   .i lo zmadu cu jalge zo su poi vimcu lo mulno selci'a
  WORDS_TYPED_MOST = [false: 20, true: 70]
    ## lo jimte be lo te kancu be lo genvla poi le gerna cu tcidu ke'a ca lo nu pa lerfu cu se ciska
    ##   .i ca lo nu le flalu cu se jmina kei le namcu cu mleca li 21 .e li 63
  PARTS_TYPED_LEAST = 5
    ## lo dzijimte be lo te kancu be lo jufra poi le gerna cu tcidu ke'a ca lo nu `LETTERS_TYPED` cu
    ##     se ciska to `Article IX.3` toi
    ##   .i li 0 da'i jalge va'o lo nu ro nu galfi cu vimcu ro tricu poi se ralte
  DRAWS_NUMBERED = 40
    ## lo klani be lo cunso nu katna be ro selci'a pe le flalu pe denpa bu .e slaka bu poi zvati lo
    ##     jbini be lo lerfu
  WORDS_DIGITS = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"]
    ## lo cmavo pe `PA` poi sinxa lo lerfu pe `0` bi'o `9` to `CLL 18.2` toi
  WORDS_RUNS = ["pa", "ki'o", "by", "lo'a", ".abu", "slaka bu", "lau by", "tei by foi"]
    ## lo valsi pe `PA` .e lo lerfu valsi poi le flalu pe lo lerfu porsi cu cipra lo remei be ke'a
    ##   .i re le valsi cu du lo lerfu valsi poi zo bu cu lidne ke'a to `CLL 17.4` toi
    ##   .i re le valsi cu se krasi zo lau .a zo tei to le javni pe li 987 toi
  PIECE_MOST = 6
    ## lo stuzi pe lo cunspi be lo selci'a poi selzba cu na zmadu le stodi
    ##   .i se ki'u bo lo spisa cu katna lo valsi
  PIECE_CORPORA_MOST = 96
    ## lo stuzi pe lo cunspi be lo selci'a pe le selci'aste cu na zmadu le stodi
    ##   .i lo selci'a poi vasru pa jufra cu selraptcidu ca ro spisa
    ##   .i se ki'u bo da'i va'o lo nu ro valsi cu spisa kei lo jdima cu du `100 s` ne'i lo cikryzba
    ##   .i le temci cu du lo pilji be li 14 bei lo temci be lo nu tcidu le selci'aste ta'i lo
    ##       mulno
  COUNT_CORPORA_LEAST = 950
    ## lo selci'a poi cmima le selci'aste gi'e se tcidu ta'i lo mivyselci'a
    ##   .i ro boi remoi se ciska pe le 1941 selci'a cu se tcidu
    ##   .i ki'u bo lo jdima be ro selci'a cu du lo pilji be li 3 bei lo jdima be lo nu tcidu le
    ##       selci'a ta'i lo mulno
    ##   .i lo jdima be lo nu tcidu lo xadba be le selci'aste cu jibni `12 s` ne'i lo cikryzba

  COUNT_PARTED_LEAST = 100
    ## lo selci'a poi cmima le selci'aste gi'e vasru za'u pa pagbu be ke'a
    ##   .i ro pagbu pe le selci'a cu se tcidu
  COUNT_SENTENCES_CORPORA_LEAST = 450
    ## lo selci'a poi cmima le selci'aste gi'e se tcidu ta'i lo nu tcidu ro jufra pe ke'a ta'i lo
    ##     porsi
    ##   .i ro boi vomoi se ciska pe le 1941 selci'a cu se tcidu
    ##   .i le flalu poi tcidu ro boi remoi se ciska cu na tcidu le selci'a
    ##   .i la'e di'u selcu'a ki'u lo jdima be le cipra
  COUNT_SENTENCES_LEAST = 600
    ## lo jufra poi le porsi be lo valsi cu tcidu ke'a po'o zi'e noi le flalu pe le nu katna cu
    ##     cipra ke'a ne'i lo selci'a poi selzba
    ##   .i ca lo nu le flalu cu se jmina kei le jufra cu 677 mei
    ##   .i ki'u bo pa jufra po'o cu ka'e katna lo valsi gi'a krasi ne'i lo nu sitna
  SENTENCES_COST = 30
    ## lo seljonju'a pe `Tatoeba`
    ##   .i le flalu pe lo jdima cu tcidu le jufra gi'e ba bo tcidu lo selci'a poi vasru le jufra re
    ##       roi
  COST_MOST = 12.0
    ## lo zmaraifrinu be lo stuzi poi se tcidu bei lo stuzi pe le selci'a ca lo nu ro valsi cu spisa
    ##   .i ca lo nu le flalu cu se jmina kei le frinu cu du li 8 pi 2
    ##   .i ki'u bo ro spisa cu raptcidu lo jufra poi ca'o kalri
  COST_TWICE_MOST = 2.2
    ## lo zmaraifrinu be lo stuzi poi le selci'a poi re roi clani cu tcidu ke'a bei lo stuzi poi le
    ##     selci'a cu tcidu ke'a
  TEXTS_LOHU_ERASED = [
    # le cuncipra pe le flalu pe lo mivyselci'a cu facki le selci'a
    #   .i zo fa'o se tcidu ta'i lo valsi
    "lo'u cu le'u si mi .i fa'o zarci",
    "lo'u le'u si mi .i zoi gy. ko .gy.",  # zo zoi se tcidu ta'i lo valsi ne'i lo nu sitna
    "lo'u mi le'u sa le'u do .i fa'o ko",  # zo sa vimcu zo le'u
    # zo zo sitna lo pamoi cmavo po'u zo le'u
    #   .i lo remoi cu fanmo lo nu sitna
    "lo'u zo le'u le'u si mi .i fa'o ko",
  ]
    ## lo selci'a poi vasru zo lo'u poi lo nu vimcu cu vimcu zo le'u pe ke'a
    ##   .i le selci'a cu vasru lo valsi poi se lidne zo le'u zi'e poi le porsi be lo valsi cu tcidu
    ##       ke'a ta'i lo drata ne'i lo valsi poi zo lo'u sitna ke'a
    ##   .i le valsi cu du zo fa'o noi fanmo lo selci'a ku'o .a zo zoi noi sitna lo selci'a
    ##   .i le selci'a cu selfi'i
  TEXTS_LOHU_QUOTED = [
    # le cuncipra pe le flalu pe lo mivyselci'a cu facki le selci'a
    #   .i zo fa'o se tcidu ta'i lo valsi
    "zo lo'u si nai fa'o cu",
    "zo lo'u si .i zoi gy. ko .gy.",  # zo zoi se tcidu ta'i lo valsi ne'i lo nu sitna
    "zo lo'u si ui fa'o mi",  # lo cnivla poi se lidne zo si
  ]
    ## lo selci'a poi ne'i ke'a zo zo sitna pa zo lo'u goi ko'a ta'i lo nu le porsi be lo valsi cu
    ##     tcidu
    ##   .i zo si vimcu ko'a
    ##   .i se ki'u bo le javni cu to'e curmi zo zo
    ##   .i ko'a zvati pa pagbu poi vasru ko'a po'o
    ##   .i ku'i le porsi be lo valsi cu tcidu no valsi poi ko'a sitna ke'a
    ##   .i ba bo le selci'a cu vasru lo valsi poi le porsi be lo valsi cu tcidu ke'a ta'i lo drata
    ##       ne'i lo valsi poi zo lo'u sitna ke'a
    ##   .i le selci'a cu selfi'i
  TEXTS_LOHU_HELD = [
    # le cuncipra pe le flalu pe lo mivyselci'a cu facki le selci'a
    #   .i zo la'o se tcidu ta'i lo nu sitna
    "zo la'o si lo'u mi .i la'o",
    "zo la'o si lo'u do .i fa'o mi",  # zo fa'o se tcidu ta'i lo fanmo be le selci'a
    "zo zoi si lo'u mi .i zoi gy. ko .gy.",  # zo zoi se tcidu ta'i lo nu sitna
  ]
    ## lo selci'a poi ne'i ke'a zo zo sitna pa cmavo goi ko'a ta'i lo nu le porsi be lo valsi cu
    ##     tcidu
    ##   .i ko'a du zo la'o .a zo zoi
    ##   .i zo si vimcu ko'a
    ##   .i ba bo le javni cu tcidu ko'a ta'i lo nu sitna be ci valsi
    ##   .i zo lo'u cmima le ci valsi
    ##
    ## ni'o le porsi be lo valsi cu tcidu lo du'u zo lo'u sitna ro valsi poi se lidne zo lo'u
    ##   .i se ki'u bo lo bavla'i valsi cu se tcidu ne'i le valsi poi zo lo'u sitna ke'a
    ##   .i le selci'a cu selfi'i
  TEXTS_LOHU_RULED = [
    # lo cunselci'a cu facki le selci'a to `#1865` toi
    "zo lo'u si ku le'u",
    "zo lo'u si klama le'u .i do",  # lo selci'a cu se lidne zo le'u
    "zo lo'u lo'u si zoi le'u",
    "zoi lo'u lo'u si ku le'u",  # zo lo'u du lo koivla pe zo zoi ta'i lo nu le porsi cu tcidu
  ]
    ## lo selci'a poi ne'i ke'a lo javni po'o cu tcidu zo lo'u goi ko'a ta'i lo nu sitna
    ##   .i zo si vimcu ko'a poi zo zo .a zo zoi sitna ke'a ta'i lo nu le porsi be lo valsi cu tcidu
    ##   .i se ki'u bo lo javni cu to'e curmi zo zo .a zo zoi gi'e za'u re'u tcidu ko'a
    ##   .i ba bo zo le'u fanmo le nu sitna
    ##   .i le selci'a cu selfi'i
  TEXTS_LOHU_WAITING = [
    (text: "mi klama .i zo lo'u si ku", is_waiting: true, is_ruled: true),
    (text: "mi klama .i lo'u ku", is_waiting: true, is_ruled: false),
    (text: "mi klama .i zo lo'u si ku le'u", is_waiting: false, is_ruled: false),
    # zo si vimcu zo le'u
    (text: "mi klama .i zo lo'u si ku le'u si", is_waiting: false, is_ruled: false),
  ]
    ## lo selci'a poi ne'i ke'a pa zo lo'u goi ko'a zvati
    ##   .i `is_waiting` jarco lo du'u ko'a denpa zo le'u
    ##   .i `is_ruled` jarco lo du'u lo javni po'o cu tcidu ko'a ta'i lo kravla
  TEXTS_LOHU_AFTER = [
    # lo cunselci'a cu facki le selci'a to `#1865` toi
    "zo su lo'u si le'u",
    "zo si lo'u si ku le'u",
    "zo si lo'u si klama le'u .i do",
  ]
    ## lo selci'a poi ne'i ke'a zo zo sitna pa valsi goi ko'a zi'e noi lidne zo lo'u
    ##   .i zo si poi se lidne zo lo'u cu vimcu ko'a pu lo nu zo le'u klama
    ##   .i se ki'u bo lo javni cu to'e curmi zo zo
    ##   .i ba bo zo lo'u sitna zo si
    ##   .i se ki'u bo zo zo sitna ko'a za'u re'u
    ##   .i le selci'a cu selfi'i
  TEXTS_SU_AGAIN = [
    # lo cunselci'a cu facki le selci'a to `#1865` toi
    "zo su zo lo'u si si",
    "zo su le'u zo si si si",
    "zo su oi'e zo si si si",
  ]
    ## lo selci'a poi ne'i ke'a zo zo sitna pa zo su goi ko'a
    ##   .i lo nu vimcu cu rinka lo nu le javni cu to'e curmi zo zo
    ##   .i se ki'u bo ko'a fanmo lo selci'a
    ##   .i lo bavla'i nu vimcu cu galfi le nu vimcu
    ##   .i se ki'u bo zo zo za'u re'u sitna ko'a
    ##   .i le selci'a cu selfi'i
  WALKS_LIVE = [
    (words: @["oi'e", "ku", "y", "nai", "si"], most: 4),
    (words: @["zo", "lo'u", "le'u", "si", "su", "ku"], most: 5),
    (words: @["zo", "lo'u", "si", "su"], most: 6),
  ]
    ## lo liste be lo valsi
    ##   .i ro selci'a poi vasru lo valsi pe pa liste po'o cu se cipra
    ##   .i `most` jimte lo ni lo selci'a cu vasru lo valsi
    ##   .i le pamoi cu vasru lo cnivla .e lo valsi poi no liste cu dunda lo selma'o ke'a
    ##   .i ro drata cu vasru lo valsi poi sitna gi'a vimcu
  TEXTS_SA_PARTED = [
    # le cuncipra pe le flalu pe lo mivyselci'a cu facki le selci'a
    #   .i zo sa na selraptcidu
    "ni'o .i sa html zo .i si",
    "mi klama .i sa html zo .i si do",  # lo valsi poi se lidne zo si
    "ni'o .i sa html http zo .i si",  # re valsi poi le porsi be lo valsi cu to'e curmi ke'a
    # le cuncipra pe le flalu pe lo mivyselci'a cu facki le selci'a
    #   .i zo bu .e ba bo zo ba'e se to'e curmi
    "ui lo sa bu ba'e le si",
    "ui lo sa zei ba'e le si",  # zo zei .e ba bo zo ba'e se to'e curmi
  ]
    ## lo selci'a poi ne'i ke'a lo valsi poi se to'e curmi le porsi be lo valsi .a le javni cu jbini
    ##     zo sa .e lo valsi poi se lidne le se to'e curmi
    ##   .i le valsi cu dunda lo sinxa be zo sa to `CLL 19.13` toi
    ##   .i lo bavla'i valsi cu rinka lo nu le valsi cu se to'e curmi ji'a
    ##   .i se ki'u bo le sinxa cu cenba
    ##
    ## ni'o mupli fa lo nu zo si vimcu lo valsi poi zo zo sitna ke'a kei noi rinka lo nu zo zo se
    ##     to'e curmi
    ##   .i mupli fa ji'a lo nu zo ba'e tcita no valsi
    ##   .i le selci'a cu selfi'i
  TEXTS_ZEI_REFUSED = [
    # le cuncipra pe le flalu pe lo mivyselci'a cu facki le selci'a
    #   .i zo zei na selraptcidu
    "lo'u bu zei zoi lu nai ui si cu je",
    "lo'u bu zei la'o lu nai ui si cu je",  # zo la'o
    "lo'u bu zei zoi lu nai ui si klama do",  # zo klama
    "lo'u bu bu zei zoi lu nai ui si cu je",  # re zo bu
    "lo'u bu zei ui si zoi lu nai ui si cu je",  # lo nu vimcu poi jbini zo zei .e lo nu sitna
  ]
    ## lo selci'a poi ne'i ke'a le javni cu to'e curmi zo bu .e zo zei
    ##   .i lo nu sitna cu cfari ba zo zei ne'i lo valsi poi zo lo'u sitna ke'a
    ##   .i zo lo'u denpa ta'i lo kravla
    ##   .i zo si vimcu lo valsi poi le nu sitna cu sitna ke'a
    ##   .i se ki'u bo le javni cu to'e curmi le nu sitna ji'a
    ##   .i zo zei rinka lo nu zo bu jorne lo valsi poi se lidne zo zei to `CLL 19.16` toi
    ##   .i le selci'a cu selfi'i
  TEXTS_LABELED = [
    # lo cunselci'a cu facki le selci'a to `#1865` toi
    "oi'e do si y",
    "oi'e li'u si y",
    "oi'e 5 si fu'e",
    # zo si vimcu zo bu
    #   .i se ki'u bo zo cai cnivla za'u re'u
    "oi'e cai bu si",
    "oi'e nai y",  # no nu vimcu cu zvati
    "oi'e cai toi si nai",  # zo nai tcita ta'i lo cnivla
    "oi'e da'o bu zei da'o",  # zo zei se to'e curmi
  ]
    ## lo selci'a poi ne'i ke'a lo cnivla cu tcita lo valsi poi no liste cu dunda lo selma'o ke'a
    ##   .i su'o pagbu poi pu selbe'i cu jbini le re valsi
    ##   .i le gerna na tcidu le valsi poi se tcita
    ##   .i le selci'a cu selfi'i
  COUNT_SU = 200  ## lo ni zo ui .e zo su cu rapli ba pa zo lo'u poi denpa
  CUTS_CLOSER = [
    # le cuncipra pe le flalu pe lo mivyselci'a cu facki le selci'a
    (text: "to .i to toi to bu toi ba'e", cuts: @[1, 9, 18, 23, 24]),
    (text: "to mi .i to bu toi do", cuts: @[6, 12, 13, 19]),
    (text: "lu mi .i lu bu li'u do", cuts: @[5, 11, 14, 20]),
    (text: "tu'e mi .i tu'e bu tu'u do", cuts: @[6, 8, 9, 11, 14, 16, 18, 24]),
  ]
    ## lo selci'a poi ne'i ke'a pa kravla cu denpa
    ##   .i lo selci'a poi selraptcidu cu krasi bu'u lo stuzi poi se lidne le kravla
    ##   .i ba bo zo bu rinka lo nu lo kravla poi zvati le selci'a poi selraptcidu cu lervla
    ##   .i se ki'u bo lo famvla cu fanmo le pamoi krasi valsi noi lidne le selci'a poi selraptcidu
    ##   .i lo nu katna le selci'a ta'i la'e di'u cu selfa'i lo nu sisku lo cunso nu katna
    ##   .i le selci'a cu selfi'i
  TEXTS_SU = [
    # lo nu vimcu poi se lidne zo su klama no valsi poi lidne zo su to `CLL 19.13` toi
    "mi su si do", "mi su sa do",
    # zo lu selfa'o bu'u zo su
    #   .i se ki'u bo zo li'u poi se lidne zo su fanmo no da
    "lu mi klama .i do su ko li'u",
    "lo'u mi su do le'u .i ko",  # zo le'u sitna zo su
    # zo ba'e tcita le nu sitna
    "ba'e zoi su li'u bu si cu .i su fa'o",  # zo zoi sitna zo su
    # lo nu vimcu cu rinka lo nu zo su rapselsitna
    #   .i ki'u bo le nu sitna cu se tcidu ta'i lo mulno
    "zo su si si", "zo su si sa zarci",
    # zo le'u sitna zo su
    #   .i zo la'o se tcidu ta'i lo valsi
    "lo'u su la'o le le'u sa le klama",
  ]
    ## lo selci'a poi ne'i ke'a zo su fanmo lo selci'a poi lidne zo su ku'o .a lo selci'a poi ne'i
    ##     ke'a lo nu sitna cu sitna zo su ca lo nu le nu sitna cu selfa'o kei gi'e galfi lo valsi
    ##     poi lidne zo su
    ##   .i le cuncipra pe le flalu pe lo mivyselci'a cu facki le romoi vo selci'a
    ##   .i le romoi cu pu se tcidu ta'i lo srera ca lo nu zo su pu vimcu lo selci'a poi lidne zo su
  CUTS_ENDED = [
    (text: "tu'u si fa'o lo", cuts: toSeq(1 .. 14)),
    (text: "gy ku xyz ba'e gy si fa'o zo sa html", cuts: @[2, 6, 7, 12, 17, 22, 25, 31, 33, 34]),
    (
      text: "cu sa'a sa'a li'u si fa'o ni'o html .i",
      cuts: @[4, 5, 8, 13, 19, 23, 25, 26, 31, 36],
    ),
  ]
    ## lo selci'a poi ne'i ke'a lo valsi poi lo nu vimcu cu vimcu ke'a lidne zo fa'o
    ##   .i lo jgena pe zo fa'o pilno lo selku'e be le valsi
    ##   .i lo nu katna cu selfa'i le cuncipra pe le flalu pe lo mivyselci'a ca lo nu se jmina fa lo
    ##       pagbu pe ro valsi poi no pagbu pu vasru ke'a
  LINE_MI_KLAMA = "(sentence 0 (sumti_6 80 (KOhA 0 2 \"mi\")) (bridi_tail_3 50 " &
    "(tanru_unit_2 130 (BRIVLA 3 8 \"klama\")) (tail_terms)))\n"
    ## lo linji pe lo jgena pe `mi klama`
    ##   .i lo mupli cu selkra le linji
  LINE_DO = "(text_1 0 (I 10 11 \"i\") (sumti_6 4 (KOhA 12 14 \"do\")))\n"
    ## lo linji pe lo jgena pe `.i do` poi se lidne `mi klama` ca lo nu le jufra cu kalri
  LINE_ERASED = "(rivbi Erasure 3 8 \"klama\" 10 11 \"i\" 12 14 \"do\" 15 17 \"si\" " &
    "18 20 \"si\" 21 23 \"si\")\n"
    ## lo linji pe lo valsi poi ci zo si vimcu ke'a ne'i `mi klama .i do si si si`
    ##   .i ro zo si kansa le valsi ne'i pa pagbu
  LINE_SUHI = "(srera 3 0 paragraphs (nitcu bridi_tail terms_1 A BAI BIhI BU BY CAhA CEhE " &
    "COI CU CUhE DOI FA FAhA FEhE FIhO GA GAhO GOI GOhA GUhA I JAI JOI KE KI KOhA LA LAU LAhE " &
    "LE LI LOhU LU ME " &
    "MOhI NA NAhE NIhO NOI NU NUhA NUhI PA PEhE PU SE SEI SOI TAhE TEI TO VA VAU VEI VEhA " &
    "VIhA VUhO XI ZAhO ZEI ZEhA ZI ZO ZOI ZOhU BRIVLA) (sumti_6 0 (KOhA 0 2 \"mi\")) " &
    "(mex_operator 370 (VUhU 3 7 \"suhi\")) (sumti_6 0 (KOhA 8 10 \"do\")))\n"
    ## lo linji pe lo jgena pe `mi su'i do`
    ##   .i le gerna cu sisti ne'i le jgena bu'u zo su'i
  LINE_ZEI = "(sentence 0 (sumti_6 80 (KOhA 0 2 \"mi\")) (bridi_tail_3 50 " &
    "(selbri_3 130 (tanru_unit_2 134 (BRIVLA 3 8 \"klama\")) (tanru_unit_2 134 " &
    "(ZEI 10 11 \"i\" 12 15 \"zei\" 16 21 \"broda\"))) (tail_terms)))\n"
    ## lo linji pe lo jgena pe `mi klama .i zei broda`
    ##   .i le jgena cu du pa jufra
  EXAMPLES_LIVE: seq[tuple[pieces: seq[string], changes: seq[Change]]] = @[
    (
      pieces: @["mi klama .i do ", "cad", "zu"],
      changes: @[
        (28, 0, LINE_MI_KLAMA, LINE_DO),
        (141, 10, "", LINE_DO),
        (141, 10, "", LINE_DO),
        (
          141, 10, "(text_1 0 (I 10 11 \"i\") (sentence 4 (sumti_6 80 " &
            "(KOhA 12 14 \"do\")) (bridi_tail_3 50 (tanru_unit_2 130 " &
            "(BRIVLA 15 20 \"cadzu\")) (tail_terms))))\n",
          "",
        ),
      ],
    # lo jufra cu selbe'i ca lo nu le bavla'i jufra cu cfari
    ),  # lo selka'avla cu denpa lo sinxa poi fanmo ke'a
    (
      pieces: @["mi klama .i do ", "si si si "],
      changes: @[
        (28, 0, LINE_MI_KLAMA, LINE_DO),
        (28, 0, "", "(sumti_6 0 (KOhA 0 2 \"mi\"))\n" & LINE_ERASED),
        (28, 0, "(sumti_6 0 (KOhA 0 2 \"mi\"))\n" & LINE_ERASED, ""),
      ],
    # lo cimoi cmavo po'u zo si vimcu zo klama
    #   .i se ki'u bo `NIF` selka'a bu'u le jufra poi pu vasru zo klama
    ),  # `CLL 19.13`
    (
      pieces: @["mi html klama .i ", "su ko "],
      changes: @[
        (
          28, 0, "(sentence 0 (sumti_6 80 (KOhA 0 2 \"mi\")) " &
            "(rivbi Stream Letter 3 7 \"html\") (bridi_tail_3 50 " &
            "(tanru_unit_2 130 (BRIVLA 8 13 \"klama\")) (tail_terms)))\n",
          "(text_1 0 (I 15 16 \"i\"))\n",
        ),
        (
          175, 15, "(text_1 0 (I 15 16 \"i\"))\n(rivbi SU 17 19 \"su\")\n",
          "(sumti_6 0 (KOhA 20 22 \"ko\"))\n",
        ),
        (222, 20, "(sumti_6 0 (KOhA 20 22 \"ko\"))\n", ""),
      ],
    # zo su fanmo lo selci'a poi lidne zo su
    #   .i le selci'a cu stali ta'i lo nu pu se tcidu
    #   .i se ki'u bo `NIF` selka'a bu'u no stuzi
    ),  # `Architect` jdice la'e di'u bu'u `#859`
    (
      pieces: @["lu mi klama .i do ", "su ko "],
      changes: @[
        (
          28, 0, "(sumti_6 0 (LU 0 2 \"lu\") (sentence 0 (sumti_6 80 (KOhA 3 5 \"mi\")) " &
            "(bridi_tail_3 50 (tanru_unit_2 130 (BRIVLA 6 11 \"klama\")) " &
            "(tail_terms))))\n",
          "(text_1 0 (I 13 14 \"i\") (sumti_6 4 (KOhA 15 17 \"do\")))\n",
        ),
        (
          28, 0, "(sumti_6 0 (LU 0 2 \"lu\") (paragraph 0 (sentence 11 (sumti_6 80 " &
            "(KOhA 3 5 \"mi\")) (bridi_tail_3 50 (tanru_unit_2 130 " &
            "(BRIVLA 6 11 \"klama\")) (tail_terms))) (I 13 14 \"i\") " &
            "(sumti_6 20 (KOhA 15 17 \"do\"))))\n(rivbi SU 18 20 \"su\")\n",
          "(sumti_6 0 (KOhA 21 23 \"ko\"))\n",
        ),
        (250, 21, "(sumti_6 0 (KOhA 21 23 \"ko\"))\n", ""),
      ],
    # zo lu denpa lo nu zo su fanmo le selci'a pe zo lu
    #   .i zo lu selfa'o bu'u zo su ta'i lo nu selfa'o bu'u lo fanmo be le selci'a
    ),  # `NIF` selka'a bu'u zo lu
    (
      pieces: @["lo'u mi su do ", "le'u .i ko "],
      changes: @[
        (
          28, 0,
          "(rivbi Quotation 0 4 \"lohu\")\n(sumti_6 0 (KOhA 5 7 \"mi\"))\n" &
            "(rivbi SU 8 10 \"su\")\n",
          "(sumti_6 0 (KOhA 11 13 \"do\"))\n",
        ),
        (
          28, 0,
          "(sumti_6 0 (LOhU 0 4 \"lohu\" 5 7 \"mi\" 8 10 \"su\" 11 13 \"do\" 14 18 \"lehu\"))\n",
          "(text_1 0 (I 20 21 \"i\") (sumti_6 4 (KOhA 22 24 \"ko\")))\n",
        ),
        (101, 20, "(text_1 0 (I 20 21 \"i\") (sumti_6 4 (KOhA 22 24 \"ko\")))\n", ""),
      ],
    # zo lo'u denpa
    #   .i se ki'u bo zo su poi se lidne zo lo'u fanmo lo selci'a
    #   .i zo le'u sitna zo su ca lo nu zo le'u klama
    ),  # `CLL 19.9`
    (
      pieces: @["mi cusku lu do klama .i mi cadzu ", "li'u .i ko "],
      changes: @[
        (
          28, 0, "(sentence 0 (sumti_6 80 (KOhA 0 2 \"mi\")) (bridi_tail_3 50 " &
            "(tanru_unit_2 130 (BRIVLA 3 8 \"cusku\")) (sumti_6 71 (LU 9 11 \"lu\") " &
            "(sentence 0 (sumti_6 80 (KOhA 12 14 \"do\")) (bridi_tail_3 50 " &
            "(tanru_unit_2 130 (BRIVLA 15 20 \"klama\")) (tail_terms))))))\n",
          "(text_1 0 (I 22 23 \"i\") (sentence 4 (sumti_6 80 (KOhA 24 26 \"mi\")) " &
            "(bridi_tail_3 50 (tanru_unit_2 130 (BRIVLA 27 32 \"cadzu\")) " &
            "(tail_terms))))\n",
        ),
        (
          28, 0, "(sentence 0 (sumti_6 80 (KOhA 0 2 \"mi\")) (bridi_tail_3 50 " &
            "(tanru_unit_2 130 (BRIVLA 3 8 \"cusku\")) (sumti_6 71 (LU 9 11 \"lu\") " &
            "(paragraph 0 (sentence 11 (sumti_6 80 (KOhA 12 14 \"do\")) " &
            "(bridi_tail_3 50 (tanru_unit_2 130 (BRIVLA 15 20 \"klama\")) " &
            "(tail_terms))) (I 22 23 \"i\") " &
            "(sentence 11 (sumti_6 80 (KOhA 24 26 \"mi\")) (bridi_tail_3 50 " &
            "(tanru_unit_2 130 (BRIVLA 27 32 \"cadzu\")) (tail_terms)))) " &
            "(LIhU 33 37 \"lihu\"))))\n",
          "(text_1 0 (I 39 40 \"i\") (sumti_6 4 (KOhA 41 43 \"ko\")))\n",
        ),
        (440, 39, "(text_1 0 (I 39 40 \"i\") (sumti_6 4 (KOhA 41 43 \"ko\")))\n", ""),
      ],
    # zo lu denpa
    #   .i se ki'u bo lo jufra poi se lidne zo lu selbe'i
    ),  # zo li'u raptcidu le jufra ta'i lo nu sitna
    (
      pieces: @["mi su", "'i do "],
      changes: @[
        (28, 0, "", "(sumti_6 0 (KOhA 0 2 \"mi\"))\n"),
        (28, 0, "", LINE_SUHI),
        (28, 0, LINE_SUHI, ""),
      ],
    # zo su poi lo spisa cu katna ke'a du zo su'i ca lo nu lo bavla'i spisa cu fanmo le valsi
    ),  # le valsi cu vimcu no da
    (
      pieces: @["mi klama .i ", "zei broda "],
      changes: @[
        (28, 0, LINE_MI_KLAMA, "(text_1 0 (I 10 11 \"i\"))\n"),
        (28, 0, "", LINE_ZEI),
        (28, 0, LINE_ZEI, ""),
      ],
    # zo zei rinka lo nu zo .i jorne lo valsi poi se lidne zo zei
    #   .i se ki'u bo zo .i krasi no jufra
    #   .i `NIF` selka'a
    ),  # `CLL 4.6`
  ]
    ## lo spisa be lo selci'a
    ##   .i lo cenba pe ro spisa ne'i `NIF`
    ##   .i ji'a lo cenba pe lo fanmo
    ##   .i ro stuzi pe le cenba cu se cipra



#[ ni'o ni'o ni'o lo tcidu ]#

func spansNif(nif: string): seq[tuple[start, finish: int]] =
  ## jarco lo stuzi poi ro valsi pe ro genvla pe le datnyvei cu krasi bu'u ke'a ku'o .e lo stuzi poi
  ##     se lidne le valsi ku'o ta'i le porsi pe le datnyvei
  func addSpans(node: TreeNif, spans: var seq[tuple[start, finish: int]]) =
    ## jmina lo stuzi pe ro valsi pe ro genvla poi cnita le jgena ku'o `spans`
    ##   .i lo minde cu vasru no valsi
    if node.kind != KindNif.Compound or node.text.startsWith("."): return
    if node.children.len > 0 and node.children[^1].kind == KindNif.Literal:
      var k = 0
      while node.children[k].kind == KindNif.Identifier: inc k
      for m in countup(k, node.children.high, 3):
        spans.add (node.children[m].number, node.children[m + 1].number)
      return
    for child in node.children: child.addSpans(spans)

  for node in nif.readModule.nested: node.addSpans(result)


func isOpener(occurrence: Occurrence): bool =
  ## jdice lo du'u le valsi cu cmavo zoi gy. I .gy. .a zoi gy. NIhO .gy.
  ##   .i ro le cmavo cu krasi lo jufra .a lo ju'agri
  occurrence.reading.is_word and occurrence.reading.selmaho.isSome and
    occurrence.reading.selmaho.get in {Selmaho.I, Selmaho.Niho}


func countCut(piece: string, sentences: openArray[string]): int =
  ## kancu lo jufra poi le porsi be lo valsi cu tcidu ke'a po'o
  ##   .i le spisa cu jalge lo nu jmina ro le jufra
  ##   .i ro le jufra poi le porsi cu tcidu ke'a po'o vasru pa cmavo be zoi gy. I .gy. .a zoi gy.
  ##       NIhO .gy. be'o noi pamoi valsi be le jufra
  ##   .i ku'i le pamoi jufra cu ka'e vasru no le cmavo
  ##   .i va'o lo nu la'e di'u na jetnu kei jarco li ni'u 1
  if sentences.join != piece: return -1
  for k in 0 ..< sentences.len:
    let reading = sentences[k].readStream
    # pa jufra po'o cu katna lo valsi
    if not reading.is_read or reading.occurrences.len == 0: continue
    for n in 0 ..< reading.occurrences.len:
      if reading.occurrences[n].isOpener != (n == 0 and (k > 0 or reading.occurrences[0].isOpener)):
        return -1
    inc result


func isSettledTyped(typed: string, at: int): bool =
  ## jdice lo du'u xu kau le lerfu pe `at` cu fendi lo selci'avla ca lo nu `typed` po'o cu se ciska
  ##   .i lo kutle'u cu fendi
  ##   .i denpa bu poi zvati lo jbini be re lerfu pe `0` bi'o `9` cu na fendi
  ##   .i denpa bu poi romoi gi'e se lidne pa lerfu pe `0` bi'o `9` cu na fendi
  ##   .i ki'u bo lo lerfu poi ba se ciska cu jdice lo du'u xu kau ri sinxa zo pi .a zo pi'e
  ##   .i le fancu cu ciska le javni pe `D1 a` ji'a gi'e pilno no fancu pe `stream.nim` .e
  ##       `live.nim`
  let c = typed[at]
  if c in Whitespace: return true
  if c != '.': return false
  let is_after_digit = at > 0 and typed[at - 1] in Digits
  if at == typed.high: return not is_after_digit
  not (is_after_digit and typed[at + 1] in Digits)


func readLive(
  text: string, cuts: openArray[int], is_growing = false, is_sentences = false
): ReadingLive =
  ## tcidu ro spisa be le selci'a ta'i lo porsi
  ##   .i le selci'a cu selka'a bu'u ro stuzi pe `cuts`
  ##   .i ralte `NIF` poi stali ba ro cenba
  ##   .i va'o lo nu `is_growing` jetnu kei cipra lo du'u `NIF` .e le rebla pe ro cenba poi lidne lo
  ##       fanmo cu mapti le selci'a poi ca zvati
  ##   .i va'o lo nu `is_sentences` jetnu cu tcidu ro jufra pe ro spisa ta'i lo porsi ta'i lo nu le
  ##       samtci cu tcidu ne'i lo cilta pe le papri kei gi'e jmina lo cenba pe le jufra fo pa cenba
  ##       pe le spisa
  var
    reader = initReaderLive()
    last = 0
  result = ReadingLive(nif: HEADER, is_held: true, is_grown: true, is_tied: true, is_cut: true)
  template apply(change: ChangeNif) =
    ## katna `NIF` poi selra'e ku'o ta'i lo nu le cenba cu jarco
    ##   .i ba bo jmina lo jgena pe le cenba gi'e ralte le cenba
    ##   .i cipra lo du'u ro valsi pe `NIF` poi le cenba cu ralte ke'a fanmo bu'u lo stuzi poi na se
    ##       lidne le krasi be le cenba kei .e lo du'u ro valsi poi le cenba cu jarco ke'a krasi
    ##       bu'u le krasi be le cenba
    result.is_held = result.is_held and change.at <= result.nif.len
    result.nif.setLen(min(change.at, result.nif.len))
    result.is_tied = result.is_tied and result.nif.spansNif.allIt(it.finish <= change.start) and
      (HEADER & change.text & change.tail).spansNif.allIt(it.start >= change.start)
    result.nif.add change.text
    result.is_held = result.is_held and result.nif == reader.toNif
    result.changes.add (change.at, change.start, change.text, change.tail)
  for k in 0 .. cuts.len:
    let at = (if k < cuts.len: cuts[k] else: text.len)
    var changes: seq[ChangeNif]
    if is_sentences:
      let
        sentences = text[last ..< at].toSentences
        count = text[last ..< at].countCut(sentences)
      result.is_cut = result.is_cut and count >= 0
      result.count_sentences += max(count, 0)
      for n in 0 ..< sentences.len: changes.add reader.push(sentences[n])
    else: changes.add reader.push(text[last ..< at])
    let change = (if is_sentences: changes.combine(reader.toNif) else: changes[0])
    apply(change)
    last = at
    var ending = at  # le selci'a poi ca zvati gi'e fanmo bu'u le romoi sinxa poi jbini lo valsi
    # lo lerfu poi se lidne `at` cu na zvati ca ro nu se ciska
    #   .i ki'u bo `isSettledTyped` tcidu lo pagbu po'o poi se ciska
    let typed = text[0 ..< at]
    while ending > 0 and not typed.isSettledTyped(ending - 1): dec ending
    if is_growing and ending > 0:
      let grown = readTextParts(text[0 ..< ending], is_live = true).reading.toNifParts
      result.is_grown = result.is_grown and result.nif & change.tail == grown
  let change = reader.finish  # le monfancu cu tcidu le se fancu be vo'a ca ro nu selpli
  apply(change)
  result.count_read = reader.countRead


func nifEnded(text: string): string = readTextParts(text).reading.toNifParts
  ## `NIF` pe pa selci'a poi se tcidu ta'i lo mulno


func isSame(a, b: ReaderLive): bool =
  ## jdice lo du'u le re tcidu cu ralte lo mintu datni
  ##   .i `start` .e `start_reading` pe pa jgena .e `start_ended` cu na se karbi
  ##   .i ki'u bo lo stuzi poi lo nu tcidu cu ka'e rapcfa bu'u ke'a cu jalge ji'a lo ni ro spisa cu
  ##       clani
  ##   .i se ki'u bo pa srera stuzi cu se cipra ta'i lo bavla'i nu galfi to `EDITS_PINNED` toi
  ##   .i `judged` pe lo jgena poi no valsi poi clani se lidne ke'a cu jdice ke'a cu du le stuzi poi
  ##       ke'a krasi bu'u ke'a
  ##   .i se ki'u bo le nu karbi cu cipra lo stuzi pe lo valsi poi clani po'o
  ##   .i ji'a le nu karbi cu cipra lo du'u `judged_most` du le traji be ro `judged` poi na se lidne
  privateAccess(ReaderLive)
  privateAccess(ItemLive)
  if (a.text, a.nif, a.tail, a.start, a.ending) != (b.text, b.nif, b.tail, b.start, b.ending) or
      (a.is_ended, a.stop, a.openers.len) != (b.is_ended, b.stop, b.openers.len) or
      a.items.len != b.items.len:
    return false
  var most: array[2, int]  # le traji be ro `judged` poi pu se tcidu
  for k in 0 ..< a.items.len:
    var pair = [a.items[k], b.items[k]]
    for n, item in pair.mpairs:
      most[n] = max(most[n], item.judged)
      if item.judged_most != most[n]: return false
      if item.judged <= item.start: item.judged = 0  # no valsi poi clani cu jdice le jgena
      (item.start, item.start_reading, item.judged_most) = (0, 0, 0)
    if pair[0] != pair[1]: return false
  true


func readEnded(text: string): ReaderLive =
  ## tcidu pa selci'a ta'i pa spisa gi'e fanmo
  result = initReaderLive()
  discard result.push(text)
  discard result.finish


func cutsWords(text: string): seq[int] =
  ## jarco lo stuzi pe ro kutle'u poi lidne lo valsi
  ##   .i se ki'u bo ro selci'avla cu du pa spisa
  for k in 1 ..< text.len:
    if text[k] == ' ': result.add k


func cutsRandom(text: string, rng: var Rand, most: int): seq[int] =
  ## jarco lo cunstu
  ##   .i lo ni re lamstu cu darno cu na zmadu `most`
  ##   .i se ki'u bo lo spisa cu katna lo valsi
  var at = rng.rand(1 .. most)
  while at < text.len:
    result.add at
    at += rng.rand(1 .. most)


func readPool(): seq[tuple[key, text: string, whole: ReadingParts]] =
  ## tcidu ro selci'a pe le selci'aste ta'i lo pagbu be le selci'a pa roi
  ##   .i le flalu poi tcidu le selci'a cu pilno le jalge
  for (key, text) in textsCorpora(): result.add (key, text, readTextParts(text))


func textCost(count: int): string =
  ## jmina lo pamoi jufra pe `Tatoeba` fo pa selci'a
  ##   .i `count` klani le jufra
  ##   .i ro le jufra cu stali lo ka jufra
  var texts: seq[string]
  # da'i lo nu katna cu fukpi ro cmima be le liste
  for k in 0 ..< count: texts.add SENTENCES_TATOEBA[k].text
  texts.join(" .i ")


func textTyped(count: int): string =
  ## rapli le mintu jufra pe `Tatoeba`
  for k in 0 ..< count: result.add (if k > 0: " .i " else: "") & textCost(SENTENCES_COST)


func textQuoted(count: int): string =
  ## jmina lo jufra pe `Tatoeba` fo pa selci'a poi le gerna cu curmi ke'a
  ##   .i se ki'u bo lo nenri selci'a poi vasru le selci'a cu fanmo pu no ri
  ##   .i ki'u bo lo jufra poi se to'e curmi cu ka'e fanmo lo nenri selci'a poi no famvla cu fanmo
  ##       ke'a to `solve` pe `grammar.nim` toi
  var texts: seq[string]
  for sentence in SENTENCES_TATOEBA:
    if texts.len == count: break
    texts.add sentence.text
    if not texts.join(" .i ").readText.is_read: texts.setLen(texts.high)
  texts.join(" .i ")



suite "Internal: Live text":
  let pool = readPool()

  test "Text read piece by piece gives NIF of its parts read whole, over corpora":
    var
      rng = initRand(SEED)
      count = 0
    for k, (key, text, whole) in pool:
      if k mod 2 == 1: continue  # ro boi remoi se ciska ki'u lo jdima be le cipra
      checkpoint key & ": " & text
      let live = text.readLive(text.cutsRandom(rng, PIECE_CORPORA_MOST))
      check live.nif == whole.reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # lo sinxa be lo stuzi cu katna ne'i `NIF` poi selra'e
      check live.is_held  # le stedu be `live.nim`
      # lo stuzi poi le cenba cu krasi bu'u ke'a
      check live.is_tied  # `ChangeNif` pe `live.nim`
      inc count
    # lo bandu cu ralte lo selci'a pe le selci'aste
    check count >= COUNT_CORPORA_LEAST  # `IX.3`


  test "Each word that live reader reads from a piece names its sign at bytes of whole text":
    # le valsi poi pa lerfu .a pa sinxa cu sinxa ke'a cu sinxa le stuzi pe le sinxa ne'i le
    #     mulselci'a
    #   .i le ctuca pe la rictaigau cu tcidu le stuzi to `D3 a` pe `#1101` toi
    privateAccess(ReaderLive)
    var reader = initReaderLive()
    reader.text = "mi ponse $5 .e li ½"
    var region: ReadingParts
    region.readFrom(reader, 9, is_final = true)
    let
      whole = readTextParts(reader.text).reading.occurrences
      piece = region.reading.occurrences
    check piece.len == whole.len - 2
    check piece.mapIt(it.sign) == whole[2 .. ^1].mapIt(it.sign)
    check piece.mapIt((it.start, it.finish)) == whole[2 .. ^1].mapIt((it.start, it.finish))


  test "Text whose later word changes a far judgement gives NIF of its parts read whole":
    for text in TEXTS_JUDGED:
      checkpoint text
      let nif = text.nifEnded
      check text.readEnded.toNif == nif  # le flalu pe le stedu be `live.nim`
      for cut in 1 ..< text.len:
        check text.readLive([cut]).nif == nif  # `judgedBefore` pe `live.nim`
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == nif  # `judgedBefore` pe `live.nim`
      check live.is_grown  # `isClosingLohu` pe `prose.nim`


  test "Text built of words that reach back gives NIF of its parts read whole, and grows":
    var rng = initRand(SEED)
    # pa lo re xadba be le selci'a cu vasru lo sinxa pe `LUT_CMAVO_BY_MARK` to `#1427` toi
    for k in 0 ..< 2 * COUNT_BUILT:
      let
        text = (if k < COUNT_BUILT: rng.textBuilt else: rng.textMarked)
        cuts = text.cutsRandom(rng, PIECE_MOST)
      checkpoint "`" & text & "` cu se katna bu'u `" & $cuts & "`"
      let live = text.readLive(cuts, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # lo sinxa be lo stuzi cu katna ne'i `NIF` poi selra'e
      check live.is_held  # le stedu be `live.nim`
      # le rebla cu zenba ta'i lo nu le selci'a poi ca zvati cu jarco le rebla
      check live.is_grown  # le stedu be `live.nim`
      # lo stuzi poi le cenba cu krasi bu'u ke'a
      check live.is_tied  # `ChangeNif` pe `live.nim`
      # ro valsi cu zvati pa pezli
      check readTextParts(text).reading.isCovering(text)  # le stedu be `nif.nim`


  test "Piece read sentence by sentence gives NIF that piece read whole gives, over corpora":
    var
      rng = initRand(SEED)
      count = 0
    for k, (key, text, whole) in pool:
      # ro boi vomoi se ciska
      #   .i le flalu poi tcidu ro boi remoi se ciska cu na tcidu le selci'a
      if k mod 4 != 1: continue
      checkpoint key & ": " & text
      let live = text.readLive(text.cutsRandom(rng, PIECE_CORPORA_MOST), is_sentences = true)
      # le nu katna cu galfi no pagbu be `NIF`
      check live.nif == whole.reading.toNifParts  # `toSentences` pe `live.nim`
      # `NIF` poi lidne le mecraistu cu stali
      check live.is_held  # `combine` pe `live.nim`
      # le jalge cu jorne le selci'a le mecraistu
      check live.is_tied  # `combine` pe `live.nim`
      # pa cmavo be zoi gy. I .gy. .a zoi gy. NIhO .gy. be'o po'o cu krasi lo jufra
      check live.is_cut  # `toSentences` pe `live.nim`
      inc count
    # lo bandu cu ralte lo selci'a pe le selci'aste
    check count >= COUNT_SENTENCES_CORPORA_LEAST  # `IX.3`


  test "Text built, read sentence by sentence, gives NIF of its parts read whole, and grows":
    var
      rng = initRand(SEED)
      count = 0
    for k in 0 ..< COUNT_BUILT:
      let
        text = rng.textBuilt
        # lo spisa cu vasru so'i valsi
        #   .i se ki'u bo lo spisa cu vasru lo jufra
        cuts = text.cutsRandom(rng, PIECE_MOST * 4)
      checkpoint "`" & text & "` cu se katna bu'u `" & $cuts & "`"
      let live = text.readLive(cuts, is_growing = true, is_sentences = true)
      # le nu katna cu galfi no pagbu be `NIF`
      check live.nif == readTextParts(text).reading.toNifParts  # `toSentences`
      # `NIF` poi lidne le mecraistu cu stali
      check live.is_held  # `combine` pe `live.nim`
      # le rebla pe le romoi jufra cu du le rebla pe le spisa
      check live.is_grown  # `combine` pe `live.nim`
      # le jalge cu jorne le selci'a le mecraistu
      check live.is_tied  # `combine` pe `live.nim`
      # pa cmavo be zoi gy. I .gy. .a zoi gy. NIhO .gy. be'o po'o cu krasi lo jufra
      check live.is_cut  # `toSentences` pe `live.nim`
      count += live.count_sentences
    # lo bandu cu ralte lo jufra poi le porsi be lo valsi cu tcidu ke'a po'o
    check count >= COUNT_SENTENCES_LEAST  # `IX.3`


  test "Text cut back to any byte, then read on, gives NIF of text read whole, after its end too":
    var
      rng = initRand(SEED_CUT)
      texts: seq[string]
      count = 0
    for k, (_, text, _) in pool:
      if k mod 16 == 0 and text.len < LENGTH_CUT_MOST: texts.add text
    for k in 0 ..< COUNT_CUT_BUILT:
      texts.add rng.textBuilt
      # pa lo ci selci'a cu claxu so'i kunti
      #   .i se ki'u bo pa selci'avla cu vasru za'u valsi
      if k mod 3 == 0: texts[^1] = texts[^1].split(' ').mapIt(it & " ".repeat(rng.rand(1))).join
      texts.add rng.textMarked  # lo sinxa cu pencu lo valsi to `#1427` toi
    for text in texts:
      var
        (live, read) = (initReaderLive(), "")
        nif = live.toNif
        tail = ""
      template taken(change: ChangeNif) =
        ## galfi le `NIF` poi le selbe'i cu ralte ke'a ja'i pa cenba
        let change_now = change
        nif = nif[0 ..< change_now.at] & change_now.text
        tail = change_now.tail
      template compared(is_ended: bool) =
        ## karbi `NIF` `NIF` noi pa cnino tcidu cu dunda ke'a
        ##   .i pa linji poi pa spisa cu ralte ke'a ne'i le rebla cu ka'e stodi ba lo nu re spisa cu
        ##       klama
        ##   .i se ki'u bo le fancu cu karbi `NIF` jo'u le rebla
        var
          fresh = initReaderLive()
          whole = fresh.push(read)
        if is_ended: whole = fresh.finish
        checkpoint read.escape
        check nif & tail == fresh.toNif & whole.tail  # `rewind` pe `live.nim`
        check nif == live.toNif  # `rewind` pe `live.nim`
        inc count
      for round in 0 ..< ROUNDS_CUT:
        let rest = text[read.len .. ^1]
        if rest.len > 0:
          let piece = rest[0 ..< rng.rand(1 .. rest.len)]
          taken live.push(piece)
          read.add piece
          compared(is_ended = false)
        # le cimoi be lo ci nu vimcu cu se lidne le fanmo
        if round mod 3 == 2 and read.len > 0:
          taken live.finish
          compared(is_ended = true)
        read.setLen(rng.rand(0 .. read.len))
        taken live.rewind(read.len)
        if read.len > 0: compared(is_ended = false)
    check count >= COUNT_CUT_LEAST  # `IX.3`


  test "Cut that reaches past two sentences reads again as far as its text asks":
    for (text, at, is_ended, rest) in CUTS_PINNED:
      var (live, fresh) = (initReaderLive(), initReaderLive())
      discard live.push(text)
      if is_ended: discard live.finish
      let
        tail = live.rewind(at).tail
        whole = fresh.push(text[0 ..< at])
      checkpoint text
      check live.toNif == fresh.toNif and tail == whole.tail  # `rewind` pe `live.nim`
      var emptied = initReaderLive()
      discard emptied.push(text)
      discard emptied.rewind(0)
      check emptied.isSame(initReaderLive())  # `rewind` pe `live.nim`
      for reader in [live.addr, fresh.addr]:
        if rest.len > 0: discard reader[].push(rest)
        discard reader[].finish
      check live.toNif == fresh.toNif  # `rewind` pe `live.nim`


  test "Text too deep to read is refused at the same place, live and whole, whatever stands before":
    for start in STARTS_DEEP:
      let
        text = start & TEXT_DEEP
        nif = text.nifEnded
      checkpoint text
      check " text (nitcu) " in nif  # `LEVELS_MOST` pe `grammar.nim`
      check text.readEnded.toNif == nif  # `levelsExcess` pe `grammar.nim`


  test "Edit that reaches past its sentence reads as far as its text asks, and leaves same reader":
    for texts in EDITS_PINNED:
      var live = texts[0].readEnded
      for k in 1 ..< texts.len:
        let (before, after) = (texts[k-1], texts[k])
        var ahead, behind = 0
        while ahead < min(before.len, after.len) and before[ahead] == after[ahead]: inc ahead
        while behind < min(before.len, after.len) - ahead and
            before[^(behind + 1)] == after[^(behind + 1)]: inc behind
        checkpoint "`" & before & "` ce'o `" & after & "`"
        let
          nif = live.toNif
          change = live.replace(ahead, before.len - behind, after[ahead ..< after.len - behind])
        check change.finish == after.len and change.tail == ""  # `replace` pe `live.nim`
        check nif[0 ..< change.at] & change.text == after.nifEnded  # `replace` pe `live.nim`
        check live.isSame(after.readEnded)  # `replace` pe `live.nim`


  test "Text with a span replaced gives NIF of text read whole, over corpora and built text":
    # pa selci'a cu cenba so'o roi
    #   .i se ki'u bo ro cenba cu galfi le jalge be lo pu cenba
    var
      rng = initRand(SEED_EDIT)
      texts: seq[string]
      count, count_kept, count_stopped = 0
    for k, (_, text, _) in pool:
      if k mod 16 == 0 and text.len < LENGTH_CUT_MOST: texts.add text
    for k in 0 ..< COUNT_EDIT_BUILT:
      let first = rng.rand(SENTENCES_TATOEBA.high - SENTENCES_EDIT)
      var sentences: seq[string]
      for n in 0 ..< rng.rand(1 .. SENTENCES_EDIT):
        sentences.add SENTENCES_TATOEBA[first + n].text
      if k mod 3 > 0: sentences.insert(rng.textBuilt, rng.rand(sentences.len))
      if k mod 3 > 1: sentences.insert(rng.textBuilt, rng.rand(sentences.len))
      texts.add sentences.join(" .i ")
    for original in texts:
      var
        text = original
        live = initReaderLive()
      discard live.push(text)
      discard live.finish
      var nif = live.toNif
      for round in 0 ..< ROUNDS_EDIT:
        let
          first = rng.rand(text.len)
          last = min(text.len, first + (if rng.rand(1) == 0: 0 else: rng.rand(1 .. 12)))
          piece = case rng.rand(4)
            of 0: ""
            of 1: $"aeioubklmnrst'. "[rng.rand(15)]
            of 2: " .i "
            of 3: rng.textBuilt & " "
            else: rng.textBuilt.split(' ')[0]
          count_read = live.countRead
        checkpoint "`" & text.escape & "` " & $first & " " & $last & " `" & piece & "`"
        text = text[0 ..< first] & piece & text[last .. ^1]
        var change = live.replace(first, last, piece)
        nif = nif[0 ..< change.at] & change.text
        check nif == live.toNif  # `ChangeNif` pe `live.nim`
        if live.countRead - count_read < text.len div 2: inc count_kept
        if change.finish < text.len:
          inc count_stopped
          var fresh = initReaderLive()
          let whole = fresh.push(text[0 ..< change.finish])
          check nif & change.tail == fresh.toNif & whole.tail  # `replace` pe `live.nim`
          change = live.push(text[change.finish .. ^1])
          nif = nif[0 ..< change.at] & change.text
          change = live.finish
          nif = nif[0 ..< change.at] & change.text
        check nif == text.nifEnded and change.tail == ""  # `replace` pe `live.nim`
        check live.isSame(text.readEnded)  # `replace` pe `live.nim`
        inc count
    checkpoint $count & " " & $count_kept & " " & $count_stopped
    check count >= COUNT_EDIT_LEAST  # `IX.3`
    check count_kept >= COUNT_KEPT_LEAST  # `IX.3`
    check count_stopped >= COUNT_STOPPED_LEAST  # `IX.3`


  test "Letter typed in long text costs its own sentence, wherever it stands and at each length":
    # lo ni lo stuzi cu se tcidu cu kancu le jdima
    var reads: array[2, seq[int]]
    for count in COUNTS_TYPED:
      for place in 0 .. 1:
        var
          text = textTyped(count)
          at = if place == 0: text.find(" .i ") + 4 else: text.len
          live = initReaderLive()
          most = 0
        discard live.push(text)
        discard live.finish
        for letter in LETTERS_TYPED:
          let
            count_read = live.countRead
            change = live.replace(at, at, $letter)
          text.insert($letter, at)
          inc at
          most = max(most, live.countRead - count_read)
          check change.finish == text.len  # `replace` pe `live.nim`
        check live.isSame(text.readEnded)  # `replace` pe `live.nim`
        reads[place].add most
    for place in 0 .. 1:
      checkpoint $reads[place]
      check reads[place].allIt(it == reads[place][0])  # `#1917`
      check reads[place][0] <= READ_TYPED_MOST  # `#1917`


  test "Word behind one that waits or is refused at the start costs its own sentence":
    for start in WAITS_TYPED:
      checkpoint start
      let text = start & textTyped(COUNTS_TYPED[^1])
      var
        live = initReaderLive()
        first = 0
      for last in text.cutsWords & @[text.len]:
        discard live.push(text[first ..< last])
        first = last
      discard live.finish
      check live.countRead <= TIMES_READ_MOST * text.len  # `settled` pe `live.nim`


  test "Letter typed in quotation has grammar read its own sentence alone, one that breaks it too":
    privateAccess(ReaderLive)
    privateAccess(ChartsKept)
    privateAccess(Chart)
    privateAccess(PartsKept)
    for n, (start, ending) in QUOTES_TYPED.cycle(2):
      let
        letters = (if n < QUOTES_TYPED.len: LETTERS_TYPED else: LETTERS_BROKEN)
        # no famvla cu fanmo le nenri selci'a
        #   .i lo nenri be zo lo'u .a zo zoi na selci'a
        is_open = ending == "" and ["lu ", "to ", "tu'e "].anyIt(start.endsWith(it))
      checkpoint "`" & start & "` `" & letters & "` `" & ending & "`"
      var
        # no kravla poi le romoi jufra cu vasru ke'a cu ca'o kalri ca lo nu le valsi cu denpa
        text = start & textQuoted(SENTENCES_COST) & " .i mi klama" & ending
        at = text.find(" .i ", text.len div 2) + 4
        live = text.readEnded
      let count = live.charts.parts.parts.len
      for letter in letters:
        let
          count_before = live.charts.parts.parts.len
          words_before = live.charts.parts.count_terminals
          change = live.replace(at, at, $letter)
        text.insert($letter, at)
        inc at
        if change.finish < text.len:
          discard live.push(text[change.finish .. ^1])
          discard live.finish
        check live.charts.parts.parts.len - count_before in 0 .. PARTS_TYPED_MOST[is_open]
          # `readKept`
        check live.charts.parts.count_terminals - words_before in 0 .. WORDS_TYPED_MOST[is_open]
          # `buildText` le gerna na raptcidu le drata jufra
        check live.charts.whole.terminals.len <= WORDS_TYPED_MOST[false]  # `markPart`
      check live.isSame(text.readEnded)  # `replace` pe `live.nim`
      check live.charts.parts.parts.len - count >= PARTS_TYPED_LEAST  # `forgetSets`


  test "Letter typed in the last sentence has the reader read that sentence once":
    # le jufra cu fanmo le selci'a
    #   .i se ki'u bo lo nu tcidu za'u re'u cu gunka secau lo prali
    #   .i lo selci'a pe zo tu'e poi ca'o kalri cu du so'i jgena
    for (start, ending) in QUOTES_TYPED[0 .. 2]:
      checkpoint "`" & start & "` `" & ending & "`"
      var
        text = "mi citka .i " & start & textQuoted(SENTENCES_COST) & ending
        at = text.find(" .i ", text.len div 2) + 4
        live = text.readEnded
      for letter in "do klama ":
        let
          count_read = live.countRead
          change = live.replace(at, at, $letter)
        text.insert($letter, at)
        inc at
        check change.finish == text.len  # `replace` pe `live.nim`
        check live.countRead - count_read <= text.len  # `replace` pe `live.nim`
      check live.isSame(text.readEnded)  # `replace` pe `live.nim`


  test "Letter typed right before the last sentence keeps the long quotation that it holds":
    # ro stuzi cu zvati lo jbini be le romoi valsi bei le bavla'i me zo .i
    let sentence = "mi citka"
    for at in sentence.len .. sentence.len + 2:
      var
        text = sentence & " .i mi cusku lu " & textTyped(COUNTS_TYPED[0]) & " li'u"
        live = text.readEnded
      for letter in " do":
        let count_read = live.countRead
        checkpoint "`" & text[0 ..< at] & "` ce'o `" & letter & "`"
        check live.replace(at, at, $letter).finish == text.len + 1  # `replace` pe `live.nim`
        text.insert($letter, at)
        check live.countRead - count_read <= READ_TYPED_MOST  # `#1917`
      check live.isSame(text.readEnded)  # `replace` pe `live.nim`


  test "Edit that joins the last sentence to the one before it reads both once":
    let
      ending = "cusku lu " & textTyped(COUNTS_TYPED[0]) & " li'u"
      joined = "mi citka " & ending
    var live = readEnded("mi citka .i " & ending)
    let
      count_read = live.countRead
      change = live.replace("mi citka ".len, "mi citka .i ".len, "")
    check change.finish == joined.len  # `replace` pe `live.nim`
    check live.countRead - count_read <= joined.len  # `replace` pe `live.nim`
    check live.isSame(joined.readEnded)  # `replace` pe `live.nim`


  test "Letter typed after quotation keeps the trees of its sentences":
    privateAccess(ReaderLive)
    privateAccess(ChartsKept)
    privateAccess(PartsKept)
    var
      text = "lu mi citka .i do pinxe li'u cu selsku" & " .i mi klama".repeat(6)
      at = text.find("mi klama") + "mi klama".len
      live = text.readEnded
    let count = live.charts.parts.parts.len
    check count >= 3  # ro jufra pe le nu sitna ge'u .e le sruri
    for letter in LETTERS_TYPED:
      check live.replace(at, at, $letter).finish == text.len + 1  # `replace` pe `live.nim`
      text.insert($letter, at)
      inc at
      check live.charts.parts.parts.len >= count  # `forgetSets`
    check live.isSame(text.readEnded)  # `replace` pe `live.nim`


  test "Letter typed between two erased words far apart costs its own sentence":
    var
      text = "mi si do klama .i " & textTyped(COUNTS_TYPED[^1]) & " .i do si mi klama"
      at = text.find(" .i ", text.len div 2) + 4
      live = text.readEnded
    for letter in LETTERS_TYPED:
      let count_read = live.countRead
      check live.replace(at, at, $letter).finish == text.len + 1  # `replace` pe `live.nim`
      text.insert($letter, at)
      inc at
      check live.countRead - count_read <= READ_TYPED_MOST  # `judgedBefore` pe `live.nim`
    check live.isSame(text.readEnded)  # `replace` pe `live.nim`


  test "Letter typed behind su leaves the text that su closed unread":
    let text = textTyped(COUNTS_TYPED[^1]) & " su mi klama"
    var live = text.readEnded
    let
      count_read = live.countRead
      change = live.replace(text.len, text.len, "u")
    check change.finish == text.len + 1  # `replace` pe `live.nim`
    check live.isSame((text & "u").readEnded)  # `replace` pe `live.nim`
    check live.countRead - count_read <= READ_TYPED_MOST  # `#1917`


  test "Edit that opens a parenthesis stops on its way, and one that takes it back reads all once":
    var live = initReaderLive()
    let text = textQuoted(SENTENCES_COST * COUNTS_TYPED[^1])
    discard live.push(text)
    discard live.finish
    let
      change = live.replace(0, 0, "to ")
      limit = "to ".len + BYTES_AHEAD_MOST
      most = text.split(" .i ").mapIt(it.len).max + " .i ".len
    check change.finish in limit .. limit + most  # `BYTES_AHEAD_MOST` pe `live.nim`
    discard live.push(("to " & text)[change.finish .. ^1])
    discard live.finish
    check live.toNif == ("to " & text).nifEnded  # `replace` pe `live.nim`
    # pa mulno pagbu cu vasru ro le selci'a
    #   .i se ki'u bo no jufra cu ka'e stali gi'a jorne
    let
      count_read = live.countRead
      change_back = live.replace(0, 3, "")
    check change_back.finish == text.len  # `replace` pe `live.nim`
    check live.countRead - count_read <= text.len  # `replace` pe `live.nim`
    check live.toNif == text.nifEnded  # `replace` pe `live.nim`


  test "Edit before one sentence longer than the limit reads it whole, and keeps the rest":
    let
      long = "mi klama" & " gi'e klama".repeat(BYTES_AHEAD_MOST div 10)
      text = "mi mo .i " & long & " .i do mo .i " & textTyped(COUNTS_TYPED[0])
    var live = text.readEnded
    let
      count_read = live.countRead
      change = live.replace("mi mo ".len, "mi mo ".len, "zo ")  # le jufra cu jorne le clani jufra
    check long.len > BYTES_AHEAD_MOST  # `BYTES_AHEAD_MOST` pe `live.nim`
    check change.finish == text.len + "zo ".len  # `anchors` pe `live.nim`
    check live.countRead - count_read < 2 * long.len  # `anchors` pe `live.nim`


  test "Text nested too deep, typed word by word, gives NIF of its parts read whole":
    for (k, count) in NESTS_LIVE:
      let text = textNested(k, count)
      checkpoint text
      check not text.readText.is_read  # `DEPTH_MOST` pe `grammar.nim`
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      check live.is_grown  # `DEPTH_MOST` pe `grammar.nim`


  test "Verdict on text near depth limit hangs on no tree that an earlier piece chose":
    var
      live = initReaderLive()
      text = ""
    for piece in PIECES_DEEP:
      text.add piece
      var fresh = initReaderLive()
      let (delta, delta_fresh) = (live.push(piece), fresh.push(text))
      checkpoint text
      check delta.tail == delta_fresh.tail  # `chooseTree` pe `grammar.nim`
      check live.toNif == fresh.toNif  # `chooseTree` pe `grammar.nim`


  test "Lo'u whose le'u erasure erases waits for none, so text after it reads as stream reads it":
    for text in TEXTS_LOHU_ERASED:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # le porsi be lo valsi cu tcidu zo le'u poi lo nu vimcu cu vimcu ke'a
      check live.is_grown  # le stedu be `prose.nim` to `CLL 19.9` toi


  test "Lo'u that zo quotes in stream quotes nothing there, though rules refuse zo":
    for text in TEXTS_LOHU_QUOTED:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # le porsi be lo valsi cu tcidu zo lo'u poi zo zo sitna ke'a
      check live.is_grown  # le stedu be `prose.nim` to `CLL 19.10` toi


  test "Le'u closes a lo'u that the rules alone hold open, where stream read it as a quoted word":
    for text in TEXTS_LOHU_RULED:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # lo javni cu tcidu zo lo'u poi le porsi be lo valsi cu tcidu ke'a ta'i lo se sitna
      check live.is_grown  # le stedu be `prose.nim` to `CLL 19.9` toi


  test "Lo'u that waits is kept once, at its own byte, and says whether the rules alone hold it":
    for (text, is_waiting, is_ruled) in TEXTS_LOHU_WAITING:
      checkpoint text
      var reader = initReaderLive()
      for word in text.split(' '): discard reader.push(word & " ")
      privateAccess(ReaderLive)
      privateAccess(OpenerLive)
      let expected = (if is_waiting: @[(text.find("lo'u"), is_ruled)] else: @[])
      check reader.openers.mapIt((it.at, it.is_ruled)) == expected


  test "Lo'u that rules hold in quotation waits, where stream reads words it quotes":
    for text in TEXTS_LOHU_HELD:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # le porsi be lo valsi cu tcidu lo valsi poi zo lo'u sitna ke'a
      check live.is_grown  # le stedu be `prose.nim` to `CLL 19.9` toi


  test "Le'u reads back to a word before its lo'u that rules refused while lo'u stood open":
    for text in TEXTS_LOHU_AFTER:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # lo javni cu curmi zo zo ba lo nu zo le'u klama
      check live.is_grown  # le stedu be `prose.nim` to `CLL 19.9` toi


  test "Erasure sets free the su that zo quotes, once more erasure lets the rules take zo":
    for text in TEXTS_SU_AGAIN:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # le tricu poi ca'o kalri cu jarco zo su poi zo zo sitna ke'a
      check live.is_grown  # le stedu be `live.nim` to `CLL 19.13` toi


  test "Each short text of words that label, quote or erase reads word by word as read whole":
    var count = 0

    proc walkTexts(reader: ReaderLive, text: string, words: openArray[string], left: int) =
      ## cipra ro selci'a poi se krasi `text`
      ##   .i `left` jimte lo ni lo valsi cu se jmina
      ##   .i `reader` pu tcidu `text`
      ##   .i se ki'u bo ro spisa cu se tcidu pa roi
      for word in words:
        let longer = text & word & " "
        var next = reader
        let change = next.push(word & " ")
        var ended = next
        discard ended.finish
        inc count
        let
          is_whole = ended.toNif == readTextParts(longer).reading.toNifParts
          grown = readTextParts(longer, is_live = true).reading.toNifParts
        if not is_whole or next.toNif & change.tail != grown:  # le flalu pe le stedu be `live.nim`
          checkpoint longer
          fail()
        if left > 1: next.walkTexts(longer, words, left - 1)

    var expected = 0
    for walk in WALKS_LIVE:
      initReaderLive().walkTexts("", walk.words, walk.most)
      for size in 1 .. walk.most: expected += walk.words.len^size
    check count == expected


  test "Sa reads again where word after it changes, past words stream or rules refuse":
    for text in TEXTS_SA_PARTED:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # le rebla cu zenba ta'i lo nu le selci'a poi ca zvati cu jarco le rebla
      check live.is_grown  # le stedu be `live.nim` to `CLL 19.13` toi


  test "Zei that rules refuse reads again with quotation after it, once they refuse quotation":
    for text in TEXTS_ZEI_REFUSED:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # le rebla cu zenba ta'i lo nu le selci'a poi ca zvati cu jarco le rebla
      check live.is_grown  # le stedu be `live.nim` to `CLL 19.16` toi


  test "Indicator labels the word before it, though no list holds that word and parts follow it":
    for text in TEXTS_LABELED:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # le rebla cu zenba ta'i lo nu le selci'a poi ca zvati cu jarco le rebla
      check live.is_grown  # le stedu be `live.nim` to `CLL 13.9` toi


  test "Indicator after su reads back past no su, though lo'u before each su waits":
    # le tcidu cu klama no valsi poi lidne zo su
    #   .i ki'u bo lo cnivla poi se lidne zo su cu tcita no valsi
    let
      text = "lo'u" & " ui su".repeat(COUNT_SU)
      live = text.readLive(text.cutsWords)
    check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
    check live.count_read <= 3 * text.len


  test "Erasure after a plain su reads no text before that su again":
    # lo nu vimcu klama zo su po'o poi lo nu sitna cu sitna ke'a
    let
      before = "mi" & " mi".repeat(COUNT_SU) & " su"
      after = "ku si" & " ku si".repeat(COUNT_SU)
      text = before & " " & after
      costs = [before, after, text].mapIt(it.readLive(it.cutsWords).count_read)
    check costs[2] <= costs[0] + costs[1] + 3 * text.len


  test "Closer reads back past text read again, where opener there opens no more":
    for (text, cuts) in CUTS_CLOSER:
      checkpoint "`" & text & "` cu se katna bu'u `" & $cuts & "`"
      let live = text.readLive(cuts, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # lo famvla be lo kravla poi denpa
      check live.is_grown  # le stedu be `live.nim` to `CLL 17.4` toi


  test "Su ends text before it, which stays, save where quotation quotes it once closed":
    for text in TEXTS_SU:
      checkpoint text
      let live = text.readLive(text.cutsWords, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # zo su .e lo nu sitna poi sitna zo su
      check live.is_grown  # le stedu be `live.nim` to `CLL 19.13` toi


  test "Fa'o goes out once, and end reads it again from span of its node":
    for (text, cuts) in CUTS_ENDED:
      checkpoint "`" & text & "` cu se katna bu'u `" & $cuts & "`"
      let live = text.readLive(cuts, is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      # zo fa'o poi fanmo le selci'a
      check live.is_grown  # le stedu be `live.nim` to `CLL 19.15` toi


  test "Parts lose nothing of tree: assembleText builds tree grammar gives, over corpora":
    var count = 0
    for (key, text, whole) in pool:
      template reading: untyped = whole.reading
        ## lo datcme be lo jalge be lo nu tcidu lo pagbu
        ##   .i `let` da'i fukpi le jalge
      let is_read = reading.units.allIt(it.is_read) and reading.tree.children.len > 1
      if not is_read: continue
      let
        terminals = reading.units.mapIt(it.terminal)
        strict = terminals.readGrammar
      if not strict.is_read: continue
      checkpoint key & ": " & text
      var
        parts = reading.tree.children
        tree: Node
      # lo pagbu cu zbasu lo tricu be le selci'a
      check terminals.assembleText(parts, tree)  # le stedu be `grammar.nim`
      # no pagbu be le tricu cu selcri
      check tree.toNif(reading) == strict.tree.toNif(reading)  # le stedu be `live.nim`
      inc count
    # lo bandu cu ralte lo selci'a poi vasru za'u pa pagbu be le selci'a
    check count >= COUNT_PARTED_LEAST  # `IX.3`


  test "Point and digit group read typed byte by byte or in pieces as read whole, and grow":
    # `Architect` jdice `D1 a` bu'u `#991` gi'e jdice `D5 c` bu'u `#1003`
    #   .i denpa bu poi romoi gi'e se lidne pa lerfu cu sinxa lo denpa
    #   .i ba lo nu lo lerfu cu se ciska ba denpa bu kei denpa bu cu sinxa zo pi .a zo pi'e
    #   .i no jgena cu zvati ne'i lo porsi poi vasru su'o re boi denpa bu
    #   .i se ki'u bo le mivyselci'a cu tcidu ro le porsi ta'i lo mulno
    #   .i ro selci'a cu se tcidu ta'i lo nu ro lerfu cu spisa kei .e lo nu lo cunso stuzi cu katna
    #   .i lo spisa poi vasru so'i lerfu cu se benji ca lo nu lo selci'a cu se jmina fi le papri
    var rng = initRand(SEED)
    for text in [
        "li 3.14 .i li 1,000", "mi viska 3. do", "li 1,000.5 du li 1,000 su'i pi 5",
        "li 3,14 du li ci", "mi fa'o 3.5 do", "mi fa'o 1,000.5 do", "zoi 5 2.5 5 5",
        "mi viska li 3.", "li 1.2.3 .e li 192.168.0.1", "mi fa'o 1.2.3 do",
        "li 1.2.3boi4.5 .i li 1,000.2.3", "mi ponse €1.2.3"]:
      for draw in 0 .. DRAWS_NUMBERED:
        let cuts = (if draw == 0: toSeq(1 ..< text.len) else: text.cutsRandom(rng, PIECE_MOST))
        checkpoint "`" & text & "` cu se katna bu'u `" & $cuts & "`"
        let live = text.readLive(cuts, is_growing = true)
        # le flalu pe le stedu be `live.nim`
        check live.nif == readTextParts(text).reading.toNifParts
        check live.is_held  # le stedu be `live.nim`
        check live.is_grown  # le stedu be `live.nim`
        check live.is_tied  # `ChangeNif` pe `live.nim`


  test "Run of number words reads typed byte by byte as read whole, and grows":
    # `Architect` jdice `D3 a` bu'u `#991`
    #   .i lo namcu cu na mulno pu lo valsi pe `PA` to `CLL 18.6` toi
    #   .i se ki'u bo pa valsi pe `PA` poi se ciska cu cenba lo tricu pe lo pu valsi
    var texts = @["le pano moi .i le 10moi", "li su'i pareci du li xa"]
    for a in WORDS_DIGITS:
      for b in WORDS_DIGITS:
        texts.add "le " & a & " " & b & " moi .i le " & a & " boi " & b & " moi"
    for text in texts:
      checkpoint text
      let live = text.readLive(toSeq(1 ..< text.len), is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      check live.is_held  # le stedu be `live.nim`
      check live.is_grown  # le stedu be `live.nim`
      check live.is_tied  # `ChangeNif` pe `live.nim`


  test "Run of letter and number words reads typed byte by byte as read whole, and grows":
    # `Architect` jdice `D1 a` bu'u `#992`
    #   .i lo lerfu porsi .e lo namcu cu na mulno pu lo valsi pe `PA` .a lo lerfu valsi to
    #       `CLL 17.9` toi
    #   .i se ki'u bo pa valsi poi se ciska cu cenba lo tricu pe lo pu valsi
    var texts = @[".abu dunda by. cy. .i xy. boi ro prenu cu prami", "mi viska re boi vy."]
    for a in WORDS_RUNS:
      for b in WORDS_RUNS:
        texts.add "le " & a & " " & b & " moi .i le " & a & " boi " & b & " moi"
    for text in texts:
      checkpoint text
      let live = text.readLive(toSeq(1 ..< text.len), is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      check live.is_held  # le stedu be `live.nim`
      check live.is_grown  # le stedu be `live.nim`
      check live.is_tied  # `ChangeNif` pe `live.nim`


  test "Sign of money or number reads typed byte by byte or in pieces as read whole, and grows":
    # `Architect` jdice `D1 a` .e `D2 a` .e `D3 a` .e `D4 b` .e `D7 c` .e `D9 b` bu'u `#1003`
    #   .i lo jdini sinxa cu sinxa lo valsi va'o lo nu pencu pa namcu
    #   .i lo sinxa pe lo namcu cu sinxa lo valsi va'o lo nu zvati lo stuzi poi le javni cu cusku
    #   .i ro selci'a cu se tcidu ta'i lo nu ro lerfu cu spisa kei .e lo nu lo cunso stuzi cu katna
    var rng = initRand(SEED)
    for text in [
        "mi ponse €5 .e $6", "lo jdima cu du 86,000,704.75€", "mi ponse ci ¥5 .i 50¢ cu cmalu",
        "5 € .i 5€6 .i mi ponse £5", "€", "mi ponse $5$", "li -5% .e li ½ .i mi ponse ~5€",
        "li π .i li 2π .i li 5-3 .i li −5 .i 5.%", "li -∞ .i mi ponse -$5 .e $-5",
        "mi ponse €½ .e 5%€ .i 5€-5", "mi ponse $5% .i -€5% .i 5% €5 .i $0.05"]:
      for draw in 0 .. DRAWS_NUMBERED:
        let cuts = (if draw == 0: toSeq(1 ..< text.len) else: text.cutsRandom(rng, PIECE_MOST))
        checkpoint "`" & text & "` cu se katna bu'u `" & $cuts & "`"
        let live = text.readLive(cuts, is_growing = true)
        # le flalu pe le stedu be `live.nim`
        check live.nif == readTextParts(text).reading.toNifParts
        check live.is_held  # le stedu be `live.nim`
        check live.is_grown  # le stedu be `live.nim`
        check live.is_tied  # `ChangeNif` pe `live.nim`


  test "Mark after a period reads by the word before it, in a part that starts at the mark":
    # `D3` pe `#1427`
    #   .i pa pagbu be le selci'a be'o poi se tcidu cu cfari bu'u le sinxa
    #   .i ku'i le sinxa cu fanmo ki'u lo nu lo valsi po'o cu lidne le sinxa
    for text in ["su.\" mi", "mi su.\" .i do", "xyz.\".", "si..\" mi", "su.) mi"]:
      checkpoint text
      let live = text.readLive(toSeq(1 ..< text.len), is_growing = true)
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
      check live.is_held  # le stedu be `live.nim`
      check live.is_grown  # le stedu be `live.nim`
      check live.is_tied  # `ChangeNif` pe `live.nim`
    # le re boi denpa bu cu zvati re spisa
    let text = "su..\" mi "
    check text.readLive([3]).nif == readTextParts(text).reading.toNifParts
      # le flalu pe le stedu be `live.nim`


  test "Bytes read grow with length of text, word by word":
    let
      text = textCost(SENTENCES_COST)
      twice = text & " .i " & text
      once = text.readLive(text.cutsWords)
      both = twice.readLive(twice.cutsWords)
    check once.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
    # le flalu pe lo jdima
    check float(once.count_read) <= COST_MOST * float(text.len)  # le stedu be `live.nim`
    # le jdima cu zenba ta'i lo ni le selci'a cu clani
    #   .i le jdima na zenba ta'i lo pilji be le ni clani bei le ni clani
    check float(both.count_read) <= COST_TWICE_MOST * float(once.count_read)  # `live.nim`


  test "Worked examples give change of each piece, then of end, byte for byte":
    for (pieces, changes) in EXAMPLES_LIVE:
      let text = pieces.join
      checkpoint text
      var cuts: seq[int]
      for k in 0 ..< pieces.high: cuts.add (if k == 0: 0 else: cuts[^1]) + pieces[k].len
      let live = text.readLive(cuts)
      # lo sinxa be lo stuzi .e le rebla .e lo nu galfi lo pu valsi
      check live.changes == changes  # le stedu be `live.nim`
      check live.nif == readTextParts(text).reading.toNifParts  # le flalu pe le stedu be `live.nim`
