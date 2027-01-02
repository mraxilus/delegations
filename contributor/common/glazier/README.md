# glazier

A glazier cuts glass and fits it into windows. With its parts, one core is to serve a browser page
and a desktop window. Nobody can then tell the two apart.

**Four groups of parts are here today.** The first opens a window of the system, draws a pane and a
picture over its scene, and asks a person for a file. The second sets text, and inks letters, boxes
and lines in the pixels of a browser.
The third writes a picture and a film, and saves any file. The fourth tests the words that a person
reads. The others stand in `contributor/ronri/pga_visualiser`.

- **You link only what you import.** A program in the terminal takes one module, and no window.
- **You bring your own looks, colours and words**, and glazier holds none of them.

The Architect asked for it on [one core for a page and a window
(#1986)](https://github.com/mraxilus/delegations/issues/1986). That issue also gives the order in
which the other parts arrive.

## What is here

| Import | Gives | Links |
| --- | --- | --- |
| `glazier/windows` | a window with OpenGL 3.3, its scale and its events | SDL3, OpenGL |
| `glazier/dialogs` | the question where to save a file, or which one to open | SDL3, OpenGL |
| `glazier/panes` | text, boxes, lines and pictures over the scene of a window | SDL3, OpenGL |
| `glazier/controls` | what pointer, finger and keys do to a button, a row or a slider | nothing |
| `glazier/acts` | each event of a window, for its controls or for its scene | SDL3, OpenGL |
| `glazier/fields` | a field of a window that a person types text or a number into | SDL3 |
| `glazier/lists` | a list that opens, from which a person chooses one name | nothing |
| `glazier/views` | a scene in part of a window, and where the pointer is in it | SDL3, OpenGL |
| `glazier/textures` | a picture of plain pixels in the window | SDL3, OpenGL |
| `glazier/numbers` | a number in a field: its text, its steps and its letters | nothing |
| `glazier/glyphs` | a font face: its letters, their widths and their outlines | nothing |
| `glazier/lines` | a line of text as a page lays it out, and where a text breaks | nothing |
| `glazier/letters` | a letter, its halo and its shadow in pixels | nothing |
| `glazier/shapes` | a box, a border, a line and a shadow in pixels | nothing |
| `glazier/kerning` | how far a letter moves towards the one before it | nothing |
| `glazier/alternates` | a letter in the form that suits its neighbours | nothing |
| `glazier/pictures` | a picture as a PNG file | zlib |
| `glazier/films` | a film as an animated PNG file | zlib |
| `glazier/saves` | any file, and the old one until the new one is whole | nothing |
| `glazier/scrolls` | how a part scrolls under the wheel, a key and a finger | nothing |
| `glazier/typing` | what keys do in a text field, and what undo takes back | nothing |
| `glazier` | each part above, all of which a running window takes | the same |
| `glazier/sdl3`, `glazier/opengl` | a library one to one, for the rest of it | itself |
| `glazier/builds` | SDL3, font faces, flags, and the folder of a person on Windows | nothing |
| `glazier/literals` | each word that a source writes itself, with its line | nothing |
| `glazier/words` | a shown word made longer, for a test of its box | nothing |

## How to use it

`GUIDE.md`, How to add a dependency, gives the steps by which a project of this repository imports
this one.

```nim
import std/options
import glazier/windows

proc main() =
  ## Open window, and draw until person closes it.
  var opened = openWindow("Works", (width: 1440, height: 900), size_least = (320, 480))
  if opened.isNone: quit failure()  # No screen is here, or driver has no OpenGL 3.3.
  var
    window = move opened.get
    event: Event
    is_open = true
  window.show
  window.fit((1440, 900))
  while is_open:
    window.followScale
    while window.takeEvent(event):
      case event.kind.toEventKind
      of EventKind.MouseMotion: aim(event.motion.x, event.motion.y)  # Pixels of layout, as `px`.
      of EventKind.Quit: is_open = false
      else: discard
    draw(window.sizeDrawn)
    window.present
```

```nim
import glazier/builds  # In program of its own, since build script imports no package.

prepareSdl3(Host.Linux)
fetchFaces("build/fonts", ["NotoSans-Regular.ttf", "commit-mono-latin-400-normal.woff2"])
run("nim", @["c", "-o:binaries/works"] & flagsWindow(Host.Linux) & "app/works.nim")

# Folder for person on Windows, once program for `Host.Windows` stands.
handWindows(Handed(
  name: "works",
  program: "build/works.exe",
  folders: @["build/fonts"],  # Each one stands beside program, by its last name.
  readme: "How to start it, and where its source stands.\n",
  licences: @[("dear_imgui", "build/imgui/LICENSE.txt")]  # Of parts that glazier does not bring.
))
```

```nim
import glazier/[letters, shapes]

var ROOM: Area  # Room to draw in, which program keeps, since its lists grow once.

# Patch names pixels that are drawn: first one, and count each way.
let patch = Patch(left: -1, top: -12, width: 11, height: 16)
var pixels = newSeq[uint8](patch.width * patch.height)

# Outline is that of `FontFace`, or of `stbtt_GetGlyphShape`; each pixel is one byte of coverage.
let placing = Placing(scale: 14 / units_per_em, quarter: 2)  # Letter stands at half a pixel.
ROOM.inkLetter(patch, outline, placing, levelInk(0.9, 0.9, 0.9), pixels)

# Border of panel, one pixel thick; patch shows part of panel, or all of it.
let panel = Box(left: 12, top: 12, right: 412, foot: 300, radius: 8)
ROOM.inkBorder(Patch(left: 12, top: 12, width: 11, height: 16), panel, 1, pixels)
```

```nim
import glazier/[glyphs, letters, lines]

var
  FACES: array[2, FontFace]  # Each keeps its file and 86 KB more, so globals hold them.
  LINE: Line
  STEPS: seq[StepOutline]
FACES[0].read(text_regular)  # Bytes of `.ttf` or `.otf`.
FACES[1].read(text_symbols)  # This one draws letters that first one lacks.

# One line, in pixels of layout; `scale` is that of screen.
let style = Style(size: 14, line: 1.4)
LINE.lay(FACES, style, "point p ∧ q", scale)
for letter in LINE.letters:
  FACES[letter.face].outline(letter.glyph, STEPS)  # Once, where program has no pixels of it yet.
  let units = float(FACES[letter.face].units)
  let placing = Placing(scale: style.sizeDrawn(scale) / units, quarter: quarter)
  ROOM.inkLetter(patch, STEPS, placing, level, pixels)

# Text in box 280 pixels wide. `LINE` holds each part as loop reaches it.
for part in LINE.breakLines(FACES, style, text, width = 280, scale): show(text[part], LINE)
```

```nim
import std/unicode
import glazier/[alternates, kerning]

var
  KERNING: Kerning
  ALTERNATES: Alternates
KERNING.read(file, glyphs)  # Bytes of font face, and glyph of each printed letter of ASCII.
ALTERNATES.read(file, ["ss01", "ss02"])  # `calt` is always taken, as browser does.

ALTERNATES.shape(line)  # Glyphs of one line; `is_joining = false` for text in field.
x += size * KERNING.move(before, letter)  # Share of em square, below zero towards letter before.
```

```nim
import glazier

const
  INK = Colour(red: 0.1, green: 0.1, blue: 0.1, alpha: 1)
  LOOK_PANEL = StyleBox(
    radius: 8,
    ground: Colour(red: 1, green: 1, blue: 1, alpha: 0.9),
    border: Colour(alpha: 0.2),
    thickness: 1,
    shadow: Shadow(colour: Colour(alpha: 0.3), y: 4, blur: 12),
  )  # As class of style sheet has it.

# Once window stands open. `FACES` and `LINE` are those of text above, laid out for `window.scale`.
var pane = initPane()
while is_open:
  window.view((0.0, 0.0, 640.0, 480.0)): drawScene()  # Your own OpenGL, in part of window.
  pane.addBox((20.0, 20.0, 260.0, 300.0), LOOK_PANEL)
  pane.cut((20.0, 20.0, 260.0, 300.0)):  # List that scrolls shows in its panel alone.
    pane.addText(FACES, LINE, 32, 30 - scrolled, INK)
  pane.fade(0.5): pane.addText(FACES, LINE, 32, 340, INK)  # Control that is switched off.
  window.draw(pane)  # Pane is empty again, and next frame adds all of it anew.
  window.present
```

```nim
import glazier/[textures, windows]

# Pixels that program computed, once window stands open. Same buffer goes to `writePng`.
var picture = initTexture()
picture.fill(512, 512, pixels)
window.draw(picture, (x: 40.0, y: 60.0, width: 640.0, height: 640.0))
window.present
```

```nim
import std/[options, oserrors]
import glazier/pictures

# Picture that program drew: red in lowest byte, first row at top.
let failure = writePng("lace.png", 2048, 2048, pixels)
if failure.isSome: echo "Picture is not saved: ", osErrorMsg(failure.get)

# Window that OpenGL read back as `GL_RGB`, i.e. bytes whose first row is lowest one.
let failure_window = writePng("window.png", width, height, READBACK, RowFirst.Bottom)
```

```nim
import std/[options, oserrors, times]
import glazier/films

proc record(steps: openArray[Step]) =
  ## Write film of window, whose frames go to file one by one.
  var film = initFilm("board.png", width, height, RowFirst.Bottom)
  for step in steps:
    step.draw
    film.add(READBACK, initDuration(milliseconds = 80))
  let failure = film.finish
  if failure.isSome: echo "Film is not saved: ", osErrorMsg(failure.get)
```

```nim
import std/[options, oserrors]
import glazier/saves

proc saveScene(path: string, scene: Scene) =
  ## Write scene piece by piece; old file stands at path until end.
  var save = initSave(path)
  save.add "scene 1\n"
  for one in scene: save.add one.toBytes
  let failure = save.finish
  if failure.isSome: echo "Scene is not saved: ", osErrorMsg(failure.get)
```

### Windows and dialogs

- **Count in pixels of layout**, which are the `px` of a page. A person sets a scale of the screen,
  as 150%, and the window follows it. `sizeDrawn` alone gives pixels of the screen, for OpenGL.
- **Call `followScale` once before each frame.** A person can drag the window to another screen. It
  then keeps its size of layout and its middle.
- **A window has one owner, and closes as that one lets it go.** The compiler refuses a copy.
  - A routine inside yours that uses the window holds it, so it stays open past the end of yours.
    Give such a routine the window as a parameter.
  - A window at the top of a module closes as the program ends.
- **`fit` cuts a window to the room on its screen**, below its least size too where the room is
  smaller. It raises a size that is below that least one.
- **It opens hidden.** What answers a screen reader has to stand before `show`. A run that nobody
  looks at never calls `show`, and reads its picture back.
- **`present` waits for the screen**, unless `waitScreen(false)` says otherwise. A driver that
  queues frames can wait in the first call that draws the next one instead (recalled, not measured).
  - Where the driver says that it waits for none, `present` counts the time of one frame itself. So
    your loop needs no pause of its own. A window that was never shown waits for nothing.
  - A driver can say that it waits, and not do so. Then `present` counts the time too, after 30
    frames in a row that each came within a fifth of their time.
  - Read a picture back before `present`. What stands behind the window afterwards is the choice of
    the driver.
- **A window that stands still calls `awaitEvent`** in place of `takeEvent`. It then draws nothing
  until something happens.
  - So does one that nobody sees: ask `isSeen` once in each frame. It is `false` where the window is
    hidden, minimised or covered whole. Windows and X11 tell nothing of a covered one. On Wayland
    the compositor decides whether it tells either.
- **`rename` changes the title** of a window that stands open.
- **Set `kind` of an event last** where a script makes one. Each other field begins with the same
  number, so a write to that field clears it.
- **`event.key.scancode.toScancode.toCode` gives the name of a key as a page does**, such as `KeyP`
  or `ArrowLeft`. One file of settings then binds the keys of both.
- **Call `startTextInput` of `glazier/sdl3` before a person types into a field of your own.** Keys
  come as keys alone until then. A field of `glazier/fields` does it itself.
- **A texture shows pixels as an opaque canvas of a page does**, on the same pixels of the screen.
  Give one number for each pixel, with red in its lowest byte and the first row at the top.
  - Ask that canvas for its context with `{alpha: false}`. One with an alpha is smoothed in coarser
    steps, and parts from the window by up to 10 of 255.
  - Its box is in pixels of layout. `initTexture(is_smooth = false)` keeps each pixel a square, as
    `image-rendering: pixelated` does.
  - `fill` of the same size takes no new room, so one texture shows a film.
  - `draw` and `fill` put back each setting of OpenGL. A scissor of yours cuts the picture, and so
    does your mask of colours.
  - A canvas of yours takes the picture too, where it is as large as the window.
  - Each edge and size of the box stays within 32,767 pixels of the screen. `draw` stops the program
    past that, as a picture of 512 px does at 64 times its size.
  - Its window has to stand open. A texture that outlives it is refused.
- **A pane draws what you add, in that order, over what stands in the window.** It knows no button
  and no list. Each place is in pixels of layout, and each pixel is one that a page shows.
  - Add everything in each frame. What was inked before stays on the card, so a frame that shows the
    same costs little.
  - `StyleBox` holds the background, the border, the corners and the shadow of an element. The
    border stands inside the box, as `box-sizing: border-box` has it.
  - `addHalo` draws a ring under text, as `stroke` with `stroke-linejoin: round` does, and
    `addShade` its soft shadow, as `text-shadow` does. Add the text after either one.
  - `moved` takes a box or a text on from where it stands, as `transform: translate` does. So a tip
    can glide, and can end between two pixels. Give a box, its text and its shadow the same way.
  - `addTextTurned` turns a line about a place in the window, as `rotate` does, by so many degrees
    clockwise. Letters are inked anew for each other turn, so it is for a mark or a few words.
  - `addRectangle` draws what `rect` of an `svg` draws: its edges stay between two pixels, and its
    border stands astride them. So it is for what you measure in your scene.
  - `cut` shows what you add inside a box alone, and `fade` makes one picture of it that lets
    through what is below. One can stand inside the other.
  - Lay a line out again where `followScale` changes the scale. The pane refuses one of another
    scale.
  - Add things after you took the events of a frame. What you add before a new size of the window
    stands by the old one in that frame.
  - A box can be far larger than the window, as the ground of a long list in a `cut`. So can a
    shadow that dims all around a part, by a spread of 9,999 px. A line can end far outside, as in a
    graph that a person magnifies.
  - A graph that slides by whole pixels of the screen keeps its ink, and only what comes into sight
    is inked. One that slides by part of a pixel is inked anew in each frame. So round its way, as
    `round(way * window.scale) / window.scale` does.
  - A circle stays within 32,000 pixels of the screen, and a shadow ends within as many from its
    box. The pane stops the program past that, and where a blur is below zero or past 160 pixels.
  - A place or a size that is no number draws nothing, and a style with such a number counts it as
    zero. A picture stops the program there.
  - Call `clear` after an error that skipped `draw`. What was added before shows in the next frame
    else.
  - The pane puts back each setting of OpenGL, and heeds your scissor and your mask of colours.
- **`window.view(frame)` lets OpenGL draw in one box of the window**, and puts back its canvas and
  its cut after that. `frame.within(x, y)` says where in that box a pointer stands.
- **`ask` opens the dialog of the system, and `answer` gives what the person said.** Call `answer`
  once in each frame. A person can dismiss the dialog, and a system can have none.
  - One question stands at once. `ask` gives `false` while another one waits.
  - A name that a person types without an ending comes without one.
- **One window for each program**, since the events of all windows come on one queue.
- **On a page, these parts fail the build**, because its browser has the window, the dialog and the
  elements. `within` alone serves a page too.
- **`PACKAGES` of `glazier/builds` lists the packages of Ubuntu that a window needs.** Copy the
  names into `system` of your build script, which imports no package.
- **`fetchFaces` takes font faces from the store of the repository.** A `.woff2` also lands as
  `.otf` or `.ttf`, since a window reads no packed one.
  - The bold and the slanted form are files of their own, so name each that you draw.
  - Their licence lands beside them, and goes along wherever the folder goes.
  - A `.woff2` with outlines of TrueType is refused. The store has none, and gives those as `.ttf`.
- **`handWindows` writes `build/windows/<name>/`, and a zip of it beside.** The runner starts the
  program from that folder on real Windows (`GUIDE.md`, How to run programs on Windows).
  - Glazier adds the licence of each part that it brings, and that of the repository.
  - Each folder and each licence has a name of its own. A folder that holds `build/windows` itself
    is refused.
  - The version of the zip is that of your nimble file.
  - The program is not signed, so Windows warns a person before its first run.

### Text

- **Give the page `text-rendering: geometricPrecision`.** Chromium on Linux bends letters to the
  pixels of a coarse screen else, and a line then has another width.
- **Lay a line out once, and keep it** until its text, its style or the scale of the screen changes.
  A line that you lay out again takes no new room.
- **`width`, `height` and `baseline` are those of the box on the page**, in pixels of layout. Each
  letter stands on the baseline, at its `x`.
- **Set a letter at the nearest quarter of a pixel of the screen, as the browser does.** There
  `floor(4 * x * scale + 0.5)` counts the quarters. The baseline stands at a whole pixel.
- **A height is a multiple of the size (`line`) or in pixels (`height`)**, as `line-height` has
  both. With neither, a line is as high as its font faces ask for, even where it holds no letter.
- **Blanks count as one, and as none at both ends of a line.** So put a blank between two lines that
  you set beside each other yourself. `is_typed` lays out the text of a field: each blank counts
  then, and the forms that you named in `read` stay out.
- **Split a text at its line ends first, if you want to keep them.** A line end counts as a blank.
- **Put a font face first that has your letters with marks**, as Noto Sans. A browser draws `ễ` by
  letter and mark where the first font face lacks it. Glazier takes the next font face, which can
  make the line higher. Commit Mono lacks 58 such letters.
- **A font face stops the program as it is read where glazier cannot set it right.** Inter,
  JetBrains Mono, and each one that is variable or made of bitmaps are such font faces.
- **Text goes from left to right.** Arabic comes out in letters that stand alone, and a mark over a
  letter stands after it. Thai breaks nowhere within words.
- **Nine letters with a mark part from the page in Noto Sans**, as `ṅ`. Their mark stands a fraction
  of a pixel away.
- **On a page, each of them fails the build**, and names what sets text there.

### Letters and shapes

- **A pixel is coverage from 0 to 255, and the program blends its own colour with it.** `levelInk`
  gives the contrast that the browser gives that colour.
- **Keep the pixels of a letter.** They are the same at the same size, quarter of a pixel and level.
- **A patch has any size and any place.** It shows the part of the shape that stands there, so a
  large panel can be drawn at once or in strips. That holds for a shadow too.
- **A letter over 256 px parts from that of the browser.** A browser draws such a letter without
  contrast, and glazier with it. Up to 1,390 of its pixels part, by up to 66 of 255.
- **A place past 32,767 px stops the program**, and so does one that is no number. Where a line
  passes behind the eye, cut it first. A pane cuts its lines itself.
- **A box takes a radius as a style sheet does**, and at most half of its shorter side. A box with
  no width or no height draws nothing.
- **Keep one `Area` for all calls**, and one for each thread that draws. The examples name the
  global `ROOM`, because `AREA` hides the type in `new Area` and in `Area()`.
- **`Kerning` takes 36 KB and `Alternates` 86 KB.** Keep each as a global or on the heap, because
  the stack of some threads is too small for them.
- **These are the pixels of Chromium on Linux, where it opens no window.** `PROVENANCE.md`, Where
  the page and the window still part, lists each difference. A desktop can have its browser fit
  letters to the pixels, or give them coloured edges. A browser on Windows or macOS lets its system
  draw letters.
- **`kerning` and `alternates` are for a program that sets its text itself, in each frame.** With
  `lines` you need neither.
  - `kerning` moves no pair with a letter past ASCII. Its header names three rare moves that are
    passed over too.
  - `alternates` joins no letters as `fi`, which a browser does unasked. Give the page
    `font-variant-ligatures: no-common-ligatures`, and both stand alike.
  - Say `is_spaced` where letters have room between them. A browser leaves `calt` out there.
- **A font face can state a rule that `read` of the alternates does not know**, as Inter does. It
  then stops the program as it is read.
- **A line of more than 512 glyphs keeps each letter as it stands.**
- **On a page, each of them fails the build**, and names the style that does it there.
- **Pass on the notice of Skia** (`src/glazier/NOTICE.md`) with a program that draws letters or
  shapes. Its code is a port of Skia.

### Controls

A page gets its buttons from the browser: what a press is, where `Tab` goes, and when a ring shows.
A window gets the same from here. Nothing is drawn, so each look stays yours.

```nim
import glazier

var
  controls: Controls  # One for each window.
  top_rows = 0.0  # How far rows went, which you keep.

while is_open:
  window.followScale
  while controls.takeEvent(window, event):
    if isActed(event): continue  # Key that a person set wins over control in focus.
    if controls.take(window, event): continue
    scene.take(event)  # What no control took.
  controls.begin(window)
  controls.sheet("panel", (20.0, 20.0, 260.0, 400.0)):
    let save = controls.press("save", (36.0, 36.0, 120.0, 32.0))
    pane.drawButton(save)  # Look is yours, by `is_held`, `is_over` and `is_ringed`.
    if save.is_pressed: saveScene()
    let frame: FrameLaid = (20.0, 80.0, 260.0, 340.0)
    controls.part("rows", frame, height_rows, top_rows):
      pane.cut(frame):
        for i, row in rows:
          let box: FrameLaid = (36.0, 80 + 24 * float(i) - top_rows, 200.0, 24.0)
          if controls.press("row", box, KindControl.Name, index = row.id).is_pressed: select(row)
  controls.finish
  window.showPointer(controls.shape)  # Beam over a field, and the hand where you ask for it.
  window.draw(pane)
  window.present
```

A window that rests takes the first event of each round by `controls.awaitEvent`:

```nim
  var is_waiting = not scene.isMoving  # It waits for nothing while controls move.
  while (
    if is_waiting: controls.awaitEvent(window, event, 1000)
    else: controls.takeEvent(window, event)
  ):
    is_waiting = false
    if not controls.take(window, event): scene.take(event)
  if controls.isMoving or scene.isMoving: draw()  # As above, from `begin` to `present`.
```

- **Take events through `controls.takeEvent`**, in place of that of the window. It stops at a press,
  so the next frame answers that one before any later act. Draw that frame.
- **Hand each event to `controls.take`**, and leave it to your scene where the answer is `false`. An
  event that you act on yourself goes to neither. It stops your program where a press still waits
  for its frame, as after `window.takeEvent`.
- **Declare each control in each frame, in the order in which `Tab` goes on.** A later one stands
  over an earlier one. Declare those out of view too, since `Tab` brings them in.
- **An act is answered by the boxes of the last frame**, because the person acted on what it showed.
- **A name stands for its control from frame to frame.** Give rows of one name an `index` that stays
  with its row, as a number of its own. With its place in the list, a row that leaves hands its name
  to the next one, and a press then reaches the wrong row.
- **`KindControl` says which keys press it.** `Button` takes `Space` and `Enter`, `Tick` takes
  `Space`, and `Link` takes `Enter`. `Name` takes the pointer alone, and `Tab` goes past it.
  - Declare your scene as a `View`, before each other control, where `Tab` has to stop at it. The
    pointer over it stays with the scene.
- **A `group` holds choices of which one is chosen**, as radio buttons of a page. `Tab` stops at it
  once, and each arrow chooses the next one or the one before. Say which one is chosen, and choose
  the one that was pressed.
- **A slider gives back the value that you go on with**, and where the `middle` of its handle stands
  then. Draw the handle there, `thumb` pixels wide, and it stands under the pointer that drags it.

  ```nim
  controls.group("pictures"):
    for picture in pictures:
      let answer = controls.press(
        "picture",
        picture.frame,
        KindControl.Choice,
        index = picture.id,
        is_chosen = picture.id == chosen,
      )
      if answer.is_pressed: chosen = picture.id

  let turn = controls.slide("turn", (20.0, 300.0, 216.0, 20.0), colours, least = 0.0, most = 1.0)
  if turn.is_changed: colours = turn.value  # In each frame of drag.
  if turn.is_ended: keepStep()  # Once for one drag, and once for each key.
  ```

  - Take the value at each change, and not at the end alone. The slider goes on from what you give.
  - A drag that comes back to where it began ends with no step, since nothing changed.
  - Ask `controls.isDragCut` after `finish`, and keep the step then. It says that a slider left
    while somebody dragged it, as where a panel shuts. No frame declares that one, so none tells its
    end.
  - Give a `step` where not each value counts. It counts from `least`.
- **Draw a control as pressed in where `is_held`**, as `:active` of a page does. It stays so while
  the pointer leaves with the button down, and `Space` and a finger hold one that no pointer stands
  over.
- **A `sheet` takes the pointer from what it covers.** A `part` scrolls what it holds, and cuts it.
  - Write another place into its `top` to move a part yourself, as by a bar that you draw.
  - Ask `answerPart` for the ring of a part. It takes the keyboard where no control in it does.
  - Declare a `sheet` inside a part, after its rows, for a heading that stays at its top. The rows
    under it then get neither the pointer nor a finger, and the wheel over it still moves them.
  - Where `Tab` has to reach that heading before its rows, declare it first, and the rows inside
    `controls.cut(frame)`. It cuts them for the pointer, as `pane.cut` cuts what you draw.
  - Call `controls.shift("rows", top_rows, by)` where rows above what shows grew by so many pixels.
    What shows then stays in place, and a turn of the wheel under way goes on. Your own write to
    `top` ends it.
- **Give a `radius` to a press, a sheet, a field or a list whose corners are round.** The pointer
  then meets what stands under each corner, as on a page.
- **Give a sheet a `rank` where `Tab` goes in another order than the sheets stand in**, as
  `controls.sheet("drawer", frame, rank = 2)`. Declare the lowest sheet first. `Tab` comes to lower
  ranks first, and what stands on no sheet has rank 0. A page has this by `z-index`.
- **Draw the next frame while `isMoving` says so.** A window that rests asks it after each event. It
  says `true` where any control would look otherwise, as where the pointer comes over one. It says
  so once more after a press, since your answer can change what the same frame drew before.
  `controls.awaitEvent` waits only where it says `false`. So a press is answered at once, and an act
  behind it is not left for the end of a rest.
  - It says nothing of a tip, whose delay is yours. While `rested` is above zero and below that
    delay, let `controls.awaitEvent` wait for the rest of it alone, and draw then.
- **Call `blur` after a press by the pointer where the keys belong to your scene.** A browser leaves
  the keyboard on the pressed button, and then `Space` presses it again.
- **Ask `isPointerTaken` before your scene shows what is under the pointer.**
- **Ask `controls.presses` right after `take` of a press on words that you draw.** It counts one,
  two, three and then one again. So the second press can mark a word, and the third one all.
- **This says which control was pressed, and never what that does.**

### Screen readers, and scripts that drive a window

A browser tells a screen reader what stands on a page. `controls.standing` lists the same for a
window, in the order of `Tab`.

```nim
if speech.isHeard:  # It makes a new list at each call, so call it where somebody listens.
  for one in controls.standing:
    speech.add(one.name, one.index, one.form, one.shown, one.holder)  # Words of it are yours.
```

- **Each row has the name and the `index` that you gave**, its box, and what holds it. It also says
  whether it is grey, chosen, in focus or under the pointer. Sheets, parts and groups have rows too.
  - It holds no words for a person. You say what each control is called, in the language of your
    window.
  - An open list has a row for each `Entry` that shows, after all others. Its `index` is its place,
    its `name` is that of its list, and `is_lit` tells which one Enter takes.
- **`controls.focused` is the one that has the keyboard, and `controls.under` the one under the
  pointer.** Each is none where nothing is. `under` names a sheet or a part where no control stands.
- **Answer what a reader asks by these five calls.** The next frames answer each one as if a hand
  had done it, and a test of your window can use them too.

| A reader | You call | What comes of it |
| --- | --- | --- |
| presses a control | `controls.click("save")` | `is_pressed`, and the keyboard goes there |
| gives the keyboard | `controls.focus("save")` | `is_focused`, and it comes into view |
| writes a text or number | `controls.write("name", "Point a")` | `is_changed` and `is_ended` |
| moves a slider or a number | `controls.stepBy("speed", 1)` | the same, all steps as one act |
| takes an entry of an open list | `controls.takeEntry(2)` | the `index` of that list |

- **`click` opens a list, and shuts one that is open.** A field, a slider and a scene get the
  keyboard alone.
- **A click waits until your answers to the acts before it show.** So two clicks in one round are
  two presses, each in a frame of its own.
- **Ask between two frames, or in one.** Between `takeEvent` and `take`, an ask stops the program,
  since a frame has to answer it before the next event.
- **A field says `start` and `until`**, the bytes between which its text is marked. The caret stands
  at `until`. `fields.shown(field)` is the text that it shows, also for a number.

### The shape of the pointer

A browser turns the pointer as it passes over a field or a link. `controls.shape` says the same for
a window, and `window.showPointer` shows it. Call both in each frame, after `finish`.

```nim
let save = controls.press("save", (36.0, 36.0, 120.0, 32.0), shape = PointerShape.Hand)
```

| Shape | `cursor` of a page | Shows by itself |
| --- | --- | --- |
| `Arrow` | `default` | over each control that the other rows do not name |
| `Hand` | `pointer` | over a `Link` that is not grey |
| `Beam` | `text` | over a field of text or of a number that is not grey |
| `Across` | `ew-resize` | while a drag moves a number, wherever the pointer goes |
| `Down` | `ns-resize` | nowhere: it is for an edge that a drag moves up or down |
| `Free` | `move` | nowhere: it is for a thing that a drag moves any way |

- **Give a `press` any other shape by `shape`**, as a style sheet gives `cursor`. It counts for a
  grey control too, as on a page. So give that one the arrow, if you want it there:
  `shape = if is_enabled: PointerShape.Hand else: PointerShape.Arrow`.
- **`controls.shape` holds between two frames too.** A window that draws nothing for a motion of the
  pointer calls `showPointer` right after `take`.
- **A slider or a number keeps its own shape while it is dragged.** Else the topmost control under
  the pointer says it, whatever a button holds.
- **Show your own shape over your scene, and while a person turns it.** `isPointerTaken` tells both,
  as on a page whose scene catches the pointer (`setPointerCapture`):
  `window.showPointer(if controls.isPointerTaken: controls.shape else: PointerShape.Arrow)`. With
  `controls.shape` alone, a drag of the scene shows the hand or the beam of each control that it
  passes. A page that does not catch the pointer does so too.

### Fields of text

A page gets its fields from the browser. In a window, `glazier/fields` answers as they do: a press,
a drag, a second and a third press, each key, the clipboard, and undo. A field stands among the
controls, and you draw it.

```nim
var
  fields: Fields  # One beside controls of window.
  name = "Point a"

let field = fields.text(controls, "name", (20.0, 20.0, 200.0, 28.0), FACES, STYLE, name)
if field.is_changed: search(name)  # At each letter.
if field.is_ended: keepName(name)  # Once at Enter, or as keyboard leaves it, where it changed.
if field.is_entered: run(name)  # At Enter, whatever it holds.
pane.addBox((20.0, 20.0, 200.0, 28.0), GROUND)
pane.cut(field.frame):
  pane.addBox(field.marked, MARK)
  pane.addText(FACES, fields.line(field), field.x, field.y, INK)
  pane.addBox(field.caret, INK)
```

- **The text stays yours.** The field reads it in each frame, and writes it where the person changed
  it. Where you write it yourself, the caret goes to its end, and undo forgets that field.
- **Declare a field that its part scrolled out of view too.** It keeps the keyboard there, and the
  part comes back to it at the next letter.
- **Draw all three parts in each frame.** A box that has nothing to show has no width, as the caret
  has for each second half of a second.
- **Ask `controls.isTyping` before a plain letter does something in your program.** It is `true`
  while a field has the keyboard. Ask it as you take the event, since each act can change it.
  `controls.take` keeps such a letter from your scene by itself.
- **Draw the next frame while `controls.isMoving` says so**, as for each control.
  `controls.awaitEvent` ends its wait where the caret blinks.
- **Call `controls.focus("name", is_marking = true)` to give a field the keyboard with all its text
  marked.** The next letter then takes its place. Without that word, the caret stands where it was.
  - Call it once, and not in each frame. It marks all again each time, so the next letter would take
    the place of the one before.
- **Ask `fields.isEditCut(controls)` after `finish` where a field can leave while somebody edits
  it**, as where a panel shuts. No frame declares it then, so its `is_ended` never comes. Keep the
  step of your own undo then, since you have each letter already.
- **`Escape` gives back the text that the field had, and leaves it.** A page does nothing then.
- **`bytes_most` is the most bytes that a person can bring the text to.** A letter that does not fit
  is refused, and a paste is cut between two letters. What was marked goes all the same, as on a
  page.
  - No field takes more than 63 bytes unless the build says so: `-d:glazier.bytes_typed=128`. A
    longer text of yours is shown cut, and cut for good once somebody edits it.
- **The text keeps 4 pixels from either side.** Give another `inset` where your field has more room.
- **Keep one `Fields` for each window, beside its `controls`.** One undo goes through all of its
  fields, and gives the keyboard to the field that it changes. Another window stops the program at
  its first field. Draw `fields.line(field)` in the frame that gave you that `field`.
- **Leave `startTextInput` alone.** The controls ask the system for text while a field needs it.

### Fields of numbers

A field of a number answers all that a field of text does, and three acts more. A drag along it
moves the number. Each arrow goes to the next multiple of `step`, and so does each turn of the wheel
over a field that has the keyboard.

```nim
func inFigures(number: float): string = formatFloat(number, ffDecimal, 2)

let field = fields.number(
  controls, "width", (20.0, 60.0, 80.0, 28.0), FACES, STYLE, width, inFigures, step = 0.5
)
if field.is_changed: width = clamp(width, 0.0, 100.0)  # At each letter, step and move of drag.
if field.is_ended: keepStep()  # Once act is over, for one undo of yours.
```

- **Draw it as a field of text**, by `fields.line`, `marked` and `caret`.
- **The number stays yours, and so do its bounds.** Hold it to them where `is_changed`. A drag shows
  at once what you made of it, and goes on from there. What somebody types shows it once they press
  `Enter` or leave, since a number can pass a bound on its way to a longer one.
  - An open field hides a number that you set meanwhile too, and shows it once the person leaves. An
    arrow goes on from the number that shows.
- **Give each object an `index` of its own**, where one place shows the number of whichever object
  is chosen. Under one name, a letter that comes as you change the object lands in the new one.
- **Take `field.number` where a typed number counts only once it is done**, as where each letter
  would move a camera. Then hand over your number in each frame, and leave what the field makes of
  it.

  ```nim
  var metres = camera.distance
  let field = fields.number(controls, "distance", frame, FACES, STYLE, metres, inFigures)
  if field.is_dragged or field.is_ended: camera.setDistance(field.number)
  ```

- **You say how the number is written.** `write` has to give text that a number field takes: digits,
  a sign, a point, a power of ten. Draw the word of a unit beside the field.
  - Text that somebody typed stays as it is, while you hold its number. So 1234.56 reads so, though
    you would write 1235. Two numbers count as one where they part by a ten-millionth at most, as
    12,345,678 and 12,345,679 do.
  - Write as many figures as you keep. Where you round to halves and write hundredths, each small
    move of a drag is rounded away, and the number stands still.
  - Where your text says no number, steps and drags go on from your number, and nobody can edit it
    in part.
  - Write a point in every language, since text is read so. A person who types `0,5` gets 5.
  - `write` is asked only where the number changed. Give the field another name where your language
    changes, as `"width en"`, and its text is written anew.
- **Text that says no number leaves your number alone**, as an empty field or `1e` does. Your number
  shows again at `Enter`, and once the field is left.
- **A press opens the field with the whole number marked.** So the next letter takes its place. A
  press takes the keyboard from any other control at once, and a drag gives the field none.
- **Each step of an arrow or of the wheel ends as it comes**, and so does a drag once its button
  lifts. One undo of your program then takes back each of them. Steps that come between two frames
  end as one.
  - Compare your number before you keep such a step. At a bound of yours, `is_ended` comes though
    the number stayed, since the field knows no bounds.
- **`fields.isEditCut` speaks for a drag too**, where the field leaves in its middle.
- **Letters that no number goes on with are left out**, one by one. So a pasted `1.2.3` lands as
  `1.23`, and `1,5` as `15`.

`glazier/numbers` holds the rules alone: which letters a number field takes, which number a text
says, and where a step leads. A page needs them where its field lacks one, as for a drag.

### Lists that open

A list shows one of several names, and opens to let a person choose another one. It behaves as
`<select>` of a page does. You draw both the field and the open list, so their looks are yours.

```nim
var lists: Lists  # One for each window, beside its controls.

# In each frame, where the field stands:
let list = lists.choose(controls, "operation", (20.0, 60.0, 200.0, 28.0), NAMES, chosen)
if list.is_changed: chosen = list.index
pane.addBox((20.0, 60.0, 200.0, 28.0), if list.press.is_ringed: LOOK_RINGED else: LOOK)
if list.index_shown >= 0:  # None can be chosen, where you gave -1.
  pane.addText(FACES, lineOf(NAMES[list.index_shown]), 28, 63, INK)  # Line that you laid out.

# After the last control of the frame:
let open = lists.open(controls, (width, height), height_row = 24.0)
if open.isSome:
  pane.addBox(open.get.frame, LOOK_LIST)
  pane.cut(open.get.frame):
    for row in lists.rows(open.get):
      if row.is_lit: pane.addBox(row.frame, LOOK_LIT)
      pane.addText(FACES, lineOf(NAMES[row.index]), row.frame.x + 8, row.frame.y + 1, INK)
```

- **The place of the chosen entry stays in your variable**, as the value of a slider does. Give -1
  where none is chosen.
- **Draw the entry at `index_shown` in the field.** While the list stands open, that is the entry
  which a key lit last, as on a page. Your own choice changes once the list shuts.
- **Call `open` once in each frame, after the last control.** So the open list stands over all of
  them, and nothing under it gets the pointer. A program that forgets it stops, and the message says
  so. It also stops where a control other than a `press` comes after `open`.
- **`greys` names the entries that nobody can choose**, as `[false, true]`. They show, and the keys
  and the pointer go past them. Each entry past its end can be chosen.
- **A row says all that its looks need**: `index`, `frame`, `is_lit`, `is_chosen` and `is_grey`.
  Draw two lines of text in it if you like, and give `height_row` the room for both.
- **Hand over a routine where the names are many, or cost time to make.** It is asked only as a
  person types letters:

  ```nim
  let list = lists.choose(
    controls, "operand", frame, objects.len, proc(entry: int): string = objects[entry].name, chosen
  )
  ```

- **The list stands right under its field, or over it where it fits only there.** It stays inside
  the window, and shows at most 20 entries, or `rows_most`. It is as wide as its field, or `width`
  where that is more.
- **The wheel, a finger and the keys scroll the list, and a bar is yours to draw.** `top` and
  `height` of the open list say how far it is scrolled, and how tall it is as a whole. A press that
  you declare after `open` stands over the list, and leaves it the keyboard:

  ```nim
  let bar = controls.press("bar of list", frame_bar, KindControl.Name)
  if bar.is_held: lists.scrollTo(controls, topFor(controls.place.get.y))
  ```

- **A reader of the screen opens a list by `controls.unfold("operation")`.** Then
  `controls.takeEntry(3)` takes an entry of it, and the next frame tells `is_changed`. It gives
  false where no list is open or about to open.
- **While a list has the keyboard, each letter is for it.** So ask `controls.isTyping` before you
  take a plain letter for your own, as with a field of text.

What a person does, as on a page:

| On a shut list | It |
| --- | --- |
| press, `Enter`, `Space`, `F4`, `Alt` with an arrow up or down | opens the list |
| an arrow | chooses the next entry, or the one before |
| `PageUp`, `PageDown`, `Home`, `End` | go three entries, or to either end |
| letters | choose the next name that begins so; letters within one second count as one word |

| On an open list | It |
| --- | --- |
| the pointer, an arrow, a page key, `Home`, `End`, letters | light an entry, and change nothing |
| a button that lifts over an entry, also after a drag from the field | takes that one |
| `Enter`, `Tab` | take the lit entry, and the keyboard stays |
| `Escape`, a press or a wheel beside the list | shut it, and take the entry that a key lit last |

### What scrolls, and what is typed

Both modules hold rules alone. They open no window and read no clock. A page gets both from its
browser, and needs neither. A `part` of the controls scrolls by the first one already.

```nim
import glazier/scrolls

var scroll: Scroll  # One for each window, since one part moves at once.

scroll.ask(scroll.goal + none(uint32).pixelsTurn(height), Mover.Wheel)  # One notch, on Linux.
scroll.land(finger, x, y, now)  # Seconds of one clock, as those of each event.
scroll.move(finger, x, y, now)
if scroll.lift(finger, height_window, now): press(x, y)  # It was tap.
let top = scroll.step(now, least = 0.0, most = height_whole - height)  # Once in each frame.
```

- **You say which part is under the pointer or the finger**, since you laid it out. Call `rest` with
  the place of a part before you move another one.
- **Draw the next frame while `isMoving` says so.** It does so too once a finger moved the part.
- **Ask from `goal`**, and not from where the part stands, so that quick turns of the wheel add up.
- **The wheel does nothing while a finger moves the part, or while it runs on.** A key ends a run,
  and takes the part from a finger until it is where the key sent it.
- **A part follows the first finger alone.** A second one moves nothing, and neither is a tap then.
- **`Turns` keeps one run of the wheel with one part.** So a field of a number that comes under the
  pointer keeps its number.
- **A part moves up and down alone.** For one that moves sideways, keep a `Scroll` of its own, and
  give it each place the other way round: `row.land(finger, y, x, now)`. Hand each finger to both,
  and each one moves by its own direction.

```nim
import glazier/typing

let after = typed.struck(Stroke.EraseLeft, is_marking = false)  # Control with backspace.
steps.note(field, typed, after, Edit.EraseWord)  # Each change of text, so undo can take it back.
```

- **`glazier/fields` does all of this for a window.** Take this module alone where you have a field
  of your own.
- **You edit the text.** This says where a word ends, and what an undo gives back. `insert` puts
  text in place of what is marked.
- **Call `note` for a change alone.** `toEdit` gives the `Edit` of a stroke, and none for a stroke
  that only moves the caret.
- **Call `close` when the caret moves, or when the field loses the keyboard.** Else one undo takes
  back what was typed on both sides of that.
- **Set `-d:glazier.bytes_typed=128`** where a field holds more than 63 bytes. A longer text is cut
  between two letters.

### Files

- **The compiler refuses a call that drops the outcome.** It is `none` where the file is whole.
- **The old file stands until the new one is whole.** So it outlives a full disk, and a film that
  nobody finishes. The new bytes stand beside it until then, as `glazier_1.part`.
- **A program that is killed leaves one whole file.** Most often that is the old one or the new one,
  at the path. Some old files are written over instead, so the path can hold a mix of both. The new
  one is then whole as `glazier_1.part`.
  - A file with a second name is written over. So is one that has another owner or group than its
    writer, or attributes, where the system is Linux.
  - So is each file on macOS, one behind a link on Windows, and one whose folder takes no new file.
    In that last case, `glazier_1.part` stands among the temporary files.
- **Nothing removes `glazier_1.part` after a kill**, or after a `quit` with a save under way. Nor
  can a save remove it from a folder that takes no more changes by then.
- **A save outlives the loss of `glazier_1.part`.** Where something removes it during the save, the
  end writes it once more, if the disk has room for that.
- **A refused save leaves the new file where nothing else is whole.** It then stands as
  `glazier_1.part`, and an old file at the path means that the new one is gone.
- **A link stays a link**, and a file keeps its rights and its owner. A file that you may not write
  is refused.
- **`initSave(path, is_private = true)` makes a file that its writer alone may read**, from its
  first byte, for a password or a private text. It replaces a plain file or a link at the path, and
  never follows that link. On Windows it changes nothing, since a file there takes the rights of its
  folder.
  - A disk that keeps no rights, or gives each file to somebody else, refuses the save. So does a
    folder that all share, where the path is a name of another person.
  - On macOS a list of the folder can let others read the file. Nobody tried that here.
- **Pixels are bytes or numbers.** Three bytes make a pixel, as `GL_RGB` gives them. Or one
  `uint32` does, with red in its lowest byte and an alpha that nobody reads.
- **The program stops where the pixels do not fill the picture.** So a buffer that is too short, or
  one with a byte of alpha, never makes a wrong file.
- **A film keeps one frame in memory, however long it is.** An equal frame adds one row to the file.
- **A frame stands for 11 to 65,535 ms**, and any other time stops the program. A browser shows a
  shorter frame for 100 ms.
- **A film ends once, and holds one frame or more.** The compiler refuses a frame after `finish` in
  the routine that owns the film. Where the film is a global, a `var` parameter or part of a
  closure, write `film.move.finish`. A frame after that stops the program.
- **`none` says that the disk took each byte**, where the system tells it. A full disk is named,
  however small the file is.
- **Read back with a pack alignment of 1** (`GL_PACK_ALIGNMENT`), so that no gap stands between
  rows.
- **On a page, all three writers fail the build**, because the browser writes the file there:
  `canvas.toBlob(take, "image/png")` for a picture, and `MediaRecorder` for a film. Any other file
  goes to a person as a `Blob`.

### Shown words

A program keeps each word that a person reads in one table (Article XIII). `glazier/literals` finds
a word that stands outside it, and `glazier/words` shows which box would cut a longer one.

```nim
import glazier/literals

const CONVENTIONS = Conventions(
  calls_showing: @[("toast", 0..0), ("make", 2..2), ("gui.", ARGUMENTS_ALL)],
  calls_naming: @["byId"]
)

for (line, text) in readFile("src/menu.ts").wordsScript(CONVENTIONS):
  echo "src/menu.ts:", line, ": ", text  # Build then stops, or suite fails.
```

| Routine | Reads |
| --- | --- |
| `wordsMarkup` | HTML: its texts, its attributes, its style sheets and its scripts |
| `wordsScript` | a script or TypeScript, where it hands text to the page |
| `wordsNim` | Nim, where it hands text to a page or a window |
| `wordsNimWhole` | a module of Nim whose every text reaches a person |

- **Name your own helpers in `Conventions`**, since only the calls of a browser are known. Each
  entry of `calls_showing` says which arguments a person reads, counted from 0. A name such as
  `gui.` takes each routine of that module.
- **A whole sentence counts wherever it stands, and so does text between two tags.** It opens with a
  capital or with a value, and ends with its mark. Three kinds of sentence pass:
  - one for a person who works on the code, as an assertion, an error or a line of the console. Name
    other such routines in `calls_author`;
  - one that code compares, or finds a member by;
  - one that `literals_kept` names.
- **Name a text that is a format or a name in `literals_kept`**, as `PGAS`. It then passes wherever
  it stands alone, in code and in markup.
- **Mark data with `translate="no"`.** Its element then passes, and a browser that translates the
  page leaves it alone too.
- **A token such as `@WORD:Save@` passes**, for a build that fills it from the table.
- **A label that goes through a variable passes unseen.** So read the page once with longer words
  as well. Each text that the table gave then stands between `«` and `»`.

```nim
import glazier/words

const IS_LONG {.booldefine: "works.is_long".} = false  # Page that ships never sets it.

func shown(message: Message): string =
  ## Give words of message, or longer ones to page under test.
  when IS_LONG: message.words.lengthen(is_markup = true) else: message.words
```

- **A word is two letters in a row**, in any script. So `ms` is one, and `×`, `12 / 40` and `𝐦 ∧ 𝐧`
  hold none and never grow.
- **Set `is_markup` where a text holds tags**, so no tag repeats and none counts.

## Authority replicated

- **Letters and shapes:** [Skia](https://skia.org) at its milestone 159, as Chromium draws with it
  on Linux.
- **Font faces, kerning and alternates:** the [OpenType Specification
  1.9.1](https://learn.microsoft.com/en-us/typography/opentype/spec/), for the forms that the
  headers of the modules name. Cubic outlines follow Technical Notes
  [5176](https://adobe-type-tools.github.io/font-tech-notes/pdfs/5176.CFF.pdf) and
  [5177](https://adobe-type-tools.github.io/font-tech-notes/pdfs/5177.Type2.pdf) of Adobe.
- **Lines of text:** Chromium 159 on Linux, in what its pages said and in its sources.
- **Packed font faces:** the [WOFF File Format
  2.0](https://www.w3.org/TR/2024/REC-WOFF2-20240808/), but for tables that it transforms.
- **What scrolls:** Chromium 159, in its sources and in frames of its pages on Linux.
- **What is typed:** Chromium 159 and 161, in what their text fields did on Linux, and in the
  sources of the first one.
- **Pictures and films:** the [Portable Network Graphics Specification, Third
  Edition](https://www.w3.org/TR/2025/REC-png-3-20250624/), for the one form that each writer makes.
- **Shown words:** the [HTML Living Standard](https://html.spec.whatwg.org/) and
  [WAI-ARIA 1.3](https://w3c.github.io/aria/), for the attributes that a person reads, and for how
  tags are read.

## Build and test

From a tree with nothing built, `drive` fetches 16 MB and takes under a minute on 4 cores. It opens
each window on a screen of its own, so it takes no pointer from you.

```sh
nim r koch check                                   # from repository root: every check
nim r koch test contributor/common/glazier         # this project alone, in C and as a script
nim r koch count-costs contributor/common/glazier  # what each wait costs the machine
nim r koch drive contributor/common/glazier        # each suite that opens a window
nim r tools/build.nim system                       # in this folder: the packages that it needs
nim r tools/build.nim windows                      # in this folder: suites, as a person gets them
nim r tools/build.nim wine                         # in this folder: the same windows under Wine
```

This project publishes no page.

## Status

Each part passes its suites in both C builds on Linux, and as a Windows program under Wine 9.0. The
window and its dialog pass on Windows itself too, at each change. Each part but those that write
files or open a window passes on ARM, in an emulator. On a page, those that test words work, and the
others fail the build.

**Unverified:** the other parts on Windows itself, macOS, a real graphics card and a real dense
screen. No project imports it yet.
Unreviewed by a human.
