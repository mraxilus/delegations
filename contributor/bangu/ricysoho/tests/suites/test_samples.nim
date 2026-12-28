## cipra le mupli poi ro lojbo selgu'a cu pilno ke'a to `samples.nim` toi
##   .i le genturfa'i cu tcidu ro valsi pe ro mupli
##   .i le re cmalu mupli cu du le re xe fanva poi `D2 a` cuxna ke'a
##   .i le romoi mupli cu du `citri lo glibau` to `#1382D5 b` toi
##   .i le notci pe ri cu cusku le terga'i .e le citri .e le crujva be ri

{.experimental: "strictFuncs".}

import std/[options, os, sequtils, sets, strutils, unittest]

import ../../src/ricysoho/[grammar, prose, samples, selmaho]
import ../../src/ricysoho/samples/citri_lo_glibau
import ../../tools/lines


const  # lo stodi pe le cipra pe lo mupli
  COUNTS_SHORT = [("la .gendlin.", 90), ("la .kits.", 219)]
    ## lo cmene be ro cmalu mupli be'o jo'u lo te kancu be lo valsi to `D2 a` pe `#1382` toi
  TALE = (title: "cicyractu .e cakyrespa", words: 574, paragraphs: 8)
    ## le cmene .e le te kancu be lo valsi .e le te kancu be lo ju'agri pe le lisri
  ARTICLE = (title: "citri lo glibau", count: 1797)
    ## le cmene .e le te kancu be lo valsi pe le prosa poi mupli to `#1382D5 b` toi
  COUNT_RULES_LEAST = 73
    ## lo mecraiterkancu be lo javni pe le gerna be'o poi le tricu be le prosa cu jarco ke'a
  PATH_NOTICE = currentSourcePath.parentDir / ".." / ".." / "src" / "ricysoho" / "samples" /
      "NOTICE.md"
    ## le judri be le notci be le prosa poi mupli


func addRules(rules: var HashSet[string], node: Node) =
  ## jmina lo cmene be ro javni poi cnita `node`
  if node.is_terminal: return
  rules.incl node.rule
  for child in node.children: rules.addRules(child)


func isQuotingParagraph(reading: ReadingMarked, node: Node, is_quoted = false): bool =
  ## jdice lo du'u xu kau zo ni'o zvati lo se sitna be zo lu ne'i `node`
  if node.is_terminal:
    return is_quoted and reading.units[node.at].terminal == Selmaho.Niho.toTerminal
  var is_inside = is_quoted
  for child in node.children:
    if child.is_terminal and reading.units[child.at].terminal == Selmaho.Lu.toTerminal:
      is_inside = true
    if reading.isQuotingParagraph(child, is_inside): return true



