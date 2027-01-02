## cipra le nu sisku lo valsi .e lo se zukte ne'i le liste be lo se zukte to `search.nim` toi
##   .i lo cunso se sisku cu se cipra fi lo nu sisku sepi'o ro jbini be le selci'a
##   .i lo cipra pe le liste poi selpu'i cu na zukte va'o lo nu `lojban-common` na zvati gi'a na
##       mapti le stosni to `Article IX.9` toi
##
## ni'o no papri cu casnu le porsi be lo se facki
##   .i se ki'u bo lo cmene be le vi cipra cu cfari fi `Internal:`

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, random, sequtils, strutils, tables, unittest]

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tools/lists
import ../../src/browser/search
import ../../tools/meanings


const  # lo stodi pe le cipra pe le nu sisku
  WORDS = [
    ("klama", "come", "x1 comes to destination x2 from origin x3"),
    ("kolme", "coal", "x1 is a quantity of coal from source x2"),
    ("ciksi", "explain", "x1 explains x2 to x3 with explanation x4"),
    ("zarci", "market", "x1 is a market selling x2"),
    ("go", "if and only if", "logical connective: forethought if and only if"),
  ]
    ## lo valsi .e lo glico valsi .e lo smuni poi le cipra cu finti ke'a
    ##   .i lo smuni cu frica lo smuni pe le liste poi selpu'i
  LABELS = ["Copy as NIF", "Explain this sentence", "Show glosses on words"]
    ## lo cmene be lo se zukte poi le cipra cu cipra ke'a
  SEED_SEARCH = 1245  ## lo tsiju be lo cunso se sisku .e lo cunso selci'a
  COUNT_SEARCH = 4000  ## lo klani be lo cunso se sisku poi le cipra cu cipra ke'a
  COUNT_KIND_LEAST = 200
    ## lo traji cmalu klani be lo se sisku pe ro klesi be lo nu mapti to `IX.3` toi
  TEXT_LONGEST = 12  ## lo traji klani be lo lerfu be lo cunso selci'a
  QUERY_LONGEST = 3  ## lo traji klani be lo lerfu be lo cunso se sisku
  LENGTH_MOST = 65535  ## le traji klani be lo lerfu be pa selci'a poi `search.nim` cu ka'e sisku
  MOST = 3  ## lo traji klani be lo se facki poi le cipra cu cipra ke'a


func entries(): seq[Entry] =
  ## ro valsi pe `WORDS` ta'i lo selci'a poi se cenba fi `normal`
  for (word, gloss, definition) in WORDS: result.add toEntry(word, gloss, definition)


func isWord(text: string, at: int): bool =
  ## jdice lo du'u le lerfu pe le stuzi `at` cu pagbu pa valsi ta'i le stodi pe le se cipra
  at in 0..<text.len and text[at] in strutils.Letters + Digits + {'\''}


func isLettersIn(letters, text: string): bool =
  ## jdice lo du'u ro lerfu be `letters` cu zvati `text` ta'i le porsi
  var k = 0
  for character in text:
    if k < letters.len and character == letters[k]: k += 1
  k == letters.len


func matchedReference(query, text: string, field: Field): Option[Match] =
  ## le nu le se sisku cu mapti le selci'a sepi'o ro stuzi .e ro jbini
  ##   .i ro re selci'a cu pu se cenba fi `normal`

  # facki lo stuzi poi le se sisku cu krasi pa valsi bu'u ke'a
  if query.len == 0: return some(Match(kind: Start, field: field, length: text.len))
  for at in 0 .. text.len - query.len:
    if text[at..<at+query.len] != query or text.isWord(at - 1): continue
    let kind = if text.isWord(at + query.len): Start else: Exact
    if result.isNone or kind < result.get.kind:
      result = some(Match(kind: kind, field: field, at: at, length: text.len))
  if result.isSome or field == Definition: return

  # facki lo traji cmalu jbini poi vasru ro lerfu be le se sisku ta'i le porsi
  let letters = query.replace(" ", "")
  for first in 0..<text.len:
    for last in first..<text.len:
      if not letters.isLettersIn(text[first..last]): continue
      let gaps = last - first + 1 - letters.len
      if result.isNone or gaps < result.get.gaps:
        result = some(Match(kind: Letters, field: field, gaps: gaps, at: first,
            length: text.len))
      break


