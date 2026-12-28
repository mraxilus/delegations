## cipra lo du'u lo nu jmina lo pagbu to `merge.nim` toi cu mapti lo nu tcidu le mulno se ciska to
##     `D1 b` pe `#859` toi
##   .i ba bo `Architect` jdice bu'u `#859` lo du'u lo nu jmina cu jmina ro porsi be lo pagbu poi
##       sruri lo srera
##   .i lo selci'a be fi `NIF` be'o pe lo pagbu be lo selci'a ge'u zi'e poi `toNifParts` ciska ke'a
##       se jmina fo lo seldu'a be lo nu tcidu le mulselci'a
##   .i lo nu jmina cu to'e curmi no srera
##
## ni'o ro flalu cu jdice ja'i lo seldu'a be lo nu tcidu le mulselci'a
##   .i va'o lo nu lo nu tcidu le mulselci'a cu tcidu lo selci'a kei le selci'a cu se jmina fo lo
##       selci'a be fi `NIF` be'o poi `readText` ciska ke'a
##   .i ro lerfu cu mintu
##   .i `is_whole` jetnu
##
## ni'o lo selci'a poi no pagbu be ke'a cu vasru lo srejge cu se jmina fo le se tcidu poi sinxa ro
##     srera ca lo nu tcidu le mulno se ciska to `readTextMarked` toi
##   .i ro pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a selvi'u ta'i lo nu lo nu
##       jmina cu vimcu le pagbu
##   .i ro pagbu poi su'o velru'e cu to'e curmi ke'a zvati lo stuzi pe vo'a
##   .i lo srejge cu gapru lo pagbu poi na seljo'e
##
## ni'o lo selci'a poi su'o pagbu be ke'a cu vasru lo srejge cu ralte ro pagbu poi vasru lo srejge
##     ku'o gi'e na galfi le pagbu gi'e jmina ro porsi be lo pagbu poi zvati lo jbini be le pagbu
##     ku'o be'o fo le se tcidu poi sinxa ro srera ca lo nu tcidu lo selci'a pe le porsi po'o
##   .i di'u jetnu va'o lo nu le selci'a pe le porsi cu dunda le mi'uvla
##   .i lo valsi poi bancu lo krasi be le porsi cu se tcidu ta'i lo drata va'o lo nu le porsi cu se
##       tcidu po'o
##   .i mupli fa lo nu zo si .a zo sa .a zo zei .a zo bu galfi lo valsi poi lidne lo krasi be le
##       porsi
##   .i mupli fa lo nu lo nu sitna sepi'o zo lo'u .a zo la'o .a zo zoi cu bancu le krasi
##
## ni'o lo selci'a poi lo nu tcidu le mulselci'a cu to'e curmi ke'a ralte ro valsi pe lo pagbu pe
##     vo'a ta'i lo porsi
##   .i ro pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a selvi'u
##   .i se ki'u bo no porsi cu cirko lo pagbu poi lo flalu pe lo porsi cu na viska ke'a
##
## ni'o le flalu cu tcidu ro selci'a pe le selci'aste .e lo selci'a poi selzba fi lo valsi poi galfi
##     lo pu valsi to `texts_built.nim` toi
##   .i ki'u bo le selci'aste cu vasru so'u lo selci'a poi vasru le valsi
##   .i ro selci'a cu selka'a re roi
##   .i le selci'a cu pa roi selka'a ta'i lo nu tcidu le mulselci'a kei gi'e pa roi selka'a ta'i lo
##       mivyselci'a
##
## ni'o lo selci'a poi lo nu tcidu le mulselci'a cu to'e curmi ke'a zi'e poi vasru zo su zvati lo
##     mupli po'o
##   .i ki'u bo le se tcidu poi sinxa ro srera cu ralte lo selci'a poi lidne zo su
##   .i ku'i lo nu jmina cu vimcu le selci'a
##
## ni'o lo mivypau poi selka'a ba pa cfavla poi denpa cu ka'e frica lo pagbu pe lo nu tcidu le
##     mulselci'a
##   .i ca lo nu tcidu pa pagbu po'o kei le gerna cu sisti bu'u lo stuzi poi le famvla cu ka'e zvati
##       ke'a
##   .i se ki'u bo lo nu jmina cu ralte le pagbu ta'i lo pagbu poi vasru pa srejge
##   .i ja lo pagbu cu se jmina fo pa datydraseltcidu
##   .i le se tcidu na vasru le famvla
##
## ni'o le flalu cu tcidu lo mivypau ta'i lo nu lo mivyselci'a cu katna lo selci'a
##   .i ku'i le flalu na tcidu lo mivypau be lo selci'a poi lo mivypau be ke'a na mapti le flalu to
##       `EXAMPLES_LIVE` toi
##
## ni'o lo mupli cu jarco ro nu vimcu .e ro stuzi
##   .i lo mupli cu vasru lo'u ni'o ni'o le'u .e zo tu'e .e lo'u .ibo le'u .e lo cmavo be zoi gy.
##       COI .gy. be'o .e zo si .e zo su .e zo fa'o .e lo pagbu poi zvati lo stuzi pe vo'a ku'o .e
##       lo porsi poi sruri lo srejge ku'o .e lo pagbu poi lidne zo su poi romoi ku'o gi'e rinka lo
##       nu lo nu tcidu le mulselci'a cu to'e curmi le se ciska to `CLL 19.16` toi ku'o .e lo
##       mivypau poi frica
##   .i ro mupli cu jdice lo krasi be lo jgena poi vasru lo srera
##   .i le krasi cu du lo stuzi poi le gerna cu sisti bu'u ke'a ku'o ce'o lo javni ce'o lo namcu
##   .i ja le krasi cu du lo pagbu ce'o lo valsi pe le pagbu
##
## ni'o lo nu rapyzba cu cirko no da
##   .i lo tricu poi ro jgena pe lo selci'a be fi `NIF` cu rapyzba ke'a rapci'a le jgena
##   .i ro lerfu cu mintu
##   .i le sinxa cu se kancu ji'a to `toNif` pe lo tricu .e lo pezli toi
##   .i le flalu cu tcidu ro selci'a pe le selci'aste ge'u .e ro selci'a poi selzba ku'o .e lo
##       selci'a poi selfi'i
##   .i ro nu katna cu se kancu
##
## ni'o lo selci'a be fi `NIF` be'o poi na se tcidu gi'a vasru lo tarmi poi le ciska na ciska ke'a
##     se to'e curmi
##   .i lo nu jmina cu no roi renro lo srera

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, tables, unittest]

