## ro pagbu be lo selci'a be fi `NIF` be'o pe lo mivyselci'a cu selxra pa pixra be fo `SVG`
##   .i pa linji cu cusku lo selvau be le selci'a
##   .i le papri po'u `pages/editor.html` cu jarco ro pixra
##   .i lo cipra cu cipra lo nu pixra ne'i le jbezba .e le selzba pe `JavaScript`
##
##   |---------------|---------------------------------------------------------------------------|
##   | lo fancu      | lo smuni                                                                  |
##   |---------------|---------------------------------------------------------------------------|
##   | `drawn`       | lo namcu .e lo linji .e lo pixra be ro pagbu be le ca selci'a .e le rebla |
##   | `laidOut`     | punji lo tanxe .e lo karda vu'o pe pa pagbu ta'i lo nu `drawn` punji   |
##   |---------------|---------------------------------------------------------------------------|
##
## ni'o le vi datnyvei cu tcidu lo selci'a be fi `NIF` po'o sepi'o `nif_read.nim` ta'i lo nu ro
##     drata samtci cu tcidu
##   .i le papri cu ralte lo selci'a be fi `NIF` be'o poi lo tcidu be lo mivyselci'a cu dunda ke'a
##       ku'o gi'e pixra le selci'a
##   .i se ki'u bo le pixra cu jarco lo selvau be le se ciska po'o
##   .i ro fancu cu cpacu pa jgena ta'i le stuna'u be ri ne'i le liste be ro jgena
##   .i ki'u bo pa nu pagre pa tricu cu fukpi no jgena
##
## ni'o ro pagbu cu du lo jgena pe pa linji pe le selci'a be fi `NIF`
##   .i ro valsi pe le pagbu cu selxra pa karda
##   .i le karda cu zvati pa pinpoi bu'u le dzikoi be le pixra
##   .i ro karda cu ponse pa rajypau
##   .i le porsi be le karda cu mintu le porsi be le valsi pe le selci'a
##
## ni'o ro javni poi gapru le karda cu tanxe
##   .i le genja cu gapru ro datyta'e
##   .i lo pinpoi pe ro tanxe cu du lo ni le tanxe cu gapru le karda
##   .i se ki'u bo no valsi cu selvau re tanxe pe pa pinpoi
##   .i lo ni lo midju be le re tanxe cu darno cu na mleca lo ni pa rajypau cu ganra
##
## ni'o ro tanxe cu sinxa pa jgena pe le selci'a be fi `NIF`
##   .i pa jgena ka'e porsi lo javni
##   .i ro javni pe le porsi cu vasru pa javni po'o
##   .i le tanxe pe le porsi cu ciska lo cmene be le javni poi traji lo ka jibni lo valsi ku'o ta'i
##       le tcita pe le jgena
##   .i lo cmene cu se lidne le javni poi traji lo ka bartu ku'o .e lo namcu pe le javni ge'u .e lo
##       du'u le porsi cu vasru xo kau javni to `LUT_CHAIN_BY_ENDS` toi
##   .i ki'u bo le jgena cu jarco lo namcu pe le javni poi krasi le porsi
##
## ni'o lo javni poi vasru no valsi cu selxra no tanxe
##   .i ki'u bo no rajypau cu punji le javni
##
## ni'o ro srera jgena to `srera` toi cu tanxe gi'e cmima `err`
##   .i le tanxe cu ciska lo stuzi poi le gerna cu sisti bu'u ke'a ku'o .e le javni poi sisti bu'u
##       le stuzi
##   .i lo cmene be le tanxe cu cusku le srera ta'i lo sampu jufra gi'e liste ro selma'o poi le
##       gerna ka'e tcidu ke'a bu'u le stuzi to `nitcu` toi
##   .i le se jdice be le srera .e le cmene be le tanxe cu krasi pa `Notice` pe `crier`
##       to `faults.nim` pe `ricysoho` .e `#1532` toi
##   .i lo srejge poi vasru no valsi cu selxra pa karda pe vo'a bu'u lo stuzi pe vo'a
##
## ni'o ro pagbu poi no genvla cu vasru ke'a to `rivbi` toi cu karda gi'e cmima `off`
##   .i le karda cu ciska lo cmene be le pagbu be le genturfa'i be'o poi to'e curmi le selvau be le
##       karda
##
## ni'o ro jgena pe le rebla cu ca'o kalri
##   .i lo bavla'i cenba cu basti le jgena
##   .i se ki'u bo le pagbu pe le jgena cu cmima `open`
##
## ni'o ro valsi cu ciska `'` lo stuzi be `h` noi `NIF` ciska ke'a lo stuzi be `'`
##   .i lo selci'a poi zo zoi sitna ke'a na selga'i
##
## ni'o ro stuzi cu klani lo mulna'u `pixel`
##   .i ro namcu cu mulna'u
##   .i se ki'u bo le selzba pe `Nim` .e le selzba pe `JavaScript` ciska le mitselci'a
##   .i lo cipra .e lo minde po'u `drive` cipra la'e di'u
##
## ni'o le papri cu dunda lo tarmi ro klesi be lo pagbu be le pixra
##   .i le pixra cu cusku no skari
##   .i jdima fa lo nu lo clapau cu selxra lo ganxra noi le papri cu muvgau ke'a

{.experimental: "strictFuncs".}

import std/[options, sets, strutils, tables, unicode]

import crier
import ricysoho/[faults, grammar, nif, nif_read, prose, selmaho, tanru, terms]

from ./editor import LINE_DEEP


