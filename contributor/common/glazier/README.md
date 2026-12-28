# glazier

A glazier cuts glass and fits it into windows. With its parts, one core is to serve a browser page
and a desktop window. Nobody can then tell the two apart. **Three parts are here today, which write
a picture and a film, and save any file.** The others stand in
`contributor/ronri/pga_visualiser`.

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
| `glazier/saves` | any file, and the old one until the new one is whole | nothing |
| `glazier` | each part of a window that is here, so all of these today | the same |

## How to use it

`GUIDE.md`, How to add a dependency, gives the steps by which a project of this repository imports
this one.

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
- **On a page, all three fail the build**, because the browser writes the file there:
  `canvas.toBlob(take, "image/png")` for a picture, and `MediaRecorder` for a film. Any other file
  goes to a person as a `Blob`.

## Authority replicated

The [Portable Network Graphics Specification, Third
Edition](https://www.w3.org/TR/2025/REC-png-3-20250624/), for the one form that each writer makes.

## Build and test

```sh
nim r koch check                                   # from repository root: every check
nim r koch test contributor/common/glazier         # this project alone, in C and as a script
nim r koch count-costs contributor/common/glazier  # what each wait costs the machine
nim r tools/build.nim system                       # in this folder: the packages that it needs
```

This project publishes no page.

## Status

Each part passes its suites in both C builds on Linux, and as a Windows program under Wine 9.0.
The page refuses them. **Unverified:** a true Windows machine, and macOS. No project imports it yet.
Unreviewed by a human.
