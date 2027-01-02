# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2027-01-01 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the rulings of the Architect on repository issue 1986. Its
parts come from `contributor/ronri/pga_visualiser`, which built a page and a window from one core
first. There is no vendored source. The modules that draw are ports of source of Skia
(Dependencies).

The name is that of a person who cuts glass and fits it into windows, as each project of `common`
takes a trade.

Each figure below comes from one container, with 4 cores, on 2026-12-28. Those of Ink come from the
same one on 2026-12-31, and those of Text on 2027-01-01. The builds are `-d:release` with Nim 2.4.4,
gcc 13.3.0, zlib 1.3 and Chromium 159.0.8154.112.

## Purpose and limits

**Glazier is meant to give the parts that let one core serve a browser page and a desktop window.**
Nobody can then tell the two apart. Intended. A browser gives a page its letters, its controls, its
files and its words for a screen reader. A window has none of these, so its program has to bring
them.

Eight groups of parts are here. They open a window, draw over its scene, and answer its controls.
They write files, set text, draw letters and shapes, scroll and type, and test shown words.

- **A user brings its own looks, colours and words**, and glazier holds none of them. Presentation
  stays with each user, as repository issue 1986 asks. A default look was rejected, because two
  products would then share a style that nobody chose.
- **Glazier is to say which place or control an input reached, and never what the act means.** That
  belongs to the module for ways of input, on repository issue 1935.
- **A difference between the page and the window is recorded here with its reason.** So nobody finds
  one by surprise.

## Surface

**The umbrella `glazier` is for a program that opens a window, and each other user imports one
module alone.** An import links its library. So a program in the terminal that writes a picture
imports `glazier/pictures`, and links zlib and nothing else.

- Rejected: one umbrella for every user. A program in the terminal would then link the system of
  windows, and need its headers to build.
- Rejected: files that each user copies. Each fix then goes into each copy by hand (Article II.9).
- Cost: a user has to know which module it needs. The table in the header of `src/glazier.nim` says
  it.

**Some modules serve others alone, and the umbrella leaves them out.** So their names can change
with any version.

- `chunks.nim` is for `pictures.nim` and `films.nim`. It binds zlib, writes one chunk of a file and
  packs rows.
- `areas.nim` is for `letters.nim` and `shapes.nim`, and stands on `outlines.nim`, `strokes.nim`
  and `walks.nim`. They hold an outline, draw a line around it, and fill it.
- `tables.nim` is for `glyphs.nim`, `programs.nim`, `kerning.nim` and `alternates.nim`. It reads the
  tables of a font face.
- `programs.nim` is for `glyphs.nim`. It reads the outlines of a font face whose curves are cubic.
- `scripts.nim` is for `lines.nim`. It tells the script of a letter.
- `entries.nim` is for `lists.nim`. It says which entry a key or a letter leads to.
- `markup.nim` and `roles.nim` are for `literals.nim`. They read HTML, and code.
- `pointers.nim` is for `windows.nim` and `controls.nim`, which both export its one type. It names
  the shapes of the pointer. So the rules of the controls link no SDL3 for it.
- `extents.nim` is for `windows.nim`, `textures.nim`, `panes.nim`, `views.nim` and `controls.nim`.
  It holds the arithmetic of sizes.
- `cards.nim` is for `textures.nim`, `panes.nim` and `views.nim`. It compiles shaders, and puts back
  each setting of OpenGL.
- `plans.nim` and `stores.nim` are for `panes.nim`. They say what the card draws in one frame, and
  keep what was inked.
- `faces.nim` is for `builds.nim`. It unpacks a font face of a page.
- `texts.nim` is for `lines.nim` and `typing.nim`. It reads the letters of a text that can hold any
  byte.

**The umbrella also leaves out five modules that a user takes by name.** Cost: their names stand in
no umbrella, so the header of `src/glazier.nim` says where they are.

- A test or a build takes `words.nim`, `literals.nim` and `builds.nim`. No window that runs does.
- `sdl3.nim` and `opengl.nim` bind libraries, and share plain words such as `clear` and `Event`.

## Window

**`openWindow` gives a window of the system with OpenGL 3.3 in it, and everything above it counts in
pixels of layout.** That is the `px` of a page. A person sets a scale of the screen in the system,
as 150%. A browser applies it by itself, and SDL3 only tells it. So each size that the window takes,
and each place of the mouse, passes through `windows.nim`. A program then lays out and points as its
page does.

- **SDL3 counts in units of its own.** They are pixels of the screen on Windows and X11, and points
  on macOS and Wayland. The window asks for each pixel of the screen there too
  (`WINDOW_HIGH_PIXEL_DENSITY`). Nobody ran it on either.
- **It keeps its size of layout on another screen**, about its own middle, as the window of a
  browser does. It also stays whole on that screen, or its new size could give it the scale of the
  first one again. A window that fills its screen keeps the size that the system gave.
  - It goes from scale to scale through whole pixels of layout. Growing its pixels of the screen
    by the share of both scales would round a rounded size again. An odd size would drift by one.
- **Its least size gives way to its screen.** SDL3 holds a window at that size, so `fit` could cut
  none below it, and the window would hide its own edges.
  - Cost: a window that a person drags to a larger screen of the same scale keeps the lowered size
    until the next `fit`.
- **A window with `is_scaled = false` has one size on every machine**, as a film of it needs.
- **The arithmetic stands alone in `extents.nim`**, so its suite needs no window.

**The window is an object with one owner, and closes as that one lets it go.** The compiler refuses
a copy (`test_window_copy_refusal.nim`). Rejected: the bare pointer of SDL3, which three handles
share in `contributor/ronri/pga_visualiser`, so the compiler takes one for another. Each handle has
a type of its own in `sdl3.nim`.

- **It takes its size before it makes its context of OpenGL.** The other order left black each pixel
  past the first size, at a scale of 1.5 on Mesa 25.2.8.
- **It opens hidden**, because AccessKit asks that what answers a screen reader stands before the
  window shows.
- **`openWindow` gives none where the system has no window to give**, and `failure` says why. Two
  causes are met by a person: no screen, and a driver without OpenGL 3.3. The reason is kept before
  anything closes, because the end of a window that is half open makes an error of its own.
- **Its frame buffer has depth and no samples.** A program can draw solid things straight into it.
  One that smooths edges draws on a canvas of its own, as `contributor/ronri/pga_visualiser` does.

**`present` keeps the pace of the screen, also where no driver does.** A driver in software waits
for none, as that of a machine with no card. A loop then drew 3,500 frames in a second under Xvfb,
with Mesa 25.2.8. Now it draws 60, and the processor rests for the other time (2027-01-01).

- It waits for the rest of one frame, by the rate that the screen tells, or by 60 in a second. A
  rate below 20 counts as none. Windows gives 0 or 1 where its driver keeps the rate to itself
  (recalled), and SDL3 passes both on (`SDL_windowsmodes.c`, 3.4.22).
- **It stops to believe a driver that says it waits, and does not.** Under Xvfb, Mesa through EGL
  says so, and 60 frames then took 39 ms. After 30 frames in a row that each came within a fifth of
  their time, `present` counts the time itself. A driver that queues frames gives a few at once and
  then waits, so it stays trusted.
  - Cost: a loop that runs free, and draws for longer than that fifth, is not found out.
  - Cost: each frame reads the clock twice, and the flags, the screen and its rate once. That took
    under 0.3 µs on the machine of a delegate (2027-01-01).
- **It lets a rest of under 1 ms go.** A driver can wait and deny it. Each pause ends a little late,
  so the frames would slip until one missed its screen. On a simulated screen of 60 in a second, 28
  of 900 frames came late without this, and none with it (2027-01-01). No such driver was at hand.
- It waits so too where nobody sees a window that was shown before. SDL3 does not promise that a
  driver waits there, and nobody here tried a minimised window on a real screen.
- A window that was never shown waits for none, since its run reads its pictures back.
- Rejected: a line in `README.md` that each loop has to read the answer of `waitScreen`. The loop of
  that file itself did not.
- Cost: a program that shows its window on such a machine, and wants more frames than the screen
  has, calls `waitScreen(false)`.

**`isSeen` says what the system tells of a window, and no more.** SDL3 marks one that is covered
whole on Wayland and macOS. On X11 and Windows it marks a minimised one alone (read in the source of
3.4.22). On Wayland the compositor decides whether it tells either, and it tells of no window that
the person minimises. A screen with no manager of windows minimises none, so the suite stands in for
that answer.

**Fingers and pens come as themselves.** SDL3 would send the first finger as a mouse too, so two
hints turn that off. A finger comes as a share of the window, so no scale touches it.

**The click that brings a window forward acts in it at once**, as in a browser on Linux and Windows
(recalled). SDL3 drops that click by its own default, and a hint turns that off. The suite holds it
on X11. Wine hands the click over with or without the hint, so nobody saw it on Windows.

**`postEvent` puts an act of a script on the queue that acts of a person come from.** So a scripted
run goes the whole way. It writes the number of the window into the event, because Dear ImGui drops
an event that names no window.

- **It copies a text that a script posts**, and holds it until a later text is taken. SDL3 frees the
  texts that it made itself, and keeps the address alone of any other one. A script whose text ends
  first would leave the window to read memory that is gone.
- **A trap:** each field of an event begins with its `kind`, so a write to a whole field clears it.
  The doc of `kind` says to set it last.
- Cost: one window for each program. The events of all windows come on one queue, and `takeEvent`
  carries each one by the scale of its own window.

**A person can set the scale while the program runs.** On X11 the settings daemon of the desktop
tells it, and `followScale` takes it before the next frame. A suite sets it through `xsettingsd`, a
small daemon of that kind.

- Cost: SDL3 3.4.22 hears that daemon only as a setting changes. `X11_VideoInit` asks for the scale
  before its client of the settings stands. So a window opens at scale 1 on a desktop that tells its
  scale by the daemon alone, until the next change. A desktop that writes `Xft.dpi` too is read at
  once (read in its source, and the first part run, 2026-12-31).
- On Windows the change comes as a message of the system (read, not run).

### Binding

**`sdl3.nim` and `opengl.nim` bind only what a window calls, each through the header of the library
itself.** The C compiler then owns each layout. The flag of a library stands in the module that
needs it, so an import links it.

- **A number that `case` needs is written again, and held to the header.** Each member of an enum
  spells its name of the header, and one assertion for each is derived from that. Verified by a
  break on purpose: `Scancode.Home` moved by one fails the build and names it. Rejected: a table
  beside the enum, as `contributor/ronri/pga_visualiser` has, because the two can part.
- **Every key that a keyboard writes with is listed**, because a user binds the key that it likes.
  That covers the keys of its own that a keyboard of Japan, Korea, Brazil or Apple has. Keys that
  play sound or open mail are left out. So is each event and button that nobody reads yet, and each
  comes as `Other` or `Unknown`.
- **A key has the name that the W3C gives it**, which a page reads as `code`. So `toCode` reads the
  name off the enum, and one file of settings binds the keys of both. The suite holds each name
  against the table of Chromium 159. Rejected: the words of SDL3, since each user would then keep a
  table from one to the other.
- **Both backends of C take the binding.** So a program that needs no Dear ImGui stays in C.
- **Windows exports the calls of OpenGL 1.1 alone.** There each call is a pointer that the driver
  gives once the context stands. The compiler writes that loader only where a program makes some
  call. So `loadEntries` makes one, or a program that draws nothing itself does not link.

## Picture of plain pixels

**`textures.nim` shows plain pixels in the window as an opaque canvas of a page shows them.** A
program gives one number for each pixel, as it does to `pictures.nim`. So one buffer serves the
window and the file. `curator/teacher` draws only such pictures.

Chromium 159 and the window drew the same 80 pictures of 200 by 100 pixels, at five scales, on
2026-12-31. Half of them grew or shrank smoothly, and half kept their squares.

| What | Pixels | Apart by 1 of 255 | By 2 | By more |
| --- | ---: | ---: | ---: | ---: |
| Smoothed | 4,569,632 | 1,343,105 | 5 | 0 |
| Kept as squares | 4,569,632 | 2,128 | 2,177 | 4,869 |

- **Each of those canvases was opaque, by `{alpha: false}`**, as the one of `curator/teacher` is. By
  default a canvas has an alpha. Such a canvas and an `<img>` parted from the window by up to 10 of
  255 where they were smoothed.
  - The browser counts the way between two pixels in 16 steps there. That rule gives each pixel of
    one such canvas within 1 of 255 (Chromium 159 with no graphics card, 2027-01-01).
  - The window keeps the finer steps, which are nearer to the exact rule. Unverified: a browser that
    draws by a graphics card.
- **Each box stood on the same pixels of the screen**, and so did 2,964 boxes more, over nine
  scales. `frameDrawn` takes the rule of Chromium's own source (`layout_unit.h`, `SnapSizeToPixel`):
  - It holds a number in 32 bits, cuts it to 64ths of a pixel, then rounds each edge by itself.
  - A size that comes to nothing is one pixel, where it holds more than four of the 64 parts. So a
    thin line never vanishes.
  - 700 of those boxes were made hard. Edges rounded from their exact place part on 131 of them.
- **A box inside a parent at a fraction of a pixel can part by one pixel.** The browser cuts the
  place of each parent by itself, and `draw` takes one sum. In a review, 15 of 400 such boxes
  parted.
- **A picture is smoothed between four pixels, also where it shrinks.** So does the canvas of a
  page, which keeps no smaller copies. Cost: a picture far below its size flickers as it moves.
- **Squares part only where the middle of a pixel of the screen falls between two of the picture.**
  There the page took the left or upper one in 1,674 of 1,860 cases, and rounding gave it the other
  one in the rest. The shader counts in whole numbers and always takes the left or upper one, so
  each graphics card draws the same squares.
- **`draw` and `fill` put each setting back**, so they stand between any two calls of a program.
  - They turn off what would hide the picture or turn its light, as blending, depth or lines alone.
    The scissor, the mask of colours and the frame buffer stay, because a program can want to cut.
  - Cost: 33 calls of OpenGL for each picture and frame, and two for each capability that is on.
- **A canvas of the program has to be as large as the window**, because the box is counted in that.
  Rejected: the size of the canvas as an argument, since no user draws into a smaller one yet.
- **A texture knows the number of its window.** One that outlives its window is refused, and gives
  nothing back. The card of the next window can use the same names again, so without the number it
  would take a picture of that one.
- Rejected: a copy from one frame buffer into the other, which needs no shader. OpenGL refuses it at
  another size where one of them has several samples for each pixel. A run on Mesa 25.2.8 gave the
  error 1282. The canvas under a scene of `contributor/ronri/pga_visualiser` has such samples.
- Rejected: the alpha of a pixel. The window is opaque, and so is `pictures.nim`. No user asked for
  it (repository issue 1986).
- Rejected: one shader for all textures. It would belong to the window, and a program shows few.

In software on 4 cores, median and slowest of 60 (`-d:release`, 2026-12-31). Each picture was drawn
into 1,280 by 720 pixels:

| Picture | `fill` | `draw` |
| --- | ---: | ---: |
| 512 by 512 | 0.08 and 0.23 ms | 1.9 and 7.5 ms |
| 1,280 by 720 | 0.27 and 0.74 ms | 2.4 and 3.5 ms |
| 1,920 by 1,080 | 0.62 and 2.26 ms | 2.5 and 3.6 ms |

*Checked.* `suite_textures.nim` of `tests/window` reads each pixel back, at each scale (Suites of
the window). It holds the squares against a count on the processor. Five pictures and 60 boxes of
the page stand in `canvases_page.nim`.

Of 74 faults planted one at a time on 2026-12-31, 72 failed a test, and the other two change
nothing. One sets a filter that the shader never asks for. The other lets rows begin at each byte,
where a row of whole pixels does so at each fourth. **Unverified:** a real graphics card, whose
smoothing can round in another way.

## Pane over the scene

**`panes.nim` draws text, boxes, lines and pictures over the scene of a window, in the pixels that a
page shows for the same style sheet.** A program adds them in each frame, in the order that they lie
over each other.

- **It gives the looks of an element, and no control.** `StyleBox` holds what a class of a style
  sheet holds. Rejected: a button or a list here, since each user has its own looks and its own
  ways.
- **`plans.nim` says what to draw, and `panes.nim` gives it to the card.** The first asks neither
  window nor card, so a probe counts it. `stores.nim` keeps what was inked.
- **A program adds all of it in each frame.** Rejected: a tree of things that stay, as a page has.
  It would hold the state of the program a second time, and each change would go into both.

### By what rules it draws

- **Each edge of a box ends on a whole pixel of the screen** (`extents.nim`), and so does its
  border. A border is at least one pixel thick, and its thickness is cut down to whole ones.
- **A round background keeps half the border's thickness off its edge**, under a border that lets
  nothing through. Both soft edges would show through each other else.
- **A border that lets its background through shares one layer with it.** The page cuts that layer
  by the outer edge, and fills all that lies outside of the inner one. `inkOutside` does the same.
- **A shadow leaves out what lies under its box**, and one pixel less on each side under an opaque
  one. A corner of a shadow grows with its spread by the formula of the style sheets.
- **A corner that ends between two pixels leaves a trace of up to 10 of 255 past its edge.** The
  page shows it too, so each such patch is one pixel larger on each side.
- **A thin line of a clear colour gets darker where it meets itself, and so does a thin round
  border.** The page lays each part of a line of one pixel or less over the part before it. So the
  ink of both holds the alpha of its colour. Without that, up to 42 of 255 were missing where a line
  turns back, and up to 18 at a round corner.
- **What a page moves goes from whole pixels to between two.** Chromium sets a box on whole pixels
  first, and `translate` takes it on from there. So `moved` stands beside the box. Rejected: a box
  whose edges fall anywhere. Its size would then be a part of a pixel, which no page gives it.
  - Each sharp edge covers a pixel by 1/256, and a round one goes through the walk of outlines.
  - A sharp box is cut out of its own shadow by whole pixels even so, and a round one by its curve.
  - Under a clear border, the page fills a sharp box, lays the border over it, and cuts both by the
    round edge. Two inks do that here, and the lower one holds how clear the border is.
