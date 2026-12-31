## Hold each word that page of desk alone shows, by message and language.
##   Names of actions and things stand in `desks.nim`, answers of dialogue in `words.nim`, and words
##       that both pages show in `frames_shown.nim`.
##   Lojban here is choice of model, and no skilled reader has checked it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strformat

import ../src/tailor


type Shown* {.pure.} = enum  ## Define each message of page that holds no value.
  Title, ViewDesk, AboutText, Example, HelpDesk, HelpEyes, HelpSwipes, HelpButton, Start, Listening,
  FollowsFile, FirstAgain, AboutWays


const  #  Hold words of page.
  LUT_WORDS_BY_SHOWN*: array[Shown, Words] = [
    Shown.Title: ["Desk proof", "jubme cipra"],
    Shown.ViewDesk: ["Desk", "jubme"],
    Shown.AboutText: [
      "The desk as text. Change a line here, and the desk follows.",
      "lo lerpoi cu sinxa le jubme .i ko galfi lo linji .i le jubme cu se galfi"
    ],
    Shown.Example: ["move clock to 45", "muvdu junla 45"],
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
          "A tap takes, and a long press leaves the action.",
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
    Shown.FollowsFile: ["The desk follows the file.", "le jubme cu mapti lo vreji"],
    Shown.FirstAgain: [
      "This is the first desk again. Undo brings yours back.",
      "lo krasi jubme cu zvati .i lo nu xruti cu dunda lo do jubme"
    ],
    Shown.AboutWays: [
      "Each way of input has to reach each action. Fill the grid by using the desk.",
      "ro tadji cu mapti ro se zukte .i ko pilno le jubme"
    ],
  ]

static:
  for shown, words in LUT_WORDS_BY_SHOWN:
    for language, text in words:
      doAssert text.len > 0, &"Message holds words; got none for `{shown}` in `{language}`."


func words*(shown: Shown): Words = LUT_WORDS_BY_SHOWN[shown]
  ## Read words of message in each language.


func placesCounted*(count: int): Words =
  ## Count places of stroke.
  [if count == 1: "1 place" else: &"{count} places", &"{count} stuzi"]
