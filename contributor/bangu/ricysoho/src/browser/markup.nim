## galfi lo selci'a fi lo selci'a be fi `HTML`
##   .i `tools/page.nim` ji'a cu pilno le vi datnyvei
##   .i se ki'u bo ri cu cpacu no bakfu to `CONTRIBUTOR.md, Dependencies` toi

{.experimental: "strictFuncs".}

import std/strutils


func escaped*(text: string): string =
  ## galfi lo selci'a tezu'e lo nu ri selpu'i pa dacti .a pa ckaji vu'o pe `HTML`
  text.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))


func toHtmlSpans*(text: string): string =
  ## galfi pa se cusku ta'i lo nu ro samtci pagbu cu ponse lo lertai be lo samtci
  var is_code = false
  for piece in text.split('`'):
    result.add if is_code: "<code>" & piece.escaped & "</code>" else: piece.escaped
    is_code = not is_code
