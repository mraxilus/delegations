## punji ro jufra pe pa mupli pa linji pe vo'a to `#1432` toi
##   .i lo linji poi krasi pa ju'agri cu selkra no kutle'u gi'e se lidne pa kunti linji
##   .i ro drata linji cu selkra re kutle'u
##   .i se ki'u bo le tcidu be le selci'a cu viska le krasi be ro ju'agri
##
## ni'o ro jufra poi zo .i .a zo ni'o kalri ke'a cu krasi pa linji
##   .i lo jufra poi zo lu .a zo to .a zo tu'e po'o kalri ke'a na krasi pa linji
##   .i jdima fa lo nu le tcidu na viska le krasi be la'e di'u fi pa linji
##
## ni'o le genturfa'i cu facki le krasi be ro jufra
##   .i se ki'u bo zo .i poi zo zo sitna ke'a cu krasi no linji
##   .i jdima fa lo nu tcidu le selci'a pu lo nu ciska ke'a
##
## ni'o le lisri poi `Architect` dunda ke'a cu ponse le tarmi
##   .i ro drata mupli cu mapti ri to `suites/test_samples.nim` toi

{.experimental: "strictFuncs".}

import std/[sequtils, strutils]

import ../src/ricysoho/[grammar, prose, selmaho]


const  # lo sepli be re linji
  BREAK_LINE* = "\n  "  ## lo sepli be re linji pe pa ju'agri
  BREAK_PARAGRAPH* = "\n\n"  ## lo sepli be re ju'agri


func toIndented(part: string): string =
  ## punji re kutle'u le krasi be ro bavla'i linji
  part.splitLines.mapIt(it.strip).filterIt(it.len > 0).join(BREAK_LINE)


func toLines*(text: string): string =
  ## ciska le selci'a ta'i lo nu ro jufra poi zo .i .a zo ni'o kalri ke'a cu krasi pa linji
  ##   .i lo fanmo be lo linji be'o poi le selci'a pu vasru ke'a cu stali
  ##   .i lo kunti linji cu selvi'u
  ##   .i lo kutle'u poi krasi ja fanmo pa linji cu selvi'u
  ##   .i lo selci'a poi zo zoi sitna ke'a cu galfi ji'a
  ##   .i lo kravla poi lidne pa jufra cu krasi le linji ji'a
  ##   .i ki'u bo le kravla po'o cu na mapti pa linji
  let reading = text.readTextMarked
  func isAt(u: int, selmaho: set[Selmaho]): bool =
    ## jdice lo du'u xu kau le pagbu po'u `u` cu cmavo pa cmima be `selmaho`
    if not reading.units[u].is_read: return false
    for kind in selmaho:
      if reading.units[u].terminal == kind.toTerminal: return true
  func isBare(u: int, selmaho: set[Selmaho]): bool =
    ## jdice lo du'u xu kau le pagbu po'u `u` cu cmavo pa cmima be `selmaho`
    ##   .i lo cmavo poi se kansa pa cnima'o na mapti
    u >= 0 and reading.units[u].words.len == 1 and u.isAt(selmaho)
  var at = 0
  for u in 0 ..< reading.units.len:
    if not u.isAt({Selmaho.I, Selmaho.Niho}): continue
    # lo cmavo poi kalri pa se vasru cu krasi le linji
    #   .i lo cmavo poi se kansa pa cnima'o cu cusku da gi'e se ki'u bo na krasi le linji
    var opener = u
    while (opener - 1).isBare({Selmaho.Lu, Selmaho.To, Selmaho.Tuhe}): dec opener
    # no linji cu vasru zo .i po'o .a zo ni'o po'o
    if (opener - 1).isBare({Selmaho.I, Selmaho.Niho}): continue
    # me'o denpa bu poi lidne zo .i cu srana le jufra
    #   .i lo drata cu srana le cmene poi lidne
    var start = reading.occurrences[reading.units[opener].words[0]].start
    if start > at and text[start-1] == '.': dec start
    let before = text[at..<start].toIndented
    at = start
    if before.len == 0: continue
    result.add before
    result.add (if u.isAt({Selmaho.Niho}): BREAK_PARAGRAPH else: BREAK_LINE)
  result.add text[at .. ^1].toIndented


func toText*(paragraphs: openArray[string]): string =
  ## zbasu pa selci'a lo ju'agri
  ##   .i pa kunti linji cu sepli re ju'agri
  ##   .i ro jufra poi `toLines` facki le krasi be ke'a cu krasi pa linji
  ##   .i lo ju'agri poi vasru su'o re linji cu pagbu lo pemci gi'e stali
  paragraphs.mapIt(if '\n' in it: it else: it.toLines).join(BREAK_PARAGRAPH)
