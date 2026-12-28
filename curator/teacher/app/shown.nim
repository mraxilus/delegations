## Hold every word that page shows, by message and language (Article XIII).
##   Shell holds token `@WORD:<Message>@`, which build fills from here, so first paint has words.
##   Script of page reads same table, so no word stands twice.
##   Notation of picture is no word, and page writes it (`app/page.nim`).
##
##   False language dresses each message in brackets, and makes it longer.
##     Drive reads page in it: word with no brackets came past table, and long one leaves its box.
##     It is build flag and no member of `Language`, since member would ship with page.

{.experimental: "strictFuncs".}

import std/[math, strformat, strutils]

import ../src/works/[faults, stages]


const  #  Fix false language, and space before unit.
  IS_FALSE {.define: "works.is_false_language".} = false
    ## Tell whether script of page speaks false language; drive alone builds it so.
  SPACE_UNIT = "\u00a0"  ## Hold space between number and its unit, where no line breaks.

type  #  Define words of page by message and language.
  Language* {.pure.} = enum  ## Define languages that page shows, each by its tag of BCP 47.
    English = "en"

  Message* {.pure.} = enum  ## Define each message that holds no value, by place that shows it.
    # Name of page in browser, path above its heading, its head, and text that search of claude.ai
    # reads.
    Title, NameRepository, NameDomain, NameProject, HeadPage, Lead, Search
    # Pictures: name on button, and line under picture.
    HeadPicture
    NameAttractor, NameJulia, NameLace
    LineAttractor, LineJulia, LineLace
    # Cost of frame: curve of frame times, and two lines of it.
    HeadCost, NameInterval, NameLogarithmic, NameScale, LineWaits
    # List of what takes time in frame: its two bars, its columns and its rows.
    HeadSpent, NameEvery, NameSlowest
    ColumnStage, ColumnMean, ColumnLongest, ColumnSteps
    StageCompute, StageLight, StageKeep, StageColour, StageCensus, StageCanvas
    StageElements, StageReport, StageBrowser, StageWait
    LineUnseen
    # Faults: name beside check box, line that says what fault does, and act that clears them.
    HeadFaults, HeadFaultsWork, HeadFaultsBrowser, NameClear
    NameCopied, NameBuilt, NameGrown, NameFilled, NameCalled, NameOverrun, NameRepeated
    NameUnchanged, NameSearched, NameUnread, NameClocked, NameBursting, NameHoarded, NameLaidOut
    NameRebuilt, NameBlurred, NameReadBack
    LineCopied, LineBuilt, LineGrown, LineFilled, LineCalled, LineOverrun, LineRepeated
    LineUnchanged, LineSearched, LineUnread, LineClocked, LineBursting, LineHoarded, LineLaidOut
    LineRebuilt, LineBlurred, LineReadBack
    # Acts of person.
    NameTurn, NamePause, NamePlay
    NameUndo, NameRedo
    NamePoster, LinePosterDrawn, LinePosterAsked, LinePosterCrowded, LinePosterFailed
    # Census: heading that opens it, and line that says what its chart counts.
    HeadCensus, LineCensus

  Words = array[Language, string]  ## Define words of one message in each language.

