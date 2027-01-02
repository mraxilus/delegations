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
##     Cost: end of line, or tab, counts as blank, so program that keeps lines splits text first.
##     Cost: run of more than 512 letters keeps its plain forms, as `alternates.nim` bounds them.
##     Cost: script whose letters join, as Arabic, comes out in letters that stand alone.
##   Latin, Greek and Cyrillic take rules of their own in font face, and other text default ones.
##   Line is laid out anew where text, style or scale changed, and program keeps it for frames.
##   Page sets its own text, so each routine here fails its build there.

{.experimental: "strictFuncs".}

import std/unicode

when not defined(js):
  import std/[math, options]

  import ./[outlines, scripts, texts]

  {.localPassC: FLAGS_INK.}  # Browser counts sizes in 32 bits, and each step has to round so.

import ./glyphs


type  #  Define style of text, and line that is laid out.
  Style* = object  ## Define how text is set.
    size*: float  ## Set side of em square in pixels of layout, i.e. `font-size`.
    spacing*: float  ## Set room after each letter as share of it, i.e. `letter-spacing` in `em`.
    line*: float
      ## Set height of line as multiple of it, i.e. `line-height` with no unit.
      ##   Zero leaves it to `height`.
    height*: float
      ## Set height of line in pixels of layout, i.e. `line-height` in `px`.
      ##   Zero in both takes height of font faces that line draws with, i.e. `normal`.
    is_typed*: bool
      ## Show text as field of page does, which person types into.
      ##   Each blank counts then, and forms that program asked for are left out.

  Letter* = object  ## Define letter of line.
    face*: int  ## Name font face that draws it, by its rank among those given.
    glyph*: uint16
    at*: int  ## Hold byte of text where it starts; joined ones hold that of first.
    x*: float  ## Hold where it stands, in pixels of layout from start of line.

  Reading = object  ## Define what text before some place says about script of signs after it.
    script: Script
    opened: seq[tuple[closing: Rune, script: Script]]  ## Hold brackets that stand open.

  Line* = object  ## Define line that is laid out, whose room grows to longest one, once.
    letters: seq[Letter]
    width, width_fitting, height, baseline: float
    size, scale: float  ## Hold size that letters are drawn at, and scale of screen.
    size_asked: float
      ## Hold size before it was cut to 1/64 of pixel, from which turn cuts its own.
    signs: seq[tuple[letter: Rune, script: Script]]
      ## Hold what each letter was in text while line is laid out.
    glyphs: seq[uint16]  ## Hold glyphs of one run of it then.
    begun, reading: Reading  ## Hold what stands before line, and before letter that is read.

func letters*(line: Line): lent seq[Letter] = line.letters
  ## Read letters that line draws, from its start.

func width*(line: Line): float = line.width
  ## Read width of its box in pixels of layout, which browser rounds up to 1/64 of pixel of screen.

func height*(line: Line): float = line.height
  ## Read height of its box.

func size*(line: Line): float = line.size
  ## Read size that its letters are drawn at, in pixels of screen, as `sizeDrawn` gives it.

func sizeAsked*(line: Line): float = line.size_asked
  ## Read that size before it was cut to 1/64 of pixel, for letters that turn.