import ../../src/ricysoho/[grammar {.all.}, live, merge {.all.}, nif]
import ../../src/ricysoho/prose except `==`  # `nif.nim` cu dunda `==` pe lo temci
import ./[corpora, reader_nif, texts_built]
from std/unicode import validateUtf8
from ./reader_prose import errorsMessage


const  # lo stodi pe le cipra pe lo nu jmina
  SEED = 859  ## lo tsiju be lo selci'a poi selzba
  COUNT_BUILT = 1500
    ## lo klani be lo selci'a poi selzba fi lo valsi poi galfi lo pu valsi
    ##   .i ro le selci'a cu selka'a ta'i ro lo re tadji
  COUNT_READ_LEAST = 1800
    ## lo klani be lo selci'a pe le selci'aste zi'e poi lo nu tcidu le mulselci'a cu tcidu ke'a
    ##   .i le selci'aste cu vasru 1941 selci'a
    ##   .i ca lo nu le flalu cu se jmina kei le klani cu du li 1831
  COUNT_PARTED_LEAST = 100
    ## lo klani be lo selci'a pe le selci'aste zi'e poi lo nu tcidu le mulselci'a cu tcidu ke'a zi'e
    ##     poi selka'a fi su'o re jgena
    ##   .i ca lo nu le flalu cu se jmina kei le klani cu du li 133
  COUNT_MARKED_LEAST = 350
    ## lo klani be lo selci'a poi lo nu tcidu le mulselci'a cu to'e curmi ke'a
    ##   .i le selci'a cu pagbu le selci'aste gi'a selzba
    ##   .i ro nu katna cu se kancu
    ##   .i no pagbu be le selci'a cu vasru lo srejge
    ##   .i ca lo nu le flalu cu se jmina kei le klani cu du li 388
  COUNT_RUNS_LEAST = 900
    ## lo klani be lo porsi be lo pagbu be'o poi se jmina gi'e sruri lo srejge
    ##   .i le porsi cu pagbu lo selci'a pe le selci'aste ge'u .a lo selci'a poi selzba
    ##   .i ro nu katna cu se kancu
    ##   .i va'o lo nu le selci'a pe le porsi cu se tcidu po'o kei le selci'a cu dunda le mi'uvla
    ##   .i ca lo nu le flalu cu se jmina kei le klani cu du li 937
  RUNS_OUTSIDE_MOST = 0.1
    ## lo frinu pe lo porsi poi lo selci'a pe ke'a dunda lo datyvla va'o lo nu le selci'a cu se
    ##     tcidu po'o
    ##   .i le frinu cu mleca ja du le vi namcu
    ##   .i ca lo nu le flalu cu se jmina kei le frinu cu du li 0 pi 079
    ##   .i ro le porsi cu frica ki'u lo valsi poi bancu lo krasi be le porsi
  COUNT_BUILT_READ_LEAST = 200
    ## lo klani be lo selci'a poi selzba gi'e se tcidu ca lo nu tcidu le mulselci'a
    ##   .i ca lo nu le flalu cu se jmina kei le klani cu du li 263
  COUNT_BUILT_SU_LEAST = 30
    ## lo klani be lo selci'a poi selzba gi'e se tcidu ca lo nu tcidu le mulselci'a kei gi'e vasru
    ##     zo su poi fanmo lo selci'a poi lidne zo su
    ##   .i ca lo nu le flalu cu se jmina kei le klani cu du li 46
  MARKS_TRAILING = {' ', '\t', '\n', '.', ','}
    ## lo sinxa poi zvati lo jbini be lo valsi gi'e fanmo lo selci'a
    ##   .i `NIF` dunda no stuzi pe le sinxa
    ##   .i se ki'u bo lo nu jmina cu sisti pu le sinxa
  TEXTS_MERGED = [
    # re cmavo be zoi gy. NIhO .gy. cu krasi lo pamoi jufra girzu
    "ni'o ni'o mi klama .i do cadzu",  # `text-1<2>`
    # lo cmavo be zoi gy. NIhO .gy. cu punji lo ju'agri poi se lidne lo pamoi jufra girzu ku'o ne'i
    #     lo jgena
    "mi klama ni'o do cadzu .i ko",  # `paragraphs<4>`
    # lo selci'a ne'i lo selci'a
    "tu'e mi klama .i do cadzu tu'u .i ko",  # `statement-3<14>`
    "mi klama .ibo do cadzu",  # lo'u .ibo le'u jorne lo jufra ne'i pa pagbu
    # lo cmavo be zoi gy. COI .gy. cu krasi le selci'a
    "coi do .i mi klama",  # .i le cmavo cu lidne lo pamoi pagbu
    "lu mi klama .i do cadzu li'u .i ko",  # zo li'u fanmo lo selci'a poi se sitna
    # lo mivyselci'a poi selka'a ba zo lu na mapti le javni pe le so'i nu tcidu
    "lu mi klama .i do cadzu",  # .i se ki'u bo le gerna cu tcidu ro genvla ca pa nu tcidu
    # lo nu vimcu cu klama ne'i lo pagbu poi lidne le nu vimcu
    "mi klama .i do cadzu si si si ko",  # `CLL 19.13`
    "le su mi klama",  # lo srera pe le gerna poi lidne zo su selvi'u
    # lo selma'o cu se tcidu ba lo nu zo su vimcu
    "xu'au su mi klama",  # .i se ki'u bo lo cmavo poi no liste cu dunda lo selma'o ke'a selvi'u
    # zo zei se tcidu ba lo nu zo su vimcu
    #   .i se ki'u bo lo srera pe zo zei selvi'u
    "zei su mi klama",  # `CLL 19.16`
    # lo cmavo be zoi gy. BAhE .gy. cu se tcidu ba lo nu zo su vimcu
    #   .i se ki'u bo lo srera pe le cmavo cu selvi'u
    "ba'e su mi klama",  # `CLL 19.16`
    # zo bu se tcidu ba lo nu zo su vimcu
    #   .i se ki'u bo lo srera pe zo bu selvi'u
    "bu su mi klama",  # `CLL 19.16`
    # lo nu vimcu cu vimcu zo le'u poi fanmo zo lo'u
    "lo'u mi le'u si su ko",  # .i zo su vimcu zo lo'u
    # lo cmavo be zoi gy. BAhE .gy. cu lidne zo zoi
    "ba'e zoi gy. a'h .gy. ui su ko",  # .i se ki'u bo lo se sitna cu vomoi valsi
    "zoi gy. ab'h .gy. cu melbi",  # lo selci'a poi zo zoi sitna ke'a ralte `'` .e `h`
    # lo valsi poi lo jdini sinxa cu sinxa ke'a cu vasru no stuzi to `#1003` toi
    "mi ponse €5 .e $6 .i do ponse 86,000,704.75€", "mi ponse ci ¥5 .i 50¢ cu cmalu",
    # le pamoi valsi pe lo sinxa pe lo namcu cu vasru le stuzi pe le sinxa to `#1003` toi
    "li -5% .e li ½ cu namcu .i mi ponse ~5€", "li π .i li ∞ .i li +5 .i li −5",
    # lo sinxa poi pencu lo drata sinxa pe le namcu cu se tcidu to `D7 c` toi
    "li -∞ .i mi ponse -$5 .e $-5 .e €½",
  ]
    ## lo selci'a poi selfi'i gi'e se tcidu ca lo nu tcidu le mulselci'a
    ##   .i lo pagbu be ro le selci'a cu se jmina fo lo selci'a be fi `NIF` be'o pe le selci'a
    ##   .i ro le selci'a cu selka'a ta'i ro lo re tadji
  EXAMPLES_MERGED = [
    (
      text: "ti gerku si mlatu",  # zo si vimcu zo gerku to `CLL 19.13` toi
      nif: "(sentence 0 (sumti_6 80 (KOhA 0 2 \"ti\")) " &
        "(bridi_tail_3 50 (tanru_unit_2 130 (BRIVLA 12 17 \"mlatu\")) (tail_terms)))",
    ),
    (
      text: "mi su do .i ko",  # zo su fanmo lo selci'a poi lidne zo su to `CLL 19.13` toi
      nif: "(paragraph 0 (sumti_6 20 (KOhA 6 8 \"do\")) (I 10 11 \"i\") " &
        "(sumti_6 20 (KOhA 12 14 \"ko\")))",
    ),
    (
      text: "mi klama fa'o xu",  # zo fa'o fanmo le se ciska to `CLL 19.15` toi
      nif: "(sentence 0 (sumti_6 80 (KOhA 0 2 \"mi\")) " &
        "(bridi_tail_3 50 (tanru_unit_2 130 (BRIVLA 3 8 \"klama\")) (tail_terms)))",
    ),
    (
      # le porsi be lo valsi cu to'e curmi `x`
      text: "mi klama .i x .i ko sipna",  # .i `x` zvati lo ju'agri pe vo'a
      nif: "(paragraph 0 (sentence 11 (sumti_6 80 (KOhA 0 2 \"mi\")) " &
        "(bridi_tail_3 50 (tanru_unit_2 130 (BRIVLA 3 8 \"klama\")) (tail_terms))) " &
        "(I 10 11 \"i\") (rivbi Stream Shape 12 13 \"x\") (I 15 16 \"i\") " &
        "(sentence 11 (sumti_6 80 (KOhA 17 19 \"ko\")) " &
        "(bridi_tail_3 50 (tanru_unit_2 130 (BRIVLA 20 25 \"sipna\")) (tail_terms))))",
    ),
  ]
    ## lo selci'a poi selfi'i .e lo tricu poi lo pagbu be le selci'a cu se jmina fo ke'a
    ##   .i ro lerfu pe le tricu cu mintu lo seldu'a be lo nu tcidu le mulselci'a
  EXAMPLES_KEPT = [
    (text: "x su mi klama", count: 2, held: @[(0, "(rivbi Stream Shape 0 1 \"x\")")]),
      # le porsi be lo valsi cu tcidu le mulselci'a pu lo nu zo su vimcu
      #   .i se ki'u bo `x` stali bu'u lo krasi
    (text: "si su mi klama", count: 2, held: @[(0, "(rivbi Construct 0 2 \"si\")")]),
      # zo si poi vimcu no da se tcidu pu lo nu zo su vimcu to `CLL 19.13` toi
    (text: "lo'u su ko", count: 2, held: @[(0, "(rivbi Quotation 0 4 \"lohu\")")]),
      # zo lo'u poi no zo le'u fanmo ke'a sitna zo su to `CLL 19.9` toi
    (text: "mi su si do", count: 1, held: @[(0, "(text (rivbi Construct 6 8 \"si\") (sumti_6 ")]),
      # zo si poi vimcu no da gi'e se lidne zo su poi romoi cu zvati le porsi gi'e lidne lo pamoi
      #     pagbu poi se tcidu
    (text: "mi klama .i le", count: 2, held: @[(1, "(srera 14 12 sumti_6 (nitcu sumti_tail ")]),
      # zo le denpa lo sumti ba lo fanmo be le selci'a
      #   .i se ki'u bo lo pagbu pe zo le stali
    (text: "mi klama .i do cadzu .i le .i ko sipna .i mi klama", count: 3,
      held: @[(1, "(srera 28 24 sumti_6 (nitcu sumti_tail ")]),
      # lo porsi poi zvati ro lo re mlana be lo pagbu poi vasru zo le cu se jmina
    (text: "cadzu ni'o", count: 1, held: @[(0, "(srera 10 6 paragraphs (nitcu paragraphs ")]),
      # ro pagbu cu se tcidu ta'i lo nu sepli
      #   .i lo srejge cu gapru ro le re pagbu ta'i lo nu lo nu tcidu le mulselci'a cu sinxa le
      #       srera
    (text: "ui cadzu ni'o do si", count: 1,
      held: @[(0, "(srera 19 9 paragraphs (nitcu paragraphs ")]),
      # le gerna cu sisti ba lo valsi poi lo nu vimcu cu vimcu ke'a bu'u lo fanmo be le selci'a ku'o
      #     ta'i lo nu lo nu tcidu le mulselci'a cu sinxa le nu sisti
    (text: "cadzu ni'o fa'o xu", count: 1,
      held: @[(0, "(srera 11 6 paragraphs (nitcu paragraphs ")]),
      # le gerna cu sisti bu'u lo stuzi poi zo fa'o fanmo le selci'a bu'u ke'a ku'o ta'i lo nu lo nu
      #     tcidu le mulselci'a cu sinxa le nu sisti to `CLL 19.15` toi
  ]
    ## lo selci'a poi selfi'i gi'e se to'e curmi lo nu tcidu le mulselci'a
    ##   .i ro le selci'a cu kansa lo klani be lo jgena poi lo nu jmina cu dunda ke'a be'o .e ro
    ##       jgena poi vasru lo srejge .a lo pagbu poi se to'e curmi
    ##   .i ro le jgena cu kansa lo namcu pe vo'a .e lo krasi be vo'a
  EXAMPLES_LIVE = [
    (
      text: ".i lu le'u si gy li'u bu broda do le to .i broda", is_read: true, count: 2,
      held: @[
        (0, "(text_1 0 (I 1 2 \"i\") (sumti_6 4 (LU 3 5 \"lu\") (srera 41 37 text (nitcu free "),
      ],
    ),  # lo pagbu poi se lidne zo to sisti bu'u lo bigystu be zo toi
    (
      text: "lu gy li'u zarci lo lu .i cadzu je bu", is_read: true, count: 2,
      held: @[(0, "(srera 24 20 sumti_tail (nitcu sumti_tail_1 text ")],
    ),  # lo pagbu poi se lidne lo remoi be zo lu cu sisti bu'u lo bigystu be zo li'u
    (
      text: "mi lu ku .i xyz klama", is_read: false, count: 2,
      held: @[
        (0, "(terms 0 (sumti_6 81 (KOhA 0 2 \"mi\")) (sumti_6 81 (LU 3 5 \"lu\") (srera 6 6 text "),
        (1, "(srera 12 12 text_1 (nitcu "),
      ],
    ),  # lo jufra poi se lidne zo lu cu drata pagbu
  ]
    ## lo selci'a poi selzba
    ##   .i lo mivypau be le selci'a cu na mapti lo flalu
    ##   .i ku'i lo pagbu be le selci'a ta'i lo nu tcidu le mulselci'a cu mapti le flalu
    ##   .i le ci selci'a cu pagbu lo 30000 selci'a poi selzba sepi'o lo tsiju pe le cipra gi'e
    ##       selka'a ta'i ro lo re tadji
    ##   .i lo namcu pe le ci selci'a cu du li 10259 .e li 25354 .e li 276
    ##
    ## ni'o ro mupli cu vasru lo du'u xu kau lo nu tcidu le mulselci'a cu curmi le selci'a pe le
    ##     mupli kei .e lo jgena poi lo nu jmina lo mivypau cu dunda ke'a ta'i le tarmi pe
    ##     `EXAMPLES_KEPT`
  MODULES_MALFORMED = [
    ("", "lo minde poi `nif.nim` cu ciska ke'a cu na krasi le selci'a be fi `NIF`", -1),
      # no minde
    (HEADER & "(sentence 0", "ku'o cu cpedu `)` poi fanmo le jgena", -1),
      # lo jgena poi no roi selfa'o
    (HEADER & "(FOO 0 2 \"mi\")\n", "le cmene po'u `FOO` cu cmene no klesi be lo genvla", 0),
      # lo klesi poi cmene no selma'o
    (HEADER & "(sumti_6 1 (KOhA 0 2 \"mi\"))\n", "cu nitcu re fanmo be pa porsi", 0),
      # no porsi pe `CLL 21.1`
    (HEADER & "(sumti_6 80 97 (KOhA 0 2 \"mi\"))\n",
      "cu nitcu su'e pa mulna'u po'u lo namcu pe le javni", 0),
      # lo namcu pe lo javni poi fanmo lo porsi
      #   .i lo cmene be le javni cu jarco le namcu to lo seljdi pe `#859` pe `comment 6805527878`
      #       toi
    (HEADER & "(sumti_6 97 (KOhA 0 2 \"mi\"))\n", "cu nitcu re fanmo be pa porsi", 0),
      # lo jgena poi pagbu no porsi ta'i lo nu `NIF` pu ciska ke'a
      #   .i le jgena cu ka'e se tcidu ta'i no datytricu
    (HEADER & "(sumti_9 (KOhA 0 2 \"mi\"))\n", "`sumti_9` cu nitcu lo cmene be pa javni", 0),
      # lo cmene be no javni
    (HEADER & "(KOhA 0 \"mi\")\n", "cu nitcu lo re mulna'u .e lo lerpoi vu'o pe ro valsi", 0),
      # lo valsi poi ponse no famstu
    (HEADER & "(KOhA \"x\" 0 \"mi\")\n",
      "cu nitcu lo re mulna'u .e lo lerpoi vu'o pe ro valsi", 0),
      # lo valsi poi lo lerpoi cu krasi ke'a
    (HEADER & "(KOhA 1 2 3 4 \"mi\")\n",
      "cu nitcu lo re mulna'u .e lo lerpoi vu'o pe ro valsi", 0),
      # lo valsi poi vo mulna'u cu lidne ke'a
    (HEADER & "(KOhA 0 2 \"mi\" FA)\n",
      "cu nitcu lo re mulna'u .e lo lerpoi vu'o pe ro valsi", 0),
      # lo cmene poi se lidne lo valsi
    (HEADER & "(KOhA 0 2 \"mi\" 3)\n",
      "cu nitcu lo re mulna'u .e lo lerpoi vu'o pe ro valsi", 0),
      # lo mulna'u poi no valsi cu se lidne ke'a
    (HEADER & "(KOhA 0 2 \"mi\" 3 (slaka 0 2 \"mi\" 0 1) 5 \"do\")\n",
      "cu nitcu lo re mulna'u .e lo lerpoi vu'o pe ro valsi", 0),
      # lo pezli poi se lidne pa mulna'u
    (HEADER & "(KOhA (rivbi Erasure 3 5 \"si\") 0 2 \"mi\")\n",
      "cu nitcu lo re mulna'u .e lo lerpoi vu'o pe ro valsi", 0),
      # lo genvla poi vasru lo pagbu poi lo nu vimcu cu vimcu ke'a
    (HEADER & "(srera 0 sumti_6)\n", "cu nitcu lo stuzi poi le gerna cu sisti bu'u ke'a", 0),
      # lo srejge pe no `nitcu`
    (HEADER & "(srera 0 0 sumti_6 97 (nitcu BRIVLA))\n",
      "cu nitcu lo stuzi poi le gerna cu sisti bu'u ke'a", 0),
      # lo namcu pe lo javni poi le gerna cu sisti ne'i ke'a
      #   .i lo cmene be le javni cu jarco le namcu to `#859` pe `comment 6806614095` toi
    (HEADER & "(srera 0 0 sumti_9 (nitcu BRIVLA))\n", "`srera` cu nitcu lo cmene be pa javni", 0),
      # cmene no javni
    (HEADER & "(srera 0 sumti_6 (nitcu BRIVLA))\n",
      "cu nitcu lo stuzi poi le gerna cu sisti bu'u ke'a", 0),
      # lo srejge poi ponse pa stuzi po'o
    (HEADER & "(srera 0 0 sumti_6 (nitcu sumti_9 BRIVLA))\n",
      "`srera` cu nitcu lo cmene be pa javni", 0),
      # lo javni poi se denpa cu cmene no javni
    (HEADER & "(sumti_6 (KOhA 0 2 \"mi\") 5)\n",
      "pa jgena pe le selci'a be fi `NIF` cu nitcu lo tcita", 0),
      # lo jgena poi na se tcita
    (HEADER & "(sumti\\60x 1 (KOhA 0 2 \"mi\"))\n",
      "le jgena poi se tcita lo cmene poi le notci na ka'e sitna ke'a", 0),
      # lo tcita poi vasru lo lerfu po'u `backtick`
    (HEADER & "(a\\60b 0 2 \"mi\")\n", "le cmene po'u lo cmene poi le notci na ka'e sitna ke'a", 0),
      # lo klesi poi vasru lo lerfu po'u `backtick`
    (HEADER & "(sumti\\0A\\0Ax 1 (KOhA 0 2 \"mi\"))\n",
      "le jgena poi se tcita lo cmene poi le notci na ka'e sitna ke'a", 0),
      # lo tcita poi vasru re lerfu poi fanmo lo linji
    (HEADER & "(s\xFF (KOhA 0 2 \"mi\"))\n",
      "le jgena poi se tcita lo cmene poi le notci na ka'e sitna ke'a", 0),
      # lo tcita poi vasru pa me `byte` me'u poi zmadu li 173
    (HEADER & "(srera 0 0 sumti_6 (nitcu 5))\n", "le cmene po'u lo kunti cmene", 0),
      # lo genvla poi se cmene no da
    (
      HEADER & "(sumti_6 0 (LI 0 4 \"meho\") (number 310 (PA 5 7 \"vo\")))\n" &
        "(FOO 8 10 \"do\")\n",
      "le cmene po'u `FOO` cu cmene no klesi be lo genvla", 1,
    ),  # lo remoi jgena cu cmene no selma'o
  ]
    ## lo selci'a be fi `NIF` be'o poi lo nu jmina cu to'e curmi ke'a
    ##   .i ro le selci'a cu vasru no tarmi poi `nif.nim` ciska ke'a
    ##   .i ro le selci'a cu kansa lo pagbu be lo krinu be'o .e lo namcu pe lo jgena poi lo nu jmina
    ##       cu cusku ke'a
    ##   .i li 0 cu krasi lo nu kancu lo jgena poi se lidne lo minde
    ##   .i va'o lo nu lo nu jmina cu cusku no jgena kei le namcu cu du li ni'u 1
  WORDS_SHORT = ["mi", "su", "lu", "li'u", "toi", "cu"]
    ## lo valsi poi le flalu cu zbasu ro tordu selci'a ke'a
  SIZE_SHORT_MOST = 4  ## lo ni lo tordu selci'a cu clani
  COUNT_SHORT_MARKED_LEAST = 1_000  ## lo klani be lo tordu selci'a poi vasru lo srera
  TEXTS_ERASED = ["lo'u su ", "lo'u mi su ", "q su ", "mi klama q su ", "mi si si su "]
    ## lo selci'a poi ro pagbu be ke'a cu selvi'u gi'a se to'e curmi ca lo nu zo su cu romoi
    ##   .i va'o la'e di'u pa pagbu poi no genvla cu vasru ke'a cu du le mulno tricu
  COUNT_TYPED = 150  ## lo klani be lo selci'a poi selzba gi'e se benji ta'i lo nu sepli ro valsi
  TEXT_STRAY = "mi .i do klama"
    ## lo selci'a pe lo re pagbu poi `PARTS_STRAY` cu dunda lo tarmi be ke'a
  PARTS_STRAY = [
    @[
      "(sumti_6 0 (KOhA 0 2 \"mi\"))",  # lo tarmi poi `nif.nim` ciska ke'a
      "(KOhA 0 2 \"mi\")",  # lo valsi
      "(sumti_6 20 (KOhA 0 2 \"mi\"))",  # lo porsi poi na selkra `text<0>`
      "(text (KOhA 0 2 \"mi\"))",  # `text<0>` poi na vasru `text-1<2>`
      "(text (sumti_6 10 (KOhA 0 2 \"mi\")))",
      "(text)\n(KOhA 0 2 \"mi\")",  # `text<0>` poi vasru no da
      "(paragraphs 0 (KOhA 0 2 \"mi\"))",  # `paragraphs<4>` poi vasru lo valsi
      "(paragraphs 0 (sentence (KOhA 0 2 \"mi\")))",  # `paragraphs<4>` poi vasru lo drata javni
    ],
    @[
      "(text_1 0 (I 4 5 \"i\") (sentence 4 (sumti_6 80 (KOhA 6 8 \"do\")) (bridi_tail_3 50 " &
        "(tanru_unit_2 130 (BRIVLA 9 14 \"klama\")) (tail_terms))))",  # le tarmi
      "(I 4 5 \"i\")\n(KOhA 6 8 \"do\")\n(BRIVLA 9 14 \"klama\")",
      "(text_1 (I 4 5 \"i\") (KOhA 6 8 \"do\") (BRIVLA 9 14 \"klama\"))",
      "(text_1 0 (sentence (I 4 5 \"i\") (KOhA 6 8 \"do\") (BRIVLA 9 14 \"klama\")))",
        # le pamoi panzi na valsi
      "(text_1 0 (paragraphs (I 4 5 \"i\") (KOhA 6 8 \"do\") (BRIVLA 9 14 \"klama\")))",
      "(paragraphs 0 (sentence (I 4 5 \"i\") (KOhA 6 8 \"do\") (BRIVLA 9 14 \"klama\")))",
      "(paragraph 0 (I 4 5 \"i\") (KOhA 6 8 \"do\") (BRIVLA 9 14 \"klama\"))",
        # `text-1<2>` poi vasru `paragraphs<4>` po'o
    ],
  ]
    ## lo tarmi be pa pagbu be'o poi le pamoi be ke'a cu tarmi le pagbu poi `nif.nim` ciska ke'a
    ##   .i ro drata cu vasru le mintu valsi gi'e tarmi no pagbu



