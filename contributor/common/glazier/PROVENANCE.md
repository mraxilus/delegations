# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-28 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 08054a41f1e8957d |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the rulings of the Architect on repository issue 1986. Its
parts come from `contributor/ronri/pga_visualiser`, which built a page and a window from one core
first. There is no vendored source.

The name is that of a person who cuts glass and fits it into windows, as each project of `common`
takes a trade.

Each figure below comes from one container, with 4 cores, on 2026-12-28. The builds are
`-d:release` with Nim 2.4.4, gcc 13.3.0, zlib 1.3 and Chromium 159.0.8154.112.

## Purpose and limits

**Glazier is meant to give the parts that let one core serve a browser page and a desktop window.**
Nobody can then tell the two apart. Intended, and the writer of pictures alone is here. A browser
gives a page its letters, its controls, its files and its words for a screen reader. A window has
none of these, so its program has to bring them.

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

## Pictures

**`writePng` writes a picture as a PNG file, in a stream.** It replicates the Portable Network
Graphics Specification, Third Edition (W3C Recommendation, 24 June 2025). The table in the header
of `src/glazier/pictures.nim` maps each name to its section. The writer makes one form alone: 8
bits for each of red, green and blue, with no alpha and no interlace.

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
checks the answer of the last write too, which comes at the close. Rejected: `close` of the
standard library, which drops that answer.

- With that `close`, a full disk loses the end of a file in silence. A flat picture of 700 by 700
  pixels is lost whole so, in each of 40 colours. Its file fits the 4,096 bytes of the C library.
- Rejected: an exception, which a caller can forget until a person meets it.
- A cut file stays at its path. Rejected: to delete it, because a path can name a device.
- The file that stood at the path is gone once the write begins. Rejected: a second file that takes
  its place at the end. It needs a free name beside the first, and it replaces a link or a device.
- The memory of zlib is taken before the file is opened. So where it is missing, the old file stays,
  and the caller reads that error too.
- **Unverified:** a write that the system refuses after the close, as after a loss of power.

**On a page, `writePng` fails the build, and names `canvas.toBlob`.** The browser has an encoder of
its own there. Both files hold the same pixels. The file of Chromium also holds an alpha of 255 for
each pixel, and its chunks are shorter. Neither one names a colour space.

*Checked.* Verified by `suites/test_pictures.nim`. A reader there takes each file apart by the text
of the specification. It shares only zlib with the writer, and works out the checksum bit by bit.
Each random picture is written four ways, from both forms of a pixel and both orders of the rows,
and all four files are equal.

**The refusals are held too.** The suite cuts a file at each of its first and last bytes, and at
random ones between. It does so with the limit of Linux on the size of a file. A second test lifts
that limit at the first refusal, so the file has a hole and the later bytes arrive.
`test_pictures_memory.nim` answers for zlib that it finds no memory. `test_page_refusal.nim` holds
the words that a page reads.

Verified by 30 faults planted one at a time on 2026-12-28, each of which fails a test. They cover
each answer of the system, the order of rows and lights, and each chunk. They also cover what the
writer gives back, and both refusals of the compiler.

Verified by hand in Chromium 159.0.8154.112 on 2026-12-28: it reads each of the three posters, of
4,194,304 pixels, with no light apart from the source. **Unverified:** a run on Windows or macOS.

## Dependencies

**Zlib of the system packs and checks each picture** (`-lz`, zlib licence). It is a codec that no
part here exists to understand, and it stands wherever OpenGL does (Article II.8).
`tools/build.nim` names its package, `zlib1g-dev`. Its version is whatever the machine has.

## Open questions

- **Can one panel, written once, be drawn on the page and in the window?** Today the style of a
  page and the look of a window are written twice, and a comparison holds them equal. One
  description would remove most of that comparison. It would also replace the page of
  `pga_visualiser`. The small pattern of `curator/teacher` is the place to try it, once a window
  can be opened from here.
- **Should a picture name its colour space?** The specification encourages an encoder that knows
  its samples are sRGB to say so (12.2). The canvas of Chromium does not, and the page and the
  window now agree. A person who sees other colours in a saved picture than on the screen would
  decide it.
