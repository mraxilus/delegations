## Do once what person waits on glazier for, so `koch check-costs` can count it.
##   That is one picture written, one frame of film under way, end of that film, and one save.
##   It is also first frame that shows some word or panel, one line of figures, and one font face.
##   So is one read of each kind of source for shown words, which build waits for.
##   Each probe takes same pixels and same text, so it does same work in each run.
##   Save reads path of folder that program runs in, and that of temporary files.
##     So program sets both, and each has one length wherever checkout stands.
##   Upper rows of picture pack well, so cost of zlib follows its level.
##     Lower ones pack badly, so picture fills one chunk of file and begins next one.
##   Cost: picture has far fewer rows than window, so count of whole file ends within minute.
##   Cost: wait for disk stays unseen here, since probe counts work of program alone.

{.experimental: "strictFuncs".}

import std/[options, os, oserrors, sequtils, strutils, tempfiles, times, unicode]

import pkg/tallier/probes
import ../src/glazier/[
  alternates, films, kerning, letters, literals, pictures, saves, shapes, words
]
import ./suites/[font_faces, pictures_page]


const  #  Fix size of what probes write, and names of files.
  (WIDTH, HEIGHT) = (1120, 16)
    ## Give sides of picture: row as wide as that of window, so writer takes it in two pieces.
  ROW_GRAIN = 4  ## Name first row, from top, that packs badly; ones after it fill first chunk.
  (ROW_CHANGED, ROW_CHANGED_END) = (8, 10)
    ## Bound rows that change as person types, i.e. few of all; second one stays.
  PIECES = 4000  ## Count pieces that text is saved in, so that it is longer than one of copy.
  HOLD = initDuration(milliseconds = 80)  ## Give time that film takes; no count hangs on it.
  FOLDER = "/tmp"  ## Name folder of temporary files, which each machine that Guard runs on has.
  (PATH_PICTURE, PATH_WINDOW, PATH_FILM) = ("picture.png", "window.png", "film.png")
  (PATH_TEXT, PATH_SHARED, PATH_OTHER) = ("text.txt", "shared.txt", "other.txt")
    ## Name files of text; last two are names of one file.
  PARTS = 60  ## Count times that each source below repeats, so that one is as long as real file.
  CONVENTIONS = Conventions(
    calls_showing: @[("toast", 0..0), ("gui.", ARGUMENTS_ALL)],
    calls_naming: @["byId"]
  )
    ## Hold conventions of project that names its helpers.

const  #  Fix what window shows: sizes in pixels, and numbers that real font faces come near to.
  SIZE_LETTER = 16.0  ## Set height of em square, as that of text on panel.
  PATCH_LETTER = Patch(left: -2, top: -16, width: 20, height: 22)  ## Hold letter and its halo.
  PATCH_PANEL = Patch(width: 150, height: 120)  ## Hold panel with its shadow.
  PANEL = Box(left: 20, top: 20, right: 130, foot: 100, radius: 8)
  STRIP = Box(left: 10, top: 10, right: 60, foot: 30_000, radius: 8)
    ## Set panel of which patch shows top alone.
  POINTS_CURVE = 200  ## Count points of curve that goes over panel.
  LINE_FIGURES = 80  ## Count letters of line.
  (LOOKUPS, RULES) = (30, 5)
    ## Count lookups that look at neighbours, and rules of each; Commit Mono states 149 rules.
  SECONDS_KERNED = 40  ## Count second letters that move after each first one.


func draw(row_first: RowFirst): seq[uint32] =
  ## Draw rings over flat ground above, and over grain below.
  for row in 0..<HEIGHT:
    let y = if row_first == RowFirst.Top: row else: HEIGHT - 1 - row
    for x in 0..<WIDTH:
      let
        blue = if y < ROW_GRAIN: 0x20'u32 else: uint32(x * y) and 0xff
        ring = uint32(x * x + y * y) shr 7 and 0xff
      result.add 0xff00_0000'u32 or blue shl 16 or (ring and 0xf0) shl 8 or ring


func toLights(pixels: seq[uint32]): seq[uint8] =
  ## Give red, green and blue of each pixel, as OpenGL reads window back.
  for pixel in pixels:
    for shift in [0, 8, 16]: result.add uint8(pixel shr shift and 0xff)


