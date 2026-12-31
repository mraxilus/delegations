## Test that grammar of lojban reads each lojban text that module and its pages show.
##   Grammar shows form, and not sense: no skilled reader has checked any of these texts.
##   Parser is `ricysoho`, which reads whole texts by grammar of standard language.

{.experimental: "strictFuncs".}

import std/[sequtils, unittest]

from ricysoho/prose import readText

import ../../programs/[curations, desks, desks_shown, editors, editors_shown, frames_shown]
import ../../src/tailor


const TEXT_EXAMPLE = "muvdu junla 45"
  #  Hold one text that is input of reader of lines, and no sentence.


func textsShown(): seq[Words] =
  ## List each text of tables, and one of each routine that gives message.
  result.add Message.mapIt(it.words)
  result.add desks_shown.Shown.mapIt(desks_shown.words(it)) & Framed.mapIt(frames_shown.words(it))
  result.add editors_shown.Shown.mapIt(editors_shown.words(it)) & Command.mapIt(it.words)
  result.add LUT_NAME_BY_DIRECTION.toSeq & LUT_NAME_BY_MODALITY.toSeq & LUT_NAME_BY_KIND.toSeq &
      LUT_NAME_BY_ACTION.toSeq & LUT_NAME_BY_LOOK.toSeq
  for setting in Setting:
    let about = editors.described(setting)
    result.add @[about.shown, about.helps] & about.values.mapIt(it.shown)
  result.add [
    Scale(low: 1, high: 5).amountUnfit, Scale(low: -2.5, high: 60, step: 0.5).amountUnfit,
    Scale(low: 2.5e-13, high: 3e18, is_smooth: true).amountUnfit, lettersUnfit(9), "Alt+T".keyTwice,
    valueUnfit(VALUES_SWITCH.mapIt(it.shown)), "cat".wordUnknown, "fly".actionUnknown,
    "cat".thingUnknown, "clock".roomMissing, parametersUnfit(2, 1), "desk".rootMissing,
    "chunky".wordLost, "cat".heardWords, problemShown(3, Message.ListOpen.words),
    "a.nif".openedFile, 3.placesCounted, marksCounted(2, 63)
  ]
  let settings = Setting.mapIt(editors.described(it).shown)[0..1]
  result.add [
    settings.listed, settings.fittingShown, topicOpened(settings[0], 5), topicsCounted(7, 13),
    leftCounted(18), pathsCounted(16_576, 9), settings.besideShown, settings[0].sameShown,
    countedShown(5, @[]), countedShown(5, settings), settingPlaced(settings[0], ""),
    settingPlaced(settings[0], "ciska › lerfu"), "ciska › lerfu".topicLeft,
    "ciska › lerfu".topicKept, wordListed("key", "ckiku: x1 is a key"), linesCounted(0),
    linesCounted(1), linesCounted(2), "weight".settingHidden
  ]
  for setting in Setting:
    let about = editors.described(setting)
    result.add takesShown(about.helps, about)
  let slips = readCuration[Setting]("(places 1 (topics x) (word rots) (weight) (size \"zzz\"))")
  result.add slips.problems.mapIt(it.words)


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
