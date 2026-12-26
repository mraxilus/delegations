## cipra le pixra poi `NIF` po'o krasi ke'a to `src/browser/tree.nim` toi
##   .i ro linji pe le pixra cu mintu le linji poi `toLayers` cu dunda ke'a
##   .i ro lerfu be le selci'a cu zvati le pixra
##   .i le selci'a cu du ro selci'a pe le selci'agri to `corpora.nim` toi

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../src/browser/tree
import ../../src/ricysoho/[layers, live, nif, prose, terms]
import ./corpora


const  # lo stodi pe le cipra pe le pixra
  COUNT_TEXTS_LEAST = 1900
    ## lo klani be lo selci'a poi le cipra cu tcidu ke'a
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 1944
  STRIDE_LABELED = 4  ## pa lo vo selci'a cu se cipra bu'u lo nu punji lo cmene be lo linji
  COUNT_LABELED_LEAST = 4000
    ## lo klani be lo linji poi le cipra cu punji le cmene be ke'a
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 4475
  SEED = 1764  ## lo tsiju be lo cunso stuzi
  STRIDE_RENEWED = 3  ## pa lo ci selci'a cu se cipra bu'u lo nu tcidu ta'i lo spisa
  LETTERS_RENEWED_MOST = 600
    ## lo ni pa selci'a poi se cipra bu'u lo nu tcidu ta'i lo spisa cu clani
    ##   .i ro nu karbi cu tcidu le mulselci'a za'u re'u
  COUNT_RENEWED_LEAST = 900
    ## lo klani be lo nu karbi lo jufra poi pa cenba cu galfi ke'a
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 1023
  LETTERS_PIECE = 90  ## lo ni pa spisa cu clani va'o lo nu tcidu ta'i lo spisa
  WIDTH_LINE = 700  ## lo ni pa linji be le selci'a cu ganra
  LEVELS = [
    ("mi klama le zarci", none(Level)),
    ("mi klama le", some(Level.Unfinished)),  # le jufra cu denpa lo sumti
    ("mi klama zo", some(Level.Unfinished)),  # `CLL 19.10`
    ("mi klama lo'u do", some(Level.Unfinished)),  # `CLL 19.9`
    ("mi klama ba'e", some(Level.Unfinished)),  # `CLL 19.11`
    ("mi klama zei", some(Level.Unfinished)),  # `CLL 4.6`
    ("mi klama sa", some(Level.Unfinished)),  # `CLL 19.13`
    ("mi cu cu klama", some(Level.Refused)),
    ("mi klama le .i do cadzu", some(Level.Refused)),  # le jufra cu fanmo pu lo nu ri mulno
    ("mi klama xyzzq", some(Level.Refused)),
    ("lo " & "nu ".repeat(100) & "klama", some(Level.Refused)),  # `DEPTH_MOST` pe `grammar.nim`
    ("mi si do klama", some(Level.Note)),  # `CLL 19.13`
    ("mi klama su", some(Level.Note)),  # `CLL 19.13`
    ("mi klama fa'o blarg", some(Level.Note)),  # `CLL 19.15`
  ]
    ## lo selci'a .e le romoi se jdice be ri


func nifWhole(text: string): string =
  ## le selci'a be fi `NIF` be'o pe pa ju'agri ta'i lo nu le papri cu tcidu ri
  var reader = initReaderLive()
  discard reader.push(text)
  discard reader.finish
  reader.toNif


func stripped(html: string): string =
  ## le selci'a poi pa pixra cu jarco ke'a
  var is_tag = false
  for c in html:
    if c == '<': is_tag = true
    elif c == '>': is_tag = false
    elif not is_tag: result.add c
  result.multiReplace(("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&amp;", "&"))


func bare(text: string): string = text.multiReplace((" ", ""), ("\n", ""), ("\t", ""), ("\r", ""))
  ## le selci'a secau ro kunti


func linesNif(nif: string): seq[string] =
  ## ro linji poi na kunti
  for line in nif.splitLines:
    if line.len > 0: result.add line


func isClosed(html: string): bool =
  ## xu ro dacti pe le pixra cu se fanmo ta'i lo porsi
  var
    open: seq[string]
    at = html.find('<')
  while at >= 0:
    let
      close = html.find('>', at)
      tag = html[at + 1 ..< close]
    if tag[0] == '/':
      if open.len == 0 or open[^1] != tag[1 .. ^1]: return false
      open.setLen(open.len - 1)
    elif tag != "br": open.add tag.split(' ')[0]
    at = html.find('<', close)
  open.len == 0