type  # lo klesi pe le pixra be lo tricu
  KindPlace* {.pure.} = enum  ## lo klesi be lo selpu'i be le pixra
    Rule  ## lo tanxe be pa javni .a pa porsi be lo javni
    Error  ## lo tanxe be pa srejge be'o .a lo karda pe pa srejge poi vasru no valsi
    Word  ## lo karda pe pa genvla
    Unread  ## lo karda pe pa pagbu poi no genvla cu vasru ke'a

  Place* = object  ## lo tanxe .a lo karda vu'o poi le pixra cu punji ke'a
    kind*: KindPlace
    group*: Option[GroupNotice]
      ## le se jdice be le srera .a le pagbu poi na se tcidu
      ##   .i `Manual` cu srera
      ##   .i `Incomplete` cu denpa lo valsi poi ba se ciska
      ##   .i `Note` na srera
      ##   .i ri kunti va'o lo nu no da cu srera
    start*: int = -1
      ## le stuzi poi le pamoi valsi pe le karda cu krasi bu'u ke'a
      ##   .i li ni'u 1 va'o lo nu le selpu'i cu tanxe
    x*: int  ## lo midju poi selmre fo `pixel`
    y*: int  ## lo galkoi poi selmre fo `pixel`
    height*: int
      ## lo ni le selpu'i cu gapru le karda kei ta'i lo pinpoi
      ##   .i li 0 va'o lo nu le selpu'i cu karda
    first*: int  ## lo rajypau pe le pamoi karda poi cnita le selpu'i
    last*: int  ## lo rajypau pe le romoi karda poi cnita le selpu'i
    lines*: seq[string]
      ## lo linji poi le selpu'i cu ciska ke'a
      ##   .i lo galyli'i cu lidne lo dzili'i
    title*: string
      ## lo selci'a poi lo tcidu cu viska ke'a ca lo nu farsni le selpu'i
      ##   .i lo kunti lerpoi va'o lo nu no selci'a cu zasti
    parent*: int
      ## lo namcu pe le selpu'i poi gapru le vi selpu'i
      ##   .i li ni'u 1 va'o le genja
    words*: int
      ## lo du'u le karda cu vasru xo kau valsi
      ##   .i li 0 va'o lo nu le selpu'i cu tanxe

  Bracket* = tuple[first, last: int, label: string, group: GroupNotice]
    ## lo linji poi selxra ne'a lo karda pe lo javni poi ca'o kalri
    ##   .i `first` .e `last` cu namcu lo karda

  PartDrawn* = object  ## lo selpu'i pe pa pagbu poi selxra ku'o .e lo ni le pixra cu barda
    places*: seq[Place]
      ## ro karda cu lidne ro tanxe
      ##   .i le porsi be le karda cu mintu le porsi be le valsi pe le selci'a
      ##   .i lo panzi cu lidne lo rirni
    brackets*: seq[Bracket]  ## ro linji poi selxra ne'a lo karda
    width*: int
    height*: int
    language*: Language  ## le bangu be le sampu jufra be ro srera

  DrawingLive* = object
    ## lo pixra be le ca selci'a be fi `NIF`
    ##   .i le klesi cu vasru lo selci'a be fi `HTML` be'o pe ro pagbu ge'u .e lo namcu .e lo linji
    html*: string
      ## ro pagbu cu selxra pa `figure` poi cmima `part`
      ##   .i lo pixra cu selpoi ta'i le pagbu
      ##   .i lo pixra pe le rebla cu romoi
    status*: string  ## lo linji poi cusku lo selvau be le pagbu
    count_parts*: int
    count_words*: int  ## lo du'u lo genvla cu vasru xo kau valsi
    count_errors*: int  ## lo du'u le pixra cu vasru xo kau srera
    count_incomplete*: int  ## lo du'u le pixra cu vasru xo kau srejge poi na mulno
    count_unread*: int  ## lo du'u lo pagbu poi no genvla cu vasru ke'a vasru xo kau valsi
    count_open*: int  ## lo du'u le rebla cu vasru xo kau pagbu noi ca'o kalri


  Whole* = object
    ## lo datni pe ro pagbu be le pixra
    ##   .i ro pagbu cu nitcu le datni ki'u lo nu le pagbu na vasru lo valsi pe lo drata pagbu
    last*: int
      ## le stuzi poi le romoi valsi cu krasi bu'u ke'a
      ##   .i li ni'u 1 va'o lo nu no valsi cu zasti
    words*: Table[int, string]
      ## lo lerfu pe ro valsi ja'i le stuzi poi le valsi cu krasi bu'u ke'a
    stops*: HashSet[int]  ## ro stuzi poi le gerna cu sisti bu'u ke'a gi'e srera
    ending*: string
      ## lo lerfu pe le romoi genvla
      ##   .i le notci be pa jufra poi na mulno cu sinxa ri
      ##   .i lo pagbu poi no genvla cu vasru ke'a cu ka'e bavla'i ri


