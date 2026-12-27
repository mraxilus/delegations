## Hold words that part of Explorer on its costs shows, by message and language (Article XIII.1).
##   Rows are grouped by place that shows them, since reader of table looks for them there.
##   Page has one language, so nothing here chooses one yet.
##   Cost: older words of Explorer stand in `app.nim` still, and issue 1689 moves them here.

{.experimental: "strictFuncs".}

import std/[strformat, strutils]


type  #  Define words of page by message and language.
  Language* {.pure.} = enum  ## Define languages that page shows, each by its tag of BCP 47.
    English = "en"

  Message* {.pure.} = enum  ## Define each message that holds no value.
    # Title that opens part, and what stands under it before reader acts.
    Costs, Hint,
    # Heads of columns, each short word over figures.
    Act, Stage, Runs, Median, Slowest,
    # Names of acts, each as reader does it.
    ActView, ActFilter, ActStart, ActDrawing, ActLeave, ActLand, ActUndo, ActReset,
    # Names of stages, each as page does it inside act.
    StagePicture, StageLists, StageText, StageParse, StageRestore

  Words = array[Language, string]  ## Define words of one message in each language.

const LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
  Message.Costs: [Language.English: "What this page costs"],
  Message.Hint: [Language.English: "Act on the page above, and the time of each act shows here. " &
      "Nothing is measured while this part is shut."],
  Message.Act: [Language.English: "what you do"],
  Message.Stage: [Language.English: "what the page does for it"],
  Message.Runs: [Language.English: "times"],
  Message.Median: [Language.English: "median, ms"],
  Message.Slowest: [Language.English: "slowest, ms"],
  Message.ActView: [Language.English: "open a view"],
  Message.ActFilter: [Language.English: "filter the frames"],
  Message.ActStart: [Language.English: "start from a frame"],
  Message.ActDrawing: [Language.English: "change the drawing"],
  Message.ActLeave: [Language.English: "start a move"],
  Message.ActLand: [Language.English: "land a move"],
  Message.ActUndo: [Language.English: "undo"],
  Message.ActReset: [Language.English: "reset"],
  Message.StagePicture: [Language.English: "write the picture"],
  Message.StageLists: [Language.English: "write the lists"],
  Message.StageText: [Language.English: "hand the text to the browser"],
  Message.StageParse: [Language.English: "read the markup"],
  Message.StageRestore: [Language.English: "put focus and scroll back, with the layout they need"],
]
  ## List words of each message that holds no value.

static:
  for message, words in LUT_WORDS_BY_MESSAGE:
    for language, text in words:
      doAssert text.len > 0, &"Message holds words; got none for `{message}` in `{language}`."


func millisecondsShown*(language: Language, ms: float): string =
  ## Write time for reader, to tenth of millisecond, which is smallest step of clock in Chromium.
  case language
  of Language.English: ms.formatFloat(ffDecimal, 1)


func countShown*(language: Language, count: int): string =
  ## Write count for reader, with groups of three digits.
  case language
  of Language.English: ($count).insertSep(',')


func framesShown*(
  language: Language; count: int; ms_median, ms_slowest, ms_browser: float
): string =
  ## Say what last frames took while moves played, and share of it that browser took.
  ##   Count is that of frames read, so sentence never tells more than it holds.
  let (median, slowest, browser) = (
    language.millisecondsShown(ms_median),
    language.millisecondsShown(ms_slowest),
    language.millisecondsShown(ms_browser),
  )
  case language
  of Language.English:
    let frames =
      if count == 1: "The last frame of a move"
      else: &"The last {language.countShown(count)} frames of moves"
    &"{frames} took {median} ms in the median, and {slowest} ms at most. " &
        &"In the median, {browser} ms of a frame went to style, layout and paint."
