## Hold each word that page of desk shows, by message and language.
##   Names of acts and things stand in `desks.nim`, and answers of dialogue in `words.nim`.
##   Lojban here is choice of model, and no skilled reader has checked it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strformat

import ../src/tailor


type Shown* {.pure.} = enum  ## Define each message of page that holds no value.
  # Tabs, and pane of text.
  ViewDesk, ViewText, ViewWays, AboutText, SaveFile, OpenFile, CopyFile, StartOver,
  # Card under desk, and ways to turn on.
  LineLabel, Example, LettersLabel, Space, MoreWays, Eyes, Swipes, OneButton, HelpDesk, HelpEyes,
  HelpSwipes, HelpButton,
  # What page answers.
  Start, Listening, NotListening, MicrophoneRefused, HeardNothing, StoppedHidden, HearsNothing,
  FollowsFile, Saved, NotSaved, CannotSave, Copied, CannotCopy, FirstAgain,
  # Grid of acts and media.
  AboutWays, AboutVoice, Alone, Together, NotYet,
  # Names of what stands beside medium that gave it.
  GaveAct, GaveGo


const  #  Hold words of page.
  LUT_WORDS_BY_SHOWN*: array[Shown, Words] = [
    Shown.ViewDesk: ["Desk", "jubme"],
    Shown.ViewText: ["As text", "lerpoi"],
    Shown.ViewWays: ["Ways in", "tadji"],
    Shown.AboutText: [
      "The desk as text. Change a line here, and the desk follows.",
      "lo lerpoi cu sinxa le jubme .i ko galfi lo linji .i le jubme cu se galfi"
    ],
    Shown.SaveFile: ["Save the file", "sorcu lo vreji"],
    Shown.OpenFile: ["Open a file", "tcidu lo vreji"],
    Shown.CopyFile: ["Copy", "fukpi"],
    Shown.StartOver: ["Start over", "krefu lo krasi"],
    Shown.LineLabel: ["Write or say what to do", "ko ciska ja cusku lo se minde"],
    Shown.Example: ["move clock to 45", "muvdu junla 45"],
    Shown.LettersLabel: ["Letters to press", "lerfu batke"],
    Shown.Space: ["space", "canlu bu"],
    Shown.MoreWays: ["More ways in", "drata tadji"],
    Shown.Eyes: ["Eyes", "kanla"],
    Shown.Swipes: ["Swipes", "sakli"],
    Shown.OneButton: ["One button", "pa batke"],
    Shown.HelpDesk: [
      "Arrows go from thing to thing. M moves, P pushes, S sizes, J joins, D draws, W writes and " &
          "R removes. Two digits give a place. Enter takes it, and Escape leaves.",
      "lo farna batke cu cuxna lo dacti .i lo lerfu cu cuxna lo se zukte .i lo re namcu cu judri"
    ],
    Shown.HelpEyes: [
      "Your pointer stands in for your eyes. Look at a thing and press M, then look at a place " &
          "and press Enter. With eyes alone, rest one second on a word or a thing.",
      "lo degji cu basti lo kanla .i ko catlu lo dacti gi'e danre zoi gy. M .gy. " &
          ".i ko catlu lo stuzi gi'e danre zoi gy. Enter .gy."
    ],
    Shown.HelpSwipes: [
      "Swipe anywhere on the desk. A swipe goes from thing to thing, or cell by cell. " &
          "A tap takes, and a long press leaves the act.",
      "ko sakli le jubme .i lo nu tikpa cu cpacu .i lo nu clani danre cu cliva"
    ],
    Shown.HelpButton: [
      "A frame walks by itself. Press Space, or anywhere, when it stands on what you want.",
      "lo greku cu muvdu .i ko danre ca lo nu lo greku cu zvati lo se djica"
    ],
    Shown.Start: [
      "Drag a thing, or press a word below. Double-tap the desk to write a note.",
      "ko lacpu lo dacti gi'a cuxna lo valsi .i ko re roi tikpa le jubme mu'i lo nu ciska"
    ],
    Shown.Listening: [
      "Listening. Say “move the clock to forty five”, or point and say “put this here”.",
      "ca'o tirna .i ko cusku lo glico valsi"
    ],
    Shown.NotListening: ["Not listening.", "na tirna"],
    Shown.MicrophoneRefused: [
      "The microphone is refused here. Type the same words instead.",
      "lo nu tirna cu na se curmi .i ko ciska lo valsi"
    ],
    Shown.HeardNothing: [
      "Heard nothing. Press the microphone to try again.",
      "no da se tirna .i ko za'u re'u troci"
    ],
    Shown.StoppedHidden: [
      "It stopped, since the page was hidden.", "lo nu tirna cu sisti ki'u lo nu lo papri cu mipri"
    ],
    Shown.HearsNothing: [
      "This view hears nothing. Type the same words instead.",
      "lo papri cu na kakne lo nu tirna .i ko ciska lo valsi"
    ],
    Shown.FollowsFile: ["The desk follows the file.", "le jubme cu mapti lo vreji"],
    Shown.Saved: ["The file is saved.", "lo vreji cu se sorcu"],
    Shown.NotSaved: ["Not saved.", "lo vreji cu na se sorcu"],
    Shown.CannotSave: [
      "This view cannot save. Copy the text instead.",
      "lo papri cu na kakne lo nu sorcu .i ko fukpi lo lerpoi"
    ],
    Shown.Copied: ["Copied the desk.", "lo lerpoi cu se fukpi"],
    Shown.CannotCopy: [
      "This view cannot copy. Select the text instead.",
      "lo papri cu na kakne lo nu fukpi .i ko cuxna lo lerpoi"
    ],
    Shown.FirstAgain: [
      "This is the first desk again. Undo brings yours back.",
      "lo krasi jubme cu zvati .i lo nu xruti cu dunda lo do jubme"
    ],
    Shown.AboutWays: [
      "Each way of input has to reach each act. Fill the grid by using the desk.",
      "ro tadji cu mapti ro se zukte .i ko pilno le jubme"
    ],
    Shown.AboutVoice: [
      "Voice needs a browser that can hear you, and it hears English alone. Your pointer stands " &
          "in for your eyes until a tracker moves it.",
      "lo papri cu tirna lo glico po'o .i lo degji cu basti lo kanla"
    ],
    Shown.Alone: ["alone", "sepli"],
    Shown.Together: ["together with another way", "kansa lo drata"],
    Shown.NotYet: ["not yet", "za'o na co'e"],
    Shown.GaveAct: ["act", "se zukte"],
    Shown.GaveGo: ["go", "minde"],
  ]
  LUT_NAME_BY_MEDIUM*: array[Medium, Words] = [
    Medium.Touch: ["Touch", "pencu"],
    Medium.Keys: ["Keys", "lerfu batke"],
    Medium.Text: ["Text", "lerpoi"],
    Medium.Voice: ["Voice", "voksa"],
    Medium.Eyes: ["Eyes", "kanla"],
    Medium.Swipes: ["Swipes", "sakli"],
    Medium.Button: ["One button", "pa batke"],
  ]
  LUT_NAME_BY_KIND*: array[Kind, Words] = [
    Kind.Thing: ["thing", "dacti"],
    Kind.Place: ["place", "stuzi"],
    Kind.Direction: ["direction", "farna"],
    Kind.Stroke: ["stroke", "linji"],
    Kind.Amount: ["size", "nilbra"],
    Kind.Text: ["words", "valsi"],
  ]

static:
  for shown, words in LUT_WORDS_BY_SHOWN:
    for language, text in words:
      doAssert text.len > 0, &"Message holds words; got none for `{shown}` in `{language}`."


func words*(shown: Shown): Words = LUT_WORDS_BY_SHOWN[shown]
  ## Read words of message in each language.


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


func placesCounted*(count: int): Words =
  ## Count places of stroke.
  [if count == 1: "1 place" else: &"{count} places", &"{count} stuzi"]


func marksCounted*(count, total: int): Words =
  ## Count cells of grid that one medium alone filled.
  [&"{count} of {total} are full so far.", &"{count} pi'e {total}"]
