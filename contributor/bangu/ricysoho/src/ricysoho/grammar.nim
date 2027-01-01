## tcidu lo genvla pe lo jboselci'a ja'i le ci'erge'a pe `CLL 21.1` gi'e zbasu lo tricu pe lo javni
##     poi selcme
##
##   |----------------------|--------------------------------------------------------------|
##   | lo cmene             | lo smuni                                                     |
##   |----------------------|--------------------------------------------------------------|
##   | `EBNF`               | le 88 ci'ejva pe `CLL 21.1` ta'i le selci'a pe le cukta      |
##   | `Terminal`           | lo selma'o .a `BRIVLA` .a `CMENE` vu'o noi genlei lo valsi   |
##   | `Node`               | lo javni poi selcme gi'e vasru lo panzi ku'o .a pa genvla    |
##   | `Stop`               | lo stistu .e lo genvla poi le gerna ka'e tcidu ke'a vi       |
##   | `ReadingGrammar`     | lo tricu pe le selci'a .a lo stistu .ebo lo stijva           |
##   | `readGrammar`        | tcidu lo genvla ja'i le gerna pe `CLL 21.1`                  |
##   | `readGrammarMarked`  | tcidu lo genvla gi'e zbasu lo tricu poi sinxa lo stistu      |
##   | `readGrammarParts`   | tcidu ro pagbu be lo genvla ta'i lo nu sepli                 |
##   | `ChartsKept`         | lo mulcmi pe le romoi pagbu poi se tcidu to `live.nim` toi   |
##   |                      | .i ji'a lo tricu pe ro jufra poi nenri pa kravla             |
##   | `LUT_CHAIN_BY_ENDS`  | lo javni poi jbini re javni                                  |
##   |                      | .i ro jgena cu vasru le bavla'i po'o                         |
##   | `LUT_NUMBER_BY_RULE` | lo namcu pe ro javni pe `CLL 21.1` ja'i lo cmene be le javni |
##   |----------------------|--------------------------------------------------------------|
##
## ni'o le gerna cu datni
##   .i `EBNF` vasru le ci'ejva pe `CLL 21.1` zi'e noi mintu le selci'a pe le cukta
##   .i `Logical Language Group` dunda le selci'a ro da
##   .i lo linji poi selkra lo kutle'u cu pagbu le javni poi lidne le linji
##
## ni'o ca lo nu fanva kei ro javni cu selga'i fi lo basyjva
##   .i se ki'u bo no javni cu selci'a re roi to `Article II.9` toi
##   .i lo cipra pe lo nu fanva cu cipra lo du'u le gerna cu vasru lo 88 javni kei .e lo du'u ro
##       cmene be lo javni cu selski kei .e lo du'u ro nu galfi .e ro nu gunma cu fasnu pa roi
##   .i le nu galfi cu selci'a ne'i `REWRITES`
##   .i le nu gunma cu selci'a ne'i `GROUPINGS`
##
## ni'o le snici'e cu mapti `CLL 21.1`
##   .i `|` sinxa lo nu cuxna
##   .i `[]` sinxa lo na'e bilga pagbu
##   .i `&` sinxa lo selsmu be zo ja
##   .i `...` sinxa lo nu rapli
##   .i `()` sinxa lo girzu
##   .i `#` sinxa `[free ...]` noi sinxa lo zifyga'i
##   .i `/X/` sinxa lo nu lo selci'a cu ka'e claxu lo famvla po'u `X`
##
## ni'o `...` zmadu `&` lo ka jorne
##   .i `&` zmadu `|` lo ka jorne
##   .i lo porsi cu zmadu `&` lo ka jorne
##   .i mupli fa lo nu `ZEhA [PU [NAI]]` zvati lo jbini be re `&` ne'i le javni pe li 1030
##
## ni'o `CLL 21.1` na cusku lo du'u xu kau lo porsi cu zmadu `&` lo ka jorne
##   .i le romoi jicmu gerna pe `YACC` zi'e noi `CLL 21.1` sitna lo namcu pe ke'a pilno lo drata nu
##       gunma ne'i le javni pe li 972 po'o
##   .i ne'i le javni ku `&` poi jorne lo temtcita .e lo cmavo be `CAhA` cu zvati ne'i `[NAhE]` .e
##       `[KI]`
##   .i se ki'u bo `GROUPINGS` ciska lo cukla grile'u pe le nu gunma
##   .i jdima fa lo nu `EBNF` stali lo ka mintu le selci'a pe le cukta
##   .i le nu gunma cu selci'a fi pa linji poi lamji `EBNF`
##
## ni'o le javni pe li 1100 .e li 1101 cu cusku lo du'u lo gensu'a cu galfi lo valsi pu lo
##     nu le gerna cu tcidu
##   .i ro le gensu'a cu selsni pa valsi
##   .i `ZO any-word` selsni `ZO`
##   .i `LOhU any-word ... LEhU` selsni `LOhU`
##   .i `ZOI any-word anything any-word` selsni `ZOI`
##   .i `any-word (ZEI any-word) ...` selsni `ZEI`
##   .i `any-word BU` selsni `BU`
##   .i `prose.nim` jmina le valsi pe ro gensu'a fi pa pagbu pu lo nu le gerna cu tcidu le valsi to
##       `#814` toi
##
## ni'o le genturfa'i cu pilno le tadji pe `Earley`
##   .i ki'u bo le gerna cu vasru lo javni poi selkra vo'a
##   .i mupli fa `rp-expression` noi selkra vo'a sepi'o `rp-operand`
##   .i le gerna cu vasru lo selcu'a poi ka'e kunti ku'o gi'e ka'e dunda re tricu pa selci'a
##   .i lo tadji po'u `recursive descent` na ka'e tcidu le gerna
##   .i le genturfa'i cu tcidu lo selci'a va'o lo nu su'o cumtricu cu vasru le selci'a
##
## ni'o le tricu cu du le cumtricu poi vasru lo mecraijva poi mulno pu ro genvla
##   .i le pamoi gerna valsi cu krasi lo nu cuxna
##   .i se ki'u bo lo gensu'a poi romoi cfari cu vasru ro valsi poi ka'e pagbu le gensu'a
##   .i va'o lo nu le selci'a cu claxu zo ke'e kei le gensu'a cu mulno bu'u lo fanmo be le selbri to
##       `CLL 5.5` toi
##   .i lo me `relative-clauses` me'u poi se lidne zo be ckini lo romoi sumti poi zo be .a zo bei
##       jorne ke'a to `CLL 5.7` toi
##   .i va'o lo nu su'o re cumtricu cu dunli kei lo pamoi se cuxna pe lo javni cu jinga
##
## ni'o `CLL 21.1` curmi lo nu lo selci'a cu claxu lo famvla va'o po'o lo nu le gerna na dunda re
##     tricu le selci'a
##   .i `CLL 21.1` na cusku lo du'u ma kau poi tricu cu selcu'a
##   .i se ki'u bo lo nu cuxna cu mapti lo mupli pe `CLL`
##   .i lo genturfa'i poi tcidu ro valsi pu lo bavla'i valsi gi'e zmanei lo nu tcidu lo genvla kei
##       lo nu lo javni cu mulno cu cuxna le tricu poi le vi genturfa'i cu cuxna ke'a
##   .i mupli fa `YACC`
##
## ni'o jdima fa lo nu lo temci pe lo nu tcidu ta'i `Earley` cu ka'e zensmi lo tenfa be lo te kancu
##     be lo gerna valsi be'o bei li 3
##   .i lo nu cuxna lo tricu cu karbi lo te kancu be lo javni sinxa poi mulno ne'i ro se kuspe poi
##       le tricu cu vasru ke'a
##   .i se ki'u bo `readGrammar` tcidu ro pagbu be le selci'a
##   .i le selci'a cu selka'a bu'u zo ni'o .e zo .i
##   .i lo temci cu zensmi lo ni le selci'a cu clani to `#849` toi
##   .i ku'i va'o lo nu zo lu .a zo to cu ca'o kalri kei le pagbu poi vasru le kravla cu selfa'o le
##       fanmo be le selci'a
##
## ni'o ro nenri selci'a cu se tcidu ta'i lo nu sepli ji'a
##   .i lo nenri selci'a cu zvati lo jbini be pa kravla be'o .e lo famvla pe ri
##   .i le kravla cu du zo lu .a zo to .a zo tu'e
##   .i le gerna cu tcidu le sruri secau le nenri selci'a to `toOuter` toi
##   .i ba bo le tricu pe le nenri selci'a cu se punji to `addGrafted` toi
##   .i se ki'u bo le temci cu zensmi lo ni le selci'a cu clani va'o ji'a lo nu pa nu sitna cu clani
##   .i va'o lo nu le gerna cu to'e curmi pa jufra pe le nenri selci'a kei le srejge cu vasru le
##       jufra po'o to `buildText` toi
##
## ni'o `settle` cu facki lo du'u ma kau fanmo lo nenri selci'a poi no famvla cu fanmo ke'a
##   .i le nenri selci'a cu fanmo pu pa genvla va'o po'o lo nu le gerna cu to'e curmi lo nu le
##       genvla cu nenri le selci'a
##   .i mupli fa lo'u lu do klama cu xamgu le'u noi le nenri selci'a cu fanmo pu zo cu ne'i ke'a
##   .i le gerna cu jdice le stuzi sepi'o lo selci'a poi no famvla cu se jmina ke'a to `solve` toi
##   .i ki'u bo ro javni pe `CLL 21.1` cu curmi lo nu lo famvla cu selcau
##   .i va'o lo nu le selci'a cu tordu kei pa mulcmi cu facki ro fanmo to `solveEntire` toi
##   .i lo famvla cu fanmo le romoi kravla poi mapti ke'a
##   .i ku'i va'o lo nu le gerna cu to'e curmi le mulno jufra kei le famvla cu ka'e fanmo lo sruri
##
## ni'o lo ni lo selci'a cu clani cu se jimte no da
##   .i se ki'u bo le genturfa'i cu pilno `seq` .e `Table` ca lo nu le samtci cu gunka to
##       `STYLE.md §4` toi
##   .i `stream` pilno `seq` .e `Table`
##
## ni'o ku'i lo ka lo gensu'a cu selvau lo gensu'a cu se jimte `DEPTH_MOST` .e `LEVELS_MOST`
##     .e `NESTS_MOST`
##   .i ki'u bo `choose` cu pilno vo'a ro jvasni poi selvau
##   .i lo skami cu sisti lo nu gunka va'o lo nu le nu pilno cu dukse
##   .i no samtci cu ka'e kavbu la'e di'u to `#1670` toi
##   .i se ki'u bo le genturfa'i cu to'e curmi le selci'a pu lo nu dukse
##   .i lo liste be lo pagbu poi rapli cu no roi dukse ki'u lo nu no pagbu cu selvau lo drata pagbu
##
## ni'o lo nu to'e curmi cu cusku lo stuzi poi ro cumtricu cu sisti bu'u ke'a ku'o .e lo javni poi
##     selcme gi'e sisti bu'u le stuzi gi'e traji lo ka ce'u selvau
##
## ni'o lo porsi be lo javni cu porsi lo javni poi selcme ne'i lo tricu
##   .i ro le javni cu vasru le bavla'i javni po'o
##   .i mupli fa lo nu `sumti` vasru `sumti-1` po'o va'o lo nu lo selci'a cu na vasru
##       `relative-clauses`
##   .i ki'u lo nu so'i javni pe `CLL 21.1` jorne ta'i lo porsi kei so'a jgena pe ro tricu cu pagbu
##       lo porsi be lo javni
##
## ni'o ca lo nu fanva kei le genturfa'i cu facki ro porsi be lo javni be'o poi `CLL 21.1` curmi
##     ke'a
##   .i lo cipra cu cipra lo du'u ro boi remei be lo fanmo cu dunda pa porsi po'o
##   .i se ki'u bo `nif.nim` ciska ro porsi sepi'o le re fanmo be le porsi po'o
##   .i lo nu raptcidu cu dunda le multricu
##
## ni'o va'o lo nu le gerna cu to'e curmi lo selci'a kei `readGrammarMarked` dunda lo tricu poi
##     sinxa ro srera
##   .i se ki'u bo lo drata samtci cu ka'e cikre le selci'a ja'i le tricu
##   .i le vi genturfa'i cu jdice no nu cikre to lo seljdi po'u `D1 a` bu'u `#859` toi
##   .i lo srejge cu ponse lo cmene .e lo namcu vu'o pe le javni poi sisti gi'e traji lo ka ce'u
##       selvau ku'o gi'e ponse pa `Stop`
##   .i `Stop` vasru lo stuzi poi ro cumtricu cu sisti bu'u ke'a ku'o .e lo genvla poi su'o cumtricu
##       cu tcidu ke'a bu'u le stuzi
##
## ni'o va'o lo nu le nu tcidu ro pagbu cu katna lo selci'a fi lo pagbu kei ro pagbu cu se tcidu
##     ta'i lo nu sepli
##   .i le srejge pe le selci'a cu vasru lo tricu pe ro pagbu poi se tcidu ge'u .e lo srejge pe ro
##       pagbu poi na se tcidu
##   .i se ki'u bo lo nu tcidu cu rapcfa bu'u ro valsi po'u zo ni'o ge'u .e ro valsi po'u zo .i zi'e
##       poi jorne no da
##   .i `Architect` jdice la'e di'u bu'u `#859`
##
## ni'o lo srejge pe pa pagbu cu vasru lo rairbraricpau poi mapti `CLL 21.1` ku'o .e lo genvla poi
##     zvati lo jbini be le ricpau
##   .i le gacri cu vasru lo mecraigenvla poi na pagbu su'o ricpau
##   .i ba bo le gacri cu vasru lo mleca traji pagbu to `addIslands` toi
##   .i va'o lo nu ro selcmi cu kanpe ro javni poi selcme kei le selcmi cu facki ro ricpau
##   .i lo du'u le selci'a pu na'e mapti lo javni bu'u ma kau na vajni
##
## ni'o `ChartsKept` cu ralte lo mulcmi pe le romoi pagbu poi se tcidu
##   .i ro spisa be lo mivyselci'a cu tisna po'o le selcmi poi lidne le pamoi genvla poi cenba ku'o
##       .e lo selcmi poi se lidne le genvla
##   .i ji'a ri ralte lo tricu pe ro jufra poi nenri pa kravla to `readKept` toi
##   .i se ki'u bo pa lerfu poi se ciska ne'i pa clani nu sitna cu rinka lo nu le gerna cu tcidu pa
##       jufra po'o
##   .i jdima fa lo nu le mulcmi .e le tricu cu stali ca lo nu le samtci cu denpa lo bavla'i spisa
##   .i `PROVENANCE.md` cu jarco le jdima .e le namcu
##
## ni'o jdima fa lo nu le nu zbasu lo srejge pe pa pagbu cu raptcidu le pagbu pa roi
##   .i ro selcmi pe le nu raptcidu cu vasru ro javni poi selcme

{.experimental: "strictFuncs".}

import std/[algorithm, hashes, options, sequtils, sets, strutils, tables]

import ./[forms, keys, selmaho, tanru, timings]


const EBNF* = """
text 0= [NAI ...] [CMENE ... # | (indicators & free ...)] [joik-jek] text-1
text-1 2= [(I [jek | joik] [[stag] BO] #) ... | NIhO ... #] [paragraphs]
paragraphs 4= paragraph [NIhO ... # paragraphs]
paragraph 10= (statement | fragment) [I # [statement | fragment]] ...
statement 11= statement-1 | prenex statement
statement-1 12= statement-2 [I joik-jek [statement-2]] ...
statement-2 13= statement-3 [I [jek | joik] [stag] BO # [statement-2]]
statement-3 14= sentence | [tag] TUhE # text-1 /TUhU#/
fragment 20= ek # | gihek # | quantifier | NA # | terms /VAU#/ | prenex | relative-clauses |
    links | linkargs
prenex 30= terms ZOhU #
sentence 40= [terms [CU #]] bridi-tail
subsentence 41= sentence | prenex subsentence
bridi-tail 50= bridi-tail-1 [gihek [stag] KE # bridi-tail /KEhE#/ tail-terms]
bridi-tail-1 51= bridi-tail-2 [gihek # bridi-tail-2 tail-terms] ...
bridi-tail-2 52= bridi-tail-3 [gihek [stag] BO # bridi-tail-2 tail-terms]
bridi-tail-3 53= selbri tail-terms | gek-sentence
gek-sentence 54= gek subsentence gik subsentence tail-terms | [tag] KE # gek-sentence /KEhE#/ |
    NA # gek-sentence
tail-terms 71= [terms] /VAU#/
terms 80= terms-1 ...
terms-1 81= terms-2 [PEhE # joik-jek terms-2] ...
terms-2 82= term [CEhE # term] ...
term 83= sumti | (tag | FA #) (sumti | /KU#/) | termset | NA KU #
termset 85= NUhI # gek terms /NUhU#/ gik terms /NUhU#/ | NUhI # terms /NUhU#/
sumti 90= sumti-1 [VUhO # relative-clauses]
sumti-1 91= sumti-2 [(ek | joik) [stag] KE # sumti /KEhE#/]
sumti-2 92= sumti-3 [joik-ek sumti-3] ...
sumti-3 93= sumti-4 [(ek | joik) [stag] BO # sumti-3]
sumti-4 94= sumti-5 | gek sumti gik sumti-4
sumti-5 95= [quantifier] sumti-6 [relative-clauses] | quantifier selbri /KU#/ [relative-clauses]
sumti-6 97= (LAhE # | NAhE BO #) [relative-clauses] sumti /LUhU#/ | KOhA # | lerfu-string /BOI#/
    | LA # [relative-clauses] CMENE ... # | (LA | LE) # sumti-tail /KU#/ | LI # mex /LOhO#/ | ZO
    any-word # | LU text /LIhU#/ | LOhU any-word ... LEhU # | ZOI any-word anything any-word #
sumti-tail 111= [sumti-6 [relative-clauses]] sumti-tail-1 | relative-clauses sumti-tail-1
sumti-tail-1 112= [quantifier] selbri [relative-clauses] | quantifier sumti
relative-clauses 121= relative-clause [ZIhE # relative-clause] ...
relative-clause 122= GOI # term /GEhU#/ | NOI # subsentence /KUhO#/
selbri 130= [tag] selbri-1
selbri-1 131= selbri-2 | NA # selbri
selbri-2 132= selbri-3 [CO # selbri-2]
selbri-3 133= selbri-4 ...
selbri-4 134= selbri-5 [joik-jek selbri-5 | joik [stag] KE # selbri-3 /KEhE#/] ...
selbri-5 135= selbri-6 [(jek | joik) [stag] BO # selbri-5]
selbri-6 136= tanru-unit [BO # selbri-6] | [NAhE #] guhek selbri gik selbri-6
tanru-unit 150= tanru-unit-1 [CEI # tanru-unit-1] ...
tanru-unit-1 151= tanru-unit-2 [linkargs]
tanru-unit-2 152= BRIVLA # | GOhA [RAhO] # | KE # selbri-3 /KEhE#/ | ME # sumti /MEhU#/ [MOI #]
    | (number | lerfu-string) MOI # | NUhA # mex-operator | SE # tanru-unit-2 | JAI # [tag]
    tanru-unit-2 | any-word (ZEI any-word) ... | NAhE # tanru-unit-2 | NU [NAI] # [joik-jek NU
    [NAI] #] ... subsentence /KEI#/
linkargs 160= BE # term [links] /BEhO#/
links 161= BEI # term [links]
quantifier 300= number /BOI#/ | VEI # mex /VEhO#/
mex 310= mex-1 [operator mex-1] ... | FUhA # rp-expression
mex-1 311= mex-2 [BIhE # operator mex-1]
mex-2 312= operand | [PEhO #] operator mex-2 ... /KUhE#/
rp-expression 330= rp-operand rp-operand operator
rp-operand 332= operand | rp-expression
operator 370= operator-1 [joik-jek operator-1 | joik [stag] KE # operator /KEhE#/] ...
operator-1 371= operator-2 | guhek operator-1 gik operator-2 | operator-2 (jek | joik) [stag] BO
    # operator-1
operator-2 372= mex-operator | KE # operator /KEhE#/
mex-operator 374= SE # mex-operator | NAhE # mex-operator | MAhO # mex /TEhU#/ | NAhU # selbri
    /TEhU#/ | VUhU #
operand 381= operand-1 [(ek | joik) [stag] KE # operand /KEhE#/]
operand-1 382= operand-2 [joik-ek operand-2] ...
operand-2 383= operand-3 [(ek | joik) [stag] BO # operand-2]
operand-3 385= quantifier | lerfu-string /BOI#/ | NIhE # selbri /TEhU#/ | MOhE # sumti /TEhU#/ |
    JOhI # mex-2 ... /TEhU#/ | gek operand gik operand-3 | (LAhE # | NAhE BO #) operand /LUhU#/
number 812= PA [PA | lerfu-word] ...
lerfu-string 817= lerfu-word [PA | lerfu-word] ...
lerfu-word 987= BY | any-word BU | LAU lerfu-word | TEI lerfu-string FOI
ek 802= [NA] [SE] A [NAI]
gihek 818= [NA] [SE] GIhA [NAI]
jek 805= [NA] [SE] JA [NAI]
joik 806= [SE] JOI [NAI] | interval | GAhO interval GAhO
interval 932= [SE] BIhI [NAI]
joik-ek 421= joik # | ek #
joik-jek 422= joik # | jek #
gek 807= [SE] GA [NAI] # | joik GI # | stag gik
guhek 808= [SE] GUhA [NAI] #
gik 816= GI [NAI] #
tag 491= tense-modal [joik-jek tense-modal] ...
stag 971= simple-tense-modal [(jek | joik) simple-tense-modal] ...
tense-modal 815= simple-tense-modal # | FIhO # selbri /FEhU#/
simple-tense-modal 972= [NAhE] [SE] BAI [NAI] [KI] | [NAhE] (time [space] | space [time]) & CAhA
    [KI] | KI | CUhE
time 1030= ZI & time-offset ... & ZEhA [PU [NAI]] & interval-property ...
time-offset 1033= PU [NAI] [ZI]
space 1040= VA & space-offset ... & space-interval & (MOhI space-offset)
space-offset 1045= FAhA [NAI] [VA]
space-interval 1046= ((VEhA & VIhA) [FAhA [NAI]]) & space-int-props
space-int-props 1049= (FEhE interval-property) ...
interval-property 1051= number ROI [NAI] | TAhE [NAI] | ZAhO [NAI]
free 32= SEI # [terms [CU #]] selbri /SEhU/ | SOI # sumti [sumti] /SEhU/ | vocative
    [relative-clauses] selbri [relative-clauses] /DOhU/ | vocative [relative-clauses] CMENE ...
    # [relative-clauses] /DOhU/ | vocative [sumti] /DOhU/ | (number | lerfu-string) MAI | TO
    text /TOI/ | XI # (number | lerfu-string) /BOI/ | XI # VEI # mex /VEhO/
vocative 415= (COI [NAI]) ... & DOI
indicators 411= [FUhE] indicator ...
indicator 413= (UI | CAI) [NAI] | Y | DAhO | FUhO
"""
  ## le ci'ejva pe `CLL 21.1`
  ##   .i le javni cu pagbu le romoi jicmu gerna pe `EBNF` gi'e mintu le selci'a pe `CLL 1.1`


type  # lo klesi pe le gerna
  Terminal* = distinct int  ## lo selma'o .a `BRIVLA` .a `CMENE` vu'o noi genlei lo valsi

  Symbol = object
    ## lo sinxa pe lo basyjva
    ##   .i le sinxa cu du lo genvla .a lo jvasni pe le gerna
    is_terminal: bool
    code: int  ## lo namcu pe lo genvla .a lo stuna'u pe lo jvasni

  Production = object  ## pa tadji be lo nu pa jvasni cu binxo lo porsi be lo sinxa
    head: int  ## lo stuna'u pe le jvasni poi binxo le porsi
    body: seq[Symbol]
      ## lo porsi be lo sinxa poi selbi'o
      ##   .i le porsi cu kunti va'o lo kutselcu'a
    rests: seq[int]  ## lo mecraiterkancu be lo genvla poi ro rebla be le porsi cu binxo ke'a
    starts: seq[int]  ## lo genvla poi ka'e cfari le porsi to `BITS_PLACE` toi

  Grammar = object  ## lo gerna poi selzba fi `EBNF` gi'e vasru lo jvasni .e lo basyjva
    names: seq[string]
      ## lo cmene be ro jvasni
      ##   .i lo djujva cu ponse lo cmene be le javni poi vasru le djujva
    numbers: seq[Option[int]]
      ## lo namcu pe ro javni poi selcme ne'i `CLL 21.1`
      ##   .i lo djujva cu ponse no namcu
    productions: seq[Production]
    heads: seq[seq[int]]  ## lo basyjva pe ro jvasni ja'i le porsi pe le selcu'a
    nullable: seq[bool]  ## le jvasni cu ka'e binxo lo kutpoi
    starts: seq[seq[int]]  ## lo genvla poi ka'e cfari ro jvasni to `BITS_PLACE` toi
    lengths: seq[int]  ## lo mecraiterkancu be lo genvla poi ro jvasni cu binxo ke'a
    shortest: seq[int]
      ## lo basyjva pe ro jvasni ge'u poi dunda le mecraiterkancu to `addRests` toi
      ##   .i le basyjva pe lo famvla poi ka'e selcau cu vasru le famvla
    prefixed: seq[bool]
      ## le jvasni cu liste gi'e vasru ji'a lo pagbu poi lidne le rapli to `RULES_PREFIXED` toi
    lists: seq[bool]
      ## le jvasni cu liste lo pagbu poi rapli
      ##   .i le jvasni cu ponse no namcu gi'e pamoi sinxa ne'i su'o basyjva pe vo'a
    start: int  ## lo stuna'u pe `text` noi du le javni pe li 0

  Builder = object  ## lo gerna poi ca'o selzba fi lo pagbu be pa javni pe `EBNF`
    grammar: Grammar
    lut_index_by_name: Table[string, int]
    tokens: seq[string]
    at: int  ## lo stuna'u pe le bavla'i pagbu poi se tcidu
    rule: int
      ## lo stuna'u pe le javni poi ca'o se tcidu
      ##   .i lo djujva cu cpacu lo cmene le javni
    prefixed: HashSet[int]  ## lo djujva poi `Grammar.prefixed` cu sinxa ke'a
    elided: HashSet[int]
      ## lo djujva poi binxo lo famvla poi ka'e selcau
      ##   .i le famvla cu nenri le pamoi basyjva pe le djujva
    frees: Option[int]
      ## le djujva poi `#` sinxa ke'a zi'e po'u `[free ...]`
      ##   .i le djujva cu selzba pa roi

  Stop* = object
    ## lo stistu pe le selci'a ge'u .e lo genvla poi le gerna ka'e tcidu ke'a vi
    at*: int
      ## lo stuna'u pe le genvla poi ro cumtricu cu sisti bu'u ke'a
      ##   .i va'o lo nu ro cumtricu cu sisti bu'u lo fanmo be le selci'a kei le stuna'u cu du lo te
      ##       kancu be le gerna valsi
    expected*: seq[Terminal]
      ## lo genvla poi su'o cumtricu cu tcidu ke'a bu'u `at` ku'o ja'i le porsi pe le namcu
      ##   .i `expected` .e `wanted` cu kunti va'o po'o lo nu lo gensu'a poi selvau cu dukse to
      ##       `DEPTH_MOST` toi
    opened*: int
      ## lo stuna'u pe le genvla poi le javni poi ca'o kalri cu krasi bu'u ke'a
      ##   .i le javni cu se denpa lo cmima poi pu tcidu su'o genvla gi'e traji lo ka cnino
      ##   .i va'o lo nu no javni poi selcme cu ca'o kalri kei le stuna'u cu du `at`
    wanted*: seq[string]
      ## lo cmene be ro javni poi selcme gi'e se denpa lo cmima poi pu tcidu su'o genvla
      ##   .i le liste cu porsi ja'i le lerfu gi'e vasru ro cmene pa roi

  Node* = object
    ## lo jgena pe lo tricu
    ##   .i le jgena cu du lo javni poi selcme ne'i `CLL 21.1` gi'e vasru lo jgena ku'o .a lo genvla
    case is_terminal*: bool
    of true:
      at*: int  ## lo stuna'u pe le genvla ne'i lo genvla poi se tcidu
    of false:
      number*: int
        ## lo namcu pe le javni ne'i `CLL 21.1` mu'u li 97
        ##   .i `rule` cu dunda lo cmene be le javni
      children*: seq[Node]
      stop*: Option[Stop] = none(Stop)
        ## lo stistu pe le gerna va'o lo nu le jgena cu sinxa lo srera
        ##   .i le javni pe le jgena cu du le javni poi sisti vi gi'e traji lo ka ce'u selvau
        ##   .i lo panzi be le jgena cu du lo ricpau poi mapti `CLL 21.1` ku'o .e lo genvla poi
        ##       zvati lo jbini be le tricu pagbu to `readGrammarMarked` toi
        ##   .i va'o lo nu le jgena cu mapti `CLL 21.1` kei le datnypau cu kunti
      when IS_TIMED:
        ms*: float
          ## le temci be lo nu tcidu pa pagbu to `addMarked` toi
          ##   .i li 0 va'o lo nu le jgena na sinxa pa mulno pagbu

  ReadingGrammar* = object  ## lo jalge be lo nu tcidu lo genvla ja'i le gerna pe `CLL 21.1`
    case is_read*: bool
    of true:
      tree*: Node  ## le javni po'u `text` ge'u .e ro da poi le javni cu vasru ke'a
    of false:
      is_deep*: bool
        ## lo gensu'a poi selvau cu dukse to `DEPTH_MOST` toi
        ##   .i `at` cu dunda le pamoi genvla pe le pamoi gensu'a poi dukse
      at*: int
        ## lo stuna'u pe le genvla poi ro cumtricu cu sisti bu'u ke'a
        ##   .i va'o lo nu ro cumtricu cu sisti bu'u lo fanmo be le selci'a kei le stuna'u cu du lo
        ##       te kancu be le gerna valsi
        ##   .i lo stuna'u ka'e mleca la'e di'u va'o lo nu lo famvla cu se ciska .a lo nu lo clani
        ##       selci'a cu vasru lo kravla poi claxu lo famvla .a lo nu le mulcmi cu dukse fi
        ##       `ITEMS_ENTIRE_MOST` to `reach` toi
      rule*: string
        ## le cmene .e le namcu vu'o pe le javni poi selcme gi'e sisti vi gi'e traji lo ka ce'u
        ##     selvau
        ##   .i mupli fa `sumti-6 97`
      head: int
        ## le jvasni pe le javni
        ##   .i le srejge poi `readGrammarMarked` dunda ke'a cpacu le jvasni
      expected: seq[Terminal]
        ## lo genvla poi su'o cumtricu cu tcidu ke'a bu'u `at` ku'o ja'i le porsi pe le namcu
      opened: int  ## lo stuna'u pe le genvla poi le javni poi ca'o kalri cu krasi bu'u ke'a
      wanted: seq[string]  ## lo cmene be ro javni poi selcme gi'e se denpa

  Item = tuple[production, dot, origin: int]
    ## lo cmima pe `Earley` zi'e noi vasru lo basyjva .e lo stuzi be lo nu tcidu ne'i le basyjva
    ##     be'o .e le selcmi poi le cmima cu cfari ne'i ke'a


const  # lo stodi pe le gerna
  TERMINAL_BRIVLA* = Terminal(ord(Selmaho.high) + 1)  ## lo brivla noi gismu ja lujvo ja fu'ivla
  TERMINAL_CMENE* = Terminal(ord(Selmaho.high) + 2)  ## lo cmene
  TERMINAL_END = Terminal(ord(Selmaho.high) + 3)
    ## le fanmo be lo nenri selci'a poi no famvla cu fanmo ke'a to `toOuter` toi
  TERMINAL_STATEMENT = Terminal(ord(Selmaho.high) + 4)
    ## lo selci'a poi le romoi jufra pe ke'a cu me `statement` to `toContext` toi
  TERMINAL_FRAGMENT = Terminal(ord(Selmaho.high) + 5)
    ## lo selci'a poi le romoi jufra pe ke'a cu me `fragment` to `toContext` toi
  TERMINAL_INNER = Terminal(ord(Selmaho.high) + 6)
    ## zo tu'e poi zo tu'u poi se ciska cu bilga lo nu fanmo ke'a to `toSurrounded` toi
  TERMINALS_NAMED = [
    ("BRIVLA", TERMINAL_BRIVLA), ("CMENE", TERMINAL_CMENE), ("END", TERMINAL_END),
    ("STATEMENT", TERMINAL_STATEMENT), ("FRAGMENT", TERMINAL_FRAGMENT),
    ("INNER", TERMINAL_INNER),
  ]
    ## lo genvla poi sinxa no selma'o ku'o .e lo cmene be ri ne'i lo javni
  BITS_PLACE = 31
    ## lo te kancu be lo genvla poi pa namcu pe `starts` cu sinxa ke'a
    ##   .i ro genvla cu ponse pa `bit` pe pa namcu
    ##   .i se ki'u bo pa nu karbi cu cipra lo du'u pa genvla cu ka'e cfari pa jvasni
    ##   .i `int` pe `JavaScript` cu vasru 31 `bit` .e pa `bit` poi sinxa lo ni'u namcu
  PLACES_STARTS = int(TERMINAL_INNER) div BITS_PLACE + 1  ## lo te kancu be lo namcu pe `starts`
  REWRITES = [
    ("ZO any-word #", "ZO #"), ("LOhU any-word ... LEhU #", "LOhU #"),
    ("ZOI any-word anything any-word #", "ZOI #"), ("any-word (ZEI any-word) ...", "ZEI"),
    ("any-word BU", "BU"),
  ]
    ## lo gensu'a poi le gerna cu tcidu ke'a ta'i pa valsi
    ##   .i `prose.nim` jmina le valsi pe ro gensu'a pu lo nu le gerna cu tcidu to le javni pe li
    ##       1100 .e li 1101 toi
  ADDITIONS = [
    ("/TUhU#/", "[TUhU # | END]"), ("/LIhU#/", "[LIhU # | END]"), ("/TOI/", "[TOI | END]"),
    ("sentence | [tag] TUhE", "sentence | STATEMENT | INNER # text-1 TUhU | [tag] TUhE"),
    ("fragment 20= ek #", "fragment 20= FRAGMENT | ek #"),
  ]
    ## lo genvla poi no da ciska ke'a zi'e poi le genturfa'i cu jmina ke'a
    ##   .i `END` basti lo famvla poi selcau
    ##   .i no zifre galfi ka'e se lidne `END`
    ##   .i ki'u bo `CLL 21.1` curmi lo zifre galfi ba lo famvla poi se ciska po'o
    ##   .i `STATEMENT` .e `FRAGMENT` cu basti ro jufra poi lidne pa pagbu
    ##   .i `INNER` basti zo tu'e poi sruri pa pagbu poi se tcidu ta'i lo nu sepli
    ##   .i le famvla pe `INNER` na ka'e selcau
    ##   .i se ki'u bo no drata zo tu'e cu cpacu le famvla
    ##   .i jdima fa lo nu so'o jvasni cu ponse lo basyjva poi no selci'a poi se ciska cu pilno ke'a
  GROUPINGS = [
    (
      "[NAhE] (time [space] | space [time]) & CAhA [KI]",
      "[NAhE] ((time [space] | space [time]) & CAhA) [KI]",
    ),
  ]
    ## lo nu gunma poi `CLL 21.1` na jdice fi ke'a
    ##   .i le romoi jicmu gerna pe `YACC` zi'e po'u `grammar.300` dunda le nu gunma
    ##   .i ne'i `grammar.300` le javni pe li 972 cu curmi lo nu lo cmavo be `NAhE` cu lidne lo
    ##       temci tcita po'o .a lo cmavo be `CAhA` po'o to le javni pe li 973 .e li 978 toi
    ##   .i lo cmavo be `KI` cu ka'e se lidne lo temtcita .a lo cmavo be `CAhA` to le javni pe li
    ##       977 toi
  RULES_PREFIXED = ["paragraph", "statement-1"]
    ## lo javni poi lo liste pe ke'a cu vasru ji'a lo pagbu poi lidne le rapli
    ##   .i le re javni cu jorne lo jufra lo jufra
    ##   .i lo nu sitna poi zo li'u na fanmo ke'a cu ka'e fanmo bu'u ro stuzi poi jorne
    ##   .i se ki'u bo da'i pa cnino liste cu cfari bu'u ro le stuzi gi'e rinka lo nu ro selcmi cu
    ##       zenba to `#1846` toi
    ##   .i ku'i lo liste poi vasru le lidne cu cfari bu'u pa stuzi po'o
    ##   .i le re tarmi cu dunda le mintu tricu ki'u lo nu ro javni sinxa cu mulno bu'u le mintu
    ##       stuzi
    ##   .i jdima fa lo nu lo srejge pe su'o selci'a cu cusku lo cmene be lo drata javni poi ca'o
    ##       kalri
    ##   .i se ki'u bo no drata javni cu zvati le vi liste
  RULE_ALONE = "statement-1"
    ## lo javni pe `RULES_PREFIXED` zi'e poi vasru ji'a lo pagbu poi lidne le rapli secau le liste
    ##   .i va'o lo nu su'o re cmima be pa selcmi cu mintu fi lo krasi kei `refusal` cu cusku le
    ##       javni pe le romoi cmima
    ##   .i le porsi be lo cmima cu jalge lo te kancu be lo javni poi vasru ke'a
    ##   .i se ki'u bo da'i secau le vi stodi le srera pe pa jufra pe `Tatoeba` cu cusku
    ##       `gek-sentence`
    ##   .i ku'i `tests/sample_tatoeba/` vasru `sumti-4`
    ##   .i jdima fa lo nu le selcmi cu vasru re cmima ro jufra
  COUNT_RULES = 88
    ## lo te kancu be le ciste javni pe `CLL 21.1`
    ##   .i le javni pe li 1100 .e li 1101 cu na se kancu
  BOUND_LENGTH = 1 shl 20
    ## lo jimte be lo mecraiterkancu be lo genvla pe ro jvasni
    ##   .i le jimte cu zmadu ro te kancu poi selfa'i
  DELIMITERS = {'[', ']', '(', ')', '|', '&', '#', '/'}
    ## lo sinxa pe le snici'e
    ##   .i le stodi na vasru `...`


