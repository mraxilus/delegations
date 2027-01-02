discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Hold each sentence of page that counts, at none, one, two and more than thousand (XIII.4), and
##     each one that holds times.
##   Suite of page compares what it shows with same routines, so wrong word there passes it.
##     So words stand here once more, as person should read them.
##   Hold too that no source of page writes word itself (XIII.9), by check that projects share.
##     Label that goes through variable passes it, and false language of page shows that one.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, strutils, unittest]

import pkg/glazier/literals

import ../app/shown
import ../src/works/faults


type Sentence = tuple  ## Define routine that counts, and what person reads at each of `COUNTS`.
  shown: proc (count: int): string {.nimcall.}
  words: array[4, string]

const
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir
  CONVENTIONS = Conventions(
    calls_author: @["stderr.writeLine"],
    calls_naming: @["make", "makeChoice"],
  )
    ## Say which helpers of page name things by text, as tag, class and value of control.
    ##   Cost: `make` takes text too, so check sees sentence there, and no lone word.
    ##   Line of console is no shown word, though person who starts window may read it (XIII.2).
  SOURCES_LEAST = 20  ## Bound sources that check reads, so that wrong folder fails.
  COUNTS = [0, 1, 2, 1_234]  ## Hold counts that each sentence is read at.
  SENTENCES: seq[Sentence] = @[
    (proc (count: int): string = Language.English.plantedShown(count), [
      "None. The frame does each piece of its work once.",
      "1 fault in each frame.",
      "2 faults in each frame. Together they can cost more than their sum.",
      "1,234 faults in each frame. Together they can cost more than their sum.",
    ]),
    (proc (count: int): string = Language.English.runsShown(count), [
      "0 runs", "1 run", "2 runs", "1,234 runs",
    ]),
    (proc (count: int): string = Language.English.copiesShown(count, 8 * count), [
      "0 copies, 0 B", "1 copy, 8 B", "2 copies, 16 B", "1,234 copies, 9.9 kB",
    ]),
    (proc (count: int): string = Language.English.arraysShown(count, 8_000 * count), [
      "0 new arrays, 0 B", "1 new array, 8.0 kB", "2 new arrays, 16.0 kB",
      "1,234 new arrays, 9.9 MB",
    ]),
    (proc (count: int): string = Language.English.elementsShown(count), [
      "0 new elements", "1 new element", "2 new elements", "1,234 new elements",
    ]),
    (proc (count: int): string = Language.English.sizesShown(count), [
      "0 sizes read", "1 size read", "2 sizes read", "1,234 sizes read",
    ]),
    (proc (count: int): string = Language.English.fewShown(count), [
      "0 frames so far", "1 frame so far", "2 frames so far", "1,234 frames so far",
    ]),
    (proc (count: int): string = Language.English.spanShown(count), [
      "last 0 frames", "last frame", "last 2 frames", "last 1,234 frames",
    ]),
    (proc (count: int): string = Language.English.slowShown(1.5, count), [
      "1 in 100 takes 1.5 ms, of 0 frames", "1 in 100 takes 1.5 ms, of 1 frame",
      "1 in 100 takes 1.5 ms, of 2 frames", "1 in 100 takes 1.5 ms, of 1,234 frames",
    ]),
    (proc (count: int): string = Language.English.imageShown(count), [
      "PNG of 0 by 0 pixels", "PNG of 1 by 1 pixels", "PNG of 2 by 2 pixels",
      "PNG of 1,234 by 1,234 pixels",
    ]),
    (proc (count: int): string = Language.English.windowShown(Work.Lace, count, some(1.5)), [
      "Lace: 1.5 ms in each frame", "Lace, 1 fault: 1.5 ms in each frame",
      "Lace, 2 faults: 1.5 ms in each frame", "Lace, 1,234 faults: 1.5 ms in each frame",
    ]),
    (proc (count: int): string = Language.English.viewShown(3, Work.Lace, 0.255, count), [
      "View 3: Lace, colours at 25.5%", "View 3: Lace, colours at 25.5%, 1 fault",
      "View 3: Lace, colours at 25.5%, 2 faults", "View 3: Lace, colours at 25.5%, 1,234 faults",
    ]),
    (proc (count: int): string = Language.Lojban.plantedShown(count), [
      "no cfila .i le samselpla cu pa roi zukte ro pagbu be le se gunka",
      "cfila ca ro nu pixra: 1",
      "cfila ca ro nu pixra: 2 .i le mulno temci ka'e zmadu le sumji be lo temci be ro cfila",
      "cfila ca ro nu pixra: 1,234 .i le mulno temci ka'e zmadu le sumji be lo temci be ro cfila",
    ]),
    (proc (count: int): string = Language.Lojban.runsShown(count), [
      "nu gunka: 0", "nu gunka: 1", "nu gunka: 2", "nu gunka: 1,234",
    ]),
    (proc (count: int): string = Language.Lojban.copiesShown(count, 8 * count), [
      "fukpi: 0 (0 B)", "fukpi: 1 (8 B)", "fukpi: 2 (16 B)", "fukpi: 1,234 (9.9 kB)",
    ]),
    (proc (count: int): string = Language.Lojban.arraysShown(count, 8_000 * count), [
      "cnino datnyvau: 0 (0 B)", "cnino datnyvau: 1 (8.0 kB)", "cnino datnyvau: 2 (16.0 kB)",
      "cnino datnyvau: 1,234 (9.9 MB)",
    ]),
    (proc (count: int): string = Language.Lojban.elementsShown(count), [
      "cnino papri dacti: 0", "cnino papri dacti: 1", "cnino papri dacti: 2",
      "cnino papri dacti: 1,234",
    ]),
    (proc (count: int): string = Language.Lojban.sizesShown(count), [
      "se tcidu nilbra: 0", "se tcidu nilbra: 1", "se tcidu nilbra: 2", "se tcidu nilbra: 1,234",
    ]),
    (proc (count: int): string = Language.Lojban.fewShown(count), [
      "nu pixra: 0", "nu pixra: 1", "nu pixra: 2", "nu pixra: 1,234",
    ]),
    (proc (count: int): string = Language.Lojban.spanShown(count), [
      "romoi nu pixra: 0", "romoi nu pixra: 1", "romoi nu pixra: 2", "romoi nu pixra: 1,234",
    ]),
    (proc (count: int): string = Language.Lojban.slowShown(1.5, count), [
      "pa fi'u panono: 1.5 ms · nu pixra: 0",
      "pa fi'u panono: 1.5 ms · nu pixra: 1",
      "pa fi'u panono: 1.5 ms · nu pixra: 2",
      "pa fi'u panono: 1.5 ms · nu pixra: 1,234",
    ]),
    (proc (count: int): string = Language.Lojban.windowShown(Work.Lace, count, some(1.5)), [
      "julne · cfila: 0 · pa nu pixra: 1.5 ms",
      "julne · cfila: 1 · pa nu pixra: 1.5 ms",
      "julne · cfila: 2 · pa nu pixra: 1.5 ms",
      "julne · cfila: 1,234 · pa nu pixra: 1.5 ms",
    ]),
    (proc (count: int): string = Language.Lojban.imageShown(count), [
      "PNG · mokca: 0 × 0", "PNG · mokca: 1 × 1", "PNG · mokca: 2 × 2",
      "PNG · mokca: 1,234 × 1,234",
    ]),
  ]
  PARTS = [(name: "a", milliseconds: 0.5), (name: "b", milliseconds: 1_234.0)]
    ## Hold parts of frame that bar names.