- **Text that turns is turned after its points are rounded.** Skia rounds the turn to 1/1,024, and
  takes out of the size by how much that stretches a letter. Each step stands in `toPlacing`.
  - A line that goes along an axis stands on whole pixels across it. Any other one stands at
    quarters both ways.
  - The page sets the corner of what it turns on a whole pixel first, but not where the turn is
    none. So the mark of a shut section stands where `addText` puts it, and jumps by half a pixel at
    most as it begins to turn.
- **The shadow of text is placed from where the text stands on the screen**, which is rounded first.
  Each letter casts its own, so they add up where letters stand close.
- **A number that is none draws nothing at a place, and counts as zero in a style.** A canvas leaves
  out such a point, and a style sheet drops such a value. It comes at run time, as where a part has
  no size yet and a program divides by it.

### What is far larger than the window

**A page draws a box, a shadow and a line of any size, so a pane does too.** A spread of 9,999 px is
the usual way to dim all around a part. A long list has a ground of its whole height, and the line
of a graph runs far outside once a person magnifies it. Rejected: to stop the program at a page of a
store, which held such a shape to some 1,000 pixels.

- **A corner that fills more than a page of a store is inked in blocks of 512 pixels.** Only the
  blocks that show are inked, and each has a key of its own. So a large box that moves inks no more
  than what comes into sight. A block that is full or empty takes no room.
- **A side of more than 16,384 pixels leaves its middle out of the ink**, and the card stretches one
  pixel there. So both ends stand where numbers of 32 bits still tell a part of a pixel.
- **A line that slides is inked in blocks of 256 pixels, counted from its own corner.** A block is
  inked whole, past the edge of the window or of a `cut` too, so it serves wherever the line slides
  to. The digest of its places tells a line that slid from a new one.
  - **A line that the last frame did not draw is inked only as far as it shows.** It can be another
    one in the next frame, as a graph that changes. Blocks from the first frame on were tried. One
    curve then changed in a `cut` of 20 by 20 pixels, and the store was full every 39 frames. Ten
    still graphs beside it were inked again each time, for 11 to 15 ms.
    - Cost: a line is inked once more as it begins to slide. It is twice where both inks need more
      pages than the store keeps.
    - The plan recalls the lines of the last frame, and not the store. A store that forgot all would
      else take a line that slides for a new one in each frame.
  - **All blocks that lack ink get it in one go, by the whole line.** Each pixel then is that of the
    line inked whole, as far as the line was not cut. 60 random curves on 1,400 by 900 pixels showed
    it. Rejected: to leave out the parts of a line that never come near a block. It is as fast, but
    0.4% of the pixels stood off by more than 2 of 255. The walk takes its steps from all sides in a
    row, so each of them counts.
  - The digest counts 1,024 places in each pixel. The sum of a place and a way is rounded, so a
    finer digest would take a line that slid for a new one. Each place goes up to the next count at
    a share of 0.4142. At a half, each place on a grid of 1/2,048 pixel could go either way.
  - Cost: a line that slides by part of a pixel is inked anew in each frame.
  - Cost: a frame asks for more of each line. 300 lines that stood still took 0.29 ms in place of
    0.25.
- **A line is cut 1,024 pixels past the blocks that are inked.** Each place outside of that box goes
  to the nearest one of it. So each side inside stays as it is, and an outline runs around each
  place as often as before.
  - Skia puts both ends of a side at a quarter of a pixel, and gives its slope 16 bits. A side that
    is cut close turns by the first rule, and one that is cut far off by the second. The edges of
    250 random lines stood 2.9 to 3.1 of 255 from the true area in mean, cut at 256 to 1,024 px. At
    2,048 px it was 3.4, at 4,096 px 4.4, and at 12,000 px 6.8 (2027-01-01).
  - Cost: two blocks that were inked in different frames can cut one long side at two places. So it
    can have a step of up to a quarter of a pixel between them.
  - The page cuts each side at its own tiles. So a side that runs far parts from it by up to 38 of
    255, mostly by less than 7.
- Cost: a circle of more than 32,000 pixels still stops the program, and so does a shadow so far
  from its box. No window shows one whole.

`plans.nim` alone took these times on a window of 2,880 by 1,800 pixels (`-d:release`, 2027-01-01).
Each is a median, of 5 first frames and of 41 others:

| Shape | First frame | Same again | Moved by 7 px |
| --- | ---: | ---: | ---: |
| Shadow that spreads by 9,999 px | 36 ms | under 0.1 ms | under 0.1 ms |
| Circle of 2,200 px with a border | 46 ms | under 0.1 ms | under 0.1 ms |
| Panel of 900 by 40,000 px with border and shadow | 3 ms | under 0.1 ms | under 0.1 ms |
| Line of 5,000 points over 250,000 px | 10 ms | under 0.1 ms | under 0.1 ms |
| Ten lines of 5,000 points over 5,000 px | 12 ms | 0.4 ms | 0.4 ms |

Each of the last two was taken over 300 frames that slid by 7 px. Its first slide took as long as
its first frame, and the slowest one after that took 1.3 ms. Inked anew in each frame, as before,
they took 12 to 24 ms.

### Where the page and the pane still part

Random scenes of 640 by 400 pixels were drawn on both at five scales, on 2027-01-01 (Chromium
159.0.8154.112, Mesa 25.2.8). Three sets of six scenes stand behind each row.

| Scenes | Pixels | Apart by 1 of 255 | By 2 | By 3 to 6 | By more |
| --- | ---: | ---: | ---: | ---: | ---: |
| Boxes, borders and shadows | 61.5 M | 689,061 | 15,694 | 159 | 3 |
| Boxes and borders | 65.9 M | 448,782 | 4,520 | 136 | 15 |
| Text | 82.1 M | 1,074,176 | 218,882 | 1,841 | 0 |
| Lines and filled outlines | 66.0 M | 263,225 | 19,947 | 117 | 0 |
| All of them, in cuts and groups | 61.0 M | 686,712 | 184,698 | 2,114 | 32 |

**What moves and what turns was drawn so on 2027-01-02.** Each row holds 216 things, at five scales.
Those that cross a seam are left out again, but for text, which no seam changes.

| Things | Pixels | Apart by 1 of 255 | By 2 | By 3 to 6 | By more |
| --- | ---: | ---: | ---: | ---: | ---: |
| Boxes that moved | 2.5 M | 787,239 | 30,122 | 1,548 | 8 |
| Boxes that moved with their shadows | 3.5 M | 1,028,847 | 39,257 | 3,912 | 2 |
| Rectangles of a drawing | 2.4 M | 664,610 | 41,538 | 2,294 | 466 |
| Tips with their text | 1.9 M | 167,088 | 42,824 | 232 | 38 |
| Text that turned | 80.4 M | 312,725 | 71,042 | 25 | 0 |
| Text over its soft shadow | 20.3 M | 1,468,565 | 647,893 | 144,886 | 279 |

- **The 466 pixels of rectangles stand at the round corners of six.** A round box has other pixels
  at some places of the page, which Ink names.
  - A round rectangle under a border that is thicker than the rectangle fills up, and the page
    leaves a hole. One of 30 by 20 px under a border of 40 px parts in 191 pixels, by 255.
  - A border of less than a pixel around a rectangle of one pixel parts at both ends, by up to 110.
- **Shadows of letters part by up to 7 where many lie over each other**, since each layer is
  rounded. At a blur of 12 px that is 10. Of the 279 pixels past that, 262 stand in six words, each
  at one letter or its shadow. That letter stands a quarter of a pixel off (inferred), as in one
  tip.
- **In the first table, 50 pixels part by more, and 31 of them make up one letter.** It stands a
  quarter of a pixel off (Text). The other 19 stand at round corners of six boxes, 13 of them at one
  box, by up to 38.
- **Both tables leave out each box, shadow and line that crosses a seam of the page.** A page is
  drawn in tiles of 254 pixels, and an outline that crosses an edge of one is walked anew in each.
  Such an outline comes out otherwise there, by up to 82 of 255 in a few pixels. A window has no
  such tiles.
- **Each layer over another one is rounded**, by the page and by the card, and not by one rule.
  Cost: one step of 255 for each clear layer.
- Cost: a round corner that an edge of `cut` runs through parts in a few pixels too.
- Cost: no cut with round corners, no dashes, and no colour that changes across a box. No user asked
  for one (repository issue 1986).

## How the card draws a pane

- **Each patch is coverage alone, in one byte for each pixel**, so one letter serves every colour.
  Letters depend on the level of their colour too, as on the page (Ink).
- **A box is inked as four corners and one pixel of each side**, which the card stretches. The
  corners are those of the whole box, because a smaller box has other ones.
- **Patches are cut into tiles of 128 pixels, and empty ones are left out.** So a thin line across
  the window takes the room of its own pixels.
- **Two stores keep them: letters in one, boxes and lines in the other.** So a line that somebody
  drags pushes no letter out. Cost: 4 MB for each page of a store, and as much on the card.
  - **A store keeps as many pages as one frame needs, and up to one more.** Six curves across 2,880
    by 1,800 pixels fill three pages. A store of one page would ink them anew in each frame, for
    62 ms.
  - Once more pages than that are in use, it forgets all of them after the frame. The next frame
    inks what still shows. At least half a page of new ink lies between two such frames.
  - A frame ends where the window shows it, so several draws of a pane in one frame count as one.
    Where a program shows none and reads each picture back, 16 draws count as a frame.
- **A group is drawn on a canvas of its own, as large as the window**, with one more for each depth.
- **A pane puts each setting back**, as a texture does. Cost: some 60 calls of OpenGL for each pane
  and frame, and 10 for each step.

In software on 4 cores, of 1,280 by 720 pixels (`-d:release`, 2027-01-01). The frame held a panel
with 12 rows, 1,000 letters, a group and a curve:

| Frame | Median | Slowest |
| --- | ---: | ---: |
| First one, which inks everything | 12.7 ms | 23.4 ms |
| One that shows the same | 4.0 ms | 6.8 ms |
| One whose curve moved | 6.8 ms | 7.6 ms |

Of the second one, 0.1 ms is the work of `plans.nim`, and the software in place of a card takes the
rest.

*Checked.* `suite_panes.nim` of `tests/window` runs at each scale (Suites of the window). It holds
58 crops of the page, and 40 random scenes against a slow painter that cuts nothing in pieces. It
also holds that a frame that shows the same inks nothing and takes no memory, and that a program
loses no setting. The scripts that drew the pages stand on repository issue 2025.

400 faults were planted one at a time on 2027-01-01, in the five modules named `plans`, `stores`,
`panes`, `views` and `cards`. 16 did not build and 251 failed a test. Later tests catch 49 more, and
4 stood in lines that are gone. The last 80 show nowhere. They widen a margin, pack tiles in another
way, round a share by one step, or ask the card for a name that nobody uses.

45 more were planted on the same day in what a review changed, and a reviewer had named 11 of them.
Tests catch 42. One of the others takes a pixel more of a margin, and one asks later for a blur that
is refused anyway. The third lets a text stand at a place that is no number. Such a number turns to
the lowest whole one on x86, and to zero on ARM, where that text would show.

282 more were planted on 2027-01-02 in the lines that move, turn and shade. Tests caught 234, and
tests that came of the others catch 11 more. The last 37 widen a margin, or move a bound that no
window comes near. A review named ten rules that could go unnoticed, and tests hold each one now.

**Unverified:** a real graphics card, whose blending can round in another way.

## View of a scene

**`views.nim` lets OpenGL draw in one box of the window**, since a program shows several views of
one scene. It sets the canvas and the cut, and puts both back.

- **A view within a view is cut to both**, and so is one under a scissor of the program.
- **`within` of `extents.nim` says where in a box a pointer stands.** An edge that two boxes share
  belongs to the right or the lower one. A page can ask it too.
- Rejected: a canvas of its own for each view, as a page has. Each would cost a copy in each frame.

## Dialog for a file

**`ask` opens the dialog of the system, and `answer` gives what the person said, some frames
later.** The answer comes on another thread, so it is copied into fixed storage there. An atomic
flag says that it is whole. It also wakes a program that waits in `awaitEvent`.

- **A cancel comes as an empty list**, from each system (read in the source of SDL3 3.4.22, and run
  through Zenity and Wine). An empty path names no file, so it counts as `Dismissed` too.
- **A system with no dialog answers `Absent`**, and so does a dialog that breaks. A path longer than
  4,095 bytes does too, because a cut path would name another file.
- **Several answers are the pieces of one name.** Zenity writes one name to a line, and SDL3 splits
  what it writes at each line break. A dialog here asks for one file, so `take` joins the pieces
  again. Without that, a file whose name holds a break would be saved under half of its name.
- **The words of the dialog stand in this module until it is answered**, because SDL3 asks for that
  in `SDL_dialog.h`. So a caller may drop its own. No test notices, since Zenity's part of SDL3
  copies them at once.
- Rejected: a list of acts, as `SaveScene`, which names a product. The caller knows what it asked,
  since one question stands at once.

## Build of a program with a window

**`builds.nim` builds SDL3 from the archive of its publisher, and gives the flags for the
program.** Ubuntu 24.04 has no package of SDL3. A program of the project runs these steps beside its
build script, because that one imports no package (`CONTRIBUTOR.md`, Dependencies).

- **The digest binds each byte.** The archive states its commit, `4efb4a0d9`, in `REVISION.txt`.
- **The pin is 3.4.22, of 2026-12-01.** `contributor/ronri/pga_visualiser` still pins 3.2.30, whose
  series got no release since 2026-01-01. A series that gets no fix is a fault by `GUIDE.md`, How to
  add a dependency. So the two part until that project takes the window from here.
  - Rejected: a clone at the tag, as that project makes. It needs a second pin, since a tag can
    move, and it brings a repository that nobody reads.
  - Rejected: the library that the publisher built for Windows. It comes as a second file, and a
    person can move the program without it.
- **A part that is missing is refused before the build.** For X11, `cmake` stops at each header that
  is absent, and names the option that turns the part off. It leaves OpenGL out in silence, and
  exits 0. So `findingParts` reads the config that it wrote, and names the package.
  - Two parts of X11 are turned off, since no window here uses them. One holds back the saver of
    the screen (`XSCRNSAVER`), and the other moves the pointer for a program (`XTEST`).
  - XRandR stays. Without it, SDL3 takes all screens of a desktop for one (read in
    `X11_InitModes_StdXlib`).
- **The prefix says what it was made from**, in a file of its own. One of another version is made
  anew.
- **A run builds in a folder of its own, and moves the prefix into place whole.** So a run that is
  cut leaves nothing that a later one trusts, and two runs side by side both end well. Both cases
  were run on 2026-12-31. An archive likewise takes its name only once its digest is right.
  - Cost: a run that is killed leaves about 100 MB in `build/`.
- **A blank in the path of the project does no harm**, since each flag that names a folder is
  quoted. A build and a drive in such a folder ran on 2026-12-31.
- **SDL3 is built whole, but for its test library.** A build for Linux without sound, cameras and
  gamepads took 33 s in place of 37 to 41 s. That is on 4 cores, two runs of each, on 2026-12-31.
  Rejected, because a user can need sound for its film.
- **A program for Windows holds each library**, that of the compiler too, and takes a stack of
  8 MiB, as Linux gives. SDL3 states which libraries of Windows it calls, and `flagsLibraries` reads
  that list.
- Cost: each project builds SDL3 for itself. That is 16 MB to fetch, about 40 s for Linux, and 54 to
  59 s for Windows.

**`prepareWine` waits until no program runs in its folder of Wine.** Wine ties all programs of one
folder to the screen of the first one. A window of the next one, on a screen of its own, then stops
its program as it closes, with `BadWindow`. Verified by six runs on 2026-12-31, each on a new
folder. Right after the set-up 3 of 3 failed, and after the wait none of 3.

### Font faces

**`fetchFaces` gives page and window one file for each font face.** The store of the repository
names each one with its digest, and `koch fetch-assets` checks it. Neither `glyphs.nim` nor
`stb_truetype` opens a `.woff2`. So `faces.nim` unpacks that form, and the letters stay the same.

- **Rejected: the `.otf` that the author of Commit Mono publishes.** It is of another version, and
  its figure 1 has another shape (`contributor/ronri/pga_visualiser/PROVENANCE.md`, Font faces).
- **`faces.nim` refuses the tables that WOFF2 transforms**, as those of outlines in TrueType. The
  store has no `.woff2` of that kind, and holds its font faces of TrueType as `.ttf`. Cost: one that
  a page ships in that form alone reaches no window from here.
- **It refuses each file that sections 3 to 5 of the format tell a reader to refuse.** For that it
  takes the longer call of Brotli. The shorter one says success, and hides bytes that stand behind
  the stream.
- **It writes each sum of the file anew**, as the format asks (WOFF2, 5). fontTools 4 then reads
  Commit Mono with no complaint at its strictest, and finds each table equal to its own reading.
  Fontconfig opens the file too, and so does Wine 9.0. Verified by hand on 2026-12-31.
- **A length over 64 MB is refused before anything takes room for it.** A file of a few bytes can
  ask for 4 GB.
- **The suite makes its broken files from one font face of its own**, of one leaf. fontTools packed
  it, so its reader and this one share no code. A packer in the suite writes the larger files.
- **The licence of the font faces lands beside them**, in `LICENSE.txt`. The SIL Open Font License
  1.1 asks that each copy holds its text, and a font face only names it.
  - All 11 font faces of the store are under that licence, and none reserves its name. So a changed
    form may keep the name. Read off their tables of names on 2026-12-31.
- Cost: a machine that never ran `koch` compiles it at the first call. That took 23 and 25 s on
  2026-12-31, and a call after it 0.4 s.

### Folder for a person on Windows