func `==`*(a, b: Terminal): bool {.borrow.}
  ## karbi lo re genvla sepi'o lo namcu pe le genvla

func toTerminal*(selmaho: Selmaho): Terminal = Terminal(ord(selmaho))
  ## ralte lo selma'o ta'i lo genvla


func toTerminal*(reading: Reading): Option[Terminal] =
  ## ralte lo valsi ta'i lo genvla
  ##   .i lo cmavo cu selsni lo selma'o be vo'a
  ##   .i lo cmene cu selsni `CMENE`
  ##   .i lo gismu .e lo lujvo .e lo fu'ivla cu selsni `BRIVLA` to `CLL 21.1` toi
  ##   .i lo se tcidu poi se to'e curmi ku'o .e lo cmavo poi no liste cu dunda lo selma'o ke'a
  ##       selsni no genvla
  if not reading.is_word: return none(Terminal)
  case reading.kind
  of Kind.Cmavo:
    if reading.selmaho.isSome: some(reading.selmaho.get.toTerminal) else: none(Terminal)
  of Kind.Cmene: some(TERMINAL_CMENE)
  of Kind.Gismu, Kind.Lujvo, Kind.Fuhivla: some(TERMINAL_BRIVLA)


func `$`*(terminal: Terminal): string =
  ## ciska lo genvla ja'i `CLL 21.1`
  ##   .i lo selma'o cu selci'a sepi'o lo cmene be le selma'o
  ##   .i va'o lo drata `BRIVLA` .a `CMENE` selci'a
  if terminal == TERMINAL_BRIVLA: "BRIVLA"
  elif terminal == TERMINAL_CMENE: "CMENE"
  else: $Selmaho(int(terminal))



#[ ni'o ni'o ni'o lo nu fanva ]#

func toRules(text: string): seq[string] =
  ## jmina ro linji poi pagbu pa javni pe le selci'a ku'o le javni
  ##   .i ba bo pilno ro nu galfi .e ro nu gunma pa roi
  for line in text.splitLines:
    if line.len == 0: continue
    if line[0] == ' ': result[^1].add " " & line.strip
    else: result.add line
  var joined = result.join("\n")
  for (before, after) in @REWRITES & @GROUPINGS & @ADDITIONS:
    doAssert joined.count(before) == 1, "lo nu galfi cu bilga lo ka fasnu pa roi .i ku'i `" &
        before & "`"
    joined = joined.replace(before, after)
  joined.split("\n")


func toTokens(text: string): seq[string] =
  ## fendi le selsku pe pa javni fi lo cmene .e `...` .e lo sinxa pe le snici'e
  var at = 0
  while at < text.len:
    if text[at] == ' ':
      inc at
    elif text.continuesWith("...", at):
      result.add "..."
      at += 3
    elif text[at] in DELIMITERS:
      result.add $text[at]
      inc at
    else:
      let start = at
      while at < text.len and text[at] notin DELIMITERS + {' '} and
          not text.continuesWith("...", at):
        inc at
      result.add text[start ..< at]


func index(builder: var Builder, name: string): int =
  ## facki lo jvasni poi selcme `name`
  ##   .i jmina le jvasni ca lo pamoi nu pilno
  if name notin builder.lut_index_by_name:
    builder.lut_index_by_name[name] = builder.grammar.names.len
    builder.grammar.names.add name
    builder.grammar.numbers.add none(int)
    builder.grammar.heads.add newSeq[int]()
  builder.lut_index_by_name[name]


func addHelper(builder: var Builder): int =
  ## jmina pa jvasni poi sinxa pa pagbu be le javni poi ca'o se tcidu
  ##   .i le jvasni cu selcme le cmene be le javni
  let index = builder.grammar.names.len
  builder.grammar.names.add builder.grammar.names[builder.rule]
  builder.grammar.numbers.add none(int)
  builder.grammar.heads.add newSeq[int]()
  index


func addProduction(builder: var Builder, head: int, body: seq[Symbol]) =
  ## jmina pa basyjva poi `head` binxo `body` sepi'o ke'a
  builder.grammar.heads[head].add builder.grammar.productions.len
  builder.grammar.productions.add Production(head: head, body: body)


func toSymbol(builder: var Builder, name: string): Symbol =
  ## tcidu lo cmene be lo javni ta'i lo jvasni
  ##   .i tcidu lo cmene poi selci'a ta'i lo brale'u ku'o ta'i lo gerna valsi to `CLL 21.1` toi
  if name[0] in {'a' .. 'z'}: return Symbol(is_terminal: false, code: builder.index(name))
  for (named, terminal) in TERMINALS_NAMED:
    if name == named: return Symbol(is_terminal: true, code: int(terminal))
  let selmaho = name.toSelmaho
  doAssert selmaho.isSome, "lo genvla pe `CLL 21.1` cu bilga lo ka cmene pa selma'o .i ku'i `" &
      name & "`"
  Symbol(is_terminal: true, code: ord(selmaho.get))


func peek(builder: Builder): string =
  ## dunda le bavla'i pagbu
  ##   .i va'o lo nu le javni cu fanmo kei dunda lo kunti lerpoi
  if builder.at < builder.tokens.len: builder.tokens[builder.at] else: ""


func parseAlternation(builder: var Builder): seq[seq[Symbol]]


func toHelper(builder: var Builder, bodies: seq[seq[Symbol]]): Symbol =
  ## jmina pa djujva poi ka'e binxo ro cmima be `bodies`
  ##   .i dunda lo sinxa be le djujva
  let helper = builder.addHelper
  for body in bodies: builder.addProduction(helper, body)
  Symbol(is_terminal: false, code: helper)


func parseItem(builder: var Builder): Symbol =
  ## tcidu pa pagbu po'u lo cmene .a lo na'e bilga pagbu po'u `[]` ge'u .a lo girzu po'u `()` ge'u
  ##     .a lo famvla poi ka'e selcau zi'e po'u `/X/` ge'u .a `#`
  ##   .i va'o lo nu `...` se lidne le pagbu kei le pagbu cu se rapli
  let token = builder.peek
  inc builder.at
  case token
  of "[":
    let
      bodies = builder.parseAlternation
      is_closer = Symbol(is_terminal: true, code: int(TERMINAL_END)) in bodies[^1]
    result = builder.toHelper(bodies & @[newSeq[Symbol]()])
    if is_closer: builder.elided.incl result.code
    doAssert builder.peek == "]", "lo na'e bilga pagbu cu bilga lo ka selfa'o `]`"
    inc builder.at
  of "(":
    result = builder.toHelper(builder.parseAlternation)
    doAssert builder.peek == ")", "lo girzu cu bilga lo ka selfa'o `)`"
    inc builder.at
  of "/":
    var body: seq[Symbol]
    while builder.peek != "/": body.add builder.parseItem
    inc builder.at
    result = builder.toHelper(@[body, newSeq[Symbol]()])  # lo famvla cu selcau gi'a selci'a
    builder.elided.incl result.code
  of "#":
    if builder.frees.isNone:
      let
        helper = builder.addHelper
        free = Symbol(is_terminal: false, code: builder.index("free"))
        frees = Symbol(is_terminal: false, code: helper)
      builder.addProduction(helper, @[])
      builder.addProduction(helper, @[frees, free])
      builder.frees = some(helper)
    result = Symbol(is_terminal: false, code: builder.frees.get)
  else:
    result = builder.toSymbol(token)
  while builder.peek == "..." and builder.grammar.names[builder.rule] notin RULES_PREFIXED:
    inc builder.at
    let repeated = builder.addHelper
    builder.addProduction(repeated, @[result])
    builder.addProduction(repeated, @[Symbol(is_terminal: false, code: repeated), result])
    result = Symbol(is_terminal: false, code: repeated)


func parseSequence(builder: var Builder): seq[Symbol] =
  ## tcidu lo pagbu poi lamji
  ##   .i le nu tcidu cu sisti bu'u `|` .a `&` .a lo fanmo be lo girzu .a lo fanmo be le javni
  ##   .i ne'i lo javni pe `RULES_PREFIXED` le liste cu basti ro pagbu poi lidne le rapli
  ##   .i `RULE_ALONE` cu vasru ji'a le pagbu poi lidne ku'o secau le liste
  while builder.peek notin ["", "|", "&", "]", ")"]:
    let item = builder.parseItem
    result.add item
    if builder.peek != "...": continue
    inc builder.at
    doAssert result.len > 1, "pa pagbu cu bilga lo ka lidne le rapli"
    let
      prefix = result[0 ..< ^1]
      list = Symbol(is_terminal: false, code: builder.addHelper)
    builder.addProduction(list.code, prefix)
    builder.addProduction(list.code, @[list, item])
    builder.prefixed.incl list.code
    result = @[list]
    if builder.grammar.names[builder.rule] == RULE_ALONE:
      builder.addProduction(builder.rule, prefix)
      result.add item


func parseAndOr(builder: var Builder): seq[Symbol] =
  ## tcidu lo porsi poi seljo'e `&`
  ##   .i `A & B` du `A | B | A B` to `CLL 21.1` toi
  ##   .i `A & B & C` du `(A & B) & C`
  result = builder.parseSequence
  while builder.peek == "&":
    inc builder.at
    let right = builder.parseSequence
    result = @[builder.toHelper(@[result, right, result & right])]


func parseAlternation(builder: var Builder): seq[seq[Symbol]] =
  ## tcidu lo selcu'a poi seljo'e `|`
  result.add builder.parseAndOr
  while builder.peek == "|":
    inc builder.at
    result.add builder.parseAndOr


func constructGrammar(text: string): Grammar {.compileTime.} =
  ## galfi ro javni pe `EBNF` fi lo basyjva gi'e facki lo jvasni poi ka'e binxo lo kutpoi
  var builder: Builder
  let rules = text.toRules
  doAssert rules.len == COUNT_RULES, "`CLL 21.1` cu bilga lo ka dunda " & $COUNT_RULES &
    " javni"

  # tcidu ro javni
  #   .i le javni cu vasru lo cmene ce'o lo namcu ce'o lo selsku
  for rule in rules:
    let
      (header, expression) = (rule.split("=", 1)[0], rule.split("=", 1)[1])
      (name, number) = (header.splitWhitespace[0], header.splitWhitespace[1].parseInt)
    builder.rule = builder.index(name)
    doAssert builder.grammar.numbers[builder.rule].isNone, "ro javni cu bilga lo ka se dunda pa roi"
    builder.grammar.numbers[builder.rule] = some(number)
    builder.tokens = expression.toTokens
    builder.at = 0
    for body in builder.parseAlternation: builder.addProduction(builder.rule, body)
    doAssert builder.at == builder.tokens.len, "le mulno javni cu bilga lo ka se tcidu .i ku'i `" &
        name & "`"
  result = builder.grammar
  for i, name in result.names:
    doAssert result.heads[i].len > 0, "ro cmene cu bilga lo ka cmene pa javni .i ku'i `" & name &
        "`"
  result.start = builder.lut_index_by_name["text"]

  # sinxa lo jvasni poi ka'e binxo lo kutpoi
  #   .i le nu sinxa cu fanmo ca lo nu no cnino cu selfa'i
  result.nullable = newSeq[bool](result.names.len)
  var is_changed = true
  while is_changed:
    is_changed = false
    for production in result.productions:
      if result.nullable[production.head]: continue
      if production.body.allIt(not it.is_terminal and result.nullable[it.code]):
        result.nullable[production.head] = true
        is_changed = true

  # facki lo genvla poi ka'e cfari ro jvasni .e ro basyjva
  #   .i lo sinxa poi se lidne lo sinxa poi ka'e binxo lo kutpoi ka'e cfari ji'a
  #   .i le nu facki cu fanmo ca lo nu no cnino cu selfa'i
  result.starts = newSeqWith(result.names.len, newSeq[int](PLACES_STARTS))
  for production in result.productions.mitems: production.starts = newSeq[int](PLACES_STARTS)
  is_changed = true
  while is_changed:
    is_changed = false
    for production in result.productions.mitems:
      for symbol in production.body:
        for place in 0 ..< PLACES_STARTS:
          let bits =
            if not symbol.is_terminal: result.starts[symbol.code][place]
            elif symbol.code div BITS_PLACE == place: 1 shl (symbol.code mod BITS_PLACE)
            else: 0
          production.starts[place] = production.starts[place] or bits
        if symbol.is_terminal or not result.nullable[symbol.code]: break
      for place in 0 ..< PLACES_STARTS:
        let bits = result.starts[production.head][place] or production.starts[place]
        if bits != result.starts[production.head][place]:
          result.starts[production.head][place] = bits
          is_changed = true

  # facki lo mecraiterkancu be lo genvla poi ro jvasni cu ka'e binxo ke'a
  #   .i le nu facki cu fanmo ca lo nu no te kancu cu jdika
  #   .i le jimte cu fanta lo nu lo sumji cu cimni
  result.lengths = newSeqWith(result.names.len, BOUND_LENGTH)
  result.shortest = newSeq[int](result.names.len)
  is_changed = true
  while is_changed:
    is_changed = false
    for p, production in result.productions:
      var total = 0
      for symbol in production.body:
        let length = (if symbol.is_terminal: 1 else: result.lengths[symbol.code])
        total = min(total + length, BOUND_LENGTH)
      if total < result.lengths[production.head]:
        (result.lengths[production.head], result.shortest[production.head]) = (total, p)
        is_changed = true
  # re pagbu poi lo famvla cu fendi ke'a na ka'e jorne
  for i in builder.elided: result.shortest[i] = result.heads[i][0]

  # sinxa lo jvasni poi liste
  #   .i lo javni poi selcme na ka'e liste ki'u lo nu ro javni poi selcme cu cpacu pa jgena
  result.lists = newSeq[bool](result.names.len)
  for production in result.productions:
    let is_repeated = production.body.len > 1 and not production.body[0].is_terminal and
      production.body[0].code == production.head
    if not is_repeated: continue
    doAssert result.numbers[production.head].isNone, "lo javni poi ponse lo namcu cu bilga lo ka " &
        "na liste"
    result.lists[production.head] = true
  for i in 0 ..< result.names.len: result.prefixed.add i in builder.prefixed

  # kancu lo genvla poi ro rebla be ro basyjva cu nitcu ke'a
  for production in result.productions.mitems:
    production.rests = newSeq[int](production.body.len + 1)
    for k in countdown(production.body.high, 0):
      let symbol = production.body[k]
      production.rests[k] = production.rests[k + 1] +
        (if symbol.is_terminal: 1 else: result.lengths[symbol.code])

  # cipra lo du'u ro jvasni poi xruti vo'a sepi'o lo basyjva poi vasru pa sinxa po'o cu xruti vo'a
  #     sepi'o pa basti javni po'o
  #   .i `choose` nitcu la'e di'u
  #   .i lo sinxa cu binxo pa javni sinxa po'o va'o lo nu ro datsni pe le basyjva cu ka'e binxo lo
  #       kutpoi
  var units = newSeq[seq[int]](result.names.len)
  for production in result.productions:
    for i, symbol in production.body:
      if symbol.is_terminal or symbol.code == production.head: continue
      let others = production.body[0 ..< i] & production.body[i + 1 .. ^1]
      if others.allIt(not it.is_terminal and result.nullable[it.code]):
        units[production.head].add symbol.code
  for head in 0 ..< result.names.len:
    var
      reached: HashSet[int]
      stack = units[head]
    while stack.len > 0:
      let code = stack.pop
      if reached.containsOrIncl(code): continue
      stack.add units[code]
    doAssert head notin reached, "lo jvasni poi xruti vo'a cu bilga lo ka xruti sepi'o pa javni " &
        "po'o .i ku'i `" & result.names[head] & "`"


const GRAMMAR_EBNF = constructGrammar(EBNF)  ## le gerna pe `CLL 21.1` zi'e noi se fanva pa roi


func constructChains(grammar: Grammar): Table[(int, int), seq[tuple[rule: string, number: int]]]
    {.compileTime.} =
  ## zbasu ro porsi be lo javni poi selcme
  ##   .i ro jgena pe le porsi cu vasru le bavla'i po'o
  ##   .i lo namcu pe le javni poi krasi le porsi ku'o .e lo namcu pe le javni poi fanmo le porsi cu
  ##       ckiku le porsi
  ##   .i cipra lo du'u ro boi remei be lo fanmo cu dunda pa porsi po'o kei .e lo du'u no porsi cu
  ##       xruti
  ##
  ## ni'o va'o lo nu lo basyjva pe lo javni poi selcme cu binxo pa javni po'o kei le javni poi
  ##     selcme cu vasru le pa javni po'o
  ##   .i ro datsni pe le basyjva cu du lo djujva poi binxo no jgena
  ##   .i ki'u bo ro javni poi selcme cu jgena
  ##   .i le javni cu jgena ji'a va'o lo nu kunti
  let count = grammar.names.len
  func isHelper(grammar: Grammar, code: int): bool = grammar.numbers[code].isNone

  # sinxa lo djujva poi binxo no jgena
  #   .i le djujva cu binxo lo kutpoi sepi'o lo sidju javni po'o
  var nodeless = newSeq[bool](count)
  template isNodeless(symbol: Symbol): bool =
    ## jdice lo du'u xu kau le sinxa cu djujva poi pu selsni ta'i lo nu binxo no jgena
    not symbol.is_terminal and grammar.isHelper(symbol.code) and nodeless[symbol.code]
  var is_changed = true
  while is_changed:
    is_changed = false
    for production in grammar.productions:
      if not grammar.isHelper(production.head) or nodeless[production.head]: continue
      if production.body.allIt(it.isNodeless):
        nodeless[production.head] = true
        is_changed = true

  # facki lo javni poi selcme zi'e poi ro jvasni cu binxo ke'a po'o
  #   .i le nu facki cu fanmo ca lo nu no cnino cu selfa'i
  var alone = newSeq[HashSet[int]](count)
  is_changed = true
  while is_changed:
    is_changed = false
    for production in grammar.productions:
      for i, symbol in production.body:
        if symbol.is_terminal: continue
        let others = production.body[0 ..< i] & production.body[i + 1 .. ^1]
        if not others.allIt(it.isNodeless): continue
        let found =
          if grammar.isHelper(symbol.code): alone[symbol.code] else: [symbol.code].toHashSet
        for code in found:
          if not alone[production.head].containsOrIncl(code): is_changed = true

  # litru ro porsi be lo javni be'o poi selkra lo javni poi selcme
  #   .i le re fanmo be le porsi cu ckiku le porsi
  for top in 0 ..< count:
    if grammar.isHelper(top): continue
    var stack = @[@[top]]
    while stack.len > 0:
      let path = stack.pop
      for next in alone[path[^1]].toSeq.sorted:
        doAssert next notin path, "ro porsi cu bilga lo ka na xruti .i ku'i `" &
            grammar.names[next] & "`"
        let key = (grammar.numbers[top].get, grammar.numbers[next].get)
        doAssert key notin result, "ro boi remei be lo fanmo cu bilga lo ka dunda pa porsi .i " &
            "ku'i `" & grammar.names[top] & "` ce'o `" & grammar.names[next] & "`"
        let chain = path & next
        result[key] = chain.mapIt((rule: grammar.names[it], number: grammar.numbers[it].get))
        stack.add chain


const LUT_CHAIN_BY_ENDS* = GRAMMAR_EBNF.constructChains
  ## lo javni pe ro porsi noi ro jgena pe ke'a vasru le bavla'i po'o
  ##   .i lo namcu pe le javni poi krasi le porsi ku'o .e lo namcu pe le javni poi fanmo le porsi cu
  ##       ckiku le porsi
  ##   .i mupli fa lo porsi poi selkra `terms` noi ckini li 80 ku'o gi'e selfa'o `sumti-6` noi
  ##       ckini li 97
  ##   .i le porsi cu porsi ro javni poi jbini le re javni ne'i `CLL 21.1`


func constructNumbers(grammar: Grammar): Table[string, int] {.compileTime.} =
  ## zbasu lo namcu pe ro javni poi selcme ja'i lo cmene be le javni
  ##   .i cipra lo du'u naku su'o re javni cu ponse lo mitcme .a lo mitna'u
  ##   .i se ki'u bo lo cmene cu dunda lo namcu
  ##   .i lo namcu cu dunda lo cmene
  var named: Table[int, string]
  for code in 0 ..< grammar.names.len:
    if grammar.numbers[code].isNone: continue
    let (name, number) = (grammar.names[code], grammar.numbers[code].get)
    doAssert name notin result, "ro cmene cu bilga lo ka cmene pa javni po'o .i ku'i `" & name & "`"
    doAssert number notin named, "ro namcu cu bilga lo ka ckini pa javni po'o .i ku'i `" & $number &
        "`"
    result[name] = number
    named[number] = name
  doAssert result.len == COUNT_RULES, "ro javni cu bilga lo ka ponse pa namcu .i ku'i `" &
    $result.len & "`"


const LUT_NUMBER_BY_RULE* = GRAMMAR_EBNF.constructNumbers
  ## lo namcu pe ro javni poi selcme ne'i `CLL 21.1` ja'i lo cmene be le javni
  ##   .i mupli fa li 97 noi du le namcu pe `sumti-6`
  ##   .i `NIF` ciska lo cmene po'o be le javni poi fanmo ro porsi
  ##   .i lo tcidu be `NIF` cu cpacu le namcu le vi stodi
  ##   .i `Architect` jdice la'e di'u bu'u `#859` to `comment 6805527878` toi


func constructNames(): seq[string] {.compileTime.} =
  ## zbasu lo cmene be ro javni ja'i le namcu be le javni
  ##   .i va'o lo nu no javni cu ponse pa namcu kei le cmene cu kunti
  for name, number in LUT_NUMBER_BY_RULE:
    if number > result.high: result.setLen(number + 1)
    result[number] = name


const LUT_RULE_BY_NUMBER = constructNames()  # selpli ne'i `layers.nim` .e `merge.nim` .e lo cipra
  ## lo cmene be ro javni poi selcme ne'i `CLL 21.1` ja'i le namcu be le javni


func rule*(node: Node): lent string = LUT_RULE_BY_NUMBER[node.number]
  ## dunda lo cmene be le javni pe le jgena mu'u `sumti-6`
  ##   .i le jgena cu ralte le namcu po'o
  ##   .i ki'u bo lo nu fukpi pa jgena ne'i `JavaScript` cu fukpi ji'a ro lerfu pe le cmene



#[ ni'o ni'o ni'o lo nu tcidu ]#

func headNamed(grammar: Grammar, name: string): int {.compileTime.} =
  ## dunda le stuna'u pe le jvasni pe le javni poi se cmene `name`
  ##   .i lo djujva pe le javni cu ponse le cmene ji'a gi'e ponse no namcu
  for code in 0 ..< grammar.names.len:
    if grammar.names[code] == name and grammar.numbers[code].isSome: return code
  doAssert false, "su'o javni cu bilga lo ka se cmene `" & name & "`"


func constructStarting(grammar: Grammar, head: int): seq[Terminal] {.compileTime.} =
  ## liste ro genvla poi ka'e cfari lo porsi poi le jvasni pe `head` cu binxo ke'a
  for code in 0 .. int(TERMINAL_CMENE):
    if (grammar.starts[head][code div BITS_PLACE] and 1 shl (code mod BITS_PLACE)) != 0:
      result.add Terminal(code)


func constructBits(grammar: Grammar, symbol: Symbol, lut_bits_by_head: seq[seq[int]]): seq[int]
    {.compileTime.} =
  ## dunda lo genvla pe le sinxa to `BITS_PLACE` toi
  ##   .i lo genvla poi sinxa cu dunda vo'a po'o
  if not symbol.is_terminal: return lut_bits_by_head[symbol.code]
  result = newSeq[int](PLACES_STARTS)
  result[symbol.code div BITS_PLACE] = 1 shl (symbol.code mod BITS_PLACE)


func constructLasts(grammar: Grammar): seq[seq[int]] {.compileTime.} =
  ## dunda lo genvla poi ka'e fanmo ro jvasni to `BITS_PLACE` toi
  ##   .i lo sinxa poi lidne lo sinxa poi ka'e binxo lo kutpoi ka'e fanmo ji'a
  ##   .i le nu facki cu fanmo ca lo nu no cnino cu selfa'i
  result = newSeqWith(grammar.names.len, newSeq[int](PLACES_STARTS))
  var is_changed = true
  while is_changed:
    is_changed = false
    for production in grammar.productions:
      for k in countdown(production.body.high, 0):
        let symbol = production.body[k]
        for place, bits in grammar.constructBits(symbol, result):
          let joined = result[production.head][place] or bits
          if joined != result[production.head][place]:
            result[production.head][place] = joined
            is_changed = true
        if symbol.is_terminal or not grammar.nullable[symbol.code]: break


func constructNexts(
    grammar: Grammar
): array[int(TERMINAL_INNER) + 1, array[PLACES_STARTS, int]] {.compileTime.} =
  ## dunda lo genvla poi ka'e bavla'i ro genvla ne'i su'o selci'a to `BITS_PLACE` toi
  ##   .i re sinxa pe pa basyjva cu lamji va'o lo nu ro sinxa poi jbini ri ka'e binxo lo kutpoi
  let lasts = grammar.constructLasts
  for production in grammar.productions:
    for i in 0 ..< production.body.high:
      let ending = grammar.constructBits(production.body[i], lasts)
      for k in i + 1 .. production.body.high:
        let symbol = production.body[k]
        for code in 0 .. int(TERMINAL_INNER):
          if (ending[code div BITS_PLACE] and 1 shl (code mod BITS_PLACE)) == 0: continue
          for place, bits in grammar.constructBits(symbol, grammar.starts):
            result[code][place] = result[code][place] or bits
        if symbol.is_terminal or not grammar.nullable[symbol.code]: break


func constructReached(grammar: Grammar, head: int): set[Selmaho] {.compileTime.} =
  ## liste ro selma'o poi lo porsi poi le jvasni pe `head` cu binxo ke'a cu ka'e vasru
  var
    heads = @[head]
    at = 0
  while at < heads.len:
    for production in grammar.heads[heads[at]]:
      for symbol in grammar.productions[production].body:
        if not symbol.is_terminal:
          if symbol.code notin heads: heads.add symbol.code
        elif symbol.code <= ord(Selmaho.high): result.incl Selmaho(symbol.code)
    inc at


func constructRanks(grammar: Grammar): seq[int] {.compileTime.} =
  ## dunda le stuna'u pe ro basyjva ne'i le liste pe le jvasni be le basyjva to `Grammar.heads` toi
  result = newSeq[int](grammar.productions.len)
  for productions in grammar.heads:
    for rank, production in productions: result[production] = rank


type Empty = tuple[production, closed, height: int]
  ## le cumtricu poi pa jvasni cu binxo lo kutpoi sepi'o ke'a
  ##   .i `closed` cu te kancu lo javni sinxa poi mulno ne'i le cumtricu
  ##   .i `height` cu te kancu lo jvasni ta'i lo nu `Choice.height` te kancu
  ##   .i `closed` cu du li 0 va'o lo nu le jvasni na ka'e binxo lo kutpoi


func addEmpty(empties: var seq[Empty], grammar: Grammar, head: int) {.compileTime.} =
  ## cuxna le cumtricu poi `head` cu binxo lo kutpoi sepi'o ke'a gi'e punji le selcu'a `empties`
  ##   .i le selcu'a cu mecrai lo ka mulgau lo jvasni
  ##   .i va'o lo nu dunli kei le pamoi basti javni cu jinga
  ##   .i se ki'u bo le selcu'a cu mintu le selcu'a be `choose`
  ##   .i lo jvasni poi xruti vo'a na selcu'a ki'u lo nu ri zmadu lo ka mulgau
  if empties[head].closed > 0: return
  var best: Empty
  for p in grammar.heads[head]:
    let body = grammar.productions[p].body
    if not body.allIt(not it.is_terminal and grammar.nullable[it.code]): continue
    var
      closed = 1  # `head` ji'a cu mulno
      is_returning = false
    for k, symbol in body:
      let
        is_same = k == 0 and symbol.code == head and grammar.lists[head]
        step = (if is_same or grammar.prefixed[symbol.code]: 0 else: 1)
      is_returning = symbol.code == head
      if is_returning:
        best.height = max(best.height, step)
        break
      empties.addEmpty(grammar, symbol.code)
      closed += empties[symbol.code].closed
      best.height = max(best.height, empties[symbol.code].height + step)
    if is_returning or (best.closed > 0 and closed >= best.closed): continue
    (best.production, best.closed) = (p, closed)
  doAssert best.closed > 0, "lo jvasni poi ka'e binxo lo kutpoi cu bilga lo ka ponse su'o cumtricu"
  empties[head] = best


func constructEmpties(grammar: Grammar): seq[Empty] {.compileTime.} =
  ## cuxna pa cumtricu pe ro jvasni poi ka'e binxo lo kutpoi
  ##   .i le cumtricu na ckini lo stuzi
  ##   .i se ki'u bo lo fanva cu cuxna pa roi
  ##   .i ba bo `choose` no roi cuxna lo kutpoi
  result = newSeq[Empty](grammar.heads.len)
  for head in 0 ..< grammar.heads.len:
    if grammar.nullable[head]: result.addEmpty(grammar, head)


const
  COUNT_HEADS = GRAMMAR_EBNF.heads.len  ## lo te kancu be lo jvasni
  RANKS = GRAMMAR_EBNF.heads.mapIt(it.len).max
    ## lo te kancu be lo basyjva pe le jvasni poi traji le ka ce'u ponse lo so'i basyjva
  LUT_RANK_BY_PRODUCTION = GRAMMAR_EBNF.constructRanks
    ## le stuna'u pe ro basyjva ne'i le liste pe le jvasni be le basyjva
  LUT_EMPTY_BY_HEAD = GRAMMAR_EBNF.constructEmpties
    ## le cumtricu poi ro jvasni cu binxo lo kutpoi sepi'o ke'a


const  # lo stodi pe lo nenri selci'a .e lo namcu .e lo lerfu
  OPENERS* = [Selmaho.Tuhe, Selmaho.Lu, Selmaho.To]
    ## lo selma'o poi krasi lo selci'a ne'i lo selci'a
    ##   .i le selma'o cu pagbu `statement-3` .e `sumti-6` .e `free` to le javni pe li 14 .e li
    ##       97 .e li 32 toi
  HEAD_TEXT_1 = GRAMMAR_EBNF.headNamed("text-1")  ## le jvasni pe `text-1` noi ckini li 2
  HEAD_NUMBER = GRAMMAR_EBNF.headNamed("number")  ## le jvasni pe `number` noi ckini li 812
  HEAD_LERFU_STRING = GRAMMAR_EBNF.headNamed("lerfu-string")
    ## le jvasni pe `lerfu-string` noi ckini li 817
  TERMINALS_JOINING =
    @[Selmaho.Pa.toTerminal] &
      GRAMMAR_EBNF.constructStarting(GRAMMAR_EBNF.headNamed("lerfu-word"))
    ## lo genvla poi ka'e cfari lo valsi pe `PA` .a lo lerfu valsi
    ##   .i ro valsi pe `PA` .a lo lerfu valsi ka'e jorne lo namcu .a lo lerfu porsi poi lidne ke'a
    ##       to le javni pe li 812 .e li 817 .e li 987 toi
    ##   .i le genvla pe lo lerfu valsi cu se facki fi le javni pe li 987


type Hold {.pure.} = enum
  ## lo klesi be lo jvasni poi na ka'e mulno pu pa genvla
  None,  ## ro jvasni ka'e mulno
  Number,  ## lo namcu .a lo lerfu porsi
  Text  ## lo selci'a


func constructHoldsHead(): array[COUNT_HEADS, Hold] {.compileTime.} =
  ## zbasu le klesi be ro jvasni
  ##   .i lo namcu .e lo lerfu porsi cu na mulno pu lo valsi pe `PA` .a lo lerfu valsi to
  ##       `CLL 17.9` .e `CLL 18.6` toi
  ##   .i se ki'u bo ro porsi be lo valsi pe `PA` cu du pa namcu
  ##   .i mupli fa lo nu le genturfa'i cu tcidu lo'u le pano moi le'u ta'i lo 10moi
  ##   .i ji'a lo'u by. cy. le'u cu du pa lerfu porsi to `CLL 17.25` toi
  ##   .i zo boi fendi re porsi poi lamji mu'u lo'u le pa boi no moi le'u .e lo'u xy. boi ro le'u
  ##   .i `Architect` jdice lo du'u lo namcu cu na mulno bu'u `#991` ta'i `D3 a`
  ##   .i ji'a `Architect` jdice lo du'u lo lerfu porsi cu na mulno bu'u `#992` ta'i `D1 a`
  ##   .i lo selci'a cu na mulno pu lo genvla poi basti lo jufra be ri to `toContext` toi
  for head in [HEAD_NUMBER, HEAD_LERFU_STRING]: result[head] = Hold.Number
  for head in [HEAD_TEXT_1, GRAMMAR_EBNF.start]: result[head] = Hold.Text


func constructHoldsTerminal(): array[int(TERMINAL_INNER) + 1, Hold] {.compileTime.} =
  ## zbasu le klesi be lo jvasni poi na mulno pu ro genvla
  for terminal in TERMINALS_JOINING: result[int(terminal)] = Hold.Number
  for terminal in [TERMINAL_STATEMENT, TERMINAL_FRAGMENT]: result[int(terminal)] = Hold.Text


const
  LUT_HOLD_BY_HEAD = constructHoldsHead()  ## le jalge pe `constructHoldsHead`
  LUT_HOLD_BY_TERMINAL = constructHoldsTerminal()  ## le jalge pe `constructHoldsTerminal`


func holdAt(terminals: openArray[Terminal], at: int): Hold =
  ## dunda le klesi be lo jvasni poi na ka'e mulno pu le genvla pe `at`
  ##   .i va'o lo nu `at` cu zvati le fanmo kei ro jvasni ka'e mulno
  if at < terminals.len: LUT_HOLD_BY_TERMINAL[int(terminals[at])] else: Hold.None


