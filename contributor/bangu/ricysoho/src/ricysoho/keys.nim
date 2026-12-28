## zbasu lo ckiku pe `Table` fi lo lerpoi ta'i lo nu lo namcu pe `JavaScript` cu banzu
##   .i `hash` pe `string` cu zbasu lo namcu pe `BigInt` ne'i `JavaScript` gi'e masno
##   .i se ki'u bo `KeyText` cu ponse lo sevzi `hash`
##   .i jdima fa lo nu so'o lerpoi cu ka'e ponse pa namcu
##   .i ba bo `Table` cu karbi le lerpoi

{.experimental: "strictFuncs".}

import std/hashes


type KeyText* = distinct string  ## pa lerpoi poi ckiku fi `Table`


const
  MASK_KEY = 1 shl 26 - 1  ## le namcu poi le jalge be `hash` cu na zmadu ke'a
  WORDS_KEPT_MOST* = 20_000
    ## lo jimte be lo te kancu be lo valsi poi pa liste cu ralte ke'a
    ##   .i lo zmadu cu rinka lo nu le liste cu co'a kunti
    ##   .i la .alis. noi traji lo mupli lo ka clani cu vasru 1900 selci'avla poi na mintu
    ##   .i le jimte cu jibni lo pilji be ri bei li 10
    ##   .i ca le jimte le liste pe `stream.nim` cu pilno `28 MB` ne'i `JavaScript`
    ##   .i ca le mintu jimte le liste pe `tree.nim` cu pilno `5 MB`


func `==`*(a, b: KeyText): bool {.borrow.}
  ## jdice lo du'u xu kau `a` du `b`


func hash*(key: KeyText): Hash =
  ## zbasu le namcu poi `Table` cu cuxna lo stuzi ta'i ke'a
  ##   .i `!&` pe `hashes` cu zbasu ci namcu pe `BigInt` ne'i `JavaScript` ca ro lerfu
  ##   .i ro namcu cu mleca me'o te'a re boi 31 noi traji ne'i `JavaScript`
  for letter in string(key): result = (31 * result + ord(letter)) and MASK_KEY
