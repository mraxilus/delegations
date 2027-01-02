## Hold each word that both pages show: names of modalities, answers to voice and file, and grid.
##   Words of one page alone stand in table of that page.
##   Lojban here is choice of model, and no skilled reader has checked it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strformat, strutils]

import ../src/tailor


type Framed* {.pure.} = enum  ## Define each message that both pages show, and that holds no value.
  # Tabs, and pane of text.
  ViewText, ViewWays, SaveFile, OpenFile, CopyFile, StartOver,
  # Line, languages, and ways to turn on.
  LineLabel, LanguagesLabel, LettersLabel, Space, Yes, No, MoreWays, Eyes, Swipes, OneButton,
  # What page answers.
  NotListening, MicrophoneRefused, HeardNothing, StoppedHidden, HearsNothing, Saved, NotSaved,
  CannotSave, SaveLater, Copied, CannotCopy, PressOpen, KeepsNothing,
  # Grid of actions and modalities.
  AboutVoice, Alone, Together, NotYet,
  # Names of what stands beside modality that gave it.
  GaveAction, GaveActivation


const  #  Hold words that both pages show.
  SEPARATOR_PATH* = " › "  ## Separate names in title of page, as koch writes its path.
  LUT_WORDS_BY_FRAMED*: array[Framed, Words] = [
    Framed.ViewText: ["As text", "lerpoi"],
    Framed.ViewWays: ["Ways in", "tadji"],
    Framed.SaveFile: ["Save the file", "sorcu lo vreji"],
    Framed.OpenFile: ["Open a file", "tcidu lo vreji"],
    Framed.CopyFile: ["Copy", "fukpi"],
    Framed.StartOver: ["Start over", "krefu lo krasi"],
    Framed.LineLabel: ["Write or say what to do", "ko ciska ja cusku lo se minde"],
    Framed.LanguagesLabel: ["Language of the page", "bangu cuxna"],
    Framed.LettersLabel: ["Letters to press", "lerfu batke"],
    Framed.Space: ["space", "canlu bu"],
    Framed.Yes: ["Yes", "go'i"],
    Framed.No: ["No", "na go'i"],
    Framed.MoreWays: ["More ways in", "drata tadji"],
    Framed.Eyes: ["Eyes", "kanla"],
    Framed.Swipes: ["Swipes", "sakli"],
    Framed.OneButton: ["One button", "pa batke"],
    Framed.NotListening: ["Not listening.", "na tirna"],
    Framed.MicrophoneRefused: [
      "The microphone is refused here. Type the same words instead.",
      "lo nu tirna cu na se curmi .i ko ciska lo valsi"
    ],
    Framed.HeardNothing: [
      "Heard nothing. Press the microphone to try again.",
      "no da se tirna .i ko za'u re'u troci"
    ],
    Framed.StoppedHidden: [
      "It stopped, since the page was hidden.", "lo nu tirna cu sisti ki'u lo nu lo papri cu mipri"
    ],
    Framed.HearsNothing: [
      "This view hears nothing. Type the same words instead.",
      "lo papri cu na kakne lo nu tirna .i ko ciska lo valsi"
    ],
    Framed.Saved: ["The file is saved.", "lo vreji cu se sorcu"],
    Framed.NotSaved: ["Not saved.", "lo vreji cu na se sorcu"],
    Framed.CannotSave: [
      "This view cannot save. Copy the text instead.",
      "lo papri cu na kakne lo nu sorcu .i ko fukpi lo lerpoi"
    ],
    Framed.SaveLater: [
      "This view takes no more files for now. Try again in a moment.",
      "lo papri ca na kakne lo nu sorcu .i ko denpa gi'e za'u re'u troci"
    ],
    Framed.Copied: ["Copied the text.", "lo lerpoi cu se fukpi"],
    Framed.CannotCopy: [
      "This view cannot copy. Select the text instead.",
      "lo papri cu na kakne lo nu fukpi .i ko cuxna lo lerpoi"
    ],
    Framed.PressOpen: [
      "Press the marked button yourself. A browser lists files only after a press.",
      "ko danre lo batke .i lo samtci cu nitcu lo nu do danre"
    ],
    Framed.KeepsNothing: [
      "This view keeps nothing once you close it. Save or copy the text to keep it.",
      "lo papri cu na ralte lo lerpoi ba lo nu do cliva .i ko fukpi lo lerpoi"
    ],
    Framed.AboutVoice: [
      "Voice needs a browser that can hear you, and it hears English alone. Your pointer stands " &
          "in for your eyes until a tracker moves it.",
      "lo papri cu tirna lo glico po'o .i lo degji cu basti lo kanla"
    ],
    Framed.Alone: ["alone", "sepli"],
    Framed.Together: ["together with another way", "kansa lo drata"],
    Framed.NotYet: ["not yet", "za'o na co'e"],
    Framed.GaveAction: ["action", "se zukte"],
    Framed.GaveActivation: ["activation", "minde"],
  ]
  LUT_NAME_BY_MODALITY*: array[Modality, Words] = [
    Modality.Touch: ["Touch", "pencu"],
    Modality.Keys: ["Keys", "lerfu batke"],
    Modality.Text: ["Text", "lerpoi"],
    Modality.Voice: ["Voice", "voksa"],
    Modality.Eyes: ["Eyes", "kanla"],
    Modality.Swipes: ["Swipes", "sakli"],
    Modality.Button: ["One button", "pa batke"],
  ]
  LUT_NAME_BY_KIND*: array[Kind, Words] = [
    Kind.Thing: ["thing", "dacti"],
    Kind.Place: ["place", "stuzi"],
    Kind.Direction: ["direction", "farna"],
    Kind.Stroke: ["stroke", "linji"],
    Kind.Amount: ["amount", "klani"],
    Kind.Text: ["words", "valsi"],
  ]
  NAMES_LANGUAGE: array[Language, seq[string]] = [
    Language.English: @["english", "in english"], Language.Lojban: @["lojban", "in lojban", "lojbo"]
  ]
    ## List names of language that line takes beside one on its control.