**`handWindows` lays out what a person gets, and the runner starts that same folder on Windows.** So
a file that is missing there fails a run, before a person meets it. `tools/window.nim windows` calls
it for the suites of glazier itself.

- **A run works in a room of its own, and moves the folder and its zip into place at the end.** So a
  run that fails or is cut leaves the older ones whole. It may also take a file from the older
  folder.
  - Two runs can end in one moment, and one of them then fails. On 2026-12-31 the folder was whole
    after each of 30 pairs that started together, and in 8 of them one run failed.
  - Cost: a run that is killed leaves its room in `build/windows/`.
- **Each name and each path is checked before that.** A name must be one that Windows takes, and it
  stands once in its folder, whatever its case. A folder that holds `build/windows` is refused,
  since it would copy itself into itself.
- **A folder in that place that holds no program of that name is refused.** It is of something else,
  as the prefix of SDL3.
- **A link comes as the file or the folder that it names**, because Windows reads no link of Linux.
- **Each licence comes from where its part came from.** That is the archive of SDL3, the packages
  of Ubuntu, the folder of Nim, and `NOTICE.md` for Skia.
  - The terms of Skia, Nim, mingw-w64 and `yuv2rgb` ask for their text beside a program. `yuv2rgb`
    stands inside SDL3, whose own licence does not name it.
  - Those of SDL3, HIDAPI, zlib and gcc do not ask, and stand there for clarity. HIDAPI stands
    inside SDL3 too, and gives a choice of three licences.
  - On 2026-12-31 the notice of copyright was read in each file of SDL3 that its library for Windows
    is compiled from. The rest are under the terms of zlib, or in the public domain. The routines of
    mathematics by Sun ask only that their source keeps its notice.
  - Three more parts bring nothing into the program. The code of `imKStoUCS.c` is for Linux alone.
    The headers of Direct3D 12 (MIT) and of Vulkan (Apache-2.0) hold declarations.
  - Cost: a program that draws no letter carries the licence of Skia all the same. To ask what a
    program links would cost more than a text of 2 KB.
- **The text for a person is that of the user**, since glazier holds no words that a person reads.
- **A font face of a page goes along with that of the window**, since folders are copied whole.
  Cost: 48 KB for Commit Mono.
- **The program names no folder of the machine that built it.** One flag cuts each path of C, and
  one those of Nim. `check` of `unittest` still names each file whole, so a suite does.
- **Rejected: an installer.** A folder needs no rights of the machine and leaves nothing behind.
- **Verified by 92 faults planted one at a time on 2026-12-31**, in both steps and in the reader.
- Not signed. That takes a certificate, which nobody here has. So Windows warns before the first
  run.

## Suites of the window

**`tests/window` opens real windows, and `drive` runs each suite on a screen of its own.** The
window runs at the scales 1, 1.25, 1.5, 2 and 3. Two of them leave fractions of a pixel.
`tools/window.nim` tells the suite its scale. So the suite compares with a number that it did not
read off SDL3.

- **Each suite runs inside a routine**, because a window at the top of a module closes only as the
  program ends. A helper that captures the window holds it too, so it takes the window as a
  parameter.
- **An act of a person goes through the system.** On Linux `xdotool` moves the pointer, clicks,
  turns the wheel and types. On Windows the calls of the system do. So the whole way is held, from
  the system to pixels of layout. No tool here moves a finger, so fingers go through the queue of
  SDL3.
- **A script stands in for Zenity.** It keeps what it was asked, and answers in each way that SDL3
  names. On Windows the suite types into the real dialog.
- **The suite answers ten calls in place of SDL3.** Four are of the screen: its scale, the density
  of its pixels, its frames in a second, and the wait for it. Four are of the window: its size in
  pixels, its flags, the screen under it, and the frame that it gives to that screen. Two are the
  clock and a pause, so no test of the pace waits itself. No
  screen here changes its scale while a program runs, counts in points, or lets a window fill it.
  The driver here has no screen to wait for.
  - The linker takes the routine of the suite first. Windows has no such stand-in, since the program
    holds the library whole.
- **The suite of dialogs stands in for the queue in the same way.** It takes the answer in the
  moment that wakes the program. So an answer that stands only after the wake fails, though a slow
  program would never notice.
- **One suite there opens no window.** `suite_lines.nim` holds text in the font faces of the store,
  which no suite of `koch test` can fetch (Text). It takes 3 s, on Linux alone.
- **A round of waiting takes 20 ms.** A wait of 1 ms is cut to none on Windows, so rounds of it end
  before a dialog has drawn itself.
- **`koch test` opens no window**, so it needs no SDL3. Its suites import one module each, and
  `suite_dialogs.nim` imports the umbrella, so that one builds and links too.
- **Probes count the plan of a drawn frame** (Probes), and nothing counts what the card does then.
- **Verified by 107 faults planted one at a time on 2026-12-31**, of which 104 failed a test or the
  build. Two of the others leave out what the end of SDL3 does as well: the end of the context, and
  of the window. The third is the copy of the words (Dialog for a file).
  - The faults of sizes and of the steps of the build fail in `koch test`, where no window opens.
  - 35 more were planted on 2027-01-01, in the title, the pace and what `isSeen` says. Each of them
    fails a test.
- **The runner starts the same suites on Windows Server 2025 at each change**, as one program that
  the subcommand `windows` builds. The suites move one pointer, so they go one after the other. Each
  one passed there on 2026-12-31, with OpenGL of Mesa 26.3.3.
  - The dialog of Windows lost the first `Escape` while it still opened, and once the last twelve
    letters of a path. So the suite presses and writes again until the dialog has it, as a person
    does. Wine never showed that.
  - So each suite closes every window that it opened, and opens each one away from the pointer. A
    window under the pointer hears of it at a moment that no suite knows. One that stays open keeps
    SDL3 from its end, which the next suite looks for.
  - Cost: its screen has scale 1. The other scales run under Wine, by hand.
- Verified by hand on 2026-12-31, on Linux and under Wine 9.0: each suite passes at each scale.
- Cost: no runner runs `wine`, because its compiler and Wine take 1.1 GB of its disk.
- **Unverified:** a real graphics card, a real dense screen, two screens, the portal of a Linux
  desktop, macOS and Wayland.

## Controls

**`controls.nim` answers a button, a tick or a row as Chromium answers it on a page.** It says what
is pressed, held, under the pointer and in focus. It draws nothing, because each user has looks of
its own. The header of the module maps its names to those of a page.

- **Glazier answers controls itself, without Dear ImGui.** `contributor/ronri/pga_visualiser` draws
  each control itself already. 2,978 lines of C++ there bend that library to what a page does.
  - Letters that a person composes, as in Japanese, come whole from the system (Fields).
- **The program declares each control in each frame**, and keeps no object for one. A panel then
  shows what its data says, and nothing has to be told that a row left.
  - Cost: a row out of view is declared too, so that `Tab` finds it. A frame of 3,000 controls takes
    0.15 ms on the machine of a delegate, and the time grows with their count (2027-01-01).
  - 3,000 groups of one choice each take 0.31 ms there.
- **An act is answered by the boxes of the last frame.** A person acted on what that frame showed.
  So the order of layers needs no second pass.
- **One frame answers one press, and later acts wait for it.** Two controls are answered in the
  order of the code, and not in the order of the presses. A program could then save a text before
  the letter that came first. With one press for each frame, no order is lost.
  - SDL3 ends a round of `SDL_PollEvent` with a mark in its queue, and a round that stops at a press
    leaves that mark there. So `takeEvent` goes past it. Else the next acts come one frame late.
  - Cost: sixty presses in a second at most, on a screen of so many frames.
- **The program sees each event before the controls do.** So a key that a person set can win over
  the button in focus, as on a page that listens first. The controls then hear that key lift alone,
  and press nothing by it.
- **A window that rests asks `isMoving` after each event.** It holds what the last frame showed of
  the controls against what the next one would. So a pointer that moves within one button costs no
  frame.
  - The frame that answers a press asks for one more. A row that was drawn as chosen can stand
    before the row whose press then chooses another.
  - A pointer that holds a control asks for a frame at each move, since a bar follows it.
- **A frame answers a press once, also where an error ends that frame.** The press would come back
  with each later frame else, and no event with it.
- **The program owns how far a part went**, as a number that it hands over. So it can keep it, and a
  bar that it draws needs no call.
  - A part whose size is no number yet stands at its top, as while a program divides by zero. Each
    frame goes on from the place before, so it would never recover else.
- **A key stays with who had it first**, and so does a button or a finger. A scene that turns while
  a key is down never misses its way up.
- **The program owns the value of a slider too.** It hands the value over, and gets back the one to
  go on with. So undo sets it as any other number.
  - It hears of each change, and apart from that of the end of each act. So a drag is one step of
    undo, and its colours follow the handle meanwhile.
  - The mouse and each finger drag a slider of their own.
  - An end is told only where the person moved the slider since the last one. So a slider that shows
    how far a film went keeps no step, where a person holds its handle and lets it go.
  - A slider that leaves in mid of its drag has nobody left to tell its end. So the window says it
    (`isDragCut`). A page sends the end to the slider itself as it goes.
  - A value is a float, where a page counts in decimals. So a value that differs from a step by less
    than a millionth of that step counts as that step. Else the key for `End` at 0.9 would tell a
    change, since three times 0.3 is one bit less.
- **A group recalls which one of it had the keyboard last.** One that no frame declares recalls
  nothing, as one that left a page.

- **The topmost box under the pointer says its shape, whatever a button holds.** Chromium does so
  too. While somebody marks text and the pointer leaves the field, the arrow shows, and not the
  beam. A slider that is dragged keeps its own, as in Chromium. The drag of a number does too, as
  the page of `contributor/ronri/pga_visualiser` has it.
  - **A scene decides itself which shape it keeps while it is turned.** In Chromium, a scene that
    catches the pointer keeps its own over each control, and one that does not catch it does not.
    So `controls.shape` is for the second, and `isPointerTaken` tells a program when to ask it for
    the first. Cost: one condition in each program whose scene keeps its shape.
  - Each shape was read from the X server on 2027-01-01, over 19 kinds of element that Chromium 159
    showed. 15 values of `cursor` served to tell the pictures apart.
  - Glazier has six shapes, which are all that its users named on repository issue 1986. SDL3 has no
    open or closed hand, which `grab` and `grabbing` show.
  - **The suite of the window reads the picture of the pointer back from the system.** On Linux it
    asks the X server. On Windows it asks for the picture that the thread of the program has, since
    a machine without a mouse shows none.
    - **The name of a picture follows from the name of the shape.** SDL3 and a style sheet call each
      one the same. The X server tells the name of the picture that it shows, and the suite refuses
      the one of another shape. A theme without names, and Windows, tell only that two pictures
      differ.
  - **A window turns the pointer only while that stands over it**, since SDL3 has one pointer for
    each program. So a second window leaves the shape over the first one alone.
  - 15 faults were planted by hand, and 13 fail a test. The other two keep a picture until SDL3
    ends, or count for a system that lacks one.

### What stands over what

**What is declared later stands over what came before, and a sheet can have a rank that `Tab` goes
by.** A page parts both orders too: its document gives that of `Tab`, and `z-index` the other.

- **`Tab` goes by rank first, and by the order of the frame within one rank.** So a program draws
  from the lowest sheet up, and its drawer under all others can still come last.
  - Rejected: a level for what stands on top. The program would then draw in one order and declare
    in another, or the pane would sort what it gets.
- **The pointer meets a round corner by whole pixels of the screen, as Chromium has it.** The
  browser asks for the pixel whose upper left corner is the place of the pointer. So a corner is met
  up to one pixel before its curve at the left and the top, and exactly at the other two.
  - The rule was held against 304,000 places of six boxes (2027-01-02). At scales 1, 1.5 and 2 it
    parts at 411, 393 and 216 of them, and at scale 1.25 at 4,054. The first three are boxes that
    stand between two pixels. At 1.25 the browser cuts each number to 64ths (inferred).
  - A page also meets such a box within one pixel outside its left and upper edge. Glazier keeps to
    the edge, as for each other box.
  - Chromium lets no corner of `<input type=range>` through, so a slider takes no `radius`.
  - Cost: a move of the pointer over 120 controls reads 81 bytes more, of 13,232. The corners of the
    boxes under it make 73 of these, since the probe `moveOver` reads so much less without them.
- **`cut` scrolls nothing for `Tab`**, as `overflow: clip` of a page does not. `overflow: hidden`
  does.
- **`shift` moves a part together with its glide**, and a write to `top` ends the glide. A bar needs
  the second, and rows that grow above what shows need the first.

### Where the page and the window part

The suite leaves these out of the comparison, each by name.

- **`Tab` after the last control goes to the first one.** A page hands it to the bar of its browser,
  and a window has none.
- **A key with Control, Alt or Command is for the program.** On a page, `Space` with one of them
  presses the button in focus too. A program that binds such a key would then do both.
- **A scene under the controls gets its clicks itself**, so a `View` is never pressed or held.
- **The pointer is an arrow over plain words.** Chromium shows a beam there, since a person can mark
  the words of a page. Words that a program draws are no control, and nobody can mark them.
- **A grey control and a link look held on a page where they do not here.** Chromium shows a grey
  button as held, and a link as held past the loss of its focus. A control that answers nothing
  should not look as if it did.
- **A finger leaves no hover behind.** Chromium takes its place for that of the pointer.
- **The finger has a width of 25 px.** Chromium takes 20 to 32 px by the real width, and gives a
  finger near a control to that control. SDL3 tells no width. The page of the recording took 25.
- **A finger on the scene takes the keyboard from a control as it lands.** A page waits until it
  lifts.
- **A finger beside a control is for the scene, where nothing else stands under it.** A page presses
  the control up to some 12 px away. Here the scene has to know as the finger lands, since a drag
  can begin there.
- **A finger on the scene does not stop the press of another one on a control.** A page presses
  nothing by two fingers.
- **A key that goes on presses nothing once `Tab` took the keyboard elsewhere.** On a page, a
  `Space` that is still down goes on to press the next button.
- **One part moves at once** (What scrolls). So a finger loses its part where the wheel turns over
  another one.
- **A group whose last one in focus turned grey still takes `Tab`, at the others.** On a page `Tab`
  then goes past the whole group, so the keyboard reaches none of it.
- **A finger that the system takes back from a slider ends its drag.** A page says nothing then,
  though the value stays changed. A program would keep no step for undo.
- **A second finger on one slider does nothing.** On a page it stops the first one too.
- **Each finger ends the act of its own slider.** On a page, one finger that lifts ends that of the
  slider under the other one.
- **A slider no wider than its handle stays where it is under the pointer.** On a page each press
  sends it to its least value.
- **The handle takes the whole height of its slider.** A page gives it a height of its own, above
  and below which a press moves the value at once.
- **A tap right after a finger went across a slider presses.** Chromium drops about half of such
  taps, also after a rest of 0.6 s. Why it does so is not known here.
- **`blur` gives the scene the arrows too.** On a page they go on scrolling the part that was
  pressed last.
- **`Space` that lifts while a button of the mouse holds another control presses nothing.** Chromium
  presses what the mouse holds.
- **A click between the controls of a sheet has `Tab` set out from the start of that sheet.** A page
  knows the text that was clicked, and sets out from there. Glazier knows the boxes alone.
- **`Control` with Home or End scrolls no part**, since that key is for the program.
- **The ring after a `focus` by the program can differ.** It did in 5 of 675 recorded ones, where
  the pointer had pressed beside each control before. The rule of Chromium for them is not known
  here.

### What holds the controls

- **The suite plays 1,360 random acts that a page of Chromium 159 was driven through.** After each
  one it compares what is held, under the pointer, in focus and ringed, the press, and how far two
  parts went. None differs but for the list above.
  - It also holds 400 taps beside nine small controls that stand close, and what each one pressed.
    111 of them were picked, since each tells one rule from a near one.
  - It holds where `Tab` leaves a part, for 180 places, heights and starts of one control.
  - It holds 200 taps at the edges of a part that cuts its rows. A page weighs such a row whole, and
    a hidden one too.
  - 11,120 more acts and 6,800 more taps were played so once and are not kept. None of them
    differed.
  - `choices_page.nim` holds 1,320 more acts, on two groups and two sliders. Each one compares the
    chosen ones, both values, and how often an act ended.
    - 8,042 acts in 272 runs were compared so once, and the suite keeps 44 of those runs. Nine of
      the 272 parted from the page, each at one act.
    - In five of them the page dropped a tap after a finger had gone across a slider. In two, the
      first drag in a new browser did nothing there. In one, `Tab` went past a group (above).
    - In the last one, a key moved a row under the pointer, and the page showed no hover. It did
      show that in the other runs.
  - It holds rules that nobody would guess. Any button that goes down sets what a lift presses. A
    page key goes down by whole pixels. A control that a finger tapped looks held for 150 ms.
  - The scripts stand on repository issue 2025.
- **The suite of the window holds that real acts arrive**, by pointer, wheel and keys of the system
  (Suites of the window). It runs at each scale and on Windows, and posts its fingers itself. It
  compares each kind of event with the act that it means.
- **Verified by 430 faults planted one at a time on 2027-01-01**, of which 413 fail a test and 3 do
  not build. 389 were made by a script, as each `<` turned to `<=` and each line left out. None of
  the 14 that pass can show, as -2 in place of -1 where a search finds nothing.
  - One of them fails on Windows alone, which is the only system that says how far a wheel goes.
- **Verified by 246 more in the lines of groups and sliders, on the same day.** The script made 222
  of them, and 24 were planted by hand, as a group that ends at a part inside it. Tests catch 231,
  and one does not build. Of the 14 that pass, one only makes `Tab` slower, and one counts for a
  finger that went exactly 15.05 px. The others can change nothing.
- **Verified by 125 more in what stands over what, and in what a screen reader asks** (2027-01-02).
  A script made them, and tests catch 112. Of the other 13, three cost time alone. None of the
  others shows, as a corner of one pixel in place of none. 50 more were planted by hand, and each
  one fails.
