# glazier

A glazier cuts glass and fits it into windows. This project gives the parts with which one core
serves a browser page and a desktop window, so that nobody can tell the two apart.

- **You bring your own looks, colours and words**, and glazier holds none of them.
- **It says which place or control an input reached.** What that act means stays with you.
- **You import only what you link.** A program in the terminal takes one module, and no window.

The Architect asked for it on [one core for a page and a window
(#1986)](https://github.com/mraxilus/delegations/issues/1986). That issue also gives the order in
which the other parts arrive.

## What is here

| Import | Gives | Links |
| --- | --- | --- |
| `glazier/pictures` | a picture as a PNG file | zlib |
| `glazier` | all that a window needs, which is `glazier/pictures` today | the same |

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

- **The compiler refuses a call that drops the outcome.** It is `none` where the file is whole.
- **The file has to stand on the disk to count as whole.** A full disk is named, however small the
  picture is.
- **Read back with a pack alignment of 1** (`GL_PACK_ALIGNMENT`), so that no gap stands between
  rows.
- **On a page, `writePng` fails the build**, because the browser writes the file there:
  `canvas.toBlob(take, "image/png")`.

## Authority replicated

The [Portable Network Graphics Specification, Third
Edition](https://www.w3.org/TR/2025/REC-png-3-20250624/), for the one form that `writePng` writes.

## Build and test

```sh
nim r koch check                            # from repository root: every check a pull request runs
nim r koch test contributor/common/glazier  # this project alone, in C and as a script
nim r tools/build.nim system                # in this folder: the packages that it needs
```

This project publishes no page.

## Status

One part is here, the PNG writer. It passes its suite in both C builds, and the page refuses it. No
project imports it yet. Unreviewed by a human.
