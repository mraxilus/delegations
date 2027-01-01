## tcidu ro se ciska be le prenu poi le samtci cu ralte ke'a to `#1561` toi
##   .i ro selci'a cu ponse pa vreji ne'i `localStorage`
##   .i `text_layers.nim` cu ciska ro vreji
##   .i `opening.nim` cu tcidu ji'a pu lo nu `text_layers.nim` cu cfari
##   .i se ki'u bo ti sepli re samtci
##   .i le se jdima cu du lo nu ro le re samtci cu tcidu ro vreji pa roi ca lo nu le papri cu cfari

{.experimental: "strictFuncs".}

import std/[algorithm, jsffi]


const
  KEY_SETTINGS* = cstring("rictaigau.settings")
    ## le vreji poi le samtci cu ralte ro se cuxna .e ro batke ne'i ke'a to `settings.nim` toi
  PREFIX_KEPT* = "ricysoho-text-"
    ## le krasi be le cmene be ro vreji poi ralte pa se ciska be le prenu to `#1561` toi
    ##   .i ro selci'a cu ponse pa vreji
    ##   .i se ki'u bo pa nu ralte cu ciska pa selci'a po'o
    ##   .i ji'a se ki'u bo pa papri cu galfi no se ciska pe pa drata papri
    ##   .i le se jdima cu du lo nu le krasi be le papri cu tcidu ro vreji


type
  Kept* = object  ## pa se ciska be le prenu poi le samtci cu ralte ke'a to `#1561` toi
    key*: cstring  ## le cmene be le vreji
    text*: cstring
    time*: float  ## le temci be le romoi nu cenba le selci'a to `ms` toi
    caret*: int  ## le stuzi be le korbi


proc storedAt*(key: cstring): cstring {.importjs: "(function(k) { try { " &
    "return localStorage.getItem(k) || ''; } catch (e) { return ''; } })(#)".}
  ## le selci'a poi le samtci cu ralte ke'a bu'u `key` .a lo kunti selci'a
proc keysStored(prefix: cstring): seq[cstring] {.importjs: "(function(p) { try { " &
    "return Object.keys(localStorage).filter(function(k) { return k.indexOf(p) === 0; }); " &
    "} catch (e) { return []; } })(#)".}
  ## le cmene be ro vreji poi `prefix` cu krasi ke'a
proc partsKept(value: cstring): JsObject {.importjs: "(function(v) { " &
  "var m = /^(\\d+) (\\d+) ([^]+)/.exec(v); return m ? [+m[1], +m[2], m[3]] : null; })(#)".}
  ## le temci .e le stuzi be le korbi .e le selci'a ne'i pa vreji .a `null`


proc toKept*(key: cstring): Kept =
  ## le se ciska poi le samtci cu ralte ke'a bu'u `key`
  ##   .i `text` cu kunti va'o lo nu no da cu zvati
  let parts = storedAt(key).partsKept
  if parts.isNull: return Kept(key: key, text: "")
  Kept(key: key, text: parts[2].to(cstring), time: parts[0].to(float), caret: parts[1].to(int))


proc keptAll*(): seq[Kept] =
  ## ro se ciska be le prenu
  ##   .i le romoi se cenba cu pamoi
  ##   .i ri tcidu ro vreji
  ##   .i se ki'u bo le papri cu pilno ti ca le krasi .e lo nu le prenu cu kalri le liste kei po'o
  for key in keysStored(PREFIX_KEPT):
    let held = key.toKept
    if held.text.len > 0: result.add held
  result.sort(proc(a, b: Kept): int = cmp(b.time, a.time))