const  # lo stodi pe le pixra be lo tricu
  COLUMN* = 144  ## lo ni lo rajypau pe pa karda cu ganra
  WIDTH_PLACE* = 136  ## lo ni lo tanxe .e lo karda cu ganra
  HEIGHT_BOX* = 40  ## lo ni lo tanxe cu rajycla
  HEIGHT_CARD = 58  ## lo ni lo karda cu rajycla
  ROW* = 64  ## lo ni re lampinpoi be lo tanxe cu darno
  MARGIN = 10  ## lo kutkoi poi sruri le pixra
  LETTERS_MOST = 15  ## lo du'u pa karda cu ciska su'e xo kau lerfu pe le valsi
  LABEL_MOST = 17
    ## lo du'u pa tanxe cu ciska su'e xo kau lerfu pe le javni poi traji lo ka jibni lo valsi
  CHAIN_MOST = 21
    ## lo du'u pa tanxe cu ciska su'e xo kau lerfu pe le javni poi traji lo ka bartu ne'i le porsi
  TAG_ERROR = "srera"  ## lo tcita be lo srera jgena to `nif.nim` toi
  TAG_EXPECTS = "nitcu"
    ## lo tcita be lo genvla poi le gerna ka'e tcidu ke'a ca lo nu sisti to `nif.nim` toi
  TAG_UNREAD = "rivbi"  ## lo tcita be lo pagbu poi no genvla cu vasru ke'a to `nif.nim` toi
  TAG_QUOTING = ["ZOI"]  ## lo klesi be lo genvla poi ke'a sitna le cimoi lerpoi pe vo'a
  CLASSES_GROUP: array[GroupNotice, string] = [
    GroupNotice.Manual: " err",
    GroupNotice.Auto: "",
    GroupNotice.Note: "",
    GroupNotice.Incomplete: " inc",
  ]
    ## lo cmene be lo klesi pe `CSS` be'o poi lidne ro se jdice
    ##   .i `Auto` cu zvati le pixra no roi ki'u lo nu no samtci cu cikre pa jufra
  LABEL_INCOMPLETE = "na mulno"
    ## lo cmene be lo srejge poi na mulno
    ##   .i `Architect` cuxna ke'a bu'u `#1124`
  HEIGHT_BRACKET = 30  ## lo ni lo linji poi selxra ne'a lo karda cu rajycla
  CLASSES_JOINED = [$Selmaho.Zei, $Selmaho.Bu]
    ## lo cmene be lo selma'o poi jorne re valsi pu lo nu le gerna cu tcidu ri
    ##   .i no ri cu mapti pa stuzi poi le gerna cu sisti bu'u ke'a
    ##   .i ti fukpi `TERMINALS_JOINED` pe `tree.nim` pe `ricysoho` noi no drata datnyvei cu ka'e
    ##       cpacu ke'a



#[ ni'o ni'o ni'o lo sinxa ]#

func escaped*(text: string): string =
  ## galfi lo selci'a tezu'e lo nu le selci'a cu selpu'i ne'i pa pagbu .a pa ckaji vu'o pe `SVG` .e
  ##     `HTML`
  text.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))


func clipped(text: string, count: int): string =
  ## ralte le krasi be le selci'a be'o poi vasru lo lerfu poi se kancu fi `count`
  ##   .i va'o lo nu le selci'a cu clamau le krasi kei le romoi lerfu pe le krasi cu du `…`
  if text.runeLen <= count: text else: text.runeSubStr(0, count - 1) & "…"


func mark(x, y: int; text, class: string): string =
  ## ciska pa pagbu po'u `text` ge'u zi'e poi se midju `x`
  "<text class=\"" & class & "\" x=\"" & $x & "\" y=\"" & $y & "\" text-anchor=\"middle\">" &
      text.escaped & "</text>"


func rectangle(x, y, width, height: int; class: string): string =
  ## ciska pa pagbu po'u `rect` ge'u zi'e poi ponse lo cukyko'a
  "<rect class=\"" & class & "\" x=\"" & $x & "\" y=\"" & $y & "\" width=\"" & $width &
      "\" height=\"" & $height & "\" rx=\"6\"/>"


func elbow(x_from, y_from, x_to, y_to: int): string =
  ## ciska pa jonli'i poi selkra lo dzikoi be pa tanxe gi'e selfa'o lo galkoi be lo selpu'i poi
  ##     cnita le tanxe
  ##   .i le linji cu ni'a klama lo kunti poi cnita le tanxe
  ##   .i ba bo le linji cu pinkla
  ##   .i ba bo le linji cu ni'a klama
  ##
  ## ni'o le kunti cu vasru no tanxe
  ##   .i no rajypau cu selvau re tanxe pe pa pinpoi
  ##   .i se ki'u bo le pinpau be le linji cu pencu no datyjonli'i
  ##
  ## ni'o le romoi sraji pagbu be le linji cu zvati lo midju be le selpu'i poi cnita le tanxe
  ##   .i le rajypau be le linji cu sepli ro datyta'e poi le linji cu klama lo mlana be ke'a ku'o
  ##       su'o pa rajypau
  ##   .i se ki'u bo le rajypau be le linji cu pencu no tanxe
  let turn = y_from + (ROW - HEIGHT_BOX) div 2
  if x_from == x_to:
    return "<line class=\"edge\" x1=\"" & $x_from & "\" y1=\"" & $y_from & "\" x2=\"" & $x_to &
        "\" y2=\"" & $y_to & "\"/>"
  "<polyline class=\"edge\" points=\"" & $x_from & "," & $y_from & " " & $x_from & "," &
      $turn & " " & $x_to & "," & $turn & " " & $x_to & "," & $y_to & "\"/>"



#[ ni'o ni'o ni'o lo jgena ]#

func spoken(tag: string): string =
  ## dunda lo cmene be le javni be'o poi `CLL 21.1` ciska ke'a
  ##   .i `-` basti ro `_` pe le tcita
  tag.replace('_', '-')


func said(letters: string): string =
  ## dunda le valsi ta'i le selci'a be la lojban.
  ##   .i `'` basti ro `h` pe `NIF`
  letters.replace('h', '\'')


func isCompound(module: ModuleNif, k: int): bool = module.nodes[k].kind == KindNif.Compound
  ## jdice lo du'u le jgena cu vasru lo drata jgena