func isHeld(head: int, hold: Hold): bool {.inline.} =
  ## jdice lo du'u xu kau le jvasni cu na ka'e mulno
  ##   .i `hold` cu selzba `holdAt` pa roi pa selcmi
  ##   .i ki'u bo ro cmima be le selcmi cu cpedu
  hold != Hold.None and LUT_HOLD_BY_HEAD[head] == hold


const WIDTH_BODY = GRAMMAR_EBNF.productions.mapIt(it.body.len).max + 1
  ## lo namcu poi zmadu ro stuzi pe lo nu tcidu ne'i ro basyjva

const WIDTH_KEY = high(int32) div (GRAMMAR_EBNF.productions.len * WIDTH_BODY)
  ## lo namcu poi zmadu lo krasi be ro pagbu
  ##   .i ro lo namcu pe `keyCompleted` .e `KeysSeen` cu mleca li 2 te'a 31
  ##   .i `fillSets` cu cipra lo du'u lo te kancu be lo genvla pe ro pagbu cu mleca le namcu

const
  LUT_NEXTS_BY_TERMINAL = GRAMMAR_EBNF.constructNexts  ## le jalge pe `constructNexts`
  LASTS_TEXT = GRAMMAR_EBNF.constructLasts[GRAMMAR_EBNF.start]
    ## lo genvla poi ka'e fanmo pa selci'a
    ##   .i mupli fa lo nu no selci'a cu fanmo bu'u zo le


func isIn(terminal: Terminal, bits: openArray[int]): bool =
  ## jdice lo du'u xu kau `bits` cu sinxa le genvla to `BITS_PLACE` toi
  (bits[int(terminal) div BITS_PLACE] and 1 shl (int(terminal) mod BITS_PLACE)) != 0


const  # lo jimte pe lo gensu'a poi selvau lo gensu'a
  DEPTH_MOST = 500
    ## lo jimte be lo te kancu be lo jvasni poi ro ke'a cu vasru le bavla'i
    ##   .i le te kancu pe le selci'agri cu du li 198
    ##   .i lo cnino gunka ne'i `Chromium` cu spofu bu'u ji'i 780 jvasni ki'u lo nu le sorcu pe le
    ##       nu pilno cu cmalu
    ##   .i le samtci pe `C` poi na sutra cu spofu bu'u 2000 jvasni to `nimCallDepthLimit` toi
    ##   .i se ki'u bo ro samtci cu to'e curmi bu'u pa stuzi
    ##   .i mupli fa lo nu 27 lo cmavo be `NU` cu lamji
    ##   .i lo nu zenba cu nitcu lo nu merli le gunka to `PROVENANCE.md` toi
  NESTS_MOST = 26
    ## lo jimte be lo te kancu be lo kravla poi ca'o kalri ne'i pa pagbu
    ##   .i lo kravla cu du zo lu .a zo to .a zo tu'e
    ##   .i lo kravla poi lo famvla cu fanmo ke'a cu se kancu ji'a
    ##   .i ku'i lo kravla poi le nenri be ke'a cu fanmo pu le bavla'i jufra na se kancu
    ##   .i ki'u bo `solve` cu ka'e troci ro selci'a poi ca'o kalri
    ##   .i se ki'u bo le temci cu zenba fi'o sutra lo te kancu be ri to `PROVENANCE.md` toi
    ##   .i no selci'a pe le selci'agri cu vasru za'u re kravla poi ca'o kalri
  LEVELS_MOST = 900
    ## lo jimte be lo te kancu be lo jgena poi ro ke'a cu vasru le bavla'i ne'i lo tricu poi zbasu
    ##     fi lo pagbu .a lo nenri selci'a to `levelsExcess` .e `buildText` toi
    ##   .i ro ju'agri ne'i lo tricu cu vasru le bavla'i ju'agri to le javni pe li 4 toi
    ##   .i lo samtci poi cadzu lo tricu cu pilno vo'a ro jgena
    ##   .i le samtci pe `C` poi na sutra cu spofu bu'u ji'i 1000 jgena to `nimCallDepthLimit` toi
    ##   .i lo cilta ne'i `Chromium` cu spofu bu'u ji'i 1040 jgena
    ##   .i lo selci'a poi dukse cu se tcidu ta'i lo nu `readGrammarParts` tcidu
    ##   .i ki'u bo ri jorne no pagbu
  SPAN_LISTED = 64
    ## lo te kancu be lo genvla poi ro liste poi na zmadu ke'a cu pilno vo'a ca lo nu cuxna lo cmalu
    ##     liste
    ##   .i ro nu pilno vo'a cu jdika le te kancu
    ##   .i se ki'u bo su'e 64 nu pilno vo'a cu se jmina le te kancu pe `DEPTH_MOST`
    ##   .i lo nu ro liste cu cuxna lo cmalu liste cu jmina `0.7%` fi le minde poi `readText` cu
    ##       nitcu ke'a ca lo nu tcidu le selci'agri

const
  COUNT_SEEN = 64
    ## lo te kancu be lo stuzi pe lo cnino cartu to `KeysSeen` toi
    ##   .i le cartu cu vasru 31 cmima pu lo nu ri zenba fi li 2
    ##   .i 2443 lo 4136 selcmi pe lo mupli cu ponse su'e 31 cmima de'i `2026-12-28`
  KEYS_WALKED = 8
    ## lo jimte be lo te kancu be lo krasi be le romoi sinxa be'o poi `bounds` ka'e litru secau lo
    ##     nu tisna `Chart.ends`
    ##   .i ro nu cuxna ne'i le selci'agri cu mleca le jimte

const  # lo stuna'u be lo stodi be `Chart.traces` .e `Chart.choices`
  TRACE_EMPTY = 0  ## lo kunti porsi
  TRACE_TERMINAL = 1  ## lo porsi be pa nu tcidu pa genvla
  CHOICE_NONE = 0  ## lo selku'e poi na pu selcu'a .a lo kutpoi to `LUT_EMPTY_BY_HEAD` toi
  CHOICE_OPEN = 1  ## lo selku'e poi ca'o selcu'a
  TRACES_MOST = 1_000_000
    ## lo jimte be lo te kancu be lo porsi poi pa mulcmi cu ralte ke'a ca lo nu cfari tcidu
    ##   .i pa nu ciska pa valsi cu jmina ji'i 80 porsi
    ##   .i ro porsi cu pilno `32 bytes`


type  # lo klesi pe le mulcmi
  KeyChart = distinct int
    ## lo namcu poi sinxa pa cmima pe pa selcmi .a pa jvasni .e pa krasi to `keyCompleted` toi
    ##   .i `hash` pe `int` cu zbasu lo namcu pe `BigInt` ne'i `JavaScript` gi'e masno
    ##   .i se ki'u bo le klesi cu ponse lo sevzi `hash`

  KeysSeen = object
    ## lo cmima poi pu klama pa selcmi to `fillSet` toi
    ##   .i ro stuzi pe le cartu cu ralte le namcu pe le selcmi poi punji pa cmima le stuzi
    ##   .i se ki'u bo lo nu vimcu ro cmima cu jmina li 1 po'o
    ##   .i se to'e cuxna fa `HashSet` noi `clear` pe ke'a cu cadzu ro stuzi pe le cartu
    ##   .i ki'u bo le cartu cu stali lo ka barda ba lo barda selcmi
    keys: seq[KeyChart]
    turns: seq[int]  ## le namcu pe le selcmi poi punji le cmima ro stuzi
    turn: int  ## le namcu pe le ca selcmi
    count: int  ## lo te kancu be lo cmima pe le ca selcmi

  Column = object
    ## lo basyjva poi mulno ne'i pa selcmi ku'o ja'i le jvasni .e le kraselcmi
    ##   .i ro ckiku cu sinxa pa jvasni .e pa kraselcmi to `keyCompleted` toi
    ##   .i le ckiku cu porsi ja'i lo zenba
    ##   .i se ki'u bo ro krasi be pa jvasni cu lamji ne'i le liste to `bounds` toi
    ##   .i se to'e cuxna fa `Table` noi ne'i `JavaScript` cu fukpi ro datni ca lo nu zenba
    keys: seq[KeyChart]
    masks: seq[int]
      ## lo mulno basyjva pe ro ckiku
      ##   .i ro basyjva cu ponse pa `bit` pe `LUT_RANK_BY_PRODUCTION`
    choices: seq[int]  ## le stuna'u be le selcu'a pe ro ckiku ne'i `Chart.choices`

  Trace = tuple[first, last, closed, size: int]
    ## lo porsi poi se zbasu fi re porsi .e lo te kancu be lo javni sinxa poi mulno bu'u le fanmo
    ##   .i ro cmima be le porsi cu nu tcidu pa genvla gi'a nu pa javni sinxa cu mulno
    ##   .i `first` .e `last` cu stuna'u le re porsi ne'i `Chart.traces`
    ##   .i `size` cu te kancu lo cmima
    ##   .i se ki'u bo lo nu jorne re porsi cu fukpi no cmima
    ##   .i lo clani liste cu vasru lo mintu porsi be lo cmalu liste

  SourceBounds = enum  ## lo se litru be `bounds`
    Places  ## ro stuzi poi jbini le re korbi
    Starts  ## lo krasi be le romoi sinxa to `Column.keys` toi
    Ends  ## lo fanmo be le sinxa poi lidne le romoi sinxa to `Chart.ends` toi

  Walk = tuple[source: SourceBounds, first, stop, count: int]
    ## le liste poi `bounds` litru ke'a ku'o .e le re korbi be le se litru ne'i le liste
    ##   .i le nu litru cu jdika `first` gi'e sisti bu'u `stop`
    ##   .i `count` cu te kancu lo ckiku poi se tcidu

  Partial = tuple[trace, bound, pick, previous: int]
    ## lo na'e mulno selcu'a poi vasru lo panzi be lo sinxa poi lidne pa stuzi ne'i pa basyjva
    ##   .i `trace` cu stuna'u be le porsi be le selcu'a ne'i `Chart.traces`
    ##   .i `bound` cu fanmo le romoi panzi
    ##   .i `pick` cu stuna'u be le selcu'a be le romoi panzi be'o ne'i `Chart.choices`
    ##   .i `previous` cu stuna'u be le selcu'a poi le romoi panzi cu se jmina ke'a ne'i
    ##       `Chart.partials`
    ##   .i se ki'u bo lo nu jmina pa panzi cu fukpi no fanmo

  Choice = object
    ## le cumtricu pe pa jvasni bu'u pa selku'e
    ##   .i le tricu cu cuxna le cumtricu
    ##   .i `trace` cu du `TRACE_EMPTY` va'o lo nu no cumtricu cu zasti
    trace: int
      ## lo stuna'u be lo porsi be lo nu tcidu lo genvla .e lo nu mulgau lo javni sinxa pe le cumki
      ##     tricu
      ##   .i lo genturfa'i poi tcidu ro valsi pu lo bavla'i valsi cu mulgau le jvasni pu lo nu
      ##       tcidu le bavla'i genvla
    production: int
    bounds: int
      ## le stuna'u be lo fanmo be le pamoi sinxa pe le basyjva ne'i `Chart.bounds` .e `Chart.picks`
      ##   .i lo fanmo be lo bavla'i sinxa cu bavla'i
    height: int
      ## lo te kancu be lo jvasni poi le jvasni cu vasru ke'a zi'e poi ro ke'a cu vasru le bavla'i
      ##   .i ro panzi poi `choose` pu cipra ke'a cu se kancu
      ##   .i se ki'u bo le te kancu na cenba va'o lo nu le selcu'a pu selfa'i

  Chart = object
    ## lo mulcmi pe pa pagbu ge'u .e lo selcu'a poi selfa'i ca lo nu cuxna le tricu
    ##   .i ro selcmi cu stali va'o lo nu ro genvla poi lidne le selcmi ku'o .e le bavla'i genvla cu
    ##       stali to `fillSets` toi
    terminals: seq[Terminal]  ## lo genvla poi le selcmi cu tcidu ke'a
    is_everywhere: bool  ## le tadji pe le romoi nu tisna to `fillSets` toi
    is_ending: bool  ## lo fanmo be lo nenri selci'a po'o cu jdice lo selcu'a to `weight` toi
    sets: seq[seq[Item]]  ## le selcmi pe `Earley`
    firsts: seq[int]  ## le pamoi cmima poi denpa ro jvasni ne'i ro selcmi
    lasts: seq[int]  ## le romoi cmima poi denpa ro jvasni ne'i le selcmi poi ca'o se tisna
    nexts: seq[seq[int]]  ## le bavla'i cmima poi denpa le jvasni pe ro cmima ne'i ro selcmi
    predicted: seq[int]  ## lo selcmi poi le jvasni pu se kanpe ne'i ke'a
    columns: seq[Column]  ## lo basyjva poi mulno ne'i ro selcmi to `fillCompletions` toi
    ends: Table[KeyChart, seq[int]]
      ## lo stuzi poi pa jvasni cu ka'e fanmo bu'u ke'a va'o lo nu krasi bu'u pa stuzi ku'o ja'i lo
      ##     zenba
      ##   .i ro liste cu se zbasu ca lo pamoi nu `bounds` cu nitcu le liste
      ##   .i se ki'u bo no liste cu se zbasu tezu'e lo cafne selci'a
      ##   .i ro liste cu canci ca lo nu lo cnino selcmi cu se jmina
    choices: seq[Choice]
      ## ro selcu'a to `Column.choices` toi
      ##   .i lo selku'e poi ca'o selcu'a cu ponse `CHOICE_OPEN`
      ##   .i se ki'u bo pa jvasni poi xruti vo'a cu na selcu'a re roi
      ##   .i le liste cu kunti ca lo nu `traces` cu kunti
    bounds: seq[int]  ## lo fanmo be ro panzi be ro selcu'a to `Choice.bounds` toi
    picks: seq[int]
      ## lo selcu'a be ro panzi be ro selcu'a ta'i lo stuna'u ne'i `choices`
      ##   .i lo genvla .e lo kutpoi cu ponse `CHOICE_NONE`
      ##   .i se ki'u bo `addNodes` cu sisku no ckiku
    partials: seq[Partial]
      ## lo na'e mulno selcu'a pe ro nu `choose` cuxna kei poi ca'o fasnu
      ##   .i ro nu `choose` cuxna cu ba vimcu lo selcu'a pe vo'a
      ##   .i se ki'u bo no nu `choose` cuxna cu cpacu lo ninstu
    traces: seq[Trace]
      ## lo porsi pe ro selcu'a to `Choice.trace` toi
      ##   .i ro porsi cu stali ca lo nu `choices` cu vasru lo selcu'a pe su'o pu nu tcidu
      ##   .i se ki'u bo ro nu tcidu cu jmina lo porsi gi'e vimcu no da
      ##   .i ba bo le liste cu kunti ca lo nu ro selcmi cu cnino kei .a lo nu le liste cu vasru
      ##       za'u `TRACES_MOST`
    deep: Option[int]
      ## lo krasi be le pamoi jvasni poi dukse fi `DEPTH_MOST`
      ##   .i ca lo nu `deep` cu na kunti kei `choices` cu vasru lo selcu'a poi na mulno

  PartKept = object
    ## lo jalge be lo nu tcidu pa porsi be lo genvla be'o poi vasru no nenri selci'a to `readKept`
    ##     toi
    key: KeyText  ## le genvla ta'i pa lerpoi poi ro lerfu be ke'a cu sinxa pa genvla
    tree: Node
      ## le tricu
      ##   .i ne'i le tricu le stuna'u pe le pamoi genvla cu du li 0
      ##   .i kunti va'o lo nu le gerna cu to'e curmi
    reading: ReadingGrammar  ## le jalge secau le tricu
    islands: seq[Node]
      ## ro ricpau be le srejge be'o .e ro genvla poi zvati lo jbini be le ricpau to
      ##     `addRemains` toi
      ##   .i le liste cu kunti va'o lo nu le gerna cu curmi .a lo nu no srejge cu nitcu ri
    turn: int  ## le namcu pe le romoi nu tcidu poi pilno le jalge

  PartsKept = object
    ## lo jalge poi le genturfa'i cu ralte ke'a
    ##   .i ro jalge cu ckini lo genvla po'o
    ##   .i se ki'u bo no nu galfi le selci'a cu spofu pa jalge
    parts: seq[PartKept]
    places: Table[KeyText, int]  ## le stuna'u pe ro jalge ne'i `parts`
    turn: int  ## le namcu pe le ca nu tcidu
    count_terminals: int  ## lo te kancu be lo genvla pe ro jalge
    count_stayed: int  ## lo te kancu be lo genvla pe ro jalge ba le romoi nu `sweep` cu vimcu

  ChartsKept* = object
    ## lo mulcmi pe le romoi pagbu poi se tcidu
    ##   .i ro selcmi pe le mulcmi cu stali va'o lo nu ro genvla poi lidne le selcmi ku'o .e le
    ##       bavla'i genvla cu stali to `fillSets` toi
    ##   .i se ki'u bo lo tcidu be lo mivyselci'a cu tisna po'o le selcmi poi lidne le pamoi genvla
    ##       poi cenba ku'o .e lo selcmi poi se lidne le genvla
    ##   .i `ReaderLive` pe `live.nim` cu ralte le mulcmi gi'e benji le mulcmi fi `readParts` pe
    ##       `prose.nim`
    whole: Chart  ## le mulcmi pe `readWhole`
    everywhere: Chart  ## le mulcmi pe `addIslands`
    nested: Chart  ## le mulcmi pe `readKept`
    ending: Chart  ## le mulcmi pe `readKept` noi facki lo fanmo be lo nenri selci'a
    parts: PartsKept  ## le jalge pe `readKept`
    is_bare: bool  ## no srejge cu se zbasu ki'u lo nu no da tcidu ri to `readTree` toi


func `==`(a, b: KeyChart): bool {.borrow.}
  ## jdice lo du'u xu kau `a` du `b`


func compareKeys(a, b: KeyChart): int = cmp(int(a), int(b))
  ## karbi lo re ckiku ja'i lo jvasni .e ba bo lo krasi


func hash(key: KeyChart): Hash =
  ## dunda le namcu poi `Table` .e `HashSet` cu pilno ke'a ki'u `key`
  ##   .i ne'i `C` le namcu cu mixre ro lerfu pe `key`
  ##   .i ki'u bo le cnita lerfu pe `key` cu ka'e vasru le krasi po'o
  ##   .i se ki'u bo le nu sisku cu clani va'o lo nu le namcu cu du `key`
  ##   .i ne'i `JavaScript` le namcu cu du `key` ki'u lo nu lo nu mixre cu zbasu lo namcu pe
  ##       `BigInt`
  when defined(js): Hash(key) else: hash(int(key))


func keySeen(production, dot, origin, count_terminals: int): KeyChart {.inline.} =
  ## lo namcu poi sinxa pa cmima pe `seen` ne'i pa selcmi pe pa pagbu
  ##   .i `count_terminals` cu te kancu lo genvla pe le pagbu
  ##   .i pa namcu po'o cu sinxa pa cmima
  KeyChart((production * WIDTH_BODY + dot) * (count_terminals + 1) + origin)


func clearChoices(chart: var Chart) =
  ## vimcu ro selcu'a .e ro porsi pe lo selcu'a gi'e ralte lo stodi po'o
  for column in chart.columns.mitems:
    for choice in column.choices.mitems: choice = CHOICE_NONE
  chart.traces.setLen(TRACE_TERMINAL + 1)
  chart.traces[TRACE_TERMINAL] = (TRACE_EMPTY, TRACE_EMPTY, 0, 1)
  chart.choices.setLen(CHOICE_OPEN + 1)
  chart.bounds.setLen(0)
  chart.picks.setLen(0)
  chart.partials.setLen(0)


func initKeysSeen(): KeysSeen =
  ## zbasu lo cartu poi vasru no cmima
  KeysSeen(keys: newSeq[KeyChart](COUNT_SEEN), turns: newSeq[int](COUNT_SEEN), turn: 1)


func clear(seen: var KeysSeen) =
  ## vimcu ro cmima ta'i lo nu jmina li 1 `turn`
  inc seen.turn
  seen.count = 0


func containsOrIncl(seen: var KeysSeen, key: KeyChart): bool =
  ## jdice lo du'u xu kau `key` pu cmima gi'e jmina `key`
  ##   .i le te kancu be lo stuzi cu tenfa li 2 gi'e zmadu lo pilji be li 2 bei lo te kancu be lo
  ##       cmima
  ##   .i se ki'u bo ro nu sisku cu fanmo bu'u lo kunti stuzi
  let mask = seen.keys.high
  var slot = int(hash(key)) and mask
  while seen.turns[slot] == seen.turn:
    if seen.keys[slot] == key: return true
    slot = (slot + 1) and mask
  (seen.keys[slot], seen.turns[slot]) = (key, seen.turn)
  inc seen.count
  if 2 * seen.count < seen.keys.len: return false

  # punji ro cmima lo cartu poi barda fi li 2
  #   .i `move` pe ro pagbu cu fukpi no da ne'i `JavaScript`
  let
    keys = move(seen.keys)
    turns = move(seen.turns)
  seen.keys = newSeq[KeyChart](2 * keys.len)
  seen.turns = newSeq[int](2 * keys.len)
  seen.count = 0
  for k in 0 ..< keys.len:
    if turns[k] == seen.turn: discard seen.containsOrIncl(keys[k])
  false


func clearSet(chart: var Chart, i: int) =
  ## vimcu ro cmima be le selcmi pe `i` gi'e ralte le ninstu
  chart.sets[i].setLen(0)
  chart.nexts[i].setLen(0)
  for head in 0 ..< COUNT_HEADS: chart.firsts[i * COUNT_HEADS + head] = 0


func fillSet(chart: var Chart, seen: var KeysSeen, i: int, is_open: bool) =
  ## tisna le selcmi pe `i` pe `Earley` noi kunti
  ##   .i le selcmi cu vasru lo cmima poi su'o cumtricu cu klama ke'a ba lo nu tcidu lo genvla noi
  ##       lo te kancu be ke'a cu du `i`
  ##   .i ca lo nu kanpe pa jvasni poi ka'e binxo lo kutpoi kei le cmima cu pagre le jvasni
  ##   .i `Aycock` .e `Horspool` pilno le vi tadji
  ##
  ## ni'o le selcmi cu vasru po'o lo cmima poi le bavla'i genvla cu curmi lo nu ke'a ranji to
  ##     `isLeading` toi
  ##   .i ki'u bo ro drata cmima cu klama no bavla'i selcmi gi'e mulgau no jvasni
  ##   .i se ki'u bo `22%` lo cmima pe `TEXT_ARTICLE` .e `17%` lo cmima pe `EXAMPLES_CLL` cu stali
  ##       to de'i `2026-12-26` toi
  ##   .i lo drata cmima cu rinka no cmima poi stali
  ##   .i se ki'u bo le porsi be lo cmima poi stali cu stali to `test_grammar.nim` toi
  ##   .i lo kunti basyjva poi mulno cu na cmima ki'u lo nu `LUT_EMPTY_BY_HEAD` cu dunda le selcu'a
  ##   .i va'o lo nu `is_open` jetnu kei ro cmima cu stali
  ##   .i `refusal` cu nitcu la'e di'u ki'u lo nu ri cusku ro genvla poi ka'e se tcidu
  ##
  ## ni'o so'a lo temci pe lo nu tcidu cu zvati le fancu
  ##   .i ro selcmi cu fendi lo cmima be vo'a ja'i lo jvasni poi le cmima cu denpa ke'a
  ##   .i se ki'u bo ca lo nu pa jvasni cu mulno kei le fancu cu tcidu lo cmima po'o poi denpa le
  ##       jvasni
  ##   .i ro selcmi cu kanpe ro jvasni pa roi
  ##
  ## ni'o lo cmima poi denpa pa jvasni ne'i pa selcmi cu porsi ta'i lo nu ro le cmima cu jarco le
  ##     bavla'i to `firsts` .e `lasts` .e `nexts` toi
  ##   .i lo namcu poi sinxa ro cmima cu zmadu le stuna'u pe le cmima ne'i le selcmi fo li 1
  ##   .i se ki'u bo li 0 cu sinxa lo nu no cmima cu zasti
  ##   .i le porsi cu jmina lo cmima ja'i le porsi pe lo nu jmina
  ##
  ## ni'o `predicted` cu rinka lo nu ro jvasni cu se kanpe pa roi ne'i ro selcmi
  ##   .i se ki'u bo ro cmima pe lo nu kanpe cu frica
  ##   .i ro cmima pe lo nu tcidu lo genvla cu frica ki'u lo nu ro cmima pe le pu selcmi cu frica
  ##   .i lo cmima pe lo nu tcidu lo genvla cu frica ro cmima poi pagre lo jvasni
  ##   .i se ki'u bo `seen` cu ralte lo cmima po'o poi pagre lo jvasni ne'i le ca selcmi
  ##   .i ro selcmi cu vasru lo cmima ja'i le porsi pe lo nu jmina
  ##   .i `refusal` cu pilno le porsi ca lo nu cuxna
  ##
  ## ni'o lo porsi be lo sinxa pe lo basyjva cu selcme pa `template`
  ##   .i `let` na selpli ki'u lo nu `let` fukpi le porsi ca ro cmima ne'i `JavaScript`
  ##   .i lo na'e zmiku cipra cu tcidu lo samtci pe `C` .e `JavaScript`
  ##   .i lo cmima cu vasru ci namcu gi'e selfu'i ta'i lo nu fukpi le ci namcu
  let
    is_last = i == chart.terminals.len  # no genvla cu bavla'i
    terminal = (if is_last: -1 else: int(chart.terminals[i]))
    place = (if is_last: 0 else: terminal div BITS_PLACE)
    mask = (if is_last: 0 else: 1 shl (terminal mod BITS_PLACE))

  func isLeading(production, dot, origin: int): bool =
    ## jdice lo du'u xu kau le bavla'i genvla cu curmi lo nu le cmima cu ranji
    ##   .i le genvla ka'e cfari le rebla be le basyjva
    ##   .i ja le rebla cu ka'e binxo lo kutpoi gi'e se lidne lo genvla poi le cmima pu tcidu
    template body: untyped = GRAMMAR_EBNF.productions[production].body
      ## sinxa le porsi be lo sinxa pe le basyjva pe le cmima
    for k in dot ..< body.len:
      if body[k].is_terminal: return body[k].code == terminal
      if (GRAMMAR_EBNF.starts[body[k].code][place] and mask) != 0: return true
      if not GRAMMAR_EBNF.nullable[body[k].code]: return false
    origin < i

  template add(production_added, dot_added, origin_added: int) =
    ## jmina le cmima le selcmi
    ##   .i le selcmi cu fendi le cmima ja'i le jvasni poi le cmima cu denpa ke'a
    let (production, dot, origin) = (production_added, dot_added, origin_added)
    template bodyAdded: untyped = GRAMMAR_EBNF.productions[production].body
      ## sinxa le porsi be lo sinxa pe le basyjva pe le selmincmi
    chart.sets[i].add (production, dot, origin)
    chart.nexts[i].add 0
    if dot < bodyAdded.len and not bodyAdded[dot].is_terminal:
      let slot = i * COUNT_HEADS + bodyAdded[dot].code
      if chart.firsts[slot] == 0: chart.firsts[slot] = chart.sets[i].len
      else: chart.nexts[i][chart.lasts[bodyAdded[dot].code] - 1] = chart.sets[i].len
      chart.lasts[bodyAdded[dot].code] = chart.sets[i].len

  template advance(production_moved, dot_moved, origin_moved: int) =
    ## jmina le cmima poi pagre lo jvasni va'o lo nu le cmima cu ranji gi'e na pu cmima
    let (production, dot, origin) = (production_moved, dot_moved, origin_moved)
    if (is_open or isLeading(production, dot, origin)) and
        not seen.containsOrIncl(keySeen(production, dot, origin, chart.terminals.len)):
      add(production, dot, origin)

  template predict(head_predicted: int) =
    ## jmina lo basyjva be le jvasni be'o poi ranji
    let head = head_predicted
    if chart.predicted[head] != i:
      chart.predicted[head] = i
      for p in GRAMMAR_EBNF.heads[head]:
        if is_open or (GRAMMAR_EBNF.productions[p].starts[place] and mask) != 0: add(p, 0, i)

  # jmina lo cmima poi pagre le genvla poi lidne le selcmi
  #   .i ro le cmima cu stali ji'a va'o lo nu le bavla'i genvla cu fanta lo nu ranji
  #   .i ki'u bo lo kunti selcmi cu sinxa lo nu no cumtricu cu tcidu le genvla
  seen.clear
  if i == 0: predict(GRAMMAR_EBNF.start)
  else:
    for k in 0 ..< chart.sets[i - 1].len:
      let (production, dot, origin) = (
        chart.sets[i - 1][k].production, chart.sets[i - 1][k].dot, chart.sets[i - 1][k].origin
      )
      template body: untyped = GRAMMAR_EBNF.productions[production].body
        ## sinxa le porsi be lo sinxa pe le basyjva pe le cmima
      let is_scanned = dot < body.len and body[dot].is_terminal and
        body[dot].code == int(chart.terminals[i - 1])
      if is_scanned: add(production, dot + 1, origin)
  if chart.is_everywhere:
    for head in 0 ..< COUNT_HEADS:
      if GRAMMAR_EBNF.numbers[head].isSome: predict(head)

  # tcidu ro cmima pa roi
  #   .i `seen` .e le liste be lo cmima cu zenba ta'i lo cmima po'o
  #   .i lo temci pe ro nu mulno cu zensmi lo klani be le porsi poi le nu mulno cu tcidu ke'a
  let hold = chart.terminals.holdAt(i)
  var k = 0
  while k < chart.sets[i].len:
    # le ci namcu pe le cmima cu se tcidu ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
    #   .i `chart.sets[i]` ka'e zenba ca lo nu le cmima cu se tcidu
    let (production, dot, origin) = (
      chart.sets[i][k].production, chart.sets[i][k].dot, chart.sets[i][k].origin
    )
    template body: untyped = GRAMMAR_EBNF.productions[production].body
      ## sinxa le porsi be lo sinxa pe le basyjva pe le cmima
    inc k

    # le cmima cu mulno
    #   .i ro cmima poi denpa le jvasni pe le vi cmima cu klama le bavla'i sinxa
    #   .i va'o lo nu le vi cmima cu binxo lo kutpoi kei no cmima cu klama
    #   .i ki'u bo ro cmima poi denpa cu pagre le jvasni ca lo nu kanpe
    if dot == body.len:
      let head = GRAMMAR_EBNF.productions[production].head
      if origin == i or head.isHeld(hold): continue
      var at = chart.firsts[origin * COUNT_HEADS + head]
      while at != 0:
        template waiter: untyped = chart.sets[origin][at - 1]
          ## sinxa le cmima poi denpa le jvasni
        advance(waiter.production, waiter.dot + 1, waiter.origin)
        at = chart.nexts[origin][at - 1]
      continue

    # kanpe lo jvasni
    if body[dot].is_terminal: continue
    predict(body[dot].code)
    if GRAMMAR_EBNF.nullable[body[dot].code] and not body[dot].code.isHeld(hold):
      advance(production, dot + 1, origin)


func fillSets(chart: var Chart, terminals: openArray[Terminal], is_everywhere: bool): int =
  ## tisna lo selcmi pe `Earley` gi'e dunda lo te kancu be lo selcmi poi le fancu cu tisna ke'a to
  ##     `fillSet` toi
  ##   .i le fancu cu selpli pa roi ro selci'a
  ##
  ## ni'o `is_everywhere` rinka lo nu ro selcmi cu kanpe ji'a ro javni poi selcme
  ##   .i se ki'u bo le mulcmi cu vasru ro selku'e poi su'o javni poi selcme cu kuspe ke'a
  ##   .i lo du'u le selci'a cu na'e mapti lo javni bu'u ma kau pu le selku'e cu na vajni to
  ##       `addIslands` toi
  ##
  ## ni'o le fancu cu ralte ro selcmi pe `chart` poi ro genvla poi lidne ke'a ku'o .e le bavla'i
  ##     genvla cu mintu lo genvla pe `terminals`
  ##   .i ki'u bo ro selcmi cu nitcu lo genvla po'o poi lidne ke'a ku'o .e le bavla'i genvla to
  ##       `fillSet` toi
  ##   .i ba bo le fancu cu tisna ro selcmi poi se lidne ri
  ##   .i ji'a le fancu cu vimcu ro cmima pe `columns` poi le selcmi pe ke'a cu cnino
  ##   .i va'o lo nu `is_everywhere` cu cenba kei le fancu cu tisna ro selcmi
  ##
  ## ni'o pa namcu po'o cu sinxa pa cmima ne'i `KeysSeen` gi'e selzba sepi'o lo nu pilji
  ##   .i ki'u bo `shl` cu katna lo namcu ne'i `JavaScript`
  ##
  ## ni'o lo temci pe lo nu karbi lo genvla cu zensmi lo te kancu be lo genvla poi stali
  ##   .i ro liste cu ralte lo ninstu be vo'a va'o lo nu le mulcmi cu cmalu binxo
  doAssert terminals.len < WIDTH_KEY, "le te kancu be lo genvla pe le pagbu cu bilga lo ka mleca " &
      "`WIDTH_KEY`"
  let is_kept = chart.sets.len > 0 and chart.is_everywhere == is_everywhere
  var same = 0  # lo te kancu be lo genvla poi stali
  if is_kept:
    let most = min(chart.terminals.len, terminals.len)
    while same < most and chart.terminals[same] == terminals[same]: inc same
  let
    is_same = is_kept and same == terminals.len and chart.sets.len == same + 1
    first = same + ord(is_same)  # le pamoi selcmi poi le fancu cu tisna ke'a
  result = terminals.len + 1 - first

  # vimcu ro datni poi ckini lo selcmi poi cnino
  chart.is_everywhere = is_everywhere
  chart.sets.setLen(terminals.len + 1)
  chart.nexts.setLen(terminals.len + 1)
  chart.firsts.setLen((terminals.len + 1) * COUNT_HEADS)
  chart.lasts.setLen(COUNT_HEADS)
  chart.columns.setLen(min(chart.columns.len, first))
  if first == 0 or chart.traces.len > TRACES_MOST: chart.clearChoices
  chart.terminals.setLen(same)
  for i in same ..< terminals.len: chart.terminals.add terminals[i]
  if chart.predicted.len == 0: chart.predicted = newSeqWith(COUNT_HEADS, -1)
  for head in 0 ..< COUNT_HEADS:
    if chart.predicted[head] >= first: chart.predicted[head] = -1
  for i in first .. terminals.len: chart.clearSet(i)

  # tisna ro selcmi poi cnino
  #   .i va'o lo nu no cmima cu tcidu le genvla kei ro bavla'i selcmi cu kunti
  var seen = initKeysSeen()  # lo cmima poi pagre lo jvasni ne'i le ca selcmi
  for i in first .. terminals.len:
    if i > 0 and chart.sets[i - 1].len == 0 and not is_everywhere: break
    chart.fillSet(seen, i, is_open = false)


func openLast(chart: var Chart) =
  ## tisna le romoi selcmi poi na kunti ku'o lo mulno selcmi ta'i lo nu `is_open` jetnu
  ##   .i `refusal` cu cusku lo genvla .e lo javni vu'o pe ro cmima be le selcmi
  ##   .i ba bo le selcmi cu na mapti `fillSets`
  ##   .i `terminals` cu fanmo pu le selcmi
  ##   .i se ki'u bo `terminals` cu mleca `sets` lo ka clani
  ##   .i la'e di'u cu rinka lo nu `fillSets` cu ba tisna le selcmi
  var last = chart.sets.high
  while last > 0 and chart.sets[last].len == 0: dec last
  chart.clearSet(last)
  for head in 0 ..< COUNT_HEADS:
    if chart.predicted[head] == last: chart.predicted[head] = -1
  var seen = initKeysSeen()
  chart.fillSet(seen, last, is_open = true)
  chart.terminals.setLen(last)


func toRule(head: int): tuple[name: string, number: int] =
  ## dunda lo cmene .e lo namcu vu'o pe le javni pe le jvasni mu'u `sumti-6` .e li 97
  ##   .i lo djujva cu cpacu le cmene .e le namcu vu'o pe le javni poi vasru le djujva
  let name = GRAMMAR_EBNF.names[head]
  for i, other in GRAMMAR_EBNF.names:
    let number = GRAMMAR_EBNF.numbers[i]
    if other == name and number.isSome: return (name, number.get)
  doAssert false, "lo djujva cu bilga lo ka se cmene le cmene be lo javni poi vasru le djujva .i " &
      "ku'i `" & name & "`"


