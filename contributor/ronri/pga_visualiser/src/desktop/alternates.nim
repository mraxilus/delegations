## Swap letter for form of it that suits its neighbours, as browsers do.
##
## Commit Mono states this in table `GSUB`, as lookups that `FEATURES` name.
##   Narrow letter beside wide one leans towards it, and mark beside capital or figure stands
##     higher. Every form is as wide as letter it stands for, so no width moves.
##   Letters of `->`, `>=` and their like join into one mark, as wide as letters that it takes.
##   Dear ImGui shapes no text, and draws letter that stands alone.
## Rules are read once, as font face loads. Each letter then costs one test for each rule that can
##   begin with it, since frame draws every line of figures anew.
##
##   |---------------|---------------------------------------------------------------|
##   | Part of table | What this reads of it                                         |
##   |---------------|---------------------------------------------------------------|
##   | Features      | Those of `FEATURES`, of Latin or default script               |
##   | Lookups       | Chains, type 6 of format 3, and extension that points at them |
##   | Chains        | Up to three letters, eight before them and eight after        |
##   | Forms         | One for one, type 1, or one for letters it joins, type 4      |
##   | Room          | Joined mark and blanks after it, type 2                       |
##   |---------------|---------------------------------------------------------------|
##
## Font face that states other kind of rule fails as it loads, rather than drawing half of them.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}
{.used.}  # Shim alone calls what this exports, and Nim sees no use of it.

import std/[options, strformat]

import ./font_tables



#[ Types ]#

const
  FEATURE_ALWAYS = "calt"  ## Name feature that browser sets all text with, unasked.
  FEATURES = [FEATURE_ALWAYS, "ss01", "ss02"]
    ## Name it and those that style sheet of page asks for, which join marks.
    ##   Style of field drops them, so what person types keeps its letters apart.
  RULES_MAX = 256  ## Bound rules of one font face; Commit Mono states 149.
  LISTS_MAX = 64  ## Bound lists of letters that rules name, one for each bit; it states 34.
  REACH_MAX = 8  ## Bound letters that rule reads on one side; it reads 6.
  LETTERS_RULE_MAX = 3  ## Bound letters that rule changes, or keeps from later ones.
  GLYPHS_MAX* = 4096  ## Bound glyphs of one font face; largest that ships holds 3,884.
  KIND_SINGLE = 1  ## Mark lookup that swaps one letter for one.
  KIND_ROOM = 2  ## Mark lookup that puts blanks after mark, so it takes room of what it joined.
  KIND_JOIN = 4  ## Mark lookup that swaps several letters for one mark.
  KIND_CHAIN = 6  ## Mark lookup that looks at neighbours.
  KIND_EXTENSION = 7  ## Mark lookup whose parts stand further on.

type
  Lists = uint64  ## Define set of lists that letter stands in, or that rule asks for.

  Reach = object  ## Define what rule asks of letters on one side, nearest first.
    lists: array[REACH_MAX, Lists]
    count: int

  Rule = object  ## Define one rule: letters, their neighbours, and where new form is stated.
    lookup: int
    is_asked: bool  # Whether style sheet asks for it, and field so goes without.
    letters: array[LETTERS_RULE_MAX, Lists]
    count: int
    before, after: Reach
    forms: int  # Place of table that states form, or zero where rule only stops later ones.
    is_joining: bool  # Whether that table swaps all its letters for one mark.

  Alternates* = object  ## Define rules of one font face, with lists that each glyph stands in.
    table: Table
    lists: array[GLYPHS_MAX, Lists]
    rules: array[RULES_MAX, Rule]
    count: int
    blank: int  # Glyph that draws nothing, which stands where joined letters stood.



#[ Rules ]#

func isMet(lists: openArray[Lists], reach: Reach, at, step: int): bool =
  ## Tell whether neighbours on one side stand in lists that rule asks for.
  for i in 0..<reach.count:
    let place = at + step * (i + 1)
    if place notin 0..<lists.len or (lists[place] and reach.lists[i]) == 0: return false
  true


