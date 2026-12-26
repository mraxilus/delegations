## ralte lo slaka pe lo nu tavla ta'i lo pezli be le tricu be'o pe lo selci'a to `#1577` toi
##   .i la tsicrepu cu tirna lo nu tavla gi'e ciska lo slaka .e lo denpa
##   .i ro pezli cu ponse lo lerfu .e lo stuzi pe lo selci'a ge'u .e lo temci pe lo snavei
##
##   |----------------|-----------------------------------------------------------|
##   | lo cmene       | lo smuni                                                  |
##   |----------------|-----------------------------------------------------------|
##   | `LeafSpeech`   | pa slaka .a pa claxu slaka .a pa denpa                    |
##   | `TimeSpeech`   | lo temci pe lo snavei noi frica lo stuzi pe lo selci'a    |
##   | `ChanceSpeech` | lo cumki be lo nu basna .a lo krinu                       |
##   | `addLeaves`    | jmina lo pezli lo selci'a gi'e dunda lo stuzi pe ro pezli |
##   | `toLeaves`     | tcidu lo pezli poi la tsicrepu cu ciska ke'a fi `NIF`     |
##   |----------------|-----------------------------------------------------------|
##
## ni'o lo tarmi be lo pezli be'o ne'i `NIF` cu du lo tarmi poi la tsicrepu cu ciska ke'a
##
##   |-----------------------------------------|----------------------------------|
##   | `NIF`                                   | lo pezli                         |
##   |-----------------------------------------|----------------------------------|
##   | `(slaka 3 6 "KLA" 200 460 (basna 88))`  | pa slaka .e lo cumki be lo basna |
##   | `(claxu 7 11 "¿e?" 460 620 (savru 60))` | pa claxu slaka .e lo krinu       |
##   | `(denpa 11 12 "." 620 620)`             | pa denpa                         |
##   |-----------------------------------------|----------------------------------|
##
## ni'o ro tcita cu gismu ki'u lo nu `CLL` dunda no cmene lo pezli to lo seljdi pe `#859` toi
##   .i le pamoi re namcu cu sinxa lo stuzi pe lo selci'a
##   .i le romoi re namcu cu sinxa lo temci pe lo snavei ta'i lo milti snidu
##   .i `basna` .e lo tcita be lo krinu cu lidne pa namcu poi pagbu li 100
##   .i le genturfa'i cu ralte ro tcita be lo krinu
##   .i la tsicrepu cu jdice le tcita
##
## ni'o le genturfa'i cu punji ro pezli le fanmo be le selci'a
##   .i se ki'u bo lo se ciska valsi cu ka'e zvati lo jbini be lo se tavla valsi
##   .i slaka bu cu fendi re slaka to `CLL 3.3` toi
##   .i ku'i slaka bu na lidne zoi gy. ' .gy. ki'u lo nu zoi gy. ' .gy. ji'a cu fendi to `CLL 3.9`
##       toi
##   .i lo denpa poi se lidne lo korbi be lo valsi cu selvi'u ki'u lo nu denpa bu cu ponse no
##       temci to `CLL 3.3` toi
##
## ni'o se to'e cuxna fa lo nu ro denpa cu du pa jgena poi zvati lo jbini be re valsi
##   .i ki'u bo ro denpa cu da'i galfi lo tarmi be le tricu
##   .i se ki'u bo le tricu pe lo nu tavla cu da'i frica le tricu pe le selci'a

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils]

import ./[nif_read, stream]
from ./nif_read {.all.} import toSumti


type  # lo klesi pe lo slaka pe lo nu tavla
  KindSpeech* {.pure.} = enum
    ## lo klesi be lo pezli
    ##   .i ro cmima cu ciska lo tcita pe vo'a ne'i `NIF`
    Syllable = "slaka"  ## lo slaka poi ro sance pe ke'a cu klina
    Missing = "claxu"  ## lo slaka poi su'o sance pe ke'a na klina
    Pause = "denpa"

  TimeSpeech* = distinct int
    ## lo temci poi cfari ca lo krasi be lo snavei
    ##   .i lo milti snidu cu merli le temci
    ##   .i no samtci cu ka'e pilno le temci lo stuzi pe lo selci'a

  ChanceSpeech* = range[0 .. 100]  ## lo cumki noi namcu gi'e pagbu li 100

  ReasonSpeech* = tuple[name: string, percent: ChanceSpeech]
    ## lo krinu be lo nu lo sance na klina
    ##   .i lo tcita cu lidne lo cumki

  LeafSpeech* = object
    ## pa pezli pe lo nu tavla
    kind*: KindSpeech
    start*, finish*: int
      ## lo stuzi poi le pezli cu krasi bu'u ke'a ku'o .e lo stuzi poi se lidne le pezli
      ##   .i `addLeaves` cu dunda le re stuzi
    letters*: string
      ## lo lerfu pe le pezli
      ##   .i lo barda lerfu cu sinxa lo nu basna
      ##   .i `¿` .e `?` sinxa lo sance poi na klina
      ##   .i le lerfu na kunti
    time_start*, time_finish*: TimeSpeech
    stress*: Option[ChanceSpeech]
      ## lo cumki be lo nu basna
      ##   .i no da va'o lo nu lo snavei cu jarco no da
    reasons*: seq[ReasonSpeech]  ## ro krinu be lo nu le slaka cu claxu


