## le samtci pe le papri poi skari lo valsi gi'e pixra lo linji pe lo tricu ne'i le selci'a
##   .i le stuzi be lo nu ciska cu du le se ciska poi skari to `D2` pe `#1055` toi
##   .i ro nu cenba cu cenba le selci'a gi'e rinka lo nu le papri cu pixra le selci'a ca lo nu
##       le gunka cu dunda le se tcidu be ri to `#1489` toi
##   .i pa gunka cu tcidu ro ju'agri be le selci'a ta'i `readTextMarked` gi'e gunma le tricu ta'i lo
##       linji to `layers.nim` toi
##   .i le gunka cu ralte ro ju'agri poi pu se tcidu gi'e tcidu ro ju'agri poi cenba po'o to
##       `#1277D1` toi
##   .i se ki'u bo pa nu cenba be pa ju'agri cu tcidu pa ju'agri po'o
##   .i pa clani ju'agri cu se tcidu ta'i ro jufra be ri
##   .i se ki'u bo pa nu cenba be ri cu tcidu pa jufra po'o to `sentences.nim` toi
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
from std/strutils import find, join, parseEnum, parseFloat, replace, split, splitLines,
  splitWhitespace, strip, toLowerAscii

import ricysoho/[grammar, layers, names, prose, stream, terms]
from ricysoho/forms import Kind
from ricysoho/nif import HEADER, spelling, toNif
from ricysoho/places import toConverted, toPlace, toPlaces
from ricysoho/samples import TEXT_TALE
from ricysoho/sidebar import Fitting, Place, grow, placeFree, readCorner
from ricysoho/style import Shade
from ricysoho/tanru import Reading, Refusal, readWord
import ./[editor, files, fonts, frames, kept, lessons]
from ./settings import ACTIONS_FILE, ACTIONS_HELD, ACTIONS_MOVING, ACTIONS_RESTED,
    ACTIONS_UNLISTED, Bound, CHOICES_FIRST, Choices, FLIP, Fault, LATIN, LUT_LINE_BY_ACTION, OFF,
    ON, TEXT_FIRST, ariaChord, chords, goal, group, help, isForeign, isOn, isWriting, names, picked,
    shownChord, shownValue, taken, toChord, toLine, wordings, written
from ./search import Entry, Field, Match, `<`, matchedAny, normal, ranked, toEntry
from ./sentences import Sentence, StopNamed, isJoinable, isRefused, nodesJoined, stopAfter,
    stopFirst, toGroups, toSentence, toSentences
from ./draw import nil


func toScript[I: enum](names: array[I, string]): array[I, cstring] =
  ## fanva pa liste be `ricysoho/style` lo lerpoi pe `JavaScript` ca lo nu fanva le samtci
  ##   .i ki'u bo pa `string` ne'i `JavaScript` cu porsi lo namcu
  ##   .i se ki'u bo pa nu pixra pa valsi cu fanva no lerfu
  for i, name in names: result[i] = cstring(name)


func constructHeights(): array[Category, float] {.compileTime.} =
  ## zbasu le ni clani be pa linji ta'i le klesi be ri to `px` toi
  ##   .i `.cell i` pe `ricysoho/style` cu jdice ri ta'i le klesi pe `CLASS_MARK`
  for category, mark in style.CLASS_MARK:
    result[category] = if mark in ["thin", "dot"]: 2.0 else: 3.0


type Script {.pure.} = enum  ## le lertai be le se ciska to `#2342` toi
  Latin, Zbalermorna


const  # lo stodi pe le papri
  NAME_WORKER = "rictaigau layers"  ## le cmene be le gunka
  KEY_LANGUAGE = cstring("ricysoho-language")  ## le vreji poi le samtci cu ralte le bangu ne'i ke'a
  NAME_SETTINGS = "rictaigau.nif.txt"
    ## le cmene be le datnyvei be lo se cuxna
    ##   .i `claude.ai` cu to'e curmi `.nif`
  KEY_LINES = cstring("ricysoho-lines")
    ## le pu vreji be le stuzi be le se ciska ne'a le mlana to `settingsOpened` toi
  PAUSE_KEPT = 500
    ## lo temci be le romoi nu ciska bei le nu ralte le selci'a to `ms` toi
    ##   .i pa nu ralte cu ciska le mulno selci'a
    ##   .i se ki'u bo ri na fasnu ca ro lerfu
    ##   .i le nu cliva le papri cu ralte ji'a
    ##   .i se ki'u bo pa clani temci cu cirko no valsi
  TEXTS_OFFERED = 8
    ## le traji klani be lo se ciska poi ponse pa batke ne'i le liste
    ##   .i pa canko poi clani `800 px` cu jarco ro ri secau lo nu muvdu le liste
  LABEL_MOST = 60
    ## le traji klani be lo lerfu pe le cmene be pa se ciska
    ##   .i pa batke be le liste cu jarco ji'i 40 lerfu gi'e katna le drata
    ##   .i se ki'u bo pa namcu poi cmalu cu cirko lo se viska
  TIME_IDLE = MS_TASK_MOST - 1.0
    ## lo temci poi pa pagbu be lo nu cupra `ENTRIES` cu pilno ke'a to `ms` toi
    ##   .i le papri cu tcidu le junla ba ro valsi
    ##   .i se ki'u bo le romoi valsi cu ponse pa `ms` pu le traji pe pa nu gunka
  ROW = 7.0
    ## lo ni gapru be pa pagbu be lo linji ca lo nu surla to `px` toi
    ##   .i ri vasru pa linji poi clani `3 px` ku'o .e pa kunti be li 2 bei le gapru .e le dizlo
  HEIGHT_CATEGORY = constructHeights()  ## le ni clani be pa linji ta'i le klesi be ri to `px` toi
  ROW_OPEN = 14.0
    ## lo ni gapru be pa pagbu be lo linji ca lo nu pa cmene cu zvati ke'a
    ##   .i ri zmadu le ni clani be le linji be pa cmene be'o po'u `13 px`
  MARGIN_END = 1.0
    ## lo ni jbini be le korbi be pa valsi .e le fanmo be pa linji poi cfari ja fanmo bu'u le valsi
    ##     to `px` toi
    ##   .i ri mintu le namcu pe `.cell i.s` ne'i `ricysoho/style`
    ##   .i se ki'u bo re linji poi lamji cu sepli
  GAP_SIDE = 12.0
    ## le traji cmalu ni pa valsi poi se cuxna cu darno le mlana to `px` toi
    ##   .i ri mleca le kunti korbi be le papri be'o po'u `16 px`
    ##   .i se ki'u bo pa valsi poi cfari pa linji cu muvdu no da
  TIME_HELD = 500.0
    ## lo temci poi le papri cu jgari le linji pe le korbi ba pa nu pixra to `ms` .e `#1489D5 c` toi
    ##   .i ri zmadu le temci be lo nu pixra lo pagbu poi jibni
  GAP = 3.0
    ## lo ni jbini be pa cmene .e le linji poi lidne ke'a to `px` toi
    ##   .i ri du le ni clani be pa linji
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
    ##   .i ri ci mei ki'u lo nu `MARK_MORE` cu ci mei ji'a
  PITCH_DOT = 5.0
    ## lo ni jbini be le midju be re sferi pe `DOTS` to `px` toi
    ##   .i le kunti pagbu be re sferi cu du lo kunti pagbu be le sferi .e le linji
  HEIGHT_WORD* = 15.0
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
  SCREENS_FIRST = 0.5
    ## le klani be lo se viska poi le pamoi pixra cu jarco ro pagbu pe ke'a
    ##   .i ri kancu le gapru .e le cnita be le se viska
    ##   .i `unitsLoaded` cu pixra ro drata be `SCREENS_LOADED` ca lo bavla'i pixra
    ##   .i ki'u bo le prenu cu denpa le pamoi pixra po'o
    ##   .i le pamoi pixra cu temci `92–98 ms` ta'i li 0.5 .e `163–166 ms` ta'i li 2
    ##       ca lo nu 60 ju'agri cu cenba le smuni
    ##       to se merli ne'i `headless Chromium` de'i `2026-12-28` toi
  WORDS_WOKEN = 80
    ## le traji klani be lo valsi poi lo pagbu be ri cu sisti lo nu surla ca pa pixra
    ##   .i le skami cu pixra 100 valsi ze'a `1–2 ms` to se merli ne'i `headless Chromium`
    ##       de'i `2027-01-01` toi
    ##   .i ro drata gunka pe pa pixra cu temci ji'i `3 ms`
  WORDS_READIED = 24
    ## le traji klani be lo valsi pe pa pagbu poi pa pixra cu merli gi'e pixra ke'a to `readied` toi
    ##   .i pa barda pagbu cu se merli ca pa pixra gi'e se jarco ca le bavla'i
    ##   .i pa pixra cu temci ji'i `3.5 ms` .e `0.13 ms` ro valsi
    ##       to se merli ne'i `headless Chromium` de'i `2027-01-01` toi
    ##   .i se ki'u bo pa pagbu poi vasru 50 valsi da'i cu temci `10 ms`
    ##   .i le jimte cu du `8.33 ms` to `#1489` toi
    ##   .i le se jdima cu du lo nu ro gunka be pa nu cuxna cu zenba ji'i `8 %`
  GROWTH_SIDE = 1.5
    ## le ni le se ciska cu banro ca lo nu le mlana cu kalri to `sided` toi
    ##   .i pa papri poi ganra `1200 px` cu cirko `400 px` ze'a lo nu le mlana cu kalri
    ##   .i pa fonxa cu ka'e cirko le xadba
    ##   .i ca la'e di'u `viewFilled` cu pixra ro drata pagbu poi se viska
  DEPTH_LINE = 8.0
    ## le ni pa stuzi ne'i pa linji be lo selci'a cu cnita le gapru be ri to `px` .e `farLine` toi
    ##   .i le tanxe be pa lerfu cu gapru le linji ta'i `2 px`
    ##   .i se ki'u bo da'i le linji cu zvati le pagbu poi gapru
    ##   .i ro linji cu clani su'o `29 px`
  STEPS_LATER = 2
    ## le klani be lo kunti stuzi poi lidne ro jufra poi na pamoi ne'i le ju'agri to `#2311` toi
  STEPS_WRAPPED = 4
    ## le klani be lo kunti stuzi poi le krasi be pa jufra cu se jersi ke'a ro drata linji be ri
  LEAD_TURNED = float(DOTS) * PITCH_DOT + 1.0
    ## le ni pa linji poi carna fi le pritu cu clani pu le pagbu be vo'a ta'i `px` to `Turn` toi
    ##   .i ri basti le sferi be le mintu ni clani
  PITCH_RAIL = 7
    ## le ni re linji poi jibni le zunle be pa se sitna cu simxu lo ka darno ta'i `px` to `Rail` toi
    ##   .i pa linji cu ganra `3 px`
  GAP_QUOTE = 6  ## le ni jbini be le linji poi jibni .e le selci'a be le se sitna ta'i `px`
  STEP_MOST: array[Script, int] = [10, 15]
    ## le traji ni pa kunti stuzi pe le krasi be pa linji cu ganra to `px` .e `stepped` toi
    ##   .i le kunti stuzi pe lo latmo lerfu cu ganra `6 px` po'o
    ##   .i da'i re ri cu lidne pa jufra gi'e na se zgana le prenu
    ##   .i le kunti stuzi pe la zbalermorna cu ganra `14.5 px`
    ##   .i se ki'u bo vo stuzi cu simsa vo kunti stuzi ne'i ri ji'a to `#2342` toi
  STEP_LEAST: array[Script, int] = [4, 8]
    ## le traji cmalu ni le mintu cu ganra ne'i le se ciska be pa fonxa poi se katna
  SHARE_STEP: array[Script, float] = [0.02, 0.043]
    ## le pagbu be le ni pa linji cu ganra be'o poi pa kunti stuzi cu cpacu ke'a
    ##   .i pa linji cu lidne su'e xa kunti stuzi
    ##   .i se ki'u bo ro ri cu cpacu `12 %` ne'i pa fonxa
    ##   .i le selci'a pe `Wikipedia` cu zenba le ni clani kei `8 %` ne'i pa fonxa
    ##   .i da'i va'o lo nu le vi namcu cu du `0.03` kei ri cu zenba le ni clani kei `13 %`
  MS_LOOKED = 3.0
    ## le temci be lo nu ro pagbu cu cpacu le cnino se jarco ca pa nu danre to `relooked` toi
    ##   .i le terzu'e cu du lo nu le papri cu spuda pa nu danre ze'a su'e `4 ms` to `#1489` toi
    ##   .i le papri pu'o snada ri
    ##   .i `1 ms` cu se ralte ki'u ro drata gunka pe le nu danre
  MS_LOOKED_FRAME = 3.0
    ## le mintu temci ca ro nu gunka poi bavla'i pa pixra to `loadLater` toi
    ##   .i ro drata gunka pe le papri cu temci ji'i `1–2 ms` ne'i `headless Chromium` de'i
    ##       `2027-01-02`
    ##   .i le se jdima cu du lo nu su'e ci drata pixra cu jarco re tarmi
  SCREENS_KEPT* = 2 * SCREENS_LOADED
    ## le klani be lo se viska poi le papri na vimcu ro pagbu pe ke'a ne'i le gapru .e le cnita
    ##   .i ri zmadu `SCREENS_LOADED`
    ##   .i se ki'u bo pa nu muvdu fi le gapru .e le cnita cu pixra pa pagbu pa roi po'o
  WORDS_CHUNK* = 500
    ## le traji klani be lo valsi pe pa girzu be lo pagbu poi le papri cu jitro ke'a to `#1489` toi
    ##   .i pa darno girzu po'o cu fendi le nu ganra .e le nu pixra be le se vasru be vo'a
    ##   .i ki'u bo le skami cu jitro ro dacti poi fendi ri ca ro pixra
    ##   .i pa nu tcidu cu fendi pa pagbu lo pagbu gi'e na galfi le klani be lo valsi
    ##   .i ki'u bo pa nu tcidu cu fendi no girzu to `chunkSplit` toi
    ##   .i le selfi'i pe `Alice` cu vasru 33106 valsi
    ##   .i se ki'u bo le skami cu jitro ji'i 70 girzu po'o
    ##   .i ca lo nu ro pagbu be le selfi'i cu fendi ri kei le jitro cu temci `8.1 ms` ca pa pixra
    ##   .i ca lo nu ro girzu cu fendi ri kei pa nu muvdu le papri cu temci no pixra poi zmadu
    ##       `8.33 ms`
    ##   .i la'e di'u cu se merli ne'i `headless Chromium` de'i `2026-12-18`
  SLICE_READ = 50
    ## lo temci poi le gunka cu tcidu ke'a pu lo nu ri curmi lo notci pe le papri to `ms` toi
    ##   .i le gunka cu ka'e cfari lo cnino nu tcidu ca lo nu le papri cu cpedu
    ##   .i lo prenu na zgana pa nu denpa poi mleca `100 ms`
    ##       to se morji fi `Nielsen 1993` gi'e na se cipra toi
    ##   .i ti cu xadba la'e di'u
    ##   .i se ki'u bo le papri cu cpacu le drata xadba
  PAUSE_PART = SLICE_READ
    ## lo traji cmalu temci poi le gunka cu denpa ke'a pu lo nu benji pa cnino pagbu be lo se spuda
    ##   .i le temci cu cfari ca lo nu le papri cu pixra le romoi pagbu to `ms` .e `#1430` toi
    ##   .i se ki'u bo pa nu benji cu lidne pa nu tcidu poi clani ji'a
  RATIO_READ_PART = 9.0
    ## lo frinu be le temci be lo nu tcidu bei le temci be lo nu zbasu pa pagbu to `#1430` toi
    ##   .i pa pagbu cu vasru lo ju'agri poi le papri na pu te benji ke'a po'o
    ##       to `posted` toi
    ##   .i se ki'u bo le temci be lo nu zbasu pa pagbu cu zenba ta'i le klani be lo cnino
    ##       ju'agri po'o
    ##   .i ti cu curmi lo nu ro nu zbasu cu cpacu su'e `10 %` le temci be le gunka
  LENGTH_PART_MOST* = 8000
    ## le traji klani be ro ju'agri pe pa pagbu be lo se spuda ta'i `UTF-16` to `#1457D4 a` toi
    ##   .i pa pagbu cu ka'e zmadu ri ta'i pa ju'agri po'o
    ##   .i ki'u bo pa se spuda poi le gunka cu tcidu ro ju'agri pe ke'a ta'i le vreji cu rinka
    ##       no nu le papri cu denpa
    ##   .i le midju temci be lo nu pixra pa pagbu pe `Alice` cu du `35 ms`
    ##       to se merli ne'i `headless Chromium` de'i `2026-12-18` toi
  PARAGRAPHS_SPARE = 64
    ## le klani be lo ju'agri poi le gunka ca'o ralte ke'a ba lo nu ri cliva le selci'a
    ##     to `heldPruned` toi
    ##   .i pa nu xruti le pu selci'a cu tcidu no ju'agri za'u re'u va'o lo nu so'u ju'agri cu cenba
    ##   .i na se merli
    ##   .i le se jdima be pa barda namcu cu du lo vanbi be le gunka po'o
  LENGTH_WHOLE_MOST* = 1100
    ## le traji klani be lo bivjetka be pa ju'agri poi le gunka cu tcidu ke'a ta'i lo mulno
    ##     to `#1489` toi
    ##   .i ro ju'agri poi zmadu cu se tcidu ta'i ro jufra be ri to `sentencesJoined` toi
    ##   .i ku'i pa ju'agri poi zmadu cu ralte no tricu
    ##   .i se ki'u bo pa nu ciska ri fi `NIF` cu za'u re'u tcidu ri
    ##   .i no ju'agri pe `Alice` cu zmadu to `browser/suite_editor.nim` toi
    ##   .i se ki'u bo lo temci be lo nu kalri le tricu be `Alice` cu na zenba
  HEIGHT_TREE = 890
    ## le ni clani poi le papri cu smadi fi pa tricu poi le gunka na pu punji ke'a to `px` toi
    ##   .i le namcu cu cnano le ni clani be le tricu be ro ju'agri pe `Alice`
    ##   .i la'e di'u cu se merli ne'i `headless Chromium` de'i `2026-12-27`
  TREES_MOST = 8
    ## le klani be lo ju'agri poi le papri cu ralte le selpu'i be le tricu be ke'a ba lo nu ri
    ##     cliva le se viska to `treesAsked` toi
    ##   .i 8 tricu poi cnano lo ka clani cu clani `8 * HEIGHT_TREE` po'u ji'i ze se viska
    ##   .i se ki'u bo pa nu xruti cu denpa no da
  LINES_GROUP = 8
    ## le klani be lo linji be fi `NIF` pe pa girzu to `linesPlaced` toi
    ##   .i le samtci cu jitro ro girzu ca ro pixra
    ##   .i pa girzu cu clani su'o `144 px` gi'e mleca le se viska
    ##   .i `Alice` cu vasru 811 ju'agri
    ##   .i se ki'u bo le samtci cu jitro 102 girzu
  LETTERS_HEADER = max(HEADER.splitLines.mapIt(it.len))
    ## le ni clani be le traji clani linji be le minde poi krasi le selci'a be fi `NIF`
    ##   .i le ni ganra be le minde cu jdice le ni ganra be pa lerfu to `linesNear` toi
  LETTERS_LINE_MOST = 16384
    ## le traji ni clani be pa linji be fi `NIF` poi na se fendi to `lineDrawn` toi
    ##   .i pa linji poi zmadu cu temci su'o `1 ms` le nu ganra
  SLICES_LINE = 128
    ## le klani be lo pagbu be pa linji poi zmadu `LETTERS_LINE_MOST` to `lineDrawn` toi
    ##   .i pa pagbu be le traji cmalu linji poi se fendi cu vasru lo 128 lerfu
  WIDTHS_KEPT = float(SCREENS_KEPT)
    ## le klani be lo ni ganra be le se viska be'o poi pa pagbu be pa linji cu stali lo nu se ganra
    ##     ne'i ke'a to `slicesNear` toi
  LENGTH_PIECES = LENGTH_PART_MOST div 2
    ## le klani be lo bivjetka be lo ju'agri poi le papri cu cpedu le ni barda .a le linji be ke'a
    ##     ca pa nu cpedu to `piecesAsked` toi
    ##   .i ri du le xadba be `LENGTH_PART_MOST`
    ##   .i ki'u bo le papri cu cpedu ca lo nu le prenu cu denpa
    ##   .i na se merli
  FIGURES_MOST = 16
    ## le traji klani be lo ju'agri poi le gunka cu ralte ro selpu'i be le tricu be ke'a
    ##     to `figurePlaced` toi
    ##   .i le namcu cu zmadu le klani be lo ju'agri poi le papri cu jarco ke'a ca pa nu pixra
  SENTENCES_SPARE = 4 * PARAGRAPHS_SPARE
    ## le klani be lo jufra poi le gunka ca'o ralte ke'a ba lo nu ri cliva le selci'a
    ##     to `sentencesPruned` toi
    ##   .i pa ju'agri cu vasru so'u jufra
    ##   .i na se merli
  SLICE_WAIT = int(1000.0 / RATE_LEAST)
    ## lo temci poi le gunka cu denpa ke'a pu lo nu catlu lo du'u ri ka'e benji pa pagbu to `ms` toi
    ##   .i ri cmalu ki'u lo nu ro ju'agri cu ca se tcidu
    ##   .i ri du le temci be pa pixra ki'u lo nu le papri cu pixra pa roi po'o ca pa pixra
  PAUSE* = 250
    ## lo temci poi le papri cu denpa pu lo nu tcidu to `ms` toi
    ##   .i le papri cu denpa va'o lo nu le papri cu ponse no gunka
    ##   .i ri zmadu le temci poi jbini re lerfu ca lo nu pa prenu cu ciska
    ##   .i na se merli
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
  Steps = array[Script, int]
    ## le ni pa kunti stuzi pe le krasi be pa linji cu ganra ta'i ro lertai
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

  SentenceHeld = ref object
    ## pa jufra .a pa girzu be lo jufra poi le gunka pu tcidu ke'a ta'i lo nu sepli
    text: string
    sentence: Sentence
    model: Model  ## ro stuzi cu cfari bu'u le krasi be le jufra
    before: SentenceHeld  ## le prula'i girzu poi `after` cu pilno ke'a .a `nil`
    is_second: bool  ## `before` cu krasi le ju'agri
    after: Option[StopNamed]  ## le se dunda be `stopAfter` ca lo nu `before` cu prula'i

  Paragraph = ref object
    ## pa ju'agri poi le gunka pu tcidu ke'a to `#1277D3` toi
    ##   .i ri me `ref` ki'u lo nu `JavaScript` da'i cu fukpi le tricu be ri ca ro nu punji ri
    model: Model
      ## le se tcidu pe le ju'agri
      ##   .i ro stuzi cu cfari bu'u le krasi be le ju'agri
      ##   .i `text` cu kunti
      ##   .i `nodes` .e `stops` po'o cu drani va'o lo nu `parts` na kunti to `toModelJoined` toi
    parts: seq[SentenceHeld]
      ## ro girzu be lo jufra be le ju'agri ta'i le porsi
      ##   .i le liste cu kunti va'o lo nu le gunka cu tcidu le ju'agri ta'i lo mulno
    shifts: seq[int]  ## le krasi be ro cmima be `parts` ne'i le ju'agri ta'i `UTF-16`
    sentences: seq[SentenceHeld]  ## ro jufra .e ro girzu poi le ju'agri cu pilno ke'a
    is_read: bool  ## `reading` cu vasru le tricu
    reading: ReadingMarked  ## le se tcidu poi le papri cu ciska ke'a fi `NIF`
    shift: int  ## le stuzi pe `UTF-8` poi ro valsi pe `reading` cu cfari bu'u ke'a
    nif: string
      ## le linji pe le ju'agri ne'i le selci'a be fi `NIF` ta'i le stuzi `shift`
      ##   .i va'o lo nu ke'a kunti kei le papri na pu ciska ke'a
    figure: tuple[name: string, part: draw.PartDrawn]
      ## le tricu va'o lo nu le ju'agri cu zvati `FIGURES_HELD` to `figurePlaced` toi
    shift_figure: int  ## le stuzi pe `UTF-8` poi le tricu cu cfari bu'u ke'a
    language_figure: Language  ## le bangu be le sampu jufra pe ro srera ne'i le tricu
    size: FigureSent  ## le cmene .e le ni barda be le tricu
    is_sized: bool  ## `size` cu drani

  FigureSent = object  ## le tricu be pa ju'agri poi le gunka cu benji ke'a to `#1489` toi
    name: cstring  ## le cmene be le javni be le genja be le tricu
    width: int
    height: int
    marks: cstring  ## ro selpu'i poi pencu `Piece.view` to `draw.marks` toi

  PieceAsked = object  ## pa ju'agri poi le papri cu cpedu le tricu be ke'a .a le linji pe ke'a
    k: int  ## le stuna'u be le ju'agri ne'i le selci'a
    is_drawn: bool  ## le papri cu cpedu ji'a le selpu'i gi'e na cpedu le ni barda po'o
    language: Language  ## le bangu poi le papri cu jarco ro srera ta'i ke'a
    view: Slice[int]  ## le ganra pagbu be le tricu be'o poi se cpedu

  Piece = object  ## le se spuda be pa `PieceAsked`
    k: int
    is_drawn: bool
    language: Language
    view: Slice[int]
    nif: cstring  ## le linji pe le ju'agri ne'i le selci'a be fi `NIF`
    figure: FigureSent

  Job = object  ## pa nu tcidu poi le gunka ca'o zukte ke'a to `#1430` toi
    id: int
    source: string
    paragraphs: seq[Slice[int]]  ## le stuzi be ro ju'agri ta'i `UTF-8`
    keys: seq[string]  ## le selci'a be ro ju'agri to `PARAGRAPHS_HELD` toi
    held: seq[bool]  ## le du'u ro ju'agri cu zvati `PARAGRAPHS_HELD` kei poi pu se jdice
    wanted: seq[bool]
      ## le du'u le papri cu cpedu le se tcidu be ro ju'agri to `#1489D10 b` toi
      ##   .i pa ju'agri poi na se cpedu cu na se tcidu gi'e na se benji
    units: seq[int]  ## le stuzi ta'i `UTF-16` pe ro lerfu to `unitsByByte` toi
    order: seq[int]  ## le porsi be lo nu tcidu ro ju'agri to `orderRead` toi
    at: int  ## le stuna'u pe le bavla'i ju'agri ne'i `order`
    reads: int  ## lo klani be lo ju'agri poi le nu tcidu cu cnino tcidu ke'a
    sentences_read: int  ## lo klani be lo jufra .e lo girzu poi le nu tcidu cu cnino tcidu ke'a
    sent: seq[bool]  ## le du'u le gunka pu benji ro ju'agri le papri to `posted` toi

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
    shift: float  ## le ni le sferi pe le fanmo cu muvdu fi le pritu ki'u lo nu le cmene cu clani
    right: float  ## le ni darno be le pritu be le pagbu le pritu be le valsi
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
    category: int  ## le klesi be le linji .a li -1
    is_first: bool  ## le valsi cu pamoi valsi le linji
    is_last: bool  ## le valsi cu romoi valsi le linji
    is_joined: bool  ## le linji cu vasru le bavla'i valsi ji'a

  Shown = ref object  ## ro dacti poi pixra pa `Token`
    nodes: seq[JsObject]  ## ro panzi be le dacti be le pagbu ta'i le porsi
    hosts: seq[JsObject]  ## le stuzi be le valsi .e ro stuzi pe `lines` ta'i le porsi
    parents: seq[JsObject]  ## le mamta be ro cmima be `hosts`
    breaks: seq[JsObject]  ## ro linji fanmo
    column: JsObject  ## le stuzi be le valsi .a `nil` va'o lo nu no valsi cu zvati
    drawing: JsObject  ## le stuzi be ro linji pe le valsi ne'i `column` .a `nil`
    pieces: seq[JsObject]
      ## le pagbu be lo linji bu'u ro ni gapru be le valsi .a `nil` to `pieceReady` toi
      ##   .i pa pagbu cu zasti va'o lo nu pa tanxe cu cfari bu'u le valsi po'o to `#1489` toi
      ##   .i ki'u bo pa valsi cu cnita so'o linji
      ##   .i ku'i pa linji cu ponse pa tanxe po'o ne'i pa linji be lo selci'a

  Stretch = object  ## pa linji ne'i pa linji be lo selci'a to `built` toi
    bar: int
    unit: int
    line: int
    row: int
    left: float
    right: float
    shown: Shown  ## le valsi poi traji lo ka zunle
    left_column: float  ## le zunle be le valsi poi traji lo ka zunle
    right_column: float  ## le pritu be le dacti po'u `Shown.column`
    category: int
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
    rows: seq[RowToken]
    lines: seq[LineToken]
    is_broken: bool  ## `brk` cu sepli le pagbu le bavla'i pagbu
    is_ended: bool  ## `ph` cu zvati le fanmo be le selci'a
    shown: Shown

  Unit = object  ## pa pagbu be le selci'a poi pa linji be le se ciska cu krasi bu'u ke'a
    first: int  ## le stuna'u pe le pamoi valsi
    last: int  ## le stuna'u pe le romoi valsi .a li -1 va'o lo nu no valsi cu zvati
    s: int  ## le stuzi pe le pamoi lerfu
    e: int  ## le stuzi poi lidne le romoi lerfu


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
    ##   .i ro ju'agri cu ponse ro liste be vo'a to `View` toi
    ##   .i se ki'u bo pa nu cenba pa ju'agri cu zbasu no liste be pa drata ju'agri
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

  Tally = object  ## lo se kancu pe pa ju'agri poi le papri cu sumji to `tally` toi
    openers: int  ## lo klani be lo valsi pe `I` .a `NIhO`
    refused: int  ## lo klani be lo valsi poi to'e curmi
    problems: seq[int]  ## ro valsi poi srera to `problems` toi

  TreeShown = ref object  ## le tricu be pa ju'agri ne'i le tricu be le selci'a to `#1489` toi
    host: JsObject  ## le dacti poi se muvdu ta'i le ganra
    svg: JsObject
    name: cstring  ## le cmene be le javni be le genja be le tricu
    at: int  ## `View.at` ca lo nu le tricu cu cpacu le cmene be vo'a to `treeLabeled` toi
    width: int
    held: Slice[int]  ## le ganra pagbu poi `svg` cu vasru ro selpu'i be ke'a to `viewWanted` toi
    moves: int  ## `View.moves` ca lo nu ro selpu'i cu klama .a li 0
    is_sized: bool  ## le tricu cu ponse le ni barda be vo'a

  LineShown = ref object  ## le linji be fi `NIF` pe pa ju'agri to `#1489` toi
    host: JsObject
    slices: seq[JsObject]
      ## ro pagbu be pa clani linji to `SLICES_LINE` toi
      ##   .i le liste cu kunti va'o lo nu le linji na clani
    starts: seq[int]  ## le stuzi be le pamoi lerfu be ro cmima be `slices` ne'i le linji
    near: Slice[int]  ## ro cmima be `slices` poi jibni le se viska to `slicesNear` toi
    nif: cstring  ## le selci'a poi le dacti cu vasru ke'a

  Steady = tuple[least, most: float; is_lone: bool]
    ## lo ni ganra poi le se ciska ka'e ponse ke'a gi'e cenba no linji be pa pagbu
    ##     to `isSteady` toi
    ##   .i `is_lone` cu cusku lo du'u pa linji cu vasru ro valsi

  Quote = object  ## pa se sitna poi vasru su'o re jufra to `quotes` .e `#2311D1` toi
    first: int  ## le stuna'u pe zo lu
    last: int  ## le stuna'u pe zo li'u

  Turn = enum  ## le nu pa linji poi jibni le zunle be pa se sitna cu carna ne'i pa pagbu
    Straight  ## ri na carna gi'e clani le mulno pagbu
    Down  ## ri cfari zo lu gi'e carna le dizlo bu'u ri
    Resumed  ## ri cfari pu zo lu gi'e cfari ci sferi bu'u ri
    Right  ## ri carna le pritu bu'u le pagbu poi vasru le romoi valsi be ri

  Rail = object
    ## pa linji poi jibni le zunle be pa se sitna ne'i pa pagbu to `#2311D1` toi
    ##   .i ri du le linji be lo selci'a be'o poi vasru le mulno se sitna
    bar: int
    category: int
    steps: int  ## le klani be lo kunti stuzi poi lidne ri to `stepped` toi
    px: int  ## le ni ro linji poi lidne ri cu ganra ta'i `px`
    turn: Turn

  Inset = object  ## le stuzi be pa pagbu ne'i le ju'agri be vo'a to `indented` toi
    steps: int  ## le klani be lo kunti stuzi poi lidne le pamoi linji be ri
    px: int  ## le ni ro linji poi jibni le zunle be ri cu ganra ta'i `px`
    rails: seq[Rail]  ## le linji poi jibni le zunle be ri fu le bartu
    heights: seq[int]
      ## le ni gapru be ro linji poi le pagbu cu pixra ke'a ta'i lo porsi
      ##   .i le liste cu kunti va'o lo nu no se sitna cu pagbu le jufra poi vasru le pagbu
      ##   .i ca la'e di'u ro linji cu stali le ni gapru be vo'a

  View = ref object
    ## le pixra pe pa ju'agri to `#1489D10 b` toi
    ##   .i ro stuzi .e ro stuna'u cu cfari bu'u le krasi be le ju'agri
    ##   .i se ki'u bo pa nu cenba pa ju'agri cu muvdu no da pe pa drata ju'agri
    ##   .i ku'i `s` pe ro bavla'i ju'agri cu zenba ja jdika
    at: int  ## le stuna'u pe le ju'agri ne'i `Flow.views` .a li -1 va'o lo nu ri se basti
    s: int  ## le stuzi pe le krasi be le ju'agri ne'i le ca selci'a
    is_last: bool  ## no ju'agri cu bavla'i
    is_touched: bool  ## le selci'a be le ju'agri cu cenba ba le romoi nu pixra
    moves: int
      ## le namcu poi cnino ca ro nu cenba le selci'a be le ju'agri .a le stuzi be ri
      ##     to `MOVES` .e `II.6` toi
    tree: TreeShown  ## `nil` ze'a lo nu le papri na jarco le tricu be le ju'agri
    line: LineShown  ## `nil` ze'a lo nu le papri na jarco le linji be fi `NIF`
    nif: cstring  ## le linji be fi `NIF` poi le gunka cu romoi benji ke'a
    moves_nif: int  ## `moves` ca lo nu `nif` cu klama .a li 0
    model: Model
      ## le se tcidu pe le ju'agri
      ##   .i `text` cu vasru ji'a ro kunti lerfu poi lidne le bavla'i ju'agri
      ##   .i no fancu cu galfi ri ki'u lo nu le gunka .e ro pixra cu ka'e ponse le mintu liste
    lookups: Lookups
    tally: Tally
    fills: seq[Fill]
    labels: seq[Label]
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
    key_named: Option[Key]  ## le cuxna pe le ju'agri poi le romoi nu cmene cu pilno ke'a
    bars_reached: seq[int]  ## ro linji poi le cuxna pe `key_named` cu vasru ke'a
    lut_label_by_bar: JsObject  ## le cmene be ro linji to `initPlaces` toi
    texts: Texts  ## le selci'a be ro linji pe ro tricu poi se ciska to `labeled` toi
    names: int  ## `NAMES` ca lo nu `texts` cu cfari
    is_rooted: seq[bool]
      ## ro linji poi no linji cu vasru ke'a zi'e poi le tricu be ke'a cu se ciska
    units: seq[Unit]
    insets: seq[Inset]  ## le stuzi be ro pagbu ne'i le ju'agri to `unitsInset` toi
    is_quoting: bool  ## pa clani se sitna cu zvati le ju'agri to `quotes` toi
    is_quote_apart: bool  ## le pixra be le ju'agri pu mapti `IS_QUOTE_APART` po'u ti
    elements: seq[JsObject]  ## le dacti pe ro pagbu ca lo nu ri se pixra .a ri na se pixra
    heights: seq[float]  ## le ni clani be ro pagbu ca lo nu ri na se pixra
    is_loaded: seq[bool]
    is_built: seq[bool]
    steady: seq[Steady]
    lut_unit_by_bar: seq[int]  ## le pagbu poi le cmene be ro linji cu zvati ke'a .a li -1
    lut_line_by_bar: seq[int]  ## le linji poi le cmene be ro linji cu zvati ke'a .a li -1
    unnamed: seq[UnitNamed]
      ## ro pagbu poi stali gi'e denpa le cnino selci'a be lo linji be vo'a to `treesCounted` toi
    bars_placed: seq[int]  ## ro linji poi le cmene be ke'a cu ponse pa pagbu .e pa linji
    lut_slot_by_bar: seq[int]
      ## le stuna'u be ro linji ne'i le liste poi `namedUnits` cu zbasu ke'a .a li -1
      ##   .i ro cmima cu du li -1 ca lo nu `namedUnits` na gunka
    lut_unit_by_rail: seq[int]
      ## le stuna'u be le pagbu poi pa linji cu ponse le cmene be vo'a ne'i ke'a
      ##     to `unitsRailed` toi
    rows_open: seq[seq[bool]]
      ## ro ni gapru poi kalri ne'i ro pagbu poi se pixra to `rowsWanted` toi

  Key = object  ## pa valsi .a pa linji poi le prenu cu cuxna ke'a
    view: View  ## le ju'agri poi vasru le se cuxna
    is_word: bool
    index: int  ## le stuna'u ne'i le ju'agri

  Slot = tuple[view: View, u: int]  ## pa pagbu .e le ju'agri be ri

  UnitNamed = tuple[u: int, bars: seq[int], was: View, bars_was: seq[int]]
    ## pa pagbu poi stali ku'o .e ro linji be ri be'o .e le pu ju'agri poi cmene ro linji
    ##     to `unnamedTaken` toi

  Flow = ref object  ## le pixra pe ro ju'agri be le selci'a to `#1489D10 b` toi
    box: JsObject
    views: seq[View]  ## ro ju'agri ta'i le porsi be le selci'a
    is_moved: bool  ## le selci'a cu cenba gi'e na se tcidu
    waiting: int  ## lo klani be lo ju'agri poi le gunka na pu benji ke'a to `#1430` toi
    raf_width: int  ## le nu pixra poi `observed` cu denpa ke'a ba lo nu le ni ganra cu cenba
    hovered: Option[Key]
    clicked: Option[Key]
    word_pressed: int
      ## le valsi poi le linji pe `clicked` pu se pencu bu'u ke'a to `wordClicked` toi
    is_named_late: bool  ## no linji poi `clicked` cu vasru ke'a pu se cmene to `namedLate` toi
    edits_clicked: int  ## `EDITS` ca lo nu le prenu cu cuxna `clicked` to `keyKept` toi
    width: int
    left: float  ## le zunle be `box` ca le romoi nu merli to `refitted` toi
    steps: Steps  ## le ni pa kunti stuzi pe le krasi be pa linji cu ganra to `stepped` toi
    observer: JsObject
    is_looked: bool  ## su'o pagbu cu denpa le cnino se jarco to `lookedAnew` toi
    is_turning: bool  ## su'o ju'agri cu denpa le cnino tarmi be lo se sitna to `quoted` toi
    is_whole: bool  ## ro pagbu cu stali lo nu se pixra to `loadedAll` toi
    chunks: seq[JsObject]  ## ro girzu be lo pagbu ta'i le porsi to `WORDS_CHUNK` toi
    is_chunk_near: seq[bool]  ## ro girzu poi zvati le se viska pe `SCREENS_KEPT`
    watcher: JsObject  ## le `IntersectionObserver` poi jitro ro girzu to `unitsLoaded` toi
    chunks_flipped: seq[JsObject]  ## ro girzu poi binxo lo ka jibni .a lo ka darno pu le pixra
    key_marked: Option[Key]  ## le romoi se carmi to `marked` toi
    nodes_marked: seq[JsObject]
      ## ro dacti poi le ca cuxna cu galfi le klesi be ke'a to `markedIn` toi
    resting: seq[JsObject]
      ## ro dacti be lo pagbu poi surla gi'e mipri le se vasru be vo'a to `restsFreed` toi
    raf_load: int  ## le nu pixra poi `unitsLoaded` cu denpa ke'a .a li 0
    timer_load: int  ## le nu gunka poi `unitsLoaded` cu denpa ke'a .a li 0
    place_drawn: Option[(float, float, float)]
      ## `placeSeen` ca le romoi nu no pagbu poi jibni le se viska cu denpa lo nu pixra
      ##   .i pa nu pa girzu cu binxo lo ka jibni cu vimcu ri
      ##   .i ki'u bo le samtci cu benji la'e di'u ba lo nu le papri cu cipra le cnino stuzi
    revision: int
      ## le namcu poi zenba ca ro nu cenba le se tcidu .a le pagbu .a le ni ganra to `II.6` toi
    ahead: Option[tuple[view: View, u: int, element: JsObject, revision: int]]
      ## le dacti poi `unitsLoaded` cu zbasu ke'a gi'e na jarco ri
      ##     .e le namcu `revision` pe le nu zbasu

  Splice = object  ## lo ju'agri poi lo cnino ju'agri cu basti ke'a to `spliced` toi
    a: int  ## le stuna'u be le pamoi be lo pu ju'agri
    b: int  ## le stuna'u poi bavla'i le romoi be lo pu ju'agri
    views: seq[View]  ## ro cnino ju'agri

  UnitShown = object
    ## pa pagbu poi pa cnino pagbu cu ka'e jgari le pixra be ke'a to `spliced` toi
    view: View
    u: int
    s: int  ## le stuzi pe le krasi be ri ne'i le ca selci'a
    e: int  ## le stuzi poi lidne le krasi be le bavla'i pagbu ne'i le ca selci'a
    is_drawn: bool  ## le dacti cu pixra gi'e na kunti
    is_kept: bool  ## pa cnino pagbu cu jgari le dacti
    height: float
    fills: seq[Fill]
    labels: seq[Label]

  Measures = ref object
    ## lo stuzi poi `measured` cu tcidu ke'a pu lo nu `filled` cu ciska lo tanxe
    stretches: seq[Stretch]
    held: seq[(Shown, int)]  ## ro valsi .e ro ni gapru poi pu ponse pa pagbu be pa linji
    wides: seq[(JsObject, bool)]
      ## ro pagbu poi se merli ku'o .e lo du'u pa valsi be ri cu cliva le pritu to `wideSet` toi
    turns: seq[(JsObject, float, float, int)]
      ## ro pagbu poi pa linji cu carna ne'i ke'a ku'o .e le gapru .e le zunle .e le ni pa kunti
      ##     stuzi cu ganra to `railsPlaced` toi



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
proc promised(): JsObject {.importjs: "(function() { var p = {}; " &
    "p.text = new Promise(function(given) { p.given = given; }); return p; })()".}
  ## pa nupre be pa selci'a be'o poi `given` cu dunda ke'a
proc clipboardWritten(text: JsObject, told: proc(is_written: bool)) {.importjs:
    "(function(t, f) { " &
    "var clip = navigator.clipboard, kind = 'text/plain', asked; " &
    "var made = function(s) { return new Blob([s], { type: kind }); }; " &
    "var plain = function() { return t.then(function(s) { return clip.writeText(s); }); }; " &
    "try { asked = clip.write([new ClipboardItem({ [kind]: t.then(made) })]).catch(plain); " &
    "} catch (e) { asked = plain(); } " &
    "asked.then(function() { f(true); }, function() { f(false); }); })(#, #)".}
  ## fukpi le se nupre `text` fi le vreji pe le samtci gi'e cusku lo du'u la'e di'u cu snada
  ##   .i ti fasnu ca lo nu danre pa batke
  ##   .i ku'i le selci'a cu ka'e klama ba ri
  ##   .i ki'u bo so'o samtci cu to'e curmi ro nu fukpi poi na fasnu ca lo nu danre
  ##       to `navigator.clipboard` toi
  ##   .i pa samtci poi na djuno lo nupre cu cpacu le selci'a ta'i `writeText` ca lo nu ri klama
proc scrolledIntoView(node: JsObject) {.importjs: "#.scrollIntoView({ block: 'nearest' })".}
  ## muvdu le dacti fi le se viska
proc scrolledToTop(node: JsObject) {.importjs: "#.scrollIntoView({ block: 'start' })".}
  ## muvdu le dacti fi le gapru be le se viska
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
proc isResting(node: JsObject): bool {.importjs: "(#.is_resting === true)".}
  ## jdice lo du'u le skami na ganra le se vasru be le dacti be pa pagbu to `rested` toi
proc restingSet(node: JsObject, is_resting: bool) {.importjs: "(#.is_resting = #)".}
  ## ralte lo du'u le skami na ganra le se vasru be le dacti
proc isReadied(node: JsObject): bool {.importjs: "(#.is_readied === true)".}
  ## jdice lo du'u le dacti pu se merli gi'e pu se cmene gi'e surla to `readied` toi
proc readiedSet(node: JsObject, is_readied: bool) {.importjs: "(#.is_readied = #)".}
  ## ralte lo du'u le dacti pu se merli gi'e pu se cmene gi'e surla
proc lookOf(node: JsObject): int {.importjs: "(#.look | 0)".}
  ## ro se jarco poi le dacti be pa pagbu cu mipri ke'a ta'i `HIDDEN`
proc lookSet(node: JsObject, look: int) {.importjs: "(#.look = #)".}
  ## ralte ro se jarco poi le dacti be pa pagbu cu mipri ke'a
proc wideSet(node: JsObject, is_wide: bool) {.importjs: "(function(n, w) { " &
  "if (!!n.is_wide !== w) { n.is_wide = w; n.classList.toggle('wide', w); } })(#, #)".}
  ## punji le klesi po'u `wide` pa pagbu poi vasru pa valsi poi ganra zmadu le se ciska
  ##   .i `.wide` pe le papri cu curmi lo nu pa valsi cu cliva le pagbu be vo'a
proc typedSet(node: JsObject, count: int) {.importjs: "(function(n, c) { " &
  "if ((n.typed | 0) !== c) { n.typed = c; n.style.setProperty('--typed', c); } })(#, #)".}
  ## ralte le klani be lo kunti stuzi poi le prenu cu ciska ke'a le krasi be pa linji
  ##   .i `CSS` cu vimcu le ni ri ganra le canlu poi le papri cu pixra ke'a to `indented` toi
proc lineTyped(host: JsObject): JsObject {.importjs: "(function(h) { var c = h.closest('.col'); " &
  "if (!c || c.querySelector('[data-s]') !== h) return null; var b = c.previousSibling; " &
  "if (!b) return c.parentNode; " &
  "return b.nodeName === 'BR' && !c.classList.contains('cell') ? c : null; })(#)".}
  ## le dacti poi `typedSet` cu galfi ke'a va'o lo nu `host` cu cfari pa linji .a `null`
proc emptied(node: JsObject) {.importjs: "#.replaceChildren()".}
  ## vimcu ro panzi be le dacti
proc changedTo(node: JsObject, text: cstring): bool {.discardable, importjs:
  "(function(n, t) { if (n.drawnAs === t) return false; n.drawnAs = t; return true; })(#, #)".}
  ## morji lo du'u ro panzi be `node` cu se pixra ta'i `text` gi'e jdice lo du'u ri cnino
proc replaced(node, child: JsObject) {.importjs: "#.replaceChildren(#)".}
  ## basti ro panzi be le dacti `child`
proc copied(node, source: JsObject) {.importjs: "#.append(...#.cloneNode(true).childNodes)".}
  ## jmina pa fukpi be ro panzi be `source` be'o `node`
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
proc toPixels(length: float): cstring {.importjs: "(# + 'px')".}
  ## `length` ta'i `CSS`
proc labelSet(node: JsObject, label: Label) {.importjs: "(#.label_shown = #)".}
  ## ralte le cmene poi `node` ponse ke'a
proc isHeld(hosts, parents: seq[JsObject], texts: seq[cstring]): bool {.importjs:
    "(function(h, p, t) { return h.every(function(n, k) { " &
    "return n.parentNode === p[k] && n.textContent === t[k]; }); })(#, #, #)".}
  ## jdice lo du'u ro cmima be `hosts` cu zvati le mamta be vo'a gi'e vasru le selci'a be vo'a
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
proc languagesAsked(): seq[cstring] {.importjs:
  "Array.from(navigator.languages || [navigator.language || ''])".}
  ## ro bangu poi le samtci cu cpedu ke'a ta'i le porsi
proc isStill(): bool {.importjs:
  "!!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches)".}
  ## jdice lo du'u le prenu cu cpedu lo nu no da muvdu
proc isNarrow(): bool {.importjs:
  "!!(window.matchMedia && matchMedia('(max-width: 760px)').matches)".}
  ## jdice lo du'u le se viska cu cmalu lo ka ganra mu'a pa fonxa
  ##   .i li 760 cu mintu le namcu pe `pages/editor.html`
proc isThumbed(): bool {.importjs: "(window.parent !== window && !!window.matchMedia && " &
  "matchMedia('(hover: none) and (pointer: coarse)').matches)".}
  ## jdice lo du'u le papri cu zvati pa drata papri ne'i pa fonxa .a pa simsa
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
  "var l = r.getClientRects(), b = l[l.length - 1]; if (b && b.height) return b; " &
  "var e = n.nodeType === 3 ? n.parentElement : (n.childNodes[a] || n.childNodes[a - 1] || n); " &
  "return e.nodeType === 1 ? e.getBoundingClientRect() : r.getBoundingClientRect(); " &
  "})(#, #)".}
  ## le kurfa be pa stuzi pe le papri
  ##   .i pa stuzi poi le samtci cu katna le linji ke'a cu ponse re kurfa
  ##   .i ri cu krasi le bavla'i linji
  ##   .i pa kunti linji cu vasru no lerfu
  ##   .i se ki'u bo le kurfa be ri cu du le kurfa be le linji fanmo
proc boxes(node: JsObject): seq[JsObject] {.importjs: "Array.from(#.getClientRects())".}
  ## ro kurfa be pa dacti ta'i lo linji be lo selci'a
proc widthView(): float {.importjs: "(window.innerWidth)".}
  ## le ni ganra be le se viska
proc heightView(): float {.importjs: "(window.innerHeight)".}
  ## le ni clani be le se viska
proc topVisual(): float {.importjs: "(window.visualViewport ? visualViewport.offsetTop : 0)".}
  ## le gapru be le se viska poi le samtci cu cusku ke'a
proc cornerAt(event: JsObject): (float, float) {.importjs: "(function(e) { " &
  "var t = e.changedTouches[0]; return { Field0: t.screenX - t.clientX, " &
  "Field1: t.screenY - t.clientY }; })(#)".}
  ## le stuzi be le zunle .e le gapru be le papri ne'i le skami ca lo nu pa degji cu pencu ri
proc fingers(event: JsObject): int {.importjs: "(#.touches.length)".}
  ## le klani be lo degji poi ca'o pencu le skami
proc heightVisual(): float {.importjs: "(window.visualViewport ? " &
  "visualViewport.height : innerHeight)".}
  ## le ni clani be le se viska poi le samtci cu cusku ke'a
proc scaleVisual(): float {.importjs: "(window.visualViewport ? visualViewport.scale : 1)".}
  ## lo ni le prenu pu barda pixra le papri ta'i lo degji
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
proc found(text, part: cstring, start: int): int {.importjs: "#.indexOf(#, #)".}
  ## le stuzi be le pamoi `part` poi na lidne `start` .a li -1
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
proc startsParagraph(text: cstring): seq[int] {.importjs: "(function(t) { " &
  "var r = /\\n(?:[ \\t\\r]*\\n)+/y, o = [0], first = t.search(/[^ \\t\\r\\n]/); " &
  "var end = t.length, at = t.indexOf('\\n'); " &
  "while (end > 0 && ' \\t\\r\\n'.indexOf(t.charAt(end - 1)) >= 0) end -= 1; " &
  "while (at >= 0) { r.lastIndex = at; var m = r.exec(t), k = at + (m ? m[0].length : 1); " &
  "if (m && at > first && k < end) o.push(k); at = t.indexOf('\\n', k); } return o; })(#)".}
  ## le stuzi be le krasi be ro ju'agri
  ##   .i le pamoi ju'agri cu cfari bu'u li 0
  ##   .i ro drata ju'agri cu cfari bu'u le cfari be pa linji
  ##   .i ro kunti linji pe ba pa ju'agri cu pagbu ri
  ##   .i pa kunti linji cu sepli re ju'agri
  ##   .i ku'i pa kunti linji cu sepli no ju'agri va'o lo nu no lerfu poi na kunti cu zvati pu ke'a
  ##   .i ro kunti lerfu cu cmima lo mintu be ro kunti lerfu pe `toParagraphs`
  ##   .i se ki'u bo le papri .e le gunka cu fendi pa selci'a ta'i le mintu
  ##       to `browser/suite_layers.nim` toi
  ##   .i `RegExp` cu sisku ki'u lo nu pa nu tcidu ro lerfu ta'i `Nim` cu fukpi ro lerfu
  ##   .i ku'i `indexOf` cu sisku ro linji fanmo
  ##   .i ki'u bo la'e di'u cu temci `0.04 ms` ne'i le mulno cukta
  ##   .i pa nu `RegExp` cu sisku ro linji fanmo cu temci `0.24 ms`
  ##   .i ti se merli ne'i `Chromium` ca li 2026 pi'e 12 pi'e 26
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
proc cloned[T](item: T): T {.importjs: "Object.assign({}, #)".}
  ## fukpi ro cmima be `item` gi'e na fukpi lo liste poi ri vasru
proc splicedOver[T](items: seq[T], at, count: int, added: seq[T])
    {.importjs: "#.splice(#, #, ...#)".}
  ## basti le pagbu be `items` poi `at` .e `count` cu skicu ke'a ro cmima be `added`
proc joined(items: seq[cstring]): cstring {.importjs: "#.join('')".}
  ## jorne ro selci'a pe `items`
proc unitCaret(): JsObject {.importjs: "(function() { var s = getSelection(); " &
    "if (!s.rangeCount) return null; var n = s.focusNode; " &
    "var e = n.nodeType === 1 ? n : n.parentElement; return (e && e.closest('.unit')) || null; " &
    "})()".}
  ## le dacti be le pagbu poi le korbi cu zvati ke'a .a `null`
proc unitSet(element: JsObject, view: View, u: int) {.importjs:
    "(function(e, v, u) { e.view = v; e.u = u; })(#, #, #)".}
  ## ralte le ju'agri .e le stuna'u be pa pagbu ne'i le dacti be ri
  ##   .i pa nu ralte ta'i lo ckaji pe `JavaScript` cu ciska no da le papri
proc viewSet(node: JsObject, view: View) {.importjs: "(#.view = #)".}
  ## ralte le ju'agri poi `node` cu jarco pa pagbu be ke'a
proc viewOf(node: JsObject): View {.importjs: "(#.view || null)".}
  ## le ju'agri poi `unitSet` .a `viewSet` cu ralte ke'a .a `nil`
proc unitOf(element: JsObject): int {.importjs: "(#.u)".}
  ## le stuna'u be le pagbu ne'i le ju'agri be ri to `unitSet` toi
proc childrenOf(node: JsObject): seq[JsObject] {.importjs: "Array.from(#.children)".}
  ## ro dacti poi `node` cu mamta ke'a ta'i le porsi
proc placedBefore(node, other: JsObject) {.importjs: "#.before(#)".}
  ## punji `other` pu `node` ne'i le mintu dacti
proc followed(node, next: JsObject) {.importjs: "#.after(#)".}
  ## punji `next` ba `node` ne'i le mamta be `node`
proc plain(event: JsObject): cstring {.importjs:
  "(function(e) { " &
  "return (e.dataTransfer && e.dataTransfer.getData('text/plain')) || e.data || ''; })(#)".}
  ## dunda le selci'a pe pa nu punji


var  # le ralte be lo nu gunka be ro pixra to `#1489` toi
  WIDTH_LETTER = 6.5
    ## le ni ganra be pa lerfu be le glico valsi .a le selma'o to `letterMeasured` toi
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



type Copy {.pure.} = enum  ## le selci'a poi pa nu fukpi cu denpa ke'a to `copied` toi
  None, Gloss, Nif
type Layer {.pure.} = enum  ## pa klesi poi le prenu cu ka'e mipri ke'a ne'i le se ciska
  Bars, Glosses, Classes, Latin, Colours, Spelling
type Side = tuple[is_card, is_structure, is_behind: bool]  ## le tarmi be le mlana
type Line = tuple[offset: int, is_early: bool, top: float]
  ## pa linji poi le prenu cu catlu ke'a gi'e zvati `top` ne'i le se viska to `lineWatched` toi
  ##   .i le fanmo be pa valsi .e le krasi be le bavla'i valsi cu ka'e ponse pa stuzi pe le selci'a
  ##   .i va'o lo nu `is_early` cu jetnu kei `offset` cu cusku le krasi be le bavla'i valsi
var  # lo selra'e pe le papri pe lo nu ciska
  LANGUAGE_SHOWN = Language.Lojban
    ## le bangu pe ro cmene
  IS_MEANING = false
    ## jdice lo du'u ro sumti cu jarco le cmene be le stuzi be vo'a to `#1186` toi
    ##   .i ro drata linji cu jarco le klesi be vo'a
  IS_STRUCTURE = false  ## le papri cu jarco le tricu
  TAB_SHOWN = cstring("boxes")  ## le pagbu be le tricu poi se jarco
  EDITS = 0  ## lo klani be lo nu le selci'a cu cenba to `changed` .e `keyKept` toi
  STACK: seq[Key]  ## ro cuxna poi pu se cuxna ca lo nu `Alt+↑` cuxna lo barda pagbu
  IS_BEHIND = false
    ## le se ciska cu cnita le mlana gi'e na se katna bu'u ri to `#1920` toi
  IS_LOOKED_UP = false
    ## le ctuca cu jarco pa valsi poi na zvati le se ciska to `cardLookedUp` toi
  SIDE_SHOWN: Side  ## le ca tarmi be le mlana to `sided` toi
  CUT_SHOWN = 0  ## le ni le mlana ca katna le se ciska to `cutNow` toi
  IS_PLACE_PENDING = false
    ## `cutNow` .e `chosenKept` cu denpa lo nu le mlana cu se pixra to `placedLater` toi
  PLACE_FITTED: Place
    ## le kunti stuzi pe le gapru .e le kunti stuzi pe le dizlo poi `viewFitted` cu ciska ke'a
  BOTTOM_FITTED = 0.0  ## le dizlo be le se viska poi le jbobatke na gapru ke'a ca `viewFitted`
  TOP_CHOSEN = NaN
    ## le gapru be le valsi poi se cuxna ne'i le se viska to `chosenKept` toi
  FITTING: Fitting
    ## le se tcidu pe re ni ganra be le papri .e le ni pa drata papri pu muvdu le papri
    ##   .i `ricysoho/sidebar` cu jdice le stuzi be le jbobatke ta'i ri
  IS_DRAGGED = false  ## le degji poi pencu le papri pu muvdu
  IS_PINCHED = false
    ## le ca nu pencu cu pilno re degji gi'a pu pilno ri
    ##   .i ri fanmo ca lo nu pa cnino nu pencu cu cfari ta'i pa degji
  TEXT_SHIFT = 0.0  ## le ni le se ciska pu muvdu fi le zunle to `asided` .e `px` toi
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
  HIDDEN = (1 shl ord(Layer.Glosses)) or (1 shl ord(Layer.Classes)) or (1 shl ord(Layer.Spelling))
    ## ro `Layer` poi le prenu cu mipri ke'a to `bit` toi
    ##   .i ro pagbu cu morji le namcu poi le pixra be ri cu mapti ke'a to `looked` toi
  FONT_SHOWN = FONT_FIRST  ## le lertai be lo lerfu pe la zbalermorna to `fontSeen` toi
  IS_QUOTE_APART = true
    ## ro clani se sitna cu ponse lo linji ne'a le zunle be vo'a to `quoted` .e `#2311D1` toi
  NAMES = 0
    ## le namcu poi zenba ca ro nu le bangu .a le klesi be ro cmene cu cenba to `renamed` toi
    ##   .i ro ju'agri .e ro pagbu cu morji le namcu poi le cmene be ri cu mapti ke'a
  IS_ONLY_NEW = false  ## le glico valsi be ro valsi poi le prenu pu kalri le karda be ke'a cu mipri
  IS_GLOSS_LENT = false
    ## `onlyNew` cu jarco le glico valsi gi'e mipri ri ca lo nu sisti
    ##   .i ca la'e di'u le vreji cu cusku le du'u le glico valsi cu mipri
    ##   .i le prenu poi cenba le nu jarco ta'i vo'a cu sisti la'e di'u
  CHOICES_NOW = CHOICES_FIRST
    ## ro se cuxna ta'i lo valsi to `#1935` toi
    ##   .i ro namcu poi le papri cu tcidu ca lo nu pixra cu se krasi ti to `applied` toi
  KEYS_NOW: seq[Bound]  ## ro batke be le vreji ta'i le porsi be ri
  TEXT_SETTINGS: string  ## le vreji be ro se cuxna .e ro batke
  CHOICES_TEXT = CHOICES_FIRST
    ## ro se cuxna ne'i `TEXT_SETTINGS`
    ##   .i `CHOICES_NOW` cu ka'e zmadu ri ze'a lo nu le vreji cu denpa to `settingsWritten` toi
  TIMER_SETTINGS = 0  ## le temci poi le vreji cu denpa ke'a to `settingsWritten` toi .a li 0
  FAULTS: seq[Fault]  ## ro linji be le vreji poi srera gi'a vasru pa batke poi zukte no da
  TEXTS_BEFORE: seq[string]  ## ro vreji poi le pamoi vreji pu basti ke'a
  LINES_KEPT: array[Language, seq[tuple[label: cstring, texts: seq[string]]]]
    ## le cmene be ro linji be le liste .e ro selci'a poi le se sisku cu ka'e mapti ke'a
    ##   .i le stuzi be ro linji cu du `LUT_LINE_BY_ACTION` to `linesKept` toi
  OPENED = initHashSet[string]()  ## ro valsi poi le prenu pu kalri le karda be ke'a
  COPY_LAST: JsObject  ## le nupre be le selci'a be'o poi le romoi nu fukpi cu dunda fi le samtci
  COPY_AWAITED = Copy.None  ## le selci'a poi `COPY_LAST` cu denpa ke'a to `copied` toi
  MOVES = 0  ## le romoi namcu poi pa ju'agri cu ponse ke'a fi `View.moves` to `II.6` toi
  IS_PIECE_PENDING = false  ## le papri cu denpa pa se spuda be `piecesAsked`
  RAF_PIECES = 0  ## le nu pixra poi `piecesAsked` cu denpa ke'a .a li 0
  MOVES_PLACED: array[2, int]
    ## `MOVES` ca lo nu ro tricu .a ro linji be fi `NIF` cu romoi se porsi to `structurePlaced` toi
  TREES_DRAWN: seq[View]  ## ro ju'agri poi le tricu be ke'a cu vasru lo selpu'i
  GROUPS_NIF: seq[JsObject]
    ## ro girzu be lo linji be fi `NIF` ta'i le porsi to `LINES_GROUP` toi
  GROUPS_NEAR = 0 .. -1  ## ro cmima be `GROUPS_NIF` poi jibni le se viska to `linesNear` toi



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
  ##   .i `readParagraph` pe `tests/probes.nim` cu fukpi le porsi be ro nu gunka pe ti
  result = Paragraph(is_read: true)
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
  let first = reading.tree.stopFirst
  if first.isSome:
    # le gerna cu sisti bu'u le pamoi valsi pe pa pagbu .a le fanmo be le ju'agri
    #   .i `Stop` na cusku le krinu
    #   .i se ki'u bo `is_deep` cu tcidu lo nu le gerna cu denpa no da
    #   .i pa gensu'a poi vasru no valsi cu ka'e cfari ba le romoi valsi
    #   .i se ki'u bo le romoi valsi cu se sinxa va'o lo nu `is_deep` jetnu
    let
      (rule_stop, stop) = first.get
      is_deep = stop.wanted.len == 0 and stop.expected.len == 0
      at = if is_deep: min(stop.at, reading.units.high) else: stop.at
    var found = StopView(at: start(at), ending: units[text.len], is_open: at >= reading.units.len,
        is_deep: is_deep, opened: start(min(stop.opened, at)), rule: cstring(rule_stop))
    for rule in stop.wanted: found.wanted.add cstring(rule)
    for terminal in stop.expected: found.expected.add cstring($terminal)
    model.stops.add found
  result.toJs.reading = reading.toJs  # ti na fukpi le tricu to `STYLE.md §7` toi


proc merged(model: var Model, part: Model, shift: int) =
  ## jmina le se tcidu `part` le fanmo be le liste pe `model`
  ##   .i ro stuzi pe `part` cu cfari bu'u le stuzi `shift` ne'i `model`
  ##   .i ro stuna'u pe `part` cu cfari bu'u le fanmo be le liste pe `model`
  assert part.is_placed == model.is_placed
  let (words, bars) = (model.words.len, model.bars.len)
  for word in part.words:
    var moved = word
    (moved.s, moved.e) = (word.s + shift, word.e + shift)
    if word.sign_s >= 0: (moved.sign_s, moved.sign_e) = (word.sign_s + shift, word.sign_e + shift)
    model.words.add moved
  for bar in part.bars:
    var moved = bar
    (moved.first, moved.last) = (bar.first + words, bar.last + words)
    if bar.parent >= 0: moved.parent = bar.parent + bars
    model.bars.add moved
  for found in part.places:
    var moved = found
    moved.head = found.head + words
    # lo sumti cu na zvati va'o lo nu pa jufra cu skicu no da to `Presumed` pe `places.nim` toi
    if found.first >= 0: (moved.first, moved.last) = (found.first + words, found.last + words)
    (moved.unit_first, moved.unit_last) = (found.unit_first + words, found.unit_last + words)
    model.places.add moved
  for found in part.converted:
    var moved = found
    (moved.first, moved.head) = (found.first + words, found.head + words)
    model.converted.add moved
  for stop in part.stops:
    var moved = stop
    (moved.at, moved.ending, moved.opened) = (stop.at + shift, stop.ending + shift,
        stop.opened + shift)
    model.stops.add moved
  model.rows = max(model.rows, part.rows)
  model.nodes += part.nodes
  model.sentences += part.sentences


proc nifAt(part: Paragraph, text: string, at: int): string =
  ## le linji pe le ju'agri ne'i le selci'a be fi `NIF`
  ##   .i le ju'agri cu cfari bu'u `at` ta'i `UTF-8`
  ##   .i pa ju'agri poi na muvdu cu jgari le linji be vo'a
  ##   .i pa ju'agri poi se tcidu ta'i ro jufra be vo'a cu za'u re'u se tcidu ta'i lo mulno
  ##   .i ki'u bo ro jufra cu ralte no tricu to `LENGTH_WHOLE_MOST` toi
  if not part.is_read: (part.is_read, part.reading) = (true, text.readTextMarked)
  if part.nif.len == 0 or part.shift != at:
    let moved = at - part.shift
    for occurrence in part.reading.occurrences.mitems:
      (occurrence.start, occurrence.finish) = (occurrence.start + moved, occurrence.finish + moved)
    part.reading.size += moved
    part.shift = at
    part.nif = toNif(part.reading.tree, part.reading)
  part.nif


proc toModelJoined(paragraph: Paragraph): JsObject =
  ## le se tcidu be pa ju'agri poi se tcidu ta'i lo mulno .a ro jufra be ke'a
  ##   .i va'o le pamoi ti fukpi no da
  ##   .i va'o le remoi ti fukpi ro valsi .e ro linji pa roi
  if paragraph.parts.len == 0: return paragraph.toJs.model
  var model = Model(is_placed: true)
  for n in 0..<paragraph.parts.len:
    model.merged(paragraph.parts[n].model, paragraph.shifts[n])
  (model.nodes, model.stops) = (paragraph.model.nodes, paragraph.model.stops)
  model.toJs


proc sentencesJoined(text: string, spans: seq[Slice[int]], parts: seq[SentenceHeld]): Paragraph =
  ## pa ju'agri poi ro girzu be lo jufra be ke'a cu se tcidu ta'i lo nu sepli to `sentences.nim` toi
  ##   .i `spans` cu du le stuzi be ro girzu ta'i `UTF-8`
  ##   .i ri vasru lo du'u jarco le klani be lo jgena .e le stuzi poi le gerna cu sisti bu'u ke'a
  ##   .i ku'i ro valsi .e ro linji cu denpa `toModelJoined`
  ##   .i le se dunda cu du `nil` va'o lo nu le ju'agri cu sarcu lo nu tcidu ri ta'i lo mulno
  let groups = parts.mapIt(it.sentence)
  if not groups.isJoinable: return nil
  let units = text.unitsByByte
  result = Paragraph(parts: parts, shifts: spans.mapIt(units[it.a]))
  result.model = Model(is_placed: true, nodes: groups.nodesJoined)
  var r = -1  # le pamoi girzu poi le gerna cu to'e curmi ke'a
  for n in 0..<parts.len:
    result.model.nodes += parts[n].model.nodes
    if r < 0 and groups[n].isRefused: r = n
  if r < 0: return

  # le mulno ju'agri cu ponse pa stuzi po'o poi le gerna cu sisti bu'u ke'a
  #   .i le stuzi pe le pamoi srera cu cfari bu'u le krasi be le ju'agri
  let shift = result.shifts[r]
  var stop = parts[r].model.stops[0]
  template start(n, k: int): int =
    ## le stuzi be le genvla `k` pe le girzu `n`
    result.shifts[n] + parts[n].model.words[groups[n].words[k]].s
  (stop.at, stop.opened, stop.ending) = (stop.at + shift, stop.opened + shift, units[text.len])
  let at_next = if stop.is_open and r < parts.high: start(r + 1, 0) else: stop.at
  stop.is_open = stop.is_open and r == parts.high
  if stop.opened == stop.at: stop.opened = at_next
  stop.at = at_next
  if r > 0:
    # pa srera cu stali ca lo nu le prenu cu cenba lo drata jufra
    let is_first = r == 1
    if parts[r].before != parts[r - 1] or parts[r].is_second != is_first:
      (parts[r].before, parts[r].is_second) = (parts[r - 1], is_first)
      parts[r].after = groups[r - 1].stopAfter(groups[r], is_first)
    if parts[r].after.isNone: return nil
    let (rule, found) = parts[r].after.get
    stop.rule = cstring(rule)
    stop.wanted = found.wanted.mapIt(cstring(it))
    stop.expected = found.expected.mapIt(cstring($it))
    stop.opened = if found.opened < groups[r].terminals.len: start(r, found.opened) else: stop.at
  result.model.stops = @[stop]


func toParagraphsWhole(source: string): seq[Slice[int]] =
  ## ro ju'agri be `source` .a pa ju'agri poi du le selci'a va'o lo nu ri vasru no ju'agri
  let found = source.toParagraphs
  if found.len > 0: found else: @[0..source.high]


proc toModel*(text: cstring, is_placed = false): Model =
  ## tcidu ro ju'agri be le selci'a ta'i pa nu cnino tcidu gi'e gunma le tricu ta'i lo linji
  ##   .i va'o lo nu `is_placed` jetnu kei tcidu ji'a le stuzi poi ro sumti cu zvati ke'a
  ##   .i pa selci'a poi vasru no ju'agri cu se tcidu ta'i pa ju'agri
  let
    source = $text
    units = source.unitsByByte
  result = Model(text: text, is_placed: is_placed)
  for range in source.toParagraphsWhole:
    result.merged(toParagraph(source[range], is_placed).model, units[range.a])


var  # le ju'agri poi le gunka .a le papri pu tcidu ke'a
  PARAGRAPHS_HELD: Table[string, Paragraph]
    ## ro ju'agri poi pu se tcidu to `heldPruned` toi
    ##   .i pa nu tcidu poi cnino cu tcidu ro ju'agri poi na zvati po'o
  LENGTHS_HELD: HashSet[int]
    ## le klani be lo bivjetka be ro ckiku pe `PARAGRAPHS_HELD` to `#1457D1` toi
    ##   .i pa ju'agri poi le klani be ke'a na zvati cu na zvati `PARAGRAPHS_HELD`
  SENTENCES_HELD: Table[string, SentenceHeld]
    ## ro jufra .e ro girzu be lo jufra poi pu se tcidu ne'i pa clani ju'agri
    ##     to `sentencesPruned` toi
  SENTENCES_MOST = SENTENCES_SPARE
    ## le traji klani be lo cmima be `SENTENCES_HELD` pu lo nu `sentencesPruned` cu gunka
  PARAGRAPHS_READ = 0  ## lo klani be lo ju'agri poi le romoi nu tcidu cu cnino tcidu ke'a
  SENTENCES_READ = 0
    ## lo klani be lo jufra .e lo girzu poi le romoi nu tcidu cu cnino tcidu ke'a
  JOB_CURRENT: Job  ## le nu tcidu poi le gunka ca'o zukte ke'a
  IS_READING = false  ## le gunka ca'o tcidu `JOB_CURRENT`
  IS_PART_TAKEN = true  ## le papri pu pixra le romoi pagbu be lo se spuda
  TIME_PART_NEXT = 0.0  ## le temci poi le gunka ka'e benji le bavla'i pagbu ca ke'a to `now` toi
  COST_PART = 0.0  ## le temci poi le gunka cu pilno ke'a lo nu zbasu gi'e benji le romoi pagbu
  FIGURES_HELD: seq[Paragraph]
    ## ro ju'agri poi `figure` pe ke'a cu vasru le tricu ta'i le porsi be le romoi nu pilno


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


func stopNear(model: Model, s: int): int =
  ## le stuna'u pe le pamoi stuzi poi le ju'agri be ke'a cu fanmo ba `s` .a li -1
  ##   .i ro ju'agri cu ponse pa stuzi po'o .a no stuzi gi'e se porsi
  ##   .i se ki'u bo pa valsi pe `s` cu zvati le ju'agri be le stuzi va'o lo nu ri zvati pa ju'agri
  ##       poi ponse pa stuzi
  let k = model.stops.lowerBound(s + 1, (stop, at) => cmp(stop.ending, at))
  if k < model.stops.len: k else: -1


func isAfter(model: Model, near: int, unit: Unit): bool =
  ## jdice lo du'u le gerna cu sisti pu ro lerfu pe `unit`
  ##   .i `stopNear` cu dunda `near` ca lo nu tcidu le krasi be `unit`
  near >= 0 and model.stops[near].at < unit.s


func stopSeen(model: Model, unit: Unit): (int, int, bool) =
  ## le stuzi poi le gerna cu sisti bu'u ke'a .e le stuzi be le pagbu poi ca'o kalri ne'i `unit`
  ##   .i ro stuzi cu cfari bu'u le krasi be `unit`
  ##   .i ro stuzi poi na zvati `unit` cu mintu
  ##   .i se ki'u bo re pagbu poi mintu fi la'e di'u cu se pixra ta'i le mintu
  ##   .i ku'i pa pagbu poi zvati ba le stuzi cu ponse le klesi `after` to `isAfter` toi
  let
    near = model.stopNear(unit.s)
    size = unit.e - unit.s
  if near < 0 or model.isAfter(near, unit): return (size + 1, -1, false)
  template stop: untyped = model.stops[near]
  # pa kunti stuzi cu ka'e cfari bu'u le fanmo be `unit` to `linesBetween` toi
  let (at, opened) = (min(stop.at - unit.s, size + 1), stop.opened - unit.s)
  (at, if stop.is_open and opened in 0..<size: opened else: -1, stop.is_open and at in 0..<size)


func isStop(model: Model, near, s: int): bool =
  ## jdice lo du'u le gerna cu sisti bu'u le valsi pe `s` gi'e na sisti bu'u le fanmo be le ju'agri
  ##   .i `stopNear` cu dunda `near` ca lo nu tcidu `s`
  near >= 0 and not model.stops[near].is_open and model.stops[near].at == s



#[ ni'o ni'o ni'o le gunka ]#

proc posted(job: var Job, is_part: bool): JsObject =
  ## ro ju'agri pe `job` poi zvati `PARAGRAPHS_HELD` gi'e na pu se benji le papri
  ##     to `#1457D4 a` toi
  ##   .i pa ju'agri cu se benji pa roi po'o ca pa nu tcidu
  ##   .i ro stuzi .e ro stuna'u pe pa ju'agri cu cfari bu'u le krasi be le ju'agri
  ##   .i se ki'u bo le papri cu muvdu no da pe ri to `#1489D10 b` toi
  ##   .i ku'i `s` .e `e` cu stuzi le ju'agri ne'i le selci'a
  ##   .i pa ju'agri poi le papri na cpedu ke'a cu vasru no se tcidu to `Job.wanted` toi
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
  #   .i ro se tcidu cu se dunda gi'e na se fukpi
  #   .i ki'u bo `postMessage` cu fukpi ri
  var paragraphs: seq[JsObject]
  for k, range in job.paragraphs:
    if not is_chosen[k]: continue
    let paragraph = emptyObject()
    (paragraph.s, paragraph.e) = (job.units[range.a], job.units[range.b + 1])
    paragraph.model = if job.wanted[k]: PARAGRAPHS_HELD[job.keys[k]].toModelJoined else: jsNull
    paragraphs.add paragraph
    job.sent[k] = true
  answer.id = job.id
  answer.paragraphs = paragraphs
  answer.waiting = waiting
  answer.reads = job.reads
  answer.sentences_read = job.sentences_read
  answer.is_part = is_part
  answer


func lengthUnsent(job: Job): int =
  ## le klani be ro ju'agri pe `job` poi na pu se benji ta'i `UTF-16`
  for k, range in job.paragraphs:
    if not job.sent[k]: result += job.units[range.b + 1] - job.units[range.a]


proc ordered(job: var Job, view: Slice[int]) =
  ## porsi ro ju'agri pe `job` ta'i `orderRead` gi'e cfari le porsi
  ##   .i `view` cu stuzi ta'i `UTF-16`
  job.order = orderRead(job.paragraphs.mapIt(job.units[it.a] .. job.units[it.b + 1] - 1), view)
  job.at = 0


proc sentencesPruned() =
  ## vimcu ro jufra pe `SENTENCES_HELD` poi zvati no ju'agri pe `PARAGRAPHS_HELD`
  ##   .i ti vimcu no da va'o lo nu le klani be ri cu cmalu
  ##   .i ki'u bo ro nu cenba pa clani ju'agri cu jmina pa jufra .a pa girzu po'o
  if SENTENCES_HELD.len <= SENTENCES_MOST: return
  var present: Table[string, SentenceHeld]
  for paragraph in PARAGRAPHS_HELD.values:
    for held in paragraph.sentences: present[held.text] = held
  SENTENCES_HELD = present
  SENTENCES_MOST = 2 * present.len + SENTENCES_SPARE


proc heldPruned(job: Job) =
  ## vimcu ro ju'agri .e ro jufra poi le gunka cu ralte ke'a gi'e na zvati le selci'a pe `job`
  ##   .i ti vimcu no ju'agri va'o lo nu le klani be ri cu cmalu
  ##   .i se ki'u bo pa ju'agri poi se xruti cu na cnino se tcidu
  ##   .i ti ckiku ro ju'agri be le selci'a
  ##   .i se ki'u bo ti na fasnu ca ro nu tcidu
  if PARAGRAPHS_HELD.len > 2 * job.keys.len + PARAGRAPHS_SPARE:
    let present = job.keys.toHashSet
    var gone: seq[string]
    for key in PARAGRAPHS_HELD.keys:
      if key notin present: gone.add key
    for key in gone: PARAGRAPHS_HELD.del key
    heldMeasured()
  sentencesPruned()


proc sentenceRead(job: var Job, text: string): SentenceHeld =
  ## pa jufra .a pa girzu be lo jufra poi se tcidu ta'i lo nu sepli
  ##   .i ti tcidu ri pa roi gi'e ralte ri
  ##   .i no tricu cu se ralte
  result = SENTENCES_HELD.getOrDefault(text)
  if not result.isNil: return
  let part = toParagraph(text, true)
  result = SentenceHeld(text: text, sentence: part.reading.toSentence)
  result.toJs.model = part.toJs.model  # ti na fukpi le se tcidu
  SENTENCES_HELD[text] = result
  inc job.sentences_read


proc paragraphParted(job: var Job, text: string, ending: float): (bool, Paragraph) =
  ## tcidu pa ju'agri ta'i ro jufra be ri to `sentences.nim` toi
  ##   .i ti sisti ba lo nu tcidu pa jufra va'o lo nu `ending` cu fasnu
  ##   .i ro jufra poi pu se tcidu cu se ralte
  ##   .i se ki'u bo le bavla'i nu gunka cu ranji
  ##   .i le pamoi se dunda cu du le du'u ro jufra cu se tcidu
  ##   .i va'o lo nu ro jufra na ka'e se gunma kei le ju'agri cu se tcidu ta'i lo mulno
  ##   .i ji'a ca la'e di'u le ju'agri cu ralte ro jufra
  ##   .i se ki'u bo pa nu cenba cu tcidu pa jufra .e le mulno po'o
  ##   .i `readParted` pe `tests/probes.nim` cu fukpi le porsi be ro nu gunka pe ti
  let sentences = text.toSentences
  var held: seq[SentenceHeld]
  template heldAdded(span: Slice[int]) =
    ## jmina pa jufra .a pa girzu gi'e sisti va'o lo nu `ending` cu fasnu
    let count = job.sentences_read
    held.add job.sentenceRead(text[span])
    if job.sentences_read > count and now() >= ending: return (false, nil)

  # ro jufra cu se tcidu ta'i lo nu sepli gi'e dunda le girzu
  for span in sentences: heldAdded(span)
  let groups = held.mapIt(it.sentence).toGroups

  # ro girzu cu se tcidu ta'i lo nu sepli gi'e gunma le ju'agri
  #   .i pa girzu poi vasru pa jufra po'o cu pu se tcidu
  var
    paragraph = Paragraph(nil)
    spans: seq[Slice[int]]
  for group in groups:
    spans.add sentences[group.a].a .. sentences[group.b].b
    heldAdded(spans[^1])
  if groups.len > 0: paragraph = text.sentencesJoined(spans, held[sentences.len..^1])
  if paragraph.isNil: paragraph = toParagraph(text, true)
  paragraph.sentences = held
  (true, paragraph)


proc paragraphRead(job: var Job, k: int, ending: float): bool =
  ## tcidu le ju'agri `k` pe `job` gi'e ralte ri
  ##   .i pa clani ju'agri cu se tcidu ta'i ro jufra be ri to `LENGTH_WHOLE_MOST` toi
  ##   .i ti sisti ba lo nu tcidu pa jufra va'o lo nu `ending` cu fasnu
  ##   .i dunda le du'u le ju'agri cu mulno
  template text: untyped = job.keys[k]
    ## sinxa le selci'a ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
  var paragraph = Paragraph(nil)
  if text.len <= LENGTH_WHOLE_MOST: paragraph = toParagraph(text, true)
  else:
    var is_whole = false
    (is_whole, paragraph) = job.paragraphParted(text, ending)
    if not is_whole: return false
  PARAGRAPHS_HELD[text] = paragraph
  LENGTHS_HELD.incl text.len
  job.held[k] = true
  inc job.reads
  true


proc stepped() =
  ## tcidu lo ju'agri pe `JOB_CURRENT` ze'a `SLICE_READ` gi'e benji lo pagbu be lo se spuda
  ##   .i ba bo le gunka cu curmi lo notci pe le papri to `#1430` toi
  ##   .i ba lo nu tcidu ro ju'agri kei le gunka cu benji le se spuda poi mulno
  ##   .i pa pagbu cu se benji ba lo nu le papri cu pixra le romoi pagbu po'o to `PAUSE_PART` toi
  template job: untyped = JOB_CURRENT
    ## datcme `JOB_CURRENT`
    ##   .i pa `let` cu fukpi le selci'a pe ri
  template skipped() =
    ## lidne ro ju'agri pe `order` poi pu se benji gi'a pu se tcidu
    ##   .i pa ju'agri poi pu se benji cu na se ckiku to `Job.wanted` toi
    while job.at < job.order.len and (job.sent[job.order[job.at]] or job.isHeld(job.order[job.at])):
      inc job.at
  template partPosted() =
    ## benji pa pagbu va'o lo nu le papri pu pixra le romoi pagbu
    if IS_PART_TAKEN and now() >= TIME_PART_NEXT:
      IS_PART_TAKEN = false
      let mark = now()
      SELF.postMessage(job.posted(is_part = true))
      COST_PART = now() - mark
  let start = now()

  # tcidu ro ju'agri poi na se tcidu ta'i le porsi pe `order`
  #   .i le pamoi pagbu cu se benji ba lo nu tcidu le pamoi ju'agri
  #   .i ti sutra pluta ca ro nu tcidu pa ju'agri
  #   .i pa nu sisku pa ju'agri ne'i `PARAGRAPHS_HELD` cu pilno pa ckiku pe `keys` gi'e fukpi no da
  #   .i ro ju'agri cu se sisku pa roi po'o ca pa nu tcidu to `isHeld` toi
  #   .i pa nu tcidu pa ju'agri cu fukpi le selci'a be ri pa roi
  while true:
    skipped()
    if job.at >= job.order.len: break
    if not job.paragraphRead(job.order[job.at], start + SLICE_READ):
      discard later(Work.Reading, stepped, 0)
      return
    skipped()
    if job.at >= job.order.len: break
    partPosted()
    if now() - start >= SLICE_READ:
      discard later(Work.Reading, stepped, 0)
      return

  # benji ro ju'agri ta'i lo pagbu poi na zmadu `LENGTH_PART_MOST` to `#1457D4 a` toi
  #   .i ki'u bo pa se spuda poi le gunka cu tcidu ro ju'agri pe ke'a ta'i le vreji cu rinka no nu
  #       le papri cu denpa
  #   .i le gunka cu denpa ze'a `SLICE_WAIT` le nu le papri cu pixra le romoi pagbu
  if job.lengthUnsent > LENGTH_PART_MOST:
    partPosted()
    discard later(Work.Reading, stepped, SLICE_WAIT)
    return

  # benji ro ju'agri poi na pu se benji gi'e vimcu ro ju'agri poi na zvati le selci'a
  SELF.postMessage(job.posted(is_part = false))
  job.heldPruned
  PARAGRAPHS_READ = job.reads
  IS_READING = false


proc figurePlaced(paragraph: Paragraph, text: string, at: int, language: Language) =
  ## punji le tricu be le ju'agri poi cfari bu'u `at` ta'i `UTF-8` to `#1489` toi
  ##   .i ti gunka no da va'o lo nu le gunka ca'o ralte le tricu be le mintu stuzi
  ##   .i ki'u bo ro nu muvdu ta'i le ganra cu cpedu le selpu'i be pa cnino pagbu
  ##   .i le gunka cu ralte le tricu be `FIGURES_MOST` ju'agri po'o
  ##   .i ki'u bo le tricu be ro ju'agri pe `Alice` cu barda
  if paragraph in FIGURES_HELD and paragraph.shift_figure == at and
      paragraph.language_figure == language: return
  paragraph.figure = draw.figure(paragraph.nifAt(text, at), language)
  (paragraph.shift_figure, paragraph.language_figure) = (at, language)
  template part: untyped = paragraph.figure.part  # ti na fukpi ro selpu'i to `STYLE.md §7` toi
  paragraph.size = FigureSent(name: cstring(paragraph.figure.name), width: part.width,
      height: part.height, marks: "")
  paragraph.is_sized = true
  FIGURES_HELD.keepItIf(it != paragraph)
  FIGURES_HELD.add paragraph
  if FIGURES_HELD.len <= FIGURES_MOST: return
  reset(FIGURES_HELD[0].figure)
  FIGURES_HELD.delete 0


proc pieceMade(job: var Job, ask: PieceAsked, is_nif: bool): Piece =
  ## le tricu .a le linji be fi `NIF` pe pa ju'agri pe `job` to `#1489` toi
  ##   .i pa ju'agri poi le gunka na ralte ke'a cu za'u re'u se tcidu
  ##   .i va'o lo nu `ask.is_drawn` na jetnu kei le gunka cu benji le ni barda be le tricu po'o
  ##   .i le ni barda na se srana le stuzi be le ju'agri
  ##   .i se ki'u bo le ni barda cu se kanji pa roi po'o
  result = Piece(k: ask.k, is_drawn: ask.is_drawn, language: ask.language, view: ask.view, nif: "")
  if not job.isHeld(ask.k): discard job.paragraphRead(ask.k, Inf)
  let
    paragraph = PARAGRAPHS_HELD[job.keys[ask.k]]
    at = job.paragraphs[ask.k].a
  if is_nif:
    result.nif = cstring(paragraph.nifAt(job.keys[ask.k], at))
    return
  if ask.is_drawn or not paragraph.is_sized:
    paragraph.figurePlaced(job.keys[ask.k], at, ask.language)
  result.figure = paragraph.size
  if ask.is_drawn: result.figure.marks = cstring(draw.marks(paragraph.figure.part, ask.view))


proc piecesMade(job: var Job, id: int, is_nif: bool, asks: seq[PieceAsked]): JsObject =
  ## spuda pa nu le papri cu cpedu le tricu .a le linji be fi `NIF` pe lo ju'agri to `#1489` toi
  ##   .i le papri cu vimcu pa se spuda be pa pu selci'a to `piecesTaken` toi
  result = emptyObject()
  result.kind = cstring("pieces")
  result.id = id
  result.is_nif = is_nif
  var pieces: seq[Piece]
  for ask in asks:
    if ask.k < job.paragraphs.len: pieces.add job.pieceMade(ask, is_nif)
  result.pieces = pieces


proc initJob(id: int, text: cstring, wanted: seq[int], view: Slice[int]): Job =
  ## cfari pa nu tcidu `text`
  ##   .i `wanted` cu vasru le krasi .e le fanmo be ro porsi be lo ju'agri poi le papri cu cpedu
  ##       ke'a to `UTF-16` .e `wantedIn` toi
  ##   .i pa ju'agri cu se cpedu va'o lo nu ri cfari ne'i pa ri
  ##   .i `findParagraphs` pe `tests/probes.nim` cu fukpi le porsi be ro nu gunka pe ti
  result = Job(id: id)
  result.source = $text
  result.units = result.source.unitsByByte
  result.paragraphs = result.source.toParagraphsWhole
  result.keys = result.paragraphs.mapIt(result.source[it])
  result.held = newSeq[bool](result.paragraphs.len)
  result.wanted = newSeq[bool](result.paragraphs.len)
  var at = 0  # le pamoi porsi pe `wanted` poi na fanmo pu le ca ju'agri
  for k, range in result.paragraphs:
    let s = result.units[range.a]
    while at < wanted.len and wanted[at] < s and wanted[at + 1] <= s: at += 2
    result.wanted[k] = at < wanted.len and wanted[at] <= s
  result.sent = result.wanted.mapIt(not it)
  result.ordered(view)


proc answered(event: JsObject) =
  ## spuda pa nu cpedu .a pa notci pe le papri to `#1430` toi
  ##   .i pa nu cpedu cu vasru `id` .e `text` .e `wanted` .e le stuzi poi se viska
  ##   .i ri basti le nu tcidu poi le gunka ca'o zukte ke'a
  ##   .i pa notci pe `taken` cu cusku lo du'u le papri pu pixra le romoi pagbu
  ##   .i pa notci pe `taken` pe pa nu cpedu poi se basti cu galfi no da
  ##   .i pa notci pe `view` cu cenba le porsi be lo nu tcidu
  ##   .i pa notci pe `pieces` cu cpedu le tricu .a le linji be fi `NIF` pe lo ju'agri
  let
    data = event.data
    kind = if data.kind.isUndefined: cstring("") else: data.kind.to(cstring)
  if kind == "taken":
    if data.id.to(int) != JOB_CURRENT.id: return
    IS_PART_TAKEN = true
    TIME_PART_NEXT = now() +
        max([float(PAUSE_PART), data.cost.to(float), RATIO_READ_PART * COST_PART])
    return
  if kind == "pieces":
    SELF.postMessage(JOB_CURRENT.piecesMade(data.id.to(int), data.is_nif.to(bool),
        data.asks.to(seq[PieceAsked])))
    return
  let view = data.view_a.to(int) .. data.view_b.to(int)
  if kind == "view":
    if IS_READING: JOB_CURRENT.ordered(view)
    return
  JOB_CURRENT = initJob(data.id.to(int), data.text.to(cstring), data.wanted.to(seq[int]), view)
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



#[ ni'o ni'o ni'o lo nu pixra ]#

func indexed(model: Model): Lookups =
  ## zbasu ro liste pe `Lookups` ta'i pa nu tcidu ro linji .e ro stuzi
  ##   .i ro porsi be lo valsi cu ponse le sumti linji poi traji lo ka bartu to `sumtiBar` toi
  result = Lookups(chains: newSeq[seq[int]](model.words.len),
      kids: newSeq[seq[int]](model.bars.len),
      lut_sumti_by_first: newSeq[seq[(int, int)]](model.words.len),
      lut_places_by_head: newSeq[seq[int]](model.words.len),
      lut_places_by_first: newSeq[seq[int]](model.words.len),
      lut_root_by_bar: newSeq[int](model.bars.len),
      lut_converted_by_head: newSeqWith(model.words.len, -1))
  for k in 0..<model.bars.len:
    template bar: untyped = model.bars[k]
    if bar.parent >= 0: result.kids[bar.parent].add k
    for word in bar.first .. min(bar.last, model.words.high): result.chains[word].add k
    if Category(bar.category) != Category.Sumti or bar.first < 0 or bar.first > model.words.high:
      continue
    let found = result.lut_sumti_by_first[bar.first].findIt(it[0] == bar.last)
    if found < 0: result.lut_sumti_by_first[bar.first].add (bar.last, k)
    elif bar.depth < model.bars[result.lut_sumti_by_first[bar.first][found][1]].depth:
      result.lut_sumti_by_first[bar.first][found] = (bar.last, k)
  for k in 0..<model.places.len:
    template found: untyped = model.places[k]
    if found.head >= 0 and found.head <= model.words.high:
      result.lut_places_by_head[found.head].add k
    if found.first >= 0 and found.first <= model.words.high:
      result.lut_places_by_first[found.first].add k
  for k in countdown(model.converted.high, 0):
    let head = model.converted[k].head
    if head >= 0 and head <= model.words.high: result.lut_converted_by_head[head] = k
  for k in 0..<model.bars.len:
    var root = k
    while model.bars[root].parent >= 0: root = model.bars[root].parent
    result.lut_root_by_bar[k] = root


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
  ##   .i la'e di'u cu se kanpe gi'e na se merli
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


const  # lo selma'o pe lo valsi poi krasi gi'a fanmo pa selci'a poi na pagbu le jufra poi vasru ri
  GLOSSES_OPENING = [cstring("LU"), "LOhU", "TO"]
  GLOSSES_CLOSING = [cstring("LIhU"), "LEhU", "TOI"]


func sentenceFrom(model: Model, word: int): int =
  ## le pamoi valsi be le jufra poi vasru le valsi `word`
  ##   .i le jufra cu cfari ba le lamli'u cmavo be `I` .a `NIhO`
  ##   .i ji'a le jufra cu cfari bu'u le krasi be `model` ki'u lo nu pa se tcidu cu vasru pa
  ##       ju'agri po'o
  ##   .i pa jufra poi pa se sitna .a pa selci'a be zo to cu vasru ke'a cu cfari ne'i ri
  ##   .i pa se sitna poi ganlo cu pagbu le jufra gi'e ka'e vasru zo .i
  result = word
  var depth = 0  # le klani be lo selci'a poi ca'o kalri
  while result > 0:
    let gloss = model.words[result - 1].gloss
    if gloss in GLOSSES_CLOSING: inc depth
    elif depth == 0 and (gloss == "I" or gloss == "NIhO" or gloss in GLOSSES_OPENING): return
    elif gloss in GLOSSES_OPENING: dec depth
    dec result


proc mood(model: Model, bridi: int): Mood =
  ## le klesi be le jufra poi vasru le bridi `bridi` to `D3 b` pe `#1256` toi
  ##   .i `sentenceFrom` cu dunda le pamoi valsi be le jufra
  ##   .i se ki'u bo pa valsi pu le linji be le bridi mu'u zo xu cu pagbu le jufra
  ##   .i lo valsi poi se sitna gi'a zvati pa selci'a be zo to cu na galfi le klesi
  ##   .i mu'a lu mi cusku lu ko klama li'u li'u na minde
  let last = min(model.bars[bridi].last, model.words.high)
  var
    glosses: seq[string]
    depth = 0  # le klani be lo selci'a poi ca'o kalri gi'e na pagbu le jufra
  for i in model.sentenceFrom(model.bars[bridi].first)..last:
    let gloss = model.words[i].gloss
    if gloss in GLOSSES_OPENING: inc depth
    elif gloss in GLOSSES_CLOSING: depth = max(0, depth - 1)
    elif depth == 0 and (i == 0 or model.words[i - 1].gloss != "ZO"):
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
  ##   .i le pu selci'a be ro linji pe le tricu cu se vimcu pu lo nu ciska to `textsCarried` toi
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


const  # le nu pa linji cu carna to `Turn` toi
  TURNS_OPENING = {Turn.Down, Turn.Resumed}  ## le tarmi be pa linji ne'i le pagbu be zo lu
  CLASS_TURN = toScript([Turn.Straight: "", Turn.Down: " down", Turn.Resumed: " resumed",
      Turn.Right: " right"])
    ## lo klesi pe `CSS` pe ro tarmi be pa linji poi jibni le zunle be pa se sitna


func rowDrawn(inset: Inset, model: Model, bar: int): int =
  ## le ni gapru poi pa linji cu zvati ke'a ne'i pa pagbu .a li -1
  ##   .i pa linji poi vasru le mulno se sitna cu jibni le zunle gi'e cnita no valsi be le se sitna
  ##   .i ro drata cu muvdu fi le gapru le canlu be ri
  let height = model.bars[bar].height
  if inset.rails.anyIt(it.bar == bar and it.turn == Turn.Straight): -1
  elif inset.heights.len == 0: height
  else: inset.heights.find(height)


proc isVowel(letter: cstring): bool {.importjs: "('aeiouyAEIOUY'.includes(#))".}
  ## jdice lo du'u pa lerfu cu karsna
proc hasDot(text: cstring): bool {.importjs: "#.includes('.')".}
  ## jdice lo du'u pa selci'a cu vasru su'o denpa sinxa


proc classLettered(word: Word): cstring =
  ## le klesi poi cuxna le lerfu be pa valsi va'o lo nu le papri cu jarco la zbalermorna
  ##     to `#2342` toi
  ##   .i pa selci'a poi na lojbo cu stali lo latmo lerfu
  ##   .i pa cmene .e pa fu'ivla cu ponse lo mulno karsna to `Figure 1f2` toi
  ##   .i ro drata valsi cu ponse no klesi
  ##   .i lo gismu .e lo lujvo poi le liste cu vasru ke'a cu na se tcidu ki'u lo nu sutra
  if word.refusal in [Refusal.Letter.ord, Refusal.Foreign.ord]: return " latin"
  if word.gloss == "CMENE": return " full"
  if word.gloss != "BRIVLA" or word.spoken.toMeaning.isSome: return ""
  let reading = ($word.spoken).readWord
  if reading.is_word and reading.kind == Kind.Fuhivla: " full" else: ""


proc tokens(model: Model, chains: seq[seq[int]], unit: Unit, inset: Inset,
    is_last: bool): seq[Token] =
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
    cut = if near >= 0 and not model.isAfter(near, unit): model.stops[near].at
      else: text.lengthUnits + 1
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
  var s_dotted = -1  # le krasi be le bavla'i valsi be'o poi pixra pa denpa sinxa to `dotted` toi
  proc hostsBetween(a, b: int): seq[HostToken] =
    ## ro stuzi be pa linji poi zvati no valsi ku'o ta'i lo porsi
    ##   .i pa sinxa poi zvati no valsi cu ponse le klesi .e le stuna'u be le pamoi valsi pe vo'a
    ##   .i ro stuzi poi se pixra cu se porsi ta'i le se ciska
    proc plain(a, b: int): HostToken =
      ## pa stuzi be lo selci'a poi zvati no valsi
      HostToken(s: a - origin, class_name: "tx", text: text.slice(a, b), word: -1)
    var at = a
    while cursor < signs.len and signs[cursor][0] < a: inc cursor
    while cursor < signs.len and signs[cursor][1] <= b:
      let (first, last, i, group) = signs[cursor]
      if first > at: result.add plain(at, first)
      result.add HostToken(s: first - origin,
          class_name: cstring("tx sign w ") & CLASS_GROUP[Group(group)],
          text: text.slice(first, last), word: i)
      (at, cursor) = (last, cursor + 1)
    # ro denpa sinxa poi lidne le denpa sinxa poi se mipri cu se jarco
    if b > at and b == s_dotted:
      if text.slice(at, b - 1).hasDot:
        result.add plain(at, b - 1)
        at = b - 1
      result.add plain(at, b)
      result[^1].class_name = "tx dotted"
      return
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

  proc dotted(model: Model, i: int): int =
    ## le krasi be le valsi `i` va'o lo nu le lertai pe la zbalermorna cu pixra le denpa sinxa poi
    ##     lidne ri to `#2342` toi .a li -1
    ##   .i pa karsna poi krasi pa valsi cu cpana pa denpa sinxa
    ##   .i se ki'u bo le ciska denpa sinxa cu se mipri gi'e na se vimcu le selci'a
    if i >= model.words.len: return -1
    let s = model.words[i].s
    if s > 0 and text.slice(s - 1, s) == "." and text.slice(s, s + 1).isVowel and
        model.words[i].classLettered.lengthUnits == 0: s
    else: -1

  # le selci'a poi lidne le pamoi valsi cu pamoi cmima
  s_dotted = model.dotted(unit.first)
  if unit.last < unit.first:
    result.add Token(word: -1, class_name: "raw", lines: linesBetween(unit.s, unit.e,
        is_kept = false))
  elif unit.s < model.words[unit.first].s:
    result.add Token(word: -1, lines: linesBetween(unit.s, model.words[unit.first].s,
        is_kept = false))

  # ro valsi cu ponse pa cmima gi'e ponse ro linji poi vasru ke'a ta'i le ni gapru
  template rowsFilled(rows: untyped, i: int) =
    ## `rows` cu binxo le linji pe ro ni gapru be le valsi `i` .a li -1
    rows.setLen 0
    if i < model.words.len:
      for bar in chains[i]:
        let row = inset.rowDrawn(model, bar)
        if row < 0: continue
        while rows.len <= row: rows.add -1
        rows[row] = bar
  var per, next: seq[int]
  rowsFilled(next, unit.first)
  for i in unit.first..unit.last:
    template word: untyped = model.words[i]
    swap(per, next)
    rowsFilled(next, i + 1)
    s_dotted = model.dotted(i + 1)
    # lo valsi poi le gerna cu sisti pu ke'a zi'e poi no linji cu vasru ke'a cu se tcidu no da
    #   .i va'o lo nu le gerna cu sisti pu le pagbu kei le klesi be le pagbu cu jarco la'e di'u
    #       to `afterMarked` toi
    #   .i le papri pe lo nu ciska cu sinxa le valsi poi le gerna cu sisti bu'u ke'a ku'o .e le
    #       valsi poi lo jufra poi na mulno cu krasi bu'u ke'a to le cimoi pixra toi
    var class_name = cstring("w ") & CLASS_GROUP[Group(word.group)]
    if model.isStop(near, word.s): class_name = class_name & cstring(" stop")
    elif chains[i].len == 0:
      class_name = class_name & (if word.s >= cut: cstring(" tail") else: cstring(" loose"))
    if near >= 0 and model.stops[near].is_open and word.s == model.stops[near].opened:
      class_name = class_name & cstring(" opened")
    if word.refusal >= 0 and Refusal(word.refusal).isProblem:
      class_name = class_name & cstring(" bad")
    class_name = class_name & word.classLettered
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
        lines: linesBetween(word.e, if i < unit.last: model.words[i + 1].s else: unit.e,
        is_kept = true))
    for row in 0 ..< per.len:
      let k = per[row]
      if k < 0:
        token.rows.add RowToken(bar: -1, category: -1)
        continue
      template bar: untyped = model.bars[k]
      token.rows.add RowToken(bar: k, category: bar.category, is_first: bar.first == i,
          is_last: bar.last == i, is_joined: bar.last > i and row < next.len and next[row] == k)
    result.add token
  result[^1].is_broken = not is_last
  result[^1].is_ended = is_last and (text.lengthUnits == 0 or
      text.slice(text.lengthUnits - 1, text.lengthUnits) == "\n")

  # ro datni poi galfi le ka se viska cu cmima `look`
  for token in result:
    var look = cstring((if token.is_broken: "b" else: "") & (if token.is_ended: "e" else: ""))
    for piece in [token.class_name, token.text, token.gloss, token.english]:
      look = look & cstring("\x1f") & piece
    for r in 0 ..< token.rows.len:
      look = look & cstring("\x1f") & cstring($token.rows[r].category)
    for k in 0 ..< token.lines.len:
      look = look & cstring("\x1e")
      for n in 0 ..< token.lines[k].hosts.len:
        template host: untyped = token.lines[k].hosts[n]
        look = look & cstring("\x1f") & host.class_name & cstring("\x1f") & host.text
    token.look = look


proc hosted(hosts: seq[HostToken], shown: Shown): seq[JsObject] =
  ## zbasu pa dacti ro stuzi pe `hosts` gi'e jmina ro dacti `shown`
  for host in hosts:
    result.add spanned("span", host.class_name, host.text)
    shown.hosts.add result[^1]


func spacesTyped(text: cstring): int {.importjs: "/^ */.exec(#)[0].length".}
  ## le klani be lo kunti stuzi poi `text` cu cfari ke'a


proc lineHosted(hosts: seq[JsObject]): JsObject =
  ## pa dacti pe `.col` poi vasru `hosts` gi'e vasru no valsi
  result = spanned("span", "col")
  for host in hosts: result.append host


proc tokenBuilt(token: Token) =
  ## zbasu ro dacti pe `token` gi'e ciska no stuna'u to `tokenKeyed` toi
  ##   .i pa tanxe cu vasru ro linji .e le valsi .e le kunti stuzi poi bavla'i le valsi
  ##   .i da'i va'o lo nu le kunti stuzi cu zvati no tanxe kei pa nu cuxna cu skari le mulno
  ##       ni clani be ro linji poi cnita ri to `#2273` toi
  let shown = Shown()
  token.shown = shown
  if token.word >= 0:
    let
      ann = drawn()
      host = spanned("span", token.class_name, token.text)
      column = spanned("span", "col cell")
    shown.hosts.add host
    # le stuzi be ro linji cu lidne le valsi ki'u lo nu le samtci cu pixra le korbi to `#2273` toi
    #   .i le samtci cu xruti le korbi pa prula'i stuzi poi na se sepli le ca stuzi pa dacti
    #   .i pa dacti poi le prenu na ka'e ciska ne'i ke'a cu sepli ri
    #   .i da'i le korbi poi zvati le krasi be pa linji cu se pixra ne'i le linji poi gapru
    column.append ann
    column.append host
    shown.nodes.add column
    ann.attribute("data-class", token.gloss)
    ann.attribute("data-english", token.english)
    column.styled("--n-class", cstring($token.gloss.lengthUnits))
    column.styled("--n-english", cstring($token.english.lengthUnits))
    (shown.column, shown.drawing) = (column, ann)
    shown.pieces = newSeq[JsObject](token.rows.len)

  # le papri pe lo nu ciska cu cfari pa cnino linji be lo selci'a ca ro jufra to `D1 c` toi
  #   .i le selci'a na cenba
  #   .i le denpa sinxa poi lidne zo .i cu zvati le cnino linji gi'e cfari le bavla'i pagbu
  for k in 0 ..< token.lines.len:
    if k > 0:
      let mark = created("br")
      shown.breaks.add mark
      shown.nodes.add mark
    let hosts = hosted(token.lines[k].hosts, shown)
    if k == 0 and token.word >= 0:
      for host in hosts: shown.column.append host
    elif hosts.len > 0:
      # le selci'a be pa pagbu poi na se tcidu cu kruca le linji to `.raw` toi
      let line = hosts.lineHosted
      if k > 0: line.typedSet(token.lines[k].hosts[0].text.spacesTyped)
      shown.nodes.add line
      if not token.class_name.isNil and token.word < 0:
        shown.nodes[^1].classList.add token.class_name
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


proc textShown(element: JsObject): cstring =
  ## le selci'a pe ro stuzi poi zvati le dacti be pa pagbu
  element.hosts.mapIt(if it.isBreak: cstring("\n") else: it.textContent.to(cstring)).joined


proc isTextWhole(element: JsObject, unit: Unit): bool =
  ## jdice lo du'u le dacti be le pagbu `unit` cu vasru le mulno selci'a be le pagbu
  ##   .i pa nu ciska cu ka'e punji pa pagbu be le selci'a le dacti be pa drata pagbu
  ##   .i va'o la'e di'u no stuzi pe le papri cu mapti pa stuzi poi le korbi cu zvati ke'a
  var size = 0
  for host in element.hosts: size += host.size
  size == unit.e - unit.s


proc isIntact(element: JsObject, unit: Unit): bool =
  ## jdice lo du'u no nu ciska cu galfi le dacti be le pagbu `unit` ba le romoi pixra
  ##   .i ji'a le dacti cu vasru no stuzi poi pa nu ciska cu jmina ke'a
  ##   .i ki'u bo pa lerfu poi se ciska gi'e se vimcu cu ka'e cliva pa kunti stuzi
  let tokens = element.tokensOf
  element.isTextWhole(unit) and tokens.allIt(it.isStanding) and
      element.hosts.len == tokens.foldl(a + b.shown.hosts.len + b.shown.breaks.len, 0)


proc renumbered(element: JsObject, shift_word: int, bar_now: proc(bar: int): int) =
  ## muvdu le stuna'u be ro valsi .e ro linji ne'i le dacti be pa pagbu .e ro `Token` pe le dacti
  ##   .i ki'u bo `built` cu tcidu le stuna'u be ro linji ne'i `Token`
  ##   .i `bar_now` cu dunda le cnino stuna'u be pa linji
  if shift_word != 0:
    for node in element.queryAll("[data-w]"):
      node.attribute("data-w", cstring($(node.attributeInt("data-w") + shift_word)))
  for node in element.queryAll("[data-b]"):
    node.attributeKept("data-b", cstring($bar_now(node.attributeInt("data-b"))))
  for token in element.tokensOf:
    if token.word >= 0: token.word += shift_word
    for row in token.rows.mitems:
      if row.bar >= 0: row.bar = bar_now(row.bar)
    for line in token.lines.mitems:
      for host in line.hosts.mitems:
        if host.word >= 0: host.word += shift_word


proc pieceKeyed(piece: JsObject, row: RowToken, texts: Texts) =
  ## ciska le stuna'u .e le cmene be le linji `row` le pagbu be ri
  piece.attributeKept("data-b", cstring($row.bar))
  piece.attributeKept("data-n", texts.nameRest(row.bar, Category(row.category)))
  if texts.chosen[row.bar].lengthUnits > 0:
    piece.attributeKept("data-f", texts.chosen[row.bar])
  else: piece.unattributed("data-f")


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
  for r in 0 ..< token.rows.len:
    if not shown.pieces[r].isNil: shown.pieces[r].pieceKeyed(token.rows[r], texts)


proc isLast(view: View, u: int): bool = view.is_last and u == view.units.high
  ## jdice lo du'u no pagbu be le selci'a cu bavla'i le pagbu `u`


proc afterMarked(view: View, u: int, element: JsObject) =
  ## le dacti be le pagbu `u` cu ponse le klesi `after` va'o lo nu le gerna cu sisti pu ri
  ##   .i ro valsi poi no linji cu vasru ke'a cu ponse le klesi `loose` gi'e kandi va'o la'e di'u
  ##   .i se ki'u bo pa nu sisti cu cenba pa klesi po'o ne'i ro bavla'i pagbu
  let unit = view.units[u]
  element.toggled("after", view.model.isAfter(view.model.stopNear(unit.s), unit))


proc insetSet(node: JsObject, steps, px: int) {.importjs: "(function(n, s, p) { var k = " &
  "s + ' ' + p; if ((n.inset || '0 0') === k) return; n.inset = k; " &
  "n.style.setProperty('--later', s); n.style.setProperty('--inset', p + 'px'); })(#, #, #)".}
  ## ralte le klani be lo kunti stuzi .e le ni ganra poi lidne le pamoi linji be pa pagbu
proc turnSet(node: JsObject, origin, left: float, step: int) {.importjs: "(#.turn = [#, #, #])".}
  ## ralte le stuzi poi `railsPlaced` cu nitcu ke'a to `Measures.turns` toi
proc turnOf(node: JsObject): seq[float] {.importjs: "(#.turn || [])".}
  ## le stuzi poi `turnSet` pu ralte ke'a .a lo kunti
proc railsOf(node: JsObject): JsObject {.importjs: "(#.rails || null)".}
  ## le dacti poi vasru ro linji poi jibni le zunle be pa pagbu .a `null`
proc railsSet(node, rails: JsObject) {.importjs: "(#.rails = #)".}
  ## ralte le dacti poi vasru ro linji poi jibni le zunle


proc railed(view: View, u: int, element: JsObject) =
  ## pixra ro linji poi jibni le zunle be le pagbu `u` to `#2311D1` toi
  ##   .i ro pagbu cu pixra ro linji ne'i vo'a po'o
  ##   .i se ki'u bo pa nu cenba pa pagbu cu cenba no drata
  ##   .i le stuzi poi pa linji cu carna bu'u ke'a cu denpa `railsPlaced`
  let
    rails = view.insets[u].rails
    was = element.railsOf
  if not was.isNull: was.removed
  element.railsSet(nil)
  element.toggled("turned", rails.anyIt(it.turn in TURNS_OPENING))
  if rails.len == 0: return
  let box = spanned("span", "rails")
  box.attribute("contenteditable", "false")
  box.attribute("aria-hidden", "true")
  for rail in rails:
    let
      category = Category(rail.category)
      line = spanned("i", CLASS_MARK[category] & CLASS_TURN[rail.turn])
    line.styled("--k", HUE_CATEGORY[category])
    line.styled("left", cstring("calc(" & $rail.steps & " * var(--step) + " & $rail.px & "px)"))
    line.attribute("data-b", cstring($rail.bar))
    box.append line
  element.append box
  element.railsSet(box)


proc indented(view: View, u: int, element: JsObject) =
  ## le pagbu `u` cu cfari le stuzi poi le ju'agri be ri cu jdice ke'a to `#2311` toi
  ##   .i le pamoi jufra be pa ju'agri .a pa se sitna cu cfari le zunle
  ##   .i ro drata jufra cu cfari re kunti stuzi ba le zunle to `unitsInset` toi
  ##   .i pa linji poi le papri .a le prenu cu fendi ke'a cu cfari vo kunti stuzi ba le krasi be le
  ##       jufra
  ##   .i ro kunti stuzi poi le prenu cu ciska ke'a cu se kancu
  ##   .i se ki'u bo ro mupli cu stali lo ka se viska
  ##   .i `.unit` pe le papri cu pixra ro canlu
  ##   .i se ki'u bo le selci'a na cenba
  ##   .i pa pagbu poi le gunka na pu tcidu ke'a cu ponse no canlu to `.unread` toi
  ##   .i ki'u bo ri cu ka'e vasru so'i jufra gi'e ba se fendi
  let (unit, inset) = (view.units[u], view.insets[u])
  element.insetSet(inset.steps, inset.px)
  element.toggled("unread", unit.last < unit.first)
  element.typedSet(view.model.text.slice(unit.s, unit.e).spacesTyped)


func constructClassesFont(): array[Font, cstring] {.compileTime.} =
  ## zbasu le klesi be ro lertai
  for font, class in result.mpairs: class = cstring(font.classed)


const
  CLASS_HIDDEN: array[Layer, cstring] = ["no-bars", "no-english", "no-gloss", "no-latin",
      "no-colours", "no-spelling"]
    ## le klesi pe `CSS` pe `ricysoho/style` poi mipri ro `Layer`
  CLASS_FONT = constructClassesFont()
    ## le klesi pe `CSS` poi cuxna ro lertai be lo lerfu pe la zbalermorna


func bit(layer: Layer): int = 1 shl ord(layer)
  ## le pagbu be `HIDDEN` poi sinxa `layer`


proc fontSeen(): int =
  ## le stuna'u be le lertai be lo lerfu pe la zbalermorna .a li 0
  ##   .i li 0 cu sinxa lo nu le papri cu jarco lo latmo lerfu
  ##   .i se ki'u bo pa nu cuxna pa lertai cu cenba no da va'o la'e di'u
  if (HIDDEN and Layer.Latin.bit) == 0: 0 else: 1 + ord(FONT_SHOWN)


proc hiddenSeen(): int =
  ## ro `Layer` poi pa pagbu cu mipri ke'a
  ##   .i lo latmo lerfu bu'u le gapru cu se mipri va'o lo nu le selci'a cu latmo
  ##   .i se ki'u bo lo nu cuxna ri cu cenba no da va'o la'e di'u
  if fontSeen() == 0: HIDDEN or Layer.Spelling.bit else: HIDDEN


proc lookNow(): int =
  ## le ca se jarco be ro pagbu ta'i pa namcu to `HIDDEN` .e `NAMES` .e `FONT_SHOWN` toi
  hiddenSeen() or ((NAMES * (Font.high.ord + 2) + fontSeen()) shl (ord(Layer.high) + 1))


proc looked(element: JsObject) =
  ## mipri ja jarco ro linji .e ro glico valsi .e ro selma'o ne'i le dacti be pa pagbu ta'i `HIDDEN`
  let was = element.lookOf
  if was == lookNow(): return
  let hidden = hiddenSeen()
  for layer in Layer: element.toggled(CLASS_HIDDEN[layer], (hidden and layer.bit) != 0)
  for font in Font: element.toggled(CLASS_FONT[font], fontSeen() == 1 + ord(font))
  element.lookSet(lookNow())


proc isColourless(element: JsObject): bool =
  ## jdice lo du'u lo skari po'o cu frica fi le se jarco be pa pagbu .e le ca se jarco
  let was = element.lookOf
  was >= 0 and (was xor lookNow()) == Layer.Colours.bit
proc recoloured(element: JsObject) =
  ## pa pagbu cu cpacu lo skari po'o gi'e ba'o denpa to `coloured` toi
  element.toggled(CLASS_HIDDEN[Layer.Colours], (HIDDEN and Layer.Colours.bit) != 0)
  element.lookSet(lookNow())


proc columns(view: View, u: int): JsObject =
  ## pixra ro valsi pe le pagbu `u` ta'i pa stuzi be lo selci'a be'o .e lo cmene be le selma'o
  ##     .e lo linji
  ##   .i ro lerfu pe le pagbu cu zvati pa stuzi pe le papri
  ##   .i le pagbu cu fanmo fi pa dacti pe `brk` va'o lo nu le pagbu cu na romoi
  let
    box = spanned("div", "unit")
    tokens = view.model.tokens(view.lookups.chains, view.units[u], view.insets[u],
        view.isLast(u))
  box.looked
  box.unitSet(view, u)
  box.start = view.units[u].s
  for token in tokens:
    token.tokenBuilt
    token.tokenKeyed(view.texts)
    for node in token.shown.nodes: box.append node
  box.tokensSet(tokens)
  view.afterMarked(u, box)
  view.indented(u, box)
  view.railed(u, box)
  box


func quotes(model: Model): seq[Quote] =
  ## ro se sitna poi vasru su'o re jufra ta'i le porsi be le pamoi valsi be ri to `#2311D1` toi
  ##   .i pa se sitna poi du pa jufra cu stali le linji be vo'a
  ##   .i pa se sitna poi no zo li'u fanmo ke'a cu stali ji'a
  ##   .i ki'u bo le gerna cu sisti ne'i ri
  ##   .i se ki'u bo no linji cu vasru ri
  var open: seq[(int, bool)]  # ro zo lu poi na se fanmo .e lo du'u pa jufra cu cfari ba ri
  for i in 0..<model.words.len:
    case $model.words[i].gloss
    of "LU": open.add (i, false)
    of "I", "NIhO":
      for quote in open.mitems: quote[1] = true
    of "LIhU":
      if open.len == 0: continue
      let (first, is_block) = open.pop
      if is_block: result.add Quote(first: first, last: i)
    else: discard
  result.sort(proc(a, b: Quote): int = cmp(a.first, b.first))


func units(model: Model, quotes: seq[Quote]): seq[Unit] =
  ## ro pagbu be pa ju'agri poi pa linji be le se ciska cu krasi bu'u ke'a to `D1 c` toi
  ##   .i pa pagbu cu cfari ca pa valsi pe `I` .a `NIhO`
  ##   .i zo lu .e zo li'u pe ro se sitna pe `quotes` cu ponse pa pagbu be vo'a po'o
  ##   .i ku'i zo .i .a zo ni'o poi lidne zo lu cu zvati le pagbu be zo lu
  ##   .i ri cfari bu'u le pamoi lerfu poi na kunti gi'e lidne le valsi
  ##   .i va'o lo nu pa linji fanmo cu lidne le valsi kei le pagbu cu cfari ba le linji fanmo
  ##   .i ki'u bo le linji fanmo cu fanmo pa pagbu gi'e zbasu no kunti linji
  ##   .i se ki'u bo le kunti lerfu poi krasi pa linji cu krasi le pagbu be ri to `#1489` toi
  ##   .i se ki'u bo le pagbu cu mapti le linji poi `columns` cu cfari ke'a
  ##   .i pa ju'agri poi vasru no valsi cu ponse pa pagbu poi vasru no valsi to `#1457D1` toi
  let text = model.text
  var unit = Unit(first: 0, last: -1, s: 0, e: text.lengthUnits)
  for i in 0..<model.words.len:
    unit.last = i
    if i + 1 >= model.words.len: break
    let next_s = model.words[i + 1].s
    if $model.words[i + 1].gloss notin ["I", "NIhO"] and
        not quotes.anyIt(i in [it.first, it.last] or i + 1 == it.last or
        (i + 1 == it.first and $model.words[i].gloss notin ["I", "NIhO"])): continue

    # le romoi linji fanmo .a le pamoi lerfu poi na kunti cu fendi re pagbu
    let lines = text.slice(model.words[i].e, next_s).lines
    var cut = next_s - (if lines.len > 1: lines[^1].lengthUnits else: 0)
    if lines.len == 1:
      while cut > max(unit.s, model.words[i].e) and not text.isSpace(cut - 1): dec cut
    unit.e = cut
    result.add unit
    unit = Unit(first: i + 1, last: i + 1, s: cut, e: text.lengthUnits)
  result.add unit


func unitsInset(model: Model, chains: seq[seq[int]], units: seq[Unit],
    quotes: seq[Quote]): seq[Inset] =
  ## le stuzi be ro pagbu pe `units` ne'i le ju'agri to `#2311` toi
  ##   .i le pamoi jufra be pa ju'agri .a pa se sitna cu cfari le zunle be vo'a
  ##   .i ro drata jufra cu cfari `STEPS_LATER` ba le zunle
  ##   .i zo lu cu cfari `STEPS_WRAPPED` ba le jufra poi vasru le se sitna
  ##   .i ro linji poi vasru le mulno se sitna cu jibni le zunle be ri
  ##   .i pa linji cu sisti la'e di'u ne'i le pagbu poi vasru le romoi valsi be ri
  ##   .i mu'a le linji be le se sitna cu fanmo zo li'u
  ##   .i ku'i le linji be le bridi cu jibni ji'a le zunle be ro valsi poi bavla'i zo li'u
  type Open = object  # pa se sitna poi su'o linji be ke'a cu jibni le zunle
    last: int  # le stuna'u pe zo li'u
    is_read: bool  # zo li'u cu lidne le ca pagbu
    rails: seq[Rail]
    steps, px: int  # le zunle be le jufra poi vasru le se sitna
    steps_outer: int  # le zunle be le ju'agri .a le se sitna poi vasru le jufra
  var
    open: seq[Open]
    (steps_base, steps_now, px) = (0, 0, 0)
    is_first = true  # le bavla'i jufra cu pamoi
  template closed() =
    ## fanmo le romoi se sitna pe `open`
    px = open.pop.px
  for unit in units:
    var inset = Inset()
    if unit.last < unit.first:
      result.add inset
      continue
    let
      is_opener = $model.words[unit.first].gloss in ["I", "NIhO"]
      is_closer = quotes.anyIt(it.last == unit.first)

    # pa jufra .a zo li'u pe pa bartu se sitna cu fanmo ro se sitna poi se tcidu
    while open.len > 0 and open[^1].is_read and (is_opener or is_closer): closed()
    if open.len > 0 and open[^1].last == unit.first:
      open[^1].is_read = true
      (steps_base, steps_now, is_first) = (open[^1].steps_outer, open[^1].steps, false)
      inset.steps = steps_now + STEPS_WRAPPED
    elif is_opener or is_first:
      if $model.words[unit.first].gloss == "NIhO": is_first = true
      steps_now = steps_base + (if is_first: 0 else: STEPS_LATER)
      (inset.steps, is_first) = (steps_now, false)
    else: inset.steps = steps_now + STEPS_WRAPPED
    inset.px = px

    # pa linji cu carna le pritu ne'i le pagbu poi vasru le romoi valsi be ri
    for quote in open.mitems:
      for rail in quote.rails.mitems:
        if model.bars[rail.bar].last <= unit.last: rail.turn = Turn.Right
        inset.rails.add rail
      quote.rails.keepItIf(it.turn == Turn.Straight)
    while open.len > 0 and open[^1].is_read and open[^1].rails.len == 0: closed()

    # ro linji poi vasru zo lu .e le bavla'i valsi cu carna le dizlo
    let at = quotes.mapIt(it.first).find(unit.last)
    if at >= 0:
      let beside = inset.rails.mapIt(it.bar)
      var
        bars: seq[(int, int)]  # le ni gapru be ro linji .e le stuna'u be ri
        quote = Open(last: quotes[at].last, steps: steps_now, px: px, steps_outer: steps_base)
      for bar in chains[unit.last]:
        if model.bars[bar].last > unit.last and bar notin beside:
          bars.add (model.bars[bar].height, bar)
      bars.sort(Descending)  # da'i pa fancu poi karbi cu fukpi `model` to `VII.1` toi
      for k, (_, bar) in bars:
        quote.rails.add Rail(bar: bar, category: model.bars[bar].category,
            steps: steps_now + STEPS_WRAPPED, px: px + k * PITCH_RAIL,
            turn: if model.bars[bar].first < unit.last: Turn.Resumed else: Turn.Down)
      inset.rails.add quote.rails
      for rail in quote.rails.mitems: rail.turn = Turn.Straight
      px += bars.len * PITCH_RAIL + GAP_QUOTE
      (steps_base, is_first) = (steps_now + STEPS_WRAPPED, true)
      open.add quote

    # ro linji poi le pagbu cu pixra ke'a cu muvdu fi le gapru le canlu be ro drata
    #   .i le jufra poi zo lu bavla'i ke'a cu go'i ki'u lo nu ro linji be le se sitna cu gapru ri
    if inset.rails.len > 0 or quotes.anyIt(it.first == unit.last + 1):
      let beside = inset.rails.filterIt(it.turn == Turn.Straight).mapIt(it.bar)
      for i in unit.first..unit.last:
        for bar in chains[i]:
          let height = model.bars[bar].height
          if height notin inset.heights and bar notin beside: inset.heights.add height
      inset.heights.sort
    result.add inset


func unitsRailed(model: Model, units: seq[Unit], insets: seq[Inset]): seq[int] =
  ## le stuna'u be le pagbu poi pa linji poi jibni le zunle be pa se sitna cu cfari ne'i ke'a
  ##   .i ro drata linji cu ponse li -1
  result = newSeqWith(model.bars.len, -1)
  for inset in insets:
    for rail in inset.rails:
      if rail.turn notin TURNS_OPENING: continue
      for u, unit in units:
        if model.bars[rail.bar].first in unit.first..unit.last: result[rail.bar] = u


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
  fill.host.fillSet(nil)


proc dropped(label: Label) =
  ## vimcu le dacti pe le cmene `label`
  label.el.removed
  label.host.labelSet(nil)


func rowTops(open: seq[bool], count: int): seq[float] =
  ## le stuzi be ro ni gapru ta'i lo klani be `px` be'o poi cnita le pamoi ni gapru
  ##   .i `open` cu cusku lo du'u ro ni gapru cu kalri to `rowsWanted` toi
  ##   .i le romoi cmima cu sumji ro ni gapru
  result = @[0.0]
  for row in 0 ..< count:
    result.add result[^1] + (if row < open.len and open[row]: ROW_OPEN else: ROW)


func pieceTop(tops: seq[float], row, category: int): float =
  ## le gapru be pa linji poi zvati le midju be le ni gapru `row`
  tops[row] + (tops[row + 1] - tops[row] - HEIGHT_CATEGORY[Category(category)]) / 2


proc pieceReady(shown: Shown, row, category: int, top: float): JsObject =
  ## le pagbu be le linji poi zvati le ni gapru `row` be pa valsi to `filled` toi
  ##   .i ti zbasu ri va'o lo nu ri na zasti
  ##   .i le pagbu cu cfari le valsi gi'e clani le mulno tanxe be ri
  ##   .i se ki'u bo le pevycpu cu pencu le linji bu'u ro stuzi be ri
  result = shown.pieces[row]
  if not result.isNil: return
  result = spanned("i", CLASS_MARK[Category(category)] & cstring(" host solo"))
  result.styled("--k", HUE_CATEGORY[Category(category)])
  result.attribute("data-r", cstring($row))
  result.styled("top", top.toPixels)
  shown.drawing.append result
  shown.pieces[row] = result


proc pieceDropped(shown: Shown, row: int) =
  ## vimcu le pagbu be le linji poi zvati le ni gapru `row` be pa valsi
  shown.pieces[row].removed
  shown.pieces[row] = nil


const STEADY_NONE: Steady = (least: Inf, most: 0.0, is_lone: false)
  ## no ni ganra to `isSteady` toi


func widthsSteady(
    tokens: seq[Token], lefts, rights, tops: seq[float], left: float, steps, step,
    px: int): Steady =
  ## lo ni ganra poi pa pagbu ka'e ponse ke'a gi'e cenba no linji be lo selci'a be ri
  ##   .i le cmalu cu du le ni le traji clani linji cu ganra
  ##   .i le barda cu du le traji cmalu ni pa linji .e le pamoi valsi be le bavla'i linji cu ganra
  ##   .i pa linji fanmo poi le prenu cu ciska ke'a cu stali va'o ro ni ganra
  ##   .i pa selci'a poi no valsi cu zvati ke'a gi'e mulno pa linji cu rinka lo kunti se dunda
  ##   .i ki'u bo le papri na tcidu le stuzi be ri
  ##   .i `lefts` .e `rights` .e `tops` cu vasru ro valsi pe `tokens` ta'i le porsi
  ##   .i `steps` cu du le klani be lo kunti stuzi poi lidne pa linji poi le papri cu fendi ke'a
  ##   .i `step` cu du le ni pa kunti stuzi be ri cu ganra to `stepped` toi
  ##   .i `px` cu du le ni ro linji poi jibni le zunle be le pagbu cu ganra to `Inset` toi
  result = (least: 0.0, most: Inf, is_lone: tops.len > 0 and tops[^1] - tops[0] < 0.5)
  var
    k = -1  # le stuna'u pe le valsi
    is_bare = false  # pa selci'a poi no valsi cu zvati ke'a cu lidne le valsi
    is_ended = true  # pa linji fanmo poi se ciska cu lidne le valsi
  for token in tokens:
    if token.word >= 0:
      inc k
      let width = rights[k] - lefts[k]
      result.least = max(result.least, rights[k] - left)
      if k > 0 and tops[k] - tops[k-1] >= 0.5 and not is_ended:
        result.most = min(result.most, rights[k-1] - left + width)
      if is_bare and abs(lefts[k] - left - float(steps * step + px)) < 0.5: return STEADY_NONE
    is_ended = token.lines.len > 1
    is_bare = false
    if (token.word < 0 or is_ended) and token.lines.len > 0:
      # le canlu pe le papri cu vasru so'u kunti stuzi poi le prenu cu ciska ke'a to `indented` toi
      template hosts: untyped = token.lines[token.lines.high].hosts
      is_bare = hosts.len > 1 or (hosts.len == 1 and hosts[0].text.lengthUnits > steps)


proc measured(view: View, steps: Steps): Measures =
  ## tcidu ro stuzi poi `filled` cu nitcu ke'a gi'e ciska no da
  ##   .i `steps` cu du le ni pa kunti stuzi pe le krasi be pa linji cu ganra to `stepped` toi
  ##   .i ro pagbu be lo linji cu se facki ta'i `Token`
  ##   .i se ki'u bo pa nu merli cu sisku no dacti
  result = Measures()
  let lut_stretch_by_place = initPlaces()
  doAssert view.model.bars.len < 1048576, "place in table of places holds each bar; got `" &
      $view.model.bars.len & "` bars"
  for u in 0..<view.units.len:
    let element = view.elements[u]
    if not view.is_loaded[u] or view.is_built[u] or element.isResting or
        (element.lookOf and Layer.Bars.bit) != 0: continue
    view.is_built[u] = true

    # le papri cu tcidu re tanxe pe ro valsi po'o to `#1489` toi
    #   .i le stuzi be ro pagbu be lo linji cu se kanji fi le re tanxe
    #   .i le tanxe cu vasru le kunti stuzi poi bavla'i le valsi ji'a
    #   .i se ki'u bo le pritu be le romoi valsi be pa linji cu du le pritu be le valsi .a le pritu
    #       be le glico valsi be ri
    let
      tokens = element.tokensOf
      is_classed = (element.lookOf and Layer.Classes.bit) == 0
      is_glossed = (element.lookOf and Layer.Glosses.bit) == 0
      script = if (element.lookOf and Layer.Latin.bit) == 0: Script.Latin
        else: Script.Zbalermorna
    var tops, lefts, rights, columns, lines: seq[float]
    for token in tokens:
      if token.word < 0: continue
      let
        r = token.shown.column.rect
        left = r.left.to(float)
        letters = max(if is_classed: token.gloss.lengthUnits else: 0,
            if is_glossed: token.english.lengthUnits else: 0)
      tops.add r.top.to(float)
      lefts.add left
      rights.add r.right.to(float)
      columns.add max(token.shown.hosts[0].rect.right.to(float),
          left + float(letters) * WIDTH_LETTER)
    for top in sorted(tops):
      if lines.len == 0 or top - lines[^1] >= 0.5: lines.add top
    let edges = element.rect
    view.steady[u] = tokens.widthsSteady(lefts, rights, tops, edges.left.to(float),
        view.insets[u].steps + STEPS_WRAPPED, steps[script], view.insets[u].px)
    result.wides.add (element, rights.len > 0 and rights.max > edges.right.to(float) + 0.5)
    if lefts.len > 0 and view.insets[u].rails.anyIt(it.turn != Turn.Straight):
      let is_down = view.insets[u].rails[^1].turn in TURNS_OPENING
      var at = tokens.high
      if not is_down: at = tokens.mapIt(it.word >= 0).find(true)
      result.turns.add (element, tokens[at].shown.drawing.rect.top.to(float) -
          edges.top.to(float), lefts[if is_down: lefts.high else: 0] - edges.left.to(float),
          steps[script])

    # ro pagbu be pa linji ne'i pa linji be lo selci'a cu zvati pa cmima be `stretches`
    #   .i pa linji poi vasru le bavla'i valsi ji'a cu ganra le kunti stuzi poi bavla'i le valsi
    var k = -1  # le stuna'u pe le valsi
    for token in tokens:
      if token.word < 0: continue
      inc k
      let line = lines.lineIndex(tops[k])
      for r in 0 ..< token.rows.len:
        template row: untyped = token.rows[r]
        if row.bar < 0: continue
        let
          left = lefts[k] + (if row.is_first: MARGIN_END else: 0.0)
          right = if row.is_joined: rights[k]
            else: columns[k] - (if row.is_last: MARGIN_END else: 0.0)
          piece = token.shown.pieces[r]
        if not piece.isNil:
          if not piece.fillOf.isNil: piece.fillOf.is_alive = false
          result.held.add (token.shown, r)
        var found = lut_stretch_by_place.placeKept(u, line, row.bar)
        if found < 0:
          found = result.stretches.len
          lut_stretch_by_place.placeSet(u, line, row.bar, found)
          result.stretches.add Stretch(bar: row.bar, unit: u, line: line, row: r, left: Inf,
              right: -Inf, left_column: Inf, category: row.category)
        template stretch: untyped = result.stretches[found]
        stretch.left = min(stretch.left, left)
        stretch.right = max(stretch.right, right)
        if lefts[k] < stretch.left_column:
          (stretch.shown, stretch.left_column, stretch.right_column) =
              (token.shown, lefts[k], rights[k])
        if row.is_first: stretch.is_started = true
        if row.is_last: stretch.is_ended = true


proc railsPlaced(view: View, u: int, element: JsObject) =
  ## punji ro linji poi carna ne'i le pagbu `u` le stuzi be le ni gapru be vo'a to `railed` toi
  ##   .i pa linji poi cfari zo lu cu carna fi le dizlo ba lo nu cnita zo lu
  ##   .i pa linji cu carna fi le pritu gi'e jorne le pagbu be vo'a poi cnita le romoi valsi be ri
  ##   .i ti ciska po'o
  let (turn, rails) = (element.turnOf, view.insets[u].rails)
  if turn.len == 0 or element.railsOf.isNull: return
  let
    (origin, left, step) = (turn[0], turn[1], turn[2])
    lines = element.railsOf.childrenOf
    tops = rowTops(view.rows_open[u], max(view.rows_open[u].len, view.insets[u].heights.len))
  for k, rail in rails:
    if rail.turn == Turn.Straight: continue
    let
      row = view.insets[u].rowDrawn(view.model, rail.bar)
      high = HEIGHT_CATEGORY[Category(rail.category)]
      top = origin + pieceTop(tops, row, rail.category)
      start = float(rail.steps) * step + float(rail.px)
    if rail.turn == Turn.Resumed: lines[k].styled("top", top.toPixels)
    elif rail.turn == Turn.Down:
      let from_left = min(left, start)
      lines[k].styled("top", top.toPixels)
      lines[k].styled("left", from_left.toPixels)
      lines[k].styled("width", (start + high - from_left).toPixels)
    else:
      lines[k].styled("height", (top + high).toPixels)
      lines[k].styled("width", (left + LEAD_TURNED - start).toPixels)


proc railsEnd(view: View, u: int): float =
  ## le ni le romoi linji poi jibni le zunle be le pagbu `u` cu fanmo ba le zunle be zo lu ta'i `px`
  ##   .i zo lu cu ka'e cfari le pamoi jufra be pa ju'agri gi'e zunle zmadu ro linji be vo'a
  let (turn, rails) = (view.elements[u].turnOf, view.insets[u].rails)
  if turn.len == 0 or rails.len == 0: 0.0
  else: float(rails[^1].steps) * turn[2] + float(rails[^1].px + PITCH_RAIL) - turn[1]


proc filled(view: View, measures: Measures) =
  ## ciska ro tanxe ta'i le stuzi poi `measured` pu tcidu ke'a
  ##   .i ro fanmo poi le linji be le se ciska cu katna ke'a cu ponse pa dasri be lo sferi
  ##       to `#1395` toi
  ##   .i pa fanmo cu se katna va'o lo nu no pagbu be le linji cu ponse le klesi po'u `s` .a `e`
  ##   .i le linji cu cfari pa `px` ba le romoi kunti pagbu be le sferi
  ##   .i pa cmalu pagbu cu ponse lo mleca sferi gi'e ponse su'o pa sferi bu'u ro fanmo poi se katna
  ##   .i pa pagbu poi pu ponse le mintu tanxe cu jgari le tanxe gi'e cenba le stuzi po'o
  ##       to `patched` toi
  for (element, is_wide) in measures.wides: element.wideSet(is_wide)
  for (element, origin, left, step) in measures.turns:
    element.turnSet(origin, left, step)
    view.railsPlaced(element.unitOf, element)
  var (tops, unit) = (@[0.0], -1)  # le stuzi be ro ni gapru pe pa pagbu
  for k in 0..<measures.stretches.len:
    template stretch: untyped = measures.stretches[k]
    if stretch.unit != unit or stretch.row + 1 > tops.high:
      unit = stretch.unit
      tops = rowTops(view.rows_open[unit], max(view.rows_open[unit].len, stretch.row + 1))
    let
      host = stretch.shown.pieceReady(stretch.row, stretch.category,
          pieceTop(tops, stretch.row, stretch.category))
      right = stretch.right_column - stretch.right
      width = stretch.right - stretch.left
      is_turned = stretch.line == 0 and view.insets[stretch.unit].rails.anyIt(
          it.bar == stretch.bar and it.turn == Turn.Right)
      ends = ord(not stretch.is_started) + ord(not stretch.is_ended)
      count = if ends == 0: 0 else: clamp(int((width - 1.0) / (PITCH_DOT * float(ends))), 1, DOTS)
      reach = float(count) * PITCH_DOT + 1.0
      lead = if stretch.is_started: 0.0 elif is_turned: LEAD_TURNED else: reach
      tail = if stretch.is_ended: 0.0 else: reach
    host.pieceKeyed(RowToken(bar: stretch.bar, category: stretch.category), view.texts)
    var fill = host.fillOf
    if not fill.isNil and (fill.lead != lead or fill.tail != tail):
      fill.dropped
      fill = nil
    if fill.isNil:
      fill = Fill(el: spanned("span", "fill"), host: host, cut: lead, lead: lead, tail: tail,
          right: NaN)
      host.prepend fill.el
      for (is_whole, side) in [(stretch.is_ended, cstring("more e")),
          (stretch.is_started or is_turned, cstring("more s"))]:
        if is_whole: continue
        let mark = spanned("span", side)
        mark.styled("width", cstring($(float(count) * PITCH_DOT) & "px"))
        mark.styled("background-size", cstring($PITCH_DOT & "px 100%"))
        fill.el.followed mark
        fill.dots.add mark
      fill.el.styled("left", cstring($lead & "px"))
      fill.el.styled("right", cstring($tail & "px"))
      host.toggled("s", stretch.is_started)
      host.toggled("joined", is_turned)
      host.toggled("e", stretch.is_ended)
      host.fillSet(fill)
    if fill.right != right:
      fill.right = right
      host.styled("margin-right", cstring($right & "px"))
    fill.bar = stretch.bar
    fill.unit = stretch.unit
    fill.line = stretch.line
    fill.row = stretch.row
    fill.left = stretch.left
    fill.width = width
    fill.is_alive = true
    view.fills.add fill
    let label = host.labelOf
    if label.isNil: continue
    label.bar = fill.bar
    label.unit = fill.unit
    view.labels.add label
  for (shown, row) in measures.held:
    let piece = shown.pieces[row]
    if not piece.fillOf.isNil and piece.fillOf.is_alive: continue
    if not piece.fillOf.isNil: piece.fillOf.dropped
    if not piece.labelOf.isNil: piece.labelOf.dropped
    shown.pieceDropped(row)


proc built(views: seq[View], steps: Steps) =
  ## basti ro pagbu be pa linji poi zvati pa linji be lo selci'a pa tanxe poi ponse re mluni korbi
  ##   .i le papri cu zbasu le tanxe pe ro pagbu be ro ju'agri pe `views` poi se pixra gi'e ponse
  ##       no tanxe
  ##   .i le papri cu tcidu ro stuzi pe ro ju'agri pu lo nu ciska
  ##   .i ki'u bo no nu ciska cu rinka lo nu le papri cu rapli lo nu kanji le stuzi
  let measures = views.mapIt(it.measured(steps))
  for k, view in views: view.filled(measures[k])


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


proc glossed(word: Word, found: Option[Found]): Option[cstring] =
  ## le glico valsi be pa valsi poi le ctuca cu jarco ke'a ne'i le liste be ro pagbu
  ##   .i pa lujvo poi le liste na vasru ke'a cu jarco le glico valsi poi le cnita cu jarco ke'a
  ##       to `#1415D1 b` toi
  let parts = if found.isNone: word.glossParts else: ""
  if found.isSome and found.get.gloss.lengthUnits > 0: some(found.get.gloss)
  elif parts.len > 0: some(cstring(parts))
  else: none(cstring)


proc taughtKind(view: View, bar: int): (cstring, Option[cstring]) =
  ## le glico cmene .e le glico selci'a be pa linji
  ##   .i le selci'a cu du lo smuni pe le liste va'o lo nu le liste cu vasru ke'a to `D1 c` toi
  ##   .i no selci'a va'o lo nu le liste na vasru le valsi poi jarco le klesi
  template model: untyped = view.model
  let
    seen = model.bars[bar]
    lesson = LESSON_KIND[Category(seen.category)]
  case lesson.basis
  of Basis.Name:
    let found = cstring(lesson.lojban).toMeaning
    if found.isSome: return (found.get.gloss, some(found.get.definition))
    (cstring(lesson.english), some(cstring(lesson.text)))
  of Basis.Marker:
    var glosses: seq[string]
    for k in seen.first .. seen.last: glosses.add $model.words[k].gloss
    let
      word = model.words[seen.first + glosses.marking(Category(seen.category), 0, glosses.high)]
      found = word.spoken.toMeaning
    if found.isNone: return (cstring(lesson.english), none(cstring))
    (cstring(lesson.english),
        some(cstring(shownMarker($word.spoken, $found.get.gloss, $found.get.definition))))
  of Basis.Own: (cstring(lesson.english), some(cstring(lesson.text)))


proc returned(should_show = true)
proc selectionOffsets*(): Option[(int, int, bool)]


proc picked(key: Key)


proc picking(node: JsObject, key: Key) =
  ## rinka lo nu pa nu samcu'a `node` cu cuxna `key` gi'e xruti le cuxna pe le batke le selci'a
  ##   .i le nu samcu'a cu na klama le papri
  ##   .i ki'u bo le papri cu vimcu ro cuxna va'o lo nu samcu'a lo drata be le pixra
  node.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    STACK.setLen 0
    key.picked
    returned())


proc rowed(row: JsObject, key: Key) =
  ## rinka lo nu pa pagbu cu se cuxna ta'i lo nu samcu'a .a lo nu danre zoi gy. Enter .gy. .a
  ##     lo kunti batke
  row.attribute("tabindex", "0")
  row.attribute("role", "button")
  row.picking(key)
  row.listened("keydown", Work.Controls, proc(event: JsObject) =
    let pressed = event.key.to(cstring)
    if pressed == "Enter" or pressed == " ":
      discard event.preventDefault()
      STACK.setLen 0
      key.picked
      returned())


proc lojbanic(node: JsObject): JsObject =
  ## `node` poi se ciska ta'i la lojban. ne'i ro bangu be le papri
  node.attribute("lang", "jbo")
  node


proc anglic(node: JsObject): JsObject =
  ## `node` poi se ciska ta'i lo glico ne'i ro bangu be le papri
  ##   .i lo glico valsi .e lo smuni pe le liste cu na se fanva
  node.attribute("lang", "en")
  node


proc meaningShown(tag, class_name: cstring, text: Option[cstring]): JsObject =
  ## pa dacti poi jarco pa glico smuni .a lo du'u no liste cu vasru pa smuni
  if text.isSome: spanned(tag, class_name, text.get).anglic
  else: spanned(tag, class_name, said(Caption.None))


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
  top.append spanned("span", "en", english).anglic
  top.append spanned("q", "",
      model.text.slice(model.words[seen.first].s, model.words[seen.last].e)).lojbanic
  body.append top
  body.append meaningShown("span", "what", text)
  result.append swatch
  result.append body
  result.rowed(Key(view: view, is_word: false, index: bar))


proc worded(view: View, index: int): JsObject =
  ## pa valsi poi le ctuca cu skicu ke'a ne'i le liste be ro pagbu
  let
    word = view.model.words[index]
    top = spanned("span", "top")
    body = created("span")
    taught = spanned("span", "en")
    found = word.spoken.toMeaning
  result = created("li")
  result.attribute("data-p", cstring($index))
  top.append spanned("b", cstring("w " & $CLASS_GROUP[Group(word.group)]), word.text).lojbanic
  top.append spanned("span", "sel", word.gloss)
  # pa valsi poi pa lerfu .a pa sinxa cu sinxa ke'a cu jarco le valsi poi le genturfa'i cu tcidu
  #     ke'a
  if word.sign_s >= 0:
    taught.append spanned("span", "", word.spoken).lojbanic
    taught.append texted(" · ")
  taught.append meaningShown("span", "", word.glossed(found))
  top.append taught
  body.append top
  result.append spanned("i", "sw dotted")
  result.append body
  result.rowed(Key(view: view, is_word: true, index: index))


proc pathed(view: View, bars: seq[int]): JsObject =
  ## jarco ro linji poi vasru le se cuxna ku'o ta'i lo porsi poi le traji cmalu cu pamoi
  ##   .i ro linji cu cuxna vo'a ca lo nu samcu'a
  result = spanned("nav", "path")
  if bars.len == 0: return
  result.append spanned("span", "", said(Caption.In))
  # le papri cu ciska le stuzi be pa sumti ne'i le batke be ri
  let names = view.texts.places
  for bar in bars:
    var text = LESSON_KIND[Category(view.model.bars[bar].category)].lojban
    if bar < names.len and names[bar].lengthUnits > 0: text.add " · " & $names[bar]
    let button = spanned("button", "", cstring(text))
    button.attribute("type", "button")
    button.attribute("data-b", cstring($bar))
    button.picking(Key(view: view, is_word: false, index: bar))
    result.append button.lojbanic


proc parted(view: View, bar: int): seq[Key] =
  ## ro pagbu be pa linji ta'i le porsi pe le se ciska
  ##   .i pa pagbu cu du pa linji poi le linji cu vasru ke'a .a pa valsi poi no ri cu vasru
  template model: untyped = view.model
  var starts: seq[(int, Key)]
  for kid in view.lookups.kids[bar]:
    starts.add (model.bars[kid].first, Key(view: view, is_word: false, index: kid))
  for word in model.bars[bar].first .. model.bars[bar].last:
    var is_held = false
    for kid in view.lookups.kids[bar]:
      if model.bars[kid].first <= word and word <= model.bars[kid].last: is_held = true
    if not is_held: starts.add (word, Key(view: view, is_word: true, index: word))
  starts.sort(proc(a, b: (int, Key)): int = cmp(a[0], b[0]))
  for (_, key) in starts: result.add key


proc rooted(view: View): seq[Key] =
  ## ro linji pe le ju'agri poi no linji cu vasru ke'a ta'i le porsi
  for k in 0..<view.model.bars.len:
    if view.model.bars[k].parent < 0: result.add Key(view: view, is_word: false, index: k)


proc viewBeyond(view: View, step: int): View


proc sibling(key: Key, step: int): Option[Key] =
  ## facki le pagbu poi prula'i ja bavla'i `key` ja'i `step`
  ##   .i le re pagbu cu pagbu pa linji
  ##   .i va'o lo nu pa linji cu vasru pa pagbu po'o kei le linji cu basti le pagbu
  ##   .i ro linji poi no linji cu vasru ke'a cu pagbu le se ciska
  ##   .i se ki'u bo le bavla'i be le romoi linji pe pa ju'agri cu zvati lo bavla'i ju'agri
  ##   .i dunda no da va'o lo nu no pagbu cu zvati le stuzi
  let view = key.view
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
    elif not node.is_word: parts = view.rooted
    if parent >= 0 and parts.len == 1:
      node = Key(view: view, is_word: false, index: parent)
      continue
    let found = parts.find(node)
    if found < 0: return none(Key)
    if found + step in 0..parts.high: return some(parts[found + step])
    if parent >= 0: return none(Key)
    var other = view.viewBeyond(step)
    while not other.isNil:
      let roots = other.rooted
      if roots.len > 0: return some(roots[if step > 0: 0 else: roots.high])
      other = other.viewBeyond(step)
    return none(Key)


proc acted(action: Action)


proc turned(action: Action, value = FLIP)


proc shownKey(action: Action): cstring =
  ## le cmene be le pamoi batke pe `action` ta'i le batke pe le skami be le prenu
  ##   .i pa kunti lerpoi va'o lo nu no batke cu zukte `action`
  let chords = KEYS_NOW.chords(action)
  if chords.len == 0: "" else: cstring(chords[0].shownChord(IS_APPLE))


proc keysSaid(node: JsObject, action: Action) =
  ## jmina ro batke be `action` le dacti `node` ta'i le javni pe `aria-keyshortcuts`
  let chords = KEYS_NOW.chords(action)
  if chords.len == 0: discard node.removeAttribute("aria-keyshortcuts")
  else: node.attribute("aria-keyshortcuts", cstring(chords.mapIt(it.ariaChord).join(" ")))


proc keyed(shown: cstring): JsObject =
  ## pa cmene be pa batke be'o poi le papri cu jarco ke'a ne'i le dacti pe le se zukte
  ##   .i lo samtci poi cusku lo selci'a cu cusku ri ta'i `aria-keyshortcuts` gi'e na cusku ti
  result = spanned("kbd", "", shown)
  result.attribute("aria-hidden", "true")


proc tabled(view: View, card: JsObject, index: int) =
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
  table.append spanned("caption", "heading", said(Caption.Here))
  for position in 1 .. count:
    let
      place = position.toPlace(conversions)
      row = created("tr")
      name = if LANGUAGE_SHOWN == Language.Lojban: spoken.described(place)
        elif place <= names.len: some(names[place - 1]) else: none(string)
      cell = spanned("td", "name", cstring(name.get("")))
    row.attribute("data-place", cstring($position))
    row.append spanned("th", "", cstring(numbered(letters, position)))
    row.append cell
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
    if fillers.len == 0: row.append spanned("td", "none", said(Caption.NotSaid))
    else:
      # pa batke ne'i le liste cu cuxna le sumti gi'e na galfi le tarmi be le liste
      let
        filler = spanned("td", "filler")
        text = spanned(if bar.isSome: cstring("button") else: cstring("span"), "",
            cstring(fillers.join(" · ")))
      if bar.isSome:
        text.attribute("type", "button")
        text.picking(Key(view: view, is_word: false, index: bar.get))
      filler.append text.lojbanic
      row.append filler
    table.append row
  card.append table


proc located(view: View, card: JsObject, bar: int) =
  ## jmina ro stuzi poi le sumti pe le linji `bar` cu zvati ke'a ne'i le bridi
  template model: untyped = view.model
  var cached = (-1, Lettering())
  for k in 0..<model.places.len:
    template found: untyped = model.places[k]
    if not found.basis.isBridiPlace or view.lookups.sumtiBar(found) != some(bar): continue
    let letters = model.lettersHead(view.lookups, cached, found.head)
    card.append spanned("p", "fills", cstring(filled(LANGUAGE_SHOWN, letters, found.position,
        found.place, model.selbri(view.lookups, found), $model.words[found.head].spoken,
        found.placeName)))


proc acting(card: JsObject, key: Key) =
  ## jmina lo batke poi cuxna lo barda .a lo cmalu .a lo prula'i .a lo bavla'i pagbu
  ##   .i ji'a jmina le batke poi ganlo le ctuca
  ##   .i ro batke cu jarco le batke pe le skami poi zukte ri
  let row = spanned("div", "actions")
  for (action, caption) in [(Action.Wider, Caption.Wider), (Action.Narrower, Caption.Narrower),
      (Action.Earlier, Caption.Earlier), (Action.Later, Caption.Later)]:
    if action == Action.Narrower and key.is_word: continue
    if action == Action.Earlier and key.sibling(-1).isNone: continue
    if action == Action.Later and key.sibling(1).isNone: continue
    let button = spanned("button", "")
    button.attribute("type", "button")
    button.attribute("data-action", cstring($action))
    button.keysSaid(action)
    button.append spanned("span", "", said(caption))
    button.append keyed(action.shownKey)
    capture action:
      button.listened("click", Work.Controls, proc(event: JsObject) =
        discard event.stopPropagation()
        acted(action))
    row.append button
  card.append row


proc closing(): JsObject =
  ## le batke poi ganlo le ctuca gi'e punji le cuxna ne'i le stuzi be lo nu ciska
  result = spanned("button", "close")
  result.append keyed(Action.Close.shownKey)
  result.append texted("×")
  result.attribute("type", "button")
  result.attribute("data-action", cstring($Action.Close))
  result.attribute("aria-label", said(Caption.Close))
  result.keysSaid(Action.Close)
  result.attribute("title", Action.Close.shownKey)
  result.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    acted(Action.Close))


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
  for line in lines: note.append spanned("p", "", cstring(line))
  card.append note


proc entried(card: JsObject, definition: cstring) =
  ## jmina le smuni pe le liste poi se mipri ca lo nu le prenu cu na cpedu ke'a
  if definition.lengthUnits == 0: return
  let
    entry = spanned("details", "entry")
    credit = spanned("p", "credit", "From the word lists of the Logical Language Group, Inc. " &
        "The lists are preliminary.")
  entry.append spanned("summary", "", said(Caption.Entry))
  entry.append spanned("p", "", definition).anglic
  entry.append credit.anglic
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
        cstring(problemTitle(LANGUAGE_SHOWN, spoken, is_refused, is_deep)))
    top = spanned("div", "top")
    row = spanned("div", "actions")
    remove = spanned("button", "danger")
    structure = spanned("button", "")
  result = spanned("section", "card problem")
  title.attribute("data-chosen", cstring("w" & $index))
  top.append title
  top.append closing()
  result.append top
  if is_refused:
    result.append spanned("p", "meaning",
        cstring(REASONS_WORD[Refusal(word.refusal)][LANGUAGE_SHOWN]))
  else:
    let
      found = word.spoken.toMeaning
      meaning = spanned("p", "meaning")
      waited = spanned("div", "waited")
    meaning.append spanned("b", "", word.text).lojbanic
    meaning.append texted(" · ")
    meaning.append(if found.isSome and found.get.gloss.lengthUnits > 0:
        spanned("span", "", found.get.gloss).anglic
      else: spanned("span", "", said(Caption.None)))
    result.append meaning
    if is_deep:
      waited.append spanned("p", "",
          cstring(REASONS_UNIT[RefusalText.Depth][LANGUAGE_SHOWN]))
    else:
      waited.append spanned("span", "heading", said(Caption.Waited))
      waited.append spanned("p", "", cstring(waitedLine(LANGUAGE_SHOWN, stop.wanted.mapIt($it),
          stop.expected.mapIt($it))))
    result.append waited
  # pa valsi poi se cuxna ne'i le selci'a cu se vimcu ta'i le batke po'u `Delete` ji'a
  #   .i le batke cu se jarco va'o lo nu ri jetnu po'o to `#1561` toi
  let chosen = selectionOffsets()
  remove.append spanned("span", "",
      cstring(removeLabel(LANGUAGE_SHOWN, spoken, is_refused)))
  if chosen.isSome and chosen.get[0] == view.s + word.s and chosen.get[1] == view.s + word.e:
    remove.append keyed("Del")
  structure.append spanned("span", "", said(Caption.ShowStructure))
  structure.append keyed(Action.Structure.shownKey)
  structure.attribute("data-action", cstring($Action.Structure))
  structure.keysSaid(Action.Structure)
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
  # le cmene be le klesi be le srera cu glico ta'i le cmene pe `CLL`
  let raw = spanned("p", "raw", cstring(if is_refused: "srera · " & spoken & " · "
      else: rawLine(some(spoken), stop.wanted.mapIt($it), $stop.rule, is_deep)))
  if is_refused:
    raw.append spanned("span", "", cstring(Refusal(word.refusal).spelling)).anglic
    if word.detail.lengthUnits > 0: raw.append texted(cstring(" · ") & word.detail)
  result.append raw.lojbanic


proc asided(flow: Flow)


proc cutNow(flow: Flow)


proc sided(flow: Flow)


proc cardShown(card: JsObject) =
  ## jarco le karda ne'i le mlana gi'e cusku le cmene .e le smuni be ri fi pa samtci poi voksa
  ##   .i `#lesson` cu mipri pu lo nu le mlana cu kalri
  ##   .i se ki'u bo da'i pa samtci poi voksa cu na cusku le selci'a be ri
  ##   .i `#card-said` cu zvati le bartu be le mlana gi'e na se viska
  byId("lesson").replaced card
  let line = byId("card-said")
  line.emptied
  for part in card.queryAll(".title, .titles .kind, .meaning"):
    let said = spanned("span", "")
    said.copied part  # pa pagbu cu ka'e vasru re bangu
    if part.hasAttribute("lang"): said.attribute("lang", part.attributeOf("lang"))
    line.append said
    line.append texted(". ")


proc carded(flow: Flow, key: Option[Key]) =
  ## ctuca le se cuxna ne'i pa karda poi zvati le pritu be le se ciska to `D1 c` pe `#1186` toi
  ##   .i le karda cu jarco le se cuxna .e le klesi .e le glico valsi .e ro stuzi
  ##   .i ji'a le karda cu jarco ro linji poi vasru le se cuxna .e le batke pe lo barda pagbu
  ##   .i le smuni pe le liste cu se mipri ca lo nu le prenu cu na cpedu ke'a
  ##   .i le mlana cu ganlo va'o lo nu no da cu se cuxna to `sided` toi
  let (host, start) = (byId("lesson"), byId("start"))
  if host.isNull: return
  flow.sided
  if key.isNone:
    if not IS_LOOKED_UP:
      host.emptied
      byId("card-said").emptied
    # le selci'a poi ctuca lo nu cuxna cu stali ze'a lo nu le bangu na cenba
    let chord = Action.Wider.shownKey
    if start.isNull or not start.changedTo(cstring($LANGUAGE_SHOWN & " ") & chord): return
    start.replaced spanned("span", "", said(Caption.Start))
    if chord.lengthUnits == 0: return
    let hint = spanned("span", "hint")
    hint.append texted(" ")
    hint.append keyed(chord)
    hint.append texted(" ")
    hint.append spanned("span", "", said(Caption.StartKey))
    hint.append texted(".")
    start.append hint
    return
  let
    chosen = key.get
    view = chosen.view
  if chosen.is_word and chosen.index in view.tally.problems:
    view.faulted(chosen.index).cardShown
    return
  template model: untyped = view.model
  let
    card = spanned("section", "card")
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
    inc flow.revision
    for other in flow.views:
      for u in 0..<other.units.len:
        if not other.is_loaded[u]: continue
        for k in other.units[u].first .. other.units[u].last:
          if other.model.words[k].spoken != word.spoken: continue
          let node = other.elements[u].query(cstring("[data-w=\"" & $k & "\"]"))
          if not node.isNull: node.toggled("seen", true)
    title.attribute("data-chosen", cstring("w" & $chosen.index))
    titles.append title.lojbanic
    titles.append spanned("span", "kind",
        cstring(KINDS[group][LANGUAGE_SHOWN] & " · " & wordClass($word.gloss)))
    if is_signed:
      # ro valsi poi le sinxa cu sinxa ke'a cu ponse pa smuni to `D3 a` pe `#1101` toi
      for k in 0..<model.words.len:
        template other: untyped = model.words[k]
        if other.sign_s != word.sign_s or other.sign_e != word.sign_e: continue
        let
          meaning = other.spoken.toMeaning
          line = spanned("p", cstring(if meaning.isSome: "key meaning" else: "key meaning none"))
        line.append spanned("span", "", other.spoken).lojbanic
        line.append texted(" · ")
        line.append meaningShown("span", "", if meaning.isSome: some(meaning.get.gloss)
            else: none(cstring))
        card.append line
    elif found.isSome and found.get.gloss.lengthUnits > 0:
      card.append spanned("p", "key meaning", found.get.gloss).anglic
    else: card.append spanned("p", "key meaning none", said(Caption.None))
    let shown_parts = word.partsShown
    if shown_parts.len > 0:
      # ro lujvo cu jarco pa linji ro pagbu .e le glico valsi be ri to `#1415D2 b` toi
      let parts = spanned("div", "parts")
      parts.append spanned("span", "heading", said(Caption.Parts))
      for (part, gloss) in shown_parts:
        let row = spanned("p", "part")
        if part.lengthUnits > 0:
          let group = ($part).readWord.toGroup
          row.append spanned("b", cstring("w ") & CLASS_GROUP[group], part).lojbanic
        if part.lengthUnits > 0 and gloss.lengthUnits > 0: row.append texted(" · ")
        if gloss.lengthUnits > 0: row.append spanned("span", "en", gloss).anglic
        parts.append row
      card.append parts
    view.tabled(card, chosen.index)
    view.noted(card, chosen.index)
    card.append view.pathed(above)
    card.acting(chosen)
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
    kind.append spanned("span", "", english).anglic
    titles.append kind
    card.append meaningShown("p", "meaning", text)
    let fills = spanned("div", "note")
    view.located(fills, chosen.index)
    if fills.childElementCount.to(int) > 0: card.append fills
    let parts = view.parted(chosen.index)
    if parts.len > 0:
      card.append spanned("span", "heading", said(Caption.Parts))
      for part in parts:
        list.append(if part.is_word: view.worded(part.index) else: view.listed(part.index))
      card.append list
    card.append view.pathed(above)
    card.acting(chosen)
  card.cardShown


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
  ##   .i pa linji poi jibni le zunle be pa se sitna cu cpacu no ni gapru ne'i ri to `rowDrawn` toi
  result = newSeq[bool](if view.insets[u].heights.len == 0: view.model.rows else: 0)
  for i in view.units[u].first .. view.units[u].last:
    for bar in view.lookups.chains[i]:
      let row = if view.is_named[bar]: view.insets[u].rowDrawn(view.model, bar) else: -1
      if row < 0: continue
      if result.len <= row: result.setLen(row + 1)
      result[row] = true


proc namesRebuilt(view: View) =
  ## zbasu `is_always` .e `is_named` .e `bars_reached` ta'i `always` .e `key_named`
  ##   .i pa nu cenba le se ciska cu pilno ti ki'u lo nu ri muvdu ja vimcu lo linji
  ##   .i ti tcidu ro linji gi'e fasnu pa roi ro nu cenba po'o
  view.is_always = newSeq[bool](view.model.bars.len)
  for bar in view.always: view.is_always[bar] = true
  view.is_named = view.is_always
  view.bars_reached = view.reach(view.key_named)[0]
  for bar in view.bars_reached: view.is_named[bar] = true


proc rowsPlaced(view: View, u: int, element: JsObject) =
  ## punji ro linji .e le dizlo be ro valsi pe `element` ta'i le ni gapru pe le pagbu `u`
  ##   .i ro stuzi cu se ciska ta'i `px` le dacti be vo'a po'o to `#1489` toi
  ##   .i ki'u bo pa namcu poi le dacti be le pagbu cu ponse ke'a da'i cu se cpacu ro dacti be ri
  ##   .i da'i le skami cu jdice le ka se viska be ro ri
  var tops = @[0.0]
  for token in element.tokensOf:
    if token.word < 0: continue
    if token.rows.len > tops.high: tops = rowTops(view.rows_open[u], token.rows.len)
    token.shown.column.styled("padding-bottom", tops[token.rows.len].toPixels)
    for row, piece in token.shown.pieces:
      if not piece.isNil:
        piece.styled("top", pieceTop(tops, row, token.rows[row].category).toPixels)
  view.railsPlaced(u, element)


proc rowsBuilt(view: View, u: int, element: JsObject) =
  ## kalri ro ni gapru pe le pagbu `u` poi pa cmene pe vo'a cu zvati ke'a pu lo nu jarco `element`
  ##   .i se ki'u bo pa pagbu poi cnino cu cenba no ni clani ba lo nu jarco
  view.rows_open[u] = view.rowsWanted(u)
  view.rowsPlaced(u, element)


proc rowsFitted(view: View, u: int): bool =
  ## kalri ja ganlo ro ni gapru pe le pagbu `u` poi se pixra to `rowsWanted` toi
  ##   .i ti jdice ji'a lo du'u pa ni gapru cu cenba
  let
    wanted = view.rowsWanted(u)
    open = view.rows_open[u].len
  for row in 0 ..< max(wanted.len, open):
    if (row < wanted.len and wanted[row]) != (row < open and view.rows_open[u][row]): result = true
  if not result: return
  view.rows_open[u] = wanted
  view.rowsPlaced(u, view.elements[u])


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


proc within(key: Option[Key], view: View): Option[Key] =
  ## le cuxna va'o lo nu ri zvati le ju'agri `view`
  if key.isSome and key.get.view == view: key else: none(Key)


proc markedIn(flow: Flow, key: Option[Key], view: View, u: int) =
  ## carmi ro linji .e ro valsi pe le pagbu `u` pe `view` poi le cuxna cu vasru ke'a
  ##   .i le papri cu tcidu ro da pe le pagbu pa roi
  ##   .i ki'u bo pa barda cuxna cu na rinka lo nu sisku ro linji
  ##   .i pa nu samcu'a cu ruble gasnu ro drata linji pe le mintu pagbu ta'i `.chosen`
  ##   .i ku'i ro valsi .e ro drata pagbu cu stali lo ka skari to `#1561` toi
  ##   .i pa nu le pevycpu cu klama pa valsi cu carmi po'o
  let (bars, first, last) = view.reach(key.within(view))
  if bars.len == 0 and first > last: return
  let node = view.elements[u]
  proc noted(piece: JsObject, class_name: cstring) =
    ## jmina pa klesi pa dacti gi'e morji le dacti mu'i lo nu `marked` cu vimcu le klesi
    piece.toggled(class_name, true)
    flow.nodes_marked.add piece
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
  if found_bar and key == flow.clicked and not (key.get.is_word and
      key.get.index in view.tally.problems): node.noted("chosen")


proc marked(flow: Flow, key: Option[Key]) =
  ## carmi ro linji .e ro valsi poi le cuxna cu vasru ke'a gi'e vimcu lo pu nu carmi
  ##   .i le temci cu zenba ta'i le klani be ro pagbu pe `unitsReached` po'o to `#1489` toi
  for node in flow.nodes_marked:
    node.toggled("hl", false)
    node.toggled("chosen", false)
  flow.nodes_marked.setLen 0
  flow.key_marked = key
  if key.isNone: return
  let view = key.get.view
  for u in view.unitsReached(key):
    if view.is_loaded[u]: flow.markedIn(key, view, u)


proc highlighted(flow: Flow, key: Option[Key]) =
  ## carmi ro linji .e ro valsi poi le cuxna cu vasru ke'a gi'e cusku le karda .e le tricu
  ##   .i pa valsi poi le pevycpu po'o cu zvati ke'a cu kalri no karda to `#1920` toi
  ##   .i ki'u bo pa nu kalri cu muvdu ro valsi pe le se viska
  ##   .i ku'i ri cu basti le karda poi ca kalri
  flow.marked(key)
  flow.carded(if flow.clicked.isSome: key else: none(Key))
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
  ##   .i ro linji be lo sumti cu pamoi se cmene ki'u lo nu `namedUnits` cu cmene ro ni gapru ta'i
  ##       le porsi
  ##   .i no batke cu mipri le cmene be lo sumti po'o
  ##   .i va'o lo nu pa batke ba go'i kei ri sarcu lo nu le cmene be ri na jmive
  let spelling = view.texts.spellings[bridi].get
  var kept = spelling.filled
  for (position, bar, name) in spelling.names:
    let
      label = if bar.isSome: view.lut_label_by_bar.labelKept(bar.get) else: nil
      # pa linji poi jibni le zunle cu jarco le cmene be vo'a ne'i le pagbu poi ri cfari ne'i ke'a
      #   .i la'e di'u cu jetnu ji'a va'o lo nu le pagbu cu na se pixra
      is_railed = bar.isSome and view.lut_unit_by_rail[bar.get] >= 0
    if name.len == 0 or (label.isNil and is_railed) or
        (not label.isNil and label.shown.find(name) >= 0):
      kept.keepItIf(it != position)
  for places in [kept, newSeq[int]()]:
    let form = kinded(spelling.kind, glossed(spelling.gloss, placesSpelled(LANGUAGE_SHOWN,
        spelling.spoken, spelling.conversions, spelling.count, spelling.filled, places,
        spelling.letters)))
    if form notin result and form != spelling.compact: result.add form


func unitsRenamed(view: View, key: Option[Key]): seq[bool] =
  ## ro pagbu poi pa cmene cu klama ja cliva ke'a ca lo nu `key` cu basti le pu se cuxna
  result = newSeq[bool](view.units.len)
  for reached in [view.unitsReached(view.key_named), view.unitsReached(key)]:
    for u in reached: result[u] = true


proc namedUnits(view: View, key: Option[Key], is_unit_asked: seq[bool], edge: float): bool =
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
  ##   .i `built` cu lidne ti ki'u lo nu ti nitcu ro tanxe pe le ju'agri
  ##   .i ti jdice ji'a lo du'u pa pagbu pu cenba le ni gapru to `rowsFitted` toi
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
  #   .i re pagbu poi mintu le ni ganra ta'i pa mulno `px` cu se jdice le porsi pe le selci'a
  #   .i ki'u bo le porsi be `fills` cu du le porsi be lo nu pixra le pagbu
  #   .i pa linji poi jibni le zunle be pa se sitna cu ponse le cmene be vo'a ne'i le pagbu poi ri
  #       cfari ne'i ke'a to `unitsRailed` toi
  #   .i ki'u bo da'i le cmene cu muvdu fi zo li'u ca lo nu le pagbu be zo lu cu cliva
  var placed: seq[(int, int, int, float)]  # `bar` .e `unit` .e `line` .e `width` pe pa `Fill`
  template isDown(fill: Fill): bool =
    ## jdice lo du'u le linji be `fill` cu carna ne'i le pagbu be ri
    view.insets[fill.unit].rails.anyIt(it.bar == fill.bar and it.turn in TURNS_OPENING)
  for fill in view.fills:
    let
      unit_railed = view.lut_unit_by_rail[fill.bar]
      slot = view.lut_slot_by_bar[fill.bar]
      width = round(fill.width)
    if unit_railed >= 0 and unit_railed != fill.unit: continue
    if slot < 0:
      view.lut_slot_by_bar[fill.bar] = placed.len
      placed.add (fill.bar, fill.unit, fill.line, width)
      continue
    template kept: untyped = placed[slot]
    if width > kept[3] or (width == kept[3] and (fill.unit < kept[1] or
        (fill.unit == kept[1] and fill.line < kept[2]))):
      placed[slot] = (fill.bar, fill.unit, fill.line, width)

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

  # pa bridi cu jarco le cmene be pa stuzi va'o lo nu le linji be le sumti na jarco ri po'o
  #   .i se ki'u bo pa pagbu poi vasru le linji be pa sumti cu rinka lo nu le pagbu poi vasru le
  #       cmene be le bridi cu se cmene ji'a to `formsRest` toi
  #   .i pa bridi cu ka'e vasru lo valsi pe re pagbu ki'u lo nu pa se sitna cu vasru lo jufra
  for (bar, unit, _, _) in placed:
    if is_unit_wanted[unit] or view.texts.spellings[bar].isNone: continue
    template names: untyped = view.texts.spellings[bar].get.names
    for k in 0..<names.len:
      if names[k][1].isNone: continue
      let unit_name = view.lut_unit_by_bar[names[k][1].get]
      if unit_name >= 0 and is_unit_wanted[unit_name]: is_unit_wanted[unit] = true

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

  # ro ni gapru cu se cmene ta'i le porsi be le ni gapru be le linji
  #   .i se ki'u bo ro sumti cu se cmene pu le bridi poi vasru ke'a to `formsRest` toi
  #   .i le ni gapru ne'i le pagbu cu ka'e frica ri to `rowDrawn` toi
  var order: seq[(int, int)]
  for g, list in groups: order.add (view.model.bars[list[0].bar].height, g)
  order.sort
  for (_, g) in order:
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
        is_turned = fill.isDown
        origin = fill.left + (if is_turned: max(fill.width, view.railsEnd(fill.unit)) +
            float(GAP_QUOTE) else: fill.lead)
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
        ending = fill.left + fill.width - fill.tail
        # pa linji poi le bavla'i linji be le selci'a ji'a cu vasru ke'a cu romoi ne'i le ca linji
        #   .i se ki'u bo le cmene be ri cu pilno le kunti stuzi poi le korbi cu fanmo ke'a
        #   .i pa linji poi carna fi le dizlo na ponse lo sferi pe le fanmo
        room = if fill.tail > 0 and not is_turned: max(ending, edge - fill.tail - GAP) else: edge
        limit = if is_whole: Inf else: room
      # pa bridi cu jarco le pamoi cmene be `formsRest` poi mapti le kunti stuzi to `#2311D3 a` toi
      #   .i pa cmene cu mapti va'o lo nu ri fanmo pu le bavla'i linji .e le fanmo be le se ciska
      #   .i se ki'u bo ri ka'e cliva le linji be vo'a fi le pritu
      #   .i ji'a ri jbini le bavla'i cmene lo ni zmadu `LABELS_APART`
      #   .i va'o lo nu no da mapti kei le bridi cu jarco `data-n`
      #   .i `data-x` pe ro pagbu be le linji cu liste le cmene mu'i le cipra
      #   .i le papri cu ciska ri va'o lo nu pa samtci cu jitro le papri po'o to `VII.4` toi
      #   .i ca ro nu le papri cu pilno `namedUnits` kei ro bridi cu troci su'e ci cmene
      #   .i le papri cu kancu le ni ganra be ro cmene gi'e ciska le cmene poi mapti po'o
      #       to `#1457D4 a` toi
      #   .i le cmene be pa linji pe `whole` cu mulno gi'e ka'e gapru le sferi to `#1395D1 a` toi
      var
        found_fitted = false
        fitted: (seq[cstring], seq[float], bool)
      if not is_whole and view.texts.spellings[fill.bar].isSome:
        let
          next = if at + 1 < marked.len: marked[at + 1].left else: Inf
          beside = list.filterIt(it.left > fill.left + 0.5).mapIt(it.left - LABELS_APART)
          most = if fill.tail > 0 or beside.len == 0: room else: max(min(ending, edge), beside.min)
          forms = view.formsRest(fill.bar)
        if IS_DRIVEN:
          let list = cstring(forms.join("\n"))
          for other in view.fills:
            if other.bar != fill.bar: continue
            if other.host.attributeOf("data-x") != list: other.host.attribute("data-x", list)
        widthsMeasured(forms.mapIt(cstring(it)))
        for form in forms:
          fitted = lettersFitted(cstring(form), start, Inf)
          let right = if fitted[1].len > 0: fitted[1][^1] else: start
          if right <= most + 0.5 and right + LABELS_APART <= next + 0.5:
            found_fitted = true
            break
      if not found_fitted:
        widthsMeasured([text])
        fitted = lettersFitted(text, start, limit)
      label.el.lettered(fitted[0])
      runs[^1][1] = (if fitted[1].len > 0: fitted[1][^1] else: start) + GAP
    # le skari be pa pagbu cu cfari ba le cmene poi cpana ri
    #   .i le sferi be le fanmo poi se katna cu bavla'i le cmene va'o lo nu ri clani zmadu le pagbu
    for fill in list:
      var (cut, shift) = (fill.lead, 0.0)
      for run in runs:
        if fill.left < run[0] - 0.5 or fill.left >= run[1]: continue
        let ending = fill.width - fill.tail
        cut = max(fill.lead, min(ending, run[1] - fill.left))
        if fill.tail > 0: shift = clamp(run[1] - fill.left - ending, 0.0,
            max(0.0, edge - fill.left - fill.width))
      if shift != fill.shift:
        fill.shift = shift
        fill.dots[0].styled("right", if shift == 0.0: cstring("") else: cstring($(-shift) & "px"))
      if cut == fill.cut: continue
      fill.cut = cut
      fill.el.styled("left", cstring($cut & "px"))

  # ro ni gapru poi pa cmene cu zvati ke'a cu kalri
  #   .i ro pagbu cu ponse le ni gapru pe vo'a po'o to `rowsWanted` toi
  #   .i pa pagbu poi na se cmene cu stali le ni gapru be vo'a
  #   .i ki'u bo `is_named` cu cenba ne'i lo se cmene pagbu po'o to `labeled` .e `#1489` toi
  #   .i ro pagbu poi ponse pa linji cu zvati `fills` gi'e cfari pa porsi ne'i ri
  #   .i se ki'u bo no pagbu poi na se pixra cu se cipra to `#1489` toi
  var unit_fitted = -1
  for fill in view.fills:
    if fill.unit == unit_fitted: continue
    unit_fitted = fill.unit
    if is_unit_wanted[fill.unit] and view.rowsFitted(fill.unit): result = true

  # ro cmene poi na se djica cu cliva
  var kept: seq[Label]
  for label in view.labels:
    if label.is_alive: kept.add label else: label.dropped
  view.labels = kept


proc edgeRight(flow: Flow): float = flow.box.rect.right.to(float)
  ## le pritu be le tanxe be le selci'a


proc isBarless(flow: Flow): bool = (HIDDEN and Layer.Bars.bit) != 0
  ## jdice lo du'u le prenu cu mipri ro linji


proc namedReached(flow: Flow, key: Option[Key]): bool =
  ## cmene ro linji poi le cuxna cu vasru ke'a gi'e vimcu ro cmene pe le pu cuxna po'o
  ##   .i ro pagbu poi vasru no pagbu be le re cuxna cu stali
  ##   .i se ki'u bo le temci be pa nu samcu'a na zenba ta'i le klani be ro pagbu to `#1489` toi
  ##   .i le pu cuxna .e le ca cuxna cu ka'e zvati re ju'agri
  ##   .i le papri cu tcidu ro stuzi pe le re ju'agri pu ro nu ciska to `built` toi
  ##   .i ti jdice ji'a lo du'u pa pagbu pu cenba le ni gapru to `rowsFitted` toi
  let edge = flow.edgeRight
  flow.is_named_late = false
  var views = flow.views.filterIt(it.key_named.isSome)
  if key.isSome and key.get.view notin views: views.add key.get.view
  views.built(flow.steps)
  for view in views:
    let key_view = key.within(view)
    if view.namedUnits(key_view, view.unitsRenamed(key_view), edge): result = true


proc namedLate(flow: Flow): bool =
  ## cmene ro linji poi le se cuxna cu vasru ke'a va'o lo nu `chosenTo` na pu go'i
  ##   .i `chosenTo` na cmene da va'o lo nu le mlana ba katna le se ciska
  ##   .i ti jdice ji'a lo du'u pa pagbu pu cenba le ni gapru to `rowsFitted` toi
  flow.is_named_late and not flow.isBarless and flow.namedReached(flow.clicked)


proc namedAnew(flow: Flow) =
  ## zbasu ro tanxe gi'e cmene ro linji ba pa mulno pixra .a pa nu cenba le ni ganra
  ##   .i pa linji cu ponse le tanxe be vo'a ji'a va'o lo nu no cmene cu se jarco
  ##   .i pa ju'agri poi no pagbu be ke'a cu se pixra cu ponse no tanxe .e no cmene
  ##   .i pa pagbu poi surla cu cpacu le cnino cmene be vo'a ca lo nu ri sisti lo nu surla
  ##       to `loadStepped` toi
  if flow.isBarless: return
  let
    views = flow.views.filterIt(it.is_loaded.anyIt(it) or it.key_named.isSome)
    is_named = flow.clicked.isSome or views.anyIt(it.always.len > 0)
    edge = if is_named: flow.edgeRight else: 0.0
  views.built(flow.steps)
  # pa tanxe cu ka'e cfari bu'u pa drata valsi ba lo nu le ni ganra cu cenba
  #   .i se ki'u bo ro cnino pagbu be lo linji cu cpacu le klesi be le se carmi
  if flow.key_marked.isSome: flow.marked(flow.key_marked)
  if not is_named: return
  flow.is_named_late = false
  for view in views:
    discard view.namedUnits(flow.clicked.within(view), view.elements.mapIt(not it.isResting), edge)


proc shownUnits(
    flow: Flow, slots: seq[Slot], touched: seq[View] = @[], should_name = false) =
  ## carmi gi'e cmene ro linji pe ro pagbu pe `slots` poi ca se pixra
  ##   .i ro pagbu poi pa cmene cu klama ja cliva ke'a cu se cmene ji'a
  ##   .i ro ju'agri pe `touched` cu se cmene ji'a ki'u lo nu pa pagbu be ri cu se vimcu
  var views = touched
  for (view, _) in slots:
    if view notin views: views.add view
  let
    is_barless = flow.isBarless
    is_named = (should_name or flow.clicked.isSome or views.anyIt(it.always.len > 0)) and
        not is_barless

  # le papri cu tcidu le pritu be le tanxe pu lo nu `built` cu ciska to `namedUnits` toi
  #   .i va'o lo nu le papri cu cmene no da kei le papri cu tcidu no stuzi
  let edge = if is_named: flow.edgeRight else: 0.0
  if not is_barless: views.built(flow.steps)
  let key = if flow.hovered.isSome: flow.hovered else: flow.clicked
  for (view, u) in slots: flow.markedIn(key, view, u)
  if not is_named: return
  # le drata pagbu cu ka'e ralte le cmene be le pu se cuxna va'o lo nu `namedLate` ba jdice
  #   .i ki'u bo le ju'agri cu morji pa cuxna po'o to `key_named` toi
  for view in views:
    let key_view = flow.clicked.within(view)
    var is_unit_asked = if flow.is_named_late: view.unitsRenamed(key_view)
      else: newSeq[bool](view.units.len)
    for (other, u) in slots:
      if other == view: is_unit_asked[u] = true
    discard view.namedUnits(key_view, is_unit_asked, edge)


proc toKey(node: JsObject): Key =
  ## le valsi .a le linji poi `node` sinxa ke'a
  let view = node.closest(".unit").viewOf
  if node.hasAttribute("data-w"):
    Key(view: view, is_word: true, index: node.attributeInt("data-w"))
  else: Key(view: view, is_word: false, index: node.attributeInt("data-b"))


proc chosenNode(event: JsObject): JsObject =
  ## le valsi .a le linji poi le nu fasnu cu tarmi ke'a
  event.target.closest("[data-w],[data-b]")


proc isTouch(event: JsObject): bool = event.pointerType.to(cstring) == "touch"
  ## le nu fasnu cu se rinka pa degji
  ##   .i va'o lo nu pa degji cu klama pa valsi kei le papri cu cenba no da
  ##   .i ki'u bo `Chromium` cu rinka le nu samcu'a to `#1186` toi


func cut(side: Side): int


proc lineHeld(line: Line)
proc lineWatched(flow: Flow): Option[Line]
proc placedLater()


proc namedHeld(flow: Flow, line: Option[Line]) =
  ## cmene ro linji pe le cnino se cuxna gi'e jgari `line` to `#1948` toi
  ##   .i pa cmene cu kalri ja ganlo pa ni gapru
  ##   .i se ki'u bo da'i le valsi poi se cuxna cu muvdu ca lo nu ri se cuxna
  ##   .i va'o lo nu no ni gapru cu cenba kei ti tcidu no stuzi to `#1489` toi
  ##   .i ki'u bo pa nu tcidu cu rinka lo nu le skami cu ganra ca le nu samcu'a
  if flow.namedLate and line.isSome: lineHeld(line.get)


proc chosenTo(flow: Flow, key: Option[Key], word_pressed = -1) =
  ## `flow` cu ponse le cnino se cuxna po'u `key`
  ##   .i `word_pressed` cu du le valsi poi le prenu cu pencu ri to `wordClicked` toi
  ##   .i va'o lo nu le mlana ba katna le se ciska kei `cutNow` cu cmene lo linji ta'i le cnino ni
  ##       ganra
  ##   .i ki'u bo da'i lo cmene ta'i le pu ni ganra cu muvdu le valsi poi se cuxna
  ##   .i le papri cu tcidu le stuzi be le linji pu ro nu ciska to `lineWatched` toi
  (flow.clicked, flow.word_pressed) = (key, word_pressed)
  IS_LOOKED_UP = false
  let line = flow.lineWatched
  flow.sided
  flow.is_named_late = true
  if SIDE_SHOWN.cut == CUT_SHOWN: flow.namedHeld(line)
  placedLater()


proc closed(flow: Flow) =
  ## vimcu le se cuxna
  ##   .i se ki'u bo le mlana cu ganlo
  if flow.clicked.isNone and not IS_LOOKED_UP: return
  flow.chosenTo(none(Key))
  flow.highlighted(flow.hovered)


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


proc wordNode(view: View, word: int): JsObject =
  ## le dacti be le valsi `word` pe le ju'agri .a `null` va'o lo nu ri na se pixra
  view.elements[view.unitAt(word)].query(cstring("[data-w=\"" & $word & "\"]"))


proc wordFirst(key: Key): int =
  ## le pamoi valsi be le se cuxna
  if key.is_word: key.index else: key.view.model.bars[key.index].first


proc wordsIn(key: Key): Slice[int] =
  ## ro valsi pe pa pagbu
  if key.is_word: key.index .. key.index
  else: key.view.model.bars[key.index].first .. key.view.model.bars[key.index].last


proc wordClicked(flow: Flow): int =
  ## le valsi be `clicked` be'o poi le prenu cu catlu ke'a
  ##   .i ri du le valsi poi le prenu pu pencu le linji bu'u ke'a
  ##   .i ki'u bo le pamoi valsi be pa clani linji cu ka'e darno le se viska
  ##   .i da'i le papri cu muvdu lo nu jarco ri gi'e cliva le se pencu to `#1948` toi
  ##   .i va'o lo nu pa batke cu cuxna kei .a lo nu le selci'a pu cenba kei ri du le pamoi valsi
  let key = flow.clicked.get
  if flow.word_pressed in key.wordsIn: flow.word_pressed else: key.wordFirst


proc nodeClicked(flow: Flow): JsObject = flow.clicked.get.view.wordNode(flow.wordClicked)
  ## le dacti be `wordClicked` .a `null` va'o lo nu ri na se pixra


proc offsetClicked(flow: Flow): int =
  ## le stuzi pe `wordClicked` ne'i le selci'a
  let view = flow.clicked.get.view
  view.s + view.model.words[flow.wordClicked].s


proc isKeyed(): bool = DOCUMENT_PAGE.activeElement == byId("editor") and isThumbed()
  ## jdice lo du'u pa jbobatke cu ka'e gapru pa papri poi zvati pa drata papri


proc placeOpen(): Option[Place] =
  ## le kunti stuzi poi pa jbobatke pe pa fonxa cu gapru ke'a .a no da to `placeFree` toi
  ##   .i pa papri poi zvati pa drata papri cu cpacu no notci be le jbobatke gi'e smadi
  let view = sidebar.View(
    width: widthView(),
    height: heightView(),
    seen: (topVisual(), heightVisual()),
    scale: scaleVisual(),
    is_guessing: isKeyed(),
  )
  FITTING.grow(view)
  FITTING.placeFree(view)


proc viewTop(): float =
  ## le gapru be le se viska poi le jbobatke pe pa fonxa na gapru ke'a
  ##   .i va'o lo nu no jbobatke cu kalri kei le prenu ka'e pu barda pixra pa pagbu be le papri
  let place = placeOpen()
  if place.isSome: place.get.top else: topVisual()


proc viewBottom(): float =
  ## le dizlo be le se viska poi le jbobatke pe pa fonxa na gapru ke'a
  let place = placeOpen()
  if place.isSome: heightView() - place.get.foot else: topVisual() + heightVisual()


proc cornerRead(event: JsObject, is_start: bool) =
  ## tcidu le ni pa drata papri pu muvdu le papri ki'u pa jbobatke to `#1920` .e `readCorner` toi
  ##   .i ki'u bo le papri cu cpacu no notci be la'e di'u
  ##   .i ku'i ro nu pencu cu cusku re stuzi be le degji
  ##   .i pa stuzi cu srana le skami
  ##   .i le drata cu srana le papri
  ##   .i re degji cu rinka lo nu barda pixra gi'e cusku lo jitfa stuzi to `IS_PINCHED` toi
  if event.fingers > 1: IS_PINCHED = true
  elif is_start: IS_PINCHED = false
  if not IS_PINCHED: FITTING.readCorner(event.cornerAt, isKeyed())


proc viewFitted() =
  ## le se vasru be le mlana cu zvati le pagbu be le se viska be'o poi le jbobatke pe pa fonxa na
  ##     gapru ke'a
  ##   .i pa jbobatke poi kalri cu galfi `visualViewport` po'o gi'e na galfi le papri
  ##   .i le mlana cu clani le mulno se viska
  ##   .i ki'u bo le papri cu ka'e srera smadi lo stuzi be le jbobatke
  ##   .i pa nu barda pixra le papri ta'i lo degji cu galfi `visualViewport` ji'a
  ##   .i ca la'e di'u le mlana cu vasru no kunti stuzi gi'e muvdu kansa le papri
  let place = placeOpen().get((0.0, 0.0))
  BOTTOM_FITTED = heightView() - place.foot
  if place == PLACE_FITTED: return
  PLACE_FITTED = place
  # le mlana po'o cu ponse le re namcu
  #   .i ki'u bo da'i le skami cu jarco ro dacti be le papri za'u re'u
  let side = byId("side")
  side.styled("--view-top", cstring($place.top & "px"))
  side.styled("--view-foot", cstring($place.foot & "px"))


proc revealed(flow: Flow, is_still = false) =
  ## muvdu le papri lo nu le valsi poi se cuxna cu zvati lo gapru be le jbobatke pe pa fonxa
  ##   .i pa valsi poi se viska cu muvdu no da
  ##   .i ku'i le linji pe le gapru be le papri cu mipri ro valsi poi cnita ri
  let node = flow.nodeClicked
  if node.isNull: return
  let
    (top, bottom) = (node.rect.top.to(float), node.rect.bottom.to(float))
    head = DOCUMENT_PAGE.querySelector(".bar").rect.bottom.to(float)
    high = viewTop()
  if top >= max(high, head) and bottom <= viewBottom(): return
  let shift = scrollAbove(top - high, bottom - high, viewBottom() - high)
  if shift.isNone: return
  # le papri cu muvdu pu lo nu le jbobatke cu kalri
  #   .i ki'u bo da'i le bartu papri cu muvdu ri gi'e benji no notci to `cornerRead` toi
  IS_REVEALING = true
  scrolledBy(shift.get, is_still or isStill() or isKeyed())


proc chosenKept(flow: Flow) =
  ## ralte le gapru be le valsi poi se cuxna
  ##   .i ki'u bo le papri na ka'e tcidu le pu stuzi ba lo nu le ni ganra cu cenba
  TOP_CHOSEN = NaN
  if flow.clicked.isNone: return
  let node = flow.nodeClicked
  if not node.isNull: TOP_CHOSEN = node.rect.top.to(float)


proc reset(flow: Flow) =
  ## vimcu ro cmene .e ro tanxe pe lo linji ca lo nu le ni ganra be lo lerfu cu cenba
  ##   .i le se cuxna cu stali ki'u lo nu le karda cu stali
  inc flow.revision
  for view in flow.views:
    for label in view.labels: label.dropped
    view.labels.setLen 0
    for fill in view.fills: fill.dropped
    view.fills.setLen 0
    for u in 0..<view.units.len:
      view.is_built[u] = false
      for token in view.elements[u].tokensOf:
        for row, piece in token.shown.pieces:
          if not piece.isNil: token.shown.pieceDropped(row)
      view.rows_open[u].setLen 0
      view.rowsPlaced(u, view.elements[u])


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


proc selected*(a, f: int, is_early = false)


proc isCaretIn(node: JsObject): bool {.importjs: "(function(n) { var s = getSelection(); " &
    "return s.rangeCount > 0 && (n.contains(s.anchorNode) || n.contains(s.focusNode)); })(#)".}
  ## jdice lo du'u le cuxna cu cfari ja fanmo ne'i `node`


proc caretIn(node: JsObject): Option[(int, int, bool)] =
  ## le stuzi pe le cuxna va'o lo nu le cuxna cu cfari ja fanmo ne'i `node`
  if node.isCaretIn: selectionOffsets() else: none((int, int, bool))


proc caretKept(keep: Option[(int, int, bool)]) =
  ## punji le cuxna fi le stuzi `keep` ne'i le selci'a
  if keep.isNone: return
  let (a, f, is_early) = keep.get
  selected(a, f, is_early)


proc namesReset(view: View) =
  ## vimcu le selci'a be ro linji va'o lo nu ri ponse le pu bangu .a le pu klesi to `NAMES` toi
  ##   .i `labeled` cu ciska ri za'u re'u
  if view.names == NAMES: return
  let count = view.model.bars.len
  view.names = NAMES
  view.texts = initTexts(count)
  (view.is_rooted, view.is_always) = (newSeq[bool](count), newSeq[bool](count))
  view.is_named = newSeq[bool](count)
  view.always.setLen 0


proc labeled(view: View, u: int) =
  ## ciska le selci'a be ro linji pe ro tricu poi pa valsi pe le pagbu `u` cu pagbu ke'a
  ##   .i pa tricu cu se ciska pa roi po'o ca pa pixra to `labeledRoot` toi
  ##   .i se ki'u bo pa nu pixra cu ciska ro pagbu poi jibni le se viska po'o
  ##   .i ro linji poi ponse lo selci'a ca lo nu no da cu se cuxna cu se jmina `always`
  ##   .i ri se cmene ji'a to `is_named` toi
  view.namesReset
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
  result.unitSet(view, u)
  view.indented(u, result)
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


proc swappedStill(view: View, u: int, element: JsObject) =
  ## basti le dacti pe le pagbu `u` `element` poi le krasi be ke'a cu stali
  ##   .i ki'u bo pa valsi poi ca'o se ciska pu muvdu le krasi po'o to `startsMoved` toi
  element.start = view.elements[u].start
  view.swapped(u, element)


proc builtAhead(view: View, u: int): JsObject =
  ## zbasu le dacti be le pagbu `u` gi'e na jarco ri to `unitsLoaded` toi
  ##   .i ri ciska le selci'a be ro linji pe ro tricu pe le pagbu pu lo nu zbasu to `labeled` toi
  view.labeled(u)
  view.columns(u)


proc swappedIn(view: View, u: int, element: JsObject) =
  ## jarco le dacti `element` pe le pagbu `u` gi'e basti le dacti poi basti ri
  ##   .i le cuxna poi zvati le pagbu cu stali
  ##   .i le ni gapru be ro cmene cu se tcidu ca ti ki'u lo nu le cuxna be lo linji cu ka'e cenba
  let keep = view.elements[u].caretIn
  view.rowsBuilt(u, element)
  view.swappedStill(u, element)
  view.is_loaded[u] = true
  caretKept(keep)


proc rested(view: View, u: int) =
  ## fanta lo nu le skami cu ganra gi'a pixra le se vasru be le pagbu `u` to `reshaped` toi
  ##   .i le pagbu cu ponse le ni clani pe `heights`
  ##   .i ro dacti be ri cu stali
  ##   .i se ki'u bo `woken` cu zbasu no da
  let element = view.elements[u]
  element.restingSet(true)
  element.readiedSet(false)
  element.styled("height", cstring($view.heights[u] & "px"))
  element.toggled("rest", true)


proc woken(element: JsObject) =
  ## curmi lo nu le skami cu ganra gi'e pixra le se vasru be `element` to `rested` toi
  ##   .i ro tanxe .e ro cmene be ri cu denpa `shownUnits`
  if not element.isResting: return
  element.restingSet(false)
  element.readiedSet(false)
  element.unstyled("height")
  element.toggled("rest", false)
  element.toggled("free", false)


proc readied(flow: Flow, slot: Slot) =
  ## merli gi'e cmene le pagbu `slot` gi'e pixra ri no roi to `WORDS_READIED` toi
  ##   .i le skami cu ganra re roi ca ti ki'u lo nu le tanxe cu muvdu
  ##   .i ba bo le pagbu cu surla pu lo nu le skami cu pixra
  ##   .i se ki'u bo le bavla'i pixra cu pixra ri po'o
  ##   .i le surla cu ponse le cnino ni clani be vo'a
  ##   .i se ki'u bo ri muvdu no da ca lo nu ri sisti lo nu surla
  ##   .i da'i lo nu merli ri ze'a lo nu ri surla cu masno
  ##   .i ki'u bo ro nu tcidu pa stuzi ne'i pa surla cu cpedu lo nu le skami cu ganra
  let element = slot.view.elements[slot.u]
  element.woken
  flow.shownUnits(@[slot])
  slot.view.heights[slot.u] = element.rect.height.to(float)
  slot.view.rested(slot.u)
  element.readiedSet(true)
  flow.resting.add element


proc restingNow(flow: Flow, slots: seq[Slot]) =
  ## fanta lo nu le skami cu ganra gi'a pixra ro pagbu pe `slots` to `rested` toi
  ##   .i ro se vasru be ri cu se mipri ze'a lo nu lo jibni pagbu cu denpa to `restsFreed` toi
  for (view, u) in slots:
    view.rested(u)
    flow.resting.add view.elements[u]


proc restsFreed(flow: Flow) =
  ## fanmo le nu ro pagbu poi surla cu mipri le selci'a be vo'a to `reshaped` toi
  ##   .i ba bo le samtci cu jdice lo du'u ma kau se ganra
  ##   .i ro pagbu cu ponse pa klesi be vo'a to `#1489` toi
  ##   .i ki'u bo pa klesi be le mamta be ri da'i cu rinka lo nu le skami cu sisku ro dacti be ri
  for element in flow.resting:
    if element.isResting: element.toggled("free", true)
  flow.resting.setLen 0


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
  ##   .i ro tanxe .e ro cmene poi stali cu se cnino ne'i `filled`
  let
    element = view.elements[u]
    keep = element.caretIn
    olds = element.tokensOf
  element.woken
  view.labeled(u)
  let tokens = view.model.tokens(view.lookups.chains, view.units[u], view.insets[u], view.isLast(u))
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
  element.unitSet(view, u)
  element.start = view.units[u].s
  element.childrenSet(nodes)
  element.staleSet(false)
  element.tokensSet(tokens)
  view.afterMarked(u, element)
  view.indented(u, element)
  view.railed(u, element)
  view.rowsBuilt(u, element)
  (view.is_loaded[u], view.is_built[u]) = (true, false)
  caretKept(keep)


proc loaded(view: View, u: int) =
  ## pixra le pagbu `u` gi'e basti le dacti poi basti ri
  ##   .i le cuxna poi zvati le pagbu cu stali
  ##   .i pa pagbu poi se pixra gi'e surla cu sisti lo nu surla po'o
  if not view.is_loaded[u]: view.swappedIn(u, view.builtAhead(u))
  elif view.elements[u].isResting:
    view.elements[u].woken
    if view.elements[u].lookOf == lookNow(): discard view.rowsFitted(u)


var IS_COMPOSING = false  ## lo nu lo lerfu cu jorne cu ca'o fasnu


proc isTyped(view: View, u: int): bool =
  ## jdice lo du'u le dacti be le pagbu `u` cu vasru lo lerfu poi le gunka na pu tcidu ke'a
  ##   .i pa dacti poi cnino cu vasru le se tcidu po'o to `placeheld` toi
  ##   .i se ki'u bo le papri na vimcu le dacti be pa valsi poi ca'o se ciska
  ##   .i ca lo nu lo lerfu cu ca'o jorne kei le skami cu ciska le dacti gi'e na galfi `is_touched`
  (view.is_touched or IS_COMPOSING) and
      view.elements[u].textShown != view.model.text.slice(view.units[u].s, view.units[u].e)


proc isPlain(view: View, u: int): bool =
  ## jdice lo du'u le pagbu `u` cu ponse no pixra gi'e vasru le selci'a poi se tcidu
  ##   .i pa pagbu poi pa nu ciska cu galfi ke'a cu denpa le cnino se tcidu to `textPatched` toi
  let element = view.elements[u]
  if view.is_loaded[u] or element.isStale: return false
  element.textShown == view.model.text.slice(view.units[u].s, view.units[u].e)


proc isWaking(view: View, u: int): bool =
  ## jdice lo du'u le pagbu `u` cu se pixra gi'e surla to `rested` toi
  view.is_loaded[u] and view.elements[u].isResting


proc isUnlooked(view: View, u: int): bool =
  ## jdice lo du'u le pagbu `u` cu se pixra gi'e denpa le cnino se jarco to `relooked` toi
  view.is_loaded[u] and view.elements[u].lookOf != lookNow()


proc unloaded(slots: seq[Slot]) =
  ## vimcu le pixra be ro pagbu pe `slots` gi'e basti ri lo dacti poi vasru le selci'a be ri po'o
  ##   .i ro dacti cu ponse le ni clani poi `unitsLoaded` cu tcidu ke'a ca le romoi pixra
  ##   .i ki'u bo ti tcidu le stuzi be no pagbu gi'e na ganra
  ##   .i ro tanxe .e ro cmene pe ro pagbu cu se vimcu
  ##   .i le cuxna cu stali le stuzi be vo'a ne'i le selci'a
  var
    keep = none((int, int, bool))
    views: seq[View]
  for (view, u) in slots:
    if keep.isNone: keep = view.elements[u].caretIn
    if view notin views: views.add view
  for (view, u) in slots:
    (view.is_loaded[u], view.is_built[u]) = (false, false)
    view.rows_open[u].setLen 0
    view.swappedStill(u, view.placeheld(u))
  caretKept(keep)
  for view in views:
    let gone = slots.filterIt(it.view == view).mapIt(it.u).toHashSet
    view.fills.keepItIf(it.unit notin gone)
    view.labels.keepItIf(it.unit notin gone)


func views(slots: seq[Slot]): seq[View] =
  ## ro ju'agri pe `slots` pa roi
  for (view, _) in slots:
    if view notin result: result.add view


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
  let element = view.builtAhead(u)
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
  element.woken
  element.unitSet(view, u)
  element.start = view.units[u].s
  view.elements[u] = element
  (view.is_loaded[u], view.is_built[u]) = (false, false)
  view.rows_open[u].setLen 0


var  # lo nu pixra le linji poi denpa lo nu le nu ciska cu sisti
  IS_DRAW_PENDING = false
    ## pa nu pixra le linji cu denpa
    ##   .i `TEXT_CURRENT` cu cnino
    ##   .i ku'i le valsi .e le linji pe ro ju'agri poi `is_touched` cu tolcnino
  LINE_HELD: Line = (-1, false, NaN)  ## le linji poi le papri cu jgari ke'a to `lineHeld` toi
  CARET_HELD = -1  ## le stuzi be le korbi ca lo nu le papri cu cfari lo nu jgari
  IS_UNIT_SWAPPED = false
    ## le papri pu basti pa pagbu ca le ca pixra to `unitsLoaded` toi
    ##   .i ba bo le samtci cu ka'e muvdu le se viska lo nu le selci'a poi cnita cu stali
    ##   .i la'e di'u cu na nu da poi na du le papri cu muvdu le se viska to `caretReleased` toi
  SCROLL_HELD = 0.0  ## le stuzi pe le se viska ba le romoi nu jgari to `scrolledAt` toi
  TIME_HELD_END = 0.0
    ## le temci poi le papri cu sisti lo nu jgari le linji pe le korbi to `now` toi
    ##   .i pa nu danre pa batke .a pa nu muvdu le papri fi le prenu cu sisti ri
  CARET_TYPED = -1
    ## le stuzi be le korbi ba le romoi nu ciska pa lerfu pe pa valsi poi na mulno to `#1489D7` toi
    ##   .i li -1 va'o lo nu no valsi cu ca'o se ciska
    ##   .i ca lo nu pa valsi cu ca'o se ciska kei le papri cu cenba le selci'a po'o
    ##   .i pa kunti lerfu .a pa nu muvdu le korbi .a le cuxna fi lo bartu cu mulno le valsi
  IS_WORD_OWED = false
    ## pa pu mulno valsi cu denpa lo nu le linji be vo'a cu se pixra ze'a lo nu pa drata valsi cu
    ##     ca'o se ciska
    ##   .i pa nu ciska poi klama pu lo nu pixra cu rinka la'e di'u
    ##   .i se ki'u bo `paused` cu mulno le valsi poi ca'o se ciska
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


proc slotsChunk(chunk: JsObject): seq[Slot] =
  ## ro pagbu pe le girzu `chunk` ta'i le porsi to `WORDS_CHUNK` toi
  chunk.childrenOf.mapIt((view: it.viewOf, u: it.unitOf))


proc heightSummed(chunk: JsObject) =
  ## pa darno girzu cu ponse le sumji be le ni clani be ro pagbu be vo'a
  ##   .i ki'u bo le skami na merli ri pu lo nu ri klama le se viska
  ##   .i pa pagbu poi se pixra cu se merli
  ##   .i le ni clani cu se ciska fi `height`
  ##   .i ki'u bo `contain-intrinsic-size` na jitro pa girzu poi le skami pu pixra ke'a ca lo nu ri
  ##       darno
  if not chunk.hasClass("far"): return
  var height = 0.0
  for element in chunk.childrenOf:
    height += (if element.hasClass("off") or element.isResting:
        element.viewOf.heights[element.unitOf] else: element.rect.height.to(float))
  chunk.styled("height", cstring($height & "px"))


proc farSet(chunk: JsObject, is_far: bool) =
  ## curmi ja fanta lo nu le skami cu ganra gi'e pixra le girzu `chunk` to `WORDS_CHUNK` toi
  ##   .i pa jibni girzu cu ponse no ni clani poi le papri cu jdice ke'a
  chunk.toggled("far", is_far)
  chunk.styled("height", "")
  chunk.heightSummed


proc placeSeen(flow: Flow): (float, float, float) =
  ## le stuzi pe le se viska .e le ni clani be le se ciska .e le ni clani be le se viska
  ##   .i pa pagbu cu ka'e klama le se viska va'o lo nu pa ri cu cenba po'o
  (scrolledAt(), flow.box.rect.height.to(float), heightView())


func farLine(top, bottom, line: float): float =
  ## le ni darno be pa pagbu bei pa linji poi le gapru be ke'a cu zvati `line`
  ##   .i ri du li 0 va'o lo nu le pagbu cu vasru le linji
  let inside = line + DEPTH_LINE
  max(0.0, max(top - inside, inside - bottom))


proc lineReturned(line: Line)
proc viewFilled(flow: Flow, line: Option[Line])


proc relooked(flow: Flow, slots: seq[Slot], limit: float) =
  ## punji le cnino se jarco ro pagbu pe `slots` ta'i le porsi ze'a su'e `limit` to `#1489` toi
  ##   .i pa pagbu poi jgari le pu pixra cu cpacu pa cnino to `quoteTurned` toi
  ##   .i le pamoi cu cpacu ri ca ro nu gunka
  ##   .i ro drata cu jarco le pu se jarco ze'a lo nu ri denpa
  ##   .i se ki'u bo no pagbu cu kunti gi'a mipri le selci'a be vo'a
  ##   .i ro dacti be pa pagbu cu stali
  ##   .i ro pagbu cu cpacu pa cnino tanxe .e pa cnino cmene ki'u lo nu ro linji cu ka'e muvdu
  ##   .i le temci be le bavla'i pagbu cu se smadi fi le klani be lo valsi be ri
  ##   .i se ki'u bo pa barda pagbu cu denpa le bavla'i pixra
  ##   .i le skami cu ganra pa pagbu pu lo nu le papri cu smadi
  ##   .i ki'u bo ri da'i cu ganra ro pagbu ba le nu smadi gi'e cirko le temci
  ##   .i ku'i le skami na ganra va'o lo nu le temci ba'o mulno
  let start = now()
  var count = 0  # le klani be lo valsi be ro pagbu poi ba'o cenba
  for k, (view, u) in slots:
    let weight = view.units[u].weight
    if k > 0:
      let (prior, last) = slots[k - 1]
      template isOver: bool = (now() - start) * float(count + weight) > limit * float(count)
      if isOver: break
      discard prior.elements[last].rect
      if isOver: break
    count += weight
    # pa pagbu poi na pu se merli cu nitcu le mulno gunka va'o lo nu ri na surla
    if view.is_loaded[u] and view.elements[u].isColourless and
        (view.is_built[u] or view.elements[u].isResting):
      view.elements[u].recoloured
      continue
    view.elements[u].woken
    if not view.is_loaded[u]:
      # pa pagbu be pa se sitna cu jarco le pu tarmi ze'a lo nu denpa ti
      view.rebuilt(u)
      view.elements[u].looked
      flow.shownUnits(@[(view, u)])
      continue
    view.fills.keepItIf(it.unit != u)
    view.labels.keepItIf(it.unit != u)
    view.is_built[u] = false
    view.elements[u].looked
    view.labeled(u)
    # pa pu cmene cu cliva ji'a va'o lo nu no linji cu se cmene ta'i le cnino se jarco
    if not view.isTyped(u): flow.shownUnits(@[(view, u)], should_name = true)


func isSameSpelling(a, b: Option[Spelling]): bool =
  ## jdice lo du'u re datni cu cmene pa bridi ta'i le mintu tadji
  ##   .i le stuna'u be lo linji na se karbi ki'u lo nu ri cu cenba ca lo nu ro cmene cu stali
  if a.isNone or b.isNone: return a.isNone == b.isNone
  let (x, y) = (a.get, b.get)
  x.compact == y.compact and x.kind == y.kind and x.gloss == y.gloss and x.spoken == y.spoken and
      x.conversions == y.conversions and x.count == y.count and x.filled == y.filled and
      x.letters == y.letters and x.names.len == y.names.len and zip(x.names, y.names).allIt(
      it[0][0] == it[1][0] and it[0][1].isSome == it[1][1].isSome and it[0][2] == it[1][2])


func isNamedSame(view: View, unit: UnitNamed): bool =
  ## jdice lo du'u ro linji be `unit` cu ponse le pu selci'a be vo'a
  for n, bar in unit.bars:
    let bar_was = unit.bars_was[n]
    if view.texts.rest[bar] != unit.was.texts.rest[bar_was] or
        view.texts.chosen[bar] != unit.was.texts.chosen[bar_was] or
        view.texts.places[bar] != unit.was.texts.places[bar_was] or
        not isSameSpelling(view.texts.spellings[bar], unit.was.texts.spellings[bar_was]):
      return false
  true


proc unitsNamedAmiss(view: View): seq[bool] =
  ## jdice lo du'u ro pagbu cu vasru pa linji poi claxu le cmene be vo'a
  ##   .i ji'a pa linji ka'e ponse pa cmene poi na se djica
  ##   .i pa linji cu ponse pa cmene bu'u pa pagbu be vo'a po'o to `namedUnits` toi
  result = newSeq[bool](view.units.len)
  for fill in view.fills:
    let is_wanted = view.is_named[fill.bar] and view.lut_unit_by_bar[fill.bar] == fill.unit and
        view.lut_line_by_bar[fill.bar] == fill.line
    if is_wanted == fill.host.labelOf.isNil: result[fill.unit] = true


proc unnamedTaken(view: View): seq[int] =
  ## ro pagbu pe `unnamed` poi su'o linji be ke'a cu cpacu pa cnino selci'a
  ##   .i ro linji be ri cu cpacu le cnino selci'a be vo'a
  ##   .i ro drata cu stali gi'e na se cmene za'u re'u
  ##   .i ki'u bo so'i nu cenba pa jufra cu cenba no cmene ne'i lo drata jufra
  ##   .i ti ciska le selci'a be pa tricu va'o lo nu no drata pu ciska ri to `treesCounted` toi
  ##   .i mu'a pa jufra poi cfari ne'i pa prula'i pagbu cu cnino gi'e vasru lo linji be le pagbu
  ##   .i pa cmene ka'e cliva pu la'e di'u ca lo nu lo drata jufra pe le ju'agri cu se cmene
  if view.unnamed.len == 0: return
  for unit in view.unnamed: view.labeled(unit.u)
  let amiss = view.unitsNamedAmiss
  for unit in view.unnamed:
    if amiss[unit.u] or not view.isNamedSame(unit): result.add unit.u
  view.unnamed.setLen 0
  for u in result:
    for token in view.elements[u].tokensOf: token.tokenKeyed(view.texts)


proc unitsLoaded(flow: Flow)


proc quoteSeenTurned(flow: Flow): bool
proc quotesLater(flow: Flow)
proc loadAsked(flow: Flow)
proc loadLater(flow: Flow)


proc loadStepped(flow: Flow, line: Option[Line]) =
  ## pixra le pagbu poi traji lo ka jibni le se viska gi'e vimcu ro pagbu poi darno to `#1489` toi
  ##   .i le papri cu tcidu le stuzi be ro pagbu pe ro girzu poi jibni po'o
  ##   .i ki'u bo ro drata girzu cu fendi le nu ganra gi'e se tcidu no roi
  ##   .i le stuzi be ro pagbu cu se tcidu pa roi po'o pu ro nu ciska
  ##   .i ro pagbu poi se pixra cu ponse le ni clani poi se tcidu to `unloaded` toi
  ##   .i ki'u bo le papri cu ganra ro dacti pa roi po'o ca pa pixra to `#1457D4 a` toi
  ##   .i ca pa pixra le papri cu zbasu pa pagbu po'o gi'a jarco pa pagbu po'o
  ##   .i ti sutra pluta ca ro pixra poi pa pagbu cu denpa ca ke'a
  ##   .i pa darno pagbu poi jgari pa pu pixra cu se vimcu ji'a to `staled` toi
  ##   .i le temci cu zenba ta'i le klani be lo pagbu pe lo girzu poi jibni po'o
  ##   .i le liste be lo pagbu poi darno cu cnino
  (flow.raf_load, flow.timer_load, IS_UNIT_SWAPPED) = (0, 0, false)

  # pa girzu poi binxo lo ka darno cu vimcu ro pagbu be vo'a poi se pixra gi'e fendi le nu ganra
  #   .i le papri cu tcidu le ni clani be ro pagbu be ri pu lo nu ri fendi
  #   .i ki'u bo le papri cu ganra no se vasru be pa girzu poi fendi
  #   .i pa girzu poi binxo lo ka jibni cu sisti lo nu fendi
  var gone: seq[Slot]
  for chunk in flow.chunks_flipped:
    let c = chunk.attributeInt("data-c")
    if c >= flow.chunks.len or flow.chunks[c] != chunk or flow.is_chunk_near[c] or
        flow.is_whole: continue
    for (view, u) in chunk.slotsChunk:
      if not (view.is_loaded[u] or view.elements[u].isStale) or view.isTyped(u): continue
      view.heights[u] = view.elements[u].rect.height.to(float)
      gone.add (view, u)
  if gone.len > 0: gone.unloaded
  for chunk in flow.chunks_flipped:
    let c = chunk.attributeInt("data-c")
    if c < flow.chunks.len and flow.chunks[c] == chunk: chunk.farSet(not flow.is_chunk_near[c])
  flow.chunks_flipped.setLen 0

  # ze'a lo nu pa valsi cu ca'o se ciska kei ro pagbu poi ponse pa pixra cu stali to `#1489D7` toi
  #   .i ro pagbu poi se viska gi'e ponse no pixra cu se pixra po'o to `isPlain` toi
  #   .i ki'u bo pa lerfu ka'e xruti le se viska le korbi ba lo nu le prenu cu muvdu le papri
  #   .i va'o lo nu le papri .e le se ciska .e le se viska cu stali kei le papri cu tcidu le stuzi
  #       be no pagbu to `place_drawn` toi
  let place = flow.placeSeen
  if IS_DRAW_PENDING and flow.place_drawn == some(place):
    if gone.len > 0: flow.shownUnits(@[], gone.views)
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
  #   .i le pagbu be le korbi cu stali le dacti be vo'a ze'a lo nu lo lerfu cu ca'o jorne ne'i ri
  #   .i ki'u bo le skami cu ciska fi le pu dacti po'o
  #   .i se ki'u bo ro lerfu poi jorne cu se cirko va'o lo nu pa cnino dacti cu basti ri
  #   .i le papri cu pixra le pagbu ba lo nu le nu jorne cu mulno
  let
    (caret, ahead) = (unitCaret(), flow.ahead)
    is_held = now() < TIME_HELD_END
    far = gone.len
  var
    (found, next) = (none(Slot), none(Slot))
    (distance_least, distance_next) = (Inf, Inf)
    is_ahead_wanted = false
    waking: seq[Slot]  # ro pagbu poi surla gi'e se viska
    kept: seq[(float, Slot)]  # ro drata pagbu poi surla gi'e ponse le tanxe be vo'a
    looks: seq[(float, Slot)]  # ro pagbu poi se viska gi'e denpa le cnino se jarco
  for c in 0..<flow.chunks.len:
    if not flow.is_chunk_near[c]: continue
    for (view, u) in flow.chunks[c].slotsChunk:
      let
        element = view.elements[u]
        r = element.rect
        (top, bottom) = (r.top.to(float), r.bottom.to(float))
      if view.is_loaded[u] or element.isStale:
        view.heights[u] = bottom - top
        if not flow.is_whole and (bottom < -height * float(SCREENS_KEPT) or
            top > height * float(1 + SCREENS_KEPT)) and not view.isTyped(u):
          gone.add (view, u)
          continue
      let
        is_waking = view.isWaking(u)
        is_unlooked = view.isUnlooked(u)
      if (is_unlooked or (flow.is_looked and element.isStale and not IS_COMPOSING and
          not IS_DRAW_PENDING)) and bottom > 0 and top < height:
        looks.add (farLine(top, bottom, LINE_HELD.top), (view, u))
        if not is_unlooked: continue
      if is_waking:
        if bottom > 0 and top < height:
          waking.add (view, u)
          continue
      elif is_unlooked:
        if bottom > 0 and top < height: continue
      elif view.is_loaded[u] or (IS_COMPOSING and element == caret): continue
      if bottom <= -height * float(SCREENS_LOADED) or top >= height * float(1 + SCREENS_LOADED):
        continue
      if IS_DRAW_PENDING and (bottom <= 0 or top >= height or not view.isPlain(u)): continue
      if ahead.isSome and ahead.get.view == view and ahead.get.u == u: is_ahead_wanted = true
      var distance = if bottom <= 0: 1 - bottom elif top >= height: 1 + top - height else: 0.0
      if distance == 0 and element == caret: distance = -1
      elif distance == 0 and is_held:
        distance = -1 / (2 + farLine(top, bottom, LINE_HELD.top))
      if is_waking and view.is_built[u] and not is_unlooked: kept.add (distance, (view, u))
      if distance < distance_least:
        (next, distance_next) = (found, distance_least)
        (found, distance_least) = (some((view: view, u: u)), distance)
      elif distance < distance_next: (next, distance_next) = (some((view: view, u: u)), distance)

  # le papri cu vimcu ro pagbu poi darno gi'e pixra le pagbu poi traji lo ka jibni po'o
  #   .i ji'a le papri cu vimcu le dacti poi pu se zbasu
  #   .i ki'u bo pa dacti be pa pagbu poi no pixra cu nitcu ke'a cu se jarco no roi
  if gone.len > far: gone[far..^1].unloaded
  if gone.len > 0: flow.shownUnits(@[], gone.views)

  # pa ju'agri poi se viska gi'e denpa le cnino tarmi be lo se sitna cu cpacu ri pu ro drata
  #     to `quotesTurned` toi
  if flow.is_turning and not IS_COMPOSING and flow.quoteSeenTurned:
    let held = if is_held and not IS_REVEALING: some(LINE_HELD) else: none(Line)
    if held.isSome: lineHeld(held.get)
    elif line.isSome: line.get.lineReturned
    flow.viewFilled(held)
    flow.loadLater
    return

  # ro pagbu poi surla gi'e se viska cu sisti lo nu surla ca le ca pixra
  #   .i pa pagbu poi surla gi'e traji lo ka jibni cu go'i va'o lo nu no pagbu poi se viska cu surla
  #   .i ki'u bo le nu sisti cu zbasu no dacti
  #   .i ji'a ro pagbu poi lo linji be ke'a na cenba cu go'i to `isSteady` toi
  #   .i le traji jibni be ri cu pamoi
  #   .i `WORDS_WOKEN` cu jdice le romoi
  #   .i ki'u bo le papri cu merli no ri
  if waking.len == 0 and looks.len == 0 and found.isSome and
      found.get.view.isWaking(found.get.u) and not found.get.view.isUnlooked(found.get.u):
    waking.add found.get
    if found.get.view.is_built[found.get.u]:
      kept.sort(proc(a, b: (float, Slot)): int = cmp(a[0], b[0]))
      var words = found.get.view.units[found.get.u].weight
      for (_, slot) in kept:
        if slot == found.get: continue
        words += slot.view.units[slot.u].weight
        if words > WORDS_WOKEN: break
        waking.add slot

  # pa barda pagbu cu se merli ca le ca pixra gi'e sisti lo nu surla ca le bavla'i
  if waking.len == 1 and found.isSome and waking[0] == found.get and not flow.isBarless:
    let (view, u) = waking[0]
    if not view.is_built[u] and view.units[u].weight > WORDS_READIED:
      flow.readied(waking[0])
      flow.loadLater
      return

  # pa pagbu poi denpa le cnino se jarco cu jarco le pu se jarco to `relooked` toi
  var named: seq[Slot]
  for slot in waking:
    let
      element = slot.view.elements[slot.u]
      is_readied = element.isReadied
    # le skari po'o cu na cedra pa pagbu gi'e se ki'u bo na fanta lo nu ri se merli gi'e se cmene
    if element.isColourless: element.recoloured
    slot.view.loaded(slot.u)
    if not (is_readied or slot.view.isUnlooked(slot.u)): named.add slot
  waking.keepItIf(not it.view.isUnlooked(it.u))
  if waking.len > 0:
    if named.len > 0: flow.shownUnits(named)
    flow.loadLater
    return

  # ro pagbu poi se viska cu cpacu le cnino se jarco pu lo nu pa cnino pagbu cu se pixra
  #   .i le pagbu poi traji lo ka jibni le linji poi se jgari cu pamoi
  if looks.len == 0 and found.isSome and found.get.view.isUnlooked(found.get.u):
    looks.add (0.0, found.get)
  if looks.len > 0:
    looks.sort(proc(a, b: (float, Slot)): int = cmp(a[0], b[0]))
    flow.relooked(looks.mapIt(it[1]), MS_LOOKED_FRAME)

    # ro pagbu poi binxo lo se viska cu sisti lo nu surla ca le ca gunka
    #   .i se ki'u bo no pagbu cu kunti ca le ca pixra
    let held = if is_held and not IS_REVEALING: some(LINE_HELD) else: none(Line)
    if held.isSome: lineHeld(held.get)
    elif line.isSome: line.get.lineReturned
    flow.viewFilled(held)
    flow.loadLater
    return
  flow.ahead = none(tuple[view: View, u: int, element: JsObject, revision: int])
  if found.isNone:
    # ro linji pe lo pagbu poi stali cu cpacu le cnino cmene be vo'a ba lo nu no da denpa
    #   .i ki'u bo la'e di'u da'i cu rinka lo nu le pixra be le nu ciska cu masno
    for view in flow.views:
      let units = view.unnamedTaken
      if units.len == 0: continue
      flow.shownUnits(units.mapIt((view: view, u: it)))
      flow.loadLater
      return
    flow.is_looked = flow.is_turning
    flow.restsFreed
    flow.quotesLater
    flow.place_drawn = some(place)
    if IS_HEIGHT_HELD:
      heightFreed()
      if is_held and not IS_REVEALING: lineHeld(LINE_HELD)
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
  template aheadBuilt(slot: Slot) =
    ## zbasu le dacti be `slot` gi'e jgari ri ze'a pa pixra
    flow.ahead = some((view: slot.view, u: slot.u, element: slot.view.builtAhead(slot.u),
        revision: flow.revision))
  if is_ahead_wanted and ahead.get.revision == flow.revision:
    let shown = (view: ahead.get.view, u: ahead.get.u)
    shown.view.swappedIn(shown.u, ahead.get.element)
    IS_UNIT_SWAPPED = true
    flow.shownUnits(@[shown])
    let built = if found.get != shown: found else: next
    if built.isSome: aheadBuilt(built.get)
  elif found.get.view.isPatchable(found.get.u):
    found.get.view.patched(found.get.u)
    IS_UNIT_SWAPPED = true
    flow.shownUnits(@[found.get])
  else: aheadBuilt(found.get)
  flow.loadLater


proc unitsLoaded(flow: Flow) =
  ## pixra pa pagbu to `loadStepped` toi gi'e jgari le linji poi le prenu cu catlu ke'a
  ##   .i ba lo nu cuxna pa se jarco kei pa pagbu poi gapru le linji cu cenba le ni clani be vo'a
  ##   .i pa drata nu danre cu sisti lo nu jgari pu lo nu ro ri cu cenba to `TIME_HELD_END` toi
  ##   .i se ki'u bo ti cu xruti le linji ca ro pixra ze'a la'e di'u to `is_looked` toi
  let line = if not flow.is_looked or IS_REVEALING or now() < TIME_HELD_END: none(Line)
    else: flow.lineWatched
  flow.loadStepped(line)
  if line.isSome: line.get.lineReturned


proc loadDropped(flow: Flow) =
  ## rivbi le nu `unitsLoaded` cu gunka
  unframed(flow.raf_load)
  unlater(flow.timer_load)
  (flow.raf_load, flow.timer_load) = (0, 0)


proc loadAsked(flow: Flow) =
  ## cpedu lo nu `unitsLoaded` cu pixra lo pagbu ca le bavla'i pixra
  ##   .i pa nu cpedu po'o cu denpa ca pa pixra
  ##   .i pa nu muvdu le papri cu pilno ti ki'u lo nu le skami cu pixra ca le mintu pixra
  if flow.raf_load == 0 and flow.timer_load == 0:
    flow.raf_load = framed(Work.Loading, proc() = flow.unitsLoaded)


proc loadSoon(flow: Flow) =
  ## cpedu lo nu `unitsLoaded` cu gunka ca le bavla'i nu gunka
  flow.loadDropped
  flow.timer_load = later(Work.Loading, proc() = flow.unitsLoaded, 0)


proc loadLater(flow: Flow) =
  ## cpedu lo nu `unitsLoaded` cu gunka ba le bavla'i pixra to `#1489` toi
  ##   .i le nu gunka na cmima le nu pixra
  ##   .i ki'u bo le skami cu pixra ze'a `3–4 ms` gi'e da'i jmina le temci be le papri
  ##   .i le papri cu gunka ze'a `3–5 ms` ne'i `headless Chromium` de'i `2027-01-02`
  ##   .i da'i va'o lo nu le papri cu gunka ca le pixra kei ri cu temci lo zmadu be `8.33 ms`
  ##   .i ca lo nu denpa kei le samtci cu ka'e spuda pa nu danre
  flow.loadDropped
  flow.raf_load = framed(Work.Loading, proc() = flow.loadSoon)


proc chunked(c: int): JsObject =
  ## pa kunti girzu poi stuna'u `c`
  result = spanned("div", "chunk")
  result.attribute("data-c", cstring($c))


proc chunkSplit(flow: Flow, c: int) =
  ## fendi le girzu `c` lo girzu poi le klani be lo valsi pe ke'a cu na zmadu `WORDS_CHUNK`
  ##   .i ti fendi le girzu va'o lo nu le klani be lo valsi pe ri cu zmadu `2 * WORDS_CHUNK` po'o
  ##   .i ki'u bo pa nu tcidu cu fendi no girzu
  ##   .i ro girzu cu vasru su'o pagbu ki'u lo nu `viewShown` cu tcidu le pamoi be ri
  ##   .i ji'a pa pagbu poi vasru lo valsi poi zmadu `WORDS_CHUNK` cu zvati pa girzu
  ##   .i ro cnino girzu cu ponse le ni darno be le girzu `c`
  ##   .i pa cnino darno girzu cu ponse le ni clani be ro pagbu be ri to `heightSummed` toi
  let slots = flow.chunks[c].slotsChunk
  var words = 0
  for (view, u) in slots: words += view.units[u].weight
  if slots.len < 2 or words <= 2 * WORDS_CHUNK: return

  # ro pagbu poi na zvati le pamoi girzu cu klama pa cnino girzu poi zvati ba ri
  var
    made: seq[JsObject]
    (words_chunk, last) = (0, flow.chunks[c])
  for (view, u) in slots:
    if words_chunk > 0 and words_chunk + view.units[u].weight > WORDS_CHUNK:
      made.add chunked(c + 1 + made.len)
      last.followed made[^1]
      (last, words_chunk) = (made[^1], 0)
    words_chunk += view.units[u].weight
    if made.len == 0: continue
    made[^1].append view.elements[u]

  # ro cnino girzu cu se jitro gi'e ponse le ni darno be le girzu `c`
  #   .i ro girzu poi zvati ba ri cu ponse lo cnino stuna'u
  let is_near = flow.is_chunk_near[c]
  for k, chunk in made:
    flow.chunks.insert(chunk, c + 1 + k)
    flow.is_chunk_near.insert(is_near, c + 1 + k)
    chunk.toggled("far", not is_near)
    chunk.heightSummed
    flow.watcher.watched(chunk)
  for k in c + 1 + made.len ..< flow.chunks.len:
    flow.chunks[k].attribute("data-c", cstring($k))


proc chunksPruned(flow: Flow) =
  ## vimcu ro girzu poi vasru no pagbu gi'e cenba le stuna'u be ro drata girzu
  ##   .i pa nu cenba pa ju'agri cu ka'e vimcu ro pagbu pe pa girzu to `spliced` toi
  var kept = 0
  for c in 0..<flow.chunks.len:
    let chunk = flow.chunks[c]
    if chunk.childElementCount.to(int) == 0:
      flow.watcher.unwatched(chunk)
      chunk.removed
      continue
    if kept != c: chunk.attribute("data-c", cstring($kept))
    (flow.chunks[kept], flow.is_chunk_near[kept]) = (chunk, flow.is_chunk_near[c])
    inc kept
  flow.chunks.setLen kept
  flow.is_chunk_near.setLen kept


func isSameReading(a, b: Word): bool


func isOpener(word: Word): bool = word.gloss == "I" or word.gloss == "NIhO"
  ## jdice lo du'u le valsi cu cfari pa cnino jufra
func isSameWord(a: Word, base_a: int, b: Word, base_b: int): bool


func indices[T](items: openArray[T], unit: Unit): Slice[int] =
  ## le stuna'u be ro cmima pe `items` poi cfari bu'u pa valsi pe le pagbu `unit` to `units` toi
  ##   .i ro linji .e ro stuzi .e ro brivla pe `converted` cu se porsi ta'i le pamoi valsi be vo'a
  ##   .i pa linji cu ka'e pagbu re pagbu mu'u pa se sitna poi vasru re jufra to `barsAcross` toi
  ##   .i pa linji poi go'i cu cmima le pamoi pagbu po'o
  if unit.last < unit.first: return 0 ..< 0
  let first = items.lowerBound(unit.first, (item, at) => cmp(item.first, at))
  first ..< items.lowerBound(unit.last + 1, (item, at) => cmp(item.first, at))


func isSameAt(a: int, unit_a: Unit, b: int, unit_b: Unit): bool =
  ## jdice lo du'u re valsi cu zvati le mintu stuzi ne'i re pagbu
  ##   .i ji'a re valsi poi bavla'i re pagbu .a re valsi poi lidne re pagbu cu mintu
  a - unit_a.first == b - unit_b.first or (a > unit_a.last and b > unit_b.last) or
      (a < unit_a.first and b < unit_b.first)


func isSameLook(a: BarView, unit_a: Unit, b: BarView, unit_b: Unit): bool =
  ## jdice lo du'u re linji cu mintu le ka se viska ne'i re pagbu
  a.category == b.category and a.height == b.height and a.depth == b.depth and
      a.rule == b.rule and isSameAt(a.last, unit_a, b.last, unit_b)


func isSameBar(a: BarView, unit_a: Unit, bar_a: int, across_a: seq[int], b: BarView,
    unit_b: Unit, bar_b: int, across_b: seq[int]): bool =
  ## jdice lo du'u re linji cu mintu va'o le pamoi valsi .e le pamoi linji be le pagbu be ri
  ##   .i `across` cu vasru ro linji poi cfari pu le pagbu to `barsAcross` toi
  ##   .i ki'u bo pa nu cenba pa prula'i pagbu cu muvdu ro linji pe le pagbu po'o
  if not isSameLook(a, unit_a, b, unit_b) or a.first - unit_a.first != b.first - unit_b.first or
      (a.parent < 0) != (b.parent < 0): return false
  let at = across_a.find(a.parent)
  a.parent < 0 or (if at >= 0: at == across_b.find(b.parent)
    else: a.parent - bar_a == b.parent - bar_b)


func isSamePlace(a: PlaceView, unit_a: Unit, b: PlaceView, unit_b: Unit): bool =
  ## jdice lo du'u re stuzi cu mintu va'o le pamoi valsi be le pagbu be ri
  template isSame(field: untyped): bool = isSameAt(a.field, unit_a, b.field, unit_b)
    ## jdice lo du'u le re valsi pe `field` cu zvati le mintu stuzi
  isSame(first) and isSame(last) and isSame(head) and isSame(unit_first) and
      isSame(unit_last) and a.place == b.place and a.position == b.position and
      a.basis == b.basis and a.name == b.name


func isSameConverted(a: ConvertedView, word_a: int, b: ConvertedView, word_b: int): bool =
  ## jdice lo du'u re brivla pe `converted` cu mintu va'o le pamoi valsi be le pagbu be ri
  a.first - word_a == b.first - word_b and a.head - word_a == b.head - word_b and
      a.conversions == b.conversions


func isReadSame(was: Model, unit_was: Unit, model: Model, unit: Unit,
    across_was: seq[int] = @[], across: seq[int] = @[]): bool =
  ## jdice lo du'u le se tcidu be le valsi pe `unit_was` pe `was` cu du le se tcidu be `unit`
  ##   .i re porsi be lo valsi cu ponse le mintu se tcidu .e le mintu linji
  ##   .i ji'a re porsi cu ponse le mintu stuzi be lo sumti .e le mintu brivla pe `converted`
  ##   .i ro stuna'u cu se jdice va'o le pamoi valsi .e le pamoi linji be le porsi
  ##   .i se ki'u bo ti tcidu ro da pe le se tcidu poi `labeledRoot` cu tcidu ke'a
  ##   .i ti na karbi lo stuzi be lo valsi
  ##   .i `across` cu vasru ro linji poi cfari pu `unit` to `barsAcross` toi
  ##   .i ti sutra pluta ba ro kunti lerfu gi'e zbasu no dacti
  ##   .i le temci cu zenba ta'i le klani be lo valsi .e lo linji pe `unit`
  if unit.last - unit.first != unit_was.last - unit_was.first: return false
  for r in 0 .. unit.last - unit.first:
    if not isSameReading(was.words[unit_was.first + r], model.words[unit.first + r]): return false
  let (bars_was, bars) = (was.bars.indices(unit_was), model.bars.indices(unit))
  if bars.len != bars_was.len or across.len != across_was.len: return false
  for r in 0 ..< bars.len:
    if not isSameBar(was.bars[bars_was.a + r], unit_was, bars_was.a, across_was,
        model.bars[bars.a + r], unit, bars.a, across): return false
  for r in 0 ..< across.len:
    if not isSameLook(was.bars[across_was[r]], unit_was, model.bars[across[r]], unit): return false
  let (places_was, places) = (was.places.indices(unit_was), model.places.indices(unit))
  if places.len != places_was.len: return false
  for r in 0 ..< places.len:
    if not isSamePlace(was.places[places_was.a + r], unit_was, model.places[places.a + r],
        unit): return false
  let (converted_was, converted) = (was.converted.indices(unit_was),
      model.converted.indices(unit))
  if converted.len != converted_was.len: return false
  for r in 0 ..< converted.len:
    if not isSameConverted(was.converted[converted_was.a + r], unit_was.first,
        model.converted[converted.a + r], unit.first): return false
  true


func barsAcross(view: View, u: int): seq[int] =
  ## ro linji poi cfari pu le pagbu `u` gi'e vasru lo valsi be ri ku'o ta'i le ni gapru
  ##   .i mu'a pa se sitna poi vasru so'o jufra cu pagbu ro pagbu pe ro jufra
  ##   .i ro ri cu vasru le pamoi valsi be le pagbu
  let first = view.units[u].first
  if view.units[u].last < first: return
  for bar in view.lookups.chains[first]:
    if view.model.bars[bar].first < first: result.add bar


func isInsetSame(was, inset: Inset): bool =
  ## jdice lo du'u re pagbu cu cfari le mintu stuzi gi'e ponse le mintu linji poi jibni le zunle
  ##   .i le stuna'u be ro linji cu ka'e na mintu
  template seen(inset: Inset): untyped =
    ## ro datni poi galfi le ka se viska be le pixra
    (inset.steps, inset.px, inset.rails.mapIt((it.category, it.steps, it.px, it.turn)))
  was.seen == inset.seen


proc isDrawnSame(was: View, i: int, view: View, j: int): bool =
  ## jdice lo du'u le pixra be le pagbu `i` pe `was` cu du le pixra be le pagbu `j` pe `view`
  ##     to `spliced` .e `#1489` toi
  ##   .i re pagbu cu ponse le mintu selci'a .e le mintu valsi .e le mintu linji .e le mintu stuzi
  ##       be lo nu le gerna cu sisti
  ##   .i ji'a re pagbu cu ponse le mintu stuzi be lo sumti .e le mintu brivla pe `converted`
  ##   .i ji'a re pagbu cu ponse le mintu stuzi .e le mintu linji poi jibni le zunle to `Inset` toi
  ##   .i se ki'u bo ti .e `isReadSame` cu tcidu ro da pe le se tcidu poi `columns` .e
  ##       `labeledRoot` cu tcidu ke'a
  ##   .i ki'u bo le selci'a be ro linji be re pagbu cu mintu
  ##   .i ku'i `columns` cu tcidu ji'a `OPENED` .e le klesi pe le se ciska
  ##   .i ti na tcidu `OPENED` ki'u lo nu `carded` cu galfi ro dacti be ro valsi poi mintu
  ##   .i ti na tcidu le klesi ki'u lo nu ro pagbu cu ralte le se jarco be vo'a to `lookOf` toi
  ##   .i ji'a ti na karbi lo cmene be lo linji ki'u lo nu `textsCarried` cu karbi ri
  template old: untyped = was.units[i]
  template unit: untyped = view.units[j]
  if was.isLast(i) != view.isLast(j) or not isInsetSame(was.insets[i], view.insets[j]) or
      was.model.is_placed != view.model.is_placed or
      unit.last - unit.first != old.last - old.first or
      was.model.text.slice(old.s, old.e) != view.model.text.slice(unit.s, unit.e): return false
  if was.model.stopSeen(old) != view.model.stopSeen(unit): return false
  if unit.last < unit.first: return true
  for r in 0 .. unit.last - unit.first:
    if not isSameWord(was.model.words[old.first + r], old.s,
        view.model.words[unit.first + r], unit.s): return false
  isReadSame(was.model, old, view.model, unit, was.barsAcross(i), view.barsAcross(j))


func trees(model: Model, unit: Unit): seq[Unit] =
  ## le porsi be lo valsi pe ro tricu poi cfari ne'i le pagbu `unit`
  ##   .i pa tricu cu du ro linji poi pa linji poi na se vasru cu vasru ke'a
  for bar in model.bars.indices(unit):
    if model.bars[bar].parent < 0:
      result.add Unit(first: model.bars[bar].first, last: model.bars[bar].last)


func opened(model: Model, unit: Unit): Unit =
  ## le porsi pe `unit` .e ro valsi poi lidne `unit` ne'i le jufra to `sentenceFrom` toi
  ##   .i le krinu cu du lo nu le cmene be pa bridi cu jarco le klesi be le jufra
  ##   .i mu'a `question` cu cmene pa bridi pe pa jufra poi vasru zo xu
  Unit(first: model.sentenceFrom(unit.first), last: unit.last)


func treesKept(was: Model, unit_was: Unit, model: Model, unit: Unit): seq[(int, int)] =
  ## le pu stuna'u .e le cnino stuna'u be ro linji pe ro tricu poi na cenba to `spliced` toi
  ##   .i ro tricu poi lidne le cenba .e ro tricu poi le cenba cu lidne ke'a cu mapti pa pu tricu
  ##   .i pa linji poi pagbu re porsi be lo valsi cu ka'e se jmina re roi
  let (olds, news) = (was.trees(unit_was), model.trees(unit))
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


func tally(model: Model): Tally =
  ## lo se kancu be le se tcidu be pa ju'agri
  result.problems = model.problems
  for i in 0..<model.words.len:
    if model.words[i].isOpener: inc result.openers
    if Group(model.words[i].group) == Group.Refused: inc result.refused


proc initView(model: Model, s: int): View =
  ## pa ju'agri poi cfari bu'u `s` ne'i le selci'a zi'e poi no pagbu be ke'a cu se pixra
  ##   .i `model` na se fukpi to `VII.1` toi
  ##   .i se ki'u bo ri na ka'e cmene pa se rapli ki'u lo nu le samtci pe `JS` cu ciska ro se rapli
  ##       pa dacti
  ##   .i va'o lo nu le prenu cu mipri le linji poi jibni le zunle be lo se sitna kei no se sitna cu
  ##       darno ri to `quoted` toi
  let
    found = model.quotes
    quotes = if IS_QUOTE_APART: found else: @[]
    lookups = model.indexed
    units = model.units(quotes)
    insets = model.unitsInset(lookups.chains, units, quotes)
    (count, bars) = (units.len, model.bars.len)
  inc MOVES
  result = View(at: -1, s: s, moves: MOVES, nif: "", lookups: lookups,
      insets: insets, lut_unit_by_rail: model.unitsRailed(units, insets),
      is_quoting: found.len > 0, is_quote_apart: IS_QUOTE_APART,
      tally: model.tally, texts: initTexts(bars), names: NAMES,
      is_rooted: newSeq[bool](bars), is_always: newSeq[bool](bars), is_named: newSeq[bool](bars),
      lut_label_by_bar: initPlaces(), units: units, elements: newSeq[JsObject](count),
      heights: newSeq[float](count), is_loaded: newSeq[bool](count),
      is_built: newSeq[bool](count), steady: newSeqWith(count, STEADY_NONE),
      lut_unit_by_bar: newSeqWith(bars, -1),
      lut_line_by_bar: newSeqWith(bars, -1), lut_slot_by_bar: newSeqWith(bars, -1),
      rows_open: newSeq[seq[bool]](count))
  result.toJs.model = model.toJs


proc quoteTurned(was: View): View =
  ## le ju'agri `was` poi cpacu le tarmi poi `IS_QUOTE_APART` cu cuxna ke'a to `quotesTurned` toi
  ##   .i le se tcidu cu stali
  ##   .i se ki'u bo ro linji cu stali lo ka ponse le selci'a be vo'a
  ##   .i da'i va'o lo nu ro linji cu se ciska za'u re'u kei pa ju'agri cu cpedu `2 ms`
  ##   .i `texts` na se fukpi to `initView` .e `VII.1` toi
  ##   .i ki'u bo `was` ba zi se vimcu gi'e ciska no da
  result = initView(was.model, was.s)
  if was.names != NAMES: return
  result.toJs.texts = was.toJs.texts
  (result.is_rooted, result.always) = (was.is_rooted, was.always)


proc ranked(flow: Flow) =
  ## ro ju'agri cu ponse le stuna'u be vo'a ne'i `flow.views`
  for k, view in flow.views: (view.at, view.is_last) = (k, k == flow.views.high)


proc textsCarried(view, was: View, bars: seq[(int, int)], is_carried: var seq[bool]) =
  ## ro linji pe `bars` cu cpacu le selci'a be pa linji pe `was`
  ##   .i `bars` cu vasru le pu stuna'u .e le cnino stuna'u be ro linji pe pa tricu poi na cenba
  ##   .i pa linji poi le tricu be ke'a na pu se ciska cu cpacu no da to `labeled` toi
  ##   .i pa linji cu cpacu pa roi po'o ki'u lo nu pa tricu mu'u pa se sitna cu ka'e pagbu re pagbu
  if was.names != view.names: return
  for (bar_was, bar) in bars:
    if is_carried[bar] or not was.is_rooted[was.lookups.lut_root_by_bar[bar_was]]: continue
    is_carried[bar] = true
    if view.model.bars[bar].parent < 0: view.is_rooted[bar] = true
    view.texts.rest[bar] = was.texts.rest[bar_was]
    view.texts.chosen[bar] = was.texts.chosen[bar_was]
    view.texts.places[bar] = was.texts.places[bar_was]
    view.texts.spellings[bar] = was.texts.spellings[bar_was]
    if was.is_always[bar_was]: view.always.add bar
    if view.texts.spellings[bar].isNone or bar == bar_was: continue
    for name in view.texts.spellings[bar].get.names.mitems:
      if name[1].isSome: name[1] = some(name[1].get + bar - bar_was)


proc treesCounted(view: View, is_carried: seq[bool]) =
  ## pa tricu poi su'o linji be ke'a na cpacu le pu selci'a be vo'a cu denpa `labeled`
  ##   .i ki'u bo `labeled` cu ciska ro linji be pa tricu ca le mintu temci
  ##   .i mu'a pa nu cenba pa jufra ne'i pa se sitna cu cenba pa pagbu be le tricu po'o
  ##   .i ro pagbu poi ro tricu be ke'a cu stali na nitcu lo cnino cmene
  for bar, is_kept in is_carried:
    if not is_kept: view.is_rooted[view.lookups.lut_root_by_bar[bar]] = false
  view.always.keepItIf(view.is_rooted[view.lookups.lut_root_by_bar[it]])


proc isNamedAlike(was, view: View): bool {.importjs: "(#.texts === #.texts)".}
  ## jdice lo du'u re ju'agri cu ponse pa liste be lo cmene be ro linji to `quoteTurned` toi


proc carried(view: View, j: int, shown: UnitShown, is_carried: var seq[bool]) =
  ## le pagbu `j` cu cpacu le pixra be `shown` .e ro tanxe .e ro cmene .e ro selci'a be ri
  ##     to `isDrawnSame` toi
  ##   .i ku'i le stuna'u be ro valsi .e ro linji be ri cu cnino
  ##   .i ro linji poi cfari pu le pagbu cu ka'e cenba le stuna'u be vo'a ta'i lo drata namcu
  ##       to `barsAcross` toi
  let
    (was, i) = (shown.view, shown.u)
    element = was.elements[i]
    bars_was = was.model.bars.indices(was.units[i])
    bars = view.model.bars.indices(view.units[j])
    (across_was, across) = (was.barsAcross(i), view.barsAcross(j))
    shift_word = view.units[j].first - was.units[i].first
  proc toBar(bar: int): int =
    ## le cnino stuna'u be le linji poi pu se stuna'u `bar`
    let at = across_was.find(bar)
    if at >= 0: across[at] else: bar + bars.a - bars_was.a
  element.unitSet(view, j)
  element.start = view.units[j].s
  if shift_word != 0 or bars.a != bars_was.a or across != across_was:
    element.renumbered(shift_word, toBar)
  view.afterMarked(j, element)
  view.elements[j] = element
  (view.is_loaded[j], view.is_built[j], view.steady[j]) = (true, was.is_built[i], was.steady[i])
  view.rows_open[j] = was.rows_open[i]
  if not isNamedAlike(was, view):
    view.textsCarried(was, was.model.treesKept(was.units[i], view.model, view.units[j]), is_carried)
  let barred = toSeq(bars_was) & across_was
  for bar_was in barred:
    if was.lut_unit_by_bar[bar_was] != i: continue
    let bar = bar_was.toBar
    (view.lut_unit_by_bar[bar], view.lut_line_by_bar[bar]) = (j, was.lut_line_by_bar[bar_was])
    view.bars_placed.add bar
  for fill in shown.fills:
    (fill.bar, fill.unit) = (fill.bar.toBar, j)
    view.fills.add fill
  for label in shown.labels:
    (label.bar, label.unit) = (label.bar.toBar, j)
    view.labels.add label
  # pa pagbu poi denpa ca'o le prula'i nu cenba cu jarco le selci'a pe lo drata prula'i ju'agri
  var named: UnitNamed = (j, barred.map(toBar), was, barred)
  for unit in was.unnamed:
    if unit.u == i: (named.was, named.bars_was) = (unit.was, unit.bars_was)
  view.unnamed.add named


proc unitsShown(flow: Flow, k, size: int): seq[UnitShown] =
  ## ro pagbu be le ju'agri `k` ta'i le stuzi be vo'a ne'i le ca selci'a poi `size` cu clani ke'a
  ##   .i le stuzi be ri cu se tcidu ne'i le dacti be ri ki'u lo nu pa nu ciska cu muvdu ri
  ##       to `startsMoved` toi
  let
    view = flow.views[k]
    ending = if k < flow.views.high: flow.views[k + 1].s else: size
  for u, element in view.elements:
    let is_drawn = not element.hasClass("off")
    result.add UnitShown(view: view, u: u, s: view.s + element.start.to(int),
        e: if u < view.elements.high: view.s + view.elements[u + 1].start.to(int) else: ending,
        is_drawn: is_drawn,
        height: if is_drawn: element.rect.height.to(float) else: view.heights[u])
  for fill in view.fills: result[fill.unit].fills.add fill
  for label in view.labels: result[label.unit].labels.add label


proc keyKept(key: Option[Key], splice: Splice): Option[Key] =
  ## le cuxna ba lo nu basti lo ju'agri ta'i `splice`
  ##   .i pa cuxna poi zvati pa ju'agri poi se basti cu stali va'o lo nu no valsi .e no linji be le
  ##       ju'agri cu cenba to `isReadSame` toi
  ##   .i ki'u bo pa kunti lerfu cu ka'e cenba le stuzi be ro valsi po'o
  ##   .i va'o ro drata nu cenba le cuxna cu se vimcu
  if key.isNone or key.get.view.at notin splice.a ..< splice.b: return key
  if splice.views.len != splice.b - splice.a: return none(Key)
  let (was, view) = (key.get.view, splice.views[key.get.view.at - splice.a])
  template whole(model: Model): Unit = Unit(first: 0, last: model.words.high)
    ## pa pagbu poi vasru ro valsi be pa ju'agri
  if not isReadSame(was.model, was.model.whole, view.model, view.model.whole): return none(Key)
  some(Key(view: view, is_word: key.get.is_word, index: key.get.index))


proc structuresGiven(views, olds: seq[View]) =
  ## `views` cu cpacu ro tricu .e ro linji be fi `NIF` be'o pe `olds` to `#1489` toi
  ##   .i ki'u bo le papri cu jarco le pu tricu ze'a lo nu le gunka cu zbasu le cnino
  ##   .i ji'a le tricu cu stali bu'u le stuzi poi le prenu cu muvdu le tricu fi ke'a
  ##   .i pa ju'agri poi le selci'a be ke'a cu mintu cu cpacu ji'a le ni barda
  let count = min(views.len, olds.len)
  var (first, last) = (0, 0)  # le klani be lo mintu ju'agri ta'i le krasi .e le fanmo
  while first < count and views[first].model.text == olds[first].model.text: inc first
  while last < count - first and
      views[views.high - last].model.text == olds[olds.high - last].model.text: inc last
  for k in 0..<count:
    let
      is_last = k >= count - last
      view = views[if is_last: views.len - count + k else: k]
      old = olds[if is_last: olds.len - count + k else: k]
    (view.tree, view.line) = (old.tree, old.line)
    (old.tree, old.line) = (TreeShown(nil), LineShown(nil))
    if not view.tree.isNil and k >= first and not is_last: view.tree.is_sized = false


proc spliced(flow: Flow, splices: seq[Splice], size: int, is_now: bool) =
  ## basti lo ju'agri pe le pixra lo cnino ju'agri ta'i ro cmima be `splices` to `#1489D10 b` toi
  ##   .i ro drata ju'agri cu stali le dacti .e le linji .e le cmene .e le liste be vo'a
  ##   .i `size` cu ni clani le ca selci'a
  ##   .i se ki'u bo le temci cu zenba ta'i le klani be ro pagbu pe ro ju'agri poi se basti po'o
  ##   .i pa cnino pagbu poi mintu le stuzi be pa pu pagbu cu jgari le pu pixra to `staled` toi
  ##   .i ku'i pa cnino pagbu poi le pixra be ke'a cu du le pu pixra cu stali le pu pixra gi'e se
  ##       pixra no roi to `isDrawnSame` toi
  ##   .i pa cnino pagbu poi se viska gi'e basti pa pu pixra cu se pixra ca le ca pixra
  ##   .i ro drata cnino pagbu cu na se pixra
  ##   .i va'o lo nu `is_now` jetnu kei ro cnino pagbu poi jgari pa pu pixra cu se pixra ca ti ji'a
  ##   .i ba bo `unitsLoaded` cu pixra ro pagbu poi jibni le se viska ca lo bavla'i pixra
  ##   .i pa cuxna poi zvati pa ju'agri poi se basti cu stali ja se vimcu to `keyKept` toi
  if splices.len == 0: return

  # le ni clani .e le cuxna pe ro pagbu poi se basti cu se tcidu pu ro nu ciska
  #   .i ki'u bo le papri cu ganra pa roi po'o
  #   .i pa pagbu poi no pixra cu ka'e vasru le korbi to `#1561` toi
  let keep_whole = selectionOffsets()
  var
    olds = newSeq[seq[UnitShown]](splices.len)
    is_caret_within = false
  for n in 0..<splices.len:
    for k in splices[n].a ..< splices[n].b:
      let first = olds[n].len
      olds[n].add flow.unitsShown(k, size)
      for i in first..<olds[n].len:
        if flow.views[k].elements[i - first].isCaretIn: is_caret_within = true

  # pa cuxna poi klama pu le romoi nu cenba cu na stali le ju'agri poi se basti to `#1657` toi
  #   .i ki'u bo pa liste poi ganlo cu punji le korbi le se cuxna to `returned` toi
  #   .i ca la'e di'u le korbi cu cliva le stuzi be lo nu le prenu cu ciska
  #   .i ji'a pa valsi poi le pevycpu cu zvati ke'a cu na stali ki'u lo nu le karda be ri cu se
  #       zbasu za'u re'u ca ro kunti lerfu
  let clicked_before = flow.clicked
  for splice in splices: flow.clicked = flow.clicked.keyKept(splice)
  let is_click_moved = flow.clicked != clicked_before
  if is_click_moved and flow.edits_clicked != EDITS: flow.clicked = none(Key)

  # ro cnino ju'agri cu zvati `flow.views` pu lo nu jgari pa pixra ki'u lo nu `isLast` cu tcidu ri
  for n in countdown(splices.high, 0):
    let (a, count) = (splices[n].a, splices[n].b - splices[n].a)
    for k in a ..< a + count: flow.views[k].at = -1
    splices[n].views.structuresGiven(flow.views[a ..< a + count])
    flow.views.splicedOver(a, count, splices[n].views)
  flow.ranked
  inc flow.revision
  if flow.hovered.isSome and flow.hovered.get.view.at < 0: flow.hovered = none(Key)
  STACK.keepItIf(it.view.at >= 0)

  # pa cnino pagbu poi ponse le stuzi be pa pu pagbu poi se pixra cu jgari le pu dacti
  #     to `staled` .e `#1489D7` toi
  #   .i ki'u bo le skami cu jarco no dacti poi vasru le selci'a po'o ca lo nu pixra
  #   .i ro drata cnino pagbu cu se basti lo dacti poi na se pixra to `placeheld` toi
  #   .i pa pu dacti poi se jgari cu stali bu'u le stuzi be vo'a
  #   .i ro drata cnino pagbu cu zvati ba le pagbu poi lidne ke'a
  #   .i ku'i le pamoi cu zvati pu le pamoi be lo pu pagbu
  #   .i ku'i ro linji pe pa tricu poi na cenba cu stali le selci'a be vo'a to `treesKept` toi
  var
    placed: seq[Slot]  # ro pagbu poi basti pa pu pixra
    torn: seq[Slot]  # ro pagbu poi le dacti be ke'a na vasru le mulno selci'a to `isTextWhole` toi
    stale: seq[Slot]  # ro drata pagbu poi jgari pa pu pixra
    changed: seq[JsObject]  # ro girzu poi vasru pa cnino pagbu gi'a te vimcu pa pagbu
  let caret = unitCaret()
  for n in 0..<splices.len:
    # le ni clani be lo cnino pagbu cu se jdice le klani be lo valsi be ri .e le ni clani be lo pu
    #     pagbu pe pa valsi
    #   .i le ni clani be lo pu pagbu cu na mapti va'o lo nu so'i valsi na pu se tcidu
    #       to `HEIGHT_WORD` toi
    #   .i ki'u bo pa selci'a poi ponse no linji cu cmalu lo ka clani
    #   .i pa ju'agri poi na pu se tcidu gi'e darno cu stali le ni clani be vo'a
    #   .i ki'u bo pa nu tcidu ro ju'agri cu muvdu no drata pagbu
    let
      weight = splices[n].views.mapIt(it.units.mapIt(it.weight).foldl(a + b, 0)).foldl(a + b, 0)
      units_old = olds[n].mapIt(it.view.units[it.u])
      count_read = units_old.mapIt(it.last - it.first + 1).foldl(a + b, 0)
      height = olds[n].mapIt(it.height).foldl(a + b, 0.0)
      height_read = olds[n].filterIt(it.view.units[it.u].last >= it.view.units[it.u].first).mapIt(
        it.height).foldl(a + b, 0.0)
      is_any_drawn = olds[n].anyIt(it.is_drawn)
      height_word = if count_read == 0 and not is_any_drawn: height / float(max(1, weight))
        elif 2 * count_read < weight: HEIGHT_WORD
        else: height_read / float(count_read)
    var (before, at) = (JsObject(nil), 0)
    for view in splices[n].views:
      var is_carried = view.lookups.lut_root_by_bar.mapIt(view.is_rooted[it])
      for j in 0..<view.units.len:
        let (s, e) = (view.s + view.units[j].s, view.s + view.units[j].e)
        view.heights[j] = height_word * float(view.units[j].weight)
        while at < olds[n].len and (olds[n][at].s < s or
            (olds[n][at].s == s and olds[n][at].e < e)): inc at
        template old: untyped = olds[n][at]
        let is_same = at < olds[n].len and old.s == s and old.e == e
        if is_same and not old.is_drawn and
            old.view.elements[old.u].textShown == view.model.text.slice(view.units[j].s,
            view.units[j].e):
          # pa pagbu poi na se pixra gi'e na cenba cu stali le dacti be vo'a
          #   .i le pagbu be le korbi cu ka'e se viska
          #   .i se ki'u bo ri se pixra ca le ca gunka
          let element = old.view.elements[old.u]
          (old.is_kept, view.heights[j]) = (true, old.height)
          element.unitSet(view, j)
          element.start = view.units[j].s
          view.elements[j] = element
          if element == caret: placed.add (view, j)
          inc at
        elif is_same and old.is_drawn:
          let
            (was, i) = (old.view, old.u)
            element = was.elements[i]
          old.is_kept = true
          view.heights[j] = old.height
          if was.is_loaded[i] and was.isDrawnSame(i, view, j) and
              element.isIntact(view.units[j]):
            view.carried(j, old, is_carried)
          else:
            if view.units[j].last >= view.units[j].first and
                was.units[i].last >= was.units[i].first and not isNamedAlike(was, view):
              view.textsCarried(was, was.model.treesKept(was.units[i], view.model, view.units[j]),
                  is_carried)
            view.staled(j, element)
            if element.isTextWhole(view.units[j]): stale.add (view, j)
            else: torn.add (view, j)
          inc at
        else:
          view.elements[j] = view.placeheld(j)
          if is_any_drawn: placed.add (view, j)
          if not before.isNil: before.followed(view.elements[j])
          else: olds[n][0].view.elements[olds[n][0].u].placedBefore(view.elements[j])
        before = view.elements[j]
        changed.add before.parentNode
      view.treesCounted(is_carried)
      view.namesRebuilt
    for old in olds[n]:
      let element = old.view.elements[old.u]
      if not old.is_kept:
        changed.add element.parentNode
        element.removed
  flow.chunksPruned

  # pa girzu poi binxo lo ka vasru so'i valsi cu se fendi to `chunkSplit` toi
  #   .i le romoi girzu cu se fendi pa moi
  #   .i ki'u bo le stuna'u be ro drata girzu poi se fendi cu stali
  #   .i pa darno girzu cu cenba le ni clani ji'a to `heightSummed` toi
  var touched = changed.filterIt(it.childElementCount.to(int) > 0).mapIt(it.attributeInt("data-c"))
  touched.sort(Descending)
  for n, c in touched:
    if n > 0 and c == touched[n - 1]: continue
    flow.chunkSplit(c)
    flow.chunks[c].heightSummed
  if is_caret_within: caretKept(keep_whole)

  # ro cnino pagbu poi se viska gi'e basti pa pu pixra cu se pixra ca le ca pixra to `#1489D7` toi
  #   .i ki'u bo le skami cu jarco no dacti poi vasru le selci'a po'o ca lo nu pixra
  #   .i ro pagbu poi jgari pa pu dacti cu denpa `unitsLoaded` ki'u lo nu ri na kunti
  #   .i le papri cu tcidu le stuzi be ro pagbu pu lo nu pixra ri
  #   .i ki'u bo le skami cu ganra ro dacti pa roi po'o
  #   .i pa pagbu poi le dacti be ke'a na vasru le mulno selci'a cu se pixra ca le ca gunka
  #       to `mended` toi
  #   .i le korbi cu klama le stuzi be vo'a ba lo nu ro dacti cu vasru le mulno selci'a
  #   .i pa pagbu poi zvati pa darno girzu cu cenba le ni clani be le girzu
  let height = heightView()
  var shown: seq[Slot]
  for (view, j) in placed:
    let r = view.elements[j].rect
    if r.bottom.to(float) > 0 and r.top.to(float) < height: shown.add (view, j)
  for (view, j) in shown: view.loaded(j)
  if is_now: torn.add stale
  for (view, j) in torn:
    if view.mended(j): shown.add (view, j)
  if torn.len > 0 and is_caret_within: caretKept(keep_whole)
  if shown.len > 0: flow.shownUnits(shown)
  for (view, j) in shown: view.elements[j].parentNode.heightSummed
  if is_click_moved and flow.clicked.isSome and not flow.isBarless:
    discard flow.namedReached(flow.clicked)

  # ro pagbu poi jgari pa pu dacti gi'a jibni le se viska cu se pixra to `unitsLoaded` toi
  #   .i le papri cu pixra pa ri po'o ca ro pixra
  #   .i ki'u bo pa nu ciska cu na rinka lo nu pa pagbu poi se viska cu claxu lo linji ca pa pixra
  #   .i le pamoi be ri cu se pixra ca le bavla'i pixra
  #   .i ki'u bo le gunka be pa kunti lerfu cu pixra no pagbu poi jgari to `#1489` toi
  #   .i le se jdima cu du lo nu le valsi cu se skari ba pa pixra
  #   .i ku'i le selci'a be lo linji pe le pagbu be le korbi cu se ciska ca le ca gunka
  #   .i ki'u bo la'e di'u cu pencu no dacti gi'e da'i masno gasnu le bavla'i pixra
  for (view, j) in stale:
    if view.elements[j] == caret: view.labeled(j)
  flow.loadAsked

  # le karda .e le tricu cu jarco le ca cuxna
  flow.highlighted(if flow.hovered.isSome: flow.hovered else: flow.clicked)


proc observed(target: JsObject, handler: proc()): JsObject
    {.importjs:
  "(window.ResizeObserver ? (function(o) { o.observe(#); return o; " &
  "})(new ResizeObserver(#)) : null)".}
  ## jitro `handler` ca lo nu le ni ganra be `target` cu cenba
proc unobserved(observer: JsObject) {.importjs: "(function(o) { if (o) o.disconnect(); })(#)".}
  ## sisti lo nu jitro


proc renamed(flow: Flow) =
  ## vimcu ro cmene gi'e punji ro cmene poi jibni le se viska
  flow.reset
  flow.namedAnew


proc stepped(flow: Flow, width: float): bool =
  ## cuxna le ni pa kunti stuzi pe le krasi be pa linji cu ganra to `#2311` toi
  ##   .i ri du pa mulno klani be `px`
  ##   .i se ki'u bo so'u nu cenba le ni ganra cu muvdu ro jufra
  ##   .i ti cusku lo du'u ri cenba
  ##   .i la zbalermorna cu ponse lo ganra zmadu kunti stuzi .e lo barda zmadu lerfu
  ##   .i se ki'u bo ro lertai cu ponse pa namcu be vo'a
  var steps: Steps
  for script, step in steps.mpairs:
    step = clamp(int(round(width * SHARE_STEP[script])), STEP_LEAST[script], STEP_MOST[script])
  result = steps != flow.steps
  if not result: return
  flow.steps = steps
  flow.box.styled("--step-latin", cstring($steps[Script.Latin] & "px"))
  flow.box.styled("--step-zbalermorna", cstring($steps[Script.Zbalermorna] & "px"))
  flow.box.styled("--steps-wrapped", cstring($STEPS_WRAPPED))


proc isSteady(view: View, u: int, width: float, is_stepped: bool): bool =
  ## jdice lo du'u ro valsi pe le pagbu `u` cu stali le stuzi be vo'a va'o lo nu le ni ganra be le
  ##     se ciska cu du `width` to `widthsSteady` toi
  ##   .i `is_stepped` cu cusku lo du'u le ni pa kunti stuzi cu ganra cu cenba to `stepped` toi
  ##   .i ca la'e di'u pa jufra poi cfari le zunle gi'e du pa linji po'o cu stali
  view.is_built[u] and not view.isUnlooked(u) and view.steady[u].least <= width - 0.5 and
      view.steady[u].most > width + 0.5 and
      (not is_stepped or (view.steady[u].is_lone and view.insets[u].steps == 0 and
      view.insets[u].rails.len == 0))


proc refitted(flow: Flow) =
  ## punji ro tanxe .e ro cmene le cnino stuzi be ri ba lo nu le ni ganra be le selci'a cu cenba
  ##   .i ro tanxe .e ro cmene cu jgari le dacti be vo'a to `filled` toi
  ##   .i ki'u bo le stuzi be ro pagbu be pa valsi va'o le valsi cu na cenba
  ##   .i pa pagbu poi le linji be ke'a cu na cenba cu stali gi'e na se merli to `isSteady` toi
  inc flow.revision
  let
    rect = flow.box.rect
    (left, width) = (rect.left.to(float), rect.width.to(float))
    shift = left - flow.left
  (flow.left, flow.width) = (left, int(width))
  let is_stepped = flow.stepped(width)
  for view in flow.views:
    var is_steady = newSeq[bool](view.units.len)
    for u in 0..<view.units.len:
      is_steady[u] = view.isSteady(u, width, is_stepped)
      if not is_steady[u]: view.is_built[u] = false
    view.fills.keepItIf(is_steady[it.unit])
    for fill in view.fills: fill.left += shift
    # pa cmene pe pa pagbu poi surla cu cliva ki'u lo nu le cuxna ka'e cenba pu lo nu ri se pixra
    for label in view.labels:
      if not is_steady[label.unit] and view.elements[label.unit].isResting: label.dropped
    view.labels.keepItIf(is_steady[it.unit])
  flow.namedAnew


proc firstSeen(nodes: seq[JsObject]): int =
  ## le pamoi dacti pe `nodes` poi le cnita be ke'a cu zvati le se viska .a le romoi dacti
  ##   .i `nodes` cu porsi ta'i le stuzi be ro dacti ne'i le papri
  ##   .i ri tcidu le stuzi be no pagbu pe pa darno girzu va'o lo nu ri sisku le girzu pu le pagbu
  var (a, b) = (0, nodes.high)
  while a < b:
    let middle = (a + b) div 2
    if nodes[middle].rect.bottom.to(float) > 0: b = middle else: a = middle + 1
  a


proc flowed(host: JsObject, views: seq[View], kept: Flow, is_same: bool): Flow =
  ## pixra ro ju'agri pe `views` ne'i `host` gi'e jitro lo nu le prenu cu cuxna
  ##   .i le papri cu pixra ro pagbu poi jibni le se viska po'o to `#1277` toi
  ##   .i pa pagbu poi darno cu se basti pa dacti poi vasru le selci'a be ri po'o
  ##   .i pa pagbu cu ponse le ni clani be pa pagbu pe `kept` poi ponse le mintu selci'a
  ##   .i se ki'u bo pa nu cenba pa valsi cu muvdu no drata pagbu
  ##   .i va'o lo nu `is_same` cu jetnu kei `kept` cu pixra le mintu selci'a
  let flow = Flow(box: spanned("div", "flow named anim"), views: views)
  IS_LOOKED_UP = false
  # le ni ganra be le se ciska cu cenba pu lo nu le papri cu tcidu lo stuzi
  #   .i pa cnino selci'a cu denpa no nu katna ki'u lo nu ro linji be ri cu cnino ji'a
  flow.carded(none(Key))
  flow.cutNow
  flow.asided
  discard flow.stepped(host.rect.width.to(float))
  flow.ranked
  var slots: seq[Slot]
  for view in flow.views:
    for u in 0..<view.units.len: slots.add (view, u)
  template weight(slot: Slot): int = slot.view.units[slot.u].weight
  template element(slot: Slot): JsObject = slot.view.elements[slot.u]

  # pa pagbu poi le selci'a be ke'a na cenba cu ponse le ni clani pe le pu pixra
  #   .i se ki'u bo pa nu danre pa batke cu muvdu no drata pagbu
  #   .i `initHeights` cu ckiku ta'i `JavaScript` to `#1457D1` toi
  #   .i se ki'u bo no selci'a cu se fukpi fi `Nim`
  #   .i no lerfu cu se ckiku ta'i `Nim`
  #   .i ji'a le pamoi pagbu poi se viska cu ralte le stuzi be vo'a
  #   .i ki'u bo ro pagbu poi mintu le selci'a be ri cu cenba le ni clani ca pa pixra
  #   .i se ki'u bo da'i ro stuzi poi se kancu le krasi be le selci'a cu srera
  #   .i pa pagbu poi na pu se pixra cu ka'e go'i ji'a ba lo nu le prenu cu muvdu le papri
  var
    is_guessed = newSeq[bool](slots.len)
    seen = none((int, float))  # le krasi be le pamoi pagbu poi se viska ku'o .e le gapru be ri
  let heights = initHeights()
  if not kept.isNil:
    for view in kept.views:
      for u in 0..<view.units.len:
        let text = view.model.text.slice(view.units[u].s, view.units[u].e)
        if not view.is_loaded[u]:
          heights.heightSet(text, view.heights[u])
          continue
        heights.heightSet(text, view.elements[u].rect.height.to(float))
    if is_same and kept.chunks.len > 0:
      let
        units = kept.chunks[kept.chunks.firstSeen].childrenOf
        element = units[units.firstSeen]
        (view, u) = (element.viewOf, element.unitOf)
      seen = some((view.s + view.units[u].s, element.rect.top.to(float)))
  for k, slot in slots:
    let
      (view, u) = slot
      height = heights.heightKept(view.model.text.slice(view.units[u].s, view.units[u].e))
    is_guessed[k] = height.isUndefined
    view.heights[u] = if is_guessed[k]: HEIGHT_WORD * float(slot.weight) else: height.to(float)

  # le papri cu pixra ro pagbu poi zvati le se viska .e le jibni be ri to `SCREENS_LOADED` toi
  #   .i ro drata pagbu cu se basti pa dacti poi vasru le selci'a be ri po'o
  #   .i ro pagbu poi jibni cu se ciska pu lo nu pixra ki'u lo nu le cmene cu galfi le ni gapru
  template topFirst(): float =
    ## le gapru be le pamoi pagbu
    var top = if seen.isSome: seen.get[1] else: host.rect.top.to(float)
    if seen.isSome:
      for (view, u) in slots:
        if view.s + view.units[u].s >= seen.get[0]: break
        top -= view.heights[u]
    top
  let height_view = heightView()
  var
    top = topFirst()
    is_near = newSeq[bool](slots.len)
  for k, (view, u) in slots:
    is_near[k] = top + view.heights[u] > -height_view * SCREENS_FIRST and
        top < height_view * (1 + SCREENS_FIRST)
    if is_near[k]: view.labeled(u)
    top += view.heights[u]
  var (starts, words_chunk) = (newSeq[int](), 0)  # le pamoi pagbu .e le klani be lo valsi
  for k, (view, u) in slots:
    view.elements[u] = if is_near[k]: view.columns(u) else: view.placeheld(u)
    if is_near[k]: view.rowsBuilt(u, view.elements[u])
    view.is_loaded[u] = is_near[k]
    let weight = view.units[u].weight
    if starts.len == 0 or words_chunk + weight > WORDS_CHUNK:
      flow.chunks.add chunked(flow.chunks.len)
      flow.box.append flow.chunks[^1]
      starts.add k
      words_chunk = 0
    words_chunk += weight
    flow.chunks[^1].append view.elements[u]
  flow.is_chunk_near = newSeq[bool](flow.chunks.len)
  host.replaced flow.box

  # le ni clani be ro cnino pagbu poi darno cu se jdice le ni clani be ro valsi poi se pixra
  var (words, height) = (0, 0.0)
  for k, slot in slots:
    if not is_near[k] or not is_guessed[k]: continue
    words += slot.weight
    height += slot.element.rect.height.to(float)
  if words > 0:
    for k, (view, u) in slots:
      if is_near[k] or not is_guessed[k]: continue
      view.heights[u] = height / float(words) * float(view.units[u].weight)
      view.elements[u].styled("height", cstring($view.heights[u] & "px"))

  # pa girzu poi darno le se viska pe `SCREENS_KEPT` cu fendi le nu ganra .e le nu pixra
  #   .i le ni clani be ri cu du le ni clani be ro pagbu be ri to `farSet` toi
  var top_chunk = topFirst()
  for c in 0..<flow.chunks.len:
    var height = 0.0
    for k in starts[c] ..< (if c < starts.high: starts[c + 1] else: slots.len):
      height += (if is_near[k]: slots[k].element.rect.height.to(float)
        else: slots[k].view.heights[slots[k].u])
    flow.is_chunk_near[c] = top_chunk + height > -height_view * float(SCREENS_KEPT) and
        top_chunk < height_view * float(1 + SCREENS_KEPT)
    if not flow.is_chunk_near[c]:
      flow.chunks[c].styled("height", cstring($height & "px"))
      flow.chunks[c].toggled("far", true)
    top_chunk += height

  # le papri cu jitro ro girzu po'o gi'e jitro no pagbu to `WORDS_CHUNK` toi
  #   .i pa girzu poi klama le se viska pe `SCREENS_KEPT` cu binxo lo ka jibni
  #   .i ba bo `unitsLoaded` cu pixra ro pagbu be ri poi jibni le se viska pe `SCREENS_LOADED`
  #   .i ji'a ri vimcu ro pagbu poi darno
  #   .i pa girzu poi binxo lo ka darno cu vimcu ro pagbu be vo'a poi se pixra to `unitsLoaded` toi
  #   .i ki'u bo pa nu muvdu le papri poi zmadu `SCREENS_KEPT` cu vimcu ro pagbu poi darno
  #   .i ti ciska le ni jibni po'o gi'e galfi no dacti
  #   .i le ni gapru po'o cu jdice ki'u lo nu pa ganra valsi cu muvdu le girzu fi le zunle
  flow.watcher = intersections(proc(entries: JsObject) =
    let reach = heightView() * float(SCREENS_KEPT)
    for entry in entries.to(seq[JsObject]):
      let c = entry.target.attributeInt("data-c")
      if c >= flow.chunks.len or entry.target != flow.chunks[c]: continue
      let
        r = entry.boundingClientRect
        is_near = entry.isIntersecting.to(bool) or (r.bottom.to(float) > -reach and
            r.top.to(float) < heightView() + reach)
      if is_near == flow.is_chunk_near[c]: continue
      flow.is_chunk_near[c] = is_near
      flow.place_drawn = none((float, float, float))
      flow.chunks_flipped.add flow.chunks[c]
    flow.loadAsked, cstring($(100 * SCREENS_KEPT) & "% 0px"))
  for chunk in flow.chunks: flow.watcher.watched(chunk)
  # pa nu fasnu poi le pevycpu cu stali bu'u ke'a cu cenba no da ca lo nu le papri cu muvdu kei .a
  #     lo nu le prenu cu ciska
  #   .i ku'i pa nu muvdu le pevycpu cu cuxna le valsi
  proc pointed(event: JsObject) =
    let node = event.chosenNode
    if node.isNull: return
    let key = some(node.toKey)
    if key == flow.hovered: return
    flow.hovered = key
    flow.highlighted(key)
  flow.box.listened("pointerover", Work.Pointing, proc(event: JsObject) =
    if event.isTouch: return
    let is_held = IS_SCROLLED or IS_QUIET
    if event.tracked or not is_held: event.pointed)
  flow.box.listened("pointermove", Work.Pointing, proc(event: JsObject) =
    if event.isTouch: return
    let is_held = IS_SCROLLED or IS_QUIET
    if event.tracked and is_held: event.pointed)
  flow.box.listened("pointerleave", Work.Pointing, proc(event: JsObject) =
    if event.isTouch: return
    flow.hovered = none(Key)
    flow.highlighted(flow.clicked))
  flow.box.listened("click", Work.Pointing, proc(event: JsObject) =
    let node = event.chosenNode
    if node.isNull: return
    let
      key = some(node.toKey)
      column = node.closest(".col")  # `null` va'o lo nu pa linji cu jibni le zunle to `Rail` toi
      word = if column.isNull: column else: column.query("[data-w]")
      word_pressed = if word.isNull: -1 else: word.attributeInt("data-w")
    STACK.setLen 0
    flow.edits_clicked = EDITS
    flow.chosenTo(if key == flow.clicked: none(Key) else: key, word_pressed)
    flow.highlighted(if flow.hovered.isSome: flow.hovered else: flow.clicked)
    # le papri cu na muvdu ne'i lo barda skami ki'u lo nu le prenu cu ka'e catlu le tricu
    if flow.clicked.isSome and isNarrow(): flow.revealed)
  flow.width = int(flow.box.rect.width.to(float))
  flow.left = flow.box.rect.left.to(float)
  # le cmene cu se pixra ca le bavla'i nu pixra
  #   .i ki'u bo le nu jitro cu cenba no ni ganra gi'e na rinka pa srera pe `ResizeObserver`
  flow.observer = flow.box.observed(proc() =
    unframed(flow.raf_width)
    flow.raf_width = framed(Work.Drawing, proc() =
      let width = int(flow.box.rect.width.to(float))
      if width != flow.width: flow.refitted))
  flow.namedAnew
  flow



#[ ni'o ni'o ni'o le stuzi be lo nu ciska ]#

type  # lo klesi pe lo nu cenba le selci'a
  Point = (JsObject, int)  ## pa stuzi pe le papri
  Edit = object  ## pa nu cenba le selci'a
    text: cstring
    a: int
    f: int
    key: cstring  ## le vreji poi ralte le selci'a to `KEPT_KEY` toi

var  # lo selra'e pe le se ciska
  EDITOR: JsObject  ## le stuzi be lo nu ciska
  TEXT_CURRENT: cstring = ""  ## le ca selci'a
  DRAWING: Flow
    ## le pixra pe le selci'a .a `nil` pu le pamoi nu pixra
    ##   .i ro ju'agri cu ponse le se tcidu be vo'a to `#1489D10 b` toi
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
  COMPOSED: Option[(int, int)]  ## le cuxna ca lo nu le nu basti cu cfari
  GOAL_X = -1.0  ## le stuzi pe le korbi ca lo nu le cuxna cu muvdu gapru ja cnita
  GOAL_AT = -1  ## le stuzi poi le romoi nu muvdu gapru ja cnita cu punji le cuxna bu'u ke'a
  RAF_FOLLOWED = 0  ## le nu pixra poi le karda cu denpa ke'a pu lo nu selkansa le korbi
  CARET_KEPT = -1
    ## le stuzi pe le korbi ca le romoi nu le korbi cu zvati le selci'a
    ##   .i pa nu samcu'a pa batke cu muvdu le korbi fi lo bartu be le selci'a
    ##   .i ki'u bo le tricu cu pilno le stuzi
  ANCHOR_KEPT = -1  ## le drata fanmo be le cuxna ca le mintu temci
  IS_EARLY_KEPT = false
    ## le korbi cu zvati le krasi be pa stuzi ca le mintu temci
    ##   .i le fanmo be pa linji .e le krasi be le bavla'i linji cu du pa stuzi
  ANSWERS = 0  ## lo klani be lo se tcidu poi mulno gi'e se dunda le gunka
  PARTS = 0  ## lo klani be lo pagbu be lo se tcidu poi le gunka cu dunda ke'a to `#1430` toi
  PART_FIRST: tuple[reads, waiting: int, paragraphs: seq[JsObject]] = (-1, 0, @[])
    ## le klani be lo ju'agri poi pu cnino se tcidu ku'o .e le klani be lo ju'agri poi denpa
    ##     be'o .e le pamoi pagbu be le se spuda be le romoi nu cpedu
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
  IS_ASKED_AGAIN = false
    ## le papri pu cpedu za'u re'u lo nu tcidu le ca selci'a to `jobShown` toi
    ##   .i ri cpedu pa roi po'o ba pa nu cenba
    ##   .i ki'u bo pa ju'agri poi no se spuda cu vasru le se tcidu be ke'a cu rinka lo fanmo
    ##       claxu nu cpedu
  JOB_TAKEN = -1  ## le nu tcidu poi `JOB_PARAGRAPHS` cu vasru le ju'agri poi ke'a pu benji
  JOB_PARAGRAPHS: seq[JsObject]
    ## ro ju'agri poi le nu tcidu pe `JOB_TAKEN` pu benji ke'a ta'i le porsi pe le selci'a
    ##   .i ro ju'agri cu vasru le se tcidu be ri .e le linji be fi `NIF` .e `s` .e `e`
  JOB_WAITING = 0  ## le klani be lo ju'agri poi denpa ba le romoi pagbu pe `JOB_TAKEN`
  IS_JOB_PENDING = false
    ## pa pagbu pe `JOB_TAKEN` cu denpa lo nu le nu ciska cu sisti to `drawnPending` toi
    ##   .i se ki'u bo `jobShown` cu jmina ro ju'agri pe `JOB_PARAGRAPHS` le pixra


proc openingUnit(unit: JsObject): int = unit.viewOf.s + unit.start.to(int)
  ## le stuzi pe le pamoi lerfu be pa pagbu ne'i le selci'a


proc opening*(host: JsObject): int =
  ## le stuzi pe le pamoi lerfu pe pa stuzi ne'i le selci'a
  ##   .i `data-s` cu kancu bu'u le krasi be le pagbu
  ##   .i ki'u bo pa nu ciska cu cenba `data-s` pe le pagbu be le korbi po'o to `#1489` toi
  ##   .i le krasi be pa pagbu cu ckaji le dacti be ri gi'e na se ciska le papri
  host.closest(".unit").openingUnit + host.attributeInt("data-s")


proc viewBeyond(view: View, step: int): View =
  ## le ju'agri poi `step` cu jdice le ni darno be ke'a bei `view` .a `nil`
  if view.at + step in 0..DRAWING.views.high: DRAWING.views[view.at + step] else: nil


proc picked(key: Key) =
  ## cuxna pa valsi .a pa linji poi le ctuca cu jarco ke'a
  ##   .i pa cuxna poi le ju'agri be ke'a pu se basti cu zukte no da
  let flow = DRAWING
  if flow.isNil or key.view.isNil or key.view.at < 0: return
  key.view.loaded(key.view.unitAt(key.wordFirst))
  flow.hovered = none(Key)
  flow.edits_clicked = EDITS
  flow.chosenTo(some(key))
  flow.highlighted(flow.clicked)
  if isNarrow(): flow.revealed


proc unitBeyond(unit: JsObject, step: int): JsObject =
  ## le dacti be le pagbu poi prula'i ja bavla'i le pagbu `unit` ja'i `step` .a `nil`
  ##   .i ri ka'e zvati pa drata ju'agri
  let (view, u) = (unit.viewOf, unit.unitOf + step)
  if u in 0..view.elements.high: return view.elements[u]
  let other = view.viewBeyond(step)
  if other.isNil: nil else: other.elements[if step > 0: 0 else: other.elements.high]


proc viewAt(offset: int): View =
  ## le romoi ju'agri poi cfari pu `offset` gi'a cfari bu'u ri
  ##   .i lo nu fendi le liste re roi cu sisku
  var (a, b) = (0, DRAWING.views.high)
  while a < b:
    let middle = (a + b + 1) div 2
    if DRAWING.views[middle].s <= offset: a = middle else: b = middle - 1
  DRAWING.views[a]


proc unitOpened(offset: int): JsObject =
  ## le dacti be le romoi pagbu poi cfari pu `offset` gi'a cfari bu'u ri
  ##   .i ro pagbu cu se porsi ta'i le krasi be ri
  let view = viewAt(offset)
  var (a, b) = (0, view.elements.high)
  while a < b:
    let middle = (a + b + 1) div 2
    if view.elements[middle].openingUnit <= offset: a = middle else: b = middle - 1
  view.elements[a]


proc unitTouched(offset: int): JsObject =
  ## le dacti be le pamoi pagbu poi pencu `offset`
  ##   .i pa pagbu poi fanmo bu'u le krasi be le bavla'i pagbu cu pencu ri
  result = unitOpened(offset)
  while result.openingUnit == offset:
    let before = result.unitBeyond(-1)
    if before.isNil: break
    result = before


iterator unitsNear(low, high: int): JsObject =
  ## le dacti be ro pagbu poi pencu pa stuzi pe `low` bi'o `high` ta'i le porsi
  let last = unitOpened(high)
  var unit = unitTouched(low)
  while true:
    yield unit
    if unit == last: break
    unit = unit.unitBeyond(1)


proc hostsNear(offset: int): seq[JsObject] =
  ## ro stuzi pe lo selci'a pe ro pagbu poi pencu `offset` ta'i le porsi
  ##   .i se ki'u ti lo nu cuxna cu tcidu no drata pagbu to `#1489` toi
  for unit in unitsNear(offset, offset): result.add unit.hosts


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
  if DRAWING.isNil: return TEXT_CURRENT.lengthUnits

  # le pamoi stuzi poi zvati ba le stuzi pe le papri cu dunda le se spuda
  #   .i ri zvati le romoi ju'agri poi cfari pu le stuzi .a le bavla'i ju'agri
  #   .i ro da pe pa ju'agri cu se tcidu ki'u lo nu ti se zukte ca lo cizra stuzi po'o
  var (a, b) = (0, DRAWING.views.len)
  while a < b:
    let middle = (a + b) div 2
    if compared(node, at, DRAWING.views[middle].elements[0]) >= 0: b = middle else: a = middle + 1
  var unit = DRAWING.views[max(0, a - 1)].elements[0]
  while not unit.isNil:
    for host in unit.hosts:
      if compared(node, at, host) >= 0: return host.opening
    unit = unit.unitBeyond(1)
  TEXT_CURRENT.lengthUnits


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
  TOLERANCE_ROW = 6.0
    ## le traji ni re lerfu be pa linji cu na dunli le gapru to `px` toi
    ##   .i ri mleca le xadba be le ni clani be pa linji
    ##   .i se ki'u bo re linji na ka'e simsa pa linji
  UNIT_LINE = 10  ## le lerfu poi fanmo pa linji be le selci'a ta'i `UTF-16`
  MARGIN_CARET_ABOVE = REVEAL_TOP
    ## le traji cmalu ni le linji pe le korbi cu darno le gapru
    ##   .i ri du le stuzi poi pa valsi poi se cuxna cu klama ke'a
  MARGIN_CARET_BELOW = 160.0
    ## le traji cmalu ni le linji pe le korbi cu darno le dizlo be le se viska to `px` toi
    ##   .i lo linji be le jufra cu jarco le cnita be le linji pe le korbi
    ##   .i le midju ni ri clani cu du `156 px` ne'i le pamoi 60000 lerfu be `Alice`
    ##       to se merli ne'i `headless Chromium` de'i `2026-12-28` toi
    ##   .i pa namcu poi zmadu cu jarco so'i linji gi'e mipri so'i valsi poi gapru ri
  MARGIN_CARET_ASIDE = 60.0
    ## lo ni le korbi cu darno le zunle .a le pritu ba lo nu `caretAside` cu muvdu le se ciska
    ##     to `px` toi
    ##   .i ji'i xa lerfu cu zvati ri
    ##   .i se ki'u bo ro xa lerfu cu rinka pa nu muvdu po'o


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


proc rows(unit: JsObject): seq[RowText] =
  ## ro linji be lo selci'a pe le dacti be pa pagbu ta'i le porsi
  ##   .i ro pagbu cu cfari pa cnino linji
  ##   .i ti sutra pluta ca ro batke poi muvdu fi pa linji
  ##   .i le temci cu zenba ta'i le klani be lo stuzi pe le pagbu po'o to `#1489` toi
  let hosts = unit.hosts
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
    let
      unit_next = if n + 1 < hosts.len: nil else: unit.unitBeyond(1)
      next = if n + 1 < hosts.len: hosts[n + 1]
        elif unit_next.isNil: nil
        else: unit_next.query("[data-s]")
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


proc rowBeyond(rows: seq[RowText], unit: JsObject, k: int, is_down: bool): Option[RowText] =
  ## le linji poi bavla'i ja prula'i le linji `k` pe le dacti be pa pagbu
  let step = if is_down: 1 else: -1
  if k + step in 0..rows.high: return some(rows[k + step])
  var next = unit.unitBeyond(step)
  while not next.isNil:
    let rows_next = next.rows
    if rows_next.len > 0: return some(rows_next[if is_down: 0 else: rows_next.high])
    next = next.unitBeyond(step)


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


proc caretHeld(top: float)


proc wordWide(): bool {.importjs: "(function() { var n = getSelection().focusNode; " &
    "var h = n && (n.nodeType === 1 ? n : n.parentElement), u = h && h.closest('.unit'); " &
    "return !!u && h.getBoundingClientRect().right > u.getBoundingClientRect().right + 0.5; })()".}
  ## jdice lo du'u le valsi poi le korbi cu zvati ke'a cu cliva le pagbu be vo'a


proc wideTyped() =
  ## curmi lo nu le valsi poi ca'o se ciska cu cliva le pagbu be vo'a to `wideSet` toi
  ##   .i `measured` cu jdice la'e di'u ba lo nu le valsi cu mulno po'o
  ##   .i ti tcidu ci tanxe ba lo nu le skami pu ganra le linji gi'e se ki'u bo sutra
  if wordWide(): unitCaret().wideSet(true)


proc caretAside(caret: JsObject) =
  ## muvdu le se ciska fi le zunle .a le pritu lo nu le korbi cu zvati le se viska
  ##   .i la'e di'u cu fasnu va'o lo nu pa valsi cu ganra zmadu le se ciska po'o
  let
    box = EDITOR.rect
    (before, after) = (caret.left.to(float) - box.left.to(float),
        caret.right.to(float) - box.right.to(float))
  if before < 0: EDITOR.scrollLeft = EDITOR.scrollLeft.to(float) + before - MARGIN_CARET_ASIDE
  elif after > 0: EDITOR.scrollLeft = EDITOR.scrollLeft.to(float) + after + MARGIN_CARET_ASIDE


proc caretShown() =
  ## muvdu le papri lo nu le linji pe le korbi cu zvati le se viska to `#1561` toi
  ##   .i ki'u bo le samtci cu rivbi le nu le papri cu ciska ja muvdu le korbi ta'i vo'a
  ##   .i se ki'u bo le papri na muvdu le se viska ta'i vo'a
  ##   .i va'o lo nu le se viska cu cmalu kei le darno cu na zmadu le cimoi be ri
  ##   .i ba bo le papri cu jgari le linji to `caretHeld` toi
  ##   .i ki'u bo ro pagbu poi gapru cu banro ca lo nu ri se pixra
  let rect = caretRect(EDITOR)
  if rect.isNil: return
  wideTyped()
  caretAside(rect)
  let
    (top, bottom) = (viewTop(), viewBottom())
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
    text = TEXT_CURRENT
    is_extending = event.shiftKey.to(bool)
    is_word = event.ctrlKey.to(bool) or event.altKey.to(bool)
  proc first(offset: int): Place =
    ## le pamoi stuzi poi du `offset` .a le romoi stuzi va'o lo nu le lerfu poi lidne ri cu kunti
    ##   .i le korbi poi bapli fi pa kunti lerfu cu cfari le bavla'i valsi to `#2273` toi
    placeAt(offset, is_last = offset > 0 and text.isSpace(offset - 1))
  proc last(offset: int): Place = placeAt(offset, is_last = true)
  # le linji pe le korbi cu se facki ne'i le pagbu pe le korbi po'o to `#1489` toi
  let
    name = event.key.to(cstring)
    is_vertical = (name == "ArrowUp" or name == "ArrowDown") and not is_word
    here = rectAt(sel.focusNode, sel.focusOffset.to(int))
    unit_caret = unitCaret()
    unit = if unit_caret.isNull: unitOpened(f) else: unit_caret
    rows = if is_vertical or (not is_word and name in [cstring("Home"), "End"]): unit.rows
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
      row = rows.rowBeyond(unit, k, is_down = name == "ArrowDown")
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


func shifted*(model: Model, low, high: int, inserted, text: cstring): Model =
  ## le se tcidu poi muvdu ja'i pa nu cenba
  ##   .i lo valsi poi lidne le nu cenba cu stali
  ##   .i lo valsi poi selkra le nu cenba cu muvdu
  ##   .i pa valsi poi le nu cenba cu pencu le fanmo .a le krasi be ke'a cu banro
  ##   .i ku'i pa selci'a poi vasru pa kunti lerfu cu pagbu no valsi to `#1457D1` toi
  ##   .i se ki'u bo pa valsi poi le nu cenba cu katna ke'a cu stali le pagbu be ke'a po'o
  ##       poi na se vimcu
  ##   .i no valsi cu cfari ne'i lo valsi poi lidne ke'a
  ##   .i pa linji cu stali ro valsi poi stali
  let d = inserted.lengthUnits - (high - low)
  var is_solid = inserted.lengthUnits > 0
  for k in 0 ..< inserted.lengthUnits:
    if inserted.isSpace(k): is_solid = false
  let is_spaced = inserted.lengthUnits > 0 and not is_solid
  template moved(at: int): int =
    ## le stuzi poi `at` cu muvdu fi ke'a
    if at >= high: at + d else: min(at, low)
  result = Model(text: text, rows: model.rows, nodes: model.nodes, sentences: model.sentences,
      is_moved: true, is_placed: model.is_placed, waiting: model.waiting)
  for stop in model.stops:
    var found = stop
    (found.at, found.ending, found.opened) = (moved(stop.at), moved(stop.ending),
        moved(stop.opened))
    result.stops.add found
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
    index[i] = result.words.len
    # pa valsi poi zvati lo bartu be le cenba cu stali le sinxa .e le valsi poi ke'a se tcidu
    #     ta'i ke'a
    let
      is_outside = word.e < low or word.s > high
      is_kept = word.sign_s >= 0 and is_outside
      shift = if word.s > high: d else: 0
    result.words.add Word(s: s, e: e, group: word.group, gloss: word.gloss,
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
    kept[k] = result.bars.len
    result.bars.add bar
    result.bars[^1].first = first
    result.bars[^1].last = last
    result.bars[^1].parent = if parent >= 0: kept[parent] else: -1
  # pa stuzi cu stali va'o lo nu ro valsi pe ke'a cu stali
  template isGone(word: int): bool = word notin 0 ..< index.len or index[word] < 0
    ## jdice lo du'u le nu cenba cu vimcu le valsi `word`
  for k in 0 ..< model.places.len:
    template found: untyped = model.places[k]
    if found.first.isGone or found.last.isGone or found.head.isGone or found.unit_first.isGone or
        found.unit_last.isGone: continue
    result.places.add found
    result.places[^1].first = index[found.first]
    result.places[^1].last = index[found.last]
    result.places[^1].head = index[found.head]
    result.places[^1].unit_first = index[found.unit_first]
    result.places[^1].unit_last = index[found.unit_last]
  # pa brivla cu stali le cmavo be `SE` va'o lo nu ro valsi pe ke'a cu stali
  for k in 0 ..< model.converted.len:
    template found: untyped = model.converted[k]
    if found.first.isGone or found.head.isGone: continue
    result.converted.add found
    result.converted[^1].first = index[found.first]
    result.converted[^1].head = index[found.head]


func cut(model: Model, starts: seq[int]): seq[Model] =
  ## fendi le se tcidu pa se tcidu pe ro ju'agri poi cfari bu'u `starts`
  ##   .i ro stuzi .e ro stuna'u pe pa cnino se tcidu cu cfari bu'u le krasi be ri
  ##   .i pa linji poi so'o ju'agri cu vasru pagbu be ke'a cu ponse pa pagbu ne'i ro ri
  ##   .i ku'i pa stuzi be pa sumti cu stali va'o lo nu ro valsi pe ke'a cu zvati pa ju'agri
  ##   .i le klani be lo jgena .e lo jufra cu zvati le pamoi ju'agri po'o
  ##   .i ki'u bo le papri cu sumji ro ju'agri gi'e na fendi le klani
  ##   .i le temci cu zenba ta'i le klani be ro liste ki'u lo nu ro liste cu se porsi ta'i le pamoi
  ##       valsi
  var word, at_bar, at_place, at_converted = 0
  for k, s in starts:
    let
      e = if k < starts.high: starts[k + 1] else: model.text.lengthUnits
      first = word
    var part = Model(text: model.text.slice(s, e), rows: model.rows, is_placed: model.is_placed,
        is_moved: model.is_moved, nodes: if k == 0: model.nodes else: 0,
        sentences: if k == 0: model.sentences else: 0)
    while word < model.words.len and (model.words[word].s < e or k == starts.high):
      part.words.add model.words[word]
      template moved: untyped = part.words[^1]
      (moved.s, moved.e) = (moved.s - s, moved.e - s)
      if moved.sign_s >= 0: (moved.sign_s, moved.sign_e) = (moved.sign_s - s, moved.sign_e - s)
      inc word
    for stop in model.stops:
      if stop.at < s or (stop.at >= e and k < starts.high): continue
      part.stops.add stop
      template moved: untyped = part.stops[^1]
      (moved.at, moved.ending, moved.opened) = (moved.at - s, min(moved.ending, e) - s,
          max(moved.opened, s) - s)

    # ro linji poi pa valsi be ke'a cu zvati le ju'agri cu ponse le pagbu be ri
    let last = word - 1
    template isWithin(at: int): bool = at in first..last
    var kept = initTable[int, int]()  # le cnino stuna'u be ro linji poi stali
    while at_bar < model.bars.len and model.bars[at_bar].last < first: inc at_bar
    for b in at_bar..<model.bars.len:
      if model.bars[b].first > last: break
      if model.bars[b].last < first: continue
      kept[b] = part.bars.len
      part.bars.add model.bars[b]
      template moved: untyped = part.bars[^1]
      (moved.first, moved.last) = (max(moved.first, first) - first, min(moved.last, last) - first)
      moved.parent = kept.getOrDefault(moved.parent, -1)
    while at_place < model.places.len and model.places[at_place].first <= last:
      template found: untyped = model.places[at_place]
      if found.first.isWithin and found.last.isWithin and found.head.isWithin and
          found.unit_first.isWithin and found.unit_last.isWithin:
        part.places.add found
        template moved: untyped = part.places[^1]
        (moved.first, moved.last, moved.head) = (moved.first - first, moved.last - first,
            moved.head - first)
        (moved.unit_first, moved.unit_last) = (moved.unit_first - first, moved.unit_last - first)
      inc at_place
    while at_converted < model.converted.len and model.converted[at_converted].first <= last:
      template found: untyped = model.converted[at_converted]
      if found.first.isWithin and found.head.isWithin:
        part.converted.add found
        template moved: untyped = part.converted[^1]
        (moved.first, moved.head) = (moved.first - first, moved.head - first)
      inc at_converted
    result.add part


proc sentenceAt(key: Key): int =
  ## le namcu pe le jufra poi vasru le pamoi valsi be le se cuxna
  ##   .i ro valsi pe `I` .a `NIhO` poi lidne ke'a cu cfari pa cnino jufra
  ##   .i ku'i le pamoi valsi be le selci'a cu cfari le pamoi jufra
  ##   .i ro drata ju'agri cu se tcidu ta'i pa namcu to `Tally` toi
  result = 1
  var is_begun = false  # pa valsi pu zvati
  template counted(word: Word) =
    ## jmina pa jufra va'o lo nu le valsi cu cfari ri
    if is_begun and word.isOpener: inc result
    is_begun = true
  for view in DRAWING.views:
    if view == key.view: break
    if view.model.words.len == 0: continue
    result += view.tally.openers - ord(not is_begun and view.model.words[0].isOpener)
    is_begun = true
  for k in 0..min(key.wordFirst, key.view.model.words.high): counted(key.view.model.words[k])


proc countsShown(problems, open, waiting: int) =
  ## jarco ci klani ne'i le linji poi gapru le se ciska
  ##   .i ri klani lo srera .e lo jufra poi na mulno .e lo ju'agri poi denpa
  ##   .i pa namcu cu basti le mulno jufra be ri va'o lo cmalu linji
  proc shown(name: string, count: int, line: string) =
    ## jarco pa klani gi'a mipri ri va'o lo nu no da se kancu
    byId(cstring("count-" & name)).hidden = count == 0
    byId(cstring("count-" & name & "-number")).textContent = cstring($count)
    byId(cstring("count-" & name & "-text")).textContent = cstring(line)
  byId("problems").hidden = problems == 0 and open == 0 and waiting == 0
  # le linji pe le klani be lo jufra cu zvati le liste pe le samtci poi tcidu le papri
  for node in DOCUMENT_PAGE.queryAll(".state"):
    node.toggled("hidden-text", problems > 0 or open > 0)
  shown("problems", problems, problemsLine(LANGUAGE_SHOWN, problems))
  shown("open", open, openLine(LANGUAGE_SHOWN, open))
  shown("waiting", waiting, waitingLine(LANGUAGE_SHOWN, waiting))


proc tallied(flow: Flow) =
  ## jarco le klani be lo srera .e le jufra poi na mulno ne'i le sarji to le cimoi pixra toi
  ##   .i pa jufra poi na mulno cu se jarco va'o lo nu `IS_PAUSED` jetnu po'o
  ##   .i le linji pe le klani be lo jufra cu se jarco va'o lo nu no srera .e no jufra poi na
  ##       mulno cu se jarco
  if byId("problems").isNull: return
  var
    (count, count_open) = (0, 0)
    first = none(Slot)  # le pamoi ju'agri poi na mulno .e le stuna'u be le stuzi be ri
  for view in flow.views:
    count += view.tally.problems.len
    if not IS_PAUSED: continue
    for k in 0..<view.model.stops.len:
      if not view.model.stops[k].is_open: continue
      inc count_open
      if first.isNone: first = some((view: view, u: k))
  let is_open = count_open > 0
  countsShown(count, count_open, flow.waiting)
  for node in DOCUMENT_PAGE.queryAll(".page"): node.toggled("unfinished", is_open)
  let note = byId("unfinished-text")
  note.textContent = ""
  if not is_open: return
  # le notci cu cusku le pamoi jufra poi na mulno po'o
  template model: untyped = first.get.view.model
  template stop: untyped = model.stops[first.get.u]
  for k in 0..<model.words.len:
    if model.words[k].s != stop.opened: continue
    note.textContent = cstring(unfinishedLine(LANGUAGE_SHOWN, $model.words[k].text, $stop.rule,
        stop.wanted.mapIt($it), stop.expected.mapIt($it)))


proc status(flow: Flow) =
  ## ciska le linji poi cusku le se tcidu
  ##   .i ro klani cu sumji ro ju'agri
  ##   .i se ki'u bo ti tcidu so'u namcu be ro ju'agri gi'e tcidu no valsi be ri
  ##   .i ti fukpi no da ca ro ju'agri ki'u lo nu ro kunti lerfu cu zukte ti
  let shown = byId("status")
  var
    (words, sentences, nodes, bars, refused, count) = (0, 0, 0, 0, 0, 0)
    stop = none(int)
    k_last = -1  # le romoi ju'agri poi vasru su'o valsi
  for k, view in flow.views:
    words += view.model.words.len
    sentences += view.model.sentences
    nodes += view.model.nodes
    bars += view.model.bars.len
    refused += view.tally.refused
    count += view.tally.problems.len
    if stop.isNone and view.model.stops.len > 0: stop = some(view.s + view.model.stops[0].at)
    if view.model.words.len > 0: k_last = k
  # le papri cu cusku lo klani be lo jufra .e lo srera po'o ne'i le sarji
  #   .i le linji poi kancu ro valsi .e ro linji cu se jarco ca lo nu le pevycpu cu zvati le linji
  #   .i pa jufra poi na mulno cu na srera to le cimoi pixra toi
  shown.textContent = cstring(summaryLine(LANGUAGE_SHOWN, if k_last < 0: 0 else: (Key(
      view: flow.views[k_last], is_word: true,
      index: flow.views[k_last].model.words.high)).sentenceAt, count))
  shown.parentElement.attribute("title", cstring(statusLine(LANGUAGE_SHOWN, words, sentences,
      nodes, bars, refused, stop)))
  shown.toggled("bad", count > 0)
  flow.tallied


proc wordClosed()


proc paused() =
  ## mipri lo jufra poi na mulno gi'e jarco ri ba lo nu le prenu cu sisti lo nu ciska ze'a
  ##     `PAUSE_OPEN`
  ##   .i lo selci'a poi ca'o se ciska cu na srera to le cimoi pixra toi
  IS_PAUSED = false
  unlater(TIMER_PAUSE)
  TIMER_PAUSE = later(Work.Drawing, proc() =
    IS_PAUSED = true
    if IS_WORD_OWED: wordClosed()
    elif not DRAWING.is_moved: DRAWING.tallied, PAUSE_OPEN)


proc piecesLater()


proc drawnAround(keep: Option[(int, int, bool)]) =
  ## jarco le se tcidu bu'u lo bartu be le selci'a ba lo nu pixra gi'e punji le cuxna
  ##   .i ri jarco lo du'u le selci'a cu kunti .e le srera
  EDITOR.toggled("empty", TEXT_CURRENT.lengthUnits == 0)
  if not DRAWING.is_moved: DRAWING.status
  if keep.isSome and DOCUMENT_PAGE.activeElement == EDITOR:
    let (a, f, is_early) = keep.get
    selected(a, f, is_early)
  structured()
  piecesLater()  # `structured` cu gunka no da ze'a lo nu le tricu cu mipri to `copied` toi


proc jobShown(added: seq[JsObject], waiting: int, top_held = NaN)


proc drawnWhole(views: seq[View], is_same: bool) =
  ## pixra ro ju'agri pe `views`
  ##   .i ro nu pixra poi denpa cu se vimcu
  ##   .i ji'a pa valsi poi ca'o se ciska cu mulno ki'u lo nu le papri cu pixra ro da
  ##       to `#1489D7` toi
  ##   .i le ju'agri cu ponse no pixra
  let old = DRAWING
  (IS_DRAW_PENDING, IS_WORD_OWED, CARET_TYPED) = (false, false, -1)
  if not old.isNil:
    unframed(old.raf_width)
    old.loadDropped
    old.observer.unobserved
    old.watcher.unobserved
  DRAWING = EDITOR.flowed(views, old, is_same)
  if old.isNil: return
  (DRAWING.is_moved, DRAWING.waiting) = (old.is_moved, old.waiting)
  views.structuresGiven(old.views)


proc drawn*(model: Model, keep: Option[(int, int, bool)]) =
  ## pixra le se tcidu `model` gi'e punji le cuxna fi le stuzi `keep`
  ##   .i le cipra po'o cu pilno ti ki'u lo nu ri zbasu le se tcidu
  let is_same = model.text == TEXT_CURRENT
  if is_same: heightKept()
  # pa cnino selci'a cu ponse no linji poi se jgari
  (LINE_HELD.offset, TIME_HELD_END) = (-1, 0.0)
  TEXT_CURRENT = model.text
  STACK.setLen 0
  paused()
  let
    starts = model.text.startsParagraph
    parts = model.cut(starts)
  var views: seq[View]
  for k in 0..<parts.len: views.add initView(parts[k], starts[k])
  views.drawnWhole(is_same)
  (DRAWING.is_moved, DRAWING.waiting) = (model.is_moved, model.waiting)
  drawnAround(keep)


func isSameReading(a, b: Word): bool =
  ## jdice lo du'u le se tcidu be re valsi cu mintu secau lo nu karbi lo stuzi
  a.group == b.group and a.gloss == b.gloss and a.text == b.text and a.spoken == b.spoken and
      a.refusal == b.refusal and a.detail == b.detail


func isSameWord(a: Word, base_a: int, b: Word, base_b: int): bool =
  ## jdice lo du'u re valsi cu mintu va'o le stuzi be le pagbu be ri to `isDrawnSame` toi
  a.s - base_a == b.s - base_b and a.e - base_a == b.e - base_b and isSameReading(a, b) and
      (a.sign_s < 0) == (b.sign_s < 0) and (a.sign_s < 0 or
      (a.sign_s - base_a == b.sign_s - base_b and a.sign_e - base_a == b.sign_e - base_b))


proc asked(text: cstring)


proc textSet(host: JsObject, text: cstring) {.importjs: "(function(h, t) { " &
  "if (h.firstChild) h.firstChild.data = t; else h.appendChild(document.createTextNode(t)); " &
  "})(#, #)".}
  ## basti le selci'a pe `host` `text`


type HostPlaced = tuple[host, unit: JsObject, s: int]
  ## pa stuzi pe lo selci'a .e le dacti be le pagbu be ri .e le krasi be ri pu pa nu cenba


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
  if mark.nextSibling.isNull and unit.viewOf.isLast(unit.unitOf): unit.append spanned("br", "ph")


proc startsMoved(flow: Flow, unit: JsObject, high, d: int) =
  ## muvdu le krasi be ro pagbu .e ro ju'agri poi zvati ba le pagbu `unit`
  ##   .i pa nu cenba cu basti le selci'a pu `high` gi'e zenba le ni clani `d`
  ##   .i `unit` cu cpacu ro cnino lerfu
  ##   .i pa krasi poi zvati le se vimcu cu muvdu le fanmo be ri
  ##   .i ro pagbu pe pa ju'agri poi zvati ba le nu cenba cu stali ki'u lo nu ri cu stuzi va'o le
  ##       krasi be le ju'agri to `#1489D10 b` toi
  let view = unit.viewOf
  view.is_touched = true
  inc MOVES
  for k in view.at..flow.views.high:
    let (other, s) = (flow.views[k], flow.views[k].s)
    other.moves = MOVES
    if k > view.at and s >= high:
      other.s = s + d
      continue
    if k > view.at: (other.s, other.is_touched) = (high + d, true)
    for u in (if k == view.at: unit.unitOf + 1 else: 0)..other.elements.high:
      let start = s + other.elements[u].start.to(int)
      other.elements[u].start = (if start >= high: start + d else: high + d) - other.s


proc textPatched(low, high: int, inserted: cstring): bool =
  ## basti le pagbu be le selci'a pe `low` bi'o `high` `inserted` ne'i le stuzi poi jarco ri
  ##   .i ro stuzi poi zvati ba le nu cenba cu muvdu le stuzi pe vo'a
  ##   .i le lerfu cu zvati le stuzi poi le korbi cu zvati ke'a
  ##   .i pa linji fanmo poi se ciska ja se vimcu secau lo drata cu se jarco ji'a to `#1561` toi
  ##   .i dunda `false` va'o lo nu le nu cenba cu pencu lo drata linji fanmo
  ##   .i ki'u bo le stuzi be so'i linji cu se zbasu ta'i le nu pixra ro da
  ##   .i ti sutra pluta ca ro batke
  ##   .i le temci cu zenba ta'i le klani be lo stuzi pe le pagbu be le korbi to `#1489` toi
  ##   .i ku'i ro ju'agri poi zvati ba le nu cenba cu cenba le krasi be vo'a ta'i pa namcu
  ##   .i `hosts` cu zbasu pa liste ca ro batke
  if DRAWING.isNil: return false
  let
    removed = TEXT_CURRENT.slice(low, high)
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
  var
    placed: seq[HostPlaced]
    (found, opener, is_found_focus) = (-1, -1, false)
  for unit in unitsNear(low, high):
    let start = unit.openingUnit
    for host in unit.hosts:
      let (s, k) = (start + host.attributeInt("data-s"), placed.len)
      placed.add (host, unit, s)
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
      (host, unit, s) = placed[k]
      start = unit.openingUnit
    if k == anchor and k == found and not is_break:
      let (text, e) = (host.textContent.to(cstring), s + host.size)
      host.textSet(text.slice(0, low - s).join(inserted).join(text.slice(min(high, e) - s,
          text.lengthUnits)))
      # le lerfu cu ka'e basti pa kunti stuzi poi cfari pa linji
      #   .i da'i le linji cu muvdu ze'a lo nu le gunka cu tcidu
      let line = host.lineTyped
      if not line.isNull: line.typedSet(host.textContent.to(cstring).spacesTyped)
    if k == anchor: continue
    if host.isBreak and s < high:
      host.removed
      continue
    if s < high:
      let text = host.textContent.to(cstring)
      host.textSet(text.slice(min(high - s, text.lengthUnits), text.lengthUnits))
    let at = startMoved(s) - (if unit == unit_anchor: start else: startMoved(start))
    if at != s - start: host.attribute("data-s", cstring($at))
  let start = unit_anchor.openingUnit
  if is_break: unit_anchor.broken(placed[anchor].host, low - placed[anchor].s, low - start)
  elif found < 0 and inserted.lengthUnits > 0:
    let host = spanned("span", "tx", inserted)
    host.attribute("data-s", cstring($(low - start)))
    placed[opener].host.followed(@[host].lineHosted)
  DRAWING.startsMoved(unit_anchor, high, d)
  true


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


proc caretOffset(): int =
  ## le stuzi be le korbi ne'i le selci'a .a li ni'u 1
  let chosen = selectionOffsets()
  if chosen.isSome: chosen.get[1] else: -1


func offsetFirst(key: Key): int = key.view.s + key.view.model.words[key.wordFirst].s
  ## le stuzi be le krasi be le pamoi valsi be `key`


proc topNow(offset: int, is_early: bool): float =
  ## le gapru be le linji pe le stuzi `offset` ne'i le se viska to `Line` toi
  ##   .i le korbi cu ka'e zvati le fanmo be pa linji .a le krasi be le bavla'i linji
  ##   .i se ki'u bo le samtci cu jdice le linji be ri va'o lo nu le korbi cu zvati pa valsi
  ##   .i ba lo nu pa cnino selci'a cu klama kei le korbi cu zvati le tanxe be le selci'a
  ##   .i ku'i le gapru be le tanxe na du le gapru be le pamoi valsi
  ##   .i va'o lo nu le liste be lo se zukte cu ponse le cuxna kei le linji cu du le linji poi
  ##       `returned` cu xruti le korbi ke'a
  if not is_early and caretOffset() == offset and selection().focusNode.nodeType.to(int) == 3:
    return caretTop(EDITOR)
  let
    is_returning = IS_EARLY_KEPT and offset == CARET_KEPT and caretOffset() < 0
    (node, at) = toPoint(offset, is_early or is_returning)
  node.rectAt(at).top.to(float)


proc lineReturned(line: Line) =
  ## muvdu le se viska lo nu `line` cu zvati le stuzi po'u `top` to `#1489D5 c` toi
  ##   .i ki'u bo pa nu pixra le linji cu na muvdu le linji bu'u le se viska
  ##   .i va'o lo nu le papri na ka'e muvdu fi le dizlo kei ri jmina lo kunti stuzi le fanmo
  ##   .i ku'i le papri na ka'e muvdu fi le gapru be le cfari be vo'a
  ##   .i se ki'u bo pa linji poi gapru gi'e cmalu binxo cu muvdu le linji
  let now = topNow(line.offset, line.is_early)
  if now.isNaN or abs(now - line.top) < 0.5: return

  # le papri cu jmina lo kunti stuzi le fanmo va'o lo nu ri na ka'e muvdu ro le se cpedu
  let (shift, spare) = (now - line.top, spareBelow())
  if shift > spare: roomSet(ROOM + int(ceil(shift - spare)))
  scrolledBy(shift, true)


proc lineHeld(line: Line) =
  ## jgari `line` bu'u le stuzi be ri ze'a `TIME_HELD` to `#1489D5 c` .e `#1948` toi
  ##   .i ba lo nu pixra kei lo pagbu poi jibni cu se pixra
  ##   .i ri cenba le ni ganra be le selci'a
  ##   .i ku'i `ResizeObserver` cu xruti le linji pu lo nu le skami cu pixra to `held` toi
  ##   .i va'o lo nu le linji na zvati le se viska kei ti jgari no da
  ##   .i ki'u bo pa nu cenba poi darno le se viska cu muvdu no se viska
  if line.offset < 0 or line.top.isNaN or line.top < 0 or line.top >= heightView(): return
  (LINE_HELD, CARET_HELD, TIME_HELD_END) = (line, caretOffset(), now() + TIME_HELD)
  line.lineReturned
  SCROLL_HELD = scrolledAt()


proc caretHeld(top: float) = lineHeld((caretOffset(), false, top))
  ## jgari le linji pe le korbi


proc chosenHeld(flow: Flow, top: float) =
  ## xruti le valsi poi se cuxna le stuzi `top`
  ##   .i le ni ganra be le papri .a le ni clani be ri .a le bangu pu cenba
  ##   .i va'o lo nu le valsi pu na se viska kei no da muvdu
  ##   .i ki'u bo le prenu ka'e catlu pa drata pagbu be le se ciska
  ##   .i le dizlo be pa se viska poi tordu binxo cu jdice le traji stuzi
  if flow.clicked.isNone or top.isNaN or top < 0: return
  let node = flow.nodeClicked
  if node.isNull: return
  let
    place = node.rect
    most = viewBottom() - place.height.to(float) - REVEAL_GAP_FOOT
    shift = place.top.to(float) - max(min(top, most), REVEAL_TOP_LEAST)
  if abs(shift) >= 1: scrolledBy(shift, true)
  flow.chosenKept
  # ro pagbu poi se pixra ba di'u cu ka'e muvdu le valsi to `lineHeld` toi
  lineHeld((flow.offsetClicked, true, TOP_CHOSEN))


proc wordSeen(flow: Flow): Option[Key] =
  ## le pamoi valsi poi le gapru be ke'a cu se viska
  ##   .i pa clani pagbu cu ka'e cfari gapru le se viska
  let head = DOCUMENT_PAGE.querySelector(".bar").rect.bottom.to(float)
  for view in flow.views:
    for u in 0..<view.units.len:
      if not view.is_loaded[u] or view.elements[u].rect.bottom.to(float) <= head: continue
      for word in view.units[u].first .. view.units[u].last:
        let node = view.wordNode(word)
        if not node.isNull and node.rect.top.to(float) >= head:
          return some(Key(view: view, is_word: true, index: word))


proc viewFilled(flow: Flow, line: Option[Line]) =
  ## pixra ro pagbu poi se viska gi'e na se pixra
  ##   .i ki'u bo pa nu cenba pa cuxna cu ka'e jarco pa pagbu poi pu zvati le bartu be le se viska
  ##   .i va'o lo nu no pagbu cu go'i kei ti tcidu lo stuzi po'o
  ##   .i pa pagbu poi pa cnino pixra cu galfi le ni clani be ke'a cu ka'e muvdu pa drata fi le se
  ##       viska
  ##   .i se ki'u bo ti rapli gi'e fanmo va'o lo nu ro pagbu poi se viska cu se pixra
  ##   .i ba lo nu le prenu cu muvdu le papri fi pa darno kei le papri cu facki le girzu poi se
  ##       viska
  ##   .i ki'u bo `Flow.watcher` cu cusku la'e di'u ba le ca gunka
  let height = heightView()
  for c, chunk in flow.chunks:
    if flow.is_chunk_near[c]: continue
    let r = chunk.rect
    if r.bottom.to(float) <= -height or r.top.to(float) >= 2 * height: continue
    flow.is_chunk_near[c] = true
    flow.place_drawn = none((float, float, float))
    chunk.farSet(false)
  while true:
    var slots: seq[Slot]
    for c, chunk in flow.chunks:
      if not flow.is_chunk_near[c]: continue
      for (view, u) in chunk.slotsChunk:
        if not (view.isWaking(u) or view.isPlain(u)): continue
        let r = view.elements[u].rect
        if r.bottom.to(float) > 0 and r.top.to(float) < height: slots.add (view, u)
    if slots.len == 0: return
    for (view, u) in slots: view.loaded(u)
    slots.keepItIf(not it.view.isUnlooked(it.u))
    if slots.len > 0: flow.shownUnits(slots)
    if line.isSome: lineHeld(line.get)


proc lineWatched(flow: Flow): Option[Line] =
  ## le linji poi le prenu cu catlu ke'a to `#1948` toi
  ##   .i ri vasru le korbi va'o lo nu ri zvati le se cuxna .a lo nu no da cu se cuxna
  ##   .i va'o lo nu na go'i kei ri vasru le se cuxna .a le korbi .a le pamoi valsi poi se viska
  ##   .i le korbi cu stali `CARET_KEPT` ze'a lo nu le liste be lo se zukte cu ponse le cuxna
  ##   .i pa linji poi le linji pe le gapru be le papri .a pa jbobatke cu gapru ke'a na se viska
  let (head, foot) = (DOCUMENT_PAGE.querySelector(".bar").rect.bottom.to(float),
      viewBottom() - REVEAL_GAP_FOOT)
  let caret = if caretOffset() >= 0: caretOffset() else: min(CARET_KEPT, TEXT_CURRENT.lengthUnits)
  var places: seq[(int, bool)]
  if flow.clicked.isSome:
    let (key, view) = (flow.clicked.get, flow.clicked.get.view)
    if caret in key.offsetFirst .. view.s + view.model.words[key.wordsIn.b].e:
      places.add (caret, false)
    places.add (flow.offsetClicked, true)
  if caret >= 0: places.add (caret, false)
  for (offset, is_early) in places:
    let top = topNow(offset, is_early)
    if top < head or top >= foot: continue
    # pa linji poi ca'o se jgari cu ralte le pamoi stuzi be vo'a
    #   .i ki'u bo da'i ro cmalu nu srera cu sumji ze'a so'i nu cuxna
    let is_held = LINE_HELD.offset == offset and LINE_HELD.is_early == is_early and
        abs(LINE_HELD.top - top) < 1
    return some((offset, is_early, if is_held: LINE_HELD.top else: top))
  # le linji poi pu se jgari gi'e stali cu bavla'i se jgari
  #   .i ki'u bo ro pagbu poi zvati le se viska cu ka'e denpa ca ti lo nu pixra
  if LINE_HELD.offset in 0 .. TEXT_CURRENT.lengthUnits and
      abs(topNow(LINE_HELD.offset, LINE_HELD.is_early) - LINE_HELD.top) < 1:
    return some(LINE_HELD)
  let seen = flow.wordSeen
  if seen.isNone: return none(Line)
  let offset = seen.get.offsetFirst
  some((offset, true, topNow(offset, true)))


func cut(side: Side): int =
  ## le ni le mlana cu katna le se ciska
  ##   .i li 0 va'o lo nu ri na katna
  if side.is_behind or not (side.is_card or side.is_structure): 0
  elif side.is_structure: 2
  else: 1


proc asided(flow: Flow) =
  ## muvdu le se ciska fi le zunle lo nu le mlana na gapru le valsi poi se cuxna to `#1920` toi
  ##   .i la'e di'u cu fasnu va'o lo nu le se ciska cu cnita le mlana po'o
  ##   .i pa valsi poi ca se viska cu rinka no da
  ##   .i ki'u bo pa nu muvdu ro da cu raktu le prenu
  ##   .i le papri cu muvdu so'u da ba'e gi'e jarco le krasi be pa valsi poi ganra
  var shift = 0.0
  if SIDE_SHOWN.is_behind and flow.clicked.isSome:
    let node = flow.nodeClicked
    if not node.isNull:
      let
        (left, right) = (node.rect.left.to(float), node.rect.right.to(float))
        edge = byId("side").offsetLeft.to(float) - GAP_SIDE
      shift = TEXT_SHIFT
      if left < GAP_SIDE or right > edge:
        shift = max(0.0, min(right + TEXT_SHIFT - edge, left + TEXT_SHIFT - GAP_SIDE))
  if shift == TEXT_SHIFT: return
  TEXT_SHIFT = shift
  EDITOR.styled("transform", cstring(if shift == 0: "" else: "translateX(" & $(-shift) & "px)"))


proc reshaped(flow: Flow, growth: float, change: proc()) =
  ## zukte `change` noi galfi le ni ganra .a le ni clani be ro linji to `#1489` .e `#1920` toi
  ##   .i ro valsi cu stali le dacti be vo'a
  ##   .i se ki'u bo pa nu cuxna cu zbasu no pagbu poi pu se pixra
  ##   .i le papri cu cmene ro linji za'u re'u ca le ca gunka
  ##   .i ki'u bo pa pixra da'i cu jarco lo pu stuzi be lo cmene
  ##   .i le linji poi le prenu cu catlu ke'a cu stali le stuzi be vo'a to `lineWatched` toi
  ##   .i `growth` cu se smadi le ni le se ciska cu banro
  ##   .i ri mleca li 1 va'o lo nu le se ciska cu tordu binxo
  let line = flow.lineWatched

  # ro pagbu poi na ba se viska cu surla to `rested` toi
  #   .i se ki'u bo le skami cu ganra le se viska po'o ca le ca gunka
  #   .i pa ri cu surla ze'a lo nu ri darno le se viska to `SCREENS_LOADED` toi
  #   .i `rested` cu fanta ze'a lo nu lo jibni be ri cu denpa kei lo nu le samtci cu ganra ri
  #   .i da'i le samtci cu ganra ro pagbu poi jibni ke'a ca le bavla'i pixra
  #   .i le papri cu ganra pa pagbu po'o ca pa pixra to `unitsLoaded` toi
  #   .i pa nu danre .a pa nu muvdu le papri cu fanmo la'e di'u ji'a to `restsFreed` toi
  #   .i ki'u bo pa nu cuxna ro da .e pa nu sisku na facki le selci'a poi se mipri
  #   .i le papri cu tcidu le ni clani be ro pagbu pu lo nu ciska
  #   .i le pagbu be le se cuxna .e le pagbu be le korbi cu stali
  #   .i ki'u bo pa batke .a le liste cu ka'e cuxna pa darno valsi
  #   .i le pagbu poi ba se viska cu cfari ja fanmo bu'u lo stuzi poi le linji poi se jgari cu jdice
  let
    fixed = if line.isSome: line.get.top else: 0.0
    (head, foot) = (fixed - fixed / growth, fixed + (heightView() - fixed) / growth)
    caret = unitCaret()
    chosen = if flow.clicked.isNone: JsObject(nil) else: flow.clicked.get.view.elements[
        flow.clicked.get.view.unitAt(flow.clicked.get.wordFirst)]
  var resting: seq[Slot]
  for view in flow.views:
    for u in 0..<view.units.len:
      let element = view.elements[u]
      if not view.is_loaded[u] or element == chosen or element == caret: continue
      let r = element.rect
      view.heights[u] = r.height.to(float)
      if (r.bottom.to(float) <= head or r.top.to(float) >= foot) and not view.isTyped(u):
        resting.add (view, u)
  flow.restingNow(resting)
  change()
  flow.refitted
  discard flow.namedLate  # va'o lo nu no da se cuxna kei `refitted` cu vimcu no pu cmene
  # ro pagbu poi se pixra ba di'u cu ka'e muvdu le linji to `lineHeld` toi
  if line.isSome: lineHeld(line.get)
  flow.viewFilled(line)
  # ro pagbu poi surla cu denpa le remoi pixra ki'u lo nu le skami cu pixra ro se viska ca le pamoi
  flow.loadDropped
  flow.raf_load = framed(Work.Loading, proc() = flow.loadLater)


proc cutNow(flow: Flow) =
  ## galfi le ni ganra be le se ciska ta'i lo nu le mlana cu katna ri to `#1920` toi
  let (cut_was, cut_now) = (CUT_SHOWN, SIDE_SHOWN.cut)
  if cut_was == cut_now:
    if flow.is_named_late: flow.namedHeld(flow.lineWatched)
    return
  CUT_SHOWN = cut_now
  proc change() =
    ## ciska le tarmi be le mlana le papri
    for page in DOCUMENT_PAGE.queryAll(".page"):
      page.toggled("cut", cut_now > 0)
      page.toggled("deep", cut_now > 1)
  if flow.width <= 0: change()
  else: flow.reshaped(if cut_now < cut_was: 1.0 / GROWTH_SIDE else: 1.0, change)


proc placedNow() =
  ## punji le se ciska ne'a le mlana gi'e ralte le gapru be le se cuxna
  ##   .i ti gunka no da va'o lo nu no nu gunka cu denpa
  if not IS_PLACE_PENDING: return
  IS_PLACE_PENDING = false
  if DRAWING.isNil: return
  DRAWING.cutNow
  DRAWING.asided
  DRAWING.chosenKept


proc unseenRested(flow: Flow, place: float): seq[(float, Slot)] =
  ## ro pagbu poi se pixra gi'e na se viska cu surla to `rested` toi
  ##   .i dunda ro pagbu poi se viska gi'e denpa le cnino se jarco ku'o .e le ni ri cu darno `place`
  ##   .i ki'u bo le skami cu ganra gi'e pixra le se viska po'o
  ##   .i le papri cu tcidu le stuzi be ro pagbu pu lo nu ciska
  let
    height = heightView()
    caret = unitCaret()
    chosen = if flow.clicked.isNone: JsObject(nil) else: flow.clicked.get.view.elements[
        flow.clicked.get.view.unitAt(flow.clicked.get.wordFirst)]
  var resting: seq[Slot]
  for c, chunk in flow.chunks:
    if not flow.is_chunk_near[c]: continue
    for (view, u) in chunk.slotsChunk:
      if not view.is_loaded[u]: continue
      let
        element = view.elements[u]
        r = element.rect
        (top, bottom) = (r.top.to(float), r.bottom.to(float))
      if bottom > 0 and top < height:
        if view.isUnlooked(u): result.add (farLine(top, bottom, place), (view, u))
      elif not element.isResting and element != chosen and element != caret and
          not view.isTyped(u):
        view.heights[u] = bottom - top
        resting.add (view, u)
  flow.restingNow(resting)


proc lookedAnew(flow: Flow) =
  ## punji le cnino se jarco ro pagbu to `#1489` .e `#1948` toi
  ##   .i ti zbasu no valsi gi'e basti no valsi
  ##   .i le pagbu poi vasru le linji poi se jgari cu cenba ca le gunka be le nu danre
  ##   .i ro drata cu cenba ba le bavla'i pixra to `loadLater` toi
  ##   .i pa valsi poi ca'o se ciska cu mulno ca la'e di'u
  ##   .i ki'u bo le linji be ri cu cmene ta'i le pu se tcidu
  inc flow.revision
  flow.is_looked = true
  flow.place_drawn = none((float, float, float))
  if IS_COMPOSING:
    flow.loadAsked
    return
  wordClosed()
  placedNow()
  let line = flow.lineWatched
  var looks = flow.unseenRested(if line.isSome: line.get.top else: 0.0)

  # le pagbu poi vasru le linji cu pamoi cenba
  #   .i ba bo ro pagbu poi binxo lo se viska cu sisti lo nu surla gi'e jarco le pu se jarco
  looks.sort(proc(a, b: (float, Slot)): int = cmp(a[0], b[0]))
  flow.relooked(looks.mapIt(it[1]), MS_LOOKED)
  if line.isSome: lineHeld(line.get)
  flow.viewFilled(line)
  flow.chosenKept
  flow.loadLater


proc switched(flow: Flow, layer: Layer, is_shown: bool) =
  ## jarco ja mipri `layer` to `lookedAnew` toi
  HIDDEN = if is_shown: HIDDEN and not layer.bit else: HIDDEN or layer.bit
  if not flow.isNil: flow.lookedAnew


proc coloured(flow: Flow, is_shown: bool) =
  ## jarco ja mipri lo skari be lo valsi .e lo linji to `#2368` toi
  ##   .i pa skari cu galfi le stuzi be no da
  ##   .i se ki'u bo ro pagbu poi se viska cu cenba ca le gunka be le nu danre
  ##   .i ro drata pagbu poi jibni cu cenba ba le bavla'i pixra to `relooked` toi
  ##   .i ro darno pagbu cu cenba ca lo nu ri binxo lo jibni
  ##   .i ki'u bo le skami da'i cu pixra ro pagbu ze'a `18–20 ms` ca pa pixra to `#1489` toi
  ##   .i ji'a le mlana .e le liste be lo valsi poi se sisku cu cenba
  ##   .i le liste be ro skari cu stali ki'u lo nu ri ctuca lo nu pa skari cu sinxa ma kau
  let was = HIDDEN
  HIDDEN = if is_shown: HIDDEN and not Layer.Colours.bit else: HIDDEN or Layer.Colours.bit
  for id in [cstring("side"), "palette-list"]:
    byId(id).toggled(CLASS_HIDDEN[Layer.Colours], not is_shown)
  if flow.isNil or was == HIDDEN: return
  let height = heightView()
  var seen: seq[Slot]  # ro stuzi cu se tcidu pu lo nu ciska ki'u lo nu le skami na ganra
  for c, chunk in flow.chunks:
    if not flow.is_chunk_near[c]: continue
    for (view, u) in chunk.slotsChunk:
      if not view.is_loaded[u]: continue
      let r = view.elements[u].rect
      if r.bottom.to(float) > 0 and r.top.to(float) < height: seen.add (view, u)
  for (view, u) in seen:
    if view.elements[u].isColourless: view.elements[u].recoloured
  flow.place_drawn = none((float, float, float))
  flow.loadLater


proc lettered(flow: Flow, font: Font) =
  ## cuxna le lertai be lo lerfu pe la zbalermorna to `#2342D1` toi
  ##   .i no pagbu cu cenba va'o lo nu le papri cu jarco lo latmo lerfu
  FONT_SHOWN = font
  if not flow.isNil and fontSeen() > 0: flow.lookedAnew


proc spelled(flow: Flow, is_shown: bool) =
  ## jarco ja mipri lo latmo lerfu bu'u le gapru to `#2398` toi
  ##   .i no pagbu cu cenba va'o lo nu le papri cu jarco lo latmo lerfu
  ##   .i no valsi cu cenba lo ka ganra to `filtered` pe `tools/spellings.nim` toi
  HIDDEN = if is_shown: HIDDEN and not Layer.Spelling.bit else: HIDDEN or Layer.Spelling.bit
  if not flow.isNil and fontSeen() > 0: flow.lookedAnew


proc placedLater() =
  ## cpedu lo nu `placedNow` cu gunka ba lo nu le mlana cu se pixra to `#1489` toi
  ##   .i ki'u bo le skami cu ganra ro linji pe le se viska ca `cutNow`
  ##   .i se ki'u bo le karda na denpa le nu ganra
  ##   .i ji'a pa nu tcidu pa stuzi ba lo nu pixra cu rinka no nu ganra
  ##   .i le se jdima cu du lo nu le mlana cu cpana le se ciska ze'a pa pixra
  TOP_CHOSEN = NaN
  if IS_PLACE_PENDING: return
  IS_PLACE_PENDING = true
  discard framed(Work.Drawing, proc() = discard later(Work.Drawing, placedNow, 0))


proc sided(flow: Flow) =
  ## kalri ja ganlo le mlana to `#1519` .e `#1920` toi
  ##   .i le mlana cu kalri va'o lo nu pa valsi .a pa linji cu se cuxna .a lo nu le tricu cu kalri
  ##   .i va'o lo nu `IS_BEHIND` cu jetnu kei le se ciska cu cnita le mlana gi'e na cenba
  let side: Side = (is_card: flow.clicked.isSome or IS_LOOKED_UP, is_structure: IS_STRUCTURE,
      is_behind: IS_BEHIND)
  if side == SIDE_SHOWN: return
  SIDE_SHOWN = side
  for page in DOCUMENT_PAGE.queryAll(".page"):
    if side.is_card: page.toggled("met", true)
    for (name, is_on) in [(cstring("carded"), side.is_card),
        ("structured", side.is_structure), ("sided", side.is_card or side.is_structure)]:
      page.toggled(name, is_on)
  if side.cut != CUT_SHOWN or side.is_behind: placedLater()


proc caretReleased() =
  ## sisti lo nu jgari le linji pe le korbi va'o lo nu da poi na du le papri cu muvdu le se viska
  ##   .i mu'a lo nu sisku sepi'o le samtci cu muvdu ri gi'e rinka no nu danre to `#1561` toi
  ##   .i pa nu muvdu le se viska po'o cu muvdu le linji pe le korbi ta'i le mintu klani
  ##   .i ku'i pa nu cenba le ni clani be pa pagbu cu muvdu le linji ta'i pa drata klani
  ##   .i se ki'u bo le papri cu xruti le linji ba pa nu cenba po'o
  ##   .i ji'a le samtci cu ka'e muvdu le se viska `1 px` ki'u pa pagbu be `1 px` poi cenba le ni
  ##       clani be ro linji poi gapru
  ##   .i se ki'u bo pa cmalu nu muvdu cu sisti no nu jgari
  if now() >= TIME_HELD_END or IS_REVEALING: return
  let
    moved = scrolledAt() - SCROLL_HELD
    top = topNow(LINE_HELD.offset, LINE_HELD.is_early)
  if abs(moved) >= 2 and abs(top - LINE_HELD.top + moved) < 1: TIME_HELD_END = 0.0


proc movedBy(model: Model, shift: int, text: cstring): Model =
  ## le se tcidu poi ro stuzi be ke'a cu zenba `shift` gi'e se tcidu `text`
  result = Model(text: text, is_placed: model.is_placed)
  result.merged(model, shift)


proc toModelRead(paragraph: JsObject, s: int, text: cstring): JsObject =
  ## le se tcidu be pa ju'agri poi le gunka cu benji ke'a va'o lo nu `s` cu krasi le ju'agri
  ##   .i le krasi cu lidne le pamoi lerfu poi na kunti va'o lo nu le selci'a cu cfari lo kunti
  ##       linji po'o
  ##   .i ro liste be ri cu se dunda gi'e na se fukpi va'o ro drata
  ##   .i le se dunda cu na cmima `Model`
  ##   .i ki'u bo `result` pe `Model` cu fukpi ro da
  ##   .i la'e di'u cu se tcidu ne'i le samtci pe `JS`
  let shift = paragraph.s.to(int) - s
  if shift > 0: return paragraph.model.to(Model).movedBy(shift, text).toJs
  result = paragraph.model.cloned
  result.text = text


func isSame(a, b: Model): bool =
  ## jdice lo du'u re se tcidu be pa ju'agri cu mintu secau lo nu karbi lo klani be lo jgena
  a.words == b.words and a.bars == b.bars and a.places == b.places and
      a.converted == b.converted and a.stops == b.stops and a.is_placed == b.is_placed


proc paragraphRead(s, e: int): JsObject =
  ## le ju'agri pe `JOB_PARAGRAPHS` poi cfari ne'i le selci'a pe `s` bi'o `e` .a `nil`
  ##   .i ri dunda `nil` ji'a va'o lo nu le papri na pu cpedu le se tcidu be ri
  for paragraph in JOB_PARAGRAPHS:
    let at = paragraph.s.to(int)
    if at < s: continue
    return if (at < e or s == e) and not paragraph.model.isNull: paragraph else: nil
  nil


proc modelsMoved(views: seq[View], text: cstring, starts: seq[int]): seq[Model] =
  ## le se tcidu be ro ju'agri poi cfari bu'u `starts` ne'i `text`
  ##   .i ri se lebna le se tcidu be `views` gi'e muvdu ja'i ro nu cenba to `shifted` toi
  ##   .i va'o lo nu pa ju'agri cu basti pa ju'agri kei no da cu se jorne gi'a se fendi
  if views.len == 1 and starts.len == 1:
    let (low, high, inserted) = diff(views[0].model.text, text)
    return @[views[0].model.shifted(low, high, inserted, text)]
  var joined = Model(text: cstring(""), is_placed: views.len == 0 or views[0].model.is_placed)
  for view in views:
    joined.merged(view.model, joined.text.lengthUnits)
    joined.text = joined.text.join(view.model.text)
  let (low, high, inserted) = diff(joined.text, text)
  joined.shifted(low, high, inserted, text).cut(starts)


proc viewsNew(views: seq[View], starts: seq[int], ending: int): seq[View] =
  ## ro ju'agri poi cfari bu'u `starts` gi'e basti `views`
  ##   .i le romoi be ri cu fanmo bu'u `ending`
  ##   .i pa ju'agri poi le gunka pu tcidu ke'a cu ponse le se tcidu be ri
  ##   .i ro drata cu ponse le se tcidu poi muvdu to `modelsMoved` toi
  let is_answered = IS_JOB_PENDING and TEXT_ASKED == TEXT_CURRENT
  var models: seq[Model]
  for k, s in starts:
    let
      e = if k < starts.high: starts[k + 1] else: ending
      paragraph = if is_answered: paragraphRead(s, e) else: nil
    if not paragraph.isNil:
      result.add initView(paragraph.toModelRead(s, TEXT_CURRENT.slice(s, e)).to(Model), s)
      continue
    if models.len == 0:
      models = modelsMoved(views, TEXT_CURRENT.slice(starts[0], ending),
          starts.mapIt(it - starts[0]))
    result.add initView(models[k], s)


proc paragraphsPaired(flow: Flow, text: cstring, starts: seq[int]): seq[int] =
  ## le stuna'u be pa ju'agri pe le pixra poi stali le ju'agri pe `text` .a li -1
  ##   .i `starts` cu krasi ro ju'agri be `text` ki'u lo nu le te pilno cu nitcu ri ji'a
  ##   .i pa ju'agri cu stali va'o lo nu no nu cenba cu pencu ri kei .e lo nu le krasi .e le fanmo
  ##       be ri cu mintu le krasi .e le fanmo be pa ju'agri be `text`
  ##   .i ki'u bo pa kunti lerfu cu ka'e fendi ja jorne lo ju'agri
  ##   .i `wantedIn` .e `splicesPending` cu pilno ti
  ##   .i se ki'u bo le papri cu cpedu lo nu tcidu ro ju'agri poi basti pa pu ju'agri
  ##   .i `text` cu ka'e na du le ca selci'a va'o lo nu le papri cu cpedu pu lo nu basti
  let
    is_same = text == TEXT_CURRENT
    size = text.lengthUnits
    (low, high, inserted) = if is_same: (size, size, cstring("")) else: diff(TEXT_CURRENT, text)
    d = inserted.lengthUnits - (high - low)
  template moved(at: int): int = (if at > high: at + d else: min(at, low))
  var i = 0
  for k, s in starts:
    result.add -1
    let ending = if k < starts.high: starts[k + 1] else: size
    while i < flow.views.len and (let view = flow.views[i]; view.s.moved <= s):
      let e = view.s + view.model.text.lengthUnits
      inc i
      if view.s.moved < s or view.is_touched or view.is_last != (k == starts.high): continue
      if not is_same and view.s <= high and e >= low: continue
      if e.moved != ending: continue
      result[^1] = i - 1
      break


proc splicesPending(flow: Flow): seq[Splice] =
  ## ro ju'agri poi pa nu cenba cu galfi ke'a .e ro ju'agri poi basti ri to `#1489D10 b` toi
  ##   .i ti sisku ro krasi be lo ju'agri ne'i le mulno selci'a
  let
    starts = TEXT_CURRENT.startsParagraph
    paired = flow.paragraphsPaired(TEXT_CURRENT, starts)
  var (i, k) = (0, 0)
  while i < flow.views.len or k < starts.len:
    if k < starts.len and paired[k] == i:
      inc i
      inc k
      continue
    let (a, first) = (i, k)
    while k < starts.len and paired[k] < 0: inc k
    i = if k < starts.len: paired[k] else: flow.views.len
    let ending = if k < starts.len: starts[k] else: TEXT_CURRENT.lengthUnits
    result.add Splice(a: a, b: i, views: if k == first: newSeq[View]()
      else: viewsNew(flow.views[a..<i], starts[first..<k], ending))


proc drawnAnew(keep: Option[(int, int, bool)], is_moved: bool) =
  ## pixra ro ju'agri za'u re'u gi'e punji le cuxna fi le stuzi `keep`
  ##   .i ro ju'agri poi pa nu cenba cu galfi ke'a cu se basti pu la'e di'u
  ##   .i ro drata cu ponse le se tcidu be vo'a
  if IS_COMPOSING: return
  if not is_moved: heightKept()
  var views: seq[View]
  if DRAWING.isNil:
    let starts = TEXT_CURRENT.startsParagraph
    views = viewsNew(@[], starts, TEXT_CURRENT.lengthUnits)
  else:
    var at = 0
    for splice in DRAWING.splicesPending & @[Splice(a: DRAWING.views.len, b: DRAWING.views.len)]:
      for view in DRAWING.views[at..<splice.a]: views.add initView(view.model, view.s)
      views.add splice.views
      at = splice.b
  views.drawnWhole(is_same = not is_moved)
  if is_moved: DRAWING.is_moved = true
  drawnAround(keep)


proc drawnPending*() =
  ## pixra le linji pe le selci'a poi pu se ciska
  ##   .i pa se tcidu pe le gunka poi tcidu le ca selci'a cu se pixra
  ##   .i va'o lo nu no ri zvati kei le linji poi muvdu ja'i ro nu ciska cu se pixra
  ##   .i ro ju'agri poi no nu ciska cu cenba ke'a cu stali
  if not IS_DRAW_PENDING or IS_COMPOSING: return
  (IS_DRAW_PENDING, IS_WORD_OWED) = (false, false)
  let
    top = caretTop(EDITOR)
    is_answered = IS_JOB_PENDING and TEXT_ASKED == TEXT_CURRENT
  DRAWING.spliced(DRAWING.splicesPending, TEXT_CURRENT.lengthUnits, is_now = not is_answered)
  if is_answered:
    jobShown(JOB_PARAGRAPHS, JOB_WAITING, top)
    return
  # pa se tcidu pe pa drata selci'a cu se vimcu to `textWanted` toi
  #   .i ku'i le papri cu cpedu lo nu tcidu le ca selci'a
  #   .i va'o lo nu le gunka ca'o tcidu kei le bavla'i pagbu be pa drata selci'a cu cfari le cnino
  #       nu tcidu gi'e se pixra no roi to `started` toi
  drawnAround(none((int, int, bool)))
  if IS_JOB_PENDING:
    IS_JOB_PENDING = false
    asked(TEXT_CURRENT)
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
  if CARET_TYPED < 0 and IS_JOB_PENDING and TEXT_ASKED == TEXT_CURRENT: drawnPending()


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

proc storedTo(key, value: cstring): bool {.discardable, importjs: "(function(k, v) { try { " &
    "localStorage.setItem(k, v); return true; } catch (e) { return false; } })(#, #)".}
  ## ralte `value` bu'u `key` gi'e jdice lo du'u le samtci cu curmi
proc unstored(key: cstring) {.importjs: "(function(k) { try { " &
    "localStorage.removeItem(k); } catch (e) {} })(#)".}
  ## vimcu le vreji `key`
proc wall(): cstring {.importjs: "String(Date.now())".}
  ## le temci pe le junla to `ms` toi ta'i lo selci'a
  ##   .i ri zmadu le traji `int` bu'u `JavaScript`
  ##   .i se ki'u bo ri cu selci'a
  ##   .i `now` cu cfari ca lo nu le papri cu cfari
  ##   .i se ki'u bo `now` na ka'e porsi lo se ciska be re papri
proc trimmed(text: cstring): cstring {.importjs: "#.trim()".}
  ## le selci'a poi se vimcu lo kunti pe le krasi .e le fanmo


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
    text = TEXT_CURRENT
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


proc settingsWritten()


proc left() =
  ## ralte le ca selci'a .e le stuzi be le korbi ca lo nu le prenu cu cliva le papri
  ##   .i ji'a pa selci'a poi na cenba cu romoi se ralte
  ##   .i se ki'u bo le papri cu kalri ta'i le selci'a .e le stuzi poi le prenu pu catlu ke'a
  ##   .i pa vreji poi pa drata papri pu cenba ke'a cu stali
  kept()
  if TIMER_SETTINGS != 0: settingsWritten()
  if KEPT_TEXT.lengthUnits > 0 and KEPT_TEXT == TEXT_CURRENT and
      KEPT_KEY.toKept.text == KEPT_TEXT: storedTo(KEPT_KEY, KEPT_TEXT.recorded)


proc keptLater() =
  ## cpedu lo nu ralte le ca selci'a ba lo nu le prenu cu sisti lo nu ciska ze'a `PAUSE_KEPT`
  ##   .i pa selci'a poi na ponse pa vreji cu cpacu pa cnino vreji
  ##   .i va'o lo nu pa nu fukpi cu denpa kei le nu denpa cu mulno le valsi poi ca'o se ciska ji'a
  ##   .i ki'u bo le gunka na tcidu le valsi pu la'e di'u
  ##   .i da'i le prenu cu tirna no danfu
  if KEPT_KEY.lengthUnits == 0:
    KEPT_KEY = cstring(PREFIX_KEPT).join(wall())
    KEPT_TEXT = ""
  IS_KEEP_PENDING = true
  unlater(TIMER_KEPT)
  TIMER_KEPT = later(Work.Typing, proc() =
    kept()
    if COPY_AWAITED != Copy.None and not IS_COMPOSING: wordClosed(), PAUSE_KEPT)


proc changed(text: cstring, a: int, f = -1, is_shown = false) =
  ## cenba le selci'a gi'e pixra lo se tcidu poi muvdu gi'e cpedu lo nu tcidu
  ##   .i le selci'a cu se jarco ca le nu cenba to `textPatched` toi
  ##   .i ku'i le linji cu se pixra ca lo nu le gunka cu dunda le se tcidu be le selci'a
  ##       to `jobShown` toi
  ##   .i va'o lo nu `is_shown` jetnu kei le stuzi cu jarco le selci'a
  ##   .i se ki'u bo le papri cu pixra ro da ca le nu cenba
  ##   .i va'o lo nu pa nu cenba cu vasru so'i linji fanmo kei le papri cu pixra ro ju'agri poi
  ##       cenba ca le nu cenba
  ##   .i le papri cu cpedu lo nu tcidu pu lo nu pixra
  ##   .i ki'u bo le gunka cu tcidu ca lo nu le papri cu pixra to `#1457D4 a` toi
  ##   .i ku'i le se viska poi le se cpedu cu vasru ke'a cu se facki ta'i le pu pixra
  aheadNow()
  let
    (low, high, inserted) = diff(TEXT_CURRENT, text)
    keep = some((a, if f < 0: a else: f, false))
    typed = if is_shown: -1 else: CARET_TYPED
    is_patched = not is_shown and textPatched(low, high, inserted)
  if not is_patched:
    asked(textWanted(text, typed))
    if not DRAWING.isNil:
      DRAWING.startsMoved(unitOpened(low), high, inserted.lengthUnits - (high - low))
  inc EDITS
  (TEXT_CURRENT, IS_ASKED_AGAIN) = (text, false)
  (LINE_HELD.offset, TIME_HELD_END) = (-1, 0.0)  # pa cnino selci'a cu ponse no linji poi se jgari
  # le karda be pa valsi poi na zvati le se ciska cu ganlo ca le bavla'i pixra to `sided` toi
  IS_LOOKED_UP = false
  STACK.setLen 0
  paused()
  if is_patched:
    DRAWING.is_moved = true
    EDITOR.toggled("empty", text.lengthUnits == 0)
    selected(a, if f < 0: a else: f)
    IS_DRAW_PENDING = true
    asked(textWanted(text, CARET_TYPED))
    if CARET_TYPED < 0: aheadLater()
    elif low < high:
      # pa nu vimcu cu ka'e muvdu pa darno pagbu le se viska gi'a xruti le selci'a poi pu se tcidu
      DRAWING.place_drawn = none((float, float, float))
      DRAWING.loadAsked
    return
  if DRAWING.isNil or is_shown:
    drawnAnew(keep, is_moved = true)
    return

  # pa valsi poi ca'o se ciska cu stali ca lo nu le papri cu pixra pa ju'agri to `#1489D7` toi
  #   .i ki'u bo pa lerfu poi cfari pa kunti linji cu skari no valsi
  #   .i le se jdima cu du lo nu le pamoi lerfu be ri cu pixra le ju'agri
  DRAWING.is_moved = true
  DRAWING.spliced(DRAWING.splicesPending, TEXT_CURRENT.lengthUnits, is_now = true)
  drawnAround(keep)
  (CARET_TYPED, IS_DRAW_PENDING) = (typed, typed >= 0)


proc replaced(text: cstring, key: cstring = "", caret = 0) =
  ## basti le ca selci'a pa mupli .a pa se ciska be le prenu .a pa kunti selci'a to `#1561` toi
  ##   .i le gunka cu tcidu ri to `changed` toi
  ##   .i se ki'u bo le papri cu denpa no nu tcidu
  ##   .i le pu selci'a cu stali le samtci gi'e xruti ca lo nu xruti pa nu cenba
  ##   .i va'o lo nu le mupli pu se jarco kei le papri cu jarco le krasi be ri po'o
  if text == TEXT_CURRENT:
    SELF.scrollTo(0, 0)
    return
  kept()
  UNDO.add Edit(text: TEXT_CURRENT, a: max(0, CARET_KEPT), f: max(0, CARET_KEPT), key: KEPT_KEY)
  REDO.setLen 0
  (LAST_TYPE, LAST_AT, LAST_TIME) = (cstring(""), -1, 0.0)
  (KEPT_KEY, KEPT_TEXT) = (key, if key.lengthUnits == 0: cstring("") else: text)
  # le papri cu jarco le krasi be le cnino selci'a .a le linji pe le korbi
  #   .i ri jgari no pu linji
  (ANCHOR_KEPT, CARET_KEPT, IS_EARLY_KEPT, TIME_HELD_END) = (caret, caret, false, 0.0)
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
  asked(TEXT_CURRENT)
  answeredAhead()


const KINDS_TYPED = [cstring("insertText"), "deleteContentBackward", "deleteContentForward",
    "deleteWordBackward", "deleteWordForward"]
  ## lo klesi be lo nu ciska poi pa valsi cu ca'o se ciska ba ke'a to `#1489D7` toi
  ##   .i pa nu cpacu .a pa nu xruti .a pa nu vimcu fi le vreji cu ciska no valsi


proc edited(low, high: int, inserted: cstring, kind: cstring, was: Option[(int, int, bool)]) =
  ## basti le pagbu be le selci'a `inserted`
  ##   .i lo lerfu poi se ciska ba lo lerfu cu se xruti kansa
  aheadNow()  # pu lo nu `CARET_TYPED` cu cenba ki'u lo nu `answeredAhead` cu tcidu `CARET_TYPED`
  if IS_DRAW_PENDING and CARET_TYPED < 0: IS_WORD_OWED = true
  let
    old = TEXT_CURRENT
    time = now()
  if low == high and inserted.lengthUnits == 0:
    wordClosed()
    drawnPending()
    selected(low, low)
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
  #   .i ji'a so'o valsi poi klama ta'i pa nu ciska cu mulno to `#1782` toi
  let
    text = old.slice(0, low).join(inserted).join(old.slice(high, old.lengthUnits))
    at = low + inserted.lengthUnits
  CARET_TYPED = if kind in KINDS_TYPED and not is_space and at > 0 and not text.isSpace(at - 1): at
    else: -1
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
      else: (TEXT_CURRENT.lengthUnits, TEXT_CURRENT.lengthUnits)
  goal.add Edit(text: TEXT_CURRENT, a: a, f: f, key: KEPT_KEY)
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
  if text == TEXT_CURRENT:
    drawnAnew(some((caret, caret, false)), is_moved = false)
    if DRAWING.is_moved and not (IS_BUSY or IS_WANTED): asked(TEXT_CURRENT)
    return
  keptLater()
  UNDO.add Edit(text: TEXT_CURRENT, a: if was.isSome: was.get[0] else: caret,
      f: if was.isSome: was.get[1] else: caret, key: KEPT_KEY)
  REDO.setLen 0
  (LAST_TYPE, LAST_AT, LAST_TIME) = (cstring(""), -1, 0.0)
  changed(text, caret, is_shown = true)



#[ ni'o ni'o ni'o lo nu tcidu ne'i le gunka ]#

proc toModelJob(paragraphs: seq[JsObject], waiting: int): Model =
  ## le se tcidu be ro ju'agri pe `paragraphs` ta'i pa se tcidu
  ##   .i ri fukpi ro valsi .e ro linji pe ro ju'agri
  ##   .i se ki'u bo `partFirst` po'o cu pilno ri
  result = Model(text: TEXT_ASKED, is_placed: true, waiting: waiting)
  for paragraph in paragraphs:
    if not paragraph.model.isNull: result.merged(paragraph.model.to(Model), paragraph.s.to(int))


proc jobShown(added: seq[JsObject], waiting: int, top_held = NaN) =
  ## basti ro ju'agri pe `added` ne'i le pixra to `#1457D4 a` toi
  ##   .i ro ju'agri poi mintu le se tcidu be ri cu stali le dacti .e le linji be vo'a
  ##   .i ti sutra pluta ca ro pagbu be lo se spuda
  ##   .i le temci cu zenba ta'i le klani be lo ju'agri pe `added` po'o to `#1489D10 b` toi
  ##   .i ku'i le linji poi kancu ro valsi cu sumji lo namcu be ro ju'agri to `status` toi
  ##   .i ro pixra pe ti cu jgari le linji pe le korbi bu'u `top_held` to `#1489D5 c` toi
  ##   .i ki'u bo pa pagbu poi klama ba le temci pe `TIME_HELD` cu muvdu no linji pe le korbi
  ##   .i va'o lo nu le ca selci'a cu na du le selci'a pe le nu tcidu kei le papri cu cpedu pa
  ##       cnino nu tcidu
  ##   .i ji'a le papri cu cpedu pa cnino nu tcidu va'o lo nu pa ju'agri cu na se tcidu ba lo nu
  ##       le se spuda cu mulno to `IS_ASKED_AGAIN` toi
  IS_JOB_PENDING = false
  let flow = DRAWING
  if IS_COMPOSING or flow.isNil: return
  if TEXT_CURRENT != TEXT_ASKED:
    if not (IS_BUSY or IS_WANTED): asked(TEXT_CURRENT)
    return

  # le papri cu basti ro ju'agri poi na mintu le se tcidu be ri po'o
  let top = if top_held.isNaN: caretTop(EDITOR) else: top_held
  var splices: seq[Splice]
  for paragraph in added:
    if paragraph.model.isNull: continue
    let
      view = viewAt(paragraph.s.to(int))
      model = paragraph.toModelRead(view.s, view.model.text)
    if view.model.isSame(model.to(Model)): view.toJs.model = model
    else:
      splices.add Splice(a: view.at, b: view.at + 1, views: @[initView(model.to(Model), view.s)])
  flow.waiting = waiting
  flow.spliced(splices, TEXT_CURRENT.lengthUnits, is_now = false)

  # pa nu xruti cu ka'e xruti le selci'a poi le gunka ca'o tcidu ke'a to `asked` toi
  #   .i ca la'e di'u le se spuda cu vasru no ju'agri poi le nu xruti cu basti ke'a
  #   .i le romoi pagbu cu ka'e vasru ro ju'agri poi denpa gi'e lidne le se spuda poi mulno
  #   .i se ki'u bo le papri cu cpedu no da ze'a lo nu le gunka ca'o tcidu to `IS_BUSY` toi
  flow.is_moved = waiting == 0 and not (IS_BUSY or IS_ASKED_AGAIN) and
      flow.views.anyIt(it.model.is_moved)
  if flow.is_moved:
    IS_ASKED_AGAIN = true
    asked(TEXT_CURRENT)
  drawnAround(none((int, int, bool)))
  caretHeld(top)


proc paragraphsTaken(id: int, added: seq[JsObject], waiting: int) =
  ## jmina ro ju'agri pe `added` le se tcidu pe le nu tcidu `id` gi'e pixra ri to `#1457D4 a` toi
  ##   .i pa pagbu pe le ca selci'a poi klama ca lo nu le nu pixra cu denpa cu se pixra ta'i
  ##       `drawnPending`
  ##   .i ki'u bo le papri na pixra le linji pu lo nu le gunka cu tcidu le ca selci'a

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
  if IS_DRAW_PENDING and not IS_COMPOSING and TEXT_CURRENT == TEXT_ASKED:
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
    flow = DRAWING
    whole = 0 .. TEXT_CURRENT.lengthUnits
  if flow.isNil or flow.chunks.len == 0: return whole
  let
    rect = EDITOR.rect
    height = heightView()
  if rect.bottom.to(float) <= 0 or rect.top.to(float) >= height: return whole

  # le pamoi girzu .e le pamoi pagbu poi le cnita be ke'a cu zvati le se viska
  #   .i le papri cu sisku le girzu pu le pagbu to `WORDS_CHUNK` toi
  #   .i ki'u bo ri tcidu le stuzi be no pagbu pe pa darno girzu
  proc last(nodes: seq[JsObject], low: int): int =
    ## le romoi dacti pe `nodes` poi le gapru be ke'a cu zvati le se viska .a le dacti `low`
    var (a, b) = (low, nodes.high)
    while a < b:
      let middle = (a + b + 1) div 2
      if nodes[middle].rect.top.to(float) < height: a = middle else: b = middle - 1
    a
  let
    c = flow.chunks.firstSeen
    units = flow.chunks[c].childrenOf
    u = units.firstSeen
    c_last = flow.chunks.last(c)
    units_last = if c_last == c: units else: flow.chunks[c_last].childrenOf
    opened = units[u].openingUnit
    next = units_last[units_last.last(if c_last == c: u else: 0)].unitBeyond(1)
    ending = if next.isNil: whole.b else: next.openingUnit
  min(opened, whole.b) .. max(opened, min(ending, whole.b))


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


proc wantedIn(text: cstring): seq[int] =
  ## le krasi .e le fanmo be ro porsi be lo ju'agri pe `text` poi le papri na djuno le se tcidu be
  ##     ke'a to `#1489D10 b` toi
  ##   .i le gunka cu tcidu no drata ju'agri gi'e benji no drata ju'agri
  ##   .i `text` cu ka'e vasru pa kunti lerfu poi na zvati le ca selci'a to `textWanted` toi
  ##   .i ri cu se tcidu pa ju'agri poi pa pu ju'agri cu ba stali ke'a gi'e pu se tcidu po'o
  ##       to `paragraphsPaired` toi
  if DRAWING.isNil: return @[0, text.lengthUnits]
  let
    starts = text.startsParagraph
    paired = DRAWING.paragraphsPaired(text, starts)
  for k, s in starts:
    if paired[k] >= 0 and not DRAWING.views[paired[k]].model.is_moved: continue
    let ending = if k < starts.high: starts[k + 1] else: text.lengthUnits
    if result.len > 0 and result[^1] == s: result[^1] = ending
    else: result.add [s, ending]


proc sent() =
  ## dunda le selci'a poi cpedu lo nu tcidu le gunka
  IS_BUSY = true
  IS_WANTED = false
  inc ASKED
  let ask = emptyObject()
  ask.id = ASKED
  ask.text = WANTED
  ask.wanted = wantedIn(WANTED)
  (TEXT_ASKED, IS_JOB_PENDING) = (WANTED, false)
  VIEW_ASKED = viewShown()
  ask.view_a = VIEW_ASKED.a
  ask.view_b = VIEW_ASKED.b
  PART_FIRST = (-1, 0, newSeq[JsObject]())
  WORKER.postMessage(ask)


proc readHere() =
  ## tcidu ne'i le papri va'o lo nu ri ponse no gunka
  ##   .i ri tcidu ro ju'agri poi se cpedu pu lo nu pixra
  IS_WANTED = false
  inc ASKED
  (TEXT_ASKED, IS_JOB_PENDING) = (WANTED, false)
  JOB_CURRENT = initJob(ASKED, WANTED, wantedIn(WANTED), viewShown())
  template job: untyped = JOB_CURRENT
    ## datcme `JOB_CURRENT` ki'u lo nu `pieceMade` ba pilno ri
  for k in job.order:
    if not job.sent[k] and not job.isHeld(k): discard job.paragraphRead(k, Inf)
  (PARAGRAPHS_READ, SENTENCES_READ) = (job.reads, job.sentences_read)
  let answer = job.posted(is_part = false)
  job.heldPruned
  paragraphsTaken(ASKED, answer.paragraphs.to(seq[JsObject]), 0)


proc asked(text: cstring) =
  ## cpedu lo nu tcidu le selci'a ne'i le gunka
  ##   .i va'o lo nu le papri cu ponse no gunka kei le papri cu tcidu ba lo nu le nu ciska cu denpa
  WANTED = text
  IS_WANTED = true
  # pa selci'a poi le gunka ca'o tcidu ke'a gi'a pu tcidu ke'a cu se tcidu no roi to `#1489D7` toi
  #   .i ki'u bo pa kunti lerfu poi le gunka pu tcidu ke'a cu cpedu no nu tcidu
  if text == TEXT_ASKED and (IS_BUSY or IS_JOB_PENDING):
    IS_WANTED = false
    return
  if not WORKER.isNil:
    if not IS_BUSY: sent()
    return
  unlater(TIMER)
  TIMER = later(Work.Reading, proc() =
    if IS_WANTED: readHere(), PAUSE)


proc piecesTaken(answer: JsObject)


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
      if not event.data.kind.isUndefined:
        event.data.piecesTaken
        return
      let
        data = event.data
        id = data.id.to(int)
        is_part = data.is_part.to(bool)
      (PARAGRAPHS_READ, SENTENCES_READ) = (data.reads.to(int), data.sentences_read.to(int))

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
      if is_part and PART_FIRST.reads < 0:
        PART_FIRST = (PARAGRAPHS_READ, data.waiting.to(int), JOB_PARAGRAPHS)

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
      (IS_BUSY, IS_PIECE_PENDING) = (false, false)
      asked(TEXT_CURRENT)
  # le gunka cu tcidu le selci'a poi le papri cu cpedu ke'a pu lo nu ri se zbasu
  #   .i ki'u bo pa nu tcidu ne'i le papri da'i cu basti le nu tcidu poi le gunka cu ca'o fasnu
  WORKER = worker
  unlater(TIMER)
  if IS_WANTED: sent()



#[ ni'o ni'o ni'o lo se zukte pe le papri pe lo nu ciska ]#

proc caretWord(): Option[Key] =
  ## le valsi poi le korbi cu zvati ke'a
  ##   .i va'o lo nu le korbi cu zvati no valsi kei le valsi poi lidne le korbi cu se cuxna
  ##   .i va'o lo nu le korbi cu zvati lo bartu be le selci'a kei le stuzi `CARET_KEPT` cu se pilno
  ##   .i dunda no da va'o lo nu le selci'a cu vasru no valsi .a lo nu le korbi pu zvati no stuzi
  ##   .i pa valsi poi ca'o se ciska cu pixra no da to `#1489D7` toi
  if CARET_TYPED < 0: drawnPending()
  let
    chosen = selectionOffsets()
    at = if chosen.isSome: chosen.get[1] else: CARET_KEPT
  if at < 0 or DRAWING.isNil: return none(Key)
  var view = viewAt(at)
  while not view.isNil:
    template model: untyped = view.model
    var found = -1
    for i in 0..<model.words.len:
      if view.s + model.words[i].s <= at: found = i
    if found >= 0: return some(Key(view: view, is_word: true, index: found))
    view = view.viewBeyond(-1)
  # le korbi cu lidne le pamoi valsi be le selci'a
  for other in DRAWING.views:
    if other.model.words.len > 0: return some(Key(view: other, is_word: true, index: 0))
  none(Key)


func contains(outer, inner: Key): bool =
  ## jdice lo du'u le valsi `inner` cu pagbu `outer`
  outer.view == inner.view and inner.index in outer.wordsIn


proc returned(should_show = true) =
  ## xruti le cuxna pe le batke le selci'a ba pa nu cuxna pa pagbu to `#1561` toi
  ##   .i ba ri le korbi cu zvati le se cuxna
  ##   .i se ki'u bo le batke pe lo nu ciska cu zukte bu'u le stuzi poi le prenu cu catlu ke'a
  ##   .i ku'i le korbi poi zvati ne'i le se cuxna cu na muvdu
  ##   .i va'o lo nu `should_show` na jetnu kei le papri cu na muvdu ki'u lo nu le prenu cu catlu
  ##       le tricu .a le se cuxna
  ##   .i pa nu pencu cu rinka no da to `IS_TOUCHED` toi
  ##   .i `revealed` cu muvdu le papri ne'i lo cmalu skami va'o lo nu pa karda cu kalri
  ##   .i se ki'u bo le vi nu xruti cu na sisti le nu muvdu
  if IS_TOUCHED or EDITOR.isNull: return
  # le samtci cu punji le korbi le krasi ca lo nu le selci'a cu cpacu le cuxna pe le batke
  #   .i se ki'u bo le stuzi be le cuxna cu se tcidu pu ri
  let is_outside = selectionOffsets().isNone
  EDITOR.focusedStill
  if is_outside: selected(max(0, ANCHOR_KEPT), max(0, CARET_KEPT), IS_EARLY_KEPT)
  # `caretWord` cu pixra le se tcidu poi denpa
  #   .i se ki'u bo le se cuxna cu se tcidu ba ri to `#1489` toi
  #   .i ki'u bo le cnino pixra cu ka'e ponse no se cuxna .a pa drata stuna'u be le valsi
  if not DRAWING.isNil and DRAWING.clicked.isSome:
    let word = caretWord()
    if DRAWING.clicked.isSome:
      let
        key = DRAWING.clicked.get
        at = key.view.s + key.view.model.words[key.wordFirst].s
      if word.isNone or word.get notin key: selected(at, at)
  # pa korbi poi se viska na rinka lo nu muvdu to `#1948` toi
  #   .i ki'u bo le liste be lo se zukte cu cpana le papri gi'e muvdu no da
  let
    is_revealed = isNarrow() and not DRAWING.isNil and DRAWING.clicked.isSome
    top = caretTop(EDITOR)
    head = max(viewTop(), DOCUMENT_PAGE.querySelector(".bar").rect.bottom.to(float))
  if should_show and not is_revealed and not (top >= head and
      top + REVEAL_GAP_FOOT <= viewBottom()): caretShown()


proc followed() =
  ## cuxna le valsi pe le korbi va'o lo nu pa karda cu kalri to `#1561` toi
  ##   .i se ki'u bo le karda cu ctuca ro valsi poi le korbi cu klama ke'a
  RAF_FOLLOWED = 0
  if DRAWING.isNil or DRAWING.clicked.isNone: return
  # `caretWord` cu pixra le se tcidu poi denpa gi'e se ki'u bo ka'e ganlo le karda to `#1657` toi
  let word = caretWord()
  if word.isNone or DRAWING.clicked.isNone or DRAWING.clicked == word: return
  STACK.setLen 0
  word.get.picked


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
  word.get.picked
  true


proc widened() =
  ## cuxna le valsi pe le korbi .a le linji poi traji lo ka cmalu gi'e vasru le se cuxna
  ##   .i le pu se cuxna cu se punji `STACK` mu'i `narrowed`
  if DRAWING.isNil or openedAtCaret() or DRAWING.clicked.isNone: return
  let
    chosen = DRAWING.clicked.get
    view = chosen.view
  var wider = -1
  if chosen.is_word:
    for bar in view.lookups.chains[chosen.index]:
      if wider < 0 or view.model.bars[bar].height < view.model.bars[wider].height: wider = bar
  else: wider = view.model.bars[chosen.index].parent
  if wider < 0: return
  STACK.add chosen
  Key(view: view, is_word: false, index: wider).picked


proc narrowed() =
  ## cuxna le pu se cuxna poi `widened` punji ke'a .a le pagbu poi vasru le korbi
  ##   .i cuxna le pamoi pagbu va'o lo nu no pagbu cu vasru le korbi
  if DRAWING.isNil or openedAtCaret() or DRAWING.clicked.isNone: return
  if STACK.len > 0:
    STACK.pop.picked
    return
  let word = caretWord()  # `caretWord` cu ka'e basti le ju'agri gi'e se ki'u bo pamoi
  if DRAWING.clicked.isNone or DRAWING.clicked.get.is_word: return
  let
    chosen = DRAWING.clicked.get
    parts = chosen.view.parted(chosen.index)
  if parts.len == 0: return
  var found = parts[0]
  for part in parts:
    if word.isSome and word.get in part: found = part
  found.picked


proc sidled(step: int) =
  ## cuxna le pagbu poi prula'i ja bavla'i le se cuxna ja'i `step`
  ##   .i ba bo `narrowed` cu cuxna no pu se cuxna
  if DRAWING.isNil or DRAWING.clicked.isNone: return
  let found = DRAWING.clicked.get.sibling(step)
  if found.isNone: return
  STACK.setLen 0
  found.get.picked


proc renamed() =
  ## ro linji cu cmene ta'i le cnino bangu .a le cnino klesi
  ##   .i le se cuxna cu stali
  ##   .i ki'u bo lo nu cuxna lo bangu .a lo pagbu be le pixra cu na ganlo le ctuca
  ##   .i ro valsi cu stali le dacti be vo'a to `lookedAnew` toi
  ##   .i le linji poi le prenu cu catlu ke'a cu stali le stuzi be vo'a to `#1948` toi
  ##   .i le karda be pa valsi poi na zvati le se ciska cu ganlo
  inc NAMES
  if DRAWING.isNil: return
  DRAWING.lookedAnew
  if IS_COMPOSING: return
  IS_LOOKED_UP = false
  DRAWING.carded(DRAWING.clicked)
  DRAWING.sided
  if not DRAWING.is_moved: DRAWING.status
  structured()
  piecesLater()
  placedNow()
  DRAWING.chosenKept


proc meant(is_meaning: bool) =
  ## cuxna lo cmene be lo stuzi .a lo klesi be ro sumti gi'e galfi ro cmene be ro linji
  ##     to `renamed` .e `#1186` toi
  IS_MEANING = is_meaning
  renamed()


var TIMER_QUOTES = 0
  ## le temci poi ro darno ju'agri be lo clani se sitna cu denpa ke'a to `quotesTurned` toi .a li 0


proc quotesWaiting(flow: Flow): seq[View] =
  ## ro ju'agri be lo clani se sitna poi denpa le tarmi poi `IS_QUOTE_APART` cu cuxna ke'a
  ##   .i pa ju'agri poi le selci'a be ke'a pu cenba cu cpacu le tarmi ca lo nu se tcidu
  flow.views.filterIt(it.is_quoting and it.is_quote_apart != IS_QUOTE_APART and not it.is_touched)


func far(view: View, seen: Slice[int]): int =
  ## le ni le ju'agri cu darno `seen` ta'i lo lerfu .a li 0 va'o lo nu ri pagbu ri
  max(0, max(seen.a - view.s - view.model.text.lengthUnits, view.s - seen.b))


proc quoteTurnedNow(flow: Flow, view: View) =
  ## `view` cu cpacu le tarmi poi `IS_QUOTE_APART` cu cuxna ke'a
  ##   .i pa pagbu poi na cenba le stuzi be vo'a cu jarco le pu pixra ze'a lo nu ri denpa
  ##   .i `spliced` cu cpedu lo bavla'i pixra
  ##   .i ti basti la'e di'u lo nu gunka poi bavla'i le pixra to `#1489` toi
  flow.spliced(@[Splice(a: view.at, b: view.at + 1, views: @[view.quoteTurned])],
      TEXT_CURRENT.lengthUnits, is_now = false)
  flow.loadLater


proc quotesTurned() =
  ## ro ju'agri be lo clani se sitna poi darno le se viska cu cpacu le tarmi poi
  ##     `IS_QUOTE_APART` cu cuxna ke'a
  ##   .i le traji jibni cu pamoi ze'a su'e `MS_LOOKED` ca ro nu gunka
  ##   .i da'i va'o lo nu ro ju'agri be `Alice` cu cpacu ri ca pa nu gunka kei ri cu temci `200 ms`
  ##   .i pa ju'agri poi se pixra cu fanmo le nu gunka
  ##   .i ki'u bo ro drata cu denpa lo nu ro pagbu be ri cu pixra
  ##   .i le linji poi le prenu cu catlu ke'a cu stali le stuzi be vo'a to `#1948` toi
  ##   .i ki'u bo pa ju'agri poi gapru cu cenba le ni clani be vo'a
  TIMER_QUOTES = 0
  let (flow, start, seen) = (DRAWING, now(), viewShown())
  if flow.isNil or IS_COMPOSING: return
  var waiting = flow.quotesWaiting
  waiting.sort(proc(a, b: View): int = cmp(a.far(seen), b.far(seen)))
  let line = flow.lineWatched
  var (count, is_drawn) = (0, false)
  while count < waiting.len and not is_drawn:
    if count >= 1 and (now() - start) * float(count + 1) > MS_LOOKED * float(count): break
    is_drawn = waiting[count].is_loaded.anyIt(it)
    flow.quoteTurnedNow(waiting[count])
    inc count
  if line.isSome: line.get.lineReturned
  flow.is_turning = count < waiting.len
  if not is_drawn: flow.quotesLater


proc quotesLater(flow: Flow) =
  ## cpedu lo nu `quotesTurned` cu gunka va'o lo nu su'o ju'agri cu denpa le cnino tarmi
  if flow.is_turning and TIMER_QUOTES == 0:
    TIMER_QUOTES = later(Work.Drawing, quotesTurned, 0)


proc quoteSeenTurned(flow: Flow): bool =
  ## le ju'agri poi se viska gi'e denpa gi'e traji lo ka jibni le linji poi se jgari cu cpacu le
  ##     cnino tarmi
  ##   .i dunda lo du'u su'o ri pu denpa
  let
    seen = viewShown()
    at = LINE_HELD.offset
    waiting = flow.quotesWaiting.filterIt(it.far(seen) == 0)
  result = waiting.len > 0
  if result: flow.quoteTurnedNow(waiting[waiting.mapIt(it.far(at..at)).minIndex])


proc quoted(is_apart: bool) =
  ## jarco ja mipri lo linji ne'a le zunle be ro clani se sitna to `#2311D1` toi
  ##   .i va'o lo nu mipri kei ro linji be pa se sitna cu cnita ro valsi be ri
  ##   .i ti cu cenba no se sitna gi'e cpedu lo bavla'i nu gunka
  ##   .i pa ju'agri poi se viska cu cenba ca ro pixra to `loadStepped` .e `#1489` toi
  ##   .i ki'u bo pa ju'agri cu cpedu `7 ms`
  ##   .i ku'i pa nu danre cu ponse `4 ms` po'o
  ##   .i ro pagbu poi na se viska cu surla to `unseenRested` toi
  ##   .i ki'u bo le skami da'i cu ganra ri ji'a
  IS_QUOTE_APART = is_apart
  if DRAWING.isNil: return
  DRAWING.is_turning = true
  if IS_COMPOSING: return
  wordClosed()
  placedNow()
  let line = DRAWING.lineWatched
  discard DRAWING.unseenRested(0)
  if line.isSome: lineHeld(line.get)
  DRAWING.is_looked = true
  DRAWING.place_drawn = none((float, float, float))
  DRAWING.loadSoon


proc lined(is_behind: bool) =
  ## cuxna lo nu le se ciska cu cnita le mlana gi'a se katna bu'u ri to `#1920` toi
  IS_BEHIND = is_behind
  if not DRAWING.isNil: DRAWING.sided


proc listed(query: cstring, name_row: cstring = "")


proc rowChosen(): cstring


proc treeLabeled(view: View)


proc curveTimed*()


proc spoke(language: Language) =
  ## cuxna le bangu pe ro cmene
  ##   .i ro stuzi poi vasru `data-caption` cu ciska le cmene ta'i le bangu
  ##   .i ro stuzi poi vasru `data-label` cu ponse le cmene ta'i le bangu ne'i `aria-label`
  ##   .i ro tanxe poi vasru `data-hint` cu ponse le cmene ta'i le bangu ne'i `placeholder`
  ##   .i va'o lo nu le liste be lo temci cu kalri kei ri cu se ciska za'u re'u
  ##   .i pa notci poi se cusku ta'i le pu bangu cu se vimcu
  LANGUAGE_SHOWN = language
  let code = cstring($language)
  DOCUMENT_PAGE.documentElement.attribute("lang", code)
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
  # ro tricu cu tolcnino ki'u lo nu le gunka cu ciska le bangu ne'i ri to `piecesAsked` toi
  #   .i le nu pixra cu pencu lo tricu poi jibni le se viska po'o
  if not DRAWING.isNil:
    for view in DRAWING.views:
      if view.tree.isNil: continue
      view.treeLabeled
      view.tree.moves = 0
  renamed()
  byId("notice").textContent = ""
  if IS_CURVE_SHOWN: curveTimed()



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
  head.append spanned("span", "lab", cstring(model.boxName(view.lookups, bar)))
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
        " · " & role else: "")))
    row.append leaf
  result.append row


proc focusWord(): Option[Key] =
  ## le valsi poi le tricu cu jarco le jufra pe ke'a
  ##   .i va'o lo nu pa da se cuxna kei le valsi cu pagbu le se cuxna
  ##   .i va'o lo nu no da se cuxna kei le valsi cu zvati le korbi
  ##   .i va'o lo nu no korbi cu zvati kei le valsi cu du le pamoi valsi
  if DRAWING.clicked.isSome:
    let chosen = DRAWING.clicked.get
    return some(Key(view: chosen.view, is_word: true, index: chosen.wordFirst))
  result = caretWord()
  if result.isSome: return
  for view in DRAWING.views:
    if view.model.words.len > 0: return some(Key(view: view, is_word: true, index: 0))


proc wordBarred(word: Key): Key =
  ## le pamoi valsi poi pa linji cu vasru ke'a zi'e poi na lidne `word`
  ##   .i va'o lo nu no valsi cu go'i kei ri du `word`
  ##   .i ki'u bo zo ni'o .e zo .i cu pagbu no linji gi'e lidne pa jufra
  var (view, first) = (word.view, word.index)
  while not view.isNil:
    for i in first..<view.model.words.len:
      if view.lookups.chains[i].len > 0: return Key(view: view, is_word: true, index: i)
    (view, first) = (view.viewBeyond(1), 0)
  word


proc shownWithin(host, node: JsObject) {.importjs: "(function(h, n) { " &
  "var a = h.getBoundingClientRect(), b = n.getBoundingClientRect(); " &
  "if (b.top < a.top || b.bottom > a.bottom) h.scrollTop += b.top - a.top - 8; })(#, #)".}
  ## muvdu le se vasru be `host` lo nu `node` cu se viska
  ##   .i le papri cu na muvdu


proc nearIn(nodes: seq[JsObject], low, high: float): Slice[int] =
  ## ro dacti pe `nodes` poi pencu le pagbu be le se viska be'o poi jbini `low` `high`
  ##   .i ro dacti cu se porsi ta'i le clani
  ##   .i ti sisku ta'i lo nu fendi re roi ki'u lo nu le papri cu tcidu le kurfa be so'u dacti po'o
  proc edge(at: int, is_end: bool): float =
    let r = nodes[at].rect
    (if is_end: r.bottom else: r.top).to(float)
  var (a, b) = (0, nodes.len)
  while a < b:
    let middle = (a + b) div 2
    if middle.edge(is_end = true) > low: b = middle else: a = middle + 1
  let first = a
  b = nodes.len
  while a < b:
    let middle = (a + b) div 2
    if middle.edge(is_end = false) < high: a = middle + 1 else: b = middle
  first ..< a


proc treeInit(view: View) =
  ## zbasu le tricu poi na pu se cpacu gi'e ponse le ni clani poi se smadi to `HEIGHT_TREE` toi
  let host = spanned("figure", "part")
  host.attribute("role", "img")
  host.innerHTML = cstring(draw.svg(0, 0, ""))
  host.styled("height", cstring($HEIGHT_TREE & "px"))
  view.tree = TreeShown(host: host, svg: host.firstChild, name: "", held: 1..0)


proc treeLabeled(view: View) =
  ## le tricu be le ju'agri cu ponse le cmene poi vasru le stuna'u be le ju'agri
  ##   .i pa samtci poi tcidu fi pa prenu poi na viska cu cusku ri
  ##   .i ri cu zvati le dacti poi vasru le pixra ki'u lo nu le pixra cu lojbo ne'i ro bangu be le
  ##       papri
  view.tree.at = view.at
  view.tree.host.attributeKept("aria-label",
      cstring(treeTitle(LANGUAGE_SHOWN, view.at, $view.tree.name)))


proc groupSized(g: int) =
  ## le girzu `g` pe lo linji be fi `NIF` cu ponse le ni barda poi le samtci cu pilno ke'a ze'a lo
  ##     nu ri na ganra ro linji be le girzu to `lineDrawn` toi
  let first = g * LINES_GROUP
  var (letters, lines) = (0, 0)
  for k in first ..< min(first + LINES_GROUP, DRAWING.views.len):
    letters = max(letters, DRAWING.views[k].line.nif.lengthUnits)
    inc lines
  GROUPS_NIF[g].styled("contain-intrinsic-size", cstring($letters & "ch " & $lines & "lh"))


proc linesPlaced(host: JsObject) =
  ## ro ju'agri cu ponse pa linji be fi `NIF` ne'i `host` ta'i le porsi
  ##   .i le klani be lo linji pe pa girzu cu du `LINES_GROUP`
  ##   .i pa darno girzu cu se jitro ta'i pa dacti
  ##   .i ki'u bo le samtci cu jitro ro dacti poi ka'e na se ganra ca ro pixra
  let opener = if host.firstChild.isNull: spanned("div", "line", HEADER) else: host.firstChild
  var g = 0
  while g * LINES_GROUP < DRAWING.views.len:
    if g == GROUPS_NIF.len: GROUPS_NIF.add spanned("div", "group")
    let first = g * LINES_GROUP
    var hosts: seq[JsObject]
    for k in first ..< min(first + LINES_GROUP, DRAWING.views.len):
      template view: untyped = DRAWING.views[k]
        ## datcme le ju'agri
      if view.line.isNil:
        view.line = LineShown(host: spanned("div", "line"), nif: "", near: 0 .. -1)
      hosts.add view.line.host
    GROUPS_NIF[g].childrenSet(hosts)
    groupSized(g)
    inc g
  GROUPS_NIF.setLen g
  host.childrenSet(@[opener] & GROUPS_NIF)


type Anchor = tuple[tree: JsObject, top: float]
  ## le pamoi tricu poi se viska .e le stuzi be ri ne'i le se viska


proc toAnchor(host: JsObject): Anchor =
  ## le pamoi tricu poi se viska ne'i `host` .a `nil` va'o lo nu `host` cu zvati le krasi be vo'a
  if host.scrollTop.to(float) <= 0.0: return
  let
    trees = host.childrenOf
    seen = trees.nearIn(host.rect.top.to(float), Inf)
  if seen.a < trees.len: (trees[seen.a], trees[seen.a].rect.top.to(float)) else: (nil, 0.0)


proc treeReturned(host: JsObject, anchor: Anchor) =
  ## muvdu ro tricu ne'i `host` lo nu le tricu pe `anchor` cu stali le stuzi be ri
  ##   .i pa tricu poi le ju'agri be ke'a cu se vimcu cu jgari no stuzi
  if anchor.tree.isNil or anchor.tree.parentNode.isNull: return
  let moved = anchor.tree.rect.top.to(float) - anchor.top
  if moved != 0.0: host.scrollTop = host.scrollTop.to(float) + moved


proc structurePlaced(host: JsObject, is_nif: bool) =
  ## ro ju'agri cu ponse pa tricu .a pa linji be fi `NIF` ne'i `host` ta'i le porsi
  ##   .i ti gunka no da va'o lo nu no ju'agri cu cenba ba le romoi nu gunka to `II.6` toi
  ##   .i ki'u bo ro nu muvdu le tricu cu cpedu ti
  ##   .i ro tricu poi na pu se cpacu cu kunti gi'e ponse le ni clani poi se smadi
  ##   .i le pamoi tricu poi se viska cu stali le stuzi be vo'a
  ##   .i ki'u bo pa cnino ju'agri cu ka'e gapru le tricu poi se viska
  if MOVES_PLACED[ord(is_nif)] == MOVES: return
  MOVES_PLACED[ord(is_nif)] = MOVES
  if is_nif:
    host.linesPlaced
    return
  for view in DRAWING.views:
    if view.tree.isNil: view.treeInit
    if view.tree.at != view.at: view.treeLabeled
  let anchor = host.toAnchor
  host.childrenSet(DRAWING.views.mapIt(it.tree.host))
  host.treeReturned(anchor)


func isHeldNif(view: View): bool = view.moves_nif == view.moves and not view.model.is_moved
  ## jdice lo du'u `nif` cu srana le ca selci'a be le ju'agri .e le ca stuzi be ri


proc nifHeld*(): cstring =
  ## le selci'a be fi `NIF` be'o pe le ca selci'a .a lo kunti selci'a
  ##   .i le se dunda cu kunti ze'a lo nu le gunka na pu benji ro linji to `piecesAsked` toi
  if DRAWING.isNil: return ""
  var lines = @[cstring(HEADER)]
  for view in DRAWING.views:
    if not view.isHeldNif: return ""
    lines.add view.nif
    lines.add "\n"
  lines.joined


proc lineDrawn(view: View) =
  ## le linji be fi `NIF` pe le ju'agri cu jarco `view.nif` to `#1489` toi
  ##   .i pa clani linji cu se fendi lo pagbu
  ##   .i ki'u bo le skami cu ganra le pagbu poi jibni le se viska po'o
  ##   .i ro darno girzu .e ro darno pagbu cu ponse le selci'a gi'e na se ganra
  ##   .i se ki'u bo le prenu ka'e cuxna gi'e sisku le mulno selci'a
  let line = view.line
  if line.nif == view.nif: return
  line.nif = view.nif
  let size = view.nif.lengthUnits
  if size <= LETTERS_LINE_MOST:
    line.slices.setLen 0
    line.starts.setLen 0
    line.near = 0 .. -1
    line.host.textContent = view.nif.join("\n")
    return

  # ro pagbu cu fanmo ba pa kunti lerfu
  #   .i se ki'u bo no pagbu cu katna pa valsi
  if line.slices.len == 0: line.host.emptied
  line.starts.setLen 0
  var at = 0
  while at < size:
    let
      n = line.starts.len
      space = view.nif.found(" ", at + size div SLICES_LINE)
      ending = if space < 0: size else: space + 1
      text = view.nif.slice(at, ending).join(if ending == size: cstring("\n") else: "")
    if n == line.slices.len:
      line.slices.add spanned("span", "slice")
      line.host.append line.slices[n]
    line.slices[n].textContent = text
    line.slices[n].styled("contain-intrinsic-size", cstring($(ending - at) & "ch 1lh"))
    line.starts.add at
    at = ending
  while line.slices.len > line.starts.len: line.slices.pop.removed
  line.near.b = min(line.near.b, line.slices.high)


proc slicesNear(line: LineShown, seen: Slice[float]) =
  ## ro pagbu be le linji poi jibni le se viska cu se ganra pu lo nu se viska
  ##   .i `seen` cu vasru le pamoi lerfu .e le romoi lerfu poi se viska ta'i lo frinu
  ##   .i pa pagbu cu cfari lo nu se ganra bu'u le xadba be le ni ganra be le se viska
  ##   .i ku'i le pagbu cu sisti bu'u `WIDTHS_KEPT`
  ##   .i ki'u bo pa nu muvdu fi re mlana cu ganra pa pagbu pa roi po'o
  ##   .i ti tcidu no stuzi ki'u lo nu ro lerfu be fi `NIF` cu mintu lo ka ganra
  ##   .i va'o lo nu pa lerfu na go'i kei le samtci cu ganra le se viska ta'i `content-visibility`
  if line.slices.len == 0: return
  let width = seen.b - seen.a
  func reached(letter: float): int =
    ## le pagbu poi vasru `letter`
    max(0, line.starts.upperBound(int(letter)) - 1)
  var near = reached(seen.a - width / 2.0) .. reached(seen.b + width / 2.0)
  if line.near.len > 0:
    let kept = max(line.near.a, reached(seen.a - WIDTHS_KEPT * width)) ..
        min(line.near.b, reached(seen.b + WIDTHS_KEPT * width))
    if kept.len > 0: near = min(near.a, kept.a) .. max(near.b, kept.b)
  for n in line.near:
    if n notin near: line.slices[n].toggled("near", false)
  for n in near:
    if n notin line.near: line.slices[n].toggled("near", true)
  line.near = near


proc linesNear(host: JsObject): Slice[int] =
  ## ro ju'agri poi le linji pe ke'a cu jibni le se viska ne'i `host`
  ##   .i le skami cu ganra ro girzu be le linji .e ro pagbu poi jibni ta'i le ganra
  ##   .i ki'u bo pa nu muvdu cu jarco no kunti
  ##   .i ro stuzi cu se tcidu pu lo nu pa klesi cu cenba
  ##   .i ki'u bo le samtci cu ganra pa roi po'o ca pa pixra
  let
    r = host.rect
    (top, height, left) = (r.top.to(float), r.height.to(float), host.scrollLeft.to(float))
    near = GROUPS_NIF.nearIn(top - height / 2.0, top + 1.5 * height)
    letter = host.firstChild.rect.width.to(float) / float(LETTERS_HEADER)
    seen = left / letter .. (left + r.width.to(float)) / letter
  for g in GROUPS_NEAR:
    if g notin near and g < GROUPS_NIF.len: GROUPS_NIF[g].toggled("near", false)
  for g in near: GROUPS_NIF[g].toggled("near", true)
  result = near.a * LINES_GROUP ..< min((near.b + 1) * LINES_GROUP, DRAWING.views.len)
  for k in result: DRAWING.views[k].line.slicesNear(seen)
  GROUPS_NEAR = near


proc viewWanted(view: View, width_view: int): Option[Slice[int]] =
  ## le ganra pagbu poi le papri cu cpedu fi le tricu be le ju'agri to `draw.viewWanted` toi
  ##   .i le papri na djuno le ni ganra be le tricu be pa cnino selci'a
  ##   .i ca la'e di'u le papri cu cpedu le se viska .e pa se viska ne'i ro mlana be le se viska
  let left = view.tree.host.scrollLeft.to(int)
  if view.tree.moves != view.moves: some((left - width_view)..(left + 2 * width_view))
  else: draw.viewWanted(left, width_view, view.tree.width, view.tree.held)


proc treesAsked(host: JsObject): seq[PieceAsked] =
  ## le bavla'i ju'agri poi le papri cu cpedu le tricu be ke'a .a le ni barda be lo ju'agri
  ##   .i ro ju'agri poi se viska cu lidne ro ju'agri poi jibni
  ##   .i ro ju'agri poi jibni cu lidne le ni barda be ro drata
  ##   .i pa se spuda cu vasru le selpu'i be pa ju'agri po'o
  ##   .i ki'u bo pa nu pixra cu ka'e temci `8.33 ms` po'o
  let
    r = host.rect
    (top, height, width) = (r.top.to(float), r.height.to(float), host.clientWidth.to(int))
    hosts = DRAWING.views.mapIt(it.tree.host)
    seen = hosts.nearIn(top, top + height)
    near = hosts.nearIn(top - height, top + 2.0 * height)
  if height == 0.0: return
  if TREES_DRAWN.len > TREES_MOST:
    for view in TREES_DRAWN:
      if view.at in near or view.tree.isNil: continue
      (view.tree.moves, view.tree.held) = (0, 1..0)
      view.tree.svg.emptied
    TREES_DRAWN.keepItIf(it.at in near and not it.tree.isNil)
  for k in seen.toSeq & near.toSeq.filterIt(it notin seen):
    let view = DRAWING.views[k]
    if view.model.is_moved: continue
    let wanted = view.viewWanted(width)
    if wanted.isSome:
      return @[PieceAsked(k: k, is_drawn: true, language: LANGUAGE_SHOWN, view: wanted.get)]
  var length = 0
  for k, view in DRAWING.views:
    if view.tree.is_sized or view.model.is_moved: continue
    result.add PieceAsked(k: k, language: LANGUAGE_SHOWN)
    length += view.model.text.lengthUnits
    if length >= LENGTH_PIECES: return


proc linesAsked(near: Slice[int]): seq[PieceAsked] =
  ## lo bavla'i ju'agri poi le papri cu cpedu le linji pe ke'a
  ##   .i ro ju'agri poi jibni le se viska cu lidne ro drata
  var length = 0
  for is_near in [true, false]:
    for k, view in DRAWING.views:
      if (k in near) != is_near or view.model.is_moved or view.isHeldNif: continue
      result.add PieceAsked(k: k)
      length += view.model.text.lengthUnits
      if length >= LENGTH_PIECES: return
    if result.len > 0: return


proc linesShown(host: JsObject) =
  ## ro linji be fi `NIF` poi le gunka pu benji ke'a cu se jarco ne'i `host`
  ##   .i pa linji poi pa nu cenba cu galfi ke'a cu stali ze'a lo nu le gunka cu ciska le cnino
  ##   .i ti ji'a jarco ro linji poi klama mu'i lo nu fukpi ca lo nu `host` cu mipri
  ##       to `copied` toi
  host.structurePlaced(is_nif = true)
  var g_sized = -1  # le romoi girzu poi pa linji be ke'a cu cenba
  for k, view in DRAWING.views:
    if not view.isHeldNif or view.nif == view.line.nif: continue
    view.lineDrawn
    let g = k div LINES_GROUP
    if g_sized >= 0 and g != g_sized: groupSized(g_sized)
    g_sized = g
  if g_sized >= 0: groupSized(g_sized)


proc glossHeld(): cstring


proc piecesAsked() =
  ## cpedu le bavla'i pagbu be le tricu .a le selci'a be fi `NIF` to `#1489` toi
  ##   .i le gunka cu zbasu ro pagbu
  ##   .i se ki'u bo le papri cu jarco le pagbu poi jibni le se viska po'o
  ##   .i pa nu cpedu po'o cu denpa pa se spuda
  ##   .i ro se spuda cu rinka le bavla'i nu cpedu to `piecesTaken` toi
  ##   .i se ki'u bo pa cnino selci'a cu sisti lo nu le papri cu cpedu le pu selci'a
  ##   .i le papri cu cpedu no da ze'a lo nu no prenu cu viska le pagbu .e lo nu no da cu
  ##       fukpi
  let
    is_nif = COPY_AWAITED == Copy.Nif or (IS_STRUCTURE and TAB_SHOWN == "nif")
    is_tree = IS_STRUCTURE and TAB_SHOWN == "tree"
  if DRAWING.isNil or IS_PIECE_PENDING or IS_DRAW_PENDING: return
  if not (is_nif or is_tree or COPY_AWAITED == Copy.Gloss): return
  # le gunka cu tcidu le ca selci'a pu lo nu le gunka cu zbasu da
  #   .i ji'a le papri poi le gunka be ke'a cu fliba cu tcidu ta'i vo'a pu lo nu ri zbasu da
  if TEXT_ASKED != TEXT_CURRENT or (WORKER.isNil and IS_WANTED):
    if not (IS_BUSY or IS_WANTED): asked(TEXT_CURRENT)
    return

  # le glico valsi be pa ju'agri poi na se tcidu cu kunti
  #   .i se ki'u bo pa nu fukpi ri cu denpa le romoi pagbu be le nu tcidu ji'a
  if COPY_AWAITED == Copy.Gloss and not DRAWING.views.anyIt(it.model.is_moved):
    COPY_AWAITED = Copy.None
    COPY_LAST.given(glossHeld())
  if not (is_nif or is_tree): return

  # le pu tricu cu stali ze'a lo nu no ju'agri be le cnino selci'a cu ponse pa tricu
  #   .i ca la'e di'u le papri cu cpedu le pamoi ju'agri
  let
    host = byId(if is_nif: cstring("view-nif") else: "view-tree")
    is_shown = IS_STRUCTURE and TAB_SHOWN == (if is_nif: cstring("nif") else: "tree")
    is_placed = is_shown and DRAWING.views.anyIt(
        if is_nif: not it.line.isNil or it.isHeldNif else: not it.tree.isNil)
  if is_placed and is_nif: host.linesShown
  elif is_placed: host.structurePlaced(is_nif)
  var asks: seq[PieceAsked]
  if is_nif: asks = linesAsked(if is_placed: host.linesNear else: 0..0)
  elif is_placed: asks = host.treesAsked
  elif not DRAWING.views[0].model.is_moved:
    asks = @[PieceAsked(k: 0, is_drawn: true, language: LANGUAGE_SHOWN,
        view: 0..(2 * host.clientWidth.to(int)))]
  if asks.len == 0:
    if COPY_AWAITED != Copy.Nif or DRAWING.views.anyIt(not it.isHeldNif): return
    COPY_AWAITED = Copy.None
    COPY_LAST.given(nifHeld())
    piecesLater()
    return

  # le papri poi ponse no gunka cu zbasu ro pagbu
  IS_PIECE_PENDING = true
  if WORKER.isNil:
    let id = ASKED
    discard later(Work.Reading, proc() =
      JOB_CURRENT.piecesMade(id, is_nif, asks).piecesTaken, 0)
    return
  let ask = emptyObject()
  ask.kind = cstring("pieces")
  ask.id = ASKED
  ask.is_nif = is_nif
  ask.asks = asks
  WORKER.postMessage(ask)


proc piecesLater() =
  ## cpedu lo nu zukte `piecesAsked` ca le bavla'i nu pixra
  ##   .i ki'u bo ca ri le papri cu ka'e tcidu lo stuzi gi'e ganra no da
  if RAF_PIECES != 0 or (COPY_AWAITED == Copy.None and
      (not IS_STRUCTURE or TAB_SHOWN == "boxes")): return
  RAF_PIECES = framed(Work.Drawing, proc() =
    RAF_PIECES = 0
    piecesAsked())


proc treeTaken(view: View, piece: Piece) =
  ## le tricu be le ju'agri cu cpacu le ni barda .e ro selpu'i pe `piece`
  ##   .i le tricu cu ponse le ni barda be vo'a pu lo nu le tricu cu cpacu lo selpu'i
  ##   .i pa darno tricu cu cpacu le ni barda po'o gi'e ralte le pu selpu'i be vo'a
  ##   .i ki'u bo `View.moves` cu rinka lo nu le papri cu cpedu le cnino ca lo nu le tricu cu
  ##       jibni
  if view.tree.isNil: view.treeInit
  let
    (tree, sent) = (view.tree, piece.figure)
    (width, height) = (cstring($sent.width), cstring($sent.height))
  tree.host.unstyled("height")
  tree.svg.attributeKept("width", width)
  tree.svg.attributeKept("height", height)
  tree.svg.attributeKept("viewBox", cstring("0 0 ").join(width).join(" ").join(height))
  (tree.name, tree.width, tree.is_sized) = (sent.name, sent.width, true)
  view.treeLabeled
  # le prenu cu ka'e cuxna pa drata bangu ze'a lo nu le papri cu denpa le se spuda
  if not piece.is_drawn or piece.language != LANGUAGE_SHOWN: return
  (tree.moves, tree.held) = (view.moves, piece.view)
  tree.svg.innerHTML = sent.marks
  tree.svg.countedWithin
  if view notin TREES_DRAWN: TREES_DRAWN.add view


proc piecesTaken(answer: JsObject) =
  ## pixra ro ju'agri poi `answer` cu vasru ke'a gi'e cpedu le bavla'i to `piecesAsked` toi
  ##   .i pa se spuda be pa pu selci'a cu se vimcu
  ##   .i le pamoi ju'agri poi se viska cu stali le stuzi be vo'a
  ##   .i ki'u bo pa darno ju'agri cu ka'e cenba le ni clani poi se smadi
  IS_PIECE_PENDING = false
  if answer.id.to(int) != ASKED or TEXT_ASKED != TEXT_CURRENT or IS_DRAW_PENDING or
      DRAWING.isNil:
    piecesLater()
    return
  let
    is_nif = answer.is_nif.to(bool)
    pieces = answer.pieces.to(seq[Piece])
  if is_nif:
    for piece in pieces:
      let view = DRAWING.views[piece.k]
      (view.nif, view.moves_nif) = (piece.nif, view.moves)
    if IS_STRUCTURE and TAB_SHOWN == "nif": byId("view-nif").linesShown
    if COPY_AWAITED == Copy.Nif: piecesAsked() else: piecesLater()
    return
  let
    host = byId("view-tree")
    anchor = host.toAnchor
  for piece in pieces: DRAWING.views[piece.k].treeTaken(piece)
  host.treeReturned(anchor)
  host.structurePlaced(is_nif)
  piecesLater()


proc structured() =
  ## pixra le tricu be le jufra poi vasru le valsi pe `focusWord`
  ##   .i le pluta cu jarco ro linji poi vasru le valsi ku'o ta'i lo porsi poi le barda cu pamoi
  ##   .i le pixra .e le selci'a be fi `NIF` cu se pixra ca lo nu se cuxna po'o to `piecesAsked` toi
  ##   .i pa selci'a poi denpa lo nu se tcidu cu ponse no linji
  ##   .i le tricu cu jarco le pu jufra ze'a ri gi'e na se cuxna to `#1561` toi
  let panel = byId("structure")
  if panel.isNull or (not IS_STRUCTURE and panel.hidden.to(bool)): return
  panel.hidden = not IS_STRUCTURE
  if not DRAWING.isNil: DRAWING.sided
  # pa nu pixra poi denpa cu basti lo ju'agri to `caretWord` toi
  if not DRAWING.isNil and IS_STRUCTURE and CARET_TYPED < 0: drawnPending()
  if DRAWING.isNil or not IS_STRUCTURE: return
  let
    (boxes, trail) = (byId("view-boxes"), byId("trail"))
    is_waiting = DRAWING.is_moved and DRAWING.views.allIt(it.model.bars.len == 0)
  for host in [boxes, trail]: host.inert = is_waiting
  if is_waiting: return
  let found = focusWord()
  trail.emptied
  if found.isSome:
    let
      word = found.get.wordBarred
      view = word.view
    template model: untyped = view.model
    # le nu samcu'a pa tanxe cu nitcu le ju'agri be ri to `chosenIn` toi
    for host in [boxes, trail]: host.viewSet(view)
    var path = view.lookups.chains[word.index]
    path.sort(proc(a, b: int): int = cmp(model.bars[b].height, model.bars[a].height))
    # ro tanxe poi na se viska cu se zbasu no roi to `VII.3` toi
    #   .i pa nu cuxna `boxes` cu za'u re'u zukte ti to `tabbed` toi
    if path.len > 0 and TAB_SHOWN == "boxes":
      boxes.replaced view.boxed(path[0], path)
      let here = boxes.querySelector(".here")
      if not here.isNull: boxes.shownWithin(here)
    else: boxes.emptied
    let count = word.sentenceAt
    for n, bar in path:
      if n > 0: trail.append spanned("span", "sep", "›")
      let button = spanned("button", "", if n == 0 and Category(model.bars[bar].category) ==
          Category.Bridi: said(Caption.Sentence) & cstring(" " & $count)
          else: cstring(model.boxName(view.lookups, bar)))
      button.attribute("type", "button")
      button.attribute("data-b", cstring($bar))
      trail.append button
  else: boxes.emptied
  piecesLater()


proc pointed(node: JsObject, is_on: bool) =
  ## rinka lo nu ro valsi pe le tanxe poi `node` cu pagbu ke'a cu carmi
  ##   .i va'o lo nu `is_on` na jetnu kei no valsi cu carmi
  if DRAWING.isNil: return
  for word in DRAWING.box.queryAll(".w.pt"): word.toggled("pt", false)
  if not is_on or node.isNull: return
  let target = node.closest(".n,.lf")
  if target.isNull: return
  let
    view = target.closest("#view-boxes").viewOf
    is_word = target.hasAttribute("data-w")
    key = Key(view: view, is_word: is_word,
        index: target.attributeInt(if is_word: cstring("data-w") else: cstring("data-b")))
  if view.isNil or view.at < 0: return
  for word in key.wordsIn:
    for host in view.elements[view.unitAt(word)].queryAll(cstring("[data-w=\"" & $word & "\"]")):
      host.toggled("pt", true)


proc chosenIn(node: JsObject) =
  ## cuxna le linji .a le valsi pe le tanxe poi `node` cu pagbu ke'a
  if DRAWING.isNil or node.isNull: return
  let target = node.closest(".n,.lf,[data-b]")
  if target.isNull: return
  STACK.setLen 0
  let
    view = target.closest("#view-boxes, #trail").viewOf
    is_word = target.hasAttribute("data-w")
  Key(view: view, is_word: is_word,
      index: target.attributeInt(if is_word: cstring("data-w") else: cstring("data-b"))).picked
  # le nu cuxna cu basti ro tanxe
  #   .i se ki'u bo le selci'a cu cpacu le cuxna pe le batke
  returned(should_show = false)


proc tabbed(name: cstring) =
  ## jarco le pagbu be le tricu poi se cmene `name` gi'e mipri le drata
  TAB_SHOWN = name
  for view in DOCUMENT_PAGE.queryAll(".structure .view"):
    view.hidden = view.id.to(cstring) != cstring("view-") & name
  structured()


proc structureShown(is_shown: bool) =
  ## jarco ja mipri le tricu pe le jufra
  IS_STRUCTURE = is_shown
  wordClosed()  # le tricu cu denpa lo nu le valsi poi ca'o se ciska cu mulno
  structured()
  if not IS_STRUCTURE: return
  # pa cmalu mlana cu se muvdu ta'i pa pagbu
  #   .i se ki'u bo da'i pa clani karda cu mipri le tricu poi ca kalri
  #   .i le tricu cu romoi le mlana gi'e clani le mulno pagbu poi ca se viska
  #   .i se ki'u bo ri cfari le gapru be le pagbu ca lo nu le mlana cu fanmo
  byId("side").scrollTop = byId("structure").offsetTop


proc wiredStructure() =
  ## jitro lo pagbu be le tricu .e lo tanxe
  if byId("structure").isNull: return
  for tab in DOCUMENT_PAGE.queryAll("[role=tab]"):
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
      turned(Action.View, $tabs[at].attributeOf("data-value"))
      tabs[at].focused)
  # pa nu muvdu le tricu .a le selci'a be fi `NIF` cu cpedu le pagbu poi binxo lo ka jibni
  #   .i pa nu muvdu pa pagbu be le tricu cu na klama le mamta be ri
  #   .i se ki'u bo ti pilno `is_early`
  for host in [byId("view-tree"), byId("view-nif")]:
    host.listened("scroll", Work.Scrolling, is_early = true, handler = proc(event: JsObject) =
      piecesLater())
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
  let
    clicked = DRAWING.clicked
    is_word = clicked.isSome and clicked.get.is_word
    word = if is_word: clicked else: caretWord()
    (at_view, at) = if word.isNone: (0, -1)
      else: (word.get.view.at, word.get.index - ord(not is_word))
  var first, next: Option[Key]
  for view in DRAWING.views:
    for index in view.tally.problems:
      let key = some(Key(view: view, is_word: true, index: index))
      if first.isNone: first = key
      if next.isNone and (view.at, index) > (at_view, at): next = key
  if next.isNone: next = first
  if next.isNone: return
  let key = next.get
  STACK.setLen 0
  if IS_TOUCHED:
    key.picked
    let host = key.view.wordNode(key.index)
    if not host.isNull: host.scrolledIntoView
    return
  EDITOR.focusedStill
  selected(key.view.s + key.view.model.words[key.index].s,
      key.view.s + key.view.model.words[key.index].e)
  key.picked
  caretShown()


proc removed(view: View, index: int) =
  ## vimcu pa valsi poi srera .e pa kunti lerfu poi lamji ke'a
  let word = view.model.words[index]
  var (low, high) = (view.s + word.s, view.s + word.e)
  if high < TEXT_CURRENT.lengthUnits and TEXT_CURRENT.slice(high, high + 1) == " ": inc high
  elif low > 0 and TEXT_CURRENT.slice(low - 1, low) == " ": dec low
  acted(Action.Close)
  edited(low, high, "", "deleteContent", none((int, int, bool)))


proc shownInStructure() =
  ## jarco le tricu pe le jufra poi vasru le srera poi se cuxna
  if IS_STRUCTURE: structured() else: turned(Action.Structure, ON)
  returned(should_show = false)


proc keptSaid() =
  ## ralte le ca selci'a gi'e cusku le jalge be ri to `Ctrl+S` toi
  ##   .i le se cusku cu jalge lo nu tcidu le vreji
  ##   .i se ki'u bo le papri cu xusra no nu ralte poi na fasnu
  kept()
  let text = TEXT_CURRENT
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
  template eachCount(source: untyped): array[Count, cstring] =
    ## ro klani ta'i lo lerpoi to `source` cu dunda le klani be `count` toi
    var texts: array[Count, cstring]
    for count {.inject.} in Count: texts[count] = source
    texts
  template mean(value: float): cstring =
    ## pa mijyzmi ta'i pa lerpoi
    if value > 0.0 and value < 10.0: value.fixed(1) else: cstring($int(round(value)))
  body.textContent = ""
  for (key, name, counts) in [
    ("every", said(Caption.FramesEvery), eachCount(mean(made.every[count]))),
    ("over", name_over, eachCount(mean(made.over[count]))),
    ("slowest", said(Caption.FramesSlowest), eachCount(cstring($made.slowest[count]))),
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
    let line = name.madeLine(eachCount(cstring($made.most[count][work])))
    line.attribute("data-task", cstring($work))
    body.append line


proc profileDrawn() =
  ## pixra le gunka be ro klesi be lo pixra .e le liste be lo nu gunka to `split` .e `rows` toi
  ##   .i ti fasnu ca lo nu le liste be lo temci be lo pixra cu se pixra po'o
  ##   .i ki'u bo ri gunka ca lo nu le liste cu kalri po'o
  let split = TIMES_FRAME.split
  byId("frames-slowest").barDrawn(split.slowest)
  byId("frames-over").barDrawn(split.over)
  byId("frames-every").barDrawn(split.every)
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


proc curveDrawn() =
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
      (if IS_CURVE_LOG: cstring(" · ") & said(Caption.FramesLogarithm) else: cstring(""))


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


proc curveTimed*() =
  ## zukte `curveDrawn` gi'e ralte le temci be ri ta'i le klesi `Work.Profiling`
  ##   .i le klani be lo nu fukpi be ri cu zenba ta'i le temci be le traji masno pixra
  ##   .i se ki'u bo pa cipra poi kancu lo nu fukpi cu pilno ti gi'e na kancu ro ri
  timed(Work.Profiling): curveDrawn()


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
      idled(curveTimed)
  if TIME_RENDER_POSTED < 0.0:
    (TIME_RENDER_POSTED, FRAME_RENDER_POSTED) = (now(), FRAMES_RECORDED)
    CHANNEL_RENDER.port2.postMessage(0)
  discard animated(framesRecorded)


proc framesShown(is_shown: bool) =
  ## kalri ja ganlo le liste be lo temci be lo pixra
  ##   .i le liste cu ralte lo pixra gi'e kancu lo se zbasu ca lo nu ri kalri po'o to `VII.4` toi
  if is_shown == IS_CURVE_SHOWN: return
  IS_CURVE_SHOWN = is_shown
  byId("frames").hidden = not IS_CURVE_SHOWN
  if IS_CURVE_SHOWN:
    COUNTERS = countersOpened(Count.high.ord + 1, ord(Count.Copies), ord(Count.Objects),
        ord(Count.Elements))
  else: COUNTERS.shut()
  if not IS_CURVE_SHOWN or IS_CURVE_LOOPED: return
  IS_CURVE_LOOPED = true
  TIME_FRAME_LAST = -1.0
  discard animated(framesRecorded)


proc framesScaled(is_logarithmic: bool) =
  ## jdice lo du'u le liste be lo temci cu pilno le dugri
  IS_CURVE_LOG = is_logarithmic
  if IS_CURVE_SHOWN: curveDrawn()


proc wiredFrames() =
  ## zbasu ro pagbu be ro linji be le liste be lo temci
  ##   .i ro linji be le gunka cu ponse pa pagbu ro klesi be lo nu gunka ta'i le porsi be `Work`
  if byId("frames").isNull: return
  CHANNEL_RENDER = channelMade()
  CHANNEL_RENDER.port1.onmessage = rendered
  for bar in DOCUMENT_PAGE.queryAll("#frames .frames-bar"):
    for work in Work:
      let part = created("i")
      part.attribute("data-task", cstring($work))
      bar.append part


proc framesMade*(): Made = TIMES_FRAME.made
  ## le klani be lo se zbasu poi le liste cu jarco ke'a
  ##   .i `suite_editor.nim` cu karbi le liste ti
proc framesCounted*(): int = TIMES_FRAME.len
  ## le klani be lo pixra poi le liste cu ralte ke'a to `browser/suite_editor.nim` toi



proc applied(action: Action)


proc paletted(is_shown: bool)


proc explained()


proc glossCopied()


proc nifCopied()


proc onlyNew(is_shown: bool) =
  ## jarco ja mipri le glico valsi be ro valsi poi le prenu pu kalri le karda be ke'a
  ##   .i va'o lo nu ro glico valsi cu mipri kei le nu cfari cu jarco ji'a lo cnino po'o be ri
  ##   .i ca la'e di'u le nu sisti cu mipri ro glico valsi za'u re'u
  IS_ONLY_NEW = is_shown
  EDITOR.toggled("only-new", is_shown)
  let is_lent = is_shown and not CHOICES_NOW.isOn(Action.Glosses)
  if is_lent == IS_GLOSS_LENT: return
  IS_GLOSS_LENT = is_lent
  applied(Action.Glosses)


proc controlled(action: Action) =
  ## ro batke be pa se cuxna cu jarco le ca se cuxna
  ##   .i pa batke poi ponse `data-value` cu cuxna le vi valsi
  ##   .i ro drata batke cu mipri ja jarco
  let
    value = CHOICES_NOW.values[action]
    is_on = value == ON or (action == Action.Glosses and IS_GLOSS_LENT)
  for node in DOCUMENT_PAGE.queryAll(cstring("[data-setting=\"" & $action & "\"]")):
    if node.matchesOn("input"):
      node.checked = is_on
      continue
    let is_chosen = if node.hasAttribute("data-value"): $node.attributeOf("data-value") == value
      else: is_on
    if not node.matchesOn("[role=tab]"):
      node.pressed(is_chosen)
      continue
    node.attribute("aria-selected", if is_chosen: cstring("true") else: cstring("false"))
    node.attribute("tabindex", if is_chosen: cstring("0") else: cstring("-1"))


proc keysListed() =
  ## jmina ro batke be le vreji le liste be lo batke va'o lo nu ri kalri
  ##   .i pa linji cu cusku pa se zukte .a pa valsi be pa se cuxna
  ##   .i ro batke be pa linji cu zukte le mintu
  let host = byId("keys")
  if not byId("about").open.to(bool): return
  host.emptied
  var texts: seq[string]
  for k in 0..<KEYS_NOW.len:
    template bound: untyped = KEYS_NOW[k]
    let
      action = bound.action.get
      value = CHOICES_NOW.goal(bound).get("")
      text = action.toLine(value, LANGUAGE_SHOWN)
      key = spanned("kbd", "", cstring(bound.chord.shownChord(IS_APPLE)))
      at = texts.find(text)
    if at >= 0:
      let held = host.queryAll("dt")[at]
      held.append texted(" ")
      held.append key
      continue
    let term = created("dt")
    texts.add text
    term.append key
    host.append term
    host.append spanned("dd", "", cstring(text))


proc hinted() =
  ## ro batke be le papri cu jarco le batke be le skami poi zukte ri
  ##   .i `aria-keyshortcuts` cu zvati le batke poi ka'e ponse le cuxna pe le skami
  for node in DOCUMENT_PAGE.queryAll("[data-shortcut]"):
    let shown = parseEnum[Action]($node.attributeOf("data-shortcut")).shownKey
    node.textContent = shown
    node.hidden = shown.lengthUnits == 0
  for node in DOCUMENT_PAGE.queryAll("[data-keys]"):
    let
      action = parseEnum[Action]($node.attributeOf("data-keys"))
      (shown, host) = (action.shownKey, node.closest("label,button"))
    node.keysSaid(action)
    if shown.lengthUnits > 0: host.attribute("title", shown)
    else: discard host.removeAttribute("title")
  keysListed()


proc lineChosen(field: JsObject, line: int) {.importjs: "(function(f, n) { " &
    "var held = f.value.split('\\n'), a = held.slice(0, n - 1).join('\\n').length + (n > 1); " &
    "f.focus(); f.setSelectionRange(a, a + (held[n - 1] || '').length); " &
    "f.scrollTop = (n - 3) * parseFloat(getComputedStyle(f).lineHeight); })(#, #)".}
  ## cuxna pa linji be le vreji gi'e muvdu ri fi le se viska
  ##   .i ro linji be le stuzi cu clani le mintu ki'u lo nu no linji cu se katna


proc settingsShown() =
  ## le stuzi be le vreji cu jarco ri .e ro srera be ri va'o lo nu le stuzi cu kalri
  ##   .i le korbi ne'i le stuzi cu stali va'o lo nu le vreji cu du le se ciska
  ##   .i ro srera cu batke gi'e cuxna le linji be vo'a
  if not byId("settings").open.to(bool): return
  let
    field = byId("settings-field")
    faults = byId("settings-faults")
  if field.value.to(cstring) != cstring(TEXT_SETTINGS): field.value = cstring(TEXT_SETTINGS)
  byId("settings-before").hidden = TEXTS_BEFORE.len == 0
  var lines: seq[string]
  for fault in FAULTS: lines.add faultLine(LANGUAGE_SHOWN, fault.line, fault.words[LANGUAGE_SHOWN])
  if not faults.changedTo(cstring(lines.join("\n"))): return
  faults.emptied
  for k, line in lines:
    let
      item = created("li")
      button = spanned("button", "", cstring(line))
      at = FAULTS[k].line
    button.attribute("type", "button")
    capture at:
      button.listened("click", Work.Controls, proc(event: JsObject) = field.lineChosen(at))
    item.append button
    faults.append item


proc applied(action: Action) =
  ## le papri cu jarco ja zukte le ca se cuxna
  ##   .i ti du le po'o pluta fi pa valsi be le vreji fe le papri
  ##   .i le liste be lo se zukte poi kalri cu se pixra za'u re'u gi'e ralte le linji poi se cuxna
  let
    value = CHOICES_NOW.values[action]
    is_on = value == ON
  case action
  of Action.Bars: DRAWING.switched(Layer.Bars, is_on)
  of Action.Quotes: quoted(is_on)
  of Action.Glosses: DRAWING.switched(Layer.Glosses, is_on or IS_GLOSS_LENT)
  of Action.Classes: DRAWING.switched(Layer.Classes, is_on)
  of Action.Colours: DRAWING.coloured(is_on)
  of Action.Spelling: DRAWING.spelled(is_on)
  of Action.Structure: structureShown(is_on)
  of Action.Names: meant(value == "meaning")
  of Action.Lines: lined(value == "behind")
  of Action.Letters: DRAWING.switched(Layer.Latin, value == LATIN)
  of Action.Font: DRAWING.lettered(parseEnum[Font](value))
  of Action.Speech: spoke(languageFirst(value, []))
  of Action.View: tabbed(cstring(value))
  of Action.Fresh: onlyNew(is_on)
  of Action.Times: framesShown(is_on)
  of Action.Scale: framesScaled(is_on)
  of Action.New .. Action.Close: doAssert false, "Act should hold no value; got `" & $action & "`."
  controlled(action)
  if action == Action.Speech:
    keysListed()
    settingsShown()
  if not byId("palette-back").hidden.to(bool):
    listed(byId("palette-input").value.to(cstring), rowChosen())


proc settingsRead(text: string) =
  ## tcidu le vreji gi'e galfi no se jarco
  ##   .i le bangu poi le prenu na cuxna ke'a cu stali
  let speech = CHOICES_NOW.values[Action.Speech]
  TEXT_SETTINGS = text
  (CHOICES_NOW, KEYS_NOW, FAULTS) = text.taken(CHOICES_NOW)
  if Action.Speech notin CHOICES_NOW.chosen: CHOICES_NOW.values[Action.Speech] = speech
  CHOICES_TEXT = CHOICES_NOW
  hinted()


proc settingsStored() =
  ## le samtci cu ralte le vreji
  ##   .i le pamoi vreji na se ralte
  ##   .i se ki'u bo pa prenu poi cuxna no da cu cpacu ro cnino batke be pa cnino papri
  ##   .i le papri be le tricu cu tcidu le bangu ne'i `KEY_LANGUAGE`
  if TEXT_SETTINGS == TEXT_FIRST: unstored(KEY_SETTINGS)
  else: storedTo(KEY_SETTINGS, cstring(TEXT_SETTINGS))
  unstored(KEY_LINES)
  if Action.Speech in CHOICES_NOW.chosen:
    storedTo(KEY_LANGUAGE, cstring(CHOICES_NOW.values[Action.Speech]))
  settingsShown()


proc settingsWritten() =
  ## ciska ro se cuxna poi cenba le vreji
  ##   .i ro pinka .e ro batke poi pa drata canko pu ciska cu klama le vreji
  ##   .i ku'i ro se cuxna be le vi canko cu stali
  ##   .i ki'u bo pa prenu cu ka'e karbi re se ciska ne'i re canko
  ##   .i ti fasnu ba lo nu le papri cu jarco le se cuxna to `turned` toi
  unlater(TIMER_SETTINGS)
  TIMER_SETTINGS = 0
  let held = storedAt(KEY_SETTINGS)
  if held.lengthUnits > 0 and held != cstring(TEXT_SETTINGS):
    let now = CHOICES_NOW
    settingsRead($held)
    CHOICES_NOW = now
  TEXT_SETTINGS = TEXT_SETTINGS.written(CHOICES_TEXT, CHOICES_NOW)
  CHOICES_TEXT = CHOICES_NOW
  settingsStored()


proc settingsTaken(text: string) =
  ## le papri cu pilno pa drata vreji gi'e jarco ro valsi poi cenba
  unlater(TIMER_SETTINGS)
  TIMER_SETTINGS = 0
  let
    was = CHOICES_NOW.values
    chords = KEYS_NOW.mapIt(it.chord)
  settingsRead(text)
  settingsStored()
  for action in ACTIONS_HELD:
    if CHOICES_NOW.values[action] != was[action]: applied(action)
  if not DRAWING.isNil and KEYS_NOW.mapIt(it.chord) != chords: DRAWING.carded(DRAWING.clicked)


proc settingsReplaced(text: string) =
  ## pa mulno vreji cu basti le ca vreji
  ##   .i le papri cu ralte ri ze'a lo nu le papri cu kalri
  if TIMER_SETTINGS != 0: settingsWritten()
  if text == TEXT_SETTINGS: return
  TEXTS_BEFORE.add TEXT_SETTINGS
  settingsTaken(text)


proc settingsReturned() =
  ## le romoi vreji poi se basti cu xruti
  ##   .i le ca vreji cu klama le krasi be le liste
  ##   .i se ki'u bo no vreji cu se cirko
  if TIMER_SETTINGS != 0: settingsWritten()
  TEXTS_BEFORE.keepItIf(it != TEXT_SETTINGS)
  if TEXTS_BEFORE.len == 0: return
  let text = TEXTS_BEFORE.pop
  TEXTS_BEFORE.insert(TEXT_SETTINGS, 0)
  settingsTaken(text)


proc settingsJoined() =
  ## cpacu ro batke poi pa drata canko pu ciska
  ##   .i le canko na ciska le vreji
  ##   .i ki'u bo re canko da'i cu fanta simxu ze'a le mulno temci
  let held = storedAt(KEY_SETTINGS)
  if TIMER_SETTINGS != 0 or held.lengthUnits == 0 or held == cstring(TEXT_SETTINGS): return
  let now = CHOICES_NOW
  settingsRead($held)
  TEXT_SETTINGS = TEXT_SETTINGS.written(CHOICES_TEXT, now)
  (CHOICES_NOW, CHOICES_TEXT) = (now, now)
  settingsShown()


proc turned(action: Action, value = FLIP) =
  ## cuxna `value` .a le bavla'i valsi fi pa se cuxna gi'e ciska ri fi le vreji
  ##   .i ro batke .e ro linji be le liste cu klama ti
  ##   .i le glico valsi poi `onlyNew` cu jarco cu mipri ca lo nu le prenu cu cenba ri
  ##   .i le vreji cu denpa le bavla'i gunka
  ##   .i ki'u bo le prenu cu denpa le papri gi'e na denpa le vreji to `#1489` toi
  let is_lent = action == Action.Glosses and IS_GLOSS_LENT
  CHOICES_NOW = CHOICES_NOW.picked(action, if is_lent and value == FLIP: OFF else: value)
  if is_lent: IS_GLOSS_LENT = false
  applied(action)
  if TIMER_SETTINGS == 0: TIMER_SETTINGS = later(Work.Controls, settingsWritten, 0)


proc settingsSaid(caption: Option[Caption]) =
  ## cusku le jalge be lo nu fukpi .a lo nu dunda .a lo nu cpacu le vreji
  byId("settings-said").textContent = if caption.isSome: said(caption.get) else: ""


proc settingsCopied() =
  ## fukpi le vreji fi le vreji pe le samtci
  if TIMER_SETTINGS != 0: settingsWritten()
  let text = promised()
  clipboardWritten(text.text, proc(is_written: bool) =
    settingsSaid(some(if is_written: Caption.Copied else: Caption.Uncopied)))
  text.given(cstring(TEXT_SETTINGS))


proc settingsGiven() =
  ## dunda le vreji ta'i pa datnyvei
  ##   .i le batke cu mipri va'o lo nu le papri na ka'e dunda da
  ##   .i ku'i pa batke be le skami cu ka'e zukte ji'a ca la'e di'u
  if byId("settings-save").hidden.to(bool):
    settingsSaid(some(Caption.Unsaved))
    return
  if TIMER_SETTINGS != 0: settingsWritten()
  settingsSaid(none(Caption))
  given(NAME_SETTINGS, TEXT_SETTINGS, proc(giving: Giving) =
    settingsSaid(some(parseEnum[Caption]($giving))))


proc settingsFiled(text: string) =
  ## le datnyvei poi le prenu cu cuxna ke'a cu basti le vreji
  ##   .i pa datnyvei poi na vasru lo se cuxna cu basti no da
  let is_foreign = text.isForeign
  settingsSaid(if is_foreign: some(Caption.SettingsForeign) else: none(Caption))
  if not is_foreign: settingsReplaced(text)


proc settingsButton(action: Action): JsObject =
  ## le batke poi zukte `action` ne'i le stuzi be le vreji .a le stuzi be lo nu ciska
  if action == Action.Settings: byId("settings-field")
  else: byId("settings").query(cstring("[data-keys=\"" & $action & "\"]"))


proc settingsActed(action: Action) =
  ## kalri le stuzi be le vreji gi'e samcu'a le batke poi zukte `action`
  ##   .i se ki'u bo le prenu cu viska le jalge
  ##   .i lo samtci cu kalri le liste be lo datnyvei va'o lo nu le prenu cu danre po'o
  ##   .i va'o lo drata le batke cu ponse le cuxna gi'e denpa pa nu danre
  ##   .i le stuzi poi pu kalri cu muvdu ji'a
  ##   .i ki'u bo no nu kalri cu fasnu ca la'e di'u to `wiredSettings` toi
  let (node, part) = (action.settingsButton, byId("settings"))
  paletted(true)
  part.open = true
  node.focusedStill
  part.scrolledToTop
  if action != Action.Settings: discard node.click()


proc acted(action: Action) =
  ## zukte le se zukte poi pa batke .a pa nu danre cu cpedu ke'a
  case action
  of Action.Names .. Action.Scale: turned(action)
  of Action.New: replaced("")
  of Action.Explain: explained()
  of Action.Next: problemNext()
  of Action.CopyGloss: glossCopied()
  of Action.CopyNif: nifCopied()
  of Action.Keep: keptSaid()
  of Action.Wider, Action.Narrower, Action.Earlier, Action.Later:
    followedNow()
    if action == Action.Wider: widened()
    elif action == Action.Narrower: narrowed()
    else: sidled(if action == Action.Earlier: -1 else: 1)
    returned()
  of Action.Settings .. Action.OwnSettings: settingsActed(action)
  of Action.Menu: paletted(byId("palette-back").hidden.to(bool))
  of Action.Close:
    if not byId("palette-back").hidden.to(bool):
      paletted(false)
      return
    # le prenu cu catlu le se cuxna pe le karda poi ba ganlo to `#1948` toi
    #   .i ku'i le korbi cu ka'e darno ri gi'a stali le krasi be le selci'a
    let is_carded = not DRAWING.isNil and (DRAWING.clicked.isSome or IS_LOOKED_UP)
    STACK.setLen 0
    if not DRAWING.isNil: DRAWING.closed
    returned(should_show = not is_carded)


proc settingsOpened() =
  ## le papri cu cfari ta'i ro se cuxna be le prenu
  ##   .i le bangu poi le prenu na cuxna ke'a cu se cpedu le samtci
  ##   .i pa pu papri cu ralte le stuzi be le se ciska ne'i `KEY_LINES`
  let held = storedAt(KEY_SETTINGS)
  var text = if held.lengthUnits > 0: $held else: TEXT_FIRST
  if held.lengthUnits == 0 and storedAt(KEY_LINES) == "behind":
    text = text.written(CHOICES_FIRST, CHOICES_FIRST.picked(Action.Lines, "behind"))
  CHOICES_NOW.values[Action.Speech] =
    $languageFirst($storedAt(KEY_LANGUAGE), languagesAsked().mapIt($it))
  settingsRead(text)
  for action in ACTIONS_HELD: applied(action)


proc wiredSettings() =
  ## jitro ro batke be ro se cuxna .e le stuzi be le vreji
  for node in DOCUMENT_PAGE.queryAll("[data-setting]"):
    let
      action = parseEnum[Action]($node.attributeOf("data-setting"))
      value = if node.hasAttribute("data-value"): $node.attributeOf("data-value") else: FLIP
    capture action, value:
      if node.matchesOn("input"):
        node.listened("change", Work.Controls, proc(event: JsObject) =
          turned(action, if event.target.checked.to(bool): ON else: OFF))
      else:
        node.listened("click", Work.Controls, proc(event: JsObject) = turned(action, value))
  # le klani be lo srera .e le batke pe le bavla'i srera cu cuxna le bavla'i srera
  byId("count-problems").listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    acted(Action.Next))
  # `macOS` cu pilno `Ctrl+↑` .e `Ctrl+↓`
  #   .i se ki'u bo le liste be lo batke cu mipri ri ca ti
  for node in DOCUMENT_PAGE.queryAll(".other"): node.hidden = IS_APPLE
  let field = byId("settings-field")
  # pa clani pagbu be le liste cu cfari le gapru be ri ca lo nu kalri
  for (id, shown) in [(cstring("about"), keysListed), (cstring("settings"), settingsShown)]:
    let part = byId(id)
    capture shown, part:
      part.listened("toggle", Work.Controls, proc(event: JsObject) =
        shown()
        if part.open.to(bool): part.scrolledToTop)
  field.listened("input", Work.Controls, proc(event: JsObject) =
    settingsTaken($field.value.to(cstring)))
  byId("settings-first").listened("click", Work.Controls, proc(event: JsObject) =
    settingsReplaced(TEXT_FIRST))
  byId("settings-before").listened("click", Work.Controls, proc(event: JsObject) =
    settingsReturned())
  byId("settings-copy").listened("click", Work.Controls, proc(event: JsObject) = settingsCopied())
  byId("settings-save").listened("click", Work.Controls, proc(event: JsObject) = settingsGiven())
  byId("settings-file").listened("change", Work.Controls, proc(event: JsObject) =
    event.target.fileRead(proc(text: cstring) = settingsFiled($text)))
  whenGiving(proc() = byId("settings-save").hidden = false)
  SELF.listened("storage", Work.Controls, proc(event: JsObject) = settingsJoined())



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


proc wentTo(key: Key) =
  ## cuxna le valsi `key` gi'e muvdu ri fi le se viska
  if DRAWING.isNil: return
  STACK.setLen 0
  key.picked
  let host = key.view.wordNode(key.index)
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
  IS_LOOKED_UP = true
  if not DRAWING.isNil:
    if DRAWING.clicked.isSome: DRAWING.clicked = none(Key)
    DRAWING.sided
  let
    group = reading.toGroup
    card = spanned("section", "card")
    top = spanned("div", "top")
    titles = spanned("div", "titles")
  titles.append spanned("span", cstring("title w " & $CLASS_GROUP[group]), spoken).lojbanic
  titles.append spanned("span", "kind", cstring(KINDS[group][LANGUAGE_SHOWN] & " · " &
      reading.toGloss))
  top.append titles
  top.append closing()
  card.append top
  card.append spanned("p", "key meaning", found.gloss).anglic
  card.entried(found.definition)
  card.cardShown


proc glossHeld(): cstring =
  ## le selci'a be lo valsi .e lo glico valsi be ri ta'i re linji ro jufra
  ##   .i pa jufra cu cfari bu'u ro valsi pe `I` .a `NIhO` to `sentenceAt` toi
  var sentences: seq[seq[(string, string)]]
  for view in DRAWING.views:
    for i in 0..<view.model.words.len:
      template word: untyped = view.model.words[i]
      if sentences.len == 0 or word.isOpener: sentences.add @[]
      let found = word.spoken.toMeaning
      sentences[^1].add ($word.text, if found.isSome and found.get.gloss.lengthUnits > 0:
          $found.get.gloss else: $word.gloss)
  cstring(interlinear(sentences))


proc copied(copy: Copy) =
  ## fukpi `copy` fi le vreji pe le samtci gi'e cusku le jalge be ri
  ##   .i le samtci cu cpacu pa nupre ca lo nu danre gi'e cpacu le selci'a ba lo nu le gunka cu
  ##       tcidu ro ju'agri to `piecesAsked` toi
  ##   .i pa samtci cu ka'e to'e curmi le nu fukpi
  ##   .i se ki'u bo le notci cu denpa le danfu be le samtci
  ##   .i le romoi nu fukpi cu basti ro nu fukpi poi denpa
  ##   .i ki'u bo no da dunda le selci'a be pa se basti
  ##   .i se ki'u bo le samtci cu cusku no danfu be ri
  drawnPending()
  (COPY_LAST, COPY_AWAITED) = (promised(), copy)
  clipboardWritten(COPY_LAST.text, proc(is_written: bool) =
    noticed(said(if is_written: Caption.Copied else: Caption.Uncopied)))
  piecesAsked()


proc nifCopied() = copied(Copy.Nif)
  ## fukpi le selci'a be fi `NIF` pe le se ciska


proc glossCopied() = copied(Copy.Gloss)
  ## fukpi ro valsi .e le glico valsi be ri


proc explained() =
  ## ctuca le jufra poi vasru le valsi pe le korbi .a le se cuxna
  drawnPending()
  if DRAWING.isNil: return
  let word = focusWord()
  if word.isNone: return
  let view = word.get.view
  var top = -1
  for bar in view.lookups.chains[word.get.index]:
    if Category(view.model.bars[bar].category) == Category.Bridi and (top < 0 or
        view.model.bars[bar].height > view.model.bars[top].height): top = bar
  if top >= 0:
    STACK.setLen 0
    Key(view: view, is_word: false, index: top).picked
    returned()


type Command = object  # pa linji poi zukte
  ## pa se zukte pe le liste
  group: Caption  ## le girzu
  label: cstring  ## le cmene
  state: cstring = ""  ## le ca se cuxna .a lo kunti selci'a
  key: cstring = ""  ## le batke .a lo kunti selci'a
  is_rested: bool  ## le liste cu jarco ti ji'a va'o lo nu le se sisku cu kunti
  line: int = -1  ## le stuzi ne'i `LINES_KEPT` .a li -1 va'o lo nu le prenu pu ciska le cmene
  act: proc()


  ## le cmene be le batke pe pa se zukte


proc lineFirst(text: cstring, most: int): cstring {.importjs:
  "(#.trim().split('\\n', 1)[0].slice(0, #))".}
  ## le pamoi linji be pa se ciska poi cmene ri
proc lineFirst(text: cstring): cstring = text.lineFirst(LABEL_MOST)
  ## le cmene be pa se ciska ne'i le liste be lo se zukte


proc rowed(list: JsObject, name, label, state, key: cstring, act: proc()): JsObject =
  ## jmina pa linji be le liste be lo se zukte poi zukte `act` ca lo nu cuxna ke'a
  ##   .i `name` cu cmene le linji ne'i ro bangu be le papri to `rowChosen` toi
  ##   .i `state` cu cusku le se zukte mu'u zoi gy. on .gy. .a lo kunti selci'a
  ##   .i `key` cu ctuca le batke pe le se zukte .a lo kunti selci'a
  result = spanned("div", "row")
  result.attribute("role", "option")
  result.attribute("tabindex", "-1")
  result.attribute("id", cstring("palette-row-" & $ROWS.len))
  result.attribute("data-row", name)
  result.append spanned("span", "", label)
  result.append spanned("span", "k", state)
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
  list.append head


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


proc seenRowed(list: JsObject, seen: seq[Key])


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
  row.attribute("data-row", cstring("word ").join(spoken))
  names.append spanned("span", cstring("title w " & $CLASS_GROUP[group]), spoken).lojbanic
  names.append texted(" ")
  names.append spanned("span", "", found.gloss).anglic
  names.append texted(" ")
  names.append spanned("span", "k", cstring(reading.toGloss & (if reading.is_word:
      " · " & ($reading.kind).toLowerAscii.replace("h", "'") else: "")))
  top.append names
  top.append spanned("span", "k", cstring("⏎ ") & said(Caption.OpenCard))
  row.append top
  if found.definition.lengthUnits > 0:
    row.append spanned("span", "definition", found.definition).anglic
  var seen: seq[Key]
  for view in DRAWING.views:
    for i in 0..<view.model.words.len:
      if view.model.words[i].spoken == spoken:
        seen.add Key(view: view, is_word: true, index: i)
  ROWS.add proc() =
    if seen.len > 0: seen[0].wentTo else: cardLookedUp(spoken, found, reading)
  let at = ROWS.high
  row.listened("click", Work.Controls, proc(event: JsObject) =
    discard event.stopPropagation()
    ran(at))
  row.listened("pointermove", Work.Controls, proc(event: JsObject) =
    if not event.isTouch: moved(at))
  list.append row
  if should_list_seen: list.seenRowed(seen)


proc seenRowed(list: JsObject, seen: seq[Key]) =
  ## jmina le linji be ro stuzi be pa valsi ne'i le se ciska fi le liste `list`
  ##   .i `seen` cu liste ro stuzi be le valsi
  for n, key in seen[0 ..< min(seen.len, FOUND_MOST)]:
    let
      (phrase, place) = key.view.model.placement(key.view.lookups, key.index, LANGUAGE_SHOWN)
      line = foundLine(LANGUAGE_SHOWN, key.sentenceAt, phrase, place)
    capture key:
      let row = list.rowed(cstring("seen " & $n), cstring(line), said(Caption.GoTo), "",
          proc() = key.wentTo)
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


proc linesKept() =
  ## ralte le clani cmene .e ro selci'a poi le se sisku cu ka'e mapti ke'a fi ro linji
  ##   .i ro selci'a cu se cenba fi `normal` pa roi fi ro bangu
  ##   .i ki'u bo ro lerfu poi le prenu cu ciska ke'a cu sisku ro linji to `#1489` toi
  if LINES_KEPT[LANGUAGE_SHOWN].len > 0: return
  for action in Action:
    for value in "" & action.names:
      let label = action.toLine(value, LANGUAGE_SHOWN)
      LINES_KEPT[LANGUAGE_SHOWN].add (cstring(label),
          (label & action.wordings(value, LANGUAGE_SHOWN)).mapIt(it.normal))


proc commandsAll(is_given, is_valued: bool): seq[Command] =
  ## ro se zukte pe le liste ta'i le porsi be le vomoi pixra
  ##   .i va'o lo nu `is_given` cu jetnu kei ji'a ro mupli .e ro se ciska be le prenu
  ##   .i va'o lo nu `is_valued` cu jetnu kei ji'a ro valsi be ro se cuxna cu ponse pa linji
  ##   .i se ki'u bo le prenu cu ka'e ciska pa se cuxna mu'u `glosses on` to `#1935D4 a` toi
  # ro fancu poi selzba ne'i pa nu rapli cu ralte pa cmima po'o ta'i lo nu dunda ri pa fancu
  proc acting(action: Action): proc() = (proc() = acted(action))
  proc turning(action: Action, value: string): proc() = (proc() = turned(action, value))
  proc clicking(button: JsObject): proc() = (proc() = discard button.click())
  proc replacing(held: Kept): proc() = (proc() = replaced(held.text, held.key, held.caret))

  linesKept()
  for caption in [Caption.Text, Caption.Show]:
    for action in Action:
      if action.group != caption or action in ACTIONS_UNLISTED or
          (action in ACTIONS_FILE and action.settingsButton.hidden.to(bool)): continue
      result.add Command(group: caption, label: said(action.help), key: action.shownKey,
          state: cstring(action.shownValue(CHOICES_NOW.values[action], LANGUAGE_SHOWN)),
          is_rested: action in ACTIONS_RESTED, line: LUT_LINE_BY_ACTION[action],
          act: action.acting)
      if not is_valued: continue
      for k, value in action.names:
        let line = LUT_LINE_BY_ACTION[action] + 1 + k
        result.add Command(group: caption, label: LINES_KEPT[LANGUAGE_SHOWN][line].label,
            line: line, act: action.turning(value))
  if not is_given: return
  for button in byId("samples").queryAll("button"):
    result.add Command(group: Caption.Samples, label: button.textContent.to(cstring),
        act: button.clicking)
  for k in 0..<TEXTS_LISTED.len:
    result.add Command(group: Caption.Texts, label: TEXTS_LISTED[k].text.lineFirst,
        act: TEXTS_LISTED[k].replacing)


proc rowChosen(): cstring =
  ## le cmene be le linji poi se cuxna ne'i le liste be lo se zukte .a lo kunti selci'a
  ##   .i ri na cenba va'o lo nu le bangu be le papri cu cenba
  let node = byId("palette-list").querySelector("[aria-selected=\"true\"]")
  if node.isNull: "" else: node.attributeOf("data-row")


proc rowAt(list: JsObject, name: cstring): int =
  ## le stuzi be le linji poi le cmene be ke'a cu du `name` .a li -1
  for k, node in list.queryAll("[role=option]"):
    if node.attributeOf("data-row") == name: return k
  -1


proc listed(query: cstring, name_row: cstring = "") =
  ## jmina ro linji poi mapti le se sisku le liste be lo se zukte
  ##   .i lo girzu cu porsi ta'i le traji vajni linji be ri
  ##   .i lo linji cu porsi ta'i lo ni vajni
  ##   .i pa se sisku poi du pa valsi cu jarco ro se zukte ta'i le porsi be le vomoi pixra
  ##   .i lo kunti se sisku cu jarco ro batke pe `#menu` .e ro se zukte poi ponse no batke
  ##       to `#1561` toi
  ##   .i le linji po'u `name_row` cu se cuxna va'o lo nu ri zvati le cnino liste
  ##       to `rowChosen` toi
  let
    list = byId("palette-list")
    is_blank = ($query).normal.len == 0
  byId("palette").toggled("searched", not is_blank)

  # jarco le se zukte poi ponse no batke va'o lo nu le se sisku cu kunti
  #   .i no linji cu se cuxna
  #   .i ki'u bo pa nu danre `Enter` cu na ka'e zukte pa da poi le prenu na cuxna ke'a
  #   .i ro linji cu stali va'o lo nu no selci'a be ri cu cenba to `#1489` toi
  if is_blank:
    let commands = commandsAll(is_given = false, is_valued = false)
    var texts = cstring($LANGUAGE_SHOWN)
    for command in commands:
      if command.is_rested:
        texts = texts.join("\n").join(command.label).join(command.state).join(command.key)
    if list.changedTo(texts):
      list.emptied
      ROWS.setLen 0
      for k, command in commands:
        if command.is_rested:
          discard list.rowed(cstring($k), command.label, command.state, command.key, command.act)
    moved(list.rowAt(name_row))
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
    commands = commandsAll(is_given = not is_word,
        is_valued = not is_word and ' ' in ($query).normal)
    filter = if is_word: "" else: ($query).normal
    groups_all = [Caption.WordGroup, Caption.Show, Caption.Text, Caption.Samples, Caption.Texts]
  var matches, groups: seq[(Match, int)]
  for k in 0..<commands.len:
    let best = if commands[k].line < 0:
        filter.matchedAny([($commands[k].label).normal], Field.Command)
      else: filter.matchedAny(LINES_KEPT[LANGUAGE_SHOWN][commands[k].line].texts, Field.Command)
    if best.isSome: matches.add (best.get, k)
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
      if commands[k].group != groups_all[g]: continue
      let row = list.rowed(cstring($k), commands[k].label, commands[k].state, commands[k].key,
          commands[k].act)
      # le cmene be pa mupli .a pa se ciska be le prenu cu lojbo ne'i ro bangu be le papri
      if groups_all[g] in {Caption.Samples, Caption.Texts}: discard row.firstElementChild.lojbanic
  moved(if ROWS.len > 0: max(0, list.rowAt(name_row)) else: -1)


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
  for k in 0..<samples.len: samples[k].pressed(TEXTS_GIVEN[k] == TEXT_CURRENT)


proc paletted(is_shown: bool) =
  ## jarco ja mipri le liste be lo se zukte
  ##   .i lo nu mipri cu xruti le cuxna pe le batke le selci'a to `returned` toi
  let back = byId("palette-back")
  if back.isNull or back.hidden.to(bool) != is_shown: return
  back.hidden = not is_shown
  IS_SOUGHT = false
  # le liste cu cpana le papri to `#1948` toi
  #   .i se ki'u bo pa nu mipri ri na muvdu le papri
  #   .i pa danre poi mipri le liste cu sisti lo nu jgari le linji
  #   .i ku'i lo pagbu ka'e denpa ca la'e di'u lo nu pixra
  #   .i se ki'u bo le papri cu jgari za'u re'u
  if not is_shown:
    let line = if DRAWING.isNil: none(Line) else: DRAWING.lineWatched
    returned(should_show = false)
    if line.isSome: lineHeld(line.get)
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


const ITEMS_MENU = cstring(
    "button, .menu input, [type=file], summary, a, textarea, [role=option]")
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
  if event.target == byId("settings-field") and event.key.to(cstring) != "Tab": return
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
    if items[at].matchesOn("[type=checkbox]"): items[at].flipped else: discard items[at].click()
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
    let text = TEXT_CURRENT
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
    event.clipboardData.setData("text/plain", TEXT_CURRENT.slice(low, high))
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
    if IS_COMPOSING or event.isComposing.to(bool):
      wideTyped()
      return
    if readBack()[0] != TEXT_CURRENT: adopted(none((int, int, bool))))
  # pa nu muvdu le papri cu vimcu le se cuxna pe le pevycpu
  #   .i se ki'u bo pa valsi poi le papri cu muvdu ke'a fi le pevycpu cu jarco no karda
  SELF.listened("scroll", Work.Scrolling, proc(event: JsObject) =
    IS_SCROLLED = true
    caretReleased()
    if ROOM > 0: roomShrunk()
    if IS_BUSY: viewSent()
    if DRAWING.isNil: return
    DRAWING.loadAsked
    if DRAWING.clicked.isSome: DRAWING.chosenKept
    if DRAWING.hovered.isNone: return
    DRAWING.hovered = none(Key)
    DRAWING.highlighted(DRAWING.clicked))
  # le papri cu muvdu fi le se cuxna ji'a va'o lo nu pa cnino pixra cu sisti le pu nu muvdu
  #     to `#1561` toi
  #   .i le remoi nu muvdu cu fasnu pa roi po'o
  #   .i ba bo le papri cu jgari le linji pe le se cuxna gi'e nai jgari le pu linji
  #   .i ki'u bo ro pagbu poi se pixra ba di'u cu galfi le ni clani be le papri
  SELF.listened("scrollend", Work.Scrolling, proc(event: JsObject) =
    if not IS_REVEALING: return
    IS_REVEALING = false
    if DRAWING.isNil or DRAWING.clicked.isNone: return
    DRAWING.revealed(is_still = true)
    IS_REVEALING = false  # `revealed` cu cupra lo drata namcu
    DRAWING.chosenKept
    lineHeld((DRAWING.offsetClicked, true, TOP_CHOSEN)))
  # le jbobatke pe pa fonxa cu kalri ja ganlo gi'e se ki'u bo galfi le pagbu poi le mlana cu cpana
  #     ke'a to `viewFitted` toi
  #   .i pa valsi poi pu se viska cu muvdu lo gapru be pa jbobatke poi kalri
  #   .i ku'i pa valsi poi pu na se viska cu muvdu no da
  proc fitted() =
    ## le mlana cu cpana le ca se viska
    let (top, bottom) = (PLACE_FITTED.top, BOTTOM_FITTED)
    viewFitted()
    if DRAWING.isNil or DRAWING.clicked.isNone or
        BOTTOM_FITTED - PLACE_FITTED.top >= bottom - top: return
    if TOP_CHOSEN in top .. bottom: DRAWING.revealed
  viewFitted()
  if not SELF.visualViewport.isNull and not SELF.visualViewport.isUndefined:
    for name in [cstring("resize"), "scroll"]:
      SELF.visualViewport.listened(name, Work.Scrolling, proc(event: JsObject) = fitted())
  # le mlana cu cenba ba lo nu pa nu samcu'a cu mulno
  #   .i ki'u bo pa degji poi pencu pa batke be le mlana cu vimcu le cuxna pe le batke le selci'a
  #   .i da'i le mlana cu cenba pu lo nu le batke cu se samcu'a gi'e muvdu ri
  for name in [cstring("focusin"), "focusout"]:
    EDITOR.listened(name, Work.Scrolling, proc(event: JsObject) =
      discard later(Work.Scrolling, fitted, 0))
  # ro nu pencu cu cusku le ni pa drata papri pu muvdu le papri to `cornerRead` toi
  #   .i le mlana cu cenba ba lo nu le nu samcu'a .a le nu muvdu cu mulno po'o
  for name in [cstring("touchstart"), "touchmove", "touchend"]:
    capture name:
      DOCUMENT_PAGE.listened(name, Work.Scrolling, is_early = true, handler = proc(
          event: JsObject) =
        event.cornerRead(is_start = name == "touchstart")
        let was_dragged = IS_DRAGGED
        IS_DRAGGED = name == "touchmove"
        if name == "touchend" and was_dragged: fitted())
  DOCUMENT_PAGE.listened("click", Work.Scrolling, is_early = true, handler = proc(
      event: JsObject) = discard later(Work.Scrolling, fitted, 0))

  # pa valsi poi se cuxna gi'e se viska cu stali le se viska ca lo nu le ni ganra cu cenba
  #   .i ti lidne `unitsLoaded` ki'u lo nu ri vimcu le pixra be ro pagbu poi darno le se viska
  #   .i pa barda se viska cu jarco lo pagbu poi na pu se pixra
  SELF.listened("resize", Work.Scrolling, proc(event: JsObject) =
    let (top, bottom) = (TOP_CHOSEN, BOTTOM_FITTED)
    viewFitted()
    piecesLater()
    if DRAWING.isNil: return
    DRAWING.asided
    if top < bottom: DRAWING.chosenHeld(top)
    DRAWING.loadAsked)
  # le linji pe le korbi cu stali ca lo nu pa pagbu cu cenba le ni ganra ba pa nu pixra
  #   .i pa nu danre pa batke .a pa nu muvdu le papri fi le prenu cu sisti lo nu jgari
  #   .i pa nu muvdu le papri secau lo nu danre cu sisti ri ji'a to `caretReleased` toi
  #   .i ro nu cenba cu rapli rinka lo nu jgari to `caretHeld` toi
  #   .i ki'u bo le papri cu pixra pa pagbu po'o ca pa pixra
  #   .i le nu sisti cu lidne le nu le samtci cu jgari pa cnino stuzi to `is_early` toi
  #   .i le nu jgari cu srana pa stuzi be le korbi po'o
  #   .i se ki'u bo pa nu ri muvdu secau lo nu danre cu sisti ri ji'a mu'a lo nu voksa jitro
  #   .i lo nu cenba .e lo nu muvdu le papri secau lo nu danre cu ka'e fasnu ca pa pixra
  #   .i ca la'e di'u le samtci cu benji le nu muvdu ba le nu cenba
  #   .i se ki'u bo le papri cu tcidu le stuzi pe le se viska pu lo nu ri xruti le linji
  discard EDITOR.observed(proc() =
    if not IS_UNIT_SWAPPED: caretReleased()
    if now() >= TIME_HELD_END or IS_REVEALING: return
    # pa linji poi na ponse le korbi cu stali secau lo nu karbi le stuzi be ri
    if CARET_HELD < 0 or caretOffset() == CARET_HELD: lineHeld(LINE_HELD)
    else: TIME_HELD_END = 0.0)
  for name in [cstring("keydown"), "pointerdown", "wheel", "touchstart"]:
    DOCUMENT_PAGE.listened(name, Work.Controls, is_early = true, handler = proc(event: JsObject) =
      TIME_HELD_END = 0.0
      IS_REVEALING = false
      if not DRAWING.isNil: DRAWING.restsFreed)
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
  DOCUMENT_PAGE.querySelector(".bar").listened("focusin", Work.Controls, proc(event: JsObject) =
    quieted(false))
  # le samtci cu ralte le se ciska pu lo nu le papri cu cliva
  #   .i pa fonxa cu ka'e sisti le papri gi'e cupra no `pagehide` ba lo nu ri mipri le papri
  SELF.listened("pagehide", Work.Typing, proc(event: JsObject) = left())
  DOCUMENT_PAGE.listened("visibilitychange", Work.Typing, proc(event: JsObject) = left())
  EDITOR.listened("focusout", Work.Typing, proc(event: JsObject) = wordClosed())
  DOCUMENT_PAGE.listened("selectionchange", Work.Typing, proc(event: JsObject) =
    if not IS_COMPOSING:
      settled()
      let chosen = selectionOffsets()
      if chosen.isSome: (ANCHOR_KEPT, CARET_KEPT, IS_EARLY_KEPT) = chosen.get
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
        event.target.closest(".side, .bar, .palette-back").isNull:
      DRAWING.closed)
  DOCUMENT_PAGE.listened("keydown", Work.Controls, proc(event: JsObject) =
    if event.isComposing.to(bool): return
    IS_TOUCHED = false
    # le papri cu rivbi lo nu danre `Alt+←` .a `Alt+→` va'o lo nu pa pagbu cu se cuxna
    #   .i le papri cu go'i ji'a va'o lo nu no prula'i ja bavla'i pagbu cu zvati
    #   .i ki'u bo pa nu danre poi dukse cu na rinka lo nu le prenu cu cliva le papri
    #   .i ki'u bo `Alt+←` .e `Alt+→` cu batke lo nu muvdu fi le prula'i .a le bavla'i papri
    #       bu'u `Windows` .e `Linux`
    let
      is_chosen = not DRAWING.isNil and DRAWING.clicked.isSome
      is_open = not byId("palette-back").hidden.to(bool)
      is_control = (if IS_APPLE: event.metaKey else: event.ctrlKey).to(bool)
      is_meta = (if IS_APPLE: event.ctrlKey else: event.metaKey).to(bool)
      chord = toChord($event.code.to(cstring), $event.key.to(cstring), is_control,
          event.altKey.to(bool), event.shiftKey.to(bool))
    for k in 0..<KEYS_NOW.len:
      template bound: untyped = KEYS_NOW[k]
        ## `let` cu fukpi pa batke ca ro nu danre ne'i `JavaScript`
      if is_meta or bound.chord != chord: continue
      let action = bound.action.get
      if action in {Action.Earlier, Action.Later} and not is_chosen: continue
      # le liste poi kalri cu pilno lo lerfu .e lo batke poi muvdu
      if is_open and chord.isWriting: continue
      event.prevented
      # le liste cu mipri le karda
      #   .i se ki'u bo lo batke poi cuxna pa pagbu cu zukte no da ca ti
      if is_open and action in ACTIONS_MOVING: return
      # pa batke poi se jgari cu cenba pa se cuxna pa roi
      if action in ACTIONS_HELD:
        let goal = CHOICES_NOW.goal(bound)
        if goal.isNone or event.repeat.to(bool): return
        turned(action, goal.get)
      else: acted(action)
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
  ## jitro ro batke pe lo mupli
  let chips = byId("samples")
  for (name, text) in SAMPLES_SHOWN:
    let button = spanned("button", "chip", cstring(name)).lojbanic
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
      # le krasi cu glico gi'e zvati `title` ne'i ro bangu be le papri
      button = spanned("button", "chip").anglic
    button.append spanned("span", "", work.name.to(cstring)).lojbanic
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


proc letterMeasured(): float {.importjs:
  "(function(e) { var p = document.createElement('span'); " &
  "p.style.cssText = 'position: absolute; visibility: hidden; white-space: pre; " &
  "font: 10.5px/13px var(--mono); letter-spacing: .02em'; " &
  "p.textContent = 'MMMMMMMMMMMMMMMMMMMM'; document.body.append(p); " &
  "var w = p.getBoundingClientRect().width / 20; " &
  "e.style.setProperty('--gl-ch', w + 'px'); " &
  "p.remove(); return w; })(document.getElementById('editor'))".}
  ## mapti le ni ganra be pa lerfu pe le cmene be lo selma'o


proc facesAsked() {.importjs:
  "(function() { document.fonts.forEach(function(f) { f.load(); }); })()".}
  ## le samtci cu cpacu ro tadji be lo lerfu pu lo nu pa pagbu be le papri cu nitcu ri
  ##   .i lo mu lertai be lo lerfu pe la zbalermorna cu klama ji'a va'o lo latmo lerfu
  ##   .i ki'u bo pa nu danre `Alt+Z` cu jarco ri ca le pamoi pixra
  ##   .i le se jdima cu du lo nu le samtci cu gunka ze'a `1.5–2.2 ms` ba lo nu le papri cu bredi
  ##       to `headless Chromium` de'i `2027-01-02` toi
  ##   .i da'i le tadji pe le karda cu klama ca lo nu le pamoi karda cu kalri
  ##   .i ki'u bo le pevycpu cu kalri no karda to `#1920` toi


proc scriptText*(): cstring {.importjs:
  "(document.currentScript ? document.currentScript.text : '')".}
  ## le selci'a pe le samtci poi gunka


proc current*(): Model =
  ## le se tcidu poi le papri cu ca pixra ke'a ta'i pa se tcidu
  ##   .i le cipra po'o cu pilno ri ki'u lo nu ti fukpi ro valsi .e ro linji be ro ju'agri
  result = Model(text: TEXT_CURRENT, is_placed: true)
  if DRAWING.isNil: return
  result.is_placed = DRAWING.views[0].model.is_placed
  for view in DRAWING.views: result.merged(view.model, view.s)
  (result.is_moved, result.waiting) = (DRAWING.is_moved, DRAWING.waiting)


proc loadedAll*() =
  ## pixra ro pagbu be le selci'a pe le papri
  ##   .i le cipra pe `tests/browser` po'o cu pilno ri
  ##   .i le pixra poi ca zvati cu stali lo nu pixra ro pagbu
  ##   .i ku'i pa cnino pixra cu pixra lo pagbu poi jibni le se viska po'o
  if DRAWING.isNil: return
  DRAWING.is_whole = true
  for view in DRAWING.views:
    for u in 0..<view.units.len: view.loaded(u)
  DRAWING.marked(if DRAWING.hovered.isSome: DRAWING.hovered else: DRAWING.clicked)
  DRAWING.namedAnew


proc chunksWords*(): seq[(int, int)] =
  ## le klani be lo pagbu .e lo valsi pe ro girzu pe le pixra to `WORDS_CHUNK` toi
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
  if DRAWING.isNil: return
  for chunk in DRAWING.chunks:
    let slots = chunk.slotsChunk
    var words = 0
    for (view, u) in slots: words += view.units[u].weight
    result.add (slots.len, words)


proc answersTaken*(): int = ANSWERS
  ## lo klani be lo se tcidu poi le gunka cu dunda ke'a


proc readsAsked*(): int = ASKED
  ## lo klani be lo nu le papri cu cpedu lo nu tcidu fi le gunka
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
proc textAsked*(): cstring = WANTED
  ## le selci'a poi le papri cu romoi cpedu lo nu tcidu ke'a
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri


proc toModelParted*(text: cstring): Option[Model] =
  ## le se tcidu be pa ju'agri ta'i ro jufra be ri to `#1489` toi
  ##   .i no da va'o lo nu le ju'agri cu sarcu lo nu tcidu ri ta'i lo mulno
  var job = Job()
  let (_, paragraph) = job.paragraphParted($text, Inf)
  if paragraph.parts.len == 0: return none(Model)
  result = some(paragraph.toModelJoined.to(Model))
  result.get.text = text


proc sentencesRead*(): int = SENTENCES_READ
  ## lo klani be lo jufra .e lo girzu poi le romoi nu tcidu cu cnino tcidu ke'a to `#1489` toi

proc paragraphsRead*(): int = PARAGRAPHS_READ
  ## lo klani be lo ju'agri poi le romoi nu tcidu cu cnino tcidu ke'a
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri


proc rootsLabeled*(): (int, int) =
  ## le klani be ro tricu poi se ciska ku'o .e le klani be ro tricu pe le pixra
  ##   .i pa tricu cu se ciska ca lo nu pa pagbu be ri cu se pixra po'o to `labeled` toi
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
  if DRAWING.isNil: return (0, 0)
  for view in DRAWING.views:
    for k in 0..<view.model.bars.len:
      if view.model.bars[k].parent >= 0: continue
      inc result[1]
      if view.is_rooted[k]: inc result[0]


proc chainsHeld*(): seq[JsObject] =
  ## le cmima be le liste pe `chains` pe ro valsi be le selci'a to `indexed` toi
  ##   .i ri du le cmima gi'e na fukpi ri
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
  if DRAWING.isNil: return
  for view in DRAWING.views:
    for k in 0..<view.lookups.chains.len: result.add view.lookups.chains[k].toJs


proc isIndexFresh*(): bool =
  ## jdice lo du'u ro liste pe `Lookups` pe ro ju'agri cu mintu ro liste poi cnino se zbasu
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
  not DRAWING.isNil and DRAWING.views.allIt(it.lookups == it.model.indexed)


proc partsTaken*(): int = PARTS
  ## lo klani be lo pagbu be lo se tcidu poi le gunka cu dunda ke'a to `#1430` toi


proc partFirst*(): (int, Model) =
  ## le klani be lo ju'agri be'o .e le pamoi pagbu be le se spuda be le romoi nu cpedu
  ##   .i le cipra pe `browser/suite_editor.nim` po'o cu pilno ri
  (PART_FIRST.reads, toModelJob(PART_FIRST.paragraphs, PART_FIRST.waiting))


proc viewAsked*(): Slice[int] = VIEW_ASKED
  ## le stuzi poi se viska ca le romoi nu cpedu ta'i `UTF-16`


proc isWorking*(): bool = not WORKER.isNil
  ## jdice lo du'u pa gunka cu tcidu le selci'a


proc isUnread*(): bool =
  ## jdice lo du'u le papri cu denpa le se tcidu be pa selci'a poi cenba
  ##   .i pa valsi poi ca'o se ciska cu ralte le se tcidu poi klama to `paragraphsTaken` toi
  ##   .i ca la'e di'u le papri cu denpa le prenu gi'e na denpa le gunka
  ##   .i lo cipra po'o cu pilno ri ki'u lo nu `current` cu fukpi ro valsi .e ro linji
  not DRAWING.isNil and DRAWING.is_moved and not (CARET_TYPED >= 0 and IS_JOB_PENDING and
      TEXT_ASKED == textWanted(TEXT_CURRENT, CARET_TYPED))


proc isAsking*(): bool = IS_BUSY or IS_WANTED
  ## jdice lo du'u le papri cu denpa pa se tcidu


proc isWaiting*(): bool =
  ## jdice lo du'u le papri cu denpa pa se tcidu .a pa nu pixra to `aheadLater` .e `loadAsked` toi
  ##   .i ji'a le papri cu ka'e denpa pa pagbu be le tricu .a le selci'a be fi `NIF`
  ##       to `piecesAsked` toi
  ##   .i ji'a le se ciska cu ka'e denpa lo nu le mlana cu katna ri to `placedLater` toi
  ##   .i pa pagbu cu jgari le pu pixra be vo'a gi'e ponse no stuna'u ze'a lo nu denpa
  ##   .i se ki'u bo pa cipra poi ke'a tcidu lo stuna'u cu denpa ji'a pa nu pixra to `#1546` toi
  isAsking() or RAF_AHEAD != 0 or TIMER_AHEAD != 0 or RAF_PIECES != 0 or IS_PIECE_PENDING or
      COPY_AWAITED != Copy.None or IS_PLACE_PENDING or TIMER_QUOTES != 0 or
      (not DRAWING.isNil and (DRAWING.raf_load != 0 or DRAWING.timer_load != 0))


proc facesTaken() =
  ## mapti le ni ganra be ro lerfu ba lo nu le papri cu cpacu pa cnino tadji be lo lerfu
  ##   .i rapypunji ro cmene va'o lo nu le ni ganra be pa lerfu cu cenba to `#1561` toi
  ##   .i ki'u bo le pamoi pixra cu lidne lo nu le tadji cu klama
  let old = lettersWide()
  LUT_WIDTH_BY_LETTER.widthsCleared
  if old == 0.0 or DRAWING.isNil: return
  widthsMeasured([])
  if lettersWide() != old: DRAWING.renamed


proc opened*(held: Kept) =
  ## jarco le romoi se ciska be le prenu ca lo nu le papri cu cfari
  ##   .i le papri cu jarco le linji pe le korbi
  ##   .i ku'i pa prenu cu ka'e muvdu le papri ze'a lo nu le samtci cu klama to `opening.nim` toi
  ##   .i ca la'e di'u le se viska cu stali
  let is_scrolled = scrolledAt() > 0
  (KEPT_KEY, KEPT_TEXT) = (held.key, held.text)
  (ANCHOR_KEPT, CARET_KEPT, IS_EARLY_KEPT) = (held.caret, held.caret, false)
  changed(held.text, held.caret, is_shown = true)
  if is_scrolled: EDITOR.focusedStill else: EDITOR.focused
  selected(held.caret, held.caret)
  if not is_scrolled: caretShown()


proc wiredPage*() =
  ## jitro le stuzi be lo nu ciska .e lo batke gi'e pixra le romoi se ciska be le prenu
  ##   .i va'o lo nu le samtci cu ralte no se ciska kei jarco le lisri to `TEXT_TALE` toi
  EDITOR = byId("editor")
  EDITOR.contentEditable = cstring("true")
  discard EDITOR.removeAttribute("aria-readonly")
  for node in DOCUMENT_PAGE.queryAll(".page"): node.toggled("opening", false)
  wiredSettings()
  wiredEditor()
  wiredControls()
  wiredStructure()
  wiredPalette()
  wiredFrames()
  settingsOpened()
  WIDTH_LETTER = letterMeasured()
  DOCUMENT_PAGE.fonts.ready.then(proc() =
    WIDTH_LETTER = letterMeasured()
    idled(proc() = facesAsked()))
  DOCUMENT_PAGE.fonts.listened("loadingdone", Work.Drawing, proc(event: JsObject) = facesTaken())
  let held = keptAll()
  if held.len == 0:
    # le gunka cu tcidu le lisri ki'u lo nu ri clani
    #   .i se ki'u bo le papri cu jarco le selci'a pu lo nu tcidu
    changed(cstring(TEXT_TALE), 0, is_shown = true)
    EDITOR.focusedStill
    selected(0, 0)
    return
  # le gunka cu tcidu le se ciska be le prenu ki'u lo nu ri ka'e barda
  #   .i pa prenu poi pu ciska cu nitcu no nu ctuca le pamoi nu samcu'a
  for node in DOCUMENT_PAGE.queryAll(".page"): node.toggled("met", true)
  held[0].opened


proc wired() =
  ## jitro le papri gi'e zbasu le gunka
  let script = scriptText()
  wiredPage()
  started(script)


if isWorkerLayers(): SELF.onmessage = answered
elif not DOCUMENT_PAGE.isNull and not defined(testing): wired()