func plain(text: string): string = text.replace("\u00a0", " ")
  ## Write space before unit, which never breaks, as space that reader sees.



suite "Shown":
  test "each sentence that counts takes right form of its noun, and groups its digits":
    for (shown, words) in SENTENCES:
      for i, count in COUNTS: check shown(count).plain == words[i]


  test "each sentence that holds times names what each one is":
    check Language.English.splitShown([], 0).plain == "0.0 ms"
    check Language.English.splitShown(PARTS[0..0], 2).plain == "2.0 ms: a 0.5"
    check Language.English.splitShown(PARTS, 2_000).plain == "2000.0 ms: a 0.5, b 1234.0"
    check Language.English.figuresShown(9.0, 2.5, 7.2).plain ==
      "Slowest frame takes 9.0 ms. Code takes 2.5 of 7.2 ms in one frame."
    check Language.English.budgetShown(8.3).plain == "Code, 8.3 ms at most"
    for language in Language: check language.ghostShown(1.26, 16.7).plain == "1.3, 16.7 ms"
    check Language.English.axisShown(48).plain == "% of frames under each time, to 48 ms"
    check Language.English.windowShown(Work.Lace, 1, none(float)) == "Lace, 1 fault"
    check Language.Lojban.splitShown([], 0).plain == "0.0 ms"
    check Language.Lojban.splitShown(PARTS[0..0], 2).plain == "2.0 ms · a: 0.5"
    check Language.Lojban.splitShown(PARTS, 2_000).plain == "2000.0 ms · a: 0.5 · b: 1234.0"
    check Language.Lojban.figuresShown(9.0, 2.5, 7.2).plain ==
        "snorai nu pixra: 9.0 ms · samselpla: 2.5 ms · pa nu pixra: 7.2 ms"
    check Language.Lojban.budgetShown(8.3).plain == "samselpla · jimte: 8.3 ms"
    check Language.Lojban.axisShown(48).plain == "% · nu mleca ro temci · jimte: 48 ms"
    check Language.Lojban.windowShown(Work.Lace, 1, none(float)) == "julne · cfila: 1"


  test "no source of page writes word itself, which table then would lack":
    const sources = block:
      var found: seq[tuple[name, text: string]]
      for kind, path in walkDir(FOLDER_PROJECT / "app"):
        # Table itself holds words, and program of terminal speaks to person who works on code.
        if path.endsWith("terminal.nim") or not path.endsWith(".nim") or
            path.lastPathPart == "shown.nim": continue
        found.add (path.lastPathPart, staticRead(path))
      found
    const page = staticRead(FOLDER_PROJECT / "pages/works.html")
    check sources.len >= SOURCES_LEAST
    for (name, text) in sources:
      checkpoint "Source `" & name & "`."
      check text.wordsNim(CONVENTIONS) == newSeq[Finding]()
    check page.wordsMarkup(CONVENTIONS) == newSeq[Finding]()

    # Hold that check sees word where person who changes page would leave one.
    for line in [
      "FIELD.title = cstring(\"close\")", "LINE.textContent = cstring(\"nothing\")",
      "box.append(make(\"p\", \"\", \"Nothing stands there.\"))",
      "answer(\"Nothing stands there.\")",
    ]:
      checkpoint "Line `" & line & "`."
      check line.wordsNim(CONVENTIONS).len == 1


  test "each language writes figure of panel alike, and with decimal only where it holds one":
    for language in Language:
      check language.millisecondsShown(1_234.56).plain == "1234.6 ms"
      for (share, words) in {0.0: "0", 0.5: "50", 0.125: "12.5", 1.0: "100"}:
        check language.percentShown(share) == words
      for (milliseconds, words) in {8.3: "8.3", 99.9: "99.9", 100.0: "100", 1_536.0: "1,536"}:
        check language.markShown(milliseconds) == words


  test "file takes name of its picture, and no name that person's system hides":
    for language in Language:
      for name in LUT_NAME_BY_WORK:
        let file = language.fileShown(name)
        check file == name.words(language) & ".png"
        check file[0] in Letters
    check Language.English.givenShown("a.png") == "Your browser has a.png."
    check Language.Lojban.givenShown("a.png") == "se ralte datnyvei: a.png"