func changed(lights: seq[uint8]): seq[uint8] =
  ## Change few rows of window, as one letter that person types does.
  result = lights
  for light in result.toOpenArray(ROW_CHANGED * WIDTH * 3, ROW_CHANGED_END * WIDTH * 3 - 1).mitems:
    light = not light


const  #  Hold sources that probes read; as constants they move no memory of other probes.
  PAGE = repeat("""
<!-- Row of objects. --><li class="row" title="@WORD:TipRow@"><b translate="no">mesh <i>two</i></b>
  <button type="button" aria-label="@WORD:NameRowHide@">&times;</button><p>@WORD:NoteRow@
  <style>.row::after { content: "\\2026"; color: red; }</style><p title="of which">12 / 40</li>
""", PARTS)
  SCRIPT = repeat("""
/* Show row, and say so. */
function show(row: Row, count: number): void {
  const pattern = /["'`]/g; // Quotes of name.
  row.element.className = 'row open';
  if (row.name.replace(pattern, '') === 'mesh') throw new Error('Row holds no mesh.');
  row.element.title = `${words(Wording.TipRow)}: ${count / 2} of ${rows.length}`;
  toast('Saved ' + count + ' rows.');
}
""", PARTS)
  MODULE = repeat("""
proc draw(row: Row, count: int) =
  ## Draw row, and say so.
  doAssert count > 0,
    "Count must be positive; got `" & $count & "`."
  if row.name in ["mesh", "plane"]: gui.text(words(Message.TipRow))
  elif row.kind == "line": gui.text &"{count:>3} of {rows.len}"
  gui.button("##hide")
  gui.text "Saved " &
    $count & " rows."
""", PARTS)
  SCRIPT_LONG = "face.src = '" & repeat("d09GMgABAAAAAE1cAA+", 12 * PARTS) &
      "';\nrow.title =\n" & repeat("  // Sign.\n", 12 * PARTS) & "  name;\ntoast('Saved it.');\n"
    ## Hold font face in one text, then many lines of comment inside one write.
  LABELS = toSeq(1..PARTS).mapIt("select " & $it & " rows of <b>mesh</b> &amp; plane")

