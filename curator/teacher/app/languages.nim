## Let person choose language of page, and open page in language that serves them (XIII.7).
##   Module makes its own control, so project that shows one language leaves it out.
##
##   Page opens in first of these that table holds:
##
##   |---|---------------------------------------------------------------|
##   | 1 | language that person chose on earlier visit                   |
##   | 2 | each language that browser asks for, in its order             |
##   | 3 | first language of table                                       |
##   |---|---------------------------------------------------------------|
##
##   Browser asks for `en-GB` where table holds `en`, so first subtag alone counts.
##   Page keeps choice only where person made it, so later wish of browser still counts for others.
##   Storage can refuse, as in private window or in frame of host.
##     Page then keeps nothing, and next visit asks browser again.
##   Choice is no pick, so undo leaves it alone.

{.experimental: "strictFuncs".}

import std/[jsffi, strutils]

import ./[browser, shown, wording]


const KEY = "teacher.language"  ## Name choice in storage, which every page of site shares.

proc readKept(key: cstring): cstring {.importjs:
    "((key) => { try { return localStorage.getItem(key) || ''; } catch { return ''; } })(#)".}
  ## Read value that browser keeps; empty where it keeps none, or refuses.

proc keep(key, value: cstring) {.importjs:
    "((key, value) => { try { localStorage.setItem(key, value); } catch {} })(#, #)".}
  ## Keep value in browser, where it allows that.

proc languagesAsked(): seq[cstring] {.importjs: "Array.from(navigator.languages || [])".}
  ## List tags of languages that browser asks for, best one first.


proc languageOpening(): Language =
  ## Find language that page opens in, by table of header.
  for tag in @[readKept(KEY)] & languagesAsked():
    let first = ($tag).split('-')[0].toLowerAscii
    for language in Language:
      if $language == first: return language
  LANGUAGE_FIRST


proc prepareLanguages*(say_values: proc ()) =
  ## Show page in language that serves person, and add control with one choice for each language.
  ##   Page gives routine that says anew each sentence that holds value.
  let control = make("fieldset", "languages choices")
  control.append(make("legend", Message.HeadLanguages, "heard"))
  for language in Language:
    closureScope:
      let
        language_row = language
        name = make("span", text = language_row.nameShown)
      name.lang = cstring($language_row)  # Name stands in its own language, whatever page shows.
      control.append(makeChoice(
        "radio", "language", $language_row, name,
        proc () =
          keep(KEY, cstring($language_row))
          speak(language_row)
          say_values()
      ))
  all("header")[0].prepend(control)
  if languageOpening() != language(): speak(languageOpening())
  byId(idChoice("language", $language())).checked = true
