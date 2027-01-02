## Hold each word that module shows, by message and language, and words that lines read by.
##   Page takes same table, so name that person sees also works as input.
##   Message that holds value is routine, which gives whole sentence for each language.
##     It fills array of languages, so compiler refuses language that it leaves out (XIII.3).
##   Lojban here is choice of model, and no skilled reader has checked it.
##     Grammar of `ricysoho` read each whole text on 2026-12-28, which shows form and not sense.
##   Number stands in digits in both languages, since lines take digits in both.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strformat, strutils]

import ./places


type  #  Define languages and messages.
  Language* {.pure.} = enum  ## Define languages that pages show, each by its tag of BCP 47.
    English = "en"
    Lojban = "jbo"

  Words* = array[Language, string]  ## Define words of one message in each language.

  Message* {.pure.} = enum  ## Define each message that holds no value.
    # What dialogue answers.
    NothingToUndo, NothingToRedo, Undone, Redone, NothingHere, NothingToTake, LineNeedsPlaces,
    LineGoesOn, WordsMissing, GiveDirection, SayParameter, SayWhich, SayYes, SayAgain, OneAction,
    ParameterUnfit,
    NumberUnfit, PlaceNumber,
    # What file lacks.
    CommentOpen, CommentLong, WordBare, ListClosed, ListOpen, LiteralOpen, NodeEmpty, NodeNested,
    DirectionUnfit, AmountUnfit, StepInFile, KeyUnfit, EditionNewer,
    # What page asks next.
    WhichThing, Where, WhichWay, HowMuch, WhatWords, FromWhere, ThenWhere, Ready,
    # What buttons do.
    Here, Leave, Finish, Back, Undo, Redo, Speak, StopSpeaking,
    # What boards of letters hold.
    BoardSmall, BoardCapitals, BoardSigns


const  #  Hold words of each message, in order of `Message`.
  LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
    Message.NothingToUndo: ["Nothing to undo.", "no da ka'e se xruti"],
    Message.NothingToRedo: ["Nothing to do again.", "no da ka'e se krefu"],
    Message.Undone: ["Undone.", "ba'o xruti"],
    Message.Redone: ["Done again.", "ba'o krefu"],
    Message.NothingHere: ["Nothing stands here.", "no da zvati"],
    Message.NothingToTake: ["Nothing to take stands there.", "no da se cuxna"],
    Message.LineNeedsPlaces: ["A line needs two places.", "lo linji cu nitcu re stuzi"],
    Message.LineGoesOn: ["Now choose where the line goes.", "ko cuxna lo stuzi be lo linji"],
    Message.WordsMissing: ["This takes words, and got none.", "lo minde cu nitcu lo valsi"],
    Message.GiveDirection: ["Give a direction: left, right, up or down.", "ko cuxna lo farna"],
    Message.SayParameter: ["Say what the action still wants.", "ko cusku lo se nitcu"],
    Message.SayWhich: ["Several fit. Choose one.", "so'o da mapti .i ko cuxna"],
    Message.SayYes: ["Is this what you mean? Say yes or no.", "xu go'i .i ko spuda"],
    Message.SayAgain: ["Say that again.", "ko za'u re'u cusku"],
    Message.OneAction: ["Say one action at a time.", "ko cusku pa minde"],
    Message.ParameterUnfit: ["This action takes no such parameter.", "lo pagbu na mapti"],
    Message.NumberUnfit: ["This action takes no number.", "lo namcu na mapti"],
    Message.PlaceNumber:
      ["A place takes digits from 1 to 9, as 45.", "ko cusku lo judri mu'u li 45"],
    Message.CommentOpen: ["This comment has no closing `#`.", "lo pinka cu claxu lo fanmo"],
    Message.CommentLong: [
      "This comment ends on a later line, and hides what stands between.",
      "lo pinka cu mipri lo liste"
    ],
    Message.WordBare: [
      "This stands in no brackets, so it counts for nothing. A comment takes a `#` at each end.",
      "lo valsi cu claxu lo smuni .i lo pinka cu nitcu re sinxa"
    ],
    Message.ListClosed: ["This `)` closes nothing.", "lo fanmo cu claxu lo krasi"],
    Message.ListOpen: ["This `(` has no `)`.", "lo krasi cu claxu lo fanmo"],
    Message.LiteralOpen: ["This text has no closing `\"`.", "lo lerpoi cu claxu lo fanmo"],
    Message.NodeEmpty: ["This node is empty.", "lo selci'a cu kunti"],
    Message.NodeNested: ["An action takes no list.", "lo liste na mapti"],
    Message.DirectionUnfit: ["A direction is left, right, up or down.", "ko cusku lo farna"],
    Message.AmountUnfit: ["An amount is a number, as 2.5.", "ko cusku lo namcu mu'u li 2 pi 5"],
    Message.StepInFile: ["A file holds values, and no steps or buttons.", "ko ciska lo vamji"],
    Message.KeyUnfit:
      [
        "A key takes its name in marks, and one action or signal.",
        "lo batke cu nitcu lo cmene .e lo minde"
      ],
    Message.EditionNewer: [
      "A newer edition wrote this file, so some of it may mean nothing here.",
      "lo vreji cu cnino .i su'o da na se jimpe mi"
    ],
    Message.WhichThing: ["which thing?", "ma"],
    Message.Where: ["where?", "bu'u ma"],
    Message.WhichWay: ["which way?", "fa'a ma"],
    Message.HowMuch: ["how much?", "xo"],
    Message.WhatWords: ["what words?", "valsi ma"],
    Message.FromWhere: ["from where?", "co'a ma"],
    Message.ThenWhere: ["and then where?", "ba ma"],
    Message.Ready: ["ready", "bredi"],
    Message.Here: ["Here", "bu'u ti"],
    Message.Leave: ["Leave", "cliva"],
    Message.Finish: ["Done", "mulno"],
    Message.Back: ["Letter back", "vimcu lerfu"],
    Message.Undo: ["Undo", "xruti"],
    Message.Redo: ["Redo", "krefu"],
    Message.Speak: ["Speak", "tavla"],
    Message.StopSpeaking: ["Stop listening", "tirna sisti"],
    Message.BoardSmall: ["Small letters", "cmalu lerfu"],
    Message.BoardCapitals: ["Capitals", "barda lerfu"],
    Message.BoardSigns: ["Digits and signs", "namcu ja sinxa lerfu"],
  ]
  LUT_NAME_BY_DIRECTION*: array[Direction, Words] = [
    Direction.Left: ["left", "zunle"],
    Direction.Right: ["right", "pritu"],
    Direction.Up: ["up", "gapru"],
    Direction.Down: ["down", "cnita"],
  ]
  LUT_NAME_BY_LANGUAGE*: array[Language, string] = ["English", "la .lojban."]
    ## Hold name of each language in itself.

