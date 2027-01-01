## Draw texts that hold bytes of no letter, as name of file can, beside what page shows for them.
##   Page shows each such byte as U+FFFD, so both texts have as many letters.

{.experimental: "strictFuncs".}

import std/[random, strutils]


const  #  List parts that texts are drawn of.
  WRONGS = [
    "\x80", "\xff", "\xc3", "\xe2\x88", "\xf0\x9f\x99",  # Byte that follows none, and letters cut.
    "\xc1\xa1", "\xe0\x81\xa1", "\xf0\x80\x81\xa1",  # Letter `a` in more bytes than it needs.
    "\xed\xa0\x80", "\xf4\x90\x80\x80", "\xf5\x80\x80\x80",  # Half of UTF-16, and past last one.
  ]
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
      let wrong = sample(WRONGS)
      add(wrong, "\uFFFD".repeat(wrong.len), 1, 3)
      add("a", "a", 1, 1)  # Letter after it, so no byte completes it.
  if rand(2) == 0: add("\xe2\x88", "\uFFFD\uFFFD", 1, 3)  # Letter can be cut at end of text too.
  result.starts.add (result.bytes.len, result.clean.len)