func ruleNamed(head: int): string =
  ## dunda lo cmene .e lo namcu vu'o pe le javni pe le jvasni ta'i pa lerpoi mu'u `sumti-6 97`
  ##   .i lo djujva cu cpacu le cmene .e le namcu vu'o pe le javni poi vasru le djujva
  let rule = head.toRule
  rule.name & " " & $rule.number


func refusal(sets: openArray[seq[Item]]): ReadingGrammar =
  ## to'e curmi bu'u le romoi se cmima poi su'o cumtricu cu klama ke'a
  ##   .i cusku le javni pe le cmima poi zvati le selcmi gi'e denpa gi'e pu tcidu pa genvla gi'e
  ##       romoi cfari
  ##   .i lo cmima poi cfari ne'i le selcmi cu tcidu no genvla gi'e cusku no javni
  ##   .i lo genvla poi le cmima pe le selcmi cu denpa ke'a du lo genvla poi su'o cumtricu cu tcidu
  ##       ke'a vi
  ##
  ## ni'o lo cmima poi pu tcidu su'o genvla gi'e denpa pa javni poi selcme cu cusku le javni
  ##   .i le krasi be le cmima poi traji lo ka cnino cu krasi le javni poi ca'o kalri
  ##   .i lo djujva cu na selcme gi'e se denpa no da ki'u lo nu le cmene be ri cu cmene lo drata
  ##       javni
  var last = sets.high
  while sets[last].len == 0: dec last
  var
    best = none(Item)
    expected: seq[Terminal]
    wanted: seq[string]
    opened = -1
  for item in sets[last]:
    template body: untyped = GRAMMAR_EBNF.productions[item.production].body
      ## sinxa le porsi be lo sinxa pe le basyjva pe le cmima
      ##   .i lo nu pilno `let` cu rinka lo nu fukpi le porsi
    let is_waiting = item.dot < body.len
    if is_waiting and body[item.dot].is_terminal:
      # no se ciska cu vasru lo drata genvla to `ADDITIONS` toi
      if body[item.dot].code <= int(TERMINAL_CMENE): expected.add Terminal(body[item.dot].code)
    elif is_waiting and item.origin < last and GRAMMAR_EBNF.numbers[body[item.dot].code].isSome:
      wanted.add GRAMMAR_EBNF.names[body[item.dot].code]
      opened = max(opened, item.origin)
    if is_waiting and item.origin < last and (best.isNone or item.origin >= best.get.origin):
      best = some(item)
  let head = if best.isSome: GRAMMAR_EBNF.productions[best.get.production].head
             else: GRAMMAR_EBNF.start
  expected = expected.sortedByIt(int(it)).deduplicate(isSorted = true)
  wanted = wanted.sorted.deduplicate(isSorted = true)
  ReadingGrammar(
    is_read: false, at: last, rule: head.ruleNamed, head: head, expected: expected,
    opened: (if opened < 0: last else: opened), wanted: wanted,
  )


func addShortest(terminals: var seq[Terminal], symbol: Symbol) =
  ## jmina lo mecraiporsi be lo genvla poi le sinxa ka'e binxo ke'a
  if symbol.is_terminal: terminals.add Terminal(symbol.code)
  else:
    for part in GRAMMAR_EBNF.productions[GRAMMAR_EBNF.shortest[symbol.code]].body:
      terminals.addShortest(part)


func addRests(terminals: var seq[Terminal], sets: openArray[seq[Item]]) =
  ## jmina lo genvla poi mulno gau le genvla poi lidne le stuzi poi ro cumtricu cu sisti bu'u ke'a
  ##   .i `openLast` pu tisna le romoi selcmi
  ##   .i le cmima poi romoi cfari cu se cuxna
  ##   .i va'o lo nu za'u pa cmima cu go'i kei le pamoi pe le go'i cu se cuxna
  ##   .i ki'u bo le pamoi cu nenri ro drata
  ##   .i se ki'u bo lo famvla poi sepli re namcu cu se ciska
  ##
  ## ni'o ba la'e di'u ro cmima poi denpa le jvasni pe le purci cu se cuxna
  ##   .i le pamoi cmima poi denpa na ka'e nenri le purci
  ##   .i ki'u bo `predict` cu jmina le nenri ba le cmima poi denpa ke'a
  ##   .i se ki'u bo le nu cuxna cu ba fanmo
  let start = Symbol(is_terminal: false, code: GRAMMAR_EBNF.start)
  var
    at = sets.high
    item: Item
    head = -1  # le jvasni pe le purci cmima
  while sets[at].len == 0: dec at
  let last = at
  if last == 0:  # no genvla cu lidne
    terminals.addShortest(start)
    return
  while true:
    var is_found = false
    for other in sets[at]:
      template body: untyped = GRAMMAR_EBNF.productions[other.production].body
        ## sinxa le porsi pe le basyjva
      if other.dot == body.len: continue
      if head < 0:
        if other.origin < last and (not is_found or other.origin > item.origin):
          (item, is_found) = (other, true)
      elif not body[other.dot].is_terminal and body[other.dot].code == head:
        (item, is_found) = ((other.production, other.dot + 1, other.origin), true)
        break
    doAssert is_found, "lo cmima cu bilga lo nu denpa lo jvasni"
    template production: untyped = GRAMMAR_EBNF.productions[item.production]
      ## sinxa le basyjva pe le cmima
    for k in item.dot ..< production.body.len: terminals.addShortest(production.body[k])
    (at, head) = (item.origin, production.head)
    if at == 0 and head == start.code: return


func keyCompleted(head, start: int): KeyChart =
  ## lo namcu poi sinxa lo jvasni .e lo kraselcmi ne'i pa `Column`
  ##   .i pa namcu po'o cu sinxa le re namcu
  ##   .i le namcu cu stali va'o lo nu lo selcmi cu zenba
  ##   .i `PROVENANCE.md` cu jarco le krinu .e le namcu
  KeyChart(head * WIDTH_KEY + start)


func rank(keys: openArray[KeyChart], key: KeyChart): int =
  ## dunda le stuna'u be le pamoi ckiku poi na mleca `key`
  ##   .i se to'e cuxna fa `lowerBound` noi ro nu karbi ne'i ke'a cu pilno pa `proc`
  var (low, high) = (0, keys.len)
  while low < high:
    let middle = (low + high) div 2
    if int(keys[middle]) < int(key): low = middle + 1 else: high = middle
  low


func isListed(column: Column, key: KeyChart): bool =
  ## jdice lo du'u xu kau pa basyjva pe `key` cu mulno ne'i le selcmi
  let at = column.keys.rank(key)
  at < column.keys.len and column.keys[at] == key


func fillCompletions(chart: var Chart) =
  ## liste lo basyjva poi mulno ne'i ro selcmi poi `columns` na pu liste ke'a
  ##   .i lo cmima cu se fendi ja'i le jvasni pu lo nu porsi ja'i le krasi
  ##   .i lo mulno cmima pe pa jvasni cu so'a roi klama ja'i lo jdika be lo krasi
  ##   .i ki'u bo lo tordu cu mulno pu lo clani
  ##   .i se ki'u bo le fancu cu tcidu le porsi ta'i lo nu xruti gi'e so'a roi na nitcu `sort`
  if chart.columns.len < chart.sets.len: chart.ends.clear  # lo cnino selcmi ka'e jmina lo fanmo
  var
    codes: seq[int]  # le krasi .e le stuna'u be le basyjva be'o pe ro cmima poi mulno
    previous: seq[int]  # le lidne cmima pe le mintu jvasni to li 0 sinxa no da toi
    lasts = newSeq[int](COUNT_HEADS)  # le romoi cmima pe ro jvasni
    sorted: seq[int]
  for i in chart.columns.len ..< chart.sets.len:
    let hold = chart.terminals.holdAt(i)

    # fendi ro cmima poi mulno ja'i le jvasni
    codes.setLen(0)
    previous.setLen(0)
    for k in 0 ..< chart.sets[i].len:
      template item: untyped = chart.sets[i][k]
        ## sinxa le cmima ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
      template production: untyped = GRAMMAR_EBNF.productions[item.production]
        ## sinxa le basyjva pe le cmima
      if item.dot != production.body.len or production.head.isHeld(hold): continue
      codes.add item.origin * RANKS + LUT_RANK_BY_PRODUCTION[item.production]
      previous.add lasts[production.head]
      lasts[production.head] = codes.len

    # porsi lo cmima pe ro jvasni gi'e zbasu pa ckiku ro krasi
    var column = Column()
    for head in 0 ..< COUNT_HEADS:
      var
        at = lasts[head]
        is_sorted = true
      if at == 0: continue
      lasts[head] = 0
      sorted.setLen(0)
      while at != 0:
        is_sorted = is_sorted and (sorted.len == 0 or sorted[sorted.high] < codes[at - 1])
        sorted.add codes[at - 1]
        at = previous[at - 1]
      if not is_sorted: sorted.sort
      for code in sorted:
        let key = keyCompleted(head, code div RANKS)
        if column.keys.len == 0 or column.keys[column.keys.high] != key:
          column.keys.add key
          column.masks.add 0
          column.choices.add CHOICE_NONE
        column.masks[column.masks.high] =
          column.masks[column.masks.high] or 1 shl (code mod RANKS)
    chart.columns.add move(column)


func unfold(pieces: var seq[int], trace: Trace) =
  ## jmina le pagbu be `trace` fi `pieces` noi le pamoi pagbu cu fanmo ke'a
  ##   .i lo namcu poi mleca li 0 cu sinxa lo te kancu be lo javni sinxa poi mulno
  if trace.closed > 0: pieces.add -trace.closed
  if trace.last != TRACE_EMPTY: pieces.add trace.last
  if trace.first != TRACE_EMPTY: pieces.add trace.first


func isFewer(traces: openArray[Trace], a, b: int): bool =
  ## jdice lo du'u xu kau `a` mleca `b` lo ka mulgau lo jvasni kei bu'u le pamoi stuzi poi `a` .e
  ##     `b` frica bu'u ke'a
  ##   .i ro le re porsi cu tcidu le mintu genvla
  ##   .i se ki'u bo bu'u le pamoi frica lo mleca cu tcidu pa genvla gi'a fanmo ca lo nu lo zmadu cu
  ##       mulgau
  ##
  ## ni'o lo pagbu poi le re porsi cu pilno ke'a bu'u pa stuzi cu se tcidu no roi
  ##   .i le barda porsi cu se fendi pu lo nu le cmalu porsi cu se fendi
  ##   .i se ki'u bo ro pagbu poi le re porsi cu pilno ke'a cu se facki
  ##   .i ku'i lo pagbu poi mintu gi'e pu se zbasu re roi cu se tcidu
  var (rest_a, rest_b) = (@[a], @[b])
  while rest_a.len > 0 and rest_b.len > 0:
    let (piece_a, piece_b) = (rest_a.pop, rest_b.pop)
    if piece_a == piece_b: continue
    if piece_a < 0 and piece_b < 0:  # lo jbini be le re te kancu cu stali
      if piece_a < piece_b: rest_a.add piece_a - piece_b else: rest_b.add piece_b - piece_a
      continue
    let (is_whole_a, is_whole_b) = (piece_a <= TRACE_TERMINAL, piece_b <= TRACE_TERMINAL)
    if is_whole_a and is_whole_b: return piece_b < 0  # lo re pagbu cu genvla jo'u te kancu
    if not is_whole_a and (is_whole_b or traces[piece_a].size >= traces[piece_b].size):
      rest_a.unfold(traces[piece_a])
    else: rest_a.add piece_a
    if not is_whole_b and (is_whole_a or traces[piece_b].size >= traces[piece_a].size):
      rest_b.unfold(traces[piece_b])
    else: rest_b.add piece_b
  rest_b.len > 0


func join(traces: var seq[Trace], first, last: int): int =
  ## zbasu pa porsi fi le porsi pe `first` ku ce'o le porsi pe `last` gi'e dunda le stuna'u be le
  ##     cnino
  if first == TRACE_EMPTY: return last
  traces.add (first, last, 0, traces[first].size + traces[last].size)
  traces.high


func close(traces: var seq[Trace], trace: int, count = 1): int =
  ## jmina lo nu pa javni sinxa cu mulno kei le fanmo be le porsi pe `trace` gi'e dunda le
  ##     stuna'u be le cnino
  ##   .i lo nu mulno cu rapli `count`
  ##   .i ro cmima be `Trace` cu se tcidu sepi'o le stuna'u ki'u lo nu `let` cu fukpi ri ne'i
  ##       `JavaScript`
  if count == 0: return trace
  if trace <= TRACE_TERMINAL: traces.add (trace, TRACE_EMPTY, count, traces[trace].size + count)
  else:
    traces.add (
      traces[trace].first, traces[trace].last, traces[trace].closed + count,
      traces[trace].size + count,
    )
  traces.high


func weight(chart: Chart, head, closed: int): int =
  ## dunda le te kancu be lo javni sinxa poi mulno ku'o poi `isFewer` cu karbi ke'a
  ##   .i `closed` cu te kancu ro javni sinxa poi mulno
  ##   .i va'o lo nu `chart.is_ending` jetnu kei lo selci'a po'o cu se kancu
  ##   .i se ki'u bo le selcu'a cu fanmo lo nenri selci'a bu'u le romoi stuzi poi cumki
  ##   .i ki'u bo lo mleca bu'u le pamoi frica cu jinga
  if not chart.is_ending: closed
  else: ord(head == GRAMMAR_EBNF.start or head == HEAD_TEXT_1)


func settle(partials: var seq[Partial], first: int, traces: openArray[Trace]) =
  ## vimcu ro na'e mulno selcu'a poi lo drata poi mintu fi lo fanmo ku'o cu mleca ke'a lo ka
  ##     mulgau lo jvasni
  ##   .i le fancu cu tcidu lo selcu'a po'o poi se lidne le selcu'a pe `first` gi'a du ri
  ##   .i va'o lo nu dunli kei le pamoi cu stali
  ##   .i ba bo le selcu'a cu porsi ja'i lo zenba fanmo
  if partials.len - first < 2: return
  var row: seq[Partial]
  for i in first ..< partials.len: row.add partials[i]
  row.sort(func (a, b: Partial): int = cmp(a.bound, b.bound))  # lo dunli cu stali
  partials.setLen(first)
  for partial in row:
    if partials.len == first or partials[partials.high].bound != partial.bound:
      partials.add partial
    elif traces.isFewer(partial.trace, partials[partials.high].trace):
      partials[partials.high] = partial


func isDerived(chart: Chart, symbol: Symbol, start, finish: int): bool =
  ## jdice lo du'u xu kau `chart` jarco lo nu `symbol` binxo le genvla pe `start ..< finish`
  ##   .i va'o lo nu `symbol` genvla kei `symbol` binxo pa gerna valsi po'o poi mintu `symbol`
  ##   .i va'o lo nu `symbol` jvasni kei `symbol` mulno bu'u le selku'e gi'a binxo lo kutpoi va'o lo
  ##       nu le selku'e cu kunti
  if symbol.is_terminal:
    return finish == start + 1 and int(chart.terminals[start]) == symbol.code
  if start == finish: GRAMMAR_EBNF.nullable[symbol.code]
  else: chart.columns[finish].isListed(keyCompleted(symbol.code, start))


func fillEnds(chart: var Chart, symbol: Symbol, start: int) =
  ## jmina lo liste be ro stuzi poi `symbol` krasi bu'u `start` gi'e ka'e fanmo bu'u ke'a ku'o fi
  ##     `chart.ends`
  ##   .i va'o lo nu le liste pu zasti kei le fancu cu jmina no da
  let key = keyCompleted(symbol.code, start)
  if key in chart.ends: return
  chart.ends[key] =
    toSeq(start ..< chart.columns.len).filterIt(chart.isDerived(symbol, start, it))


func walk(chart: var Chart, body: seq[Symbol], k, low, high, finish: int): Walk =
  ## cuxna le liste poi `bounds` ba litru
  ##   .i va'o lo nu le romoi sinxa cu bavla'i `k` kei ro stuzi cu krasi le romoi sinxa poi fanmo
  ##       bu'u `finish`
  ##   .i se ki'u bo le genturfa'i na cipra ro stuzi pe lo clani selku'e
  ##
  ## ni'o va'o lo nu lo te kancu be lo krasi be le romoi sinxa cu zmadu `KEYS_WALKED` kei le fancu
  ##     cu cuxna le tordu pe le re liste
  ##   .i pa liste cu vasru lo krasi be le romoi sinxa
  ##   .i le drata cu vasru lo fanmo be le sinxa pe `k`
  ##   .i ca lo nu `to` cu ca'o kalri kei le romoi sinxa pe le javni po'u `text` cu ka'e krasi bu'u
  ##       ro jufra
  ##   .i le sinxa poi lidne cu fanmo bu'u so'u stuzi po'o
  ##
  ## ni'o le fancu na pagbu `bounds` ki'u lo nu `for` cu setca le mulno `bounds` fi `choose`
  ##   .i ki'u bo `choose` cu pilno vo'a gi'e nitcu lo cmalu kumfa ne'i le sorcu to `DEPTH_MOST` toi
  template last: untyped = body[body.high]
    ## sinxa le romoi sinxa ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
  template write(source_new: SourceBounds, first_new, stop_new, count_new: int) =
    ## punji ro datnypau ki'u lo nu lo nu dunda pa `tuple` cu fukpi ri ne'i `JavaScript`
    result.source = source_new
    result.first = first_new
    result.stop = stop_new
    result.count = count_new
  if k != body.high - 1:
    write(Places, high + 1, low, 0)
    return
  if last.is_terminal:
    let is_derived = low < finish and finish <= high + 1 and
      chart.isDerived(last, finish - 1, finish)
    if is_derived: write(Places, finish, finish - 1, 0)
    return
  template keys: untyped = chart.columns[finish].keys
    ## sinxa lo ckiku pe le selcmi ki'u lo nu `let` cu fukpi ri
  let
    count = keys.rank(KeyChart(int(keyCompleted(last.code, high)) + 1))
    stop = keys.rank(keyCompleted(last.code, low))
    # lo kutpoi ka'e krasi bu'u `finish` gi'e claxu lo ckiku
    is_missing = high == finish and GRAMMAR_EBNF.nullable[last.code] and
      (count == stop or keys[count - 1] != keyCompleted(last.code, finish))
    at = count + ord(is_missing)
  if at - stop > KEYS_WALKED:
    chart.fillEnds(body[k], low)
    let count_ends = chart.ends[keyCompleted(body[k].code, low)].upperBound(high)
    if count_ends < at - stop:
      write(Ends, count_ends, 0, 0)
      return
  write(Starts, at, stop, count)


func bound(chart: Chart, walk: Walk, body: seq[Symbol], k, low, finish, at: int): int =
  ## dunda le stuzi poi `at` cu sinxa ke'a ne'i le liste pe `walk`
  case walk.source
  of Places: at
  of Starts:
    if at == walk.count: finish
    else: int(chart.columns[finish].keys[at]) - int(keyCompleted(body[body.high].code, 0))
  of Ends: chart.ends[keyCompleted(body[k].code, low)][at]


iterator bounds(chart: var Chart, body: seq[Symbol], k, low, high, finish: int): int =
  ## dunda ja'i lo jdika lo stuzi poi zvati `low .. high` zi'e poi cumki fa lo nu le sinxa pe `k` cu
  ##     fanmo bu'u ke'a
  ##   .i `walk` cu jdice lo du'u le fancu cu litru ma kau
  let walk = chart.walk(body, k, low, high, finish)
  var at = walk.first
  while at > walk.stop:
    dec at
    let bound = chart.bound(walk, body, k, low, finish, at)
    if walk.source == Ends and not chart.isDerived(body[body.high], bound, finish): continue
    yield bound


func choiceAt(chart: Chart, key: KeyChart, finish: int): int =
  ## dunda le stuna'u be le selcu'a pe `key` ne'i `chart.choices`
  ##   .i `key` cu mulno ne'i le selcmi pe `finish`
  chart.columns[finish].choices[chart.columns[finish].keys.rank(key)]


func listsShorter(chart: var Chart, head, start, finish: int): seq[int] =
  ## dunda ja'i lo zenba lo fanmo be ro cmalu liste poi le liste pe `start ..< finish` ka'e se zbasu
  ##     fi ke'a
  ##   .i lo liste poi pu selcu'a na se dunda
  ##   .i le fancu cu cfari bu'u `finish` gi'e cadzu ro liste poi lidne
  ##   .i se ki'u bo lo liste poi mulno ku'o poi no clani liste cu pilno ke'a na se dunda
  ##   .i mupli fa lo selci'a poi vasru lo'u .i ba bo le'u ba ro jufra
  ##   .i bu'u ro jufra pa cmalu liste cu mulno
  ##   .i ku'i le mulno liste cu vasru pa pagbu po'o poi se zbasu fi ro jufra
  let key = keyCompleted(head, start)
  var
    reached = @[finish]  # ja'i lo jdika
    k = 0
  while k < reached.len:
    let ending = reached[k]
    for p in GRAMMAR_EBNF.heads[head]:
      template body: untyped = GRAMMAR_EBNF.productions[p].body
        ## sinxa le porsi be lo sinxa pe le basyjva
      if body.len != 2 or body[0].is_terminal or body[0].code != head: continue
      for bound in chart.bounds(body, 0, start, ending, ending):
        if bound == ending or bound == start: continue
        if not chart.columns[bound].isListed(key): continue
        if chart.choiceAt(key, bound) != CHOICE_NONE: continue
        let at = reached.lowerBound(bound, func (a, b: int): int = cmp(b, a))
        if at == reached.len or reached[at] != bound: reached.insert(bound, at)
    inc k
  reached[1 .. ^1].reversed


func choose(chart: var Chart, head, start, finish: int, depth = 1): int =
  ## cuxna le cumtricu poi `head` binxo le genvla pe `start ..< finish` sepi'o ke'a zi'e poi mecrai
  ##     lo ka mulgau lo jvasni bu'u ro stuzi
  ##   .i le selku'e cu na kunti ki'u lo nu `LUT_EMPTY_BY_HEAD` cu dunda lo selcu'a be lo kutpoi
  ##   .i le se cuxna cu zvati `chart.choices`
  ##   .i le jalge cu stuna'u le se cuxna
  ##   .i se ki'u bo lo nu pilno le selcu'a cu fukpi no liste
  ##   .i le jalge cu du `CHOICE_NONE` va'o lo nu `head` na ka'e binxo le genvla
  ##   .i le jalge cu du `CHOICE_OPEN` va'o lo nu le selku'e ca'o selcu'a
  ##   .i le pamoi stuzi cu krasi lo nu cuxna
  ##   .i va'o lo nu dunli kei le pamoi basti javni cu jinga
  ##   .i ba bo lo sinxa poi zmadu lo ka clani cu jinga
  ##
  ## ni'o le selcu'a cu selra'e ba lo nu selfa'i
  ##   .i no sinxa cu troci lo nu kuspe lo genvla poi le sinxa poi se lidne cu nitcu ke'a
  ##   .i se ki'u bo lo panzi cu kuspe le mulselku'e va'o po'o lo nu ro datsni cu ka'e binxo lo
  ##       kutpoi
  ##   .i ro jvasni poi xruti vo'a sepi'o lo basyjva poi vasru pa sinxa po'o cu xruti vo'a sepi'o pa
  ##       basti javni po'o to `constructGrammar` toi
  ##   .i lo cumtricu poi xruti cu zmadu lo drata lo ka mulgau lo jvasni gi'e no roi selcu'a
  ##   .i se ki'u bo no selcu'a poi selra'e cu nitcu lo selku'e poi ca'o selcu'a
  ##
  ## ni'o le romoi sinxa pe le basyjva cu pilno le fanmo be le se kuspe po'o ta'i lo korbi
  ##   .i ki'u bo no datkoi cu rinka lo nu le basyjva cu kuspe le mulselku'e
  ##   .i lo temci pe ro datkoi pu zensmi lo pilji be lo klani be le selku'e be'o bei le klani ne'i
  ##       lo claselci'a
  ##
  ## ni'o le jvasni poi lidne le romoi sinxa cu pilno lo korbi po'o poi le romoi sinxa cu selfa'o le
  ##     fanmo be le selku'e va'o lo nu cfari bu'u ke'a
  ##   .i lo na'e mulno poi zvati lo datkoi cu no roi klama le fanmo
  ##   .i ro panzi poi no roi selpli pu selcu'a gi'e pu fukpi lo te kancu be lo javni sinxa poi
  ##       mulno
  ##   .i le te kancu pu clasmi le selku'e be le panzi
  ##   .i va'o lo nu pa kravla pu ca'o kalri kei le jdima pu zmadu le selci'a lo ka zenba to `#849`
  ##       toi
  ##
  ## ni'o `depth` cu te kancu lo jvasni poi vasru `head` ku'o .e `head`
  ##   .i va'o lo nu le te kancu cu dukse fi `DEPTH_MOST` kei le fancu cu tisna `chart.deep` gi'e
  ##       dunda `CHOICE_NONE`
  ##   .i lo selcu'a poi pu selfa'i cu cusku `height`
  ##   .i lo liste pe `RULES_PREFIXED` cu jmina no te kancu
  ##   .i se ki'u bo ro nu sitna cu nitcu ji'a su'e re nu pilno poi na se kancu
  ##   .i se ki'u bo le jalge na ckini lo du'u xu kau le selcu'a pu selfa'i
  ##
  ## ni'o ro na'e mulno selcu'a cu sinxa le selcu'a poi le romoi panzi cu se jmina ke'a to `Partial`
  ##     toi
  ##   .i se ki'u bo lo nu jmina pa panzi cu fukpi no fanmo be lo pu panzi
  ##   .i lo fanmo cu se liste ca po'o lo nu pa basyjva cu jinga
  ##   .i `partials` cu stuna'u `base` ca lo krasi .e lo fanmo be ro nu `choose` cuxna
  ##
  ## ni'o lo jvasni poi liste cu cuxna ro cmalu liste poi le liste ka'e se zbasu fi ke'a ku'o pu lo
  ##     nu cuxna le liste to `listsShorter` toi
  ##   .i ro cmalu liste cu cfari bu'u le krasi be le liste
  ##   .i se ki'u bo ro cmalu liste cu nitcu lo selcu'a po'o poi pu selfa'i
  ##   .i ba bo lo clani liste cu jmina no te kancu
  ##   .i pa tordu liste cu pilno vo'a to `SPAN_LISTED` toi
  let
    key = keyCompleted(head, start)
    at = chart.columns[finish].keys.rank(key)
  if at == chart.columns[finish].keys.len or chart.columns[finish].keys[at] != key: return
  template chosen: untyped = chart.columns[finish].choices[at]
    ## sinxa le stuna'u be le selcu'a pe le selku'e
  if chosen != CHOICE_NONE:
    if depth + chart.choices[chosen].height > DEPTH_MOST: chart.deep = some(start)
    return (if chart.deep.isNone: chosen else: CHOICE_NONE)
  if depth > DEPTH_MOST: chart.deep = some(start)
  if chart.deep.isSome: return

  # cuxna ro cmalu liste poi le clani liste ka'e se zbasu fi ke'a
  if GRAMMAR_EBNF.lists[head] and finish - start > SPAN_LISTED:
    for bound in chart.listsShorter(head, start, finish):
      discard chart.choose(head, start, bound, depth)

  # le selku'e cu ponse `CHOICE_OPEN` ca lo nu ca'o selcu'a
  #   .i pa jvasni cu ka'e xruti vo'a bu'u le selku'e
  #   .i se ki'u bo le selku'e poi ca'o selcu'a cu dunda no porsi
  chosen = CHOICE_OPEN
  let base = chart.partials.len
  var best = Choice(trace: TRACE_EMPTY)
  for rank, p in GRAMMAR_EBNF.heads[head]:
    if (chart.columns[finish].masks[at] and 1 shl rank) == 0: continue
    template production: untyped = GRAMMAR_EBNF.productions[p]
      ## sinxa le basyjva ki'u lo nu `let` cu fukpi ri
    template body: untyped = production.body
      ## sinxa le porsi be lo sinxa pe le basyjva

    # tcidu ro sinxa pe le basyjva pu lo bavla'i sinxa
    #   .i bu'u ro stuzi le na'e mulno poi mecrai lo ka mulgau lo jvasni vi cu selra'e
    #   .i ro sinxa cu curmi lo nu lo sinxa poi se lidne cu ponse lo bazgenvla
    #   .i ro sinxa cu ponse pa po'o selcu'a pe ro fanmo poi zasti to `settle` toi
    chart.partials.setLen(base)
    chart.partials.add (TRACE_EMPTY, start, CHOICE_NONE, base)
    var first = base  # le krasi be lo selcu'a pe le sinxa poi lidne
    for k in 0 ..< body.len:
      template symbol: untyped = body[k]
        ## sinxa le sinxa pe le basyjva ki'u lo nu `for` cu fukpi ri ne'i `JavaScript`
      let next = chart.partials.len
      for i in first ..< next:
        let m = chart.partials[i].bound
        if symbol.is_terminal:
          if m + 1 + production.rests[k + 1] <= finish and int(chart.terminals[m]) == symbol.code:
            let trace = chart.traces.join(chart.partials[i].trace, TRACE_TERMINAL)
            chart.partials.add (trace, m + 1, CHOICE_NONE, i)
          continue
        # le romoi sinxa cu selfa'o le fanmo be le selku'e
        let
          low = (if k == body.high: finish else: m)
          is_same = k == 0 and symbol.code == head and GRAMMAR_EBNF.lists[head]
          step = (if is_same or GRAMMAR_EBNF.prefixed[symbol.code]: 0 else: 1)
        for bound in chart.bounds(body, k, low, finish - production.rests[k + 1], finish):
          if bound == m:  # le sinxa cu binxo lo kutpoi
            if not GRAMMAR_EBNF.nullable[symbol.code]: continue
            template empty: untyped = LUT_EMPTY_BY_HEAD[symbol.code]
              ## sinxa le selcu'a be lo kutpoi
            if depth + step + empty.height > DEPTH_MOST:
              chart.deep = some(m)
              return
            best.height = max(best.height, empty.height + step)
            let trace = chart.traces.close(
              chart.partials[i].trace, chart.weight(symbol.code, empty.closed)
            )
            chart.partials.add (trace, bound, CHOICE_NONE, i)
            continue
          let choice = chart.choose(symbol.code, m, bound, depth + step)
          if chart.deep.isSome: return
          if choice == CHOICE_NONE: continue  # le sinxa na binxo le genvla
          best.height = max(best.height, chart.choices[choice].height + step)
          if chart.choices[choice].trace == TRACE_EMPTY: continue
          let trace = chart.traces.join(chart.partials[i].trace, chart.choices[choice].trace)
          chart.partials.add (trace, bound, choice, i)
      chart.partials.settle(next, chart.traces)
      first = next
      if first == chart.partials.len: break
    if first == chart.partials.len or chart.partials[chart.partials.high].bound != finish: continue

    # karbi le selcu'a poi kuspe le mulselku'e le selcu'a be lo pu basyjva
    let trace = chart.traces.close(  # `head` cu mulno
      chart.partials[chart.partials.high].trace, chart.weight(head, 1)
    )
    if best.trace != TRACE_EMPTY and not chart.traces.isFewer(trace, best.trace): continue
    (best.trace, best.production, best.bounds) = (trace, p, chart.bounds.len)
    chart.bounds.setLen(best.bounds + body.len)
    chart.picks.setLen(best.bounds + body.len)
    var i = chart.partials.high
    for k in countdown(body.high, 0):
      chart.bounds[best.bounds + k] = chart.partials[i].bound
      chart.picks[best.bounds + k] = chart.partials[i].pick
      i = chart.partials[i].previous
  chart.partials.setLen(base)
  chart.choices.add move(best)
  result = chart.choices.high
  chosen = result


func chooseTree(chart: var Chart, head, start, finish: int): bool =
  ## cuxna lo tricu pe `head` bu'u le selku'e gi'e tisna `chart.deep` va'o lo nu lo gensu'a cu dukse
  ##   .i lo selcu'a poi na mulno cu zvati `choices` ca lo nu dukse
  ##   .i se ki'u bo le fancu cu vimcu ro selcu'a gi'e rapli cuxna
  ##   .i ba bo `deep` cu dunda le mintu stuzi va'o lo nu lo selcu'a pu selfa'i
  ##   .i lo kunti selku'e cu nitcu no selcu'a to `LUT_EMPTY_BY_HEAD` toi
  chart.deep = none(int)  # lo mulcmi poi stali cu ka'e ralte le stuzi pe le pu nu tcidu
  if start == finish: return GRAMMAR_EBNF.nullable[head]
  let choice = chart.choose(head, start, finish)
  if chart.deep.isNone: return chart.choices[choice].trace != TRACE_EMPTY
  chart.clearChoices
  chart.deep = none(int)
  discard chart.choose(head, start, finish)
  chart.clearChoices


func addNodes(chart: Chart, head, choice, start: int, nodes: var seq[Node]) =
  ## jmina lo jgena pe le selcu'a pe `head` poi cfari bu'u `start` ku'o fi `nodes`
  ##   .i `choice` cu stuna'u le selcu'a
  ##   .i lo kutpoi cu ponse `CHOICE_NONE`
  ##   .i ro javni poi selcme cu jmina pa jgena poi vasru lo panzi be vo'a
  ##   .i ro djujva cu jmina lo jgena pe vo'a lo javni poi vasru le djujva
  ##
  ## ni'o lo jgena pe lo javni poi selcme cu zvati lo stuzi pe vo'a pu lo nu lo panzi be le jgena cu
  ##     tisna le jgena
  ##   .i se ki'u bo le nu zbasu cu fukpi no ricpau
  ##   .i di'u jetnu ji'a ne'i `JavaScript` noi `add` pe ke'a fukpi ro datni
  ##   .i lo temci pe lo nu fukpi bu'u ro jgena cu pu zensmi lo pilji be lo klani be le selci'a be'o
  ##       bei le klani
  ##   .i ki'u bo ro ju'agri cu rinka lo nu le javni pe li 4 cu punji pa jgena ne'i pa jgena to
  ##       `#849` toi
  template productionChosen(choice: int): int =
    ## dunda le basyjva pe le selcu'a
    if choice == CHOICE_NONE: LUT_EMPTY_BY_HEAD[head].production
    else: chart.choices[choice].production
  template addChildren(into: var seq[Node], choice, first: int) =
    ## jmina lo jgena pe ro sinxa poi `first` lidne ja du ke'a fi `into` ja'i le porsi
    let
      production = productionChosen(choice)
      base = chart.choices[choice].bounds
    template body: untyped = GRAMMAR_EBNF.productions[production].body
      ## sinxa le porsi be lo sinxa pe le basyjva
    template boundChild(k: int): int =
      ## dunda le fanmo be le sinxa pe `k`
      (if choice == CHOICE_NONE: start else: chart.bounds[base + k])
    var at = (if first == 0: start else: boundChild(first - 1))
    for k in first ..< body.len:
      if body[k].is_terminal: into.add Node(is_terminal: true, at: at)
      else:
        let pick = (if choice == CHOICE_NONE: CHOICE_NONE else: chart.picks[base + k])
        chart.addNodes(body[k].code, pick, at, into)
      at = boundChild(k)
  if GRAMMAR_EBNF.lists[head]:
    # tcidu ro cmalu liste pu lo nu jmina
    #   .i se ki'u bo lo clani liste cu pilno le fancu pa roi
    var chosen = @[choice]
    while true:
      let last = chosen[chosen.high]
      template body: untyped = GRAMMAR_EBNF.productions[productionChosen(last)].body
        ## sinxa le porsi be lo sinxa pe le basyjva pe le liste
      if body.len == 0 or body[0].is_terminal or body[0].code != head: break
      chosen.add chart.picks[chart.choices[last].bounds]
    for k in countdown(chosen.high, 0): addChildren(nodes, chosen[k], ord(k < chosen.high))
    return
  if GRAMMAR_EBNF.numbers[head].isNone:
    addChildren(nodes, choice, 0)
    return
  nodes.add Node(is_terminal: false, number: GRAMMAR_EBNF.numbers[head].get)
  addChildren(nodes[nodes.high].children, choice, 0)