proc read*(alternates: var Alternates, table: Table) =
  ## Read every rule of table `GSUB`, and list each glyph under what names it.
  alternates.table = table
  alternates.count = 0
  alternates.blank = -1
  var
    places: array[LISTS_MAX, int]
    count_places = 0
    rank_lookup = 0

  proc listed(alternates: var Alternates, at: int): Lists =
    ## Name list by its bit, and mark each glyph in it once.
    ##   Font face writes same list anew for each rule, so lists are told apart by what they hold.
    for i in 0..<count_places:
      if table.isSameList(places[i], at): return Lists(1) shl i
    doAssert count_places < LISTS_MAX, &"Rules must name at most {LISTS_MAX} lists."
    places[count_places] = at
    result = Lists(1) shl count_places
    inc count_places
    for glyph in table.covered(at):
      if glyph < GLYPHS_MAX: alternates.lists[glyph] = alternates.lists[glyph] or result

  proc readRoom(alternates: var Alternates, part: int) =
    ## Read blank that stands after joined mark, and refuse lookup that puts anything else.
    ##   `shape` puts blanks as it joins, since that lookup follows one that joins at once.
    var i = 0
    for mark in table.covered(part + table.word(part + 2)):
      let room = part + table.word(part + 6 + 2 * i)
      inc i
      doAssert table.word(room + 2) == mark, &"Joined mark must stay; got `{table.word(room + 2)}`."
      for j in 1..<table.word(room):
        let blank = table.word(room + 2 + 2 * j)
        doAssert alternates.blank in [-1, blank], &"Joined mark must end in blanks; got `{blank}`."
        alternates.blank = blank

  for lookup in table.lookups(FEATURES):
    inc rank_lookup
    var is_asked = true
    for place in table.lookups([FEATURE_ALWAYS]):
      if place == lookup: is_asked = false
    for (kind, part) in table.parts(lookup, KIND_EXTENSION):
      if kind == KIND_ROOM:
        alternates.readRoom(part)
        continue
      doAssert kind == KIND_CHAIN and table.word(part) == 3,
        &"Rule must be chain of format 3; got kind `{kind}` of format `{table.word(part)}`."
      doAssert alternates.count < RULES_MAX, &"Font face must state at most {RULES_MAX} rules."
      var
        rule = Rule(lookup: rank_lookup, is_asked: is_asked)
        at = part + 2

      # Read three runs of lists: letters before, letters themselves, letters after.
      for side in 0..2:
        let count = table.word(at)
        doAssert count <= (if side == 1: LETTERS_RULE_MAX else: REACH_MAX),
          &"Rule must read {LETTERS_RULE_MAX} letters, and {REACH_MAX} beside; got `{count}`."
        for i in 0..<count:
          let lists = alternates.listed(part + table.word(at + 2 + 2 * i))
          case side
          of 0: rule.before.lists[i] = lists
          of 1: rule.letters[i] = lists
          else: rule.after.lists[i] = lists
        case side
        of 0: rule.before.count = count
        of 1: rule.count = count
        else: rule.after.count = count
        at += 2 + 2 * count

      # Follow rule to lookup that states new forms.
      doAssert table.word(at) <= 1, &"Rule must state one form; got `{table.word(at)}`."
      if table.word(at) == 1:
        doAssert table.word(at + 2) == 0, "Rule must state form at its first letter."
        let
          list = table.word(8)
          forms = list + table.word(list + 2 + 2 * table.word(at + 4))
        doAssert table.word(forms) in [KIND_SINGLE, KIND_JOIN],
          &"Form must be one glyph; got kind `{table.word(forms)}`."
        rule.forms = forms + table.word(forms + 6)
        rule.is_joining = table.word(forms) == KIND_JOIN
      doAssert rule.count == 1 or rule.is_joining or rule.forms == 0,
        "Rule must join its letters, or change one."
      alternates.rules[alternates.count] = rule
      inc alternates.count


func form(table: Table, forms, glyph: int): int =
  ## Read form that table states for glyph; glyph that it does not name keeps its own.
  let rank = table.rankCovered(forms + table.word(forms + 2), glyph)
  if rank.isNone: glyph
  elif table.word(forms) == 1: (glyph + table.wordSigned(forms + 4)) and 0xffff
  else: table.word(forms + 6 + 2 * rank.unsafeGet)