- **Unverified:** a finger on a real screen, and a trackpad that tells its fingers.

## What a screen reader hears and asks

**`standing` lists what stands in the last frame, and `click`, `write` and `stepBy` act on it by
name.** A browser keeps a tree of its page for the screen reader, and a window has none. AccessKit
is to carry both to the system (repository issue 2025), and nothing of it stands here yet.

- **Glazier knows where a control stands and what it can do, and the program knows its words.** So a
  row holds the name of the program, its box, its holder and its state. Value and role come from the
  program too, since it hands the one over and chooses the other.
- **The names of a frame stand in one text, one after the other.** A frame that nobody asks then
  allocates none of them.
  - Cost: a frame of 120 controls runs 24% more instructions, 123,000 in place of 100,000. 11,000 of
    these copy the names, and the rest move a larger box. That is some microseconds of a frame.
  - Rejected: a name for each box. Each name that the program puts together, as `row 7`, would take
    memory in each frame.
- **A click waits for a frame that had no act to answer.** A press can enable the button that the
  reader presses next, and only the frame after the answer shows that.
  - Cost: a click that comes right after a letter is answered in the fifth frame. That is 83 ms, at
    60 frames in a second.
- **`write` and `stepBy` are done at once**, so each one tells its end, and the keyboard stays.
  Later acts wait for the frame that answers them. A button that saves would else come before the
  text.
- **The text that a number shows already changes nothing.** It can hide figures, and the reader
  cannot tell. Rejected: to take it, which made 1,234,567.891 into 1,235,000.
- **Several steps are one act**, and one undo takes them back. Rejected: an act for each, since a
  million of them took 6.7 s.

**Chromium 159 was asked 500 times over the bus of the system (AT-SPI), with keys of a person among
the asks.** The suite plays the same acts, and no state parts but for the list here (2027-01-02).

- **A click of the reader on a button on which `Space` is down presses it once.** A button of the
  mouse that is down presses again as it lifts. Both are as on the page, which was asked so by hand.
- **A press of a slider gives it the keyboard alone.** Chromium sends its handle to the middle then,
  as if a hand had pressed there. Nobody chose that place.
- **A slider without a step moves by a hundredth of its way**, as by an arrow. Chromium moves it by
  1, which is the whole way of a slider from 0 to 1.
- **`Tab` after the last control goes to the first one**, as for a person (Controls).
- **Text of a reader lands in a field of text too.** Chromium on Linux refuses that, and takes a
  number alone. On Windows it takes text (recalled).
- **A text that says no number changes none.** The bus gives numbers alone, so the page was not
  asked.
- **Unverified:** a screen reader at work. Nothing here speaks to one yet.

## Fields

**`fields.nim` gives a window fields of text that answer as `<input>` answers on a page of Chromium
159.** It holds what a person types and says where to draw it. The program draws it, as it draws
each control.

- **Four modules share the work.** `controls.nim` says whose the keyboard is, and keeps each act
  until the next frame. `carets.nim` says what an act does to a text. `typing.nim` knows words and
  undo. `fields.nim` lays out the text and reads the clipboard.
  - So the rules stand apart from the system. Three of the four build as a script too.
- **Acts wait for the frame, and the frame does them in order.** A press needs the places of the
  letters that the act before it left. Those come from the font faces, which only the frame has.
  - So each letter that comes between two frames counts, and none waits for a frame of its own.
  - Enter, Escape, undo and an act that leaves the field end the round. A program can act on each of
    them, and a later act must not come first.
- **The program owns the text.** It hands the text over and gets it back where the person changed
  it. So a file that it loads, or a cross that empties the field, needs no call.
  - Text of the program forgets the steps of undo of that field. Chromium keeps them, and its undo
    then puts old text into the new one. `Escape` gives nothing back from before it either. That can
    be the text of another object by now, or of another item under the same index.
- **The program hears of each change, and apart from that of the end.** The end comes at Enter or as
  the person leaves the field, where the text differs from the one before the first edit. So a
  search runs at each letter, and a step of undo of the program is one edit.
  - `curator/teacher` asked for `is_entered` too, for a field that runs what it holds.
- **`Fields` keeps the line of each field**, and hands it out by `line`. A line holds its letters on
  the heap, so a copy in each answer would take memory in each frame.
- **A key that moves the caret or changes the text brings its line into view**, by the nearer edge
  of each part around it. `Tab` brings the whole control, and to the middle where it was out of
  view.
- **A program that gives a field the keyboard brings a lone caret to the middle of the field**,
  where it was out of view. A key brings it to the edge. Marks slide nothing then. The page was
  asked at 191 places of four texts, and every one of them stands so here.
- **A pointer over the line of a text counts as at its start, and one under it as at its end.** So
  does one on the room that a high field has over and under its line. A finger counts by its place
  across alone. The page was asked in seven pairs of size and height, and for a finger in one.
  - On Windows, a mouse counts by its place across alone too. Chromium on Linux showed that by the
    switch `editingBehaviorType=1`, which gives it the habits of Windows (2027-01-02). No browser on
    Windows was asked.
- **A text slides under the pointer only once that marked something**, and then until its button
  lifts. So a click near the edge of a long text moves nothing, however long it lasts.
  - 260 random presses at both edges were compared with the page. One slides by a pixel less, which
    is a matter of time.
- **The right Alt key writes signs, so a field takes each key that prints with it.** In a German
  layout it writes `@`. SDL3 names that key apart on X11 alone, so on Windows a program would get a
  plain letter with Alt.
  - Cost: where a layout gives that key no sign, it writes nothing, and the program does not hear
    it.
- **A field that no frame declares is forgotten**, with its caret and its steps, as an element that
  left a page. Where somebody was editing it, `fields.isEditCut` tells the program once, as
  `isDragCut` does for a slider.
- **A frame that an error ends half way loses nothing that a person typed.** Each act waits until
  its field answered it, and only a frame that reached `finish` has a field forgotten.
- **No event is taken between `controls.focus` and the next frame**, which hands the keyboard on. A
  letter would go to the old field, or to the program as a key of its own. A control that the frame
  before could not give the keyboard holds up nothing, so a program can name one in each round.
- **A text is no longer than `glazier.bytes_typed`** (What is typed). A longer one of the program is
  shown cut, and stays whole until somebody edits it.
  - Rejected: to stop the program. A name in a file of a person can be longer than its window knew.
- **The window asks the system for text only while a field has the keyboard.** With text on, an
  input method takes the keys of a program for letters.
  - Cost: a letter that comes in the same instant as the press before it is lost. SDL3 makes text of
    the keys that it reads after the call.
- **The system shows letters under way in a window of its own**, beside the caret. They reach the
  field once they are whole.
  - Cost: a person who writes Chinese or Japanese reads them there, and not in the field.
- **Cost: a field lays out its text anew after each act that changes it.** A letter typed into 30
  bytes takes 11 µs so, and the time grows with the length. With room for 4,096 bytes, one typed
  into 4,000 takes 1.2 ms. At rest, one field and its frame take 0.5 µs. All of it was measured on
  the machine of a delegate at rest (2027-01-01).

### Where a field and a page part

The suite leaves these out of the comparison, each by name.

- **`Escape` gives back the old text and leaves the field.** A page does nothing.
  `contributor/ronri/pga_visualiser` answers it so on both its front-ends. A program that means
  something else by it takes that key itself, before the controls do.
- **A press inside what is marked drops the marks.** A page waits, since the person could carry the
  text away. Here nobody can.
- **An undo during a drag ends the drag where it leads to another field.** On a page the pointer
  then marks on in that one.
- **`Shift` and a press in another field go to that field**, and mark from its own caret. A page
  leaves the keyboard where it is, and marks there to the start or to the end.
- **A finger or a wheel that goes along a field slides nothing.** A page slides the text by both.
  The arrows and a drag of the mouse reach all of a text here.
- **A drag whose first move already leaves the field slides its text.** On a page it slides nothing
  then, and does where the pointer moved inside first, as a person's pointer does.
- **`Tab` in the last field goes to the first control**, as for each control (Controls).
- **A key that marks before the pointer ever moved leaves the button working.** On a page that press
  then marks nothing more, wherever the pointer goes.
- **The first key that marks on to the end after `Control` and `a` slides nothing.** On a page the
  text then slides to its end, though the same text stays marked.
- **A blank typed over marks can leave the text one blank further on.** A page lays out the text
  once without the marks then, and not for any other letter.
- **Text that slides under the pointer goes by the time since the last frame.** A page goes by its
  own timer, which the recording does not hold. The suite holds the speed of nine places apart.
- **Marks are drawn only while the field has the keyboard**, as on a page. One case parts: a script
  takes the keyboard away, and another button than the left one goes down on the marks. A page keeps
  them.
- **A letter of an input method joins the run of typing around it.** A page ends the run after each
  one, so its undo takes back less. SDL3 does not tell which letters came that way.
- **A tone goes with any picture before it**, as with a heart, which takes none. Chromium knows by a
  table which ones do.
- **A mark of Hebrew, Arabic, Thai or an Indian script stands alone.** So the caret stops before it
  too. `std/unicode` names none of them, and no user here types them.

### What holds the fields

- **The suite plays 1,104 random acts that a page of Chromium 159 was driven through**, on two
  fields. After each one it compares both texts, the field in focus, its marks and its caret. It
  also compares how far each text slid, and which field told of its end.
  - 17,102 acts in 1,810 runs were compared so once, and the suite keeps 54 of those runs. 20 of the
    1,810 part from the page. Each does so by a difference that stands above, or because the page
    had text marked outside its fields.
- **It holds the pixels where text and caret stand**, for 60 pairs of size and height at five
  scales. 100 such pairs were compared once, and none parted where the room of the field cuts both.
- **Real keys go through a real window**, on Linux and under Wine: letters, marks, the clipboard,
  undo, and the middle button. The suite also holds that the window wakes as its caret blinks.
- **The letters that the caret goes by were compared over 1,848 random texts.** The rules part from
  the page at a tone on a picture that takes none, and at a form sign after U+200C. They also part
  at a sign after a flag, where the keys of Chromium stand still.
- **Single acts stand in tables**, each with what the page did. They hold what ends a run of typing,
  how far a text slides, and what the middle and the right button do to marks.
- **60 drags of several stops stand there too**, of 1,400 that were recorded. In 61 of those the
  pointer stood where the text slides, which goes by time. The other 1,339 all end as on the page.
- **A script planted 801 faults in the new lines, one at a time** (2027-01-01). Tests catch 715 of
  them, and 45 do not build. After the last repairs, 35 stand. Of seven more in the rule of a slide
  under the pointer and of a second press, none does.
  - Ten of those change which of two equal numbers wins. Nine cost time alone. In the other 16,
    another piece of the code gives the same answer.
- **Unverified:** an input method, a layout of keys other than that of the United States on a real
  keyboard, and a screen keyboard.

## Fields of numbers

**`fields.number` gives a window the number field of a page: letters, steps and a drag.** It holds a
number of the program, and shows the text of it. Everything that a field of text does, it does too
(Fields).

A browser gives a page half of it: which letters count, and the arrows.
`contributor/ronri/pga_visualiser` wrote the other half for its page, and did it again for its
window. That half is the drag, the press that opens, the wheel that ends its step at once, and the
bounds of the program. Glazier takes both halves, and its suite compares with that page.

- **`numbers.nim` holds the rules alone**, so a page can take those that its field lacks. It says
  which letter a field takes, which number a text says, and where a step leads.
- **The program owns the number, and the field keeps its text.** A text stays while it stands for
  the number of the program. So 1234.56 reads so, though the program would write 1235.
  - Two numbers count as one where they part by one part in ten million at most. A program that
    keeps its number in single precision parts them by less. Cost: a number that changes by less
    keeps its old text.
- **While a person is in the field, its text is theirs.** The program hears each number at once.
  What it made of one shows once the edits end, at `Enter`, at a step, or as the person leaves. So a
  least number of 10 lets somebody type the 5 of 50.
  - Cost: a number that the program sets by itself meanwhile shows only once the person leaves. Both
    front-ends above do so too. Else a camera that still moves would write over what somebody types.
  - During a drag it shows at once, and the drag goes on from there. So no way is lost past a bound.
- **The program gets a number as it is typed, and never again as the edits end.** By then it can
  show another object under the same name, whose number that would be.
  - The answer holds it all the same, as `field.number`. The camera of
    `contributor/ronri/pga_visualiser` follows a drag at once, and a typed number only once it is
    done. Else the first letter of `120` would throw its view about. So `is_dragged` stands apart
    from the letters too.
- **A point is read in every language, and the text stays until the number moves.**
  `curator/teacher` asked for both to be said. A browser reads a comma where its own language writes
  one. The first user whose language does so decides whether the field shall too (Open questions).
- **The number before the edits is the one that the text stood for**, and no later one of the
  program. So what the field shows and what the program holds agree once the edits end.
- **Where the text of the program says no number, its number stands.** A unit in the text, or a
  comma for the point, would else make a step count from 0. Rejected: to stop the program there. A
  group of thousands shows only in a large number, so a person would meet that first.
- **A step that is not over zero stops the program at its first frame.** A field whose arrows and
  drag do nothing tells nobody why.
- **The field knows no bounds**, because those belong to the meaning of the number. Cost: a step
  past a bound ends as an act, though the program then holds the number that it had.
- **Text that says no number changes nothing.** The number that stood shows again once the edits
  end. An empty field is no zero, so a person who only looked loses nothing.
- **Each step is an act of its own, which ends at once**, and one step of undo in the field. A
  browser tells its page of a turn of the wheel only as the field is left, and the page above
  repairs that.
- **A number is counted in whole steps, and written in the figures that a multiple can have.** No
  float holds a tenth, so 3 × 0.1 would read as 0.30000000000000004. The last figure of the step
  says where the text ends.
- **A press on a field without the keyboard waits for its button.** A move of 6 pixels across makes
  it a drag, with one step for 10 pixels. Else the field opens as the button lifts, all marked. Both
  numbers are those of the page above.
  - The control that had the keyboard loses it at the press, as there. So its edits end before the
    number moves.
  - Cost: a field that is open marks letters under a drag, and moves no number. A person who wants
    that leaves it first.
- **A drag gives the program each number that shows, and no figure that the text hides.** Back at
  its start, the number has all of its figures again, and the field its text.
- **The wheel steps a number only where its run began on that field, and the field has the
  keyboard.** So nobody changes a number by scrolling past it (What scrolls).
- **A drag drops what undo of the field kept**, and so does a number that the program writes over.
  Each step there leads to a text that stood before.

### Where a number field and its page part

What parts a field of text from its page stands above (Fields), and counts here too.

- **An undo after a step gives back the text before it.** On the page, each step writes the field by
  script. The undo of the browser then leaves the text as it is, and its redo doubles that.
- **A number of 10¹⁵ steps stays where it is.** A browser goes on there. The page above takes the
  key away, because fifteen figures no longer tell two steps apart.
- **A step keeps figures past the fifteenth.** A browser rounds them off where the text has a point.
  So 771,876,000,000,000 less 12.5 is no multiple of 12.5 there.
- **`+3e7` says a number.** A browser takes `+3` and `3e7`, and not both together.
- **A third press in a row marks the whole number, and a drag from there marks nothing more.** Where
  the first press opened the field, the page then marks by letters.
- **A second tap of a finger, more than half a second after the one that opened the field, puts the
  caret.** On the page that tap does nothing, and the third one puts it.
- **A number that the program set while somebody was in the field stays where they give none.** The
  page above writes back the one from before they came.
- **A number is not given again at `Enter`, or as the person leaves.** The page above does so, also
  to another object that stands there by then.
- **A drag goes on from a number that the program sets meanwhile.** On the page the next move writes
  over it.
- **Another button that goes down ends a drag.** On the page the drag goes on.

### What holds the number fields

- **The suite plays 702 random acts that the page was driven through**, on two fields of which one
  has bounds. After each act it compares both texts, the field in focus, its marks and its caret. It
  also compares how far each text slid, and the number that each program holds.
  - 4,951 acts in 550 runs were compared so once. A run stops at an act that a page is known to
    answer otherwise, as a press inside what is marked.
  - Eight of the 550 runs part. Three do so by `+3e7`, and one by a number that the program changed
    meanwhile. Three do so by marks of a field that lost the keyboard, or by a press beside them
    (Fields). In the last one, the script moved the pointer to where it stood.
- **1,300 random steps and 260 random pastes were compared with the field of the browser.** 12 steps
  and 2 pastes part, by two of the differences above.
- **Tables hold what no run shows**: the drag and its bound, its end, the wheel and its run, and
  undo. Real keys, a real pointer and a real wheel go through a real window.
- **A script planted 370 faults in the new lines, one at a time** (2027-01-01). After the last
  tests, 332 of them fail a test, 21 do not build, and 17 stand.
  - Nine of those meet a value that never comes there, as a power of ten that is none. In the other
    eight, another piece of the code gives the same answer.
  - A reviewer with no part in the code planted faults of meaning besides. Twelve failed a test, and
    a test holds each of the seven others now.
- **Cost: a letter takes 4.8 µs, a step 3.4 µs, and a move of a drag 3.1 µs**, each with its frame.
  At rest, one field and its frame take 0.6 µs, and it writes no text then. Measured on the machine
  of a delegate, 2027-01-01. A number that is none is written in each frame.
- **Unverified:** what the record of Fields names so, and a touchpad over a number.

## Lists that open

**`lists.nim` gives a window the `<select>` of a page: a field that is shut, and a list that opens
from it.** It says what the keys, the pointer and a finger do to both. The program draws both, and
keeps the place of the chosen entry.

- **The open list is declared last in each frame, apart from its field.** So it stands over every
  control, whatever order those stand in. Rejected: a list that opens where its field is declared. A
  later control would then stand over it, and take its clicks.
  - Cost: a program has to make a second call. One that forgets it stops at the next frame, since
    its keys would go to a list that nobody sees.
