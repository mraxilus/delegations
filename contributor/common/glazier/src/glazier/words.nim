## Make shown words longer, for test that asks whether box of page or window holds them.
##   Another language runs longer than one that page was laid out in, most where words are few.
##     Box that short words just fill then cuts them, and nobody sees that before it ships.
##   Lengths are those of `GUIDE.md`, How to show words, i.e. three times few characters, and half
##       as many again of many.
##     They are practice of field, and no measurement sets them.
##   Text is repeated rather than padded, so it breaks into lines where text itself does.
##     Label of one word stays one word, as compound of German does.
##     Cost: `select all` comes as `select allselect all`, whose middle no real language holds.
##   Marks stand round each text, so test also sees words that no table gave.
##     Text whose own words hold mark hides such words, so table should hold neither one.
##   User gives words out through `lengthen` under build flag of its own, and page that ships never
##       does.
##   Pure, so page, window and program that builds them take one routine.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[strutils, unicode]

type Character = tuple[source, shown: string]
  ## Define one character that reader sees: how text spells it, and what it shows.

const  #  Fix marks, lengths, and letters that are notation.
  MARK_OPENING* = "«"  ## Open each longer text; each font face for text draws it.
  MARK_CLOSING* = "»"  ## Close each longer text.
  LENGTHS = [(most: 10, tenths: 30), (most: 30, tenths: 20), (most: int.high, tenths: 15)]
    ## Hold tenths of its length that text of so many characters is made, shortest first.
  ACCENTS = [
    "acute", "breve", "caron", "cedil", "circ", "grave", "lig", "macr", "ogon", "ring", "slash",
    "strok", "tilde", "uml",
  ]
    ## List what name of reference ends in where that spells letter of Latin, as `&uuml;`.
  NOTATION = [0x2B0..0x2FF, 0x1D00..0x1DBF, 0x2070..0x214F, 0x1D400..0x1D7FF]
    ## Hold blocks of Unicode whose letters spell formula, i.e. raised, lowered and mathematical.


func isLetter(rune: Rune): bool =
  ## Tell whether character is letter of word in any script, rather than one of notation.
  if int(rune) < 0x80: return char(rune).isAlphaAscii
  for block_notation in NOTATION:
    if int(rune) in block_notation: return false
  rune.isAlpha


func isWords*(text: string): bool =
  ## Tell whether text holds word, i.e. two letters in row.
  ##   So figure, sign, single key and formula in letters of mathematics are none.
  ##   Cost: unit of two letters is one, as `ms`, and so is `Δx`.
  var is_after = false
  for rune in text.runes:
    let is_letter = rune.isLetter
    if is_letter and is_after: return true
    is_after = is_letter
  false


func endReference*(text: string, at: int): int =
  ## Find `;` that closes reference of markup, as `&amp;`, or `at` where none opens there.
  ##   `markup.nim` reaches it too.
  if text[at] != '&': return at
  let closed = text.find(';', at)
  if closed > at + 1 and
      text[at+1..<closed].allCharsInSet(Letters + Digits + {'#'}): closed
  else: at


func toShown*(reference: string): string =
  ## Read reference of markup as reader sees it, i.e. character that its number gives, letter
  ##     that its accent stands on, or blank for each other name.
  ##   `markup.nim` and `roles.nim` reach it too.
  ##   Cost: named letter that takes no accent of `ACCENTS` counts as blank, as `&alpha;` or
  ##       `&thorn;`, since table of 2,125 names of HTML would hold it alone.
  let name = reference[1..^2]
  if name.startsWith("#"):
    let is_hexadecimal = name.len > 1 and name[1] in {'x', 'X'}
    try:
      let code = if is_hexadecimal: name[2..^1].parseHexInt else: name[1..^1].parseInt
      if code in 1..0xD7FF or code in 0xE000..0x10FFFF: return $Rune(code)
    except ValueError: discard
    return " "
  for accent in ACCENTS:
    if name.len in accent.len + 1 .. accent.len + 2 and name.endsWith(accent): return $name[0]
  " "


func characters(text: string, is_markup: bool): seq[Character] =
  ## Split text into characters that reader sees, each with accents that stand on it.
  ##   Tag of markup shows none.
  var i = 0
  while i < text.len:
    if is_markup and text[i] == '<' and i < text.high and text[i+1] in Letters + {'/', '!'}:
      let closed = text.find('>', i)
      i = if closed < 0: text.len else: closed + 1
      continue
    let last = (if is_markup: text.endReference(i) else: i)
    if last > i: result.add (text[i..last], text[i..last].toShown)
    else:
      let one = text[i..<i+text.graphemeLen(i)]
      result.add (one, one)
    inc i, result[^1].source.len


func lengthen*(text: string, is_markup = false): string =
  ## Make text as long as another language may write it, between its two marks.
  ##   Text that holds no word comes back as it stands, since figure and notation do not grow.
  ##   In markup, tags and marks of reference count nothing, and none repeats.
  ##     First mark then stands before first tag, so words inside that tag open with none.
  let characters = text.characters(is_markup)
  var shown = ""
  for character in characters: shown.add character.shown
  if not shown.isWords: return text
  result = MARK_OPENING & text
  for (most, tenths) in LENGTHS:
    if characters.len > most: continue
    for i in characters.len ..< characters.len * tenths div 10:
      result.add characters[i mod characters.len].source
    break
  # Text that ends in blank ends there, since blank before mark would hang on line of its own.
  result = strutils.strip(result, leading = false) & MARK_CLOSING