func isHoldingError(node: TreeNif): bool =
  ## jdice lo du'u lo jgena pe `NIF` vasru pa srejge
  ##   .i lo ni le srejge cu dizlo cu na vajni
  if node.kind != KindNif.Compound: return false
  if node.text == TAG_ERROR: return true
  for k in 0 ..< node.children.len:
    if node.children[k].isHoldingError: return true


func isDropped(node: TreeNif): bool =
  ## jdice lo du'u le jgena cu du lo pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a
  ##   .i le pagbu cu se tcita `Erasure` .a `FAhO`
  ##   .i ja le pagbu cu vasru lo valsi poi se lidne zo fa'o
  node.kind == KindNif.Compound and node.text == TAG_UNREAD and node.children.len > 1 and (
    node.children[0].text in ["Erasure", "FAhO"] or
    (node.children[0].text == "Stream" and node.children[1].text == "FAhO")
  )


func stripped(node: TreeNif): TreeNif =
  ## dunda lo fukpi be le jgena
  ##   .i ro pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a selvi'u
  ##   .i lo ni le pagbu cu dizlo cu na vajni
  result = TreeNif(kind: node.kind, text: node.text, number: node.number)
  for k in 0 ..< node.children.len:
    if not node.children[k].isDropped: result.children.add node.children[k].stripped


