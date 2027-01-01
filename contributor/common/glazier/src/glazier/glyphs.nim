## Read font face: which glyph draws letter, how far it moves line on, and its outline.
##   Window needs it, since no browser reads font face for it. Page has one that does.
##   Authority is OpenType Specification 1.9.1 (Microsoft and Adobe), and for what it leaves open,
##       FreeType 2.13, by which Chromium reads font faces on Linux.
##   |-------------|------------------------------|---------------------|
##   | Name here   | Name there                   | Table of font face  |
##   |-------------|------------------------------|---------------------|
##   | `units`     | `unitsPerEm`                 | `head`              |
##   | `reach`     | `ascender`, `descender`,     | `hhea`, or `OS/2`   |
##   |             | `lineGap`, and `sTypo` names |                     |
##   | `glyph`     | format 4, format 12          | `cmap`              |
##   | `advance`   | `advanceWidth`               | `hmtx`              |
##   | `outline`   | simple and composite glyph   | `glyf`, `loca`      |
##   | same        | charstring, by `programs.nim`| `CFF `              |
##   |-------------|------------------------------|---------------------|
##
##   Font face ships with program, so one that breaks its own form stops program at once.
##   Hints are passed over, since page that asks for plain letters has none either, by
##       `text-rendering: geometricPrecision`.
##   Refused: font face that is variable, packed, or one of several in its file.

{.experimental: "strictFuncs".}

when not defined(js):
  import std/[math, options, unicode]

  import ./[letters, tables]

import ./[alternates, programs, scripts]

export scripts.Script


type  #  Define font face.
  Part = object  ## Define part of table, and lookup that it belongs to.
    lookup, at: int

  FontFace* = object  ## Define font face, whose bytes it keeps.
    ##   Room is that of its file, so program keeps one for each.
    file: seq[uint8]
    digest: uint64
    units: int
    reach: tuple[ascent, descent, gap: int]
    count: int  ## Count glyphs.
    letters: int  ## Set place of table that maps letters to glyphs.
    is_ranged: bool  ## Tell whether that table names ranges of letters past 65535 too.
    advances: Slice[int]
    count_advances: int  ## Count glyphs with advance of their own; rest take last one.
    places: Slice[int]  ## Hold where outline of each glyph stands, if it is quadratic.
    is_long: bool  ## Tell whether each such place takes four bytes.
    shapes: Slice[int]
    programs: Programs
    is_cubic: bool
    moves: Slice[int]  ## Hold table of moves, i.e. `GPOS`.
    marks: Slice[int]  ## Hold table of other forms, i.e. `GSUB`.
    pairs, joins: array[Script, seq[Part]]
      ## List parts of both that move pairs and join letters, in their order.
    alternates: Alternates

when not defined(js):
  const  #  Name what parts of quadratic outline hold.
    (ON, IS_X_SHORT, IS_Y_SHORT, IS_REPEATED, IS_X_SAME, IS_Y_SAME) = (1, 2, 4, 8, 16, 32)
      ## Mark point: on outline, kept in one byte, repeated, and same as before or above zero.
    (ARE_WORDS, ARE_PLACES, IS_SCALED, IS_MORE) = (1, 2, 8, 32)
      ## Mark part of glyph that is made of others.
    (IS_SCALED_BOTH, IS_TURNED, GIVES_ADVANCE, IS_PLACE_SCALED) = (64, 128, 512, 2048)
    DEPTH_MOST = 8  ## Make glyph of glyphs that are made of others so deep at most.
    LUT_TAG_BY_SCRIPT: array[Script, string] = ["DFLT", "latn", "grek", "cyrl"]
      ## Hold name of each script in font face.



#[ Font Face ]#

