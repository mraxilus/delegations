## Put words of table on elements of page, in language that page shows now.
##   Element holds name of its message: `data-word` for its text, `data-label` for name that person
##       who hears page gets.
##       `data-example` is example that empty field shows (`lines_page.nim`).
##     So one walk over page says each message anew, and no list names those elements.
##     Shell holds same marks, and build fills their words (`tools/page.nim`).
##   Sentence that holds value has no message, so module that writes it also writes it anew.
##     Where it stands until next act, module keeps it as `Saying`.

{.experimental: "strictFuncs".}

import std/[jsffi, strutils]

import ./[browser, shown]


type Saying* = proc (language: Language): string
  ## Define what line of page says, in language that page shows when it says so.

func toSaying*(message: Message): Saying =
  ## Give what line says where it says message.
  proc (language: Language): string = message.words(language)


var SPOKEN = LANGUAGE_FIRST
  ## Hold language that page shows now, as global, since browser calls handlers with event alone.

proc language*(): Language = SPOKEN
  ## Read language that page shows now.


proc say*(element: JsObject, message: Message) =
  ## Write words of message as text of element.
  element.dataset.word = cstring($message)
  element.textContent = cstring(message.words(SPOKEN))


proc label*(element: JsObject, message: Message) =
  ## Give element words of message as name that person hears.
  element.dataset.label = cstring($message)
  element.setAttribute("aria-label", cstring(message.words(SPOKEN)))


proc exemplify*(element: JsObject, message: Message) =
  ## Give field words of message as example, which it shows while it is empty.
  element.dataset.example = cstring($message)
  element.placeholder = cstring(message.words(SPOKEN))


proc make*(tag: string, message: Message, class_name = ""): JsObject =
  ## Make element of tag that says message.
  result = make(tag, class_name)
  result.say(message)


proc speak*(language: Language) =
  ## Say each message of page in language, and name language where browser looks for it (XIII.6).
  ##   Host that publishes page writes root of its own, so outermost element of page names it too.
  SPOKEN = language
  for selector in [":root", "main"]: all(selector)[0].lang = cstring($language)
  for element in all("[data-word]"):
    element.say(parseEnum[Message]($element.dataset.word.to(cstring)))
  for element in all("[data-label]"):
    element.label(parseEnum[Message]($element.dataset.label.to(cstring)))
  for element in all("[data-example]"):
    element.exemplify(parseEnum[Message]($element.dataset.example.to(cstring)))
