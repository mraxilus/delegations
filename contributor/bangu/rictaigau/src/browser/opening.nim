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
##   .i la'e di'u na jetnu va'o lo lerfu pe la zbalermorna
##   .i ki'u bo le cmalu samtci na ka'e facki lo du'u pa valsi cu cmene gi'a na lojbo
##   .i se ki'u bo pa cmene cu ponse lo cmalu karsna
##   .i ji'a pa glico valsi cu ponse lo drata lerfu
##   .i le se jdima cu du lo nu su'o valsi cu muvdu su'e `32 px` ca lo nu le samtci cu bredi
##   .i da'i va'o lo nu le selci'a cu stali lo latmo lerfu ze'a la'e di'u kei ro valsi cu muvdu
##   .i le prenu na ka'e ciska ze'a lo nu le samtci na bredi to `contenteditable` toi
##   .i ki'u bo le samtci cu basti le selci'a gi'e cirko ro lerfu poi se ciska pu lo nu ri bredi

{.experimental: "strictFuncs".}

from std/strutils import join, multiReplace, rfind, split


const
  LENGTH_OPENED* = 20_000
    ## le traji klani be lo bivjetka be le selci'a be'o poi se jarco pu lo nu le samtci cu bredi
    ##   .i pa canko poi ganra `2560 px` gi'e clani `2160 px` cu vasru lo 15000 lerfu
    ##   .i se ki'u bo le namcu cu zmadu le klani be lo se viska
    ##   .i ki'u bo pa clani selci'a cu masno le pamoi pixra
    ##   .i ku'i pa lerfu poi na cmima `ASCII` cu ponse su'o re bivjetka
  LINE_SPELLING* = "(spelling on)"
    ## le linji poi le vreji cu vasru ke'a va'o lo nu lo latmo lerfu cu gapru to `#2398` toi
  LINE_LETTERS* = "(letters zbalermorna)"
    ## le linji poi le vreji be ro se cuxna cu vasru ke'a va'o lo nu le prenu cu cuxna lo lerfu pe
    ##     la zbalermorna to `#2342` toi
    ##   .i ti na tcidu le vreji sepi'o `settings.nim` ki'u lo nu le samtci cu bilga lo nu cmalu
    ##   .i pa nu pinka poi vasru ri cu cuxna no da ki'u lo nu le linji na cfari ri
    ##   .i le se jdima cu du lo nu pa linji poi le prenu cu ciska re kunti stuzi ke'a na se jundi
    ##       pu lo nu le samtci cu bredi
    ##   .i `tests/suites/test_settings.nim` cu cipra lo du'u le linji cu du le linji pe le vreji
  BREAK = "<span class=\"brk\"></span>"  ## le dacti poi fendi re ju'agri to `.brk` toi


func lengthShown(line: string, most: int): int =
  ## le klani be lo bivjetka be `line` poi se jarco va'o lo nu `line` cu zmadu `most`
  ##   .i le linji cu fanmo ba pa mulno valsi
  ##   .i ku'i pa valsi poi zmadu le xadba cu se katna ne'i vo'a
  ##   .i no lerfu cu se fendi
  result = line.rfind({' ', '\t'}, last = most)
  if result >= most div 2: return
  result = most
  while result > 0 and (uint8(line[result]) and 0xC0) == 0x80: dec result


func plain*(text: string): string =
  ## le krasi be `text` ta'i `HTML`
  var
    lines: seq[string]
    rest = LENGTH_OPENED
  for line in text.split('\n'):
    # le pamoi kunti linji ba pa culno linji cu fendi re ju'agri
    if line.len == 0:
      lines.add if lines.len > 0 and lines[^1].len > 0 and lines[^1] != BREAK: BREAK else: ""
      continue
    let shown = if line.len <= rest: line else: line[0..<line.lengthShown(rest)]
    lines.add shown.multiReplace(("&", "&amp;"), ("<", "&lt;"))
    rest -= line.len
    if rest <= 0: break
  "<div class=\"flow early\">" & lines.join("<br>") & "</div>"


when defined(js):
  import std/jsffi

  import ./[fonts, kept]

  var
    DOCUMENT {.importjs: "document", nodecl.}: JsObject
    HISTORY {.importjs: "history", nodecl.}: JsObject


  proc hasLine(text, part: cstring): bool {.importjs: "(function(t, p) { " &
      "return t.split('\\n').some(function(l) { return l.trim().indexOf(p) === 0; }); })(#, #)".}
    ## jdice lo du'u `part` cu krasi pa linji be `text`
    ##   .i pa linji ka'e fanmo lo nu pinka gi'e ka'e cfari lo kunti stuzi


  proc main() =
    ## basti le mupli le romoi se ciska be le prenu
    ##   .i le samtci na xruti le pu stuzi pe le se viska
    ##   .i se ki'u bo pa se viska poi na zvati le krasi be le papri cu sinxa lo nu le prenu cu
    ##       muvdu le papri to `opened` pe `text_layers.nim` toi
    HISTORY.scrollRestoration = cstring"manual"
    let held = keptAll()
    if held.len > 0: DOCUMENT.getElementById("editor").innerHTML = cstring(plain($held[0].text))
    let settings = storedAt(KEY_SETTINGS)
    if settings.hasLine(LINE_LETTERS):
      var chosen = FONT_FIRST
      for font in Font:
        if settings.hasLine(cstring(font.lined)): chosen = font
      DOCUMENT.querySelector("#editor .early").classList.add("no-latin", cstring(chosen.classed),
          cstring(if settings.hasLine(LINE_SPELLING): "spelled" else: "no-spelling"))


  when isMainModule: main()