- **A veil over the whole window takes each press beside the open list.** On a page, the system
  swallows that press too. So the list shuts, and nothing under the press gets it.
- **Two entries count while the list stands open.** The lit one is where the pointer or a key went
  last, and `Enter` takes it. The set one is where a key went last. The field shows that one, and
  `Escape` takes it, as a press beside the list does.
  - This is what the browser does, though few would guess it. Somebody who walks with the arrows and
    presses `Escape` has chosen.
  - It also takes the set one where the keyboard goes elsewhere, and where the list turns grey. So a
    program that calls `blur` loses no choice of a person.
- **An entry that scrolls under a resting pointer is not lit.** Only a pointer that moves lights
  one. Else each page key would lose its entry to the pointer.
- **Letters on the open list and those on the shut one are two words.** The browser keeps them
  apart. Four of the first 60 runs parted from the page before this was so.
- **`Space` is no letter where it opens the list.** The system sends its text after the key, and
  that text would begin a word with a blank. So the text is dropped where the key did all.
  - A blank also comes without its key, as from a keyboard on the screen. It then does what the key
    does. Windows under Wine showed that, since the hand of its suite enters text so.
- **The list stays inside the window.** On a page it is a window of the system, and can stand past
  the edge of its own. Here it goes over its field where it fits only there. Where it fits on
  neither side, the larger one holds as many whole entries as fit.
- **The program may hand over a routine in place of the names.** The list asks it for a name only
  as letters seek one. So a list of 5,040 objects costs nothing at rest.
  `contributor/ronri/pga_visualiser` has such a list.
  - For the same reason, a row gives the place of its entry and no name.
- **The bar that scrolls the list is the program's own.** A press that it declares after `open`
  stands over the list, and takes no keyboard. `scrollTo` then moves the list.
  - No other control may come after `open`. A slider there would hear a finger and no pointer. So
    the program stops at its first frame, whether a list is open or not.
  - Cost: each program has to write the arithmetic of its bar, as for any other part.
- **All entries have one height.** A browser makes a row higher where its font face is. That user
  has 11 rows of 27 px and 3 of 30 px in one list, and gives 30 px to all.
- **A list opens also for a program**, by `unfold`, and `takeEntry` takes an entry. A reader of the
  screen asks for both, and can do so in one round.

### Where a list and its page part

- **A name with `ß` is found by `s`.** Chromium finds it so in one text and not in another, by how
  it keeps the letters of that text.
- **The ring stays on the field while its list stands open.** Chromium paints none of its own then.
  A program that wants that asks `is_open`.
- **A finger takes the entry under its middle, and shuts the list from each other place.** Not
  compared, since no tool here moves a finger over a window of the system. A control that stands
  alone also gets a finger that lands near it (Controls).
- **An entry that goes while it is lit is forgotten, and the chosen one is lit in its place.** In
  Chromium, `Escape` then leaves nothing chosen, where a key had lit that entry.

### What holds the lists

- **The suite plays 642 random acts that Chromium 159 was driven through**, by a real pointer and
  real keys on a real window. After each act it compares the chosen entry, and whether the list
  stands open.
  - 4,767 acts in 600 runs were compared so once, and none parted. The lists have 1 to 40 entries,
    of which one in five is grey. In 150 of the runs, the list opens over its field.
  - 900 random keys and letters on 150 shut lists were compared apart from those, and none parted.
  - Nine pictures of the screen showed which entry the field shows while its list stands open.
- **A script planted 372 faults in the new lines, one at a time** (2027-01-01). After the last
  tests, 322 of them fail a test, 15 do not build, and 35 stand.
  - Most that stand turn a step of 1 into one of 2, of which only the sign counts. The others move a
    bound to a value that no act comes to, or another line gives the same answer.
  - A reviewer with no part in the code planted faults of meaning besides, and a test holds each one
    that stood then.
- **Random places of a field hold where its list stands.** 4,000 were tried in windows of random
  size, and no key opens the half that is out of sight. Each other list stays inside its window, and
  covers its field only where neither side has room.
- **Real keys and a real pointer go through a real window**, at each scale and on Windows. So does a
  real loss of the keyboard, on Linux alone.
- **Cost: a frame with one shut list takes 0.5 µs, and with an open one 2.4 µs.** A letter that no
  name begins with asks each of them, and takes 0.7 µs in 60 names and 58 µs in 5,040. Measured on
  the machine of a delegate, 2027-01-01.
  - Rejected: to fold each name whole before it is compared. That took 2.3 ms in 5,040 names.
- **Unverified:** a finger on a real screen, and a list in a language that composes its letters.

## What scrolls

**`scrolls.nim` moves a part as Chromium moves a part of a page, frame by frame.** A browser gives a
page this, and a window has none of it. The header of the module maps each rule to its source.

- **One part moves at once**, because the pointer, the keyboard and a finger each stand on one.
  Cost: a part that is left while it moves stands at once, where a browser lets it go on.
- **The program says which part it is, and where its ends are.** Glazier knows no layout.
- **The wheel and the keys follow the rules that `contributor/ronri/pga_visualiser` measured** on
  Chromium 161. The suite holds four of its runs.
- **The rule of a finger was read in the sources of Chromium 159, and measured on its page.** The
  rule of that project was recalled, and let a part run too far. At 1,000 px in a second it gave
  265 px, by calculation, where the page ran 189 px.
  - A part loses speed evenly, and one curve of Bézier draws that. Linux and Windows take this curve
    by default. The older one, with a loss that grows with speed, stays on other systems.
  - The speed of a finger is the slope of the parabola that fits its places of the last 0.1 s best.
  - The time of a run follows the faster side of the finger, across or down. So a finger that veers
    across sends the part on for longer, though the part goes down alone.
  - A finger that lands on a part that runs and sends it on adds the two speeds.
  - A finger that begins sideways moves nothing until it lifts. Sideways is 1.25 times as far across
    as down.
- **A part follows a finger 8 ms ahead of its last move**, or half the time between two moves where
  that is less. So does the page, to hide the time until the next picture. The part then stands
  that much further once the finger rests.
- **The suite holds frames of ten runs of a finger, and the ends of 25 more.** Each rule has a run
  on either side of it, as a rest of 70 ms and one of 90 ms.
  - Seven of the ten stand within 1.4 px of the page, and 15 of the ends within 0.6 px. While a
    finger is down, the page shows it up to two frames late, and the suite allows for that.
  - In the other three, and in ten of the ends, the next finger lands on a part that still runs.
    The frames stand up to 4.3 px apart.
  - Such an end depends on the moment of the frame after the landing. In these runs the part goes up
    to 27 px in that one frame, and each landing adds its own. So the suite ends each of the ten at
    four such moments, and the end of the page stands among them.
  - The page moves as much. Two rounds of one run ended up to 21 px apart. Where the page skipped a
    frame just then, they ended 55 px apart.
- **Wheel, key and finger take a part from each other as on the page.** The suite holds eleven runs
  where two of them meet.
  - The wheel does nothing while a finger moves the part, or while it runs on. It does move a part
    under a finger that only rests.
  - A key ends a run. It also takes the part from a finger, whose moves are lost until the part is
    where the key sent it.
  - A finger that starts to move the part takes it from a wheel or a key. A tap on a part that still
    glides presses.
  - Nine of the eleven end within 0.5 px of the page. In the other two, one act cuts a run or a
    glide. They end up to 19 px apart, by the moment of the frame in which that happens.
- **What one act cuts goes on until the next frame, and then stands.** So does the page.
- **A part follows the first finger alone.** A page makes a pinch of two fingers, and no window has
  one. So the page went 58 px where one finger rested and the other went 400 px, and this goes
  395 px. The page also goes on with the second finger once the first lifts, and this does not.
- **A part that moves sideways is a second `Scroll`, given each place the other way round.** So the
  rules know one direction. Five fingers over a part that scrolls both ways end within 0.6 px of the
  page, straight and slanted ones.
  - A finger that turns on its way keeps its first direction here. On a page, one part that scrolls
    both ways lets it turn. Unverified: a part in a part that each scroll one way.
- **Two rules of Chromium are left out, since neither shows.** It lets no part run under 30 px in a
  second, and leaves out steps under 0.1 px. Such a run ends within 0.2 px.
- **A finger that rests on its place is a tap, however long it rests.** The page pressed its button
  after 1.5 s too. A touch moves nothing up to 15.05 px, and the page parted 14.9 from 15.1.
- **Windows is read in source alone.** It tells Chromium how many pixels an inch of its screen has,
  and the loss of speed follows that. SDL3 does not tell it, so 96 stands here.
- **Verified by 142 faults planted one at a time on 2027-01-01**, in this module and in
  `typing.nim`. 138 of them fail a test. Three others move a bound by a fifth, and one takes the
  last step of a run. None of the four shows.
- **Unverified:** a finger on a real screen, and a screen that draws 120 frames in a second.

## What is typed

**`typing.nim` says what is one word in a text field, and what one undo takes back.** It came from
`contributor/ronri/pga_visualiser` with its tables, which hold what fields of Chromium 161 did.
`fields.nim` takes it for a window (Fields).

- **Words were compared again over 1,300 random texts on Chromium 159**, and each one stops at the
  same places. Before that, an underscore after a sign and a small digit after one parted in 55 of
  the first 400.
- **Keys that go by one letter go by what a person sees as one.** An accent, a flag and a joined
  picture each count once, and Backspace takes an accent alone. The table of 47 texts holds it.

- **The program keeps the text and draws it.** It hands over the keys that jump by a word or erase
  one, and tells of each change.
- **A text has a fixed length**, so it takes no heap. `glazier.bytes_typed` and
  `glazier.steps_typed` set it, and the count of undo steps.
- **A letter that is cut counts as one sign**, and so does each byte that begins no letter. A page
  shows U+FFFD for each of these signs, and a pasted text or the name of a file can hold them.
  - Unicode calls the cut part a maximal subpart. `TextDecoder` of Chromium 159 read 121,000 texts
    of such bytes on 2027-01-01, and `texts.nim` read each one alike.
  - `std/unicode` reads a letter that was cut as if it went on, so the caret would stand past the
    end of the text.
- **Windows is read in source alone.** Two rules differ there, and the build picks them.
- Cost: a browser parts Chinese, Japanese and Thai by a dictionary. Here a run of any letters is one
  word.

## Saves

**`initSave`, `add` and `finish` save a file whole, or leave what stood at its path.** The ruling
#2053D1 gives the design, and repository issue 1986 the answers of its users. The bytes go into a
second file beside the path, which is flushed and then renamed over the old one. The writers of
pictures and films save through it, so a film under way leaves the old file alone.

**A rename keeps a whole file at the path at each moment, and no other way does.** Three ways saved
over a file of 300 KB and one of 500 KB, and each was killed before each of its system calls. The
table counts those calls by what then stood on the disk. In the last two rows, somebody removed the
second file before the end of the save.

| Way | A whole file at the path | A mixed one, and the new one whole beside it | Both lost |
| --- | ---: | ---: | ---: |
| Write over the old file, as `saving.nim` of `pga_visualiser` | 42 | 0 | 4 |
| Rename a second file over it | 74 | 0 | 0 |
| Copy a second file over it | 106 | 32 | 0 |
| Rename, with the second file removed | 167 | 0 | 0 |
| Copy, with the second file removed | 195 | 32 | 0 |

- Rejected: the first way. A film would also hold the old file in memory, and be open to a crash for
  as long as it runs.
- Cost: room for both files. A disk that has room for one alone refuses the save, and names itself
  full.
- Cost: a second file stays where the program is killed. Its name says no more than
  `glazier_1.part`, because the name of a file can fill all 255 bytes.
- Cost: it stays too where its folder lets nobody remove it by then, or where somebody moved that
  folder away. The save is then whole, and says so.

**The second file is copied over the old one where a rename would lose something.** That is a second
name, another owner or group, or an attribute, as a list of more people who may read. It is so too
where the folder takes no second file, which then stands among the temporary files.

- The bytes past the end of the old file go first, until the disk itself has them. A full disk
  refuses those alone, and the old file is then cut back to what it was.
- A disk that copies on write can refuse the others too. Where it took none of them, the old file is
  cut back as well. Where it took some, the new file stays beside the old one, whole, and the caller
  reads an error.
- The second file is never removed while it is the only whole one. So it stays where the disk
  refuses to cut the old file back. It stays too where a save is refused and no plain file stands at
  the path, as where a pipe took it.
- The copy reads the second file by the handle that made it, and never by its name. In a folder that
  others may write, somebody could put a link in its place, and have a private file copied. Windows
  gives nobody that name while the file is open.
- The name of the second file is on the disk too, before the first old byte goes. Where the disk
  refuses that, the save is refused. Windows gives no such promise. Nor does a folder that stands in
  memory, or one that its writer may not read.
- Cost: a kill during the copy leaves a mix at the path, and the new file whole beside it. That
  holds for a file that a browser marked as a download, and for each file on NFS that shows its
  lists.
- A system other than Linux and Windows takes this way each time. A rename on macOS would drop a
  list of rights that its attributes do not name, recalled and not tried.
- Two programs that copy over one file at once can mix their bytes, and both read no error. Rejected
  for now: a lock, since a bare write has the same fault, and no user saves so.

**A save holds its second file open twice.** The end opens other files in the room of the spare
handle. So a program at the bound of its open files is refused at the start, and not once a film is
made.

- Some file systems refuse bytes only as a handle closes, as over a quota of a network disk. So the
  answer of the spare handle is read while the other one still holds the bytes.
- On Windows, a save opens the file once, and closes it before the rename. That system renames no
  open file.
- Neither handle is one of the first three. A program whose output is closed gives those to the next
  files that it opens, and its lines then go into them.
- Cost: one more open file for each save under way.

**The path is settled at the start.** It is taken from the folder that the program runs in then, and
followed through each link. So a program that changes its folder during a film saves where it meant
to, and a link stays a link.

- Its parts are joined as text. The library takes `..` away with the name before it, and that is
  wrong where the name is a link.
- A program can stand in a folder that is gone. A path through `..` still leads on from there, and
  so does a link at its end.
- A file that its writer may not write is refused at once, since a rename passes over that right.
  Nobody asks to read it, since a person can be let write a file that they may not read.
- A device or a pipe takes the bytes as they come, since a rename would put a file in its place. It
  is looked for before links are followed, because `/dev/stdout` leads to a pipe by no path. Where
  that one leads to a plain file, a save replaces the file, and what the program printed there.
- A plain file that takes the place of a device in that moment is refused, and never cut.
- Once the disk has the bytes, the path is asked once more. So a file that was made read-only during
  a film stays, and so does a pipe or a link that took the path. The save is then refused.
- That question never waits for a pipe. Another program can hold the file on lease, as a server of
  files does. The save then asks again every 10 ms, for up to a minute.
- Windows does not tell here what a link names. So a save goes through a link there by a copy, and
  refuses a link to nothing.
- Cost: a person who may not pass some folder above their own is refused, though a path from their
  own folder would do.
- Cost: a rename drops the flags of an inode, as `chattr` sets them. A copy drops the bits that name
  an owner to each run, as any write by others than root does.

**A replacement of Windows can fail half way.** `ReplaceFileW` can remove the old file, and leave
the new one under its own name (its error 1176). So a save then moves the new one onto the free
path.

**A save waits for the disk itself, with `fsync`.** So the new file is on the disk before the old
one goes. Then the folder is flushed as well.

| Size | Bare write, not flushed | Free path | Rename | Copy |
| --- | ---: | ---: | ---: | ---: |
| 3 KB | 0.02 ms | 0.3 ms | 0.3 ms | 0.4 ms |
| 3 MB | 0.6 ms | 2.4 to 2.5 ms | 2.4 to 2.8 ms | 5.3 to 5.9 ms |
| 20 MB | 5 ms | 11 to 12 ms | 15 ms | 36 ms |

- The table gives the median of 25 saves, run twice, on the disk of the container.
- Copy is of a file with a second name, over one of equal length.
- A film of 120 frames takes as long as before, within the spread. A picture of 1440 by 900 takes
  0.4 to 0.9 ms more, of about 17 ms.
- Its cost on a slow disk is unmeasured.
- A file system without `fsync` or without attributes is taken as it is, as FAT has no attributes.
- **Unverified:** a true loss of power. On macOS, `fsync` leaves bytes in the drive itself, recalled
  from its manual. No test cuts the power.

**Each answer of the C library is read, since a full disk shows itself in some of them alone.**
`close` of the standard library drops its answer. A flat picture of 700 by 700 pixels was lost whole
so, in each of 40 colours. Its file fits the 4,096 bytes that the C library holds back.

- **`fclose` alone is not enough.** The C library of Wine 9.0 writes the last bytes there and
  answers 0 on a full disk. So a save flushes first. It flushes before it goes back to the start of
  a film too. Wine and Linux both name a refusal there, so that is a guard.
- **The error of a refusal can be stale on Windows.** Under Wine 9.0, no error is set where a disk
  takes part of the bytes, or where the C library holds no more files open. The last error then
  stays that of an earlier call, as "file already exists", or it is empty. So a save clears it
  before each call. It names a refusal without one as a full disk, 112, or as too many open files,
  4.
- Rejected for that: `errno` of the C library. Under Wine it was as stale as the last error. Cost of
  the meaning that a save gives: another cause without an error would take the same name.
- The first error is the one that a caller reads, since it is the cause of those after it.

**On a page, all three fail the build, and name a `Blob`.** The browser hands that to a person as a
download, and answers for it.

*Checked.* **Verified by `test_each_call.nim`, which refuses each call to the system in turn, and
kills the program before each.** It does so for bytes, a picture and a film, over each kind of old
file, on Linux.

- A refused write takes half of its bytes, or none.
- A third run refuses each call after the first too, as a disk that somebody pulls out. A fourth
  refuses two kinds of call each time.
- Somebody else acts before each call. They remove the second file or the old one, or put a file, a
  pipe or a link in its place. They also take rights away, or give the old file a second name. The
  end is that of one order, but for the open moments that the next section names.
