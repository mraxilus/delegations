## ro lertai be lo lerfu pe la zbalermorna poi le prenu cu ka'e cuxna ke'a to `#2342D1` toi
##   .i le vreji be ro se cuxna .e le liste be lo batke .e le krasi be le papri .e le zbasu cu
##       pilno ti
##   .i se ki'u bo pa cnino lertai cu cpedu lo nu galfi vo datnyvei po'o
##   .i ri cu du ti .e `tools/page.nim` .e `editor.nim` .e `pages/editor.html`
##   .i `tools/page.nim` cu vasru le krasi be ri
##   .i `editor.html` cu vasru pa javni poi cuxna ri
##   .i ti nitcu no da ki'u lo nu `opening.nim` cu bilga lo nu cmalu

{.experimental: "strictFuncs".}


type Font* {.pure.} = enum  ## le lertai .e le cmene be ri ne'i le vreji
  Balvi = "balvi", Crisa = "crisa", Manri = "manri", Dunda = "dunda", Drakono = "drakono"


const FONT_FIRST* = Font.Balvi  ## le lertai poi le prenu na cuxna da poi drata ke'a


func lined*(font: Font): string = "(font " & $font & ")"
  ## le linji poi le vreji cu vasru ke'a va'o lo nu le prenu cu cuxna le lertai
  ##   .i `tests/suites/test_settings.nim` cu cipra lo du'u ri du le linji pe le vreji
func classed*(font: Font): string = "font-" & $font
  ## le klesi pe `CSS` poi cuxna le lertai ne'i pa pagbu to `tools/page.nim` toi