suite "Internal: Tree drawn from NIF":
  test "Bars that NIF alone gives are bars of its reading, over corpora":
    var texts = 0
    for (name, text) in textsCorpora():
      let
        reading = text.readTextMarked
        parts = reading.toNif.toParts
      checkpoint name
      check parts.len == 1  # `#1764`
      if parts.len != 1: continue
      check parts[0].layers == reading.toLayers  # `#1764`
      check parts[0].words.len == reading.occurrences.len  # `#1764`
      inc texts
    check texts >= COUNT_TEXTS_LEAST


  test "Drawing keeps each letter of its text, and closes each element, over corpora":
    var texts = 0
    for (name, text) in textsCorpora():
      let
        parts = text.nifWhole.toParts
        bounds = parts.bounds(text)
      checkpoint name
      var
        shown = ""
        finish = 0
      for k in 0 ..< parts.len:
        let bars = parts[k].toHtmlBars(text, bounds[k], Language.English)
        if bounds[k].a >= finish: shown.add bars.stripped  # pa pu jufra cu ka'e sruri pa jufra
        finish = max(finish, bounds[k].b + 1)
        check bars.isClosed
        check parts[k].toHtmlBoxes(Language.Lojban).isClosed
        check parts[k].toHtmlFaults(Language.English).isClosed
      check shown.bare == text.bare
      inc texts
    check texts >= COUNT_TEXTS_LEAST


  test "Parts that changes renew are parts of whole NIF, over corpora":
    # le papri cu tcidu pa spisa gi'a katna le selci'a gi'a fanmo ri
    #   .i ro nu pixra cu cpacu lo jufra poi lo cenba poi pu fasnu cu galfi ke'a po'o
    var
      random = initRand(SEED)
      count = 0
    let texts = textsCorpora()
    for n in countup(0, texts.high, STRIDE_RENEWED):
      let text = texts[n][1] & " .i " & texts[(n + 1) mod texts.len][1]
      if text.len > LETTERS_RENEWED_MOST: continue
      checkpoint texts[n][0]
      var
        reader = initReaderLive()
        (nif, tail) = (HEADER, "")
        ends: seq[int]
        parts: seq[Part]
        ahead = 0
        at = 0
        is_ended = false

      template changed(change: ChangeNif) =
        ## galfi `NIF` ja'i pa cenba
        let read = change
        nif = nif[0 ..< read.at] & read.text
        tail = read.tail
        ahead = min(ahead, ends.settle(read.at, read.text.linesNif))

      while at < text.len:
        var close = min(at + random.rand(1 .. LETTERS_PIECE), text.len)
        while close < text.len and text[close] notin Whitespace: inc close
        if is_ended: changed reader.rewind(at)
        is_ended = false
        changed reader.push(text[at ..< close])
        at = close
        if at < text.len and random.rand(5) == 0:
          at = shared(text, text[0 ..< random.rand(at)])
          changed reader.rewind(at)
        elif at == text.len or random.rand(5) == 0:
          changed reader.finish
          is_ended = true
        if at < text.len and random.rand(1) == 0: continue
        discard parts.renew(ahead, (nif[(if ahead > 0: ends[ahead-1] else: HEADER.len) .. ^1] &
            tail).linesNif)
        ahead = ends.len
        check parts == (nif & tail).toParts
        inc count
    checkpoint "le cipra cu karbi le pagbu " & $count & " roi"
    check count >= COUNT_RENEWED_LEAST


  test "Statement whose NIF stays is judged again once a word follows it":
    # `NIF` cu jarco le stuzi poi le gerna cu sisti bu'u ke'a
    #   .i ri cu du le fanmo be le selci'a .a le krasi be le bavla'i valsi
    var parts = "mi klama le ".nifWhole.toParts
    let
      line = parts[0].nif
      nif = "mi klama le i ko".nifWhole
    check parts[0].faults.mapIt(it.level) == @[Level.Unfinished]  # `CLL 21.1`
    check parts.renew(0, nif.replace(HEADER, "").linesNif) == 0  # `#1764`
    check parts[0].nif == line and parts[0].faults.mapIt(it.level) == @[Level.Refused]
    check parts == nif.toParts  # `#1764`


  test "Bounds of statements cover their text once and in order, over corpora":
    for (name, text) in textsCorpora():
      let parts = text.nifWhole.toParts
      checkpoint name
      var finish = 0
      for k, span in parts.bounds(text):
        if parts[k].words.len == 0: check span.len == 0
        elif span.a < finish: check span.b < finish  # pa pu jufra cu sruri ri
        else:
          check span.a == finish
          finish = span.b + 1
      check finish == text.len


  test "Boxes hold each word of a statement once, in order, over corpora":
    for (name, text) in textsCorpora():
      checkpoint name
      for part in text.nifWhole.toParts:
        let html = part.toHtmlBoxes(Language.English)
        check html.count("class=\"lf\"") == part.words.len
        check html.count("class=\"n\"") == part.layers.bars.len


  test "Statement that its end leaves open waits, and one that a word stops is refused":
    for (text, level) in LEVELS:
      let faults = text.nifWhole.toParts.mapIt(it.faults).concat
      checkpoint text
      if level.isNone: check faults.len == 0
      else: check faults.len > 0 and faults[0].level == level.get
    let faults = "mi klama le".nifWhole.toParts[0].faults
    check faults[0].word == -1 and faults[0].expects == @["sumti-tail"]
    let faults_deep = ("lo " & "nu ".repeat(100) & "klama").nifWhole.toParts[0].faults
    check faults_deep.mapIt(it.reason) == @[RefusalText.Depth] and faults_deep[0].expects.len == 0


  test "Quoted text and signs take no colour of a refused word":
    for text in ["zoi gy. a <b> & c .gy. cu melbi", "li 16 du li 5%",
        "\"mi klama\" (to'u) se cusku «do go'i»", "mi ponse ($5)", "mi ponse «5€»", "mi ponse (½)"]:
      let html = text.nifWhole.toParts.mapIt(it.toHtmlBars(text, 0 ..< text.len,
          Language.English)).join
      checkpoint text
      check "g-bad" notin html
      check html.stripped.bare == text.bare


  test "Label stands on the first line of text where its bar is as wide as its name":
    var
      rng = initRand(SEED)
      labeled = 0
      widths: array[Category, float]
    for category in Category: widths[category] = 20.0 + 5.0 * float(category.ord)
    for k, (name, text) in textsCorpora():
      if k mod STRIDE_LABELED > 0: continue
      for part in text.nifWhole.toParts:
        # lo valsi cu zvati so'o linji be le selci'a ta'i lo cunso ganra
        var
          columns: seq[Column]
          (left, top) = (0.0, 0.0)
        for w in 0 ..< part.words.len:
          let width = float(rng.rand(10 .. 90))
          if left + width > float(WIDTH_LINE): (left, top) = (0.0, top + 100)
          columns.add (left, left + width, top)
          left += width + 5
        let words = part.labels(columns, widths)
        checkpoint name
        check words.len == part.layers.bars.len
        for k in 0 ..< words.len:
          let bar = part.layers.bars[k]
          var expected = -1
          for w in bar.first .. bar.last:
            let is_opening = w == bar.first or columns[w].top != columns[w-1].top
            if not is_opening or expected >= 0: continue
            var last = w
            while last < bar.last and columns[last+1].top == columns[w].top: inc last
            if columns[last].right - columns[w].left >= widths[bar.category]: expected = w
          check words[k] == expected
          if expected >= 0: inc labeled
    check labeled >= COUNT_LABELED_LEAST