const  #  Hold language of page, words of each message, and message of each picture and fault.
  LANGUAGE_PAGE* = Language.English  ## Hold language that page shows; table holds no other.
  LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
    Message.Title: [Language.English: "Delegations › Curator › Teacher"],
    Message.NameRepository: [Language.English: "Delegations"],
    Message.NameDomain: [Language.English: "Curator"],
    Message.NameProject: [Language.English: "Teacher"],
    Message.HeadPage: [Language.English: "Planted faults"],
    Message.Lead: [
      Language.English: "Each picture is computed anew in every frame. Plant a fault in it, and " &
          "see what the frame costs."
    ],
    Message.Search: [
      Language.English: "Three moving pictures that a page computes in every frame: a strange " &
          "attractor, a Julia set and a cellular lace. A person picks one, plants a fault of " &
          "speed in its code, and reads what one frame costs. A dark page that takes its " &
          "colours from the picture."
    ],
    Message.HeadPicture: [Language.English: "Picture"],
    Message.NameAttractor: [Language.English: "Attractor"],
    Message.NameJulia: [Language.English: "Julia set"],
    Message.NameLace: [Language.English: "Lace"],
    Message.LineAttractor: [
      Language.English: "Thousands of points move in each frame, and each one lights the cell " &
          "where it lands."
    ],
    Message.LineJulia: [
      Language.English: "Each cell repeats one sum. Its colour counts the turns until the sum " &
          "runs away."
    ],
    Message.LineLace: [
      Language.English: "Each cell adds its four neighbours, on a ring of five colours. The " &
          "pattern moves once in a while, and fades between."
    ],
    Message.HeadCost: [Language.English: "Frame times"],
    Message.NameInterval: [Language.English: "Code, browser, wait"],
    Message.NameLogarithmic: [Language.English: "log"],
    Message.NameScale: [Language.English: "log scale"],
    Message.LineWaits: [Language.English: "Play the picture to see what its frame costs."],
    Message.HeadSpent: [Language.English: "Where the time goes"],
    Message.NameEvery: [Language.English: "Mean frame"],
    Message.NameSlowest: [Language.English: "Slowest frame"],
    Message.ColumnStage: [Language.English: "Work, in ms"],
    Message.ColumnMean: [Language.English: "Mean"],
    Message.ColumnLongest: [Language.English: "Longest"],
    Message.ColumnSteps: [Language.English: "Steps"],
    Message.StageCompute: [Language.English: "Compute"],
    Message.StageLight: [Language.English: "Light"],
    Message.StageKeep: [Language.English: "Past states"],
    Message.StageColour: [Language.English: "Colour"],
    Message.StageCensus: [Language.English: "Brightness"],
    Message.StageCanvas: [Language.English: "Canvas"],
    Message.StageElements: [Language.English: "Page elements"],
    Message.StageReport: [Language.English: "These figures"],
    Message.StageBrowser: [Language.English: "Browser"],
    Message.StageWait: [Language.English: "Wait"],
    Message.LineUnseen: [
      Language.English: "Browser is layout and paint. Counts may miss some. The graphics chip " &
          "and memory collection have no row."
    ],
    Message.HeadFaults: [Language.English: "Faults"],
    Message.HeadFaultsWork: [Language.English: "In the code of the picture"],
    Message.HeadFaultsBrowser: [Language.English: "In the work of the browser"],
    Message.NameClear: [Language.English: "Clear"],
    Message.NameCopied: [Language.English: "Copied value"],
    Message.NameBuilt: [Language.English: "Storage for each item"],
    Message.NameGrown: [Language.English: "List grown from empty"],
    Message.NameFilled: [Language.English: "Zeros first"],
    Message.NameCalled: [Language.English: "Call in a tight loop"],
    Message.NameOverrun: [Language.English: "Walk past the end"],
    Message.NameRepeated: [Language.English: "Same answer again"],
    Message.NameUnchanged: [Language.English: "Unchanged parts again"],
    Message.NameSearched: [Language.English: "Search in place of index"],
    Message.NameUnread: [Language.English: "Work for nobody"],
    Message.NameClocked: [Language.English: "Clock for each row"],
    Message.NameBursting: [Language.English: "Answer to every event"],
    Message.NameHoarded: [Language.English: "Past states kept"],
    Message.NameLaidOut: [Language.English: "Layout after each write"],
    Message.NameRebuilt: [Language.English: "Same rows built again"],
    Message.NameBlurred: [Language.English: "Blur that nobody sees"],
    Message.NameReadBack: [Language.English: "Picture read back"],
    Message.LineCopied: [
      Language.English: "The code copies a whole value, where it could read the value in place."
    ],
    Message.LineBuilt: [
      Language.English: "Each item gets new storage, where one piece of storage could serve all."
    ],
    Message.LineGrown: [
      Language.English: "The code gathers the items in a new list, which moves each time it fills."
    ],
    Message.LineFilled: [
      Language.English: "The code fills storage with zeros, and then writes it again."
    ],
    Message.LineCalled: [
      Language.English: "A small step stays a call, so the compiler cannot join it to its loop."
    ],
    Message.LineOverrun: [
      Language.English: "The loop runs to the end of the storage, and not to the last live item."
    ],
    Message.LineRepeated: [
      Language.English: "The code works out one answer again for each item."
    ],
    Message.LineUnchanged: [
      Language.English: "The code derives a part again, though nothing changed it since the last " &
          "frame."
    ],
    Message.LineSearched: [
      Language.English: "Each cell searches the whole list of colours, where an index names its " &
          "own."
    ],
    Message.LineUnread: [
      Language.English: "The code counts the cells of each brightness in every frame, also while " &
          "that chart is closed."
    ],
    Message.LineClocked: [
      Language.English: "The code reads the clock beside each row, where one reading times " &
          "them all."
    ],
    Message.LineBursting: [
      Language.English: "Each move of the slider draws at once, where one drawing in each frame " &
          "is enough. Move the slider to see it."
    ],
    Message.LineHoarded: [
      Language.English: "The code keeps old states that nobody reads, and memory fills with them."
    ],
    Message.LineLaidOut: [
      Language.English: "The page writes a size and reads it back at once, so the browser lays " &
          "out the page each time."
    ],
    Message.LineRebuilt: [
      Language.English: "The page builds each line of this list again in every frame, where the " &
          "old line could stay."
    ],
    Message.LineBlurred: [
      Language.English: "The browser blurs the whole picture in each frame, and then hides the " &
          "blur."
    ],
    Message.LineReadBack: [
      Language.English: "The page reads its own picture back from the browser in each frame."
    ],
    Message.NameTurn: [Language.English: "Turn the colours"],
    Message.NamePause: [Language.English: "Pause"],
    Message.NamePlay: [Language.English: "Play"],
    Message.NameUndo: [Language.English: "Undo"],
    Message.NameRedo: [Language.English: "Redo"],
    Message.NamePoster: [Language.English: "Save large picture"],
    Message.LinePosterDrawn: [Language.English: "The page draws the large picture now."],
    Message.LinePosterAsked: [Language.English: "Confirm the file to save it."],
    Message.LinePosterCrowded: [Language.English: "Too many files. Try again in a moment."],
    Message.LinePosterFailed: [Language.English: "This browser cannot save the large picture."],
    Message.HeadCensus: [Language.English: "Brightness of the picture"],
    Message.LineCensus: [
      Language.English: "How many cells have each brightness, from dark to bright, on a log scale."
    ],
  ]
    ## List words of each message that holds no value.

  LUT_NAME_BY_FAULT*: array[Fault, Message] = [
    Fault.Copied: Message.NameCopied,
    Fault.Built: Message.NameBuilt,
    Fault.Grown: Message.NameGrown,
    Fault.Filled: Message.NameFilled,
    Fault.Called: Message.NameCalled,
    Fault.Overrun: Message.NameOverrun,
    Fault.Repeated: Message.NameRepeated,
    Fault.Unchanged: Message.NameUnchanged,
    Fault.Searched: Message.NameSearched,
    Fault.Unread: Message.NameUnread,
    Fault.Clocked: Message.NameClocked,
    Fault.Bursting: Message.NameBursting,
    Fault.Hoarded: Message.NameHoarded,
    Fault.LaidOut: Message.NameLaidOut,
    Fault.Rebuilt: Message.NameRebuilt,
    Fault.Blurred: Message.NameBlurred,
    Fault.ReadBack: Message.NameReadBack,
  ]
    ## Hold message that names each fault.

  LUT_LINE_BY_FAULT*: array[Fault, Message] = [
    Fault.Copied: Message.LineCopied,
    Fault.Built: Message.LineBuilt,
    Fault.Grown: Message.LineGrown,
    Fault.Filled: Message.LineFilled,
    Fault.Called: Message.LineCalled,
    Fault.Overrun: Message.LineOverrun,
    Fault.Repeated: Message.LineRepeated,
    Fault.Unchanged: Message.LineUnchanged,
    Fault.Searched: Message.LineSearched,
    Fault.Unread: Message.LineUnread,
    Fault.Clocked: Message.LineClocked,
    Fault.Bursting: Message.LineBursting,
    Fault.Hoarded: Message.LineHoarded,
    Fault.LaidOut: Message.LineLaidOut,
    Fault.Rebuilt: Message.LineRebuilt,
    Fault.Blurred: Message.LineBlurred,
    Fault.ReadBack: Message.LineReadBack,
  ]
    ## Hold message that says what each fault does.

  LUT_NAME_BY_WORK*: array[Work.Attractor..Work.Lace, Message] = [
    Work.Attractor: Message.NameAttractor,
    Work.Julia: Message.NameJulia,
    Work.Lace: Message.NameLace,
  ]
    ## Hold message that names each picture.

  LUT_LINE_BY_WORK*: array[Work.Attractor..Work.Lace, Message] = [
    Work.Attractor: Message.LineAttractor,
    Work.Julia: Message.LineJulia,
    Work.Lace: Message.LineLace,
  ]
    ## Hold message that says how each picture is drawn.

  LUT_NAME_BY_STAGE*: array[Stage.Compute..Stage.Report, Message] = [
    Stage.Compute: Message.StageCompute,
    Stage.Light: Message.StageLight,
    Stage.Keep: Message.StageKeep,
    Stage.Colour: Message.StageColour,
    Stage.Census: Message.StageCensus,
    Stage.Canvas: Message.StageCanvas,
    Stage.Elements: Message.StageElements,
    Stage.Report: Message.StageReport,
  ]
    ## Hold message that names each stage of frame in list.

