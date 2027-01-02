## Name each action of page once, so button, key, typed line and file of settings share one table.
##   `tailor` derives rest: reader of line, and reader and writer of file (#1935).
##     So no way of input has list of its own, and new action reaches each of them at once.
##   File is text of NIF that person reads and changes, and its list `tsicrepu` holds each setting
##       and each key. Page has one setting, `times`; each other row does something once.
##   Row takes words of button that does same thing, so person types what they read there.
##   Syllable goes by its number, or by its place beside one whose card is open.
##   Module touches no element of page, so suite holds it with no browser.
##   Cost: script of page takes 1.35 MB in place of 0.66, since it holds `tailor` whole.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import tailor/[files, parameters, settings]
from tailor/words as spoken import nil

import ../../src/tsicrepu/leaves
import ./words

export files, parameters, settings


type
  Action* {.pure.} = enum  ## Define each action of page, by name that line and file give it.
    # Take speech, and give what was heard away.
    Listen = "listen"
    Open = "open"
    Text = "text"
    Nif = "nif"
    Clear = "clear"
    # Work sidebar.
    Syllable = "syllable"
    Play = "play"
    Close = "close"
    Times = "times"
    Change = "settings"
    # Keep file of settings.
    Save = "save"
    Load = "load"
    Reset = "reset"
    Before = "before"
    # Reach field for line.
    Line = "line"

  Chosen* = settings.Settings[Action]  ## Define value of each setting, and which ones person chose.

  Place {.pure.} = enum  ## Define syllable by its place, as person names it.
    First = "first"
    Last = "last"
    Next = "next"
    Previous = "previous"


const  #  Fix file, bound of words, and what each row is called.
  ROOT* = "tsicrepu"  ## Open list of file.
  DIGITS_MOST = 9  ## Bound digits of number of syllable, so each one is integer of browser.
  LETTERS_MOST = 12  ## Bound words after `syllable`, which are number or place.
  (OFF, ON) = ("off", "on")  ## Name values of switch, as `VALUES_SWITCH` does.
  KEYS_HELD = ["Ctrl+", "Alt+", "Shift+"]  ## Hold keys that person holds with one, in their order.
  PREFIX_ARROW = "Arrow"  ## Hold what browser opens name of arrow with, and file leaves out.
  PREFIXES_CODE = ["Key", "Digit"]
    ## Hold what browser opens name of place with, before letter or digit.
  KEYS_UNNAMED = ["Dead", "Process", "Unidentified"]
    ## Hold what browser gives where key types nothing yet, so its place names it.
  LUT_NAME_BY_SIGN = [
    (",", "Comma"), ("-", "Minus"), (".", "Period"), ("/", "Slash"), (";", "Semicolon"),
    ("=", "Equal"), ("[", "BracketLeft"), ("\\", "Backslash"), ("]", "BracketRight"),
    ("'", "Quote"), ("`", "Backquote"), (" ", "Space"),
  ]
    ## Name key that types sign, as W3C names its place on keyboard of United States
    ##   (UI Events KeyboardEvent code Values, 3.1.1).
  LUT_MESSAGE_BY_ACTION*: array[Action, Message] = [
    Action.Listen: Message.SpeechListen, Action.Open: Message.SpeechOpen,
    Action.Text: Message.SpeechCopyText, Action.Nif: Message.SpeechCopyNif,
    Action.Clear: Message.SpeechClear, Action.Syllable: Message.ActionSyllable,
    Action.Play: Message.CardPlay, Action.Close: Message.CardClose,
    Action.Times: Message.ActionTimes, Action.Change: Message.BarSettings,
    Action.Save: Message.SettingsSave, Action.Load: Message.SettingsOpen,
    Action.Reset: Message.SettingsReset, Action.Before: Message.SettingsBefore,
    Action.Line: Message.LineLabel,
  ]
    ## Hold message that says what action does, which is that of its button where it has one.
  LUT_SAID_BY_ACTION: array[Action, seq[string]] = [
    Action.Listen: @["stop", "hear", "microphone"], Action.Open: @["recording", "file"],
    Action.Text: @["copy"], Action.Nif: @[], Action.Clear: @["empty"],
    Action.Syllable: @["show"], Action.Play: @["sound"], Action.Close: @["close card"],
    Action.Times: @[], Action.Change: @["keys"], Action.Save: @[],
    Action.Load: @["open settings"], Action.Reset: @[], Action.Before: @["bring back"],
    Action.Line: @[],
  ]
    ## Hold other words that person can type for action.
  MESSAGES_LONG = {Message.ActionSyllable, Message.ActionTimes, Message.LineLabel}
    ## Hold messages that are sentences about action, which nobody types as its name.


func toWords(english: string): spoken.Words = [spoken.Language.English: english, ""]
  ## Give words in English alone, since page shows no other language.


func constructDescribed(): array[Action, Described] {.compileTime.} =
  ## Construct row of each action.
  for action in Action:
    let
      message = LUT_MESSAGE_BY_ACTION[action]
      words = LUT_WORDS_BY_MESSAGE[message][LANGUAGE_PAGE]
    result[action] = Described(
      shown: toWords(if message in MESSAGES_LONG: $action else: words),
      said: LUT_SAID_BY_ACTION[action],
      has_value: false
    )
  (result[Action.Syllable].kind, result[Action.Syllable].high) = (Kind.Text, float(LETTERS_MOST))
  result[Action.Times].has_value = true
  result[Action.Times].values = VALUES_SWITCH
  result[Action.Times].first = OFF


