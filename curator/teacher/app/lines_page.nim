## Take what person types as one line, as `julia` or `plant blur`, and do it.
##   Line reaches all that page does, and holds no list of its own (Article II.1).
##     Button goes by words that page shows on it, so line `undo` presses that button.
##     Setting goes by words of its table, in each language at once (`settings.nim`).
##   Line that lacks something is asked back, and next line can answer: `picture`, then `lace`.
##     Tailor holds that dialogue, so voice could give one half and keys other one.
##   Line `next` walks over settings, and answer names one that `take` would open or run.
##     So person who has two or three keys gives them these signals in file, and reaches each one.
##   Answer says in form of file what line did, so person learns that form.
##   Module makes its own elements, so project that leaves it out changes no other file but lines
##       that name it.

{.experimental: "strictFuncs".}

import std/[jsffi, options, sequtils, strutils]

import pkg/tailor/[amounts, dialogues, files, lines, parameters]
from pkg/tailor/words as spoken import nil

import ./[
  browser,
  searches,
  settings,
  settings_page,
  shown,
  shown_tailor,
  voice_page,
  wording,
]


var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  TALK: Dialogue[Kept, Setting]  ## Hold setting that person named and gave no value yet.
  READ: proc (): Kept  ## Hold routine of page that gives settings as they stand.
  FIELD, ANSWER: JsObject
  ANSWER_SAID: Saying  ## Hold answer, for change of language.
  PART: string  ## Hold words that voice wrote into field last, before they were whole.


proc show(saying: Saying) =
  ## Show words in place of last answer.
  ANSWER_SAID = saying
  ANSWER.replaceChildren(make("span", text = saying(language())))


proc answer(saying: Saying) =
  ## Show answer in place of last one.
  ##   Walk over settings ends as answer names it no more, since `take` would run what nobody sees.
  ##     Its place stays, so next step asks for same setting again.
  TALK.is_choosing = false
  show(saying)


proc answerForm(form: string) =
  ## Show form of file as answer, which is no word of table and has no language.
  let words = make("code", text = form)
  words.dataset.notation = cstring("")
  ANSWER_SAID = nil
  ANSWER.replaceChildren(words)


proc sayLine*() =
  ## Write answer anew, in language that page shows now.
  if not ANSWER_SAID.isNil: show(ANSWER_SAID)


proc buttonNamed(line: string): Option[tuple[button: JsObject, name: Saying]] =
  ## Find button that page shows with those words, in any language, and give how page names it.
  ##   Button of row lists in `data-said` what person says for it (`views_page.nim`).
  let words = line.toWords
  for button in all("button, summary"):
    if button.hidden.to(bool): continue
    if not button.dataset.said.isUndefined:
      for said in ($button.dataset.said.to(cstring)).split('|'):
        if said.toWords != words: continue
        if not button.saying.isUndefined: return some((button, button.saying.to(Saying)))
        return some((button, parseEnum[Message]($button.dataset.word.to(cstring)).toSaying))
      continue  # Words that it shows stand in each row, and so name none.
    for mark in [button.dataset.word, button.dataset.label]:
      if mark.isUndefined: continue
      let message = parseEnum[Message]($mark.to(cstring))
      for language in Language:
        if message.words(language, is_false = false).toWords == words:
          return some((button, message.toSaying))


proc numberStrange(line: string): Option[string] =
  ## Find number that no row has, as `7` in `view 7` where list holds three.
  ##   Tailor knows no word of row, so it would call `view` unknown.
  let words = line.toWords
  for button in all("[data-said]"):
    for said in ($button.dataset.said.to(cstring)).split('|'):
      let strange = zip(words, said.toWords).filterIt(it[0] != it[1]).mapIt(it[0])
      if said.toWords.len == words.len and strange.len == 1 and strange[0].anyIt(it in Digits):
        return some(strange[0])


proc isPressed(): bool {.importjs: "(navigator.userActivation?.isActive ?? true)".}
  ## Tell whether person pressed key or mouse just now; browser that cannot tell says so.

proc leadTo(button: JsObject) {.importjs: "#.focus({focusVisible: true})".}
  ## Move focus to button with its ring, which browser leaves out once person used mouse.

proc press(button: JsObject, name: Saying) =
  ## Press button for person, and answer by words that it shows.
  ##   Voice is no press to browser, which then lists no file and says so to nobody.
  ##     So page takes person to button, and next press of Enter there opens it.
  if button.getAttribute("aria-disabled").to(cstring) == "true":
    answer(proc (language: Language): string = language.idleShown(name(language)))
    return
  answer(name)  # Press can change words of button.
  let part = button.closest("details")
  if button.tagName.to(cstring) != "SUMMARY" and not part.isNull:
    part.open = true  # So person sees what button says there.
  if not button.dataset.press.isUndefined and not isPressed():
    answer(proc (language: Language): string = language.pressShown(name(language)))
    button.leadTo
    return
  discard button.click()