func addTree(chart: Chart, head, start, finish: int, nodes: var seq[Node]) =
  ## jmina lo jgena pe le tricu poi `chooseTree` pu cuxna bu'u le selku'e ku'o fi `nodes`
  let choice =
    if start == finish: CHOICE_NONE else: chart.choiceAt(keyCompleted(head, start), finish)
  chart.addNodes(head, choice, start, nodes)


func take(into, source: var Node) {.used.} =  # selpli ne'i `prose.nim` .e `merge.nim`
  ## muvgau le jgena po'u `source` `into` noi kunti
  ##   .i le jgena cu sinxa lo javni
  ##   .i lo nu dunda pa jgena cu fukpi ro panzi be ri ne'i `JavaScript`
  into.number = source.number
  swap(into.children, source.children)
  if source.stop.isSome: into.stop = source.stop


func refusalDeep(at: int): ReadingGrammar =
  ## to'e curmi lo genvla pe `at` ki'u lo nu lo gensu'a poi selvau cu dukse
  ReadingGrammar(
    is_read: false, is_deep: true, at: at, rule: GRAMMAR_EBNF.start.ruleNamed,
    head: GRAMMAR_EBNF.start, opened: at,
  )


func isWhole(chart: Chart): bool =
  ## jdice lo du'u xu kau le gerna cu curmi ro genvla poi `fillSets` cu tcidu ke'a
  # le fancu poi tisna cu na jmina lo kunti basyjva poi mulno
  let last = chart.terminals.len
  if last == 0 and GRAMMAR_EBNF.nullable[GRAMMAR_EBNF.start]: return true
  for k in 0 ..< chart.sets[last].len:
    template item: untyped = chart.sets[last][k]
      ## sinxa le cmima ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
    template production: untyped = GRAMMAR_EBNF.productions[item.production]
      ## sinxa le basyjva pe le cmima
    if production.head == GRAMMAR_EBNF.start and item.origin == 0 and
        item.dot == production.body.len: return true


func refusalWhole(chart: var Chart, terminals: openArray[Terminal]): Option[ReadingGrammar] =
  ## dunda le srera pe lo genvla
  ##   .i va'o lo nu le gerna cu curmi kei no da cu se dunda
  ##   .i no tricu cu se zbasu
  discard chart.fillSets(terminals, is_everywhere = false)
  if chart.isWhole: return
  chart.openLast
  some(chart.sets.refusal)


func readWhole(
    chart: var Chart, terminals: openArray[Terminal], trees: var seq[Node]
): ReadingGrammar =
  ## tcidu lo genvla pe le selci'a ja'i le gerna pe `CLL 21.1` pa roi gi'e zbasu lo tricu pe lo
  ##     javni poi selcme
  ##   .i to'e curmi bu'u le stuzi poi ro cumtricu cu sisti bu'u ke'a
  ##   .i `chart` cu ralte ro selcmi poi stali to `fillSets` toi
  ##
  ## ni'o le tricu cu se jmina `trees`
  ##   .i se to'e cuxna fa lo nu le jalge cu vasru le tricu
  ##   .i ki'u bo lo tadji poi benji lo jalge be le vi tadji cu fukpi le mulno tricu ne'i
  ##       `JavaScript`
  discard chart.fillSets(terminals, is_everywhere = false)
  if not chart.isWhole:
    chart.openLast
    return chart.sets.refusal
  chart.fillCompletions
  let is_chosen = chart.chooseTree(GRAMMAR_EBNF.start, 0, terminals.len)
  if chart.deep.isSome: return chart.deep.get.refusalDeep
  doAssert is_chosen, "lo selci'a poi le gerna cu tcidu ke'a cu bilga lo ka ponse pa tricu"
  chart.addTree(GRAMMAR_EBNF.start, 0, terminals.len, trees)
  # le javni pe li 0 cu selcme
  #   .i se ki'u bo lo jgena cu pa mei
  #   .i `pop` cu fukpi le tricu ne'i `JavaScript`
  ReadingGrammar(is_read: true)



#[ ni'o ni'o ni'o lo nu tcidu ro pagbu ]#

const  # lo selma'o poi krasi gi'a fanmo gi'a jorne lo selci'a
  CLOSERS* = [Selmaho.Tuhu, Selmaho.Lihu, Selmaho.Toi]
    ## lo famvla pe ro kravla ja'i le porsi pe `OPENERS`
  JOINS = {Selmaho.Ja, Selmaho.Joi, Selmaho.Bihi, Selmaho.Gaho, Selmaho.Bo}
    ## lo selma'o poi se lidne `I` gi'e jorne lo jufra ta'i lo me `jek` me'u .a lo me `joik` me'u .a
    ##     `BO`
    ##   .i le selma'o cu ka'e se lidne lo cmavo be `NA` be'o .e lo cmavo be `SE` to le javni pe li
    ##       12 .e li 13 toi
  TAGS = GRAMMAR_EBNF.constructReached(GRAMMAR_EBNF.headNamed("stag"))
    ## lo selma'o pe lo tcita poi lidne `BO` ne'i `statement-2` to le javni pe li 13 .e `stag` toi
    ##   .i lo porsi be le selma'o be'o poi selfa'o `BO` jorne lo jufra
  NIHO = Selmaho.Niho.toTerminal  ## lo genvla be lo cmavo be `NIhO`
  MARK_AFTER = char.high  ## le romoi lerfu pe `KeyText` pe lo pagbu poi se tcidu ba lo jufra
  MARK_ENDS = pred(MARK_AFTER)
    ## le romoi lerfu pe `KeyText` pe lo genvla poi lo fanmo be lo nenri selci'a cu jdice le tricu
    ##     pe ke'a
  MARK_INNER = pred(MARK_ENDS)
    ## le romoi lerfu pe `KeyText` pe lo pagbu poi se tcidu fi lo jbini be zo tu'e bei zo tu'u
  MARK_ENTIRE = pred(MARK_INNER)
    ## le romoi lerfu pe `KeyText` pe lo genvla poi `solveEntire` cu tcidu ke'a ta'i `MARK_ENDS`
    ##   .i `solve` cu tcidu ji'a lo genvla poi dukse fi pa jimte pe `solveEntire`
    ##   .i se ki'u bo da'i pa sinxa be le re fancu cu rinka lo nu pa selci'a poi se tcidu za'u re'u
    ##       cu se spuda lo drata
  MARK_ALONE = '\0'  ## lo pagbu poi se tcidu ta'i lo nu sepli cu ponse no romoi lerfu
  RULE_TEXT = LUT_NUMBER_BY_RULE["text"]
    ## lo namcu pe le javni poi vasru lo se ciska ju'agri
  RULE_TEXT_1 = LUT_NUMBER_BY_RULE["text-1"]
  RULE_PARAGRAPHS = LUT_NUMBER_BY_RULE["paragraphs"]
  RULE_PARAGRAPH = LUT_NUMBER_BY_RULE["paragraph"]
  RULE_STATEMENT = LUT_NUMBER_BY_RULE["statement"]
  RULE_STATEMENT_3 = LUT_NUMBER_BY_RULE["statement-3"]
  RULE_FREE = LUT_NUMBER_BY_RULE["free"]
  RULES_HEAD = [
    LUT_NUMBER_BY_RULE["free"], LUT_NUMBER_BY_RULE["jek"], LUT_NUMBER_BY_RULE["joik"],
    LUT_NUMBER_BY_RULE["stag"],
  ]
    ## lo javni poi ka'e zvati lo jbini be lo ju'agri be'o .e lo cmavo be `I` .a lo cmavo be `NIhO`
    ##   .i le javni pe li 2 cu jdice


const  # lo jimte pe lo nu tcidu lo nenri selci'a
  TERMINALS_ENTIRE_MOST = 8 * NESTS_MOST
    ## lo jimte be lo te kancu be lo genvla poi `solveEntire` cu tcidu ke'a
    ##   .i pa lerfu poi se ciska cu ka'e rinka lo nu tcidu ro le genvla
    ##   .i ro nenri selci'a poi `NESTS_MOST` cu curmi ke'a cu ka'e vasru 8 genvla
  ITEMS_ENTIRE_MOST = 50_000
    ## lo jimte be lo te kancu be lo cmima be le mulcmi poi `solveEntire` cu cuxna pa tricu fi ke'a
    ##   .i lo nu cuxna fi 45973 cmima cu nitcu `62 ms` de'i `2027-01-01`
    ##   .i lo nu cuxna fi 185077 cmima cu nitcu `668 ms`
  TERMINALS_KEPT_MOST = 20_000
    ## lo mecraimteka'i be lo te kancu be lo genvla poi `PartsKept` cu ralte ke'a pu lo nu `sweep`
    ##     cu vimcu
    ##   .i pa genvla cu nitcu ji'i 20 jgena


static:
  doAssert int(TERMINAL_INNER) < int(MARK_ENTIRE),
    "lo lerfu cu bilga lo ka sinxa ro genvla to `KeyText` toi .i ku'i `" & $int(TERMINAL_INNER) &
    "` cu zmadu"


type Split = tuple[parts: seq[Slice[int]], inner: int]
  ## lo pagbu be lo selci'a be'o poi se tcidu ta'i lo nu sepli ku'o .e lo krasi be le selci'a pe zo
  ##     tu'e poi ca'o kalri
  ##   .i va'o lo drata le krasi cu du le fanmo


template itemLast[T](items: seq[T]): untyped = items[items.high]
  ## sinxa le romoi cmima be le liste
  ##   .i `[^1]` cu fukpi le cmima ne'i `JavaScript`


template walkChildren*(node: Node, k, child, body: untyped) =
  ## gunka `body` ro panzi pe `node`
  ##   .i `child` cu sinxa le panzi
  ##   .i `k` cu sinxa le stuna'u pe le panzi
  ##   .i `for child in node.children` cu fukpi ro panzi .e ro jgena poi zvati ne'i ri ne'i
  ##       `JavaScript` va'o lo nu le fancu cu ka'e galfi le jgena
  ##   .i se ki'u bo da'i pa nu pagre le tricu cu fukpi ro jgena ro mamta be ri
  for k in 0 ..< node.children.len:
    template child: untyped = node.children[k]
      ## sinxa le panzi
    body


func isAmong(terminal: Terminal, selmaho: set[Selmaho]): bool =
  ## jdice lo du'u xu kau le genvla cu cmavo pa cmima be `selmaho`
  int(terminal) <= ord(Selmaho.high) and Selmaho(int(terminal)) in selmaho


func isOpener(terminal: Terminal): bool =
  ## jdice lo du'u xu kau le genvla cu kravla lo nenri selci'a
  terminal.isAmong({OPENERS[0], OPENERS[1], OPENERS[2]})


func isCloser(terminal: Terminal): bool =
  ## jdice lo du'u xu kau le genvla cu famvla lo nenri selci'a
  terminal.isAmong({CLOSERS[0], CLOSERS[1], CLOSERS[2]})


func isRule(node: Node, rule: int): bool = not node.is_terminal and node.number == rule
  ## jdice lo du'u xu kau le jgena cu du le javni poi `rule` cu namcu ke'a


func isJoining(terminals: openArray[Terminal], at: int): bool =
  ## jdice lo du'u xu kau le cmavo be `I` be'o poi zvati `at` jorne lo jufra
  ##   .i va'o lo nu le cmavo cu lidne lo me `jek` me'u .a lo me `joik` kei le cmavo cu jorne
  ##   .i lo cmavo be `NA` be'o .e lo cmavo be `SE` cu ka'e zvati lo jbini
  ##   .i va'o lo nu le cmavo cu lidne lo porsi be lo tcita poi selfa'o `BO` kei le cmavo cu jorne
  ##       to le javni pe li 12 .e li 13 toi
  ##   .i ro le cmavo poi jorne cu vasru no ju'agri pe vo'a
  var k = at + 1
  while k < terminals.len and terminals[k].isAmong({Selmaho.Na, Selmaho.Se}): inc k
  if k < terminals.len and terminals[k].isAmong(JOINS): return true
  k = at + 1
  while k < terminals.len and terminals[k].isAmong(TAGS): inc k
  k > at + 1 and k < terminals.len and terminals[k] == Selmaho.Bo.toTerminal and
    terminals[k - 1] != Selmaho.Nahe.toTerminal


func isCutAt*(terminals: openArray[Terminal], at: int, before: Option[Terminal]): bool =
  ## jdice lo du'u xu kau le nu tcidu ro pagbu cu katna le selci'a pu le genvla pe `at` va'o lo nu
  ##     no kravla cu ca'o kalri
  ##   .i le genvla cu du lo cmavo be `NIhO` be'o poi se lidne no cmavo be `NIhO` ku'o .a lo cmavo
  ##       be `I` poi jorne no da to `toParts` toi
  ##   .i `before` dunda le genvla poi lidne `at`
  let terminal = terminals[at]
  (terminal == Selmaho.Niho.toTerminal and before != some(Selmaho.Niho.toTerminal)) or
    (terminal == Selmaho.I.toTerminal and not terminals.isJoining(at))


type
  End = tuple[opener, at: int]
    ## lo kravla .e lo stuzi poi le nenri selci'a pe le kravla cu fanmo pu ke'a secau lo famvla

  Opened = tuple[selmaho: Selmaho, at, finish: int]
    ## lo kravla poi ca'o kalri
    ##   .i `at` du le stuna'u pe le kravla
    ##   .i le nenri selci'a cu fanmo pu le genvla po'u `finish`


func closeEnded(opened: var seq[Opened], i: int) =
  ## vimcu ro kravla poi le nenri selci'a pe ke'a cu fanmo pu le genvla po'u `i`
  while opened.len > 0 and opened[opened.high].finish <= i: opened.setLen(opened.high)


func isTracked(
    opened: var seq[Opened], terminals: openArray[Terminal], i: int, ignored: openArray[int] = [],
    ends: openArray[End] = [],
): bool =
  ## galfi le liste be lo kravla poi ca'o kalri ku'o ja'i le genvla po'u `i` gi'e jdice lo du'u xu
  ##     kau le genvla cu kravla gi'a famvla
  ##   .i lo kravla poi `ignored` vasru ke'a na co'a kalri
  ##   .i `ends` dunda le fanmo be lo nenri selci'a poi no famvla cu fanmo ke'a
  ##   .i lo famvla cu fanmo le romoi kravla poi mapti ke'a ku'o .e ro kravla poi se lidne le kravla
  let terminal = terminals[i]
  if terminal.isOpener:
    if i in ignored: return true
    var finish = (if opened.len > 0: opened[opened.high].finish else: terminals.len)
    for (opener, at) in ends:
      if opener == i: finish = min(finish, at)
    opened.add (Selmaho(int(terminal)), i, finish)
    return true
  if not terminal.isCloser: return false
  let opener = OPENERS[CLOSERS.find(Selmaho(int(terminal)))]
  var k = opened.high
  while k >= 0 and opened[k].selmaho != opener: dec k
  if k >= 0: opened.setLen(k)
  true


func unclosed(terminals: openArray[Terminal], first, last: int): seq[int] =
  ## dunda lo stuna'u pe ro kravla poi zvati `first ..< last` zi'e poi no famvla poi zvati vi cu
  ##     fanmo ke'a ku'o ja'i le porsi
  ##   .i le kravla cu du zo tu'e .a zo lu .a zo to gi'e denpa lo famvla pe vo'a ne'i lo mivyselci'a
  var opened: seq[Opened]
  for i in first ..< last: discard opened.isTracked(terminals, i)
  opened.mapIt(it.at)


func toParts(
    terminals: openArray[Terminal], first, last: int, ignored: openArray[int] = [],
    ends: openArray[End] = [], is_nested = false,
): Split =
  ## fendi le genvla pe `first ..< last` fi lo pagbu poi se tcidu ta'i lo nu sepli
  ##   .i katna pu ro cmavo be `NIhO` be'o poi se lidne no cmavo be `NIhO` ku'o .e ro cmavo be `I`
  ##       be'o poi jorne no da
  ##   .i le nu katna cu fasnu va'o lo nu no kravla cu ca'o kalri
  ##   .i `isTracked` jdice lo du'u ma kau kravla gi'e ca'o kalri ja'i `ignored` .e
  ##       `ends`
  ##
  ## ni'o `inner` krasi le selci'a pe zo tu'e poi no me zo tu'u cu fanmo ke'a
  ##   .i le selci'a cu selfa'o `last`
  ##   .i va'o lo drata .a lo nu `is_nested` jetnu kei `inner` du `last`
  ##
  ## ni'o ro nu katna cu zvati lo stuzi poi no kravla cu ca'o kalri vi ke'a
  ##   .i se ki'u bo ro nu katna cu zvati pu le pamoi krasi valsi poi ca'o kalri
  ##   .i va'o lo nu zo lu .a zo to cu ca'o kalri kei le pagbu poi vasru le kravla cu selfa'o `last`
  ##   .i ku'i `settle` cu ka'e facki lo du'u le nenri selci'a cu fanmo pu `last`
  ##
  ## ni'o lo kravla poi `ignored` vasru ke'a se tcidu ta'i lo sapygenvla
  ##   .i lo mivyselci'a cu selka'a ba ro kravla poi denpa lo famvla pe vo'a
  ##   .i se ki'u bo ro jufra poi se lidne le kravla cu selbe'i gi'e na denpa le famvla
  ##   .i `Architect` jdice la'e di'u bu'u `#859`
  var
    starts = @[first]
    opened: seq[Opened]
  for i in first ..< last:
    opened.closeEnded(i)
    if opened.isTracked(terminals, i, ignored, ends): continue
    if opened.len == 0 and i > starts[^1] and terminals.isCutAt(i, some(terminals[i - 1])):
      starts.add i
  let
    is_inner = not is_nested and opened.len > 0 and opened[0].selmaho == Selmaho.Tuhe
    inner = (if is_inner: opened[0].at + 1 else: last)
  var parts: seq[Slice[int]]
  for k, start in starts:
    parts.add start .. (if k < starts.high: starts[k + 1] else: inner) - 1
  (parts, inner)


func reach(split: Split, at: int): int =
  ## dunda le romoi genvla pe le pagbu poi le genvla po'u `at` cu zvati ke'a
  ##   .i lo drata pagbu cu ka'e lidne le pagbu to `isClash` toi
  for part in split.parts:
    if part.b >= at: return part.b
  split.inner - 1


func shift(node: var Node, by: int) =
  ## jmina `by` ro stuzi poi le gerna cu sisti bu'u ke'a ku'o .e lo stuna'u pe ro genvla pe le tricu
  ##   .i va'o lo nu pa pagbu cu se tcidu ta'i lo nu sepli kei le stuna'u pe le krasi be le pagbu cu
  ##       du li 0
  if node.is_terminal: node.at += by
  else:
    if node.stop.isSome:
      node.stop.get.at += by
      node.stop.get.opened += by
    for child in node.children.mitems: child.shift(by)


func levels(node: Node): int =
  ## kancu lo jgena poi ro ke'a cu vasru le bavla'i zi'e poi krasi `node`
  if node.is_terminal: return 1
  node.walkChildren(k, child): result = max(result, child.levels)
  inc result


func leafFirst(node: Node): int =
  ## dunda le pamoi genvla pe le jgena
  ##   .i va'o lo nu no genvla cu zvati kei dunda li ni'u 1
  if node.is_terminal: return node.at
  for k in 0 ..< node.children.len:
    result = node.children[k].leafFirst
    if result >= 0: return
  result = -1


func isMother(node: Node, at: int): bool =
  ## jdice lo du'u xu kau le genvla pe `at` cu panzi le jgena
  ##   .i se to'e cuxna fa `anyIt` noi fukpi ro panzi .e ro nenri be ri ne'i `JavaScript`
  node.walkChildren(k, child):
    if child.is_terminal and child.at == at: return true


func levelTuhe(node: Node, at: int): int =
  ## kancu lo jgena poi lo selci'a pe zo tu'e pe `at` cu se jmina ke'a ca lo nu ri nenri `node`
  ##   .i le genja be le selci'a cu selvi'u to `graftInner` toi
  ##   .i se ki'u bo le genja be `node` na se kancu
  ##   .i li 0 jalge va'o lo nu no jgena cu vasru zo tu'e
  if node.is_terminal or node.children.len == 0: return 0
  if node.isRule(RULE_STATEMENT_3) and node.isMother(at): return 0
  node.children.itemLast.levelTuhe(at) + 1


func isInner(terminals: openArray[Terminal], spans: openArray[Slice[int]], n: int): bool =
  ## jdice lo du'u xu kau le pagbu po'u `n` cu selfa'o zo tu'e poi ca'o kalri
  ##   .i le bavla'i pagbu cu krasi le selci'a pe le me zo tu'e
  n < spans.high and spans[n].len > 0 and terminals[spans[n].b] == Selmaho.Tuhe.toTerminal


func levelsExcess(
    terminals: openArray[Terminal], spans: openArray[Slice[int]], trees: openArray[Node]
): Option[int] =
  ## dunda lo krasi be le pamoi pagbu poi le tricu pe le mulselci'a cu dukse fi `LEVELS_MOST` ki'u
  ##     ke'a
  ##   .i `trees` cu vasru lo tricu pe ro pagbu ta'i le porsi pe `spans`
  ##   .i ro pagbu poi krasi lo ju'agri cu jmina pa jgena
  ##   .i ki'u bo le ju'agri cu vasru ro bavla'i ju'agri to `join` toi
  ##   .i ji'a ro me zo tu'e poi ca'o kalri cu jmina ro jgena poi vasru ke'a
  ##   .i dunda no da va'o lo nu le tricu na dukse
  ##
  ## ni'o le fancu cu cadzu pa pagbu va'o po'o lo nu le pagbu cu ka'e dukse
  ##   .i ki'u bo lo pagbu poi vasru no kravla cu vasru no jgena poi le te kancu be ke'a cu dukse fi
  ##       `DEPTH_MOST`
  var
    passed = 0
    is_first = true
  for n in 0 ..< trees.len:
    let part = spans[n]
    if not is_first and terminals[part.a] == Selmaho.Niho.toTerminal: inc passed
    let is_near = passed > LEVELS_MOST - DEPTH_MOST or
      terminals[part].anyIt(it.isOpener)
    if is_near and passed + trees[n].levels > LEVELS_MOST: return some(part.a)
    is_first = terminals.isInner(spans, n)
    if is_first: passed += trees[n].levelTuhe(part.b)



#[ ni'o ni'o ni'o lo nu jorne ro pagbu ]#

type Joint {.pure.} = enum
  ## lo klesi be lo selci'a poi lidne pa pagbu
  ##   .i le klesi cu jdice lo du'u xu kau le pagbu cu ka'e jorne le selci'a
  ##   .i `Empty` klesi lo selci'a poi vasru no jufra .e no cmavo be `I` .e no cmavo be `NIhO`
  ##   .i `Inner` klesi le krasi be le selci'a pe zo tu'e
  ##   .i `Sentences` klesi lo cmavo be `I` be'o poi no jufra cu se lidne ke'a
  ##   .i `Breaks` klesi lo cmavo be `NIhO` be'o poi no jufra cu se lidne ke'a
  ##   .i `Fragment` klesi lo selci'a poi le romoi jufra pe ke'a cu me `fragment`
  ##   .i `Statement` klesi lo selci'a poi le romoi jufra pe ke'a cu me `statement`
  Empty,
  Inner,
  Sentences,
  Breaks,
  Fragment,
  Statement


const JOINTS_CONTEXT = {Joint.Inner, Joint.Fragment, Joint.Statement}
  ## lo klesi be lo selci'a be'o poi ka'e galfi le tricu be le pagbu poi se lidne ke'a


func isClash(joint: Joint, head: Terminal): bool =
  ## jdice lo du'u xu kau no pagbu poi `head` cu krasi ke'a cu ka'e jorne le selci'a
  ##   .i le javni pe li 2 cu na curmi lo cmavo be `I` .a lo cmavo be `NIhO` ba lo cmavo be `NIhO`
  ##       be'o .e lo zifre galfi po'o
  ##   .i ji'a ri na curmi lo cmavo be `NIhO` ba lo cmavo be `I`
  ##
  ## ni'o ku'i pa jufra ka'e se cirko
  ##   .i ki'u bo lo cmavo be `COI` cu ka'e cpacu le valsi poi se lidne ke'a
  ##   .i se ki'u bo ro pagbu poi lidne lo jufra cu se tcidu za'u re'u ta'i pa pagbu
  ##   .i mupli fa lu coi do .i ni'o mi klama li'u noi zo do cu jufra ne'i ke'a
  ##   .i ba la'e di'u le selci'a cu vasru lo jufra
  ##   .i se ki'u bo la'e di'u cu fasnu su'e pa roi pa selci'a
  (joint == Joint.Sentences and head == NIHO) or
    (joint == Joint.Breaks and (head == NIHO or head == Selmaho.I.toTerminal))


func isInnerTuhe(tree: Node): bool =
  ## jdice lo du'u xu kau lo pagbu poi pamoi ne'i le selci'a pe zo tu'e cu mapti
  ##   .i le javni pe li 14 cu curmi lo zifre galfi po'o pu `text-1`
  for k in 0 ..< tree.children.high:
    if not tree.children[k].isRule(RULE_FREE): return false
  true


func isStated(paragraphs: Node): bool =
  ## jdice lo du'u xu kau le romoi jufra pe le ju'agri cu me `statement`
  ##   .i ro drata cu me `fragment`
  if paragraphs.children.itemLast.isRule(RULE_PARAGRAPHS):
    return paragraphs.children.itemLast.isStated
  paragraphs.children[0].children.itemLast.isRule(RULE_STATEMENT)


func joined(joint: Joint, terminals: openArray[Terminal], tree: Node): Option[Joint] =
  ## dunda le klesi be le selci'a ca lo nu le pagbu ba jorne le selci'a
  ##   .i `joint` cu klesi le selci'a poi lidne le pagbu
  ##   .i `tree` cu cmene lo genvla ne'i `terminals`
  ##   .i dunda no da va'o lo nu le gerna na curmi lo nu le pagbu cu jorne to le javni pe li 0 bi'o
  ##       li 10 toi
  if joint == Joint.Inner and not tree.isInnerTuhe: return none(Joint)
  if tree.children.len == 0 or not tree.children.itemLast.isRule(RULE_TEXT_1):
    return some(Joint.Empty)
  template text1: untyped = tree.children.itemLast
    ## datcme le romoi panzi
  let
    has_paragraph = text1.children.len > 0 and text1.children.itemLast.isRule(RULE_PARAGRAPHS)
    first = tree.leafFirst
    head = (if first < 0: TERMINAL_END else: terminals[first])  # le pamoi genvla pe le pagbu
  var last = Joint.Fragment
  if has_paragraph and text1.children.itemLast.isStated: last = Joint.Statement
  if head == Selmaho.I.toTerminal:
    if joint == Joint.Breaks: return none(Joint)
    if joint in {Joint.Fragment, Joint.Statement}:
      # lo cmavo be `I` .e lo zifre galfi po'o cu fendi pa ju'agri
      for k in 1 ..< text1.children.len - ord(has_paragraph):
        if not text1.children[k].isRule(RULE_FREE): return none(Joint)
      return some(last)
    return some(if has_paragraph: last else: Joint.Sentences)
  if head == Selmaho.Niho.toTerminal:
    if has_paragraph and joint notin {Joint.Sentences, Joint.Breaks}: return some(last)
    return (if not has_paragraph and joint in {Joint.Empty, Joint.Inner}: some(Joint.Breaks)
      else: none(Joint))
  if has_paragraph: return some(last)
  text1.walkChildren(k, child):
    if child.isRule(RULE_FREE): continue
    return some(if terminals[child.leafFirst] == NIHO: Joint.Breaks else: Joint.Sentences)
  some(Joint.Empty)


func graftInner(node: var Node, at: int, inner: var seq[Node]): bool =
  ## punji `inner` noi me `text-1` ku'o lo jgena po'u `statement-3` zi'e poi zo tu'e pe ke'a zvati
  ##     `at`
  ##   .i le jgena cu selfa'i ne'i le romoi panzi be ro jgena
  ##   .i va'o lo nu le selci'a cu se tcidu ta'i lo nu sepli kei le jgena po'u `text-1` zi'e poi se
  ##       lidne zo tu'e cu kunti
  if node.is_terminal: return false
  if node.isRule(RULE_STATEMENT_3) and node.isMother(at):
    if not node.children.itemLast.isRule(RULE_TEXT_1) or node.children.itemLast.children.len > 0:
      return false
    node.children.setLen(node.children.high)
    for child in inner.mitems: node.children.add move(child)
    return true
  node.children.len > 0 and node.children.itemLast.graftInner(at, inner)


func isParagraphs(node: Node): bool =
  ## jdice lo du'u xu kau le jgena cu ckini le javni po'u `paragraphs`
  ##   .i le pamoi panzi cu bilga lo nu ckini le javni po'u `paragraph` gi'e vasru lo jgena
  ##   .i ro nenri be le jgena be'o poi ckini `paragraphs` cu se cipra ji'a
  ##   .i ro tricu poi le gerna cu zbasu ke'a cu mapti
  ##   .i lo tricu poi se tcidu fi `NIF` cu ka'e na mapti
  if not node.isRule(RULE_PARAGRAPHS) or node.children.len == 0: return false
  if not node.children[0].isRule(RULE_PARAGRAPH) or node.children[0].children.len == 0: return false
  node.children.len == 1 or node.children.itemLast.isParagraphs


func isPart(tree: Node): bool =
  ## jdice lo du'u xu kau lo tricu pe pa pagbu cu vasru ro jgena poi `join` cu katna ke'a
  ##   .i `text<0>` cu selfa'o `text-1<2>`
  ##   .i va'o lo nu `text-1<2>` cu selfa'o `paragraphs<4>` kei `isParagraphs` cu cipra
  ##       `paragraphs<4>`
  if not tree.isRule(RULE_TEXT) or tree.children.len == 0: return false
  template last: untyped = tree.children.itemLast
    ## datcme le romoi panzi
  if not last.isRule(RULE_TEXT_1): return false
  if last.children.len == 0 or not last.children.itemLast.isRule(RULE_PARAGRAPHS): return true
  last.children.itemLast.isParagraphs


func leafLast(node: Node): int =
  ## dunda le romoi genvla pe le jgena
  ##   .i va'o lo nu no genvla cu zvati kei dunda li ni'u 1
  if node.is_terminal: return node.at
  for k in countdown(node.children.high, 0):
    result = node.children[k].leafLast
    if result >= 0: return
  result = -1


func isHeaded(part: Node, terminals: openArray[Terminal], head: Terminal): bool =
  ## jdice lo du'u xu kau lo pagbu poi na pamoi cu krasi le genvla po'u `head` gi'e mapti le javni
  ##     pe li 2
  ##   .i ro tricu poi le gerna cu zbasu ke'a cu mapti
  ##   .i lo tricu poi se tcidu fi `NIF` cu ka'e na mapti
  if part.children.len != 1: return false
    # le pagbu cu selkra lo valsi poi lo se ciska po'o cu ka'e selkra ke'a
  template text1: untyped = part.children[0]
    ## datcme le romoi panzi
  if text1.children.len == 0 or not text1.children[0].is_terminal: return false
  if terminals[text1.children[0].at] != head: return false
  let has_paragraph = text1.children.itemLast.isRule(RULE_PARAGRAPHS)
  for k in 1 ..< text1.children.len - ord(has_paragraph):
    template child: untyped = text1.children[k]
      ## datcme lo panzi
    if child.is_terminal:
      if not terminals[child.at].isAmong({Selmaho.Bo, Selmaho.I, Selmaho.Niho}): return false
    elif child.number notin RULES_HEAD: return false
  true


type Paragraph = tuple[group, nodes: seq[Node]]
  ## ro panzi be pa ju'agri be'o .e lo girzu poi lidne le ju'agri
  ##   .i le girzu cu vasru lo cmavo be `NIhO` .e lo zifre galfi to le javni pe li 4 toi


func addParagraphs(paragraphs: var seq[Paragraph], group: var seq[Node], node: var Node) =
  ## katna lo jgena poi vasru lo ju'agri ku'o gi'e jmina ro ju'agri `paragraphs`
  ##   .i `group` cu vasru lo jgena poi lidne le bavla'i ju'agri
  for k in 0 ..< node.children.len:
    template child: untyped = node.children[k]
      ## datcme lo panzi
    if child.isRule(RULE_PARAGRAPH): paragraphs.add (move(group), move(child.children))
    elif child.isRule(RULE_PARAGRAPHS): paragraphs.addParagraphs(group, child)
    else: group.add move(child)


func join(terminals: openArray[Terminal], trees: var seq[Node], built: var seq[Node]): bool =
  ## jorne le tricu pe ro pagbu gi'e jmina le jalge `built`
  ##   .i le jgena poi sruri cu du `text 0` .e `text-1 2` .e `paragraphs 4` .e `paragraph 10` to le
  ##       javni pe li 0 bi'o li 10 toi
  ##   .i `joined` cu jdice lo du'u xu kau le gerna cu curmi lo nu jorne
  ##   .i le jalge na jetnu va'o lo nu le gerna cu to'e curmi .a lo nu lo tricu na mapti
  # cipra ro pagbu pu lo nu lebna lo jgena
  var
    joint = Joint.Empty
    heads: seq[Terminal]
  for k in 0 ..< trees.len:
    if not trees[k].isPart: return false
    let at = trees[k].leafFirst
    if k > 0 and (at < 0 or not terminals[at].isAmong({Selmaho.I, Selmaho.Niho})): return false
    heads.add (if at < 0: TERMINAL_BRIVLA else: terminals[at])
    if k > 0 and not trees[k].isHeaded(terminals, heads[k]): return false
    let next = joint.joined(terminals, trees[k])
    if next.isNone: return false
    joint = next.get

  # le pamoi pagbu cu dunda `text 0` .e lo jgena pe `text-1` zi'e poi lidne le ju'agri pe le pagbu
  #   .i `move` .e `setLen` cu lebna le romoi panzi
  #   .i se to'e cuxna fa `pop` noi fukpi le jgena .e ro panzi be ri ne'i `JavaScript`
  #   .i `move` cu nitcu `high` ki'u lo nu `^1` na dunda lo me `lvalue`
  #   .i ro ju'agri cu selvau lo girzu poi vasru lo cmavo be `NIhO` gi'e lidne le ju'agri ku'o .e lo
  #       jgena pe `paragraph` to le javni pe li 2 .e li 4 toi
  var
    text = move(trees[0])
    text_1 = move(text.children.itemLast)  # le javni pe li 0 cu selfa'o `text-1`
    paragraphs: seq[Paragraph]
    group: seq[Node]
  text.children.setLen(text.children.high)
  if text_1.children.len > 0 and text_1.children.itemLast.isRule(RULE_PARAGRAPHS):
    var first_paragraphs = move(text_1.children.itemLast)
    text_1.children.setLen(text_1.children.high)
    paragraphs.addParagraphs(group, first_paragraphs)
  for k in 1 ..< trees.len:
    var
      part = move(trees[k].children[0])
      found: seq[Paragraph]
    if part.children.len > 0 and part.children.itemLast.isRule(RULE_PARAGRAPHS):
      var part_paragraphs = move(part.children.itemLast)
      part.children.setLen(part.children.high)
      found.addParagraphs(group, part_paragraphs)
    let is_first = paragraphs.len > 0  # le pamoi ju'agri pe le pagbu cu jorne le romoi
    if not is_first:
      for node in part.children.mitems: text_1.children.add move(node)
    elif heads[k] == Selmaho.I.toTerminal:
      for node in part.children.mitems: paragraphs[^1].nodes.add move(node)
      if found.len > 0:
        for node in found[0].nodes.mitems: paragraphs[^1].nodes.add move(node)
    else:
      # `if` ne'i lo me `(…, …)` cu fukpi ro jgena pe le ju'agri ne'i `JavaScript`
      paragraphs.add (move(part.children), @[])
      if found.len > 0: swap(paragraphs[paragraphs.high].nodes, found[0].nodes)
    for i in ord(is_first) ..< found.len: paragraphs.add move(found[i])

  # punji ro ju'agri ne'i le ju'agri poi lidne ke'a
  #   .i le nu punji cu krasi le romoi ju'agri
  #   .i ro ju'agri cu vasru le girzu pe le bavla'i ju'agri ge'u .e le rebla poi se lidne le girzu
  #       to le javni pe li 4 toi
  var rest: seq[Node]  # le ju'agri poi se lidne ke'a .a no da
  for k in countdown(paragraphs.high, 0):
    var children = @[
      Node(is_terminal: false, number: RULE_PARAGRAPH, children: move(paragraphs[k].nodes))
    ]
    if rest.len > 0:
      for node in paragraphs[k + 1].group.mitems: children.add move(node)
      children.add move(rest[0])
      rest.setLen(0)
    rest.add Node(is_terminal: false, number: RULE_PARAGRAPHS, children: move(children))
  if rest.len > 0: text_1.children.add move(rest[0])
  text.children.add move(text_1)
  built.add move(text)
  true


