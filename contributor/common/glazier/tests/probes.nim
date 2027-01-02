## Do once what person waits on glazier for, so `koch check-costs` can count it.
##   That is one picture written, one frame of film under way, end of that film, and one save.
##   It is also first frame that shows some word or panel, one line of figures, and one font face.
##   So is one line that is laid out, and one text that breaks anew as person resizes window.
##   So is one frame of pane, which window draws some sixty times in each second.
##   So is one frame of controls, which goes with it, and one motion of pointer over them.
##   So is one frame whose long graph slid, as in timeline that person drags.
##   So is one letter that seeks entry of open list, with its frame.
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
  alternates, controls, films, glyphs, kerning, letters, lines, lists, literals, pictures, plans,
  saves, shapes, stores, words
]
import ./suites/[font_faces, letter_faces, pictures_page]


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
  POINTS_GRAPH = 5_000  ## Count points of graph, as record of three minutes has them in timeline.
  (WAY_BEGUN, WAY_SLID, WAY_BROUGHT) = (-7.0, -14.0, -270.0)
    ## Set how far graph slides: at first, within block that was inked then, and on to next one.
  LINE_FIGURES = 80  ## Count letters of line.
  (LOOKUPS, RULES) = (30, 5)
    ## Count lookups that look at neighbours, and rules of each; Commit Mono states 149 rules.
  COUNT_PRINTED = 95  ## Count printed letters of ASCII.
  LOOKUPS_KERNED = 4  ## Count lookups that move pairs, each of two parts, as Noto Sans has them.
  SECONDS_KERNED = 40  ## Count second letters that are listed after each first one.
  CLASSES = 8  ## Count classes that other pairs move by.
  POINTS_LETTER = 28  ## Count points of each letter, as those of text have.
  (MADE_FIRST, MADE_LAST) = (ord('a'), ord('f'))
    ## Bound letters that are made of two others, as those with marks are.
  WIDTH_TEXT = 300.0  ## Set width of box that text breaks in, in pixels.
  ROWS = 12  ## Count rows of list on pane, each with box and line of text.
  ROWS_LISTED = 60  ## Count rows of list that scrolls, each with two controls.
  LOOK_PANEL = StyleBox(
    radius: 8,
    ground: Colour(red: 1, green: 1, blue: 1, alpha: 0.8),
    border: Colour(alpha: 0.2),
    thickness: 1,
    shadow: Shadow(colour: Colour(alpha: 0.4), y: 4, blur: 12),
  )  ## Hold look of pane, with each part that style of box can have.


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
  LABEL = "Point p and line q of office (and 42 figures) meet at infinity, or nowhere: AV To."
  TEXT_LONG = repeat(LABEL & " ", 6)
  WORD_LONG = repeat('a', 2_000)
  CANVAS = draw(RowFirst.Top)
  WINDOW = draw(RowFirst.Bottom)
  WINDOW_BLANK = repeat(0x20'u8, WIDTH * HEIGHT * 3)
  WINDOW_READ = WINDOW.toLights
  WINDOW_TYPED = WINDOW_READ.changed
  NAMES_LISTED = toSeq(1..ROWS_LISTED).mapIt((if it < ROWS_LISTED: "Entry " else: "Zone ") & $it)
  TEXT = toSeq(1..PIECES).mapIt("point " & $it & " " & $(it * it) & "\n")

var  #  Hold what probes make, which `main` then reads.
  CONTROLS, CONTROLS_LIST: Controls
  LISTS_OPEN: Lists
  FILM: Film
  FINDINGS: seq[Finding]
  LETTERS = 0
  LINES = 0
  OVER = 0
  ROWS_SHOWN = 0
  SHOWN = 0
  TOP = 0.0


func buildFace(): seq[uint8] =
  ## Build font face whose tables are about as large as those of text and of figures.
  ##   Glyphs have codes of ASCII, and all but few of them outlines of their own.
  var moves, lookups: seq[seq[uint8]]
  for i in 0..<LOOKUPS_KERNED:
    # List pairs of some first letters one by one, and move those of any letter by classes.
    let firsts = toSeq(ord('!') + i .. ord('~')).filterIt(
      (it - ord('!') - i) mod LOOKUPS_KERNED == 0
    )
    var
      listed_pairs = @[n(1), to(listed(firsts)), n(ADVANCE), n(0), n(firsts.len)]
      classed_pairs = @[
        n(2), to(ranged((ord(' '), ord('~')))), n(ADVANCE), n(0),
        to(
          words(1, ord(' '), COUNT_PRINTED) & words(toSeq(0..<COUNT_PRINTED).mapIt(it mod CLASSES))
        ),
        to(
          words(1, ord(' '), COUNT_PRINTED) &
          words(toSeq(0..<COUNT_PRINTED).mapIt(it div 9 mod CLASSES))
        ),
        n(CLASSES), n(CLASSES),
      ]
    for first in firsts:
      var set = words(SECONDS_KERNED)
      for j in 0..<SECONDS_KERNED: set.add words(ord(' ') + 2 * j, first - 2 * j)
      listed_pairs.add to(set)
    for j in 0 ..< CLASSES * CLASSES: classed_pairs.add n(j - 2 * i)
    moves.add lookup(2, listed_pairs.build, classed_pairs.build)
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
  lookups.add lookup(4, joined((ord('f'), ord('i'), ord('~'))))

  # Draw each letter as curve around place of its own, and few as two others.
  var shapes: seq[seq[uint8]]
  for glyph in 0..ord('~'):
    if glyph in MADE_FIRST..MADE_LAST:
      shapes.add composed([at(ord('o'), 0, 0), at(ord('.'), 200, 300 + glyph)])
      continue
    var dots: seq[Dot]
    for i in 0..<POINTS_LETTER:
      dots.add (40 * i mod 500 + glyph, 25 * (i * i mod 29), i mod 3 != 1)
    shapes.add outlined([dots])
  Built(
    ascent: 800,
    descent: 200,
    advances: toSeq(0..ord('~')).mapIt(400 + it),
    glyphs: shapes,
    letters: segmented([(ord(' '), ord('~'), ord(' '))]),
    others: @{
      "GPOS": layout([("kern", toSeq(0..<LOOKUPS_KERNED))], moves),
      "GSUB": layout([("calt", toSeq(0..<LOOKUPS)), ("liga", @[LOOKUPS + 1])], lookups),
    }
  ).build


let  #  Hold what window draws in globals too.
  FACE = buildFace()
  CURVE = toSeq(0..<POINTS_CURVE).mapIt(
    Place(x: 10 + 0.65 * float(it), y: 60 + float(it * it mod 37))
  )

var  #  Hold rooms that program keeps, since they are too large for stack.
  ROOM: Area
  KERNING: Kerning
  ALTERNATES: Alternates
  FACES: array[1, FontFace]
  LINE: Line
  STEPS: seq[StepOutline]
  GLYPHS: Glyphs
  FIGURES: array[LINE_FIGURES, uint16]
  PLAN, PLAN_GRAPH: Plan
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

proc readFaceText() {.apart.} = FACES[0].read(FACE)
  ## Read font face that text is set in, as start of program does.


proc readOutlines() {.apart.} =
  ## Read outline of each printed letter, as first frame that shows it does.
  for glyph in ord('!')..ord('~'): FACES[0].outline(uint16(glyph), STEPS)

proc layLine() {.apart.} = LINE.lay(FACES, Style(size: SIZE_LETTER), LABEL)
  ## Lay out one line of text, as change of any word does.


proc addFrame(across: float) =
  ## Add panel with list, line with halo and curve that stands so far to right, as one frame.
  const (dark, blue) = (Colour(alpha: 1), Colour(blue: 1, alpha: 0.9))
  PLAN.begin(1, (1440, 900))
  PLAN.addBox((20.0, 20.0, 260.0, 300.0), LOOK_PANEL)
  PLAN.beginCut (20.0, 20.0, 260.0, 300.0)
  for row in 0..<ROWS:
    let y = 30 + 24 * float(row)
    PLAN.addBox((26.0, y, 248.0, 20.0), StyleBox(radius: 4, ground: blue))
    PLAN.addText(FACES, LINE, 32, y, dark)
  PLAN.endCut
  PLAN.beginFade(0.5)
  PLAN.addHalo(FACES, LINE, 400, 40, blue, reach = 1)
  PLAN.addText(FACES, LINE, 400, 40, dark)
  PLAN.endFade
  PLAN.addLine(CURVE.mapIt(Place(x: it.x + across, y: it.y)), blue, 1.5)
  PLAN.clean

proc addFrameFirst() {.apart.} = addFrame(0)
  ## Draw first frame of pane, which inks each letter and each corner once.

proc addFrameSame() {.apart.} = addFrame(0)
  ## Draw frame that shows same as one before it, as most frames do.

proc addFrameDragged() {.apart.} = addFrame(0.3)
  ## Draw frame whose curve alone changed, as while person drags it.


proc addGraph(across: float) =
  ## Add graph that runs past window on both sides, slid so far, as one frame.
  PLAN_GRAPH.begin(1, (1440, 900))
  PLAN_GRAPH.addLine(
    (0..<POINTS_GRAPH).mapIt(Place(x: float(it) - 1_000 + across, y: 60 + float(it * it mod 90))),
    Colour(blue: 1, alpha: 0.9),
    1.5
  )
  PLAN_GRAPH.clean

proc addGraphFirst() {.apart.} = addGraph(0)
  ## Draw first frame of graph, which inks as much of it as shows.

proc addGraphBegun() {.apart.} = addGraph(WAY_BEGUN)
  ## Draw frame whose graph slides for first time, which inks it in blocks.

proc addGraphSlid() {.apart.} = addGraph(WAY_SLID)
  ## Draw frame whose graph slid and shows nothing new, as most frames of drag do.

proc addGraphBrought() {.apart.} = addGraph(WAY_BROUGHT)
  ## Draw frame that brings new block of graph into sight, which is slowest one later in drag.


proc layControls() {.apart.} =
  ## Declare controls of panel, as each frame does: rows that scroll, each with two buttons.
  CONTROLS.begin(900, 0)
  CONTROLS.sheet("panel", (20.0, 20.0, 260.0, 300.0)):
    CONTROLS.part("rows", (20.0, 60.0, 260.0, 260.0), 24.0 * float(ROWS_LISTED), TOP):
      for row in 0..<ROWS_LISTED:
        let y = 60 + 24 * float(row) - TOP
        if CONTROLS.press("name", (26.0, y, 200.0, 20.0), KindControl.Name, row).is_over: inc OVER
        if CONTROLS.press("remove", (230.0, y, 44.0, 20.0), index = row).is_over: inc OVER
  CONTROLS.finish

proc moveOver() {.apart.} = CONTROLS.takeMotion(240, 70, 0)
  ## Move pointer onto button of first row, which each box above it is asked about first.

proc listStanding() {.apart.} = OVER += CONTROLS.standing.countIt(it.is_over)
  ## List what stands in frame, as each frame does while screen reader listens.


proc layList() {.apart.} =
  ## Declare list whose entries show, as each frame does while it stands open.
  CONTROLS_LIST.begin(900, 0)
  let list = LISTS_OPEN.choose(CONTROLS_LIST, "list", (20.0, 20.0, 200.0, 24.0), NAMES_LISTED, 0)
  SHOWN = list.index_shown
  let open = LISTS_OPEN.open(CONTROLS_LIST, (1400.0, 900.0), 24)
  if open.isSome: (for row in LISTS_OPEN.rows(open.get): ROWS_SHOWN += int(row.is_lit) + 1)
  CONTROLS_LIST.finish


proc seekEntry() {.apart.} =
  ## Seek entry by letter on open list, which asks each name before it fits last one.
  discard CONTROLS_LIST.takeLetters("z")
  layList()


proc breakText() {.apart.} =
  ## Break text anew, as each frame does while person resizes window.
  for _ in LINE.breakLines(FACES, Style(size: SIZE_LETTER), TEXT_LONG, WIDTH_TEXT): inc LINES


proc cutWord() {.apart.} =
  ## Cut word that is as long as many lines, as long digest in narrow box.
  ##   Count rises by square of its length once each part reads word to its end.
  for _ in LINE.breakLines(
    FACES, Style(size: SIZE_LETTER), WORD_LONG, WIDTH_TEXT, should_cut = true
  ): inc LINES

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

  # Lay line out, and break text that fills several.
  readFaceText()
  readOutlines()
  doAssert STEPS.len > 0, "Letter must have outline."
  layLine()
  doAssert LINE.letters.len in 1..<LABEL.len, "Line must join `fi`; got `" & $LINE.letters & "`."
  addFrameFirst()
  let ranks = PLAN.stores.mapIt(it.rank)
  addFrameSame()
  doAssert PLAN.stores.mapIt(it.rank) == ranks and ranks[0] > 10, "Same frame must ink nothing."
  addFrameDragged()
  doAssert PLAN.stores[Stay.Moving].rank > ranks[1], "Curve that moves must be inked anew."
  for probe in [addGraphFirst, addGraphBegun]: probe()
  let rank = PLAN_GRAPH.stores[Stay.Moving].rank
  addGraphSlid()
  doAssert rank > 0 and PLAN_GRAPH.stores[Stay.Moving].rank == rank, "Graph must keep its ink."
  addGraphBrought()
  doAssert PLAN_GRAPH.stores[Stay.Moving].rank > rank, "New part of graph must be inked."
  layControls()
  moveOver()
  layControls()
  listStanding()
  doAssert OVER == 2, "Pointer must stand over one button, twice; got `" & $OVER & "`."
  CONTROLS_LIST.unfold "list"
  for _ in 1..2: layList()
  doAssert ROWS_SHOWN == 2 * (ROWS_MOST + 1), "Entries must show; got `" & $ROWS_SHOWN & "`."
  seekEntry()
  doAssert SHOWN == ROWS_LISTED - 1, "Letter must find last name; got `" & $SHOWN & "`."
  breakText()
  doAssert LINES > 6, "Text must break; got `" & $LINES & "` lines."
  LINES = 0
  cutWord()
  doAssert LINES > 40, "Word must be cut; got `" & $LINES & "` lines."
  for probe in [inkWord, inkWordHaloed, inkPanel, inkStrip, inkCurve]:
    PIXELS.reset
    probe()
    doAssert PIXELS.anyIt(it == 255), "Drawing must fill some pixel."


main()