func written(node: TreeNif): string =
  ## dunda lo selci'a be fi `NIF` be'o pe lo tricu poi le jgena cu rapyzba ke'a
  ##   .i ro pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a selvi'u
  var terminals: seq[TerminalNif]
  @[node.stripped.toTree(terminals)].toNif(LeavesNif(terminals: terminals))


func marked(text: string): string =
  ## dunda le se tcidu poi sinxa ro srera ca lo nu tcidu le mulselci'a
  ##   .i ro pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a selvi'u ta'i lo nu lo nu
  ##       jmina cu vimcu le pagbu
  ##   .i ro sinxa poi fanmo le selci'a cu se vimcu ji'a
  ##   .i ki'u bo `NIF` dunda no stuzi pe le sinxa
  let reading = readTextMarked(text.strip(leading = false, chars = MARKS_TRAILING))
  reading.toNif.readModule.nested[2].written


func span(node: TreeNif, first, past: var int) =
  ## zengau `first ..< past` fi lo ka kuspe ro stuzi pe ro valsi poi le jgena cu vasru ke'a
  if node.kind != KindNif.Compound: return
  for k in 0 ..< node.children.len:
    template child: untyped = node.children[k]
      ## datcme le jgena
      ##   .i `let` zbasu lo fukpi be le jgena
    if child.kind == KindNif.Literal:
      first = min(first, node.children[k - 2].number)
      past = max(past, node.children[k - 1].number)
    else: child.span(first, past)