static:
  for message, words in LUT_WORDS_BY_MESSAGE:
    for language, text in words:
      doAssert text.len > 0, &"Message holds words; got none for `{message}` in `{language}`."


func dressed(text: string, is_false: bool): string =
  ## Wrap words for false language, in brackets and longer, or give them as they stand.
  ##   Longer by measure of `GUIDE.md`, How to show words: three times up to 10 letters, twice up to
  ##       30, and half as long again past that.
  if not is_false: return text
  let count = (if text.len <= 10: 2 * text.len elif text.len <= 30: text.len else: text.len div 2)
  result = "[" & text & " "
  while result.len < text.len + count: result.add "more "
  result = result.strip & "]"


func words*(message: Message, language: Language, is_false = IS_FALSE): string =
  ## Give words of message in language.
  LUT_WORDS_BY_MESSAGE[message][language].dressed(is_false)


func numberShown*(language: Language, value: float): string =
  ## Write number with one decimal, as reader of language writes it.
  case language
  of Language.English: value.formatFloat(ffDecimal, 1)


func percentShown*(language: Language, share: float): string =
  ## Write share as percent without its sign, with decimal only where it holds one.
  let percent = 100 * share
  if percent == round(percent): $int(percent) else: language.numberShown(percent)


func countShown*(language: Language, count: int): string =
  ## Write whole number, in groups of three digits as reader of language writes them.
  case language
  of Language.English: insertSep($count, ',')


