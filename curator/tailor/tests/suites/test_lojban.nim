## Test that grammar of lojban reads each lojban text that module and its pages show.
##   Grammar shows form, and not sense: no skilled reader has checked any of these texts.
##   Parser is `ricysoho`, which reads whole texts by grammar of standard language.

{.experimental: "strictFuncs".}

import std/[sequtils, unittest]

from ricysoho/prose import readText

import ../../programs/[curations, desks, desks_shown, editors], ../../src/tailor


const TEXT_EXAMPLE = "muvdu junla 45"
  #  Hold one text that is input of reader of lines, and no sentence.


func textsShown(): seq[Words] =
  ## List each text of tables, and one of each routine that gives message.
  result.add Message.mapIt(it.words)
  result.add Shown.mapIt(desks_shown.words(it))
  result.add LUT_NAME_BY_DIRECTION.toSeq & LUT_NAME_BY_MEDIUM.toSeq & LUT_NAME_BY_KIND.toSeq &
      LUT_NAME_BY_ACT.toSeq & LUT_NAME_BY_LOOK.toSeq
  for setting in Setting:
    let about = editors.described(setting)
    result.add @[about.shown, about.helps] & about.values.mapIt(it.shown)
  result.add [
    amountUnfit(1, 5), amountUnfit(0, 60, 5), lettersUnfit(9), "Alt+T".keyTwice,
    valueUnfit(VALUES_SWITCH.mapIt(it.shown)), "cat".wordUnknown, "fly".actUnknown,
    "cat".thingUnknown, "clock".roomMissing, partsUnfit(2, 1), "desk".rootMissing,
    "chunky".wordLost, "cat".heardWords, problemShown(3, Message.ListOpen.words),
    "a.nif".openedFile, 3.placesCounted
  ]


suite "Internal: Lojban":
  test "each text is read whole":
    for words in textsShown():
      let text = words[Language.Lojban]
      if text == TEXT_EXAMPLE: continue
      checkpoint text
      check text.readText.is_read


  test "grammar refuses what is no text":
    check not "no da facki se".readText.is_read and not TEXT_EXAMPLE.readText.is_read
