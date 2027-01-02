## Swap letter for form of it that suits its neighbours, as browser does.
##   Font face states this in table `GSUB`, as lookups that its features name.
##     Commit Mono leans narrow letter towards wide one beside it, and lifts mark beside capital.
##       It joins letters of `->`, `>=` and their like into one mark, as wide as letters it takes.
##     Dear ImGui shapes no text, and draws letter that stands alone.
##   Rules are read once. Each letter then costs one test for each rule that can begin with it,
##       since frame draws every line of figures anew.
##   Authority is OpenType Specification 1.9.1, whose chapter on `GSUB` gives names below.
##   |---------------|---------------------------------------------------------------|
##   | Part of table | What this reads of it                                         |
##   |---------------|---------------------------------------------------------------|
##   | Features      | `calt`, and those that program names, of Latin or default     |
##   | Lookups       | Chains, type 6 of format 3, and extension that points at them |
##   | Chains        | Up to three letters, eight before them and eight after        |
##   | Forms         | One for one, type 1, or one for letters it joins, type 4      |
##   | Room          | Joined mark and blanks after it, type 2                       |
##   |---------------|---------------------------------------------------------------|
##
##   Rule of other kind in feature that is read stops program as font face is read.
##     Rejected: leave such rule out, since text would then part from page with no word of it.
##   Browser takes `liga` unasked too, which `glyphs.nim` reads, since most faces for text join `fi`
##       by it into mark that is narrower than both, and line has to close up.
##   It takes `ccmp` unasked as well, and nothing here reads that.
##     Cost: letter of two marks, which that feature would put together, shows each by itself.
##   Page draws its own letters, so `read` and `shape` fail its build there.

{.experimental: "strictFuncs".}

when not defined(js):
  import std/options

  import ./tables



#[ Types ]#

const  #  Fix how much of font face is kept.
  RULES_MOST = 256  ## Bound rules of one font face; Commit Mono states 149.
  LISTS_MOST = 64  ## Bound lists of letters that rules name, one for each bit; it states 34.
  REACH_MOST = 8  ## Bound letters that rule reads on one side; it reads 6.
  LETTERS_MOST = 3  ## Bound letters that rule changes, or keeps from later ones.
  GLYPHS_MOST = 4096  ## Bound glyphs that rules name; Commit Mono names none past 1,000.
  LINE_MOST = 512  ## Bound glyphs of line that is shaped, so its lists stay on stack.

type  #  Define rules of font face, as they are kept.
  Lists = uint64  ## Define set of lists that letter stands in, or that rule asks for.

  Reach = object  ## Define what rule asks of letters on one side, nearest first.
    lists: array[REACH_MOST, Lists]
    count: int

  Rule = object  ## Define one rule: letters, their neighbours, and where new form is stated.
    lookup: int
    is_usual: bool  ## Tell whether browser takes its feature unasked, and spaced text goes without.
    is_asked: bool  ## Tell whether program named its feature, and field so goes without.
    letters: array[LETTERS_MOST, Lists]
    count: int
    before, after: Reach
    forms: int  ## Set place of table that states form; zero where rule only stops later ones.
    is_joining: bool  ## Tell whether that table swaps all its letters for one mark.

  Alternates* = object  ## Define rules of one font face, with lists that each glyph stands in.
    ##   Room of 86 KB, and table itself, so program keeps one for each font face.
    table: seq[uint8]
    lists: array[GLYPHS_MOST, Lists]
    rules: array[RULES_MOST, Rule]
    count: int
    blank: int  ## Name glyph that draws nothing, which stands where joined letters stood.

