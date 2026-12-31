# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-28 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | bfaabd2b3d9d9392 |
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
Nobody can then tell the two apart. Intended, and two groups of parts are here: those that write
files, and those that test shown words.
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

**`chunks.nim` is for `pictures.nim` and `films.nim` alone.** It binds zlib, writes one chunk of a
file and packs rows. The umbrella leaves it out, so its names can change with any version. The same
holds for `markup.nim` and `roles.nim`, which serve `literals.nim`.

**The umbrella also leaves out `words.nim` and `literals.nim`.** A test or a build takes them, and
no window that runs does. Cost: their names stand in no umbrella, so the header of
`src/glazier.nim` says where they are.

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
compiler it has, and one read of 155 KB takes 3 ms. Measured with `-d:release` on 2026-12-31, on
`src/browser/bridge.nim` of that project.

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
- **A whole sentence counts anywhere, and so does text between two tags.** Such a text is found
  before it reaches a call. A label in a variable is not, because a class name reads alike.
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

**Four other programs read the same sources, and each difference is explained.** By hand on
2026-12-31, with scripts that `nim r koch check` does not run:

| Judge | Read | Where they part |
| --- | --- | --- |
| Lexer of Nim 2.4.4 | 412,762 texts of 6,843 files | nowhere |
| Parser of TypeScript 5.9 | 352,050 texts of 3,959 files | nowhere |
| Chromium 159.0.8154.112 | 10,000 made pages and three real ones | two texts, both real |
| Syntax tree of TypeScript | the same texts as its parser | 89 texts, none of them shown |
| Syntax tree of Nim | 412,457 texts of 6,814 files | 1,404 texts, named below |

- **The first two tell where each text stands, and whether it holds a word.** Chromium tells which
  words of a page a person reads, and which are data. The two trees tell what a call or a write does
  with each text.
- **One file is left out of the first row.** It belongs to the tests of Nim, and is broken on
  purpose.
- **The tree of TypeScript finds 837 texts that code hands over**, and the rules here find the same
  837.
- **1,400 of the 1,404 stand in a comparison or beside `in`.** The two draw the line at another
  place there, as in `check name == "a" & rest`. In 1,218 of them the rules here let the text pass
  and the tree does not, and in 182 it is the other way round. Of all these, 28 drawn at random were
  read by hand, and none was a shown word.
- **The other four stand in code that a macro quotes**, which the tree takes as an argument.
- **Both texts of the real pages are words.** One is Arabic and one comes from a style sheet, and
  the script that asks Chromium looks for neither.
- 60,000 pieces of real sources, cut and broken at random, stopped no routine.

**On real pages, the check finds what stands beside a table.** On `pga_visualiser` it finds no word,
as the check of that project does. On its mock-up of a panel it finds three words more and two
false ones fewer. On the page of `contributor/sincopa/dance_ontology`, whose table is not whole, it
finds 40 words with one convention.

## Probes

**`tests/probes.nim` does once what a person waits on glazier for, so `koch check-costs` holds its
cost** (`curator/overseer/PROVENANCE.md`, Costs of probes). The probes write a picture from each
form of pixel, begin a film, add a frame to it and end it. They also save a text over an old file,
read three sources for shown words, and make labels longer.

- **A build waits for the check of shown words, so each of its kinds of source has a probe.** Each
  one reads one short part 60 times over, as long as a real file. The parts hold comments, quotes
  in patterns, joined texts and data, which the rules read most.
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
- Cost: a wait for the disk stays unseen, since a probe counts the work of the program alone.
- Cost: no probe holds the slowest content. A picture of four random levels took 2 to 2.5 times
  as long as this one, at the same size. Zlib then searches longer, and the check holds none of its
  instructions.
- Cost: two rare cases have no probe. One is a save that writes its second file once more, since
  somebody removed it. The other is one whose folder takes no second file.
- Cost: each variable of the environment adds to the bytes that the C library reads for a save. 300
  more of them added about 600, which is past the band for `writePicture`. `check-costs` counts both
  sides under one environment. So compare two outputs of `count-costs` only from one shell.
- Cost: one count of the file takes 41 s on this container.

## Dependencies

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
- **Can one panel, written once, be drawn on the page and in the window?** Today the style of a
  page and the look of a window are written twice, and a comparison holds them equal. One
  description would remove most of that comparison. It would also replace the page of
  `pga_visualiser`. The small pattern of `curator/teacher` is the place to try it, once a window
  can be opened from here.
- **Should a picture name its colour space?** The specification encourages an encoder that knows
  its samples are sRGB to say so (12.2). The canvas of Chromium does not, and the page and the
  window now agree. A person who sees other colours in a saved picture than on the screen would
  decide it.