func assemble(
    terminals: openArray[Terminal], spans: openArray[Slice[int]], parts: var seq[Node],
    at: var int, built: var seq[Node]
): bool =
  ## zbasu le tricu poi lo nu tcidu le mulselci'a cu dunda ke'a le selci'a pe `spans`
  ##   .i le tricu cu sruri le tricu pe ro pagbu be le selci'a
  ##   .i le tricu pe le pagbu cu se lebna fi `parts`
  ##   .i le nu lebna cu krasi `at`
  ##
  ## ni'o ro pagbu cu vasru lo jgena
  ##   .i ro le jgena cu ckini pa javni po'o
  ##   .i lo tricu pe lo selcu'a cu stodi va'o lo nu le selku'e .e le javni cu stodi
  ##   .i ro javni poi sruri pa pagbu cu mulno ta'i lo mitytadji bu'u le re korbi be le pagbu
  ##   .i lo flalu cu cipra la'e di'u sepi'o lo nu tcidu le mulselci'a
  ##
  ## ni'o le tricu cu se jmina `built`
  ##   .i va'o lo nu lo javni pe le nu tcidu ro pagbu cu spofu kei le jalge cu du `false`
  ##   .i ba bo le mulselci'a cu se tcidu pa roi
  ##   .i se to'e cuxna fa `Option` noi `some` .e `get` pe ke'a cu fukpi le tricu ne'i `JavaScript`
  var
    trees: seq[Node]
    is_inner = false
  while at < parts.len and not is_inner:
    is_inner = terminals.isInner(spans, at)
    trees.add move(parts[at])
    inc at
  if trees.len == 0 or not terminals.join(trees, built): return false
  if not is_inner: return at == parts.len

  # le selci'a pe zo tu'e poi ca'o kalri cu selfa'o le fanmo
  #   .i zbasu le tricu pe le selci'a gi'e punji le tricu le jgena pe zo tu'e
  let opener = spans[at - 1].b
  var inner: seq[Node]
  if not terminals.assemble(spans, parts, at, inner) or not inner[0].isInnerTuhe: return false
  built[built.high].graftInner(opener, inner[0].children)



#[ ni'o ni'o ni'o lo nu sinxa lo srera ]#

func fillError(node: var Node, reading: ReadingGrammar, children: var seq[Node]) =
  ## galfi `node` noi kunti ku'o lo srejge poi vasru `children` zi'e pe le nu to'e curmi
  ##   .i le srejge cu ponse le javni poi sisti gi'e traji lo ka ce'u selvau ku'o .e le stistu pe le
  ##       gerna ge'u .e lo genvla poi su'o cumtricu cu tcidu ke'a vi
  let rule = reading.head.toRule
  node.number = rule.number
  node.stop = some(Stop(
    at: reading.at, expected: reading.expected, opened: reading.opened, wanted: reading.wanted,
  ))
  swap(node.children, children)


func addTerminals(nodes: var seq[Node], first, last: int) =
  ## jmina pa jgena be ro genvla pe `first ..< last`
  for at in first ..< last: nodes.add Node(is_terminal: true, at: at)


func addIslands(
    nodes: var seq[Node], chart: var Chart, terminals: openArray[Terminal], first, last: int
) =
  ## gacri le genvla pe `first ..< last` sepi'o lo ricpau poi mapti `CLL 21.1` ku'o .e lo genvla poi
  ##     zvati lo jbini be le ricpau ku'o gi'e jmina ri `nodes`
  ##   .i le gacri cu vasru lo mecraigenvla poi zvati lo jbini
  ##   .i ba bo le gacri cu vasru lo mecraipau
  ##   .i va'o lo nu dunli kei le gacri poi le pamoi pagbu pe ke'a traji lo ka ce'u clani cu jinga
  ##
  ## ni'o ro ricpau cu du lo javni poi selcme gi'e kuspe le selku'e pe le ricpau gi'e ponse lo
  ##     mecraina'u
  ##   .i va'o lo nu le valsi pe le selku'e cu se tcidu ta'i lo nu sepli kei le javni cu du le javni
  ##       pe li 0 zi'e po'u `text`
  ##   .i se ki'u bo le ricpau cu du le tricu poi le valsi cu dunda ke'a ta'i lo nu sepli
  ##
  ## ni'o se to'e cuxna fa lo javni poi ponse lo zmaraina'u
  ##   .i ki'u bo lo datcumtricu pe le selku'e cu ka'e vasru le javni
  ##   .i mupli fa lo nu lu mi klama li'u se tcidu ta'i `sumti-tail` noi ckini li 111 ku'o .enai
  ##       `sentence` noi ckini li 40
  ##   .i ne'i `sumti-tail` zo mi sinxa lo ponse be le klama
  ##
  ## ni'o `chart` cu ralte ro selcmi poi stali to `fillSets` toi
  let count = last - first
  if count == 0: return
  discard chart.fillSets(terminals.toOpenArray(first, last - 1), is_everywhere = true)
  chart.fillCompletions

  # le stedu be lo ricpau poi kuspe ro selku'e ku'o ja'i le krasi .e le fanmo
  #   .i le stedu cu du lo javni poi selcme gi'e ponse lo mecraina'u vi
  #   .i lo fanmo pe ro krasi cu porsi ja'i lo zenba ki'u lo nu ro fanmo selcmi cu go'i
  var heads = newSeq[seq[tuple[finish, head: int]]](count)
  for finish in 1 .. count:
    for key in chart.columns[finish].keys:
      let (head, start) = (int(key) div WIDTH_KEY, int(key) mod WIDTH_KEY)
      if start >= finish or GRAMMAR_EBNF.numbers[head].isNone: continue
      template last: untyped = heads[start].itemLast
        ## sinxa le romoi se liste
      if heads[start].len == 0 or last.finish != finish: heads[start].add (finish, int(head))
      elif GRAMMAR_EBNF.numbers[head].get < GRAMMAR_EBNF.numbers[last.head].get: last.head = head

  # le gacri be le genvla poi zvati ro stuzi bi'o le fanmo
  #   .i le nu facki cu krasi le romoi stuzi
  #   .i le gacri cu vasru lo te kancu be lo gerna valsi poi zvati lo jbini be'o .e lo te kancu be
  #       lo pagbu be'o .e le fanmo be le pamoi pagbu be'o .e le stedu be le ricpau pe le pamoi
  #       pagbu
  #   .i va'o lo nu le pamoi pagbu cu gerna valsi po'o kei le stedu cu kunti
  var covers = newSeq[tuple[between, pieces, finish: int, head: Option[int]]](count + 1)
  for start in countdown(count - 1, 0):
    covers[start] = (
      covers[start + 1].between + 1, covers[start + 1].pieces + 1, start + 1, none(int)
    )
    for (finish, head) in heads[start]:
      let
        cost = (covers[finish].between, covers[finish].pieces + 1)
        kept = (covers[start].between, covers[start].pieces)
      if cost < kept or (cost == kept and finish > covers[start].finish):
        covers[start] = (cost[0], cost[1], finish, some(head))

  # zbasu ro pagbu ja'i le porsi
  #   .i ro ricpau cu ponse le tricu poi lo pagbu poi se tcidu ta'i lo nu sepli cu dunda ke'a
  var start = 0
  while start < count:
    let
      cover = covers[start]
      is_chosen = cover.head.isSome and chart.chooseTree(cover.head.get, start, cover.finish)
    if not is_chosen:
      # le ricpau cu gerna valsi po'o gi'a dukse
      doAssert cover.head.isNone or chart.deep.isSome, "lo selku'e poi `columns` cu vasru " &
          "ke'a cu bilga lo ka ponse pa tricu"
      nodes.addTerminals(first + start, first + cover.finish)
    else:
      # le javni cu selcme
      #   .i se ki'u bo lo jgena cu pa mei
      chart.addTree(cover.head.get, start, cover.finish, nodes)
      nodes.itemLast.shift(first)
    start = cover.finish


func addRemains(
    nodes: var seq[Node], chart: var Chart, reading: ReadingGrammar,
    terminals: openArray[Terminal], part: Slice[int],
) =
  ## gacri le genvla pe pa pagbu poi se to'e curmi ku'o gi'e jmina le gacri `nodes`
  ##   .i lo pagbu poi le gensu'a pe ke'a cu dukse cu dunda le genvla be vo'a po'o
  ##   .i va'o lo nu dukse fi `DEPTH_MOST` kei le mecraigacri cu du le mulno pagbu noi `chooseTree`
  ##       cu to'e curmi ke'a ki'u le mintu dukse
  ##   .i se ki'u bo `addIslands` cu dunda le mintu jgena gi'e nitcu lo zmadu temci
  if reading.is_deep: nodes.addTerminals(part.a, part.b + 1)
  else: nodes.addIslands(chart, terminals, part.a, part.b + 1)



#[ ni'o ni'o ni'o lo jalge poi stali ]#

func forgetSets*(charts: var ChartsKept) =
  ## vimcu so'a mulcmi gi'e ralte le jalge pe `readKept`
  ##   .i le jalge cu cmalu gi'e sidju lo nu tcidu za'u re'u
  ##   .i ji'a `charts.ending` cu stali va'o lo nu ri cmalu
  ##   .i ki'u bo lo nu ciska pa lerfu cu galfi le fanmo be ri po'o to `solveEntire` toi
  (charts.whole, charts.everywhere, charts.nested) = (Chart(), Chart(), Chart())
  if charts.ending.terminals.len > TERMINALS_ENTIRE_MOST: charts.ending = Chart()


type
  Nest = tuple[opener, finish: int, is_closed: bool]
    ## lo nenri selci'a
    ##   .i `opener` du le stuna'u pe le kravla
    ##   .i le nenri selci'a cu fanmo pu le genvla po'u `finish`
    ##   .i `is_closed` jetnu va'o lo nu le genvla cu famvla le kravla

  Outer = object
    ## le genvla pe pa pagbu zi'e poi ro nenri selci'a cu se vimcu ke'a
    ##   .i `places` dunda le stuna'u pe ro genvla ne'i le mulselci'a
    ##   .i li ni'u 1 stuna'u lo famvla poi no da ciska ke'a
    ##   .i `inner` dunda le tricu pe ro nenri selci'a
    ##   .i `levels` dunda le te kancu be lo jvasni be ro le tricu
    ##   .i `count` te kancu lo nenri selci'a poi se punji
    terminals: seq[Terminal]
    places: seq[int]
    nests: seq[Nest]
    inner: seq[seq[Node]]
    levels: seq[int]
    count: int


func isEmpty(nest: Nest): bool = nest.finish == nest.opener + 1
  ## jdice lo du'u xu kau no genvla cu nenri le kravla


func nests(
    terminals: openArray[Terminal], part: Slice[int], ends: openArray[End] = [],
): seq[Nest] =
  ## liste ro nenri selci'a poi no drata nenri selci'a cu sruri ke'a
  ##   .i `isTracked` jdice le fanmo ja'i `ends`
  var opened: seq[Opened]
  for i in part:
    if opened.len > 0:
      opened.closeEnded(i)
      if opened.len == 0: result[result.high].finish = i
    let is_nested = opened.len > 0
    if not opened.isTracked(terminals, i, [], ends): continue
    if not is_nested and opened.len > 0: result.add (i, part.b + 1, false)
    elif is_nested and opened.len == 0:
      (result[result.high].finish, result[result.high].is_closed) = (i, true)


func toOuter(
    terminals: openArray[Terminal], part: Slice[int], ends: openArray[End] = [],
): Outer =
  ## vimcu ro nenri selci'a pe le pagbu
  ##   .i jmina lo famvla va'o lo nu lo nenri selci'a cu fanmo secau lo famvla gi'e lidne lo genvla
  ##   .i se ki'u bo le gerna cu tcidu le genvla ta'i lo valsi pe le sruri
  ##   .i va'o lo nu no genvla cu bavla'i kei le nenri selci'a ka'e zenba
  ##   .i se ki'u bo lo nu to'e curmi cu cusku lo du'u `text` ji'a ka'e bavla'i
  result.nests = terminals.nests(part, ends)
  result.inner = newSeq[seq[Node]](result.nests.len)
  result.levels = newSeq[int](result.nests.len)
  var
    at = part.a
    n = 0
  while at <= part.b:
    result.terminals.add terminals[at]
    result.places.add at
    if n == result.nests.len or result.nests[n].opener != at:
      inc at
      continue
    if not result.nests[n].is_closed and result.nests[n].finish <= part.b:
      result.terminals.add TERMINAL_END
      result.places.add -1
    at = result.nests[n].finish
    inc n


func placeAt(places: openArray[int], k, finish: int): int =
  ## dunda le stuzi pe le genvla po'u `k` ne'i le mulselci'a
  ##   .i va'o lo nu no da ciska le genvla kei dunda le stuzi pe lo bavla'i
  ##   .i va'o lo nu no bavla'i cu zvati kei dunda `finish`
  for n in k ..< places.len:
    if places[n] >= 0: return places[n]
  finish


func sweep(kept: var PartsKept, most: int) =
  ## vimcu ro jalge poi pu ze'u no nu tcidu cu pilno ke'a
  ##   .i `most` cu jimte lo te kancu be lo genvla pe ro jalge poi stali
  ##   .i ku'i ro jalge poi le romoi nu tcidu cu pilno ke'a cu stali va'o ro jimte
  var turns: seq[tuple[turn, count: int]]
  for k in 0 ..< kept.parts.len: turns.add (kept.parts[k].turn, string(kept.parts[k].key).len)
  turns.sort(func (a, b: tuple[turn, count: int]): int = cmp(b.turn, a.turn))
  var
    count = 0
    least = kept.turn  # le namcu pe le purci nu tcidu poi le jalge pe ke'a cu stali
  for (turn, count_part) in turns:
    count += count_part
    if count > most: break
    least = turn
  var stay = 0
  kept.places.clear
  kept.count_terminals = 0
  for k in 0 ..< kept.parts.len:
    if kept.parts[k].turn < least: continue
    if stay < k: swap(kept.parts[stay], kept.parts[k])
    kept.places[kept.parts[stay].key] = stay
    kept.count_terminals += string(kept.parts[stay].key).len
    inc stay
  kept.parts.setLen(stay)
  kept.count_stayed = kept.count_terminals


func cutBefore(tree: var Node) =
  ## vimcu le jufra poi `readAfter` cu jmina ke'a
  ##   .i le jalge cu simsa le tricu pe lo pagbu poi se tcidu ta'i lo nu sepli
  ##   .i lo cmavo be `I` .a lo cmavo be `NIhO` be'o .e lo zifre galfi cu lidne lo ju'agri
  ##   .i le pagbu cu krasi pa le re cmavo gi'e vasru no drata cmavo be `NIhO`
  template text1: untyped = tree.children.itemLast
    ## datcme le romoi panzi
  var
    paragraphs = move(text1.children.itemLast)
    paragraph = move(paragraphs.children[0])
    children: seq[Node]
    k = 1  # le jufra cu pamoi
  if paragraph.children.len == k:
    for n in 1 ..< paragraphs.children.len: children.add move(paragraphs.children[n])
  else:
    children.add move(paragraph.children[k])
    inc k
    while k < paragraph.children.high and paragraph.children[k].isRule(RULE_FREE):
      children.add move(paragraph.children[k])
      inc k
    doAssert k < paragraph.children.len, "lo pagbu poi vasru no jufra cu jorne ta'i lo nu sepli"
    var statements: seq[Node]
    for n in k ..< paragraph.children.len: statements.add move(paragraph.children[n])
    var rest = @[Node(is_terminal: false, number: RULE_PARAGRAPH, children: move(statements))]
    children.add Node(is_terminal: false, number: RULE_PARAGRAPHS, children: move(rest))
  swap(text1.children, children)
  tree.shift(-1)


func readAfter(
    chart: var Chart, terminals: openArray[Terminal], trees: var seq[Node]
): ReadingGrammar =
  ## tcidu lo genvla ba lo jufra gi'e ba bo vimcu le jufra
  ##   .i va'o lo nu le gerna cu to'e curmi kei no fancu cu pilno le jalge
  result = chart.readWhole(@[TERMINAL_BRIVLA] & @terminals, trees)
  if result.is_read: trees[trees.high].cutBefore


func toContext(before: Joint): seq[Terminal] =
  ## dunda lo genvla poi basti le selci'a poi lidne pa pagbu
  ##   .i le gerna cu tcidu le pagbu ba le genvla ta'i lo nu tcidu le pagbu ba le selci'a
  case before
  of Joint.Empty, Joint.Inner: @[]
  of Joint.Sentences: @[Selmaho.I.toTerminal]
  of Joint.Breaks: @[NIHO]
  of Joint.Fragment: @[TERMINAL_FRAGMENT]
  of Joint.Statement: @[TERMINAL_STATEMENT]


func toSurrounded(
    run: openArray[Terminal], before: Joint, opener = TERMINAL_INNER
): seq[Terminal] =
  ## dunda ro genvla .e lo genvla poi basti le selci'a poi sruri ri
  ##   .i le nenri be zo tu'e cu se sruri `opener` .e zo tu'u
  ##   .i `TERMINAL_INNER` ralte ro genvla bu'u le nenri
  ##   .i ku'i zo tu'e ka'e fanmo pu le famvla
  if before != Joint.Inner: return before.toContext & @run
  @[opener] & @run & @[Selmaho.Tuhu.toTerminal]


func takeInner(node: var Node, children: var seq[Node]) =
  ## muvgau ro panzi pe zo tu'e `children`
  ##   .i zo tu'e cu pamoi genvla ne'i le tricu
  ##   .i zo tu'e .e zo tu'u cu na se muvgau
  if not node.isMother(0): node.children.itemLast.takeInner(children)
  else:
    for k in 1 ..< node.children.high: children.add move(node.children[k])


func readInner(
    chart: var Chart, terminals: openArray[Terminal], trees: var seq[Node]
): ReadingGrammar =
  ## tcidu lo genvla fi lo jbini be zo tu'e bei zo tu'u gi'e ba bo vimcu le re valsi
  ##   .i va'o lo nu le gerna cu to'e curmi kei no fancu cu pilno le jalge
  result = chart.readWhole(terminals.toSurrounded(Joint.Inner), trees)
  if not result.is_read: return
  var children: seq[Node]
  trees[trees.high].takeInner(children)
  trees[trees.high] = Node(is_terminal: false, number: RULE_TEXT)
  swap(trees[trees.high].children, children)
  trees[trees.high].shift(-1)


func toKey(terminals: openArray[Terminal], mark = MARK_ALONE): KeyText =
  ## zbasu le ckiku be le jalge pe lo genvla
  ##   .i `mark` cu sinxa le tadji be lo nu tcidu to `readKept` toi
  result = KeyText(newString(terminals.len + ord(mark != MARK_ALONE)))
  for i in 0 ..< terminals.len: string(result)[i] = char(int(terminals[i]))
  if mark != MARK_ALONE: string(result)[terminals.len] = mark


func placeKept(
    charts: ChartsKept, terminals: openArray[Terminal], mark = MARK_ALONE
): Option[int] =
  ## dunda le stuna'u pe le jalge va'o lo nu le genvla pu se tcidu ta'i `mark`
  let place = charts.parts.places.getOrDefault(terminals.toKey(mark), -1)
  if place >= 0: return some(place)


func readKept(
    charts: var ChartsKept, terminals: openArray[Terminal], mark = MARK_ALONE
): int =
  ## tcidu lo genvla poi no nenri selci'a cu zvati ke'a gi'e dunda le stuna'u pe le jalge ne'i
  ##     `charts.parts.parts`
  ##   .i va'o lo nu le mintu genvla pu se tcidu kei le gerna cu tcidu no da
  ##   .i va'o lo nu `mark` cu du `MARK_AFTER` kei le gerna cu tcidu le genvla ba lo jufra to
  ##       `readAfter` toi
  ##   .i va'o lo nu `mark` cu du `MARK_INNER` kei le gerna cu tcidu le genvla ne'i zo tu'e to
  ##       `readInner` toi
  ##   .i va'o lo nu `mark` cu du `MARK_ENDS` .a `MARK_ENTIRE` kei lo fanmo be lo nenri selci'a cu
  ##       jdice le tricu
  template kept: untyped = charts.parts
    ## sinxa le jalge ki'u lo nu `let` cu fukpi ri ne'i `JavaScript`
  var key = terminals.toKey(mark)
  result = kept.places.getOrDefault(key, -1)
  if result >= 0:
    kept.parts[result].turn = kept.turn
    return
  result = kept.parts.len
  kept.places[key] = result
  kept.count_terminals += terminals.len
  kept.parts.setLen(result + 1)  # `add` cu fukpi le tricu ne'i `JavaScript`
  template part: untyped = kept.parts[result]
    ## sinxa le cnino jalge
  part.turn = kept.turn
  swap(part.key, key)

  # le nu tcidu cu punji le jalge le stuzi pe ri
  #   .i ki'u bo `swap` cu fukpi ci da ne'i `JavaScript`
  var trees: seq[Node]
  case mark
  of MARK_AFTER: part.reading = charts.nested.readAfter(terminals, trees)
  of MARK_INNER: part.reading = charts.nested.readInner(terminals, trees)
  of MARK_ENDS, MARK_ENTIRE:
    charts.ending.is_ending = true
    part.reading = charts.ending.readWhole(terminals, trees)
  else: part.reading = charts.nested.readWhole(terminals, trees)
  if part.reading.is_read: part.tree.take(trees[0])


template isRead(charts: ChartsKept, place: int): bool = charts.parts.parts[place].reading.is_read
  ## jdice lo du'u xu kau le gerna cu curmi le genvla pe le jalge po'u `place`


func isJoined(charts: ChartsKept, place: int, before: Joint, run: openArray[Terminal]): bool =
  ## jdice lo du'u xu kau le jalge po'u `place` cu ka'e jorne le selci'a poi lidne
  ##   .i `run` cu du le genvla pe le jalge
  template part: untyped = charts.parts.parts[place]
    ## datcme le jalge
  part.reading.is_read and before.joined(run, part.tree).isSome


func readJoined(charts: var ChartsKept, before: Joint, run: openArray[Terminal]): int =
  ## tcidu lo genvla pe pa pagbu gi'e dunda le stuna'u pe le jalge ne'i `charts.parts.parts`
  ##   .i `before` cu klesi le selci'a poi lidne le pagbu
  ##
  ## ni'o le genturfa'i cu tcidu le pagbu ta'i lo nu sepli
  ##   .i va'o lo nu le jalge na ka'e jorne lo jufra poi lidne kei le pagbu cu se tcidu ba lo jufra
  ##   .i mupli fa lu ni'o coi do li'u noi zo do cu jufra ne'i ke'a ba lo jufra po'o
  ##   .i lo pagbu poi se lidne zo tu'e cu se tcidu ne'i zo tu'e
  ##   .i mupli fa lu coi la .djan. joi la .djan. cu broda li'u noi zo joi cu jorne lo jufra ne'i
  ##       ke'a va'o po'o lo nu zo tu'e na lidne
  result = charts.readKept(run)
  if before notin JOINTS_CONTEXT or not charts.isRead(result) or
      charts.isJoined(result, before, run): return
  let place = charts.readKept(run, if before == Joint.Inner: MARK_INNER else: MARK_AFTER)
  if charts.isRead(place): result = place



#[ ni'o ni'o ni'o le fanmo be lo nenri selci'a ]#

type
  Harm {.pure.} = enum
    ## lo stuzi be lo pagbu be lo nenri selci'a be'o poi se to'e curmi
    None,  ## no pagbu cu go'i
    Free,  ## no famvla poi se ciska cu fanmo ro selci'a poi vasru le pagbu
    Closed  ## su'o famvla cu fanmo su'o selci'a poi vasru le pagbu

  Piece = object
    ## pa pagbu be pa selci'a poi ca'o kalri
    start: int  ## le pamoi genvla pe le pagbu
    before: Joint  ## le klesi be le selci'a poi lidne le pagbu
    is_broken: bool  ## le gerna cu to'e curmi le pagbu va'o ro fanmo
    harm: Harm  ## le klesi be le srera be le pagbu

  Text = object
    ## pa selci'a poi ca'o kalri
    opener: int  ## le stuna'u pe le kravla
    is_free: bool  ## no famvla poi se ciska cu fanmo le selci'a
    pieces: seq[Piece]

  Run = object
    ## lo genvla poi le gerna cu tcidu ke'a ca lo nu sisku lo fanmo to `solve` toi
    ##   .i `places` dunda le stuna'u pe ro genvla ne'i le mulselci'a
    ##   .i li ni'u 1 stuna'u lo genvla poi no da ciska ke'a
    ##   .i `is_inner` jetnu va'o lo nu zo tu'e jo'u zo tu'u cu sruri
    ##   .i `is_harmed` jetnu va'o lo nu lo pagbu poi se to'e curmi cu nenri lo pagbu poi na go'i
    terminals: seq[Terminal]
    places: seq[int]
    is_inner, is_harmed: bool

  Solved = object
    ## le fanmo be lo nenri selci'a
    ##   .i `least` cu du le pamoi stuzi poi lo fanmo cu cnino bu'u ke'a
    ##   .i `stop` cu du le stuzi poi ro cumtricu cu sisti bu'u ke'a va'o le fanmo
    ##   .i `stop` cu du li 0 va'o lo nu no da kancu ke'a
    ends: seq[End]
    least, stop: int

  Settled = object
    ## le jalge be lo nu facki le fanmo be ro nenri selci'a pe pa pagbu be le mulselci'a
    ##   .i `is_read` jetnu va'o lo nu no pagbu cu se to'e curmi
    ##   .i le pagbu cu fanmo bu'u le genvla po'u `finish`
    ##   .i `at` cu du le stuzi pe le pamoi srera .a le traji be lo'i namcu va'o lo nu no srera cu
    ##       zvati
    ##   .i `at` cu smuni no da va'o lo nu `deep` cu dunda pa da
    ##   .i `ends` dunda le fanmo be ro nenri selci'a poi no famvla cu fanmo ke'a zi'e poi fanmo pu
    ##       le sruri
    ##   .i `deep` dunda lo stuzi poi lo gensu'a cu dukse bu'u ke'a
    ##   .i `is_long` jetnu va'o lo nu `solveEntire` na tcidu su'o selci'a
    ##   .i `refused` cu mintu `Marks.refused`
    ##   .i ri kunti va'o lo nu no da sisti pu lo nu sisku to `refusalFinal` toi
    is_read, is_long: bool
    finish, at: int
    ends: seq[End]
    deep: Option[int]
    refused: Option[ReadingGrammar]


func openersFree(
    terminals: openArray[Terminal], part: Slice[int], deep: var Option[int]
): seq[int] =
  ## liste ro kravla poi no famvla cu fanmo ke'a
  ##   .i ro famvla cu fanmo le romoi kravla poi mapti ke'a
  ##   .i `deep` cu dunda le pamoi kravla poi dukse va'o lo nu ro selci'a cu ponse lo famvla
  ##   .i ki'u bo pa selci'a poi claxu ri cu ka'e fanmo pu le bavla'i kravla to `settle` toi
  var
    opened: seq[Opened]
    places: seq[int]  # le stuzi pe ro kravla poi ca'o kalri
  for i in part:
    if not opened.isTracked(terminals, i): continue
    if opened.len > places.len: places.add i
    if opened.len > NESTS_MOST and deep.isNone: deep = some(i)
    # le famvla cu fanmo pa kravla gi'e vimcu ro kravla poi se lidne le kravla
    for k in opened.len + 1 ..< places.len: result.add places[k]
    places.setLen(opened.len)
  result.add places


func closersFound(
    terminals: openArray[Terminal], part: Slice[int], ends: openArray[End]
): seq[End] =
  ## liste ro kravla poi lo famvla poi se ciska cu fanmo ke'a ku'o .e le famvla
  ##   .i ro famvla cu fanmo le romoi kravla poi mapti ke'a gi'e no'e fanmo pu ke'a ja'i `ends`
  var
    opened: seq[Opened]
    places: seq[int]  # le stuzi pe ro kravla poi ca'o kalri
  for i in part:
    opened.closeEnded(i)
    places.setLen(opened.len)
    if not opened.isTracked(terminals, i, [], ends): continue
    if opened.len > places.len: places.add i
    if opened.len == places.len: continue
    result.add (places[opened.len], i)
    places.setLen(opened.len)


func toJoint(terminals: openArray[Terminal], opener: int): Joint =
  ## dunda le klesi be le krasi be le nenri selci'a pe le kravla
  if terminals[opener] == Selmaho.Tuhe.toTerminal: Joint.Inner else: Joint.Empty


func pieceFirst(terminals: openArray[Terminal], opener: int): Piece =
  ## dunda le pamoi pagbu be le nenri selci'a pe le kravla
  Piece(start: opener + 1, before: terminals.toJoint(opener))


func endAt(ends: openArray[End], opener: int): int =
  ## dunda le stuzi poi se lidne le nenri selci'a pe le kravla
  ##   .i va'o lo nu no fanmo cu se facki kei le jalge cu zmadu ro stuzi
  for (at, finish) in ends:
    if at == opener: return finish
  int.high


func places(ends: openArray[End]): seq[int] = ends.mapIt(it.at).sorted
  ## porsi ro stuzi poi se lidne lo fanmo


func isEarlier(ends, others: openArray[End]): bool =
  ## jdice lo du'u xu kau le pamoi frica fanmo pe `ends` lidne le fanmo pe `others`
  let (places, places_other) = (ends.places, others.places)
  for k, at in places:
    if k > places_other.high or at < places_other[k]: return true
    if at > places_other[k]: return false


type Marks = object
  ## le jalge be lo nu zbasu le tricu pe pa pagbu .a pa nenri selci'a
  ##   .i `levels` cu te kancu lo jvasni be le tricu
  ##   .i le pagbu cu fanmo bu'u le genvla po'u `finish`
  ##   .i `deep` dunda lo stuzi poi lo gensu'a cu dukse bu'u ke'a
  ##   .i `refused` cu du le pamoi nu to'e curmi
  ##   .i `run` .e `places` cu mintu `Outer.terminals` .e `Outer.places` pe le pagbu
  levels: int
  finish: int
  deep: Option[int]
  refused: Option[ReadingGrammar]
  run: seq[Terminal]
  places: seq[int]


func note(refused: var Option[ReadingGrammar], other: ReadingGrammar) =
  ## ralte lo nu to'e curmi poi pamoi ta'i le stuzi
  if refused.isNone or other.at <= refused.get.at: refused = some(other)


func refusalAfter(
    charts: var ChartsKept, terminals: openArray[Terminal], before: Joint, first: int,
    marks: var Marks, as_open = false
): Option[ReadingGrammar] =
  ## dunda le nu to'e curmi pe le pagbu ge'u ki'u le selci'a poi lidne
  ##   .i dunda no da va'o lo nu le gerna cu curmi
  ##   .i ji'a go'i va'o lo nu lo gensu'a poi selvau lo gensu'a cu dukse po'o
  ##   .i ki'u bo le gerna cu curmi la'e di'u
  ##   .i da'i `joinedPart` cu dunda le srera po'o va'o lo nu no da pu ralte le jalge
  ##   .i le gerna cu ka'e curmi le genvla secau ro nenri selci'a
  ##   .i se ki'u bo lo srera poi nenri pa kravla na se dunda
  ##   .i le pagbu cu krasi bu'u `first`
  ##
  ## ni'o va'o lo nu `as_open` jetnu kei le srera cu zvati le pamoi genvla poi na ka'e nenri zo tu'e
  ##   .i ku'i zo tu'e ka'e fanmo pu le genvla
  ##   .i se ki'u bo le nu sisku lo fanmo cu nitcu le stuzi
  ##   .i va'o lo drata le srera cu zvati le pamoi genvla poi no fanmo be zo tu'e cu curmi ke'a
  if marks.run.len == 0:  # `markPart` cu tcidu secau `toOuter`
    var outer = terminals.toOuter(first .. marks.finish)
    swap(marks.run, outer.terminals)
    swap(marks.places, outer.places)
  template reading(place: int): untyped = charts.parts.parts[place].reading
    ## datcme le jalge
  let count = before.toContext.len + ord(before == Joint.Inner)
  var place = charts.readKept(marks.run.toSurrounded(before))
  if before == Joint.Inner and not charts.isRead(place):
    let wider = charts.readKept(marks.run.toSurrounded(before, Selmaho.Tuhe.toTerminal))
    if not charts.isRead(wider) and (not as_open or wider.reading.at == place.reading.at):
      place = wider
  if charts.isRead(place) or place.reading.is_deep: return
  result = some(place.reading)
  result.get.at = marks.places.placeAt(max(result.get.at - count, 0), marks.finish + 1)
  result.get.opened = marks.places.placeAt(max(result.get.opened - count, 0), marks.finish + 1)


func isFitting(terminals: openArray[Terminal], last, stop: int): bool =
  ## jdice lo du'u xu kau su'o selci'a cu curmi lo nu le genvla pe `stop` cu bavla'i le purci
  ##   .i le pagbu cu fanmo bu'u `last`
  ##   .i va'o lo nu `stop` cu bavla'i le pagbu kei jdice lo du'u xu kau su'o selci'a ka'e fanmo
  ##       bu'u le romoi genvla
  ##   .i le re liste cu dafsku secau lo nu tcidu to `LUT_NEXTS_BY_TERMINAL` .e `LASTS_TEXT` toi
  if stop == 0: return true
  let previous = terminals[stop - 1]
  # le nenri be zo tu'e ka'e fanmo bu'u lo genvla po'o poi ka'e fanmo lo selci'a
  if stop > last: previous.isIn(LASTS_TEXT)
  else: terminals[stop].isIn(LUT_NEXTS_BY_TERMINAL[int(previous)])


func isPassed(
    charts: var ChartsKept, terminals: openArray[Terminal], before: Joint, part: Slice[int],
    stop: int
): bool =
  ## jdice lo du'u xu kau le gerna ka'e tcidu le genvla pe `stop` va'o su'o fanmo be lo nenri
  ##     selci'a
  ##   .i va'o lo nu `stop` cu bavla'i le pagbu kei jdice lo du'u xu kau le pagbu ka'e mulno
  ##   .i `before` na ka'e du `Joint.Inner` ki'u lo nu le pagbu cu pagbu le mulselci'a
  ##
  ## ni'o pa mulcmi cu tcidu ro genvla pe le pagbu ge'u secau lo nu sepli
  ##   .i ki'u bo lo famvla ka'e selcau ne'i ro javni
  ##   .i se ki'u bo pa nu tcidu cu cipra ro fanmo
  ##   .i jdima fa lo nu le temci cu zenba fi'o sutra lo nu le pagbu cu clani
  ##   .i ku'i va'o lo nu ro selci'a cu vasru pa pagbu kei `solve` cu tcidu le mintu genvla
  ##   .i ca la'e di'u pa nu tcidu cu banzu le re fancu
  let run = before.toContext & terminals[part.a .. min(stop, part.b)]
  charts.ending.is_ending = true
  discard charts.ending.fillSets(run, is_everywhere = false)
  if stop > part.b: charts.ending.isWhole else: charts.ending.sets[run.len].len > 0


