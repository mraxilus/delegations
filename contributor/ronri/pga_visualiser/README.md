# pga_visualiser

An interactive visualiser of rigid geometric algebra. It holds points, lines and planes in a
four-dimensional projective algebra with a rigid, degenerate metric. It holds the operations that
join, meet, project and expand them. Pick two objects and apply an operation, and the object it
derives is drawn where the algebra puts it. That includes the horizon, where the attitude of a line
and the direction of a plane live.

It is a testbed rather than a replication. The algebra itself is the `pga` library, derived from
*Projective Geometric Algebra Illuminated* by Eric Lengyel, and developed in
[replications][replications]. This project depends on that library, and never reimplements it
(Article II.8). Nothing is replicated here. The visualiser exists to make the objects of the
library visible, and its operations checkable by eye.

The same geometry code compiles to two front-ends: a desktop application and a browser page. A rule
stated once is then reached through two mechanisms, rather than asked to agree with itself.

## Authority replicated

None directly. The `pga` library that it depends on replicates the book of Lengyel. This project
replicates no published source. It derives the `exp` and `log` of a motor, which `pga` does not
yet carry, from the operators of `pga`. `src/pga_visualiser/motors.nim` holds them, with the turn
and the sandwich that are built on them.

## Build and test

```sh
nim r koch check                                 # repository root: every check a pull request runs
nim r koch test contributor/ronri/pga_visualiser  # this project alone, three configurations
nim r tools/build.nim assets                     # this project: fetch every font face, once
nim r tools/build.nim web                        # this project: build/pga_visualiser.html
nim r tools/build.nim stretched                  # this project: that page, its words longer
nim r tools/build.nim mockup                     # this project: build/pga_visualiser_mockup.html
nim r tools/build.nim drive                      # this project: drive both front-ends
nim r tools/build.nim desktop                    # this project: binaries/pga_visualiser
nim r tools/build.nim driven                     # this project: drive the desktop alone
nim r tools/build.nim windows                    # this project: a zip of the desktop for Windows
nim r tools/build.nim wine                       # this project: drive that one under Wine
nim r tools/build.nim head                       # this project: is the library pin its head?
nim r tools/build.nim system                     # this project: what to install first
nim r tools/build.nim endian                     # this project: the C suite on a big-endian host
```

It builds on **Nim 2.4.4**. Nothing has to be installed, because koch resolves the pin (`GUIDE.md`,
Toolchain). See Dependencies and vendoring in `PROVENANCE.md` for why the pin is 2.4.4, and why no
release before 2.4.0 will serve.

System packages are declared in `tools/build.nim`, and printed by its `system` subcommand. So this
README names no list that could drift from the one the build reads (issue 60):

```sh
nim r tools/build.nim system | xargs sudo apt-get install -y
```

The browser front-end needs nothing beyond that compiler and Node. The **desktop** front-end links
against SDL3, OpenGL, zlib and AccessKit. Its headless runs need Xvfb and a software GL.

Three of its dependencies arrive as no package. So the build fetches each itself, and refuses one
whose pin misses.

**SDL3** has no `libsdl3-dev` on Ubuntu 24.04, because that release carries SDL2 only. So `desktop`
clones `release-3.2.30` into `dependencies/sdl3`, and holds it at the commit that the tag names. It
builds it into `build/sdl3`, which is a prefix inside the tree that needs no root.

**Dear ImGui** is compiled from source into the binary, rather than linked. It is cloned to
`dependencies/imgui` at its pinned commit. Both are held at a commit rather than at a name that
could move. Both are kept locally and never committed, as the Atlas checkouts are.

**AccessKit** tells the screen reader of the system what each control is. It arrives as archives
that its own project built, held by SHA-256, and serves x86-64 alone.

Nothing has to be run by hand for any of them. Where a machine already carries SDL3 at the pinned
version, that one is used and nothing is built:

```sh
nim r tools/build.nim desktop
```

**The window for Windows 11** is built on Linux too. `windows` writes a zip under `build/windows`,
which a person extracts and starts. `system-windows` prints the packages that it needs beside those
of `system`. Wine is in neither list, and `wine` says so where it is missing. See Window for Windows
in `PROVENANCE.md`.

