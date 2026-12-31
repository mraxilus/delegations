## Give digest of text, so suite holds long text by one number.
##   Suites of picks, slips and referents hold their questions so, and `test_backends.nim` answers.

{.experimental: "strictFuncs".}


func digest*(text: string): uint64 =
  ## Give FNV-1a of text, so change of one byte shows.
  result = 0xcbf29ce484222325'u64
  for letter in text: result = (result xor uint64(letter)) * 0x100000001b3'u64