func scale*(line: Line): float = line.scale
  ## Read scale of screen that it was laid out for.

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


  func reach(face: FontFace, style: Style, scale: float): tuple[ascent, descent, gap: float] =
    ## Measure room that letters of font face take over and under line, in pixels of screen.
    ##   Browser rounds each to whole ones, and counts in 32 bits up to there.
    ##     So 900 units of 1,000 at 75 pixels round down to 67, though they are 67.5.
    ##   Where room below rounds down, Chromium on Linux takes one pixel for it from room above.
    ##     It does so for letters that stand at fractions of pixel, as page asks for its own.
    let
      unit = style.sizeCut(scale) / float32(face.units)
      (ascent, descent, gap) = face.reach
      below = float32(descent) * unit

    func rounded(room: float32): float = float(floor(room + 0.5))
      ## Round to whole pixel, and up from its half.

    result = (rounded(float32(ascent) * unit), rounded(below), rounded(float32(gap) * unit))
    if result.descent < below and result.ascent >= 1.0:
      result = (result.ascent - 1.0, result.descent + 1.0, result.gap)


  func unit(face: FontFace, size_drawn: float): float =
    ## Measure one unit of font face in 1/65536 of pixel, to 1/64 of that.
    floor(size_drawn * 64.0 * 65_536.0 / float(face.units) + 0.5) / 64.0

  func half(room: float): float = floor(trunc(0.5 * room * PARTS_BOX) / PARTS_BOX)
    ## Halve room between lines in whole pixels; less than 1/64 of one counts as none first.



  #[ Letters ]#

  const BRACKETS = [
    (Rune('('), Rune(')')), (Rune('['), Rune(']')), (Rune('{'), Rune('}')),
    (Rune(0x2308), Rune(0x2309)), (Rune(0x230a), Rune(0x230b)), (Rune(0x27e8), Rune(0x27e9)),
  ]
    ## List brackets that belong together, each opening one first.

  const  #  List signs that font face has no say in.
    BLANKS = {' ', '\t', '\n', '\r'}  ## List bytes that page takes for one blank, however many.
    DIVIDER = Rune(0x200c)  ## Name sign that keeps letters around it from joining.
    EMS_BY_SPACE = {
      0x2000: 1 / 2, 0x2001: 1.0, 0x2002: 1 / 2, 0x2003: 1.0, 0x2004: 1 / 3, 0x2005: 1 / 4,
      0x2006: 1 / 6, 0x2009: 1 / 5, 0x200a: 1 / 16, 0x205f: 4 / 18, 0x3000: 1.0,
    }  ## List spaces that are so many em squares wide, where font face has no glyph for them.


  func isHidden(letter: Rune): bool =
    ## Tell whether page shows nothing for letter, and gives it no room.
    ##   Those are `Default_Ignorable_Code_Point` of Unicode, less four that HarfBuzz shows.
    case int(letter)
    of 0x7f, 0xad, 0x34f, 0x61c, 0x115f, 0x17b4..0x17b5, 0x180b..0x180f, 0x200b..0x200f,
        0x202a..0x202e, 0x2060..0x206f, 0x3164, 0xfe00..0xfe0f, 0xfeff, 0xfff0..0xfff8,
        0x1d173..0x1d17a, 0xe0000..0xe0fff: true
    else: false


  func isSpace(letter: Rune): bool =
    ## Tell whether font face with blank needs no glyph for letter.
    case int(letter)
    of 0xa0, 0x2000..0x200a, 0x2028, 0x2029, 0x202f, 0x205f, 0x3000: true
    else: false


  func widthSpace(face: FontFace; letter: Rune; size, width_blank: float): float =
    ## Measure space that font face has no glyph for, as HarfBuzz does, in unit of `size`.
    for (code, share) in EMS_BY_SPACE:
      if code == int(letter): return size * share
    let like = case int(letter)
      of 0x2007: face.glyph(Rune('0'))  # Space as wide as digit, and as dot.
      of 0x2008: face.glyph(Rune('.'))
      else: none(uint16)
    if like.isSome: float(face.advance(like.get)) * size / float(face.units)
    elif int(letter) == 0x202f: width_blank / 2
    else: width_blank


  func read(reading: var Reading, sign: Rune, own: Option[Script]): Script =
    ## Find script of next letter of text: its own, or that of letters before it.
    ##   Closing bracket takes script of its opening one, and signs after it go on with that.
    ##     Browser keeps that opening one, so one more closing bracket takes its script again.
    if own.isSome: reading.script = own.unsafeGet
    else:
      for back in countdown(reading.opened.high, 0):
        if reading.opened[back].closing != sign: continue
        reading.script = reading.opened[back].script
        reading.opened.setLen(back + 1)
        break
      for (opening, closing) in BRACKETS:
        if opening == sign: reading.opened.add (closing, reading.script)
    reading.script


  func begin(reading: var Reading, text: openArray[char]) =
    ## Give signs at start of text script of its first letter.
    reading.opened.setLen(0)
    reading.script = Script.Common
    var at = 0
    while at < text.len:
      let
        (letter, size) = text.letterAt(at)
        own = letter.script
      if own.isSome:
        reading.script = own.unsafeGet
        return
      at += size


  func choose(line: var Line, faces: openArray[FontFace], style: Style, text: openArray[char]) =
    ## Choose font face, glyph and script of each letter, in first font face that has it.
    ##   Letter that none has is drawn by first one, as its box for what is missing.
    ##   Blanks count as one, and as none at both ends of line, unless person types them.
    line.letters.setLen(0)
    line.signs.setLen(0)
    line.reading = line.begun
    var
      at = 0
      is_after_blank = true
    while at < text.len:
      var
        (letter, size) = text.letterAt(at)
        found = Letter(at: at)
      if not style.is_typed:
        let is_blank = text[at] in BLANKS
        if is_blank: letter = Rune(' ')
        if is_blank and is_after_blank:
          at += size
          continue
        is_after_blank = is_blank
      at += size
      if letter.isHidden and letter != DIVIDER: continue
      for rank in 0..<faces.len:  # Font face has no name here, since loop would copy each one.
        var glyph = faces[rank].glyph(letter)
        if glyph.isNone and letter.isSpace: glyph = faces[rank].glyph(Rune(' '))
        if glyph.isSome:
          (found.face, found.glyph) = (rank, glyph.unsafeGet)
          break
      line.letters.add found
      line.signs.add (letter, line.reading.read(letter, letter.script))
    if is_after_blank and not style.is_typed and line.letters.len > 0:
      line.letters.setLen(line.letters.high)


  proc layPart(
    line: var Line,
    faces: openArray[FontFace],
    style: Style,
    text: openArray[char],
    scale: float,
    is_hyphened = false,
  ) =
    ## Lay part of text out in one line, after what `begun` holds, and with hyphen where asked.
    ##   Longer than sixty lines: runs, letters in them and their places walk same lists.
    line.choose(faces, style, text)
    let size_cut = float(style.sizeCut(scale))
    (line.size, line.size_asked, line.scale) = (style.sizeDrawn(scale), size_cut, scale)
    let
      size_drawn = style.sizeDrawn(scale)
      spacing = trunc(
        float32(style.spacing) * float32(style.size) * float32(scale) * 65_536
      ) / 65_536  # Browser cuts room after letters to 1/65536 of pixel.
    var
      (ascent, descent, gap) = faces[0].reach(style, scale)
      along = 0.0  # Count in pixels of screen.
      kept, first = 0

    # Share gap between lines out, over and under letters of each font face.
    ascent += half(gap)
    descent += gap - half(gap)
    while first < line.letters.len:
      # Take run of letters that one font face draws by rules of one script.
      let (rank, script) = (line.letters[first].face, line.signs[first].script)
      var last = first
      while last < line.letters.high and line.letters[last+1].face == rank and
          line.signs[last+1].script == script: inc last
      if rank != 0:
        let (over, under, gap) = faces[rank].reach(style, scale)
        ascent = max(ascent, over + half(gap))
        descent = max(descent, under + gap - half(gap))

      # Join letters as `fi`, which browser leaves apart where it adds room between letters.
      let begun = kept
      line.glyphs.setLen(0)
      for i in first..last: line.glyphs.add line.letters[i].glyph
      var i = 0
      while i < line.glyphs.len:
        var (glyph, count) = (line.glyphs[i], 1)
        if spacing == 0:
          (glyph, count) = faces[rank].join(script, line.glyphs.toOpenArray(i, line.glyphs.high))
        if line.signs[first+i].letter != DIVIDER:
          line.letters[kept] = Letter(face: rank, glyph: glyph, at: line.letters[first+i].at)
          line.signs[kept] = line.signs[first+i]
          line.glyphs[kept-begun] = glyph
          inc kept
        i += count
      line.glyphs.setLen(kept - begun)
      faces[rank].shape(line.glyphs, is_joining = not style.is_typed, is_spaced = spacing != 0)

      # Place each letter. Move towards next one is part of how far it moves line on.
      let
        units = float(faces[rank].units)
        unit = faces[rank].unit(size_drawn)
        blank = faces[rank].glyph(Rune(' ')).get(0)
      for i, glyph in line.glyphs:
        line.letters[begun+i].glyph = glyph
        line.letters[begun+i].x = along / scale
        let letter = line.signs[begun+i].letter
        var parts = floor(float(faces[rank].advance(glyph)) * unit + 0.5)
        if glyph == blank and letter.isSpace and faces[rank].glyph(letter).isNone:
          parts = floor(faces[rank].widthSpace(letter, size_cut * 65_536.0, parts) + 0.5)
        if i < line.glyphs.high:
          let moved = float(faces[rank].kern(script, glyph, line.glyphs[i+1]))
          parts += floor(moved * size_cut * 65_536.0 / units + 0.5)
        along += parts / 65_536.0 + float(spacing)
      first = last + 1
    line.letters.setLen(kept)

    # Show hyphen of first font face, which moves with no letter before it.
    if is_hyphened:
      let
        bent = faces[0].glyph(Rune(0x2010))
        glyph = (if bent.isSome: bent else: faces[0].glyph(Rune('-'))).get(0)
      line.letters.add Letter(glyph: glyph, at: text.high, x: along / scale)
      along += floor(float(faces[0].advance(glyph)) * faces[0].unit(size_drawn) + 0.5) / 65_536.0 +
          float(spacing)
    line.width = max(0.0, ceil(along * PARTS_BOX) / PARTS_BOX / scale)
    line.width_fitting = floor(along * PARTS_BOX) / PARTS_BOX / scale

    # Stand letters in middle of height that style sets, or take height that they need.
    #   Browser turns multiple into percents, and cuts product to 1/64 of pixel.
    if style.line == 0.0 and style.height == 0.0:
      (line.height, line.baseline) = (ascent + descent, ascent)
    else:
      (ascent, descent, gap) = faces[0].reach(style, scale)
      line.height =
        if style.height != 0.0:
          round(float(float32(style.height) * float32(scale)) * PARTS_BOX) / PARTS_BOX
        else:
          let
            size = float32(
              round(float(float32(style.size) * float32(scale)) * PARTS_BOX) / PARTS_BOX
            )
            percent = float32(style.line * 100)
          floor(float(size * percent / 100'f32) * PARTS_BOX) / PARTS_BOX
      line.baseline = ascent + half(line.height - ascent - descent)
    line.height /= scale
    line.baseline /= scale


  proc lay*(
    line: var Line,
    faces: openArray[FontFace],
    style: Style,
    text: openArray[char],
    scale = 1.0,
  ) =
    ## Lay text out in one line, for screen of such scale.
    doAssert faces.len > 0, "Text must have one font face at least."
    doAssert style.line == 0.0 or style.height == 0.0,
      "Style must set height of line once; got `line` of `" & $style.line & "` and `height` of `" &
      $style.height & "`."
    line.begun.begin(text)
    line.layPart(faces, style, text, scale)



  #[ Breaks ]#

  type Sign {.pure.} = enum  ## Define signs that line breaks at alike, each group by one of them.
    Plain,  ## Mark each sign that no other group holds, letters past ASCII among them.
    Letter,  ## Mark letter and digit of ASCII.
    Exclamation, Quote, Number, Dollar, Percent, Apostrophe, Opening, Closing, Plus, Hyphen, Slash,
    Less, Question, Bar,
    Dash,  ## Mark short dash, which line breaks after.
    DashLong,  ## Mark long one, which it breaks before too.
    Ellipsis,  ## Mark that one, and each closing bracket and stop past ASCII.
    QuoteBent, Degree, Currency,
    OpeningOther,  ## Mark opening bracket past ASCII.
    OpeningWide,  ## Mark one of Chinese and Japanese, which line breaks before at most signs.
    Joiner,  ## Mark blank and hyphen that no line ends at.
    Gap,
    Ideogram,  ## Mark sign of Chinese, Japanese and Korean, and picture, e.g. emoji.
    Mark,  ## Mark what holds to sign before it, e.g. accent.
    Glue,  ## Mark what holds both signs beside it together.

  const  #  Say between which signs line can break, where no blank stands.
    BROAD = {Sign.DashLong, Sign.OpeningWide, Sign.Ideogram}
      ## List signs that line can break before at most others.
    BRACKETS_OPENING = {Sign.Opening, Sign.Less}  ## List those of ASCII that open something.
    UNITS = {Sign.Dollar, Sign.Percent, Sign.Plus, Sign.Degree, Sign.Currency}
      ## List signs that stand beside number, and hold to it.
    OTHERS = BROAD + BRACKETS_OPENING + UNITS - {Sign.Degree} +
        {Sign.Number, Sign.Plain, Sign.Letter, Sign.OpeningOther}
      ## List signs that start line after dash and its like.
    LUT_NEXT_BY_SIGN: array[Sign, set[Sign]] = [
      Sign.Plain: BROAD,
      Sign.Letter: BROAD,
      Sign.Exclamation: BROAD + BRACKETS_OPENING + {
        Sign.Degree, Sign.Plain, Sign.Currency, Sign.OpeningOther
      },
      Sign.Quote: BRACKETS_OPENING,
      Sign.Number: BROAD + BRACKETS_OPENING,
      Sign.Dollar: BROAD - {Sign.Ideogram} + {Sign.Degree, Sign.Currency, Sign.OpeningOther},
      Sign.Percent: BROAD + BRACKETS_OPENING + {Sign.Degree, Sign.Currency, Sign.OpeningOther},
      Sign.Apostrophe: {},
      Sign.Opening: {},
      Sign.Closing: BROAD + BRACKETS_OPENING + {Sign.Degree, Sign.Currency, Sign.OpeningOther},
      Sign.Plus: BROAD - {Sign.Ideogram} + BRACKETS_OPENING + {
        Sign.Degree, Sign.Currency, Sign.OpeningOther
      },
      Sign.Hyphen: OTHERS - {Sign.Dollar} + {
        Sign.Quote, Sign.Apostrophe, Sign.Hyphen, Sign.Bar, Sign.Degree, Sign.Joiner
      },
      Sign.Slash: BROAD + {Sign.Degree, Sign.Plain, Sign.Currency, Sign.OpeningOther},
      Sign.Less: BROAD,
      Sign.Question: OTHERS + {Sign.Hyphen, Sign.Bar, Sign.Degree},
      Sign.Bar: BROAD + BRACKETS_OPENING + {
        Sign.Degree, Sign.Plain, Sign.Currency, Sign.OpeningOther, Sign.Joiner
      },
      Sign.Dash: OTHERS + {Sign.Degree, Sign.Joiner},
      Sign.DashLong: OTHERS + {Sign.Degree} - {Sign.DashLong},
      Sign.Ellipsis: OTHERS + {Sign.Degree},
      Sign.QuoteBent: {},
      Sign.Degree: BROAD + UNITS + {Sign.Opening, Sign.OpeningOther},
      Sign.Currency: BROAD - {Sign.Ideogram} + UNITS + {Sign.Opening, Sign.OpeningOther},
      Sign.OpeningOther: {},
      Sign.OpeningWide: {},
      Sign.Joiner: {},
      Sign.Gap: {Sign.low..Sign.high} - {Sign.Gap},
      Sign.Ideogram: OTHERS - {Sign.Percent},
      Sign.Mark: {},
      Sign.Glue: {}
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
    of 0x58a, 0x2000..0x2006, 0x2008..0x200a, 0x2010, 0x2012..0x2013: Sign.Dash
    of 0x2014: Sign.DashLong
    of 0xad, 0x2024..0x2029, 0x203c..0x203d, 0x2046..0x2049, 0x2056, 0x2058..0x205b,
        0x205d..0x205f, 0x207e, 0x208e, 0x22ef, 0x2309, 0x230b, 0x232a, 0x2762..0x2763, 0x2769,
        0x276b, 0x276d, 0x276f, 0x2771, 0x2773, 0x2775, 0x27c6, 0x27e7, 0x27e9, 0x27eb, 0x27ed,
        0x27ef, 0x2800, 0x2984, 0x2986, 0x2988, 0x298a, 0x298c, 0x298e, 0x2990, 0x2992, 0x2994,
        0x2996, 0x2998, 0x29d9, 0x29db, 0x29fd, 0x2cf9..0x2cfc, 0x2cfe..0x2cff, 0x2d70,
        0x3000..0x3002, 0x3005, 0x3009, 0x300b, 0x300d, 0x300f, 0x3011, 0x3015, 0x3017, 0x3019,
        0x301b..0x301c, 0x301e..0x301f, 0x303b..0x303c, 0x309b..0x309e, 0x30a0, 0x30fb,
        0x30fd..0x30fe, 0xff01, 0xff09, 0xff0c, 0xff0e, 0xff1a..0xff1b, 0xff1f, 0xff3d, 0xff5d,
        0xff60..0xff61, 0xff63..0xff65, 0xff9e..0xff9f, 0x1f679..0x1f67b: Sign.Ellipsis
    of 0xab, 0xbb, 0x2018..0x2019, 0x201b..0x201d, 0x201f, 0x2039..0x203a, 0x275b..0x2760,
        0x1f676..0x1f678: Sign.QuoteBent
    of 0xa0, 0x2007, 0x2011, 0x202f: Sign.Joiner
    of 0x200d, 0x2060, 0xfeff: Sign.Glue
    of 0x200b: Sign.Gap
    of 0xa2, 0xb0, 0x37e, 0x589, 0x2030..0x2037, 0x2044, 0x2057, 0x20a7, 0x20b6, 0x20bb, 0x20be,
        0x20c0, 0x2103, 0x2109, 0xff05, 0xffe0: Sign.Degree
    of 0xa3..0xa5, 0xb1, 0x58f, 0x20a0..0x20a6, 0x20a8..0x20b5, 0x20b7..0x20ba, 0x20bc..0x20bd,
        0x20bf, 0x2116, 0x2212..0x2213, 0xff04, 0xffe1, 0xffe5..0xffe6: Sign.Currency
    of 0xa1, 0xbf, 0x201a, 0x201e, 0x2045, 0x207d, 0x208d, 0x2308, 0x230a, 0x2768, 0x276a, 0x276c,
        0x276e, 0x2770, 0x2772, 0x2774, 0x27c5, 0x27e6, 0x27e8, 0x27ea, 0x27ec, 0x27ee, 0x2983,
        0x2985, 0x2987, 0x2989, 0x298b, 0x298d, 0x298f, 0x2991, 0x2993, 0x2995, 0x2997, 0x29d8,
        0x29da, 0x29fc: Sign.OpeningOther
    of 0xb4, 0x2c8, 0x2cc, 0x2df, 0x1ffd, 0x2329, 0x3008, 0x300a, 0x300c, 0x300e, 0x3010, 0x3014,
        0x3016, 0x3018, 0x301a, 0x301d, 0xff08, 0xff3b, 0xff5b, 0xff5f, 0xff62: Sign.OpeningWide
    of 0x231a..0x231b, 0x23f0..0x23f3, 0x2600..0x2603, 0x2614..0x2615, 0x2618, 0x261a..0x261f,
        0x2639..0x263b, 0x2668, 0x267f, 0x26bd..0x26c8, 0x26cd, 0x26cf..0x26d1, 0x26d3..0x26d4,
        0x26d8..0x26d9, 0x26dc, 0x26df..0x26e1, 0x26ea, 0x26f1..0x26f5, 0x26f7..0x26fa,
        0x26fd..0x2704, 0x2708..0x270d, 0x2764, 0x2e80..0x2fff, 0x3003..0x3004, 0x3006..0x3007,
        0x3012..0x3013, 0x3020..0x3029, 0x3030..0x3034, 0x3036..0x303a, 0x303d..0x3096, 0x309f,
        0x30a1..0x30fa, 0x30fc, 0x30ff..0x3247, 0x3250..0x9fff, 0xac00..0xd7a3, 0xf900..0xfad9,
        0xff02..0xff03, 0xff06..0xff07, 0xff0a..0xff0b, 0xff0d, 0xff0f..0xff19, 0xff1c..0xff1e,
        0xff20..0xff3a, 0xff3c, 0xff3e..0xff5a, 0xff5c, 0xff5e, 0xff66..0xff9d, 0xffa0..0xffdc,
        0xffe2..0xffe4, 0xfffc, 0x1f000..0x1f0f5, 0x1f1e6..0x1f39b, 0x1f39e..0x1f3b4,
        0x1f3b7..0x1f3bb, 0x1f3bd..0x1f49f, 0x1f4a1, 0x1f4a3, 0x1f4a5..0x1f4ae, 0x1f4b0,
        0x1f4b3..0x1f4ff, 0x1f507..0x1f516, 0x1f525..0x1f531, 0x1f54a..0x1f5d3, 0x1f5dc..0x1f5f3,
        0x1f5fa..0x1f64f, 0x1f680..0x1f6fc, 0x1f774..0x1f77f, 0x1f7d5..0x1f7f0, 0x1f90c..0x1f9ff,
        0x1fa60..0x1faf8, 0x20000..0x3ffff: Sign.Ideogram
    of 0x300..0x36f, 0x483..0x489, 0x1ab0..0x1ace, 0x1dc0..0x1dff, 0x200c, 0x200e..0x200f,
        0x202a..0x202e, 0x2066..0x206f, 0x20d0..0x20f0, 0x2cef..0x2cf1, 0x2d7f, 0x2de0..0x2dfe,
        0x302a..0x302f, 0x3035, 0x3099..0x309a, 0xfe00..0xfe0f, 0xfe20..0xfe2f, 0xfff9..0xfffb,
        0xe0100..0xe01ef: Sign.Mark
    else: Sign.Plain

  func isPicture(letter: Rune): bool = int(letter) in 0x2600..0x27bf or int(letter) >= 0x1f000
    ## Tell whether letter of group `Ideogram` is picture, which tone of skin can stand on.

  func isTone(letter: Rune): bool = int(letter) in 0x1f3fb..0x1f3ff
    ## Tell whether letter is tone of skin of picture before it.

  func isFlag(letter: Rune): bool = int(letter) in 0x1f1e6..0x1f1ff
    ## Tell whether letter is one of two that name flag.


  func isWide(letter: Rune): bool =
    ## Tell whether letter fills square, as those of Chinese, Japanese and Korean do.
    int(letter) >= 0x2e80 and letter.sign != Sign.Glue and not letter.isFlag


  func isBreak*(text: openArray[char], at: int): bool =
    ## Tell whether line of page can end before this byte of text, which starts letter.
    if at <= 0 or at >= text.len or text[at] in BLANKS: return false
    let (after, size_after) = text.letterAt(at)
    var
      start = text.startBefore(at)
      before = text.letterAt(start).letter
    if text[start] in BLANKS: return true

    # Hold marks to sign that they stand on, and ask for that one; mark alone counts as letter.
    let sign_after = after.sign
    if sign_after in {Sign.Mark, Sign.Glue}: return false
    while before.sign == Sign.Mark and start > 0 and text[start-1] notin BLANKS:
      start = text.startBefore(start)
      before = text.letterAt(start).letter
    let sign_before = if before.sign == Sign.Mark: Sign.Plain else: before.sign

    # Part bent quotes from letters outside of them in Chinese and Japanese alone.
    if before in [Rune(0xbb), Rune(0x2019), Rune(0x201d), Rune(0x203a)]:
      return start > 0 and text.letterAt(text.startBefore(start)).letter.isWide and after.isWide
    if after in [Rune(0xab), Rune(0x2018), Rune(0x201c), Rune(0x2039)]:
      let next = at + size_after
      return sign_before == Sign.Gap or
          (before.isWide and next < text.len and text.letterAt(next).letter.isWide)
    if sign_after notin LUT_NEXT_BY_SIGN[sign_before]: return false

    # Hold tone of skin to picture before it, and two letters of flag to each other.
    if after.isTone and before.isPicture: return false
    if after.isFlag and before.isFlag:
      var (first, count) = (start, 1)
      while first > 0 and text.letterAt(text.startBefore(first)).letter.isFlag:
        first = text.startBefore(first)
        inc count
      if count mod 2 == 1: return false

    # Keep dash with word that it opens, and hyphen with digit unless it stands within word.
    #   Hyphen that opens word of ASCII parts from it all same.
    let
      is_opening = start == 0 or text[start-1] in BLANKS or
          text.letterAt(text.startBefore(start)).letter.sign in {Sign.Joiner, Sign.Gap}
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
    if sign_after in UNITS:
      var back = start
      if text[back] in {')', ']', '}'} or (sign_before == Sign.Ellipsis and before != Rune(0x2026)):
        back = if back == 0: -1 else: text.startBefore(back)
      while back >= 0 and text[back] in {'.', ',', ':', ';', '/'}: dec back
      return not (back >= 0 and text[back] in {'0'..'9'})
    if sign_before in UNITS and sign_after in {Sign.Opening, Sign.OpeningOther}:
      let next = at + size_after
      return not (next < text.len and text[next] in {'0'..'9'})
    true


  func stopAfter(text: string; at, most: int; is_cut: bool): int =
    ## Find next place past this one where line can end, or next letter where word is cut.
    ##   Search gives up past `most`, since word can be as long as text.
    result = at + text.letterAt(at).size
    while not is_cut and result <= most and result < text.len and not text.isBreak(result):
      result += text.letterAt(result).size


  func stopBefore(text: string; first, at: int; is_cut: bool): int =
    ## Find last place, this one or before it, where line from `first` can end; `first` if none.
    result = at
    while result > first and result < text.len and not (is_cut or text.isBreak(result)):
      result = text.startBefore(result)


  func trimmed(text: string; first, last: int): int =
    ## Find end of text without blanks there.
    result = last
    while result > first and text[result-1] in BLANKS: dec result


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
    ##     It ends with hyphen where part ends at soft one, i.e. U+00AD.
    ##   Word that no line holds stands past edge; `should_cut` cuts it after last letter that fits,
    ##       as `overflow-wrap: anywhere` does.
    ##   Window that person resizes breaks each text anew in each frame, so cost follows its length.
    ##     Line is laid out some four times, whatever it holds, and never once for each word.
    ##     Word longer than line is read no further than line reaches, where it can be cut.
    doAssert faces.len > 0, "Text must have one font face at least."
    var
      first = 0  # Begin each part here.
      last = 0
      room = 64  # Guess bytes that line holds, from line before it.

    template isHolding(until: int): bool =
      ## Lay out text from first byte to one before this, and tell whether it fits.
      ##   Line stands past edge by less than 1/64 of pixel, as in page.
      ##   Part that ends at soft hyphen shows hyphen there, even where text ends too.
      let final = text.trimmed(first, until)
      line.layPart(
        faces,
        style,
        text.toOpenArray(first, final - 1),
        scale,
        is_hyphened = final - first > 1 and text[final-2] == '\xC2' and text[final-1] == '\xAD',
      )
      line.width_fitting <= width

    template seek(is_cut: bool) =
      ## Set `last` to furthest place where line can end and still fits, and lay it out so far.
      ##   It stays at `first` where not one word fits, and word can be cut.
      # Lay out more than line holds, and take last place that its letters show within it.
      var until = first
      while true:
        until = text.startFrom(min(text.len, first + room))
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
      while last < until:
        let next = text.stopAfter(last, until, is_cut)
        if next > until or not isHolding(next): break
        last = next
      while last > first and not isHolding(last):
        last = text.stopBefore(first, text.startBefore(last), is_cut)
      if last == first and (is_cut or not should_cut):
        last = text.stopAfter(first, text.len, is_cut)
        discard isHolding(last)

    template goOn(next: int) =
      ## Begin next part there, past its blanks, and keep what text before it says.
      last = next
      while last < text.len and text[last] in BLANKS: inc last
      while first < last:
        let (letter, size) = text.letterAt(first)
        discard line.begun.read(letter, letter.script)
        first += size

    # Take one part after other from text, and leave blanks between them.
    line.begun.begin(text)
    goOn(0)
    while first < text.len:
      seek(is_cut = false)
      if last == first: seek(is_cut = true)
      yield first..<text.trimmed(first, last)
      room = max(16, (last - first) * 3 div 2)
      goOn(last)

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
