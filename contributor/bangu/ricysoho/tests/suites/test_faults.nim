## cipra le notci be ro srera poi le genturfa'i cu jarco ke'a to `src/ricysoho/faults.nim` toi
##   .i `crier` cu ciska ro notci ta'i pa linji
##   .i se ki'u bo le cipra cu karbi ro pagbu be le notci ta'i pa selci'a

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]

import crier

import ../../src/browser/tree
import ../../src/ricysoho/[entries, faults, nif, prose, selmaho, terms]
from ../../src/ricysoho/lists/cmavo import LIST_CMAVO
from ../../src/ricysoho/tanru import Refusal


const  # lo stodi pe le cipra pe lo notci
  FINDINGS = [
    ("lo mlatu cu cu klama", "sentence: actual=\"cu\" expect=\"bridi-tail\" message=\"This word " &
      "cannot stand here, but `bridi-tail` can.\"", 41),  # `#1016`
    ("mi klama le", "sumti-6 incomplete: actual=\"le\" expect=\"sumti-tail\" message=\"After " &
      "this word, the grammar waits for `sumti-tail`.\"", 49),  # `#1016`
    ("mi klama le .i do cadzu", "sumti-6: actual=\"le\" expect=\"sumti-tail\" message=\"After " &
      "this word, the grammar waits for `sumti-tail`.\"", 49),
    ("ge mi gi", "gik incomplete: actual=\"gi\" expect=\"sumti-4\" message=\"After this word, " &
      "the grammar waits for `sumti-4`.\"", 42),
    ("mi klama na", "gihek incomplete: actual=\"na\" message=\"The statement cannot end after " &
      "this word.\"", 4),
    ("cu klama", "text: actual=\"cu\" message=\"This word cannot stand here, but other word " &
      "classes can.\"", 71),
    ("mi klama do ba'e cu", "tail-terms: actual=\"cu\" expect=\"terms-1\" message=\"This word " &
      "cannot stand here, but `terms-1` can.\"", 55),  # `CLL 19.11`
    ("li pa su'i broda zei klama", "mex: actual=\"broda zei klama\" expect=\"mex-1\" message=" &
      "\"This word cannot stand here, but `mex-1` can.\"", 44),  # `CLL 4.6`
    ("lo " & "nu ".repeat(100) & "klama", "text: actual=\"nu\" message=\"The parts are nested " &
      "too deep here.\"", 0),  # `DEPTH_MOST` pe `grammar.nim`
    ("xyzzq", "Stream.Letter: actual=\"xyzzq\" message=\"This is no Lojban word. It holds a " &
      "letter that Lojban does not use.\"", 0),  # `CLL 3.1`
    ("mi klama lo'u", "Quotation incomplete: actual=\"lo'u\" message=\"This quotation has no " &
      "end, or quotes nothing.\"", 0),  # `CLL 19.9`
    ("mi si do klama", "Erasure note: actual=\"mi\" message=\"This word is erased.\"", 0),
      # `CLL 19.13`
    ("mi klama fa'o cadzu", "FAhO note: actual=\"fa'o\" message=\"fa'o ends the text.\"", 0),
      # `CLL 19.15`
  ]
    ## pa selci'a .e le notci be le pamoi srera be'o .e le te kancu be lo selma'o poi se curmi
  OPENINGS = ["", "lo mlatu cu", "mi klama le", "mi klama do", "mi na", "ge mi gi", "li pa su'i",
      "mi klama xi", "mi klama na", "lu mi klama", "mi klama lo broda be do", "mi klama gi'e",
      "li pa", "la", "coi", "mi klama do .i", "mi klama do poi"]
    ## lo krasi be pa jufra be'o poi pa cipra valsi cu se jmina ke'a
  STOPS = ["cu", "me'u", "ku'o", "te'u", "toi", "li'u", "se'u"]
    ## lo valsi poi su'o ke'a na se curmi ba ro lo krasi
  COUNT_FITTED_LEAST = 800  ## lo klani be lo selma'o poi le cipra cu cipra ke'a
  WORDS_QUOTING = {"ZO": "zo mi", "ZOI": "zoi gy. a .gy.", "LOhU": "lo'u mi le'u"}
    ## lo mulno se sitna poi basti pa cmavo


func parts(text: string): seq[Part] = text.readTextParts.reading.toNifParts.toParts
  ## ro jufra pe pa selci'a


func noticesFirst(text: string): array[Language, Notice] =
  ## le notci be le pamoi srera be pa selci'a ta'i ro bangu
  for part in text.parts:
    if part.faults.len == 0: continue
    for language in Language: result[language] = part.toNotice(part.faults[0], language)
    return



func wordFor(class: string): string =
  ## pa valsi pe pa selma'o .a `BRIVLA`
  for (quoting, words) in WORDS_QUOTING:
    if quoting == class: return words
  for entry in LIST_CMAVO:
    if $entry.selmaho == class: return entry.word
  "klama"


func classesAt(text: string, start: int): seq[string] =
  ## ro selma'o poi se curmi bu'u `start`
  ##   .i kunti va'o lo nu le gerna na sisti bu'u ri
  for part in text.parts:
    for fault in part.faults:
      if fault.classes.len == 0 or fault.is_end: continue
      if part.words[fault.words[0]].start == start: return fault.classes



suite "Internal: Finding of each error":
  test "Finding holds its rule, its word, what the grammar waits for and its words":
    for (text, line, count) in FINDINGS:
      let notices = text.noticesFirst
      checkpoint text
      check notices[Language.English].render(Form.Line) == line  # `#1532`
      check notices[Language.English].expected_items.len == count  # `CLL 21.1`


  test "Each word class that a finding lists fits at its place":
    # pa valsi pe ro selma'o cu basti le valsi poi na se curmi
    var count = 0
    for opening in OPENINGS:
      let start = if opening.len > 0: opening.len + 1 else: 0
      var classes: seq[string]
      for stop in STOPS:
        if classes.len == 0: classes = (opening & " " & stop).strip.classesAt(start)
      checkpoint "`" & opening & "`"
      check classes.len > 0
      for class in classes:
        checkpoint class
        check (opening & " " & class.wordFor).strip.classesAt(start).len == 0  # `CLL 21.1`
        inc count
    checkpoint $count
    check count >= COUNT_FITTED_LEAST


  test "Language changes the words of a finding alone":
    for (text, _, _) in FINDINGS:
      var notices = text.noticesFirst
      checkpoint text
      check notices[Language.English].summary != notices[Language.Lojban].summary  # `XIII.1`
      for language in Language: notices[language].summary = ""
      check notices[Language.English] == notices[Language.Lojban]  # `XIII.2`


  test "Each reason has a name of its own, and no message holds the word":
    # pa papri cu skicu le bangu be le valsi po'o to `XIII.6` toi
    var names: seq[string]
    for reason in RefusalText:
      if reason in {RefusalText.Grammar, RefusalText.Depth}: continue
      for k in -1 .. Refusal.high.ord:
        let fault = Fault(reason: reason, words: @[0],
            refusal: if k < 0: none(Refusal) else: some(Refusal(k)))
        names.add fault.toNotice("bla`bla", Language.English).rule
        for language in Language:
          let notice = fault.toNotice("bla`bla", language)
          check notice.actual == some("bla`bla") and "bla" notin notice.summary  # `XIII.6`
          check notice.rule == names[^1]  # `XIII.2`
    check names.deduplicate.len == names.len  # `XIII.2`