Atlas restores the `pga` library from `atlas.lock` into `dependencies/`, and it is never committed.
`nim r koch fetch-deps contributor/ronri/pga_visualiser` restores it alone. It is pinned at
`681633c`, which was the head of that library when the pin last moved. The `head` subcommand says
whether the pin is still the head, and a workflow runs that subcommand each day. See Dependencies
and vendoring in `PROVENANCE.md`.

The algebra that every target builds against is four dimensions with a rigid metric. It is set
once in `nim.cfg`, so no entry point repeats it.

`tools/build.nim` assembles the browser page. It compiles the bridge through the JS backend,
type-checks and emits the TypeScript glue, and inlines the font faces. It folds all of it into one
self-contained `build/pga_visualiser.html` that opens from `file://`.

That needs Node and npm alongside Nim. `npm ci` restores the pinned dev dependencies into
`node_modules/`, which is never committed.

`assets` copies every font face that the two front-ends draw with out of the shared asset store of
the repository. Those are the font faces the page embeds, and the font faces the desktop binary
loads. `koch fetch-assets` fills that store, and checks it against
`curator/overseer/src/assets.nim`. Which font faces this project wants is in `tools/build.nim`, and
what bytes each one is belongs to the store.

Both front-ends draw three roles from three families. **Noto Serif** takes titles, **Noto Sans**
takes body and controls, and **Commit Mono** takes code and any text whose columns carry meaning.

Two Noto font faces supply the operators and symbols that neither of the other two carries. They are
merged by unicode-range in the page, and into one atlas on the desktop.

Commit Mono splits its ligatures. Most ride on `calt` and draw unasked. The arrows and comparisons
come from `ss01` and `ss02`, which the page asks for by name. The desktop reads the same rules in
the font face, and joins the same marks. See Font faces and Ink of the window in `PROVENANCE.md`.

Tests run as three configurations of one shared suite. `test_4d` runs at shipped capacities on
the C backend. `test_4d_small` runs at capacities small enough that the tests of the suite reach
them. `test_4d_browser` runs on the JS backend, in five files, and holds the formatting of the
two backends to the same rule.

## Comparison mockups

A comparison mockup is the page of this project with a panel for one open decision. The panel
switches between the options of that decision. Each scenario builds a small scene where the options
part most, marks where to aim, and lists the steps to do there. The Architect does the steps under
each option, and rules on how each one feels as well as on its figures. Only the chosen option is
then built into the project.

```sh
nim r tools/build.nim mockup   # this project: build/pga_visualiser_mockup.html
```

The page that readers run never holds a mockup. The `mockup` subcommand compiles the bridge with
`-d:mockup`, and only that define includes `src/browser/mockup.nim`. The subcommand then appends
`pages/mockup.html` to the page, and names the page after `TITLE_MOCKUP`. The panel reads the
comparison from the bridge, so it holds no option and no scenario of its own. Its scripts, the
measure and the panel, are TypeScript, which the `types` subcommand checks on each run, also while
no comparison is open. The `mockup` subcommand fills them in at the token of `pages/mockup.html`,
the measure first.

| Part | What it holds |
| --- | --- |
| `src/browser/mockup.nim` | The open comparison: question, options, scenes, hooks and routines. |
| `src/browser/exports_mockup.nim` | The four calls of the panel, which the comparison serves. |
| `src/browser/bridge.nim` | One line under `when defined(mockup)` where options part. |
| `src/mockup/panel.ts` | The panel: it builds a scenario, marks targets, and shows each verdict. |
| `src/mockup/measure.ts` | The measure of the panel: the verdict of each run, as pure functions. |
| `pages/mockup.html` | The markup and the style of the panel. |
| `tools/build.nim` | The `mockup` subcommand, which builds the page with all of them. |

No comparison is open now, so the `mockup` subcommand says so and stops. Each closed comparison
stands in the history of `src/browser/mockup.nim`, and shows each part. A comparison defines four
routines, and `exports_mockup.nim` gives each one to the panel as an export. A comparison closed
before that file existed exports the four calls itself. To build it again, rename each export to its
routine, take `string` and `int` in place of `cstring` and `cint`, and remove `{.exportc.}`.

