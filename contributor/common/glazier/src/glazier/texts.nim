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