static:
  for message, words in LUT_WORDS_BY_MESSAGE:
    for language, text in words:
      doAssert text.len > 0, &"Message holds words; got none for `{message}` in `{language}`."


func words*(message: Message): Words = LUT_WORDS_BY_MESSAGE[message]
  ## Read words of message in each language.


func inLojban*(amount: string): string =
  ## Write text of amount as number of lojban: `-2.5` is `ni'u 2 pi 5`, and `3E8` is `8 gei 3`.
  ##   Power stands first (CLL 18.104).
  let halves = amount.multiReplace(("-", "ni'u "), (".", " pi ")).split('E')
  if halves.len == 1: halves[0] else: halves[1] & " gei " & halves[0]


func amountUnfit*(low, high: string, step = ""): Words =
  ## Say between which amounts action takes one, and how far apart they are, where that is not 1.
  let (first, last) = (low.inLojban, high.inLojban)
  if step.len == 0: [&"This goes from {low} to {high}.", &"ko cuxna li {first} bi'o li {last}"]
  else:
    [&"This goes from {low} to {high}, in steps of {step}.",
        &"ko cuxna li {first} bi'o li {last} .i lo se jmina cu du li {step.inLojban}"]


func lettersUnfit*(most: int): Words =
  ## Say how many letters action takes.
  let letters = if most == 1: "1 letter" else: &"{most} letters"
  [&"This takes at most {letters}.", &"lo lerpoi cu vasru su'e {most} lerfu"]


func valueUnfit*(values: openArray[Words]): Words =
  ## List values that action takes.
  let
    english = values.mapIt(it[Language.English]).join(", ")
    lojban = values.mapIt("lo " & it[Language.Lojban]).join(" .a ")
  [&"This takes one of these: {english}.", &"ko cuxna {lojban}"]


func keyTwice*(chord: string): Words =
  ## Name chord that two keys of file stand on.
  [&"`{chord}` stands on two keys, and the first one counts.",
      &"zoi gy. {chord} .gy. cu minde re da .i lo pa moi cu se pilno"]


func keyUnknown*(chord, near: string): Words =
  ## Name chord by which no key goes, and near one that some key has; empty one is left out.
  let (english, lojban) =
    if near.len == 0: ("", "") else: (&" Write `{near}`.", &" .i ko ciska zoi gy. {near} .gy.")
  [&"No key goes by the name `{chord}`.{english}",
      &"no da batke gi'e se cmene zoi gy. {chord} .gy.{lojban}"]


func settingTwice*(name: string): Words =
  ## Name setting that file gives more than once.
  [&"`{name}` stands more than once, and this one counts.",
      &"zoi gy. {name} .gy. cu se ciska za'u re'u .i ti po'o cu se pilno"]


func wordUnknown*(word: string): Words =
  ## Name word that nothing here reads.
  [&"I know no “{word}” here.", &"mi na jimpe zoi gy. {word} .gy."]


func actionUnknown*(name: string): Words =
  ## Name action that program lacks.
  [&"No action is called `{name}`.", &"no da se cmene zoi gy. {name} .gy."]


func thingUnknown*(name: string): Words =
  ## Name thing that does not stand there.
  [&"No `{name}` stands here.", &"no da poi zvati cu se cmene zoi gy. {name} .gy."]


func roomMissing*(name: string): Words =
  ## Say that nothing fits beside thing.
  [&"There is no room on that side of the {name}.", "lo canlu cu dukse lo ka cmalu"]


func parametersUnfit*(needed, given: int): Words =
  ## Count parameters that action takes, and those that it got.
  let parameters = if needed == 1: "1 parameter" else: &"{needed} parameters"
  [&"This action takes {parameters}; got {given}.",
      &"lo minde cu nitcu {needed} pagbu .i do dunda {given} pagbu"]


func nodeOutside*(root: string): Words =
  ## Say that part of file stands where no program reads it.
  [&"This stands outside the list of `{root}`.",
      &"lo lerpoi cu na nenri lo liste be zoi gy. {root} .gy."]


func rootMissing*(root: string): Words =
  ## Name list that file has to open with.
  [&"No `({root} ...)` stands here.", &"lo vreji cu claxu lo liste be zoi gy. {root} .gy."]
