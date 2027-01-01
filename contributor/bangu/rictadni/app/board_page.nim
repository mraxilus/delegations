## Show board of letters over page, which writes into field for person with few keys (`boards.nim`).
##   Each letter is button of its own, so whoever steps and presses needs no other rule here:
##       key of walk, Tab and Enter, finger, and tool of system that steps over controls.
##   Rest of page takes no key and no click meanwhile, as page behind menu does.
##   Field hears each letter as if person typed it, so whatever follows typing follows here too.
##   Cost: board writes at end of text alone, and takes back from there.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options, sequtils, strutils]
from std/unicode import `$`, toRunes

import ./[boards, browser, words]


const LETTERS_SHOWN = 60  ## Bound letters of text that board shows, those at its end.

var  #  Hold what board writes into while it stands open.
  FIELD: JsObject  ## Hold field; board is closed while `BEHIND` is empty.
  COMPLETED: proc(text: string): seq[Completed]  ## List names that go on from text of field.
  GROUP: Option[int]  ## Hold group whose letters stand on board; `none` while groups do.
  BEHIND: seq[JsObject]  ## Hold each part of page that board made inert.

proc tell(field: JsObject) {.importjs: "#.dispatchEvent(new Event('input', {bubbles: true}))".}
  ## Tell field that its text changed, as browser does once person types.

proc enter(field: JsObject) {.importjs:
    "#.dispatchEvent(new KeyboardEvent('keydown', {key: 'Enter', code: 'Enter', bubbles: true, " &
        "cancelable: true}))".}
  ## Give field key Enter, as person does who typed line.

proc draw()
  ## Show text and what person can take next, and give first of it focus.


proc isBoardOpen*(): bool = BEHIND.len > 0
  ## Test board stands open.


proc closeBoard*() =
  ## Close board, and give focus back to its field.
  if not isBoardOpen(): return
  for part in BEHIND: part.inert = false
  BEHIND = @[]
  byId("board").hidden = true
  FIELD.focusShown


proc leaveBoard*(): bool =
  ## Go back from letters to their groups, else close board, and tell whether it stood open.
  result = isBoardOpen()
  if GROUP.isSome:
    GROUP = none(int)
    draw()
  else: closeBoard()


proc finish() =
  ## Close board, and do what Enter does in field of one line, as tag thing by its words.
  closeBoard()
  if FIELD.tagName.toText == "INPUT": FIELD.enter


proc write(text: string) =
  ## Put text into field as typing does, unless field takes no more letters, and show groups again.
  let (written, most) = (cstring(text), FIELD.maxLength.to(int))
  if most < 0 or written.len <= most:
    FIELD.value = written
    FIELD.tell
  GROUP = none(int)
  draw()


proc key(act: proc()): JsObject =
  ## Make button of board that does act.
  result = make("button", "chip")
  result.`type` = cstring("button")
  result.listen("click", proc(event: JsObject) = act())
  discard byId("board-keys").append(result)


proc keyWords(message: Message, act: proc()) =
  ## Make button of board that words name.
  key(act).write(message.words(LANGUAGE_PAGE))


proc keyLetters(letters: string, act: proc()) =
  ## Make button of board for letter or for group of them.
  ##   Space parts letters of group, so screen reader says each one and no word; style narrows it.
  key(act).asData.textContent = cstring(letters.toSeq.join(" "))


proc keyLetter(text: string, letter: char) = keyLetters($letter, proc() = write(text & letter))
  ## Make button that adds letter; each is made in its own call, since loop shares its variables.


proc keyGroup(at: int) =
  ## Make button that shows letters of group in place of groups.
  keyLetters(GROUPS[at], proc() =
    GROUP = some(at)
    draw())


proc keyName(completed: Completed) =
  ## Make button that puts name into field and ends there, since person then has whole line.
  key(proc() =
    write(completed.text)
    finish()).asData.textContent = cstring(completed.name)


proc draw() =
  let
    text = FIELD.value.toText
    runes = text.toRunes
    shown = $runes[max(0, runes.len - LETTERS_SHOWN)..^1]
  byId("board-text").textContent = cstring(shown)
  discard byId("board-keys").replaceChildren()
  if GROUP.isSome:
    for letter in GROUPS[GROUP.get]: keyLetter(text, letter)
  else:
    for completed in COMPLETED(text): keyName(completed)
    for at in 0..GROUPS.high: keyGroup(at)
    keyWords(Message.BoardSpace, proc() = write(text & " "))
    if FIELD.tagName.toText == "TEXTAREA":
      keyWords(Message.BoardLine, proc() = write(text & "\n"))
    keyWords(Message.BoardBack, proc() = write($runes[0 ..< max(0, runes.len - 1)]))
    keyWords(Message.BoardDone, proc() = finish())
  byId("board-keys").firstChild.focusShown


proc openBoard*(
    field: JsObject; behind: openArray[JsObject]; completed: proc(text: string): seq[Completed]
) =
  ## Show board that writes into field, over each part of page behind it.
  for part in behind:
    if part.inert.to(bool): continue
    part.inert = true
    BEHIND.add part
  (FIELD, COMPLETED, GROUP) = (field, completed, none(int))
  byId("board").hidden = false
  draw()