suite "Internal: Text of the reader":
  test "Paragraphs part at blank lines and before a line that ni'o opens, and lose no letter":
    check "a\nb\n\nc\n \n\t\n d ".paragraphs == @[0 .. 3, 5 .. 6, 11 .. 13]
    for opening in ["ni'o", ".NI'o", "  ni'oni'o"]:
      let text = "mi klama\n" & opening & " do cadzu ni'o ko sipna\n.i mi"
      check text.paragraphs == @[0 .. 8, 9 .. text.high]  # `CLL 19.3`
    check "mi klama\nni'a ko".paragraphs.len == 1  # zo ni'a cu na cfari pa ju'agri
    check "".paragraphs.len == 0 and " \n\n ".paragraphs.len == 0
    for (_, text) in textsCorpora():
      let
        doubled = "\n\n" & text & "\n \n" & text & "\n"
        spans = doubled.paragraphs
      check spans.mapIt(doubled[it].bare).join == (text & text).bare
      for span in spans: check "\n\n" notin doubled[span]


  test "Shared opening of two texts ends between letters":
    check shared("mi klama", "mi klami") == 7
    check shared("", "mi") == 0 and shared("mi", "mi") == 2
    check shared("caf\u00E9", "caf\u00E8") == 3  # re lerfu cu cfari pa mintu me `byte` me'u
    check shared("caf\u00E9", "caf\u00E9 mi") == 5


  test "Kept ends of two lists hold every paragraph that no edit reaches, and count none twice":
    check kept(["a", "b", "c"], ["a", "x", "c"]) == (1, 1)
    check kept(["a", "a"], ["a"]) == (1, 0)
    check kept(newSeq[string](), ["a"]) == (0, 0)
    var rng = initRand(SEED)
    for _ in 0 ..< 500:
      let
        before = newSeqWith(rng.rand(6), $rng.rand(2))
        after = newSeqWith(rng.rand(6), $rng.rand(2))
        (ahead, behind) = kept(before, after)
      check ahead + behind <= min(before.len, after.len)
      check before[0 ..< ahead] == after[0 ..< ahead]
      check before[before.len - behind .. ^1] == after[after.len - behind .. ^1]


  test "Text counts as edited where half of the shorter one stays":
    check isEdited("mi klama", "mi klama le zarci") and isEdited("mi klama", "mi pu klama")
    check not isEdited("mi klama", "lo gerku cu blabi")
