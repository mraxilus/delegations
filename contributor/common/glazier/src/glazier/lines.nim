## Lay out line of text as page does: glyph and place of each letter, and where text breaks.
##   Window needs it, since no browser sets its text. Page has one that does.
##   Authority is Chromium 159 on Linux. Its pages gave each rule, and its sources names below.
##   |---------------------|-------------------------------------|-----------------------------|
##   | Name here           | Name there                          | Style sheet                 |
##   |---------------------|-------------------------------------|-----------------------------|
##   | `Style`             | `FontDescription`, `ComputedStyle`  | `font-size` and its like    |
##   | `lay`               | `HarfBuzzShaper`, `ShapeResult`     | `white-space: nowrap`       |
##   | `Line.height`       | `FontHeight`, `SimpleFontData`      | `line-height`               |
##   | `isBreak`           | `LazyLineBreakIterator`             | `word-break: normal`        |
##   | `breakLines`        | `LineBreaker`, `ShapingLineBreaker` | `overflow-wrap`             |
##   |---------------------|-------------------------------------|-----------------------------|
##   Page has to ask for letters as font face gives them: `text-rendering: geometricPrecision`.
##     Linux bends letters to pixels of coarse screen else, and rounds how far each moves line on.
##   Text goes from left to right, and each letter of Unicode takes one glyph.
##     Cost: mark over letter stands after it, unless text has one code point for both.
##     Cost: end of line, or tab, is letter that font face lacks, so program splits text first.
##     Cost: run of more than 512 letters keeps its plain forms, as `alternates.nim` bounds them.
##     Cost: script whose letters join, as Arabic, comes out in letters that stand alone.
##   Latin, Greek and Cyrillic take rules of their own in font face, and other text default ones.
##   Line is laid out anew where text, style or scale changed, and program keeps it for frames.
##   Page sets its own text, so each routine here fails its build there.

{.experimental: "strictFuncs".}

import std/unicode

when not defined(js):
  import std/[math, options]

  import ./outlines

  {.localPassC: FLAGS_INK.}  # Browser counts sizes in 32 bits, and each step has to round so.

import ./glyphs


type  #  Define style of text, and line that is laid out.
  Style* = object  ## Define how text is set.
    size*: float  ## Set side of em square in pixels of layout, i.e. `font-size`.
    spacing*: float  ## Set room after each letter as share of it, i.e. `letter-spacing` in `em`.
    line*: float
      ## Set height of line as multiple of it, i.e. `line-height`.
      ##   Zero takes height of font faces that line draws with, i.e. `normal`.
    is_typed*: bool
      ## Show text as field of page does, which person types into.
      ##   Each blank counts then, and forms that program asked for are left out.

  Letter* = object  ## Define letter of line.
    face*: int  ## Name font face that draws it, by its rank among those given.
    glyph*: uint16
    at*: int  ## Hold byte of text where it starts; joined ones hold that of first.
    x*: float  ## Hold where it stands, in pixels of layout from start of line.

  Line* = object  ## Define line that is laid out, whose room grows to longest one, once.
    letters: seq[Letter]
    width, width_fitting, height, baseline: float
    scripts: seq[Script]  ## Hold script of each letter while line is laid out.
    glyphs: seq[uint16]  ## Hold glyphs of one run of it then.
    opened: seq[tuple[closing: Rune, script: Script]]  ## Hold brackets that stand open then.

func letters*(line: Line): lent seq[Letter] = line.letters
  ## Read letters that line draws, from its start.

func width*(line: Line): float = line.width
  ## Read width of its box in pixels of layout, which browser rounds up to 1/64 of pixel of screen.

func height*(line: Line): float = line.height
  ## Read height of its box.

func baseline*(line: Line): float = line.baseline
  ## Read how far letters stand under top of its box.