func choices(setting: Setting, language: Language): seq[string] =
  ## Name what setting takes, in language.
  let about = setting.described
  if about.kind == Kind.Amount: @[about.low.toText & " … " & about.high.toText]
  else: about.values.mapIt(it.shown[language.toSpoken])


func name(setting: Setting, language: Language): string =
  ## Name setting in language.
  setting.described.shown[language.toSpoken]


proc isTelling(message: spoken.Message): bool = TALK.told == some(spoken.words(message))
  ## Tell whether dialogue answers by this message of tailor.


func toForm(kept: Kept, setting: Setting): string =
  ## Write setting with its value as file holds it, or button by its name alone.
  toText($setting, if setting.described.has_value: @[kept.parameter(setting)] else: @[])


proc sayAnswer() =
  ## Say what dialogue answers: what it did, what it asks, or why it cannot.
  if isTelling(spoken.Message.SayWhich):
    let between = TALK.between
    answer(proc (language: Language): string =
      language.whichShown(between.mapIt(it.name(language))))
  elif TALK.told.isSome and not isTelling(spoken.Message.SayParameter):
    let told = TALK.told.get
    answer(proc (language: Language): string = told[language.toSpoken].answerShown)
  elif TALK.last.isSome: answerForm(TALK.state.toForm(TALK.last.get.action))
  elif TALK.is_choosing:
    let setting = TALK.choices[TALK.cursor].action  # Setting takes values at once, so none waits.
    show(proc (language: Language): string = language.offerShown(setting.name(language)))
  elif TALK.action.isSome:
    let setting = TALK.action.get
    answer(proc (language: Language): string =
      language.choicesShown(setting.name(language), setting.choices(language)))
  else: answerForm("")  # Person left what they began.


proc obey(line: string, modality: Modality) =
  ## Do what line says: press button of that name, or change setting.
  if line.strip.len == 0: return
  var named = line.buttonNamed
  if named.isNone:
    let number = line.numberStrange
    if number.isSome:
      answer(proc (language: Language): string =
        spoken.wordUnknown(number.get)[language.toSpoken].answerShown)
      return
    TALK.state = READ()
    TALK.last = none(Ran[Setting])
    TALK.say(line, modality)
    TALK.undone = @[]  # Page has undo of its own, over picks alone.
    if isTelling(spoken.Message.NothingToUndo):  # More words for `NameUndo`, as `go back`.
      named = Message.NameUndo.words(language(), is_false = false).buttonNamed
  if named.isSome:
    press(named.get.button, named.get.name)
    return
  if TALK.last.isSome: put(TALK.state)
  sayAnswer()


proc hear(text: string, is_whole: bool) =
  ## Show words that voice brings while they come, and do them once they are whole.
  ##   Field that person types into keeps what they typed.
  if $FIELD.value.to(cstring) in ["", PART]:
    PART = (if is_whole: "" else: text)
    FIELD.value = cstring(PART)
  if is_whole: obey(text, Modality.Voice)


proc reveal(element: JsObject) {.importjs: "#.scrollIntoView({block: 'nearest'})".}
  ## Scroll page just as far as element needs to stand in window.

proc hearKey(signal: Signal) =
  ## Do what key of file asks beside settings, as same word in brackets does.
  ##   Person who steps has to see answer, since it says what `take` would run.
  ##     Undo shows on page itself, so page stays where it stands.
  obey("(" & $signal & ")", Modality.Keys)
  if signal in {Signal.Redo, Signal.Undo}: return
  ANSWER.reveal


proc prepareLine*(read: proc (): Kept) =
  ## Add field for one line under acts of person.
  READ = read
  TALK = initDialogue[Kept, Setting](read())
  hearSignals(hearKey)
  let (form, label, row) = (make("form", "line"), make("label"), make("div", "acts"))
  FIELD = make("input", "field")
  FIELD["type"] = cstring("text")
  FIELD.id = cstring("line")
  FIELD.autocomplete = cstring("off")
  FIELD.setAttribute("enterkeyhint", "go")
  FIELD.exemplify(Message.ExampleLine)
  ANSWER = make("p")
  ANSWER.setAttribute("role", "status")
  label["for"] = FIELD.id
  label.say(Message.NameLine)
  row.append(FIELD)
  form.append(label, row, ANSWER)
  form.listen("submit", proc (event: JsObject) =
    event.preventDefault()
    obey($FIELD.value.to(cstring), Modality.Text)
    FIELD.value = cstring(""))
  byId("acts").after(form)
  prepareVoice(row, hear, fail = proc () = answer(Message.LineVoiceFailed.toSaying))
