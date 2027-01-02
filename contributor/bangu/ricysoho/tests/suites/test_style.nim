## cipra le tarmi be ro jbopapri to `style.nim` toi
##   .i no samtci ne'i le vi cipra cu jimpe `CSS`
##   .i se ki'u bo le cipra cu cipra lo ka ro bitmu cu se fanmo kei .e lo ka ro skari cu ponse pa
##       cmene

{.experimental: "strictFuncs".}

import std/[strutils, unittest]

from ../../src/browser/tree import OVERHANG_BAR
import ../../src/ricysoho/[layers, style]


const
  SET_BY_PAGE = ["k", "work", "n", "pb", "h", "bars", "gl-ch", "surface-flow", "view-top",
      "view-foot"]
    ## lo cmene be lo namcu poi lo samtci pe lo papri .a pa javni be pa klesi cu ciska ke'a
  SHEET = STYLE_SHARED & STYLE_TREE & STYLE_SIDE  ## ro javni
  PAGE_TREE = staticRead("../../pages/tree.html")  ## le tarmi be le papri pe lo tricu


func namesAfter(text, opening: string): seq[string] =
  ## ro cmene poi se lidne `opening`
  var at = text.find(opening)
  while at >= 0:
    var close = at + opening.len
    while close < text.len and text[close] in {'a'..'z', '0'..'9', '-'}: inc close
    result.add text[at + opening.len ..< close]
    at = text.find(opening, close)



suite "Internal: Style of Lojban pages":
  test "Each brace and each comment closes, so that no rule swallows the next":
    var
      depth = 0
      is_comment = false
    for k in 0 ..< SHEET.high:
      let pair = SHEET[k .. k + 1]
      if not is_comment and pair == "/*": is_comment = true
      elif is_comment and pair == "*/": is_comment = false
      elif is_comment: continue
      elif SHEET[k] == '{': inc depth
      elif SHEET[k] == '}': dec depth
      check depth in 0 .. 3
    check depth == 0 or SHEET.strip.endsWith("}") and depth == 1
    check not is_comment


  test "Each variable that a rule reads has a value":
    for name in SHEET.namesAfter("var(--"):
      checkpoint name
      let registered = SHEET.find("@property --" & name & " {")  # `initial-value` cu dunda le namcu
      check name in SET_BY_PAGE or "--" & name & ":" in SHEET or
        (registered >= 0 and "initial-value:" in SHEET[registered ..< SHEET.find("}", registered)])


  test "Each shade has a colour in both themes":
    for shade in Shade:
      checkpoint $shade
      check SHEET.count("--" & $shade & ": ") == 3  # le gusni .e re stuzi be le manku
      for theme in Theme: check SHADES[shade][theme].len > 0


  test "Each group of words and each kind of bar has its rule":
    for group in Group:
      checkpoint CLASS_GROUP[group]
      check ".w." & CLASS_GROUP[group] & " {" in SHEET
    for category in Category:
      checkpoint $category
      if CLASS_MARK[category].len > 0:
        check ".cell i." & CLASS_MARK[category] in SHEET
        check ".bars ." & CLASS_MARK[category] & " path" in PAGE_TREE  # `toHtmlLayer`
      let hue = HUE_CATEGORY[category].multiReplace(("var(--", ""), (")", ""))
      check "--" & hue & ": " in SHEET


  test "Numbers of the layer of bars equal those of its style":
    check "stroke-width: 3; stroke-linecap: round" in PAGE_TREE  # `CAP_BAR`
    check "margin-right: var(--gl-ch, " & $OVERHANG_BAR & "px)" in PAGE_TREE  # `OVERHANG_BAR`
    check "var(--gl-ch, " & $OVERHANG_BAR & "px)" in STYLE_TREE  # `OVERHANG_BAR`


  test "Six font faces come from the store, and no rule names another family":
    check STYLE_SHARED.count("@font-face") == 6 and STYLE_SHARED.count("@EMBED:") == 6  # `X.8`
    check "@EMBED:" notin STYLE_TREE & STYLE_SIDE  # `X.8`
    for (_, family) in FAMILIES:
      for name in family.split(", "):
        check name in ["\"Noto Serif\"", "\"Noto Sans\"", "\"Commit Mono\"", "serif", "sans-serif",
            "monospace"]  # `X.8`
