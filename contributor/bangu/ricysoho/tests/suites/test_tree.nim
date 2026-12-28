## cipra le pixra poi `NIF` po'o krasi ke'a to `src/browser/tree.nim` toi
##   .i ro linji pe le pixra cu mintu le linji poi `toLayers` cu dunda ke'a
##   .i ro lerfu be le selci'a cu zvati le pixra
##   .i le selci'a cu du ro selci'a pe le selci'agri to `corpora.nim` toi

{.experimental: "strictFuncs".}

import std/[algorithm, options, random, sequtils, strutils, tables, unittest]

import crier

import ../../src/browser/[markup, tree]
import ../../src/ricysoho/[
  dictionary, faults, keys, layers, live, nif, prose, selmaho, style, terms,
]
from ../../src/browser/tree {.all.} import readAgain
import ./[corpora, texts_built]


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
  COUNT_REPLACED = 100  ## lo klani be lo selci'a poi se galfi ba lo nu pu se tcidu
  TEXTS_REPLACED = 30  ## lo ni pa selci'a poi se galfi cu vasru selci'a pe le selci'agri
  ROUNDS_REPLACED = 6  ## lo ni ro selci'a cu se galfi
  PIECES_REPLACED = ["", "a", " .i ", " to ", " mi klama ", " su ", " le "]
    ## lo spisa poi basti pa pagbu be pa selci'a
  COUNT_STAYED_LEAST = 6000
    ## lo klani be lo jufra poi stali gi'e se lidne le se galfi
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 7332
  COUNT_UNFINISHED_LEAST = 5
    ## lo klani be lo nu galfi be'o poi le tcidu cu sisti pu lo fanmo ca ke'a
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 9
  COUNT_DESCRIBED_LEAST = 46_000
    ## lo klani be lo valsi poi le cipra cu karbi le velski be ke'a
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 47937
  COUNT_COLUMNS_LEAST = 5000
    ## lo klani be lo valsi poi ponse pa rajypau .a re rajypau
    ##   .i ca lo nu le cipra cu se jmina kei le traji cmalu klani cu du li 5071
  TEXT_WIDE = "mi cusku zoi gy. " & "long ".repeat(12) & "words .gy."
    ## pa selci'a poi vasru pa valsi poi clani zmadu pa linji be le tricu to `LETTERS_WIDE` toi
    ##   .i no selci'a pe le selci'agri cu vasru pa valsi poi se cnita su'o linji gi'e clani
  COUNT_BARE_LEAST = 1600
    ## lo klani be lo valsi poi no linji cu cnita ke'a
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 1664
  EDITS_SPLICED = 4  ## lo ni ro selci'a cu se galfi bu'u lo nu basti lo valsi
  PIECES_SPLICED = [" do", " ", "\n", " lu ", " klama", "a", "\n\n", " li'u ", " cu "]
    ## lo spisa poi se jmina pa selci'a bu'u lo nu basti lo valsi
  PIECE_ERASING = " si "  ## lo spisa poi vimcu pa valsi gi'e se ki'u bo jmina pa notci
  COUNT_SPLICED_LEAST = 2400
    ## lo klani be lo pixra poi pa pagbu be ke'a cu se basti
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 2505
  COUNT_STAYED_WORDS_LEAST = 15_000
    ## lo klani be lo valsi poi stali ca lo nu basti lo drata
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 15636
  LETTERS_PIECE = 90  ## lo ni pa spisa cu clani va'o lo nu tcidu ta'i lo spisa
  WIDTH_LINE = 700  ## lo ni pa linji be le selci'a cu ganra
  STRIDE_WIDE = 20  ## pa lo 20 valsi cu clani zmadu le tricu
  COUNT_PIECES_LEAST = 7000
    ## lo klani be lo pagbu be lo linji be'o poi le cipra cu merli ke'a
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 7163
  COUNT_SHAPES_LEAST = 2400
    ## lo klani be lo dacti poi le cipra cu tcidu ke'a
    ##   .i ca lo nu le cipra cu se jmina kei le klani cu du li 2512
  MARK_STOP = "(srera "  ## le krasi be pa srejge to `nif.nim` toi
  WORDS_DAMAGED_MOST = 12
    ## lo ni pa selci'a poi se cipra ba lo nu vimcu pa valsi cu clani
    ##   .i ro valsi be ro selci'a cu se vimcu pa roi
  COUNT_STOPPED_LEAST = 3000
    ## lo klani be lo srera poi sinxa le valsi poi le gerna cu sisti bu'u ke'a
  COUNT_ENDED_LEAST = 1100
    ## lo klani be lo srera poi sinxa le romoi valsi poi lidne le stuzi
  LEVELS = [
    ("mi klama le zarci", none(GroupNotice)),
    ("mi klama le", some(GroupNotice.Incomplete)),  # le jufra cu denpa lo sumti
    ("mi klama zo", some(GroupNotice.Incomplete)),  # `CLL 19.10`
    ("mi klama lo'u do", some(GroupNotice.Incomplete)),  # `CLL 19.9`
    ("mi klama ba'e", some(GroupNotice.Incomplete)),  # `CLL 19.11`
    ("mi klama zei", some(GroupNotice.Incomplete)),  # `CLL 4.6`
    ("mi klama sa", some(GroupNotice.Incomplete)),  # `CLL 19.13`
    ("mi cu cu klama", some(GroupNotice.Manual)),
    ("mi klama le .i do cadzu", some(GroupNotice.Manual)),  # le jufra cu fanmo pu lo nu ri mulno
    ("mi klama xyzzq", some(GroupNotice.Manual)),
    ("lo " & "nu ".repeat(100) & "klama", some(GroupNotice.Manual)),  # `DEPTH_MOST`
    ("mi si do klama", some(GroupNotice.Note)),  # `CLL 19.13`
    ("mi klama su", some(GroupNotice.Note)),  # `CLL 19.13`
    ("mi klama fa'o blarg", some(GroupNotice.Note)),  # `CLL 19.15`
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


func between(text, before, after: string): string =
  ## le selci'a poi se lidne `before` gi'e lidne `after`
  let at = text.find(before) + before.len
  text[at ..< text.find(after, at)]


func titled(bar: Bar): string =
  ## le cmene poi le samtci cu jarco ke'a ca lo nu farna pa linji
  (NAMES_CATEGORY[bar.category][Language.English] & " · " & bar.rule).escaped


func isBeside(a, b: Column): bool = abs(a.top - b.top) < 1
  ## xu re valsi cu zvati pa ni gapru


proc columnsFor(random: var Rand, count: int): seq[Column] =
  ## le stuzi be lo valsi poi zvati so'o linji be le selci'a ta'i lo cunso ganra
  ##   .i so'u valsi cu clani zmadu le tricu gi'e se ki'u bo zvati le sevzi ni gapru
  ##   .i lo linji be le selci'a cu na zvati le mulno `px`
  var (left, top) = (0.0, 0.0)
  for _ in 0 ..< count:
    let width = float(random.rand(10 .. 90))
    if left + width > float(WIDTH_LINE): (left, top) = (0.0, top + 100.09)
    let lower = if random.rand(STRIDE_WIDE) == 0: 22.1 else: 0.0
    result.add (left, left + width, top + lower + random.rand(0.01))
    left += width + 6.5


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
    elif tag != "br" and tag[^1] != '/': open.add tag.split(' ')[0]
    at = html.find('<', close)
  open.len == 0



func toHosts(html: string): seq[string] =
  ## fendi pa pixra fi ro dacti poi no drata dacti cu vasru ke'a
  var
    (at, start, depth) = (0, 0, 0)
  while at < html.len:
    let
      close = html.find('>', at)
      is_ending = html[at+1] == '/'
      is_alone = html[at .. close] == "<br>"
    if is_ending: dec depth
    elif not is_alone: inc depth
    at = close + 1
    if depth == 0:
      result.add html[start ..< at]
      start = at
    while at < html.len and html[at] != '<': inc at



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
        let line = parts[k].toHtmlLine(text, bounds[k])
        if bounds[k].a >= finish: shown.add line.stripped  # pa pu jufra cu ka'e sruri pa jufra
        finish = max(finish, bounds[k].b + 1)
        check line.isClosed
        check parts[k].toHtmlBoxes(Language.Lojban).isClosed
        check parts[k].toHtmlFaults(Language.English).isClosed
      check shown.bare == text.bare
      inc texts
    check texts >= COUNT_TEXTS_LEAST


  test "Words of one description draw one HTML, over corpora and one random edit of each text":
    # le papri cu karbi le velski po'o
    #   .i lo nu galfi cu jmina lo srera .e lo notci
    var
      random = initRand(SEED)
      htmls: Table[string, string]
      words = 0
    for (name, whole) in textsCorpora():
      let
        at = shared(whole, whole[0 ..< random.rand(whole.len)])
        piece = random.sample(@PIECES_SPLICED & PIECE_ERASING)
      for text in [whole, whole[0 ..< at] & piece & whole[at .. ^1]]:
        let
          parts = text.nifWhole.toParts
          bounds = parts.bounds(text)
        checkpoint name & ": " & text
        for k in 0 ..< parts.len:
          let line = parts[k].toLineDrawn(text, bounds[k], Language.English)
          check line.words.len == parts[k].words.len
          check line.faults == parts[k].toHtmlFaults(Language.English)
          for w in 0 ..< line.words.len:
            let html = parts[k].toHtmlWords(text, bounds[k], w .. w)
            check htmls.mgetOrPut($line.words[w], html) == html  # `toLineDrawn`
            inc words
    check words >= COUNT_DESCRIBED_LEAST and htmls.len < words


  test "Word draws one column before one space, and room for each row of its bars, over corpora":
    var count_joined, count_apart, count_bare, count_wide = 0
    for (name, text) in textsCorpora() & @[("wide", TEXT_WIDE)]:
      let
        parts = text.nifWhole.toParts
        bounds = parts.bounds(text)
      checkpoint name & ": " & text
      for k in 0 ..< parts.len:
        template words: untyped = parts[k].words
          ## sinxa ro valsi pe le jufra
        for w in 0 ..< words.len:
          let
            html = parts[k].toHtmlWords(text, bounds[k], w .. w)
            is_followed = w < words.high and words[w].finish < words[w+1].start and
              text[words[w].finish ..< words[w+1].start] == " "
            is_joined = is_followed and "tk wide" notin html
            bars = parts[k].layers.bars.filterIt(w in it.first .. it.last)
            rows = bars.foldl(max(a, b.height + 1), 0)
          check (html.count("class=\"col") == 1) == is_joined  # `toHtmlWords`
          let
            height = "var(--h" & $rows & "," & $(rows * HEIGHT_BARE) & "px)"
            room =
              if "tk wide" in html: (if rows == 0: "0px" else: height)
              elif rows == 0: "var(--gl)"
              else: "calc(var(--gl) + " & height & ")"
          check html.count("--pb:" & room & "\"") == 1  # `toPadding`
          if is_joined: inc count_joined else: inc count_apart
          if rows == 0: inc count_bare
          if "tk wide" in html and rows > 0: inc count_wide
    checkpoint $(count_joined, count_apart, count_bare, count_wide)
    check min(count_joined, count_apart) >= COUNT_COLUMNS_LEAST  # `Article IX.3`
    check count_bare >= COUNT_BARE_LEAST and count_wide > 0


  test "Splice of one drawing gives next drawing, over random edits of corpora":
    var
      random = initRand(SEED)
      spliced, stayed = 0
    let texts = textsCorpora()
    for n in countup(0, texts.high, STRIDE_RENEWED):
      var
        text = texts[n][1]
        hosts: seq[string]
        before: LineDrawn
      for _ in 0 .. EDITS_SPLICED:
        let
          parts = text.nifWhole.toParts
          bounds = parts.bounds(text)
          line = parts[0].toLineDrawn(text, bounds[0], Language.English)
          fresh = parts[0].toHtmlLine(text, bounds[0]).toHosts
          splice = before.splice(line)
        checkpoint text
        if splice.isSome:
          let (at, count) = (splice.get.at, splice.get.count)
          hosts[at ..< at + count] =
            parts[0].toHtmlWords(text, bounds[0], splice.get.words).toHosts
          check hosts == fresh  # `splice`
          inc spliced
          stayed += line.words.len - splice.get.words.len
        (before, hosts) = (line, fresh)
        let at = shared(text, text[0 ..< random.rand(text.len)])
        text = text[0 ..< at] & PIECES_SPLICED[random.rand(PIECES_SPLICED.high)] & text[at .. ^1]
    check spliced >= COUNT_SPLICED_LEAST and stayed >= COUNT_STAYED_WORDS_LEAST


  test "Parts that changes renew are parts of whole NIF, over corpora":
    # le papri cu tcidu pa spisa gi'a katna le selci'a gi'a fanmo ri
    #   .i ro nu pixra cu cpacu lo jufra poi lo cenba poi pu fasnu cu galfi ke'a po'o
    var
      random = initRand(SEED)
      count = 0
      words_read: WordsRead  # ro selci'a cu pilno pa liste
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
        let start = (if ahead > 0: ends[ahead-1] else: HEADER.len)
        discard parts.renew(words_read, ahead, (nif[start .. ^1] & tail).linesNif)
        ahead = ends.len
        check parts == (nif & tail).toParts
        inc count
    checkpoint "le cipra cu karbi le pagbu " & $count & " roi"
    check count >= COUNT_RENEWED_LEAST


  test "Parts that a replaced span renews are parts of whole NIF, and statements beside it stay":
    # le prenu cu galfi pa selci'a poi pu se tcidu
    #   .i le papri cu pixra le jufra poi cenba po'o
    var
      random = initRand(SEED)
      count_stayed, count_unfinished = 0
      words_read: WordsRead  # ro selci'a cu pilno pa liste
    let texts = textsCorpora()
    for _ in 0 ..< COUNT_REPLACED:
      let start = random.rand(texts.high - TEXTS_REPLACED)
      var
        text = texts[start ..< start + TEXTS_REPLACED].mapIt(it[1]).join(" .i ")
        reader = initReaderLive()
        (nif, tail) = (HEADER, "")
        ends: seq[int]
        parts: seq[Part]
        ahead = 0

      template changed(change: ChangeNif) =
        ## galfi `NIF` ja'i pa cenba
        let read = change
        nif = nif[0 ..< read.at] & read.text
        tail = read.tail
        ahead = min(ahead, ends.settle(read.at, read.text.linesNif))

      template linesRead(): seq[string] =
        ## ro linji poi na pu se pixra
        (nif[(if ahead > 0: ends[ahead-1] else: HEADER.len) .. ^1] & tail).linesNif

      changed reader.push(text)
      changed reader.finish
      discard parts.renew(words_read, ahead, linesRead())
      for _ in 0 ..< ROUNDS_REPLACED:
        ahead = ends.len
        let
          first = shared(text, text[0 ..< random.rand(text.len)])
          last = max(first, shared(text, text[0 ..< min(text.len, first + random.rand(12))]))
          piece = PIECES_REPLACED[random.rand(PIECES_REPLACED.high)]
          after = text[0 ..< first] & piece & text[last .. ^1]
          before = parts
          change = reader.replace(first, last, piece)
          behind =
            if change.finish == after.len: 0
            else: parts.countBehind(parts.bounds(text), text, after, change.finish)
        checkpoint "`" & text.escape & "` " & $first & " " & $last & " `" & piece & "`"
        changed change
        let
          renewal = parts.renew(words_read, ahead, linesRead(), behind, after.len - text.len)
          origins = renewal.origins(before.len, parts.len)
        for k, origin in origins:
          if origin < 0: continue
          # lo stuzi po'o cu cenba
          let shift = if k < renewal.stay: 0 else: after.len - text.len
          check parts[k].nif == before[origin].nif.shifted(shift)  # `renew`
          check parts[k].words.mapIt(it.start - shift) == before[origin].words.mapIt(it.start)
          if k >= renewal.stay: inc count_stayed
        text = after
        if change.finish < text.len:
          # le papri cu pixra lo jufra poi stodi .e lo pu jufra poi stali
          if behind > 0: inc count_unfinished
          let count_read = parts.len - behind
          check parts[0 ..< count_read].mapIt(it.nif) == (nif & tail).toParts.mapIt(it.nif)
          # no jufra cu zvati re da
          check parts[count_read .. ^1].allIt(it.words[0].start >= change.finish)  # `countBehind`
          check parts[count_read .. ^1].allIt(it.words.allIt(it.letters in text))  # `countBehind`
          if ends.len < count_read: parts.delete(ends.len ..< count_read)
          ahead = ends.len
          changed reader.push(text[change.finish .. ^1])
          changed reader.finish
          discard parts.renew(words_read, ahead, linesRead())
        check parts == nif.toParts  # `#1917`
    checkpoint $count_stayed & " " & $count_unfinished
    check count_stayed >= COUNT_STAYED_LEAST  # `IX.3`
    check count_unfinished >= COUNT_UNFINISHED_LEAST  # `IX.3`


  test "Last statements wait beside a long edit where their letters stay and reader is before them":
    const
      before = "mi klama .i do cadzu .i ko sipna"
      after = "mi klama .i ti mo .i ta mo .i ko sipna"
      start_last = after.find(".i ko")
    let
      parts = before.nifWhole.toParts
      bounds = parts.bounds(before)
    check parts.countBehind(bounds, before, after, "mi klama".len) == 1  # `countBehind`
    check parts.countBehind(bounds, before, after, start_last) == 1  # `countBehind`
    check parts.countBehind(bounds, before, after, start_last + 1) == 0  # `countBehind`
    check parts.countBehind(bounds, before, before, 0) == 3  # `countBehind`
    check parts.countBehind(bounds, before, "do cadzu", 0) == 0  # `countBehind`


  test "Statement whose NIF stays is judged again once a word follows it":
    # `NIF` cu jarco le stuzi poi le gerna cu sisti bu'u ke'a
    #   .i ri cu du le fanmo be le selci'a .a le krasi be le bavla'i valsi
    var
      parts = "mi klama le ".nifWhole.toParts
      words_read: WordsRead
    let
      line = parts[0].nif
      nif = "mi klama le i ko".nifWhole
    check parts[0].faults.mapIt(it.level) == @[GroupNotice.Incomplete]  # `CLL 21.1`
    let renewal = parts.renew(words_read, 0, nif.replace(HEADER, "").linesNif)
    check renewal == Renewal(stay: 1, fresh: 1, judged: @[0])  # `#1764`
    check parts[0].nif == line and parts[0].faults.mapIt(it.level) == @[GroupNotice.Manual]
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
    let faults_deep = ("lo " & "nu ".repeat(100) & "klama").nifWhole.toParts[0].faults
    check faults_deep.mapIt(it.reason) == @[RefusalText.Depth]
    check faults_deep[0].wanted.len == 0 and faults_deep[0].classes.len == 0


  test "Error stands at the word that stops the grammar, else at the last word before the stop":
    # `NIF` cu ciska le stuzi poi le gerna cu sisti bu'u ke'a
    #   .i se ki'u bo le cipra cu tcidu le stuzi fi le selci'a be fi `NIF`
    var counts: array[bool, int]
    for (name, text) in textsCorpora():
      let words = text.splitWhitespace
      if words.len > WORDS_DAMAGED_MOST: continue
      for k in 0 ..< words.len:
        let damaged = (words[0 ..< k] & words[k+1 .. ^1]).join(" ")
        checkpoint name & ": " & damaged
        for part in damaged.nifWhole.toParts:
          var at = part.nif.find(MARK_STOP)
          for fault in part.faults:
            if fault.reason != RefusalText.Grammar: continue
            let
              pieces = part.nif[at + MARK_STOP.len .. ^1].split({' ', '('}, maxsplit = 3)
              stop = pieces[0].parseInt
              starts = part.words.mapIt(it.start)
            at = part.nif.find(MARK_STOP, at + 1)
            check fault.rule.replace('-', '_') == pieces[2]  # `NIF`
            check fault.is_end == (stop notin starts)  # `#1016`
            check fault.words.len > 0 and fault.classes.len > 0  # `CLL 21.1`
            if fault.words.len == 0: continue
            let (start, last) = (starts[fault.words[0]], starts[fault.words[^1]])
            if fault.is_end: check last < stop and not starts.anyIt(it > last and it < stop)
            else:
              # zo ba'e po'o ka'e zvati le jbini be le stuzi bei le valsi
              check start >= stop and part.words.allIt(it.start < stop or it.start >= start or
                  it.letters.selmaho == some(Selmaho.Bahe))  # `CLL 19.11`
            inc counts[fault.is_end]
          check at < 0
    checkpoint "le cipra cu tcidu " & $counts & " nu sisti"
    check counts[false] >= COUNT_STOPPED_LEAST and counts[true] >= COUNT_ENDED_LEAST


  test "Box of an error holds the parts of its finding, and escapes each one":
    let parts = "mi klama <b>`".nifWhole.toParts & "lo mlatu cu cu klama".nifWhole.toParts
    for part in parts:
      if part.faults.len == 0: continue
      for language in Language:
        let html = part.toHtmlFaults(language)
        checkpoint html
        check html.isClosed
        check html.count("<details>") == part.faults.countIt(it.classes.len > 0)
        for fault in part.faults:
          let notice = part.toNotice(fault, language)
          check "<li class=\"fault " & $notice.group & "\">" in html  # `#1532`
          check "lang=\"jbo\">" & notice.actual.get.escaped & "</span>" in html  # `XIII.6`
          check notice.summary.replace("`", "") in html.stripped  # `#1532`
          for item in notice.expected_items: check item in html  # `#1016`
          if fault.classes.len > 0: check language.classes(fault.classes.len) in html  # `XIII.4`


  test "Quoted text and signs take no colour of a refused word":
    for text in ["zoi gy. a <b> & c .gy. cu melbi", "li 16 du li 5%",
        "\"mi klama\" (to'u) se cusku «do go'i»", "mi ponse ($5)", "mi ponse «5€»", "mi ponse (½)"]:
      let html = text.nifWhole.toParts.mapIt(it.toHtmlLine(text, 0 ..< text.len)).join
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
        let
          columns = rng.columnsFor(part.words.len)
          words = part.labels(columns, widths)
        checkpoint name
        check words.len == part.layers.bars.len
        for k in 0 ..< words.len:
          let bar = part.layers.bars[k]
          var expected = -1
          for w in bar.first .. bar.last:
            let is_opening = w == bar.first or not columns[w].isBeside(columns[w-1])
            if not is_opening or expected >= 0: continue
            var last = w
            while last < bar.last and columns[last+1].isBeside(columns[w]): inc last
            let width = columns[last].right - columns[w].left
            if width >= widths[bar.category] + GAP_LABEL: expected = w
          check words[k] == expected
          if expected >= 0: inc labeled
    check labeled >= COUNT_LABELED_LEAST


  test "Layer draws each bar once on each line of text, in one shape for each kind and rule":
    var
      rng = initRand(SEED)
      count_pieces, count_shapes = 0
      widths: array[Category, float]
    for category in Category: widths[category] = 20.0 + 5.0 * float(category.ord)
    for k, (name, text) in textsCorpora():
      if k mod STRIDE_LABELED > 0: continue
      for part in text.nifWhole.toParts:
        template bars: untyped = part.layers.bars
          ## sinxa ro linji
        let
          columns = rng.columnsFor(part.words.len)
          labels = part.labels(columns, widths)
          heights = part.heights(labels)
          html = part.toHtmlLayer(columns, labels, widths, Language.English)
        checkpoint name & ": " & html
        check html.isClosed
        for bar in 0 ..< bars.len:  # lo linji poi se cmene cu sraji zmadu
          let height = heights[bars[bar].height+1] - heights[bars[bar].height]
          check height == (if (0 ..< bars.len).anyIt(labels[it] >= 0 and
              bars[it].height == bars[bar].height): 2 else: 1) * HEIGHT_BARE  # `heights`

        # ro dacti cu ponse ro pagbu be ro linji be vo'a ta'i le porsi
        let shapes = html.split("<g ")[1 .. ^1]
        var titles: seq[string]
        for shape in shapes:
          let
            title = shape.between("<title>", "</title>")
            path = shape.between("<path d=\"M", "\"/>")
            category = bars[(0 ..< bars.len).toSeq.filterIt(bars[it].titled == title)[0]].category
          titles.add title
          check shape.startsWith("class=\"" & CLASS_MARK[category] & "\" style=\"--k:" &
            HUE_CATEGORY[category] & "\">")
          check shape.count("<path class=\"whole\" d=\"M" & path & "\"/>") ==
            ord(CLASS_MARK[category] in ["dash", "dot"])  # `MARKS_PARTED`
          var
            strokes = path.split('M')
            texts = shape.split("<text ")[1 .. ^1]
          for bar in 0 ..< bars.len:
            if bars[bar].titled != title: continue
            var w = bars[bar].first
            while w <= bars[bar].last:
              var last = w
              while last < bars[bar].last and columns[last+1].isBeside(columns[w]): inc last
              require strokes.len > 0  # `pieces`
              let
                ends = strokes[0].split({' ', 'H'}).mapIt(it.parseFloat)
                width = if labels[bar] == w: widths[bars[bar].category] else: 0.0
                inset = if w == bars[bar].first: 1.0 else: 0.0
                outset = if last == bars[bar].last: -1.0 else: OVERHANG_BAR
                y = ends[1] - columns[w].top

              # le cukla fanmo be pa linji cu ganra `1.5px`
              check abs(ends[0] - 1.5 - columns[w].left - inset - width) < 0.06  # `INSET_BAR`
              check abs(ends[2] + 1.5 - columns[last].right - outset) < 0.06  # `OVERHANG_BAR`
              check ends[2] >= ends[0]
              check y > float(heights[bars[bar].height]) + 2
              check y < float(heights[bars[bar].height+1]) - 2  # `heights`
              strokes.delete(0)
              if labels[bar] == w:
                require texts.len > 0
                check texts[0].between("x=\"", "\"").parseFloat - columns[w].left in -0.1 .. 1.1
                check texts[0].between("y=\"", "\"").parseFloat == ends[1]
                check texts[0].between(">", "</text>") ==
                  NAMES_CATEGORY[bars[bar].category][Language.English]
                texts.delete(0)
              inc count_pieces
              w = last + 1
          check strokes.len == 0 and texts.len == 0
          inc count_shapes
        check titles.deduplicate == titles  # `toHtmlLayer`
        check bars.mapIt(it.titled).deduplicate.sorted == titles.sorted
    checkpoint $(count_pieces, count_shapes)
    check count_pieces >= COUNT_PIECES_LEAST and count_shapes >= COUNT_SHAPES_LEAST


  test "List of classified words empties at its limit, and classifies on as when read anew":
    # no selci'a pe le selci'agri cu vasru so'i valsi banzu lo nu klama le jimte
    var words_read: WordsRead
    for n in 0 .. WORDS_KEPT_MOST:
      discard words_read.readAgain(nameBuilt(n))
      if words_read.len == WORDS_KEPT_MOST: check n == WORDS_KEPT_MOST - 1  # `WORDS_KEPT_MOST`
    check words_read.len == 1  # `WORDS_KEPT_MOST`
    for word in [nameBuilt(WORDS_KEPT_MOST), nameBuilt(0), "klama", "xyzzq"]:
      var fresh: WordsRead
      check words_read.readAgain(word) == fresh.readAgain(word)  # `readAgain`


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


  test "Shared ending of two texts begins between letters, and counts no shared opening again":
    check sharedEnd("mi klama", "do klama", 0) == 6
    check sharedEnd("aa", "a", 1) == 0 and sharedEnd("aa", "a", 0) == 1
    check sharedEnd("\u00E9 mi", "\u0169 mi", 0) == 3  # re lerfu cu fanmo pa mintu me `byte` me'u
    check sharedEnd("", "mi", 0) == 0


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


  test "Edit counts as small up to its limit, and as one of a long sentence where it touches it":
    check isEditedBy("mi klama", "mi pu klama", 3) and not isEditedBy("mi klama", "mi pu klama", 2)
    check isEditedBy("mi pu klama", "mi klama", 0)  # lo nu vimcu cu jmina no lerfu
    let
      text = "mi klama .i do cadzu le bisli .i ko cliva"
      bounds = [0 .. 8, 9 .. 29, 30 .. 40]  # li 9 .e li 21 .e li 11 ni clani
    for (at, is_in) in [(3, false), (8, false), (9, true), (20, true), (30, true), (31, false)]:
      checkpoint $at
      check bounds.isEditedIn(text, text[0 ..< at] & "#" & text[at .. ^1], 20) == is_in
      check not bounds.isEditedIn(text, text[0 ..< at] & "#" & text[at .. ^1], 21)


  test "Text counts as edited where half of the shorter one stays":
    check isEdited("mi klama", "mi klama le zarci") and isEdited("mi klama", "mi pu klama")
    check not isEdited("mi klama", "lo gerku cu blabi")