func refusalFinal(
    charts: var ChartsKept, terminals: openArray[Terminal], texts: openArray[Text], n: int,
    part: Slice[int], last: int, ends: openArray[End], should_read: bool
): Option[ReadingGrammar] =
  ## dunda le srera be le romoi pagbu be le selci'a po'u `n` va'o lo nu no fanmo ka'e cikre ri
  ##   .i le pagbu cu fanmo bu'u `last`
  ##   .i ca la'e di'u ro bavla'i genvla na nitcu lo nu se tcidu
  ##   .i `isFitting` cu jdice secau lo nu tcidu
  ##   .i va'o lo nu `should_read` jetnu kei `isPassed` cu jdice ro drata
  ##
  ## ni'o dunda no da va'o lo nu le gerna na ka'e tcidu pa sruri be le pagbu
  ##   .i dunda no da ji'a va'o lo nu le srera cu bavla'i le pagbu kei .e lo nu pa sruri na mulno
  ##   .i ki'u bo ca la'e di'u le srera be le sruri cu se cusku
  let piece = texts[n].pieces.itemLast
  var outer = terminals.toOuter(piece.start .. last, ends)
  let place = charts.readJoined(piece.before, outer.terminals)
  if charts.isRead(place): return
  result = some(charts.parts.parts[place].reading)
  result.get.at = outer.places.placeAt(result.get.at, last + 1)
  result.get.opened = outer.places.placeAt(result.get.opened, last + 1)
  if n > 0 and piece.before != Joint.Empty:  # `mark` cu cipra le pagbu be le mulselci'a
    var marks = Marks(finish: last)
    swap(marks.run, outer.terminals)
    swap(marks.places, outer.places)
    let clash = charts.refusalAfter(terminals, piece.before, piece.start, marks)
    if clash.isSome: result.note(clash.get)
  let
    at = result.get.at
    is_fitting = terminals.isFitting(part.b, at)
  if is_fitting and not should_read: return none(ReadingGrammar)
  for k in countdown(n - 1, 0):
    template around: untyped = texts[k].pieces[texts[k].pieces.high]
      ## datcme le pagbu poi sruri
    let run = terminals.toOuter(around.start .. last, ends).terminals.toSurrounded(around.before)
    discard charts.nested.fillSets(run, is_everywhere = false)
    if charts.nested.sets[run.len].len == 0 or (at > last and not charts.nested.isWhole):
      return none(ReadingGrammar)
  if is_fitting and charts.isPassed(terminals, texts[0].pieces[0].before, part, at):
    return none(ReadingGrammar)


func judge(
    charts: var ChartsKept, terminals: openArray[Terminal], piece: Piece, last: int,
    ends: openArray[End], deep: var Option[int], at: var int
): Option[Joint] =
  ## tcidu le pagbu poi fanmo bu'u `last` ku'o secau ro nenri selci'a gi'e dunda le klesi be le
  ##     selci'a poi vasru le pagbu
  ##   .i dunda no da va'o lo nu le gerna cu to'e curmi le pagbu .a lo nu le pagbu na ka'e jorne
  ##   .i ca la'e di'u `at` cu du le stuzi poi le gerna cu sisti bu'u ke'a
  ##   .i le gerna cu tcidu le pagbu ta'i lo nu sepli .e lo nu ri bavla'i le selci'a poi lidne
  ##   .i se ki'u bo le stuzi cu du le lidne pe le re stuzi
  at = piece.start - 1
  if last < piece.start: return some(piece.before)
  var outer = terminals.toOuter(piece.start .. last, ends)
  let place = charts.readJoined(piece.before, outer.terminals)
  template tree: untyped = charts.parts.parts[place].tree
    ## datcme le tricu pe le pagbu
  template reading: untyped = charts.parts.parts[place].reading
    ## datcme le jalge pe le pagbu
  if charts.isRead(place): result = piece.before.joined(outer.terminals, tree)
  if result.isSome: return
  at = (if charts.isRead(place): last + 1 else: outer.places.placeAt(reading.at, last + 1))
  if not charts.isRead(place) and reading.is_deep:
    deep = some(at)
    return
  if piece.before == Joint.Empty: return
  var marks = Marks(finish: last)
  swap(marks.run, outer.terminals)
  swap(marks.places, outer.places)
  let clash = charts.refusalAfter(terminals, piece.before, piece.start, marks, as_open = true)
  if clash.isSome: at = min(at, clash.get.at)


func add(run: var Run, terminal: Terminal, place: int) =
  ## jmina pa genvla
  run.terminals.add terminal
  run.places.add place


func addPiece(
    run: var Run, terminals: openArray[Terminal], piece: Piece, last: int,
    broken: openArray[Slice[int]], as_broken: bool, closers: openArray[End] = []
) =
  ## jmina le genvla pe le pagbu poi fanmo bu'u `last`
  ##   .i lo pagbu poi se to'e curmi cu se basti pa jufra
  ##   .i se ki'u bo le srera be ri na fanta lo nu tcidu ro drata pagbu
  ##   .i `broken` dunda ro pagbu poi nenri le pagbu zi'e poi se basti ji'a
  ##   .i no valsi poi nenri lo kravla pe `closers` cu se jmina
  func addBroken(run: var Run, terminals: openArray[Terminal], start: int) =
    ## jmina lo genvla poi basti pa pagbu poi se to'e curmi
    if terminals[start].isAmong({Selmaho.I, Selmaho.Niho}): run.add(terminals[start], start)
    run.add(TERMINAL_STATEMENT, -1)

  if piece.is_broken:
    run.addBroken(terminals, piece.start)
    return
  var i = piece.start
  while i <= last:
    var after = i
    for k in countdown(broken.high, 0):  # le fanmo be ro pagbu na mleca le fanmo be le purci
      if broken[k].b < i: break
      if broken[k].a == i and broken[k].b <= last: after = max(after, broken[k].b + 1)
    if after > i and as_broken: run.addBroken(terminals, i)
    else:
      run.is_harmed = run.is_harmed or after > i
      run.add(terminals[i], i)
      after = i + 1
      if terminals[i].isOpener and closers.endAt(i) <= last: after = closers.endAt(i)
    i = after


func toRun(
    terminals: openArray[Terminal], texts: openArray[Text], base, n, m, piece, last: int,
    broken: openArray[Slice[int]], as_broken, is_whole: bool
): Run =
  ## zbasu le genvla pe ro selci'a poi `n` bi'o `m` sinxa ke'a
  ##   .i le genvla cu selfa'o le pagbu po'u `piece` pe `m` noi fanmo bu'u `last`
  ##   .i ro pagbu poi lidne le romoi pagbu be ro selci'a cu se basti lo genvla pe `toContext`
  ##   .i ku'i ro pagbu cu stali va'o lo nu `is_whole` jetnu
  ##   .i lo selci'a poi zo tu'e lidne ke'a cu se tcidu ne'i zo tu'e
  for k in n .. m:
    template pieces: untyped = texts[k].pieces
      ## datcme ro pagbu be le selci'a
    let
      most = (if k < m: pieces.high else: piece)
      finish = (if k < m: texts[k + 1].opener else: last)
      first = (if is_whole and k > base: 0 else: most)
    if k == n:
      result.is_inner = pieces[first].before == Joint.Inner
      if result.is_inner: result.add(TERMINAL_INNER, -1)
    for terminal in pieces[first].before.toContext: result.add(terminal, -1)
    # lo srera pe lo jufra poi lidne le romoi cu se basti ca ro nu troci
    for i in first ..< most:
      result.addPiece(terminals, pieces[i], pieces[i + 1].start - 1, broken, as_broken = true)
    result.addPiece(terminals, pieces[most], finish, broken, as_broken)
  if result.is_inner: result.add(Selmaho.Tuhu.toTerminal, -1)


func addEnds(ends: var seq[End], node: Node, run: Run, last: int) =
  ## jmina le fanmo be ro nenri selci'a poi no famvla poi se ciska cu fanmo ke'a
  ##   .i `node` cu tricu le genvla pe `run` noi fanmo bu'u `last`
  ##   .i lo selci'a poi kuspe le romoi genvla cu ca'o kalri
  ##   .i ki'u bo le nu tcidu cu sisti vi gi'e jdice no fanmo
  if node.is_terminal: return
  node.walkChildren(k, child):
    if not child.is_terminal: ends.addEnds(child, run, last)
    elif run.places[child.at] >= 0 and run.terminals[child.at].isOpener:
      let closer = CLOSERS[OPENERS.find(Selmaho(int(run.terminals[child.at])))].toTerminal
      var is_closed = false
      node.walkChildren(j, other):
        if other.is_terminal and run.terminals[other.at] == closer: is_closed = true
      let after = node.leafLast + 1
      if not is_closed and after < run.terminals.len - ord(run.is_inner):
        ends.add (run.places[child.at], run.places.placeAt(after, last + 1))


func isDeep(charts: var ChartsKept, run: Run): bool =
  ## jdice lo du'u xu kau lo gensu'a poi selvau lo gensu'a cu dukse ne'i le genvla
  let place = charts.readKept(run.terminals, MARK_ENDS)
  not charts.isRead(place) and charts.parts.parts[place].reading.is_deep


func isStuck(charts: var ChartsKept, run: Run, opener: int): bool =
  ## jdice lo du'u xu kau le gerna cu sisti ne'i le nenri selci'a pe le kravla va'o ro fanmo
  ##   .i lo nu sisti bu'u le romoi me zo tu'u poi `toRun` cu jmina ke'a na mapti
  let
    place = charts.readKept(run.terminals, MARK_ENDS)
    most = run.terminals.len - ord(run.is_inner)
  template reading: untyped = charts.parts.parts[place].reading
    ## datcme le jalge
  not reading.is_read and reading.at in run.places.find(opener) + 1 ..< most


func toSolved(run: Run, tree: Node, last: int, ends: openArray[End]): Solved =
  ## zbasu le jalge fi le tricu pe le genvla
  ##   .i lo fanmo be lo selci'a poi se lidne `last` na stali
  ##   .i ki'u bo le selci'a cu ba se tcidu za'u re'u
  var inner: seq[End]
  inner.addEnds(tree, run, last)
  result.least = last + 1
  for (opener, at) in inner:
    if ends.endAt(opener) != at: result.least = min(result.least, at)
  result.ends = ends.filterIt(it.opener <= last and it.opener notin run.places) & inner


func readRun(
    charts: var ChartsKept, run: Run, last: int, ends: openArray[End], mark = MARK_ENDS
): Option[Solved] =
  ## tcidu le genvla gi'e dunda le fanmo be ro nenri selci'a
  ##   .i dunda no da va'o lo nu le gerna cu to'e curmi le genvla
  let place = charts.readKept(run.terminals, mark)
  template tree: untyped = charts.parts.parts[place].tree
    ## datcme le tricu pe le genvla
  if not charts.isRead(place): return
  some(run.toSolved(tree, last, ends))


func solveAt(
    charts: var ChartsKept, terminals: openArray[Terminal], texts: openArray[Text],
    base, n, m, piece, last: int, ends: openArray[End], broken: openArray[Slice[int]],
    lacking: openArray[int], as_broken, is_whole: bool
): Option[Solved] =
  ## facki lo fanmo ta'i lo nu tcidu lo genvla poi fanmo ne'i le pagbu po'u `piece` pe `m`
  ##
  ## ni'o le genvla pe ro selci'a cu se tcidu pu ro drata
  ##   .i no fanmo cu cikre le pagbu va'o lo nu le gerna cu sisti ne'i le selci'a po'u `n`
  ##   .i ki'u bo le genvla pe so'u selci'a cu selfa'o le genvla pe ro selci'a
  ##   .i se ki'u bo pa nu tcidu cu basti lo nu tcidu ta'i ro selci'a
  ##
  ## ni'o ba la'e di'u lo selci'a poi nenri lo selci'a pe `lacking` cu se troci ta'i lo nu cfari
  ##     bu'u ke'a
  ##   .i ki'u bo le genvla pe ro selci'a cu bapli lo nu lo sruri poi na mulno cu cpacu lo valsi
  ##   .i ku'i lo valsi poi ba se ciska cu ka'e mulno gau ri
  ##   .i va'o lo nu ro sruri cu mulno kei le jalge pe ro selci'a cu ponse le romoi fanmo
  ##   .i le jalge poi lo pamoi frica fanmo be ke'a cu romoi cu jinga to `isEarlier` toi
  let run = terminals.toRun(texts, base, base, m, piece, last, broken, as_broken, is_whole)
  if not as_broken and not run.is_harmed: return
  let is_deep = charts.isDeep(run)  # pa tordu genvla ka'e vasru lo mleca gensu'a
  if n > base and not is_deep and charts.isStuck(run, texts[n].opener): return
  result = charts.readRun(run, last, ends)
  for k in countdown(n, base + 1):
    if not is_deep and k - 1 notin lacking: continue
    let
      run = terminals.toRun(texts, base, k, m, piece, last, broken, as_broken, is_whole)
      found = charts.readRun(run, last, ends)
    if found.isSome and (result.isNone or result.get.ends.isEarlier(found.get.ends)):
      result = found


func textsLacking(
    charts: var ChartsKept, terminals: openArray[Terminal], texts: openArray[Text], base: int,
    ends: openArray[End]
): seq[int] =
  ## liste ro selci'a poi sruri lo drata gi'e nitcu lo valsi poi se lidne le nenri selci'a
  for k in base ..< texts.high:
    var
      deep: Option[int]
      at: int
    if charts.judge(
      terminals, texts[k].pieces.itemLast, texts[k + 1].opener, ends, deep, at
    ).isNone:
      result.add k


func isApart(
    charts: var ChartsKept, terminals: openArray[Terminal], text: Text, last: int,
    ends: openArray[End]
): bool =
  ## jdice lo du'u xu kau le romoi pagbu be `text` cu to'e se curmi ki'u po'o lo fanmo poi nenri lo
  ##     pagbu poi lidne
  ##   .i ca la'e di'u le gerna cu curmi le pagbu ta'i lo nu sepli
  let first = text.pieces.itemLast.start
  if not ends.anyIt(it.opener in text.opener + 1 ..< first): return
  charts.isRead(charts.readKept(terminals.toOuter(first .. last, ends).terminals))


func toRegion(
    terminals: openArray[Terminal], piece: Piece, finish: int, closers: openArray[End],
    broken: openArray[Slice[int]]
): Run =
  ## zbasu le genvla pe ro valsi poi se krasi `piece` gi'e fanmo bu'u `finish`
  ##   .i le genvla cu selfa'o lo genvla poi basti ro selci'a poi lidne `piece`
  result.is_inner = piece.before == Joint.Inner
  if result.is_inner: result.add(TERMINAL_INNER, -1)
  for terminal in piece.before.toContext: result.add(terminal, -1)
  result.addPiece(
    terminals, Piece(start: piece.start), finish, broken, as_broken = true, closers
  )
  if result.is_inner: result.add(Selmaho.Tuhu.toTerminal, -1)


func isInner(closers: openArray[End], span: Slice[int], opener: int): bool =
  ## jdice lo du'u xu kau le pagbu cu nenri lo selci'a poi ponse lo famvla gi'e se lidne le kravla
  ##     po'u `opener`
  closers.anyIt(it.opener > opener and span.a in it.opener + 1 ..< it.at)


func isBounded(charts: var ChartsKept, run: Run): bool =
  ## jdice lo du'u xu kau `solveEntire` ka'e tcidu le genvla ca lo tordu temci
  ##   .i lo nu zbasu ro selcmi cu sutra
  ##   .i ku'i lo nu cuxna pa tricu cu masno va'o lo nu so'i cmima cu zvati
  ##   .i no mulcmi cu tcidu lo genvla poi `solveEntire` pu tcidu ke'a to `readKept` toi
  if charts.placeKept(run.terminals, MARK_ENTIRE).isSome: return true
  if run.terminals.len > TERMINALS_ENTIRE_MOST: return false
  charts.ending.is_ending = true
  discard charts.ending.fillSets(run.terminals, is_everywhere = false)
  var count = 0
  for k in 0 ..< charts.ending.sets.len: count += charts.ending.sets[k].len
  count <= ITEMS_ENTIRE_MOST


func solveStopped(
    charts: var ChartsKept, run: Run, count, stop, finish: int, ends: openArray[End]
): Option[Solved] =
  ## facki le fanmo poi curmi ro genvla poi lidne le genvla poi ro cumtricu cu sisti bu'u ke'a
  ##   .i `count` cu du le stuna'u pe le genvla
  ##   .i `stop` cu du le stuzi pe le genvla
  ##   .i lo mecraigenvla poi no da ciska ke'a cu mulno gau le lidne to `addRests` toi
  ##   .i ki'u bo lo mulno tricu po'o cu dunda le fanmo
  var
    completed = run
    trees: seq[Node]
  charts.ending.is_ending = true
  discard charts.ending.refusalWhole(run.terminals)
  completed.is_inner = false
  completed.terminals.setLen(count)
  completed.places.setLen(count)
  completed.terminals.addRests(charts.ending.sets)
  for k in count ..< completed.terminals.len: completed.places.add -1
  if not charts.ending.readWhole(completed.terminals, trees).is_read: return
  var solved = completed.toSolved(trees[0], finish, ends)
  (solved.least, solved.stop) = (finish + 1, stop)
  for (opener, at) in solved.ends:
    if ends.endAt(opener) != at: solved.least = min(solved.least, at)
  some(solved)


func solveEntire(
    charts: var ChartsKept, terminals: openArray[Terminal], texts: openArray[Text],
    base, n, last, at: int, part: Slice[int], ends, closers: openArray[End],
    broken: openArray[Slice[int]], is_refused: bool, solved: var Option[Solved]
): bool =
  ## facki le fanmo poi `solve` cu sisku ke'a ta'i lo nu pa mulcmi cu tcidu ro genvla pe le selci'a
  ##     po'u `base`
  ##   .i le jalge cu du `false` va'o lo nu le selci'a cu clani
  ##   .i ca la'e di'u `solve` cu sisku
  ##   .i ki'u bo pa lerfu poi se ciska ne'i pa clani selci'a cu rinka lo nu tcidu ro bavla'i genvla
  ##   .i le romoi pagbu cu fanmo bu'u `last`
  ##   .i le gerna cu sisti bu'u `at` ca lo nu tcidu le pagbu
  ##
  ## ni'o le mulcmi cu djuno ro fanmo ca lo nu `solve` cu troci so'u ri
  ##   .i se ki'u bo ro srera cu zvati le pamoi genvla poi ro cumtricu cu sisti bu'u ke'a
  ##   .i le gerna cu tcidu ji'a lo genvla poi bavla'i le pagbu
  ##   .i ki'u bo lo bavla'i ka'e galfi lo fanmo
  ##   .i ro selci'a poi lo famvla poi se ciska cu fanmo ke'a cu se tcidu ta'i lo nu sepli
  ##   .i se ki'u bo no valsi poi nenri ri cu se jmina to `closers` toi
  ##
  ## ni'o va'o lo nu la'e di'u cu fliba kei lo famvla ka'e fanmo lo sruri
  ##   .i se ki'u bo le mulcmi cu tcidu ro valsi pe le mulno pagbu
  ##   .i va'o lo nu la'e di'u ji'a cu fliba kei le mulcmi cu tcidu ro valsi poi na zmadu `last`
  ##   .i lo jufra poi se to'e curmi cu se basti va'o lo nu le jufra na nenri lo selci'a poi ponse
  ##       lo famvla
  ##   .i ba bo le fanmo cu curmi ro genvla poi lidne le srera to `solveStopped` toi
  ##   .i no da se facki va'o lo nu le re srera cu zvati pa stuzi
  let
    inner = texts[base].pieces.itemLast
    finish = (if base == 0: part.b else: closers.endAt(texts[base].opener) - 1)
  var
    run: Run
    start = base  # le selci'a poi se tcidu
    count, stop = 0  # le stuna'u .e le stuzi pe le genvla poi ro cumtricu cu sisti bu'u ke'a
  while is_refused:
    let first = (if start == base: inner else: texts[start].pieces[0])
    run = terminals.toRegion(first, finish, closers, broken)
    if not charts.isBounded(run): return false
    let place = charts.readKept(run.terminals, MARK_ENTIRE)
    template reading: untyped = charts.parts.parts[place].reading
      ## datcme le jalge
    if reading.is_read:
      solved = charts.readRun(run, finish, ends, MARK_ENTIRE)
      if solved.isSome: solved.get.stop = finish + 1
      return true
    if reading.is_deep: return false
    count = reading.at
    stop = run.places.placeAt(count, finish + 1)
    # lo srera pe lo sruri ge'u poi lidne lo nenri selci'a cu mipri le srera pe ri
    if start == n or stop > texts[start + 1].opener: break
    inc start

  if closers.len > 0:
    let whole = terminals.toRegion(texts[0].pieces[0], part.b, [], [])
    if not charts.isBounded(whole): return false
    solved = charts.readRun(whole, part.b, ends, MARK_ENTIRE)
    if solved.isSome:
      solved.get.stop = int.high
      return true
    for as_harmed in [false, true]:
      # lo srera ne'i lo selci'a poi ponse lo famvla cu pamoi fi'o na se basti
      let replaced = broken.filterIt(
        not closers.isInner(it, texts[base].opener) or
        (as_harmed and it.a < texts[n].pieces.itemLast.start)
      )
      if (if as_harmed: replaced.len == 0 else: broken.len == 0): continue
      let passed = terminals.toRegion(inner, last, [], replaced)
      if not charts.isBounded(passed): return false
      solved = charts.readRun(passed, last, ends, MARK_ENTIRE)
      if solved.isSome: return true
  if is_refused and stop > at: solved = charts.solveStopped(run, count, stop, finish, ends)
  true


func solve(
    charts: var ChartsKept, terminals: openArray[Terminal], texts: openArray[Text],
    base, n, last: int, ends: openArray[End], broken: openArray[Slice[int]], is_refused: bool
): Option[Solved] =
  ## facki lo drata fanmo poi le gerna cu curmi le romoi pagbu be le selci'a po'u `n` ku'o ki'u ke'a
  ##   .i le pagbu cu fanmo bu'u `last`
  ##   .i ro selci'a poi zmadu `n` cu fanmo bu'u `last` gi'e ka'e fanmo pu ri
  ##   .i no selci'a poi na zmadu `base` cu ka'e fanmo
  ##
  ## ni'o le fancu cu se pilno va'o po'o lo nu le selci'a cu clani to `solveEntire` toi
  ##
  ## ni'o pa nu tcidu cu dunda ro stuzi poi lo fanmo cu ka'e zvati ke'a
  ##   .i ki'u bo le javni cu curmi lo nu lo famvla cu selcau
  ##   .i `MARK_ENDS` cu rinka lo nu le tricu cu ponse le romoi stuzi
  ##
  ## ni'o va'o lo nu le sruri cu nitcu lo valsi poi se lidne le nenri selci'a kei lo pagbu poi lidne
  ##     le romoi pagbu cu ka'e vasru le fanmo
  ##   .i se ki'u bo ro pagbu cu se troci
  ##   .i le nu troci cu krasi le romoi pagbu gi'e fanmo ca lo nu lo fanmo cu nenri le pagbu poi se
  ##       troci
  ##   .i ki'u bo ro fanmo poi nenri lo pagbu poi lidne cu lidne le go'i
  ##   .i ro pagbu cu se tcidu ta'i lo nu sepli
  ##   .i se ki'u bo pa nu galfi cu rinka lo nu le gerna cu tcidu so'u pagbu po'o to `readKept` toi
  ##   .i ku'i va'o lo nu re sruri cu nitcu lo valsi kei ro valsi cu se tcidu ji'a ta'i pa nu tcidu
  ##   .i ki'u bo le fanmo be le re nenri cu ka'e zvati re pagbu
  ##   .i le mulno nu tcidu na basti le drata nu tcidu
  ##   .i ki'u bo pa srera ne'i ri cu ka'e mipri lo fanmo poi cikre
  ##
  ## ni'o `broken` dunda ro jufra poi se to'e curmi
  ##   .i ro valsi be ro jufra cu se troci
  ##   .i ki'u bo lo famvla poi fanmo le selci'a poi vasru lo srera cu ka'e fanmo lo sruri
  ##   .i se ki'u bo lo genvla poi vasru no srera na se troci to `Run.is_harmed` toi
  ##   .i ba bo pa jufra poi no da ciska ke'a cu basti ro jufra poi se to'e curmi
  ##   .i se ki'u bo lo srera poi stali na fanta lo nu facki lo romoi stuzi
  ##   .i va'o lo nu `is_refused` na jetnu kei le gerna cu curmi le romoi pagbu gi'e nitcu no drata
  ##       fanmo
  let lacking = charts.textsLacking(terminals, texts, base, ends)
  for as_broken in [false, true]:
    if (if as_broken: not is_refused else: broken.len == 0): continue
    # troci ro pagbu pe ro selci'a
    #   .i lo pagbu poi se to'e curmi cu se basti fi ro selci'a poi nenri ke'a
    #   .i le romoi pagbu cu vasru le bavla'i selci'a va'o lo nu le gerna cu to'e curmi le pagbu
    var
      most = texts.high
      is_partial = false  # le jalge cu selzba fi lo pagbu poi lidne le romoi
    while (n + 1 ..< most).anyIt(texts[it].pieces.itemLast.is_broken): dec most
    block parts:
      for m in countdown(most, n):
        let has_inner = m < texts.high and not texts[m].pieces.itemLast.is_broken
        for p in countdown(texts[m].pieces.high - ord(has_inner), 0):
          # lo pagbu poi lidne le romoi pagbu pe `n` cu xagzengau po'o lo jalge poi pu se facki
          if m == n and p < texts[m].pieces.high and result.isNone: break parts
          let
            finish = (if p < texts[m].pieces.high: texts[m].pieces[p + 1].start - 1 else: last)
            found = charts.solveAt(
              terminals, texts, base, n, m, p, finish, ends, broken, lacking, as_broken,
              is_whole = false
            )
          if found.isSome and (result.isNone or result.get.ends.isEarlier(found.get.ends)):
            result = found
          # ro fanmo poi nenri lo pagbu poi lidne cu lidne ro fanmo poi nenri le pagbu
          if result.isSome and result.get.least >= texts[m].pieces[p].start:
            is_partial = finish < last
            if not is_partial: return
            break parts

    # troci ro valsi pe ro selci'a
    #   .i lo fanmo poi nenri lo pagbu poi lidne cu ka'e fanta lo nu tcidu lo bavla'i pagbu
    if is_partial or lacking.anyIt(it in base + 1 ..< most) or
        (result.isNone and is_refused and charts.isApart(terminals, texts[n], last, ends)):
      let found = charts.solveAt(
        terminals, texts, base, n, most, texts[most].pieces.high, last, ends, broken, lacking,
        as_broken, is_whole = true
      )
      if found.isSome and
          (result.isNone or is_partial or result.get.ends.isEarlier(found.get.ends)):
        result = found
    if result.isSome: return


func textClosed(
    texts: openArray[Text], terminals: openArray[Terminal], n, i: int
): Option[int] =
  ## dunda le selci'a poi le famvla pe `i` cu fanmo ke'a
  ##   .i `n` cu du le romoi selci'a poi ca'o kalri
  ##   .i dunda no da va'o lo nu le genvla cu fanmo no selci'a
  if not terminals[i].isCloser: return
  let opener = OPENERS[CLOSERS.find(Selmaho(int(terminals[i])))].toTerminal
  for k in countdown(n, 1):
    if terminals[texts[k].opener] == opener: return some(k)


func settle(
    charts: var ChartsKept, terminals: openArray[Terminal], before: Joint, part: Slice[int],
    least: int, is_brief = false
): Settled =
  ## facki le fanmo be ro nenri selci'a pe pa pagbu be le mulselci'a be'o .e le fanmo be le pagbu
  ##   .i le pagbu cu ka'e fanmo pu `part.b` ki'u lo nu pa nenri selci'a cu fanmo pu lo krasi be lo
  ##       jufra
  ##   .i ku'i le pagbu cu bilga lo nu vasru le genvla po'u `least`
  ##
  ## ni'o le fancu cu cadzu ro genvla gi'e ralte ro selci'a poi ca'o kalri
  ##   .i ro pagbu be ro selci'a cu se tcidu ca lo nu le pagbu cu mulno to `judge` toi
  ##   .i ca lo nu le gerna cu to'e curmi pa pagbu kei le fancu cu sisku lo drata fanmo to `solve`
  ##       toi
  ##   .i ba bo le fancu cu xruti le krasi be le pagbu
  ##   .i va'o lo nu no fanmo cu cikre kei le srera cu nenri le pagbu po'o
  ##   .i se ki'u bo ro bavla'i pagbu cu se tcidu ji'a
  ##   .i ro nu xruti cu muvgau pa fanmo lo stuzi poi lidne gi'a zenba `reached`
  ##   .i se ki'u bo le fancu cu ba fanmo to `isTaken` toi
  ##
  ## ni'o lo selci'a poi lo famvla cu fanmo ke'a cu ka'e fanmo pu le famvla va'o po'o lo nu le gerna
  ##     cu curmi le mulno pagbu poi vasru le famvla
  ##   .i ki'u bo le famvla cu ba fanmo lo sruri
  ##   .i `base` cu du le romoi selci'a poi go'i
  ##   .i `Harm.Closed` cu rinka lo nu le mulno pagbu cu se tcidu za'u re'u
  ##
  ## ni'o va'o lo nu `is_brief` jetnu kei le fancu cu sisti bu'u le pamoi srera poi no fanmo ka'e
  ##     cikre ke'a
  ##   .i `mark` cu sisku za'u re'u gi'e no roi pilno `is_brief`
  ##   .i ki'u bo ca la'e di'u lo tordu pagbu poi se curmi cu snada
  let free = terminals.openersFree(part, result.deep)
  (result.is_read, result.finish, result.at) = (true, part.b, int.high)
  if free.len == 0: return
  result.deep = none(int)
  var
    closers = terminals.closersFound(part, result.ends)
    texts = @[Text(opener: part.a - 1, pieces: @[Piece(start: part.a, before: before)])]
    n = 0  # le romoi selci'a poi ca'o kalri
    i = part.a
    at_closed = -1  # le stuzi poi le romoi nu fanmo pa pagbu cu fasnu bu'u ke'a
    n_closed = 0  # le romoi selci'a poi pu ca'o kalri bu'u `at_closed`
    broken: seq[Slice[int]]  # ro pagbu poi se to'e curmi
    stops: seq[int]  # le stuzi poi le gerna cu sisti bu'u ke'a ne'i ro pagbu pe `broken`
    reached = 0  # le traji be lo'i me `Solved.stop`
  while true:
    template text: untyped = texts[n]
      ## datcme le romoi selci'a poi ca'o kalri
    template piece: untyped = text.pieces[text.pieces.high]
      ## datcme le romoi pagbu be le selci'a
    template isTaken(solved: Option[Solved]): bool =
      ## xruti le krasi be le pagbu poi le fanmo cu cnino ne'i ke'a
      ##   .i jetnu va'o po'o lo nu pa fanmo cu muvdu fi lo purci kei .a lo nu le gerna cu tcidu
      ##       za'u genvla
      let is_taken =
        solved.isSome and (solved.get.ends.isEarlier(result.ends) or solved.get.stop > reached)
      if is_taken:
        let least = solved.get.least
        result.ends = solved.get.ends
        closers = terminals.closersFound(part, result.ends)
        reached = max(reached, solved.get.stop)
        while text.opener >= least: dec n
        while text.pieces.len > 1 and piece.start >= least: text.pieces.setLen(text.pieces.high)
        for k in 1 .. n: texts[k].is_free = closers.endAt(texts[k].opener) == int.high
        piece = Piece(start: piece.start, before: piece.before)
        (i, at_closed) = (piece.start, -1)
        for k in countdown(broken.high, 0):
          if broken[k].a < i: continue
          broken.delete k
          stops.delete k
      is_taken
    var base = n  # le romoi selci'a poi lo famvla cu fanmo ke'a
    while base > 0 and texts[base].is_free: dec base
    let
      closed = (if i > part.b: none(int) else: texts.textClosed(terminals, n, i))
      is_ended = n > 0 and result.ends.endAt(text.opener) <= i
      is_over = i > part.b or is_ended or closed.isSome
      is_cut = not is_over and i > piece.start and (n > 0 or i > least) and
        terminals.isCutAt(i, some(terminals[i - 1]))
    if not is_over and not is_cut:
      if terminals[i].isOpener:
        texts.setLen(n + 1)
        if n == NESTS_MOST:
          # pa mulcmi cu curmi za'u kravla
          var solved: Option[Solved]
          if not charts.solveEntire(
            terminals, texts, base, n, i - 1, i, part, result.ends, closers, broken,
            is_refused = true, solved
          ): result.is_long = true
          if solved.isTaken: continue
          result.deep = some(i)
          return
        texts.add Text(
          opener: i, is_free: closers.endAt(i) == int.high, pieces: @[terminals.pieceFirst(i)]
        )
        inc n
      inc i
      continue

    # tcidu le pagbu gi'a sisku lo drata fanmo
    if at_closed != i: (at_closed, n_closed) = (i, n)
    var at: int
    let next = charts.judge(terminals, piece, i - 1, result.ends, result.deep, at)
    if result.deep.isSome: return
    # sisti va'o lo nu no fanmo ka'e cikre le pamoi srera
    #   .i va'o lo nu ro selci'a cu vasru pa pagbu kei `isPassed` .e `solve` cu tcidu le mintu
    #   .i se ki'u bo ca la'e di'u po'o `isPassed` cu lidne `solve`
    let is_single = texts.allIt(it.pieces.len == 1)
    template stopFinal(should_read: bool) =
      ## sisti va'o lo nu `refusalFinal` cu dunda pa srera
      if next.isNone and is_brief and broken.len == 0:
        result.refused = charts.refusalFinal(
          terminals, texts, n, part, i - 1, result.ends, should_read
        )
        if result.refused.isSome:
          result.is_read = false
          return
    stopFinal(should_read = is_single)
    if next.isNone or piece.harm == Harm.Closed:
      texts.setLen(n_closed + 1)
      var solved: Option[Solved]
      if not charts.solveEntire(
        terminals, texts, base, n, i - 1, at, part, result.ends, closers, broken,
        is_refused = next.isNone, solved
      ):
        result.is_long = true
        solved = charts.solve(
          terminals, texts, base, n, i - 1, result.ends, broken, is_refused = next.isNone
        )
      if solved.isTaken: continue
    # va'o lo nu no bavla'i genvla cu stali kei lo nu tcidu ro genvla cu masno zmadu
    if not is_single and i <= part.b: stopFinal(should_read = true)
    if next.isNone:
      (piece.is_broken, piece.harm) = (true, max(piece.harm, Harm.Free))
      broken.add piece.start .. i - 1
      stops.add at
    result.is_read = broken.len == 0
    result.at = (if stops.len > 0: stops.min else: int.high)

    # krasi le bavla'i pagbu
    if is_cut:
      if n == 0:
        result.finish = i - 1
        return
      let joint = next.get(Joint.Statement)
      if joint.isClash(terminals[i]):  # ro pagbu cu lidne lo jufra
        text.pieces = @[terminals.pieceFirst(text.opener)]
      else: text.pieces.add Piece(start: i, before: joint)
      inc i
      continue

    # fanmo le selci'a gi'e xruti le sruri
    if n == 0: return
    var harm = Harm.None
    for k in 0 ..< text.pieces.len: harm = max(harm, text.pieces[k].harm)
    if harm == Harm.Free and not text.is_free: harm = Harm.Closed
    if closed == some(n) and not is_ended: inc i
    dec n
    piece.harm = max(piece.harm, harm)



#[ ni'o ni'o ni'o lo tricu pe lo nenri selci'a ]#

func addInner(nodes: var seq[Node], inner: var seq[Node], is_text: bool) =
  ## jmina le tricu pe pa nenri selci'a le panzi be le sruri
  ##   .i le nenri be zo tu'e cu me `text-1`
  ##   .i se ki'u bo ro panzi be le me `text` cu se jmina va'o lo nu `is_text` na jetnu
  ##   .i lo srejge cu se jmina ta'i lo mulno
  for i in 0 ..< inner.len:
    if is_text or inner[i].stop.isSome: nodes.add move(inner[i])
    else:
      for k in 0 ..< inner[i].children.len: nodes.add move(inner[i].children[k])