func parts(module: ModuleNif): seq[int] =
  ## le stuna'u be ro jgena poi pagbu le selci'a be fi `NIF` ku'o ta'i le porsi
  ##   .i no minde cu go'i
  for k in module.roots:
    if module.isCompound(k) and not module.text(k).startsWith("."): result.add k


func isUnread(module: ModuleNif, k: int): bool = module.isNamed(k, TAG_UNREAD)
  ## jdice lo du'u le jgena cu pagbu poi no genvla cu vasru ke'a


func isTerminal(module: ModuleNif, k: int): bool =
  ## jdice lo du'u le jgena cu genvla
  ##   .i lo genvla cu cmima `KindNif.Compound`
  ##   .i le romoi panzi be lo genvla cu lerpoi
  if not module.isCompound(k) or module.isUnread(k) or module.isNamed(k, TAG_ERROR): return false
  for child in module.children(k): result = module.nodes[child].kind == KindNif.Literal


func words(module: ModuleNif, k: int): seq[tuple[start, finish: int, letters: string]] =
  ## tcidu ro valsi pe pa genvla .a pa pagbu poi no genvla cu vasru ke'a
  ##   .i lo stuzi cu lidne lo lerfu ne'i ro valsi
  let children = module.children(k)
  var at = 0
  while at < children.len and module.nodes[children[at]].kind != KindNif.Number: inc at
  while at + 2 < children.len:
    result.add (module.nodes[children[at]].number, module.nodes[children[at+1]].number,
        module.text(children[at+2]))
    at += 3


func reasons(module: ModuleNif, k: int): seq[string] =
  ## le velru'e be lo nu no genvla cu vasru le pagbu be'o .e le krinu be lo nu to'e curmi le valsi
  ##   .i va'o lo nu le valsi cu se curmi kei le velru'e po'o cu se dunda
  for child in module.children(k):
    if module.nodes[child].kind != KindNif.Identifier: return
    result.add module.text(child)


func spelling(module: ModuleNif, k: int): string =
  ## dunda lo lerfu pe pa genvla .a pa pagbu ta'i le selci'a
  ##   .i lo calyle'u cu jbini lo valsi
  let
    words = module.words(k)
    is_quoting = module.text(k) in TAG_QUOTING
    is_refused = module.isUnread(k) and module.reasons(k).len > 1
  var spelled: seq[string]
  for w in 0 ..< words.len:
    let is_quoted = is_quoting and w == 2 or is_refused
    spelled.add (if is_quoted: words[w].letters else: words[w].letters.said)
  spelled.join(" ")


func span(module: ModuleNif, k: int): string =
  ## dunda lo stuzi poi le jgena cu kuspe ke'a mu'u `0–2`
  let words = module.words(k)
  if words.len == 0: "" else: $words[0].start & "–" & $words[^1].finish


func labelRule(module: ModuleNif, k: int): tuple[inner, outer: string] =
  ## cusku lo cmene be le javni poi traji lo ka jibni lo valsi
  ##   .i va'o lo nu le jgena cu porsi lo javni kei lo cmene cu se lidne le javni poi traji lo ka
  ##       bartu ku'o .e lo du'u le porsi cu vasru xo kau javni
  ##   .i le jgena cu jarco lo namcu pe le javni poi krasi le porsi
  ##   .i lo cmene be le javni poi fanmo le porsi cu jarco lo namcu pe le javni
  let
    inner = module.text(k).spoken
    children = module.children(k)
  if children.len == 0 or module.nodes[children[0]].kind != KindNif.Number: return (inner, "")
  let top = module.nodes[children[0]].number
  if inner notin LUT_NUMBER_BY_RULE: return (inner, "… " & $top)
  let key = (top, LUT_NUMBER_BY_RULE[inner])
  if key notin LUT_CHAIN_BY_ENDS: return (inner, "… " & $top)
  let chain = LUT_CHAIN_BY_ENDS[key]
  (inner, "… " & chain[0].rule & " " & $chain[0].number & " (" & $chain.len & ")")


type LabelError = tuple[stop, opened: int, rule: string, wanted, expected: seq[string]]
  ## lo se vasru be pa srejge


func labelError(module: ModuleNif, k: int): LabelError =
  ## tcidu lo stuzi poi le gerna cu sisti bu'u ke'a ku'o .e lo stuzi poi le javni poi ca'o kalri cu
  ##     krasi bu'u ke'a ku'o .e le javni poi sisti bu'u le stuzi ku'o .e ro javni poi se denpa ku'o
  ##     .e ro genvla poi le gerna ka'e tcidu ke'a bu'u le stuzi
  ##   .i va'o lo nu le srejge cu ponse no stuzi kei le stuzi cu du li ni'u 1
  var numbers: seq[int]
  result.stop = -1
  for child in module.children(k):
    case module.nodes[child].kind
    of KindNif.Number: numbers.add module.nodes[child].number
    of KindNif.Identifier: result.rule = module.text(child).spoken
    of KindNif.Compound:
      if not module.isNamed(child, TAG_EXPECTS): continue
      for terminal in module.children(child):
        let name = module.text(terminal)
        if name.len > 0 and name[0] in {'a'..'z'}: result.wanted.add name.spoken
        else: result.expected.add name
    of KindNif.Literal: discard
  if numbers.len > 0: result.stop = numbers[0]
  result.opened = (if numbers.len > 1: numbers[1] else: result.stop)


