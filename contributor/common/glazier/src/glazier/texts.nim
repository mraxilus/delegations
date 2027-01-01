## Read letters of text that can hold any byte, as name of file or pasted text does.
##   Internal of glazier: no user imports it, so its names can change with any version.
##   Byte that belongs to no letter reads as U+FFFD, one for each, which page shows for it.
##     `std/unicode` reads letter that is cut as if it went on, and so past end of text.
##   Authority is Unicode 18.0.0, chapter 3.9, table 3-7: which bytes make letter in UTF-8.

{.experimental: "strictFuncs".}

import std/unicode


func letterAt*(text: openArray[char], at: int): tuple[letter: Rune, size: int] =
  ## Read letter that starts at byte, and count its bytes.
  const
    wrong = (Rune(0xfffd), 1)
    least_by_size = [0, 0, 0x80, 0x800, 0x10000]  # Letter in more bytes than it needs is wrong.
  let
    first = ord(text[at])
    size = case first
      of 0..0x7f: 1
      of 0xc0..0xdf: 2
      of 0xe0..0xef: 3
      of 0xf0..0xf7: 4
      else: 0
  if size == 1: return (Rune(first), 1)
  if size == 0 or at + size > text.len: return wrong
  var code = first and (0xff shr (size + 1))
  for i in 1..<size:
    let next = ord(text[at+i])
    if (next and 0xc0) != 0x80: return wrong
    code = code shl 6 or (next and 0x3f)
  if code < least_by_size[size] or code in 0xd800..0xdfff or code > 0x10ffff: return wrong
  (Rune(code), size)


func startBefore*(text: openArray[char], at: int): int =
  ## Find where letter starts that ends before this byte, which is not first one.
  for size in countdown(min(4, at), 2):
    if text.letterAt(at - size).size == size: return at - size
  at - 1