- After three of those acts, each later call is refused in turn, and after one the program is killed
  before each.
- Two acts fall into one save too, the second of them while the second file is written once more.
- After a refusal, the old file stands and no second one does, or the new one stands whole.
- After a death, the old file or the new one stands whole at the path, and a free path can still be
  free. Where a copy was under way, the new one stands whole beside it.

`suites/test_saves.nim` holds the places, the rights and the bytes, with random files over random
old ones. `test_careless_library.nim` holds saves to a C library that drops a refusal or names none.
It also holds them to a file system without `fsync` and attributes, and to a replacement of Windows
that fails half way.

Verified by 170 faults planted one at a time on 2026-12-28, each of which fails a test. They ran
where no program can replace a device, since a fault can put a file in its place.

Verified by hand on 2026-12-28, on a disk of 64 KiB with 0 to 40 KB free, on Linux and under Wine
9.0. Each of 540 saves was whole, or it was refused with the old file whole and the full disk named.

- **Under Wine**, links and read-only files are not held. Wine 9.0 makes no link, though it says so.
  It also lets root write a read-only file.
- **Unverified:** a true Windows machine, macOS, and a folder on a network.

## Others during a save

**What somebody else does during a save counts as done before it, or after it.** The wait for a disk
can take seconds, and so can the wait for a file on lease. So a save waits first. Then it asks about
the path and the name of the second file, and acts at once.

- A rename onto a free path takes it only while nothing stands there. Linux and Windows can ask for
  that in the rename itself, and some file systems cannot. The call needs glibc 2.28 or later,
  recalled and not tried.
- **Open:** a rename over a plain file has 8 calls to the system between the last question about the
  path and itself. It has 10 where files have labels of SELinux. What somebody does at the path
  there is lost, as a change of its rights.
- **Open:** the name of the second file can go between its question and the rename, or the removal,
  which follows at once. The save is then refused, or takes a file that somebody put at that name.
- **Open:** Windows renames no open file, so the second one is closed before that. Where the rename
  is refused, it is opened by its name again, and somebody can have swapped it by then.
- **Open:** during a copy, the second file is the only whole one. Both files are lost where somebody
  removes it then, and the program is killed before the copy ends.

**A second file that lost its name is written once more, before the old one is touched.** Somebody
can remove `glazier_1.part` during a long film, as a tool that tidies a folder does. The bytes then
stand under no name, so a kill during a copy from them would lose both files.

- The name must lead to the very file that the save holds open. A file of somebody else at that name
  stays, and so does one of another save. Where the system does not tell, whatever stands there
  stays.
- Where the second name goes too, the save is refused, and the old file stands.
- Rejected: a new name for the same bytes. Linux gives none to a file that has lost its last one
  (`linkat`, tried).
- Cost: room for the bytes twice over, since the removed file goes only with its last handle. A disk
  without that room refuses the save, and the new bytes are lost.

**The second file belongs to its writer alone, until a rename follows at once.** It then gets the
rights that the old one has by then, where owner, group and attributes are equal. Rejected: those
rights from the start. Another group could then read a private file, and so could everybody among
the temporary files, and a killed program would leave it so.

- It is made only where its name is free, and opened by that one step. So nobody can put a link in
  its place, and have a save write elsewhere.
- Its name is never that of the path itself, which would be removed at the end.
- Cost: those rights come after the wait for the disk, so a loss of power can leave the new file
  private. The flush of the folder takes them along on ext4, recalled and not tried.
- Among the temporary files it never gets other rights, since everybody can look there. A rename can
  still follow, where the old file is gone by then, and the new one is then private.

*Checked.* As Saves gives, by the acts of somebody else in `test_each_call.nim`.

## Private files

**The writer of a private file alone may read it and write it, from its first byte.**
`contributor/bangu/rictadni` asked for it on repository issue 1986, for a paid answer and the text
of a person. Each other save gives a new file the rights of any new file, and keeps those of an old
one.

- **A private save always renames, and never copies.** A copy would keep the rights of the old file,
  and a program that held it open would read the new bytes. So the second file always stands beside
  the path. A folder that takes no new file refuses the save.
- **It replaces a plain file or a link, and nothing else.** A link is never followed, since somebody
  else could lead it to a file of theirs. A pipe, a device and a folder are refused, and so is a
  file that its writer may not write. The path is asked at the start, and once more at the end.
- **Rights are given by number, and then read back with the owner.** The mask of a person can take
  the right to write from a new file too. A disk can also say that it gave rights which it does not
  have. Or it gives each file to one owner, as a disk of Windows mounted on Linux does, and that
  owner would read it. The save is refused there.
  - Cost: a network disk that maps the writer to another number refuses each private save. It does
    so too where that number is only shown.
- **On Linux, a folder can give each new file a list of more people who may read.** The file keeps
  that list, but its rights leave those people none. Another user was refused such a file on
  2027-01-01, and read a common file beside it.
- **A folder that all share refuses a save over a name of somebody else, before its first byte.**
  The system lets nobody take such a name away, as in the folder of temporary files. Else the save
  would fail at its end, and the new bytes would be gone.
- **A link to a device is replaced too.** So root can turn `/dev/stdout` into a file by this.
- Cost: the new file loses the owner, the attributes and the second names of the old one. An old
  file with a second name keeps its bytes under that one, with the rights that it had.
- Cost: on Windows, `is_private` changes nothing. A new file there takes the rights of its folder,
  and this writes no list of them. Rejected for now: such a list, since no user asks for it.
- Cost: a file that is a mount of its own refuses the rename at the end, where a common save copies
  over it.
- The administrator of a machine reads each file all the same, and so does a program that the writer
  starts.

*Checked.* **Verified by tests over each place, on Linux.** One saves under five masks over seven
kinds of place. In `test_each_call.nim`, each call is refused in turn, and the program is killed
before each. Somebody else also acts before each call. Under Wine, random files are saved so,
and nothing reads their rights.

Verified by 26 faults planted one at a time on 2027-01-01. Tests catch 24 of them. One other leaves
out the bits that name an owner to each run, and no new file had them. The last one stood in a line
that is gone. 12 more were planted after a review, in what it changed, and tests catch 11. The other
one asks about the path after an earlier refusal, which no save here meets.

A disk that gives each file to somebody else was mounted by `bindfs` on 2027-01-01. Root and another
writer were refused there, and no file stayed. Their saves on a disk of their own went through.

**Unverified:** macOS, where a list of a folder can name a person whom the rights do not bind
(recalled). So is a disk of Windows or of a network, mounted for real.

## Pictures

**`writePng` writes a picture as a PNG file, in a stream.** It replicates the Portable Network
Graphics Specification, Third Edition (W3C Recommendation, 24 June 2025). The table in the header
of `src/glazier/chunks.nim` maps each name to its section. The writer makes one form alone: 8
bits for each of red, green and blue, with no alpha and no interlace.

**Pixels come as bytes or as numbers, with the width and the height beside them.** OpenGL gives a
window as three bytes for each pixel, and a canvas and the pictures of the teacher are numbers of
four. The program stops where the pixels do not fill the picture.

- Rejected: a type of glazier for a pixel. A window then needs a cast, whose length the caller
  writes by hand, so a buffer that is too short passes. Its name also clashes with types of users.
- Rejected: a height that the writer works out from the count. Bytes with an alpha then pass as a
  picture of another height.

**No copy of the picture is made.** The rows go through zlib one by one, and each 32 KiB of packed
data goes to the file as a chunk. The original, `src/desktop/image.nim` of `pga_visualiser`,
filters the whole picture into one buffer and packs it into a second one. Three forms were tried on
the same pictures, each as the median of 5 to 9 runs:

| Picture | Whole, in memory of the caller | In a stream |
| --- | ---: | ---: |
| Window of 1440 by 900 | 22.6 ms, 7.4 MiB | 19.4 ms, 32 KiB |
| Window of 5120 by 2880 | 184.1 ms, 84.4 MiB | 148.3 ms, 32 KiB |
| Poster of the attractor, 2048 by 2048 | 381.9 ms, 36.0 MiB | 367.5 ms, 32 KiB |
| Poster of the Julia set, 2048 by 2048 | 103.2 ms, 36.0 MiB | 88.2 ms, 32 KiB |
| Poster of the lace, 2048 by 2048 | 59.4 ms, 36.0 MiB | 44.8 ms, 32 KiB |

- The posters are those of `curator/teacher`, whose pixels are numbers of four bytes. `image.nim`
  takes bytes alone, so its column holds the copy into them: 12 MiB of the 36, and about 7 ms.
- The two pictures of a window are made up: a flat panel beside a shaded disc. The memory of zlib
  itself is not in the table, and both forms take it.
- The third form asked the caller for each row, by a routine. It was as fast, and rejected because
  each caller then writes that routine.
- Cost: a file grows by 12 bytes for each chunk after the first.

**Each row stands as it is, and zlib packs at its own level 6.** Filters that take the pixel
before, or the row above, were tried on the three posters, at level 6. They change the size by -21%
to +75%. The row above helps the lace alone, and each other pair is worse. Level 9 saves 3% to 16%,
and takes 1.6 to 10.5 times as long.

**A caller has to look at the outcome, since the compiler refuses a call that drops it.** The
writer gives the error of the system where the file is not whole, as an `Option[OSErrorCode]`. It
saves through `saves.nim`, so the path then keeps what stood there. Rejected: an exception, which a
caller can forget until a person meets it.

**On a page, `writePng` fails the build, and names `canvas.toBlob`.** The browser has an encoder of
its own there. Both files hold the same pixels. The file of Chromium also holds an alpha of 255 for
each pixel, and its chunks are shorter. Neither one names a colour space.

*Checked.* Verified by `suites/test_pictures.nim`. A reader there takes each file apart by the text
of the specification. It shares only zlib with the writer, and works out the checksum bit by bit.
Each random picture is written four ways, from both forms of a pixel and both orders of the rows,
and all four files are equal.

**The refusals are held too.** The suite refuses a file at each of its first and last bytes, and at
random ones between. It does so with the limit of Linux on the size of a file. A second test lifts
that limit at the first refusal, so the file has a hole and the later bytes arrive.

**Two programs hold what the suite cannot reach.** `test_zlib_memory.nim` answers for zlib that it
finds no memory. `test_picture_page_refusal.nim` holds the words that a page reads. The refusals of
the system are held where Saves says.

Verified by 29 faults planted one at a time on 2026-12-28, each of which fails a test. They cover
the order of rows and lights, and each chunk. They also cover what the writer gives back, the words
of each stop, and both refusals of the compiler. One shows only in a program of 32 bits.

Verified by hand in Chromium 159.0.8154.112 on 2026-12-28: it reads each of the three posters, of
4,194,304 pixels, with no light apart from the source.

**Each test program that runs also passes as a Windows program, under Wine 9.0**, verified on
2026-12-28. Tests that need Linux skip there, and two tests of the careless library run there alone.
The compiler was gcc 13 of mingw-w64, with `-d:mingw --cpu:amd64 -d:release --passL:-static`.
`test_zlib_memory.nim` takes no `-static`, because it answers for zlib itself. The runner has no
Wine, so these runs are by hand.

- By hand, a disk there with 0 to 60 KiB free names error 112 for each picture and film that does
  not fit. A missing folder names error 3.
- They also pass as a program of 32 bits on Linux, with and without the checks of Nim.
- **Unverified:** a true Windows machine, and macOS.

## Films

**`initFilm`, `add` and `finish` write a film as an animated PNG, frame by frame.** The same
specification defines it, in its sections 4.9 and 11.3.6. The film keeps each colour and plays for
ever. A viewer that knows no films shows the first frame.

**A film of any length takes the memory of one frame.** The storyboard of `pga_visualiser` keeps
each frame until its end, and then writes a GIF. Four forms were run twice on its 120 frames:

| Form | Half size, 720 by 450 | Whole size, 1440 by 900 | Memory at half size |
| --- | ---: | ---: | ---: |
| GIF, `src/desktop/gif.nim` | 402 ms, 1.02 MB | 1,594 ms, 2.63 MB | 117.6 MB |
| Animated PNG, whole frames | 509 ms, 2.31 MB | 1,747 ms, 6.10 MB | 1.0 MB |
| Animated PNG, rows that changed | 251 ms, 1.17 MB | 850 ms, 3.11 MB | 1.0 MB |
| Animated PNG, box around change | 254 ms, 1.14 MB | 873 ms, 3.04 MB | 1.0 MB |

- **Each frame after the first holds the rows from the first to the last that changed.** The box is
  2% smaller, and no faster. An equal frame adds one row, and 44 of the 120 are equal.
- One frame of the whole size takes 3.3 ms in the median, and 17 ms at most. Frames of numbers take
  6.0 ms and 20 ms, since each number is taken apart.
- The memory of zlib itself, about 268 KB, is not in the table. Each frame takes it, and gives it
  back.
- The film owns the memory of one frame, which it takes once and never grows. Rejected: memory of
  the caller at each frame, because a wrong buffer would spoil the film in silence.

**A GIF was rejected, though a better one than that of the storyboard exists.** Its frame holds 256
colours at most, and a half-size frame here has 451 to 1,732.

- The 216 fixed colours of the storyboard give no pixel of the 120 frames its own colour. The ground
  of the window goes from `#10131a` to `#000033`, which is navy blue.
- Colours fitted to each frame give 99.2% of the pixels their own colour, in 0.89 MB. That is 23%
  smaller than the film here. It needs LZW and a fitting of colours, where a film needs three more
  chunks of the PNG writer. Measured with Pillow 13.0.0, so its time in Nim is unmeasured.
- Cost: a place that takes a GIF alone takes no such film. A user who names one would decide this
  again.

**The count of frames stands at the start of the file, so `finish` goes back there.** The caller
need not know the count first. Until then the second file of the save says 1 frame, and nobody
sees it unless the program is killed. Cost: a pipe refuses that step, and `finish` then gives its
error.

**A frame stands for 11 ms at least, though the authority allows 0.** Chromium shows a frame of 10
ms or less for 100 ms, so such a film would play far too slowly. Measured by screenshots of films of
100 frames: 10 ms asked gave 99.5 ms, and 11 ms gave 11.1 ms. Time is told to the nearest
millisecond, so 60 frames a second play 2% slower.

**The compiler refuses three mistakes.** They are a dropped outcome, a second owner of the film, and
a frame after its end. It sees the last two because a film moves and is never copied.

- It sees a frame after the end only in the routine that owns the film. A global, a `var` parameter
  and a closure need `film.move.finish`, and a frame after that stops the program.
- A film that nobody finishes gives its memory back, and its path keeps what stood there. No
  compiler sees that mistake.
- Other mistakes stop the program: a frame of another size, a time out of range, and a film with no
  frame. Rejected for now: an outcome for each, since the one caller has a window of a fixed size
  and a fixed time. A film of a live window would ask for more (Open questions).

**On a page, all three fail the build, and name `MediaRecorder`.** That gives a video, whose pixels
are near to those of the canvas and not equal. Recalled, and not measured here.

*Checked.* Verified by `suites/test_films.nim`. A player there puts the frames together by the text
of the specification. It reads 200 random films, each written four ways, and all four files are
equal. The refusals are held as those of a picture are. `test_film_late_refusal.nim` and
`test_film_copy_refusal.nim` hold what the compiler says.

Verified by 48 faults planted one at a time on 2026-12-28, each of which fails a test. They cover
which rows a frame brings, its time, its number and its place in the file. They also cover what a
film gives back, and each refusal. Some show only in a film as large as a window, or in one of more
than 256 frames, and the suite plays both.

Verified by hand on 2026-12-28, on the 120 frames of the storyboard. Pillow 13.0.0 reads both films,
and Chromium 159.0.8154.112 the half-size one, with no light apart from the source. A scratch copy
of `pga_visualiser` wrote its storyboard through these three calls, with each frame equal. The run
under Wine is that of Pictures. **Unverified:** a true Windows machine, and macOS.

## Ink

**`letters.nim` and `shapes.nim` draw in the pixels that Chromium gives a page on Linux.** A letter,
its halo and its shadow, a box, a border and a line come back as one byte of coverage for each
pixel. The program blends its own colours with them, so glazier holds none.

**They are a port of the software rasteriser of Skia, which Chromium draws letters with there.**
Tables in the headers of the modules map each name to its source. The port takes the rounding along:
heights go to a quarter of a pixel, and slopes to a table of inverses.

**A point of a letter is rounded as FreeType rounds it, since Chromium reads font faces by it.** The
size of one unit goes to 1/65,536 of 1/64 of a pixel first, and the point then to 1/64. The two
steps part from one step in one letter of 200. `Y` of Noto Sans at 18 px is one of them.

- Rejected: the exact area of each pixel, which `src/desktop/ink.nim` of `pga_visualiser` computes.
  It is half as long. In letters of 24 px and more, 0.6% to 0.8% of its pixels stand more than 16 of
  255 from those of the page. Some stand 130 away.
- Rejected: Skia itself. Each user would then build a large library in C++ for a few of its
  routines (Article II.8).
- Rejected: Dear ImGui, `stb_truetype` and FreeType as they draw. None of them rounds as the
  browser does.
- Cost: these are the rules of one version. A later Chromium can round otherwise, and no check
  sees that, since the runner draws no page here.

### Where the page and the window still part

In each other place that was tried, every pixel is equal.