func joined(table: Table, forms: int, glyphs: openArray[uint16]): int =
  ## Read mark that table states for all these glyphs at once; first glyph where it states none.
  result = int(glyphs[0])
  let rank = table.rankCovered(forms + table.word(forms + 2), result)
  if rank.isNone: return
  let marks = forms + table.word(forms + 6 + 2 * rank.unsafeGet)
  for i in 0..<table.word(marks):
    let mark = marks + table.word(marks + 2 + 2 * i)
    if table.word(mark + 2) != glyphs.len: continue
    var is_met = true
    for j in 1..glyphs.high:
      if table.word(mark + 2 + 2 * j) != int(glyphs[j]): is_met = false
    if is_met: return table.word(mark)


proc shape*(alternates: Alternates, glyphs: var openArray[uint16], is_joining = true) =
  ## Swap each glyph for form that its neighbours ask for; `is_joining` lets marks join.
  ##   Lookups run in turn over whole line, each on what one before it left.
  ##     First rule of lookup that letters meet ends that lookup for them.
  ##     Lookup whose letters stand nowhere in line is passed by, as most are in most lines.
  const LETTERS_MAX = 512  # Line longer than this keeps its letters as they stand.
  if alternates.count == 0 or glyphs.len notin 1..LETTERS_MAX: return
  var
    lists {.noinit.}: array[LETTERS_MAX, Lists]
    lists_line: Lists = 0
    first = 0

  template put(at, glyph: int) =
    ## Put glyph in its place in line, with lists that it stands in.
    ##   Template, since routine that captured these would move them to heap for each line.
    glyphs[at] = uint16(glyph)
    lists[at] = if glyph < GLYPHS_MAX: alternates.lists[glyph] else: 0
    lists_line = lists_line or lists[at]

  for i, glyph in glyphs: put(i, int(glyph))
  while first < alternates.count:
    # Gather rules of one lookup, and letters that any of them begins with.
    var
      last = first
      letters = alternates.rules[first].letters[0]
    while last + 1 < alternates.count and
        alternates.rules[last+1].lookup == alternates.rules[first].lookup:
      inc last
      letters = letters or alternates.rules[last].letters[0]

    # Walk line, and past letters of each rule that is met.
    let is_passed = (lists_line and letters) == 0 or
      (alternates.rules[first].is_asked and not is_joining)
    var i = if is_passed: glyphs.len else: 0
    while i < glyphs.len:
      var step = 1
      if (lists[i] and letters) != 0:
        for rank in first..last:
          template rule: untyped = alternates.rules[rank]
          if (lists[i] and rule.letters[0]) == 0 or i + rule.count > glyphs.len: continue
          var is_met = true
          for j in 1..<rule.count:
            if (lists[i+j] and rule.letters[j]) == 0: is_met = false
          if not is_met: continue
          if not lists.toOpenArray(0, glyphs.high).isMet(rule.before, i, -1): continue
          if not lists.toOpenArray(0, glyphs.high).isMet(rule.after, i + rule.count - 1, 1):
            continue
          if rule.is_joining:
            let
              last_joined = i + rule.count - 1
              mark = alternates.table.joined(rule.forms, glyphs.toOpenArray(i, last_joined))
            if mark != int(glyphs[i]):
              put(i, mark)
              for j in 1..<rule.count: put(i + j, alternates.blank)
          elif rule.forms != 0:
            let form = alternates.table.form(rule.forms, int(glyphs[i]))
            put(i, form)
          step = rule.count
          break
      i += step
    first = last + 1



#[ Entries of Shim ]#

var FACES_READ: array[4, Alternates]
  ## Hold rules of each role's font face, since they last as long as window does.

proc readAlternates(
  face: cint, bytes: ptr UncheckedArray[uint8], length: cint
) {.cdecl, exportc: "readAlternates".} =
  ## Read rules of role from its table `GSUB`, whose bytes must outlast every line drawn.
  FACES_READ[face].read(Table(bytes: bytes, length: int(length)))


proc shapeLine(
  face: cint, glyphs: ptr UncheckedArray[uint16], count: cint, is_joining: bool
) {.cdecl, exportc: "shapeLine".} =
  ## Swap glyphs of line set in role's font face for forms that suit their neighbours.
  FACES_READ[face].shape(toOpenArray(glyphs, 0, count - 1), is_joining)
