## Draw texts that hold bytes of no letter, as name of file can, beside what page shows for them.
##   Page shows U+FFFD for letter that is cut, and for each byte that begins none, so both texts
##       have as many letters. `TextDecoder` of Chromium 159 gave those counts on 2027-01-01.

{.experimental: "strictFuncs".}

import std/[random, strutils]


const  #  List parts that texts are drawn of.
  WRONGS = [
    ("\x80", 1), ("\xff", 1),  # Byte that follows none, and byte that begins none.
    ("\xc3", 1), ("\xe2\x88", 2), ("\xf0\x9f", 2), ("\xf0\x9f\x99", 3),  # Letters cut.
    ("\xc1\xa1", 1), ("\xe0\x81\xa1", 1), ("\xf0\x80\x81\xa1", 1),
      # Letter `a` in more bytes than it needs.
    ("\xed\xa0\x80", 1), ("\xf4\x90\x80\x80", 1), ("\xf5\x80\x80\x80", 1),
      # Half of UTF-16, and past last one.
  ]  ## List wrong parts, each with count of bytes that page shows one sign for.
  RIGHTS = ["a", "é", "∧", "𝐦", " ", "-", "(", "б", "1", "."]

type Broken* = object  ## Define text with such bytes, and same one as page shows it.
  bytes*, clean*: string
  starts*: seq[(int, int)]  ## List where each letter starts in both, and where both end.


func toClean*(broken: Broken, place: int): int =
  ## Find same place in text as page shows it; -1 for place where no letter starts.
  for (in_bytes, in_clean) in broken.starts:
    if in_bytes == place: return in_clean
  -1


randomize(0)


proc drawBroken*(): Broken =
  ## Draw lots for text of few letters.

  template add(part, shown: string; size, size_shown: int) =
    ## Add part, whose letters take so many bytes each in both.
    for i in 0 ..< part.len div size:
      result.starts.add (result.bytes.len + i * size, result.clean.len + i * size_shown)
    result.bytes.add part
    result.clean.add shown

  for _ in 0..rand(8):
    if rand(2) > 0:
      let right = sample(RIGHTS)
      add(right, right, right.len, right.len)
    else:
      let (wrong, size) = sample(WRONGS)
      add(wrong, "\uFFFD".repeat(wrong.len div size), size, 3)
      add("a", "a", 1, 1)  # Letter after it, so no byte completes it.
  if rand(2) == 0: add("\xe2\x88", "\uFFFD", 2, 3)  # Letter can be cut at end of text too.
  result.starts.add (result.bytes.len, result.clean.len)