suite "Internal: Samples":
  test "Each sample reads whole, with no word refused":
    for (name, text) in SAMPLES:
      let reading = text.readTextMarked
      checkpoint name
      check reading.tree.stop.isNone  # `#1382`
      check reading.occurrences.allIt(it.reading.is_word)  # `#1382`


  test "Each sentence of each sample starts a line, and empty line stands before each paragraph":
    for (name, text) in SAMPLES:
      checkpoint name
      check text.toLines == text  # `#1432`


  test "Layout starts line at each sentence, with its opening words, and keeps each word":
    # zo .i poi zo zo .a zo lo'u sitna ke'a cu krasi no jufra
    for (text, laid) in [
      ("mi klama .i do citka", "mi klama\n  .i do citka"),
      ("mi klama.i do citka", "mi klama\n  .i do citka"),
      (".i mi klama .i je do citka", ".i mi klama\n  .i je do citka"),
      ("ni'o ni'o mi klama ni'o do citka", "ni'o ni'o mi klama\n\nni'o do citka"),
      ("mi cusku lu .i do citka li'u", "mi cusku\n  lu .i do citka li'u"),
      ("mi klama tu'e .i do citka tu'u", "mi klama\n  tu'e .i do citka tu'u"),
      ("mi klama to lu .i do li'u toi", "mi klama\n  to lu .i do li'u toi"),
      ("mi cusku lu ue .i do citka li'u", "mi cusku lu ue\n  .i do citka li'u"),
      ("mi klama .i .i do citka", "mi klama\n  .i .i do citka"),
      ("mi klama .i tu'e .i do citka tu'u", "mi klama\n  .i tu'e .i do citka tu'u"),
      ("mi klama ni'o .i do citka", "mi klama\n\nni'o .i do citka"),
      ("mi klama ni'o lu .i do citka li'u", "mi klama\n\nni'o lu .i do citka li'u"),
      ("mi klama .i ue .i do citka", "mi klama\n  .i ue\n  .i do citka"),
      ("mi klama .i si .i do citka", "mi klama .i si\n  .i do citka"),
      ("la .djan..i do citka", "la .djan.\n  .i do citka"),
      ("mi klama ku ku .i do citka", "mi klama ku ku\n  .i do citka"),
      ("mi klama to ni'o do citka toi", "mi klama\n\nto ni'o do citka toi"),
      ("mi cusku zo .i .i do citka", "mi cusku zo .i\n  .i do citka"),
      ("mi cusku lo'u .i ni'o le'u", "mi cusku lo'u .i ni'o le'u"),
      ("mi klama\nle zarci\n\n.i do citka", "mi klama\n  le zarci\n  .i do citka"),
      ("", ""),
    ]:
      checkpoint text
      check text.toLines == laid  # `#1432`
      check laid.toLines == laid  # pa nu rapli cu galfi no da


  test "Text of paragraphs lays out prose by sentence, and keeps each line of a verse":
    # lo pemci cu vasru zo .i poi na krasi pa linji
    check ["mi klama .i do citka", ".i mi klama\n  le zarci .i do\n  citka", "ko klama"].toText ==
      "mi klama\n  .i do citka\n\n.i mi klama\n  le zarci .i do\n  citka\n\nko klama"  # `#1432`
    check newSeq[string]().toText == ""


  test "Short samples hold the two translations that #1382D2 a chose, by count of words":
    for (name, count) in COUNTS_SHORT:
      let found = SAMPLES.filterIt(it[0] == name)
      checkpoint name
      check found.len == 1  # `#1382D2 a`
      if found.len == 1: check found[0][1].readTextMarked.occurrences.len == count  # `#1382D2 a`


  test "Tale of hare and tortoise is whole by count of words and paragraphs, and says that " &
      "tortoise travels with attention and that children listen":
    let found = SAMPLES.filterIt(it[0] == TALE.title)
    check found.len == 1
    if found.len == 1:
      let text = found[0][1]
      check text.readTextMarked.occurrences.len == TALE.words
      check text.count("ni'o") == TALE.paragraphs
      # zo cadli'u se rafsi zo cando
      #   .i zo .a'a cusku lo du'u le cusku po'o cu jundi
      check "ky. judli'u le rufsu" in text and "cadli'u" notin text  # `#1605D5 a`
      check "ju'i lojbo verba" in text and ".a'a" notin text


  test "Tale holds what siblings need of it: two pairs of sounds, and word xe":
    # `tsicrepu` nitcu re porsi be lo sance
    #   .i `rictaigau` nitcu zo xe
    let text = SAMPLES.filterIt(it[0] == TALE.title)[0][1]
    check "dl" in text and "a'a" in text  # `#1605D5 a`
    check text.readTextMarked.occurrences.anyIt(it.text == "xe")  # `#1605D5 a`


  test "Samples hold what parser needs of them: rules of grammar, and paragraphs in quotation":
    var rules: HashSet[string]
    let
      article = SAMPLES.filterIt(it[0] == ARTICLE.title)[0][1].readTextMarked
      kits = SAMPLES.filterIt(it[0] == "la .kits.")[0][1].readTextMarked
    rules.addRules(article.tree)
    check rules.len >= COUNT_RULES_LEAST  # `#1605`
    check kits.isQuotingParagraph(kits.tree)  # `#1605`


  test "Long sample holds article citri lo glibau by count of words, and its notice names its " &
      "revision, history and licence":
    let found = SAMPLES.filterIt(it[0] == ARTICLE.title)
    check TITLE_ARTICLE == ARTICLE.title  # `#1382D5 b`
    check found.len == 1  # `#1382D5 b`
    if found.len == 1:
      check found[0][1].readTextMarked.occurrences.len == ARTICLE.count  # `#1382D5 b`
    let notice = if fileExists(PATH_NOTICE): readFile(PATH_NOTICE) else: ""
    check ("oldid=" & $REVISION_ARTICLE) in notice  # `CC BY-SA 4.0 3(a)(1)(A)(v)`
    check ("curid=" & $PAGE_ARTICLE & "&action=history") in notice  # `CC BY-SA 4.0 3(a)(1)(A)(i)`
    check "CC BY-SA 4.0" in notice  # `CC BY-SA 4.0 3(a)(1)(C)`
