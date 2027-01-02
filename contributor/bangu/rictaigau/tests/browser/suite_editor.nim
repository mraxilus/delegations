## cipra le papri pe lo nu ciska ne'i `Chromium` to `#1172` .e `editor.nim` toi
##   .i le papri cu pilno le samtci po'u `text_layers.nim` gi'e ponse le calku po'u
##       `pages/editor.html`
##   .i le ctuca be pa brivla cu jarco ro stuzi be ri .e le sumti poi zvati ke'a to `CLL 9.18` toi
##   .i ro linji poi pa sumti ke'a cu zvati pa stuzi cu ponse le cmene be le stuzi
##   .i ro se zukte cu ponse pa batke
##   .i le batke pe le bangu cu ciska ro cmene ta'i la lojban. gi'e na ganlo le ctuca

{.experimental: "strictFuncs".}

import std/[algorithm, asyncjs, jsffi, math, options, random, sequtils, strutils, tables]

from ricysoho/layers import Category, Group
from ricysoho/names import namePlace
from ricysoho/prose import RefusalText
from ricysoho/samples import TEXT_TALE
from ricysoho/tanru import Refusal
from ricysoho/terms import REASONS_UNIT, REASONS_WORD, stopped

from ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/articles_wikipedia/articles import
    PARAGRAPHS_WIKIPEDIA
import ../../src/browser/[editor, frames, settings, text_layers]
from ../../src/browser/lessons import LESSON_KIND
from ../../src/browser/text_layers {.all.} import countsShown, FIGURES_HELD, FIGURES_MOST,
  IS_DRAW_PENDING, IS_PIECE_PENDING, LENGTH_PIECES, MARK_MORE, MS_LOOKED_FRAME, noticed, TREES_MOST,
  WORDS_READIED, WORKER
import ./[page, report, samples, structure]


type  # lo cipra pe le selfi'i .e lo nu cenba pe le cipra be `Lookups`
  TestBook {.pure.} = enum
    ## lo cipra pe le selfi'i pe `Alice` poi fasnu ne'i le papri pe `MODE_BOOK`
    Works, Parts, Contained, Watched, Loads, Edit, Place, View, Index, Reread, IndexParagraphs
  EditIndex {.pure.} = enum
    ## lo klesi be pa nu cenba pe le cipra be `Lookups`
    Letter, Space, Split, Join
  KeyEdit = tuple[kind, text: string, frames: int]
    ## pa batke poi cenba le selci'a .e le klani be lo pixra poi bavla'i le batke
  PlaceIndex {.pure.} = enum
    ## le ju'agri poi pa nu cenba pe le cipra be `Lookups` cu zvati ke'a
    First, Middle, Last


func textApart(count: int, sentences: openArray[int]): string =
  ## zbasu lo ju'agri poi simxu lo ka frica
  ##   .i `count` cu klani lo ju'agri
  ##   .i `sentences` cu klani lo jufra pe ro ju'agri ta'i le porsi
  const (consonants, vowels) = ("bcdfgjklmnprstvxz", "aeiou")
  var k = 0
  for p in 0..<count:
    var lines: seq[string]
    for _ in 0..<sentences[p mod sentences.len]:
      lines.add "la ." & consonants[k mod 17] & vowels[k mod 5] & consonants[(k * 7 + 3) mod 17] &
          vowels[(k * 3 + 1) mod 5] & consonants[(k * 5 + 1) mod 17] &
          ". cu nelci lo nu lo cmalu mlatu cu kelci lo bolci ne'i lo barda purdi"
      inc k
    result.add lines.join(" .i ") & "\n\n"


const  # lo stodi pe le cipra pe le papri pe lo nu ciska
  MODE_REFUSED = "refused"
    ## lo tadji be lo papri poi lo javni pe lo selvau be ke'a cu to'e curmi ro gunka
  MODE_BOOK = "book"
    ## lo tadji be lo papri poi cipra le selfi'i pe `Alice` po'o to `bookTested` toi
  MODE_TEXT = "text"
    ## lo tadji be lo papri poi cipra le pamoi pagbu po'o to `textTested` toi
    ##   .i re papri pe re pagbu cu ka'e fasnu ca pa temci to `#2243` toi
  MODE_SCREEN = "screen"
    ## lo tadji be lo papri poi cipra le remoi pagbu po'o to `screenTested` toi
  TEXT_CLL = "la bastn. cu se klama mi"  ## le mupli pe `CLL 9.18`
  PLACES_KLAMA = [("destination", "la bastn"), ("goer", "mi"), ("origin", ""), ("route", ""),
      ("means", "")]
    ## le glico cmene .e le sumti pe ro stuzi be zo klama ne'i `TEXT_CLL`
    ##   .i le liste cu porsi ja'i le stuzi be lu se klama li'u to `D3 b` pe `#1186` toi
  LABELS_ENGLISH = ["k1 destination", "k2 goer"]
    ## le cmene be le re linji pe lo sumti ne'i `TEXT_CLL` ta'i lo glico
    ##   .i le namcu cu namcu le stuzi be lu se klama li'u to `D3 b` pe `#1186` toi
  LABELS_LOJBAN = ["k1 le se klama", "k2 le klama"]
    ## le cmene be le re linji pe lo sumti ne'i `TEXT_CLL` ta'i la lojban.
  LABEL_VOCATIVE = "k1 goer"  ## le cmene be le linji pe zo mi ne'i `TEXT_VOCATIVE`
  FILLED_DESTINATION = "fills k1 of se klama, k2 of klama, the destination"
    ## le selci'a pe le linji pe lu la bastn. li'u
  TEXT_TAG = "mi djica lo nu klama fi lo zarci .i mi klama"
    ## le selci'a cu vasru re jufra
    ##   .i lo cmavo be `FA` cu punji lu lo zarci li'u le cimoi stuzi to `CLL 9.3` toi
  TEXT_PROBLEM = "lo mlatu xyzzq cu cu klama"
    ## pa valsi poi to'e curmi .e le selci'a pe le cimoi pixra pe le pixra be le papri
    ##   .i le gerna cu sisti bu'u le remoi valsi po'u zo cu
  TEXT_SIGNED = "li 3 du li 12"  ## pa sinxa cu sinxa re valsi to `D3 a` pe `#1101` toi
  TEXT_CLEAN = "lo mlatu cu klama"  ## le selci'a ba lo nu le papri cu vimcu le srera
  COUNT_FAR = 119  ## lo ni lo ju'agri cu bavla'i le pamoi gi'e darno le se viska be le tricu
  TEXTS_DEEP = [
    (text: "mi djica lo " & "nu ".repeat(28) & "klama\n\nmi klama", word: "nu"),
    (text: "mi djica lo " & "nu ".repeat(26) & "klama lo zarci\n\nmi klama", word: "zarci"),
    (text: "mi cusku " & "lu ".repeat(30) & "coi\n\nmi klama", word: "lu"),
  ]
    ## lo re ju'agri .e le valsi poi se sinxa
    ##   .i du'e gensu'a cu vasru pa stuzi pe le pamoi po'o to `DEPTH_MOST` pe `grammar.nim` toi
    ##   .i le stuzi pe le remoi cu zvati ba le romoi valsi pe le pamoi ju'agri
    ##   .i le cimoi cu vasru du'e nu sitna poi no da fanmo
  TEXT_RELATIVE = "coi la .alis. .i lo melbi zdani poi mi viska ke'a cu barda .i mi djica " &
      "lo nu klama fi lo zarci kei ui .i ko'a pu dunda lo pa plise do"
    ## le selci'a pe le pamoi .e le remoi pixra pe le pixra be le papri
  TEXT_SENTENCES = "mi klama le zarci .i do cadzu"
    ## re jufra
    ##   .i pa selci'a poi basti re jufra cu rinka lo nu le papri cu pixra le mulno se ciska
  TEXT_NUMBER = "lo pa re plise .e lo ci pi mu plise .e lo ro plise cu xunre"
    ## vasru ci namcu poi lo valsi be ke'a cu jarco lo glico selci'a pe `cmavo.txt`
  TEXTS_HELD = ["mi klama fe le zarci fa do", "le gerku be le nanmu cu citka",
      "lo nanmu noi ke'a xunre cu klama", "mi viska lo du'u do klama", "mi nelci lo ka xunre",
      "mi gleki lo ni do klama", "mi klama se pi'o lo karce", "le gerku pe le zarci cu citka",
      "mi klama fi'o pilno fe'u lo karce", "le klama be le zarci bei le zdani cu citka"]
    ## lo selci'a poi lo linji be ke'a cu krasi pa cmavo be `FA` .a `BE` .a `NOI` .a `GOI` .a `NU`
    ##     .a `SE` .a `FIhO`
    ##   .i zo bei cu jmina pa sumti le linji be zo be
  TEXT_BAI = "mi zvati ne'i lo kumfa"  ## pa sumti poi pa tcita pe `BAI` cu lidne ke'a
  TEXT_STRUCTURE = "mi ganse lo nu do na se spaji .i mi jinvi lo du'u do pu djuno .i mi pu je " &
      "ca je ba prami lo pamoi sidbo .i mi ja'a klama .i do cadzu se pi'o lo karce .i lo romoi " &
      "cu xunre .i lo pa re moi cu barda .i ko'a pu dunda lo pa plise do .i mi sipna gi'o " &
      "citka .i mi blanu ju crino .i ko'e joi ko'i bajra"
    ## pa selci'a poi vasru lo gerna valsi .e lo jorne valsi .e lo namcu to `#1186` toi
    ##   .i ra vasru zo na .e zo ja'a .e zo je .e re cmavo be `NU` .e zo ko'a
    ##   .i ra vasru ji'a `se pi'o` .e `pamoi` .e `romoi` .e `pa re moi`
    ##   .i ra vasru ji'a zo gi'o .e zo ju .e zo joi
  TEXT_VOCATIVE = "coi la .alis. mi klama"
    ## pa sumti cu lidne zo coi to `CLL 6.64` toi
  TEXT_OPEN = "mi klama le"
    ## pa jufra poi na mulno to le cimoi pixra toi
    ##   .i zo le cu krasi pa sumti poi na mulno
  TEXT_PARAGRAPHS = TEXT_PROBLEM & "\n\nmi klama le zarci\n \n" & TEXT_OPEN
    ## ci ju'agri poi pa linji be lo kunti lerfu po'o cu fendi to `#1277D4` toi
    ##   .i le gerna cu sisti bu'u le pamoi ju'agri .e le romoi ju'agri
    ##   .i ku'i le remoi ju'agri cu mulno
  TEXTS_ALONE = [
    TEXT_PARAGRAPHS, TEXT_OPEN & "\n\ncoi", "coi\n\n" & TEXT_OPEN,
    TEXT_OPEN & "\n\ndo se klama li 3\n\n" & TEXT_OPEN, "mi cusku zo\n\ncoi",
  ]
    ## lo selci'a poi vasru lo ju'agri poi na mulno ku'o ne'i lo stuzi poi drata
    ##   .i re ju'agri pe pa selci'a cu mintu
    ##   .i pa ju'agri cu vasru zo se .e pa namcu
  COUNT_PARAGRAPHS_PARTS = 40
    ## lo klani be lo ju'agri pe le selci'a poi le gunka cu spuda ke'a ta'i lo pagbu to `#1430` toi
  COUNT_PARAGRAPHS_WAITING = 800
    ## lo klani be lo ju'agri pe pa selci'a poi le gunka cu tcidu ke'a ze'a lo nu le tricu be le
    ##     pamoi ju'agri cu se pixra
  PLACES_TAB = [(0.0, 0.0), (0.0, 1.0), (0.4, 0.5), (0.5, 0.2), (1.0, 1.0)]
    ## re frinu poi le cipra cu muvdu fi ke'a
    ##   .i le pamoi cu srana le ni ganra
    ##   .i le remoi cu srana le ni clani
  TOP_TREE_MOVED = 40.0  ## le ni muvdu le tricu ca lo nu le cipra cu catlu le pamoi ju'agri
  SLICES_NEAR_MOST = 6
    ## le traji klani be lo pagbu be pa clani linji be fi `NIF` be'o poi le skami cu ganra ke'a
  COUNT_STEPS_TAB = 12  ## lo klani be lo pagbu be le cipra be'o poi vasru lo cunso nu cenba
  COUNT_TREE_LEAST = 40
    ## le traji cmalu klani be lo dacti be le tricu poi le papri cu kancu ke'a to `IX.3` toi
  COUNT_PARAGRAPHS_FAR = 200
    ## lo klani be lo ju'agri pe pa selci'a poi zmadu le se viska to `#1457D1` toi
    ##   .i le ni clani be ro ju'agri kei cu zmadu le ni clani be le se viska
  COUNT_SENTENCES_LABELED = 10
    ## lo klani be lo jufra pe pa ju'agri poi ponse lo so'i cmene to `#1457D4 a` toi
    ##   .i le klani be lo cmene pe ri cu zmadu lo vomei be le klani pe pa jufra
    ##   .i le papri cu pixra ro jufra ca le pamoi nu pixra
    ##   .i ki'u bo pa jufra poi denpa cu jmina pa nu ganra
  WAIT_MOST = 6000
    ## lo klani be lo nu le cipra cu denpa pa se tcidu ta'i pa pixra
    ##   .i ri cmene pa nu sisti po'o gi'e merli no da to `IX.12` toi
  FRAMES_CURVE = 12  ## lo klani be lo pixra poi le cipra pe le liste be lo temci cu denpa ke'a
  KEYS_PROFILE = 5  ## lo klani be lo nu danre poi le cipra pe le liste be lo nu gunka cu rinka ke'a
  COUNT_KNOWN = 20_000
    ## lo klani be lo nu fukpi .a lo dacti poi le cipra cu zbasu ke'a sepi'o vo'a
    ##   .i ri mutce zmadu le klani be lo nu fukpi be fi le samtci be le cipra ca pa pixra
  FRAMES_LOADS = 120
    ## lo klani be lo pixra poi le cipra cu denpa ke'a ba lo nu muvdu le papri to `#1457D4 a` toi
    ##   .i ri zmadu le klani be lo pixra poi le papri cu pilno ke'a lo nu pixra ro pagbu poi jibni
  FRAMES_HELD = 2
    ## lo klani be lo pixra poi le cipra cu denpa ke'a pu lo nu merli ro darno girzu
  WAIT_BOOK = 36000
    ## lo klani be lo nu le cipra cu denpa le se tcidu be le selfi'i pe `Alice` ta'i pa pixra
    ##   .i ri cmene pa nu sisti po'o gi'e merli no da to `IX.12` toi
    ##   .i le gunka pu tcidu le selfi'i ze'a ji'i 110 snidu ca `651009652` de'i `2026-12-12`
    ##   .i ku'i ri tcidu ze'a 255 snidu ca `b53049ed3` de'i `2026-12-22` ne'i pa drata skami
  COUNT_STOPS_ALICE = 62
    ## lo klani be lo ju'agri pe `Alice` poi le gerna cu sisti bu'u ke'a to `#1382D6 b` toi
  WORDS_SPLIT_END = 10
    ## lo klani be lo valsi poi le cipra cu fendi le romoi ju'agri pe `Alice` pu ke'a
    ##   .i pa nu fendi le midju be le ju'agri pu rinka no srera pe `chunkSplit`
    ##   .i ku'i pa nu fendi bu'u ti pu rinka pa srera to `#1489` toi
  COUNT_PARAGRAPHS_SLICED = 40
    ## lo klani be lo ju'agri pe le selci'a poi le cipra cu kancu lo nu fukpi be ke'a
  SLICES_WHOLE_MOST = 0
    ## lo traji klani be lo nu pa nu tcidu cu fukpi le selci'a
    ##   .i ro nu fukpi cu se kancu va'o lo nu ke'a klani su'o lo mijyfi'u be le selci'a
  COUNT_BESIDE = 12  ## le klani be lo fukpi be `TEXT_RELATIVE` poi le korbi na vasru ro ke'a
  PLACES_REVEALED = [0.2, 0.34, 0.48, 0.62]
    ## le pagbu be le selci'a be'o poi pa valsi cu zvati ke'a gi'e klama lo se viska
  WORDS_ROWED = ["ui", "viska", "ui", "zdani"]
    ## ro valsi poi pa nu cuxna ke'a cu kalri ja ganlo pa ni gapru be pa pagbu be `TEXT_RELATIVE`
  COUNT_ABOVE = 60
    ## le klani be lo ju'agri poi so'i ri darno le se viska gi'e se ki'u bo ponse no pixra
  COUNT_RETURNED = 12
    ## le klani be lo ju'agri poi le papri cu ka'e muvdu fi le gapru .e le dizlo be le midju be ri
  WIDTH_PHONE = "390px"  ## le ni ganra be le korbi pe le fonxa to le mumoi pixra toi
  HEIGHT_FRAME = 734.0  ## le ni clani be le korbi pe le fonxa to le mumoi pixra toi
  HEIGHT_PHONE = $HEIGHT_FRAME & "px"
  HEIGHT_LOW = "320px"  ## le ni clani be pa tordu korbi
  SIZE_TOUCH = 44.0  ## le traji cmalu ni clani be pa batke poi pa degji cu pencu ke'a to `px` toi
  HEIGHT_TURNED = 390.0  ## le ni clani be le korbi pe pa fonxa poi se carna to `WIDTH_PHONE` toi
  HEIGHT_KEYED = 398.0  ## le ni clani be le pagbu be `HEIGHT_FRAME` poi pa jbobatke na gapru ke'a
  GAP_EDGE = 6.0  ## le ni pa valsi cu jibni le korbi be le se viska
  OFFSET_KEYED = 120.0  ## le ni le samtci cu muvdu `visualViewport` ne'i le papri
  HEIGHT_HEAD_APP = 70.0  ## le ni clani be le linji poi gapru le papri ne'i pa samtci pe pa fonxa
  TEXT_LAST = "ganse do .i ta xunre"  ## le romoi ju'agri poi zvati le fanmo be le papri
  TEXT_WIDE = "mi klama " & "le zarci .e ".repeat(60) & "le zdani"
    ## pa jufra poi zmadu ro korbi pe `WIDTHS_WINDOW` lo ka ganra
  TEXT_STOPPED = "lo mlatu cu cu klama"  ## pa jufra poi le gerna cu sisti bu'u le remoi zo cu
  TEXTS_QUOTED = [
      "mi cusku lu mi klama le zarci .i do citka le plise .i ko'a viska le mlatu .i mi djica " &
      "lo nu do cliva li'u .i mi gleki .i do badri",
      "coi do .i la .alis. cusku lu xu do djuno .i mi na djuno .i ko cusku lu mi klama .i do " &
      "stali li'u mi .i mi cusku ri li'u la .bab. .i mi cliva",
      "mi tavla do to mi jinvi lo du'u do jimpe .i do cinri toi lo bangu .i mi pensi tu'e lo " &
      "nu mi cliva .i lo nu do stali tu'u .i mi surla",
      "mi cusku lu mi klama le zarci .i do citka le plise .i mi djica lo nu do cliva li'u " &
      "klama mi gleki .i do badri"]
    ## lo ju'agri poi pa linji ne'i ke'a cu vasru so'o jufra
  EDITS_QUOTED = [(25, "klama", true), (17, ".e le mlatu", false), (4, "ui", true)]
    ## ci nu cenba le pamoi selci'a pe `TEXTS_QUOTED`
    ##   .i ro ri cu cusku le stuna'u be pa valsi .e lo se ciska .e lo du'u ri basti le valsi
    ##   .i le remoi cu rinka lo nu ro cmene ne'i le jufra poi bavla'i le se sitna cu denpa
  TEXT_STEADY = "mi klama le zarci .i do stali le zdani .i ko'a citka le plise " &
      "\n  .i mi tavla do " & "le zarci .e ".repeat(12) & "le zdani , .i la .alis. cu melbi .i " &
      "le verba cu kelci\n.i mi viska " & "le mlatu .e ".repeat(7) & "le gerku .i ri xagji" &
      "\n.i ko'a viska\n  le mlatu\n      le gerku"
    ## lo jufra poi pa linji cu vasru ke'a ku'o .e lo jufra poi so'o linji cu vasru ke'a
    ##   .i re jufra cu vasru pa linji fanmo .e lo kunti lerfu poi cfari le bavla'i linji
  WIDTHS_STEADY = ["1200px", "1000px", "820px", "700px", "560px", "430px", "390px", "520px",
      "760px", "1090px", "1200px"]
    ## lo ni ganra be le korbi be'o poi jdika gi'e ba bo zenba to `isSteady` toi
  TEXT_BARE = "mi klama le zarci\n" & " ".repeat(114) &
      "le zdani .e le gerku .e le mlatu .e le cipni"
  WIDTHS_BARE = ["760px", "1090px"]
    ## le ni ganra be le korbi be'o poi le kunti lerfu cu culno pa linji po'o ne'i le pamoi be ri
    ##   .i ca lo nu ri zenba kei su'o valsi cu muvdu fi le gapru linji .e nai ro valsi
  TEXT_WRAPPED = "mi klama " & "le zarci .e ".repeat(20) & "le zdani"
    ## pa jufra poi le klani be lo linji be ke'a cu srana le ni ganra be le korbi
  TEXT_APART = textApart(COUNT_ABOVE, [1])  ## lo ju'agri poi simxu lo ka frica
  TEXT_UNEVEN = textApart(COUNT_ABOVE, [1, 9, 1, 1, 22, 2, 1, 5])
    ## lo ju'agri poi simxu lo ka frica .e lo ka na mintu le ni clani
    ##   .i ki'u la'e di'u le papri cu na'e drani smadi le ni clani be ro ju'agri poi na pu se
    ##       pixra
  NAME_BROAD = "krinkytcaditcaditcaditcan"
    ## pa cmevla poi zmadu le stuzi pe le mlana ne'i pa fonxa lo ka ganra
  TEXT_BROAD = "mi klama la ." & NAME_BROAD & "."
  SENTENCE_WRAPPED = "mi klama" & " le zarci .e".repeat(8) & " le zdani"
    ## pa jufra poi cu'i zmadu pa linji ne'i `WIDTH_PHONE`
  TEXTS_INDENTED = [
      (SENTENCE_WRAPPED & " .i " & SENTENCE_WRAPPED & " .i do sipna", @[0, 2, 2]),
      (SENTENCE_WRAPPED & "\n  .i " & SENTENCE_WRAPPED & "\n .i do sipna", @[0, 2, 2]),
      ("ni'o " & SENTENCE_WRAPPED & "\n  .i do sipna ni'o mi sipna .i do sipna", @[0, 2, 0, 2]),
      ("mi sipna\n\n.i " & SENTENCE_WRAPPED & "\n\nni'o do sipna", @[0, 0, 0])]
    ## pa selci'a .e le stuzi be le pamoi linji be ro jufra be ri ta'i lo klani be lo kunti stuzi
  TEXT_UNSAID = "mi klama .i do bajra gi'e cadzu"
    ## re jufra poi le linji be lo bridi be ke'a cu mleca le mulno cmene be vo'a lo ka clani
  TEXT_UNSAID_TURNED = "ni'o lu mi klama .i do cadzu li'u se cusku mi"
    ## re jufra poi le linji be le bridi be ke'a cu carna fi le dizlo gi'e na ponse lo sferi pe le
    ##     fanmo
  NAMES_UNSAID = [(TEXT_UNSAID, cstring("760px"),
      "claim › come › ● ○ k2 destination ○ k3 origin ○ k4 route ○ k5 means"),
      (TEXT_UNSAID, cstring("200px"), "claim › come › ●○○○○"),
      (TEXT_UNSAID_TURNED, cstring("384px"), "claim › express › ●● ○ cu3 audience ○ cu4 medium"),
      (TEXT_UNSAID_TURNED, cstring("360px"), "claim › express › ●●○○")]
    ## pa selci'a .e le ni ganra be le korbi .e le cmene be lo bridi be ri to `#2311D3 a` toi
    ##   .i le cimoi cmene cu fanmo `8 px` pu le korbi
  TEXTS_BLOCK = [
      ("mi cusku lu mi klama .i do cadzu li'u .i mi gleki",
      @["mi cusku", "lu :↓", "mi klama ||", "i do cadzu ||", "li'u →→", "i mi gleki"]),
      ("mi cusku lu mi klama .i do cadzu li'u do .i mi gleki",
      @["mi cusku", "lu :↓", "mi klama ||", "i do cadzu ||", "li'u |→", "do →", "i mi gleki"]),
      ("lu do cusku lu mi klama ni'o do cadzu .i mi sipna li'u li'u se cusku mi",
      @["lu ↓↓", "do cusku ||", "lu ||:↓", "mi klama ||||", "ni'o do cadzu ||||",
      "i mi sipna ||||", "li'u ||→→", "li'u |→", "se cusku mi →"]),
      ("mi cusku lu mi klama li'u .i mi cusku lu do cadzu .i ko'a sipna",
      @["mi cusku lu mi klama li'u", "i mi cusku lu do cadzu", "i ko'a sipna"])]
    ## pa selci'a .e le valsi .e le linji poi jibni le zunle be ro pagbu be ri to `#2311D1` toi
    ##   .i `↓` cu sinxa pa linji poi cfari zo lu gi'e carna le dizlo
    ##   .i `:` cu sinxa pa linji poi cfari pu zo lu gi'e cfari lo sferi bu'u ri
    ##   .i `→` cu sinxa pa linji poi carna le pritu
    ##   .i `|` cu sinxa ro drata
    ##   .i le romoi cu vasru pa se sitna poi du pa jufra .e pa se sitna poi no zo li'u fanmo ke'a
  TEXT_TURNING = ("mi cusku lu mi klama le zarci .i do cadzu le bisli .i ko'a citka li'u" &
      " .i ko'e tavla do\n\n").repeat(40).strip
    ## lo clani se sitna poi zmadu le se viska be le korbi lo ka clani
  HEIGHT_TURNING = 1600.0
    ## le ni clani be le korbi poi su'o `COUNT_LOOKED_LEAST` se sitna pe `TEXT_TURNING` cu se viska
    ##     ne'i ke'a
  TEXT_BLOCK_TYPED = "mi cusku lu\n        mi klama\n          .i do cadzu\n        li'u"
    ## pa clani se sitna poi le prenu cu ciska so'i kunti stuzi le krasi be ro linji be ke'a
  TEXT_BROKEN = "mi klama\nle zarci\n  le zdani\n    le purdi .i do klama\nle zarci\n      le zdani"
    ## re jufra poi le prenu cu fendi ke'a lo linji
  NAME_ENDLESS = "ba" & "kla".repeat(30) & "ma"
    ## pa valsi poi zmadu le mulno linji ne'i pa fonxa lo ka ganra
  COUNT_LONG = 24  ## le klani be lo ju'agri poi so'i ri darno le se viska be le korbi
  TEXT_LONG = (".i lo gerku poi mi viska ke'a cu bajra" & " gi'e cmila".repeat(12) & "\n\n")
      .repeat(COUNT_LONG).strip
    ## lo jufra poi le klani be lo valsi be ke'a cu zmadu `WORDS_READIED`
  WAKES_LEAST = 2  ## le traji cmalu klani be lo pagbu poi zmadu `WORDS_READIED` gi'e se zgana
  TEXT_RESTING = textApart(6, [3]).strip
    ## lo ju'agri poi zmadu le se viska be le korbi lo ka clani gi'e jibni ri
    ##   .i ki'u la'e di'u le samtci cu pixra le romoi pagbu gi'e ka'e curmi lo nu ri surla
  NAME_RESTING = TEXT_RESTING.rsplit("la .", 1)[1].split('.')[0]
    ## pa cmevla poi zvati le romoi jufra pe `TEXT_RESTING` gi'e zvati no drata jufra
  COUNT_LOOKED_LEAST = 3  ## le traji cmalu klani be lo pagbu poi se viska pu lo nu cuxna
  STEPS_FRAMED_MOST = 4
    ## le traji klani be lo nu gunka poi cmima pa nu pixra ba lo nu cuxna to `framesWatched` toi
    ##   .i pa nu muvdu le papri .a pa girzu poi binxo lo ka jibni cu cpedu la'e di'u
    ##   .i ri temci su'e `1.2 ms` ne'i `headless Chromium` de'i `2027-01-02`
  ELEMENTS_WORD = 4
    ## le klani be ro dacti be pa valsi be'o .e ro dacti be le kunti stuzi poi bavla'i
    ##   .i ro dacti be lo linji cu na se kancu
  FRAMES_BETWEEN = 1
    ## le klani be lo pixra poi jbini re nu cenba
    ##   .i le papri cu cmene ro jufra poi stali ba za'u pixra to `unnamedTaken` toi
  FRAMES_LOOKED = 60
    ## le traji klani be lo pixra poi ro pagbu poi se viska cu cenba pu le fanmo be ke'a
    ##   .i pa pagbu cu cenba ca pa pixra
    ##   .i ji'a pa pagbu ka'e denpa pa drata pixra
  TEXT_LINE = "mi klama " & "le zarci .e ".repeat(6) & "le zdani"
    ## pa jufra poi klama le cnita be le mlana gi'e na se katna ne'i `WIDTH_HALF`
  TEXT_NAMED = "mi cusku lo se du'u do citka .i mi cuxna lo cukta gi'e cusku do"
    ## re jufra poi so'i valsi be ke'a cu cfari le lerfu po'u `cu`
    ##   .i le cmene be lo stuzi be zo cuxna cu clani ki'u la'e di'u mu'u `cux1`
  TEXT_SHORT = "mi klama le zarci .e le zdani"
    ## pa ju'agri poi pa linji be ke'a cu se katna bu'u le mlana po'o ne'i le korbi pe le fonxa
  MARGINS_MOST = 80.0  ## le traji ni ganra be le re kunti mlana be le se ciska be'o .e le grana
  HEIGHT_VIEW_LEAST = 200.0  ## le traji cmalu ni clani be le tanxe pe le tricu ne'a pa karda
  COUNT_WIDER = 3
    ## le klani be lo nu cuxna lo barda pagbu lo nu le se cuxna cu cfari le gapru be le korbi
  COUNT_STEPS_SIDE = 6  ## le klani be lo nu muvdu le papri ca lo nu le mlana cu kalri
  WIDTH_WIDE = "800px"  ## le ni ganra be le korbi ca lo nu le fonxa cu se carna
  WIDTH_HALF = "960px"  ## le ni ganra be le xadba be pa skami poi ganra li 1920
  WIDTH_BESIDE = "1200px"  ## le ni ganra be pa barda korbi
  STEPS_INDENT = [(WIDTH_PHONE, false, 7.0), (WIDTH_PHONE, true, 4.0),
      (WIDTH_BESIDE, false, 10.0)]
    ## le ni le korbi cu ganra .e lo du'u pa karda cu kalri .e le ni pa kunti stuzi pe le krasi be
    ##     pa linji cu ganra ta'i `px`
  PARTS_FAR_MOST = 2
    ## le traji klani be ro darno pagbu poi se pixra ba lo nu le prenu cu muvdu le papri le fanmo
    ##   .i no cmalu namcu cu cumki ki'u lo nu le papri cu smadi le ni clani be ro cnino pagbu
  WAIT_PLACED = 6  ## le traji klani be lo nu punji le linji pe le korbi pa stuzi
  WIDTHS_HEAD = ["320px", "344px", "360px", "380px", WIDTH_PHONE, "500px", WIDTH_WIDE, WIDTH_BESIDE]
    ## le ni ganra be ro korbi poi le linji poi gapru le se ciska cu mulno ne'i ke'a
    ##   .i ne'i `380 px` le linji cu jarco pa jbobatke .e ci namcu poi du `9999`
  COUNTS_HEAD = [(1, 0, 0), (12, 1, 0), (99, 12, 3), (999, 999, 999), (9999, 9999, 9999),
      (0, 0, 99), (0, 0, 1712)]
    ## le klani be lo srera .e lo jufra poi na mulno .e lo ju'agri poi denpa
    ##   .i `1712` cu zmadu le klani be lo ju'agri be `Alice` be'o po'u `811`
  WIDTHS_SCANT = ["320px", "344px", "360px", WIDTH_PHONE]
    ## le ni ganra be lo fonxa poi le linji ne'i ke'a cu banzu no namcu poi du `9999` va'o lo nu le
    ##     mlana cu kalri
  LETTERS_NARROWEST = 4
    ## le traji klani be lo lerfu be lo namcu be lo srera .e lo na mulno
    ##   .i ri srana pa fonxa poi ganra `320 px` va'o lo nu le mlana cu kalri
  HEIGHT_HEAD = 44.0  ## le ni clani be le linji poi gapru le se ciska
  PLACES_LINE = [("caret at end of page", WIDTH_BESIDE, 1.0, NaN, true),
      ("caret at end of page on phone", WIDTH_PHONE, 1.0, NaN, true),
      ("first word at end of page without caret", WIDTH_BESIDE, 1.0, NaN, false),
      ("first word under caret that header hides", WIDTH_BESIDE, 0.5, GAP_EDGE, true),
      ("first word over caret that foot cuts", WIDTH_BESIDE, 0.5, HEIGHT_FRAME - 2.0 * GAP_EDGE,
      true)]
    ## le linji poi bilga lo nu stali .e le ni ganra be le korbi .e le stuzi pe le papri .e le gapru
    ##     be le linji pe le korbi .e lo du'u le korbi cu zvati le se ciska
    ##   .i va'o lo nu le vomoi cu du `NaN` kei le linji pe le korbi cu se viska
  OPTIONS_LINE = [(Action.Bars, ""), (Action.Quotes, ""), (Action.Glosses, ""),
      (Action.Classes, ""), (Action.Names, ""), (Action.Speech, ""), (Action.Structure, ""),
      (Action.Lines, ""), (Action.Bars, "#set-bars"), (Action.Glosses, "#set-glosses"),
      (Action.Structure, "#set-structure")]
    ## ro se zukte poi cenba le ni clani be ro linji ku'o .e le batke be ri ne'i le liste
  WIDTHS_WINDOW = ["2400px", "1920px", "1300px", "800px", "390px"]
    ## ro ni ganra be lo korbi poi le se ciska cu mulno ke'a to `#1431` toi
  STARTS_LANGUAGE = [(kept: "jbo", asked: @[cstring("en-GB")], code: "jbo"),
      (kept: "", asked: @[cstring("fr"), "jbo", "en"], code: "jbo"),
      (kept: "en", asked: @[cstring("jbo")], code: "en"),
      (kept: "", asked: @[cstring("fr"), "de"], code: "en")]
    ## le bangu poi le samtci cu ralte ke'a .e ro bangu poi le samtci cu cpedu ke'a .e le bangu poi
    ##     le papri cu cfari ta'i ke'a
  WIDTH_WRAPPED = "320px"
    ## le ni ganra be le se ciska poi su'o pa linji pe `TEXT_RELATIVE` cu pagbu re linji ke'a
  WIDTH_LABEL_CUT = "340px"
    ## le ni ganra be le se ciska poi le fanmo be ke'a cu katna pa cmene pe `TEXT_RELATIVE`
  LABELS_APART_LEAST = 9.5
    ## jdice lo traji cmalu ni jbini be re cmene poi zvati pa pagbu be lo ni gapru to `px` toi
    ##   .i se ki'u bo le prenu na viska re cmene ta'i pa cmene po'o
    ##   .i `LABELS_APART` pe le papri cu du le namcu po'u li 10
    ##   .i lo nu merli cu facki ji'a le namcu po'u li 10
  WRAPPED_LEAST = 10
    ## jdice lo traji cmalu klani be lo linji poi pagbu re linji bu'u `WIDTH_WRAPPED`
    ##   .i `IX.3` cu cpedu ri
  DOTS_CUT = 3
    ## le klani be lo sferi poi pa fanmo poi se katna cu ponse ke'a va'o lo nu le pagbu cu ganra
    ##     banzu to `#1395` toi
    ##   .i le cipra cu cusku le namcu gi'e na tcidu `DOTS` pe `text_layers.nim`
  PITCH_DOTS = 5.0
    ## le ni jbini be re sferi to `px` toi
    ##   .i mintu `PITCH_DOT` pe `text_layers.nim`
  TEXT_CUTS = "coi la .alis. poi mi viska ke'a .i lo pendo be lo melbi zdani poi mi viska ke'a " &
      "cu klama"
    ## pa selci'a poi pa linji pe `dash` .e pa linji pe `half` cu pagbu re linji ke'a bu'u
    ##     `WIDTH_CUTS`
    ##   .i pa linji cu pagbu ci linji gi'e se katna re fanmo be pa pagbu be vo'a
  WIDTH_CUTS = "240px"  ## le ni ganra be le se ciska poi `TEXT_CUTS` cu katna ke'a
  PIECES_BOTH_LEAST = 3
    ## jdice lo traji cmalu klani be lo pagbu poi le linji be le se ciska cu katna re fanmo be ke'a
    ##     bu'u `WIDTH_CUTS`
    ##   .i lo nu merli cu facki li 5 de'i `2026-12-12`
  PIECES_HALF_LEAST = 2
    ## jdice lo traji cmalu klani be lo pagbu pe `half` poi le linji be le se ciska cu katna ke'a
    ##   .i lo nu merli cu facki li 3 de'i `2026-12-12`
  PIECES_DASHED_LEAST = 2
    ## jdice lo traji cmalu klani be lo pagbu pe `dash` .a `dot` poi le linji be le se ciska cu
    ##     katna ke'a
    ##   .i lo nu merli cu facki li 2 de'i `2026-12-12`
  TEXT_DIGIT = "mi viska li 5"
    ## pa sumti poi le romoi valsi be ke'a cu vasru pa lerfu po'o
    ##   .i le cipra cu katna le linji pu zo 5 gi'e cipra le sferi pe le cmalu pagbu
  TEXT_SE_TAG = "mi se klama fe do"
    ## pa sumti poi zo fe cu lidne ke'a gi'e zvati le pamoi stuzi be zo klama to `#1186` toi
    ##   .i zo fe cu punji zo do le remoi stuzi be lu se klama li'u
  TEXT_SE_SELTAU = "lo se klama zdani cu barda"
    ## pa tanru poi zo se cu galfi le seltau be ke'a to `D3 b` pe `#1186` toi
    ##   .i no sumti cu zvati pa stuzi be zo klama
  ROWS_SE_KLAMA = ["1 destination", "2 goer", "3 origin", "4 route", "5 means"]
    ## le namcu .e le glico cmene be ro stuzi be lu se klama li'u ta'i le porsi be ri
    ##   .i ro namcu cu ponse no lerfu ki'u lo nu le seltau na selbri to `#1303D12 b` toi
  TEXT_XE = "mi xe prami do"
    ## pa cmavo be `SE` cu galfi pa stuzi poi le liste be lo cmene cu na vasru ke'a
    ##   .i zo prami cu ponse re cmene po'o to `names.nim` toi
  NAMES_XE_PRAMI = ["", "beloved", "", "", "lover"]
    ## le glico cmene be ro stuzi be lu xe prami li'u ta'i le porsi be ri
  TEXT_CLL_8_82 = "le prenu poi zvati le kumfa poi ke'axire zbasu ke'a cu masno"
    ## le mupli pe `CLL 8.82` poi vasru ci bridi .e re se skicu
  NUMBERS_CLL_8_82 = ["m1", "zb1", "zb2", "zv2"]
    ## le namcu be ro sumti pe `TEXT_CLL_8_82` ta'i le lerfu be le selbri to `#1303D6 a` toi
  BOXES_CLL_8_82 = ["m1 of masno", "zv2 of zvati", "zb1 of zbasu", "zb2 of zbasu"]
    ## le cmene be le tanxe be ro sumti pe `TEXT_CLL_8_82` ne'i le tricu
  TEXT_REPEAT = "lo klama be lo zarci cu klama lo zdani"
    ## pa valsi cu ralju re selbri pe pa tricu to `#1303D7 a` toi
  NUMBERS_REPEAT = ["k2", "k′1", "k′2"]  ## le namcu be ro sumti pe `TEXT_REPEAT`
  TEXT_SELTAU_LETTERS = "lo barda bloti cu klama"
    ## pa seltau poi ralju no selbri cu ponse no lerfu ne'i le karda be vo'a to `#1303D12 b` toi
  TEXT_ABSTRACTION_LETTERS = "mi djuno lo du'u do klama"
    ## pa jufra poi zo du'u cu ponse lo stuzi gi'e na selbri ne'i ke'a to `#1303D9` toi
  NUMBERS_ABSTRACTION = ["d1", "d2", "k1"]  ## le namcu be ro sumti pe `TEXT_ABSTRACTION_LETTERS`
  TEXT_NU = "lo nu do nupre cu nandu"
    ## le valsi be pa selbri cu cfari fi zo nu poi ponse pa stuzi gi'e na selbri to `#1303D12 b` toi
  NUMBERS_NU = ["na1", "nu1"]  ## le namcu be ro sumti pe `TEXT_NU`
  TEXT_LUJVO = "lo jbobau cu banlanzu"
    ## pa lujvo poi le jvoste cu vasru ke'a .e pa lujvo poi le jvoste na vasru ke'a to `#1415` toi
  PARTS_CARD = [("banlanzu", ["bangu · language", "lanzu · family"], "language + family"),
      ("jbobau", ["lojbo · Lojbanic", "bangu · language"], "Lojban")]
    ## lo lujvo .e lo linji be ro pagbu ne'i le karda .e le glico valsi poi cnita le lujvo
    ##   .i le jvoste cu dunda le glico valsi be zo jbobau to `#1415D1 b` toi
  TEXT_NESTED = "mi djica fe lo nu do klama fi lo zarci"
    ## pa sumti poi pa tcita pe `FA` cu lidne ke'a cu zvati pa drata sumti poi pa tcita cu lidne
    ##     ke'a to `#1186` toi
    ##   .i re le tcita cu fanmo bu'u zo zarci
  TEXT_TWO_PLACES = "fa mi klama gi'e citka"
    ## pa sumti poi pa tcita pe `FA` cu lidne ke'a cu zvati re stuzi to `#1186` toi
  TEXT_FREE = "mi KLAma ui do"
    ## pa brivla poi lo barda lerfu .e zo ui cu kansa ke'a ne'i le se ciska
    ##   .i le selbri cu se cmene zo klama po'o
  TEXT_TWO_PLACES_CONVERTED = "fe do se klama gi'e citka"
    ## pa sumti poi zo fe cu lidne ke'a cu zvati le remoi stuzi be lu se klama li'u .e zo citka
  TANRU_GLOSSES = [("lo barda melbi zdani cu xunre", "barda", "big beautiful nest"),
      ("mi klama lo melbi ke barda zdani", "melbi", "beautiful big nest"),
      ("mi klama lo melbi ke barda zdani", "barda", "big nest"),
      ("mi blanu je xunre", "blanu", "blue and red"),
      ("lo se klama zdani cu barda", "zdani", "come nest"),
      ("lo pamoi sidbo cu xunre", "sidbo", "1st idea"),
      ("lo paremoi sidbo cu xunre", "sidbo", "12th idea"),
      ("lo romoi sidbo cu xunre", "sidbo", "idea"), ("lo pamei sidbo cu xunre", "sidbo", "idea"),
      ("lo barda melbi bo zdani cu xunre", "barda", "big beautiful nest"),
      ("mi blanu joi xunre", "blanu", "blue in a mass with red"),
      ("mi blanu jenai xunre", "blanu", "blue and not red"),
      ("mi blanu naje xunre", "blanu", "not blue and red"),
      ("mi barda blanu naje xunre", "barda", "big not blue and red"),
      ("mi ke barda melbi ke'e naje xunre", "xunre", "not big beautiful and red"),
      ("lo to'e melbi zdani cu xunre", "zdani", "opposite beautiful nest"),
      ("lo na'e melbi zdani cu xunre", "zdani", "contrary beautiful nest"),
      ("lo je'a melbi zdani cu xunre", "zdani", "beautiful nest"),
      ("lo melbi barzda cu xunre", "barzda", "beautiful out + nest"),
      ("lo melbi spageti cu xunre", "spageti", "beautiful spageti"),
      ("lo barda berpau cu xunre", "berpau", "big northern part of something"),
      ("lo barda banlanzu cu xunre", "barda", "big language + family")]
    ## pa selci'a .e pa valsi .e le cmene be le traji cmalu tanru poi vasru le valsi to `#1186` toi
    ##   .i ro gerna valsi mu'u zo ke .e zo se cu jmina no selci'a
    ##   .i pa jorne valsi cu jmina le romoi valsi be le selci'a be vo'a
    ##   .i pa namcu poi lidne zo moi cu jmina le fanmo be vo'a mu'u `1st`
    ##   .i pa namcu poi lidne pa drata cmavo be `MOI` cu jmina no selci'a
    ##   .i pa cmavo be `NAhE` cu jmina le romoi valsi be le selci'a be vo'a mu'u `opposite`
    ##   .i ku'i zo je'a cu jmina no selci'a ki'u lo nu ri na galfi le smuni
    ##   .i zo nai cu jmina `not`
    ##   .i zo na poi lidne pa jorne valsi cu jmina `not` pu le pagbu poi lidne zo na
    ##   .i le pagbu cu du le traji clani linji poi fanmo pu zo na mu'u lu ke barda melbi ke'e li'u
    ##   .i pa lujvo poi le liste na vasru ke'a cu jmina le selci'a be ro pagbu be vo'a
    ##       to `#1415D1 b` toi
    ##   .i pa drata brivla poi ponse no selci'a cu jmina vo'a
    ##   .i ro se vasru be lo kurfa pe pa selci'a cu se vimcu mu'u `(e.g. territory)`
  COPIES_GROWTH_MOST = 2.5
    ## jdice lo traji barda ni lo klani be lo nu fukpi cu zenba ca lo nu le selci'a cu re roi clani
    ##   .i lo pixra poi mapti `VII.10` cu zenba le klani re roi
    ##   .i lo pixra poi le nu fukpi cu se srera cu zenba le klani vo roi
  INDEXES_GROWTH_MOST = 2.5
    ## jdice lo traji barda ni lo klani be lo nu cipra pa stuna'u cu zenba ca lo nu le selci'a cu
    ##     re roi clani
    ##   .i lo pixra poi mapti `VII.10` cu zenba le klani re roi
    ##   .i lo pixra poi pa nu sisku cu tcidu ro linji ca ro linji cu zenba le klani vo roi
  LOADS_COPIES = 4
    ## le ni clani be le selci'a poi le cipra pe lo nu pixra pa pagbu cu pilno ke'a
    ##   .i le clani selci'a cu vasru pa selci'a poi cmalu ta'i le klani be 4 roi
  LOADS_SCREENS = 3
    ## le klani be lo se viska poi le cipra pe lo nu pixra pa pagbu cu muvdu le papri ke'a
    ##   .i ri zmadu le ni clani be pa pagbu
    ##   .i se ki'u bo pa nu muvdu cu pixra su'o pa pagbu
  PARAGRAPHS_FAR = 700
    ## le klani be lo cmalu ju'agri poi vasru 2800 valsi .e so'o girzu
  SENTENCES_NEAR = 300  ## le klani be lo jufra poi vasru 5 valsi gi'e te gunma so'o girzu
  VISITS_FAR = 2
    ## le klani be lo nu le se viska cu klama pa girzu gi'e cliva ri pu lo nu cenba ri
  SENTENCES_READ = [(60, 40), (40, 60)]
    ## le klani be lo jufra poi pu se tcidu .e le klani be lo jufra poi se jmina
  EDITS_LEVEL = 4  ## le klani be lo pamoi nu ciska poi na cenba le ni clani be le se ciska
  COPIES_PLACE_MOST = 20
    ## le traji klani be lo nu fukpi ca lo nu le papri cu karbi le stuzi be le se viska po'o
    ##   .i pa nu sisku lo pagbu cu fukpi ji'i 1 ki'o roi
  SYLLABLES_WIDE = 100  ## le klani be lo krefu pe pa valsi poi zmadu le se viska lo ka ganra
  HEIGHT_FIRST_MOST = 1.3  ## le traji parbi be le ni clani be le pamoi pagbu fi pa drata
  FRAMES_LATE = 4  ## le klani be lo pixra poi pa se spuda cu denpa ke'a
  FRAMES_LOADS_STILL = 3
    ## lo klani be lo pixra poi le papri cu pixra no pagbu ze'a ke'a pu lo nu le cipra cu kancu
  LOADS_INDEXES_GROWTH_MOST = 1.02
    ## jdice lo traji barda ni lo klani be lo nu cipra pa stuna'u ca pa nu pixra pa pagbu cu zenba
    ##     ca lo nu le selci'a cu vo roi clani
    ##   .i lo pixra poi tcidu lo pagbu poi jibni le se viska po'o cu cipra lo stuna'u poi mintu
    ##   .i ku'i pa nu sisku pa pagbu ne'i le liste cu cipra re drata stuna'u
    ##   .i lo pixra poi tcidu ro linji pe le selci'a cu zenba le klani to `#1489` toi
  TANRU_LEAST = 2
    ## jdice lo traji cmalu klani be lo tanru poi jarco le selci'a be lo pagbu be vo'a
    ##   .i le tanru cu zvati le selci'a pe le cipra be lo klesi .e lo stuzi
    ##   .i `IX.3` cu cpedu ri
  GLOSSED_LEAST = 5
    ## jdice lo traji cmalu klani be lo selbri be pa valsi poi jarco le pamoi selci'a be le valsi
    ##   .i le selbri cu zvati le selci'a pe le cipra be lo klesi .e lo stuzi
    ##   .i `IX.3` cu cpedu ri
  PLACES_LEAST = 30
    ## jdice lo traji cmalu klani be lo sumti poi jarco le cmene be le stuzi be vo'a
    ##   .i le sumti cu zvati le selci'a pe le cipra be lo klesi .e lo stuzi
    ##   .i `IX.3` cu cpedu ri
  TAGS_LEAST = 4
    ## jdice lo traji cmalu klani be lo tcita pe `FA` poi jarco le namcu be pa stuzi
    ##   .i `IX.3` cu cpedu ri
  HOLDERS_LEAST = 4
    ## jdice lo traji cmalu klani be lo linji poi vasru zo viska ne'i `TEXT_RELATIVE`
    ##   .i `IX.3` cu cpedu ri
  INSIDE_LEAST = 4
    ## jdice lo traji cmalu klani be lo linji poi zvati le linji be zo poi ne'i `TEXT_RELATIVE`
    ##   .i `IX.3` cu cpedu ri
  CUTS_LEAST = 1
    ## jdice lo traji cmalu klani be lo cmene poi se katna bu'u `WIDTH_WRAPPED`
    ##   .i `IX.3` cu cpedu ri
  TEXT_NEAR = "mi dunda ti do .i ko'a dunda ta ko'e .i do dunda ti mi .i mi klama le zarci le " &
      "zdani le dargu le karce"
    ## pa selci'a poi lo cmene be lo stuzi pe ke'a cu jbini bu'u `WIDTH_WRAPPED` to `#1186` toi
    ##   .i le cmene be lo stuzi cu clani zmadu lo sumti poi zo ti .a zo do .a zo le zarci
  TEXT_BURST = "mi klama le zarci"  ## pa jufra poi ro lerfu be ke'a cu klama ca pa gunka
  TEXTS_BROKEN = [("mi klama .i do cadzu", 2), ("mi cusku lu mi klama .i do cadzu li'u", 5),
      ("mi klama lo zarci", 1)]
    ## lo selci'a .e le klani be lo pagbu be ri to `units` toi
  BREAKS_SENTENCE = [" .i", "\n.i", "\n  .i"]
    ## lo selci'a poi lidne pa jufra gi'e vasru lo kunti lerfu .a pa linji fanmo
  TEXT_TIED = "mi cusku lu co'o .i mi tavla do ti ta tu .i mi tavla do ti ta tu .i co'o li'u"
    ## pa selci'a poi pa se sitna ne'i ke'a cu ponse re jufra poi mintu to `#1186` toi
  LENGTH_TIED = TEXT_TIED.find(" ti ta tu .i co'o")
    ## le stuzi ne'i `TEXT_TIED` poi le cipra cu cfari lo nu ciska bu'u ke'a
  PUSHES_LEAST = 3
    ## jdice lo traji cmalu klani be lo cmene poi muvdu fi lo pritu bu'u `WIDTH_WRAPPED`
    ##   .i `IX.3` cu cpedu ri
  EDGE_NEAR = 20.0
    ## lo traji ni jbini be pa se katna cmene .e le fanmo be le se ciska to `px` toi
    ##   .i pa cmene cu se katna bu'u pa lerfu .e pa kunti lerfu pu le fanmo
  FRAMES_INTO_SCROLL = 5  ## lo klani be lo pixra poi le papri cu muvdu ca ke'a pu lo cnino pixra
  FRAMES_STILL = 3  ## lo klani be lo pixra poi le korbi cu na muvdu ze'a ke'a
  WORD_TYPED = "mi"  ## le valsi poi le cipra cu ciska ke'a ta'i pa lerfu to `#1489D7` toi
  WORD_UNSEEN = "cipni"  ## pa brivla poi no drata cipra cu pilno ke'a
  FRAMES_SPACE = 2
    ## lo traji klani be lo pixra poi pa kunti lerfu cu denpa ke'a pu lo nu pixra le valsi
    ##   .i le pamoi pixra cu jarco le kunti lerfu po'o
    ##   .i ba bo le papri cu punji le se tcidu gi'e cenba le valsi ca le remoi to `aheadLater` toi
    ##   .i ki'u bo le cipra cu na curmi pa drata pixra
    ##   .i le pagbu be le korbi cu se pixra pa moi va'o lo nu ri pamoi le pagbu poi se viska
  TOKENS_SPACE = 4
    ## lo traji klani be lo valsi poi le papri cu cnino zbasu ke'a ba pa kunti lerfu to `#1489` toi
    ##   .i le valsi poi mulno .e le valsi poi jibni le mulno cu cenba le pagbu be lo linji be vo'a
    ##   .i ro drata valsi cu jgari le dacti be vo'a
  EDITS_SAME = 32
    ## lo klani be lo nu cenba poi le cipra cu karbi le pixra ba ke'a pa mulno pixra to `#1489` toi
  LENGTH_SAME = 700
    ## lo klani be lo lerfu pe le cfari be le lisri poi `EDITS_SAME` cu cenba ke'a
    ##   .i ro lerfu cu se viska ca lo nu le papri cu zvati le krasi be vo'a
  UNITS_SAME_LEAST = 64  ## lo traji cmalu klani be lo pagbu poi `EDITS_SAME` cu karbi ke'a
  EDITS_KEPT_LEAST = 16
    ## lo traji cmalu klani be lo nu cenba poi le pagbu pe le korbi cu jgari le dacti ba ke'a
    ##   .i pa nu cenba poi fendi pa jufra cu basti le pagbu
  SEED_EDITS = 1489
  WORDS_SAME = [
    "mlatu", "lo", "cu", "gerku", "je", ".i", "nu", "ku", "xu", "mi", "klama", "xyz", "be", "ko'a",
    "la", "lu", "li'u", "na", ".ui", "ke",
  ]
    ## lo valsi poi `EDITS_SAME` cu ciska ke'a
    ##   .i pa cmima cu fendi pa jufra gi'a galfi le klesi be pa jufra gi'a na jbovla gi'a sitna
  EDITS_AMISS: seq[tuple[name, text: string, at: int, keys: seq[KeyEdit], width: string]] = @[
      ("change of width after words in middle",
        "mi klama le zarci .i lo gerku cu citka lo mlatu .i do cadzu lo zdani", 8,
        @[("insertText", " lo mlatu ", 12)], "500px"),
      ("letter after space before next sentence", "mi klama le zarci .i do cadzu", 17,
        @[("insertText", " mlatu", 12), ("insertText", " ", 2), ("insertText", "k", 0)], ""),
      ("line taken and given back", "mi klama\n\n\ndo cadzu", 11,
        @[("deleteContentBackward", "", 0), ("insertParagraph", "\n", 0)], ""),
      ("line given and taken back", "mi klama\n\ndo cadzu", 10,
        @[("insertParagraph", "\n", 0), ("deleteContentBackward", "", 0)], ""),
      ("paragraph between question and bridi", "xu do klama le zarci", 2,
        @[("insertFromPaste", "\n\nlo mlatu cu blabi .i \n\n", 0)], ""),
      ("word given and taken back beside dot",
        "mi klama le zarci .i lo gerku cu citka l je  lo gerku  .i nu latu .ina  do cadzu lo\n" &
        "  xu ni", 56, @[("insertText", " ", 1), ("insertText", "m", 1), ("insertText", "lat", 1),
        ("insertText", "u ", 1), ("deleteContentBackward", "", 0), ("deleteContentBackward", "", 2),
        ("deleteContentBackward", "", 3), ("insertText", "k", 0)], ""),
      ("paragraph split after stop",
        "xu\n\n \ndo klama le zarci\n\nlu mi klama .i do cadzu li'u se cusku mi", 21,
        @[("insertParagraph", "\n", 8), ("insertParagraph", "\n", 0), ("insertText", " ", 2)], ""),
      ("paragraphs between stop and word after it", "mi klami ku  lo gerku a\n \n\n\nido cadzu", 22,
        @[("insertFromPaste", "\n\nlo mlatu cu blabi .i \n\n", 0),
        ("insertParagraph", "\n", 0)], ""),
      ("word at start of paragraph",
        "xu\n \n klama nu do kma mle zar\nci\n\nlu mi klaku mi  klama ma .i do cadzu li'u se " &
        "cusku mi", 5, @[("insertText", " ", 1), ("insertText", " ", 1), ("insertText", "mi", 0),
        ("insertText", " ", 8)], ""),
      ("last name taken away", "mi klama", 8, @[("deleteContentBackward", "", 0)], ""),
      ("word after quote that opened in sentence before",
        "ko'a lu mi klama .i do cadzu li'u se cusku mi", 45, @[("insertText", " mi ", 12)], ""),
      ("letter given and taken back on empty line", "lo gerku\n\nmi klama", 9,
        @[("insertFromPaste", " ", 0), ("insertText", "k", 1), ("deleteContentBackward", "", 8),
        ("deleteContentBackward", "", 1)], ""),
      ("long first paragraph pasted", "mi klama", 0,
        @[("insertFromPaste", "lo gerku cu citka lo mlatu .i ".repeat(WORDS_CHUNK div 2) & "\n\n",
        1), ("insertText", "do ", 1)], ""),
      ("line given at end of paragraph", "mi klama\n\ndo cadzu", 8,
        @[("insertParagraph", "\n", 0)], ""),
      ("line given at start of paragraph", "mi klama\n\ndo cadzu\n\nxu", 10,
        @[("insertParagraph", "\n", 0)], ""),
      ("last paragraph taken away", "mi klama\n\ndo", 12, @[("deleteContentBackward", "", 0),
        ("deleteContentBackward", "", 0)], ""),
      ("first paragraph taken away", "do\n\nmi klama", 2, @[("deleteContentBackward", "", 0),
        ("deleteContentBackward", "", 0)], "")]
    ## ro nu ciska poi pu cupra pa pixra poi srera to `#1489` toi
    ##   .i pa cmima cu ponse le cmene .e le selci'a .e le stuzi be le korbi .e ro batke
    ##       .e le ni ganra
  SPLITS_TURNED: seq[tuple[text: string, at: int]] = @[
      ("umi lo cu mlatu do", 4), ("mi klama umi lo mlatu cu cu blabi", 10),
      ("lo cu mlatu .i mi klama lo cu gerku .i do", 14), ("mi ku ku klama do umi mi klama", 6)]
    ## lo ju'agri poi vasru pa stuzi poi le gerna cu sisti bu'u ke'a to `#1612` toi
    ##   .i re linji fanmo cu fendi pa ju'agri bu'u `at`
  RUNS_KEYS = 40  ## lo klani be lo cunso nu ciska so'i da to `#1489` toi
  TEXTS_KEYS = [
    "mi klama le zarci .i lo gerku cu citka lo mlatu .i do cadzu lo zdani",
    "mi klama\n\n\ndo cadzu",
    "xu\n\ndo klama le zarci\n\nlu mi klama .i do cadzu li'u se cusku mi",
    "coi la .alis. .i lo melbi zdani\n\n.i mi djica lo nu klama\nko'a pu dunda lo plise do",
    "ni'o lo mlatu cu blabi .i xu do nelci ri\n\n\n\nmi nelci .i je do na go'i",
    "mi klama",
  ]
    ## lo selci'a poi `RUNS_KEYS` cu ciska ne'i ke'a
  PASTES_KEYS = ["\n\nlo mlatu cu blabi .i \n\n", " lo gerku ", "\n", "mi klama .i do", " "]
    ## lo selci'a poi `RUNS_KEYS` cu punji ke'a
  FRAMES_KEYS = [0, 0, 0, 1, 2, 8]
    ## lo klani be lo pixra poi zvati ba pa batke pe `RUNS_KEYS`
    ##   .i li 0 cu sinxa lo nu le bavla'i batke cu zvati le mintu gunka
  WIDTHS_KEYS = ["", "", "420px", "560px"]  ## lo ni ganra poi cenba ba pa nu ciska pe `RUNS_KEYS`
  UNITS_SPACE = 0
    ## lo traji klani be lo pagbu poi pa kunti lerfu cu pixra ke'a ca le gunka be vo'a
    ##   .i le kunti lerfu cu cenba le stuzi be no pagbu
    ##   .i pa kunti lerfu poi fendi pa jufra cu pixra le cnino pagbu ca le gunka be vo'a
    ##   .i le pagbu be le valsi cu se cenba ca le remoi pixra to `FRAMES_SPACE` .e `#1489` toi
    ##   .i ro drata pagbu cu jgari le pu pixra be vo'a ze'a lo nu vo'a se pixra
    ##   .i le papri cu pixra pa ri po'o ca ro pixra
  LAYOUTS_SHOWN = 1
    ## lo traji klani be lo nu ganra le se ciska ca le pixra poi jarco le pagbu be le valsi
    ##   .i le papri cu ganra ba lo nu basti le pagbu ki'u le korbi .e le linji to `caretKept` toi
    ##   .i le papri cu tcidu le stuzi be le tanxe pu lo nu ciska le linji to `namedUnits` toi
  TEXT_SPLIT_BEFORE = "mi djica lo nu"
    ## le pamoi pagbu be pa jufra poi pa nu ciska zo .i ba ri cu fendi ke'a
  TEXT_SPLIT_AFTER = " do klama lo zarci .i mi klama le zarci"
    ## le romoi pagbu be le jufra pe `TEXT_SPLIT_BEFORE`
  FRAMES_COPIED = 10
    ## le klani be lo pixra poi le cipra cu denpa ke'a ba le notci
    ##   .i pa drata notci cu ka'e klama ze'a ri
  TEXT_TYPED_LATE = " .i mi do prami"
    ## le selci'a poi le prenu cu ciska ze'a lo nu pa nu fukpi cu denpa
    ##   .i no kunti lerfu cu bavla'i le romoi valsi
    ##   .i se ki'u bo ri ca'o se ciska
  FRAMES_WATCHED = 10
    ## lo klani be lo pixra poi le cipra cu denpa ke'a pu lo nu pixra
    ##   .i le papri cu catlu le pagbu poi muvdu ne'i le pixra
  SCREENS_WAITED = 1.5
    ## lo klani be lo se viska poi le papri cu muvdu ca lo nu pa nu pixra cu denpa
  SCREENS_AFTER = 3.2  ## lo klani be lo se viska poi le papri cu muvdu ba lo nu pixra
  FRAMES_ANCHORED_LEAST = 0.9
    ## jdice lo traji cmalu ni lo klani be lo pixra poi pa valsi cu zvati le se viska cu cmima
    ##     ro pixra
    ##   .i pa valsi poi le cipra cu facki ke'a cu ka'e cliva le papri ca lo nu muvdu
  DRIFT_MOST = 1.0
    ## jdice lo traji barda ni pa valsi cu muvdu ta'i lo drata be lo nu muvdu le papri to `px` toi
    ##   .i le papri cu muvdu le valsi ta'i pa pixra be lo tcika po'o
  TEXT_MODAL = "mi pu klama ti'u lo nu do cliva"
    ## pa sumti poi zo ti'u cu lidne ke'a cu zvati le pamoi stuzi be zo tcika to `cmavo.txt` toi
  TEXT_SE_MODAL = "mi klama se pi'o lo karce"
    ## pa sumti poi lu se pi'o li'u cu lidne ke'a cu zvati le remoi stuzi be zo pilno
  TEXT_QUESTION = "xu do klama"  ## pa jufra poi zo xu cu preti ke'a pu le linji be le bridi
  TEXT_COMMAND = "ko klama"  ## pa jufra poi zo ko cu minde ke'a
  MOODS_QUOTED = [("mi cusku lu ko klama li'u", "cusku", Mood.Claim),
      ("mi cusku lu mi klama .i xu do klama li'u", "cusku", Mood.Claim),
      ("mi cusku lo'u xu ko le'u", "cusku", Mood.Claim), ("mi cusku zo xu", "cusku", Mood.Claim),
      ("xu do cusku lu mi klama li'u", "cusku", Mood.Question),
      ("mi cusku lu do klama li'u xu", "cusku", Mood.Question),
      ("mi cusku lu do klama .i ko cadzu li'u xu", "cusku", Mood.Question),
      ("mi klama to xu do djuno toi", "klama", Mood.Claim),
      ("mi klama .i to xu do djuno toi", "djuno", Mood.Question)]
    ## lo selci'a .e pa valsi be ri .e le klesi be le jufra poi vasru le valsi
    ##     to `D3 b` pe `#1256` toi
  TEXT_DOI = "doi djan. mi klama"  ## pa linji pe zo doi poi jarco no glico selci'a
  TEXT_RUN = "lo gerku cu sutra bajra"  ## pa bridi poi le selbri be ke'a cu tanru
  TEXT_LINKED = "xamgu be do zdani"
    ## pa bridi poi pa sumti cu zvati pa stuzi be le seltau po'o to `#1256` toi
    ##   .i le bridi cu ponse no sumti
  TEXT_GIHO = "mi sipna gi'o citka"  ## pa bridi poi ponse re selbri to `#1256` toi
  TEXT_PENDO = "mi viska lo pendo be do"
    ## pa sumti poi le selbri be ke'a cu ponse pa sumti pe zo be to `#1256` toi
  TEXT_MELBI = "ti melbi be mi zdani"
    ## pa bridi poi le seltau be ke'a cu ponse pa sumti pe zo be to `#1256` toi
  TEXT_TAVLA = "la djan. cu tavla be lo glico bei mi"
    ## pa bridi poi le selbri be ke'a cu ponse lo sumti pe zo be .e zo bei to `#1256` toi
  TEXT_BAJRA = "lo sutra bajra be lo tumla cu klama"
    ## pa sumti poi le tertau be le tanru be ke'a cu ponse pa sumti pe zo be to `#1256` toi
  TEXT_DU = "mi du do"  ## pa bridi poi le selbri be ke'a cu cmavo be `GOhA`
  TEXT_ME = "mi me la djan."  ## pa bridi poi le selbri be ke'a cu ponse no glico selci'a
  TEXT_LINKED_TAGGED = "lo pendo be ca lo prulamdei cu klama"
    ## pa sumti poi le selbri be ke'a cu ponse pa sumti pe zo be poi tcita lidne ke'a
    ##   .i ri zvati no stuzi be le selbri to `CLL 5.7` toi
  TEXT_GIHO_LINKED = "mi sipna gi'o pendo be do"
    ## pa bridi poi le remoi selbri be ke'a cu ponse pa sumti pe zo be to `#1256` toi
  TEXT_SE_DESCRIBED = "mi viska lo se zdani be do"
    ## pa sumti poi le selbri be ke'a cu ponse zo se .e pa sumti pe zo be to `#1256` toi
  TEXTS_LINKED = [TEXT_BAJRA, TEXT_DU, TEXT_ME, TEXT_GIHO_LINKED, TEXT_SE_DESCRIBED,
      TEXT_LINKED_TAGGED, TEXT_PENDO, TEXT_MELBI, TEXT_TAVLA]
    ## lo selci'a poi zo be .a pa cmavo selbri cu galfi le cmene be lo linji be ke'a to `#1256` toi
  PARAGRAPHS_LONG = [("eliogabalus", 9), ("eliogabalus", 19), ("eliogabalus", 22),
      ("lo jbobau", 20)]
    ## le prosa .e le namcu be lo ju'agri pe `PARAGRAPHS_WIKIPEDIA` poi le cipra cu jarco ke'a
    ##   .i ro ju'agri cu vasru lo sumti pe zo be .e lo sumti pe `LE` .e lo linji pe `NOI` .e
    ##       lo linji pe `NU` .e lo tanru .e lo tcita
    ##   .i ro valsi pe le ju'agri cu jbini li 68 ce li 197
  TEXTS_CUT = ["mi viska do", "do dunda ti mi", "mi klama le zarci", "ti xamgu be do zdani"]
    ## lo jufra poi le cipra cu jarco ke'a ta'i ro ni ganra pe `WIDTHS_CUT` to `#1256` toi
    ##   .i le romoi sumti be ro jufra cu ponse pa cmene poi clani
  WIDTHS_CUT = ["160px", "180px", "200px", "240px", "300px"]
    ## ro ni ganra poi le cipra cu jarco `TEXTS_CUT` ta'i ke'a to `#1256` toi
    ##   .i pa cmene be pa sumti poi zvati le fanmo cu se katna ta'i pa ni ganra be ri
    ##   .i zo mi ne'i lu do dunda ti mi li'u cu katna le cmene ta'i `160px` .e `180px` .e
    ##       `200px`
  NAMED_CUT_LEAST = 2
    ## jdice lo traji cmalu klani be lo bridi poi jarco le cmene be pa culno stuzi ki'u lo nu le
    ##     sumti be ri cu katna le cmene to `#1256` toi
  CHECKED_CUT_LEAST = 4
    ## jdice lo traji cmalu klani be lo bridi poi jarco pa cmene be `data-x` ne'i `TEXTS_CUT`
    ##     to `#1256` toi
    ##   .i `IX.3` cu cpedu ri
  TEXT_ROOM = "mi klama le zarci le zdani le dargu"
    ## pa bridi poi le linji be ke'a cu clani zmadu le mulno selci'a be ke'a
    ##     to `D2 b` pe `#1256` toi
  TEXT_CRAMPED = "mi viska"
    ## pa bridi poi le linji be ke'a cu clani mleca le mulno selci'a be ke'a to `#2311D3 a` toi
  WIDTH_CRAMPED = "180px"
    ## le ni ganra be le se ciska poi le mulno cmene pe `TEXT_CRAMPED` cu na mapti ke'a
  CHOSEN_LOJBAN = "come › ● k1 le se klama ● k2 le klama ○ k3 le te klama ○ k4 le ve klama " &
      "○ k5 le xe klama"
    ## le selci'a be le se cuxna selbri pe `TEXT_CLL` ta'i la lojban.
    ##   .i le glico selci'a be le brivla cu glico ki'u lo nu le liste cu ponse lo glico smuni po'o
  BAR_TEXTS = [(TEXT_RELATIVE, Category.Free, "coi", "greetings", ""),
      (TEXT_RELATIVE, Category.Bridi, "barda", "claim › big › ●○○",
        "claim › big › ● b1 big thing ○ b2 property ○ b3 standard"),
      (TEXT_RELATIVE, Category.Clause, "poi", "restrictive", ""),
      (TEXT_RELATIVE, Category.Bridi, "viska", "see › ●●○",
        "see › ● v1 seer ● v2 seen thing ○ v3 conditions"),
      (TEXT_RELATIVE, Category.Selbri, "viska", "see",
        "see › ● v1 seer ● v2 seen thing ○ v3 conditions"),
      (TEXT_RELATIVE, Category.Abstraction, "nu", "event", ""),
      (TEXT_RELATIVE, Category.Bridi, "klama", "come › ○○●○○",
        "come › ○ k1 goer ○ k2 destination ● k3 origin ○ k4 route ○ k5 means"),
      (TEXT_RELATIVE, Category.Tag, "pu", "past", ""),
      (TEXT_RELATIVE, Category.Number, "pa", "1", ""),
      (TEXT_RELATIVE, Category.Bridi, "dunda", "claim › give › ●●●",
        "claim › give › ● d1 giver ● d2 gift ● d3 recipient"),
      (TEXT_MODAL, Category.Tagged, "ti'u", "associated with time", ""),
      (TEXT_MODAL, Category.Sumti, "lo", "time of day", ""),
      (TEXT_SE_MODAL, Category.Tagged, "se", "", ""),
      (TEXT_SE_MODAL, Category.Sumti, "lo", "tool", ""),
      (TEXT_QUESTION, Category.Bridi, "klama", "question › come › ●○○○○",
        "question › come › ● k1 goer ○ k2 destination ○ k3 origin ○ k4 route ○ k5 means"),
      (TEXT_COMMAND, Category.Bridi, "klama", "command › come › ●○○○○",
        "command › come › ● k1 goer ○ k2 destination ○ k3 origin ○ k4 route ○ k5 means"),
      (TEXT_NUMBER, Category.Number, "pa", "12", ""),
      (TEXT_BAI, Category.Tagged, "ne'i", "within", ""),
      (TEXT_BAI, Category.Sumti, "lo", "", ""),
      (TEXT_SE_TAG, Category.Bridi, "klama", "claim › come › ●●○○○",
        "claim › come › ● k1 destination ● k2 goer ○ k3 origin ○ k4 route ○ k5 means"),
      (TEXT_SE_TAG, Category.Selbri, "klama", "come",
        "come › ● k1 destination ● k2 goer ○ k3 origin ○ k4 route ○ k5 means"),
      (TEXT_DOI, Category.Free, "doi", "", ""),
      (TEXT_RUN, Category.Tanru, "sutra", "fast run",
        "fast run › ● b1 runner ○ b2 surface ○ b3 limbs ○ b4 gait"),
      (TEXT_LINKED, Category.Bridi, "zdani", "claim › good nest › ○○",
        "claim › good nest › ○ z1 house ○ z2 inhabitant"),
      (TEXT_GIHO, Category.Bridi, "sipna", "claim › sleep › ●", "claim › sleep › ● s1 sleeper"),
      (TEXT_GIHO, Category.Selbri, "citka", "eat", "eat › ● c1 eater ○ c2 food"),
      (TEXT_PENDO, Category.Linked, "be", "of friend", ""),
      (TEXT_PENDO, Category.Selbri, "pendo", "friend › ●●",
        "friend › ● p1 friend ● p2 experiencer"),
      (TEXT_MELBI, Category.Linked, "be", "of beautiful", ""),
      (TEXT_MELBI, Category.Unit, "melbi", "beautiful › ○●○○",
        "beautiful › ○ m1 object ● m2 observer ○ m3 aspect ○ m4 standard"),
      (TEXT_TAVLA, Category.Linked, "be", "of talk", ""),
      (TEXT_TAVLA, Category.Selbri, "tavla", "talk",
        "talk › ● t1 talker ● t2 audience ● t3 topic ○ t4 language"),
      (TEXT_BAJRA, Category.Linked, "be", "of run", ""),
      (TEXT_BAJRA, Category.Unit, "bajra", "run › ●●○○",
        "run › ● b1 runner ● b2 surface ○ b3 limbs ○ b4 gait"),
      (TEXT_BAJRA, Category.Tanru, "bajra", "fast run",
        "fast run › ● b1 runner ● b2 surface ○ b3 limbs ○ b4 gait"),
      (TEXT_DU, Category.Bridi, "du", "claim › same identity as › ●●",
        "claim › same identity as › ●●"),
      (TEXT_DU, Category.Selbri, "du", "same identity as", "same identity as › ●●"),
      (TEXT_ME, Category.Bridi, "me", "claim › ●", "claim › ●"),
      (TEXT_ME, Category.Selbri, "me", "", "●"),
      (TEXT_LINKED_TAGGED, Category.Linked, "be", "of friend", ""),
      (TEXT_LINKED_TAGGED, Category.Selbri, "pendo", "friend › ●○",
        "friend › ● pe1 friend ○ pe2 experiencer"),
      (TEXT_GIHO_LINKED, Category.Selbri, "pendo", "friend › ●●",
        "friend › ● p1 friend ● p2 experiencer"),
      (TEXT_SE_DESCRIBED, Category.Selbri, "zdani", "nest › ●●",
        "nest › ● z1 inhabitant ● z2 house"),
      (TEXT_RELATIVE, Category.Tanru, "zdani", "beautiful nest",
        "beautiful nest › ● z1 house ○ z2 inhabitant"),
      (TEXTS_HELD[2], Category.Clause, "noi", "incidental", ""),
      (TEXTS_HELD[4], Category.Abstraction, "ka", "property", "")]
    ## pa selci'a .e pa klesi .e pa valsi .e le selci'a be le traji cmalu linji be le klesi poi
    ##     vasru le valsi to `#1256` toi
    ##   .i le remoi selci'a cu du le selci'a ca lo nu le linji cu se cuxna
    ##   .i lo kunti selci'a cu sinxa le klesi be le linji
    ##   .i ji'a ri sinxa lo nu le se cuxna linji cu jarco le selci'a be vo'a pe lo nu no da cu
    ##       se cuxna
  FITTED_LEAST = 3
    ## jdice lo traji cmalu klani be lo bridi poi jarco ro stuzi be vo'a ca lo nu no da cu se cuxna
    ##   .i le bridi cu zvati le selci'a pe le cipra be lo klesi .e lo stuzi
    ##   .i `IX.3` cu cpedu ri
  SHORTENED_LEAST = 2
    ## jdice lo traji cmalu klani be lo bridi poi jarco le sinxa po'o be ro stuzi poi pa sumti cu
    ##     zvati ke'a ku'o .e le cmene be lo drata stuzi ca lo nu no da cu se cuxna to `#1256D4` toi
    ##   .i `IX.3` cu cpedu ri
  DOTTED_LEAST = 20
    ## jdice lo traji cmalu klani be lo bridi poi jarco le sinxa be ro stuzi be vo'a
    ##   .i `IX.3` cu cpedu ri
  LINKED_LEAST = 9
    ## jdice lo traji cmalu klani be lo linji pe zo be poi jarco le selci'a be vo'a to `#1256` toi
    ##   .i ze jufra pe `TEXTS_LINKED` .e re jufra pe `TEXTS_HELD` cu ponse zo be
  PLACED_LEAST = 5
    ## jdice lo traji cmalu klani be lo linji poi zo be cu rinka lo nu ri simsa pa bridi
    ##     to `#1256` toi
    ##   .i `IX.3` cu cpedu ri
  MOVES_LEAST = 10
    ## jdice lo traji cmalu klani be lo valsi poi `Alt+→` cu muvdu ke'a ne'i `TEXT_RELATIVE`
    ##   .i `IX.3` cu cpedu ri
  NAMES_BOOK: array[TestBook, string] = [
    "Chip of book loads its text at once, posts its read before it draws book, draws " &
        "paragraphs near view alone, names its source, and worker reads each paragraph alone",
    "Read of book replaces each unit near view once, and worker posts each word of book once",
    "Each unit lies in one chunk, each chunk of two or more units holds at most twice " &
        "`WORDS_CHUNK` words, each far chunk declares containment of its layout and paint and " &
        "no unit does, and each chunk holds height of its units, which read does not change",
    "Loader watches chunks of units alone, and no unit",
    "Scroll loads units in view first, one unit in each frame, and reads position of each unit " &
        "once in each frame",
    "Edit of read book posts paragraph that it changes alone, structure posts nothing, and tab " &
        "of tree posts drawing of one paragraph, or sizes for text of bounded length",
    "Edit of read book replaces drawn units and index of paragraph that it changes alone",
    "Scroll during read of edited book finds view with no hit test of point",
    "Each edit of read book at its first, middle or last paragraph leaves index equal to index " &
        "built anew, and edit of letter or space keeps index of each other paragraph",
    "Edit at end of book, which worker reads again from view upward, keeps each unit in one " &
        "chunk in order of text, and leaves no chunk empty",
    "Edit that splits or joins paragraphs keeps index of each other paragraph"]
    ## le cmene be ro cipra pe le selfi'i


let
  SELF {.nodecl, importc: "self".}: JsObject
    ## le stuzi pe le papri ge'u zi'e poi le papri pe le korbi cu jarco re fancu ne'i ke'a
  LISTS_KNOWN = newSeqWith(COUNT_KNOWN, @[1, 2])  ## lo liste poi le cipra cu fukpi ke'a


proc worksBuilt(): seq[JsObject]
    {.importjs: "JSON.parse(document.getElementById('works').textContent)".}
  ## dunda ro selfi'i poi le zbasu cu punji ke'a le papri to `#1382D7` toi
proc copiesWatched() {.importjs: "(function() { window.copiesHeld = nimCopy; " &
  "window.copiesOuter = 0; window.copiesDepth = 0; nimCopy = function(d, s, t) { " &
  "if (window.copiesDepth === 0) window.copiesOuter += 1; window.copiesDepth += 1; " &
  "try { return window.copiesHeld(d, s, t); } finally { window.copiesDepth -= 1; } }; })()".}
  ## cfari lo nu kancu ro nu fukpi pe `nimCopy` poi no drata nu fukpi cu vasru ke'a
proc valuesWatched() {.importjs: "(function() { window.copiesHeld = nimCopy; " &
  "window.valuesCount = 0; nimCopy = function(d, s, t) { window.valuesCount += 1; " &
  "return window.copiesHeld(d, s, t); }; })()".}
  ## cfari lo nu kancu ro nu fukpi pe `nimCopy`
  ##   .i pa nu fukpi poi pa drata nu fukpi cu vasru ke'a cu se kancu ji'a
proc valuesCounted(): int {.importjs:
  "(function() { nimCopy = window.copiesHeld; return window.valuesCount; })()".}
  ## sisti lo nu kancu gi'e dunda le klani
proc copiesCounted(): int {.importjs:
  "(function() { nimCopy = window.copiesHeld; return window.copiesOuter; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo nu fukpi
proc slicesWatched(least: int) {.importjs: "(function(n) { var f = Array.prototype.slice; " &
  "window.slicesHeld = [f, 0]; Array.prototype.slice = function() { " &
  "var r = f.apply(this, arguments); if (r.length >= n) window.slicesHeld[1] += 1; " &
  "return r; }; })(#)".}
  ## cfari lo nu kancu ro nu `slice` cu fukpi lo liste poi klani su'o `least`
proc slicesCounted(): int {.importjs:
  "(function() { Array.prototype.slice = window.slicesHeld[0]; return window.slicesHeld[1]; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo nu fukpi
proc indexesCounted(): int {.importjs:
  "(function() { chckIndx = window.indexesHeld; return window.indexesCount; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo nu cipra
proc copiesOfModel(script: cstring): int {.importjs: "(function(s) { " &
  "return (s.match(/nimCopy\\(null, [A-Za-z0-9_\\[\\]]+\\.model, /g) || []).length + " &
  "(s.match(/HEX3Aenv_\\d+\\.model_\\d+ = nimCopy\\(/g) || []).length + " &
  "(s.match(/nimCopy\\(null, get_\\w+\\([A-Z][A-Z0-9_]*_\\d+\\[0\\]\\)/g) || []).length; })(#)".}
  ## le klani be lo nu fukpi le se tcidu pe pa pixra .a lo nu fukpi le se tcidu fi pa fancu
  ##   .i ji'a le klani be lo nu fukpi le se vasru be pa `Option` poi ro fancu cu ka'e tcidu ke'a
proc copiesAll(script: cstring): int {.importjs: "((#).match(/nimCopy\\(/g) || []).length".}
  ## le klani be ro nu fukpi pe `nimCopy` ne'i le samtci

proc copiesOfLookups(script: cstring): int {.importjs:
    "((#).match(/lookups_\\d+ = nimCopy\\(/g) || []).length".}
  ## le klani be lo nu fukpi pa liste pe `Lookups` to `#1304` toi
  ##   .i le cipra cu facki lo se cmene be `lookups` po'o
proc unitsDrawn(): JsObject {.importjs: "(function() { var out = {}; " &
  "document.querySelectorAll('.editor .unit').forEach(function(u, k) { " &
  "if (u.classList.contains('off')) return; var parts = []; " &
  "u.querySelectorAll('[data-b], [data-w], b.auto').forEach(function(n) { var d = n.dataset; " &
  "parts.push([n.tagName, d.b, d.w, d.s, d.n, d.f, n.tagName === 'B' || d.w ? n.textContent : '']" &
  ".join(':')); }); out[k] = parts.join('|'); }); return out; })()".}
  ## le linji .e le valsi .e le cmene pe ro pagbu poi se pixra ta'i le stuna'u be le pagbu
proc unitsStyled(): JsObject {.importjs: "(function() { var out = {}; " &
  "document.querySelectorAll('.editor .unit').forEach(function(u, at) { " &
  "if (u.classList.contains('off')) return; " &
  "var parts = []; for (var k = 0; k < u.style.length; k++) { var p = u.style[k]; " &
  "if (p.indexOf('--h') === 0) parts.push(p + '=' + u.style.getPropertyValue(p)); } " &
  "u.querySelectorAll('b.auto').forEach(function(n) { var light = []; " &
  "n.querySelectorAll('span').forEach(function(s) { light.push(s.style.opacity); }); " &
  "parts.push(n.style.left + ':' + light.join(',')); }); " &
  "u.querySelectorAll('.rails i').forEach(function(n) { var s = n.style; " &
  "parts.push([n.className, s.left, s.top, s.width, s.height].join(':')); }); " &
  "parts.push(getComputedStyle(u).paddingLeft); " &
  "out[at] = parts.sort().join('|'); }); return out; })()".}
  ## le ni gapru .e le stuzi .e le ni gusni pe ro cmene pe ro pagbu poi se pixra ta'i le stuna'u
  ##     be le pagbu
proc unitsDiffering(a, b: JsObject): cstring {.importjs: "(function(a, b) { var out = []; " &
  "for (var u in a) if (u in b && a[u] !== b[u]) out.push(u); return out.join(', '); })(#, #)".}
  ## liste ro pagbu poi se pixra ne'i `a` .e `b` gi'e ponse lo drata linji .a lo drata valsi .a
  ##     lo drata cmene
proc unitsDifferingFirst(a, b: JsObject): cstring {.importjs: "(function(a, b) { " &
  "for (var u in a) if (u in b && a[u] !== b[u]) { var x = a[u].split('|'), y = b[u].split('|'), " &
  "k = 0; while (k < x.length && x[k] === y[k]) k++; " &
  "return 'unit ' + u + ', part ' + k + ': ' + x[k] + ' against ' + y[k]; } return ''; })(#, #)".}
  ## le pamoi pagbu .e le pamoi pagbu be ri poi `a` .e `b` cu ponse lo drata be ke'a
proc unitsNaming(bar: int): seq[int] {.importjs: "(function(b) { return " &
  "Array.from(document.querySelectorAll('.editor .unit')).map(function(u, k) { " &
  "return u.querySelector('i[data-b=\"' + b + '\"] > b.auto') ? k : -1; })" &
  ".filter(function(k) { return k >= 0; }); })(#)".}
  ## le stuna'u be ro pagbu poi pa cmene be le linji `bar` cu zvati ke'a
proc unitsShared(a, b: JsObject): int {.importjs: "(function(a, b) { var n = 0; " &
  "for (var u in a) if (u in b) n += 1; return n; })(#, #)".}
  ## le klani be lo pagbu poi se pixra ne'i `a` .e `b`
proc unitsAmiss(selector: cstring, loaded, kept: int): cstring {.importjs: "(function(s, l, k) { " &
  "var h = innerHeight, out = []; document.querySelectorAll(s).forEach(function(u, at) { " &
  "var r = u.getBoundingClientRect(), off = u.classList.contains('off'); " &
  "if (off && r.bottom > -h * (l - 0.5) && r.top < h * (l + 0.5)) " &
  "out.push('off near ' + at); " &
  "if (!off && (r.bottom < -h * (k + 0.5) || r.top > h * (k + 1.5))) " &
  "out.push('on far ' + at); }); return out.join(', '); })(#, #, #)".}
  ## liste ro pagbu poi na se pixra gi'e zvati le se viska pe `loaded` ku'o .e ro pagbu poi se
  ##     pixra gi'e darno ro se viska pe `kept`
proc unitBelow(edge: float): int {.importjs: "(function(e) { " &
  "var all = document.querySelectorAll('.flow .unit'); for (var k = 0; k < all.length; k++) " &
  "if (all[k].classList.contains('off') && all[k].getBoundingClientRect().top >= e) return k; " &
  "return -1; })(#)".}
  ## le stuna'u pe le pamoi pagbu poi na se pixra gi'e cfari ba `edge`
proc unitElements(): seq[JsObject] {.importjs:
  "Array.from(document.getElementById('editor').querySelectorAll('.unit'))".}
  ## ro dacti pe ro pagbu pe le se ciska ta'i le porsi pe le selci'a
proc unitsNew(units_ahead: seq[JsObject]): int =
  ## le klani be lo pagbu poi se pixra gi'e na cmima `units_ahead`
  unitElements().filterIt(it notin units_ahead and
      not it.classList.contains(cstring("off")).to(bool)).len
proc tokenElements(): seq[JsObject] {.importjs:
  "Array.from(document.getElementById('editor').querySelectorAll('.unit:not(.off) .col'))".}
  ## ro dacti pe ro valsi poi se pixra ta'i le porsi pe le selci'a
proc tokensNew(tokens_ahead: seq[JsObject]): int {.importjs: "(function(l) { " &
  "var known = new Set(l), n = 0; document.getElementById('editor')" &
  ".querySelectorAll('.unit:not(.off) .col').forEach(function(t) { if (!known.has(t)) n++; }); " &
  "return n; })(#)".}
  ## le klani be lo valsi poi se pixra gi'e na cmima `tokens_ahead`
proc unitsWhole(): JsObject {.importjs: "(function() { var out = {}; " &
  "var read = function(n) { if (n.nodeType === 3) return n.data; " &
  "if (n.nodeType !== 1) return ''; " &
  "var own = Array.from(n.attributes).filter(function(a) { return a.name !== 'data-x'; })" &
  ".map(function(a) { if (a.name === 'class') return 'class ' + " &
  "Array.from(n.classList).sort().join(' '); if (a.name === 'style') return 'style ' + " &
  "Array.from(n.style).map(function(k) { return k + ':' + n.style.getPropertyValue(k); })" &
  ".sort().join(';'); return a.name + ' ' + a.value; })" &
  ".filter(function(a) { return a !== 'style '; }).sort().join(','); " &
  "return '|<' + n.tagName + ' ' + own + '>' + " &
  "Array.from(n.childNodes).map(read).join('') + '</>'; }; " &
  "document.querySelectorAll('.editor .unit').forEach(function(u, k) { " &
  "if (!u.classList.contains('off')) out[k] = read(u); }); return out; })()".}
  ## ro dacti .e ro ckaji .e ro selci'a be ro pagbu poi se pixra ta'i le stuna'u be le pagbu
  ##   .i `data-x` cu cliva ki'u lo nu `data-x` cu sidju le cipra po'o
proc unitsLifted(): seq[int] {.importjs: "(function() { " &
  "var count = function(s) { var all = Array.from(document.querySelectorAll(s)); " &
  "return [all.length, all.filter(function(u) { " &
  "return getComputedStyle(u).transform !== 'none'; }).length]; }; " &
  "return count('.editor .unit:not(.off)').concat(count('.editor .unit.off')); })()".}
  ## le klani be ro pagbu poi se pixra .e le klani be ro pagbu poi se pixra gi'e ponse `transform`
  ##   .i ji'a le re klani cu srana ro pagbu poi na se pixra
proc widthScrolled(node: JsObject): int {.importjs: "((n) => n.scrollWidth - n.clientWidth)(#)".}
  ## le ni ganra be lo se vasru be le dacti poi le prenu cu nitcu lo nu muvdu fi ke'a
proc heightsPlain(): seq[float] {.importjs: "(Array.from(document.querySelectorAll(" &
  "'.editor .unit.off')).map(function(u) { return parseFloat(u.style.height) / " &
  "Math.max(1, u.view.units[u.u].last - u.view.units[u.u].first + 1); }))".}
  ## le ni clani be pa valsi ne'i ro pagbu poi na se pixra
proc elsewhereWatched() {.importjs: "(function() { var w = window.elsewhereHeld = { count: 0 }; " &
  "var editor = document.getElementById('editor'), n = getSelection().focusNode; " &
  "w.own = (n.nodeType === 1 ? n : n.parentElement).closest('.unit'); " &
  "w.units = Array.from(editor.querySelectorAll('.unit')); " &
  "w.plain = w.units.map(function(u) { return u.classList.contains('off'); }); " &
  "w.take = function(l) { l.forEach(function(r) { var t = r.target.nodeType === 1 ? r.target : " &
  "r.target.parentElement, u = t && t.closest('.unit'); " &
  "if (!u || u === w.own || w.units.indexOf(u) < 0) return; " &
  "if (r.type === 'attributes' && (t === u || r.attributeName.indexOf('data-') === 0)) return; " &
  "w.count += 1; }); }; w.observer = new MutationObserver(w.take); " &
  "w.observer.observe(editor, { attributes: true, characterData: true, childList: true, " &
  "subtree: true }); })()".}
  ## cfari lo nu kancu ro nu cenba ne'i ro pagbu poi le korbi na zvati ke'a
  ##   .i lo stuna'u ne'i lo ckaji .e le klesi be pa pagbu na se kancu
  ##   .i pa dacti poi se zbasu ba le cfari cu na se kancu ki'u lo nu `elsewhereCounted` cu kancu
  ##       le nu vimcu le pu dacti be ri
proc elsewhereCounted(): seq[int] {.importjs: "(function() { var w = window.elsewhereHeld; " &
  "w.take(w.observer.takeRecords()); w.observer.disconnect(); " &
  "var editor = document.getElementById('editor'), now = editor.querySelectorAll('.unit'); " &
  "return [w.count, w.units.filter(function(u, k) { return !editor.contains(u) && " &
  "!(w.plain[k] && now[k] && !now[k].classList.contains('off')); }).length]; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo nu cenba .e le klani be lo pagbu poi se vimcu
  ##   .i pa pagbu poi pu na se pixra gi'e ca se pixra cu na se vimcu
  ##   .i ki'u bo pa pagbu poi jibni le se viska cu ka'e se pixra ba lo nu pa jufra cu cmalu
proc unitsStale(): int {.importjs: "(Array.from(document.querySelectorAll('.editor .unit'))" &
  ".filter(function(u) { return u.is_stale === true; }).length)".}
  ## le klani be lo pagbu poi jgari le pu pixra be vo'a gi'e denpa le cnino
proc hostsAmiss(text: cstring): int {.importjs: "(function(t) { var n = 0; " &
  "document.querySelectorAll('.editor .unit [data-s]').forEach(function(h) { " &
  "var u = h.closest('.unit'), at = u.view.s + u.start + (+h.dataset.s); " &
  "var own = h.tagName === 'BR' ? '\\n' : h.textContent; " &
  "if (t.slice(at, at + own.length) !== own) n += 1; }); return n; })(#)".}
  ## le klani be lo stuzi poi vasru lo lerfu poi na zvati le stuzi be ri ne'i `text`
proc unitsAfter(): int {.importjs: "(function() { " &
  "var all = Array.from(document.querySelectorAll('.editor .unit:not(.off)')); " &
  "return all.filter(function(u) { return u.classList.contains('after'); }).length; })()".}
  ## le klani be lo pagbu poi zvati ba lo nu le gerna cu sisti
proc wordsDrawn(): seq[(int, bool)] {.importjs: "(Array.from(document.querySelectorAll(" &
  "'.editor .unit:not(.off) .w')).map(function(n) { " &
  "return { Field0: +n.dataset.w, Field1: parseFloat(getComputedStyle(n).opacity) < 1 }; }))".}
  ## le stuna'u be ro valsi poi se pixra .e le du'u ri kandi
proc unitsSeen(): int {.importjs: "(Array.from(document.querySelectorAll('.editor .unit'))" &
  ".filter(function(n) { var r = n.getBoundingClientRect(); " &
  "return r.bottom > 0 && r.top < innerHeight; }).length)".}
  ## le klani be lo pagbu poi se viska
proc departed() {.importjs: "window.dispatchEvent(new Event('pagehide'))".}
  ## cusku fi le papri fe lo du'u le prenu cu cliva ri
  ##   .i le papri cu ralte le selci'a gi'e na denpa lo temci
proc madeWatched() {.importjs: "(function() { var w = window.MADE_WATCHED; if (!w) { " &
  "w = window.MADE_WATCHED = { stage: 0 }; var make = Document.prototype.createElement; " &
  "Document.prototype.createElement = function(t, o) { var e = make.call(this, t, o); " &
  "e.madeStage = w.stage; return e; }; } w.stage = 0; })()".}
  ## lanli le pixra poi zbasu ro dacti to `madeStaged` toi
proc madeStaged(stage: int) {.importjs: "window.MADE_WATCHED.stage = #".}
  ## jdice le namcu be le pixra poi zbasu ro dacti ba ti
proc madeStage(element: JsObject): int {.importjs: "(#.madeStage || 0)".}
  ## le namcu be le pixra poi zbasu `element` to `madeWatched` toi
proc wordsShown(text: cstring): seq[JsObject] {.importjs: "(function(t) { return Array.from(" &
  "document.getElementById('editor').querySelectorAll('.w')).filter(function(w) { " &
  "return w.textContent === t; }); })(#)".}
  ## ro valsi poi se pixra gi'e du `text` ta'i le porsi pe le selci'a
proc isTextShown(text: cstring): bool {.importjs: "(function(t) { var w = " &
  "document.createTreeWalker(document.getElementById('editor'), NodeFilter.SHOW_TEXT), out = ''; " &
  "while (w.nextNode()) " &
  "if (!w.currentNode.parentElement.closest('b')) out += w.currentNode.data; " &
  "return out.indexOf(t) >= 0; })(#)".}
  ## jdice lo du'u le selci'a poi se viska cu vasru `text` to no cmene cu selci'a toi
proc textDrawn(): cstring {.importjs: "(function() { return Array.from(document.getElementById(" &
  "'editor').querySelectorAll('[data-s]')).map(function(n) { " &
  "return n.tagName === 'BR' ? '\\n' : n.textContent; }).join(''); })()".}
  ## ro lerfu poi se viska .e ro linji fanmo ta'i le porsi
proc wordClasses(): cstring {.importjs:
  "Array.from(document.getElementById('editor').querySelectorAll('.w'))" &
  ".map(function(w) { return w.className; }).join(' / ')".}
  ## le klesi be ro valsi pe le se ciska ta'i le porsi pe le selci'a
proc isWordDrawn(text: cstring): bool {.importjs: "(function(t) { " &
  "return Array.from(document.getElementById('editor').querySelectorAll('.w')).some(" &
  "function(w) { return w.textContent === t && /\\bg-/.test(w.className); }); })(#)".}
  ## jdice lo du'u pa valsi poi le selci'a be ke'a cu du `text` cu ponse le skari be pa klesi
proc isWordDrawnAt(text: cstring, s: int): bool {.importjs: "(function(t, s) { " &
  "var w = Array.from(document.getElementById('editor').querySelectorAll('.w')).find(" &
  "function(n) { var u = n.closest('.unit'); " &
  "return u.view.s + u.start + (+n.dataset.s) === s; }); " &
  "return !!w && w.textContent === t && /\\bg-/.test(w.className); })(#, #)".}
  ## jdice lo du'u le valsi poi cfari `s` gi'e du `text` cu ponse le skari be pa klesi
proc wordClassAt(s: int): cstring {.importjs: "(function(s) { " &
  "var w = Array.from(document.getElementById('editor').querySelectorAll('.w')).find(" &
  "function(n) { var u = n.closest('.unit'); " &
  "return u.view.s + u.start + (+n.dataset.s) === s; }); " &
  "return w ? w.className : ''; })(#)".}
  ## le klesi be le valsi poi cfari `s` .a lo kunti selci'a va'o lo nu no valsi cu cfari `s`
proc unitsOn(): int {.importjs:
  "(document.getElementById('editor').querySelectorAll('.unit:not(.off)').length)".}
  ## le klani be lo pagbu poi se pixra
proc topScrolled(): float {.importjs: "(window.scrollY)".}
  ## le ni le papri cu muvdu
proc roomBelow(): cstring {.importjs:
  "(document.documentElement.style.getPropertyValue('--room'))".}
  ## le ni clani be le kunti stuzi poi le papri cu jmina ke'a le fanmo to `--room` toi
proc caretTop(): float {.importjs: "(function() { var s = getSelection(); " &
    "if (!s.rangeCount) return NaN; var r = s.getRangeAt(0); var rs = r.getClientRects(); " &
    "return rs.length ? rs[0].top : r.getBoundingClientRect().top; })()".}
  ## le stuzi be le gapru be le korbi ne'i le se viska
proc unitCaret(): JsObject {.importjs: "(function() { var s = getSelection(); " &
    "if (!s.rangeCount) return null; var n = s.anchorNode; " &
    "return (n.nodeType === 1 ? n : n.parentElement).closest('.unit'); })()".}
  ## le pagbu poi le korbi cu zvati ke'a .a `null`
proc unitsOffShown(): int {.importjs: "(function() { var h = innerHeight, n = 0; " &
  "document.querySelectorAll('.flow .unit.off').forEach(function(u) { " &
  "var r = u.getBoundingClientRect(); if (r.bottom > 0 && r.top < h) n++; }); return n; })()".}
  ## le klani be lo pagbu poi na se pixra gi'e se viska
proc lettersDimShown(): int {.importjs: "(function() { var h = innerHeight, n = 0; " &
  "document.getElementById('editor').querySelectorAll('.unit:not(.off) .cell i b span')" &
  ".forEach(function(l) { " &
  "var r = l.getBoundingClientRect(); if (r.bottom > 0 && r.top < h && " &
  "parseFloat(getComputedStyle(l).opacity) < 0.5) n++; }); return n; })()".}
  ## le klani be lo lerfu be lo cmene poi se viska gi'e na gusni to `.cell i b span` toi
proc rulesKeyed(): int {.importjs: "(function() { var n = 0; function walk(rules) { " &
  "for (var k = 0; k < rules.length; k++) { var r = rules[k]; " &
  "if (r.selectorText && /\\[data-[wb]\\b/.test(r.selectorText)) n++; " &
  "if (r.cssRules) walk(r.cssRules); } } " &
  "for (var k = 0; k < document.styleSheets.length; k++) walk(document.styleSheets[k].cssRules); " &
  "return n; })()".}
  ## le klani be lo javni pe `CSS` poi tcidu le stuna'u be lo valsi .a lo linji
proc readsWatched(units: seq[JsObject]) {.importjs: "(function(units) { " &
  "var w = window.READS_WATCHED; if (!w) { w = window.READS_WATCHED = { units: [], n: 0 }; " &
  "var query = Element.prototype.querySelectorAll; " &
  "Element.prototype.querySelectorAll = function(s) { " &
  "if (this.tagName === 'B' && w.units.indexOf(this.closest('.unit')) >= 0) w.n++; " &
  "return query.call(this, s); }; " &
  "var style = Object.getOwnPropertyDescriptor(HTMLElement.prototype, 'style'); " &
  "Object.defineProperty(HTMLElement.prototype, 'style', { configurable: true, " &
  "get: function() { if (w.units.indexOf(this) >= 0) w.n++; return style.get.call(this); }, " &
  "set: style.set }); } " &
  "w.units = units; w.n = 0; })(#)".}
  ## kancu ro nu tcidu le lerfu be pa cmene .a le tarmi be pa pagbu pe `units`
  ##   .i pa nu tcidu le tarmi be pa pagbu cu tcidu le ni gapru be ri to `namedUnits` toi
proc readsCounted(): int {.importjs:
  "(function() { var w = window.READS_WATCHED; var n = w.n; w.units = []; return n; })()".}
  ## le klani be ro nu tcidu poi `readsWatched` cu kancu ke'a gi'e sisti lo nu kancu
proc unitsOrdered(): seq[int] {.importjs: "(function() { " &
  "var editor = document.getElementById('editor'), units = editor.querySelectorAll('.unit'); " &
  "var amiss = 0, empty = 0, last = { view: { at: 0 }, u: -1 }; units.forEach(function(u) { " &
  "var isNext = u.view === last.view || (u.view.at === last.view.at && last.u < 0) " &
  "? u.u === last.u + 1 : u.view.at === last.view.at + 1 && u.u === 0; " &
  "if (!isNext) amiss++; last = u; }); " &
  "editor.querySelectorAll('.chunk').forEach(function(c) { " &
  "if (c.childElementCount === 0) empty++; }); return [units.length, amiss, empty]; })()".}
  ## le klani be ro pagbu .e lo pagbu poi le stuna'u be ke'a .a le stuna'u be le ju'agri be ke'a na
  ##     mapti le porsi be ke'a ne'i le pixra ku'o .e lo girzu poi vasru no pagbu
proc wordShownNear(y: float): JsObject {.importjs: "(function(y) { " &
  "var all = document.querySelectorAll('.flow .unit:not(.off) .w[data-w]'); " &
  "for (var k = 0; k < all.length; k++) { var t = all[k].getBoundingClientRect().top; " &
  "if (t >= y && t < innerHeight) return all[k]; } return null; })(#)".}
  ## le pamoi valsi poi se viska gi'e zvati `y` .a le cnita be ri
proc unitHeights(): JsObject {.importjs: "(function() { var out = {}; " &
  "document.querySelectorAll('.editor .unit').forEach(function(u, k) { " &
  "if (!u.classList.contains('off')) " &
  "out[k] = { h: u.getBoundingClientRect().height, el: u }; }); return out; })()".}
  ## le ni clani .e le dacti be ro pagbu poi se pixra
proc unitsResized(a, b: JsObject): cstring {.importjs: "(function(a, b) { var out = []; " &
  "Object.keys(a).forEach(function(u) { if (b[u] && b[u].el === a[u].el && " &
  "Math.abs(b[u].h - a[u].h) > 0.5) out.push(u + ': ' + a[u].h + ' to ' + b[u].h); }); " &
  "return out.join(', '); })(#, #)".}
  ## ro pagbu poi le dacti be ke'a cu stali ne'i `a` .e `b` zi'e poi le ni clani be ke'a cu cenba
proc scrolledDown(shift: float) {.importjs: "window.scrollBy(0, #)".}
  ## muvdu le papri lo nu le se viska cu klama `shift` fi le cnita
proc scrolledAt(): float {.importjs: "(window.scrollY)".}
  ## le stuzi pe le gapru be le se viska
proc unselected() {.importjs: "getSelection().removeAllRanges()".}
  ## vimcu le cuxna
proc pointerLeft(node: JsObject) {.importjs:
  "#.dispatchEvent(new PointerEvent('pointerleave', { pointerType: 'mouse' }))".}
  ## rinka lo nu le pevycpu cu cliva le dacti
proc placeheldAmiss(selector, text: cstring): cstring {.importjs: "(function(q, t) { " &
  "var out = []; document.querySelectorAll(q).forEach(function(n) { " &
  "var u = n.closest('.unit'), s = u.view.s + u.start + (+n.dataset.s), c = n.textContent; " &
  "if (t.slice(s, s + c.length) !== c) out.push(s); }); " &
  "return out.join(', '); })(#, #)".}
  ## liste le stuzi be ro selci'a pe ro pagbu poi na se pixra zi'e poi na mintu le selci'a be ri
  ##     ne'i `text`
proc textAfter(selector: cstring): cstring {.importjs: "(function(s) { " &
  "var b = document.querySelector(s); if (!b) return ''; " &
  "var all = b.closest('.flow').querySelectorAll('.col'); " &
  "for (var k = 0; k < all.length; k++) " &
  "if (b.compareDocumentPosition(all[k]) & Node.DOCUMENT_POSITION_FOLLOWING) " &
  "return all[k].textContent; return ''; })(#)".}
  ## le selci'a be le pamoi `.col` poi zvati ba le dacti poi mapti `selector`
proc queryAllIn(node: JsObject, selector: cstring): seq[JsObject]
    {.importjs: "Array.from(#.querySelectorAll(#))".}
  ## ro dacti poi mapti `selector` gi'e zvati `node`
proc marksAmiss(svg: JsObject, seen, whole: cstring): seq[int] {.importjs:
  "(function(s, a, b) { var read = function(n) { " &
  "return Array.from(n.children).map(function(c) { return c.outerHTML; }); }; " &
  "var made = function(m) { var n = s.cloneNode(false); n.innerHTML = m; return read(n); }; " &
  "var own = read(s), kept = new Set(own), all = new Set(made(b)); " &
  "return [made(a).filter(function(c) { return !kept.has(c); }).length, " &
  "own.filter(function(c) { return !all.has(c); }).length]; })(#, #, #)".}
  ## le klani be lo selpu'i pe `seen` poi na zvati `svg`
  ##   .i ji'a le klani be lo selpu'i pe `svg` poi na zvati `whole`
proc sizeSvg(svg: JsObject): seq[int] {.importjs:
  "((s) => [+s.getAttribute('width'), +s.getAttribute('height')])(#)".}
  ## le ni ganra .e le ni clani be pa pixra
proc touchesIn(node, host: JsObject): bool {.importjs: "(function(n, h) { " &
  "var a = n.getBoundingClientRect(), b = h.getBoundingClientRect(); " &
  "return a.bottom > b.top && a.top < b.bottom && a.right > b.left && a.left < b.right; " &
  "})(#, #)".}
  ## jdice lo du'u `node` cu se viska ne'i `host`
proc linesSkipped(): int {.importjs:
  "(Array.from(document.getElementById('view-nif').querySelectorAll('.line'))" &
  ".filter(function(n) { return !n.checkVisibility({ contentVisibilityAuto: true }); }).length)".}
  ## le klani be lo linji be fi `NIF` poi le samtci na ganra ke'a
proc selectedText(node: JsObject): cstring {.importjs: "(function(n) { var s = getSelection(); " &
  "s.selectAllChildren(n); var t = s.toString(); s.removeAllRanges(); return t; })(#)".}
  ## le selci'a poi le samtci cu fukpi ke'a va'o lo nu le prenu cu cuxna ro panzi be `node`
proc isUnitDrawn(selector: cstring): bool {.importjs: "(function(s) { var u = " &
  "document.querySelector(s); return !!u && !u.classList.contains('off'); })(#)".}
  ## jdice lo du'u le pagbu poi mapti `selector` cu se pixra
proc blanksWatched(node: JsObject, selector: cstring) {.importjs: "(function(n, s) { " &
  "var w = window.blanksHeld = { count: 0 }; w.observer = new MutationObserver(function() { " &
  "if (!n.querySelector(s)) w.count += 1; }); " &
  "w.observer.observe(n, { childList: true, subtree: true }); })(#, #)".}
  ## cfari lo nu kancu ro nu `node` cu vasru no dacti poi mapti `selector`
  ##   .i pa nu kancu cu fasnu ba ro gunka poi cenba `node`
proc blanksCounted(): int {.importjs:
  "(function() { var w = window.blanksHeld; w.observer.disconnect(); return w.count; })()".}
  ## sisti lo nu kancu gi'e dunda le se kancu
proc layoutsWatched() {.importjs: "(function() { var w = window.layoutsHeld; if (!w) { " &
  "w = window.layoutsHeld = { on: false, dirty: false, count: 0 }; " &
  "var mark = function(p, names) { names.forEach(function(n) { var f = p[n]; if (!f) return; " &
  "p[n] = function() { if (w.on) w.dirty = true; return f.apply(this, arguments); }; }); }; " &
  "var read = function(p, names) { names.forEach(function(n) { var f = p[n]; if (!f) return; " &
  "p[n] = function() { if (w.on && w.dirty) { w.count += 1; w.dirty = false; } " &
  "return f.apply(this, arguments); }; }); }; " &
  "mark(Node.prototype, ['appendChild', 'insertBefore', 'removeChild', 'replaceChild']); " &
  "mark(Element.prototype, ['append', 'prepend', 'remove', 'replaceWith', 'replaceChildren', " &
  "'before', 'after', 'setAttribute', 'removeAttribute', 'toggleAttribute']); " &
  "mark(CSSStyleDeclaration.prototype, ['setProperty', 'removeProperty']); " &
  "mark(DOMTokenList.prototype, ['add', 'remove', 'toggle', 'replace']); " &
  "read(Element.prototype, ['getBoundingClientRect', 'getClientRects']); " &
  "read(Range.prototype, ['getBoundingClientRect', 'getClientRects']); " &
  "read(Document.prototype, ['caretPositionFromPoint', 'caretRangeFromPoint']); } " &
  "document.body.getBoundingClientRect(); w.on = true; w.dirty = false; w.count = 0; })()".}
  ## cfari lo nu kancu ro nu le papri cu ganra lo dacti ki'u lo nu tcidu lo stuzi ba lo nu ciska
  ##   .i pa nu tcidu poi lo nu ciska cu lidne ke'a cu rinka pa nu ganra
proc layoutsCounted(): int {.importjs:
  "(function() { var w = window.layoutsHeld; w.on = false; return w.count; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo nu ganra
proc tokenReadsWatched() {.importjs: "(function() { var w = window.tokenReads; if (!w) { " &
  "w = window.tokenReads = { on: false, counts: new Map() }; " &
  "var f = Element.prototype.getBoundingClientRect; " &
  "Element.prototype.getBoundingClientRect = function() { " &
  "if (w.on && this.classList.contains('col')) " &
  "w.counts.set(this, (w.counts.get(this) || 0) + 1); " &
  "return f.apply(this, arguments); }; } w.on = true; w.counts = new Map(); })()".}
  ## cfari lo nu kancu ro nu tcidu le stuzi be pa dacti pe `.col`
proc tokenReadsCounted(): seq[int] {.importjs: "(function() { var w = window.tokenReads; " &
  "w.on = false; var most = 0; w.counts.forEach(function(n) { if (n > most) most = n; }); " &
  "return [w.counts.size, most]; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo dacti pe `.col` .e le traji klani be lo nu tcidu
  ##     pa ri
proc unitsTokenRead(): int {.importjs: "(function() { var w = window.tokenReads, " &
  "units = new Set(); w.on = false; " &
  "w.counts.forEach(function(n, t) { var u = t.closest('.unit'); if (u) units.add(u); }); " &
  "return units.size; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo pagbu poi le papri cu tcidu le stuzi be lo valsi be
  ##     ke'a
proc unitsWatched() {.importjs: "(function() { var w = window.unitsHeld = { counts: {} }; " &
  "var key = function(n) { var h = n.querySelector('[data-s]'); " &
  "return h ? String(n.view.s + n.start + (+h.dataset.s)) : null; }; " &
  "var add = function(u) { var k = key(u); " &
  "if (k !== null) w.counts[k] = (w.counts[k] || 0) + 1; }; " &
  "var seen = function(n) { if (!n.classList) return; if (n.classList.contains('unit')) { " &
  "if (!n.classList.contains('off')) add(n); return; } " &
  "n.querySelectorAll('.unit:not(.off)').forEach(add); }; " &
  "w.seen = seen; w.kinds = {}; w.observer = new MutationObserver(function(records) { " &
  "records.forEach(function(r) { var a = r.addedNodes, is_off = a.length === 1 && " &
  "a[0].classList && a[0].classList.contains('off'); r.removedNodes.forEach(function(n) { " &
  "if (n.classList && n.classList.contains('unit') && !n.classList.contains('off')) { " &
  "var k = key(n); if (k !== null) (w.kinds[k] = w.kinds[k] || " &
  "[]).push(is_off ? 'off' : a.length); } seen(n); }); }); }); " &
  "w.observer.observe(document.getElementById('editor'), { childList: true, subtree: true }); " &
  "})()".}
  ## cfari lo nu kancu ro nu le papri cu vimcu pa pagbu poi se pixra ta'i le stuzi be ri
proc unitsReplacedMost(): int {.importjs: "(function() { var w = window.unitsHeld; " &
  "w.observer.takeRecords(); w.observer.disconnect(); var most = 0; " &
  "for (var k in w.counts) most = Math.max(most, w.counts[k]); return most; })()".}
  ## sisti lo nu kancu gi'e dunda le traji klani be lo nu vimcu pa pagbu bu'u pa stuzi
proc unitsTwice(): cstring {.importjs: "(function() { var w = window.unitsHeld, out = []; " &
  "for (var k in w.counts) if (w.counts[k] > 1) " &
  "out.push(k + ':' + (w.kinds[k] || []).join('/')); " &
  "return out.join(', '); })()".}
  ## liste ro pagbu poi se vimcu re roi
  ##   .i ji'a le klesi be ro nu vimcu to `off` .a le klani be lo dacti toi
proc isSameObject(a, b: JsObject): bool {.importjs: "(# === #)".}
  ## jdice lo du'u re dacti pe `JavaScript` cu du
proc chunksContained(): seq[int] {.importjs: "(function() { " &
  "var editor = document.getElementById('editor'), units = editor.querySelectorAll('.unit'); " &
  "var chunks = editor.querySelectorAll('.chunk'), inside = 0, own = 0, far = 0; " &
  "var contained = 0; units.forEach(function(u) { " &
  "if (u.parentNode.classList.contains('chunk')) inside += 1; " &
  "if (getComputedStyle(u).contentVisibility === 'auto') own += 1; }); " &
  "chunks.forEach(function(c) { if (!c.classList.contains('far')) return; far += 1; " &
  "if (getComputedStyle(c).contentVisibility === 'auto') contained += 1; }); " &
  "return [units.length, inside, own, far, contained, chunks.length]; })()".}
  ## le klani be ro pagbu .e lo pagbu poi zvati pa girzu .e lo pagbu poi ponse le klesi pe
  ##     `content-visibility` ku'o .e lo darno girzu .e lo darno girzu poi ponse le klesi ku'o
  ##     .e ro girzu
proc chunksHeights(): seq[int] {.importjs: "(function() { " &
  "var chunks = Array.from(document.getElementById('editor').querySelectorAll('.chunk')); " &
  "var far = chunks.filter(function(c) { return c.classList.contains('far'); }); " &
  "var heights = chunks.map(function(c) { return c.getBoundingClientRect().height; }); " &
  "far.forEach(function(c) { c.classList.remove('far'); }); " &
  "var sums = chunks.map(function(c) { return Array.from(c.children).reduce(function(a, u) { " &
  "return a + u.getBoundingClientRect().height; }, 0); }); " &
  "far.forEach(function(c) { c.classList.add('far'); }); " &
  "return [far.length, sums.filter(function(h, i) { " &
  "return Math.abs(h - heights[i]) > 0.5 + chunks[i].children.length / 64; }).length]; })()".}
  ## le klani be ro girzu pe le klesi `far` .e le klani be ro girzu poi le ni clani be ke'a na du
  ##     le sumji be le ni clani be ro pagbu be ri
  ##   .i le skami cu vimcu su'e `1/64 px` le ni clani be ro pagbu
proc chunkShown(k: int): int {.importjs: "(function(k) { var u = document.getElementById(" &
  "'editor').querySelectorAll('.chunk')[k].firstChild; u.scrollIntoView(); " &
  "return u.view.s + u.view.units[u.u].s; })(#)".}
  ## muvdu le se viska le pamoi pagbu be le girzu `k` gi'e dunda le stuzi be le krasi be ri
proc heightChunk(k: int): float {.importjs: "(document.getElementById('editor')" &
  ".querySelectorAll('.chunk')[#].firstChild.getBoundingClientRect().height)".}
  ## le ni clani be le pamoi pagbu be le girzu `k`
proc chunksWatched() {.importjs: "(function() { window.chunksHeld = Array.from(" &
  "document.getElementById('editor').querySelectorAll('.chunk.far')).map(function(c) { " &
  "return [c, c.getBoundingClientRect().height]; }); })()".}
  ## ralte ro girzu pe le klesi `far` .e le ni clani be ri
proc chunksMoved(): seq[int] {.importjs: "(function() { var all = window.chunksHeld.filter(" &
  "function(it) { return it[0].isConnected && it[0].classList.contains('far'); }); " &
  "return [all.length, all.filter(function(it) { " &
  "return Math.abs(it[0].getBoundingClientRect().height - it[1]) > 0.5; }).length]; })()".}
  ## le klani be ro girzu poi ca'o darno gi'e se ralte `chunksWatched` ku'o .e le klani be ro girzu
  ##     poi le ni clani be ke'a cu cenba
proc observersWatched() {.importjs: "(function() { if (window.observedHeld) return; " &
  "var held = window.observedHeld = []; var f = IntersectionObserver.prototype.observe; " &
  "IntersectionObserver.prototype.observe = function(t) { held.push(t); " &
  "return f.apply(this, arguments); }; })()".}
  ## cfari lo nu ralte ro dacti poi pa `IntersectionObserver` cu jitro ke'a
proc observedAmiss(): seq[int] {.importjs: "(function() { " &
  "var editor = document.getElementById('editor'), all = 0, amiss = 0; " &
  "(window.observedHeld || []).forEach(function(t) { if (!editor.contains(t)) return; all += 1; " &
  "if (!t.classList.contains('chunk')) amiss += 1; }); return [all, amiss]; })()".}
  ## le klani be ro dacti pe le stuzi be lo nu ciska poi pa `IntersectionObserver` cu jitro ke'a
  ##     ku'o .e le klani be ro le dacti poi na girzu lo pagbu
proc unitsRemoved(): seq[int] {.importjs: "(function() { var w = window.unitsHeld; " &
  "w.observer.takeRecords().forEach(function(r) { r.removedNodes.forEach(w.seen); }); " &
  "w.observer.disconnect(); var out = []; " &
  "for (var k in w.counts) for (var n = 0; n < w.counts[k]; n++) out.push(+k); return out; })()".}
  ## sisti lo nu kancu gi'e dunda le stuzi be ro pagbu poi se pixra gi'e se vimcu ta'i ro nu vimcu
proc startInView(): int {.importjs: "(function() { " &
  "var all = document.getElementById('editor').querySelectorAll('.unit:not(.off)'); " &
  "for (var k = 0; k < all.length; k++) { var r = all[k].getBoundingClientRect(); " &
  "if (r.top < -1 || r.top > innerHeight) continue; " &
  "var h = all[k].querySelector('[data-s]'); " &
  "if (h) return all[k].view.s + all[k].start + (+h.dataset.s); } return -1; })()".}
  ## le stuzi pe le pamoi valsi pe le pamoi pagbu poi se pixra gi'e cfari ne'i le se viska .a li -1
proc unitSeenScrolled() {.importjs: "(function() { var all = Array.from(" &
  "document.getElementById('editor').querySelectorAll('.unit:not(.off)')); " &
  "all.find(function(u) { return u.getBoundingClientRect().bottom > 0; }).scrollIntoView(); " &
  "})()".}
  ## punji le krasi be le pamoi pagbu poi se viska le gapru be le se viska
  ##   .i ki'u bo pa pagbu cu ka'e zmadu le se viska le ka clani
proc hitsWatched() {.importjs: "(function() { var w = window.hitsHeld; if (!w) { " &
  "w = window.hitsHeld = { on: false, count: 0 }; " &
  "['caretPositionFromPoint', 'caretRangeFromPoint', 'elementFromPoint', 'elementsFromPoint']" &
  ".forEach(function(n) { var f = Document.prototype[n]; if (!f) return; " &
  "Document.prototype[n] = function() { if (w.on) w.count += 1; " &
  "return f.apply(this, arguments); }; }); } w.on = true; w.count = 0; })()".}
  ## cfari lo nu kancu ro nu le papri cu sisku pa dacti .a pa stuzi bu'u pa stuzi pe le se viska
  ##   .i pa nu sisku cu rinka lo nu le papri cu ganra ro dacti ba ro nu ciska to `#1457D4 a` toi
proc hitsCounted(): int {.importjs:
  "(function() { var w = window.hitsHeld; w.on = false; return w.count; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo nu sisku
proc rectsWatched() {.importjs: "(function() { var w = window.rectsHeld; if (!w) { " &
  "w = window.rectsHeld = { on: false, twice: 0, seen: new Set() }; " &
  "var f = window.rectOriginal = Element.prototype.getBoundingClientRect; " &
  "Element.prototype.getBoundingClientRect = function() { " &
  "if (w.on && this.classList && this.classList.contains('unit')) { " &
  "if (w.seen.has(this)) w.twice += 1; else w.seen.add(this); } " &
  "return f.apply(this, arguments); }; " &
  "var tick = function() { w.seen = new Set(); requestAnimationFrame(tick); }; " &
  "requestAnimationFrame(tick); } w.on = true; w.twice = 0; w.seen = new Set(); })()".}
  ## cfari lo nu kancu ro nu le papri cu tcidu le stuzi be pa pagbu ca pa pixra ba lo nu go'i
proc rectsTwice(): int {.importjs:
  "(function() { var w = window.rectsHeld; w.on = false; return w.twice; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo nu tcidu le stuzi be pa pagbu re roi ca pa pixra
proc postsWatched() {.importjs: "(function() { var w = window.postsHeld; if (!w) { " &
  "w = window.postsHeld = { on: false, lengths: [] }; var f = Worker.prototype.postMessage; " &
  "Worker.prototype.postMessage = function(m) { " &
  "if (w.on && m && typeof m === 'object' && typeof m.text === 'string') " &
  "w.lengths.push(document.getElementById('editor').textContent.length); " &
  "return f.apply(this, arguments); }; } w.on = true; w.lengths = []; })()".}
  ## cfari lo nu liste le klani be le selci'a pe le dacti pe le se ciska ca ro nu cpedu lo nu tcidu
proc postsCounted(): seq[int] {.importjs:
  "(function() { var w = window.postsHeld; w.on = false; return w.lengths; })()".}
  ## sisti lo nu liste gi'e dunda ro klani
proc answersTurned() {.importjs: "(function() { var w = window.answersHeld; if (!w) { " &
  "w = window.answersHeld = { on: false, count: 0, is_given: false }; " &
  "var post = Worker.prototype.postMessage; Worker.prototype.postMessage = function(m) { " &
  "if (w.is_given && m && m.kind === 'taken') return; var worker = this; " &
  "if (!worker.is_turned) { worker.is_turned = true; var f = worker.onmessage, held = []; " &
  "worker.onmessage = function(e) { var v = e.data; " &
  "if (!w.on || !v || !v.paragraphs) return f.call(worker, e); " &
  "if (held.length && held[0][0] !== v.id) held = []; " &
  "v.paragraphs.forEach(function(b) { held.push([v.id, b]); }); " &
  "if (v.is_part) { post.call(worker, { kind: 'taken', id: v.id, cost: 0 }); return; } " &
  "var all = held.reverse(); held = []; if (all.length === 0) return f.call(worker, e); " &
  "if (all.length > 1) w.count += 1; w.is_given = true; all.forEach(function(b, k) { " &
  "var rest = all.length - 1 - k; f.call(worker, { data: Object.assign({}, v, " &
  "{ paragraphs: [b[1]], waiting: v.waiting + rest, is_part: rest > 0 }) }); }); " &
  "w.is_given = false; }; } return post.apply(this, arguments); }; } " &
  "w.on = true; w.count = 0; })()".}
  ## cfari lo nu le papri cu cpacu ro ju'agri pe pa se spuda be le gunka ta'i le fatne be le porsi
  ##   .i pa notci cu vasru pa ju'agri po'o
  ##   .i le gunka cu benji ro notci pu lo nu le papri cu cpacu pa ju'agri
proc answersCounted(): int {.importjs:
  "(function() { var w = window.answersHeld; w.on = false; return w.count; })()".}
  ## sisti lo nu fatne gi'e dunda le klani be lo se spuda poi vasru so'u ju'agri
proc answersLate(frames: int) {.importjs: "(function(n) { var w = window.lateHeld; if (!w) { " &
  "w = window.lateHeld = { frames: 0 }; var post = Worker.prototype.postMessage; " &
  "Worker.prototype.postMessage = function() { var worker = this; if (!worker.is_late) { " &
  "worker.is_late = true; var f = worker.onmessage; worker.onmessage = function(e) { " &
  "var left = w.frames, go = function() { if (left-- > 0) requestAnimationFrame(go); " &
  "else f.call(worker, e); }; go(); }; } return post.apply(this, arguments); }; } " &
  "w.frames = n; })(#)".}
  ## cfari lo nu ro se spuda be le gunka cu denpa pa klani be lo pixra
  ##   .i li 0 cu sisti ri
proc wordsWatched() {.importjs: "(function() { window.wordsHeld = { count: 0, " &
  "seen: new WeakSet() }; if (window.wordsGetter) return; " &
  "var d = window.wordsGetter = Object.getOwnPropertyDescriptor(MessageEvent.prototype, 'data'); " &
  "Object.defineProperty(MessageEvent.prototype, 'data', { configurable: true, " &
  "get: function() { var v = d.get.call(this), h = window.wordsHeld; " &
  "if (h && v && typeof v === 'object' && !h.seen.has(this)) { h.seen.add(this); " &
  "if (v.model && v.model.words) h.count += v.model.words.length; " &
  "if (v.paragraphs) v.paragraphs.forEach(function(b) { " &
  "if (b.model && b.model.words) h.count += b.model.words.length; }); } return v; } }); " &
  "})()".}
  ## cfari lo nu kancu ro valsi poi le gunka cu benji ke'a le papri
proc wordsCounted(): int {.importjs: "(function() { var h = window.wordsHeld; " &
  "window.wordsHeld = null; return h.count; })()".}
  ## sisti lo nu kancu gi'e dunda le klani be lo valsi poi le gunka cu benji
proc partsWatched() {.importjs: "(function() { window.partsHeld = { sizes: [], pieces: [], " &
  "seen: new WeakSet() }; if (window.partsGetter) return; " &
  "var d = window.partsGetter = Object.getOwnPropertyDescriptor(MessageEvent.prototype, 'data'); " &
  "Object.defineProperty(MessageEvent.prototype, 'data', { configurable: true, " &
  "get: function() { var v = d.get.call(this), h = window.partsHeld; " &
  "if (h && v && typeof v === 'object' && v.paragraphs && !h.seen.has(this)) { " &
  "h.seen.add(this); var n = 0, most = 0; v.paragraphs.forEach(function(b) { " &
  "n += b.e - b.s; most = Math.max(most, b.e - b.s); }); h.sizes.push([n, most]); } " &
  "if (h && v && typeof v === 'object' && v.pieces && !h.seen.has(this)) { h.seen.add(this); " &
  "h.pieces.push(v.pieces.map(function(b) { return [b.k, b.is_drawn ? 1 : 0]; })); } " &
  "return v; } }); })()".}
  ## cfari lo nu kancu le klani be ro se spuda be le gunka ta'i `UTF-16`
  ##   .i ro cmima cu vasru le klani be ro ju'agri .e le klani be le traji ju'agri
  ##   .i ji'a ro se spuda poi vasru lo tricu cu se liste ta'i le stuna'u be ro ju'agri
proc partsCounted(): seq[JsObject] {.importjs:
  "(function() { var h = window.partsHeld; return h ? h.sizes : []; })()".}
  ## le klani be ro se spuda poi vasru lo valsi
proc piecesCounted(): seq[seq[seq[int]]] {.importjs: "(function() { var h = window.partsHeld; " &
  "window.partsHeld = null; return h ? h.pieces : []; })()".}
  ## sisti lo nu kancu gi'e dunda le stuna'u be ro ju'agri pe ro se spuda poi vasru lo tricu
  ##   .i le remoi namcu cu du li 1 va'o lo nu le se spuda cu vasru ro selpu'i be le tricu
proc loadsWatched() {.importjs: "(function() { var w = window.loadsHeld; if (!w) { " &
  "w = window.loadsHeld = { on: false, frame: 0, loads: [] }; " &
  "var f = Element.prototype.replaceWith; " &
  "Element.prototype.replaceWith = function() { var n = arguments[0]; " &
  "if (w.on && this.classList && this.classList.contains('unit') && " &
  "this.classList.contains('off') && n && n.classList && n.classList.contains('unit') && " &
  "!n.classList.contains('off')) { " &
  "var r = (window.rectOriginal || Element.prototype.getBoundingClientRect).call(this); " &
  "w.loads.push([w.frame, r.bottom > 0 && r.top < innerHeight]); } " &
  "return f.apply(this, arguments); }; " &
  "var tick = function() { w.frame += 1; requestAnimationFrame(tick); }; " &
  "requestAnimationFrame(tick); } w.on = true; w.loads = []; })()".}
  ## cfari lo nu liste ro nu le papri cu pixra pa pagbu .e le pixra .e lo du'u ri se viska
proc loadsCounted(): seq[JsObject] {.importjs:
  "(function() { var w = window.loadsHeld; w.on = false; return w.loads; })()".}
  ## sisti lo nu liste gi'e dunda ro nu pixra pa pagbu
proc keyed(node: JsObject, code, key: cstring, is_alt, is_control: bool) {.importjs:
  "#.dispatchEvent(new KeyboardEvent('keydown', { code: #, key: #, altKey: #, ctrlKey: #, " &
  "bubbles: true, cancelable: true }))".}
  ## rinka pa nu danre pa batke ta'i `code` .e `key`
proc keyedKept(node: JsObject, code, key: cstring, is_alt: bool): bool {.importjs:
  "#.dispatchEvent(new KeyboardEvent('keydown', { code: #, key: #, altKey: #, " &
  "bubbles: true, cancelable: true }))".}
  ## rinka pa nu danre pa batke gi'e jdice lo du'u no fancu cu rivbi le nu danre
proc formsCleared(selector: cstring) {.importjs:
  "document.querySelectorAll(#).forEach(function(i) { i.removeAttribute('data-x'); })".}
  ## vimcu `data-x` ro dacti poi mapti `selector` to `#1256` toi
proc drivenMarked(is_driven: bool) {.importjs:
  "Object.defineProperty(navigator, 'webdriver', { value: #, configurable: true })".}
  ## galfi `navigator.webdriver` lo du'u pa samtci cu jitro le papri mu'i le cipra
proc drivenUnmarked() {.importjs: "(delete navigator.webdriver)".}
  ## vimcu le se galfi pe `drivenMarked`
proc unitsCounted(text: cstring): int {.importjs: "#.length".}
  ## kancu lo pagbu pe `UTF-16` ne'i le selci'a
proc crossed(node: JsObject, pointer: cstring) {.importjs: "(function(n, p) { " &
    "var r = n.getBoundingClientRect(), x = r.left + r.width / 2, y = r.top + r.height / 2; " &
    "['pointerover', 'pointermove'].forEach(function(t) { n.dispatchEvent(new PointerEvent(t, " &
    "{ pointerType: p, bubbles: true, clientX: x, clientY: y })); }); " &
    "['mouseover', 'mousemove'].forEach(function(t) { " &
    "n.dispatchEvent(new MouseEvent(t, { bubbles: true, clientX: x, clientY: y })); }); })(#, #)".}
  ## rinka ro nu fasnu poi `Chromium` cu rinka ke'a ca lo nu `pointer` cu klama le midju be le dacti
proc crossedStill(node: JsObject, x, y: float) {.importjs: "(function(n, x, y) { " &
    "n.dispatchEvent(new PointerEvent('pointerover', { pointerType: 'mouse', bubbles: true, " &
    "clientX: x, clientY: y })); n.dispatchEvent(new MouseEvent('mouseover', { bubbles: true, " &
    "clientX: x, clientY: y })); })(#, #, #)".}
  ## rinka ro nu fasnu poi `Chromium` cu rinka ke'a ca lo nu le dacti cu muvdu fi le pevycpu
  ##   .i le pevycpu cu stali bu'u `x` .e `y`
proc clickedMouse(node: JsObject) {.importjs: "(function(n) { " &
    "getSelection().collapse(n.firstChild || n, 0); n.click(); })(#)".}
  ## samcu'a le dacti ta'i pa pevycpu
  ##   .i le cuxna cu klama le dacti pa moi to'i le nu samcu'a toi
proc faked(pause: int) {.importjs: "(function(p) { var real = window.setTimeout, " &
    "clear = window.clearTimeout; window.fakesHeld = window.fakesHeld || []; " &
    "window.fakesHeld.push([real, clear]); window.pausesHeld = window.pausesHeld || {}; " &
    "window.pausesMs = window.pausesMs || {}; window.pauseNext = window.pauseNext || 1e9; " &
    "window.setTimeout = function(f, ms) { if (ms !== p) return real.apply(window, arguments); " &
    "var id = window.pauseNext++; window.pausesHeld[id] = f; window.pausesMs[id] = ms; " &
    "return id; }; window.clearTimeout = function(id) { if (id in window.pausesHeld) " &
    "delete window.pausesHeld[id]; else clear(id); }; })(#)".}
  ## basti lo temci poi le cipra cu muvdu ke'a ro temci be `pause` ku'o to `IX.12` toi
proc unfaked() {.importjs: "(function() { var f = window.fakesHeld.pop(); " &
    "window.setTimeout = f[0]; window.clearTimeout = f[1]; })()".}
  ## xruti le temci poi le romoi nu basti cu basti ke'a
proc fired(pause = 0): int {.importjs: "(function(p) { var ids = " &
    "Object.keys(window.pausesHeld).filter(function(id) { " &
    "return p === 0 || window.pausesMs[id] === p; }); " &
    "ids.forEach(function(id) { var f = window.pausesHeld[id]; delete window.pausesHeld[id]; " &
    "f(); }); return ids.length; })(#)".}
  ## muvdu le temci fi le fanmo be ro temci be `pause` poi denpa gi'e jarco le klani be ri
  ##   .i va'o lo nu `pause` du li 0 kei ro temci poi denpa cu fanmo
proc pausesHeld(pause: int): int {.importjs: "(function(p) { return " &
    "Object.keys(window.pausesHeld).filter(function(id) { " &
    "return window.pausesMs[id] === p; }).length; })(#)".}
  ## le klani be lo temci be `pause` poi denpa
proc lettered(input: JsObject, text: cstring) {.importjs: "(function(n, t) { n.value = t; " &
    "n.dispatchEvent(new Event('input', { bubbles: true })); })(#, #)".}
  ## ciska `text` ne'i le stuzi be lo nu sisku gi'e rinka pa nu ciska
proc clipboardFaked(kind: cstring = "") {.importjs:
    "(function(kind) { " &
    "var has = function(s) { return kind.indexOf(s) >= 0; }; " &
    "var refused = has('refuses'), old = has('old'), plain = has('plain') || old; " &
    "window.clipboardHeld = ''; document.getElementById('notice').textContent = ''; " &
    "var held = function(t) { window.clipboardHeld = t; }; " &
    "var asked = function(f) { return function(x) { var e = window.event; " &
    "return refused || !(plain || e && /^(key|click)/.test(e.type)) ? " &
    "Promise.reject(new Error('refused')) : f(x); }; }; " &
    "var clip = { writeText: asked(function(t) { held(t); return Promise.resolve(); }) }; " &
    "if (old) clip.write = function() { var e = new TypeError('no promise'); " &
    "if (has('throws')) throw e; return Promise.reject(e); }; " &
    "if (!plain) clip.write = asked(function(items) { return items[0].getType('text/plain')" &
    ".then(function(b) { return b.text(); }).then(held); }); " &
    "Object.defineProperty(navigator, 'clipboard', { configurable: true, value: clip }); " &
    "})(#)".}
  ## basti le vreji pe le samtci pa vreji poi le cipra cu tcidu ke'a
  ##   .i ri curmi lo nu fukpi ca lo nu danre pa batke po'o mu'a la'o gy. Safari .gy.
  ##   .i ro valsi pe `kind` cu cenba ri
  ##   .i va'o `refuses` ri curmi no da
  ##   .i va'o `plain` ri ponse no `write`
  ##   .i va'o `old` ri ponse pa `write` poi curmi no nupre gi'e cusku la'e di'u ba lo nu cpedu
  ##   .i va'o `throws` ri cusku la'e di'u ca lo nu cpedu
proc clipboardHeld(): cstring {.importjs: "String(window.clipboardHeld || '')".}
  ## le selci'a poi le papri pu fukpi ke'a
proc isBlankInEditor(): bool {.importjs: "(function() { window.scrollTo(0, 0); " &
    "var b = document.querySelector('.blank').getBoundingClientRect(), " &
    "e = document.getElementById('editor'), r = e.getBoundingClientRect(); " &
    "return Math.abs(b.left - r.left) < 1 && b.top >= r.top && b.bottom <= r.bottom && " &
    "e.contains(document.elementFromPoint(b.left + 5, (b.top + b.bottom) / 2)); })()".}
  ## jdice lo du'u le selci'a pe le kunti tanxe cu cpana ri gi'e fanta no nu samcu'a ri
proc cramped(selector, height: cstring): int {.importjs: "(function(s, h) { " &
    "var box = document.querySelector(s); box.style.maxHeight = h; " &
    "var n = Array.from(box.querySelectorAll('[role=option], .grp')).filter(function(r) { " &
    "return r.scrollHeight > r.clientHeight + 1; }).length; box.style.maxHeight = ''; return n; " &
    "})(#, #)".}
  ## lo klani be lo pagbu be le liste poi lo se vasru be ke'a cu dukse le ka clani
  ##   .i le liste cu se cmalu ze'a lo nu kancu
proc barsHidden(): int {.importjs: "Array.from(document.querySelectorAll(" &
    "'.editor [data-b]')).filter(function(n) { var cell = n.closest('.cell'); " &
    "return n.getBoundingClientRect().height === 0 || " &
    "(cell && getComputedStyle(cell).visibility === 'hidden'); }).length".}
  ## kancu lo pagbu be lo linji poi le se ciska cu mipri ke'a
proc displayed(selector: cstring): cstring {.importjs:
    "getComputedStyle(document.querySelector(#)).display".}
  ## le selci'a pe `display` pe le dacti poi mapti `selector`
proc colored(selector: cstring): cstring {.importjs:
    "getComputedStyle(document.querySelector(#)).color".}
  ## le skari be le selci'a pe le dacti poi mapti `selector`
proc stored(): cstring {.importjs: "(function() { try { return localStorage.getItem(" &
    "'ricysoho-language') || ''; } catch (e) { return ''; } })()".}
  ## le bangu poi le papri cu ralte ke'a
proc isFramed(): bool {.importjs: "(window.parent !== window)".}
  ## jdice lo du'u le papri cu zvati pa korbi pe le cipra
proc isReadyFramed(frame: JsObject): bool {.importjs: "(function(f) { " &
    "var w = f.contentWindow; return !!(w && w.isSettled && w.isSettled()); })(#)".}
  ## jdice lo du'u le papri pe le korbi cu pixra lo se tcidu pe le ca selci'a
proc askedFramed(frame: JsObject, codes: openArray[cstring]): Future[void] {.importjs:
    "(function(f, c) { return fetch('/').then(function(r) { return r.text(); }).then(" &
    "function(t) { f.srcdoc = t.replace('<head>', '<head><script>Object.defineProperty(' + " &
    "'navigator, \"languages\", { value: ' + JSON.stringify(c) + ' })<' + '/script>'); " &
    "return new Promise(function(done) { f.onload = done; }); }); })(#, #)".}
  ## le papri cu cfari ne'i le korbi ne'i pa samtci poi cpedu ro bangu pe `codes`
  ##   .i pa samtci ne'i le krasi be le papri cu galfi `navigator.languages`
  ##   .i ki'u bo pa cnino papri cu cirko ro cenba be le pu papri pe le korbi
proc storedLanguage(code: cstring) {.importjs: "localStorage.setItem('ricysoho-language', #)".}
  ## le samtci cu ralte le bangu `code`
proc drawnFramed(frame: JsObject, text: cstring) {.importjs: "#.contentWindow.drawnText(#)".}
  ## pixra `text` ne'i le papri pe le korbi
proc wordBeside(word: JsObject): JsObject {.importjs: "(function(w) { " &
    "var u = w.closest('.unit'); var k = Number(w.dataset.w); " &
    "return u.querySelector('[data-w=\"' + (k + 1) + '\"]') || " &
    "u.querySelector('[data-w=\"' + (k - 1) + '\"]'); })(#)".}
  ## le valsi poi bavla'i ja prula'i `word` ne'i le mintu pagbu
proc namesFramed(frame: JsObject): int {.importjs:
    "#.contentDocument.getElementById('editor').querySelectorAll('.cell i b').length".}
  ## le klani be lo cmene be lo linji poi le papri pe le korbi cu jarco ke'a
proc wordLowFramed(frame: JsObject): JsObject {.importjs: "(function(f) { " &
    "var h = f.contentWindow.innerHeight; " &
    "return Array.from(f.contentDocument.querySelectorAll('.editor .w')).filter(function(n) { " &
    "var r = n.getBoundingClientRect(); return r.top > 0.7 * h && r.bottom < h; })[0]; })(#)".}
  ## pa valsi poi se viska gi'e jibni le dizlo be le se viska
proc wordFramed(frame: JsObject, text: cstring): JsObject {.importjs: "(function(f, t) { " &
    "return Array.from(f.contentDocument.getElementById('editor').querySelectorAll(" &
    "'[data-w]')).find(" &
    "function(n) { return n.textContent === t; }) || null; })(#, #)".}
  ## le valsi pe le papri pe le korbi poi du `text`
proc pieceFarFramed(frame: JsObject): JsObject {.importjs: "(function(f) { " &
    "var h = f.contentWindow.innerHeight; " &
    "var at = function(n) { return n.getBoundingClientRect(); }; " &
    "return Array.from(f.contentDocument.querySelectorAll('.editor .cell i')).find(function(n) { " &
    "var first = Array.from(n.closest('.unit').querySelectorAll('.cell i')).find(function(m) { " &
    "return m.dataset.b === n.dataset.b; }); " &
    "return at(n).top > 0.3 * h && at(n).bottom < 0.6 * h && at(first).bottom < 0; }) || null; " &
    "})(#)".}
  ## pa pagbu be pa linji be'o poi se viska ca lo nu le pamoi pagbu be le linji cu gapru le se viska
proc isSeen(node: JsObject): bool {.importjs: "#.checkVisibility({ visibilityProperty: true })".}
  ## jdice lo du'u le prenu cu ka'e viska le dacti
proc scrolledFramed(frame: JsObject, top: int) {.importjs: "#.contentWindow.scrollTo(0, #)".}
  ## muvdu le papri pe le korbi fi `top`
proc scrollFramed(frame: JsObject): float {.importjs: "#.contentWindow.scrollY".}
  ## le ni le papri pe le korbi cu muvdu
proc caretBottomFramed(frame: JsObject): float {.importjs: "(function(f) { " &
  "var s = f.contentWindow.getSelection(), n = s.focusNode, " &
  "r = s.getRangeAt(0).getBoundingClientRect(); " &
  "if (!r.height) r = (n.nodeType === 3 ? n.parentElement : n).getBoundingClientRect(); " &
  "return r.bottom; })(#)".}
  ## le dizlo be le linji pe le korbi be le selci'a ne'i le papri pe le korbi
proc isSidewaysFramed(frame: JsObject): bool {.importjs: "(function(f) { " &
    "var d = f.contentDocument, e = d.scrollingElement, n = d.getElementById('editor'); " &
    "return e.scrollWidth > e.clientWidth + 0.5 || " &
    "(n !== null && n.scrollWidth > n.clientWidth + 0.5); })(#)".}
  ## jdice lo du'u le papri .a `#editor` pe le korbi cu ka'e muvdu fi le zunle .a le pritu
proc linesFramed(frame: JsObject): seq[int] {.importjs: "(function(f) { " &
    "var d = f.contentDocument, out = [0, 0], " &
    "right = d.querySelector('.editor .flow').getBoundingClientRect().right; " &
    "d.querySelectorAll('.editor .unit:not(.off, .rest)').forEach(function(u) { var was = null; " &
    "u.querySelectorAll('.col').forEach(function(n) { var r = n.getBoundingClientRect(); " &
    "if (was && r.top > was.bottom - 1) { out[0]++; " &
    "if (was.right + r.width < right - 1) out[1]++; } " &
    "was = r; }); }); return out; })(#)".}
  ## le klani be lo linji poi se katna ne'i le korbi
  ##   .i le remoi namcu cu kancu ro linji poi le bavla'i valsi cu ka'e se vasru ke'a
  ##   .i pa pagbu poi surla na se kancu ki'u lo nu le samtci cu ganra no se vasru be ri
proc leftsFramed(frame: JsObject): seq[cstring] {.importjs: "(function(f) { " &
    "var h = f.contentWindow.innerHeight; " &
    "return Array.from(f.contentDocument.querySelectorAll('.editor .w')).map(function(n) { " &
    "var r = n.getBoundingClientRect(); return r.bottom < 0 || r.top > h ? '' : " &
    "n.textContent + r.left.toFixed(1); }).filter(Boolean); })(#)".}
  ## ro valsi poi se viska ne'i le korbi ku'o .e le zunle be ri
proc stateFramed(frame: JsObject): seq[cstring] {.importjs: "(function(f) { " &
    "var h = f.contentWindow.innerHeight; return Array.from(f.contentDocument.querySelectorAll(" &
    "'.editor .cell i .fill, .editor .cell i b')).map(function(n) { " &
    "var r = n.getBoundingClientRect(); return r.bottom < 0 || r.top > h ? '' : [r.left, r.top, " &
    "r.width].map(function(x) { return x.toFixed(1); }).join(' ') + ' ' + n.textContent; })" &
    ".filter(Boolean).sort(); })(#)".}
  ## le stuzi .e le ni ganra .e le selci'a be ro tanxe .e ro cmene poi se viska ne'i le korbi
proc wordShownFramed(frame: JsObject, text = cstring("")): JsObject {.importjs:
    "(function(f, t) { " &
    "var h = f.contentWindow.innerHeight; " &
    "var far = function(n) { var r = n.getBoundingClientRect(); " &
    "return Math.abs(r.top - h / 2); }; " &
    "var inset = function(n) { return parseFloat(f.contentWindow.getComputedStyle(" &
    "n.closest('.unit')).paddingLeft); }; " &
    "return Array.from(f.contentDocument.querySelectorAll('.editor .w')).filter(function(n) { " &
    "var r = n.getBoundingClientRect(); return r.top > 60 && r.bottom < h && (t ? " &
    "n.textContent === t : r.left < 150 + inset(n) && n.textContent.length > 1); })" &
    ".sort(function(a, b) { return far(a) - far(b); })[0] || null; })(#, #)".}
  ## le valsi poi traji lo ka jibni le midju be le se viska ne'i le korbi
  ##   .i ri du `text` va'o lo nu `text` na kunti
  ##   .i ri ka'e pamoi pa linji
proc wordFirstFramed(frame: JsObject): JsObject {.importjs: "(function(f) { " &
    "var h = f.contentWindow.innerHeight, top = function(n) { " &
    "return n.getBoundingClientRect().top; }; " &
    "var all = Array.from(f.contentDocument.querySelectorAll('.editor .w')); " &
    "return all.find(function(n, k) { return k > 0 && top(n) > h / 3 && " &
    "n.closest('.unit') === all[k - 1].closest('.unit') && top(n) > top(all[k - 1]) + 10; }) " &
    "|| null; })(#)".}
  ## pa valsi poi se viska zi'e poi pamoi pa linji
  ##   .i pa valsi poi pamoi pa pagbu na se facki
  ##   .i se ki'u bo le stuzi be le valsi cu du le fanmo be le linji poi gapru
proc wordsDrawn(frame: JsObject): seq[JsObject] {.importjs: "Array.from(" &
    "#.contentDocument.querySelectorAll('.editor .w'))".}
  ## ro valsi poi se pixra ne'i le korbi
proc piecesDrawn(frame: JsObject): seq[int] {.importjs: "(function(d) { " &
    "return ['.editor .cell i', '.editor .cell i .fill'].map(function(s) { " &
    "return d.querySelectorAll(s).length; }); })(#.contentDocument)".}
  ## le klani be ro pagbu be lo linji be'o .e le klani be ro tanxe be ri
proc heightsFramed(frame: JsObject): seq[int] {.importjs: "(function(f) { " &
    "return Array.from(f.contentDocument.querySelectorAll('.editor .unit')).map(function(n) { " &
    "return Math.round(n.getBoundingClientRect().height); }); })(#)".}
  ## le ni clani be ro pagbu be le se ciska pe le korbi
proc caretedFramed(word: JsObject) {.importjs: "(function(n) { " &
    "var d = n.ownerDocument; d.defaultView.getSelection().collapse(" &
    "d.createTreeWalker(n, NodeFilter.SHOW_TEXT).nextNode(), 0); })(#)".}
  ## punji le korbi le krasi be `word` ta'i le samtci poi pa nu samcu'a cu rinka ke'a
proc caretedAfterFramed(word: JsObject) {.importjs: "(function(n) { " &
    "var s = n.ownerDocument.defaultView.getSelection(); s.selectAllChildren(n); " &
    "s.collapseToEnd(); })(#)".}
  ## punji le korbi le fanmo be `word` to `caretedFramed` toi
proc caretBackFramed(frame: JsObject) {.importjs: "(function(f) { " &
    "f.contentWindow.getSelection().modify('move', 'backward', 'character'); })(#)".}
  ## muvdu le korbi pa lerfu fi le prula'i
proc readsWatchedFramed(frame: JsObject) {.importjs: "(function(f) { " &
    "var w = f.contentWindow; if (!w.colReads) { var p = w.Element.prototype, " &
    "g = p.getBoundingClientRect; w.colReads = { on: false, words: new Set() }; " &
    "p.getBoundingClientRect = function() { if (w.colReads.on && this.classList.contains('col')) " &
    "w.colReads.words.add(this); return g.apply(this, arguments); }; } " &
    "w.colReads.words.clear(); w.colReads.on = true; })(#)".}
  ## cfari lo nu ralte ro valsi poi le papri pe le korbi cu tcidu le stuzi be ke'a
proc unitsReadFramed(frame: JsObject): seq[cstring] {.importjs: "(function(f) { " &
    "var w = f.contentWindow.colReads, units = new Set(); w.on = false; " &
    "w.words.forEach(function(n) { var u = n.closest('.unit'); if (u) units.add(u); }); " &
    "return Array.from(units).map(function(u) { return u.textContent; }); })(#)".}
  ## sisti lo nu ralte gi'e dunda le selci'a be ro pagbu poi vasru pa valsi poi se tcidu
proc unitsPlacedFramed(frame: JsObject): seq[(cstring, cstring)] {.importjs: "(function(f) { " &
    "return Array.from(f.contentDocument.querySelectorAll('.editor .unit:not(.off)'))" &
    ".map(function(u) { var at = u.getBoundingClientRect(); return { Field0: u.textContent, " &
    "Field1: Array.from(u.querySelectorAll('.w')).map(function(n) { " &
    "var r = n.getBoundingClientRect(); " &
    "return (r.left - at.left).toFixed(1) + ' ' + (r.top - at.top).toFixed(1); }).join() }; });" &
    " })(#)".}
  ## le selci'a be ro pagbu .e le stuzi be ro valsi be ri ne'i ri
proc caretDrawnFramed(frame: JsObject): float {.importjs: "(function(f) { " &
    "var s = f.contentWindow.getSelection(), n = s.focusNode, k = s.focusOffset; " &
    "s.modify('move', 'backward', 'lineboundary'); " &
    "var e = s.focusNode, r = (e.nodeType === 3 ? e.parentElement : e).getBoundingClientRect(); " &
    "s.collapse(n, k); return r.top; })(#)".}
  ## le gapru be le linji poi le samtci cu pixra le korbi bu'u ke'a ne'i le papri pe le korbi
  ##   .i le samtci cu muvdu le korbi le krasi be le linji poi se pixra
  ##   .i se ki'u bo ti cu facki pa korbi poi se pixra ne'i le linji poi gapru le valsi be ri
proc viewLowered(view: JsObject, top, height: float) {.importjs: "(function(w, t, h) { " &
    "var v = w.visualViewport; " &
    "Object.defineProperty(v, 'height', { value: h, configurable: true }); " &
    "Object.defineProperty(v, 'offsetTop', { value: t, configurable: true }); " &
    "v.dispatchEvent(new Event(t ? 'scroll' : 'resize')); })(#, #, #)".}
  ## `visualViewport` pe le korbi cu cusku le stuzi `top` .e le ni clani `height`
  ##   .i simsa pa nu pa jbobatke cu kalri
  ##   .i ki'u bo `headless Chromium` cu ponse no jbobatke
proc zoomed(view: JsObject, scale: float) {.importjs: "(function(w, s) { " &
    "Object.defineProperty(w.visualViewport, 'scale', { value: s, configurable: true }); " &
    "})(#, #)".}
  ## le korbi cu simsa pa se viska poi le prenu pu barda pixra ke'a ta'i lo degji
proc cutFramed(frame: JsObject): bool {.importjs: "(function(f) { " &
    "var d = f.contentDocument; return ['.side', '[id=lesson]'].some(function(s) { " &
    "var n = d.querySelector(s); return n.scrollHeight > n.clientHeight + 1 && " &
    "!/auto|scroll/.test(f.contentWindow.getComputedStyle(n).overflowY); }); })(#)".}
  ## jdice lo du'u le mlana cu mipri pa pagbu be le karda gi'e na se muvdu ne'i vo'a
proc inheritedFramed(frame: JsObject): cstring {.importjs: "(function(f) { " &
    "var s = f.contentWindow.getComputedStyle(f.contentDocument.querySelector('.editor')); " &
    "return ['--side', '--side-structure', '--view-top', '--view-foot'].map(function(n) { " &
    "return s.getPropertyValue(n); }).join('|'); })(#)".}
  ## ro namcu poi le mlana cu pilno ke'a gi'e klama le se ciska ji'a
  ##   .i pa nu cenba pa ri cu rinka lo nu le samtci cu jarco ro dacti be le se ciska za'u re'u
proc closesWatched(frame: JsObject) {.importjs: "(function(f) { var w = f.contentWindow; " &
    "w.closesSeen = new w.MutationObserver(function() {}); " &
    "w.closesSeen.observe(f.contentDocument.querySelector('.page'), { attributes: true, " &
    "attributeFilter: ['class'], attributeOldValue: true }); })(#)".}
  ## cfari lo nu kancu lo nu le mlana cu ganlo ne'i pa gunka ji'a
proc closesCounted(frame: JsObject): int {.importjs: "(function(f) { " &
    "var w = f.contentWindow, seen = w.closesSeen.takeRecords(); w.closesSeen.disconnect(); " &
    "return seen.filter(function(r) { return !/\\bsided\\b/.test(r.oldValue); }).length; })(#)".}
  ## sisti lo nu kancu gi'e dunda le klani
  ##   .i le cipra cu cpedu ri ne'i le gunka poi le mlana ka'e ganlo ca ke'a
proc coveredFramed(frame: JsObject): seq[int] {.importjs: "(function(f) { " &
    "var d = f.contentDocument, s = d.querySelector('.side').getBoundingClientRect(), " &
    "out = [0, 0]; d.querySelectorAll('.editor b, .editor .w').forEach(function(n) { " &
    "var r = n.getBoundingClientRect(), x = r.left + r.width / 2, y = r.top + r.height / 2; " &
    "if (!r.width || x <= s.left || x >= s.right || y <= s.top || y >= s.bottom) return; " &
    "var was = n.style.pointerEvents; n.style.pointerEvents = 'auto'; out[0]++; " &
    "if (!d.elementFromPoint(x, y).closest('.side')) out[1]++; " &
    "n.style.pointerEvents = was; }); return out; })(#)".}
  ## le klani be ro valsi .a ro cmene poi cnita le mlana ku'o .e le klani be ro ri poi se viska
  ##   .i pa valsi poi le gerna cu jmina ke'a cu gapru ro drata pagbu be le selci'a
  ##   .i ri cu cpacu no nu le pevycpu cu klama
  ##   .i se ki'u bo le cipra cu galfi `pointerEvents` ze'a lo nu ri cpedu le dacti
proc touchedFramed(
    frame: JsObject, name: cstring, y, y_screen: float, x_screen = 0.0, fingers = 1
) {.importjs: "(function(f, name, y, s, x, n) { var e = new Event(name, { bubbles: true }); " &
    "e.changedTouches = [{ clientX: 0, clientY: y, screenX: x, screenY: s }]; " &
    "e.touches = Array(name === 'touchend' ? 0 : n).fill(e.changedTouches[0]); " &
    "f.contentDocument.querySelector('.editor .flow').dispatchEvent(e); " &
    "})(#, #, #, #, #, #)".}
  ## pa degji cu pencu le se ciska
  ##   .i `y` cu stuzi ne'i le papri
  ##   .i `x_screen` .e `y_screen` cu stuzi ne'i le skami
  ##   .i `fingers` cu klani be ro degji poi ca'o pencu
proc caretLineFramed(frame: JsObject): float {.importjs: "(function(f) { " &
    "var n = f.contentWindow.getSelection().focusNode; " &
    "return n && n.nodeType === 3 ? n.parentElement.getBoundingClientRect().top : NaN; })(#)".}
  ## le gapru be le valsi pe le korbi ne'i le papri pe le korbi
proc wordHighFramed(frame: JsObject): cstring {.importjs: "(function(f) { " &
    "var d = f.contentDocument, h = d.querySelector('.bar').getBoundingClientRect().bottom; " &
    "var units = Array.from(d.querySelectorAll('.editor .unit')); " &
    "for (var u = 0; u < units.length; u++) { " &
    "if (units[u].getBoundingClientRect().bottom <= h) continue; " &
    "var w = Array.from(units[u].querySelectorAll('[data-w]')).find(function(n) { " &
    "return n.getBoundingClientRect().top >= h; }); " &
    "if (w) return u + ' ' + w.dataset.w; } return ''; })(#)".}
  ## le stuna'u be le pamoi valsi poi se viska ku'o .e le stuna'u be le pagbu be ri
proc wordHighTop(frame: JsObject, place: cstring): float {.importjs: "(function(f, p) { " &
    "var at = p.split(' '); " &
    "var n = f.contentDocument.querySelectorAll('.editor .unit')[Number(at[0])]" &
    ".querySelector('[data-w=\"' + at[1] + '\"]'); " &
    "return n ? n.getBoundingClientRect().top : NaN; })(#, #)".}
  ## le gapru be le valsi poi `wordHighFramed` pu cusku le stuna'u be ke'a
proc wordCoveredFramed(frame: JsObject): JsObject {.importjs: "(function(f) { " &
    "var d = f.contentDocument, x = d.querySelector('.side').offsetLeft; " &
    "return Array.from(d.querySelectorAll('.editor .w')).find(function(n) { " &
    "var r = n.getBoundingClientRect(); " &
    "return r.left > x && r.right < f.contentWindow.innerWidth; }) || null; })(#)".}
  ## pa valsi poi cnita le mlana
proc wordCutFramed(frame: JsObject): JsObject {.importjs: "(function(f) { " &
    "return Array.from(f.contentDocument.querySelectorAll('.editor .w')).find(function(n) { " &
    "var r = n.getBoundingClientRect(); return r.left < -4 && r.right > 4; }) || null; })(#)".}
  ## pa valsi poi le zunle korbi be le papri cu katna ke'a
proc wordBesideFramed(frame: JsObject): JsObject {.importjs: "(function(f) { " &
    "var d = f.contentDocument, x = d.querySelector('.side').offsetLeft - 16; " &
    "var right = function(n) { return n.getBoundingClientRect().right; }; " &
    "return Array.from(d.querySelectorAll('.editor .w')).filter(function(n) { " &
    "return right(n) < x; }).sort(function(a, b) { return right(b) - right(a); })[0]; })(#)".}
  ## le valsi poi traji lo ka jibni le mlana gi'e se viska
proc partsMarkedFramed(frame: JsObject) {.importjs: "(function(f) { " &
    "f.contentWindow.partsMarked = new Set(f.contentDocument.querySelectorAll(" &
    "'.editor .unit:not(.off)')); })(#)".}
  ## ralte ro dacti be lo pagbu poi se pixra pu lo nu cuxna to `partsAmissFramed` toi
proc partsAmissFramed(frame: JsObject): seq[int] {.importjs: "(function(f) { " &
    "var h = f.contentWindow.innerHeight, out = [0, 0, 0]; " &
    "var was = f.contentWindow.partsMarked; " &
    "f.contentDocument.querySelectorAll('.editor .unit').forEach(function(n) { " &
    "var r = n.getBoundingClientRect(), off = n.classList.contains('off'); " &
    "if (off && r.bottom > 0 && r.top < h) out[0]++; " &
    "if (!off && !was.has(n) && (r.bottom < -1.5 * h || r.top > 2.5 * h)) out[1]++; }); " &
    "f.contentDocument.querySelectorAll('.editor .chunk.far').forEach(function(n) { " &
    "var r = n.getBoundingClientRect(); if (r.bottom > -h && r.top < 2 * h) out[2]++; }); " &
    "return out; })(#)".}
  ## le klani be ro pagbu poi se viska gi'e na se pixra ku'o .e le klani be ro pagbu poi darno gi'e
  ##     se pixra ku'o .e le klani be ro girzu poi jibni gi'e se mipri
  ##   .i pa dacti poi `partsMarkedFramed` pu ralte ke'a na se kancu fi le darno
  ##   .i ki'u bo pa nu cuxna na pixra ri gi'e curmi lo nu ri stali
  ##   .i le ni darno cu zmadu `SCREENS_FIRST` gi'e cmalu `SCREENS_LOADED`
  ##   .i ki'u bo pa pagbu ka'e banro ca le cnino pixra
proc looksFramed(frame: JsObject, class_name: cstring): seq[int] {.importjs:
    "(function(f, name) { " &
    "var w = f.contentWindow, h = w.innerHeight, out = [0, 0, 0, 0]; " &
    "var n = w.getSelection().focusNode, held = n && n.parentElement.closest('.unit'); " &
    "f.contentDocument.querySelectorAll('.editor .unit').forEach(function(n) { " &
    "var r = n.getBoundingClientRect(); if (r.bottom <= 0 || r.top >= h) return; " &
    "if (/\\b(off|rest)\\b/.test(n.className)) out[2]++; " &
    "if (!w.partsMarked.has(n)) return; " &
    "var has = n.classList.contains(name); out[has ? 0 : 1]++; " &
    "if (n === held) out[3] = has ? 0 : 1; }); return out; })(#, #)".}
  ## le klani be ro pagbu poi se viska gi'e mipri le se jarco pe `class_name` ku'o .e le klani be ro
  ##     ri poi jarco ku'o .e le klani be ro ri poi kunti ku'o .e lo du'u xu kau le pagbu poi vasru
  ##     le korbi cu jarco
proc namesSeenFramed(frame: JsObject): seq[cstring] {.importjs: "(function(f) { " &
    "var w = f.contentWindow, h = w.innerHeight, out = ['']; " &
    "var n = w.getSelection().focusNode, held = n && n.parentElement.closest('.unit'); " &
    "var name = function(n) { return Array.from(n.querySelectorAll('.cell i b')).map(" &
    "function(b) { return Array.from(b.children).map(function(c) { return c.dataset.c; })" &
    ".join(''); }).join('|'); }; " &
    "w.partsMarked.forEach(function(n) { var r = n.getBoundingClientRect(); " &
    "if (n === held) out[0] = name(n); " &
    "else if (r.bottom > 0 && r.top < h) out.push(name(n)); }); return out; })(#)".}
  ## ro cmene be ro linji pe ro pagbu poi se viska
  ##   .i le pamoi cmima cu srana le pagbu poi vasru le korbi
  ##   .i pa pagbu poi `partsMarkedFramed` na pu ralte ke'a na se kancu
proc clockSteppedFramed(frame: JsObject, milliseconds: float) {.importjs: "(function(f, step) { " &
    "var clock = f.contentWindow.performance, at = clock.now(); " &
    "clock.now = function() { return at += step; }; })(#, #)".}
  ## ro nu tcidu le junla pe le korbi cu muvdu ri `milliseconds` to `IX.12` toi
  ##   .i se ki'u bo pa skami poi masno cu cpacu le mintu jalge
proc clockFreedFramed(frame: JsObject) {.importjs: "(delete #.contentWindow.performance.now)".}
  ## le junla pe le korbi cu xruti le samtci
proc restSeen(frame: JsObject, name: cstring): seq[int] {.importjs: "(function(f, name) { " &
    "var d = f.contentDocument, units = d.querySelectorAll('.editor .unit'); " &
    "var last = units[units.length - 1], rests = last.classList.contains('rest'); " &
    "var is_found = f.contentWindow.find(name, true, false, true) && " &
    "last.contains(f.contentWindow.getSelection().focusNode); " &
    "d.getElementById('editor').focus(); d.execCommand('selectAll'); " &
    "var s = f.contentWindow.getSelection().getRangeAt(0), r = d.createRange(); " &
    "r.selectNodeContents(last); r.setStart(s.endContainer, s.endOffset); " &
    "return [+rests, +is_found, r.toString().trim().length]; })(#, #)".}
  ## cusku lo du'u xu kau le romoi pagbu pe le korbi ca'o surla .e lo du'u xu kau pa nu sisku cu
  ##     facki `name` ne'i ri .e le klani be ro lerfu poi pa nu cuxna ro da na vasru ke'a
proc blanksWatched(frame: JsObject) {.importjs: "(function(f) { " &
    "var w = f.contentWindow, d = f.contentDocument, h = w.innerHeight, was = true; " &
    "w.blanksSeen = -1; w.blanksWatcher = new w.MutationObserver(function() { " &
    "var is_cut = d.querySelector('.page').classList.contains('cut'); " &
    "if (was && !is_cut) w.blanksSeen = Array.from(d.querySelectorAll('.editor .unit.off'))" &
    ".filter(function(n) { var r = n.getBoundingClientRect(); " &
    "return r.bottom > 0 && r.top < h; }).length; was = is_cut; }); " &
    "w.blanksWatcher.observe(d.querySelector('.page'), { attributes: true, " &
    "attributeFilter: ['class'] }); })(#)".}
  ## cfari lo nu kancu ro pagbu poi se viska gi'e na se pixra ca le fanmo be le gunka poi ro linji
  ##     cu banro ca ke'a
proc blanksSeen(frame: JsObject): int {.importjs: "(function(f) { var w = f.contentWindow; " &
    "w.blanksWatcher.disconnect(); return w.blanksSeen; })(#)".}
  ## sisti lo nu kancu gi'e dunda le klani .a li -1 va'o lo nu no linji cu banro
proc headFramed(frame: JsObject): float {.importjs: "(#.contentDocument" &
    ".querySelector('.bar').getBoundingClientRect().height)".}
  ## le ni clani be le linji poi gapru le selci'a
proc headAmissFramed(frame: JsObject): cstring {.importjs: "(function(f) { " &
    "var d = f.contentDocument, root = d.documentElement; " &
    "var place = function(n) { return n.getBoundingClientRect(); }; " &
    "var side = d.querySelector('.side'), brand = place(d.querySelector('.brand')); " &
    "var end = side.offsetWidth ? side.offsetLeft : root.clientWidth, last = 0; " &
    "if (root.scrollWidth > root.clientWidth) return 'page moves sideways'; " &
    "if (brand.width > 1) last = brand.right; " &
    "var counts = Array.from(d.querySelectorAll('.bar .count')); " &
    "for (var n of counts.filter(function(n) { return place(n).width > 1; })) { " &
    "var icon = place(n.querySelector('svg')); " &
    "var shown = Array.from(n.querySelectorAll('span')).filter(function(s) { " &
    "return place(s).width > 1; }); " &
    "if (icon.width < 14 || icon.left < last) return n.id + ' without room for its icon'; " &
    "if (shown.length !== 1) return n.id + ' shows ' + shown.length + ' texts'; " &
    "if (shown[0].scrollWidth > shown[0].clientWidth) return n.id + ' cuts its text'; " &
    "last = place(shown[0]).right; } " &
    "var menu = place(d.querySelector('.bar .find')); " &
    "if (menu.left < last || menu.right > end) return 'menu without room'; " &
    "var notice = d.querySelector('.bar .notice'), at = place(notice); " &
    "if (notice.textContent && (at.left < 0 || at.right > end || " &
    "at.top < place(d.querySelector('.bar')).bottom)) return 'notice over header or sidebar'; " &
    "return ''; })(#)".}
  ## le srera be le linji poi gapru le se ciska
  ##   .i ro sinxa .e ro namcu cu mulno gi'e gapru no drata
  ##   .i le notci cu dizlo le linji
proc caretFreedFramed(frame: JsObject) {.importjs: "(function(f) { " &
    "f.contentWindow.getSelection().removeAllRanges(); " &
    "f.contentDocument.activeElement.blur(); })(#)".}
  ## vimcu le korbi le se ciska ta'i lo nu samcu'a lo bartu be ri
proc caretLastFramed(frame: JsObject) {.importjs: "(function(f) { " &
    "var s = f.contentWindow.getSelection(); " &
    "s.selectAllChildren(f.contentDocument.querySelector('.editor')); s.collapseToEnd(); })(#)".}
  ## punji le korbi le fanmo be le selci'a mu'a lo nu fukpi ri le papri
proc indentsFramed(frame: JsObject): seq[seq[float]] {.importjs: "(function(f) { " &
    "var d = f.contentDocument, e = d.querySelector('.editor').getBoundingClientRect().left; " &
    "var n = parseFloat(d.querySelector('.editor .flow').style" &
    ".getPropertyValue('--step-latin')); " &
    "return Array.from(d.querySelectorAll('.editor .unit')).map(function(u) { var lines = []; " &
    "u.querySelectorAll('[data-s]').forEach(function(h) { " &
    "var k = h.textContent.search(/\\S/), t = h.firstChild; if (k < 0 || !t) return; " &
    "var r = d.createRange(); r.setStart(t, k); r.setEnd(t, k + 1); r = r.getClientRects()[0]; " &
    "if (!lines.length || r.top - lines[lines.length - 1][0] > 10) lines.push([r.top, r.left]); " &
    "}); return lines.map(function(l) { return Math.round((l[1] - e) / n * 10) / 10; }); }); " &
    "})(#)".}
  ## le krasi be ro linji be ro pagbu ta'i lo klani be lo kunti stuzi
proc railsFramed(frame: JsObject): seq[seq[float]] {.importjs: "(function(f) { " &
    "var d = f.contentDocument, out = []; " &
    "var e = d.querySelector('.editor').getBoundingClientRect(); " &
    "d.querySelectorAll('.editor .unit').forEach(function(u, at) { " &
    "var words = Array.from(u.querySelectorAll('.w')).map(function(n) { " &
    "return n.getBoundingClientRect().left; }); " &
    "var names = Array.from(u.querySelectorAll('.cell i b')).map(function(n) { " &
    "return n.getBoundingClientRect().left; }); " &
    "u.querySelectorAll('.rails i').forEach(function(n) { var r = n.getBoundingClientRect(); " &
    "var p = u.querySelector('.cell i[data-b=\"' + n.dataset.b + '\"]'); " &
    "p = p ? p.getBoundingClientRect() : { top: NaN }; " &
    "var turn = ['down', 'right', 'resumed'].findIndex(function(c) { " &
    "return n.classList.contains(c); }) + 1; " &
    "var w = n.classList.contains('thin') ? 2 : 3, x = turn === 1 ? r.right - w : r.left; " &
    "out.push([+n.dataset.b, turn, at, x - e.left, r.top, r.bottom, " &
    "Math.min.apply(null, words) - e.left, p.top, w, " &
    "Math.min.apply(null, names) - x - w]); }); }); return out; })(#)".}
  ## ro linji poi jibni le zunle be pa pagbu be'o ta'i le porsi be le selci'a
  ##   .i ro ri cu ponse le stuna'u be le linji .e le nu ri carna .e le stuna'u be le pagbu
  ##       .e le zunle .e le gapru .e le cnita be ri
  ##   .i ji'a ri ponse le zunle be ro valsi pe le pagbu .e le gapru be le mintu linji poi cnita lo
  ##       valsi .e le ni ganra be ri .e le ni ro cmene ne'i le pagbu cu bavla'i ri
proc blocksFramed(frame: JsObject): seq[cstring] {.importjs: "(function(f) { " &
    "return Array.from(f.contentDocument.querySelectorAll('.editor .unit')).map(function(u) { " &
    "var words = Array.from(u.querySelectorAll('.w')).map(function(n) { " &
    "return n.textContent; }); " &
    "var rails = Array.from(u.querySelectorAll('.rails i')).map(function(n) { " &
    "return { down: '↓', resumed: ':', right: '→' }[n.classList[n.classList.length - 1]] || '|'; " &
    "}); " &
    "return (words.join(' ') + ' ' + rails.join('')).trim(); }).filter(Boolean); })(#)".}
  ## le valsi .e le linji poi jibni le zunle be ro pagbu to `TEXTS_BLOCK` toi
proc partsSeenFramed(frame: JsObject): seq[cstring] {.importjs: "(function(f) { " &
    "var h = f.contentWindow.innerHeight, out = []; " &
    "f.contentDocument.querySelectorAll('.editor .unit').forEach(function(u) { " &
    "var r = u.getBoundingClientRect(); if (r.bottom <= 0 || r.top >= h) return; " &
    "var of = function(n) { return [n.tagName, n.className, n.textContent, " &
    "n.style.cssText].join('~'); }; " &
    "out.push([Math.round(r.height), u.className, u.style.cssText].join('~') + " &
    "Array.from(u.querySelectorAll('.w, .cell i, .cell i b, .rails i')).map(of).join('|')); }); " &
    "return out; })(#)".}
  ## ro datni poi galfi le ka se viska be ro pagbu poi se viska
proc quotesSeenFramed(frame: JsObject): seq[int] {.importjs: "(function(f) { " &
    "var h = f.contentWindow.innerHeight, out = [0, 0, 0]; " &
    "f.contentDocument.querySelectorAll('.editor .unit').forEach(function(u) { " &
    "var r = u.getBoundingClientRect(); if (r.bottom <= 0 || r.top >= h) return; " &
    "if (/\\b(off|rest)\\b/.test(u.className)) { out[2]++; return; } " &
    "var words = Array.from(u.querySelectorAll('.w')).map(function(n) { " &
    "return n.textContent; }); if (!words.includes('lu')) return; " &
    "out[words.length === 1 ? 0 : 1]++; }); return out; })(#)".}
  ## le klani be ro zo lu poi se viska gi'e ponse pa pagbu po'o ku'o .e le klani be ro drata zo lu
  ##     poi se viska ku'o .e le klani be ro pagbu poi se viska gi'e kunti
proc framesWatched(frame: JsObject) {.importjs: "(function(f) { " &
    "var w = f.contentWindow, d = f.contentDocument, ask = w.requestAnimationFrame; " &
    "var look = function() { return Array.from(d.querySelectorAll('.editor .unit'))" &
    ".map(function(u) { return u.className + u.childElementCount; }).join(); }; " &
    "var step = Object.keys(w).find(function(n) { return n.startsWith('unitsLoaded_'); }); " &
    "var load = w[step], is_framed = false; w.WATCHED = { frames: 0, changed: 0, framed: 0, " &
    "apart: 0, free: function() { w.requestAnimationFrame = ask; w[step] = load; } }; " &
    "w[step] = function(flow) { w.WATCHED[is_framed ? 'framed' : 'apart']++; load(flow); }; " &
    "w.requestAnimationFrame = function(run) { return ask.call(w, function(t) { " &
    "var was = look(); is_framed = true; run(t); is_framed = false; w.WATCHED.frames++; " &
    "if (look() !== was) w.WATCHED.changed++; }); }; })(#)".}
  ## kancu ro nu pixra .e ro nu pixra poi le gunka be ke'a cu galfi su'o pagbu .e ro nu gunka poi
  ##     cmima pa nu pixra .e ro drata nu gunka to `unitsLoaded` toi
  ##   .i pa nu gunka cu ka'e zbasu pa pagbu poi na se jarco
  ##   .i se ki'u bo lo nu tcidu le pagbu po'o na banzu
proc framesFreed(frame: JsObject): seq[int] {.importjs: "(function(f) { " &
    "var w = f.contentWindow.WATCHED; w.free(); " &
    "return [w.frames, w.changed, w.framed, w.apart]; })(#)".}
  ## dunda vo namcu pe `framesWatched` gi'e fanmo ri
proc railsLitFramed(frame: JsObject): seq[int] {.importjs: "(function(f) { " &
    "var d = f.contentDocument, lit = {}, out = [0, 0, 0]; " &
    "d.querySelectorAll('.editor .unit i[data-b]').forEach(function(n) { " &
    "var b = n.dataset.b, is_lit = n.classList.contains('hl'); " &
    "lit[b] = lit[b] || [0, 0, 0]; lit[b][is_lit ? 1 : 0]++; if (n.closest('.rails')) " &
    "lit[b][2]++; }); for (var b in lit) { if (!lit[b][2]) continue; out[0]++; " &
    "if (lit[b][1]) out[1]++; if (lit[b][0] && lit[b][1]) out[2]++; } return out; })(#)".}
  ## le klani be ro linji poi pagbu be ke'a cu jibni le zunle .e le klani be ri poi se cuxna .e le
  ##     klani be ri poi pa pagbu be ke'a po'o cu se cuxna
proc namesRunningFramed(frame: JsObject): seq[(cstring, float, float)]
    {.importjs: "(function(f) { var d = f.contentDocument, out = []; " &
    "var edge = d.querySelector('.editor .flow').getBoundingClientRect().right; " &
    "d.querySelectorAll('.editor .cell i:has(> .more.e):has(> b)').forEach(function(n) { " &
    "var dots = n.querySelector('.more.e').getBoundingClientRect(); if (!dots.width) return; " &
    "var letters = Array.from(n.querySelectorAll('b span[data-c]')).filter(function(s) { " &
    "return s.dataset.c; }); if (!letters.length) return; " &
    "out.push({ Field0: letters.map(function(s) { return s.dataset.c; }).join(''), " &
    "Field1: dots.left - Math.max.apply(null, letters.map(function(s) { " &
    "return s.getBoundingClientRect().right; })), Field2: edge - dots.right }); }); " &
    "return out; })(#)".}
  ## le cmene be ro linji poi le bavla'i linji be lo selci'a cu vasru ke'a ku'o .e le ni ri darno le
  ##     sferi .e le ni le sferi cu darno le pritu be le se ciska
proc namesRestFramed(frame: JsObject): seq[cstring] {.importjs: "(function(f) { return " &
    "Array.from(f.contentDocument.querySelectorAll('.editor .cell i b')).map(function(b) { " &
    "return Array.from(b.children).map(function(c) { return c.dataset.c || ''; }).join(''); }); " &
    "})(#)".}
  ## ro cmene be ro linji
proc pressedAmissFramed(frame: JsObject): seq[cstring] {.importjs: "(function(f) { " &
    "var d = f.contentDocument, out = []; var at = function(n, x, y) { " &
    "var e = d.elementFromPoint(x, y); e = e && e.closest('[data-w],[data-b]'); " &
    "if (!e || e.dataset.w !== n.dataset.w || e.dataset.b !== n.dataset.b) " &
    "out.push(n.className + ' ' + (n.dataset.b || n.textContent)); }; " &
    "d.querySelectorAll('.editor .rails i, .editor .w').forEach(function(n) { " &
    "n.scrollIntoView({ block: 'center' }); var r = n.getBoundingClientRect(); " &
    "at(n, n.classList.contains('down') ? r.right - 1.5 : r.left + 1.5, r.top + r.height / 2); " &
    "}); return out; })(#)".}
  ## ro linji poi jibni le zunle .e ro valsi poi pa nu samcu'a ri cu cuxna pa drata
  ##   .i le samtci cu jdice le dacti poi pa nu samcu'a cu pencu ke'a
proc railFramed(frame: JsObject, n: int): JsObject
    {.importjs: "#.contentDocument.querySelectorAll('.editor .rails i')[#]".}
  ## pa linji poi jibni le zunle be pa pagbu ta'i le stuna'u
proc stepFramed(frame: JsObject): float {.importjs: "parseFloat(#.contentDocument" &
    ".querySelector('.editor .flow').style.getPropertyValue('--step-latin'))".}
  ## le ni pa kunti stuzi pe le krasi be pa linji cu ganra ta'i `px`
proc caretSidesFramed(frame: JsObject): seq[int] {.importjs: "(function(f) { " &
    "var s = f.contentWindow.getSelection(), r = s.getRangeAt(0).getBoundingClientRect(); " &
    "var n = s.focusNode, e = f.contentDocument.getElementById('editor'); " &
    "if (!r.height) r = (n.nodeType === 3 ? n.parentElement : n).getBoundingClientRect(); " &
    "var b = e.getBoundingClientRect(); " &
    "return [r.left - b.left, b.right - r.right, e.scrollLeft].map(Math.round); })(#)".}
  ## le ni le korbi cu darno le zunle .e le pritu be le se ciska .e le ni le se ciska cu muvdu
proc unitsHoldFramed(frame: JsObject): seq[seq[bool]] {.importjs: "(function(f) { " &
    "var w = f.contentWindow; return Array.from(f.contentDocument.querySelectorAll(" &
    "'.editor .unit:not(.off)')).map(function(u) { var b = u.getBoundingClientRect(); " &
    "return [Array.from(u.querySelectorAll('.w')).every(function(n) { " &
    "return n.getBoundingClientRect().right <= b.right + 0.5; }), " &
    "w.getComputedStyle(u).contain === 'content']; }); })(#)".}
  ## lo du'u ro valsi be pa pagbu cu zvati ri kei .e lo du'u le javni pe le pagbu cu katna le
  ##     se vasru be ri
proc composedFramed(frame: JsObject, text: cstring) {.importjs: "(function(f, t) { " &
    "var w = f.contentWindow, s = w.getSelection(), n = s.focusNode; " &
    "n.appendData(t); s.collapse(n, n.length); n.parentElement.dispatchEvent(new w.InputEvent(" &
    "'input', { inputType: 'insertCompositionText', isComposing: true, bubbles: true })); " &
    "})(#, #)".}
  ## jmina `text` le valsi poi le korbi cu zvati ke'a ta'i lo samtci poi jorne lo lerfu
proc wakesWatched(frame: JsObject, words: int) {.importjs: "(function(f, most) { " &
    "var w = f.contentWindow, e = f.contentDocument.querySelector('.editor'); " &
    "var h = w.innerHeight, seen = w.wakesSeen = { counts: [0, 0] }; " &
    "var at = function(u) { return u.getBoundingClientRect(); }; " &
    "var isHeavy = function(u) { return u.querySelectorAll('.w').length > most; }; " &
    "var isRest = function(u) { return u.classList.contains('rest'); }; " &
    "seen.observer = new w.MutationObserver(function(list) { " &
    "var inner = new Set(), olds = new Map(), added = new Set(); " &
    "list.forEach(function(m) { m.addedNodes.forEach(function(n) { " &
    "if (n.nodeType === 1 && n.matches('.unit:not(.off)') && n.isConnected) added.add(n); }); " &
    "var n = m.target.nodeType === 1 ? m.target : m.target.parentElement, " &
    "u = n && n.closest('.unit'); if (!u) return; " &
    "if (m.type !== 'attributes' || n !== u) inner.add(u); " &
    "else if (m.attributeName === 'class' && !olds.has(u)) olds.set(u, m.oldValue || ''); }); " &
    "olds.forEach(function(was, u) { if (added.has(u) || !isHeavy(u) || isRest(u) || " &
    "!/\\brest\\b/.test(was) || (at(u).bottom > 0 && at(u).top < h)) return; " &
    "seen.counts[0] += 1; if (inner.has(u)) seen.counts[1] += 1; }); }); " &
    "seen.observer.observe(e, { attributeOldValue: true, attributes: true, childList: true, " &
    "subtree: true }); })(#, #)".}
  ## cfari lo nu zgana ro pagbu poi vasru za'u `words` valsi
  ##   .i pa nu zgana cu fasnu ba ro gunka
proc wakesCounted(frame: JsObject): seq[int] {.importjs: "(function(f) { " &
    "var s = f.contentWindow.wakesSeen; s.observer.disconnect(); return s.counts; })(#)".}
  ## sisti lo nu zgana gi'e dunda re klani
  ##   .i le pamoi cu kancu ro pagbu poi sisti lo nu surla gi'e na se viska
  ##   .i le remoi cu kancu ro ri poi lo tanxe .a lo cmene be ke'a cu cenba ca le mintu gunka
proc wordClearFramed(frame: JsObject): JsObject {.importjs: "(function(f) { " &
    "var d = f.contentDocument, x = d.querySelector('.side').offsetLeft; " &
    "return Array.from(d.querySelectorAll('.editor .w')).find(function(n) { " &
    "var r = n.getBoundingClientRect(); " &
    "return r.left > 20 && r.right < x - 20; }) || null; })(#)".}
  ## pa valsi poi mulno lo ka zvati le zunle be le mlana
proc thumbed(view: JsObject, is_on: bool) {.importjs: "(function(w, on) { " &
    "w.mediaReal = w.mediaReal || w.matchMedia; w.matchMedia = !on ? w.mediaReal : " &
    "function(q) { return q.indexOf('hover: none') >= 0 ? { matches: true } : " &
    "w.mediaReal(q); }; })(#, #)".}
  ## le korbi cu simsa pa fonxa poi lo degji cu jitro ke'a va'o lo nu `is_on` cu jetnu


proc searched(input: JsObject, text: cstring) =
  ## ciska le se sisku gi'e na denpa lo nu le lerfu cu se pixra
  ##   .i `suite_writing.nim` cu cipra le nu denpa
  input.lettered(text)
  soughtNow()


proc hovered(node: JsObject) = node.crossed("mouse")
  ## rinka lo nu le pevycpu cu zvati le dacti
proc touched(node: JsObject) = node.crossed("touch")
  ## rinka lo nu pa degji cu pencu le dacti
  ##   .i `Chromium` cu na samcu'a va'o lo nu le papri cu cenba ca lo nu le degji cu klama


proc worksListed(): seq[cstring] {.importjs: "Array.from(document.getElementById(" &
  "'frames-tasks').querySelectorAll('tbody tr'), function(r) { " &
  "return r.getAttribute('data-task'); })".}
  ## le klesi be ro linji be le liste be lo nu gunka ta'i le porsi
proc madeListed(row: cstring): seq[float] {.importjs: "(function(r) { " &
  "var t = document.getElementById('frames-made'); return Array.from(t ? " &
  "t.querySelectorAll('tr[data-' + r + '] td:not(:first-child)') : [], function(d) { " &
  "return +d.textContent; }); })(#)".}
  ## le se zbasu pe pa linji be le liste be lo se zbasu
proc madeKnown() =
  ## zbasu lo dacti be le papri .e lo nu fukpi poi `COUNT_KNOWN` cu klani ke'a
  ##   .i ro liste poi `LISTS_KNOWN` cu vasru ke'a cu ponse re namcu
  ##   .i se ki'u bo pa nu kancu poi kancu ro namcu ji'a cu cusku lo klani poi mutce zmadu
  var copied = LISTS_KNOWN
  copied[0][0] = -1
  doAssert LISTS_KNOWN[0][0] == 1
  for k in 0..<COUNT_KNOWN: discard DOCUMENT.createElement("i")
proc plainKept() {.importjs:
  "(function() { window.plainHeld = [nimCopy, document.createElement]; })()".}
  ## ralte le fancu poi fukpi .e le fancu poi zbasu lo dacti be le papri
proc isPlain(): bool {.importjs: "(nimCopy === window.plainHeld[0] && " &
  "document.createElement === window.plainHeld[1] && !document.hasOwnProperty('createElement'))".}
  ## jdice lo du'u le papri cu pilno le mintu re fancu
proc partsGrown(selector: cstring): float {.importjs: "(function(s) { var n = 0; " &
  "document.querySelectorAll(s + ' .frames-bar > i').forEach(function(i) { " &
  "if (!i.hidden) n += +i.style.flexGrow || 0; }); return n; })(#)".}
  ## le sumji be le ni ganra be ro pagbu poi se viska be le linji `selector`
proc stackedOutside(): seq[int] {.importjs: "(function() { var n = 0, out = 0; " &
  "document.getElementById('editor').querySelectorAll('.unit *').forEach(function(e) { " &
  "if (getComputedStyle(e).position === 'static') return; n++; " &
  "var s = getComputedStyle(e.closest('.unit')); " &
  "if (s.isolation !== 'isolate' && !/paint|strict|content/.test(s.contain)) out++; }); " &
  "return [n, out]; })()".}
  ## le klani be ro dacti poi stuzi ne'i pa pagbu .e le klani be ro ri poi le pagbu na sepli
proc piecesLayered(): seq[int] {.importjs: "(function() { var n = 0, out = 0; " &
  "document.getElementById('editor').querySelectorAll('.cell i').forEach(function(e) { n++; " &
  "var s = getComputedStyle(e, '::before'); " &
  "if (s.content !== 'none' && s.position !== 'static') out++; }); return [n, out]; })()".}
  ## le klani be ro pagbu be lo linji .e le klani be ro ri poi ponse pa dacti poi stuzi
proc rowsPositioned(): seq[int] {.importjs: "(function() { var editor = " &
  "document.getElementById('editor'), r = [0, 0, 0, 0, 0]; " &
  "var placed = function(e) { return getComputedStyle(e).position !== 'static'; }; " &
  "editor.querySelectorAll('.ann').forEach(function(e) { r[0]++; " &
  "if (Array.from(e.children).some(function(n) { return n.tagName !== 'I'; }) || " &
  "['::before', '::after'].some(function(n) { var s = getComputedStyle(e, n); " &
  "return s.content !== 'none' && s.position !== 'static'; })) r[1]++; }); " &
  "editor.querySelectorAll('.cell i').forEach(function(e) { var is_host = " &
  "!!e.querySelector(':scope > .fill, :scope > .more, :scope > b'); if (is_host) r[2]++; " &
  "if (placed(e) !== is_host) r[3]++; if (is_host && placed(e)) r[4]++; }); return r; })()".}
  ## le klani be ro valsi .e ro ri poi le selma'o .a le glico valsi be ke'a cu ponse pa dacti
  ##     gi'a stuzi ku'o .e ro pagbu poi vasru lo cmene
  ##   .i ji'a le klani be ro pagbu poi stuzi ki'u no da .e ro pagbu poi vasru gi'e stuzi
proc drawnBeside(node: JsObject, part: cstring): cstring
    {.importjs: "getComputedStyle(#, #).content".}
  ## le lerpoi poi `CSS` cu pixra ke'a ne'i `part` pe pa dacti to `none` va'o lo nu ri mipri toi
  ##   .i lo datni pe pa dacti cu na jarco lo du'u `CSS` cu pixra ri
proc elementsWord(): int {.importjs: "Math.max.apply(null, Array.from(" &
  "document.querySelectorAll('[id=editor] .col:has(> .w)')).map(function(n) { " &
  "return 1 + Array.from(n.querySelectorAll('*')).filter(function(e) { " &
  "return !e.closest('[data-b]'); }).length; }))".}
  ## le traji klani be lo dacti be pa valsi .e le kunti stuzi poi bavla'i ri
  ##   .i lo dacti be lo linji cu na se kancu
proc unitsShared(): seq[int] {.importjs: "(function() { var r = [0, 0]; " &
  "document.querySelectorAll('[id=editor] .unit').forEach(function(u) { " &
  "var names = Array.from(u.style).filter(function(p) { return p.indexOf('--') === 0; }); " &
  "var w = u.querySelector('.cell'); if (!names.length || !w) return; r[0]++; " &
  "var c = getComputedStyle(w); " &
  "if (names.some(function(p) { return c.getPropertyValue(p) !== ''; })) r[1]++; }); " &
  "return r; })()".}
  ## le klani be lo pagbu poi ponse lo namcu .e le klani be lo pagbu poi pa valsi cu cpacu ke'a
proc inked(selector: cstring): int {.importjs: "(function(s) { var c = " &
  "document.querySelector(s); if (!c || !c.width || !c.height) return 0; var d = " &
  "c.getContext('2d').getImageData(0, 0, c.width, c.height).data, n = 0; " &
  "for (var k = 3; k < d.length; k += 4) if (d[k] > 0) n += 1; return n; })(#)".}
  ## le klani be lo pixra pagbu poi na kunti ne'i le pixra tanxe poi mapti `selector`


proc pressed(selector: cstring): bool =
  ## samcu'a le pamoi dacti poi mapti `selector` gi'e jdice lo du'u le dacti cu zasti
  let node = DOCUMENT.querySelector(selector)
  if node.isNull: return false
  discard node.click()
  true


proc chosenKey(): string =
  ## le valsi .a le linji poi le ctuca cu skicu ke'a ta'i zoi gy. w3 .gy. .a zoi gy. b5 .gy.
  let head = DOCUMENT.querySelector("#lesson [data-chosen]")
  if head.isNull: "" else: $head.getAttribute("data-chosen").to(cstring)


proc shown(selector: cstring): string =
  ## le selci'a pe le pamoi dacti poi mapti `selector`
  let node = DOCUMENT.querySelector(selector)
  if node.isNull: "" else: $node.textContent.to(cstring)


proc shownAll(selector: cstring): seq[string] =
  ## le selci'a pe ro dacti poi mapti `selector` ta'i le porsi
  for node in queryAll(selector): result.add $node.textContent.to(cstring)


proc attributed(selector, name: cstring): string =
  ## le ckaji po'u `name` pe le pamoi dacti poi mapti `selector`
  let node = DOCUMENT.querySelector(selector)
  if node.isNull or node.getAttribute(name).isNull: "" else: $node.getAttribute(name).to(cstring)


proc languagesAmiss(code: cstring): cstring {.importjs: "(function(c) { " &
    "return [document.documentElement].concat(Array.from(document.querySelectorAll(" &
    "'[data-caption], [aria-label], [title]:not([data-work]):not([data-setting=language]), " &
    "[placeholder], .count span'))).filter(" &
    "function(n) { return (n.closest('[lang]') || n).lang !== c; })" &
    ".map(function(n) { return n.id || n.dataset.caption || n.dataset.label || n.tagName; })" &
    ".join(', '); })(#)".}
  ## ro dacti poi vasru pa cmene gi'e na cusku le bangu `code` ta'i `lang` to `XIII.6` toi
  ##   .i ji'a ro ckaji poi pa prenu cu tcidu ke'a cu se cipra
  ##   .i ku'i le krasi be pa selfi'i cu glico ne'i ro bangu to `bookTested` toi
  ##   .i ji'a le re batke pe le bangu cu ponse le bangu be vo'a gi'e cusku pa batke po'o


proc languageHeld(selector: cstring): string =
  ## le bangu pe le pamoi dacti poi mapti `selector` ja'i le ckaji po'u `lang` poi lidne ke'a
  let node = DOCUMENT.querySelector(selector)
  if node.isNull: return ""
  let held = node.closest("[lang]")
  if held.isNull: "" else: $held.getAttribute("lang").to(cstring)


proc languageShown(): Language = languageFirst(attributed(".page", "lang"), [])
  ## le ca bangu be le papri


proc rowHeld(): string = attributed("#palette-list [aria-selected=\"true\"]", "data-row")
  ## le cmene be le linji poi se cuxna ne'i le liste be lo se zukte


proc focusedAction(): string =
  ## le se zukte pe le batke poi ponse le cuxna pe le skami .a le cmene be le dacti
  let node = DOCUMENT.activeElement
  if node.isNull: return ""
  let action = node.getAttribute("data-action")
  if action.isNull: "#" & $node.id.to(cstring) else: $action.to(cstring)


proc namesDrawn(): seq[string] =
  ## ro cmene poi le linji cu ponse ke'a ne'i le se ciska
  for node in queryAll("#editor [data-b][data-n]"):
    let name = $node.getAttribute("data-n").to(cstring)
    if name notin result: result.add name


proc labelsShown(): seq[string] =
  ## ro cmene poi le papri cu jarco ke'a ne'i le se ciska ca lo nu no da cu se cuxna
  for node in queryAll("#editor .cell i b"):
    var name = ""
    for letter in node.children.to(seq[JsObject]):
      name.add $letter.getAttribute("data-c").to(cstring)
    if name notin result: result.add name


proc chosenSpan(): (int, int) =
  ## dunda le pamoi .e le romoi valsi pe le se cuxna
  ##   .i ro le namcu cu du li -1 va'o lo nu no da cu se cuxna
  let key = chosenKey()
  if key.len == 0: return (-1, -1)
  let index = parseInt(key[1 .. ^1])
  if key[0] == 'w': (index, index) else: (current().bars[index].first, current().bars[index].last)


proc labelAt(bar: int): string =
  ## dunda le cmene poi le se ciska cu jarco ke'a fi le linji `bar`
  attributed(cstring("#editor [data-b=\"" & $bar & "\"][data-n]"), "data-n")


proc labelChosen(bar: int): string =
  ## dunda le cmene poi le linji `bar` cu jarco ke'a ca lo nu ri se cuxna to `#1256` toi
  ##   .i `data-n` va'o lo nu le linji cu ponse no `data-f`
  let chosen = attributed(cstring("#editor [data-b=\"" & $bar & "\"][data-n]"), "data-f")
  if chosen.len > 0: chosen else: labelAt(bar)


proc labelsFitted(bar: int): seq[string] =
  ## dunda ro cmene poi le linji `bar` cu troci ke'a ca lo nu no da cu se cuxna to `#1256` toi
  ##   .i lo kunti liste va'o lo nu le linji cu ponse no `data-x`
  let forms = attributed(cstring("#editor [data-b=\"" & $bar & "\"][data-n]"), "data-x")
  if forms.len == 0: @[] else: forms.split('\n')


func isDotted(label: string): bool =
  ## jdice lo du'u le romoi valsi be `label` cu sinxa ro stuzi be pa selbri mu'u `●●○`
  let last = label.split(' ')[^1]
  last.len > 0 and last.replace(DOT_FILLED, "").replace(DOT_UNSAID, "").len == 0


func selbriFirst(model: Model, bridi: int): Option[int] =
  ## dunda le pamoi selbri pe le bridi `bridi` noi le bridi cu jarco le stuzi be ke'a to `#1256` toi
  for k, other in model.bars:
    if Category(other.category) notin {Category.Selbri, Category.Tanru}: continue
    let parent = other.parent
    if parent == bridi or (parent >= 0 and model.bars[parent].parent == bridi and
        Category(model.bars[parent].category) == Category.Tail): return some(k)


func isShownAbove(model: Model, bar: int): bool =
  ## jdice lo du'u pa bridi cu jarco le stuzi be le selbri .a le tertau `bar` to `#1256` toi
  ##   .i pa bridi cu jarco le stuzi be le pamoi selbri be vo'a po'o
  ##   .i le tertau cu romoi pagbu be le tanru
  var selbri = bar
  if Category(model.bars[bar].category) == Category.Unit:
    selbri = model.bars[bar].parent
    if selbri < 0: return false
    for other in model.bars:
      if other.parent == selbri and Category(other.category) == Category.Unit and
          other.first > model.bars[bar].first: return false
  var bridi = model.bars[selbri].parent
  if bridi >= 0 and Category(model.bars[bridi].category) == Category.Tail:
    bridi = model.bars[bridi].parent
  bridi >= 0 and Category(model.bars[bridi].category) == Category.Bridi and
      model.selbriFirst(bridi) == some(selbri)


func textBar(model: Model, bar: int): string =
  ## dunda ro valsi pe le linji `bar` ta'i le porsi
  for i in model.bars[bar].first..min(model.bars[bar].last, model.words.high):
    if result.len > 0: result.add ' '
    result.add $model.words[i].spoken


func numbersNameless(model: Model, bar: int): seq[string] =
  ## dunda ro namcu be lo stuzi poi ke'a se zvati pa sumti ne'i le bridi be le linji `bar` gi'e
  ##     ponse no glico cmene to `names.nim` toi
  ##   .i mu'u `1` pe zo du
  var bridi = bar
  while bridi >= 0 and Category(model.bars[bridi].category) != Category.Bridi:
    bridi = model.bars[bridi].parent
  let span = if bridi >= 0: model.bars[bridi].first..model.bars[bridi].last
    else: 0..model.words.high
  for found in model.places:
    if found.first notin span or found.last notin span: continue
    if namePlace($model.words[found.head].spoken, found.place).isSome: continue
    if $found.position notin result: result.add $found.position


func headBefore(model: Model, bar, last: int): Option[int] =
  ## dunda le romoi brivla pe le linji `bar` poi lidne le valsi `last`
  for i in model.bars[bar].first ..< last:
    if $model.words[i].gloss == "BRIVLA": result = some(i)


func paragraphsLong(): seq[string] =
  ## dunda le selci'a be ro ju'agri pe `PARAGRAPHS_LONG`
  for (article, index) in PARAGRAPHS_LONG:
    for paragraph in PARAGRAPHS_WIKIPEDIA:
      if paragraph.article == article and paragraph.index == index: result.add paragraph.text


func textLong(): string = (paragraphsLong() & paragraphsLong()).join(" ")
  ## dunda pa ju'agri poi vasru re roi ro ju'agri pe `PARAGRAPHS_LONG`
  ##   .i re pagbu pe ro cipra cu pixra ri


proc wordAt(text: string): int =
  ## le valsi pe le se tcidu poi du `text`
  result = -1
  for k, word in current().words:
    if $word.text == text: return k


proc barsHolding(word: int): string =
  ## liste ro linji poi vasru le valsi `word` gi'e se fendi lo kunti
  result = " "
  for k, bar in current().bars:
    if bar.first <= word and word <= bar.last: result.add $k & " "


func unread(text: string): Model =
  ## `text` va'o lo nu le papri cu ponse no se tcidu be ri
  ##   .i le papri cu cpedu lo nu tcidu ro ju'agri poi na se tcidu
  ##   .i se ki'u bo pa nu cenba cu cpedu lo nu tcidu ro ju'agri be ti
  Model(text: cstring(text), is_moved: true, is_placed: true)


proc asksWatched(worker: JsObject) {.importjs: "(function(w) { window.askFirst = -1; " &
  "w.postMessage = function(m) { if (m.kind === 'pieces' && window.askFirst < 0) " &
  "window.askFirst = m.asks[0].k; return Worker.prototype.postMessage.call(w, m); }; })(#)".}
  ## morji le pamoi ju'agri poi le bavla'i nu cpedu cu cpedu pa pagbu pe ke'a
proc askFirst(): int {.importjs: "(window.askFirst)".}
  ## le ju'agri poi `asksWatched` cu morji ke'a .a li -1
proc resized() {.importjs: "window.dispatchEvent(new Event('resize'))".}
  ## cusku le papri lo nu le ni ganra be le se viska cu cenba


proc scrolledTab(host: JsObject, across, along: float) {.async.} =
  ## muvdu le tricu .a le selci'a be fi `NIF` ta'i le frinu be le ni ganra kei .e le frinu be le
  ##     ni clani
  ##   .i ro tricu cu se muvdu ta'i le ganra be vo'a
  host.scrollTop = along * (host.scrollHeight.to(float) - host.clientHeight.to(float))
  await nextFrame()
  for node in @[host] & host.queryAllIn("figure"):
    if node != host and not node.touchesIn(host): continue
    node.scrollLeft = across * (node.scrollWidth.to(float) - node.clientWidth.to(float))
  await nextFrame()


proc treeAmiss(lines: seq[string], language = Language.English): string =
  ## le pamoi srera be le tricu poi se jarco .a lo kunti selci'a
  ##   .i ro tricu poi se viska cu vasru ro selpu'i poi pencu le se viska
  ##   .i ro tricu cu ponse le ni barda be vo'a ji'a va'o lo nu le tricu na se pixra
  let
    host = DOCUMENT.getElementById("view-tree")
    figures = queryAll("#view-tree > *")
  if figures.len != lines.len: return $figures.len & " figures for " & $lines.len & " paragraphs"
  var count_seen = 0
  for k, figure in figures:
    let
      svg = figure.querySelector("svg")
      (width, height) = lines[k].sizeRead
    if svg.sizeSvg != @[width, height]: return "size of paragraph " & $k
    if not ($figure.getAttribute("aria-label").to(cstring)).startsWith(
        treeTitle(languageShown(), k, "")) or languageHeld(cstring("#view-tree > *")) !=
        $languageShown() or $svg.getAttribute("lang").to(cstring) != "jbo" or
        attributed("#view-tree > *", "role") != "img":
      return "label of paragraph " & $k
    if not figure.touchesIn(host): continue
    inc count_seen
    let
      left = figure.scrollLeft.to(int)
      seen = marksRead(lines[k], left..(left + figure.clientWidth.to(int)), language)
      amiss = svg.marksAmiss(seen, marksRead(lines[k], 0..width, language))
    if amiss != @[0, 0]:
      return $amiss & " marks missing and foreign in paragraph " & $k & " at " & $left
  if count_seen == 0: return "no figure in view"


proc nifAmiss(text: string): string =
  ## le pamoi srera be le selci'a be fi `NIF` poi se jarco .a lo kunti selci'a
  ##   .i ro girzu be lo linji cu ponse le ni barda poi le samtci cu pilno ke'a ca lo nu le girzu cu
  ##       darno
  let host = DOCUMENT.getElementById("view-nif")
  if shown("#view-nif") != nifRead(text): return "text"
  for node in host.queryAllIn(".group, .slice"):
    if node.touchesIn(host) and not node.matches(".near").to(bool): return "empty place in view"
  let lines = text.linesNif
  var first = 0
  for group in host.queryAllIn(".group"):
    let count = group.childElementCount.to(int)
    var letters = 0
    for k in first ..< min(first + count, lines.len): letters = max(letters, cstring(lines[k]).len)
    let (size, placed) = ($letters & "ch " & $count & "lh",
        $group.style.containIntrinsicSize.to(cstring))
    if placed != size: return "size `" & placed & "` of group of paragraph " & $first
    first += count


func textParts(lead: string, count: int = COUNT_PARAGRAPHS_PARTS): string =
  ## pa selci'a poi vasru lo ju'agri poi na mintu to `count` toi
  ##   .i ro ju'agri cu cfari fi `lead` gi'e vasru pa drata namcu
  (0..<count).mapIt(lead & " li " & $it & " .i do citka lo plise").join("\n\n")


proc paragraphsAmiss(model: Model): string =
  ## liste ro ju'agri be `model` poi na mintu le se tcidu be ke'a ku'o poi se tcidu po'o
  ##   .i ro valsi .e ro sinxa .e ro linji .e ro sumti .e ro brivla poi se galfi .e ro stuzi poi
  ##       le gerna cu sisti bu'u ke'a cu muvdu ja'i le ju'agri
  let text = $model.text
  var (words, bars, places, converted, stops) = (0, 0, 0, 0, 0)
  for p, range in text.toParagraphs:
    let
      alone = cstring(text[range]).toModel(model.is_placed)
      shift = cstring(text[0..<range.a]).unitsCounted
    for k, word in alone.words:
      let found = if words + k < model.words.len: model.words[words + k] else: Word()
      if found.text != word.text or found.s != word.s + shift or found.e != word.e + shift or
          found.sign_s != (if word.sign_s < 0: word.sign_s else: word.sign_s + shift) or
          found.sign_e != (if word.sign_s < 0: word.sign_e else: word.sign_e + shift):
        result.add "paragraph " & $p & " word " & $k & " `" & $word.text & "`; "
    for k, bar in alone.bars:
      let found = if bars + k < model.bars.len: model.bars[bars + k] else: BarView()
      if found.first != bar.first + words or found.last != bar.last + words or
          found.parent != (if bar.parent < 0: -1 else: bar.parent + bars) or
          found.category != bar.category:
        result.add "paragraph " & $p & " bar " & $k & "; "
    for k, place in alone.places:
      let found = if places + k < model.places.len: model.places[places + k] else: PlaceView()
      if found.first != place.first + words or found.last != place.last + words or
          found.head != place.head + words or found.unit_first != place.unit_first + words or
          found.unit_last != place.unit_last + words or found.place != place.place or
          found.position != place.position or found.basis != place.basis or
          found.name != place.name:
        result.add "paragraph " & $p & " place " & $k & "; "
    for k, conversion in alone.converted:
      let found =
        if converted + k < model.converted.len: model.converted[converted + k]
        else: ConvertedView()
      if found.first != conversion.first + words or found.head != conversion.head + words or
          found.conversions != conversion.conversions:
        result.add "paragraph " & $p & " converted " & $k & "; "
    for k, stop in alone.stops:
      let found = if stops + k < model.stops.len: model.stops[stops + k] else: StopView()
      if found.at != stop.at + shift or found.is_open != stop.is_open or
          found.opened != stop.opened + shift or found.ending != stop.ending + shift:
        result.add "paragraph " & $p & " stop " & $k & "; "
    (words, bars, places) = (words + alone.words.len, bars + alone.bars.len,
        places + alone.places.len)
    (converted, stops) = (converted + alone.converted.len, stops + alone.stops.len)
  if words != model.words.len or bars != model.bars.len or places != model.places.len or
      converted != model.converted.len or stops != model.stops.len:
    result.add "counts " & $model.words.len & " words, " & $model.bars.len & " bars, " &
        $model.places.len & " places, " & $model.converted.len & " converted, " &
        $model.stops.len & " stops, and paragraphs hold " & $words & ", " & $bars & ", " &
        $places & ", " & $converted & ", " & $stops & "; "


func levelsCounted(html: string): array[2, int] =
  ## kancu ro tanxe poi srera ku'o .e ro tanxe poi na mulno ne'i le pixra be le tricu
  ##   .i lo karda .e lo linji cu se kancu ji'a
  [html.count(" err\""), html.count(" inc\"")]


proc barInnermost(category: Category, word: int): int =
  ## le linji be `category` poi vasru le valsi `word` gi'e traji lo ka cmalu
  ##   .i li -1 va'o lo nu no da go'i
  result = -1
  for k, bar in current().bars:
    if Category(bar.category) != category or word notin bar.first..bar.last: continue
    if result < 0 or bar.last - bar.first < current().bars[result].last -
        current().bars[result].first: result = k


proc meaningAt(bar: int): string =
  ## dunda le smuni pe le linji `bar` poi le se ciska cu jarco ke'a
  ##   .i va'o lo nu `data-n` cu ponse le klesi be le linji kei dunda lo kunti selci'a
  let label = labelAt(bar)
  if label == $LESSON_KIND[Category(current().bars[bar].category)].lojban: "" else: label


func number(token: string): string =
  ## le namcu be pa stuzi poi `token` cu namcu ke'a mu'u `2` pe `zv2` .a lo kunti selci'a
  ##   .i `token` cu cfari le lerfu be pa selbri .e lo sinxa pe `MARK_REPEAT` to `#1303` toi
  var at = 0
  while at < token.len and (token[at] in 'a'..'z' or token[at] == '\''): inc at
  if at == 0: return ""
  while token.continuesWith(MARK_REPEAT, at): at += MARK_REPEAT.len
  if at < token.len and token[at ..< token.len].allCharsInSet(Digits): token[at ..< token.len]
  else: ""


func isNumber(label: string): bool =
  ## jdice lo du'u `label` cu namcu pa stuzi po'o mu'u `k3` to `#1186` toi
  ##   .i le namcu cu se lidne le lerfu be le selbri to `#1303` toi
  label.split(" · ").allIt(it.number.len > 0)


proc numbersDrawn(): seq[string] =
  ## le pamoi valsi be ro cmene ne'i le se ciska poi namcu pa stuzi to `#1303` toi
  ##   .i ro valsi cu zvati le liste pa roi ta'i le porsi
  namesDrawn().mapIt(it.splitWhitespace[0]).filterIt(it.number.len > 0).deduplicate.sorted


proc isSplit(model: Model, k: int): bool =
  ## jdice lo du'u le linji `k` cu tcita pe `FA` gi'e jarco le namcu be pa stuzi to `#1186` toi
  k >= 0 and Category(model.bars[k].category) == Category.Tagged and
      $model.words[model.bars[k].first].gloss == "FA" and labelAt(k).isNumber


func isLetteredFrom(token: string, model: Model, bar: int): bool =
  ## jdice lo du'u le lerfu pe `token` cu cfari le valsi poi ralju pa stuzi poi le sumti `bar` cu
  ##     zvati ke'a gi'e ponse le namcu pe `token` to `#1303D5 a` toi
  let letters = token[0 ..< token.len - token.number.len].replace(MARK_REPEAT, "")
  letters.len > 0 and model.places.anyIt(it.first == model.bars[bar].first and
      it.last == model.bars[bar].last and $it.position == token.number and
      ($model.words[it.head].spoken).startsWith(letters))


func isPlace(label: string): bool =
  ## jdice lo du'u `label` cu cmene pa stuzi .a le se tavla to `#1186` toi
  ##   .i lo cmene be re stuzi cu se fendi fi `·`
  ##   .i le namcu cu se lidne le lerfu be le selbri mu'u `zv2 location` to `#1303` toi
  label.split(" · ").allIt(it == CAPTIONS[Caption.Addressee][Language.English] or
      (let words = it.split(' ', 1); words.len == 2 and words[1].len > 0 and
      words[0].number in ["1", "2", "3", "4", "5"]))


proc rowsAmiss(node: JsObject): cstring {.importjs:
    "(function(node) { var open = {}, named = {}; " &
    "node.querySelectorAll('.ann [data-r]').forEach(function(c) { var r = " &
    "c.getAttribute('data-r'); open[r] = (open[r] || false) || " &
    "(parseFloat(c.style.top) - (14 - c.offsetHeight) / 2) % 7 === 0; }); " &
    "node.querySelectorAll('.cell i b').forEach(function(b) { if (Array.from(" &
    "b.querySelectorAll('span[data-c]')).some(function(s) { " &
    "return parseFloat(getComputedStyle(s).opacity) > 0.05; })) " &
    "named[b.closest('[data-r]').getAttribute('data-r')] = true; }); var out = []; " &
    "for (var r in open) if (open[r] !== !!named[r]) " &
    "out.push(r + (open[r] ? ' open' : ' shut')); " &
    "return out.join(', '); })(#)".}
  ## facki ro pagbu be lo ni gapru ne'i `node` poi kalri gi'e vasru no cmene
  ##   .i ji'a facki ro pagbu be lo ni gapru poi ganlo gi'e vasru pa cmene
  ##   .i pa ni gapru cu clani `7 px` .a `14 px` gi'e vasru pa linji bu'u le midju be vo'a
  ##   .i se ki'u bo le gapru be le linji cu cusku lo du'u xu kau le ni gapru cu kalri
proc stateBars(selector: cstring): cstring {.importjs: "Array.from(document.querySelectorAll(#))" &
    ".map(function(n) { return n.matches('[data-r]') ? " &
    "n.style.top : n.matches('.fill') ? n.style.left : " &
    "getComputedStyle(n).opacity; }).join(' ')".}
  ## dunda lo ni gapru be ro pagbu be lo linji .e lo stuzi be ro tanxe .e lo ni klina be ro lerfu
proc barsNamed(selector: cstring): cstring {.importjs:
    "(function(sel) { var out = []; " &
    "document.querySelectorAll(sel + ' .cell i b').forEach(function(b) { if (Array.from(" &
    "b.querySelectorAll('span[data-c]')).some(function(s) { " &
    "return parseFloat(getComputedStyle(s).opacity) > 0.05; })) " &
    "out.push(b.parentNode.getAttribute('data-b')); }); return out.join(' '); })(#)".}
  ## dunda le namcu be ro linji poi pa cmene be ke'a cu se viska
proc labelShown(selector: cstring, bar: int): cstring {.importjs:
    "(function(sel, k) { var out = ''; " &
    "document.querySelectorAll(sel + ' .cell i[data-b=\"' + k + '\"] b').forEach(function(b) { " &
    "var spans = Array.from(b.querySelectorAll('span[data-c]')); " &
    "if (!spans.some(function(s) { return parseFloat(getComputedStyle(s).opacity) > 0.05; })) " &
    "return; var name = spans.map(function(s) { return s.getAttribute('data-c'); }).join(''); " &
    "if (name !== '\\u2026') out = name; }); return out; })(#, #)".}
  ## dunda le cmene poi le papri cu jarco ke'a fi le linji `bar` gi'e na du `MARK_MORE`


proc cutsWithin(bar: int): seq[int] =
  ## ro linji be lo sumti poi pagbu `bar` gi'e ponse pa cmene poi se katna to `#1256` toi
  ##   .i pa cmene poi se katna fi `MARK_MORE` po'o cu jarco no lerfu be le cmene
  let model = current()
  for k, other in model.bars:
    if Category(other.category) != Category.Sumti or not labelAt(k).isPlace: continue
    var parent = other.parent
    while parent >= 0 and parent != bar: parent = model.bars[parent].parent
    let shown = $labelShown("#editor", k)
    if parent == bar and (shown.len == 0 or shown.endsWith("…")): result.add k


func placesNamedFilled(text: string): seq[string] =
  ## ro culno stuzi poi `text` cu cmene ke'a mu'u `d3 recipient` to `#1256` toi
  for segment in text.split(DOT_FILLED)[1..^1]:
    let place = segment.split(DOT_UNSAID)[0].strip
    if place.len > 0: result.add place


proc isNamedWhereCut(bar: int, form: string): bool =
  ## jdice lo du'u `form` cu cmene pa culno stuzi va'o lo nu le linji be le sumti be ri cu katna
  ##     le cmene po'o to `#1256` toi
  ##   .i le namcu .e le cmene cu du le se cuxna cmene be `bar`
  let
    chosen = labelChosen(bar).placesNamedFilled
    cut = bar.cutsWithin.mapIt(labelAt(it).split(" · ")).concat
  form.placesNamedFilled.allIt(it in chosen and it in cut)


proc isCutNamed(bar: int, form: string): bool =
  ## jdice lo du'u `form` cu cmene ro culno stuzi poi le linji be le sumti be ke'a cu katna le
  ##     cmene to `#1256` toi
  let
    named = form.placesNamedFilled
    cut = bar.cutsWithin.mapIt(labelAt(it).split(" · ")).concat
  labelChosen(bar).placesNamedFilled.allIt(it notin cut or it in named)


proc englishAt(word: int): string =
  ## le glico selci'a be le valsi `word` poi le papri cu ciska ke'a to `#1256` toi
  let column = DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $word & "\"]")).closest(
      cstring(".col"))
  $column.querySelector(".ann").getAttribute("data-english").to(cstring)
proc barsWrapped(selector: cstring): cstring {.importjs:
    "(function(sel) { var tops = {}; " &
    "document.querySelectorAll(sel + ' .cell i[data-b]').forEach(function(i) { " &
    "var k = i.getAttribute('data-b'); (tops[k] = tops[k] || {})[" &
    "Math.round(i.getBoundingClientRect().top)] = true; }); " &
    "return Object.keys(tops).filter(function(k) { return Object.keys(tops[k]).length > 1; })" &
    ".join(' '); })(#)".}
  ## dunda le namcu be ro linji poi pagbu su'o re linji be le se ciska
proc labelsAmiss(selector: cstring): cstring {.importjs:
    "(function(sel) { var out = [], shown = {}; " &
    "document.querySelectorAll(sel + ' .cell i b').forEach(function(b) { " &
    "var spans = Array.from(b.querySelectorAll('span[data-c]')); " &
    "if (!spans.some(function(s) { return parseFloat(getComputedStyle(s).opacity) > 0.05; })) " &
    "return; var k = b.parentNode.getAttribute('data-b'), " &
    "t = Math.round(b.parentNode.getBoundingClientRect().top); " &
    "if (spans.map(function(s) { return s.getAttribute('data-c'); }).join('') === '\\u2026') " &
    "out.push(k + ': \\u2026 at ' + t); else (shown[k] = shown[k] || []).push(t); }); " &
    "for (var k in shown) { var spans = {}; " &
    "document.querySelectorAll(sel + ' .cell i[data-b=\"' + k + '\"]').forEach(function(i) { " &
    "var r = i.getBoundingClientRect(), t = Math.round(r.top); " &
    "var w = spans[t] || [r.left, r.right]; " &
    "spans[t] = [Math.min(w[0], r.left), Math.max(w[1], r.right)]; }); " &
    "var most = Math.max.apply(null, Object.keys(spans).map(function(t) { " &
    "return spans[t][1] - spans[t][0]; })), at = spans[shown[k][0]]; " &
    "if (shown[k].length > 1) out.push(k + ': ' + shown[k].length + ' labels'); " &
    "else if (at[1] - at[0] < most - 0.5) out.push(k + ': narrower line'); } " &
    "return out.join(', '); })(#)".}
  ## facki ro linji poi ponse su'o re cmene .a pa cmene poi zvati pa linji poi na traji lo ka clani
  ##   .i ji'a facki ro cmene poi du `MARK_MORE` po'o
proc dotsAmiss(selector: cstring, pitch: float, most: int, wholes: cstring): cstring {.importjs:
    "(function(sel, pitch, most, wholes) { var out = [], lines = {}, " &
    "probe = document.createElement('i'); document.body.append(probe); " &
    "function hue(c) { probe.style.color = c; return getComputedStyle(probe).color; } " &
    "document.querySelectorAll(sel + ' .cell i[data-b]').forEach(function(i) { " &
    "var k = i.getAttribute('data-b'), r = i.getBoundingClientRect(), t = Math.round(r.top), " &
    "by = (lines[k] = lines[k] || {}), " &
    "w = by[t] || (by[t] = { left: r.left, right: r.right, s: false, e: false, h: r.height }); " &
    "w.left = Math.min(w.left, r.left); w.right = Math.max(w.right, r.right); " &
    "if (i.classList.contains('s')) w.s = true; if (i.classList.contains('e')) w.e = true; }); " &
    "var dots = Array.from(document.querySelectorAll(sel + ' .cell i[data-b] > .more')), " &
    "labels = [].concat.apply([], Array.from(document.querySelectorAll(sel + ' .cell i b')).map(" &
    "function(b) { var spans = Array.from(b.querySelectorAll('span[data-c]')).filter(" &
    "function(n) { return parseFloat(getComputedStyle(n).opacity) > 0.05; }); " &
    "if (spans.map(function(n) { return n.getAttribute('data-c'); }).join('') === '…') " &
    "return []; return spans.map(function(n) { return n.getBoundingClientRect(); }); })); " &
    "for (var k in lines) for (var t in lines[k]) { var w = lines[k][t], strips = {}; " &
    "['s', 'e'].forEach(function(end) { " &
    "var found = dots.filter(function(d) { return d.parentNode.getAttribute('data-b') === k && " &
    "d.classList.contains(end) && Math.round(d.getBoundingClientRect().top) === +t; }); " &
    "if (w[end]) { if (found.length) out.push(k + ': dots at uncut ' + end + ' of ' + t); " &
    "return; } " &
    "if (found.length !== 1) { " &
    "out.push(k + ': ' + found.length + ' dots at ' + end + ' of ' + t); return; } " &
    "var r = found[0].getBoundingClientRect(), most_right = w.right; " &
    "if (end === 'e') { var edge = found[0].closest('.unit').getBoundingClientRect().right; " &
    "found[0].parentNode.querySelectorAll('b span[data-c]').forEach(function(n) { " &
    "if (n.dataset.c && parseFloat(getComputedStyle(n).opacity) > 0.05) " &
    "most_right = Math.max(most_right, Math.min(edge, " &
    "n.getBoundingClientRect().right + 4 + r.width)); }); } " &
    "var at = end === 's' ? r.left - w.left : most_right - r.right, n = r.width / pitch; " &
    "strips[end] = r; " &
    "if (Math.abs(at) > 1) " &
    "out.push(k + ': dots ' + at.toFixed(1) + ' from ' + end + ' of ' + t); " &
    "if (r.left < w.left - 0.5 || r.right > most_right + 1) " &
    "out.push(k + ': dots past piece at ' + end + ' of ' + t + ', ' + r.width + ' in ' + " &
    "(w.right - w.left)); " &
    "if (Math.abs(n - Math.round(n)) * pitch > 0.5 || Math.round(n) < 1 || Math.round(n) > most) " &
    "out.push(k + ': dots ' + r.width + ' wide at ' + end + ' of ' + t); " &
    "if (w.right - w.left >= 2 * (most * pitch + 1) && Math.round(n) !== most) " &
    "out.push(k + ': ' + Math.round(n) + ' dots on wide piece at ' + end + ' of ' + t); " &
    "if (Math.abs(r.height - w.h) > 0.5) " &
    "out.push(k + ': dots ' + r.height + ' high on bar ' + w.h + ' high'); " &
    "if (wholes.indexOf(' ' + k + ' ') < 0 && labels.some(function(b) { " &
    "return Math.min(b.right, r.right) - " &
    "Math.max(b.left, r.left) > 0.5 && Math.min(b.bottom, r.bottom) - " &
    "Math.max(b.top, r.top) > 0.5; })) " &
    "out.push(k + ': label over dots at ' + end + ' of ' + t); " &
    "var fill = Array.from(document.querySelectorAll(sel + ' .cell i[data-b=\"' + k + " &
    "'\"] > .fill')).filter(function(f) { " &
    "return Math.round(f.getBoundingClientRect().top) === +t; })[0]; " &
    "if (!fill) return; var f = fill.getBoundingClientRect(), style = getComputedStyle(fill), " &
    "c = style.backgroundColor; " &
    "if (end === 's' ? f.left < r.right - 0.5 : f.right > r.left + 0.5) " &
    "out.push(k + ': bar over dots at ' + end + ' of ' + t); " &
    "if (c === 'rgba(0, 0, 0, 0)') { var m = style.backgroundImage.match(" &
    "/(rgba?|oklab|oklch|color|lab|lch|hsla?)\\([^()]*\\)/); c = m ? m[0] : c; } " &
    "if (hue(getComputedStyle(found[0]).color) !== hue(c)) " &
    "out.push(k + ': dots ' + getComputedStyle(found[0]).color + ' on bar ' + c); }); " &
    "if (strips.s && strips.e && strips.s.right > strips.e.left + 0.5) " &
    "out.push(k + ': dots of both ends meet on ' + t); } " &
    "probe.remove(); return out.join(', '); })(#, #, #, #)".}
  ## facki ro fanmo be pa pagbu be pa linji poi le linji be le se ciska cu katna ke'a gi'e na ponse
  ##     lo dasri be lo cmalu sferi poi mintu le linji lo ka clani .e lo ka skari
  ##   .i ji'a facki ro dasri poi zvati pa fanmo poi na se katna
  ##   .i ji'a facki ro dasri poi bartu le pagbu .e ro dasri poi pa cmene cu gapru ke'a
  ##   .i ku'i pa cmene pe pa linji pe `wholes` cu ka'e gapru le dasri pe vo'a
  ##   .i ji'a pa cmene poi jarco `MARK_MORE` po'o cu ka'e gapru le dasri
  ##   .i ji'a facki ro dasri poi le klani be lo sferi be ke'a na du `most` va'o lo nu le pagbu
  ##       cu ganra banzu


proc boxWord(selector: cstring, key: int): JsObject {.importjs:
    "document.querySelector(# + ' [data-w=\"' + # + '\"]').getBoundingClientRect()".}
  ## le kurfa be le valsi `key` ne'i `selector`


proc dotsCases(selector: cstring): cstring {.importjs:
    "(function(sel) { var lines = {}, count = { both: 0, half: 0, dashed: 0 }; " &
    "document.querySelectorAll(sel + ' .cell i[data-b]').forEach(function(i) { " &
    "var k = i.getAttribute('data-b') + ':' + Math.round(i.getBoundingClientRect().top), " &
    "w = lines[k] || (lines[k] = { s: false, e: false, half: false, dashed: false }); " &
    "if (i.classList.contains('s')) w.s = true; if (i.classList.contains('e')) w.e = true; " &
    "if (i.classList.contains('half')) w.half = true; " &
    "if (i.classList.contains('dash') || i.classList.contains('dot')) w.dashed = true; }); " &
    "for (var k in lines) { var w = lines[k]; if (w.s && w.e) continue; " &
    "if (!w.s && !w.e) count.both++; if (w.half) count.half++; if (w.dashed) count.dashed++; } " &
    "return count.both + ' ' + count.half + ' ' + count.dashed; })(#)".}
  ## kancu ro linji be pa pagbu poi le linji be le se ciska cu katna ke'a
  ##   .i le pamoi namcu cu kancu lo linji poi re fanmo be ke'a cu se katna
  ##   .i le remoi .e le cimoi namcu cu kancu lo linji pe `half` .e lo linji pe `dash` .a `dot`


proc labelsCrowded(selector: cstring, least: float): cstring {.importjs:
    "(function(sel, least) { var boxes = [], out = []; " &
    "document.querySelectorAll(sel + ' .cell i b').forEach(function(b) { " &
    "var spans = Array.from(b.querySelectorAll('span[data-c]')); " &
    "if (!spans.some(function(s) { return parseFloat(getComputedStyle(s).opacity) > 0.05; })) " &
    "return; var rs = spans.map(function(s) { return s.getBoundingClientRect(); }); " &
    "boxes.push({ text: spans.map(function(s) { return s.getAttribute('data-c'); }).join(''), " &
    "left: Math.min.apply(null, rs.map(function(r) { return r.left; })), " &
    "right: Math.max.apply(null, rs.map(function(r) { return r.right; })), " &
    "top: Math.round(Math.min.apply(null, rs.map(function(r) { return r.top; }))) }); }); " &
    "boxes.forEach(function(a, i) { boxes.slice(i + 1).forEach(function(c) { " &
    "if (Math.abs(a.top - c.top) > 1) return; " &
    "var gap = Math.max(c.left - a.right, a.left - c.right); " &
    "if (gap < least) out.push(a.text + ' | ' + c.text + ' ' + gap.toFixed(1)); }); }); " &
    "return out.join(', '); })(#, #)".}
  ## facki ro re cmene poi zvati pa pagbu be lo ni gapru gi'e jbini lo ni mleca `least`
proc labelsInBar(selector: cstring): cstring {.importjs:
    "(function(sel) { var out = []; " &
    "document.querySelectorAll(sel + ' .cell i[data-x] b').forEach(function(b) { " &
    "var spans = Array.from(b.querySelectorAll('span[data-c]')); " &
    "if (!spans.some(function(s) { return parseFloat(getComputedStyle(s).opacity) > 0.05; })) " &
    "return; var text = spans.map(function(s) { return s.getAttribute('data-c'); }).join(''); " &
    "if (b.parentNode.getAttribute('data-x').split('\\n').indexOf(text) < 0) return; " &
    "var right = Math.max.apply(null, spans.map(function(s) { " &
    "return s.getBoundingClientRect().right; })), k = b.parentNode.getAttribute('data-b'), " &
    "own = b.parentNode.getBoundingClientRect(), unit = b.closest('.unit'), " &
    "end = unit.getBoundingClientRect().right; " &
    "unit.querySelectorAll('.cell i[data-b]').forEach(function(i) { " &
    "var r = i.getBoundingClientRect(); if (i.getAttribute('data-b') !== k && " &
    "Math.abs(r.top - own.top) <= 2 && r.left > own.left) end = Math.min(end, r.left); }); " &
    "out.push(k + (right <= end + 0.5 ? ' in' : ' out ' + (right - end).toFixed(1))); }); " &
    "return out.join(', '); })(#)".}
  ## dunda le namcu be ro linji poi jarco pa cmene be `data-x` ca lo nu no da cu se cuxna
  ##   .i ro namcu cu lidne `in` va'o lo nu le selci'a cu fanmo pu le bavla'i linji be le mintu ni
  ##       gapru .e le fanmo be le se ciska to `#2311D3 a` toi
  ##   .i ro drata namcu cu lidne `out` .e lo ni le selci'a cu zmadu
proc labelsPushed(selector: cstring): cstring {.importjs:
    "(function(sel) { var out = []; " &
    "document.querySelectorAll(sel + ' .cell i b').forEach(function(b) { " &
    "var spans = Array.from(b.querySelectorAll('span[data-c]')); " &
    "if (!spans.some(function(s) { return parseFloat(getComputedStyle(s).opacity) > 0.05; })) " &
    "return; if (parseFloat(b.style.left || '0') > 0.5) out.push(" &
    "b.parentNode.getAttribute('data-b') + ': ' + spans.map(function(s) { " &
    "return s.getAttribute('data-c'); }).join('')); }); return out.join(', '); })(#)".}
  ## facki ro cmene poi na cfari bu'u le cfari be le linji pe vo'a
proc labelsPast(selector: cstring): cstring {.importjs:
    "(function(sel) { var out = [], edge = document.querySelector(sel + ' .flow')" &
    ".getBoundingClientRect().right; " &
    "document.querySelectorAll(sel + ' .cell i b').forEach(function(b) { " &
    "var spans = Array.from(b.querySelectorAll('span[data-c]')); " &
    "if (!spans.some(function(s) { return parseFloat(getComputedStyle(s).opacity) > 0.05; })) " &
    "return; var right = Math.max.apply(null, spans.map(function(s) { " &
    "return s.getBoundingClientRect().right; })); if (right > edge + 0.5) out.push(" &
    "b.parentNode.getAttribute('data-b') + ': ' + spans.map(function(s) { " &
    "return s.getAttribute('data-c'); }).join('')); }); return out.join(', '); })(#)".}
  ## facki ro cmene poi zvati lo pritu be le fanmo be le se ciska
proc labelsCut(selector: cstring): cstring {.importjs:
    "(function(sel) { var out = []; " &
    "document.querySelectorAll(sel + ' .cell i b').forEach(function(b) { " &
    "var spans = Array.from(b.querySelectorAll('span[data-c]')); " &
    "if (!spans.some(function(s) { return parseFloat(getComputedStyle(s).opacity) > 0.05; })) " &
    "return; var text = spans.map(function(s) { return s.getAttribute('data-c'); }).join(''), " &
    "full = b.parentNode.getAttribute('data-n'); " &
    "if (text !== full && text !== '\\u2026' && " &
    "(b.parentNode.getAttribute('data-x') || '').split('\\n').indexOf(text) < 0) " &
    "out.push(b.parentNode.getAttribute('data-b') + " &
    "'|' + text + '|' + full + '|' + (document.querySelector(sel + ' .flow')" &
    ".getBoundingClientRect().right - Math.max.apply(null, spans.map(function(s) { " &
    "return s.getBoundingClientRect().right; })))); }); return out.join('\\n'); })(#)".}
  ## dunda le namcu .e le se jarco .e le mulno cmene .e le ni jbini be le fanmo be ro se katna cmene
  ##   .i pa cmene pe `data-x` cu na se katna to `#1256` toi
  ##   .i ro le vo pagbu cu se fendi `|`
  ##   .i ro cmene cu se fendi pa cnino linji


proc rowsStilled() {.async.} =
  ## denpa lo nu ro pagbu be lo linji .e ro tanxe .e ro cmene cu sisti lo nu muvdu
  ##   .i le se denpa cu stali ze'a mu lo nu pixra
  var (last, same) = (cstring(""), 0)
  for k in 0..<WAIT_MOST:
    await nextFrame()
    let state = stateBars("#editor [data-r], #editor .cell i .fill, #editor .cell i b span[data-c]")
    if state == last: inc same else: (last, same) = (state, 0)
    if same >= 5: return


proc settled() {.async.} =
  ## denpa lo nu le papri cu pixra lo se tcidu pe le ca selci'a
  for k in 0 ..< WAIT_MOST:
    if not isWaiting() and not isUnread(): return
    await nextFrame()
  expectThat false, "page draws read of its text before wait of test ends"


proc copyAnswered() {.async.} =
  ## denpa lo nu le papri cu cusku le danfu be le samtci lo nu fukpi
  ##   .i `clipboardFaked` cu vimcu le pu notci
  for k in 0 ..< WAIT_MOST:
    if shown("#notice").len > 0: return
    await nextFrame()
  expectThat false, "page says what became of copy before wait of test ends"


proc loadsSettled() {.async.} =
  ## denpa lo nu le papri cu pixra ro pagbu poi jibni le se viska to `#1457D4 a` toi
  ##   .i le papri cu pixra pa pagbu po'o ca pa pixra to `unitsLoaded` toi
  for k in 0 ..< WAIT_MOST:
    if $unitsAmiss("#editor .unit", SCREENS_LOADED, SCREENS_KEPT) == "": return
    await nextFrame()
  expectThat false, "page draws each unit near view, and drops drawing of each far unit, before " &
      "wait of test ends; got `" & $unitsAmiss("#editor .unit", SCREENS_LOADED, SCREENS_KEPT) & "`"


proc loadsStilled() {.async.} =
  ## denpa lo nu le papri cu sisti lo nu pixra lo pagbu
  ##   .i le papri cu pixra pa pagbu ca ro pixra poi pa pagbu cu denpa ca ke'a to `unitsLoaded` toi
  ##   .i se ki'u bo lo pixra poi pixra no pagbu cu sinxa lo du'u no pagbu cu denpa
  ##   .i pa pagbu poi jgari le pu pixra be vo'a cu denpa gi'e na cenba le klani to `#1546` toi
  await loadsSettled()
  var (last, same) = (-1, 0)
  for k in 0 ..< WAIT_MOST:
    let on = unitsOn()
    if on == last and not isWaiting(): inc same else: (last, same) = (on, 0)
    if same >= FRAMES_LOADS_STILL: return
    await nextFrame()


proc wordTyped(editor: JsObject, word = WORD_TYPED, added = ""): Future[seq[JsObject]] {.async.} =
  ## pixra `TEXT_RELATIVE` poi `added` cu jmina ke'a gi'e ciska `word` ba le fanmo be ri gi'e na
  ##     ciska pa kunti lerfu
  ##   .i le se dunda cu du ro dacti pe ro pagbu pu le kunti lerfu
  drawn(cstring(TEXT_RELATIVE & added).toModel(true), none((int, int, bool)))
  await settled()
  await loadsStilled()
  editor.focused
  let at_end = unitsCounted(current().text)
  selected(at_end, at_end)
  editor.inputted("insertText", " .i ")
  await settled()
  await loadsStilled()
  for letter in word: editor.inputted("insertText", cstring($letter))
  for k in 0..<WAIT_MOST:
    if k >= FRAMES_STILL and not isWaiting(): break
    await nextFrame()
  return unitElements()


func escaped(text: string): string = "`" & text.replace("\n", "\\n") & "`"
  ## le selci'a poi ro linji fanmo be ke'a cu se viska


func toEdited(text: string, at: int, keys: seq[KeyEdit]): (string, int) =
  ## le selci'a .e le stuzi be le korbi ba ro batke pe `keys`
  ##   .i ro lerfu pe le selci'a cu du pa bivjetka
  result = (text, at)
  for key in keys:
    let (before, after) = (result[0][0 ..< result[1]], result[0][result[1] .. ^1])
    if key.kind != "deleteContentBackward":
      result = (before & key.text & after, result[1] + key.text.len)
    elif result[1] > 0: result = (before[0 .. ^2] & after, result[1] - 1)


proc drawnRead(editor: JsObject, text: string) {.async.} =
  ## pixra `text` gi'e denpa lo nu le papri cu tcidu ro ju'agri be ri
  ##   .i ki'u bo `drawn` cu punji le klani be ro jgena be le selci'a le pamoi ju'agri po'o
  ##   .i pa nu jorne lo lerfu poi cenba no da cu rinka lo nu le papri cu cpedu to `adopted` toi
  drawn(text.unread, none((int, int, bool)))
  editor.composed("compositionstart")
  editor.composed("compositionend")
  await settled()
  await loadsStilled()


func isSameRead(a, b: Model): bool =
  ## jdice lo du'u re se tcidu be pa selci'a cu mintu
  a.words == b.words and a.bars == b.bars and a.places == b.places and
      a.converted == b.converted and a.stops == b.stops and a.rows == b.rows and
      a.nodes == b.nodes and a.sentences == b.sentences


proc editAmiss(editor: JsObject, text: string, at: int, keys: seq[KeyEdit],
    width: cstring): Future[string] {.async.} =
  ## zukte ro batke pe `keys` bu'u le stuzi `at` pe `text` gi'e karbi le pixra pa mulno pixra
  ##   .i ji'a karbi le se tcidu pe le papri pa cnino se tcidu
  ##   .i le ni ganra cu cenba fi `width` ba ro batke
  ##   .i le se dunda cu kunti va'o lo nu no da na mapti
  let
    column = DOCUMENT.querySelector(".text")
    (text_wanted, at_wanted) = text.toEdited(at, keys)
  editor.focused
  await editor.drawnRead(text)
  selected(at, at)
  for key in keys:
    if key.kind == "insertText":
      for letter in key.text: editor.inputted("insertText", cstring($letter))
    else: editor.inputted(cstring(key.kind), cstring(key.text))
    for k in 0..<key.frames: await nextFrame()
  # pa valsi poi ca'o se ciska cu denpa lo nu mulno
  #   .i se ki'u bo `settled` na mapti ti
  for k in 0..<WAIT_MOST:
    if k >= FRAMES_STILL and not isWaiting(): break
    await nextFrame()
  let caret = selectionOffsets()
  var amiss = ""
  if $textDrawn() != text_wanted: amiss.add "shows " & escaped($textDrawn()) & "; "
  if caret.isNone or caret.get[1] != at_wanted:
    amiss.add "caret stands at " & $caret & " and not at " & $at_wanted & "; "

  # le valsi poi ca'o se ciska cu mulno pu lo nu karbi
  selected(0, 0)
  for k in 0..<FRAMES_STILL: await nextFrame()
  column.style.maxWidth = width
  for k in 0..<FRAMES_STILL: await nextFrame()
  await settled()
  await loadsStilled()

  # le papri cu ponse le se tcidu be le ca selci'a to `paragraphsPaired` toi
  #   .i ki'u bo pa ju'agri poi basti pa pu ju'agri cu se tcidu ji'a va'o lo nu no lerfu be ri cu
  #       cenba
  let (held, fresh) = (current(), cstring(text_wanted).toModel(true))
  if not held.isSameRead(fresh):
    amiss.add "holds `" & $held.words.len & "` words, `" & $held.bars.len & "` bars, `" &
        $held.sentences & "` sentences and `" & $held.nodes & "` nodes, and fresh read holds `" &
        $fresh.words.len & "`, `" & $fresh.bars.len & "`, `" & $fresh.sentences & "` and `" &
        $fresh.nodes & "`; "
  let (count_partly, drawn_partly) = (unitElements().len, unitsWhole())
  drawn(current(), none((int, int, bool)))
  await settled()
  await loadsStilled()
  let (count_whole, drawn_whole) = (unitElements().len, unitsWhole())
  if count_partly != count_whole:
    amiss.add "draws " & $count_partly & " units and not " & $count_whole & "; "
  amiss.add $unitsDifferingFirst(drawn_partly, drawn_whole)
  column.style.maxWidth = cstring("")
  return amiss


proc caretDrawn(editor: JsObject, text_held: string,
    top_scrolled: proc(): float): Future[(float, float, bool)] {.async.} =
  ## ciska zo .i ba `TEXT_SPLIT_BEFORE` ne'i `text_held` gi'e jarco le gapru be le korbi
  ##   .i pa nu ciska zo .i cu fendi pa jufra gi'e cenba le ni gapru be ro linji be le pagbu
  ##   .i pa kunti lerfu cu mulno zo .i gi'e rinka lo nu le papri cu pixra to `#1489D7` toi
  ##   .i `top_scrolled` cu jdice le stuzi be le se viska pu lo nu ciska
  ##   .i le pamoi se dunda cu du le gapru pu lo nu pixra
  ##   .i le remoi se dunda cu du le traji ni le gapru cu muvdu ca pa pixra ba lo nu ciska
  ##   .i le cimoi se dunda cu jdice lo du'u le papri cu pixra le pagbu be le korbi
  drawn(cstring(text_held).toModel(true), none((int, int, bool)))
  scrolledTo(0)
  await settled()
  await loadsStilled()
  editor.focused
  let at_held = ($current().text).find(TEXT_SPLIT_BEFORE & TEXT_SPLIT_AFTER) +
      TEXT_SPLIT_BEFORE.len
  selected(at_held, at_held)
  scrolledTo(top_scrolled())
  await loadsStilled()
  let unit_typed = unitCaret()
  editor.inputted("insertText", " .i ")
  let top_typed = caretTop()
  var moved_most = 0.0
  for k in 0..<WAIT_MOST:
    if not isWaiting(): break
    await nextFrame()
    moved_most = max(moved_most, abs(caretTop() - top_typed))
  for k in 0..<FRAMES_STILL:
    await nextFrame()
    moved_most = max(moved_most, abs(caretTop() - top_typed))
  return (top_typed, moved_most, unitCaret() != unit_typed)


proc settledFramed(frame: JsObject) {.async.} =
  ## denpa lo nu le papri pe le korbi cu pixra lo se tcidu pe le ca selci'a
  for k in 0 ..< WAIT_MOST:
    if frame.isReadyFramed: return
    await nextFrame()


proc isSliding(frame: JsObject): bool {.importjs: "(function(f) { " &
    "var n = f.contentDocument.querySelector('.side'); " &
    "return !!n && n.getAnimations().length > 0; })(#)".}
  ## jdice lo du'u le mlana ca'o muvdu fi le korbi be le papri


proc stilled(frame: JsObject) {.async.} =
  ## denpa lo nu le papri pe le korbi cu sisti lo nu muvdu
  ##   .i le cipra cu denpa ji'a lo nu le papri cu cfari lo nu muvdu
  var (last, same) = (-1.0, 0)
  for k in 0 ..< WAIT_MOST:
    await nextFrame()
    let scroll = frame.scrollFramed
    if scroll == last and not frame.isSliding: inc same else: same = 0
    last = scroll
    if k >= FRAMES_STILL * 2 and same >= FRAMES_STILL: return


proc isAboveFramed(frame: JsObject, text: cstring, bottom: float): bool =
  ## jdice lo du'u le valsi poi du `text` cu zvati le pagbu poi gapru `bottom` ne'i le korbi
  let node = frame.wordFramed(text)
  if node.isNull: return false
  let word = node.getBoundingClientRect()
  word.top.to(float) >= 0.0 and word.bottom.to(float) <= bottom


proc sideShape(frame: JsObject): cstring {.importjs: "(function(f) { " &
    "var d = f.contentDocument, n = d.querySelector('.side'); " &
    "var s = f.contentWindow.getComputedStyle(n), h = f.contentWindow.innerHeight; " &
    "if (n.offsetTop !== 0 || n.offsetHeight !== h) " &
    "return n.offsetTop + ' + ' + n.offsetHeight + ' of ' + h; " &
    "if (n.offsetLeft < 0 || n.offsetLeft + n.offsetWidth !== d.documentElement.clientWidth) " &
    "return n.offsetLeft + ' + ' + n.offsetWidth; " &
    "if (s.borderRadius !== '0px' || s.boxShadow !== 'none') " &
    "return s.borderRadius + ', ' + s.boxShadow; " &
    "var t = d.querySelector('.tools').getBoundingClientRect(); " &
    "return t.right > n.offsetLeft ? 'under tools at ' + t.right : ''; })(#)".}
  ## le srera be le tarmi be le mlana .a lo kunti selci'a to `#1920` toi
  ##   .i ri clani le mulno se viska gi'e pencu le pritu gi'e ponse pa sirji korbi
  ##   .i ro batke pe le gapru be le papri cu zvati le zunle be ri
  ##   .i `offsetLeft` cu cusku le stuzi ba lo nu le mlana cu mulno lo nu muvdu
proc cardTop(frame: JsObject): float {.importjs: "(#.contentDocument" &
    ".querySelector('[id=lesson] .card').getBoundingClientRect().top)".}
  ## le gapru be le karda ne'i le papri pe le korbi
proc isCardAt(frame: JsObject, y: float): bool {.importjs: "(function(f, y) { " &
    "var d = f.contentDocument, n = d.querySelector('.side'); " &
    "var hit = d.elementFromPoint(n.offsetLeft + n.offsetWidth / 2, y); " &
    "return !!hit && !!hit.closest('.card'); })(#, #)".}
  ## jdice lo du'u le karda cu se viska bu'u `y`
proc cardFoot(frame: JsObject): float {.importjs: "(function(f) { " &
    "var d = f.contentDocument, c = d.querySelector('[id=lesson] .card'); " &
    "var s = [d.querySelector('.side'), d.getElementById('lesson')]; " &
    "var was = s.map(function(n) { return n.scrollTop; }); " &
    "s.forEach(function(n) { n.scrollTop = 1e6; }); " &
    "var out = c.getBoundingClientRect().bottom; " &
    "s.forEach(function(n, i) { n.scrollTop = was[i]; }); return out; })(#)".}
  ## le dizlo be le karda ca lo nu le prenu pu muvdu le mlana le fanmo


proc sideAmiss(frame: JsObject, top, height: float): string =
  ## le srera be le mlana .a lo kunti selci'a
  ##   .i le mlana cu clani le mulno se viska
  ##   .i ku'i le karda cu cfari ne'i le pagbu pe `top` .e `height`
  ##   .i ji'a le fanmo be le karda cu ka'e klama le pagbu to le jbobatke cu gapru le drata toi
  let
    page = frame.contentDocument
    (side, card) = (page.querySelector(".side"), page.querySelector("#lesson .card"))
  if card.isNull or side.offsetWidth.to(int) == 0: return "no sidebar"
  let shape = $frame.sideShape
  if shape.len > 0: return "sidebar at " & shape
  let title = card.querySelector(".title").getBoundingClientRect()
  if title.top.to(float) < top or title.bottom.to(float) > top + height:
    return "title at " & $title.top.to(float)
  if frame.cutFramed: return "card that does not scroll"
  let foot = frame.cardFoot
  if foot > top + height + 0.5: return "card that ends at " & $foot
  let caption = card.querySelector(".places caption")
  if not caption.isNull and caption.offsetWidth.to(int) < caption.parentNode.offsetWidth.to(int):
    return "caption in part of its table"
  for name in card.queryAllIn(".places th"):
    if name.scrollWidth.to(int) > name.clientWidth.to(int):
      return "name of place `" & $name.textContent.to(cstring) & "` over its meaning"


proc railsAmiss(frame: JsObject): string =
  ## le srera be le linji poi jibni le zunle be pa se sitna ku .a lo kunti to `#2311D1` toi
  ##   .i ro linji cu cfari pa linji poi cnita zo lu gi'e fanmo pa linji poi cnita le romoi valsi be
  ##       vo'a
  ##   .i ro pagbu be pa linji cu jorne le bavla'i gi'e ponse le mintu zunle
  ##   .i no linji cu cusna pa valsi .a pa drata linji
  let rails = frame.railsFramed
  for k, rail in rails:
    let (bar, turn, unit) = (rail[0], int(rail[1]), rail[2])
    if turn == 0 and not rail[7].isNaN: return "bar stands beside text and under its words too"
    if turn in [1, 3] and abs(rail[4] - rail[7]) > 1.0: return "line starts off its bar"
    if turn in [1, 3] and rail[9] < 3.0: return "line runs through name of bar"
    if turn == 2 and abs(rail[5] - rail[7] - rail[8]) > 1.0: return "line turns right off its bar"
    if turn in [0, 2] and rail[6] < rail[3] + rail[8] + 3.0: return "line stands on its words"
    for other in rails:
      if other[2] == unit and other[0] > bar and abs(other[3] - rail[3]) < 4.0:
        return "two lines share one place"
    if turn == 2: continue
    let next = rails[k+1..^1].filterIt(it[0] == bar)
    if next.len == 0: return "line ends before its bar turns"
    if next[0][2] != unit + 1 or rail[5] - next[0][4] notin 0.5..1.5: return "line has gap"
    if abs(next[0][3] - rail[3]) > 0.6: return "line moves sideways"


proc runFramed() =
  ## pilno le papri ne'i pa korbi pe le cipra gi'e jarco re fancu le cipra
  ##   .i le cipra pe le korbi cu pilno `drawnText` .e `isSettled`
  wiredPage()
  started(scriptText())
  SELF.drawnText = proc(text: cstring) = drawn(text.toModel(true), none((int, int, bool)))
  SELF.isSettled = proc(): bool = not isWaiting() and not isUnread()
  SELF.countsShown = proc(problems, open, waiting: int) = countsShown(problems, open, waiting)
  SELF.noticeShown = proc(text: cstring) = noticed(text)


var FAILURES_ENDED = 0
  ## le klani be lo nu fliba be'o ca le fanmo be le romoi cipra
  ##   .i le namcu cu zvati ro fancu ki'u lo nu za'u pa fancu cu vasru lo cipra


proc ended(name: string) =
  ## cusku le cmene .e le jalge be pa cipra ca le fanmo be ri
  ##   .i le cipra cu fliba va'o lo nu su'o nu fliba cu fasnu ba le fanmo be le pu cipra
  report "  [" & (if countFailures() > FAILURES_ENDED: "FAILED" else: "OK") & "] " & name
  FAILURES_ENDED = countFailures()


proc bookTested(editor: JsObject) {.async.} =
  ## cipra le selfi'i pe `Alice` ne'i pa papri poi ri po'o cu zvati ke'a to `MODE_BOOK` toi
  ##   .i le cipra pe le selfi'i cu temci so'i snidu
  ##   .i ki'u bo ro papri cu mulno pu le temci pe `TIMEOUT_PAGE` pe `tools/drive.nim`

  template ended(test: TestBook) = ended(NAMES_BOOK[test])

  # ro selfi'i poi le zbasu cu punji ke'a le papri cu ponse pa batke to `#1382D7` toi
  #   .i le batke cu basti le selci'a le selfi'i gi'e cusku le krasi be le selfi'i
  #   .i le gunka cu tcidu le selfi'i
  #   .i le papri na denpa le nu tcidu
  let works = worksBuilt()
  if works.len == 0:
    # le zbasu cu punji no selfi'i ki'u lo nu le stopapri cu na zvati to `#819D3 a` toi
    for name in NAMES_BOOK:
      report "  [SKIPPED] " & name & ": page holds no work, since no translation is fetched"
    return

  let chips = queryAll("[data-work]")
  expectThat chips.len == 1 and works.len == 1, "page shows one chip for its one work; got `" &
      $chips.len & "` chips"
  if chips.len == 1 and works.len == 1:
    let (chip, work) = (chips[0], works[0])
    expectThat $chip.textContent.to(cstring) == "la .alis." and
        chip.getAttribute("title").to(cstring) == work.source.to(cstring),
        "chip names its work and source of its work; got `" & $chip.textContent.to(cstring) &
        "`"
    # le krasi cu glico
    #   .i le cmene cu lojbo ne'i ro bangu be le papri
    expectThat languageHeld("[data-work]") == "en" and languageHeld("[data-work] span") == "jbo",
        "source of work takes language of chip, and its name takes Lojban inside it; got `" &
        languageHeld("[data-work]") & "` and `" & languageHeld("[data-work] span") & "`"
    wordsWatched()
    postsWatched()
    observersWatched()
    discard chip.click()
    unitsWatched()
    let posts = postsCounted()
    expectThat current().text == work.text.to(cstring) and isUnread() and isAsking(),
        "chip replaces text with whole work at once, and leaves its read to worker"
    # ro ju'agri pe le cukta cu ralte le tricu be vo'a to `LENGTH_WHOLE_MOST` toi
    let paragraphs = ($work.text.to(cstring)).toParagraphs
    expectThat paragraphs.allIt(it.len <= LENGTH_WHOLE_MOST), "worker reads each paragraph of " &
        "book whole; got longest of `" & $paragraphs.mapIt(it.len).max & "` bytes for limit `" &
        $LENGTH_WHOLE_MOST & "`"
    # no valsi pe le pu selci'a cu banro le selci'a pe le selfi'i to `#1457D1` toi
    #   .i se ki'u bo le papri cu pixra le ju'agri poi jibni le se viska po'o
    let
      loaded = shownAll("#editor .unit:not(.off)").foldl(a + b.len, 0)
      size = ($work.text.to(cstring)).len
    expectThat loaded * 10 < size, "chip draws paragraphs near view alone before worker " &
        "reads them; got `" & $loaded & "` of `" & $size & "` characters"
    # le papri cu cpedu lo nu tcidu pu lo nu pixra le selci'a to `#1457D4 a` toi
    #   .i se ki'u bo le gunka cu tcidu ca lo nu le papri cu pixra
    expectThat posts.len > 0 and posts[0] * 10 < size, "chip posts its read to worker " &
        "before it draws text of book; got `" & $posts & "` characters drawn at each post"
    chunksWatched()
    for k in 0..<WAIT_BOOK:
      if not isWaiting() and not isUnread(): break
      await nextFrame()
    expectThat not isUnread() and current().stops.len == COUNT_STOPS_ALICE,
        "worker reads each paragraph of book alone, so 749 of its 811 paragraphs read with " &
        "no stop; got `" & $current().stops.len & "` stops"
  ended TestBook.Works

  # pa pagbu cu basti le pixra be lo ju'agri poi le gunka cu tcidu ke'a po'o to `#1457D4 a` toi
  #   .i ji'a ro se spuda cu vasru le ju'agri poi le gunka cu cnino tcidu ke'a po'o
  #   .i se ki'u bo le ni temci be pa pagbu cu na zenba le klani be lo ju'agri poi pu se tcidu
  if works.len == 1:
    let (twice, replaced, posted) = (unitsTwice(), unitsReplacedMost(), wordsCounted())
    expectThat replaced <= 1, "read replaces each built unit near view at most once, " &
        "whatever count of parts it takes; got `" & $replaced & "` times, for `" & $twice & "`"
    expectThat posted == current().words.len, "worker posts each word of book once over " &
        "all its answers; got `" & $posted & "` of `" & $current().words.len & "`"
    expectThat isIndexFresh(), "read of book in parts leaves index of each word and bar " &
        "equal to index built anew from whole read"
  ended TestBook.Parts

  # ro pagbu cu zvati pa girzu to `#1489` toi
  #   .i le klani be lo valsi pe pa girzu poi vasru su'o re pagbu cu na zmadu `2 * WORDS_CHUNK`
  #   .i pa darno girzu po'o cu fendi le nu ganra .e le nu pixra be le se vasru be vo'a
  #   .i pa girzu poi le skami na pixra ke'a cu ponse le sumji be le ni clani be ro pagbu be vo'a
  if works.len == 1:
    await loadsSettled()
    for k in 0..<FRAMES_HELD: await nextFrame()
    let
      contained = chunksContained()
      words = chunksWords()
      over = words.countIt(it[0] >= 2 and it[1] > 2 * WORDS_CHUNK)
    expectThat contained[0] > 0 and contained[1] == contained[0], "each unit lies in a chunk; " &
        "got `" & $contained[1] & "` of `" & $contained[0] & "`"
    expectThat words.len == contained[5] and words.mapIt(it[0]).foldl(a + b, 0) == contained[0],
        "chunks of view hold units of page; got `" & $words.len & "` chunks of `" &
        $contained[5] & "`"
    expectThat contained[2] == 0 and over == 0, "no unit declares containment, and no chunk " &
        "of two or more units holds over `" & $(2 * WORDS_CHUNK) & "` words; got `" &
        $contained[2] & "` units and `" & $over & "` chunks"
    expectThat contained[3] > 0 and contained[4] == contained[3], "each far chunk declares " &
        "containment of its layout and paint; got `" & $contained[4] & "` of `" & $contained[3] &
        "`"
    # pa girzu poi darno cu ponse le ni clani be ro pagbu be ri
    #   .i se ki'u bo pa nu muvdu le papri cu muvdu no drata pagbu
    #   .i pa nu tcidu ro pagbu poi darno cu stali le ni clani ki'u lo nu le prenu cu ca'o tcidu
    let
      moved = chunksMoved()
      amiss = chunksHeights()
    expectThat moved[0] > 0 and moved[1] == 0, "read of book keeps height of each far chunk; got " &
        "`" & $moved[1] & "` of `" & $moved[0] & "` chunks with other height"
    expectThat amiss[0] > 0 and amiss[1] == 0, "each chunk holds height of its units after " &
        "read; got `" & $amiss[1] & "` of `" & $amiss[0] & "` chunks with other height"
    scrolledTo(heightPage() / 2)
    await loadsSettled()
    scrolledTo(0)
    await loadsSettled()
    for k in 0..<FRAMES_HELD: await nextFrame()
    let kept = chunksHeights()
    expectThat kept[0] > 0 and kept[1] == 0, "each chunk holds height of its units after " &
        "scroll; got `" & $kept[1] & "` of `" & $kept[0] & "` chunks with other height"
  ended TestBook.Contained

  # le papri cu jitro ro girzu be lo pagbu po'o gi'e jitro no pagbu to `#1489` toi
  #   .i se ki'u bo le temci be pa nu jitro cu zenba ta'i le klani be lo girzu po'o
  if works.len == 1:
    let amiss = observedAmiss()
    expectThat amiss[0] > 0 and amiss[1] == 0, "loader watches chunks alone; got `" & $amiss[1] &
        "` of `" & $amiss[0] & "` watched nodes that are no chunk"
  ended TestBook.Watched

  # le papri cu pixra lo pagbu poi jibni le se viska ba lo nu muvdu le papri to `#1457D4 a` toi
  #   .i le pagbu poi se viska cu pamoi se pixra
  #   .i no pixra cu pixra lo pagbu poi zmadu pa pagbu
  #   .i ki'u bo re pagbu cu rinka pa clani pixra to `unitsLoaded` toi
  #   .i le papri cu tcidu le stuzi be pa pagbu pa roi po'o ca pa pixra
  #   .i se ki'u bo le papri na ganra ro dacti ba ro nu pixra pa pagbu
  if works.len == 1:
    rectsWatched()
    loadsWatched()
    scrolledTo(heightPage() / 2)
    for k in 0..<FRAMES_LOADS: await nextFrame()
    let (loads, twice) = (loadsCounted(), rectsTwice())
    var
      per_frame = initCountTable[int]()
      (is_out_seen, is_in_late) = (false, false)
    for load in loads:
      per_frame.inc load[0].to(int)
      if not load[1].to(bool): is_out_seen = true
      elif is_out_seen: is_in_late = true
    expectThat loads.len > 1, "scroll to middle of book loads several units; got `" &
        $loads.len & "`"
    expectThat per_frame.len > 0 and per_frame.largest.val <= 1,
        "no frame loads more than one unit; got `" &
        $(if per_frame.len > 0: per_frame.largest.val else: 0) & "`"
    expectThat not is_in_late, "each unit in view loads before each unit out of view"
    expectThat twice == 0, "loader reads position of each unit once in each frame; got `" &
        $twice & "` second reads"
    scrolledTo(0)
  ended TestBook.Loads

  # pa nu cenba pa selfi'i poi pu se tcidu cu rinka lo nu le gunka cu benji pa ju'agri po'o
  #   .i ki'u bo le papri cu cpedu lo nu tcidu le ju'agri poi cenba po'o to `#1489D10 b` toi
  #   .i ji'a pa nu kalri le tricu cu tcidu no valsi za'u re'u to `#1489` toi
  #   .i pa se spuda cu vasru le tricu be pa ju'agri .a le ni barda be lo tricu poi le klani be le
  #       ju'agri be ke'a na zmadu `LENGTH_PIECES` .e pa ju'agri
  if works.len == 1:
    var
      sizes: array[3, seq[int]]  # le klani be ro se spuda poi vasru lo valsi pe ro nu zukte
      pieces: array[3, seq[seq[seq[int]]]]  # ro se spuda poi vasru lo tricu pe ro nu zukte
    for k, act in [proc() =
        editor.focused
        selected(0, 0)
        editor.inputted("insertText", " "),
        proc() = editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false),
        proc() = discard DOCUMENT.getElementById("tab-tree").click()]:
      partsWatched()
      act()
      for wait in 0..<WAIT_BOOK:
        if wait > 0 and not isWaiting() and not isUnread(): break
        await nextFrame()
      (sizes[k], pieces[k]) = (partsCounted().mapIt(it[0].to(int)), piecesCounted())
    discard DOCUMENT.getElementById("tab-boxes").click()
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    let
      paragraphs = ($current().text).toParagraphs
      sizes_alone = pieces[2].filterIt(it.allIt(it[1] == 0))
    var amiss = 0
    for asked in sizes_alone:
      let lengths = asked.mapIt(paragraphs[it[0]].len)
      if lengths.foldl(a + b, 0) > LENGTH_PIECES + 2 * lengths[^1]: inc amiss
    expectThat sizes[0].len == 1 and sizes[0][0] <= paragraphs[0].b + 2, "edit of read book " &
        "posts paragraph that it changes alone; got parts of `" & $sizes[0] & "` units"
    expectThat sizes[1].len + pieces[1].len + sizes[2].len == 0,
        "structure and its tree ask no read of read book; got `" & $(sizes[1], sizes[2]) & "`"
    expectThat pieces[2].len > sizes_alone.len and sizes_alone.len > 1 and amiss == 0 and
        pieces[2].allIt(it.len == 1 or it.allIt(it[1] == 0)),
        "tab of tree posts drawing of one paragraph, or sizes for text of at most `" &
        $LENGTH_PIECES & "` units and one paragraph; got `" & $amiss & "` amiss of `" &
        $pieces[2].len & "` answers, `" & $sizes_alone.len & "` of them sizes"
  ended TestBook.Edit

  # pa nu cenba pa ju'agri poi se viska cu basti le pagbu pe le ju'agri po'o to `#1457D4 a` toi
  #   .i ro drata ju'agri cu stali le pagbu .e le linji be vo'a
  #   .i ku'i le gunka cu benji ro ju'agri
  #   .i le papri cu pixra no ju'agri poi na cenba
  var at = -1
  if works.len == 1:
    scrolledTo(heightPage() / 2)
    await loadsSettled()
    unitSeenScrolled()
    await loadsSettled()
    let
      start = startInView()
      paragraphs = ($current().text).toParagraphs
      found = paragraphs.findIt(it.a <= start and start <= it.b)
    expectThat found >= 0, "middle of book shows start of one drawn unit; got start `" & $start &
        "`"
    if found >= 0:
      at = paragraphs[found].a
      unitsWatched()
      let
        (chains, last) = (chainsHeld(), current().words.high)
        (chain_first, chain_last) = (chains[0], chains[last])
      editor.focused
      selected(at, at)
      editor.inputted("insertText", "a")
      editor.unfocused
      for k in 0..<WAIT_BOOK:
        if not isWaiting() and not isUnread(): break
        await nextFrame()
      let
        removed = unitsRemoved()
        outside = removed.filterIt(it < at or it > paragraphs[found].b + 1)
        chains_after = chainsHeld()
      expectThat removed.len > 0 and outside.len == 0, "edit replaces drawn units of its " &
          "paragraph `" & $at & ".." & $(paragraphs[found].b + 1) & "` alone; got starts `" &
          $outside & "` outside it, of `" & $removed.len & "` replaced"
      # pa nu cenba cu basti le liste pe `Lookups` pe le ju'agri pe vo'a po'o to `#1457D4 a` toi
      #   .i ro drata ju'agri cu stali le liste be vo'a
      #   .i se ki'u bo le temci be pa pagbu cu na zenba le klani be le se ciska
      let (is_first_kept, is_last_kept) = (chains_after[0].isSameObject(chain_first),
          chains_after[current().words.high].isSameObject(chain_last))
      expectThat is_first_kept and is_last_kept, "edit keeps index of first and last word of " &
          "book, and builds none of it again; got first kept `" & $is_first_kept &
          "`, last kept `" & $is_last_kept & "`, for edit at `" & $at & "` of `" &
          $current().text.unitsCounted & "` letters"
      expectThat isIndexFresh(), "index after edit equals index built anew from whole text"
  ended TestBook.Place

  # le papri cu facki le se viska ta'i le stuzi be lo pagbu ca lo nu le gunka cu tcidu
  #   .i ku'i le papri na sisku pa dacti bu'u pa stuzi pe le se viska to `#1457D4 a` toi
  #   .i pa nu sisku cu rinka lo nu le papri cu ganra ro dacti ba lo nu pa pagbu cu se ciska
  if works.len == 1 and at >= 0:
    hitsWatched()
    selected(at, at)
    editor.inputted("insertText", " ")
    let top = heightPage() / 2
    for k in 0..<WAIT_BOOK:
      if k < FRAMES_LOADS: scrolledTo(top + float(k * 40))
      if k > 0 and not isWaiting() and not isUnread(): break
      await nextFrame()
    let hits = hitsCounted()
    expectThat hits == 0, "page finds view during read with no hit test of point; got `" &
        $hits & "` hit tests"
    scrolledTo(0)
  ended TestBook.View

  # ro nu cenba cu curmi lo nu ro liste pe `Lookups` cu mintu ro liste poi cnino se zbasu
  #   .i pa nu cenba cu jmina pa lerfu .a pa kunti lerfu .a pa ju'agri gi'a jorne re ju'agri
  #   .i ri fasnu bu'u le pamoi .a le midju .a le romoi ju'agri
  #   .i pa nu cenba poi jmina pa lerfu .a pa kunti lerfu cu basti le liste pe ri po'o
  #       to `#1457D4 a` toi
  #   .i ro valsi pe pa ju'agri poi na cenba cu stali le liste be vo'a
  #   .i ji'a pa nu cenba poi jmina pa ju'agri gi'a jorne re ju'agri cu go'i to `#1489D10 b` toi
  var failed, failed_paragraphs: seq[string]
  if works.len == 1:
    for edit in EditIndex:
      for place in PlaceIndex:
        let
          text = $current().text
          paragraphs = text.toParagraphs
          paragraph = case place
            of PlaceIndex.First: 0
            of PlaceIndex.Middle: paragraphs.len div 2
            of PlaceIndex.Last: paragraphs.high
          # le nu jorne cu jorne le ju'agri `paragraph` le ju'agri poi lidne ri
          #   .i ku'i le pamoi ju'agri cu se jorne le remoi ju'agri
          joined = if paragraph == 0: 0..1 else: paragraph - 1 .. paragraph
          changed = if edit == EditIndex.Join: joined else: paragraph..paragraph
          (chains, words_high) = (chainsHeld(), current().words.high)
          # le liste cu se basti ca lo nu cenba gi'e ponse lo stuna'u poi cnino
          #   .i se ki'u bo le cipra cu jgari le liste be le pamoi .e le romoi valsi pu le nu cenba
          (chain_first, chain_last) = (chains[0], chains[words_high])
        var middle = (paragraphs[paragraph].a + paragraphs[paragraph].b) div 2
        while middle > paragraphs[paragraph].a and text[middle] != ' ': dec middle
        editor.focused
        case edit
        of EditIndex.Letter:
          selected(paragraphs[paragraph].a, paragraphs[paragraph].a)
          editor.inputted("insertText", "a")
          editor.unfocused
        of EditIndex.Space:
          selected(paragraphs[paragraph].a, paragraphs[paragraph].a)
          editor.inputted("insertText", " ")
        of EditIndex.Split:
          selected(middle, middle)
          editor.inputted("insertText", "\n\n")
        of EditIndex.Join:
          selected(paragraphs[joined.a].b + 1, paragraphs[joined.b].a)
          editor.inputted("insertText", " ")
        for k in 0..<WAIT_BOOK:
          if not isWaiting() and not isUnread(): break
          await nextFrame()
        let chains_after = chainsHeld()
        if not isIndexFresh(): failed.add $edit & " at " & $place & ": index is not fresh"
        var renewed: seq[string]
        if changed.a > 0 and not chains_after[0].isSameObject(chain_first):
          renewed.add $edit & " at " & $place & ": first word got new index"
        if changed.b < paragraphs.high and
            not chains_after[^1].isSameObject(chain_last):
          renewed.add $edit & " at " & $place & ": last word got new index"
        if edit in {EditIndex.Split, EditIndex.Join}: failed_paragraphs.add renewed
        else: failed.add renewed
    expectThat failed.len == 0, "each edit leaves index equal to index built anew, and edit " &
        "of letter or space keeps index of each word outside its paragraph; got `" &
        failed.join(", ") & "`"
  ended TestBook.Index

  # pa nu cenba pa ju'agri pe le fanmo be le selfi'i cu rinka lo nu le gunka cu tcidu ro ju'agri
  #   .i le gunka cu tcidu le ju'agri poi jibni le se viska pu le drata ju'agri to `#1457D4 a` toi
  #   .i se ki'u bo pa pagbu be pa ju'agri poi gapru le se viska cu se basti pu pa pagbu poi zvati
  #       le girzu be ri gi'e na se basti
  #   .i ku'i le pagbu poi na se basti cu ponse le stuna'u poi pu du le stuna'u be ri
  #   .i ro pagbu cu zvati pa girzu ta'i le porsi be le selci'a
  #   .i no girzu cu kunti
  if works.len == 1:
    let at = current().words[^WORDS_SPLIT_END].s
    scrolledTo(heightPage())
    await loadsSettled()
    editor.focused
    selected(at, at)
    editor.inputted("insertText", "\n\n")
    for k in 0..<WAIT_BOOK:
      if not isWaiting() and not isUnread(): break
      await nextFrame()
    await loadsSettled()
    let
      ordered = unitsOrdered()
      words = chunksWords()
      over = words.countIt(it[0] >= 2 and it[1] > 2 * WORDS_CHUNK)
    expectThat ordered[0] > 0 and ordered[1] == 0 and ordered[2] == 0, "edit keeps each unit " &
        "in order of text, and leaves no chunk empty; got `" & $ordered[1] & "` of `" &
        $ordered[0] & "` units out of order and `" & $ordered[2] & "` empty chunks"
    expectThat over == 0, "edit leaves no chunk of two or more units with over `" &
        $(2 * WORDS_CHUNK) & "` words; got `" & $over & "` chunks"
    scrolledTo(0)
  ended TestBook.Reread

  # pa nu cenba poi jmina pa ju'agri gi'a jorne re ju'agri cu basti le liste pe ri po'o
  #   .i le pu cipra cu jgari ro srera be ti
  if works.len == 1:
    expectThat failed_paragraphs.len == 0, "edit that splits or joins paragraphs keeps index of " &
        "each word outside them; got `" & failed_paragraphs.join(", ") & "`"
  ended TestBook.IndexParagraphs


proc textTested(editor: JsObject, script: cstring, is_refused: bool) {.async.} =
  ## cipra lo se jarco be lo selci'a .e lo nu cenba be lo selci'a
  ##   .i `script` cu du le samtci pe le papri to `scriptText` toi
  ##   .i le remoi pagbu pe ro cipra cu zvati `screenTested` ki'u lo nu re papri cu ka'e fasnu ca pa
  ##       temci to `#2243` toi
  expectThat attributed(".page", "lang") == "en" and $stored() == "",
      "page starts in English, and keeps no language that nobody chose"
  expectThat languagesAmiss("en") == "", "each word of shell names English; got `" &
      $languagesAmiss("en") & "`"
  expectThat attributed("#card-said", "aria-live") == "polite" and
      displayed("#card-said") != "none" and displayed(".side") == "none",
      "line that screen reader speaks stands ready before first card opens"
  let title = $DOCUMENT.title.to(cstring)
  expectThat shown("h1 .sub") == CAPTIONS[Caption.Heading][Language.English] and
      title.startsWith("Delegations › "), "heading is English, and title opens with path"
  expectThat attributed("[data-value=\"en\"]", "aria-pressed") == "true",
      "English button is pressed"
  expectThat attributed("[data-value=\"meaning\"]", "aria-pressed") == "true" and
      attributed("[data-value=\"role\"]", "aria-pressed") == "false",
      "bars give meaning at first"
  expectThat not DOCUMENT.getElementById("set-classes").checked.to(bool) and
      cstring("no-gloss").isLayerHidden, "word classes are off at first"
  expectThat not DOCUMENT.getElementById("set-glosses").checked.to(bool) and
      cstring("no-english").isLayerHidden, "glosses are off at first"
  for action in ACTIONS_MENU + {Action.Next, Action.Menu, Action.Close}:
    let selector = cstring("kbd[data-shortcut=\"" & $action & "\"]")
    expectThat shown(selector) == shownFirst(action), "hint shows key: " & $action
  for (action, selector) in [(Action.Names, "[data-value=\"meaning\"]"),
      (Action.Names, "[data-value=\"role\"]"), (Action.Bars, "#set-bars"),
      (Action.Quotes, "#set-quotations"), (Action.Glosses, "#set-glosses"),
      (Action.Classes, "#set-classes"), (Action.Colours, "#set-colours"),
      (Action.Spelling, "#set-spelling"), (Action.Speech, "[data-value=\"en\"]"),
      (Action.Speech, "[data-value=\"jbo\"]")]:
    expectThat attributed(cstring(selector), "aria-keyshortcuts") == ariaFirst(action),
        "control that takes focus names key for assistive technology: " & selector
  expectThat languageHeld("#editor") == "jbo", "Lojban of box takes its language on English page"
  expectThat displayed(".blank") == "none", "hint of empty box hides while box holds text"
  ended "Page starts in English, with meaning on and word classes off, and a key beside each switch"

  drawn(cstring(TEXT_CLL).toModel(true), none((int, int, bool)))
  await settled()
  let klama = wordAt("klama")
  expectThat klama >= 0, "CLL 9.18 holds klama"
  for label in LABELS_ENGLISH:
    expectThat label in namesDrawn(), "bar of sumti takes name of its place: " & label
    expectThat label in labelsShown(), "name of place shows with no choice: " & label
  discard DOCUMENT.querySelector("[data-value=\"role\"]").click()
  expectThat namesDrawn().allIt(not it.startsWith("x")), "role takes names of places away"
  expectThat attributed("[data-value=\"role\"]", "aria-pressed") == "true", "role is pressed"
  discard DOCUMENT.querySelector("[data-value=\"meaning\"]").click()
  expectThat LABELS_ENGLISH.allIt(it in namesDrawn()), "meaning gives names of places back"
  editor.focused
  let last = current().words[^1].e
  selected(last, last)
  editor.inputted("insertText", " ")
  await settled()
  expectThat current().places.len > 0 and LABELS_ENGLISH.allIt(it in namesDrawn()),
      "text read after edit keeps names of places"
  drawn(cstring(TEXT_VOCATIVE).toModel(true), none((int, int, bool)))
  await settled()
  expectThat CAPTIONS[Caption.Addressee][Language.English] in namesDrawn() and
      LABEL_VOCATIVE in namesDrawn(), "sumti after coi names addressee, and bridi keeps places"
  drawn(cstring(TEXT_CLL).toModel(true), none((int, int, bool)))
  await settled()
  ended "Each bar of sumti in place of bridi or after coi carries its name, and switch hides names"

  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $klama & "\"]")).click()
  expectThat chosenKey() == "w" & $klama, "click on klama moves lesson to it"
  expectThat shown("#lesson table.places caption") == CAPTIONS[Caption.Here][Language.English],
      "table of places takes its caption"
  let rows = queryAll("#lesson table.places tr")
  expectThat rows.len == PLACES_KLAMA.len, "table lists each place of klama"
  for k, row in rows:
    if k >= PLACES_KLAMA.len: break
    let (name, filler) = PLACES_KLAMA[k]
    expectThat $row.getAttribute("data-place").to(cstring) == $(k + 1), "row is place x" & $(k + 1)
    expectThat $row.querySelector("td.name").textContent.to(cstring) == name,
        "row names place x" & $(k + 1) & ": " & name
    if filler.len > 0:
      expectThat $row.querySelector("td.filler").textContent.to(cstring) == filler,
          "row gives sumti of place x" & $(k + 1) & ": " & filler
    else:
      expectThat $row.querySelector("td.none").textContent.to(cstring) ==
          CAPTIONS[Caption.NotSaid][Language.English], "row says place is not said: x" & $(k + 1)
  discard DOCUMENT.querySelector("#lesson tr[data-place=\"1\"] td.filler button").click()
  expectThat chosenKey().startsWith("b") and shown("#lesson q.words") == "la bastn",
      "click on sumti of place moves lesson to its bar"
  expectThat shown("#lesson .fills") == FILLED_DESTINATION, "lesson of sumti names its place"
  ended "Card of brivla lists each place, its name and its sumti, and says when no sumti fills it"

  editor.focused
  let word = current().words[klama]
  selected(word.s + 1, word.s + 1)
  editor.keyed("Escape", "Escape", false, false)
  editor.keyed("ArrowUp", "ArrowUp", true, false)
  expectThat chosenKey() == "w" & $klama, "Alt+ArrowUp picks word at caret"
  expectThat DOCUMENT.querySelector("#lesson [data-action=\"narrower\"]").isNull,
      "word picked from caret offers no narrower part"
  editor.keyed("ArrowUp", "ArrowUp", true, false)
  expectThat chosenKey().startsWith("b") and shown("#lesson q.words") == "se klama",
      "Alt+ArrowUp picks bar that holds word"
  expectThat not DOCUMENT.querySelector("#lesson [data-action=\"narrower\"]").isNull,
      "wider part offers narrower part"
  editor.keyed("ArrowDown", "ArrowDown", true, false)
  expectThat chosenKey() == "w" & $klama, "Alt+ArrowDown goes back to word"
  # le cuxna pe le batke cu xruti le selci'a to `#1561` toi
  for action in [$Action.Wider, $Action.Narrower]:
    let button = DOCUMENT.querySelector(cstring("#lesson [data-action=\"" & action & "\"]"))
    expectThat not button.isNull, "card offers button: " & action
    if button.isNull: continue
    button.focused
    discard button.click()
    expectThat focusedAction() == "#editor", "button of card gives focus back to text: " & action
  for action in [Action.Wider, Action.Close]:
    let button = cstring("#lesson [data-action=\"" & $action & "\"]")
    expectThat attributed(button, "aria-keyshortcuts") == ariaFirst(action),
        "button of card names its key: " & $action
  expectThat shown("#lesson [data-action=\"wider\"] kbd") == shownFirst(Action.Wider),
      "button of wider part shows its key"
  expectThat attributed("#lesson [data-action=\"close\"]", "title") ==
      shownFirst(Action.Close), "close button names its key on hover"
  editor.keyed("Escape", "Escape", false, false)
  expectThat shown("#start > span:not(.hint)") == CAPTIONS[Caption.Start][Language.English] and
      displayed(".side") == "none", "Escape closes card, and sidebar hides"
  ended "Alt+ArrowUp and Alt+ArrowDown pick wider and narrower parts from caret, and Escape closes"

  let mi = wordAt("mi")
  editor.focused
  selected(word.s + 1, word.s + 1)
  editor.keyed("ArrowUp", "ArrowUp", true, false)
  editor.keyed("ArrowUp", "ArrowUp", true, false)
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $mi & "\"]")).click()
  expectThat chosenKey() == "w" & $mi, "click on mi moves lesson to it"
  expectThat DOCUMENT.querySelector("#lesson [data-action=\"narrower\"]").isNull,
      "part clicked offers no narrower part"
  editor.keyed("ArrowDown", "ArrowDown", true, false)
  expectThat chosenKey() == "w" & $mi, "Alt+ArrowDown keeps part clicked"
  editor.keyed("Escape", "Escape", false, false)
  selected(word.s + 1, word.s + 1)
  editor.keyed("ArrowUp", "ArrowUp", true, false)
  editor.keyed("ArrowUp", "ArrowUp", true, false)
  drawn(cstring("mi").toModel(true), none((int, int, bool)))
  discard DOCUMENT.querySelector("#editor [data-w=\"0\"]").click()
  editor.keyed("ArrowDown", "ArrowDown", true, false)
  expectThat chosenKey() == "w0", "Alt+ArrowDown after new text keeps part clicked"
  drawn(cstring(TEXT_CLL).toModel(true), none((int, int, bool)))
  await settled()
  editor.keyed("Escape", "Escape", false, false)
  ended "Way back of Alt+ArrowDown holds only parts that Alt+ArrowUp left, in text now read"

  let
    meaning = DOCUMENT.querySelector("[data-value=\"meaning\"]")
    code_meaning = cstring(codeFirst(Action.Names))
  editor.keyed(code_meaning, "", true, true)
  expectThat $meaning.getAttribute("aria-pressed").to(cstring) == "true",
      "Ctrl with key gives role no place"
  editor.keyed(code_meaning, "", true, false)
  expectThat $meaning.getAttribute("aria-pressed").to(cstring) == "false", "Alt+M gives role"
  editor.keyed(code_meaning, "", true, false)
  expectThat $meaning.getAttribute("aria-pressed").to(cstring) == "true",
      "Alt+M gives meaning back"
  for (action, id, class_name) in [(Action.Bars, "set-bars", "no-bars"),
      (Action.Glosses, "set-glosses", "no-english"),
      (Action.Classes, "set-classes", "no-gloss"), (Action.Colours, "set-colours", "no-colours"),
      (Action.Spelling, "set-spelling", "")]:
    let
      toggle = DOCUMENT.getElementById(cstring(id))
      code = cstring(codeFirst(action))
      was = toggle.checked.to(bool)
    editor.keyed(code, "", true, true)
    expectThat toggle.checked.to(bool) == was, "Ctrl with key flips no switch: " & id
    editor.keyed(code, "", true, false)
    expectThat toggle.checked.to(bool) != was, "key flips switch: " & id
    if class_name.len > 0:
      expectThat cstring(class_name).isLayerHidden == was,
          "key shows or hides layer: " & id
    editor.keyed(code, "", true, false)
    expectThat toggle.checked.to(bool) == was, "key flips switch back: " & id
  ended "Alt with M, R, G, C, K and A each flips its switch, and Ctrl with key flips none"

  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $klama & "\"]")).click()
  for (selector, code) in [("span", "jbo"), ("span:nth-child(2)", "en")]:
    expectThat languageHeld(cstring("#card-said > " & selector)) == code,
        "line that screen reader speaks names language of each part on English page: " & selector
  editor.keyed("KeyL", "", true, false)
  expectThat attributed(".page", "lang") == "jbo", "Alt+L marks page as Lojban"
  for k in 0..1: await nextTask()  # le papri cu ciska le vreji ba lo nu ri jarco
  expectThat $stored() == "jbo", "page remembers Lojban"
  expectThat languagesAmiss("jbo") == "", "root and each word of shell name Lojban; got `" &
      $languagesAmiss("jbo") & "`"
  expectThat shown("h1 .sub") == CAPTIONS[Caption.Heading][Language.Lojban] and
      $DOCUMENT.title.to(cstring) == title, "heading is Lojban, and title stays path"
  expectThat attributed("[data-value=\"jbo\"]", "aria-pressed") == "true",
      "Lojban button is pressed"
  expectThat shown(cstring("#" & attributed("#editor", "aria-labelledby"))) ==
      CAPTIONS[Caption.Typed][Language.Lojban], "box takes Lojban name"
  expectThat chosenKey() == "w" & $klama, "switch of language keeps card"
  expectThat shownAll("#lesson td.name") == [2, 1, 3, 4, 5].mapIt(described("klama", it).get),
      "table names each place in Lojban, in order of converted selbri"
  expectThat languageHeld("#lesson table.places caption") == "jbo",
      "Lojban caption of card takes its language"
  # lo glico pe le liste cu cusku le bangu be vo'a ne'i ro karda .e le liste be lo se zukte
  for selector in ["#lesson .meaning", "#lesson .entry p", "#lesson .entry .credit"]:
    expectThat languageHeld(cstring(selector)) == "en",
        "English of card keeps its language on Lojban page: " & selector
  for (selector, code) in [("span", "jbo"), ("span:nth-child(2)", "jbo"),
      ("span:last-child", "en")]:
    expectThat languageHeld(cstring("#card-said > " & selector)) == code,
        "line that screen reader speaks names language of each part: " & selector
  expectThat shown("#lesson td.none") == CAPTIONS[Caption.NotSaid][Language.Lojban],
      "table says not said in Lojban"
  expectThat LABELS_LOJBAN.allIt(it in namesDrawn()), "bars take Lojban names of places"
  expectThat shown("#status") == "1 jufra · no srera", "status is Lojban"
  expectThat attributed(".state", "title").startsWith("6 valsi"), "counts of status are Lojban"
  # pa sumti poi pa tcita pe `FA` cu lidne ke'a cu jarco le jbocme be le stuzi po'o to `#1186` toi
  drawn(cstring(TEXT_TAG).toModel(true), none((int, int, bool)))
  await settled()
  expectThat labelAt(barInnermost(Category.Tagged, wordAt("fi"))) == "k3" and
      labelAt(barInnermost(Category.Sumti, wordAt("zarci"))) == described("klama", 3).get,
      "tag of FA names number in Lojban, and its sumti Lojban name of place"
  # le selci'a be pa tanru cu glico ki'u lo nu le liste cu ponse lo glico smuni po'o to `#1186` toi
  drawn(cstring(TANRU_GLOSSES[0][0]).toModel(true), none((int, int, bool)))
  await settled()
  expectThat labelAt(barInnermost(Category.Tanru, wordAt(TANRU_GLOSSES[0][1]))) ==
      TANRU_GLOSSES[0][2], "tanru names English glosses of its parts on Lojban page"
  drawn(cstring(TEXT_CLL).toModel(true), none((int, int, bool)))
  await settled()
  discard DOCUMENT.querySelector("#editor .cell [data-b]").click()
  for selector in ["#lesson .titles .kind span:last-child", "#lesson p.meaning", "#lesson li .en"]:
    let node = DOCUMENT.querySelector(cstring(selector))
    expectThat not node.isNull and (languageHeld(cstring(selector)) == "en" or
        languageHeld(cstring(selector & " span:last-child")) == "en"),
        "English of card of bar keeps its language on Lojban page: " & selector
  expectThat languageHeld("#card-said > span:nth-child(2) > span:last-child") == "en",
      "English inside Lojban part of card keeps its language as screen reader speaks it"
  editor.keyed("Escape", "Escape", false, false)
  expectThat pressed("#palette-open"), "button opens palette on Lojban page"
  let sought = DOCUMENT.getElementById("palette-input")
  sought.searched("klama")
  for (selector, code) in [(".word .title", "jbo"), (".word .title ~ span", "en"),
      (".word .definition", "en"), (".word .word-top > .k", "jbo")]:
    expectThat languageHeld(cstring("#palette-list " & selector)) == code,
        "row of word names language of each part: " & selector
  sought.keyed("Escape", "Escape", false, false)
  discard DOCUMENT.querySelector("[data-value=\"en\"]").click()
  for k in 0..1: await nextTask()
  expectThat attributed(".page", "lang") == "en" and $stored() == "en",
      "English button gives English back"
  expectThat shown("#status") == "1 sentence · no problems", "status is English"
  expectThat attributed(".state", "title").startsWith("6 words"), "counts of status are English"
  ended "Switch of labels writes each caption in Lojban, keeps card, and remembers choice"

  drawn(cstring(TEXT_TAG).toModel(true), none((int, int, bool)))
  await settled()
  let
    verb = wordAt("klama")
    market = wordAt("zarci")
    breaks = queryAll("#editor .brk")
  expectThat breaks.len == 1, "second sentence opens its own line"
  expectThat $textAfter("#editor .brk") == ".", "pause before .i moves to line of its sentence"
  expectThat $current().text == TEXT_TAG, "line of sentence leaves text as it was"
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $verb & "\"]")).click()
  expectThat shown("#lesson .kind") == KINDS[Group.Predicate][Language.English] & " · brivla",
      "card names group and class of word"
  expectThat shown("#lesson tr[data-place=\"3\"] td.filler") == "fi lo zarci",
      "place keeps tag that puts its sumti there"
  expectThat shown("#lesson .key") == "come", "card gives English gloss of word"
  expectThat shown("#lesson .note") ==
      tagged(Language.English, "fi", "lo zarci", 3, "klama", some("origin")),
      "card says which place tag puts sumti in"
  expectThat shownAll("#lesson .path button").anyIt(it.startsWith("sumti · d2 ")),
      "path names place of sumti that holds word"
  expectThat attributed(".page", "class").contains("carded"), "page marks card as open"
  discard DOCUMENT.querySelector("#lesson .close").click()
  expectThat chosenKey() == "" and not attributed(".page", "class").contains("carded"),
      "close button closes card"
  let beside = DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $market & "\"]")).closest(
      cstring(".col")).querySelector(".ann")
  for (switch, part, gloss) in [("set-glosses", "::after", "market"),
      ("set-classes", "::before", "BRIVLA")]:
    expectThat beside.drawnBeside(cstring(part)) == "none", "page draws no text of `" & switch &
        "` while it is off"
    discard DOCUMENT.getElementById(cstring(switch)).click()
    expectThat beside.drawnBeside(cstring(part)) == cstring("\"" & gloss & "\""),
        "switch `" & switch & "` draws `" & gloss & "` under word; got `" &
        $beside.drawnBeside(cstring(part)) & "`"
    discard DOCUMENT.getElementById(cstring(switch)).click()
  ended "Card gives group, gloss, place tag and path, each sentence opens line, and glosses show"

  expectThat not DOCUMENT.getElementById("set-structure").checked.to(bool) and
      DOCUMENT.getElementById("structure").hidden.to(bool), "structure is off at first"
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  expectThat not DOCUMENT.getElementById("structure").hidden.to(bool),
      "Alt+U shows structure"
  expectThat DOCUMENT.getElementById("view-tree").childElementCount.to(int) == 0 and
      DOCUMENT.getElementById("view-nif").childElementCount.to(int) == 0,
      "page builds no tree and no NIF while tab of boxes shows"
  let
    seen = wordAt("mi")
    second = current().words.len - 1
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $seen & "\"]")).click()
  expectThat shownAll("#trail button")[0] == "sentence 1", "trail opens with sentence of word"
  expectThat attributed(".page", "class").contains("structured") and barsHidden() == 0,
      "each sentence keeps its bars while structure shows"
  expectThat not DOCUMENT.querySelector("#view-boxes .n.here").isNull, "box of word is marked"
  expectThat shownAll("#view-boxes .lab").anyIt(it == "d2 of djica"),
      "box of sumti names its place of brivla"
  expectThat shownAll("#view-boxes .lf .sm").anyIt(it == "KOhA · d1 of djica"),
      "leaf of sumti of one word names its place"
  let place = DOCUMENT.querySelector("#view-boxes .n .n")
  place.hovered
  let bar = current().bars[place.getAttribute("data-b").to(cstring).`$`.parseInt]
  expectThat (bar.first .. bar.last).toSeq.allIt(not DOCUMENT.querySelector(cstring(
      "#editor .w.pt[data-w=\"" & $it & "\"]")).isNull), "box marks its words in text"
  discard place.click()
  expectThat chosenKey() == "b" & $place.getAttribute("data-b").to(cstring),
      "click on box opens card of its bar"
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $second & "\"]")).click()
  expectThat shownAll("#trail button")[0] == "sentence 2", "trail follows word into sentence 2"
  expectThat barsHidden() == 0, "each sentence keeps its bars once word moves into sentence 2"
  discard DOCUMENT.getElementById("tab-tree").click()
  expectThat attributed("#tab-tree", "aria-selected") == "true" and
      not DOCUMENT.getElementById("view-tree").hidden.to(bool) and
      DOCUMENT.getElementById("view-boxes").hidden.to(bool), "tab of tree shows tree alone"
  await settled()
  expectThat not DOCUMENT.querySelector("#view-tree svg g").isNull,
      "tree of structure draws text"
  expectThat DOCUMENT.getElementById("view-boxes").childElementCount.to(int) == 0,
      "page builds no boxes while tab of tree shows"

  # pa nu fukpi fi `NIF` cu zbasu no linji poi le papri cu jarco ke'a
  clipboardFaked()
  expectThat pressed("#palette-open"), "button opens palette for NIF before tab of NIF opened"
  let input_first = DOCUMENT.getElementById("palette-input")
  input_first.searched("NIF")
  input_first.keyed("Enter", "Enter", false, false)
  await copyAnswered()
  expectThat $clipboardHeld() == nifRead($current().text), "copy as NIF needs no tab of NIF"
  discard DOCUMENT.getElementById("tab-nif").click()
  await settled()
  expectThat shown("#view-nif") == nifRead($current().text), "tab of NIF shows NIF of text"
  discard DOCUMENT.getElementById("tab-boxes").click()
  proc placeStructure(): (float, float) =
    ## le zunle .e le gapru be le tricu
    let r = DOCUMENT.getElementById("structure").getBoundingClientRect()
    (r.left.to(float), r.top.to(float))
  let (left_card, top_card) = placeStructure()
  expectThat displayed("#lesson") == "block" and left_card > 0.0, "sidebar holds card and structure"
  editor.keyed("Escape", "Escape", false, false)
  let (left_alone, top_alone) = placeStructure()
  expectThat displayed("#lesson") == "none" and left_alone == left_card and top_alone < top_card,
      "structure alone takes whole sidebar"
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  expectThat DOCUMENT.getElementById("structure").hidden.to(bool), "Alt+U hides structure"
  expectThat displayed(".side") == "none" and barsHidden() == 0 and
      not attributed(".page", "class").contains("structured"),
      "sidebar and each mark of structure go with structure"
  editor.keyed("Escape", "Escape", false, false)
  ended "Structure gives boxes of sentence at word, its trail, tree and NIF, tied to text"

  # le gunka cu pixra le tricu za'u re'u ca ro nu le prenu cu cuxna pa bangu to `treesAsked` toi
  #   .i lo tricu poi darno le se viska cu se pixra ca no da
  #   .i ku'i lo cmene be ri cu cenba ji'a to `treeAmiss` toi
  drawn(cstring(TEXT_STOPPED & ("\n\n" & TEXT_CLEAN).repeat(COUNT_FAR)).toModel(true),
      none((int, int, bool)))
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  discard DOCUMENT.getElementById("tab-tree").click()
  await settled()
  for language in [Language.English, Language.Lojban, Language.English]:
    if $language != attributed(".page", "lang"):
      editor.keyed(cstring(codeFirst(Action.Speech)), "", true, false)
      await settled()
    let reason = "cu\n" & language.stopped(["bridi-tail"])
    expectThat shownAll("#view-tree title").anyIt(it.startsWith(reason)), "tree says in " &
        $language & " why grammar stops; got `" & $shownAll("#view-tree title") & "`"
    expectThat treeAmiss(linesNif($current().text), language) == "", "tree draws each mark in " &
        $language & "; got `" & treeAmiss(linesNif($current().text), language) & "`"
  # pa se spuda bau le pu bangu cu klama ba lo nu le prenu cu xruti le ca bangu
  editor.keyed(cstring(codeFirst(Action.Speech)), "", true, false)
  for k in 0..<WAIT_MOST:
    if IS_PIECE_PENDING: break
    await nextFrame()
  expectThat IS_PIECE_PENDING, "page asks for tree in Lojban"
  editor.keyed(cstring(codeFirst(Action.Speech)), "", true, false)
  await settled()
  expectThat treeAmiss(linesNif($current().text), Language.English) == "",
      "answer in language that person left changes no tree; got `" &
      treeAmiss(linesNif($current().text), Language.English) & "`"
  discard DOCUMENT.getElementById("tab-boxes").click()
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  ended "Tree says in language of page why grammar stops, also once person picks other language"

  # pa mupli poi basti le selci'a ca lo nu le tricu cu se jarco cu rinka lo nu le tricu cu tcidu
  #     le mupli
  drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
  await settled()
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("dunda") & "\"]")).click()
  expectThat shownAll("#trail button")[0] == "sentence 4", "trail opens with sentence of dunda"
  # le pluta be fi le valsi cu ka'e ponse za'u linji gi'e muvdu no tricu ne'i le pagbu be le mlana
  var places_view: seq[tuple[top, height: float]]
  for word in ["coi", "zarci"]:
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt(word) & "\"]")).click()
    await settled()
    let rects = ["structure", "view-boxes", "trail"].mapIt(DOCUMENT.getElementById(cstring(it))
        .getBoundingClientRect())
    places_view.add (rects[1].top.to(float) - rects[0].top.to(float), rects[2].height.to(float))
  expectThat places_view[0].height < places_view[1].height and
      abs(places_view[0].top - places_view[1].top) < 0.1, "path of word that wraps onto second " &
      "line moves no view of structure; got `" & $places_view & "`"
  let sample = sampleNamed(NAME_SHORT)
  discard sample.click()
  await settled()
  expectThat $current().text == $sample.getAttribute("data-sample").to(cstring),
      "sample replaces text"
  expectThat shownAll("#trail button").len > 0 and shownAll("#trail button")[0] == "sentence 1" and
      not shown("#view-boxes").contains("dunda"),
      "structure reads first sentence of sample, and no word of text before it; got `" &
      $shownAll("#trail button") & "` over `" & shown("#view-boxes").substr(0, 79) & "`"
  expectThat barsHidden() == 0, "each word of sample keeps its bars"
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  ended "Sample read while structure shows gives structure of its first sentence"

  # le tricu .e le liste be lo se zukte cu namcu le stuzi be le selbri poi zo se cu galfi ke'a
  #     to `D4 b` pe `#1186` toi
  #   .i se ki'u bo ri mintu le selci'a pe zo mi ne'i le se ciska
  drawn(cstring(TEXT_SE_TAG).toModel(true), none((int, int, bool)))
  await settled()
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("mi") & "\"]")).click()
  let boxes_converted = shownAll("#view-boxes .lab")
  expectThat "k1 of se klama" in boxes_converted and "k2 of se klama" in boxes_converted and
      not boxes_converted.anyIt(it.endsWith(" of klama")),
      "box of sumti names its place of converted selbri: " & $boxes_converted
  expectThat shownAll("#view-boxes .lf .sm").anyIt(it == "KOhA · k1 of se klama"),
      "leaf of sumti of one word names its place of converted selbri"
  editor.keyed("Escape", "Escape", false, false)
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  expectThat pressed("#palette-open"), "button opens palette for word before se"
  let search_box = DOCUMENT.getElementById("palette-input")
  search_box.searched("mi")
  expectThat shownAll("#palette-list [role=option] > span:first-child").anyIt(it ==
      "In this text: sentence 1, in mi, as k1 of se klama: the destination"),
      "row of word in text names its place of converted selbri"
  search_box.keyed("Escape", "Escape", false, false)
  # le selbri cu se cmene lo cmavo be `SE` .e le brivla poi le genturfa'i cu tcidu ke'a po'o
  #   .i se ki'u bo zo ui .e lo barda lerfu cu na pagbu le cmene
  drawn(cstring(TEXT_FREE).toModel(true), none((int, int, bool)))
  await settled()
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  let boxes_free = shownAll("#view-boxes .lab")
  expectThat "k1 of klama" in boxes_free and "k2 of klama" in boxes_free and
      not boxes_free.anyIt("KLAma" in it or " ui" in it),
      "box names selbri by its brivla as spoken, and no free word: " & $boxes_free
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  expectThat pressed("#palette-open"), "button opens palette for word before brivla in capitals"
  search_box.searched("mi")
  expectThat shownAll("#palette-list [role=option] > span:first-child").anyIt(it ==
      "In this text: sentence 1, in mi, as k1 of klama: the goer"),
      "row of word in text names selbri by its brivla as spoken"
  search_box.keyed("Escape", "Escape", false, false)
  ended "Structure and palette name place of converted selbri, as Architect chose in #1186"

  # pa nu cenba le ni ganra be le se ciska cu rinka lo nu le papri cu pixra le cmene
  drawn(cstring(TEXT_TAG).toModel(true), none((int, int, bool)))
  await settled()
  let text_column = DOCUMENT.querySelector(".text")
  for width in [cstring("420px"), cstring("")]:
    text_column.style.maxWidth = width
    for k in 0 ..< 3: await nextFrame()
    expectThat namesDrawn().anyIt(it.startsWith("d1 ")),
        "names of places stay once width of text changes: " & $width
  let resized = wordAt("klama")
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $resized & "\"]")).click()
  text_column.style.maxWidth = cstring("420px")
  for k in 0 ..< 3: await nextFrame()
  expectThat chosenKey() == "w" & $resized and
      not DOCUMENT.querySelector(cstring("#editor .w.hl[data-w=\"" & $resized & "\"]")).isNull,
      "card and its word stay once width of text changes"
  editor.keyed("Escape", "Escape", false, false)
  expectThat chosenKey() == "", "Escape closes card that width of text kept"
  text_column.style.maxWidth = cstring("")
  for k in 0 ..< 3: await nextFrame()
  ended "Change of width of text throws no error, and keeps names of places and card"

  # pa linji poi pagbu re linji be le se ciska cu ponse pa cmene po'o to `#1186` toi
  #   .i le cmene cu zvati le linji poi le pagbu be le linji cu traji lo ka clani bu'u ke'a
  #   .i ro fanmo poi le linji be le se ciska cu katna ke'a cu ponse lo dasri be lo cmalu sferi
  #       to `#1395` toi
  #   .i `TEXT_CUTS` cu jmina lo pagbu poi se katna re fanmo .e lo linji pe `half` .e `dash`
  for (text, width) in [(TEXT_RELATIVE, WIDTH_WRAPPED), (TEXT_CUTS, WIDTH_CUTS)]:
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    text_column.style.maxWidth = cstring(width)
    await settled()
    await rowsStilled()
    let wrapped = ($barsWrapped("#editor")).split(' ').filterIt(it.len > 0)
    expectThat wrapped.len >= WRAPPED_LEAST,
        "bars of sample that wrap at " & width & " meet floor: " & $wrapped.len
    expectThat $labelsAmiss("#editor") == "",
        "with no choice, each bar shows one label, on line of its widest piece, and no … as " &
        "label: " & width & ", " & $labelsAmiss("#editor")
    expectThat $dotsAmiss("#editor", PITCH_DOTS, DOTS_CUT, " ") == "",
        "with no choice, each end that a line cuts shows dots of its bar, and no other end does: " &
        width & ", " & $dotsAmiss("#editor", PITCH_DOTS, DOTS_CUT, " ")
    if text == TEXT_CUTS:
      let cases = ($dotsCases("#editor")).split(' ').mapIt(parseInt(it))
      expectThat cases[0] >= PIECES_BOTH_LEAST and cases[1] >= PIECES_HALF_LEAST and
          cases[2] >= PIECES_DASHED_LEAST,
          "pieces cut at both ends, of half bars and of dashed bars meet floors: " & $cases
    expectThat $labelsCrowded("#editor", LABELS_APART_LEAST) == "",
        "with no choice and lines that wrap, labels of one row stand apart: " & width & ", " &
        $labelsCrowded("#editor", LABELS_APART_LEAST)
    for bar in wrapped:
      let chosen = current().bars[parseInt(bar)].last
      await loadsSettled()  # le mlana poi kalri ja ganlo cu vimcu ro pagbu poi na se viska
      discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $chosen & "\"]")).click()
      await rowsStilled()
      expectThat $labelsAmiss("#editor") == "",
          "with last word of wrapped bar chosen, each bar shows one label, on line of its " &
          "widest piece, and no … as label: " & bar & ", " & $labelsAmiss("#editor")
      # le cmene be lo linji poi vasru le se cuxna valsi cu mulno gi'e gapru le dasri
      #   .i le cmene cu ka'e gapru le dasri to `#1395D1 a` toi
      expectThat $dotsAmiss("#editor", PITCH_DOTS, DOTS_CUT, cstring(barsHolding(chosen))) == "",
          "with last word of wrapped bar chosen, each end that a line cuts shows dots of its " &
          "bar: " & bar & ", " &
          $dotsAmiss("#editor", PITCH_DOTS, DOTS_CUT, cstring(barsHolding(chosen)))
      editor.keyed("Escape", "Escape", false, false)
  text_column.style.maxWidth = cstring("")
  for k in 0 ..< 3: await nextFrame()
  ended "Bar that wraps onto two lines shows its label once, on line of its widest piece, and " &
      "dots of its size at each end that line cuts"

  # pa pagbu poi pa lerfu po'o cu zvati ke'a zi'e poi le linji be le se ciska cu katna ke'a cu
  #     ponse le sferi ne'i vo'a to `IV.8` toi
  drawn(cstring(TEXT_DIGIT).toModel(true), none((int, int, bool)))
  await settled()
  let
    (key_viska, key_li, key_digit) = (wordAt("viska"), wordAt("li"), wordAt("5"))
    left_text = text_column.getBoundingClientRect().left.to(float)
  var width = boxWord("#editor", key_digit).right.to(float) - left_text
  # lo nu jdika le ni ganra cu katna le linji pu zo 5 po'o
  for _ in 0..<WAIT_MOST:
    let (top_li, top_digit) = (boxWord("#editor", key_li).top.to(float),
        boxWord("#editor", key_digit).top.to(float))
    if top_digit > top_li: break
    width -= 2
    text_column.style.maxWidth = cstring($width & "px")
    await nextFrame()
  await settled()
  await rowsStilled()
  let (top_viska, top_li, top_digit) = (boxWord("#editor", key_viska).top.to(float),
      boxWord("#editor", key_li).top.to(float), boxWord("#editor", key_digit).top.to(float))
  expectThat key_digit >= 0 and top_digit > top_li and top_li == top_viska,
      "word of one letter starts next line alone: " & $key_digit & ", " & $top_digit & " at " &
      $width
  expectThat $dotsAmiss("#editor", PITCH_DOTS, DOTS_CUT, " ") == "",
      "piece of one letter that line cuts holds its dots inside it, or after its name: " &
      $dotsAmiss("#editor", PITCH_DOTS, DOTS_CUT, " ")
  text_column.style.maxWidth = cstring("")
  for k in 0 ..< 3: await nextFrame()
  ended "Piece of one letter that line cuts holds its dots inside it, or after its name"

  # pa cmene poi le fanmo be le se ciska cu fendi ke'a cu se katna to `#1186` toi
  #   .i le se katna cmene cu fanmo fi `MARK_MORE`
  #   .i pa cmene poi lo bavla'i cmene cu fendi ke'a cu mulno gi'e muvdu le bavla'i fi lo pritu
  #   .i le cmene be ro linji poi se cuxna gi'a vasru le valsi poi se cuxna cu mulno
  drawn(cstring(TEXT_NEAR).toModel(true), none((int, int, bool)))
  text_column.style.maxWidth = cstring(WIDTH_WRAPPED)
  await settled()
  await rowsStilled()
  let pushes = ($labelsPushed("#editor")).split(", ").filterIt(it.len > 0)
  expectThat pushes.len >= PUSHES_LEAST,
      "with no choice, label that meets one before it moves right, and pushes meet floor: " &
      $pushes.len
  expectThat $labelsPast("#editor") == "",
      "with no choice and names of places near, no label passes right edge of text: " &
      $labelsPast("#editor")
  drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
  await settled()
  await rowsStilled()
  expectThat $labelsPast("#editor") == "",
      "with no choice, no label passes right edge of text: " & $labelsPast("#editor")
  text_column.style.maxWidth = cstring(WIDTH_LABEL_CUT)
  await settled()
  await rowsStilled()
  let cuts = ($labelsCut("#editor")).split('\n').filterIt(it.len > 0)
  expectThat cuts.len >= CUTS_LEAST,
      "labels cut at " & WIDTH_LABEL_CUT & " meet floor: " & $cuts.len
  for cut in cuts:
    let
      parts = cut.split('|')
      kept = parts[1][0 ..< parts[1].len - "…".len]
      bar = parseInt(parts[0])
    expectThat parts[1].endsWith("…") and parts[2].startsWith(kept),
        "cut label ends in … and keeps start of its text: " & cut
    expectThat parseFloat(parts[3]) < EDGE_NEAR,
        "label is cut only at right edge, and never where it meets next label: " & cut
    await loadsSettled()
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $current().bars[bar].first &
        "\"]")).click()
    await rowsStilled()
    expectThat $labelShown("#editor", bar) == labelChosen(bar),
        "with word chosen, each bar that holds it shows its label in full: " & cut & ", " &
        $labelShown("#editor", bar)
    editor.keyed("Escape", "Escape", false, false)
    await loadsSettled()
    discard DOCUMENT.querySelector(cstring("#editor .cell i[data-b=\"" & $bar & "\"]")).click()
    await rowsStilled()
    expectThat $labelShown("#editor", bar) == labelChosen(bar),
        "with bar chosen, it shows its label in full: " & cut & ", " & $labelShown("#editor", bar)
    editor.keyed("Escape", "Escape", false, false)
  text_column.style.maxWidth = cstring("")
  for k in 0..<3: await nextFrame()
  ended "Label past right edge ends in …, label that meets next one moves it right, and " &
      "chosen label shows in full"

  # pa nu ganlo le karda ca lo nu le cmene cu muvdu cu rinka no srera
  for wait in [2, 4, 8]:
    drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
    await settled()
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("poi") & "\"]")).click()
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await settled()
    for k in 0 ..< wait: await nextFrame()
    editor.keyed("Escape", "Escape", false, false)
    for k in 0 ..< 3: await nextFrame()
    expectThat chosenKey() == "", "Escape while names move closes card: " & $wait
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  ended "Escape while names move after structure reads text closes card and throws no error"

  # pa karda poi kalri ba pa nu ciska cu stali va'o lo nu le nu tcidu cu cenba no valsi be le
  #     ju'agri be ri to `keyKept` toi
  #   .i pa kunti lerfu cu ka'e cenba le stuzi be ro valsi po'o
  #   .i le prenu cu ka'e cuxna pa valsi pu lo nu le papri cu tcidu
  drawn(cstring("mi klama le zarci\n\ndo cadzu").toModel(true), none((int, int, bool)))
  await settled()
  editor.focused
  selected("mi klama".len, "mi klama".len)
  editor.inputted("insertText", " ")
  discard wordsShown("klama")[0].click()
  expectThat chosenKey() == "w1", "click after space opens card; got `" & chosenKey() & "`"
  await settled()
  await loadsStilled()
  expectThat chosenKey() == "w1", "read that changes no word keeps card opened before it; got `" &
      chosenKey() & "`"
  editor.keyed("Escape", "Escape", false, false)
  expectThat chosenKey() == "", "Escape closes card that read kept; got `" & chosenKey() & "`"
  ended "Card opened between edit and its read stays where read changes no word"

  # pa cnino selci'a cu ganlo le karda ji'a va'o lo nu pa batke cu muvdu le korbi pu lo nu pixra
  #     to `followed` .e `#1657` toi
  #   .i ki'u bo le nu tcidu le valsi pe le korbi cu pixra le cnino selci'a
  #   .i le papri poi ponse no gunka cu denpa pu lo nu tcidu
  #   .i se ki'u bo le batke cu lidne le nu pixra ca ro nu cipra
  for text in [cstring(TEXT_SENTENCES), "mi klama"]:
    drawn(cstring(TEXT_SENTENCES).toModel(true), none((int, int, bool)))
    await settled()
    discard wordsShown("zarci")[0].click()
    expectThat chosenKey() == "w3", "click opens card before text changes; got `" &
        chosenKey() & "`"
    editor.focused
    selected(0, unitsCounted(current().text))
    editor.inputted("insertFromPaste", text)
    editor.keyed("End", "End", false, false)
    for k in 0..<3: await nextFrame()
    await settled()
    expectThat current().text == text and chosenKey() == "", "text pasted over open card " &
        "closes it, and caret that moves before draw opens none; got `" & chosenKey() & "`"
  ended "Text pasted over open card closes it, also where caret moves before draw"

  # pa sumti cu jarco le cmene be le stuzi be vo'a to `#1186` toi
  #   .i pa tanru cu jarco le selci'a be ro pagbu be vo'a
  #   .i ro drata linji cu jarco le selci'a poi le jatna cu cuxna ke'a to `#1256` toi
  #   .i le kunti selci'a cu sinxa lo nu le linji cu jarco le klesi be vo'a po'o
  #   .i le se ciska cu cnita le mlana ze'a ti
  #   .i ki'u bo pa cmalu se ciska cu ponse no canlu be ro cmene
  editor.keyed(cstring(codeFirst(Action.Lines)), "", true, false)
  drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
  await settled()
  let
    labeled = [(Category.Selbri, wordAt("viska"), "see", "selbri"),
        (Category.Tanru, wordAt("melbi"), "beautiful nest", "tanru"),
        (Category.Unit, wordAt("melbi"), "", "tanru pagbu"),
        (Category.Bridi, wordAt("mi"), "see › ●●○", "bridi"),
        (Category.Clause, wordAt("poi"), "restrictive", "poi"),
        (Category.Abstraction, wordAt("nu"), "event", "nu"),
        (Category.Selbri, wordAt("nu"), "", "selbri"),
        (Category.Tagged, wordAt("fi"), "k3", "tcita sumti"),
        (Category.Sumti, wordAt("mi"), "v1 seer", "sumti"),
        (Category.Sumti, wordAt("ke'a"), "v2 seen thing", "sumti"),
        (Category.Sumti, wordAt("lo"), "b1 big thing", "sumti"),
        (Category.Sumti, wordAt("zarci"), "origin", "sumti"),
        (Category.Free, wordAt("coi"), "greetings", "zifre"),
        (Category.Number, wordAt("pa"), "1", "namcu")]
    viska = wordAt("viska")
  await rowsStilled()
  for (category, first, place, role) in labeled:
    let bar = barInnermost(category, first)
    expectThat bar >= 0 and labelAt(bar) == (if place.len > 0: place else: role),
        "sumti names its place, tag of FA its number, tanru gloss of its parts, each other bar " &
        "text Architect chose in #1256, or its role: " & role & ", " & place & ", " & labelAt(bar)
  # va'o lo nu no da cu se cuxna kei pa linji poi ponse pa selci'a po'o cu jarco pa cmene
  let bars_named = ($barsNamed("#editor")).split(' ')
  for k in 0..<current().bars.len:
    expectThat (meaningAt(k).len > 0) == ($k in bars_named),
        "with no choice, bar shows its name where it has text, and else none: " &
        $k & ", " & labelAt(k)
  expectThat $labelsCrowded("#editor", LABELS_APART_LEAST) == "",
      "with no choice, labels of one row stand apart: " &
      $labelsCrowded("#editor", LABELS_APART_LEAST)
  # le cuxna cu jarco le klesi be ro linji poi vasru le valsi poi se cuxna
  #   .i ro drata sumti cu jarco le cmene be le stuzi be vo'a
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $viska & "\"]")).click()
  await rowsStilled()
  var holders = 0
  for k, bar in current().bars:
    let shown = $labelShown("#editor", k)
    if viska in bar.first..bar.last:
      inc holders
      expectThat shown == labelChosen(k),
          "with word chosen, each bar that holds it shows its chosen text or role in full: " &
          labelChosen(k) & ", " & shown
      continue
    let
      wanted = if meaningAt(k).len > 0: meaningAt(k) else: ""
      kept = if shown.endsWith("…"): shown[0 ..< shown.len - "…".len] else: shown
    expectThat shown == wanted or (shown.len > 0 and shown in labelsFitted(k)) or
        (kept != shown and wanted.startsWith(kept)),
        "with word chosen, each other bar with text shows it, cut with … at right edge, and " &
        "each other bar no name: " & wanted & ", " & shown
  expectThat holders >= HOLDERS_LEAST,
      "bars that hold viska meet floor: " & $holders
  editor.keyed("Escape", "Escape", false, false)
  await settled()
  # pa linji poi se cuxna .e ro linji poi le se cuxna cu vasru ke'a cu jarco le klesi .a le cmene
  #     be vo'a to `#1186` toi
  #   .i le klesi pe le se cuxna cu mulno
  #   .i ro drata sumti cu jarco le cmene be le stuzi be vo'a po'o
  let clause = barInnermost(Category.Clause, wordAt("poi"))
  discard DOCUMENT.querySelector(cstring("#editor .cell i[data-b=\"" & $clause & "\"]")).click()
  await rowsStilled()
  var inside = 0
  for k in 0..<current().bars.len:
    var at = k
    while at >= 0 and at != clause: at = current().bars[at].parent
    let
      shown = $labelShown("#editor", k)
      wanted = if k == clause: labelChosen(k) elif at >= 0: labelAt(k)
        elif meaningAt(k).len > 0: meaningAt(k) else: ""
      kept = if shown.endsWith("…"): shown[0 ..< shown.len - "…".len] else: shown
    if at >= 0: inc inside
    expectThat shown == wanted or (k != clause and shown.len > 0 and shown in labelsFitted(k)) or
        (k != clause and kept != shown and wanted.startsWith(kept)),
        "with bar chosen, it and each bar inside it show its text or role, each other bar with " &
        "text that text, and each other bar no name: " & wanted & ", " & shown
  expectThat inside >= INSIDE_LEAST, "bars inside chosen clause meet floor: " & $inside
  editor.keyed("Escape", "Escape", false, false)
  await settled()
  editor.keyed(cstring(codeFirst(Action.Names)), "", true, false)
  await settled()
  for (category, first, place, role) in labeled:
    expectThat labelAt(barInnermost(category, first)) == role, "role of bar is its role: " & role
  expectThat labelsShown().len == 0, "with role and no choice, bars show no name"
  for action in [Action.Names, Action.Lines]:
    editor.keyed(cstring(codeFirst(action)), "", true, false)
  ended "Each sumti names its place and each other bar its text or role, and with Alt+M each " &
      "bar its role, as Architect chose in #1186 and #1256"

  # pa sumti cu jarco le cmene be le stuzi be vo'a .a le klesi be vo'a to `#1186` toi
  #   .i pa tcita pe `FA` cu jarco le namcu be le stuzi
  #   .i le sumti poi le tcita cu lidne ke'a cu jarco le cmene be le stuzi po'o
  #   .i pa tanru cu jarco lo selci'a be lo valsi
  #   .i ro drata linji cu jarco le selci'a be le klesi be vo'a .a le klesi to `#1256` toi
  var (places_checked, tags_checked, tanru_checked, glossed_checked, dotted, linked_checked) =
      (0, 0, 0, 0, 0, 0)
  var (placed_checked, lettered_checked) = (0, 0)
  let paragraphs = paragraphsLong()
  expectThat paragraphs.len == PARAGRAPHS_LONG.len,
      "each long paragraph stands in corpus: " & $paragraphs.len
  for text in @[TEXT_RELATIVE, TEXT_STRUCTURE, TEXT_NUMBER, TEXT_BAI, TEXT_VOCATIVE, TEXT_TAG,
      TEXT_SE_TAG, TEXT_NESTED, TEXT_TWO_PLACES, TEXT_TWO_PLACES_CONVERTED] & @TEXTS_HELD &
      @TEXTS_LINKED & paragraphs:
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    loadedAll()
    await settled()
    let model = current()
    for k, bar in model.bars:
      let
        category = Category(bar.category)
        role = $LESSON_KIND[category].lojban
        context = (if text.len > 30: text[0..29] & "…" else: text) & " / " & model.textBar(k)
      if model.isSplit(k):
        let
          inner = toSeq(0..<model.bars.len).filterIt(model.bars[it].parent == k and
              Category(model.bars[it].category) == Category.Sumti)
          numbers = labelAt(k).split(" · ")
          names = if inner.len == 1: labelAt(inner[0]).split(" · ") else: @[]
          filled = if inner.len == 1: model.places.countIt(it.basis.isBridiPlace and
              it.first == model.bars[inner[0]].first and it.last == model.bars[inner[0]].last)
              else: 0
        expectThat inner.len == 1 and not labelAt(inner[0]).isPlace and
            numbers.deduplicate.len == numbers.len and
            (names == @[$LESSON_KIND[Category.Sumti].lojban] or (names.len == filled and
            names.allIt((let name = it; numbers.anyIt((it & " " & name).isPlace))) and
            numbers.allIt((let number = it; names.anyIt((number & " " & it).isPlace))))),
            "tag of FA names each different number once, each a place, and its sumti name of " &
            "each place alone: " & context & ", " & labelAt(k) & ", " & labelAt(inner[0])
        inc tags_checked
        inc places_checked
        continue
      let
        label = labelAt(k)
        is_linked = toSeq(0..<model.bars.len).anyIt(model.bars[it].parent == k and
            Category(model.bars[it].category) == Category.Linked)
      case category
      of Category.Tanru:
        expectThat label.len > 0 and label != role and not label.isPlace and not label.isDotted,
            "tanru names gloss of its parts: " & context & ", " & label
        inc tanru_checked
      of Category.Tail:
        expectThat label == role, "bar of tail names its role: " & context & ", " & label
      of Category.Unit:
        let is_placed = is_linked and not model.isShownAbove(k)
        expectThat (if is_placed: label.isDotted else: label == role),
            "tanru unit names its gloss and dots where be joins it and no bridi shows its " &
            "places, and else its role: " & context & ", " & label
        if is_placed: inc placed_checked
      of Category.Linked:
        let
          parent = labelAt(bar.parent)
          head = model.headBefore(bar.parent, bar.first)
          english = if head.isSome: englishAt(head.get) else: ""
          is_role = parent == $LESSON_KIND[Category(model.bars[bar.parent].category)].lojban
        if is_role and english.contains({'(', '['}): continue
        let gloss = if is_role: glossFirst(english) else: parent.split(MARK_KIND)[0]
        expectThat label == "of " & gloss and gloss.len > 0,
            "be names of and gloss of word that it joins: " & context & ", " & label & ", " & parent
        inc linked_checked
      of Category.Bridi:
        let
          moods = [$Mood.Claim, $Mood.Question, $Mood.Command]
          selbri = model.selbriFirst(k)
        expectThat label == role or label.split(MARK_KIND)[0] in moods or label.isDotted or
            (selbri.isSome and label == labelAt(selbri.get)),
            "bridi names its kind or its dots, or gloss of its selbri where no place is known, " &
            "and else its role: " & context & ", " & label
        if label.isDotted: inc dotted
      of Category.Selbri, Category.Tag, Category.Tagged, Category.Number:
        let is_placed = is_linked and not model.isShownAbove(k)
        expectThat label == role or (not label.isPlace and label.isDotted == is_placed),
            "selbri, tag and number name their gloss with no dots, or their role, and selbri " &
            "that be joins shows dots where no bridi shows its places: " & context & ", " & label
        if is_placed: inc placed_checked
        let english = englishAt(bar.first)
        if category != Category.Selbri or bar.first != bar.last or english.len == 0 or
            english.contains({'(', '['}): continue
        expectThat label == glossFirst(english),
            "selbri of one word names first gloss of its word: " & context & ", " & label & ", " &
            english
        inc glossed_checked
      of Category.Abstraction:
        expectThat some(label) == nounAbstraction($model.words[bar.first].spoken),
            "abstraction names its kind: " & context & ", " & label
      of Category.Clause:
        expectThat label == role or (label.len > 0 and ' ' notin label),
            "clause names first word of its gloss, or its role: " & context & ", " & label
      of Category.Free:
        expectThat label == role or $model.words[bar.first].gloss == "COI",
            "free bar names gloss only after COI, and else its role: " & context & ", " & label
      of Category.Sumti:
        if label == role or model.isSplit(bar.parent): continue
        let is_modal = bar.parent >= 0 and
            Category(model.bars[bar.parent].category) == Category.Tagged and
            toSeq(model.bars[bar.parent].first ..< bar.first).anyIt(
              $model.words[it].gloss == "BAI")
        let nameless = model.numbersNameless(k)
        expectThat label.split(" · ").allIt(it.isPlace or it.number in nameless) or
            (is_modal and not label.isDotted),
            "sumti names its place, or its number where no name exists, place of its BAI, or " &
            "else its role: " & context & ", " & label
        if label.isPlace: inc places_checked
        for token in label.split(" · ").mapIt(it.split(' ', 1)[0]):
          if token.number.len == 0: continue
          expectThat token.isLetteredFrom(model, k),
              "number of place takes letters that start head word of its frame, as #1303 " &
              "rules: " & context & ", " & label
          inc lettered_checked
  expectThat places_checked >= PLACES_LEAST,
      "sumti that name their place meet floor: " & $places_checked
  expectThat lettered_checked >= PLACES_LEAST,
      "numbers of places that take letters of their frame meet floor: " & $lettered_checked
  expectThat tags_checked >= TAGS_LEAST, "tags of FA that name number meet floor: " & $tags_checked
  expectThat tanru_checked >= TANRU_LEAST, "tanru that name gloss meet floor: " & $tanru_checked
  expectThat glossed_checked >= GLOSSED_LEAST,
      "selbri of one word that name first gloss meet floor: " & $glossed_checked
  expectThat dotted >= DOTTED_LEAST, "bridi that show dots meet floor: " & $dotted
  expectThat linked_checked >= LINKED_LEAST, "bars of be that name gloss meet floor: " &
      $linked_checked
  expectThat placed_checked >= PLACED_LEAST,
      "bars that be makes act as bridi meet floor: " & $placed_checked
  # pa tanru cu jarco le selci'a be ro pagbu be vo'a ta'i le porsi be le se ciska to `#1186` toi
  for (text, word, gloss) in TANRU_GLOSSES:
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    await settled()
    let tanru = barInnermost(Category.Tanru, wordAt(word))
    expectThat tanru >= 0 and labelAt(tanru) == gloss,
        "tanru names gloss of each part in order of text: " & text & ", " & gloss & ", " &
        labelAt(tanru)
  # le namcu cu namcu le stuzi be le selbri poi zo se cu galfi ke'a to `D3 b` pe `#1186` toi
  #   .i se ki'u bo zo fe cu jarco `k2` ne'i `TEXT_SE_TAG`
  #   .i le cmene cu cmene le stuzi be zo klama
  drawn(cstring(TEXT_SE_TAG).toModel(true), none((int, int, bool)))
  await settled()
  expectThat labelAt(barInnermost(Category.Tagged, wordAt("fe"))) == "k2" and
      labelAt(barInnermost(Category.Sumti, wordAt("do"))) == "goer",
      "tag after se names place of converted selbri, and its sumti name of that place"
  expectThat labelAt(barInnermost(Category.Sumti, wordAt("mi"))) == "k1 destination",
      "sumti before se klama names k1 of converted selbri"
  # pa tcita cu jarco le namcu be le stuzi po'u le stuzi be le sumti poi ri lidne ke'a
  #   .i le tcita poi vasru ri cu go'i fi le sumti poi ke'a lidne ke'a po'o
  drawn(cstring(TEXT_NESTED).toModel(true), none((int, int, bool)))
  await settled()
  expectThat labelAt(barInnermost(Category.Tagged, wordAt("fe"))) == "d2" and
      labelAt(barInnermost(Category.Tagged, wordAt("fi"))) == "k3" and
      labelAt(barInnermost(Category.Sumti, wordAt("zarci"))) == "origin",
      "each tag names number of place of sumti that it heads, inside tag that holds it too"
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("klama") & "\"]")).click()
  expectThat shown("#lesson tr[data-place=\"3\"] td.filler") == "fi lo zarci",
      "card gives place tag that heads its sumti, and not tag that holds both"
  editor.keyed("Escape", "Escape", false, false)
  await settled()
  # pa sumti poi zvati re stuzi cu jarco re cmene
  #   .i le tcita cu jarco ro namcu pa roi po'o to `D1 b` pe `#1186` toi
  #   .i le lerfu cu fendi le namcu be re selbri to `#1303` toi
  drawn(cstring(TEXT_TWO_PLACES).toModel(true), none((int, int, bool)))
  await settled()
  expectThat labelAt(barInnermost(Category.Tagged, wordAt("fa"))) == "k1 · c1" and
      labelAt(barInnermost(Category.Sumti, wordAt("mi"))) == "goer · eater",
      "tag of sumti in two places names number of each frame, and sumti each name in order"
  drawn(cstring(TEXT_TWO_PLACES_CONVERTED).toModel(true), none((int, int, bool)))
  await settled()
  expectThat labelAt(barInnermost(Category.Tagged, wordAt("fe"))) == "k2 · c2" and
      labelAt(barInnermost(Category.Sumti, wordAt("do"))) == "goer · food",
      "tag before se names number of converted selbri, and sumti each name in order"
  ended "Each sumti names its place or its role, tag of FA its number, tanru gloss of its " &
      "parts, and each other bar text of its kind or its role"

  # pa jufra cu cpacu le klesi be vo'a ro valsi be vo'a po'o to `D3 b` pe `#1256` toi
  #   .i zo ko .a zo xu poi se sitna cu galfi le klesi be no jufra poi sitna
  for (text, word, mood) in MOODS_QUOTED:
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    await settled()
    let bar = barInnermost(Category.Bridi, wordAt(word))
    expectThat bar >= 0 and meaningAt(bar).split(MARK_KIND)[0] == $mood,
        "sentence takes its kind from no word that it quotes; got `" & meaningAt(bar) & "` at `" &
        word & "` of `" & text & "`"
  ended "Sentence takes its kind from its own words, and from none that it quotes or that " &
      "stands in parentheses"

  # ro linji cu jarco le selci'a poi le jatna cu cuxna ke'a to `#1256` toi
  #   .i le se cuxna selbri .e le se cuxna bridi cu jarco ro stuzi ta'i le sinxa .e le namcu .e
  #       le cmene
  #   .i ku'i pa stuzi poi ponse no cmene cu jarco le sinxa po'o to `#1256D6 a` toi
  #   .i se ki'u bo ro stuzi cu ponse pa sinxa
  #   .i no sinxa cu jorne le sinxa be pa stuzi poi ponse pa namcu
  for (text, category, word, rest, chosen) in BAR_TEXTS:
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    await settled()
    await rowsStilled()
    let bar = barInnermost(category, wordAt(word))
    expectThat bar >= 0 and meaningAt(bar) == rest and
        labelChosen(bar) == (if chosen.len > 0: chosen else: labelAt(bar)),
        "bar takes text Architect chose, at rest and when chosen: " & text & ", " & word & ", " &
        rest & ", " & chosen & (if bar >= 0: ", " & meaningAt(bar) & ", " & labelChosen(bar)
          else: "")
    if bar < 0: continue
    let
      forms = labelsFitted(bar)
      label_chosen = labelChosen(bar)
      dots = [DOT_FILLED, DOT_UNSAID]
      count_chosen = dots.mapIt(label_chosen.count(it)).foldl(a + b)
      count_rest = dots.mapIt(meaningAt(bar).count(it)).foldl(a + b)
      is_glued = dots.anyIt((let before = it; dots.anyIt((before & it & " x") in label_chosen)))
    expectThat not is_glued and count_rest in [0, count_chosen],
        "chosen text spells each place once, and glues no dot to dot of numbered place: " &
        label_chosen
    expectThat toSeq(1..<forms.len).allIt(forms[it].len < forms[it - 1].len) and
        forms.allIt(bar.isNamedWhereCut(it)) and (forms.len == 0 or bar.isCutNamed(forms[0])),
        "forms of bar at rest drop words in turn, and first form names each filled place whose " &
        "own sumti cuts its name, and no other: " & forms.join(" | ")
    expectThat forms.len <= 2 and forms.allIt(it != labelAt(bar)) and
        forms[min(1, forms.len)..^1].allIt((DOT_FILLED & " x") notin it and
          (DOT_FILLED & " " & DOT_FILLED) notin it),
        "shorter form at rest gives each filled place its dot alone, glued, and differs from " &
        "compact dots: " & forms.join(" | ")
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt(word) & "\"]")).click()
    await rowsStilled()
    expectThat $labelShown("#editor", bar) == labelChosen(bar),
        "with word chosen, bar that holds it shows its chosen text in full: " & text & ", " &
        word & ", " & $labelShown("#editor", bar)
    editor.keyed("Escape", "Escape", false, false)
    await settled()
  # pa bridi cu jarco ro stuzi ta'i le cmene va'o lo nu ri mapti le kunti stuzi to `#2311D3 a` toi
  drawn(cstring(TEXT_ROOM).toModel(true), none((int, int, bool)))
  await settled()
  await rowsStilled()
  let roomy = barInnermost(Category.Bridi, wordAt("klama"))
  expectThat labelsFitted(roomy).len > 0 and
      $labelShown("#editor", roomy) == labelsFitted(roomy)[0],
      "with no choice, bridi with room on its bar spells its places in first form: " &
      $labelShown("#editor", roomy)
  drawn(cstring(TEXT_CRAMPED).toModel(true), none((int, int, bool)))
  await settled()
  await rowsStilled()
  let cramped = barInnermost(Category.Bridi, wordAt("viska"))
  expectThat labelsFitted(cramped).len > 0 and
      $labelShown("#editor", cramped) == labelsFitted(cramped)[0],
      "with no choice, bridi whose line has room past its bar spells its places: " &
      $labelShown("#editor", cramped)
  text_column.style.maxWidth = cstring(WIDTH_CRAMPED)
  await settled()
  await rowsStilled()
  expectThat $labelShown("#editor", cramped) == labelAt(cramped),
      "with no choice, bridi whose line has no room shows kind and dots alone: " &
      $labelShown("#editor", cramped)
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("viska") & "\"]")).click()
  await rowsStilled()
  expectThat $labelShown("#editor", cramped) == labelChosen(cramped),
      "with word chosen, bridi with no room spells each place: " & $labelShown("#editor", cramped)
  editor.keyed("Escape", "Escape", false, false)
  text_column.style.maxWidth = cstring("")
  await settled()
  var (fitted, shortened) = (0, 0)
  for width in ["", WIDTH_WRAPPED]:
    text_column.style.maxWidth = cstring(width)
    for text in @[TEXT_RELATIVE, TEXT_STRUCTURE, TEXT_ROOM, TEXT_MODAL, TEXT_BAI] & @TEXTS_HELD:
      drawn(cstring(text).toModel(true), none((int, int, bool)))
      await settled()
      await rowsStilled()
      let shown = ($labelsInBar("#editor")).split(", ").filterIt(it.len > 0)
      expectThat shown.allIt(it.endsWith(" in")),
          "with no choice, spelled places of bridi end before next bar or edge: " & width & ", " &
          text & ", " & shown.join(", ")
      if width.len > 0: continue
      fitted += shown.len
      for entry in shown:
        let label = $labelShown("#editor", entry.split(' ')[0].parseInt)
        if DOT_FILLED in label and (DOT_FILLED & " x") notin label: shortened += 1
  text_column.style.maxWidth = cstring("")
  for k in 0..<3: await nextFrame()
  expectThat fitted >= FITTED_LEAST, "bridi that spell places at rest meet floor: " & $fitted
  expectThat shortened >= SHORTENED_LEAST,
      "bridi that give filled places their dots alone at rest meet floor: " & $shortened
  # pa culno stuzi cu ponse le cmene be vo'a ne'i le bridi va'o lo nu le sumti cu katna ri po'o
  #     to `#1256` toi
  #   .i se ki'u bo le pamoi cmene poi mapti cu se jarco
  var named_cut, checked_cut = 0
  for width in WIDTHS_CUT:
    text_column.style.maxWidth = cstring(width)
    for text in TEXTS_CUT:
      drawn(cstring(text).toModel(true), none((int, int, bool)))
      await settled()
      await rowsStilled()
      for k in 0..<current().bars.len:
        let (shown, forms) = ($labelShown("#editor", k), labelsFitted(k))
        if shown notin forms: continue
        inc checked_cut
        expectThat k.isNamedWhereCut(shown) and (shown != forms[0] or k.isCutNamed(shown)),
            "bar at rest names each filled place whose own sumti cuts its name, and no other: " &
            width & ", " & text & ", " & shown & " | " & k.cutsWithin.mapIt(labelAt(it)).join(", ")
        if shown.placesNamedFilled.len > 0: inc named_cut
  text_column.style.maxWidth = cstring("")
  for k in 0..<3: await nextFrame()
  expectThat named_cut >= NAMED_CUT_LEAST and checked_cut >= CHECKED_CUT_LEAST,
      "bridi that name filled place whose sumti cuts its name, and bridi that show form at rest, " &
      "meet floors: " & $named_cut & ", " & $checked_cut
  # le papri cu ciska `data-x` va'o lo nu pa samtci cu jitro ri po'o to `VII.4` toi
  #   .i ki'u bo no da pe le papri cu tcidu `data-x`
  formsCleared("#editor [data-x]")
  drivenMarked(false)
  drawn(cstring(TEXTS_CUT[1]).toModel(true), none((int, int, bool)))
  await settled()
  let forms_undriven = queryAll("#editor [data-x]").len
  drivenUnmarked()
  drawn(cstring(TEXTS_CUT[0]).toModel(true), none((int, int, bool)))
  await settled()
  expectThat forms_undriven == 0 and queryAll("#editor [data-x]").len > 0,
      "page writes forms at rest only while driver marks it: " & $forms_undriven
  # le jbocme be lo stuzi cu se ciska ta'i la lojban.
  #   .i le glico selci'a .e le klesi be le jufra cu glico
  editor.keyed("KeyL", "", true, false)
  drawn(cstring(TEXT_CLL).toModel(true), none((int, int, bool)))
  await settled()
  let klama_cll = wordAt("klama")
  expectThat labelChosen(barInnermost(Category.Selbri, klama_cll)) == CHOSEN_LOJBAN and
      labelAt(barInnermost(Category.Bridi, klama_cll)) == "claim › come › ●●○○○",
      "on Lojban page, chosen selbri names unsaid places in Lojban, and bridi keeps English " &
      "kind and gloss: " & labelChosen(barInnermost(Category.Selbri, klama_cll)) & ", " &
      labelAt(barInnermost(Category.Bridi, klama_cll))
  discard DOCUMENT.querySelector("[data-value=\"en\"]").click()
  await settled()
  ended "Each bar shows text Architect chose in #1256, and selbri or bridi spells each place " &
      "once when chosen, or where its line has room"

  # le liste be ro stuzi cu porsi ja'i le selbri poi zo se cu galfi ke'a to `D3 b` pe `#1186` toi
  #   .i le liste cu go'i ji'a va'o lo nu no sumti cu zvati pa stuzi be le brivla
  drawn(cstring(TEXT_SE_SELTAU).toModel(true), none((int, int, bool)))
  await settled()
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("klama") & "\"]")).click()
  let rows_converted = zip(shownAll("#lesson table.places th"), shownAll("#lesson td.name")).mapIt(
      it[0] & " " & it[1])
  expectThat rows_converted == @ROWS_SE_KLAMA,
      "card of seltau after se numbers and names each place of converted selbri"
  # pa stuzi poi le brivla cu ponse no cmene be ke'a cu se jarco ji'a
  drawn(cstring(TEXT_XE).toModel(true), none((int, int, bool)))
  await settled()
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("prami") & "\"]")).click()
  expectThat shownAll("#lesson td.name") == @NAMES_XE_PRAMI and
      shown("#lesson tr[data-place=\"1\"] td.filler") == "mi",
      "card after xe lists five places of converted selbri, though brivla names two"
  ended "Card of brivla after SE lists places of converted selbri, also where no sumti fills them"

  # ro stuzi be pa selbri cu ponse le lerfu be le valsi poi ralju ke'a to `#1303D5 a` toi
  #   .i zo zvati .e zo zbasu cu ponse re lerfu ki'u lo nu frica to `#1303D6 a` toi
  #   .i le linji .e le ctuca .e le tricu .e le liste be lo se zukte cu ponse le lerfu
  drawn(cstring(TEXT_CLL_8_82).toModel(true), none((int, int, bool)))
  await settled()
  expectThat numbersDrawn() == @NUMBERS_CLL_8_82,
      "each sumti names its place by letters of head word of its frame: " & $namesDrawn()
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("zvati") & "\"]")).click()
  expectThat shownAll("#lesson table.places th") == @["zv1", "zv2"],
      "card numbers each place by letters of its frame: " & $shownAll("#lesson table.places th")
  editor.keyed("Escape", "Escape", false, false)
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  let boxes_lettered = shownAll("#view-boxes .lab")
  expectThat BOXES_CLL_8_82.allIt(it in boxes_lettered),
      "box of each sumti names its place by letters of its frame: " & $boxes_lettered
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  expectThat pressed("#palette-open"), "button opens palette over text of CLL 8.82"
  let search_lettered = DOCUMENT.getElementById("palette-input")
  search_lettered.searched("kumfa")
  expectThat shownAll("#palette-list [role=option] > span:first-child").anyIt(
      "as zv2 of zvati" in it), "row of word in text names its place by letters of its frame"
  search_lettered.keyed("Escape", "Escape", false, false)
  # pa tcita pe `FA` cu ponse le lerfu be le selbri
  drawn(cstring(TEXTS_HELD[0]).toModel(true), none((int, int, bool)))
  await settled()
  expectThat labelAt(barInnermost(Category.Tagged, wordAt("fe"))) == "k2" and
      labelAt(barInnermost(Category.Tagged, wordAt("fa"))) == "k1",
      "tag names number of place by letters of its frame"
  # le romoi selbri poi le valsi be ke'a cu ralju pa pu selbri cu ponse `MARK_REPEAT`
  #     to `#1303D7 a` toi
  drawn(cstring(TEXT_REPEAT).toModel(true), none((int, int, bool)))
  await settled()
  let
    words_repeat = current().words
    klamas = toSeq(0 ..< words_repeat.len).filterIt($words_repeat[it].text == "klama")
  expectThat numbersDrawn() == @NUMBERS_REPEAT,
      "later frame of same head word takes prime: " & $namesDrawn()
  for (word, letters) in [(klamas[0], "k"), (klamas[1], "k′")]:
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $word & "\"]")).click()
    let numbers = shownAll("#lesson table.places th")
    expectThat numbers.len == 5 and toSeq(0 ..< 5).allIt(numbers[it] == letters & $(it + 1)),
        "card of each frame of same head word takes its own letters: " & $numbers
    editor.keyed("Escape", "Escape", false, false)
  expectThat labelChosen(barInnermost(Category.Bridi, klamas[1])).contains("k′3 origin"),
      "chosen bridi spells each place by letters of its frame: " &
      labelChosen(barInnermost(Category.Bridi, klamas[1]))
  # pa seltau cu ponse no lerfu gi'e na galfi le lerfu be lo selbri to `#1303D12 b` toi
  drawn(cstring(TEXT_SELTAU_LETTERS).toModel(true), none((int, int, bool)))
  await settled()
  for (word, letters) in [("barda", ""), ("bloti", "b")]:
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt(word) & "\"]")).click()
    let numbers = shownAll("#lesson table.places th")
    expectThat numbers.len > 0 and toSeq(0 ..< numbers.len).allIt(
        numbers[it] == letters & $(it + 1)),
        "card of seltau shows its numbers alone, and frame keeps one letter: " & $numbers
    editor.keyed("Escape", "Escape", false, false)
  # zo du'u cu ponse no lerfu gi'e na galfi le lerfu be lo selbri to `#1303D9` .e `#1303D12 b` toi
  drawn(cstring(TEXT_ABSTRACTION_LETTERS).toModel(true), none((int, int, bool)))
  await settled()
  expectThat numbersDrawn() == @NUMBERS_ABSTRACTION,
      "abstraction is no frame, so frame of djuno keeps one letter: " & $numbersDrawn()
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("du'u") & "\"]")).click()
  let numbers_abstraction = shownAll("#lesson table.places th")
  expectThat numbers_abstraction.len > 0 and numbers_abstraction.allIt(
      it.len > 0 and it.allCharsInSet(Digits)),
      "card of abstraction shows its numbers alone: " & $numbers_abstraction
  editor.keyed("Escape", "Escape", false, false)
  # zo nu cu ponse no lerfu gi'e na galfi le lerfu be zo nupre to `#1303D12 b` toi
  drawn(cstring(TEXT_NU).toModel(true), none((int, int, bool)))
  await settled()
  expectThat numbersDrawn() == @NUMBERS_NU,
      "abstraction takes no letters, so frame of nupre keeps its two: " & $numbersDrawn()
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("nu") & "\"]")).click()
  let numbers_nu = shownAll("#lesson table.places th")
  expectThat numbers_nu == @["1"], "card of nu shows its one number alone: " & $numbers_nu
  editor.keyed("Escape", "Escape", false, false)
  ended "Places of each frame take letters of its head word on bars, tags, card, structure " &
      "and palette, as Architect ruled in #1303"

  # ro lujvo cu jarco ro pagbu .e lo glico valsi be ri ne'i le karda to `#1415D2 b` toi
  #   .i pa lujvo poi le jvoste na vasru ke'a cu ponse lo glico valsi be ro pagbu to `#1415D1 b` toi
  drawn(cstring(TEXT_LUJVO).toModel(true), none((int, int, bool)))
  await settled()
  for (word, rows, rest) in PARTS_CARD:
    let at = wordAt(word)
    expectThat englishAt(at) == rest, "gloss under " & word & " reads: " & englishAt(at)
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $at & "\"]")).click()
    let shown_rows = shownAll("#lesson .parts .part")
    expectThat shown("#lesson .parts .heading") == CAPTIONS[Caption.Parts][Language.English] and
        shown_rows == @rows, "card of " & word & " shows one row for each part: " & $shown_rows
    editor.keyed("Escape", "Escape", false, false)
  ended "Card of each lujvo shows each part with its gloss, and lujvo that list lacks glosses " &
      "its parts under it, as Architect ruled in #1415"

  # `Alt+←` .e `Alt+→` cu cuxna lo pagbu poi zvati le re mlana be le se cuxna
  drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
  await settled()
  let (seeing, sighted) = (wordAt("viska"), wordAt("ke'a"))
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $seeing & "\"]")).click()
  expectThat not DOCUMENT.querySelector("#lesson [data-action=\"earlier\"]").isNull and
      not DOCUMENT.querySelector("#lesson [data-action=\"later\"]").isNull,
      "card of viska offers earlier and later part"
  editor.keyed("ArrowRight", "ArrowRight", true, false)
  expectThat chosenSpan() == (sighted, sighted) and chosenKey().startsWith("b"),
      "Alt+→ from viska chooses sumti of ke'a, later part of its bridi"
  expectThat DOCUMENT.querySelector("#lesson [data-action=\"later\"]").isNull,
      "last part of bridi offers no later part"
  editor.keyed("ArrowRight", "ArrowRight", true, false)
  expectThat chosenSpan() == (sighted, sighted), "Alt+→ on last part keeps it"
  expectThat not editor.keyedKept("ArrowRight", "ArrowRight", true),
      "on last part, page still takes Alt+→ from browser, so one press too many stays on page"
  discard DOCUMENT.querySelector("#lesson [data-action=\"earlier\"]").click()
  expectThat chosenSpan() == (seeing, seeing) and chosenKey().startsWith("b"),
      "button of earlier part goes back to bar that holds viska alone"
  # ro valsi cu se cipra
  var moves = 0
  for word in 0..<current().words.len:
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $word & "\"]")).click()
    let part = chosenSpan()
    editor.keyed("ArrowRight", "ArrowRight", true, false)
    let later = chosenSpan()
    if later == part: continue
    inc moves
    expectThat later[0] > part[1], "later part starts after part of word " & $word
    editor.keyed("ArrowLeft", "ArrowLeft", true, false)
    expectThat chosenSpan() == part, "earlier part of later part is part of word " & $word
    let back = chosenKey()
    editor.keyed("ArrowRight", "ArrowRight", true, false)
    editor.keyed("ArrowLeft", "ArrowLeft", true, false)
    expectThat chosenKey() == back, "Alt+→ then Alt+← gives back same key, from word " & $word
  expectThat moves >= MOVES_LEAST, "Alt+→ moves from enough words; got " & $moves
  let first = DOCUMENT.querySelector("#editor [data-w=\"0\"]")
  first.clickedMouse
  editor.keyed("Escape", "Escape", false, false)
  let caret = selectionOffsets()
  editor.keyed("ArrowRight", "ArrowRight", true, false)
  expectThat chosenKey() == "" and caret.isSome and selectionOffsets().isSome and
      selectionOffsets().get[1] > caret.get[1], "with no card, Alt+→ moves caret by word"
  # le papri cu rivbi lo nu danre `Alt+←` .a `Alt+→` va'o lo nu pa pagbu cu se cuxna
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $seeing & "\"]")).click()
  expectThat not editor.keyedKept("ArrowRight", "ArrowRight", true),
      "with part chosen, page takes Alt+→ from browser"
  editor.keyed("Escape", "Escape", false, false)
  expectThat DOCUMENT.body.keyedKept("ArrowLeft", "ArrowLeft", true) and
      DOCUMENT.body.keyedKept("ArrowRight", "ArrowRight", true),
      "with no part chosen, page leaves Alt+← and Alt+→ to browser, as Back and Forward"
  ended "Alt+← and Alt+→ choose earlier and later part under one parent, by key or button"

  # pa pagbu be lo ni gapru cu kalri ca lo nu pa cmene cu zvati ke'a po'o
  #   .i ji'a go'i ba lo nu pa nu cuxna cu lidne pa drata ne'i pa nu pixra
  drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
  await settled()
  await rowsStilled()
  expectThat rowsAmiss(editor) == "", "at rest, row is open where label stands, and shut " &
      "elsewhere; got `" & $rowsAmiss(editor) & "`"
  # ro valsi cu se cipra
  var amiss: seq[string]
  for word in 0..<current().words.len:
    editor.keyed("Escape", "Escape", false, false)
    await rowsStilled()
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $word & "\"]")).click()
    let wider = DOCUMENT.querySelector("#lesson [data-action=\"wider\"]")
    if not wider.isNull: discard wider.click()
    await rowsStilled()
    let rows = $rowsAmiss(editor)
    if rows.len > 0: amiss.add $word & ": " & rows
    editor.keyed("Escape", "Escape", false, false)
    await nextFrame()
    discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $word & "\"]")).click()
    await nextFrame()
    editor.keyed("Escape", "Escape", false, false)
    await rowsStilled()
    let shut = $rowsAmiss(editor)
    if shut.len > 0: amiss.add $word & " after Escape: " & shut
  expectThat amiss.len == 0, "after two choices in one frame, or Escape while rows move, row is " &
      "open where label stands, and shut elsewhere; got `" & amiss.join("; ") & "`"
  ended "Row of bars is open where label stands, and shut elsewhere, whatever cuts its move"

  faked(PAUSE_OPEN)
  drawn(cstring(TEXT_PROBLEM).toModel(true), none((int, int, bool)))
  await settled()
  let
    refused = wordAt("xyzzq")
    stopped = current().words.len - 2
  expectThat current().stops.len == 1 and current().words[stopped].s == current().stops[0].at and
      $current().words[stopped].text == "cu", "parser stops at second cu, and nowhere else"
  expectThat attributed(cstring("#editor [data-w=\"" & $stopped & "\"]"), "class").contains(
      "stop") and not attributed(cstring("#editor [data-w=\"" & $(stopped - 1) & "\"]"),
      "class").contains("stop"), "word where parser stops takes red mark, and no other word"
  expectThat attributed(cstring("#editor [data-w=\"" & $refused & "\"]"), "class").contains(
      "bad"), "refused word takes red mark"
  expectThat not DOCUMENT.getElementById("problems").hidden.to(bool) and
      shown("#count-problems-text") == problemsLine(Language.English, 2) and
      DOCUMENT.getElementById("count-open").hidden.to(bool) and
      attributed(".state", "class").contains("hidden-text"),
      "bar counts problems in place of sentences"
  expectThat pressed("#count-problems"), "next problem is there to press"
  expectThat chosenKey() == "w" & $refused, "next problem opens first problem"
  expectThat shown("#lesson .card.problem .title") ==
      problemTitle(Language.English, "xyzzq", true) and shown("#lesson .meaning") ==
      REASONS_WORD[Refusal(current().words[refused].refusal)][Language.English],
      "card of refused word says why parser refuses it"
  expectThat languageHeld("#lesson .raw") == "jbo" and languageHeld("#lesson .raw span") == "en" and
      shown("#lesson .raw span").len > 0,
      "line of parser in card of refused word names language of each part"
  editor.keyed(cstring(codeFirst(Action.Next)), "", true, false)
  expectThat chosenKey() == "w" & $stopped, "Alt+N opens next problem"
  expectThat shown("#lesson .card.problem .title") == problemTitle(Language.English, "cu", false),
      "card names word that has no place"
  expectThat shown("#lesson .waited p") == waitedLine(Language.English,
      current().stops[0].wanted.mapIt($it), current().stops[0].expected.mapIt($it)) and
      shown("#lesson .waited p").startsWith("a predicate: a brivla"),
      "card says in plain words what parser waited for"
  expectThat languageHeld("#lesson .raw") == "jbo" and
      shown("#lesson .raw") == "srera · cu · nitcu bridi-tail · ne'i sentence",
      "card gives line of parser, as mock-up does"
  expectThat DOCUMENT.querySelector("#editor .dimmed").isNull, "problem dims no word"
  editor.keyed(cstring(codeFirst(Action.Next)), "", true, false)
  expectThat chosenKey() == "w" & $refused, "next problem after last goes back to first"
  expectThat pressed("[data-value=\"jbo\"]"),
      "control is there to press: " & "[data-value=\"jbo\"]"
  expectThat shown("#count-problems-text") == problemsLine(Language.Lojban, 2),
      "count of problems takes Lojban"
  expectThat pressed("[data-value=\"en\"]"),
      "control is there to press: " & "[data-value=\"en\"]"
  editor.keyed(cstring(codeFirst(Action.Next)), "", true, false)
  expectThat pressed("#lesson .card.problem .actions button:not(.danger)"),
      "control is there to press: " & "#lesson .card.problem .actions button:not(.danger)"
  expectThat DOCUMENT.getElementById("set-structure").checked.to(bool) and
      not DOCUMENT.getElementById("structure").hidden.to(bool),
      "show in structure opens structure"
  expectThat pressed("#lesson .card.problem .danger"),
      "control is there to press: " & "#lesson .card.problem .danger"
  await settled()
  expectThat chosenKey() == "" and shown("#count-problems-text") ==
      problemsLine(Language.English, 1), "remove closes card, and one problem stays"
  expectThat pressed("#count-problems"), "next problem is there to press"
  expectThat pressed("#lesson .card.problem .danger"),
      "control is there to press: " & "#lesson .card.problem .danger"
  await settled()
  expectThat $current().text == TEXT_CLEAN, "remove takes each problem word and its space away"
  expectThat DOCUMENT.getElementById("problems").hidden.to(bool) and
      not attributed(".state", "class").contains("hidden-text") and
      shown("#status") == summaryLine(Language.English, 1, 0), "clean text counts no problems"

  # no valsi cu ka'e mulgau pa jufra poi du'e gensu'a cu vasru pa stuzi pe ke'a to `is_deep` toi
  #   .i se ki'u bo le jufra cu srera gi'e na se cmene zoi gy. unfinished .gy.
  #   .i ji'a le karda cu cusku le krinu .e no se denpa
  for (text, word) in TEXTS_DEEP:
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    await settled()
    expectThat current().stops.len == 1 and not current().stops[0].is_open and
        pressed("#count-problems"), "text nested too deep holds one problem, and no " &
        "unfinished sentence; got `" & $current().stops.len & "` stops"
    expectThat shown("#lesson .card.problem .title") ==
        problemTitle(Language.English, word, false, is_deep = true), "card names word `" & word &
        "` as nested too deep; got `" & shown("#lesson .card.problem .title") & "`"
    expectThat shown("#lesson .waited") == REASONS_UNIT[RefusalText.Depth][Language.English],
        "card of word nested too deep says why, and names no word that parser waited for; got `" &
        shown("#lesson .waited") & "`"
    expectThat pressed("#lesson .card.problem .danger"),
        "control is there to press: " & "#lesson .card.problem .danger"
    await settled()
    expectThat chosenKey() == "", "remove closes card of word nested too deep"
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  ended "Problems show in red, open card in plain words, and next, remove and structure act"

  drawn(cstring(TEXT_OPEN).toModel(true), none((int, int, bool)))
  await settled()
  let opened = wordAt("le")
  expectThat current().stops.len == 1 and current().stops[0].is_open and
      current().stops[0].opened == current().words[opened].s, "unfinished sentence opens at le"
  expectThat DOCUMENT.getElementById("problems").hidden.to(bool) and
      not attributed(".page", "class").contains("unfinished"),
      "unfinished sentence shows nothing before pause"
  expectThat fired() == 1, "text waits for one pause"
  expectThat not DOCUMENT.getElementById("count-open").hidden.to(bool) and
      DOCUMENT.getElementById("count-problems").hidden.to(bool) and
      attributed(".page", "class").contains("unfinished") and attributed(cstring(
      "#editor [data-w=\"" & $opened & "\"]"), "class").contains("opened"),
      "pause shows unfinished sentence in amber, and counts no problem"
  proc colorWord(index: int): string =
    ## le skari be pa valsi
    let node = DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $index & "\"]"))
    $DOCUMENT.defaultView.getComputedStyle(node).color.to(cstring)
  expectThat colorWord(opened) == colorWord(wordAt("mi")), "word that opens unfinished sentence " &
      "keeps colour of its group; got `" & colorWord(opened) & "` for `" &
      colorWord(wordAt("mi")) & "`"
  expectThat shown("#unfinished-text") == unfinishedLine(Language.English, "le",
      $current().stops[0].rule, current().stops[0].wanted.mapIt($it),
      current().stops[0].expected.mapIt($it)),
      "note says which word starts what, and what parser waits for"
  for language in [Language.Lojban, Language.English]:
    discard pressed(cstring("[data-value=\"" & $language & "\"]"))
    expectThat shown(".open-note .tag") == CAPTIONS[Caption.Unfinished][language] and
        languageHeld(".open-note .tag") == $language, "tag of note says in language of page that " &
        "sentence is unfinished; got `" & shown(".open-note .tag") & "` in `" &
        languageHeld(".open-note .tag") & "`"
  editor.focused
  let ending = current().text.len
  selected(ending, ending)
  editor.inputted("insertText", " ")
  await settled()
  expectThat not attributed(".page", "class").contains("unfinished") and
      DOCUMENT.getElementById("problems").hidden.to(bool), "next edit hides unfinished sentence"
  expectThat fired() == 1, "edit waits for a new pause"
  expectThat attributed(".page", "class").contains("unfinished"), "new pause shows it again"
  ended "Unfinished sentence shows in amber only after pause, and not as problem"

  drawn(cstring(TEXT_PARAGRAPHS).toModel(true), none((int, int, bool)))
  await settled()
  let
    word_stop = wordAt("klama") - 1
    word_open = current().words.high
  expectThat current().stops.len == 2 and
      current().stops[0].at == current().words[word_stop].s and not current().stops[0].is_open and
      current().stops[1].is_open and current().stops[1].opened == current().words[word_open].s,
      "parser stops at second cu of first paragraph, and last paragraph stays open at its le; " &
      "got `" & $current().stops.len & "` stops"
  expectThat queryAll("#editor .unit").len == 3, "each paragraph opens its own unit; got `" &
      $queryAll("#editor .unit").len & "` units"
  let node_open = nodeWhole(cstring("[data-w=\"" & $word_open & "\"]"))
  expectThat node_open.classList.contains(cstring("opened")).to(bool) and
      not node_open.classList.contains(cstring("tail")).to(bool),
      "stop of first paragraph marks no word of later paragraph as tail, and last le opens"
  expectThat shown("#count-problems-text") == problemsLine(Language.English, 2),
      "refused word and stop count as problems, and open paragraph does not"
  expectThat fired() == 1 and attributed(".page", "class").contains("unfinished") and
      node_open.classList.contains(cstring("opened")).to(bool),
      "pause shows last paragraph unfinished at its le"
  let merged = paragraphsAmiss(current())
  expectThat merged.len == 0, "each paragraph of text holds what it holds when read alone; got `" &
      merged & "`"
  ended "Each paragraph reads alone, and stop of one paragraph marks no word of next"

  drawn(TEXT_PARAGRAPHS.unread, none((int, int, bool)))
  let within = TEXT_PROBLEM.len + "\n\nmi klama".len
  editor.focused
  for k in 0..<2:
    selected(within, within)
    editor.inputted("insertText", " ")
    await settled()
  let edited = paragraphsAmiss(current())
  expectThat paragraphsRead() == 1, "second edit of second paragraph reads that paragraph " &
      "alone; got `" & $paragraphsRead() & "`"
  expectThat current().isSameRead(current().text.toModel(true)),
      "text read from paragraphs held equals text read fresh"
  expectThat edited.len == 0, "each paragraph of edited text holds what it holds when read " &
      "alone; got `" & edited & "`"
  ended "Edit reads again only paragraph that it changes, and holds what fresh read holds"

  # le papri cu cmene ro sumti ta'i le stuzi be ri ji'a va'o lo nu le gunka cu tcidu
  #   .i le cipra cu karbi le pixra be le se tcidu pe le gunka le pixra be pa cnino se tcidu
  #   .i le cipra cu kancu ro cmene ki'u lo nu re pixra poi claxu ro cmene cu mintu
  await loadsStilled()
  let
    drawn_read = unitsWhole()
    named_read = queryAll("#editor b.auto").len
  drawn(current().text.toModel(true), none((int, int, bool)))
  await settled()
  await loadsStilled()
  let
    drawn_fresh = unitsWhole()
    named_fresh = queryAll("#editor b.auto").len
  expectThat unitsShared(drawn_read, drawn_fresh) == queryAll("#editor .unit").len and
      $unitsDiffering(drawn_read, drawn_fresh) == "", "each unit of text that page read draws " &
      "what fresh read draws; got " & $unitsDifferingFirst(drawn_read, drawn_fresh)
  expectThat named_read > 0 and named_read == named_fresh, "read names as many bars as fresh " &
      "read; got `" & $named_read & "` for `" & $named_fresh & "`"
  ended "Text that page read names place of each sumti, as fresh read of same text names it"

  # le pamoi nu tcidu pa clani ju'agri cu pixra ro jufra poi se viska po'o to `HEIGHT_WORD` toi
  #   .i le pu pagbu be ri cu ponse no linji gi'e cmalu lo ka clani
  #   .i se ki'u bo le ni clani be ri na jdice lo du'u xo kau jufra cu se viska
  drawn(TEXT_WHOLE.unread, none((int, int, bool)))
  editor.focused
  scrolledTo(0)
  selected(0, 0)
  editor.inputted("insertText", " ")
  for k in 0..<WAIT_MOST:
    if queryAll("#editor .unit").len > 1: break
    await nextFrame()
  let (count_built, count_seen) = (queryAll("#editor .unit:not(.off)").len, unitsSeen())
  expectThat count_built in 1 .. count_seen + 2, "first read of long paragraph draws sentences " &
      "in view alone; got `" & $count_built & "` drawn for `" & $count_seen & "` in view"
  await settled()
  ended "First read of long paragraph draws sentences in view alone in its own task"

  # le ni clani be pa pagbu poi na se pixra cu se jdice le pu se tcidu va'o lo nu le pu se tcidu cu
  #     vasru ji'i su'o pa fi'u re le valsi to `HEIGHT_WORD` toi
  #   .i va'o ro drata ku ri se jdice pa stodi
  for (count_was, count_added) in SENTENCES_READ:
    let part = "mi klama le zarci .i "
    drawn(cstring(part.repeat(count_was)).toModel(true), none((int, int, bool)))
    editor.focused
    scrolledTo(0)
    selected(0, 0)
    await settled()
    let height_was = max(heightsPlain())
    editor.inputted("insertFromPaste", cstring(part.repeat(count_added)))
    await settled()
    let heights = heightsPlain()
    expectThat heights.len > count_added div 2, "sentences of paste stand plain far from view; " &
        "got `" & $heights.len & "`"
    expectThat (min(heights) == HEIGHT_WORD) == (count_was < count_added), "plain sentence takes " &
        "height of words that page read before where they were half of text; got `" &
        $min(heights) & "` for each word, with `" & $count_was & "` sentences read of `" &
        $(count_was + count_added) & "`"
    # le pamoi pagbu cu zmadu ro drata lo ka clani ki'u lo nu pa kunti stuzi cu gapru ri
    expectThat max(heights) <= HEIGHT_FIRST_MOST * height_was, "plain sentence stands no higher " &
        "than its words stood before; got `" & $max(heights) & "` for each word, and `" &
        $height_was & "` before"
  ended "Plain sentence takes its height from words that page read before, where they were enough"

  # le ni clani be pa pagbu cu se jdice ro pagbu poi pu se tcidu po'o to `count_read` toi
  #   .i mu'a le gunka pu tcidu pa pagbu be pa selfi'i ca lo nu le prenu cu vimcu so'i ju'agri
  #   .i le se viska cu darno le pagbu poi stali ki'u lo nu pa pagbu poi se viska cu se pixra
  #   .i ro ju'agri cu frica ki'u lo nu le papri cu facki le ju'agri poi se vimcu ta'i le selci'a
  let paragraphs_far = (1..PARAGRAPHS_FAR).mapIt("mi klama le zarci pe li " & $it & "\n\n")
  var half = cstring(paragraphs_far.join).toModel(true)
  half.words.setLen half.words.len div 4
  half.bars.keepItIf(it.last < half.words.len)
  drawn(half, none((int, int, bool)))
  editor.focused
  let height_read = heightChunk(0)
  scrolledTo(heightPage())
  selected(0, paragraphs_far[0 ..< PARAGRAPHS_FAR * 3 div 4].foldl(a + b.len, 0))
  editor.inputted("deleteContentBackward", "")
  let height_left = heightChunk(0)
  expectThat height_left > 0 and height_left <= HEIGHT_FIRST_MOST * height_read, "paragraph that " &
      "stays takes no height of unread paragraphs that go; got `" & $height_left & "` for `" &
      $height_read & "` before"
  await settled()
  ended "Paragraph that stays after deletion in half read text takes height of one paragraph"

  # pa darno girzu cu ponse le sumji be le ni clani be ro pagbu be ri ba ro nu ciska
  #     to `heightSummed` toi
  #   .i le girzu poi vasru le korbi cu se pixra re roi pu lo nu ri darno
  #   .i ki'u bo le skami cu ralte le ni clani be pa girzu poi pu se pixra
  let
    at_far = paragraphs_far[0 ..< PARAGRAPHS_FAR * 9 div 20].foldl(a + b.len, 0)
    text_far = paragraphs_far.join
  drawn(cstring(text_far).toModel(true), none((int, int, bool)))
  editor.focused
  selected(at_far, at_far)
  for k in 0..<VISITS_FAR:
    scrolledTo(heightPage() / 2)
    await settled()
    scrolledTo(0)
    await settled()
  for (act, text, a, b) in [("insertFromPaste", "mi\n\n".repeat(PARAGRAPHS_FAR), at_far, at_far),
      ("deleteContentBackward", "", 0, at_far),
      ("insertFromPaste", text_far, 0, 0)]:
    scrolledTo(0)
    await settled()
    selected(a, b)
    editor.inputted(cstring(act), cstring(text))
    let amiss = chunksHeights()
    expectThat amiss[0] > 0 and amiss[1] == 0, "each chunk holds height of its units in task " &
        "of `" & act & "`; got `" & $amiss[1] & "` of `" & $amiss[0] & "` chunks with other height"
    await settled()
    let after = chunksHeights()
    expectThat after[1] == 0, "each chunk holds height of its units after `" & act &
        "`; got `" & $after[1] & "` of `" & $after[0] & "` chunks with other height"
    let over = chunksWords().countIt(it[0] >= 2 and it[1] > 2 * WORDS_CHUNK)
    expectThat over == 0, "each chunk that grows by `" & act & "` splits; got `" & $over &
        "` over `" & $(2 * WORDS_CHUNK) & "` words"

  # pa girzu cu ka'e jmina lo pagbu gi'e na vimcu pa pagbu
  #   .i mu'a lo cnino pagbu cu basti le pamoi pagbu be le bavla'i girzu
  #   .i ri zvati ba le romoi pagbu be le girzu
  let part_near = "mi klama le zarci .i "
  scrolledTo(0)
  drawn(cstring(part_near.repeat(SENTENCES_NEAR)).toModel(true), none((int, int, bool)))
  editor.focused
  let at_second = chunkShown(1) + ".i ".len
  await settled()
  selected(at_second, at_second)
  editor.inputted("insertFromPaste", cstring(part_near.repeat(SENTENCES_NEAR)))
  await settled()
  let over_near = chunksWords().countIt(it[0] >= 2 and it[1] > 2 * WORDS_CHUNK)
  expectThat over_near == 0, "chunk splits where units that it gains replace unit of next chunk; " &
      "got `" & $over_near & "` over `" & $(2 * WORDS_CHUNK) & "` words"
  ended "Chunk holds height of its units after each edit, and chunk that grows splits"

  # pa nu cenba pa clani ju'agri cu tcidu pa jufra be ri po'o to `#1489` toi
  #   .i le pamoi nu cenba cu rinka lo nu tcidu ro jufra ki'u lo nu le gunka na pu tcidu le ju'agri
  #   .i le romoi nu cenba cu rinka lo nu le gerna cu to'e curmi le jufra
  drawn(TEXT_WHOLE.unread, none((int, int, bool)))
  editor.focused
  var at_long = TEXT_WHOLE.find(" cu ", TEXT_WHOLE.len div 2)
  for (inserted, most) in [(" ku", int.high), (" ku", 1), (" ku cu cu", 1)]:
    selected(at_long, at_long)
    editor.inputted("insertText", cstring(inserted))
    selected(0, 0)
    await settled()
    at_long += inserted.len
    expectThat paragraphsRead() == 1 and sentencesRead() in 1..most,
        "edit in long paragraph reads one sentence of it; got `" & $sentencesRead() &
        "` sentences for `" & inserted & "`"
    expectThat current().isSameRead(current().text.toModel(true)),
        "long paragraph read by sentences equals one read whole, after `" & inserted & "`"
  expectThat current().stops.len == 1, "refused sentence stops long paragraph once"
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  discard DOCUMENT.getElementById("tab-nif").click()
  await settled()
  expectThat shown("#view-nif") == nifRead($current().text),
      "structure of long paragraph takes NIF of whole paragraph"
  discard DOCUMENT.getElementById("tab-boxes").click()
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  ended "Edit in long paragraph reads again only sentence that it changes"

  # pa nu cenba pa jufra cu cenba le pixra be no drata jufra to `#1489` toi
  #   .i ji'a ro jufra poi na se pixra cu stali le dacti be vo'a
  #   .i pa valsi poi le gerna cu to'e curmi ke'a cu cenba le klesi po'o be ro bavla'i jufra
  drawn(TEXT_WHOLE.toModel(true), none((int, int, bool)))
  editor.focused
  scrolledTo(0)
  await settled()
  await loadsStilled()
  var at_word = TEXT_WHOLE.find(" cu ", TEXT_WHOLE.find(" .i ") + 1)
  for (inserted, is_refusing) in [(" ku", false), (" cu cu", true), (" ku", true)]:
    selected(at_word, at_word)
    elsewhereWatched()
    editor.inputted("insertFromPaste", cstring(inserted))
    at_word += inserted.len
    var stale_most = 0
    for k in 0..<WAIT_MOST:
      stale_most = max(stale_most, unitsStale())
      if not isWaiting() and not isUnread(): break
      await nextFrame()
    await loadsStilled()
    let (changes, after) = (elsewhereCounted(), unitsAfter())
    expectThat stale_most <= 1, "no sentence but edited one waits for new drawing; got `" &
        $stale_most & "` after `" & inserted & "`"
    expectThat changes == @[0, 0], "edit in one sentence changes drawing of no other, and each " &
        "sentence keeps its element; got `" & $changes & "` after `" & inserted & "`"
    expectThat (after > 0) == is_refusing, "refused word marks each sentence after it; got `" &
        $after & "` after `" & inserted & "`"
    let
      model = current()
      words = wordsDrawn()
    var is_barred = newSeq[bool](model.words.len)
    for bar in model.bars:
      for i in bar.first..bar.last: is_barred[i] = true
    let
      faint = words.filterIt(it[1]).mapIt(it[0])
      faint_right = words.mapIt(it[0]).filterIt(model.stops.len > 0 and
          model.words[it].s > model.stops[0].at and
          not is_barred[it])
    expectThat faint == faint_right and (faint.len > 0) == is_refusing, "words after refused one " &
        "that no bar holds are faint, and no other word is; got `" & $faint & "` for `" &
        $faint_right & "` after `" & inserted & "`"
    expectThat hostsAmiss(current().text) == 0, "each place holds its own letters"

  # pa pagbu poi muvdu po'o cu se pixra no roi to `pages/editor.html` toi
  let lifted = unitsLifted()
  expectThat lifted[0] > 0 and lifted[1] == lifted[0] and lifted[2] > 0 and lifted[3] == 0,
      "each drawn sentence has transform, and no plain one has; got `" & $lifted & "`"

  # pa darno pagbu cu cenba le selci'a be vo'a gi'e na cenba le stuzi .a le ni clani be vo'a
  let at_letter = at_word + 1
  selected(at_letter, at_letter + 1)
  editor.inputted("insertFromPaste", "x")
  await settled()
  scrolledTo(heightPage())
  await settled()
  await loadsStilled()
  editor.inputted("historyUndo", "")
  let amiss_task = hostsAmiss(current().text)
  await settled()
  expectThat amiss_task == 0 and hostsAmiss(current().text) == 0, "undo of one letter far from " &
      "view gives plain sentence its text; got `" & $amiss_task & "` places amiss in task of undo"
  scrolledTo(0)
  await settled()

  # pa kunti linji cu fendi pa ju'agri gi'e cenba le krasi be ro pagbu poi bavla'i
  #   .i pa pagbu po'o cu basti ki'u lo nu ri se fendi
  selected(at_word, at_word)
  elsewhereWatched()
  for k in 0..<2: editor.inputted("insertParagraph", "\n")
  await settled()
  let gone = elsewhereCounted()[1]
  expectThat gone <= 1 and hostsAmiss(current().text) == 0, "split of long paragraph keeps " &
      "element of each sentence but its own, and each place holds its own letters; got `" &
      $gone & "` gone and `" & $hostsAmiss(current().text) & "` amiss"
  drawn(cstring("mi klama la ." & "alis".repeat(SYLLABLES_WIDE) & ".").toModel(true),
      none((int, int, bool)))
  await settled()
  expectThat editor.widthScrolled > 0, "writer can scroll to end of word wider than view"
  ended "Edit in long paragraph draws only sentence that it changes, and refused word fades rest"

  if is_refused:
    report "  [SKIPPED] Worker answers with each part that it reads, and page counts paragraphs " &
        "that wait: page without worker reads whole text at once"
    report "  [SKIPPED] Worker reads paragraphs in view first: page without worker reads whole " &
        "text at once"
  else:
    drawn(textParts("mi klama le zarci").unread, none((int, int, bool)))
    scrolledTo(0)
    editor.focused
    selected(0, 0)
    editor.inputted("insertText", " ")
    await settled()
    let
      (reads_top, part_top) = partFirst()
      paragraphs_top = ($current().text).toParagraphs
      fresh_top = current().text.toModel(true)
    expectThat partsTaken() > 0 and reads_top == 1 and
        part_top.waiting == COUNT_PARAGRAPHS_PARTS - 1,
        "worker answers with part after first paragraph that it reads, and counts rest as " &
        "waiting; got `" & $reads_top & "` reads and `" & $part_top.waiting & "` waiting"
    expectThat part_top.words.len > 0 and part_top.words.allIt(
        it.s >= paragraphs_top[0].a and it.e <= paragraphs_top[0].b + 1),
        "part holds words of first paragraph alone"
    expectThat current().words == fresh_top.words and current().bars == fresh_top.bars and
        current().stops == fresh_top.stops and current().waiting == 0 and
        DOCUMENT.getElementById("count-waiting").hidden.to(bool),
        "last answer holds what fresh read holds, and shows no paragraph as waiting"
    expectThat reads_top >= 0 and part_top.shifted(0, 0, cstring(" "),
        cstring(" " & $part_top.text)).waiting == part_top.waiting,
        "part that edit shifts keeps its count of paragraphs that wait"
    if reads_top >= 0: drawn(part_top, none((int, int, bool)))
    expectThat not DOCUMENT.getElementById("count-waiting").hidden.to(bool) and
        shown("#count-waiting-text") == waitingLine(Language.English, COUNT_PARAGRAPHS_PARTS - 1),
        "drawn part counts paragraphs that wait; got `" & shown("#count-waiting-text") & "`"
    expectThat current().words.len == part_top.words.len and current().text == fresh_top.text,
        "drawn part shows whole text, and words of paragraphs that it read alone"
    drawn(fresh_top, none((int, int, bool)))
    ended "Worker answers with each part that it reads, and page counts paragraphs that wait"

    drawn(textParts("do klama le zdani").unread, none((int, int, bool)))
    discard queryAll("#editor .unit")[^1].scrollIntoView()
    await nextFrame()
    let text_ending = current().text.unitsCounted
    editor.focused
    selected(text_ending, text_ending)
    editor.inputted("insertText", " ")
    await settled()
    let
      (reads_end, part_end) = partFirst()
      paragraphs_end = ($current().text).toParagraphs
      view = viewAsked()
      read_end = paragraphs_end.findIt(part_end.words.len > 0 and it.a <= part_end.words[0].s and
          part_end.words[0].s <= it.b)
    expectThat reads_end == 1 and read_end > 0 and paragraphs_end[read_end].a <= view.b and
        paragraphs_end[read_end].b >= view.a,
        "worker reads first paragraph in view, and not first paragraph of text, when view shows " &
        "end; got paragraph `" & $read_end & "` for view `" & $view & "`"
    expectThat part_end.words.allIt(it.s >= paragraphs_end[read_end].a and
        it.e <= paragraphs_end[read_end].b + 1), "part holds words of that paragraph alone"
    scrolledTo(0)
    ended "Worker reads paragraphs in view first"
  report "  [SKIPPED] Worker reads first paragraphs that scroll shows while it reads: worker " &
      "takes notice of view only between two slices of 50 ms, and read of text of test can " &
      "end in its first slice, so no count fixes which paragraph notice reaches"

  # pa pagbu poi le gunka cu tcidu le pamoi ju'agri be ke'a po'o cu se pixra to `#1457D1` toi
  #   .i re selci'a cu ponse le mintu pamoi ju'agri
  #   .i ku'i le remoi selci'a cu ponse lo ju'agri poi zmadu lo ju'agri pe le pamoi
  #   .i le pagbu cu se zbasu ta'i le se tcidu be le pamoi ju'agri .e le selci'a be le mulno
  #   .i pa cmalu selci'a cu se pixra pu ro pagbu
  #   .i se ki'u bo le papri cu ralte no ni clani be pa pagbu be le pu pagbu
  #   .i le cipra cu kancu le dacti ca le nu pixra pu lo nu lo jitro cu jmina lo pagbu
  await settled()
  var loaded: seq[array[3, int]]
  for count in [COUNT_PARAGRAPHS_FAR, 10 * COUNT_PARAGRAPHS_FAR]:
    drawn(cstring("coi").toModel(true), none((int, int, bool)))
    scrolledTo(0)
    await nextFrame()
    let text = textParts("mi klama le zarci", count)
    var part = cstring(text[text.toParagraphs[0]]).toModel(true)
    (part.text, part.waiting) = (cstring(text), count - 1)
    drawn(part, none((int, int, bool)))
    let units = shownAll("#editor .unit:not(.off)")
    loaded.add [shownAll("#editor .unit:not(.off) [data-s]").len, units.foldl(a + b.len, 0),
        text.len]
    expectThat queryAll("#editor .unit:not(.off) > .brk").len == units.len,
        "each unit near view breaks after it, also where it holds no word; got `" &
        $queryAll("#editor .unit:not(.off) > .brk").len & "` of `" & $units.len & "`"
  expectThat loaded[0][0] == loaded[1][0],
      "part builds same words and pieces of text near view, whatever count of paragraphs waits " &
      "after it; got `" &
      $loaded[0][0] & "` and `" & $loaded[1][0] & "`"
  expectThat loaded[1][1] * 10 < loaded[1][2],
      "part builds text near view alone, and not text that waits far from it; got `" &
      $loaded[1][1] & "` of `" & $loaded[1][2] & "` characters"
  drawn(cstring(" \n\nmi klama").toModel(true), none((int, int, bool)))
  expectThat queryAll("#editor .unit").len == 1,
      "line of spaces that opens text stays in first unit; got `" &
      $queryAll("#editor .unit").len & "` units"
  ended "Part draws words of paragraphs near view alone, and each unit breaks after it, " &
      "whatever count of paragraphs waits after it"
  report "  [SKIPPED] Part builds no element for each far paragraph: page builds one " &
      "placeholder for each far paragraph, an open question of PROVENANCE.md"

  # le papri cu ganra ro cmene pe pa nu pixra ca pa roi to `#1457D4 a` toi
  #   .i pa nu ganra cu fasnu ca ro nu le papri cu tcidu lo stuzi ba lo nu ciska
  #   .i se ki'u bo le klani be lo nu ganra cu na zenba le klani be lo cmene
  #   .i le pamoi nu pixra cu cfari le liste pe le ni clani be lo lerfu
  let sentence_labeled = "mi klama le zarci"
  var layouts_draw, labels_draw: seq[int]
  let text_labeled = (0..<COUNT_SENTENCES_LABELED).mapIt(sentence_labeled).join(" .i ")
  drawn(cstring(text_labeled).toModel(true), none((int, int, bool)))
  await settled()
  for count in [1, COUNT_SENTENCES_LABELED]:
    drawn(cstring("coi").toModel(true), none((int, int, bool)))
    await settled()
    let model = cstring((0..<count).mapIt(sentence_labeled).join(" .i ")).toModel(true)
    layoutsWatched()
    drawn(model, none((int, int, bool)))
    layouts_draw.add layoutsCounted()
    labels_draw.add queryAll("#editor b.auto").len
    expectThat queryAll("#editor .unit").len == count and queryAll("#editor .unit.off").len == 0,
        "draw holds each sentence, since one that waits costs layout of its own; got `" &
        $queryAll("#editor .unit.off").len & "` that wait of `" & $count & "`"
    await settled()
  expectThat labels_draw[0] > 0 and labels_draw[1] >= 4 * labels_draw[0],
      "longer text names more labels; got `" & $labels_draw & "`"
  expectThat layouts_draw[1] == layouts_draw[0],
      "page lays out each draw same count of times, whatever count of labels it names; got `" &
      $layouts_draw & "` for `" & $labels_draw & "` labels"
  ended "Page lays out labels of draw at once, whatever count of labels it names"

  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  for text in TEXTS_ALONE:
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    discard DOCUMENT.getElementById("tab-tree").click()
    await settled()
    var alone: array[2, int]
    for range in text.toParagraphs:
      let found = levelsCounted(treeRead(text[range]))
      alone = [alone[0] + found[0], alone[1] + found[1]]
    # le papri cu pixra le tricu be ro ju'agri poi jibni le se viska po'o
    var tree: array[2, int]
    for group in queryAll("#view-tree > *"):
      discard group.scrollIntoView()
      await nextFrame()
      await settled()
      let found = levelsCounted($group.innerHTML.to(cstring))
      tree = [tree[0] + found[0], tree[1] + found[1]]
    let merged = paragraphsAmiss(current())
    expectThat alone[1] > 0, "some paragraph stays open: `" & text.escape & "`"
    expectThat tree == alone, "tree marks each paragraph as tree of paragraph alone marks it, " &
        "as error or unfinished: `" & text.escape & "`; got `" & $tree & "` for `" & $alone & "`"
    expectThat merged.len == 0, "each paragraph holds what it holds when read alone: `" &
        text.escape & "`; got `" & merged & "`"
  discard DOCUMENT.getElementById("tab-boxes").click()
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  ended "Tree draws each paragraph as parser reads it alone, and merge keeps each place and sign"

  # le papri cu pixra le pagbu be le tricu poi jibni le se viska po'o to `#1489` toi
  #   .i pa pagbu cu clani le tricu be `TEXT_WHOLE`
  #   .i ku'i le remoi selci'a cu vasru so'i ju'agri poi na mintu le ni clani
  let
    text_uneven = (0..<COUNT_PARAGRAPHS_PARTS).mapIt("mi klama li " & $it &
        " .i do citka lo plise".repeat(it mod 5)).join("\n\n")
    text_heights = textParts("mi klama", COUNT_PARAGRAPHS_FAR) & "\n\n" & text_uneven
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  discard DOCUMENT.getElementById("tab-tree").click()
  let host_tree = DOCUMENT.getElementById("view-tree")
  for text in [TEXT_WHOLE, text_uneven]:
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    await settled()
    let lines = text.linesNif
    for (across, along) in PLACES_TAB:
      await host_tree.scrolledTab(across, along)
      await settled()
      expectThat treeAmiss(lines) == "", "figures in view hold each mark that whole drawing " &
          "shows there; got `" & treeAmiss(lines) & "` at `" & $(across, along) & "`"
    let
      count_whole = treeRead(text).count("<g>")
      count_drawn = queryAll("#view-tree g").len
    expectThat count_drawn * 4 < count_whole, "page draws marks near view alone; got `" &
        $count_drawn & "` of `" & $count_whole & "`"

  # pa prenu poi tcidu ro tricu cu zenba le klani be lo tricu poi se ralte su'e `TREES_MOST` po'o
  #   .i ro tricu poi jibni le se viska cu bredi pu lo nu ri se viska
  #   .i le gunka ji'a cu ralte so'u tricu
  #   .i ku'i le cipra cu viska le liste be le gunka va'o lo nu le papri cu ponse no gunka po'o
  for step in 0..COUNT_STEPS_TAB:
    await host_tree.scrolledTab(0.0, step / COUNT_STEPS_TAB)
    await settled()
    let
      edge = host_tree.getBoundingClientRect()
      (top, height) = (edge.top.to(float), edge.height.to(float))
    var count_empty, count_far = 0
    for figure in queryAll("#view-tree > *"):
      let
        r = figure.getBoundingClientRect()
        gap = max(top - r.bottom.to(float), r.top.to(float) - top - height)
        is_empty = figure.querySelector("g").isNull
      if gap < height / 2.0 and is_empty: inc count_empty
      if gap > height and not is_empty: inc count_far
    expectThat count_empty == 0, "trees near view are drawn before they show; got `" &
        $count_empty & "` empty at step `" & $step & "`"
    expectThat count_far <= TREES_MOST, "page keeps marks of few trees that left view; got `" &
        $count_far & "` at step `" & $step & "`"
  expectThat not is_refused or FIGURES_HELD.len in 1..FIGURES_MOST,
      "worker keeps few trees; got `" & $FIGURES_HELD.len & "`"
  await host_tree.scrolledTab(0.0, 0.0)
  await settled()
  expectThat treeAmiss(text_uneven.linesNif) == "", "tree that page emptied draws again; got `" &
      treeAmiss(text_uneven.linesNif) & "`"
  ended "Tree draws marks near its view alone, and each figure in view shows whole drawing there"

  # pa nu cenba cu jgari le stuzi poi le prenu cu muvdu le tricu fi ke'a
  block:
    drawn(cstring(TEXT_WHOLE).toModel(true), none((int, int, bool)))
    await settled()
    await host_tree.scrolledTab(0.5, 0.5)
    await settled()
    let figure = DOCUMENT.querySelector("#view-tree figure")
    figure.scrollLeft = figure.scrollLeft.to(float) + 3.0 * figure.clientWidth.to(float)
    await nextFrame()
    await settled()
    expectThat treeAmiss(TEXT_WHOLE.linesNif) == "", "tree draws marks that sideways scroll " &
        "alone brings; got `" & treeAmiss(TEXT_WHOLE.linesNif) & "`"
    let
      (left, top) = (figure.scrollLeft.to(float), host_tree.scrollTop.to(float))
      at = TEXT_WHOLE.find(" cu ", TEXT_WHOLE.len div 3)
    editor.focused
    selected(at, at)
    editor.inputted("insertFromPaste", " ku")
    await settled()
    expectThat DOCUMENT.querySelector("#view-tree figure") == figure and
        figure.scrollLeft.to(float) == left and host_tree.scrollTop.to(float) == top,
        "tree stays where reader put it while text changes"
    expectThat treeAmiss(($current().text).linesNif) == "", "tree shows text after edit; got `" &
        treeAmiss(($current().text).linesNif) & "`"

    # pa clani tricu poi binxo lo ka cmalu cu vasru no pu selpu'i
    #   .i ki'u bo le samtci cu xruti le tricu le krasi be ri
    figure.scrollLeft = float(figure.clientWidth.to(int)) * 0.95
    await nextFrame()
    await settled()
    figure.scrollLeft = float(figure.clientWidth.to(int)) * 1.35
    await nextFrame()
    await settled()
    selected(0, unitsCounted(current().text))
    editor.inputted("insertFromPaste", "coi")
    await settled()
    expectThat treeAmiss(($current().text).linesNif) == "", "tree that shrinks under view holds " &
        "no mark of old text; got `" & treeAmiss(($current().text).linesNif) & "`"

    # pa cnino ju'agri cu cenba le cmene be ro bavla'i tricu
    drawn(cstring(text_uneven).toModel(true), none((int, int, bool)))
    await settled()
    editor.focused
    for along in [0.0, 1.0]:  # le romoi stuzi cu darno ro ju'agri poi se cenba
      await host_tree.scrolledTab(0.0, 0.0)
      await settled()
      await host_tree.scrolledTab(0.0, along)
      await settled()
      for (at, kind, inserted) in [(2, "insertText", "\n\n"), (0, "insertFromPaste", "coi .i "),
          (0, "historyUndo", ""), (0, "historyUndo", "")]:
        if kind != "historyUndo": selected(at, at)
        editor.inputted(cstring(kind), cstring(inserted))
        await settled()
        expectThat treeAmiss(($current().text).linesNif) == "", "tree follows paragraph that " &
            "comes or goes before it; got `" & treeAmiss(($current().text).linesNif) &
            "` after `" & kind & "` of `" & inserted.escape & "` at `" & $along & "`"
  ended "Tree stays where reader put it while text changes, and each paragraph takes its number"

  # pa se spuda be pa pu selci'a cu galfi no tricu be pa cnino selci'a
  #   .i pa nu cuxna pa mupli cu basti ro ju'agri ca lo nu le gunka cu ca'o zbasu
  block:
    let text_turned = text_uneven.split("\n\n").reversed.join("\n\n")
    drawn(cstring(text_uneven).toModel(true), none((int, int, bool)))
    for k in 0..<WAIT_MOST:
      if IS_PIECE_PENDING: break
      await nextFrame()
    expectThat IS_PIECE_PENDING, "page waits for piece of old text"
    drawn(cstring(text_turned).toModel(true), none((int, int, bool)))
    await settled()
    expectThat treeAmiss(text_turned.linesNif) == "", "piece of old text changes no tree of new " &
        "one; got `" & treeAmiss(text_turned.linesNif) & "`"
  ended "Piece that worker makes of old text changes no tree of new text"

  # pa pagbu poi klama cu na muvdu le se viska
  #   .i ki'u bo le papri cu smadi le ni clani be ro darno tricu
  block:
    discard DOCUMENT.getElementById("tab-boxes").click()
    drawn(cstring(text_heights).toModel(true), none((int, int, bool)))
    await settled()
    discard DOCUMENT.getElementById("tab-tree").click()
    proc placeFirst(): (int, float) =
      ## le stuna'u be le pamoi ju'agri poi se viska .e le stuzi be ri
      for k, group in queryAll("#view-tree > *"):
        if group.touchesIn(host_tree):
          return (k, group.getBoundingClientRect().top.to(float))
      (-1, 0.0)
    for k in 0..<WAIT_MOST:
      if queryAll("#view-tree > *").len == text_heights.toParagraphs.len: break
      await nextFrame()
    host_tree.scrollTop = 0.5 * host_tree.scrollHeight.to(float)
    proc isDrawnSeen(): bool =
      ## jdice lo du'u ro tricu poi se viska cu vasru lo selpu'i
      queryAll("#view-tree > *").allIt(not it.touchesIn(host_tree) or
          not it.querySelector("g").isNull)
    for k in 0..<WAIT_MOST:
      await nextFrame()
      if isDrawnSeen(): break
    let
      (group_seen, top_seen) = placeFirst()
      height_guessed = host_tree.scrollHeight.to(int)
    var amiss = 0
    for k in 0..<WAIT_MOST:
      if not isWaiting(): break
      await nextFrame()
      let (group, top) = placeFirst()
      if group != group_seen or abs(top - top_seen) > 1.0: inc amiss
    expectThat group_seen > 0 and host_tree.scrollHeight.to(int) != height_guessed and amiss == 0,
        "paragraph in view keeps its place while heights above it come; got `" & $amiss &
        "` frames amiss for paragraph `" & $group_seen & "`"
    # pa ju'agri poi cnino gi'e gapru le se viska cu muvdu no tricu poi se viska
    #   .i pa cnino ju'agri cu ponse le ni clani poi se smadi pu lo nu ri se pixra
    #   .i ji'a le ju'agri poi se cenba cu jgari le tricu be vo'a va'o lo nu ri du le pamoi se viska
    editor.focused
    for (place, at, kind, inserted) in [
        (0.5, 0, "insertFromPaste", "coi do\n\nco'o do\n\n"),
        (0.5, 2, "insertText", "\n\n"),
        (0.5, 0, "historyUndo", ""),
        (0.0, 0, "insertFromPaste", "do mo\n\nki'e do\n\n")]:
      host_tree.scrollTop = max(TOP_TREE_MOVED, place * host_tree.scrollHeight.to(float))
      await nextFrame()
      await settled()
      let
        figures = queryAll("#view-tree > *")
        (k_seen, top_kept) = placeFirst()
        figure = figures[k_seen]
      if kind != "historyUndo": selected(at, at)
      editor.inputted(cstring(kind), cstring(inserted))
      var moved_most = 0.0
      for k in 0..<WAIT_MOST:
        await nextFrame()
        moved_most = max(moved_most, abs(figure.getBoundingClientRect().top.to(float) - top_kept))
        if not isWaiting() and not isUnread(): break
      let (k_after, _) = placeFirst()
      expectThat k_after != k_seen and moved_most <= 1.0 and
          queryAll("#view-tree > *")[k_after] == figure, "tree in view keeps its place while " &
          "paragraph comes or goes above it; got `" & $moved_most & "` px after `" & kind &
          "` at `" & $place & "`, and tree `" & $k_after & "` for `" & $k_seen & "`"
  ended "Heights of far trees, and paragraphs that come or go, move no tree in view"

  # le selci'a be fi `NIF` cu vasru ro linji gi'e se ganra bu'u le se viska po'o
  #   .i se ki'u bo le prenu ka'e cuxna gi'e sisku le mulno
  discard DOCUMENT.getElementById("tab-nif").click()
  let host_nif = DOCUMENT.getElementById("view-nif")
  for text in [TEXT_WHOLE & "\n\n" & text_uneven, text_heights]:
    drawn(cstring(text).toModel(true), none((int, int, bool)))
    await settled()
    for (across, along) in PLACES_TAB:
      await host_nif.scrolledTab(across, along)
      expectThat nifAmiss(text) == "", "NIF shows each line, and no empty place in view; got `" &
          nifAmiss(text) & "` at `" & $(across, along) & "`"
      await settled()
    expectThat text != text_heights or linesSkipped() * 4 > text.toParagraphs.len,
        "browser lays out no line of NIF far from view; got `" & $linesSkipped() & "` skipped"
    expectThat ($host_nif.selectedText).strip == nifRead(text).strip,
        "selection of whole NIF holds each line"
    editor.focused
    for (at, kind, inserted) in [(0, "insertFromPaste", "coi .i "), (2, "insertText", "\n\n"),
        (0, "historyUndo", ""), (0, "historyUndo", "")]:
      if kind != "historyUndo": selected(at, at)
      editor.inputted(cstring(kind), cstring(inserted))
      await settled()
      expectThat nifAmiss($current().text) == "", "NIF follows edit; got `" &
          nifAmiss($current().text) & "` after `" & kind & "` of `" & inserted.escape & "`"

  # pa clani linji poi binxo lo ka cmalu cu vasru no pagbu poi pu zmadu
  drawn(cstring(TEXT_WHOLE).toModel(true), none((int, int, bool)))
  await settled()
  let count_slices = queryAll("#view-nif .slice").len
  selected(TEXT_WHOLE.find(" .i ", TEXT_WHOLE.len div 4), TEXT_WHOLE.len)
  editor.inputted("deleteContentBackward", "")
  selected(0, 0)
  await settled()
  let count_fewer = queryAll("#view-nif .slice").len
  # le pu linji cu stali ze'a lo nu le gunka cu ciska le cnino
  host_nif.blanksWatched(".slice")
  selected(0, 0)
  editor.inputted("insertFromPaste", "coi .i ")
  await settled()
  let count_blank = blanksCounted()
  expectThat count_blank == 0, "line of NIF stays while worker writes new one; got `" &
      $count_blank & "` tasks that left no line"
  expectThat count_fewer in 1..<count_slices and nifAmiss($current().text) == "", "line of NIF " &
      "that shrinks drops slices_nif it no longer fills; got `" & $count_fewer & "` of `" &
      $count_slices & "`, and `" & nifAmiss($current().text) & "`"

  # le skami cu ganra le jibni be le se viska po'o ji'a ba pa clani nu muvdu
  #   .i pa pagbu poi ka'e se viska ba pa cmalu nu muvdu cu stali lo nu se ganra
  drawn(cstring(TEXT_WHOLE).toModel(true), none((int, int, bool)))
  await host_nif.scrolledTab(0.0, 0.0)
  await settled()
  let slices_nif = queryAll("#view-nif .slice")
  host_nif.scrollLeft = slices_nif[0].getBoundingClientRect().width.to(float) +
      2.0 * host_nif.clientWidth.to(float)
  await nextFrame()
  await nextFrame()
  let is_kept = slices_nif[0].matches(".near").to(bool)
  for step in 0..COUNT_STEPS_TAB:
    await host_nif.scrolledTab(step / COUNT_STEPS_TAB, 0.0)
    let count_near = queryAll("#view-nif .slice.near").len
    expectThat count_near in 1..SLICES_NEAR_MOST, "browser lays out few slices of long line " &
        "after long scroll; got `" & $count_near & "` of `" & $slices_nif.len & "`"
  expectThat is_kept, "slice stays laid out while reader is near it"
  drawn(cstring(text_heights).toModel(true), none((int, int, bool)))
  await settled()
  for step in 0..COUNT_STEPS_TAB:
    await host_nif.scrolledTab(0.0, step / COUNT_STEPS_TAB)
    let (count_near, count_groups) = (queryAll("#view-nif .group.near").len,
        queryAll("#view-nif .group").len)
    expectThat count_near >= 1 and count_near * 2 < count_groups, "browser lays out few groups " &
        "of lines after long scroll; got `" & $count_near & "` of `" & $count_groups & "`"
  ended "Tab of NIF holds whole NIF, and lays out lines near its view alone"

  # le papri cu cpedu le jibni be le se viska pu lo drata
  block:
    drawn(cstring(text_heights).toModel(true), none((int, int, bool)))
    await settled()
    for (host, tab) in [(host_nif, "nif"), (host_tree, "tree")]:
      if is_refused: break
      discard DOCUMENT.getElementById(cstring("tab-" & tab)).click()
      await settled()
      await host.scrolledTab(0.0, 0.5)
      WORKER.asksWatched
      # pa cnino se tcidu cu rinka lo nu ro linji cu se cpedu
      #   .i pa nu muvdu cu rinka lo nu le tricu cu se cpedu
      #   .i pa tricu cu cfari bu'u le gapru be le se viska
      #   .i ki'u bo le tricu poi gapru ri cu jibni gi'e na se viska
      if tab == "nif": drawn(cstring(text_heights).toModel(true), none((int, int, bool)))
      else:
        let
          figures = queryAll("#view-tree > *")
          tops = [figures[figures.len div 4], host].mapIt(it.getBoundingClientRect().top.to(float))
        host.scrollTop = host.scrollTop.to(float) + tops[0] - tops[1] + 1.0
      await nextFrame()
      await settled()
      let
        asked = askFirst()
        hosts = queryAll(if tab == "nif": cstring"#view-nif .line" else: "#view-tree > *")
        at = asked + (if tab == "nif": 1 else: 0)  # le minde poi krasi le selci'a cu pamoi linji
        (edge, part) = (host.getBoundingClientRect(), hosts[at].getBoundingClientRect())
        high = edge.height.to(float)
        gap = max(edge.top.to(float) - part.bottom.to(float),
            part.top.to(float) - edge.bottom.to(float))
        gap_most = if tab == "tree": 0.0 else: high  # ro tricu poi se viska cu lidne ro drata
      expectThat asked > 0 and gap < gap_most, "page asks part of " & tab & " near view first; " &
          "got `" & $asked & "`, `" & $gap & "` px from view of `" & $high & "`"
    discard DOCUMENT.getElementById("tab-tree").click()

    # pa nu cenba le ni ganra be le papri cu cpedu le pagbu poi binxo lo se viska
    await host_tree.scrolledTab(0.0, 0.0)
    let panel = DOCUMENT.getElementById("structure")
    panel.style.maxWidth = cstring(WIDTH_WRAPPED)
    drawn(cstring(TEXT_WHOLE).toModel(true), none((int, int, bool)))
    await settled()
    panel.style.maxWidth = cstring""
    resized()
    await nextFrame()
    await settled()
    expectThat treeAmiss(TEXT_WHOLE.linesNif) == "", "wider window brings marks of its new " &
        "part; got `" & treeAmiss(TEXT_WHOLE.linesNif) & "`"
  ended "Page asks what is near view first, and again once window grows"

  # pa nu cenba .a pa nu muvdu .a pa nu cuxna pa pagbu cu ka'e klama ca lo nu pa se spuda cu denpa
  #   .i le papri na denpa no da ne'i ti
  block:
    var random_tabs = initRand(SEED_EDITS)
    drawn(cstring(TEXT_TAG & "\n\n" & text_uneven).toModel(true), none((int, int, bool)))
    editor.focused
    for step in 0..<COUNT_STEPS_TAB:
      let
        name = random_tabs.sample(["tree", "nif", "tree", "boxes"])
        size = current().text.unitsCounted
      discard DOCUMENT.getElementById(cstring("tab-" & name)).click()
      for _ in 0..random_tabs.rand(3):
        let at = random_tabs.rand(size div 2)
        case random_tabs.rand(4)
        of 0:
          selected(at, at)
          editor.inputted("insertFromPaste", cstring(random_tabs.sample([" ku ", "\n\n", "é "])))
        of 1:
          selected(at, at + random_tabs.rand(9))
          editor.inputted("deleteContentBackward", "")
        of 2: editor.inputted("historyUndo", "")
        of 3: await DOCUMENT.getElementById(cstring("view-" & name)).scrolledTab(
            random_tabs.rand(1.0), random_tabs.rand(1.0))
        else: await nextFrame()
      # pa valsi poi ca'o se ciska cu cenba no pixra to `#1489D7` toi
      selected(0, 0)
      await nextFrame()
      for tab in ["tree", "nif"]:
        discard DOCUMENT.getElementById(cstring("tab-" & tab)).click()
        await settled()
        let
          text = $current().text
          amiss = if tab == "tree": treeAmiss(text.linesNif) else: nifAmiss(text)
        expectThat amiss == "", "tab of " & tab & " shows text after step `" & $step & "`; got `" &
            amiss & "`"
  discard DOCUMENT.getElementById("tab-boxes").click()
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  ended "Tree and NIF show text after edits, scrolls and tabs that come while piece waits"

  # le selci'a be fi `NIF` poi klama mu'i lo nu fukpi cu se jarco ji'a ba lo nu le prenu cu kalri ri
  block:
    clipboardFaked()
    drawn(cstring(text_uneven).toModel(true), none((int, int, bool)))
    await settled()
    expectThat pressed("#palette-open"), "button opens palette for NIF while structure is shut"
    let input_shut = DOCUMENT.getElementById("palette-input")
    input_shut.searched("NIF")
    input_shut.keyed("Enter", "Enter", false, false)
    await copyAnswered()
    expectThat $clipboardHeld() == nifRead(text_uneven), "copy as NIF needs no open structure"
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    discard DOCUMENT.getElementById("tab-nif").click()
    await settled()
    expectThat nifAmiss(text_uneven) == "", "tab of NIF shows NIF that copy took before; got `" &
        nifAmiss(text_uneven) & "`"
    discard DOCUMENT.getElementById("tab-boxes").click()
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await settled()
  ended "Tab of NIF shows NIF that copy took while structure was shut"

  # pa nu kalri le tricu cu mulno le valsi poi ca'o se ciska to `#1489D7` toi
  #   .i se ki'u bo le tricu na jarco le pu selci'a
  block:
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    discard DOCUMENT.getElementById("tab-tree").click()
    await settled()
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    editor.focused
    selected(0, unitsCounted(current().text))
    editor.inputted("insertText", "c")
    for letter in ["o", "i"]: editor.inputted("insertText", cstring(letter))
    await nextFrame()
    expectThat IS_DRAW_PENDING, "word waits while person types it"
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await nextFrame()
    await settled()
    expectThat treeAmiss("coi".linesNif) == "", "structure that opens during word shows text " &
        "of now; got `" & treeAmiss("coi".linesNif) & "`"
    discard DOCUMENT.getElementById("tab-boxes").click()
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await settled()
  ended "Structure that opens while word is open shows text of now"

  # pa gunka poi fliba ca lo nu ri zbasu pa pagbu cu cirko no pagbu
  #   .i le papri cu zbasu ro drata pagbu ta'i vo'a
  if is_refused:
    report "  [SKIPPED] Tabs fill after worker fails during piece: page has no worker"
  else:
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    for (tab, lead) in [("tree", "mi viska lo tricu"), ("nif", "mi viska lo linji")]:
      let text = textParts(lead)  # no pu selci'a cu ponse pa pagbu be ri
      drawn(cstring(text).toModel(true), none((int, int, bool)))
      await settled()
      discard DOCUMENT.getElementById(cstring("tab-" & tab)).click()
      for k in 0..<WAIT_MOST:
        if IS_PIECE_PENDING: break
        await nextFrame()
      expectThat IS_PIECE_PENDING and not WORKER.isNil, "page waits for piece of worker"
      discard WORKER.onerror(jsUndefined)
      expectThat WORKER.isNil, "page drops worker that failed"
      # le papri cu tcidu ta'i vo'a ba lo nu denpa
      #   .i le papri cu ponse le pu se tcidu be vo'a po'o ze'a la'e di'u
      for k in 0..<2: await nextFrame()
      discard fired(PAUSE)
      await nextFrame()
      await settled()
      let amiss = if tab == "tree": treeAmiss(text.linesNif) else: nifAmiss(text)
      expectThat amiss == "", "tab of " & tab & " fills after worker fails; got `" & amiss & "`"
      discard DOCUMENT.getElementById("tab-boxes").click()
      started(script)
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    drawn(cstring(TEXT_TAG).toModel(true), none((int, int, bool)))
    await settled()
    ended "Tabs fill after worker fails during piece"

  if is_refused:
    report "  [SKIPPED] Tree draws first paragraph while rest waits, and copy as NIF waits for " &
        "whole read: page without worker reads whole text at once"
    report "  [SKIPPED] Worker reads paragraph that repeats another once, whatever part goes " &
        "out before it: page without worker reads whole text at once"
  else:
    # le tricu cu pixra le pamoi ju'agri pu lo nu le gunka cu tcidu ro ju'agri
    #   .i ku'i le nu fukpi le selci'a be fi `NIF` cu denpa lo nu ro ju'agri cu se tcidu
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    discard DOCUMENT.getElementById("tab-tree").click()
    await settled()
    clipboardFaked()
    let text_waiting = textParts("mi klama lo zdani", COUNT_PARAGRAPHS_WAITING)
    drawn(text_waiting.unread, none((int, int, bool)))
    template isRestWaiting: bool = not DOCUMENT.getElementById("count-waiting").hidden.to(bool)
      ## jdice lo du'u le papri cu cusku lo du'u pa ju'agri cu denpa
    var is_tree_first = false
    for k in 0..<WAIT_MOST:
      if not isWaiting() and not isUnread(): break
      if isRestWaiting() and "zdani" in shown("#view-tree"):
        is_tree_first = true
        break
      await nextFrame()
    expectThat is_tree_first, "tree draws first paragraph while worker reads rest"
    expectThat pressed("#palette-open"), "button opens palette for NIF while rest waits"
    let input_nif = DOCUMENT.getElementById("palette-input")
    input_nif.searched("NIF")
    input_nif.keyed("Enter", "Enter", false, false)
    let copied_part = $clipboardHeld() & shown("#notice")
    await copyAnswered()
    expectThat copied_part.len == 0 and $clipboardHeld() == nifRead(text_waiting),
        "copy as NIF waits for whole read, and copies NIF of whole text; got `" &
        $copied_part.len & "` characters of copy and notice while rest waited"
    discard DOCUMENT.getElementById("tab-boxes").click()
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await settled()
    ended "Tree draws first paragraph while rest waits, and copy as NIF waits for whole read"

    # le romoi nu fukpi cu basti ro nu fukpi poi denpa to `V.14` toi
    #   .i ji'a pa valsi poi ca'o se ciska cu fanta no nu cusku le danfu
    proc copyAsked(query: cstring) =
      ## cuxna pa nu fukpi ne'i le liste
      expectThat pressed("#palette-open"), "button opens palette for copy while read goes on"
      input_nif.searched(query)
      input_nif.keyed("Enter", "Enter", false, false)
    proc noticesCounted() {.importjs: "(function() { window.noticesCount = 0; " &
        "if (window.noticesWatcher) window.noticesWatcher.disconnect(); " &
        "window.noticesWatcher = new MutationObserver(function() { " &
        "if (document.getElementById('notice').textContent) window.noticesCount++; }); " &
        "window.noticesWatcher.observe(document.getElementById('notice'), " &
        "{ childList: true, characterData: true, subtree: true }); })()".}
      ## cfari lo nu kancu ro notci
    proc countNotices(): int {.importjs: "(window.noticesCount)".}
      ## le klani be ro notci ba `noticesCounted`
    # le papri cu cpedu no nu tcidu pa selci'a poi ri pu tcidu ke'a
    #   .i se ki'u bo ro nu cipra cu ponse pa cnino selci'a
    for (first, second, place) in [("NIF", "interlinear", "zarci"), ("NIF", "NIF", "ckule"),
        ("interlinear", "NIF", "kumfa")]:
      let text = textParts("mi klama lo " & place, COUNT_PARAGRAPHS_WAITING)
      drawn(text.unread, none((int, int, bool)))
      clipboardFaked()
      noticesCounted()
      copyAsked(cstring(first))
      copyAsked(cstring(second))
      await settled()
      await copyAnswered()
      for _ in 0..<FRAMES_COPIED: await nextFrame()
      let held = $clipboardHeld()
      expectThat (held == nifRead(text)) == (second == "NIF") and
          held.startsWith("mi klama") == (second == "interlinear"), "last copy wins where `" &
          second & "` follows `" & first & "`; got `" & held[0 ..< min(held.len, 40)] & "`"
      expectThat countNotices() == 1, "copy that later one replaces says nothing, as `" & first &
          "` before `" & second & "`; got `" & $countNotices() & "` notices"
    for text in ["mi tavla lo prenu", textParts("mi klama lo panka", COUNT_PARAGRAPHS_WAITING)]:
      drawn(text.unread, none((int, int, bool)))
      clipboardFaked()
      copyAsked("NIF")
      editor.focused
      let at_end = unitsCounted(current().text)
      selected(at_end, at_end)
      for letter in TEXT_TYPED_LATE: editor.inputted("insertText", cstring($letter))
      await copyAnswered()
      expectThat "prami" in $clipboardHeld() and $clipboardHeld() == nifRead($current().text),
          "copy that waits closes word that person left open, and holds text as it stands; got `" &
          $($clipboardHeld()).len & "` characters of `" & $nifRead($current().text).len & "`"
      await settled()
    ended "Last copy wins, says one thing, and waits for no word that person left open"

    # le gunka cu tcidu pa roi po'o pa ju'agri poi mintu pa drata to `#1457D1` toi
    #   .i le pamoi pagbu cu se benji pu lo nu le gunka cu tcidu le pamoi ju'agri poi mintu
    let
      repeated = "mi klama lo cmana li 1 .i do citka lo plise"
      text_repeated = ["mi klama lo cmana li 0 .i do citka lo plise", repeated,
          "mi klama lo cmana li 2 .i do citka lo plise", repeated].join("\n\n")
    drawn(text_repeated.unread, none((int, int, bool)))
    scrolledTo(0)
    editor.focused
    selected(0, 0)
    editor.inputted("insertText", " ")
    await settled()
    expectThat paragraphsRead() == 3, "worker reads paragraph that repeats another once, also " &
        "where part goes out before it reads either; got `" & $paragraphsRead() & "` reads"
    ended "Worker reads paragraph that repeats another once, whatever part goes out before it"

  drawn(cstring(TEXT_OPEN & "\n\n" & TEXT_OPEN).toModel(true), none((int, int, bool)))
  await settled()
  expectThat fired() == 1 and not DOCUMENT.getElementById("count-open").hidden.to(bool),
      "pause shows unfinished sentences"
  expectThat shown("#count-open-text") == "2 unfinished",
      "count of unfinished sentences counts each open paragraph; got `" &
      shown("#count-open-text") & "`"
  ended "Count of unfinished sentences counts each open paragraph"

  drawn(cstring(TEXT_TAG).toModel(true), none((int, int, bool)))
  await settled()
  let kept = current().words.len - 1
  expectThat pressed(cstring("#editor [data-w=\"" & $kept & "\"]")), "last word is there to press"
  for action in [Action.Names, Action.Bars, Action.Glosses, Action.Classes, Action.Colours,
      Action.Spelling]:
    editor.keyed(cstring(codeFirst(action)), "", true, false)
    expectThat chosenKey() == "w" & $kept, "key of switch keeps open card: " & $action
    editor.keyed(cstring(codeFirst(action)), "", true, false)
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  expectThat chosenKey() == "w" & $kept, "structure keeps open card"
  expectThat shownAll("#trail button")[0] == "sentence 2", "structure shows sentence of card"
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  editor.keyed("Escape", "Escape", false, false)
  expectThat pressed(cstring("#editor [data-w=\"" & $kept & "\"]")),
      "last word is there to press again"
  expectThat pressed("#palette-open"), "button opens menu of switches"
  for chip in queryAll("#menu label.chip:not(:has(#set-structure))"):
    chip.clickedMouse
    expectThat chosenKey() == "w" & $kept,
        "click on switch keeps open card: " & strip($chip.textContent.to(cstring))
    chip.clickedMouse
  DOCUMENT.getElementById("palette-input").keyed("Escape", "Escape", false, false)
  expectThat chosenKey() == "w" & $kept, "Escape that closes menu keeps open card"
  editor.keyed("Escape", "Escape", false, false)
  selected(current().words[kept].s, current().words[kept].s)
  await nextFrame()
  expectThat pressed("#palette-open"), "button opens menu for structure"
  let chip = DOCUMENT.getElementById("set-structure").closest("label")
  chip.clickedMouse
  await settled()
  expectThat shownAll("#trail button")[0] == "sentence 2",
      "click on structure shows sentence of cursor, which click took from text"
  chip.clickedMouse
  DOCUMENT.getElementById("palette-input").keyed("Escape", "Escape", false, false)
  ended "Key or click of each switch, and structure read anew, keep open card and cursor"

  clipboardFaked()
  drawn(cstring(TEXT_TAG).toModel(true), none((int, int, bool)))
  await settled()
  editor.focused
  editor.keyed("Slash", "/", false, false)
  let back = DOCUMENT.getElementById("palette-back")
  expectThat not back.hidden.to(bool) and focusedAction() == "#palette-input",
      "/ opens palette and puts cursor in its search"
  expectThat shownAll("#palette-list [role=option] > span:first-child") == [Caption.NewText,
      Caption.Explain, Caption.GoNext, Caption.CopyGloss, Caption.CopyNif, Caption.OnlyNew,
      Caption.ShowFrames].mapIt(CAPTIONS[it][Language.English]),
      "empty search lists each command that has no button in menu"
  let input = DOCUMENT.getElementById("palette-input")
  input.keyed("Enter", "Enter", false, false)
  expectThat not back.hidden.to(bool) and $current().text == TEXT_TAG,
      "Enter runs no command before writer chose one"
  input.searched("zarci")
  expectThat shownAll("#palette-list [role=option]:not(.word) .k").filterIt(it != "go to")[0..3] ==
      @[CAPTIONS[Caption.Meaning][Language.English], "on", "on", "off"],
      "labels say meaning or role, and each switch says whether it is on"
  while shown("#palette-list [aria-selected=\"true\"] span") !=
      CAPTIONS[Caption.ShowQuotes][Language.English] and
      attributed("#palette-list [role=option]:last-child", "aria-selected") != "true":
    input.keyed("ArrowDown", "ArrowDown", false, false)
  input.keyed("ArrowDown", "ArrowDown", false, false)
  expectThat attributed("#palette-list [aria-selected=\"true\"]", "id") ==
      attributed("#palette-input", "aria-activedescendant") and
      shown("#palette-list [aria-selected=\"true\"] span") ==
      CAPTIONS[Caption.ShowGlosses][Language.English], "arrow keys move choice down list"
  input.keyed("Enter", "Enter", false, false)
  expectThat back.hidden.to(bool), "Enter closes palette"
  expectThat DOCUMENT.getElementById("set-glosses").checked.to(bool), "Enter runs chosen row"
  discard DOCUMENT.getElementById("set-glosses").click()
  expectThat pressed("#palette-open"), "button opens palette"
  input.searched("zarci")
  let looked = wordAt("zarci")
  expectThat shown("#palette-list .word .title") == "zarci" and
      shown("#palette-list .grp") == CAPTIONS[Caption.WordGroup][Language.English],
      "search for word gives its row first"
  expectThat cramped("#palette", "240px") == 0, "short palette scrolls, and no row shrinks"
  expectThat shownAll("#palette-list [role=option] > span:first-child").anyIt(it ==
      "In this text: sentence 1, in fi lo zarci, as k3 of klama: the origin"),
      "row of word in text names sentence, phrase and place"
  let commands_after = shownAll("#palette-list [role=option] > span:first-child")
  expectThat shownAll("#palette-list .grp") == @[CAPTIONS[Caption.WordGroup][Language.English],
      CAPTIONS[Caption.Show][Language.English], CAPTIONS[Caption.Text][Language.English]] and
      [Caption.ShowMeaning, Caption.ShowBars, Caption.ShowQuotes, Caption.ShowGlosses,
      Caption.ShowClasses, Caption.ShowSentence, Caption.OnlyNew, Caption.Explain,
      Caption.GoNext, Caption.CopyGloss, Caption.CopyNif].allIt(
      CAPTIONS[it][Language.English] in commands_after),
      "whole word lists every command after its rows, as screen 4 and D2 b of #1254: " &
      $commands_after
  input.keyed("Enter", "Enter", false, false)
  expectThat chosenKey() == "w" & $looked, "Enter on word opens card of word in text"
  # pa valsi poi na zvati le se ciska cu ponse pa karda ne'i le mlana ji'a
  expectThat pressed("#palette-open"), "button opens palette for word that text lacks"
  input.searched("cadzu")
  input.keyed("Enter", "Enter", false, false)
  expectThat chosenKey() == "" and shown("#lesson .card .title") == "cadzu" and
      displayed(".side") == "flex", "Enter on word that text lacks opens its card in sidebar"
  editor.keyed("Escape", "Escape", false, false)
  expectThat shown("#lesson") == "" and displayed(".side") == "none",
      "Escape closes card of word that text lacks"
  expectThat pressed("#palette-open"), "button opens palette for letters in order"
  input.searched("klm")
  expectThat shown("#palette-list .word .title") == "klama",
      "letters of search in order find word, as Architect chose in #1245"
  input.searched("come")
  expectThat shown("#palette-list .word .title") == "klama", "English gloss finds its word"
  input.searched("a")
  expectThat queryAll("#palette-list .word").len == WORDS_FOUND_MOST and
      shown("#palette-list .word .title") == "a",
      "search that many words match lists word that is whole search first, and no more than bound"
  input.searched("glsundr")
  expectThat shown("#palette-list [role=option] > span:first-child") ==
      CAPTIONS[Caption.ShowGlosses][Language.English] and
      shown("#palette-list .grp") == CAPTIONS[Caption.Show][Language.English],
      "letters in order of command name find command before words"
  input.keyed("Escape", "Escape", false, false)
  expectThat pressed("#palette-open"), "button opens palette again"
  input.searched("explain")
  expectThat shownAll("#palette-list .grp") == @[CAPTIONS[Caption.Text][Language.English],
      CAPTIONS[Caption.WordGroup][Language.English]],
      "command whose name holds search comes before word whose gloss holds it"
  input.keyed("Enter", "Enter", false, false)
  expectThat chosenKey().startsWith("b"), "explain opens card of sentence that holds word"
  expectThat pressed("#palette-open"), "button opens palette for copy"
  input.searched("interlinear")
  input.keyed("Enter", "Enter", false, false)
  await copyAnswered()
  expectThat ($clipboardHeld()).splitLines.len == 5 and "djica" in ($clipboardHeld()).splitLines[0],
      "interlinear gloss gives two lines for each sentence"
  clipboardFaked()
  expectThat pressed("#palette-open"), "button opens palette for NIF"
  input.searched("NIF")
  input.keyed("Enter", "Enter", false, false)
  await copyAnswered()
  expectThat $clipboardHeld() == nifRead($current().text), "copy as NIF reads NIF and copies it"

  # le notci cu cusku le danfu be le samtci to `V.14` toi
  for kind in ["refuses", "refuses plain", "refuses old", "plain", "old", "old throws"]:
    let
      is_refused = "refuses" in kind
      caption = if is_refused: Caption.Uncopied else: Caption.Copied
    for query in ["interlinear", "NIF"]:
      clipboardFaked(cstring(kind))
      expectThat pressed("#palette-open"), "button opens palette for copy that browser judges"
      input.searched(cstring(query))
      input.keyed("Enter", "Enter", false, false)
      await copyAnswered()
      expectThat shown("#notice") == CAPTIONS[caption][Language.English] and
          ($clipboardHeld()).len == 0 == is_refused, "page says what browser did with copy of `" &
          query & "`; got `" & shown("#notice") & "` with `" & $($clipboardHeld()).len &
          "` characters held, in browser that is `" & kind & "`"
  expectThat colored("#notice") == colored("#editor"), "notice takes colour of text, and not of " &
      "success, since one notice says that copy failed; got `" & $colored("#notice") & "`"
  clipboardFaked()

  # le nu jarco ro glico valsi cu xruti le pu tcini be vo'a to `V.14` toi
  #   .i le prenu poi cenba le nu jarco cu jitro le jalge
  let glosses = DOCUMENT.getElementById("set-glosses")
  proc onlyNewPressed() =
    ## cuxna le nu jarco le glico valsi be lo cnino valsi po'o
    expectThat pressed("#palette-open"), "button opens palette for glosses of new words"
    input.searched("not opened")
    input.keyed("Enter", "Enter", false, false)
  template isGlossed(): bool = glosses.checked.to(bool)
  let was_glossed_first = isGlossed()
  for was_glossed in [true, false]:
    if isGlossed() != was_glossed: discard glosses.click()
    onlyNewPressed()
    expectThat isGlossed(), "option for new words shows glosses"
    onlyNewPressed()
    expectThat isGlossed() == was_glossed, "option for new words gives glosses back as they " &
        "were; got `" & $isGlossed() & "` for `" & $was_glossed & "`"
  onlyNewPressed()
  for _ in 0..<2: discard glosses.click()
  onlyNewPressed()
  expectThat isGlossed(), "option for new words leaves glosses that person turned on"
  if isGlossed() != was_glossed_first: discard glosses.click()
  expectThat pressed("#palette-open"), "button opens palette to close"
  input.keyed("Escape", "Escape", false, false)
  expectThat back.hidden.to(bool) and focusedAction() == "#editor", "Escape closes palette"
  # le karda be pa valsi poi na zvati le se ciska cu ganlo ca ro cnino pixra
  for way in ["letter", "language"]:
    expectThat pressed("#palette-open"), "button opens palette for word that text lacks"
    input.searched("cadzu")
    expectThat languageHeld(".word .title") == "jbo", "row of word names Lojban on English page"
    input.keyed("Enter", "Enter", false, false)
    await settled()
    expectThat displayed(".side") == "flex", "card of word that text lacks opens before " & way
    if way == "letter": editor.inputted("insertText", " ")
    else: editor.keyed(cstring(codeFirst(Action.Speech)), "", true, false)
    await settled()
    expectThat shown("#lesson") == "" and shown("#card-said") == "" and
        displayed(".side") == "none", "new " & way & " closes card of word that text lacks"
  editor.keyed(cstring(codeFirst(Action.Speech)), "", true, false)
  # le liste cu cuxna le stuzi be le se ciska ji'a
  for is_behind in ["true", "false"]:
    expectThat pressed("#palette-open"), "button opens palette for setting of lines"
    input.searched("text beside")
    input.keyed("Enter", "Enter", false, false)
    expectThat attributed("[data-value=\"behind\"]", "aria-pressed") == is_behind,
        "command of menu switches form of text to `" & is_behind & "`"
  ended "Palette opens with /, finds words and switches, and copies text"

  # le bangu cu cenba ca lo nu pa linji cu se cuxna
  #   .i le linji cu stali le ka se cuxna
  #   .i ku'i le cmene be ri cu cenba
  for (query, caption) in [("zarci", Caption.ShowGlosses), ("", Caption.CopyGloss)]:
    expectThat pressed("#palette-open"), "button opens palette for language"
    input.searched(cstring(query))
    for row in queryAll("#palette-list [role=option]"):
      if $row.firstElementChild.textContent.to(cstring) == CAPTIONS[caption][Language.English]:
        row.hovered
        break
    let name = rowHeld()
    for language in [Language.Lojban, Language.English]:
      discard pressed(cstring("[data-value=\"" & $language & "\"]"))
      expectThat name.len > 0 and rowHeld() == name and
          shown("#palette-list [aria-selected=\"true\"] span") == CAPTIONS[caption][language] and
          attributed("#palette-list [aria-selected=\"true\"]", "id") ==
          attributed("#palette-input", "aria-activedescendant"), "chosen row of menu for `" &
          query & "` stays as page turns to " & $language & "; got `" &
          shown("#palette-list [aria-selected=\"true\"] span") & "`"
    input.keyed("Escape", "Escape", false, false)
  # pa notci cu cusku no da ta'i le pu bangu
  expectThat pressed("#palette-open"), "button opens palette for note"
  input.searched("interlinear")
  input.keyed("Enter", "Enter", false, false)
  await copyAnswered()
  expectThat shown("#notice") == CAPTIONS[Caption.Copied][Language.English],
      "copy says so; got `" & shown("#notice") & "`"
  editor.keyed(cstring(codeFirst(Action.Speech)), "", true, false)
  expectThat shown("#notice") == "", "switch of language empties note of old one; got `" &
      shown("#notice") & "`"
  editor.keyed(cstring(codeFirst(Action.Speech)), "", true, false)
  ended "Switch of language keeps chosen row of menu, and empties note of old one"

  # ro karda cu cusku le bangu be ro pagbu be vo'a ne'i ro bangu be le papri
  drawn(cstring(TEXT_SIGNED).toModel(true), none((int, int, bool)))
  await settled()
  let signed = wordAt("1")
  expectThat signed >= 0, "text holds sign of two words"
  discard DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $signed & "\"]")).click()
  expectThat languageHeld("#lesson .key.meaning > span:first-child") == "jbo",
      "card of sign names Lojban of each word that sign spells, on English page"
  editor.keyed(cstring(codeFirst(Action.Wider)), "", true, false)
  expectThat queryAll("#lesson li .en > span").len > 0 and queryAll("#lesson li .en > span").allIt(
      $it.closest("[lang]").getAttribute("lang").to(cstring) ==
      (if it.nextSibling.isNull: "en" else: "jbo")),
      "row of sign in card of bar names Lojban of word and English of gloss"
  editor.keyed("Escape", "Escape", false, false)
  discard pressed("[data-value=\"jbo\"]")
  drawn(cstring(TEXT_PROBLEM).toModel(true), none((int, int, bool)))
  await settled()
  discard pressed("#count-problems")
  discard pressed("#count-problems")
  expectThat languageHeld("#lesson .problem .meaning span") == "en",
      "gloss in card of problem keeps its language on Lojban page"
  expectThat pressed("#palette-open"), "button opens palette for word that text lacks, in Lojban"
  input.searched("cadzu")
  input.keyed("Enter", "Enter", false, false)
  expectThat shown("#lesson .title") == "cadzu" and languageHeld("#lesson .key.meaning") == "en",
      "gloss in card of word that text lacks keeps its language on Lojban page"
  drawn(cstring("").toModel(true), none((int, int, bool)))
  await settled()
  for language in [Language.Lojban, Language.English]:
    discard pressed(cstring("[data-value=\"" & $language & "\"]"))
    expectThat displayed(".blank") == "block" and languageHeld(".blank") == $language and
        shown(".blank") == CAPTIONS[Caption.Blank][language] and
        languageHeld("#editor") == "jbo" and shown("#editor").strip.len == 0,
        "hint of empty box stands beside it in " & $language
  expectThat isBlankInEditor(), "hint stands at first line of box, and press on it reaches box"
  drawn(cstring(TEXT_TAG).toModel(true), none((int, int, bool)))
  await settled()
  ended "Each card names language of each part, and hint of empty box stands outside its Lojban"

  drawn(cstring(TEXT_TAG).toModel(true), none((int, int, bool)))
  await settled()
  let
    over = DOCUMENT.querySelector(cstring("#editor [data-w=\"" & $wordAt("zarci") & "\"]"))
    held = $editor.innerHTML.to(cstring)
  over.touched
  expectThat $editor.innerHTML.to(cstring) == held, "touch over word changes no text"
  over.hovered
  expectThat $editor.innerHTML.to(cstring) != held, "mouse over word marks it"
  expectThat pressed("#palette-open"), "button opens palette for touch"
  input.searched("zarci")
  let
    row = queryAll("#palette-list [role=option]")[2]
    was = attributed("#palette-list [aria-selected=\"true\"]", "id")
  row.touched
  expectThat attributed("#palette-list [aria-selected=\"true\"]", "id") == was,
      "touch over row moves no choice"
  row.hovered
  expectThat attributed("#palette-list [aria-selected=\"true\"]", "id") == $row.id.to(cstring),
      "mouse over row moves choice to it"
  input.keyed("Escape", "Escape", false, false)
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  let
    box = DOCUMENT.querySelector("#view-boxes .n .n")
    marked = $editor.innerHTML.to(cstring)
  box.touched
  expectThat $editor.innerHTML.to(cstring) == marked, "touch over box marks no word"
  box.hovered
  expectThat $editor.innerHTML.to(cstring) != marked, "mouse over box marks its words"
  editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  ended "Touch over word, row or box changes nothing, so tap acts, and mouse over each marks it"

  # le klani be lo nu fukpi ca pa nu pixra cu zenba ta'i le ni clani be le selci'a
  #   .i ro pagbu cu se pixra ki'u lo nu pa nu pixra cu pixra lo pagbu poi jibni le se viska po'o
  discard DOCUMENT.querySelector("[data-value=\"meaning\"]").click()
  let
    text_single = paragraphsLong()[0..1].join(" ")
    model_single = cstring(text_single).toModel(true)
    model_double = cstring(text_single & " " & text_single).toModel(true)
  copiesWatched()
  drawn(model_single, none((int, int, bool)))
  loadedAll()
  let copies_single = copiesCounted()
  copiesWatched()
  drawn(model_double, none((int, int, bool)))
  loadedAll()
  let copies_double = copiesCounted()
  expectThat copies_single > 0, "counter sees copies of one draw: " & $copies_single
  expectThat float(copies_double) <= COPIES_GROWTH_MOST * float(copies_single),
      "draw of text twice as long copies at most " & $COPIES_GROWTH_MOST & " times as much: " &
      $copies_single & " and " & $copies_double
  await settled()
  ended "Draw of text twice as long copies at most 2.5 times as much, so no draw grows as square"

  # pa nu ciska cu galfi pa ju'agri po'o to `#1489D10 b` toi
  #   .i se ki'u bo le klani be lo nu fukpi cu mintu va'o ro ni clani be le selci'a
  #   .i ro pagbu poi se viska cu mintu ne'i ro re selci'a
  #   .i le gunka cu fukpi ne'i vo'a gi'e na se kancu
  #   .i ji'a pa se spuda poi klama ba so'o pixra cu rinka no drata nu fukpi
  #   .i ki'u bo pa nu ciska poi denpa le se spuda cu tcidu le stuzi be no pagbu
  #   .i ku'i pa linji fanmo cu cenba le ni clani be le se ciska gi'e rinka pa nu tcidu ri
  #       to `place_drawn` toi
  #   .i le pamoi .e le remoi cu denpa lo mintu klani be lo pixra
  #   .i ki'u bo pa se spuda poi klama ba le bavla'i pixra cu rinka pa za'e nu karbi le se viska
  if is_refused:
    report "  [SKIPPED] Each edit copies as many values in text 4 times as long, so work of edit " &
        "is work of its paragraph: page without worker reads on its own thread, and its read " &
        "cuts whole text"
  else:
    var values: array[3, seq[int]]
    for k, (count, frames) in [(COUNT_PARAGRAPHS_FAR, FRAMES_LATE),
        (4 * COUNT_PARAGRAPHS_FAR, FRAMES_LATE), (COUNT_PARAGRAPHS_FAR, 0)]:
      answersLate(frames)
      let at = "mi klama".len
      drawn(cstring(textParts("mi klama le zarci", count)).toModel(true), none((int, int, bool)))
      scrolledTo(0)
      await settled()
      await loadsStilled()
      editor.focused
      selected(at, at)
      await nextFrame()
      for (kind, text) in [("insertText", " "), ("deleteContentBackward", ""), ("insertText", "a"),
          ("insertText", " "), ("insertParagraph", "\n"), ("historyUndo", "")]:
        valuesWatched()
        editor.inputted(cstring(kind), cstring(text))
        await settled()
        await loadsStilled()
        values[k].add valuesCounted()
    answersLate(0)
    expectThat values[0].allIt(it > 0) and values[0] == values[1], "each edit copies as many " &
        "values in text of `" & $(4 * COUNT_PARAGRAPHS_FAR) & "` paragraphs as in text of `" &
        $COUNT_PARAGRAPHS_FAR & "`; got `" & $values[1] & "` and `" & $values[0] & "`"
    expectThat (0..<EDITS_LEVEL).allIt(values[0][it] - values[2][it] in 0..COPIES_PLACE_MOST),
        "edit that keeps height of text looks for no sentence where answer comes `" & $FRAMES_LATE &
        "` frames later; got `" & $values[0] & "` and `" & $values[2] & "` copies"
    ended "Each edit copies as many values in text 4 times as long, so work of edit is work of " &
        "its paragraph"

  # le klani be lo nu cipra pa stuna'u ca pa nu pixra cu zenba ta'i le ni clani be le selci'a
  #   .i se ki'u bo no nu sisku pe le selci'a be lo linji cu tcidu ro linji ca ro linji
  #   .i ro pagbu cu se pixra ki'u lo nu pa nu pixra cu pixra lo pagbu poi jibni le se viska po'o
  let
    text_half = paragraphsLong().join(" ")
    model_half = cstring(text_half).toModel(true)
    model_whole = cstring(text_half & " " & text_half).toModel(true)
  indexesWatched()
  drawn(model_half, none((int, int, bool)))
  loadedAll()
  let indexes_half = indexesCounted()
  indexesWatched()
  drawn(model_whole, none((int, int, bool)))
  loadedAll()
  let indexes_whole = indexesCounted()
  expectThat indexes_half > 0, "counter sees index checks of one draw: " & $indexes_half
  expectThat float(indexes_whole) <= INDEXES_GROWTH_MOST * float(indexes_half),
      "draw of text twice as long checks at most " & $INDEXES_GROWTH_MOST &
      " times as many indexes: " & $indexes_half & " and " & $indexes_whole
  await settled()
  ended "Draw of twice the text checks at most 2.5 times the indexes, so no label scan is square"

  # pa nu pixra pa pagbu ca pa nu muvdu cu cipra lo stuna'u ta'i le se viska po'o to `#1489` toi
  #   .i se ki'u bo le temci be pa nu muvdu cu na zenba le ni clani be le selci'a
  #   .i le re selci'a cu ponse pa frica fanmo po'o
  #   .i se ki'u bo pa nu muvdu cu pixra lo pagbu poi mintu ne'i le re selci'a
  #   .i le papri cu muvdu le gapru pu ro nu pixra
  #   .i ki'u bo pa nu pixra cu pixra no pagbu poi jibni le stuzi be le pu nu muvdu
  var loads_by_size, indexes_by_size: array[2, int]
  for k, copies in [2, 2 * LOADS_COPIES]:
    scrolledTo(0)
    drawn(cstring(newSeqWith(copies, text_half).join(" ")).toModel(true),
        none((int, int, bool)))
    await settled()
    await loadsStilled()
    let on_before = unitsOn()
    indexesWatched()
    scrolledTo(heightShown() * float(LOADS_SCREENS))
    await loadsStilled()
    indexes_by_size[k] = indexesCounted()
    loads_by_size[k] = unitsOn() - on_before
  expectThat loads_by_size[0] > 0 and loads_by_size[0] == loads_by_size[1], "scroll of " &
      $LOADS_SCREENS & " screens loads same units in text and in text " & $LOADS_COPIES &
      " times as long; got `" & $loads_by_size[0] & "` and `" & $loads_by_size[1] & "` units"
  expectThat float(indexes_by_size[1]) <= LOADS_INDEXES_GROWTH_MOST * float(indexes_by_size[0]),
      "load of units in text " & $LOADS_COPIES & " times as long checks at most " &
      $LOADS_INDEXES_GROWTH_MOST & " times as many indexes; got `" & $indexes_by_size[0] &
      "` and `" & $indexes_by_size[1] & "`"
  scrolledTo(0)
  ended "Scroll of 3 screens loads units with as many index checks in text 4 times as long"

  # pa nu tcidu cu fukpi le selci'a no roi ro lerfu to `VII.3` toi
  #   .i se ki'u bo le temci be pa nu tcidu cu zenba ta'i le ni clani be le selci'a po'o
  let
    text_sliced = "mi klama le zarci\n\n".repeat(COUNT_PARAGRAPHS_SLICED)
    middle = text_sliced.len div 2
    text_edited = cstring(text_sliced[0..<middle] & "a" & text_sliced[middle..^1])
  slicesWatched(middle)
  discard text_edited.toModel(true)
  let slices = slicesCounted()
  expectThat slices <= SLICES_WHOLE_MOST, "read of text copies half of text or more at most " &
      $SLICES_WHOLE_MOST & " times; got `" & $slices & "`"
  ended "Read of text copies whole text a fixed count of times, and never once for each letter"

  # no fancu cu fukpi le se tcidu pe pa pixra gi'a punji pa fukpi be ri pa fancu
  #   .i ji'a no fancu cu fukpi le se tcidu poi denpa lo nu se pixra
  #   .i se ki'u bo pa karda .a pa pagbu .a le tricu cu pilno lo ni barda be vo'a po'o
  expectThat script.copiesAll > 0, "script holds copies: " & $script.copiesAll
  expectThat script.copiesOfModel == 0,
      "no routine copies whole model out of view, out of global option or into closure: " &
      $script.copiesOfModel
  ended "No routine copies whole model out of view, out of global option or into closure, " &
      "so hover costs its own card"

  # pa nu jarco pa karda cu fukpi no valsi be ro drata ju'agri to `#1304` toi
  #   .i pa nu fukpi ca ro ju'agri cu zenba le klani `3 * COUNT_PARAGRAPHS_FAR`
  #   .i se ki'u bo pa nu zenba poi zmadu `COUNT_PARAGRAPHS_FAR` cu sinxa pa nu fukpi ca ro ju'agri
  #   .i pa cmalu nu cenba cu se rinka lo gunka be pa pixra
  #   .i le cipra cu zukte lo nu le pevycpu cu klama pa valsi .e lo nu ro batke pe le karda cu danre
  var values_card: array[2, seq[int]]
  for k, count in [COUNT_PARAGRAPHS_FAR, 4 * COUNT_PARAGRAPHS_FAR]:
    drawn(cstring(textParts("mi klama le zarci", count)).toModel(true), none((int, int, bool)))
    scrolledTo(0)
    await settled()
    await loadsStilled()
    editor.focused
    selected(0, 0)
    await nextFrame()
    valuesWatched()
    queryAll("#editor .w")[0].hovered
    await nextFrame()
    values_card[k].add valuesCounted()
    for key in ["ArrowUp", "ArrowUp", "ArrowRight", "ArrowDown", "Escape"]:
      valuesWatched()
      editor.keyed(cstring(key), cstring(key), key != "Escape", false)
      await nextFrame()
      values_card[k].add valuesCounted()
  expectThat values_card[0].allIt(it > 0) and toSeq(0..values_card[0].high).allIt(
      values_card[1][it] - values_card[0][it] < COUNT_PARAGRAPHS_FAR), "hover and each key of " &
      "card copy no value for each paragraph; got `" & $values_card[1] & "` copies in text of `" &
      $(4 * COUNT_PARAGRAPHS_FAR) & "` paragraphs, and `" & $values_card[0] & "` in text of `" &
      $COUNT_PARAGRAPHS_FAR & "`"

  # no fancu cu fukpi le liste pe `Lookups` to `#1304` toi
  #   .i se ki'u bo pa nu sisku cu pilno lo ni barda be le se sisku po'o
  expectThat script.copiesOfLookups == 0, "no routine copies index of lookups: " &
      $script.copiesOfLookups
  ended "Hover and keys of card copy no value for each paragraph of text, and palette copies no " &
      "index of lookups, as #1304 asks"

  # le pixra cu ciska le selci'a be ro tricu pe ro pagbu poi jibni le se viska po'o
  #   .i pa pagbu cu ciska le selci'a be ro tricu pe vo'a ca lo nu ri se pixra
  drawn(model_whole, none((int, int, bool)))
  await settled()
  let (rooted, roots) = rootsLabeled()
  expectThat rooted > 0 and rooted < roots,
      "draw of long text labels sentences near view alone: " & $rooted & " of " & $roots
  loadedAll()
  expectThat rootsLabeled() == (roots, roots),
      "load of every unit labels every sentence: " & $rootsLabeled()
  await settled()
  ended "Draw labels sentences near view alone, and each unit labels its own as it loads"

  # le pagbu poi darno le se viska cu vasru le selci'a po'o gi'e se pixra ca lo nu ri jibni
  let text_long = textLong()
  drawn(cstring(text_long).toModel(true), none((int, int, bool)))
  await settled()
  await loadsSettled()
  let (units_all, units_off) = (queryAll("#editor .unit").len, queryAll("#editor .unit.off").len)
  expectThat units_off > 0 and units_off < units_all,
      "long text draws units near view only: " & $units_off & " of " & $units_all & " off"
  let
    units_amiss = $unitsAmiss("#editor .unit", SCREENS_LOADED, SCREENS_KEPT)
    units_lost = $placeheldAmiss("#editor .unit.off [data-s]", cstring(text_long))
  expectThat units_amiss == "", "each unit near view is drawn, and each far one is not: " &
      units_amiss
  expectThat units_lost == "", "each unit far from view keeps its text: " & units_lost
  expectThat queryAll("#editor .unit.off [data-b]").len == 0, "no unit far from view holds bars"
  scrolledTo(heightPage())
  let unit_last = cstring("#editor .chunk:last-child .unit:last-child")
  for k in 0..<WAIT_MOST:
    if isUnitDrawn(unit_last) and not isUnitDrawn("#editor .unit"): break
    await nextFrame()
  await loadsSettled()
  expectThat isUnitDrawn(unit_last) and not isUnitDrawn("#editor .unit"),
      "scroll to end draws last unit and lets first one go"
  let units_amiss_end = $unitsAmiss("#editor .unit", SCREENS_LOADED, SCREENS_KEPT)
  expectThat units_amiss_end == "", "after scroll, each unit near view is drawn: " & units_amiss_end
  scrolledTo(0)
  ended "Text far from view keeps its words but no bars, and its bars come as view nears it"

  # pa nu pixra ba lo nu ciska cu pixra ro pagbu poi cenba po'o
  #   .i ro drata pagbu cu stali le dacti be vo'a
  #   .i ro pagbu poi se pixra cu mintu le pixra be le mintu se tcidu ta'i pa nu pixra ro da
  await loadsSettled()
  editor.focused
  let
    word_typed = DOCUMENT.querySelector("#editor .unit .w[data-w]")
    at_typed = word_typed.opening +
        ($word_typed.textContent.to(cstring)).len
    (unit_typed, unit_kept) = (unitNth(0), unitNth(1))
    tokens_typed = tokenElements()
  expectThat not unit_kept.classList.contains(cstring("off")).to(bool), "unit after key is drawn"
  selected(at_typed, at_typed)
  editor.inputted("insertText", "y")
  drawnPending()
  expectThat unitNth(1) == unit_kept, "draw keeps element of unit whose text stays"
  expectThat unitNth(0) == unit_typed and tokensNew(tokens_typed) in 1..TOKENS_SPACE,
      "draw keeps element of unit of key, and builds only words that changed; got `" &
      $tokensNew(tokens_typed) & "` new words"
  let caret_typed = selectionOffsets()
  expectThat caret_typed.isSome and caret_typed.get[0] == at_typed + 1,
      "draw keeps caret after letter: " & $caret_typed
  let drawn_partly = unitsDrawn()
  drawn(current(), none((int, int, bool)))
  let drawn_whole = unitsDrawn()
  expectThat unitsShared(drawn_partly, drawn_whole) > 1, "both draws draw units near view"
  expectThat $unitsDiffering(drawn_partly, drawn_whole) == "",
      "each unit reads as a whole draw of same text: " & $unitsDiffering(drawn_partly, drawn_whole)
  await settled()
  ended "Draw of key draws again units whose text changed alone, and each unit reads as whole draw"

  # pa lerfu pe pa valsi poi ca'o se ciska cu cenba le selci'a be ri po'o to `#1489D7` toi
  #   .i le papri cu cenba no pagbu gi'e cenba no klesi be pa valsi
  #   .i se ki'u bo le valsi poi ca'o se ciska cu ponse no sinxa be pa nu sisti
  #   .i pa kunti lerfu cu mulno le valsi gi'e pixra ri ta'i le se tcidu poi le gunka pu tcidu
  #   .i ki'u bo le gunka pu tcidu le selci'a poi pa kunti lerfu cu zvati le korbi ke'a
  #   .i `TEXT_RELATIVE` cu ponse pa ju'agri poi vasru so'i jufra
  #   .i ro pagbu pe ri poi se viska cu stali lo pixra be vo'a ca ro pixra
  #   .i ro lerfu be lo cmene poi se viska cu gusni ca ro pixra ba le kunti lerfu
  block:
    drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
    await settled()
    await loadsStilled()
    editor.focused
    let at_end = unitsCounted(current().text)
    selected(at_end, at_end)
    editor.inputted("insertText", " .i ")
    await settled()
    await loadsStilled()
    let (units_typed, classes_typed) = (unitElements(), wordClasses())
    var (frames_changed, frames_off) = (0, 0)
    for letter in WORD_TYPED:
      editor.inputted("insertText", cstring($letter))
      for k in 0..<WAIT_MOST:
        if unitElements() != units_typed or wordClasses() != classes_typed: inc frames_changed
        if unitsOffShown() > 0: inc frames_off
        if k >= FRAMES_STILL and not isWaiting(): break
        await nextFrame()
    expectThat frames_changed == 0, "letters of word change no unit and no class of word, so " &
        "word takes no mark of stop while typed; got `" & $frames_changed & "` frames with change"
    let reads = readsAsked()
    editor.inputted("insertText", " ")
    var (frames_drawn, frames_dim) = (-1, 0)
    for k in 0..<WAIT_MOST:
      if unitsOffShown() > 0: inc frames_off
      if lettersDimShown() > 0: inc frames_dim
      if frames_drawn < 0 and isWordDrawnAt(WORD_TYPED, at_end + 4): frames_drawn = k
      if frames_drawn >= 0 and k >= frames_drawn + FRAMES_STILL and not isWaiting() and
          not isUnread(): break
      await nextFrame()
    expectThat frames_drawn >= 0 and frames_drawn <= FRAMES_SPACE, "space draws word `" &
        WORD_TYPED & "` within `" & $FRAMES_SPACE & "` frames; got `" & $frames_drawn & "`"
    expectThat readsAsked() == reads, "space draws from read made ahead, with no read of its " &
        "own; got `" & $(readsAsked() - reads) & "` reads"
    expectThat frames_off == 0, "no unit in view shows its text alone while word is typed and " &
        "drawn; got `" & $frames_off & "` frames with such unit"
    expectThat frames_dim == 0, "each label letter in view shows lit in each frame after space, " &
        "so drawing that replaces old one shows no blink; got `" & $frames_dim & "` frames with " &
        "unlit letter"
  await settled()
  ended "Letters of word change only its text, and space draws word from read made ahead"

  # pa kunti lerfu cu cenba no valsi ca le gunka be vo'a to `UNITS_SPACE` .e `#1489` toi
  #   .i ca le pamoi pixra le kunti lerfu po'o cu se viska
  #   .i ba bo le papri cu punji le se tcidu le pixra gi'e zbasu lo valsi poi cenba
  #       ca le remoi pixra to `aheadLater` .e `patched` toi
  #   .i ro drata valsi .e ro pagbu cu jgari le dacti be vo'a
  #   .i le cipra cu ciska pa valsi ba le valsi pe le cipra poi lidne
  if is_refused:
    report "  [SKIPPED] Space draws no word in its own task and none in next frame, builds only " &
        "words that changed in frame after, and each unit keeps its element: page without " &
        "worker draws whole read at once"
  else:
    block:
      await loadsStilled()
      let units_ahead = unitElements()
      for letter in WORD_TYPED: editor.inputted("insertText", cstring($letter))
      for k in 0..<WAIT_MOST:
        if k >= FRAMES_STILL and not isWaiting(): break
        await nextFrame()
      let tokens_ahead = tokenElements()
      madeWatched()
      editor.inputted("insertText", " ")
      let (units_space, tokens_space) = (unitsNew(units_ahead), tokensNew(tokens_ahead))
      expectThat units_space <= UNITS_SPACE and tokens_space == 0, "space draws at most `" &
          $UNITS_SPACE & "` units and no word in its own task; got `" & $units_space &
          "` units and `" & $tokens_space & "` words"
      madeStaged(1)
      await nextFrame()
      let tokens_first = tokensNew(tokens_ahead)
      expectThat tokens_first == 0, "frame after space shows space alone, and draws no word; " &
          "got `" & $tokens_first & "` words"
      madeStaged(2)
      await nextFrame()
      let tokens = tokenElements().filterIt(it notin tokens_ahead)
      expectThat tokens.len in 1..TOKENS_SPACE and tokens.allIt(it.madeStage == 2), "frame " &
          "after that builds only words that changed, at most `" & $TOKENS_SPACE & "`; got `" &
          $tokens.len & "` words, built in frames `" & $tokens.mapIt(it.madeStage) & "`"
      expectThat unitElements() == units_ahead, "each unit keeps its element, unit of word " &
          "among them"
    await settled()
    ended "Space draws no word in its own task and none in next frame, builds only words that " &
        "changed in frame after, and each unit keeps its element"

  # so'i lerfu poi klama ca pa gunka cu se pixra ba lo nu le prenu cu sisti to `#1489D7` toi
  #   .i pa samtci poi ciska pa jufra sepi'o pa valsi cu ka'e benji ro lerfu secau lo temci
  #   .i ro valsi pu le romoi cu mulno gi'e ku'i ponse no linji pu lo nu le prenu cu sisti
  #   .i pa valsi poi ca'o se ciska po'o cu denpa no nu sisti
  block:
    drawn(cstring("").toModel(true), none((int, int, bool)))
    editor.focused
    selected(0, 0)
    await settled()
    for letter in TEXT_BURST: editor.inputted("insertText", cstring($letter))
    await settled()
    discard fired(PAUSE_OPEN)
    await settled()
    await loadsStilled()
    expectThat $current().text == TEXT_BURST and
        wordsDrawn().len == TEXT_BURST.splitWhitespace.len and current().bars.len > 0 and
        queryAll("#editor .cell i[data-b]").len >= current().bars.len, "pause after burst of " &
        "letters draws each word and each bar; got `" & $wordsDrawn().len & "` words and `" &
        $queryAll("#editor .cell i[data-b]").len & "` pieces of `" & $current().bars.len & "` bars"
    editor.inputted("insertText", " ")
    await settled()
    await loadsStilled()
    let units_still = unitElements()
    for letter in "gi'e": editor.inputted("insertText", cstring($letter))
    await settled()
    discard fired(PAUSE_OPEN)
    await settled()
    expectThat unitElements() == units_still and
        wordsDrawn().len == TEXT_BURST.splitWhitespace.len, "pause inside one word draws " &
        "nothing; got `" & $wordsDrawn().len & "` words"
  ended "Burst of letters draws once writer stops, and pause inside one word draws nothing"

  # pa jufra poi pa linji fanmo cu lidne ke'a cu ponse pa pagbu be vo'a to `D1 c` pe `#1055` toi
  #   .i le linji fanmo cu zbasu no kunti linji
  #   .i pa linji fanmo poi zvati le midju be pa jufra cu fendi no da
  block:
    for (text_plain, count) in TEXTS_BROKEN:
      var tops: seq[float]  # le ni gapru be le romoi pagbu
      for opening in BREAKS_SENTENCE:
        let text = text_plain.replace(" .i", opening)
        drawn(cstring(text).toModel(true), none((int, int, bool)))
        await settled()
        await loadsStilled()
        let units = unitElements()
        expectThat units.len == count and hostsAmiss(cstring(text)) == 0, "text draws one part " &
            "for each sentence, lu and li'u; got `" & $units.len & "` parts of `" & $count &
            "` for `" & text.escape & "`"
        tops.add units[^1].getBoundingClientRect().top.to(float)
      expectThat tops.allIt(abs(it - tops[0]) < 0.5), "line break before sentence adds no empty " &
          "line; got tops `" & $tops & "` for `" & text_plain & "`"
    drawn(cstring("mi klama\nlo zarci").toModel(true), none((int, int, bool)))
    await settled()
    expectThat unitElements().len == 1, "line break inside sentence divides nothing"
  ended "Each sentence draws apart, whether space or line break stands before it"

  # le linji be pa se sitna cu ponse pa pagbu ne'i ro jufra be ri to `#1186` toi
  #   .i re pagbu cu mintu le ni ganra gi'e zmadu ro drata
  #   .i le cmene cu zvati le pamoi be le re pagbu
  #   .i ro lerfu poi se ciska cu ka'e galfi le porsi be lo nu pixra le jufra
  block:
    drawn(cstring(TEXT_TIED).toModel(true), none((int, int, bool)))
    editor.focused
    await settled()
    await loadsStilled()
    var bar_quoted = -1
    for k, bar in current().bars:
      if bar_quoted < 0 and $current().words[bar.first].text == "lu": bar_quoted = k
    expectThat unitsNaming(bar_quoted) == @[1], "whole draw names quotation on first of its " &
        "widest lines; got units `" & $unitsNaming(bar_quoted) & "`"
    drawn(cstring(TEXT_TIED[0..<LENGTH_TIED]).toModel(true), none((int, int, bool)))
    selected(LENGTH_TIED, LENGTH_TIED)
    await settled()
    await loadsStilled()
    for letter in TEXT_TIED[LENGTH_TIED..^1] & " ":
      editor.inputted("insertText", cstring($letter))
      await settled()
    await loadsStilled()
    expectThat $current().text == TEXT_TIED & " " and unitsNaming(bar_quoted) == @[1],
        "typed text names quotation on first of its widest lines; got units `" &
        $unitsNaming(bar_quoted) & "` for `" & $current().text & "`"
  ended "Name of quotation stands on first of two equal lines, in typed text as in text drawn whole"

  # le pixra ba ro nu cenba cu mintu pa mulno pixra be le mintu selci'a to `patched` .e `#1489` toi
  #   .i le papri cu cenba lo valsi poi cenba po'o ne'i le pu dacti be le pagbu
  #   .i le mulno pixra cu zbasu ro dacti gi'e pilno no pu pixra
  #   .i le cipra cu cunso cuxna pa stuzi .e pa valsi .a pa nu vimcu
  #   .i ji'a le cipra cu vimcu pa kunti lerfu gi'e za'u re'u ciska le kunti lerfu
  #   .i ki'u bo ti pu cu punji le kunti lerfu ne'i le dacti be le valsi
  block:
    drawn(cstring(TEXT_TALE).toModel(true), none((int, int, bool)))
    scrolledTo(0)
    await settled()
    await loadsStilled()
    editor.focused
    var
      random_edits = initRand(SEED_EDITS)
      (compared, kept) = (0, 0)
      amiss: seq[string]
    for n in 0..<EDITS_SAME:
      let
        text = $current().text
        spaces = toSeq(0..<min(text.len, LENGTH_SAME)).filterIt(text[it] == ' ')
        at = spaces[random_edits.rand(spaces.high)] + random_edits.rand(1)
        word = WORDS_SAME[random_edits.rand(WORDS_SAME.high)]
        is_removed = random_edits.rand(3) == 0
      selected(at, at)
      await nextFrame()
      let unit_ahead = unitCaret()
      if is_removed:
        for k in 0..random_edits.rand(4): editor.inputted("deleteContentBackward", "")
      else:
        for letter in word: editor.inputted("insertText", cstring($letter))
      editor.inputted("insertText", " ")
      await settled()
      await loadsStilled()
      if unitCaret() == unit_ahead: inc kept
      let
        drawn_partly = unitsWhole()
        caret = selectionOffsets()
      drawn(current(), caret)
      await settled()
      await loadsStilled()
      let drawn_whole = unitsWhole()
      compared += unitsShared(drawn_partly, drawn_whole)
      if $unitsDiffering(drawn_partly, drawn_whole) != "":
        amiss.add "edit " & $n & ", " & (if is_removed: "removal" else: "`" & word & "`") & " at " &
            $at & ": " & $unitsDifferingFirst(drawn_partly, drawn_whole)
    expectThat amiss.len == 0, "each unit after each edit reads as whole draw of same text; got `" &
        $amiss.len & "` edits that differ, first: " & (if amiss.len > 0: amiss[0] else: "")
    expectThat compared >= UNITS_SAME_LEAST, "edits compare at least `" & $UNITS_SAME_LEAST &
        "` units; got `" & $compared & "`"
    if not is_refused:
      expectThat kept >= EDITS_KEPT_LEAST, "at least `" & $EDITS_KEPT_LEAST & "` edits keep " &
          "element of unit of caret; got `" & $kept & "`"
  await settled()
  ended "Each edit of seeded sample draws what whole draw of same text draws"

  # ro nu ciska poi pu cupra pa pixra poi srera cu cupra le mulno pixra be le mintu selci'a
  #     to `isIntact` .e `stopSeen` .e `renumbered` .e `#1489` toi
  #   .i ji'a le korbi cu zvati le stuzi be vo'a
  #   .i ji'a ro lerfu pe le selci'a cu se viska
  for (name, text, at, keys, width) in EDITS_AMISS:
    let amiss = await editor.editAmiss(text, at, @keys, cstring(width))
    expectThat amiss == "", "edit `" & name & "` draws what whole draw draws: " & amiss
  ended "Each edit that once drew wrong shows its text, keeps its caret, and draws what whole " &
      "draw draws"

  # le remoi ju'agri cu ka'e klama pu le pamoi ju'agri to `#1612` toi
  #   .i ca ku le stuzi poi le gerna pu sisti bu'u ke'a cu lidne le remoi ju'agri
  #   .i ba bo le pamoi ju'agri cu basti le stuzi
  #   .i se ki'u bo le papri cu nitcu lo nu pixra le remoi ju'agri ji'a to `stopSeen` toi
  if is_refused:
    report "  [SKIPPED] Paragraph split in two draws what whole draw draws where later part is " &
        "read first: page without worker takes both parts at once"
  else:
    answersTurned()
    for (text, at) in SPLITS_TURNED:
      let amiss = await editor.editAmiss(text, at,
          @[("insertParagraph", "\n", 0), ("insertParagraph", "\n", 3)], cstring(""))
      expectThat amiss == "", "split of " & escaped(text) & " at " & $at &
          " draws what whole draw draws: " & amiss
    let turned = answersCounted()
    expectThat turned >= SPLITS_TURNED.len, "page takes later paragraph first in at least `" &
        $SPLITS_TURNED.len & "` answers; got `" & $turned & "`"
    ended "Paragraph split in two draws what whole draw draws where later part is read first"

  # so'i nu ciska ca pa gunka .a so'o pixra cu cupra le mulno pixra to `#1489` toi
  #   .i le cipra cu cunso cuxna le selci'a .e le stuzi .e ro batke .e le ni ganra
  #   .i ro selci'a cu ponse pa kunti linji .a pa se sitna .a pa preti
  block:
    var
      random_keys = initRand(SEED_EDITS)
      amiss: seq[string]
    for n in 0..<RUNS_KEYS:
      let
        text = TEXTS_KEYS[random_keys.rand(TEXTS_KEYS.high)]
        breaks = toSeq(0..text.len).filterIt(it > 0 and text[it-1] == '\n')
        at = if breaks.len > 0 and random_keys.rand(1) == 0: breaks[random_keys.rand(breaks.high)]
          else: random_keys.rand(text.len)
      var keys: seq[KeyEdit]
      for _ in 0..random_keys.rand(2):
        let
          word = WORDS_SAME[random_keys.rand(WORDS_SAME.high)]
          frames = FRAMES_KEYS[random_keys.rand(FRAMES_KEYS.high)]
        case random_keys.rand(5)
        of 0: keys.add ("insertText", " " & word & " ", frames)
        of 1: keys.add ("insertText", word & " ", frames)
        of 2: keys.add ("insertText", " ", frames)
        of 3: keys.add ("insertParagraph", "\n", frames)
        of 4: keys.add ("insertFromPaste", PASTES_KEYS[random_keys.rand(PASTES_KEYS.high)], frames)
        else:
          for _ in 0..random_keys.rand(2): keys.add ("deleteContentBackward", "", frames)
      let
        width = WIDTHS_KEYS[random_keys.rand(WIDTHS_KEYS.high)]
        found = await editor.editAmiss(text, at, keys, cstring(width))
      if found != "":
        amiss.add "run " & $n & ", text " & escaped(text) & " at " & $at & ", keys " & $keys &
            ", width `" & width & "`: " & found
    expectThat amiss.len == 0, "each run of keys draws what whole draw draws; got `" & $amiss.len &
        "` runs that differ, first: " & (if amiss.len > 0: amiss[0] else: "")
  await settled()
  ended "Each run of random keys, some in one task, shows its text, keeps its caret, and draws " &
      "what whole draw draws"


proc screenTested(editor: JsObject, is_refused: bool) {.async.} =
  ## cipra lo nu lo selci'a cu stali ca lo nu muvdu .a lo nu cuxna .a lo nu le canko cu cenba
  ##   .i le cipra cu cpacu no da poi `textTested` cu zbasu ke'a ne'i le papri
  # le pagbu poi se zbasu pu lo nu kalri pa karda cu na se jarco to `OPENED` .e `#1489` toi
  #   .i pa nu samcu'a poi le cipra cu cupra ke'a cu kalri le karda gi'e muvdu no korbi
  #   .i ki'u bo ro valsi poi mintu le valsi be le karda cu ponse le klesi `seen`
  if is_refused:
    report "  [SKIPPED] Card opened between read and draw of word marks that word " &
        "seen in unit drawn: page without worker draws whole read at once"
  else:
    block:
      discard await editor.wordTyped(WORD_UNSEEN, " .i " & WORD_UNSEEN)
      editor.inputted("insertText", " ")
      await nextFrame()
      await nextTask()  # le papri cu punji le se tcidu ba le pamoi pixra to `aheadLater` toi
      let words_ahead = wordsShown(WORD_UNSEEN)
      expectThat words_ahead.len > 0 and
          not words_ahead[0].classList.contains(cstring("seen")).to(bool), "text before word " &
          "holds word `" & WORD_UNSEEN & "`, whose card no test opened"
      if words_ahead.len > 0: discard words_ahead[0].click()
      for k in 0..<WAIT_MOST:
        if k >= FRAMES_STILL and not isWaiting(): break
        await nextFrame()
      let
        words = wordsShown(WORD_UNSEEN)
        unseen = words.filterIt(not it.classList.contains(cstring("seen")).to(bool)).len
        at_word = unitsCounted(current().text) - WORD_UNSEEN.len - 1
      expectThat isWordDrawnAt(WORD_UNSEEN, at_word) and unseen == 0, "each word `" &
          WORD_UNSEEN & "` shows seen once its card opens, also where its read came before; got `" &
          $unseen & "` of `" & $words.len & "` words unseen"
      let close = DOCUMENT.querySelector("#lesson .close")
      if not close.isNull: discard close.click()
    await settled()
    ended "Card opened between read and draw of word marks that word seen in unit drawn"

  # pa lerfu poi se ciska ba le pixra poi zbasu le pagbu cu stali gi'e se viska to `#1489` toi
  #   .i le pagbu poi se zbasu pu le lerfu cu na se jarco
  if is_refused:
    report "  [SKIPPED] Letter typed between read and draw of word stays shown, and unit then " &
        "reads as whole draw: page without worker draws whole read at once"
  else:
    block:
      discard await editor.wordTyped
      let words_ahead = current().words.len
      editor.inputted("insertText", " ")
      await nextFrame()
      await nextTask()  # le papri cu punji le se tcidu ba le pamoi pixra to `aheadLater` toi
      expectThat current().words.len == words_ahead + 1, "letter comes after read of word is put " &
          "in; got `" & $current().words.len & "` words after `" & $words_ahead & "`"
      editor.inputted("insertText", cstring($WORD_TYPED[0]))
      for k in 0..<WAIT_MOST:
        if k >= FRAMES_STILL and not isWaiting(): break
        await nextFrame()
      let typed = WORD_TYPED & " " & WORD_TYPED[0]
      expectThat isTextShown(cstring(typed)), "letter typed after read of word stays " &
          "shown, so page shows `" & typed & "`"
      editor.inputted("insertText", cstring(WORD_TYPED[1 ..^ 1] & " "))
      await settled()
      await loadsStilled()
      let (drawn_typed, styled_typed) = (unitsDrawn(), unitsStyled())
      drawn(current(), none((int, int, bool)))
      await settled()
      await loadsStilled()
      let (drawn_whole, styled_whole) = (unitsDrawn(), unitsStyled())
      expectThat $unitsDiffering(drawn_typed, drawn_whole) == "", "each unit reads as whole " &
          "draw of same text: " & $unitsDifferingFirst(drawn_typed, drawn_whole)
      expectThat $unitsDiffering(styled_typed, styled_whole) == "", "each unit holds rows, " &
          "label places and letter light of whole draw: " &
          $unitsDiffering(styled_typed, styled_whole)
    await settled()
    ended "Letter typed between read and draw of word stays shown, and unit then reads as " &
        "whole draw"

  # pa lerfu poi se ciska ca le gunka pe le kunti lerfu na vimcu le se tcidu be le pu valsi
  #     to `aheadNow` .e `#1489` toi
  if is_refused:
    report "  [SKIPPED] Letter in task of space leaves read of word before it in picture: page " &
        "without worker reads after pause"
  else:
    block:
      discard await editor.wordTyped
      let words_ahead = current().words.len
      editor.inputted("insertText", " ")
      editor.inputted("insertText", cstring($WORD_TYPED[0]))
      for k in 0..<WAIT_MOST:
        if k >= FRAMES_STILL and not isWaiting(): break
        await nextFrame()
      expectThat current().words.len == words_ahead + 1, "read of word that space ends stays in " &
          "picture where next letter comes at once; got `" & $current().words.len &
          "` words after `" & $words_ahead & "`"
    await settled()
    ended "Letter in task of space leaves read of word before it in picture"

  # pa valsi poi le gerna cu na tcidu ke'a cu stali le pixra be ro pagbu poi mintu pa mulno pixra
  #     to `isDrawnSame` .e `#1489` toi
  if is_refused:
    report "  [SKIPPED] Space after word that grammar refuses keeps each unit that reads as " &
        "whole draw: page without worker draws whole read at once"
  else:
    block:
      discard await editor.wordTyped
      editor.inputted("insertText", " ")
      await settled()
      await loadsStilled()
      editor.inputted("insertText", cstring($WORD_TYPED[0] & " "))
      await settled()
      await loadsStilled()
      let (drawn_typed, styled_typed) = (unitsDrawn(), unitsStyled())
      drawn(current(), none((int, int, bool)))
      await settled()
      await loadsStilled()
      let (drawn_whole, styled_whole) = (unitsDrawn(), unitsStyled())
      expectThat $unitsDiffering(drawn_typed, drawn_whole) == "", "each unit reads as whole " &
          "draw of same text: " & $unitsDifferingFirst(drawn_typed, drawn_whole)
      expectThat $unitsDiffering(styled_typed, styled_whole) == "", "each unit holds rows, " &
          "label places and letter light of whole draw: " &
          $unitsDiffering(styled_typed, styled_whole)
    await settled()
    ended "Space after word that grammar refuses keeps each unit that reads as whole draw"

  # pa nu ciska ne'i le midju be pa ju'agri cu stali le pixra be ro pagbu poi zvati ba ri
  #     to `#1489` toi
  #   .i le papri cu cenba le namcu be ro valsi .e ro linji pe ro pagbu poi stali
  #   .i ro pagbu poi stali cu mintu pa mulno pixra be le mintu selci'a
  if is_refused:
    report "  [SKIPPED] Edit in middle of paragraph keeps drawing of each unit after it, and " &
        "each kept unit reads as whole draw: page without worker draws whole read at once"
  else:
    block:
      drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
      await settled()
      await loadsStilled()
      let
        units_ahead = unitElements()
        at = ($current().text).find(".alis.") + ".alis.".len
      editor.focused
      selected(at, at)
      editor.inputted("insertText", cstring(" .i " & WORD_TYPED & " "))
      await settled()
      await loadsStilled()
      let kept = units_ahead.filterIt(it.isConnected.to(bool)).len
      expectThat kept >= 2, "edit keeps element of units after it; got `" & $kept & "` of `" &
          $units_ahead.len & "` units"
      let (drawn_kept, styled_kept) = (unitsDrawn(), unitsStyled())
      drawn(current(), none((int, int, bool)))
      await settled()
      await loadsStilled()
      let (drawn_whole, styled_whole) = (unitsDrawn(), unitsStyled())
      expectThat unitsShared(drawn_kept, drawn_whole) > 2, "both draws draw units near view"
      expectThat $unitsDiffering(drawn_kept, drawn_whole) == "", "each kept unit reads as " &
          "whole draw of same text, with words and bars of new numbers: " &
          $unitsDiffering(drawn_kept, drawn_whole)
      expectThat $unitsDiffering(styled_kept, styled_whole) == "", "each kept unit holds rows, " &
          "label places and letter light of whole draw: " &
          $unitsDiffering(styled_kept, styled_whole)
    await settled()
    ended "Edit in middle of paragraph keeps drawing of each unit after it, and each kept unit " &
        "reads as whole draw"

  # le pixra poi jarco le pagbu be le valsi cu ganra le se ciska pa roi po'o to `#1489` toi
  #   .i le papri cu tcidu le stuzi be ro dacti pe `.col` pa roi po'o
  #   .i ji'a le papri cu tcidu le stuzi be le tanxe pu lo nu ciska le linji
  #   .i ki'u bo pa nu ganra po'o cu lidne lo nu le skami cu pixra
  if is_refused:
    report "  [SKIPPED] Frame that shows unit of word lays out page once, and reads position " &
        "of each token once: page without worker draws whole read at once"
  else:
    block:
      await loadsStilled()
      for letter in WORD_TYPED: editor.inputted("insertText", cstring($letter))
      for k in 0..<WAIT_MOST:
        if k >= FRAMES_STILL and not isWaiting(): break
        await nextFrame()
      editor.inputted("insertText", " ")
      await nextFrame()
      await nextTask()  # le papri cu punji le se tcidu ba le pamoi pixra to `aheadLater` toi
      layoutsWatched()
      tokenReadsWatched()
      await nextFrame()
      let (layouts, reads) = (layoutsCounted(), tokenReadsCounted())
      expectThat reads[0] > 0, "frame after build reads tokens of unit that it shows; got `" &
          $reads[0] & "` tokens"
      expectThat layouts <= LAYOUTS_SHOWN, "frame that shows unit lays out page at most `" &
          $LAYOUTS_SHOWN & "` times before paint; got `" & $layouts & "`"
      expectThat reads[1] == 1, "frame that shows unit reads position of each token once; " &
          "got `" & $reads[1] & "` reads of one token"
    await settled()
    ended "Frame that shows unit of word lays out page once, and reads position of each token once"

  # pa kunti lerfu cu stali le pixra be ro drata pagbu poi le valsi .e le linji be ke'a na cenba
  #     to `#1489` toi
  #   .i ki'u bo le papri cu pixra le pagbu be le valsi po'o ca le kunti lerfu
  #   .i ji'a le papri cu pixra no drata pagbu ba ri
  #   .i ro pagbu poi stali cu mintu pa mulno pixra be le mintu selci'a
  #   .i `TEXT_RELATIVE` cu ponse pa ju'agri poi vasru so'i jufra
  if is_refused:
    report "  [SKIPPED] Space keeps drawing of each unit whose words and bars stay, reads none " &
        "of them, and each kept unit reads as whole draw: page without worker draws whole read " &
        "at once"
  else:
    block:
      drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
      await settled()
      await loadsStilled()
      editor.focused
      let at_end = unitsCounted(current().text)
      selected(at_end, at_end)
      editor.inputted("insertText", " .i ")
      await settled()
      await loadsStilled()
      for letter in WORD_TYPED: editor.inputted("insertText", cstring($letter))
      for k in 0..<WAIT_MOST:
        if k >= FRAMES_STILL and not isWaiting(): break
        await nextFrame()
      let units_ahead = unitElements()
      readsWatched(units_ahead[0 ..< units_ahead.len - 1])
      editor.inputted("insertText", " ")
      await settled()
      await loadsStilled()
      let (reads, units_after) = (readsCounted(), unitElements())
      var kept = 0
      for k in 0 ..< units_ahead.len - 1:
        if k < units_after.len and units_after[k] == units_ahead[k]: inc kept
      expectThat units_ahead.len > 2 and kept == units_ahead.len - 1, "space keeps element of " &
          "each of `" & $(units_ahead.len - 1) & "` units before word, whose words and bars " &
          "stay; got `" & $kept & "`"
      expectThat reads == 0, "space reads letters of no label and rows of no unit that it " &
          "keeps, since it names its own unit alone; got `" & $reads & "` reads"
      let (drawn_kept, styled_kept) = (unitsDrawn(), unitsStyled())
      drawn(current(), none((int, int, bool)))
      await settled()
      await loadsStilled()
      let (drawn_whole, styled_whole) = (unitsDrawn(), unitsStyled())
      expectThat unitsShared(drawn_kept, drawn_whole) > 2, "both draws draw units near view"
      expectThat $unitsDiffering(drawn_kept, drawn_whole) == "", "each kept unit reads as " &
          "whole draw of same text: " & $unitsDiffering(drawn_kept, drawn_whole)
      expectThat $unitsDiffering(styled_kept, styled_whole) == "", "each kept unit holds rows, " &
          "label places and letter light of whole draw: " &
          $unitsDiffering(styled_kept, styled_whole)
    await settled()
    ended "Space keeps drawing of each unit whose words and bars stay, reads none of them, and " &
        "each kept unit reads as whole draw"

  # pa nu cenba pa jufra ne'i pa se sitna cu pixra no drata jufra be le se sitna to `#1489` toi
  #   .i la'e di'u cu fasnu va'o lo nu lo linji poi pagbu re jufra cu stali
  #   .i ku'i ro pagbu poi stali cu mintu pa mulno pixra be le mintu selci'a
  if is_refused:
    report "  [SKIPPED] Edit of sentence in quotation draws no other sentence again, and each " &
        "kept sentence reads as whole draw: page without worker draws whole read at once"
  else:
    var (count_edits, count_kept, count_units) = (0, 0, 0)
    for text in TEXTS_QUOTED:
      for k in 0 .. text.count(" .i "):
        for (way, added) in [("interjection", " ui"), ("verb", "ciska"), ("verb and more", "ciska"),
            ("clause", " poi do nelci lo nu mi viska ke'a")]:
          drawn(cstring(text).toModel(true), none((int, int, bool)))
          await settled()
          await loadsStilled()
          editor.focused
          var start = 0  # le krasi be le jufra `k`
          for n in 0 ..< k: start = text.find(" .i ", start) + 4
          let
            second = text.find(' ', start) + 1  # le krasi be le remoi valsi
            third = text.find(' ', second)
            next = text.find(" .i ", start)
            ending = if next < 0: text.len else: next
            (a, f) = if way.startsWith("verb"): (second, third)
              elif way == "clause": (ending, ending)
              else: (second - 1, second - 1)
          selected(a, f)
          tokenReadsWatched()
          editor.inputted("insertText", cstring(added))
          selected(a + added.len, a + added.len)
          editor.inputted("insertText", " ")
          # le remoi nu cenba cu lidne lo nu ro jufra poi stali cu cpacu le cnino cmene be vo'a
          if way == "verb and more":
            for _ in 0 ..< FRAMES_BETWEEN: await nextFrame()
            let last = ($current().text).len
            selected(last, last)
            editor.inputted("insertText", " ui")
            editor.inputted("insertText", " ")
          await settled()
          await loadsStilled()
          let read = unitsTokenRead()
          if way == "interjection":
            inc count_edits
            count_units += unitElements().len
            count_kept += unitElements().len - read
          let (kept, styled_kept) = (unitsWhole(), unitsStyled())
          drawn(current(), none((int, int, bool)))
          await settled()
          await loadsStilled()
          let (whole, styled_whole) = (unitsWhole(), unitsStyled())
          expectThat $unitsDiffering(kept, whole) == "" and
              $unitsDiffering(styled_kept, styled_whole) == "", way & " in sentence " & $k &
              " of `" & text & "` leaves each sentence as whole draw; got units `" &
              $unitsDiffering(kept, whole) & "`, first `" & $unitsDifferingFirst(kept, whole) &
              "`, and styles `" & $unitsDiffering(styled_kept, styled_whole) & "`"
    # pa cmene poi cliva pu lo nu le tricu be ri cu se ciska cu xruti to `unitsNamedAmiss` toi
    drawn(cstring(TEXTS_QUOTED[0] & " ").toModel(true), none((int, int, bool)))
    await settled()
    await loadsStilled()
    for (place, added, is_replaced) in EDITS_QUOTED:
      let
        word = queryAll("#editor .w[data-w]")[place]
        a = word.opening
        f = a + ($word.textContent.to(cstring)).len
        added_all = (if is_replaced: "" else: " ") & added
      selected(if is_replaced: a else: f, f)
      editor.inputted("insertText", cstring(added_all))
      let ending = (if is_replaced: a else: f) + added_all.len
      selected(ending, ending)
      editor.inputted("insertText", " ")
      for _ in 0 ..< 2 * FRAMES_BETWEEN: await nextFrame()
    await settled()
    await loadsStilled()
    let kept = unitsWhole()
    drawn(current(), none((int, int, bool)))
    await settled()
    await loadsStilled()
    expectThat $unitsDiffering(kept, unitsWhole()) == "", "three edits beside each other leave " &
        "each sentence as whole draw; got units `" & $unitsDiffering(kept, unitsWhole()) & "`"
    expectThat count_kept >= count_units - 2 * count_edits, "edit in quotation draws at most " &
        "two sentences; got `" & $(count_units - count_kept) & "` of `" & $count_units & "` in `" &
        $count_edits & "` edits"
    await settled()
    ended "Edit of sentence in quotation draws no other sentence again, and each kept sentence " &
        "reads as whole draw"

  # pa stuna'u be pa valsi .a pa linji cu cuxna no javni pe `CSS` to `staled` .e `#1489` toi
  #   .i ki'u bo pa nu vimcu ro stuna'u be pa pu pixra cu cenba le tarmi be no dacti
  #   .i pa javni poi tcidu pa stuna'u cu cenba le tarmi be ro dacti poi vimcu ri
  block:
    let keyed = rulesKeyed()
    expectThat keyed == 0, "no style rule reads `data-w` or `data-b`, since stand-in drops " &
        "them and each such rule restyles each element that drops them; got `" & $keyed &
        "` rules"
  ended "Key of word or bar selects no style rule, so stand-in that drops its keys " &
      "restyles nothing"

  # pa nu muvdu le korbi fi lo bartu be le valsi poi ca'o se ciska cu mulno le valsi
  #   .i ji'a pa nu cuxna pa se jarco cu mulno ri to `switched` toi
  #   .i ki'u bo le papri cu pixra le valsi to `#1489D7` toi
  let text_long = textLong()
  for is_option in [false, true]:
    drawn(cstring(text_long).toModel(true), none((int, int, bool)))
    await settled()
    await loadsStilled()
    editor.focused
    let
      word_left = DOCUMENT.querySelector("#editor .unit .w[data-w]")
      at_left = word_left.opening +
          ($word_left.textContent.to(cstring)).len
    selected(at_left, at_left)
    editor.inputted("insertText", " ")
    await settled()
    for letter in WORD_TYPED: editor.inputted("insertText", cstring($letter))
    for k in 0..<WAIT_MOST:
      if k >= FRAMES_STILL and not isWaiting(): break
      await nextFrame()
    expectThat not isWordDrawn(WORD_TYPED), "word waits while caret stays at its end"
    if is_option: editor.keyed(cstring(codeFirst(Action.Glosses)), "", true, false)
    else: selected(0, 0)
    for k in 0..<WAIT_MOST:
      if isWordDrawn(WORD_TYPED) and not isWaiting(): break
      await nextFrame()
    expectThat isWordDrawn(WORD_TYPED), (if is_option: "option" else: "move of caret off word") &
        " draws it"
    if is_option: editor.keyed(cstring(codeFirst(Action.Glosses)), "", true, false)
    await settled()
  ended "Move of caret off typed word draws word, and so does option"


  # pa lerfu pe pa valsi poi ca'o se ciska cu cenba le selci'a be ri po'o ji'a ca lo nu le tricu
  #     cu se viska to `#1489D7` toi
  #   .i ki'u bo le tricu cu denpa le mulno be le valsi
  block:
    drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
    await settled()
    editor.focused
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await settled()
    await loadsStilled()
    let at_end = unitsCounted(current().text)
    selected(at_end, at_end)
    editor.inputted("insertText", " .i ")
    await settled()
    await loadsStilled()
    let (units_typed, classes_typed) = (unitElements(), wordClasses())
    var frames_changed = 0
    for letter in WORD_TYPED:
      editor.inputted("insertText", cstring($letter))
      for k in 0..<WAIT_MOST:
        if unitElements() != units_typed or wordClasses() != classes_typed: inc frames_changed
        if k >= FRAMES_STILL and not isWaiting(): break
        await nextFrame()
    expectThat frames_changed == 0, "letters of word change no unit and no class of word while " &
        "tree shows; got `" & $frames_changed & "` frames with change"
    editor.inputted("insertText", " ")
    await settled()
    await loadsStilled()
    expectThat isWordDrawnAt(WORD_TYPED, at_end + 4), "space draws word while tree shows"
    editor.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
  await settled()
  ended "Letters of word change only its text while tree shows"


  # pa lerfu pe pa valsi poi cfari pa kunti linji cu skari no valsi ze'a lo nu le valsi cu mulno
  #     to `#1489D7` toi
  #   .i ki'u bo le gunka cu tcidu le selci'a poi pa kunti lerfu cu zvati le korbi ke'a ji'a
  block:
    drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
    await settled()
    await loadsStilled()
    editor.focused
    let at_end = unitsCounted(current().text)
    selected(at_end, at_end)
    editor.inputted("insertParagraph", "")
    await settled()
    await loadsStilled()
    var frames_marked = 0
    for letter in WORD_TYPED:
      editor.inputted("insertText", cstring($letter))
      for k in 0..<WAIT_MOST:
        if wordClassAt(at_end + 1) != "": inc frames_marked
        if k >= FRAMES_STILL and not isWaiting(): break
        await nextFrame()
    expectThat frames_marked == 0, "letters of word on empty line make no word of class while " &
        "typed; got `" & $frames_marked & "` frames with word at `" & $(at_end + 1) & "`"
    editor.inputted("insertText", " ")
    await settled()
    await loadsStilled()
    expectThat isWordDrawnAt(WORD_TYPED, at_end + 1), "space draws word on empty line"
  await settled()
  ended "Letters of word on empty line colour no word until it ends"


  # pa nu xruti cu mulno le valsi poi ca'o se ciska to `#1489D8` toi
  #   .i ki'u bo le papri cu cpedu lo nu tcidu le selci'a poi ca se jarco
  block:
    drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
    await settled()
    editor.focused
    let at_end = unitsCounted(current().text)
    selected(at_end, at_end)
    editor.inputted("insertText", " .i ")
    await settled()
    for letter in WORD_TYPED: editor.inputted("insertText", cstring($letter))
    editor.inputted("historyUndo", "")
    expectThat $textAsked() == $current().text, "undo ends typed word, so page asks read of " &
        "text that shows; got `" & $textAsked() & "` for text `" & $current().text & "`"
  await settled()
  ended "Undo ends typed word, so read asks text that shows"


  # pa nu xruti cu ka'e xruti le selci'a poi le gunka ca'o tcidu ke'a to `asked` toi
  #   .i ku'i le gunka cu tcidu lo ju'agri poi se cpedu pu lo nu xruti po'o
  #   .i se ki'u bo le papri cu cpedu za'u re'u lo nu tcidu ro ju'agri poi le nu xruti cu basti ke'a
  #   .i le romoi ju'agri cu clani ki'u lo nu le nu tcidu ri cu temci re nu ciska
  #   .i pa ju'agri poi zmadu `LENGTH_PART_MOST` lo ka clani cu klama ta'i pa pagbu pu lo nu le
  #       gunka cu sisti lo nu tcidu
  if is_refused:
    report "  [SKIPPED] Undo to text that worker reads leaves no paragraph unread: page without " &
        "worker reads in no other thread, so no read runs while person types"
  else:
    for length in [LENGTH_PART_MOST div 2, 2 * LENGTH_PART_MOST]:
      let
        text_first = "mi klama le zarci\n\ndo cadzu lo zdani\n\n"
        sentence = "lo gerku cu citka lo mlatu .i "
        text = text_first & sentence.repeat(length div sentence.len)
        size = text.len
      drawn(text.unread, none((int, int, bool)))
      editor.focused
      selected(size, size)
      editor.inputted("insertText", "do ")
      await settled()
      editor.inputted("insertText", "do ")
      selected(0, text_first.len - 2)
      editor.inputted("insertFromPaste", "x")
      editor.inputted("historyUndo", "")
      expectThat isAsking(), "worker still reads text when undo brings it back"
      await settled()
      let (held, fresh) = (current(), cstring(text & "do do ").toModel(true))
      expectThat held.isSameRead(fresh), "undo to text of `" & $size & "` letters that worker " &
          "reads leaves no paragraph unread; got `" & $held.nodes & "` nodes for `" &
          $fresh.nodes & "`"
    ended "Undo to text that worker reads leaves no paragraph unread"


  # pa nu fukpi fi `NIF` ba pa kunti lerfu cu cpedu lo nu tcidu fi `NIF` to `#1457D1` toi
  #   .i ki'u bo pa nu tcidu be le mintu selci'a poi na ciska fi `NIF` cu na fanta ri
  #   .i le cipra cu ciska pa kunti lerfu gi'e fukpi ca lo nu le gunka cu tcidu le valsi
  block:
    drawn(cstring(TEXT_RELATIVE).toModel(true), none((int, int, bool)))
    await settled()
    clipboardFaked()
    editor.focused
    let at_end = unitsCounted(current().text)
    selected(at_end, at_end)
    editor.inputted("insertText", cstring(" .i " & WORD_TYPED[0]))
    await settled()
    for letter in WORD_TYPED[1..^1]: editor.inputted("insertText", cstring($letter))
    editor.inputted("insertText", " ")
    expectThat pressed("#palette-open"), "button opens palette for NIF while read of word runs"
    let input_nif = DOCUMENT.getElementById("palette-input")
    input_nif.searched("NIF")
    input_nif.keyed("Enter", "Enter", false, false)
    await copyAnswered()
    expectThat $clipboardHeld() == nifRead($current().text),
        "copy as NIF after space copies NIF of whole text; got `" & $($clipboardHeld()).len &
        "` characters"
  await settled()
  ended "Copy as NIF after space asks read with tree, while plain read of same text runs"

  # le linji pe le korbi cu stali bu'u le se viska ca lo nu le linji cu se pixra to `#1489D5 c` toi
  #   .i ku'i le papri cu muvdu le se viska lo nu le linji pe le korbi cu stali
  #   .i pa ju'agri cu zvati pu le se cenba ki'u lo nu le papri cu ka'e muvdu ro sinxa
  block:
    let
      text_held = paragraphsLong()[0] & "\n\n" & TEXT_SPLIT_BEFORE & TEXT_SPLIT_AFTER & "\n\n" &
          paragraphsLong()[1..^1].join("\n\n")
      (top_typed, moved_most, is_drawn) = await editor.caretDrawn(text_held,
          proc(): float = topScrolled() + caretTop() - heightShown() / 2)
    expectThat is_drawn, "read of key draws unit of caret"
    expectThat moved_most <= 0.5, "line of caret keeps its place in each frame while bars " &
        "draw; got move of `" & $moved_most & "` px from top `" & $top_typed & "`"
  scrolledTo(0)
  await settled()
  ended "Bars that draw after keys keep line of caret in its place on screen in each frame"

  # le linji pe le korbi cu stali ji'a ca lo nu le papri cu zvati le fanmo be vo'a
  #   .i le selci'a cu fanmo pu le fanmo be le pamoi se viska
  #   .i se ki'u bo le papri cu ka'e muvdu va'o lo nu jmina lo kunti stuzi po'o
  block:
    let
      (top_typed, moved_most, is_drawn) = await editor.caretDrawn(
          TEXT_SPLIT_BEFORE & TEXT_SPLIT_AFTER, proc(): float = heightPage())
      bottom_text = editor.getBoundingClientRect().bottom.to(float) + topScrolled()
    expectThat bottom_text < heightShown(), "text ends inside first view; got bottom `" &
        $bottom_text & "` in view of `" & $heightShown() & "`"
    expectThat top_typed >= 0 and top_typed < heightShown(), "line of caret stands in view " &
        "before bars draw; got top `" & $top_typed & "`"
    expectThat is_drawn, "read of key draws unit of caret"
    expectThat moved_most <= 0.5, "line of caret keeps its place in each frame while bars " &
        "draw; got move of `" & $moved_most & "` px from top `" & $top_typed & "`"
    # le kunti stuzi cu ponse lo mulno namcu be `px`
    #   .i le skami cu vimcu le pagbu be le ni clani be le papri poi na mulno
    #   .i pa kunti stuzi poi na mulno cu rinka lo nu le linji pe le korbi cu muvdu
    let room = $roomBelow()
    expectThat room.endsWith("px") and '.' notin room, "room below page holds whole pixels, " &
        "so scroll reaches line of caret where browser rounds height of page down; got `" &
        room & "`"
  scrolledTo(0)
  await settled()
  ended "Bars that draw after keys keep line of caret at end of page"

  # pa nu muvdu le papri ca lo nu pa nu pixra cu denpa cu na rinka lo nu pa pagbu poi jibni le se
  #     viska cu na se pixra
  #   .i ba lo nu pixra le papri cu rapli lo nu catlu ro pagbu
  drawn(cstring(text_long).toModel(true), none((int, int, bool)))
  await settled()
  for k in 0..<FRAMES_STILL: await nextFrame()
  editor.focused
  let
    word_waited = DOCUMENT.querySelector("#editor .unit .w[data-w]")
    at_waited = word_waited.opening +
        ($word_waited.textContent.to(cstring)).len
  selected(at_waited, at_waited)
  editor.inputted("insertText", "y")
  editor.inputted("insertText", " ")
  scrolledTo(heightShown() * SCREENS_WAITED)
  expectThat isAsking(), "scroll comes while draw waits for read of key"
  for k in 0..<WAIT_MOST:
    if not isAsking(): break  # le bavla'i kancu cu kancu ji'a ro pixra poi denpa
    await nextFrame()
  scrolledTo(heightShown() * SCREENS_AFTER)
  var (units_waited, frames_waited) = ("", 0)
  for k in 0..<WAIT_MOST:
    units_waited = $unitsAmiss("#editor .unit", SCREENS_LOADED, SCREENS_KEPT)
    if units_waited == "" and unitsOffShown() == 0: break
    await nextFrame()
    inc frames_waited
  expectThat frames_waited <= FRAMES_WATCHED,
      "scroll while draw waits draws each unit near view within " & $FRAMES_WATCHED &
      " frames: " & $frames_waited & " frames, " & units_waited
  scrolledTo(0)
  await settled()
  ended "Scroll while draw waits draws each unit near view within ten frames once draw runs"

  # pa nu muvdu fi le cnita ba pa nu pixra ro da cu cenba le ni clani be no pagbu poi stali lo nu
  #     se pixra
  #   .i se ki'u bo pa nu pixra pa pagbu poi zvati lo cnita cu muvdu no valsi poi se viska
  drawn(cstring(text_long).toModel(true), none((int, int, bool)))
  await settled()
  scrolledTo(0)
  for k in 0..<FRAMES_STILL: await nextFrame()
  let height_view = heightShown()
  var units_resized = ""
  for k in 0..<WAIT_MOST:
    if units_resized.len > 0 or scrolledAt() >= height_view * (float(SCREENS_KEPT) - 0.5): break
    let before = unitHeights()
    scrolledDown(height_view / 4)
    await nextFrame()
    units_resized = $unitsResized(before, unitHeights())
  expectThat units_resized.len > 0 or scrolledAt() >= height_view * (float(SCREENS_KEPT) - 0.5),
      "scroll reaches edge of kept text: " & $scrolledAt()
  expectThat units_resized == "", "load of far unit keeps height of each unit drawn: " &
      units_resized
  scrolledTo(0)
  ended "Load of far unit keeps height of each unit drawn before it"

  # ca lo nu no da muvdu kei ro pagbu cu kalri pa pagbu be lo ni gapru va'o lo nu pa cmene pe vo'a
  #     cu zvati ke'a
  await rowsStilled()
  var rows_amiss = ""
  for u, unit in queryAll("#editor .unit"):
    if unit.classList.contains(cstring("off")).to(bool): continue
    let rows = $rowsAmiss(unit)
    if rows.len > 0: rows_amiss.add " unit " & $u & ": " & rows & ";"
  expectThat rows_amiss == "", "each unit opens row only where label of its own stands:" &
      rows_amiss
  ended "At rest, each unit opens row only where one of its own labels stands"

  # pa pagbu poi pu se pixra cu stali lo nu se pixra ca lo nu le se viska cu muvdu fi le gapru
  #   .i se ki'u bo pa nu muvdu fi le gapru .e le cnita cu rinka pa nu pixra po'o
  for k in 0..<FRAMES_STILL: await nextFrame()
  let
    height_shown = heightShown()
    edge_loaded = height_shown * float(1 + SCREENS_LOADED)
    unit_near = unitBelow(edge_loaded)
  expectThat unit_near >= 0, "long text holds unit beyond loaded text"
  if unit_near >= 0:
    scrolledDown(unitNth(unit_near).getBoundingClientRect().top.to(float) - edge_loaded +
        height_shown / 10)
    for k in 0..<FRAMES_STILL: await nextFrame()
    let element = unitNth(unit_near)
    expectThat not element.classList.contains(cstring("off")).to(bool),
        "unit that nears view is drawn: " & $unit_near
    for k in 0..<5:
      scrolledDown(-height_shown / 5)
      for k in 0..<FRAMES_STILL: await nextFrame()
      scrolledDown(height_shown / 5)
      for k in 0..<FRAMES_STILL: await nextFrame()
    expectThat unitNth(unit_near) == element and
        not element.classList.contains(cstring("off")).to(bool),
        "scroll back and forth across edge of loaded text draws unit once: " & $unit_near
  scrolledTo(0)
  ended "Scroll back and forth across edge of loaded text draws its unit once, and keeps it"

  # pa nu muvdu le papri cu jarco ro linji pe ro pagbu poi se viska ca ro pixra
  #   .i ji'a pa valsi poi se viska cu muvdu fi le se viska lo ni du le nu muvdu le papri po'o
  for k in 0..<FRAMES_STILL: await nextFrame()
  var (frames_off, drift_most, frames, frames_anchored) = (0, 0.0, 0, 0)
  for direction in [1.0, -1.0]:
    for k in 0..<WAIT_MOST:
      let at = scrolledAt()
      if (direction > 0 and at >= heightPage() - height_shown - 1) or (direction < 0 and at <= 0):
        break
      let
        anchor = wordShownNear(height_shown / 3)
        top = if anchor.isNull: 0.0 else: anchor.getBoundingClientRect().top.to(float)
      scrolledDown(direction * height_shown / 4)
      let moved = scrolledAt() - at
      await nextFrame()
      inc frames
      if unitsOffShown() > 0: inc frames_off
      if not anchor.isNull and anchor.isConnected.to(bool):
        inc frames_anchored
        drift_most = max(drift_most, abs(anchor.getBoundingClientRect().top.to(float) -
            (top - moved)))
  expectThat frames > 0 and frames_off == 0,
      "each frame of scroll draws each unit in view: " & $frames_off & " of " & $frames & " not"
  expectThat float(frames_anchored) >= FRAMES_ANCHORED_LEAST * float(frames),
      "scroll finds word in view at most frames: " & $frames_anchored & " of " & $frames
  expectThat drift_most <= DRIFT_MOST,
      "word in view moves by scroll alone: " & $drift_most & " px apart"
  ended "Scroll by quarter of view a frame draws each unit in view, and moves words by scroll alone"

  # pa nu muvdu le papri cu vimcu le se cuxna pe le pevycpu
  #   .i pa valsi poi muvdu fi le pevycpu poi stali cu cenba no da
  #   .i ku'i pa nu muvdu le pevycpu cu cuxna le valsi
  #   .i pa karda poi ca kalri po'o cu ctuca le valsi poi le pevycpu cu zvati ke'a to `#1920` toi
  scrolledTo(0)
  for k in 0..<FRAMES_STILL: await nextFrame()
  discard wordShownNear(height_shown / 2).click()
  await loadsSettled()
  let key_open = chosenKey()
  expectThat key_open != "", "click opens card before pointer moves"
  let
    word_hovered = wordShownNear(0)
    word_under = if word_hovered.isNull: word_hovered
      else: wordShownNear(word_hovered.getBoundingClientRect().bottom.to(float) + 1)
  expectThat not word_hovered.isNull and not word_under.isNull and word_hovered != word_under,
      "view shows two words to point at"
  if not word_hovered.isNull and not word_under.isNull and word_hovered != word_under:
    word_hovered.hovered
    let key_hovered = chosenKey()
    expectThat key_hovered == "w" & $word_hovered.getAttribute("data-w").to(cstring),
        "mouse over word shows its card: " & key_hovered
    let
      r = word_hovered.getBoundingClientRect()
      (x, y) = (r.left.to(float) + r.width.to(float) / 2, r.top.to(float) + r.height.to(float) / 2)
    scrolledDown(height_shown / 6)
    for k in 0..<FRAMES_STILL: await nextFrame()
    expectThat chosenKey() == key_open, "scroll under still pointer lets hovered word go: " &
        chosenKey()
    word_under.crossedStill(x, y)
    expectThat chosenKey() == key_open, "word that scroll brings under still pointer shows no " &
        "card: " & chosenKey()
    word_under.hovered
    expectThat chosenKey() == "w" & $word_under.getAttribute("data-w").to(cstring),
        "move of pointer over word shows its card: " & chosenKey()
    pointerLeft(DOCUMENT.querySelector("#editor .flow"))
  editor.keyed("Escape", "Escape", false, false)
  scrolledTo(0)
  ended "Scroll under still pointer shows no card, and move of pointer over word shows its card"

  # le cuxna cu stali le stuzi be vo'a ca lo nu le pagbu pe vo'a cu se vimcu gi'e se pixra
  for k in 0..<FRAMES_STILL: await nextFrame()
  selected(3, 3)
  scrolledTo(heightPage())
  for k in 0..<WAIT_MOST:
    if not isUnitDrawn("#editor .unit"): break
    await nextFrame()
  let (caret_far, unit_first_far) = (selectionOffsets(), isUnitDrawn("#editor .unit"))
  expectThat not unit_first_far, "unit that holds caret goes as view leaves it"
  expectThat caret_far.isSome and caret_far.get[0] == 3 and caret_far.get[1] == 3,
      "caret keeps its place in text far from view: " & $caret_far
  scrolledTo(0)
  for k in 0..<WAIT_MOST:
    if isUnitDrawn("#editor .unit"): break
    await nextFrame()
  let caret_near = selectionOffsets()
  expectThat caret_near.isSome and caret_near.get[0] == 3 and caret_near.get[1] == 3,
      "caret keeps its place as its unit is drawn again: " & $caret_near
  unselected()
  ended "Caret keeps its place in text as its unit goes far from view and comes back"

  # le se ciska cu ganra ro kunti be le korbi to `#1431` toi
  #   .i pa linji cu se katna bu'u le korbi po'o
  #   .i se ki'u bo le bavla'i valsi cu zmadu le kunti stuzi be ri
  let wide = DOCUMENT.createElement("iframe")
  wide.style.height = cstring(HEIGHT_PHONE)
  wide.src = cstring("/")
  DOCUMENT.body.append(wide)
  await wide.settledFramed
  for width in WIDTHS_WINDOW:
    wide.style.width = cstring(width)
    wide.drawnFramed(cstring(TEXT_WIDE))
    await wide.settledFramed
    await wide.stilled
    let
      (count_lines, count_early) = (wide.linesFramed[0], wide.linesFramed[1])
      box = wide.contentDocument.querySelector("#editor").getBoundingClientRect()
      margins = wide.clientWidth.to(float) - box.width.to(float)
    expectThat margins <= MARGINS_MOST, "text of window of " & width & " leaves its margins " &
        "alone empty; got `" & $margins & "` px"
    expectThat count_lines > 0 and count_early == 0 and not wide.isSidewaysFramed, "window of " &
        width & " wraps each line at its edge alone, and nothing scrolls sideways; got `" &
        $count_early & "` early of `" & $count_lines & "` lines"
  wide.remove()
  ended "Text fills width of each window, and wraps at its edge alone"

  # le samtci cu ralte le se cuxna be le prenu to `XIII.7` toi
  #   .i ku'i pa nu cfari na nu cuxna
  for (kept, asked, code) in STARTS_LANGUAGE:
    forgotten()
    if kept.len > 0: storedLanguage(cstring(kept))
    let begun = DOCUMENT.createElement("iframe")
    DOCUMENT.body.append(begun)
    await begun.askedFramed(asked)
    await begun.settledFramed
    let
      page = begun.contentDocument
      title = $page.querySelector("h1 .sub").textContent.to(cstring)
    expectThat $page.documentElement.lang.to(cstring) == code and $stored() == kept and
        title == CAPTIONS[Caption.Heading][languageFirst($code, [])], "page that keeps `" & kept &
        "` in browser that asks for `" & $asked & "` starts in `" & $code & "`; got `" &
        $page.documentElement.lang.to(cstring) & "`, `" & title & "` and keeps `" & $stored() & "`"
    begun.remove()
  ended "Page starts in language that person chose, else in first one that browser asks for"

  # le papri cu zvati pa korbi poi mintu le fonxa pe le mumoi pixra
  #   .i le papri pe le korbi cu cfari ta'i no se ciska poi le bartu papri cu ralte ke'a
  forgotten()
  let frame = DOCUMENT.createElement("iframe")
  frame.style.width = cstring(WIDTH_PHONE)
  frame.style.height = cstring(HEIGHT_PHONE)
  frame.src = cstring("/")
  DOCUMENT.body.append(frame)
  await frame.settledFramed
  frame.drawnFramed(cstring(TEXT_RELATIVE))
  await frame.settledFramed
  expectThat not frame.wordFramed("plise").isNull, "page in frame of phone reads text"
  # pa batke cu rinka lo nu le papri cu jgari le linji pe le korbi
  #   .i pa samtci cu ka'e samcu'a secau lo nu danre
  #   .i le stuzi be le remoi linji cu cenba ca lo nu le ni ganra cu cenba
  frame.scrolledFramed(0)
  frame.wordFramed("viska").caretedFramed
  frame.contentDocument.getElementById("editor").keyed("End", "End", false, false)
  discard frame.wordFramed("plise").click()
  expectThat frame.isSliding, "sidebar slides out of edge of page"
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "" and frame.isAboveFramed("plise",
      HEIGHT_FRAME), "tap on low word opens whole sidebar and leaves word in view; got `" &
      frame.sideAmiss(0.0, HEIGHT_FRAME) & "` at scroll `" & $frame.scrollFramed & "`"

  let
    page = frame.contentDocument
    inherited = $frame.inheritedFramed
  # pa degji cu nitcu pa batke poi clani `44 px`
  let close = page.querySelector("#lesson .close").getBoundingClientRect()
  expectThat close.width.to(float) >= SIZE_TOUCH and close.height.to(float) >= SIZE_TOUCH,
      "button that closes card fits finger; got `" & $close.width.to(float) & "` by `" &
      $close.height.to(float) & "` px"
  expectThat ($page.getElementById("card-said").textContent.to(cstring)).startsWith("plise. "),
      "screen reader speaks title and meaning of card; got `" &
      $page.getElementById("card-said").textContent.to(cstring) & "`"
  # pa jbobatke cu galfi `visualViewport` po'o to `#1920` toi
  #   .i le mlana .e le valsi poi se cuxna cu zvati le gapru be le jbobatke
  frame.contentWindow.viewLowered(0.0, HEIGHT_KEYED)
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_KEYED) == "" and frame.isAboveFramed("plise",
      HEIGHT_KEYED), "sidebar and chosen word stand above keyboard; got `" &
      frame.sideAmiss(0.0, HEIGHT_KEYED) & "` at scroll `" & $frame.scrollFramed & "`"
  expectThat $frame.inheritedFramed == inherited, "keyboard changes no property that text " &
      "inherits, so browser styles no word anew; got `" & $frame.inheritedFramed & "` for `" &
      inherited & "`"
  # le linji pe le korbi be le selci'a cu stali le gapru be le jbobatke to `#1561` toi
  frame.contentDocument.getElementById("editor").keyed("End", "End", false, true)
  await frame.stilled
  expectThat frame.caretBottomFramed <= HEIGHT_KEYED, "key to end of text shows line of caret " &
      "above keyboard; got `" & $frame.caretBottomFramed & "`"
  # le samtci cu ka'e muvdu `visualViewport` ne'i le papri
  frame.contentWindow.viewLowered(OFFSET_KEYED, HEIGHT_KEYED)
  await frame.stilled
  expectThat frame.sideAmiss(OFFSET_KEYED, HEIGHT_KEYED) == "", "sidebar follows view that " &
      "keyboard pushes; got `" & frame.sideAmiss(OFFSET_KEYED, HEIGHT_KEYED) & "`"
  frame.contentWindow.viewLowered(0.0, HEIGHT_FRAME)
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "",
      "sidebar takes whole height once keyboard goes"
  # le tricu poi ca kalri cu se viska ji'a va'o lo nu pa clani karda cu gapru ri
  for is_open in [true, false]:
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await frame.stilled
    let (side, structure) = (page.querySelector(".side").getBoundingClientRect(),
        page.getElementById("structure").getBoundingClientRect())
    expectThat not is_open or abs(structure.top.to(float) - side.top.to(float)) <= 2.0,
        "structure that opens beside card on phone comes into view; got `" &
        $structure.top.to(float) & "` for `" & $side.top.to(float) & "`"
    expectThat not frame.cutFramed, "card and structure on phone scroll as one"
    expectThat $frame.inheritedFramed == inherited, "structure changes no property that text " &
        "inherits, so browser styles no word anew; got `" & $frame.inheritedFramed & "` for `" &
        inherited & "`"

  # pa papri ne'i pa drata papri cu cpacu no notci be le jbobatke to `placeOpen` toi
  frame.contentWindow.thumbed(true)
  frame.contentWindow.focus()
  discard frame.contentDocument.getElementById("editor").blur()
  discard frame.contentDocument.getElementById("editor").focus()
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME / 2.0) == "", "sidebar of framed phone page " &
      "leaves half of view to keyboard while text has focus; got `" &
      frame.sideAmiss(0.0, HEIGHT_FRAME / 2.0) & "`"
  # le mlana na cenba pu lo nu pa nu samcu'a pa batke be vo'a cu mulno
  #   .i ki'u bo pa degji cu vimcu le cuxna pe le batke le selci'a pu lo nu samcu'a
  discard frame.contentDocument.getElementById("editor").blur()
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME / 2.0) == "", "sidebar keeps its place until tap " &
      "that takes focus from text ends; got `" & frame.sideAmiss(0.0, HEIGHT_FRAME / 2.0) & "`"
  discard frame.contentDocument.getElementById("editor").focus()
  await frame.stilled
  # pa fonxa poi se carna cu ponse pa drata traji ni clani
  frame.style.width = cstring(HEIGHT_PHONE)
  frame.style.height = cstring(WIDTH_PHONE)
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_TURNED / 2.0) == "", "sidebar of framed phone that " &
      "turns leaves half of new view to keyboard; got `" &
      frame.sideAmiss(0.0, HEIGHT_TURNED / 2.0) & "`"
  # le papri cu smadi le stuzi be le jbobatke
  #   .i se ki'u bo pa karda poi clani cu se viska ji'a cnita le se smadi
  expectThat frame.isCardAt(HEIGHT_TURNED / 2.0 + GAP_EDGE), "long card goes on below guessed " &
      "edge of keyboard, down to foot of sidebar"
  frame.style.width = cstring(WIDTH_PHONE)
  frame.style.height = cstring(HEIGHT_PHONE)
  await frame.stilled
  discard frame.contentDocument.getElementById("editor").blur()
  await frame.stilled
  # le bartu papri cu muvdu le papri ki'u pa jbobatke gi'e benji no notci to `cornerRead` toi
  #   .i pa nu pencu po'o cu cusku le ni ri muvdu
  frame.touchedFramed("touchstart", OFFSET_KEYED, OFFSET_KEYED + HEIGHT_HEAD_APP)
  discard frame.contentDocument.getElementById("editor").focus()
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME / 2.0) == "", "sidebar starts at top of frame " &
      "that nothing moved; got `" & frame.sideAmiss(0.0, HEIGHT_FRAME / 2.0) & "`"
  for (name, is_drag) in [(cstring("click"), false), ("touchend", true)]:
    let shift = if is_drag: OFFSET_KEYED / 2.0 else: OFFSET_KEYED
    frame.touchedFramed("touchstart", OFFSET_KEYED, OFFSET_KEYED + HEIGHT_HEAD_APP - shift)
    if is_drag:
      frame.touchedFramed("touchmove", OFFSET_KEYED, OFFSET_KEYED + HEIGHT_HEAD_APP - shift)
    let amiss = frame.sideAmiss(if is_drag: OFFSET_KEYED else: 0.0, HEIGHT_FRAME / 2.0)
    expectThat amiss == "", "card keeps its place until touch ends; got `" & amiss & "`"
    frame.touchedFramed(name, OFFSET_KEYED, OFFSET_KEYED + HEIGHT_HEAD_APP - shift)
    await frame.stilled
    expectThat frame.sideAmiss(shift, HEIGHT_FRAME / 2.0) == "" and
        abs(frame.cardTop - shift) <= MARGINS_MOST, "card stands in part of frame that keyboard " &
        "leaves in sight; got `" & frame.sideAmiss(shift, HEIGHT_FRAME / 2.0) & "`, `" &
        $frame.cardTop & "` for `" & $shift & "`"
  # re degji cu rinka lo nu barda pixra gi'e cusku lo jitfa stuzi to `cornerRead` toi
  #   .i pa degji cu go'i ji'a ca lo nu le papri ca'o se barda pixra
  let top_dragged = frame.cardTop
  for (x, fingers) in [(0.0, 2), (OFFSET_KEYED, 1)]:
    for name in [cstring("touchstart"), "touchmove", "touchend"]:
      frame.touchedFramed(name, OFFSET_KEYED, 2.0 * OFFSET_KEYED + HEIGHT_HEAD_APP, x, fingers)
    await frame.stilled
    for name in [cstring("touchstart"), "touchmove", "touchend"]:
      frame.touchedFramed(name, OFFSET_KEYED, OFFSET_KEYED / 2.0 + HEIGHT_HEAD_APP)
    await frame.stilled
    expectThat frame.cardTop == top_dragged, "card keeps its place after person enlarges page " &
        "by `" & $fingers & "` fingers; got `" & $frame.cardTop & "` for `" & $top_dragged & "`"
  # pa srera se tcidu cu catke no karda fi le bartu be le papri to `viewTop` toi
  for name in [cstring("touchstart"), "touchmove", "touchend"]:
    frame.touchedFramed(name, OFFSET_KEYED, -HEIGHT_FRAME)
  await frame.stilled
  expectThat frame.sideAmiss(HEIGHT_FRAME / 2.0, HEIGHT_FRAME / 2.0) == "", "card stays in frame " &
      "whatever a touch reads; got `" & frame.sideAmiss(HEIGHT_FRAME / 2.0, HEIGHT_FRAME / 2.0) &
      "`"
  # pa fonxa poi carna gi'e xruti cu morji le stuzi pe le pamoi ni ganra to `FITTING` toi
  for (width, height) in [(HEIGHT_PHONE, WIDTH_PHONE), (WIDTH_PHONE, HEIGHT_PHONE)]:
    frame.style.width = cstring(width)
    frame.style.height = cstring(height)
    await frame.stilled
    for name in [cstring("touchstart"), "touchmove", "touchend"]:
      frame.touchedFramed(name, OFFSET_KEYED, HEIGHT_HEAD_APP)
    await frame.stilled
  expectThat abs(frame.cardTop - OFFSET_KEYED) <= MARGINS_MOST and frame.sideAmiss(OFFSET_KEYED,
      HEIGHT_FRAME / 2.0) == "", "card of phone that turns and turns back stands in sight; got `" &
      frame.sideAmiss(OFFSET_KEYED, HEIGHT_FRAME / 2.0) & "`, `" & $frame.cardTop & "`"
  # le tricu poi ca kalri cu klama le gapru be le pagbu poi ca se viska
  for is_open in [true, false]:
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await frame.stilled
    let top = page.getElementById("structure").getBoundingClientRect().top.to(float)
    expectThat not is_open or abs(top - OFFSET_KEYED) <= 2.0, "structure that opens above " &
        "keyboard comes to top of part in sight; got `" & $top & "` for `" & $OFFSET_KEYED & "`"
  # pa dizlo valsi cu klama le pagbu poi ca se viska ca le gunka be le nu pencu to `revealed` toi
  #   .i ki'u bo le jbobatke cu kalri ba la'e di'u gi'e da'i muvdu le papri
  for shift in [0.0, OFFSET_KEYED]:
    page.getElementById("editor").keyed("Escape", "Escape", false, false)
    frame.scrolledFramed(0)
    await frame.stilled
    frame.touchedFramed("touchstart", OFFSET_KEYED, OFFSET_KEYED + HEIGHT_HEAD_APP - shift)
    let word_tapped = frame.wordLowFramed
    discard word_tapped.click()
    let place = word_tapped.getBoundingClientRect()
    expectThat place.top.to(float) >= shift and
        place.bottom.to(float) <= shift + HEIGHT_FRAME / 2.0, "low word comes above keyboard in " &
        "task of its tap; got `" & $place.top.to(float) & "` for `" & $shift & "`"
    await frame.stilled
  discard frame.contentDocument.getElementById("editor").blur()
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "", "sidebar takes whole height once text " &
      "loses focus; got `" & frame.sideAmiss(0.0, HEIGHT_FRAME) & "`"
  frame.contentWindow.thumbed(false)
  # le prenu cu barda pixra pa pagbu be le papri
  #   .i le mlana cu cpana le mulno papri gi'e muvdu kansa ri
  frame.contentWindow.zoomed(2.0)
  frame.contentWindow.viewLowered(HEIGHT_FRAME / 2.0, HEIGHT_FRAME / 2.0)
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "", "sidebar keeps its place on page while " &
      "person zooms in; got `" & frame.sideAmiss(0.0, HEIGHT_FRAME) & "`"
  frame.contentWindow.zoomed(1.0)
  frame.contentWindow.viewLowered(0.0, HEIGHT_FRAME)
  await frame.stilled
  # le cmene be ro stuzi cu gapru no drata valsi ne'i le cmalu mlana
  frame.drawnFramed(cstring(TEXT_NAMED))
  await frame.settledFramed
  discard frame.wordFramed("cuxna").click()
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "", "card of phone keeps each name of place " &
      "beside its meaning; got `" & frame.sideAmiss(0.0, HEIGHT_FRAME) & "`"
  frame.style.width = cstring(WIDTH_PHONE)
  ended "On phone, whole sidebar and chosen word stand above keyboard"

  # le linji poi gapru le se ciska cu cenba no ni clani gi'e katna no namcu to `#1920` toi
  #   .i da'i le linji cu cenba le ni clani be vo'a gi'e muvdu le se ciska
  #   .i no fonxa cu pixra pa kamju poi ganra li 15 gi'e muvdu le papri
  #   .i pa korbi be le tanxe cu jmina le ni ganra be ri
  page.documentElement.style.scrollbarWidth = cstring"none"
  frame.style.border = cstring"0"
  for width in WIDTHS_HEAD:
    for is_open in [false, true]:
      page.getElementById("editor").keyed("Escape", "Escape", false, false)
      frame.style.width = cstring(width)
      frame.drawnFramed(cstring(TEXT_RELATIVE))
      await frame.settledFramed
      if is_open: discard frame.wordFramed("melbi").click()
      await frame.stilled
      let state = width & (if is_open: " with" else: " without") & " sidebar"
      expectThat (page.querySelector(".side").offsetWidth.to(int) > 0) == is_open, "sidebar of " &
          state & " stands as test asks"
      expectThat is_open or page.querySelector(".brand").offsetWidth.to(int) > 1, "header of " &
          state & " shows name of page"
      for (problems, open, waiting) in COUNTS_HEAD:
        if is_open and ((width in WIDTHS_SCANT and problems == 9999) or (width ==
            WIDTHS_HEAD[0] and ($problems).len + ($open).len > LETTERS_NARROWEST)): continue
        frame.contentWindow.countsShown(problems, open, waiting)
        for caption in [none(Caption), some(Caption.Given)]:
          frame.contentWindow.noticeShown(if caption.isNone: cstring""
            else: cstring(CAPTIONS[caption.get][Language.English]))
          expectThat frame.headFramed == HEIGHT_HEAD and $frame.headAmissFramed == "",
              "header of " & state & " shows " & $(problems, open, waiting) & " whole" &
              (if caption.isSome: ", under a notice" else: "") & "; got `" &
              $frame.headAmissFramed & "`, `" & $frame.headFramed & "` px"
  page.documentElement.style.scrollbarWidth = cstring""
  frame.style.border = cstring""
  frame.style.width = cstring(WIDTH_PHONE)
  ended "Header keeps its height at each width, and shows each number whole"

  # le mlana cu stali le se viska ca lo nu le papri cu muvdu to `#1519` toi
  #   .i so'o samtci na jgari le se viska
  #   .i se ki'u bo le cipra cu sisti lo nu le samtci cu jgari
  page.documentElement.style.overflowAnchor = cstring"none"
  for width in [WIDTH_PHONE, WIDTH_WIDE, WIDTH_HALF, WIDTH_BESIDE]:
    frame.style.width = cstring(width)
    frame.drawnFramed(cstring(TEXT_RELATIVE & (" .i " & TEXT_RELATIVE).repeat(COUNT_BESIDE)))
    await frame.settledFramed
    expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) != "", "new text of " & width & " hides sidebar"
    let width_whole = page.querySelector("#editor").getBoundingClientRect().width.to(float)
    for (along, is_foot) in [(0.0, false), (0.5, false), (0.5, true), (1.0, false)]:
      frame.scrolledFramed(int(along * page.scrollingElement.scrollHeight.to(float)))
      await frame.stilled
      # pa nu kalri cu muvdu no valsi poi se cuxna
      #   .i pa valsi poi jibni le dizlo be le se viska cu go'i
      let word = frame.wordShownFramed
      if is_foot:
        frame.scrolledFramed(int(frame.scrollFramed + GAP_EDGE - HEIGHT_FRAME +
            word.getBoundingClientRect().bottom.to(float)))
        await frame.stilled
      let top_word = word.getBoundingClientRect().top.to(float)
      word.caretedFramed
      discard word.click()
      expectThat abs(word.getBoundingClientRect().top.to(float) - top_word) <= 1.0 or
          (along == 0.0 and word.getBoundingClientRect().top.to(float) < HEIGHT_FRAME),
          "word that opens sidebar keeps its line at " & width & "; got `" &
          $word.getBoundingClientRect().top.to(float) & "` for `" & $top_word & "`"
      # le mlana cu se jarco pu lo nu ro linji cu se katna to `placedLater` toi
      #   .i ki'u bo le nu katna cu bilga lo nu le skami cu ganra ro linji poi se viska
      let width_opened = page.querySelector("#editor").getBoundingClientRect().width.to(float)
      expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "" and width_opened == width_whole,
          "sidebar of " & width & " shows before text wraps beside it; got `" & $width_opened &
          "` px of `" & $width_whole & "`"
      # ro drata pagbu poi za'u re'u se pixra cu muvdu no valsi poi se cuxna ji'a
      let top_opened = word.getBoundingClientRect().top.to(float)
      await frame.stilled
      await frame.settledFramed
      expectThat abs(word.getBoundingClientRect().top.to(float) - top_opened) <= 1.0,
          "chosen word keeps its line at " & width & " while rest of text is drawn; got `" &
          $word.getBoundingClientRect().top.to(float) & "` for `" & $top_opened & "`"
      # pa drata valsi cu go'i va'o lo nu le mlana pu kalri
      if is_foot:
        # le samtci cu muvdu le papri re roi
        #   .i ki'u bo ro pagbu poi gapru le se viska cu ka'e banro ba le pamoi nu muvdu
        #   .i le samtci poi na jgari le se viska cu curmi lo nu ri catke le valsi
        let other = frame.wordShownFramed
        for _ in 0..<2:
          frame.scrolledFramed(int(frame.scrollFramed + GAP_EDGE - HEIGHT_FRAME +
              other.getBoundingClientRect().bottom.to(float)))
          await frame.stilled
          await frame.settledFramed
        let top_other = other.getBoundingClientRect().top.to(float)
        expectThat top_other in 0.0 .. HEIGHT_FRAME, "other word stands at foot of view at " &
            width & "; got `" & $top_other & "`"
        discard other.click()
        await frame.stilled
        expectThat other != word and abs(other.getBoundingClientRect().top.to(float) -
            top_other) <= 1.0, "word at foot of view keeps its line at " & width &
            " once chosen beside open sidebar; got `" &
            $other.getBoundingClientRect().top.to(float) & "` for `" & $top_other & "`"
        # pa valsi poi le linji pe le gapru be le papri cu mipri ke'a cu klama lo se viska
        #   .i pa nu ganlo cu muvdu le valsi ki'u lo nu ro linji cu se katna za'u re'u
        #   .i se ki'u bo le papri cu muvdu ba le nu ganlo
        if width == WIDTH_PHONE:
          discard other.click()
          # ro pagbu poi cnino pixra cu ka'e muvdu le valsi
          for _ in 0..<2:
            await frame.stilled
            await frame.settledFramed
            frame.scrolledFramed(int(frame.scrollFramed - GAP_EDGE +
                other.getBoundingClientRect().top.to(float)))
          await frame.stilled
          let
            head = page.querySelector(".bar").getBoundingClientRect().bottom.to(float)
            top_hidden = other.getBoundingClientRect().top.to(float)
          discard other.click()
          await frame.stilled
          expectThat top_hidden < head and other.getBoundingClientRect().top.to(float) >= head,
              "word that head of page covers comes into view once chosen; got `" &
              $other.getBoundingClientRect().top.to(float) & "` for `" & $top_hidden &
              "` under `" & $head & "`"
      expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "", "sidebar of " & width & " opens in " &
          "view; got `" & frame.sideAmiss(0.0, HEIGHT_FRAME) & "`"
      let side = page.querySelector(".side").getBoundingClientRect()
      expectThat page.querySelector("#editor").getBoundingClientRect().right.to(float) <=
          side.left.to(float) and frame.linesFramed[1] == 0,
          "text of " & width & " wraps beside sidebar"
      # le mlana poi vasru le tricu cu ganra zmadu ne'i ro korbi poi na cmalu
      if along == 0.5 and not is_foot:
        let entry = page.getElementById("editor")
        for is_deep in [true, false]:
          entry.keyed(cstring(codeFirst(Action.Structure)), "", true, false)
          await frame.stilled
          await frame.settledFramed
          let left_side = page.querySelector(".side").getBoundingClientRect().left.to(float)
          expectThat page.querySelector("#editor").getBoundingClientRect().right.to(float) <=
              left_side and
              (left_side < side.left.to(float)) == (is_deep and width != WIDTH_PHONE),
              "text of " & width & " wraps beside structure too; got `" & $left_side & "` for `" &
              $side.left.to(float) & "`"
          expectThat frame.sideShape == "", "sidebar of " & width & " with structure stands " &
              "beside header at whole height; got `" & $frame.sideShape & "`"
      for step in 0..COUNT_STEPS_SIDE:
        frame.scrolledFramed(int(step / COUNT_STEPS_SIDE *
            page.scrollingElement.scrollHeight.to(float)))
        await nextFrame()
        expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "", "sidebar of " & width & " stays in " &
            "view as page scrolls; got `" & frame.sideAmiss(0.0, HEIGHT_FRAME) & "`"
      page.getElementById("editor").keyed("Escape", "Escape", false, false)
      await frame.stilled
      await frame.settledFramed
      let width_after = page.querySelector("#editor").getBoundingClientRect().width.to(float)
      expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) != "" and width_after == width_whole and
          frame.linesFramed[1] == 0, "text of " & width & " takes whole width back once sidebar " &
          "hides; got `" & $width_after & "` px of `" & $width_whole & "`"
    # pa cnino selci'a cu se pixra pa roi po'o gi'e ganra le mulno se viska ca le pamoi pixra
    frame.scrolledFramed(0)
    await frame.stilled
    discard frame.wordShownFramed.click()
    await frame.stilled
    let width_beside = page.querySelector("#editor").getBoundingClientRect().width.to(float)
    frame.drawnFramed(cstring(TEXT_RELATIVE))
    let width_new = page.querySelector("#editor").getBoundingClientRect().width.to(float)
    expectThat width_beside < width_whole and width_new == width_whole, "new text of " & width &
        " takes whole width at once; got `" & $width_new & "` px of `" & $width_whole & "`"
  # ro cmene be ro linji poi vasru zo kei cu clani pa linji ta'i le mulno ni ganra be pa fonxa
  #   .i se ki'u bo da'i ro cmene poi se pixra pu lo nu katna cu muvdu zo kei to `namedLate` toi
  frame.style.width = cstring(WIDTH_PHONE)
  frame.drawnFramed(cstring(TEXT_RELATIVE & (" .i " & TEXT_RELATIVE).repeat(COUNT_BESIDE)))
  await frame.settledFramed
  frame.scrolledFramed(0)
  await frame.stilled
  let
    word_named = frame.wordFramed("kei")
    top_unnamed = word_named.getBoundingClientRect().top.to(float)
  discard word_named.click()
  let top_clicked = word_named.getBoundingClientRect().top.to(float)
  await frame.stilled
  await frame.settledFramed
  let top_named = word_named.getBoundingClientRect().top.to(float)
  expectThat abs(top_clicked - top_unnamed) <= 1.0 and abs(top_named - top_unnamed) <= 1.0,
      "names of links move no chosen word; got `" & $top_clicked & "`, then `" & $top_named &
      "` for `" & $top_unnamed & "`"
  # va'o lo nu ro linji cu jarco le klesi be vo'a po'o kei ro cmene cu klama gi'e cliva kansa le
  #     mlana
  #   .i pa drata zukte ka'e fasnu pu le nu katna gi'e fanta ri
  let entry = page.getElementById("editor")
  entry.keyed(cstring(codeFirst(Action.Names)), "", true, false)
  entry.keyed("Escape", "Escape", false, false)
  await frame.stilled
  await frame.settledFramed
  let names_none = frame.namesFramed
  discard frame.wordFramed("kei").click()
  await frame.stilled
  let names_chosen = frame.namesFramed
  entry.keyed("Escape", "Escape", false, false)
  await frame.stilled
  let names_closed = frame.namesFramed
  discard frame.wordFramed("kei").click()
  entry.keyed(cstring(codeFirst(Action.Lines)), "", true, false)
  await frame.stilled
  let names_uncut = frame.namesFramed
  expectThat names_none == 0 and names_chosen > 0 and names_closed == 0 and names_uncut > 0,
      "names of links come and go with chosen word, also where text no longer wraps; got `" &
      $[names_none, names_chosen, names_closed, names_uncut] & "`"
  for action in [Action.Lines, Action.Names]:
    entry.keyed(cstring(codeFirst(action)), "", true, false)
  entry.keyed("Escape", "Escape", false, false)
  await frame.stilled
  # ro linji cu banro ca lo nu le mlana cu ganlo gi'e jarco ro pagbu poi pu gapru le se viska
  frame.drawnFramed(cstring((TEXT_SHORT & "\n\n").repeat(COUNT_ABOVE)))
  for _ in 0..<2:
    await frame.settledFramed
    frame.scrolledFramed(int(0.5 * page.scrollingElement.scrollHeight.to(float)))
    await frame.stilled
  discard frame.wordShownFramed.click()
  await frame.stilled
  await frame.settledFramed
  frame.blanksWatched
  entry.keyed("Escape", "Escape", false, false)
  await frame.stilled
  let blanks = frame.blanksSeen
  expectThat blanks == 0, "text that takes whole width back draws each part in view at once; " &
      "got `" & $blanks & "` blank parts"
  ended "Sidebar opens with chosen word alone, stays in view as page scrolls, and moves no " &
      "chosen word"

  # pa cmene pe pa linji cu kalri ja ganlo pa ni gapru be pa pagbu
  #   .i se ki'u bo pa nu cuxna cu cenba le ni clani be le pagbu be le pu se cuxna .e le ca se cuxna
  let width_was = frame.style.width.to(cstring)
  frame.style.width = cstring(WIDTH_WIDE)
  frame.drawnFramed(cstring(TEXT_RELATIVE & (" .i " & TEXT_RELATIVE).repeat(COUNT_BESIDE)))
  await frame.settledFramed
  for _ in 0..<2:
    frame.scrolledFramed(int(0.5 * page.scrollingElement.scrollHeight.to(float)))
    await frame.stilled
    await frame.settledFramed
  discard frame.wordShownFramed("viska").click()
  await frame.stilled
  await frame.settledFramed
  var count_rowed = 0  # ro nu cuxna poi pa ni clani cu cenba ca ke'a
  for text in WORDS_ROWED:
    let word = frame.wordShownFramed(cstring(text))
    word.caretedFramed
    let (top, heights) = (word.getBoundingClientRect().top.to(float), frame.heightsFramed)
    discard word.click()
    if frame.heightsFramed != heights: inc count_rowed
    let top_clicked = word.getBoundingClientRect().top.to(float)
    await nextFrame()
    expectThat abs(top_clicked - top) <= 1.0 and
        abs(word.getBoundingClientRect().top.to(float) - top) <= 1.0, "word `" &
        text & "` keeps its line once chosen beside open sidebar; got `" &
        $top_clicked & "`, then `" & $word.getBoundingClientRect().top.to(float) & "` for `" &
        $top & "`"
  expectThat count_rowed == WORDS_ROWED.len, "row of name opens or closes as person chooses " &
      "each word; got `" & $count_rowed & "` changes at `" & $WORDS_ROWED.len & "` words"
  page.getElementById("editor").keyed("Escape", "Escape", false, false)
  await frame.stilled
  frame.style.width = width_was
  ended "Each word keeps its line once person chooses it beside open sidebar"

  # pa valsi poi le linji pe le gapru be le papri cu mipri ke'a cu klama lo se viska gi'e stali
  #   .i ro pagbu poi se pixra ba le nu muvdu cu galfi le ni clani be le papri
  #   .i se ki'u bo ro ju'agri cu simxu lo ka frica
  frame.style.width = cstring(WIDTH_PHONE)
  frame.drawnFramed(cstring(TEXT_UNEVEN))
  await frame.settledFramed
  for along in PLACES_REVEALED:
    for _ in 0..<2:
      frame.scrolledFramed(int(along * page.scrollingElement.scrollHeight.to(float)))
      await frame.stilled
      await frame.settledFramed
    let word = frame.wordShownFramed
    for _ in 0..<2:
      frame.scrolledFramed(int(frame.scrollFramed - GAP_EDGE +
          word.getBoundingClientRect().top.to(float)))
      await frame.stilled
      await frame.settledFramed
    var tops = @[word.getBoundingClientRect().top.to(float)]
    for _ in 0..<2:
      discard word.click()
      await frame.stilled
      await frame.settledFramed
      await frame.stilled
      tops.add word.getBoundingClientRect().top.to(float)
    let head = page.querySelector(".bar").getBoundingClientRect().bottom.to(float)
    expectThat tops[0] < head and tops[1] in head .. REVEAL_TOP + 1.0 and
        abs(tops[2] - tops[1]) <= 1.0, "word that head of phone covers comes to `" & $REVEAL_TOP &
        "` px once chosen, and stays as sidebar closes, at `" & $along & "` of text; got `" &
        $tops & "` under `" & $head & "`"
  frame.style.width = width_was
  ended "Word that head of phone covers comes into view once chosen, and stays there"

  # le pamoi karda cu mipri le selci'a poi ctuca lo nu cuxna gi'e se cnita le se ciska
  #   .i da'i le papri cu tordu binxo gi'e muvdu le valsi poi le prenu cu pencu ke'a
  #   .i ji'a da'i le nu ganlo cu muvdu le papri le krasi ki'u lo nu no da pu punji le korbi
  #   .i le selci'a cu cliva pa roi po'o
  #   .i se ki'u bo ro ni ganra cu nitcu pa cnino papri
  for width in [WIDTH_PHONE, WIDTH_WIDE]:
    let fresh = DOCUMENT.createElement("iframe")
    fresh.style.width = cstring(width)
    fresh.style.height = cstring(HEIGHT_PHONE)
    fresh.src = cstring("/")
    DOCUMENT.body.append(fresh)
    await fresh.settledFramed
    fresh.drawnFramed(cstring((TEXT_RELATIVE & "\n\n").repeat(COUNT_BESIDE) & TEXT_LAST))
    await fresh.settledFramed
    for _ in 0..<2:
      fresh.scrolledFramed(fresh.contentDocument.scrollingElement.scrollHeight.to(int))
      await fresh.stilled
      await fresh.settledFramed
    let
      word = fresh.wordFramed(cstring(TEXT_LAST.splitWhitespace[0]))
      start = fresh.contentDocument.getElementById("start")
      (top, is_taught) = (word.getBoundingClientRect().top.to(float),
          start.isSeen)
    expectThat is_taught and top > 0, "fresh page of " & width & " teaches how to choose word, " &
        "and shows its last words; got `" & $is_taught & "`, `" & $top & "`"
    var tops = @[top]
    for is_open in [true, false]:
      if is_open: discard word.click()
      else: fresh.contentDocument.getElementById("editor").keyed("Escape", "Escape", false, false)
      await fresh.stilled
      await fresh.settledFramed
      tops.add word.getBoundingClientRect().top.to(float)
    expectThat not start.isSeen and abs(tops[1] - top) <= 1.0 and
        abs(tops[2] - top) <= 1.0, "word at foot of page of " & width & " stays as its first " &
        "card opens and closes; got `" & $tops & "`"
    fresh.remove()
  ended "First card of fresh page moves no word at foot of page, as it opens or as it closes"

  # pa pagbu be pa clani linji cu se viska
  #   .i ku'i le pamoi valsi be le linji cu darno
  #   .i da'i le papri cu muvdu fi le pamoi valsi gi'e cliva le stuzi poi le prenu cu pencu ke'a
  frame.style.width = cstring(WIDTH_PHONE)
  frame.drawnFramed(cstring(TEXT_WIDE))
  await frame.settledFramed
  for _ in 0..<2:
    frame.scrolledFramed(int(0.5 * page.scrollingElement.scrollHeight.to(float)))
    await frame.stilled
    await frame.settledFramed
  let piece = frame.pieceFarFramed
  expectThat not piece.isNull, "phone shows piece of bar whose first word is out of view"
  if not piece.isNull:
    let word = piece.closest(".col").querySelector(".w")
    var tops = @[word.getBoundingClientRect().top.to(float)]
    for is_open in [true, false]:
      if is_open: discard piece.click()
      else: page.getElementById("editor").keyed("Escape", "Escape", false, false)
      await frame.stilled
      await frame.settledFramed
      tops.add word.getBoundingClientRect().top.to(float)
      expectThat (page.querySelector(".side").offsetWidth.to(int) > 0) == is_open,
          "press on piece of long bar opens its card, and Esc closes it"
    expectThat abs(tops[1] - tops[0]) <= 1.0 and abs(tops[2] - tops[0]) <= 1.0,
        "pressed piece of long bar keeps its place as card opens and closes; got `" & $tops & "`"
  frame.style.width = width_was
  ended "Press on far piece of long bar leaves that piece under finger, and never shows first word"

  # pa valsi poi se cuxna gi'e se viska cu stali le se viska ca ro nu cenba le ni ganra
  #   .i pa valsi poi le prenu cu cliva ke'a cu xruti no le se viska
  proc topChosen(): float =
    ## le gapru be le pamoi valsi poi se cuxna .a `NaN`
    let node = page.querySelector("#editor .w.hl")
    if node.isNull: NaN else: node.getBoundingClientRect().top.to(float)
  frame.drawnFramed(cstring((TEXT_WRAPPED & "\n\n").repeat(COUNT_ABOVE)))
  await frame.settledFramed
  for _ in 0..<2:
    frame.scrolledFramed(int(0.5 * page.scrollingElement.scrollHeight.to(float)))
    await frame.stilled
    await frame.settledFramed
  let word_kept = frame.wordShownFramed
  word_kept.caretedFramed
  discard word_kept.click()
  await frame.stilled
  # ca le remoi nu cuxna no nu muvdu cu fasnu
  #   .i se ki'u bo `placedNow` po'o cu ralte le gapru be le valsi
  discard word_kept.wordBeside.click()
  await frame.stilled
  # pa danre cu sisti lo nu jgari le linji pe le korbi to `caretHeld` toi
  page.getElementById("palette-open").keyed("ShiftLeft", "Shift", false, false)
  let top_before = topChosen()
  for width in [WIDTH_WIDE, WIDTH_PHONE, WIDTH_BESIDE]:
    frame.style.width = cstring(width)
    await frame.stilled
    await frame.settledFramed
    await frame.stilled
    expectThat abs(topChosen() - top_before) <= 1.0, "chosen word keeps its line as window goes " &
        "to " & width & "; got `" & $topChosen() & "` for `" & $top_before & "`"
  # pa drata bangu cu galfi ro cmene gi'e ganlo no roi le mlana to `renamed` toi
  for _ in 0..<2:
    frame.closesWatched
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Speech)), "", true, false)
    let closes = frame.closesCounted
    expectThat closes == 0, "sidebar stays open while names change language, so text wraps once; " &
        "got `" & $closes & "` closes"
    await frame.stilled
    await frame.settledFramed
    await frame.stilled
    expectThat abs(topChosen() - top_before) <= 1.0, "chosen word keeps its line as names change " &
        "language; got `" & $topChosen() & "` for `" & $top_before & "`"
  # pa drata zukte cu fasnu pu lo nu `placedNow` cu gunka
  #   .i le valsi poi ca se cuxna cu stali va'o lo nu le bangu cu cenba
  #   .i le valsi poi ca se cuxna na klama le linji be le valsi poi pu se cuxna
  page.getElementById("editor").keyed("Escape", "Escape", false, false)
  await frame.stilled
  await frame.settledFramed
  let
    word_quick = frame.wordShownFramed
    top_quick = word_quick.getBoundingClientRect().top.to(float)
  discard word_quick.click()
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Speech)), "", true, false)
  await frame.stilled
  await frame.settledFramed
  await frame.stilled
  expectThat abs(topChosen() - top_quick) <= 1.0, "word chosen right before change of language " &
      "keeps its line; got `" & $topChosen() & "` for `" & $top_quick & "`"
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Speech)), "", true, false)
  await frame.stilled
  await frame.settledFramed
  let
    word_low = frame.wordLowFramed
    top_left = topChosen()
  discard word_low.click()
  frame.style.width = cstring(WIDTH_HALF)
  await frame.stilled
  let top_low = word_low.getBoundingClientRect().top.to(float)
  expectThat abs(top_low - top_left) > 1.0, "new width right after choice moves word to no line " &
      "of word that person left; got `" & $top_low & "` for `" & $top_left & "`"
  # le valsi cu jibni le dizlo be le se viska gi'e na se viska
  #   .i ki'u bo le papri cu vimcu le pixra be pa valsi poi darno ke'a
  frame.style.width = cstring(WIDTH_PHONE)
  await frame.stilled
  await frame.settledFramed
  for _ in 0..<2:
    frame.scrolledFramed(int(frame.scrollFramed + topChosen() - HEIGHT_FRAME - GAP_EDGE))
    await frame.stilled
    await frame.settledFramed
  let scroll_left = frame.scrollFramed
  expectThat topChosen() > HEIGHT_FRAME, "chosen word stands under view; got `" & $topChosen() & "`"
  for height in [HEIGHT_KEYED, HEIGHT_FRAME]:
    frame.contentWindow.viewLowered(0.0, height)
    await frame.stilled
    expectThat frame.scrollFramed == scroll_left, "keyboard moves no page that person scrolled " &
        "away from chosen word; got `" & $frame.scrollFramed & "` for `" & $scroll_left & "`"
  frame.style.width = cstring(WIDTH_HALF)
  await frame.stilled
  expectThat frame.scrollFramed == scroll_left, "new width moves no page that person scrolled " &
      "away from chosen word; got `" & $frame.scrollFramed & "` for `" & $scroll_left & "`"
  frame.style.width = cstring(WIDTH_BESIDE)
  # pa clani karda cu se muvdu ne'i pa tordu mlana
  frame.style.height = cstring(HEIGHT_LOW)
  await frame.stilled
  expectThat not frame.cutFramed, "tall card scrolls in window of " & HEIGHT_LOW
  frame.style.height = cstring(HEIGHT_PHONE)
  await frame.stilled
  ended "Chosen word in view keeps its line as window changes, and word out of view moves no page"

  # pa nu cuxna pa se jarco cu muvdu no linji poi le prenu cu catlu ke'a to `#1948` toi
  #   .i ri du le linji pe le korbi .a le pamoi linji va'o lo nu le korbi na se viska
  #   .i le liste be lo se zukte cu cpana le papri gi'e muvdu no da
  frame.drawnFramed(cstring((TEXT_WRAPPED & "\n\n").repeat(COUNT_ABOVE)))
  await frame.settledFramed
  for is_caret in [true, false]:
    for _ in 0..<2:
      frame.scrolledFramed(int((if is_caret: 0.5 else: 0.25) *
          page.scrollingElement.scrollHeight.to(float)))
      await frame.stilled
      await frame.settledFramed
    if is_caret: frame.wordShownFramed.caretedFramed
    # pa linji cu stali ze'a ro nu cuxna
    #   .i ki'u bo pa drata linji cu ka'e gapru ri ba pa nu cuxna gi'e se ki'u bo pamoi
    let
      high = frame.wordHighFramed
      top_was = if is_caret: frame.caretLineFramed else: frame.wordHighTop(high)
    for (action, way) in OPTIONS_LINE:
      for is_on in [true, false]:
        # pa danre cu sisti lo nu jgari le pu linji
        page.getElementById("palette-open").keyed("ShiftLeft", "Shift", false, false)
        if way.len == 0:
          page.getElementById("editor").keyed(cstring(codeFirst(action)), "", true, false)
        else:
          discard page.getElementById("palette-open").click()
          discard page.querySelector(cstring(way)).click()
          page.getElementById("palette-input").keyed("Escape", "Escape", false, false)
        await frame.stilled
        await frame.settledFramed
        await frame.stilled
        let top_now = if is_caret: frame.caretLineFramed else: frame.wordHighTop(high)
        expectThat abs(top_now - top_was) <= 1.0, $action & " by " &
            (if way.len == 0: "key" else: "menu") & " keeps line of " &
            (if is_caret: "caret" else: "first word in view") & "; got `" & $top_now & "` for `" &
            $top_was & "`"
  # le linji cu stali ji'a va'o lo nu ri zvati le fanmo be le papri
  #   .i pa linji poi le gapru be le papri .a le dizlo be ri cu mipri ke'a na se jgari
  #   .i ca le gunka be le nu cuxna le papri cu pixra ro pagbu poi se viska .e no pagbu poi darno
  for (name, width, along, top, is_careted) in PLACES_LINE:
    frame.style.width = cstring(width)
    page.getElementById("editor").keyed("Escape", "Escape", false, false)
    # ro ju'agri poi simxu lo ka frica cu ponse lo namcu poi na mulno
    #   .i ca la'e di'u le samtci cu muvdu le se viska ta'i vo'a to `caretReleased` toi
    let anchor = if width == WIDTH_PHONE: "auto" else: "none"
    page.documentElement.style.overflowAnchor = cstring(anchor)
    frame.drawnFramed(if width == WIDTH_PHONE: cstring(TEXT_APART)
      else: cstring((TEXT_WRAPPED & "\n\n").repeat(COUNT_ABOVE)))
    for _ in 0..<3:
      await frame.stilled
      await frame.settledFramed
      frame.scrolledFramed(int(along * page.scrollingElement.scrollHeight.to(float)))
    await frame.stilled
    if is_careted: frame.wordShownFramed.caretedFramed else: frame.caretFreedFramed
    let
      is_caret = is_careted and top.isNaN
      top_caret = frame.caretLineFramed
      high_first = frame.wordHighFramed
      top_first = frame.wordHighTop(high_first)
    for action in [Action.Bars, Action.Names, Action.Structure]:
      for is_on in [true, false]:
        # pa nu cuxna cu ka'e jarco le korbi za'u re'u
        #   .i se ki'u bo ro nu cuxna cu cfari lo nu le korbi cu zvati le stuzi be vo'a
        page.getElementById("palette-open").keyed("ShiftLeft", "Shift", false, false)
        if not top.isNaN:
          # ro pagbu poi se pixra ba lo nu muvdu cu ka'e muvdu le linji
          for _ in 0..<WAIT_PLACED:
            if abs(frame.caretLineFramed - top) <= 1.0: break
            frame.scrolledFramed(int(frame.scrollFramed + frame.caretLineFramed - top))
            await frame.stilled
            await frame.settledFramed
            await frame.stilled
          expectThat abs(frame.caretLineFramed - top) <= 1.0, "caret stands where test puts it; " &
              "got `" & $frame.caretLineFramed & "` for `" & $top & "`"
        let
          high = if is_careted: frame.wordHighFramed else: high_first
          top_was = if is_caret: top_caret elif is_careted: frame.wordHighTop(high) else: top_first
        frame.partsMarkedFramed
        page.getElementById("editor").keyed(cstring(codeFirst(action)), "", true, false)
        let parts = frame.partsAmissFramed
        expectThat action == Action.Structure or parts == @[0, 0, 0], $action & " draws each " &
            "part in view and none far from it in its own task, with " & name & "; got `" &
            $parts & "`"
        # le samtci cu muvdu le se viska `1 px` ze'a lo nu lo pagbu ca'o pixra
        if width == WIDTH_PHONE:
          await nextFrame()
          frame.scrolledFramed(int(frame.scrollFramed) - 1)
        await frame.stilled
        await frame.settledFramed
        await frame.stilled
        let top_now = if is_caret: frame.caretLineFramed else: frame.wordHighTop(high)
        expectThat abs(top_now - top_was) <= 1.0, $action & " keeps line of " & name & "; got `" &
            $top_now & "` for `" & $top_was & "`"

  # le prenu cu muvdu le papri le fanmo ca lo nu cuxna
  #   .i le samtci na pu cusku lo du'u le romoi girzu cu jibni
  frame.style.width = cstring(WIDTH_BESIDE)
  for action in [Action.Bars, Action.Names]:
    for is_on in [true, false]:
      frame.drawnFramed(cstring(TEXT_UNEVEN))
      frame.scrolledFramed(0)
      await frame.stilled
      await frame.settledFramed
      frame.caretLastFramed
      frame.scrolledFramed(page.scrollingElement.scrollHeight.to(int))
      frame.partsMarkedFramed
      page.getElementById("editor").keyed(cstring(codeFirst(action)), "", true, false)
      let parts = frame.partsAmissFramed
      expectThat parts[0] == 0 and parts[1] <= PARTS_FAR_MOST and parts[2] == 0, $action &
          " draws parts near view alone in task of jump to end; got `" & $parts & "`"

  page.documentElement.style.overflowAnchor = cstring"none"

  # le korbi poi zvati le se cuxna cu lidne le pamoi valsi be ri
  frame.style.width = cstring(WIDTH_PHONE)
  page.getElementById("editor").keyed("Escape", "Escape", false, false)
  frame.drawnFramed(cstring((TEXT_RELATIVE & "\n\n").repeat(COUNT_ABOVE)))
  await frame.settledFramed
  for _ in 0..<2:
    frame.scrolledFramed(int(0.5 * page.scrollingElement.scrollHeight.to(float)))
    await frame.stilled
    await frame.settledFramed
  # pa se viska cu ka'e vasru no me zo viska ki'u lo nu le ni pa linji cu ganra cu jdice ke'a
  for _ in 0..<WAIT_PLACED:
    if not frame.wordShownFramed("viska").isNil: break
    frame.scrolledFramed(int(frame.scrollFramed - 0.3 * HEIGHT_FRAME))
    await frame.stilled
    await frame.settledFramed
  let word_inner = frame.wordShownFramed("viska")
  word_inner.caretedFramed
  discard word_inner.click()
  await frame.stilled
  for _ in 0..<COUNT_WIDER:
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Wider)), "", true, false)
    await frame.stilled
  let
    top_part = topChosen()
    top_inner = frame.caretLineFramed
  expectThat top_part + GAP_EDGE < top_inner and top_inner < HEIGHT_FRAME, "part that person " &
      "chose starts over line of caret; got `" & $top_part & "` for `" & $top_inner & "`"
  for action in [Action.Bars, Action.Names]:
    for is_on in [true, false]:
      page.getElementById("palette-open").keyed("ShiftLeft", "Shift", false, false)
      page.getElementById("editor").keyed(cstring(codeFirst(action)), "", true, false)
      await frame.stilled
      await frame.settledFramed
      await frame.stilled
      expectThat abs(frame.caretLineFramed - top_inner) <= 1.0, $action & " keeps line of caret " &
          "in part that person chose; got `" & $frame.caretLineFramed & "` for `" & $top_inner & "`"
  frame.style.width = cstring(WIDTH_BESIDE)
  page.getElementById("editor").keyed("Escape", "Escape", false, false)
  ended "Each option keeps line of caret in its place on screen, or first line where caret is " &
      "out of view"

  # pa nu cenba le ni ganra cu merli no pagbu poi ro linji be ke'a cu stali to `isSteady` toi
  #   .i ku'i ro tanxe .e ro cmene cu zvati le stuzi poi pa cnino pixra da'i cu punji ri ke'a
  frame.style.width = cstring(WIDTHS_STEADY[0])
  frame.drawnFramed(cstring(TEXT_STEADY))
  await frame.settledFramed
  await frame.stilled
  for width in WIDTHS_STEADY[1 .. ^1]:
    let places = frame.unitsPlacedFramed
    frame.readsWatchedFramed
    frame.style.width = cstring(width)
    await frame.stilled
    await frame.settledFramed
    let
      (read, state) = (frame.unitsReadFramed, frame.stateFramed)
      moved = frame.unitsPlacedFramed.filterIt(it notin places).mapIt(it[0])
    expectThat read.len == moved.len and read.allIt(it in moved), "width of " & width &
        " measures sentences whose words move alone; got `" & $read & "` for `" & $moved & "`"
    frame.drawnFramed(cstring(TEXT_STEADY))
    await frame.stilled
    await frame.settledFramed
    expectThat state.len > 0 and state == frame.stateFramed, "each bar and name at width of " &
        width & " stands where fresh draw puts it"
  # le papri na tcidu le stuzi be pa selci'a poi no valsi cu zvati ke'a
  #   .i se ki'u bo ri merli pa jufra poi vasru pa clani kunti selci'a ca ro nu cenba
  frame.style.width = cstring(WIDTHS_BARE[0])
  frame.drawnFramed(cstring(TEXT_BARE))
  await frame.stilled
  await frame.settledFramed
  frame.style.width = cstring(WIDTHS_BARE[1])
  await frame.stilled
  await frame.settledFramed
  let state_bare = frame.stateFramed
  frame.drawnFramed(cstring(TEXT_BARE))
  await frame.stilled
  await frame.settledFramed
  expectThat state_bare.len > 0 and state_bare == frame.stateFramed, "each bar and name after " &
      "long run of spaces stands where fresh draw puts it"
  ended "Change of width measures no sentence whose lines stay, and bars stand as in fresh draw"

  # le fanmo be pa linji .e le krasi be le bavla'i linji cu du pa stuzi
  #   .i le liste be lo se zukte cu xruti le korbi le linji poi ri zvati ke'a pu lo nu kalri
  #       to `returned` toi
  frame.drawnFramed(cstring((TEXT_WRAPPED & "\n\n").repeat(COUNT_RETURNED)))
  await frame.settledFramed
  frame.scrolledFramed(int(0.5 * page.scrollingElement.scrollHeight.to(float)))
  await frame.stilled
  await frame.settledFramed
  for way in ["#set-bars", "#set-glosses"]:
    for is_on in [true, false]:
      let word = frame.wordFirstFramed
      expectThat not word.isNull, "text holds wrapped line for " & way
      if word.isNull: break
      word.caretedFramed
      await nextFrame()  # le papri cu cpacu le korbi ca `selectionchange`
      let (top_was, text_was) = (frame.caretLineFramed, $word.textContent.to(cstring))
      discard page.getElementById("palette-open").click()
      discard page.querySelector(cstring(way)).click()
      page.getElementById("palette-input").keyed("Escape", "Escape", false, false)
      await frame.stilled
      await frame.settledFramed
      await frame.stilled
      expectThat abs(frame.caretLineFramed - top_was) <= 1.0, way & " by menu leaves caret in " &
          "line that `" & text_was & "` starts; got `" & $frame.caretLineFramed & "` for `" &
          $top_was & "`"
  ended "Menu returns caret to start of wrapped line, and not to end of line above it"

  # le samtci cu pixra le korbi bu'u le valsi poi cfari pa linji to `#2273` toi
  #   .i da'i le samtci cu pixra ri bu'u le kunti lerfu poi lidne le valsi gi'e fanmo le linji poi
  #       gapru
  let first = frame.wordFirstFramed
  expectThat not first.isNull, "text holds wrapped line for caret"
  if not first.isNull:
    let
      top_first = first.getBoundingClientRect().top.to(float)
      text_first = $first.textContent.to(cstring)
    first.caretedFramed
    expectThat abs(frame.caretDrawnFramed - top_first) <= 1.0, "browser draws caret in line that " &
        "`" & text_first & "` starts; got `" & $frame.caretDrawnFramed & "` for `" & $top_first &
        "`"
    discard page.defaultView.getSelection().collapse(first.firstChild, 1)
    page.getElementById("editor").keyed("Home", "Home", false, false)
    expectThat page.defaultView.getSelection().focusOffset.to(int) == 0 and
        abs(frame.caretDrawnFramed - top_first) <= 1.0, "`Home` draws caret in line that `" &
        text_first & "` starts; got `" & $frame.caretDrawnFramed & "` for `" & $top_first & "`"
    # le batke po'u `→` cu muvdu le korbi le krasi be le bavla'i linji ba lo nu ri bapli fi pa
    #     kunti lerfu
    let
      words = frame.wordsDrawn
      before = words[words.find(first) - 1]
    discard page.defaultView.getSelection().collapse(before.firstChild,
        before.firstChild.length)
    page.getElementById("editor").keyed("ArrowRight", "ArrowRight", false, false)
    expectThat abs(frame.caretDrawnFramed - top_first) <= 1.0, "`→` over space at end of line " &
        "draws caret in line that `" & text_first & "` starts; got `" & $frame.caretDrawnFramed &
        "` for `" & $top_first & "`"
  ended "Caret at start of wrapped line is drawn in that line, and not at end of line above it"

  # pa nu cuxna pa se jarco cu zbasu no valsi gi'e basti no valsi to `switched` toi
  #   .i le papri cu muvdu le se viska ca lo nu le cnino selci'a cu tordu le pu selci'a
  frame.drawnFramed(cstring(TEXT_RELATIVE))
  await frame.stilled
  await frame.settledFramed
  let (words_kept, pieces_kept) = (frame.wordsDrawn, frame.piecesDrawn)
  expectThat words_kept.len > 0 and pieces_kept[0] > 0 and pieces_kept[0] == pieces_kept[1],
      "each line of bar is one element; got `" & $pieces_kept[0] & "` elements for `" &
      $pieces_kept[1] & "` lines"
  for action in [Action.Bars, Action.Glosses, Action.Classes, Action.Colours]:
    for is_first in [true, false]:
      page.getElementById("editor").keyed(cstring(codeFirst(action)), "", true, false)
      let words_now = frame.wordsDrawn
      expectThat words_now == words_kept, $action & " keeps element of each word; got `" &
          $words_now.countIt(it notin words_kept) & "` new of `" & $words_kept.len & "`"
      await frame.stilled
      await frame.settledFramed
  expectThat frame.piecesDrawn == pieces_kept, "option that is set back leaves each bar as it " &
      "was; got `" & $frame.piecesDrawn & "` for `" & $pieces_kept & "`"
  ended "Option keeps element of each word, and each line of bar is one element"

  # pa nu cuxna cu galfi le pagbu poi vasru le linji poi se jgari ca le gunka be vo'a
  #   .i ro drata pagbu poi se viska cu jarco le pu se jarco ze'a lo nu ri denpa to `relooked` toi
  #   .i pa pagbu po'o cu cenba ca pa gunka ki'u lo nu le junla be le cipra cu muvdu
  frame.drawnFramed(cstring((TEXT_RELATIVE & "\n\n").repeat(COUNT_ABOVE)))
  for _ in 0..<3:
    await frame.stilled
    await frame.settledFramed
    frame.scrolledFramed(int(0.5 * page.scrollingElement.scrollHeight.to(float)))
  await frame.stilled
  await frame.settledFramed
  frame.wordShownFramed.caretedFramed
  for (action, class_name) in [(Action.Bars, "no-bars"), (Action.Glosses, "no-english"),
      (Action.Classes, "no-gloss")]:
    for is_first in [true, false]:
      frame.partsMarkedFramed
      let was = frame.looksFramed(cstring(class_name))
      expectThat was[was[3]] >= COUNT_LOOKED_LEAST and was[1 - was[3]] == 0, "each part in view " &
          "has one look before " & $action & "; got `" & $was & "`"
      let top_was = frame.caretLineFramed
      frame.clockSteppedFramed(MS_LOOKED_FRAME)
      page.getElementById("editor").keyed(cstring(codeFirst(action)), "", true, false)
      # pa bavla'i nu danre cu sisti lo nu jgari le linji pu lo nu ro pagbu cu cenba
      page.getElementById("palette-open").keyed("ShiftLeft", "Shift", false, false)
      var
        seen = frame.looksFramed(cstring(class_name))
        frames = 0
      let now = 1 - was[3]
      expectThat seen[3] == now and seen[now] == 1 and seen[was[3]] > 0 and seen[2] == 0,
          $action & " changes part of caret alone in task of press, and empties no part; got `" &
          $seen & "`"
      while seen[was[3]] > 0 and frames < FRAMES_LOOKED:
        await nextFrame()
        seen = frame.looksFramed(cstring(class_name))
        inc frames
        expectThat seen[2] == 0, "part that waits for look of " & $action & " shows old one; " &
            "got `" & $seen & "` in frame `" & $frames & "`"
        expectThat abs(frame.caretLineFramed - top_was) <= 1.0, "line of caret stays as later " &
            "part takes look of " & $action & "; got `" & $frame.caretLineFramed & "` for `" &
            $top_was & "` in frame `" & $frames & "`"
      expectThat seen[was[3]] == 0, "each part in view takes look of " & $action & " within `" &
          $FRAMES_LOOKED & "` frames; got `" & $seen & "`"
      frame.clockFreedFramed
      await frame.stilled
      await frame.settledFramed
  ended "Option changes part of held line in task of its key, and each other part in view after it"

  # pa cnino bangu .a pa cnino klesi be ro cmene cu galfi ro cmene po'o to `renamed` toi
  #   .i ro valsi cu stali le dacti be vo'a
  #   .i ro pagbu cu cenba ta'i le mintu porsi
  frame.wordShownFramed.caretedFramed
  for action in [Action.Names, Action.Speech]:
    for is_first in [true, false]:
      frame.partsMarkedFramed
      let (words_was, names_was) = (frame.wordsDrawn, frame.namesSeenFramed)
      frame.clockSteppedFramed(MS_LOOKED_FRAME)
      page.getElementById("editor").keyed(cstring(codeFirst(action)), "", true, false)
      let names_now = frame.namesSeenFramed
      expectThat names_now[0] != names_was[0] and names_now.len > 1 and
          names_now[1..^1].allIt(it in names_was), $action & " names part of caret alone in task " &
          "of press; got `" & $names_now & "` for `" & $names_was & "`"
      frame.clockFreedFramed
      await frame.stilled
      await frame.settledFramed
      let names_after = frame.namesSeenFramed
      expectThat names_after[1..^1].allIt(it notin names_was), "each part in view takes names " &
          "of " & $action & "; got `" & $names_after & "` for `" & $names_was & "`"
      let words_after = frame.wordsDrawn
      expectThat words_was.countIt(it in words_after) == words_was.len, $action & " keeps " &
          "element of each word; got `" & $words_was.countIt(it notin words_after) & "` gone of `" &
          $words_was.len & "`"
  ended "Change of names keeps element of each word, and names part of caret in task of its key"

  # pa valsi poi zmadu le stuzi pe le se ciska lo ka ganra cu ka'e muvdu fi le se viska
  #   .i se ki'u bo le mlana cu katna le tanxe be le se ciska gi'e na katna ro pagbu po'o
  frame.style.width = cstring(WIDTH_PHONE)
  frame.drawnFramed(cstring(TEXT_BROAD))
  await frame.stilled
  await frame.settledFramed
  discard frame.wordShownFramed("klama").click()
  await frame.stilled
  await frame.settledFramed
  let host_broad = page.getElementById("editor")
  host_broad.scrollLeft = host_broad.widthScrolled
  expectThat host_broad.widthScrolled > 0 and
      frame.wordShownFramed(cstring(NAME_BROAD)).getBoundingClientRect().right.to(float) <=
      page.querySelector(".side").getBoundingClientRect().left.to(float), "word wider than text " &
      "beside sidebar scrolls whole into view; got `" & $host_broad.widthScrolled & "` px of scroll"
  host_broad.scrollLeft = 0
  page.getElementById("editor").keyed("Escape", "Escape", false, false)
  frame.style.width = cstring(WIDTH_BESIDE)
  await frame.stilled
  await frame.settledFramed
  ended "Word wider than text beside sidebar scrolls into view"

  # ro linji cu cfari le stuzi poi le jufra be ri .e le ju'agri be ri cu jdice ke'a to `#2311` toi
  #   .i pa linji poi le papri cu fendi ke'a cu cfari vo stuzi ba le pamoi linji be le jufra
  frame.style.width = cstring(WIDTH_PHONE)
  for (text, firsts) in TEXTS_INDENTED:
    frame.drawnFramed(cstring(text))
    await frame.stilled
    await frame.settledFramed
    let indents = frame.indentsFramed
    var wanted: seq[seq[float]]
    for k, first in firsts:
      let count = if k < indents.len: indents[k].len else: 0
      wanted.add @[float(first)] & newSeqWith(max(0, count - 1), float(first) + 4)
    expectThat indents == wanted and indents.anyIt(it.len > 2), "each sentence starts " &
        "where its place in paragraph says, and each line that page wraps starts four deeper; " &
        "got `" & $indents & "` for `" & $wanted & "`"
  # pa linji poi le prenu cu fendi ke'a cu cfari le mintu stuzi
  #   .i ro kunti stuzi poi le prenu cu ciska ke'a cu se kancu
  frame.drawnFramed(cstring(TEXT_BROKEN))
  await frame.stilled
  await frame.settledFramed
  let broken = frame.indentsFramed
  expectThat broken == @[@[0.0, 4.0, 4.0, 4.0], @[2.0, 6.0, 6.0]], "line that writer breaks " &
      "starts where page would start it, and spaces of writer count toward that; got `" &
      $broken & "`"
  # pa nu cenba le krasi be pa ju'agri cu cenba le stuzi be le jufra
  frame.drawnFramed(cstring(SENTENCE_WRAPPED & " i ko'a sipna i do sipna"))
  await frame.stilled
  await frame.settledFramed
  let host_indented = page.getElementById("editor")
  host_indented.focused
  frame.wordFramed("i").caretedFramed
  for (kind, second) in [(cstring("insertParagraph"), 0.0), ("deleteContentBackward", 2.0)]:
    for k in 0..<2: host_indented.inputted(kind, "")
    await frame.stilled
    await frame.settledFramed
    let firsts = frame.indentsFramed.filterIt(it.len > 0).mapIt(it[0])
    expectThat firsts == @[0.0, second, 2.0], "sentence takes indent of its new place after " &
        $kind & "; got `" & $firsts & "`"
  # pa fonxa cu cmalu
  #   .i se ki'u bo le canlu cu cmalu ca lo nu pa karda cu kalri
  for (width, is_open, step) in STEPS_INDENT:
    frame.style.width = cstring(width)
    await frame.stilled
    if is_open: discard frame.wordFramed("zarci").click()
    await frame.stilled
    await frame.settledFramed
    expectThat frame.stepFramed == step, "step of indent fits width of text; got `" &
        $frame.stepFramed & "` for `" & $step & "` in " & width
    if is_open: host_indented.keyed("Escape", "Escape", false, false)
  # pa lerfu poi se ciska pu pa kunti stuzi cu stali le krasi be le linji
  #   .i ri go'i pu lo nu le gunka cu spuda
  frame.drawnFramed("mi klama\n .i do sipna\n le zdani")
  await frame.stilled
  await frame.settledFramed
  host_indented.focused
  for line in [cstring("i"), "le"]:
    let was = frame.indentsFramed
    frame.wordFramed(line).caretedFramed
    frame.caretBackFramed
    host_indented.inputted("insertText", "d")
    let indents = frame.indentsFramed
    expectThat indents == was, "letter before space that starts line leaves line where it is; " &
        "got `" & $indents & "` for `" & $was & "`"
    host_indented.inputted("deleteContentBackward", "")
    await frame.stilled
    await frame.settledFramed
  ended "Each line starts at indent that its sentence and its paragraph give"

  # pa se sitna poi vasru su'o re jufra cu darno le zunle to `#2311D1` toi
  #   .i ro linji poi vasru ri cu jibni le zunle be ri gi'e na cnita no valsi be ri
  for (text, wanted) in TEXTS_BLOCK:
    frame.drawnFramed(cstring(text))
    for width in [cstring(WIDTH_PHONE), "760px", cstring(WIDTH_PHONE)]:
      frame.style.width = width
      await frame.stilled
      await frame.settledFramed
      let blocks = frame.blocksFramed.mapIt($it)
      expectThat blocks == wanted, "lu and li'u of quotation that holds sentences stand alone, " &
          "and its bars run beside it; got `" & $blocks & "` for `" & $wanted & "`"
      let amiss = frame.railsAmiss
      expectThat amiss == "", "each side line starts under lu, runs on with no gap, and ends " &
          "under last word of its bar; got `" & amiss & "` in `" & text & "` at " & $width
  ended "Bars of quotation turn down under lu, run beside it, and turn back under their last word"

  # ro clani se sitna cu cpacu le tarmi poi se cuxna pa mai pa pixra to `quoted` .e `#1489` toi
  #   .i le gunka be le nu danre cu cenba no se sitna
  #   .i le jalge cu du lo nu le papri cu pixra le mintu selci'a ta'i le se cuxna
  (frame.style.width, frame.style.height) = (cstring(WIDTH_BESIDE), cstring($HEIGHT_TURNING & "px"))
  frame.contentWindow.viewLowered(0.0, HEIGHT_TURNING)
  # le papri ku po'o cu jgari le linji
  #   .i ki'u bo su'o samtci cu na muvdu le se viska ta'i vo'a
  page.documentElement.style.overflowAnchor = "none"
  var pages_fresh: seq[seq[cstring]]  # le pagbu be pa cnino pixra ta'i ro se cuxna
  for is_apart in [false, true]:
    for _ in 0..<2:
      page.getElementById("editor").keyed(cstring(codeFirst(Action.Quotes)), "", true, false)
      await frame.stilled
      await frame.settledFramed
      if is_apart == (frame.quotesSeenFramed[0] > 0): break
    frame.drawnFramed(cstring(TEXT_TURNING))
    for _ in 0..<3:
      await frame.stilled
      await frame.settledFramed
      frame.scrolledFramed(int(0.5 * page.scrollingElement.scrollHeight.to(float)))
    await frame.stilled
    await frame.settledFramed
    pages_fresh.add frame.partsSeenFramed
  frame.wordShownFramed.caretedFramed
  for is_apart in [false, true]:
    let
      was = frame.quotesSeenFramed
      (now, old) = (ord(not is_apart), ord(is_apart))
      top_was = frame.caretLineFramed
    expectThat was[old] >= COUNT_LOOKED_LEAST and was[now] == 0 and was[2] == 0, "each quotation " &
        "in view has one form before press; got `" & $was & "`"
    frame.clockSteppedFramed(MS_LOOKED_FRAME)
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Quotes)), "", true, false)
    # pa bavla'i nu danre cu sisti lo nu jgari le linji pu lo nu ro se sitna cu cenba
    page.getElementById("palette-open").keyed("ShiftLeft", "Shift", false, false)
    var
      seen = frame.quotesSeenFramed
      frames = 0
    expectThat seen == was, "task of press turns no quotation and empties no part; got `" & $seen &
        "` for `" & $was & "`"
    while seen[old] > 0 and frames < FRAMES_LOOKED:
      let turned = seen[now]
      await nextFrame()
      seen = frame.quotesSeenFramed
      inc frames
      expectThat seen[2] == 0 and seen[now] <= turned + 1, "frame turns at most one quotation " &
          "and empties no part; got `" & $seen & "` after `" & $turned & "` in frame `" & $frames &
          "`"
      expectThat abs(frame.caretLineFramed - top_was) <= 1.0, "line of caret stays as quotation " &
          "turns; got `" & $frame.caretLineFramed & "` for `" & $top_was & "` in frame `" &
          $frames & "`"
    expectThat seen[old] == 0, "each quotation in view turns within `" & $FRAMES_LOOKED &
        "` frames; got `" & $seen & "`"
    frame.clockFreedFramed
    await frame.stilled
    await frame.settledFramed
    expectThat abs(frame.caretLineFramed - top_was) <= 1.0, "line of caret stays as quotations " &
        "out of view turn; got `" & $frame.caretLineFramed & "` for `" & $top_was & "`"
    let (parts, fresh) = (frame.partsSeenFramed, pages_fresh[ord(is_apart)])
    expectThat parts.len > 0 and parts.allIt(it in fresh), "turned quotation shows what fresh " &
        "page shows; got `" & $parts.filterIt(it notin fresh) & "`"
  page.documentElement.style.overflowAnchor = ""
  ended "Option turns each quotation in view, one in each frame, and keeps line of caret"

  # ro nu gunka poi cnino ro pagbu na cmima lo nu pixra to `loadLater` .e `#1489` toi
  #   .i ki'u bo le gunka .e le pixra da'i cu sumji lo zmadu be `8.33 ms`
  for action in [Action.Glosses, Action.Bars, Action.Quotes]:
    for _ in 0..<2:
      frame.framesWatched
      page.getElementById("editor").keyed(cstring(codeFirst(action)), "", true, false)
      await frame.stilled
      await frame.settledFramed
      let watched = frame.framesFreed
      expectThat watched[0] >= COUNT_LOOKED_LEAST and watched[1] == 0, "no frame after switch of " &
          $action & " changes part itself; got `" & $watched & "`"
      expectThat watched[3] >= COUNT_LOOKED_LEAST and watched[2] <= STEPS_FRAMED_MOST,
          "steps after switch of " & $action & " run between frames; got `" & $watched & "`"
  ended "Steps after switch run between two frames, and no frame changes a part itself"
  (frame.style.width, frame.style.height) = (cstring(WIDTH_PHONE), cstring(HEIGHT_PHONE))
  frame.contentWindow.viewLowered(0.0, HEIGHT_FRAME)
  await frame.stilled

  # le sferi be pa linji poi le bavla'i linji be lo selci'a cu vasru ke'a cu bavla'i le cmene be ri
  #   .i le cmene cu mulno va'o lo nu le kunti stuzi poi le korbi cu fanmo ke'a cu mapti ri
  for (text, _) in TEXTS_BLOCK:
    frame.drawnFramed(cstring(text))
    for (width, is_whole) in [(cstring("760px"), true), (cstring(WIDTH_PHONE), false)]:
      frame.style.width = width
      await frame.stilled
      await frame.settledFramed
      for (name, gap, rest) in frame.namesRunningFramed:
        expectThat rest >= -0.5 and (gap >= 0 or $name == MARK_MORE), "dots of bar that runs on " &
            "follow its name and stay in text; got `" & $gap & "` and `" & $rest & "` for `" &
            $name & "`"
        expectThat not (is_whole and ($name).endsWith(MARK_MORE)), "name of bar that runs on " &
            "takes free end of its line; got `" & $name & "`"
  # pa bridi poi fanmo ne'i le linji be lo selci'a cu jarco ji'a le cmene be ro kunti stuzi be vo'a
  #   .i la'e di'u cu fasnu va'o lo nu le linji cu vasru lo kunti stuzi poi mapti to `#2311D3 a` toi
  for (text, width, wanted) in NAMES_UNSAID:
    frame.style.width = width
    frame.drawnFramed(cstring(text))
    await frame.stilled
    await frame.settledFramed
    let names = frame.namesRestFramed.mapIt($it)
    expectThat wanted in names, "claim names its open places where its line has room, and shows " &
        "dots elsewhere; got `" & $names & "` without `" & wanted & "` at " & $width
  ended "Name of bar takes free end of its line, and dots of bar that runs on follow its name"

  # le prenu cu ka'e mipri le linji poi jibni le zunle be pa se sitna to `quoted` toi
  #   .i ca la'e di'u ro linji cu cnita ro valsi be ri
  #   .i le linji pe le korbi cu stali le stuzi be vo'a
  #   .i va'o lo nu ro linji cu se mipri kei le linji poi jibni le zunle cu se mipri ji'a
  frame.style.width = "760px"
  frame.drawnFramed(cstring(TEXTS_BLOCK[2][0] & "\n\nmi sipna".repeat(12)))
  await frame.stilled
  await frame.settledFramed
  page.getElementById("editor").focused
  frame.wordFramed("cadzu").caretedFramed
  let blocks_apart = frame.blocksFramed.mapIt($it)
  for is_apart in [false, true, false, true]:
    let was = frame.caretLineFramed
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Quotes)), "", true, false)
    await frame.stilled
    await frame.settledFramed
    let
      count_rails = frame.railsFramed.len
      moved = frame.caretLineFramed - was
      amiss = frame.railsAmiss
      toggle = page.getElementById("set-quotations")
    expectThat (count_rails > 0) == is_apart and
        (frame.blocksFramed.mapIt($it) == blocks_apart) == is_apart and amiss == "" and
        toggle.checked.to(bool) == is_apart, "switch of quotations draws its side lines or none; " &
        "got `" & $count_rails & "` and `" & amiss & "`"
    expectThat abs(moved) <= 1.0 or frame.scrollFramed == 0.0, "line of caret stays as " &
        "quotations change; got `" & $moved & "` px"
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Bars)), "", true, false)
  await frame.stilled
  await frame.settledFramed
  expectThat frame.railFramed(0).offsetParent.isNull, "switch of bars hides side lines too"
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Bars)), "", true, false)
  await frame.stilled
  await frame.settledFramed
  let amiss_shown = frame.railsAmiss
  expectThat amiss_shown == "" and frame.railsFramed.len > 0, "side lines come back with bars; " &
      "got `" & amiss_shown & "`"
  ended "Switch of quotations hides their side lines and shows them, and line of caret stays"

  # pa nu cuxna pa linji cu cuxna ro pagbu be ri
  frame.drawnFramed(cstring(TEXTS_BLOCK[2][0]))
  await frame.stilled
  await frame.settledFramed
  let host_block = page.getElementById("editor")
  for k in 0..<4:
    discard frame.railFramed(4 + k).click()
    await frame.stilled
    await frame.settledFramed
    let lit = frame.railsLitFramed
    expectThat lit[0] == 4 and lit[1] >= 1 and lit[2] == 0, "press on side line chooses its bar " &
        "whole; got `" & $lit[1] & "` of `" & $lit[0] & "` bars lit, `" & $lit[2] & "` in part"
    host_block.keyed("Escape", "Escape", false, false)
    await frame.stilled

  # le korbi cu pencu le linji ji'a va'o lo nu le kunti stuzi poi le prenu cu ciska ke'a cu cpana ri
  for text in [TEXTS_BLOCK[2][0], TEXT_BLOCK_TYPED]:
    frame.drawnFramed(cstring(text))
    await frame.stilled
    await frame.settledFramed
    let missed = frame.pressedAmissFramed
    expectThat missed.len == 0 and frame.railsFramed.len > 0, "pointer on side line reaches it, " &
        "and pointer on word reaches word; got `" & $missed.mapIt($it) & "` in `" & text & "`"
  ended "Press on side line of quotation chooses its bar, and lights each part of it"

  # pa nu vimcu zo li'u cu vimcu ro linji poi jibni le zunle
  #   .i pa nu ciska zo li'u za'u re'u cu xruti ri
  frame.drawnFramed(cstring(TEXTS_BLOCK[0][0]))
  await frame.stilled
  await frame.settledFramed
  host_block.focused
  for (word, removed, added, is_block) in [("li'u", 4, cstring(""), false),
      ("cadzu", 0, " li'u", true)]:
    host_block.focused
    frame.wordFramed(cstring(word)).caretedAfterFramed
    for _ in 0..<removed: host_block.inputted("deleteContentBackward", "")
    if removed == 0: host_block.inputted("insertText", added)
    await frame.stilled
    frame.caretFreedFramed
    await frame.stilled
    await frame.settledFramed
    let
      blocks = frame.blocksFramed.mapIt($it)
      amiss = frame.railsAmiss
    expectThat (blocks == TEXTS_BLOCK[0][1]) == is_block and
        frame.railsFramed.len == (if is_block: 8 else: 0) and amiss == "", "side lines come with " &
        "li'u and leave with it; got `" & $blocks & "` and `" & amiss & "`"
  ended "Side lines of quotation come with its li'u, and leave with it"
  frame.style.width = cstring(WIDTH_PHONE)
  await frame.stilled

  # ro pagbu cu katna le se vasru be vo'a va'o lo nu no valsi be ri cu ganra zmadu ri to `#1489` toi
  #   .i da'i pa pagbu poi na go'i cu cnino pixra ca ro nu muvdu
  frame.style.width = cstring(WIDTH_PHONE)
  frame.drawnFramed(cstring(TEXT_RELATIVE & "\n\nmi klama la ." & NAME_ENDLESS & ". ui"))
  await frame.stilled
  await frame.settledFramed
  for is_barred in [true, false, true]:
    let holds = frame.unitsHoldFramed
    expectThat holds.anyIt(it[0]) and holds.anyIt(not it[0]) and
        holds.allIt(it[1] == (it[0] and is_barred)) and page.getElementById("editor")
        .widthScrolled > 0, "part keeps paint inside itself, and lets word that is wider than " &
        "page out; got `" & $holds & "` with bars `" & $is_barred & "`"
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Bars)), "", true, false)
    await frame.stilled
    await frame.settledFramed
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Bars)), "", true, false)
  ended "Part keeps its paint inside itself, except where it holds word wider than page"

  # le korbi cu se viska ca lo nu pa valsi cu banro zmadu le linji
  #   .i da'i le lerfu poi le prenu cu ciska ke'a cu cliva le se viska
  frame.drawnFramed("mi klama le zarci")
  await frame.settledFramed
  let host_endless = page.getElementById("editor")
  host_endless.focused
  frame.caretLastFramed
  host_endless.inputted("insertText", " ")
  await frame.settledFramed
  for letter in NAME_ENDLESS: host_endless.inputted("insertText", cstring($letter))
  for step in ["letters", "pause", "space", "Home"]:
    case step
    of "space": host_endless.inputted("insertText", " ")
    of "Home": host_endless.keyed("Home", "Home", false, false)
    else: discard
    if step != "letters":
      await frame.stilled
      await frame.settledFramed
    let sides = frame.caretSidesFramed
    expectThat sides[0] >= 0 and sides[1] >= 0 and (sides[2] == 0) == (step == "Home"),
        "caret stays in sight sideways after " & step & "; got `" & $sides & "`"
  # lo samtci poi jorne lo lerfu cu ciska fi le pagbu ta'i vo'a
  frame.drawnFramed("mi klama le zarci")
  await frame.settledFramed
  frame.wordFramed("zarci").caretedFramed
  host_endless.composed("compositionstart")
  frame.composedFramed(cstring(NAME_ENDLESS))
  expectThat frame.unitsHoldFramed.allIt(it == @[false, false]), "part lets word out while its " &
      "letters still join; got `" & $frame.unitsHoldFramed & "`"
  host_endless.composed("compositionend")
  await frame.settledFramed
  ended "Caret stays in sight while word grows wider than page"
  frame.style.width = cstring(WIDTH_BESIDE)
  await frame.stilled

  # lo nu cuxna ro da .e lo nu sisku cu facki le romoi pagbu ca lo nu ri surla to `rested` toi
  #   .i le papri cu fukpi gi'a katna le se cuxna po'o
  frame.drawnFramed(cstring(TEXT_RESTING))
  for action in [Action.Bars, Action.Glosses]:
    var count_resting = 0
    for is_first in [true, false]:
      # le pagbu poi se viska .e le pagbu poi vasru le korbi cu surla no roi
      #   .i pa nu sisku cu muvdu le papri le se facki
      frame.scrolledFramed(0)
      await frame.stilled
      await frame.settledFramed
      frame.wordShownFramed.caretedFramed
      page.getElementById("editor").keyed(cstring(codeFirst(action)), "", true, false)
      page.getElementById("editor").keyed("KeyA", "a", false, true)
      let seen = frame.restSeen(cstring(NAME_RESTING))
      expectThat seen[1] == 1 and seen[2] == 0, $action & " leaves last part to search and to " &
          "select-all; got `" & $seen[2] & "` letters unselected, and `" & $seen[1] &
          "` for word that search finds"
      count_resting += seen[0]
    expectThat count_resting > 0, $action & " leaves last part at rest"
  ended "Search and select-all reach text of part that rests after option"

  # pa barda pagbu poi na se viska cu se merli ca pa pixra gi'e se jarco ca le bavla'i
  #     to `WORDS_READIED` toi
  #   .i da'i pa pixra cu zmadu `8.33 ms`
  frame.drawnFramed(cstring(TEXT_LONG))
  frame.scrolledFramed(0)
  await frame.stilled
  await frame.settledFramed
  for is_open in [true, false]:
    frame.wakesWatched(WORDS_READIED)
    if is_open: discard frame.wordShownFramed.click()
    else: page.getElementById("editor").keyed("Escape", "Escape", false, false)
    await frame.stilled
    await frame.settledFramed
    let wakes = frame.wakesCounted
    expectThat wakes[0] >= WAKES_LEAST and wakes[1] == 0, "long part out of view wakes whole, as " &
        "sidebar opens or closes; got `" & $wakes & "`"
  ended "Long part out of view takes boxes and names in one frame, and shows in next"

  # le prenu cu cuxna lo nu le se ciska cu cnita le mlana to `#1920` toi
  frame.drawnFramed(cstring(TEXT_WIDE))
  frame.scrolledFramed(0)
  await frame.stilled
  await frame.settledFramed
  let
    word_first = frame.wordShownFramed
    lefts_whole = frame.leftsFramed
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Lines)), "", true, false)
  discard word_first.click()
  await frame.stilled
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "" and frame.leftsFramed == lefts_whole,
      "sidebar covers text and moves no word, where person chose it; got `" &
      $frame.leftsFramed & "` for `" & $lefts_whole & "`"
  let covered = frame.coveredFramed
  expectThat covered[0] > 0 and covered[1] == 0, "sidebar covers each word and each name under " &
      "it; got `" & $covered[1] & "` in sight of `" & $covered[0] & "`"
  # le liste be lo temci cu ponse pa drata stuzi to `#1489` toi
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Times)), "", true, false)
  await frame.stilled
  let (side, times) = (page.querySelector(".side").getBoundingClientRect(),
      page.getElementById("frames").getBoundingClientRect())
  expectThat times.width.to(float) > 0.0 and times.right.to(float) <= side.left.to(float),
      "frame times stand beside sidebar; got `" & $times.right.to(float) & "` for `" &
      $side.left.to(float) & "`"
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Times)), "", true, false)
  # le tricu cu ponse lo canlu ne'i pa tordu mlana poi ji'a vasru pa karda
  for is_open in [true, false]:
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await frame.stilled
    let height = page.getElementById("view-boxes").getBoundingClientRect().height.to(float)
    expectThat (if is_open: height >= HEIGHT_VIEW_LEAST else: height == 0.0), "boxes beside card " &
        "take `" & $HEIGHT_VIEW_LEAST & "` px of low window; got `" & $height & "`"
  # le mlana poi vasru pa tordu karda cu clani le mulno se viska ji'a
  #   .i le karda be zo mi cu tordu
  discard frame.wordFramed("mi").click()
  await frame.stilled
  let foot = page.querySelector("#lesson .card").getBoundingClientRect().bottom.to(float)
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) == "" and foot < HEIGHT_FRAME / 2.0,
      "sidebar over text takes whole height, also where its card is short; got `" &
      frame.sideAmiss(0.0, HEIGHT_FRAME) & "` for card that ends at `" & $foot & "`"
  # pa valsi poi cnita le mlana cu klama le zunle be ri to `asided` toi
  #   .i pa valsi poi ca se viska cu muvdu no da
  let word_covered = frame.wordCoveredFramed
  discard word_covered.click()
  await frame.stilled
  let
    place_beside = word_covered.getBoundingClientRect()
    left_side = page.querySelector(".side").offsetLeft.to(float)
  expectThat place_beside.right.to(float) <= left_side and
      place_beside.left.to(float) >= 0.0,
      "word that sidebar covers comes beside it once chosen; got `" &
      $place_beside.right.to(float) & "` for `" & $left_side & "`"
  # pa cnino pixra cu muvdu no se cuxna fi le cnita be le mlana ji'a ca le vo'a gunka
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Bars)), "", true, false)
  let node_drawn = page.querySelector("#editor .w.hl")
  expectThat node_drawn.getBoundingClientRect().right.to(float) <= left_side,
      "word that moved from under sidebar stays beside it as option draws text again; got `" &
      $node_drawn.getBoundingClientRect().right.to(float) & "` for `" & $left_side & "`"
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Bars)), "", true, false)
  await frame.stilled
  # pa valsi poi le zunle korbi cu katna ke'a cu klama lo se viska
  let word_cut = frame.wordCutFramed
  expectThat not word_cut.isNull, "text that moved left has word that edge of page cuts"
  discard word_cut.click()
  await frame.stilled
  expectThat word_cut.getBoundingClientRect().left.to(float) >= 0.0, "word that edge of page " &
      "cuts comes into view once chosen; got `" &
      $word_cut.getBoundingClientRect().left.to(float) & "`"
  # pa mlana poi binxo lo ka ganra .a pa korbi poi binxo lo ka cmalu cu gapru no se cuxna
  #   .i le selci'a cu ponse pa linji po'o ne'i ro le re korbi
  #   .i se ki'u bo pa cnino ni ganra cu muvdu no valsi fi pa drata linji
  frame.drawnFramed(cstring(TEXT_LINE))
  await frame.settledFramed
  discard frame.wordFramed("mi").click()
  await frame.stilled
  let word_beside = frame.wordBesideFramed
  discard word_beside.click()
  await frame.stilled
  proc besideAmiss(): string =
    ## le srera be le stuzi be le se cuxna .a lo kunti selci'a
    let
      right = page.querySelector("#editor .w.hl").getBoundingClientRect().right.to(float)
      left = page.querySelector(".side").offsetLeft.to(float)
    if right <= left: "" else: $right & " for " & $left
  for is_deep in [true, false]:
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Structure)), "", true, false)
    await frame.stilled
    expectThat besideAmiss() == "", "chosen word stays beside sidebar as structure opens and " &
        "shuts; got `" & besideAmiss() & "`"
  for width in [WIDTH_HALF, WIDTH_BESIDE]:
    frame.style.width = cstring(width)
    await frame.stilled
    await frame.settledFramed
    expectThat besideAmiss() == "", "chosen word stays beside sidebar as window goes to " & width &
        "; got `" & besideAmiss() & "`"
  # pa cnino selci'a cu muvdu no da fi le zunle ca le pamoi pixra ji'a
  page.getElementById("editor").keyed("Escape", "Escape", false, false)
  await frame.stilled
  discard frame.wordFramed("mi").click()
  await frame.stilled
  discard frame.wordCoveredFramed.click()
  await frame.stilled
  let shift_old = $page.getElementById("editor").style.transform.to(cstring)
  frame.drawnFramed(cstring(TEXT_WIDE))
  let shift_new = $page.getElementById("editor").style.transform.to(cstring)
  expectThat shift_old != "" and shift_new == "", "new text stands at left edge at once; got `" &
      shift_new & "` after `" & shift_old & "`"
  await frame.settledFramed
  discard frame.wordCoveredFramed.click()
  await frame.stilled
  let lefts_moved = frame.leftsFramed
  discard frame.wordClearFramed.click()
  await frame.stilled
  expectThat frame.leftsFramed == lefts_moved, "choice of word in sight moves no word"
  page.getElementById("editor").keyed("Escape", "Escape", false, false)
  await frame.stilled
  expectThat frame.leftsFramed == lefts_whole, "text goes back once sidebar hides"
  discard frame.wordFramed("mi").click()
  await frame.stilled
  expectThat page.querySelector("[data-value=behind]").getAttribute("aria-pressed").to(cstring) ==
      "true", "menu shows which form of text person chose"
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Lines)), "", true, false)
  await frame.stilled
  expectThat frame.leftsFramed != lefts_whole and frame.linesFramed[1] == 0,
      "second press wraps text beside open sidebar"

  # ro tanxe .e ro cmene poi klama ta'i pa nu cenba le ni ganra cu mintu le cnino pixra
  let state_side = frame.stateFramed
  for _ in 0..<2:
    page.getElementById("editor").keyed(cstring(codeFirst(Action.Speech)), "", true, false)
    await frame.stilled
  let state_fresh = frame.stateFramed
  expectThat state_side.len > 0 and state_fresh == state_side, "sidebar leaves each bar " &
      "and label where fresh drawing puts it; got `" &
      $state_side.filterIt(it notin state_fresh) & "` for `" &
      $state_fresh.filterIt(it notin state_side) & "`"
  page.getElementById("editor").keyed("Escape", "Escape", false, false)

  # pa valsi poi le pevycpu po'o cu zvati ke'a cu kalri no da
  await frame.settledFramed
  frame.wordShownFramed.crossed("mouse")
  await nextFrame()
  expectThat frame.sideAmiss(0.0, HEIGHT_FRAME) != "" and
      not page.querySelector("#editor .hl").isNull and page.querySelector("#lesson .card").isNull,
      "pointer marks word, opens no sidebar and builds no card"

  # le samtci cu ralte le se cuxna be le prenu
  page.getElementById("editor").keyed(cstring(codeFirst(Action.Lines)), "", true, false)
  frame.remove()
  let frame_anew = DOCUMENT.createElement("iframe")
  frame_anew.src = cstring("/")
  DOCUMENT.body.append(frame_anew)
  await frame_anew.settledFramed
  let page_anew = frame_anew.contentDocument
  discard frame_anew.wordShownFramed.click()
  await frame_anew.stilled
  expectThat page_anew.querySelector("[data-value=behind]").getAttribute("aria-pressed")
      .to(cstring) == "true" and not page_anew.querySelector(".page.sided:not(.cut)").isNull,
      "page that opens anew keeps form of text that person chose"
  frame_anew.remove()
  forgotten()
  ended "Setting lets text wrap beside sidebar or run on behind it, and pointer opens nothing"

  # le papri cu jarco le temci be ro pixra ca lo nu le batke cu kalri ri po'o to `#1489` toi
  let curve = DOCUMENT.getElementById("frames")
  plainKept()
  expectThat curve.hidden.to(bool) and framesCounted() == 0,
      "curve of frame times is shut at first, and records no frame"
  editor.keyed(cstring(codeFirst(Action.Times)), "", true, false)
  for k in 0..<FRAMES_CURVE: await nextFrame()
  expectThat not curve.hidden.to(bool) and framesCounted() >= FRAMES_CURVE - 1,
      "key opens curve, and open curve records each frame"
  curveTimed()
  expectThat inked("#frames canvas") > 0, "curve draws its line and its marks"
  expectThat shown("#frames-reading").startsWith("1 in 100"),
      "curve names time that one frame in hundred reaches"
  expectThat pressed("#frames-log") and
      DOCUMENT.querySelector("#frames-log").getAttribute("aria-pressed").to(cstring) == "true" and
      shown("#frames-span").endsWith("log"), "log button draws share of frames over on log axis"
  editor.keyed(cstring(codeFirst(Action.Speech)), "", true, false)
  expectThat shown("#frames-span").endsWith(CAPTIONS[Caption.FramesLogarithm][Language.Lojban]) and
      shown("#frames-reading").startsWith(CAPTIONS[Caption.OneInHundred][Language.Lojban]),
      "open panel turns to Lojban at once; got `" & shown("#frames-span") & "` and `" &
      shown("#frames-reading") & "`"
  editor.keyed(cstring(codeFirst(Action.Speech)), "", true, false)
  discard pressed("#frames-log")
  expectThat not shown("#frames-span").endsWith("log"), "second press draws linear axis again"
  editor.keyed(cstring(codeFirst(Action.Times)), "", true, false)
  let counted = framesCounted()
  for k in 0..<FRAMES_CURVE: await nextFrame()
  expectThat curve.hidden.to(bool) and framesCounted() == counted,
      "key shuts curve, and shut curve records no frame"
  expectThat pressed("#palette-open"), "button opens palette for curve"
  expectThat shownAll("#palette-list [role=option] > span:first-child").anyIt(it ==
      CAPTIONS[Caption.ShowFrames][Language.English]), "palette lists curve of frame times"
  DOCUMENT.getElementById("palette-input").keyed("Escape", "Escape", false, false)
  ended "Key opens and shuts curve of frame times, which records frames only while open"

  # le liste cu fendi le temci be ro pixra ta'i le klesi be lo nu gunka to `#1489` toi
  #   .i ro klesi poi fasnu cu ponse pa linji ta'i le porsi be le traji clani nu gunka
  #   .i le liste cu ralte lo nu gunka ca lo nu ri kalri po'o
  #   .i le pamoi pixra cu cfari ba lo nu le liste cu kalri
  editor.keyed(cstring(codeFirst(Action.Times)), "", true, false)
  editor.focused
  expectThat not isPlain(), "open panel counts copies and elements"
  for k in 0..<2: await nextFrame()
  for k in 0..<KEYS_PROFILE: editor.inputted("insertText", " ")
  for k in 0..<FRAMES_CURVE: await nextFrame()
  await settled()
  curveTimed()
  let
    works = worksListed()
    calls = shownAll("#frames-tasks tbody td:nth-child(2)").mapIt(parseInt($it))
    longest = shownAll("#frames-tasks tbody td:nth-child(3)").mapIt(parseFloat($it))
    at_typing = works.find(cstring("Typing"))
  expectThat at_typing >= 0 and calls[at_typing] >= KEYS_PROFILE,
      "each key counts as work of typing; got `" & $works & "` with calls `" & $calls & "`"
  expectThat works.contains(cstring("Profiling")), "panel counts its own work as profiling"
  expectThat (1..<longest.len).allIt(longest[it-1] >= longest[it]),
      "rows run by longest task; got `" & $longest & "`"
  # le traji masno cu lidne le cnano to `VII.13` toi
  expectThat queryAll(".frames-split .frames-row").mapIt($it.id.to(cstring)) ==
      @["frames-slowest", "frames-over", "frames-every"], "panel shows slowest frame first"
  for row in ["every", "slowest"]:
    expectThat partsGrown(cstring("#frames-" & row)) > 0.0,
        "bar of " & row & " splits its time by work"

  # le liste cu kancu ro se zbasu ca pa pixra ta'i le klesi be lo nu gunka to `#1489D12 a` toi
  #   .i le cipra cu zbasu pa klani poi vo'a djuno ke'a ku'o ca le pixra poi pa kunti lerfu cu se
  #       ciska ca ke'a
  #   .i pa se zbasu poi no nu gunka poi se ralte cu zbasu ke'a cu zvati le klesi `Untimed`
  let made_typing = madeListed("task=\"Typing\"")
  expectThat made_typing.len == 3 and made_typing[0] > 0.0, "panel counts copies of typing; got `" &
      $made_typing & "`"
  madeKnown()
  editor.inputted("insertText", " ")
  for k in 0..<2: await nextFrame()
  curveTimed()
  let (made_untimed, made_after) = (madeListed("task=\"Untimed\""), madeListed("task=\"Typing\""))
  for (name, slot) in [("copies", 0), ("copied objects", 1), ("elements", 2)]:
    expectThat made_untimed.len == 3 and
        made_untimed[slot] in float(COUNT_KNOWN) .. 1.5 * COUNT_KNOWN, "work outside each task " &
        "makes about `" & $COUNT_KNOWN & "` " & name & "; got `" & $made_untimed & "`"
  expectThat made_after[2] < float(COUNT_KNOWN), "typing takes no element made before it; got `" &
      $made_after & "`"
  let counts_shown = framesMade()
  for (row, counts) in [("every", counts_shown.every), ("over", counts_shown.over)]:
    let cells = madeListed(cstring("made=\"" & row & "\""))
    expectThat cells.len == 3 and
        Count.toSeq.allIt(abs(cells[ord(it)] - counts[it]) <= 0.5) and
        Count.toSeq.allIt(counts[it] >= 10.0 or abs(cells[ord(it)] - counts[it]) <= 0.051),
        "panel shows mean of " & row & " frame; got `" & $cells & "` for `" & $counts & "`"
  let cells_slowest = madeListed("made=\"slowest\"")
  expectThat cells_slowest.len == 3 and
      Count.toSeq.allIt(cells_slowest[ord(it)] == float(counts_shown.slowest[it])),
      "panel shows counts of slowest frame; got `" & $cells_slowest & "`"

  # le tricu cu se zbasu fi `innerHTML` gi'e se kancu ji'a
  #   .i le tricu cu denpa lo nu le papri cu tcidu le mulno selci'a
  await settled()
  let
    toggle = DOCUMENT.getElementById("set-structure")
    was_open = toggle.checked.to(bool)
  if not was_open: discard toggle.click()
  discard DOCUMENT.getElementById("tab-tree").click()
  await settled()
  for k in 0..<2: await nextFrame()
  curveTimed()
  let
    drawn_tree = queryAll("#view-tree *").len
    made_tree = @[madeListed("task=\"Controls\""), madeListed("task=\"Reading\"")]
  expectThat drawn_tree > COUNT_TREE_LEAST and
      made_tree.anyIt(it.len == 3 and it[2] >= float(drawn_tree)), "panel counts `" &
      $drawn_tree & "` elements of tree; got `" & $made_tree & "`"
  discard DOCUMENT.getElementById("tab-boxes").click()
  if not was_open: discard toggle.click()

  # le liste cu ralte no nu gunka poi fasnu ca lo nu ri ganlo
  #   .i ji'a ri na ralte le gunka be le pixra poi ri binxo lo ganlo ca ke'a
  #   .i ki'u bo le temci be le mintu pixra cu vasru lo temci poi le liste cu ganlo ca ke'a
  curveTimed()
  let
    calls_before = shownAll("#frames-tasks tbody td:nth-child(2)").mapIt(parseInt($it))
    at_before = worksListed().find(cstring("Typing"))
    made_before = madeListed("task=\"Typing\"")
  for k in 0..<2 * KEYS_PROFILE: editor.inputted("insertText", " ")
  editor.keyed(cstring(codeFirst(Action.Times)), "", true, false)
  expectThat isPlain(), "shut panel leaves copies and elements to their own functions"
  for k in 0..<2 * KEYS_PROFILE: editor.inputted("insertText", " ")
  await settled()
  # le papri cu ralte le selci'a ca lo nu le liste cu ganlo to `PAUSE_KEPT` toi
  #   .i lo nu ralte cu me `Work.Typing`
  #   .i ki'u bo le temci be lo nu tcidu da'i cu jdice lo du'u le liste cu kancu lo nu ralte
  departed()
  for k in 0..<FRAMES_CURVE: await nextFrame()
  editor.keyed(cstring(codeFirst(Action.Times)), "", true, false)
  for k in 0..<FRAMES_CURVE: await nextFrame()
  curveTimed()
  let
    calls_shut = shownAll("#frames-tasks tbody td:nth-child(2)").mapIt(parseInt($it))
    at_shut = worksListed().find(cstring("Typing"))
    made_shut = madeListed("task=\"Typing\"")
  expectThat at_shut >= 0 and calls_shut[at_shut] == calls_before[at_before], "panel counts " &
      "neither work while it is shut nor work of frame that shut cut; got `" &
      $calls_shut[at_shut] & "` calls of typing after `" & $calls_before[at_before] & "`"
  expectThat made_shut == made_before, "panel counts nothing made while it is shut; got `" &
      $made_shut & "` after `" & $made_before & "`"
  editor.keyed(cstring(codeFirst(Action.Times)), "", true, false)
  ended "Panel splits time of frames by work, lists each work by its longest task, and counts " &
      "what each work makes in one frame, while open alone"

  # lo linji cu se pixra ba lo nu le gunka cu spuda
  #   .i lo pu nu ciska cu klama le papri lo stuzi poi na pu se pixra
  await settled()
  await loadsSettled()

  # ro pagbu cu ponse pa liste be ro dacti poi stuzi ne'i vo'a to `#1489` toi
  #   .i ki'u bo pa nu facki le dacti poi le pevycpu cu zvati ke'a cu na tcidu ro dacti be le papri
  let
    counts_stacked = stackedOutside()
    (positioned, outside) = (counts_stacked[0], counts_stacked[1])
  expectThat positioned > 0 and outside == 0, "each positioned element of text stacks inside " &
      "its unit; got `" & $outside & "` of `" & $positioned & "` outside"
  ended "Bars and labels of each unit stack inside their unit, and none joins stacking of page"

  # ro pagbu be pa linji cu pixra le linji ta'i le skari be vo'a to `#1489` toi
  #   .i ki'u bo pa pagbu cu jmina no dacti poi stuzi
  let
    counts_layered = piecesLayered()
    (pieces, layered) = (counts_layered[0], counts_layered[1])
  expectThat pieces > 0 and layered == 0, "each piece of bar draws its line as its own " &
      "background; got `" & $layered & "` of `" & $pieces & "` with positioned pseudo-element"
  ended "Each piece of bar draws its line as its own background, and adds no positioned layer"

  # le selma'o .e le glico valsi be pa valsi cu zvati le porsi be le pixra to `#1489` toi
  #   .i pa pagbu poi vasru le se tcidu .a lo sferi .a pa cmene po'o cu stuzi
  let
    counts_rows = rowsPositioned()
    (rows_drawn, rows_placed, hosts, pieces_amiss, hosts_placed) =
      (counts_rows[0], counts_rows[1], counts_rows[2], counts_rows[3], counts_rows[4])
  expectThat rows_drawn > 0 and rows_placed == 0, "glosses of each word lie in flow and take no " &
      "element; got `" & $rows_placed & "` of `" & $rows_drawn & "` amiss"
  expectThat hosts > 0 and hosts_placed == hosts and pieces_amiss == 0, "only a piece that " &
      "holds fill, dots or label is positioned; got `" & $pieces_amiss & "` amiss, `" &
      $hosts_placed & "` of `" & $hosts & "` holders positioned"
  ended "Glosses lie in flow and take no element, and only a piece that holds fill, dots or " &
      "label is positioned"

  # pa pixra .e pa nu cuxna pa se jarco cu gunka ro dacti poi se viska to `#1489` toi
  #   .i se ki'u bo pa valsi cu ponse le nitcu dacti po'o
  let elements = elementsWord()
  expectThat elements == ELEMENTS_WORD, "word and gap after it take `" & $ELEMENTS_WORD &
      "` elements beside its bars; got `" & $elements & "`"
  ended "Each word and gap after it take 4 elements beside its bars"

  # pa namcu poi le dacti be pa pagbu cu ponse ke'a cu se cpacu ro dacti be ri to `rowsPlaced` toi
  #   .i se ki'u bo pa nu cenba pa ni gapru da'i cu galfi le ka se viska be ro ri
  #   .i le stuzi be pa pagbu cu namcu ji'a to `insetSet` toi
  #   .i ku'i no valsi cu cpacu ri
  let
    counts_shared = unitsShared()
    (units_valued, shared) = (counts_shared[0], counts_shared[1])
  expectThat units_valued > 0 and shared == 0, "no part holds value that each of its elements " &
      "inherits; got `" & $shared & "` of `" & $units_valued & "` parts"
  ended "Height of each row stands on its bars and words, and no part shares it with other elements"

  # le cipra pe le selfi'i cu fasnu ne'i pa papri poi ri po'o cu zvati ke'a to `MODE_BOOK` toi
  #   .i ki'u bo ro papri cu mulno pu le temci pe `TIMEOUT_PAGE` pe `tools/drive.nim`
  for name in NAMES_BOOK:
    report "  [SKIPPED] " & name & ": " & (if is_refused: "page without worker reads book " &
        "on its own thread, and mode with worker holds the read" else: "page of its own, " &
        "mode `book`, drives book, so each page ends within its time limit")


proc runSuite() {.async.} =
  ## cipra le papri ne'i `Chromium`
  let
    modes = ($DOCUMENT.body.dataset.mode.to(cstring)).splitWhitespace
    (is_refused, is_book) = (MODE_REFUSED in modes, MODE_BOOK in modes)
    (is_text, is_screen) = (MODE_SCREEN notin modes, MODE_TEXT notin modes)
  report "[Suite] " & (@["Internal: Page of editor"] & modes).join(", ")

  # pa nu tcidu ne'i le papri cu se cpedu pu lo nu le gunka cu se zbasu
  #   .i se ki'u bo le temci be ri cu cfari pu lo nu le gunka cu tcidu
  forgotten()
  faked(PAUSE)
  wiredPage()
  let script = scriptText()
  started(script)
  let editor = DOCUMENT.getElementById("editor")
  if is_refused or is_book: discard fired(PAUSE)
  else:
    editor.focused
    selected(0, 0)
    editor.inputted("insertFromPaste", "mi klama ")
    let (reads, is_busy) = (readsAsked(), isAsking())
    discard fired(PAUSE)
    expectThat is_busy and readsAsked() == reads, "page reads nothing beside worker that started " &
        "after page asked; got `" & $(readsAsked() - reads) & "` reads"
    if readsAsked() != reads:  # le papri cu tcidu no roi
      reportEnd(1)
      return
    await settled()
    expectThat not isAsking() and not isUnread(), "worker reads text that changes while it reads " &
        "first text"
    ended "Timer of page with no worker ends as worker starts"
  unfaked()

  # le gunka cu mulno le nu tcidu le lisri poi le papri cu jarco ke'a ca lo nu cfari
  if is_book:
    await settled()
    await editor.bookTested
  else:
    if is_text: await editor.textTested(script, is_refused)
    if is_screen: await editor.screenTested(is_refused)
  reportEnd(if countFailures() > 0: 1 else: 0)


# le cipra cu fasnu ne'i le papri
#   .i le gunka noi selkra le vi samtci cu spuda le papri po'o to `text_layers.nim` toi
if DOCUMENT.jsTypeOf != "undefined":
  initReporter()
  if isFramed(): runFramed()
  else: discard runSuite()
