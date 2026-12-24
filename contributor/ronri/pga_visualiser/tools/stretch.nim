## Make words longer than catalogue holds them, for drive that asks whether boxes hold them.
##   Another language runs longer than English, by most where words are few (Article XIII.9).
##     Box that English just fills then cuts it, and nobody here sees that before it ships.
##   Lengths are those `GUIDE.md`, How to show words, gives for such build.
##   Text is repeated rather than padded, so it breaks into lines where text itself does.
##     Label of one word stays one word, as compound of German does.
##   Marks stand round each text, so drive also sees words that no row of catalogue gave.
##   Pure, and names nothing of project: driver fills markup through it on koch's compiler, and
##   bridge gives text out through it under build flag.

{.experimental: "strictFuncs".}

import std/[strutils, unicode]

import ./literals



const  #  Name marks round stretched text; no text of catalogue holds either.
  MARK_OPENING* = "«"
  MARK_CLOSING* = "»"


func lengthStretched(length: int): int =
  ## Say how many characters text of `length` is made: three times few, half as many again of many.
  if length <= 10: 3 * length
  elif length <= 30: 2 * length
  else: length + length div 2


func stretched*(text: string): string =
  ## Make `text` as long as another language may write it, between its two marks.
  ##   Text that holds no word is given back as it stands: notation and figures do not grow.
  if not text.isWords: return text
  let
    runes = text.toRunes
    length = lengthStretched(runes.len)
  result = MARK_OPENING
  for i in 0..<length: result.add $runes[i mod runes.len]
  # Text that ends in blank ends there, since blank before mark would hang on line of its own.
  result = result.strip(leading = false) & MARK_CLOSING
