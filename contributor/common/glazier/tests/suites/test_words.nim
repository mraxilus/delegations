## Hold what makes shown words longer, on backend of page and of window.
##   Lengths are those of `GUIDE.md`, How to show words, step 6.

{.experimental: "strictFuncs".}

import std/[random, strutils, unicode, unittest]

import ../../src/glazier/words


const SAMPLES_LEAST = 400  ## Hold random texts that carry word, so law is tried often.



suite "Internal: Words":
  test "a word is two letters in a row, in any script":
    for text in ["ms", "save", "12 ms", "é è ça", "сохранить", "保存", "µs", "Δx", "a b cd"]:
      checkpoint text
      check text.isWords
    for text in [
      "", "a", "×", "60°", "12 / 5040", "a b c", "x1y2", "保", "𝐦 ∧ 𝐧", "𝐦𝐧", "ᵀᵀ", "ₓₓ", "ℝℂ",
    ]:
      checkpoint text
      check not text.isWords


  test "a short label grows most, and a sentence least":
    check "save".lengthen == "«savesavesave»"
    check "select all".lengthen == "«select allselect allselect all»"
    check runeLen("search by label or kind".lengthen) == 2 + 2 * 23
    for count in 2..200:
      let grown = "a".repeat(count).lengthen
      check runeLen(grown) - 2 ==
          (if count <= 10: 3 * count elif count <= 30: 2 * count else: 3 * count div 2)


  test "notation and figures stay as they are":
    for text in ["", "×", "?", "60°", "12 / 5040", "𝐦 ∧ 𝐧", "w", "<b></b>", "a < b"]:
      check text.lengthen(is_markup = true) == text
    for text in ["", "×", "?", "60°", "12 / 5040", "𝐦 ∧ 𝐧", "w", "a < b"]:
      check text.lengthen == text


  test "a character keeps its accents, and no blank stands before the last mark":
    check "ne\u0301".lengthen == "«ne\u0301ne\u0301ne\u0301»"
    check "euclidean → algebra".lengthen.startsWith("«euclidean → algebraeuclidean → algebra")
    let sentence = "word ".repeat(20)
    check runeLen(sentence.lengthen) == 2 + 150 - 1  # Its last blank is dropped.


  test "a tag of markup counts nothing and never repeats, and a reference is one character":
    check "<b class=\"a\">save</b>".lengthen(is_markup = true) ==
        "«<b class=\"a\">save</b>savesave»"
    check "<b>go</b>".lengthen == "«" & "<b>go</b>".repeat(3) & "»"  # Plain text shows each sign.
    check "<b>go</b>it".lengthen(is_markup = true) == "«<b>go</b>itgoitgoit»"
    check "R&amp;D dept".lengthen(is_markup = true) == "«R&amp;D deptR&amp;D deptR&amp;D dept»"
    check "a&nbsp;b".lengthen(is_markup = true) == "a&nbsp;b"
    for text in ["f&uuml;r", "&#83;a", "&#x53;a", "&#X53;a", "a&eacute;"]:
      check text.lengthen(is_markup = true) == "«" & text.repeat(3) & "»"
    for text in ["&;", "&#;", "&#x;", "a &", "&#55296;a", "<", "a <", "a<"]:  # None shows word.
      check text.lengthen(is_markup = true) == text
    check "save <!-- it".lengthen(is_markup = true) == "«save <!-- itsave save»"


  test "a reference to a letter reads as that letter, and to a sign as a blank":
    for name in [
      "aacute", "abreve", "ccaron", "ccedil", "acirc", "agrave", "szlig", "amacr", "eogon",
      "aring", "oslash", "dstrok", "ntilde", "uuml", "OElig",
    ]:  # HTML 13.5
      checkpoint name
      check ("&" & name & ";").toShown == $name[0]
    for name in ["amp", "nbsp", "mdash", "acute", "grave", "alpha", "#", "#x", "#0", "#xD800",
        "#xDFFF", "#x110000", "#99999999999999999999"]:  # HTML 13.2.5.80 for each number.
      checkpoint name
      check ("&" & name & ";").toShown == " "
    check "&#xD7FF;".toShown.runeAt(0) == Rune(0xD7FF)
    check "&#xE000;".toShown.runeAt(0) == Rune(0xE000)
    check "&#x10FFFF;".toShown.runeAt(0) == Rune(0x10FFFF)
    check "&#1;".toShown == "\x01"


  test "markup without a tag or a reference grows as plain text does":
    randomize(0)
    var count = 0
    for _ in 1..2 * SAMPLES_LEAST:
      var text = ""
      for _ in 0..rand(40): text.add sample(["a", "e", "n", "é", " ", "3", ".", "𝐦", "s"])
      let grown = text.lengthen
      check grown == text.lengthen(is_markup = true)
      if not text.isWords:
        check grown == text
        continue
      inc count
      check grown.startsWith(MARK_OPENING & text.strip(leading = false))
      check grown.endsWith(MARK_CLOSING)
      check runeLen(grown) > runeLen(text)
    check count >= SAMPLES_LEAST
