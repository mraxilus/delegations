## Do once what person waits on each program for, so `koch check-costs` can count it.
##   Each probe stands apart, and does same work in each run.
##     So it reads no path, time or random number.
##   Page draws after each of these, and drive holds no count of that yet (`PROVENANCE.md`, Cost).

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import tallier/probes

import ../programs/[curations, desks, editors, findings, wordings], ../src/tailor


type Row = enum  ## Define settings of table as long as that of teacher, which share their words.
  Row01, Row02, Row03, Row04, Row05, Row06, Row07, Row08, Row09, Row10, Row11, Row12, Row13, Row14,
  Row15, Row16, Row17, Row18, Row19, Row20, Row21, Row22, Row23


func rows(): array[Row, Described] =
  ## Build table whose every row is on or off.
  for row in Row:
    result[row] = Described(
      shown: [$row, "cfila " & $row], helps: ["Help of " & $row, "sidju"],
      said: @["plant " & $row, "break " & $row], kind: Kind.Thing, first: "off",
      values: VALUES_SWITCH
    )


const
  LUT_DESCRIBED_BY_ROW = rows()  ## Describe each row, as program does in constant.
  TEXT_STRAY = "(desk 1\n" & "bare words of comment\n".repeat(500) & ")\n" & "(a)\n".repeat(1000)
    ## Hold file where 3,000 parts count for nothing, as file of other program that person opens.
  CURATION_FIRST = readCuration[Setting](TEXT_PLACES)
    ## Hold what project decides; constant, since list built at start moves counts of other probes.
  PRESSES = [
    Press(key: "k", code: "KeyK", modifiers: {Modifier.Control}), Press(key: "/", code: "Slash"),
    Press(key: "к", code: "KeyR", modifiers: {Modifier.Alt}), Press(key: "F12", code: "F12"),
    Press(key: "ArrowUp", code: "ArrowUp"), Press(key: "`", code: "Backquote"),
  ]
    ## Hold keys that go by sign, by own name and by place, with last sign of list among them.
  TOPICS_NAMED = (
    CURATION_FIRST.tree & CURATION_FIRST.tree.candidates(CURATION_FIRST.tagsListed)
  ).filterIt(it.len > 1)
    ## Hold each topic that view of project writes as one word, also those that tree leaves out.

template described(row: Row): Described = LUT_DESCRIBED_BY_ROW[row]
  ## Name row of table.


var
  FOUND = 0  ## Count what probes found, so compiler drops none; mutable since they write it.
  TEXT_BROKEN = "(desk 1\n" & "(a)\n".repeat(2000) & ")"
    ## Hold file whose every node is broken; mutable for same reason as next one.
  TEXT_FILE = initEditor().toFile  ## Hold file of person; mutable so no answer is known at build.


proc readBroken() {.apart.} =
  ## Read file with some thousand broken nodes, each named at its line.
  ##   Reader that counts lines from first byte for each one takes many times as much.
  FOUND += TEXT_BROKEN.toDesk.problems.len


proc readStrays() {.apart.} =
  ## Read file whose parts stand bare, or outside list, and name each such line once.
  ##   Reader that went by lines alone took 23% fewer, and gave no part that program can take out.
  FOUND += TEXT_STRAY.toDesk.problems.len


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


proc sayWords() {.apart.} =
  ## Write note by line whose words hold no mark, as most notes do.
  ##   Reader that looks for partner of each mark anyhow shows here, and more so in page.
  var dialogue = initDialogue[Desk, Action](TEXT_FIRST.toDesk.desk)
  dialogue.say("write milk at 33", Modality.Text)
  FOUND += int(dialogue.last.isSome)


proc sayExact() {.apart.} =
  ## Run action in form of file, which needs no word of line read by phrases.
  var dialogue = initDialogue[Desk, Action](TEXT_FIRST.toDesk.desk)
  dialogue.say("(move clock 45)", Modality.Text)
  FOUND += int(dialogue.last.isSome)


proc sayExactWriting() {.apart.} =
  ## Run same form while other action waits for words, where form that is not exact would be words.
  ##   Reader that asks that before it knows form reads line by phrases too, for nobody.
  var dialogue = initDialogue[Desk, Action](TEXT_FIRST.toDesk.desk)
  dialogue.begin(Action.Write, Modality.Keys)
  dialogue.say("(move clock 45)", Modality.Text)
  FOUND += int(dialogue.last.isSome)


proc sayEditor() {.apart.} =
  ## Run line whose word leads by its tag alone, which is slowest one that person can type.
  var dialogue = initDialogue[Editor, Setting](initEditor())
  dialogue.say("hide fanva", Modality.Text)
  FOUND += int(dialogue.last.isSome)


proc sayTable() {.apart.} =
  ## Turn one of 23 switches on; reader that made its list anew took 3.8 times as many instructions.
  var dialogue = initDialogue[Settings[Row], Row](initSettings[Row]())
  dialogue.say("row07 on", Modality.Text)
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


proc judgeTopics() {.apart.} =
  ## Weigh each topic that tree keeps or leaves out, and propose tree, as view of project does.
  ##   View does so at each letter of text of project that changes what that text says.
  let (tree, tags) = (CURATION_FIRST.tree, CURATION_FIRST.tagsListed)
  FOUND += tags.propose(CURATION_FIRST.words).len
  for topic in tree & tree.candidates(tags): FOUND += topic.judge(tree, tags).actions.len


proc nameTopics() {.apart.} =
  ## Write each topic as one word that opens it, as view of project does at each draw.
  ##   Menu does so too, for each topic that it shows anew, as where person opens branch.
  ##   No other probe reaches routines of `rictadni` that join gismu.
  for topic in TOPICS_NAMED: FOUND += topic.toLujvo.len


proc nameKeys() {.apart.} =
  ## Name keys that person presses, as page does before it looks for each one in file.
  ##   Menu shows each name to person and to screen reader.
  for press in PRESSES:
    let chord = press.toChord
    FOUND += chord.len + chord.toShown.len + chord.toShortcut.len + ord(chord.isTyping) +
        ord(chord.problem.isNone)


proc main() =
  ## Run each probe once, and leave by failure where one found nothing.
  for probe in [
    readBroken, readStrays, sayDesk, sayWords, sayExact, sayExactWriting, stepDesk, sayEditor,
    sayTable, searchEditor, rewriteFile, placeSettings, judgeTopics, nameTopics, nameKeys
  ]:
    let before = FOUND
    probe()
    if FOUND == before: quit "Each probe must find what its input holds."


main()
