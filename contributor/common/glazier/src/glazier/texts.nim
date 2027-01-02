## Read letters of text that can hold any byte, as name of file or pasted text does.
##   Internal of glazier: no user imports it, so its names can change with any version.
##   Letter that is cut reads as one U+FFFD, and so does each byte that begins none, as on page.
##     `std/unicode` reads cut letter as if it went on, and so past end of text.
##   Authority is Unicode 18.0.0, chapter 3.9: table 3-7 says which bytes make letter in UTF-8,
##       and "maximal subpart" how much of one that is cut reads as one sign.

{.experimental: "strictFuncs".}

import std/unicode


func letterAt*(text: openArray[char], at: int): tuple[letter: Rune, size: int] =
  ## Read letter that starts at byte, and count its bytes.
  const wrong = Rune(0xfffd)
  let first = ord(text[at])
  if first < 0x80: return (Rune(first), 1)

  # Take bytes that first one asks for, of which second alone has bounds of its own at times.
  #   Those keep out letter in more bytes than it needs, half of UTF-16, and number past last one.
  let
    size = case first
      of 0xc2..0xdf: 2
      of 0xe0..0xef: 3
      of 0xf0..0xf4: 4
      else: return (wrong, 1)
    second = case first
      of 0xe0: 0xa0..0xbf
      of 0xed: 0x80..0x9f
      of 0xf0: 0x90..0xbf
      of 0xf4: 0x80..0x8f
      else: 0x80..0xbf
  var code = first and (0xff shr (size + 1))
  for i in 1..<size:
    if at + i >= text.len or ord(text[at+i]) notin (if i == 1: second else: 0x80..0xbf):
      return (wrong, i)
    code = code shl 6 or (ord(text[at+i]) and 0x3f)
  (Rune(code), size)


func startBefore*(text: openArray[char], at: int): int =
  ## Find where letter starts that ends before this byte, which is not first one.
  ##   Byte that begins letter never stands within other one, so one start alone fits.
  for size in countdown(min(4, at), 2):
    if text.letterAt(at - size).size == size: return at - size
  at - 1


func startFrom*(text: openArray[char], at: int): int =
  ## Find where first letter starts at this byte or after it; end of text where none does.
  for back in 1..min(3, at):
    let size = text.letterAt(at - back).size
    if size > back: return at - back + size
  at


type Kind {.pure.} = enum  ## Define what letter is to rules of what person sees as one letter.
  Any,
  Base,  # Digit or sign that frame of key goes around.
  Picture,
  Mark,  # Accent, or sign that keeps letters apart.
  Form,  # Sign that says whether letter before it is picture.
  Tone,  # Colour of skin, which is picture of its own where none stands before it.
  Frame,  # Frame of key around letter before it.
  Joiner,  # Sign that joins two pictures into one.
  Region,  # Half of flag.
  Tag,  # Letter that tells which land black flag stands for.
  First, Middle, Last,  # Parts of one letter of Korean.
  Open, Closed,  # Whole such letter, which last part still joins, and which middle one may too.


func kind(letter: Rune): Kind =
  ## Sort letter as both rules below do.
  let code = int(letter)
  case code
  of ord('#'), ord('*'), ord('0')..ord('9'): Kind.Base
  of 0x200c: Kind.Mark
  of 0x200d: Kind.Joiner
  of 0x20e3: Kind.Frame
  of 0xfe00..0xfe0f: Kind.Form
  of 0x1f3fb..0x1f3ff: Kind.Tone
  of 0x1f1e6..0x1f1ff: Kind.Region
  of 0xe0020..0xe007f: Kind.Tag
  of 0x1100..0x115f: Kind.First
  of 0x1160..0x11a7: Kind.Middle
  of 0x11a8..0x11ff: Kind.Last
  of 0xac00..0xd7a3: (if (code - 0xac00) mod 28 == 0: Kind.Open else: Kind.Closed)
  # Wider than list of Unicode: signs stand among pictures, and no person joins those.
  of 0xa9, 0xae, 0x203c, 0x2049, 0x2122, 0x2139, 0x2194..0x27bf, 0x2900..0x2bff, 0x3030, 0x303d,
      0x3297, 0x3299, 0x1f000..0x1f1e5, 0x1f200..0x1f3fa, 0x1f400..0x1fbff:
    Kind.Picture
  else: (if letter.isCombining: Kind.Mark else: Kind.Any)


