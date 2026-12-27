## jarco le selci'a pu lo nu le samtci pe le papri cu bredi to `#1489` toi
##   .i ki'u bo le samtci .e le lertai cu barda gi'e klama ba le krasi be le papri
##   .i `tools/page.nim` cu punji le selci'a be le pamoi mupli ne'i le papri
##   .i ti basti le mupli le romoi se ciska be le prenu va'o lo nu le samtci cu ralte su'o da
##   .i ti gunka pu le pamoi pixra
##   .i se ki'u bo le prenu na viska pa drata selci'a
##   .i le se jdima cu du lo nu re samtci cu zvati le papri
##   .i ku'i ti cmalu
##
## ni'o le selci'a cu ponse no linji .e no skari
##   .i pa valsi cu zvati le stuzi poi `text_layers.nim` cu punji le valsi fi ke'a ca le pamoi pixra
##       Verified by `browser/suite_shell.nim`.
##   .i le prenu na ka'e ciska ze'a lo nu le samtci na bredi to `contenteditable` toi
##   .i ki'u bo le samtci cu basti le selci'a gi'e cirko ro lerfu poi se ciska pu lo nu ri bredi

{.experimental: "strictFuncs".}

from std/strutils import join, multiReplace, rfind, split


const LENGTH_OPENED* = 4000
  ## le traji klani be lo bivjetka be le selci'a be'o poi se jarco pu lo nu le samtci cu bredi
  ##   .i le namcu cu zmadu le klani be lo se viska
  ##   .i ki'u bo pa clani selci'a cu masno le pamoi pixra


func plain*(text: string): string =
  ## le krasi be `text` ta'i `HTML`
  ##   .i pa clani linji cu fanmo ba pa mulno valsi
  var
    lines: seq[string]
    rest = LENGTH_OPENED
  for line in text.split('\n'):
    let shown = if line.len <= rest: line else: line[0..<max(0, line.rfind(' ', last = rest))]
    lines.add shown.multiReplace(("&", "&amp;"), ("<", "&lt;"))
    # pa kunti linji cu fendi re ju'agri to `.brk` toi
    if line.len == 0 and lines.len > 1: lines[^1] = "<span class=\"brk\"></span>"
    rest -= line.len
    if rest <= 0: break
  "<div class=\"flow opened\">" & lines.join("<br>") & "</div>"


when defined(js):
  import std/jsffi

  import ./kept

  var DOCUMENT {.importjs: "document", nodecl.}: JsObject


  proc main() =
    ## basti le mupli le romoi se ciska be le prenu
    let held = keptAll()
    if held.len > 0: DOCUMENT.getElementById("editor").innerHTML = cstring(plain($held[0].text))


  when isMainModule: main()
