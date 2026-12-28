## Do once what person waits on glazier for, so `koch check-costs` can count it.
##   That is one picture written, one frame of film under way, end of that film, and one save.
##   Each probe takes same pixels and same text, so it does same work in each run.
##   Save reads path of folder that program runs in, and that of temporary files.
##     So program sets both, and each has one length wherever checkout stands.
##   Upper rows of picture pack well, so cost of zlib follows its level.
##     Lower ones pack badly, so picture fills one chunk of file and begins next one.
##   Cost: picture has far fewer rows than window, so count of whole file ends within minute.
##   Cost: wait for disk stays unseen here, since probe counts work of program alone.

{.experimental: "strictFuncs".}

import std/[options, os, oserrors, sequtils, strutils, tempfiles, times]

import pkg/tallier/probes
import ../src/glazier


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


let  #  Hold what probes write in globals, so that compiler knows none of it inside probe.
  CANVAS = draw(RowFirst.Top)
  WINDOW = draw(RowFirst.Bottom)
  WINDOW_BLANK = repeat(0x20'u8, WIDTH * HEIGHT * 3)
  WINDOW_READ = WINDOW.toLights
  WINDOW_TYPED = WINDOW_READ.changed
  TEXT = toSeq(1..PIECES).mapIt("point " & $it & " " & $(it * it) & "\n")

var FILM: Film  ## Hold film between its frames; probes write it.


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

  # Save text over old files, one of which keeps its second name.
  for path in [PATH_TEXT, PATH_SHARED]: writeFile(path, "old\n")
  createHardlink(PATH_SHARED, PATH_OTHER)
  saveText()
  saveTextShared()
  for path in [PATH_TEXT, PATH_OTHER]:
    doAssert readFile(path) ==
        TEXT.join, "File must hold new text; got other one at `" & path & "`."


main()
