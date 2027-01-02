# dance_ontology

An executable ontology of the frames that a couple can hold in partner dance, and the moves
between them. It is written for salsa, but nothing in it is specific to salsa. It is two
humanoid bodies, four hands, and the geometry of two dancers face to face.

The model has one state and one relation. A **frame** is what each hand of the lead holds,
and how the arms lie where they overlap. A **move** exists between two frames exactly when
they differ in one connection. Everything else is derived from those two things: the names,
the transitions, the audit of the source workbook, the drawings and the Explorer.

```
                   Right to left               Right-to-right over Left-to-left
                          ^                              ^
                        pass                            cut
                          │                              │
free ── collect ──> Left to left ── collect ──> Left-to-left over Right-to-right
```

The drawings stack this as a Hasse diagram. `free` is at the foot, and both hands held at the
head, so a collect climbs and a drop falls. `free` is the frame with nothing held, four free hands,
which is where the name comes from.

It is deliberately **not** called `open`. Dancers use "open position" for the hand-to-hand
frame, which this ontology calls `Left-to-right and Right-to-left`. To name the empty frame
`open` would put the two of them under one word. Nothing else here is named for what a dance
calls it, and a frame is named for the hands it holds.

Hands only. A hand that rests on the body of a partner is real, and deliberately absent. It
adds no frame, it takes a turn away, and it is where a wound arm lands. So it belongs with
rotation rather than here.

Beside the ontology stands a body simulator (`simulation/`). It is two bodies of the measurements of
the average adult, with jointed arms, and it shares no code with the ontology on purpose. The
notation is a shorthand for two people with arms of a length, and a shorthand cannot check
itself. So the simulation is the thing that the notation is a shorthand *for*. It is kept apart in
code, so that what it says is evidence rather than an echo.

It is not kept apart in concepts. It reuses the agreed words of this project wherever one
fits, and coins its own only where none does. To share a word costs the witness nothing,
where to share an assumption would cost it everything. The simulation is a witness, and never an
authority. Where its answers meet the words of the ontology (`simulation/verdicts.md`), the
translation is printed in one table, and nothing is tuned to make them agree.

## Authority replicated

- The workbook of the Architect, `ontology.partnerwork`, as given on 2026-12-26. It is held as data
  in `src/dance_ontology/workbook.nim` and in `workbook-states.json` beside it.
  `tests/suites/test_workbook.nim` audits it against the derived model and against its own notes.
- The 41 rules that the Architect gave the drawing, in the words of the project, in
  `design/README.md`. `design/checks.nim` holds the Reference to them.
- For the body simulation, the ANSUR II medians with the AAOS and NASA-STD-3000 joint ranges. Every
  one is in `simulation/rig.nim` with its derivation. `tests/test_rigid.nim`, `tests/test_read.nim`
  and `tests/suites/test_limb.nim` hold the simulation to the values there, and no test cites a
  line of a standard.

## Build and test

```sh
nim r koch check                                   # root: every check a pull request runs
nim r koch test contributor/sincopa/dance_ontology  # this project alone, every suite of it
nim r koch drive contributor/sincopa/dance_ontology # drive, then font faces of every page proven
nim r tools/build.nim assets                       # font faces every page ships, into build/fonts
nim r tools/build.nim pages                        # every page and script, into build/
nim r tools/build.nim drive                        # every page read, for koch drive to prove
nim r tools/build.nim verdicts                     # rewrite simulation/verdicts.md
nim r tools/build.nim floors                       # how far a plan carries each rig sweep above
nim r tools/build.nim states                       # rewrite couple/states.md
nim r tools/build.nim rises                        # rewrite couple/rises.json and .md, 30 min
nim r tools/build.nim passages                     # rewrite couple/passages.json, 9 min
nim r tools/build.nim boards                       # program of the band, as a sketch for Arduino
nim r tools/build.nim programs                     # that program for the cable, and for the app
nim r tools/build.nim kotlin                       # compile the Kotlin of the app
nim r tools/build.nim app                          # the whole app of a phone, signed
nim r tools/build.nim shot                         # screenshot helper, for node and Playwright
nim r tools/rooms.nim <file.bands> <file.session>  # path of the phone out of its recording
```

The first three run from the repository root, and the rest from this directory. This needs
git, and the compiler that this project pins in `dance_ontology.nimble`. The Explorer imports the
profiler `contributor/common/tallier`. Koch restores it, and `nim r koch fetch-deps
contributor/sincopa/dance_ontology` does so alone, from the root. `drive` also needs node, with the
tools of `package-lock.json` installed by `npm ci`.

The sketch of `boards` opens in the Arduino IDE, which needs the board package "Arduino Mbed OS Nano
Boards" and two libraries, `ArduinoBLE` and `Arduino_BMI270_BMM150`. A second sketch is for the
Seeed XIAO nRF52840 Sense Plus. It needs the package "Seeed nRF52 mbed-enabled Boards" and
`ArduinoBLE`. `pages` also writes `build/recorder/recorder.html`, which records the bands. Open that
file in Chrome or Edge, on a computer with Bluetooth.

