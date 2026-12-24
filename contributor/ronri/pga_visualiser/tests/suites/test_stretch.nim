## Run `Stretch` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../tools/stretch



suite "Stretch":
  test "a short label grows most, and a sentence least":
    check "save".stretched == "«savesavesave»"
    check "select all".stretched == "«select allselect allselect all»"
    check runeLen("search by label or kind".stretched) == 2 + 2 * 23
    let sentence = repeat("word ", 20)
    check runeLen(sentence.stretched) == 2 + 150 - 1  # Its last blank is dropped.


  test "notation and figures stay as they are, and characters are never cut":
    for text in ["", "×", "?", "60°", "12 / 5040", "𝐦 ∧ 𝐧", "w"]: check text.stretched == text
    check "euclidean → algebra".stretched.startsWith("«euclidean → algebraeuclidean → algebra")


  test "every row of the catalogue grows, but for the marks that controls wear":
    for language in Language:
      for key in Wording:
        let
          text = $wordingText(language, key)
          grown = text.stretched
        check MARK_OPENING notin text
        if grown == text: check runeLen(text) == 1
        else: check runeLen(grown) >= runeLen(text) + runeLen(text) div 2
