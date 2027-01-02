## Hold that each action of page has one row, which line, key and file of settings all reach.
##   Browser presses controls in `tests/browser/suite_speech.nim`; suite here needs none.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils, unittest]

import tailor/[dialogues, lines, texts]

import ../../app/page/[actions, words]
import ../../src/tsicrepu
import ./speaker


const LANGUAGE = Language.English  ## Fix language whose words person reads on buttons.


func said(line: string, modality = Modality.Text): Dialogue[Chosen, Action] =
  ## Give dialogue of new person after one line.
  result = initDialogue[Chosen, Action](initSettings[Action]())
  result.say(line.toLine, modality)


func lineBare(action: Action): string =
  ## Write shortest line that runs action.
  case action
  of Action.Syllable: $action & " next"
  of Action.Times: $action & " " & FLIP
  else: $action



suite "Internal: Actions":
  test "name of each action runs it, and so do words that page shows on its button":
    for action in Action:
      let dialogue = action.lineBare.said
      check dialogue.runs == 1 and dialogue.last.get.action == action
      if LUT_MESSAGE_BY_ACTION[action] in MESSAGES_LONG: continue
      let shown = LUT_MESSAGE_BY_ACTION[action].words(LANGUAGE).said
      check shown.runs == 1 and shown.last.get.action == action


  test "no two actions share word, so each line of one word means one thing":
    for action in Action:
      for word in action.described.said:
        let dialogue = (if action == Action.Syllable: word & " next" else: word).said
        check dialogue.runs == 1 and dialogue.last.get.action == action


  test "word of button that hears microphone never means other half of it":
    for (message, action) in {
      Message.SpeechStop: Action.Stop, Message.SpeechListen: Action.Listen
    }:
      check message.words(LANGUAGE).said.last.get.action == action
    check "hear".said.last.get.action == Action.Hear


  test "place alone is that of syllable, and words of other lines stay":
    for place in ["first", "last", "next", "previous", " Next "]:
      let ran = place.said.last.get
      check ran.action == Action.Syllable
      check ran.given[0].parameter.text == place.strip.toLowerAscii
    for line in ["times on", "clear", "next week", ""]: check line.toLine == line


  test "switch turns by value, by key and back by undo":
    var dialogue = "times on".said
    check dialogue.state.isOn(Action.Times)
    dialogue.say("(times flip)", Modality.Keys)
    check not dialogue.state.isOn(Action.Times)
    dialogue.say("undo", Modality.Text)
    check dialogue.state.isOn(Action.Times)


  test "line that nobody knows runs nothing, and says so":
    for line in ["fly", "times purple", "syllable"]:
      let dialogue = line.said
      check dialogue.runs == 0
      if line != "syllable": check dialogue.told.isSome


  test "near miss waits for yes, so slip of finger empties no page":
    var dialogue = "cleer".said
    check dialogue.runs == 0
    dialogue.say("yes", Modality.Text)
    check dialogue.runs == 1 and dialogue.last.get.action == Action.Clear



suite "Internal: Places of syllables":
  test "number and place find same syllables as walk from first to last":
    for speech in speechesRandom():
      let
        leaves = speech.toLeaves
        syllables = toSeq(0..leaves.high).filterIt(leaves[it].kind != KindLeaf.Pause)
      var (at, walked) = (none(int), newSeq[int]())
      while true:
        let next = leaves.findSyllable(at, "next")
        if next.isNone: break
        walked.add next.get
        at = next
      check walked == syllables
      for i, leaf in syllables:
        check leaves.findSyllable(none(int), $(i + 1)) == some(leaf)
        let before = leaves.findSyllable(some(leaf), "previous")
        check before == (if i > 0: some(syllables[i-1]) else: none(int))
      if syllables.len == 0: continue
      check leaves.findSyllable(none(int), "first") == some(syllables[0])
      for word in ["last", "previous"]:
        check leaves.findSyllable(none(int), word) == some(syllables[^1])


  test "no syllable stands at other numbers, or in empty text":
    let leaves = [heard(Sound.K), heard(Sound.O)].toLeaves
    for word in ["0", "2", "999999999", "9999999999", "", "one", "-1"]:
      check leaves.findSyllable(none(int), word).isNone
    for word in ["first", "last", "next", "previous", "1"]:
      check newSeq[Leaf]().findSyllable(none(int), word).isNone