| Routine | Export | What it does |
| --- | --- | --- |
| `describeMockup()` | `nimMockupSpec()` | Returns the comparison as JSON, title to steps. |
| `pickOptionMockup(key)` | `nimMockupSetOption(key)` | Picks the option that has that key. |
| `setUpMockup(i, w, h)` | `nimMockupSetUp(i, w, h)` | Builds a scenario, and returns targets. |
| `readMockup()` | `nimMockupReadout()` | Returns what the panel measures, as JSON. |

To build the mockup for a new decision:

1. Write the question, the options and the scenarios in `src/browser/mockup.nim`. Give each option
   a key, a name of at most three words, and one or two sentences. Define the four routines of the
   table above there.
2. Put each option behind a hook in `mockup.nim`. Call that hook from `bridge.nim` under
   `when defined(mockup)`, and leave the shared modules as they are.
3. Make each scenario show the problem at its worst. Build it a scene of its own, which holds only
   what the case needs. Stand the camera where the options part most, and return the pixels to aim
   at. The panel marks each pixel with a diamond of chevrons, and a drag with chevrons that grow.
4. Give each scenario the measure that the panel reads: `wheel`, `trip`, `pinch` or `pan`. Where a
   decision needs another measure, add it to `src/mockup/measure.ts`, with its case in
   `tools/drive/measure.ts`.
5. Build the mockup, and drive each scenario under each option in Chromium. The figures must agree
   with what the probe of the decision measured.
6. Publish the mockup as an artifact of its own, and link it in the issue of the decision.
7. When the Architect rules, build the chosen option into the project. In the same pull request,
   remove the comparison and its hooks, and keep the panel, the subcommand and this section.

The panel compares what the steps asked with what the eye did. A wheel notch asks the eye's
distance to Sol to scale by 1.12. A pinch asks it to scale by the ratio of the gaps of the fingers.
On a log scale, `as asked` is between three quarters and four thirds of what was asked. `short` is
less, `over` is more up to three times, and `flung` is more than three times.

A pan asks the focus to move with the pointer: the same bounds hold on that share, and `still` is
under a fiftieth of it. A round trip is `returned` where the eye ends within a hundredth of a home
distance of its start, and `off` where it ends further.

A run waits, and says why, where its reading holds nothing to measure. That is a pan whose drag
began with the focus on no pixel, or a round trip whose reading carries no distance. A set-up that
returns an error stops the run, even where the error is empty.

## Layout