const LUT_DESCRIBED_BY_ACTION = constructDescribed()  ## Hold row of each action.

static:
  for action in Action:
    let faults = LUT_DESCRIBED_BY_ACTION[action].faults({spoken.Language.English})
    doAssert faults.len == 0,
      "Row of `" & $action & "` should be whole; got `" & faults.join("; ") & "`."


template described*(action: Action): Described = LUT_DESCRIBED_BY_ACTION[action]
  ## Name row of action; each routine of `tailor` asks for it by this name.


func pressed*(chosen: Chosen, action: Action): Chosen = chosen
  ## Change no setting where action does something once, since page does it (`speech.nim`).


func isOn*(chosen: Chosen, action: Action): bool = chosen.values[action] == ON
  ## Tell whether switch is on.



#[ Syllables ]#

func toLine*(typed: string): string =
  ## Give line that person means: place alone is that of syllable, since nothing else has places.
  let word = typed.strip.toLowerAscii
  if Place.anyIt($it == word): $Action.Syllable & " " & word else: typed


func findSyllable*(leaves: openArray[Leaf], chosen: Option[int], words: string): Option[int] =
  ## Find leaf of syllable that words name by number or place; `none` where no such one is.
  ##   Numbers start at one, and count syllables alone, since pause has no card.
  ##   Without open card, next one is first of all, and previous one is last.
  let
    word = words.strip.toLowerAscii
    syllables = toSeq(leaves.low..leaves.high).filterIt(leaves[it].kind != KindLeaf.Pause)
    here = syllables.find(chosen.get(-1))
    at =
      if word.len in 1..DIGITS_MOST and word.allCharsInSet(Digits): parseInt(word) - 1
      elif word == $Place.First: 0
      elif word == $Place.Last or (word == $Place.Previous and here < 0): syllables.high
      elif word == $Place.Next: here + 1
      elif word == $Place.Previous: here - 1
      else: -1
  if at in syllables.low..syllables.high: result = some(syllables[at])



#[ List ]#

func chords*(keys: openArray[Key[Action]], action: Action): seq[string] =
  ## List each key that file gives to action.
  keys.filterIt(it.action == some(action)).mapIt(it.chord)


func toMarkup*(keys: openArray[Key[Action]], language: Language): string =
  ## Write line of each action that person types, then what it does, and each key of file for it.
  ##   Words that say no more than line itself stay away, as `Clear` beside `clear`.
  ##   Line and keys are data, so reader of other language leaves them as they are.
  ##   File can come from other person, so name of key opens no element.
  for action in Action:
    let message = LUT_MESSAGE_BY_ACTION[action]
    result.add "<li><code translate=\"no\">" & $action & "</code>"
    if LUT_WORDS_BY_MESSAGE[message][language].toLowerAscii != $action:
      result.add " " & message.words(language)
    for chord in keys.chords(action):
      result.add " <kbd>" & chord.multiReplace(("&", "&amp;"), ("<", "&lt;")) & "</kbd>"
    result.add "</li>"



#[ File ]#

const
  KEYS_FIRST = [
    initKey("Slash", Action.Line, []),
    initKey("Alt+L", Action.Listen, []),
    initKey("Alt+P", Action.Times, [initThing(FLIP)]),
  ]
    ## Hold keys of new person, those of `rictadni` where both do one thing.
  TEXT_FIRST* = initSettings[Action]().toFile(ROOT, [Action.Times], KEYS_FIRST)
    ## Hold file of new person.


func toChord*(key, code: string; is_control, is_alt, is_shift: bool): string =
  ## Write key as file names it: by what it types, else by its own name, else by its place.
  ##   So `/` is `Slash` on each keyboard, also where it needs Shift, which name then leaves out.
  ##     Alt on Mac writes other sign in place of letter, so place of key counts there.
  ##   Original: `toChord` of `rictadni/app/chords.nim` (II.9).
  ##     Version 0.7.0 of `tailor` gives it to all pages, and this copy goes with its pin.
  var name = if key.len == 1 and key[0] in Letters + Digits: key.toUpperAscii else: ""
  let is_sign = LUT_NAME_BY_SIGN.anyIt(it[0] == key)
  if is_sign: name = LUT_NAME_BY_SIGN.filterIt(it[0] == key)[0][1]
  elif name.len == 0 and key.len > 1 and key[0] in {'A'..'Z'} and key notin KEYS_UNNAMED:
    name = key
    name.removePrefix(PREFIX_ARROW)
  elif name.len == 0:
    name = code
    for prefix in PREFIXES_CODE: name.removePrefix(prefix)
  for at, is_held in [is_control, is_alt, is_shift and not is_sign]:
    if is_held: result.add KEYS_HELD[at]
  result.add name


func isTyping*(chord: string): bool = not (chord.startsWith("Ctrl+") or chord.startsWith("Alt+"))
  ## Tell whether key types something in field, so page leaves it to field that has focus.