when not defined(js):
  const  #  Name forms that font face states rules in.
    FEATURE_ALWAYS = "calt"  ## Name feature that browser sets all text with, unasked.
    KIND_SINGLE = 1  ## Mark lookup that swaps one letter for one.
    KIND_ROOM = 2  ## Mark lookup that puts blanks after mark, for room of what it joined.
    KIND_JOIN = 4  ## Mark lookup that swaps several letters for one mark.
    KIND_CHAIN = 6  ## Mark lookup that looks at neighbours.
    KIND_EXTENSION = 7  ## Mark lookup whose parts stand further on.



  #[ Rules ]#

  type Named = object  ## Define lists that rules name so far, by place that each stands at.
    places: array[LISTS_MOST, int]
    count: int


  func list(alternates: var Alternates, named: var Named, at: int): Lists =
    ## Name list by its bit, and mark each glyph in it once.
    ##   Font face writes same list anew for each rule, so lists are told apart by what they hold.
    for i in 0..<named.count:
      if alternates.table.isSameList(named.places[i], at): return Lists(1) shl i
    doAssert named.count < LISTS_MOST,
      "Rules must name at most `" & $LISTS_MOST & "` lists of letters."
    named.places[named.count] = at
    result = Lists(1) shl named.count
    inc named.count
    for glyph in alternates.table.covered(at):
      doAssert glyph < GLYPHS_MOST,
        "Rule must name glyphs below `" & $GLYPHS_MOST & "`; got `" & $glyph & "`."
      alternates.lists[glyph] = alternates.lists[glyph] or result


  func readRoom(alternates: var Alternates, part: int) =
    ## Read blank that stands after joined mark, and refuse lookup that puts anything else.
    ##   `shape` puts blanks as it joins, since that lookup follows one that joins at once.

    template table: untyped = alternates.table
      ## Name bytes of table.

    var i = 0
    for mark in table.covered(part + table.word(part + 2)):
      let room = part + table.word(part + 6 + 2 * i)
      inc i
      doAssert table.word(room + 2) == mark,
        "Joined mark must stay; got glyph `" & $table.word(room + 2) & "`."
      for j in 1..<table.word(room):
        let blank = table.word(room + 2 + 2 * j)
        doAssert alternates.blank in [-1, blank],
          "Joined marks must end in one blank; got glyph `" & $blank & "`."
        alternates.blank = blank


  proc readRule(alternates: var Alternates, named: var Named, part: int, rule: sink Rule) =
    ## Read one chain, whose place among lookups caller gives.

    template table: untyped = alternates.table
      ## Name bytes of table.

    # Refuse rule of any other form, and more rules than there is room for.
    doAssert table.word(part) == 3,
      "Rule must be chain of format 3; got format `" & $table.word(part) & "`."
    doAssert alternates.count < RULES_MOST,
      "Font face must state at most `" & $RULES_MOST & "` rules."

    # Read three runs of lists: letters before, letters themselves, letters after.
    var at = part + 2
    for side in 0..2:
      let count = table.word(at)
      doAssert count <= (if side == 1: LETTERS_MOST else: REACH_MOST),
        "Rule must change at most `" & $LETTERS_MOST & "` letters, and read `" & $REACH_MOST &
        "` on each side; got `" & $count & "`."
      for i in 0..<count:
        let lists = alternates.list(named, part + table.word(at + 2 + 2 * i))
        case side
        of 0: rule.before.lists[i] = lists
        of 1: rule.letters[i] = lists
        else: rule.after.lists[i] = lists
      case side
      of 0: rule.before.count = count
      of 1: rule.count = count
      else: rule.after.count = count
      at += 2 + 2 * count
    doAssert rule.count > 0, "Rule must name letter."

    # Follow rule to lookup that states new forms.
    doAssert table.word(at) <= 1, "Rule must state one form; got `" & $table.word(at) & "`."
    if table.word(at) == 1:
      doAssert table.word(at + 2) == 0, "Rule must state form at its first letter."
      let
        list = table.word(8)
        forms = list + table.word(list + 2 + 2 * table.word(at + 4))
      doAssert table.word(forms) in [KIND_SINGLE, KIND_JOIN],
        "Form must be one glyph; got lookup of kind `" & $table.word(forms) & "`."
      doAssert table.word(forms + 4) == 1,
        "Forms must stand in one part; got `" & $table.word(forms + 4) & "`."
      rule.forms = forms + table.word(forms + 6)
      rule.is_joining = table.word(forms) == KIND_JOIN
    doAssert rule.count == 1 or rule.is_joining or rule.forms == 0,
      "Rule must join its letters, or change one; got `" & $rule.count & "` letters."
    alternates.rules[alternates.count] = rule
    inc alternates.count


  proc read*(alternates: var Alternates, file: openArray[uint8], features: openArray[string] = []) =
    ## Read rules of font face, whose bytes program can then drop.
    ##   Browser sets all text with feature `calt`, and `features` names those that style asks for.
    ##   Font face that states no such rule leaves each letter as it stands.
    ##   Program stops at file that is no font face, or that states other kind of rule.
    let table = file.findTable("GSUB")
    alternates = Alternates(blank: -1, table: @(file.toOpenArray(table.a, table.b)))
    var
      named: Named
      rank_lookup = 0
      features_all = @[FEATURE_ALWAYS]
    features_all.add features
    for lookup in alternates.table.lookups(features_all):
      inc rank_lookup
      var rule = Rule(lookup: rank_lookup)
      for place in alternates.table.lookups([FEATURE_ALWAYS]):
        if place == lookup: rule.is_usual = true
      for place in alternates.table.lookups(features):
        if place == lookup: rule.is_asked = true
      for (kind, part) in alternates.table.parts(lookup, KIND_EXTENSION):
        doAssert kind in [KIND_ROOM, KIND_CHAIN],
          "Rule must look at neighbours; got lookup of kind `" & $kind & "`."
        if kind == KIND_ROOM: alternates.readRoom(part)
        else: alternates.readRule(named, part, rule)

    # Joined letters keep their places, so something has to stand there.
    if alternates.blank != -1: return
    for rule in alternates.rules.toOpenArray(0, alternates.count - 1):
      doAssert not rule.is_joining, "Font face must state blank to stand after joined mark."



  #[ Lines ]#

  func isMet(lists: openArray[Lists]; reach: Reach; at, step: int): bool =
    ## Tell whether neighbours on one side stand in lists that rule asks for.
    for i in 0..<reach.count:
      let place = at + step * (i + 1)
      if place notin 0..<lists.len or (lists[place] and reach.lists[i]) == 0: return false
    true


  func isMet(lists: openArray[Lists], rule: Rule, at: int): bool =
    ## Tell whether letters from place on, and their neighbours, are those that rule asks for.
    if at + rule.count > lists.len: return false
    for i in 0..<rule.count:
      if (lists[at+i] and rule.letters[i]) == 0: return false
    lists.isMet(rule.before, at, -1) and lists.isMet(rule.after, at + rule.count - 1, 1)


  func form(table: openArray[uint8]; forms, glyph: int): int =
    ## Read form that table states for glyph; glyph that it does not name keeps its own.
    let rank = table.findRank(forms + table.word(forms + 2), glyph)
    if rank.isNone: glyph
    elif table.word(forms) == 1: (glyph + table.wordSigned(forms + 4)) and 0xffff
    else: table.word(forms + 6 + 2 * rank.unsafeGet)


  func joined(table: openArray[uint8], forms: int, glyphs: openArray[uint16]): int =
    ## Read mark that table states for all these glyphs at once; first one where it states none.
    result = int(glyphs[0])
    let rank = table.findRank(forms + table.word(forms + 2), result)
    if rank.isNone: return
    let marks = forms + table.word(forms + 6 + 2 * rank.unsafeGet)
    for i in 0..<table.word(marks):
      let mark = marks + table.word(marks + 2 + 2 * i)
      if table.word(mark + 2) != glyphs.len: continue
      var is_met = true
      for j in 1..glyphs.high:
        if table.word(mark + 2 + 2 * j) != int(glyphs[j]): is_met = false
      if is_met: return table.word(mark)


  func shape*(
    alternates: Alternates, glyphs: var openArray[uint16], is_joining = true, is_spaced = false
  ) =
    ## Swap each glyph of line for form that its neighbours ask for.
    ##   `is_joining` applies features that program named too.
    ##     Browser drops them in field, so what person types keeps its letters apart.
    ##   `is_spaced` leaves out `calt`, unless program named it.
    ##     Browser does so where `letter-spacing` gives letters room, or takes some.
    ##   Joined mark takes place of its first letter, and blank that of each other one.
    ##   Lookups run in turn over whole line, each on what one before it left.
    ##     First rule of lookup that letters meet ends that lookup for them.
    ##     Lookup whose letters stand nowhere in line is passed by, as most are in most lines.
    ##   Line of more than `LINE_MOST` glyphs stays as it stands.
    if alternates.count == 0 or glyphs.len notin 1..LINE_MOST: return
    var
      lists {.noinit.}: array[LINE_MOST, Lists]
      lists_line: Lists = 0
      first = 0

    template put(at, glyph: int) =
      ## Put glyph in its place in line, with lists that it stands in.
      ##   Template, since routine that captured these would move them to heap for each line.
      let one = glyph  # Read once, since it can be found by what stands there.
      glyphs[at] = uint16(one)
      lists[at] = if one < GLYPHS_MOST: alternates.lists[one] else: 0
      lists_line = lists_line or lists[at]

    # Apply lookups in their order, each to whole line.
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
      let
        is_wanted = (alternates.rules[first].is_usual and not is_spaced) or
            (alternates.rules[first].is_asked and is_joining)
        is_passed = not is_wanted or (lists_line and letters) == 0
      var i = if is_passed: glyphs.len else: 0
      while i < glyphs.len:
        var step = 1
        if (lists[i] and letters) != 0:
          for rank in first..last:
            template rule: untyped = alternates.rules[rank]
              ## Name rule.
            if not lists.toOpenArray(0, glyphs.high).isMet(rule, i): continue
            if rule.is_joining:
              let
                last_joined = i + rule.count - 1
                mark = alternates.table.joined(rule.forms, glyphs.toOpenArray(i, last_joined))
              if mark != int(glyphs[i]):
                put(i, mark)
                for j in 1..<rule.count: put(i + j, alternates.blank)
            elif rule.forms != 0:
              put(i, alternates.table.form(rule.forms, int(glyphs[i])))
            step = rule.count
            break
        i += step
      first = last + 1

else:
  const REFUSAL =
    "Page draws its own letters, and swaps their forms; ask it: `font-feature-settings`."
    ## Name what swaps forms on page.

  proc read*(
    alternates: var Alternates, file: openArray[uint8], features: openArray[string] = []
  ) {.error: REFUSAL.}
    ## Refuse on page.

  proc shape*(
    alternates: Alternates, glyphs: var openArray[uint16], is_joining = true, is_spaced = false
  ) {.error: REFUSAL.}
    ## Refuse on page.
