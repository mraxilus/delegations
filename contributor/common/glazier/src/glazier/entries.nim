## Say which entry of list key or letter leads to, as list that opens does on page.
##   Internal of glazier: `lists.nim` asks it, for list that is shut and for one that is open.
##   Rules alone: nothing here opens window, reads clock or draws.
##   Authority is Chromium 159 on Linux, whose page suite compares act by act.
##     Each rule was measured there on 2027-01-01.
##   Entry that is grey shows, and nobody can choose it.
##   Cost: letter that no name begins with asks each of them, and reads first letters of each.

{.experimental: "strictFuncs".}

import std/[options, strutils, unicode]


const  #  Fix how far page key goes, and how letters find name.
  ENTRIES_PAGE* = 3  ## Go so many entries by page key while list is shut, as browser does.
  SECONDS_JOINED = 1.0
    ## Take letter for next one of same word where it comes within so long.
    ##   `type_ahead.cc` of Chromium waits so, and measured runs agree.
  LETTERS_MARKED = 0x00C0..0x017F  ## List letters of Latin that can carry mark.
  LETTERS_PLAIN =
      "aaaaaa.ceeeeiiii.nooooo..uuuuy..aaaaaa.ceeeeiiii.nooooo..uuuuy.y" &
      "aaaaaaccccccccdd..eeeeeeeeeegggggggghh..iiiiiiiii...jjkk.llllll." &
      "...nnnnnn...oooooo..rrrrrrsssssssstttt..uuuuuuuuuuuuwwyyyzzzzzz."
    ## Name each of them without its mark, or by point where it carries none.
    ##   Unicode splits them so, which `unicodedata` of Python gave.
  SHARP_S = 0x00DF  ## Count `ß` as two letters `s`, as Unicode folds it.

static:
  doAssert LETTERS_PLAIN.len == LETTERS_MARKED.len, "Each letter must have plain one or point."


type  #  Define what letters seek, and where.
  Names* = openArray[string] | seq[string] | (proc(entry: int): string)
    ## Define what gives names of list: all of them, or program that makes each one as it is asked.

  Word* = object  ## Define letters that person typed to find entry, which count as one word.
    letters: string  ## Hold them as names are compared.
    at: float  ## Hold when last one came.
    repeated: string  ## Hold letter that stands alone so far, whose next press goes on from there.

func isGrey*(greys: openArray[bool], entry: int): bool = entry < greys.len and greys[entry]
  ## Tell whether nobody can choose entry; each past end of list of them can be chosen.


func entryBeside*(count, entry: int; greys: openArray[bool]; is_back: bool; entries = 1): int =
  ## Find entry so many further on, or back; entry itself where none is there to choose.
  ##   Grey one counts on way, and way goes on past it. End of list stops at last one before it.
  result = entry
  var (at, left) = (entry, entries)
  while true:
    at += (if is_back: -1 else: 1)
    if at notin 0..<count: return
    dec left
    if greys.isGrey(at): continue
    result = at
    if left <= 0: return


func entryAtEnd*(count, entry: int; greys: openArray[bool]; is_last: bool): int =
  ## Find first entry that can be chosen, or last one; entry itself where all are grey.
  result = entry
  for i in 0..<count:
    let at = if is_last: count - 1 - i else: i
    if not greys.isGrey(at): return at


func folded(name: string): string =
  ## Write name as letters are compared: small, and with no marks.
  for rune in name.runes:
    let small = rune.toLower
    if int(small) == SHARP_S: result.add "ss"
    elif int(small) in LETTERS_MARKED and
        LETTERS_PLAIN[int(small)-LETTERS_MARKED.a] != '.':
      result.add LETTERS_PLAIN[int(small)-LETTERS_MARKED.a]
    else: result.add small


func isBegunBy(name, sought: string): bool =
  ## Tell whether name begins with letters, which are folded already; blank before it counts not.
  ##   It reads no more of name than fits, since each letter asks each name of list at worst.
  var (at, place) = (0, 0)
  while place < name.len and name[place] in Whitespace: inc place
  while at < sought.len:
    if place >= name.len: return false
    if name[place] < '\x80':
      if name[place].toLowerAscii != sought[at]: return false
      inc at
      inc place
      continue

    # Fold letter that has mark, or that is none of Latin, as it can become several bytes.
    var rune: Rune
    name.fastRuneAt(place, rune)
    for letter in folded($rune):
      if at >= sought.len: break
      if letter != sought[at]: return false
      inc at
  true


func isUnderWay*(word: Word, now: float): bool =
  ## Tell whether letter that comes now goes on with word.
  word.letters.len > 0 and now - word.at <= SECONDS_JOINED

func nameAt*(names: openArray[string], entry: int): string = names[entry]
  ## Read name of entry.

proc nameAt*(names: proc(entry: int): string, entry: int): string = names(entry)
  ## Ask program for name of entry.


proc seek*[N: Names](
  word: var Word; names: N; count, entry: int; greys: openArray[bool]; letter: string; now: float
): Option[int] =
  ## Find entry whose name begins with letters that person typed; none where no name does.
  ##   Letters that come soon after each other count as one word, which begins at entry itself.
  ##   One letter alone goes on from entry, and so does same one again. So `a` walks each name
  ##       that it begins.
  ##   Blank before name counts for nothing. Where no entry is chosen, `entry` is under zero, and
  ##       one letter alone begins at second one, as on page.
  if not word.isUnderWay(now): word.letters = ""
  word.at = now
  let letter = letter.folded
  word.letters.add letter
  let is_alone = word.letters == letter or letter == word.repeated
  word.repeated = if is_alone: letter else: ""
  let sought = if is_alone: letter else: word.letters
  for i in 0..<count:
    let at = (max(entry, 0) + i + int(is_alone)) mod count
    if greys.isGrey(at): continue
    if names.nameAt(at).isBegunBy(sought): return some(at)