let  #  Hold what probes write in globals, so that compiler knows none of it inside probe.
  CANVAS = draw(RowFirst.Top)
  WINDOW = draw(RowFirst.Bottom)
  WINDOW_BLANK = repeat(0x20'u8, WIDTH * HEIGHT * 3)
  WINDOW_READ = WINDOW.toLights
  WINDOW_TYPED = WINDOW_READ.changed
  TEXT = toSeq(1..PIECES).mapIt("point " & $it & " " & $(it * it) & "\n")

var  #  Hold what probes make, which `main` then reads.
  FILM: Film
  FINDINGS: seq[Finding]
  LETTERS = 0


func buildFace(): seq[uint8] =
  ## Build font face whose tables are about as large as those of text and of figures.
  ##   Glyphs have codes of ASCII.
  var pairs, lookups: seq[seq[uint8]]
  for first in ' '..'~':
    var set = words(SECONDS_KERNED)
    for i in 0..<SECONDS_KERNED: set.add words(ord(' ') + 2 * i, ord(first) - 2 * i)
    pairs.add build([n(1), to(listed(ord(first))), n(4), n(0), n(1), to(set)])
  for i in 0..<LOOKUPS:
    var rules: seq[seq[uint8]]
    for j in 0..<RULES:  # Rule asks for one letter of two before it and after it.
      rules.add build(
        [
          n(3), n(1), to(ranged((ord('0') + j, ord('1') + j))), n(1), to(listed(ord('0') + i)), n(
            1
          ),
          to(ranged((ord('4') + j, ord('5') + j))), n(1), n(0), n(LOOKUPS),
        ]
      )
    lookups.add lookup(6, rules)
  lookups.add lookup(1, build([n(1), to(ranged((ord('0'), ord('~')))), n(1)]))
  fontFace(
    {
      "GPOS": layout([("kern", @[0])], [lookup(2, pairs)]),
      "GSUB": layout([("calt", toSeq(0..<LOOKUPS))], lookups),
    }
  )


let  #  Hold what window draws in globals too.
  FACE = buildFace()
  CURVE = toSeq(0..<POINTS_CURVE).mapIt(
    Place(x: 10 + 0.65 * float(it), y: 60 + float(it * it mod 37))
  )

var  #  Hold rooms that program keeps, since they are too large for stack.
  ROOM: Area
  KERNING: Kerning
  ALTERNATES: Alternates
  GLYPHS: Glyphs
  FIGURES: array[LINE_FIGURES, uint16]
  PIXELS: array[PATCH_PANEL.width*PATCH_PANEL.height, uint8]


proc expect(failure: Option[OSErrorCode]) =
  ## Fail where file is not whole, since probe then left out part of its work.
  doAssert failure.isNone, "File must be whole; got `" & osErrorMsg(failure.get) & "`."


proc save(path: string) =
  ## Save text piece by piece, as program saves its scene.
  var save = initSave(path)
  for piece in TEXT: save.add piece
  expect save.finish


proc writePicture() {.apart.} =
  ## Write picture that program drew, whose pixels are numbers.
  expect writePng(PATH_PICTURE, WIDTH, HEIGHT, CANVAS)


proc writeWindow() {.apart.} =
  ## Write picture of window, whose pixels are bytes, with lowest row first.
  expect writePng(PATH_WINDOW, WIDTH, HEIGHT, WINDOW_READ, RowFirst.Bottom)


proc beginFilm() {.apart.} =
  ## Begin film with its first frame, which holds each row, while window is blank.
  FILM = initFilm(PATH_FILM, WIDTH, HEIGHT, RowFirst.Bottom)
  FILM.add(WINDOW_BLANK, HOLD)

proc addFrameWhole() {.apart.} = FILM.add(WINDOW, HOLD)
  ## Add frame whose each row changed, as when person turns scene, and whose pixels are numbers.
  ##   No frame packs more rows, though content that zlib searches for longer can take longer.

proc addFrameChanged() {.apart.} = FILM.add(WINDOW_TYPED, HOLD)
  ## Add frame of which few rows changed, as most frames of window are.

proc addFrameEqual() {.apart.} = FILM.add(WINDOW_TYPED, HOLD)
  ## Add frame equal to one before it, as while nobody touches window.

proc finishFilm() {.apart.} = expect FILM.move.finish
  ## Put film at its path.

proc saveText() {.apart.} = save(PATH_TEXT)
  ## Save text over old file, which new one replaces at once.

proc saveTextShared() {.apart.} = save(PATH_SHARED)
  ## Save text over file that has second name, which takes copy where rename would lose name.


proc inkWord() {.apart.} =
  ## Draw letters of word, as first frame that shows it does; later ones take them as they are.
  for outline in OUTLINES:
    for quarter in Quarter.low..Quarter.high:
      ROOM.inkLetter(
        PATCH_LETTER,
        outline,
        Placing(scale: SIZE_LETTER / UNITS, quarter: quarter),
        Level.low,
        PIXELS.toOpenArray(0, PATCH_LETTER.width * PATCH_LETTER.height - 1),
      )


proc inkWordHaloed() {.apart.} =
  ## Draw halo around letters of word, as label over scene has it.
  for outline in OUTLINES:
    ROOM.inkHalo(
      PATCH_LETTER,
      outline,
      Placing(scale: SIZE_LETTER / UNITS),
      1,
      Level.low,
      PIXELS.toOpenArray(0, PATCH_LETTER.width * PATCH_LETTER.height - 1),
    )


proc inkPanel() {.apart.} =
  ## Draw panel, its border and its shadow, as first frame that shows it does.
  ROOM.inkBox(PATCH_PANEL, PANEL, PIXELS)
  ROOM.inkBorder(PATCH_PANEL, PANEL, 1, PIXELS)
  ROOM.inkShadow(PATCH_PANEL, PANEL, 6, PIXELS)

proc inkStrip() {.apart.} = ROOM.inkBorder(PATCH_PANEL, STRIP, 2, PIXELS)
  ## Draw top of border that goes far past patch, so walk that goes on past patch shows here.

proc inkCurve() {.apart.} = ROOM.inkLine(PATCH_PANEL, CURVE, 1.5, 4, false, PIXELS)
  ## Draw curve of many points, as each frame does while person drags it.


proc readFace() {.apart.} =
  ## Read font face, as start of program does.
  KERNING.read(FACE, GLYPHS)
  ALTERNATES.read(FACE)

proc shapeFigures() {.apart.} = ALTERNATES.shape(FIGURES)
  ## Find forms of letters of one line, as each frame does for each line of figures.

proc readMarkup() {.apart.} = FINDINGS = PAGE.wordsMarkup(CONVENTIONS)
  ## Read page for words that it writes itself.

proc readScript() {.apart.} = FINDINGS = SCRIPT.wordsScript(CONVENTIONS)
  ## Read script for words that it hands over itself.

proc readScriptLong() {.apart.} = FINDINGS = SCRIPT_LONG.wordsScript(CONVENTIONS)
  ## Read script with one long text and many lines of comment, where search from each place shows.

proc readModule() {.apart.} = FINDINGS = MODULE.wordsNimWhole(CONVENTIONS)
  ## Read module of Nim for each word that reader can meet.


proc lengthenLabels() {.apart.} =
  ## Make each label of table longer, as page under test does.
  for label in LABELS: LETTERS += label.lengthen(is_markup = true).len


func rowsFrames(film: string): seq[int] =
  ## Read how many rows each frame of film holds, chunk by chunk.
  ##   Signature takes 8 bytes (5.2), and chunk has 12 beside its data (5.3).
  ##   Height stands 8 bytes into data of frame control (11.3.6.2).

  func number(at: int): int = film[at..<at+4].foldl(a shl 8 or ord(b), 0)
    ## Read number of four bytes, greatest first.

  var at = 8
  while at < film.len:
    if film[at+4..<at+8] == "fcTL": result.add number(at + 16)
    at += 12 + number(at)


proc main() =
  ## Run each probe once, and fail where one leaves out part of its work; folder goes either way.
  putEnv("TMPDIR", FOLDER)
  let folder = createTempDir("glazier_", "", FOLDER)
  setCurrentDir(folder)
  defer:
    setCurrentDir(FOLDER)
    removeDir(folder)

  # Write one picture in both forms, whose files are equal where both hold it.
  writePicture()
  writeWindow()
  doAssert readFile(PATH_PICTURE) == readFile(PATH_WINDOW), "Both files must show one picture."

  # Record film whose frames change by whole, by few rows and by nothing.
  for probe in [beginFilm, addFrameWhole, addFrameChanged, addFrameEqual, finishFilm]: probe()
  let rows = readFile(PATH_FILM).rowsFrames
  doAssert rows == [HEIGHT, HEIGHT, ROW_CHANGED_END - ROW_CHANGED, 1],
    "Frames must hold rows that changed; got `" & $rows & "`."

  # Read each source, whose every part holds as many words of its own.
  for (probe, count) in [
    (readMarkup, PARTS), (readScript, 2 * PARTS), (readScriptLong, 1), (readModule, 2 * PARTS),
  ]:
    probe()
    doAssert FINDINGS.len == count, "Each part must hold its words; got `" &
        $FINDINGS.len & "`."
  lengthenLabels()
  doAssert LETTERS > LABELS.join.len, "Labels must grow; got `" & $LETTERS & "` bytes."

  # Save text over old files, one of which keeps its second name.
  for path in [PATH_TEXT, PATH_SHARED]: writeFile(path, "old\n")
  createHardlink(PATH_SHARED, PATH_OTHER)
  saveText()
  saveTextShared()
  for path in [PATH_TEXT, PATH_OTHER]:
    doAssert readFile(path) ==
        TEXT.join, "File must hold new text; got other one at `" & path & "`."

  # Read font face, then draw word, label, panel and curve of window.
  for letter, glyph in GLYPHS.mpairs: glyph = uint16(ord(letter))
  for i, glyph in FIGURES.mpairs: glyph = uint16(ord('0') + i * 7 mod LOOKUPS)
  readFace()
  doAssert KERNING.move(Rune('A'), Rune('"')) != 0, "Font face must move pair."
  shapeFigures()
  for probe in [inkWord, inkWordHaloed, inkPanel, inkStrip, inkCurve]:
    PIXELS.reset
    probe()
    doAssert PIXELS.anyIt(it == 255), "Drawing must fill some pixel."


main()