suite "Internal: File of settings":
  test "text of new person holds each setting and key, and gives no problem":
    let read = TEXT_FIRST.readSettings(ROOT, initSettings[Action]())
    check read.problems.len == 0
    check read.settings.values == initSettings[Action]().values
    for action in [Action.Line, Action.Listen, Action.Times]:
      check read.keys.chords(action).len == 1


  test "each key of new person runs its action":
    for key in TEXT_FIRST.readSettings(ROOT, initSettings[Action]()).keys:
      let dialogue = key.toLine.said(Modality.Keys)
      check dialogue.runs == 1 and dialogue.last.get.action == key.action.get


  test "change of setting rewrites its value alone, so comments of person stay":
    const text = "(.nif27)\n(tsicrepu 1\n  #mine#(times off)\n  (key \"F2\" (clear)))\n"
    let
      before = text.readSettings(ROOT, initSettings[Action]()).settings
      after = before.ran(Action.Times, [initThing("on")]).state
    check text.withSettings(ROOT, before, after) == text.replace("(times off)", "(times on)")


  test "list names each action once with its keys, and no name of key opens element":
    let
      text = TEXT_FIRST.replace("\"Alt+L\"", "\"<b>&\"")
      list = text.readSettings(ROOT, initSettings[Action]()).keys.toMarkup(LANGUAGE)
    check list.count("<li>") == Action.toSeq.len and list.count("<kbd>") == 3
    for action in Action: check list.count(">" & $action & "</code>") == 1
    check "<kbd>&lt;b>&amp;</kbd>" in list and "<b>" notin list
    check "line</code> Type what to do <kbd>" in list
    check "open</code> Open a recording</li>" in list and "clear</code></li>" in list


  test "person gives any key to any action":
    for action in Action:
      let
        line = action.lineBare.replace("next", "\"next\"")
        text = "(.nif27)\n(tsicrepu 1 (key \"Alt+X\" (" & line & ")))\n"
        read = text.readSettings(ROOT, initSettings[Action]())
      check read.problems.len == 0 and read.keys.chords(action) == ["Alt+X"]
      check read.keys[0].toLine.said(Modality.Keys).last.get.action == action


  test "key goes by what it types, else by its name, else by its place, after those held with it":
    for (key, code, held, chord) in [
      ("p", "KeyP", [false, true, false], "Alt+P"),
      ("π", "KeyP", [false, true, false], "Alt+P"),  # Mac writes sign there.
      ("z", "KeyY", [false, false, false], "Z"),  # German board.
      ("/", "Slash", [false, false, false], "Slash"),
      ("ArrowLeft", "ArrowLeft", [true, false, true], "Ctrl+Shift+Left"),
      ("1", "Digit1", [true, true, true], "Ctrl+Alt+Shift+1"),
      ("/", "Digit7", [false, false, true], "Slash"),  # German board.
      ("-", "Slash", [true, false, false], "Ctrl+Minus"),
      ("Enter", "NumpadEnter", [false, false, false], "Enter"),
      ("Dead", "Equal", [false, false, false], "Equal"),
      ("Б", "Comma", [false, false, false], "Comma"),  # Russian board.
    ]:
      check toChord(key, code, is_control = held[0], is_alt = held[1], is_shift = held[2]) == chord
    check "Slash".isTyping and "Shift+P".isTyping
    check not "Alt+P".isTyping and not "Ctrl+Slash".isTyping