func isDeep(label: LabelError): bool = label.wanted.len == 0 and label.expected.len == 0
  ## jdice lo du'u du'e gensu'a cu vasru le stuzi to `Depth` pe `RefusalText` toi
  ##   .i ca ku no valsi cu ka'e mulgau le selci'a
  ##   .i `NIF` na cusku le krinu
  ##   .i se ki'u bo ti cu tcidu lo nu le gerna cu denpa no da to `isDeep` pe `StopView` toi


func stopShown(label: LabelError, whole: Whole): int =
  ## le stuzi poi le tanxe cu cusku ke'a
  ##   .i pa gensu'a poi vasru no valsi cu ka'e cfari ba le romoi valsi
  ##   .i se ki'u bo le romoi valsi cu se sinxa va'o lo nu `isDeep` jetnu
  if label.isDeep: min(label.stop, whole.last) else: label.stop


func groupStop(stop: int, whole: Whole): GroupNotice =
  ## jdice lo du'u le srejge cu srera gi'a na mulno
  ##   .i va'o lo nu le stuzi cu zmadu le krasi be ro valsi kei le gerna pu tcidu ro valsi
  ##   .i se ki'u bo lo valsi poi ba se ciska cu ka'e mulgau le selci'a
  if stop > whole.last: GroupNotice.Incomplete else: GroupNotice.Manual


func faultStop(label: LabelError, whole: Whole): Fault =
  ## le srera poi pa srejge cu cusku ke'a secau lo valsi be lo bangu
  let stop = label.stopShown(whole)
  result = Fault(level: stop.groupStop(whole), rule: label.rule, wanted: label.wanted,
      reason: if label.isDeep: RefusalText.Depth else: RefusalText.Grammar,
      is_end: stop notin whole.words)
  for name in label.expected:
    if name notin CLASSES_JOINED: result.classes.add name


func titled(notice: Notice, language: Language): string =
  ## le valsi .e le sampu jufra poi cusku le srera ku'o .e le klani be lo selma'o poi mapti .e ro ri
  ##   .i ro vo pagbu cu ponse pa linji
  ##   .i le valsi cu pamoi ki'u lo nu le jufra cu sinxa ri gi'e cusku no lerfu pe ri
  var lines: seq[string]
  if notice.actual.isSome: lines.add notice.actual.get
  lines.add notice.summary
  if notice.expected_items.len > 0:
    lines.add language.classes(notice.expected_items.len)
    lines.add notice.expected_items.join(" ")
  lines.join("\n")


func linesError(
  label: LabelError, whole: Whole, language: Language
): tuple[lines: seq[string], title: string] =
  ## cusku le se jdice be le srejge be'o .e le valsi poi zvati le stuzi ku'o .e ro javni poi se
  ##     denpa
  ##   .i va'o lo nu no javni cu se denpa kei cusku le javni poi sisti
  ##   .i va'o lo nu ji'a no genvla cu se denpa kei cusku lo nu du'e gensu'a cu vasru
  ##   .i va'o lo nu no valsi cu zvati le stuzi kei le linji cu cusku le namcu be le stuzi
  ##   .i ku'i le notci cu sinxa le romoi valsi poi le gerna pu tcidu ke'a
  ##   .i le re linji cu mintu ta'i ro bangu ki'u lo nu ri vasru lo cmene po'o
  let
    stop = label.stopShown(whole)
    fault = label.faultStop(whole)
    place = (if fault.is_end: $stop else: whole.words[stop])
    notice = fault.toNotice(if fault.is_end: whole.ending else: place, language)
    head =
      if notice.group == GroupNotice.Incomplete: LABEL_INCOMPLETE & " · " & place
      else: "srera · " & place
    rule =
      if fault.wanted.len > 0: "nitcu " & fault.wanted.join(" ")
      elif fault.reason == RefusalText.Depth: LINE_DEEP
      else: "ne'i " & notice.rule
  (@[head.clipped(LABEL_MOST), rule], notice.titled(language))


func faultUnread(module: ModuleNif, k: int, whole: Whole): Fault =
  ## le krinu be lo nu no genvla cu vasru pa pagbu be'o .e le se jdice be le pagbu
  ##   .i le velru'e cu pamoi panzi le jgena
  ##   .i le krinu be lo nu to'e curmi le valsi cu ka'e remoi
  let (words, reasons) = (module.words(k), module.reasons(k))
  result = Fault(level: GroupNotice.Manual, reason: RefusalText.Stream)
  for stage in RefusalText:
    if reasons.len > 0 and stage.spelling == reasons[0]: result.reason = stage
  for refusal in Refusal:
    if reasons.len > 1 and refusal.spelling == reasons[1]: result.refusal = some(refusal)
  if words.len > 0:
    result.level = toGroupNotice(result.reason, result.refusal, words[^1].letters.said,
        words.len == 1, words[^1].start == whole.last)


func whole(module: ModuleNif, parts: openArray[int], tail = default(ModuleNif)): Whole =
  ## tcidu ro valsi .e ro srejge pe ro pagbu poi `parts` cu sinxa ke'a
  ##   .i ji'a tcidu ro pagbu be le rebla
  ##   .i le datni cu jarco lo du'u ma kau romoi valsi kei .e lo valsi pe ro stuzi
  result.last = -1
  var labels: seq[LabelError]
  func walk(module: ModuleNif, k: int, seen: var Whole, labels: var seq[LabelError]) =
    ## tcidu ro valsi .e ro srejge pe le jgena
    let is_terminal = module.isTerminal(k)
    if is_terminal or module.isUnread(k):
      for word in module.words(k):
        seen.words[word.start] = word.letters.said
        seen.last = max(seen.last, word.start)
        if is_terminal: seen.ending = word.letters.said
      if module.text(k) in CLASSES_JOINED: seen.ending = module.spelling(k)
      return
    if module.isNamed(k, TAG_ERROR): labels.add module.labelError(k)
    for child in module.children(k):
      if module.isCompound(child): module.walk(child, seen, labels)
  for k in parts: module.walk(k, result, labels)
  for k in tail.parts: tail.walk(k, result, labels)
  for label in labels:
    let stop = label.stopShown(result)
    if stop.groupStop(result) == GroupNotice.Manual: result.stops.incl stop



