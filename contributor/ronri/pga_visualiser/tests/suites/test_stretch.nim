## Run `Stretch` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../tools/stretch



suite "Stretch":
  test "a short label grows most, and a sentence least":
    check "save".lengthen == "«savesavesave»"
    check "select all".lengthen == "«select allselect allselect all»"
    check runeLen("search by label or kind".lengthen) == 2 + 2 * 23
    let sentence = repeat("word ", 20)
    check runeLen(sentence.lengthen) == 2 + 150 - 1  # Its last blank is dropped.


  test "notation and figures stay as they are, and characters are never cut":
    for text in ["", "×", "?", "60°", "12 / 5040", "𝐦 ∧ 𝐧", "w"]:
      check text.lengthen == text
    let crossing = "euclidean → algebra".lengthen
    check crossing.startsWith("«euclidean → algebraeuclidean → algebra")


  test "every row of the catalogue grows, but for the marks that controls wear":
    for language in Language:
      for key in Wording:
        let
          text = $wordingText(language, key)
          lengthened = text.lengthen
        check MARK_OPENING notin text
        if lengthened == text: check runeLen(text) == 1
        else: check runeLen(lengthened) >= runeLen(text) + runeLen(text) div 2
