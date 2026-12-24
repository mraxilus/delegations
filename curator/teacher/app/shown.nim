## Hold every word that page shows, by message and language (Article XIII).
##   Shell holds token `@WORD:<Message>@`, which build fills from here, so first paint has words.
##   Script of page reads same table, so no word stands twice.
##   Notation of picture is no word, and page writes it (`app/page.nim`).
##
##   False language dresses each message in brackets, and makes it longer.
##     Drive reads page in it: word with no brackets came past table, and long one leaves its box.
##     It is build flag and no member of `Language`, since member would ship with page.

{.experimental: "strictFuncs".}

import std/[strformat, strutils]

import ../src/works/forms


const  #  Fix false language, and space before unit.
  IS_FALSE {.define: "works.is_false_language".} = false
    ## Tell whether script of page speaks false language; drive alone builds it so.
  SPACE_UNIT = "\u00a0"  ## Hold space between number and its unit, where no line breaks.

type  #  Define words of page by message and language.
  Language* {.pure.} = enum  ## Define languages that page shows, each by its tag of BCP 47.
    English = "en"

  Message* {.pure.} = enum  ## Define each message that holds no value, by place that shows it.
    # Head of page, and text that search of claude.ai reads.
    Title, Lead, Search
    # Pictures: name on button, and line under picture.
    HeadPicture
    NameAttractor, NameJulia, NameLace
    LineAttractor, LineJulia, LineLace
    # Cost of frame.
    HeadCost, NameInterval, LineWaits
    # Faults: name on button, and line that says what fault does.
    HeadFaults, HeadFaultsWork, HeadFaultsBrowser
    NameLean, NameCopied, NameBuilt, NameFilled, NameCalled, NameOverrun, NameRepeated
    NameSearched, NameUnread, NameBursting, NameHoarded, NameLaidOut, NameRebuilt
    NameBlurred, NameReadBack
    LineLean, LineCopied, LineBuilt, LineFilled, LineCalled, LineOverrun, LineRepeated
    LineSearched, LineUnread, LineBursting, LineHoarded, LineLaidOut, LineRebuilt
    LineBlurred, LineReadBack
    # Acts of person.
    NameTurn, NamePause, NamePlay
    # Census: heading that opens it, and name of its chart.
    HeadCensus, NameCensus

  Words = array[Language, string]  ## Define words of one message in each language.

const  #  Hold words of each message, and message of each picture and fault.
  LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
    Message.Title: [Language.English: "Planted faults"],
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
    Message.HeadCost: [Language.English: "Cost of one frame"],
    Message.NameInterval: [Language.English: "From frame to frame"],
    Message.LineWaits: [Language.English: "Play the picture to see what its frame costs."],
    Message.HeadFaults: [Language.English: "Fault"],
    Message.HeadFaultsWork: [Language.English: "In the code of the picture"],
    Message.HeadFaultsBrowser: [Language.English: "In the work of the browser"],
    Message.NameLean: [Language.English: "None"],
    Message.NameCopied: [Language.English: "Copied value"],
    Message.NameBuilt: [Language.English: "Storage for each item"],
    Message.NameFilled: [Language.English: "Zeros first"],
    Message.NameCalled: [Language.English: "Call in a tight loop"],
    Message.NameOverrun: [Language.English: "Walk past the end"],
    Message.NameRepeated: [Language.English: "Same answer again"],
    Message.NameSearched: [Language.English: "Search in place of index"],
    Message.NameUnread: [Language.English: "Work for nobody"],
    Message.NameBursting: [Language.English: "Answer to every event"],
    Message.NameHoarded: [Language.English: "Past states kept"],
    Message.NameLaidOut: [Language.English: "Layout after each write"],
    Message.NameRebuilt: [Language.English: "Same rows built again"],
    Message.NameBlurred: [Language.English: "Blur that nobody sees"],
    Message.NameReadBack: [Language.English: "Picture read back"],
    Message.LineLean: [Language.English: "The frame does each piece of its work once."],
    Message.LineCopied: [
      Language.English: "The code copies a whole value, where it could read the value in place."
    ],
    Message.LineBuilt: [
      Language.English: "Each item gets new storage, where one piece of storage could serve all."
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
    Message.LineSearched: [
      Language.English: "Each cell searches the whole list of colours, where an index names its " &
          "own."
    ],
    Message.LineUnread: [
      Language.English: "The code counts the census in each frame, also while the census is " &
          "closed."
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
    Message.HeadCensus: [Language.English: "Census of the picture"],
    Message.NameCensus: [Language.English: "Count of cells at each level, from dark to bright"],
  ]
    ## List words of each message that holds no value.

  LUT_NAME_BY_FORM*: array[Form, Message] = [
    Form.Lean: Message.NameLean,
    Form.Copied: Message.NameCopied,
    Form.Built: Message.NameBuilt,
    Form.Filled: Message.NameFilled,
    Form.Called: Message.NameCalled,
    Form.Overrun: Message.NameOverrun,
    Form.Repeated: Message.NameRepeated,
    Form.Searched: Message.NameSearched,
    Form.Unread: Message.NameUnread,
    Form.Bursting: Message.NameBursting,
    Form.Hoarded: Message.NameHoarded,
    Form.LaidOut: Message.NameLaidOut,
    Form.Rebuilt: Message.NameRebuilt,
    Form.Blurred: Message.NameBlurred,
    Form.ReadBack: Message.NameReadBack,
  ]
    ## Hold message that names each form.

  LUT_LINE_BY_FORM*: array[Form, Message] = [
    Form.Lean: Message.LineLean,
    Form.Copied: Message.LineCopied,
    Form.Built: Message.LineBuilt,
    Form.Filled: Message.LineFilled,
    Form.Called: Message.LineCalled,
    Form.Overrun: Message.LineOverrun,
    Form.Repeated: Message.LineRepeated,
    Form.Searched: Message.LineSearched,
    Form.Unread: Message.LineUnread,
    Form.Bursting: Message.LineBursting,
    Form.Hoarded: Message.LineHoarded,
    Form.LaidOut: Message.LineLaidOut,
    Form.Rebuilt: Message.LineRebuilt,
    Form.Blurred: Message.LineBlurred,
    Form.ReadBack: Message.LineReadBack,
  ]
    ## Hold message that says what each form does.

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


func numberShown(language: Language, value: float): string =
  ## Write number with one decimal, as reader of language writes it.
  case language
  of Language.English: value.formatFloat(ffDecimal, 1)


func millisecondsShown*(language: Language, milliseconds: float): string =
  ## Say time in milliseconds.
  case language
  of Language.English: dressed(&"{language.numberShown(milliseconds)}{SPACE_UNIT}ms", IS_FALSE)


func budgetShown*(language: Language, budget: float): string =
  ## Name time of code of page, and say how long it may take.
  case language
  of Language.English:
    dressed(&"Code of the page, {language.numberShown(budget)}{SPACE_UNIT}ms at most", IS_FALSE)
