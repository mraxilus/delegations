## Hold language that page opens in, and what one press on its control changes (XIII.7).
##   Each case is one visit: suite loads page anew, and hash of address says which case comes.
##     Suite stands at edge of browser: it says which languages browser asks for, and whether
##         storage holds, refuses or lies.
##   Page has to change each word at that press, so suite reads every text before and after it.

{.experimental: "strictFuncs".}

import std/[jsffi, sequtils, strutils]

import ../../app/shown
import ./[acts, report]


type
  Storage {.pure.} = enum  ## Define what storage of browser does in visit.
    Holds
    Lies  ## Hold value that names no language of table, as other page of site could write.
    Refuses  ## Throw at each use, as in frame that may keep nothing.

  Visit = object  ## Define one visit: what browser asks for, and what page has to open in.
    asked: seq[string]
    storage: Storage
    opening: Language
    chosen: Language  ## Hold language that person picks then.

const
  KEY_SETTINGS = "teacher.settings"  ## Name text that holds choice of person.
  VISITS = [
    Visit(asked: @["de", "jbo-Latn", "en"], opening: Language.Lojban, chosen: Language.English),
    Visit(asked: @["jbo"], opening: Language.English, chosen: Language.Lojban),
    Visit(asked: @["en-GB"], opening: Language.Lojban, chosen: Language.English),
    Visit(asked: @["de", "fr"], storage: Lies, opening: Language.English, chosen: Language.Lojban),
    Visit(asked: @["JBO"], storage: Refuses, opening: Language.Lojban, chosen: Language.English),
    Visit(asked: @[], storage: Refuses, opening: Language.English, chosen: Language.Lojban),
  ]
    ## Hold visits in their order: choice of each one stands at next one, where storage holds.
  LINES_ALIKE = ["ms", "kB", "MB"]
    ## Hold units, whose symbols each language writes alike.

proc askLanguages(tags: seq[cstring]) {.importjs:
    "Object.defineProperty(navigator, 'languages', {value: #, configurable: true})".}
  ## Set languages that browser asks for, by their tags.

proc refuseStorage() {.importjs:
    "Object.defineProperty(window, 'localStorage', {get() { throw new Error('refused'); }})".}
  ## Make browser refuse storage at each use.

proc readStorage(key: cstring): JsObject {.importjs: "localStorage.getItem(#)".}
  ## Read value that browser keeps, null where it keeps none.

proc writeStorage(key, value: cstring) {.importjs: "localStorage.setItem(#, #)".}
  ## Keep value in browser.


proc visitNow(): int =
  ## Give place of visit, which hash of address holds.
  let hash = $WINDOW.location.hash.to(cstring)
  if hash.len > 1: hash[1..^1].parseInt else: 0


proc holdLanguages*() =
  ## Stand at edge of browser before script of page runs, as visit says.
  let visit = VISITS[visitNow()]
  askLanguages(visit.asked.mapIt(cstring(it)))
  if visit.storage == Storage.Refuses: refuseStorage()
  if visit.storage == Storage.Lies: writeStorage(KEY_SETTINGS, "(teacher 1 (language xx))")


proc chooseLanguage*(language: Language) =
  ## Pick language, as person does at its control.
  pick("language", $language)


proc expectLojban*(line: proc (): string, words: string) =
  ## Hold that line says these words in Lojban, and then again what it said before.
  let before = line()
  chooseLanguage(Language.Lojban)
  expectThat line() == words, "line says `" & words & "`; got `" & line() & "`"
  chooseLanguage(Language.English)
  expectThat line() == before, "line says `" & before & "` again; got `" & line() & "`"


proc textsShown(): seq[tuple[element: JsObject, text: string]] =
  ## Read each text that person sees or hears, with element that holds it.
  ##   Path of page and names of languages stand in language of their own, and notation in none.
  ##   Title repeats path, so it changes with no language either.
  ##   Line of settings that nobody can read goes once choice of person mends it.
  for element in all("body *:not(script):not(style):not([data-notation])"):
    if not element.closest(cstring(".path, .languages span, .settings li")).isNull: continue
    let label = element.getAttribute("aria-label")
    if not label.isNull: result.add (element, $label.to(cstring))
    let text = $element.ownText
    if text.len > 0: result.add (element, text)


