## Show board of letters over page, which writes into field for person with few keys (`boards.nim`).
##   Each letter is button of its own, so whoever steps and presses needs no other rule here:
##       key of walk, Tab and Enter, finger, and tool of system that steps over controls.
##   Rest of page takes no key and no click meanwhile, as page behind menu does.
##   Field hears each letter as if person typed it, so whatever follows typing follows here too.
##   Each button reads field as person presses it, since other page can change text meanwhile.
##   Browser adds letter and cuts end of text in its own form, so long text costs no copy here.
##   Cost: board writes at end of text alone, and takes back from there.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options, sequtils, strutils]

import ./[boards, browser, words]


const LETTERS_SHOWN = 60  ## Bound letters of text that board shows, those at its end.

var  #  Hold what board writes into while it stands open.
  FIELD: JsObject  ## Hold field; board is closed while `BEHIND` is empty.
  COMPLETED: proc(): seq[Completed]  ## List names that go on from text of field as it stands.
  GROUP: Option[int]  ## Hold group whose letters stand on board; `none` while groups do.
  BEHIND: seq[JsObject]  ## Hold each part of page that board made inert.

proc tell(field: JsObject) {.importjs: "#.dispatchEvent(new Event('input', {bubbles: true}))".}
  ## Tell field that its text changed, as browser does once person types.

proc enter(field: JsObject) {.importjs:
    "#.dispatchEvent(new KeyboardEvent('keydown', {key: 'Enter', code: 'Enter', bubbles: true, " &
        "cancelable: true}))".}
  ## Give field key Enter, as person does who typed line.

proc ending(field: JsObject, count: int): cstring {.importjs:
    "((text, count) => Array.from(text.slice(-2 * count)).slice(-count).join(''))(#.value, #)".}
  ## Read so many letters at end of text; letter can take two units of browser, and stays whole.

proc added(field: JsObject, letters: cstring): cstring {.importjs: "(#.value + #)".}
  ## Give text of field with letters after it.

proc shortened(field: JsObject): cstring {.importjs:
    "((text) => text.slice(0, text.length - (Array.from(text.slice(-2)).pop() ?? '').length))" &
        "(#.value)".}
  ## Give text of field with no last letter.

proc nameShown(field: JsObject): cstring {.importjs:
    "((it) => it.ariaLabel ?? it.labels[0].querySelector('.ghost').textContent)(#)".}
  ## Read what page calls field: its label, or words that stand in it while it is empty.


proc draw(at = 0)
  ## Show text and what person can take next, and give that one focus; below 0, count from end.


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
  ## Go back from letters to their group, else close board, and tell whether it stood open.
  result = isBoardOpen()
  if GROUP.isNone: closeBoard()
  else:
    let at = COMPLETED().len + GROUP.get
    GROUP = none(int)
    draw(at)


proc write(text: cstring): bool {.discardable.} =
  ## Put text into field as typing does, unless field takes no more letters, and tell whether.
  let most = FIELD.maxLength.to(int)
  result = most < 0 or text.len <= most
  if result:
    FIELD.value = text
    FIELD.tell
  GROUP = none(int)


proc finish() =
  ## Close board, and do what Enter does in field of one line, as tag thing by its words.
  closeBoard()
  if FIELD.tagName.toText == "INPUT": FIELD.enter


proc key(act: proc()): JsObject =
  ## Make button of board that does act.
  result = make("button", "chip")
  result.`type` = cstring("button")
  result.listen("click", proc(event: JsObject) = act())
  discard byId("board-keys").append(result)


proc keyWords(message: Message, act: proc()) =
  ## Make button of board that words name.
  key(act).write(message.words(LANGUAGE_PAGE))


proc keyLetter(letter: char) =
  ## Make button that adds letter; each is made in its own call, since loop shares its variables.
  key(proc() =
    write(FIELD.added(cstring($letter)))
    draw()).asData.textContent = cstring($letter)


proc keyGroup(at: int) =
  ## Make button that shows letters of group in place of groups.
  ##   Space parts letters, so screen reader says each one and no word; style narrows it.
  ##     Capitals sound as small letters do, and marks can stay silent, so words name those.
  let
    (lettering, letters) = GROUPS[at]
    button = key(proc() =
      GROUP = some(at)
      draw()).asData
  button.textContent = cstring(letters.toSeq.join(" "))
  let name =
    case lettering
    of Lettering.Small: return
    of Lettering.Digits: Message.BoardDigits.words(LANGUAGE_PAGE)
    of Lettering.Marks: Message.BoardMarks.words(LANGUAGE_PAGE)
    of Lettering.Brackets: Message.BoardBrackets.words(LANGUAGE_PAGE)
    of Lettering.Signs: Message.BoardSigns.words(LANGUAGE_PAGE)
    of Lettering.Capitals: LANGUAGE_PAGE.boardCapitals(letters[0], letters[^1])
  discard button.setAttribute(cstring("aria-label"), cstring(name))


proc keyName(name: string) =
  ## Make button that puts name into field and ends there, since person then has whole line.
  ##   Text that other page wrote meanwhile can lead to other names, and board then shows those.
  key(proc() =
    let completed = COMPLETED().filterIt(it.name == name)
    if completed.len > 0 and write(cstring(completed[0].text)): finish()
    else: draw()).asData.textContent = cstring(name)


proc draw(at = 0) =
  let text = FIELD.ending(LETTERS_SHOWN)
  byId("board-text").textContent = text
  byId("board-said").textContent = cstring(($text).rsplit(Whitespace, 1)[^1])
  discard byId("board-keys").replaceChildren()
  if GROUP.isSome:
    for letter in GROUPS[GROUP.get][1]: keyLetter(letter)
  else:
    for completed in COMPLETED(): keyName(completed.name)
    for group in 0..GROUPS.high: keyGroup(group)
    keyWords(Message.BoardSpace, proc() = (write(FIELD.added(" ")); draw()))
    if FIELD.tagName.toText == "TEXTAREA":
      keyWords(Message.BoardLine, proc() = (write(FIELD.added("\n")); draw()))
    keyWords(Message.BoardBack, proc() = (write(FIELD.shortened); draw(-2)))  # where it stands
    keyWords(Message.BoardDone, proc() = finish())
  let keys = byId("board-keys").children
  keys[if at < 0: keys.length.to(int) + at else: at].focusShown


proc openBoard*(field: JsObject; behind: openArray[JsObject]; completed: proc(): seq[Completed]) =
  ## Show board that writes into field, over each part of page behind it, and name that field.
  for part in behind:
    if part.inert.to(bool): continue
    part.inert = true
    BEHIND.add part
  (FIELD, COMPLETED, GROUP) = (field, completed, none(int))
  byId("board-name").textContent = field.nameShown
  byId("board").hidden = false
  draw()