const  # lo tcita pe lo pezli
  TAG_STRESSED {.used.} = "basna"  # selpli ne'i `nif.nim`
    ## lo tcita be lo cumki be lo nu basna
    ##   .i zo basna gismu gi'e selsmu zoi gy. x1 emphasizes x2 .gy.



#[ ni'o ni'o ni'o lo temci ]#

func `==`*(a, b: TimeSpeech): bool {.borrow.}
  ## karbi lo temci ki'u lo nu lo cipra cu karbi lo pezli

func `$`*(time: TimeSpeech): string {.borrow.}
  ## ciska lo temci ki'u lo nu `NIF` vasru ri



#[ ni'o ni'o ni'o lo stuzi ]#

func addLeaves*(text: var string, leaves: openArray[LeafSpeech]): seq[LeafSpeech] =
  ## jmina lo lerfu pe ro pezli le selci'a gi'e dunda ro pezli poi cpacu lo stuzi pe vo'a
  ##   .i slaka bu cu fendi re slaka poi lamji
  ##   .i no da poi pezli lo denpa cu se dunda va'o lo nu le selci'a cu fanmo lo korbi be lo valsi
  ##   .i ku'i le pamoi denpa pe le kunti selci'a cu se dunda
  for leaf in leaves:
    doAssert leaf.letters.len > 0, "lo pezli cu bilga lo ka vasru su'o lerfu"
    doAssert leaf.reasons.allIt(it.name.len > 0 and it.name != TAG_STRESSED),
      "lo krinu pe lo pezli cu bilga lo ka se cmene gi'e na se cmene `" & TAG_STRESSED &
        "` .i ku'i `" & $leaf.reasons & "`"
    let is_edge = text.len == 0 or text.isBoundary(text.high)
    if leaf.kind == KindSpeech.Pause and is_edge and text.len > 0: continue
    if leaf.kind != KindSpeech.Pause and not is_edge and not leaf.letters.startsWith('\''):
      text.add ','
    var placed = leaf
    placed.start = text.len
    text.add leaf.letters
    placed.finish = text.len
    result.add placed



func countBefore(
    leaves: openArray[LeafSpeech], at: int
): int {.used.} =  # selpli ne'i `prose.nim` .e `live.nim`
  ## kancu ro pezli poi krasi pu le stuzi po'u `at`
  ##   .i lo pezli cu se porsi lo stuzi pe vo'a
  leaves.lowerBound(at, proc (leaf: LeafSpeech, at: int): int = cmp(leaf.start, at))



#[ ni'o ni'o ni'o lo selci'a be fi `NIF` ]#

func isLeaf(node: NodeNif): bool =  # selpli ne'i `merge.nim` .e lo cipra
  ## jdice lo du'u xu kau le jgena cu pezli pe lo nu tavla ja'i lo tcita be le jgena
  if node.kind != KindNif.Compound: return false
  for kind in KindSpeech:
    if node.text == $kind: return true
  false


func toLeaf(node: NodeNif): LeafSpeech =  # selpli ne'i `merge.nim` .e lo cipra
  ## tcidu pa pezli fi lo jgena pe `NIF`
  ##   .i zoi gy. ' .gy. basti ro `h` pe lo lerfu
  ##   .i va'o lo nu le jgena cu vasru lo drata tarmi kei renro `ValueError`
  template refuse() =
    raise newException(
      ValueError, "le jgena poi se tcita " & node.text.toSumti & " cu nitcu lo re stuzi .e lo " &
        "lerpoi .e lo re temci .e lo cumki poi se tcita gi'e pagbu li 100"
    )

  const kinds = [
    KindNif.Number, KindNif.Number, KindNif.Literal, KindNif.Number, KindNif.Number,
  ]  # lo klesi be lo pamoi jgena
  if not node.isLeaf or node.children.len < kinds.len: refuse()
  for k in 0 ..< kinds.len:
    if node.children[k].kind != kinds[k]: refuse()
  if node.children[2].text.len == 0: refuse()
  result = LeafSpeech(
    kind: parseEnum[KindSpeech](node.text),
    start: node.children[0].number,
    finish: node.children[1].number,
    letters: node.children[2].text.replace('h', '\''),
    time_start: TimeSpeech(node.children[3].number),
    time_finish: TimeSpeech(node.children[4].number),
  )
  for k in kinds.len ..< node.children.len:
    template child: untyped = node.children[k]
      ## datcme le jgena
      ##   .i `let` zbasu lo fukpi be le jgena va'o lo nu fanva fi `JavaScript`
    let is_chance = child.kind == KindNif.Compound and child.children.len == 1 and
      child.children[0].kind == KindNif.Number and
      child.children[0].number in ChanceSpeech.low .. ChanceSpeech.high
    if not is_chance or (child.text == TAG_STRESSED and result.stress.isSome): refuse()
    let percent = ChanceSpeech(child.children[0].number)
    if child.text == TAG_STRESSED: result.stress = some(percent)
    else: result.reasons.add (child.text, percent)


func toLeaves*(nif: string): seq[LeafSpeech] =
  ## tcidu ro pezli fi lo selci'a be fi `NIF` be'o poi la tsicrepu cu ciska ke'a
  ##   .i lo minde cu na pezli
  ##   .i va'o lo nu le selci'a cu vasru lo drata jgena kei renro `ValueError`
  let module = nif.readModule
  for k in 0 ..< module.len:
    if not module[k].text.startsWith('.'): result.add module[k].toLeaf