#[ ni'o ni'o ni'o lo nu punji ]#

func columnX*(k: int): int =
  ## dunda lo midju be le rajypau pe `k`
  MARGIN + COLUMN * k + COLUMN div 2


func card(
  kind: KindPlace, cards: var seq[Place], lines: seq[string], title: string, count: int,
  start: int, group: Option[GroupNotice],
): tuple[height, x, index: int, is_card: bool] =
  ## punji lo karda le bavla'i sraji pagbu gi'e dunda le karda ta'i lo selpu'i poi cnita le tanxe pe
  ##     le karda
  let column = cards.len
  cards.add Place(kind: kind, group: group, start: start, x: columnX(column), first: column,
      last: column, lines: lines, title: title, parent: -1, words: count)
  (0, columnX(column), column, true)


type Opening = tuple[opened, stop: int, rule: string, group: GroupNotice]
  ## pa javni poi ca'o kalri bu'u lo stuzi poi le gerna cu sisti bu'u ke'a
  ##   .i `opened` .e `stop` cu stuzi


func placed(
  module: ModuleNif, k: int, cards, boxes: var seq[Place], whole: Whole,
  openings: var seq[Opening], language: Language,
): tuple[height, x, index: int, is_card: bool] =
  ## punji lo karda pe le jgena ta'i le porsi
  ##   .i ba bo punji le tanxe pe le jgena lo gapru be le karda
  ##   .i lo midju be le tanxe cu midju lo selpu'i poi cnita le tanxe
  ##   .i dunda lo ni le jgena cu gapru le karda kei .e lo midju .e lo namcu vu'o pe le selpu'i pe
  ##       le jgena
  ##   .i va'o lo nu le jgena cu vasru no valsi kei le ni gapru cu du li ni'u 1
  ##
  ## ni'o lo tanxe cu ponse lo namcu pe `boxes`
  ##   .i lo karda cu ponse lo namcu pe `cards`
  ##   .i ro srejge cu jmina le javni poi ca'o kalri `openings`
  let is_unread = module.isUnread(k)
  if is_unread or module.isTerminal(k):
    let
      letters = module.spelling(k)
      stage = (if is_unread: module.reasons(k).join(" · ") else: module.text(k))
      words = module.words(k)
      start = (if words.len > 0: words[0].start else: -1)
    var
      title = (if letters.runeLen > LETTERS_MOST: letters else: "")
      group = (if start in whole.stops: some(GroupNotice.Manual) else: none(GroupNotice))
    if is_unread:
      let notice = module.faultUnread(k, whole).toNotice(letters, language)
      title = notice.titled(language)
      group = some(notice.group)
    return card(if is_unread: KindPlace.Unread else: KindPlace.Word, cards,
        @[letters.clipped(LETTERS_MOST), stage, module.span(k)], title, words.len, start, group)
  var
    under: seq[tuple[height, x, index: int, is_card: bool]]
    height = -1
    sum = 0
  for child in module.children(k):
    if not module.isCompound(child) or module.isNamed(child, TAG_EXPECTS): continue
    let kid = module.placed(child, cards, boxes, whole, openings, language)
    if kid.height < 0: continue
    under.add kid
    height = max(height, kid.height)
    sum += kid.x
  let is_error = module.isNamed(k, TAG_ERROR)
  if under.len == 0 and not is_error: return (-1, 0, -1, false)
  var
    group = none(GroupNotice)
    error: tuple[lines: seq[string], title: string]
  if is_error:
    let label = module.labelError(k)
    group = some(label.stopShown(whole).groupStop(whole))
    error = label.linesError(whole, language)
    if label.opened < label.stop: openings.add (label.opened, label.stop, label.rule, group.get)
    if under.len == 0: return card(KindPlace.Error, cards, error.lines, error.title, 0, -1, group)
  var box = Place(kind: (if is_error: KindPlace.Error else: KindPlace.Rule), group: group,
      x: sum div under.len, height: height + 1, first: int.high, last: -1, parent: -1)
  if is_error:
    box.lines = error.lines
    box.title = error.title
  else:
    let label = module.labelRule(k)
    box.lines = (if label.outer.len > 0: @[label.inner, label.outer] else: @[label.inner])
  let index = boxes.len
  for kid in under:
    if kid.is_card:
      cards[kid.index].parent = index
      box.first = min(box.first, kid.index)
      box.last = max(box.last, kid.index)
    else:
      boxes[kid.index].parent = index
      box.first = min(box.first, boxes[kid.index].first)
      box.last = max(box.last, boxes[kid.index].last)
  boxes.add box
  (box.height, box.x, index, false)


