## le samtci pe le papri poi skari lo valsi gi'e pixra lo linji pe lo tricu ne'i le selci'a
##   .i le stuzi be lo nu ciska cu du le se ciska poi skari to `D2` pe `#1055` toi
##   .i ro nu cenba cu cenba le selci'a gi'e rinka lo nu le papri cu pixra le selci'a ca lo nu
##       le gunka cu dunda le se tcidu be ri to `#1489` toi
##   .i pa gunka cu tcidu ro ju'agri be le selci'a ta'i `readTextMarked` gi'e gunma le tricu ta'i lo
##       linji to `layers.nim` toi
##   .i le gunka cu ralte ro ju'agri poi pu se tcidu gi'e tcidu ro ju'agri poi cenba po'o to
##       `#1277D1` toi
##   .i se ki'u bo pa nu cenba be pa ju'agri cu tcidu pa ju'agri po'o
##   .i ku'i pa jufra poi pa kunti linji cu katna ke'a cu binxo re jufra to `#1277D4` toi
##   .i ji'a le gunka cu ralte le se tcidu be ro ju'agri gi'e se ki'u bo pilno lo datni
##   .i va'o lo nu le papri cu to'e curmi le gunka kei le papri cu tcidu ba lo nu le nu ciska cu
##       denpa
##
## ni'o ro lerfu pe le selci'a cu zvati pa stuzi pe le papri
##   .i `data-s` pe le stuzi cu sinxa le pamoi lerfu pe le stuzi
##   .i se ki'u bo ro stuzi pe le cuxna cu mapti pa stuzi pe le selci'a
##   .i ro stuzi pe le selci'a cu mapti pa stuzi pe le cuxna
##   .i lo cmene pe lo selma'o .e lo linji cu zvati lo bartu be le se ciska gi'e se ciska fi
##       `CSS` po'o
##   .i se ki'u bo lo samtci pe lo jbobatke cu tcidu le selci'a po'o
##
## ni'o pa nu samcu'a pa valsi .a pa linji cu cmene ro linji poi vasru ke'a
##   .i le cmene cu basti lo pagbu be le linji ta'i pa lerfu ca pa roi
##   .i ro nu muvdu cu fasnu ta'i pa temci po'o

{.experimental: "strictFuncs".}

import std/[algorithm, jsffi, math, options, sequtils, sets, sugar, tables]
from std/strutils import find, join, parseEnum, parseFloat, replace, split, splitWhitespace,
  strip, toLowerAscii

import ricysoho/[grammar, layers, names, prose, samples, stream, terms]
from ricysoho/nif import HEADER, spelling, toNif
from ricysoho/places import toConverted, toPlace, toPlaces
from ricysoho/style import Shade
from ricysoho/tanru import Reading, Refusal, readWord
import ./[editor, frames, lessons]
from ./search import Entry, Field, Match, `<`, matched, normal, ranked, toEntry
from ./draw import nil


func toScript[I: Category | Group](names: array[I, string]): array[I, cstring] =
  ## fanva pa liste be `ricysoho/style` lo lerpoi pe `JavaScript` ca lo nu fanva le samtci
  ##   .i ki'u bo pa `string` ne'i `JavaScript` cu porsi lo namcu
  ##   .i se ki'u bo pa nu pixra pa valsi cu fanva no lerfu
  for i, name in names: result[i] = cstring(name)


const  # lo stodi pe le papri
  NAME_WORKER = "ricyso'o layers"  ## le cmene be le gunka
  KEY_LANGUAGE = cstring("ricysoho-language")  ## le vreji poi le samtci cu ralte le bangu ne'i ke'a
  PREFIX_KEPT = "ricysoho-text-"
    ## le krasi be le cmene be ro vreji poi ralte pa se ciska be le prenu to `#1561` toi
    ##   .i ro selci'a cu ponse pa vreji
    ##   .i se ki'u bo pa nu ralte cu ciska pa selci'a po'o
    ##   .i ji'a se ki'u bo pa papri cu galfi no se ciska pe pa drata papri
    ##   .i le se jdima cu du lo nu le krasi be le papri cu tcidu ro vreji
  PAUSE_KEPT = 500  ## lo temci be le romoi nu ciska bei le nu ralte le selci'a to `ms` toi
  TEXTS_OFFERED = 8  ## le traji klani be lo se ciska poi ponse pa batke ne'i le liste
  LABEL_MOST = 60  ## le traji klani be lo lerfu pe le cmene be pa se ciska
  TIME_IDLE = 3.0  ## lo temci poi pa pagbu be lo nu cupra `ENTRIES` cu pilno ke'a to `ms` toi
  NAMES_LANGUAGE: array[Language, string] = ["English", "la lojban."]
    ## le cmene be ro bangu ta'i ri
  ROW = 7.0  ## lo ni gapru be pa pagbu be lo linji ca lo nu surla to `px` toi
  ROW_OPEN = 14.0  ## lo ni gapru be pa pagbu be lo linji ca lo nu pa cmene cu zvati ke'a
  TIME_HELD = 500.0
    ## lo temci poi le papri cu jgari le linji pe le korbi ba pa nu pixra to `ms` .e `#1489D5 c` toi
    ##   .i ri zmadu le temci be lo nu pixra lo pagbu poi jibni
  GAP = 3.0  ## lo ni jbini be pa cmene .e le linji poi lidne ke'a to `px` toi
  LABELS_APART = 10.0
    ## lo ni jbini be re cmene poi zvati pa pagbu be lo ni gapru to `px` toi
    ##   .i le ni jbini cu zmadu le ni jbini be re valsi pe pa cmene
    ##   .i se ki'u bo le prenu na viska re cmene ta'i pa cmene po'o
  MARK_MORE = "…"
    ## le romoi lerfu be pa cmene poi le fanmo be le se ciska .a le sferi pe `DOTS` cu katna ke'a
    ##     to `#1186` toi
  DOTS = 3
    ## le traji klani be lo cmalu sferi poi sinxa pa fanmo be pa linji poi le se ciska cu katna
    ##     ke'a to `#1395` toi
    ##   .i pa pagbu poi cmalu cu ponse su'o pa sferi poi ro ke'a cu zvati le pagbu
    ##   .i ro sferi cu mintu le linji lo ka clani .e lo ka skari
    ##   .i se ki'u bo le sferi cu simsa lo nu le linji cu ranji
  PITCH_DOT = 5.0
    ## lo ni jbini be le midju be re sferi pe `DOTS` to `px` toi
    ##   .i le kunti pagbu be re sferi cu du lo kunti pagbu be le sferi .e le linji
  HEIGHT_WORD = 15.0
    ## lo ni clani be pa valsi pe pa pagbu poi no pagbu cu ponse lo merli ni clani to `px` toi
    ##   .i ca le pamoi nu pixra le papri cu merli ro pagbu poi se pixra gi'e basti le namcu
  UNITS_WORD = 4.5
    ## lo ni clani be pa valsi .e le kunti poi lidne ke'a to `UTF-16` .e `#1457D1` toi
    ##   .i ri jdice lo klani be lo valsi pe pa pagbu poi le gunka na pu tcidu ke'a
    ##   .i le selfi'i pe `Alice` cu vasru ji'i 149 ki'o lerfu .e ji'i 33 ki'o valsi
    ##       to se merli de'i `2026-12-17` toi
  SCREENS_LOADED* = 2
    ## le klani be lo se viska poi le papri cu pixra ro pagbu pe ke'a ne'i le gapru .e le cnita
    ##   .i ro nu muvdu le papri cu klama pa pagbu poi pu se pixra
  SCREENS_KEPT* = 4
    ## le klani be lo se viska poi le papri na vimcu ro pagbu pe ke'a ne'i le gapru .e le cnita
    ##   .i ri zmadu `SCREENS_LOADED`
    ##   .i se ki'u bo pa nu muvdu fi le gapru .e le cnita cu pixra pa pagbu pa roi po'o
  WORDS_CHUNK* = 500
    ## le traji klani be lo valsi pe pa girzu be lo pagbu poi le papri cu jitro ke'a to `#1489` toi
    ##   .i pa darno girzu po'o cu fendi le nu ganra .e le nu pixra be le se vasru be vo'a
    ##   .i ki'u bo le skami cu jitro ro dacti poi fendi ri ca ro pixra
    ##   .i pa nu tcidu cu fendi pa pagbu lo pagbu gi'e na galfi le klani be lo valsi
    ##   .i ki'u bo pa nu tcidu cu fendi no girzu to `chunkSplit` toi
    ##   .i ca lo nu ro pagbu be le selfi'i cu fendi ri kei le jitro cu temci `8.1 ms` ca pa pixra
    ##   .i ca lo nu ro girzu cu fendi ri kei pa nu muvdu le papri cu temci no pixra poi zmadu
    ##       `8.33 ms`
    ##   .i di'u se merli ne'i `headless Chromium` de'i `2026-12-18`
  PAUSE_PART = 50
    ## lo traji cmalu temci poi le gunka cu denpa ke'a pu lo nu benji pa cnino pagbu be lo se spuda
    ##   .i le temci cu cfari ca lo nu le papri cu pixra le romoi pagbu to `ms` .e `#1430` toi
  RATIO_READ_PART = 9.0
    ## lo frinu be le temci be lo nu tcidu bei le temci be lo nu zbasu pa pagbu to `#1430` toi
    ##   .i pa pagbu cu vasru lo ju'agri poi le papri na pu te benji ke'a po'o
    ##       to `paragraphsPosted` toi
    ##   .i se ki'u bo le temci be lo nu zbasu pa pagbu cu zenba ta'i le klani be lo cnino
    ##       ju'agri po'o
  LENGTH_PART_MOST* = 8000
    ## le traji klani be ro ju'agri pe pa pagbu be lo se spuda ta'i `UTF-16` to `#1457D4 a` toi
    ##   .i pa pagbu cu ka'e zmadu ri ta'i pa ju'agri po'o
    ##   .i ki'u bo pa se spuda poi le gunka cu tcidu ro ju'agri pe ke'a ta'i le vreji cu rinka
    ##       no nu le papri cu denpa
  SLICE_READ = 50
    ## lo temci poi le gunka cu tcidu ke'a pu lo nu ri curmi lo notci pe le papri to `ms` toi
    ##   .i le gunka cu ka'e cfari lo cnino nu tcidu ca lo nu le papri cu cpedu
  SLICE_WAIT = 8
    ## lo temci poi le gunka cu denpa ke'a pu lo nu catlu lo du'u ri ka'e benji pa pagbu to `ms` toi
    ##   .i ri cmalu ki'u lo nu ro ju'agri cu ca se tcidu
  PAUSE = 250
    ## lo temci poi le papri cu denpa pu lo nu tcidu to `ms` toi
    ##   .i le papri cu denpa va'o lo nu le papri cu ponse no gunka
  NAME_NONE = ""
    ## le cmene be lo stuzi poi ponse no cmene ne'i le se tcidu poi le gunka cu benji ke'a
    ##   .i le gunka na ka'e benji `Option` le papri
  CLASS_GROUP = toScript(style.CLASS_GROUP)  ## lo klesi pe `CSS` pe ro girzu be lo valsi
  CLASS_MARK = toScript(style.CLASS_MARK)
    ## lo klesi pe `CSS` pe le tarmi be ro klesi be lo linji
  PARTS_GLOSSLESS = {Category.Linked, Category.Abstraction}
    ## lo klesi be lo linji poi zvati pa selbri gi'e jmina no selci'a le selbri to `#1256` toi
    ##   .i mu'u lu tavla be lo glico li'u cu jarco `talk` po'o
  SELMAHO_GLOSSLESS = ["SE", "FIhO", "FEhU"]
    ## lo selma'o poi pa cmavo be ke'a cu jmina no selci'a pa tcita to `#1256` toi
    ##   .i zo se cu galfi le stuzi gi'e na galfi le smuni
    ##   .i lu fi'o pilno fe'u li'u cu jarco le selci'a be zo pilno ne'i le linji be le selbri
  HUE_CATEGORY = toScript(style.HUE_CATEGORY)  ## le skari be ro klesi be lo linji


type  # lo klesi pe le se tcidu pe le papri
  Word* = object  ## pa valsi pe lo se tcidu ge'u ta'i lo stuzi pe `UTF-16`
    s*: int  ## le stuzi pe le pamoi lerfu
    e*: int  ## le stuzi poi lidne le romoi lerfu
    group*: int  ## le girzu be le valsi to `Group` toi
    gloss*: cstring  ## le cmene be le selma'o
    text*: cstring  ## le lerfu pe le valsi
    spoken*: cstring
      ## le valsi poi le genturfa'i cu tcidu le valsi ta'i ke'a to `toSpoken` toi
      ##   .i le ctuca cu sisku le smuni be le vi valsi
    sign_s*: int
      ## le stuzi pe le pamoi lerfu pe le lerfu .a le sinxa poi sinxa le valsi
      ##   .i li -1 va'o lo nu no lerfu .e no sinxa cu sinxa le valsi
    sign_e*: int  ## le stuzi poi lidne le romoi lerfu pe le sinxa
    refusal*: int
      ## le krinu be lo nu le valsi cu to'e curmi to `Refusal` toi
      ##   .i li -1 va'o lo nu le valsi cu curmi
    detail*: cstring  ## le lerfu .a le tarmi poi srera to `Reading.detail` toi

  BarView* = object  ## pa linji pe lo se tcidu
    category*: int
    first*: int
    last*: int
    parent*: int
    height*: int
    depth*: int
    rule*: cstring

  PlaceView* = object  ## pa sumti .e pa stuzi poi le sumti cu zvati ke'a to `places.nim` toi
    first*: int  ## le stuna'u pe le pamoi valsi pe le sumti
    last*: int  ## le stuna'u pe le romoi valsi pe le sumti
    head*: int  ## le stuna'u pe le brivla poi ponse le stuzi
    place*: int  ## le stuzi pe le brivla ja'i lo liste
    position*: int  ## le stuzi pe le selbri poi lo cmavo be `SE` cu galfi ke'a
    unit_first*: int  ## le pamoi valsi pe le pagbu poi `position` cu stuzi ke'a
    unit_last*: int  ## le romoi valsi pe le pagbu
    basis*: int  ## le krinu be lo nu le sumti cu zvati le stuzi to `places.Basis` toi
    name*: cstring  ## le glico cmene be le stuzi to `names.nim` toi

  ConvertedView* = object  ## pa brivla poi lo cmavo be `SE` cu galfi ke'a to `places.Converted` toi
    first*: int  ## le stuna'u pe le bartu cmavo be `SE`
    head*: int  ## le stuna'u pe le brivla
    conversions*: seq[int]  ## lo stuzi poi lo cmavo be `SE` cu galfi ke'a ta'i le porsi

  StopView* = object  ## pa stuzi poi le gerna cu sisti bu'u ke'a ne'i pa ju'agri to `#1277D4` toi
    at*: int
      ## le stuzi pe le valsi poi le gerna cu sisti bu'u ke'a
      ##   .i le fanmo be le ju'agri va'o lo nu `is_open` jetnu
    ending*: int  ## le stuzi poi lidne le romoi lerfu pe le ju'agri
    is_open*: bool
      ## le gerna cu sisti bu'u le fanmo be le ju'agri
      ##   .i se ki'u bo le jufra na mulno gi'e na srera
    is_deep*: bool
      ## du'e gensu'a cu vasru le stuzi to `Depth` pe `RefusalText` toi
      ##   .i ca ku no valsi cu ka'e mulgau le jufra
    opened*: int
      ## le stuzi pe le valsi poi le javni poi ca'o kalri cu krasi bu'u ke'a to `Stop.opened` toi
    rule*: cstring  ## le javni poi le gerna cu sisti bu'u ke'a
    wanted*: seq[cstring]  ## ro javni poi le gerna cu denpa ke'a to `Stop.wanted` toi
    expected*: seq[cstring]  ## ro genvla poi le gerna cu ka'e tcidu ke'a bu'u le stuzi

  Model* = object  ## lo se tcidu pe pa selci'a
    text*: cstring
    words*: seq[Word]
    bars*: seq[BarView]
    places*: seq[PlaceView]  ## ro stuzi poi pa sumti cu zvati ke'a
    converted*: seq[ConvertedView]  ## ro brivla poi lo cmavo be `SE` cu galfi ke'a
    is_placed*: bool
      ## le se tcidu cu tcidu le stuzi
      ##   .i va'o lo nu na go'i kei no linji cu ponse lo cmene be lo stuzi
    rows*: int
    nodes*: int  ## lo klani be lo jgena pe le tricu poi na genvla
    sentences*: int  ## lo klani be lo bridi poi no linji cu vasru ke'a
    stops*: seq[StopView]
      ## ro stuzi poi le gerna cu sisti bu'u ke'a ta'i le porsi pe le selci'a
      ##   .i ro ju'agri cu ponse pa stuzi po'o .a no stuzi to `toModel` toi
    is_moved*: bool  ## le se tcidu cu muvdu ja'i pa cenba gi'e na se tcidu
    waiting*: int
      ## lo klani be lo ju'agri poi le gunka na pu tcidu ke'a to `#1430` toi
      ##   .i pa pagbu be lo se spuda po'o cu ponse lo ju'agri poi denpa
    nif*: cstring
      ## le selci'a be fi `NIF` be'o poi le tricu cu jarco ke'a
      ##   .i lo kunti selci'a va'o lo nu le tricu na se jarco

  Paragraph = object  ## pa ju'agri poi le gunka pu tcidu ke'a to `#1277D3` toi
    model: Model
      ## le se tcidu pe le ju'agri
      ##   .i ro stuzi cu cfari bu'u le krasi be le ju'agri
      ##   .i `text` cu kunti
    reading: ReadingMarked  ## le se tcidu poi le papri cu ciska ke'a fi `NIF`
    shift: int  ## le stuzi pe `UTF-8` poi ro valsi pe `reading` cu cfari bu'u ke'a
    nif: string
      ## le linji pe le ju'agri ne'i le selci'a be fi `NIF` ta'i le stuzi `shift`
      ##   .i va'o lo nu ke'a kunti kei le papri na pu ciska ke'a
    is_present: bool  ## le ju'agri cu zvati le selci'a poi le papri ca'o tcidu ke'a

  Job = object  ## pa nu tcidu poi le gunka ca'o zukte ke'a to `#1430` toi
    id: int
    text: cstring
    source: string
    is_structured: bool
    paragraphs: seq[Slice[int]]  ## le stuzi be ro ju'agri ta'i `UTF-8`
    keys: seq[string]  ## le selci'a be ro ju'agri to `PARAGRAPHS_HELD` toi
    held: seq[bool]  ## le du'u ro ju'agri cu zvati `PARAGRAPHS_HELD` kei poi pu se jdice
    units: seq[int]  ## le stuzi ta'i `UTF-16` pe ro lerfu to `unitsByByte` toi
    order: seq[int]  ## le porsi be lo nu tcidu ro ju'agri to `orderRead` toi
    at: int  ## le stuna'u pe le bavla'i ju'agri ne'i `order`
    reads: int  ## lo klani be lo ju'agri poi le nu tcidu cu cnino tcidu ke'a
    sent: seq[bool]  ## le du'u le gunka pu benji ro ju'agri le papri to `paragraphsPosted` toi

  Fill = ref object  ## pa pagbu be pa linji poi zvati pa linji be lo selci'a
    el: JsObject
    host: JsObject
    bar: int
    unit: int
    line: int
    row: int
    left: float
    width: float
    cut: float  ## le zunle be le skari ba le fanmo be le cmene
    lead: float  ## le ni ganra be le sferi pe le cfari va'o lo nu le se ciska cu katna ke'a
    tail: float  ## le ni ganra be le sferi pe le fanmo va'o lo nu le se ciska cu katna ke'a
    dots: seq[JsObject]  ## ro dasri be lo sferi pe le pagbu to `DOTS` toi
    parts: seq[JsObject]
      ## ro pagbu be le linji ne'i le linji be lo selci'a
      ##   .i le liste cu kunti va'o lo nu no samtci cu jitro le papri to `VII.4` toi
    right: float  ## le ni darno be le pritu be le pagbu le pritu be `host` ne'i `host`
    is_alive: bool  ## le romoi nu merli cu facki lo du'u `host` ca'o ponse le tanxe

  Label = ref object  ## pa cmene be pa linji
    el: JsObject
    host: JsObject  ## le pagbu be le linji poi `el` zvati ke'a
    left: float  ## le zunle be le cmene ne'i le pagbu be le linji .a `NaN` pu lo nu ciska ri
    bar: int
    unit: int
    is_alive: bool

  HostToken = object  ## pa stuzi be lo selci'a poi zvati no valsi
    s: int  ## le stuzi ne'i le pagbu be le pixra
    class_name: cstring
    text: cstring
    word: int  ## le valsi poi le sinxa cu sinxa ke'a .a li -1

  LineToken = object  ## pa linji be lo selci'a ba pa valsi
    s: int  ## le stuzi pe le linji fanmo poi lidne ke'a .a li -1
    hosts: seq[HostToken]

  RowToken = object  ## pa ni gapru be pa valsi
    bar: int  ## le linji .a li -1
    category: int
    class_name: cstring
    is_first: bool  ## le valsi cu pamoi valsi le linji
    is_last: bool  ## le valsi cu romoi valsi le linji
    is_joined: bool  ## le linji cu vasru le bavla'i valsi ji'a

  Shown = ref object  ## ro dacti poi pixra pa `Token`
    nodes: seq[JsObject]  ## ro panzi be le dacti be le pagbu ta'i le porsi
    hosts: seq[JsObject]  ## le stuzi be le valsi .e ro stuzi pe `lines` ta'i le porsi
    parents: seq[JsObject]  ## le mamta be ro cmima be `hosts`
    breaks: seq[JsObject]  ## ro linji fanmo
    pieces: seq[JsObject]  ## ro pagbu be lo linji pe `rows` ta'i le porsi
    reaches: seq[(float, float)]
      ## le zunle .e le pritu be ro cmima be `pieces` va'o le zunle be le valsi
      ##   .i le liste cu kunti pu lo nu `built` cu merli
    is_solo: bool  ## ro cmima be `pieces` cu ponse le klesi po'u `solo`

  Stretch = object  ## pa linji ne'i pa linji be lo selci'a to `built` toi
    bar: int
    unit: int
    line: int
    row: int
    left: float
    right: float
    host: JsObject  ## le pagbu poi traji lo ka zunle
    host_left: float
    host_right: float
    parts: seq[JsObject]
    is_started: bool  ## le krasi be le linji cu zvati
    is_ended: bool  ## le fanmo be le linji cu zvati

  Token = ref object  ## le pixra be pa valsi .e le selci'a poi ba zvati le valsi to `tokens` toi
    look: cstring
      ## ro datni poi galfi le ka se viska be le pixra
      ##   .i no stuna'u cu cmima ro datni
      ##   .i se ki'u bo re pixra poi mintu `look` cu pilno le mintu dacti to `patched` toi
    word: int  ## li -1 va'o lo nu le selci'a cu lidne le pamoi valsi
    s: int  ## le stuzi be le valsi ne'i le pagbu
    is_seen: bool  ## le prenu pu tcidu le karda be le valsi to `OPENED` toi
    class_name: cstring
    text: cstring
    gloss: cstring
    english: cstring
    width: int
    rows: seq[RowToken]
    lines: seq[LineToken]
    is_broken: bool  ## `brk` cu sepli le pagbu le bavla'i pagbu
    is_ended: bool  ## `ph` cu zvati le fanmo be le selci'a
    shown: Shown

  Counts = object  ## le klani be ro liste pe pa se tcidu to `paragraphsMerged` toi
    words: int
    bars: int
    places: int
    converted: int
    stops: int

  Blocks = object  ## le cmima pe pa se tcidu poi ro ju'agri cu basti ke'a to `blocksFound` toi
    ats: seq[Counts]  ## le stuna'u be le pamoi cmima be ro ju'agri ne'i ro liste
    removed: seq[Counts]  ## le klani be lo cmima be ro ju'agri ne'i ro liste
    is_same: seq[bool]  ## le cmima be ro ju'agri cu mintu le se tcidu be le ju'agri

  Unit = object  ## pa pagbu be le selci'a poi pa linji be le se ciska cu krasi bu'u ke'a
    first: int  ## le stuna'u pe le pamoi valsi
    last: int  ## le stuna'u pe le romoi valsi .a li -1 va'o lo nu no valsi cu zvati
    s: int  ## le stuzi pe le pamoi lerfu
    e: int  ## le stuzi poi lidne le romoi lerfu

  Key = object  ## pa valsi .a pa linji poi le prenu cu cuxna ke'a
    is_word: bool
    index: int

  Found = object  ## le smuni be pa valsi pe le liste to `toMeaning` toi
    gloss: cstring
    definition: cstring  ## kunti va'o lo lujvo
    parts: cstring
      ## ro pagbu be pa lujvo ta'i le selci'a pe `lujvo.txt`
      ##   .i kunti va'o lo drata valsi
    is_english: bool  ## le liste cu ciska le pagbu sepi'o lo glikikyvla

  Spelling = ref object
    ## le datni poi pa bridi cu pilno ke'a lo nu jarco ro stuzi ca lo nu pixra to `#1256` toi
    ##   .i le papri cu zbasu le cmene be le bridi ba lo nu ro sumti cu ponse le cmene be vo'a
    compact: string  ## le cmene be le bridi ta'i le sinxa po'o mu'u `claim › see › ●●○`
    kind: string  ## le klesi be le jufra .a lo kunti selci'a
    gloss: string
    spoken: string
    conversions: seq[int]
    count: int
    filled: seq[int]
    letters: string  ## le lerfu be le selbri to `#1303` toi
    names: seq[(int, Option[int], string)]
      ## ro culno stuzi .e le linji be le sumti be ri .e le cmene poi le linji cu jarco ke'a
      ##   .i le se skicu cu ponse no linji gi'e no roi cmene vo'a ca lo nu no da cu se cuxna

  Lettering = object  ## le lerfu be ro selbri pe pa tricu to `#1303` toi
    heads: seq[int]  ## ro valsi poi ralju pa selbri pe le tricu ta'i le porsi to `heads` toi
    letters: seq[string]  ## le lerfu be ro valsi pe `heads` to `editor.lettered` toi

  Texts = object  ## le selci'a be ro linji ta'i ci tadji to `#1256` toi
    places: seq[cstring]  ## le se dunda be `placeNames` poi le pluta cu jarco ke'a
    rest: seq[cstring]  ## le cmene ca lo nu no da cu se cuxna
    chosen: seq[cstring]
      ## le cmene ca lo nu le linji cu se cuxna
      ##   .i lo kunti selci'a va'o lo nu le cmene cu du `rest`
    spellings: seq[Option[Spelling]]
      ## le datni poi ro bridi cu pilno ke'a lo nu zbasu le cmene be vo'a ca lo nu pixra

  Lookups = object
    ## ro liste poi facki ro linji .e ro stuzi pe pa se tcidu to `indexed` toi
    ##   .i ro liste cu se zbasu ca pa nu tcidu ro linji .e ro stuzi
    ##   .i ba bo pa pagbu be lo se spuda cu basti le cmima pe ro ju'agri poi cenba po'o
    ##       to `indexSpliced` toi
    ##   .i se ki'u bo pa nu sisku cu tcidu pa cmima po'o gi'e na tcidu ro linji
    chains: seq[seq[int]]  ## ro linji poi vasru ro valsi
    kids: seq[seq[int]]  ## ro panzi be ro linji ta'i le porsi pe le se ciska
    lut_sumti_by_first: seq[seq[(int, int)]]
      ## le romoi valsi .e le sumti linji poi traji lo ka bartu ku'o pe ro porsi be lo valsi
      ##   .i ro porsi cu cfari ro valsi
    lut_places_by_head: seq[seq[int]]  ## ro stuzi pe ro brivla ta'i le porsi pe `places`
    lut_places_by_first: seq[seq[int]]  ## ro stuzi poi cfari ro valsi ta'i le porsi pe `places`
    lut_root_by_bar: seq[int]  ## le linji poi vasru ro linji gi'e se vasru no linji
    lut_converted_by_head: seq[int]  ## le cmima pe `converted` pe ro brivla .a li -1

  View = ref object  ## le pixra pe pa se tcidu
    box: JsObject
    model: Model
    lookups: Lookups
    fills: seq[Fill]
    labels: seq[Label]
    raf_width: int  ## le nu pixra poi `observed` cu denpa ke'a ba lo nu le ni ganra cu cenba
    hovered: Option[Key]
    clicked: Option[Key]
    picked: proc(key: Key)  ## cuxna pa valsi .a pa linji poi le ctuca cu jarco ke'a
    always: seq[int]
      ## ro linji poi le cmene be ke'a cu stali
      ##   .i va'o lo nu `IS_MEANING` jetnu kei ro sumti poi ponse le cmene be pa stuzi cu stali
      ##       to `#1186` toi
      ##   .i ro linji pe pa tricu poi se ciska po'o cu zvati ri to `labeled` toi
      ##   .i le porsi be ri na sinxa da
    is_always: seq[bool]  ## ro linji pe `always` ta'i le stuna'u be le linji
    is_named: seq[bool]
      ## ro linji pe `always` .e ro linji poi le cuxna pe `key_named` cu vasru ke'a
      ##   .i pa nu pixra pa pagbu cu tcidu ri gi'e zbasu no liste be ro linji to `#1489` toi
    bars_reached: seq[int]  ## ro linji poi le cuxna pe `key_named` cu vasru ke'a
    width: int
    observer: JsObject
    lut_label_by_bar: JsObject  ## le cmene be ro linji to `initPlaces` toi
    texts: Texts  ## le selci'a be ro linji pe ro tricu poi se ciska to `labeled` toi
    is_rooted: seq[bool]
      ## ro linji poi no linji cu vasru ke'a zi'e poi le tricu be ke'a cu se ciska
    units: seq[Unit]
    elements: seq[JsObject]  ## le dacti pe ro pagbu ca lo nu ri se pixra .a ri na se pixra
    heights: seq[float]  ## le ni clani be ro pagbu ca lo nu ri na se pixra
    is_loaded: seq[bool]
    is_built: seq[bool]
    is_whole: bool  ## ro pagbu cu stali lo nu se pixra to `loadedAll` toi
    chunks: seq[JsObject]  ## ro girzu be lo pagbu ta'i le porsi to `WORDS_CHUNK` toi
    is_chunk_near: seq[bool]  ## ro girzu poi zvati le se viska pe `SCREENS_KEPT`
    watcher: JsObject  ## le `IntersectionObserver` poi jitro ro girzu to `unitsLoaded` toi
    chunks_flipped: seq[JsObject]  ## ro girzu poi binxo lo ka jibni .a lo ka darno pu le pixra
    lut_unit_by_bar: seq[int]  ## le pagbu poi le cmene be ro linji cu zvati ke'a
    lut_line_by_bar: seq[int]  ## le linji poi le cmene be ro linji cu zvati ke'a
    bars_placed: seq[int]  ## ro linji poi le cmene be ke'a cu ponse pa pagbu .e pa linji
    lut_slot_by_bar: seq[int]
      ## le stuna'u be ro linji ne'i le liste poi `namedUnits` cu zbasu ke'a .a li -1
      ##   .i ro cmima cu du li -1 ca lo nu `namedUnits` na gunka
    rows_open: seq[seq[bool]]
      ## ro ni gapru poi kalri ne'i ro pagbu poi se pixra to `rowsWanted` toi
    key_named: Option[Key]  ## le cuxna poi le romoi nu cmene cu pilno ke'a
    nodes_marked: seq[JsObject]
      ## ro dacti poi le ca cuxna cu galfi le klesi be ke'a to `markedIn` toi
    raf_load: int  ## le nu pixra poi `unitsLoaded` cu denpa ke'a .a li 0
    revision: int
      ## le namcu poi zenba ca ro nu cenba le se tcidu .a le pagbu .a le ni ganra to `II.6` toi
    ahead: Option[tuple[unit: int, element: JsObject, revision: int]]
      ## le dacti poi `unitsLoaded` cu zbasu ke'a gi'e na jarco ri
      ##     .e le namcu `revision` pe le nu zbasu



#[ ni'o ni'o ni'o lo korbi be `JS` ]#

let  # lo dacti pe le samtci
  DOCUMENT_PAGE {.nodecl, importc: "(typeof document === 'undefined' ? null : document)".}:
      JsObject
    ## `document` pe le papri
    ##   .i `null` ne'i le gunka
  SELF {.nodecl, importc: "self".}: JsObject  ## le gunka .a le papri
  IS_DRIVEN {.nodecl, importc: "(self.navigator.webdriver === true)".}: bool
    ## jetnu va'o lo nu pa samtci mu'u `Playwright` cu jitro le papri to `VII.4` toi
    ##   .i le papri cu tcidu ri ca ro nu pilno
  IS_APPLE {.nodecl, importc: "(/Mac|iPhone|iPad/.test(self.navigator.platform))".}: bool
    ## jetnu va'o lo nu le skami cu pilno `Cmd` ca lo nu lo drata cu pilno `Ctrl`

proc emptyObject(): JsObject {.importjs: "({})".}
  ## zbasu pa kunti dacti pe `JS`
proc byId(id: cstring): JsObject {.importjs: "document.getElementById(#)".}
  ## dunda le dacti poi `id` cmene ke'a
proc query(root: JsObject, selector: cstring): JsObject {.importjs: "#.querySelector(#)".}
  ## dunda le pamoi dacti poi mapti `selector`
proc queryAll(root: JsObject, selector: cstring): seq[JsObject]
    {.importjs: "Array.from(#.querySelectorAll(#))".}
  ## dunda ro dacti poi mapti `selector`
proc focused(node: JsObject) {.importjs: "#.focus()".}
  ## punji le cuxna pe le skami ne'i `node`
proc isLost(node: JsObject): bool {.importjs:
  "(function(n) { return !n || n === document.body || !!n.closest('[hidden]'); })(#)".}
  ## jdice lo du'u no dacti poi se viska cu ponse le cuxna pe le batke
proc outer(node: JsObject): JsObject {.importjs:
  "(function(n) { return n.closest('label') || n; })(#)".}
  ## le dacti poi vasru `node` gi'e se viska
proc matchesOn(node: JsObject, selector: cstring): bool {.importjs: "#.matches(#)".}
  ## jdice lo du'u le dacti cu mapti `selector`
proc focusedStill(node: JsObject) {.importjs: "#.focus({ preventScroll: true })".}
  ## punji le cuxna pe le skami ne'i `node` gi'e na muvdu le papri
proc created(tag: cstring): JsObject {.importjs: "document.createElement(#)".}
  ## zbasu pa dacti pe `HTML`
proc texted(text: cstring): JsObject {.importjs: "document.createTextNode(#)".}
  ## zbasu pa dacti pe lo selci'a
proc append(parent, child: JsObject) {.importjs: "#.append(#)".}
  ## jmina `child` le fanmo be `parent`
proc changedOn(node: JsObject) {.importjs:
  "#.dispatchEvent(new Event('change', { bubbles: true }))".}
  ## rinka pa nu cenba be `node` ta'i le samtci
proc clipboardWritten(text: cstring) {.importjs: "(function(t) { try { " &
    "navigator.clipboard.writeText(t).catch(function() {}); } catch (e) {} })(#)".}
  ## fukpi `text` fi le vreji pe le samtci
  ##   .i lo samtci poi to'e curmi cu fukpi no da
proc scrolledIntoView(node: JsObject) {.importjs: "#.scrollIntoView({ block: 'nearest' })".}
  ## muvdu le dacti fi le se viska
proc prepend(parent, child: JsObject) {.importjs: "#.prepend(#)".}
  ## jmina `child` le krasi be `parent`
proc removed(node: JsObject) {.importjs: "#.remove()".}
  ## vimcu le dacti
proc keysDropped(node: JsObject) {.importjs: "#.querySelectorAll('[data-w], [data-b]')" &
    ".forEach(function(n) { n.removeAttribute('data-w'); n.removeAttribute('data-b'); })".}
  ## vimcu le stuna'u be ro valsi .e ro linji pe `node`
proc isStale(node: JsObject): bool {.importjs: "(#.is_stale === true)".}
  ## jdice lo du'u `keysDropped` pu vimcu ro stuna'u pe le dacti be pa pagbu to `staled` toi
proc staleSet(node: JsObject, is_stale: bool) {.importjs: "(#.is_stale = #)".}
  ## ralte lo du'u ro stuna'u pe le dacti cu se vimcu
proc emptied(node: JsObject) {.importjs: "#.replaceChildren()".}
  ## vimcu ro panzi be le dacti
proc changedTo(node: JsObject, text: cstring): bool {.discardable, importjs:
  "(function(n, t) { if (n.drawnAs === t) return false; n.drawnAs = t; return true; })(#, #)".}
  ## morji lo du'u ro panzi be `node` cu se pixra ta'i `text` gi'e jdice lo du'u ri cnino
proc replaced(node, child: JsObject) {.importjs: "#.replaceChildren(#)".}
  ## basti ro panzi be le dacti `child`
proc closest(node: JsObject, selector: cstring): JsObject {.importjs: "#.closest(#)".}
  ## dunda le dacti poi mapti `selector` gi'e vasru `node`
proc attribute(node: JsObject, name, value: cstring) {.importjs: "#.setAttribute(#, #)".}
  ## punji pa ckaji
proc attributeOf(node: JsObject, name: cstring): cstring {.importjs: "#.getAttribute(#)".}
  ## dunda pa ckaji to `null` va'o lo nu le dacti cu ponse no ckaji toi
proc attributeInt(node: JsObject, name: cstring): int {.importjs: "(+#.getAttribute(#))".}
  ## dunda pa ckaji ta'i lo namcu
proc pressed(button: JsObject, is_on: bool) {.importjs:
  "#.setAttribute('aria-pressed', String(#))".}
  ## cusku lo du'u pa batke cu se cuxna
proc hasAttribute(node: JsObject, name: cstring): bool {.importjs: "#.hasAttribute(#)".}
  ## jdice lo du'u le dacti cu ponse le ckaji
proc toggled(node: JsObject, name: cstring, is_on: bool) {.importjs: "#.classList.toggle(#, #)".}
  ## punji ja vimcu pa klesi pe `CSS`
proc attributeKept(node: JsObject, name, value: cstring) {.importjs: "(function(n, k, v) { " &
    "if (n.getAttribute(k) !== v) n.setAttribute(k, v); })(#, #, #)".}
  ## punji pa ckaji va'o lo nu le ckaji cu cenba po'o
  ##   .i ki'u bo pa nu ciska le mintu cu rinka lo nu le skami cu kanji le tarmi
proc unattributed(node: JsObject, name: cstring) {.importjs: "#.removeAttribute(#)".}
  ## vimcu pa ckaji
proc tokensOf(node: JsObject): seq[Token] {.importjs: "(#.tokens || [])".}
  ## le pixra be ro valsi pe pa pagbu to `columns` toi
proc tokensSet(node: JsObject, tokens: seq[Token]) {.importjs: "(#.tokens = #)".}
  ## ralte le pixra be ro valsi pe pa pagbu
proc fillOf(node: JsObject): Fill {.importjs: "(#.fill || null)".}
  ## le tanxe poi `node` ponse ke'a
proc fillSet(node: JsObject, fill: Fill) {.importjs: "(#.fill = #)".}
  ## ralte le tanxe poi `node` ponse ke'a
proc labelOf(node: JsObject): Label {.importjs: "(#.label_shown || null)".}
  ## le cmene poi `node` ponse ke'a
proc labelSet(node: JsObject, label: Label) {.importjs: "(#.label_shown = #)".}
  ## ralte le cmene poi `node` ponse ke'a
proc isHeld(hosts, parents: seq[JsObject], texts: seq[cstring]): bool {.importjs:
    "(function(h, p, t) { return h.every(function(n, k) { " &
    "return n.parentNode === p[k] && n.textContent === t[k]; }); })(#, #, #)".}
  ## jdice lo du'u ro cmima be `hosts` cu zvati le mamta be vo'a gi'e vasru le selci'a be vo'a
proc rowsStyled(node: JsObject): seq[int] {.importjs: "Array.from(#.style)" &
    ".filter(function(n) { return n.indexOf('--h') === 0; })" &
    ".map(function(n) { return +n.slice(3); })".}
  ## ro ni gapru poi kalri ne'i le dacti be pa pagbu to `rowsBuilt` toi
proc childrenSet(node: JsObject, children: seq[JsObject]) {.importjs: "(function(n, l) { " &
    "var kept = new Set(l); " &
    "Array.from(n.childNodes).forEach(function(c) { if (!kept.has(c)) c.remove(); }); " &
    "var at = n.firstChild; l.forEach(function(c) { " &
    "if (c === at) at = at.nextSibling; else n.insertBefore(c, at); }); })(#, #)".}
  ## `children` cu binxo ro panzi be `node`
  ##   .i pa panzi poi stali le stuzi be vo'a cu na muvdu gi'e se ki'u bo na se ganra
proc hasClass(node: JsObject, name: cstring): bool {.importjs: "#.classList.contains(#)".}
  ## jdice lo du'u le dacti cu ponse le klesi
proc styled(node: JsObject, name, value: cstring) {.importjs: "#.style.setProperty(#, #)".}
  ## punji pa ckaji pe `CSS`
proc unstyled(node: JsObject, name: cstring) {.importjs: "#.style.removeProperty(#)".}
  ## vimcu pa ckaji pe `CSS`
proc styleOf(node: JsObject, name: cstring): cstring
    {.importjs: "getComputedStyle(#).getPropertyValue(#)".}
  ## dunda pa ckaji pe `CSS` poi le papri cu pilno ke'a
proc styleOwn(node: JsObject, name: cstring): cstring {.importjs: "#.style.getPropertyValue(#)".}
  ## dunda pa ckaji pe `CSS` poi le dacti po'o cu ponse ke'a gi'e na tcidu le dizlo
proc rect(node: JsObject): JsObject {.importjs: "#.getBoundingClientRect()".}
  ## dunda le kurfa be le dacti
proc listenedUntimed(node: JsObject, name: cstring, handler: proc(event: JsObject),
    is_early: bool) {.importjs: "#.addEventListener(#, #, #)".}
  ## jmina pa fancu pe pa nu fasnu gi'e na ralte le temci be ri to `listened` toi
proc prevented(event: JsObject) {.importjs: "#.preventDefault()".}
  ## rivbi lo nu le papri cu gunka le nu fasnu
proc now(): float {.importjs: "performance.now()".}
  ## dunda le ca temci to `ms` toi
proc frameAsked(handler: proc()): int {.importjs: "requestAnimationFrame(#)".}
  ## gunka `handler` ca le bavla'i nu le papri cu pixra gi'e na ralte le temci to `framed` toi
proc unframed(id: int) {.importjs: "cancelAnimationFrame(#)".}
  ## rivbi pa nu gunka ca lo nu pixra
proc laterUntimed(handler: proc(), milliseconds: int): int {.importjs: "setTimeout(#, #)".}
  ## gunka `handler` ba lo temci gi'e na ralte le temci to `later` toi
proc unlater(id: int) {.importjs: "clearTimeout(#)".}
  ## rivbi pa nu gunka ba lo temci
proc isStill(): bool {.importjs:
  "!!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches)".}
  ## jdice lo du'u le prenu cu cpedu lo nu no da muvdu
proc isNarrow(): bool {.importjs:
  "!!(window.matchMedia && matchMedia('(max-width: 760px)').matches)".}
  ## jdice lo du'u le karda cu cpana le dizlo be le papri
  ##   .i li 760 cu mintu le namcu pe `pages/editor.html`
proc scrolledBy(shift: float, is_still: bool) {.importjs:
  "window.scrollBy({ top: #, behavior: # ? 'auto' : 'smooth' })".}
  ## muvdu le papri gi'e pilno `shift`
proc scrolledAt(): float {.importjs: "(window.scrollY)".}
  ## le stuzi pe le gapru be le se viska ne'i le papri
proc spareBelow(): float {.importjs:
  "(document.documentElement.scrollHeight - innerHeight - scrollY)".}
  ## le ni le papri cu ka'e muvdu fi le dizlo to `px` toi
proc rectAt(node: JsObject, at: int): JsObject {.importjs:
  "(function(n, a) { var r = document.createRange(); r.setStart(n, a); r.collapse(true); " &
  "var b = r.getClientRects()[0]; if (b && b.height) return b; " &
  "var e = n.nodeType === 3 ? n.parentElement : (n.childNodes[a] || n.childNodes[a - 1] || n); " &
  "return e.nodeType === 1 ? e.getBoundingClientRect() : r.getBoundingClientRect(); " &
  "})(#, #)".}
  ## le kurfa be pa stuzi pe le papri
  ##   .i pa kunti linji cu vasru no lerfu
  ##   .i se ki'u bo le kurfa be ri cu du le kurfa be le linji fanmo
proc boxes(node: JsObject): seq[JsObject] {.importjs: "Array.from(#.getClientRects())".}
  ## ro kurfa be pa dacti ta'i lo linji be lo selci'a
proc viewTop(): float {.importjs: "(window.visualViewport ? visualViewport.offsetTop : 0)".}
  ## le gapru be le se viska poi le jbobatke pe pa fonxa na gapru ke'a
proc viewBottom(): float {.importjs: "(window.visualViewport ? " &
  "visualViewport.offsetTop + visualViewport.height : innerHeight)".}
  ## le dizlo be le se viska poi le jbobatke pe pa fonxa na gapru ke'a
proc selection(): JsObject {.importjs: "getSelection()".}
  ## dunda le cuxna pe le papri
proc caretRect(editor: JsObject): JsObject =
  ## le kurfa be le korbi ne'i le se viska .a `nil` va'o lo nu no korbi cu zvati `editor`
  let sel = selection()
  if sel.rangeCount.to(int) == 0 or not editor.contains(sel.focusNode).to(bool): return nil
  rectAt(sel.focusNode, sel.focusOffset.to(int))
proc caretTop(editor: JsObject): float =
  ## le gapru be le korbi ne'i le se viska .a `NaN` va'o lo nu no korbi cu zvati `editor`
  let rect = caretRect(editor)
  if rect.isNil: NaN else: rect.top.to(float)
proc range(): JsObject {.importjs: "document.createRange()".}
  ## zbasu pa kunti stuzi pe le papri
proc slice(text: cstring, a, b: int): cstring {.importjs: "#.slice(#, #)".}
  ## dunda le pagbu be le selci'a poi zvati `a` bi'o `b` noi pagbu pe `UTF-16`
proc lengthUnits(text: cstring): int {.importjs: "#.length".}
  ## kancu lo pagbu pe `UTF-16` ne'i le selci'a
proc unitAt(text: cstring, at: int): int {.importjs: "#.charCodeAt(#)".}
  ## dunda pa pagbu pe `UTF-16`
proc join(a, b: cstring): cstring {.importjs: "(# + #)".}
  ## jorne re selci'a
proc isSpace(text: cstring, at: int): bool {.importjs: "/\\s/.test(#.charAt(#))".}
  ## jdice lo du'u lo lerfu cu kunti
proc lines(text: cstring): seq[cstring] {.importjs: "#.split('\\n')".}
  ## katna le selci'a bu'u ro linji fanmo
proc startsParagraph(text: cstring, a, b: int): seq[int] {.importjs: "(function(t, a, b) { " &
  "var r = /\\n[ \\t\\r]*\\n[ \\t\\r\\n]*/g, s = t.slice(a, b), o = [], m; " &
  "while ((m = r.exec(s)) !== null) { var k = m.index + m[0].length; " &
  "if (a > 0 || /\\S/.test(s.slice(0, m.index))) o.push(a + k); } return o; })(#, #, #)".}
  ## le stuzi be ro ju'agri cfari poi zmadu `a` gi'e na zmadu `b` to `units` toi
  ##   .i pa kunti linji cu sepli re ju'agri
  ##   .i ku'i pa kunti linji cu sepli no ju'agri va'o lo nu no lerfu poi na kunti cu zvati pu ke'a
  ##   .i `RegExp` cu sisku ki'u lo nu pa nu tcidu ro lerfu ta'i `Nim` cu fukpi ro lerfu
proc initHeights(): JsObject {.importjs: "new Map()".}
  ## zbasu pa kunti `Map`
  ##   .i le selci'a be pa pagbu cu ckiku le ni clani be ri
  ##   .i `Map` cu pilno le ckiku pe `JavaScript` ki'u lo nu le ckiku pe `Nim` cu fukpi le selci'a
proc heightSet(heights: JsObject, text: cstring, height: float) {.importjs: "#.set(#, #)".}
  ## punji le ni clani be le pagbu poi le selci'a be ke'a cu du `text`
proc heightKept(heights: JsObject, text: cstring): JsObject {.importjs: "#.get(#)".}
  ## le ni clani be le pagbu poi le selci'a be ke'a cu du `text`
  ##   .i le se spuda cu du `undefined` va'o lo nu le ni clani na se punji
proc initPlaces(): JsObject {.importjs: "new Map()".}
  ## pa liste poi ci namcu cu ckiku pa stuna'u ke'a
  ##   .i le krinu cu du lo nu `hash` pe `Nim` cu masno ne'i `JavaScript`
proc placeKept(places: JsObject, unit, line, at: int): int {.importjs:
  "(function(m, u, l, a) { var k = m.get((u * 65536 + l) * 1048576 + a); " &
  "return k === undefined ? -1 : k; })(#, #, #, #)".}
  ## le stuna'u poi `placeSet` cu punji ke'a .a li -1
  ##   .i `line` cu mleca li 65536
  ##   .i `at` cu mleca li 1048576
  ##   .i ji'a va'o lo nu `lineIndex` cu facki no linji kei `line` cu du li -1
  ##   .i `built` cu cipra le rairtei
proc labelKept(labels: JsObject, bar: int): Label {.importjs: "(#.get(#) || null)".}
  ## le cmene be pa linji .a `nil`
proc labelSet(labels: JsObject, bar: int, label: Label) {.importjs: "#.set(#, #)".}
  ## punji le cmene be pa linji
proc placeSet(places: JsObject, unit, line, at, value: int) {.importjs:
  "#.set((# * 65536 + #) * 1048576 + #, #)".}
  ## punji pa stuna'u
proc initWidths(): JsObject {.importjs: "new Map()".}
  ## zbasu pa kunti `Map` poi pa lerfu cu ckiku le ni ganra be ri to `#1457D4 a` toi
proc widthSet(widths: JsObject, letter: cstring, width: float) {.importjs: "#.set(#, #)".}
  ## punji le ni ganra be le lerfu `letter`
proc widthKept(widths: JsObject, letter: cstring): JsObject {.importjs: "#.get(#)".}
  ## le ni ganra be le lerfu `letter`
  ##   .i le se spuda cu du `undefined` va'o lo nu le ni ganra na se punji
proc widthsCleared(widths: JsObject) {.importjs: "#.clear()".}
  ## vimcu ro ni ganra
proc lineEnds(text: cstring): cstring {.importjs: "#.replace(/\\r\\n?/g, '\\n')".}
  ## basti ro linji fanmo pe `CR` lo linji fanmo pe `LF`
proc data(event: JsObject): JsObject {.importjs: "#.data".}
  ## dunda le datni pe pa nu fasnu
proc pushed[T](items: seq[T], item: T) {.importjs: "#.push(#)".}
  ## jmina `item` le fanmo be `items` gi'e na fukpi ri to `nimCopy` toi
proc cloned[T](item: T): T {.importjs: "Object.assign({}, #)".}
  ## fukpi ro cmima be `item` gi'e na fukpi lo liste poi ri vasru
proc clonedDeep[T](item: T): T {.importjs: "structuredClone(#)".}
  ## fukpi `item` .e ro liste poi ri vasru
proc splicedOver[T](items: seq[T], at, count: int, added: seq[T])
    {.importjs: "#.splice(#, #, ...#)".}
  ## basti le pagbu be `items` poi `at` .e `count` cu skicu ke'a ro cmima be `added`
proc joined(items: seq[cstring]): cstring {.importjs: "#.join('')".}
  ## jorne ro selci'a pe `items`
proc unitCaret(): int {.importjs: "(function() { var s = getSelection(); " &
    "if (!s.rangeCount) return -1; var n = s.focusNode; " &
    "var e = n.nodeType === 1 ? n : n.parentElement, u = e && e.closest('.unit'); " &
    "return u ? +u.dataset.u : -1; })()".}
  ## le stuna'u be le pagbu poi le korbi cu zvati ke'a .a li -1
proc placedBefore(node, other: JsObject) {.importjs: "#.before(#)".}
  ## punji `other` pu `node` ne'i le mintu dacti
proc followed(node, next: JsObject) {.importjs: "#.after(#)".}
  ## punji `next` ba `node` ne'i le mamta be `node`
proc plain(event: JsObject): cstring {.importjs:
  "(function(e) { " &
  "return (e.dataTransfer && e.dataTransfer.getData('text/plain')) || e.data || ''; })(#)".}
  ## dunda le selci'a pe pa nu punji


var  # le ralte be lo nu gunka be ro pixra to `#1489` toi
  TIMES_FRAME: FrameTimes
    ## le temci .e le gunka be le romoi pixra
    ##   .i ri cenba ca ro pixra poi le liste cu kalri
  IS_CURVE_SHOWN = false  ## le liste cu kalri
  DEPTH_TIMED = 0  ## le klani be lo nu gunka poi ca cfari gi'e na fanmo
  TIME_TIMED_END = 0.0  ## le temci be le romoi nu gunka poi fanmo to `ms` toi
  COUNTERS: JsObject
    ## le klani be lo se zbasu poi no pixra pu ralte ke'a to `countersOpened` toi


proc countersOpened(size, copies, objects, elements: int): JsObject {.importjs:
  "(function(size, copies, objects, elements) { var copy = nimCopy, " &
  "c = { made: new Int32Array(size), shut: function() { nimCopy = copy; " &
  "delete document.createElement; } }; " &
  "nimCopy = function(d, s, t) { var r = copy(d, s, t); " &
  "if (r !== s && r !== null && typeof r === 'object') { c.made[copies] += 1; " &
  "if (r !== d) c.made[objects] += 1; } return r; }; " &
  "document.createElement = function() { c.made[elements] += 1; " &
  "return Document.prototype.createElement.apply(document, arguments); }; return c; })(@)".}
  ## cfari lo nu kancu ro nu fukpi .e ro se zbasu to `#1489D12 a` toi
  ##   .i `size` cu klani lo klesi pe `Count`
  ##   .i ro drata cu stuzi pa klesi
  ##   .i ti basti `nimCopy` .e `createElement` ca lo nu le liste cu kalri po'o to `VII.4` toi
  ##   .i se ki'u bo ca lo nu le liste cu ganlo kei pa nu fukpi cu pilno le fancu pe `Nim`
  ##   .i pa nu fukpi poi pa drata nu fukpi cu vasru ke'a cu se kancu ji'a
  ##   .i pa nu pilno `nimCopy` cu na nu fukpi ca lo nu le se dunda cu namcu ja judri
  ##   .i se ki'u bo ri na se kancu
  ##   .i pa dacti poi pa nu fukpi cu ciska ke'a bu'u le pu dacti cu na cnino dacti
  ##   .i pa samtci na ka'e tcidu le klani be ro dacti be vo'a
  ##   .i ki'u bo le liste na kancu lo dacti .a lo lerpoi poi pa nu fukpi na zbasu ke'a
proc shut(counters: JsObject) {.importjs: "#.shut()".}
  ## sisti lo nu kancu gi'e xruti le re fancu


proc countsGiven(work: Work) =
  ## jmina ro se zbasu poi no pixra pu ralte ke'a ku'o le pixra poi ca fasnu ta'i le klesi `work`
  ##   .i ti fasnu re roi ca ro nu gunka gi'e zbasu no da
  for count in Count:
    let made = COUNTERS.made[ord(count)].to(int)
    if made == 0: continue
    COUNTERS.made[ord(count)] = 0
    TIMES_FRAME.added(work, count, made)


proc countedWithin(node: JsObject) =
  ## kancu ro dacti poi `innerHTML` pu zbasu ke'a ne'i `node`
  ##   .i ki'u bo `innerHTML` na pilno `createElement`
  ##   .i no da se kancu ca lo nu le liste cu ganlo
  if not IS_CURVE_SHOWN: return
  let slot = ord(Count.Elements)
  COUNTERS.made[slot] = COUNTERS.made[slot].to(int) + node.queryAll("*").len


template timed(work: Work, body: untyped) =
  ## gunka `body` gi'e ralte le temci be ri ta'i le klesi `work` ca lo nu le liste cu kalri po'o
  ##   .i pa nu gunka poi pa drata nu gunka cu cfari ke'a cu zvati le klesi be le cfari
  ##   .i ki'u bo no temci cu se kancu re roi
  ##   .i ca lo nu le liste cu ganlo kei ti jdice pa roi po'o to `Article VII.4` toi
  ##   .i ji'a ti ralte ro se zbasu ta'i le mintu klesi to `countsGiven` toi
  ##   .i lo se zbasu poi no nu gunka poi se ralte cu zbasu ke'a cu zvati le klesi `Untimed`
  if IS_CURVE_SHOWN and DEPTH_TIMED == 0:
    countsGiven(Work.Untimed)
    let start = now()
    inc DEPTH_TIMED
    try:
      body
    finally:
      dec DEPTH_TIMED
      TIME_TIMED_END = now()
      TIMES_FRAME.added(work, TIME_TIMED_END - start)
      countsGiven(work)
  else: body


proc listened(node: JsObject, name: cstring, work: Work, handler: proc(event: JsObject),
    is_early = false) =
  ## jmina pa fancu pe pa nu fasnu gi'e ralte le temci be ri ta'i le klesi `work`
  ##   .i ro fancu pe pa nu fasnu cu ponse pa klesi
  ##   .i ki'u bo pa nu gunka poi no klesi cu ponse ke'a na ka'e se zbasu
  ##   .i va'o lo nu `is_early` jetnu kei le fancu cu gunka pu ro fancu pe lo se vasru be `node`
  node.listenedUntimed(name, proc(event: JsObject) = timed(work): handler(event), is_early)


proc framed(work: Work, handler: proc()): int =
  ## gunka `handler` ca le bavla'i nu le papri cu pixra gi'e ralte le temci be ri
  frameAsked(proc() = timed(work): handler())


proc later(work: Work, handler: proc(), milliseconds: int): int =
  ## gunka `handler` ba lo temci gi'e ralte le temci be ri
  laterUntimed(proc() = timed(work): handler(), milliseconds)



var  # lo selra'e pe le papri pe lo nu ciska
  LANGUAGE_SHOWN = Language.Lojban
    ## le bangu pe ro cmene
  IS_MEANING = false
    ## jdice lo du'u ro sumti cu jarco le cmene be le stuzi be vo'a to `#1186` toi
    ##   .i ro drata linji cu jarco le klesi be vo'a
  IS_STRUCTURE = false  ## le papri cu jarco le tricu
  TAB_SHOWN = cstring("boxes")  ## le pagbu be le tricu poi se jarco
  STACK: seq[Key]  ## ro cuxna poi pu se cuxna ca lo nu `Alt+↑` cuxna lo barda pagbu
  IS_PAUSED = false
    ## le prenu cu sisti lo nu cenba le selci'a ze'a `PAUSE_OPEN`
    ##   .i le papri cu jarco pa jufra poi na mulno va'o la'e di'u po'o
  TIMER_PAUSE = 0  ## le temci poi jarco lo jufra poi na mulno ba lo nu le prenu cu sisti
  ROWS: seq[proc()]  ## le se zukte pe ro linji be le liste be lo se zukte
  IS_SOUGHT = false  ## jdice lo du'u pa nu sisku cu denpa lo nu le lerfu cu se pixra
  AT = -1  ## le linji poi se cuxna ne'i le liste be lo se zukte
  IS_TOUCHED = false
    ## le romoi se zukte be le prenu cu nu pencu
    ##   .i ca ri le papri cu cuxna no stuzi be lo nu ciska
    ##   .i ki'u bo pa fonxa cu mipri xadba le se viska ca lo nu pa stuzi be lo nu ciska cu se cuxna
  IS_ONLY_NEW = false  ## le glico valsi be ro valsi poi le prenu pu kalri le karda be ke'a cu mipri
  OPENED = initHashSet[string]()  ## ro valsi poi le prenu pu kalri le karda be ke'a
  IS_NIF_WANTED = false  ## le papri cu fukpi le selci'a be fi `NIF` ca lo nu ri se tcidu



#[ ni'o ni'o ni'o lo nu tcidu ]#

func counted(node: Node): int =
  ## lo klani be lo jgena poi na genvla gi'e zvati `node`
  if node.is_terminal: return 0
  result = 1
  for k in 0 ..< node.children.len: result += node.children[k].counted


proc toParagraph(text: string, is_placed: bool): Paragraph =
  ## tcidu pa ju'agri ta'i `readTextMarked` gi'e gunma le tricu ta'i lo linji
  ##   .i ro stuzi cu cfari bu'u le krasi be le ju'agri
  ##   .i va'o lo nu `is_placed` jetnu kei tcidu ji'a le stuzi poi ro sumti cu zvati ke'a
  template model: untyped = result.model
    ## datcme le se tcidu pe le ju'agri
  template start(at: int): int =
    ## le stuzi pe le pamoi valsi pe le pagbu `at` .a le fanmo be le ju'agri
    if at < reading.units.len and reading.units[at].words.len > 0:
      model.words[reading.units[at].words[0]].s
    else: units[text.len]
  let
    reading = text.readTextMarked
    layers = reading.toLayers
    units = text.unitsByByte
  model = Model(rows: layers.rows, nodes: reading.tree.counted, is_placed: is_placed)
  for occurrence in reading.occurrences:
    let
      sign = occurrence.sign
      word = occurrence.reading
    model.words.add Word(s: units[min(occurrence.start, text.len)],
        e: units[min(occurrence.finish, text.len)], group: ord(word.toGroup),
        gloss: cstring(word.toGloss), text: cstring(occurrence.text),
        spoken: cstring(occurrence.toSpoken),
        sign_s: if sign.isSome: units[min(sign.get.a, text.len)] else: -1,
        sign_e: if sign.isSome: units[min(sign.get.b + 1, text.len)] else: -1,
        refusal: if word.is_word: -1 else: ord(word.refusal),
        detail: if word.is_word: cstring("") else: cstring(word.detail))
  for bar in layers.bars:
    model.bars.add BarView(category: ord(bar.category), first: bar.first, last: bar.last,
        parent: bar.parent, height: bar.height, depth: bar.depth, rule: cstring(bar.rule))
    if bar.category == Category.Bridi and bar.parent < 0: inc model.sentences
  for found in (if is_placed: reading.toPlaces else: @[]):
    model.places.add PlaceView(first: found.first, last: found.last, head: found.head,
        place: found.place, position: found.position, unit_first: found.unit.first,
        unit_last: found.unit.last, basis: ord(found.basis), name: cstring(
          namePlace(reading.occurrences[found.head].toSpoken, found.place).get(NAME_NONE)))
  for found in (if is_placed: reading.toConverted else: @[]):
    model.converted.add ConvertedView(first: found.first, head: found.head,
        conversions: found.conversions)
  if reading.tree.stop.isSome:
    # le gerna cu sisti bu'u le pamoi valsi pe pa pagbu .a le fanmo be le ju'agri
    #   .i `Stop` na cusku le krinu
    #   .i se ki'u bo `is_deep` cu tcidu lo nu le gerna cu denpa no da
    #   .i pa gensu'a poi vasru no valsi cu ka'e cfari ba le romoi valsi
    #   .i se ki'u bo le romoi valsi cu se sinxa va'o lo nu `is_deep` jetnu
    let
      stop = reading.tree.stop.get
      is_deep = stop.wanted.len == 0 and stop.expected.len == 0
      at = if is_deep: min(stop.at, reading.units.high) else: stop.at
    var found = StopView(at: start(at), ending: units[text.len], is_open: at >= reading.units.len,
        is_deep: is_deep, opened: start(min(stop.opened, at)), rule: cstring(reading.tree.rule))
    for rule in stop.wanted: found.wanted.add cstring(rule)
    for terminal in stop.expected: found.expected.add cstring($terminal)
    model.stops.add found
  result.reading = reading


proc merged(model: var Model, part: var Paragraph, range: Slice[int], shift: int,
    nif: var string, is_structured: bool) =
  ## jmina le se tcidu be pa ju'agri `part` le se tcidu be le selci'a ta'i le stuzi be le ju'agri
  ##   .i `range` cu stuzi ta'i `UTF-8`
  ##   .i `shift` cu stuzi ta'i `UTF-16`
  ##   .i va'o lo nu `is_structured` jetnu kei jmina ji'a le linji pe le ju'agri `nif`

  # muvdu ro valsi .e ro linji .e ro stuzi pe le ju'agri fi le stuzi be le ju'agri
  assert part.model.is_placed == model.is_placed
  let (words, bars) = (model.words.len, model.bars.len)
  for word in part.model.words:
    var moved = word
    (moved.s, moved.e) = (word.s + shift, word.e + shift)
    if word.sign_s >= 0: (moved.sign_s, moved.sign_e) = (word.sign_s + shift, word.sign_e + shift)
    model.words.add moved
  for bar in part.model.bars:
    var moved = bar
    (moved.first, moved.last) = (bar.first + words, bar.last + words)
    if bar.parent >= 0: moved.parent = bar.parent + bars
    model.bars.add moved
  for found in part.model.places:
    var moved = found
    (moved.first, moved.last, moved.head) = (found.first + words, found.last + words,
        found.head + words)
    (moved.unit_first, moved.unit_last) = (found.unit_first + words, found.unit_last + words)
    model.places.add moved
  for found in part.model.converted:
    var moved = found
    (moved.first, moved.head) = (found.first + words, found.head + words)
    model.converted.add moved
  for stop in part.model.stops:
    var moved = stop
    (moved.at, moved.ending, moved.opened) = (stop.at + shift, stop.ending + shift,
        stop.opened + shift)
    model.stops.add moved
  model.rows = max(model.rows, part.model.rows)
  model.nodes += part.model.nodes
  model.sentences += part.model.sentences
  part.is_present = true

  # ciska le tricu pe le ju'agri fi `NIF` va'o lo nu le ju'agri cu muvdu po'o
  if not is_structured: return
  if part.nif.len == 0 or part.shift != range.a:
    let moved = range.a - part.shift
    for occurrence in part.reading.occurrences.mitems:
      (occurrence.start, occurrence.finish) = (occurrence.start + moved, occurrence.finish + moved)
    part.reading.size += moved
    part.shift = range.a
    part.nif = toNif(part.reading.tree, part.reading)
  nif.add part.nif
  nif.add '\n'


func toParagraphsWhole(source: string): seq[Slice[int]] =
  ## ro ju'agri be `source` .a pa ju'agri poi du le selci'a va'o lo nu ri vasru no ju'agri
  let found = source.toParagraphs
  if found.len > 0: found else: @[0..source.high]


proc heldPruned(held: var Table[string, Paragraph]) =
  ## vimcu ro ju'agri pe `held` poi `merged` na pu jmina ke'a ba le romoi nu vimcu
  ##   .i ri cfari lo nu jdice ro ju'agri poi zvati gi'e na se vimcu ca le bavla'i nu vimcu
  var gone: seq[string]
  for key, part in held.mpairs:
    if part.is_present: part.is_present = false
    else: gone.add key
  for key in gone: held.del key


proc toModelHeld(text: cstring, is_placed, is_structured: bool,
    held: var Table[string, Paragraph], count_read: var int): Model =
  ## tcidu ro ju'agri be le selci'a ta'i `toParagraph` gi'e gunma ro se tcidu ta'i `merged`
  ##   .i pa ju'agri pe `held` cu se tcidu no roi gi'e muvdu fi le stuzi be ke'a po'o
  ##   .i ba le nu tcidu kei `held` cu ralte ro ju'agri pe le selci'a po'o
  ##   .i `count_read` cu kancu ro ju'agri poi cnino se tcidu
  ##   .i va'o lo nu `is_structured` jetnu kei ciska ji'a le selci'a be fi `NIF`
  ##   .i ro ju'agri cu zvati pa linji pe le selci'a be fi `NIF`
  ##   .i pa selci'a poi vasru no ju'agri cu se tcidu ta'i pa ju'agri
  ##   .i se ki'u bo le selci'a be fi `NIF` cu vasru le kunti tricu ta'i le mintu be le se zbasu
  ##   .i ro ju'agri pe `held` cu se tcidu ta'i pa `is_placed`
  let
    source = $text
    units = source.unitsByByte
    paragraphs = source.toParagraphsWhole
  var nif = if is_structured: HEADER else: ""
  result = Model(text: text, is_placed: is_placed)
  count_read = 0
  # ti sutra pluta ca ro nu le se ciska cu cenba
  #   .i ro ju'agri cu se sisku re roi ne'i `held`
  #   .i lo cnino ju'agri po'o cu se tcidu
  #   .i ro lerfu be le selci'a cu se fukpi pa roi fi `key`
  #   .i `units` cu vasru pa namcu ro lerfu
  #   .i lo ju'agri pe `held` cu se benji fi `merged` gi'e na se fukpi
  #   .i le se zbasu be fi `JavaScript` cu jarco lo du'u no da se fukpi
  for range in paragraphs:
    let key = source[range]
    if key notin held:
      held[key] = toParagraph(key, is_placed)
      inc count_read
    result.merged(held[key], range, units[range.a], nif, is_structured)

  held.heldPruned
  result.nif = cstring(nif)


proc toModel*(text: cstring, is_placed = false, is_structured = false): Model =
  ## tcidu ro ju'agri be le selci'a ta'i pa nu cnino tcidu gi'e gunma le tricu ta'i lo linji
  ##   .i va'o lo nu `is_placed` jetnu kei tcidu ji'a le stuzi poi ro sumti cu zvati ke'a
  ##   .i va'o lo nu `is_structured` jetnu kei ciska ji'a le selci'a be fi `NIF` mu'i le tricu
  var
    held: Table[string, Paragraph]
    count_read = 0
  toModelHeld(text, is_placed, is_structured, held, count_read)


var  # le ju'agri poi le gunka .a le papri pu tcidu ke'a
  PARAGRAPHS_HELD: Table[string, Paragraph]
    ## ro ju'agri pe le romoi selci'a poi se tcidu
    ##   .i pa nu tcidu poi cnino cu tcidu ro ju'agri poi na zvati po'o
  LENGTHS_HELD: HashSet[int]
    ## le klani be lo bivjetka be ro ckiku pe `PARAGRAPHS_HELD` to `#1457D1` toi
    ##   .i pa ju'agri poi le klani be ke'a na zvati cu na zvati `PARAGRAPHS_HELD`
  PARAGRAPHS_READ = 0  ## lo klani be lo ju'agri poi le romoi nu tcidu cu cnino tcidu ke'a
  JOB_CURRENT: Job  ## le nu tcidu poi le gunka ca'o zukte ke'a
  IS_READING = false  ## le gunka ca'o tcidu `JOB_CURRENT`
  IS_PART_TAKEN = true  ## le papri pu pixra le romoi pagbu be lo se spuda
  TIME_PART_NEXT = 0.0  ## le temci poi le gunka ka'e benji le bavla'i pagbu ca ke'a to `now` toi
  COST_PART = 0.0  ## le temci poi le gunka cu pilno ke'a lo nu zbasu gi'e benji le romoi pagbu


proc heldMeasured() =
  ## zbasu `LENGTHS_HELD` ta'i ro ckiku pe `PARAGRAPHS_HELD`
  LENGTHS_HELD.clear
  for key in PARAGRAPHS_HELD.keys: LENGTHS_HELD.incl key.len


proc isHeld(job: var Job, k: int): bool =
  ## jdice lo du'u le ju'agri `k` pe `job` cu zvati `PARAGRAPHS_HELD` to `#1457D1` toi
  ##   .i pa ju'agri poi le klani be ke'a na zvati `LENGTHS_HELD` cu na se ckiku
  ##   .i pa ju'agri poi zvati cu se ckiku pa roi po'o ca pa nu tcidu
  ##   .i ku'i pa ju'agri poi na zvati cu se ckiku ca ro nu jdice
  ##   .i se ki'u bo pa ju'agri poi mintu pa drata poi ba se tcidu cu se tcidu pa roi po'o
  if not job.held[k]:
    job.held[k] = job.keys[k].len in LENGTHS_HELD and job.keys[k] in PARAGRAPHS_HELD
  job.held[k]


proc toModelCached*(text: cstring, is_structured: bool): Model =
  ## tcidu ro ju'agri be le selci'a poi na zvati `PARAGRAPHS_HELD` po'o to `#1277D1` toi
  ##   .i le se tcidu cu mintu le se dunda be `toModel` poi tcidu le stuzi to
  ##       `browser/suite_editor.nim` toi
  toModelHeld(text, true, is_structured, PARAGRAPHS_HELD, PARAGRAPHS_READ)


func stopNear(model: Model, s: int): int =
  ## le stuna'u pe le pamoi stuzi poi le ju'agri be ke'a cu fanmo ba `s` .a li -1
  ##   .i ro ju'agri cu ponse pa stuzi po'o .a no stuzi gi'e se porsi
  ##   .i se ki'u bo pa valsi pe `s` cu zvati le ju'agri be le stuzi va'o lo nu ri zvati pa ju'agri
  ##       poi ponse pa stuzi
  let k = model.stops.lowerBound(s + 1, (stop, at) => cmp(stop.ending, at))
  if k < model.stops.len: k else: -1


func stopSeen(model: Model, unit: Unit): (int, int, bool) =
  ## le stuzi poi le gerna cu sisti bu'u ke'a .e le stuzi be le pagbu poi ca'o kalri ne'i `unit`
  ##   .i ro stuzi cu cfari bu'u le krasi be `unit`
  ##   .i ro stuzi poi zvati pu `unit` cu mintu
  ##   .i ji'a ro stuzi poi zvati ba `unit` cu mintu
  ##   .i se ki'u bo re pagbu poi mintu fi la'e di'u cu se pixra ta'i le mintu
  let
    near = model.stopNear(unit.s)
    size = unit.e - unit.s
  if near < 0: return (size + 1, -1, false)
  template stop: untyped = model.stops[near]
  # pa kunti stuzi cu ka'e cfari bu'u le fanmo be `unit` to `linesBetween` toi
  let (at, opened) = (clamp(stop.at - unit.s, -1, size + 1), stop.opened - unit.s)
  (at, if stop.is_open and opened in 0..<size: opened else: -1, stop.is_open and at in 0..<size)


func isStop(model: Model, near, s: int): bool =
  ## jdice lo du'u le gerna cu sisti bu'u le valsi pe `s` gi'e na sisti bu'u le fanmo be le ju'agri
  ##   .i `stopNear` cu dunda `near` ca lo nu tcidu `s`
  near >= 0 and not model.stops[near].is_open and model.stops[near].at == s



#[ ni'o ni'o ni'o le gunka ]#

proc paragraphsPosted(job: var Job, is_part: bool) =
  ## benji ro ju'agri pe `job` poi zvati `PARAGRAPHS_HELD` gi'e na pu se benji le papri
  ##     to `#1457D4 a` toi
  ##   .i pa ju'agri cu se benji pa roi po'o ca pa nu tcidu
  ##   .i se ki'u bo ro valsi pe le selci'a cu se fukpi pa roi po'o ca ro se spuda be pa nu cpedu
  ##   .i ro stuzi pe pa ju'agri cu cfari bu'u le krasi be le selci'a
  ##   .i ku'i ro stuna'u pe ri cu cfari bu'u le ju'agri
  ##   .i se ki'u bo le papri cu jmina ri ta'i lo nu muvdu ro stuna'u po'o to `paragraphsMerged` toi
  ##   .i pa ju'agri poi na se tcidu cu se kancu fi `waiting`
  ##   .i va'o lo nu `job.is_structured` jetnu kei pa ju'agri cu vasru le linji be fi `NIF` be'o
  ##       pe ri
  ##   .i `merged` cu mipri ro ju'agri poi se benji gi'e na se vimcu ca le bavla'i nu vimcu
  ##   .i ki'u bo pa ju'agri pe pa nu tcidu poi se basti cu stali ze'a pa nu vimcu po'o
  ##   .i pa pagbu cu cuxna ro ju'agri ta'i le porsi pe `order` gi'e sisti ba lo nu le klani be ri
  ##       cu zmadu `LENGTH_PART_MOST`
  ##   .i ki'u bo le pamoi pagbu cu vasru ro ju'agri poi se viska
  ##   .i ro ju'agri poi na se benji cu se kancu fi `waiting`
  let answer = emptyObject()
  var
    is_chosen = newSeq[bool](job.paragraphs.len)
    (length, waiting) = (0, 0)
  for k in job.order:
    if job.sent[k]: continue
    if not job.isHeld(k) or (is_part and length >= LENGTH_PART_MOST):
      inc waiting
      continue
    is_chosen[k] = true
    length += job.units[job.paragraphs[k].b + 1] - job.units[job.paragraphs[k].a]

  # ro ju'agri poi se cuxna cu se benji ta'i le porsi pe le selci'a to `paragraphsTaken` toi
  var paragraphs: seq[JsObject]
  for k, range in job.paragraphs:
    if not is_chosen[k]: continue
    var
      read = Model(is_placed: true)
      nif = ""
    read.merged(PARAGRAPHS_HELD[job.keys[k]], range, job.units[range.a], nif, job.is_structured)
    let paragraph = emptyObject()
    paragraph.model = read.toJs
    paragraph.nif = cstring(nif)
    (paragraph.s, paragraph.e) = (job.units[range.a], job.units[range.b + 1])
    paragraphs.add paragraph
    job.sent[k] = true
  answer.id = job.id
  answer.paragraphs = paragraphs
  answer.waiting = waiting
  answer.reads = job.reads
  answer.is_part = is_part
  SELF.postMessage(answer)


func lengthUnsent(job: Job): int =
  ## le klani be ro ju'agri pe `job` poi na pu se benji ta'i `UTF-16`
  for k, range in job.paragraphs:
    if not job.sent[k]: result += job.units[range.b + 1] - job.units[range.a]


proc ordered(job: var Job, view: Slice[int]) =
  ## porsi ro ju'agri pe `job` ta'i `orderRead` gi'e cfari le porsi
  ##   .i `view` cu stuzi ta'i `UTF-16`
  job.order = orderRead(job.paragraphs.mapIt(job.units[it.a] .. job.units[it.b + 1] - 1), view)
  job.at = 0


proc stepped() =
  ## tcidu lo ju'agri pe `JOB_CURRENT` ze'a `SLICE_READ` gi'e benji lo pagbu be lo se spuda
  ##   .i ba bo le gunka cu curmi lo notci pe le papri to `#1430` toi
  ##   .i ba lo nu tcidu ro ju'agri kei le gunka cu benji le se spuda poi mulno
  ##   .i pa pagbu cu se benji ba lo nu le papri cu pixra le romoi pagbu po'o to `PAUSE_PART` toi
  template job: untyped = JOB_CURRENT
    ## datcme `JOB_CURRENT`
    ##   .i pa `let` cu fukpi le selci'a pe ri
  template isHeld(k: int): bool =
    ## jdice lo du'u le ju'agri pe `k` ne'i `order` cu zvati `PARAGRAPHS_HELD`
    job.isHeld(job.order[k])
  let start = now()

  # tcidu ro ju'agri poi na se tcidu ta'i le porsi pe `order`
  #   .i le pamoi pagbu cu se benji ba lo nu tcidu le pamoi ju'agri
  #   .i ti sutra pluta ca ro nu tcidu pa ju'agri
  #   .i pa nu sisku pa ju'agri ne'i `PARAGRAPHS_HELD` cu pilno pa ckiku pe `keys` gi'e fukpi no da
  #   .i ro ju'agri cu se sisku pa roi po'o ca pa nu tcidu to `isHeld` toi
  #   .i pa pagbu cu cipra ro ju'agri ta'i `held` .e `LENGTHS_HELD`
  #   .i pa nu tcidu pa ju'agri cu fukpi le selci'a be ri pa roi
  #   .i pa pagbu cu fukpi ro valsi .e ro linji pe ro ju'agri poi cnino se benji po'o
  #   .i se ki'u bo `RATIO_READ_PART` cu jdice lo temci be lo nu denpa
  while true:
    while job.at < job.order.len and isHeld(job.at): inc job.at
    if job.at >= job.order.len: break
    let k = job.order[job.at]
    PARAGRAPHS_HELD[job.keys[k]] = toParagraph(job.keys[k], true)
    LENGTHS_HELD.incl job.keys[k].len
    job.held[k] = true
    inc job.reads
    while job.at < job.order.len and isHeld(job.at): inc job.at
    if job.at >= job.order.len: break
    if IS_PART_TAKEN and now() >= TIME_PART_NEXT:
      IS_PART_TAKEN = false
      let mark = now()
      job.paragraphsPosted(is_part = true)
      COST_PART = now() - mark
    if now() - start >= SLICE_READ:
      discard later(Work.Reading, stepped, 0)
      return

  # benji ro ju'agri ta'i lo pagbu poi na zmadu `LENGTH_PART_MOST` to `#1457D4 a` toi
  #   .i ki'u bo pa se spuda poi le gunka cu tcidu ro ju'agri pe ke'a ta'i le vreji cu rinka no nu
  #       le papri cu denpa
  #   .i le gunka cu denpa ze'a `SLICE_WAIT` le nu le papri cu pixra le romoi pagbu
  if job.lengthUnsent > LENGTH_PART_MOST:
    if IS_PART_TAKEN and now() >= TIME_PART_NEXT:
      IS_PART_TAKEN = false
      let mark = now()
      job.paragraphsPosted(is_part = true)
      COST_PART = now() - mark
    discard later(Work.Reading, stepped, SLICE_WAIT)
    return

  # benji ro ju'agri poi na pu se benji gi'e vimcu ro ju'agri poi na zvati le selci'a
  job.paragraphsPosted(is_part = false)
  PARAGRAPHS_HELD.heldPruned
  heldMeasured()
  PARAGRAPHS_READ = job.reads
  IS_READING = false


proc answered(event: JsObject) =
  ## spuda pa nu cpedu .a pa notci pe le papri to `#1430` toi
  ##   .i pa nu cpedu cu vasru `id` .e `text` .e le stuzi poi se viska
  ##   .i ri basti le nu tcidu poi le gunka ca'o zukte ke'a
  ##   .i pa notci pe `taken` cu cusku lo du'u le papri pu pixra le romoi pagbu
  ##   .i pa notci pe `taken` pe pa nu cpedu poi se basti cu galfi no da
  ##   .i pa notci pe `view` cu cenba le porsi be lo nu tcidu
  let
    data = event.data
    kind = if data.kind.isUndefined: cstring("") else: data.kind.to(cstring)
  if kind == "taken":
    if data.id.to(int) != JOB_CURRENT.id: return
    IS_PART_TAKEN = true
    TIME_PART_NEXT = now() +
        max([float(PAUSE_PART), data.cost.to(float), RATIO_READ_PART * COST_PART])
    return
  let view = data.view_a.to(int) .. data.view_b.to(int)
  if kind == "view":
    if IS_READING: JOB_CURRENT.ordered(view)
    return
  JOB_CURRENT = Job(id: data.id.to(int), text: data.text.to(cstring),
      is_structured: data.is_structured.to(bool))
  JOB_CURRENT.source = $JOB_CURRENT.text
  JOB_CURRENT.units = JOB_CURRENT.source.unitsByByte
  JOB_CURRENT.paragraphs = JOB_CURRENT.source.toParagraphsWhole
  JOB_CURRENT.keys = JOB_CURRENT.paragraphs.mapIt(JOB_CURRENT.source[it])
  JOB_CURRENT.held = newSeq[bool](JOB_CURRENT.paragraphs.len)
  JOB_CURRENT.sent = newSeq[bool](JOB_CURRENT.paragraphs.len)
  JOB_CURRENT.ordered(view)
  (IS_PART_TAKEN, TIME_PART_NEXT, COST_PART) = (true, 0.0, 0.0)
  if IS_READING: return
  IS_READING = true
  stepped()


proc isWorkerLayers(): bool =
  ## jdice lo du'u le samtci cu gunka ne'i le gunka pe le papri
  DOCUMENT_PAGE.isNull and SELF.name.to(cstring) == NAME_WORKER



#[ ni'o ni'o ni'o lo stuzi ]#

func sumtiBar(lookups: Lookups, found: PlaceView): Option[int] =
  ## le linji pe le sumti poi zvati le stuzi
  ##   .i le linji cu sumti gi'e vasru ro valsi pe le sumti po'o
  ##   .i va'o lo nu su'o re linji cu go'i kei le linji poi traji lo ka bartu cu se cuxna
  if found.first < 0 or found.first > lookups.lut_sumti_by_first.high: return none(int)
  for (last, bar) in lookups.lut_sumti_by_first[found.first]:
    if last == found.last: return some(bar)
  none(int)


func placeName(found: PlaceView): Option[string] =
  ## le glico cmene be le stuzi
  ##   .i `NAME_NONE` cu sinxa lo nu le stuzi cu ponse no cmene ne'i le se tcidu pe le gunka
  if found.name == NAME_NONE: none(string) else: some($found.name)


func firstTagged(model: Model, lookups: Lookups, found: PlaceView): int =
  ## le pamoi valsi pe le sumti `found` .e ro tcita poi lidne ke'a
  ##   .i le tcita cu punji le sumti le stuzi mu'u lu fi lo zarci li'u to le pamoi .e le vomoi pixra
  ##       toi
  ##   .i pa tcita cu mamta le linji be le sumti .a pa drata tcita poi lidne le sumti
  ##   .i se ki'u bo pa tcita poi lidne pa drata sumti poi vasru `found` cu na go'i to `#1186` toi
  result = found.first
  var at = lookups.sumtiBar(found)
  while at.isSome:
    let parent = model.bars[at.get].parent
    if parent < 0 or Category(model.bars[parent].category) != Category.Tagged or
        model.bars[parent].last != found.last: break
    (result, at) = (model.bars[parent].first, some(parent))


func tagBar(model: Model, lookups: Lookups, found: PlaceView): Option[int] =
  ## le linji pe le tcita pe `FA` poi punji le sumti `found` le stuzi to `CLL 9.3` toi
  ##   .i le tcita cu mamta le linji be le sumti
  ##   .i lo drata tcita cu punji le sumti no stuzi poi ponse pa namcu
  let bar = lookups.sumtiBar(found)
  if bar.isNone: return none(int)
  let parent = model.bars[bar.get].parent
  if parent < 0 or Category(model.bars[parent].category) != Category.Tagged or
      $model.words[model.bars[parent].first].gloss != "FA": return none(int)
  some(parent)


func conversions(model: Model, lookups: Lookups, word: int): seq[int] =
  ## lo stuzi poi lo cmavo be `SE` cu galfi ke'a pe le brivla `word` to `CLL 9.4` toi
  ##   .i lo kunti liste va'o lo nu no cmavo be `SE` cu galfi le brivla
  if word < 0 or word > lookups.lut_converted_by_head.high: return
  let k = lookups.lut_converted_by_head[word]
  if k >= 0: return model.converted[k].conversions


func selbri(model: Model, lookups: Lookups, found: PlaceView): string =
  ## le valsi be le selbri poi le sumti `found` cu zvati pa stuzi be ke'a mu'u lu se klama li'u
  ##   .i ro valsi cu se ciska ta'i le tarmi poi le genturfa'i cu tcidu ke'a to `editor.selbri` toi
  selbri($model.words[found.head].spoken, model.conversions(lookups, found.head))


func lettersHead(lettering: Lettering, head: int): string =
  ## le lerfu be le selbri poi le valsi `head` cu ralju ke'a to `#1303` toi
  ##   .i pa valsi poi ralju no selbri pe `lettering` mu'u pa seltau cu ponse no lerfu
  ##       to `#1303D12 b` toi
  ##   .i se ki'u bo le namcu po'o cu se jarco mu'u `1` pe zo nu
  let at = lettering.heads.binarySearch(head)
  if at >= 0: lettering.letters[at] else: ""


proc nameShown(model: Model, lookups: Lookups, lettering: Lettering, found: PlaceView): string =
  ## le cmene poi le linji be le sumti `found` cu jarco ke'a fi le stuzi to `#1186` toi
  ##   .i va'o lo nu pa tcita pe `FA` cu lidne le sumti kei le cmene cu claxu le namcu
  let spoken = $model.words[found.head].spoken
  if model.tagBar(lookups, found).isNone:
    return labeled(LANGUAGE_SHOWN, lettering.lettersHead(found.head), found.position,
        found.place, spoken, found.placeName)
  called(LANGUAGE_SHOWN, found.place, spoken, found.placeName).get("")


proc placeNames(model: Model, lookups: Lookups, lettering: Lettering, texts: var Texts, root: int,
    bars: seq[int]) =
  ## ciska le cmene be ro linji pe `bars` poi pa sumti ke'a cu zvati pa stuzi ne'i le bridi
  ##     to `isBridiPlace` toi
  ##   .i `bars` cu du ro linji pe le tricu be le linji `root` to `labeledRoot` toi
  ##   .i ro namcu cu namcu le stuzi be le selbri poi lo cmavo be `SE` cu galfi ke'a
  ##       to `D3 b` pe `#1186` toi
  ##   .i pa tcita pe `FA` cu ponse le namcu be le stuzi to `#1186` toi
  ##   .i le sumti poi le tcita cu lidne ke'a cu ponse le cmene be le stuzi po'o
  ##   .i lo drata linji cu ponse lo kunti selci'a
  ##   .i ro linji cu go'i va'o lo nu `IS_MEANING` .a `Model.is_placed` na jetnu
  ##   .i lo cmene be re stuzi pe pa linji cu se fendi fi `·`
  if not (IS_MEANING and model.is_placed): return
  # ro stuzi poi cfari pa valsi pe le tricu cu se cmene ta'i le porsi pe `places`
  #   .i ki'u bo ro cmene be pa linji cu se porsi ta'i le porsi pe `places`
  var
    shown = initTable[int, seq[string]]()
    found_places: seq[int]
  for i in model.bars[root].first..min(model.bars[root].last, model.words.high):
    found_places.add lookups.lut_places_by_first[i]
  found_places.sort
  for k in found_places:
    template found: untyped = model.places[k]
    let bar = lookups.sumtiBar(found)
    if bar.isNone or not found.basis.isBridiPlace: continue
    let tag = model.tagBar(lookups, found)
    if tag.isNone:
      shown.mgetOrPut(bar.get, @[]).add model.nameShown(lookups, lettering, found)
      continue
    # le namcu .e le cmene be le stuzi cu zvati re linji to `#1186` toi
    #   .i se ki'u bo le cmene be le stuzi cu se jarco pa roi ne'i pa linji be lo linji
    #   .i ro namcu be pa sumti cu ponse pa `position` po'o
    #   .i ku'i le lerfu be re selbri cu ka'e frica to `#1303` toi
    #   .i se ki'u bo pa tcita cu jarco ro namcu pa roi po'o to `D1 b` pe `#1186` toi
    let number = numbered(lettering.lettersHead(found.head), found.position)
    if number notin shown.getOrDefault(tag.get): shown.mgetOrPut(tag.get, @[]).add number
    let word = model.nameShown(lookups, lettering, found)
    if word.len > 0: shown.mgetOrPut(bar.get, @[]).add word

  # pa sumti poi lidne pa valsi be `COI` .a `DOI` cu cmene le se tavla to `CLL 6.64` toi
  for k in bars:
    template bar: untyped = model.bars[k]
    if Category(bar.category) != Category.Sumti or bar.parent < 0 or
        shown.getOrDefault(k).len > 0: continue
    template free: untyped = model.bars[bar.parent]
    if Category(free.category) == Category.Free and
        $model.words[free.first].gloss in ["COI", "DOI"]:
      shown[k] = @[CAPTIONS[Caption.Addressee][LANGUAGE_SHOWN]]
  for bar, names in shown:
    texts.places[bar] = cstring(names.join(" · "))
    texts.rest[bar] = texts.places[bar]


proc said(caption: Caption): cstring =
  ## le cmene pe le papri pe lo nu ciska ta'i le bangu poi se cuxna
  cstring(CAPTIONS[caption][LANGUAGE_SHOWN])


proc voiced(node: JsObject): JsObject =
  ## `node` poi se ciska ta'i le bangu poi se cuxna
  ##   .i le ctuca cu glico
  ##   .i ku'i le cmene pe le papri pe lo nu ciska cu ka'e lojbo
  if LANGUAGE_SHOWN == Language.Lojban: node.attribute("lang", "jbo")
  node



#[ ni'o ni'o ni'o lo nu pixra ]#

func indexedOver(lookups: var Lookups, model: Model, bars, places, converted: Slice[int]) =
  ## ciska ro cmima pe `Lookups` pe ro linji pe `bars` .e ro stuzi pe `places`
  ##   .i ro liste cu ponse ro cmima pe le stuna'u gi'e kunti bu'u ri
  ##   .i ro valsi pe ro linji .e ro stuzi .e ro cmima pe `converted` cu zvati pa ju'agri po'o
  ##   .i ro porsi be lo valsi cu ponse le sumti linji poi traji lo ka bartu to `sumtiBar` toi
  for k in bars:
    template bar: untyped = model.bars[k]
    if bar.parent >= 0: lookups.kids[bar.parent].add k
    for word in bar.first .. min(bar.last, model.words.high): lookups.chains[word].add k
    if Category(bar.category) != Category.Sumti or bar.first < 0 or bar.first > model.words.high:
      continue
    let found = lookups.lut_sumti_by_first[bar.first].findIt(it[0] == bar.last)
    if found < 0: lookups.lut_sumti_by_first[bar.first].add (bar.last, k)
    elif bar.depth < model.bars[lookups.lut_sumti_by_first[bar.first][found][1]].depth:
      lookups.lut_sumti_by_first[bar.first][found] = (bar.last, k)
  for k in places:
    template found: untyped = model.places[k]
    if found.head >= 0 and found.head <= model.words.high:
      lookups.lut_places_by_head[found.head].add k
    if found.first >= 0 and found.first <= model.words.high:
      lookups.lut_places_by_first[found.first].add k
  for k in countdown(converted.b, converted.a):
    let head = model.converted[k].head
    if head >= 0 and head <= model.words.high: lookups.lut_converted_by_head[head] = k
  for k in bars:
    var root = k
    while model.bars[root].parent >= 0: root = model.bars[root].parent
    lookups.lut_root_by_bar[k] = root


func indexed(model: Model): Lookups =
  ## zbasu ro liste pe `Lookups` ta'i pa nu tcidu ro linji .e ro stuzi
  result = Lookups(chains: newSeq[seq[int]](model.words.len),
      kids: newSeq[seq[int]](model.bars.len),
      lut_sumti_by_first: newSeq[seq[(int, int)]](model.words.len),
      lut_places_by_head: newSeq[seq[int]](model.words.len),
      lut_places_by_first: newSeq[seq[int]](model.words.len),
      lut_root_by_bar: newSeq[int](model.bars.len),
      lut_converted_by_head: newSeqWith(model.words.len, -1))
  result.indexedOver(model, 0..model.bars.high, 0..model.places.high, 0..model.converted.high)


proc indexSpliced(lookups: var Lookups, model: Model, ats, removed, sizes: seq[Counts]) =
  ## basti ro cmima pe `Lookups` pe ro ju'agri poi se basti gi'e muvdu ro drata to `#1457D4 a` toi
  ##   .i `model` cu vasru ro ju'agri poi se basti
  ##   .i `ats[k]` cu stuna'u le ju'agri `k` ne'i ro liste pe le pu se tcidu
  ##   .i ro cmima pe pa ju'agri poi na se basti cu stali le liste be vo'a gi'e se muvdu po'o
  ##   .i le klani be `lookups` cu mapti le pu se tcidu
  ##   .i ki'u bo `viewed` po'o cu zbasu ri
  ##   .i ji'a `paragraphsShown` po'o cu cenba ri
  ##   .i ti sutra pluta ca ro pagbu be lo se spuda
  ##   .i le temci cu zenba ta'i le klani be ro cmima pe `Lookups`
  ##   .i ku'i lo nu zbasu lo cnino liste cu zenba ta'i le klani be ro ju'agri poi se basti po'o
  var (words_old, bars_old) = (model.words.len, model.bars.len)
  for k in 0..<ats.len:
    words_old += removed[k].words - sizes[k].words
    bars_old += removed[k].bars - sizes[k].bars
  doAssert lookups.chains.len == words_old and lookups.kids.len == bars_old,
    "Index should match read before splice; got `" & $lookups.chains.len & "` chains for `" &
    $words_old & "` words, and `" & $lookups.kids.len & "` kids for `" & $bars_old & "` bars."

  # ro cmima pe ro ju'agri poi se basti cu se vimcu gi'e se basti lo kunti cmima
  for k in countdown(ats.high, 0):
    let (at, count, size) = (ats[k].words, removed[k].words, sizes[k].words)
    lookups.chains.splicedOver(at, count, newSeq[seq[int]](size))
    lookups.lut_sumti_by_first.splicedOver(at, count, newSeq[seq[(int, int)]](size))
    lookups.lut_places_by_head.splicedOver(at, count, newSeq[seq[int]](size))
    lookups.lut_places_by_first.splicedOver(at, count, newSeq[seq[int]](size))
    lookups.lut_converted_by_head.splicedOver(at, count, newSeqWith(size, -1))
    lookups.kids.splicedOver(ats[k].bars, removed[k].bars, newSeq[seq[int]](sizes[k].bars))
    lookups.lut_root_by_bar.splicedOver(ats[k].bars, removed[k].bars, newSeq[int](sizes[k].bars))

  # ro cmima pe pa ju'agri poi na se basti cu se muvdu ta'i ro ju'agri poi lidne gi'e se basti
  #   .i pa ju'agri cu vasru ro linji .e ro stuzi .e ro cmima pe `converted` poi le valsi be ri
  #       cu zvati ke'a to `blocksFound` toi
  var
    shift = Counts()
    (at_word, at_bar) = (0, 0)
  for k in 0..ats.len:
    let
      word_end = if k < ats.len: ats[k].words + shift.words else: lookups.chains.len
      bar_end = if k < ats.len: ats[k].bars + shift.bars else: lookups.kids.len
    if shift.words != 0 or shift.bars != 0 or shift.places != 0 or shift.converted != 0:
      for i in at_word..<word_end:
        for bar in lookups.chains[i].mitems: bar += shift.bars
        for sumti in lookups.lut_sumti_by_first[i].mitems:
          sumti = (sumti[0] + shift.words, sumti[1] + shift.bars)
        for place in lookups.lut_places_by_head[i].mitems: place += shift.places
        for place in lookups.lut_places_by_first[i].mitems: place += shift.places
        if lookups.lut_converted_by_head[i] >= 0:
          lookups.lut_converted_by_head[i] += shift.converted
      for b in at_bar..<bar_end:
        for kid in lookups.kids[b].mitems: kid += shift.bars
        lookups.lut_root_by_bar[b] += shift.bars
    if k == ats.len: break
    shift.words += sizes[k].words - removed[k].words
    shift.bars += sizes[k].bars - removed[k].bars
    shift.places += sizes[k].places - removed[k].places
    shift.converted += sizes[k].converted - removed[k].converted
    (at_word, at_bar) = (word_end + sizes[k].words, bar_end + sizes[k].bars)

  # ro ju'agri poi se basti cu ponse ro cnino cmima be vo'a
  shift = Counts()
  for k in 0..<ats.len:
    let
      bar = ats[k].bars + shift.bars
      place = ats[k].places + shift.places
      converted = ats[k].converted + shift.converted
    lookups.indexedOver(model, bar ..< bar + sizes[k].bars, place ..< place + sizes[k].places,
        converted ..< converted + sizes[k].converted)
    shift.words += sizes[k].words - removed[k].words
    shift.bars += sizes[k].bars - removed[k].bars
    shift.places += sizes[k].places - removed[k].places
    shift.converted += sizes[k].converted - removed[k].converted


func rowsAbove(row: int): cstring =
  ## le stuzi pe le pagbu `row` ta'i `CSS`
  ##   .i le stuzi cu sumji ro pagbu poi zvati le gapru
  var rows = ""
  for above in 0 ..< row: rows.add (if above > 0: " + " else: "") & "var(--h" & $above & ", 7px)"
  cstring(if rows.len == 0: "var(--gl, 17px)"
      else: "var(--gl, 17px) + (" & rows & ") * var(--bars, 1)")


proc spanned(tag, class_name: cstring, text: cstring = ""): JsObject =
  ## zbasu pa dacti poi ponse pa klesi .e pa selci'a
  result = created(tag)
  result.className = class_name
  if text.lengthUnits > 0: result.append texted(text)


proc drawn(): JsObject =
  ## zbasu lo stuzi be lo pixra poi zvati lo bartu be le se ciska
  result = spanned("span", "ann")
  result.contentEditable = cstring("false")
  result.attribute("aria-hidden", "true")


proc toMeaning(text: cstring): Option[Found]


proc partsShown(word: Word): seq[(cstring, cstring)] =
  ## le valsi .e le glico valsi be ro pagbu be pa lujvo to `#1415` toi
  ##   .i ro rafsi cu sinxa pa pagbu to `partsLujvo` toi
  ##   .i va'o lo nu le valsi cu se fendi no rafsi kei le pagbu cu krasi le jvoste
  ##   .i le jvoste cu dunda lo glikikyvla po'o be re lujvo poi se fendi no rafsi mu'u `maicpukai`
  ##       to `COUNT_PARTS_ENGLISH_SPLIT` pe `test_meanings.nim` toi
  ##   .i se ki'u bo pa glikikyvla cu glico valsi gi'e ponse no lojbo valsi
  ##   .i pa valsi poi na brivla cu ponse no pagbu
  if $word.gloss != "BRIVLA": return
  for part in partsLujvo($word.spoken):
    let found = cstring(part).toMeaning
    result.add((cstring(part), if found.isSome: found.get.gloss else: cstring("")))
  if result.len > 0: return
  let found = word.spoken.toMeaning
  if found.isNone or found.get.parts.lengthUnits == 0: return
  for part in ($found.get.parts).split('+'):
    result.add(if found.get.is_english: (cstring(""), cstring(part))
        else: (cstring(part), cstring("")))


proc glossParts(word: Word): string =
  ## le glico valsi be ro pagbu be pa lujvo mu'u `language + family` to `#1415D1 b` toi
  ##   .i pa pagbu poi ponse no glico valsi cu jmina vo'a
  ##   .i lo kunti selci'a va'o lo nu le valsi cu ponse no pagbu
  ##   .i no glico valsi be lo pagbu cu vasru `,` .a `;` .a lo kurfa to `test_meanings.nim` toi
  ##   .i se ki'u bo `glossFirst` .e `cleaned` cu katna no pagbu pe le jorne
  word.partsShown.mapIt(if it[1].lengthUnits > 0: $it[1] else: $it[0]).join(" + ")


func cleaned(gloss: string): string =
  ## vimcu ro se vasru be lo kurfa be'o pe pa selci'a to `[` .e `]` .e `(` .e `)` toi
  var (text, depth) = ("", 0)
  for c in gloss:
    if c in {'[', '('}: inc depth
    elif c in {']', ')'}: depth = max(depth - 1, 0)
    elif depth == 0: text.add c
  strutils.splitWhitespace(text).join(" ")


func ordinal(number: string): string =
  ## dunda le glico fanmo be pa namcu poi pa cmavo be `MOI` cu lidne ke'a
  ##   .i le fanmo be li 11 .e li 12 .e li 13 cu du `th`
  if number.len > 1 and number[^2] == '1': return "th"
  case number[^1]
  of '1': "st"
  of '2': "nd"
  of '3': "rd"
  else: "th"


func startOperand(model: Model, found: BarView, negator: int): int =
  ## le stuna'u be le pamoi valsi be le pagbu be le tanru `found` poi lidne zo na pe `negator`
  ##   .i le pagbu cu du le linji poi traji le ka clani gi'e fanmo pu `negator`
  result = negator - 1
  for k in 0..<model.bars.len:
    if model.bars[k].last == negator - 1 and model.bars[k].first >= found.first:
      result = min(result, model.bars[k].first)


proc glossTanru(model: Model, bar: int, skipped: HashSet[int] = initHashSet[int]()): cstring =
  ## jorne le glico selci'a be ro pagbu be le tanru `bar` ta'i le porsi be ri to `#1186` toi
  ##   .i ro valsi pe `skipped` cu jmina no selci'a
  ##   .i ro valsi cu jmina le pamoi smuni po'o to `glossFirst` .e `#1256` toi
  ##   .i pa lujvo poi le liste na vasru ke'a cu jmina le selci'a be ro pagbu be vo'a
  ##       to `#1415D1 b` toi
  ##   .i pa drata brivla poi ponse no selci'a cu jmina vo'a
  ##   .i pa cmavo be `GOhA` cu jmina le selci'a be vo'a mu'u `last bridi` pe zo go'i to `D1 b` toi
  ##   .i lo gerna valsi mu'u zo ke .e zo se cu jmina no selci'a
  ##   .i ki'u bo zo se cu galfi le stuzi gi'e na galfi le smuni
  ##   .i lo cmavo be `A` .a `JA` cu jmina le romoi valsi be le selci'a mu'u `and`
  ##   .i ki'u bo pa tanru poi jorne re pagbu cu na jarco pa pagbu po'o
  ##   .i pa cmavo be `JOI` cu jmina le mulno selci'a be vo'a
  ##   .i lo namcu valsi cu jorne pa namcu
  ##   .i zo moi cu jmina lo fanmo be le namcu mu'u `1st`
  ##   .i pa namcu valsi poi lidne pa cmavo be `MOI` gi'e na namcu lerfu cu jmina no selci'a
  ##   .i se ki'u bo `romoi` na jarco `each` noi na smuni `last`
  ##   .i pa namcu valsi poi lidne pa drata cmavo be `MOI` cu jmina no selci'a mu'u `pamei`
  ##   .i pa cmavo be `NAhE` cu jmina le romoi valsi be le selci'a mu'u `opposite`
  ##   .i zo je'a cu jmina no selci'a
  ##   .i zo nai cu jmina `not`
  ##   .i zo na poi lidne pa cmavo be `JA` cu jmina `not` pu le pagbu poi lidne zo na
  var
    parts: seq[string]
    starts: seq[int]  # le stuna'u be le pamoi valsi pe ro pagbu be `parts`
    is_digit = false
    is_number = false
  let found = model.bars[bar]
  for i in found.first..min(found.last, model.words.high):
    if i in skipped: continue
    let
      word = model.words[i]
      selmaho = $word.gloss
      meaning = toMeaning(word.spoken)
      gloss = glossFirst(cleaned(if meaning.isSome: $meaning.get.gloss else: word.glossParts))
    var part = ""
    case Group(word.group)
    of Group.Predicate:
      if selmaho == "BRIVLA": part = if gloss.len > 0: gloss else: $word.text
      elif selmaho == "GOhA": part = gloss
    of Group.Number:
      # lo namcu valsi cu jorne pa namcu gi'e lidne le fanmo poi pa cmavo be `MOI` cu jmina ke'a
      if selmaho == "MOI":
        if is_digit and $word.spoken == "moi": parts[^1].add parts[^1].ordinal
        elif is_number:
          parts.setLen(parts.len - 1)
          starts.setLen(starts.len - 1)
        (is_digit, is_number) = (false, false)
        continue
      if is_digit and gloss.len == 1:
        parts[^1].add gloss
        continue
      part = gloss
    of Group.Link:
      if selmaho in ["A", "JA"] and gloss.len > 0: part = strutils.splitWhitespace(gloss)[^1]
      elif selmaho == "JOI": part = gloss
    of Group.Tag:
      # lo cmavo poi natfe cu jmina `not` .a lo romoi valsi be le selci'a be vo'a
      if selmaho == "NAhE" and $word.spoken != "je'a" and gloss.len > 0:
        part = strutils.splitWhitespace(gloss)[^1]
      elif selmaho == "NAI": part = "not"
      elif selmaho == "NA" and $word.spoken == "na":
        let
          start = model.startOperand(found, i)
          at = starts.lowerBound(start)
        parts.insert("not", at)
        starts.insert(start, at)
        continue
    else: discard
    is_digit = Group(word.group) == Group.Number and part.len == 1 and part[0] in '0'..'9'
    is_number = Group(word.group) == Group.Number and part.len > 0
    if part.len > 0:
      parts.add part
      starts.add i
  cstring(parts.join(" "))


func cover(model: Model, lookups: Lookups, bar: int, categories: set[Category]): HashSet[int] =
  ## ro valsi pe ro linji be `categories` poi pagbu le linji `bar`
  ##   .i ji'a pa linji poi pagbu pa pagbu be le linji `bar` cu se kancu to `#1256` toi
  ##   .i le nu sisku cu tcidu ro linji poi le linji cu vasru ke'a po'o to `Lookups.kids` toi
  let (first, last) = (model.bars[bar].first, model.bars[bar].last)
  var
    below = lookups.kids[bar]
    k = 0
  while k < below.len:
    let other = below[k]
    inc k
    below.add lookups.kids[other]
    template seen: untyped = model.bars[other]
    if Category(seen.category) notin categories or seen.first < first or seen.last > last:
      continue
    for i in seen.first..min(seen.last, model.words.high): result.incl i


proc glossTag(model: Model, lookups: Lookups, bar: int): string =
  ## jorne le glico selci'a be ro valsi be le tcita `bar` poi na pagbu pa panzi linji
  ##   .i ro valsi cu jmina le pamoi smuni po'o to `glossFirst` toi
  ##   .i pa cmavo be `SELMAHO_GLOSSLESS` cu jmina no selci'a
  ##   .i pa cmavo be `BAI` poi pa cmavo be `SE` cu lidne ke'a cu jmina no selci'a
  ##   .i ki'u bo le selci'a be le cmavo be `BAI` cu smuni le fatne be le se smuni
  let
    found = model.bars[bar]
    skipped = model.cover(lookups, bar, {Category.low..Category.high})
  var parts: seq[string]
  for i in found.first..min(found.last, model.words.high):
    let selmaho = $model.words[i].gloss
    if i in skipped or selmaho in SELMAHO_GLOSSLESS: continue
    if selmaho == "BAI" and i > found.first and $model.words[i-1].gloss == "SE": continue
    let meaning = toMeaning(model.words[i].spoken)
    if meaning.isSome and meaning.get.gloss.lengthUnits > 0:
      parts.add glossFirst(cleaned($meaning.get.gloss))
  parts.join(" ")


proc placeTagged(model: Model, sumti: int): string =
  ## le cmene be le stuzi poi pa tcita pe `BAI` cu punji le sumti `sumti` ke'a to `#1256` toi
  ##   .i le smuni be le cmavo be `BAI` cu cmene le brivla .e le stuzi to `placeModal` toi
  ##   .i ro cmavo be `SE` poi lidne le cmavo be `BAI` cu galfi le stuzi to `CLL 9.4` toi
  ##   .i se ki'u bo lu se pi'o lo karce li'u cu jarco le remoi stuzi be zo pilno po'u `tool`
  ##   .i lo kunti selci'a va'o lo nu no cmavo be `BAI` cu lidne le sumti
  let parent = model.bars[sumti].parent
  if parent < 0 or Category(model.bars[parent].category) != Category.Tagged: return ""
  var conversions: seq[int]
  for i in model.bars[parent].first ..< model.bars[sumti].first:
    let word = model.words[i]
    if $word.gloss == "SE":
      let position = conversion($word.spoken)
      if position.isSome: conversions.add position.get
      continue
    if $word.gloss != "BAI": continue
    let meaning = toMeaning(word.spoken)
    if meaning.isNone: return ""
    let modal = placeModal($meaning.get.definition)
    if modal.isNone: return ""
    let
      (spoken, position) = modal.get
      place = position.toPlace(conversions)
    return called(LANGUAGE_SHOWN, place, spoken, namePlace(spoken, place)).get("")
  ""


proc meaning(model: Model, lookups: Lookups, bar: int): string =
  ## le selci'a be le linji `bar` ca lo nu no da cu se cuxna to `#1256` toi
  ##   .i pa tanru .e pa namcu cu jarco le se dunda be `glossTanru`
  ##   .i pa selbri cu go'i ji'a gi'e na jarco ro valsi pe `PARTS_GLOSSLESS`
  ##   .i pa tcita cu jarco le glico selci'a be vo'a to `glossTag` toi
  ##   .i zo pu .a zo ca .a zo ba poi tcita no sumti cu jarco le cmene be le temci to `tense` toi
  ##   .i pa sumti pe pa tcita pe `BAI` cu jarco le cmene be le stuzi to `placeTagged` toi
  ##   .i pa linji pe `NU` cu jarco le cmene be le klesi be vo'a to `nounAbstraction` toi
  ##   .i pa linji pe `NOI` cu jarco le pamoi valsi be le glico selci'a mu'u `restrictive`
  ##   .i pa linji pe `COI` cu jarco le glico selci'a be le pamoi valsi
  ##   .i lo drata linji .e lo bridi cu jarco lo kunti selci'a
  let
    found = model.bars[bar]
    first = model.words[found.first]
    looked = toMeaning(first.spoken)
    gloss = if looked.isSome: cleaned($looked.get.gloss) else: ""
  case Category(found.category)
  of Category.Number: $model.glossTanru(bar)
  of Category.Selbri, Category.Tanru:
    $model.glossTanru(bar, model.cover(lookups, bar, PARTS_GLOSSLESS))
  of Category.Tag:
    let named = if found.first == found.last and looked.isSome:
        tense($looked.get.definition) else: none(string)
    if named.isSome: named.get else: model.glossTag(lookups, bar)
  of Category.Tagged: (if $first.gloss == "FA": "" else: model.glossTag(lookups, bar))
  of Category.Sumti: model.placeTagged(bar)
  of Category.Abstraction: nounAbstraction($first.spoken).get("")
  of Category.Clause: (if gloss.len > 0: strutils.splitWhitespace(gloss)[0] else: "")
  of Category.Free: (if $first.gloss == "COI": glossFirst(gloss) else: "")
  else: ""


func selbriBars(model: Model, lookups: Lookups, bridi: int): seq[int] =
  ## ro linji be lo selbri pe le bridi `bridi` ta'i le porsi be le se ciska
  ##   .i ro selbri cu panzi le bridi .a pa panzi be pa `Tail` pe le bridi
  ##   .i pa bridi poi ponse su'o re selbri mu'u lu mi sipna gi'o citka li'u cu jarco le pamoi po'o
  for kid in lookups.kids[bridi]:
    let category = Category(model.bars[kid].category)
    if category in {Category.Selbri, Category.Tanru}: result.add kid
    if category != Category.Tail: continue
    for grandkid in lookups.kids[kid]:
      if Category(model.bars[grandkid].category) in {Category.Selbri, Category.Tanru}:
        result.add grandkid
  result.sort


func head(model: Model, lookups: Lookups, selbri: int): Option[int] =
  ## le brivla poi ponse le stuzi be le selbri `selbri`
  ##   .i pa brivla poi pa sumti cu zvati pa stuzi be ke'a cu se cuxna
  ##   .i ku'i pa sumti pe `places.Basis.Linked` cu cuxna no brivla
  ##   .i ki'u bo zo be cu punji pa sumti pa stuzi be pa seltau poi na ponse le stuzi be le bridi
  ##   .i va'o lo nu no da go'i kei le romoi brivla cu se cuxna ki'u lo nu ri tertau
  ##   .i no brivla pe `PARTS_GLOSSLESS` cu se cuxna
  let
    (first, last) = (model.bars[selbri].first, model.bars[selbri].last)
    skipped = model.cover(lookups, selbri, PARTS_GLOSSLESS)
  # le pamoi stuzi ta'i le porsi pe `places` cu cuxna le brivla
  var found = -1
  for i in first..min(last, model.words.high):
    if i in skipped: continue
    for k in lookups.lut_places_by_head[i]:
      template place: untyped = model.places[k]
      if not place.basis.isBridiPlace or place.basis == ord(places.Basis.Linked): continue
      if found < 0 or k < found: found = k
      break
  if found >= 0: return some(model.places[found].head)
  for i in countdown(min(last, model.words.high), first):
    if i notin skipped and $model.words[i].gloss == "BRIVLA": return some(i)


func tree(lookups: Lookups, root: int): seq[int] =
  ## ro linji pe le tricu be le linji `root` ta'i le porsi
  result = @[root]
  var k = 0
  while k < result.len:
    result.add lookups.kids[result[k]]
    inc k
  result.sort


func wordLinked(model: Model, lookups: Lookups, linked: int): int =
  ## le valsi poi le linji `linked` pe zo be cu jorne ke'a .a `-1` to `placedLinked` toi
  ##   .i le pamoi stuzi pe `places.Basis.Linked` ta'i le porsi pe `places` cu cuxna le valsi
  ##   .i va'o lo nu zo be cu punji no sumti pa stuzi kei le valsi cu du le ralju be le linji poi
  ##       zo be cu jorne ke'a
  let
    owner = model.bars[linked].parent
    (first, last) = (model.bars[linked].first, model.bars[linked].last)
  if owner < 0: return -1
  var found = -1
  for i in first..min(last, model.words.high):
    for k in lookups.lut_places_by_first[i]:
      if model.places[k].basis != ord(places.Basis.Linked) or model.places[k].last > last: continue
      if found < 0 or k < found: found = k
  if found >= 0: return model.places[found].head
  model.head(lookups, owner).get(-1)


func heads(model: Model, lookups: Lookups, root: int, tree: seq[int]): seq[int] =
  ## ro valsi poi pa linji pe le tricu `tree` cu jarco le namcu be lo stuzi be ke'a to `#1303D3` toi
  ##   .i pa linji pe pa sumti .a pa tcita cu jarco le namcu to `placeNames` toi
  ##   .i pa bridi .a pa selbri cu jarco le namcu ca lo nu cuxna to `placed` .e `placedAlone` toi
  ##   .i ku'i le karda po'o cu jarco le namcu be zo du'u .e pa seltau poi ponse no sumti
  ##   .i se ki'u bo le valsi na selbri gi'e ponse no lerfu to `#1303D9` .e `#1303D12 b` toi
  func isShown(model: Model, lookups: Lookups, head: Option[int]): bool =
    ## jdice lo du'u le valsi `head` cu ponse lo stuzi to `arity` toi
    head.isSome and arity($model.words[head.get].spoken,
        model.conversions(lookups, head.get), []) > 0

  # ro sumti .e ro tcita cu jarco le namcu be lo stuzi pe le bridi
  for i in model.bars[root].first..min(model.bars[root].last, model.words.high):
    if lookups.lut_places_by_head[i].anyIt(model.places[it].basis.isBridiPlace): result.add i

  # ro bridi .e ro selbri pe pa sumti .e ro linji pe zo be cu jarco le namcu ca lo nu cuxna
  for k in tree:
    case Category(model.bars[k].category)
    of Category.Bridi:
      for selbri in model.selbriBars(lookups, k):
        let head = model.head(lookups, selbri)
        if model.isShown(lookups, head): result.add head.get
    of Category.Selbri, Category.Tanru:
      let head = model.head(lookups, k)
      if head.isSome and lookups.lut_places_by_head[head.get].anyIt(
          model.places[it].basis == ord(places.Basis.Description)): result.add head.get
    of Category.Linked:
      let word = model.wordLinked(lookups, k)
      if word >= 0 and model.isShown(lookups, some(word)): result.add word
    else: discard
  result = result.deduplicate
  result.sort


func lettering(model: Model, lookups: Lookups, root: int, tree: seq[int]): Lettering =
  ## le lerfu be ro selbri pe le tricu `tree` to `#1303` toi
  ##   .i le temci cu se rinka le klani be le tricu .e le kurfa be le klani be le selbri
  ##   .i di'u se kanpe gi'e na se merli
  result.heads = model.heads(lookups, root, tree)
  result.letters = lettered(result.heads.mapIt($model.words[it].spoken))


func lettersHead(model: Model, lookups: Lookups, cached: var (int, Lettering), head: int):
    string =
  ## le lerfu be le selbri poi le valsi `head` cu ralju ke'a ne'i le tricu be ke'a to `#1303` toi
  ##   .i `cached` cu ponse le lerfu be le romoi tricu
  ##   .i se ki'u bo pa nu tcidu ro stuzi ta'i le porsi cu zbasu le lerfu be pa tricu pa roi
  ##   .i pa valsi poi zvati no linji cu ponse no lerfu to `#1303D12 b` toi
  let root = if lookups.chains[head].len > 0: lookups.lut_root_by_bar[lookups.chains[head][0]]
    else: -1
  if root != cached[0]:
    cached = (root, if root >= 0: model.lettering(lookups, root, lookups.tree(root))
      else: Lettering())
  cached[1].lettersHead(head)


func isInner(model: Model, bridi: int): bool =
  ## jdice lo du'u le bridi `bridi` cu pagbu pa drata linji poi na bridi to `D3 b` pe `#1256` toi
  ##   .i pa bridi cu jufra va'o lo nu ro linji poi vasru ke'a cu ponse le klesi po'u `Bridi` .a
  ##       `Tail` .a `Free`
  var parent = model.bars[bridi].parent
  while parent >= 0:
    if Category(model.bars[parent].category) notin
        {Category.Bridi, Category.Tail, Category.Free}: return true
    parent = model.bars[parent].parent


func isParagraphSplit(model: Model, word: int): bool =
  ## jdice lo du'u pa ju'agri cu fanmo pu le valsi `word` to `#1277D4` toi
  ##   .i le valsi `word` cu na pamoi valsi
  let (s, e) = (model.words[word - 1].e, model.words[word].s)
  if e - s < 2: return false
  let lines = model.text.slice(s, e).lines
  for k in 1..<lines.high:
    if ($lines[k]).strip.len == 0: return true


func sentenceFrom(model: Model, word: int): int =
  ## le pamoi valsi be le jufra poi vasru le valsi `word`
  ##   .i le jufra cu cfari ba le lamli'u cmavo be `I` .a `NIhO`
  ##   .i ji'a le jufra cu cfari bu'u le krasi be le ju'agri be vo'a to `isParagraphSplit` toi
  ##   .i ki'u bo le gunka cu sepli tcidu ro ju'agri
  result = word
  while result > 0 and model.words[result - 1].gloss != "I" and
      model.words[result - 1].gloss != "NIhO" and not model.isParagraphSplit(result): dec result


func sentenceTo(model: Model, word: int): int =
  ## le romoi valsi be le jufra poi vasru le valsi `word`
  result = word
  while result < model.words.high and model.words[result + 1].gloss != "I" and
      model.words[result + 1].gloss != "NIhO" and not model.isParagraphSplit(result + 1): inc result


proc mood(model: Model, bridi: int): Mood =
  ## le klesi be le jufra poi vasru le bridi `bridi` to `D3 b` pe `#1256` toi
  ##   .i le jufra cu cfari ba le lamli'u cmavo be `I` .a `NIhO`
  ##   .i se ki'u bo pa valsi pu le linji be le bridi mu'u zo xu cu pagbu le jufra
  let last = min(model.bars[bridi].last, model.words.high)
  var glosses: seq[string]
  for i in model.sentenceFrom(model.bars[bridi].first)..last:
    let found = toMeaning(model.words[i].spoken)
    if found.isSome: glosses.add $found.get.gloss
  mood(glosses)


func kinded(kind, text: string): string =
  ## jmina le klesi be pa jufra pu le selci'a be le bridi mu'u `claim › see › ●●○` to `#1256` toi
  ##   .i lo kunti klesi cu sinxa pa bridi poi pagbu pa drata linji
  if kind.len == 0: text elif text.len == 0: kind else: kind & MARK_KIND & text


func glossed(gloss, places: string): string =
  ## jmina le selci'a .e `MARK_PLACES` pu le stuzi mu'u `see › ●●○` to `#1256` toi
  ##   .i lo kunti selci'a cu jmina no sinxa mu'u `●` pe zo me
  if gloss.len == 0: places else: gloss & MARK_PLACES & places


proc placed(model: Model, lookups: Lookups, lettering: Lettering, texts: var Texts, bridi: int) =
  ## ciska le selci'a be le bridi `bridi` .e ro selbri be ri to `#1256` toi
  ##   .i le bridi cu jarco le selci'a be le pamoi selbri .e pa sinxa ro stuzi mu'u `see › ●●○`
  ##       to `D1 b` toi
  ##   .i `MARK_PLACES` cu fendi le selci'a .e le sinxa
  ##   .i pa jufra cu jmina le klesi be vo'a pu ri mu'u `claim › see › ●●○` to `D3 b` toi
  ##   .i ro se cuxna selbri .e le se cuxna bridi cu jarco ro stuzi ta'i le sinxa .e le namcu .e
  ##       le cmene mu'u `see › ● v1 seer ● v2 seen thing ○ v3 conditions`
  ##   .i se ki'u bo no sinxa cu se rapli
  ##   .i ca lo nu no da cu se cuxna kei le bridi cu zbasu le cmene ca lo nu pixra
  ##       to `formsRest` toi
  let
    kind = if model.isInner(bridi): "" else: $model.mood(bridi)
    selbris = model.selbriBars(lookups, bridi)
  if selbris.len == 0: texts.rest[bridi] = cstring(kind)
  for at, selbri in selbris:
    let
      gloss = $texts.rest[selbri]
      head = model.head(lookups, selbri)
    var compact = gloss
    if head.isSome:
      let
        spoken = $model.words[head.get].spoken
        conversions = model.conversions(lookups, head.get)
      var
        filled: seq[int]
        names: seq[(int, Option[int], string)]
      for k in lookups.lut_places_by_head[head.get]:
        template found: untyped = model.places[k]
        if not found.basis.isBridiPlace: continue
        if found.position notin filled: filled.add found.position
        let bar = lookups.sumtiBar(found)
        if bar.isSome: names.add (found.position, bar, model.nameShown(lookups, lettering, found))
      let
        count = arity(spoken, conversions, filled)
        letters = lettering.lettersHead(head.get)
      if count > 0:
        let whole = glossed(gloss,
            placesSpelled(LANGUAGE_SHOWN, spoken, conversions, count, filled, filled, letters))
        compact = glossed(gloss, dots(count, filled))
        texts.chosen[selbri] = cstring(whole)
        if at == 0:
          texts.chosen[bridi] = cstring(kinded(kind, whole))
          texts.spellings[bridi] = some(Spelling(compact: kinded(kind, compact), kind: kind,
              gloss: gloss, spoken: spoken, conversions: conversions, count: count,
              filled: filled, letters: letters, names: names))
    if at == 0: texts.rest[bridi] = cstring(kinded(kind, compact))


proc glossPlaced(model: Model, lookups: Lookups, bar: int): string =
  ## le selci'a be le linji `bar` poi jarco le stuzi be pa valsi to `#1256` toi
  ##   .i pa pagbu be pa tanru cu jarco le selci'a be vo'a po'o
  ##   .i ki'u bo le sumti pe zo be cu jmina no selci'a mu'u `run` pe lu bajra be lo tumla li'u
  if Category(model.bars[bar].category) == Category.Unit:
    $model.glossTanru(bar, model.cover(lookups, bar, PARTS_GLOSSLESS))
  else: model.meaning(lookups, bar)


proc placedAlone(model: Model, lookups: Lookups, lettering: Lettering, texts: var Texts,
    bar, word: int, as_bridi: bool) =
  ## le linji `bar` cu jarco ro stuzi be le valsi `word` ca lo nu ri se cuxna to `#1256` toi
  ##   .i ri jarco le selci'a .e `MARK_PLACES` .e ro stuzi mu'u
  ##       `friend › ● p1 friend ● p2 experiencer`
  ##   .i lo se skicu be pa sumti pe `LE` cu zvati le pamoi stuzi to `#1256D5 b` toi
  ##   .ija le cmene be ri cu se vimcu ca lo nu no da cu se cuxna
  ##   .i va'o lo nu `as_bridi` jetnu kei le linji cu jarco le sinxa ca lo nu no da cu se cuxna
  ##       mu'u `friend › ●●`
  let
    gloss = model.glossPlaced(lookups, bar)
    spoken = $model.words[word].spoken
    conversions = model.conversions(lookups, word)
  var
    filled: seq[int]
    names: seq[(int, Option[int], string)]
  for k in lookups.lut_places_by_head[word]:
    template found: untyped = model.places[k]
    let is_referent = found.basis == ord(places.Basis.Description)
    if not (found.basis.isBridiPlace or is_referent): continue
    if found.position notin filled: filled.add found.position
    let sumti = lookups.sumtiBar(found)
    if is_referent: names.add (found.position, none(int), "")
    elif sumti.isSome: names.add (found.position, sumti, model.nameShown(lookups, lettering, found))
  let
    count = arity(spoken, conversions, filled)
    letters = lettering.lettersHead(word)
  if count == 0: return
  texts.chosen[bar] = cstring(glossed(gloss,
      placesSpelled(LANGUAGE_SHOWN, spoken, conversions, count, filled, filled, letters)))
  if not as_bridi: return
  let compact = glossed(gloss, dots(count, filled))
  texts.rest[bar] = cstring(compact)
  texts.spellings[bar] = some(Spelling(compact: compact, kind: "", gloss: gloss, spoken: spoken,
      conversions: conversions, count: count, filled: filled, letters: letters, names: names))


proc placedDescribed(model: Model, lookups: Lookups, lettering: Lettering, texts: var Texts,
    selbri: int) =
  ## le selbri pe pa sumti pe `LE` cu jarco ro stuzi ca lo nu ri se cuxna to `#1256D5 b` toi
  ##   .i le linji poi zo be cu jorne ke'a cu jarco le sinxa ca lo nu no da cu se cuxna
  ##       to `placedLinked` toi
  let head = model.head(lookups, selbri)
  if head.isNone: return
  for k in lookups.lut_places_by_head[head.get]:
    if model.places[k].basis == ord(places.Basis.Description):
      model.placedAlone(lookups, lettering, texts, selbri, head.get, as_bridi = false)
      return


func headsShown(model: Model, lookups: Lookups, bars: seq[int]): HashSet[int] =
  ## ro valsi poi pa bridi pe `bars` cu jarco le stuzi be ke'a to `#1256` toi
  ##   .i pa bridi cu jarco le stuzi be le pamoi selbri be vo'a po'o to `placed` toi
  for k in bars:
    if Category(model.bars[k].category) != Category.Bridi: continue
    let selbris = model.selbriBars(lookups, k)
    if selbris.len == 0: continue
    let head = model.head(lookups, selbris[0])
    if head.isSome: result.incl head.get


proc placedLinked(model: Model, lookups: Lookups, lettering: Lettering, texts: var Texts,
    linked: int, shown: HashSet[int]) =
  ## le linji pe zo be cu jarco `of` .e le selci'a be le valsi poi zo be cu jorne ke'a
  ##     to `#1256D7 a` toi
  ##   .i le linji poi zo be cu jorne ke'a cu simsa pa bridi va'o lo nu `shown` na vasru le valsi
  ##   .i va'o lo nu zo be cu punji no sumti pa stuzi mu'u lu be ca lo prulamdei li'u kei le valsi
  ##       cu du le ralju be le linji
  ##   .i le pamoi stuzi be pa seltau cu kunti ki'u lo nu no sumti .e no javni cu punji da ri
  let
    owner = model.bars[linked].parent
    word = model.wordLinked(lookups, linked)
  if owner < 0: return
  let gloss = model.glossPlaced(lookups, owner)
  if gloss.len > 0: texts.rest[linked] = cstring("of " & gloss)
  if word >= 0 and word notin shown:
    model.placedAlone(lookups, lettering, texts, owner, word, as_bridi = true)


func initTexts(count: int): Texts =
  ## ro kunti selci'a be `count` linji to `labeledRoot` toi
  Texts(places: newSeqWith(count, cstring("")), rest: newSeqWith(count, cstring("")),
      chosen: newSeqWith(count, cstring("")), spellings: newSeq[Option[Spelling]](count))


proc labeledRoot(model: Model, lookups: Lookups, texts: var Texts, root: int): seq[int] =
  ## ciska le selci'a be ro linji pe le tricu be le linji `root` gi'e dunda ro linji be ri
  ##     ta'i le porsi to `#1256` toi
  ##   .i ro sumti .e ro tcita pe `FA` cu ponse le se dunda be `placeNames`
  ##   .i va'o lo nu `IS_MEANING` jetnu kei ro drata linji cu ponse le se dunda be `meaning`
  ##   .i ba bo ro bridi .e ro selbri cu ponse le se dunda be `placed`
  ##   .i ba bo ro linji pe zo be .e ro selbri pe pa sumti cu ponse le se dunda be `placedLinked`
  ##       .a `placedDescribed`
  ##   .i pa linji poi ponse lo kunti selci'a cu jarco le klesi be vo'a
  ##   .i ro stuzi .e ro selbri .e ro sumti pe pa bridi cu zvati pa tricu po'o
  ##   .i se ki'u bo pa tricu cu ponse le selci'a poi mintu le selci'a pe le se ciska be ro tricu
  ##   .i le pu selci'a be ro linji pe le tricu cu se vimcu pu lo nu ciska to `redrawnUnits` toi
  result = lookups.tree(root)
  let lettering = model.lettering(lookups, root, result)
  for bar in result:
    (texts.places[bar], texts.rest[bar]) = (cstring(""), cstring(""))
    (texts.chosen[bar], texts.spellings[bar]) = (cstring(""), none(Spelling))
  model.placeNames(lookups, lettering, texts, root, result)
  if not IS_MEANING: return

  # ro linji cu ponse le smuni be vo'a pu lo nu ro bridi cu jarco le stuzi be vo'a
  for bar in result:
    if texts.rest[bar].lengthUnits == 0: texts.rest[bar] = cstring(model.meaning(lookups, bar))
  for bar in result:
    if Category(model.bars[bar].category) == Category.Bridi:
      model.placed(lookups, lettering, texts, bar)
  let shown = model.headsShown(lookups, result)
  for bar in result:
    case Category(model.bars[bar].category)
    of Category.Linked: model.placedLinked(lookups, lettering, texts, bar, shown)
    of Category.Selbri, Category.Tanru: model.placedDescribed(lookups, lettering, texts, bar)
    else: discard


func nameRest(texts: Texts, bar: int, category: Category): cstring =
  ## le cmene be pa linji ca lo nu ri na se cuxna
  ##   .i va'o lo nu ri ponse no selci'a kei dunda le lojbo valsi be le klesi
  ##   .i pa fancu po'o cu jdice ri
  ##   .i ki'u bo le dacti poi pa cmene cu cpana ke'a cu ka'e ponse no cmene to `built` toi
  if texts.rest[bar].lengthUnits > 0: texts.rest[bar] else: cstring(LESSON_KIND[category].lojban)


proc tokens(model: Model, chains: seq[seq[int]], unit: Unit, is_last: bool): seq[Token] =
  ## le datni be le pixra be ro valsi pe le pagbu `unit`
  ##   .i ro lerfu pe le pagbu cu zvati pa stuzi pe pa cmima
  ##   .i pa selci'a poi lidne le pamoi valsi .a le selci'a be pa pagbu poi vasru no valsi cu
  ##       ponse pa cmima poi no valsi cu zvati ke'a
  ##   .i ti zbasu no dacti
  ##   .i se ki'u bo `patched` cu karbi re pixra pu lo nu zbasu
  ##   .i ti sutra pluta ba ro kunti lerfu
  ##   .i le temci .e le klani be lo cnino `Token` cu zenba ta'i le klani be lo valsi pe `unit`
  # le pagbu cu zvati pa ju'agri po'o to `units` toi
  #   .i se ki'u bo le pamoi stuzi poi le ju'agri be ke'a cu fanmo ba le krasi be le pagbu cu stuzi
  #       ro valsi pe le pagbu
  #   .i va'o lo nu le ju'agri be le pagbu cu ponse no stuzi kei `cut` cu lidne le pagbu
  let
    text = model.text
    near = model.stopNear(unit.s)
    cut = if near >= 0: model.stops[near].at else: text.lengthUnits + 1
    editor = byId("editor")
    (is_glossed, is_english) = (not editor.hasClass("no-gloss"), not editor.hasClass("no-english"))
  # ro sinxa poi zvati no valsi .e le pamoi valsi poi le sinxa cu sinxa ke'a
  #   .i le sinxa cu cuxna le valsi to `D3 a` pe `#1101` toi
  #   .i ro le sinxa cu se porsi ta'i le se ciska
  var
    signs: seq[(int, int, int, int)]
    spans = initHashSet[(int, int)]()  # le stuzi be ro valsi .e ro sinxa poi pu se jmina
    cursor = 0  # le pamoi sinxa poi no gapru be ke'a cu pu se pixra
  for i in unit.first..unit.last: spans.incl (model.words[i].s, model.words[i].e)
  for i in unit.first..unit.last:
    template word: untyped = model.words[i]
    if word.sign_s >= 0 and not spans.containsOrIncl((word.sign_s, word.sign_e)):
      signs.add (word.sign_s, word.sign_e, i, word.group)
  let origin = unit.s  # no fancu cu pilno `unit` ki'u lo nu `JavaScript` cu fukpi `unit`
  proc hostsBetween(a, b: int): seq[HostToken] =
    ## ro stuzi be pa linji poi zvati no valsi ku'o ta'i lo porsi
    ##   .i pa sinxa poi zvati no valsi cu ponse le klesi .e le stuna'u be le pamoi valsi pe vo'a
    ##   .i ro stuzi poi se pixra cu se porsi ta'i le se ciska
    proc plain(a, b: int): HostToken =
      ## pa stuzi be lo selci'a poi zvati no valsi
      HostToken(s: a - origin, class_name: if a >= cut: "tx raw" else: "tx", text: text.slice(a, b),
          word: -1)
    var at = a
    while cursor < signs.len and signs[cursor][0] < a: inc cursor
    while cursor < signs.len and signs[cursor][1] <= b:
      let (first, last, i, group) = signs[cursor]
      if first > at: result.add plain(at, first)
      result.add HostToken(s: first - origin,
          class_name: cstring("tx sign w ") & CLASS_GROUP[Group(group)],
          text: text.slice(first, last), word: i)
      (at, cursor) = (last, cursor + 1)
    if at < b or result.len == 0: result.add plain(at, b)
  proc linesBetween(s, e: int, is_kept: bool): seq[LineToken] =
    ## ro linji be le selci'a poi jbini `s` `e`
    ##   .i va'o lo nu `is_kept` jetnu kei le pamoi linji cu ponse su'o pa stuzi
    var at = s
    for k, line in text.slice(s, e).lines:
      result.add LineToken(s: if k > 0: at - 1 - origin else: -1)
      if line.lengthUnits > 0 or (k == 0 and is_kept):
        result[^1].hosts = hostsBetween(at, at + line.lengthUnits)
      at += line.lengthUnits + 1

  # le selci'a poi lidne le pamoi valsi cu pamoi cmima
  if unit.last < unit.first:
    result.add Token(word: -1, lines: linesBetween(unit.s, unit.e, is_kept = false))
  elif unit.s < model.words[unit.first].s:
    result.add Token(word: -1, lines: linesBetween(unit.s, model.words[unit.first].s,
        is_kept = false))

  # ro valsi cu ponse pa cmima gi'e ponse ro linji poi vasru ke'a ta'i le ni gapru
  template rowsFilled(rows: untyped, i: int) =
    ## `rows` cu binxo le linji pe ro ni gapru be le valsi `i` .a li -1
    rows.setLen 0
    if i < model.words.len:
      for bar in chains[i]:
        while rows.len <= model.bars[bar].height: rows.add -1
        rows[model.bars[bar].height] = bar
  var per, next: seq[int]
  rowsFilled(next, unit.first)
  for i in unit.first..unit.last:
    template word: untyped = model.words[i]
    swap(per, next)
    rowsFilled(next, i + 1)
    # lo valsi poi le gerna cu sisti pu ke'a zi'e poi no linji cu vasru ke'a cu se tcidu no da
    #   .i le papri pe lo nu ciska cu sinxa le valsi poi le gerna cu sisti bu'u ke'a ku'o .e le
    #       valsi poi lo jufra poi na mulno cu krasi bu'u ke'a to le cimoi pixra toi
    var class_name = cstring("w ") & CLASS_GROUP[Group(word.group)]
    if model.isStop(near, word.s): class_name = class_name & cstring(" stop")
    elif word.s >= cut and chains[i].len == 0: class_name = class_name & cstring(" tail")
    if near >= 0 and model.stops[near].is_open and word.s == model.stops[near].opened:
      class_name = class_name & cstring(" opened")
    if word.refusal >= 0 and Refusal(word.refusal).isProblem:
      class_name = class_name & cstring(" bad")
    # le papri cu jarco ji'a le glico valsi be ro valsi ne'i pa drata linji
    #   .i pa lujvo poi le liste na vasru ke'a cu jarco le glico valsi be ro pagbu
    #       to `#1415D1 b` toi
    #   .i le korbi cu fendi ro lujvo poi le liste na vasru ke'a pa roi ca ro nu pixra
    #   .i ro linji poi vasru le lujvo cu fendi ji'a le lujvo pa roi ca ro nu pixra
    #   .i ro nu fendi cu zbasu lo cnino liste
    #   .i le temci be le nu fendi cu na se merli to `VII.5` toi
    let
      found = word.spoken.toMeaning
      english = if found.isSome: found.get.gloss else: cstring(word.glossParts)
    let token = Token(word: i, s: word.s - unit.s, is_seen: $word.spoken in OPENED,
        class_name: class_name,
        text: text.slice(word.s, word.e), gloss: word.gloss, english: english,
        width: max(if is_glossed: word.gloss.lengthUnits else: 0,
        if is_english: english.lengthUnits else: 0),
        lines: linesBetween(word.e, if i < unit.last: model.words[i + 1].s else: unit.e,
        is_kept = true))
    for row in 0 ..< per.len:
      let k = per[row]
      if k < 0:
        token.rows.add RowToken(bar: -1)
        continue
      template bar: untyped = model.bars[k]
      var class_name = CLASS_MARK[Category(bar.category)]
      if bar.first == i: class_name = class_name & cstring(" s")
      if bar.last == i: class_name = class_name & cstring(" e")
      token.rows.add RowToken(bar: k, category: bar.category, class_name: class_name,
          is_first: bar.first == i, is_last: bar.last == i,
          is_joined: bar.last > i and row < next.len and next[row] == k)
    result.add token
  result[^1].is_broken = not is_last
  result[^1].is_ended = is_last and (text.lengthUnits == 0 or
      text.slice(text.lengthUnits - 1, text.lengthUnits) == "\n")

  # ro datni poi galfi le ka se viska cu cmima `look`
  for token in result:
    var look = cstring($token.width & (if token.is_broken: "b" else: "") &
        (if token.is_ended: "e" else: ""))
    for piece in [token.class_name, token.text, token.gloss, token.english]:
      look = look & cstring("\x1f") & piece
    for r in 0 ..< token.rows.len:
      template row: untyped = token.rows[r]
      look = look & cstring("\x1f") & cstring($row.category) & cstring(" ") & row.class_name
      if row.is_joined: look = look & cstring(" j")
    for k in 0 ..< token.lines.len:
      look = look & cstring("\x1e")
      for n in 0 ..< token.lines[k].hosts.len:
        template host: untyped = token.lines[k].hosts[n]
        look = look & cstring("\x1f") & host.class_name & cstring("\x1f") & host.text
    token.look = look


var LUT_LOOK_BY_ROW: seq[(cstring, cstring, cstring)]
  ## le namcu .e le ni gapru .e le stuzi be ro ni gapru ta'i lo selci'a pe `CSS`
  ##   .i ro selci'a cu se zbasu pa roi po'o


proc rowsReady(count: int) =
  ## zbasu le cmima pe `LUT_LOOK_BY_ROW` poi le pu se zbasu cu na vasru ke'a
  for row in LUT_LOOK_BY_ROW.len..<count:
    LUT_LOOK_BY_ROW.add (cstring($row), cstring("var(--h" & $row & ", 7px)"),
        cstring("calc(") & rowsAbove(row) & cstring(")"))


proc hosted(hosts: seq[HostToken], shown: Shown): seq[JsObject] =
  ## zbasu pa dacti ro stuzi pe `hosts` gi'e jmina ro dacti `shown`
  for host in hosts:
    result.add spanned("span", host.class_name, host.text)
    shown.hosts.add result[^1]


proc tokenBuilt(token: Token) =
  ## zbasu ro dacti pe `token` gi'e ciska no stuna'u to `tokenKeyed` toi
  let shown = Shown()
  token.shown = shown
  var col_gap = JsObject(nil)
  if token.word >= 0:
    let
      (ann_word, ann_gap) = (drawn(), drawn())
      host = spanned("span", token.class_name, token.text)
      tx = spanned("span", "tx")
      col_word = spanned("span", "col")
      tk = spanned("span", "tk")
    col_gap = spanned("span", "col")
    shown.hosts.add host
    tx.append host
    col_word.append tx
    col_word.append ann_word
    col_gap.append ann_gap
    tk.append col_word
    tk.append col_gap
    shown.nodes.add tk
    for (class_name, gloss) in [(cstring("gl c"), token.gloss), (cstring("gl g"), token.english)]:
      let (gloss_word, gloss_gap) = (spanned("span", class_name), spanned("span", class_name))
      gloss_word.attribute("data-gl", gloss)
      gloss_gap.attribute("data-gl", " ")
      ann_word.append gloss_word
      ann_gap.append gloss_gap
    rowsReady(token.rows.len + 1)
    let padding = LUT_LOOK_BY_ROW[token.rows.len][2]
    col_word.styled("--n", cstring($token.width))
    col_word.styled("--pb", padding)
    col_gap.styled("--n", "1")
    col_gap.styled("--pb", padding)
    for r in 0 ..< token.rows.len:
      template row: untyped = token.rows[r]
      let (cell_word, cell_gap) = (spanned("span", "cell"), spanned("span", "cell"))
      for cell in [cell_word, cell_gap]:
        cell.attribute("data-r", LUT_LOOK_BY_ROW[r][0])
        cell.styled("--h", LUT_LOOK_BY_ROW[r][1])
      if row.bar >= 0:
        let (category, piece) = (Category(row.category), spanned("i", row.class_name))
        piece.styled("--k", HUE_CATEGORY[category])
        cell_word.append piece
        shown.pieces.add piece
        if row.is_joined:
          let joint = spanned("i", CLASS_MARK[category])
          joint.styled("--k", HUE_CATEGORY[category])
          cell_gap.append joint
          shown.pieces.add joint
      ann_word.append cell_word
      ann_gap.append cell_gap

  # le papri pe lo nu ciska cu cfari pa cnino linji be lo selci'a ca ro jufra to `D1 c` toi
  #   .i le selci'a na cenba
  #   .i le denpa sinxa poi lidne zo .i cu zvati le cnino linji gi'e cfari le bavla'i pagbu
  for k in 0 ..< token.lines.len:
    if k > 0:
      let mark = created("br")
      shown.breaks.add mark
      shown.nodes.add mark
    let hosts = hosted(token.lines[k].hosts, shown)
    if k == 0 and not col_gap.isNil:
      for n in countdown(hosts.high, 0): col_gap.prepend hosts[n]
    elif hosts.len > 0:
      let (tk, alone) = (spanned("span", "tk"), spanned("span", "col"))
      for host in hosts: alone.append host
      tk.append alone
      shown.nodes.add tk
  if token.is_broken:
    let gap = spanned("span", "brk")
    gap.contentEditable = cstring("false")
    gap.attribute("aria-hidden", "true")
    shown.nodes.add gap
  if token.is_ended: shown.nodes.add spanned("br", "ph")
  shown.parents = shown.hosts.mapIt(it.parentNode)


proc hosts(unit: JsObject): seq[JsObject] = unit.queryAll("[data-s]")
  ## ro stuzi pe lo selci'a pe pa pagbu ta'i le porsi


proc isBreak(host: JsObject): bool = host.tagName.to(cstring) == "BR"
  ## jdice lo du'u pa stuzi cu linji fanmo


proc size(host: JsObject): int =
  ## lo klani be lo lerfu pe pa stuzi
  if host.isBreak: 1 else: host.textContent.to(cstring).lengthUnits


proc isStanding(token: Token): bool =
  ## jdice lo du'u ro stuzi pe `token` ca'o vasru le selci'a be vo'a gi'e zvati le stuzi be vo'a
  var texts = if token.word >= 0: @[token.text] else: @[]
  for k in 0 ..< token.lines.len:
    for n in 0 ..< token.lines[k].hosts.len: texts.add token.lines[k].hosts[n].text
  token.shown.breaks.allIt(it.isConnected.to(bool)) and
      token.shown.hosts.isHeld(token.shown.parents, texts)


proc isTextWhole(element: JsObject, unit: Unit): bool =
  ## jdice lo du'u le dacti be le pagbu `unit` cu vasru le mulno selci'a be le pagbu
  ##   .i pa nu ciska cu ka'e punji pa pagbu be le selci'a le dacti be pa drata pagbu
  ##   .i va'o la'e di'u no stuzi pe le papri cu mapti pa stuzi poi le korbi cu zvati ke'a
  var size = 0
  for host in element.hosts: size += host.size
  size == unit.e - unit.s


proc isIntact(element: JsObject, unit: Unit): bool =
  ## jdice lo du'u no nu ciska cu galfi le dacti be le pagbu `unit` ba le romoi pixra
  element.isTextWhole(unit) and element.tokensOf.allIt(it.isStanding)


proc renumbered(element: JsObject, shift_word, shift_bar: int) =
  ## muvdu le stuna'u be ro valsi .e ro linji ne'i le dacti be pa pagbu .e ro `Token` pe le dacti
  ##   .i ki'u bo `built` cu tcidu le stuna'u be ro linji ne'i `Token`
  if shift_word != 0:
    for node in element.queryAll("[data-w]"):
      node.attribute("data-w", cstring($(node.attributeInt("data-w") + shift_word)))
  if shift_bar != 0:
    for node in element.queryAll("[data-b]"):
      node.attribute("data-b", cstring($(node.attributeInt("data-b") + shift_bar)))
  for token in element.tokensOf:
    if token.word >= 0: token.word += shift_word
    for row in token.rows.mitems:
      if row.bar >= 0: row.bar += shift_bar
    for line in token.lines.mitems:
      for host in line.hosts.mitems:
        if host.word >= 0: host.word += shift_word


proc tokenKeyed(token: Token, texts: Texts) =
  ## ciska le stuna'u .e le cmene be ro dacti pe `token`
  ##   .i ti cenba no da poi `look` cu vasru ke'a
  ##   .i se ki'u bo pa dacti poi ti cenba ke'a cu na se ganra
  ##   .i `data-s` pe ro stuzi cu kancu bu'u le krasi be le pagbu to `opening` toi
  template shown: untyped = token.shown
  var at = 0  # le stuna'u pe le bavla'i stuzi
  if token.word >= 0:
    let host = shown.hosts[0]
    host.toggled("seen", token.is_seen)
    host.attributeKept("data-w", cstring($token.word))
    host.attributeKept("data-s", cstring($token.s))
    at = 1
  for k in 0 ..< token.lines.len:
    if k > 0: shown.breaks[k-1].attributeKept("data-s", cstring($token.lines[k].s))
    for n in 0 ..< token.lines[k].hosts.len:
      template host: untyped = token.lines[k].hosts[n]
      shown.hosts[at].attributeKept("data-s", cstring($host.s))
      if host.word >= 0: shown.hosts[at].attributeKept("data-w", cstring($host.word))
      inc at
  var p = 0  # le stuna'u pe le bavla'i pagbu be lo linji
  for r in 0 ..< token.rows.len:
    template row: untyped = token.rows[r]
    if row.bar < 0: continue
    let (piece, bar) = (shown.pieces[p], cstring($row.bar))
    piece.attributeKept("data-b", bar)
    piece.attributeKept("data-n", texts.nameRest(row.bar, Category(row.category)))
    if texts.chosen[row.bar].lengthUnits > 0:
      piece.attributeKept("data-f", texts.chosen[row.bar])
    else: piece.unattributed("data-f")
    inc p
    if not row.is_joined: continue
    shown.pieces[p].attributeKept("data-b", bar)
    inc p


proc columns(model: Model, chains: seq[seq[int]], texts: Texts, unit: Unit, u: int,
    is_last: bool): JsObject =
  ## pixra ro valsi pe le pagbu `unit` ta'i pa stuzi be lo selci'a be'o .e lo cmene be le selma'o
  ##     .e lo linji
  ##   .i ro lerfu pe le pagbu cu zvati pa stuzi pe le papri
  ##   .i le pagbu cu fanmo fi pa dacti pe `brk` va'o lo nu le pagbu cu na romoi
  let
    box = spanned("div", "unit")
    tokens = model.tokens(chains, unit, is_last)
  box.attribute("data-u", cstring($u))
  box.start = unit.s
  for token in tokens:
    token.tokenBuilt
    token.tokenKeyed(texts)
    for node in token.shown.nodes: box.append node
  box.tokensSet(tokens)
  box


func units(model: Model): seq[Unit] =
  ## ro pagbu be le selci'a poi pa linji be le se ciska cu krasi bu'u ke'a to `D1 c` toi
  ##   .i pa pagbu cu cfari ca pa valsi pe `I` .a `NIhO` poi no linji be le selci'a cu sepli ke'a
  ##       le valsi poi lidne ke'a
  ##   .i ri cfari bu'u le pamoi lerfu poi na kunti gi'e lidne le valsi
  ##   .i ji'a pa pagbu cu cfari bu'u le krasi be ro ju'agri to `#1277D4` toi
  ##   .i se ki'u bo le pagbu pe pa ju'agri cu na cenba ca lo nu pa drata ju'agri cu cenba
  ##       to `paragraphsShown` toi
  ##   .i se ki'u bo le pagbu cu mapti le linji poi `columns` cu cfari ke'a
  ##   .i ji'a no pagbu cu zvati re ju'agri
  ##   .i ji'a pa ju'agri poi vasru no valsi cu pagbu pa pagbu poi vasru no valsi to `#1457D1` toi
  ##   .i se ki'u bo pa se tcidu poi le gunka na pu tcidu so'i ju'agri be ke'a cu ponse so'i pagbu
  ##   .i se ki'u bo le papri cu pixra le ju'agri poi jibni le se viska po'o
  let text = model.text
  var unit = Unit(first: 0, last: -1, s: 0, e: text.lengthUnits)
  template opened(at, word_first, word_last, low: int) =
    ## fanmo le pagbu bu'u le pamoi lerfu poi na kunti gi'e lidne `at` gi'e cfari pa cnino pagbu
    ##   .i le lerfu cu na zvati pu `low`
    var cut = at
    while cut > low and not text.isSpace(cut - 1): dec cut
    unit.e = cut
    result.add unit
    unit = Unit(first: word_first, last: word_last, s: cut, e: text.lengthUnits)

  # ro ju'agri poi lidne le pamoi valsi cu ponse pa pagbu poi vasru no valsi
  if model.words.len > 0:
    for at in text.startsParagraph(0, model.words[0].s): opened(at, 0, -1, unit.s)

  # pa pagbu cu cfari bu'u pa ju'agri .a pa valsi pe `I` .a `NIhO`
  #   .i ro ju'agri poi zvati re valsi gi'e vasru no valsi cu ponse pa pagbu poi vasru no valsi
  #   .i le romoi ju'agri poi cfari bu'u le kunti cu vasru le bavla'i valsi
  #   .i ri cfari bu'u le krasi be vo'a .e nai le bavla'i valsi
  #   .i ki'u bo pa valsi poi na cfari le ju'agri cu cenba no pagbu to `#1457D4 a` toi
  for i in 0..<model.words.len:
    unit.last = i
    if i + 1 >= model.words.len: break
    let
      next_s = model.words[i + 1].s
      starts = text.startsParagraph(model.words[i].e, next_s)
    for at in starts: opened(at, i + 1, i, max(unit.s, model.words[i].e))
    if starts.len > 0 or $model.words[i + 1].gloss notin ["I", "NIhO"] or
        text.slice(model.words[i].e, next_s).lines.len != 1: continue
    opened(next_s, i + 1, i + 1, max(unit.s, model.words[i].e))

  # ro ju'agri poi lidne le romoi valsi cu ponse pa pagbu poi vasru no valsi
  let tail = if model.words.len > 0: model.words[^1].e else: 0
  for at in text.startsParagraph(tail, text.lengthUnits):
    if at < text.lengthUnits: opened(at, model.words.len, model.words.len - 1, unit.s)
  result.add unit


func weight(unit: Unit): int =
  ## le klani be lo valsi pe `unit` .a le se jdice be ri ta'i le ni clani to `UNITS_WORD` toi
  ##   .i pa pagbu poi vasru no valsi cu ponse su'o pa valsi
  if unit.last >= unit.first: unit.last - unit.first + 1
  else: max(1, int(float(unit.e - unit.s) / UNITS_WORD))



#[ ni'o ni'o ni'o lo nu cmene lo linji ]#

func lineIndex(lines: seq[float], top: float): int =
  ## le stuna'u pe le linji be lo selci'a poi le gapru be ke'a cu du `top` ne'i `lines`
  ##   .i `lines` cu porsi ro linji ta'i le gapru
  let k = lines.lowerBound(top - 0.5)
  if k < lines.len and abs(lines[k] - top) < 0.5: k else: -1


proc dropped(fill: Fill) =
  ## vimcu ro dacti pe le tanxe `fill`
  fill.el.removed
  for dot in fill.dots: dot.removed
  fill.host.toggled("host", false)
  fill.host.fillSet(nil)


proc dropped(label: Label) =
  ## vimcu le dacti pe le cmene `label`
  label.el.removed
  label.host.labelSet(nil)


proc built(view: View) =
  ## basti ro pagbu be pa linji poi zvati pa linji be lo selci'a pa tanxe poi ponse re mluni korbi
  ##   .i le papri cu zbasu le tanxe pe ro pagbu be le selci'a poi se pixra gi'e ponse no tanxe
  ##   .i le papri cu tcidu ro stuzi pu lo nu ciska
  ##   .i ki'u bo no nu ciska cu rinka lo nu le papri cu rapli lo nu kanji le stuzi
  ##   .i ro pagbu be lo linji cu se facki ta'i `Token`
  ##   .i se ki'u bo pa nu merli cu sisku no dacti
  var
    stretches: seq[Stretch]
    lut_stretch_by_place = initPlaces()
    held: seq[JsObject]  # ro pagbu be lo linji poi pu ponse pa tanxe .a pa cmene
    drawn: seq[Shown]
  doAssert view.model.bars.len < 1048576, "place in table of places holds each bar; got `" &
      $view.model.bars.len & "` bars"
  for u in 0..<view.units.len:
    if not view.is_loaded[u] or view.is_built[u]: continue
    view.is_built[u] = true

    # le papri cu tcidu le stuzi be ro valsi pa roi po'o to `#1489` toi
    #   .i le stuzi be ro pagbu be lo linji cu stali va'o le zunle be le valsi
    #   .i se ki'u bo pa valsi poi jgari le dacti be vo'a cu se merli pa roi po'o
    let tokens = view.elements[u].tokensOf
    var tops, lefts, lines: seq[float]
    for token in tokens:
      if token.word < 0: continue
      let r = token.shown.nodes[0].rect
      tops.add r.top.to(float)
      lefts.add r.left.to(float)
      if token.shown.reaches.len == token.shown.pieces.len: continue
      for piece in token.shown.pieces:
        let reach = piece.rect
        token.shown.reaches.add (reach.left.to(float) - lefts[^1],
            reach.right.to(float) - lefts[^1])
    for top in sorted(tops):
      if lines.len == 0 or top - lines[^1] >= 0.5: lines.add top

    # ro pagbu be pa linji ne'i pa linji be lo selci'a cu zvati pa cmima be `stretches`
    var k = -1  # le stuna'u pe le valsi
    for token in tokens:
      if token.word < 0: continue
      inc k
      drawn.add token.shown
      let line = lines.lineIndex(tops[k])
      var p = 0  # le stuna'u pe le bavla'i pagbu
      for r in 0 ..< token.rows.len:
        template row: untyped = token.rows[r]
        if row.bar < 0: continue
        for is_joint in [false, true]:
          if is_joint and not row.is_joined: break
          let
            piece = token.shown.pieces[p]
            left = lefts[k] + token.shown.reaches[p][0]
            right = lefts[k] + token.shown.reaches[p][1]
          inc p
          if not piece.fillOf.isNil: piece.fillOf.is_alive = false
          if not piece.fillOf.isNil or not piece.labelOf.isNil: held.add piece
          var found = lut_stretch_by_place.placeKept(u, line, row.bar)
          if found < 0:
            found = stretches.len
            lut_stretch_by_place.placeSet(u, line, row.bar, found)
            stretches.add Stretch(bar: row.bar, unit: u, line: line, row: r, left: left,
                right: right, host: piece, host_left: left, host_right: right)
          template stretch: untyped = stretches[found]
          if IS_DRIVEN: stretch.parts.add piece
          stretch.left = min(stretch.left, left)
          stretch.right = max(stretch.right, right)
          if left < stretch.host_left:
            (stretch.host, stretch.host_left, stretch.host_right) = (piece, left, right)
          if is_joint: continue
          if row.is_first: stretch.is_started = true
          if row.is_last: stretch.is_ended = true

  # le papri cu ciska ro tanxe ba lo nu tcidu ro stuzi
  #   .i ro fanmo poi le linji be le se ciska cu katna ke'a cu ponse pa dasri be lo sferi to `#1395`
  #       toi
  #   .i pa fanmo cu se katna va'o lo nu no pagbu be le linji cu ponse le klesi po'u `s` .a `e`
  #   .i le linji cu cfari pa `px` ba le romoi kunti pagbu be le sferi
  #   .i pa cmalu pagbu cu ponse lo mleca sferi gi'e ponse su'o pa sferi bu'u ro fanmo poi se katna
  #   .i pa pagbu poi pu ponse le mintu tanxe cu jgari le tanxe gi'e cenba le stuzi po'o
  #       to `patched` toi
  for shown in drawn:
    if shown.is_solo: continue
    shown.is_solo = true
    for piece in shown.pieces: piece.toggled("solo", true)
  for k in 0..<stretches.len:
    template stretch: untyped = stretches[k]
    let
      host = stretch.host
      right = stretch.host_right - stretch.right
      width = stretch.right - stretch.left
      ends = ord(not stretch.is_started) + ord(not stretch.is_ended)
      count = if ends == 0: 0 else: clamp(int((width - 1.0) / (PITCH_DOT * float(ends))), 1, DOTS)
      reach = float(count) * PITCH_DOT + 1.0
      lead = if stretch.is_started: 0.0 else: reach
      tail = if stretch.is_ended: 0.0 else: reach
    var fill = host.fillOf
    if not fill.isNil and (fill.lead != lead or fill.tail != tail):
      fill.dropped
      fill = nil
    if fill.isNil:
      fill = Fill(el: spanned("span", "fill"), host: host, cut: lead, lead: lead, tail: tail,
          right: NaN)
      host.prepend fill.el
      for (is_whole, side) in [(stretch.is_ended, cstring("more e")),
          (stretch.is_started, cstring("more s"))]:
        if is_whole: continue
        let mark = spanned("span", side)
        mark.styled("width", cstring($(float(count) * PITCH_DOT) & "px"))
        mark.styled("background-size", cstring($PITCH_DOT & "px 100%"))
        fill.el.followed mark
        fill.dots.add mark
      fill.el.styled("left", cstring($lead & "px"))
      host.toggled("host", true)
      host.fillSet(fill)
    if fill.right != right:
      fill.right = right
      fill.el.styled("right", cstring($(right + tail) & "px"))
      if not stretch.is_ended: fill.dots[0].styled("right", cstring($right & "px"))
    fill.bar = stretch.bar
    fill.unit = stretch.unit
    fill.line = stretch.line
    fill.row = stretch.row
    fill.left = stretch.left
    fill.width = width
    fill.is_alive = true
    fill.parts = stretch.parts
    view.fills.add fill
    let label = host.labelOf
    if label.isNil: continue
    label.bar = fill.bar
    label.unit = fill.unit
    view.labels.add label
  for piece in held:
    if not piece.fillOf.isNil and piece.fillOf.is_alive: continue
    if not piece.fillOf.isNil: piece.fillOf.dropped
    if not piece.labelOf.isNil: piece.labelOf.dropped


var
  MEANINGS: JsObject
    ## lo smuni be ro valsi pe le liste ge'u ta'i `JSON` poi le papri cu vasru ke'a
  ENTRIES: seq[Entry]
    ## ro valsi pe le liste ta'i lo selci'a poi le nu sisku cu tcidu ke'a
    ##   .i le papri cu cupra ri ca le pamoi nu sisku ki'u lo nu le nu cupra cu masno
  KEYS: seq[cstring]  ## le valsi pe `MEANINGS` pe ro cmima be `ENTRIES` ta'i le porsi


proc parsed(text: cstring): JsObject {.importjs: "JSON.parse(#)".}
  ## le se tcidu be lo selci'a pe `JSON`
proc owns(node: JsObject, key: cstring): bool
    {.importjs: "Object.prototype.hasOwnProperty.call(#, #)".}
  ## jdice lo du'u `node` ponse `key` ne'i vo'a
  ##   .i lo ckaji be ro dacti pe `JavaScript` po'u zoi gy. constructor .gy. cu na se jdice


proc meaningsLoaded() =
  ## tcidu le smuni be ro valsi pe le liste pa roi
  if MEANINGS.isNil:
    let node = byId("meanings")
    MEANINGS = if node.isNull: emptyObject() else: parsed(node.textContent.to(cstring))


proc toMeaning(text: cstring): Option[Found] =
  ## le smuni be pa valsi pe le liste
  ##   .i le valsi cu du le valsi poi le genturfa'i cu tcidu ke'a to `Word.spoken` toi
  ##   .i se ki'u bo le valsi cu se ciska ta'i lo cmalu lerfu gi'e vasru no lerfu po'u denpa bu .e
  ##       no lerfu po'u slaka bu
  ##   .i pa lujvo cu ponse ji'a lo pagbu .e `is_english` to `meaningsJson` toi
  meaningsLoaded()
  if not MEANINGS.owns(text): return none(Found)
  let
    entry = MEANINGS[text]
    is_lujvo = entry["length"].to(int) > 2
  some(Found(gloss: entry[0].to(cstring), definition: entry[1].to(cstring),
      parts: if is_lujvo: entry[2].to(cstring) else: cstring(""),
      is_english: is_lujvo and entry[3].to(bool)))


proc glossed(word: Word, found: Option[Found]): cstring =
  ## le glico valsi be pa valsi poi le ctuca cu jarco ke'a ne'i le liste be ro pagbu
  ##   .i pa valsi poi pa lerfu .a pa sinxa cu sinxa ke'a cu jarco le valsi poi le genturfa'i cu
  ##       tcidu ke'a ta'i ke'a
  ##   .i pa lujvo poi le liste na vasru ke'a cu jarco le glico valsi poi le cnita cu jarco ke'a
  ##       to `#1415D1 b` toi
  let
    parts = if found.isNone: word.glossParts else: ""
    gloss =
      if found.isSome and found.get.gloss.lengthUnits > 0: found.get.gloss
      elif parts.len > 0: cstring(parts)
      else: cstring(LESSON_NONE)
  if word.sign_s >= 0: word.spoken & cstring(" · ") & gloss else: gloss


proc taughtKind(view: View, bar: int): (cstring, cstring) =
  ## le glico cmene .e le glico selci'a be pa linji
  ##   .i le selci'a cu du lo smuni pe le liste va'o lo nu le liste cu vasru ke'a to `D1 c` toi
  template model: untyped = view.model
  let
    seen = model.bars[bar]
    lesson = LESSON_KIND[Category(seen.category)]
  case lesson.basis
  of Basis.Name:
    let found = cstring(lesson.lojban).toMeaning
    if found.isSome: return (found.get.gloss, found.get.definition)
    (cstring(lesson.english), cstring(lesson.text))
  of Basis.Marker:
    var glosses: seq[string]
    for k in seen.first .. seen.last: glosses.add $model.words[k].gloss
    let
      word = model.words[seen.first + glosses.marking(Category(seen.category), 0, glosses.high)]
      found = word.spoken.toMeaning
    if found.isNone: return (cstring(lesson.english), cstring(LESSON_NONE))
    (cstring(lesson.english),
        cstring(shownMarker($word.spoken, $found.get.gloss, $found.get.definition)))
  of Basis.Own: (cstring(lesson.english), cstring(lesson.text))


proc returned(should_show = true)
proc selectionOffsets*(): Option[(int, int, bool)]


proc picking(view: View, node: JsObject, key: Key) =
  ## rinka lo nu pa nu samcu'a `node` cu cuxna `key` gi'e xruti le cuxna pe le batke le selci'a
  ##   .i le nu samcu'a cu na klama le papri
  ##   .i ki'u bo le papri cu vimcu ro cuxna va'o lo nu samcu'a lo drata be le pixra
  node.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    STACK.setLen 0
    view.picked(key)
    returned())


proc rowed(view: View, row: JsObject, key: Key) =
  ## rinka lo nu pa pagbu cu se cuxna ta'i lo nu samcu'a .a lo nu danre zoi gy. Enter .gy. .a
  ##     lo kunti batke
  row.attribute("tabindex", "0")
  row.attribute("role", "button")
  view.picking(row, key)
  row.listened("keydown", Work.Controls, proc(event: JsObject) =
    let pressed = event.key.to(cstring)
    if pressed == "Enter" or pressed == " ":
      discard event.preventDefault()
      STACK.setLen 0
      view.picked(key)
      returned())


proc lojbanic(node: JsObject): JsObject =
  ## `node` poi se ciska ta'i la lojban. ne'i le glico ctuca
  node.attribute("lang", "jbo")
  node


proc listed(view: View, bar: int): JsObject =
  ## pa linji poi le ctuca cu skicu ke'a
  ##   .i ciska le klesi .e le glico cmene .e le valsi pe le linji .e le glico selci'a
  template model: untyped = view.model
  let
    seen = model.bars[bar]
    category = Category(seen.category)
    swatch = spanned("i", cstring("sw " & $CLASS_MARK[category]))
    top = spanned("span", "top")
    body = created("span")
    (english, text) = view.taughtKind(bar)
  result = created("li")
  result.attribute("data-b", cstring($bar))
  swatch.styled("--k", HUE_CATEGORY[category])
  top.append spanned("span", "kind", cstring(LESSON_KIND[category].lojban)).lojbanic
  top.append spanned("span", "en", english)
  top.append spanned("q", "",
      model.text.slice(model.words[seen.first].s, model.words[seen.last].e)).lojbanic
  body.append top
  body.append spanned("span", "what", text)
  result.append swatch
  result.append body
  view.rowed(result, Key(is_word: false, index: bar))


proc worded(view: View, index: int): JsObject =
  ## pa valsi poi le ctuca cu skicu ke'a ne'i le liste be ro pagbu
  let
    word = view.model.words[index]
    top = spanned("span", "top")
    body = created("span")
    found = word.spoken.toMeaning
  result = created("li")
  result.attribute("data-p", cstring($index))
  top.append spanned("b", cstring("w " & $CLASS_GROUP[Group(word.group)]), word.text).lojbanic
  top.append spanned("span", "sel", word.gloss)
  top.append spanned("span", "en", word.glossed(found))
  body.append top
  result.append spanned("i", "sw dotted")
  result.append body
  view.rowed(result, Key(is_word: true, index: index))


proc pathed(view: View, bars: seq[int]): JsObject =
  ## jarco ro linji poi vasru le se cuxna ku'o ta'i lo porsi poi le traji cmalu cu pamoi
  ##   .i ro linji cu cuxna vo'a ca lo nu samcu'a
  result = spanned("nav", "path")
  if bars.len == 0: return
  result.append spanned("span", "", said(Caption.In)).voiced
  # le papri cu ciska le stuzi be pa sumti ne'i le batke be ri
  let names = view.texts.places
  for bar in bars:
    var text = LESSON_KIND[Category(view.model.bars[bar].category)].lojban
    if bar < names.len and names[bar].lengthUnits > 0: text.add " · " & $names[bar]
    let button = spanned("button", "", cstring(text))
    button.attribute("type", "button")
    button.attribute("data-b", cstring($bar))
    view.picking(button, Key(is_word: false, index: bar))
    result.append button.lojbanic


proc parted(view: View, bar: int): seq[Key] =
  ## ro pagbu be pa linji ta'i le porsi pe le se ciska
  ##   .i pa pagbu cu du pa linji poi le linji cu vasru ke'a .a pa valsi poi no ri cu vasru
  template model: untyped = view.model
  var starts: seq[(int, Key)]
  for kid in view.lookups.kids[bar]:
    starts.add (model.bars[kid].first, Key(is_word: false, index: kid))
  for word in model.bars[bar].first .. model.bars[bar].last:
    var is_held = false
    for kid in view.lookups.kids[bar]:
      if model.bars[kid].first <= word and word <= model.bars[kid].last: is_held = true
    if not is_held: starts.add (word, Key(is_word: true, index: word))
  starts.sort(proc(a, b: (int, Key)): int = cmp(a[0], b[0]))
  for (_, key) in starts: result.add key


proc sibling(view: View, key: Key, step: int): Option[Key] =
  ## facki le pagbu poi prula'i ja bavla'i `key` ja'i `step`
  ##   .i le re pagbu cu pagbu pa linji
  ##   .i va'o lo nu pa linji cu vasru pa pagbu po'o kei le linji cu basti le pagbu
  ##   .i ro linji poi no linji cu vasru ke'a cu pagbu le se ciska
  ##   .i dunda no da va'o lo nu no pagbu cu zvati le stuzi
  template model: untyped = view.model
  var node = key
  while true:
    var parent = -1
    if node.is_word:
      for bar in view.lookups.chains[node.index]:
        if parent < 0 or model.bars[bar].height < model.bars[parent].height: parent = bar
    else: parent = model.bars[node.index].parent
    var parts: seq[Key]
    if parent >= 0: parts = view.parted(parent)
    elif not node.is_word:
      for k, bar in model.bars:
        if bar.parent < 0: parts.add Key(is_word: false, index: k)
    if parent >= 0 and parts.len == 1:
      node = Key(is_word: false, index: parent)
      continue
    let at = parts.find(node) + step
    if at < 0 or at >= parts.len or parts.find(node) < 0: return none(Key)
    return some(parts[at])


proc acted(action: Action)


proc shownKey(action: Action): cstring =
  ## le cmene be le batke pe `action` ta'i le batke pe le skami be le prenu
  let shown = SHORTCUTS[action].shown
  cstring(if IS_APPLE: shown.replace("Ctrl+", "Cmd+") else: shown)


proc keyed(shown: cstring): JsObject =
  ## pa cmene be pa batke be'o poi le papri cu jarco ke'a ne'i le dacti pe le se zukte
  ##   .i lo samtci poi cusku lo selci'a cu cusku ri ta'i `aria-keyshortcuts` gi'e na cusku ti
  result = spanned("kbd", "", shown)
  result.attribute("aria-hidden", "true")


proc tabled(view: View, sheet: JsObject, index: int) =
  ## jmina le liste be ro stuzi be le brivla po'u le valsi `index` le ctuca
  ##   .i ro linji pe le liste cu cusku pa stuzi .e lo sumti poi zvati ke'a
  ##   .i le liste cu porsi ja'i le selbri poi lo cmavo be `SE` cu galfi ke'a
  ##       to `D3 b` pe `#1186` toi
  ##   .i ku'i ro cmene cu cmene lo stuzi be le brivla
  ##   .i le linji cu cusku `NotSaid` va'o lo nu no sumti cu zvati le stuzi
  ##   .i lo nu cuxna pa linji cu cuxna le sumti
  template model: untyped = view.model
  let
    spoken = $model.words[index].spoken
    names = namesPlaces(spoken)
    conversions = model.conversions(view.lookups, index)
  var
    count = names.len
    cached = (-1, Lettering())
  for conversion in conversions: count = max(count, conversion)
  for k in view.lookups.lut_places_by_head[index]:
    template found: untyped = model.places[k]
    count = max(count, max(found.place, found.position))
  if count == 0: return
  let
    letters = model.lettersHead(view.lookups, cached, index)
    table = spanned("table", "places")
  table.append spanned("caption", "heading", said(Caption.Here)).voiced
  for position in 1 .. count:
    let
      place = position.toPlace(conversions)
      row = created("tr")
      name = if LANGUAGE_SHOWN == Language.Lojban: spoken.described(place)
        elif place <= names.len: some(names[place - 1]) else: none(string)
      cell = spanned("td", "name", cstring(name.get("")))
    row.attribute("data-place", cstring($position))
    row.append spanned("th", "", cstring(numbered(letters, position)))
    row.append cell.voiced
    var
      fillers: seq[string]
      bar = none(int)
    for k in view.lookups.lut_places_by_head[index]:
      template found: untyped = model.places[k]
      if found.position != position: continue
      let text = $model.text.slice(model.words[model.firstTagged(view.lookups, found)].s,
          model.words[found.last].e)
      if text notin fillers: fillers.add text
      if bar.isNone: bar = view.lookups.sumtiBar(found)
    if fillers.len == 0: row.append spanned("td", "none", said(Caption.NotSaid)).voiced
    else:
      # pa batke ne'i le liste cu cuxna le sumti gi'e na galfi le tarmi be le liste
      let
        filler = spanned("td", "filler")
        text = spanned(if bar.isSome: cstring("button") else: cstring("span"), "",
            cstring(fillers.join(" · ")))
      if bar.isSome:
        text.attribute("type", "button")
        view.picking(text, Key(is_word: false, index: bar.get))
      filler.append text.lojbanic
      row.append filler
    table.append row
  sheet.append table


proc located(view: View, sheet: JsObject, bar: int) =
  ## jmina ro stuzi poi le sumti pe le linji `bar` cu zvati ke'a ne'i le bridi
  template model: untyped = view.model
  var cached = (-1, Lettering())
  for k in 0..<model.places.len:
    template found: untyped = model.places[k]
    if not found.basis.isBridiPlace or view.lookups.sumtiBar(found) != some(bar): continue
    let letters = model.lettersHead(view.lookups, cached, found.head)
    sheet.append spanned("p", "fills", cstring(filled(LANGUAGE_SHOWN, letters, found.position,
        found.place, model.selbri(view.lookups, found), $model.words[found.head].spoken,
        found.placeName))).voiced


proc acting(view: View, sheet: JsObject, key: Key) =
  ## jmina lo batke poi cuxna lo barda .a lo cmalu .a lo prula'i .a lo bavla'i pagbu
  ##   .i ji'a jmina le batke poi ganlo le ctuca
  ##   .i ro batke cu jarco le batke pe le skami poi zukte ri
  let row = spanned("div", "actions")
  for (action, caption) in [(Action.Wider, Caption.Wider), (Action.Narrower, Caption.Narrower),
      (Action.Earlier, Caption.Earlier), (Action.Later, Caption.Later)]:
    if action == Action.Narrower and key.is_word: continue
    if action == Action.Earlier and view.sibling(key, -1).isNone: continue
    if action == Action.Later and view.sibling(key, 1).isNone: continue
    let button = spanned("button", "")
    button.attribute("type", "button")
    button.attribute("data-action", cstring($action))
    button.attribute("aria-keyshortcuts", cstring(ariaKeys(action)))
    button.append spanned("span", "", said(caption)).voiced
    button.append keyed(action.shownKey)
    capture action:
      button.listened("click", Work.Controls, proc(event: JsObject) =
        discard event.stopPropagation()
        acted(action))
    row.append button
  sheet.append row


proc closing(): JsObject =
  ## le batke poi ganlo le ctuca gi'e punji le cuxna ne'i le stuzi be lo nu ciska
  result = spanned("button", "close")
  result.append keyed(Action.Close.shownKey)
  result.append texted("×")
  result.attribute("type", "button")
  result.attribute("data-action", cstring($Action.Close))
  result.attribute("aria-label", said(Caption.Close))
  result.attribute("aria-keyshortcuts", cstring(ariaKeys(Action.Close)))
  result.attribute("title", Action.Close.shownKey)
  result.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    acted(Action.Close))
  discard result.voiced


proc noted(view: View, card: JsObject, index: int) =
  ## jmina lo selci'a poi cusku lo nu pa cmavo be `FA` cu punji pa sumti pa stuzi be le brivla
  ##     po'u le valsi `index` to `CLL 9.3` toi
  template model: untyped = view.model
  var lines: seq[string]
  for k in view.lookups.lut_places_by_head[index]:
    template found: untyped = model.places[k]
    if found.basis != ord(places.Basis.Tag) or found.first == 0: continue
    let tag = model.words[found.first - 1]
    if $tag.gloss != "FA": continue
    let line = tagged(LANGUAGE_SHOWN, $tag.text,
        $model.text.slice(model.words[found.first].s, model.words[found.last].e), found.position,
        model.selbri(view.lookups, found), found.placeName)
    if line notin lines: lines.add line
  if lines.len == 0: return
  let note = spanned("div", "note")
  for line in lines: note.append spanned("p", "", cstring(line)).voiced
  card.append note


proc entried(card: JsObject, definition: cstring) =
  ## jmina le smuni pe le liste poi se mipri ca lo nu le prenu cu na cpedu ke'a
  if definition.lengthUnits == 0: return
  let
    entry = spanned("details", "entry")
    credit = spanned("p", "credit", "From the word lists of the Logical Language Group, Inc. " &
        "The lists are preliminary.")
  entry.append spanned("summary", "", said(Caption.Entry)).voiced
  entry.append spanned("p", "", definition)
  credit.attribute("lang", "en")
  entry.append credit
  card.append entry


func problems*(model: Model): seq[int] =
  ## ro valsi poi srera ta'i le porsi
  ##   .i le valsi poi le gerna cu sisti bu'u ke'a cu srera va'o lo nu le jufra cu mulno
  ##   .i pa valsi poi to'e curmi cu srera va'o lo nu `isProblem` jetnu
  for i, word in model.words:
    if model.isStop(model.stopNear(word.s), word.s) or
        (word.refusal >= 0 and Refusal(word.refusal).isProblem): result.add i


proc removed(view: View, index: int)
proc shownInStructure()


proc faulted(view: View, index: int): JsObject =
  ## le karda be pa srera to le cimoi pixra pe `D1 c` toi
  ##   .i le karda cu cusku le srera ta'i lo sampu valsi .e le se denpa be le gerna
  ##   .i ji'a le karda cu ponse le batke poi vimcu le valsi ku'o .e le batke poi jarco le tricu
  template model: untyped = view.model
  template stop: untyped = model.stops[model.stopNear(word.s)]
    ## le stuzi poi le gerna cu sisti bu'u le valsi va'o lo nu le valsi na to'e curmi
  let
    word = model.words[index]
    is_refused = word.refusal >= 0
    is_deep = not is_refused and stop.is_deep
    spoken = $word.text
    title = spanned("span", "title",
        cstring(problemTitle(LANGUAGE_SHOWN, spoken, is_refused, is_deep))).voiced
    handle = spanned("span", "handle")
    top = spanned("div", "top")
    row = spanned("div", "actions")
    remove = spanned("button", "danger")
    structure = spanned("button", "")
  result = spanned("section", "card problem")
  title.attribute("data-chosen", cstring("w" & $index))
  handle.attribute("aria-hidden", "true")
  result.append handle
  top.append title
  top.append closing()
  result.append top
  if is_refused:
    result.append spanned("p", "meaning",
        cstring(REASONS_WORD[Refusal(word.refusal)][LANGUAGE_SHOWN])).voiced
  else:
    let
      found = word.spoken.toMeaning
      meaning = spanned("p", "meaning")
      waited = spanned("div", "waited")
    meaning.append spanned("b", "", word.text).lojbanic
    meaning.append texted(" · ")
    meaning.append(if found.isSome and found.get.gloss.lengthUnits > 0:
        spanned("span", "", found.get.gloss)
      else: spanned("span", "", said(Caption.None)).voiced)
    result.append meaning
    if is_deep:
      waited.append spanned("p", "",
          cstring(REASONS_UNIT[RefusalText.Depth][LANGUAGE_SHOWN])).voiced
    else:
      waited.append spanned("span", "heading", said(Caption.Waited)).voiced
      waited.append spanned("p", "", cstring(waitedLine(LANGUAGE_SHOWN, stop.wanted.mapIt($it),
          stop.expected.mapIt($it)))).voiced
    result.append waited
  # pa valsi poi se cuxna ne'i le selci'a cu se vimcu ta'i le batke po'u `Delete` ji'a
  #   .i le batke cu se jarco va'o lo nu ri jetnu po'o to `#1561` toi
  let chosen = selectionOffsets()
  remove.append spanned("span", "",
      cstring(removeLabel(LANGUAGE_SHOWN, spoken, is_refused))).voiced
  if chosen.isSome and chosen.get[0] == word.s and chosen.get[1] == word.e:
    remove.append keyed("Del")
  structure.append spanned("span", "", said(Caption.ShowStructure)).voiced
  structure.append keyed(Action.Structure.shownKey)
  structure.attribute("data-action", cstring($Action.Structure))
  structure.attribute("aria-keyshortcuts", cstring(ariaKeys(Action.Structure)))
  for button in [remove, structure]:
    button.attribute("type", "button")
    row.append button
  remove.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    view.removed(index))
  structure.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    shownInStructure())
  result.append row
  let raw = spanned("p", "raw", cstring(
    if is_refused:
      "srera · " & spoken & " · " & Refusal(word.refusal).spelling &
          (if word.detail.lengthUnits > 0: " · " & $word.detail else: "")
    else: rawLine(some(spoken), stop.wanted.mapIt($it), $stop.rule, is_deep)))
  raw.attribute("lang", "jbo")
  result.append raw


proc carded(view: View, key: Option[Key]) =
  ## ctuca le se cuxna ne'i pa karda poi zvati le pritu be le se ciska to `D1 c` pe `#1186` toi
  ##   .i le karda cu jarco le se cuxna .e le klesi .e le glico valsi .e ro stuzi
  ##   .i ji'a le karda cu jarco ro linji poi vasru le se cuxna .e le batke pe lo barda pagbu
  ##   .i le smuni pe le liste cu se mipri ca lo nu le prenu cu na cpedu ke'a
  let host = byId("lesson")
  if host.isNull: return
  # le karda poi cusku lo du'u no da cu se cuxna cu stali ze'a lo nu no da cu se cuxna
  if not host.changedTo(if key.isNone: cstring("start " & $LANGUAGE_SHOWN) else: cstring("")) and
      key.isNone: return
  for node in DOCUMENT_PAGE.queryAll(".page"):
    node.toggled("carded", key.isSome)
    if key.isSome: node.toggled("met", true)
  if key.isNone:
    let
      start = spanned("p", "start")
      hint = spanned("span", "hint")
    start.append spanned("span", "", said(Caption.Start)).voiced
    hint.append texted(" ")
    hint.append keyed(Action.Wider.shownKey)
    hint.append texted(" ")
    hint.append spanned("span", "", said(Caption.StartKey)).voiced
    hint.append texted(".")
    start.append hint
    host.replaced start
    return
  if key.get.is_word and key.get.index in view.model.problems:
    host.replaced view.faulted(key.get.index)
    return
  template model: untyped = view.model
  let
    chosen = key.get
    card = spanned("section", "card")
    handle = spanned("span", "handle")
    top = spanned("div", "top")
    titles = spanned("div", "titles")
  var above: seq[int]
  if chosen.is_word:
    above = view.lookups.chains[chosen.index]
  else:
    var parent = model.bars[chosen.index].parent
    while parent >= 0:
      above.add parent
      parent = model.bars[parent].parent
  above.sort(proc(a, b: int): int = cmp(model.bars[a].height, model.bars[b].height))
  handle.attribute("aria-hidden", "true")
  card.append handle
  top.append titles
  top.append closing()
  card.append top
  if chosen.is_word:
    let
      word = model.words[chosen.index]
      group = Group(word.group)
      found = word.spoken.toMeaning
      is_signed = word.sign_s >= 0
      title = spanned("span", cstring("title w " & $CLASS_GROUP[group]),
          if is_signed: model.text.slice(word.sign_s, word.sign_e) else: word.text)
    # le valsi poi le prenu cu kalri le karda be ke'a cu ganlo le glico valsi va'o `IS_ONLY_NEW`
    #   .i le namcu `revision` cu zenba ki'u lo nu le dacti poi pu se zbasu cu na ponse le klesi
    #       `seen` to `unitsLoaded` toi
    OPENED.incl $word.spoken
    inc view.revision
    for u in 0..<view.units.len:
      if not view.is_loaded[u]: continue
      for k in view.units[u].first .. view.units[u].last:
        if model.words[k].spoken != word.spoken: continue
        let node = view.elements[u].query(cstring("[data-w=\"" & $k & "\"]"))
        if not node.isNull: node.toggled("seen", true)
    title.attribute("data-chosen", cstring("w" & $chosen.index))
    titles.append title.lojbanic
    titles.append spanned("span", "kind",
        cstring(KINDS[group][LANGUAGE_SHOWN] & " · " & wordClass($word.gloss))).voiced
    if is_signed:
      # ro valsi poi le sinxa cu sinxa ke'a cu ponse pa smuni to `D3 a` pe `#1101` toi
      for k in 0..<model.words.len:
        template other: untyped = model.words[k]
        if other.sign_s != word.sign_s or other.sign_e != word.sign_e: continue
        let meaning = other.spoken.toMeaning
        card.append spanned("p", cstring(if meaning.isSome: "key meaning" else: "key meaning none"),
            if meaning.isSome: other.spoken & cstring(" · ") & meaning.get.gloss
            else: other.spoken & cstring(" · " & LESSON_NONE))
    elif found.isSome and found.get.gloss.lengthUnits > 0:
      card.append spanned("p", "key meaning", found.get.gloss)
    else: card.append spanned("p", "key meaning none", said(Caption.None)).voiced
    let shown_parts = word.partsShown
    if shown_parts.len > 0:
      # ro lujvo cu jarco pa linji ro pagbu .e le glico valsi be ri to `#1415D2 b` toi
      let parts = spanned("div", "parts")
      parts.append spanned("span", "heading", said(Caption.Parts)).voiced
      for (part, gloss) in shown_parts:
        let row = spanned("p", "part")
        if part.lengthUnits > 0:
          let group = ($part).readWord.toGroup
          row.append spanned("b", cstring("w ") & CLASS_GROUP[group], part).lojbanic
        if part.lengthUnits > 0 and gloss.lengthUnits > 0: row.append texted(" · ")
        if gloss.lengthUnits > 0:
          let english = spanned("span", "en", gloss)
          english.attribute("lang", "en")
          row.append english
        parts.append row
      card.append parts
    view.tabled(card, chosen.index)
    view.noted(card, chosen.index)
    card.append view.pathed(above)
    view.acting(card, chosen)
    if found.isSome: card.entried(found.get.definition)
  else:
    let
      seen = model.bars[chosen.index]
      category = Category(seen.category)
      (english, text) = view.taughtKind(chosen.index)
      words = model.text.slice(model.words[seen.first].s, model.words[seen.last].e)
      title = spanned("q", "title words", words)
      kind = spanned("span", "kind")
      list = created("ol")
    title.attribute("data-chosen", cstring("b" & $chosen.index))
    title.styled("color", HUE_CATEGORY[category])
    title.toggled("long", seen.last - seen.first >= 4)
    titles.append title.lojbanic
    kind.append spanned("span", "", cstring(LESSON_KIND[category].lojban)).lojbanic
    kind.append texted(" · ")
    kind.append spanned("span", "", english)
    titles.append kind
    card.append spanned("p", "meaning", text)
    let fills = spanned("div", "note")
    view.located(fills, chosen.index)
    if fills.childElementCount.to(int) > 0: card.append fills
    let parts = view.parted(chosen.index)
    if parts.len > 0:
      card.append spanned("span", "heading", said(Caption.Parts)).voiced
      for part in parts:
        list.append(if part.is_word: view.worded(part.index) else: view.listed(part.index))
      card.append list
    card.append view.pathed(above)
    view.acting(card, chosen)
  host.replaced card


func reach(view: View, key: Option[Key]): (seq[int], int, int) =
  ## ro linji poi le cuxna cu vasru ke'a ku'o .e le pamoi valsi .e le romoi valsi
  ##   .i pa valsi cu vasru ro linji poi vasru le valsi
  ##   .i pa linji cu vasru vo'a .e ro linji poi vo'a vasru ke'a
  if key.isNone: return (@[], 1, 0)
  let chosen = key.get
  if chosen.is_word: return (view.lookups.chains[chosen.index], chosen.index, chosen.index)
  var
    bars = @[chosen.index]
    k = 0
  while k < bars.len:
    for kid in view.lookups.kids[bars[k]]: bars.add kid
    inc k
  (bars, view.model.bars[chosen.index].first, view.model.bars[chosen.index].last)


func rowsWanted(view: View, u: int): seq[bool] =
  ## ro ni gapru poi pa cmene pe le pagbu `u` cu zvati ke'a
  ##   .i pa linji poi se cmene cu ponse pa cmene ne'i pa pagbu be vo'a
  ##   .i se ki'u bo pa ni gapru cu kalri ne'i pa pagbu va'o lo nu pa linji pe ke'a cu se cmene
  ##   .i pa ni gapru cu kalri ne'i pa pagbu po'o gi'e na kalri ne'i ro pagbu
  ##   .i se ki'u bo pa nu cmene pa pagbu cu cenba le ni clani be no drata pagbu to `#1277` toi
  result = newSeq[bool](view.model.rows)
  for i in view.units[u].first .. view.units[u].last:
    for bar in view.lookups.chains[i]:
      if not view.is_named[bar]: continue
      let height = view.model.bars[bar].height
      if result.len <= height: result.setLen(height + 1)
      result[height] = true


proc namesRebuilt(view: View) =
  ## zbasu `is_always` .e `is_named` .e `bars_reached` ta'i `always` .e `key_named`
  ##   .i pa nu cenba le se ciska cu pilno ti ki'u lo nu ri muvdu ja vimcu lo linji
  ##   .i ti tcidu ro linji gi'e fasnu pa roi ro nu cenba po'o
  view.is_always = newSeq[bool](view.model.bars.len)
  for bar in view.always: view.is_always[bar] = true
  view.is_named = view.is_always
  view.bars_reached = view.reach(view.key_named)[0]
  for bar in view.bars_reached: view.is_named[bar] = true


proc rowsBuilt(view: View, u: int, element: JsObject) =
  ## kalri ro ni gapru pe le pagbu `u` poi pa cmene pe vo'a cu zvati ke'a pu lo nu jarco `element`
  ##   .i se ki'u bo pa pagbu poi cnino cu cenba no ni clani ba lo nu jarco
  let wanted = view.rowsWanted(u)
  for row, is_open in wanted:
    if is_open: element.styled(cstring("--h" & $row), cstring($ROW_OPEN & "px"))
  view.rows_open[u] = wanted


proc structured()


proc unitAt(view: View, word: int): int =
  ## le pagbu poi vasru le valsi `word`
  var (a, b) = (0, view.units.high)
  while a < b:
    let middle = (a + b + 1) div 2
    if view.units[middle].first <= word: a = middle else: b = middle - 1
  a


func unitsReached(view: View, key: Option[Key]): Slice[int] =
  ## ro pagbu poi vasru su'o pagbu be ro linji poi le cuxna cu vasru ke'a
  ##   .i le liste cu kunti va'o lo nu no da cu se cuxna
  if key.isNone or view.units.len == 0: return 0 .. -1
  var (bars, first, last) = view.reach(key)
  for bar in bars:
    first = min(first, view.model.bars[bar].first)
    last = max(last, view.model.bars[bar].last)
  view.unitAt(first) .. view.unitAt(last)


proc markedIn(view: View, key: Option[Key], node: JsObject) =
  ## carmi ro linji .e ro valsi pe `node` poi le cuxna cu vasru ke'a
  ##   .i le papri cu tcidu ro pagbu be `node` pa roi
  ##   .i ki'u bo pa barda cuxna cu na rinka lo nu sisku ro linji
  ##   .i pa nu samcu'a cu ruble gasnu ro drata linji pe le mintu pagbu ta'i `.chosen`
  ##   .i ku'i ro valsi .e ro drata pagbu cu stali lo ka skari to `#1561` toi
  ##   .i pa nu le pevycpu cu klama pa valsi cu carmi po'o
  let (bars, first, last) = view.reach(key)
  if bars.len == 0 and first > last: return
  proc noted(piece: JsObject, class_name: cstring) =
    ## jmina pa klesi pa dacti gi'e morji le dacti mu'i lo nu `marked` cu vimcu le klesi
    piece.toggled(class_name, true)
    view.nodes_marked.add piece
  var is_marked = newSeq[bool](view.model.bars.len)
  for bar in bars: is_marked[bar] = true
  var found_bar = false
  for piece in node.queryAll("[data-b]"):
    if is_marked[piece.attributeInt("data-b")]:
      piece.noted("hl")
      found_bar = true
  for piece in node.queryAll("[data-w]"):
    let word = piece.attributeInt("data-w")
    if word >= first and word <= last: piece.noted("hl")
  # pa srera poi se cuxna cu ruble gasnu no linji ki'u lo nu le karda cu cusku le jufra be ri
  if found_bar and key == view.clicked and not (key.get.is_word and
      key.get.index in view.model.problems): node.noted("chosen")


proc marked(view: View, key: Option[Key]) =
  ## carmi ro linji .e ro valsi poi le cuxna cu vasru ke'a gi'e vimcu lo pu nu carmi
  ##   .i le temci cu zenba ta'i le klani be ro pagbu pe `unitsReached` po'o to `#1489` toi
  for node in view.nodes_marked:
    node.toggled("hl", false)
    node.toggled("chosen", false)
  view.nodes_marked.setLen 0
  for u in view.unitsReached(key):
    if view.is_loaded[u]: view.markedIn(key, view.elements[u])


proc highlighted(view: View, key: Option[Key]) =
  ## carmi ro linji .e ro valsi poi le cuxna cu vasru ke'a gi'e cusku le karda .e le tricu
  view.marked(key)
  view.carded(key)
  structured()


var LUT_WIDTH_BY_LETTER = initWidths()
  ## le ni ganra be ro lerfu pe lo cmene to `px` .e `#1457D4 a` toi
  ##   .i ri na stali ki'u lo nu le papri cu jmina lo cnino lerfu
  ##   .i le papri cu mapti ro lerfu pa roi po'o
  ##   .i ri kunti ca lo nu le papri cu cpacu pa cnino tadji be lo lerfu to `loadingdone` toi


proc widthsMeasured(texts: openArray[cstring]) =
  ## mapti le ni ganra be ro lerfu pe `texts` poi na zvati `LUT_WIDTH_BY_LETTER` to `#1457D4 a` toi
  ##   .i le papri cu ganra pa roi po'o ki'u lo nu ro lerfu cu se tcidu ba lo nu ciska ro ri
  ##   .i le pamoi nu mapti cu mapti ro lerfu pe `ASCII` .e `MARK_MORE` ji'a
  ##   .i ro lerfu cu se ciska ne'i pa dacti ta'i `::before` to `lettered` toi
  ##   .i se ki'u bo le ni ganra be pa cmene cu sumji le ni ganra be ro lerfu be ri
  var missing: seq[cstring]
  proc wanted(letter: cstring) =
    ## jmina `letter` le liste pe `missing` va'o lo nu ri na se mapti
    if LUT_WIDTH_BY_LETTER.widthKept(letter).isUndefined and letter notin missing:
      missing.add letter
  if LUT_WIDTH_BY_LETTER.widthKept(cstring(MARK_MORE)).isUndefined:
    for code in 32..126: wanted(cstring($chr(code)))
    wanted(cstring(MARK_MORE))
  for text in texts:
    for at in 0..<text.lengthUnits: wanted(text.slice(at, at + 1))
  if missing.len == 0: return

  # pa dacti poi na se viska cu vasru ro lerfu gi'e ponse le klesi pe pa cmene
  let (cell, piece, name) = (spanned("div", "cell"), created("i"), created("b"))
  cell.styled("position", "absolute")
  cell.styled("visibility", "hidden")
  var letters: seq[JsObject]
  for letter in missing:
    letters.add created("span")
    letters[^1].attribute("data-c", letter)
    name.append letters[^1]
  piece.append name
  cell.append piece
  DOCUMENT_PAGE.body.append cell
  for k, letter in letters:
    LUT_WIDTH_BY_LETTER.widthSet(missing[k], letter.rect.width.to(float))
  cell.removed


proc lettersWide(): float =
  ## le sumji be le ni ganra be ro cmalu lerfu .a li 0 va'o lo nu ri na se mapti
  ##   .i pa sumji poi cenba cu cusku lo nu le tadji be lo lerfu cu cenba
  for letter in 'a'..'z':
    let width = LUT_WIDTH_BY_LETTER.widthKept(cstring($letter))
    if width.isUndefined: return 0.0
    result += width.to(float)


proc lettersFitted(text: cstring, left, limit: float): (seq[cstring], seq[float], bool) =
  ## ro lerfu poi pa cmene pe `text` cu jarco ke'a .e le pritu stuzi be ro ri to `#1457D4 a` toi
  ##   .i le cmene cu cfari bu'u `left` gi'e katna bu'u `limit` to `#1186` toi
  ##   .i pa cmene poi zmadu cu fanmo fi `MARK_MORE` gi'e vasru no kunti lerfu pu ri
  ##   .i le romoi se spuda cu jetnu va'o lo nu le cmene cu se katna
  ##   .i ro ni ganra cu zvati `LUT_WIDTH_BY_LETTER` to `widthsMeasured` toi
  ##   .i se ki'u bo le papri cu ganra no da
  var
    (letters, rights) = (newSeq[cstring](), newSeq[float]())
    right = left
  for at in 0..<text.lengthUnits:
    letters.add text.slice(at, at + 1)
    right += LUT_WIDTH_BY_LETTER.widthKept(letters[^1]).to(float)
    rights.add right
  if right <= limit + 0.5: return (letters, rights, false)
  let width = LUT_WIDTH_BY_LETTER.widthKept(cstring(MARK_MORE)).to(float)
  var keep = letters.len
  while keep > 0 and (rights[keep - 1] + width > limit or letters[keep - 1] == " "): dec keep
  letters.setLen keep
  rights.setLen keep
  letters.add cstring(MARK_MORE)
  rights.add (if keep > 0: rights[keep - 1] else: left) + width
  (letters, rights, true)


proc lettered(name: JsObject, letters: seq[cstring]) =
  ## ciska ro lerfu pe `letters` ne'i le cmene `name` to `#1186` toi
  ##   .i ro lerfu cu zvati pa dacti po'o to `#1561` toi
  ##   .i ki'u bo pa dacti be ro lerfu cu zmadu ro drata dacti be le papri lo ka klani
  ##   .i pa cmene poi na cenba cu ciska no da
  ##   .i le papri cu tcidu no stuzi to `#1457D4 a` toi
  let
    text = cstring(letters.join(""))
    written = name.firstChild
  if written.isNull:
    let run = created("span")
    run.attribute("data-c", text)
    name.append run
  elif written.attributeOf("data-c") != text: written.attribute("data-c", text)


proc shown(label: Label): string =
  ## ro lerfu poi le cmene `label` cu jarco ke'a to `lettered` toi
  for letter in label.el.queryAll("span[data-c]"): result.add $letter.attributeOf("data-c")


proc formsRest(view: View, bridi: int): seq[string] =
  ## ro cmene poi le bridi `bridi` cu troci ke'a ca lo nu no da cu se cuxna to `#1256` toi
  ##   .i pa culno stuzi cu ponse le namcu .e le cmene va'o lo nu no linji be pa sumti cu jarco
  ##       le mulno cmene be ri
  ##   .i ki'u bo le linji be le sumti cu katna le cmene
  ##   .ija no linji cu jarco ri
  ##   .i le remoi cmene cu vimcu le cmene be ro culno stuzi
  ##   .i no cmene cu du le cmene po'u `Spelling.compact`
  ##   .i ro linji be lo sumti cu pamoi se cmene ki'u lo nu `named` cu cmene ro ni gapru ta'i le
  ##       porsi
  ##   .i no batke cu mipri le cmene be lo sumti po'o
  ##   .i va'o lo nu pa batke ba go'i kei ri sarcu lo nu le cmene be ri na jmive
  let spelling = view.texts.spellings[bridi].get
  var kept = spelling.filled
  for (position, bar, name) in spelling.names:
    let label = if bar.isSome: view.lut_label_by_bar.labelKept(bar.get) else: nil
    if name.len == 0 or (not label.isNil and label.shown.find(name) >= 0):
      kept.keepItIf(it != position)
  for places in [kept, newSeq[int]()]:
    let form = kinded(spelling.kind, glossed(spelling.gloss, placesSpelled(LANGUAGE_SHOWN,
        spelling.spoken, spelling.conversions, spelling.count, spelling.filled, places,
        spelling.letters)))
    if form notin result and form != spelling.compact: result.add form


proc namedUnits(view: View, key: Option[Key], is_unit_asked: seq[bool], edge: float) =
  ## cmene ro linji pe ro pagbu pe `is_unit_asked` poi le cuxna cu vasru ke'a gi'e vimcu ro drata
  ##     cmene pe ri
  ##   .i `edge` cu du le pritu be le tanxe poi le papri cu tcidu ke'a pu lo nu ciska to `#1489` toi
  ##   .i ki'u bo le nu tcidu cu rinka no nu ganra
  ##   .i pa pagbu poi pa cmene cu klama ja cliva ke'a cu se cmene ji'a
  ##   .i ro drata cmene cu stali
  ##   .i ro da cu mulno ca le nu jitro
  ##   .i no da cu muvdu ba ri to `#1561` toi
  ##   .i ki'u bo pa nu cuxna cu nitcu lo nu le se spuda cu se viska ca pa pixra
  ##   .i ro linji pe `always` cu se cmene ji'a
  ##   .i pa linji cu ponse pa cmene po'o bu'u le linji poi le pagbu be ke'a cu traji lo ka clani
  ##   .i ro drata pagbu be le linji cu ponse no cmene
  ##   .i ro fanmo poi le se ciska cu katna ke'a cu ponse lo sferi pe `built` to `#1395` toi
  ##   .i pa cmene poi le fanmo be le se ciska .a le sferi cu fendi ke'a cu se katna to `#1186` toi
  ##   .i pa cmene poi jarco `MARK_MORE` po'o cu ka'e gapru le sferi pe pa cmalu pagbu
  ##   .i pa cmene poi lo bavla'i cmene cu fendi ke'a cu mulno gi'e muvdu le bavla'i fi lo pritu
  ##   .i ku'i le cmene be ro linji poi se cuxna gi'a vasru le valsi poi se cuxna cu mulno
  view.built
  let whole = if key.isNone: @[] elif key.get.is_word: view.lookups.chains[key.get.index]
    else: @[key.get.index]

  # ro linji poi le cuxna cu vasru ke'a cu se cmene ji'a to `is_named` toi
  #   .i le papri cu cenba ro linji poi le pu cuxna .a le ca cuxna cu vasru ke'a po'o
  #   .i ki'u bo pa nu pixra pa pagbu cu tcidu no liste be ro linji to `#1489` toi
  for bar in view.bars_reached: view.is_named[bar] = view.is_always[bar]
  view.key_named = key
  view.bars_reached = view.reach(key)[0]
  for bar in view.bars_reached: view.is_named[bar] = true

  # pa linji poi pagbu su'o re linji be le se ciska cu ponse pa cmene po'o to `#1186` toi
  #   .i le cmene cu zvati le linji poi le pagbu be le linji cu traji lo ka clani bu'u ke'a
  #   .i ki'u bo lo cmene na se cpana lo cmalu pagbu poi zvati lo fanmo be lo linji
  #   .i ro linji poi ponse pa pagbu ne'i `fills` cu ponse pa stuna'u ne'i `placed` po'o
  #   .i ki'u bo le temci cu zenba ta'i le klani be `fills` po'o to `#1489` toi
  if view.lut_slot_by_bar.len != view.model.bars.len:
    view.lut_slot_by_bar = newSeqWith(view.model.bars.len, -1)
    view.lut_unit_by_bar = newSeqWith(view.model.bars.len, -1)
    view.lut_line_by_bar = newSeqWith(view.model.bars.len, -1)
    view.bars_placed.setLen 0
  var placed: seq[(int, int, int, float)]  # `bar` .e `unit` .e `line` .e `width` pe pa `Fill`
  for fill in view.fills:
    let slot = view.lut_slot_by_bar[fill.bar]
    if slot < 0:
      view.lut_slot_by_bar[fill.bar] = placed.len
      placed.add (fill.bar, fill.unit, fill.line, fill.width)
    elif fill.width > placed[slot][3] + 0.5:
      placed[slot] = (fill.bar, fill.unit, fill.line, fill.width)

  # pa pagbu poi pa cmene cu klama ja cliva ke'a cu se cmene ji'a
  #   .i pa cmene be pa linji poi ponse no pagbu cu cliva le pagbu poi ri pu zvati ke'a
  var is_unit_wanted = is_unit_asked
  for (bar, unit_now, line_now, _) in placed:
    let unit_was = view.lut_unit_by_bar[bar]
    if not view.is_named[bar] or (unit_was == unit_now and view.lut_line_by_bar[bar] == line_now):
      continue
    if unit_was >= 0 and unit_was < is_unit_wanted.len: is_unit_wanted[unit_was] = true
    is_unit_wanted[unit_now] = true
  for bar in view.bars_placed:
    let unit_was = view.lut_unit_by_bar[bar]
    if view.lut_slot_by_bar[bar] < 0 and view.is_named[bar] and unit_was >= 0 and
        unit_was < is_unit_wanted.len: is_unit_wanted[unit_was] = true
    (view.lut_unit_by_bar[bar], view.lut_line_by_bar[bar]) = (-1, -1)
  view.bars_placed.setLen 0
  for (bar, unit_now, line_now, _) in placed:
    (view.lut_unit_by_bar[bar], view.lut_line_by_bar[bar]) = (unit_now, line_now)
    view.lut_slot_by_bar[bar] = -1
    view.bars_placed.add bar

  # ro pagbu be lo linji .e ro cmene cu se sinxa ne'i pa liste poi le stuzi cu facki ke'a
  #   .i ro liste cu vasru ro da pe ro pagbu poi se cmene po'o to `#1489` toi
  #   .i ku'i `lut_label_by_bar` cu vasru ro cmene to `formsRest` toi
  var
    groups: seq[seq[Fill]]  ## ro pagbu be lo linji poi zvati pa pagbu be lo ni gapru .e pa linji
    lut_group_by_place = initPlaces()
  for fill in view.fills:
    if not is_unit_wanted[fill.unit]: continue
    let found = lut_group_by_place.placeKept(fill.unit, fill.line, fill.row)
    if found >= 0:
      groups[found].add fill
      continue
    lut_group_by_place.placeSet(fill.unit, fill.line, fill.row, groups.len)
    groups.add @[fill]
  view.lut_label_by_bar = initPlaces()
  for label in view.labels:
    if is_unit_wanted[label.unit]: label.is_alive = false
    else: view.lut_label_by_bar.labelSet(label.bar, label)

  # le papri cu mapti le ni ganra be ro lerfu pe ro cmene pu lo nu ciska to `#1457D4 a` toi
  #   .i ki'u bo pa nu cmene cu ganra no da
  var texts: seq[cstring]
  for list in groups:
    for fill in list:
      texts.add view.texts.nameRest(fill.bar, Category(view.model.bars[fill.bar].category))
      if view.texts.chosen[fill.bar].lengthUnits > 0: texts.add view.texts.chosen[fill.bar]
  widthsMeasured(texts)

  # ro ni gapru cu se cmene ta'i le porsi be le ni gapru
  #   .i se ki'u bo ro sumti cu se cmene pu le bridi poi vasru ke'a to `formsRest` toi
  var order = toSeq(0..<groups.len)
  order.sort(proc(a, b: int): int = cmp(groups[a][0].row, groups[b][0].row))
  for g in order:
    template list: untyped = groups[g]
    for a in 0 ..< list.len:
      for b in a + 1 ..< list.len:
        if list[b].left < list[a].left: swap(list[a], list[b])
    # lo cmene cu zvati lo pritu be lo cmene poi lidne ke'a
    #   .i le ni jbini be pa cmene .e le cmene poi lidne ke'a ne'i pa porsi cu du `LABELS_APART`
    var runs: seq[(float, float)]
    # pa linji cu ponse pa cmene po'o bu'u le linji poi le pagbu be ke'a cu traji lo ka clani
    #   .i ro drata pagbu cu ponse no cmene gi'e ponse lo sferi pe `built` to `#1395` toi
    #   .i pa cmene cu se katna pu le fanmo be le se ciska .a le sferi pe pa fanmo poi se katna
    #       to `#1186` toi
    #   .i pa cmene cu cfari ba le sferi pe le cfari
    let marked = list.filterIt(view.is_named[it.bar] and
        it.unit == view.lut_unit_by_bar[it.bar] and it.line == view.lut_line_by_bar[it.bar])
    for at, fill in marked:
      let
        origin = fill.left + fill.lead
        is_new = runs.len == 0 or runs[^1][1] - GAP + LABELS_APART <= origin
      if is_new: runs.add (fill.left, fill.left)
      let start = if is_new: origin else: max(origin, runs[^1][1] - GAP + LABELS_APART)
      var label = fill.host.labelOf
      if label.isNil:
        let name = spanned("b", "auto hov")
        fill.host.append name
        label = Label(el: name, host: fill.host, left: NaN, bar: fill.bar, unit: fill.unit)
        fill.host.labelSet(label)
        view.labels.add label
      label.is_alive = true
      view.lut_label_by_bar.labelSet(fill.bar, label)
      if label.left != start - fill.left:
        label.left = start - fill.left
        label.el.styled("left", cstring($label.left & "px"))
      let
        is_whole = fill.bar in whole
        text =
          if is_whole and view.texts.chosen[fill.bar].lengthUnits > 0: view.texts.chosen[fill.bar]
          else: view.texts.nameRest(fill.bar, Category(view.model.bars[fill.bar].category))
        limit = if is_whole: Inf elif fill.tail > 0: fill.left + fill.width - fill.tail else: edge
      # pa bridi cu jarco le pamoi cmene be `formsRest` poi mapti le linji be vo'a to `#1256` toi
      #   .i pa cmene cu mapti va'o lo nu ri fanmo pu le fanmo be le linji .e le se ciska
      #   .i ji'a ri jbini le bavla'i cmene lo ni zmadu `LABELS_APART`
      #   .i va'o lo nu no da mapti kei le bridi cu jarco `data-n`
      #   .i `data-x` pe ro pagbu be le linji cu liste le cmene mu'i le cipra
      #   .i le papri cu ciska ri va'o lo nu pa samtci cu jitro le papri po'o to `VII.4` toi
      #   .i ca ro nu le papri cu pilno `named` kei ro bridi cu troci su'e ci cmene
      #   .i le papri cu kancu le ni ganra be ro cmene gi'e ciska le cmene poi mapti po'o
      #       to `#1457D4 a` toi
      #   .i le cmene be pa linji pe `whole` cu mulno gi'e ka'e gapru le sferi to `#1395D1 a` toi
      var
        found_fitted = false
        fitted: (seq[cstring], seq[float], bool)
      if not is_whole and view.texts.spellings[fill.bar].isSome:
        let
          next = if at + 1 < marked.len: marked[at + 1].left else: Inf
          forms = view.formsRest(fill.bar)
        if IS_DRIVEN:
          let list = cstring(forms.join("\n"))
          for other in view.fills:
            if other.bar != fill.bar: continue
            for piece in other.parts:
              if piece.attributeOf("data-x") != list: piece.attribute("data-x", list)
        widthsMeasured(forms.mapIt(cstring(it)))
        for form in forms:
          fitted = lettersFitted(cstring(form), start, Inf)
          let right = if fitted[1].len > 0: fitted[1][^1] else: start
          if right <= min(edge, fill.left + fill.width - fill.tail) + 0.5 and
              right + LABELS_APART <= next + 0.5:
            found_fitted = true
            break
      if not found_fitted:
        widthsMeasured([text])
        fitted = lettersFitted(text, start, limit)
      label.el.lettered(fitted[0])
      runs[^1][1] = (if fitted[1].len > 0: fitted[1][^1] else: start) + GAP
    # le skari be pa pagbu cu cfari ba le cmene poi cpana ri
    for fill in list:
      var cut = fill.lead
      for run in runs:
        if fill.left >= run[0] - 0.5 and fill.left < run[1]:
          cut = max(fill.lead, min(fill.width - fill.tail, run[1] - fill.left))
      if cut == fill.cut: continue
      fill.cut = cut
      fill.el.styled("left", cstring($cut & "px"))

  # ro ni gapru poi pa cmene cu zvati ke'a cu kalri
  #   .i ro pagbu cu ponse le ni gapru pe vo'a po'o to `rowsWanted` toi
  #   .i pa pagbu poi na se cmene cu stali le ni gapru be vo'a
  #   .i ki'u bo `is_named` cu cenba ne'i lo se cmene pagbu po'o to `labeled` .e `#1489` toi
  for u in 0..<view.units.len:
    if not view.is_loaded[u] or not is_unit_wanted[u]: continue
    let
      wanted = view.rowsWanted(u)
      open = view.rows_open[u].len
    for row in 0 ..< max(wanted.len, open):
      let is_open = row < wanted.len and wanted[row]
      if is_open == (row < open and view.rows_open[u][row]): continue
      if is_open: view.elements[u].styled(cstring("--h" & $row), cstring($ROW_OPEN & "px"))
      else: view.elements[u].unstyled(cstring("--h" & $row))
    view.rows_open[u] = wanted

  # ro cmene poi na se djica cu cliva
  var kept: seq[Label]
  for label in view.labels:
    if label.is_alive: kept.add label else: label.dropped
  view.labels = kept


proc edgeRight(view: View): float = view.box.rect.right.to(float)
  ## le pritu be le tanxe be le selci'a


proc named(view: View, key: Option[Key]) =
  ## cmene ro linji poi le cuxna cu vasru ke'a gi'e vimcu ro drata cmene to `namedUnits` toi
  view.namedUnits(key, newSeqWith(view.units.len, true), view.edgeRight)


proc namedAnew(view: View) =
  ## zbasu ro tanxe gi'e cmene ro linji ba pa mulno pixra .a pa nu cenba le ni ganra
  ##   .i pa linji cu ponse le tanxe be vo'a ji'a va'o lo nu no cmene cu se jarco
  if view.box.parentNode.hasClass("no-bars"): return
  if view.clicked.isSome or view.always.len > 0: view.named(view.clicked)
  else: view.built


proc namedReached(view: View, key: Option[Key]) =
  ## cmene ro linji poi le cuxna cu vasru ke'a gi'e vimcu ro cmene pe le pu cuxna po'o
  ##   .i ro pagbu poi vasru no pagbu be le re cuxna cu stali
  ##   .i se ki'u bo le temci be pa nu samcu'a na zenba ta'i le klani be ro pagbu to `#1489` toi
  var is_unit_asked = newSeq[bool](view.units.len)
  for reached in [view.unitsReached(view.key_named), view.unitsReached(key)]:
    for u in reached: is_unit_asked[u] = true
  view.namedUnits(key, is_unit_asked, view.edgeRight)


proc shownUnits(view: View, units: seq[int]) =
  ## carmi gi'e cmene ro linji pe ro pagbu pe `units` poi ca se pixra
  ##   .i ro pagbu poi pa cmene cu klama ja cliva ke'a cu se cmene ji'a
  let is_named = (view.clicked.isSome or view.always.len > 0) and
      not view.box.parentNode.hasClass("no-bars")

  # le papri cu tcidu le pritu be le tanxe pu lo nu `built` cu ciska to `namedUnits` toi
  #   .i va'o lo nu le papri cu cmene no da kei le papri cu tcidu no stuzi
  let edge = if is_named: view.edgeRight else: 0.0
  view.built
  let key = if view.hovered.isSome: view.hovered else: view.clicked
  for u in units: view.markedIn(key, view.elements[u])
  if not is_named: return
  var is_unit_asked = newSeq[bool](view.units.len)
  for u in units: is_unit_asked[u] = true
  view.namedUnits(view.clicked, is_unit_asked, edge)


func toKey(node: JsObject): Key =
  ## le valsi .a le linji poi `node` sinxa ke'a
  if node.hasAttribute("data-w"): Key(is_word: true, index: node.attributeInt("data-w"))
  else: Key(is_word: false, index: node.attributeInt("data-b"))


proc chosenNode(event: JsObject): JsObject =
  ## le valsi .a le linji poi le nu fasnu cu tarmi ke'a
  event.target.closest("[data-w],[data-b]")


proc isTouch(event: JsObject): bool = event.pointerType.to(cstring) == "touch"
  ## le nu fasnu cu se rinka pa degji
  ##   .i va'o lo nu pa degji cu klama pa valsi kei le papri cu cenba no da
  ##   .i ki'u bo `Chromium` cu rinka le nu samcu'a to `#1186` toi


proc closed(view: View) =
  ## vimcu ro cmene
  if view.clicked.isSome:
    view.clicked = none(Key)
    view.namedReached(none(Key))
    view.highlighted(view.hovered)


var  # lo nu muvdu fi le se cuxna .e lo cnino pixra to `#1561` toi
  IS_REVEALING = false
    ## le papri cu ca'o muvdu fi le se cuxna to `revealed` toi
    ##   .i pa nu danre pa batke .a pa nu muvdu le papri fi le prenu cu sisti ri
  IS_HEIGHT_HELD = false  ## le papri cu jgari le ni gapru be le pu pixra be vo'a


proc heightKept() =
  ## jgari le ni gapru be le papri pu lo nu pa cnino pixra cu basti ro pagbu
  ##   .i ki'u bo le karda cu ganlo gi'e kalri ca le cnino pixra
  ##   .i ji'a pa pagbu poi na se pixra ka'e tordu
  ##   .i se ki'u bo da'i le samtci cu muvdu pa papri poi le fanmo be ke'a cu se viska
  ##   .i `heightFreed` cu fanmo ti ba lo nu ro pagbu poi jibni cu se pixra
  if IS_HEIGHT_HELD: return
  IS_HEIGHT_HELD = true
  let root = DOCUMENT_PAGE.documentElement
  root.styled("min-height", cstring($root.rect.height.to(float) & "px"))


proc heightFreed() =
  ## sisti lo nu jgari le ni gapru be le papri
  if not IS_HEIGHT_HELD: return
  IS_HEIGHT_HELD = false
  DOCUMENT_PAGE.documentElement.styled("min-height", "")


proc revealed(view: View, key: Key, is_still = false) =
  ## muvdu le papri lo nu le valsi pe `key` cu zvati lo gapru be le karda ne'i lo cmalu skami
  ##   .i le karda cu cpana le dizlo be le papri ne'i lo cmalu skami po'o to le mumoi pixra toi
  if not isNarrow(): return
  let
    word = if key.is_word: key.index else: view.model.bars[key.index].first
    node = view.box.querySelector(cstring("[data-w=\"" & $word & "\"]"))
    card = DOCUMENT_PAGE.querySelector("#lesson .card")
  if node.isNull or card.isNull: return
  let shift = scrollAbove(node.rect.top.to(float), node.rect.bottom.to(float),
      card.rect.top.to(float))
  if shift.isNone: return
  IS_REVEALING = true
  scrolledBy(shift.get, is_still or isStill())


proc reset(view: View) =
  ## vimcu ro cmene .e ro tanxe pe lo linji ca lo nu le ni ganra cu cenba
  ##   .i le se cuxna cu stali ki'u lo nu le karda cu stali
  inc view.revision
  for label in view.labels: label.dropped
  view.labels.setLen 0
  for fill in view.fills: fill.dropped
  view.fills.setLen 0
  for u in 0..<view.elements.len:
    for token in view.elements[u].tokensOf:
      if not token.shown.is_solo: continue
      token.shown.is_solo = false
      token.shown.reaches.setLen 0
      for piece in token.shown.pieces: piece.toggled("solo", false)
  for u in 0..<view.rows_open.len:
    for row, is_open in view.rows_open[u]:
      if is_open: view.elements[u].unstyled(cstring("--h" & $row))
    view.rows_open[u].setLen 0
  for u in 0..<view.is_built.len: view.is_built[u] = false


proc intersections(handler: proc(entries: JsObject), margin: cstring): JsObject {.importjs:
  "(window.IntersectionObserver ? new IntersectionObserver(#, { root: document, " &
  "rootMargin: # }) : null)".}
  ## jitro `handler` ca lo nu pa dacti cu klama ja cliva le se viska .e le jibni be ri
  ##   .i le jibni cu du `margin` ne'i le gapru .e le cnita
  ##   .i le se viska cu se viska be le papri
  ##   .i se ki'u bo `margin` cu jetnu ne'i pa korbi ji'a
proc watched(observer, node: JsObject) {.importjs:
  "(function(o, n) { if (o) o.observe(n); })(#, #)".}
  ## jitro `node`
proc unwatched(observer, node: JsObject) {.importjs:
  "(function(o, n) { if (o) o.unobserve(n); })(#, #)".}
  ## sisti lo nu jitro `node`
proc replacedWith(node, other: JsObject) {.importjs: "#.replaceWith(#)".}
  ## basti `node` `other`
proc heightView(): float {.importjs: "(window.innerHeight)".}
  ## le ni clani be le se viska


proc selected*(a, f: int, is_early = false)


proc caretIn(node: JsObject): Option[(int, int, bool)] =
  ## le stuzi pe le cuxna va'o lo nu le cuxna cu cfari ja fanmo ne'i `node`
  let sel = selection()
  if sel.rangeCount.to(int) > 0 and (node.contains(sel.anchorNode).to(bool) or
      node.contains(sel.focusNode).to(bool)): selectionOffsets()
  else: none((int, int, bool))


proc caretKept(keep: Option[(int, int, bool)]) =
  ## punji le cuxna fi le stuzi `keep` ne'i le selci'a
  if keep.isNone: return
  let (a, f, is_early) = keep.get
  selected(a, f, is_early)


proc labeled(view: View, u: int) =
  ## ciska le selci'a be ro linji pe ro tricu poi pa valsi pe le pagbu `u` cu pagbu ke'a
  ##   .i pa tricu cu se ciska pa roi po'o ca pa pixra to `labeledRoot` toi
  ##   .i se ki'u bo pa nu pixra cu ciska ro pagbu poi jibni le se viska po'o
  ##   .i ro linji poi ponse lo selci'a ca lo nu no da cu se cuxna cu se jmina `always`
  ##   .i ri se cmene ji'a to `is_named` toi
  for i in view.units[u].first .. view.units[u].last:
    for bar in view.lookups.chains[i]:
      let root = view.lookups.lut_root_by_bar[bar]
      if view.is_rooted[root]: continue
      view.is_rooted[root] = true
      for below in view.model.labeledRoot(view.lookups, view.texts, root):
        if view.texts.rest[below].lengthUnits == 0: continue
        view.always.add below
        (view.is_always[below], view.is_named[below]) = (true, true)


proc placeheld(view: View, u: int): JsObject =
  ## le dacti poi basti le pagbu `u` ca lo nu ri na se pixra
  ##   .i ri vasru le selci'a be le pagbu po'o gi'e ponse le ni clani be ri
  ##   .i ro stuzi pe ri cu ponse `data-s` to `opening` toi
  ##   .i se ki'u bo lo nu cuxna .e lo nu tcidu cu tcidu ri
  let
    unit = view.units[u]
    text = view.model.text
  result = spanned("div", "unit off")
  result.attribute("data-u", cstring($u))
  result.start = unit.s
  result.styled("height", cstring($view.heights[u] & "px"))
  var at = unit.s
  for k, line in text.slice(unit.s, unit.e).lines:
    if k > 0:
      let mark = created("br")
      mark.attribute("data-s", cstring($(at - 1 - unit.s)))
      result.append mark
    if line.lengthUnits > 0:
      let host = spanned("span", "tx", line)
      host.attribute("data-s", cstring($(at - unit.s)))
      result.append host
    at += line.lengthUnits + 1


proc swapped(view: View, u: int, element: JsObject) =
  ## basti le dacti pe le pagbu `u` `element`
  ##   .i le girzu be le pagbu cu vasru `element` gi'e stali le nu jitro to `unitsLoaded` toi
  view.elements[u].replacedWith element
  view.elements[u] = element


proc builtAhead(view: View, u: int): JsObject =
  ## zbasu le dacti be le pagbu `u` gi'e na jarco ri to `unitsLoaded` toi
  ##   .i ri ciska le selci'a be ro linji pe ro tricu pe le pagbu pu lo nu zbasu to `labeled` toi
  view.labeled(u)
  view.model.columns(view.lookups.chains, view.texts, view.units[u], u, u == view.units.high)


proc swappedIn(view: View, u: int, element: JsObject) =
  ## jarco le dacti `element` pe le pagbu `u` gi'e basti le dacti poi basti ri
  ##   .i le cuxna poi zvati le pagbu cu stali
  ##   .i le ni gapru be ro cmene cu se tcidu ca ti ki'u lo nu le cuxna be lo linji cu ka'e cenba
  let keep = view.elements[u].caretIn
  view.rowsBuilt(u, element)
  view.swapped(u, element)
  view.is_loaded[u] = true
  caretKept(keep)


proc isPatchable(view: View, u: int): bool =
  ## jdice lo du'u `patched` cu ka'e cenba le dacti be le pagbu `u`
  view.units[u].last >= view.units[u].first and view.elements[u].tokensOf.len > 0


proc patched(view: View, u: int) =
  ## pixra le pagbu `u` ne'i le pu dacti gi'e basti ro valsi poi le pixra be ke'a cu cenba po'o
  ##     to `#1489` toi
  ##   .i re pixra cu mintu va'o lo nu le re `look` cu mintu kei .e lo nu le selci'a pe ro stuzi cu
  ##       stali
  ##   .i ki'u bo pa nu ciska cu galfi le selci'a pe le dacti pu lo nu le gunka cu spuda
  ##       to `textPatched` toi
  ##   .i ro valsi poi lidne le cenba .e ro valsi poi le cenba cu lidne ke'a cu mapti pa pu valsi
  ##   .i ro mapti poi mintu cu stali le dacti gi'e ponse le cnino stuna'u
  ##   .i se ki'u bo le skami cu ganra le cnino dacti po'o
  ##   .i ti sutra pluta ba ro kunti lerfu
  ##   .i le temci cu zenba ta'i le klani be lo valsi pe le pagbu
  ##   .i ku'i le klani be lo cnino dacti cu zenba ta'i le klani be lo valsi poi cenba po'o
  ##   .i ro tanxe .e ro cmene poi stali cu se cnino ne'i `built`
  let
    element = view.elements[u]
    keep = element.caretIn
    olds = element.tokensOf
  view.labeled(u)
  let tokens = view.model.tokens(view.lookups.chains, view.units[u], u == view.units.high)
  var (head, tail) = (0, 0)
  while head < min(olds.len, tokens.len) and olds[head].text == tokens[head].text: inc head
  while tail < min(olds.len, tokens.len) - head and
      olds[^(tail + 1)].text == tokens[^(tail + 1)].text: inc tail
  var nodes: seq[JsObject]
  for k, token in tokens:
    let at = if k < head: k elif k >= tokens.len - tail: k - tokens.len + olds.len else: -1
    if at >= 0 and olds[at].look == token.look and olds[at].isStanding: token.shown = olds[at].shown
    else: token.tokenBuilt
    token.tokenKeyed(view.texts)
    for node in token.shown.nodes: nodes.add node
  element.attribute("data-u", cstring($u))
  element.start = view.units[u].s
  element.childrenSet(nodes)
  element.staleSet(false)
  element.tokensSet(tokens)
  let wanted = view.rowsWanted(u)
  for row in element.rowsStyled:
    if row >= wanted.len or not wanted[row]: element.unstyled(cstring("--h" & $row))
  view.rowsBuilt(u, element)
  (view.is_loaded[u], view.is_built[u]) = (true, false)
  caretKept(keep)


proc isTorn(view: View, u: int): bool =
  ## jdice lo du'u le dacti be pa drata pagbu cu vasru pa pagbu be le selci'a be le pagbu `u`
  ##   .i pa lerfu poi se ciska bu'u le korbi be re pagbu cu zvati pa dacti po'o
  ##       to `textPatched` toi
  ##   .i ku'i le cnino se tcidu cu ka'e punji le lerfu le drata pagbu
  ##   .i ti tcidu no dacti pe pa pagbu ki'u lo nu ro pagbu cu ponse le krasi be vo'a
  let next = if u < view.units.high: view.elements[u + 1].start.to(int) else: view.units[u].e
  view.elements[u].start.to(int) != view.units[u].s or next != view.units[u].e


proc loaded(view: View, u: int) =
  ## pixra le pagbu `u` gi'e basti le dacti poi basti ri
  ##   .i le cuxna poi zvati le pagbu cu stali
  if view.is_loaded[u]: return
  view.swappedIn(u, view.builtAhead(u))


proc unloaded(view: View, units: seq[int]) =
  ## vimcu le pixra be ro pagbu pe `units` gi'e basti ri lo dacti poi vasru le selci'a be ri po'o
  ##   .i ro dacti cu ponse le ni clani poi `unitsLoaded` cu tcidu ke'a ca le romoi pixra
  ##   .i ki'u bo ti tcidu le stuzi be no pagbu gi'e na ganra
  ##   .i ro tanxe .e ro cmene pe ro pagbu cu se vimcu
  ##   .i le cuxna cu stali le stuzi be vo'a ne'i le selci'a
  var keep = none((int, int, bool))
  for u in units:
    if keep.isNone: keep = view.elements[u].caretIn
  let gone = units.toHashSet
  for u in units:
    (view.is_loaded[u], view.is_built[u]) = (false, false)
    view.rows_open[u].setLen 0
    view.swapped(u, view.placeheld(u))
  caretKept(keep)
  view.fills.keepItIf(it.unit notin gone)
  view.labels.keepItIf(it.unit notin gone)


proc rebuilt(view: View, u: int) =
  ## pixra le pagbu `u` noi se pixra gi'e basti le pu pixra be ri
  ##   .i va'o lo nu `isPatchable` cu jetnu kei ro valsi poi stali cu jgari le tanxe .e le cmene
  ##   .i va'o lo drata ro tanxe .e ro cmene pe le pu pixra cu se vimcu
  ##   .i le cuxna cu stali le stuzi be vo'a ne'i le selci'a
  let keep = view.elements[u].caretIn
  view.fills.keepItIf(it.unit != u)
  view.labels.keepItIf(it.unit != u)
  if view.isPatchable(u):
    view.patched(u)
    return
  view.labeled(u)
  let element = view.model.columns(view.lookups.chains, view.texts, view.units[u], u,
      u == view.units.high)
  view.rowsBuilt(u, element)
  view.swapped(u, element)
  view.is_built[u] = false
  caretKept(keep)


proc mended(view: View, u: int): bool =
  ## punji le mulno selci'a be le pagbu `u` le dacti be le pagbu ca le ca gunka
  ##   .i dunda lo du'u le pagbu cu se pixra
  ##   .i ki'u bo pa korbi poi no stuzi cu vasru ke'a cu klama le krasi be le se ciska
  if view.is_loaded[u] or view.isPatchable(u): view.rebuilt(u)
  elif view.elements[u].isStale: view.loaded(u)
  else:
    view.swapped(u, view.placeheld(u))
    return false
  true


proc staled(view: View, u: int, element: JsObject) =
  ## jgari le pu pixra `element` pe le pagbu `u` ze'a lo nu `unitsLoaded` cu pixra ri
  ##   .i ki'u bo le skami cu jarco no dacti poi vasru le selci'a po'o to `#1489D7` toi
  ##   .i le pu pixra cu ponse no stuna'u be lo valsi .a lo linji
  ##   .i se ki'u bo no nu cuxna .e no nu pencu cu tcidu ri
  ##   .i ku'i ro stuzi pe ri cu ponse `data-s` gi'e vasru le ca selci'a to `textPatched` toi
  if not element.isStale: element.keysDropped
  element.staleSet(true)
  element.attribute("data-u", cstring($u))
  view.elements[u] = element
  (view.is_loaded[u], view.is_built[u]) = (false, false)
  view.rows_open[u].setLen 0


var  # lo nu pixra le linji poi denpa lo nu le nu ciska cu sisti
  IS_DRAW_PENDING = false
    ## pa nu pixra le linji cu denpa
    ##   .i le selci'a pe `CURRENT` cu cnino
    ##   .i ku'i le valsi .e le linji pe ri cu tolcnino
  TOP_HELD = NaN  ## le gapru be le korbi ne'i le se viska poi le papri cu jgari ke'a
  CARET_HELD = -1  ## le stuzi be le korbi poi le papri cu jgari le linji pe ke'a
  SCROLL_HELD = 0.0  ## le stuzi pe le se viska ba le romoi nu jgari to `scrolledAt` toi
  TIME_HELD_END = 0.0
    ## le temci poi le papri cu sisti lo nu jgari le linji pe le korbi to `now` toi
    ##   .i pa nu danre pa batke .a pa nu muvdu le papri fi le prenu cu sisti ri
  ANSWER_PENDING = none(Model)  ## le se tcidu poi le gunka cu dunda ke'a ca lo nu ciska
  CARET_TYPED = -1
    ## le stuzi be le korbi ba le romoi nu ciska pa lerfu pe pa valsi poi na mulno to `#1489D7` toi
    ##   .i li -1 va'o lo nu no valsi cu ca'o se ciska
    ##   .i ca lo nu pa valsi cu ca'o se ciska kei le papri cu cenba le selci'a po'o
    ##   .i pa kunti lerfu .a pa nu muvdu le korbi .a le cuxna fi lo bartu cu mulno le valsi
  ROOM = 0
    ## le ni gapru be le kunti stuzi poi le papri cu jmina ke'a le fanmo to `px` .e `#1489D5 c` toi
    ##   .i ri curmi lo nu le papri cu muvdu lo nu le linji pe le korbi cu stali
    ##   .i ri mulno namcu ki'u lo nu le skami cu vimcu le pagbu be le ni clani be le papri poi na
    ##       mulno
    ##   .i pa kunti stuzi poi na mulno cu rinka lo nu le linji pe le korbi cu muvdu


var  # le pevycpu .e le nu muvdu le papri
  POINTER_LAST = none((float, float))  ## le stuzi pe le pevycpu ca le romoi nu fasnu
  IS_SCROLLED = false  ## le papri pu muvdu ba le romoi nu le pevycpu cu muvdu
  IS_QUIET = false
    ## le prenu cu ciska gi'e na muvdu le pevycpu to `#1561` toi
    ##   .i ca ri le linji poi gapru le selci'a cu mipri vo'a
    ##   .i ji'a ca ri pa pevycpu poi na muvdu cu cuxna no valsi


proc quieted(is_quiet: bool) =
  ## mipri ja jarco le linji poi gapru le selci'a to `#1561` toi
  ##   .i pa nu ciska cu mipri ri
  ##   .i pa nu muvdu le pevycpu .a pa nu pencu .a pa nu kalri le liste cu jarco ri
  if is_quiet == IS_QUIET: return
  IS_QUIET = is_quiet
  for node in DOCUMENT_PAGE.queryAll(".page"): node.toggled("quiet", is_quiet)


proc tracked(event: JsObject): bool =
  ## ralte le stuzi pe le pevycpu gi'e jdice lo du'u ri pu muvdu
  ##   .i pa nu fasnu poi le pevycpu cu stali ca ke'a cu cenba no da
  ##   .i ki'u bo le samtci cu cupra ri ca lo nu le papri cu muvdu cnita le pevycpu
  let point = some((event.clientX.to(float), event.clientY.to(float)))
  result = point != POINTER_LAST
  if not result: return
  (POINTER_LAST, IS_SCROLLED) = (point, false)
  quieted(false)


proc unitsChunk(view: View, c: int): Slice[int] =
  ## le pagbu pe le girzu `c` ta'i le porsi to `WORDS_CHUNK` toi
  ##   .i ro girzu cu vasru su'o pa pagbu to `chunksPruned` toi
  let chunk = view.chunks[c]
  chunk.firstElementChild.attributeInt("data-u") .. chunk.lastElementChild.attributeInt("data-u")


proc farSet(chunk: JsObject, is_far: bool) =
  ## curmi ja fanta lo nu le skami cu ganra gi'e pixra le girzu `chunk` to `WORDS_CHUNK` toi
  ##   .i pa girzu poi binxo lo ka darno cu ponse le ni clani poi le skami cu ganra ke'a
  ##   .i se ki'u bo pa nu muvdu le papri cu muvdu no drata pagbu
  ##   .i le klesi `held` cu sinxa lo du'u le skami pu ganra le girzu
  if is_far:
    chunk.styled("contain-intrinsic-size", cstring("auto " & $chunk.rect.height.to(float) & "px"))
  chunk.toggled("far", is_far)
  chunk.toggled("held", is_far)


proc unitsLoaded(view: View) =
  ## pixra le pagbu poi traji lo ka jibni le se viska gi'e vimcu ro pagbu poi darno to `#1489` toi
  ##   .i le papri cu tcidu le stuzi be ro pagbu pe ro girzu poi jibni po'o
  ##   .i ki'u bo ro drata girzu cu fendi le nu ganra gi'e se tcidu no roi
  ##   .i le stuzi be ro pagbu cu se tcidu pa roi po'o pu ro nu ciska
  ##   .i ro pagbu poi se pixra cu ponse le ni clani poi se tcidu to `unloaded` toi
  ##   .i ki'u bo le papri cu ganra ro dacti pa roi po'o ca pa pixra to `#1457D4 a` toi
  ##   .i ca pa pixra le papri cu zbasu pa pagbu po'o gi'a jarco pa pagbu po'o
  ##   .i ti sutra pluta ca ro pixra poi pa pagbu cu denpa ca ke'a
  ##   .i le temci cu zenba ta'i le klani be lo pagbu pe lo girzu poi jibni po'o
  ##   .i le liste be lo pagbu poi darno cu cnino
  view.raf_load = 0

  # pa girzu poi binxo lo ka darno cu vimcu ro pagbu be vo'a poi se pixra gi'e fendi le nu ganra
  #   .i le papri cu tcidu le ni clani be ro pagbu be ri pu lo nu ri fendi
  #   .i ki'u bo le papri cu ganra no se vasru be pa girzu poi fendi
  #   .i pa girzu poi binxo lo ka jibni cu sisti lo nu fendi
  var gone: seq[int]
  for chunk in view.chunks_flipped:
    let c = chunk.attributeInt("data-c")
    if c >= view.chunks.len or view.chunks[c] != chunk or view.is_chunk_near[c] or
        view.is_whole: continue
    for u in view.unitsChunk(c):
      if not view.is_loaded[u]: continue
      view.heights[u] = view.elements[u].rect.height.to(float)
      gone.add u
  if gone.len > 0: view.unloaded(gone)
  for chunk in view.chunks_flipped:
    let c = chunk.attributeInt("data-c")
    if c < view.chunks.len and view.chunks[c] == chunk: chunk.farSet(not view.is_chunk_near[c])
  view.chunks_flipped.setLen 0
  if IS_DRAW_PENDING:
    if gone.len > 0: view.shownUnits(@[])
    return
  let height = heightView()

  # le papri cu facki le pagbu poi traji lo ka jibni le se viska .e ro pagbu poi darno
  #   .i va'o lo nu pa pagbu cu se viska kei le ni darno kei cu du li 0
  #   .i va'o lo drata fasnu ku le ni darno kei cu zmadu li 0
  #   .i le pagbu be le korbi poi se viska cu pamoi se pixra to `#1489D7` toi
  #   .i ki'u bo le valsi poi pa kunti lerfu cu mulno ke'a cu se pixra ca le pamoi pixra
  #   .i ji'a le papri cu facki le pagbu poi jibni le se viska ba le pamoi to `next` toi
  #   .i ca lo nu le papri cu jgari le linji pe le korbi kei le pagbu poi jibni ri cu lidne
  #   .i ki'u bo pa pagbu poi banro cu catke ro pagbu poi gapru to `#1561` toi
  let
    (caret, ahead) = (unitCaret(), view.ahead)
    is_held = now() < TIME_HELD_END
  var
    (found, distance_least, next, distance_next, far) = (-1, Inf, -1, Inf, gone.len)
    is_ahead_wanted = false
  for c in 0..<view.chunks.len:
    if not view.is_chunk_near[c]: continue
    for u in view.unitsChunk(c):
      let
        r = view.elements[u].rect
        (top, bottom) = (r.top.to(float), r.bottom.to(float))
      if view.is_loaded[u]:
        view.heights[u] = bottom - top
        if not view.is_whole and (bottom < -height * float(SCREENS_KEPT) or
            top > height * float(1 + SCREENS_KEPT)): gone.add u
        continue
      if bottom <= -height * float(SCREENS_LOADED) or top >= height * float(1 + SCREENS_LOADED):
        continue
      if ahead.isSome and ahead.get.unit == u: is_ahead_wanted = true
      var distance = if bottom <= 0: 1 - bottom elif top >= height: 1 + top - height else: 0.0
      if distance == 0 and u == caret: distance = -1
      elif distance == 0 and is_held:
        distance = -1 / (2 + max(0.0, max(top - TOP_HELD, TOP_HELD - bottom)))
      if distance < distance_least:
        (next, distance_next, found, distance_least) = (found, distance_least, u, distance)
      elif distance < distance_next: (next, distance_next) = (u, distance)

  # le papri cu vimcu ro pagbu poi darno gi'e pixra le pagbu poi traji lo ka jibni po'o
  #   .i ji'a le papri cu vimcu le dacti poi pu se zbasu
  #   .i ki'u bo pa dacti be pa pagbu poi no pixra cu nitcu ke'a cu se jarco no roi
  if gone.len > far: view.unloaded(gone[far..^1])
  if gone.len > 0: view.shownUnits(@[])
  view.ahead = none(tuple[unit: int, element: JsObject, revision: int])
  if found < 0:
    heightFreed()
    return

  # le papri cu zbasu le dacti be pa pagbu ca pa pixra gi'e jarco ri ca le bavla'i pixra
  #     to `#1489` toi
  #   .i le dacti poi pu se zbasu cu se jarco va'o lo nu le pagbu cu nitcu lo nu pixra
  #       .e lo nu le namcu `revision` cu stali
  #   .i le papri cu zbasu le pagbu poi traji lo ka jibni ca le pixra poi jarco pa pagbu
  #   .i ki'u bo pa nu pixra pa pagbu po'o cu fendi re pixra
  #   .i ku'i ro pixra be lo nu muvdu le papri cu jarco pa pagbu gi'e zbasu pa drata
  #   .i se ki'u bo le papri cu pixra pa pagbu ca ro pixra to `SCREENS_LOADED` toi
  #   .i le se jdima cu du lo nu pa pagbu poi pa pagbu na lidne ke'a cu se pixra ba re pixra
  #   .i ji'a le se jdima cu du lo nu pa pagbu poi traji lo ka jibni cu se pixra ba le pagbu
  #       poi pu se zbasu
  if is_ahead_wanted and ahead.get.revision == view.revision:
    let shown = ahead.get.unit
    view.swappedIn(shown, ahead.get.element)
    view.shownUnits(@[shown])
    let built = if found != shown: found else: next
    if built >= 0:
      view.ahead = some((unit: built, element: view.builtAhead(built), revision: view.revision))
  elif view.isPatchable(found):
    view.patched(found)
    view.shownUnits(@[found])
  else:
    view.ahead = some((unit: found, element: view.builtAhead(found), revision: view.revision))
  view.raf_load = framed(Work.Loading, proc() = view.unitsLoaded)


proc loadAsked(view: View) =
  ## cpedu lo nu `unitsLoaded` cu pixra lo pagbu ca le bavla'i pixra
  ##   .i pa nu cpedu po'o cu denpa ca pa pixra
  if view.raf_load == 0: view.raf_load = framed(Work.Loading, proc() = view.unitsLoaded)


proc chunked(c: int): JsObject =
  ## pa kunti girzu poi stuna'u `c`
  result = spanned("div", "chunk")
  result.attribute("data-c", cstring($c))


proc chunkSplit(view: View, c: int) =
  ## fendi le girzu `c` lo girzu poi le klani be lo valsi pe ke'a cu na zmadu `WORDS_CHUNK`
  ##   .i ti fendi le girzu va'o lo nu le klani be lo valsi pe ri cu zmadu `2 * WORDS_CHUNK` po'o
  ##   .i ki'u bo pa nu tcidu cu fendi no girzu
  ##   .i ro cnino girzu cu ponse le ni darno be le girzu `c`
  ##   .i pa cnino darno girzu cu ponse le ni clani be ro pagbu be ri to `heights` toi
  let units = view.unitsChunk(c)
  var words = 0
  for u in units: words += view.units[u].weight
  if units.len < 2 or words <= 2 * WORDS_CHUNK: return

  # ro pagbu poi na zvati le pamoi girzu cu klama pa cnino girzu poi zvati ba ri
  var
    made: seq[JsObject]
    heights: seq[float]
    (words_chunk, last) = (0, view.chunks[c])
  for u in units:
    if words_chunk + view.units[u].weight > WORDS_CHUNK:
      made.add chunked(c + 1 + made.len)
      heights.add 0.0
      last.followed made[^1]
      (last, words_chunk) = (made[^1], 0)
    words_chunk += view.units[u].weight
    if made.len == 0: continue
    made[^1].append view.elements[u]
    heights[^1] += view.heights[u]

  # ro cnino girzu cu se jitro gi'e ponse le ni darno be le girzu `c`
  #   .i ro girzu poi zvati ba ri cu ponse lo cnino stuna'u
  let is_near = view.is_chunk_near[c]
  for k, chunk in made:
    view.chunks.insert(chunk, c + 1 + k)
    view.is_chunk_near.insert(is_near, c + 1 + k)
    if not is_near:
      chunk.styled("contain-intrinsic-size", cstring($heights[k] & "px"))
      chunk.toggled("far", true)
      chunk.toggled("held", true)
    view.watcher.watched(chunk)
  for k in c + 1 + made.len ..< view.chunks.len:
    view.chunks[k].attribute("data-c", cstring($k))


proc chunksPruned(view: View) =
  ## vimcu ro girzu poi vasru no pagbu gi'e cenba le stuna'u be ro drata girzu
  ##   .i pa nu cenba pa ju'agri cu ka'e vimcu ro pagbu pe pa girzu to `paragraphsShown` toi
  var kept = 0
  for c in 0..<view.chunks.len:
    let chunk = view.chunks[c]
    if chunk.childElementCount.to(int) == 0:
      view.watcher.unwatched(chunk)
      chunk.removed
      continue
    if kept != c: chunk.attribute("data-c", cstring($kept))
    (view.chunks[kept], view.is_chunk_near[kept]) = (chunk, view.is_chunk_near[c])
    inc kept
  view.chunks.setLen kept
  view.is_chunk_near.setLen kept


proc toCounts(model: JsObject): Counts =
  ## le klani be ro liste pe le se tcidu `model` poi le gunka cu benji ke'a
  Counts(words: model.words.length.to(int), bars: model.bars.length.to(int),
      places: model.places.length.to(int), converted: model.converted.length.to(int),
      stops: model.stops.length.to(int))


proc summed(counts: var Counts, model: JsObject) =
  ## jmina le klani be ro liste pe `model` `counts`
  let added = model.toCounts
  counts.words += added.words
  counts.bars += added.bars
  counts.places += added.places
  counts.converted += added.converted
  counts.stops += added.stops


func moved(at: int, ats, removed, sizes: seq[int]): int =
  ## le stuna'u be le cmima `at` ba lo nu basti `removed[k]` cmima bu'u ro `ats[k]` `sizes[k]` cmima
  ##   .i `ats` cu se porsi gi'e stuna'u le pu liste
  ##   .i li -1 va'o lo nu le cmima cu se vimcu
  result = at
  for k in 0..<ats.len:
    if ats[k] > at: break
    if at < ats[k] + removed[k]: return -1
    result += sizes[k] - removed[k]


func paragraphAt(spans: seq[(int, int)], unit: Unit, k: var int): int =
  ## le stuna'u pe le ju'agri pe `spans` poi `unit` cu zvati ke'a .a li -1
  ##   .i ro ju'agri .e ro pagbu cu se porsi ta'i le stuzi
  ##   .i se ki'u bo `k` cu zenba po'o ca lo nu pilno ro pagbu ta'i le porsi
  while k < spans.len and spans[k][1] <= unit.s: inc k
  if k < spans.len and unit.s < spans[k][1] and unit.e > spans[k][0]: k else: -1


proc blocksFound(model: JsObject, added: seq[JsObject]): Option[Blocks] =
  ## le cmima pe `model` poi zvati ro ju'agri pe `added` to `#1457D4 a` toi
  ##   .i ro liste pe `model` cu vasru ro cmima be pa ju'agri ta'i lo porsi poi na se fendi
  ##   .i ji'a ro ju'agri pe `added` cu se porsi ta'i le stuzi
  ##   .i va'o lo nu pa linji .a pa stuzi cu pagbu re ju'agri kei cu dunda `none`
  ##   .i se ki'u bo `paragraphsMerged` cu basti ro ju'agri po'o
  ##   .i pa ju'agri cu mintu va'o lo nu ro cmima be ri cu mintu le se tcidu be ri
  ##   .i se ki'u bo pa nu cenba cu basti le pixra be lo ju'agri poi cenba po'o
  ##   .i le temci cu zenba ta'i le klani be ro liste pe `model`
  let
    words = model.words.to(seq[Word])
    bars = model.bars.to(seq[BarView])
    places = model.places.to(seq[PlaceView])
    converted = model.converted.to(seq[ConvertedView])
    stops = model.stops.to(seq[StopView])
  var
    blocks = Blocks()
    at = Counts()  # le pamoi cmima poi zvati ba le pu ju'agri
    reach = -1  # le traji stuna'u be lo valsi poi pa linji pe pa pu ju'agri cu vasru ke'a
  for paragraph in added:
    let (s, e) = (paragraph.s.to(int), paragraph.e.to(int))

    # le pamoi cmima be le ju'agri .e le pamoi cmima poi lidne ke'a cu se sisku ne'i ro liste
    var first = at
    while first.words < words.len and words[first.words].s < s: inc first.words
    var last = first
    while last.words < words.len and words[last.words].s < e: inc last.words
    while first.bars < bars.len and bars[first.bars].first < first.words:
      reach = max(reach, bars[first.bars].last)
      inc first.bars
    last.bars = first.bars
    while last.bars < bars.len and bars[last.bars].first < last.words: inc last.bars
    while first.places < places.len and places[first.places].first < first.words:
      inc first.places
    last.places = first.places
    while last.places < places.len and places[last.places].first < last.words: inc last.places
    while first.converted < converted.len and
        converted[first.converted].first < first.words: inc first.converted
    last.converted = first.converted
    while last.converted < converted.len and converted[last.converted].first < last.words:
      inc last.converted
    while first.stops < stops.len and stops[first.stops].at < s: inc first.stops
    last.stops = first.stops
    while last.stops < stops.len and stops[last.stops].at <= e: inc last.stops

    # pa linji .a pa stuzi poi pagbu re ju'agri cu rinka lo nu dunda `none`
    if reach >= first.words: return none(Blocks)
    for i in first.bars ..< last.bars:
      if bars[i].last >= last.words or bars[i].parent >= last.bars or
          (bars[i].parent >= 0 and bars[i].parent < first.bars): return none(Blocks)
    for i in first.places ..< last.places:
      let found = places[i]
      if [found.first, found.last, found.head, found.unit_first, found.unit_last].anyIt(
          it < first.words or it >= last.words): return none(Blocks)
    for i in first.converted ..< last.converted:
      if converted[i].head < first.words or converted[i].head >= last.words: return none(Blocks)

    # le ju'agri cu mintu va'o lo nu ro cmima be ri cu mintu le se tcidu be ri
    #   .i ro stuna'u pe le se tcidu cu cfari bu'u le ju'agri to `paragraphsMerged` toi
    let
      read = paragraph.model
      read_words = read.words.to(seq[Word])
      read_bars = read.bars.to(seq[BarView])
      read_places = read.places.to(seq[PlaceView])
      read_converted = read.converted.to(seq[ConvertedView])
      read_stops = read.stops.to(seq[StopView])
      (w, b) = (first.words, first.bars)
    var is_same = last.words - w == read_words.len and last.bars - b == read_bars.len and
        last.places - first.places == read_places.len and
        last.converted - first.converted == read_converted.len and
        last.stops - first.stops == read_stops.len
    if is_same:
      for i in 0..<read_words.len:
        if words[w + i] != read_words[i]: is_same = false
    if is_same:
      for i in 0..<read_bars.len:
        var bar = read_bars[i]
        (bar.first, bar.last) = (bar.first + w, bar.last + w)
        if bar.parent >= 0: bar.parent += b
        if bars[b + i] != bar: is_same = false
    if is_same:
      for i in 0..<read_places.len:
        var found = read_places[i]
        (found.first, found.last, found.head) = (found.first + w, found.last + w, found.head + w)
        (found.unit_first, found.unit_last) = (found.unit_first + w, found.unit_last + w)
        if places[first.places + i] != found: is_same = false
    if is_same:
      for i in 0..<read_converted.len:
        var found = read_converted[i]
        (found.first, found.head) = (found.first + w, found.head + w)
        if converted[first.converted + i] != found: is_same = false
    if is_same:
      for i in 0..<read_stops.len:
        if stops[first.stops + i] != read_stops[i]: is_same = false
    blocks.ats.add first
    blocks.removed.add Counts(words: last.words - first.words, bars: last.bars - first.bars,
        places: last.places - first.places, converted: last.converted - first.converted,
        stops: last.stops - first.stops)
    blocks.is_same.add is_same
    at = last
  some(blocks)


proc paragraphsMerged(target: JsObject, added: seq[JsObject], ats, removed: seq[Counts]) =
  ## jmina ro ju'agri pe `added` le se tcidu `target` bu'u le stuna'u pe `ats` to `#1457D4 a` toi
  ##   .i `ats[k]` cu stuna'u le ju'agri `added[k]` ne'i ro liste pe `target` pu lo nu jmina
  ##   .i `removed[k]` cu klani lo cmima pe `target` poi `added[k]` cu basti ke'a
  ##       to `blocksFound` toi
  ##   .i ro stuna'u pe pa ju'agri cu cfari bu'u ke'a gi'e se muvdu fi le stuna'u pe `target`
  ##   .i ro cmima pe `target` poi zvati ba pa ju'agri cu se muvdu ne'i vo'a
  ##   .i ro cmima pe `added` cu se fukpi
  ##   .i se ki'u bo ro cmima cu pagbu pa se tcidu po'o
  ##   .i ki'u bo `nimCopy` cu ciska ro cmima pe le se tcidu poi ke'a basti ri ca lo nu ri se basti
  ##   .i ti sutra pluta ca ro pagbu be lo se spuda
  ##   .i le temci cu zenba ta'i le klani be ro liste pe `target`
  ##   .i ro liste cu cnino
  ##   .i ku'i ro cmima pe `added` po'o cu cnino
  template kept(goal: Counts) {.dirty.} =
    ## jmina ro cmima pe `target` pu `goal` gi'e muvdu ro stuna'u be ri ta'i lo ju'agri poi pu
    ##     se jmina
    while at.words < goal.words:
      words_new.pushed words[at.words]
      inc at.words
    while at.bars < goal.bars:
      if shift_words != 0 or shift_bars != 0:
        bars[at.bars].first += shift_words
        bars[at.bars].last += shift_words
        if bars[at.bars].parent >= 0: bars[at.bars].parent += shift_bars
      bars_new.pushed bars[at.bars]
      inc at.bars
    while at.places < goal.places:
      if shift_words != 0:
        places[at.places].first += shift_words
        places[at.places].last += shift_words
        places[at.places].head += shift_words
        places[at.places].unit_first += shift_words
        places[at.places].unit_last += shift_words
      places_new.pushed places[at.places]
      inc at.places
    while at.converted < goal.converted:
      if shift_words != 0:
        converted[at.converted].first += shift_words
        converted[at.converted].head += shift_words
      converted_new.pushed converted[at.converted]
      inc at.converted
    while at.stops < goal.stops:
      stops_new.pushed stops[at.stops]
      inc at.stops
  var
    words = target.words.to(seq[Word])
    bars = target.bars.to(seq[BarView])
    places = target.places.to(seq[PlaceView])
    converted = target.converted.to(seq[ConvertedView])
    stops = target.stops.to(seq[StopView])
    words_new: seq[Word]
    bars_new: seq[BarView]
    places_new: seq[PlaceView]
    converted_new: seq[ConvertedView]
    stops_new: seq[StopView]
    at = Counts()  # le stuna'u pe le bavla'i cmima pe ro liste pe `target`
    (shift_words, shift_bars) = (0, 0)
    (rows, nodes, sentences) = (target.rows.to(int), target.nodes.to(int),
        target.sentences.to(int))

  # ro ju'agri cu se jmina ta'i le porsi pe le selci'a
  #   .i ro stuna'u pe ri cu se muvdu fi le stuna'u pe le pamoi valsi .e le pamoi linji be ri
  for k, paragraph in added:
    kept(ats[k])

    # le ju'agri cu basti le cmima pe le pu se tcidu be ri
    #   .i ki'u bo ro cmima poi lidne ke'a cu muvdu ta'i le klani be lo cmima poi se vimcu
    for i in at.bars ..< at.bars + removed[k].bars:
      if bars[i].category == ord(Category.Bridi) and bars[i].parent < 0: dec sentences
    at.words += removed[k].words
    at.bars += removed[k].bars
    at.places += removed[k].places
    at.converted += removed[k].converted
    at.stops += removed[k].stops
    shift_words -= removed[k].words
    shift_bars -= removed[k].bars
    let
      read = paragraph.model
      (word_first, bar_first) = (words_new.len, bars_new.len)
      read_words = read.words.to(seq[Word])
      read_bars = read.bars.to(seq[BarView])
      read_places = read.places.to(seq[PlaceView])
      read_converted = read.converted.to(seq[ConvertedView])
      read_stops = read.stops.to(seq[StopView])
    for i in 0..<read_words.len: words_new.pushed read_words[i].cloned
    for i in 0..<read_bars.len:
      var bar = read_bars[i].cloned
      bar.first += word_first
      bar.last += word_first
      if bar.parent >= 0: bar.parent += bar_first
      bars_new.pushed bar
    for i in 0..<read_places.len:
      var found = read_places[i].cloned
      found.first += word_first
      found.last += word_first
      found.head += word_first
      found.unit_first += word_first
      found.unit_last += word_first
      places_new.pushed found
    for i in 0..<read_converted.len:
      var found = read_converted[i].clonedDeep
      found.first += word_first
      found.head += word_first
      converted_new.pushed found
    for i in 0..<read_stops.len: stops_new.pushed read_stops[i].clonedDeep
    shift_words += read_words.len
    shift_bars += read_bars.len
    rows = max(rows, read.rows.to(int))
    nodes += read.nodes.to(int)
    sentences += read.sentences.to(int)
  kept(Counts(words: words.len, bars: bars.len, places: places.len, converted: converted.len,
      stops: stops.len))

  # ro liste pe `target` cu se basti ro cnino liste gi'e na se fukpi
  target.words = words_new
  target.bars = bars_new
  target.places = places_new
  target.converted = converted_new
  target.stops = stops_new
  target.rows = rows
  target.nodes = nodes
  target.sentences = sentences


func isSameReading(a, b: Word): bool
func isSameWord(a: Word, base_a: int, b: Word, base_b: int): bool


func indices[T](items: openArray[T], unit: Unit): Slice[int] =
  ## le stuna'u be ro cmima pe `items` poi cfari bu'u pa valsi pe le pagbu `unit` to `units` toi
  ##   .i ro linji .e ro stuzi .e ro brivla pe `converted` cu se porsi ta'i le pamoi valsi be vo'a
  ##   .i pa linji cu ka'e pagbu re pagbu mu'u pa se sitna poi vasru re jufra to `isSpanned` toi
  ##   .i pa linji poi go'i cu cmima le pamoi pagbu po'o
  if unit.last < unit.first: return 0 ..< 0
  let first = items.lowerBound(unit.first, (item, at) => cmp(item.first, at))
  first ..< items.lowerBound(unit.last + 1, (item, at) => cmp(item.first, at))


func isSameBar(a: BarView, word_a, bar_a: int, b: BarView, word_b, bar_b: int): bool =
  ## jdice lo du'u re linji cu mintu va'o le pamoi valsi .e le pamoi linji be le pagbu be ri
  a.category == b.category and a.height == b.height and a.depth == b.depth and
      a.rule == b.rule and a.first - word_a == b.first - word_b and
      a.last - word_a == b.last - word_b and (a.parent < 0) == (b.parent < 0) and
      (a.parent < 0 or a.parent - bar_a == b.parent - bar_b)


func isSamePlace(a: PlaceView, word_a: int, b: PlaceView, word_b: int): bool =
  ## jdice lo du'u re stuzi cu mintu va'o le pamoi valsi be le pagbu be ri
  a.first - word_a == b.first - word_b and a.last - word_a == b.last - word_b and
      a.head - word_a == b.head - word_b and a.unit_first - word_a == b.unit_first - word_b and
      a.unit_last - word_a == b.unit_last - word_b and a.place == b.place and
      a.position == b.position and a.basis == b.basis and a.name == b.name


func isSameConverted(a: ConvertedView, word_a: int, b: ConvertedView, word_b: int): bool =
  ## jdice lo du'u re brivla pe `converted` cu mintu va'o le pamoi valsi be le pagbu be ri
  a.first - word_a == b.first - word_b and a.head - word_a == b.head - word_b and
      a.conversions == b.conversions


func isReadSame(was: Model, unit_was: Unit, model: Model, unit: Unit): bool =
  ## jdice lo du'u le se tcidu be le valsi pe `unit_was` pe `was` cu du le se tcidu be `unit`
  ##   .i re porsi be lo valsi cu ponse le mintu se tcidu .e le mintu linji
  ##   .i ji'a re porsi cu ponse le mintu stuzi be lo sumti .e le mintu brivla pe `converted`
  ##   .i ro stuna'u cu se jdice va'o le pamoi valsi .e le pamoi linji be le porsi
  ##   .i se ki'u bo ti tcidu ro da pe le se tcidu poi `labeledRoot` cu tcidu ke'a
  ##   .i ti na karbi lo stuzi be lo valsi
  ##   .i ti sutra pluta ba ro kunti lerfu gi'e zbasu no dacti
  ##   .i le temci cu zenba ta'i le klani be lo valsi .e lo linji pe `unit`
  if unit.last - unit.first != unit_was.last - unit_was.first: return false
  for r in 0 .. unit.last - unit.first:
    if not isSameReading(was.words[unit_was.first + r], model.words[unit.first + r]): return false
  let (bars_was, bars) = (was.bars.indices(unit_was), model.bars.indices(unit))
  if bars.len != bars_was.len: return false
  for r in 0 ..< bars.len:
    if not isSameBar(was.bars[bars_was.a + r], unit_was.first, bars_was.a, model.bars[bars.a + r],
        unit.first, bars.a): return false
  let (places_was, places) = (was.places.indices(unit_was), model.places.indices(unit))
  if places.len != places_was.len: return false
  for r in 0 ..< places.len:
    if not isSamePlace(was.places[places_was.a + r], unit_was.first, model.places[places.a + r],
        unit.first): return false
  let (converted_was, converted) = (was.converted.indices(unit_was),
      model.converted.indices(unit))
  if converted.len != converted_was.len: return false
  for r in 0 ..< converted.len:
    if not isSameConverted(was.converted[converted_was.a + r], unit_was.first,
        model.converted[converted.a + r], unit.first): return false
  true


func isDrawnSame(was: Model, unit_was: Unit, is_last_was: bool, model: Model, unit: Unit,
    is_last: bool): bool =
  ## jdice lo du'u le pixra be le pagbu `unit_was` pe `was` cu du le pixra be `unit` pe `model`
  ##     to `paragraphsShown` .e `#1489` toi
  ##   .i re pagbu cu ponse le mintu stuzi .e le mintu valsi .e le mintu linji .e le mintu stuzi be
  ##       lo nu le gerna cu sisti
  ##   .i ji'a re pagbu cu ponse le mintu stuzi be lo sumti .e le mintu brivla pe `converted`
  ##   .i se ki'u bo ti .e `isReadSame` cu tcidu ro da pe le se tcidu poi `columns` .e
  ##       `labeledRoot` cu tcidu ke'a
  ##   .i ki'u bo le selci'a be ro linji be re pagbu cu mintu
  ##   .i ku'i `columns` cu tcidu ji'a `OPENED` .e le klesi pe le se ciska
  ##   .i ti na tcidu ri ki'u lo nu ro dacti pe le pixra cu se cnino bu'u vo'a
  ##       to `carded` .e `redrawn` toi
  if unit.s != unit_was.s or unit.e != unit_was.e or is_last != is_last_was or
      was.is_placed != model.is_placed or
      unit.last - unit.first != unit_was.last - unit_was.first: return false
  if was.stopSeen(unit_was) != model.stopSeen(unit): return false
  if unit.last < unit.first: return true
  for r in 0 .. unit.last - unit.first:
    if not isSameWord(was.words[unit_was.first + r], unit.s, model.words[unit.first + r],
        unit.s): return false
  isReadSame(was, unit_was, model, unit)


func isSpanned(model: Model, unit: Unit, bars: Slice[int]): bool =
  ## jdice lo du'u pa linji pe `bars` cu pagbu `unit` .e pa drata pagbu
  ##   .i mu'a pa se sitna poi vasru so'o jufra cu pagbu ro pagbu pe ro jufra
  ##   .i `isDrawnSame` cu karbi lo linji poi cfari ne'i le pagbu po'o
  ##   .i se ki'u bo pa pagbu poi ponse pa drata linji cu se pixra za'u re'u
  for bar in bars:
    template reach: untyped = model.bars[bar]
    if reach.first < unit.first and reach.last >= unit.first or
        reach.first in unit.first .. unit.last and reach.last > unit.last: return true


func trees(model: Model, unit: Unit, bars: Slice[int]): seq[Unit] =
  ## le porsi be lo valsi pe ro tricu poi cfari ne'i le pagbu `unit` gi'e cmima `bars`
  ##   .i pa tricu cu du ro linji poi pa linji poi na se vasru cu vasru ke'a
  ##   .i `bars` cu du le linji pe le ju'agri
  ##   .i ki'u bo `indices` cu ka'e dunda ji'a lo linji pe le bavla'i ju'agri to `modelOld` toi
  for bar in bars:
    if model.bars[bar].parent < 0 and model.bars[bar].first in unit.first .. unit.last:
      result.add Unit(first: model.bars[bar].first, last: model.bars[bar].last)


func opened(model: Model, unit: Unit): Unit =
  ## le porsi pe `unit` .e ro valsi poi lidne `unit` ne'i le jufra to `sentenceFrom` toi
  ##   .i le krinu cu du lo nu le cmene be pa bridi cu jarco le klesi be le jufra
  ##   .i mu'a `question` cu cmene pa bridi pe pa jufra poi vasru zo xu
  Unit(first: model.sentenceFrom(unit.first), last: unit.last)


func treesKept(was: Model, unit_was: Unit, bars_was: Slice[int], model: Model, unit: Unit):
    seq[(int, int)] =
  ## le pu stuna'u .e le cnino stuna'u be ro linji pe ro tricu poi na cenba to `paragraphsShown` toi
  ##   .i ro tricu poi lidne le cenba .e ro tricu poi le cenba cu lidne ke'a cu mapti pa pu tricu
  ##   .i pa linji poi pagbu re porsi be lo valsi cu ka'e se jmina re roi
  ##   .i `bars_was` cu du ro linji pe le ju'agri pe `was`
  let
    olds = was.trees(unit_was, bars_was)
    news = model.trees(unit, model.bars.indices(unit))
  template isSame(n, m: int): bool =
    ## jdice lo du'u le pu tricu `n` du le cnino tricu `m`
    isReadSame(was, was.opened(olds[n]), model, model.opened(news[m]))
  var (head, tail) = (0, 0)
  while head < min(olds.len, news.len) and isSame(head, head): inc head
  while tail < min(olds.len, news.len) - head and
      isSame(olds.len - 1 - tail, news.len - 1 - tail): inc tail
  for n in 0..<news.len:
    if n >= head and n < news.len - tail: continue
    let
      from_was = was.bars.indices(olds[if n < head: n else: n - news.len + olds.len]).a
      bars = model.bars.indices(news[n])
    for r in 0..<bars.len: result.add (from_was + r, bars.a + r)


proc paragraphsShown(
    view: View, units_old: seq[Unit], added: seq[JsObject], ats, removed: seq[Counts],
    lists_old: JsObject
): bool =
  ## basti ro pagbu pe ro ju'agri pe `added` ne'i le pixra gi'e dunda `true` to `#1457D4 a` toi
  ##   .i `view.model` cu vasru ro ju'agri pe `added`
  ##   .i `units_old` cu pagbu le pu se tcidu
  ##   .i ro pagbu pe pa ju'agri pe `added` cu se basti ro cnino pagbu be ri
  ##   .i pa cnino pagbu poi mintu le stuzi be pa pu pagbu cu jgari le pu pixra to `staled` toi
  ##   .i ku'i pa cnino pagbu poi le pixra be ke'a cu du le pu pixra cu stali le pu pixra gi'e se
  ##       pixra no roi to `isDrawnSame` toi
  ##   .i pa cnino pagbu poi se viska gi'e basti pa pu pixra cu se pixra ca le ca pixra
  ##   .i ro drata cnino pagbu cu na se pixra
  ##   .i ro linji .e ro cmene pe ro pagbu poi se basti cu se vimcu
  ##   .i ba bo `unitsLoaded` cu pixra ro pagbu poi jibni le se viska ca lo bavla'i pixra
  ##   .i ro drata pagbu cu stali le dacti .e le cmene be vo'a
  ##   .i ku'i le stuna'u be ro valsi .e ro linji .e ro pagbu pe ri cu se muvdu
  ##   .i dunda `false` va'o lo nu `units_old` na mapti `view.model` gi'e cenba no da
  ##   .i ti sutra pluta ca ro pagbu be lo se spuda
  ##   .i le temci cu zenba ta'i le klani be ro pagbu .e ro linji to `indexSpliced` .e `units` toi
  ##   .i lo nu ciska le dacti cu zenba ta'i le klani be lo pagbu poi se pixra .e lo pagbu poi
  ##       muvdu po'o
  ##   .i ro liste pe ro pagbu cu cnino
  ##   .i ku'i ro liste pe ro linji cu cnino lo cmima pe `added` po'o
  template spread(items: untyped, fill: untyped) {.dirty.} =
    ## basti `fill` le cmima pe `items` bu'u le linji pe ro ju'agri pe `added`
    ##   .i pa liste poi le klani be ke'a na du le klani be lo pu linji cu se cenba no da
    if items.len == bars_old:
      for k in countdown(added.high, 0):
        items.splicedOver(ats_bars[k], removed_bars[k], newSeqWith(sizes_bars[k], fill))
  template keyMoved(key: untyped) {.dirty.} =
    ## muvdu le stuna'u pe le cuxna `key` ta'i ro ju'agri pe `added`
    ##   .i pa cuxna poi zvati pa ju'agri poi se basti cu se vimcu
    if key.isSome:
      let index = if key.get.is_word:
          key.get.index.moved(ats_words, removed_words, sizes_words)
        else: key.get.index.moved(ats_bars, removed_bars, sizes_bars)
      key = if index < 0: none(Key) else: some(Key(is_word: key.get.is_word, index: index))
  template modelOld: Model = lists_old.to(Model)
    ## le se tcidu pe le pu pixra pu lo nu `paragraphsMerged` cu basti ro ju'agri pe `added`
    ##   .i `cloned` cu fukpi le liste po'o gi'e na fukpi ro cmima be ri
    ##   .i ki'u bo ro cmima poi `added` na basti ke'a cu ponse le cnino stuna'u to `kept` toi
    ##   .i ro cmima poi se vimcu po'o cu ponse le pu stuna'u
    ##   .i va'o lo nu re ju'agri cu cenba ku `indices` cu ka'e dunda pa stuna'u poi dukse lo ka
    ##       barda
    ##   .i ki'u bo `isDrawnSame` cu dunda `false`
    ##   .i ki'u bo le pagbu cu se pixra
    ##   .i le se jdima cu du pa jgari poi se cirko gi'e na du pa pixra poi srera
  let
    units = view.model.units
    spans = added.mapIt((it.s.to(int), it.e.to(int)))
    counts = added.mapIt(it.model.toCounts)
    (ats_words, ats_bars) = (ats.mapIt(it.words), ats.mapIt(it.bars))
    (removed_words, removed_bars) = (removed.mapIt(it.words), removed.mapIt(it.bars))
    (sizes_words, sizes_bars) = (counts.mapIt(it.words), counts.mapIt(it.bars))
    bars_old = view.model.bars.len - sizes_bars.foldl(a + b, 0) + removed_bars.foldl(a + b, 0)
  var froms_bars = ats_bars  # le pamoi linji be ro ju'agri pe `added` ne'i le cnino liste
  for k in 1..ats_bars.high:
    let gap = ats_bars[k] - ats_bars[k-1] - removed_bars[k-1]
    froms_bars[k] = froms_bars[k-1] + sizes_bars[k-1] + gap

  # ro pagbu pe le pu se tcidu poi na zvati pa ju'agri pe `added` cu mapti pa pagbu pe `units`
  #   .i le mapti pagbu cu ponse le mintu stuzi .e le mintu klani be lo valsi
  #   .i le stuna'u be le pamoi valsi be ri cu muvdu ta'i le klani be lo valsi pe lo ju'agri
  #       poi lidne
  var
    lut_new_by_old = newSeqWith(units_old.len, -1)
    lut_old_by_new = newSeqWith(units.len, -1)
    lut_paragraph_by_old = newSeqWith(units_old.len, -1)
    lut_paragraph_by_new = newSeqWith(units.len, -1)
    (at_old, k_old, k_new) = (0, 0, 0)
  for j in 0..<units.len:
    lut_paragraph_by_new[j] = spans.paragraphAt(units[j], k_new)
    if lut_paragraph_by_new[j] >= 0: continue
    while at_old < units_old.len:
      lut_paragraph_by_old[at_old] = spans.paragraphAt(units_old[at_old], k_old)
      if lut_paragraph_by_old[at_old] < 0: break
      inc at_old
    if at_old >= units_old.len: return false
    let unit = units_old[at_old]
    if unit.s != units[j].s or unit.e != units[j].e or
        unit.last - unit.first != units[j].last - units[j].first or
        (unit.last >= unit.first and
        units[j].first != unit.first.moved(ats_words, removed_words, sizes_words)):
      return false
    (lut_new_by_old[at_old], lut_old_by_new[j]) = (j, at_old)
    inc at_old
  for rest in at_old..<units_old.len:
    lut_paragraph_by_old[rest] = spans.paragraphAt(units_old[rest], k_old)
    if lut_paragraph_by_old[rest] < 0: return false
  var
    lut_units_old_by_paragraph = newSeq[seq[int]](spans.len)
    lut_units_by_paragraph = newSeq[seq[int]](spans.len)
  for i, k in lut_paragraph_by_old:
    if k >= 0: lut_units_old_by_paragraph[k].add i
  for j, k in lut_paragraph_by_new:
    if k >= 0: lut_units_by_paragraph[k].add j
  for k in 0..<spans.len:
    if lut_units_old_by_paragraph[k].len == 0 or lut_units_by_paragraph[k].len == 0: return false

  # le ni clani .e le cuxna pe ro pagbu poi se basti cu se tcidu pu ro nu ciska
  #   .i ki'u bo le papri cu ganra pa roi po'o
  #   .i pa pagbu poi no pixra cu ka'e vasru le korbi to `#1561` toi
  #   .i ro cnino pagbu cu ponse pa pagbu be le ni clani be le ju'agri ta'i le klani be lo valsi
  #   .i pa pagbu poi jgari pa pu dacti cu ponse le ni clani be le dacti to `staled` toi
  var
    lut_height_by_paragraph = newSeq[float](spans.len)
    lut_weight_by_paragraph = newSeq[int](spans.len)
    lut_height_by_old = newSeq[float](units_old.len)
    is_drawn_old = newSeq[bool](units_old.len)
    keep = none((int, int, bool))
  let keep_whole = selectionOffsets()
  for k in 0..<spans.len:
    for i in lut_units_old_by_paragraph[k]:
      is_drawn_old[i] = not view.elements[i].hasClass("off")
      lut_height_by_old[i] = if is_drawn_old[i]: view.elements[i].rect.height.to(float)
        else: view.heights[i]
      lut_height_by_paragraph[k] += lut_height_by_old[i]
      if keep.isNone: keep = view.elements[i].caretIn
    for j in lut_units_by_paragraph[k]: lut_weight_by_paragraph[k] += units[j].weight

  # ro liste pe ro pagbu cu se cnino ta'i le stuna'u pe `units`
  #   .i ro pagbu poi muvdu cu ponse le cnino stuna'u be vo'a pu lo nu fendi lo girzu
  #   .i ki'u bo `unitsChunk` cu tcidu le cnino stuna'u ca lo nu `chunkSplit` cu fendi pa girzu
  #   .i `nimCopy` cu fukpi ro lo 5 pu liste to se tcidu ne'i le samtci pe `JS` toi
  #   .i le se jdima cu du lo nu le temci cu zenba ta'i le klani be ro pagbu .e ro linji be ri
  #   .i ku'i le papri cu fukpi ri pa roi ca pa nu basti po'o gi'e na fukpi ri ca ro pixra
  let
    elements_old = view.elements
    (is_loaded_old, is_built_old) = (view.is_loaded, view.is_built)
    rows_open_old = view.rows_open
    is_texts_old = view.texts.rest.len == bars_old and view.texts.chosen.len == bars_old and
        view.texts.places.len == bars_old and view.texts.spellings.len == bars_old
  var
    elements = newSeq[JsObject](units.len)
    heights = newSeq[float](units.len)
    is_loaded = newSeq[bool](units.len)
    is_built = newSeq[bool](units.len)
    rows_open = newSeq[seq[bool]](units.len)
  for j in 0..<units.len:
    let i = lut_old_by_new[j]
    if i < 0:
      let k = lut_paragraph_by_new[j]
      heights[j] = if lut_height_by_paragraph[k] > 0:
          lut_height_by_paragraph[k] * float(units[j].weight) / float(lut_weight_by_paragraph[k])
        else: HEIGHT_WORD * float(units[j].weight)
      continue
    elements[j] = elements_old[i]
    if i != j: elements[j].attribute("data-u", cstring($j))
    (heights[j], is_loaded[j], is_built[j]) = (view.heights[i], view.is_loaded[i], view.is_built[i])
    rows_open[j] = view.rows_open[i]
  view.lookups.indexSpliced(view.model, ats, removed, counts)
  view.units = units
  inc view.revision
  view.elements = elements
  view.heights = heights
  view.is_loaded = is_loaded
  view.is_built = is_built
  view.rows_open = rows_open

  # pa cnino pagbu poi ponse le stuzi be pa pu pagbu poi se pixra cu jgari le pu dacti
  #     to `staled` .e `#1489D7` toi
  #   .i ki'u bo le skami cu jarco no dacti poi vasru le selci'a po'o ca lo nu pixra
  #   .i ro drata cnino pagbu cu se basti lo dacti poi na se pixra to `placeheld` toi
  #   .i pa pu dacti poi se jgari cu stali bu'u le stuzi be vo'a
  #   .i ro drata cnino pagbu cu zvati ba le pagbu poi lidne ke'a
  #   .i ku'i le pamoi cu zvati pu le pamoi be lo pu pagbu
  #   .i ba bo `unitsLoaded` cu pixra ro pagbu poi jibni le se viska
  #   .i ku'i ro linji pe pa tricu poi na cenba cu stali le selci'a be vo'a to `treesKept` toi
  var
    is_kept = newSeq[bool](units_old.len)
    (placed, pairs) = (newSeq[int](), newSeq[(int, int)]())
    torn: seq[int]  # ro pagbu poi le dacti be ke'a na vasru le mulno selci'a to `isTextWhole` toi
    bars_kept: seq[(int, int)]  # le pu stuna'u .e le cnino stuna'u
    is_bar_kept = newSeq[bool](view.model.bars.len)
  template textsHeld(bars: untyped) =
    ## jmina ro cmima be `bars` `bars_kept` pa roi po'o
    ##   .i ki'u bo pa tricu mu'u pa se sitna cu ka'e pagbu re pagbu
    for bar in bars:
      if is_bar_kept[bar[1]]: continue
      is_bar_kept[bar[1]] = true
      bars_kept.add bar
  for k in 0..<spans.len:
    let olds = lut_units_old_by_paragraph[k]
    var (before, at) = (JsObject(nil), 0)
    for j in lut_units_by_paragraph[k]:
      while at < olds.len and units_old[olds[at]].s < units[j].s: inc at
      if at < olds.len and is_drawn_old[olds[at]] and units_old[olds[at]].s == units[j].s and
          units_old[olds[at]].e == units[j].e:
        let i = olds[at]
        is_kept[i] = true
        view.heights[j] = lut_height_by_old[i]
        if is_loaded_old[i] and is_texts_old and modelOld.isDrawnSame(units_old[i],
            i == units_old.high, view.model, units[j], j == units.high) and
            not modelOld.isSpanned(units_old[i], ats_bars[k] ..< ats_bars[k] + removed_bars[k]) and
            not view.model.isSpanned(units[j], froms_bars[k] ..< froms_bars[k] + sizes_bars[k]) and
            elements_old[i].isIntact(units[j]):
          view.elements[j] = elements_old[i]
          view.elements[j].attribute("data-u", cstring($j))  # `chunkSplit` cu tcidu le stuna'u
          pairs.add (i, j)
          let (bars_was, bars) = (modelOld.bars.indices(units_old[i]),
              view.model.bars.indices(units[j]))
          textsHeld(toSeq(0..<bars.len).mapIt((bars_was.a + it, bars.a + it)))
        else:
          view.staled(j, elements_old[i])
          if not elements_old[i].isTextWhole(units[j]): torn.add j
          if is_texts_old and units[j].last >= units[j].first and
              units_old[i].last >= units_old[i].first:
            textsHeld(modelOld.treesKept(units_old[i],
                ats_bars[k] ..< ats_bars[k] + removed_bars[k], view.model, units[j]))
      else:
        view.elements[j] = view.placeheld(j)
        if olds.anyIt(is_drawn_old[it]): placed.add j
        if before.isNil: elements_old[olds[0]].placedBefore(view.elements[j])
        else: before.followed(view.elements[j])
      before = view.elements[j]
    for i in olds:
      if not is_kept[i]: elements_old[i].removed
  view.chunksPruned

  # pa girzu poi binxo lo ka vasru so'i valsi cu se fendi to `chunkSplit` toi
  #   .i le romoi girzu cu se fendi pa moi
  #   .i ki'u bo le stuna'u be ro drata girzu poi se fendi cu stali
  var touched: seq[int]
  for k in 0..<spans.len:
    for j in lut_units_by_paragraph[k]:
      touched.add view.elements[j].parentNode.attributeInt("data-c")
  touched.sort(Descending)
  for n, c in touched:
    if n == 0 or c != touched[n-1]: view.chunkSplit(c)
  caretKept(keep)

  # ro valsi .e ro linji be ro pagbu poi muvdu cu ponse lo cnino stuna'u
  #   .i pa pagbu poi na se pixra cu vasru no stuna'u be lo valsi .a lo linji
  var (k, shift_words, shift_bars) = (0, 0, 0)
  for j in 0..<units.len:
    let i = lut_old_by_new[j]
    if i < 0: continue
    while k < spans.len and spans[k][1] <= units[j].s:
      shift_words += sizes_words[k] - removed_words[k]
      shift_bars += sizes_bars[k] - removed_bars[k]
      inc k
    if not view.is_loaded[j] or (shift_words == 0 and shift_bars == 0): continue
    view.elements[j].renumbered(shift_words, shift_bars)

  # ro pagbu poi stali le pixra cu ralte le selci'a .e le pagbu .e le cmene be ro linji be vo'a
  #   .i ki'u bo ri ponse ro ri ba lo nu le liste pe ro linji pe ro ju'agri cu se basti
  #   .i le linji pe le cmene be ro linji cu du li -1 va'o lo nu ri zvati no pagbu
  var
    lut_pair_by_old = newSeqWith(units_old.len, -1)
    texts_kept = initTexts(bars_kept.len)
    is_rooted_kept = newSeq[bool](bars_kept.len)  # ro linji poi le tricu be ke'a cu se ciska
    lines_kept = newSeq[seq[int]](pairs.len)
    fills_kept = newSeq[seq[Fill]](pairs.len)
    labels_kept = newSeq[seq[Label]](pairs.len)
    is_placed_old = newSeq[bool](bars_old)
    is_always_old = newSeq[bool](bars_old)
  for bar in view.bars_placed:
    if bar < bars_old: is_placed_old[bar] = true
  for bar in view.always:
    if bar < bars_old: is_always_old[bar] = true
  for n, (i, j) in pairs:
    lut_pair_by_old[i] = n
    for bar in modelOld.bars.indices(units_old[i]):
      lines_kept[n].add(if view.lut_unit_by_bar.len == bars_old and view.lut_unit_by_bar[bar] == i:
          view.lut_line_by_bar[bar] else: -1)
  for n, (bar_was, bar) in bars_kept:
    texts_kept.rest[n] = view.texts.rest[bar_was]
    texts_kept.chosen[n] = view.texts.chosen[bar_was]
    texts_kept.places[n] = view.texts.places[bar_was]
    texts_kept.spellings[n] = view.texts.spellings[bar_was]
    view.texts.spellings[bar_was] = none(Spelling)
    is_rooted_kept[n] = view.is_rooted.len == bars_old and
        view.is_rooted[bar_was - bar + view.lookups.lut_root_by_bar[bar]]
  for fill in view.fills:
    if lut_pair_by_old[fill.unit] >= 0: fills_kept[lut_pair_by_old[fill.unit]].add fill
  for label in view.labels:
    if lut_pair_by_old[label.unit] >= 0: labels_kept[lut_pair_by_old[label.unit]].add label
  view.fills.keepItIf(lut_pair_by_old[it.unit] < 0)
  view.labels.keepItIf(lut_pair_by_old[it.unit] < 0)

  # ro stuna'u be lo linji .e lo pagbu pe le pixra cu se muvdu
  #   .i ro liste pe ro linji cu se basti lo kunti cmima bu'u le linji pe ro ju'agri pe `added`
  #   .i pa liste poi le klani be ke'a na du le klani be lo linji cu se zbasu ba lo nu pilno
  #   .i ro linji .e ro cmene .e ro cuxna pe pa ju'agri poi se basti cu se vimcu
  if view.lut_unit_by_bar.len == bars_old:
    for bar in 0..<bars_old:
      if view.lut_unit_by_bar[bar] >= 0:
        view.lut_unit_by_bar[bar] = lut_new_by_old[view.lut_unit_by_bar[bar]]
  var (at_bar, shift) = (0, 0)
  for bar in 0..<view.texts.spellings.len:
    while at_bar < ats_bars.len and ats_bars[at_bar] <= bar:
      shift += sizes_bars[at_bar] - removed_bars[at_bar]
      inc at_bar
    if shift == 0 or view.texts.spellings[bar].isNone: continue
    var spelling = view.texts.spellings[bar].get
    for n in 0..<spelling.names.len:
      if spelling.names[n][1].isSome:
        spelling.names[n][1] = some(spelling.names[n][1].get + shift)
    view.texts.spellings[bar] = some(spelling)
  spread(view.texts.places, cstring(""))
  spread(view.texts.rest, cstring(""))
  spread(view.texts.chosen, cstring(""))
  spread(view.texts.spellings, none(Spelling))
  spread(view.is_rooted, false)
  spread(view.lut_unit_by_bar, -1)
  spread(view.lut_line_by_bar, -1)
  spread(view.lut_slot_by_bar, -1)
  for n in 0..<view.always.len:
    view.always[n] = view.always[n].moved(ats_bars, removed_bars, sizes_bars)
  view.always.keepItIf(it >= 0)
  for n in 0..<view.bars_placed.len:
    view.bars_placed[n] = view.bars_placed[n].moved(ats_bars, removed_bars, sizes_bars)
  view.bars_placed.keepItIf(it >= 0)
  for fill in view.fills:
    fill.bar = fill.bar.moved(ats_bars, removed_bars, sizes_bars)
    fill.unit = lut_new_by_old[fill.unit]
  view.fills.keepItIf(it.bar >= 0 and it.unit >= 0)
  view.labels.keepItIf(lut_new_by_old[it.unit] >= 0 and
      it.bar.moved(ats_bars, removed_bars, sizes_bars) >= 0)
  for label in view.labels:
    label.bar = label.bar.moved(ats_bars, removed_bars, sizes_bars)
    label.unit = lut_new_by_old[label.unit]

  # pa pagbu poi le pixra be ke'a cu du le pu pixra cu stali le pu pixra to `isDrawnSame` toi
  #   .i ri ponse lo cnino stuna'u be ro valsi .e ro linji be vo'a gi'e se pixra no roi
  #   .i le selci'a be ro linji be ri cu se fukpi gi'e se zbasu no roi
  for n, (i, j) in pairs:
    let
      element = view.elements[j]
      bars = view.model.bars.indices(units[j])
      (shift_word, shift_bar) = (units[j].first - units_old[i].first,
          bars.a - modelOld.bars.indices(units_old[i]).a)
    if shift_word != 0 or shift_bar != 0: element.renumbered(shift_word, shift_bar)
    (view.is_loaded[j], view.is_built[j], view.rows_open[j]) = (true, is_built_old[i],
        rows_open_old[i])
    for r in 0 ..< bars.len:
      let bar = bars.a + r
      if is_placed_old[bar - shift_bar]: view.bars_placed.add bar
      if lines_kept[n][r] >= 0 and view.lut_unit_by_bar.len == view.model.bars.len:
        (view.lut_unit_by_bar[bar], view.lut_line_by_bar[bar]) = (j, lines_kept[n][r])
    for fill in fills_kept[n]:
      (fill.bar, fill.unit) = (fill.bar + shift_bar, j)
      view.fills.add fill
    for label in labels_kept[n]:
      (label.bar, label.unit) = (label.bar + shift_bar, j)
      view.labels.add label
  for n, (bar_was, bar) in bars_kept:
    if view.is_rooted.len != view.model.bars.len or not is_rooted_kept[n]: continue
    if view.model.bars[bar].parent < 0: view.is_rooted[bar] = true
    view.texts.rest[bar] = texts_kept.rest[n]
    view.texts.chosen[bar] = texts_kept.chosen[n]
    view.texts.places[bar] = texts_kept.places[n]
    view.texts.spellings[bar] = texts_kept.spellings[n]
    if is_always_old[bar_was]: view.always.add bar
    if view.texts.spellings[bar].isNone or bar == bar_was: continue
    for name in view.texts.spellings[bar].get.names.mitems:
      if name[1].isSome: name[1] = some(name[1].get + bar - bar_was)
  keyMoved(view.clicked)
  keyMoved(view.hovered)
  keyMoved(view.key_named)
  view.namesRebuilt

  # ro cnino pagbu poi se viska gi'e basti pa pu pixra cu se pixra ca le ca pixra to `#1489D7` toi
  #   .i ki'u bo le skami cu jarco no dacti poi vasru le selci'a po'o ca lo nu pixra
  #   .i ro pagbu poi jgari pa pu dacti cu denpa `unitsLoaded` ki'u lo nu ri na kunti
  #   .i le papri cu tcidu le stuzi be ro pagbu pu lo nu pixra ri
  #   .i ki'u bo le skami cu ganra ro dacti pa roi po'o
  #   .i le se jdima cu du lo nu le temci be le gunka cu zenba ta'i le klani be ro pagbu poi se
  #       viska gi'e cenba le stuzi to se merli ne'i `PROVENANCE.md` toi
  #   .i pa nu ciska ne'i le midju be pa ju'agri cu cenba le stuzi be ro pagbu poi zvati ba ri
  let height = heightView()
  var shown: seq[int]
  for j in placed:
    let r = view.elements[j].rect
    if r.bottom.to(float) > 0 and r.top.to(float) < height: shown.add j
  for j in shown: view.loaded(j)

  # pa pagbu poi le dacti be ke'a na vasru le mulno selci'a cu se pixra ca le ca gunka
  #     to `mended` toi
  #   .i le korbi cu klama le stuzi be vo'a ba lo nu ro dacti cu vasru le mulno selci'a
  #   .i ji'a pa pagbu pe pa drata ju'agri cu se pixra va'o lo nu le stuzi poi le gerna cu sisti
  #       bu'u ke'a cu cenba
  #   .i ki'u bo `added` cu ka'e vasru pa pagbu po'o be pa pu ju'agri
  for j in 0..<units.len:
    let i = lut_old_by_new[j]
    if j notin torn and (view.isTorn(j) or (i >= 0 and view.is_loaded[j] and
        modelOld.stopSeen(units_old[i]) != view.model.stopSeen(units[j]))): torn.add j
  for j in torn:
    if view.mended(j): shown.add j
  if torn.len > 0: caretKept(keep_whole)
  if shown.len > 0: view.shownUnits(shown)

  # ro pagbu poi jgari pa pu dacti gi'a jibni le se viska cu se pixra to `unitsLoaded` toi
  #   .i le papri cu pixra pa ri po'o ca ro pixra
  #   .i ki'u bo pa nu ciska cu na rinka lo nu pa pagbu poi se viska cu claxu lo linji ca pa pixra
  #   .i le pamoi be ri cu se pixra ca le bavla'i pixra
  #   .i ki'u bo le gunka be pa kunti lerfu cu pixra no pagbu poi jgari to `#1489` toi
  #   .i le se jdima cu du lo nu le valsi cu se skari ba pa pixra
  view.loadAsked

  # le karda .e le tricu cu jarco le cnino stuna'u
  view.highlighted(if view.hovered.isSome: view.hovered else: view.clicked)
  true


proc observed(target: JsObject, handler: proc()): JsObject
    {.importjs:
  "(window.ResizeObserver ? (function(o) { o.observe(#); return o; " &
  "})(new ResizeObserver(#)) : null)".}
  ## jitro `handler` ca lo nu le ni ganra be `target` cu cenba
proc unobserved(observer: JsObject) {.importjs: "(function(o) { if (o) o.disconnect(); })(#)".}
  ## sisti lo nu jitro


proc renamed(view: View) =
  ## vimcu ro cmene gi'e punji ro cmene poi jibni le se viska
  view.reset
  view.namedAnew


proc viewed(host: JsObject, model: Model, kept: View = nil): View =
  ## pixra le se tcidu ne'i `host` gi'e jitro lo nu le prenu cu cuxna
  ##   .i le papri cu pixra ro pagbu poi jibni le se viska po'o to `#1277` toi
  ##   .i pa pagbu poi darno cu se basti pa dacti poi vasru le selci'a be ri po'o
  ##   .i pa pagbu cu ponse le ni clani be pa pagbu pe `kept` poi ponse le mintu selci'a
  ##   .i se ki'u bo pa nu cenba pa valsi cu muvdu no drata pagbu
  let
    units = model.units
    view = View(box: spanned("div", "flow named anim"), model: model, lookups: model.indexed,
        texts: initTexts(model.bars.len), is_rooted: newSeq[bool](model.bars.len), units: units,
        is_always: newSeq[bool](model.bars.len), is_named: newSeq[bool](model.bars.len),
        elements: newSeq[JsObject](units.len), heights: newSeq[float](units.len),
        is_loaded: newSeq[bool](units.len), is_built: newSeq[bool](units.len),
        rows_open: newSeq[seq[bool]](units.len))

  # pa pagbu poi le selci'a be ke'a na cenba cu ponse le ni clani pe le pu pixra
  #   .i se ki'u bo pa nu danre pa batke cu muvdu no drata pagbu
  #   .i `initHeights` cu ckiku ta'i `JavaScript` to `#1457D1` toi
  #   .i se ki'u bo no selci'a cu se fukpi fi `Nim`
  #   .i no lerfu cu se ckiku ta'i `Nim`
  var is_guessed = newSeq[bool](units.len)
  let heights = initHeights()
  if not kept.isNil:
    for u in 0..<kept.units.len:
      heights.heightSet(kept.model.text.slice(kept.units[u].s, kept.units[u].e),
          if kept.is_loaded[u]: kept.elements[u].rect.height.to(float) else: kept.heights[u])
  for u in 0..<units.len:
    let height = heights.heightKept(model.text.slice(units[u].s, units[u].e))
    is_guessed[u] = height.isUndefined
    view.heights[u] = if is_guessed[u]: HEIGHT_WORD * float(units[u].weight)
      else: height.to(float)

  # le papri cu pixra ro pagbu poi zvati le se viska .e le jibni be ri to `SCREENS_LOADED` toi
  #   .i ro drata pagbu cu se basti pa dacti poi vasru le selci'a be ri po'o
  #   .i ro pagbu poi jibni cu se ciska pu lo nu pixra ki'u lo nu le cmene cu galfi le ni gapru
  let height_view = heightView()
  var
    top = host.rect.top.to(float)
    is_near = newSeq[bool](units.len)
  for u in 0..<units.len:
    is_near[u] = top + view.heights[u] > -height_view * float(SCREENS_LOADED) and
        top < height_view * float(1 + SCREENS_LOADED)
    if is_near[u]: view.labeled(u)
    top += view.heights[u]
  (view.chunks, view.chunks_flipped) = (newSeq[JsObject](), newSeq[JsObject]())
  var (starts, words_chunk) = (newSeq[int](), 0)  # le pamoi pagbu .e le klani be lo valsi
  for u in 0..<units.len:
    view.elements[u] = if is_near[u]:
        model.columns(view.lookups.chains, view.texts, units[u], u, u == units.high)
      else: view.placeheld(u)
    if is_near[u]: view.rowsBuilt(u, view.elements[u])
    view.is_loaded[u] = is_near[u]
    if starts.len == 0 or words_chunk + units[u].weight > WORDS_CHUNK:
      view.chunks.add chunked(view.chunks.len)
      view.box.append view.chunks[^1]
      starts.add u
      words_chunk = 0
    words_chunk += units[u].weight
    view.chunks[^1].append view.elements[u]
  view.is_chunk_near = newSeq[bool](view.chunks.len)
  host.replaced view.box

  # le ni clani be ro cnino pagbu poi darno cu se jdice le ni clani be ro valsi poi se pixra
  var (words, height) = (0, 0.0)
  for u in 0..<units.len:
    if not view.is_loaded[u] or not is_guessed[u]: continue
    words += units[u].weight
    height += view.elements[u].rect.height.to(float)
  if words > 0:
    for u in 0..<units.len:
      if view.is_loaded[u] or not is_guessed[u]: continue
      view.heights[u] = height / float(words) * float(units[u].weight)
      view.elements[u].styled("height", cstring($view.heights[u] & "px"))

  # pa girzu poi darno le se viska pe `SCREENS_KEPT` cu fendi le nu ganra .e le nu pixra
  #   .i le ni clani be ri cu du le ni clani be ro pagbu be ri to `farSet` toi
  var top_chunk = host.rect.top.to(float)
  for c in 0..<view.chunks.len:
    var height = 0.0
    for u in starts[c] ..< (if c < starts.high: starts[c+1] else: units.len):
      height += (if view.is_loaded[u]: view.elements[u].rect.height.to(float) else: view.heights[u])
    view.is_chunk_near[c] = top_chunk + height > -height_view * float(SCREENS_KEPT) and
        top_chunk < height_view * float(1 + SCREENS_KEPT)
    if not view.is_chunk_near[c]:
      view.chunks[c].styled("contain-intrinsic-size", cstring("auto " & $height & "px"))
      view.chunks[c].toggled("far", true)
    top_chunk += height

  # le papri cu jitro ro girzu po'o gi'e jitro no pagbu to `WORDS_CHUNK` toi
  #   .i pa girzu poi klama le se viska pe `SCREENS_KEPT` cu binxo lo ka jibni
  #   .i ba bo `unitsLoaded` cu pixra ro pagbu be ri poi jibni le se viska pe `SCREENS_LOADED`
  #   .i ji'a ri vimcu ro pagbu poi darno
  #   .i pa girzu poi binxo lo ka darno cu vimcu ro pagbu be vo'a poi se pixra to `unitsLoaded` toi
  #   .i ki'u bo pa nu muvdu le papri poi zmadu `SCREENS_KEPT` cu vimcu ro pagbu poi darno
  #   .i ti ciska le ni jibni po'o gi'e galfi no dacti
  view.watcher = intersections(proc(entries: JsObject) =
    for entry in entries.to(seq[JsObject]):
      let c = entry.target.attributeInt("data-c")
      if c >= view.chunks.len or entry.target != view.chunks[c]: continue
      let is_near = entry.isIntersecting.to(bool)
      if is_near == view.is_chunk_near[c]: continue
      view.is_chunk_near[c] = is_near
      view.chunks_flipped.add view.chunks[c]
    view.loadAsked, cstring($(100 * SCREENS_KEPT) & "% 0px"))
  for chunk in view.chunks: view.watcher.watched(chunk)
  # pa nu fasnu poi le pevycpu cu stali bu'u ke'a cu cenba no da ca lo nu le papri cu muvdu kei .a
  #     lo nu le prenu cu ciska
  #   .i ku'i pa nu muvdu le pevycpu cu cuxna le valsi
  proc pointed(event: JsObject) =
    let node = event.chosenNode
    if node.isNull: return
    let key = some(node.toKey)
    if key == view.hovered: return
    view.hovered = key
    view.highlighted(key)
  view.box.listened("pointerover", Work.Pointing, proc(event: JsObject) =
    if event.isTouch: return
    let is_held = IS_SCROLLED or IS_QUIET
    if event.tracked or not is_held: event.pointed)
  view.box.listened("pointermove", Work.Pointing, proc(event: JsObject) =
    if event.isTouch: return
    let is_held = IS_SCROLLED or IS_QUIET
    if event.tracked and is_held: event.pointed)
  view.box.listened("pointerleave", Work.Pointing, proc(event: JsObject) =
    if event.isTouch: return
    view.hovered = none(Key)
    view.highlighted(view.clicked))
  view.box.listened("click", Work.Pointing, proc(event: JsObject) =
    let node = event.chosenNode
    if node.isNull: return
    let key = some(node.toKey)
    STACK.setLen 0
    view.clicked = if key == view.clicked: none(Key) else: key
    if not host.hasClass("no-bars"): view.namedReached(view.clicked)
    view.highlighted(if view.hovered.isSome: view.hovered else: view.clicked)
    if view.clicked.isSome: view.revealed(view.clicked.get))
  view.picked = proc(key: Key) =
    view.loaded(view.unitAt(if key.is_word: key.index else: view.model.bars[key.index].first))
    view.hovered = none(Key)
    view.clicked = some(key)
    if not host.hasClass("no-bars"): view.namedReached(view.clicked)
    view.highlighted(view.clicked)
    view.revealed(key)
  view.width = int(view.box.rect.width.to(float))
  # le cmene cu se pixra ca le bavla'i nu pixra
  #   .i ki'u bo le nu jitro cu cenba no ni ganra gi'e na rinka pa srera pe `ResizeObserver`
  view.observer = view.box.observed(proc() =
    unframed(view.raf_width)
    view.raf_width = framed(Work.Drawing, proc() =
      let width = int(view.box.rect.width.to(float))
      if width != view.width:
        view.width = width
        view.renamed))
  view.carded(none(Key))
  view.namedAnew
  view



#[ ni'o ni'o ni'o le stuzi be lo nu ciska ]#

type  # lo klesi pe lo nu cenba le selci'a
  Point = (JsObject, int)  ## pa stuzi pe le papri
  Edit = object  ## pa nu cenba le selci'a
    text: cstring
    a: int
    f: int
    key: cstring  ## le vreji poi ralte le selci'a to `KEPT_KEY` toi
  Kept = object  ## pa se ciska be le prenu poi le samtci cu ralte ke'a to `#1561` toi
    key: cstring  ## le cmene be le vreji
    text: cstring
    time: float  ## le temci be le romoi nu cenba le selci'a to `ms` toi
    caret: int  ## le stuzi be le korbi

var  # lo selra'e pe le se ciska
  EDITOR: JsObject  ## le stuzi be lo nu ciska
  CURRENT: Model  ## le se tcidu pe le selci'a poi ca zvati
  DRAWING: View  ## le pixra pe le se tcidu
  UNDO: seq[Edit]
  REDO: seq[Edit]
  KEPT_KEY: cstring = ""
    ## le cmene be le vreji poi ralte le ca selci'a to `#1561` toi
    ##   .i ri kunti va'o lo nu le prenu na pu ciska le ca selci'a mu'u lo nu pa mupli cu zvati
  KEPT_TEXT: cstring = ""  ## le selci'a poi le papri pu romoi tcidu ja ciska ke'a bu'u `KEPT_KEY`
  IS_KEEP_PENDING = false  ## le ca selci'a cu denpa lo nu le samtci cu ralte ri
  TEXTS_LISTED: seq[Kept]
    ## ro se ciska poi le samtci cu ralte ke'a
    ##   .i ri cenba ca lo nu le liste cu kalri po'o
    ##   .i se ki'u bo pa nu sisku cu tcidu no vreji
  IS_UNKEPT_SAID = false  ## le papri pu cusku lo nu le samtci na ralte lo se ciska
  TIMER_KEPT = 0  ## le nu ralte le ca selci'a poi denpa
  TEXTS_GIVEN: seq[cstring]
    ## ro mupli .e ro selfi'i ta'i le porsi be lo batke ne'i `#samples`
    ##   .i le samtci cu ralte no ri ki'u lo nu le papri cu ralte ri
  LAST_TYPE: cstring = ""  ## le klesi be le romoi nu cenba
  LAST_AT = -1  ## le stuzi poi le romoi nu cenba cu fanmo bu'u ke'a
  LAST_TIME = 0.0
  IS_COMPOSING = false  ## lo nu basti cu ca'o fasnu
  COMPOSED: Option[(int, int)]  ## le cuxna ca lo nu le nu basti cu cfari
  GOAL_X = -1.0  ## le stuzi pe le korbi ca lo nu le cuxna cu muvdu gapru ja cnita
  GOAL_AT = -1  ## le stuzi poi le romoi nu muvdu gapru ja cnita cu punji le cuxna bu'u ke'a
  RAF_REVEAL = 0  ## le nu pixra poi le nu muvdu le valsi fi lo gapru be le karda cu denpa ke'a
  RAF_FOLLOWED = 0  ## le nu pixra poi le karda cu denpa ke'a pu lo nu selkansa le korbi
  CARET_KEPT = -1
    ## le stuzi pe le korbi ca le romoi nu le korbi cu zvati le selci'a
    ##   .i pa nu samcu'a pa batke cu muvdu le korbi fi lo bartu be le selci'a
    ##   .i ki'u bo le tricu cu pilno le stuzi
  ANCHOR_KEPT = -1  ## le drata fanmo be le cuxna ca le mintu temci
  ANSWERS = 0  ## lo klani be lo se tcidu poi mulno gi'e se dunda le gunka
  PARTS = 0  ## lo klani be lo pagbu be lo se tcidu poi le gunka cu dunda ke'a to `#1430` toi
  PART_FIRST = (-1, Model())
    ## le klani be lo ju'agri be'o .e le pamoi pagbu be le se spuda be le romoi nu cpedu
    ##   .i li -1 va'o lo nu le gunka na pu dunda pa pagbu
  VIEW_ASKED = 0..0  ## le stuzi poi se viska ca le romoi nu cpedu ta'i `UTF-16`
  IS_VIEW_PENDING = false  ## le papri cu denpa pa pixra pu lo nu benji le stuzi poi se viska
  WORKER: JsObject  ## le gunka to `null` va'o lo nu le papri cu ponse no gunka toi
  IS_BUSY = false
  WANTED: cstring  ## le selci'a poi le papri cu cpedu lo nu tcidu ke'a
  IS_WANTED = false
  ASKED = 0
  TIMER = 0
  TEXT_ASKED: cstring  ## le selci'a pe le nu tcidu pe `ASKED` to `sent` toi
  IS_STRUCTURED_ASKED = false  ## le nu tcidu pe `ASKED` cu ciska ji'a le selci'a be fi `NIF`
  JOB_TAKEN = -1  ## le nu tcidu poi `JOB_PARAGRAPHS` cu vasru le ju'agri poi ke'a pu benji
  JOB_PARAGRAPHS: seq[JsObject]
    ## ro ju'agri poi le nu tcidu pe `JOB_TAKEN` pu benji ke'a ta'i le porsi pe le selci'a
    ##   .i ro ju'agri cu vasru le se tcidu be ri .e le linji be fi `NIF` .e `s` .e `e`
  JOB_WAITING = 0  ## le klani be lo ju'agri poi denpa ba le romoi pagbu pe `JOB_TAKEN`
  IS_JOB_PENDING = false
    ## pa pagbu pe `JOB_TAKEN` cu denpa lo nu le nu ciska cu sisti to `drawnPending` toi
    ##   .i se ki'u bo `jobShown` cu jmina ro ju'agri pe `JOB_PARAGRAPHS` le pixra


proc openingUnit(unit: JsObject): int = unit.start.to(int)
  ## le stuzi pe le pamoi lerfu be pa pagbu ne'i le selci'a


proc opening*(host: JsObject): int =
  ## le stuzi pe le pamoi lerfu pe pa stuzi ne'i le selci'a
  ##   .i `data-s` cu kancu bu'u le krasi be le pagbu
  ##   .i ki'u bo pa nu ciska cu cenba `data-s` pe le pagbu be le korbi po'o to `#1489` toi
  ##   .i le krasi be pa pagbu cu ckaji le dacti be ri gi'e na se ciska le papri
  host.closest(".unit").openingUnit + host.attributeInt("data-s")


proc unitOpened(offset: int): int =
  ## le stuna'u be le romoi pagbu poi cfari pu `offset` gi'a cfari bu'u ri
  ##   .i lo nu fendi le liste re roi cu sisku
  ##   .i ro pagbu cu se porsi ta'i le krasi be ri
  var b = DRAWING.elements.high
  while result < b:
    let middle = (result + b + 1) div 2
    if DRAWING.elements[middle].openingUnit <= offset: result = middle else: b = middle - 1


proc unitTouched(offset: int): int =
  ## le stuna'u be le pamoi pagbu poi pencu `offset`
  ##   .i pa pagbu poi fanmo bu'u le krasi be le bavla'i pagbu cu pencu ri
  result = unitOpened(offset)
  while result > 0 and DRAWING.elements[result].openingUnit == offset: dec result


proc hostsNear(offset: int): seq[JsObject] =
  ## ro stuzi pe lo selci'a pe ro pagbu poi pencu `offset` ta'i le porsi
  ##   .i se ki'u ti lo nu cuxna cu tcidu no drata pagbu to `#1489` toi
  for u in unitTouched(offset)..unitOpened(offset): result.add DRAWING.elements[u].hosts


proc compared(node: JsObject, offset: int, host: JsObject): int {.importjs:
  "(function(n, o, h) { var r = document.createRange(); r.setStart(n, o); " &
  "return r.comparePoint(h, 0); })(#, #, #)".}
  ## jdice lo du'u `host` cu zvati ba pa stuzi pe le papri


proc toOffset*(node: JsObject, at: int): int =
  ## le stuzi pe le selci'a pe pa stuzi pe le papri
  let own = (if node.nodeType.to(int) == 3: node.parentElement else: node).closest("[data-s]")
  if not own.isNull and EDITOR.contains(own).to(bool):
    if node.nodeType.to(int) == 3: return own.opening + min(at, node.length.to(int))
    return if at == 0: own.opening else: own.opening + own.size
  if DRAWING.isNil: return CURRENT.text.lengthUnits

  # le pamoi stuzi poi zvati ba le stuzi pe le papri cu dunda le se spuda
  #   .i ri zvati le pagbu poi vasru le stuzi .a le bavla'i pagbu
  var (a, b) = (0, DRAWING.elements.len)
  while a < b:
    let middle = (a + b) div 2
    if compared(node, at, DRAWING.elements[middle]) >= 0: b = middle else: a = middle + 1
  for u in max(0, a - 1)..<DRAWING.elements.len:
    for host in DRAWING.elements[u].hosts:
      if compared(node, at, host) >= 0: return host.opening
  CURRENT.text.lengthUnits


proc textAt(host: JsObject, k: int): Point =
  ## pa stuzi pe le selci'a pe pa stuzi
  let text = host.firstChild
  if not text.isNull and text.nodeType.to(int) == 3: (text, min(k, text.length.to(int)))
  else: (host, 0)


proc childIndex(node: JsObject): int {.importjs:
  "(function(n) { return Array.prototype.indexOf.call(n.parentNode.childNodes, n); })(#)".}
  ## le stuna'u pe pa dacti ne'i le mamta


proc toPoint*(offset: int, is_early = false): Point =
  ## pa stuzi pe le papri poi le stuzi pe le selci'a cu sinxa ke'a
  ##   .i le cuxna cu stali le valsi poi ri ciska ke'a
  ##   .i va'o lo nu `is_early` cu jetnu kei le cuxna cu zvati le krasi be le bavla'i stuzi
  if DRAWING.isNil: return (EDITOR, 0)
  let hosts = hostsNear(offset)
  var first: JsObject = nil
  for n, host in hosts:
    let s = host.opening
    if host.isBreak:
      if offset != s + 1: continue
      if n + 1 < hosts.len and not hosts[n + 1].isBreak and
          hosts[n + 1].opening == offset and hosts[n + 1].size > 0:
        return hosts[n + 1].textAt(0)
      return (host.parentNode, host.childIndex + 1)
    let length = host.size
    var is_next_start = false
    if is_early and offset == s + length:
      for later in hosts[n + 1 .. ^1]:
        if not later.isBreak and later.opening == offset: is_next_start = true
    if s < offset and offset <= s + length and not is_next_start: return host.textAt(offset - s)
    if s == offset and first.isNil: first = host
  if not first.isNil: return first.textAt(0)
  let flow = EDITOR.query(".flow")
  ((if flow.isNull: EDITOR else: flow), 0)


proc selectionOffsets*(): Option[(int, int, bool)] =
  ## le stuzi pe le selci'a pe le cuxna ge'u .e lo du'u le cuxna cu zvati le krasi be pa stuzi
  let sel = selection()
  if sel.rangeCount.to(int) == 0 or not EDITOR.contains(sel.anchorNode).to(bool) or
      not EDITOR.contains(sel.focusNode).to(bool): return none((int, int, bool))
  let
    f = toOffset(sel.focusNode, sel.focusOffset.to(int))
    a = if sel.isCollapsed.to(bool): f else: toOffset(sel.anchorNode, sel.anchorOffset.to(int))
  some((a, f, sel.focusNode.nodeType.to(int) == 3 and sel.focusOffset.to(int) == 0))


proc selected*(a, f: int, is_early = false) =
  ## punji le cuxna fi lo stuzi pe le selci'a
  let
    (an, ao) = toPoint(a, is_early and a == f)
    (fn, fo) = if a == f: (an, ao) else: toPoint(f, is_early)
  selection().setBaseAndExtent(an, ao, fn, fo)



#[ ni'o ni'o ni'o lo nu muvdu le cuxna ]#

const  # lo stodi pe lo nu muvdu le cuxna
  TOLERANCE_ROW = 6.0  ## le traji ni re lerfu be pa linji cu na dunli le gapru to `px` toi
  UNIT_LINE = 10  ## le lerfu poi fanmo pa linji be le selci'a ta'i `UTF-16`
  MARGIN_CARET_ABOVE = 72.0  ## le traji cmalu ni le linji pe le korbi cu darno le gapru
  MARGIN_CARET_BELOW = 160.0
    ## le traji cmalu ni le linji pe le korbi cu darno le dizlo be le se viska to `px` toi
    ##   .i ro linji be le jufra cu jarco le cnita be le linji pe le korbi


type  # lo stuzi .e lo linji poi le cuxna ka'e zvati ke'a
  Place = object  ## pa stuzi pe le cuxna
    offset: int
    node: JsObject
    at: int
  RowBox = object  ## pa pagbu be pa stuzi pe lo selci'a poi zvati pa linji
    host: JsObject
    left, right: float
  RowText = object  ## pa linji be lo selci'a poi se viska
    top: float
    boxes: seq[RowBox]


proc rows(u: int): seq[RowText] =
  ## ro linji be lo selci'a pe le pagbu `u` ta'i le porsi
  ##   .i ro pagbu cu cfari pa cnino linji
  ##   .i ti sutra pluta ca ro batke poi muvdu fi pa linji
  ##   .i le temci cu zenba ta'i le klani be lo stuzi pe le pagbu po'o to `#1489` toi
  let hosts = DRAWING.elements[u].hosts
  proc boxed(rows: var seq[RowText], host, rect: JsObject) =
    let (top, box) = (rect.top.to(float),
        RowBox(host: host, left: rect.left.to(float), right: rect.right.to(float)))
    if rows.len > 0 and abs(top - rows[^1].top) < TOLERANCE_ROW: rows[^1].boxes.add box
    else: rows.add RowText(top: top, boxes: @[box])
  for n, host in hosts:
    if not host.isBreak:
      if host.size == 0: result.boxed(host, host.rect)
      else:
        for rect in host.boxes: result.boxed(host, rect)
      continue
    # le stuzi poi zvati ba pa linji fanmo cu du le krasi be le bavla'i selci'a
    let next = if n + 1 < hosts.len: hosts[n + 1]
      elif u < DRAWING.elements.high: DRAWING.elements[u + 1].query("[data-s]")
      else: nil
    if next.isNil or next.isNull or next.isBreak:
      result.boxed(host, rectAt(host.parentNode, host.childIndex + 1))


proc places(host: JsObject, top: float): seq[(Place, float)] =
  ## ro stuzi poi zvati `host` .e le linji poi le gapru be ke'a cu du `top` ku'o .e le zunle be ri
  ##   .i pa stuzi pe lo selci'a cu ka'e vasru so'i linji
  ##   .i ti sisku le pamoi lerfu be le linji ta'i lo nu fendi re roi
  ##   .i ki'u bo ro lerfu cu se porsi ta'i lo linji ne'i ro bangu
  if host.isBreak:
    let at = host.childIndex + 1
    return @[(Place(offset: host.opening + 1, node: host.parentNode, at: at),
        rectAt(host.parentNode, at).left.to(float))]
  let (s, text) = (host.opening, host.firstChild)
  if text.isNull or text.nodeType.to(int) != 3:
    return @[(Place(offset: s, node: host, at: 0), host.rect.left.to(float))]
  let length = text.length.to(int)
  var (a, b) = (0, length)
  while a < b:
    let middle = (a + b) div 2
    if rectAt(text, middle).top.to(float) <= top - TOLERANCE_ROW: a = middle + 1 else: b = middle
  for k in a..length:
    let rect = rectAt(text, k)
    if rect.top.to(float) >= top + TOLERANCE_ROW: break
    result.add (Place(offset: s + k, node: text, at: k), rect.left.to(float))


proc nearest(row: RowText, x: float): Option[Place] =
  ## le stuzi pe `row` poi traji lo ka jibni `x`
  ##   .i ti tcidu ro lerfu pe le traji jibni stuzi po'o
  template distance(box: RowBox): float = max(max(box.left - x, x - box.right), 0.0)
  var (least, best) = (Inf, Inf)
  for box in row.boxes: least = min(least, box.distance)
  for box in row.boxes:
    if box.distance > least: continue
    for (place, left) in box.host.places(row.top):
      if abs(left - x) < best: (result, best) = (some(place), abs(left - x))


proc edge(row: RowText, is_end: bool): Option[Place] =
  ## le pamoi stuzi pe `row` .a le romoi stuzi va'o lo nu `is_end` jetnu
  for k in 0..<row.boxes.len:
    let places = row.boxes[if is_end: row.boxes.high - k else: k].host.places(row.top)
    if places.len > 0: return some(places[if is_end: places.high else: 0][0])


proc rowBeyond(rows: seq[RowText], u, k: int, is_down: bool): Option[RowText] =
  ## le linji poi bavla'i ja prula'i le linji `k` pe le pagbu `u`
  let step = if is_down: 1 else: -1
  if k + step in 0..rows.high: return some(rows[k + step])
  var next = u + step
  while next in 0..DRAWING.elements.high:
    let rows_next = rows(next)
    if rows_next.len > 0: return some(rows_next[if is_down: 0 else: rows_next.high])
    next += step


proc placeAt(offset: int, is_last: bool): Place =
  ## le pamoi stuzi poi du `offset` .a le romoi stuzi va'o lo nu `is_last` jetnu
  ##   .i le fanmo be pa valsi .e le krasi be le bavla'i valsi cu ka'e du pa `offset`
  let hosts = hostsNear(offset)
  var found = none(Place)
  for n, host in hosts:
    let s = host.opening
    var place = Place(offset: offset)
    if host.isBreak:
      if s + 1 != offset or (n + 1 < hosts.len and not hosts[n + 1].isBreak): continue
      (place.node, place.at) = (host.parentNode, host.childIndex + 1)
    elif offset < s or offset > s + host.size: continue
    else: (place.node, place.at) = host.textAt(offset - s)
    if found.isNone or is_last: found = some(place)
  if found.isSome: return found.get
  let (node, at) = toPoint(offset)
  Place(offset: offset, node: node, at: at)


proc viewFoot(): float =
  ## le dizlo be le se viska poi no da gapru ke'a
  ##   .i le tricu cu gapru le dizlo be le papri ca lo nu ri se jarco to `#1561` toi
  ##   .i ji'a le karda cu gapru le dizlo be le papri ne'i lo cmalu skami
  result = viewBottom()
  if IS_STRUCTURE and not byId("structure").isNull:
    result = min(result, byId("structure").rect.top.to(float))
  if isNarrow():
    let card = DOCUMENT_PAGE.querySelector("#lesson .card")
    if not card.isNull: result = min(result, card.rect.top.to(float))


proc caretHeld(top: float)


proc caretShown() =
  ## muvdu le papri lo nu le linji pe le korbi cu zvati le se viska to `#1561` toi
  ##   .i ki'u bo le samtci cu rivbi le nu le papri cu ciska ja muvdu le korbi ta'i vo'a
  ##   .i se ki'u bo le papri na muvdu le se viska ta'i vo'a
  ##   .i va'o lo nu le se viska cu cmalu kei le darno cu na zmadu le cimoi be ri
  ##   .i ba bo le papri cu jgari le linji to `caretHeld` toi
  ##   .i ki'u bo ro pagbu poi gapru cu banro ca lo nu ri se pixra
  let rect = caretRect(EDITOR)
  if rect.isNil: return
  let
    (top, bottom) = (viewTop(), viewFoot())
    third = (bottom - top) / 3.0
    above = rect.top.to(float) - top - min(MARGIN_CARET_ABOVE, third)
    below = rect.bottom.to(float) - bottom + min(MARGIN_CARET_BELOW, third)
  if below > 0: scrolledBy(below, true)
  elif above < 0: scrolledBy(above, true)
  caretHeld(if below > 0 or above < 0: caretTop(EDITOR) else: rect.top.to(float))


func before(text: cstring, at: int): int =
  ## le stuzi pe le lerfu poi lidne `at`
  let unit = text.unitAt(at - 1)
  max(0, at - (if at > 1 and unit >= 0xDC00 and unit <= 0xDFFF: 2 else: 1))


func after(text: cstring, at: int): int =
  ## le stuzi pe le lerfu poi selkra `at`
  let unit = text.unitAt(at + 1)
  min(text.lengthUnits, at + (if unit >= 0xDC00 and unit <= 0xDFFF: 2 else: 1))


func wordBack(text: cstring, at: int): int =
  ## le krasi be le valsi poi lidne `at`
  result = at
  while result > 0 and text.isSpace(result - 1): dec result
  while result > 0 and not text.isSpace(result - 1): dec result


func wordOn(text: cstring, at: int): int =
  ## le fanmo be le valsi poi selkra `at`
  result = at
  while result < text.lengthUnits and text.isSpace(result): inc result
  while result < text.lengthUnits and not text.isSpace(result): inc result


func paragraphBack(text: cstring, at: int): int =
  ## le krasi be le linji be le selci'a be'o poi vasru `at` ku'o .a le krasi be le prula'i be ri
  ##   .i pa kunti linji cu na se klama
  result = at
  while result > 0:
    dec result
    if text.unitAt(result) != UNIT_LINE and (result == 0 or
        text.unitAt(result - 1) == UNIT_LINE): return


func paragraphOn(text: cstring, at: int): int =
  ## le krasi be le bavla'i linji be le selci'a be'o .a le fanmo be le selci'a
  ##   .i pa kunti linji cu na se klama
  result = at
  while result < text.lengthUnits:
    inc result
    if text.unitAt(result - 1) == UNIT_LINE and (result == text.lengthUnits or
        text.unitAt(result) != UNIT_LINE): return


proc moved(event: JsObject): bool =
  ## muvdu le cuxna ja'i pa batke po'u `Arrow` .a `Home` .a `End`
  ##   .i le cuxna cu muvdu pa lerfu .a pa valsi .a pa linji .a le fanmo be pa linji
  ##   .i ji'a `Ctrl+↑` .e `Ctrl+↓` cu muvdu ri le krasi be pa ju'agri to `#1561` toi
  let sel = selection()
  if sel.rangeCount.to(int) == 0 or not EDITOR.contains(sel.focusNode).to(bool): return false
  let chosen = selectionOffsets()
  if chosen.isNone: return false
  let
    (a, f, _) = chosen.get
    (low, high) = (min(a, f), max(a, f))
    text = CURRENT.text
    is_extending = event.shiftKey.to(bool)
    is_word = event.ctrlKey.to(bool) or event.altKey.to(bool)
  proc first(offset: int): Place = placeAt(offset, is_last = false)
  proc last(offset: int): Place = placeAt(offset, is_last = true)
  # le linji pe le korbi cu se facki ne'i le pagbu pe le korbi po'o to `#1489` toi
  let
    name = event.key.to(cstring)
    is_vertical = (name == "ArrowUp" or name == "ArrowDown") and not is_word
    here = rectAt(sel.focusNode, sel.focusOffset.to(int))
    unit_caret = unitCaret()
    u = if unit_caret >= 0: unit_caret else: unitOpened(f)
    rows = if is_vertical or (not is_word and name in [cstring("Home"), "End"]): rows(u)
      else: @[]
  var k = 0
  for n in 1..<rows.len:
    if abs(rows[n].top - here.top.to(float)) < abs(rows[k].top - here.top.to(float)): k = n
  var goal: Place
  if name == "ArrowRight":
    goal = if not is_extending and low != high: first(high)
      elif f >= text.lengthUnits: first(f)
      else: first(if is_word: text.wordOn(f) else: text.after(f))
  elif name == "ArrowLeft":
    goal = if not is_extending and low != high: last(low)
      elif f <= 0: last(0)
      else: last(if is_word: text.wordBack(f) else: text.before(f))
  elif name == "Home" or name == "End":
    if is_word: goal = if name == "Home": last(0) else: first(text.lengthUnits)
    else:
      let edge = if rows.len > 0: rows[k].edge(is_end = name == "End") else: none(Place)
      if edge.isNone: return false
      goal = edge.get
  elif is_vertical:
    if GOAL_X < 0 or f != GOAL_AT: GOAL_X = here.left.to(float)
    let
      row = rows.rowBeyond(u, k, is_down = name == "ArrowDown")
      place = if row.isSome: row.get.nearest(GOAL_X) else: none(Place)
    goal = if place.isSome: place.get elif name == "ArrowUp": last(0)
      else: first(text.lengthUnits)
  elif name == "ArrowUp": goal = first(text.paragraphBack(f))
  elif name == "ArrowDown": goal = first(text.paragraphOn(f))
  else: return false
  if not is_vertical: GOAL_X = -1
  GOAL_AT = if is_vertical: goal.offset else: -1
  if is_extending: sel.setBaseAndExtent(sel.anchorNode, sel.anchorOffset, goal.node, goal.at)
  else: sel.setBaseAndExtent(goal.node, goal.at, goal.node, goal.at)
  caretShown()
  true



#[ ni'o ni'o ni'o lo nu cenba le selci'a ]#

func diff*(source, goal: cstring): (int, int, cstring) =
  ## le traji cmalu nu cenba poi galfi `source` `goal`
  let n = min(source.lengthUnits, goal.lengthUnits)
  var low = 0
  while low < n and source.unitAt(low) == goal.unitAt(low): inc low
  var k = 0
  while k < n - low and source.unitAt(source.lengthUnits - 1 - k) ==
      goal.unitAt(goal.lengthUnits - 1 - k): inc k
  (low, source.lengthUnits - k, goal.slice(low, goal.lengthUnits - k))


func shift(goal: var Model, model: Model, low, high: int, inserted, text: cstring) =
  ## muvdu le se tcidu pe `model` ja'i pa nu cenba gi'e punji ri `goal`
  ##   .i lo valsi poi lidne le nu cenba cu stali
  ##   .i lo valsi poi selkra le nu cenba cu muvdu
  ##   .i pa valsi poi le nu cenba cu pencu le fanmo .a le krasi be ke'a cu banro
  ##   .i ku'i pa selci'a poi vasru pa kunti lerfu cu pagbu no valsi to `#1457D1` toi
  ##   .i se ki'u bo pa valsi poi le nu cenba cu katna ke'a cu stali le pagbu be ke'a po'o
  ##       poi na se vimcu
  ##   .i no valsi cu cfari ne'i lo valsi poi lidne ke'a
  ##   .i `goal` cu se ciska bu'u le vo'a stuzi po'o
  ##   .i ki'u bo pa fancu poi dunda pa se tcidu cu fukpi ro valsi be ri fi `JavaScript`
  ##   .i pa linji cu stali ro valsi poi stali
  let d = inserted.lengthUnits - (high - low)
  var is_solid = inserted.lengthUnits > 0
  for k in 0 ..< inserted.lengthUnits:
    if inserted.isSpace(k): is_solid = false
  let is_spaced = inserted.lengthUnits > 0 and not is_solid
  template moved(at: int): int =
    ## le stuzi poi `at` cu muvdu fi ke'a
    if at >= high: at + d else: min(at, low)
  goal = Model(text: text, rows: model.rows, nodes: model.nodes, sentences: model.sentences,
      is_moved: true, nif: model.nif, is_placed: model.is_placed, waiting: model.waiting)
  for stop in model.stops:
    var found = stop
    (found.at, found.ending, found.opened) = (moved(stop.at), moved(stop.ending),
        moved(stop.opened))
    goal.stops.add found
  var
    index = newSeq[int](model.words.len)
    after = 0
  for i in 0 ..< model.words.len:
    template word: untyped = model.words[i]
    var
      s = if word.s >= high: word.s + d elif word.s < low: word.s else: low
      e = if word.e <= low: word.e elif word.e >= high: word.e + d else: low
    if is_solid and word.e == low: e = low + inserted.lengthUnits
    elif is_solid and word.s == high and not (i > 0 and model.words[i - 1].e == low): s = low
    elif is_spaced and word.s < low and word.e >= high: e = low
    elif is_spaced and word.s >= low and word.s < high and word.e >= high: s = high + d
    s = max(s, after)
    if e <= s:
      index[i] = -1
      continue
    after = e
    index[i] = goal.words.len
    # pa valsi poi zvati lo bartu be le cenba cu stali le sinxa .e le valsi poi ke'a se tcidu
    #     ta'i ke'a
    let
      is_outside = word.e < low or word.s > high
      is_kept = word.sign_s >= 0 and is_outside
      shift = if word.s > high: d else: 0
    goal.words.add Word(s: s, e: e, group: word.group, gloss: word.gloss,
        text: text.slice(s, e), spoken: if is_outside: word.spoken else: text.slice(s, e),
        sign_s: if is_kept: word.sign_s + shift else: -1,
        sign_e: if is_kept: word.sign_e + shift else: -1, refusal: word.refusal,
        detail: word.detail)
  var kept = newSeq[int](model.bars.len)
  for k in 0 ..< model.bars.len:
    template bar: untyped = model.bars[k]
    kept[k] = -1
    var (first, last) = (-1, -1)
    for word in bar.first .. min(bar.last, model.words.high):
      if index[word] >= 0:
        if first < 0: first = index[word]
        last = index[word]
    if first < 0: continue
    var parent = bar.parent
    while parent >= 0 and kept[parent] < 0: parent = model.bars[parent].parent
    kept[k] = goal.bars.len
    goal.bars.add bar
    goal.bars[^1].first = first
    goal.bars[^1].last = last
    goal.bars[^1].parent = if parent >= 0: kept[parent] else: -1
  # pa stuzi cu stali va'o lo nu ro valsi pe ke'a cu stali
  template isGone(word: int): bool = word notin 0 ..< index.len or index[word] < 0
    ## jdice lo du'u le nu cenba cu vimcu le valsi `word`
  for k in 0 ..< model.places.len:
    template found: untyped = model.places[k]
    if found.first.isGone or found.last.isGone or found.head.isGone or found.unit_first.isGone or
        found.unit_last.isGone: continue
    goal.places.add found
    goal.places[^1].first = index[found.first]
    goal.places[^1].last = index[found.last]
    goal.places[^1].head = index[found.head]
    goal.places[^1].unit_first = index[found.unit_first]
    goal.places[^1].unit_last = index[found.unit_last]
  # pa brivla cu stali le cmavo be `SE` va'o lo nu ro valsi pe ke'a cu stali
  for k in 0 ..< model.converted.len:
    template found: untyped = model.converted[k]
    if found.first.isGone or found.head.isGone: continue
    goal.converted.add found
    goal.converted[^1].first = index[found.first]
    goal.converted[^1].head = index[found.head]


func shift(goal: var Model, model: Model, text: cstring) =
  ## muvdu le se tcidu pe `model` ja'i le nu cenba poi zbasu `text` gi'e punji ri `goal`
  ##   .i le se tcidu poi le selci'a be ke'a du `text` cu stali
  let (low, high, inserted) = diff(model.text, text)
  if low == high and inserted.lengthUnits == 0 and model.text == text: goal = model
  else: goal.shift(model, low, high, inserted, text)


func shifted*(model: Model, low, high: int, inserted: cstring, text: cstring): Model =
  ## le se tcidu poi muvdu ja'i pa nu cenba to `shift` toi
  result.shift(model, low, high, inserted, text)


func sentenceAt(model: Model, word: int): int =
  ## le namcu pe le jufra poi vasru le valsi `word`
  ##   .i ro valsi pe `I` .a `NIhO` poi lidne ke'a cu cfari pa cnino jufra
  result = 1
  for k in 1 .. min(word, model.words.high):
    if $model.words[k].gloss in ["I", "NIhO"]: inc result


proc tallied(model: Model) =
  ## jarco le klani be lo srera .e le jufra poi na mulno ne'i le sarji to le cimoi pixra toi
  ##   .i pa jufra poi na mulno cu se jarco va'o lo nu `IS_PAUSED` jetnu po'o
  ##   .i le linji pe le klani be lo jufra cu se jarco va'o lo nu no srera .e no jufra poi na
  ##       mulno cu se jarco
  let group = byId("problems")
  if group.isNull: return
  let
    count = model.problems.len
    count_open = if IS_PAUSED: model.stops.countIt(it.is_open) else: 0
    is_open = count_open > 0
  group.hidden = count == 0 and not is_open and model.waiting == 0
  byId("count-waiting").hidden = model.waiting == 0
  byId("count-waiting-text").textContent = cstring(waitingLine(LANGUAGE_SHOWN, model.waiting))
  # le linji pe le klani be lo jufra cu zvati le liste pe le samtci poi tcidu le papri
  for node in DOCUMENT_PAGE.queryAll(".state"): node.toggled("hidden-text", count > 0 or is_open)
  byId("count-problems").hidden = count == 0
  byId("count-problems-text").textContent = cstring(problemsLine(LANGUAGE_SHOWN, count))
  byId("count-open").hidden = not is_open
  byId("count-open-text").textContent = cstring(openLine(LANGUAGE_SHOWN, count_open))
  for node in DOCUMENT_PAGE.queryAll(".page"): node.toggled("unfinished", is_open)
  let note = byId("unfinished-text")
  note.textContent = ""
  if not is_open: return
  # le notci cu cusku le pamoi jufra poi na mulno po'o
  let stop = model.stops[model.stops.findIt(it.is_open)]
  for word in model.words:
    if word.s != stop.opened: continue
    note.textContent = cstring(unfinishedLine(LANGUAGE_SHOWN, $word.text, $stop.rule,
        stop.wanted.mapIt($it), stop.expected.mapIt($it)))


proc status(model: Model) =
  ## ciska le linji poi cusku le se tcidu
  let shown = byId("status")
  var refused = 0
  for word in model.words:
    if Group(word.group) == Group.Refused: inc refused
  let counts = cstring(statusLine(LANGUAGE_SHOWN, model.words.len, model.sentences,
      model.nodes, model.bars.len, refused,
      if model.stops.len > 0: some(model.stops[0].at) else: none(int)))
  # le papri cu cusku lo klani be lo jufra .e lo srera po'o ne'i le sarji
  #   .i le linji poi kancu ro valsi .e ro linji cu se jarco ca lo nu le pevycpu cu zvati le linji
  #   .i pa jufra poi na mulno cu na srera to le cimoi pixra toi
  let count = model.problems.len
  shown.textContent = cstring(summaryLine(LANGUAGE_SHOWN, if model.words.len == 0: 0
      else: model.sentenceAt(model.words.high), count))
  shown.parentElement.attribute("title", counts)
  shown.toggled("bad", count > 0)
  model.tallied


proc paused() =
  ## mipri lo jufra poi na mulno gi'e jarco ri ba lo nu le prenu cu sisti lo nu ciska ze'a
  ##     `PAUSE_OPEN`
  ##   .i lo selci'a poi ca'o se ciska cu na srera to le cimoi pixra toi
  IS_PAUSED = false
  unlater(TIMER_PAUSE)
  TIMER_PAUSE = later(Work.Drawing, proc() =
    IS_PAUSED = true
    if not CURRENT.is_moved: CURRENT.tallied, PAUSE_OPEN)


proc drawnAround(model: Model, keep: Option[(int, int, bool)]) =
  ## jarco le se tcidu bu'u lo bartu be le selci'a ba lo nu pixra gi'e punji le cuxna
  ##   .i ri jarco lo du'u le selci'a cu kunti .e le srera
  EDITOR.toggled("empty", model.text.lengthUnits == 0)
  if not model.is_moved: model.status
  if keep.isSome and DOCUMENT_PAGE.activeElement == EDITOR:
    let (a, f, is_early) = keep.get
    selected(a, f, is_early)


proc jobShown(added: seq[JsObject], waiting: int)


proc drawn*(model: Model, keep: Option[(int, int, bool)]) =
  ## pixra le se tcidu gi'e punji le cuxna fi le stuzi poi pu zvati
  ##   .i ro nu pixra poi denpa cu se vimcu
  ##   .i ji'a pa valsi poi ca'o se ciska cu mulno ki'u lo nu le papri cu pixra ro da
  ##       to `#1489D7` toi
  if IS_COMPOSING: return
  (IS_DRAW_PENDING, ANSWER_PENDING, CARET_TYPED) = (false, none(Model), -1)
  # pa cnino selci'a cu ponse lo drata valsi .e lo drata linji
  #   .i ki'u bo `narrowed` cu cuxna no pagbu be le pu selci'a
  if model.text != CURRENT.text:
    STACK.setLen 0
    paused()
  CURRENT = model
  if not DRAWING.isNil:
    if DRAWING.model.text == model.text: heightKept()
    unframed(DRAWING.raf_width)
    unframed(DRAWING.raf_load)
    DRAWING.observer.unobserved
    DRAWING.watcher.unobserved
  DRAWING = EDITOR.viewed(model, DRAWING)
  model.drawnAround(keep)
  # le tricu cu jarco le cnino se tcidu ji'a va'o lo nu le korbi na muvdu to `#1561` toi
  structured()
  # ro pagbu poi denpa cu se pixra ba lo nu le papri cu pixra le se tcidu pe le mintu selci'a
  if IS_JOB_PENDING and JOB_TAKEN == ASKED and model.text == TEXT_ASKED:
    jobShown(JOB_PARAGRAPHS, JOB_WAITING)


func isSameReading(a, b: Word): bool =
  ## jdice lo du'u le se tcidu be re valsi cu mintu secau lo nu karbi lo stuzi
  a.group == b.group and a.gloss == b.gloss and a.text == b.text and a.spoken == b.spoken and
      a.refusal == b.refusal and a.detail == b.detail


func isSameWord(a: Word, base_a: int, b: Word, base_b: int): bool =
  ## jdice lo du'u re valsi cu mintu va'o le stuzi be le pagbu be ri to `redrawnUnits` toi
  a.s - base_a == b.s - base_b and a.e - base_a == b.e - base_b and isSameReading(a, b) and
      (a.sign_s < 0) == (b.sign_s < 0) and (a.sign_s < 0 or
      (a.sign_s - base_a == b.sign_s - base_b and a.sign_e - base_a == b.sign_e - base_b))


proc redrawnUnits(
    model: Model, keep: Option[(int, int, bool)], is_held = false, unit_now = -1
): bool =
  ## pixra ro pagbu poi cenba ne'i le pixra poi ca zvati gi'e dunda `true` to `#1277` toi
  ##   .i va'o lo nu `is_held` jetnu kei ro pagbu poi cenba cu jgari le pu pixra be vo'a
  ##       to `staled` .e `#1489D7` toi
  ##   .i ki'u bo `unitsLoaded` cu pixra pa ri po'o ca ro pixra
  ##   .i ku'i le pagbu `unit_now` cu se pixra ca le ca pixra
  ##   .i ro drata pagbu cu stali le dacti .e le cmene be vo'a
  ##   .i le selci'a pe `model` cu du `CURRENT.text`
  ##   .i ki'u bo le stuzi pe ro pagbu cu mintu le selci'a to `textPatched` toi
  ##   .i dunda `false` va'o lo nu le klani be lo valsi .a lo linji .a lo stuzi .a lo pagbu cu cenba
  ##   .i ji'a dunda `false` va'o lo nu pa linji cu cenba .a lo nu pa valsi .a pa linji cu se cuxna
  ##   .i ki'u bo `drawn` cu pixra ro da
  if IS_COMPOSING or DRAWING.isNil or DRAWING.is_whole or DRAWING.clicked.isSome or
      model.text != CURRENT.text: return false
  let view = DRAWING
  template old: untyped = view.model
  if model.words.len != old.words.len or model.bars.len != old.bars.len or
      model.places.len != old.places.len or model.converted.len != old.converted.len or
      model.rows != old.rows or model.is_placed != old.is_placed or
      model.stops.len != old.stops.len: return false
  for k in 0..<model.stops.len:
    if model.stops[k].is_open != old.stops[k].is_open: return false
  for k in 0..<model.bars.len:
    if model.bars[k] != old.bars[k]: return false
  for k in 0..<model.places.len:
    if model.places[k] != old.places[k]: return false
  for k in 0..<model.converted.len:
    if model.converted[k] != old.converted[k]: return false
  let units = model.units
  if units.len != view.units.len: return false
  for u in 0..<units.len:
    if units[u].first != view.units[u].first or units[u].last != view.units[u].last: return false

  # pa pagbu cu cenba va'o lo nu le selci'a .a pa valsi pe ke'a cu cenba
  #   .i ji'a va'o lo nu ri vasru pa valsi poi le gerna cu sisti ja kalri bu'u ke'a
  #   .i ku'i pa stuzi poi le valsi be ke'a na cenba cu cenba no pagbu
  #   .i ji'a pa pagbu poi fanmo bu'u le krasi be le nu cenba cu na cenba to `#1457D4 a` toi
  var is_dirty = newSeq[bool](units.len)
  let (low, high, _) = diff(old.text, model.text)
  for u in 0..<units.len:
    if old.text != model.text and view.units[u].s <= high and view.units[u].e > low:
      is_dirty[u] = true
    for i in units[u].first .. units[u].last:
      if not isSameWord(old.words[i], view.units[u].s, model.words[i], units[u].s):
        is_dirty[u] = true
        break
    if old.stopSeen(view.units[u]) != model.stopSeen(units[u]): is_dirty[u] = true

  # pa pagbu cu cenba ji'a va'o lo nu pa stuzi be le pagbu na vasru le selci'a be vo'a
  #   .i mu'a lo nu vimcu pa kunti lerfu gi'e za'u re'u ciska le kunti lerfu cu punji le kunti
  #       lerfu ne'i le dacti be pa valsi
  for u in 0..<units.len:
    if view.is_loaded[u] and not is_dirty[u] and not view.elements[u].isIntact(units[u]):
      is_dirty[u] = true

  # ro tricu pe pa jufra poi pa valsi pe ke'a cu cenba le se tcidu cu se ciska gi'e cenba ro pagbu
  #   .i le papri cu cuxna le jufra .e nai le tricu
  #   .i ki'u bo le cmene be pa bridi cu jarco le klesi be le jufra
  var
    is_unrooted = newSeq[bool](model.bars.len)
    until = -1  # le romoi valsi be le jufra poi cenba
  for u in 0..<units.len:
    if not is_dirty[u]: continue
    for word in units[u].first .. units[u].last:
      if not isSameReading(old.words[word], model.words[word]):
        for i in max(until + 1, model.sentenceFrom(word)) ..< word:
          for bar in view.lookups.chains[i]: is_unrooted[view.lookups.lut_root_by_bar[bar]] = true
        until = max(until, model.sentenceTo(word))
      if word > until: continue
      for bar in view.lookups.chains[word]: is_unrooted[view.lookups.lut_root_by_bar[bar]] = true
  for root in 0..<model.bars.len:
    if not is_unrooted[root]: continue
    view.is_rooted[root] = false
    for u in view.unitAt(model.bars[root].first) .. view.unitAt(model.bars[root].last):
      is_dirty[u] = true
  view.always.keepItIf(not is_unrooted[view.lookups.lut_root_by_bar[it]])
  view.namesRebuilt

  # le pixra cu cenba ro pagbu poi cenba gi'e cmene ri
  #   .i ro da poi lo cnino pixra cu vimcu ke'a cu se vimcu ji'a to `drawn` toi
  (IS_DRAW_PENDING, ANSWER_PENDING) = (false, none(Model))
  # le pixra cu ralte `model` ta'i lo nu le dacti po'o cu cenba
  #   .i ki'u bo pa nu fukpi cu kancu ro valsi pe le selci'a
  #   .i `CURRENT` cu fukpi ki'u lo nu `paragraphsMerged` cu cenba le re se tcidu pa roi ro ri
  CURRENT = model
  view.toJs.model = model.toJs
  view.units = units
  inc view.revision
  if view.hovered.isSome:
    view.hovered = none(Key)
    view.marked(none(Key))
  view.carded(none(Key))
  var drawn_units: seq[int]
  let torn = toSeq(0..<units.len).filterIt(view.isTorn(it))
  for u in torn:
    if view.mended(u): drawn_units.add u
  for u in 0..<units.len:
    if not is_dirty[u] or not view.is_loaded[u] or u in torn: continue
    if is_held and u != unit_now and view.elements[u].isTextWhole(units[u]):
      let element = view.elements[u]
      view.fills.keepItIf(it.unit != u)
      view.labels.keepItIf(it.unit != u)
      view.staled(u, element)
      continue
    view.rebuilt(u)
    drawn_units.add u
  view.shownUnits(drawn_units)
  model.drawnAround(keep)
  view.loadAsked
  true


proc asked(text: cstring)


proc textSet(host: JsObject, text: cstring) {.importjs: "(function(h, t) { " &
  "if (h.firstChild) h.firstChild.data = t; else h.appendChild(document.createTextNode(t)); " &
  "})(#, #)".}
  ## basti le selci'a pe `host` `text`


type HostPlaced = tuple[host: JsObject, unit, s: int]
  ## pa stuzi pe lo selci'a .e le pagbu be ri .e le krasi be ri pu pa nu cenba


proc lineHosted(hosts: seq[JsObject]): JsObject =
  ## pa dacti pe `.tk` poi vasru `hosts` gi'e simsa pa linji poi le se tcidu be ke'a cu denpa
  let col = spanned("span", "col")
  result = spanned("span", "tk")
  for host in hosts: col.append host
  result.append col


proc broken(unit, opener: JsObject, caret, at_break: int) =
  ## punji pa linji fanmo ba le lerfu `caret` pe `opener` ne'i le dacti `unit`
  ##   .i `opener` cu du pa stuzi pe lo selci'a .a pa linji fanmo
  ##   .i ro stuzi poi zvati ba le korbi ne'i le mintu linji cu muvdu le cnino linji
  ##   .i `data-s` pe le cnino linji fanmo cu du `at_break`
  ##   .i le cnino linji poi kunti gi'e zvati le fanmo be le selci'a cu nitcu `.ph`
  let mark = created("br")
  mark.attribute("data-s", cstring($at_break))
  if opener.isBreak: opener.followed(mark)
  else:
    var own = opener
    while own.parentNode != unit: own = own.parentNode
    var tail: seq[JsObject]
    let text = opener.textContent.to(cstring)
    if caret < text.lengthUnits:
      opener.textSet(text.slice(0, caret))
      let rest = spanned("span", "tx", text.slice(caret, text.lengthUnits))
      rest.attribute("data-s", cstring($(at_break + 1)))
      tail.add rest
    var is_after = false
    for host in own.hosts:
      if is_after: tail.add host
      if host == opener: is_after = true
    own.followed(mark)
    if tail.len > 0: mark.followed(tail.lineHosted)
  if mark.nextSibling.isNull and unit == DRAWING.elements[^1]: unit.append spanned("br", "ph")


proc textPatched(low, high: int, inserted: cstring): bool =
  ## basti le pagbu be le selci'a pe `low` bi'o `high` `inserted` ne'i le stuzi poi jarco ri
  ##   .i ro stuzi poi zvati ba le nu cenba cu muvdu le stuzi pe vo'a
  ##   .i le lerfu cu zvati le stuzi poi le korbi cu zvati ke'a
  ##   .i pa linji fanmo poi se ciska ja se vimcu secau lo drata cu se jarco ji'a to `#1561` toi
  ##   .i dunda `false` va'o lo nu le nu cenba cu pencu lo drata linji fanmo
  ##   .i ki'u bo le stuzi be so'i linji cu se zbasu ta'i le nu pixra ro da
  ##   .i ti sutra pluta ca ro batke
  ##   .i le temci cu zenba ta'i le klani be lo stuzi pe le pagbu be le korbi to `#1489` toi
  ##   .i ku'i ro pagbu poi zvati ba le nu cenba cu cenba le krasi be vo'a ta'i pa namcu
  ##   .i `hosts` cu zbasu pa liste ca ro batke
  if DRAWING.isNil or DRAWING.elements.len == 0: return false
  let
    removed = CURRENT.text.slice(low, high)
    is_break = inserted == "\n"
    is_joined = removed == "\n" and inserted.lengthUnits == 0
  if (inserted.lines.len > 1 and not (is_break and low == high)) or
      (removed.lines.len > 1 and not is_joined): return false

  # le stuzi poi le lerfu cu klama ke'a cu pencu `low`
  #   .i le stuzi pe le korbi cu se cuxna va'o lo nu re stuzi cu pencu `low`
  #   .i va'o lo nu no stuzi cu go'i kei le lerfu cu cfari pa kunti linji
  let
    d = inserted.lengthUnits - (high - low)
    focus = selection().focusNode
    (first, last) = (unitTouched(low), unitOpened(high))
  var
    placed: seq[HostPlaced]
    (found, opener, is_found_focus) = (-1, -1, false)
  for u in first..last:
    let start = DRAWING.elements[u].openingUnit
    for host in DRAWING.elements[u].hosts:
      let (s, k) = (start + host.attributeInt("data-s"), placed.len)
      placed.add (host, u, s)
      if host.isBreak:
        if s + 1 == low: opener = k
        continue
      if s > low or s + host.size < low or is_found_focus: continue
      let is_focus = host.contains(focus).to(bool)
      if found < 0 or is_focus or
          (placed[found].s + placed[found].host.size == low and low < s + host.size):
        (found, is_found_focus) = (k, is_focus)
  let anchor = if found >= 0: found else: opener
  if anchor < 0: return false
  let unit_anchor = placed[anchor].unit
  template startMoved(start: int): int = (if start >= high: start + d else: high + d)
    ## le cnino krasi be pa pagbu poi zvati ba le nu cenba

  # ro stuzi poi zvati ba le nu cenba cu cenba le krasi .e le selci'a be vo'a
  for k in anchor..<placed.len:
    let
      (host, u, s) = placed[k]
      start = DRAWING.elements[u].openingUnit
    if k == anchor and k == found and not is_break:
      let (text, e) = (host.textContent.to(cstring), s + host.size)
      host.textSet(text.slice(0, low - s).join(inserted).join(text.slice(min(high, e) - s,
          text.lengthUnits)))
    if k == anchor: continue
    if host.isBreak and s < high:
      host.removed
      continue
    if s < high:
      let text = host.textContent.to(cstring)
      host.textSet(text.slice(min(high - s, text.lengthUnits), text.lengthUnits))
    let at = startMoved(s) - (if u == unit_anchor: start else: startMoved(start))
    if at != s - start: host.attribute("data-s", cstring($at))
  let (unit, start) = (DRAWING.elements[unit_anchor], DRAWING.elements[unit_anchor].openingUnit)
  if is_break: unit.broken(placed[anchor].host, low - placed[anchor].s, low - start)
  elif found < 0 and inserted.lengthUnits > 0:
    let host = spanned("span", "tx", inserted)
    host.attribute("data-s", cstring($(low - start)))
    placed[opener].host.followed(@[host].lineHosted)
  for u in unit_anchor + 1 ..< DRAWING.elements.len:
    DRAWING.elements[u].start = startMoved(DRAWING.elements[u].openingUnit)
  true


proc modelPending(): Model =
  ## le se tcidu pe `CURRENT.text` poi muvdu ja'i ro nu ciska poi le papri na pu pixra ke'a
  ##   .i le se tcidu cu se lebna le se tcidu pe le gunka .a le pixra
  if not IS_DRAW_PENDING: return CURRENT
  IS_DRAW_PENDING = false
  if ANSWER_PENDING.isSome: result.shift(ANSWER_PENDING.get, CURRENT.text)
  else: result.shift(DRAWING.model, CURRENT.text)
  ANSWER_PENDING = none(Model)


proc took(model: Model)


proc roomSet(pixels: int) =
  ## cenba le kunti stuzi poi zvati le fanmo be le papri to `--room` .e `#1489D5 c` toi
  ROOM = pixels
  DOCUMENT_PAGE.documentElement.styled("--room", cstring($pixels & "px"))


proc roomShrunk() =
  ## vimcu le pagbu be le kunti stuzi poi zvati le dizlo be le se viska to `#1489D5 c` toi
  ##   .i se ki'u bo pa nu vimcu cu muvdu no da poi se viska
  ##   .i ti tcidu le ni gapru be le papri ca ro nu muvdu va'o lo nu le kunti stuzi cu zvati po'o
  let gone = int(spareBelow())
  if gone > 0: roomSet(max(0, ROOM - gone))


proc caretReturned(top: float) =
  ## muvdu le se viska lo nu le linji pe le korbi cu zvati le stuzi `top` to `#1489D5 c` toi
  ##   .i ki'u bo pa nu pixra le linji cu na muvdu le linji pe le korbi bu'u le se viska
  ##   .i va'o lo nu le papri na ka'e muvdu fi le dizlo kei ri jmina lo kunti stuzi le fanmo
  ##   .i ku'i le papri na ka'e muvdu fi le gapru be le cfari be vo'a
  ##   .i se ki'u bo pa linji poi gapru gi'e cmalu binxo cu muvdu le linji pe le korbi
  if top.isNaN: return
  let now = caretTop(EDITOR)
  if now.isNaN or abs(now - top) < 0.5: return

  # le papri cu jmina lo kunti stuzi le fanmo va'o lo nu ri na ka'e muvdu ro le se cpedu
  let (shift, spare) = (now - top, spareBelow())
  if shift > spare: roomSet(ROOM + int(ceil(shift - spare)))
  scrolledBy(shift, true)


proc caretOffset(): int =
  ## le stuzi be le korbi ne'i le selci'a .a li ni'u 1
  let chosen = selectionOffsets()
  if chosen.isSome: chosen.get[1] else: -1


proc caretHeld(top: float) =
  ## jgari le linji pe le korbi bu'u le stuzi `top` ze'a `TIME_HELD` to `#1489D5 c` toi
  ##   .i ba lo nu pixra kei lo pagbu poi jibni cu se pixra
  ##   .i ri cenba le ni ganra be le selci'a
  ##   .i ku'i `ResizeObserver` cu xruti le linji pu lo nu le skami cu pixra to `held` toi
  ##   .i va'o lo nu le korbi na zvati le se viska kei ti jgari no da
  ##   .i ki'u bo pa nu cenba poi darno le se viska cu muvdu no se viska
  if top.isNaN or top < 0 or top >= heightView(): return
  (TOP_HELD, CARET_HELD, TIME_HELD_END) = (top, caretOffset(), now() + TIME_HELD)
  caretReturned(top)
  SCROLL_HELD = scrolledAt()


proc caretReleased() =
  ## sisti lo nu jgari le linji pe le korbi va'o lo nu da poi na du le papri cu muvdu le se viska
  ##   .i mu'a lo nu sisku sepi'o le samtci cu muvdu ri gi'e rinka no nu danre to `#1561` toi
  ##   .i pa nu muvdu le se viska po'o cu muvdu le linji pe le korbi ta'i le mintu klani
  ##   .i ku'i pa nu cenba le ni clani be pa pagbu cu muvdu le linji ta'i pa drata klani
  ##   .i se ki'u bo le papri cu xruti le linji ba pa nu cenba po'o
  if now() >= TIME_HELD_END or IS_REVEALING: return
  let moved = scrolledAt() - SCROLL_HELD
  if abs(moved) >= 1 and abs(caretTop(EDITOR) - TOP_HELD + moved) < 1: TIME_HELD_END = 0.0


proc drawnPending*() =
  ## pixra le linji pe le selci'a poi pu se ciska
  ##   .i pa se tcidu pe le gunka poi tcidu le ca selci'a cu se pixra ta'i `took`
  if not IS_DRAW_PENDING: return
  if ANSWER_PENDING.isSome and ANSWER_PENDING.get.text == CURRENT.text:
    # le se tcidu cu cliva `ANSWER_PENDING` ta'i `move` po'o
    #   .i ki'u bo no nu fukpi cu fasnu
    #   .i ji'a no nu ciska fi `ANSWER_PENDING` cu galfi le se tcidu
    #   .i `swap` cu fukpi le se tcidu ne'i `JavaScript`
    let answer = move(ANSWER_PENDING)
    IS_DRAW_PENDING = false
    took(answer.get)
    return
  # pa se tcidu pe le ca selci'a poi le gunka pu dunda cu pixra ro pagbu poi cenba pa roi po'o
  #   .i ki'u bo ro pagbu poi cenba cu jgari le pu pixra be vo'a to `staled` .e `#1489D7` toi
  let
    (keep, model, top) = (selectionOffsets(), modelPending(), caretTop(EDITOR))
    is_held = IS_JOB_PENDING and TEXT_ASKED == CURRENT.text
  if not model.redrawnUnits(keep, is_held): drawn(model, keep) else: structured()
  # pa se tcidu pe pa drata selci'a cu se vimcu to `textWanted` toi
  #   .i ki'u bo le nu pixra ri cu basti ro ju'agri
  #   .i ku'i le papri cu cpedu lo nu tcidu le ca selci'a
  #   .i va'o lo nu le gunka ca'o tcidu kei le bavla'i pagbu be pa drata selci'a cu cfari le cnino
  #       nu tcidu gi'e se pixra no roi to `started` toi
  if is_held: jobShown(JOB_PARAGRAPHS, JOB_WAITING)
  elif IS_JOB_PENDING:
    IS_JOB_PENDING = false
    asked(CURRENT.text)
  caretHeld(top)


proc textWanted(text: cstring, caret: int): cstring =
  ## le selci'a poi le gunka cu tcidu ke'a to `#1489D7` toi
  ##   .i va'o lo nu pa valsi cu ca'o se ciska kei ri du `text` poi pa kunti lerfu cu zvati le
  ##       korbi `caret` ke'a
  ##   .i ki'u bo le gunka cu tcidu le selci'a pu lo nu le prenu cu ciska le kunti lerfu
  ##   .i ku'i pa drata nu mulno le valsi cu cpedu lo nu tcidu le ca selci'a to `wordClosed` toi
  if caret < 0: return text
  text.slice(0, caret).join(" ").join(text.slice(caret, text.lengthUnits))


proc answeredAhead() =
  ## pixra le se tcidu be le ca selci'a va'o lo nu le gunka pu dunda ri to `#1489D7` toi
  ##   .i ki'u bo pa kunti lerfu poi mulno pa valsi cu pixra ri ca lo nu ri fasnu
  if IS_COMPOSING or not IS_DRAW_PENDING or CARET_TYPED >= 0: return
  if (IS_JOB_PENDING and TEXT_ASKED == CURRENT.text) or
      (ANSWER_PENDING.isSome and ANSWER_PENDING.get.text == CURRENT.text): drawnPending()


var  # lo nu zukte `answeredAhead` ba lo nu le skami cu pixra le selci'a to `#1489` toi
  RAF_AHEAD = 0  ## le nu pixra poi le nu gunka cu denpa ke'a .a li 0
  TIMER_AHEAD = 0  ## le temci poi le nu gunka cu denpa ke'a ba le nu pixra .a li 0


proc aheadLater() =
  ## cpedu lo nu zukte `answeredAhead` ba lo nu le skami cu pixra le selci'a to `#1489` toi
  ##   .i ki'u bo pa kunti lerfu cu se viska ca le pamoi pixra ba le nu danre
  ##   .i ji'a le nu punji le se spuda le se tcidu cu cenba no stuzi gi'e zvati pa nu gunka po'o
  ##   .i ca le pamoi pixra le papri cu cpedu le remoi pixra poi `unitsLoaded` cu pixra le valsi ca
  ##       ke'a
  ##   .i se ki'u bo pa kunti lerfu cu denpa su'e re pixra lo nu le linji cu se viska
  if RAF_AHEAD != 0 or TIMER_AHEAD != 0: return
  RAF_AHEAD = framed(Work.Reading, proc() =
    RAF_AHEAD = 0
    if not DRAWING.isNil: DRAWING.loadAsked
    TIMER_AHEAD = later(Work.Reading, proc() =
      TIMER_AHEAD = 0
      answeredAhead(), 0))


proc aheadNow() =
  ## zukte `answeredAhead` pu lo nu le selci'a cu za'u re'u cenba
  ##   .i ki'u bo ro valsi poi pa kunti lerfu cu mulno ke'a cu se skari ji'a va'o lo nu le prenu cu
  ##       ciska sutra
  if RAF_AHEAD == 0 and TIMER_AHEAD == 0: return
  unframed(RAF_AHEAD)
  unlater(TIMER_AHEAD)
  (RAF_AHEAD, TIMER_AHEAD) = (0, 0)
  answeredAhead()



#[ ni'o ni'o ni'o lo nu ralte lo se ciska be le prenu to `#1561` toi ]#

proc storedAt(key: cstring): cstring {.importjs: "(function(k) { try { " &
    "return localStorage.getItem(k) || ''; } catch (e) { return ''; } })(#)".}
  ## le selci'a poi le samtci cu ralte ke'a bu'u `key` .a lo kunti selci'a
proc storedTo(key, value: cstring): bool {.discardable, importjs: "(function(k, v) { try { " &
    "localStorage.setItem(k, v); return true; } catch (e) { return false; } })(#, #)".}
  ## ralte `value` bu'u `key` gi'e jdice lo du'u le samtci cu curmi
proc unstored(key: cstring) {.importjs: "(function(k) { try { " &
    "localStorage.removeItem(k); } catch (e) {} })(#)".}
  ## vimcu le vreji `key`
proc keysStored(prefix: cstring): seq[cstring] {.importjs: "(function(p) { try { " &
    "return Object.keys(localStorage).filter(function(k) { return k.indexOf(p) === 0; }); " &
    "} catch (e) { return []; } })(#)".}
  ## le cmene be ro vreji poi `prefix` cu krasi ke'a
proc wall(): cstring {.importjs: "String(Date.now())".}
  ## le temci pe le junla to `ms` toi ta'i lo selci'a
  ##   .i ri zmadu le traji `int` bu'u `JavaScript`
  ##   .i se ki'u bo ri cu selci'a
  ##   .i `now` cu cfari ca lo nu le papri cu cfari
  ##   .i se ki'u bo `now` na ka'e porsi lo se ciska be re papri
proc trimmed(text: cstring): cstring {.importjs: "#.trim()".}
  ## le selci'a poi se vimcu lo kunti pe le krasi .e le fanmo
proc partsKept(value: cstring): JsObject {.importjs: "(function(v) { " &
  "var m = /^(\\d+) (\\d+) ([^]+)/.exec(v); return m ? [+m[1], +m[2], m[3]] : null; })(#)".}
  ## le temci .e le stuzi be le korbi .e le selci'a ne'i pa vreji .a `null`


proc toKept(key: cstring): Kept =
  ## le se ciska poi le samtci cu ralte ke'a bu'u `key`
  ##   .i `text` cu kunti va'o lo nu no da cu zvati
  let parts = storedAt(key).partsKept
  if parts.isNull: return Kept(key: key, text: "")
  Kept(key: key, text: parts[2].to(cstring), time: parts[0].to(float), caret: parts[1].to(int))


proc keptAll(): seq[Kept] =
  ## ro se ciska be le prenu
  ##   .i le romoi se cenba cu pamoi
  ##   .i ri tcidu ro vreji
  ##   .i se ki'u bo le papri cu pilno ti ca le krasi .e lo nu le prenu cu kalri le liste kei po'o
  for key in keysStored(PREFIX_KEPT):
    let held = key.toKept
    if held.text.lengthUnits > 0: result.add held
  result.sort(proc(a, b: Kept): int = cmp(b.time, a.time))


proc noticed(text: cstring) =
  ## cusku pa selci'a ne'i le linji poi gapru le se ciska ze'a lo cmalu temci
  let notice = byId("notice")
  if notice.isNull: return
  quieted(false)
  notice.textContent = text
  notice.toggled("shown", false)
  discard notice.offsetWidth
  notice.toggled("shown", true)


proc recorded(text: cstring): cstring =
  ## le vreji be `text` .e le ca temci .e le stuzi be le korbi
  wall().join(cstring(" " & $max(0, CARET_KEPT) & " ")).join(text)


proc kept() =
  ## ralte le ca selci'a .e le stuzi be le korbi va'o lo nu ri denpa
  ##   .i pa kunti selci'a .a pa mupli poi na cenba cu se vimcu
  ##   .i pa vreji poi pa drata papri pu cenba ke'a cu stali
  ##   .i se ki'u bo ti cu cupra pa cnino vreji gi'e cirko no se ciska
  ##   .i le se jdima cu du lo nu re vreji cu simsa simxu ba lo nu re papri cu cenba pa selci'a
  ##   .i `KEPT_TEXT` cu cenba va'o lo nu le samtci cu curmi po'o
  ##   .i se ki'u bo pa nu na curmi cu cupra no drata vreji
  if not IS_KEEP_PENDING: return
  IS_KEEP_PENDING = false
  unlater(TIMER_KEPT)
  let
    text = CURRENT.text
    held = KEPT_KEY.toKept.text
  if held.lengthUnits > 0 and held != KEPT_TEXT:
    KEPT_KEY = cstring(PREFIX_KEPT).join(wall())
  if text.trimmed.lengthUnits == 0 or text in TEXTS_GIVEN:
    unstored(KEPT_KEY)
    KEPT_TEXT = ""
    return
  if storedTo(KEPT_KEY, text.recorded):
    (KEPT_TEXT, IS_UNKEPT_SAID) = (text, false)
    return
  if IS_UNKEPT_SAID: return
  IS_UNKEPT_SAID = true
  noticed(said(Caption.Unkept))


proc left() =
  ## ralte le ca selci'a .e le stuzi be le korbi ca lo nu le prenu cu cliva le papri
  ##   .i ji'a pa selci'a poi na cenba cu romoi se ralte
  ##   .i se ki'u bo le papri cu kalri ta'i le selci'a .e le stuzi poi le prenu pu catlu ke'a
  ##   .i pa vreji poi pa drata papri pu cenba ke'a cu stali
  kept()
  if KEPT_TEXT.lengthUnits > 0 and KEPT_TEXT == CURRENT.text and
      KEPT_KEY.toKept.text == KEPT_TEXT: storedTo(KEPT_KEY, KEPT_TEXT.recorded)


proc keptLater() =
  ## cpedu lo nu ralte le ca selci'a ba lo nu le prenu cu sisti lo nu ciska ze'a `PAUSE_KEPT`
  ##   .i pa selci'a poi na ponse pa vreji cu cpacu pa cnino vreji
  if KEPT_KEY.lengthUnits == 0:
    KEPT_KEY = cstring(PREFIX_KEPT).join(wall())
    KEPT_TEXT = ""
  IS_KEEP_PENDING = true
  unlater(TIMER_KEPT)
  TIMER_KEPT = later(Work.Typing, kept, PAUSE_KEPT)


proc changed(text: cstring, a: int, f = -1, is_shown = false) =
  ## cenba le selci'a gi'e pixra lo se tcidu poi muvdu gi'e cpedu lo nu tcidu
  ##   .i le selci'a cu se jarco ca le nu cenba to `textPatched` toi
  ##   .i ku'i le linji cu se pixra ca lo nu le gunka cu dunda le se tcidu be le selci'a
  ##       to `took` toi
  ##   .i va'o lo nu `is_shown` jetnu kei le stuzi cu jarco le selci'a
  ##   .i se ki'u bo le papri cu pixra ca le nu cenba
  ##   .i va'o lo nu le papri cu pixra ro selci'a kei ri cpedu lo nu tcidu pu lo nu pixra
  ##   .i ki'u bo le gunka cu tcidu ca lo nu le papri cu pixra to `#1457D4 a` toi
  ##   .i ku'i le se viska poi le se cpedu cu vasru ke'a cu se facki ta'i le pu pixra
  aheadNow()
  let
    (low, high, inserted) = diff(CURRENT.text, text)
    keep = some((a, if f < 0: a else: f, false))
  if is_shown or DRAWING.isNil or not textPatched(low, high, inserted):
    # pa valsi poi ca'o se ciska cu stali ca lo nu le papri cu pixra ro selci'a to `#1489D7` toi
    #   .i ki'u bo pa lerfu poi cfari pa kunti linji cu skari no valsi
    #   .i le se jdima cu du lo nu le pamoi lerfu be ri cu pixra le se viska
    let typed = if is_shown: -1 else: CARET_TYPED
    asked(textWanted(text, typed))
    let
      base = modelPending()
      (low_base, high_base, inserted_base) = diff(base.text, text)
    drawn(base.shifted(low_base, high_base, inserted_base, text), keep)
    if typed >= 0: (CARET_TYPED, IS_DRAW_PENDING) = (typed, true)
    return
  (CURRENT.text, CURRENT.is_moved) = (text, true)
  STACK.setLen 0
  paused()
  EDITOR.toggled("empty", text.lengthUnits == 0)
  selected(a, if f < 0: a else: f)
  IS_DRAW_PENDING = true
  asked(textWanted(CURRENT.text, CARET_TYPED))
  if CARET_TYPED < 0: aheadLater()


proc replaced(text: cstring, key: cstring = "", caret = 0) =
  ## basti le ca selci'a pa mupli .a pa se ciska be le prenu .a pa kunti selci'a to `#1561` toi
  ##   .i le gunka cu tcidu ri to `changed` toi
  ##   .i se ki'u bo le papri cu denpa no nu tcidu
  ##   .i le pu selci'a cu stali le samtci gi'e xruti ca lo nu xruti pa nu cenba
  ##   .i va'o lo nu le mupli pu se jarco kei le papri cu jarco le krasi be ri po'o
  if text == CURRENT.text:
    SELF.scrollTo(0, 0)
    return
  kept()
  UNDO.add Edit(text: CURRENT.text, a: max(0, CARET_KEPT), f: max(0, CARET_KEPT), key: KEPT_KEY)
  REDO.setLen 0
  (LAST_TYPE, LAST_AT, LAST_TIME) = (cstring(""), -1, 0.0)
  (KEPT_KEY, KEPT_TEXT) = (key, if key.lengthUnits == 0: cstring("") else: text)
  # le papri cu jarco le krasi be le cnino selci'a .a le linji pe le korbi
  #   .i ri jgari no pu linji
  (ANCHOR_KEPT, CARET_KEPT, TIME_HELD_END) = (caret, caret, 0.0)
  if ROOM > 0: roomSet(0)
  changed(text, caret, is_shown = true)
  SELF.scrollTo(0, 0)
  caretShown()


proc wordClosed() =
  ## mulno le valsi poi ca'o se ciska gi'e pixra le se tcidu be le ca selci'a to `#1489D7` toi
  ##   .i pa nu muvdu le korbi .a le cuxna fi lo bartu be le valsi cu mulno ri
  ##   .i ji'a pa nu pencu .a pa nu muvdu le papri fi le prenu cu go'i
  if CARET_TYPED < 0: return
  CARET_TYPED = -1
  if not IS_DRAW_PENDING: return
  asked(CURRENT.text)
  answeredAhead()


const KINDS_TYPED = [cstring("insertText"), "deleteContentBackward", "deleteContentForward",
    "deleteWordBackward", "deleteWordForward"]
  ## lo klesi be lo nu ciska poi pa valsi cu ca'o se ciska ba ke'a to `#1489D7` toi
  ##   .i pa nu cpacu .a pa nu xruti .a pa nu vimcu fi le vreji cu ciska no valsi


proc edited(low, high: int, inserted: cstring, kind: cstring, was: Option[(int, int, bool)]) =
  ## basti le pagbu be le selci'a `inserted`
  ##   .i lo lerfu poi se ciska ba lo lerfu cu se xruti kansa
  aheadNow()  # pu lo nu `CARET_TYPED` cu cenba ki'u lo nu `answeredAhead` cu tcidu `CARET_TYPED`
  let
    old = CURRENT.text
    time = now()
  if low == high and inserted.lengthUnits == 0:
    drawn(modelPending(), some((low, low, false)))
    return
  keptLater()
  var is_space = false
  for k in 0 ..< inserted.lengthUnits:
    if inserted.isSpace(k): is_space = true
  let is_joined = kind == "insertText" and LAST_TYPE == kind and LAST_AT == low and low == high and
      time - LAST_TIME < 1000 and not is_space
  if not is_joined:
    UNDO.add Edit(text: old, a: if was.isSome: was.get[0] else: low,
        f: if was.isSome: was.get[1] else: high, key: KEPT_KEY)
  if UNDO.len > 200: UNDO.delete(0)
  REDO.setLen 0
  (LAST_TYPE, LAST_AT, LAST_TIME) = (kind, low + inserted.lengthUnits, time)
  # pa valsi cu ca'o se ciska va'o lo nu pa lerfu cu se ciska gi'a se vimcu gi'e lidne le korbi
  #   .i pa kunti lerfu .a pa nu cpacu .a pa nu xruti cu mulno le valsi to `#1489D7` toi
  let
    text = old.slice(0, low).join(inserted).join(old.slice(high, old.lengthUnits))
    at = low + inserted.lengthUnits
  CARET_TYPED = if kind in KINDS_TYPED and at > 0 and not text.isSpace(at - 1): at else: -1
  changed(text, at)
  caretShown()


proc history(source: var seq[Edit], goal: var seq[Edit]) =
  ## xruti pa nu cenba gi'a rapli pa nu cenba
  if source.len == 0: return
  CARET_TYPED = -1  # pa nu xruti cu mulno le valsi poi ca'o se ciska to `#1489D8` toi
  let
    edit = source.pop
    chosen = selectionOffsets()
    (a, f) = if chosen.isSome: (chosen.get[0], chosen.get[1])
      else: (CURRENT.text.lengthUnits, CURRENT.text.lengthUnits)
  goal.add Edit(text: CURRENT.text, a: a, f: f, key: KEPT_KEY)
  (LAST_TYPE, LAST_AT, LAST_TIME) = (cstring(""), -1, 0.0)
  if edit.key != KEPT_KEY:
    kept()
    (KEPT_KEY, KEPT_TEXT) = (edit.key, edit.text)
  changed(edit.text, edit.a, edit.f)
  if KEPT_KEY.lengthUnits > 0: keptLater()
  caretShown()


proc toTarget(event: JsObject): Option[(int, int)] =
  ## le stuzi pe le selci'a poi le nu fasnu cu cmene ke'a
  let ranges = event.getTargetRanges().to(seq[JsObject])
  if ranges.len == 0 or not EDITOR.contains(ranges[0].startContainer).to(bool):
    return none((int, int))
  let
    a = toOffset(ranges[0].startContainer, ranges[0].startOffset.to(int))
    b = toOffset(ranges[0].endContainer, ranges[0].endOffset.to(int))
  some((min(a, b), max(a, b)))


proc readBack(): (cstring, int) =
  ## le selci'a poi le stuzi cu ca jarco ke'a ku'o .e le stuzi pe le cuxna ne'i ri
  ##   .i lo samtci pe lo jbobatke cu ka'e ciska bu'u le papri ca lo nu basti
  let
    sel = selection()
    focus = if sel.rangeCount.to(int) > 0: sel.focusNode else: nil
    at = sel.focusOffset.to(int)
  var
    text = ""
    caret = -1
  proc walk(node: JsObject) =
    if node.nodeType.to(int) == 3:
      if node == focus: caret = cstring(text).lengthUnits + min(at, node.length.to(int))
      text.add $node.data.to(cstring)
      return
    if node.nodeType.to(int) != 1 or node.hasClass("ann"): return
    if node.tagName.to(cstring) == "BR":
      if not node.hasClass("ph"): text.add "\n"
      return
    let kids = node.childNodes.to(seq[JsObject])
    for k, kid in kids:
      if node == focus and k == at: caret = cstring(text).lengthUnits
      walk(kid)
    if node == focus and at >= kids.len: caret = cstring(text).lengthUnits
  walk(EDITOR)
  let read = cstring(text)
  (read, if caret < 0: read.lengthUnits else: caret)


proc adopted(was: Option[(int, int, bool)]) =
  ## punji le selci'a poi le stuzi cu jarco ke'a
  ##   .i va'o lo nu le se tcidu cu muvdu kei .e lo nu no se cpedu cu denpa kei le papri cu cpedu
  let (text, caret) = readBack()
  if text == CURRENT.text:
    drawn(modelPending(), some((caret, caret, false)))
    if CURRENT.is_moved and not (IS_BUSY or IS_WANTED): asked(CURRENT.text)
    return
  keptLater()
  UNDO.add Edit(text: CURRENT.text, a: if was.isSome: was.get[0] else: caret,
      f: if was.isSome: was.get[1] else: caret, key: KEPT_KEY)
  REDO.setLen 0
  (LAST_TYPE, LAST_AT, LAST_TIME) = (cstring(""), -1, 0.0)
  changed(text, caret, is_shown = true)



#[ ni'o ni'o ni'o lo nu tcidu ne'i le gunka ]#

proc copied(text: cstring, caption: Caption)


proc took(model: Model) =
  ## pixra lo se tcidu pe pa selci'a
  ##   .i pa se tcidu pe pa pu selci'a cu muvdu ja'i ro nu cenba poi ba fasnu
  ##   .i ku'i ri na basti pa se tcidu poi na muvdu
  if IS_COMPOSING: return
  # pa se tcidu pe le ca selci'a cu se pixra ca lo nu klama to `#1489` toi
  #   .i pa se tcidu pe pa pu selci'a cu denpa lo se tcidu pe le ca selci'a
  #   .i ro se tcidu cu denpa lo nu le valsi poi ca'o se ciska cu mulno to `#1489D7` toi
  if IS_DRAW_PENDING:
    ANSWER_PENDING = some(model)
    if CARET_TYPED >= 0: return
    if model.text == CURRENT.text: drawnPending()
    elif not (IS_BUSY or IS_WANTED): asked(CURRENT.text)
    return
  if model.text == CURRENT.text:
    # pa se tcidu pe le mintu selci'a cu ralte le se cuxna mu'u lo nu tcidu fi `NIF` mu'i le tricu
    #   .i le se tcidu pe pa muvdu selci'a cu cenba lo stuna'u
    #   .i se ki'u bo ri ralte no da
    #   .i le pagbu be le korbi cu se pixra ca le ca pixra
    #   .i ro drata pagbu poi cenba cu jgari le pu pixra be vo'a to `#1489D7` toi
    let
      key = if DRAWING.isNil or CURRENT.is_moved: none(Key) else: DRAWING.clicked
      (keep, top) = (selectionOffsets(), caretTop(EDITOR))
    if not model.redrawnUnits(keep, true, unitCaret()): drawn(model, keep) else: structured()
    caretHeld(top)
    # le se cuxna cu zvati lo gapru be le karda ne'i lo cmalu skami to `revealed` toi
    #   .i se ki'u bo le papri cu na jgari le linji pe le korbi va'o lo nu pa karda cu kalri
    if key.isSome and not DRAWING.isNil:
      DRAWING.picked(key.get)
      if isNarrow(): TIME_HELD_END = 0.0
    if IS_NIF_WANTED and model.waiting == 0 and model.nif.lengthUnits > 0:
      IS_NIF_WANTED = false
      copied(model.nif, Caption.CopyNif)
    return
  if not CURRENT.is_moved: return
  let
    (low, high, inserted) = diff(model.text, CURRENT.text)
    top = caretTop(EDITOR)
  drawn(model.shifted(low, high, inserted, CURRENT.text), selectionOffsets())
  caretHeld(top)
  if not (IS_BUSY or IS_WANTED): asked(CURRENT.text)


proc nifJoined(): cstring =
  ## le selci'a be fi `NIF` be'o pe ro ju'agri pe `JOB_PARAGRAPHS` .a lo kunti selci'a
  ##   .i ri kunti va'o lo nu le nu tcidu pe `ASKED` cu na ciska fi `NIF`
  if not IS_STRUCTURED_ASKED: return ""
  var lines = @[cstring(HEADER)]
  for paragraph in JOB_PARAGRAPHS: lines.add paragraph.nif.to(cstring)
  lines.joined


proc toModelJob(waiting: int): Model =
  ## le se tcidu be ro ju'agri pe `JOB_PARAGRAPHS` to `#1457D4 a` toi
  ##   .i ri fukpi ro valsi .e ro linji pe ro ju'agri ca ro nu pilno
  ##   .i se ki'u bo `paragraphsTaken` cu pilno ri va'o lo nu le pixra na vasru ro ju'agri po'o
  result = Model(text: TEXT_ASKED, is_placed: true, waiting: waiting, nif: nifJoined())
  result.toJs.paragraphsMerged(JOB_PARAGRAPHS, newSeq[Counts](JOB_PARAGRAPHS.len),
      newSeq[Counts](JOB_PARAGRAPHS.len))


proc jobShown(added: seq[JsObject], waiting: int) =
  ## basti ro ju'agri pe `added` ne'i le se tcidu .e le pixra to `#1457D4 a` toi
  ##   .i va'o lo nu le pixra cu vasru le selci'a pe le nu tcidu kei le papri cu basti ro ju'agri
  ##       poi na mintu le se tcidu be ri po'o to `blocksFound` toi
  ##   .i se ki'u bo ro pagbu pe pa ju'agri poi na cenba cu stali le dacti .e le linji be vo'a
  ##   .i ku'i va'o lo drata fasnu ku le papri cu pixra le se tcidu be ro ju'agri ta'i `took`
  ##   .i ti sutra pluta ca ro pagbu be lo se spuda
  ##   .i le temci cu zenba ta'i le klani be lo ju'agri .e lo valsi .e lo linji pe le selci'a
  ##   .i ro pixra pe ti cu jgari le linji pe le korbi to `#1489D5 c` toi
  ##   .i ki'u bo pa pagbu poi klama ba le temci pe `TIME_HELD` cu muvdu no linji pe le korbi
  IS_JOB_PENDING = false
  let view = DRAWING
  if view.isNil or IS_COMPOSING or IS_DRAW_PENDING or view.is_whole or
      CURRENT.text != TEXT_ASKED or view.model.text != TEXT_ASKED:
    took(toModelJob(waiting))
    return
  let blocks = view.model.toJs.blocksFound(added)
  if blocks.isNone:
    took(toModelJob(waiting))
    return

  # le papri cu basti ro ju'agri poi na mintu le se tcidu be ri po'o
  var (shown, ats, removed) = (newSeq[JsObject](), newSeq[Counts](), newSeq[Counts]())
  for k, paragraph in added:
    if blocks.get.is_same[k]: continue
    shown.add paragraph
    ats.add blocks.get.ats[k]
    removed.add blocks.get.removed[k]
  let (units_old, nif, lists_old) = (view.units, nifJoined(), view.model.toJs.cloned)
  for model in [CURRENT.toJs, view.model.toJs]:
    if shown.len > 0: model.paragraphsMerged(shown, ats, removed)
    model.waiting = waiting
    model.is_moved = false
    model.nif = nif

  # le klani be ro jgena .e ro bridi cu se kancu ta'i ro ju'agri ca lo nu le romoi pagbu cu klama
  #   .i ki'u bo `paragraphsMerged` na djuno le klani be lo jgena pe lo ju'agri poi se basti
  if waiting == 0:
    var (rows, nodes, sentences) = (0, 0, 0)
    for paragraph in JOB_PARAGRAPHS:
      rows = max(rows, paragraph.model.rows.to(int))
      nodes += paragraph.model.nodes.to(int)
      sentences += paragraph.model.sentences.to(int)
    for model in [CURRENT.toJs, view.model.toJs]:
      (model.rows, model.nodes, model.sentences) = (rows, nodes, sentences)
  # pa pagbu poi le papri cu basti no ju'agri be ke'a cu cenba le selci'a be fi `NIF` po'o
  #   .i se ki'u bo le tricu cu se pixra ca ri
  let top = caretTop(EDITOR)
  if shown.len == 0:
    CURRENT.drawnAround(none((int, int, bool)))
    structured()
  elif view.paragraphsShown(units_old, shown, ats, removed, lists_old):
    CURRENT.drawnAround(none((int, int, bool)))
    structured()
  else: drawn(CURRENT, selectionOffsets())
  caretHeld(top)
  if IS_NIF_WANTED and waiting == 0 and nif.lengthUnits > 0:
    IS_NIF_WANTED = false
    copied(nif, Caption.CopyNif)


proc paragraphsTaken(id: int, added: seq[JsObject], waiting: int) =
  ## jmina ro ju'agri pe `added` le se tcidu pe le nu tcidu `id` gi'e pixra ri to `#1457D4 a` toi
  ##   .i pa pagbu pe le ca selci'a poi klama ca lo nu le nu pixra cu denpa cu se pixra ta'i
  ##       `drawnPending`
  ##   .i ki'u bo le papri na pixra le linji pu lo nu le gunka cu tcidu le ca selci'a to `took` toi
  ##   .i ti sutra pluta ca ro pagbu be lo se spuda

  # jmina ro ju'agri le liste pe le nu tcidu ta'i le porsi pe le selci'a
  if id != JOB_TAKEN:
    (JOB_TAKEN, IS_JOB_PENDING) = (id, false)
    JOB_PARAGRAPHS.setLen 0
  var
    paragraphs: seq[JsObject]
    k = 0
  for paragraph in added:
    let s = paragraph.s.to(int)
    while k < JOB_PARAGRAPHS.len and JOB_PARAGRAPHS[k].s.to(int) < s:
      paragraphs.add JOB_PARAGRAPHS[k]
      inc k
    paragraphs.add paragraph
  while k < JOB_PARAGRAPHS.len:
    paragraphs.add JOB_PARAGRAPHS[k]
    inc k
  JOB_PARAGRAPHS = paragraphs
  JOB_WAITING = waiting

  # ro pagbu cu denpa lo nu le valsi poi ca'o se ciska cu mulno to `#1489D7` toi
  #   .i ki'u bo le papri cu cenba no da ca lo nu le prenu cu ciska pa valsi
  #   .i ku'i le papri cu jmina ro ju'agri le liste ca lo nu klama
  if CARET_TYPED >= 0 and IS_DRAW_PENDING:
    IS_JOB_PENDING = true
    return

  # pa pagbu pe le selci'a pe le nu ciska cu se pixra ca lo nu klama to `#1489` toi
  #   .i le papri cu pixra le se tcidu poi muvdu pu lo nu basti ro ju'agri pe `JOB_PARAGRAPHS`
  if IS_DRAW_PENDING and not IS_COMPOSING and CURRENT.text == TEXT_ASKED:
    IS_JOB_PENDING = true
    drawnPending()
    return
  jobShown(if IS_JOB_PENDING: JOB_PARAGRAPHS else: added, waiting)


proc viewShown(): Slice[int] =
  ## le stuzi be le selci'a poi le papri cu jarco ke'a ta'i `UTF-16` to `#1430` toi
  ##   .i ri cfari bu'u le pamoi pagbu poi se viska gi'e fanmo bu'u le romoi pagbu poi se viska
  ##   .i va'o lo nu le papri cu jarco no pagbu kei dunda ro selci'a
  ##   .i le papri cu sisku ro pagbu ta'i lo nu fendi re roi ki'u lo nu ro pagbu cu se porsi ta'i
  ##       le stuzi be ri ne'i le papri to `#1457D4 a` toi
  ##   .i se ki'u bo ri tcidu le stuzi be lo pagbu poi zmadu lo re logji be le klani be ro pagbu
  ##       no roi
  ##   .i ji'a ri na sisku pa dacti bu'u pa stuzi pe le se viska
  ##   .i pa nu sisku cu ganra ro dacti ba pa nu ciska gi'e temci `10 ms`
  ##   .i ku'i pa nu tcidu le stuzi be pa pagbu cu temci `0.1 ms` ba pa nu ciska
  ##   .i ti se merli ne'i `Chromium` ca li 2026 pi'e 12 pi'e 18
  let
    view = DRAWING
    whole = 0 .. CURRENT.text.lengthUnits
  if view.isNil or view.units.len == 0 or view.elements.len != view.units.len or
      view.chunks.len == 0: return whole
  let
    rect = EDITOR.rect
    height = heightView()
  if rect.bottom.to(float) <= 0 or rect.top.to(float) >= height: return whole

  # le pamoi girzu .e le pamoi pagbu poi le cnita be ke'a cu zvati le se viska
  #   .i le papri cu sisku le girzu pu le pagbu to `WORDS_CHUNK` toi
  #   .i ki'u bo ri tcidu le stuzi be no pagbu pe pa darno girzu
  var (a, b) = (0, view.chunks.high)
  while a < b:
    let middle = (a + b) div 2
    if view.chunks[middle].rect.bottom.to(float) > 0: b = middle else: a = middle + 1
  var reach = view.unitsChunk(a)
  (a, b) = (reach.a, reach.b)
  while a < b:
    let middle = (a + b) div 2
    if view.elements[middle].rect.bottom.to(float) > 0: b = middle else: a = middle + 1
  let first = a

  # le romoi girzu .e le romoi pagbu poi le gapru be ke'a cu zvati le se viska
  (a, b) = (0, view.chunks.high)
  while a < b:
    let middle = (a + b + 1) div 2
    if view.chunks[middle].rect.top.to(float) < height: a = middle else: b = middle - 1
  reach = view.unitsChunk(a)
  (a, b) = (max(reach.a, first), reach.b)
  while a < b:
    let middle = (a + b + 1) div 2
    if view.elements[middle].rect.top.to(float) < height: a = middle else: b = middle - 1
  min(view.units[first].s, whole.b) .. min(view.units[max(a, first)].e, whole.b)


proc viewSent() =
  ## benji le stuzi poi se viska le gunka ca lo nu ri ca'o tcidu to `#1430` toi
  ##   .i pa notci po'o cu se benji ca pa pixra
  if IS_VIEW_PENDING or WORKER.isNil: return
  IS_VIEW_PENDING = true
  discard framed(Work.Reading, proc() =
    IS_VIEW_PENDING = false
    if not IS_BUSY or WORKER.isNil: return
    let (view, notice) = (viewShown(), emptyObject())
    notice.kind = cstring("view")
    (notice.view_a, notice.view_b) = (view.a, view.b)
    WORKER.postMessage(notice))


proc sent() =
  ## dunda le selci'a poi cpedu lo nu tcidu le gunka
  IS_BUSY = true
  IS_WANTED = false
  inc ASKED
  let ask = emptyObject()
  ask.id = ASKED
  ask.text = WANTED
  ask.is_structured = IS_STRUCTURE or IS_NIF_WANTED
  (TEXT_ASKED, IS_STRUCTURED_ASKED, IS_JOB_PENDING) = (WANTED, IS_STRUCTURE or IS_NIF_WANTED, false)
  VIEW_ASKED = viewShown()
  ask.view_a = VIEW_ASKED.a
  ask.view_b = VIEW_ASKED.b
  PART_FIRST = (-1, Model())
  WORKER.postMessage(ask)


proc asked(text: cstring) =
  ## cpedu lo nu tcidu le selci'a ne'i le gunka
  ##   .i va'o lo nu le papri cu ponse no gunka kei le papri cu tcidu ba lo nu le nu ciska cu denpa
  WANTED = text
  IS_WANTED = true
  # pa selci'a poi le gunka ca'o tcidu ke'a gi'a pu tcidu ke'a cu se tcidu no roi to `#1489D7` toi
  #   .i ki'u bo pa kunti lerfu poi le gunka pu tcidu ke'a cu cpedu no nu tcidu
  #   .i ku'i pa nu tcidu poi na ciska fi `NIF` cu na basti pa nu tcidu poi sarcu le tricu
  let is_structured = IS_STRUCTURE or IS_NIF_WANTED
  if (not WORKER.isNil and text == TEXT_ASKED and (IS_BUSY or IS_JOB_PENDING) and
      (IS_STRUCTURED_ASKED or not is_structured)) or
      (WORKER.isNil and ANSWER_PENDING.isSome and ANSWER_PENDING.get.text == text and
      (ANSWER_PENDING.get.nif.lengthUnits > 0 or not is_structured)):
    IS_WANTED = false
    return
  if not WORKER.isNil:
    if not IS_BUSY: sent()
    return
  unlater(TIMER)
  TIMER = later(Work.Reading, proc() =
    if not IS_WANTED: return
    IS_WANTED = false
    took(WANTED.toModelCached(IS_STRUCTURE or IS_NIF_WANTED)), PAUSE)


proc spawnedWorker(script: cstring, name: cstring): JsObject {.importjs:
  "(function(s, n) { try { return new Worker(URL.createObjectURL(new Blob([s], { " &
  "type: 'text/javascript' })), { name: n }); } catch (e) { return null; } })(#, #)".}
  ## zbasu pa gunka fi le samtci to `null` va'o lo nu le papri cu to'e curmi toi


proc started*(script: cstring) =
  ## zbasu le gunka
  ##   .i le gunka cu jarco le se tcidu pe ro selci'a poi le papri cu cpedu
  let worker = spawnedWorker(script, NAME_WORKER)
  if worker.isNull: return
  worker.onmessage = proc(event: JsObject) =
    timed(Work.Reading):
      if event.data.isNull or event.data.id.isUndefined: return
      let
        data = event.data
        id = data.id.to(int)
        is_part = data.is_part.to(bool)
      PARAGRAPHS_READ = data.reads.to(int)

      # le papri cu cpedu le selci'a poi denpa ca lo nu le gunka cu dunda pa pagbu .a pa se spuda
      #   .i ku'i le papri cu cpedu no da ca lo nu le gunka cu ca'o tcidu le romoi nu cpedu
      if is_part: inc PARTS
      else:
        inc ANSWERS
        if id == ASKED: IS_BUSY = false
      if IS_WANTED and (is_part or not IS_BUSY): sent()

      # le papri cu jmina ro ju'agri pe le se spuda be le romoi nu cpedu po'o to `#1457D4 a` toi
      #   .i pa se spuda be pa pu nu cpedu cu se vimcu
      #   .i ki'u bo le pamoi pagbu be le romoi nu cpedu cu vasru ro ju'agri poi le gunka pu tcidu
      if id != ASKED: return
      let start = now()
      paragraphsTaken(id, data.paragraphs.to(seq[JsObject]), data.waiting.to(int))
      if is_part and PART_FIRST[0] < 0:
        PART_FIRST = (PARAGRAPHS_READ, toModelJob(data.waiting.to(int)))

      # le papri cu benji pa notci pe `taken` le gunka ba lo nu pixra pa pagbu to `#1430` toi
      #   .i le notci cu vasru le temci poi le nu pixra cu pilno ke'a
      #   .i se ki'u bo le gunka cu denpa ze'a ri pu lo nu benji le bavla'i pagbu
      if not is_part: return
      let taken = emptyObject()
      taken.kind = cstring("taken")
      taken.id = id
      taken.cost = now() - start
      worker.postMessage(taken)
  worker.onerror = proc(event: JsObject) =
    worker.terminate()
    if WORKER == worker:
      WORKER = nil
      IS_BUSY = false
      asked(CURRENT.text)
  WORKER = worker
  if IS_WANTED: sent()



#[ ni'o ni'o ni'o lo se zukte pe le papri pe lo nu ciska ]#

proc caretWord(): Option[int] =
  ## le valsi poi le korbi cu zvati ke'a
  ##   .i va'o lo nu le korbi cu zvati no valsi kei le valsi poi lidne le korbi cu se cuxna
  ##   .i va'o lo nu le korbi cu zvati lo bartu be le selci'a kei le stuzi `CARET_KEPT` cu se pilno
  ##   .i dunda no da va'o lo nu le selci'a cu vasru no valsi .a lo nu le korbi pu zvati no stuzi
  ##   .i pa valsi poi ca'o se ciska cu pixra no da to `#1489D7` toi
  if CARET_TYPED < 0: drawnPending()
  let
    chosen = selectionOffsets()
    at = if chosen.isSome: chosen.get[1] else: CARET_KEPT
  if at < 0 or CURRENT.words.len == 0: return none(int)
  var found = 0
  for i in 0 ..< CURRENT.words.len:  # `for word in CURRENT.words` cu fukpi ro valsi
    if CURRENT.words[i].s <= at: found = i
  some(found)


proc wordsIn(view: View, key: Key): Slice[int] =
  ## ro valsi pe pa pagbu
  if key.is_word: key.index .. key.index
  else: view.model.bars[key.index].first .. view.model.bars[key.index].last


proc returned(should_show = true) =
  ## xruti le cuxna pe le batke le selci'a ba pa nu cuxna pa pagbu to `#1561` toi
  ##   .i ba ri le korbi cu zvati le se cuxna
  ##   .i se ki'u bo le batke pe lo nu ciska cu zukte bu'u le stuzi poi le prenu cu catlu ke'a
  ##   .i ku'i le korbi poi zvati ne'i le se cuxna cu na muvdu
  ##   .i va'o lo nu `should_show` na jetnu kei le papri cu na muvdu ki'u lo nu le prenu cu catlu
  ##       le tricu
  ##   .i pa nu pencu cu rinka no da to `IS_TOUCHED` toi
  ##   .i `revealed` cu muvdu le papri ne'i lo cmalu skami va'o lo nu pa karda cu kalri
  ##   .i se ki'u bo le vi nu xruti cu na sisti le nu muvdu
  if IS_TOUCHED or EDITOR.isNull: return
  # le samtci cu punji le korbi le krasi ca lo nu le selci'a cu cpacu le cuxna pe le batke
  #   .i se ki'u bo le stuzi be le cuxna cu se tcidu pu ri
  let is_outside = selectionOffsets().isNone
  EDITOR.focusedStill
  if is_outside: selected(max(0, ANCHOR_KEPT), max(0, CARET_KEPT))
  # `caretWord` cu pixra le se tcidu poi denpa
  #   .i se ki'u bo le se cuxna cu se tcidu ba ri to `#1489` toi
  #   .i ki'u bo le cnino pixra cu ka'e ponse no se cuxna .a pa drata stuna'u be le valsi
  if not DRAWING.isNil and DRAWING.clicked.isSome:
    let word = caretWord()
    if DRAWING.clicked.isSome:
      let
        words = DRAWING.wordsIn(DRAWING.clicked.get)
        at = CURRENT.words[words.a].s
      if word.isNone or word.get notin words: selected(at, at)
  let is_revealed = isNarrow() and not DRAWING.isNil and DRAWING.clicked.isSome
  if should_show and not is_revealed: caretShown()


proc followed() =
  ## cuxna le valsi pe le korbi va'o lo nu pa karda cu kalri to `#1561` toi
  ##   .i se ki'u bo le karda cu ctuca ro valsi poi le korbi cu klama ke'a
  RAF_FOLLOWED = 0
  if DRAWING.isNil or DRAWING.clicked.isNone: return
  # `caretWord` cu pixra le se tcidu poi denpa gi'e se ki'u bo ka'e ganlo le karda to `#1657` toi
  let word = caretWord()
  if word.isNone or DRAWING.clicked.isNone: return
  let key = Key(is_word: true, index: word.get)
  if DRAWING.clicked.get == key: return
  STACK.setLen 0
  DRAWING.picked(key)


proc followedLater() =
  ## cpedu lo nu zukte `followed` ca le bavla'i nu pixra
  ##   .i se ki'u bo le korbi cu muvdu pu lo nu le karda cu cenba
  ##   .i pa nu pixra cu rinka pa nu cenba po'o ca lo nu pa batke cu rapli
  ##   .i pa nu ciska cu cpedu no da ki'u lo nu le karda cu na raktu le prenu
  if DRAWING.isNil or DRAWING.clicked.isNone or RAF_FOLLOWED != 0: return
  RAF_FOLLOWED = framed(Work.Controls, followed)


proc followedNow() =
  ## `followed` pu lo nu pa batke cu cuxna pa drata pagbu
  if RAF_FOLLOWED == 0: return
  unframed(RAF_FOLLOWED)
  followed()


proc openedAtCaret(): bool =
  ## kalri le karda be le valsi pe le korbi va'o lo nu no karda cu kalri
  ##   .i dunda `true` va'o lo nu ri kalri
  if DRAWING.isNil or DRAWING.clicked.isSome: return false
  let word = caretWord()
  if word.isNone: return false
  STACK.setLen 0
  DRAWING.picked(Key(is_word: true, index: word.get))
  true


proc widened() =
  ## cuxna le valsi pe le korbi .a le linji poi traji lo ka cmalu gi'e vasru le se cuxna
  ##   .i le pu se cuxna cu se punji `STACK` mu'i `narrowed`
  if DRAWING.isNil or openedAtCaret() or DRAWING.clicked.isNone: return
  let
    view = DRAWING
    chosen = view.clicked.get
  var wider = -1
  if chosen.is_word:
    for bar in view.lookups.chains[chosen.index]:
      if wider < 0 or view.model.bars[bar].height < view.model.bars[wider].height: wider = bar
  else: wider = view.model.bars[chosen.index].parent
  if wider < 0: return
  STACK.add chosen
  view.picked(Key(is_word: false, index: wider))


proc narrowed() =
  ## cuxna le pu se cuxna poi `widened` punji ke'a .a le pagbu poi vasru le korbi
  ##   .i cuxna le pamoi pagbu va'o lo nu no pagbu cu vasru le korbi
  if DRAWING.isNil or openedAtCaret() or DRAWING.clicked.isNone: return
  if STACK.len > 0:
    DRAWING.picked(STACK.pop)
    return
  let word = caretWord()  # `caretWord` cu ka'e basti `DRAWING` gi'e se ki'u bo pamoi
  if DRAWING.clicked.isNone or DRAWING.clicked.get.is_word: return
  let parts = DRAWING.parted(DRAWING.clicked.get.index)
  if parts.len == 0: return
  var found = parts[0]
  for part in parts:
    if word.isSome and word.get in DRAWING.wordsIn(part): found = part
  DRAWING.picked(found)


proc sidled(step: int) =
  ## cuxna le pagbu poi prula'i ja bavla'i le se cuxna ja'i `step`
  ##   .i ba bo `narrowed` cu cuxna no pu se cuxna
  if DRAWING.isNil or DRAWING.clicked.isNone: return
  let found = DRAWING.sibling(DRAWING.clicked.get, step)
  if found.isNone: return
  STACK.setLen 0
  DRAWING.picked(found.get)


proc redrawn() =
  ## rapypixra le se tcidu gi'e cuxna le pu se cuxna
  ##   .i ki'u bo lo nu cuxna lo bangu .a lo pagbu be le pixra cu na ganlo le ctuca
  let key = if DRAWING.isNil: none(Key) else: DRAWING.clicked
  drawn(modelPending(), selectionOffsets())
  if key.isSome and not DRAWING.isNil: DRAWING.picked(key.get)


proc meant(is_meaning: bool) =
  ## cuxna lo cmene be lo stuzi .a lo klesi be ro sumti gi'e rapypixra le se tcidu to `#1186` toi
  IS_MEANING = is_meaning
  for node in DOCUMENT_PAGE.queryAll("[data-reading]"):
    node.attribute("aria-pressed", if (node.attributeOf("data-reading") == "meaning") ==
        is_meaning: cstring("true") else: cstring("false"))
  redrawn()


proc spoke(language: Language, is_drawn = true) =
  ## cuxna le bangu pe ro cmene gi'e ralte ri
  ##   .i ro stuzi poi vasru `data-caption` cu ciska le cmene ta'i le bangu
  ##   .i ro stuzi poi vasru `data-label` cu ponse le cmene ta'i le bangu ne'i `aria-label`
  ##   .i ro tanxe poi vasru `data-hint` cu ponse le cmene ta'i le bangu ne'i `placeholder`
  ##   .i va'o lo nu `is_drawn` jetnu kei le papri cu rapypixra le se tcidu
  LANGUAGE_SHOWN = language
  let code = cstring($language)
  storedTo(KEY_LANGUAGE, code)
  for node in DOCUMENT_PAGE.queryAll(".page"): node.attribute("lang", code)
  for node in DOCUMENT_PAGE.queryAll("[data-caption]"):
    node.textContent = cstring(CAPTIONS[parseEnum[Caption]($node.attributeOf("data-caption"))][
        language])
  for node in DOCUMENT_PAGE.queryAll("[data-label]"):
    node.attribute("aria-label", cstring(CAPTIONS[parseEnum[Caption]($node.attributeOf(
        "data-label"))][language]))
  for node in DOCUMENT_PAGE.queryAll("[data-hint]"):
    node.attribute("placeholder", cstring(CAPTIONS[parseEnum[Caption]($node.attributeOf(
        "data-hint"))][language]))
  for node in DOCUMENT_PAGE.queryAll("[data-language]"):
    node.attribute("aria-pressed", if node.attributeOf("data-language") == code: cstring("true")
        else: cstring("false"))
  byId("editor").attribute("data-blank", said(Caption.Blank))
  if is_drawn: redrawn()



#[ ni'o ni'o ni'o le tricu pe le papri pe lo nu ciska ]#

proc boxName(model: Model, lookups: Lookups, bar: int): string =
  ## le cmene be pa linji ne'i le tanxe be le tricu
  ##   .i pa sumti poi zvati pa stuzi pe le bridi cu ponse le cmene be le stuzi mu'u `b1 of barda`
  ##   .i le namcu cu namcu le stuzi be le selbri poi lo cmavo be `SE` cu galfi ke'a
  ##       to `D4 b` pe `#1186` toi
  ##   .i pa drata linji cu ponse le sampu cmene be le klesi be ri to `NAMES_CATEGORY` toi
  ##   .i ti tcidu ro stuzi poi cfari le pamoi valsi pe le linji po'o to `#1489` toi
  ##   .i se ki'u bo le tricu be pa jufra cu tcidu no drata jufra
  var cached = (-1, Lettering())
  for k in lookups.lut_places_by_first[model.bars[bar].first]:
    template found: untyped = model.places[k]
    if not found.basis.isBridiPlace or lookups.sumtiBar(found) != some(bar): continue
    if result.len > 0: result.add " · "
    result.add ofSelbri(LANGUAGE_SHOWN, model.lettersHead(lookups, cached, found.head),
        found.position, model.selbri(lookups, found))
  if result.len == 0: result = NAMES_CATEGORY[Category(model.bars[bar].category)][LANGUAGE_SHOWN]


proc leafRole(model: Model, lookups: Lookups, word: int): string =
  ## le stuzi be pa valsi poi pa sumti cu vasru ke'a po'o
  var cached = (-1, Lettering())
  for k in lookups.lut_places_by_first[word]:
    template found: untyped = model.places[k]
    if found.first != found.last or not found.basis.isBridiPlace: continue
    result = ofSelbri(LANGUAGE_SHOWN, model.lettersHead(lookups, cached, found.head),
        found.position, model.selbri(lookups, found))


proc boxed(view: View, bar: int, path: seq[int]): JsObject =
  ## pa tanxe be pa linji .e ro pagbu be ri
  ##   .i ro tanxe cu jarco le sampu cmene .e le javni pe `CLL 21.1`
  template model: untyped = view.model
  let
    seen = model.bars[bar]
    head = created("span")
    row = spanned("div", "r")
  result = spanned("div", "n")
  result.attribute("data-b", cstring($bar))
  result.attribute("tabindex", "0")
  result.attribute("role", "button")
  head.append spanned("span", "lab", cstring(model.boxName(view.lookups, bar))).voiced
  head.append texted(" ")
  head.append spanned("span", "rule", seen.rule)
  result.append head
  if bar in path:
    result.toggled("on", true)
    result.styled("--k", HUE_CATEGORY[Category(seen.category)])
  result.toggled("here", path.len > 0 and bar == path[^1])
  for part in view.parted(bar):
    if not part.is_word:
      row.append view.boxed(part.index, path)
      continue
    let
      word = model.words[part.index]
      role = model.leafRole(view.lookups, part.index)
      leaf = spanned("div", "lf")
    leaf.attribute("data-w", cstring($part.index))
    leaf.attribute("tabindex", "0")
    leaf.attribute("role", "button")
    leaf.append spanned("span", cstring("w " & $CLASS_GROUP[Group(word.group)]), word.text).lojbanic
    leaf.append spanned("span", "sm", cstring($word.gloss & (if role.len > 0:
        " · " & role else: ""))).voiced
    row.append leaf
  result.append row


proc focusWord(view: View): Option[int] =
  ## le valsi poi le tricu cu jarco le jufra pe ke'a
  ##   .i va'o lo nu pa da se cuxna kei le valsi cu pagbu le se cuxna
  ##   .i va'o lo nu no da se cuxna kei le valsi cu zvati le korbi
  ##   .i va'o lo nu no korbi cu zvati kei le valsi cu du le pamoi valsi
  if view.clicked.isSome:
    let chosen = view.clicked.get
    return some(if chosen.is_word: chosen.index else: view.model.bars[chosen.index].first)
  result = caretWord()
  if result.isNone and view.model.words.len > 0: result = some(0)


proc wordBarred(view: View, word: int): int =
  ## le pamoi valsi poi pa linji cu vasru ke'a zi'e poi na lidne `word`
  ##   .i va'o lo nu no valsi cu go'i kei ri du `word`
  ##   .i ki'u bo zo ni'o .e zo .i cu pagbu no linji gi'e lidne pa jufra
  for i in word ..< view.model.words.len:
    if view.lookups.chains[i].len > 0: return i
  word


proc shownWithin(host, node: JsObject) {.importjs: "(function(h, n) { " &
  "var a = h.getBoundingClientRect(), b = n.getBoundingClientRect(); " &
  "if (b.top < a.top || b.bottom > a.bottom) h.scrollTop += b.top - a.top - 8; })(#, #)".}
  ## muvdu le se vasru be `host` lo nu `node` cu se viska
  ##   .i le papri cu na muvdu


proc structured() =
  ## pixra le tricu be le jufra poi vasru le valsi pe `focusWord`
  ##   .i le pluta cu jarco ro linji poi vasru le valsi ku'o ta'i lo porsi poi le barda cu pamoi
  ##   .i le pixra .e le selci'a be fi `NIF` cu se pixra ca lo nu se cuxna po'o
  ##   .i pa selci'a poi denpa lo nu se tcidu cu ponse no linji
  ##   .i le tricu cu jarco le pu jufra ze'a ri gi'e na se cuxna to `#1561` toi
  let panel = byId("structure")
  if panel.isNull or (not IS_STRUCTURE and panel.hidden.to(bool)): return
  panel.hidden = not IS_STRUCTURE
  for node in DOCUMENT_PAGE.queryAll("html, .page"): node.toggled("structured", IS_STRUCTURE)
  # pa nu pixra poi denpa cu ka'e basti `DRAWING` to `caretWord` toi
  #   .i se ki'u bo le nu pixra cu fasnu pu lo nu `view` cu du `DRAWING`
  if not DRAWING.isNil and IS_STRUCTURE and CARET_TYPED < 0: drawnPending()
  if DRAWING.isNil or not IS_STRUCTURE: return
  let view = DRAWING
  template model: untyped = view.model
  let
    (boxes, trail) = (byId("view-boxes"), byId("trail"))
    is_waiting = model.is_moved and model.bars.len == 0
  for host in [boxes, trail]: host.inert = is_waiting
  if is_waiting: return
  let
    found = view.focusWord
    word = if found.isSome: some(view.wordBarred(found.get)) else: found
  var path = if word.isSome: view.lookups.chains[word.get] else: @[]
  path.sort(proc(a, b: int): int = cmp(model.bars[b].height, model.bars[a].height))
  if path.len > 0:
    boxes.replaced view.boxed(path[0], path)
    let here = boxes.querySelector(".here")
    if not here.isNull: boxes.shownWithin(here)
  else: boxes.emptied
  trail.emptied
  let count = if word.isSome: model.sentenceAt(word.get) else: 0
  for n, bar in path:
    if n > 0: trail.append spanned("span", "sep", "›")
    let button = spanned("button", "", if n == 0 and Category(model.bars[bar].category) ==
        Category.Bridi: said(Caption.Sentence) & cstring(" " & $count)
        else: cstring(model.boxName(view.lookups, bar)))
    button.attribute("type", "button")
    button.attribute("data-b", cstring($bar))
    trail.append button.voiced
  # pa pagbu be lo se spuda cu ponse le linji pe `NIF` pe ro ju'agri poi se tcidu po'o
  #   .i se ki'u bo le tricu cu pixra ri ca ro pagbu to `#1457D1` toi
  #   .i ku'i pa pagbu pe pa nu tcidu poi na tcidu fi `NIF` cu ponse no selci'a
  #   .i se ki'u bo le tricu cu stali ca ri
  #   .i le selci'a be fi `NIF` cu denpa le se spuda poi mulno ki'u lo nu ri se fukpi
  if TAB_SHOWN == "tree" and (model.waiting == 0 or model.nif.lengthUnits > 0):
    let tree = byId("view-tree")
    tree.innerHTML = cstring(draw.drawn($model.nif, "", as_alone = true).html)
    tree.countedWithin
  if TAB_SHOWN == "nif" and model.waiting == 0: byId("view-nif").textContent = model.nif


proc pointed(node: JsObject, is_on: bool) =
  ## rinka lo nu ro valsi pe le tanxe poi `node` cu pagbu ke'a cu carmi
  ##   .i va'o lo nu `is_on` na jetnu kei no valsi cu carmi
  if DRAWING.isNil: return
  for word in DRAWING.box.queryAll(".w.pt"): word.toggled("pt", false)
  if not is_on or node.isNull: return
  let target = node.closest(".n,.lf")
  if target.isNull: return
  var (first, last) = (0, -1)
  if target.hasAttribute("data-w"): (first, last) = (target.attributeInt("data-w"),
      target.attributeInt("data-w"))
  else:
    let seen = DRAWING.model.bars[target.attributeInt("data-b")]
    (first, last) = (seen.first, seen.last)
  for word in first .. last:
    for node in DRAWING.box.queryAll(cstring("[data-w=\"" & $word & "\"]")):
      node.toggled("pt", true)


proc chosenIn(node: JsObject) =
  ## cuxna le linji .a le valsi pe le tanxe poi `node` cu pagbu ke'a
  if DRAWING.isNil or node.isNull: return
  let target = node.closest(".n,.lf,[data-b]")
  if target.isNull: return
  STACK.setLen 0
  if target.hasAttribute("data-w"):
    DRAWING.picked(Key(is_word: true, index: target.attributeInt("data-w")))
  else: DRAWING.picked(Key(is_word: false, index: target.attributeInt("data-b")))
  # le nu cuxna cu basti ro tanxe
  #   .i se ki'u bo le selci'a cu cpacu le cuxna pe le batke
  returned(should_show = false)


proc tabbed(name: cstring) =
  ## jarco le pagbu be le tricu poi se cmene `name` gi'e mipri le drata
  TAB_SHOWN = name
  for tab in DOCUMENT_PAGE.queryAll("[role=tab]"):
    let is_shown = tab.id.to(cstring) == cstring("tab-") & name
    tab.attribute("aria-selected", if is_shown: cstring("true") else: cstring("false"))
    tab.attribute("tabindex", if is_shown: cstring("0") else: cstring("-1"))
  for view in DOCUMENT_PAGE.queryAll(".structure .view"):
    view.hidden = view.id.to(cstring) != cstring("view-") & name
  structured()


proc wiredStructure() =
  ## jitro le batke pe le tricu .e lo pagbu be le tricu .e lo tanxe
  let toggle = byId("show-structure")
  if toggle.isNull: return
  IS_STRUCTURE = toggle.checked.to(bool)
  toggle.listened("change", Work.Controls, proc(event: JsObject) =
    IS_STRUCTURE = event.target.checked.to(bool)
    if IS_STRUCTURE and CURRENT.nif.lengthUnits == 0: asked(CURRENT.text)
    structured()
    if IS_STRUCTURE: caretShown())
  for tab in DOCUMENT_PAGE.queryAll("[role=tab]"):
    tab.listened("click", Work.Controls, proc(event: JsObject) =
      tabbed(cstring(($event.currentTarget.id.to(cstring))[4 .. ^1])))
    tab.listened("keydown", Work.Controls, proc(event: JsObject) =
      let
        name = event.key.to(cstring)
        tabs = DOCUMENT_PAGE.queryAll("[role=tab]")
      var at = 0
      for k, other in tabs:
        if other == event.currentTarget: at = k
      if name == "ArrowRight": at = (at + 1) mod tabs.len
      elif name == "ArrowLeft": at = (at + tabs.len - 1) mod tabs.len
      else: return
      event.prevented
      tabbed(cstring(($tabs[at].id.to(cstring))[4 .. ^1]))
      tabs[at].focused)
  # pa nu samcu'a pa tanxe cu na klama le papri
  #   .i ki'u bo le papri cu na ganlo le ctuca poi le nu samcu'a cu cuxna ke'a
  for host in [byId("view-boxes"), byId("trail")]:
    host.listened("click", Work.Controls, proc(event: JsObject) =
      discard event.stopPropagation()
      chosenIn(event.target))
  let boxes = byId("view-boxes")
  boxes.listened("keydown", Work.Controls, proc(event: JsObject) =
    let name = event.key.to(cstring)
    if name == "Enter" or name == " ":
      event.prevented
      chosenIn(event.target))
  boxes.listened("pointerover", Work.Controls, proc(event: JsObject) =
    if not event.isTouch: pointed(event.target, true))
  boxes.listened("pointerleave", Work.Controls, proc(event: JsObject) =
    if not event.isTouch: pointed(nil, false))
  boxes.listened("focusin", Work.Controls, proc(event: JsObject) = pointed(event.target, true))
  boxes.listened("focusout", Work.Controls, proc(event: JsObject) = pointed(nil, false))


proc flipped(toggle: JsObject) =
  ## cenba le batke ta'i pa nu cenba po'o gi'e na samcu'a ke'a
  ##   .i pa nu samcu'a poi zvati lo bartu be le karda cu ganlo le karda to `wiredControls` toi
  toggle.checked = not toggle.checked.to(bool)
  toggle.changedOn


proc problemNext() =
  ## cuxna le srera poi selkra le se cuxna .a le korbi ku'o .a le pamoi srera
  ##   .i le cuxna cu jarco le karda be le srera gi'e muvdu le valsi fi le se viska
  ##   .i ji'a le valsi cu se cuxna ne'i le selci'a
  ##   .i se ki'u bo pa nu ciska cu basti ri to `#1561` toi
  drawnPending()
  if DRAWING.isNil: return
  let found = CURRENT.problems
  if found.len == 0: return
  let
    clicked = DRAWING.clicked
    at = if clicked.isSome and clicked.get.is_word: clicked.get.index
      else: caretWord().get(0) - 1
  var next = found[0]
  for index in found:
    if index > at:
      next = index
      break
  STACK.setLen 0
  if IS_TOUCHED:
    DRAWING.picked(Key(is_word: true, index: next))
    let host = DRAWING.box.querySelector(cstring("[data-w=\"" & $next & "\"]"))
    if not host.isNull: host.scrolledIntoView
    return
  EDITOR.focusedStill
  selected(CURRENT.words[next].s, CURRENT.words[next].e)
  DRAWING.picked(Key(is_word: true, index: next))
  caretShown()


proc removed(view: View, index: int) =
  ## vimcu pa valsi poi srera .e pa kunti lerfu poi lamji ke'a
  let
    word = view.model.words[index]
    text = view.model.text
  var (low, high) = (word.s, word.e)
  if high < text.lengthUnits and text.slice(high, high + 1) == " ": inc high
  elif low > 0 and text.slice(low - 1, low) == " ": dec low
  acted(Action.Close)
  edited(low, high, "", "deleteContent", none((int, int, bool)))


proc shownInStructure() =
  ## jarco le tricu pe le jufra poi vasru le srera poi se cuxna
  let toggle = byId("show-structure")
  if not toggle.checked.to(bool): toggle.flipped
  structured()
  let panel = byId("structure")
  if not panel.isNull: panel.scrolledIntoView
  returned(should_show = false)


proc keptSaid() =
  ## ralte le ca selci'a gi'e cusku le jalge be ri to `Ctrl+S` toi
  ##   .i le se cusku cu jalge lo nu tcidu le vreji
  ##   .i se ki'u bo le papri cu xusra no nu ralte poi na fasnu
  kept()
  let text = CURRENT.text
  noticed(said(if text.trimmed.lengthUnits == 0: Caption.Hollow
    elif text in TEXTS_GIVEN: Caption.Given
    elif KEPT_KEY.toKept.text == text: Caption.Kept
    else: Caption.Unkept))



#[ ni'o ni'o ni'o le liste be lo temci be lo pixra ]#

func constructCaptionsWork(): array[Work, Caption] {.compileTime.} =
  ## le cmene be ro klesi be lo nu gunka ta'i le cmene `Work` .e le cmene be le klesi
  for work in Work: result[work] = parseEnum[Caption]("Work" & $work)



const  # lo stodi pe le pixra be le liste be lo temci be lo pixra to `#1489` toi
  MS_CURVE_DRAWN = 1000.0
    ## le temci poi le papri cu denpa ke'a ba lo nu pixra le liste to `ms` toi
    ##   .i pa nu pixra cu temci so'u `ms`
    ##   .i se ki'u bo pa nu pixra ca ro pixra cu fanta lo nu sutra
  SHARE_MARK_LEAST = 0.86
    ## le frano be le dizlo poi le lerpoi pe `30` cu zvati ke'a to `diagnostics.ts` toi
    ##   .i ti curmi lo nu le cmene be le lerpoi cu zvati le pixra tanxe
  MS_AXIS_LEAST = 1000.0 / 30.0 / SHARE_MARK_LEAST
    ## le traji cmalu temci be le dizlo to `ms` toi
  DECADES_LOG = 3.0  ## le klani be lo dekto pe le logji be le frano
  HEIGHT_LABEL = 10.0  ## le ni gapru be pa linji be lo cmene be lo lerpoi to `px` toi
  COLOURS_BAND: array[Band, cstring] = [cstring("--" & $Shade.SpeedFast),
      cstring("--" & $Shade.SpeedGood), cstring("--" & $Shade.SpeedFair),
      cstring("--" & $Shade.SpeedPoor)]
    ## le cmene be le skari pe ro klesi be le sutra to `ricysoho/style` toi
  LUT_CAPTION_BY_WORK = constructCaptionsWork()
    ## le cmene be ro klesi be lo nu gunka to `Caption` toi
    ##   .i ri se jdice le cmene be le klesi ca lo nu zbasu


var  # le liste be lo temci be lo pixra to `#1489` toi
  SHARES_FRAME: array[BUCKETS, float]
    ## le frano be lo pixra poi zmadu ro tanxe to `curveDrawn` toi
    ##   .i ri zvati le munje
    ##   .i se ki'u bo pa nu pixra cu zbasu no cnino liste
  IS_CURVE_LOOPED = false  ## pa nu cpedu le bavla'i pixra cu denpa
  IS_CURVE_LOG = false  ## le liste cu pilno le logji be le frano
  TIME_FRAME_LAST = -1.0  ## le temci be le prula'i pixra to `-1` va'o lo nu no pixra cu fasnu toi
  TIME_CURVE_DRAWN = 0.0  ## le temci be le romoi nu pixra le liste
  CHANNEL_RENDER: JsObject
    ## le benji be lo notci poi ralte le temci be lo nu le skami cu pixra to `MessageChannel` toi
  TIME_RENDER_POSTED = -1.0
    ## le temci be le nu benji le notci to `-1` va'o lo nu no notci cu denpa toi
  FRAMES_RECORDED = 0  ## le klani be lo pixra poi le liste pu ralte ke'a
  FRAME_RENDER_POSTED = 0  ## le klani be lo pixra poi pu se ralte ca lo nu benji le notci


proc channelMade(): JsObject {.importjs: "new MessageChannel()".}
  ## zbasu pa `MessageChannel` poi benji lo notci pa roi pa nu gunka
proc animated(handler: proc(time: float)): int {.importjs: "requestAnimationFrame(#)".}
  ## cpedu lo nu le skami cu pilno `handler` ca le bavla'i pixra
proc idled(handler: proc()) {.importjs: "(function(h) { if (typeof requestIdleCallback === " &
  "'function') requestIdleCallback(h, { timeout: 200 }); else setTimeout(h, 0); })(#)".}
  ## cpedu lo nu le skami cu pilno `handler` ca lo nu ri na gunka
proc styled(name: cstring): cstring {.importjs:
  "getComputedStyle(document.documentElement).getPropertyValue(#).trim()".}
  ## le se stodi pe le cmene `name` ne'i le lerpoi pe le papri
proc fixed(value: float, digits: int): cstring {.importjs: "#.toFixed(#)".}
  ## le lerpoi be `value` poi le klani be lo pagbu be ke'a cu du `digits`
proc ratioPixels(): float {.importjs: "(window.devicePixelRatio || 1)".}
  ## le klani be lo pixra pagbu be le skami ca pa pixra pagbu be le papri


proc barDrawn(row: JsObject, spent: array[Work, float]) =
  ## ciska le ni ganra be ro pagbu be le linji `row` ta'i le gunka `spent` be ro klesi
  ##   .i pa pagbu poi le gunka be ri du li 0 cu se mipri
  ##   .i le namcu pe le linji cu sumji le gunka be ro klesi
  let parts = row.queryAll(".frames-bar > i")
  var ms = 0.0
  for work in Work:
    let part = parts[ord(work)]
    ms += spent[work]
    part.hidden = spent[work] <= 0.0
    part.style.flexGrow = cstring($spent[work])
    part.title = said(LUT_CAPTION_BY_WORK[work]) & ": " & spent[work].fixed(2) & " ms"
  row.querySelector("b").textContent = ms.fixed(1) & " ms"


proc madeLine(name: JsObject, made: array[Count, cstring]): JsObject =
  ## pa linji pe le liste be lo se zbasu to le cmene .e ro klani ta'i le porsi pe `Count` toi
  result = created("tr")
  let cell = created("td")
  cell.append name
  result.append cell
  for count in Count: result.append spanned("td", "", made[count])


proc madeDrawn(name_over: cstring) =
  ## pixra le liste be lo se zbasu to `made` toi
  ##   .i le pamoi ci linji cu cusku le se zbasu be lo klesi be lo pixra
  ##   .i ro drata linji cu cusku le traji klani be lo se zbasu be pa klesi be lo nu gunka ca pa
  ##       pixra
  ##   .i pa mijyzmi poi mleca li 10 cu ponse pa lerfu ba le pagbu lerfu
  ##   .i ki'u bo pa mijyzmi poi mleca li 1 cu simsa li 0 ta'i le mulna'u
  let
    made = TIMES_FRAME.made
    body = byId("frames-made").querySelector("tbody")
  template written(source: untyped): array[Count, cstring] =
    ## ro klani ta'i lo lerpoi to `source` cu dunda le klani be `count` toi
    var texts: array[Count, cstring]
    for count {.inject.} in Count: texts[count] = source
    texts
  template mean(value: float): cstring =
    ## pa mijyzmi ta'i pa lerpoi
    if value > 0.0 and value < 10.0: value.fixed(1) else: cstring($int(round(value)))
  body.textContent = ""
  for (key, name, counts) in [
    ("every", said(Caption.FramesEvery), written(mean(made.every[count]))),
    ("over", name_over, written(mean(made.over[count]))),
    ("slowest", said(Caption.FramesSlowest), written(cstring($made.slowest[count]))),
  ]:
    let line = spanned("span", "", name).madeLine(counts)
    line.attribute("data-made", cstring(key))
    body.append line

  # ro klesi be lo nu gunka poi zbasu su'o da cu ponse pa linji to `works` toi
  let
    middle = created("tr")
    title = spanned("th", "", said(Caption.MadeMost))
  title.colSpan = Count.high.ord + 2
  middle.append title
  body.append middle
  for work in made.works:
    let name = created("span")
    name.append spanned("span", "frames-dot")
    name.append spanned("span", "", said(LUT_CAPTION_BY_WORK[work]))
    let line = name.madeLine(written(cstring($made.most[count][work])))
    line.attribute("data-task", cstring($work))
    body.append line


proc profileDrawn() =
  ## pixra le gunka be ro klesi be lo pixra .e le liste be lo nu gunka to `split` .e `rows` toi
  ##   .i ti fasnu ca lo nu le liste be lo temci be lo pixra cu se pixra po'o
  ##   .i ki'u bo ri gunka ca lo nu le liste cu kalri po'o
  let split = TIMES_FRAME.split
  byId("frames-every").barDrawn(split.every)
  byId("frames-over").barDrawn(split.over)
  byId("frames-slowest").barDrawn(split.slowest)
  let name_over = said(Caption.FramesOver) & " " & (1000.0 / RATE_LEAST).fixed(1) & " ms"
  byId("frames-over-name").textContent = name_over & " · " & cstring($split.count_over)
  madeDrawn(name_over)

  # ro klesi be lo nu gunka poi fasnu cu ponse pa linji ta'i le porsi be le traji clani nu gunka
  #   .i le linji poi le traji clani nu gunka be ri cu zmadu `MS_TASK_MOST` cu ponse le klesi `over`
  let body = byId("frames-tasks").querySelector("tbody")
  body.textContent = ""
  for row in TIMES_FRAME.rows:
    let line = created("tr")
    line.attribute("data-task", cstring($row.work))
    let name = created("td")
    name.append spanned("span", "frames-dot")
    name.append spanned("span", "", said(LUT_CAPTION_BY_WORK[row.work]))
    line.append name
    line.append spanned("td", "", cstring($row.calls))
    line.append spanned("td", if row.longest > MS_TASK_MOST: cstring("over") else: cstring(""),
        row.longest.fixed(1))
    line.append spanned("td", if row.over > 0: cstring("over") else: cstring(""),
        cstring($row.over))
    body.append line
  byId("frames-tasks-over").textContent = cstring("> ") & MS_TASK_MOST.fixed(0) & " ms"


proc curveDrawn*() =
  ## pixra le liste be lo temci be lo pixra ne'i le pixra tanxe gi'e ciska le namcu be ri
  ##   .i ti fasnu ca lo nu le skami na gunka
  ##   .i se ki'u bo ri na fanta pa pixra
  let
    canvas = DOCUMENT_PAGE.querySelector("#frames canvas")
    ratio = ratioPixels()
    width = (if canvas.clientWidth.to(float) > 0.0: canvas.clientWidth.to(float) else: 300.0)
    height = (if canvas.clientHeight.to(float) > 0.0: canvas.clientHeight.to(float) else: 74.0)
    context = canvas.getContext("2d")
  canvas.width = int(width * ratio)
  canvas.height = int(height * ratio)
  discard context.setTransform(ratio, 0, 0, ratio, 0, 0)
  discard context.clearRect(0, 0, width, height)
  let count = TIMES_FRAME.sharesOver(SHARES_FRAME)
  profileDrawn()
  if count == 0:
    byId("frames-reading").textContent = "—"
    return

  # le dizlo cu fanmo bu'u le romoi tanxe gi'e na cmalu `MS_AXIS_LEAST`
  let
    (first, last) = TIMES_FRAME.span
    ms_full = max(MS_AXIS_LEAST, float(last + 1) * MS_BUCKET)
  template abscissa(ms: float): float =
    ## le dizlo pe le temci `ms`
    ms / ms_full * width
  template ordinate(share_below: float): float =
    ## le gapru pe le frano be lo pixra poi cmalu
    if IS_CURVE_LOG:
      height * (1.0 + log10(max(1.0 - share_below, pow(10.0, -DECADES_LOG))) / DECADES_LOG)
    else: height - share_below * height

  # ro lerpoi cu katna linji gi'e ponse le cmene be ri
  #   .i pa cmene poi pencu le cmene poi lidne cu zvati pa drata linji to `rowsLabel` toi
  context.font = cstring("9px " & $styled("--mono"))
  context.textBaseline = cstring("top")
  context.lineWidth = 1
  var (lefts, widths) = (newSeq[float](), newSeq[float]())
  for mark in MARKS:
    if mark.ms > ms_full: break
    lefts.add round(abscissa(mark.ms)) + 2.5
    widths.add context.measureText(cstring(mark.label)).width.to(float) + 2.0
  let rows = rowsLabel(lefts, widths)
  for k in 0..<rows.len:
    let (mark, x) = (MARKS[k], lefts[k] - 2.0)
    context.strokeStyle = styled(COLOURS_BAND[mark.band])
    context.fillStyle = context.strokeStyle
    discard context.setLineDash([3, 3])
    discard context.beginPath()
    discard context.moveTo(x, 0)
    discard context.lineTo(x, height)
    discard context.stroke()
    discard context.fillText(cstring(mark.label), x + 2.0, 1.0 + float(rows[k]) * HEIGHT_LABEL)
  discard context.setLineDash(newSeq[int]())

  # le linji cu se pixra ta'i pa pagbu ca ro klesi be le sutra
  context.lineWidth = 1.5
  var band_open = -1
  for k in first .. last:
    let
      ms = float(k) * MS_BUCKET
      band = ms.band.ord
      (x, y) = (abscissa(ms), ordinate(1.0 - SHARES_FRAME[k]))
    if band == band_open:
      discard context.lineTo(x, y)
      continue
    if band_open >= 0:
      discard context.lineTo(x, y)
      discard context.stroke()
    discard context.beginPath()
    discard context.moveTo(x, y)
    context.strokeStyle = styled(COLOURS_BAND[Band(band)])
    band_open = band
  discard context.lineTo(abscissa(float(last + 1) * MS_BUCKET), ordinate(1.0))
  discard context.stroke()

  # le namcu cu cusku le temci pe pa lo 100 pixra .e le dizlo
  byId("frames-reading").textContent = said(Caption.OneInHundred) & ": " &
      SHARES_FRAME.oneInHundred.fixed(1) & " ms · " & cstring($count) & " " &
      said(Caption.FramesCounted)
  byId("frames-span").textContent = cstring("· 0–") & ms_full.fixed(0) & " ms" &
      (if IS_CURVE_LOG: cstring(" · log") else: cstring(""))


proc rendered(event: JsObject) =
  ## ralte le temci be lo nu le skami cu ganra gi'e pixra ba ro nu gunka pe le pixra
  ##   .i le notci cu se benji ca le romoi nu gunka pe le pixra
  ##   .i ri se cpacu ba lo nu le skami cu pixra
  ##   .i va'o lo nu pa nu gunka cu fasnu ba le nu benji kei le temci cu cfari ba ri
  ##   .i va'o lo nu le bavla'i pixra pu fasnu kei le temci cu na se ralte
  ##   .i ki'u bo pa pixra poi masno cu na se kancu re roi
  ##   .i lo nu ganra poi pa nu gunka pe le papri cu rinka ke'a cu zvati le klesi be le nu gunka
  if IS_CURVE_SHOWN and TIME_RENDER_POSTED >= 0.0 and FRAME_RENDER_POSTED == FRAMES_RECORDED:
    TIMES_FRAME.added(Work.Browser, now() - max(TIME_RENDER_POSTED, TIME_TIMED_END))
  TIME_RENDER_POSTED = -1.0


proc framesRecorded(time: float) =
  ## ralte le temci be pa pixra gi'e cpedu le bavla'i pixra ca lo nu le liste cu kalri
  ##   .i ti sutra pluta ca ro pixra
  ##   .i ri ciska re namcu po'o to `recorded` toi
  ##   .i ji'a ri cpedu pa nu pixra le liste ca ro `MS_CURVE_DRAWN`
  if not IS_CURVE_SHOWN:
    IS_CURVE_LOOPED = false
    return
  timed(Work.Profiling):
    if TIME_FRAME_LAST >= 0.0:
      TIMES_FRAME.recorded(time - TIME_FRAME_LAST)
      inc FRAMES_RECORDED
    else: TIMES_FRAME.emptied
    TIME_FRAME_LAST = time
    if time - TIME_CURVE_DRAWN >= MS_CURVE_DRAWN:
      TIME_CURVE_DRAWN = time
      idled(proc() = timed(Work.Profiling): curveDrawn())
  if TIME_RENDER_POSTED < 0.0:
    (TIME_RENDER_POSTED, FRAME_RENDER_POSTED) = (now(), FRAMES_RECORDED)
    CHANNEL_RENDER.port2.postMessage(0)
  discard animated(framesRecorded)


proc framesFlipped() =
  ## kalri ja ganlo le liste be lo temci be lo pixra
  ##   .i le liste cu ralte lo pixra gi'e kancu lo se zbasu ca lo nu ri kalri po'o to `VII.4` toi
  IS_CURVE_SHOWN = not IS_CURVE_SHOWN
  byId("frames").hidden = not IS_CURVE_SHOWN
  if IS_CURVE_SHOWN:
    COUNTERS = countersOpened(Count.high.ord + 1, ord(Count.Copies), ord(Count.Objects),
        ord(Count.Elements))
  else: COUNTERS.shut()
  if not IS_CURVE_SHOWN or IS_CURVE_LOOPED: return
  IS_CURVE_LOOPED = true
  TIME_FRAME_LAST = -1.0
  discard animated(framesRecorded)


proc wiredFrames() =
  ## jitro le batke poi cuxna le logji be le frano be lo pixra gi'e zbasu ro pagbu be ro linji
  ##   .i ro linji be le gunka cu ponse pa pagbu ro klesi be lo nu gunka ta'i le porsi be `Work`
  let button = byId("frames-log")
  if button.isNull: return
  CHANNEL_RENDER = channelMade()
  CHANNEL_RENDER.port1.onmessage = rendered
  for bar in DOCUMENT_PAGE.queryAll("#frames .frames-bar"):
    for work in Work:
      let part = created("i")
      part.attribute("data-task", cstring($work))
      bar.append part
  button.listened("click", Work.Profiling, proc(event: JsObject) =
    IS_CURVE_LOG = not IS_CURVE_LOG
    button.attribute("aria-pressed", if IS_CURVE_LOG: cstring("true") else: cstring("false"))
    curveDrawn())


proc framesMade*(): Made = TIMES_FRAME.made
  ## le klani be lo se zbasu poi le liste cu jarco ke'a
  ##   .i `suite_editor.nim` cu karbi le liste ti
proc framesCounted*(): int = TIMES_FRAME.len
  ## le klani be lo pixra poi le liste cu ralte ke'a to `browser/suite_editor.nim` toi



proc paletted(is_shown: bool)


proc acted(action: Action) =
  ## zukte le se zukte poi pa batke .a pa nu danre cu cpedu ke'a
  case action
  of Action.Meaning: meant(not IS_MEANING)
  of Action.Bars: byId("show-bars").flipped
  of Action.Glosses: byId("show-english").flipped
  of Action.Classes: byId("show-gloss").flipped
  of Action.Structure: byId("show-structure").flipped
  of Action.Labels:
    spoke(if LANGUAGE_SHOWN == Language.English: Language.Lojban else: Language.English)
  of Action.Wider, Action.Narrower, Action.Earlier, Action.Later:
    followedNow()
    if action == Action.Wider: widened()
    elif action == Action.Narrower: narrowed()
    else: sidled(if action == Action.Earlier: -1 else: 1)
    returned()
  of Action.Next: problemNext()
  of Action.Palette: paletted(true)
  of Action.Find: paletted(byId("palette-back").hidden.to(bool))
  of Action.Keep: keptSaid()
  of Action.Close:
    STACK.setLen 0
    if not DRAWING.isNil: DRAWING.closed
    returned()
  of Action.Frames: framesFlipped()


proc wiredEditorPage() =
  ## jitro le re batke pe lo smuni .a lo klesi .e le batke pe le bangu .e le cmene be lo batke
  let meaning = DOCUMENT_PAGE.querySelector("[data-reading=\"meaning\"]")
  if meaning.isNull: return
  IS_MEANING = meaning.attributeOf("aria-pressed") == "true"
  for node in DOCUMENT_PAGE.queryAll("[data-reading]"):
    let reading = node.attributeOf("data-reading")
    capture reading:
      node.listened("click", Work.Controls, proc(event: JsObject) = meant(reading == "meaning"))
  for node in DOCUMENT_PAGE.queryAll("[data-language]"):
    let code = node.attributeOf("data-language")
    capture code:
      node.listened("click", Work.Controls, proc(event: JsObject) = spoke(toLanguage($code)))
  # le klani be lo srera .e le batke pe le bavla'i srera cu cuxna le bavla'i srera
  byId("count-problems").listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    acted(Action.Next))
  # `aria-keyshortcuts` cu zvati le batke poi ka'e ponse le cuxna pe le skami
  #   .i le dizlo cu jarco le batke pe le skami ro prenu
  for node in DOCUMENT_PAGE.queryAll("[data-shortcut]"):
    node.textContent = parseEnum[Action]($node.attributeOf("data-shortcut")).shownKey
  for node in DOCUMENT_PAGE.queryAll("[data-keys]"):
    let action = parseEnum[Action]($node.attributeOf("data-keys"))
    node.attribute("aria-keyshortcuts", cstring(ariaKeys(action)))
    node.closest("label,button").attribute("title", action.shownKey)
  # `macOS` cu pilno `Ctrl+↑` .e `Ctrl+↓`
  #   .i se ki'u bo le liste be lo batke cu mipri ri ca ti
  for node in DOCUMENT_PAGE.queryAll(".other"): node.hidden = IS_APPLE
  spoke(toLanguage($storedAt(KEY_LANGUAGE)), false)



#[ ni'o ni'o ni'o le liste be lo se zukte to le vomoi pixra toi ]#

proc moved(at: int) =
  ## cuxna le linji `at` ne'i le liste be lo se zukte
  AT = at
  let input = byId("palette-input")
  if at < 0: input.removeAttribute("aria-activedescendant")
  for k, node in byId("palette-list").queryAll("[role=option]"):
    let is_on = k == at
    node.attribute("aria-selected", if is_on: cstring("true") else: cstring("false"))
    if not is_on: continue
    input.attribute("aria-activedescendant", node.id.to(cstring))
    node.scrolledIntoView


proc ran(at: int) =
  ## zukte le se zukte pe le linji `at` gi'e mipri le liste be lo se zukte
  if at notin 0 ..< ROWS.len: return
  let act = ROWS[at]
  paletted(false)
  act()


proc wentTo(index: int) =
  ## cuxna le valsi `index` gi'e muvdu ri fi le se viska
  if DRAWING.isNil: return
  STACK.setLen 0
  DRAWING.picked(Key(is_word: true, index: index))
  let host = DRAWING.box.querySelector(cstring("[data-w=\"" & $index & "\"]"))
  if not host.isNull: host.scrolledIntoView
  returned()


func placement(model: Model, lookups: Lookups, index: int, language: Language):
    (string, string) =
  ## le sumti poi vasru le valsi `index` .e le stuzi poi le sumti cu zvati ke'a
  ##   .i le cmalu sumti cu se cuxna
  ##   .i re kunti selci'a va'o lo nu no sumti cu vasru le valsi
  var best = -1
  for k, found in model.places:
    if not found.basis.isBridiPlace or index notin found.first .. found.last: continue
    if best < 0 or found.last - found.first < model.places[best].last - model.places[best].first:
      best = k
  if best < 0: return ("", "")
  let found = model.places[best]
  var cached = (-1, Lettering())
  ($model.text.slice(model.words[model.firstTagged(lookups, found)].s, model.words[found.last].e),
      asPlace(language, model.lettersHead(lookups, cached, found.head), found.position,
          found.place, model.selbri(lookups, found), $model.words[found.head].spoken,
          found.placeName))


proc cardLookedUp(spoken: cstring, found: Found, reading: Reading) =
  ## ctuca pa valsi poi le se ciska na vasru ke'a ta'i le smuni pe le liste po'o
  let host = byId("lesson")
  if host.isNull: return
  for node in DOCUMENT_PAGE.queryAll(".page"):
    for name in [cstring("carded"), "met"]: node.toggled(name, true)
  host.changedTo("")
  let
    group = reading.toGroup
    card = spanned("section", "card")
    handle = spanned("span", "handle")
    top = spanned("div", "top")
    titles = spanned("div", "titles")
  handle.attribute("aria-hidden", "true")
  card.append handle
  titles.append spanned("span", cstring("title w " & $CLASS_GROUP[group]), spoken).lojbanic
  titles.append spanned("span", "kind", cstring(KINDS[group][LANGUAGE_SHOWN] & " · " &
      reading.toGloss)).voiced
  top.append titles
  top.append closing()
  card.append top
  card.append spanned("p", "key meaning", found.gloss)
  card.entried(found.definition)
  host.replaced card


proc onlyNewFlipped() =
  ## jarco ja mipri le glico valsi be ro valsi poi le prenu pu kalri le karda be ke'a
  ##   .i va'o lo nu le glico valsi cu mipri kei le nu jarco cu jarco ji'a ri
  IS_ONLY_NEW = not IS_ONLY_NEW
  EDITOR.toggled("only-new", IS_ONLY_NEW)
  let glosses = byId("show-english")
  if IS_ONLY_NEW and not glosses.checked.to(bool): glosses.flipped


proc copied(text: cstring, caption: Caption) =
  ## fukpi le selci'a fi le vreji pe le samtci gi'e cusku lo nu fukpi
  ##   .i lo samtci poi to'e curmi le nu fukpi cu cusku no da
  clipboardWritten(text)
  noticed(said(Caption.Copied) & cstring(" · ") & said(caption))


proc nifCopied() =
  ## fukpi le selci'a be fi `NIF` pe le se ciska
  ##   .i va'o lo nu le papri na pu tcidu le selci'a be fi `NIF` kei le papri cu cpedu ri
  ##   .i pa pagbu be lo se spuda cu denpa le se spuda poi mulno to `#1457D1` toi
  drawnPending()
  if CURRENT.nif.lengthUnits > 0 and CURRENT.waiting == 0 and not CURRENT.is_moved:
    copied(CURRENT.nif, Caption.CopyNif)
    return
  IS_NIF_WANTED = true
  asked(CURRENT.text)


proc glossCopied() =
  ## fukpi le selci'a be lo valsi .e lo glico valsi be ri ta'i re linji ro jufra
  drawnPending()
  var sentences: seq[seq[(string, string)]]
  for i in 0 ..< CURRENT.words.len:
    template word: untyped = CURRENT.words[i]  # `for word in CURRENT.words` cu fukpi ro valsi
    let sentence = CURRENT.sentenceAt(i)
    while sentences.len < sentence: sentences.add @[]
    let found = word.spoken.toMeaning
    sentences[sentence - 1].add ($word.text, if found.isSome and found.get.gloss.lengthUnits > 0:
        $found.get.gloss else: $word.gloss)
  copied(cstring(interlinear(sentences)), Caption.CopyGloss)


proc explained() =
  ## ctuca le jufra poi vasru le valsi pe le korbi .a le se cuxna
  drawnPending()
  if DRAWING.isNil: return
  let word = DRAWING.focusWord
  if word.isNone: return
  var top = -1
  for bar in DRAWING.lookups.chains[word.get]:
    if Category(CURRENT.bars[bar].category) == Category.Bridi and (top < 0 or
        CURRENT.bars[bar].height > CURRENT.bars[top].height): top = bar
  if top >= 0:
    STACK.setLen 0
    DRAWING.picked(Key(is_word: false, index: top))
    returned()


type Command = object  # pa linji poi zukte
  ## pa se zukte pe le liste
  group: Caption  ## le girzu
  label: cstring  ## le cmene
  state: cstring = ""  ## le ca se cuxna .a lo kunti selci'a
  key: cstring = ""  ## le batke .a lo kunti selci'a
  is_rested: bool  ## le liste cu jarco ti ji'a va'o lo nu le se sisku cu kunti
  act: proc()


  ## le cmene be le batke pe pa se zukte


proc lineFirst(text: cstring, most: int): cstring {.importjs:
  "(#.trim().split('\\n', 1)[0].slice(0, #))".}
  ## le pamoi linji be pa se ciska poi cmene ri
proc lineFirst(text: cstring): cstring = text.lineFirst(LABEL_MOST)
  ## le cmene be pa se ciska ne'i le liste be lo se zukte


proc rowed(list: JsObject, label, state, key: cstring, act: proc()): JsObject =
  ## jmina pa linji be le liste be lo se zukte poi zukte `act` ca lo nu cuxna ke'a
  ##   .i `state` cu cusku le se zukte mu'u zoi gy. on .gy. .a lo kunti selci'a
  ##   .i `key` cu ctuca le batke pe le se zukte .a lo kunti selci'a
  result = spanned("div", "row")
  result.attribute("role", "option")
  result.attribute("tabindex", "-1")
  result.attribute("id", cstring("palette-row-" & $ROWS.len))
  result.append spanned("span", "", label).voiced
  result.append spanned("span", "k", state).voiced
  if key.lengthUnits > 0: result.append spanned("kbd", "", key)
  ROWS.add act
  let at = ROWS.high
  result.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    ran(at))
  result.listened("pointermove", Work.Controls, proc(event: JsObject) =
    if not event.isTouch: moved(at))
  list.append result


proc grouped(list: JsObject, caption: Caption) =
  ## jmina le cmene be pa girzu be lo linji be le liste be lo se zukte
  let head = spanned("div", "grp", said(caption))
  head.attribute("role", "presentation")
  list.append head.voiced


proc keysOf(node: JsObject): seq[cstring] {.importjs: "Object.keys(#)".}
  ## le cmene be ro ckaji be pa dacti


proc entriesBuilt(until: float) =
  ## cupra `ENTRIES` pu le temci `until` to `now` toi
  ##   .i ro valsi cu se cenba fi `normal` pa roi
  ##   .i le papri cu cupra ri ca lo nu le skami na gunka to `entriesPrepared` toi
  ##   .i ki'u bo pa nu cupra ro valsi cu se temci ji'i 39 `ms` de'i `2026-12-22`
  meaningsLoaded()
  if KEYS.len == 0: KEYS = MEANINGS.keysOf
  while ENTRIES.len < KEYS.len and now() < until:
    let entry = MEANINGS[KEYS[ENTRIES.len]]
    ENTRIES.add toEntry($KEYS[ENTRIES.len], $entry[0].to(cstring), $entry[1].to(cstring))


proc entriesPrepared() =
  ## cupra `ENTRIES` ca lo nu le skami na gunka kei ta'i lo cmalu pagbu
  ##   .i se ki'u bo le pamoi lerfu be pa se sisku cu denpa no nu cupra
  idled(proc() =
    entriesBuilt(now() + TIME_IDLE)
    if ENTRIES.len < KEYS.len: entriesPrepared())


proc wordsFound(query: cstring): seq[(cstring, Match)] =
  ## lo valsi pe le liste poi le se sisku cu mapti ke'a ta'i le porsi be lo ni vajni
  ##   .i lo kunti se sisku cu facki no valsi
  if ($query).normal.len == 0: return
  entriesBuilt(Inf)
  for (k, match) in ranked($query, ENTRIES, WORDS_FOUND_MOST): result.add (KEYS[k], match)


proc seenRowed(list: JsObject, seen: seq[int], lookups: Lookups)


proc wordRowed(list: JsObject, spoken: cstring, found: Found, should_list_seen: bool) =
  ## jmina le linji be pa valsi pe le liste
  ##   .i va'o lo nu `should_list_seen` cu jetnu kei ji'a jmina ro stuzi be le valsi ne'i le se
  ##       ciska
  let
    reading = ($spoken).readWord
    group = reading.toGroup
    row = spanned("div", "row word")
    top = spanned("div", "word-top")
    names = spanned("span", "")
  row.attribute("role", "option")
  row.attribute("id", cstring("palette-row-" & $ROWS.len))
  names.append spanned("span", cstring("title w " & $CLASS_GROUP[group]), spoken).lojbanic
  names.append texted(" ")
  names.append spanned("span", "", found.gloss)
  names.append texted(" ")
  names.append spanned("span", "k", cstring(reading.toGloss & (if reading.is_word:
      " · " & ($reading.kind).toLowerAscii.replace("h", "'") else: "")))
  top.append names
  top.append spanned("span", "k", cstring("⏎ ") & said(Caption.OpenCard)).voiced
  row.append top
  if found.definition.lengthUnits > 0:
    row.append spanned("span", "definition", found.definition)
  var seen: seq[int]
  for i in 0 ..< CURRENT.words.len:  # `for word in CURRENT.words` cu fukpi ro valsi
    if CURRENT.words[i].spoken == spoken: seen.add i
  ROWS.add proc() =
    if seen.len > 0: wentTo(seen[0]) else: cardLookedUp(spoken, found, reading)
  let at = ROWS.high
  row.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    ran(at))
  row.listened("pointermove", Work.Controls, proc(event: JsObject) =
    if not event.isTouch: moved(at))
  list.append row
  if not should_list_seen: return
  # le liste cu se zbasu fi `CURRENT` va'o lo nu le pixra cu na jarco le selci'a pe ri
  #   .i le liste cu se dunda `seenRowed` ki'u lo nu pa `let` cu fukpi ri to `#1304` toi
  if DRAWING.isNil or DRAWING.model.text != CURRENT.text: list.seenRowed(seen, CURRENT.indexed)
  else: list.seenRowed(seen, DRAWING.lookups)


proc seenRowed(list: JsObject, seen: seq[int], lookups: Lookups) =
  ## jmina le linji be ro stuzi be pa valsi ne'i le se ciska fi le liste `list`
  ##   .i `seen` cu liste ro stuzi be le valsi
  for i in seen[0 ..< min(seen.len, FOUND_MOST)]:
    let
      (phrase, place) = CURRENT.placement(lookups, i, LANGUAGE_SHOWN)
      line = foundLine(LANGUAGE_SHOWN, CURRENT.sentenceAt(i), phrase, place)
    capture i:
      let row = list.rowed(cstring(line), said(Caption.GoTo), "", proc() = wentTo(i))
      # le sumti cu barda ki'u lo nu le prenu cu sisku ke'a ne'i le se ciska
      let at = line.find(phrase)
      if phrase.len > 0 and at >= 0:
        let label = row.firstElementChild
        label.textContent = cstring(line[0 ..< at])
        label.append spanned("b", "", cstring(phrase)).lojbanic
        label.append texted(cstring(line[at + phrase.len .. ^1]))


func ordered(a, b: (Match, int)): int =
  ## jdice le porsi be re linji ta'i lo ni vajni
  ##   .i le stuzi cu jdice va'o lo nu le ni vajni cu mintu
  if a[0] < b[0]: -1 elif b[0] < a[0]: 1 else: cmp(a[1], b[1])


proc commandsAll(is_given: bool): seq[Command] =
  ## ro se zukte pe le liste ta'i le porsi be le vomoi pixra
  ##   .i va'o lo nu `is_given` cu jetnu kei ji'a ro mupli .e ro se ciska be le prenu
  # ro fancu poi selzba ne'i pa nu rapli cu ralte pa cmima po'o ta'i lo nu dunda ri pa fancu
  proc flipping(toggle: JsObject): proc() = (proc() = toggle.flipped)
  proc clicking(button: JsObject): proc() = (proc() = discard button.click())
  proc replacing(held: Kept): proc() = (proc() = replaced(held.text, held.key, held.caret))

  let switches = [(Caption.ShowBars, "show-bars", Action.Bars),
      (Caption.ShowGlosses, "show-english", Action.Glosses),
      (Caption.ShowClasses, "show-gloss", Action.Classes),
      (Caption.ShowSentence, "show-structure", Action.Structure)]
  result.add Command(group: Caption.Show, label: said(Caption.ShowMeaning),
      state: said(if IS_MEANING: Caption.Meaning else: Caption.Role),
      key: Action.Meaning.shownKey, act: proc() = meant(not IS_MEANING))
  for (caption, id, action) in switches:
    let toggle = byId(cstring(id))
    result.add Command(group: Caption.Show, label: said(caption), key: action.shownKey,
        state: said(if toggle.checked.to(bool): Caption.On else: Caption.Off),
        act: toggle.flipping)
  result.add Command(group: Caption.Show, label: said(Caption.Labels),
      state: cstring(NAMES_LANGUAGE[LANGUAGE_SHOWN]), key: Action.Labels.shownKey,
      act: proc() = acted(Action.Labels))
  for (caption, key, act) in [(Caption.NewText, cstring(""), proc() = replaced("")),
      (Caption.Explain, cstring(""), explained),
      (Caption.GoNext, Action.Next.shownKey, problemNext),
      (Caption.CopyGloss, cstring(""), glossCopied), (Caption.CopyNif, cstring(""), nifCopied)]:
    result.add Command(group: Caption.Text, label: said(caption), key: key, is_rested: true,
        act: act)
  result.add Command(group: Caption.Show, label: said(Caption.OnlyNew), is_rested: true,
      state: said(if IS_ONLY_NEW: Caption.On else: Caption.Off), act: onlyNewFlipped)
  result.add Command(group: Caption.Show, label: said(Caption.ShowFrames), is_rested: true,
      state: said(if IS_CURVE_SHOWN: Caption.On else: Caption.Off), key: Action.Frames.shownKey,
      act: framesFlipped)
  if not is_given: return
  for button in byId("samples").queryAll("button"):
    result.add Command(group: Caption.Samples, label: button.textContent.to(cstring),
        act: button.clicking)
  for k in 0..<TEXTS_LISTED.len:
    result.add Command(group: Caption.Texts, label: TEXTS_LISTED[k].text.lineFirst,
        act: TEXTS_LISTED[k].replacing)


proc listed(query: cstring) =
  ## jmina ro linji poi mapti le se sisku le liste be lo se zukte
  ##   .i lo girzu cu porsi ta'i le traji vajni linji be ri
  ##   .i lo linji cu porsi ta'i lo ni vajni
  ##   .i pa se sisku poi du pa valsi cu jarco ro se zukte ta'i le porsi be le vomoi pixra
  ##   .i lo kunti se sisku cu jarco ro batke pe `#menu` .e ro se zukte poi ponse no batke
  ##       to `#1561` toi
  let
    list = byId("palette-list")
    is_blank = ($query).normal.len == 0
  byId("palette").toggled("searched", not is_blank)

  # jarco le se zukte poi ponse no batke va'o lo nu le se sisku cu kunti
  #   .i no linji cu se cuxna
  #   .i ki'u bo pa nu danre `Enter` cu na ka'e zukte pa da poi le prenu na cuxna ke'a
  #   .i ro linji cu stali va'o lo nu no selci'a be ri cu cenba to `#1489` toi
  if is_blank:
    let commands = commandsAll(false)
    var texts = cstring(NAMES_LANGUAGE[LANGUAGE_SHOWN])
    for command in commands:
      if command.is_rested: texts = texts.join("\n").join(command.label).join(command.state)
    if list.changedTo(texts):
      list.emptied
      ROWS.setLen 0
      for command in commands:
        if command.is_rested:
          discard list.rowed(command.label, command.state, command.key, command.act)
    moved(-1)
    return
  list.changedTo("")
  list.emptied
  ROWS.setLen 0
  drawnPending()  # le se facki cu vasru ro stuzi be pa valsi ne'i le ca selci'a

  # cuxna ro valsi .e ro se zukte poi mapti gi'e porsi lo girzu ta'i le traji vajni linji
  #   .i pa se sisku poi du pa valsi cu jarco ro se zukte ta'i le porsi be le vomoi pixra
  #       to `D2 b` pe `#1254` toi
  let
    words = wordsFound(query)
    is_word = words.len > 0 and $words[0][0] == ($query).normal
    commands = commandsAll(not is_word)
    filter = if is_word: "" else: $query
    groups_all = [Caption.WordGroup, Caption.Show, Caption.Text, Caption.Samples, Caption.Texts]
  var matches, groups: seq[(Match, int)]
  for k in 0..<commands.len:
    let found = matched(filter, $commands[k].label, Field.Command)
    if found.isSome: matches.add (found.get, k)
  if not is_word: matches.sort(ordered)
  if words.len > 0: groups.add (words[0][1], 0)
  for g in 1 .. groups_all.high:
    for (match, k) in matches:
      if commands[k].group != groups_all[g]: continue
      groups.add (match, g)
      break
  if not is_word: groups.sort(ordered)

  # jmina lo girzu .e lo linji be ri
  for (best, g) in groups:
    list.grouped(groups_all[g])
    if groups_all[g] == Caption.WordGroup:
      for n, (spoken, match) in words:
        list.wordRowed(spoken, spoken.toMeaning.get, should_list_seen = n == 0)
      continue
    for (match, k) in matches:
      if commands[k].group == groups_all[g]:
        discard list.rowed(commands[k].label, commands[k].state, commands[k].key, commands[k].act)
  moved(if ROWS.len > 0: 0 else: -1)


proc soughtNow*() =
  ## sisku le selci'a poi denpa lo nu se sisku
  if not IS_SOUGHT: return
  IS_SOUGHT = false
  listed(byId("palette-input").value.to(cstring))


proc sought() =
  ## cpedu pa nu sisku ba lo nu le lerfu cu se pixra to `#1561` toi
  ##   .i se ki'u bo le lerfu cu na denpa pa nu sisku
  ##   .i ro lerfu poi ba pa cpedu cu klama ku'o cu cpedu no drata nu sisku
  if IS_SOUGHT: return
  IS_SOUGHT = true
  discard framed(Work.Controls, proc() = discard later(Work.Controls, soughtNow, 0))


proc offered() =
  ## jmina pa batke ro se ciska be le prenu gi'e sinxa le ca selci'a to `#1561` toi
  ##   .i pa se ciska poi na zvati ro batke cu se facki ta'i lo nu sisku
  ##   .i ro batke cu stali va'o lo nu `KEPT_KEY` .e le vreji .e le pamoi linji be ri cu stali
  ##   .i se ki'u bo pa batke cu tcidu le ca se ciska ca lo nu ri se samcu'a
  let chips = byId("texts")
  TEXTS_LISTED = keptAll()
  template held: untyped = TEXTS_LISTED
  let count = min(held.len, TEXTS_OFFERED)
  var texts = KEPT_KEY
  for k in 0..<count: texts = texts.join("\n").join(held[k].key).join(held[k].text.lineFirst)
  if chips.changedTo(texts):
    chips.emptied
    byId("labels-texts").hidden = held.len == 0
    for k in 0..<count:
      let button = spanned("button", "chip", held[k].text.lineFirst).lojbanic
      button.attribute("type", "button")
      button.attribute("data-text", held[k].key)
      button.pressed(held[k].key == KEPT_KEY)
      chips.append button
      capture k:
        button.listened("click", Work.Controls, proc(event: JsObject) =
          let kept = TEXTS_LISTED[k]
          paletted(false)
          replaced(kept.text, kept.key, kept.caret))
  let samples = byId("samples").queryAll("button")
  for k in 0..<samples.len: samples[k].pressed(TEXTS_GIVEN[k] == CURRENT.text)


proc paletted(is_shown: bool) =
  ## jarco ja mipri le liste be lo se zukte
  ##   .i lo nu mipri cu xruti le cuxna pe le batke le selci'a to `returned` toi
  let back = byId("palette-back")
  if back.isNull or back.hidden.to(bool) != is_shown: return
  back.hidden = not is_shown
  IS_SOUGHT = false
  if not is_shown:
    returned()
    return
  # le liste cu se pixra pu lo nu le papri cu pixra le se tcidu to `#1489` toi
  #   .i pa valsi poi ca'o se ciska cu mulno ca ti ki'u lo nu le cuxna pe le batke cu cliva
  wordClosed()
  let input = byId("palette-input")
  quieted(false)
  kept()
  input.value = cstring("")
  offered()
  listed("")
  # le liste cu zvati le gapru be le se viska
  #   .i se ki'u bo no da cu nitcu lo nu le papri cu muvdu
  if IS_TOUCHED: byId("palette").focusedStill else: input.focusedStill


const ITEMS_MENU = cstring("button, .menu input, summary, a, [role=option]")
  ## ro dacti poi pa batke cu ka'e klama ke'a ne'i le liste be lo se zukte

proc shownIn(node: JsObject, selector: cstring): seq[JsObject] {.importjs:
  "Array.from(#.querySelectorAll(#)).filter(function(n) { var h = n.closest('label') || n; " &
  "var r = h.getBoundingClientRect(); return r.width > 1 && r.height > 1 && " &
  "(!h.checkVisibility || h.checkVisibility()); })".}
  ## ro dacti ne'i `node` poi mapti `selector` gi'e se viska ta'i le porsi be le papri


proc walked(event: JsObject) =
  ## cadzu le liste be lo se zukte ta'i lo batke to `#1561` toi
  ##   .i va'o lo kunti se sisku `←` .e `→` cu klama le lamji dacti
  ##   .i ji'a `↑` .e `↓` cu klama le jibni dacti be le lamji linji to `cellBeyond` toi
  ##   .i ro mu'e klama fi le korbi be le liste cu klama le stuzi be lo nu sisku
  ##   .i `Enter` .e le kunti batke cu zukte
  ##   .i lo lerfu cu klama le stuzi be lo nu sisku gi'e se ciska ri
  ##   .i `Tab` cu stali le liste to `aria-modal` toi
  if event.altKey.to(bool) or event.ctrlKey.to(bool) or event.metaKey.to(bool): return
  let
    name = event.key.to(cstring)
    input = byId("palette-input")
    items = byId("palette").shownIn(ITEMS_MENU)
    at = items.find(event.target)
    is_searched = byId("palette").hasClass("searched")
  if items.len == 0: return

  # `Tab` cu cliva pa korbi be le liste gi'e klama le drata korbi
  if name == "Tab":
    let stops = @[input] & items.filterIt(it.tabIndex.to(int) >= 0)
    if event.shiftKey.to(bool) and event.target == input: stops[^1].focused
    elif not event.shiftKey.to(bool) and event.target == stops[^1]: input.focused
    else: return
    event.prevented
    return
  if is_searched and at < 0: return

  # pa dacti poi ponse le cuxna cu se zukte ta'i lo nu samcu'a
  #   .i ki'u bo lo samtci cu cupra pa nu samcu'a ca re drata temci
  if at >= 0 and (name == "Enter" or name == " "):
    event.prevented
    if items[at].matchesOn("input"): items[at].flipped else: discard items[at].click()
    return
  if at >= 0 and (name.lengthUnits == 1 or name == "Backspace"):
    input.focused
    return
  var goal = -1
  case $name
  of "ArrowRight":
    if at < 0: return
    goal = if at + 1 < items.len: at + 1 else: -1
  of "ArrowLeft":
    if at < 0: return
    goal = at - 1
  of "ArrowDown", "ArrowUp":
    let is_down = name == "ArrowDown"
    if at < 0: goal = if is_down: 0 else: items.high
    else:
      let cells = items.mapIt((let r = it.outer.rect; (r.left.to(float), r.top.to(float))))
      goal = cells.cellBeyond(at, is_down)
  else: return
  event.prevented
  (if goal < 0: input else: items[goal]).focused


proc wiredPalette() =
  ## jitro le liste be lo se zukte .e le batke poi kalri ri
  ##   .i ro nu samcu'a ne'i le liste cu na klama le papri ki'u lo nu ri ganlo le karda
  let back = byId("palette-back")
  if back.isNull: return
  byId("palette-open").listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    IS_TOUCHED = event.isTouch
    paletted(true))
  back.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    if event.target == back: paletted(false))
  back.listened("keydown", Work.Controls, proc(event: JsObject) =
    if event.key.to(cstring) != "Escape":
      event.walked
      return
    event.prevented
    discard event.stopPropagation()
    paletted(false))
  # `Firefox` cu cupra pa nu samcu'a ca lo nu le kunti batke cu se toldanre
  back.listened("keyup", Work.Controls, proc(event: JsObject) =
    if event.key.to(cstring) == " " and event.target != byId("palette-input"): event.prevented)
  let input = byId("palette-input")
  input.listened("input", Work.Controls, proc(event: JsObject) = sought())
  input.listened("keydown", Work.Controls, proc(event: JsObject) =
    # le remoi `/` cu ciska ri ne'i le selci'a ki'u lo nu le pamoi cu kalri le liste
    let
      name = event.key.to(cstring)
      is_blank = input.value.to(cstring).lengthUnits == 0
    # `Enter` .e `↓` cu zukte pa linji pe le se sisku poi ca se ciska
    if name in [cstring("ArrowDown"), "ArrowUp", "Enter", "Tab"]: soughtNow()
    if name == "/" and is_blank:
      paletted(false)
      let chosen = selectionOffsets()
      if chosen.isSome:
        edited(min(chosen.get[0], chosen.get[1]), max(chosen.get[0], chosen.get[1]), "/",
            "insertText", chosen)
    elif is_blank: return
    elif name == "ArrowDown" and ROWS.len > 0: moved((AT + 1) mod ROWS.len)
    elif name == "ArrowUp" and ROWS.len > 0: moved((max(AT, 0) + ROWS.len - 1) mod ROWS.len)
    elif name == "Enter": ran(AT)
    else: return
    event.prevented
    discard event.stopPropagation())
  entriesPrepared()



#[ ni'o ni'o ni'o lo nu jitro le stuzi ]#

proc settled() =
  ## muvdu le cuxna poi pa nu samcu'a cu punji ke'a lo bartu be le selci'a le stuzi be ri
  let sel = selection()
  if IS_COMPOSING or sel.rangeCount.to(int) == 0 or not sel.isCollapsed.to(bool) or
      not EDITOR.contains(sel.focusNode).to(bool): return
  let node = sel.focusNode
  if node.nodeType.to(int) == 3 and not node.parentElement.closest("[data-s]").isNull: return
  let (pn, po) = toPoint(toOffset(node, sel.focusOffset.to(int)))
  if pn != node or po != sel.focusOffset.to(int): sel.setBaseAndExtent(pn, po, pn, po)


proc wiredEditor() =
  ## jitro ro nu cenba poi le prenu cu rinka ke'a
  EDITOR.listened("beforeinput", Work.Typing, proc(event: JsObject) =
    let kind = event.inputType.to(cstring)
    if kind == "insertCompositionText" or (event.isComposing.to(bool) and
        kind != "insertFromComposition"): return
    event.prevented
    quieted(true)
    if kind == "historyUndo": UNDO.history(REDO); return
    if kind == "historyRedo": REDO.history(UNDO); return
    if kind == "insertFromComposition" or kind == "deleteCompositionText": return
    let chosen = selectionOffsets()
    if chosen.isNone: return
    let text = CURRENT.text
    var
      (low, high) = (min(chosen.get[0], chosen.get[1]), max(chosen.get[0], chosen.get[1]))
      inserted: cstring = ""
    if kind == "insertText":
      inserted = (if event.data.isNull: cstring("") else: event.data.to(cstring))
    elif kind in [cstring("insertReplacementText"), "insertFromDrop", "insertFromPaste",
        "insertFromYank"]:
      inserted = event.plain
      if kind != "insertFromPaste":
        let target = event.toTarget
        if target.isSome: (low, high) = target.get
    elif kind == "insertParagraph" or kind == "insertLineBreak": inserted = "\n"
    elif kind in [cstring("deleteContentBackward"), "deleteContentForward", "deleteWordBackward",
        "deleteWordForward"]:
      # pa jbobatke poi vimcu pa pagbu be le selci'a cu cmene le pagbu ne'i le nu fasnu
      let target = if low == high: event.toTarget else: none((int, int))
      if target.isSome and target.get[1] > target.get[0]: (low, high) = target.get
      elif low == high:
        if kind == "deleteContentBackward": low = text.before(low)
        elif kind == "deleteContentForward": high = text.after(high)
        elif kind == "deleteWordBackward": low = text.wordBack(low)
        else: high = text.wordOn(high)
    elif kind in [cstring("deleteSoftLineBackward"), "deleteHardLineBackward"]:
      if low == high:
        var s = low
        while s > 0 and text.slice(s - 1, s) != "\n": dec s
        low = if s == low: text.before(low) else: s
    elif kind in [cstring("deleteSoftLineForward"), "deleteHardLineForward"]:
      if low == high:
        var e = high
        while e < text.lengthUnits and text.slice(e, e + 1) != "\n": inc e
        high = if e == high: min(text.lengthUnits, high + 1) else: e
    elif kind notin [cstring("deleteByCut"), "deleteByDrag", "deleteContent"]: return
    edited(low, high, inserted.lineEnds, kind, chosen))
  EDITOR.listened("keydown", Work.Typing, proc(event: JsObject) =
    # `Alt+←` .e `Alt+→` cu muvdu le korbi fi pa valsi va'o lo nu no pagbu cu se cuxna
    #   .i ji'a go'i fi lo pagbu
    let
      name = event.key.to(cstring)
      is_chosen = not DRAWING.isNil and DRAWING.clicked.isSome
      is_part = event.altKey.to(bool) and not event.shiftKey.to(bool) and
          (name in [cstring("ArrowUp"), "ArrowDown"] or
          (is_chosen and name in [cstring("ArrowLeft"), "ArrowRight"]))
    if not is_part and not event.metaKey.to(bool) and name in [cstring("ArrowLeft"),
        "ArrowRight", "ArrowUp", "ArrowDown", "Home", "End"]:
      if moved(event): event.prevented
      if not event.shiftKey.to(bool): followedLater()
      return
    if name == "PageUp" or name == "PageDown": followedLater()
    if not (event.ctrlKey.to(bool) or event.metaKey.to(bool)) or event.altKey.to(bool): return
    if name == "z" or name == "Z":
      event.prevented
      if event.shiftKey.to(bool): REDO.history(UNDO) else: UNDO.history(REDO)
    elif name == "y" or name == "Y":
      event.prevented
      REDO.history(UNDO))
  # le cfika cu cpacu le selci'a po'o
  proc copied(event: JsObject): Option[(int, int, bool)] =
    let chosen = selectionOffsets()
    if chosen.isNone or chosen.get[0] == chosen.get[1]: return none((int, int, bool))
    let (low, high) = (min(chosen.get[0], chosen.get[1]), max(chosen.get[0], chosen.get[1]))
    event.clipboardData.setData("text/plain", CURRENT.text.slice(low, high))
    event.prevented
    chosen
  EDITOR.listened("copy", Work.Typing, proc(event: JsObject) = discard event.copied)
  EDITOR.listened("cut", Work.Typing, proc(event: JsObject) =
    let chosen = event.copied
    if chosen.isSome:
      let (low, high) = (min(chosen.get[0], chosen.get[1]), max(chosen.get[0], chosen.get[1]))
      edited(low, high, "", "deleteByCut", chosen))
  EDITOR.listened("dragstart", Work.Typing, proc(event: JsObject) = event.prevented)
  EDITOR.listened("compositionstart", Work.Typing, proc(event: JsObject) =
    IS_COMPOSING = true
    quieted(true)
    let chosen = selectionOffsets()
    COMPOSED = (if chosen.isSome: some((chosen.get[0], chosen.get[1])) else: none((int, int))))
  EDITOR.listened("compositionend", Work.Typing, proc(event: JsObject) =
    IS_COMPOSING = false
    let was = COMPOSED
    COMPOSED = none((int, int))
    adopted(if was.isSome: some((was.get[0], was.get[1], false)) else: none((int, int, bool))))
  EDITOR.listened("input", Work.Typing, proc(event: JsObject) =
    if IS_COMPOSING or event.isComposing.to(bool): return
    if readBack()[0] != CURRENT.text: adopted(none((int, int, bool))))
  # pa nu muvdu le papri cu vimcu le se cuxna pe le pevycpu
  #   .i se ki'u bo pa valsi poi le papri cu muvdu ke'a fi le pevycpu cu jarco no karda
  SELF.listened("scroll", Work.Scrolling, proc(event: JsObject) =
    IS_SCROLLED = true
    caretReleased()
    if ROOM > 0: roomShrunk()
    if IS_BUSY: viewSent()
    if not DRAWING.isNil: DRAWING.loadAsked
    if DRAWING.isNil or DRAWING.hovered.isNone: return
    DRAWING.hovered = none(Key)
    DRAWING.highlighted(DRAWING.clicked))
  # le papri cu muvdu fi le se cuxna ji'a va'o lo nu pa cnino pixra cu sisti le pu nu muvdu
  #     to `#1561` toi
  #   .i le remoi nu muvdu cu fasnu pa roi po'o
  SELF.listened("scrollend", Work.Scrolling, proc(event: JsObject) =
    if not IS_REVEALING: return
    if not DRAWING.isNil and DRAWING.clicked.isSome: DRAWING.revealed(DRAWING.clicked.get, true)
    IS_REVEALING = false)
  # pa nu cenba le ni ganra be le papri cu muvdu le valsi poi se cuxna fi lo gapru be le karda
  #   .i `reveal` pe le mumoi pixra cu go'i ji'a
  #   .i lo nu cenba poi fasnu ca pa pixra cu rinka pa nu muvdu po'o
  SELF.listened("resize", Work.Scrolling, proc(event: JsObject) =
    unframed(RAF_REVEAL)
    RAF_REVEAL = framed(Work.Scrolling, proc() =
      if not DRAWING.isNil and DRAWING.clicked.isSome: DRAWING.revealed(DRAWING.clicked.get)))
  # le linji pe le korbi cu stali ca lo nu pa pagbu cu cenba le ni ganra ba pa nu pixra
  #   .i pa nu danre pa batke .a pa nu muvdu le papri fi le prenu cu sisti lo nu jgari
  #   .i pa nu muvdu le papri secau lo nu danre cu sisti ri ji'a to `caretReleased` toi
  #   .i ro nu cenba cu rapli rinka lo nu jgari to `caretHeld` toi
  #   .i ki'u bo le papri cu pixra pa pagbu po'o ca pa pixra
  #   .i le nu sisti cu lidne le nu le samtci cu jgari pa cnino stuzi to `is_early` toi
  #   .i le nu jgari cu srana pa stuzi be le korbi po'o
  #   .i se ki'u bo pa nu ri muvdu secau lo nu danre cu sisti ri ji'a mu'a lo nu voksa jitro
  discard EDITOR.observed(proc() =
    if now() >= TIME_HELD_END or IS_REVEALING: return
    if caretOffset() == CARET_HELD: caretHeld(TOP_HELD) else: TIME_HELD_END = 0.0)
  for name in [cstring("keydown"), "pointerdown", "wheel", "touchstart"]:
    DOCUMENT_PAGE.listened(name, Work.Controls, is_early = true, handler = proc(event: JsObject) =
      TIME_HELD_END = 0.0
      IS_REVEALING = false)
  # pa nu pencu .a pa nu muvdu le papri fi le prenu .a pa nu cuxna pa drata dacti cu mulno le valsi
  #     poi ca'o se ciska to `#1489D7` toi
  for name in [cstring("pointerdown"), "wheel", "touchstart"]:
    DOCUMENT_PAGE.listened(name, Work.Typing, proc(event: JsObject) =
      quieted(false)
      wordClosed())
  DOCUMENT_PAGE.listened("pointerdown", Work.Controls, proc(event: JsObject) =
    IS_TOUCHED = event.isTouch)
  DOCUMENT_PAGE.listened("pointermove", Work.Pointing, proc(event: JsObject) =
    if not event.isTouch: discard event.tracked)
  for bar in DOCUMENT_PAGE.queryAll(".bar"):
    bar.listened("focusin", Work.Controls, proc(event: JsObject) = quieted(false))
  # le samtci cu ralte le se ciska pu lo nu le papri cu cliva
  #   .i pa fonxa cu ka'e sisti le papri gi'e cupra no `pagehide` ba lo nu ri mipri le papri
  SELF.listened("pagehide", Work.Typing, proc(event: JsObject) = left())
  DOCUMENT_PAGE.listened("visibilitychange", Work.Typing, proc(event: JsObject) = left())
  EDITOR.listened("focusout", Work.Typing, proc(event: JsObject) = wordClosed())
  DOCUMENT_PAGE.listened("selectionchange", Work.Typing, proc(event: JsObject) =
    if not IS_COMPOSING:
      settled()
      let chosen = selectionOffsets()
      if chosen.isSome: (ANCHOR_KEPT, CARET_KEPT) = (chosen.get[0], chosen.get[1])
      # pa nu muvdu le korbi fi lo bartu be le valsi poi ca'o se ciska cu mulno ri to `#1489D7` toi
      if CARET_TYPED >= 0 and (chosen.isNone or chosen.get[0] != CARET_TYPED or
          chosen.get[1] != CARET_TYPED): wordClosed()
      # pa nu pixra poi denpa cu pixra le tricu ji'a to `drawnPending` toi
      if IS_STRUCTURE and not IS_DRAW_PENDING and DOCUMENT_PAGE.activeElement == EDITOR:
        structured())
  DOCUMENT_PAGE.listened("click", Work.Pointing, proc(event: JsObject) =
    # pa nu samcu'a ne'i le ctuca .a le stedu be le papri .a le tricu .a le liste be lo se zukte
    #     cu na vimcu le cuxna
    #   .i ki'u bo pa nu samcu'a pa batke cu simsa pa nu danre le batke pe `Alt`
    if not DRAWING.isNil and not DRAWING.box.contains(event.target).to(bool) and
        event.target.closest(".lesson, .bar, .structure, .palette-back").isNull:
      DRAWING.closed)
  DOCUMENT_PAGE.listened("keydown", Work.Controls, proc(event: JsObject) =
    if event.isComposing.to(bool): return
    IS_TOUCHED = false
    if event.key.to(cstring) == "Escape":
      acted(Action.Close)
      return
    # le batke po'u `/` cu kalri le liste be lo se zukte
    #   .i le lerfu poi le batke cu cupra ke'a cu se cipra
    #   .i le stuzi be le batke na se cipra
    #   .i ki'u bo lo drata ganzu be lo batke cu ponse `/` bu'u lo drata stuzi
    if event.key.to(cstring) == "/" and not (event.altKey.to(bool) or event.ctrlKey.to(bool) or
        event.metaKey.to(bool)) and byId("palette-back").hidden.to(bool):
      event.prevented
      acted(Action.Palette)
      return
    # le papri cu rivbi lo nu danre `Alt+←` .a `Alt+→` va'o lo nu pa pagbu cu se cuxna
    #   .i le papri cu go'i ji'a va'o lo nu no prula'i ja bavla'i pagbu cu zvati
    #   .i ki'u bo pa nu danre poi dukse cu na rinka lo nu le prenu cu cliva le papri
    #   .i ki'u bo `Alt+←` .e `Alt+→` cu batke lo nu muvdu fi le prula'i .a le bavla'i papri
    #       bu'u `Windows` .e `Linux`
    let
      code = $event.code.to(cstring)
      is_chosen = not DRAWING.isNil and DRAWING.clicked.isSome
      is_open = not byId("palette-back").hidden.to(bool)
      is_control = (if IS_APPLE: event.metaKey else: event.ctrlKey).to(bool)
      is_meta = (if IS_APPLE: event.ctrlKey else: event.metaKey).to(bool)
    for action in Action:
      if action in {Action.Close, Action.Palette}: continue
      if action in {Action.Earlier, Action.Later} and not is_chosen: continue
      if not action.isShortcut(code, event.altKey.to(bool), is_control, is_meta,
          event.shiftKey.to(bool)): continue
      event.prevented
      # le liste cu mipri le karda
      #   .i se ki'u bo lo batke poi cuxna pa pagbu cu zukte no da ca ti
      if is_open and action in {Action.Wider .. Action.Next}: return
      acted(action)
      # pa dacti poi se mipri cu cirko le cuxna pe le batke
      if not is_open and DOCUMENT_PAGE.activeElement.isLost: returned(should_show = false)
      return
    # pa lerfu cu se ciska ne'i le selci'a va'o lo nu no stuzi be lo nu ciska cu ponse le cuxna
    #   .i le papri na rivbi le nu danre
    #   .i se ki'u bo le samtci cu ciska le lerfu
    if is_open or is_control or is_meta or event.altKey.to(bool) or
        event.key.to(cstring).lengthUnits != 1: return
    let node = DOCUMENT_PAGE.activeElement
    if node == EDITOR or (event.key.to(cstring) == " " and not node.isLost): return
    returned(should_show = false))


proc wiredControls() =
  ## jitro ro batke pe lo mupli .e le ci batke po'u `Show`
  let chips = byId("samples")
  for (name, text) in SAMPLES:
    let button = spanned("button", "chip", cstring(name))
    button.attribute("data-sample", cstring(text))
    chips.append button
    TEXTS_GIVEN.add cstring(text)

  # ro selfi'i poi le zbasu cu punji ke'a le papri cu ponse pa batke to `#1382D7` toi
  #   .i le batke cu ralte le namcu be le selfi'i po'o
  #   .i ki'u bo le selfi'i pe `Alice` cu vasru ji'i 150 ki'o lerfu
  let
    node_works = byId("works")
    found = if node_works.isNull: parsed("[]") else: parsed(node_works.textContent.to(cstring))
  for k in 0..<found.length.to(int):
    let
      work = found[k]
      button = spanned("button", "chip", work.name.to(cstring))
    button.attribute("data-work", cstring($k))
    button.attribute("title", work.source.to(cstring))
    chips.append button
    TEXTS_GIVEN.add work.text.to(cstring)

  # ro fancu poi selzba ne'i pa nu rapli cu ralte pa cmima po'o to `capture` toi
  for k, button in chips.queryAll("button"):
    button.attribute("type", "button")
    capture k:
      button.listened("click", Work.Controls, proc(event: JsObject) =
        paletted(false)
        replaced(TEXTS_GIVEN[k]))
  for (id, class_name) in [(cstring("show-gloss"), cstring("no-gloss")),
      (cstring("show-bars"), cstring("no-bars")), (cstring("show-english"), cstring("no-english"))]:
    let toggle = byId(id)
    if toggle.isNull: continue
    capture class_name:
      toggle.listened("change", Work.Controls, proc(event: JsObject) =
        EDITOR.toggled(class_name, not event.target.checked.to(bool))
        redrawn())


proc measured() {.importjs:
  "(function(e) { var p = document.createElement('span'); " &
  "p.style.cssText = 'position: absolute; visibility: hidden; white-space: pre; " &
  "font: 10.5px/13px var(--mono); letter-spacing: .02em'; " &
  "p.textContent = 'MMMMMMMMMMMMMMMMMMMM'; document.body.append(p); " &
  "e.style.setProperty('--gl-ch', p.getBoundingClientRect().width / 20 + 'px'); " &
  "p.remove(); })(document.getElementById('editor'))".}
  ## mapti le ni ganra be pa lerfu pe le cmene be lo selma'o


proc scriptText*(): cstring {.importjs:
  "(document.currentScript ? document.currentScript.text : '')".}
  ## le selci'a pe le samtci poi gunka


proc current*(): Model = CURRENT
  ## le se tcidu poi le papri cu ca pixra ke'a


proc loadedAll*() =
  ## pixra ro pagbu be le selci'a pe le papri
  ##   .i le cipra pe `tests/browser` po'o cu pilno ri
  ##   .i le pixra poi ca zvati cu stali lo nu pixra ro pagbu
  ##   .i ku'i pa cnino pixra cu pixra lo pagbu poi jibni le se viska po'o
  if DRAWING.isNil: return
  DRAWING.is_whole = true
  for u in 0..<DRAWING.units.len: DRAWING.loaded(u)
  DRAWING.marked(if DRAWING.hovered.isSome: DRAWING.hovered else: DRAWING.clicked)
  DRAWING.namedAnew


proc chunksWords*(): seq[(int, int)] =
  ## le klani be lo pagbu .e lo valsi pe ro girzu pe le pixra to `WORDS_CHUNK` toi
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
  if DRAWING.isNil: return
  for c in 0..<DRAWING.chunks.len:
    let units = DRAWING.unitsChunk(c)
    var words = 0
    for u in units: words += DRAWING.units[u].weight
    result.add (units.len, words)


proc answersTaken*(): int = ANSWERS
  ## lo klani be lo se tcidu poi le gunka cu dunda ke'a


proc readsAsked*(): int = ASKED
  ## lo klani be lo nu le papri cu cpedu lo nu tcidu fi le gunka
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
proc textAsked*(): cstring = WANTED
  ## le selci'a poi le papri cu romoi cpedu lo nu tcidu ke'a
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri


proc paragraphsRead*(): int = PARAGRAPHS_READ
  ## lo klani be lo ju'agri poi le romoi nu tcidu cu cnino tcidu ke'a
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri


proc rootsLabeled*(): (int, int) =
  ## le klani be ro tricu poi se ciska ku'o .e le klani be ro tricu pe le pixra
  ##   .i pa tricu cu se ciska ca lo nu pa pagbu be ri cu se pixra po'o to `labeled` toi
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
  if DRAWING.isNil: return (0, 0)
  for k in 0..<DRAWING.model.bars.len:
    if DRAWING.model.bars[k].parent >= 0: continue
    inc result[1]
    if DRAWING.is_rooted[k]: inc result[0]


proc chainsHeld*(): JsObject =
  ## le liste pe `chains` pe le pixra to `indexed` toi
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
  if DRAWING.isNil: newJsObject() else: DRAWING.lookups.chains.toJs


proc isIndexFresh*(): bool =
  ## jdice lo du'u ro liste pe `Lookups` pe le pixra cu mintu ro liste poi cnino se zbasu
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
  not DRAWING.isNil and DRAWING.lookups == DRAWING.model.indexed


proc partsTaken*(): int = PARTS
  ## lo klani be lo pagbu be lo se tcidu poi le gunka cu dunda ke'a to `#1430` toi


proc partFirst*(): (int, Model) = PART_FIRST
  ## le klani be lo ju'agri be'o .e le pamoi pagbu be le se spuda be le romoi nu cpedu
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri


proc viewAsked*(): Slice[int] = VIEW_ASKED
  ## le stuzi poi se viska ca le romoi nu cpedu ta'i `UTF-16`


proc isWorking*(): bool = not WORKER.isNil
  ## jdice lo du'u pa gunka cu tcidu le selci'a


proc isAsking*(): bool = IS_BUSY or IS_WANTED
  ## jdice lo du'u le papri cu denpa pa se tcidu


proc isWaiting*(): bool =
  ## jdice lo du'u le papri cu denpa pa se tcidu .a pa nu pixra to `aheadLater` .e `loadAsked` toi
  ##   .i pa pagbu cu jgari le pu pixra be vo'a gi'e ponse no stuna'u ze'a lo nu denpa
  ##   .i se ki'u bo pa cipra poi ke'a tcidu lo stuna'u cu denpa ji'a pa nu pixra to `#1546` toi
  isAsking() or RAF_AHEAD != 0 or TIMER_AHEAD != 0 or
      (not DRAWING.isNil and DRAWING.raf_load != 0)


proc facesTaken() =
  ## mapti le ni ganra be ro lerfu ba lo nu le papri cu cpacu pa cnino tadji be lo lerfu
  ##   .i rapypunji ro cmene va'o lo nu le ni ganra be pa lerfu cu cenba to `#1561` toi
  ##   .i ki'u bo le pamoi pixra cu lidne lo nu le tadji cu klama
  let old = lettersWide()
  LUT_WIDTH_BY_LETTER.widthsCleared
  if old == 0.0 or DRAWING.isNil: return
  widthsMeasured([])
  if lettersWide() != old: DRAWING.renamed


proc wiredPage*() =
  ## jitro le stuzi be lo nu ciska .e lo batke gi'e pixra le romoi se ciska be le prenu
  ##   .i va'o lo nu le samtci cu ralte no se ciska kei jarco le lisri to `TEXT_TALE` toi
  EDITOR = byId("editor")
  wiredEditorPage()
  wiredEditor()
  wiredControls()
  wiredStructure()
  wiredPalette()
  wiredFrames()
  measured()
  DOCUMENT_PAGE.fonts.ready.then(proc() = measured())
  DOCUMENT_PAGE.fonts.listened("loadingdone", Work.Drawing, proc(event: JsObject) = facesTaken())
  let held = keptAll()
  if held.len == 0:
    # le gunka cu tcidu le lisri ki'u lo nu ri clani
    #   .i se ki'u bo le papri cu jarco le selci'a pu lo nu tcidu
    CURRENT.text = cstring("")
    changed(cstring(TEXT_TALE), 0, is_shown = true)
    EDITOR.focusedStill
    selected(0, 0)
    return
  # le gunka cu tcidu le se ciska be le prenu ki'u lo nu ri ka'e barda
  #   .i pa prenu poi pu ciska cu nitcu no nu ctuca le pamoi nu samcu'a
  for node in DOCUMENT_PAGE.queryAll(".page"): node.toggled("met", true)
  (KEPT_KEY, KEPT_TEXT) = (held[0].key, held[0].text)
  (CURRENT.text, ANCHOR_KEPT, CARET_KEPT) = (cstring(""), held[0].caret, held[0].caret)
  changed(held[0].text, held[0].caret, is_shown = true)
  EDITOR.focused
  selected(held[0].caret, held[0].caret)
  caretShown()


proc wired() =
  ## jitro le papri gi'e zbasu le gunka
  let script = scriptText()
  wiredPage()
  started(script)


if isWorkerLayers(): SELF.onmessage = answered
elif not DOCUMENT_PAGE.isNull and not defined(testing): wired()