func markShown*(language: Language, milliseconds: float): string =
  ## Write time of mark, with no decimal from 100 ms on, since its label has little room.
  if milliseconds < 100: language.numberShown(milliseconds)
  else: language.countShown(int(milliseconds))


func millisecondsShown*(language: Language, milliseconds: float): string =
  ## Say time in milliseconds.
  case language
  of Language.English: dressed(&"{language.numberShown(milliseconds)}{SPACE_UNIT}ms", IS_FALSE)


func imageShown*(language: Language, side: int): string =
  ## Say what square picture file holds: its format, and pixels along its sides.
  case language
  of Language.English:
    let counted = language.countShown(side)
    dressed(&"PNG of {counted} by {counted} pixels", IS_FALSE)


func fileShown*(language: Language, name: Message): string =
  ## Name picture file that person saves, after what it shows.
  name.words(language) & ".png"


func givenShown*(language: Language, file: string): string =
  ## Say that browser took file, which is as far as page can see it go.
  case language
  of Language.English: dressed(&"Your browser has {file}.", IS_FALSE)


func budgetShown*(language: Language, budget: float): string =
  ## Name time of code of page, and say how long it may take.
  case language
  of Language.English:
    dressed(&"Code, {language.numberShown(budget)}{SPACE_UNIT}ms at most", IS_FALSE)


func axisShown*(language: Language, milliseconds: float): string =
  ## Say what curve shows, and how far its axis goes.
  case language
  of Language.English:
    dressed(&"% of frames under each time, to {int(milliseconds)}{SPACE_UNIT}ms", IS_FALSE)