iterator clusters*(text: openArray[char]): (int, int) =
  ## Walk letters as person sees them, each with every sign that belongs to it, up to first zero.
  ##   Caret of browser goes by them, and key that erases forward does too.
  ##   Rule is that of extended grapheme clusters in Unicode 18.0.0, annex 29, but for two parts.
  ##     Mark of Hebrew, Arabic, Thai or of script of India stands alone.
  ##       Cost: caret stops before it too, since `std/unicode` names none of them.
  ##     Joiner takes picture, half of flag or digit after it, as Chromium 159 has it.
  var
    (first, place) = (0, 0)
    regions = 0
    before = Kind.Any
  while place < text.len and text[place] != '\0':
    let
      (letter, size) = text.letterAt(place)
      kind = letter.kind
      is_joined = place > 0 and (
        kind in {Kind.Mark, Kind.Form, Kind.Tone, Kind.Frame, Kind.Joiner, Kind.Tag} or
        (before == Kind.Joiner and kind in {Kind.Base, Kind.Picture, Kind.Region}) or
        (kind == Kind.Region and regions mod 2 == 1) or
        (before == Kind.First and kind in {Kind.First, Kind.Middle, Kind.Open, Kind.Closed}) or
        (before in {Kind.Middle, Kind.Open} and kind in {Kind.Middle, Kind.Last}) or
        (before in {Kind.Last, Kind.Closed} and kind == Kind.Last)
      )
    if not is_joined and place > 0:
      yield (first, place)
      first = place
    regions = if kind == Kind.Region: regions + 1 else: 0
    before = kind
    place += size
  if place > 0: yield (first, place)


func clusterAround*(text: openArray[char], at: int): (int, int) =
  ## Find letter as person sees it that holds this byte; last one where text ends before it.
  ##   Cost: it walks from start of text, so whoever wants each letter walks `clusters`.
  for letter in text.clusters:
    result = letter
    if at < letter[1]: break


func kindBefore(text: openArray[char], place: int): (Kind, int) =
  ## Sort letter that ends before this place, and find where it starts.
  if place == 0: return (Kind.Any, 0)
  let first = text.startBefore(place)
  (text.letterAt(first).letter.kind, first)


func reachBefore*(text: openArray[char], at: int): int =
  ## Find from where key erases that takes letter before this place.
  ##   It takes accent alone, and letter under it with next press. Picture goes whole.
  ##   Rule is that of `BackspaceStateMachine` in Chromium 159, read and run on 2027-01-01.
  ##     Cost: tone goes with picture that takes none, as heart, since no table here says which.
  if at == 0: return 0

  # Take sign that changes letter before it, with that letter.
  var (kind, place) = text.kindBefore(at)
  result = place
  case kind
  of Kind.Region:
    # Flag is two halves, counted from where row of them starts.
    var regions = 1
    while true:
      (kind, place) = text.kindBefore(place)
      if kind != Kind.Region: break
      inc regions
    return if regions mod 2 == 0: text.startBefore(result) else: result
  of Kind.Tag:
    while kind == Kind.Tag: (kind, place) = text.kindBefore(place)
    return if kind == Kind.Picture: place else: result
  of Kind.Frame, Kind.Tone:
    var (kind_under, under) = text.kindBefore(place)
    if kind_under == Kind.Form: (kind_under, under) = text.kindBefore(under)
    if kind == Kind.Frame: return if kind_under == Kind.Base: under else: result
    if kind_under != Kind.Picture: return
    place = under
  of Kind.Form:
    let (kind_under, under) = text.kindBefore(place)
    if kind_under notin {Kind.Mark, Kind.Form}: result = under
    if kind_under notin {Kind.Base, Kind.Picture}: return
    place = under
  of Kind.Base, Kind.Picture: discard
  else: return

  # Take each picture that is joined to that one.
  while true:
    result = place
    (kind, place) = text.kindBefore(place)
    if kind != Kind.Joiner: return
    (kind, place) = text.kindBefore(place)
    if kind in {Kind.Form, Kind.Tone}: (kind, place) = text.kindBefore(place)
    if kind notin {Kind.Base, Kind.Picture}: return
