## Test that grammar of lojban reads each lojban text that module and its pages show.
##   Grammar shows form, and not sense: no skilled reader has checked any of these texts.
##   Parser is `ricysoho`, which reads whole texts by grammar of standard language.

{.experimental: "strictFuncs".}

import std/unittest

from ricysoho/prose import readText

import ./shown
import ../../programs/editors_shown
import ../../src/tailor


const TEXT_EXAMPLE = "muvdu junla 45"
  #  Hold one text that is input of reader of lines, and no sentence.


suite "Internal: Lojban":
  test "each text is read whole":
    for words in textsShown():
      let text = words[Language.Lojban]
      if text == TEXT_EXAMPLE: continue
      checkpoint text
      check text.readText.is_read


  test "list of names joins them by words, since comma joins nothing in lojban":
    let settings = [["Theme", "papri skari"], ["Typeface", "lerfu tarmi"]]
    check settings.listed == ["Theme, Typeface", "lo papri skari .e lo lerfu tarmi"]
    check settings.fittingShown[Language.Lojban] == "ko cuxna lo papri skari .a lo lerfu tarmi"


  test "grammar refuses what is no text":
    check not "no da facki se".readText.is_read and not TEXT_EXAMPLE.readText.is_read