```
src/pga_visualiser.nim        umbrella: bootstrap order, re-exports
src/pga_visualiser/           geometry and model, reachable from either front-end:
                              objects, euclid, boundary, mesh, tessellate, camera,
                              scene, selection, picking, outline, framing, interaction, fingers,
                              storyboard, orrery, neighbourhood, starfield, history,
                              format, help, message, wording, look, timings,
                              exceedance, ramp, typing, marking
src/…/motors.nim              motors pga does not yet carry; deleted when it does
src/desktop/main.nim          desktop entry point: window, event loop, headless runs
src/desktop/sdl3.nim opengl.nim  bindings to the window system and to GL
src/desktop/screen.nim extent.nim  the scale of the screen, and sizes and places carried by it
src/desktop/gui.nim gui_shim.cpp  facade over Dear ImGui, and the C++ it needs
src/desktop/renderer.nim      the GL renderer: one program per record kind
src/desktop/panel.nim         every part over the 3D view, laid out at the page's places
src/desktop/controls.nim      each control and text of those parts, drawn as the page draws it
src/desktop/ink.nim           coverage of each pixel by a shape, as the browser counts it
src/desktop/ink_letters.nim ink_shapes.nim  letters, and boxes, rings and lines, as shapes
src/desktop/kerning.nim alternates.nim  which letters close up, and which take another form
src/desktop/font_tables.nim   numbers and lists out of the tables of a font face
src/desktop/touch.nim         a finger on those parts: tap, scroll and run on
src/desktop/glide.nim         where a panel stands in each frame, after the wheel or a key
src/desktop/anchoring.nim     how far it scrolls, so that what shows stays as rows above it change
src/desktop/choosing.nim      what is lit in list that field opens, by keys and by pointer
src/desktop/speech.nim        what each control says, to a screen reader and to the log
src/desktop/accesskit.nim     bindings to the library that answers a screen reader
src/desktop/dialog.nim        the system's own dialog for the path of a file
src/desktop/arena.nim         scratch arena the exporters write through
src/desktop/texts.nim         each text that a panel writes, and what the mouse marks of it
src/desktop/outside.nim       the mouse of Windows, for the one run that moves it
src/desktop/image.nim gif.nim PNG and GIF encoders, for storyboard frames
src/browser/bridge.nim        every value the page draws, compiled through the JS backend
src/browser/mockup.nim        the open comparison, which `-d:mockup` alone includes
src/browser/exports_mockup.nim  the four calls of the comparison panel
src/browser/*.ts              DOM, WebGL and event wiring alone; gated file kind
src/mockup/panel.ts           the comparison panel, which the mockup page alone carries
src/mockup/measure.ts         the panel's measure, which the drive harness checks alone
pages/shell.html              committed markup, with tokens the build fills
tools/build.nim               the build script: declare, types, web, stretched,
                              mockup, drive, desktop, driven, windows, wine, alike, assets,
                              head, system, system-windows, endian, clean, wander
tools/catalogue.nim           the catalogue of shown words, read as text
tools/front_ends.nim          each word that the page or the window alone shows, and why
tools/alike.nim               the states both front-ends walk, and what differs between them
tools/wander.nim              a walk of both that chance writes from a seed
tools/literals.nim            each word that a front-end writes itself, read pure
tools/stretch.nim             words made longer than the catalogue holds them, pure
tools/head.nim                the pin of the library against its head, read pure
tools/sdl3.nim                whether SDL3 configured itself with OpenGL, read pure
tools/windows.nim             the text beside the window for Windows, its scales and its runs, pure
tools/woff2.nim               a font face of the page unpacked for the window
tools/drive/                  the Playwright harness the drive subcommand runs
tests/suites.nim              every law, over one seeded pool of objects
tests/suites/                 one module for each suite, and the pool they share
tests/test_4d.nim             C backend, shipped capacities
tests/test_4d_small.nim       C backend, small capacities
tests/test_4d_browser*.nim    JS backend, same suite in five parts
dependencies/                 PGA library, restored by Atlas; never committed
```

## Published

The browser front-end is published, so it can be opened rather than rebuilt. Publish it again from
`build/pga_visualiser.html` after any change that alters what the page shows. Put the URL in the
pull request, and in the message that says the work is ready.

| Page | State | What it shows |
| --- | --- | --- |
| [PGA Visualiser][home] ![][home.svg] | tool | points, lines and planes in 3D, built by algebra |

[home]: https://claude.ai/artifact/MPkWJfAdRAhmzL4gqvGpPf
[home.svg]: pages/pictures/pga_visualiser.svg
[shot]: shot.png

The URL lives here, so that a reader of this repository finds where the page is published. The first
row is the home page of the project, and this is its one page. `koch build-home` shows its picture
and its text on the card of this project, on the page of the repository.

The desktop front-end has no entry. It is a binary, and Article XI.3 keeps binaries out of the tree,
so it is shown as a screenshot instead.

## Status

Ported from a working prototype. See `PROVENANCE.md` for what is verified and what is assumed, and
its section Open questions for what is still open. Both front-ends are here and build: the browser
page through `web`, and the desktop application through `desktop`.

Every law is under test through testament, on the pinned commit, in three configurations.

The page has been built and looked at, and its type surface is checked. A Playwright harness drives
its checks over held keys, the wheel, mouse pan and touch. See Driven checks in `PROVENANCE.md`.

The desktop application has been built, and one frame of it looked at. Its own scripted runs are
driven headless under Xvfb, and all pass. One of them is driven with no font face installed at all,
and one with the scene filled to capacity. SDL3 arrives as a source build rather than a package, and
`drive` fetches and builds it rather than skips the runs that need it.

Unreviewed by a human. Nothing here has been read line by line. One person has run the window on
Windows 11 with a real graphics card, and the page on one phone.

[replications]: https://gitlab.com/mraxilus/replications