`programs` makes two files in `build/boards/`, with the command line tool of Arduino in the folder
that `DANCE_ARDUINO` names. The cable loads `band_cable.bin` once. The app carries `band.bin`, and
gives it to each band over Bluetooth later. A sketch that the IDE loads runs too, but takes no
program over Bluetooth.

`app` makes `build/android/dance_recorder.apk`, which records the bands, the music and a film of a
whole night. `kotlin` and `drive` need Java 17 or later, and they fetch 155 MB once. `app` needs
clang, the linker `lld` and `zip`. It takes four things from the folder that `DANCE_ANDROID` names,
as `tools/android.nim` lists them. The key that signs the app is one of them, and it never comes
into the repository.

`tools/rooms.nim` reads the films with `ffmpeg`. The films have to stand beside the recording, as
the app left them. It ends with 1 where the path fails a measure, and leaves the path out of the
session. Move the phone for some two seconds as each film begins, and lay it down only then. Else
nothing tells how large the room is.

Hand-written pages are committed files. The shell of the Explorer lives under `pages/`.
`tools/build.nim pages` copies the shell under `build/`, beside the script compiled for it, and
writes the pages of `design/` there too. What a build emits is never committed, because its lines
run far past any width a file may have. To publish a page is to republish its built file to the
URL it already has, listed below.

## Published pages

The project stands behind each page that it publishes. The title of each one is its whole path, and
its heading is short. A page to read shows the same path as links above that heading. The Explorer
and the Simulation show no such links, since a person uses them as programs.

`tools/title.nim` gives the title to both and to the Reference, and the links to the Reference
alone. The home page gets them from koch, and the page of turns from the probe that builds it. The
pictures of the cards stand in `pages/pictures/`.

The home page links each other page. At the repository root,
`nim r koch build-home contributor/sincopa/dance_ontology` builds it from this table (`GUIDE.md`,
How to build home pages).

| Page | State | What it shows |
| --- | --- | --- |
| [Dance Ontology][home] ![][home.svg] | home | how a couple can hold hands, and what bodies allow |
| [Explorer][explorer] ![][explorer.svg] | tool | every move from any hold, played by two figures |
| [Reference][reference] ![][reference.svg] | reference | each drawing, beside the rule it keeps |
| [Simulation][simulation] ![][simulation.svg] | tool | how far a hold turns before arms stop it |
| [Turns][turns] ![][turns.svg] | report | each turn or lift that joins two states |

Each page but the last is built under `build/`, as `home.html`, `app/artifact.html`,
`design/reference.html` and `design/rig.html`, in the order of the table. A probe outside the tree
builds the last one.

A page made from film stands in no file here, and neither does its title or its link.

[home]: https://claude.ai/artifact/6QLu6tK2HhRhLqBkz3s8hm
[home.svg]: pages/pictures/home.svg
[explorer]: https://claude.ai/artifact/3skKNwADdEG256v9ucpnvt
[explorer.svg]: pages/pictures/explorer.svg
[reference]: https://claude.ai/artifact/8dpKVyaBu9qJnXg3hsUyRe
[reference.svg]: pages/pictures/reference.svg
[simulation]: https://claude.ai/artifact/MARvX6rpxW4NQvvvi2xHJa
[simulation.svg]: pages/pictures/simulation.svg
[turns]: https://claude.ai/artifact/PuXLkS2YRyCDwiLWXwf4Ra
[turns.svg]: pages/pictures/turns.svg
[shot]: shot.png

An old link can refuse a publish until the whole of its live page is read back, and a page then
takes a new link. The change that publishes a page to a new link puts that link in this list.

A page taken out of use is not listed here, and its published copy can be deleted.
The repository does not rely on a published copy as its record. What a retired page claimed
is in the log, and in `PROVENANCE.md` where it still bears on the design.

## Layout