func isWorded(text: string): bool =
  ## Tell whether text holds word, beside numbers and symbols of units.
  text.replace("\u00a0", " ").splitWhitespace.anyIt(
    it notin LINES_ALIKE and it.anyIt(it in Letters))


proc undoShown(): seq[string] =
  ## Read whether each button that can rest says that it has nothing to do.
  all("#acts [aria-disabled]").mapIt($it.getAttribute("aria-disabled").to(cstring))


proc checkSpoken(language: Language) =
  ## Hold that page says in language what table and its sentences say, and names language.
  for element in [DOCUMENT.documentElement, all("main")[0]]:
    expectThat $element.lang.to(cstring) == $language, "page names `" & $language & "`"
  for mark in all("[data-word]"):
    let message = parseEnum[Message]($mark.dataset.word.to(cstring))
    expectThat mark.text == message.words(language), "page says `" & $message & "`"
  for mark in all("[data-label]"):
    let message = parseEnum[Message]($mark.dataset.label.to(cstring))
    expectThat $mark.getAttribute("aria-label").to(cstring) == message.words(language),
      "person who hears page hears `" & $message & "`"
  let checked = all("input[name=language]:checked").mapIt($it.value.to(cstring))
  expectThat checked == @[$language], "control shows `" & $language & "`; got `" & $checked & "`"
  for row in Language:
    let name = byId("language-" & $row).nextElementSibling
    expectThat name.text == row.nameShown and $name.lang.to(cstring) == $row,
      "language has its own name, in itself"


proc checkChange(visit: Visit) =
  ## Hold that press changes every word of page at once, those with values too, and nothing else.
  ##   Fault that builds lines again stands meanwhile, since page has to know new lines too.
  plant("Copied", "Rebuilt")
  stepPanel()
  discard byId("pause").click()  # So no frame helps page to change its words.
  stepClock(STEP)
  let
    before = textsShown()
    undo = undoShown()
  discard byId("language-" & $visit.chosen).focus()
  chooseLanguage(visit.chosen)
  let after = textsShown()
  expectThat before.len == after.len and before.len > 80, "page shows each text still"
  for i in 0..<min(before.len, after.len):
    if not before[i].text.isWorded: continue
    expectThat before[i].text != after[i].text, "`" & after[i].text & "` changes its language"
  checkSpoken(visit.chosen)
  expectThat byId("planted").text == visit.chosen.plantedShown(2), "page counts faults anew"
  expectThat byId("span").text.len > 0 and byId("script").text.len > 0, "figures stay"
  expectThat undoShown() == undo, "language is no step of undo"
  expectThat $DOCUMENT.activeElement.value.to(cstring) == $visit.chosen, "control keeps focus"
  discard byId("pause").click()
  stepPanel()
  checkSpoken(visit.chosen)


proc checkLanguages*() =
  ## Hold visit that address names, then load page for next one, or post end of run.
  let
    at = visitNow()
    visit = VISITS[at]
  if at == 0: expectThat readStorage(KEY_SETTINGS).isNull, "page keeps no choice that nobody made"
  checkSpoken(visit.opening)
  checkChange(visit)
  if visit.storage != Storage.Refuses:  # Text of settings holds choice.
    expectThat "(language " & $visit.chosen & ")" in $readStorage(KEY_SETTINGS).to(cstring),
      "browser keeps choice of person"
  ended "Visit that asks for `" & visit.asked.join(", ") & "`, where storage " &
    ($visit.storage).toLowerAscii & ", opens in `" & $visit.opening & "`"
  if countFailures() > 0 or at == VISITS.high:
    reportEnd(if countFailures() > 0: 1 else: 0)
    return
  WINDOW.location.hash = cstring($(at + 1))
  WINDOW.location.reload()
