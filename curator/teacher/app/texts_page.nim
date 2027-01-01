## Show what parts that keep text of person share: acts, file, and what is wrong in text.
##   Each such text goes out as file and comes in again, so each part looks alike and answers alike
##       (Article II.10).
##   Module keeps no state, since each part holds its own text and its own elements.

{.experimental: "strictFuncs".}

import std/[jsffi, sequtils]

import pkg/tailor/texts

import ./[
  browser,
  files_page,
  shown,
  shown_tailor,
  wording,
]


proc makeAct*(name: Message, act: proc ()): JsObject =
  ## Make button under text, and wire its act.
  result = make("button", name)
  result["type"] = cstring("button")
  result.listen("click", proc (event: JsObject) = act())


proc makeOpening*(name: Message, take: proc (text: string)): tuple[button, field: JsObject] =
  ## Make button that opens file of person, and field that browser needs for it, which stays hidden.
  let field = make("input")
  field["type"] = cstring("file")
  field.accept = cstring(".nif,.txt")
  field.hidden = true
  field.listen("change", proc (event: JsObject) =
    field.readFile(proc (text: cstring) = take($text)))
  result = (makeAct(name, proc () = discard field.click()), field)
  result.button.dataset.press = cstring("")  # Browser lists files only after press of person.


proc giveText*(text, name: string, say: proc (saying: Saying)) =
  ## Give text to person as file, and say what comes of it.
  cstring(text).toFile("text/plain").give(name, proc (giving: Giving) =
    say(
      case giving
      of Giving.Asked: Message.LineFileAsked.toSaying
      of Giving.Taken: (proc (language: Language): string = language.givenShown(name))
      of Giving.Declined: nil
      of Giving.Crowded: Message.LineFileCrowded.toSaying
      of Giving.Failed: Message.LineFileFailed.toSaying
    ))


func toSaying*(problem: Problem): Saying =
  ## Give what is wrong with line, for language that page shows then.
  (proc (language: Language): string =
    language.problemShown(problem.line, problem.words[language.toSpoken]))


proc makeProblems*(): JsObject =
  ## Make list for what page passes over in text, which person who hears page hears as it changes.
  result = make("div", "problems")  # Around list, which keeps role of its own.
  result.setAttribute("role", "status")
  result.append(make("ul"))


proc draw*(box: JsObject, problems: openArray[Saying]) =
  ## Write each problem in language that page shows now; same words again write nothing.
  ##   Person who hears page would hear each write.
  let
    list = box.firstElementChild
    lines = problems.mapIt(it(language()))
  if lines == list.children.toArray.mapIt($it.textContent.to(cstring)): return
  list.replaceChildren()
  for line in lines: list.append(make("li", text = line))