func addGrafted(nodes: var seq[Node], source: Node, outer: var Outer): int =
  ## fukpi `source` noi tricu `outer.terminals` ku'o fi `nodes` gi'e punji ro nenri selci'a
  ##   .i le tricu pe pa nenri selci'a cu basti pa jgena poi vasru no valsi zi'e poi se lidne le
  ##       kravla
  ##   .i lo famvla poi no da ciska ke'a na se fukpi
  ##   .i le jalge cu te kancu lo jvasni
  if source.is_terminal:
    if outer.places[source.at] < 0: return 0
    nodes.add Node(is_terminal: true, at: outer.places[source.at])
    return 1
  nodes.add Node(is_terminal: false, number: source.number)
  template children: untyped = nodes[nodes.high].children
    ## sinxa lo panzi be le cnino jgena
  var is_grafted = false  # le bavla'i panzi cu se basti
  source.walkChildren(k, child):
    if is_grafted:
      let is_text = child.isRule(RULE_TEXT)
      result = max(result, outer.levels[outer.count] - ord(not is_text))
      children.addInner(outer.inner[outer.count], is_text)
      inc outer.count
      is_grafted = false
      continue
    result = max(result, children.addGrafted(child, outer))
    if not child.is_terminal or outer.count == outer.nests.len: continue
    if outer.places[child.at] != outer.nests[outer.count].opener: continue
    if outer.nests[outer.count].isEmpty: inc outer.count else: is_grafted = true
  inc result


func addIslandsGrafted(nodes: var seq[Node], islands: openArray[Node], outer: var Outer): int =
  ## fukpi ro ricpau be pa srejge fi `nodes` gi'e punji ro nenri selci'a
  ##   .i le tricu pe pa nenri selci'a cu ka'e se lidne le kravla ne'i le srejge
  ##   .i le jalge cu te kancu lo jvasni
  for k in 0 ..< islands.len:
    result = max(result, nodes.addGrafted(islands[k], outer))
    if not islands[k].is_terminal or outer.count == outer.nests.len: continue
    if outer.places[islands[k].at] != outer.nests[outer.count].opener: continue
    result = max(result, outer.levels[outer.count])
    nodes.addInner(outer.inner[outer.count], is_text = true)
    inc outer.count


func buildText(
    charts: var ChartsKept, terminals: openArray[Terminal], nest: Nest, ends: openArray[End],
    nodes: var seq[Node]
): Marks
  ## zbasu le tricu pe pa nenri selci'a gi'e jmina le tricu `nodes`
  ##   .i ro pagbu be le nenri selci'a cu se tcidu ta'i lo nu sepli
  ##   .i ro porsi be lo pagbu poi vasru no srejge cu jorne ta'i pa tricu
  ##   .i lo pagbu poi se to'e curmi cu srejge vo'a po'o


func buildPart(
    charts: var ChartsKept, terminals: openArray[Terminal], before: Joint, part: Slice[int],
    ends: openArray[End], nodes: var seq[Node], marks: var Marks
) =
  ## zbasu le tricu pe pa pagbu gi'e jmina le tricu `nodes`
  ##   .i `ends` dunda le fanmo be ro nenri selci'a poi no famvla cu fanmo ke'a to `settle` toi
  ##   .i le gerna cu tcidu le pagbu secau ro nenri selci'a
  ##   .i va'o lo nu le gerna cu to'e curmi kei le tricu cu srejge gi'e vasru ro ricpau
  ##   .i `marks` cu kunti ca lo krasi
  ##   .i ki'u bo pa jalge be lo fancu cu se fukpi ne'i `JavaScript`
  var outer = terminals.toOuter(part, ends)
  marks.finish = part.b

  # zbasu le tricu pe ro nenri selci'a
  for n in 0 ..< outer.nests.len:
    if outer.nests[n].isEmpty: continue
    let inner = charts.buildText(terminals, outer.nests[n], ends, outer.inner[n])
    marks.deep = inner.deep
    if marks.deep.isSome: return
    if inner.refused.isSome: marks.refused.note(inner.refused.get)
    outer.levels[n] = inner.levels

  # le tricu be le sruri be lo srera cu se tcidu no da
  #   .i ku'i le sruri cu ka'e vasru pa srera poi lidne
  if charts.is_bare and marks.refused.isSome:
    # `judge` .a pa purci selci'a ka'e pu tcidu le sruri
    #   .i `refusalWhole` cu cusku no da lo nu lo gensu'a poi selvau lo gensu'a cu dukse
    let place = charts.placeKept(outer.terminals)
    template kept: untyped = charts.parts.parts[place.get].reading
      ## datcme le jalge pe le sruri
    var refusal =
      if place.isNone: charts.nested.refusalWhole(outer.terminals)
      elif kept.is_read or kept.is_deep: none(ReadingGrammar)
      else: some(kept)
    if refusal.isSome:
      refusal.get.at = outer.places.placeAt(refusal.get.at, marks.finish + 1)
      refusal.get.opened = outer.places.placeAt(refusal.get.opened, marks.finish + 1)
      marks.refused.note(refusal.get)
    nodes.add Node(is_terminal: false, number: 0)
    var children: seq[Node]
    nodes[nodes.high].fillError(marks.refused.get, children)
    swap(marks.run, outer.terminals)
    swap(marks.places, outer.places)
    return

  let place = charts.readJoined(before, outer.terminals)
  template kept: untyped = charts.parts.parts[place]
    ## datcme le jalge pe le genvla
  if not charts.is_bare and not charts.isRead(place) and kept.islands.len == 0:
    var islands: seq[Node]
    islands.addRemains(
      charts.everywhere, kept.reading, outer.terminals, 0 .. outer.terminals.high
    )
    swap(kept.islands, islands)
  if charts.isRead(place): marks.levels = nodes.addGrafted(kept.tree, outer)
  else:
    var
      children: seq[Node]
      refusal = kept.reading
    refusal.at = outer.places.placeAt(refusal.at, marks.finish + 1)
    refusal.opened = outer.places.placeAt(refusal.opened, marks.finish + 1)
    marks.levels = children.addIslandsGrafted(kept.islands, outer) + 1
    nodes.add Node(is_terminal: false, number: 0)
    nodes[nodes.high].fillError(refusal, children)
    marks.refused.note(refusal)
  if marks.levels > LEVELS_MOST: marks.deep = some(outer.nests[outer.levels.maxIndex].opener + 1)
  swap(marks.run, outer.terminals)
  swap(marks.places, outer.places)


func joinedAfter(node: Node, before: Joint, terminals: openArray[Terminal]): Option[Joint] =
  ## dunda le klesi be le selci'a ca lo nu le pagbu ba jorne to `joined` toi
  ##   .i lo srejge cu jorne no da
  if node.stop.isSome: none(Joint) else: before.joined(terminals, node)


func joinedPart(
    charts: var ChartsKept, node: Node, before: Joint, terminals: openArray[Terminal], first: int,
    marks: var Marks
): Option[Joint] =
  ## dunda le klesi be le selci'a ca lo nu le pagbu poi krasi bu'u `first` cu jorne
  ##   .i le tricu pe lo pagbu poi vasru lo srera na se zbasu va'o lo nu `charts.is_bare` jetnu
  ##   .i ki'u bo le gerna cu tcidu le genvla be le sruri be le srera
  ##   .i ku'i le jalge poi stali cu banzu va'o lo nu `judge` pu tcidu le mintu genvla
  if not (charts.is_bare and marks.refused.isSome): return node.joinedAfter(before, terminals)
  let place = charts.placeKept(marks.run)
  if place.isSome and charts.isJoined(place.get, before, marks.run): return some(Joint.Statement)
  if before != Joint.Empty and (
    before.isClash(terminals[first]) or
    charts.refusalAfter(terminals, before, first, marks).isSome
  ): return none(Joint)
  some(Joint.Statement)


func refuse(node: var Node, refusal: ReadingGrammar) =
  ## basti le tricu lo srejge poi vasru le tricu
  ##   .i lo srejge cu dunda ro panzi be vo'a le basti
  ##   .i lo srejge poi sisti pu `refusal.at` cu stali
  if node.stop.isSome and node.stop.get.at < refusal.at: return
  var children: seq[Node]
  if node.stop.isSome: swap(children, node.children)
  else: children.add move(node)
  node = Node(is_terminal: false, number: 0)
  node.fillError(refusal, children)


func buildText(
    charts: var ChartsKept, terminals: openArray[Terminal], nest: Nest, ends: openArray[End],
    nodes: var seq[Node]
): Marks =
  let before_text = terminals.toJoint(nest.opener)
  var
    joint = before_text
    joint_trees = Joint.Empty
    trees: seq[Node]
    passed = 0
  template restart() =
    ## vimcu ro tricu poi denpa
    trees.setLen(0)
    (joint_trees, passed) = (Joint.Empty, 0)
  template flush() =
    ## jorne ro tricu poi denpa gi'e jmina le jalge `nodes`
    if trees.len > 0:
      let is_joined = terminals.join(trees, nodes)
      doAssert is_joined, "ro pagbu cu bilga lo nu jorne"
    restart()
  for part in terminals.toParts(nest.opener + 1, nest.finish, [], ends, is_nested = true).parts:
    var
      (first, before) = (part.a, joint)
      built: seq[Node]
      marks: Marks
      clash: Option[ReadingGrammar]
    if joint.isClash(terminals[part.a]):  # ro pagbu cu lidne lo jufra
      (first, before) = (nest.opener + 1, before_text)
      charts.buildPart(terminals, before, first .. part.b, ends, built, marks)
      result.deep = marks.deep
      if result.deep.isSome: return
      if charts.joinedPart(built[0], before, terminals, first, marks).isSome:
        restart()
      else:
        # le pamoi pagbu pu jorne
        #   .i se ki'u bo zo tu'e na se nitcu
        clash = charts.refusalAfter(terminals, Joint.Empty, first, marks)
        (first, before, marks) = (part.a, joint, Marks())
        built.setLen(0)
    if built.len == 0:
      charts.buildPart(terminals, before, part, ends, built, marks)
    result.deep = marks.deep
    if trees.len > 0: passed += marks.run.count(Selmaho.Niho.toTerminal)
    if result.deep.isNone and passed + marks.levels > LEVELS_MOST: result.deep = some(part.a)
    if result.deep.isSome: return
    result.levels = max(result.levels, passed + marks.levels)
    if marks.refused.isSome: result.refused.note(marks.refused.get)

    # facki lo du'u xu kau le pagbu cu jorne
    let next = charts.joinedPart(built[0], before, terminals, first, marks)
    if next.isNone and before != Joint.Empty:
      if clash.isNone: clash = charts.refusalAfter(terminals, before, first, marks)
      doAssert clash.isSome or built[0].stop.isSome, "lo krinu cu bilga lo nu zvati"
      if clash.isSome:
        built[0].refuse(clash.get)
        inc result.levels
        result.refused.note(clash.get)
    joint = next.get(Joint.Statement)

    if built[0].stop.isSome:
      flush()
      nodes.add move(built[0])
    else:
      var next = joint_trees.joined(terminals, built[0])
      if next.isNone:
        flush()
        next = Joint.Empty.joined(terminals, built[0])
      joint_trees = next.get
      trees.add move(built[0])
  flush()



#[ ni'o ni'o ni'o lo mulselci'a ]#

type Marked = object
  ## le jalge be lo nu zbasu le tricu pe ro pagbu be le mulselci'a
  ##   .i `spans` dunda le genvla pe ro tricu
  ##   .i `joints` dunda le klesi be le selci'a poi lidne ro tricu
  ##   .i `refused` cu du le pamoi nu to'e curmi
  ##   .i `clash` cu du le pamoi nu to'e curmi lo pagbu poi se curmi ta'i lo nu sepli
  nodes: seq[Node]
  spans: seq[Slice[int]]
  joints: seq[Joint]
  refused: Option[ReadingGrammar]
  clash: Option[ReadingGrammar]


func markPart(
    charts: var ChartsKept, terminals: openArray[Terminal], before: Joint, part: Slice[int],
    least: int, is_kept, is_joining: bool, node: var Node, marks: var Marks
) =
  ## zbasu le tricu pe pa pagbu be le mulselci'a
  ##   .i va'o lo nu no nenri selci'a cu zvati .e lo nu `is_kept` na jetnu kei `charts` cu ralte le
  ##       mulcmi po'o
  ##   .i va'o lo nu lo gensu'a cu dukse kei lo srejge cu vasru le genvla po'o
  var
    nodes: seq[Node]
    refusal: ReadingGrammar
  if part.len == 0 or (not is_kept and terminals.nests(part).allIt(it.isEmpty)):
    refusal = charts.whole.readWhole(terminals.toOpenArray(part.a, part.b), nodes)
    marks.finish = part.b
    if refusal.is_read and is_joining and before in JOINTS_CONTEXT and
        nodes[0].joinedAfter(before, terminals.toOpenArray(part.a, part.b)).isNone:
      # `readJoined` cu tcidu le pagbu ba lo jufra gi'a tcidu ri ne'i zo tu'e
      charts.markPart(terminals, before, part, least, is_kept = true, is_joining, node, marks)
      return
    if refusal.is_read:
      node.take(nodes[0])
      node.shift(part.a)
      return
    refusal.at += part.a
    refusal.opened += part.a
    if not charts.is_bare: nodes.addRemains(charts.everywhere, refusal, terminals, part)
  else:
    let settled = charts.settle(terminals, before, part, least, is_brief = charts.is_bare)
    if settled.refused.isSome:
      marks.finish = part.b
      marks.refused = settled.refused
      var outer = terminals.toOuter(part, settled.ends)
      swap(marks.run, outer.terminals)
      swap(marks.places, outer.places)
      node.fillError(marks.refused.get, nodes)
      return
    marks.deep = settled.deep
    if marks.deep.isNone:
      charts.buildPart(
        terminals, before, part.a .. settled.finish, settled.ends, nodes, marks
      )
    if marks.deep.isNone:
      node.take(nodes[0])
      return
    marks.finish = part.b
    refusal = marks.deep.get.refusalDeep
    nodes.setLen(0)
    nodes.addTerminals(part.a, part.b + 1)
  node.fillError(refusal, nodes)
  marks.refused = some(refusal)


func isEndedAt(node: Node, opener, last: int): bool =
  ## jdice lo du'u xu kau le nenri selci'a pe `opener` cu fanmo bu'u le genvla po'u `last`
  if node.is_terminal: return false
  node.walkChildren(k, child):
    if child.is_terminal and child.at == opener: return node.leafLast == last
    if child.isEndedAt(opener, last): return true


func isOpenAfter(terminals: openArray[Terminal], tree: Node, span: Slice[int]): bool =
  ## jdice lo du'u xu kau le bavla'i pagbu cu ka'e nenri lo kravla pe le pagbu po'u `span`
  ##   .i jetnu va'o lo nu no famvla cu fanmo le kravla kei .e lo nu le nenri selci'a cu selfa'o le
  ##       fanmo be le pagbu
  for opener in terminals.unclosed(span.a, span.b + 1):
    if tree.isEndedAt(opener, span.b): return true


func startWide(
    terminals: openArray[Terminal], marked: Marked, clean, zone: int, joint: Joint,
    part: Slice[int]
): int =
  ## dunda le pamoi pagbu poi pa clani nu tcidu cu krasi ke'a ki'u lo nu `part` cu se to'e curmi
  ##   .i `joint` cu klesi ro pagbu poi lidne
  ##   .i `clean` cu du le pamoi pagbu poi se lidne le romoi srera
  ##   .i ki'u bo lo srera cu zvati ro clani poi vasru ke'a
  ##   .i ku'i va'o lo nu no jufra cu lidne `part` kei le nu tcidu cu krasi `zone`
  ##   .i ki'u bo ca la'e di'u le me zo coi ka'e curmi pa jufra to `isClash` toi
  ##   .i dunda le te kancu be ro pagbu va'o lo nu no pagbu cu vasru lo kravla poi claxu lo famvla
  var deep: Option[int]
  result = marked.nodes.len
  for n in countdown(marked.nodes.high, clean):
    if terminals.openersFree(marked.spans[n], deep).len > 0: result = n
  if joint notin JOINTS_CONTEXT and terminals.openersFree(part, deep).len > 0:
    result = min(result, zone)


func startAgain(
    terminals: openArray[Terminal], marked: Marked, first: int, joint: Joint, part: Slice[int]
): Option[int] =
  ## dunda le pagbu poi pa nu tcidu za'u re'u cu krasi ke'a ki'u lo nu `part` cu se to'e curmi
  ##   .i `first` cu du le pamoi pagbu poi ka'e go'i
  ##   .i dunda no da va'o lo nu no pagbu cu mapti
  ##   .i `joint` cu klesi ro pagbu poi lidne
  var deep: Option[int]
  if joint notin JOINTS_CONTEXT:
    if first <= marked.nodes.high and
        terminals.openersFree(marked.spans[first].a .. part.b, deep).len > 0: return some(first)
    return
  for n in countdown(marked.nodes.high, first):
    if terminals.openersFree(marked.spans[n], deep).len > 0: return some(n)


func reach*(terminals: openArray[Terminal]): int =
  ## kancu ro genvla poi lidne le pamoi genvla poi ro cumtricu cu sisti bu'u ke'a
  ##   .i le jalge cu du le te kancu be ro genvla va'o lo nu le gerna cu curmi ri
  ##   .i pa mulcmi cu tcidu ro genvla gi'e zbasu no tricu
  ##   .i se ki'u bo lo drata proga ka'e karbi so'i lo basti be pa valsi ca lo tordu temci
  ##   .i lo famvla ka'e fanmo lo bartu selci'a ja'i le gerna
  ##   .i ki'u bo le jalge na mleca `ReadingGrammar.at` pe `readGrammar`
  var chart: Chart
  let refusal = chart.refusalWhole(terminals)
  if refusal.isSome: refusal.get.at else: terminals.len


func mark(
    charts: var ChartsKept, terminals: openArray[Terminal], ignored: openArray[int] = [],
    is_kept = false, is_strict = false, is_joining = false
): Marked =
  ## zbasu le tricu pe ro pagbu be le mulselci'a
  ##   .i va'o lo nu `is_joining` jetnu kei ro pagbu cu bilga lo nu jorne le selci'a poi lidne
  ##   .i `is_joining` na jetnu va'o lo nu tcidu lo mivyselci'a
  ##   .i ki'u bo ro pagbu cu selbe'i ta'i lo nu sepli
  ##   .i va'o lo nu `is_strict` jetnu kei le nu zbasu cu sisti bu'u le pamoi nu to'e curmi
  ##
  ## ni'o lo selci'a pe zo tu'e poi ca'o kalri cu ka'e fanmo pu lo valsi poi se to'e curmi
  ##   .i se ki'u bo le selci'a .e le pagbu poi vasru le me zo tu'e cu se tcidu ta'i pa pagbu
  ##   .i ku'i zo tu'e poi le gerna cu curmi lo nu ro valsi cu nenri ke'a cu vasru ri
  ##
  ## ni'o ji'a lo fanmo poi nenri pa pagbu cu ka'e fanta lo nu lo bavla'i pagbu cu se curmi
  ##   .i se ki'u bo ca la'e di'u le re pagbu .e ro pagbu poi jbini ri cu se tcidu za'u re'u ta'i pa
  ##       pagbu
  ##   .i mupli fa lo'u la to klama ni'o tu'e to klama ni'o le'u
  ##
  ## ni'o va'o lo nu ro valsi poi se lidne lo krasi cu na dukse kei pa nu facki cu basti le re nu
  ##     troci to `startWide` toi
  ##   .i ku'i le re nu troci cu stali fi lo clani
  ##   .i ki'u bo ca la'e di'u pa nu facki cu tcidu so'i valsi va'o ro srera
  var
    at = 0
    joint = Joint.Empty
    opened: seq[tuple[n, least: int, before: Joint]]  # lo me zo tu'e poi ca'o kalri
    zone: tuple[n, at: int, before: Joint] = (0, 0, Joint.Empty)
      ## le krasi be ro pagbu poi lidne lo pamoi jufra
    clean = 0  # le pamoi pagbu poi se lidne le romoi srera
    tried: Option[int]  # le pagbu poi le romoi nu troci za'u re'u cu krasi ke'a gi'e na snada
  while true:
    let split = terminals.toParts(at, terminals.len, ignored)
    at = split.inner
    for k, part in split.parts:
      when IS_TIMED: discard timed(is_over = false)
      var
        span: Slice[int]
        before: Joint
        node: Node
        marks: Marks
        next: Option[Joint]
        clash: Option[ReadingGrammar]
      template restart() =
        ## vimcu le tricu poi na jorne
        (node, marks) = (Node(is_terminal: false, number: 0), Marks())
      template cut(count: int) =
        ## ralte po'o ro tricu poi lidne le tricu po'u `count`
        result.nodes.setLen(count)
        result.spans.setLen(count)
        result.joints.setLen(count)
        # lo me zo tu'e poi le pagbu be ke'a cu se vimcu cu sinxa no da
        #   .i da'i ri stali gi'e rinka lo nu le samtci cu tcidu pa tricu poi na zasti
        while opened.len > 0 and opened[^1].n >= count: opened.setLen(opened.high)
      template build(span_new: Slice[int], least: int, before_new: Joint, as_kept: bool) =
        ## zbasu le tricu pe pa pagbu gi'e facki lo du'u xu kau ke'a cu jorne
        (span, before) = (span_new, before_new)
        charts.markPart(terminals, before, span, least, as_kept, is_joining, node, marks)
        next = (
          if span.len == 0: some(joint)
          else: charts.joinedPart(node, before, terminals, span.a, marks)
        )
      template buildWider(start: int, before_wide: Joint, as_kept_wide: bool) =
        ## zbasu pa tricu fi lo pagbu poi lidne ku'o .e le ca pagbu
        ##   .i va'o lo nu pa kravla cu ca'o kalri bu'u le fanmo kei lo bavla'i pagbu cu ka'e
        ##       nenri ri
        ##   .i ba bo ro bavla'i genvla cu se tcidu ji'a
        build(start .. part.b, part.a, before_wide, as_kept_wide)
        if next.isSome and part.b < terminals.high and terminals.isOpenAfter(node, span):
          restart()
          build(start .. terminals.high, part.a, before_wide, as_kept = true)

      # ro pagbu cu lidne lo jufra
      if is_joining and part.len > 0 and joint.isClash(terminals[part.a]):
        buildWider(zone.at, zone.before, is_kept)
        if next.isSome:
          doAssert zone.n <= result.nodes.len, "lo pagbu pe zo tu'e cu bilga lo ka vasru lo jufra"
          cut(zone.n)
        else:
          clash = charts.refusalAfter(terminals, Joint.Empty, span.a, marks)
          restart()
      if next.isNone: build(part, part.a, (if is_joining: joint else: Joint.Empty), is_kept)

      # lo nenri selci'a pe lo pagbu poi lidne cu ka'e fanmo lo drata stuzi
      #   .i pa nu facki cu cipra ro valsi poi se lidne le krasi va'o lo nu ri tordu
      #   .i le tricu cu stali va'o lo nu le pamoi srera na muvdu fi lo bavla'i
      var is_long = false
      if is_joining and (next.isNone or marks.refused.isSome):
        let first = terminals.startWide(result, clean, zone.n, joint, part)
        is_long = first < result.nodes.len and
          terminals.len - result.spans[first].a > TERMINALS_ENTIRE_MOST
        if first < result.nodes.len and not is_long:
          var stop = int.high  # le stuzi pe le pamoi srera
          if marks.refused.isSome: stop = marks.refused.get.at
          if next.isNone and clash.isSome: stop = min(stop, clash.get.at)
          elif next.isNone and before != Joint.Empty:
            let inner = charts.refusalAfter(terminals, before, span.a, marks, as_open = true)
            if inner.isSome: stop = min(stop, inner.get.at)
          let
            (start, outside) = (result.spans[first].a, result.joints[first])
            settled = charts.settle(terminals, outside, start .. terminals.high, part.a)
          is_long = settled.is_long
          if settled.deep.isNone and (settled.is_read or settled.at > stop):
            cut(first)
            restart()
            clash = none(ReadingGrammar)
            build(start .. terminals.high, part.a, outside, as_kept = true)

      if is_long:
        # lo selci'a pe zo tu'e poi ca'o kalri cu ka'e fanmo pu le valsi poi se to'e curmi
        #   .i ro me zo tu'e cu se troci pa roi
        #   .i ki'u bo le srera poi stali cu zvati ro bavla'i nu troci
        while opened.len > 0 and (next.isNone or marks.refused.isSome):
          let
            (n, least, outside) = opened.pop
            whole = result.spans[n].a .. terminals.high
            settled = charts.settle(terminals, outside, whole, least)
          if not settled.is_read or settled.deep.isSome: continue
          cut(n)
          restart()
          build(whole, least, outside, as_kept = true)
          break

        # lo fanmo poi nenri lo pagbu poi lidne cu ka'e fanta lo nu jorne
        #   .i le pagbu poi jibni gi'e vasru lo kravla poi claxu lo famvla cu se troci
        #   .i va'o lo nu no jufra cu lidne kei ro pagbu poi lidne cu se troci
        #   .i ki'u bo ca la'e di'u le me zo coi ka'e curmi pa jufra to `isClash` toi
        #   .i ro krasi cu se troci pa roi
        #   .i ki'u bo le srera poi stali cu zvati ro bavla'i nu troci
        if next.isNone or marks.refused.isSome:
          let first = terminals.startAgain(result, zone.n, joint, part)
          if first.isSome and first != tried:
            let
              n = first.get
              (start, outside) = (result.spans[n].a, result.joints[n])
              settled = charts.settle(terminals, outside, start .. part.b, part.a)
            tried = first
            if settled.is_read and settled.deep.isNone:
              tried = none(int)
              cut(n)
              restart()
              buildWider(start, outside, as_kept_wide = true)

      # sinxa le nu to'e curmi
      if next.isNone and before != Joint.Empty:
        if clash.isNone: clash = charts.refusalAfter(terminals, before, span.a, marks)
        doAssert clash.isSome or node.stop.isSome, "lo krinu cu bilga lo nu zvati"
        if clash.isSome:
          if node.stop.isSome:
            node.refuse(clash.get)
            marks.refused.note(clash.get)
          elif result.clash.isNone: result.clash = clash
          clean = result.nodes.len + 1
      when IS_TIMED: node.ms = timed(is_over = true)
      if marks.refused.isSome:
        result.refused.note(marks.refused.get)
        clean = result.nodes.len + 1
      result.nodes.add move(node)
      result.spans.add span.a .. marks.finish
      result.joints.add before
      if is_strict and (result.refused.isSome or result.clash.isSome): return
      joint = next.get(Joint.Statement)
      if marks.finish < span.b:
        at = marks.finish + 1
        break
      if span.b == terminals.high: return
      if k == split.parts.high and split.inner < terminals.len:
        opened.add (result.nodes.high, split.inner - 1, before)
        joint = Joint.Inner
        zone = (result.nodes.len, split.inner, Joint.Inner)
    if at >= terminals.len: return


func startTurn(charts: var ChartsKept) =
  ## cfari pa cnino nu tcidu gi'e vimcu ro jalge poi to'e cnino va'o lo nu lo jalge cu dukse
  ##   .i pa nu galfi cu rinka so'o nu tcidu poi le pamoi be ke'a cu tcidu le selci'a poi selfa'o
  ##       le nu galfi po'o
  ##   .i se ki'u bo le jimte cu zmadu le te kancu be lo se tcidu re roi
  ##   .i va'o lo drata ro nu galfi pa clani cu rinka lo nu ro bavla'i jufra cu se tcidu za'u re'u
  if charts.parts.count_terminals > max(TERMINALS_KEPT_MOST, 2 * charts.parts.count_stayed):
    charts.parts.sweep(TERMINALS_KEPT_MOST div 2)
  inc charts.parts.turn


func readGrammarParts*(
    charts: var ChartsKept, terminals: openArray[Terminal], is_live = false, is_kept = false
): tuple[parts: seq[Node], open: seq[int]] =
  ## tcidu lo genvla ja'i le gerna pe `CLL 21.1` gi'e zbasu lo jgena pe ro pagbu ta'i lo nu le nu
  ##     tcidu ro pagbu cu katna
  ##   .i le jgena cu du lo tricu pe ro pagbu poi se tcidu ta'i lo nu sepli ge'u .e lo srejge pe ro
  ##       pagbu poi na se tcidu
  ##   .i ba bo le jgena cu du lo pagbu be le selci'a pe zo tu'e poi ca'o kalri
  ##   .i `assembleText` zbasu le tricu pe le selci'a fi le jgena
  ##   .i se ki'u bo le jgena cu cirko no pagbu be le tricu
  ##
  ## ni'o lo mivyselci'a cu selka'a ba ro kravla poi denpa lo famvla pe vo'a
  ##   .i se ki'u bo ro jufra poi se lidne le kravla cu se tcidu ta'i lo nu sepli to `is_live` toi
  ##   .i `open` dunda lo stuna'u pe ro le kravla
  ##   .i le famvla cu raptcidu le kravla
  ##
  ## ni'o `charts` cu ralte le mulcmi pe le romoi pagbu poi se tcidu
  ##   .i se ki'u bo lo nu tcidu le pagbu poi zenba cu tisna po'o le selcmi poi lidne le pamoi
  ##       genvla poi cenba ku'o .e lo selcmi poi se lidne le genvla
  ##
  ## ni'o `charts` cu ralte ji'a le tricu pe ro jufra pe lo nenri selci'a to `readKept` toi
  ##   .i va'o lo nu `is_kept` jetnu kei .a lo nu pa kravla cu denpa lo famvla kei `charts` cu ralte
  ##       ji'a le tricu pe ro pagbu
  ##   .i ki'u bo ro nu galfi pa lerfu ba le kravla cu rinka lo nu raptcidu ro pagbu poi se lidne ri
  let open = (if is_live: terminals.unclosed(0, terminals.len) else: @[])
  charts.startTurn
  var marked = charts.mark(terminals, open, is_kept or open.len > 0)
  swap(result.parts, marked.nodes)
  result.open = open


func readGrammarParts*(
    terminals: openArray[Terminal], is_live = false
): tuple[parts: seq[Node], open: seq[int]] =
  ## tcidu lo genvla ta'i lo nu `readGrammarParts` tcidu kei sepi'o lo mulcmi poi cnino
  var charts: ChartsKept
  charts.readGrammarParts(terminals, is_live)


func isBroken(node: Node): bool {.used.} =  # selpli ne'i `merge.nim`
  ## jdice lo du'u xu kau le jgena cu srejge gi'a vasru lo srejge
  if node.is_terminal: return false
  if node.stop.isSome: return true
  node.walkChildren(k, child):
    if child.isBroken: return true


func countLeaves(node: Node): int =
  ## kancu lo genvla pe le jgena
  if node.is_terminal: return 1
  node.walkChildren(k, child): result += child.countLeaves


func assembleText(
    terminals: openArray[Terminal], parts: var seq[Node], tree: var Node
): bool {.used.} =  # selpli ne'i `merge.nim`
  ## zbasu le tricu pe le selci'a fi le tricu pe ro pagbu be le selci'a be'o poi se tcidu ta'i lo nu
  ##     sepli
  ##   .i `parts` cu dunda ro pagbu ta'i le porsi
  ##   .i se ki'u bo le pagbu cu cirko no pagbu be le tricu poi `readGrammar` dunda ke'a le selci'a
  ##       poi le pagbu cu pagbu ke'a
  ##
  ## ni'o le tricu pe pa selci'a poi vasru pa pagbu po'o cu du le tricu pe le pagbu
  ##   .i le jalge na jetnu va'o lo nu lo javni pe le nu tcidu ro pagbu cu spofu
  ##   .i ji'a le jalge na jetnu va'o lo nu lo kravla pe pa pagbu cu ka'e sruri le bavla'i pagbu
  ##   .i ba bo lo nu tcidu le mulno se ciska po'o cu tcidu le selci'a
  ##   .i se to'e cuxna fa `Option` noi `some` .e `get` pe ke'a cu fukpi le tricu ne'i `JavaScript`
  var
    spans: seq[Slice[int]]
    at = 0
  for k in 0 ..< parts.len:
    let count = parts[k].countLeaves
    spans.add at ..< at + count
    at += count
  if at != terminals.len: return false
  for k in 0 ..< spans.high:
    if terminals.isOpenAfter(parts[k], spans[k]): return false
  if terminals.levelsExcess(spans, parts).isSome: return false
  if parts.len == 1:
    result = parts[0].isPart
    if result: tree.take(parts[0])
    return
  var built: seq[Node]
  at = 0
  result = terminals.assemble(spans, parts, at, built)
  if result: tree.take(built[0])


func readTree(
    charts: var ChartsKept, terminals: openArray[Terminal], trees: var seq[Node], is_kept: bool
): ReadingGrammar {.used.} =  # selpli ne'i `prose.nim`
  ## tcidu lo genvla pe le selci'a ja'i le gerna pe `CLL 21.1` gi'e zbasu lo tricu pe lo javni poi
  ##     selcme
  ##   .i le tricu cu se jmina `trees`
  ##   .i to'e curmi bu'u le stuzi poi ro cumtricu cu sisti bu'u ke'a
  ##   .i tcidu ro pagbu be le selci'a pa roi
  ##   .i se ki'u bo lo temci cu zensmi lo ni le selci'a cu clani to `#849` toi
  ##   .i le nu to'e curmi cu ckini le pagbu poi vasru le stuzi po'o
  ##   .i se ki'u bo no pagbu be lo srejge cu se sisku
  ##
  ## ni'o `charts` cu ralte ro jalge pe ro pagbu poi vasru pa nenri selci'a
  ##   .i va'o lo nu `is_kept` cu jetnu kei `charts` cu ralte ji'a le jalge pe ro drata
  ##   .i se ki'u bo re selci'a poi simsa cu se tcidu pa roi bu'u ro pagbu poi mintu
  ##   .i pa selci'a poi se tcidu pa roi na nitcu la'e di'u
  charts.is_bare = true
  charts.startTurn
  var
    marked = charts.mark(terminals, is_kept = is_kept, is_strict = true, is_joining = true)
    at = 0
  if marked.refused.isSome or marked.clash.isSome:
    if marked.clash.isSome: marked.refused.note(marked.clash.get)
    return marked.refused.get
  let deep = terminals.levelsExcess(marked.spans, marked.nodes)
  if deep.isSome: return deep.get.refusalDeep
  if marked.nodes.len == 1: trees.add move(marked.nodes[0])
  else:
    let is_joined = terminals.assemble(marked.spans, marked.nodes, at, trees)
    doAssert is_joined, "ro pagbu cu bilga lo nu jorne"
  ReadingGrammar(is_read: true)


func readGrammar*(terminals: openArray[Terminal]): ReadingGrammar =
  ## tcidu lo genvla ta'i lo nu `readTree` cu tcidu kei gi'e punji le tricu le jalge
  var
    charts: ChartsKept
    trees: seq[Node]
  result = charts.readTree(terminals, trees, is_kept = false)
  if result.is_read: result.tree.take(trees[0])


func readGrammarMarked*(terminals: openArray[Terminal]): Node =
  ## tcidu lo genvla ja'i le gerna pe `CLL 21.1` gi'e zbasu lo tricu pe lo javni poi selcme ta'i lo
  ##     nu `readGrammar` zbasu
  ##   .i va'o lo nu le gerna cu to'e curmi lo jufra kei lo srejge pe le jufra cu nenri le tricu
  ##   .i se ki'u bo le tricu cu sinxa ro srera to `#859` toi
  ##
  ## ni'o va'o lo nu so'o pagbu cu zvati kei .e lo nu le gerna cu to'e curmi su'o le pagbu kei lo
  ##     srejge cu gapru le tricu
  ##   .i le srejge cu vasru lo tricu pe ro pagbu poi se tcidu ge'u .e lo srejge pe ro pagbu poi na
  ##       se tcidu
  var
    charts: ChartsKept
    marked = charts.mark(terminals, is_joining = true)
  if marked.clash.isSome: marked.refused.note(marked.clash.get)
  if marked.refused.isNone:
    let deep = terminals.levelsExcess(marked.spans, marked.nodes)
    if deep.isSome: marked.refused = some(deep.get.refusalDeep)
  if marked.nodes.len == 1:
    result.take(marked.nodes[0])
    return
  if marked.refused.isSome:
    result.fillError(marked.refused.get, marked.nodes)
    return
  var
    built: seq[Node]
    at = 0
  let is_joined = terminals.assemble(marked.spans, marked.nodes, at, built)
  doAssert is_joined, "ro pagbu cu bilga lo nu jorne"
  result.take(built[0])
