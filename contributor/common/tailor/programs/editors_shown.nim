## Hold each word that page of editor alone shows, by message and language.
##   Names of settings and values stand in `editors.nim`, answers of dialogue in `words.nim`, and
##       words that both pages show in `frames_shown.nim`.
##   Names of topics follow from table of words (`wordings.nim`), so none stands here.
##   Lojban here is choice of model, and no skilled reader has checked it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strformat, strutils]

import ../src/tailor

import ./frames_shown


type  #  Define messages and commands of page.
  Shown* {.pure.} = enum  ## Define each message of page that holds no value.
    # Tabs and menu.
    Title, Brand, ViewEditor, ViewProject, Search, Menu, NothingFound, Less, More,
    # Pane of text, ways to turn on, and grid.
    AboutText, HelpEyes, HelpSwipes, HelpButton, Listening, FollowsFile, FirstAgain, AboutWays,
    # Side of project.
    AboutTags, UseProposed, IsProposed, LeaveOut, KeepTopic, AddSetting, WhichSetting, NewSettings,
    OldSettings, HowDescribed, ItsTags, ItsPlaces, AddToMenu, ShowInMenu, SameAsText, PlacesLabel,
    ReadsWhole, AloneThere, NoTopicHolds, FirstTopics, ProposedTaken,
    # Reasons of topics.
    ReasonAlone, ReasonEmpty, ReasonHeld, ReasonSorts, ReasonWhole

  CommandPage* {.pure.} = enum  ## Define what line can ask of page itself, past settings.
    Undo, Redo, StartOver, Listen, Quiet, Eyes, Swipes, OneButton, Save, Editor, Text, Project,
    Ways, Lojban, English


