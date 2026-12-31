## Do once what person waits on each program for, so `koch check-costs` can count it.
##   Each probe stands apart, and does same work in each run.
##     So it reads no path, time or random number.
##   Page draws after each of these, and drive holds no count of that yet (`PROVENANCE.md`, Cost).

{.experimental: "strictFuncs".}

import std/options

import tallier/probes

import ../programs/[curations, desks, editors, findings], ../src/tailor


var
  FOUND = 0  ## Count what probes found, so compiler drops none; mutable since they write it.
  TEXT_FILE = initEditor().toFile  ## Hold file of person; mutable so no answer is known at build.


proc sayDesk() {.apart.} =
  ## Run line that person types to desk, by words, number words and side of thing.
  var dialogue = initDialogue[Desk, Action](TEXT_FIRST.toDesk.desk)
  dialogue.say("move the clock to forty five", Modality.Text)
  FOUND += int(dialogue.last.isSome)


proc stepDesk() {.apart.} =
  ## Move thing by keys alone, as person who presses one after another.
  var dialogue = initDialogue[Desk, Action](TEXT_FIRST.toDesk.desk)
  dialogue.step(Direction.Right, Modality.Keys)
  dialogue.beginNear(Action.Move, Modality.Keys)
  for _ in 1..3: dialogue.step(Direction.Down, Modality.Keys)
  dialogue.take(Modality.Keys)
  FOUND += int(dialogue.last.isSome)


proc sayEditor() {.apart.} =
  ## Run line whose word leads by its tag alone, which is slowest one that person can type.
  var dialogue = initDialogue[Editor, Setting](initEditor())
  dialogue.say("hide fanva", Modality.Text)
  FOUND += int(dialogue.last.isSome)


proc searchEditor() {.apart.} =
  ## Find settings by first letters of query, as page does at each letter.
  let catalogue = initEditor().curation.initCatalogue
  FOUND += catalogue.found(["skari"]).len + catalogue.named("sty").len


proc rewriteFile() {.apart.} =
  ## Change one value in file, and read whole file again, as page does after each action.
  let before = TEXT_FILE.readSettings(editors.ROOT, initSettings[Setting]()).settings
  var after = before
  after.values[Setting.Size] = "31"
  let text = TEXT_FILE.withSettings(editors.ROOT, before, after)
  FOUND += int(text.readSettings(editors.ROOT, before).settings.values == after.values)


proc placeSettings() {.apart.} =
  ## Read text of project, as page does at each letter of it.
  FOUND += readCuration[Setting](TEXT_PLACES).tree.len


proc main() =
  ## Run each probe once, and leave by failure where one found nothing.
  for probe in [sayDesk, stepDesk, sayEditor, searchEditor, rewriteFile, placeSettings]:
    let before = FOUND
    probe()
    if FOUND == before: quit "Each probe must find what its input holds."


main()