func words(nif: string): seq[TerminalNif] =
  ## dunda lo genvla pe ro jgena pe lo selci'a be fi `NIF` ta'i lo porsi
  let module = nif.readModule
  for k in module.roots[2..^1]: discard module.toTree(k, result)


func isLiveDiffering(text: string): bool =
  ## jdice lo du'u le selci'a cu du pa selci'a poi lo mivypau be ke'a na mapti le flalu to
  ##     `EXAMPLES_LIVE` toi
  for example in EXAMPLES_LIVE:
    if example.text == text: return true


func isHolding(nif: string, count: int, held: openArray[(int, string)]): bool =
  ## jdice lo du'u lo selci'a be fi `NIF` cu vasru lo jgena
  ##   .i lo klani be le jgena cu du `count`
  ##   .i jdice lo du'u ro jgena poi vasru lo srejge .a lo pagbu poi se to'e curmi cu zvati lo namcu
  ##       poi `held` dunda ke'a ku'o gi'e selkra lo seldu'a be `held`
  let lines = nif.splitLines[2 .. ^2]
  if lines.len != count: return false
  var indexes: seq[int]
  for k in 0 ..< lines.len:
    if "(srera " in lines[k] or "(rivbi " in lines[k]: indexes.add k
  if indexes.len != held.len: return false
  for m in 0 ..< held.len:
    if indexes[m] != held[m][0] or not lines[indexes[m]].startsWith(held[m][1]): return false
  true