const  #  Hold words of page.
  LUT_WORDS_BY_SHOWN: array[Shown, Words] = [
    Shown.Title: ["Editor settings proof", "ciska tutci cuxna cipra"],
    Shown.Brand: ["Editor settings", "ciska tutci cuxna"],
    Shown.ViewEditor: ["Editor", "cuxna"],
    Shown.ViewProject: ["Developer", "finti"],
    Shown.Search: ["Search", "sisku"],
    Shown.Menu: ["Settings, by topic", "cuxna be fi lo klesi"],
    Shown.NothingFound: ["Nothing found", "no da se facki"],
    Shown.Less: ["Less", "jdika"],
    Shown.More: ["More", "zenba"],
    Shown.AboutText: [
      "Every setting as text. Write here, and the page follows. A change made elsewhere rewrites " &
          "one value here, and your comments stay. A key line gives a key to a change.",
      "ro cuxna cu lerpoi .i ko ciska .i le papri cu se galfi .i ro pinka cu stali"
    ],
    Shown.HelpEyes: [
      "Your pointer stands in for your eyes, and pressing it does nothing. Look at a row, then " &
          "press Space, or an arrow for less and more. With eyes alone, rest one second on a row.",
      "lo degji cu basti lo kanla .i ko catlu lo linji gi'e danre zoi gy. Space .gy."
    ],
    Shown.HelpSwipes: [
      "Swipe over the text. Down and up choose the setting, and left and right step its value. " &
          "A tap flips it, or opens the letters. A long press leaves them.",
      "ko sakli lo lerpoi .i lo nu cnita sakli cu cuxna .i lo nu tikpa cu galfi"
    ],
    Shown.HelpButton: [
      "A frame walks through the topics by itself. Press Space, or anywhere, when it stands on " &
          "what you want. It then walks through what stands inside.",
      "lo greku cu muvdu .i ko danre ca lo nu lo greku cu zvati lo se djica"
    ],
    Shown.Listening: [
      "Listening. Say “hide the glosses”, or “size”, then “thirty”.",
      "ca'o tirna .i ko cusku lo glico valsi"
    ],
    Shown.FollowsFile: ["The page follows the text.", "le papri cu mapti lo lerpoi"],
    Shown.FirstAgain: [
      "Every setting is back at its start. Undo brings yours back.",
      "ro cuxna cu krefu lo krasi .i lo nu xruti cu dunda lo do cuxna"
    ],
    Shown.AboutWays: [
      "Each way of input has to reach each setting. Fill the grid by using the page.",
      "ro tadji cu mapti ro cuxna .i ko pilno le papri"
    ],
    Shown.AboutTags: [
      "Describe a setting in plain words, and its tags follow. Most paths of tags sort nothing, " &
          "so the work is to leave out.",
      "ko skicu lo cuxna .i lo tcita cu se zbasu .i lo nu vimcu lo klesi cu vajni"
    ],
    Shown.UseProposed: ["Use the topics that the tags propose", "ko pilno lo se stidi klesi"],
    Shown.IsProposed: ["These are the topics that the tags propose", "ti se stidi"],
    Shown.LeaveOut: ["Leave out", "vimcu"],
    Shown.KeepTopic: ["Keep", "ralte"],
    Shown.AddSetting: ["Add a setting", "jmina lo cuxna"],
    Shown.WhichSetting: ["Which one?", "lo mo cuxna"],
    Shown.NewSettings: ["New", "cnino"],
    Shown.OldSettings: ["One more description of", "lo drata velski"],
    Shown.HowDescribed: ["How would a person describe it?", "lo prenu cu skicu ma"],
    Shown.ItsTags: ["Its tags, and in outline the broader words that they bring", "lo tcita"],
    Shown.ItsPlaces: ["Where it will stand", "lo ba stuzi"],
    Shown.AddToMenu: ["Add it to the settings", "jmina"],
    Shown.ShowInMenu: ["Show it there", "ko jarco"],
    Shown.SameAsText: ["The same, as text", "lo mintu lerpoi"],
    Shown.PlacesLabel: ["Topics and descriptions", "lo klesi .e lo velski"],
    Shown.ReadsWhole: ["Every line reads.", "ro linji cu drani"],
    Shown.AloneThere: ["alone there", "sepli"],
    Shown.NoTopicHolds: ["No kept topic holds these tags.", "no klesi cu vasru lo tcita"],
    Shown.FirstTopics: [
      "The topics and descriptions are back at their start.", "lo krasi klesi cu zvati"
    ],
    Shown.ProposedTaken: [
      "The topics are those that the tags propose.", "lo se stidi klesi cu zvati"
    ],
    Shown.ReasonAlone: ["One setting alone, so it sorts nothing.", "pa cuxna po'o cu zvati"],
    Shown.ReasonEmpty: ["No setting has these tags.", "no cuxna cu se tcita"],
    Shown.ReasonHeld: [
      "Its settings already stand in other topics.", "lo cuxna cu zvati lo drata klesi"
    ],
    Shown.ReasonSorts: ["It would sort these.", "lo klesi cu mapti"],
    Shown.ReasonWhole: [
      "It holds all of them, so it tells none apart.", "ro cuxna cu zvati lo klesi"
    ],
  ]
  LUT_NAME_BY_COMMAND: array[CommandPage, Words] = [
    CommandPage.Undo: ["Undo", "xruti"],
    CommandPage.Redo: ["Redo", "krefu"],
    CommandPage.StartOver: ["Start over", "krefu lo krasi"],
    CommandPage.Listen: ["Listen", "tirna"],
    CommandPage.Quiet: ["Stop listening", "tirna sisti"],
    CommandPage.Eyes: ["Eyes", "kanla"],
    CommandPage.Swipes: ["Swipes", "sakli"],
    CommandPage.OneButton: ["One button", "pa batke"],
    CommandPage.Save: ["Save the file", "sorcu lo vreji"],
    CommandPage.Editor: ["Editor", "cuxna"],
    CommandPage.Text: ["As text", "lerpoi"],
    CommandPage.Project: ["Developer", "finti"],
    CommandPage.Ways: ["Ways in", "tadji"],
    CommandPage.Lojban: ["In Lojban", "la .lojban."],
    CommandPage.English: ["In English", "glico bangu"],
  ]
  SYNONYMS = [
    ("go back", CommandPage.Undo), ("quiet", CommandPage.Quiet), ("reset", CommandPage.StartOver),
    ("save", CommandPage.Save), ("settings text", CommandPage.Text), ("smaji", CommandPage.Quiet),
    ("sorcu", CommandPage.Save), ("voksa", CommandPage.Listen),
  ]
    ## List other words by which person names command.

static:
  for shown, words in LUT_WORDS_BY_SHOWN:
    for language, text in words:
      doAssert text.len > 0, &"Message holds words; got none for `{shown}` in `{language}`."


func words*(shown: Shown): Words = LUT_WORDS_BY_SHOWN[shown]
  ## Read words of message in each language.

func words*(command: CommandPage): Words = LUT_NAME_BY_COMMAND[command]
  ## Read name of command in each language.


func toCommand*(line: string): Option[CommandPage] =
  ## Read line that names command, and holds nothing else.
  ##   `English` alone names none, since search finds setting of glosses by it.
  if line.toLanguage == some(Language.Lojban): return some(CommandPage.Lojban)
  let bare = line.bared
  for command in CommandPage:
    for name in command.words:
      if name.bared == bare: return some(command)
  for (text, command) in SYNONYMS:
    if text == bare: return some(command)


func listing(words: openArray[Words], language: Language, joint = ".e"): string =
  ## Write names one after another: apart by commas, and in lojban by its word for "and" or "or".
  let names = words.mapIt((if language == Language.Lojban: "lo " else: "") & it[language])
  names.join(if language == Language.Lojban: " " & joint & " " else: ", ")


func listed*(names: openArray[Words]): Words =
  ## List names of settings.
  for language in Language: result[language] = names.listing(language)


