## Hold every word that page shows, by message and language (Article XIII).
##   Element of page names its message, and build fills words of that from here, so first paint has
##       words. Script of page reads same table, so no word stands twice (`app/wording.nim`).
##   Notation of picture is no word, and page writes it (`app/page.nim`).
##   Symbol of unit is no word either, so time in `ms` and size in `MB` read alike in each language.
##   Lojban counts as `Topic: number`, since it has no plural.
##     Cost of Lojban: such line is label, and no sentence that person could say aloud.
##
##   False language puts each message between two marks, and makes it longer (`glazier/words`).
##     Drive reads page in it: word with no marks came past table, and long one leaves its box.
##     Suite reads sources too, for each word that they write themselves (`tests/test_shown.nim`).
##     It is build flag and no member of `Language`, since member would ship with page.

{.experimental: "strictFuncs".}

import std/[math, options, strformat, strutils]

when not defined(js) or defined(works.is_false_language):  # Page that ships reads none of it.
  import pkg/glazier/words as longer

import ../src/works/[faults, stages]


const  #  Fix false language, and space before unit.
  IS_FALSE {.define: "works.is_false_language".} = false
    ## Tell whether script of page speaks false language; drive alone builds it so.
  NAMES_ASKED = 4  ## Bound names that question lists, so that it fits two lines of phone.
  SPACE_UNIT = "\u00a0"  ## Hold space between number and its unit, where no line breaks.

type  #  Define words of page by message and language.
  Language* {.pure.} = enum  ## Define each language that page shows, by its tag of BCP 47.
    English = "en"
    Lojban = "jbo"

  Message* {.pure.} = enum  ## Define each message that holds no value, by place that shows it.
    # Path above heading of page, its head, and text that search of claude.ai reads.
    NameRepository, NameDomain, NameProject, HeadPage, Lead, Search
    # Control of languages: name that person hears.
    HeadLanguages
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
    NameMotion
    NameUndo, NameRedo
    NamePoster, LinePosterDrawn, LinePosterFailed
    LineFileAsked, LineFileCrowded, LineFileFailed
    # Line that person types or speaks (`lines_page.nim`): its name, and example of what it takes.
    NameLine, ExampleLine
    NameVoice, NameVoiceStop, LineVoiceFailed
    # Text of settings file, and acts on it.
    HeadSettings, LineSettings, NameSettingsSave, NameSettingsOpen, NameSettingsReset
    NameSettingsBefore, LineSettingsForeign, LineKeyUnknown
    # Answers of dialog that title of window tells (`settings_window.nim`).
    LineFileUnread, LineDialogAbsent
    # Views that person keeps: list, acts on it, and what is wrong with view of file.
    HeadViews, LineViews, NameViewKeep, NameViewRemove, NameViewBefore
    NameViewsSave, NameViewsOpen, NameViewsOut, NameViewsBroken
    LineViewKept, LineViewHeld, LineViewsForeign, LineViewsJoined, LineViewsPassed
    LineViewNode, LineViewIdentifier, LineViewPicture, LineViewTurn, LineViewFault, LineViewTwin
    # Census: heading that opens it, and line that says what its chart counts.
    HeadCensus, LineCensus

  Words = array[Language, string]  ## Define words of one message in each language.