when not defined(js):
  template part(face: FontFace, at: Slice[int]): untyped = face.file.toOpenArray(at.a, at.b)
    ## Reach bytes of table.


  func findNeeded(file: openArray[uint8], tag: string): Slice[int] =
    ## Find table without which no letter can be drawn.
    result = file.findTable(tag)
    doAssert result.len > 0, "Font face must hold table `" & tag & "`."


  func findLetters(file: openArray[uint8]): tuple[at: int, is_ranged: bool] =
    ## Find table of letters by their number in Unicode; one that reaches past 65535 goes first.
    const
      (platform_unicode, platform_windows) = (0, 3)
      (windows_short, windows_whole) = (1, 10)
    let map = file.findNeeded("cmap")

    template table: untyped = file.toOpenArray(map.a, map.b)
      ## Reach bytes of table.

    for i in 0..<table.word(2):
      let
        record = 4 + 8 * i
        (platform, kind) = (table.word(record), table.word(record + 2))
        at = table.long(record + 4)
      if platform != platform_unicode and
          not (platform == platform_windows and kind in [windows_short, windows_whole]): continue
      case table.word(at)
      of 4:
        if not result.is_ranged: result.at = map.a + at
      of 12: result = (map.a + at, true)
      else: discard
    doAssert result.at > 0, "Font face must map letters by Unicode, in format 4 or 12."


  func findParts(
    table: openArray[uint8]; feature: string; kind, kind_extension: int
  ): array[Script, seq[Part]] =
    ## List parts of such kind that lookups of feature have, for each script.
    for script, parts in result.mpairs:
      for lookup in table.lookups([feature], LUT_TAG_BY_SCRIPT[script]):
        for (kind_part, at) in table.parts(lookup, kind_extension):
          if kind_part == kind: parts.add Part(lookup: lookup, at: at)


  func toDigest(file: openArray[uint8]): uint64 =
    ## Mix all bytes of file, eight at once.
    ##   Each step keeps apart what was, so two files meet by chance alone, once in 2^64.
    result = uint64(file.len)
    for at in countup(0, file.high, 8):
      var eight = 0'u64
      for i in at..min(at + 7, file.high): eight = eight shl 8 or file[i]
      result = (result xor eight) * 0x9e3779b97f4a7c15'u64
      result = result xor (result shr 29)


  func findReach(file: openArray[uint8], line: int): tuple[ascent, descent, gap: int] =
    ## Find how far letters reach, by choice of FreeType between three pairs of numbers.
    ##   Font face can ask for those of `OS/2`. They stand in too where `hhea` holds none.
    const use_other = 128  # Seventh bit of `fsSelection`, i.e. `USE_TYPO_METRICS`.
    let system = file.findTable("OS/2")

    template read(at: int, gap: int): tuple[ascent, descent, gap: int] =
      ## Read two numbers that stand side by side, height upward.
      (file.wordSigned(at), -file.wordSigned(at + 2), gap)

    let
      own = read(line + 4, file.wordSigned(line + 8))
      is_held = system.len >= 78 and file.word(system.a) != 0xffff
      other = if is_held: read(system.a + 68, file.wordSigned(system.a + 72)) else: own
    if is_held and (file.word(system.a + 62) and use_other) != 0: other
    elif own.ascent != 0 or own.descent != 0 or not is_held: own
    elif other.ascent != 0 or other.descent != 0: other
    else: (file.word(system.a + 74), file.word(system.a + 76), 0)


  proc read*(face: var FontFace, file: openArray[uint8], features: openArray[string] = []) =
    ## Read font face from bytes of its file, `.ttf` or `.otf`, and keep them.
    ##   `features` names forms that style asks for, as `font-feature-settings` of page does.
    face = FontFace(file: @file, digest: file.toDigest)
    let
      head = file.findNeeded("head")
      line = file.findNeeded("hhea")
      most = file.findNeeded("maxp")
    doAssert file.findTable("fvar").len == 0,
      "Font face must have one form of each letter, and this one is variable."
    face.units = file.word(head.a + 18)
    doAssert face.units in 16..16_384,
      "Em square must have 16 to 16384 units; got `" & $face.units & "`."
    face.reach = file.findReach(line.a)
    face.count = file.word(most.a + 4)
    (face.letters, face.is_ranged) = file.findLetters

    # Take advances, of which each glyph has one or shares last one.
    face.advances = file.findNeeded("hmtx")
    face.count_advances = file.word(line.a + 34)
    doAssert face.count_advances in 1..face.count and
        face.advances.len >= 2 * (face.count + face.count_advances),
      "Font face must state advance of each glyph."

    # Take how letters move and change beside each other, which font face can leave out.
    (face.moves, face.marks) = (file.findTable("GPOS"), file.findTable("GSUB"))
    face.alternates.read(file, features)
    face.pairs = face.part(face.moves).findParts("kern", kind = 2, kind_extension = 9)
    face.joins = face.part(face.marks).findParts("liga", kind = 4, kind_extension = 7)

    # Take outlines of either kind.
    face.is_cubic = file.findTable("glyf").len == 0
    if face.is_cubic:
      face.shapes = file.findTable("CFF ")
      doAssert face.shapes.len > 0, "Font face must hold outlines, in table `glyf` or `CFF `."
      face.programs = face.part(face.shapes).initPrograms(face.units)
    else:
      (face.shapes, face.places) = (file.findNeeded("glyf"), file.findNeeded("loca"))
      face.is_long = file.word(head.a + 50) == 1
      doAssert face.places.len >= (face.count + 1) * (if face.is_long: 4 else: 2),
        "Font face must state place of each outline."

