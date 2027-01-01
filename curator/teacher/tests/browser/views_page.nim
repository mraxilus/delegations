## Hold that page keeps views, shows each one again, and gives and takes them as file.
##   `tests/test_views.nim` holds text of views; here person presses what page shows of it.
##   Each case is one visit, and next one opens with text that it left (`edge_page.nim`).

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import ./[
  acts,
  edge_page,
  language_page,
  report,
]


const
  KEY = "teacher.views"
  VISITS = 4  ## Count visits: first one, one that comes back, one whose text is broken, and one in
              ##   host that saves files.
  BROKEN = "The identifier of this view is broken. It opens with view_."
  OUTSIDE = "This stands outside the list of `views`."
  VIEW_FILE = "(view view_01h455vb4pex5vsknk084sn02q lace 0.25 copied built)"
  VIEW_BROKEN = "(view user_01h455vb4pex5vsknk084sn02q lace 0.5)"
  TEXT_BROKEN = "(views 1\n  " & VIEW_BROKEN & "\n  " & VIEW_FILE & "\n)\nstray\n"
    ## Hold text whose first view has identifier of other type, and whose last line no list holds.


proc holdViews*() =
  ## Stand at edge of browser before script of page runs, as visit says.
  watchFiles()
  case visitNow()
  of 2: writeStorage(KEY, TEXT_BROKEN)
  of 3: offerHost()
  else: discard


proc rows(): seq[string] = all(".views li button:first-child").mapIt(it.text)
  ## Read row of each view.

proc problems(box: int): seq[string] =
  ## Read what page says of views that nobody can read: box 0 is for list, and box 1 for file.
  let rows = all(".views .problems")[box].querySelectorAll("li").toArray
  for i in 0..<rows.length.to(int): result.add rows[i].text

proc line(): string = all(".views > p[role=status]")[0].text
  ## Read what page answers.

proc stored(): string =
  ## Read text that browser keeps; empty where it keeps none.
  let text = readStorage(KEY)
  if text.isNull: "" else: $text.to(cstring)

proc isShowing(work, turn: string, faults: varargs[string]): bool =
  ## Tell whether page shows that picture, turn and faults, and no others.
  all("#work-" & work & ":checked").len == 1 and $byId("turn").value.to(cstring) == turn and
    all("#faults :checked").mapIt($it.value.to(cstring)) == @faults

proc chooseText(text: string): Future[void] =
  ## Choose file, and wait until page answers it: by its rows, or by line that refuses it.
  all(".views input")[0].choose(text, proc (): string = rows().join("|") & line())


proc keepOne*() = discard all(".views .acts button")[0].click()
  ## Keep what page shows, whatever language it speaks.


proc checkKept() {.async.} =
  ## Hold views that person keeps, shows, removes and brings back.
  expectThat rows().len == 0 and stored().len == 0 and problems(0).len == 0,
    "page keeps no view yet"
  discard button("Save the views").click()
  let empty = $(await textTaken())
  expectThat empty == "(.nif27)\n(views 1\n)\n", "file without view has its form; got `" & empty &
    "`"

  # Open file while list is empty, so its comments come along.
  await chooseText("(views 1 # mine # " & VIEW_FILE & ")")
  expectThat rows().len == 1 and "# mine #" in stored(), "first file comes whole"
  discard button("Take the views of the file out").click()
  expectThat rows().len == 0, "file goes out again"
  await chooseText("(views 1 " & VIEW_FILE & " (view nobody))")
  expectThat rows().len == 1 and "nobody" notin stored(), "broken view stays in first file too"
  discard button("Take the views of the file out").click()
  pick("work", "Julia")
  turnTo("0.3")
  discard byId("turn").dispatchEvent(initEvent("change"))
  plant("Copied", "Blurred")
  discard button("Keep this view").click()
  expectThat rows() == @["View 1: Julia set, colours at 30%, 2 faults"], "row names view; got `" &
    $rows() & "`"
  expectThat line() == "The page keeps this view now." and "(view view_" in stored(),
    "browser keeps view"
  discard button("Keep this view").click()
  expectThat rows().len == 1 and line() == "The page keeps this view already.",
    "no view stands twice"
  turnTo("0.8")
  discard byId("turn").dispatchEvent(initEvent("change"))
  plant()
  pick("work", "Lace")
  discard button("Keep this view").click()

  # Show first view, and hold that undo takes it back as any pick.
  discard all(".views li button")[0].click()
  expectThat isShowing("Julia", "0.3", "Copied", "Blurred"), "press shows view again"
  discard button("Undo").click()
  expectThat isShowing("Lace", "0"), "undo takes it back"
  (proc (): string = rows().join("; ")).expectLojban(
    "1moi se catlu: julias. zei selcmi · skari: 30% · cfila: 2; " &
        "2moi se catlu: julne · skari: 0% · cfila: 0")

  # Change language while focus stands on row, whose element is new then.
  discard all(".views li button")[2].focus()
  pick("language", "jbo")
  expectThat DOCUMENT.activeElement.text.startsWith("2moi se catlu"), "focus stays on its row"
  pick("language", "en")

  # Remove view, and hold that nothing is lost.
  expectThat all(".views li > :last-child")[0].getAttribute("aria-label").to(cstring) ==
    "Remove view 1", "person who hears page hears which view goes"
  let before = stored()
  discard all(".views li")[0].lastElementChild.focus()
  discard all(".views li")[0].lastElementChild.click()
  expectThat rows() == @["View 1: Lace, colours at 0%"], "view goes, and next one takes its place"
  expectThat line().len == 0, "line says nothing of older act"
  expectThat DOCUMENT.activeElement.text == "Bring the views back", "focus goes to what undoes it"
  discard button("Bring the views back").click()
  expectThat stored() == before and rows().len == 2, "one press brings it back"
  expectThat DOCUMENT.activeElement.text == "Keep this view", "focus leaves button that goes"
  let names = rows().mapIt(it.split(": ")[1])
  for _ in 1..2: discard all(".views li")[0].lastElementChild.click()
  expectThat rows().len == 0, "both go"
  pick("work", "Attractor")
  discard button("Keep this view").click()
  for i in 1..2:
    discard button("Bring the views back").click()
    expectThat rows().len == i + 1, "press " & $i & " brings one back"
  expectThat rows().mapIt(it.split(": ")[1]) == names & "Attractor, colours at 0%",
    "view that person kept since then stays; got `" & $rows() & "`"
  expectThat not all(".views .acts button").anyIt(it.isShown and it.text.startsWith("Bring")),
    "button goes once nothing is left"

  # Show Julia set after lace has colours of its own, and hold that lace keeps them.
  pick("work", "Lace")
  turnTo("0.4")
  discard byId("turn").dispatchEvent(initEvent("change"))
  discard all(".views li button")[0].click()
  expectThat isShowing("Julia", "0.3", "Copied", "Blurred"), "row shows its own view"
  pick("work", "Lace")
  expectThat isShowing("Lace", "0.4", "Copied", "Blurred"), "each other picture keeps its colours"
  discard all(".views li")[2].lastElementChild.click()
  ended "Page keeps views, and shows each one again"