when not defined(js):
  #[ Sizes ]#

  const PARTS_BOX = 64.0  ## Count parts of pixel of screen that browser keeps lengths in.


  func sizeCut(style: Style, scale: float): float32 =
    ## Cut size of letters to 1/100 of pixel of screen, before browser asks for font face.
    ##   It counts in 32 bits, where 17.3 times 100 falls just short of 1730.
    floor(float32(style.size) * float32(scale) * 100) / 100


  func sizeDrawn*(style: Style, scale = 1.0): float =
    ## Measure size that letters are drawn at, in pixels of screen, which is cut to 1/64 of one too.
    ##   Kerning takes size before that second cut.
    float(floor(style.sizeCut(scale) * 64) / 64)


  func reach(face: FontFace, style: Style, scale: float): tuple[ascent, descent: float] =
    ## Measure room that letters of font face take over and under line, in pixels of screen.
    ##   Browser rounds both to whole ones, and counts in 32 bits up to there.
    ##     So 900 units of 1,000 at 75 pixels round down to 67, though they are 67.5.
    ##   Where room below rounds down, Chromium on Linux takes one pixel for it from room above.
    ##     It does so for letters that stand at fractions of pixel, as page asks for its own.
    let
      unit = style.sizeCut(scale) / float32(face.units)
      (ascent, descent) = face.reach
      below = float32(descent) * unit

    func rounded(room: float32): float = float(floor(room + 0.5))
      ## Round to whole pixel, and up from its half.

    result = (rounded(float32(ascent) * unit), rounded(below))
    if result.descent < below: result = (result.ascent - 1.0, result.descent + 1.0)



  #[ Letters ]#

  const BRACKETS = [
    (Rune('('), Rune(')')), (Rune('['), Rune(']')), (Rune('{'), Rune('}')),
    (Rune(0x2308), Rune(0x2309)), (Rune(0x230a), Rune(0x230b)), (Rune(0x27e8), Rune(0x27e9)),
  ]
    ## List brackets that belong together, each opening one first.


  func script(letter: Rune): Script =
    ## Tell script of letter; sign that each script uses is of common one.
    case int(letter)
    of 0x41..0x5a, 0x61..0x7a, 0xaa, 0xba, 0xc0..0xd6, 0xd8..0xf6, 0xf8..0x2b8, 0x1e00..0x1eff:
      Script.Latin
    of 0x370..0x373, 0x375..0x37d, 0x37f..0x384, 0x386, 0x388..0x3ff, 0x1f00..0x1fff: Script.Greek
    of 0x400..0x52f, 0x1c80..0x1c8f, 0x2de0..0x2dff, 0xa640..0xa69f: Script.Cyrillic
    else: Script.Common


  func choose(line: var Line, faces: openArray[FontFace], style: Style, text: openArray[char]) =
    ## Choose font face, glyph and script of each letter, in first font face that has it.
    ##   Letter that none has is drawn by first one, as its box for what is missing.
    line.letters.setLen(0)
    line.scripts.setLen(0)
    var
      at = 0
      before = Rune(0)
    while at < text.len:
      var
        found = Letter(at: at)
        letter: Rune
      fastRuneAt(text, at, letter)
      if letter == Rune(' ') and before == letter and not style.is_typed: continue
      before = letter
      for rank in 0..<faces.len:  # Font face has no name here, since loop would copy each one.
        let glyph = faces[rank].glyph(letter)
        if glyph.isSome:
          (found.face, found.glyph) = (rank, glyph.unsafeGet)
          break
      line.letters.add found
      line.scripts.add letter.script


  func fillScripts(line: var Line, text: openArray[char]) =
    ## Give common signs script of letters before them, and of first ones at start.
    ##   Closing bracket takes script of its opening one, and signs after it go on with that.
    ##     Browser keeps that opening one, so one more closing bracket takes its script again.
    var script = Script.Common
    for one in line.scripts:
      if one != Script.Common:
        script = one
        break
    line.opened.setLen(0)
    for i, one in line.scripts.mpairs:
      if one != Script.Common:
        script = one
        continue
      let sign = text.runeAt(line.letters[i].at)
      for back in countdown(line.opened.high, 0):
        if line.opened[back].closing != sign: continue
        script = line.opened[back].script
        line.opened.setLen(back + 1)
        break
      for (opening, closing) in BRACKETS:
        if opening == sign: line.opened.add (closing, script)
      one = script


  proc lay*(
    line: var Line,
    faces: openArray[FontFace],
    style: Style,
    text: openArray[char],
    scale = 1.0,
  ) =
    ## Lay text out in one line, for screen of such scale.
    ##   Longer than sixty lines: runs, letters in them and their places walk same lists.
    line.choose(faces, style, text)
    line.fillScripts(text)
    let
      size_cut = float(style.sizeCut(scale))
      size_drawn = style.sizeDrawn(scale)
      spacing = trunc(
        float32(style.spacing) * float32(style.size) * float32(scale) * 65_536
      ) / 65_536  # Browser cuts room after letters to 1/65536 of pixel.
    var
      (ascent, descent) = faces[0].reach(style, scale)
      along = 0.0  # Count in pixels of screen.
      kept, first = 0
    while first < line.letters.len:
      # Take run of letters that one font face draws by rules of one script.
      let (rank, script) = (line.letters[first].face, line.scripts[first])
      var last = first
      while last < line.letters.high and line.letters[last+1].face == rank and
          line.scripts[last+1] == script: inc last
      if rank != 0:
        let other = faces[rank].reach(style, scale)
        (ascent, descent) = (max(ascent, other.ascent), max(descent, other.descent))

      # Join letters as `fi`, which browser leaves apart where it adds room between letters.
      let begun = kept
      line.glyphs.setLen(0)
      for i in first..last: line.glyphs.add line.letters[i].glyph
      var i = 0
      while i < line.glyphs.len:
        var (glyph, count) = (line.glyphs[i], 1)
        if spacing == 0:
          (glyph, count) = faces[rank].join(script, line.glyphs.toOpenArray(i, line.glyphs.high))
        line.letters[kept] = Letter(face: rank, glyph: glyph, at: line.letters[first+i].at)
        line.glyphs[kept-begun] = glyph
        inc kept
        i += count
      line.glyphs.setLen(kept - begun)
      faces[rank].shape(line.glyphs, is_joining = not style.is_typed, is_spaced = spacing != 0)

      # Place each letter. Move towards next one is part of how far it moves line on.
      let
        units = float(faces[rank].units)
        unit = floor(size_drawn * 64.0 * 65_536.0 / units + 0.5) / 64.0  # In 1/65536 of pixel.
      for i, glyph in line.glyphs:
        line.letters[begun+i].glyph = glyph
        line.letters[begun+i].x = along / scale
        var parts = floor(float(faces[rank].advance(glyph)) * unit + 0.5)
        if i < line.glyphs.high:
          let moved = float(faces[rank].kern(script, glyph, line.glyphs[i+1]))
          parts += floor(moved * size_cut * 65_536.0 / units + 0.5)
        along += parts / 65_536.0 + float(spacing)
      first = last + 1
    line.letters.setLen(kept)
    line.width = ceil(along * PARTS_BOX) / PARTS_BOX / scale
    line.width_fitting = floor(along * PARTS_BOX) / PARTS_BOX / scale

    # Stand letters in middle of height that style sets, or take height that they need.
    if style.line == 0.0: (line.height, line.baseline) = (ascent + descent, ascent)
    else:
      (ascent, descent) = faces[0].reach(style, scale)
      let size_boxed = round(float(float32(style.size) * float32(scale)) * PARTS_BOX)
      line.height = floor(float(float32(style.line) * float32(size_boxed))) / PARTS_BOX
      line.baseline = ascent + floor(0.5 * (line.height - ascent - descent) + 0.001)
    line.height /= scale
    line.baseline /= scale



  #[ Breaks ]#

  type Sign {.pure.} = enum  ## Define signs that line breaks at alike, each group by one of them.
    Plain,  ## Mark each sign that no other group holds, letters past ASCII among them.
    Letter,  ## Mark letter and digit of ASCII.
    Exclamation, Quote, Number, Dollar, Percent, Apostrophe, Opening, Closing, Plus, Hyphen, Slash,
    Less, Question, Bar,
    Dash,  ## Mark short dash, which line breaks after.
    DashLong,  ## Mark long one, which it breaks before too.
    Ellipsis, QuoteBent, Degree, Currency, OpeningOther, Joiner, Gap, Ideogram,

  const  #  Say between which signs line can break, where no blank stands.
    OTHERS = {Sign.Number, Sign.Dollar, Sign.Percent, Sign.Opening, Sign.Plus, Sign.Less} +
        {Sign.Plain, Sign.Letter, Sign.DashLong, Sign.Currency, Sign.OpeningOther, Sign.Ideogram}
      ## List signs that start line after dash and its like.
    LUT_NEXT_BY_SIGN: array[Sign, set[Sign]] = [
      Sign.Plain: {Sign.DashLong, Sign.Ideogram},
      Sign.Letter: {Sign.DashLong, Sign.Ideogram},
      Sign.Exclamation: {
        Sign.Opening, Sign.Less, Sign.DashLong, Sign.Degree, Sign.Plain, Sign.Currency,
        Sign.OpeningOther, Sign.Ideogram
      },
      Sign.Quote: {Sign.Opening, Sign.Less},
      Sign.Number: {Sign.Opening, Sign.Less, Sign.DashLong, Sign.Ideogram},
      Sign.Dollar: {Sign.DashLong, Sign.Degree, Sign.Currency, Sign.OpeningOther},
      Sign.Percent: {
        Sign.Opening, Sign.Less, Sign.DashLong, Sign.Degree, Sign.Currency, Sign.OpeningOther,
        Sign.Ideogram
      },
      Sign.Apostrophe: {},
      Sign.Opening: {},
      Sign.Closing: {
        Sign.Opening, Sign.Less, Sign.DashLong, Sign.Degree, Sign.Currency, Sign.OpeningOther,
        Sign.Ideogram
      },
      Sign.Plus: {
        Sign.Opening, Sign.Less, Sign.DashLong, Sign.Degree, Sign.Currency, Sign.OpeningOther
      },
      Sign.Hyphen: OTHERS + {
        Sign.Quote, Sign.Apostrophe, Sign.Hyphen, Sign.Bar, Sign.Degree, Sign.Joiner
      } - {Sign.Dollar},
      Sign.Slash: {
        Sign.DashLong, Sign.Degree, Sign.Plain, Sign.Currency, Sign.OpeningOther, Sign.Ideogram
      },
      Sign.Less: {Sign.DashLong, Sign.Ideogram},
      Sign.Question: OTHERS + {Sign.Hyphen, Sign.Bar, Sign.Degree},
      Sign.Bar: {
        Sign.Opening, Sign.Less, Sign.DashLong, Sign.Degree, Sign.Plain, Sign.Currency,
        Sign.OpeningOther, Sign.Joiner, Sign.Ideogram
      },
      Sign.Dash: OTHERS + {Sign.Degree, Sign.Joiner},
      Sign.DashLong: OTHERS + {Sign.Degree} - {Sign.DashLong},
      Sign.Ellipsis: OTHERS + {Sign.Degree},
      Sign.QuoteBent: {},
      Sign.Degree: {
        Sign.Dollar, Sign.Percent, Sign.Opening, Sign.Plus, Sign.DashLong, Sign.Degree,
        Sign.Currency, Sign.OpeningOther, Sign.Ideogram
      },
      Sign.Currency: {
        Sign.Dollar, Sign.Percent, Sign.Opening, Sign.Plus, Sign.DashLong, Sign.Degree,
        Sign.Currency, Sign.OpeningOther
      },
      Sign.OpeningOther: {},
      Sign.Joiner: {},
      Sign.Gap: {Sign.low..Sign.high} - {Sign.Gap},
      Sign.Ideogram: OTHERS - {Sign.Percent}
    ]


  func sign(letter: Rune): Sign =
    ## Tell which group sign belongs to.
    case int(letter)
    of ord('0')..ord('9'), ord('@')..ord('Z'), ord('^')..ord('z'): Sign.Letter
    of ord('!'), ord('}'): Sign.Exclamation
    of ord('"'): Sign.Quote
    of ord('#'), ord('&'), ord('*'), ord('='), ord('>'), ord('~'): Sign.Number
    of ord('$'): Sign.Dollar
    of ord('%'): Sign.Percent
    of ord('\''): Sign.Apostrophe
    of ord('('), ord('['), ord('{'): Sign.Opening
    of ord(')'), ord(','), ord('.'), ord(':'), ord(';'), ord(']'): Sign.Closing
    of ord('+'), ord('\\'): Sign.Plus
    of ord('-'): Sign.Hyphen
    of ord('/'): Sign.Slash
    of ord('<'): Sign.Less
    of ord('?'): Sign.Question
    of ord('|'): Sign.Bar
    of 0x2000..0x2006, 0x2008..0x200a, 0x2010, 0x2012, 0x2013: Sign.Dash
    of 0x2014: Sign.DashLong
    of 0x2026, 0x27e9, 0x230b, 0x2309, 0x3001, 0x3002, 0xff09: Sign.Ellipsis
    of 0xab, 0xbb, 0x2018, 0x2019, 0x201c, 0x201d, 0x2039, 0x203a: Sign.QuoteBent
    of 0xb0, 0x2030, 0x2032..0x2037: Sign.Degree
    of 0xa3..0xa5, 0xb1, 0x20ac, 0x2116, 0x2212, 0xffe5: Sign.Currency
    of 0xa1, 0xbf, 0x201a, 0x201e, 0x2308, 0x230a, 0x27e8: Sign.OpeningOther
    of 0xa0, 0x2007, 0x2011, 0x202f: Sign.Joiner
    of 0x200b: Sign.Gap
    of 0x2e80..0x2fff, 0x3003..0x3007, 0x3012..0x9fff, 0xac00..0xd7af, 0xf900..0xfaff,
        0x1f300..0x1f64f, 0x1f680..0x1f6ff, 0x1f900..0x1f9ff, 0x20000..0x3ffff: Sign.Ideogram
    else: Sign.Plain


  func isBreak*(text: openArray[char], at: int): bool =
    ## Tell whether line of page can end before this byte of text, which starts letter.
    if at <= 0 or at >= text.len: return false
    let
      (before, _) = text.lastRune(at - 1)
      after = text.runeAt(at)
    if after == Rune(' '): return false
    if before == Rune(' '): return true
    let (sign_before, sign_after) = (before.sign, after.sign)
    if sign_after notin LUT_NEXT_BY_SIGN[sign_before]: return false

    # Keep dash with word that it opens, and hyphen with digit unless it stands within word.
    #   Hyphen that opens word of ASCII parts from it all same.
    let
      start = at - before.size
      is_opening = start == 0 or text.lastRune(start - 1)[0].sign in {Sign.Joiner} or
          text[start-1] == ' '
      is_digit = text[at] in {'0'..'9'}
    if before == Rune('-') and is_digit:
      return start > 0 and text[start-1] in {'0'..'9', 'A'..'Z', 'a'..'z'}
    if is_opening and not is_digit:
      if sign_before == Sign.Hyphen and sign_after == Sign.Plain: return false
      if sign_before == Sign.Dash and int(before) > 0x200a and
          sign_after in {Sign.Plain, Sign.Letter, Sign.Number, Sign.Less}: return false

    # Keep number with its unit, and unit with bracket that opens number.
    #   Signs of Latin-1 alone part there, since browser asks its own table for those.
    if int(before) < 0x100 and int(after) < 0x100: return true
    const units = {Sign.Degree, Sign.Currency, Sign.Dollar, Sign.Percent, Sign.Plus}
    if sign_after in units:
      var back = start
      if text[back] in {')', ']', '}'} or (sign_before == Sign.Ellipsis and before != Rune(0x2026)):
        back = if back == 0: -1 else: back - text.lastRune(back - 1)[1]
      while back >= 0 and text[back] in {'.', ',', ':', ';', '/'}: dec back
      return not (back >= 0 and text[back] in {'0'..'9'})
    if sign_before in units and sign_after in {Sign.Opening, Sign.OpeningOther}:
      let next = at + after.size
      return not (next < text.len and text[next] in {'0'..'9'})
    true


  func stopAfter(text: string, at: int, is_cut: bool): int =
    ## Find next place past this one where line can end, or next letter where word is cut.
    result = at + text.runeLenAt(at)
    while not is_cut and result < text.len and not text.isBreak(result):
      result += text.runeLenAt(result)


  func stopBefore(text: string; first, at: int; is_cut: bool): int =
    ## Find last place, this one or before it, where line from `first` can end; `first` if none.
    result = at
    while result > first and result < text.len and not (is_cut or text.isBreak(result)):
      result -= text.lastRune(result - 1)[1]


  func trimmed(text: string; first, last: int): int =
    ## Find end of text without blanks there.
    result = last
    while result > first and text[result-1] == ' ': dec result


  iterator breakLines*(
    line: var Line,
    faces: openArray[FontFace],
    style: Style,
    text: string,
    width: float,
    scale = 1.0,
    should_cut = false,
  ): Slice[int] =
    ## Walk parts of text that page sets one under other in box of such width.
    ##   `line` holds each part, laid out. Blanks at its end, and at start of text, are in none.
    ##   Word that no line holds stands past edge; `should_cut` cuts it after last letter that fits,
    ##       as `overflow-wrap: anywhere` does.
    ##   Window that person resizes breaks each text anew in each frame, so cost follows its length.
    ##     Line is laid out some four times, whatever it holds, and never once for each word.
    var
      first = 0  # Begin each part here.
      last = 0
      room = 64  # Guess bytes that line holds, from line before it.

    template isHolding(until: int): bool =
      ## Lay out text from first byte to one before this, and tell whether it fits.
      ##   Line stands past edge by less than 1/64 of pixel, as in page.
      line.lay(faces, style, text.toOpenArray(first, text.trimmed(first, until) - 1), scale)
      line.width_fitting <= width

    template seek(is_cut: bool) =
      ## Set `last` to furthest place where line can end and still fits, and lay it out so far.
      # Lay out more than line holds, and take last place that its letters show within it.
      var until = first
      while true:
        until = min(text.len, first + room)
        while until < text.len and (ord(text[until]) and 0xc0) == 0x80: inc until
        if not isHolding(until) or until == text.len: break
        room *= 2
      if line.width_fitting <= width: last = until
      else:
        last = first
        for letter in line.letters:
          if letter.x > width: break
          last = first + letter.at
        last = text.stopBefore(first, last, is_cut)

      # Ask each place beside it, since letters at end of line have no pair after them.
      #   First word or letter stands in line anyway.
      while last < text.len:
        let next = text.stopAfter(last, is_cut)
        if not isHolding(next): break
        last = next
      while last > first and not isHolding(last):
        last = text.stopBefore(first, last - text.lastRune(last - 1)[1], is_cut)
      if last == first:
        last = text.stopAfter(first, is_cut)
        discard isHolding(last)

    # Take one part after other from text, and leave blanks between them.
    while first < text.len and text[first] == ' ': inc first
    while first < text.len:
      seek(is_cut = false)
      if should_cut and line.width_fitting > width: seek(is_cut = true)
      yield first..<text.trimmed(first, last)
      room = max(16, (last - first) * 3 div 2)
      first = last
      while first < text.len and text[first] == ' ': inc first

else:
  const REFUSAL = "Page sets its own text; write it into element, and style it in style sheet."
    ## Name what sets text on page.

  func sizeDrawn*(style: Style, scale = 1.0): float {.error: REFUSAL.}
    ## Refuse on page.

  proc lay*(
    line: var Line,
    faces: openArray[FontFace],
    style: Style,
    text: openArray[char],
    scale = 1.0,
  ) {.error: REFUSAL.}
    ## Refuse on page.

  func isBreak*(text: openArray[char], at: int): bool {.error: REFUSAL.}
    ## Refuse on page.


  template breakLines*(
    line: var Line,
    faces: openArray[FontFace],
    style: Style,
    text: string,
    width: float,
    scale = 1.0,
    should_cut = false,
  ): untyped =
    ## Refuse on page.
    {.error: REFUSAL.}
