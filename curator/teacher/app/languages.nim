## Let person choose language of page, and open page in language that serves them (XIII.7).
##   Module makes its own control, so project that shows one language leaves it out.
##
##   Page opens in first language that browser asks for and table holds, else in first one of table.
##     Browser asks for `en-GB` where table holds `en`, so first subtag alone counts.
##   Choice of person goes over that, and text of settings keeps it (`settings_page.nim`).
##     Text holds it only where person made it, so later wish of browser still counts for others.
##   Choice is no pick, so undo leaves it alone.

{.experimental: "strictFuncs".}

import std/[jsffi, strutils]

import ./[browser, shown, wording]


proc languagesAsked(): seq[cstring] {.importjs: "Array.from(navigator.languages || [])".}
  ## List tags of languages that browser asks for, best one first.


proc languageOpening(): Language =
  ## Find language that browser asks for first and table holds, else first one of table.
  for tag in languagesAsked():
    let first = ($tag).split('-')[0].toLowerAscii
    for language in Language:
      if $language == first: return language
  LANGUAGE_FIRST


proc showLanguage*(language: Language) =
  ## Show page in language, and say so on control.
  speak(language)
  byId(idChoice("language", $language)).checked = true


proc prepareLanguages*(chosen: proc ()) =
  ## Show page in language that browser asks for, and add control with one choice for each one.
  ##   Page gives routine that follows choice of person.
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
          speak(language_row)
          chosen()
      ))
  all("header")[0].prepend(control)
  showLanguage(languageOpening())