- **A round box, or a line, that stands elsewhere on the page.** Chromium rounds numbers by their
  size, so it draws one box in two ways at two places. Glazier gives the pixels of one place, so a
  program can keep them. A shadow has its own picture on the page, so its place changes nothing.
  - 2,006 random round boxes and borders of 12 to 110 pixels stood off each seam, at whole pixels of
    scale 1 (2027-01-01). 153 of them part by more than 6 of 255, and 7 by more than 13. The worst
    is a border of 22 px, by 89 in 39 pixels. None of 994 borders of one pixel parts by more than 6.
  - One box of 70 by 110 px with a border stood at 210 places. The page drew it as here at 196. At
    the other 14, all in one row, it parts by up to 58 in 14 pixels. So the place is the cause.
  - A copy that drew each of 300 boxes at its place on the page had all of them equal.
  - Shapes are inked for the place 16 px from the corner of a tile. At 48 px, 89 of the 2,006 would
    part. That change waits in the queue, since each digest of `test_shapes.nim` has to be drawn
    anew for it.
  - Of 300 random lines and outlines, 4 part, by up to 6.
  - Rejected: to draw each shape at its place in the window. It would then change as it moves, and
    the page would be met only where both stand at the same place.
- **A shape that two tiles of the page share.** The page draws in tiles that start each 254 px, and
  cuts the shape there. Most cards and panels are larger than that, so most of them meet it.
  - Of 744 cards, buttons, menus and the like, at densities 1 to 2, the worst was a ring of 3 px
    around a field. It parts in 520 pixels, by up to 78. A circle parts in 66, by up to 83.
  - The same shapes in tiles of 4,096 px lose that difference. Blurred shadows never have it.
- **A letter whose outline comes from `stb_truetype`.** Its `stbtt_vertex` cannot tell a point that
  the font face states midway from one that it leaves out. It also adds the place of a part before
  anything is rounded. Up to 0.4% of the pixels of a size part, by up to 48 of 255. An outline of
  `glyphs.nim` has neither fault.
- **Nine letters of Noto Sans: `ǹ`, `ḿ`, `ṃ`, `ṅ`, `ṣ`, `ẹ`, `ị`, `ọ` and `ụ`.** The feature `ccmp`
  takes each of them apart, and the browser then places the mark by an anchor of the font face. The
  mark stands a fraction of a pixel from there. HarfBuzz named the nine, and no letter of the
  other five Noto font faces of the store. It was asked for each letter that is no mark and goes
  from left to right.
- **A letter over 256 px.** Skia draws it as a shape, and gives it no contrast. In one letter of 257
  to 400 px, 719 to 1,390 pixels part, by up to 66. A letter of 256 px has each pixel.
- **A letter that the desktop has its browser fit to the pixels, or give coloured edges.** The pages
  here come from a browser that opens no window, which does neither. Recalled, and not measured.
- **Unverified:** letters on Windows and macOS, where the system draws those of a browser. So are
  boxes where the browser draws with the graphics card, since this container has none.

### Rules that a reader can stumble over

- **A shape is moved to one corner before it is drawn.** Its pixels then never depend on its place,
  so a program can keep them. The corner stands at 16 px, where the page drew each shape that the
  suites hold.
- **Chromium cuts an arc by other sums than Skia alone does.** It sets
  `SK_SUPPORT_LEGACY_CONIC_CHOP` in `skia/config/SkUserConfig.h`. Without that, 17 of 195 shadows of
  round boxes parted.
- **A letter ends at the edge of its own picture, and a shape can pass its outline.** Rounding can
  move a side past the outline. For a letter, Skia cuts the side there. For a shape, it drops what
  stands past the outline, but not in a whole row of a convex one.
- **The count of points matters.** Skia looks for crossings only where an outline has few points for
  its height. So the port keeps each point that Skia has, and adds none:
  - The straight way back to the start of a part is no step. `stb_truetype` writes one, and the
    browser has none. That step alone changed 33 of 1,600 random letters.
  - Nor is a step that goes nowhere, which the browser leaves out. It changed 9 of them.
  - The outline of an open line does go back to its start by a step.
- **Edges that are alike keep the order of the sort of Skia.** The walk takes them in that order. A
  plain sort changed 6 of 1,600 random letters.
- **A curve is gone round by curves, never by many short steps.** The height of each step is rounded
  to a quarter of a pixel, so short steps draw a stair.
- **An outline is a rectangle where a side holds more points too.** Skia draws each rectangle by a
  rule of its own, and so does the port.
- **A cubic can stand still in its middle.** A line along it then takes a circle there, and the way
  of the curve comes from the part before. Its halo has a gap without the circle.
- **Black ink on a page and ink on the picture of a letter add up by two formulas.** They part by 1.
- **Contrast is that of Skia on Linux: gamma 1.2, which it cuts to 76/64, and contrast 0.2.** The
  level of an ink comes from three bits of each of its lights. Each of 80 random colours took the
  table that the page took.
- **A halo is as wide as `stroke-linejoin: round` with twice the reach.** It covers both sides of
  the outline, under the letter.
- **A border starts at the upper left corner, and that of a circle at its right side.** The end of a
  line is rounded from its start, so the order shows.
- **The page has three ways to a shadow of a box**, and so has the port:
  - A long sharp box takes a formula, which blurs by less than a third of a pixel too.
  - A large round box takes the shadow of a small one, whose middle is stretched. So a panel costs
    no more than its patch, whatever its size and its radius.
  - Any other box is drawn on a picture of its own, and blurred there.
- **A shadow is blurred in room that reaches past the patch.** So a patch shows the part of the
  shadow that stands there, whatever stands beside it.

**Each machine gives the same pixels.** `FLAGS_INK` in `outlines.nim` tells the C compiler to round
each step of math alike. The suites then give the same digests on x86-64, in 32 bits, under Wine and
on ARM. Without the flags, 100 of 6,000 random shapes parted on ARM, and three of the suite in 32
bits.

**`Area` is the room that a program keeps for all of it.** Its lists stand on the heap, and grow to
those of the largest patch and outline once. A letter after that takes no memory. The probe
`inkWord` counts it.

- The walk ends where the patch ends, and passes the rows above it without ink. A strip at the foot
  of a border 30,000 px high takes 1.4 ms, and one at its top 0.01 ms. The probe `inkStrip` holds
  that end.
- Rejected: lists of a fixed length. A font face, a curve or a panel of a user would then meet a
  bound that nobody can explain to it. `POINTS_MAX` of `pga_visualiser` was one.
- Edges that are alike cost no more than others, because the sort takes a heap where it parts badly.
  Edges that all cross each other do. A zigzag of 20,000 points takes 0.8 s, and one of 100,000
  takes 30 s.

| Drawn | Time in the median | `ink.nim` of `pga_visualiser` |
| --- | ---: | ---: |
| Letter of 16 px, at density 1 | 5 to 6 µs | 5 to 6 µs |
| Letter of 32 px, at density 1 | 8 to 10 µs | 9 to 11 µs |
| Halo of a letter of 16 px | 20 to 24 µs | 71 to 105 µs |
| Shadow of a letter of 16 px, blurred by 4 px | 15 to 18 µs | 22 to 25 µs |
| Round box of 140 px a side, with a radius of 12 px | 9 µs | not taken |
| Its shadow, blurred by 16 px | 0.4 ms | not taken |
| Line of 1.5 px through 201 points | 0.3 ms | not taken |

The speed of the container swings by a factor of two, and the table holds its fast half. A frame
draws a letter once for each size, quarter of a pixel and level, and keeps its pixels.

**Places are bounded at 32,767 px, as Skia bounds them.** A place past that stops the program, and
so does one that is no number. `float32` tells 1/256 of a pixel up to twice that place, which a line
around the shape can reach.

- Rejected: to cut such a shape at the edge of the patch, as Skia does at the edge of its page. The
  program knows better where a line ends that passes behind the eye.
- Cost: a program that throws points far off its window has to cut its lines first. A pane does that
  for its user (Pane over the scene).

*Checked.* These authorities hold it, each in `test_letters.nim` or `test_shapes.nim`. The last
four are digests of all pixels, whose shapes come from a generator that the suite and a script
share.

- **The area of each shape**, by samples of each pixel. The mean pixel stands at most 0.02 from it,
  where a full one is 1.
- **Pictures of Chromium**, in `pictures_page.nim`: letters of a font face that is ours, their halos
  and shadows, turned letters, boxes, borders and lines.
- **400 random letters that Chromium turned**, each eighth one by a quarter of a circle
  (2027-01-02). Each pixel is that of the page.
- **1,600 random letters and halos of Chromium, and 1,068 shadows.** The generator doubles points,
  lays curves on one line, and draws ovals and cusps.
- **1,500 random boxes, borders and shadows of a style sheet**, circles among them.
- **4,520 random shapes on a canvas of Chromium, at any fraction of a pixel.** Some are thinner than
  a pixel, or nearly a rectangle. 400 are larger than their patch, and 120 have up to 3,200 points
  on a few places. The canvas starts a border at another corner, so skia-python 144.1 drew those.
  It drew 800 shadows of sharp boxes too.

**Verified by hand on 2026-12-31, on each side of the same code:**

- 15 other starts of each generator gave 24,000 letters, 16,020 of their shadows, and 102,300
  shapes. Each pixel was that of Chromium or of Skia.
- The 94 printed letters of ASCII in Inter, at six sizes and four quarters, have each pixel of
  Chromium. From `ink.nim`, 40% to 87% of their pixels parted.
- 300 faults were planted one at a time in the nine modules. 31 did not build, and the suites
  noticed 239. One of the 30 others showed a gap, and it has its check now. The last 29 give the
  same result, or move a bound that only a tie or a letter of thousands of pixels meets.
- 24,000 calls took places, sizes and outlines that no window has, and some took 6,000 points. Half
  ran under the checkers of gcc for addresses and undefined behaviour. 3,000 broken font faces did
  too, and 6,000 more in 32 bits. Each call ended, or stopped with its words.

The scripts that drew the pictures and the digests stand on repository issue 2025. A new version of
Chromium takes one run of them.

**The suites hold laws as well.** Used room gives the pixels of new room, a patch those of the
whole, and a moved shape its own. A halo holds what stands within its reach, and a shadow keeps the
ink.

## Text

**`glyphs.nim` reads a font face, and `lines.nim` lays out a line as a page of Chromium does.** So a
window knows which glyph draws each letter, where each one stands, and where a text breaks. Nothing
here draws: a program inks each glyph by `letters.nim`, and keeps its pixels.

**A page has to ask for `text-rendering: geometricPrecision`.** Chromium on Linux bends letters to
the pixels of a coarse screen otherwise, and rounds how far each one moves the line on. Glazier does
not replicate that, because the same text then has another width on each screen. Cost: each page
sets that rule.

### The font face

- **Glazier reads the outlines itself, and needs no `stb_truetype`.** The pixels of a letter depend
  on points that its `stbtt_vertex` cannot tell apart (Ink, Where the page and the window still
  part). The authority is the OpenType Specification 1.9.1. It leaves open an outline that begins
  with a bend, and a glyph that begins elsewhere than its outline. FreeType decides both here.
  - Rejected: FreeType itself. Each user would build or ship a library whose hints and rasteriser
    nobody uses here.
- **Outlines of both kinds are read**: quadratic ones of the table `glyf`, and cubic ones of the
  table `CFF `, which Commit Mono has.
- **A part of a letter keeps its place apart, as a step `Part`.** The browser rounds the place of
  `´` in `é` by itself. Cost: a reader of the steps has to know a step that `stbtt_vertex` lacks.
- **`FontFace` keeps the bytes of its file**, and reads each answer from there. It takes 0.06 ms to
  read Noto Sans of 610 KB, and 0.3 ms to read Commit Mono of 275 KB. Cost: 86 KB more for each, for
  the rules of `alternates.nim`. So a program keeps one of each as a global, and never copies it.
- **The heights of a line come from `hhea`, or from `OS/2` where the font face asks for that.**
  FreeType chooses so, and it asks `OS/2` too where `hhea` holds zeros. Liberation Sans and
  Liberation Serif ask for a gap between lines, and FreeSans asks for `OS/2`. The font faces of the
  store do neither.
- **A font face that is variable, packed or made of bitmaps is refused**, and so is one of several
  in its file. One that lacks a table that letters need is refused too. It ships with the program,
  so the program stops at once.
  - So is each one whose `calt` holds a rule that `alternates.nim` does not read. Inter and
    JetBrains Mono are such font faces.
  - Cost: in 4,500 files that were broken on purpose, a few stopped at the bounds of a list, with no
    words of glazier. None was read past its end, and none looped.

### The line

- **The first font face that has a letter draws it**, as `font-family` of a style sheet has it. A
  letter that none has shows as the box of the first one. So does a letter that is cut.
  - Cost: a browser draws `Ž` by `Z` and a mark, where the first font face has both and no `Ž`. Here
    the next font face draws it, and the line then takes the height of both. Noto Sans and Noto
    Serif lack no such letter up to U+1FFF. Commit Mono lacks 58, and Noto Sans Math 500.
- **Blanks count as one, and as none at both ends of a line**, as `white-space: nowrap` has it. The
  end of a line and a tab are blanks too. A text field keeps each of them, which `is_typed` asks
  for.
- **A sign that a page hides takes no room**, as U+2060 or the selector after `✔`. Letters join and
  move across it. U+200C alone keeps the letters beside it apart. Cost: between two capitals of
  Commit Mono, a page gives U+00AD the room of one letter, and glazier gives it none.
- **A space that the font face lacks is as wide as its name says**, by the rules of HarfBuzz.
- **A text of Latin, Greek or Cyrillic takes the rules of its own script.** A sign that each script
  uses takes those of the letter before it, or of the first letter at the start. A closing bracket
  takes those of its opening one. Chromium never takes that one off its list, so a further closing
  bracket takes them again.
- **`fi` joins by the feature `liga`, and letters lean or join by `calt`**, as a browser does
  unasked. Room between letters turns both off, and a feature that the program names stays. Sources
  of Chromium 159 say so too: `font_features.cc`, and `script_run_iterator.cc` for the brackets.
- **Places are sums of whole parts of 1/65,536 px**, one for each advance and each pair, as
  HarfBuzz gives them to the browser. The browser cuts the size to 1/100 px first, and to 1/64 px
  after that. Kerning takes the size before the second cut.
- **A height counts in 32 bits**, since 900 units at 75 px are 67.5 px and go down to 67 there. The
  room under the line goes up where it was rounded down, and takes that pixel from above.
  - The browser turns a multiple into percents first. It halves the room between lines toward zero
    in 1/64 px, and then down to a whole pixel. `line_utils.cc` and `length_functions.cc` say so.
  - A height in pixels goes to the nearest 1/64 px, where a multiple is cut down to it.
- Cost: a line of no letters is as high as any other. A page gives a box with no text no height.
- **A line keeps its lists**, so a program lays it out anew with no new room from the heap. 88 bytes
  take 22 µs.
- **The script of a letter comes from `Scripts.txt` of Unicode 18.0.0.** Cost: Unicode gives some
  signs to a list of scripts, as `·`, and the browser heeds that list. Glazier does not, so 3 of
  6,000 texts that mix such signs with four scripts part from the page.
- Cost: no script whose letters join, as Arabic, no text from right to left, and no mark that is
  placed over a letter.
- Cost: a run of more than 512 letters keeps its plain forms, as `alternates.nim` bounds them.
- Rejected: HarfBuzz. It is far more than these tables, and each user would have to build it.

### The breaks

- **A line breaks between two signs by one table of 29 groups**, which pages gave. Chromium has a
  table of its own for ASCII, and takes ICU for the rest. So the two part in rules that neither
  states alone, as for a number and its unit.
  - A page was asked about each code point of Latin, Greek, Cyrillic, Chinese, Japanese and Korean,
    and of signs and emoji, in eight texts each. Ten kinds of answer came back, and each code point
    takes the group of its own, but for those that the costs below name.
  - Rejected: the Unicode Line Breaking Algorithm as it stands. It breaks `and/or` after the stroke,
    and Chromium does not.
- **A part of a text keeps what the text before it says**: the script of its signs, and the brackets
  that stand open. So a second line that begins with signs stands as on the page.
- **A line that ends at a soft hyphen shows one**, by U+2010 where the first font face has it.
- **`breakLines` lays a line out some four times, whatever it holds.** It lays out more than fits,
  takes the last break that the letters show, and asks the breaks beside that one. A text of 1,056
  bytes takes 1.0 ms at any width. To lay it out once for each word took 1.9 ms at 280 px, and 32 ms
  in one line. A window that a person resizes breaks each text anew in each frame.
  - A word that is longer than its line is cut where the line ends, and never read to its own end.
    One of 50,000 bytes takes 81 ms in a box of 300 px.
- Cost: a flag beside `%`, `°` or a sign of money breaks otherwise than on the page. So does a tone
  of skin on what is no person. So do the signs of U+2E00 to U+2E5D and U+FE10 to U+FE6B, and marks
  over two letters. So do the letters that syllables of Korean are built of, where they stand alone.
- Cost: a mark on a sign of ASCII that is no letter, as U+0301 on `/`, can change where a line
  breaks. The page asks another table there. 12 of 56 such texts part.
- Cost: a box narrower than one letter takes `ffi` apart as `f`, `f`, `i`, and a page as `ff`, `i`.
- Cost: Thai, Lao and Khmer break nowhere within words, where Chromium asks a dictionary.

### What holds the lines

*Checked.* `suite_lines.nim` holds the font faces of the store in `drive`:

- every glyph of 11 font faces, with its outline, its advance and its letters, is the one that
  fontTools 4 reads;
- 5,054 letters in eight font faces, six sizes and four quarters have each pixel of the page;
- 46 texts stand as on the page, 24 break as there, and 40 lines are as tall.

`test_lines.nim` holds each two of 212 signs, 44,944 pairs, and 221 texts that a rule names.
`test_glyphs.nim` builds its font faces by the text of the specifications, and `test_scripts.nim`
holds every code of Unicode by one digest.

**Verified by hand on 2027-01-01 against Chromium 159.0.8154.112:**

- 78,667 letters alone: each pixel of each one is that of the page, but for the nine letters of Ink.
- 371,154 letters in 5,459 lines, at five scales: 27 stand at the next quarter of a pixel, and the
  reason is not known. Sums in 32 bits put 17 off in one set, where these put one.
  - Each other pixel is that of the page, or parts by 1 of 255. That holds for 3,484 of 43.8 million
    pixels, where two letters touch and the comparison blended them by its own sum.