func fittingShown*(names: openArray[Words]): Words =
  ## Name each setting that line fits alike.
  ["Which one: " & names.listing(Language.English) & "?",
      "ko cuxna " & names.listing(Language.Lojban, joint = ".a")]


func takesShown*(about: Described): Words =
  ## Say what setting changes, and which values it takes; row with no help says its name.
  let
    unit = if about.unit.len > 0: " " & about.unit else: ""
    helps = if about.helps.allIt(it.len == 0): about.shown else: about.helps
  case about.kind
  of Kind.Amount:
    let (low, high) = (about.low.toText, about.high.toText)
    [&"{helps[Language.English]}, from {low} to {high}{unit}.",
        &"{helps[Language.Lojban]} .i li {low.inLojban} bi'o li {high.inLojban}"]
  of Kind.Text:
    [&"{helps[Language.English]}, up to {int(about.high)} letters.", helps[Language.Lojban]]
  else: [&"{helps[Language.English]}.", helps[Language.Lojban]]


func topicOpened*(name: Words, count: int): Words =
  ## Count settings that topic holds.
  let settings = if count == 1: "1 setting stands" else: &"{count} settings stand"
  [&"{settings} in {name[Language.English]}.",
      &"{count} cuxna cu zvati la'o gy. {name[Language.Lojban]} .gy."]


func counted(count: int, noun: string): string =
  ## Write count with comma at each thousand, and noun of English in its number.
  let digits = $count
  for i, digit in digits:
    if i > 0 and (digits.len - i) mod 3 == 0: result.add ","
    result.add digit
  if noun.len > 0: result.add " " & noun & (if count == 1: "" else: "s")


func topicsCounted*(topics, places: int): Words =
  ## Count topics that project keeps, and places that settings have in them.
  [&"Kept: {topics.counted(\"topic\")}, {places.counted(\"place\")}",
      &"{topics} klesi .i {places} stuzi"]


func leftCounted*(count: int): Words =
  ## Count topics that project leaves out.
  let reason = if count == 0: "" elif count == 1: ", for a reason" else: ", each for a reason"
  [&"{count} left out{reason}", &"{count} se vimcu klesi"]


func pathsCounted*(paths, settings: int): Words =
  ## Count paths that tags would allow.
  [&"Tags allow {paths.counted(\"path\")} for {settings.counted(\"setting\")}.",
      &"{settings} cuxna cu se tcita .i {paths.counted(\"\")} da cumki"]


func besideShown*(names: openArray[Words]): Words =
  ## Name settings that new one stands beside.
  [&"beside {names.listing(Language.English)}", &"lamji {names.listing(Language.Lojban)}"]


func sameShown*(topic: Words): Words =
  ## Say that topic holds what other one holds.
  [&"The same settings as {topic[Language.English]}.",
      &"mintu .i {topic[Language.Lojban]}"]


func countedShown*(count: int, only: openArray[Words]): Words =
  ## Count settings of widest topic, and name those that stand nowhere else.
  let
    settings = count.counted("setting")
    other = if count == 1: "in another topic too" else: "each in another topic too"
  if only.len == 0: [&"{settings}, {other}.", &"{count} cuxna"]
  else:
    [&"{settings}. Nowhere else: {only.listing(Language.English)}.",
        &"{count} cuxna .i {only.listing(Language.Lojban)} cu sepli"]


func settingPlaced*(name: Words, places: string): Words =
  ## Say where setting stands.
  if places.len == 0:
    [&"{name[Language.English]} stands in no topic yet.", &"{name[Language.Lojban]} .i no klesi"]
  else:
    [&"{name[Language.English]} stands in {places}.",
        &"{name[Language.Lojban]} .i zvati la'o gy. {places} .gy."]


func topicLeft*(topic: string): Words =
  ## Say that topic is left out.
  [&"Left out {topic}.", &"la'o gy. {topic} .gy. cu se vimcu"]


func topicKept*(topic: string): Words =
  ## Say that topic is kept.
  [&"Kept {topic}.", &"la'o gy. {topic} .gy. cu se ralte"]


func wordListed*(word, meaning: string): Words =
  ## Say that word comes from gismu list, and what list says of it.
  [&"“{word}” comes from the gismu list, as {meaning}.",
      &"zoi gy. {word} .gy. cu se cusku lo liste .i zoi gy. {meaning} .gy."]


func linesCounted*(count: int): Words =
  ## Count lines that page could not read.
  if count == 0: Shown.ReadsWhole.words
  elif count == 1: ["One line needs you. The rest counts.", "pa linji cu srera"]
  else: [&"{count} lines need you. The rest counts.", &"{count} linji cu srera"]


func settingHidden*(name: string): Words =
  ## Say that setting of file stands in no menu.
  [&"`{name}` stands in no menu, since no topic names it. The file keeps its value.",
      &"zoi gy. {name} .gy. na zvati lo cuxna"]
