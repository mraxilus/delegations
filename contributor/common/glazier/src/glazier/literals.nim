## Find each word that source of page or window writes itself, instead of naming row of its table.
##   Table of shown words is only useful while it is whole (Article XIII.9).
##     Word left beside it is copy that drifts, and that second language never reaches.
##   Four routines, since four kinds of source put words in front of reader.
##     `wordsMarkup`: each text, and each attribute that standard calls translatable.
##       So does text that style sheet adds, and what script in markup hands over.
##     `wordsScript` and `wordsNim`: each literal that code hands to reader, by call or by write.
##       Source is full of selectors, names and reports, so other literals pass, but for two.
##         Whole sentence counts wherever it stands, but for last three rows below.
##         So does text between two tags, and attribute that reader meets.
##     `wordsNimWhole`: each literal of module whose words all reach reader.
##   What page hands text over by is known here; `Conventions` name what project itself does.
##   |---------------------|----------------------------------------------------------------------|
##   | Passes              | Because                                                              |
##   |---------------------|----------------------------------------------------------------------|
##   | `translate="no"`    | element holds data, notation or name that code declares              |
##   | `@WORD:Save@`       | token, which build fills from table                                  |
##   | `toast(words)`      | variable; literal that it was given earlier is not seen as handed    |
##   | `byId("close")`     | literal names thing, as argument that `Conventions` leave out does   |
##   | `"##close"`         | id of Dear ImGui, which that library never shows                     |
##   | `raise`, `assert`   | words are for person who works on code (Article XIII.2)              |
##   | `a == "close"`      | code compares literal, or finds member by it, as `names["close"]`    |
##   | `literals_kept`     | project says that text is name, format or notation                   |
##   |---------------------|----------------------------------------------------------------------|
##   Cost: label that travels through variable, named argument or key of object passes, where it is
##       no sentence and holds no markup.
##     So does one written by index, as `row['title'] = 'close'`, or given to type first, as
##         `toast[string]("close")` of Nim.
##     Test that reads page or window with longer words sees each (`words.nim`).
##   Source is read as text (`markup.nim`, `roles.nim`), and never compiled.
##     Cost: code that builds text in ways not known there is passed over in silence.
##   Pure, so suite holds each rule on both backends.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, strutils]

import ./[markup, roles]

export ARGUMENTS_ALL, Call, Conventions

type Finding* = tuple[line: int, text: string]
  ## Define one word found: its line, and its text, with `…` where code puts value.



#[ Texts of Code ]#

func endJoined(code: string, last: int, dialect: Dialect): int =
  ## Find first quote of literal that code joins behind one that ends at index, or -1.
  ##   Only values and signs that join stand between two, outside every bracket.
  let sign = if dialect == Dialect.Nim: '&' else: '+'
  var
    depth = 0
    i = code.after(last)
    is_after = false  # Sign that joins is what stands last.
  if i >= code.len or code[i] != sign: return -1
  while i < code.len:
    let c = code[i]
    case c
    of BRACKETS_OPENING: inc depth
    of BRACKETS_CLOSING:
      if depth == 0: return -1
      dec depth
    of '"':
      if depth == 0: return if is_after: i else: -1
    of ',', ':', ';', '=', '?':
      if depth == 0: return -1
    of '\n':
      if depth == 0 and dialect == Dialect.Nim and not is_after: return -1
    else: discard
    if c notin Whitespace: is_after = c == sign
    inc i
  -1


func wordsCode(
  source: string, start: int, dialect: Dialect, conventions: Conventions, is_whole: bool
): seq[Found] =
  ## List words that code writes itself, by index in what holds it, which starts at `start`.
  ##   Texts that code joins are read as one, so sentence or tag may go from one into next.
  let scan = source.readLiterals(dialect, conventions)
  var is_read = newSeq[bool](scan.literals.len)
  for one in 0..scan.literals.high:
    if is_read[one]: continue

    # Join texts, and remember where each one opens.
    var
      text = ""
      pieces: seq[tuple[at, slot: int]]
      is_shown = false
      slot = one
    while true:
      let literal = scan.literals[slot]
      is_read[slot] = true
      pieces.add (text.len, slot)
      if literal.role == Role.Exempt: text.add VALUE
      else:
        is_shown = is_shown or literal.role == Role.Shown or
            (literal.role == Role.Loose and is_whole)
        var shown = literal.text
        if dialect == Dialect.Nim:  # Dear ImGui shows no text from `##` on.
          let mark = shown.find("##")
          if mark >= 0 and mark + 2 < shown.len and shown[mark+2] notin Whitespace:
            shown.setLen mark
        text.add shown
      let joined = scan.code.endJoined(literal.last, dialect)
      if joined < 0: break
      text.add VALUE
      while scan.literals[slot].first < joined: inc slot
    let is_inside = text.isInsideTag
    if not (is_shown or is_inside or text.isSentence or text.isMarkup(is_closing = true)): continue

    # Find line of each word, since text and its literal break into lines at same places.
    var found: seq[Found]
    if is_inside or text.isMarkup(is_closing = false):
      let
        opening = if is_inside: "<x " else: ""  # Tag of any name takes attributes that go on.
        page = readPage(opening & text)
      for (at, words) in page.found: found.add (at - opening.len, words)
      for (at, script) in page.scripts:
        found.add script.wordsCode(at - opening.len, Dialect.Script, conventions, is_whole = false)
    elif text.isShown: found = @[(text.opening, text.told)]
    var
      place = scan.literals[one].first
      piece, i = 0
    for (at, words) in found.sorted:
      while i < at or (piece < pieces.high and pieces[piece+1].at == i):
        if piece < pieces.high and pieces[piece+1].at == i:
          inc piece
          place = scan.literals[pieces[piece].slot].first
        if i < at:
          if text[i] == '\n': place = source.findOrEnd("\n", place) + 1
          inc i
      result.add (start + place, words)



#[ Findings ]#

func toFindings(found: seq[Found], source: string, conventions: Conventions): seq[Finding] =
  ## Give each word with line that it stands on, in order of source, but those that project keeps.
  var (line, i) = (1, 0)
  for (at, text) in found.sorted:
    if text in conventions.literals_kept: continue
    while i < min(at, source.len):
      if source[i] == '\n': inc line
      inc i
    result.add (line, text)


func wordsMarkup*(source: string, conventions = Conventions()): seq[Finding] =
  ## List words that markup writes itself: in text, and in each attribute that reader meets.
  ##   Style sheet in it is read for `content`, and script as `wordsScript` reads one.
  let page = source.readPage
  var found = page.found
  for (at, script) in page.scripts:
    found.add script.wordsCode(at, Dialect.Script, conventions, is_whole = false)
  found.toFindings(source, conventions)


func wordsScript*(source: string, conventions = Conventions()): seq[Finding] =
  ## List words that script or TypeScript hands to reader itself.
  source.wordsCode(0, Dialect.Script, conventions, is_whole = false).toFindings(source, conventions)


func wordsNim*(source: string, conventions = Conventions()): seq[Finding] =
  ## List words that Nim hands to reader itself, in page or in window.
  source.wordsCode(0, Dialect.Nim, conventions, is_whole = false).toFindings(source, conventions)


func wordsNimWhole*(source: string, conventions = Conventions()): seq[Finding] =
  ## List words of Nim whose every literal reaches reader, as module that draws panels.
  ##   Passed over: text for person who works on code, and literal that names thing.
  source.wordsCode(0, Dialect.Nim, conventions, is_whole = true).toFindings(source, conventions)