func digest*(face: FontFace): uint64 = face.digest
  ## Read digest of its file, by which letters that were inked are told from those of others.

func units*(face: FontFace): int = face.units
  ## Count units of em square, in which each number of font face counts.

func reach*(face: FontFace): tuple[ascent, descent, gap: int] = face.reach
  ## Read how far letters reach over and under line they stand on, and gap to next line, in units.


when not defined(js):
  func glyph*(face: FontFace, letter: Rune): Option[uint16] =
    ## Find glyph that draws letter; none where font face lacks it.

    template table: untyped = face.file
      ## Name bytes that table of letters stands in.

    # Take letter by its number, which both forms of table rise by.
    let
      at = face.letters
      code = int(letter)
    var
      low = 0
      found = 0

    # Find first range that ends at letter or after it, in table of ranges.
    if face.is_ranged:
      var high = table.long(at + 12)
      while low < high:
        let middle = (low + high) div 2
        if table.long(at + 16 + 12 * middle + 4) < code: low = middle + 1 else: high = middle
      if low < table.long(at + 12):
        let
          record = at + 16 + 12 * low
          first = table.long(record)
        if code >= first: found = table.long(record + 8) + code - first

    # Do so in table of segments, which shifts glyphs or lists them.
    elif code <= 0xffff:
      let count = table.word(at + 6) div 2
      var high = count
      while low < high:
        let middle = (low + high) div 2
        if table.word(at + 14 + 2 * middle) < code: low = middle + 1 else: high = middle
      if low < count:
        let
          first = table.word(at + 16 + 2 * (count + low))
          shift = table.word(at + 16 + 2 * (2 * count + low))
          record = at + 16 + 2 * (3 * count + low)
          listed = table.word(record)
        if code >= first:
          found = if listed == 0: code else: table.word(record + listed + 2 * (code - first))
          if listed == 0 or found != 0: found = (found + shift) and 0xffff
    if found in 1..<face.count: some(uint16(found)) else: none(uint16)


  func advance*(face: FontFace, glyph: uint16): int =
    ## Read how far glyph moves line on, in units.
    doAssert int(glyph) < face.count,
      "Font face must have glyph; got `" & $glyph & "` of `" & $face.count & "`."
    face.file.word(face.advances.a + 4 * min(int(glyph), face.count_advances - 1))


  func indent(face: FontFace, glyph: int): int =
    ## Read where outline of glyph has to begin, in units from place where it stands.
    let own = face.count_advances
    if glyph < own: face.file.wordSigned(face.advances.a + 4 * glyph + 2)
    else: face.file.wordSigned(face.advances.a + 4 * own + 2 * (glyph - own))



  #[ Neighbours ]#

  func kern*(face: FontFace; script: Script; before, glyph: uint16): int =
    ## Read how far glyph moves after one before it, in units; towards it below zero.
    ##   Lookups of feature `kern` add up, and in each of them first part that names pair counts.
    var lookup_done = -1
    for part in face.pairs[script]:
      if part.lookup == lookup_done: continue
      let moved = face.part(face.moves).findMove(part.at, int(before), int(glyph))
      if moved.isSome:
        result += moved.get
        lookup_done = part.lookup


  func join*(face: FontFace, script: Script, glyphs: openArray[uint16]): (uint16, int) =
    ## Find one glyph that font face has for first ones of these, as for `fi`, and count them.
    ##   Count is one where it has none. Feature is `liga`, which browser takes unasked.

    template table: untyped = face.part(face.marks)
      ## Reach bytes of table.

    result = (glyphs[0], 1)
    for part in face.joins[script]:
      let rank = table.findRank(part.at + table.word(part.at + 2), int(glyphs[0]))
      if rank.isNone: continue
      let marks = part.at + table.word(part.at + 6 + 2 * rank.unsafeGet)
      for i in 0..<table.word(marks):
        let
          mark = marks + table.word(marks + 2 + 2 * i)
          count = table.word(mark + 2)
        if count > glyphs.len: continue
        var is_met = true
        for j in 1..<count:
          if table.word(mark + 2 + 2 * j) != int(glyphs[j]): is_met = false
        if is_met: return (uint16(table.word(mark)), count)


  func shape*(face: FontFace; glyphs: var openArray[uint16]; is_joining, is_spaced: bool) =
    ## Swap glyphs of run for forms that suit their neighbours, by `alternates.nim`.
    face.alternates.shape(glyphs, is_joining, is_spaced)



  #[ Outlines ]#

  type Point = object  ## Define point of quadratic outline, in units of font face.
    x, y: int
    is_on: bool  ## Tell whether outline goes through it, and not only bends towards it.


  func place(face: FontFace, glyph: int): Slice[int] =
    ## Find bytes of quadratic outline; none for blank.

    template placed(rank: int): int =
      ## Read one place.
      ##   Template, since routine that captures font face copies all of it for each call.
      if face.is_long: face.file.long(face.places.a + 4 * rank)
      else: 2 * face.file.word(face.places.a + 2 * rank)

    doAssert glyph < face.count, "Letter must be made of glyphs that font face has."
    let (first, last) = (glyph.placed, (glyph + 1).placed)
    doAssert first <= last and last <= face.shapes.len, "Outline must end in its table."
    face.shapes.a + first ..< face.shapes.a + last


  func addContour(steps: var seq[StepOutline], points: openArray[Point]) =
    ## Add steps of one closed part, as FreeType walks it.
    ##   It starts at its first point that outline goes through, where that is first or last, and
    ##       else midway between both.

    func at(kind: KindStep; x, y: int; bend: Point): StepOutline =
      ## Give step to place, bent towards point where it bends.
      StepOutline(
        kind: kind, x: int16(x), y: int16(y), x_first: int16(bend.x), y_first: int16(bend.y)
      )

    # Begin where outline goes through.
    if points.len == 0: return
    let
      (first, last) = (points[0], points[^1])
      is_first_on = first.is_on
      start =
        if is_first_on: first
        elif last.is_on: last
        else: Point(x: ashr(first.x + last.x, 1), y: ashr(first.y + last.y, 1), is_on: false)
    steps.add at(KindStep.Move, start.x, start.y, Point())

    # Hold point that bends, until next one says where its curve ends.
    var bend = none(Point)
    for i in (if is_first_on: 1 else: 0)..(if last.is_on and not is_first_on: points.len - 2
        else: points.len - 1):
      let point = points[i]
      if point.is_on:
        if bend.isNone: steps.add at(KindStep.Line, point.x, point.y, Point())
        else: steps.add at(KindStep.QuadraticStated, point.x, point.y, bend.get)
        bend = none(Point)
      else:
        if bend.isSome:
          let (x, y) = (ashr(bend.get.x + point.x, 1), ashr(bend.get.y + point.y, 1))
          steps.add at(KindStep.Quadratic, x, y, bend.get)
        bend = some(point)

    # Close part; start that font face leaves out is midway too.
    if bend.isSome:
      let kind = if start.is_on: KindStep.QuadraticStated else: KindStep.Quadratic
      steps.add at(kind, start.x, start.y, bend.get)
    else: steps.add at(KindStep.Line, start.x, start.y, Point())


  func addSimple(steps: var seq[StepOutline], bytes: openArray[uint8], count_parts: int) =
    ## Add outline that states its points, i.e. `glyf` with so many closed parts.
    ##   Flags of all points stand first, then how far each goes across, then up.
    let
      count = if count_parts == 0: 0 else: bytes.word(10 + 2 * (count_parts - 1)) + 1
      at_rules = 10 + 2 * count_parts
    var
      at = at_rules + 2 + bytes.word(at_rules)
      flags = newSeqOfCap[int](count)
      points = newSeq[Point](count)
    while flags.len < count:
      let flag = int(bytes[at])
      inc at
      flags.add flag
      if (flag and IS_REPEATED) != 0:
        for _ in 1..int(bytes[at]): flags.add flag
        inc at
    doAssert flags.len == count, "Outline must state one flag for each of its points."

    template readAlong(side: untyped; is_short, is_same: int) =
      ## Read places along one side, each counted from one before it.
      var place = 0
      for i, flag in flags:
        if (flag and is_short) != 0:
          place += (if (flag and is_same) != 0: int(bytes[at]) else: -int(bytes[at]))
          inc at
        elif (flag and is_same) == 0:
          place += bytes.wordSigned(at)
          at += 2
        points[i].side = place

    readAlong(x, IS_X_SHORT, IS_X_SAME)
    readAlong(y, IS_Y_SHORT, IS_Y_SAME)
    for i, flag in flags: points[i].is_on = (flag and ON) != 0
    var first = 0
    for i in 0..<count_parts:
      let last = bytes.word(10 + 2 * i)
      doAssert last in first - 1 ..< count, "Parts of outline must follow each other."
      steps.addContour points.toOpenArray(first, last)
      first = last + 1


  func move(steps: var seq[StepOutline]; first, x, y: int) =
    ## Move what stands from `first` on, and keep that place apart from others.
    ##   Browser rounds each of them to pixels by itself, so their sum would stand elsewhere.
    let part = StepOutline(kind: KindStep.Part, x: int16(x), y: int16(y))
    var i = first
    while i < steps.len:
      let is_begun = i == first or
          (steps[i].kind == KindStep.Part and steps[i-1].kind != KindStep.Part)
      if is_begun:
        steps.insert(part, i)
        inc i
      inc i


  func addGlyph(
    steps: var seq[StepOutline], face: FontFace, glyph: int, depth: int, lead: var int
  ) =
    ## Add outline of glyph, which can be made of other ones.
    ##   `lead` takes how far outline stands from where its advance would have it begin.
    let at = face.place(glyph)
    if at.len == 0: return

    template bytes: untyped = face.file.toOpenArray(at.a, at.b)
      ## Reach bytes of outline.

    # Draw glyph that states its own points.
    lead = bytes.wordSigned(2) - face.indent(glyph)
    let count_parts = bytes.wordSigned(0)
    if count_parts >= 0:
      steps.addSimple(bytes, count_parts)
      return

    # Draw each part, then move it to where it stands.
    doAssert depth < DEPTH_MOST, "Glyph must be made of others less deep."
    var
      next = 10
      is_more = true
    while is_more:
      let (flags, other) = (bytes.word(next), bytes.word(next + 2))
      doAssert (flags and ARE_PLACES) != 0, "Part of glyph must state its place, and no point."
      next += 4
      var x, y: int
      if (flags and ARE_WORDS) != 0:
        (x, y) = (bytes.wordSigned(next), bytes.wordSigned(next + 2))
        next += 4
      else:
        (x, y) = (int(cast[int8](bytes[next])), int(cast[int8](bytes[next+1])))
        next += 2

      # Read how part is turned or scaled, as shares of 1/16384.
      var turn = [1.0, 0.0, 0.0, 1.0]  # Across and up, of step across and then of step up.
      template share(i: int): float = bytes.wordSigned(next + 2 * i) / 16_384
        ## Read one share.
      if (flags and IS_SCALED) != 0:
        turn = [share(0), 0.0, 0.0, share(0)]
        next += 2
      elif (flags and IS_SCALED_BOTH) != 0:
        turn = [share(0), 0.0, 0.0, share(1)]
        next += 4
      elif (flags and IS_TURNED) != 0:
        turn = [share(0), share(1), share(2), share(3)]
        next += 8
      if (flags and IS_PLACE_SCALED) != 0:
        x = int(round(float(x) * hypot(turn[0], turn[1])))
        y = int(round(float(y) * hypot(turn[2], turn[3])))

      # Draw it, turn it, and then move it, in this order.
      let first = steps.len
      var lead_part: int
      steps.addGlyph(face, other, depth + 1, lead_part)
      if (flags and GIVES_ADVANCE) != 0: lead = lead_part
      if turn != [1.0, 0.0, 0.0, 1.0]:
        for i in first..steps.high:

          template turned(side_x, side_y: untyped) =
            ## Turn one point, or place of part within part.
            let (across, up) = (float(steps[i].side_x), float(steps[i].side_y))
            steps[i].side_x = int16(round(across * turn[0] + up * turn[2]))
            steps[i].side_y = int16(round(across * turn[1] + up * turn[3]))

          # Turn both places that step of quadratic outline holds.
          turned(x, y)
          turned(x_first, y_first)
      steps.move(first, x, y)
      is_more = (flags and IS_MORE) != 0


  proc outline*(face: FontFace, glyph: uint16, steps: var seq[StepOutline]) =
    ## Read outline of glyph, as `inkLetter` takes it; no steps for blank.
    steps.setLen(0)
    if face.is_cubic:
      steps.draw(face.part(face.shapes), face.programs, int(glyph))
      return
    var lead: int
    steps.addGlyph(face, int(glyph), 0, lead)
    # Move it where font face has letter begin elsewhere than its outline does.
    if lead != 0: steps.move(0, -lead, 0)

else:
  const REFUSAL = "Page sets its own text; name font face in style sheet, by `@font-face`."
    ## Name what reads font faces on page.

  proc read*(face: var FontFace, file: openArray[uint8], features: openArray[string] = []) {.
    error: REFUSAL
  .}
    ## Refuse on page.