const  #  Hold first language, words of each message, and message of each picture and fault.
  LANGUAGE_FIRST* = Language.English
    ## Hold language that build fills page with, and that page shows where no better one is known.
  MESSAGES_NAMES = {Message.NameRepository, Message.NameDomain, Message.NameProject}
    ## Hold names of pages, which each language writes alike; no other row repeats cell.
  LUT_NAME_BY_LANGUAGE: array[Language, string] = [
    Language.English: "English",
    Language.Lojban: "la .lojban.",
  ]
    ## Hold name of each language in that language, by which person finds their own (XIII.7).
  LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
    Message.NameRepository: [
      Language.English: "Delegations",
      Language.Lojban: "Delegations",
    ],
    Message.NameDomain: [
      Language.English: "Curator",
      Language.Lojban: "Curator",
    ],
    Message.NameProject: [
      Language.English: "Teacher",
      Language.Lojban: "Teacher",
    ],
    Message.HeadPage: [
      Language.English: "Planted faults",
      Language.Lojban: "le cfila poi do punji",
    ],
    Message.Lead: [
      Language.English: "Each picture is computed anew in every frame. Plant a fault in it, and " &
          "see what the frame costs.",
      Language.Lojban: "ro pixra cu se kanji za'u re'u ca ro nu pixra .i ko punji pa cfila gi'e " &
          "catlu le temci be le nu pixra",
    ],
    Message.Search: [  # Search reads page as built, so only first language ever shows here.
      Language.English: "Three moving pictures that a page computes in every frame: a strange " &
          "attractor, a Julia set and a cellular lace. A person picks one, plants a fault of " &
          "speed in its code, and reads what one frame costs. A dark page that takes its colours " &
          "from the picture.",
      Language.Lojban: "le papri cu kanji ci pixra poi muvdu .i lo prenu cu cuxna pa pixra gi'e " &
          "punji pa cfila le samselpla gi'e tcidu le temci be ro nu pixra .i le papri cu manku " &
          "gi'e mintu le pixra lo se skari",
    ],
    Message.HeadLanguages: [
      Language.English: "Language of the page",
      Language.Lojban: "bangu be le papri",
    ],
    Message.HeadPicture: [
      Language.English: "Picture",
      Language.Lojban: "pixra",
    ],
    Message.NameAttractor: [
      Language.English: "Attractor",
      Language.Lojban: "trina",
    ],
    Message.NameJulia: [
      Language.English: "Julia set",
      Language.Lojban: "julias. zei selcmi",
    ],
    Message.NameLace: [
      Language.English: "Lace",
      Language.Lojban: "julne",
    ],
    Message.LineAttractor: [
      Language.English: "Thousands of points move in each frame, and each one lights the cell " &
          "where it lands.",
      Language.Lojban: "za'u ki'o mokca cu muvdu ca ro nu pixra .i ro mokca cu gusygau le kurfa " &
          "poi le mokca cu zvati ke'a",
    ],
    Message.LineJulia: [
      Language.English: "Each cell repeats one sum. Its colour counts the turns until the sum " &
          "runs away.",
      Language.Lojban: "ro kurfa cu za'u roi kanji lo mintu sumji .i le se skari be le kurfa cu " &
          "sinxa lo du'u xo kau roi kanji pu lo nu le namcu cu mutce barda",
    ],
    Message.LineLace: [
      Language.English: "Each cell adds its four neighbours, on a ring of five colours. The " &
          "pattern moves once in a while, and fades between.",
      Language.Lojban: "ro kurfa cu jmina le vo lamji kurfa ne'i pa djine be lo mu se skari .i " &
          "le morna cu so'o roi muvdu gi'e masno cenba ca lo jbini temci",
    ],
    Message.HeadCost: [
      Language.English: "Frame times",
      Language.Lojban: "temci be ro nu pixra",
    ],
    Message.NameInterval: [
      Language.English: "Code, browser, wait",
      Language.Lojban: "mulno nu pixra",
    ],
    Message.NameLogarithmic: [
      Language.English: "log",
      Language.Lojban: "dugri",
    ],
    Message.NameScale: [
      Language.English: "log scale",
      Language.Lojban: "dugri ckilu",
    ],
    Message.LineWaits: [
      Language.English: "Play the picture to see what its frame costs.",
      Language.Lojban: "ko muvgau le pixra tezu'e lo nu viska le temci be ro nu pixra",
    ],
    Message.HeadSpent: [
      Language.English: "Where the time goes",
      Language.Lojban: "temci be ro pagbu",
    ],
    Message.NameEvery: [
      Language.English: "Mean frame",
      Language.Lojban: "cnano nu pixra",
    ],
    Message.NameSlowest: [
      Language.English: "Slowest frame",
      Language.Lojban: "snorai nu pixra",
    ],
    Message.ColumnStage: [
      Language.English: "Work, in ms",
      Language.Lojban: "pagbu · ms",
    ],
    Message.ColumnMean: [
      Language.English: "Mean",
      Language.Lojban: "cnano",
    ],
    Message.ColumnLongest: [
      Language.English: "Longest",
      Language.Lojban: "zmarai",
    ],
    Message.ColumnSteps: [
      Language.English: "Steps",
      Language.Lojban: "krefu",
    ],
    Message.StageCompute: [
      Language.English: "Compute",
      Language.Lojban: "kanji",
    ],
    Message.StageLight: [
      Language.English: "Light",
      Language.Lojban: "gusygau",
    ],
    Message.StageKeep: [
      Language.English: "Past states",
      Language.Lojban: "purci tcini",
    ],
    Message.StageColour: [
      Language.English: "Colour",
      Language.Lojban: "skagau",
    ],
    Message.StageCensus: [
      Language.English: "Brightness",
      Language.Lojban: "ni carmi",
    ],
    Message.StageCanvas: [
      Language.English: "Canvas",
      Language.Lojban: "pixra stuzi",
    ],
    Message.StageElements: [
      Language.English: "Page elements",
      Language.Lojban: "papri dacti",
    ],
    Message.StageReport: [
      Language.English: "These figures",
      Language.Lojban: "le vi namcu",
    ],
    Message.StageBrowser: [
      Language.English: "Browser",
      Language.Lojban: "samtci",
    ],
    Message.StageWait: [
      Language.English: "Wait",
      Language.Lojban: "denpa",
    ],
    Message.LineUnseen: [
      Language.English: "Browser is layout and paint. Counts may miss some. The graphics chip " &
          "and memory collection have no row.",
      Language.Lojban: "le samtci cu punji gi'e skagau .i su'o nu gunka na se kancu .i le pixra " &
          "kanji .e le datni vimcu cu claxu pa linji",
    ],
    Message.HeadFaults: [
      Language.English: "Faults",
      Language.Lojban: "cfila",
    ],
    Message.HeadFaultsWork: [
      Language.English: "In the code of the picture",
      Language.Lojban: "ne'i le samselpla pe le pixra",
    ],
    Message.HeadFaultsBrowser: [
      Language.English: "In the work of the browser",
      Language.Lojban: "ne'i le nu le samtci cu gunka",
    ],
    Message.NameClear: [
      Language.English: "Clear",
      Language.Lojban: "vimcu",
    ],
    Message.NameCopied: [
      Language.English: "Copied value",
      Language.Lojban: "fukpi be lo datni",
    ],
    Message.NameBuilt: [
      Language.English: "Storage for each item",
      Language.Lojban: "cnino datnyvau be ro dacti",
    ],
    Message.NameGrown: [
      Language.English: "List grown from empty",
      Language.Lojban: "lo liste poi banro fi lo kunti",
    ],
    Message.NameFilled: [
      Language.English: "Zeros first",
      Language.Lojban: "li no cu pamoi",
    ],
    Message.NameCalled: [
      Language.English: "Call in a tight loop",
      Language.Lojban: "nu cpedu fi pa fancu ca ro krefu",
    ],
    Message.NameOverrun: [
      Language.English: "Walk past the end",
      Language.Lojban: "nu bancu le fanmo",
    ],
    Message.NameRepeated: [
      Language.English: "Same answer again",
      Language.Lojban: "za'u re'u kanji lo mintu",
    ],
    Message.NameUnchanged: [
      Language.English: "Unchanged parts again",
      Language.Lojban: "za'u re'u kanji lo na cenba",
    ],
    Message.NameSearched: [
      Language.English: "Search in place of index",
      Language.Lojban: "nu sisku seba'i lo nu pilno pa namcu",
    ],
    Message.NameUnread: [
      Language.English: "Work for nobody",
      Language.Lojban: "nu gunka seva'u no da",
    ],
    Message.NameClocked: [
      Language.English: "Clock for each row",
      Language.Lojban: "junla be ro linji",
    ],
    Message.NameBursting: [
      Language.English: "Answer to every event",
      Language.Lojban: "spuda ro fasnu",
    ],
    Message.NameHoarded: [
      Language.English: "Past states kept",
      Language.Lojban: "nu ralte lo purci tcini",
    ],
    Message.NameLaidOut: [
      Language.English: "Layout after each write",
      Language.Lojban: "nu merli ba ro nu ciska",
    ],
    Message.NameRebuilt: [
      Language.English: "Same rows built again",
      Language.Lojban: "za'u re'u zbasu lo mintu linji",
    ],
    Message.NameBlurred: [
      Language.English: "Blur that nobody sees",
      Language.Lojban: "lo tolkli poi no da viska ke'a",
    ],
    Message.NameReadBack: [
      Language.English: "Picture read back",
      Language.Lojban: "za'u re'u tcidu le pixra",
    ],
    Message.LineCopied: [
      Language.English: "The code copies a whole value, where it could read the value in place.",
      Language.Lojban: "le samselpla cu zbasu pa fukpi be le mulno datni .i ku'i le samselpla " &
          "ka'e tcidu le datni bu'u le stuzi be ri",
    ],
    Message.LineBuilt: [
      Language.English: "Each item gets new storage, where one piece of storage could serve all.",
      Language.Lojban: "ro dacti cu se vasru pa cnino datnyvau .i ku'i pa datnyvau cu ka'e se " &
          "pilno fi ro dacti",
    ],
    Message.LineGrown: [
      Language.English: "The code gathers the items in a new list, which moves each time it fills.",
      Language.Lojban: "le samselpla cu punji ro dacti pa cnino liste .i le liste cu muvdu ca ro " &
          "nu ri culno",
    ],
    Message.LineFilled: [
      Language.English: "The code fills storage with zeros, and then writes it again.",
      Language.Lojban: "le samselpla cu ciska li no lo'o ro stuzi .i ba bo le samselpla cu ciska " &
          "lo drata ro stuzi",
    ],
    Message.LineCalled: [
      Language.English: "A small step stays a call, so the compiler cannot join it to its loop.",
      Language.Lojban: "pa cmalu se gunka cu ca'o fancu .i se ki'u bo le fanvyca'a cu na ka'e " &
          "jongau le se gunka le krefu",
    ],
    Message.LineOverrun: [
      Language.English: "The loop runs to the end of the storage, and not to the last live item.",
      Language.Lojban: "le krefu cu klama le fanmo be le datnyvau .i ku'i le romoi dacti poi se " &
          "pilno cu lidne le fanmo",
    ],
    Message.LineRepeated: [
      Language.English: "The code works out one answer again for each item.",
      Language.Lojban: "ro dacti cu rinka lo nu le samselpla cu kanji le mintu danfu za'u re'u",
    ],
    Message.LineUnchanged: [
      Language.English: "The code derives a part again, though nothing changed it since the last " &
          "frame.",
      Language.Lojban: "le samselpla cu za'u re'u kanji pa pagbu .i ku'i le pagbu na pu cenba ba " &
          "le prula'i nu pixra",
    ],
    Message.LineSearched: [
      Language.English: "Each cell searches the whole list of colours, where an index names its " &
          "own.",
      Language.Lojban: "ro kurfa cu sisku fi le mulno liste be lo se skari .i ku'i pa namcu ka'e " &
          "sinxa le se skari be le kurfa",
    ],
    Message.LineUnread: [
      Language.English: "The code counts the cells of each brightness in every frame, also while " &
          "that chart is closed.",
      Language.Lojban: "le samselpla cu kancu lo kurfa pe ro ni carmi ca ro nu pixra .i ji'a " &
          "la'e di'u fasnu ca lo nu le cartu cu ganlo",
    ],
    Message.LineClocked: [
      Language.English: "The code reads the clock beside each row, where one reading times them " &
          "all.",
      Language.Lojban: "ro linji zo'u le samselpla cu tcidu le junla .i ku'i pa nu tcidu cu " &
          "banzu ro linji",
    ],
    Message.LineBursting: [
      Language.English: "Each move of the slider draws at once, where one drawing in each frame " &
          "is enough. Move the slider to see it.",
      Language.Lojban: "ro nu muvgau le batke cu rinka pa nu kanji le se skari .i ku'i pa nu " &
          "kanji ca ro nu pixra cu banzu .i ko muvgau le batke tezu'e lo nu viska la'e di'u",
    ],
    Message.LineHoarded: [
      Language.English: "The code keeps old states that nobody reads, and memory fills with them.",
      Language.Lojban: "le samselpla cu ralte lo purci tcini poi no da tcidu ke'a .i le " &
          "datnyvaugunma cu culno le tcini",
    ],
    Message.LineLaidOut: [
      Language.English: "The page writes a size and reads it back at once, so the browser lays " &
          "out the page each time.",
      Language.Lojban: "le papri cu ciska pa nilbra gi'e ba zi tcidu ri .i se ki'u bo le samtci " &
          "cu za'u re'u cuxna le stuzi be ro dacti pe le papri",
    ],
    Message.LineRebuilt: [
      Language.English: "The page builds each line of this list again in every frame, where the " &
          "old line could stay.",
      Language.Lojban: "le papri cu za'u re'u zbasu ro linji pe le vi liste ca ro nu pixra .i " &
          "ku'i le purci linji ka'e stali",
    ],
    Message.LineBlurred: [
      Language.English: "The browser blurs the whole picture in each frame, and then hides the " &
          "blur.",
      Language.Lojban: "le samtci cu tolkligau le mulno pixra ca ro nu pixra gi'e ba bo mipri le " &
          "jalge",
    ],
    Message.LineReadBack: [
      Language.English: "The page reads its own picture back from the browser in each frame.",
      Language.Lojban: "le papri cu tcidu le pixra pe vo'a le samtci ca ro nu pixra",
    ],
    Message.NameTurn: [
      Language.English: "Turn the colours",
      Language.Lojban: "cargau lo se skari",
    ],
    Message.NamePause: [
      Language.English: "Pause",
      Language.Lojban: "sisti",
    ],
    Message.NamePlay: [
      Language.English: "Play",
      Language.Lojban: "muvgau",
    ],
    Message.NameMotion: [
      Language.English: "Motion",
      Language.Lojban: "nu muvdu",
    ],
    Message.NameUndo: [
      Language.English: "Undo",
      Language.Lojban: "xruti",
    ],
    Message.NameRedo: [
      Language.English: "Redo",
      Language.Lojban: "krefu",
    ],
    Message.NamePoster: [
      Language.English: "Save large picture",
      Language.Lojban: "ralte pa barda pixra",
    ],
    Message.LinePosterDrawn: [
      Language.English: "The page draws the large picture now.",
      Language.Lojban: "le papri ca'o zbasu le barda pixra",
    ],
    Message.LinePosterFailed: [
      Language.English: "This browser cannot save the large picture.",
      Language.Lojban: "le vi samtci cu na ka'e ralte le barda pixra",
    ],
    Message.LineFileAsked: [
      Language.English: "Confirm the file to save it.",
      Language.Lojban: "ko zanru le datnyvei tezu'e lo nu ralte ri",
    ],
    Message.LineFileCrowded: [
      Language.English: "Too many files. Try again in a moment.",
      Language.Lojban: "du'e datnyvei .i ko za'u re'u troci ba zi",
    ],
    Message.LineFileFailed: [
      Language.English: "This browser cannot save the file.",
      Language.Lojban: "le vi samtci cu na ka'e ralte le datnyvei",
    ],
    Message.NameLine: [
      Language.English: "Type what to do",
      Language.Lojban: "ko ciska lo te minde",
    ],
    Message.ExampleLine: [  # Whole of it is one line that page takes.
      Language.English: "plant blur",
      Language.Lojban: "punji tolkli",
    ],
    Message.NameVoice: [
      Language.English: "Speak",
      Language.Lojban: "tavla",
    ],
    Message.NameVoiceStop: [
      Language.English: "Stop listening",
      Language.Lojban: "ko co'u tirna",
    ],
    Message.LineVoiceFailed: [
      Language.English: "This page cannot hear you. Type the same words.",
      Language.Lojban: "le papri cu na ka'e tirna .i ko ciska lo mintu valsi",
    ],
    Message.HeadSettings: [
      Language.English: "Settings file",
      Language.Lojban: "datnyvei be lo se cuxna",
    ],
    Message.LineSettings: [
      Language.English: "This text holds your settings and the keys of the page. Change it, and " &
          "the page follows.",
      Language.Lojban: "le vi lerpoi cu vasru lo do se cuxna .e lo batke be le papri .i ko galfi " &
          "le lerpoi tezu'e lo nu le papri cu mapti le lerpoi",
    ],
    Message.NameSettingsSave: [
      Language.English: "Save the file",
      Language.Lojban: "ralte le datnyvei",
    ],
    Message.NameSettingsOpen: [
      Language.English: "Open a file",
      Language.Lojban: "tcidu lo datnyvei",
    ],
    Message.NameSettingsReset: [
      Language.English: "Start over",
      Language.Lojban: "krefu lo krasi",
    ],
    Message.NameSettingsBefore: [
      Language.English: "Bring my text back",
      Language.Lojban: "pilno le purci lerpoi",
    ],
    Message.LineSettingsForeign: [
      Language.English: "That file holds no settings of this page.",
      Language.Lojban: "le datnyvei cu vasru no se cuxna",
    ],
    Message.LineKeyUnknown: [
      Language.English: "No key has this name. Write it as P, Comma or Ctrl+Shift+K.",
      Language.Lojban: "no batke cu se cmene le valsi .i mu'a zoi gy. Ctrl+Shift+K .gy.",
    ],
    Message.LineFileUnread: [
      Language.English: "Nobody can read that file.",
      Language.Lojban: "no da ka'e tcidu le datnyvei",
    ],
    Message.LineDialogAbsent: [
      Language.English: "No dialog opens here. Name the file as the program starts.",
      Language.Lojban: "na ka'e cuxna pa datnyvei ne'i le vi samtci .i ko cusku le cmene be le " &
          "datnyvei ca lo nu le samtci co'a gunka",
    ],
    Message.HeadViews: [
      Language.English: "Kept views",
      Language.Lojban: "se ralte se catlu",
    ],
    Message.LineViews: [
      Language.English: "Keep the picture with its colours and its faults, and come back to it.",
      Language.Lojban: "ko ralte le pixra .e lo se skari be ri .e lo cfila be le pixra tezu'e lo " &
          "nu do za'u re'u catlu",
    ],
    Message.NameViewKeep: [
      Language.English: "Keep this view",
      Language.Lojban: "ralte le vi se catlu",
    ],
    Message.NameViewRemove: [
      Language.English: "Remove",
      Language.Lojban: "vimcu",
    ],
    Message.NameViewBefore: [
      Language.English: "Bring the views back",
      Language.Lojban: "pilno le purci se catlu",
    ],
    Message.NameViewsSave: [
      Language.English: "Save the views",
      Language.Lojban: "ralte le datnyvei be lo se catlu",
    ],
    Message.NameViewsOpen: [
      Language.English: "Open views",
      Language.Lojban: "tcidu lo datnyvei be lo se catlu",
    ],
    Message.NameViewsOut: [
      Language.English: "Take the views of the file out",
      Language.Lojban: "vimcu le se catlu pe le datnyvei",
    ],
    Message.NameViewsBroken: [
      Language.English: "Remove broken views",
      Language.Lojban: "vimcu lo spofu se catlu",
    ],
    Message.LineViewKept: [
      Language.English: "The page keeps this view now.",
      Language.Lojban: "le papri ca ralte le vi se catlu",
    ],
    Message.LineViewHeld: [
      Language.English: "The page keeps this view already.",
      Language.Lojban: "le papri ca'o ralte le vi se catlu",
    ],
    Message.LineViewsForeign: [
      Language.English: "That file holds no views of this page.",
      Language.Lojban: "le datnyvei cu vasru no se catlu",
    ],
    Message.LineViewsJoined: [
      Language.English: "The page keeps the views of that file now.",
      Language.Lojban: "le papri ca ralte le se catlu pe le datnyvei",
    ],
    Message.LineViewsPassed: [
      Language.English: "The page passes over these lines of the file:",
      Language.Lojban: "le papri na tcidu le vi linji pe le datnyvei",
    ],
    Message.LineViewNode: [
      Language.English: "This is no view, as (view view_… lace 0.25 copied).",
      Language.Lojban: "ti na se catlu",
    ],
    Message.LineViewIdentifier: [
      Language.English: "The identifier of this view is broken. It opens with view_.",
      Language.Lojban: "le tcita be le vi se catlu cu spofu",
    ],
    Message.LineViewPicture: [
      Language.English: "No picture of the page has this name.",
      Language.Lojban: "no pixra cu se cmene le vi valsi",
    ],
    Message.LineViewTurn: [
      Language.English: "The turn of the colours goes from 0 to 1.",
      Language.Lojban: "le ni carna cu bilga lo nu nenri li no bi'i li pa",
    ],
    Message.LineViewFault: [
      Language.English: "No fault has this name.",
      Language.Lojban: "no cfila cu se cmene le vi valsi",
    ],
    Message.LineViewTwin: [
      Language.English: "This view stands twice, and the first one counts.",
      Language.Lojban: "le vi se catlu cu mintu lo purci",
    ],
    Message.HeadCensus: [
      Language.English: "Brightness of the picture",
      Language.Lojban: "ni le pixra cu carmi",
    ],
    Message.LineCensus: [
      Language.English: "How many cells have each brightness, from dark to bright, on a log scale.",
      Language.Lojban: "klani be lo kurfa pe ro ni carmi .i le zunle cu manku .i le pritu cu " &
          "carmi .i le ckilu cu dugri",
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
      for other, text_other in words:
        doAssert other >= language or text != text_other or message in MESSAGES_NAMES,
          &"`{message}` should differ in `{language}` and in `{other}`; got `{text}` in both."


func dressed(text: string, is_false: bool): string =
  ## Make words longer for false language, between two marks, or give them as they stand.
  ##   Page that ships holds nothing of it, so script asks for false language when it is built.
  when defined(js) and not IS_FALSE: text
  else:
    if is_false: text.lengthen else: text


func words*(message: Message, language: Language, is_false = IS_FALSE): string =
  ## Give words of message in language.
  LUT_WORDS_BY_MESSAGE[message][language].dressed(is_false)


func nameShown*(language: Language): string = LUT_NAME_BY_LANGUAGE[language].dressed(IS_FALSE)
  ## Give name of language in itself.


func numberShown*(language: Language, value: float): string =
  ## Write number with one decimal, as reader of language writes it.
  case language
  of Language.English: value.formatFloat(ffDecimal, 1)
  of Language.Lojban: value.formatFloat(ffDecimal, 1)


func percentShown*(language: Language, share: float): string =
  ## Write share as percent without its sign, with decimal only where it holds one.
  let percent = 100 * share
  if percent == round(percent): $int(percent) else: language.numberShown(percent)


func countShown*(language: Language, count: int): string =
  ## Write whole number, in groups of three digits as reader of language writes them.
  case language
  of Language.English: insertSep($count, ',')
  of Language.Lojban: insertSep($count, ',')


func markShown*(language: Language, milliseconds: float): string =
  ## Write time of mark, with no decimal from 100 ms on, since its label has little room.
  if milliseconds < 100: language.numberShown(milliseconds)
  else: language.countShown(int(milliseconds))


func millisecondsShown*(language: Language, milliseconds: float): string =
  ## Say time in milliseconds.
  dressed(&"{language.numberShown(milliseconds)}{SPACE_UNIT}ms", IS_FALSE)


func imageShown*(language: Language, side: int): string =
  ## Say what square picture file holds: its format, and pixels along its sides.
  let counted = language.countShown(side)
  case language
  of Language.English: dressed(&"PNG of {counted} by {counted} pixels", IS_FALSE)
  of Language.Lojban: dressed(&"PNG · mokca: {counted} × {counted}", IS_FALSE)


func fileShown*(language: Language, name: Message): string =
  ## Name picture file that person saves, after what it shows.
  name.words(language) & ".png"


func givenShown*(language: Language, file: string): string =
  ## Say that browser took file, which is as far as page can see it go.
  case language
  of Language.English: dressed(&"Your browser has {file}.", IS_FALSE)
  of Language.Lojban: dressed(&"se ralte datnyvei: {file}", IS_FALSE)


func problemShown*(language: Language, line: int, words: string): string =
  ## Say what is wrong with line of text that person keeps; words come in same language.
  case language
  of Language.English: dressed(&"Line {line}: {words}", IS_FALSE)
  of Language.Lojban: dressed(&"{line}moi linji: {words}", IS_FALSE)


func keyShown*(language: Language, chord, words: string): string =
  ## Say why key of settings file can never act; words come in same language.
  case language
  of Language.English: dressed(&"Key {chord}: {words}", IS_FALSE)
  of Language.Lojban: dressed(&"batke zoi gy. {chord} .gy.: {words}", IS_FALSE)


func idleShown*(language: Language, name: string): string =
  ## Say that button, by words that it shows, has nothing to do now.
  case language
  of Language.English: dressed(&"“{name}” has nothing to do now.", IS_FALSE)
  of Language.Lojban: dressed(&"na cumki: {name}", IS_FALSE)


func pressShown*(language: Language, name: string): string =
  ## Ask person to press button themselves, by words that it shows.
  case language
  of Language.English:
    dressed(&"Press “{name}” yourself. A browser lists your files only then.", IS_FALSE)
  of Language.Lojban: dressed(&"ko danre: {name}", IS_FALSE)


func viewShown*(
  language: Language; place: int; work: Work.Attractor..Work.Lace; turn: float; faults: int
): string =
  ## Name view by its place in list, its picture, turn of its colours, and how many faults it holds.
  let
    picture = LUT_NAME_BY_WORK[work].words(language, is_false = false)
    colours = language.percentShown(turn)
  case language
  of Language.English:
    let counted =
      case faults
      of 0: ""
      of 1: ", 1 fault"
      else: &", {language.countShown(faults)} faults"
    dressed(&"View {place}: {picture}, colours at {colours}%{counted}", IS_FALSE)
  of Language.Lojban:
    let counted = language.countShown(faults)
    dressed(&"{place}moi se catlu: {picture} · skari: {colours}% · cfila: {counted}", IS_FALSE)


func removalShown*(language: Language, place: int): string =
  ## Name act that removes view, for person who hears page and sees no row beside it.
  case language
  of Language.English: dressed(&"Remove view {place}", IS_FALSE)
  of Language.Lojban: dressed(&"vimcu le {place}moi se catlu", IS_FALSE)


func choicesShown*(language: Language, name: string, choices: openArray[string]): string =
  ## Name setting and what it takes, or question and what answers it.
  let listed = choices.join(", ")
  case language
  of Language.English: dressed(&"{name}: {listed}", IS_FALSE)
  of Language.Lojban: dressed(&"{name}: {listed}", IS_FALSE)


func offerShown*(language: Language, name: string): string =
  ## Ask whether person who steps takes setting or button that they stand on.
  case language
  of Language.English: dressed(&"{name}?", IS_FALSE)
  of Language.Lojban: dressed(&"se cuxna: {name}", IS_FALSE)


func whichShown*(language: Language, names: openArray[string]): string =
  ## Ask which of several settings person means, and name first few of them.
  let
    listed = names[0..<min(names.len, NAMES_ASKED)].join(", ")
    rest = (if names.len > NAMES_ASKED: " …" else: "")
  case language
  of Language.English: dressed(&"Which one: {listed}{rest}?", IS_FALSE)
  of Language.Lojban: dressed(&"lo mo: {listed}{rest}", IS_FALSE)


func answerShown*(words: string): string = words.dressed(IS_FALSE)
  ## Give answer of tailor, which holds its words in each language itself.


func budgetShown*(language: Language, budget: float): string =
  ## Name time of code of page, and say how long it may take.
  let time = &"{language.numberShown(budget)}{SPACE_UNIT}ms"
  case language
  of Language.English: dressed(&"Code, {time} at most", IS_FALSE)
  of Language.Lojban: dressed(&"samselpla · jimte: {time}", IS_FALSE)


func axisShown*(language: Language, milliseconds: float): string =
  ## Say what curve shows, and how far its axis goes.
  let time = &"{int(milliseconds)}{SPACE_UNIT}ms"
  case language
  of Language.English: dressed(&"% of frames under each time, to {time}", IS_FALSE)
  of Language.Lojban: dressed(&"% · nu mleca ro temci · jimte: {time}", IS_FALSE)


func slowShown*(language: Language, milliseconds: float, frames: int): string =
  ## Say what slowest frame of each hundred takes, and how many frames say so.
  let
    time = &"{language.numberShown(milliseconds)}{SPACE_UNIT}ms"
    counted = language.countShown(frames)
  case language
  of Language.English:
    let noun = (if frames == 1: "frame" else: "frames")
    dressed(&"1 in 100 takes {time}, of {counted} {noun}", IS_FALSE)
  of Language.Lojban:
    dressed(&"pa fi'u panono: {time} · nu pixra: {counted}", IS_FALSE)


func spanShown*(language: Language, frames: int): string =
  ## Say which frames bars and rows cover, since curve covers more.
  let counted = language.countShown(frames)
  case language
  of Language.English:
    dressed(if frames == 1: "last frame" else: &"last {counted} frames", IS_FALSE)
  of Language.Lojban: dressed(&"romoi nu pixra: {counted}", IS_FALSE)


func fewShown*(language: Language, frames: int): string =
  ## Say how many frames curve holds, where they are too few to speak of one in hundred.
  let counted = language.countShown(frames)
  case language
  of Language.English:
    dressed(if frames == 1: "1 frame so far" else: &"{counted} frames so far", IS_FALSE)
  of Language.Lojban: dressed(&"nu pixra: {counted}", IS_FALSE)


func plantedShown*(language: Language, faults: int): string =
  ## Say how many faults stand in frame, and what lean one does.
  let counted = language.countShown(faults)
  case language
  of Language.English:
    dressed(
      case faults
      of 0: "None. The frame does each piece of its work once."
      of 1: "1 fault in each frame."
      else: &"{counted} faults in each frame. Together they can cost more than their sum.",
      IS_FALSE,
    )
  of Language.Lojban:
    dressed(
      case faults
      of 0: "no cfila .i le samselpla cu pa roi zukte ro pagbu be le se gunka"
      of 1: &"cfila ca ro nu pixra: {counted}"
      else:
        &"cfila ca ro nu pixra: {counted} .i le mulno temci ka'e zmadu le sumji be lo temci " &
          "be ro cfila",
      IS_FALSE,
    )


func windowShown*(
  language: Language; work: Work.Attractor..Work.Lace; faults: int; milliseconds: Option[float]
): string =
  ## Say in title of window which picture it shows, its faults, and what each frame costs.
  ##   Paused window gives no time, since it draws no frame.
  let
    picture = LUT_NAME_BY_WORK[work].words(language, is_false = false)
    time = language.numberShown(milliseconds.get(0)) & SPACE_UNIT & "ms"
  case language
  of Language.English:
    let
      counted =
        case faults
        of 0: ""
        of 1: ", 1 fault"
        else: &", {language.countShown(faults)} faults"
      timed = (if milliseconds.isSome: &": {time} in each frame" else: "")
    dressed(&"{picture}{counted}{timed}", IS_FALSE)
  of Language.Lojban:
    let timed = (if milliseconds.isSome: &" · pa nu pixra: {time}" else: "")
    dressed(&"{picture} · cfila: {language.countShown(faults)}{timed}", IS_FALSE)


func figuresShown*(language: Language; slowest, code, interval: float): string =
  ## Say time of slowest frame, then both medians, for person who hears page.
  let
    time_slowest = &"{language.numberShown(slowest)}{SPACE_UNIT}ms"
    time_code = language.numberShown(code)
    whole = &"{language.numberShown(interval)}{SPACE_UNIT}ms"
  case language
  of Language.English:
    dressed(
      &"Slowest frame takes {time_slowest}. Code takes {time_code} of {whole} in one frame.",
      IS_FALSE,
    )
  of Language.Lojban:
    dressed(
      &"snorai nu pixra: {time_slowest} · samselpla: {time_code}{SPACE_UNIT}ms · " &
        &"pa nu pixra: {whole}",
      IS_FALSE,
    )


func splitShown*(
  language: Language; parts: openArray[tuple[name: string, milliseconds: float]]; whole: float
): string =
  ## Say what each part of frame takes, for person who hears bar.
  var text = &"{language.numberShown(whole)}{SPACE_UNIT}ms"
  for i, part in parts:
    let time = language.numberShown(part.milliseconds)
    case language
    of Language.English: text.add (if i == 0: ": " else: ", ") & &"{part.name} {time}"
    of Language.Lojban: text.add &" · {part.name}: {time}"
  dressed(text, IS_FALSE)


func bytesShown(language: Language, bytes: int): string =
  ## Write count of bytes with its unit, in thousands or millions where it reaches them.
  if bytes < 1_000: &"{bytes}{SPACE_UNIT}B"
  elif bytes < 1_000_000: &"{language.numberShown(bytes / 1_000)}{SPACE_UNIT}kB"
  else: &"{language.numberShown(bytes / 1_000_000)}{SPACE_UNIT}MB"


func runsShown*(language: Language, count: int): string =
  ## Say how often stage ran in one frame.
  let counted = language.countShown(count)
  case language
  of Language.English: dressed(if count == 1: "1 run" else: &"{counted} runs", IS_FALSE)
  of Language.Lojban: dressed(&"nu gunka: {counted}", IS_FALSE)


func copiesShown*(language: Language; count, bytes: int): string =
  ## Say how many values stage copied, and how much they hold.
  let (counted, size) = (language.countShown(count), language.bytesShown(bytes))
  case language
  of Language.English:
    dressed(if count == 1: &"1 copy, {size}" else: &"{counted} copies, {size}", IS_FALSE)
  of Language.Lojban: dressed(&"fukpi: {counted} ({size})", IS_FALSE)


func arraysShown*(language: Language; count, bytes: int): string =
  ## Say how many arrays stage built, and how much they hold.
  let (counted, size) = (language.countShown(count), language.bytesShown(bytes))
  case language
  of Language.English:
    dressed(if count == 1: &"1 new array, {size}" else: &"{counted} new arrays, {size}", IS_FALSE)
  of Language.Lojban: dressed(&"cnino datnyvau: {counted} ({size})", IS_FALSE)


func elementsShown*(language: Language, count: int): string =
  ## Say how many elements of page stage made.
  let counted = language.countShown(count)
  case language
  of Language.English:
    dressed(if count == 1: "1 new element" else: &"{counted} new elements", IS_FALSE)
  of Language.Lojban: dressed(&"cnino papri dacti: {counted}", IS_FALSE)


func sizesShown*(language: Language, count: int): string =
  ## Say how many sizes stage read, each of which can make browser lay page out.
  let counted = language.countShown(count)
  case language
  of Language.English:
    dressed(if count == 1: "1 size read" else: &"{counted} sizes read", IS_FALSE)
  of Language.Lojban: dressed(&"se tcidu nilbra: {counted}", IS_FALSE)
