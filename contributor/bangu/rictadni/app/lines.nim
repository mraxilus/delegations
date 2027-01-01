## Offer what line that person types in menu says, as acts and settings of one table.
##   Line opens with name of act or setting, as `tag cukta` or `effort high`; all else is query.
##     So word that only looks like name of value, as `on` or `high`, finds things as before.
##   Line that says whole act is one row, which person runs by Enter or by click.
##   Line that lacks value gives row for each value that setting takes, or row that names act alone.
##     Value that stands comes first, so Enter at once changes nothing.
##     Row of act alone puts its name in field, so person goes on to type its words.
##   Reader of line is `tailor`, so line that voice or key gives later reads alike.
##     Cost: that reader drops mark that opens or closes words, as `(` of `(draft) notes`, so
##         `wordsWhole` takes them from line again.
##   Module touches no element of page, so suite holds it with no browser.
##
##   |-----------|------------------------------------------------------------------------|
##   | Routine   | Effect                                                                 |
##   |-----------|------------------------------------------------------------------------|
##   | `offers`  | list rows for line, in order of table                                  |
##   | `toLine`  | write row as person would type it                                      |
##   | `isCalled`| tell whether act answers to text that person types                     |
##   |`isNamedBy`| tell whether text is whole word for act                                |
##   |-----------|------------------------------------------------------------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import tailor/[dialogues, lines]

import ./settings


type Offer* = object  ## Define one row that menu gives for line.
  action*: Action
  words*: string  ## Hold value or words that follow name; empty where row names act alone.
  is_whole*: bool  ## Tell whether row runs act; other one puts name of act in field.


func names(action: Action): seq[string] =
  ## Give each word that person can type for act, that of file first.
  @[$action] & action.described.said


func isCalled*(action: Action, text: string): bool =
  ## Tell whether word that file or line can give for act opens as text does, in small letters.
  action.names.anyIt(it.startsWith(text))


func isNamedBy*(action: Action, text: string): bool =
  ## Tell whether text is whole word that file or line can give for act, in small letters.
  text in action.names


func isPressed(action: Action): bool =
  ## Tell whether act takes nothing after its name.
  not action.described.has_value and action.described.kind != Kind.Text


func toLine*(offer: Offer): string =
  ## Write row as person types it, with space for words where it names act alone.
  if offer.is_whole and offer.words.len == 0: $offer.action
  else: $offer.action & " " & offer.words


func wordsWhole(line, words: string): string =
  ## Give words of line with each mark that stands against them, as person typed them.
  ##   Marks `"` around all words are none of them, as in file of settings.
  let text = line.strip
  var at = text.rfind(words)
  if at < 0: return words
  while at > 0 and text[at-1] notin Whitespace: dec at
  result = text[at..^1]
  if result.len > 1 and result.count('"') == 2 and result[0] == '"' and result[^1] == '"':
    result = result[1..^2]


func toOffer(chosen: Chosen, line: string): Option[Offer] =
  ## Read line as whole act; `none` where it lacks value, or where setting refuses it.
  var dialogue = initDialogue[Chosen, Action](chosen)
  dialogue.say(line, Modality.Text)
  if dialogue.last.isNone: return
  let
    ran = dialogue.last.get
    words =
      if ran.action.described.has_value: dialogue.state.values[ran.action]
      elif ran.given.len > 0: line.wordsWhole(ran.given[0].parameter.text)
      else: ""
  some(Offer(action: ran.action, words: words, is_whole: true))


func offers*(chosen: Chosen, line: string): seq[Offer] =
  ## List each act and setting that line can mean; none where line is query alone.
  ##   Act that takes nothing is not among them, since menu finds it by its words (`page.nim`).
  let
    spaced = line.strip(trailing = false).toLowerAscii
    text = spaced.strip
  if text.len == 0: return
  for action in Action:
    if action.isPressed: continue

    # Offer name alone while person still types it.
    let is_named = action.names.anyIt(text == it or spaced.startsWith(it & " "))
    if not is_named:
      if ($action).startsWith(text): result.add Offer(action: action)
      continue

    # Offer whole line, else each value that opens as last word does.
    let whole = chosen.toOffer(line)
    if whole.isSome and whole.get.action == action:
      result.add whole.get
      continue
    if action.described.kind != Kind.Thing:
      result.add Offer(action: action)
      continue
    let
      typed = if ' ' in text: text.rsplit(' ', 1)[1] else: ""
      standing = chosen.values[action]
    for name in @[standing] & action.described.names.filterIt(it != standing):
      if name.startsWith(typed): result.add Offer(action: action, words: name, is_whole: true)
