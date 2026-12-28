# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-28 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 9f464c5e277b6c7a |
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
Nobody can then tell the two apart. Intended, and only the writers of pictures and films are here.
A browser gives a page its letters, its controls, its files and its words for a screen reader. A
window has none of these, so its program has to bring them.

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

**`chunks.nim` is for its two siblings alone.** It binds zlib, writes one chunk of a file and packs
rows. The umbrella leaves it out, so its names can change with any version.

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
asks for the last bytes with `fflush` before it closes the file, and reads both answers. Rejected:
`close` of the standard library, which drops them.

- **`fclose` alone is not enough.** The C library of Wine 9.0 writes the last bytes there and
  answers 0 on a full disk. A flat picture of 700 by 700 pixels was lost so in silence. The writer
  flushes before it goes back to the start of a film too. Wine and Linux both name a refusal there,
  so that is a guard. A true Windows machine is unmeasured.
- **The error of a refusal can be stale on Windows.** Under Wine 9.0, no error is set where a disk
  takes part of the bytes, or where the C library holds no more files open. The last error then
  stays that of an earlier call, as "file already exists", or it is empty. So the writers clear it
  before each call. They name a refusal without one as a full disk, 112, or as too many open files,
  4.
- Rejected for that: `errno` of the C library. Under Wine it was as stale as the last error. Cost of
  the meaning that the writers give: another cause without an error would take the same name.
- The first error is the one that a caller reads, since it is the cause of those after it.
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

**Three programs hold what the suite cannot reach.** `test_careless_library.nim` holds both writers
to a C library that drops its last write, or that refuses and names no error. `test_zlib_memory.nim`
answers for zlib that it finds no memory. `test_picture_page_refusal.nim` holds the words that a
page reads.

Verified by 45 faults planted one at a time on 2026-12-28, each of which fails a test. They cover
each answer of the system, the order of rows and lights, and each chunk. They also cover what the
writer gives back, the words of each stop, and both refusals of the compiler. Four of them show only
in a program for Windows, and one only in a program of 32 bits.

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
need not know the count first. Until then the file says 1 frame. A film that nobody finished has no
end chunk, and its count is wrong where it holds more than one frame. Cost: a pipe refuses that
step, and `finish` then gives its error.

**A frame stands for 11 ms at least, though the authority allows 0.** Chromium shows a frame of 10
ms or less for 100 ms, so such a film would play far too slowly. Measured by screenshots of films of
100 frames: 10 ms asked gave 99.5 ms, and 11 ms gave 11.1 ms. Time is told to the nearest
millisecond, so 60 frames a second play 2% slower.

**The compiler refuses three mistakes.** They are a dropped outcome, a second owner of the film, and
a frame after its end. It sees the last two because a film moves and is never copied.

- It sees a frame after the end only in the routine that owns the film. A global, a `var` parameter
  and a closure need `film.move.finish`, and a frame after that stops the program.
- A film that nobody finishes gives its memory and its file back. No compiler sees that mistake.
- Other mistakes stop the program: a frame of another size, a time out of range, and a film with no
  frame. Rejected for now: an outcome for each, since the one caller has a window of a fixed size
  and a fixed time. A film of a live window would ask for more (Open questions).

**On a page, all three fail the build, and name `MediaRecorder`.** That gives a video, whose pixels
are near to those of the canvas and not equal. Recalled, and not measured here.

*Checked.* Verified by `suites/test_films.nim`. A player there puts the frames together by the text
of the specification. It reads 200 random films, each written four ways, and all four files are
equal. The refusals are held as those of a picture are. `test_film_late_refusal.nim` and
`test_film_copy_refusal.nim` hold what the compiler says.

Verified by 51 faults planted one at a time on 2026-12-28, each of which fails a test. They cover
which rows a frame brings, its time, its number and its place in the file. They also cover what a
film gives back, and each refusal. Some show only in a film as large as a window, or in one of more
than 256 frames, and the suite plays both.

Verified by hand on 2026-12-28, on the 120 frames of the storyboard. Pillow 13.0.0 reads both films,
and Chromium 159.0.8154.112 the half-size one, with no light apart from the source. A scratch copy
of `pga_visualiser` wrote its storyboard through these three calls, with each frame equal. The run
under Wine is that of Pictures. **Unverified:** a true Windows machine, and macOS.

## Dependencies

**Zlib of the system packs and checks each picture and frame** (`-lz`, zlib licence). It is a codec
that no part here exists to understand, and it stands wherever OpenGL does (Article II.8).
`tools/build.nim` names its package, `zlib1g-dev`. Its version is whatever the machine has.

## Open questions

- **Should a save that fails leave the file that stood at the path?** `pga_visualiser` asks for it,
  on repository issue 1986, for a scene, a picture and a film. Each way keeps the old file on a
  full disk. That choice waits for the code of its repair, which takes the first way.
  - Write over the old bytes, and put them back where the write fails. A link stays, and so do the
    rights and the owner of the file. A crash in the middle can lose both files.
  - Write a second file, which takes the place of the first at its end. The old one then outlives a
    crash. It needs room for both, replaces a link, and drops rights and owner. It also replaces a
    file that nobody may write.
  - Write a second file whole, write over the first, then delete the second. Nobody has tried it.
    It would keep what both others keep. It costs each byte written twice, and a rule for the copy
    that a crash leaves.
- **Should a film follow a live window?** Its size can change, and a frame can stand for less than
  11 ms or more than a minute. Each of these stops the program today, and an outcome or a rule for
  each would not. The first program that records its window while a person works in it decides
  this.
- **What does a frame of a film cost, held by a check?** Today the figures above are measured by
  hand, so a slower level of zlib passes each suite. A check needs the counts of `tallier`, which is
  to move to `common` (repository issue 2025).
- **Can one panel, written once, be drawn on the page and in the window?** Today the style of a
  page and the look of a window are written twice, and a comparison holds them equal. One
  description would remove most of that comparison. It would also replace the page of
  `pga_visualiser`. The small pattern of `curator/teacher` is the place to try it, once a window
  can be opened from here.
- **Should a picture name its colour space?** The specification encourages an encoder that knows
  its samples are sRGB to say so (12.2). The canvas of Chromium does not, and the page and the
  window now agree. A person who sees other colours in a saved picture than on the screen would
  decide it.