```
src/dance_ontology.nim             umbrella: bootstrap order, re-exports
src/dance_ontology/frame.nim       frames, their laws, their names, reflection
src/dance_ontology/transition.nim  collect and drop, the two compound moves, the transitions
src/dance_ontology/diagram.nim     one drawing of a frame, for everything that shows one
src/dance_ontology/map.nim         the whole graph as one picture: frames and moves
src/dance_ontology/spokes.nim      the frame held and every way out of it, and no more
src/dance_ontology/motion.nim      when a drawing moves: the phases and their times
src/dance_ontology/workbook.nim    the workbook as data, and the audit against it
src/dance_ontology/rotation.nim    the unfinished rotation axis: twist, body, wraps
src/dance_ontology/axle.nim        the rotation axis drawn as an axle of frame states
src/dance_ontology/draw/           the shared drawing chain: geometry, style, pose,
                                   body, figure, route, scene, and its own terms
app/app.nim                        the script of the Explorer
app/costs.nim, app/words.nim       what each act on the Explorer costs, and the words that say it
design/                            the design workbench: rules first, pages after
simulation/                               the body simulation, standalone on purpose
couple/                            the couple as points: stands, turns and dances them, and
                                   proves that nothing meets, and shows where each joint could
                                   go, and takes it there by hand; states.md says what it finds
                                   of each state that they can hold
capture/                           each source of a dance as a stream or as spans, live or recorded,
                                   the clock of each device set against the clock of the session,
                                   the file that keeps a session, piece after piece,
                                   what a camera and a motion sensor must read off a pose,
                                   how a sensor stands in the room, which way a phone looked at
                                   each picture of its film, where it was in the room all
                                   through a recording, where a body lies on its sights,
                                   the one pose that all sources together say,
                                   which hands stay joined, the packets that a band sends,
                                   and the recording that keeps all that came, just as it came
boards/                            the program of the band that a dancer wears on a limb
recorder/                          the page that records up to four bands, opened from disk
phone/                             the app that records a whole night on a phone of Android: its
                                   core, its page, and in android/ the classes that Android calls
tools/audit.nim                    the same audit, printed
pages/                             hand-written pages this project stands behind:
                                   the shell of the Explorer
tools/pages.nim, tools/bundle.nim  copy the shell in; fold a page into one file
tools/android.nim                  make the app out of its parts, or compile its Kotlin alone
tools/build.nim                    this project's verbs: pages, assets, types, kotlin, app, drive,
                                   snapshots, confirmed, watched, modelled, rig, record,
                                   verdicts, answers, floors, states, rises, passages,
                                   engine, shot, system, clean
tools/drive/                       harness `drive` renders every page with, in TypeScript;
                                   holds the costs and the focus of the Explorer to real input
tools/states.nim                   writes couple/states.md
tools/rises.nim                    writes couple/rises.json and couple/rises.md
tools/passages.nim                 writes couple/passages.json
tools/rooms.nim                    finds where the phone was, and judges its own answer
tests/                             the laws of the couple as points (test_couple), of the repair of
                                   a dance (test_repair), of the map of its states (test_states), of
                                   its changes of height (test_rises), of the passages between them
                                   (test_passages), of its fields (test_field) and of its pulls by
                                   hand (test_pull);
                                   the simulation's (test_rigid, test_read), the engine's
                                   (test_engine) and the planner's (test_plan); test_said and
                                   test_browser, in JavaScript; the path of a phone's
                                   (test_rooms, test_lies, test_films); test_refused, which asks the
                                   couple as points for what the rulings refuse; test_suites,
                                   which runs every other suite as one binary from suites/:
                                   the laws over every pair of frames, the tape's (test_limb)
                                   and the workbench's gates (test_marks);
                                   probes, which do once what somebody waits for, to be counted
build/                             every page and script; ignored by git
```

## The Explorer

`build/app/index.html` shows three things, and so does `artifact.html`, which is the same
page as one self-contained file. It shows the frame you are in, and every frame one move away
with the phrase that leads it. It also shows every frame that is *not*, with the way
there spelled out a move at a time. Only what is offered can be clicked, so a move that the
ontology does not derive cannot be danced.

There are three views. **Atlas** is every frame there is, drawn, named and counted. **Dance**
walks the state machine from `free`. **Matrix** is every move there is at once. The page is
usable from the keyboard, and a live region says what was danced, for a reader who cannot see
the drawing. A part at the foot, shut at first, shows what each act on the page costs.

What the model has to say about the spreadsheet is not in the Explorer. It is a finding about a
document, and `tools/audit.nim` prints it.

The rotation half (`rotation.nim`, `axle.nim`, `tests/suites/test_rotation.nim`) is on the bench,
and not in the Explorer. Many frame states share one picture, and `PROVENANCE.md` counts both.
Level, contact and twist beyond its parity have no marks yet, but for one frame.
`Left-to-right and Right-to-left` draws half a turn of twist one way apart from half a turn the
other way. The workbench in `design/` is where those marks get worked out. The Reference lays out
each frame state for the Architect to rule on, and the views wait until the marks are decided.

## What it says

Eight frames exist, and twenty moves join them, each one adding or removing one connection.
Two named compound moves, `place` and `cut`, are pairs of those moves that a lead thinks of as
one. They are the two that the vocabulary marks with an asterisk.

The workbook names seven holds, and its sixteen filled cells hold between them. All sixteen name
the same move that the model derives independently. They are every move that exists between those
seven holds: nothing missing, and nothing spare. One hold is two frames here, since the model tells
which arm lies over the other. A note of the workbook leans to one, and its rotations list two.

The workbook also lists 263 distinct states, each named by its arms, as `L-Lock-Low–to–l`.
`tools/audit.nim` prints where its rows and its own notes differ. A hand that rests on a body still
needs a vocabulary for places on the body.

Rotation is not modelled beyond what the hand-to-hand model forces.

## Status

Every law is under test through testament, on the compiler that this project pins. Those are
the frame and transition laws over every pair of frames, the workbook audit cell by cell, and
the drawings against the model. They are also the gates of the workbench on the Reference, and
the laws of the simulation. Each law of the simulation holds over its own corpus of sweeps and
stills.

Unreviewed by a human. The design decisions, what was rejected and what each one costs are in
`PROVENANCE.md`. The language of the project is in `GLOSSARY.md`.