func bestReference(query: string, entry: Entry): Option[Match] =
  ## le traji vajni nu le se sisku cu mapti pa selci'a be le valsi sepi'o `matchedReference`
  for (text, field) in [(entry.word, Lojban), (entry.gloss, Gloss),
      (entry.definition, Definition)]:
    if text.len == 0: continue
    let found = matchedReference(query, text, field)
    if found.isSome and (result.isNone or found.get < result.get): result = found


func rankedReference(query: string, entries: openArray[Entry], most: int): seq[(int, Match)] =
  ## ro valsi poi le se sisku cu mapti ke'a sepi'o lo nu porsi ro se facki gi'e katna le liste
  ##   .i le porsi cu se jdice le klesi .e le selci'a .e lo kunti .e le stuzi .e le klani .e le
  ##       valsi
  let query = query.normal
  if query.len == 0: return
  var keyed: seq[(Kind, Field, int, int, int, string, int)]
  for k, entry in entries:
    let found = query.bestReference(entry)
    if found.isNone: continue
    let m = found.get
    keyed.add (m.kind, m.field, m.gaps, m.at, m.length, entry.word, k)
  keyed.sort
  for key in keyed[0..<min(keyed.len, most)]:
    result.add (key[6], Match(kind: key[0], field: key[1], gaps: key[2], at: key[3],
        length: key[4]))


proc isInstalled(name, pin: string): bool =
  ## jdice lo du'u `lojban-common` cu zvati gi'e ponse lo liste poi mapti le stosni
  fileExists(getEnv(KEY_LISTS, DIRECTORY_LISTS) / name) and readSource(name).digest == pin