func wordsKept(nif: string): seq[TerminalNif] =
  ## dunda lo genvla pe ro jgena pe lo selci'a be fi `NIF` ta'i lo porsi
  ##   .i ro pagbu poi lo nu tcidu le mulselci'a cu ralte no valsi pe ke'a selvi'u ta'i lo nu lo nu
  ##       jmina cu vimcu le pagbu
  let module = nif.readModule.nested
  for k in 2 ..< module.len:
    if not module[k].isDropped: discard module[k].stripped.toTree(result)


func isWrittenBack(nif: string): bool =
  ## jdice lo du'u lo tricu poi ro jgena pe lo selci'a be fi `NIF` cu rapyzba ke'a rapci'a le jgena
  ##   .i ro lerfu cu mintu
  let
    module = nif.readModule
    lines = nif.splitLines
  for k, root in module.roots[2..^1]:
    var terminals: seq[TerminalNif]
    let tree = module.toTree(root, terminals)
    if @[tree].toNif(LeavesNif(terminals: terminals)) != HEADER & lines[k+2] & "\n":
      return false
  true


func readTexts(): seq[
  tuple[text: string, is_corpus: bool, whole: ReadingText, parts, live: string]
] =
  ## tcidu ro selci'a pe le selci'aste
  ##   .i ba bo tcidu ro selci'a poi selzba
  ##   .i ro selci'a cu se tcidu pa roi mu'i lo flalu poi tcidu le selci'a
  ##
  ## ni'o le fancu cu dunda lo se tcidu pe lo nu tcidu le mulselci'a kei gi'e dunda lo selci'a be fi
  ##     `NIF` be'o pe lo pagbu be le selci'a ta'i ro lo re tadji
  ##   .i pa tadji cu du lo nu tcidu le mulselci'a
  ##   .i le drata cu du lo nu lo mivyselci'a cu katna le selci'a
  var
    rng = initRand(SEED)
    texts: seq[(string, bool)]
  for (key, text) in textsCorpora(): texts.add (text, true)
  for k in 0 ..< COUNT_BUILT: texts.add (rng.textBuilt, false)
  for k in 0 ..< COUNT_BUILT: texts.add (rng.textMarked, false)
  for (text, is_corpus) in texts:
    result.add (
      text, is_corpus, readText(text), readTextParts(text).reading.toNifParts,
      readTextParts(text, is_live = true).reading.toNifParts,
    )


func isRunAlone(text: string, module: seq[TreeNif], k: int, inside, outside: var int): bool =
  ## jdice lo du'u lo jgena poi `k` sinxa ke'a ne'i lo selci'a be fi `NIF` be'o poi lo nu jmina cu
  ##     dunda ke'a du le se tcidu poi sinxa ro srera ca lo nu tcidu lo selci'a pe le jgena po'o
  ##   .i di'u jetnu va'o lo nu le selci'a cu dunda le mi'uvla
  ##   .i ro stuzi poi lidne le jgena cu se basti lo kutle'u
  ##   .i le selci'a cu selka'a bu'u lo stuzi poi lo bavla'i jgena cu krasi bu'u ke'a
  ##
  ## ni'o va'o lo nu le selci'a cu dunda le mi'uvla kei le fancu cu kancu le jgena ne'i `inside`
  ##   .i va'o lo drata le fancu cu kancu le jgena ne'i `outside`
  var (first, past) = (high(int), -1)
  module[k].span(first, past)
  var cut = text.len
  if k + 1 < module.len:
    var (next, after) = (high(int), -1)
    module[k + 1].span(next, after)
    if after >= 0: cut = next
  var alone = text[0 ..< cut]
  for b in 0 ..< min(first, cut): alone[b] = ' '
  let
    theirs = alone.marked
    mine = module[k].written
  if theirs.words != mine.words:
    inc outside
    return true
  inc inside
  theirs == mine



