## zbasu le notci be pa srera poi le genturfa'i cu jarco ke'a to `#1532` toi
##   .i le notci cu du pa `Notice` pe `crier`
##   .i ro papri poi jarco lo srera cu cpacu le notci fi le vi datnyvei
##   .i se ki'u bo pa srera cu ponse lo mintu valsi bu'u ro papri
##
##   |------------------|--------------------------------------------------------------------------|
##   | lo cmene         | lo smuni                                                                 |
##   |------------------|--------------------------------------------------------------------------|
##   | `Fault`          | pa srera secau lo valsi be lo bangu                                      |
##   | `toGroupNotice`  | le se jdice be pa valsi poi no genvla cu vasru ke'a                      |
##   | `toNotice`       | le notci be pa srera bau pa bangu                                        |
##   |------------------|--------------------------------------------------------------------------|
##
## ni'o `crier` cu ralte le tarmi be ro notci be lo srera to `STYLE.md §3` toi
##   .i se ki'u bo le vi datnyvei cu nitcu `crier`
##   .i pa `feature` pe `ricysoho.nimble` cu cpedu `crier`
##   .i `ricysoho.nim` na benji le vi datnyvei
##   .i se ki'u bo pa selgu'a poi nitcu le genturfa'i po'o cu cpacu no bakfu
##
## ni'o le notci cu vasru `group` .e `rule` .e `summary` .e `actual` .e `expected` .e
##     `expected_items` po'o
##   .i no papri cu cusku le linji .a le stuzi be pa srera
##   .i ki'u bo le valsi cu ponse pa sinxa ne'i le tricu
##   .i jdima fa lo nu `render` pe `crier` cu cusku no stuzi

{.experimental: "strictFuncs".}

import std/[options, strutils]

import crier

import ./[dictionary, nif, prose, selmaho, tanru, terms]


type Fault* = object  ## pa stuzi poi le gerna cu sisti bu'u ke'a gi'a na tcidu pa valsi bu'u ke'a
  level*: GroupNotice
    ## le se jdice be le stuzi
    ##   .i `Manual` cu srera
    ##   .i `Incomplete` cu denpa lo bavla'i valsi
    ##   .i `Note` na srera
    ##   .i `Auto` no roi zvati ki'u lo nu no samtci cu cikre pa jufra
  reason*: RefusalText
  refusal*: Option[Refusal]
    ## le krinu be lo nu to'e curmi le valsi to `RefusalText.Stream` po'o toi
  rule*: string  ## le javni poi le gerna cu sisti ne'i ke'a to `CLL 21.1` toi
  words*: seq[int]
    ## le stuna'u be ro valsi poi le srera cu sinxa ke'a
    ##   .i le stuna'u cu kancu le liste poi le papri cu ralte ke'a
    ##   .i so'a srera cu sinxa pa valsi po'o
    ##   .i lo valsi be zo zei .a zo bu cu se sinxa pa mulno
    ##   .i le liste cu kunti va'o lo nu no valsi cu lidne le stuzi
  is_end*: bool
    ## xu le gerna cu sisti ba le valsi
    ##   .i ca ku no valsi pe le jufra cu zvati le stuzi poi le gerna cu sisti bu'u ke'a
  wanted*: seq[string]  ## lo cmene be ro javni poi se denpa
  classes*: seq[string]
    ## lo cmene be ro selma'o poi se curmi bu'u le stuzi
    ##   .i zo zei .e zo bu no roi se curmi bu'u le stuzi


func toGroupNotice*(
  stage: RefusalText, refusal: Option[Refusal], word: string, is_alone, is_last: bool
): GroupNotice =
  ## le se jdice be pa pagbu poi no genvla cu vasru ke'a
  ##   .i zo su .e lo nu vimcu .e zo fa'o cu na srera
  ##   .i pa valsi poi denpa lo bavla'i valsi gi'e fanmo le ju'agri cu na mulno
  ##   .i zo lo'u poi no zo le'u fanmo ke'a cu na mulno bu'u ro stuzi
  ##   .i le pagbu be ri cu vasru no drata valsi
  if stage in {RefusalText.Su, RefusalText.Erasure, RefusalText.Faho}: return GroupNotice.Note
  if refusal == some(Refusal.Faho): return GroupNotice.Note
  let selmaho = word.selmaho
  if stage == RefusalText.Quotation and is_alone and selmaho == some(Selmaho.Lohu):
    return GroupNotice.Incomplete
  if is_last and selmaho.isSome:
    if stage == RefusalText.Quotation and selmaho.get == Selmaho.Zo: return GroupNotice.Incomplete
    if stage == RefusalText.Construct and selmaho.get in {Selmaho.Zei, Selmaho.Bahe, Selmaho.Sa}:
      return GroupNotice.Incomplete
  GroupNotice.Manual


func toNotice*(fault: Fault, word: string, language: Language): Notice =
  ## le notci be pa srera bau pa bangu
  ##   .i `word` cu selci'a be ro valsi poi `fault.words` cu sinxa ke'a
  ##   .i `summary` cu vasru no lerfu pe `word`
  ##   .i se ki'u bo pa papri ka'e cusku le bangu be le valsi to `XIII.6` toi
  let is_stop = fault.reason in {RefusalText.Grammar, RefusalText.Depth}
  result = Notice(group: fault.level, expected_items: fault.classes)
  result.rule =
    if is_stop: fault.rule
    elif fault.refusal.isSome: fault.reason.spelling & "." & fault.refusal.get.spelling
    else: fault.reason.spelling
  result.summary =
    if fault.reason != RefusalText.Grammar or word.len == 0:
      language.refused(fault.reason, fault.refusal)
    elif fault.is_end: language.ended(fault.wanted)
    else: language.stopped(fault.wanted)
  if word.len > 0: result.actual = some(word)
  if fault.wanted.len > 0: result.expected = some(fault.wanted.join(", "))