suite "Internal: Search":

  test "Match kind orders whole word, then word start, then letters in order, then none":
    check matched("klama", "klama", Lojban).get.kind == Exact
    check matched("go", "Come or go.", Gloss).get.kind == Exact
    check matched("kla", "klama", Lojban).get.kind == Start
    check matched("lam", "klama", Lojban).get == Match(kind: Letters, field: Lojban, gaps: 0,
        at: 1, length: 5)
    check matched("klm", "klama", Lojban).get == Match(kind: Letters, field: Lojban, gaps: 1,
        at: 0, length: 5)
    check matched("xyz", "klama", Lojban).isNone
    check Match(kind: Exact, field: Definition) < Match(kind: Start, field: Lojban)
    check Match(kind: Start, field: Definition) < Match(kind: Letters, field: Lojban)


  test "Field orders Lojban, then command, then gloss, then definition, at one kind":
    let matches = Field.toSeq.mapIt(matched("go", "go", it).get)
    for k in 1..<matches.len:
      check matches[k-1] < matches[k]
      check not (matches[k] < matches[k-1])


  test "Rank breaks tie of kind, field and gaps by earlier place, then by shorter text":
    let
      early = matched("go", "go far", Gloss).get
      late = matched("go", "to go", Gloss).get
      short = matched("go", "go", Gloss).get
    check (early.kind, early.gaps, late.kind, late.gaps) == (Exact, 0, Exact, 0)
    check early < late
    check not (late < early)
    check short < early
    check not (early < short)


  test "Match keeps each of its numbers up to longest text, and longer text is refused":
    let
      last = LENGTH_MOST - 1
      far = 'a'.repeat(last) & "t"
      wide = "t" & 'a'.repeat(last - 1) & "k"
    for field in [Lojban, Command, Gloss]:
      check matched("t", ' '.repeat(3) & 'a'.repeat(last - 1) & " t", field).get ==
          Match(kind: Exact, field: field, at: last, length: LENGTH_MOST)
      check matched("t", far, field).get == Match(kind: Letters, field: field, at: last,
          length: LENGTH_MOST)
      check matched("tk", wide, field).get == Match(kind: Letters, field: field,
          gaps: last - 1, at: 0, length: LENGTH_MOST)
    expect AssertionDefect: discard matched("t", far & "a", Lojban)
    expect AssertionDefect: discard toEntry("klama", "come", far & "a")


  test "Normal form drops case, stops, commas and runs of whitespace, and holds again":
    check normal("  Copy as NIF. ") == "copy as nif"
    check normal("ko'a,\t \nmi") == "ko'a mi"
    check normal(" .,\t") == ""
    var rng = initRand(SEED_SEARCH)
    for k in 0..<COUNT_SEARCH:
      let text = newSeqWith(rng.rand(0..TEXT_LONGEST), rng.sample("aB .,\t'")).join
      checkpoint text.escape
      check text.normal.normal == text.normal


  test "Matcher equals search of every place and every window, over random texts":
    var
      rng = initRand(SEED_SEARCH)
      counts: array[Kind, int]
      count_none = 0
    for k in 0..<COUNT_SEARCH:
      let
        text = newSeqWith(rng.rand(0..TEXT_LONGEST), rng.sample("ab '")).join.normal
        query = newSeqWith(rng.rand(1..QUERY_LONGEST), rng.sample("ab '")).join.normal
        field = if k mod 4 == 0: Definition else: Lojban
        found = matched(query, text, field)
      checkpoint $(query, text, field)
      check found == matchedReference(query, text, field)
      if found.isSome: counts[found.get.kind] += 1 else: count_none += 1
    checkpoint $(counts, count_none)
    check counts.allIt(it >= COUNT_KIND_LEAST)
    check count_none >= COUNT_KIND_LEAST


  test "Best match over several texts equals best of each text, over random texts":
    var
      rng = initRand(SEED_SEARCH)
      count_found = 0
    for k in 0..<COUNT_SEARCH:
      let
        query = newSeqWith(rng.rand(1..QUERY_LONGEST), rng.sample("ab '")).join.normal
        texts = newSeqWith(rng.rand(0..4),
            newSeqWith(rng.rand(0..TEXT_LONGEST), rng.sample("ab '")).join.normal)
      var best = none(Match)
      for text in texts:
        let found = matched(query, text, Command)
        if found.isSome and (best.isNone or found.get < best.get): best = found
      checkpoint $(query, texts)
      check matchedAny(query, texts, Command) == best
      if best.isSome: count_found += 1
    check count_found >= COUNT_KIND_LEAST


  test "Each part of a label matches the label in any case, and blank search matches each":
    for label in LABELS:
      for first in 0..<label.len:
        for last in first..<label.len:
          checkpoint $(label, first, last)
          check matched(label[first..last].toUpperAscii, label, Command).isSome
      check matched("  ", label, Command).get.kind == Start
    check matched("gloss", "Copy as NIF", Command).isNone


  test "Definition matches only at word start, since letters in order match most definitions":
    let definition = "x1 explains x2 to x3 with explanation x4"
    check matched("expl", definition, Definition).get.kind == Start
    check matched("xwx", definition, Gloss).get.kind == Letters
    check matched("xwx", definition, Definition).isNone
    check ranked("xwx", entries(), MOST).len == 0


  test "Ranked list equals sort of every match by rank then word, cut to its bound":
    let words = entries()
    var
      rng = initRand(SEED_SEARCH)
      count_cut = 0
    for k in 0..<COUNT_SEARCH:
      let
        query = newSeqWith(rng.rand(1..QUERY_LONGEST), rng.sample("acikmolr ")).join
        found = ranked(query, words, MOST)
      checkpoint query
      check found == rankedReference(query, words, MOST)
      if rankedReference(query, words, words.len).len > MOST: count_cut += 1
    check count_cut >= COUNT_KIND_LEAST


  test "Blank search finds no word":
    check ranked("", entries(), MOST).len == 0
    check ranked(" .\t", entries(), MOST).len == 0


  test "Whole gloss ranks word before words whose letters only match, and ties sort by word":
    let words = entries()
    check ranked("come", words, MOST).mapIt(words[it[0]].word) == @["klama"]
    check ranked("klm", words, MOST).mapIt(words[it[0]].word)[0..1] == @["klama", "kolme"]
    check ranked("Explain", words, MOST)[0][1] == Match(kind: Exact, field: Gloss, length: 7)



suite "Internal: Search of the wordlists":

  test "Gloss, word and letters find their word first in each list":
    if not (isInstalled("gismu.txt", DIGEST_GISMU) and isInstalled("cmavo.txt", DIGEST_CMAVO) and
        isInstalled("lujvo.txt", DIGEST_LUJVO)):
      checkpoint "`lojban-common` na zvati gi'a na mapti le stosni"
      skip()
    else:
      var words: seq[Entry]
      for word, meaning in toMeanings(readSource("gismu.txt").text,
          readSource("cmavo.txt").text, readSource("lujvo.txt").text):
        words.add toEntry(word, meaning.gloss, meaning.definition)
      for (query, word) in [("come", "klama"), ("klm", "klama"), ("zarci", "zarci"),
          ("blue", "blanu"), ("big", "barda"), ("market", "zarci")]:
        let found = ranked(query, words, MOST)
        checkpoint $(query, found.mapIt(words[it[0]].word))
        check found.len > 0 and words[found[0][0]].word == word