func laidOut(module: ModuleNif, k: int, whole: Whole, language: Language): PartDrawn =
  ## punji ro selpu'i pe pa pagbu
  ##   .i ro valsi cu selxra pa karda ne'i lo rajypau pe vo'a bu'u le dzikoi
  ##   .i ba bo ro jgena cu selxra pa tanxe noi gapru le selpu'i pe lo panzi be le jgena
  ##   .i le genja cu gapru ro datselpu'i
  ##   .i ro karda cu lidne ro tanxe ne'i le liste be lo selpu'i
  ##   .i lo panzi cu lidne lo rirni
  ##
  ## ni'o `whole` cu datni ro pagbu be le pixra
  ##   .i ro javni poi ca'o kalri cu selxra pa linji ne'a lo karda poi krasi bu'u le javni
  var
    cards, boxes: seq[Place]
    openings: seq[Opening]
  let root = module.placed(k, cards, boxes, whole, openings, language)
  if root.height < 0:
    return PartDrawn(width: 2 * MARGIN, height: 2 * MARGIN, language: language)
  let foot = MARGIN + root.height * ROW
  for k in 0 ..< cards.len: cards[k].y = foot
  for k in 0 ..< boxes.len:
    boxes[k].y = MARGIN + (root.height - boxes[k].height) * ROW
    if boxes[k].parent >= 0: boxes[k].parent += cards.len
  for k in 0 ..< cards.len:
    if cards[k].parent >= 0: cards[k].parent += cards.len
  var brackets: seq[Bracket]
  for opening in openings:
    var (first, last) = (-1, -1)
    for k in 0 ..< cards.len:
      if cards[k].start < opening.opened or cards[k].start >= opening.stop: continue
      if first < 0: first = k
      last = k
    if first >= 0: brackets.add (first, last, "ne'i " & opening.rule, opening.group)
  PartDrawn(places: cards & boxes, brackets: brackets, language: language,
      width: 2 * MARGIN + COLUMN * max(cards.len, 1),
      height: foot + HEIGHT_CARD + MARGIN + (if brackets.len > 0: HEIGHT_BRACKET else: 0))



#[ ni'o ni'o ni'o lo nu pixra ]#

func isWithin(view: Slice[int], first, last: int): bool = last >= view.a and first <= view.b
  ## jdice lo du'u pa selpu'i cu pencu le ganra pagbu `view` pe le pixra


func marks*(part: PartDrawn, view: Slice[int]): string =
  ## ciska ta'i `SVG` ro selpu'i be le pagbu be'o poi pencu le ganra pagbu `view` pe le pixra
  ##   .i lo jonli'i cu lidne lo tanxe
  ##   .i lo tanxe cu lidne lo karda
  ##   .i ro selpu'i cu ponse lo cmene be vo'a
  ##   .i pa selpu'i poi pencu pa korbi be `view` cu mulno
  ##   .i se ki'u bo le papri cu jarco le mintu va'o lo nu `view` cu vasru le se viska
  var marks: seq[string]
  for k in 0 ..< part.places.len:
    template child: untyped = part.places[k]  # lo drata cmene to `let` fukpi le mulno toi
    if child.parent < 0: continue
    template parent: untyped = part.places[child.parent]
    if view.isWithin(min(parent.x, child.x), max(parent.x, child.x)):
      marks.add elbow(parent.x, parent.y + HEIGHT_BOX, child.x, child.y)
  for k in 0 ..< part.places.len:
    template at: untyped = part.places[k]
    let left = at.x - WIDTH_PLACE div 2
    if not view.isWithin(left, left + WIDTH_PLACE): continue
    let
      is_card = at.height == 0
      shape =
        case at.kind
        of KindPlace.Rule, KindPlace.Error: (if is_card: "card" else: "box")
        of KindPlace.Word: "card"
        of KindPlace.Unread: "card off"
      error = (if at.group.isSome: CLASSES_GROUP[at.group.get] else: "")
    var group = "<g>"
    if at.title.len > 0:
      # le sampu jufra po'o cu pilno le bangu be le papri to `XIII.6` toi
      #   .i le valsi poi lidne ri cu lojbo ne'i le mintu selci'a
      #   .i le se jdima cu du no da ki'u lo nu no samtci poi bacru cu tcidu le nenri be le tricu
      #       to `treeInit` toi
      let
        is_worded = at.kind in {KindPlace.Error, KindPlace.Unread}
        mark_language = (if is_worded: " lang=\"" & $part.language & "\"" else: "")
      group.add "<title" & mark_language & ">" & at.title.escaped & "</title>"
    group.add rectangle(left, at.y, WIDTH_PLACE, (if is_card: HEIGHT_CARD else: HEIGHT_BOX),
        shape & error)
    if is_card:
      for i in 0 ..< at.lines.len:
        let class_line = (if i == 0: "t b" & error else: "t m")
        group.add mark(at.x, at.y + 19 + 16 * i, at.lines[i], class_line)
    else:
      group.add mark(at.x, at.y + 17, at.lines[0].clipped(LABEL_MOST), "t b" & error)
      if at.lines.len > 1:
        group.add mark(at.x, at.y + 32, at.lines[1].clipped(CHAIN_MOST), "t m s")
    group.add "</g>"
    marks.add group
  for bracket in part.brackets:
    let
      left = part.places[bracket.first].x - WIDTH_PLACE div 2
      right = part.places[bracket.last].x + WIDTH_PLACE div 2
      top = part.places[bracket.first].y + HEIGHT_CARD + 4
    if not view.isWithin(left, right): continue
    marks.add "<g class=\"span" & CLASSES_GROUP[bracket.group] & "\"><polyline points=\"" &
        $left & "," & $top & " " & $left & "," & $(top + 8) & " " & $right & "," & $(top + 8) &
        " " & $right & "," & $top & "\"/>" &
        mark((left + right) div 2, top + 22, bracket.label, "t m s") & "</g>"
  marks.join("")


