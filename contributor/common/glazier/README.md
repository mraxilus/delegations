# glazier

A glazier cuts glass and fits it into windows. With its parts, one core is to serve a browser page
and a desktop window. Nobody can then tell the two apart. **Two parts are here today, which write a
picture and a film.** The others stand in `contributor/ronri/pga_visualiser`.

- **You link only what you import.** A program in the terminal takes one module, and no window.
- **You bring your own looks, colours and words**, and glazier holds none of them.

The Architect asked for it on [one core for a page and a window
(#1986)](https://github.com/mraxilus/delegations/issues/1986). That issue also gives the order in
which the other parts arrive.

## What is here

| Import | Gives | Links |
| --- | --- | --- |
| `glazier/pictures` | a picture as a PNG file | zlib |
| `glazier/films` | a film as an animated PNG file | zlib |
| `glazier` | each part of a window that is here, so both of these today | the same |

## How to use it

`GUIDE.md`, How to add a dependency, gives the steps by which a project of this repository imports
this one.

```nim
import std/[options, oserrors]
import glazier/pictures

# Picture that program drew: red in lowest byte, first row at top.
let failure = writePng("lace.png", 2048, pixels)
if failure.isSome: echo "Picture is not saved: ", osErrorMsg(failure.get)

# Window that OpenGL read back as `GL_RGB`, whose first row is lowest one.
let pixels_window = cast[ptr UncheckedArray[Rgb]](addr READBACK[0])
let failure_window = writePng(
  "window.png", width, pixels_window.toOpenArray(0, width * height - 1), RowFirst.Bottom
)
```

```nim
import std/[options, oserrors, times]
import glazier/films

proc record(steps: openArray[Step]) =
  ## Write film of window, whose frames go to file one by one.
  var film = initFilm("board.png", width, height, RowFirst.Bottom)
  for step in steps:
    step.draw
    film.add(pixels_window.toOpenArray(0, width * height - 1), initDuration(milliseconds = 80))
  let failure = film.finish
  if failure.isSome: echo "Film is not saved: ", osErrorMsg(failure.get)
```

- **The compiler refuses a call that drops the outcome.** It is `none` where the file is whole.
- **A film keeps one frame in memory, however long it is.** An equal frame costs one row of it.
- **A frame stands for 11 ms or more**, since a browser shows a shorter one for 100 ms.
- **A film ends once.** The compiler refuses a frame after `finish`. Where the film is a global,
  write `film.move.finish`.
- **`none` says that the system took each byte.** A full disk is named, however small the picture
  is. A loss of power right after the call can still lose the file.
- **Read back with a pack alignment of 1** (`GL_PACK_ALIGNMENT`), so that no gap stands between
  rows.
- **On a page, both fail the build**, because the browser writes the file there:
  `canvas.toBlob(take, "image/png")` for a picture, and `MediaRecorder` for a film.

## Authority replicated

The [Portable Network Graphics Specification, Third
Edition](https://www.w3.org/TR/2025/REC-png-3-20250624/), for the one form that each writer makes.

## Build and test

```sh
nim r koch check                            # from repository root: every check a pull request runs
nim r koch test contributor/common/glazier  # this project alone, in C and as a script
nim r tools/build.nim system                # in this folder: the packages that it needs
```

This project publishes no page.

## Status

Both writers pass their suites in both C builds on Linux, and the page refuses them. **Unverified:**
a run on Windows or macOS. No project imports it yet. Unreviewed by a human.