- 35,411 texts at five scales: 10 have a letter 1/64 px from its place, which the page tells in such
  steps.
- 17,699 heights of lines: five part, each of letters over 256 px (Ink). 7,296 more, of plain sizes
  and multiples in three font faces, all agree.
- 576 lines in 48 font faces of the container: three part, by 0.12 px, in FreeSerif. Its `ccmp`
  takes `éà` apart.
- 41,796 lines of 6,000 texts in boxes: one breaks elsewhere. 3,000 texts with soft hyphens: one
  does.
- 60,000 random texts of the signs, and 5,344 of numbers and units: none breaks elsewhere. 28,400 of
  Chinese, Japanese and emoji: 603 do, for the costs that The breaks names.
- 400 faults, planted one at a time in `lines.nim`, `glyphs.nim`, `programs.nim`, `texts.nim` and
  `tables.nim`. 42 did not build, and the suites caught 321. Later tests catch 24 more, and the last
  13 change nothing that a line shows.

The scripts that drew the pages stand on repository issue 2025.

### Kerning and forms for a program that sets text itself

**`kerning.nim` and `alternates.nim` also serve a program that lays out its text in each frame**, as
one with Dear ImGui does. Dear ImGui reads neither table.

- **`read` of kerning takes the moves of all pairs of printed ASCII at once.** A line then costs one
  lookup for each letter. It takes 0.7 ms for Noto Sans, once as the program starts.
  - A reader of its own took 0.2 ms, by walking each part once. It was a second copy of the rules of
    `glyphs.nim`, so both ask `tables.nim` now (Article II.9).
- **`move` gives 0 for a pair with a letter past ASCII.** The teacher and `dance_ontology` answered
  on repository issue 1986 that this serves them. A word such as `café` then stands a fraction of a
  pixel wider than on a page.
- **`read` of alternates takes `calt` always, as a browser does unasked.** The program names other
  features, as `ss01` and `ss02` of Commit Mono, which join `->` into one mark. `is_joining = false`
  leaves those out, as a browser does in a field. `is_spaced = true` leaves `calt` out.
- **A rule of another kind in a feature that is read stops the program as the font face is read.**
  Inter does, since its `calt` joins letters outright. Rejected: to leave such a rule out, because
  the window would part from the page with no word of it.
- **Three rare moves of kerning are passed over**, as the header of `kerning.nim` says. 240 font
  faces of the container were read, and none stopped the program.

*Checked.* `test_kerning.nim` and `test_alternates.nim` build font faces by the text of the
specification, and hold each form that the modules read. Verified by hand against HarfBuzz on
2026-12-31. Each of 9,025 pairs moves alike in Commit Mono, Noto Sans, Noto Serif, DejaVu Sans and
Inter. Each of 40,000 random lines of Commit Mono takes the same forms, with `ss01` and `ss02`.

## Shown words

**Two modules hold a program to its table of shown words** (Article XIII). `literals.nim` finds each
word that a source writes itself, and `words.nim` makes each word of the table longer for a test.
Neither one finds all, so a project takes both.

- **`literals.nim` reads the source**, so it finds a word beside the table whatever a test opens. It
  misses a label that goes through a variable, and it sees no box.
- **`words.nim` serves a test of the page or the window**, which sees each word that is drawn and
  each box that cuts one. It misses each state that the test never opens.

They come from `contributor/ronri/pga_visualiser`, whose names of its own helpers stood in the check
itself. Here each project gives its names as `Conventions`.

**The source is read as text, and no compiler runs.** So a build asks before it compiles, whichever
compiler it has. One read of 157 KB takes 2 to 5 ms, and one text of 1.6 MB, as a font face in
base64, takes 30 ms. Measured with `-d:release` on 2026-12-31. The first is `src/browser/bridge.nim`
of that project.

- Rejected: the parser of Nim and that of TypeScript. They read code exactly, and each build would
  then need both. They serve as judges below instead.
- Cost: code that builds text in a way that no rule knows passes in silence.

### Which words count

- **An attribute counts where the standard calls it translatable** (HTML 3.2.6.2 and ARIA 6.4).
  It counts on each element, because an element that a script defines can show it too.
  `value` of a submit button counts as well, though HTML names two other buttons alone, since the
  browser draws it. `style` does not, as `content` of an element itself draws nothing.
- **`translate="no"` marks data**, with the attributes of its element, as HTML has it. No mark of
  this project's own was made, since a browser that translates a page reads this one.
- **A call counts at the arguments that a person reads.** Most projects have a helper such as
  `make("span", "row", words)`, whose first two arguments are names. So each entry of
  `calls_showing` gives its arguments, and a list of bare names was rejected.
  - A conversion as `cstring("alt")` shows its text only where the call around it does not name a
    thing by it.
- **A whole sentence counts in the place of a name too, and so does text between two tags.** Such a
  text is found before it reaches a call. A label in a variable is not, because a class name reads
  alike. A sentence passes where code compares it, where the project keeps it, and where a person
  who works on the code reads it.
- **What an event of a page runs is read as a script**, as `onclick` holds.
- **Texts that code joins are read as one.** So a sentence that goes over two lines counts. An
  attribute that opens in one text and ends in the next is read as an attribute.
- **A word is two letters in a row, in any script.** Letters of formulas are none, such as `𝐦𝐧`.
  Cost: a unit of two letters counts, as `ms`, and stands in the table beside its figure. A word of
  one letter passes, as `a` or one Chinese character.

### How a longer word is made

**A text is repeated, at the lengths that `GUIDE.md`, How to show words, gives.** So it breaks into
lines where the text itself does. A label of one word stays one word, as a compound of German does.
Rejected: a filler such as `more more`, which breaks a label of one word into lines, so a box that
cuts a long word passes.

- **The marks `«` and `»` stand round each text.** A word with no mark came past the table. Each
  font face for text draws both. Brackets were rejected, because data opens with one more often.
- Cost: a project whose own words hold these marks cannot tell its words from others.
- Eight projects of this repository hold a copy of such a routine today, read on 2026-12-31.

### What holds the rules

*Checked.* Verified by `suites/test_literals.nim` and `suites/test_words.nim`, in C and as a script.
They hold each name of each list, and the examples of the suite of `pga_visualiser`.

By hand on 2026-12-31, 400 small faults were planted at random, one at a time. 8 did not build, and
a test noticed 341. The other 51 were read one by one. Four showed a gap, and the suites now hold
each of those. The other 47 change no finding in a source that somebody would write.

**Four other programs read the same sources, and each difference is explained.** By hand on
2026-12-31, with scripts that `nim r koch check` does not run:

| Judge | Read | Where they part |
| --- | --- | --- |
| Lexer of Nim 2.4.4 | 415,949 texts of 6,883 files | nowhere |
| Parser of TypeScript 5.9 | 352,282 texts of 3,959 files | nowhere |
| Chromium 159.0.8154.112 | 10,000 made pages and three real ones | two texts, both real |
| Syntax tree of TypeScript | the same texts as its parser | 96 texts, none of them shown |
| Syntax tree of Nim | 415,644 texts of 6,854 files | 1,297 texts, named below |

- **The first two tell where each text stands, and whether it holds a word.** Chromium tells which
  words of a page a person reads, and which are data. The two trees tell what a call or a write does
  with each text.
- **One file is left out of the first row.** It belongs to the tests of Nim, and is broken on
  purpose.
- **The tree of TypeScript finds 859 texts that code hands over**, and the rules here find the same
  859.
- **1,265 of the 1,297 stand in a comparison, beside `in`, or in a branch `of`.** The two draw the
  line at another place there, as in `check name == "a" & rest`. In 1,087 of them the rules here let
  the text pass and the tree does not, and in 178 it is the other way round. Of all these, 30 drawn
  at random were read by hand, and none was a shown word.
- **The other 32 have no reader either:**
  - 21 are the default of a parameter or of a field;
  - 7 go on into a method, as `"key".cstring`, which the script that asks the tree does not follow;
  - 4 stand in code that a macro quotes, which the tree takes as an argument.
- **Both texts of the real pages are words.** One is Arabic and one comes from a style sheet, and
  the script that asks Chromium looks for neither.
- 40,000 pieces of real sources, cut and broken at random, stopped no routine.

**On real pages, the check finds what stands beside a table.** On `pga_visualiser` it finds no word,
as the check of that project does. On its mock-up of a panel it finds three words more and two
false ones fewer. On the page of `contributor/sincopa/dance_ontology`, whose table is not whole, it
finds 40 words with one convention.

## Probes

**`tests/probes.nim` does once what a person waits on glazier for, so `koch check-costs` holds its
cost** (`curator/overseer/PROVENANCE.md`, Costs of probes). The probes write a picture from each
form of pixel, begin a film, add a frame to it and end it. They also save a text over an old file.
They draw a word, its halo, a panel, the top of a tall border and a curve.

They draw three frames of a pane: the first one, one that shows the same, and one whose curve moved.
They draw four more of a graph of 5,000 points. The first one inks it. In the next ones it begins to
slide, slides within the blocks that were inked, and brings a new block into sight. They declare the
120 controls of a list, list them for a screen reader, and move the pointer over them. They lay out
a list of 60 names that stands open, and type a letter that only the last name begins with.

They also read a font face in two ways, read its outlines, and shape one line of figures. They lay
out one line of text, and break one text of 498 bytes. They read three sources for shown words, and
make labels longer.

- **A build waits for the check of shown words, so each of its kinds of source has a probe.** Each
  one reads one short part 60 times over, as long as a real file. The parts hold comments, quotes
  in patterns, joined texts and data, which the rules read most.
  - `readScriptLong` holds one long text, and many comments inside one write. A search that starts
    anew at each place takes time by the square of either one. Two such forms were planted. One made
    ten times the instructions, and one read 95 MB more.
- **`addGraphSlid` holds that a graph which slides inks nothing.** It executed 0.75 million
  instructions, where the first frame of the graph took 90 million (2027-01-01).
- **`readOutlines` holds that no outline copies its font face.** A nested routine once captured the
  font face, and each call then copied 255 KB. The count of bytes showed it, and no test could.
- **The slow cases that a person meets most have a probe each.** One frame changed in each row, one
  in a few rows and one not at all. One save takes the place of the old file by a rename, and one
  by a copy.
- **The first rows of the picture pack well, and the others badly.** With bad rows alone, zlib did
  the same work at levels 6 and 9, so no probe named a slower level. With good rows alone, the
  picture would fill no chunk of the file.
- **A row is as wide as that of a window, and the text is longer than one piece of a copy.** So a
  row and a copy both take a second piece, as they do in real use. The picture has 16 rows.
- **The program works in a folder of `/tmp`, and names `/tmp` as the folder of temporary files.** A
  save reads both paths. Before that, the length of `TMPDIR` moved a save by up to 47
  instructions of 105,793. Since then, two such lengths give the same counts of the program itself,
  and so did the runner of GitHub, 2026-12-28.
- **Verified by hand, by planted faults, and each one failed the check.** Each probe names one or
  more of these:
  - level 7 of zlib in place of 6, and a row that goes to zlib byte by byte;
  - a row compared byte by byte, an equal frame written whole, and the count of frames written
    twice;
  - a flush after each piece of a save, and a copy that goes over the old file in small pieces.
- Cost: no probe holds what the card does for a pane, since a probe opens no window.
- Cost: a wait for the disk stays unseen, since a probe counts the work of the program alone.
- Cost: no probe holds the slowest content. A picture of four random levels took 2 to 2.5 times
  as long as this one, at the same size. Zlib then searches longer, and the check holds none of its
  instructions.
- Cost: two rare cases have no probe. One is a save that writes its second file once more, since
  somebody removed it. The other is one whose folder takes no second file.
- Cost: each variable of the environment adds to the bytes that the C library reads for a save. 300
  more of them added about 600, which is past the band for `writePicture`. `check-costs` counts both
  sides under one environment. So compare two outputs of `count-costs` only from one shell.
- Cost: the order of the imports of `probes.nim` moves the bytes that the C library reads. For
  `readModule` they went from 648,032 to 553,804, at the same instructions and calls (2026-12-31).
  The library reads whole blocks, and the constants of the program then lie at other places. So a
  rise of those bytes alone is no slower code.
- Cost: one count of the file takes 41 s on this container.

## Dependencies

**The modules that draw are ports of source of Skia**, and `src/glazier/NOTICE.md` holds its
notice. A program that holds them has to pass that notice on.

- Origin: `https://skia.googlesource.com/skia`, branch `chrome/m159`, read on 2026-12-31. The
  licence is BSD-3-Clause.
- The port is Nim, and nothing of Skia is built or linked. The table in the header of each module
  names its files.

**SDL3 opens the window, and OpenGL draws in it.** Both are external concerns, which no part here
exists to understand (Article II.8).

- SDL3: `https://www.libsdl.org/release/SDL3-3.4.22.tar.gz`, with the digest that `builds.nim`
  holds. Its licence is zlib's. It is built into `build/`, and never committed.
- OpenGL: the version of the machine, by the package `libgl-dev`.
- For tests alone: `xdotool` and `xsettingsd`, whose versions are whatever the machine has.

**The Brotli library of the system unpacks a `.woff2`** (`libbrotlidec`, MIT licence), in a build
and never in a window. It is a codec too. `faces.nim` loads it as it runs, so a program that unpacks
nothing needs none. Its package is `libbrotli1`, and its version is whatever the machine has.

**The suites on Windows carry one font face, Commit Mono** 5.3.0 of Fontsource, under the SIL Open
Font License 1.1. Its bytes come from the store of the repository, and the text of that licence from
its publisher, `https://openfontlicense.org/documents/OFL.txt`.

**Zlib of the system packs and checks each picture and frame** (`-lz`, zlib licence). It is a codec
that no part here exists to understand, and it stands wherever OpenGL does (Article II.8).
`tools/build.nim` names its package, `zlib1g-dev`. Its version is whatever the machine has.

**A feature of the nimble file requires tallier, by the address of this repository**, as
`curator/knoller` does. `tests/probes.nim` alone imports it, for the mark of a probe. So a project
that requires glazier clones nothing more, and names no second package.

- Origin: `https://github.com/mraxilus/delegations`, in the folder `curator/tallier`, at commit
  `4ae5eea20d05e59f7a115f4dacf06c230a6d930d`. The licence is the Prosperity Public License 3.0.0,
  as `tallier.nimble` gives it.
- Rejected: the name `tallier` with an override in `atlas.config`, as `GUIDE.md` gives it. Atlas
  reads the requirement of a feature that nobody asked for too, so each importer would need that
  override (`curator/knoller/PROVENANCE.md`, Stages of one run).
- Verified by hand with Atlas 0.16.3, 2026-12-28, from a scratch project that requires glazier. It
  needed no override for tallier, cloned glazier alone, and saved a file through it.
- Cost: Atlas needs `--feature:probes` at `install` and at `pin`. Without it, `atlas pin` writes a
  lock that names no commit, which `koch check-files` refuses.
- Cost: a restore clones this repository, which took 8 s and holds 109 MB.

## Open questions

- **Should a line place marks over their letters?** It takes the features `ccmp` and `mark`, and
  would end the nine letters of Noto Sans that part from the page (Ink). It would also show a letter
  that has no glyph of its own with its mark. The first user whose text holds such a letter decides
  it.
- **Should `kerning.nim` stay, and the surface of `alternates.nim`?** A program that takes
  `lines.nim` needs neither. Each user that sets its own text in each frame does. The last such user
  that changes over decides it.
- **Should a letter over 256 px be drawn as a browser draws it?** It takes a second way to ink an
  outline, without contrast. The first program that shows so large a letter decides it.
- **Should somebody remove what a killed program leaves?** A second file then stays as
  `glazier_1.part`, whole or cut, and nothing here deletes it. It can be the only whole copy, so to
  delete it unasked is wrong. A window could offer it at its next start. The first person who finds
  one would decide this.
- **Should a rename carry the attributes of the old file along?** A file with any attribute is
  written over today, so a kill can leave a mix at its path. To copy each attribute to the second
  file first would let a rename take its place. It costs a rule for each attribute that the system
  refuses to copy. The first person whose files carry lists or marks would decide this.
- **Should a caller learn where a second file stayed?** It stays where it is the only whole one, and
  the outcome gives the error alone. A window could then tell a person where the new file is. The
  first window that saves a person's work decides this.
- **Should a film follow a live window?** Its size can change, and a frame can stand for less than
  11 ms or more than a minute. Each of these stops the program today, and an outcome or a rule for
  each would not. The first program that records its window while a person works in it decides
  this.
- **Should a program open two windows?** The events of all windows come on one queue, and the window
  that takes an event carries it by its own scale. The first program that needs a second window
  decides it.
- **Should a program name its own order of `Tab`?** Controls stand over each other in the order in
  which they are declared, and `Tab` follows that order too. The first program whose layers stand
  otherwise decides it. A sheet could then name its layer.
- **Should SDL3 be built with D-Bus?** A Linux desktop can then show its own dialog, where Zenity is
  not installed, and SDL3 can hear of its settings. It costs one more package for each machine that
  builds. A person whose Linux desktop shows no dialog would decide it.
- **Can one panel, written once, be drawn on the page and in the window?** Today the style of a
  page and the look of a window are written twice, and a comparison holds them equal. One
  description would remove most of that comparison. It would also replace the page of
  `pga_visualiser`. The small pattern of `curator/teacher` is the place to try it, once a window
  can be opened from here.
- **Should a field of numbers read a comma for the point?** Chromium 159 does so once its own
  language is German, whatever that of the page is (2027-01-01). This field drops the comma, so
  `0,5` becomes 5. It takes the sign from the program, and a rule for text that came from elsewhere.
  The first user whose language writes a comma decides it.
- **Should a picture name its colour space?** The specification encourages an encoder that knows
  its samples are sRGB to say so (12.2). The canvas of Chromium does not, and the page and the
  window now agree. A person who sees other colours in a saved picture than on the screen would
  decide it.