static:
  for framed, words in LUT_WORDS_BY_FRAMED:
    for language, text in words:
      doAssert text.len > 0, &"Message holds words; got none for `{framed}` in `{language}`."


func words*(framed: Framed): Words = LUT_WORDS_BY_FRAMED[framed]
  ## Read words of message in each language.


func bared*(line: string): string =
  ## Write line in small letters, without marks that end sentence, and without articles.
  ##   Dot counts as space, so `la.lojban.` and `la .lojban.` read alike.
  ##   So `open the file` names what page shows as `Open a file`.
  line.toLowerAscii.replace(".", " ").strip(chars = Whitespace + {'!', '?'}).splitWhitespace
    .filterIt(it notin ["a", "an", "the"]).join(" ")


func toLanguage*(line: string): Option[Language] =
  ## Read line that names language alone.
  let bare = line.bared
  for language in Language:
    if bare in NAMES_LANGUAGE[language] or bare == LUT_NAME_BY_LANGUAGE[language].bared:
      return some(language)


func heardWords*(line: string): Words =
  ## Repeat line that page heard, where nothing came of it.
  [&"Heard “{line}”.", &"se tirna zoi gy. {line} .gy."]


func problemShown*(line: int, words: Words): Words =
  ## Name problem at its line of file.
  [&"Line {line}: {words[Language.English]}",
      &"lo {line} moi linji cu srera .i {words[Language.Lojban]}"]


func openedFile*(name: string): Words =
  ## Say which file page opened.
  [&"Opened {name}.", &"se tcidu zoi gy. {name} .gy."]


func refusedFile*(name: string): Words =
  ## Say which file gives page no text.
  [&"Cannot read {name}.", &"na kakne lo nu tcidu zoi gy. {name} .gy."]


func marksCounted*(count, total: int): Words =
  ## Count cells of grid that one modality alone filled.
  let verb = if count == 1: "is" else: "are"
  [&"{count} of {total} {verb} full so far.", &".i {count} pi'e {total}"]