proc checkFiles() {.async.} =
  ## Hold list that goes out as file and comes in again, and joins what stands here.
  discard button("Save the views").click()
  expectThat $nameTaken() == "teacher.views.nif.txt" and $(await textTaken()) == stored(),
    "file holds text"
  expectThat line() == "Your browser has teacher.views.nif.txt.", "line names file"
  let before = stored()
  await chooseText("\xEF\xBF\xBDPNG")
  expectThat line() == "That file holds no views of this page." and stored() == before,
    "page refuses other file"
  await chooseText("(views 1 " & VIEW_FILE & " (view nobody))")
  expectThat rows()[2] == "View 3: Lace, colours at 25%, 2 faults", "view of file joins"
  expectThat problems(1) == @["Line 1: " & BROKEN],
    "page names broken view of file; got `" & $problems(1) & "`"
  expectThat problems(0).len == 0 and "nobody" notin stored(), "broken view stays in file"
  expectThat line() == "The page passes over these lines of the file:", "line says whose they are"
  line.expectLojban("le papri na tcidu le vi linji pe le datnyvei")
  await chooseText("(views 1 " & VIEW_FILE.replace("0.25", "0.5") & ")")
  expectThat rows().len == 3 and "50%" in rows()[2], "same identifier takes place of its twin"
  expectThat problems(1).len == 0, "next file ends what page said of last one"
  expectThat line() == "The page keeps the views of that file now.", "line says that views joined"
  discard button("Take the views of the file out").click()
  expectThat "25%" in rows()[2], "press takes last file out, and view that it replaced comes back"
  discard button("Take the views of the file out").click()
  expectThat stored() == before, "next press takes file before it out"
  await chooseText("(views 1 " & VIEW_FILE & ")")

  # Take list that other tab wrote.
  sendStorage(KEY, cstring("(views 1 " & VIEW_FILE & ")").toJs)
  expectThat rows() == @["View 1: Lace, colours at 25%, 2 faults"], "both tabs show one list"
  ended "File of views goes out and comes in again"


proc checkViews*() {.async.} =
  ## Hold visit that address names, then load page for next one, or post end of run.
  let details = all(".views")[0]
  case visitNow()
  of 0:
    details.open = true
    await checkKept()
    await checkFiles()
    writeStorage(KEY, cstring("(views 1 # mine # " & VIEW_FILE & ")"))
  of 1:
    expectThat not details.open.to(bool), "list opens at press alone"
    expectThat rows() == @["View 1: Lace, colours at 25%, 2 faults"], "next visit has view"
    discard button("Keep this view").click()
    expectThat "# mine #" in stored() and rows().len == 2, "comment stays"
    ended "Next visit opens with views of last one"
  of 2:
    expectThat details.open.to(bool) and rows().len == 1, "broken view loses itself alone"
    expectThat problems(0) == @["Line 2: " & BROKEN, "Line 5: " & OUTSIDE],
      "page names both; got `" & $problems(0) & "`"
    await chooseText("(views 1 (view nobody))")
    expectThat problems(0).len == 2 and problems(1) == @["Line 1: " & BROKEN],
      "page keeps what it says of list apart from what it says of file"
    discard button("Remove broken views").focus()
    discard button("Remove broken views").click()
    expectThat problems(0).len == 0 and stored() == "(views 1\n  " & VIEW_FILE & "\n)\n",
      "person takes both out; got `" & stored() & "`"
    expectThat DOCUMENT.activeElement.text == "Bring the views back", "focus goes to what undoes it"
    discard button("Bring the views back").click()
    expectThat stored() == TEXT_BROKEN, "and brings it back"
    ended "View with identifier of other type breaks alone"
  else:
    for (code, expected) in {"": "Your browser has teacher.views.nif.txt.", "declined": ""}:
      answerFile(cstring(code))
      discard button("Save the views").click()
      expectThat line() == "Confirm the file to save it.", "line says that host asks"
      await turnReal()
      expectThat line() == expected, "line answers `" & code & "`; got `" & line() & "`"
    ended "Host says what came of file of views"
  visitNext(VISITS)
