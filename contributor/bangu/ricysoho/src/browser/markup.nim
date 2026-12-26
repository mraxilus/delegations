## galfi lo selci'a fi lo selci'a be fi `HTML`
##   .i `tools/page.nim` ji'a cu pilno le vi datnyvei
##   .i se ki'u bo ri cu cpacu no bakfu to `CONTRIBUTOR.md, Dependencies` toi

{.experimental: "strictFuncs".}

import std/strutils


func escaped*(text: string): string =
  ## galfi lo selci'a tezu'e lo nu ri selpu'i pa dacti .a pa ckaji vu'o pe `HTML`
  text.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))