suite "Internal: Merge of parts":
  let texts = readTexts()

  test "Text one pass reads merges to its NIF, byte for byte, over corpora and texts built":
    var count_read, count_parted, count_built, count_su = 0
    for k in 0 ..< texts.len:
      template item: untyped = texts[k]
        ## datcme le selci'a
        ##   .i `let` zbasu lo fukpi be le selci'a
      if not item.whole.is_read: continue
      checkpoint item.text
      for parts in [item.parts, item.live]:
        if parts != item.parts and item.text.isLiveDiffering: continue
        let merged = parts.mergeParts
        # pa tricu
        #   .i no srera
        check merged.is_merged and merged.is_whole  # lo krapinka pe `merge.nim`
        # lo nu jmina cu du lo nu tcidu le mulselci'a
        if merged.is_merged: check merged.nif == item.whole.toNif  # le krapinka
      if item.is_corpus:
        inc count_read
        if item.parts.splitLines.len > 4: inc count_parted  # lo minde .e lo jgena .e lo kutli'i
      else:
        inc count_built
        if "(rivbi SU " in item.parts: inc count_su
    # lo bandu cu ralte lo selci'a poi se tcidu
    check count_read >= COUNT_READ_LEAST  # `Article IX.3`
    # lo bandu cu ralte lo selci'a poi vasru su'o re jgena
    check count_parted >= COUNT_PARTED_LEAST  # `Article IX.3`
    # lo bandu cu ralte lo selci'a poi selzba gi'e se tcidu
    check count_built >= COUNT_BUILT_READ_LEAST  # `Article IX.3`
    # lo bandu cu ralte lo selci'a poi zo su katna ke'a
    check count_su >= COUNT_BUILT_SU_LEAST  # `Article IX.3`


  test "Text one pass refuses merges to marked reading of one pass, or of each run around error":
    var count_marked, inside, outside = 0
    for k in 0 ..< texts.len:
      template item: untyped = texts[k]
        ## datcme le selci'a
        ##   .i `let` zbasu lo fukpi be le selci'a
      if item.whole.is_read: continue
      checkpoint item.text
      for parts in [item.parts, item.live]:
        if parts != item.parts and item.text.isLiveDiffering: continue
        let merged = parts.mergeParts
        # lo srera cu stali
        check merged.is_merged and not merged.is_whole  # lo krapinka pe `merge.nim`
        # le krapinka
        #   .i lo selci'a poi vasru zo su zvati lo mupli po'o
        if not merged.is_merged or "(rivbi SU " in item.parts: continue
        # lo nu jmina cu ralte ro valsi
        check merged.nif.words == parts.wordsKept  # lo krapinka pe `merge.nim`
        let module = parts.readModule.nested
        # ro jgena poi lo nu jmina cu bilga lo nu dunda ke'a
        #   .i le jgena cu du lo pagbu poi vasru lo srejge ku'o .a lo porsi
        var shape: seq[string]
        for m in 2 ..< module.len:
          if module[m].isDropped: continue
          if module[m].isHoldingError: shape.add module[m].written
          elif shape.len == 0 or shape[^1].len > 0: shape.add ""
        if shape == @[""]:
          # lo pagbu cu zvati lo stuzi pe vo'a
          check merged.nif == item.text.marked  # lo krapinka pe `merge.nim`
          inc count_marked
          continue
        let nodes = merged.nif.readModule.nested
        # lo jgena pe ro porsi .e ro srera
        check nodes.len - 2 == shape.len  # lo krapinka pe `merge.nim`
        if nodes.len - 2 != shape.len: continue
        for m in 0 ..< shape.len:
          # lo srera cu stali
          if shape[m].len > 0: check nodes[m + 2].written == shape[m]  # le krapinka
          # lo porsi cu se tcidu po'o
          else: check item.text.isRunAlone(nodes, m + 2, inside, outside)  # le krapinka
    # lo bandu cu ralte lo selci'a poi se jmina gi'e ralte lo pagbu poi zvati lo stuzi pe vo'a
    check count_marked >= COUNT_MARKED_LEAST  # `Article IX.3`
    # lo bandu cu ralte lo porsi poi se jmina gi'e sruri lo srejge
    check inside >= COUNT_RUNS_LEAST  # `Article IX.3`
    # lo selku'e be le flalu
    check float(outside) <= RUNS_OUTSIDE_MOST * float(inside + outside)  # `Article IX.3`


  test "Constructed texts merge to NIF of one pass, cut both ways":
    for text in TEXTS_MERGED:
      checkpoint text
      let whole = readText(text)
      check whole.is_read
      if not whole.is_read: continue
      for is_live in [false, true]:
        let merged = readTextParts(text, is_live).reading.toNifParts.mergeParts
        check merged.is_merged and merged.is_whole
        if merged.is_merged: check merged.nif == whole.toNif  # lo krapinka pe `merge.nim`


  test "Worked examples merge to tree of one pass, byte for byte, unit in place":
    for (text, nif) in EXAMPLES_MERGED:
      checkpoint text
      let merged = readTextParts(text).reading.toNifParts.mergeParts
      check merged.is_merged
      # lo nu vimcu
      if merged.is_merged: check merged.nif == HEADER & nif & "\n"  # lo krapinka pe `merge.nim`


  test "Worked examples keep each error, merging each run around it":
    for (text, count, held) in EXAMPLES_KEPT:
      checkpoint text
      check not readText(text).is_read
      let merged = readTextParts(text).reading.toNifParts.mergeParts
      check merged.is_merged and not merged.is_whole
      # lo srera cu zvati lo stuzi pe vo'a
      if merged.is_merged: check merged.nif.isHolding(count, held)  # le krapinka


  test "Text that one pass marks merges to itself as one node, its error inside that node":
    var
      texts = @[""]
      count = 0
    for size in 1..SIZE_SHORT_MOST:
      var longer: seq[string]
      for text in texts:
        for word in WORDS_SHORT: longer.add text & word & " "
      texts = longer
      for text in texts:
        let nif = text.strip.readTextMarked.toNif
        if "(srera " notin nif: continue
        inc count
        checkpoint text
        let merged = nif.mergeParts
        check merged.is_merged and merged.nif == nif  # le jgena poi vasru lo srera cu stali
    check count >= COUNT_SHORT_MARKED_LEAST  # `Article IX.3`


  test "Live parts that differ from parts of text read whole merge to their own trees":
    for (text, is_read, count, held) in EXAMPLES_LIVE:
      checkpoint text
      let
        parts = readTextParts(text).reading.toNifParts
        live = readTextParts(text, is_live = true).reading.toNifParts
        whole = readText(text)
      check whole.is_read == is_read
      # lo mivypau cu se tcidu po'o bu'u lo stuzi poi lo famvla cu seltcu bu'u ke'a
      check live != parts  # le krapinka
      let merged = parts.mergeParts
      check merged.is_merged
      if not merged.is_merged: continue
      # lo nu katna
      if whole.is_read: check merged.nif == whole.toNif  # ta'i lo nu tcidu le mulselci'a
      else: check merged.nif == text.marked
      let differing = live.mergeParts
      check differing.is_merged and not differing.is_whole and differing.nif != merged.nif
      # lo nu katna pe le mivypau
      if differing.is_merged: check differing.nif.isHolding(count, held)  # le krapinka


  test "Text typed piece by piece merges after each piece, whatever the text erases or refuses":
    # le papri cu jmina le pagbu ba ro lerfu
    var
      rng = initRand(SEED)
      texts = @TEXTS_ERASED
    for k in 0 ..< COUNT_TYPED: texts.add rng.textMarked
    for text in texts:
      var
        reader = initReaderLive()
        start = 0
      for at in 0 ..< text.len:
        if text[at] != ' ' and at < text.high: continue
        discard reader.push(text[start..at])
        start = at + 1
        checkpoint text[0..at].escape
        check reader.toNif.mergeParts.is_merged  # le samtci cu no roi sisti


  test "Tree each node of module rebuilds writes it back, byte for byte, marks among them":
    for k in 0 ..< texts.len:
      template item: untyped = texts[k]
        ## datcme le selci'a
        ##   .i `let` zbasu lo fukpi be le selci'a
      checkpoint item.text
      # lo tricu poi selrapyzba cu rapci'a
      check item.parts.isWrittenBack  # lo krapinka pe `nif.nim`
      check item.live.isWrittenBack
      if item.whole.is_read: check item.whole.toNif.isWrittenBack
    var constructed = @TEXTS_MERGED
    for (text, count, held) in EXAMPLES_KEPT: constructed.add text
    for text in constructed:
      checkpoint text
      check readTextParts(text).reading.toNifParts.isWrittenBack  # lo krapinka pe `nif.nim`
      let whole = readText(text)
      if whole.is_read: check whole.toNif.isWrittenBack


  test "NIF that reads not, or holds shape writer gives not, is refused":
    for (module, reason, part) in MODULES_MALFORMED:
      checkpoint module
      let merged = module.mergeParts  # renro no srera
      # lo nu rapyzba cu to'e curmi le tarmi
      check not merged.is_merged  # lo krapinka pe `merge.nim`
      if merged.is_merged: continue
      check reason in merged.reason
      # lo jgena poi se to'e curmi
      check merged.part == (if part < 0: none(int) else: some(part))  # le krapinka
    var terminals: seq[TerminalNif]
    # lo srejge poi vasru no tarmi poi le ciska cu dunda ke'a
    expect ValueError:  # lo nu rapyzba cu to'e curmi
      discard readModule(HEADER & "(srera 0 sumti_6)\n").nested[2].toTree(terminals)


  test "Part whose outer nodes grammar gives not is read afresh from its words":
    # lo se tcidu cu ralte lo valsi po'o
    #   .i se ki'u bo ro tarmi cu dunda pa tricu
    let whole = readText(TEXT_STRAY).toNif
    for first in PARTS_STRAY[0]:
      for second in PARTS_STRAY[1]:
        let module = HEADER & first & "\n" & second & "\n"
        checkpoint module
        let merged = module.mergeParts
        check merged.is_merged
        if merged.is_merged: check merged.nif == whole
    for first in PARTS_STRAY[0]:  # pa pagbu po'o
      checkpoint first
      check mergeParts(HEADER & first & "\n").nif == readText("mi").toNif
    # `paragraphs<4>` cu vasru re `paragraph<10>` gi'e no roi cirko lo valsi
    let twice = HEADER &
      "(paragraphs 0 (paragraph (KOhA 0 2 \"mi\")) (paragraph (KOhA 3 5 \"do\")))\n" &
      "(text_1 0 (I 7 8 \"i\") (sumti_6 4 (KOhA 9 11 \"ta\")))\n"
    check twice.mergeParts.nif == readText("mi do .i ta").toNif


  test "Each refusal of merge reads as lojban, each span of code as name":
    for (module, reason, part) in MODULES_MALFORMED:
      checkpoint module
      let merged = module.mergeParts
      checkpoint merged.reason
      check not merged.is_merged  # lo nu jmina cu to'e curmi
      check merged.reason.errorsMessage.len == 0  # lo jboselci'a
      check merged.reason.validateUtf8 == -1  # lo selci'a pe `UTF-8`


  test "Small tables give each rule by its name, and each chain step by step from its ends":
    for name, number in LUT_NUMBER_BY_RULE:
      checkpoint name
      check name.numberRule == some(number)  # `CLL 21.1`
      check name.replace('-', '_').numberRule == some(number)  # le krapinka pe `nif.nim`
      check LUT_RULE_BY_NUMBER[number] == name  # `CLL 21.1`
      for other in [name & "0", name[0..^2], "x" & name[1..^1], name.toUpperAscii]:
        check other.numberRule.isSome == (other in LUT_NUMBER_BY_RULE)  # `CLL 21.1`
    check "".numberRule.isNone  # `Article IV.5`
    for ends, chain in LUT_CHAIN_BY_ENDS:
      checkpoint $ends
      var numbers = @[ends[0]]
      while numbers[^1] != ends[1] and numbers.len <= chain.len:
        numbers.add numberNext(numbers[^1], ends[1])
      check numbers == chain.mapIt(it.number)  # `CLL 21.1`
    # no drata remei cu ponse pa porsi
    for top in LUT_NUMBER_BY_RULE.values:
      for last in LUT_NUMBER_BY_RULE.values:
        check isChain(top, last) == ((top, last) in LUT_CHAIN_BY_ENDS)  # `CLL 21.1`
    for top in [-1, LUT_RULE_BY_NUMBER.len, int.high]: check not isChain(top, 97)  # `IV.5`


  test "Words of NIF compare in module that imports no module of speech":
    let word = default(WordNif)
    check compiles(word.leaves[0].time_start == word.leaves[0].time_start)
      # le krapinka pe `export` pe `nif.nim`
