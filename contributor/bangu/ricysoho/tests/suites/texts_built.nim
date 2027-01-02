## zbasu lo cunselci'a poi vasru lo valsi poi galfi lo pu valsi
##   .i lo cipra pe lo mivyselci'a ge'u .e lo cipra pe lo nu jmina cu tcidu le selci'a
##   .i ki'u bo le selci'aste cu vasru so'u le valsi
##   .i le valsi cu vimcu gi'a sitna gi'a krasi ja fanmo lo selci'a poi selvau lo selci'a ku'o gi'a
##       fanmo le selci'a
##   .i lo sapyvla cu sruri le valsi
##   .i se ki'u bo le liste cu selci'a pa roi to `II.9` toi
##
## ni'o le zbasu cu cpacu le cupra be lo cunyna'u be'o pe le cipra noi dunda lo tsiju le cupra
##   .i se ki'u bo lo selci'a pe ro cipra cu selpra le cupra pe le cipra
##
## ni'o ji'a zbasu lo selci'a poi lo gensu'a be ke'a cu vasru lo mintu gensu'a so'i roi
##   .i so'o cipra cu pilno ri

{.experimental: "strictFuncs".}

import std/strutils


const  # lo valsi pe lo selci'a poi selzba
  WORDS_BUILT_MOST = 14  ## lo rairterkancu be lo valsi pe lo selci'a poi selzba
  WORDS_BUILT = [
    "mi", "do", "ko", "klama", "cadzu", "zarci", "broda", "le", "lo", "ku", "cu", "je", "bo", "nai",
    ".i", ".i", "ni'o", "si", "sa", "su", "zo", "lo'u", "le'u", "zoi", "gy", "la'o", "lu", "li'u",
    "to", "toi", "tu'e", "tu'u", "zei", "bu", "ba'e", "ui", "fa'o", "sa'a", "su'i", "xyz", "html",
  ]
    ## lo valsi poi lo selci'a poi selzba cu vasru ke'a
    ##   .i su'o le valsi cu galfi lo pu valsi gi'a krasi ja fanmo lo nu sitna .a lo selci'a poi
    ##       selvau lo selci'a ku'o gi'a fanmo le selci'a
    ##   .i su'o le valsi cu selkra lo lerfu be lo valsi poi go'i
    ##   .i lo sapyvla cu sruri le valsi
  LETTERS_NAMED = "bcdfgjklmn"  ## lo zunsna poi basti ro me li 0 bi'o 9 ne'i lo cmevla poi selzba
  WORDS_MARKED = [
    "\"", "\"", "\"", "“", "”", "„", "«", "»", "(", ")", "[", "]", "`", ".", ".", "mi", "klama",
    "do", "lu", "li'u", "to", "toi", "si", "sa", "su", "zo", "lo'u", "le'u", "zoi", "zoi", "gy",
    "gy", "fa'o", "bu", ".i", "5", "$5", "xyz", "¿a?",
  ]
    ## lo pagbu poi lo selci'a poi selzba cu vasru ke'a zi'e poi lo sinxa be lo korbi be lo se sitna
    ##     cu ka'e pencu ke'a
    ##   .i lo sinxa cu ka'e pencu lo koivla .e lo valsi poi se to'e curmi
  NESTS* = [
    ("lo ", "nu ", "klama"), ("", "ke ", "klama"), ("", "lu ", "mi klama"),
    ("", "tu'e ", "mi klama"), ("mi klama ", "to ", "mi klama"), ("", "la'e ", "mi klama"),
    ("li ", "vei ", "pa"), ("", "ge mi klama gi ", "mi klama"), ("klama ", "be lo klama ", "ku"),
    ("lo klama ", "poi klama lo klama ", "ku"),
  ]
    ## le krasi .e le selci'a poi se rapli .e le fanmo be pa selci'a poi pa gensu'a be ke'a cu vasru
    ##     lo mintu gensu'a
  COUNT_NESTED_READ* = 15
    ## lo te kancu be lo nu rapli be'o poi lo genturfa'i cu tcidu ro selci'a pe ke'a
    ##   .i le te kancu cu zmadu lo te kancu be lo nu lo prenu cu ciska
  COUNT_NESTED_REFUSED* = 500
    ## lo te kancu be lo nu rapli be'o poi lo genturfa'i cu to'e curmi ro selci'a pe ke'a
    ##   .i ca lo nu no jimte cu zasti kei le samtci cu spofu bu'u ri



func textBuilt*[R](rng: var R): string =
  ## zbasu lo cunselci'a poi vasru lo valsi poi galfi lo pu valsi
  ##   .i pilno lo cupra be lo cunyna'u be'o poi `std/random` dunda ke'a le cipra
  mixin rand
  var words: seq[string]
  for k in 0 ..< rng.rand(1 .. WORDS_BUILT_MOST): words.add WORDS_BUILT[rng.rand(WORDS_BUILT.high)]
  words.join(" ")


func textMarked*[R](rng: var R): string =
  ## zbasu lo cunselci'a poi lo pagbu be ke'a cu vasru lo sinxa pe `LUT_CMAVO_BY_MARK`
  ##   .i lo kutle'u cu lidne pa lo re pagbu
  ##   .i se ki'u bo lo sinxa cu pencu lo valsi .a denpa bu .a lo drata sinxa
  mixin rand
  for k in 0 ..< rng.rand(1 .. WORDS_BUILT_MOST):
    if rng.rand(1) == 0: result.add ' '
    result.add WORDS_MARKED[rng.rand(WORDS_MARKED.high)]


func nameBuilt*(n: int): string =
  ## pa cmevla poi `n` jdice
  ##   .i ro namcu cu jdice lo drata cmevla
  for digit in $n: result.add LETTERS_NAMED[ord(digit) - ord('0')] & "a"
  result.add "n"


func textNested*(k, count: int): string =
  ## zbasu le selci'a pe pa cmima be `NESTS` ta'i lo nu rapli ta'i `count`
  NESTS[k][0] & NESTS[k][1].repeat(count) & NESTS[k][2]


func textsNested*(count: int): seq[string] =
  ## zbasu le selci'a pe ro cmima be `NESTS`
  for k in 0 ..< NESTS.len: result.add textNested(k, count)