func svg*(width, height: int; marks: string): string =
  ## ciska pa pixra be fo `SVG` be'o poi vasru `marks`
  ##   .i ro valsi pe ri cu lojbo
  ##   .i ku'i le sampu jufra be pa srera cu ponse `lang` to `marks` toi
  ##   .i le dacti poi vasru le pixra cu ponse le cmene ta'i le bangu be le papri to `XIII.6` toi
  "<svg width=\"" & $width & "\" height=\"" & $height & "\" viewBox=\"0 0 " & $width & " " &
      $height & "\" lang=\"jbo\">" & marks & "</svg>"


func svg*(part: PartDrawn): string =
  ## ciska pa pixra be le mulno pagbu bei fo `SVG`
  svg(part.width, part.height, part.marks(0..part.width))


func viewWanted*(left, width_view, width: int, held: Slice[int]): Option[Slice[int]] =
  ## le ganra pagbu poi le papri cu cpedu le selpu'i be ke'a to `#1489` toi
  ##   .i le pixra cu ganra `width`
  ##   .i le papri cu jarco le pagbu poi cfari bu'u `left` gi'e ganra `width_view`
  ##   .i `held` cu vasru le selpu'i poi le papri ca ponse ke'a
  ##   .i le se dunda cu vasru le se viska .e pa se viska ne'i ro mlana be ri
  ##   .i no da cu se cpedu ze'a lo nu `held` cu vasru le se viska .e le xadba be ri ne'i ro mlana
  ##   .i se ki'u bo le selpu'i cu klama pu lo nu le prenu cu viska le kunti
  let
    near = max(0, left - width_view div 2) .. min(width, left + width_view + width_view div 2)
    is_held = held.a <= near.a and held.b >= near.b
  if is_held: none(Slice[int])
  else: some(max(0, left - width_view) .. min(width, left + 2 * width_view))


func countsMarked(drawing: DrawingLive): string =
  ## cusku lo du'u le pixra cu vasru xo kau srera kei .e lo du'u xo kau valsi na se tcidu
  ##   .i va'o lo nu su'o srejge cu na mulno kei cusku lo du'u xo kau srejge cu na mulno
  $drawing.count_errors & " srera · " &
      (if drawing.count_incomplete > 0: $drawing.count_incomplete & " " & LABEL_INCOMPLETE & " · "
       else: "") &
      $drawing.count_unread & " valsi poi na se tcidu"


func drawn*(nif, tail: string, language: Language): DrawingLive =
  ## ciska lo pixra be ro pagbu be le ca selci'a be fi `NIF`
  ##   .i ba bo ciska lo pixra be ro pagbu be le rebla noi ca'o kalri
  ##   .i ro pagbu cu selxra pa `figure`
  ##   .i le linji cu cusku lo selvau be le pagbu
  var module, opened: ModuleNif
  try:
    module = nif.readModule
    opened = (VERSION & "\n" & tail).readModule
  except ValueError as error:
    result.status = "NIF na se tcidu · " & error.msg
    return
  func add(drawing: var DrawingLive, name: string, part: PartDrawn, is_open: bool) =
    ## jmina le pixra be pa pagbu be'o .e le te kancu be lo selvau be le pagbu
    for place in part.places:
      case place.kind
      of KindPlace.Word: drawing.count_words += place.words
      of KindPlace.Unread: drawing.count_unread += place.words
      of KindPlace.Error, KindPlace.Rule: discard
      if place.kind in {KindPlace.Error, KindPlace.Unread}:
        if place.group == some(GroupNotice.Manual): inc drawing.count_errors
        if place.group == some(GroupNotice.Incomplete): inc drawing.count_incomplete
    if is_open: inc drawing.count_open
    else: inc drawing.count_parts
    let label = "le " & $(drawing.count_parts + drawing.count_open) & "moi pagbu" &
        (if is_open: " · ca'o kalri" else: "") & ": " & name.spoken
    drawing.html.add "<figure class=\"part" & (if is_open: " open" else: "") &
        "\" role=\"img\" lang=\"jbo\" aria-label=\"" & label.escaped & "\">" & part.svg &
        "</figure>"
  let whole = module.whole(module.parts, opened)
  for k in module.parts:
    result.add(module.text(k), module.laidOut(k, whole, language), is_open = false)
  for k in opened.parts:
    result.add(opened.text(k), opened.laidOut(k, whole, language), is_open = true)
  result.status = $result.count_parts & " pagbu · " & $result.count_words & " valsi · " &
      result.countsMarked &
      (if result.count_open > 0: " · " & $result.count_open & " pagbu poi ca'o kalri" else: "")


func figure*(nif: string, language: Language): tuple[name: string, part: PartDrawn] =
  ## punji le tricu be pa ju'agri poi `nif` cu linji ke'a ne'i le selci'a be fi `NIF`
  ##   .i `language` cu bangu le sampu jufra be ro srera
  ##   .i ro linji cu vasru pa jgena po'o
  ##   .i le tricu cu se pixra ta'i ro valsi pe le ju'agri po'o
  ##   .i ki'u bo le papri cu tcidu ro ju'agri ta'i lo nu sepli to `#1277D4` toi
  ##   .i se ki'u bo pa srejge poi fanmo pa ju'agri cu na mulno
  ##   .i `name` cu cmene le javni be le genja
  let
    module = (VERSION & "\n" & nif).readModule
    parts = module.parts
  doAssert parts.len == 1, "Line of NIF should hold tree of one paragraph; got `" & $parts.len &
    "` nodes."
  (module.text(parts[0]).spoken, module.laidOut(parts[0], module.whole(parts), language))