func slowShown*(language: Language, milliseconds: float, frames: int): string =
  ## Say what slowest frame of each hundred takes, and how many frames say so.
  case language
  of Language.English:
    let
      time = &"1 in 100 takes {language.numberShown(milliseconds)}{SPACE_UNIT}ms"
      counted = language.countShown(frames)
    dressed(if frames == 1: &"{time}, of 1 frame" else: &"{time}, of {counted} frames", IS_FALSE)


func spanShown*(language: Language, frames: int): string =
  ## Say which frames bars and rows cover, since curve covers more.
  case language
  of Language.English:
    let counted = language.countShown(frames)
    dressed(if frames == 1: "last frame" else: &"last {counted} frames", IS_FALSE)


func fewShown*(language: Language, frames: int): string =
  ## Say how many frames curve holds, where they are too few to speak of one in hundred.
  case language
  of Language.English:
    let counted = language.countShown(frames)
    dressed(if frames == 1: "1 frame so far" else: &"{counted} frames so far", IS_FALSE)


func plantedShown*(language: Language, faults: int): string =
  ## Say how many faults stand in frame, and what lean one does.
  case language
  of Language.English:
    let counted = language.countShown(faults)
    dressed(
      case faults
      of 0: "None. The frame does each piece of its work once."
      of 1: "1 fault in each frame."
      else: &"{counted} faults in each frame. Together they can cost more than their sum.",
      IS_FALSE,
    )


func figuresShown*(language: Language; slowest, code, interval: float): string =
  ## Say time of slowest frame, then both medians, for person who hears page.
  case language
  of Language.English:
    let whole = &"{language.numberShown(interval)}{SPACE_UNIT}ms"
    dressed(
      &"Slowest frame takes {language.numberShown(slowest)}{SPACE_UNIT}ms. " &
        &"Code takes {language.numberShown(code)} of {whole} in one frame.",
      IS_FALSE,
    )


func splitShown*(
  language: Language; parts: openArray[tuple[name: string, milliseconds: float]]; whole: float
): string =
  ## Say what each part of frame takes, for person who hears bar.
  case language
  of Language.English:
    var text = &"{language.numberShown(whole)}{SPACE_UNIT}ms"
    for i, part in parts:
      text.add (if i == 0: ": " else: ", ")
      text.add &"{part.name} {language.numberShown(part.milliseconds)}"
    dressed(text, IS_FALSE)


func bytesShown(language: Language, bytes: int): string =
  ## Write count of bytes with its unit, in thousands or millions where it reaches them.
  case language
  of Language.English:
    if bytes < 1_000: &"{bytes}{SPACE_UNIT}B"
    elif bytes < 1_000_000: &"{language.numberShown(bytes / 1_000)}{SPACE_UNIT}kB"
    else: &"{language.numberShown(bytes / 1_000_000)}{SPACE_UNIT}MB"


func runsShown*(language: Language, count: int): string =
  ## Say how often stage ran in one frame.
  case language
  of Language.English:
    dressed(if count == 1: "1 run" else: &"{language.countShown(count)} runs", IS_FALSE)


func copiesShown*(language: Language; count, bytes: int): string =
  ## Say how many values stage copied, and how much they hold.
  case language
  of Language.English:
    let (counted, size) = (language.countShown(count), language.bytesShown(bytes))
    dressed(if count == 1: &"1 copy, {size}" else: &"{counted} copies, {size}", IS_FALSE)


func arraysShown*(language: Language; count, bytes: int): string =
  ## Say how many arrays stage built, and how much they hold.
  case language
  of Language.English:
    let (counted, size) = (language.countShown(count), language.bytesShown(bytes))
    dressed(if count == 1: &"1 new array, {size}" else: &"{counted} new arrays, {size}", IS_FALSE)


func elementsShown*(language: Language, count: int): string =
  ## Say how many elements of page stage made.
  case language
  of Language.English:
    let counted = language.countShown(count)
    dressed(if count == 1: "1 new element" else: &"{counted} new elements", IS_FALSE)


func sizesShown*(language: Language, count: int): string =
  ## Say how many sizes stage read, each of which can make browser lay page out.
  case language
  of Language.English:
    dressed(if count == 1: "1 size read" else: &"{language.countShown(count)} sizes read", IS_FALSE)
