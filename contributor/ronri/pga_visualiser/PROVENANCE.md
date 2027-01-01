# Provenance

_Who made this, from what, and how far it has been checked._

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude Opus 5 and Claude Sonnet 5 |
| Date    | 2026-09-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | f739a32b545dfbee |
| Pruned  | ea2bb06f8e03686c4ab9c08a93d938ac0a66ade1 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

An interactive visualiser of rigid geometric algebra objects, built as a testbed for the `pga`
library. It holds geometry and a scene model shared by two front-ends, and the encoders that a
scripted storyboard writes its frames through.

This file records the **current** design by subsystem: what was chosen, what was rejected, and what
the choice costs. A rejected alternative appears only where it is still a live trap. A figure stays
beside the constant it justified, because the comments in the source carry no figures (Article
VII.5). The `Pruned` row names the last commit that carried the pruned text.

**What is here.** The render-path-independent core sits under `src/pga_visualiser`. The browser
front-end sits under `src/browser`, its page under `pages/`, and its harness under `tools/drive/`.
The desktop front-end sits under `src/desktop`, with the PNG and GIF encoders and the arena they
write through. The suite runs in the configurations that Testing lists.

**The two front-ends are one to one.** The same input does the same thing on the page and on the
desktop. A value that decides what an input does lives once, in the core, and both front-ends read
it. Where each front-end must hold a handler of its own, each handler names the other, so a change
to one reaches both (Article II.9). That is intended, and not yet held for every input: Known
limitations names each gap.

**How claims are marked.** Each subsystem closes with a *Checked* block. *Verified* names the run
that established the claim. *Assumed* means that the claim rests on reasoning alone. A figure with
no *Verified* line beside it is unmeasured, and reads only as an estimate.

These tools of the prototype are not in this repository: `check_palette`, `check_atlas`,
`check_ramp`, `check_prose`, `check_columns`, `verify.sh` and `verify_touch_pan.js`. A claim one
held says so. A command dated before 2026-11-26 ran the binary of the prototype,
`binaries/rga_visualiser`, and names it by its current name.

**Verification practice.** Every change is rebuilt, and `koch test` runs the suite again. Both
front-ends are driven by `tools/build.nim drive`. **No human has driven either front-end, clicked a
button, or seen this on real GPU hardware.** Every figure here was software-rendered.

## Vocabulary

**The terms are the Architect's, in `GLOSSARY.md`, and the code says them.** Each glossary term
names one sense of an older word, and the other senses keep that word. An explicit list spares them,
rather than a rule.

`handle` names the address of an object, and `slot` names a place in a pool or a timing ring. A
palette index names a position in the palette, and an `Ink` names the entry there. `face` alone
names a face of a mesh and the verb, and a font face is always named in full. `pivot` names the
orbit centre, and `budget` names real allowances of time, pixels and segments. `target` still names
the object a press points at, the DOM event target, a render target and a plain goal. The frame-rate
lines are reference lines, because nothing is held to them.

**Three names could not be taken, and each says why in place.** `object` is reserved in Nim, so the
code-position `item` took a role instead. It is `one` where an object is reached through the
accessor, and `saved` where a record is read out of a file. `handle` collides with
`typedthreads.handle` of the standard library, which wins over an injected local inside a template,
so `picking` turns on `openSym`. `iterator items` keeps its name, the protocol of Nim itself.

**Two spec keys must never be renamed, and neither would fail loudly.** `targets: "js"` is a
testament key, and renamed, the browser suite runs on the wrong backend. `visualiser.objects_max` is
a compile-time define named in the `matrix` of the small suite. A compile against it checks that the
constant and the define still meet.

**Nim compares names without case after the first letter, and without underscores**, so a variable
`PREVIEW` shadows the type `Preview`. The variables are `PREVIEW_EDIT` and `PREVIEW_APPLY`.

**`horizon` stays the word of `pga`**, and has no entry here, because the vocabulary of the algebra
belongs to that library. An ideal object does not sit *at* the horizon. It lies *in* it, so the kind
words that a reader sees are `horizon point`, `horizon line` and `horizon plane`.

*Checked.* Verified after every rename: every suite is unchanged, case for case, so no behaviour
moved. `tsc` is clean after `bridge.d.ts` is derived again. `koch check-files` reports 0 findings,
and both front-ends are built and driven.

## Wording catalogue

**Every word that either front-end shows has one name in `wording.nim`, and neither writes a
literal.** Shown text written where it is drawn puts one sentence in two places, and two places
drift. A second language would also never reach it (Article XIII.1). The catalogue is a `Wording`
enum and a table indexed by it, so a renamed key fails to compile, rather than fails to match.

**The language is the second index of the table, and a closed enum too.** English stands alone
today. A row that lacks a language fails to compile, and a static check refuses an empty cell. A
sentence that holds a value is one routine, whose `case` over the language gives the whole sentence.
So each language orders its own pieces, and picks its own plural. The cost is one more argument at
each routine that gives words, down to `scene.kindText` and the search.

Each front-end names its language once, in `LANGUAGE_WINDOW` and `LANGUAGE_PAGE`. Both read
`LANGUAGE_DEFAULT`, because a reader has no choice among one. A second language brings four things
that are not built (Article XIII.1, XIII.7 and XIII.8):

- the control that picks it;
- the storage of that choice;
- the check that refuses a cell that two languages share;
- a writer of figures in its own marks, since `format.nim` writes a decimal point for every reader.

**The words of the algebra are rows as well.** The names of operations, kinds, inks, keys, buttons
and drag choices are `Term` keys. `scene` and `interaction` map each enum to its keys, and hold no
word. The notation stands outside the catalogue, because every language spells it alike. So do the
basis names, the names of the file formats, and the names of folders in the path above the name.
Each unit stands inside, in the routine that writes its figure.

**One act has one word, and one mark puts things away.** A row and the menu of picks both say
`delete`. The mark `✕` stands on each control that closes, clears or discards, and each says to the
ear which one it does. `test_wording` holds both.

**The page fills its markup at build time, and not at load.** Its labels live in markup, not
TypeScript, so a script sets none of them. A script that set them would blank the page until scripts
ran, and would need an id for each. A script sets each tooltip.

`tools/build.nim` rewrites `shell.html` on the way out for `@SCRIPT@` and `@EMBED:<font face>@`, and
`@WORD:<key>@` joins that pass. The real text reads at first paint, and with scripts refused. A
token that names a key the catalogue does not carry stops the build.

**The page names its language in `lang`, on the root and on each outermost element of its own.** The
Claude host writes the root element itself, so a script sets both (Article XIII.6). An element that
holds no shown word carries `translate="no"`. That is a name that a reader gave, a label over the
scene, and a module name in the diagnostics tree. The path above the name carries it too. The same
mark tells the guard to pass it.

**A guard reads the source of both front-ends for words that they write** (`tools/literals.nim`).
`checkWording` runs it in each build. A word is two letters in a row, so a sign, a figure and the
name of one key pass. Each kind of source has its own rule:

| Source | Refused |
|--------|---------|
| `shell.html` | A word in a text, in an attribute that a reader meets, or in `content` of CSS |
| Browser scripts | A literal word where a script hands text to the page, and any sentence |
| `panel`, `help`, `interaction`, `scene` | A literal word anywhere, but in an assertion or an id |
| `bridge`, `main` | A literal word at each call that hands text over, and any sentence |

The guard also refuses a catalogue row that no front-end names, so the catalogue cannot grow words
written for nobody. A sentence opens with a capital and ends with its mark. So it is found before it
reaches a call, but for one that is for a person who works on the code.

**A label that a script puts in a variable first passes the guard.** The drive of words sees it
where one of its states shows it. In `main`, nothing sees such a label. The other modules of the
window are swept whole.

**The drive reads the page with words longer than the catalogue holds.** The `stretched` subcommand
writes that page to a file of its own. Each text on it is half as long again up to three times as
long, by the lengths of `GUIDE.md`, How to show words. It stands between `«` and `»`
(`tools/stretch.nim`).

`drive/words.ts` opens each menu, tab and section at four sizes: 1200×900, 660×600, 420×800 and
320×568. It fails in each of four cases:

- words leave their box or the window;
- a section heading runs under the chips;
- no press reaches a control;
- a word stands without its marks, so no row of the catalogue gave it.

Its reading first runs on a page that cuts words on purpose, and must refuse each one. A name that a
reader gave may end in an ellipsis, so it is not read. Two other controls that overlap pass where
both can still be pressed. **The window has no such drive.** Its label column is 96 px wide, which a
longer language can outgrow (Known limitations).

**A report for a person who works on the code stays in English, in the code** (Article XIII.2). The
log of a failed save is one, in small print under the sentence that says what to do. It carries
`lang="en"`. An error that a script did not expect goes to the console, and the reader meets a
sentence of the catalogue.

**The build script reads the catalogue as text, and imports none of it** (`tools/catalogue.nim`).
The type check runs `tools/build.nim` on koch's compiler, never on the pin of this project, so the
build script compiles no project code (#385). The read takes the whole enum, past its blank lines,
and each cell of one language with its literals joined by `&`. A suite test on the pin holds the
read to the compiled enum and table, so a moved key fails there. Rejected: an import of the
catalogue, which compiled `wording.nim` and `format.nim` on koch's compiler.

**One key for each control, and not one key for each word.** `NameRowHide` and `NamePickHide` both
read `hide`, and are two keys, because a translator may need them apart. So the law that no two keys
carry the same text holds over **prose** keys alone. Those are the tooltips and notes, where a
repeated sentence is a copy. Each word on a control is stripped, with no doubled space, no trailing
full stop, and at most `RUNES_LABEL_MOST` runes.

**Every control that both front-ends have is explained on both, from one key.** The page hangs the
`Tip` key of each control it has, set from scripts at load, because the markup carries no `title`.
The keys it does not hang belong to the window alone: its two file-path fields, its vsync switch,
its two arenas, and its scene block. The page row of that block reads a count over a capacity,
rather than the bytes that the sentence names. A control that the window explains and the page does
not is a gap to close, and not a design choice.

A control whose face is a mark, or a word shorter than what it does, has a `Say` key. That is the
name that a screen reader says. A control whose word says enough has none. Each button of a row
names its object too, by `actSaid`, since the ear meets the button apart from its row. A basis
element is `e 4 1` to the ear, by `basisSaid`, and an operation is its name.

**The application names itself once.** `NameTitle` reads `PGA Visualiser`, and both front-ends take
it. The caption of the window is `captionWindow`, which reads the catalogue. A law requires that
name to be title case, and every other label to stay a word.

**Help rows and outcome sentences are the catalogue's too.** A help cell is a `Help` key, the title
of a tab is a `NameTab` key, and its line is a `NoteTab` key. `help.nim` holds which cell sits in
which row, and nothing that a reader sees. A cell is read across its row. So it carries its own law:
no capital opens it, no full stop closes it, and no two say one thing.

A row that names a button or a key composes it through the funcs of the catalogue (`withButton`,
`namesJoined`, `sectionNamed`, `wheelWordsTaught`). That glue is the catalogue's as much as the
words are. The menu tab names each button by the key of the button, so a renamed button is renamed
in its row. Outcome sentences are composed here as well, `derivedMessage` among them, and
`message.nim` keeps how long an outcome stands.

*Checked.* Verified by build and by driven check. `nim r tools/build.nim declare` reports how many
wording keys it reads. A `@WORD:` token that names an absent key fails the build, and names its
line.

Verified by `suites.nim`: the read of the catalogue as text names every key in order. It reads the
words of every row as the compiled catalogue holds them. The guard refuses each kind of source that
writes a word, in fixtures of its own, and passes each file of both front-ends. Each message that
counts reads right at zero, one and two. Each operation, button, key and drag choice is named by its
own row. On koch's compiler, `nim check` of the build script reaches no module under `src/`.

Verified by driven check: the language on the root and on each outermost element, no box that cuts,
and no word of no catalogue. Each failed before the fix that answers it. **Unverified**: how a true
second language reads, and how a screen reader pronounces these words. What the browser tells it is
compared with the window (Words said aloud).

## Two front-ends, one product

**The page and the window show the same things and do the same things** (repository issue 1760). The
Architect set this rule on 2026-12-25. Three checks hold it, because a gap between the two is easy
to miss: whoever works on one front-end does not see the other. Two stand here, and the third
compares what both draw (Scripts that both front-ends walk).

**A difference is repaired where it is significant, or where a person could point at it.** The
Architect set this limit on 2027-01-01. A difference of a pixel or two that nobody would name stays,
and nobody looks for more of them. Such a search costs days, and gives a reader nothing. So a thing
that one side lacks, or that acts otherwise, is repaired. So is one that reads as blurred, cut,
misplaced or of another colour.

A person decides what can be named, and no check does. The comparison of pictures tells smaller
things too, since its limits stand just over what both sides reach. A finding there says where to
look, and not that a repair is due. Where the difference stays, the state takes a wider limit there,
with its reason.

**A check reads which front-end shows each word** (`tools/front_ends.nim`). `checkWording` runs it
in each build. It reads each key of `wording.nim`, and each routine there that gives text back or
writes it in place. A name that the core renders reaches both front-ends.

A name that one front-end alone holds fails the build, unless `ALONE` lists it with a reason. A
listed name that both hold, or neither, fails too. So the list cannot outlive its reasons.

Each reason of `ALONE` holds because one side has nothing to show, or shows it another way:

- a browser has work, memory and files of its own;
- the window has a frame loop, arenas and file paths of its own, and counts its copies;
- the window writes its figures in place, by routines of its own, where the page takes text.

**An act takes effect alike on both, and a driven run on each side holds that.** No word shows what
a button does, so the check above passes a button that does another thing. These acts have a run on
both sides:

| Act | The page | The window |
|-----|----------|------------|
| Hide or delete two picked objects, then undo | `driveBulkUndo` | `--drive-bulk` |
| Type a value past its bounds | `driveFieldsHeld` | `--drive-fields` |
| Hover while the camera moves | `driveHoverWhileMoving` | `--drive-hover` |
| Move the pointer onto a control over the view | `driveHoverLeaves` | `--drive-hover` |
| Turn the view once about the eye | `driveTurnScale` | `--drive-turn` |
| Load a scene over a pick, an edit and an undo | `driveHostSave` | `--drive-load` |
| Undo the first edit after a load | `driveHostSave` | None: the timeline starts after the load |
| Refuse a file whose last object is foreign | `driveHostSave` | The suite: `loadScene` stages it |
| Load a demo over an open edit | `driveDemoAfresh` | None: it calls the routine of the load |
| Edit from the menu, with the row out of sight | `driveEditFromMenu` | `--drive-reveal` |
| Add with the diagnostics open above the list | `driveAddUnderDiagnostics` | `--drive-reveal` |
| Escape, one press at a time | `driveEscape` | `--drive-escape` |
| Escape in a field | `driveEscapeField` | None: Dear ImGui answers it |
| Pick by a name, and drop that pick | `driveNamePicks` | `--drive-picks` |
| Hide or delete from the list, under the menu of picks | `driveMenuStands` | `--drive-picks` |
| Hide a pick | `drivePickHidden` | None: `drawSelectionOutline` skips it |
| Press a control beside the picks | `drivePicksKept` | None: only the view reads such a press |
| Open `apply` on picks | `drivePreviewFollows` | `--drive-picks` |
| Empty the scene | `driveSceneEmpty` | None: one branch of `layoutApply` |
| Open a row of stages that holds others | `driveTree` | `--drive-diagnostics` |
| Read a stage that did not run | `driveRings` | `--drive-diagnostics` |
| Shut the panel over open diagnostics | `driveReopened` | `--drive-diagnostics` |
| Edit, undo, save, load and open the list, each timed | `driveActs` | `--drive-acts` |
| Switch the scale of the curve | `driveScaleSwitch` | `--drive-diagnostics` |
| Hold, tap and lift a finger on the view | `driveTouchSelect` | `--drive-touch` |
| Build by a finger | `driveTouchConstruct` | `--drive-touch` |
| Pause a finger, to open the wheel | `drivePausedDrag` | `--drive-touch` |
| Turn by one finger, and pinch by two | `driveFingerTurntable`, `drivePinch` | `--drive-touch` |
| Tap by a finger while the mouse drags | `driveFingerBesideMouse` | `--drive-touch` |
| Press the path above the name | `drivePathFollowed` | `--drive-touch`, up to the request |
| Scroll a panel by the wheel or by an arrow | None: the browser glides | `--drive-glide` |

**A file is read whole before the scene changes.** So a refused file leaves the scene, the picks,
the open edit and the timeline, even where its last object alone is foreign. The window stages the
load in a scene of its own (`loadScene`). The page asks the core about each object as it parses
(`nimSceneTakes`). Both then start the timeline and the cycle of colours at the loaded scene. Undo
under the first edit goes back to that scene.

**A press on the view alone lets go of a pick.** The rest of the page and of the window is controls.
So a press on the help, the menu or a message keeps the picks.

**An act that picks nothing leaves the menu of the picks as it was**, up or down, and where it
stands. That holds for a `hide` or a `delete` in the list. The menu then says what its own `hide`
would do now. It goes with the last pick, and with a build, and its picker goes with an operand.

A pick that is hidden stays a pick, and wears no outline, comet or name, because nothing stands
there. A picked object wears no second outline for the hover, which would only brighten the first.

**One control alone previews what it would build, and only while it is in view.** The order is the
open edit, the picker of the menu, then the section `apply`. The page asks for the preview again
after each change of the picks and of the scene (`refreshPreview`), and the window in every frame.

**`apply` takes the picks while its section is in view.** Their count names the arity, and their
order names the operands. A change of arity turns the list to what was last applied at that arity.
A pick made while the section is shut waits for it.

**A typed value past its bounds lands on the nearest one that holds.** One rule of the core does so
for each field: `fieldOfViewHeld`, `distanceHeld` and `radiusHeld`. A field left empty keeps its
value. Rejected: the default size for a refused one, which gives a size that nobody typed.

**Escape in a field gives its value back and leaves the field**, and the next one sheds what stands
(Hold feedback, help and keys). Dear ImGui does this for the window, and `leaveField` for the page.
The search is the one exception, and clears.

**A scene that holds nothing shows a note in `apply`, and no search over its list**, since each of
those controls names an object.

**A save into a full scene refuses in words.** Both say `Scene is full.`, and the composed object
stays open. `add` itself is grey on both while the scene is full. The scene can still fill while an
object is composed, so the save asks again.

**The window brings a wanted row into view over four frames** (`FRAMES_REVEAL`). Dear ImGui lays out
no region that stands wholly outside its window. So the first frame opens the drawer at the list,
and the next one lays the row out and scrolls to it. The frames after it follow the height of the
row. Rejected: a flag that waits for the row, which held the drawer open for good where the list
stood under the open diagnostics.

**Both say how many vertices the GPU shades for a frame**, by `mesh.countCorners`. It counts the
corners of each record that a frame draws, in the scene and the scenery. Rejected: a sum written out
in one front-end. It left out each ring, and took a point for one corner, once other records came.

*Checked.* Verified by `suites.nim`, over fixtures: a name on one side, a name that opens a longer
one, a stale reason and a comment. Verified by a run over the tree on 2026-12-25, which named
`imageReadyMessage`, a name that the list had missed. The suite holds `countCorners` to the length
of each corner buffer. A driven check sums what the page asks the GPU to draw for one frame. The
panel gives the same sum, which is 616 vertices for the opening scene.

Each of eight faults put in on purpose fails `--drive-load` or `--drive-reveal`:

- a load that keeps the picks, and a refused load that drops them;
- a drawer that stays shut, a list that stays shut, and a row out of view;
- a list under open diagnostics that no frame scrolls to, and one that a single frame does;
- a full scene that takes one object more.

Verified by 28 more faults put in on purpose, 2026-12-25, one at a time. Each fails the check
of its act in the table: 19 of the page, and 9 of the window.

## One look of both front-ends

**The window draws each control itself, to the numbers of the page.** `look.nim` holds the text, the
paddings, the corners and the tones of each kind of control, and `controls.nim` draws from it. Dear
ImGui keeps the input, the focus, the lists and the text editing, and draws no widget of its own.
Rejected: its widgets in the colours of the page. Their shapes, paddings and centred labels stay.

**The style sheet is written by hand, and one comparison holds both equal.** Rejected: a style sheet
that takes its numbers from `look.nim`. The build script that builds the page compiles no code of
this project, and the places need a check in any case. Cost: a change of the look is written twice,
and the comparison names what the second place lacks.

**No letter of the page has coloured edges, as none of the window has.** Where a system asks for
them, a browser colours the edges of a letter over an opaque ground. So one page had both kinds, by
the ground of each part. Now each ground that letters stand on is 99.8% opaque, which moves a tone
by 3 of 255 at most. Cost: on a coarse screen, letters lose an edge that such a system would
sharpen.

Rejected: `will-change: transform` on each part, which moves its letters by a part of a pixel.
Rejected: `-webkit-font-smoothing`, which does nothing outside macOS.

The walk of the page asks for coloured edges on every machine (`FONTS_COLOURED`). A machine that
asks for plain ones hid this fault, and the runner showed it.

**A hidden object dims the head of its row on both**: its box, its name, its buttons, their ring and
the line under them (`dimBegin`). The form that opens under the head keeps its colours, since a
person types there. At 0.45, a label of it stood at a contrast of 1.6 to 1. The ground of a picked
row stays too, since it says something else. The states `tab-after-hide` and `hidden-edit` hold it.

**The window sets text as a browser does.** Dear ImGui leaves out the pairs of letters that a font
face draws closer. So `kerning.nim` reads them for printed ASCII, and the shim draws by them and
joins `fi`, `fl` and `ff`. It rounds the reach over and under the baseline as a browser does. Cost:
a letter past ASCII has no pair.

**The page asks for each letter as the font face gives it** (`text-rendering: geometricPrecision`),
and the window draws no other. Linux bends letters to the pixels of a coarse screen by default, and
rounds some widths.

**A baseline follows Chromium on Linux.** With that ask, it moves some baselines up by one pixel,
where the reach under the baseline rounds down (`look.ascent`). So the window does too. A cross
takes the baseline of its own font face, whose reach is larger (`look.ascentCross`).

The source of Chromium does so on Linux, ChromeOS and Android alone (`font_metrics.cc`, read on
2026-12-26). So the page on Windows or macOS keeps those baselines one pixel lower than the window.
No run here shows that.

**The window breaks and joins text as a browser does too.** A run of spaces counts as one, but in a
field. A line can end after a hyphen inside a word, and never after a minus. `guiBreaksAt` holds the
rule for each pair of printable letters around it, read off Chromium 161 on 2026-12-26.

**It draws each letter, box and line by the rules of the browser** (Ink of the window).

**Both draw their tooltips themselves**, at `pointTipBeside`, after `MILLISECONDS_TIP` of rest. The
page takes the `title` of an element, which a screen reader reads too, and puts it back after.
A press or a key takes the words away until the pointer has left their control. Rejected: the
tooltip of the browser, whose look the system decides.

Dear ImGui says that nothing is under the pointer while a button is held on a control, and after a
key moved its focus. The words would come back then, as if the pointer had left. So the window asks
past both (`HOVERED_ALWAYS`), and the states `tip-held` to `tip-field-escaped` hold each case.
Where one control lies over another one, as the cross over the search, the upper one alone decides.
The state `search-clear-held` holds that.

The page builds a row anew as its box is ticked. The browser then tells of the pointer as if it came
there just now, and the words came back. So the page goes on with the same control of the same row
(`tooltip.ts`). The state `tick-on-over` holds it.

**The window starts with its drawer shut, as the page does.** The drawer slides over the view on
both, and the chips stay over it. A session of the window asks the system for the path of a file
(`dialog.nim`), as the browser does for the page. A hidden run takes the default path.

**A list that stands open leaves its field ringed, on both**, and the tooltip of the field stays
away meanwhile. Dear ImGui stops the order of the sheets while a list is open. So the window asks
whether one was open as the frame began (`is_list_open`). Lists that fields open, below, gives the
rest.

These differences stay, because the system or the browser owns the thing:

- the dialog of a file;
- the edges of the letters in an open list, which the browser colours where the system asks for it.
  Its list can also reach past the browser onto the screen, and the window keeps its own inside;
- text of the page outside a field, which a reader can select;
- the controls of the browser, where Tab stops between the last control and the 3D view.

**A search brings the first row under its field, where the reader was scrolled past it.** The page
keeps the scroll while it writes its rows again, since a browser cuts the scroll of an empty list.

**`undo` and `redo` land before the next frame lays out its sections**, from a key and from a button
alike. A step taken by the button itself left the camera the preview of the scene before it. The
view that the step restored then slid away.

*Checked.* The scripts of the next section hold both looks together.


## Marked text outside fields

**The mouse marks any text of the help and of the drawer, and `ctrl+c` copies it, on both
front-ends.** `marking.nim` holds the rule: which line the pointer means, how far a mark grows, and
what a copy holds. Each front-end measures its own lines and letters. The page shows marks by the
selection of the browser. The window draws a wash of the accent behind the letters (`texts.nim`).

**A pointer beside the text takes the line nearest in height, and then the nearest to its side.** So
a drag to the right of a value marks up to its end. Rejected: the rule of the browser alone. Over a
heading or beside the panel it jumps to the first text of the page, and marks all above. Cost: the
page starts and stretches each mark itself.

**The words of controls are no text to mark**, so a copy holds names, values and notes alone. The
name of an object is both: a click on it picks the object, and a drag over it marks. A second press
marks the word, a third one the text, and a press with shift moves the later end.

**Two presses are a pair within half a second and 2 pixels each way**, as Chromium has it on Linux
and on Windows. The same holds in the fields of the window. Dear ImGui takes 0.3 s and a circle of 6
pixels unless it is told. Cost: the window leaves the time that a person set in Windows unread.
Chromium does so too (`IsRepeatedClickEvent` in `ui/events/event.cc`, read on 2027-01-01).

**A place between two letters is named by its part, its object and a count of texts.** So marks
follow the rows of the list as it changes, and go with the object that leaves it. They stay while
their section is shut. An open row of the diagnostics counts the texts under it anew, and a tab of
the help brings other texts. So marks that end there go. Marks of everything end in no part, so they
stay and take the new texts too.

**A row that heads the list has a name of its own** (`marking.Head`). Such a row is the new object,
the note of an empty scene, or the note of a search that found nothing. Marks in it go once it goes.
One name for all three would leave them in the object that comes to stand there.

**A text that changes under its marks keeps them at the same count of letters.** An end past its new
length goes to its end, and one inside a letter goes back to the first byte of that letter.

**A copy holds the rows that stand out of view too.** Both lists write the rows near the view alone,
so each side reads the others off the scene. A tab parts two texts of one line, and a new line all
others. So the name and the figure of a reading land in two cells of a sheet. An action of the help
and what it does land so too.

A row that is open for edit gives the words of its form only within one screen of the view. Past
that the page writes none of it, and the window lays it out all the same. So the window leaves those
words out there (`texts.enterRow`). A nameless object shows no name, so no side counts one. A
drawer that is shut gives no row at all, as the state `marks-drawer-shut` holds.

**A drag at the edge of a panel scrolls it.** It goes as far as the pointer is past a line 20 pixels
inside, and does so 60 times a second. Chromium 161 does it at each of its frames, read at 15 places
around both edges on 2027-01-01. Here time counts and not frames, so a screen of 160 Hz scrolls no
faster. The page takes the press from the browser for that, and gives the keyboard away as the press
would.

**`ctrl+a` outside a field marks all text of both panels**, that of a section which opens later
included. A field that takes the keyboard drops the marks. While text is marked, `ctrl` sinks the
view no more, because each copy would move it.

**The window keeps its lines only in frames that need them**: a button is down, a key asks, or a log
is kept. So a mark shows one frame after its press. Marks that stand cost one comparison for each
text. Without marks, each text costs one test, and the frame asks once for the row of each end. It
looks that row up in the list only where its object stands elsewhere than before.

These differences stay:

- a finger marks by a long press on the page, which is the browser's own, and nothing in the window;
- while a drag scrolls, both sides stand up to 11 pixels apart, since their frames fall at other
  times. Both reach the same end, and copy the same there;
- an end inside a text that changes counts bytes in the window, and units of UTF-16 on the page. So
  it can stand a letter or two apart where letters outside ASCII stand before it;
- the names in the 3D scene and the notice at the foot stay out of marks on both sides.

*Checked.* Verified on 2027-01-01 by the suite of `marking`, on both backends. Each of 38 faults put
into the module fails it. The 18 states of `SCRIPT_MARKS` hold marks, pictures and copies of both
front-ends against each other. Two of them drag through the whole list of 60 objects.

The 16 states of `SCRIPT_MARKS_KEPT` hold what becomes of marks. Texts under them change, go, come
back or stand far out of view there. Over the code before them, 9 of these states part, and a
deletion stops the window. `--drive-picks` holds the time of a pair, with two clicks 0.45 s apart.
Expected, and held by no check: the way of 2 pixels.


## Scripts that both front-ends walk

**Both front-ends walk the same scripts of states, and each frame that a script names is compared.**
`WALKS_ALIKE` of `tools/alike.nim` holds them. An act names the words that a person reads, and each
side finds them in its own log. So a script holds no place and no name of an element. The page walks
it through Playwright (`tools/drive/alike.ts`), and the window through `--drive-alike`. Both run on
a simulated clock, at 1440 by 900 pixels.

Six more scripts run beside the longest one. `SCRIPT_FIELDS` holds the fields of the drawer, the
travel by Tab, the view under a mouse and the words beside the pointer. `SCRIPT_TEXTS` holds what is
typed and marked in the fields of text (Text fields), and `SCRIPT_LISTS` the lists that fields open.
`SCRIPT_MARKS` holds the text that the mouse marks outside fields, and its copy.
`SCRIPT_MARKS_KEPT` holds what becomes of those marks, and `SCRIPT_HELD` a panel that keys scroll.
Cost: each opens a page and a window more.

**Neither side fills pixels in a frame that nobody reads.** A walk reads one frame of each state,
and passes some 20,000 others. Each of those does all of its work but the last step. The window has
OpenGL throw the shapes away (`RASTERIZER_DISCARD`), and the page leaves its draw calls out. A
switch of OpenGL on the page would leave the browser to put the whole page together in each frame.

The other scripted runs of the window draw so too. `capturePixels` refuses a frame that was not
drawn, so no check can read one by mistake.

Measured on 2027-01-01 on 4 cores and software GL, for one walk of 40 states, each side alone. The
figures of now hold two other changes of the same day too. Those are the frames of the browser
(Frames of a simulated page) and the optimised C++ of the window (Ink of the window):

| Side | Before | Now |
| --- | ---: | ---: |
| page | 100 s | 14 s |
| window | 44 s | 15 s |

**The browser keeps some times of its own by the real clock, which no script moves.** It starts a
drag of marked text 150 ms after the press and no sooner, and two taps within a moment count as a
pair. So what follows a press waits 160 ms of real time, and a tap waits 500 ms after the last one.
The window has no such clock: Dear ImGui runs by the clock of the program, which a script moves.

A drag of the view reads how far the mouse went, which SDL tells beside its place. So the scripted
mouse tells it too (`pushPointer`), and a script that leaves it out drags nothing in the window. The
script turns the view about a picked point, which has no comet.

**Both walks give each act as many frames of one clock.** So what ends by itself ends in the same
state on both. The window gives an act one frame more than its count, and a state one frame, so the
page does too (`pass` of `tools/drive/alike.ts`). Measured on 2027-01-01 over 50 states, 6 frames
apart: the notice is gone from state 41 on both. Where the page left those frames out, it still
stood there at state 50, and the state `row-back-under` failed for it.

A state that comes while a notice fades waits for its end on both sides. The walk of the page ends
each transition at once, so its notice would never show half gone.

Each side then writes three things for each state, and all are compared:

- **A log** of each text, box, ticked box, triangle and focus ring: place, size, font face, colour.
  It also names the shape of the pointer, and what takes the keys. `compareState` allows half a
  pixel, because each side tells where it laid a thing, before that goes to whole pixels.
- **What each control says**: role, name, value, states and description. The page asks the browser
  itself for them (`sayControls`), because the rules for a name are the browser's. The window says
  them where it lays a control out (`controls.say`). A control that says no name fails too, on
  either side (Words said aloud).
- **A picture**, which `tools/drive/pictures.ts` compares. It holds what no log names: corners,
  curves, marks, letters, the caret and the 3D scene. Two rules judge a still picture. A blot fails
  where 11 pixels of a square of 8 by 8 differ by more than 24 of 255. A run fails where 8 pixels in
  line differ by more than 20. The widest blot measured is 7 pixels, and
  the longest run is 4 but for one state below.

**Both walks draw the 3D scene on one driver.** SwiftShader, the driver of the browser, rounds each
corner of a triangle to 1/16 of a pixel. The driver of the machine does not, so the edges of one
scene part. On the driver of the machine, the scenes measured are equal within 2 of 255
(2026-12-25). So the walk of the page runs under a display too, and fails where it finds
SwiftShader.

The boxes and the letters of the page stay with the processor. A graphics card smooths a corner by
other rules, and page and page then part by up to 58 of 255. So the window follows one of the two.

**A frame of the page falls on the end of each paced act** (`alignFrame`). The page loads at another
moment between two of its frames on each run. So a ring that fills was up to 16 ms behind, by
another span each time, and one run in two failed.

**An act of `pace` pictures a slide under way.** The page pauses each transition at the time that
the window has reached. The browser moves a layer that it has drawn already, and that blurs its
letters. So a picture that the script marks `sliding` tells only what is missing or out of place.

**The driven browser draws the view as one tile** (`--default-tile-width`). By default it draws
tiles of 256 pixels, and cuts a long outline at the edge of each. Measured on 2026-12-26 on an
outline that crosses the view: its jumps stand at 1 + 254 k, up to 40 of 255 apart. With one tile,
the same places part by 8 at most. A browser that draws by the graphics card has other tiles, so a
reader can meet such a jump or none.

The states `picked` and `picker` keep a wider limit for a run beside two corners of one outline. In
`picked` at scale 1 and in `picker` at 1.25 and 1.5, 8 pixels in line part there by up to 49. The
corners stand at one place of the layout in each scale, and 12 pixels round each take the limit. The
rest of the picture keeps the limit of every other state.

The browser seems to round each corner to a quarter of a pixel. That cause is inferred, and the
steps of a level outline speak for it (Walks that chance writes). Rejected: rounding each end to
1/256 pixel first, as Skia is recalled to do. That left those pixels, and moved others at 1.5.

How the browser draws those corners also depends on the strips that it drew anew before. A picture
of the overlay drawn whole again equals that of a walk, pixel for pixel (2027-01-01).

The figures of the diagnostics move, so those states are compared row by row, each row with the
triangle that folds it. Their pictures are compared only around the figures. The margin beside them
has to be clear on both, so a plot that runs past its edge fails. A line of `alone` in the script
names each row that one front-end alone has. `drive` runs the comparison once its pool is
done, and `nim r tools/build.nim alike` runs it by itself.

Nothing holds these, so a person has to look:

- the curve and the plot of the frames, inside their edges;
- a difference of fewer than 11 pixels in a square, or of 24 levels or less;
- a window of a size that the script leaves out.

**The act `size` walks other sizes too.** They run from 320 to 641 pixels wide, on both sides of
each width where the layout folds. Both keep the pointer at rest inside the window, since a browser
drops the hover of one outside.

**The script walks the opening scene, then the demo of 60 objects.** The demo has what the other
lacks. Some of its names are cut, and some hold two spaces. Its list is longer than the drawer, and
it has a plane on the horizon.

**The driven browser bends letters as hard as any Linux system does**
(`--font-render-hinting=full`). So the ask of the page for plain letters is what each picture holds.
Its bars that scroll stay in view, which Playwright hides by default.

*Checked.* Verified by a run of `alike` on 2026-12-27 over 115 states: no difference in the logs,
and each picture alike. That run was a page in the headless build of Chrome 161 against the window,
both under Xvfb on llvmpipe. **Unverified**: a real graphics card.

A blind test agrees with it. A script cut 24 pairs out of the pictures of 93 states, half at random
and half where they differ most. It hid which side was the window. A model looked at each pair, at
three times its size, and named the window in 7 of 24, where chance gives 12.

Seven faults put in the pictures on purpose, one at a time, each fail:

- a button one pixel off, a button with its border cut on one side, and a caret left out;
- letters of Dear ImGui, a triangle half a pixel off, a light edge on a tick box, and dimmer text.

Thirteen faults put in the window that day, one at a time, each fail under the wider limits that
stood before these:

- pairs of letters left out, one tone four levels off, and a row two pixels taller;
- a chip that Tab reaches last, and a name that stops Tab;
- two spaces kept in a name, and a part that scrolls cut one pixel early;
- a ring with square corners, no ground under selected text, and lines drawn ragged;
- the ends of a pill left flat, the bar of the help out of its margin, and a plot past its edge.

The whole subcommand, with the two other scales of the screen, takes two minutes on four cores
(2027-01-01).


## Pointer over a control

**The pointer meets a control where a browser lets it.** A browser asks whether the pixel under the
pointer touches the box, with its round corners. The rule was read in the source of Chromium 161
(`box_fragment_painter.cc`, `float_rounded_rect.cc`) on 2026-12-31. `isMet` of the shim holds it:

- a corner that the radius cuts off leaves the press to what stands under it, as the 3D view under
  the corner of a menu;
- a pixel that an edge cuts belongs to the box;
- the heading of a section takes its corners too. It is square on the page, and only the line that
  is drawn on it is round.

**A row that passes under a pinned heading, or under the pinned search, meets no pointer there.** On
the page, what lies on top takes it. Dear ImGui asks the box of each control alone, so it would give
the hand and the tooltip of a button that nobody sees. `gui.pinFoot` names the line that pinned
things end at, and `isMet` refuses each place above it.

A press on that ground is a press on the panel, so the page keys scroll it then. The states
`pinned-…` hold both.

Dear ImGui knows boxes with square corners alone. So the shim moves its pointer for each control
(`Met`), and opens a hole in a sheet whose corner is met (`holeCorners`).

**A tick box changes its colour under the pointer and while it is held.** The page leaves its boxes
to the browser, whose rule is in `native_theme_base.cc`. The edge goes from a grey of 118 to 79, and
to 141 while it is held. A ticked box goes up or down by 0.11 in lightness. A box that the keyboard
reaches keeps its colour, since no pointer is over it.

*Checked.* The states `corner-…`, `tip-edge` and `tick-…` of the script `lists` hold both rules. The
corners of ten controls agree in 120 places, tried once on 2026-12-31.


## Walks that chance writes

**A script that chance writes looks where nobody thought of a state** (`tools/wander.nim`). The
states of `tools/alike.nim` hold what somebody expected to part. `nim r tools/build.nim wander
<seed>` walks both front-ends through 30 states, a few acts apart. The acts are clicks, keys,
letters, turns of the wheel, moves and drags. One seed always gives one script, so a fault shows
again until it is repaired.

- **No check runs it.** A seed takes about one minute, and a green one says little about the next.
  So each fault that a seed finds becomes a state of `tools/alike.nim`, which the check does walk.
- **An act that finds nothing is no fault there.** The script does not know what stands on the
  screen, so both sides log what they missed, and the logs are compared.
- **A few acts are left out**, and the header of the module says why each one is.

*Checked.* On 2027-01-01, 16 seeds between 91 and 227 were walked over one build. The logs of all
480 states agree, marked text among them. Each fault that an earlier seed found was repaired first.

The pictures part in 28 of those states. One held a mark that began a pixel late, which the state
`marks-from-half` now holds. Each other one holds the outline of a picked plane where it lies nearly
level. There the tone of the page goes by steps of a quarter, and that of the window by a ramp. They
part by up to 52 of 255. The browser seems to look at four heights in each pixel, which is inferred.

Rejected: those steps in the window. A browser that draws by the graphics card follows other rules,
and the ramp is nearer to the true shape. The light that runs round an outline can also stand one
frame further in the window, and a picture gives it that room.


## Travel of the keyboard

**The script presses Tab through each part too, and holds each stop to its place.** Tab walks the 3D
view first, then the name of the application, the chips and the help. The top menu, the menu of the
picks and the drawer follow. `gui.Sheet` gives that order, which the document of the page has. A
name in the list is no stop, and nor is a grey button. A stop out of view comes to the middle of
what scrolls, as in a browser.

**Dear ImGui does not move the focus.** Its own navigation walks one window alone, and its arrows
jump between controls, which no browser does. So `gui_shim.cpp` keeps a list of the controls of each
frame, and `gui.tab` walks it. An arrow, a page key, Home or End scrolls the part that holds the
focus. On a shut list, those keys and the letters move its choice. Dear ImGui answers Space and
Enter on the control in focus, and each key while a reader types or a list stands open.

**A control that the pointer pressed leaves the keys to the 3D view, on both.** So a reader opens
the drawer by a click and flies on at once. Tab still sets out from that control. A browser leaves
the focus on a pressed button, so the page lets go of it (`keyboard.ts`). The page also hides each
shut part, so Tab passes it by. The ring shows for Tab alone, around the control or the whole view.

**The ring of a heading covers the edge of its pill**, where that of each other button stands 2
pixels clear of it. A heading reaches into the margin of the scroll bar, and a pinned one stands at
the top of what scrolls. There a browser cuts all that stands outside, so a ring clear of the pill
would lose three of its four sides. The state `heading-ringed-scrolled` holds it.

A control that is gone leaves the keys to the view too, as the button of a row that `Enter` deleted.
The button that a hand holds down keeps them until it lifts. Each state of each walk says what takes
the keys, so both sides are held to this.

**Tab goes on from the control that was pressed last, or from where it stood, on both.** Tab sets
out from the nearest control before it that still stands, and Shift+Tab from the nearest one after
it. The window keeps the controls of the last frame that held the focus (`placeLeft`). The page
keeps them as each press finds them (`resumeLeft`). A browser alone sets out from inside a pressed
button, so Shift+Tab lands on it again. It also sets out from the start of a row that the press
built anew, as `edit` does.

Five rules go with it:

- a press beside each control leaves the place of Tab where it was, on a control or on the view.
  A link is such a control;
- the right and the middle button take the keyboard from a control as the left one does, and press
  nothing. On Windows the page refuses the middle one;
- a button whose word turns, as `edit` to `save`, is one button (`LUT_ID_BY_WORDING`);
- the name of an object stands between its box and its buttons, though Tab does not stop there;
- a sheet that shuts gives the keyboard to nobody. Dear ImGui gives it to another window.

The states `tab-after-…`, `back-after-…` and `…-entered` hold them, and `travel-removed` and
`travel-back` hold a removed row. The three states `tab-after-beside…` hold a press beside the
controls, and `tab-round` the way past the last one. `tab-after-save-sought` holds a button that was
disabled as its neighbour was pressed, and takes the keyboard once it is not. `driveListTabbed` and
`--drive-list` hold a pressed row that scrolled out of view.

**The box of a row leaves each shortcut to the application**, since it takes no text. The state
`search-from-box` holds it.


## Number fields

**A number field works alike on both front-ends.** A drag along it moves the number, a click opens
it for typing, and the arrows step it to the next multiple of its step. `interaction` holds each
step and each rule below. `number.ts` gives the page what a browser lacks, and `guiFieldNumber`
gives the window all of it.

**Text that a person typed stays, while it still says the number that the owner holds.** So
`1234.56` reads so after Enter, and an arrow moves 1000 to 1000.1. Any other number reads in four
figures, so 1000.1 would read as 1000 and the arrow would stand still there. The text goes once its
field leaves the view.

`isStanding` takes the text for the number where the two part by one part in ten million at most.
The camera holds its field of view in single precision, and derives its distance again. The cost: a
number that changes by less keeps its old text.

**Each step of an arrow is a number that is done**, so the camera moves at once. `stepped` finds the
multiple by the text of the number, because no double holds a tenth. A number of 10¹⁵ steps or more
stays, since the fifteen figures of its text no longer tell two steps apart. A browser would go on
there, so the page takes the key away. The size takes no least value from `min`, from which a
browser counts its steps.

**The wheel steps a number too, over a field that has the keyboard.** Each event of the wheel is one
step, however far the wheel turned, and the panel stays where it is. Over any other field, the wheel
moves the panel. A browser does all this by itself. A real wheel on Linux showed it on 2026-12-31,
in Chrome for Testing 161.0.8219.4.

But the browser tells its page of the change only once the field is left, and the camera would wait
for that. So the page takes the step itself (`turnNumber`).

**A run of the wheel that began over the panel moves the panel alone**, though a field comes under
the pointer meanwhile. So nobody changes a number by scrolling past it. A run ends once the wheel
rests for half a second, the pointer moves 10 px, or another key is held. A browser holds the page
to that, and `glide.TurnRun` the window (`mouse_wheel_phase_handler.cc`, read on 2026-12-31).

The cost: a person who clicked a field and then scrolls over it changes its number. Rejected: a
field that leaves the wheel to the panel on both, which breaks what a browser does everywhere else.

**Text that says no number changes nothing**, as an empty field or `1e`. The field shows the number
that still stands, at Enter and once it is left. Rejected: zero for a coefficient left empty, which
loses the number of a person who only looked.

**A field takes only the letters that a number can go on with.** A browser does so by itself, and
`isLetterTaken` gives the window the rule of Chromium (`number_input_type.cc`, read on 2026-12-28).
The cost: letters that are pasted at once are each held to the text before them all. So `1.2.3` can
land whole in the window, where it says no number.

**A typed number is kept when another number field takes the keyboard.** The window lays out the
upper field first, and one buffer serves both. So `number_left` holds the number until its own field
is laid out again, which is one frame at most.

**A drag begins at the number that is shown, and gives the owner each number that it shows.** Back
where it began, the number has all of its figures again, and its field the text that it had. The
pointer keeps its shape over any control. The field that held the keyboard lets go of it at the
press.

**A field keeps its caret where Enter finds it.** Dear ImGui leaves a field on Enter, takes it up
again one frame later, and marks all of its text. The shim puts the caret back (`keepCaret`). Where
the owner made another number of the typed one, the caret goes to the end of its text.

*Checked.* Verified by the suite of `interaction`, over 10,800 numbers of up to 10¹⁴ steps and
over each letter. Each of twelve faults put in on purpose fails it. Verified by the walk of both
front-ends on 2026-12-31, in 27 states that hold each rule here, in their logs and their pictures.


## Glide of a panel

**The wheel and the keys glide a panel, alike on both front-ends.** A browser gives the page this by
itself, and Dear ImGui jumps. So the shim keeps the wheel from Dear ImGui (`keepTurn`), and
`glide.nim` says where the panel stands in each frame. It holds the law of Chromium
(`cc/animation/scroll_offset_animation_curve.cc`, read on 2026-12-28).

| What moves the panel | How far | How long |
|----------------------|---------|----------|
| One notch of the wheel | 120 px on Linux, and three lines or 100 px on Windows | 200 ms |
| Several notches at once | the sum of them | 200 ms up to 120 px, down to 100 ms from 480 px |
| An arrow | 40 px | 150 ms |
| A page key, Home or End | 0.875 of the panel, or up to its end | 150 ms |

These rules go with it:

- a turn before the end of the last one keeps the speed, and moves the place that the panel goes to;
- a part of a notch, as a touchpad sends it, moves the panel at once;
- on Windows a notch goes as far as the person told the system: 100/3 px for each line, or one page
  (`web_input_event_builders_win.cc`, read on 2026-12-31);
- parts that are each less than a pixel add up, since Dear ImGui scrolls by whole pixels alone. A
  finger that drags slowly needs the same;
- a finger, the bar and Tab put the panel where they want it, and end its glide;
- where rows above the view grow, the whole glide moves with them, but a goal at the top stays.

These differences stay:

- `controls.nim` holds one glide. So where a second panel sets out while the first one glides, the
  first one stands at its end at once. In a browser both glide;
- a key moves the panel from the frame after the one that hears it, 8 ms at 120 frames in a second;
- a browser glides the wheel and the keys apart, and the window adds both to one goal. A notch and
  an arrow within one glide end 154 px down there, and 160 px here. An arrow and then a notch end
  127 to 130 px down there. Measured on 2026-12-31 by a real wheel, in four runs of each;
- a notch or a key ends the drag of a finger, and its run after that, until the finger comes down
  anew. In a browser, a notch within that run did nothing (one run, on that day);
- SDL gives each part of a notch alike. So a mouse of finer steps moves the panel at once, where a
  browser on Windows glides (read in the same file).

*Checked.* Verified by the suite of `glide`, over four runs of a browser that a real wheel and real
keys drove on Linux. No frame of three of them stands over 0.6 px apart. None of the turn back
stands over 1.9 px apart, where the browser was up to a third of a frame late.

Verified by `--drive-glide`, which reads the panel in each frame after a notch, a part of one and an
arrow. It also scrolls a field under the pointer, and turns on. Diagnostics stays shut there. While
it stood open, 7 of 65 runs failed on a busy machine, and none of 36 did since (2026-12-31).

Verified by breaks on purpose on 2026-12-31: each of seven fails the suite or that run.

The comparison holds a panel at rest alone, since the scripted wheel of a browser jumps.


**Keys that neither a control nor the view takes scroll the part that was pressed last.** So a
person who clicks in the panel can go through it by `End`, `Page Up` and `Page Down`. A browser does
so for any page, and the window follows its rules (`partKeyed`). They were read in the source of
Chromium 161 (`scroll_manager.cc`, `mouse_event_manager.cc`):

- a pressed row that is gone leaves the press to its list, so the keys still scroll the panel;
- a pressed control that is hidden, as one in a section that was shut, leaves nothing to scroll.

The states `panel-ended`, `panel-paged` and `panel-paged-gone` hold it.

**The window never tells Dear ImGui of alt itself.** Dear ImGui looks for a bar of menus on that
key, and takes the keyboard from its control. This program has no such bar.


## Lists that fields open

**The window draws the list of a choice as Chromium 161 draws its own, and answers it alike.** The
page leaves that list to the browser, which draws it as a window of its own. So no walk could see
it. The window had a list of another look, which opened as the button lifted. The rules were read
in the source of Chromium, and tried in its full build under real keys and mouse, on 2026-12-31:

- the list opens as the button goes down, so one drag can open it and take an entry;
- one entry is lit. A key moves it, and the pointer lights the entry that it comes onto. Entries
  that scroll under a resting pointer light none;
- Enter, Tab and the lift of a button over an entry take what is lit;
- the field shows the entry that keys reached. Escape and a press beside the list keep that one;
- a press or a turn of the wheel beside the list shuts it, and does nothing else;
- `F4`, and alt with an arrow, open the list, and alt with an arrow shuts it;
- a letter goes to the next entry that begins with it, in a list that is open or shut;
- a list that the pointer opened lets go of the keyboard once another entry is taken.

`choosing.nim` holds the choice and the place of the list, without a window, and `gui_shim.cpp`
draws it. An entry is as high as its line, with 4 pixels over and under it, and 24 at least. Its
letters stand in whole pixels, since the browser hands their size on so: 12.5 becomes 13. The blue
of the lit entry is the same on each system (`kDefaultActiveSelectionBgColor`).

**The bar that scrolls a long list is the bar of the drawer.** The browser gives the style of
`select::-webkit-scrollbar` to its list, so the page asks for it there. Without it, the bar is white
and 15 pixels wide.

Rejected: a list that the page draws itself (`appearance: base-select`), which would share one look
with less to follow. Browsers other than Chromium lack it, and it answers other keys.

*Checked.* `test_choosing.nim` holds each rule of keys, pointer and place, and 20 faults put into
the module each fail it. The states of the script `lists` hold keys, letters and look against the
page.

The page cannot tell where an entry stands, or which one is lit. So the logs hold the words of each
entry and of the field by their rank (`compareListed`). The pictures hold the places, by the mean of
each small square and by long runs of pixels. A short word can pass there for another.

**Unverified by a run:** the pointer over the entries, on the page. No driver of the browser reaches
into its list. So it was tried once in the full browser, by the keys and mouse of a virtual screen
(`xdotool`), on 2026-12-31. Reopen this where a driver can.


## Hold of what a reader sees

**What a reader sees stays in its place while the rows above it change, on both front-ends.** A
row above the view can come, go or grow, by undo or as a form shuts. A browser then moves the scroll
by as much, and calls that scroll anchoring. Dear ImGui keeps the scroll alone, so its rows would
jump. `anchoring.nim` gives the window the rule of Chromium 161, whose source was read on 2026-12-31
(`scroll_anchor.cc`). Its header lists the parts of that rule.

- **The window compares blocks, and a browser each word.** A block is a section, its body, the list,
  a row, or one of the two parts of the open row. Nothing inside the least of them moves against
  the rest of it.
- **A block that shows whole is held, and one that the view cuts hands over to the first block in
  it that shows.** So a list that shows whole stays still while rows come and go in it. Rejected:
  a hold of rows alone, which moves that list by a row. The state `row-back-under` holds it.
- **A row that shows whole is held by its edge, and a cut one by what is inside it.** The two differ
  by one pixel, where the rule over a row comes or goes with the row above.
- **The place in the view is kept once, as the block is chosen.** The end of the list can keep a
  block off that place. It goes there as soon as the list is long enough again. Rejected: each frame
  against the one before, which then stays a pixel off. The state `row-redone` holds it.
- **A control of the panel that gains or loses the keyboard has the block chosen again**
  (`NotifyFocusedElementChanged` of `document.cc`). Each press on a control does so too, but a press
  on `undo` over the panel does not. The shim tells of it (`tellFocus`). Otherwise a section that is
  opened again brings back a scroll from before it was shut. The state `objects-reopened` holds it.
- **A list that ends sooner cuts the scroll, and a reader who leaves its end does not.** Both can
  come to one pixel above the last end. So the rule asks whether the end itself came nearer. Without
  that question, the first step of a glide reads as such a cut, and the panel is pushed back twice.
  The state `panel-end-left` holds it.
- **A row that shows something else is another block**, since the page builds it anew then. So the
  row that is saved never holds the list, and the next one does. One number says what a row shows
  (`stampShown`), and it costs 82 ns for each row near the view. That is the median of 31 batches of
  20,000 calls over the 5 objects of the start, in a release build on 2026-12-31.
- **What stands above the anchor follows one frame later.** The window lays its rows out from the
  top, and meets the anchor only then. Rejected: a second walk over the list in each frame, for one
  frame that nobody sees.

Safari has no scroll anchoring that this record knows of, so a page there can still jump.
**Unverified**: no run here drives Safari.

**The thumb of the scroll bar is no part of what scrolls.** It was, and it stands at the foot of the
view. So the window took the view itself for the end of its rows, and kept a scroll past the last
one. A form that shut left an empty list on the screen.

*Checked.* `test_anchoring.nim` holds the rule over 2,000 changes of a list. Each of 25 faults put
into the module on 2027-01-01 fails it. The states `form-shut`, `form-saved`, `row-undone`,
`row-redone` and `row-back-under` hold it against the page itself.


## Text fields

**A field of text answers each key and each press as Chromium does, on both front-ends.** The page
leaves its fields to the browser. Dear ImGui edits the text of the window, but it knows other words,
and its undo takes back one letter. So `gui_shim.cpp` keeps those keys from it (`keepStroke`), and
`typing.nim` answers them. Chromium 161 on Linux gave the rules, over each place of 122 texts and
over 52 runs of keys (run on 2026-12-28).

**One undo takes back one run of typing**, and marks again what the run replaced. Letters join the
run that stands open. So does a letter erased forward, and one erased backward only after another
one. Each word erased, each paste and each cut begins a step of its own. A caret that a person
places ends the run, and so does a field that loses the keyboard.

**One history serves all fields, as in a browser.** So `ctrl+z` in one field can go back to the
field before it, which takes the keyboard and its old text. The steps of a field are forgotten where
the program writes its text, as Escape does, and where the field is gone. Rejected: the undo of Dear
ImGui, which holds one field and no marks. Cost: 17 kB for 100 steps.

**A field in a section or a drawer that is shut counts as gone.** A browser keeps its steps, so the
page has the browser build the field anew (`forgetTyping`). The state `search-folded` holds it.

**A page can end a run of typing without a sign.** Chromium ends it once any node of the document is
added or dropped. The name in the row changes at each letter, so undo took back one letter there.
Now `rewriteText` changes the letters of the node that stands. The search writes its list anew at
each letter, so there each letter is a step, and the window ends the run too.

The layer of outlines was built anew in each frame, so a picked object ended the run too. Now
`stageElement` writes to the elements of the last frame. A pulse is one path, whatever its count of
runs.

**A field takes the pointer over all of its box**, the end where the cross of the search stands
included. The window ended the search 18 pixels sooner, so a press there reached nothing. The state
`search-end` holds it.

**A letter that a field of number refuses still erases what is marked**, as in Chromium. The window
kept the marks, as Dear ImGui does. The states `number-refused` and `number-refused-undone` hold it.
A paste of `1,000` leaves `1000`, and one of `abc` leaves nothing. The two states
`number-pasted-…` hold those.

**A second press marks the word, and a drag goes on by words.** `pieceAround` finds the piece at the
gap between letters that is nearest to the pointer. Dear ImGui finds the letter by its own widths,
1.8% wider than those that are drawn at this size. That put the caret 5 pixels off at the end of the
longest name. Above the letters a press takes the start of the text, and under them the end.

**Marks begin where the field says that they do, read again at each move.** Keys can change the text
while the button is down. A place kept from the press could then cut a letter of three bytes. Where
a key moved the caret away, the caret follows the pointer and marks nothing, as in Chromium.

**A press inside marked text drops the marks, and marks anew from there.** A browser would hold them
until the button lifts, and carry the text where the person holds still first. So the page drops
them before the browser hears the press. A field without the keyboard keeps marks that nothing
shows, and a press of any button drops those too. Rejected: a window that carries text too. It needs
a mark for the place where the text lands, and saves nothing in a field of 39 bytes.

**A press of the right button puts the caret where it falls**, and gives the field the keyboard. It
moves nothing where it falls inside marked text, and beside the field it takes the keyboard away.
The menu that a browser opens for it has no twin in the window. Keys give each of its entries.

**The middle button pastes on Linux what a person marked last**, here or in another program. The
text goes to the caret as the button lifts, so a key that moves the caret before that moves the
paste. The field that has the keyboard by then gets it, wherever the button went down. A press
inside marks leaves them. The caret goes there where the button lifts at the same pixel over the
same marks, and else the text takes their place.

**The window hands on what a person marks, each time that they mark**, the same marks among them,
since another program can have marked since. It leaves out what a click on a number marks, since the
page marks that by script. A second press on that number hands it on, as in a browser.

**On Windows a browser scrolls the panel after the middle button.** The page refuses that, and the
button does nothing on either side there.

**Pasted lines are joined by blanks, and breaks at their end go** (`typing.joinLines`). So a line
that was copied whole from a terminal brings no blank with it. This holds for `ctrl+v` too. A tab
becomes a blank as well, where a browser keeps it and shows a gap. A copy of two cells of one row
holds one (Marked text outside fields).

**`/` marks all that the search holds**, so what is typed next replaces it. Dear ImGui gave the
field the caret that it was left with, and the text went on from there. It also brought the field to
the middle of a drawer that `/` opened, where the browser leaves the scroll be. The states
`search-sought` and `search-reopened` hold both.

**A paste with nothing copied erases what is marked**, as in Chromium. The full browser did so in
three kinds of field on 2026-12-31. Dear ImGui does nothing then, so the shim takes that key
(`isPastingNothing`). The states `pasted-nothing` and `pasted-nothing-undone` hold it.

**A cut or a copy with nothing marked does nothing**, as in Chromium. Dear ImGui took all of the
field then, so the shim keeps those keys from it. The state `cut-unmarked` holds it.

**Up and Down go to the ends of the text, and the page keys scroll the drawer.** Dear ImGui moved
the keyboard to the next control instead.

**The page takes what undo brings to a number.** Undo writes the text before it gives the field the
keyboard. So the page took the new text for the old one, and dropped it as the person left the
field. Now `followNumber` takes a text of another number for what undo brought.

**A name holds 39 bytes, and both fields refuse the letter that does not fit.** A sign as `∧` takes
three bytes. The page counted 39 letters, and then cut the name as it was saved. The search takes as
much as a name, since it finds names. Cost: an input method composes letters that the page cannot
refuse, so such a name is still cut, with `…`.

**A name keeps no blank that nobody sees** (`scene.tidied`): one at an end, or one after another. A
browser draws none of them, so the window moved such a name by one letter. A search of the name as
it reads would also miss it. An object can be left with no name, and then its box is said by the
words beside it, as in a browser.

**Text longer than its field moves by whole pixels, and only once the caret moves.** It stays where
it is as `ctrl+a` marks all of it, and as undo brings marks back. Its last letter ends at the
padding of the field, and the caret stays inside. A caret further out is not drawn.

**The text moves to its caret also where the field loses room.** An empty search is 335 pixels wide.
Its count and its button then take 142 of them, so a paste that fitted stood with its caret out of
view. The window looks again once the room shrinks. A browser looks after a paste of its own, and
not after letters that a script gives. The page cuts a long paste by script, so `revealCaret` puts
the text where the browser would.

**A letter of an equation moves no text in its field.** Its font face asks for a taller line, and
each field says its line height of 14 pixels on both front-ends. So no letter makes that line
taller. A cell of the grid says none, since it holds numbers alone.

**Windows ends words in another place**, and the program for Windows does so too. A step to the
right goes to the start of the next word, and a second press marks the blanks behind the word. That
is read in the source of Chromium (`editing_behavior.h`, `settings.json5`, 2026-12-28), and no run
here shows it. On macOS other keys step over words, and Dear ImGui answers those.

These differences stay:

- a browser parts Chinese, Japanese and Thai by a dictionary, and parts letters of two scripts. The
  window takes a run of any letters for one word;
- a browser keeps the steps of a field while its section is shut, and the window forgets them;
- text longer than its field can stand one pixel to the side at its end. That is 10 of 70 lengths,
  at five scales of the screen. Rejected: a limit of 0.49 pixel, which failed 12 of them;
- a press with shift held in a second field marks in the first one on the page, up to its end. In
  the window it goes to the start of the second field;
- a press of the middle button with `ctrl` held pastes on the page. In the window Dear ImGui drops
  each letter that comes under `ctrl`;
- text that another program copied before the window opened stays out of its fields on Linux, until
  some program copies again. SDL3 3.2.30 offers only what it saw copied, and a browser asks at each
  paste.

*Checked.* Verified by the suite of `typing` on 2026-12-28. It holds each run of keys, and 111 of
the texts. The other 11 have scripts, accents or blanks that the window parts in another way. Seven
faults put in on purpose each fail it. Verified by the walk of both front-ends, in 86 states of
`SCRIPT_TEXTS`, in their logs and their pictures.

Eight faults put in on 2026-12-31 each fail one of those states:

- a paste that a later click brings, one at the place of the press, and none by a quick press on a
  number;
- a caret that stays at the end of marks, and a paste that asks where the button went down;
- marks that are not handed on anew, and old marks that a field without the keyboard keeps;
- lines that `ctrl+v` does not join.

No state holds the join of lines by the middle button, since a script cannot mark a line there.

Verified by a real mouse on Linux on 2026-12-31, in Chrome for Testing 161.0.8219.4. It pressed
inside marks and pasted each kind of them. The scroll of Windows ran there too, by the switch
`MiddleClickAutoscroll`, and a page that is told of Windows refuses it. Real Windows is untested.

Verified on that day with text of four shapes that another program copied, by `ctrl+v` and by the
middle button. The page and the window took the same letters in each of the eight cases.


## Words said aloud

**Each control says one thing to the eye and to the ear.** In the window, the routine that draws a
button, a switch or a field shows its tooltip and says it. What the panel draws itself calls `say`
beside its press. On the page the `title` is both the tooltip and the description. The page takes
that `title` away while the tooltip shows, so it writes the words as `aria-description` meanwhile.

- `speech.say` alone says a control. It writes the log that the walk compares, and it tells the
  screen reader. So what the comparison holds is what a person hears (repository issue 1897).
- The value of a number is the text of its field. The browser gives its own log a rounded one, as
  0.0799999982 for 0.08, so the walk reads the field.
- A group says what its controls share: the arity, the coefficients, the motor and the sizes of the
  demo. So a coefficient alone says its basis element.
- A name on the page comes from the catalogue by `aria-label`, and never from a `<label>`. A press
  on a `<label>` moves the focus to its field, and the window has no such press.
- The path above the name says that it is navigation, by the name `breadcrumb`. Then come its two
  links, `Delegations` and `Ronri`. The mark between the two is said on neither side.

*Checked.* Verified by the walk of both front-ends, which compares each control in each state. The
suite holds the comparison to a role, a name, a state and a description that part.

**AccessKit carries the words of the window to the system** (Dependencies and vendoring). Linux asks
for them over a bus, and Windows by UI Automation. The window gives one tree of nodes, and the
library answers each system from it. Dear ImGui keeps no tree, so `speech.nim` makes the nodes anew
as the controls are laid out. A frame that says nothing new drops them again, and a frame that
nobody hears makes none. Rejected: a node kept from frame to frame, whose owner would have to tell
when it goes.

- A line of text is a node of its own, as in a browser. Text inside a control that has just spoken
  is left out, since that control says it. So is text over the scene, which the page hides too.
- What a person asks waits for the next frame, since it comes on a thread of the library. It is a
  press, the keyboard, a text or a step of a number. The control answers it by the routine that
  answers the pointer. A press on an open list shuts it, and one beside it acts and shuts it too.
- A control has the name of node that Dear ImGui gives it. A line of text is named by the control
  before it, so a line that joins above renames few. Cost: a new control renames the lines after it.
- A field of a number takes a text only where all of it is one finite number, as on the page. That
  holds for a person who types too.
- The first answer names the window alone, and the next frame tells the rest. Rejected: an empty
  first answer, which the library allows. Wine 9.0 then fails on a null pointer inside its own part.
- The window is made hidden and shown once the library stands, as Windows asks.

**One part of the page tells each change by itself: the notice.** An element `<output>` does so too.
So the figures of the view stand in plain text, or a camera that turns would be read out without
end. The walk takes each such part, so a new one fails against the window.

*Checked.* `--drive-speech` takes the place of a reader, on Linux and under Wine. It reads the
update that the window gives the library, as the library writes it out, and asks by its names. Each
control of the log stands there with its role, name, value, states and description. Each node stands
under one other.

`--drive-alike` holds the same in each of its 408 states. The adapter of the library stays out of
these runs, so they hold no bus and no thread of it.

It then writes `1e300` into each field of number that stands open, 34 of them, and the camera still
stands somewhere. The page's `driveFieldsHeld` types the same (Camera).

Verified by breaks on purpose. The run fails where a control is left out, its description or its
state is lost, or a still window tells a tree. It fails where a press does not arrive, a text that
is no number passes, or an open list opens again.

Verified by Orca 46.1 on Linux, 2026-12-28, over the same 29 keys on both. It speaks the same words,
but for three:

- it says no `expanded` or `collapsed` of the window, and no `search` of its field. AccessKit 0.24.0
  passes neither on to Linux;
- where a removed button held the keyboard, it names the window by its caption, and the page by its
  own.

Verified on the bus the same day: a still window moved by 90 and 66 pixels, and each place in its
tree with it. Measured there on 4 cores, software GL, 5 objects and the drawer open. The stage `ui`
had a median of 1.87 and 1.83 ms unheard, and of 1.87 and 1.92 ms with a listener. Each figure is
over the last 480 frames of one run.

**Unverified**: what a reader says on Windows. Wine cannot tell, because its client reads nothing
from the smallest window of the library either.

## Scale of the screen

**Both front-ends lay out in pixels of layout, and draw in the pixels of the screen.** A person sets
a scale in the system, as 150% on a dense laptop. A browser applies it by itself. SDL only tells it,
so `screen.nim` reads it before each frame. That module gives the window its size, and carries each
place of the mouse. Everything above it counts in pixels of layout.

**The scene is drawn, aimed and framed in pixels of the screen, on both.** Its lines are as wide in
those pixels at each scale. Picks, outlines and the ruler count in pixels of layout.

**The window rounds each length as Chromium does at that scale.** Scale 1 hides most of these rules,
because lengths are whole there. Each one was read off Chromium 161 at 1.25, 1.5 and 2, on
2026-12-27, and the source of Chromium was only recalled. That of marked text was read in the source
on 2027-01-01 (`FromFloatEncompassRound` of `layout_unit.h`):

| Length | How it is rounded | Where |
|--------|-------------------|-------|
| Border of one pixel | Down to whole pixels, one at least | `look.border` |
| Edge of a box | To the nearest whole pixel, half of one up | `look.roundScreen` |
| Way that a part scrolls | Its content less its view, each to a whole pixel | `look.scrollMost` |
| Size of letters | Down to 1/100 pixel, then down to 1/64 | `look.sizeDrawn` |
| Kerning | From the size cut to 1/100 pixel alone | `look.sizeCut` |
| Room after a letter | From the size that the style sheet gives | `look.spaced` |
| Reach of letters over and under the line | Each to a whole pixel | `look.reach` |
| Room over letters in a line of set height | Down to a whole pixel | `look.leading` |
| Width of a text | Up to 1/64 pixel | `guiLineWidth` |
| Marked text | Its start down to 1/64 pixel, and its end up | `texts.drawMarked` |
| Place of the mouse | Down to whole pixels of layout | `controls.drawTip` |
| Tick box | Its corner alone | `guiTick` |
| Focus ring | Its width down, and its distance from the box towards zero | `ringFocus` |
| Caret | Its left edge and its width, each to the nearest whole pixel | `drawField` |

`gui.nim` hands the rules of `look.nim` to the shim, so one text holds each of them.

**A box that the browser turns or slides follows a rule of its own.** The corner of a turned
triangle goes to a whole pixel first, with all that it holds. A tooltip keeps the fraction of its
place, and each line in it goes to a whole pixel inside the box.

**The shadow of a menu is inked at scale 1 and stretched**, because it holds nothing finer.
Rejected: the scale of the screen. The shadow then outgrew the area that is inked at once
(`SIDE_AREA_MAX`), so it faded from 1.5 on, and stopped the program at 3.

**The window asks for the scale in each frame**, because it can be dragged to another screen. It
keeps its size of layout there, as the window of a browser does. It grows about its own middle and
stays whole on that screen, or its new size could give the scale back to the first one. A window
that fills its screen keeps the size that the system gave.

It opens as large as its screen has room for, since a dense laptop can hold less than 1440 by 900
pixels of layout. The opening view is framed for that size. A storyboard follows no scale, so its
pictures have one size on every machine.

**SDL counts in pixels of the screen on Windows and X11, and in points on macOS and Wayland.** There
the window asks for each pixel of the screen (`WINDOW_HIGH_PIXEL_DENSITY`). Nobody ran it on either.

**The comparison walks a shorter script at 1.25 and 1.5 too** (`SCRIPT_SCALED`). Those two scales
leave fractions of a pixel. Rejected: 2 as well, which leaves halves alone, and 1.5 has those. The
browser starts at the scale (`--force-device-scale-factor`). Rejected: the scale that Playwright
emulates, where a browser lays out at scale 1 and enlarges the result. Its borders were 1.5 pixels
wide there, which no reader sees.

**The page draws its plots in the pixels of the screen** (`fitCanvas` of `sizes.ts`), as the window
does. A browser enlarges a canvas that holds fewer, so the letters of the curve were blurred on
every dense screen. Each cell of the map of the object pool takes whole pixels. A cell that ends
inside one left a seam to the next, and the map wore a grid of fine lines at 1.25.
`drivePlotsSharp` holds both at 1.25. Cost: the pictures hold as many more pixels as the scale
squared.

**These differences stay at 1.25 and 1.5, each a pixel of the screen or two:**

- a part that scrolls stands on whole pixels of layout in the window, and on those of the screen in
  a browser;
- the caret of a field is two pixels wide at 1.5 where a browser can draw one;
- the name of a picked object stands a pixel higher or lower;
- the row that `add` opens stands up to 0.6 pixels of layout lower, since its bar is wider;
- the map of the object pool has square corners in the window, and round ones on the page.

Each move of the pointer in that script is posted in the units of SDL (`pushPointer`), so a wrong
scale of the mouse fails there.

One difference stays. The page draws its scene at a scale of 2.5 at most (Browser front-end), and
the window at the whole one.

*Checked.* Verified by a run of `alike` on 2026-12-27, over 12 states at 1.25 and at 1.5. It ran in
Chrome 161 and the window, both under Xvfb on llvmpipe. The logs held no difference, and each
picture was alike.

The pixels that part by more than 20 of 255 number 55 at most, of 0.5 to 2.9 million. They lie on
single letters and on outlines of the scene, as they do at scale 1.

Three runs by hand on that day hold what no check does:

- A small library gave another scale to the running window, from 1 to 1.5 and from 2 to 1.25. It
  changed at four moments, one of them with the list open. Each later state equalled the page's.
- Under the menu of picks, both sides stood within 0.1 of 255 at 2 and at 3. So the shadow is equal.
- On a screen of 1920 by 1080 at 1.5, the window opened whole, below room for a title bar.

Each scripted run of the window passes at 1.5 too, by hand.

The panel takes 0.185 ms of a frame at the median, against 0.167 before it followed a scale. Each
is the middle one of five runs in turn, over 400 frames of the opening scene (2026-12-27).

The suite `Look` holds the heights that the browser gave to 14 sizes of letters, and the sizes that
it cut at 1.25. `Extent` holds how the window stands on its screen. **Unverified**: a real dense
screen, two screens of unlike scale, and macOS.


## Ink of the window

**The window inks each letter, box and line itself, by the rules of the browser.** Chromium draws
through Skia. Dear ImGui draws triangles with a soft edge, and parts from Skia by up to a third of a
tone at each edge. `ink.nim` holds the raster, `ink_letters.nim` the letters, and `ink_shapes.nim`
the boxes, rings and lines. `gui_shim.cpp` keeps what they ink in the atlas of Dear ImGui.

The rules come from the source of Skia, as a model recalled it, and each was fitted to pictures that
the browser drew. So a rule is measured, and its place in Skia is recalled.

**A letter stands at a quarter of a pixel along its line, and at a whole pixel down.** Its points
are rounded to 1/64 of a pixel. Each curve turns into 2 to 64 steps, and each step ends at a quarter
of a pixel in height. A letter that is one rectangle, as `-` is, keeps its height.

A table of contrast then thickens the coverage by the luminance of the ink: gamma 1.2, contrast 0.2.
Letters part from those of the page by 0.005 of a tone (root mean square). With the smoothing of
Dear ImGui it was 0.09. Text of the page has widths in 1/64 of a pixel, rounded up, and so has the
window's.

**A line one pixel wide is a hairline**, which inks two pixels beside it at each step of its longer
way. A wider line is the outline of both its sides. A corner of a box is one quadratic curve where
that strays less than a quarter of a pixel from the circle, and two otherwise.

**A box stands on whole pixels, and so does the edge of a part that clips.** The message and the
tooltip alone do not. The page rounds each of those boxes first, then slides it to its place.

**`alternates.nim` picks the form of each letter of Commit Mono by its neighbours**, as `calt`,
`ss01` and `ss02` of the font face state it. Narrow letters lean, and marks beside capitals and
figures stand higher. The letters of `->`, `>=` and their like join into one mark. No form changes a
width. The text of a field keeps its letters apart, since a browser drops `ss01` and `ss02` there. A
rule of another kind than the font face has now fails as it loads.

**`kerning.nim` adds up each lookup that moves a pair.** `stb_truetype` stops at the first one, and
so missed pairs that begin with a mark, as `(j`.

**A shape is inked in pieces of 48 pixels, and each piece takes only the steps beside it.** An edge
adds one change to each pixel that it passes, and one sum along each row then gives the coverage. So
the cost is linear in the pixels beside a line, and not in the box around it.

**The three modules of ink are optimised in the debug build too** (`localPassC`), since that build
is the one that a reader runs. With the diagnostics open, `ui refresh` settles at 3.7 ms for each
frame, against 2.2 ms with the lines of Dear ImGui. Without the optimisation it settles at 5.4 ms.
Each is the least median of five runs of 4,000 frames under Xvfb, taken in turns on one machine of
the cloud (2026-12-25).

**The C++ of Dear ImGui and of the shim is optimised there too** (`FLAGS_FAST` of `gui.nim`). On the
opening scene, the median of `ui` falls from 0.18 to 0.14 ms, over 480 frames under Xvfb
(2027-01-01). A scripted walk of 40 states falls from 18.4 to 14.7 s. Rejected: `--opt:speed` for
the whole program, which walks it in 11.0 s. The compiler then makes each small copy inline, and the
column of copies in the diagnostics misses them. The 105 copies that left the row of `ui` here were
inside Dear ImGui.

A release build keeps its own `-O3` for the ink, Dear ImGui and the shim, since a later `-O2` would
undo it.

*Checked.* The suites `Ink`, `Kerning`, `Alternates` and `Unpacking` hold the laws. A shape inked in
pieces is the shape inked whole, and a corner is that of the page within 6 of 255. Verified by hand
on 2026-12-25 against HarfBuzz: each pair of printed ASCII in three font faces, and 40,000 random
lines of Commit Mono. HarfBuzz is no dependency, so no run repeats that. **Unverified**: a browser
that draws by a graphics card.


## Driven checks

**Suites test rules, and this layer tests wiring.** Nothing in the suite presses a key, turns a
wheel, or puts two fingers on the canvas. So nothing in it catches a rule wired to the wrong event.
`tools/drive/` does, through Playwright, against the page that `tools/build.nim web` assembles. `nim
r tools/build.nim drive` runs both front-ends.

**Every check passes**, with one module for each section of what the page does. `drive` counts them,
and this file does not:

| Module | Covers |
|--------|--------|
| `keys`, `wheel`, `pan` | held keys, wheel zoom, mouse pan, what zoom settles onto |
| `touch`, `construct`, `finger`, `turn` | fingers, drag construction, scale over one turn |
| `apply`, `framing`, `label`, `view` | pickers, what picking does to camera, names, view section |
| `acts` | one undo for a whole selection, typed camera fields, hover while camera moves |
| `chrome`, `comet`, `ground` | hover during gesture, help, horizon comet, lattice's reach |
| `frame`, `classified`, `diagnostics`, `ramp` | frame's own clocks and counts, tree, colours |
| `exceedance`, `rings` | distribution curve, its axis, rings each reading is taken over |
| `scenery`, `pins`, `built`, `pool` | what scene costs, repaired faults, each frame built, drawer |
| `counted` | calls, copies and bytes of outline, lattice and frame, optimiser off |
| `demo`, `loaded`, `objects` | preset, culling, occlusion, a line through a point, loaded |
| `message`, `style`, `alike`, `pictures` | outcome fade, declared CSS, each state (One look) |
| `type`, `canvas`, `words` | font faces in roles, blank refused, longer words in their boxes |
| `host`, `sampler`, `shade` | save, style, input on host, every point shaded from world-up |
| `surface` | no backdrop filter on the page, and the fill of every surface |
| `veil` | the veil of a plane over every spot its pick finds it at |
| `clock`, `measure` | simulated time of correctness checks, panel's verdicts fed in a blank page |

**Accounting allows two frames of its sample to miss, as a count rather than a share.**
`ceil(0.995n)` equals `n` for every `n` under 200, so a share demands every frame of the 30-frame
sample of `loaded`. One definition is exported from `scenery` (repository issue 47). The scenery
check takes the same allowance. Preemption inside its bracket and outside both halves missed one
frame of 109, of 126 and of 127. Per-frame tolerances stay as they are, because a real accounting
fault misses on every frame.

**The accounting under the largest demo samples frames slowed to a size it can divide**
(`loaded.driveLoadedAccounting`). It reads the median scene phase of 30 frames of orbit, and slows
the page by the ratio that brings it to 6 ms (`Emulation.setCPUThrottlingRate`). A faster machine is
slowed more, and every phase slows alike. The verdict asks the slowed phase for half the rate times
the unslowed one. That ratio of two readings of one machine is no limit on time, which the rule on
real-clock tests forbids (Article IX.12). The check scales by its own workload, so the objection of
the speed checks to a reference workload does not hold here.

The verdict is on medians: the kinds must hold 60% of the slowed phase. The kind changes 178 times
in a frame of that demo. The time between the two readings of the clock there is no kind's, and nor
is the work before and after the walk. That rest read 20 to 27% in 12 runs, 2026-12-25. Points that
lose their stage lift it to 83 to 94%.

Rejected: a limit of 3 ms on each frame, with two frames that may miss. The same walk then missed 0
to 6 frames of 30 in 12 runs, by the pauses of the machine. Rejected: frames over 2 ms unslowed, the
tail of noise, of which a runner read 17 of the 21 needed in 1,875.
Rejected: a longer wait, which answers variance with a timeout, and a fixed rate, which a machine
fast enough falls under again.

**Count the mechanism that the claim names.** The cadence check of the diagnostics section counts
`askSlowPass`, the entry of the tick, where asks are `ceil(ticks/5)`. It does not count calls to
`drawExceedance`, which the axis switch and the gliding axis reach too. Their count differs between
runs of the same code. Verified by a break on purpose, 2026-09-13: four axis presses in the window.

**The tick check of the diagnostics tree counts the writes that repeat the text of a row.**
`writeText` skips those writes, so a correct tick makes none, whatever the load. The check wants
none, the same row elements after the ticks as before, and one write at least. On the simulated
clock no timing row moves. So the check removes an object halfway through and undoes it after, which
moves the count of the pool row. Verified by a break on purpose: a `writeText` that writes on every
call fails, with 153 of 210 writes repeated.

The same check does not bound how many rows move in one tick. On the real clock that counts the
timing figures that changed in 200 ms, which moves with load and with what the page does. Rejected:
a bound of 20, which read 21 once from code equal to `main` (repository issue 304).

**Waits are conditions that the page reports, and not spans of clock.** Camera ease and settling
after a click are `waitUntil` over what the page says: `settleCamera`, `settleCount`,
`settleSelection`, `settleDrawer`, `settleHelp`, `settleBranch` and `settleReading`. Pacing inside a
drag loop is `waitFrames`. A span that is itself the measurement is `advance`, in the time of the
page, and it says so at its site. How long a finger rests is one such span, and how long an absence
is watched is another.

`settleReading` waits on `ms_refresh_ui`, the clock of the tick itself. It never waits on a row that
the tick writes, or the wait would assert what the check goes on to ask. A demo that loads is
settled when a frame reports every object grown in (`FrameData.is_grown`), because the load staggers
the births of its objects.

**Settle on what moves, and not on what has stopped changing.** Two polls of an unmoving stance
agree before an ease has begun. So `settleCamera` asks the ease: `nimCameraCarrying` reports
`goal.isSome and not is_arrived`. It waits one draw first, because that draw arms it (repository
issue 73). Verified by a break on purpose: return at once, and every loss is framing. The horizon
label check places only stances that the frame rule holds, and asserts that the eye stays.

**A step that has to land inside an ease is taken by the page, and not across the protocol.** The
group-turn check arms a watcher before the tap goes out, and the watcher turns in the first frame
whose ease carries. Its frame callback follows that of the page, so it reads the build that armed
the ease, before `advance` moves the pivot. Verified by a break on purpose: an `abandon` that stops
the ease outright fails, with the pivot 1.5000 from the middle (repository issue 315).

**Pixels are read through the compositor, and a reading that carries no picture is refused.** The
context keeps no drawing buffer, as `gl.ts` says, so `readPixels` is sound only inside the frame
that drew. Checks that compare two such readings pass on a canvas that reads all zero. The reading
is `page.locator('#gl').screenshot()`, decoded in the page by one `tools/drive/canvas.ts`. It raises
rather than reports: a canvas that nobody can read is the instrument lost.

**Refusal is of one colour, and not of black.** The runner has answered a sheet of white as readily
as one of zero, so the fixture drives both. Every sibling of the canvas is hidden by `opacity` for
the capture. The reading is taken again until it carries a picture, up to ten times. To hide chrome
forces a recomposite that a software rasteriser does not finish inside one frame. That costs about
0.49 s for each reading, and the veil check alone takes eight.

**Unexplained**: why the runner read blank through `readPixels` and white through the compositor,
which neither Chromium here reproduces.

**The veil check holds the veil of a plane to the pick of that plane.** `driveVeilCovers` hides
every object but the ground, and reads spots 15 px apart from four views: low, rolled, steep, and
from underneath. In each view the eye stands inside the radius of the disc, so only the vanishing
line can stop the box of the veil. Where the pick of the page finds the plane, the veil must change
the spot by 8 or more over red, green and blue. A spot counts only where the canvas without the
plane shows bare backdrop. A world axis in front of the veil hides it with no fault of the veil.

Rejected: spots of one reading compared with each other, which pass on a canvas with no veil. Cost:
eight readings, about 6 s of the drive. Verified by a break on purpose, 2026-10-04, on the page
without antialias. With the veil draws skipped, the low view read 4 of 1878 spots veiled. With the
floor of the box halfway between the vanishing line and the centre of the disc, it read 1677
of 1878. The steep view passed that break, because the line stands far off it.

**The disc check holds the disc of the ecliptic under a camera that stands inside it.**
`driveDiscUnderfoot` puts the eye 1.5 units off Sol over the largest demo, 0.3 rad up and then
0.0003 rad up. It reads one spot past Sol and three under the camera, with the ecliptic shown and
again hidden. Each spot under the camera must read within 3 of the spot past Sol in luminance, so
that the disc ends at no chord. Each spot must also change by `LIFT_LEAST` or more against the
canvas without the plane, so that the disc is drawn at all. Every other object stays shown, because
the spots stand clear of the dots and the axes of the demo.

The veil check reads no eye that grazes a plane, and no depth range as wide as that of the demo.
Rejected: the spots of one reading alone, which agree with each other where no disc is drawn.
Verified by a break on purpose, 2026-10-04, with the disc draws skipped in `gl.ts`: each spot moved
by 0, and both claims failed. The spots of one reading alone passed that break, each at a luminance
of 36.1. That is the dome of the horizon plane that the disc blends over. On the page as it is, the
disc moves each spot by 23.

Cost: two more readings. Timed alone on this machine, 2026-10-04, the check took 3.1 s and 5.0 s,
against 2.5 s and 3.1 s for one reading alone.

**The harness resolves its own browser, and drives the pinned build of Playwright by default.** It
takes what `PGA_CHROMIUM` names, else the build that `package-lock.json` pins, else `chromium` on
`PATH`. On Ubuntu 24.04 that last one is the snap shim alone (repository issue 77). The lock fixes
`@playwright/test` at 1.66.1, and that fixes the browser revision, so this machine and the runner
drive one binary. `check.yml` caches `~/.cache/ms-playwright` on that same lock. The pin is a
version and not a digest, because Playwright publishes no checksum.

**TypeScript rather than Nim, argued rather than assumed.** The calls of the harness are mostly
`page.evaluate` bodies that name the exports of the bridge, which `build/bridge.d.ts` types. Through
the foreign-function glue of Nim each one is an unchecked string (repository issue 48). Page-script
names that the harness drives are declared by hand in `tools/drive/page.d.ts`, so to rename one
breaks the harness rather than the page.

**A dropped CSS declaration is invisible to the CSSOM, so the check reads authored text.** A parser
discards a declaration whose property it does not know, so a sweep over `cssRules` passes on the
very page the check exists for. `driveStyleDeclared` scans the `textContent` of the `<style>`
element, and asks the browser whether it knows each property name. A fixture asks whether it can
tell `align-items` from `align-objects`.

**The heading checks hold geometry, paint and shape separately.** `driveHeaderPinned` sweeps
`elementFromPoint` across the full band width, because the midline alone passed while rows showed in
a 28 px strip. `driveHeaderBanded` reads the computed fill *opacity* of every heading, at rest and
pinned, rather than a notation, because a `color-mix` fill computes to `color(srgb …)`.
`driveHeaderStyled` compares radius and border against `.toggles`, and not against `.brand`, which
takes an accent border whenever the drawer is open.

**The list is held to a window, and never to a fill.** `driveListWindowed` shuts and opens the
objects section again. The rows standing before the click returns stand for every object, and number
no more than three screens of 40 px rows. That is loose where it must be, and still tens against
thousands. It then scrolls to either end, and finds that end's row on screen within the same bound.

The bound is stated in the check and in the page. A check that reads the window out of the page
passes whatever the page does. Time is never asserted, and on the simulated clock it reads 0 ms. The
count of rows standing, 27 for 5,040 objects, holds on every machine. `driveEditFromMenu` opens the
drawer onto the 41st object created, near the end of the list. It reads that row as standing before
the call returns, under the pinned heading, with its whole form above the floor of the scroller.

**A touch id comes back only after every other one.** Chromium 161 takes the ids 0 to 31 alone, so
`takeIdTouch` hands them out round a ring. A press under an id that still stands reaches the page
as a move of the old finger. The page then reads another pair than the harness sent. That is the
one mechanism found for a two-finger pan reading as a pinch (repository issues 153 and 154).

Each shared gesture of `touch.ts` first asks which pointers the browser left down, so it names a
stale finger long before its id comes back. One positive check follows a tap.

*Checked.* `driveTouchIds` sends 64 fingers through `touchAt` on a blank page, and reads the ids
that the page receives. None may equal one of the 31 before it, a count that the ring does not
read. On Chromium 161, each of four mutations fails it. They are a ring of 1, 31 or 64 ids, and an
id taken from the place of the finger in its gesture.

**The check of the chip row asserts reach beside fit.** `driveChipRowFits` requires exactly two
toggles wherever they stand, beside zero overflow and one line. A row that fits by dropping two
controls is broken more quietly. It sweeps 409, 408 and 407, because a rule written one pixel out
passes every sweep that never lands on it.

*Checked.* Verified by a run. Every check goes through `tools/build.nim drive`, on both front-ends,
software-rendered, here and on the runner. `drive` gates `summarize`, so a green push run is the
word of the runner itself (repository issues 47 and 91). **Unmeasured**: the speed readings are
those of SwiftShader on these machines, and say nothing of any GPU.

## Clocks of the driven checks

**Correctness checks run on a simulated clock, and only speed and instrument checks read the real
one** (Article IX.12). `clock.ts` installs the clock of Playwright, paused, before the page loads.
Timers, animation frames, idle callbacks and `performance.now` then move only when a check moves
them. `advance` moves a span, `advanceFrames` moves frames, and `waitUntil` steps one frame at a
time until a condition holds. A slow machine takes longer in real time to reach a verdict, and never
reaches another one (repository issue 329).

**The host-save check runs on the simulated clock too, on a page of its own.** The stand-in host
must stand before the script of the page runs. `simulateClock` puts its page on the simulated clock,
and its waits are frames. Verified by a run, 2026-10-02: its checks pass on the simulated page, and
the page raises no error.

Three things that the clock does not reach are set on the simulated page:

- The style engine runs CSS transitions on real time. `hastenTransitions` runs its timeline 10,000
  times fast, so no check waits on real time to see a transition end.
- The idle callback of Playwright grants no time, so each slow pass of the diagnostics tree would
  wait out its 200 ms. The page is granted 50 ms, the longest idle period that a browser grants.
- A page function that waits on its timers runs through `evaluateOver`. The clock moves a fixed span
  that covers its waits, and yields to the page between timers, so each await resolves in order.

**The simulated page draws without antialias.** `driveSimulated` sets `should_antialias` to false by
an init script, before the page loads. `gl.ts` reads that switch before it asks for its context, and
asks to antialias wherever the switch is absent. So the page of the reader, the real-clock page and
the host page antialias, and the speed checks time what the reader runs. No verdict on the simulated
page reads the sample of an edge. `driveAntialias` reads what each context granted: false on the
simulated page, and true on the real-clock page.

Rejected: antialias off on every driven page, which would time a page that no reader runs. The bench
of Records and shaders measured the cost at the opening scene on 2026-10-04. Without antialias, GPU
work for each frame step fell from 18.1 to 10.0 ms, and from 18.0 to 12.1 ms. Records and shaders
gives the time of the browser drive and of each page.

**Speed checks, and checks of the timing readouts of the page, run on a second page, on the real
clock.** On the simulated clock every timing row reads zero, and arithmetic over zeros passes. So
`driveMeasured` holds them, on a page of its own. Its samples are counts of frames rather than spans
of time. Their size is then the same on every machine, and only the figures move with speed.

The heap row reads `NaN` on the simulated page, because the clock stands in for `performance`. So
`driveHeapUnit` reads that row on the second page too.

**The check that both sides of the algebra boundary carry time builds frames until each side
reads time.** The clock of the page ticks in steps of 100 µs, and each side charges many shorter
stretches. So one frame can read zero on a side with both brackets running. The check builds
frames of the largest demo until both sides read time, or 300 frames. A side that reads zero in
all 300 is a bracket that never ran, or one whose charge is lost.

Over 29 drives on runners, 30 frames of the opening scene peaked at 0.1 ms on the emitting side
in 26. They peaked at 0.2 ms in 1, and at zero in 2. Under the largest demo, a delegate read zero
on that side in 1 to 7 of 30 frames, in 3 drives. Rejected: the peak of 30 frames of the opening
scene, which read zero in 2 of those 29 drives. Verified by a run: with the emitting charge taken
out of `timed`, the check reads time on no frame of 300, and fails.

**The check that the build reports its phases reads the build on frames slowed to many steps of the
clock** (`diagnostics.drivePhaseSums`). A build under one step of 100 µs reads zero with nothing at
fault. So the check slows 30 frames by the ratio that brings the median wall time of the frames
before to 2 ms. Its verdict asks the median build of those frames for half their median wall time,
less one step. That share of one clock in the other cancels the speed of the machine, and no limit
on time decides it (Article IX.12). The slowed frames then leave the sample of later checks.

On a delegate on 2026-11-08, the build read 0.3 ms at least and 0.6 ms at the median, unslowed. It
read zero in none of 160 frames. Slowed 3 times, the medians read 2.0 to 2.3 ms of build against
2.1 to 2.4 ms of wall, in 3 runs. Single frames slip through the throttle unslowed, at 0.4 ms, so
the verdict reads medians.

**The page whose clock steps 1 ms runs the same check**, as a machine whose build falls under one
step. Assumed: that this clock reads the build as the fine clock of a faster machine reads its own.
Rejected: a build above zero in every frame, which read 18 to 24 of 32 frames consistent there, in
3 runs. The slowed check read 62 of 62 there, at 1.0 ms of build against 1.0 ms of wall.

**Every wait on the real page is a count of frames, and never a span of time.** `waitUntil` steps
that page one frame at a time. `settleTurn` waits on the transitions that an element runs, as
`getAnimations` lists them. No limit on time then decides a verdict (Article IX.12). Rejected: a
limit of time as a fallback, which a loaded machine meets with no page fault. Verified by a run,
2026-10-02: the heap row and the tree checks pass on the real page with these waits.

**A speed bound is 1.5 times the slowest reading on a delegate, rounded up to two figures.** Runners
and delegates meet it, and each fault that a bound pins reads over it. A fault reads as `pins.ts`
recorded it on a delegate on 2026-09-07, under the figure that the check took then. A bound whose
fault reads inside the spread of unchanged code is a budget, and pins no fault (VII.12). The bounds
of the outline and the moving grid are budgets, and a count pins each fault (Counts of the machine).

Delegate readings are from 20 or 21 runs of the drive on one delegate, from 2026-09-28 to
2026-09-30, alone and in the gate. The anchor readings are from 11 runs of the measured page up to
its pins, on 2026-09-30. The outline readings are from 11 such runs on 2026-10-04, with the path of
each shaped once for each pair (Outline pulse). A slower delegate read the outline at up to 1.66 ms
in 4 full drives on 2026-10-15. That reading sets its bound (repository issue 635). Another delegate
read the anchor and the outline in 22 such runs on 2026-10-22, on 4 cores of an Intel Xeon at 2.10
GHz.

Runner readings are from one CI run of the change that set each bound. The runner reading of the
outline is from the drive job on `d305c68c`.

The still frame, the moving frame and the frame after an edit read a full build in every frame
(Render paths). Those rows are from 20 runs of the measured page on one delegate, on 2026-10-05, in
the lock of the gate. They carry no runner reading. One run of the 20 is left out. It read the
anchor at 23.5 µs and the loaded pick at 7.4 ms, each over its bound. That is load, not a fault.

| Check | Bound | Runner | Delegates | Fault |
|-------|-------|--------|-----------|-------|
| Still frame, median | 2.1 ms | | 0.7 to 1.4 | |
| Still frame, nine in ten | 3.2 ms | | 1.0 to 2.1 | |
| Moving frame, nine in ten | 7.5 ms | | 1.2 to 1.3 | budget |
| Moving frame, median | 3 ms | | 1.3 to 2.0 | |
| Hover pick | 2.6 ms | 0.1 | 0.2 to 1.7 | 7.1 |
| Anchor lookup | 15 µs | 5.0 | 3.0 to 10.0 | 280 |
| Outline and its pulse, worst kind | 2.5 ms | 0.38 | 0.28 to 1.66 | 3.2, budget |
| Moving grid, nine in ten | 40 ms | | 6.2 to 6.9 | budget |
| Moving grid, median | 26 ms | 4.3 | 5.4 to 17.1 | 26.1, budget |
| CPU emit, median | 2 ms | 0.3 | 0.3 to 1.3 | 6.3 |
| Edit past the timeline capacity, at 5,038 | 9.6 ms | 1.7 | 1.7 to 6.4 | |
| Frame after an edit, at 5,038 | 31 ms | | 8.4 to 20.2 | |
| Hover pick, at 5,038 | 7.2 ms | 1.9 | 1.2 to 4.8 | |
| Page opened, to the end of its first frame | 4,000 ms | | 656 to 695 | budget |
| Largest demo loaded, slowest of 3 | 890 ms | | 144 to 156 | budget |

The outline fault read 3.2 ms against 1.2 ms repaired, both with each path shaped twice, so it
costs 2.7 times the repair. The repair alone read 0.28 to 1.66 ms across delegates, a spread of
almost 6 times. So the fault reads inside the spread of unchanged code, and its bound is a budget.
The moving grid fault reads over its bound by 0.1 ms only, inside the spread of unchanged code, so
its bound is a budget too.

**Four bounds are 5.7 times their slowest reading, and are budgets.** They are the two at nine
frames in ten that move, the page opened and the largest demo loaded. Their readings are from 20
runs on one fast delegate with nothing else running, on 2026-12-28. That delegate reads the median
of the moving grid at 4.1 to 4.5 ms, and the slowest one read 17.1, which is 3.8 times. So each
bound takes that factor beside the 1.5. The cost: a slowdown under 5.7 times passes there.

**A fault that reads close to its speed bound is pinned by a count too.** A count reads the same on
every machine, and load never moves it. The outline suite counts the points that each outline reads
out of the algebra (Selection and outlines). `driveGround` counts the lines that the records of the
lattice lie on (Geometry and drawing). `driveOutlineShapedOnce` counts the paths that the overlay
shapes for each outline it draws (Outline pulse). The page counts the calls and the copies of each
span in its engine (Counts of the machine).

Each bound stays at 1.5 times beside its count, so a slowdown that no count names still fails.
Rejected: bounds at 3 times beside the counts, which pass such a slowdown.

The slowest delegate reads 1.7 to 4.3 times the runner, by a factor that changes with the check. The
hover pick reads 17 times, because its runner reading is one 100 µs tick of the clock of the page. A
regression that stays under a bound on the runner shows first on a delegate, which runs the gate
before every push. Rejected: bounds scaled by a reference workload timed in the same run. The checks
scale unlike each other between machines, so no one reference normalises them all.

**A pin that times a call too short to time alone takes the median of batches, a frame apart.** The
clock of the page ticks in steps of 100 µs, so a call of a few microseconds is timed in hundreds.
One mean of 400 anchor lookups read 5.75 to 32 µs on one fresh page, and the first was dearest.
After an untimed batch, the median of 15 batches of 200 read 6.0 to 7.0 µs in 12 trials. A
collection or a preemption then spoils one batch, not the figure. The outline takes the median of 9
batches of 5 pairs.

**Sustained load moves a median too.** On 2026-09-30, with three of four cores kept busy, 10 runs of
the measured page read the anchor at 7.0 to 14.5 µs. Each check but the outline stayed inside its
bound. Ten such runs on 2026-10-04, with each path shaped once, read the outline at 0.34 to 0.78
ms, inside its bound. The gate runs projects one at a time, so no gate run puts that load beside the
drive. A delegate that shares its cores with other tenants can still.

**The rendering step of the browser runs on real frames, so each simulated frame waits for one.**
Resize, scroll, media-query and resize-observer events fire in that step, whatever the clock says.
Without the wait, a viewport change reached the page at any point of the frames after it. The sweep
of the chip row read its toggles in the row at 394 px on one run, and in the menu on the next.
`runSpan` lets one real rendering step run before each simulated frame. What the last action or
frame set off then reaches the page first, in the same order on every machine.

**A touch is waited on until the page holds the fingers where the harness put them.** The protocol
answers before the page sees a touch move, which the browser holds for its next real frame. Without
the wait, the same pinch zoomed to 8.41 in four fresh pages and 7.62 in the fifth. `touchAt` asks
where the page holds each finger, and time moves only when the answer matches. It compares places,
not counts, as two fingers put down together arrive as two starts. Playwright's mouse waits already.

**A move inside the touch slop of the browser never arrives, so that wait ends after three real
rendering steps.** A move of 3, 8 or 14 px from where the finger went down was dropped, and one of
16 or 30 px arrived. Every move past the slop reached the page at the simulated moment it was sent,
in 3 runs of 3. The pinch then read 7.62 in 15 fresh pages of 15, 5 of them with three cores busy.

**Every window that the curve checks feed is drawn from a seeded generator**, Mulberry32 from
`SEED_WINDOW`. The reach of the curve and the extent of the axis are then the same on every run.

*Checked.* Verified by a run, 2026-09-30: two drives side by side on one delegate print the same
lines for the simulated page. Each loads the other, and the lines agree in every figure. Without the
rendering step, the touch wait and the seed, two runs of the same code differ in their figures, and
their verdicts agree.

## Frames of a simulated page

**The clock of a simulated page starts at 0 on each machine.** One call stops it, `pauseAt`, which
installs it too. Playwright starts a page at the real milliseconds that pass between two of its
calls. With two calls, a page started at 1 ms here. It started at 42 ms where the second call came
40 ms later (2027-01-01, Playwright 1.66.1). Each animation frame of the page then falls beside
other acts of a check.

**A simulated frame waits for one frame of the browser, which comes as soon as the last one is
done.** The browser of the simulated pages starts with `--disable-frame-rate-limit`. At its usual
rate each frame takes 16.7 ms, whatever it draws. Two more things hold a frame back:

- The browser ends a frame in which nothing changed only when the next one is due. So `runSpan`
  clears one clear pixel again in each frame. An asked frame then takes 0.2 ms on a bare page, and
  17 ms without it.
- `clock.runFor` of Playwright asks the browser twice for each frame, and has it keep one more
  script each time. So `runSpan` moves the same clock from inside the page, in one call for a span.

Pages on the real clock run in a second browser, paced as the browser of a reader is. Rejected:
`--run-all-compositor-stages-before-draw`, which ends such a frame too. With both flags, the browser
spins through frames and never codes the PNG that the page saves. Cost: the clock inside the page
carries a name of Playwright, `__pwClock`, and `runSpan` fails by name where it is missing.


## Order of the drive

**Only checks that read the real clock run alone, and all others share the machine.** `drive` starts
one pool, as many programs at once as the machine has cores. It holds two parts of the page's
checks, each walk of both front-ends, and each scripted run of the window. None of them reads a time
that load can move, so their verdicts stay. The part `timed` of `tools/drive/main.ts` comes last,
with nothing beside it.

**The pool starts its longest programs first.** The part `simulated` takes longest, and the run over
the list of a full scene comes next. Cost: each part of the page launches browsers of its own.

Measured on 2027-01-01 on 4 cores and software GL, one run each, with warm builds. The whole drive
takes 5 min 35 s. Before that day, the comparison alone took 6 min 30 s or more. Rejected: two
halves of `simulated`, since each check there stands on the scene that those before it left.


## Counts of the machine

**The page counts the work of its outline and of its moving lattice, in its engine with the
optimiser off.** A check of cost gates on counts, and time is its budget (Article VII.10).
`counted.ts` opens the built page in a browser of its own, under `--js-flags=--no-opt --no-maglev
--no-sparkplug`. V8 then runs its interpreter alone, so no tier inlines a function and stops its
count (VII.11). The precise coverage of V8, over the DevTools protocol, gives the calls of each
function. A page counts no instruction and no byte that it reads, so it counts calls, copies and the
bytes it uploads.

**Each count is of one span of work alone, on a paused clock.** The page runs on the simulated
clock, so no frame or timer runs between the reset of the counters and their read. One pass that is
not counted comes first, because the first call does work that no later call repeats. The span of
the outline shapes one outline and its pulse for each of the 5 objects of the opening scene. The
span of the lattice builds each of 9 frames twice, with the lattice and without it, as
`drivePinGrid` turns the camera at 300. The lattice adds the difference of the two builds, and its
bytes are the records that the frame hands to the upload.

**The counted build is named, and the check refuses a baseline from another build.** The baseline
names Chromium 161.0.8219.4, which Playwright 1.66.1 pins, its engine flags, and the Nim release of
the nimble file. A run on another build fails, and names its build. The counted build is not the
shipped one, which runs the optimiser. So a count is evidence for the interpreter alone (IX.6). Each
count reads the same on Chromium 153.0.8010.12, in runs of 2026-12-24.

**The band of each count is zero.** The counted code calls nothing that selects its code by
processor, and every input is held, the clock among them. Three runs in fresh browsers on 2026-12-18
read each count the same. A count under its baseline passes, and the baseline is then counted again.

**A static count stands beside each count of the machine, because it names the line.** The check of
the outline reports the copy sites in the functions that its span reaches: 33 sites in 82 functions.
The check of the lattice reports those that only the lattice reaches: 6 sites in 19 functions.

**Tallier's stages add 10 calls to a moving frame of 337,000.** A stopped stage makes two calls,
`enter` and `leave`, and the grid runs five stages. The bracket before them read one variable. The
baselines of the lattice and of a still frame are counted at `ec7c4d06`.

**The baselines of the outline are counted at `c10ed30c`, which writes the outline in place.** The
other counts are taken at the pin `681633c`. The repair and the fault of the outline were read
before it was written in place, when its baselines were 15,888 copies and 48,649 calls. Unmeasured:
the fault against the new baselines, expected over them as its stand-in only adds work.

| Count | Baseline | Repair, 2026-10-22 | With its fault, 2026-10-22 |
|-------|----------|--------------------|----------------------------|
| Copies of an outline and its pulse, over 5 objects | 6,120 | 15,883 | 16,523 |
| Calls of an outline and its pulse, over 5 objects | 30,291 | 48,642 | 79,810 |
| Calls that the lattice adds to 9 moving frames | 3,032,192 | 4,817,506 | 8,893,698 |
| Bytes that the lattice adds to those frames | 219,136 | 219,136 | 219,136 |

**Each fault is stood in for by hand, and its count reads over its repair.** Neither fault was
repaired in this repository, so no commit holds it. The stand-in of the outline sums each sample of
the loop of a plane in the algebra, as the reference of the outline suite does. The stand-in of the
lattice sums four points along each line and takes the distance of each, and adds no record. So its
records stay one for each line, and only the count of calls reads that fault.

**The bound on the ruled planes costs 4 calls for each frame**, beside a plain walk of the picks. A
number of a line in floats saves 2. So the baseline of the lattice stands 18 calls over the one
before them. Verified by a count of the page with each change alone, 2026-12-28.

**Time does not read the fault of the lattice.** With its stand-in, the moving grid read 15.4 to
18.9 ms in 5 runs, under the budget of 26 ms. Without it, the grid read 8.4 to 10.8 ms.

**A whole frame is counted too, as a net for work that no span names.** A page of its own picks a
point, then the plane, and counts frame 3 after each pick, while the camera still eases. These nets
and the copies of the lattice pin no named fault, but the work that a change adds.

**A picked frame moves the scale bar too, as each frame of the window does.** That is 54 calls and 3
copies on the frame of the point. The frame of the plane also writes a new label, so there it is 399
calls and 19 copies. Rejected: the length read off the extent of the overlay, which took 525 calls
and 78 copies on the frame of the point. Verified by a count of each function on both pages,
2026-12-25.

**A move of the library or the compiler pin is counted at both pins, and each count that grows is
traced to its cause.** The baselines are counted at the pin, so a count that grows on a move fails
the drive. The generic `+` of the library copies at each call, and its fix belongs there
(Dependencies and vendoring, II.8). Verified by `counted.ts` in a scratch copy of the library,
2026-10-22: a `+` that adds the packed slots in order copies nothing more.

*Checked.* Verified by driven check: `counted.ts` reads each count at or under its baseline, on the
build its baseline names. Verified by runs, 2026-10-22: each stand-in read over its repair as the
table gives, and no count of the other span moved. Verified by a break on purpose, 2026-12-18, with
no slide where the eye stands still. Each check of a still frame failed, 185 calls against 190.
Assumed: each fault still reads over its baseline, as each stand-in only adds work.

Verified by a break on purpose, 2026-12-18, with the extent derived in each hover step. Each check
of a drag failed, 220 calls against 190, with 13 functions apart.

## Costs of the probes

**`tests/probes.nim` does once what a person waits on the visualiser for, so `koch check-costs`
holds its cost** (`curator/overseer/PROVENANCE.md`, Costs of probes). The check counts the
instructions of each probe on the branch and on `main`, and fails where one rises (Article VII.14).

| Probe | What the person waits for | Scene | Instructions |
|-------|---------------------------|-------|--------------|
| `drawWhole` | One frame with nothing picked | Largest demo, 5,038 objects | 4.75 million |
| `hoverSol` | The object under the pointer, at Sol | Largest demo | 2.09 million |
| `joinObjects` | A join of two points, with its step to undo | Largest demo | 12,286 |
| `undoJoin` | That step back, with every object picked | Largest demo | 0.66 million |
| `openDemo` | The demo, from the press of its button | Default demo, 360 objects | 2.30 million |
| `searchObjects` | The rows of the list after one letter | Default demo | 0.69 million |
| `drawPicked` | The first frame after a pick of every object | Default demo | 1.92 million |
| `drawEasing` | A frame on the camera's way to a picked plane | Default demo | 0.58 million |

Counted by `koch count-costs`, one run on gcc 13.3, 2026-12-28.

- **`drawPicked`, `drawEasing` and `undoJoin` are the slow cases.** The first frame after a pick of
  all aims the camera and shapes each outline. The frames after a pick carry the camera on, and lay
  the grid of a picked plane anew. A step back reads each pick against two scenes.
- **No grid stands in `drawPicked`.** The demo holds 25 planes that stand somewhere, and a frame
  rules the last 20 picked. All of those stand too far off to show a line, so `drawEasing` picks the
  plane of Sol alone.
- **The last four run over the default demo.** Over the largest one, `openDemo`, `searchObjects` and
  `drawPicked` took 21, 12 and 16 million instructions, and Guard reads about one million in a
  second. The work for each object is the same. Cost: work that only a larger scene starts stays
  unseen in them.
- **The frame of a probe is a copy of the walk that each front-end makes.** The walk of the window
  needs a graphics driver, and the walk of the page needs the page. So a step that one front-end
  adds stays unseen until the probe makes it too. The header of the file names three small steps
  that it leaves out.
- **A join copies the scene into the timeline, and only the bytes show it.** The library of C copies
  those 1.25 MB, and Guard counts its instructions nowhere. The check holds the bytes too.
- **No probe counts a layout, an upload, a text or a file.** The first three need a window or a
  page, and a probe reads no path. `counted.ts` counts the page itself (Counts of the machine).
- Each probe that leaves no trace of its work ends the run with a failure. Verified by breaks on
  purpose, 2026-12-28: each of the eight probes with its work left out ends so.

*Checked.* Verified by two runs of `koch count-costs`, 2026-12-28, which read each count the same.
Verified by a break on purpose, on the same day: a frame that places each object twice. `drawWhole`
rose to 7.25 million instructions and `drawPicked` to 2.15 million, and `drawEasing` came after it.
No count of another probe moved.

## Browser front-end

**The page is one self-contained file.** It opens from `file://`, or from an artefact host that
reaches no font host and no script host. So every font face is inlined as base64, and
`tools/build.nim web` concatenates every script into `pages/shell.html` at its `@SCRIPT@` token.
`pages/shell.html` stays whole markup, rather than ends mid-`<script>`, because a committed page
that cannot parse alone is a page that no checker can read. The page declares its own doctype,
charset and viewport, because a copy opened from file has nothing else to declare them. Without them
that copy rendered in quirks mode, and decoded its text as Windows-1252.

**The page draws through WebGL2 where the browser offers it, and through WebGL1 where it does not.**
WebGL2 makes per-fragment depth and instancing core, where WebGL1 offers them as extensions. The
Architect's phone offered WebGL1 without `EXT_frag_depth`, and WebGL2 with `gl_FragDepth`
(repository issue 743). So on WebGL1 that phone kept linear depth, and the fault of the far field
with it. The page asks for `webgl2` first, and falls back to `webgl`, so a browser without WebGL2
still draws. The Architect ruled this order, D8 a, 2026-10-25.

The page compiles each shader in the dialect of the context that it got (Shader sources).

Verified by driven check: `driveContextPaths` draws the opening scene through WebGL2, through
WebGL1, and through WebGL1 without `EXT_frag_depth`. A stand-in browser refuses what each path
lacks, on a page of its own. Once the picture stands still, WebGL2 and WebGL1 with the extension
draw it the same to the pixel, and WebGL1 without it draws its own. Verified by a break on purpose:
on `main`, which asks for WebGL1 alone, the first fails. **Unverified**: the Architect's phone.

**Scripts share one global scope, rather than import each other.** TypeScript 7 removed `outFile`,
so the compiler does not bundle, and the page cannot resolve ES imports without a server. Files
carry no top-level `import` or `export`. `SCRIPTS` in `tools/build.nim` is the order they
concatenate in, which is load-bearing, because `const` is not hoisted. Rejected: a bundler, which is
a second toolchain for one concatenation this build already does.

**Article II.9 is the boundary that matters.** `src/browser/bridge.nim` computes every join, meet,
pick, drag and camera move, compiled from the same modules that the desktop draws through.
TypeScript owns WebGL, DOM and pointer events alone. Each script argues for itself in its header, on
the phrase `not Nim because`, which `justification.nim` demands of a gated kind.

**The declarations of the bridge are derived, and never kept beside it.** `tools/declarations.nim`
reads the `{.exportc.}` signatures of the bridge, and `tools/build.nim declare` writes them to
`build/bridge.d.ts`. Each parameter is required there, since Nim fills in a default for a Nim caller
alone. `types` is `declare` and both type-checker configurations, and `web` and `drive` both call
it. Verified by a break on purpose: to rename `nimSceneHandles` alone fails `types`.

**A parameter with a literal default takes its type from the literal**, as `is_tally_skipped =
false` shows, because such a parameter states no type (Article X.12). A parameter that the reading
cannot type leaves no declaration, so each call to that export fails `types`. A declaration one
parameter short would let the page leave that argument out, and pass `undefined`. Verified by
`suites.nim`: every parameter reaches its declaration, one whose literal fixes its type included.

**Type-checking runs under `strict`, `noUncheckedIndexedAccess` and `exactOptionalPropertyTypes`**,
as CONTRIBUTOR.md requires, so indexing reports absence. The flat buffers of the bridge are read
through `flatAt` and `pointAt`, and every walk is bounded by the count of its buffer. `elementById`
fails loudly for markup this build ships, and `elementIfPresent` reports an optional one absent.

**Node dependencies are pinned, and their checkout is not committed.** `package.json` and
`package-lock.json` are committed, and `node_modules/` is ignored. `typescript` 7.1.2 and
`@playwright/test` 1.66.1 are Microsoft's, both Apache-2.0. `@types/node` 22.20.8 is
DefinitelyTyped's, MIT, and it types the Node surface that `tools/build.nim` and the harness reach.
Each licence is read off the package.

**System packages are declared as data in the build script.** `PACKAGES_SYSTEM` in `tools/build.nim`
pairs each package with what it is for, and `system` prints those names for the caller to install
(repository issue 60). No package version is pinned or invented.

**The chip row floats over the canvas, and its width budget is measured.** Six controls ride the
flex row, so where it stops fitting, the controls inside it give. Each of two breakpoints is swept a
pixel at a time. Below **497 px** the brand draws `NameChipDrawer` in place of its name, at 123 px
wide at 497, and 34 at 496.

Below **408 px** `.toggles` moves into the menu popover, under its own `show` heading, since the row
takes 407.4 px and would wrap. The core holds that width (`look.WIDTH_VIEW_SWITCHES`), and the
window reads it too. It is moved rather than copied, because a second pair of buttons is a second
`on` state to keep in step with the scene.

`#top-menu-show[hidden]` spells out `display: none`, because an author `display` beats the
user-agent rule for the attribute.

**The heading of a section holds its place while the list of that section scrolls under it.** That
is `position: sticky; top: 0` against `.drawer-scroll`. The clearance that the floating row needs
sits on `.drawer`, outside what scrolls, because the padding of its own scroller insets a sticky
offset. The heading wears the pill of the chip row at rest and pinned alike, so a list moving and a
list still show one heading. That pill has the same radius, the same 1 px `--border`, and the box
that `.object-row.selected` uses. The desktop bar is filled throughout.

The fill of the heading is **opaque but for two thousandths**, because a heading asked to hide rows
cannot be seen through. What passes under it moves a tone by half a level at most. It is the ground
of the drawer, 88 parts of `rgb(22 27 34)` to 12 of `--bg` (`--surface-band`). `gl.ts` writes `--bg`
at runtime from the clear colour, since a named tone drifts.

Rejected: a band only while pinned, watched through a sentinel and an `IntersectionObserver`.
Rejected: a shadow, which made pinning read as floating. Rejected: a rule under a section, which
stood as a residual line over the next pill at rest.

The box is **square**, with `.section-header::before` drawing the pill over it. A radius clips the
fill it rounds, and leaves four corners bare for rows. The box takes `border: 0`, or the border of
the button stands. Rejected: a backing inside the box, because `position: sticky` opens a stacking
context whatever its `z-index`, so a negative child paints over its own border.

**Only the rows near the viewport exist.** The list is a window over its keys. Two spacers stand in
for the rows above and below, at the heights those rows measured, or 61 px until they have. The
window covers the height of the scroller, plus one screen either side.

A scroll marks the window stale, and the frame loop settles it after the writes of the tick. So the
cost lands in the `ui` phase, and the layout that its reads force serves the tick too. A refresh
renders at once, so a caller that changed the scene finds its row standing before the call returns.
Keys are rebuilt only when the revision of the scene, its count, or the composing row moves. A
refresh on selection alone then keeps five thousand keys as they stand.

**A row that changed itself says what it draws now** (`signatures_row`). A press of `hide` turns the
row over in place, with no rebuild. Without that, undo asked for the row of before, which the page
took for the one that stood. So the row kept its old look. The state `hide-undone` holds it.

A `ResizeObserver` reads heights, and never inside the scroll path, which also catches a row that
changes size without a rebuild. Cost: a row that leaves the window is built again on its return, at
about 0.15 ms each. A row above the viewport is an estimate until it is scrolled to, which the
scroll anchoring of the browser absorbs. The spacers are `overflow-anchor: none`, so the anchor is
always a row. A jump to an estimated offset, with nothing but a spacer in view, adjusts nothing.

The window opens in 3 ms with 27 rows, and the page then carries about 750 elements, 250 of them in
the list. To scroll it at 300 px a frame builds about five rows a frame, for 0.8 ms of the `ui`
phase. The frame moves from 59 to 62 ms. Rejected: a time-sliced build of every row, which at 5,038
objects is 2,862 ms across 33 frames of 80 ms, with 45,813 elements standing after. Rejected:
`content-visibility: auto` over every row, which skips their layout and not their building.

**The chrome over the scene is partly transparent, with no blur, by instruction of the Architect.**
The brand and toggle pills, the help button and the drawer each fill with `--surface`, which is
`rgba(22, 27, 34, 0.88)`. Detail of the scene behind a surface then shows at 12% of its contrast.
The headings and the search row of the drawer are 99.8% opaque, and mix the same tone at the same
weight over `--bg`. The toggle segment of the desktop takes the same tone and alpha. Rejected: 0.82,
or any larger step, because the Architect asked for a fill a tiny bit more opaque than 0.82.

Rejected: a backdrop blur, which at 5,038 objects with the drawer open added one frame of the
display. Paced to the display, a frame took 50.0 ms with it and 33.3 ms without it, in each of four
rounds. That was Chromium with SwiftShader in the Claude Code cloud container, on 2026-10-04.

Verified by driven check: `driveSurfacesFilled` finds no backdrop filter on any rule or element, and
each surface computes alpha 0.88. It reads each opaque band over white, where one percent of weight
moves red by two levels. Each band must match the drawer's fill there, within half a level. Verified
by a break on purpose, 2026-10-05: a band at 87% fails, and so does a blur on `.toggles`.

Verified by eye in Chrome for Testing 153 with SwiftShader, 2026-10-05. The pictures show the drawer
over the largest demo and the opening scene, each at 0.82, 0.88 and 0.92. At 0.88 the lines of the
demo show faintly through the drawer, and every row stays legible. Nothing stands behind the pills
of the opening scene, so there 0.82 and 0.88 look the same. To take the pictures again, run `nim r
tools/build.nim web`, and open `build/pga_visualiser.html` at 1200 by 900 px. Then load the largest
demo from the menu, and open the drawer.

**A comment may not quote a closing block-comment delimiter.** A comment that does ends itself on
the spot, and the prose after it parses as CSS. That can swallow 141 of the 150 rules of the page,
with the page still drawing. Delimiters are named rather than quoted.

**The drawing buffer stays inside the viewport limit of the GL.** The GL clamps a viewport to
`MAX_VIEWPORT_DIMS`, and a browser can keep a buffer wider than that, as one Firefox does. The scene
then fills the viewport alone, and draws narrower than its canvas, with a bare band at the right
(repository issue 725). So `ratioPixel` lowers the device pixel ratio, after its cap of 2.5, until
the buffer fits that limit on both axes. One ratio serves both axes, so each pixel stays square, and
the least diameter of a point follows it. Rejected: a viewport set from `drawingBufferWidth`, which
the GL clamps the same way.

Verified by a probe in the Architect's Firefox 152 on Windows, 2026-10-25. At a pixel ratio of 2, a
canvas 2,472 px wide kept a buffer of 4,944 by 4,092 under a limit of 4,096. The field filled 4,096
columns, 0.83 of the width, and left the rest bare. In a second reading, the canvas was 2,816 px
wide, and the field stopped at 0.73. That Firefox reads back the viewport as asked, so only the
picture shows the clamp. Rejected: a cap at `MAX_RENDERBUFFER_SIZE` too, which it reports as 2,048
while it draws a buffer of 4,944.

Verified by driven check: `driveBufferCovered` stands in a viewport limit of 3,300 below a buffer of
4,000 by 1,750. The page then asks 3,300 by 1,444, and its viewport covers all of it. Verified by a
break on purpose: without the lowered ratio, the viewport covers 3,300 of 4,000 columns. Chromium
with SwiftShader cuts a buffer asked at 10,000 to 8,192, its viewport limit, so it shows no band
unaided. **Unverified**: the page with this fix, in that Firefox.

*Checked.* Verified by a cold run. `clean` removes `build`, `binaries` and `nimcache`. Then `drive`
fetches every font face, builds both front-ends, and drives them with no step run by hand, as the
runner does. A second run fetches nothing.

Verified by type-checker: every script is clean under the three flags above, with no `any` and no
non-null assertion. Verified by driven check: `driveTypeRoles`, `driveTypeDrawn` and
`driveTypeLigatures`.

## Claude host

**On the Claude host, a file saves through the host's own save.** The claude.ai viewer never lets
frame code download directly, and offers `claude.use("downloads")` instead. `deliverFile` tries it
first where the host answered at load, and the reader confirms the file. A reader's "no", or a
prompt already open, ends the save, and any other refusal falls through to the page's own routes.

**A scene goes to the host as `scene.zip`, which holds `scene.pgascene` unchanged and stored.** The
host saves only the extensions on its list, and `.pgascene` is not one. Loading opens the first
entry of a zip that ends `.pgascene` or `.rgascene`, stored or deflated. Rejected: a JSON scene, a
second format to read.

Verified by driven check against a stand-in host: a scene saves as a zip and loads back, and a PNG
saves as itself. A declined save offers no link. Verified by `unzip -t`: the zip is sound.
**Untested**: the real host. **Unverified**: no human has driven this page.

**A path above the name leads to the page of the repository, and to that of the domain.** It reads
`Delegations › Ronri`, and each name is a link. Each published page has such a path above its
heading (`GUIDE.md`, How to build home pages). The heading of this one is the chip that opens the
drawer. The path fills the margin of 14 pixels over the row of chips, so no control moves for it.

- The window has it too, and asks the system for its browser (`SDL_OpenURL`). Where the system
  refuses the address, a message says so. On Linux, that is only where `xdg-open` is absent: SDL
  starts it and never reads how it ended.
- On the page, a copy opened from a file takes a tab of its own for each link, so it keeps its
  scene. The host opens a link outside the page, and refuses a tab that a page opens itself. So each
  is a plain link there.
- Space presses a button and no link in a browser, so the window opens nothing on it either.
- `koch name-pages` prints the line. `shell.html` spells it out, the window takes its parts from
  `wording.nim`, and the suite holds both equal.
- Rejected: a row of its own, which moves each control of both front-ends down.
- Rejected: a path on the page alone, since the two front-ends are one product.
- Cost: the link is 14 pixels tall. A press just under it opens the drawer instead.

*Checked.* Verified by `--drive-touch`, which taps the link and presses the keys, and reads that the
page is asked for. A run that nobody attends opens no browser. Verified by `drivePathFollowed` on
the page, and by `drivePathHosted` on a page with a stand-in of the host. Verified on 2026-12-28 by
a click of `xdotool` in a window on Linux, where a stand-in for `xdg-open` got the address.
**Untested**: the browser of Windows, and the link inside the viewer of claude.ai.

**The page takes no style from a host, and states what it wants instead.** The host puts a page that
it publishes into the body of a document of its own. That document opens with a style sheet, whose
text is 14 pixels. The rules of the page come later and win, but a property that the page leaves
unsaid falls to the host. So the root and the body of the page drop each property first
(`all: initial`), then state their own.

**The base text is 16 pixels.** A line of small letters still takes its height from that size. Under
the 14 pixels of the host, the fields of the editor stand closer together than in the window. The
default size that a reader sets in the browser moves them too, so the page takes neither.

- Rejected: a page published without the style sheet of the host. It repairs one copy, and no other
  host.
- Rejected: a list of the properties that a host can set. It holds only those that somebody named.
- Cost: a reader who raises the default size of the browser gains no taller lines. No letter that
  shows follows that size, since each states its own.
- Cost: a rule of a host with a stronger selector, or with `!important`, still wins.
- Open: a minimum text size that a reader sets in the browser still moves the rows, as most labels
  are smaller than 12 pixels. A phone that scales text can do the same, and nobody tried one.

Verified by driven check: `driveHostStyled` puts two style sheets above that of the page, at 1200
and at 390 pixels wide. One is that of the Claude host, as it stood on 2026-12-26, with another font
family. The other sets on the root and the body what no page here wants. The check opens each of
four states, and proves that it stands open. Then it reads the box of each element, and each
property that the sheet sets, with the sheet and without. Nothing moves and nothing changes.

Verified by a break on purpose, on 2026-12-26, each on a page of its own build:

- a page with no `all: initial` fails under the second sheet;
- a page that leaves the size of its base text unsaid fails under both, and 182 of 730 elements move
  in the editor;
- a page whose rule names `html` in place of `:root` fails under the second sheet;
- buttons that open no state fail the check at once.

Verified in pictures of the editor, in headless Chromium at 1280 by 800 and a pixel ratio of 2, on
2026-12-26. Under the sheet of the host, and under a default size of 20 pixels, the page equals the
plain one in each pixel. **Assumed**: the host keeps that style sheet, since nothing here reads it
again.

**On the Claude host, a layer over the view takes its input, and the canvas takes none.** The
runtime of the host samples each canvas that a drag starts on. It finds each canvas under the press
through `document.elementsFromPoint`. At the first move, and 100 ms after the release, it draws the
canvas into a canvas of 512 by 512. Then it reads the pixels back, and that read waits until the GPU
ends all of its queued work.

Measured on 2026-12-21 in a system trace of the Architect's phone, and read in the script
`_runtime/_transforms.js` of the host. There, the two reads of one drag took 10.4 and 13.0 ms, and
each held its frame to 25 ms (Diagnostics). In Chromium 153, `elementsFromPoint` skips an element
whose pointer events are off, so the host finds no canvas under the layer. The Architect ruled the
layer, and that it stands on the host alone, in D2 a of repository issue 1562, 2026-12-22.

**A press on the view leaves the keyboard to nobody, on the canvas and on the layer alike.** The
view answers its keys then, so a held key stays held (Travel of the keyboard). The handler
cancels the `mousedown`, focuses the canvas and lets go of it. So Tab sets out from the view, and no
ring shows. Rejected: a canvas that keeps the focus, which a browser rings at the first key after a
press.

**The layer exists only where `window.claude` exists.** The host defines it before any script of
the page runs, and a copy opened from a file has none (`claude.d.ts`, runtime contract 0.2.58).
`HOST_CLAUDE` reads it once, for the layer and for the save. Off the host no sampler runs, so the
canvas stays its own input. Rejected: a layer on every copy of the page, which the ruling refused.

- Cost: one file serves both, so the page tests the host once at load (Article IV.8).
- Cost: the host keeps no sample of the canvas, and what it does with its samples is unknown. Its
  sampler also listens for `afterprint`, so a printed page may lose the canvas. That is unverified.
- Cost: a press on the layer starts no text selection, and clears none elsewhere on the page.
- Cost: a screen reader that explores by touch may land on the layer, which has no name. That is
  inferred, and no check covers it.
- Cost: each chart canvas of Diagnostics keeps its pointer events, for its tooltip. So the host
  still samples a drag that starts on one.

Verified by driven check: `driveHosted` drives again the input checks that `driveInput` names, and
the checks of mouse pick, hover and menu. It drives them on a page with a stand-in of
`window.claude`. There, a stand-in of the lookup of the host counts the canvases under each press.
No press found a canvas, and each of those checks passed. On the plain page, each press found
the canvas, and the page holds no layer. On the host, a click or a tap focused the canvas with no
ring, from no focus and from a text field.

Measured on 2026-12-22: 53 presses on the host and 51 on the plain page, and the pass adds 56 s
to `drive`.

Verified by a break on purpose, on 2026-12-22, each on a page of its own build. A layer on every
copy fails the check of the plain page. No layer on the host fails the check of the host, and so
does a layer over a canvas that keeps its pointer events. A layer that does not pass focus on fails
each check of focus.

Measured on 2026-12-22, on the Architect's phone, through the panel. The slowest of 2,040 frames
took 20.3 ms, and the end of a drag fell among them. The page took 3.4 ms of that frame. Two doubts
remain: the panel shows no version, and a drag outside the view touches no canvas. Expected, 95%:
the layer ends the late frames of a drag on that phone.

## Font faces

**`drive` fetches font faces, and `web` refuses without them**, because a caller who reaches for
`web` directly is building, rather than being given.

**Font faces come from the store of the repository, and which font faces is this project's.** `koch
fetch-assets` holds any file fetched at build time: the names, the digests and the fetch, in
`curator/overseer/src/assets.nim`. The `assets` subcommand of this project copies the font faces of
both front-ends out of it (repository issues 116 and 124). It writes `build/fonts/store.list`, one
line for each font face, naming the store entry it was copied from. `web` compares its input against
that entry before it embeds. Verified by a break of it, twice: `store.list` moved away, and one byte
appended to a copied font face.

The page takes Commit Mono as the Latin `woff2` of `@fontsource`. It takes Noto Sans at 400 and 600,
Noto Sans Math, Noto Sans Symbols 2 and Noto Serif, as TrueType from their own releases. The desktop
takes its own list, `FONT_FACES_DESKTOP`, and the two lists share files. `stb_truetype` reads no
`woff2`, so `assets` unpacks that of Commit Mono into `otf` (`woff2.nim`). Rejected: the `otf` that
its author publishes, which is of another version, and whose figure 1 has another shape. All are
under the SIL Open Font License 1.1.

**Three font faces, three roles, and nothing else picks between them.** The standard of the
Architect is Noto Serif for titles, Noto Sans for body, and Commit Mono for code and monospace. The
page draws them through `--serif`, `--sans` and `--mono`, and the desktop through `guiHeader` and
`guiMonoPush` with `guiMonoPop`. The figures of the diagnostics are data, so both draw them in the
mono role. Material 3 puts text inside components in the label role, so the help tab strip and the
toggle chips stay sans. The serif takes the headings that name a section, and the name of the
application itself.

**Commit Mono splits its ligatures across two switches, and the page needs both.** The distributed
`woff2` carries `calt`, which browsers apply unasked, and which most ligatures ride on. The opt-in
sets are `ss01` to `ss05`, which the arrows and comparisons come from. So the stylesheet says
`font-variant-ligatures: common-ligatures contextual`, because a reset that writes `none` takes
`calt` with it. It says `font-feature-settings: "ss01" 1, "ss02" 1` to ask for what is never on.

No combination moves a column. Noto Sans Math publishes an `ss01` that the mono stack falls through
to, and the operators render the same either way.

**Each Noto font face of the page ships whole** (Article X.8, as the Architect ruled it on
2026-10-03). A Latin subset leaves each character past its range to a font face of the viewer's
system. `ˍ` and `˷` of the notation are two (repository issue 411). The cost is weight: the built
page is 7,830,702 bytes, against 4,271,072 with the subsets, measured by `ls -l` on 2026-10-03.
Rejected: a Noto Sans subset cut for the two accents, which no store row hosts without a release.

**The maths and symbol font faces each take a family of their own, after the text font faces in
every stack.** Within one family, the font faces that declare one weight form a set. The engine
picks one set for the weight asked, and asks only its font faces. The order of a stack is then the
precedence, as merge order is in the desktop atlas. Rejected: those font faces under "Noto Sans UI",
whose set at 400 to 600 wins both weights from the text font faces. Liberation Sans then draws 1,156
glyphs of the open drawer.

Rejected: each of them declared again at 400 and at 600, which embeds each file twice, 1,744,560
bytes more on a page of 7,718,414.

**The maths and symbol font faces are declared over 400 to 600.** Each ships one weight. Declared at
400 alone, they still draw at 600, but the browser synthesises their bold. Such a weight is a font
face that nothing ships (Article X.8). Cost: regular operators beside semibold letters, which the
desktop label also draws.

Verified by a run, 2026-10-23, in the Chromium that Playwright pins, with the range cut to 400.
`CSS.getPlatformFontsForNode` still names Noto Sans Math and Noto Sans Symbols 2 for operators at
600. Those operators carry 39% more ink than under the range. Cost: no check fails on that cut,
since `koch drive` takes the font face at 400 for 600, as the browser does.

**Commit Mono is declared over 400 to 700.** It ships one weight, and so does the desktop atlas.
Mono asked at 600 or 700 then draws its regular glyphs on both front-ends, and never a bold that the
browser synthesises (Article X.8). The collector asks each stack at each weight in play, and the
`<b>` of the drawer brings 700. Verified by a script that is not kept, which runs the verdict of
`curator/audit/src/font_stacks.nim` at `e6c9d9c0` over `written.json`. It reads two findings on
`main` at `9b6c445d`, and none here.

**Each font face is held to its own load status**, by `driveTypeRoles`, because
`document.fonts.check` answers true where no font face matches at all. Verified by a run,
2026-10-07, in Chrome for Testing 153: all six font faces load. A read of
`CSS.getPlatformFontsForNode` over every element of the open drawer finds no glyph from a font face
of the system. Noto Sans draws 946 glyphs and its semibold 204.

**Each element is read in the stack that the browser resolves for it, and `koch drive` judges it**
(`CONTRIBUTOR.md`, Pages and assets). `readFontFaces` reads the computed `font-family` and
`font-weight` of each element, and writes its text as one run of `build/font-faces/written.json`.
The value and the placeholder of a field count, and so does the text of `::before` and `::after`.
`koch drive` resolves each run down its stack, against the `cmap` of each font face, and gives the
verdict (`curator/overseer/src/font_stacks.nim`). A finding names the page, the run, and each
codepoint that a font face of the system draws.

**Text that a script writes later is one run for each stack in use, and for each stack that a rule
declares.** `nimCodepointsShown` gives the catalogue, the help, the notation and the units, as
`--drive-font-faces` reads them. The strings of the scripts and the text on the page join them.
There is one such run at each weight that an element resolves to, that a rule declares, and that a
font face declares. Each is named by the element or the rule of its stack, and by its weight, as
`text written later in rule .later-panel at 600`.

**The collector reads the declared stacks through the CSSOM, and the browser resolves each one.** It
walks every rule of every sheet, into `@media`, `@supports`, `@layer`, nested rules and imported
sheets, whether or not the rule matches now. The declarations of each rule go on a probe under a
hidden holder, so the browser itself resolves `var()` and the `font` shorthand. It resolves them
against the document as it stands, and again under the custom properties of each rule that declares
some. It leaves out an `@font-face` rule, which names a font face and not a stack. It leaves out a
family of `inherit` or `unset`, which takes the stack of its parent.

Rejected: `var()` read from the custom properties of the root, which misses a value that a rule
under `@media` declares.

So each stack in use, and each stack that a rule declares, must map every character that the page
can write. That is why every stack names the maths and symbol families after its own font faces. The
cost is that a stack for titles alone must map the operators too. A checkbox and a file field show
no text that the page writes, so they are not a stack in use. Both resolve to Arial, and the button
of a file field shows the words of the browser.

The collector reads each `@font-face` rule through the CSSOM, and writes the bytes of its `data:`
source to a file named by their SHA-256. So `koch drive` reads the bytes that a viewer receives. The
collector loads each font face, and writes each one that the browser refused. Within a family, `koch
drive` picks the set of font faces that declare the weight asked, as the engine does. A family that
the page does not ship ends the search (Article X.8).

Rejected: the three stacks read from the text of the shell, which pass an element that takes a stack
of its own. Rejected: `CSS.getPlatformFontsForNode`, which answers only for text laid out now.

**The control page proves the collector on each run.** `koch drive` writes
`build/font-faces/control.html` before the drive, and the drive reads it with the same collector, as
page `control`. Each of its five numerals stands in one kind of place, and a numeral that the
collector misses is a finding. The control page has no bridge and no script of this project, so its
runs hold only what it shows. A run of the subcommand alone, with no control page, writes the page
alone.

Runs keep ASCII, so a stack whose font faces lack Latin fails. The resolver reads each codepoint
that a run gives.

Cost: a stack that no rule declares counts only where an element resolves to it at the read. Such a
stack is that of a form control, or a family that a script sets. A bare button resolves to Arial,
and a bare text area to monospace. Verified by a run, 2026-10-04, in Chrome for Testing 153: each
button and field that a script builds matches a rule that declares a stack. Verified by a read of
`src/browser` and the shell, the same day: no script sets a family.

*Checked.* Verified by `koch drive` in the gate of this change, in the Chromium that Playwright
pins: no finding, and the control page gives each numeral. Verified by breaks on purpose,
2026-10-23, with the collector alone and the resolver of `koch drive`, on the page as it opens:

- `#button-menu span { font-family: "Commit Mono UI", monospace; }` gives a finding for
  `#button-menu span` drawing U+2630, which the three stacks of the shell pass. It gives 13 more at
  each of 400, 600 and 700, as text written later in that stack;
- `.later-panel { font-family: "Commit Mono UI", monospace; }` matches no element, and gives the
  same 13 at 400, 600 and 700, named `rule .later-panel`, U+2630 among them. A check of the stacks
  in use alone passes it;
- a rule for `.later-panel` sets `font: 600 12px var(--later)` inside `@media (max-width: 10px)`.
  Inside `@media print`, `:root` declares `--later` as the same stack. It gives the same findings;
- a collector that skips `::before` and `::after` gives a finding from the control page, for U+4E09
  in `::before`.

With the maths and symbols under "Noto Sans UI" at 400 to 600, `koch drive` gives 894 findings. They
name the Latin text of each element in the sans stack, as `button#button-add` drawing U+0061. For
Latin in that stack, `CSS.getPlatformFontsForNode` names a font face of the system. Verified by a
run, 2026-10-03: the other page checks pass with the whole font faces.

**The serif ships at 600 alone, because every title is set at 600.** A weight that nothing ships is
a font face that the browser of the reader invents (Article X.8). The check reads pixels, and not
width, which cannot part the two font faces. The heading shot as the page has it, and again with the
interface font face forced onto it, must make two pictures.

**The desktop draws the same three roles.** `NotoSerif-SemiBold` matches the 600 of the page, and
the Commit Mono of the page sets notation. The supplementary ranges are merged into the mono and
interface font faces, because those rows carry wedges. Dear ImGui shapes no text. So the shim joins
`fi` and its like, and applies the three features of Commit Mono that the page asks for (Ink of the
window).

## Desktop front-end

**Three libraries are bound rather than wrapped, and only where they are called.** SDL3 owns the
window, the input and the OpenGL context, libGL owns the driver, and AccessKit owns what a screen
reader asks. All are external concerns that this project exists to look past (Article II.8). So
`sdl3.nim`, `opengl.nim` and `accesskit.nim` of `src/desktop/` declare only the symbols called, each
through the header of the library itself. The library flag sits in the module that needs it, and
never in configuration.

**Mirrored constants are checked against the header's own, by a generated assertion.** The event
kinds, scancodes, modifier masks and window flags of SDL3 are mirrored as Nim constants, so that
`case` can bind them. One table pairs each with the name of the header, and `CHECKS_MIRROR` emits
one C++ `static_assert` for each pair. Verified by a break on purpose: `Scancode.Home` moved by one
fails with `SDL3 binding is stale`. OpenGL enumerants are literals, and are never renumbered.

**Dear ImGui is reached through C entry points, because there is no symbol to bind.** Its interface
is C++ with overloads, default arguments and namespaces, and the `cpp` backend of Nim imports none
of the three. So `src/desktop/gui_shim.cpp` flattens the slice that this visualiser calls into plain
C, and `src/desktop/gui.nim` binds that, as a facade that declares exactly the entries used. Cost:
to add an entry touches two files. The kind is registered *gated* (repository issue 26), so
`justification.nim` demands that its header carry `not Nim because`.

**Dear ImGui is compiled in rather than linked, and pinned by commit.** That is
`fd13a1e8923a0a7077b404fc36fd063b25a0c0b5` of the `docking` branch of `ocornut/imgui`, MIT licence,
cloned into `dependencies/imgui` and never committed. A compiler flag sets `IMGUI_USE_WCHAR32`,
because the notation carries bold operands past a 16-bit `ImWchar`. An edit to `imconfig.h` would
not survive a reclone. `checkImgui` reads the `HEAD` of the checkout, and refuses by name.

**Neither SDL3 nor Dear ImGui arrives as a package, so `desktop` fetches both at their pins.**
Ubuntu 24.04 carries no SDL3 at all. SDL3 is cloned at its tag, and built into `build/sdl3`, a
prefix inside the tree, so no step needs root, and `clean` removes it. `checkSdl3` reads what
`pkg-config` reports there, and the commit that the clone stands at, before anything is compiled:
`3.2.30`, zlib licence. Neither library is in `PACKAGES_SYSTEM`, and `cmake`, `pkg-config` and `git`
stay there for their sake.

**The pin is a release tag, and the commit that the tag resolves to binds the bytes.** `release-`
prefixed to `VERSION_SDL3` is the ref that fetches. `COMMIT_SDL3`,
`f5e5f6588921eed3d7d048ce43d9eb1ff0da0ffc`, is what has to arrive, read through `checkCommit` on the
warm tree too, before cmake (repository issue 126). A moved tag fetches other sources while
`pkg-config` still answers `3.2.30`. The tag stays because `--depth 1 --branch` needs a ref. That is
also why a shallow clone is safe here, and not for Dear ImGui, whose pin sits behind a branch head.

**An odd patch number names no tag**, because the series releases on even numbers alone (repository
issue 90). 3.2.30 is the newest of a series still maintained (repository issue 111).

**The build dependencies of SDL3 itself are declared too.** `libxext-dev` arrives under nothing
else, and without it cmake reports `SDL_X11 (Wanted: ON): OFF` and exits 1. The cost of the prefix
is `-rpath`, derived from the checkout through `getCurrentDir()`, because a committed `/opt/...`
builds on one machine. Rejected: `/usr/local`, which needs a root that CI is not granted.

**An SDL3 that lacks a part of the window is refused before its build.** Where the headers of a part
are missing, cmake exits 0 and leaves that part out. So `sdl3` reads the build config that cmake
wrote, through `findingParts` of `tools/sdl3.nim`, and names the package to install. It asks for one
define of each part, because cmake probes one header for each:

- **OpenGL and GLX, from `libgl-dev`.** Without them each window fails to open;
- **XFixes, from `libxfixes-dev`.** Without it SDL3 never hears that another program copied text, so
  `ctrl+v` pastes nothing of it. Measured on 2026-12-31: the same paste brought `copied` with it,
  and nothing without it;
- **XInput2 with its fingers, from `libxi-dev`.** Without it no touch screen of X11 reaches the
  window, by the source of SDL3 (read). No touch screen was at hand to try.

**A kept SDL3 is judged by the same read.** `sdl3` copies the build config into the prefix after the
install, and `isKept` reads that copy. A prefix without the copy is built again, once. The limit is
an SDL3 of the machine, which states no config, so its version alone decides. Rejected: a search of
`libSDL3.so` for the text of a missing part, since SDL3 promises no such text.

**cmake configures SDL3 fresh.** Its cache keeps each probe that failed, so a second configure
leaves OpenGL out after the headers arrive. Costs: `--fresh` needs cmake 3.24, and Ubuntu 24.04
carries 3.28. It also drops the objects of a build that stopped, 259 of 259 on 2026-12-24. The
configure and its refusal took 17 s that day, on a container of 4 cores.

Verified by `test_sdl3.nim`, over the lines that cmake wrote with the headers and without them.
Verified by runs of `desktop` on 2026-12-24, with `/usr/include/GL` hidden: exit 1 before the build,
with the package named. With the headers back, the same command built SDL3 and the binary, and the
next run kept it. A prefix without the copy, and one whose copy lacks GLX, were built again.

**The renderer owns the OpenGL names, and draws the records of `mesh` through them, one program for
each record kind.** Each program has a vertex shader that widens compact records over static corner
geometry. Buffers are uploaded whole each frame, rather than tracked for changes. Upload sits far
below the reach of any frame, and nothing can be stale after an edit. These are the records that the
WebGL side draws, which makes this a cross-check rather than a second implementation. The panel
holds only what the GUI needs between frames, and reads the rest off the scene and the camera.

**An edit stages doubles, as the scene holds them.** `EditSession` holds its sixteen coefficients
and its radius as `float`, and `guiFieldNumber` writes a `double`. An edit that opens and saves
unchanged then writes back every bit. Rejected: `float32`, which steps an eighth of a unit two
million units out. An unchanged save through it moves an object there by up to 0.04 units, as the
demo's HD 222237 b shows.

A field shows four figures, and reads its text back only where the reader changed it. A drag adds to
the number that it holds, and never to the figures shown. So neither rounds a coefficient that a
reader leaves alone.

**The proof of an unchanged edit is a driven run, and not a suite case.** The suite compiles no
`panel`, since `gui` needs a GL context, and a pure helper would prove a copy, and not the widget.
`--drive-edit` opens and saves through `beginSession` and `saveSession`, as the buttons of the row
do, and lays the grid out for five frames between them.

**The entry point owns the window, the event loop and every headless run.** The run modes are
`--screenshot`, `--frames`, `--hidden`, `--storyboard`, `--timings`, `--novsync`, `--fill`, `--demo`
and `--drive-*`. Each one pushes real events through the queue of SDL, rather than calls a handler.
`--drive-edit` alone calls the procs of the buttons of a row, which no pointer reaches.

**The compiler flags of the desktop live in the build script.** The `desktop` subcommand of
`tools/build.nim` passes the `cpp` backend and the output path. Rejected: `main.nim.cfg`, which Nim
applies invisibly to any build of that file. There is no `-d:release`, because the samples of PGA
share walk the frames of the stack, which release drops.

**Each part stands on a sheet of its own over the 3D view.** `gui.Sheet` names them: the chips, the
help, both menus, the drawer and the message. A sheet is a window of Dear ImGui with no look, at the
place that `panel.nim` gives. The drawer slides under the chips, so they stay in reach.

**Both front-ends offer the same three menu groups, and the demo group is built rather than
written.** It walks `orrery.ScaleOrrery` and labels each button with `countObjects`, as the page
builds its own from `nimDemoScales`. A size added to `orrery` then arrives in both. The menu hangs
from its own button, and not from the pointer. A menu that lands in a different place each time is
one that the reader must find twice.

**A narrow window folds as the narrow page does.** `panel.nim` holds the widths, and the style sheet
the same ones. The last one stands in the core (`look`):

- under 641 pixels, the drawer is a sheet at the foot, and slides up;
- under 497, the first chip shows the mark of the drawer in place of the name;
- under 497, a name and a figure of the diagnostics share their row, so both wrap;
- under 408, the switches of the axes and the grid move into the top menu.

The window is at least 320 by 480 pixels, the width of the smallest phone. The sheet takes 78% of
the height, and at most 640 pixels or what the chips leave, in whole pixels. A part of a pixel there
moved each triangle off its row.

**The row at the top of the list keeps its place at another width**, on both. The rows above it wrap
their text anew, so the scroll moves by what they gain or lose. Rejected: the scroll in pixels, as a
browser keeps it, because the list then runs away under the reader. Verified by the walk: 60
objects, scrolled at 390 pixels, then at 600, 390, 560 and 1440.

*Checked.* Verified by a run. Both bindings compile and link against SDL3 3.2.30 and libGL
through `nim cpp`, and their assertions run against real headers. Dear ImGui starts over a hidden
SDL3 window, with a real OpenGL 3.3 core context under Xvfb, and draws through both its backends.

Verified by looking, 2026-10-02, at the PNG that `binaries/pga_visualiser --hidden --frames:300
--screenshot:desktop.png` writes under `xvfb-run -a -s "-screen 0 1440x900x24"`. The PNG carries the
axes, the scale bar, the disc of the ground plane, the points and the panel. Both front-ends draw
one scene from one core. With `--frames:60` the disc is not drawn yet, because the entrance
animation still runs. **Unverified**: no human has seen this on real graphics hardware.

## Window for Windows

**One subcommand builds the window for Windows 11 on Linux, and one drives it there under Wine.**
`windows` of `tools/build.nim` writes `build/windows/pga_visualiser_windows_<version>.zip`. A person
extracts the folder and starts the program. `wine` builds it, runs each scripted run of `driven` on
it, and compares it with the page at each scale of the screen. Both share the runs, the script and
the comparison with the window for Linux, so neither can fall behind it.

**The compiler is GCC 13 of `mingw-w64`, through the setting `-d:mingw` of Nim.** SDL3 is built from
the sources that `desktop` pins, with the toolchain file that SDL3 ships. Everything links static,
so the program needs no library beside it. Rejected: the library files of SDL3 and of the compiler
beside the program, since a person can move the program without them.

The zip holds the font faces, the licence of this project, and the licence of each part whose terms
ask for it. Each font face in the folder `fonts` names its own licence. A text for the person says
how to start the program, and which commit it comes from.

Dear ImGui holds two more font faces inside its source, ProggyClean and ProggyForever. The build
composes their licence from the notices in that source. The library of PGA has its own copy of the
licence of this project, which names another address of its source. So the zip holds that copy too.

Two parts of SDL3 stand in a folder with a licence file of its own, HIDAPI and `yuv2rgb`. The zip
holds the text of both. The build reads each file named `LICENSE` in the sources of SDL3, and
refuses one whose folder `LICENCES_WINDOWS` does not name. So a new pin of SDL3 cannot add such a
part without its text in the zip.

Cost: the build reads SDL3 alone, and a licence that stands only in a source file passes unseen.
Three parts of SDL3 have such a one. The terms of `libm` and of `stb_image` ask nothing of a binary,
and SDL3 leaves OpenVR out by default.

**Windows gives a program the calls of OpenGL 1.1 alone, and the driver holds the rest.** So
`opengl.nim` declares each call once, by one pragma, `entry`. On Linux the linker binds it, and the
C compiler checks it against the header. On Windows it is a pointer, and `loadEntries` asks the
driver for each once the context stands. A driver that lacks one stops the program with the name of
that call. Rejected: pointers on Linux too, which lose the check of the header.

**The program asks for a stack of 8 MiB, as much as Linux gives.** It keeps its scene there. The
linker gives 2 MiB where nothing is told. Under Wine, a full scene then stops the program, and with
1 MiB no scene opens (2026-12-27).

**It is a release build.** Nim keeps each check of a range and each assertion there. Windows has no
timer that `sampler.nim` reads, so the frames of the stack serve nothing. The diagnostics say so in
place of the share of PGA, and a line of `alone` allows that one row. The profiler counts copies on
Linux alone, so the check of the diagnostics asks that no stage shows a count here.

**A run that nobody attends writes its failure, and shows no box.** A program without a console has
Nim show a failure in a box. Nobody clicks it in such a run, so the run would never end.

Three facts of Wine 9.0 of Ubuntu 24.04 can stop or spoil a run, so the build script handles each:

- it aborts where `/run/user/<id>` is missing, so `wine` names that folder;
- it cannot name a file in letters past ASCII unless its locale is of UTF-8;
- it mixes lines of its own into what the program prints.

*Checked.* Verified by `wine` on 2026-12-27, on 4 cores, from an empty `build/windows`, in 9 m 42 s.
All 33 scripted runs passed. All 139 states of the script equalled the page, in logs and in
pictures: 115 at scale 1, and 12 each at 1.25 and 1.5. Wine drew through Mesa 25.2.8.

A saved scene loads from a path of 258 bytes with letters past ASCII. Verified by a break on
purpose: with paths cut at 255 bytes, `--drive-load` fails.

**Windows itself runs it.** The Architect ran it on Windows 11 on 2026-12-27, on the driver of a
graphics card. A picture from there shows the demo of 5,038 objects, so 54,520 vertices. It ran at
160 frames a second, which is the cap of that machine. **Unverified**: its dialogs for a file and
its scale of the screen. The program is not signed, so Windows can warn before it starts.

**Each change runs the program on a Windows machine of GitHub.** The job `drive-windows` takes the
folder that `windows` builds, and each line of `build/windows/runs.txt`. `runsDriven` holds the list
of runs, for the window of Linux and for this file, so the two cannot part. The machine has no
graphics card, so it draws through Mesa. `system-windows` names the packages that the build needs
beside those of `system`.

**One run there moves the mouse of the system, and no other run does.** The scripts of each other
run post their events to the queue of SDL. So they say nothing of what Windows does to a turn of the
wheel before SDL hears it. `--drive-outside` gives each act to Windows by `SendInput`, which stands
where the driver of a mouse does.

It opens the drawer and `view` by clicks. Then one notch over the drawer must glide it 100 px in
200 ms. One notch over the number in use must step that by one. Another window holds the keyboard
as the run begins, so the first click comes from outside, as from another program.

- It waits for what each act changes, and for rest after it. Windows carries an act between two
  frames, so no script can say in which one it arrives.
- It shows its window on top of each other one, 900 by 640 pixels, because Windows gives the mouse
  to no hidden window. So nobody can work on a machine beside it.
- Rejected: the same run on Linux, by `XTest` of X11. It asks for one more library, and X11 has no
  setting of lines for one notch, which Windows has.

**A click that brings the window forward acts at once.** Chromium keeps such a click: its
`hwnd_message_handler.cc` answers `MA_ACTIVATE`, read on 2027-01-01. SDL3 drops it unless
`HINT_CLICK_FOCUS` asks for it. **Unverified**: no run showed the dropped click. The source of SDL3
drops it on each system. Under Wine the run passes without the hint too, and no run on Windows went
without it.

*Checked.* Verified on 2027-01-01 under Wine 9.0, and on Windows Server 2025 by `drive-windows`. On
both, the notch gave 100 px in 22 frames of 8.3 ms, and the first click acted from behind another
window. All 36 runs passed there.

The first and the last frame of a glide move less than a pixel, so they show none. With five lines
for one notch in the registry it gave 167 px, and the run failed. At three lines it passed again.

*Limits.* No runner runs `wine`, because Wine and the compiler take 1.1 GB of its disk. The job on
Windows runs the program alone, with no page beside it. So only a person who runs `wine` compares
the look of this program with the page.

## Desktop driven checks

**The suites test the rules, `tools/drive/` tests the wiring of the browser, and this tests the
wiring of the desktop.** The entry point carries scripted runs, which its header and `DRIVES` of
`tools/build.nim` list, and one `--drive-help:<tab>` for each tab. Each pushes real events through
the queue of SDL, with two exceptions. `--drive-edit`, `--drive-bulk` and `--drive-fields` call the
procs that the buttons and fields call (Desktop front-end). `--drive-outside` takes the mouse of
Windows (Window for Windows).

`driven` runs all but that last one, and reports every failure, and not the first. `drive` chains
it, here and on the runner (repository issue 91).

The runner of Windows takes the same list, with one run more (Window for Windows). The list reads
from the source of `help.HelpPath` which help tabs exist, so that stays their one home (Article
I.4).

**A run that reaches a window of Dear ImGui names that window on its motion.** The SDL3 backend of
Dear ImGui drops motion that names no window of its own. `--drive-select` and `--drive-wheel` name
it, so Dear ImGui reads the pointer over the menu as it reads a hand. Verified by a run, 2026-10-11:
`--drive-wheel` with its motion unnamed reads the pointer off the menu, and fails.

`driven` counts the scripted runs. They cover these cases:

- a held key orbits about the pick, and leaves the pivot on it;
- a drag across bare sky turns the view and builds nothing;
- undo takes a construction back, and returns the view to where it built from;
- the choice menu does not swallow the drag after it;
- every help tab opens with rows in it;
- a run whose font face is missing still does its scripted work;
- every type role is drawn in a font face of its own;
- every codepoint that each role sets has a glyph in the font face of that role;
- a scene filled to capacity leaves what follows its list on the window;
- the menu opens and offers the demo at every size that `orrery` has;
- an edit opened far out and saved unchanged keeps every coefficient and its radius to the bit;
- a wheel over the selection menu zooms the view about the pick, as on the page;
- a hide or a delete of two picked objects takes one step of undo, as on the page;
- typed values past the bounds of the view section land inside them, as on the page;
- hover follows an ease under a still pointer, and drops while a held key moves the camera;
- one turn of the view about the eye leaves the scale of the grid standing;
- fingers hold, tap, build, turn, pinch and scroll, and a mouse hovers again after them (Fingers);
- a notch of the wheel, a part of one and an arrow each move the drawer in their own time;
- the diagnostics measure the frame only while their section is open;
- the objects list lays out the rows in its view, with the pixels and the keys of the whole list;
- a loaded scene drops the picks, the edit and the undo, and a refused file keeps them;
- the menu of picks goes with a build and with the last pick, and stays through an act on a row;
- `apply` turns to what was last applied to as many picks;
- `edit` of the menu and `add` open the drawer and the list, and bring their row into view;
- no action of a help tab runs into its outcome.

**An absent font face is a finding, and never an abort.** Dear ImGui asserts inside
`AddFontFromFileTTF` where it cannot open a path, and an assertion is SIGABRT rather than a report.
`fontFaceAt` resolves each font face to empty where the file is not there. It says which font face
is missing, which variable names it, and which subcommand fetches it. The interface draws in what is
left.

Locations come from the environment first, with one `PGA_FONT…` name for each font face, and fall
back to the font faces that this build ships. `driven` drives the case by a run of `--drive-keys`
with `PGA_FONT` naming a path that no machine carries.

**This half ships the font faces that it draws with** (Article X.8; repository issue 93).
`DIRECTORY_FONT_FACES` is relative to the binary through `getAppDir()`, so no source names the
layout of any machine. The font faces come from the release repository of the Noto project. A tag
and a digest pin each family, because the families move on their own: `NotoSans-v2.013`,
`NotoSansMath-v2.539` and `NotoSansSymbols2-v2.006`. A read of each `cmap` against the ranges that
`gui_shim.cpp` declares gives the coverage: math holds 1,773 of the 1,952 wanted. The font faces
cost about 2.5 MB fetched into `build/fonts`, because `stb_truetype` reads uncompressed font faces.

**Every codepoint that the build writes is asked of the font face that sets it** (Article X.8).
`shown.codepointsShown` gathers the text from where it is composed, for `--drive-font-faces` and for
the page alike. That is the wording catalogue, help, the notation of each operation, the basis
names, the wheel and the units. It adds printable ASCII, since a reader names objects in it. A suite
test holds it to each character that the source of the catalogue writes.

`gui.hasGlyph` loads each codepoint through the font face of each role, as drawing does, and reports
each one that would draw as `.notdef`. The title role is asked for the panel headings alone, because
nothing is merged into its font face.

**Merge order is precedence, and the range lists bind only the legacy path.** From Dear ImGui 1.92,
a renderer that keeps textures of its own loads each glyph on demand. It takes the glyph from the
first merged font face whose `cmap` holds it (`imgui_draw.cpp`, `ImFontBaked_BuildLoadGlyph`). So
the check does not read each `cmap` against the range lists, which asks what drawing does not ask.

**The mono role merges the interface font face last.** Commit Mono, Noto Sans Math and Noto Sans
Symbols 2 carry no glyph for `ˍ` (U+02CD) or `˷` (U+02F7). Those are the postfix accents of left
complement and antireverse, and Noto Sans carries both. It comes last, so it supplies only what the
three font faces before it lack. The cost is that its two accents are proportional in a mono line.

**A scripted run keeps its own clock.** Each frame drawn advances it by `SECONDS_FRAME_DRIVEN`,
1/120 s, one frame at the least workable rate (Diagnostics). The opening scene is born at zero.
Animations, held keys and camera ease read that clock, so a scripted frame shows the same on any
machine. `--timings` keeps the real clock, since speed is what it measures.

**No default favours a silent pass.** A scripted run supplies `FRAMES_DRIVEN` where the caller gave
no frame bound, because the loop ends only on one. Every scripted run ends in its verdict. Its 480
frames are 4 s of the scripted clock. The list, its row that comes into view and the fingers take
more, and the subcommand gives them theirs.

**The scripted runs go at once, one for each core.** Each writes a log of its own, which is printed
whole as it ends. The walks of the comparison go at once too. No verdict moves with the load, since
each run keeps its own clock, and the checks of the diagnostics compare times only with each other.
Measured on 4 cores and software GL, 2026-12-27, warm: `driven` took 2 m 51 s, and 4 m 17 s with one
run after another. One run each.

*Checked.* Verified by a run. Every scripted run passes under Xvfb on software GL, from a tree that
carries neither checkout and with no SDL3 anywhere on the machine. A second run kept the prefix and
rebuilt nothing. `--drive-keys`, run three times, read azimuth 1.0094, elevation 0.5045 and distance
18.5660 each time. Verified by a break on purpose: with the drag verdict inverted, the run reports
`FAIL  a drag from one object onto another opens its choice menu`, and the subcommand names
`drive-drag`, with exit 1.

Verified by a run, 2026-10-02: without Noto Sans merged into the mono role, `--drive-font-faces`
reports `FAIL every codepoint the Mono font face sets has a glyph` with `missing U+02CD, U+02F7`.
With it, all four roles pass. Verified by a read of each font face's `cmap`, 2026-10-02, with a
scratch reader. Noto Sans holds both codepoints, and the other three font faces hold neither.

Verified by looking, 2026-10-02, at the operations tab that `binaries/pga_visualiser --hidden
--drive-help:operations --frames:300 --screenshot:operations.png` draws under Xvfb at 1440 by 900.
Both accents draw as `�` without the merge, and as accents with it.

## Diagnostics

**The least workable frame rate is 120 per second, and the goal above it is as fast as the machine
allows.** The Architect sets that floor (repository issue 346). `timings.RATE_FRAME_LEAST` states it
once, and the page reads it through `nimRateFrameLeast`. A scripted desktop run steps its clock one
frame at that rate. The frame-time plot of the window and the sparkline of the page floor their
range at 8.3 ms. A smooth run then does not zoom in on noise.

**The plots and the curve hold spans of time, sized at the floor.** The plot of each front-end holds
`timings.FRAMES_HISTORY` frames, four seconds at the floor. `timings.nim` derives it from its span
and `RATE_FRAME_LEAST`, so a new floor moves it. The curve reads the 2,048 frame times that tallier
keeps, which is seventeen seconds at the floor. A machine faster than the floor fills each in less
time.

*Checked.* Verified by a run: every scripted desktop run passes at 1/120 s, in 400 frames.

**Each row of the breakdown of the page shows two figures, a short mean and a settled figure.** The
short mean covers the last 200 ms, and is what to watch while something changes. The settled figure
stands in brackets, and is the median of the 480 frames kept, which one slow frame does not move.
The window shows the same two figures for its own stages (Stages of a frame).

The readings of tallier are part of the script of the page. The page grew by 4% as it took them,
from 7,804,541 to 8,121,150 bytes, and the five acts added 1% more (`ls -l`, 2026-12-25).

**The frame time is that short mean too, on both**, as `16.70 ms (60 fps)`. Rejected for the window:
the rate that Dear ImGui smooths, which gave a second number for one frame.

**Both take only the frames in which the stage ran**, so a row says what its stage costs, and not
its share of every frame. Where none of the newest frames ran it, the settled figure stands in for
the short mean. Where no kept frame ran it, the row shows a dash. So a kind of object that the scene
holds none of reads a dash beside its zero. Rejected: a mean over every frame. It gave half its cost
to a stage that every second frame runs, and zero to one that never ran.

**Where the clock of the page steps 1 ms or more, the settled figure is the mean of those frames.**
A phase under one step reads 0 in most frames, so the median of those frames reads 0. The mean stays
fair, because a step falls inside the phase in the share of frames that the phase fills. The page
reads its step once, on load, and a note above the rows then says why once (repository issue 724).
The clock of Firefox 158 steps 1 ms, and that of Chromium 0.1 ms.

Rejected: the mean on every browser, which loses the resistance of the median to one slow frame
where the clock is fine enough.

*Checked.* Verified by driven check, on a page whose clock is cut to whole milliseconds before its
scripts run. No row that ran this window reads 0.00 in brackets, and the note shows. Without the
rule, the page fails that check, with 6 of 10 such rows at 0.00. On the real clock of Chromium, the
brackets keep the median, and no note shows.

**The page takes its stages from tallier, as the window does** (repository issue 1730).
`timings.Stage` names the stages of both front-ends, and `STAGES_PAGE` those of the page. Each stage
of the page is one bracket, in Nim or in its script. Rejected: a ring in the script of the page for
each row, and observers of its own on the browser. They filled while nobody read them, and they held
a second copy of what tallier does for the window.

The page closes its frames itself, first in its own callback (`nimOpenFrame`). So its own work
never reads as a long task beside its stages. Tallier keeps no frame through which the page was
hidden. The stages are timed only while the panel shows them (Article VII.3), and each opening
starts empty.

**The page times its stages and counts no copies.** A small copy takes about three times as long
there while tallier counts it, so the counts would change what the rows say. The window counts them,
and has columns for them.

The open panel costs the page about a fifth of what a ring for each row cost. Measured on 2026-12-25
in Chromium on software GL, on 4 cores, as script of the main thread for each frame. Each figure is
the median of 4 runs of 6 s, and the two builds took turns:

| Largest demo, 5,038 objects | Rings of the page | Tallier |
| --- | ---: | ---: |
| panel shut | 7.5 ms | 7.2 ms |
| panel open, all rows but the two sides | 13.0 ms | 8.0 ms |
| both sides of the boundary too | 12.2 ms | 12.9 ms |

Inside one run, the open panel adds 1.0 ms with tallier, and it added 5.1 ms. The two sides add 4.5
ms more, which is why their branch stands shut at first. On the opening scene, the open panel adds
0.2 to 0.3 ms.

**What no stage holds is the rest of the frame, and the browser holds a part of it.** Rest is the
wait for the display and the work of the browser together. The row under it gives style, layout and
paint, where a message says when they were done. The rows of the page and the rest add up to the
frame, to 0.0001 ms over 100 frames.

**The slowest frame is split between the page and the browser, and each share again.** The share of
the page is the sum of its stages, and the share of the browser is the rest. Each stage of a tenth
or more of the share of the page shows by its name, largest first, as `27.2 (build 14.6, ui 12.1)`.
A smaller stage adds to the sum without a name, so the line stays short where one stage holds most
of it.

Rejected: the largest stage of the page alone. On the phone, the line read `27.2 (build 14.6)`, and
left 12.6 ms of the page without a name.

The side of the browser has three figures:

- `render` is style, layout and paint.
- `tasks` is the time of the tasks of 50 ms or more that the page does not own. `tasks <50` says
  that no task was so long.
- `script` is the time of the scripts that the browser lists for a long frame.

The longest script stands by name and time, as `CANVAS#gl pointerdown 26.1`. Where no script is
listed, the longest event stands there, as `#document pointerup 21.0`. The record of tallier, Frames
of a page, says where each figure comes from, and what none of them can see.

A name gives a listener by target and event, so two listeners of one event on one target would read
alike. The built page holds one `pointerdown` listener on each of its two targets. A script of
another window takes that window first, as `ancestor setTimeout`. On the Architect's phone,
claude.ai runs in a process of its own, and the runtime of the host runs on the thread of the page.
Measured on 2026-12-21 in a system trace of 64.6 s: that runtime made 1,580 calls there, 98.7 ms in
all.

**The idle pass of the panel can hide the work of the browser in its own frame.** That pass draws
the curve and the other slow parts between two frames, as the stage `ui`. Tallier counts `render`
from the last stage that closed. So where the pass closes before the message comes, `render` reads
only what followed it. In 7 runs of a check on 2026-12-25, one frame read 3.4 ms in place of 120 ms
or more.

The pass runs about once in 200 ms, so few frames of the mean can hold it. The check of `render`
keeps the pass from running, and held in 8 runs of 8.

**A figure of the idle pass waits at most 200 ms for idle time.** A job runs in an idle period that
has room for what it cost last, so it takes no time from a frame. One dear draw can then cost more
than any period has. The browser still grants each period, so its own timeout never comes. So the
pass counts the wait itself, from the first ask, and runs each job that waits once it is over. The
cost is one late frame, where a job is dear indeed.

Measured on 2027-01-01 in Chromium on software GL, with a last cost of 40 ms, over 3 s at 60 frames
in a second. The curve was drawn 3 times, as with a low cost. With the timeout of the browser alone,
it was drawn 0 times, over 133 periods. Verified by driven check, on the simulated clock.

*Checked.* Verified by driven check, on the real page in Chromium. A timer that holds the thread for
120 ms between two frames reads as `tasks` and `script`. A callback beside that of the page reads in
`render` and `script`, and not in `tasks`. A stage of the page that holds the thread reads in none
of them. A real press names its listener where it holds 120 ms, and its event where it holds 20 ms.

Each stage beside the build holds time, and a frame through a hidden page is kept by nobody.

Verified by driven check, on a simulated clock and with frames fed by hand. A step too quick for the
clock reports zero. A short mean covers the last 200 ms, and one slow frame leaves the settled
figure still. The line of the slowest frame holds each part of a tenth, and names no other. The
branch of both sides is timed only while it stands open.

**On one Android phone, reads of the canvas by the host held two frames of a drag.** The rows of
the page do not time them. Measured on 2026-12-21 in a system trace of Chrome on that phone, during
one drag on version 115. The two longest frames of the drag took 25.3 and 25.0 ms. Each held one
read of the canvas by the runtime of the host, of 10.4 and 13.0 ms. The first ran in a listener at
the first move, and the second in a timer 100 ms after the release.

Each frame callback of the page took 0.8 to 2.2 ms, from 100 ms before the release to 125 ms after
it. No other frame of the drag took more than 20 ms. Expected, 90%: the layer of the host removes
both reads. With the layer, the slowest frame on that phone took 20.3 ms, less than either frame
that held a read (Claude host).

Earlier readings through the panel on the same phone, 2026-12-18 to 2026-12-20, read more. Four
frames after a drag read 33.9, 40.3, 49.7 and 155.6 ms, and the page took 1.1 to 9.9 ms of each. One
frame of 55.9 ms held 29.0 ms of script outside the frame callback. Expected, 70%: the same reads
held most of each frame up to 55.9 ms. A read waits for all the queued work of the GPU, and runs as
script. A frame of 155.6 ms is longer than two such reads explain.

Against it, a probe of 2026-12-19 timed the handlers of the page. It ran in Chromium 153 on
SwiftShader at 4 times CPU slowdown, on the demo of 5,038 objects. A touch `pointerdown` took 5.0 to
30.8 ms, most of it in the pick. The release that ended a construction took 29.1 ms. So the pick, or
the end of a construction, may also have held the 29.0 ms of script.

One slowest frame of 48.0 ms followed a drag and a stop, in the Claude app at `3b30933e`. It read
27.2 ms of the page, of which `build` 14.6, so the other rows of the page held about 12.6 ms. Open:
which row held them. The line names each large row of the page, so the next reading of such a frame
names it.

## Curve of the frame times

**Both front-ends draw one curve that says how often a frame runs long** (repository issue 1760). It
gives the share of frames under each duration, so it climbs from the fastest frame to the slowest.
The plot below it shows when a frame ran long, and forgets it after four seconds.

`exceedance.nim` holds all but the drawing. It gives the reference lines, the colour bands, the
extent of the axis, its glide and the two scales. It also says which line gives way. The page
strokes the result on a canvas of its own, and the window on the draw list of Dear ImGui. Each
front-end measures its own labels, because only it knows its font face.

Rejected for the window: the plot of Dear ImGui. It draws one line in one colour, and a frame that
never ran as one of 0 ms. So the plot of the last frames is drawn by hand too. It starts at the
first frame since the section opened, as on the page.

**The reference lines of the curve are at 240, 120, 60, 30, 15, 10, 5 and 1 per second, and bound
its colour bands.** A frame under 4.2 ms is fast, under 8.3 ms good, under 16.7 ms fair, and slower
poor. The line at 120 wears good, because a frame inside it meets the floor. The line at 240,
`timings.RATE_FRAME_FAST`, is twice the rate of the floor, and nothing is held to it (`GLOSSARY.md`,
Reference line). Rejected: 120 as fast and 60 as good, which names a rate under the floor good.

**A reference line gives way where its labels would cover a slower one.** The lines are walked
slowest first, so the one nearer the floor keeps its place. On an axis of 90 ms, the 240 line stands
17 px from the 120 line, and its labels would cover that line. The curve keeps its bands, since the
list sets them, and not what is drawn. A line gives way to the labels of the shares at the left edge
too. On an axis of 159 ms, the 240 line stood 10 px in, over the label of 100%.

**The axis waits 400 ms before it moves, then glides.** So a slow frame that comes, or one that ages
out, does not send it out and back. It never closes in past the line at 30, so two readings of a
healthy session compare at sight. Its first extent is taken at once.

**The `log` switch reads the slow end.** The linear scale gives the share itself. The log scale
spends a third of the plot on each decade of the share left over, down to one frame in a thousand.
The switch holds for the session, and nothing saves it.

*Checked.* Verified by `suites.nim`, on both backends: the bands meet at the lines, and the span and
the tail follow from given frame times. The axis waits, glides and stops without passing its extent.
Over 201 extents, no two labels of lines overlap, and the slowest line that the axis reaches always
stands.

Verified by driven check on the page: four lines on a fast window, each named as a rate and as a
duration. On a window of 0 to 88.3 ms the line at 15 fps is drawn, and that at 240 gives way to that
at 120. A mixed window shows three of the four band colours, since its feed holds no frame under 4.2
ms.

**Both record frames only while their section is open**, so each curve starts empty at each opening.
Rejected: a ring that fills all the time. It would hold a stutter from before the section opened.
But in each other frame it is work for nobody (Article VII.3).

Verified by `--drive-diagnostics` on the window. The curve holds one point for each bucket from the
fastest frame to the slowest, and one at its top. A click on `log` turns the scale and the words of
the axis, and a second click turns both back. How fast the machine is decides no verdict there.

Each of 28 faults put in on purpose fails a suite or that run. Fifteen sit in the core, as a glide
in one step or two lines that collide. Thirteen sit in the window, as a curve in one colour, a dead
switch, or a wait that wears a colour.

## Stages of a frame

**Each front-end lists the stages of its frame with their times, and the window with their copies
too.** Rejected: one sum for all the geometry, which hides the stage that grew. Two faults of the
window stood in such a sum with no name. They were a sort in each frame, and three classifications
of each object (Scene storage, Render paths).

`timings.Stage` names the stages, and `timings.TALLY_FRAME` holds them in a `Tally` of
`curator/tallier`. That project times each stage, counts what it copies, and keeps the last 480
frames. This one draws the rows and holds their words. The enum stands in the core, and `parent`
gives the tree, whose rows stand in the order of the enum. `Flatten` runs on the page alone, because
the GPU of the window takes records as `mesh` lays them. `Events` and `Swap` run in the window
alone, because a browser does both outside every script of the page.

**The rows read as the rows of the page do** (repository issue 1760):

- A row that holds others folds them, and stands shut at first. A reader opens the panel to see
  whether a frame is slow, and looks for the step only then.
- A row takes its colour by its share of the frame, off the ramp of `ramp.nim`, and a legend shows
  that ramp. The wait for the display takes none. It is the rest of the frame, so on a calm frame it
  would wear the hottest colour.
- A row that draws a kind of object says how many it drew, as `(4 of 5)` where a point stood out of
  the view.
- The slowest frame stands above the rows, split between the program and the wait for the display.
  `timings.stagesNamed` names each stage that took a tenth of the program's own part, largest first.
  Rejected: a tenth of the whole frame. On a calm frame the wait is most of it, and hides each
  stage.
- `unaccounted` closes the rows of `build`, and the two sides of the boundary fold under a branch of
  their own.

Cost: the open section takes 1.3 million instructions a frame more than before, or 9%, on the
opening scene. Callgrind counted 1,193 million and 1,298 million over the 88 frames of
`--drive-diagnostics`, 2026-12-25. The curve takes 0.3 million of them, and the picture of the
object pool takes 82% of the whole section, as it did before.

Each row names its modules beside its own name, on both. `timings.modules` names those of the two
sides. The window counts its copies, and a row says them on hover, since the page counts none.

**The window waits for the display in one place, after the swap** (`renderer.awaitFrame`, repository
issue 1984). A driver can take several frames ahead, and return from the swap at once. It then waits
inside whichever later call fills its queue. A picture from Windows 11 shows it, taken without this
wait on 2026-12-27: `ui refresh` reads 4.23 ms there, and `display wait` 0.03 ms. So the window sets
a mark behind each frame, and waits after the next swap until the GPU has passed it.

One frame stays under way, so the program and the GPU still work side by side. Rejected: a wait for
the very frame just drawn, which lets each of the two work only while the other rests. Cost: a
driver with one frame in hand hides a slow frame less often. Expected: the view follows the hand
sooner, because fewer frames stand in the queue.

*Checked.* `--drive-diagnostics` counts each frame that nothing waited for, and fails without the
wait. No check holds that the wait stands in the row `display wait`. Measured on software GL with
the demo of 5,038 objects, 500 frames to a run, on 2026-12-28. A median frame took 21.0 and 20.1 ms
without the wait, and 21.1 and 19.5 ms with it. **Unverified**: the driver that showed the fault.

**The clock is read where the kind of object changes, and never for each object.** The walk of
`assembleMeshes` calls `turnTo` with the kind of each object. It closes the open stage and opens
the next only where the two differ, and counts each object as one call. So a run of objects of one
kind opens one stage. Rejected: one stage for each object. The page did so, and its open panel
added about 5 ms to the frame that it timed (repository issue 743).

**Both panels time five acts whole**: a load, an edit, an undo or redo, a save, and the list as it
opens (repository issue 1730). The stages of a frame cannot show them. An act spans frames, and its
cost falls in stages that a calm frame runs too. `timings.Act` names them, in a tally of their own,
and each row keeps the newest one since the section opened.

The page times an act from the press, by the stamp of its event, until the engine has painted the
next frame. The window times it from the frame that takes the press until that frame stands on the
screen. An edit begins later on both, as its step of undo is taken, since each edit ends in that one
routine (`recordEdit`).

A load of a file on the page includes its read, and a save ends once the file is handed on. What a
share sheet or a host then asks is the reader's own time. The acts are timed only while the section
is open, and a shut one forgets them. Rejected: a figure of copies beside each time. The page takes
none, and the two panels show one thing.

Verified by three old faults put back on purpose on the page, 2026-12-25, at 5,038 objects:

- An undo timeline that shifts its 31 steps lifted `edit` from 56 to 122 ms, from the 32nd edit on.
  Each is the median of 12 edits.
- A timeline that is handed back by value lifted `load` to 556 and 610 ms. It read 166 and 205 ms
  before. Each is the median of 5 loads.
- **Operators of `euclid` that copy their result moved no row** beyond the spread of its runs. The
  page counts no copies in its panel, so the counts of the drive alone hold that fault.

**The window measures while the section is open, and in a `--timings` run.** A drawer that is shut
to its title shows no section, so it measures nothing either. Shut, each bracket asks one flag. So
each row and the plot of frame times start empty at each opening. The plot fills in 480 frames,
which is four seconds at the floor of 120 per second. Rejected: a ring of frame times that fills all
the time, which is work for nobody (Article VII.3).

**A `--timings` run counts the copies all along, so its times hold the cost of the counts.** They
read about 2 ms a frame higher at 5,038 objects than in a run before 2026-12-25. Its line on
tessellation went, and so did that line of the panel. The stages `place`, `furniture` and `scene`
give its parts.

**Both sides of the boundary have a tally of their own, timed only while their rows show.**
`placing` works out where geometry goes, and `emitting` turns those places into vertices. They cut
the time of `build` a second way, across its stages, so one tally cannot hold both cuts. Each side
reads the clock twice for each object. Those reads took 0.8 ms of `place` at 5,038 objects in the
window, so their branch stands shut at first on both front-ends.

**`unaccounted` is what `build` takes and no stage inside it holds.** Shown on both, so a new piece
of work without a name shows itself.

**The copies are a lower bound.** The compiler writes a small copy in place, and no import sees that
one. The rows show no allocations, because the flag that counts them slows a program even while
nothing measures (repository issue 1736).

Costs, at 5,038 objects on 4 cores and software GL, 2026-12-25, against the build before the stages:

| State | Before | After | Method |
| --- | ---: | ---: | --- |
| section shut | 455.4 | 453.5 | million instructions a frame in `renderFrame`, by callgrind |
| open, times alone | 47.6 ms | 46.5 ms | median of 7 runs of the median frame, in turns |
| open, with counts | 47.6 ms | 48.5 ms | the same runs |

So the counts cost about 2 ms there. The window has no optimiser, so each of the 140,000 calls of
`memset` in such a frame passes through a wrapper of tallier. The open tally holds 2.7 MiB of the
heap of Nim, which the total of the memory section leaves out. The next start replaces it.

*Checked.* Verified by `--drive-diagnostics`, which clicks the heading of the section three times,
and opens each row that holds others. Its scene asks for all 20 stages. Each one runs as often in a
frame as the run says by hand. The text that Dear ImGui drew holds a row with a time for each.

The tally runs only while the section is open. A shut section keeps no row and no curve, so a second
opening starts empty. A shut drawer keeps none either. A stage that ran earlier alone keeps its
settled figure.

**That run bounds the part of the frame that no stage holds, at 3%.** It read 0.5 to 0.6% in 5 runs
on a quiet machine, and 0.2% in 6 runs beside 8 busy processes (2027-01-01). A bracket put empty
beside its draw calls read 7.0%, and one beside the drawing of the panels 15.3%. A run without
counts fails on its copies.

It draws each of its frames, unlike the other scripted runs. A frame without pixels is shorter, so
its rest takes more of it: 1.6 to 1.8% alone, and once 3.7% beside the walks.

Verified by `suites.nim`: the order of the enum reads as a tree. A walk over ten objects closes one
stage for each run of one kind, and counts each object. It fails where a stage opens for each
object, and where none closes. The count of recent frames holds over given times.

Verified by two faults put back on purpose in builds that are not kept, 2026-12-25, at 5,038
objects. The quadratic sort lifted `ui` from 38.5 to 83.6 ms. Two more classifications lifted
`scene` from 1.3 to 3.8 ms, and `hover` from 0.9 to 3.4 ms. No other row moved by as much as 1 ms.

## PGA share

**The diagnostics show the PGA share, and the share of each side of the algebra boundary.** A
sampling profiler counts them on both front-ends, while the diagnostics section is open. One rule,
`share.nim`, names the owner of each sample: the side whose code the sample was running. That is the
owner of the innermost owned frame on its stack. The Architect set the PGA share on repository issue
553, and the four sides on pull request 574.

**PGA owns the time in its own operators, whoever called them.** PGA calls back into nothing of the
project, so a frame in `pga` is the innermost owned frame wherever it stands. The algebra side owns
`motors` and `objects`, which compose the operators of PGA. The boundary owns
`boundary`, which lifts into the algebra and reads back out. The Euclidean side owns `euclid` and
`mesh`, which never name a multivector. A frame that no side owns, such as a copy in `system`,
belongs to the owned frame that called it.

Rejected: the highest owner on the stack, which counts the calls of `boundary` into `euclid` as the
time of the boundary. Rejected: a module that only composes PGA counted as PGA, which counts its own
copies and calls as PGA's. The other modules consume all four sides, and their own work is Rest.

**The share is pooled over 20 seconds, and the count of samples stands beside it.** One frame holds
few samples. The page samples every 10 ms at most, and the build of the opening scene gets about 4
samples each second. A window of 4 s then holds 11 to 17 samples, which read 35 to 64%. Only busy
samples count. A wait for vsync, or a sample with no page script on its stack, has no owner.

**The desktop samples its main thread on the CPU clock of that thread, and walks the frames of
Nim.** `sampler.nim` arms `timer_create` on `CLOCK_THREAD_CPUTIME_ID`, at 250 samples each busy
second. The handler allocates nothing. It walks out from the innermost frame to the first that
`share.ownerOfPath` names a side for, and adds one atomically. This runs on Linux alone, in a build
that keeps stack frames, and elsewhere the section says why once. Rejected: the own profiler of Nim,
which read 30 to 41% against 26% and made the frame 2.2 times slower.

**The walk of the frames of Nim reads low against native unwinding.** A sample that lands in the
push or pop of a small library proc, such as `[]`, misses its frame. On the same samples the walk
read 17.9% against 19.0% at the opening scene, and 21.5% against 26.4% at the largest demo. The
reference matched `backtrace()` stacks to the symbol table of the binary. Cost: none that a
measurement found, at 4.515 against 4.506 ms and 4.250 against 4.232 ms for each frame.

**The page samples with the own profiler of the browser, where the browser allows it.** Chromium
alone has one, and only on a page whose own response carries `Document-Policy: js-profiling`. A page
opened from a file is refused, and a `<meta>` copy of the policy changes nothing. The section then
says why once, in place of its four shares, as the desktop does. Rejected: the reason in each of the
four rows, where it wrapped into the name of the row.

The profiler gives no interval under 10 ms. Each window of 2 s stops and hands in its trace, and the
next starts at once, at a cost of 0.2 to 0.3 ms.

**The two front-ends read different shares, because their busy time holds different work.** The busy
time of the desktop holds the layout of its panel and the submission of its draws. The page leaves
both to the browser, outside its script. On the page, about a third of the samples of the boundary
are copies of the JS backend: 252 of 701 at the largest demo.

**The drive checks the figure of the page against the own profiler of the engine on every run.** It
serves the built page with the policy, at an address that a route answers. Both profilers sample the
largest demo until the page has taken 350 busy samples, about 12 s. Both name owners through
`nimShareOwner`, and take the innermost owned frame. The bound is four standard errors of the two
counts, and 2 points of bias.

The check counts each sample as the page hands it to the ring, and not what the ring still pools.
The ring pools 20 s, so a slow machine can hold fewer than 350 samples there for as long as it runs.
One loaded run held about 250. The table gives each side at the largest demo, and its last row the
page less the engine over seven runs.

| Largest demo | PGA | Algebra side | Boundary | Euclidean side | Busy samples |
|--------------|-----|--------------|----------|----------------|--------------|
| Desktop, 2 runs | 13.9 to 14.1% | 4.0 to 5.3% | 0.8 to 1.0% | 0.4 to 0.5% | about 5,800 |
| Page, 7 runs | 22.3 to 31.4% | 0.8 to 2.0% | 4.8 to 8.9% | 1.5 to 3.4% | 355 to 404 |
| Page less engine | -2.5 to +4.3 | -0.9 to +0.4 | -2.7 to +1.6 | -1.3 to +0.5 | |

**The loop that the suite samples ends once it has 40 samples, and takes no sum.** The kernel drops
samples beside other loops that are busy. So a loop of 0.4 s gave as few as 1 of 100 (repository
issue 2068). It takes the samples once for 256 products, since each act beside a product is time
that is not PGA's. A bound of a billion products ends a loop whose sampler gives none. Cost: no test
holds the rate of the samples, since a loaded machine lowers it too.

The loop around each product is not PGA's either. With an exterior product alone, PGA held 78 to
95% of the samples in 35 runs on 2026-12-22, against a bound of 50%. Those runs used the desktop
debug build of `test_4d`, in one container.

Rejected: a sum after each product, which held PGA at 50 to 77% in 35 runs, close to the bound. A
sum alone held 33 to 53% in 5 runs. Expected, 70%: the sum is cheap beside the loop around it.

*Checked.* Verified by `suites.nim`: the rule names the owner of names from the built page and of
desktop paths. It names a stack by its innermost owned frame, and the ring pools 20 s.

On Linux, the sampler counts a loop of products as PGA's. Over 250 runs on 2026-12-28, PGA held 86%
of 40 samples on average, and 65% at least. Beside 8 busy loops, on 4 cores, the average of 120 runs
was the same, and the test passed 20 runs of 20. The loop of 0.4 s lost half its samples there.

Verified by driven check: the page from a file says why once, and the served page agrees with the
engine on each side. Verified on 2026-10-06, at `295bafc`, by `xvfb-run -a binaries/pga_visualiser
--hidden --novsync --timings --frames:300 --demo:5038`: the desktop figures above.

## Values crossing the boundary

**The diagnostics count the values that cross the algebra boundary in each frame, each way.**
`euclidean → algebra` counts positions, directions and motors that `boundary` lifts into
multivectors. `algebra → euclidean` counts multivectors that `boundary` reads back out as positions,
directions and motors. Each row shows a mean for each frame over the window of the PGA share, and
the frames it rests on. The Architect set this design and both labels on repository issue 581.

**`boundary` counts each value itself, behind one gate.** Each lift and each reader adds one to its
way while the gate is open. A read that refuses hands no value out, and adds nothing: a weightless
point has no place. Each front-end drains the tally once in each frame, and a drain counts a frame
only while the gate is open. Both open it while the diagnostics section is shown, and so does the
`--timings` run of the desktop. Shut, each crossing pays one load and one branch.

**The counts pool in the ring of the PGA share.** `share.RingShare` takes any array of counts, so
both figures keep one window and one rule. A frame drained while the gate was shut counts nothing,
so a mean never takes in frames that nobody read. The ring's seconds are `Natural`, as no bucket
holds one before the start. It starts at its type's default, whose zero counts add to no pool.

**Values alone, in `boundary` alone.** A motor counts as one value, as a direction does, though it
carries 8 coefficients against 3. Plain numbers are not counted, such as the depths and distances
that `objects` hands out. Nor are the coordinates that `camera` reads for its bearing, or the norms
that `framing` and `picking` read. `camera` reads its carried direction through
`boundary.directionFrom`, so that crossing counts.

**The arrow of each label comes from the maths font face, so the label sets its own line height.**
The line box of that font face stands taller than the box of the text font face. With the line
height of the text font face, the two crossing rows stand 5 px above the others.

| Front-end and scene | `euclidean → algebra` | `algebra → euclidean` |
|---------------------|-----------------------|-----------------------|
| Desktop, opening scene | 24.0 | 24.0 |
| Desktop, largest demo | 529.2 | 5,356.0 |
| Page, opening scene, still | 19.3 | 21.6 |
| Page, opening scene, orbiting | 36.9 | 33.4 |
| Page, largest demo, still | 367.7 | 5,269.1 |
| Page, largest demo, orbiting | 384.7 | 5,279.9 |

**At the largest demo, about 5,300 values leave the algebra in each frame, and placement reads most
of them.** It reads one position for each object on every frame, still or moving. The desktop counts
the same on every run, since a count does not move with load.

*Checked.* Verified by `suites.nim`: each lift and read counts once each way while the tally is
open, and a read that refuses counts nothing. The ring pools a mean for each frame. Verified by
driven check: the page counts values that enter the algebra, and at least one value leaving it for
each object. It stops once diagnostics close, and each crossing row stands as tall as the frame time
row. Verified on 2026-10-06 by `xvfb-run -a binaries/pga_visualiser --hidden --novsync --timings
--frames:300 --demo:5038`: the desktop figures above.

## Render paths

**The directory that a module sits in is the render path that may reach it.**

| Directory | Reachable from | Holds |
|-----------|----------------|-------|
| `src/pga_visualiser` | Both | `objects`, `euclid`, `boundary`, `mesh`, `tessellate`, `camera`, |
|  |  | `scene`, `selection`, `picking`, `outline`, `framing`, `interaction`, |
|  |  | `storyboard`, `orrery`, `neighbourhood`, `starfield`, `history`, |
|  |  | `format`, `help`, `message`, `wording`, `timings`, `ramp`, |
|  |  | `motors`, `saving` on native alone, `shaders`, `share`, `shown` |
| `src/desktop` | `main.nim` alone | `main`, `panel`, `controls`, `gui`, `gui_shim.cpp`, |
|  |  | `ink`, `ink_letters`, `ink_shapes`, `kerning`, `alternates`, |
|  |  | `font_tables`, `renderer`, `sampler`, `opengl`, `sdl3`, |
|  |  | `dialog`, `image`, `gif`, `arena` |
| `src/browser` | `bridge.nim` alone | `bridge.nim` and the page's own scripts |

`pga` is the dependency above all three. The shared core imports nothing outside itself, `pga` and
`tallier`. `src/desktop` and `src/browser` each import that core, and never each other, which the
import paths show (`../pga_visualiser/`). One build script builds both: `web` assembles the page,
and `desktop` compiles the binary, and neither entry point carries a configuration file of its own.
`arena` sits in `src/desktop` although it is general-purpose, because only the encoders and the draw
loop of the desktop reach it. The JS backend cannot carve typed slices from a byte array at all.

A shared module that reaches for something which only one path has is a **compile error, and not a
comment**. `toCstring`, `buildChars`, `appendInt`, `appendFixed`, `saveScene` and `loadScene`, with
their `std/os` and `std/syncio` imports, carry the guard `when not defined(js)`. Every binding into
C, SDL, Dear ImGui, zlib and JavaScript carries `sideEffect`, so a `func` that reaches one fails to
compile. `format.snprintf` alone keeps `noSideEffect`, because it writes only the buffer that it is
handed, on the stack of its caller. Without the mark the compiler holds an imported body to be pure.

**Every frame builds, uploads and draws the whole scene, still or moving.** Both front-ends run one
pipeline for each frame. The ease moves the camera first, and `framing.placeEvery` places every live
object through the reference library. The reach of the scene is read off those placements. The view
origin moves to the eye, and the eye and frame come off one lift (Origins).

The near reach, the extent, the frustum and the aim read those, and the furniture and the scene
records are built from the placements. The records are flattened, uploaded and drawn, and the
overlay reads the extent of the frame. Nothing in the pipeline asks whether anything moved.

**Frame consistency over work savings: every frame does the same work, still or moving.** The page
is a stress test of the reference library, so as the library gets faster, the page gets faster.
Every frame runs the library for the whole scene, and no frame skips work of the library for a
result kept from the frame before. A kept result hides what the library costs.

The project adds no work beyond what the frame needs. Each library call runs once in a frame for
what needs it, and the own copies, conversions, allocations and glue stay lean. A speed-up of the
own code is welcome where every frame pays the overhead it removes, and one that skips library work
is rejected. Rejected: the scene hold, the furniture holds and the overlay hold, and a view origin
that slides only where the eye moved. Each keeps work of the library from a frame where nothing
moved. A still frame then reads cheaper than the work it stands for.

**A count holds each frame to the work of the library.** A still frame with nothing picked asks it
for 190 calls, no fewer and no more (`counted.ts`). A turn, a dolly and a pan each ask what the
still frame at their pose asks. They do so as the scene opens, with a line, and with a point or a
plane picked on a page of its own. Each pair starts after the UI tick, which asks the library for
camera readings. The dolly steps in where nothing is picked, and back where something is, since a
step in breaks the framing of a plane picked.

**A real drag asks what a still frame of the same drag asks.** The mouse presses on empty space,
then turns or pans the camera through `pointer.ts`, on a page of its own. Each frame of the drag is
set against a frame where the button stays down and the mouse stands, at the pose the drag reached.
Hover is hidden in both, so the two frames differ by motion alone. A still frame with the button up
picks hover under a resting mouse, 37 calls at the opening scene, which a drag hides by design.
Unverified: a held key and the wheel, which move the camera inside the frame, a touch drag, and a
move that the aim answers.

The rule keeps sharing within one frame. The stance is read once and handed to every reader, each
object is placed once, and every reader of the frame reads that placement. `OUTLINE_SHAPED` hands an
outline to the pulse that follows it, and the overlay calls of a frame share one extent.

**Within a frame, the overlay takes the extent that the build derived.** Each frame build drops the
extent of the overlay and the outline that the frame before shaped (`SETTINGS_OVERLAY_FRAME`,
`OUTLINE_SHAPED`). The first overlay reader of a frame derives the extent again, and each reader at
the same camera and viewport shares it. Where the camera stands as the build left it, the overlay
takes the extent of the build at its own pixel height (`camera.atHeight`). So the stance is read,
and the algebra twins derived, once in the frame.

**The hover step derives the extent only where it picks.** The step runs before the build, so at a
camera that stands as the last build left it, it takes the extent of that build. Each frame still
derives the extent once, in its build. While the camera moves, nothing is hovered, so the step
derives nothing (`interaction.isHoverPicking`). Rejected: a derivation in each hover step. It asks
the library again for the view of a moved camera, 30 calls in each frame of a drag.

Measured on 2026-12-18 by a probe that is not kept, at the opening scene. It ran on the counted
build of that day: Chromium 153.0.8010.12, its optimiser off, and Nim 2.4.4. A frame of a mouse drag
asks the library for 190 calls and copies 537 values, where a still frame copies 525. With the
derivation in each hover step, it asked for 220 calls and copied 734.

**A reader between two frames reads the placements of the last frame.** Pointer events land between
frames. After an edit that no frame has placed yet, `placeStamped` places only the handles that the
edit stamped (Scene storage). The next frame places every handle again, so no placement serves a
later frame as its answer. The desktop calls it in the middle of its frame too, after the selection
menu, which can edit.

**Each front-end places each object once in a frame, and no reader classifies it again.** The reach,
the near reach, the cull, the emission and the hover pick read the placements of the frame. So do
the outline, its pulse and its label, the anchor and the comet of the overlay, and the menu anchor.
So do the aim of the camera and the lattice of a selected plane, through `framing`. The wheel pick
of the desktop reads them after `placeEdited`. A caller with no frame, such as a preview, still
hands a multivector, and the reader places it first (`toPlacement`).

Rejected: a placement again in `addObject` and in the pick, which placed each object twice and ran
`classify` three times for each. Rejected: a reader that classifies the multivector again, which
classifies each selected object on each call.

**The placements of a frame live in its frame arena.** The desktop carves them first from
`ARENAS_FRAME` at each turn (`turnFrame`), and draw scratch after them. The page turns two typed
blocks (`PLACEMENTS_FRAME`) as each build opens, because the JS backend cannot carve typed memory.
Both read the frame through `placements`, and the frame before through `placementsPrevious`, for
work across two frames. A handle dead or newly born in that frame holds nothing meaningful there.
The Architect set this design on repository issue 556.

The desktop turns its frame arenas after the events and before the frame places. So a handler
between two frames reads the placements of the last frame, which it picks against. Every path that
turns them places straight after, the capture of the storyboard included. Rejected: one fixed array,
which the next frame overwrites. Cost: a second block of placements on each front-end, 645,120 bytes
on the desktop (Memory and allocation).

**A type, and no length, says whether a reader holds the placements of a frame.** A reader takes
`PlacementsWhole`, with one placement for each handle, so no walk to the bound reads past its end. A
reader that can also place what it reads takes `PlacementsHeld`, which is that type or
`PlacementsNone`. The compiler selects the form (IV.8). Rejected: any array, whose length chose it.

**One frame classifies each live object once, its overlay included.** `kindInto` tallies each
classification while a reader counts (Algebra boundary). `driveClassifiedOnce` counts one frame of
the page, from its build to the placing of its menu, at the largest demo. It counts with nothing
selected, one object of each kind alone, every object, a hovered point, and a left drag that orbits.
Each frame must read 5,038, and the hover pick none.

**Placing tests the horizon once for each object.** `readLineInto` and `readPlaneInto` ask
`isHorizon` once, and hand the answer to each read through twins that `boundary` keeps private. So
no caller hands in an answer that disagrees with its value. A plane reads its support once, and
spans its frame about it. The cost of one test is unmeasured here.

**A placement is written into its slot field by field** (`tessellate.placeInto`). On the JS backend,
a placement or an `Option` built and assigned is one `nimCopy`, and a point placed that way costs
about ten. `kindInto` and `positionInto` classify a multivector and read a point the same way. The
two copies left for each point are inside `grade`, in the library. The diagnostics tree has a row
for placing, `objects placed`, so the prologue row stays what the camera and the aim cost.

**What the largest demo costs a frame.** The build of a frame alone reads 382 to 419 ms with every
object selected, and 7.9 to 8.4 ms with none. Measured on 2026-10-06 over 10 frames and 6 times 300,
on the real clock, at 1200 by 900 px under SwiftShader.

**The overlay asks the browser for a size twice in a frame, whatever is picked.** `refreshOverlay`
reads the size of the view before it changes anything. It then stages every outline and name,
measures all names at once, and places them. Each read between two changes has the
browser lay out the whole overlay again.

With such reads, three frames with every object of the largest demo picked took 32.2 s, over 56,801
layouts. They take 1.4 s over 11 (2027-01-01). `driveClassifiedOnce` refuses more layouts than one
picked object costs.

**What a frame costs, held and built.** Measured on 2026-10-05 on one delegate, under the lock of
the gate, by a harness that is not kept. It drives the page at 1200 by 900 px under SwiftShader,
with antialias, and times 6 s of frames for each scene. An orbit turns the camera 0.004 radians in
each frame. Three pairs ran in turn: `a1702384`, which held a still frame, then this design. The
figures are ranges over the three, in ms of the frame callback:

| Scene | Median, held | Median, built | Slowest tenth, held | Slowest tenth, built |
|-------|--------------|---------------|---------------------|----------------------|
| Opening scene, still | 0.7 to 0.8 | 0.9 to 1.0 | 1.0 to 1.2 | 1.4 to 1.6 |
| Opening scene, orbit | 0.9 to 1.0 | 0.9 to 1.0 | 1.4 to 1.7 | 1.3 to 1.4 |
| 5,038 objects, still | 1.0 to 1.2 | 9.4 to 12.7 | 1.4 to 1.7 | 14.8 to 17.6 |
| 5,038 objects, orbit | 1.9 to 2.1 | 10.1 to 15.3 | 3.2 to 3.4 | 15.8 to 17.4 |

At 5,038 objects a still frame and a moving frame cost the same. Most of either is the placing side
of the whole scene through the library, as the `objects placed` row shows. The held still frame read
1 ms because it did none of that work.

The desktop runs `--timings` for 300 frames, in three pairs, on the `desktop` build without
`-d:release`. At 5,038 objects it places each object once, where it classified each one three times.
So its median frame reads 68.3 to 71.5 ms against 83.6 to 83.9 before, with the same 27,167
vertices. Placing and tessellating read a mean of 7,030 to 7,353 µs, against 14,994 to 15,079. At
the opening scene the furniture is built in every frame, so they read 73 to 80 µs against 42 to 44.
The median frame there reads 4.63 to 5.63 ms, against 4.66 to 5.01.

*Checked.* Verified: the suite runs on both backends, so it exercises the guard rather than trusts
it (Testing). Verified by a compile, 2026-10-02: a `func` that calls `timings.nowMilliseconds` on
the JavaScript backend is refused as `can have side effects`, and compiles without the mark.

Verified by driven check:

- a still camera builds its scenery on every frame, the same each time, and a moved camera too;
- a still camera over a still scene builds its whole records on every frame;
- every edit reaches the canvas, and the frame after an undo draws the scene that it restored;
- the copies, multivectors and motor lifts of a frame, which Algebra boundary and Camera hold;
- one frame of the page classifies each live object once, in each state that it counts.

Verified by the measurements above, and by `suites.nim` on both backends: the placements that
`placeInto` writes give what `placeObject` gave. Each reader answers alike from the placements of a
frame and from placing each object, `anchorFor` among them. Verified by `suites.nim`: each shared
reader refuses a sequence of any length, and a short array. Each exit of placing tests the horizon
of its object once at most. A line and a plane through the origin are among them, and each lands
where the reads alone land. Assumed: that no edit of the desktop lands between `placeEdited` and the
emission of its frame, which no check drives.

## Scene storage

`Scene` (`scene.nim`) is a fixed-capacity arena, held as a structure of arrays. They hold
geometries, labels, inks, visibility, liveness, birth stamps, creation ordinals, placing stamps,
anchor overrides and radii. A handle addresses each object, and `addObject` assigns it once, and
nothing moves it after. Free handles thread onto an intrusive singly-linked free list, so an add and
a remove are both O(1). The next add takes the handle freed last. `OBJECTS_MAX` is 5040 and
`LABEL_MAX` is 40, and a build can set both.

A constant that no build sets takes no `{.define.}`, because each setting is one more build that
nobody tests. The decimal places of the suites keep theirs, since Article IV.5 asks for it.

So **a handle number stays valid until its object is removed**. Rejected: a shift-on-delete array,
where a removal renumbers every cross-frame index that a caller holds.

**`Scene.bound` is the highest handle that was ever occupied**, and every walk of a frame runs to it
rather than to capacity. It only rises, so a walk to it is safe. Three walks run to capacity,
because their subject is how much room is left. They are the free list and the two object-pool
strips, which the doc comment of `bound` names.

A walk to capacity over the five objects of the opening scene costs less than the 0.1 ms that the
clock of the page resolves. With every walk run to capacity, the still frame read a median of 0.6 to
0.7 ms, as the build that walks to `bound` does. So no speed check can hold that fault.

**`Scene.revision` counts the edits, and every writer sits inside `scene.nim`.** No geometry
accessor returns a `var` or a location, which would let a caller write with nothing recorded
(Algebra boundary). Undo, redo, clear and every load replace the whole scene through `restoreFrom`.
That call issues a revision **newer than every revision it ever handed out**, which is
`max(live, snapshot) + 1`. Rejected: the count of the snapshot plus one, which a state between the
two already wore. A reader keyed on it then takes the new scene for one that it read.

**A placement falls out of date one handle at a time.** `Scene.revisions_placing` stamps each handle
at the edit that last changed it, and `restoreFrom` stamps every live handle of the snapshot. Every
frame places every handle (Render paths). A reader between two frames, after an edit that the frame
has not placed, places only the handles stamped later (`placeStamped`).

**The record of the creation order is explicit** (`orders`, `count_created`, `handlesCreated`), and
nothing infers it. Handle order stops being creation order as soon as anything is removed. Rejected:
a sort by `born`, which fails on three counts that all occur. Two objects added in one frame share a
clock reading. The `born` of a replayed object is stamped into the future, and the `born` of a
reused handle is stale until something overwrites it.

`handlesCreated` is a heap sort. At 5,038 objects an insertion sort makes 12,688,203 comparisons
where handle order is the reverse of creation order, and the heap sort makes 104,039. A scene takes
that order where every handle is freed in rising order and then filled again. On the demo as it
loads, handle order is creation order, and the two sorts make 5,037 and 113,106 comparisons. The
panel of the desktop caches its answer against `scene.revision`. A sort in every frame was 98% of
the CPU frame of the desktop at 5,038.

**`LABEL_MAX` counts bytes, so a label is cut on a character boundary and says that it was cut.**
`format.appendChars` copies a UTF-8 sequence only where all of it fits, and `scene.toChars` rewinds
far enough to append `…`. Otherwise a 3-byte operator glyph that straddles the limit leaves invalid
UTF-8, which the JS backend percent-escapes into a name (`%e2%8a`).

`Object` is a handle, and not an assembled copy. Under `nim js` it holds the `Scene` by value, so
the loops that run for each frame use the accessors that take a handle instead.

*Checked.* Verified by `suites.nim`: a handle stays across a removal, and the next add takes the
handle freed last. `handlesCreated` holds over a scrambled arena of hundreds. `revisionPlacingAt`
stamps one handle for each edit, and every handle after a restore. `restoreFrom` lands on a revision
that no earlier state carried, and a label cut never splits a character, at any buffer size.

Verified by driven check: the frame after an undo draws the current scene, and not the previous one.
Verified by measurement on one delegate on 2026-10-04, under the lock of the gate, by builds and a
counter that are not kept. A build that walks to capacity drove the measured page 3 times, and the
build without it 11 times. A count over the largest demo on the C backend gave the comparisons.

## Memory and allocation

The interactive render loop allocates nothing. `format.nim` wraps the C `snprintf`, so the number
formatting of each frame writes into stack buffers. Message building that a button drives still uses
`strformat`, once for each click, since the result must become a `string` for `addObject`.

`arena.nim` holds a plain `array[N, byte]`, which `push[T]` carves and `reset` reclaims. The desktop
holds its memory in three regions, which the Architect set on pull request 565:

| Region | Capacity | Backs | Reclaimed |
|---|---|---|---|
| program arena | `CAPACITY_ARENA_PROGRAM` 271 MiB | readback, GIF frames, export scratch | never |
| frame arenas | `CAPACITY_ARENA_FRAME` 886 KiB × 2 | placements, then `DrawScratch` | in turn |
| object pool | `sizeof(Scene)` 1.15 MiB | each object, by its handle | by handle |

**Every byte count that a reader sees is in KiB and MiB, as IEC 80000-13 names them.** Each one
divides by 1024 or by 1048576. That holds for the memory rows and the pool line of the window, and
for the heap row of the page. A `KB` or `MB` there reads as thousands, which the count is not. The
pool line puts its figure for each handle on a line of its own. The longer unit then stays inside
the panel at a full pool.

The storyboard run sizes the program capacity from its own `arena.used + bytes_needed`, and not from
a round number. The **frame arenas** reclaim on the way *in*. What one frame assembled stays
readable through the next, while the block that it moves to starts empty.

**The scratch of an export is one stretch of the program arena.** It is carved once, and each export
overwrites it from its start. At most one export runs in a frame, and each one finishes inside its
own call. Rejected: an arena for exports alone, which adds a fourth region for no gain. Rejected:
the scratch in the frame arenas, where each of the two would reserve it for a turn that an export
never uses.

Cost: 92 MiB that the program arena reserves for the whole run. The system hands out a page of it
only once an export writes there.

**An image holds as many pixels as 5120 by 2880 at most**, and the readback and that scratch derive
from the two bounds. That covers a screen of 5K, upright or not. A larger window gets a refusal in
words. Rejected: an assertion, which stopped the program and took the scene with it.

A frame carves 666,728 bytes sixty times a second: 645,120 of placements and 21,608 of
`DrawScratch`, as `sizeof` reads them. That is also the peak of each frame arena, since a frame
carves each once. The largest carver of `DrawScratch` is the `LINES_GRID_MAX` chords of one lattice
family. The capture loop of the storyboard turns the frame arenas over in its own `renderAt`. Each
frame arena is one placement for each handle and 256 KiB for the scratch, which is 907,264 bytes at
5040 handles. A static check holds that both fit, and that a placement holds no reference, since
carved memory is never traced.

The placements stand twice on both front-ends, for this frame and the frame before (Render paths).
That is 128 bytes for each of 5040 handles, or 645,120 bytes for each block. On the desktop both
blocks sit inside the frame arenas, and `BYTES_MEMORY_TOTAL` counts them there.

**The object pool is the arena of `Scene`, with a free list** (Scene storage). Cost: the whole pool,
1.15 MiB, at any count of objects, and a copy of it in each step of the undo timeline.

**The undo timeline is the largest reservation that the binary makes.** A `Scene` at 5040 handles is
1.15 MiB as a C struct, which `sizeof` reports as 1,204,616 bytes on the release compiler. A `Step`
is a `Scene` beside a `Camera` of twelve floats, eight of them the motor, and `CAPACITY_HISTORY` is
32 of them. They reserve 36.8 MiB, which is 38,549,528 bytes, against 3.1 MiB for both mesh sets.

In Chromium 153 the same timeline holds 80.0 MiB of the JS heap, in 1.5 million of its 2.2 million
objects. The depth stays at 32, because an edit costs nothing for each step (Undo/redo), so what
remains is a flat reservation. The lever is linear, at about 1.15 MiB of address space and 2.7 MiB
of JS heap for each step. `BYTES_MEMORY_TOTAL` counts it, because a figure that leaves out its own
largest term is worse than no figure.

**Each full collection of the page traces the timeline.** A forced full collection takes 39.5 ms at
32 steps and 11.9 ms at 2 steps, as the median of 9, on the opening scene. So the timeline triples
the cost of each such collection. A collection that runs as its own task of 50 ms or more reads as
`tasks` without `script` on the slowest frame (Diagnostics). One inside a callback of the page reads
as the time of the page.

The LZW dictionary of GIF is a fixed open-addressed hash table, with `CAPACITY_DICTIONARY` at 8192
and multiplicative hashing after Knuth. It is not an arena, because it probes at random within a
frame rather than appends by bump alone. **LZW early change**: the format widens the code size one
symbol earlier on a decode than on an encode. A decoder written from scratch in the suite
round-trips a real frame past the point of growth.

*Checked.* Verified on 2026-10-06 by `xvfb-run -a binaries/pga_visualiser --storyboard:<dir>`: 12
PNG frames and a GIF go through the export scratch in one process. With its overwrite taken out, a
later PNG asks for more than that scratch holds, and the arena stops it. Verified by `suites.nim`:
the frame arenas keep the bytes of the last frame, and the GIF round-trip holds. Verified by
`sizeof`: the sizes of the struct and of the timeline, and on 2026-10-06, 128 bytes for a placement
and 21,608 for `DrawScratch`.

Measured on 2026-12-18 at `73c713be`, in Chromium 153 with exact memory figures, after forced
collections. On the opening scene the live heap is 115.0 MiB in 2,222,747 objects at 32 steps. At 2
steps (`-d:visualiser.history_capacity=2`), it is 35.0 MiB in 709,938 objects. The live heap of the
largest demo grew 0.20 MiB over 11,000 still frames, so no leak shows while the view holds still.

## Colour palette

Five hues are assignable, `Rose`, `Copper`, `Olive`, `Jade` and `Cobalt`, beside `Backdrop`,
`AxisX/Y/Z`, `Grid`, `Guide`, `Outline` and `Invalid`, in one `Ink` enum (`mesh.LUT_RGBA_BY_INK`).

**`Invalid` is a reserved magenta**, so a reader who sees it knows that an object is wrong. The drag
band wears it over a pair that makes nothing (Interaction model), and nothing else does. The
interface never leans on it alone, because magenta reads as *blue* under deuteranopia, and the
preview also fails to appear beside it.

The reservation cost three hues. `Violet` and `Cerise` measured CVD ΔE 10.2 and 8.3 from magenta. An
earlier, darker `Cobalt` still measured **6.6**, because blue and magenta converge under
deuteranopia. So `Cobalt` is derived lighter and bluer (`#5b90c7`), which reopens the pair to 14.4.

**Do not fill the rest of the arc back up to eight.** A set of seven hues put `Olive` and a new
yellow-green at CVD ΔE 0.4, and two blues at normal-vision ΔE 5.6. The axis hues flank the reserved
arc on both sides, and leave one warm arc and one cool arc, 162° in total. Five hues are what fits.

**A structural ink is never offered as the colour of an object.** `mesh` names the boundary once,
in `INK_CATEGORICAL_FIRST`, `COUNT_INK_CATEGORICAL`, `inkCategorical` and `categoricalIndex`, and
both pickers and `inkCycled` derive from it. The structural inks are declared first and the
categorical run last, so the run is one block, which a `static: doAssert` on the count holds.

The suite `Mesh` measures each floor below on every run, from `LUT_RGBA_BY_INK` itself.

1. Every pair among the five clears normal-vision ΔE ≥ 15 and ≥ 20° of hue. Lightness can never
   stand in for a difference of hue. `Jade` against `Copper` at CVD ΔE 7.6 sits inside the band of 6
   to 8, which is legal with a secondary encoding. Shape and screen position are that encoding.
   `Rose` sits at contrast 2.77 against the backdrop, under 3:1, and its row label is always present
   as the relief.
2. Axis safety. Each hue clears ≥ 20° and a lower floor of ΔE 4.0 against `AxisX/Y/Z`, so nothing
   mistakes a thin line for a filled object. That floor is looser than the object floor on purpose,
   and it is what freed most of the wheel. One floor for everything crammed every hue into an arc of
   teal, blue and violet.
3. Each hue clears CVD ΔE ≥ 13 from `Invalid`. The worst are `Cobalt` at 14.4 and `Rose` at 15.2.
4. Furniture clears ΔE ≥ 8.0 against `Backdrop`. The axes land between 15.8 and 25.3.

**The one declared exception.** `Jade` and `Cobalt` separate by only **3.7 ΔE under tritanopia**,
and the project carries that rather than repaints. The pair clears 12.7 under red-green deficiency
and 15.8 to typical vision. Tritanopia affects fewer than one reader in ten thousand, and every
object carries shape, position and label.

The floors were measured under **Machado, Oliveira and Fernandes (2009) at severity 1.0**, on linear
light and clamped into gamut. ΔE is distance in OKLab scaled by 100, and hue is the angle in OKLab.
The model is part of the standard, so the suite holds it to six figures of the prototype: 14.4,
15.2, 7.6, 3.7, 12.7 and 15.8. A CVD ΔE is the lesser of protan and deutan, and tritanopia is
measured on its own.

**Axis colours are dimmed and desaturated at compile time** through `axisTinted`, from
`MUTE_AXIS_TOWARD_GREY` at 0.45 and `SCALE_AXIS_LUMINANCE` at 0.50. The floors settled them, and not
the eye. A luminance of 0.62 read well and *failed*: the green and blue axes fell to 3.5 and 3.3 ΔE
from `Rose` under red-green. `AxisZ` leans 2.6° of hue from standard blue toward violet, at the same
lightness and chroma, so `Cobalt` clears it by 20.4° and not 17.0. Rejected: a turn of `Cobalt`
3.3° toward cyan, which narrows the declared exception to 3.5.

`Ink.Outline` is kept although nothing draws with it. To remove an entry next to the categorical run
shifts every later ordinal and corrupts the colours of a saved scene file. **Seed hues** are not
arbitrary: `ground` keeps the olive of `INK_SEED_GROUND`, and `o` the copper of `INK_SEED_ORIGIN`.

*Checked.* Verified by `suites.nim`, suite `Mesh`: every floor above, the exception at no less than
3.7, and those six figures within their rounding. Verified by the `check_palette` of the prototype:
the figures of rejected hues, and the failures of the seven-hue set and of the one floor. Verified
by a render: the axis dimming, and that a grid alpha of 0.55 read as absent (Geometry and drawing).
Verified by Nim probes, 2026-12-10: the axes against the backdrop, both turns, the contrast of
`Rose`, and that CIE76 and CIEDE2000 miss the figures. Assumed: the prevalence of tritanopia, from
the literature.

## Geometry and drawing

**Plane.** A solid rim (`RingRecord`) with a flat translucent fill (`DiscRecord`, `ALPHA_VEIL` at
0.16), and no crosshair, no grid and no normal shaft. The radius is fixed at `EXTENT_PLANE`, 8 world
units about the anchor of the plane. It is a rendering choice in `mesh` and `picking` alone. Every
construction path reads the full `Multivector`, so a meet lands correctly far outside the drawn
disc. Rejected: a radius that scales with the camera, which resizes a plane as the camera orbits.

**A meet is read back as the point that it names before anything asks a signed question of it.** The
weight of a meet carries the orientation of the crossing, and `unitize` divides by the *norm* of the
weight, so that sign survives. `depthAgainst` is linear in its point. A meet passed on as it came
therefore reports its depth **negated** on every plane met from behind its normal. Such a plane
picks at 0 of 462 sampled pixels, while the ground plane hides the fault.

**Line.** Two segments meet on the line at its point nearest the eye. Each runs out to one of the
two vanishing points of the line, `eye ± radius_horizon*axis`. A vanishing point is a property of
the *eye*, which forces this shape. An end anchored at a fixed reach from the support stops short of
it, by about 6.7° for a support 40 units out.

Each segment lies in the plane through the eye that contains the line. The pair therefore draws over
the true projection of the line, within 1e-16 of screen skew. That skew holds only while the
near-plane crossing is stepped from the end that it stands nearer (Records and shaders). Stepped
from the far end, the two halves part on screen. The far ends sit off the line along the view ray,
so occlusion is approximate there. `picking` tests both halves through `clipToEyeSide`, a near-plane
clip written by hand, because this reach puts an endpoint behind the eye.

**The halves meet where the line passes nearest the eye.** The image is the same from any point of
the line, so the point only sets what a float32 record holds. Records hold places about the view
origin, near the eye, so that point holds the line best where it passes close. `picking` and
`isLineShownCentrally` test the same halves.

Rejected: the support, which a line picked far off has 4.7e6 units behind the eye. A record stepped
from there loses the line where it passes the eye, 1e-8 off. On the page that line then ran about
30° off its own image. Rejected: the point nearest the pivot, which a zoom out stands 100,000 units
off. A line 0.01 beside the eye then runs 75 px off its image, and 425 px with the pivot a million
units off. The suite case in the checked list reads both under that rule.

**Horizon objects are drawn as sky.** A horizon point is a fixed star at `eye +
radius_horizon*heading`. A horizon line is a great circle about the eye. A horizon plane is a
full-sphere dome (`DomeRecord`, `ALPHA_VEIL_SKY` at 0.22), and not a hemisphere. An orbit view sits
elevated and tilted down, so a dome cut at the horizontal loses sky that the camera sees. All three
are anchored to the eye in every frame.

**Draw-order invariant.** Translucent veils blend in scene order with depth writes off. So
`assembleMeshes` and `bridge.nimBuildFrame` insert the dome of any visible horizon plane **first**.
The fill of an ordinary plane then blends over the sky, whatever handles they occupy.

**Muting.** `mesh.muted()` blends toward the luminance of the colour itself (`MUTE_DESATURATION`
0.6), and `FRACTION_DIMMED_ALPHA` is 0.55. Rejected: `Ink.Grid` in place of the colour, which makes
a muted object read as the grid.

**Draw sizes live in `mesh.nim`, not `renderer.nim`.** They are `DIAMETER_POINT_LEAST` 6.0,
`WIDTH_LINE_OBJECT` 2.5 and `WIDTH_LINE_FURNITURE` 1.5, in framebuffer pixels. A `static: doAssert`
holds that object lines exceed furniture lines, and `outline` derives every clearance from them.

**Every point has a radius in world units, and is drawn in perspective.** `Scene.radii` holds one
radius for each handle. `RADIUS_OBJECT_DEFAULT` is 0.08, what a nine-pixel sprite spans at the
opening camera, so an old scene opens looking as it did. Both editors carry a `size` field, held by
`radiusHeld` from `RADIUS_OBJECT_LEAST` 10⁻⁹ to `RADIUS_OBJECT_MOST` 1e6. The model refuses zero
outright. The drag widget of ImGui reads *no upper bound* as *no bounds*, and bounds the drag alone.

A point crosses the wire as one record (`Vertex`), and both front-ends draw it as an **instanced
camera-facing quad** from `mesh.pointCorners`. The vertex shader takes `radius = max(own,
½·DIAMETER_POINT_LEAST·world_per_pixel)` at the depth of the point, and the fragment stage discards
outside the unit circle. The rule is stated once in Nim, as `radiusDrawnAt` and `radiusPixelsAt`,
and `shaders.SOURCE_VERTEX_POINT` is its copy in GLSL. So the size is *fixed in the world* and
shrinks with distance, and a floor of six pixels keeps a distant star a readable dot. That floor is
the one departure from pure perspective, and it keeps 4,900 catalogue stars visible. Pick, outline,
cull and framing all follow the drawn disc.

  **What is under the pointer is what is picked.** Take the cursor inside the drawn disc of some
  point. The nearest such disc to the eye then wins over every point that the cursor is not inside,
  however near their centres. That is the `consider` of `picking.pickWalk`. Rejected: distance to
  centres alone, which lets a background star win through the disc of a planet.

  A point covered by a nearer disc that is narrower than a fingertip is still a rival to the crowd
  rule of touch. One covered by a body as wide as a fingertip is not (`isHidden`). The walk keeps
  the nearest eight discs of that width under the cursor (`Hiders`) as it goes. Past eight, the
  count of rivals can be too high and never too low, so a drag can refuse. The winner stays exact.

  Depth in the point branch is read off the homogeneous weight of the projection
  (`depthAlongSight`), so the branch builds nothing for each point.

  **Cost, under SwiftShader.** Every CPU phase is unchanged within noise against sprites. With the
  cull off, the p50 of the whole frame at the largest demo rose. It went from a range of 53 to 55 ms
  to a range of 103 to 108 ms. The hypothesis is overhead for each instance in the software
  rasteriser. **Unmeasured on a device**, and the `render` row of the drawer is where it shows.

**Every point is shaded as a sphere lit from world-up.** The light is `camera.UP_WORLD`, one
direction for every point. The vertex shader on both front-ends turns it into the basis of the
camera, as the z components of the three axes. The fragment stage applies Lambert over an ambient
floor, `FRACTION_AMBIENT_SHADE` at 0.25. The underside then still reads as a body in its own hue,
rather than a hole in the field.

Nothing in the scene carries a light, because shading is presentation that gives a disc its sphere,
and not a property of any object. Rejected: a point that shines on the others, as format versions 5
and 6 carried, under which that point itself drew flat. The saving is three floats fewer for each
point record, and no relighting pass for each edit.

**Furniture**, the world axes and the lattices on selected planes, reaches `extent_furniture`,
which is `FACTOR_CLIP_FAR` orbit distances. It is drawn as **fog about the eye**, not a halo about
the origin. A halo makes the origin a place the reader may not leave. It is not the far clip, which
also reaches the farthest object of the scene. The demo reaches millions of units. A lattice sized
to that puts its cell at a hundred thousand, with no line under any camera in the system of Sol.

**The world rules no ground.** Its origin is Sol, and no plane through it is anybody's floor.
`framing.addLatticesPicked` rules the visible finite planes that are selected, and the grid chip
turns those lattices on and off. `tessellate.addLattice` lays lines in the plane's own frame
(`boundary.frame`), on multiples of the cell from its anchor, the foot of the world origin. So a
plane whose normal is a world axis is ruled along the other two, and its lines stay where the world
puts them. Rejected: a grid on `z = 0`, which read as a floor in a scene that has none.

**The last 20 picked planes are ruled, and no earlier one.** `framing.LATTICES_MAX` follows from the
store of ribbons and the lines of one lattice, with the axes after them. Without it, `select all`
over 22 planes overflows the store from just under 320 units, where a lattice has most lines. That
ends the window, and stops the page. The bound counts planes and not lines, because the lines
change with the distance, and grids would come and go as the camera moves. The last ones are ruled
so that a new pick always shows its grid.

The fog holds full strength within `FRACTION_GRID_FADE_START` at 0.06 of the extent, and is gone by
`FRACTION_GRID_FADE_END` at 0.20. Those are 1.14 and 3.8 orbit distances. At 0.03 and 0.12 the
lattice at the pivot reads as absent.

The fade runs in the fragment shader against the own world position of the fragment, and holds to
`alphaGridFade` as its reference. A `fog` flag on each record says who fades, so furniture and scene
ribbons share one buffer. `addLattice` lays one record for each line, inside the disc that the fog
leaves on the plane (`radiusOnPlaneFor`). A lattice through the world origin skips its two lines
along the world axes, which coincide with the axes.

**`driveGround` counts the lines that the uploaded records lie on.** Two records lie on one line
where they run one way, at a sine under 0.001, and stand under 1 unit apart. That is a tenth of the
least cell. A line cut into pieces faded apart lays several records on one line. That fault read
26.1 ms of moving grid at 300, against a bound of 26 ms. Cut in two, it lays 482 records on 242
lines there, which the cap of 482 in `driveSceneryBound` allows.

**The cell is `SIZE_CELL_GRID` at 10.0, at every reach that a reader works at.** A cell that walks
with the reach re-scales the plane under a reader as they dolly, and a fixed cell is a ruler. Ten
rather than a hundred, by a render of both. At the opening reach of about 72 units, a hundred-unit
cell put at most one line in view.

`CELLS_GRID_HALF_MAX` at 120 bounds the lines laid, which is `LINES_GRID_MAX` at 241 for each
family. It is **spent on the cell, and not on the reach**: `sizeCellGridFor` steps the cell by
**decades**, from 1,200 units of reach. Decades nest, so a step coarsens what is drawn without
moving a line that the reader was measuring against. Rejected: a cut of the *reach*, which leaves a
camera past 1,200 units with the lattice stopping short.

`addLattice` dims the lattice by `ALPHA_GRID` at 0.75, because 0.55 read as absent. **The world axes
are reference**: they fade and cut off on the schedule of the lattice, so all the furniture ends at
one horizon. Unfaded, an axis is the brightest mark in any frame, and reads as a drawn line.

**The scale bar is the main instrument**, at the bottom left of both front-ends. It draws a length
of the world at its true screen length, with the length written under it. `camera.rulerFor` measures
at the depth of `scaleLocal`, which the frustum and the furniture read. `mesh.spanRulerFor` steps it
1-2-5 by decade to land at or under `PIXELS_RULER_WANTED` at 130 px, as a map scale does. Rejected:
the depth under the pointer, which changes the claim over a still view. Rejected: one grid cell,
which ran 11,983 px at orbit distance 3.

`wording.appendRuler` writes the label for both front-ends. The page reads the bar through
`nimRuler` and `nimRulerReading`, in CSS pixels, and in each frame that moves the view. So both take
the length off the scale and the angle of the view, and build no other reading for it.
**The drawer draws over it** (`z-index` 3 under the 4 of the drawer), and does not hide it. The bar
reads once the reader closes the panel.

*Checked.* Verified by `suites.nim`:

- a meet far outside the drawn disc, from both sides of one plane;
- both halves of a line pickable;
- a line beside the eye stays within 0.5 px of its image, the pivot 19 to 4.7 million units off;
- the dome of the horizon plane inserted first;
- the segment count of the great circle after the eye cut;
- the fog radii at an eye inside its own fog;
- a star behind a wider disc unpicked with one rival, and a moon in front of it picked with two;
- a tilted plane's lattice lies in that plane, on multiples of the cell along its own axes;
- a horizon plane, a point and a hidden plane get no lattice, and a label reads "1 unit".

Verified by driven check:

- the plane pick from either side, with a canvas sweep for a pixel that picks the plane it built;
- the scale bar's length against its label at 19 and 4,000 units, layered under the open drawer;
- no lattice with nothing selected, and a selected plane ruled at every distance from 19 to 10⁶;
- one record for each lattice line at each of those distances, 382 on 382 at 300;
- forty-eight hover samples across the disc of Jupiter, which find nothing deeper;
- the upper half of a wide disc brighter than its lower half on the page, which is world-up on
  screen from the opening camera.

Assumed: the fade fractions, the cell size, the lattice alpha and the axis dimming. They were
chosen by eye on a render, and no check holds them. The occlusion error at the far ends is assumed
to be tolerable, and is unmeasured.

## Camera

`camera.nim` holds an orbit camera. The opening placement is `initCameraDefault`, which both entry
points and `home` read with the frame that they draw. Its eye stands along (10, 15, 6) from the
pivot at (0, 0, 1). A frame at least as wide as tall puts it at (10, 15, 7), 19 units out.

**A narrow frame opens farther out.** The field of view is vertical, so a frame narrower than tall
shows less across. The eye stands out along the same line until a sphere of `RADIUS_OPENING`, 8.6
about the pivot, spans `FRACTION_OPENING`, 0.92, of the width. The rim of the ground reaches 8.53 of
it, and the points stand within 5.6. An upright phone of 393 by 852 px opens 49.7 units out, and 768
by 1024 px opens 31.3 out. Height never decides, because the seed scene is flat and seen from above,
and fits at 19 units on every frame tried.

The frame is read at open and on `home`, and never between. Rejected: one farther eye for every
screen, which leaves the scene a quarter of the height of a desktop window.

**The stance is one rigid motion and one depth.** `Camera.motor` carries a reference stance to where
the camera stands, and holds where the eye is and which way it faces together. `depth_pivot` says
how far along the sight line the pivot stands. Everything else is read back: the eye, the three
axes, the pivot, and both orbit angles. A value stored beside the stance can go stale against it.

The dolly slides the eye and names the new distance to the pivot, and the pivot follows. So
`repivotToDepth` is one assignment, and `travelToward` needs no pivot arithmetic.

The reference stance puts the eye at the world origin, with `RIGHT_REFERENCE` at +y, `UP_REFERENCE`
at +z and `FORWARD_REFERENCE` at −x. Rejected: OpenGL's reference triple, which puts a fixed 120
degree turn in every construction for no gain. `initMatrixView` reads the axes, and never the motor.

**An eye and a pivot name a stance, and no angle does.** `motorFacing` builds the motion as three
motions, and the first two turn about lines through the reference eye, so neither moves it:

- a turn about the line along +y, by the rise of the heading;
- a turn about the line along world up, by its bearing;
- a slide of the reference eye to the eye.

The heading is the difference of the two points, and its rise and bearing are read out of its inner
products with the reference axes. The stance is level, with its across axis horizontal. A heading
along world up has no bearing and turns by none, so the frame stays orthonormal, and nothing clamps.
`stanceFacing` adds the distance to the pivot, which is `distanceBetween` the two points. Rejected:
a stance named by pivot, distance, azimuth and elevation, which carries no roll and collapses at the
pole. It needs a clamp, `ELEVATION_LIMIT`, that the motor never needs.

**The azimuth reads back in (−π, π].** It comes off the sight direction through `arctan2`, which
bounds it, and the reading of the panel wraps there too. The ease drives from stored stances rather
than from the camera (`CameraTween`), so the wrap does not reach it.

**The frame needs no clamp.** Three reference directions carried through a rigid motion stay
orthonormal and weightless, so no join can refuse and no antidual sign needs pinning. Rejected:
joins against world up, which collapse as the sight axis nears it.

**Every verb composes the motion, `orbit` included.** `orbit` turns about two lines through the
pivot, along the camera's own up and its own across. `look` turns about the same two through the
eye. A roll survives it.

The axis of each turn is the camera's own, so the orbit of a mouse reads as a trackball, not a
turntable. The azimuth is not linear in a horizontal drag off level. Two thousand steps of one angle
still compose to one turn of their sum, because a turn leaves its own axis standing.

**The motor is eight named floats, and not a `Multivector` field.** Eight floats in one object cost
what the three of a `Position` cost. The JavaScript backend copies a `Camera`, motor included, where
a routine returns it, stores it or binds it to a `var`. It copies none at a call (`STYLE.md` §7), as
`nim js -d:release` of `bridge.nim` shows on 2026-12-12. `boundary.nim` lifts the floats where the
algebra runs, once for each frame, not for each object. `picking.pickWalk` derives the eye and frame
before its walk, and `drawExtentFor` hands every reader one extent, as `mesh.directionAcross` does.

**Each frame reads the eye and frame once, and again only where the hold moves the camera.** Each
front-end calls `moveOriginView` after the ease moves the camera. It moves the view origin to the
eye, and reads the eye and frame about it off the same lift (Origins). It hands both to the near
reach and the extent, which the aim reads, because each read of `eye` or `frame` lifts the motor
again. A hold of the aim can move the camera, so a front-end reads again only where the motor moved.
The frustum and the transform read that second read, so a frame culls and draws from one stance.

The frustum takes the field of view and the height from the extent, and no hold moves either. Its
near and far depths read the local scale that the near reach of the first read sets. Rejected: the
first read for the frustum or the transform. It is the stance that the gesture asks for, before a
hold of the aim moves the camera. Points at the edge of the frame then go out while two fingers
spread at the floor of the frame rule (Framing). They come back when the fingers stop.

**The overlay shares its extent within a frame by what the camera holds, and never by what it reads
out.** The browser's `SettingsOverlay` takes the view origin, the motor and the depth. Those are the
stance itself, so two readings that agree on them agree on the eye, every axis, the pivot and both
angles. Rejected: a key built from the pivot and the two angles, which derives the eye and the frame
for each field it reads. `ensureViewOverlay` runs for every overlay call, so such a key costs about
eighteen sandwiches to decide whether to skip four. `drivePinAnchor` allows an anchor lookup 15 µs.

**The field of view is held inside 10 to 120 degrees.** `fieldOfViewHeld` holds
`DEGREES_FIELD_OF_VIEW_LEAST` and `DEGREES_FIELD_OF_VIEW_MOST`, and both fields write through it,
typed or dragged. Rejected: bounds on the widget alone, which a typed entry passes in Dear ImGui.

Verified by `--drive-fields` and the page's `driveFieldsHeld`, 2026-10-22. A field of view of 200
read 120, and 1 read 10. A distance of 0 or -5 read 10⁻¹³, the near limit, and an empty field kept
a typed 7. On the code of `main` at `85ccefc1`, the page took 200 and 1 as typed, and read 0 and an
empty field as 0.1. The desktop took a typed 200 too.

**One transform serves the GPU, the picks and outlines, about the view origin.** Its translation is
the remainder of the eye about that origin, under half a world step. `Matrix4` stays in doubles,
since picking reads it on the CPU. Rejected: a moving world origin, which rewrites every stored
multivector each frame. Wheeled out to 3 × 10¹⁹ the view empties to a speck, and `home` returns.

**Clip planes follow the orbit distance, and nothing clips at the far bound.** `FACTOR_CLIP_NEAR` is
1/400 of the orbit distance, and `FACTOR_CLIP_FAR` is 20 times it. Where the distance of the eye to
the origin plus the reach of the scene is farther, that answers instead, times `MARGIN_REACH_FAR` at
1.05. Both are derived, and never stored. The projection has no far plane: its depth climbs toward 1
− `SLACK_CLIP_FAR`, which is 1/1024, and never reaches it.

Rejected: `(f + n)/(f − n)` with the far plane at the reach of the star field. It sat the farthest
stars and the dome within two float32 ulps of that plane. The rounding of an Android GPU clipped
them, so points flickered as the camera moved, and the dome drew in patches. Rejected: twenty orbit
distances alone. Six notches in at the centre of the demo, with the starfield 3,000 units across, it
draws 49 of 4,938 points. The reach draws 367.

**The reach of the scene is the caller's, and never the camera's.** Each front-end measures it on an
edit (`framing.reachFar`), and hands it to `drawExtentFor`, `viewBoundsFor` and the furniture key. A
field on the camera is dropped by `home`, and by every path that replaces the camera value.

**Depth is logarithmic, and written for each fragment.** Every fragment shader on both front-ends
writes `camera.depthClip` of its own view depth, which is `log2(D / near) / log2(far / near)` scaled
to clip depth. It writes through the `gl_FragDepth` of WebGL2 and of GL 3.3, or through
`EXT_frag_depth` on WebGL1. So resolution is a fixed fraction of distance at every distance.

Rejected: linear depth with the near plane raised to hold the ratio at 100,000, which spends nearly
every step inside the first orbit distances. An Android GPU then dropped the whole star field from
beside a far star. Rejected: depth written in the clip position, which the clipper interpolates
linearly. It cut a corner behind the eye, and the disc ended at a hard chord.

**Keys move by shared rates for each second**: `TURN_SECOND` 1.4, `RISE_SECOND` 1.1, `ROLL_SECOND`
1.4, `FACTOR_DOLLY_SECOND` 4.0, and `FACTOR_HASTE` 4.0 under shift. Each frame scales them by the
elapsed time, so a hold covers the same ground at 60 Hz and 144 Hz. The dolly compounds as
`pow(factor, seconds)`. A drag has no rate: it carries what it holds one pixel for one (Drags).

**The panel holds the motor as the value.** Both front-ends show all sixteen coefficients of
`Camera.motor`, in the grid that objects use, and each can be typed. `motorRigid` settles what is
typed on the rigid motion it names. Odd grades drop, and the even part passes through `log`, which
unitizes it, and `exp`. `unitize` alone leaves a slide that the turn does not allow, which carries
the eye off an orthonormal frame.

Any number can be typed. `motorRigid` reads a copy divided by its largest coefficient, because `log`
squares what it takes. Some numbers name no motion, and the camera then stands where it stood. Those
are a weight no more than a billionth of the bulk, subnormal coefficients alone, and infinity, which
no field takes from `1e999`. `driveFieldsHeld` types `1e300` into each of 35 fields of the page.
`--drive-fields` gives it and infinity to each coefficient of the motor and of an object.

Only the changed coefficient is written into the live motor. On the desktop, each field holds a
double, and never rounds to the four digits that it shows.

Azimuth and elevation stand beside it as readings in degrees, and are never typed, because two
numbers name no roll. The distance to the pivot shows only with a selection, which the frame rule
measures it from. The speed of the ship shows only without one, as a multiple of `SPEED_LIGHT`
(`interaction.speedFlying`), whether a key is held or not.

*Checked.* Verified by `suites.nim`:

- a stance named by eye and pivot stands at the eye, faces the pivot, and is level and orthonormal.
  That holds over 416 stances, from 26 directions and over five decades, both poles among them;
- 2,000 orbit steps land where their sum says, and keep the pivot, its distance and level horizon;
- the eight floats and the multivector say one motion, which reads unit;
- the logarithmic depth maps near to −1 and far to +1;
- it is monotone across every decade that the demo spans;
- it keeps Io before Jupiter, and a star before the dome, by more than a 16-bit step;
- the flattened float32 matrix keeps the farthest star and the dome half the slack inside the far
  plane, at four orbit distances;
- `norm(eye − pivot)` equals the held distance after a floored dolly;
- an object a metre wide two million units out fills the frame, with the near clip short of it. Its
  two sides stand more than a sixteen-bit step apart in depth;
- a typed motor settles on the rigid motion it names, with the frame orthonormal after any typed
  slide, and a weightless one refused;
- each coefficient of a motor takes each fourth power of ten that a double holds, of either sign.
  The camera then stands on an orthonormal frame, or where it stood;
- a dolly and a flight of 1,000 steps out stop at the far limit. An orbit holds its pivot and its
  chord within a billionth of the distance, at six distances from 1e-12 to that limit;
- a stance whose eye stands over a billion units from the origin is put back where it stood;
- every seed object stands inside the opening frame, on six frames from upright phones to wide
  desktops. A frame wider than tall keeps 19 units;
- the far bound reaches the scene's reach that its caller passes, however close the orbit is;
- the extent, transform and view-origin move, given the camera alone, each lift its motor once;
- the readers of a frame, given its eye and frame, lift the motor no more.

Verified by driven checks:

- the sky is drawn behind a far star;
- the disc of the ecliptic reaches under a camera 1.5 units off Sol, 0.3 and 0.0003 rad up;
- an anchor lookup takes 3.750 µs, against 488.250 µs keyed on the read-out pivot and angles;
- the view section shows sixteen coefficients, and a typed one settles on a unit motor;
- it reads speed with nothing selected, and distance with a selection;
- each frame build of the page lifts the motor once, still or orbiting, against 11 on `4a478976`;
- each frame that a hold moves draws the points, on screen, that a second build at that moment
  draws. The holds are the frame floor, by fingers and by key, the bound of a sky point and the
  fill of a point. On `674b910c`, 18 of 72 frames break it at the floor by fingers, and all but 13
  at the bound of a sky point. The floor by key and the fill hold there too (`driveCullHeld`).

Verified on 2026-10-24 by a harness that is not kept, in Chromium under SwiftShader. With the near
reach and the extent derived after the hold too, each frame of a spread at the floor draws 327
points. So does the fix.

Verified by a probe in Chromium under SwiftShader on 2026-10-04, on an Intel Xeon at 2.10 GHz,
against `4a478976`. Over 80 frames, the records and the transform that each frame hands the GPU
match in both builds, bit for bit. Assumed: that no reader wants the distance to the pivot capped.
Assumed: that the desktop hands its five readers one read of the stance, which no check counts.

## Zoom

**In free flight, the wheel zooms toward the object nearest the eye within a fingertip's reach of
the pointer** (repository issue 745). That is the map reading of a zoom. Objects that crowd one spot
on the screen part as the eye comes in, so the nearest is the one a reader reaches first.
`picking.anchorZoomAt` asks the pick for `Rank.Eye` (Picking). Where none answers, the wheel does
nothing, since it has nothing to come in to (repository issue 535). A pinch is no zoom of its own:
its two fingers hold what each touched, by the same rank over a wider reach (Two fingers).

**The object answers at any depth, because the solar system is not special** (repository issue
745). Where only far stars stand within reach, the reader most likely means one of them, so the zoom
comes in toward the nearest. At (1020, 180) from home, that is a star 2.04 million units out, 67 px
off the pointer. Rejected: a limit of twice the nearest drawn depth ahead, under which a zoom toward
Sol stopped 4.96 units from it. The nearest drawn object anywhere in the frame set that limit, and a
zoom in also locked the wheel. Rejected: a limit of twice the distance to the pivot, under which no
star answers after key flight far out until a click selects one.

**A zoom out takes that object only within twice the reach of the point that the last zoom took**
(`interaction.dollyAt`, D1 of #846). Past it, the zoom out holds that reach on the pointer's ray. So
the eye backs off by a notch of what the reader looked at. A zoom in still comes to a far star, so
in and then out returns. The camera keeps the point (`camera.pointTaken`). A zoom sets it to what it
took, placing the camera sets it to the pivot, and flight, turns and pans leave it.

Verified by the probe of #846 on 2026-11-14, which is not kept, at 117 spots of 1200 by 900. Each
cell is the median scale of the eye's distance to the pivot of home, where a notch asks 1.12:

| Rule | One notch from home | Ten notches, which ask 3.11 | One notch after a flight out |
| --- | --- | --- | --- |
| a. Any depth, rejected. | 7,673. | 21,276. | 879. |
| b. The distance to the pivot, rejected. | 1.121. | 3.19. | 1.011. |
| d. The local scale, rejected. | 1.105. | 1.57. | 1.033. |
| e. The point that the last zoom took. | 1.121. | 3.34. | 1.121. |

Rejected: a cap at twice the distance to the pivot, under which ten notches end over 30 times out
at 4 of 117 spots. Verified by the comparison mockup, run by the Architect with a mouse and on a
phone. Option e alone scaled as asked or returned in each of five scenarios.

Rejected: the object nearest the pointer, as a click takes it. At home in the largest demo, a star
4.26 million units out stands 30 px from the middle, and Sol 53 px. Six wheel events of 400 px
there left the eye 280,656 from the pivot, with 1 point drawn. Rejected: the 34 px of a click as the
reach, inside which that star stands alone. Rejected: the ground at `z = 0`, which the world does
not have, and the level through the pivot, which names no place a reader points at.

**At about one depth, a point beats a line and a line beats a plane**, as in a click
(`picking.FACTOR_DEPTH_PLACE`). The nearest depth in reach names a place, and every object within
twice that depth stands at it. A line through a planet stands at the place of the planet, and never
parts from it as the eye comes in. Beside Earth, such a line passes nearest the ray of a finger at
a point 4% nearer the eye than Earth.

Rejected: depth alone, under which each finger about Earth took a line through it. The floor of
that line then held the pinch 0.08 units off Earth (Free flight). Rejected: the rank of a click over
the whole reach, under which a far star in reach beats a near line. Assumed: that twice the depth
bounds one place. Beside Earth the line stands 4% nearer, and in the cases measured each far star
stands over 100,000 times deeper.

**One notch zooms the same on both front-ends** (`interaction.factorWheel`). Each notch scales the
distance to the pivot by `FACTOR_DOLLY_NOTCH` 1.12. The page counts `PIXELS_NOTCH` 100 px, or
`LINES_NOTCH` 3 lines, as one notch (`bridge.nimNotchesWheel`). `LINES_NOTCH` is assumed.

The desktop reads turns from SDL, and takes each for the pixels that a browser of the same system
gives (`controls.notchesTurn`). A real wheel on Linux gives 120 px, so one turn zooms by 1.2 notches
there, measured on 2026-12-28. On Windows it gives 100 px where the person set no other (Glide of a
panel).

Rejected: a rate of its own on the page, `exp(0.0012 × travel)`, which drifted from the desktop by
2% over three notches. Verified by driven check: three notches of 100 px scale the distance to the
pivot by 0.711780248 on the page. The desktop's `--drive-wheel` holds the same rule. Three lines
scale the page as one notch does. Verified by `suites.nim`: notches compose, so a frame that sums
them zooms as each notch would.

**With a selection, the wheel dollies about the pivot, wherever the pointer stands**
(`interaction.dollyAbout`). The pivot stands on what is picked, so the orbit stays on it however far
the wheel goes. Rejected: a zoom toward the object under the pointer, which slides the eye along its
own line to that object. The sight then leaves what is picked.

**With a selection, an object counts only where its depth is within `FACTOR_ANCHOR_DEPTH` 2 of the
orbit distance, either way.** The band holds for the floor of the wheel, and for what two fingers
hold. Horizon objects are refused, because they are at no place. Free flight's zoom in takes no
band. Key flight carries the pivot along, so a band about it would refuse every object after a
flight. Its zoom out reads the point that the last zoom took instead, which flight leaves.

**The zoom stops where a point fills the frame**, because nearer shows nothing more of it. There its
sphere reaches every corner, and the point is backdrop (Picking). `picking.depthFilling` solves that
depth, as the inverse of `isCoveringView`. Free flight floors at the point it comes in to, and a
selection at the point in the middle of the frame (`AnchorZoom.floor_reach`). `framing.holdFilled`
holds the fill for a point picked alone under every other move: a drag, a key and a pinch.

The fill is a depth along the sight, and free flight floors a reach. A move of the eye on its line
to the anchor scales both by one factor. So the floor is the fill times the reach over the depth.
Rejected: the fill as the reach, under which a point 17° off the middle stops 4% nearer than the
fill. The hold then carries the eye back off the line of the pointer. The point in the middle of the
frame stands on the sight, where its reach is its depth.

The hold takes a point picked alone. With more picked, the frame rule holds the group, and only the
wheel stops at the fill of a point. Rejected: the drawn radius as the floor of a point, under which
the wheel goes on past the fill to the surface.

**Flight goes on into a point**, by the Architect's ruling: the cap is on the zoom, and flight is
travel. Nothing is picked to hold, and the wheel and the pinch still stop at the fill. Rejected: a
floor on flight at the fill of the point ahead, which stops it at each point of a field.

**An orbit distance has a floor of geometry, and a ceiling of numbers alone.** `DISTANCE_LIMIT_NEAR`
at 10⁻¹³ is geometry: at zero the eye coincides with its pivot, and every direction that
`camera.frame` derives collapses. `distanceHeld` is the one statement of both. Both distance fields
write through it, so a typed zero or less lands on the near limit. A field left empty changes
nothing on either (Number fields).

The floor is tiny rather than small: 1.5 cm, so an object a metre wide fills the frame. The stance,
the records and the transform are held about the view origin, near the eye. So doubles and float32
hold that close-up wherever the eye stands (Origins). The near clip is a four-hundredth of the local
scale, and the logarithmic depth spans it out to a far bound millions of units off.

`DISTANCE_LIMIT_FAR`, 500 million units, is where the picture is sure to hold. The shader of a line
crosses its run with the offset of the eye, and squares that for a length. The run is at most forty
times the distance, so the square stays inside float32 up to 680 million units. A `doAssert` at
build time holds the limit under that. That covers a line that passes near the pivot. One far from
the pivot has a greater offset, and can go out sooner.

Verified on 2026-12-28 by pictures of the page with the limit lifted. A line and the three axes
stand at 1e9 units, and all four are gone at 2e9. The dots go out near 1e19.

The limit stands 75 times past the farthest star, so no reader comes to it on the way to an object.
A zoom key held out comes to it in 12 seconds, and `travelToward` stops there too. The cost is that
a selection too wide for a frame from there is not framed whole. Rejected: no limit, which ends in
an empty view, and in a double that overflows past 1e154.

*Checked.* Verified by `suites.nim`:

- 40 notches with a selection stop where the point in the middle fills the frame;
- with a selection, notches in over another object and out over sky keep the pivot on the point
  picked, and the sight unturned;
- 10 notches in, 20 out and 10 in again bring the distance back to where it began;
- in free flight, 40 notches onto a point off the middle stop at its fill, with the point 0.5 px or
  less from the pointer;
- with nothing selected, the zoom at the middle of the home view of the largest demo takes Sol, 19.3
  deep. With the rank of a click, its anchor stands 4,259,970 deep;
- at (1020, 180) from home, the zoom takes the star 2.04 million units out, where the rank of a
  click takes none;
- a point 50 px off and 10 deep beats a star 10 px off and 1000 deep, which a click takes. A disc
  under the pointer beats both, and a point 100 px off gives no anchor;
- a point beats a line through it whose part under the pointer stands 1 unit nearer, at depth 9
  against 10. A line 10 deep beats a star 1000 deep;
- a point picked alone is held at the fill from half of it, and left where it stands from 19;
- with nothing selected, a notch out over a far star 2 million deep scales the eye's distance to
  the point held by 1.12;
- flown 190 back, a notch out over that star holds 209 on its ray, and three in and out return;
- a pinch in over two far stars backs the eye off between 1.5 and 3 times.

Verified by driven checks:

- an object under the pointer drifts 0.000 px across a 3.2× zoom, against 1.957 px with the
  pivot-level anchor;
- from home with nothing selected, six wheel events of 400 px at the middle carry the target 0.9
  units. They leave 318 points drawn, with the eye 1.3 from the pivot. With the rank of a click, the
  target goes 4,261,387 units out, with 1 point drawn and the eye 280,656 from the pivot;
- six wheel events of 400 px at (1020, 180) from home bring the eye 15.18 times nearer the star
  beside the pointer. It stood 2.23 million units off, and with the rank of a click the eye stays;
- a wheel back out returns to distance 19.000 and pivot (0, 0, 1);
- 40 notches onto a point picked alone stop at a depth of 0.115882196, against a fill of 0.115882251
  read through float32. Ten more notches move the eye 0;
- with `b` selected, 10 notches in over `c`, 20 out over sky and 10 in leave the pivot 0 off `b`,
  and the distance 19.000. A zoom toward the pointer leaves the pivot 6.07 off, at distance 16.368.

## Free flight

**Two states, and the selection picks between them.** With nothing selected the camera flies:
`look`, `roll` and `travel` turn and slide about its own axes. With a selection it orbits.

**Flight turns about a line through the eye.** `turnedAboutEye` joins the eye with a carried axis
and turns about that line, so the eye stands where it stands and the frame stays orthonormal. `look`
reads the frame again between its two turns, because the across axis after a yaw is not the one
before it. A pitch about the stale one rolls the view.

`look` takes the two arguments that `orbit` takes, with the same signs, so one held key feeds either
verb as the selection comes and goes. The axes are the camera's own, so there is no pole and no
clamp. Eight pitches of a quarter radian compose to exactly two radians, past straight down.

**The speed climbs toward the speed of the ship and never reaches it.** `speedTravelling` is that
speed times `1 − e^(−t/τ)`, where τ is `SECONDS_SPEED_RISE`, 0.6 s: 63 percent of it at one τ, and
95 percent at three. `distanceTravelled` integrates that across a frame rather than sampling it. A
144 Hz reader and a 60 Hz one then cover the same ground over the same hold. It is the rule that
`FACTOR_DOLLY_SECOND` compounds under.

**The speed of the ship is the camera's own** (repository issue 535). `Interaction.speed_ship` is
the speed that key flight climbs toward, and neither the pointer nor the pivot sets it. It opens at
`camera.speedOpening`, the opening view's distance to the pivot for each second: 19 units on a wide
frame. `home` leaves it, as it leaves the lens. Held `+` and `-` scale it by `FACTOR_DOLLY_SECOND`,
4 for each second, and nothing moves while they do. With a selection, they dolly instead.

Rejected: a cap of 1.2 depths under the pointer, with the distance to the pivot over empty sky. It
ran down toward zero as flight spent that distance. Rejected: a speed read from the nearest object,
because a ship needs no other object to move.

`SPEED_CEILING` is 300 000 units for each second, which crosses the reach of the star field, about
6.5 million units, in about 22 seconds. `SPEED_FLOOR` is the near floor for each second, which keeps
the speed off zero, so `+` climbs back from it by a factor. `SPEED_LIGHT` is 1/499 units for each
second, because light crosses an astronomical unit in 499 seconds. It is a reporting unit and never
a cap, and the ceiling is about 1.5 × 10⁸ of it. A camera held to *c* would take two and a half
hours to cross the opening view of 19 units.

**The depth under the pointer is stamped in `updateHover`, while the camera stands.**
`Interaction.depth_pointer` is none where the pointer is over nothing, and a right drag in free
flight holds it as it begins. No speed reads it, so the pick does not run while a travel key is
held, as it does not run under a drag.

`seconds_travelling` is one age for the whole travel set, and not one for each key. So releasing `w`
and pressing `s` keeps the speed up, as a reader means by turning round mid-flight. `releaseKey`
zeroes it once the last travel key is up, so a flight resumed after a pause starts from rest.

**Flight carries the pivot along, in every direction.** `travel` slides the whole camera, so the
distance to the pivot stays as it was. It leaves the point that the last zoom took, which a zoom out
reads (Zoom). Rejected: flight ahead that holds the pivot and spends the distance to the pivot,
which only runs the speed down.

**The frustum and the furniture read what the view holds, not the distance to the pivot.**
`Camera.reach_near` is the reach from the eye to the nearest object that the view holds.
`scaleLocal` hands it to the near clip, the far clip, the depth mapping and the furniture's extent.
So flying at a planet draws its near clip in. The distance to the pivot answers only where the view
holds nothing.

Rejected there: the reach of the point that the last zoom took. It parts from the distance to the
pivot only after a flight, and names a point that the view does not hold either.

**An object that the view does not hold sets no scale**, because what a reader turns away from is
not drawn. `reachNear` asks the four sides of the view (`ViewSides`), as the cull does. The depths
of the view come later, since this reach sets them.

Rejected: each object ahead of the eye by its depth. The depth of an object beside the eye runs to
nothing as the view turns past it. One turn of the opening view took the scale from 14.7 units to
3e-14 then. The axes, the grid and the scale bar went with it.

For a point it is the depth along the sight, where its disc lies within the sides. It is the middle
of the object, with no drawn radius taken off. A camera at the surface of a planet then reads its
radius rather than zero. A near clip of one four-hundredth of that still holds the whole planet. It
is never the depth of the pointer, which would move the furniture and the depth mapping at every
pointer move of a still camera.

**For a plane it is the distance to its middle**, while the ball about its disc lies within the
sides. The middle can stand beside the view, or behind the eye, with the disc still in it. A turn of
the view leaves that distance as it is. Rejected: the depth of its middle, which runs to nothing
beside the view. Behind the eye it set nothing, so the next object put the near clip past a part of
the disc in view.

Cost: the scale steps as an object crosses the edge of the view. In one turn of the opening view, by
half a degree at a time, the largest step is 1.38 times. The step grows with the difference between
that object and the next one.

**A line reaches its distance from the eye**, where any point of it stands ahead. No point of the
line stands nearer the eye. The near clip stands a four-hundredth of that distance ahead. A point of
the line nearer in depth stands over 89.8° off the sight, outside the frame. That distance runs to
the point where the halves meet (Geometry and drawing). `reachNear` reads each line in components,
as it reads every place.

A line nearer the eye than `DISTANCE_LIMIT_NEAR`, the least orbit, reaches nothing, because its
image is one point. So does a line square to the sight behind the eye, of which no point is drawn.
Cost: where a line passes close, the furniture and the scale bar shrink to that distance, as they do
for a planet close ahead. No check measures this. It follows from `scaleLocal`, which both read.

Rejected: the depth where the line passes nearest the pivot. A line alone 0.01 beside the eye then
sets the near clip far ahead. It loses up to 449 px of its image, as a probe that is not kept read.
The suite case in the checked list fails 17 of its 20 cases under that rule.

Rejected: its support, the point nearest the world origin. A line picked far off has it 4.7e6 units
behind the eye. The next object ahead then sets the near clip at 21.3 units, and cuts away the line
2.4e-7 ahead. Rejected, and not measured: the depth where the line enters the frame. It shrinks
nothing for a line out of view, but clips each line against the view pyramid in each frame.

**It is read once for each frame, and never for each overlay call.** `reachNear` walks every
placement of the frame, and `ensureViewOverlay` runs many times over one frame: the anchor, each
outline, each pulse and the hover ring. An overlay call between frames reads the figure of the last
frame, as it reads the reach of the scene that frame measured.

**The wheel in free flight comes in to the object it takes about the pointer, and does nothing
without one** (Zoom). `travelToward` carries the eye along its line to that object and holds it on
its pixel. The floor of a point is where its sphere fills the frame. A line and a plane have no
floor, because only a point is drawn at its radius. Rejected: the ray of the pointer at the distance
to the pivot where nothing stands there. It runs that distance down to its floor.

Rejected: the radius as the floor of a line or a plane, 0.08 where nothing chose one. A line is
drawn at a fixed width in pixels, and a plane at a fixed extent. The two lines through Earth then
held a pinch 0.08 units off it, and a wheel stopped 0.08 off any line or plane.

*Checked.* Verified by `suites.nim`:

- a look turns the sight about the camera's own axes and leaves the eye where it stands;
- eight quarter-radian pitches make two radians in `look` and `orbit`, past straight down;
- a look and an orbit swing the sight the same way, for both signs of the drag;
- a roll leaves the eye and the sight alone, and 64 steps of a whole turn return every axis;
- a travel step reads back along the rolled frame, to each of the three axes it was asked for;
- the speed is monotone and under its cap over 4 s, at 0.6321 and 0.9502 of it after τ and 3τ;
- 120 frames of one span cover what one frame of it covers, at three spans;
- flight steps at the ship's speed, whatever the pointer is over, at any distance to the pivot;
- after its climb, a long flight at 19 covers 190.000 units in each 10 s span, and never stalls;
- `+` and `-` scale the ship's speed by 4 a second, in bounds, and dolly with a selection;
- the ship opens at the distance to the pivot of the opening view, and `home` leaves its speed;
- a held `w` with nothing selected lies along the sight, and keeps the distance to the pivot;
- a strafe leaves that distance alone;
- 40 notches onto a lone line or a lone plane come within 0.0008 of it, past their radius of 0.08;
- the wheel over empty sky with nothing selected does nothing over 200 notches, and two fingers
  spread there keep the distance to the pivot;
- free flight's wheel comes in to a point eight times as far as the pivot, and the selection's
  dollies about the pivot instead;
- 40 notches onto a point stop where its sphere fills the frame, with the point held on its pixel;
- a travel toward three pixels holds what is under each within half a pixel, in and out;
- a travel in and back out returns the eye, and a factor of 1e-15 stops at the near floor;
- the frustum takes its scale from the nearest object in view, and hands it back at zero;
- the far clip still reaches a scene 6.5 million units across, and both depth ends still land;
- the nearest reach of a point is read ahead of the eye, and never from a hidden object;
- a point beside each of the four sides sets no reach, at four depths down to 1e-9;
- a point whose disc reaches back into the view sets one;
- over one turn, the scale stays over the nearest distance times the cosine of the view's corner;
- that turn runs in the opening scene and at 65 places in the demo;
- from 1,024 places over a disc, the near clip cuts no part of it that the view holds;
- a line reaches its distance from the eye and one through or square behind the eye reaches nothing;
- 200 seeded lines reach their distance from the eye, with no sample in frame under the near clip;
- a line alone beside the eye stays within half a pixel of its whole image, the pivot 19 to 4.7
  million units off.

Verified by driven checks, in Chromium on 2026-10-07:

- 500 ms of `w` on the opening page moved the eye 3.012 units, 0.000000 across the sight line. The
  distance to the pivot stayed at 19.0000;
- a second hold of 2 s flew 27.0067 units, as the first had;
- held `+` and `-` took the ship's speed from 19.000 to 37.790 and back, and moved the eye 0;
- twenty notches over empty sky, with nothing selected, moved the eye 0;
- eight notches low in the frame carried the distance to the pivot from 19.00 to 4.14. They left the
  eye 2.063 units off the sight axis, which a straight dolly cannot do;
- the opening page reads a local scale of 14.6842, not the distance to the pivot of 19.000. Then
  3.012 units of flight drew it to 11.6727.

Verified by driven checks on both front ends, 2026-12-25. A held arrow key turns the opening view
once, and no frame moves the scale by over 1.36 times. The bound is 2. With each point ahead let in
beside the view, one frame of the window moved the scale by 50 times.

## Drags

**Every drag carries what it holds, one pixel for one, on both front-ends.** The left drag is
`interaction.turnFollowing` and the right is `panAcross`, and each picks its state inside itself.
Rejected: `orbit` for every drag, which swings the eye round the pivot where a reader means to turn.
Rejected: a rate, which turns the sight by an angle the screen does not show. On a phone a 60 by 40
px drag carries the picture of free aim 60.4 by 41.0 px. A rate carried it 542.4 by 411.8.

**Turns about the camera's own axes carry roll round with them.** The roll that a closed loop leaves
is the solid angle that loop encloses. A loop of 0.3 radians leaves 0.0813, against 0.0822 enclosed:
4.7 degrees for each loop, and 18.6 over four. That is the geometry of transport, not a fault, and
`look` and `orbit` carry exactly the same amount. Held keys keep it, with Q and E beside them.

**A left drag in free flight turns about level axes, so it leaves no roll.** A finger has no roll
key beside it and wanders in curves, and both mice drag as a finger does. So free aim turns about
world up and the level axis across the sight. It keeps any roll that a twist or Q and E set. Each
axis is the world axis nearest the camera's own, signed from the camera. So the view passes under
its feet, upside down on the far side, and the picture still follows the drag.

**A left drag with a selection turns as a trackball, alike at every height.** By the ruling of the
Architect on 2026-10-18, `orbitCarrying` turns about the pivot by the least turn that carries one
held point onto the other. Its axis is square to both points (`turnCarrying`). So a drag turns the
view the same way, as the camera itself sees it, at every height and heading, and over the top. A
loop of the drag leaves roll by the solid angle that its held points enclose, as held keys do. Q,
E and Home set the view level again.

Rejected: the turntable about world up and the level axis for the orbit. Near the pole, world up
lies along the sight, so a drag spun the picture about the middle and the point held slipped.
Rejected: the 0.008 radians for each pixel of the window about the camera's axes, since both
front-ends drag alike by the ruling of the Architect. Rejected: the roll put back after each turn
about the camera's own axes, which sinks the sight. On a 390 by 844 page in Chromium on 2026-09-24,
over 2,000 turns, a free-aim turn took 0.45 to 0.48 ms. The trackball's turn is unmeasured.

**`turnsCarrying` holds what a free-aim drag took.** It pitches about the level axis until one
direction has the height of the other, then yaws about world up until their bearings meet. Of the
two pitches that reach that height, it takes the pair that turns least, so a drag that comes back
brings the camera back. Free aim holds the sky, and `lookCarrying` turns about the eye. Near the
pole, a height out of reach lets what the drag holds slip.

Orbit holds a point on a sphere about the pivot, since the pivot itself never moves under orbit.
`pointHeld` places it on the ray, on the near side of the sphere while the ray passes within
`radius/sqrt(2)` of the pivot. Beyond, a sheet of the same slope carries on, so a finger off the
sphere still turns the view. `radiusHeld` takes the reach of the selection from the pivot, which
`reachAimed` reads off the aim that framed it. It is no less than a third of the short side at the
depth of the pivot, and inside the eye's distance to the pivot.

**A right drag in free flight carries the depth it grabbed, one pixel for one.** At the press,
`grabPan` takes the depth under the pointer, or over nothing the reach of the point that the last
zoom took. `panAcross` slides the camera square to the sight, so a point at that depth stays under
the cursor. Rejected: a fixed share of the distance to the pivot for each pixel, which ran 1.74
times the cursor on 900 px at 45 degrees. Rejected in D1 of #910: the pivot's depth, which key
flight carries along, and the local scale, which a star out of view can set. Ten home distances
back, a pan at the pivot's depth moves what the last zoom took by 0.091 of the pointer.

**A right drag with a selection turns across as a left drag along the row of the pivot.** The turn
goes first, through `turnFollowing`, for the same travel along that row. So the turn for each pixel
is that of the left drag, wherever the press lands. Rejected: a turn that carries the point the
press took. Near the top of the frame, it asks for a great yaw for each pixel across.

**Up and down stretches from the pivot.** `grabPan` takes the point that the orbit of a left drag
holds under the press. The dolly scales the height of that point over the row of the pivot as the
pointer's height scales, from where the turn left it. That is a pinch with one finger on the pivot,
so a drag away from the row zooms in either side of it. A vertical drag turns nothing and holds the
point exactly at the pointer's height, and a level drag zooms nothing. Rejected, by the Architect's
ruling: a zoom that keeps its direction wherever the press lands, which lets the point drift off.

**A vertical drag lets the point drift across.** The dolly spreads the point from the middle, so it
drifts toward the middle column or away as the zoom scales. Rejected: a turn that carries the point
back to the column of the pointer, which asks for the same great yaw.

**Heights are read no nearer the row of the pivot than `FRACTION_STRETCH_LEAST`, 5 percent of the
canvas height.** Nearer, one pixel asks for a zoom without bound. So one drag zooms at most tenfold
over half the height, on any canvas. Inside the band the vertical does nothing, and the point slips.

**The point is taken once, at the press.** Rejected: a point asked again at each step, which lies on
a sphere that the zoom resizes. The zoom then turns on the count of steps. On the middle column a
130 px drag ended at 11.73 in one step and 10.98 in twelve, and taken once at 11.73 in both.

A slant drag out and back returns the sight exactly, since each step turns as the row's left drag
does. Its distance to the pivot keeps a trace of dollies read at two depths: the eye ends 0.0017 off
with the pivot 19 away. On the middle column the dolly moves alone, and returns exactly. Rejected:
0.006 radians and a factor of 1.004 for each pixel, which held the point under the cursor nowhere.

*Checked.* Verified by `suites.nim`:

- a left drag looks about the eye with nothing picked, and orbits the pivot with a pick;
- one loop of `look` or `orbit` leaves the solid angle it encloses, and four leave 0.324 radians;
- a free-aim drag's loop of pixels leaves no roll, keeps the reader's roll, and closes;
- an orbit drag's loop turns the view about the point it holds, by the solid angle it encloses;
- a finger's orbit keeps the point on its sphere under it, from three stances and two reaches;
- one step of an orbit drag turns by the angle between the point taken and the point reached;
- an orbit drag turns alike, as the camera sees it, from level to straight down and over the top;
- it does so at two headings and with a rolled view, and keeps the point taken under the pointer;
- a finger's free aim keeps the sky it took under it, from three stances, in 1 step or 16;
- an orbit passes over the top and a look under its feet, and a drag goes through the pole;
- a right drag carries a point held at 2.5, 19 and 4,000 units to its pixel, within 0.01 px;
- a right drag takes the depth under the pointer, or over nothing the reach that the last zoom took;
- ten home distances back, a right drag over empty sky carries the point that the last zoom took to
  its pixel, within 0.01 px;
- a right drag with a selection turns as a left drag along the pivot's row, for the same travel. Its
  point's height scales as the pointer's does, within 0.01 px, on both sides of the row. A level
  drag zooms nothing, inside the band or outside it;
- a right drag with a selection keeps the point its press took. 12 slant steps turn as one left drag
  along the row, and leave the point within 0.5 px of the pointer's height. On the middle column 1
  step and 12 end alike, the sight stays, and out and back returns;
- a slant drag out and back returns the sight, and leaves the eye under 0.0025 off;
- a vertical right drag with a selection, out and in, 80 px off the middle column, leaves the sight
  and its up axis standing;
- a right drag with a selection down from the top, drifting across, turns at each of 24 steps as the
  row's left drag turns.

The window's drags call the same `turnFollowing` and `panAcross`, with the window's own pixels. No
drive reaches the window's mouse, so the suite holds that.

Verified by driven checks, in Chromium on 2026-09-26:

- a left drag with nothing picked turned the sight and moved the eye 0.000000 units;
- a left drag, and a finger with nothing picked, of 60 and 40 px carried the object beside them 59.1
  and 40.5 px;
- a 600 px finger swipe away and back brought the azimuth back to 0.9828 and elevation to 0.321289;
- a finger dragged down with an object picked carried the eye over the top, and the pivot 0.000000.

Verified by driven check, in Chromium on 2026-10-01: a right drag of 360.6 px over nothing carried
the pivot 360.6 px at its own depth. The rejected fixed share carried it 626.7 px.

Verified by driven check, in Chromium on 2026-10-25: three vertical right drags with one object
picked turned the view 0.000000. Each held its point 0.000 px off the cursor's height. The distance
to the pivot went from 19.00 to 10.73, out to 55.39, then in to 32.09. The drag below the row of the
pivot runs last, from far out. At 10.73 units the ground covers the lower half of the frame, and a
plane short of nine tenths is a handle (Picking). A drag down from the top, drifting 2 to 4 px
across at each of 24 steps, turned at most 0.0166 radians in one step.

## Records and shaders

**Every line is a quad, and never `GL_LINES`**, because most WebGL targets clamp a line width to one
pixel. Each end is offset half a width along `directionAcross`, the normal of the plane that joins
the segment with the eye. `worldPerPixelAt` scales that offset at the own depth of *that end*, so
the screen width holds along a receding line. **The near plane is clipped against first.** A depth
clamped at the near plane breaks the proportion, and draws a world axis 20 px wide by the origin.

**The crossing is stepped from the end that it stands nearer.** A line reaches its vanishing point
at `radius_horizon`, which the orrery puts 530,000 units out. So a step from the far end is the
difference of two places decades apart, and float32 cancels it. The crossing then carries tenths of
a unit, at a near plane whose own pixel spans billionths of one: 1,538 px, 0.001 units off Earth.

**Every ribbon is then cut to a guard pyramid.** Its four sides pass through the eye, `FACTOR_GUARD`
of 8 half-views off the sight axis. Each cut steps from its nearer end, and a rim segment is cut as
a ribbon is. Uncut, a ribbon that crosses the near plane by the eye reaches far off screen: 1.15
million px for `sol ∧ earth`, 0.001 units off Earth. The GPU then interpolates its colour to
121/178/0 against an ink of 87/110/0, and its depth 55% too near or invalid. Rejected: one split of
the record, which moves the fault to the edge of the frame.

Verified by renders of 54 headings about Earth at 0.001 units: 11 pixels off ink uncut, and none
cut. The drawn line stands 0.466 px off exact either way, and the written depth within 0.02%.

**The widening runs in the vertex shader on both front-ends.** One `RibbonRecord` of fifteen floats
crosses the wire for each segment, or sixteen with the `fog` flag, where six CPU vertices cost 42
floats. An instanced draw expands it: `ANGLE_instanced_arrays` on WebGL1, WebGL2 core on the page,
and GL 3.3 core on the desktop. Each vertex derives the across as `cross(head − tail, eye − tail)`.

**Chain of custody.** The GLSL ships, and `mesh.expandRibbon` is its reference in Nim,
sibling-marked with its one source in `shaders`. The suite holds the reference to the algebra. The
near clip and the four guard cuts equal `clipToEyeSide`, and the across equals the join
`directionNormal(tail ∧ head ∧ eye)`, sign included.

**A fill of a plane, its rim and the sky are one record each.** A `DiscRecord` of 13 floats spans
one quad over a box on the view (`viewBoxOfDisc`), on the static corners of `discCorners`. Every
fragment casts its own ray at the plane, `hitDiscAlong`, so the disc is exact at any grazing angle
and agrees with `picking.rayPlaneHit`. Rejected: a fan of corners on the plane, where a corner
behind the eye left the clipper a sliver. Under a grazing camera, the disc ended at a hard chord.

**The box of a veil stops at the vanishing line of its plane.** The view turns about the sight axis
until the normal of the plane, signed toward the side of the eye, points up. The vanishing line,
where a sight ray runs along the plane, then runs across the turned view at any roll. Along each
turned axis the box bounds the sphere of the disc, or takes the whole turned view where that sphere
holds the eye. Its floor then rises to the vanishing line, and the quad turns back onto the view. No
ray below the line meets the plane in front of the eye, so the clip removes no pixel of the disc.

**Where the whole rim stands in front of the eye, the box tightens to the picture of the rim.** That
is where the depth of its centre is more than 1.001 times its depth swing (`FACTOR_RIM_AHEAD`). The
swing is how far the depth of the rim runs on each side of the depth of its centre. The picture of
the disc is then the convex hull of the picture of its rim. Along each turned axis the extremes of
the rim are the two roots of one quadratic in the slope. The box takes them with a pad of 0.002 of a
half extent (`MARGIN_BOX_RIM`), and never reaches past the box of the sphere.

Elsewhere the box keeps the bound of the sphere, because a rim that reaches behind the eye has a
picture without a bound. A `float32` emulation of the closed form over 1.5 million views set the
margin and the pad, on 2026-10-04, and it is not kept. At a margin of a thousandth its worst error
was under 1e-4 of a half extent, so the pad is twenty times that error. The pad is 0.9 px of a view
900 px tall. Rejected: a margin of a ten-millionth, where the worst error reached 1.1e-2 of a half
extent, five times the pad. Cost: each corner of the quad works out one quadratic for each turned
axis, beside the bound of the sphere.

Rejected: a box square to the view, which cannot stop at a slanted line. Rejected: a fan of 96
triangles over the box, which drew the ellipse through its corners. That ellipse ran past the box by
up to 41% of its half extent, and every fragment there was cast and discarded. Cost: each of the six
corners of the quad works out the box again, with a turn and a cross product.

Measured on 2026-10-04 under SwiftShader, at 1200 by 900 px, by a bench that is not kept. It sums
the `GPUTask` events of a Chromium trace over 100 simulated frame steps, in two pairs for each
change. The same steps with the disc draws skipped read 5.5 to 9.2 ms, which is the spread of the
bench. With antialias, the quad over the box cut the GPU work of a step in every view, by 0.6 to 9.8
ms. The floor at the vanishing line cut the two low views by 2.3 to 5.8 ms. It moved the opening
scene and the steep view by less than the spread.

At the opening scene the cost is the box of the sphere. From the opening stance the sphere of the
ground spans 50° of height, against 21° for its disc. The box of the rim was measured without
antialias, as the simulated page draws, beside `eecc2b5c`. There the disc draws skipped read 2.2 to
3.2 ms. The opening scene falls by 3.9 and 5.8 ms, and the other views move by no more than two runs
of one build do. In the level views the rim reaches behind the eye, and in the steep view the disc
covers nearly all of the view.

With antialias, the opening scene read 18.2 and 15.0 ms with the box of the rim, against 18.2 and
18.8 on `eecc2b5c`. The two pairs disagree, so the gain with antialias is unmeasured.

The browser drive ran on 2026-10-04 in the lock of the gate, twice on each build, and every check
passed. It is `build/drive/main.js` alone, timed from outside, and each page inside it. With the box
of the rim it took 215.3 and 212.4 s, against 237.5 and 235.0 s on `eecc2b5c`. Its simulated page
took 190.1 and 187.7 s, against 211.2 and 208.6 s. Its real-clock page took 22.5 and 21.9 s, against
23.6 and 23.9 s.

A `DomeRecord` of 8 floats widens over a static unit sphere, which has no orientation. A
`RingRecord` of 14 floats is the thirteen of a disc plus a width, and one instance draws the circle.
The rim as one record is what the demo frame turns on. Rejected: 96 ribbon records for each plane:
99.2% of ribbon traffic on 132 planes, and a 239 ms median frame under SwiftShader, against 84 ms.

The static corner tables come from one generator each in `mesh`. The desktop reads them directly,
and the browser through `nim*Corners`, so neither front-end holds a table that could drift. The
suite pins those references to the multivector sums. `ribbonOfRing` derives the very `RibbonRecord`
that a rim segment would be, so one rule widens a rim and every line alike. The rim steps off
`UNIT_CIRCLE_RIM`, resolved at start-up with the `cos` and `sin` of the runtime. The compile-time
evaluator need not agree with the libm of each backend in the last bit.

**Every position of a record is stored about the view origin** (Origins).

**Veil order is kept, and not assumed away.** Two translucent veils still blend in scene order, so
every append extends or opens a `VeilRun`, and both render paths walk the runs in sequence.
`markOverlay` seals the current run. `RingMesh` carries its own `index_overlay`, or the second rim
of a selected plane would draw depth-tested behind the fill that it highlights.

**Each store follows from `OBJECTS_MAX`**, which `mesh.nim` holds for that reason, and `scene.nim`
exports. So a build that sets it sets each store too. An overflow is a `doAssert` at draw time,
which is a dead page. A frame emits each object once, a picked one after the others. It also emits
the staged object and the one that a drag would build, so `OBJECTS_DRAWN_MAX` is `OBJECTS_MAX` + 2.
An assertion of the window holds that in each frame, and `driveClassifiedOnce` on the page.

| Cap | Value | Binding case |
|---|---|---|
| `VERTICES_MAX` | 5042 = `OBJECTS_DRAWN_MAX` | every object a point |
| `DISCS_MAX`, `DOMES_MAX`, `RINGS_MAX` | 5042 = `OBJECTS_DRAWN_MAX` | every object a plane |
| `RIBBONS_MAX` | 10084 = 2 × `OBJECTS_DRAWN_MAX` | every object a line, in two segments |

**The desktop draws the scene on a canvas of its own, at `SAMPLES_MULTISAMPLE` 4**, and averages it
into the window. Rejected: a window that has the samples itself. Not each display offers one, and
`llvmpipe` under `xvfb` offers none, so its lines were ragged where those of the page are smooth.
OpenGL 3.3 offers four samples on such a canvas everywhere. The browser context asks for
`antialias: true`, except on the simulated page (Clocks of the driven checks).

Cost: one copy of the view for each frame, unmeasured on a graphics card. Software GL takes 3.4 ms
for it, and more for the samples. A scripted run skips that in each frame that it does not read
(Scripts that both front-ends walk).

**The flat buffers are the page's own typed arrays, filled in place.** A `seq[float32]` on the JS
backend is an `Array` of boxed doubles, converted element by element into a staging `Float32Array`.
That is a fourth pass over bytes that nothing else read. `FlatBuffer` is a `Float32Array` behind
three `importjs` lines, allocated once at the cap of its mesh and never grown. Each frame hands back
a `subarray` view, with no copy, and it measured 0.1 ms a frame. Draw order in the browser scripts
mirrors `renderer.nim`, and a person keeps the two in step by hand.

*Checked.* Verified by `suites.nim`:

- the widening reference against the algebra;
- the step off a segment against the join from 1e-6 to 1e6, and its refusal under a unit;
- the near crossing of a line within a pixel of its recorded place, in a close-up on a moon;
- every stepped dome corner and ring corner against the sum it replaced;
- the static corners of the disc as two triangles that tile its box;
- the box of the disc against the projection of its rim, read in the turned fractions of the box;
- the quad of the disc on the side of the vanishing line where rays meet the plane, over seeded
  views at every attitude and roll;
- every spot of the disc that the view shows inside that quad, over the same views;
- the box of the disc around the picture of its rim, and within 0.002 of a half extent, where the
  whole rim stands ahead;
- under a grazing eye, the quad of the disc as the lower half of the view;
- the ray of the disc landing inside the rim and missing outside it;
- a hit under a grazing eye nearer than the near plane;
- all ninety-six rim segments on the plane at its radius;
- the capacity assertions, by a build of the binding scenes.

Verified by a desktop A/B under Xvfb: the widening in the vertex shader changed 0 of 1,296,000
pixels. The disc and dome as records changed at most 38 for each storyboard frame, at a channel
delta of 12 or less. There the record narrows its arms to float32. Verified by driven check: the
ribbon records of the demo under 64, against a ring count over 120. Both lines cross two rings, 100
and 80 px out, in opposite pairs, 0.01 and 0.001 units off, along two headings. Assumed: that the
0.1 ms of the flat buffer holds at current caps, as it was measured at 1,024 objects.

Verified under Xvfb on 2026-10-04, with frames written by `xvfb-run -a binaries/pga_visualiser
--storyboard:<directory>`. The quad and its floor changed 3 of 15,552,000 storyboard pixels against
`main`, and the box of the rim 10 against `eecc2b5c`. Each changed by 12 or less in any channel.
Verified by driven check: the veil of the ground over every spot its pick finds it at, from four
views. The whole rim stands ahead in the steep view alone, so that view holds the box of the rim, at
4758 of 4758 spots veiled.

## Shader sources

**One source serves every dialect of both front-ends.** `shaders.nim` holds each shader once, in
GLSL ES 1.00, and both front-ends compile that text. A prelude opens each source in the dialect of
its context. WebGL1 compiles the source as written, and its prelude asks for `EXT_frag_depth`. On
WebGL2 and on the desktop, the prelude opens with `#version 300 es` and `#version 330 core`. It then
maps `attribute`, `varying`, `gl_FragColor` and `gl_FragDepthEXT` onto the words of version three.

A source asks for per-fragment depth through `DEPTH_FRAGMENT`, which each prelude defines where that
depth exists. The desktop imports the module and opens each source at compile time. The page reads
each source through `nimShaderSource` of the bridge, and the build derives the enums `Shader`,
`Dialect` and `Stage` for the page. Each attribute, uniform and varying takes one name in
`snake_case`, and each host finds it by that name. A source in GLSL ES 1.00 names no location. So
the desktop binds each attribute to its location before the link, and reads it back after the link.

The ribbon and the ring sources join one text of steps, `SOURCE_STEPS_RIBBON`, which holds
`cutGuard` and `steppedFrom`. The body of the ring source stays a copy of the body of the ribbon
source, since it reads the inputs of a ring. Each of the two sources names the other.

The cost is that each source keeps to the words that GLSL ES 1.00 reads and that the preludes map.
The precision qualifiers stay for WebGL, and GLSL 3.30 reads them without effect (its
specification, section 4.5.2). Rejected: a copy of each source for each dialect, which the sibling
rule would hold in step by hand. Rejected: WebGL2 alone, which leaves a browser without it with no
picture.

**A shader that a prelude cannot map fails by its name.** Each front-end compiles every shader in
its dialect before it links a program, and names each shader that failed, with the log of the
driver. The desktop compiles them at start, so each run of `driven` holds GLSL 3.30 as Mesa 25.2.8
reads it. The page compiles them at load, and `driveContextPaths` loads it through WebGL2, through
WebGL1, and through WebGL1 without `EXT_frag_depth`. Each wait for a scene in `main.ts` and
`context.ts` of the harness fails at once where the page raised as it loaded. It gives what the page
raised.

Rejected: a GLSL compiler in the suite, such as glslang. It would catch a break of grammar,
but it costs a dependency outside the subject (Article II.8), and it compiles with no driver.

*Checked.* Verified by `suites.nim`: the build reads each enum of `shaders` whole and in order.
The stage that each name opens with is the stage that its source writes for. Each source holds one
version line, first, in each dialect of version three.

Verified by a break on purpose, 2026-12-22: a local named `layout` in `SOURCE_FRAGMENT_POINT`.
GLSL 3.00 and 3.30 reserve that word, and GLSL ES 1.00 does not. `drive` stopped at its first page,
and named `FragmentPoint` and WebGL2, with `'layout' : syntax error`. Each run of `driven` stopped
at start, and named `FragmentPoint` and `Core`, with `unexpected LAYOUT_TOK`.

Under the same `layout` break, both paths of WebGL1 drew, since GLSL ES 1.00 reads that word. A
`uint` in `SOURCE_VERTEX_RING`, which GLSL ES 1.00 lacks, failed both paths of WebGL1 by the name
`VertexRing`, and WebGL2 drew. A script that is not kept ran `driveContextPaths` alone for these
two runs, and no log of them is kept.

Verified on 2026-12-22: each front-end at `04f256d1` draws what `ef2968d3` draws, with 0 pixels
apart. Each source that the head opens equals that of `04f256d1`, byte for byte. The
desktop drew under Xvfb, on OpenGL 4.5 Core Profile, Mesa 25.2.8, as its log gives. The page drew
on Chromium 153.0.8010.12 with SwiftShader.

On the desktop, that holds for each frame of `xvfb-run -a binaries/pga_visualiser --hidden
--storyboard:<directory>`. It also holds for `--hidden --drive-font-faces --demo --frames:200
--screenshot:<path>`, which runs the scripted clock. On the page, it holds for the opening scene and
the default demo, through each path of `driveContextPaths`. A Playwright script that is not kept
took them on the simulated clock of the harness, with `loadDemo` and `page.screenshot` with CSS
animations finished. ImageMagick `compare -metric AE` counted the pixels.

Each of these pictures repeated to the pixel on one build, so a count above 0 would show that the
two builds draw differently.
A `--screenshot` on the real clock did not repeat: two runs of one binary differed in 95 pixels.

## Algebra boundary

The **algebra owns geometry**: what a thing is and where it stands. That covers construction,
incidence, meets, joins, projections, nearest points and side tests. It covers the camera, the rays
cast from the screen, the lattice lines, the axes, and everything at the horizon. The **picture owns
representation**: how geometry becomes GPU primitives, such as the disc and the rim of a plane, and
the across-vector of a ribbon. The picture is built with whatever arithmetic is quickest.

**The compiler enforces the boundary.** `mesh.nim` imports `euclid.nim` and nothing else, so it
cannot name `Multivector`, and `euclid` reaches `pga/algebra.nim` alone. `objects.nim` is the
vocabulary of the algebra, and names no Euclidean type. `boundary.nim` is the one module that speaks
both, so every lift and read-out is findable in one file. `tessellate` is the geometry side of
drawing, and calls down into `mesh`.

**A PGA equation on the geometry side is never replaced with linear algebra.** The library is what
this project exists to exercise, so a cost that it carries there is a finding. It is restructured in
the terms of PGA alone: an invariant multivector hoisted, or one join shared across pieces that
provably share it. What may leave the algebra is the *picture*, and there the algebra is the
reference that the shipped form is proved against. The cross product of the across-vector is held
equal to the triple join, and every stepped disc point to the multivector sum.

The dense 16-coefficient `Multivector` stays, because a change to its storage changes what is
measured. On JS it is a 128-byte `Float64Array` that V8 allocates off its heap, at 1 µs each.

**The picture writes each value in place, one field at a time.** The six operators of `euclid.nim`
that return a `Position` or a `Direction` set `x`, `y` and `z` in turn. `addRing`, `addDisc`,
`addRibbon` and `addDome` write each field of their record into its slot, as `addPoint` writes its
vertex. The JavaScript backend copies an object constructor through `nimCopy` wherever it assigns
one to `result` or to a slot. A field write is a plain store.

Each write does the constructor's operations, in order, so each result is the same to the bit. On
the C backend `noinit` skips each operator's zero fill, so it emits the constructor's stores. Cost:
a statement for each field.

**Each routine that a frame calls writes into a target that its caller holds.** On JavaScript a
routine copies each object that it returns, a result of a call too (`genAsgnAux`). So the frame
calls a form in place, as `drawExtentInto`, with a `var` target, which its value form wraps. `fade`,
`carried` and the four readers of the view are templates on JS, and funcs on C. Cost: two forms of
each such routine. `carried` takes its motor by name, as its template reads it twice.

Measured on 2026-12-18 by a probe that is not kept, which reads the maker of each outermost
`nimCopy` off the stack. A still frame of the largest demo, with nothing picked and no pointer,
copies 33 values of the project at `9944a73c`, against 3,364 on `efc735f3`. It copies 10,225 of the
library, against 10,224. On 2026-10-04, under SwiftShader at 1200 by 900 px, the six operators alone
took its median to 1.0 ms. It read 1.5 to 1.7 ms before.

**An outline is written into its storage in place, and built whole only where its kind changes.** On
JavaScript the literal of an `Outline` allocates 314 screen positions for the arrays of every kind,
and copies 302 of them one by one. So `initOutlineInto` builds it whole where the kind changes, and
otherwise zeroes each count, flag and lone point. Each array keeps its points past its count, and
every reader walks to the count (IV.6). Rejected: a zero fill of each array in each frame, which
writes 302 points that no reader reads.

**The loop of a plane steps round its circle twice, and holds no point of it.** The first walk reads
the depth of each point alone, and keeps which points stand in front. The second projects each point
kept straight into the outline. `weightClip` spells the depth once for the projection and for
`depthAlongSight`, so both walks read the same bits. Cost: one more step round the circle for each
point kept, where a held point cost seven copies, 448 in each frame.

Measured on 2026-12-18 by the same probe, at the opening scene, at `2961638b` against `2f30c717`. A
frame with the pointer over the plane copies 98 values of the project, against 959. A frame with a
point picked copies 92, against 399, and one with the plane picked 96, against 957. The library
calls of each such frame match function by function, and so do its copies. Against the 33 of a
still frame, the hover frame copies 65 more, and a picked frame 59 to 63 more. Those stay in the
overlay, the aim and the hover pick.

*Checked.* Verified by `suites.nim`: an outline shaped into storage that another outline filled
reads as one shaped fresh, over 180 pairs. Storage of each kind, with every field off its zero,
clears into each kind as a fresh outline. The loop of a plane emits the points of the walk that held
each point, bit for bit, over 192 views, 127 of them cut. A place reads in front from its depth
alone where its projection does, off an oblique camera and on the floor itself.

Verified by breaks on purpose, 2026-12-18. Each of the 19 resets, left out alone, fails the test of
storage astray, and 10 of them fail the test of shaped pairs. A sum of depth in another order, and a
test of `>=` for `>`, each fail the test of depth. Verified by driven check: `counted.ts` holds the
outline and each picked frame to its baseline.

**A count holds the design, as it holds a fault close to its speed bound** (Clocks of the driven
checks). `driveCopiesStill` counts the outermost `nimCopy` calls over 3 still frames of the largest
demo, each of which places, builds and flattens the whole scene. The check fails at one copy of the
own code of the project for each object. `counted.ts` holds a still frame with nothing picked to its
baseline, so it fails at one copy more (Counts of the machine). Rejected: a reading of the emitted
JavaScript for the six operators alone, which passes a copy for each object at any other site.

A copy that a function of the reference library asks for is counted apart and reported, and never
bound (Render paths). The check names the maker of each copy by the function that calls `nimCopy`.
Over 3 frames at 5,038 objects it reads 1,977 copies of the project and 31,989 of the library, at
`b7fe4e4f` on 2026-12-18. The pointer rests over the canvas there, and the hover under it makes
most of the project's: 4,470 before the outline was written in place.

**The hang of the selection menu writes its place field by field too** (Interaction model). The page
hangs the menu on each frame that it shows, and an object built into the result of the hang costs
one `nimCopy`. `driveMenuHungCopies` hangs a small menu and one larger than the view, from 25
anchors past, near and between the edges of the canvas. It counts the outermost `nimCopy` calls, and
fails at one. Rejected: a bound in `driveCopiesStill`, which passes fewer copies than the scene has
objects. Verified by a read of the emitted code, 2026-10-24: no `nimCopy` stands in `pointMenuHung`.

**A read in place builds nothing.** On JavaScript, `geometryAt`, `anchorOverrideAt`, `colour` and
`origin` are templates. Rejected: a `lent` func there, which builds its default result at each call.
That is a multivector of 128 bytes, an `Option` and its `Position`, an `Rgba` or a `Position`.
Placing reads each live geometry and anchor once a frame, 5,038 in the largest demo, and emission
reads each drawn colour and origin. A `let` of a template that ends in a `block` copies as much.

**The `block` keeps the read a value.** A write through a template fails to compile, as a write
through a `lent` func does, on both backends (`test_scene`, `test_mesh`). The slot alone would be a
location that a caller could write unrecorded (Scene storage). `colour` ends in its slot alone,
since a `const` table refuses a write, and a `let` of it aliases. On C all four are `lent` funcs,
which return a pointer and build nothing. Rejected: the templates on both backends, since a `block`
on C copies through a temporary, and `noinit`, which leaves the default built on JavaScript.

**A count holds the design, as it holds the copies.** `driveBuiltStill` wraps the constructor of
`Float64Array`, and counts each array of one multivector's length over 3 still frames of the largest
demo. The check fails at one multivector of the project's own code for each object. One that a
function of the library builds is counted apart and reported, and never bound. That count above zero
also shows that the wrapper saw multivectors at all. In `counted.ts`, the calls of a still frame
hold each template, and the copies of a pool strip fill hold `colour` and the strip's return.

Over 3 frames at 5,038 objects the check reads 1,467 multivectors of the project and 7,605 of the
library. On `64efd55d`, which adds the check to the page of `28c559ae`, it reads 16,581 and 7,605.

Measured on 2026-10-24 on one delegate, on the real clock, by a harness that is not kept. It loads
the largest demo at 1200 by 900 px under SwiftShader, and reads the median of `ms_place` and
`ms_build` over about 50 frames. Three runs of `main` at `28c559ae` and of this design ran in turn.
With the diagnostics shut, placing reads 7.7 to 8.1 ms against 10.8 to 12.0, and the build 9.5 to
10.0 ms against 12.7 to 14.0. With them open, the page also times the placing and the emitting of
each object. In each run here that adds 3.7 to 5.4 ms to placing, and 5.6 to 7.4 ms to the build.

**A lift writes its coefficients, and a read-out reads them.** Geometry goes through the operators,
and the crossing is the coefficient table. A sum of blades made 23 arrays for a motor, and a write
makes one. **`sight` reads the stance once for each event**, off one lift.

**The geometry of the camera goes through the algebra, and what only sizes or clips the picture does
not.** The pitch of a finger carries its direction through the motor of `turnAbout`. The level axis
is the normal of the pencil that the sight and world up span. A held point stands on the ray of the
finger, a step short of the orthogonal projection of the pivot onto it. Depths along the sight are
heights over the plane through the eye, distances are `distanceBetween`, and sides are `inner`.
The near clip, the world size of a pixel and the culling of chords are the picture's.

**Readings and places go the same way.** The roll, the azimuth and the elevation are inner products
with the world axes, and every distance that the camera acts on is `distanceBetween`. The places and
frames of the orrery are the algebra's as well (Demo: the solar neighbourhood). Outside it stand
only the reading of catalogue angles into a direction, and the picture.

**The tessellation assembles before it emits.** Each loop resolves its places through the algebra
into a `DrawScratch`, and emits after. For the lattices and the axes the seam is between two procs.
`placeObject` answers what a drawable is and where, from the multivector alone, so the answer holds
while the camera moves. `tessellateObject(placeObject(...))` is what `addObject` is.

Two steps stay on the placing side inside `tessellateObject`: the stand-off of a horizon point, and
the two vanishing points of a line. The cut that the panel reports is by kind of work, and not by
proc. `tessellate` takes its scratch as a parameter: the desktop hands it swap arena memory, and the
browser a fixed buffer.

**A timed stretch is charged at its end, so nothing leaves it early.** `timed` reads the clock on
entry, and again as its last statement, so a stretch that leaves before that read is never charged.
So `timed` refuses at build time a `return`, and a `break` or `continue` that no loop or block
inside catches. `placeInto` times one call to `placeUntimed`, whose answers leave by `return` inside
its own body. That body is a pure function, so `toPlacement` places an object for a `func` that
holds no frame, and charges no side. The aim of the camera does so for staged geometry.

Rejected: a `try`/`finally` bracket, which puts a `try` around the placing of every object, at a
cost that is not measured.

**`pointFrom` tallies each read while a reader counts.** `countPointsRead` opens the gate
`IS_COUNTING_POINTS_READ`, and only the suite opens it. Closed, a read costs a load and a branch in
the emitted JS. The tally writes a global, which a `func` may not do, so a `cast(noSideEffect)`
covers it alone. Rejected: `pointFrom` as a `proc`, which makes each `func` that reads a point a
`proc`. Rejected: a build flag, since an instrument is gated on its reader (STYLE.md).

**`toMultivector` tallies each lift of a motor the same way**, through `setCountingLifts`. The suite
opens it, and so does the driven check of the page, through the bridge (Camera). **`kindInto`
tallies each classification the same way**, through `setCountingKinds`, for the suite and for the
driven check of the page (Render paths).

**`isHorizon` tallies the tests of one multivector**, for the suite alone (`countHorizonTests`). It
matches that multivector coefficient for coefficient. A read can join a plane of its own, as
`spanPerpendicular` does. A test of the horizon of that plane is no test of the object.

**There is no debug layer, and nobody is to reintroduce it without an instruction.** A switch that
drew every multivector a frame computed, as what it is, never helped to resolve anything.

*Checked.* Verified by `suites.nim`: each moved form, lift, `sight`, depth and held point is pinned
to its reference. Verified by a 400-step camera trace: read-outs within 1e-13 of the vector forms on
both backends. Verified in Chromium at 390 by 844 on 2026-09-25 against the vector forms, in four
interleaved pairs, each the best of seven runs. A turn of a finger takes 223 to 251 µs in free aim,
against 144 to 158. A turn and a frame build take 0.93 to 0.94 ms, against 0.86 to 0.94.

Verified by `suites.nim`: placing charges the placing side on each of its seven exits, and a stretch
that leaves early fails to build. Verified by driven check: a still frame under the largest demo
copies fewer values than the scene has objects. It also builds fewer multivectors than the scene has
objects. Verified by `suites.nim`: a geometry read by handle refuses a write, on both backends.
Verified by a read of the emitted code on 2026-10-04: no `nimCopy` stands in the six operators,
`addRing` or `addDisc` on JavaScript. On C each operator is three field stores with no fill.

Verified by a read of the emitted code of the suite and probes on 2026-10-24. On C, `geometryAt`
returns a pointer, and a `block` copies through a temporary. On JavaScript, a `lent` func builds its
default result, with `noinit` or without. A probe of that day: through a template that ends in the
slot alone, a whole write compiles. So do a write of a field and a `var` argument. Probes on 2.4.2
and 2.4.4, 2026-12-17: a `let` of a template copies even from an unchanged parameter.

## Origins

**Three origins, as a GPU pipeline has three spaces.** The world origin is world space: the scene
stores each object about it, and stores nothing else. The view origin is view space: each frame is
reckoned about it, near the camera, through `camera.moveOriginView`. The model origin is model
space: an operation holds its operands about it, at a point of one of them, through `originModel`.

**Only the world origin is stored.** A GPU stores a vertex in model space and derives the others.
This scene stores in world space, and derives the view and model spaces inside the calculation that
uses each. Rounding grows with the distance from the origin a number is held about. So each
calculation is held about the origin nearest what it serves: a frame about the camera, an operation
about its operands. Storage keeps its step far out, a cost (Classification at any scale).

**The view origin follows the camera every frame.** It is the double nearest the eye, and each
front-end moves it there once for each frame, before anything reads the stance. `Camera.motor`
carries the reference stance to the eye about the view origin, so the eye keeps the remainder that
no world double can hold. The step between two origins is exact for nearby doubles, and the motor
slides back by it, so that remainder carries over exactly. The move reads the eye and frame off the
one lift that `sight` makes.

A still camera stands within half a world step of its origin. So a still frame leaves the origin and
the motor as they were, bit for bit.

Two million units out a double steps by 17 to 35 m. An eye held as a world double there wobbles an
orbit 150 m wide on that step. It cannot name an orbit a metre wide at all. Rejected: an origin held
in steps, which saves nothing, because every frame builds every record (Render paths).

**Every calculation of a frame reads about the view origin.** That covers the eye, the frame, the
pivot, the extent, the transform and the frustum. It covers picking rays and hits, outlines and
labels, framing and aim, and the drags. Each world value enters the frame once, by a subtraction
(`euclid.toView`). A placement is read by its place, so a line or a plane slides by plain
translation of its support. It keeps its arms, and no slide runs for each object.

Where the algebra meets a world object with the eye or a ray, it builds the line or plane through
the place so read. So a world plane met with a ray far out lands on the world step.

The aim stays world's, because it has to compare equal frame to frame while the origin moves.
A destination stance is held about the place it lands on, and carries that origin
(`CameraStance.origin`). A pick or a framing stands its pivot on the world place of its object
(`camera.stanceRepivotedAt`). The slide that builds it composes onto the camera's motor, with the
view origin at the eye, so no number far out enters it. At progress 1, `toward` returns the
destination itself, so an ease lands on it bit for bit while the view origin moves under it.

Rejected: a destination held about the view origin of the eye it starts from. Far out, its pivot
rounds off the object, and an orbit then swings the object across the frame. Rejected: the screw at
progress 1, which rounds off the destination from millions of units away. The point that a right
drag holds carries its origin too.

**Records are float32 about the view origin, with no split into parts.** Emission reads each world
place about the view origin and hands it on, and the five record writers store what they are handed.
So the one subtraction for each object sits at that read. The furniture and the horizon are reckoned
about the view origin from the start. A lattice line a decimetre apart two million units out has no
world double to lift it back to.

The eye that the shaders take is the remainder, about zero at world scale, and so is the translation
of the transform. Dropping it would snap an orbit a metre wide to the world step.

Rejected: 64-bit positions on the GPU, which WebGL1, WebGL2, WebGPU and GLSL 3.30 do not have. Both
front ends would emulate them as pairs of float32. A ribbon record would hold 22 floats, not 16, and
its positions would cost 10 to 20 times the arithmetic, unmeasured. Rejected: a vanishing point
stored at infinity, with w = 0. Neither has a fault to fix.

Verified by `suites.nim`: the reference holds a line through a body within 0.1 px of it, the camera
0.001 to 1e-6 off. A page probe, not kept, read it under SwiftShader on 2026-11-15. It found 0.05 to
0.08 px at those orbits, against 0.02 px at an orbit of 1. No kept check reads the shaders there.

**What stores or shows the stance converts at that edge.** History's steps and the panel's motor are
about the world origin (`stanceWorld`). So are the drive's readings of eye, pivot and anchor
(`eyeWorld`, `pivotWorld`). Cost: a stance that history restores far out lands on the world step.

*Checked.* Verified by `suites.nim`:

- an orbit 1 m and 150 m wide, 0.41, 2.1 and 4.7 million units out, holds its pivot over 2,000
  steps. It stays within a millionth of its distance, and lands where one turn of their sum lands;
- 10,000 moves of 0.3 m out and 10,000 back carry the remainder over exactly. The eye goes 3 km, and
  comes back to within a millionth of a move, and to within one world step as world reads it;
- a moved camera carries the view origin to its eye, and a still one leaves the origin and the motor
  bit for bit;
- a transform about the view origin agrees with the world one, and keeps the offset of a moon a
  million units out;
- every record of a point, line, plane and the sky stands about a view origin a million units off.

Verified by a probe that is not kept, on 2026-10-05, against `0fdcfcfc`. The 2,000 steps hold the
pivot to 1.9e-14 of 1 m, and to 2.8e-14 of 150 m. On `0fdcfcfc` the 150 m orbit moved its pivot 398
m, and 873 m at worst. There an orbit asked for at 1 m was floored to 150 m, and the 10,000 moves
out moved the eye 0 m. Here they move it 3,000 m, within 1.3e-11 of a move of their sum.

**Cost: none that the frame shows.** Each moving frame slides the motor once, and each object is
read about the view origin by one subtraction. Measured on 2026-10-05 on one delegate, under the
lock of the gate, in three interleaved pairs, `0fdcfcfc` first. The page runs at 1200 by 900 px
under SwiftShader, with antialias, and times 6 s of frames for each scene, as Algebra boundary
describes. Its median frame callback reads 0.9 to 1.1 ms at the opening scene, against 0.8 to 1.1
on `0fdcfcfc`. At 5,038 objects it reads 1.1 ms still, against 1.1 to 1.2, and 2.2 to 2.3 ms in
orbit, against 2.2 to 2.4.

The clock of the page resolves 0.1 ms, so every pair overlaps. The `--timings` of the desktop reads
300 frames. Its median frame read 5.29, 5.54 and 4.68 ms at the opening scene, against 5.10, 5.01
and 4.72 ms. At 5,038 objects it read 80.5, 84.9 and 85.5 ms, against 85.7, 85.9 and 84.1 ms. Its
tessellation read 14.7, 15.4 and 15.5 ms there, against 15.5, 15.4 and 15.4 ms.

Verified by driven check (`driveFarOrbit`), in Chromium on 2026-10-05. The farthest point of the
demo, 4.72 million units out, is picked and held at its fill, 217 m away. It stands 0.001 px off the
middle of the frame before and after a drag of 180 px that turns the view 0.450 rad. Against the
page of `0fdcfcfc`, the same check read 403 px off the middle, and the drag turned nothing.

## Classification at any scale

**An object is judged against its own scale, and never against an absolute tolerance.** One world
unit is one astronomical unit. A join of two points a metre apart, one unit out, carries
coefficients near 1e-12. The library's `TOLERANCE_ABS` is an absolute 1e-9, so the library alone
reads that line as no object. So `objects.classify` reads the grade of a copy divided by its largest
coefficient. A coefficient over a billionth of the largest then counts.

**The copy is skipped where it changes nothing.** Where the weight `E4` is one or more and the
library reads one grade, the largest coefficient is at least one. The threshold of the copy then
stands at or above that of the library. The copy then keeps a subset of the same coefficients, the
largest among them, and reads the same grade. Every unit-weight point takes this path.

**Horizon is weight against bulk.** `isHorizon` reads an object as horizon where its weight norm is
no more than a billionth of its bulk norm. That is an object more than a billion units out.
`boundary.position` weighs the weight of a point against its bulk in the same way, and
`motors.turnAbout` refuses an axis by the same rule. The library does not change (Algebra boundary).

**A scene and a preview hold each object in range.** `objects.coefficientsHeld` keeps the largest
coefficient of an object between 1e-60 and 1e60. Outside them it takes the copy that `scaleFree`
gives, which names the same object. So a person who types `1e300` keeps an object, whose row shows
it at its own scale.

The anchor of a plane multiplies four coefficients, so it leaves the range of a double past 1e77. A
plane out there was drawn through the origin, and one past 1e154 ended the program.
`addObject`, `setGeometryAt`, `previewStaging` and `applyOperation` hold what they take or answer.
So a frame asks of no object in the scene. An edit form that stands open asks for what it stages.
Rejected: a bound that each field refuses a number past, since a product of two objects in range can
leave it too.

A value that names no object keeps its size, because a scalar is a value. So a product of it can
leave the range of a double, and a product of two objects never does. A value that is not finite is
held as NaN alone. It draws nothing and says so, and the camera never faces it. A file can hold one,
and to refuse the file would cost its reader each other object.

Norms square to subnormals under 2^-511, and to infinity past 2^512. So where both are under 2^-450,
or either is infinite, `isHorizon` reads a copy scaled exactly by 2^±600. Otherwise it pays two
tests. Rejected: a `scaleFree` copy on each test, which adds a call and a copy on the normal path.

**An assembled point is read by its weight alone.** `pointFrom` reads a point that a caller builds
as a unit point plus weightless directions. Its weight is exactly one, and its bulk says only how
far out it stands. So `pointFrom` tests the weight against zero, and not against the bulk.

The horizon stands at `FRACTION_HORIZON` 0.9 of the far bound from the eye, and a camera 5.6e7 out
puts it past a billion units. There a test against the bulk reads each point of the horizon as a
direction, and the assert in `pointFrom` stops the frame loop. The anchor and the pick of a star
build the same point, so a star past a billion units would have no place to pick.

**The eye of the camera is read so too.** Against its bulk, an eye past a billion units reads as a
direction. That ended the program, and a zoom key held out for 16 seconds came to it. The far limit
stops that zoom (Zoom), but an eye still comes so far from the origin. An object can stand almost a
billion units out, and an undo reads the eye about the origin.

**A product that a caller builds on the spot is judged against its factors**, because rounding of
zero carries no scale of its own. `euclid.normalize` and the four direction readers of `boundary`
take a `scale`, and refuse a direction no more than `TOLERANCE_ABS` of it. A caller that wedges unit
directions passes one, so a parallel pair names no direction at 1e-9 radians. The default of zero
refuses only a direction with no length. The test of the ribbon stays in world units, as the tests
of its shaders do, since its segment is the picture's.

**A catalogue operation runs about a point near its operands.** `scene.applyOperation` slides its
operands to a local origin through the motor of the library (`motorSliding` and `carried`). It
applies the operation there, and slides the result back. About the world origin, the join of two
points a metre apart, one unit out, computes its moment `p × q` from products near one. That moment
cancels to about 1e-5 of itself, and both points stand hundreds of kilometres off the line.

Only the operations of `OPERATIONS_SLIDING` run so, the fifteen that commute with a slide. The other
twelve read the origin itself, as support, bulk and the central projection do. So they run about the
world origin, which is the origin they mean. The origin is the place of a point operand, the first
operand's first, because the cancellation is about the point that is joined. Else it is the anchor
of the first finite operand, its support, and else the world origin.

A slide back adds `t × d` to a small moment, and cancels nothing, so the rounding is `ε` of the
distance slid. That is 33 µm one unit out, and about a millimetre thirty units out. Each slide keeps
only the grades that its multivector occupies. A rigid slide keeps every grade, so a coefficient on
another is rounding of the sandwich. A join a metre across one unit out reads it as a mixed grade.

Measured on 2026-10-05 by a probe that is not kept, over 2,000 random pairs one unit out, beside the
earth of the demo. The line held both points within 47 µm, where about the world origin it stood 182
km off at the median. A plane joined from three such points held them within 0.45 mm, and a meet
with a crossing plane within 0.29 mm. Rejected: a pair of doubles for each coefficient, which the
dense `Multivector` of the library cannot carry.

**An operation answers zero for rounding of zero.** `scene.applyOperation` applies the operation
again to scale-free copies of its operands, as they stand about the local origin. Where the largest
coefficient of that second result is under `TOLERANCE_ROUNDING` times the scale of the point they
slid from, the result is zero. A sum is judged against its larger operand instead. Each operand
carries the rounding of where it stood, so the scale of that point keeps rounding far out at zero. A
point met on its own line then joins with it to nothing, near the origin and two million units out.

The drag and both apply pickers read it so, and the outline tests an eye on its line in the same
way.

**`TOLERANCE_ROUNDING` is `2^(2·4)·ε`, about 5.7e-14**, the worst rounding of one product of two
multivectors against its factors' scales. Within five units of the world origin, a point met on its
line joins it to about 2e-16 of its operands. Two million units out, at HD 222237 b of the demo, the
point stands up to 2e-8 off the line, against a bound of 1.2e-7. Points a metre apart join, about
either one, to 6.7e-12 of their operands. Measured on 2026-10-05 by a probe that is not kept.

**The panel prints a term over a billionth of the largest finite one**, and each term that is not
finite (`scene.formatMultivector`). A metre-long line prints its three terms, not `0 𝟏`.

**Rejected: an absolute tolerance of more places.** With `-d:pga.tolerance_places=12` the suite
passes, but the floor only moves. The smallest coefficient of a metre join one unit out, beside the
earth of the demo, is 1.04e-12, just above it. At 15 places, eight cases fail, because they compare
with zero through `=~`. Measured on `f779cec8` on 2026-10-05, by a probe that is not kept.

**Cost: rounding that stands alone reads as an object.** A stored object of pure rounding is drawn,
where the tolerance of the library refuses it. Only a caller that holds the factors can refuse it.

**Cost: storage far from the world origin still steps**, because each object is stored about the
world origin alone. A double steps 0.5 mm at 30 units, and 1 m at 60,000. Two million units out it
steps 17 to 35 m, as at HD 222237 b of the demo. Points a metre apart there are stored as one.

Rejected: an exact place stored with each object, because the origins of a calculation stay implicit
in that calculation. A join holds a metre wherever storage holds one. It runs about the point it
joins, so its rounding is `ε` of the distance of that point from the world origin.

**Cost: more work in each classification.** Measured on 2026-10-05 on one delegate, under the lock
of the gate, against `0d47eab3`, as the largest demo is placed. Release C held its 0.5 ms. Release
JS on Node 22 read 26 to 30 ms, then 27 to 36 ms. The debug desktop's tessellation rose from 12.7 to
14.5 ms, and its frame at p50 from 80 to 87 ms. The commit of the `Pruned` row keeps each pair.

Both front-ends place every object in each frame (Render paths). The desktop asks `isHorizon` of
each row of its objects list that it lays out. That second norm, and the second pass of
`formatMultivector`, are most of what the desktop frame gained. The cost to the page's frame is
unmeasured.

**Cost: three slides for each catalogue operation.** Measured on 2026-10-05 on one delegate in the
lock of the gate: the median of 21 runs of 2,000 calls. Each pair is `7119f4cb`, then this design:

- debug C, a join or a meet: 5.1 to 5.4 µs, then 32 to 41 µs a call;
- release JS on Node 22, the same calls: 20 to 33 µs, then 85 to 177 µs a call.

A drag over an object calls it up to seven times an update: three proposals, one preview, and three
menu offers. The apply section calls it once a frame, and no path calls it for each object.

*Checked.* Verified by `suites.nim`:

- a join of two points a metre apart is a line, one unit out as near the origin;
- a line a metre long holds both its points, one unit out as near the origin, as placed;
- a plane a metre across holds its three points, and a line meets it where it crosses;
- points that coincide, and a point lying on its line, join to nothing, near and far;
- the catalogue's joins, meets and projections give what the library gives, near and far;
- the catalogue runs about a local origin exactly the operations that commute with a slide;
- a line a metre long prints the terms it carries, and no rounding beside them;
- a value reads in the horizon or out of it alike at each scale, on either side of its ratio too;
- an eye standing on the line has no side to flank it from;
- a line and a star drawn at a horizon of 4e9 land where the algebra puts them, and the star's
  anchor reads its place;
- a star stays pickable from a camera 1e8 out, whose horizon stands 1.8e9 off the eye.

Verified by a probe that is not kept, on 2026-10-08. The wheel over Sol in the largest demo carries
the eye 6.8e9 from the pivot with no page error. Under the bulk test, the page stops near 5.6e7.

## Motors

`motors.nim` holds the rigid motions that `pga` lacks. A motor is one value that carries a turn
about a line and a slide along that same line.

**The library has the parts, and not the whole.** It carries the geometric antiproduct (`⟑` for the
base form, `⟇` for this one), the antireverse (`~∘`), the weight and bulk split, and `unitize`. It
carries no motor type, no `exp` and no `log`.

The library names a motor once, among the compact types that it has yet to write
(`multivectors.nim`). It carries `MultivectorEven`, the even-grade set that a motor lives in, but
its operators take a full multivector. So this module stands in until the library carries motors.
A compile guard refuses the build once the pinned library carries its own `exp`. Nothing here
reimplements a library operation, which Article II.8 forbids.

**A motor lives in the algebra of the antiproduct, and not in that of the base product.** A probe
read the rows below off the pinned tree, and the suite pins every one of them.

- The identity is `𝟙` (`E1234`), because `⟇` is the product that motors compose through.
- The turn generator is the line direction (`E41`, `E42`, `E43`), which antisquares to `-𝟙`.
- The slide generator is the line moment (`E23`, `E31`, `E12`), which antisquares to zero.
- The sandwich is `Q ⟇ m ⟇ ~∘Q`. One form serves a point, a line and a plane alike.
- A turn by `+θ` about a unit line is `exp((θ/2)L)`, right-handed about the direction of the line.
  `turnAbout` holds that sign.
- A slide by `t` is `𝟙 + ½t`, with `t` written as a moment, and `motorSliding` holds that sign.
- Motors compose right to left, so `m.carried(a).carried(b)` is `m.carried(b ⟇ a)`.

The base product is not this algebra. Under `⟑` the two halves swap roles: the moment squares to
`-1`, and the direction squares to zero. A sandwich built there turns about the line at infinity
rather than about the line meant, and both products compile.

**The signs of a turn and a slide are the signs that Lengyel writes.** At the pin, the antiproduct
of two basis elements is the right complement of the product of their left complements, as
`/((\m) ⟑ (\n))`. That holds for all 256 pairs, so the signs of a motor follow from the table.

**Neither `exp` nor `log` needs a degenerate branch.** Both read two series of the half-angle,
`sin(a)/a` and `(a*cos(a) - sin(a))/a³`, which are finite at zero, where they read 1 and `-1/3`. A
pure slide falls out of the same expression, because its direction is zero, and so does a pure turn.
No branch means no branch to get wrong.

`ANGLE_SERIES` at 0.1 chooses the series, through `a⁶`, over the closed form. That form subtracts
two values near `a` to reach one near `a³/3`, and loses `3ε/a²`: 7e-14 at 0.1. The next term of the
series is under 1e-14. Rejected: a crossing at 1e-4, where the closed form is 7e-8 off.

**`log` takes the short way round.** A motor and its negation carry every point alike, so `log`
reads one with a negative antiscalar through its negation. The half-angle then stays at or under
`π/2`, where `sin(a)/a` stays above 0.63. Without this, `log` of a motor near a full turn divides by
zero, and a full turn names no axis to return. So `exp(log(Q))` is the same motion as `Q`, and the
same coefficients only where `Q` turns by less than a half turn.

**Normalisation is the library's `unitize`, and `log` reads a motor at any weight through it**,
since a multiple of a motor names one motion. `log` fails where `unitize` leaves the weight off one:
zero, or a weight whose square leaves the doubles. A finding against `unitize` is the library's.

**Each routine that reads part of a value fails on any other part.** `exp` reads a bivector, `log`
and `toMotor` the even grades, and `motorSliding` a weightless point, by the bases of a form of the
library. Each keeps the whole `Multivector`, as IV.8 allows, and fails at once on another part
(IV.4). The test is exact, as a product of values with no other part writes zero there. Rejected: a
narrower form as the parameter, since the operators of the library take the whole `Multivector`.

**A carry takes its antireverse itself**, so no caller hands in one that disagrees with its motor.
Rejected: a type that holds both. Each build of it copies the motor on the page, and a still frame
copied 4,886 times, over its bound of 4,858. Cost: these tests and each carry's antireverse add 537
calls to a still frame with a point picked, and 1,095 with the plane. `unitize` in `log` adds 103 of
those calls, and 2 copies, as frames after a pick ease. Verified by `counted.ts` and a break on
purpose, 2026-11-26: with it undone, the frames copy 4,856 and 10,014 times.

**The stance of the camera is the main caller.** `camera.nim` builds `Camera.motor` with `turnAbout`
and `motorSliding`, composes it with `wedgeDotAnti`, and reads it back with `carried`. The orrery
turns by two constant motors, and the catalogue slides operands through `motorSliding`.

*Checked.* Verified by `suites.nim`:

- the antisquare of each generator, and the swap that the base product makes;
- a turn about the z axis against `cos` and `sin`, at six angles, the half turn included;
- a turn about a line off the origin, which carries the origin about that line;
- a horizon line, which names no axis and turns nothing;
- a slide that carries every point by one offset, in two terms and no more;
- `exp(log(Q))` against `Q`, and unit weight, over 64 screws, each seventh far below `ANGLE_SERIES`;
- `exp`, `log`, a slide and `toMotor` against a part outside theirs, and `log` at six weights;
- both series of the half-angle against twenty terms of each, to a trillionth, up to `π`;
- the identity, the inverse through `~∘`, and the grade that survives a sandwich;
- the distance and the weight that a rigid motion keeps;
- the order of composition.

Verified by a probe on 2026-10-22: the complements give the antiproduct for all 256 pairs at the
pin. Under the opposite signs, 127 cases of the C suite fail, and under these signs none fails.

Assumed: that `unitize` is the motor norm for any unit motor. The suite reads it back for every
motor that `exp` builds. Nothing renormalises a composed stance. Natively on 2026-09-24, 10^6 turns
of up to 0.05 radians left its weight 8e-14 off unit and its pivot 5e-12 off.

Unmeasured: the cost of a sandwich, which is two dense antiproducts.

## Selection and outlines

`selection.nim` is shared. It holds an ordered fixed-capacity list of handles, as a plain value
type. **Order is the whole point**, because an operation reads its operands by position: the first
handle picked is `𝐦`, and the second is `𝐧`. `Selection.revision` counts real changes, so the frame
record and the desktop panel compare one integer, and not 5,040 handles, in every frame.

Selection is **not** part of `Scene`. It is never saved and never on the timeline, and a step keeps
each pick that still names its object (Undo/redo). `pruneDead` runs after a removal, because a freed
handle goes straight back to the next add.

**The walks of a frame read one mark for each handle, and never the selection.** Both front-ends
mark each pick once in `MARKS_PICKED` before the walks, through `selection.markOnto`, and clear the
marks after them. `contains` walks the list, so a walk that asks it for each object costs the count
of objects times the count of picks. Rejected: a mark array inside `Selection`, which every copy of
a selection would then carry.

Measured 2026-10-02 on this container, an Intel Xeon at 2.80 GHz with 4 cores, by a scratch program.
It picks every handle of a `Selection` at `OBJECTS_MAX`, and times twenty frames of two walks each.
On C at `-d:release`, one frame costs 17.2 to 18.4 ms with `contains` and 0.012 ms with marks. On
JavaScript under Node 22, it costs 53.8 to 54.7 ms with `contains` and 0.50 to 0.56 ms with marks.
Each range is three runs.

**A selected object is drawn over every other object.** Each mesh has one watermark,
`index_overlay`, a `MarkOverlay` that holds the index plus one. Zero reads as no mark, which a `var`
of a mesh holds, as index zero means "all of it". A second pass then runs over **every** primitive
kind, against a depth buffer cleared first, so selected objects still reject one another by depth.

Rejected: an `Option[int]`, which JavaScript copies at each clear and mark, and a field default,
which no `var` takes. Rejected: the depth test turned off, under which a planet selected after its
moon buried the moon in front of it. Rejected: a tail on each kind, which left a selected line
tinted by a later veil. Rejected: a third `Meshes`, which reserves every cap for a run that is
usually one object. On the desktop the marks draw on the **background** list of Dear ImGui, beneath
the panels, and the drag menu alone stays foreground.

"Just built" and "currently selected" are one mechanism. There is one outline for each selected
handle, in plain white, and every construction path replaces the selection with the handle that it
created. Hover draws the identical outline at `ALPHA_OUTLINE_HOVER` 0.6, against
`ALPHA_OUTLINE_SELECTED` 0.9, and keyboard focus wears it too. Only a caller that passes a time gets
a pulse, so motion means selected. `outline.nim` shapes the outline to its object:

| Kind | Outline | How it fills |
|-------|--------|--------------|
| Point | Circle in screen space about the drawn point. | Sweeps clockwise from twelve. |
| Line | Two rails flanking its projection, one each side. | Runs out from its support. |
| Plane | A circle lying *on the plane*, outside its rim. | Opens from the disc's centre. |
| Horizon line | Two bands on the sky it circles. | Closes in from a quarter turn. |
| Horizon plane | The viewport's edge, inset by the gap. | Expands as a circle from the middle. |
| Horizon point | Circle about the fixed star it draws as. | Sweeps. |

All of them keep `GAP_OUTLINE` 6.0 px between the drawn edge of the object and the outline, measured
out from the drawn size. A ring of a point then hugs a wide disc and a dot alike.
`OFFSET_OUTLINE_RAIL` is `WIDTH_LINE_OBJECT`/2 plus the gap, which is 7.25 px. `WIDTH_OUTLINE` is
1.5 px, asserted thinner than the line that it stands beside.

**An outline reads a fixed few points out of the algebra, and never one for each sample.** A loop
and a band step their samples off `UNIT_RING_LOOP` and `UNIT_RING_BANDS`, through `onCircleAtInto`
and `onCircleAt`. The suite holds each point of a loop to a whole ring, and that ring to its
multivector sums. Rails read 14 points: the base and both far ends of each rail, in each of two
layouts, and two ends for the label. Bands read their two centres, and a ring, a loop and a frame
read none. A loop that sums its 64 samples reads 64, and its count fails.

Each render path strokes the outlines in its foreground layer, and never as scene geometry. A loop
on a plane would z-fight its fill, and an outline that the object can occlude is not an outline. It
follows no silhouette, as an outline of 3D modelling does, and nobody is to reintroduce that without
an instruction.

**A selected object wears its name above its outline.** The name has the own ink of the object, and
a halo in the colour of the backdrop. Hover and focus wear none. `outline.nim` decides where it
sits: centred, `GAP_OUTLINE` plus half of `HEIGHT_OUTLINE_LABEL` (16 px) above its top. Each
front-end centres its own text.

  **A label of a line keeps to its own left, beside its support clamped into view.** "Above the
  line" cannot be continuous, because which side is up flips as the line passes vertical. The side
  of the own *direction* of the line is continuous. So `outline.placeLabelBesideLine` pushes the
  label left, and each front-end, which alone measures its text, sets the clearance along the push.

  The anchor is the projection of the support while it is in view, held `MARGIN_LABEL_VIEW` 40 px
  inside the edge. Past that it slides along the visible stretch. Rejected: the upward side, which
  hopped five times on a camera path of 24 s where this hopped none.

  **The label of a horizon line stands above the leftmost point of either band**, its crossing of
  the left edge. It is pushed `MARGIN_LABEL_HORIZON` 12 px in from the edge. The rule that pushes
  the label of a line off its rail also pushes it off the band. Rejected: the highest point, which
  on a level horizon hopped between the two side crossings. Rejected: flush against the edge, where
  the name read as cut off.

  Its driven check orbits at rises of 0.15 and -0.15, 8.5° off the horizon, inside the frame rule's
  10.7° at 393 by 560 px. A label read during the ease back from 0.2 depends on frame time
  (repository issue 297).

  **The label of the frame of the sky stands inside the bottom-left corner.** It stands
  `MARGIN_LABEL_HORIZON` in from the left edge of the frame, and `MARGIN_LABEL_FOOT` 40 px plus that
  margin up. That keeps it clear of the page's scale bar, whose top is 33 px up, and it is pushed
  rightward the same way. Rejected: the top edge under the chip row, and the corner itself.

  **Every label is then held wholly inside the view.** `labelInView` clamps the measured box
  `MARGIN_LABEL_EDGE` 4 px in from each edge, on both front-ends. The page measures its text on the
  overlay layer, because text off the document has no length, and the hold then has no box.

  **The label of a plane stands on the column of the disc, at the height of the true top of its
  circle.** `outline.topmostOnCircleInto` solves the top of the projected circle in closed form:
  screen y is stationary where `(b·d − a·e) + (c·d − a·f)·sin + (b·f − c·e)·cos = 0`. Rejected: the
  highest of 64 projected vertices, which hops a segment at a time.

  Its **height** alone is used, and the label's x is the column of the disc's centre, which makes
  the flip invisible. At the edge-on moment the tops of the far rim and the near rim part in x. Both
  go to the horizon of the plane in y. Rejected: the own x of the top, which pops at the flip.

  **The halo is the backdrop colour, not the outline white.** A halo blends with the background to
  knock the surroundings out of the letters. A contrasting halo dominates them instead (Peterson,
  *Cartographer's Toolkit*; Dawson, *About label halos*). It is `WIDTH_OUTLINE_LABEL_HALO` 2 px of
  `Ink.Backdrop` at `ALPHA_OUTLINE_LABEL_HALO` 0.85, on a 16 px font face at weight 600.

  The desktop sets the label in `FONT_FACE_LABEL`, with the math and symbol font faces merged in, so
  `G = L ∧ c` keeps its wedge. It has no stroked text, so it draws the label at eight one-pixel
  offsets in the halo colour. The browser stages one SVG `<text>` for each selected handle, with
  `paint-order: stroke`.

**The loop of a plane lies on the plane.** It is traced from the frame of the plane, about the
anchor that `addPlane` centres its disc on. Its clearance is a world distance, sized through
`worldPerPixelAt` at the own depth of the disc. The gap then reads as 6 px where a reader judges it,
and foreshortens with the disc elsewhere.

**The rails of a line are two straight world-parallel lines, sized by the widest gap that they will
show.** Along the half whose far point lies behind the eye, `clipToEyeSide` cuts it back to the near
plane, where depth *falls*. A world offset then flares: 45.6 px at one camera, against 14.5 at the
support. So `OFFSET_OUTLINE_RAIL` means **the widest that the pair may read anywhere**.
`outlineRails` measures one rail against the other at every drawn end (`apartWidest`), and narrows
the world offset until the widest reading meets the ceiling. Three traps are live here:

- **Settle, do not solve** (`PASSES_OUTLINE_RAIL` 4): narrowing moves where each rail exits the
  view.
- **Settle against the finished rail, then draw at the progress asked for**, or the gap widens as a
  touch hold fills.
- **Measure one rail against the other, and not either against the line between them.**

The worst case of an outline lies along orientation, so a sweep of camera *distance* is not a sweep.
**The growth of a rail is measured against the edge of the view** (`fractionLeavingView`), and not
against its own length. The two vanishing points sit at screen distances in a ratio of 314. Rails
are shortened **after the projection**.

**Each rail is cut to the view before it is sized and drawn** (`cutToView`). With the eye far off a
line, the cut of a rail at the near plane projects up to 1e17 px out. Uncut, a browser clamps that
coordinate and draws the rail at 45° where the line runs at 59° (repository issue 767). The cut
reads its fractions from the end nearer the middle of the view. A fraction read from the far end
loses whole pixels to rounding.

**Where the support stands behind the eye, the rails start where the line enters the view.** The
depth of the support then clamps to the near plane, so a gap stated there reads as no pixel in view.
The rails also run to a shared head that is not on the line, so from a support that far back they
shed their offset. So `outlineRails` finds the point of the line under the entry of its image
(`placeAtScreen`), and states the gap at its depth.

**The frame of the horizon plane is an expanding circle that becomes the screen edge.** At each
angle the radius is `progress × half-diagonal`, or the distance to the inset edge, whichever is
smaller. It runs over `SEGMENTS_OUTLINE_FRAME` 64 even steps, with `CORNERS_OUTLINE_FRAME` 4 corner
directions merged in by angle. A corner missed by a fraction of a step is a corner cut off.

**The bands of a horizon line are cut to the viewport, not the eye alone.** Uncut, a ring laps
396,102 px against the 1,490 on screen, so `outlineBands` keeps the longest stretch in the window.

**On touch every outline swells clear of the finger** (`CLEARANCE_OUTLINE_TOUCH` 54.5 px, added and
not multiplied). That is about twice the contact patch of a thumb, and zero for a mouse. It runs on
its own clock in four phases (`interaction.swellHold`). It grows over `SECONDS_SWELL_GROW` 0.12 s,
and sits at full through the fill and while the finger is down past maturity. It settles over
`SECONDS_SWELL_SHRINK` 0.15 s once the finger lifts. `isHoldSpent` is stated against `swellHold`,
rather than against the duration a second time, because a subtraction of two large timestamps
measured 0.14999999999997 against 0.15.

*Checked.* Verified by `suites.nim`:

- the points of the loop on the plane (1.1e-15 on the antiscalar);
- each kind reading at most its fixed points out of the algebra, with a pulse and without;
- the straightness of the rails, and their widest reading over an orientation sweep;
- the rails of a line whose support stands 4.7e6 units behind the eye, in view and 14.5 px apart;
- the 68 points of the frame at 296.8 px flat at half progress;
- a matured hold taken once;
- a line's label over two orbits of 1,257 steps each, with no isolated step;
- the push of that label turning at most 0.017 in one step, against the 0.05 its law allows;
- a plane's label over one such orbit, with no hop where its sampled top hops 29 times;
- two more orbits: the label of the horizon line on the leftmost band point in the left half;
- the label of the frame on its left edge at its foot;
- the label of a plane a milliradian either side of the flip, standing under a pixel apart.

Verified by driven check:

- 402 frames with 0 label hops;
- 96 frames at phone width, the eye still where it was placed, with 0 side swaps and none right;
- the label of the horizon line whole in its first frame at phone width, at four bearings;
- the label box of the frame in its corner above the scale bar;
- a 720-step orbit with the rail gap changing at most 0.103 px between frames;
- two crossing planes selected changing 15,668 canvas pixels, against a noise floor of 0 pixels.

On the desktop, the ink of the second pass is unmeasured.

## Outline pulse

**Orientation is a pulse that travels round the outline of a selected object.** Rejected: a normal
shaft, which marked every plane permanently to answer a question that a reader asks about one
object. `outlineFor` runs a lit run of `SEGMENTS_OUTLINE_PULSE` 16 points, spanning
`LENGTH_OUTLINE_COMET` 64 px of the outline. It tapers from `WIDTH_OUTLINE_COMET` 3.5 px down
`FALLOFF_OUTLINE_COMET` 1.2 to `WIDTH_OUTLINE`. It is fixed in pixels, and not a share of the
outline. A share measured 96 px along a rail against 334 px round a circle.

**Which way it travels is the orientation.** Nothing computes the sense, and the projection decides
the order of a loop. A rail is walked from the far horizon through the support to the near. A band
takes the normal of the great circle, and a point and a horizon plane get none.

**The travel is a distance in pixels from an anchor that does not depend on the view.**
`PulseClock.travels` advances by `SPEED_OUTLINE_PULSE` 60 px/s times the seconds, with no camera
quantity in it. `PulseTrack` names the anchor: the support of a line, or the angle zero of a ring.
While angle zero is out of view, its cut is the anchor, and the comet travels with the view
(`originAfterCut`). Rejected: a lap time, which ran 156 px/s along a rail and 348 round a circle. A
longer gap than `SECONDS_STEP_PULSE_MAX` 0.1 s is an absence, not a frame.

**The travel is reduced in every frame** (`travelAdvanced`): `travelled mod lap` multiplies a change
of lap by the laps gone by. It is signed about the anchor, from minus `lap_behind`, so a head past
its wrap keeps pace. Both bands of a horizon line share one span, as both rails do. A lap can arrive
a frame early, and the shaping wraps the travel again, so that step takes the change of lap. Where
both ends of a rail recede faster than the comet, its head flips between them.

The desktop fill needs a **fixed winding**, which `gui_shim.guiOverlayRibbon` imposes. **A drag band
swells into its head** (`outline.cometFor`), because `a ∨ b` and `b ∨ a` are different operations.

**The pulse and the label of a selected object read the path that the outline call shaped.** In each
frame the page calls `nimSelectionOutline`, `nimSelectionPulse` and `nimSelectionLabelAt`, in that
order, for each selected object. The outline call shapes its path into `BOX_OUTLINE`, and
`OUTLINE_SHAPED` keeps it beside every input that shaped it. Those inputs are the handle, the view
size, the progress, the touch flag, the swell, the travel and the overlay settings. The pulse reads
that entry where every input matches, and the label where the handle and the view size match. A miss
shapes the path again and drops the entry, so the label then shapes it a third time.

*Checked.* Verified by `suites.nim`: the head sitting its carried travel at 45 placements. A line
orbited either way at up to 0.3 radians a second steps one pace wherever no wrap moves it. At 0.3
and a rise of −0.55, the ends recede 1.3 to 2.9 px a frame, and the head flips for 40 frames. A
probe of the page in Chrome for Testing 153 read a line on 2026-12-10. It stepped at 60 px/s in
99.9% and 99.6% of frames at 0.25 and 1 radian a second, against 81.3% and 81.0% at `80298839`.

Verified by driven check: one head of a comet, read twice in one frame. `driveOutlineShapedOnce`
selects a point, a line and a plane in turn. Each reads 3 shapes for 3 outlines over three frames.
Without the swell in the pulse call, each read 9 for 3. Verified by a break on purpose, 2026-10-04:
the pulse call without its swell fails `types`.

## Picking

`picking.pickNearest` is shared. **Point beats line beats plane, strictly**, whatever the pixel
distance, once the own radius of a shape is met. That priority is what makes generous radii safe.
`RADIUS_PICK_POINT` is 34 CSS px and `RADIUS_PICK_LINE` is 24, sized against a fingertip at phone
density, and the test of a plane is by area.

**A click ranks by the pointer, and a zoom with nothing selected ranks by the eye**
(`picking.Rank`). `Rank.Eye` takes the finite object nearest the eye: a point or a line within
`RADIUS_CROWD_TOUCH` 72 px, or a plane under the pointer (Zoom). A finger of a pinch reaches further
(Two fingers). Within twice the nearest depth, it ranks by kind as a click does. In both ranks, a
disc that the cursor lies inside beats every object outside it. Horizon shapes stand nowhere to come
in to, so `Rank.Eye` takes none.

**Everything drawn is pickable, and the horizon is included.** The rank is point, finite line,
horizon line, finite plane, and horizon plane. The horizon line is tested against the great circle
that it draws as. The horizon plane matches every ray, so it comes last. The extent goes through
`algebraFill`, the one derivation point, because built field by field, a horizon point is
unpickable with its multivector twins zero.

**The sky is a click and hold target and never a drag handle, as is a plane that nearly fills the
view.** With a horizon plane visible the cursor is over *something* almost everywhere. A press on
empty space becomes a camera move precisely because nothing was hovered. A finite plane whose disc
covers nine tenths of the frame or more leaves bare glass only in slivers (repository issue 758). No
reader aims a press at those. `picking.fractionDiscFilled` reads that share where the disc stands,
on a grid of 32 columns.

Rejected: a disc that reaches every corner of the frame, by its radius about the middle. It reads
the disc as if it faced the eye, so it reads a slanted plane wrong both ways. A ground covering
98.2% of the frame, with bare corners, read as a handle under the mouse. A ground covering 53%, all
of the lower half, read as backdrop with bare glass above it. Rejected: the longer side, 1200 px on
a 1200×900 frame, which asked more still.

A point is backdrop once it fills the frame, as the zoom comes in to it: its drawn sphere must reach
every corner (`picking.isCoveringView`, `mesh.radiusDrawnAt`). Every corner is half the diagonal
from the middle, 750 px on a 1200×900 frame. The zoom toward a point stops at that fill
(`framing.holdFilled`), so a point keeps the rule of the corners. Rejected: a point that is always a
handle, which zoomed in until it covers the frame leaves no glass to press. `SLACK_COVERED` 1e-9
lets a disc fall that fraction short of the corners and still cover. An eye held at the fill stands
one ulp short of it.

`isBackdropUnder` folds every case into one answer, which `beginDrag`, `destination` and
`interaction.is_hover_backdrop` read. A click on empty space selects the sky rather than clears the
selection. A tap still treats it as empty space, because a tap on empty space is the only way a
finger has to dismiss a selection. Touch reaches the sky by a long press.

**The pick runs once for each frame, and not for each input event.** A pick walks every live handle,
which is linear in the scene. While a mouse is the pointer, the frame loop picks in every frame
after `nimDriveHeld`, as the desktop does. Hover then follows what the camera carries under a still
cursor, and drops while the camera moves (`interaction.updateHover`). That is one pick in each
frame, the cost that the desktop pays (Clocks of the driven checks). A finger leaves no cursor, so
only its move marks hover stale, and `fingers.rest` drops hover once the last one lifts.

The wheel sums its notches and the loop applies one dolly, the same zoom, because notches compose
(`interaction.factorWheel`). Rejected: a pick for each notch, at 83.8 ms of picking for six notches
a frame. Three paths pick in their handler, because they answer before it returns: a press of the
mouse, a finger that lands, and a tap.

**The pick ranks what was drawn.** It takes the placements of the frame and dispatches on
`Placement.kind`, rather than asks `position`, `direction`, `frame` and `spanPerpendicular` again
for each handle. Both front-ends hand them to the hover pick, and to the wheel pick. Empty means
derive for each handle, which a scripted drive of the desktop and every suite case do. The object
that a hover or a wheel names is read from its placement too, so the pick classifies nothing.

**The pick rejects a plane before it meets it.** `isBeyondDisc` bounds the screen extent of the disc
by the silhouette of the sphere that contains it, conservative in the depth and off-axis terms.
20,000 random configurations with 300 surface samples each found no silhouette point outside the
bound. `geometryAt` reads the slot in place, and `projectToScreen` is three dot products in local
floats. Rejected: a 4×4 multiply with two typed arrays allocated for each call, which was 43% of a
15.4 ms pick over 10,000 handles.

**A depth reads as in front down to the floor of the camera.** `isInFront`, and the two tests of a
pick that share it, take `camera.DISTANCE_LIMIT_NEAR` as the least depth ahead of the eye. No
distance to the pivot that the camera holds then reads as behind it. Rejected: a fixed millionth of
a unit. A pointer pick of a star at least radius stands 2.4e-7 units off it. The ring, the label,
the menu and every pick then lose the star.

**A hit on an object reads as ahead by its own reach from the eye.** `positionOnObjectUnder` and
`rayPlaneHit` read a hit as behind where its depth is no more than a billionth of its distance from
the eye. Rejected: a fixed millionth of a unit. A camera can stand a hundredth of a millionth off a
plane. The plane under the middle of the frame is then neither picked nor found. A meet of the ray
with a plane reads none where the ray grazes the plane within a billionth of a radian.

**Handle-liveness guards.** Hovered, dragged, focused and selected handles are plain values carried
across frames. Any of them can name a removed object the frame after a delete. `nimAnchorScreen`
reports nothing for a dead handle. `endDrag` on both paths checks `isAlive` on the source and the
destination, and a removal of an object clears the highlight on both paths.

*Checked.* Verified by `suites.nim`:

- both boundaries of each radius, and all three priority pairings;
- a horizon point picked;
- the disc bound over three decades of radius, from just outside its sphere to 1e4 radii off;
- the ground hovered from half a unit (backdrop, drag refused) and from forty (drag starts);
- a point reads as backdrop at 0.8 of its fill depth, as a handle at 1.25 of it and 1,000 units;
- the ground reads as backdrop from 9 units, and as a handle from 12, under nine tenths covered;
- the ground covering 99.7% of a frame of 1058 by 994 px, with bare corners, reads as backdrop;
- over 96 seeded stances at two frames, a plane is backdrop exactly where a pick finds it under nine
  tenths or more of the frame. 87 stances stand clear of the bound, 20 of them over;
- a point ahead of the eye reads in front and is picked at each decade from 1e-8 to 1,000 units;
- a point as far behind the eye reads behind;
- a plane a camera stands millionths off is picked, and found under the pointer.

Verified by a handle-for-handle map: 4,914 cursor positions across three cameras over the demo of
1,024 objects. They answered identically before and after the placement and copy changes. Verified
by driven checks on both builds: a drag of bare sky turns the view and builds nothing, and a click
on it selects it. The camera was dropped onto the ground plane, and a left-drag orbited without
building. On the page, a point picked alone reads as backdrop at its fill, and as a handle one notch
out. A right drag of 180 px on it moves the view and builds nothing.

Verified by driven check on the page, through pointer events alone (`driveHoverFollowsMouse`). A
mouse moved onto an object with no button down hovers it, and moved off it hovers nothing.

**A pointer on a control hovers nothing.** The view stands behind the panel, the menu and the help,
so a pick there would name what a control covers. The same holds once the pointer leaves the view.
The core holds this as `is_cursor_away`, and keeps the position of the pointer, because a wheel over
the menu zooms toward it. The page sets it where the pointer leaves the canvas, and at a wheel over
the menu. The window asks Dear ImGui in each frame, since a control can open under a still pointer.

Verified by `--drive-hover` and the page's `driveHoverWhileMoving`, 2026-10-22. A pick by keyboard
eased its object under a still pointer, and hover named it once the ease arrived. A right arrow held
for twelve frames lit hover in none of them, and hover named the pick again three frames after the
release. On the frame loop of `main` at `85ccefc1`, the page hovered the ground plane after the
ease, and through all twelve frames.

## Interaction model

**Which button does what, stated once.** `interaction.isMenuRevealedOn` says whether a click brings
the floating selection menu: right yes, left and middle no. `arming` says whether a drag opens
the choice wheel. Both render paths and `help.nim` read them.

| Gesture | Does |
|---|---|
| left click | select just that one, dropping the rest |
| right click | the same, and open the menu |
| shift with either | add it, or drop it again if already picked |
| right click, selection standing, menu down | reveal the menu, selection untouched |

**The selection menu opens on the click, beside the pointer**, `PIXELS_INSET_MENU_POINTER` 8 px from
it. It then remembers its offset from the anchor of the object, so an orbit carries it with the
object. A pick carries its object to the middle of the frame, so the menu rides in and settles
beside the middle. It is not held back until the ease settles: a menu a third of a second after
the click reads as a missed click.

**With no pointer, the menu hangs centred above its object.** On both builds it hangs by its bottom
middle from the point that `interaction.pointMenuHung` names, `PIXELS_LIFT_MENU_SELECTION` 46 px
above the anchor. A menu that straddled its object would swallow the next drag off it, because a
Dear ImGui window makes `wantsMouse()` true wherever it sits. Near an edge, the point moves only as
far as it must to keep all of the menu `PIXELS_MARGIN_MENU_SELECTION` 8 px inside the view. When
only the point stays inside, half of the menu can go off a side, and all of it off the top. The
desktop hangs its window with the size from the last frame, and the page with the size of the menu.

**A wheel over the selection menu zooms the view on both front-ends**, as a wheel over the view
does. The menu scrolls nothing, so it hands its wheel on. On the page, the menu passes its wheel to
`sumWheel` in `pointer.ts`. On the desktop, the wheel goes on to the view while Dear ImGui reads the
pointer over the menu (`is_menu_selection_hovered`). Each handler names the other, so a change to
one reaches both (Article II.9).

Rejected: a menu that keeps its wheel. Under it, a pick clicked where the menu then lands leaves the
wheel dead until the pointer moves. That box spans 298 by 55 px, right of and below the middle.

**A click has no time limit.** `isClick` is distance alone, at `PIXELS_CLICK_SLOP` 6 px. It is not
the 12 px of `PIXELS_TAP_SLOP`. A mouse does not roll, and the allowance of a finger would swallow
the short deliberate drags between two overlapping objects. A deadline of 0.35 s lost every click
held 600 ms. A right press that never moved is a click too.

**The press target picks the scheme, and the button whether the reader is asked.** Press an object
and you construct. Press empty space and you move the camera: left turns, right slides, and the
wheel zooms. Left takes the algebra's own answer on release, and right opens the four-way wheel.

**A mouse never waits.** `MenuArming` is `Never` for left, `Always` for right, and `OnDwell` for no
button. That last is touch, which has no second button and would otherwise lose `meet`, `project`
and `more…`. `SECONDS_DWELL_MENU` 0.75 sits above `SECONDS_LONG_PRESS` 0.50, so the two thresholds
that a stationary finger races are in the right order. The dwell measures stillness, and restarts
whenever the cursor moves further than `PIXELS_TAP_SLOP`. Rejected: a dwell that measures presence,
which opens the menu under a finger that moves continuously.

**Middle is unbound.** **A press that can construct never moves the camera, not even before its slop
is crossed.** `fingers.press` decides as the finger lands, by the question that `beginDrag` answers
when the slop is crossed.

**A finger over a crowd moves the view, and never builds.** In the demo the 34 px reach of the pick
lands on some star almost anywhere. A one-finger orbit would then become a construction drag.
`picking.pickAt` reports how many objects of the rank of the winner *or better* stood within
`RADIUS_CROWD_TOUCH` 72 px. That is wider than the pick reach, because the question is whether the
finger could have meant something else.

`interaction.isConstructibleByTouch` is true only with no rival. Where a gesture is ambiguous,
movement wins, because the reader can zoom in until it is not, while an unwanted object must be
undone. It is same-rank only, or every point on the ground would be a crowd.

**The pivot of the turntable follows what the zoom lands on.** Every rate but the orbit is scaled by
the orbit distance on purpose. A drag or a key hold then moves the view by the same fraction of what
is seen at any zoom. A zoom straight in, with the pivot left on Sol, leaves the turntable revolving
about a point far behind the planet arrived at.

So `picking.anchorZoomAt` says whether its anchor is where a point or a line *stands*, or a crossing
(`AnchorZoom.is_standing`). `interaction.dollyAt` re-pivots along the sight line to the depth of a
standing anchor after the zoom, through `camera.repivotToDepth`, which leaves the picture unchanged.
A plane is a crossing, and the map rule alone follows it. Its depth under the pointer is not its
depth at the middle of the frame.

Measured on the demo: eight wheel notches over Jupiter from 30 units hold its pixel exactly. They
bring the pivot from Sol to 0.09 units off the plane of Jupiter.

**The edit preview is drawn at the own radius of the session.** Otherwise an edit of a moon of 0.03
draws a grey disc nearly three times its size over it.

**Edit from the selection menu scrolls to the offset of its row and renders the window there, in one
call.** The offset is the sum of the heights above it, an estimate where a row has never stood. So
the row lands inside the window, and one reading of where it stands corrects the rest. It lands
under the pinned heading, rather than at the own edge of the scroller, which the heading covers.

**The gesture clock is seconds**, on whichever monotonic clock the caller owns.

**What a drag builds is read off the operands, not the button.** `∧` adds grades and is drawable
where the sum is 4 or less. `∨` adds antigrades and is drawable where the sum is 4 or more. The
table holds each ordered pair of point, line and plane in general position. Points lie on the moment
curve `(t, t², t³)`, where "no three collinear and no four coplanar" is a Vandermonde theorem.

| first → second | join `∧` | meet `∨` | project | plain release takes |
|---|---|---|---|---|
| point → point | line | — | point | join |
| point → line | plane | — | point | join |
| point → plane | — | — | point | project |
| line → point | plane | — | — | join |
| line → line | — | — | line | project |
| line → plane | — | point | line | meet |
| plane → point | — | — | — | **nothing** |
| plane → line | — | point | — | meet |
| plane → plane | — | line | plane | meet |

**At most one of join and meet is ever drawable**, so `proposalFor` is a priority order (Join, Meet,
Project) with no tie. `plane → point` offers nothing, and a release refuses rather than invents. The
table is asymmetric, so the direction of a drag carries meaning. `GENERAL_FIRST` and
`GENERAL_SECOND` are separate from the random operand sets, because a point that lies *on* its
paired line reads zeros from the fixture.

**The drag shows its answer before it commits it.** `Interaction.preview` holds what a release right
now would build. It is drawn in `INK_PREVIEW`, through the same `addObject` that the preview of an
edit session uses, at the same anchor that the commit makes. `choosing()` is the one statement of
which wedge the cursor is in. **A release can do three things, so there are three tints**
(`ReleaseEffect`: `Nothing`, `Refused`, `Builds`). They are the neutral `Ink.Guide`, the magenta of
`Ink.Invalid`, and the next hue of the scene.

**Every released construction steps the ink cycle**, built or not, so a colour the reader watched
for a whole drag is not offered again. A click does not step it, and undo restores it. Where a
session and a preview both stand, **the session wins**. The preview is **framed together with the
operands that it names** (`Preview.operands`).

**The choice wheel.** Four wedges sit at fixed compass points: join north, meet east, project south,
and `more…` west. Unoffered ones are greyed (`ALPHA_MENU_UNOFFERED` 0.45) rather than packed out,
because a menu whose objects move is one that nobody learns. A wedge is the own button of the
selection menu, moved.

**A wedge says what the picker says.** `label` returns `notationSymbolic` (`𝐦 ∧ 𝐧`, `𝐦 ∨ 𝐧`, `𝐧 ∨
(𝐦 ∧ 𝐧☆)`), and `More` returns a bare `…`. A release commits whatever is under the cursor, resolved
by `endDrag` through `choiceAt`, so the two paths cannot disagree. The centre
(`PIXELS_MENU_DEADZONE` 26 px) commits nothing, which is why an unasked dwell wheel is safe to open.
The wheel **latches its destination** when it opens, and **lets go when the cursor leaves it** past
`PIXELS_MENU_DISENGAGE` 150 px, sited off `PIXELS_MENU_CORNER_FURTHEST` 103.9 px. Travel on to
another object re-aims, and never chains.

**A wheel that the reader summoned may veto the release, and one that invited itself may not.** A
pause before the lift is the common touch release, so the centre release of an *unentered* dwell
wheel falls through to `proposalFor`.

`more…` builds nothing, and opens **the own apply picker of the selection menu** over both operands
in drag order. On both builds, that picker opens beside the pointer that chose it. Rejected: the
apply section of the drawer, which buried the two objects. A degenerate construction, or one on a
full scene, is **refused**, with a message that names why.

**Touch.** A finger on an object constructs, and one on empty space moves the camera. Two fingers
hold what each touched, and cancel any construction. A long press selects. Once a selection exists,
a tap (`SECONDS_TAP` 0.35) toggles another in or out, and a tap on empty space clears (Fingers).

`SELECTION_PAGE` in Nim is the sole source of truth, and the browser keeps a render snapshot.

**Selection menu.** It is one row on both builds, and follows its anchor in every frame. `apply` is
leftmost and never moves, and opens a picker to its right through a `max-width` transition, because
`width: auto` cannot animate. `edit` is shown for exactly one selected. `hide` and `delete` act on
every selected handle, and `✕` clears. `apply` is hidden for three or more selected.

It is **shown by the gestures that pick, and hidden by the ones that build**. Every construction
leaves its result selected, and a menu over each new object would sit in the way of the next drag.
Two front-ends, one product, says which presses keep the picks.

*Checked.* Verified by `suites.nim`: every cell of the drag table, and the at-most-one property,
exhaustively. It holds the click rule, the dwell restarting on motion, and the anchor of the preview
equal to that of the created object. It holds the ink cycle stepping on release and not on click,
and the crowd count and the refusal. It holds the re-pivot rules under the wheel and over sky.

Verified by driven checks:

- the tint table at each wedge stop;
- shift-clicks held 600 ms selecting;
- the sub-slop touch drag hovering with the azimuth unmoved;
- a finger dragged from a point with a twin 0.05 units away, which orbits and builds nothing;
- `more…` landing on `𝐦 ∧ 𝐧` on both builds;
- the refusal on a full scene;
- a right-click showing the menu two frames in, 14 by 12 px from the anchor, and so once settled;
- three notches over the menu of a settled pick of `b` zoom the view, with the pivot 0 off `b`. The
  distance goes from 18.097 to 11.749 on the page, and to 12.881 on the desktop;
- a pivot shift moving that anchor 84 px, with the menu holding the offset;
- an emptied list, a deep handle edited, and its form in view.

Verified by `--drive-keys` and the page's `driveMenuHung`, 2026-10-22: a menu that Enter opened
hangs by its bottom middle on the point of the core. It read (720.0, 404.0) on the desktop, and
(671.7, 369.3) on the page. On `main` at `85ccefc1`, the page hung it 156 px right and 37 px low.
The suite holds each edge of the view, and a menu wider than the view.

Verified by `--drive-drag` and the page's `driveMoreAtPointer`: `more…` opens its picker at the
pointer and its inset, on both. On `main`, the desktop opened it 68 px right of that and 54 px high.

Assumed: that 0.75 s is the right dwell for any hand.

## Fingers

**One module says what each finger on the view asks, for both front-ends** (`fingers.nim`). It
follows the fingers in the order that they landed, and answers each event by a name, as `Turning` or
`Tapped`. Each front-end then does what the name says. The table in its header gives the calls.

- Rejected: these rules in each front-end. The script of the page held them alone, so the window
  knew no finger at all.
- Cost: each side asks for the hover between two calls, since the pick needs the view of its last
  frame.

**The window takes fingers as fingers** (`main.handleFinger`). SDL turns the first finger into a
mouse unless two hints forbid it. That mouse has no long press and no second finger, and its left
button builds at once. The fingers of a trackpad are left to the system, which moves the pointer by
them. A pen on the screen counts as a finger, as it does on the page.

**A finger stays with what it landed on**, the view or a sheet over it. So a turn goes on where the
finger crosses the drawer, as a browser keeps a touch with its first element. Three fingers rest the
view. The pair goes on only while both of it still stand. Each side shuts the top menu as a finger
lands off it, and takes the keyboard from a field as one lands on the view.

**A finger that lands while the mouse holds a button does nothing**, on both sides. Both would steer
one cursor, and the drag of the mouse then built nothing. Cost: a hand on the screen cannot pinch
while the other hand drags by mouse.

**A mouse at rest clicks where it stands, whatever a finger did since.** The window learns the place
of the mouse from its motion alone, and a tap moves the pointer of Dear ImGui. So `takeMouse` and
`gui.mouseAt` read the place from the click itself. Without them, the click fell on what the finger
had tapped.

**A window that loses focus lets go of every finger** (`fingers.drop`), since their lifts can go to
the window that took it. A finger left standing would make each later one the second of two.

**On a sheet of the window, a tap presses, a drag scrolls, and a let go runs on** (`touch.nim`). A
browser gives the page all three, and Dear ImGui knows a mouse alone. A finger that moved over 15
pixels scrolls and presses nothing. The press reaches Dear ImGui once the finger lifts, so a drag
that starts on a button is no press. The part that scrolls is the nearest one under the finger that
can.

**A finger leaves no hover behind.** A browser keeps `:hover` on what a finger tapped, until the
next tap. So each rule of hover on the page stands under `hover: hover`, and `guiPress` leaves the
look out after a tap. A mouse that rests keeps its hover over the 3D view, on both.

**A tap in a number field marks its number, on both**, so the next key replaces it, as after a
click.

**A ring that fills is a line of points on both** (`outline.pointArc`). A browser rounds an arc by a
rule of its own, and the ends of two arcs then stood up to a pixel apart.

*Checked.* Verified by `test_fingers.nim`: each rule of `fingers.nim`, and 2,000 random gestures,
after which nothing of a finger is left. Verified by `test_outline.nim`: the points of the ring that
fills. Verified by `driveTapHovers`: the help button of the page after a tap. Verified by
`--drive-touch`, which posts fingers to the queue of SDL:

- a hold fills its outline, selects once, and shows the menu, and the lift leaves no hold;
- a tap adds another object, and a tap on empty space drops both;
- a drag from one object to another builds, and turns nothing;
- a pause opens the wheel, and a finger that the system takes builds nothing;
- one finger turns the view, and two that part bring the eye in;
- a tap presses a chip, a drag over a heading scrolls the drawer, and the drawer runs on;
- a tap beside a drag of the mouse leaves that drag alone;
- a mouse at rest keeps its hover while a finger taps, and clicks where it stands after that.

Verified by `alike`, whose script holds, drags, builds, pinches, scrolls and taps by finger on both.

Verified by a break on purpose, 2026-12-26, one at a time. Each fails `--drive-touch`: a finger
taken beside the mouse, sheets not told where the mouse is, and a view not told.

**Unverified**: a real touch screen, since nobody has tried the window on one. No check posts a pen,
a finger of a trackpad or the loss of focus. **Recalled**: the
speed at which a scrolled part runs on (`RATE_RUN`), from the source of Chromium. **Open**: a
browser can darken a button under a finger that rests on it. The driven browser does not, and the
window does not.

## Two fingers

**Two fingers hold what each touched, as the mouse holds what it grabs, less a slop** (repository
issue 592). As the second finger lands, `interaction.gripFingers` takes a place for each finger.
Each frame, `interaction.carryGrip` moves the camera so that both places stand at the pixels that
`interaction.fingersHeld` names.

**Zoom and twist wait for their slop.** The gap between the fingers must change by `PIXELS_TAP_SLOP`
12 px, and their angle by `RADIANS_TWIST_SLOP` 0.21, which is twelve degrees. Until then, the held
gap and angle stay as they landed, so two fingers carried together only slide. After that, each
counts from the edge of its slop, so crossing it jumps nothing at any frame rate.

Rejected: no slop. Two fingers carried together never hold their gap to a pixel or their angle to a
degree, and every wobble zooms and rolls the view. The cost is the slop's own. A finger slips off
its place by the slop's share of the gap, and by twelve degrees of arc about the middle.

**With nothing selected, four unknowns answer four pixel coordinates.** The camera slides across, up
and ahead, and rolls, so the sight keeps its direction. The solve is Levenberg-Marquardt from the
answer of the last frame, with finite derivatives. It starts from the stance the fingers landed on,
so its answer does not depend on the path the fingers took.

**With a selection, the orbit stays on what is picked.** The middle of the fingers orbits as the
drag of one finger does, and carries the point on the sphere about the pivot with it. A dolly then
brings the gap of the two places to the held gap, and a roll brings their angle. The dolly scales
about the pivot, so what the middle holds drifts toward the middle of the frame as the view zooms
out. Rejected: one solve of four unknowns against both places, which spends the turn on the gap,
because a turn foreshortens what it carries.

**A finger holds the place on its own ray, at the depth of the object it takes.** With nothing
selected, that object is the one nearest the eye within the reach of the finger, by the rank of the
wheel (Zoom). With a selection, it is the one a tap there selects, inside the depth band. Rejected:
the own point of the object, which can stand a full reach off the finger. Two fingers on one star
then held one point, and no spread could zoom.

Rejected: the object a tap selects, with nothing selected. Near Sol, a finger then often held a star
millions of units out, and no move of the camera carries that star under its finger. A probe that is
not kept pinched six times from home about Sol, on a page of 412 by 915, on 2026-11-04. The eye came
from 261.6 units to 0.083 units from Sol, and to 3.90 units with the object a tap selects.

**A finger of a pinch reaches a fingertip past the middle of the fingers, and never less than two
fingertips** (`interaction.reachPinch`). Past one fingertip, it takes only an object within
`FACTOR_ANCHOR_DEPTH` 2 of the distance to the pivot. A pinch lands each finger beside what the
reader means, and not on it. At home in the largest demo, on a frame of 412 by 915, the planets
stand in one band across the frame.

A probe that is not kept pinched at a grid of spots within 210 px of Sol, on 2026-11-06. There,
fingers 60 px apart flew the eye out past 1,000 units at 60 of 165 spots, and at 21 with this reach.
Each of those 21 stands more than 150 px off the band. Fingers 160 px apart flew out at 39 of 135
spots, and at 6. Fingers 300 px apart held the depth of a star at 30 of 45 spots, and at none.

Rejected: the 72 px of the wheel, under which a finger 90 px off that band takes a star behind it.
The eye then flies out past the solar system. Rejected: the wide reach at any depth, under which a
finger 100 px from a star 8 times deeper than the view takes it. One pinch in then carries the eye
out 18.5 times, against 4.8. Rejected: a fixed reach of 150 px at any depth. Fingers 300 px apart
then still held the depth of a star at 14 of 45 spots.

Rejected: half the gap past one fingertip at any depth, which reaches 102 px with fingers 60 px
apart. It flew out at 44 of 165 spots. Assumed: that the wheel keeps one fingertip, because a
pointer lands where it is aimed. Assumed: that a reader who pinches toward a far star beside near
objects first moves it clear of them.

**A pinch in holds no place past twice the reach of the point that the last zoom took.** A pinch
takes its places as the second finger lands, before it knows its direction. As the fingers first
close past the slop, each place past twice that reach comes in to it on its finger's ray. A pinch
out keeps its places, so it still comes to a far star. A probe that is not kept pinched in 65 times
from home (#846). Of those pinches, 18 carried the eye out over 100 times with places at any depth,
and none under this rule.

**With nothing selected, a finger over nothing holds a place at a depth the view is about.** That
depth is the depth of the object of the other finger, where that finger stands on one. Otherwise it
is the depth of the object shown nearest the middle of the fingers, within `FACTOR_ANCHOR_DEPTH` 2
of the depth of the pivot. Otherwise it is the depth of the pivot itself. In free flight, a pinch
stands the pivot at the reach of the point that the last zoom took. Rejected:

- the sky itself, which no slide moves, so with both fingers on sky no pinch moved anything;
- the nearest object ahead, which far out in the orrery is a star off to the side;
- the object shown nearest at any depth, which can be a star a thousand times deeper.

With a selection, a finger on empty space holds the point on the orbit's sphere, like a left drag.

**Once the fingers zoom, the pivot stands at the depth of the nearer place held**, as the wheel's
zoom lands it on an object. The next pinch then scales the same thing, so zoom out after zoom out
grows by the ratio of the fingers. A slide alone carries the pivot along at the depth it took as
the fingers landed. Places over nothing never draw the pivot in, so no pinch runs the distance to
the pivot down (repository issue 535). The nearer place is then the point that the last zoom took.

**An unknown that no finger can move stays where it stands.** The damping holds it there, and a
correction counts only where it cuts the misses by more than a billionth of them
(`FRACTION_GRIP_GAIN`). Rejected: any cut at all, under which a spread that asked no roll rolled the
view by 1.3e-9 radians, on rounding alone.

**The floor of each place is a depth along the sight**, the fill where the wheel stops at that
object. Past it, the fingers slip. A place on a line or a plane has none (Free flight). Rejected: a
floor on the reach, which a place off the own ray of the object never came near. The eye then went
on past the fill.

**Both fingers are read once for each frame.** The move of each finger arrives as its own
`pointermove`. A solve read there chases the new place of one finger and the old place of the other.
`fingers.takePair` gives both once in each frame instead, on both front-ends. The grip is dropped as
either finger lifts, so a third finger lifting back to two takes no old grip.

*Checked.* Verified by `suites.nim`:

- two fingers on points at two depths hold both within 0.05 px in a spread, a slide and a twist;
- the slop there costs its own share of the gap and the angle, and no more;
- two fingers carried together, wobbling 10 px and 0.15 inside the slop, slide, and neither zoom nor
  roll;
- half a pixel past the slop of the gap moves the places by that half pixel's share alone;
- a hundredth past the slop of the twist rolls the view by that hundredth alone;
- with nothing drawn, two fingers on empty sky hold places at the depth of the pivot;
- a spread there keeps the distance to the pivot, and a twist about the middle rolls by what lies
  past the slop;
- places over nothing take the depth of the object shown nearest the fingers, near the pivot's
  depth;
- a nearer star aside, and a deeper star under the middle of the fingers, do not set that depth.
  The deeper star stands within the reach of a finger, and outside its band;
- two fingers landed 103 px beside a near point, each 10 px from a star 10,000 times deeper, zoom
  in to the point. With the 72 px of the wheel, they carry the eye 55,374 units out;
- five pinches in over empty sky each zoom out by more than 4, about the point drawn there;
- with a selection, the pivot moves less than 1e-9, and the gap and angle of both places hold within
  0.01 px and 1e-9;
- with a selection, a fivefold pinch off the middle zooms out by more than 3;
- a spread over one point stops the eye at its floor;
- ten pinches about a planet 4e-5 units in radius, with two lines through it, come to its fill.
  With the radius of a line as its floor, they stop 0.0806 off it.

Verified by driven checks, in Chromium on 2026-10-08:

- fingers on `a` and `c`, over a spread of 1.3, a twist of 0.25 and a slide, held both 0.00 px off;
- two fingers carried together 316 px held both points 0.00 px off, and left the distance to the
  pivot at 19.000;
- a spread and a slide on empty sky came 10.819 in, turned nothing, and drew the distance to the
  pivot from 19.000 to 7.707;
- two fingers carried together, wobbling in the slop, slid 2.288, came 5.0e-6 in and turned 1.6e-7;
- a twist of 0.300 on empty sky about the middle turned the picture 0.0900 and moved the eye 5.9e-6;
- four pinches in with nothing selected zoomed out by 3.25, 3.70, 3.83 and 3.87;
- with `o` selected, the pivot moved 2.2e-14 as the distance to it came from 19.000 to 13.763;
- with `o` selected, four pinches in zoomed out by 3.10 to 3.28;
- a pinch zooming with a selection standing, and the move not taken back.

## Undo/redo

`history.nim` is shared. It is scoped to edits of scene content: add, apply, remove, visibility,
ink, and the `save` of an edit session. That save is the "edit committed" moment that the continuous
widgets lack. It is one fixed array plus one cursor, and not two stacks. An entry is a `Step {scene,
stance}`, and both are plain value types, so a record is a copy and `entries[cursor].scene` is
exactly the live scene. `CAPACITY_HISTORY` is 32.

**A hide or a delete of the whole selection is one step.** Both menus act through
`selection.setVisibleAll` and `selection.removeAll`, and record the act once. So one undo takes it
back on both builds, as one press made it. A delete also ends an edit session against any of the
objects, which has nothing left to commit to.

Verified by `--drive-bulk` and the page's `driveBulkUndo`, 2026-10-22, with two objects picked. A
hide and then one undo left both shown, and a delete and then one undo left both standing. On the
code of `main` at `85ccefc1`, one undo on the page brought back one object of the two, each time.

**The array is a ring.** `first` names the handle that holds the oldest step, and `handleAt` is the
one place where a timeline position becomes an index. To retire the oldest entry moves one integer.
Rejected: a shift of every later entry down, which is 31 whole scene copies for each edit past the
thirty-second. On the JS backend at 5,038 handles, that took 153.5 ms to toggle the visibility of
one object, against 11.3 ms as a ring.

What remains for each edit is the one copy of a `Scene` into the timeline, 1.15 MiB through
`nimCopy`, and not for each frame. `initHistory` fills a timeline that the caller owns. Returned by
value it compiles to a `nimCopy` of thirty-two whole scenes, which was 65% of the load of the
largest demo. `record` writes the fields of a `Step`, and assigns no literal, for that reason.

**The stance rides along, and an orbit is never a step of its own.** Each step records the
`CameraStance`, its motor and distance to the pivot, that the view stood at when the edit of *that
step* was made. It is read about the world origin, as the scene is stored (Origins). Undo reads it
off the entry left, and redo off the entry reached. Nothing else of the camera crosses a step.

Rejected: a whole `Camera` in each step, which puts the lens of the edit over the reader's own. Home
keeps the lens by the same rule.

To restore the camera of the state arrived at hands back the view that the *previous* edit was made
from. An undo of the first construction of a session then teleports to the startup view. Not to
record an orbit is the accepted cost of not needing a rule for a gesture to settle. **An accidental
orbit is still not undoable on its own.**

**A step keeps each pick that still names its object.** `selection.keepNaming` drops a handle that
the restored scene no longer holds, or holds as another object. A handle alone does not say, since a
freed handle is refilled by the next add, and the creation ordinal does. A step restores the count
with its objects, and an edit after undo truncates the future that held any ordinal it reuses.

**The frame rule alone moves the camera after a step.** Both front-ends call
`CameraTween.adoptNext`, which halts the ease and takes the next aim as delivered where the restored
stance stands. The aim that the restored scene reads can be new, and a new aim eases the camera
however it stands. A restored stance that breaks the rule eases back, as a resized window does.

The timeline is seeded wherever the scene is initialised or re-initialised, and a successful step
drops any open edit session and preview. It is bound to Ctrl or Cmd with Z, Ctrl or Cmd with Shift
and Z, and Ctrl with Y on both builds. Each build binds them through one function rather than the
button. The `disabled` attribute of that button is refreshed on the low-cadence tick.

*Checked.* Verified by `suites.nim`: a record to capacity and past it, with a walk of every retained
step forward and back. Each state compares by `scenesEqual`, since the `==` of `Multivector` is an
intentional compile error. The camera is restored across two edits from two viewpoints. A step
either way carries the stance across, and a step and Home leave the field of view alone. A step
keeps the picks it still names, in pick order, and drops one whose handle was refilled.

Verified end to end: `--drive-undo` and the browser drive both build, orbit away, undo, and hold the
view where the construction was made. The browser drive also undoes an edit to one object, and the
other stays selected.

## Storyboard and seeds

`storyboard.addSeeds` builds five seeds. They are `a`, `b`, `c` raised 2 units in z, `o` at the
origin, and `ground`, a plane joined from three points at `z = 0`. `o` must stay off `ground`,
because one step projects it onto that plane. `STEPS` is eleven derived steps, and both entry points
compute the seed count from `scene.len`. One step (`a ^ ground`) is a grade-4 volume, and reports
"antiscalar, nothing to draw", which is its documented purpose. Verified by `suites.nim`.

Both apps open on the seeds alone. `runStoryboard` tells "reached" from "focal", and draws reached
but not focal muted rather than hidden. Horizon steps aim the capture through
`azimuthElevationFor(heading)`, a closed-form inverse of the forward direction of the orbit camera.

`addSeeds` does not stagger the arrivals, because `runStoryboard` sweeps the animation of each
step on a clock of its own. The startup paths call `replayFrom` after it. The GIF is
`FRAMES_GIF_GROW` 6 plus `FRAMES_GIF_HOLD` 4 frames for each step, at `STRIDE_GIF` 2 downsampling
and `CENTISECONDS_GIF_DELAY` 8.

*Checked.* Verified by a regeneration: the storyboard is byte-identical across changes that should
not touch it. Nothing assumed.

## Creation-anchored plane centring

The rim and the fill of a plane centre on `scene.creationAnchor(operation, m, n, derived)`, rather
than on its support closest to the origin. That support reads wrong for a plane built from operands
that do not straddle the origin. A `Wedge` of a line and a point centres at the midpoint between the
point and its projection onto the line. An `ExpandWeight` of a point and a line centres where the
line meets the plane. The ground seed centres on its centroid, and all else on the support.

The anchor is computed at construction and stored (`anchor_overrides`, a rendering hint that save
and load exclude). Many operand sets produce an identical plane `Multivector`. The anchor arithmetic
is native to RGA: it sums unit-weight points, and `position` divides by weight.

*Checked.* Verified by `suites.nim`: the anchor of each special case. Assumed: that no other
operation wants one, because nobody has asked for one.

## Save and load format (`.pgascene`)

Compact binary that matches the layout of `Scene`, **little-endian throughout**. The browser reaches
it through `DataView`, so the byte order had to be a choice. It is little-endian because every file
already written held it. The desktop converts through `std/endians`.

| Bytes | Field |
|-------|-------|
| 4 | Magic `PGAS`, or `RGAS` in a file saved before the name PGA |
| 1 | Format version (`VERSION_SCENE` = 7) |
| 1 | Basis count (16 under this build); must match |
| 4 | Object count, little-endian `uint32` |
| per object | Ink (1), visibility (1), label length in bytes (1) + UTF-8, one |
|  | little-endian `float` per basis term, the radius as one more `float` |

`MAGIC_SCENE` and `VERSION_SCENE` are exported, and reach the browser through `nimSceneMagic` and
`nimSceneVersion`, so there is no literal to drift. Labels go through `TextEncoder` and
`TextDecoder`. A value derived in Nim and copied by hand into JavaScript leaves the two builds
unable to open each other's files. A round-trip suite stays green on it, because it only asks one
build to read what it wrote.

**A scene saves as `.pgascene`, and a file that ends `.rgascene` still loads.** `EXTENSION_SCENE`
names the extension that both front-ends save under, and `EXTENSIONS_SCENE_READ` names both
extensions. The page reaches them through `nimSceneExtension` and `nimSceneExtensionsRead`, for its
picker and for the entry that it opens in a zip. The desktop reads a scene from any path. The magic
is `PGAS`, and `MAGICS_SCENE_READ` takes `RGAS` too, which the page asks through
`nimSceneReadsMagic`. Cost: an older build refuses each file saved now, as ruled on issue 946.

Only live objects are written, **in creation order** (`nimSceneHandlesCreated`). That order is the
whole of what version 3 added. Version 4 appended the radius after the geometry of each object.
Version 5 appended a byte after that, which said whether the point shone. Version 7 dropped it, so
versions 5 and 6 alone carry one, read and skipped. `scene.isCarryingRadius` and `isCarryingShine`
say which versions carry each, and the browser parser reaches them through `nimSceneHasRadius` and
`nimSceneHasShine` rather than literals.

Version 6 changed no byte. It records that the palette lost its structural `Algebra` handle at
ordinal 7. Every hue that a file of version 2 to 5 wrote therefore sits one past today's, and
`upgradedFrom5` takes it down. Omitted on purpose: handle numbers, an ordinal for each object, and
fixed-width label padding.

**A loaded scene replays its construction.** `born` is not written, and `scene.bornReplaying(index,
count, now)` stamps the arrival at `index` of `count` a beat after the last. `animationProgress`
reads a `born` that the clock has not reached as zero. `SECONDS_REPLAY_STEP` 0.12 is shorter than
the appear animation of 350 ms, so an object is still growing as the next lands.
`SECONDS_REPLAY_WHOLE` 2.5 caps the whole arrival by shortening the beat, or a full scene would take
minutes. Every arrival that a reader did not build replays, a file, the demo and the opening scene,
by one rule in both loaders.

**Every version ever written is still readable.** `VERSION_SCENE_LEAST` is 1, and should stay 1. To
read an old version costs a mapping func and a suite case, and to refuse one costs somebody their
scene. Reading is written once against `VERSION_SCENE`. The difference of each past version lives in
one `upgradedFrom<n>`, and `objectUpgraded` walks an `ObjectSaved` up the chain one step at a time.

Version 3 costs sizes, with `upgradedFrom3` filling `RADIUS_OBJECT_DEFAULT`. The chain refuses a
radius that is zero, negative or NaN, as it refuses an unknown palette index. It holds a greater one
than `RADIUS_OBJECT_MOST` to that, since an infinite one left the horizon without a number.

Version 1 costs colours alone: its ordinals name a palette that no longer exists, folded by the same
cycle that `inkCycled` walks. `ORDINAL_INK_HIGH_V1` 14 bounds it, refusing a byte that version 1
never wrote.

**A wrong hue is recoverable, and a refused scene is not.** `loadScene` parses into a staging scene,
and replaces the caller's only on complete success. It is native-only. A file that cannot be opened
or read says so, and the scene stands.

**The window says that a file is saved only once the system has each byte of it.**
`saving.saveWhole` writes each scene, picture and film that the window saves. It reads the answer of
`fflush` and then of `fclose`, since the last 4 KiB of a file reach the system only there. The
`close` of the standard library drops that answer. The `fclose` of Wine 9.0 answers zero on a full
disk, and nobody tried the one of Windows. So with either alone, a small scene is lost on a full
disk while the window says that it is saved.

The file is written over the old one, whose bytes are held in memory until then. It is cut to its
new length last. So a save that fails puts the old bytes back where they stood, and no other program
can take their room. Where nothing stood, it leaves nothing.

The cost is memory for the old file, so one over 1 GiB is refused. A program killed during a save
leaves the two mixed. A disk that copies on write or compresses can refuse the old bytes too. A file
that cannot be read is refused, since nothing could be put back.

Rejected: a file beside the path that is renamed over it. It replaced a file that is read-only, a
link that names nothing yet, and a file of a person that had that other name. It also refused a
name past 250 bytes. Not done: `fsync`, so a loss of power right after a save can still cost it. The
page needs none of this: the browser saves a download, and answers for it.

**A load raises the revision of the scene, and a refused file does not.** The load goes through
`restoreFrom`, as each replacement does. An assignment would give the scene the revision of the
file. Two files of one size would then leave the list and the placements of the window as they were.

The window reads the revision before and after, and starts afresh only where it moved. Verified by
`suites.nim`, which loads one file three times.

*Checked.* Verified by a cross-read, and not by a round-trip. The sixteen-object demo was saved,
reloaded and compared in creation order: label, ink, visibility and 16 coefficients, 304 equal
comparisons. The desktop saves the browser-written file again byte-identical, all 2245 bytes. Both
parsers read hand-built files of versions 1 and 2 alike, and refuse a file one version ahead and
ordinal 15 in version 1. The version-6 fold is pinned per ordinal.

Each of twelve faults put into a save or a load on purpose fails `test_saving`. The suite lowers the
limit on the size of a file, which fails a write at the same calls as a full disk. One case wraps
`fclose` at link time, so that it answers zero as that of Wine does. One needs an ordinary user, and
skips for root. `--drive-load` saves a scene and a picture into a folder that does not stand.

Verified by runs on 2026-12-28, on a disk of 8 KiB. A file that does not fit leaves what stood
there, or nothing where nothing stood, on Linux and under Wine. On Linux, it does so while another
file takes room.

Verified by watching: the seeds arrive over 0.480 s, and the sixteen of the demo over 1.84 s in the
browser. Verified by `suites.nim`: the on-disk bytes of a known float, and the magic of each scene
read. Verified by `koch drive`: the page loads a scene of `RGAS`. Verified by a run on 2026-11-20:
the reader at `89576aa5` refuses a file of `PGAS`. Verified by `nim r tools/build.nim endian`,
2026-12-10, at `9de9a244`: those cases pass on s390x, a big-endian host.

## Demo: the solar neighbourhood

The demo preset is the own load case of the build, in three sizes. They are `ScaleOrrery.Nearest` at
60, `Neighbourhood` at 360, which is the default everywhere, and `Catalogue` at 5038. That last is
two handles short of the pool, the smallest margin that still proves the point of leaving one.

Every size is the same construction truncated at a different depth, so a cost reads as a slope. 60,
360 and 5038 objects cost 1.3, 1.7 and 3.0 s to build. A frame build costs 3.1, 4.6 and 12.8 ms, and
an edit 9.1, 8.5 and 8.0 ms under SwiftShader. **Each size lands on its count exactly**: the star
walk passes over a system too large for the room left, and keeps walking.

**To scale: one world unit is one astronomical unit.** `KILOMETRES_PER_ASTRONOMICAL_UNIT` is
149,597,870.7, and a parsec is `ASTRONOMICAL_UNITS_PER_PARSEC` 206,264.806 of them. Every distance
is the real one, and every drawn radius is the real radius. `radiusDrawn` divides kilometres by
the unit and does nothing else, so Sol is 0.00465 units wide, Earth 0.0000426, and Phobos
0.000000074. Sol stands at the origin, with its ecliptic flat in the plane `z = 0`. `sol` is `1 𝐞₄`,
every planet has z exactly 0, Neptune is 30.05 units out, and Proxima is 268,000.

The price is that from the opening camera every body is the least dot, and the moons of Jupiter lie
inside its dot. The reader dollies in, and each body is its real size when the camera arrives.
`camera.DISTANCE_LIMIT_NEAR` at 10⁻¹³, `mesh.RADIUS_OBJECT_LEAST` at 10⁻⁹, and a camera and records
held about the view origin (Origins) let it do that.

**Every moon rings its planet in its real orbit plane.** `MOONS` carries the mean orbital elements
of JPL, fetched from https://ssd.jpl.nasa.gov/sats/elem/ on 2026-09-18. Each one is an inclination
and a node against the reference plane of the moon, which a pole in J2000 right ascension and
declination names. That plane is the ecliptic for Luna and Nereid, the equator of Uranus for its
five, and a local Laplace plane for the rest. The pole of Uranus is the spin pole (RA 77.311°, Dec
15.175°), the antipode of the IAU north. The small inclinations of the elements then read prograde
about it, as JPL states them.

**The algebra builds every place and every frame, because construction is its own** (Algebra
boundary). `normalOfMoon` meets the reference plane with the equator, and that line is the node of
the equator. A motor turns it about the pole by the node angle, and a second motor turns the pole
about that line by the inclination. A last motor turns the whole about the equinox by the J2000
obliquity of 23.4392911°, into the ecliptic frame. Only the reading of two catalogue angles into a
direction stays in closed form.

The ring of a moon starts at its ascending node, where its plane meets the ecliptic. A flat ring
starts at the bearing of its sun: the meet of the ground with the vertical plane through the
direction of the star. Each body is its node turned by its phase about the normal of its ring, then
`pointAlong` that direction from its parent. Each plane of a meet is a weight expansion of the
origin, which faces against its line, so only a meet of two is read.

**The turns that every star shares are built once, at compile time.** `TURN_ECLIPTIC` and the
quarter turn about world up are constants, so a star pays one sandwich, its antireverse and one
point. A ring is spanned only for a star with a planet. Rejected: the closed forms, the cross
products and the sums of sines that placed the same objects outside the algebra. Over every object
of the three sizes, each coefficient matches them within 1.0e-14 of its object's largest.

**The price is build time on the JS backend, once for each load.** The Architect keeps it, by the
ruling on #459, so no star leaves the algebra. Each figure is the median of 15 builds of
`addOrrery`, in Node 22, and in C with `-d:release`. They ran in the Claude Code cloud
container on 2026-10-04, and each pair was taken twice:

| Size | JS before | JS after | C before | C after |
| --- | --- | --- | --- | --- |
| Nearest | 6.5, 5.5 ms | 7.9, 7.7 ms | 0.10, 0.11 ms | 0.13, 0.12 ms |
| Neighbourhood | 6.3, 8.3 ms | 14.9, 15.1 ms | 0.14, 0.16 ms | 0.30, 0.30 ms |
| Catalogue | 21.0, 21.0 ms | 159.8, 143.3 ms | 1.10, 1.13 ms | 2.68, 2.60 ms |

Rejected: a motor built for each star, which cost the Catalogue 1,058 ms, because building a motor
is most of what a turn costs. On JS, a turn built on the spot costs 52.5 µs a call, and a turn by a
held motor 24.4 µs. A bearing costs 21.3 µs, a point 9.8 µs, and the reading of two angles 0.7 µs.

In the built scene, the normal of Luna leans 5.16° from +z, and that of Io 2.2° from it. The normal
of Miranda has z = 0.155, and that of Triton z = −0.646, a ring run backwards. The horizon plane is
`att(ecliptic) ∧ att(earth ∧ luna)`, and exists only because the ring of Luna leaves the ecliptic.

**Stated simplifications.** Planets ring Sol in the ecliptic, with the inclinations dropped, of
which the 7° of Mercury is the largest. Earth in the spanned plane is what the horizon block turns
on. The place of a body on its ring is the golden angle, not a date. Neighbour systems lie flat.

**Two catalogues ship, as data alone, and this repository keeps both as written.** A tool wrote each
one once, and that tool stays in the tree that this project came from, so no tool here writes them
again. `neighbourhood.nim` is a snapshot of the NASA Exoplanet Archive, taken 2026-08-31 from its
TAP service (`select hostname, pl_name, sy_dist, ra, dec, pl_orbsmax from ps where sy_dist < 35 and
default_flag = 1`). It holds 331 planet hosts out to 31.5 parsecs. The archive asks for this
acknowledgement, word for word:

> This research has made use of the NASA Exoplanet Archive, which is operated by the California
> Institute of Technology under contract with NASA under the Exoplanet Exploration Program.

`starfield.nim` is a snapshot of SIMBAD, of every star within the same 31.53 parsecs, with the query
recorded in the file. On 2026-08-31 the query returned 11,432 entries, and the table keeps 11,240 of
them. Each of the other 192 is a composite entry, for a double or multiple system as a whole. The
tool that wrote the table cut 180 of them, and 12 are cut by hand by its rule. The cut is not in the
query, so a run of the query alone returns them too.

**A composite entry comes out where the main star of its system has an entry of its own.** Kept, it
is one more point for its system, at a distance that SIMBAD often takes from an older measurement.
Of the 12 cut by hand, 10 stood 0.55 to 6.2 parsecs off their components. `* zet UMa` stood at 26.31
parsecs, where `* zet01 UMa` and `* zet02 UMa` stand at 24.87 and 24.83. The 12, none of which
carried a planet, are these:

- `* mu. Cyg`, `* zet Aqr`, `* zet UMa`, `2MASS J09153413+0422045`, `BD+32 4747`, `BD+49 2959`
- `BPM 14175`, `HD 40887`, `NAME BD-21 1074BC`, `Smethells 177`, `StM 162`, `StM 187`

**A composite entry stays where its main star has no entry, because it is the only point for that
star.** A star has no entry where SIMBAD gives it no parallax of its own. Five such entries stay: `*
zet Cnc`, `G 123-49`, `HIP 110922`, `LP 532-81` and `RX J0507.2+3731`. The main star of `HIP 110922`
is the pair `LP 876-26`, brighter by 0.6 in G than its companion. Rejected: a cut of these 5 too,
which takes their main stars out of the scene. Cost: each stands for its main star at the distance
of its system, up to 4.5 parsecs from its companion.

The rule is the tool's own. Of the 174 composite entries that it cut and that SIMBAD links to their
components, the table holds every component of 145. Of the other 29, it holds the main star alone.
It cut 4 more by name, each the name of its components without their letter. It kept 15 composite
entries whose only component in the table is a B or a C, by name. One is `HD 142`, with 3 planets.

Four entries that SIMBAD links to a companion in the table are stars, and stay: `* ksi UMa B`,
`BD+16 2708`, `HD 61606` and `HD 222237`. SIMBAD types each one as a star, and the table holds no
separate A component for any of them.

Verified by a run of the recorded query against the TAP service of SIMBAD, 2026-10-04. Two more
queries read its links (`h_link`), and the parallax and G magnitude of each component. The query
returns 11,430 entries, and its own bounds mean that the bound of 31.53 parsecs removes none. Every
star of the table is in the result at its distance, 17 of them under a new SIMBAD name. Each of the
other 190 is a composite entry whose main star stands in the table. Of the table, SIMBAD links only
the 5 and the 4 above to a component that the table holds.

Verified by `suites.nim`: the 12 are out of the table, and the 9 are in it, each beside a component
that the table holds.

**A fence keeps `koch fix` out of each table of the two catalogues (Article X.1).** A line `#!fix
off` stands before each `const` table, and a line `#!fix on` after its closing bracket. A fence that
crosses a bracket makes the fix leave the whole file as written, so each fence holds a whole table.
Each table stays as its tool wrote it, whatever rule the fix gains. The type headers stay outside
the fences, so the fix repairs their layout as it repairs any other line.

Verified by `nim r koch fix --dry-run contributor/ronri/pga_visualiser`, 2026-10-05, under the rules
of `8548c96d`: it prints `0 to fix.` for the project. Each fence warns of what breaks inside it:
nothing in `starfield.nim`, and one trailing comment in each table of `neighbourhood.nim`. With the
fences taken out, a dry run of the two files reports those two trailing comments and nothing else.

Each planet host was matched to exactly one star **by sky position alone**, and the worst separation
is 161 arcseconds. The two worst matches are Barnard's and Kapteyn's stars, the two highest proper
motions known. Distance is not used to match, because it is what the two archives disagree about. So
the star layer supplies every position and distance, and the archive only which planets exist.

**Both catalogues are equatorial, and the scene is ecliptic.** `systemAt` turns the direction of
every star by the obliquity that turns the moons. The star field and the planets of Sol then share
one frame. Unturned, every star stands 23° off against them.

**Nothing is generated.** A star with no known planet is a star. The 49 of 544 planets with no
recorded semi-major axis are left out, rather than placed by their order among siblings.
`countPlanetsPlaced` counts what a star places, and `countObjects` folds it.

Neighbour suns and planets are drawn at `RADIUS_OBJECT_LEAST`, because neither catalogue carries
radii. The plane of a neighbour is joined as `star ∧ along ∧ across`, a point and two directions.
Three of its points a million units out cancel to noise, a tenth of the normal.

**The opening camera frames the system of Sol to Neptune.** `RADIUS_ORRERY` is the own semi-major
axis of Neptune, fitted by `camera.distanceFitting` with `INSET_ORRERY_SHOWN` 24 px. The eye stands
on the reader's own bearing, `RISE_ORRERY_SHOWN` 1.4 over its run, about 54 degrees up. At the 18
degrees of the opening every ring collapses to a line. Rejected: the nearest neighbour, because
Proxima stands nine thousand opening radii out, and a frame that held it shows one dot.

**Colour says what a thing is, not which system it belongs to.** `LUT_INK_BY_ROLE` maps `Role` to
`Ink`: four kinds of body on four handles, and all derived on the fifth, `Olive`, the darkest.

*Checked.* Verified by `suites.nim` at every size:

- every star at the distance that its table gives it, and in the direction that its coordinates give
  once turned into the ecliptic;
- the table ordered outward, and the count exact;
- the camera solve;
- every object against the role table, with four distinct body inks;
- every planet at its real axis with z exactly 0;
- every moon at its real axis perpendicular to `normalOfMoon`, with the leans quoted above pinned;
- the lean and the node of every moon read back off its normal, by vector arithmetic apart from the
  algebra that builds it;
- the ring of every moon started at its ascending node and turned about its normal, which a node of
  flipped sign fails for every moon;
- every body at its phase on its ring against a closed form, which a backward flat ring fails;
- every neighbour planet at its real axis at the height of its star;
- every planet without an axis absent, 49 counted from the table;
- the radius of every body the conversion of its kilometres;
- no point a hub, with lines and planes through any point at 6 or fewer;
- the difference of the two horizon points.

Verified by driven check: the demo button stands the camera back past 40 units. The occlusion check
stands its own camera by the real radius of Jupiter, for a sixty-pixel disc with Io in front of it.
Assumed: the archive snapshots themselves, apart from the count and the distances of the stars
verified above, and the JPL elements transcribed by hand. **No tool in this repository checks a
table against its source.**

## Operation notation

**One table, `scene.LUT_OFFERED_BY_OPERATION`, is read by both builds.** Each entry pairs the bold
notation of Lengyel with the key of the name, whose words the catalogue holds (Wording catalogue).
`notationSymbolic` and `notationNamed` read the two halves.

`notationSubstituted` walks the template token by token, and inserts each operand name once. A name
that contains a placeholder is then never touched again, and a template with `𝐧` twice substitutes
both. A composite name is parenthesised where the template binds it tighter than its own outermost
operator. That is always under a postfix or a negation, and under a binary operator unless that is
its own associative one. So it reads `(a ∧ b)★`, `a ∧ b ∧ c` and `(a ∧ b) ∨ c`, where bare
substitution reads `a ∧ b ∨ c`.

**Every glyph and its placement comes from the declaration doc comment of its own operator**, in
`pga/operators.nim` or `pga/multivectors.nim`. It never comes from the summary table of `pga.nim`.
The "Lengyel" column of that table renders several unary operators in a functional shorthand that
the declarations do not use. It has also carried prefix glyphs where the declaration says postfix.

Verify by codepoint, and not by eye: the U+2212 minus looks like a hyphen. There is one deliberate
exception. `Attitude` reads prefix in its doc comment, and is placed postfix (`𝐦⊖`) on explicit
request, for consistency with every other unary entry.

The five accented operands use **spacing modifier letters** (`ˆ` U+02C6, `ˍ` U+02CD, `¯` U+00AF, `˜`
U+02DC, `˷` U+02F7), and not combining marks. Dear ImGui has no shaper, so a combining form lands to
the right of its operand. The tilde-below of antireverse then reads as the low line of the left
complement. Of the four compound operators only the `★` pair works infix, and `m ∧☆ n` must be
written `` m.`∧ ☆`n ``.

*Checked.* Verified by suite: every entry non-empty, the placeholder rules of the substitution, and
every parenthesis case. Verified by driven check: a join of joins flat, and a meet of joins
parenthesised on the page. Verified by driven check on the desktop: `--drive-font-faces` asks each
font face for every codepoint of the notation (Desktop driven checks). On the page, `koch drive`
judges what `readFontFaces` reads (Font faces).

## Naming and number formatting

`LUT_NAME_BY_BASIS` **derives** the names of basis elements from the enum: `𝟏`, `𝟙`, and a bold `𝐞`
with subscript digits. A suite case holds each to what the `$` of the library prints.

Magnitudes read to **four significant digits** (`DIGITS_SIGNIFICANT`). The desktop uses
`snprintf("%.4g")` into a stack buffer. The browser uses `format.formatMagnitude`, in Nim, behind
`nimFormatNumber`: a decimal exponent by `log10`, scaled digits, and **half-to-even** rounding. C
rounds half to even and Nim's `round` does not: 1012.5 reads `1012` in C, `1013` from `round`. Under
1e-305 the value scales by 1e308 first, since 10^309 is infinite.

**A near tie reads its side off exact digits.** Within a margin of 2^-40 of the product, the digits
of `digitsExact` round half to even in `roundedExact`, as C does. A near tie costs a `seq` of up to
767 digits, and other values nothing. Rejected: doubled precision, which needs a proof of its bound.
Verified by `suites.nim`, and by a probe that is not kept, on 2026-11-26, against glibc: 16,956,000
values near each tie from 1e-323 to 1e304. Under node, 25,110 more agree with Python's exact `%.4g`.

`formatBiggestFloat` disagrees with itself across backends on 1655 of 7000 values, so it is no
primitive to build on. Both front-ends print a multivector, and its kind, through one writer each
(`scene.multivectorText`, `scene.kindText`). A value of no kind is named as it is: zero, scalar,
antiscalar, mixed grade or not finite. A subnormal object names its kind, but draws nothing: only
the word lifts it by a power of two. Diagnostics readings keep `%.*f` through `appendFixed`, because
a live number that changes width is harder to read. Fixed char storage is read through
`format.toText`, never `$toCstring`, which casts its *address* and reads empty on the JS backend.

*Checked.* Verified by `suites.nim` on both backends: 17,001 values across 25 decades, including
every exact eighth, with zero disagreements against C or between backends. The JS entry point pins
the text of the tie cases. A C-only `magnitudesAgree` stays green while 330 of 7000 values differ
between the front-ends, so the suite runs under `nim js`. The suite holds each word of no kind from
subnormal values to 1e6, and at NaN and infinity (issue 970). It holds each power of two and of ten
under 1e-300 against C, and each coefficient not finite in print.

## Animation

`ANIMATION_MILLISECONDS` 350 and `easeOutCubic` are the one duration and the one curve. A fresh
object grows in over them, and the camera tween eases over them. The browser reads them across the
bridge into `--anim` and `--ease` on `:root`. The CSS curve `cubic-bezier(1/3, 1, 2/3, 1)` equals
easeOutCubic: control points at thirds make time run evenly, so height alone bends. The usual CSS
literal, `(0.215, 0.61, 0.355, 1)`, strays from it by up to 0.022, which is 9 px of a drawer that
slides 400.

There is one exception, and it is marked as one. The opening hint is a timed disclosure whose delay
lives in the browser scripts alone. A stylesheet `transition-delay` runs from the moment the class
is added, rather than from load, so the two stack.

*Checked.* Assumed: that one duration suits every transition, because nobody has asked otherwise.

## Camera aiming

**The stance an ease carries is a motor and a depth**, the pair that `Camera` holds. Rejected: four
turntable numbers, which carry no roll and stand a rolled view upright.

`toward` eases that motor as one screw. It takes the motion that carries one stance to the other,
logs it, scales it by the progress, and puts it back on. `motors.log` flips the sign of a motion
whose antiscalar is negative, which is the same motion by the shorter arc. A destination just past
−π then stays next door to a camera short of +π, without being told to. The distance to the pivot
eases geometrically beside it, because it is multiplicative.

**The distance to the pivot eases from ends held off zero.** `toward` holds both ends through
`distanceHeld` before it takes their logarithm, so an ease lands on the distance it was given. A
pointer pick of a star at least radius asks for 2.4e-7 units. Rejected: a fixed floor of a millionth
of a unit, which stood the pivot past the star. Each orbit then swung the star off the middle.
Verified by `suites.nim`: an ease lands on its destination's distance at every decade from 1e-9 to
100, and reads their geometric mean halfway.

The distance to the pivot is the pivot's own depth along the sight, so writing it moves the pivot
and leaves the eye. A dolly calls `stanceDollied`, which moves the eye and holds the pivot.
`stanceRepivoted` is the other half: it slides the whole camera between two pivots, as far as the
rebuild moved the eye, and keeps the roll.

`camera.aimIncluding(aim, placed)` folds one placed object into what the camera has been asked to
show, from the placements of the frame. A horizon point contributes its direction, a horizon line
its normal, and a horizon plane nothing. Anything finite widens a bounding sphere about its place,
as `tessellate.anchorFor` reads it.

`CameraAim` is a **requirement**, and a pure function of the geometry, so the standing offer made
again in every frame compares equal. **The sphere is over what has to fit** (`is_bound_by_fitted`).
The first point or finite plane folded in discards what lines gave. A line with its support forty
units off drags the view off the point. A plane widens the sphere by its **whole disc**.

Both builds aim from **one rule**, `framing.offerAim`, once for each frame. It takes the staged
multivector of an open session where there is one, and every selected object otherwise. **The offer
stands**: the tween keeps its goal after it arrives. A camera that the user moves keeps the goal, so
the offer reads as answered. A move made while a selection stands is therefore never taken back.

`release` instead clears it, so the offer is made again the next frame and the camera is taken
straight back. `advance` eases the motion as one screw, and the **distance geometrically**.

**A move that turns lets the pivot finish, and a move that places the pivot stops the ease.** A
turn, roll, plain dolly or key calls `abandon`. The reader then owns the way round and the distance,
and `advance` carries the pivot the rest of its own path underneath. `slideOwed` reads the share of
each frame off `toward`, so the pivot lands where the ease would have put it.

Typed view fields call `halt`, which marks the ease done where it stands. Pan, wheel and two fingers
call `yieldOrHalt`. In free flight it calls `halt`, since each of those sets the pivot itself, and a
pivot still arriving would slide the camera off it. With a selection it calls `abandon`, so the
pivot still lands on what is picked (Framing). Undo and redo call `adoptNext` (Undo/redo).

## Framing

**On a new pick, the orbit pivot comes to the middle of what was picked** (`framing.nim`), by
`objects.centroidFolded`. It runs over the same objects that the bound is over, with each yielded
**once** by `watched`. A middle is a tally where a bound is a set.

The camera then moves by the **least zoom and orbit** on top of that which puts every selected
object in view. In view means the centred box that `camera.reachCentred` shapes. That is
`FRACTION_VIEW_CENTRED` 2/3 of the height, and two thirds of the width **or the height, whichever is
less**. The width is capped because the field of view is vertical. Uncapped, the acceptance edge
stands at 23.9° across a 1440×900 window, against 15.4° down. A pick on a desktop then practically
never moves the camera, while the same pick on a phone does.

`reachCentred` is the one statement of the box: `picking` derives the pixel margins from it, and
`halfAngleCentred` the cone that `distanceFitting` solves.

**Three readings, each following what its shape is drawn at.** The dot of a point fits inside the
centred box, inset by half of `DIAMETER_POINT_LEAST`, the least dot and not its own disc. A disc
that fills half the frame would otherwise push the camera out to hold its rim. A line merely crosses
the box. The **centre** of a plane is in the centred box, and its **rim** on screen. Rejected: the
rim held to the box, which throws the camera from 19 to 29.9 on the ground plane.

**The frame rule is a floor.** `stanceFor` pulls the eye back by the least step that carries it out
to the fitting reach, and never in. A reader who stands further out keeps their own framing. A
finite pick changes neither azimuth nor elevation, except a plane picked alone from a level view.

`camera.stepOutTo` solves `|v + r·u| = reach` for `r`, one quadratic. The positive root is always
the answer where the offset falls short. The term under the root is `along² − outside`, and
`outside` is negative exactly then, so the root is larger than `|along|`. It answers zero where the
eye already stands far enough, and that zero makes the rule a floor.

Rejected: a search, which bisects the distance to the pivot and the fraction of the move. It costs
about 25 projections of every watched object for each pick. The move of the closed form is least by
construction. The pivot goes to the centroid, and the distance to it gives up exactly what the rule
asks for. `SLACK_FRAMED` 1e-9 is the one tolerance. A `>=` against a reach that `stepOutTo` lands on
exactly reports its own answer unframed, one ulp short of it.

**A plane picked alone from a level view lifts the view off it**, by the ruling of #454. Seen along
its own face, a plane draws as a sliver, and to centre a sliver shows nothing of it. `stanceLifted`
turns the stance about its pivot by the least turn that puts the sight `ANGLE_PLANE_LEAST`, 10°, off
the plane. The eye keeps its side of the plane, and a sight in the plane takes the side that world
up leans to. The pivot, the distance to it, the level direction of the sight and a level horizon
stay. That direction is the meet of the plane with the one that holds the sight and the normal.

This is the bound that a star gets: a star off screen turns the view, by the least turn. A sight 10°
or more off the plane turns nothing, and no other pick turns. The lift applies once, as the pick
lands. A goal that the tween already holds is the reader's own framing since, and the lift keeps it.
Rejected: a bound by the crossing of the frame, which brings the eye to about 15 units and still
draws a sliver. Rejected: a turn to face every picked plane, which swings the view up to 90°.

**The floor holds while the reader flies.** Where the reader moves the camera and breaks the rule,
`holdFramed` backs the eye out along its own sight. It uses the closed form that `stanceFor` pulls
back with, on a camera that `offerAim` takes by `var`. Nothing turns, so the camera slides along the
bound rather than stopping dead against it. The pivot is stamped again at the depth of the middle,
so the distance to it follows the eye. After any pick the middle stands on the sight line, so the
pivot is the middle itself.

Rejected: straight out from the centre of the sphere, the least move. That centre is not the middle
once three objects part them, so the push slides the view and the pivot sideways. Rejected: along
the own heading of the reader, which lands further out than the rule asks and needs that heading
threaded through every verb.

**A horizon object binds where it stands, and nothing more.** A star must be on screen, so the sight
falls within the half-angle of the centred box, which binds two degrees of freedom. A horizon line
must only cross the screen, so the sight falls within that half-angle of its own great circle, which
binds one. A horizon plane is always in view, and binds none. `isBounded` states all three.

`holdHorizon` turns about the sight crossed with what is asked for. That axis is the great circle
from one to the other, so a turn across the bound survives. A sight parallel to what is asked for,
straight down onto the normal of the ecliptic, spans no pencil. The camera's own across then stands
in. The angle is `arctan2` of the bulk norm of the pencil and the inner product. `arccos` of the
product alone reads 2e-8 rad off a parallel pair, twenty times `SLACK_FRAMED`.

**The finite object wins outright.** `isBounded` and `holdHorizon` both stand aside where anything
finite is asked for. A star behind the reader, beside a point in front of them, has no placement
that shows both. The finite selection is the one a reader works on.

**A horizon object already in view keeps the framing of the reader**, as a finite selection that
already fits does. `stanceFor` turns toward a star only where its own bound is broken. It stands the
level stance facing it about the pivot (`camera.stanceFacing`), because a least turn off a steep
sight leaves the view rolled. Without the floor, a pick of something already on screen pulls the
view about. The comet drifted 75.5 px against a band of 5 to 60.

**A pick renews a held goal.** The `is_renewed` of `aimAt` arms the ease again for a pointer pick
whatever the tween holds. Without it, the same object picked again after a wheel out goes nowhere.

**So does a broken frame, once the ease has arrived.** A still camera out of frame is eased back,
though the tween holds its goal. That is how a resized window and a restored stance correct
themselves. An ease still running is left to land, since to arm it again at each frame restarts it.

**A turn inside the ease still turns about the middle of what is picked.** A finger that adds an
object and turns at once lands inside the 0.35 s ease. `CameraTween.abandon` gives the turn to the
reader, and the pivot still arrives, 0.000 units from the middle. Rejected: a stop of the ease,
which left the pivot 23.2 px off the middle of two points on a 390 by 844 phone.

**A notch, a right drag or two fingers inside the ease, with a selection, still land the pivot on
what is picked.** Each turns, dollies or rolls about the pivot the camera already has, so each
yields as a turn does (`interaction.yieldOrHalt`). In free flight each places the pivot, and stops
the ease where the camera stands. Rejected: a halt in both states, which leaves the pivot off what
is picked. Every zoom and turn after it then goes about that point.

*Checked.* Verified by `suites.nim`:

- a re-pick after `abandon` and a dolly re-arms;
- the step out reaches its own distance, and answers zero from every stance already past it;
- the floor leaves a camera standing further out alone, and backs the near one out along its sight
  with its bearing held;
- a pinch past the floor, over three points whose middle is off their sphere's centre, backs out
  along the sight;
- the pivot stays on their middle there, and through sixty orbit steps after it;
- a turn at a fifth of the ease still lands the pivot on the middle of two points, and keeps the
  turn, as `settle` does;
- a pan mid-ease halts it, and the pivot stays where the reader put it;
- a notch or a right drag mid-ease with a selection still lands the pivot, and keeps the reader's
  distance;
- a frame narrowed to half its width asks for more room, and the same floor supplies it;
- a still camera that a resize leaves out of frame eases back, though it holds its goal;
- a stance that history restores stays while framed, and eases back where it is not;
- a horizon point is bound to the screen, a horizon line to crossing it, a horizon plane not at all;
- a plane picked alone from a level view lifts the sight to 10° off it, on the side of the eye;
- so does a plane seen from below, a sight in the plane, and an upright plane;
- the pivot, the distance to it, the level direction and a level horizon stay through that lift;
- a sight already 28° off the plane turns nothing, and a point picked turns nothing.

Verified by driven check:

- the preview framed with its operands;
- a move with a selection standing, through `driveTwoFingerPan` and `drivePan`;
- a finger adds a second point and turns as the ease is armed, with the pivot 1.500 short; it ends
  0.0000 from their middle;
- a comet in view, picked, still pacing the screen at 35.1 px against a band of 5 to 60;
- a notch and a right drag two frames into the ease of a right-click pick of `b` leave the pivot 0
  off it. A halt leaves it 4.80 off;
- a spread of two fingers at the same moment leaves it 0 off too, against 4.80 with a halt;
- a pick of the ground plane from 1.375° above lifts the elevation to 10.000°, and a pick from
  28.072° leaves it at 28.072° (`drivePlaneLifted`).

## Approach to a pick

**A pointer pick centres its object, and comes in to it.** A click or a tap on a point or a line
records a `framing.PointerPick`, which `offerAim` consumes on the next frame. The destination is
`stanceApproaching`, which puts the pivot on the object. That is its own anchor, or for a line the
point nearest the eye. So every pick centres, whether a pointer made it or the objects list did.

The camera slides and never turns, so the angles and roll survive. `stanceRepivoted` carries the
pivot onto the object, and `stanceDollied` sets the reach. Rejected: the object held under the pixel
clicked, which stands the pivot units off, so every orbit swings it round the screen.

**How far in depends on the shape, and on what the reader could see.** It is sized on the height of
the frame by `camera.depthSpanning(diameter, fraction)`. A point drawn at the floor dot is only a
place. The camera comes in until its disc spans `FRACTION_HEIGHT_APPROACH_POINT` 0.01 of the height
of the frame, chosen by eye, because a sixth was too close. A point seen at its size, and a line,
come in no further than the orbit distance.

A plane comes in until the diameter of its whole disc spans `FRACTION_HEIGHT_APPROACH_PLANE` 0.40,
the reach its own centre asks for, which no crossing enters. That is not the centring rule for a
plane, which never pulls in.

A star or a planet of the demo carries `RADIUS_OBJECT_LEAST`, so a pick of one comes in to 2.4e-7
units. The pivot lands on it there, and it reads in front (Camera aiming, Picking). An orbit there
keeps it mid-frame however far out it stands, and however far off the pick starts. The destination
is held about the place of the star itself, and the ease lands on it exactly (Origins).

**A point or a plane behind the reader is left to the frame rule.** To centre one would slide the
camera back past it rather than turn, which is a jump nobody asked for. `stanceApproaching` answers
none there, and `stanceFor` takes it by its own bound. Ahead is judged against the reach of the
object from the eye, as a pick judges a hit (Picking). Verified by `suites.nim`: a pointer pick of a
small object up close comes in to it, and one behind does not.

**A dot picked alone never lands nearer than its fit**, by the ruling of #535. The fit is the depth
that a pointer pick of the dot comes in to. The wheel over empty sky can bring the eye 9.4e-8 from
the pivot with no visible change. Without this floor, a star picked from the list keeps that
distance, and draws about 20 px across. `stanceFitted` dollies the goal of the frame rule out to the
fit, once, as it lands. A distance past the fit stays, and so does a stance set after the pick.

A point seen at its size has no fit, so the working scale of the reader stays. The fit is capped at
the reach of the dot, so the eye never moves further off than the dot stands. A group and a plane
keep the frame rule alone, and a line its own rule below. `stanceFitted` reads the dot by its reach
from the eye. Rejected: its depth along the sight, which reads every dot behind the eye as seen at
its size. Rejected: a fit for every point, which takes a point at working scale out to 19.3 units.

Verified by `suites.nim`: a point picked from the list never lands nearer than its fit, and one
further out stays. Verified by a Playwright script that is not kept, in the Chromium of Playwright
under SwiftShader, on 2026-10-05. After 175 notches over empty sky in the demo of 5,038 objects, a
tick of HD 222237b settles at 2.414e-7 units. The star then draws 7.7 px across in a canvas 771 px
tall, against 19.9 px at 9.38e-8 without the floor.

**A line picked alone comes to its point nearest the eye, and never to its support**, by the ruling
of #767. The support is the point of the line nearest the world origin. From a far star, the support
of `sol ∧ earth` is the centre of Sol, and a pivot there puts the eye inside it. The pivot goes to
the orthogonal projection of the eye onto the line (`framing.positionOnLineNearest`), by pointer and
by list alike. The distance to the pivot stays where the line stands further off than that, and else
the eye comes in to the line's reach. That point stands beside the eye as often as ahead, so a line
is exempt from the check that refuses an object behind the reader.

**The eye is read once, at the pick.** The slide keeps the sight, so after it the point of the line
nearest the eye stands further along the line. An eye read at each offer would carry the camera
along the line without end. The same line offered again, as when it is rewritten or shown again,
projects the pivot instead and keeps the distance. A pivot on the line projects to itself, so
nothing moves. A pick is a pointer pick, or a change of `Selection.revision` since the last offer,
which `CameraTween.revision_offered` holds.

The projection is held in world coordinates, as the scene stores the line. A probe that is not kept
measured it on 2026-10-25, in exact rational arithmetic. From a star 4.7e6 units out, the pivot
lands 4.4e-11 off the line. That is a fifth of a pixel at the orbit distance, in a frame 900 px
high. The near clip and the drawn halves read the line where it passes nearest the eye (Free flight,
Geometry and drawing). Neither reads it at the pivot.

Rejected: the eye read at each offer. For a line moved across itself in 20 frames, the pivot slides
9.89 units along it, and the distance loses 51%. Rejected: the frame rule, which centres a lone line
on its support.

*Checked.* Verified by `suites.nim`:

- a pointer pick lands the object within 0.01 px of the frame's middle, from every angle swept;
- a pick of a point at least radius lands on its fit, in front and picked, at 1 and 2.36e6 units;
- its pivot stays on it through an orbit, to a millionth of the distance to the pivot;
- an orbit of 0.7 by 0.3 then leaves it there;
- a pointer pick and a pick from the list land on the star from 40 to 3.19e6 units off;
- their pivot stands on it to a millionth of the distance to the pivot, and an orbit keeps it there;
- the arrival distance equals the fit, and the reach to the object equals it too;
- a near point and a line keep the orbit distance, and one behind the reader is refused;
- a line picked alone from 4.7e6 units out, by pointer and by list, lands its pivot on its point
  nearest the eye to 1e-6;
- a line moved across itself for 20 frames carries the pivot straight across, and the distance
  stays, to 1e-9;
- a line picked far off keeps the near clip short of the pivot, with a point 8,000 units ahead;
- both its drawn halves pass within a pixel of the middle, and a cursor 200 px off picks it;
- the arrival of the plane from 12 units and from 1.

That sweep, on the C build on 2026-10-17, reads the worst pivot off by 1.7e-8 of the distance to it.
A destination held about the view origin of the starting eye read 7.0e-3 off in the same sweep.

Verified by driven check:

- a right-click 155 px off the middle settles the object 0.00 px from it, with the eye brought in
  from 45 units to 19.3;
- a second pick after a wheel out past 100 comes in to 19.3 again;
- a right-click on the ground plane from Home settles its centre at 48.28, which is exactly the
  depth wanted for 0.40;
- a first left-click on LSPM J0344+0741, 3.19 million units out, holds it within 0.01 px of the
  middle through four orbit drags (`driveFarPick`).

Verified by a Playwright script that is not kept, in Playwright's Chromium under SwiftShader, on
2026-10-04. A click on HD 222237b in the demo of 5,038 objects settles at 2.413e-7 units, with its
ring and label at the middle. A mouse drag of 215 px then turns the sight 13.4° about it.

## Objects search

**A search narrows the objects list to the objects that answer every word typed.** A word answers
where it stands in the label or in the kind word, with ASCII case folded. So `jup` finds `jupiter`,
and `horizon` finds each horizon object, whatever its label. `scene.isMatchingSearch` holds the rule
once, and `scene.handlesMatching` filters creation order by it. The page reaches both through
`nimSceneHandlesMatching`, and the window calls them itself.

**The selection and the row open for edit stay listed, whatever the search says.** A reader never
loses what they picked, or the row that they type into. A kept row stands in creation order among
the matches, where it stands with no search. Both are kept only while a word is typed, since a blank
search lists everything, and `scene.isSearching` says which, on both front-ends.

`scene.handlesMatching` counts the matches apart from the rows that it keeps. Where nothing matches,
the note heads the list, above the kept rows, so no kept row reads as a match. It marks each kept
handle once, because a scan of the whole selection for each handle costs 25 million comparisons at
capacity. While a word is typed, a change to the selection filters the list again.

**The search stays reachable while the list scrolls.** The page pins `.objects-search` under the
pinned heading, at the height that the heading measures, and the window draws it there. While a
search narrows the list, the field shows a count, such as `12 of 5038 shown`, and `select all`. A
cross inside the field empties it, since each browser draws another one or none.
`wording.appendShownCounted` writes it for both, so `format.appendInt` branches on the backend.

**`select all` adds the rows shown to the selection, after the picks already made.** The rows shown
include the picks, so a replacement would reorder them, and operands `m` and `n` would move. New
rows join in the order shown, newest first, so two searches, each followed by `select all`, pick
both sets. `selection.addAll` makes one change for any count of rows, and none for no new row.

**`/` reaches the search from anywhere.** It opens the list and gives the field the keyboard. It is
an accelerator of the panel and not a key that the view answers, so it stands beside `ctrl+z` and
not in `interaction.Key`. Both front-ends read the character printed: the page reads `e.key`, and
the window the SDL keycode. Escape clears the field, and on an empty field it leaves it. The window
gets that from `ImGuiInputTextFlags_EscapeClearsAll`.

**Cost.** On the page at 5,038 objects, one filter costs 14 to 18 ms, against 5 ms for a blank
search. Most of it is the kind word of each object whose label misses the word. The handler, with
the reconcile of rows, measured 13 to 32 ms for each keystroke. Rejected: a second copy of the kind
vocabulary, to skip the kind word where no kind word could answer. It would save most of the cost on
the page, and it is a second home for the words that `describeKind` holds.

The window filters only when the scene, the search, the kept row or, while a word is typed, the
selection moves. One cache holds the result in creation order, so the window keeps no second order
cache. The fold is ASCII alone, so `é` does not find `É`. A search stays in force after an add, so a
new object that does not answer it is not listed. The count shows that a search narrows the list.

*Checked.* Verified by `suites.nim`, on both backends: each word in either place, folded, and a
blank search that answers everything. Creation order is kept, each kept row stands where it stands,
and the matches are counted apart. `addAll` keeps earlier picks where they stand, and adds each new
handle once, in order. The count reads the same on both builds.

Verified by browser drive (`driveListSearched`, at 5,038 objects): `/` with the drawer shut opens
the list and focuses the field. A deep label that no other label holds leaves its row alone.
`horizon` lists the 4 that the check counts again, and keeps the pick that it does not match.
`select all` adds the rows shown after that pick, in the order shown. A search with no match shows
its note above the picks that it keeps. Escape clears the field, and a second escape leaves it.

Verified by `--drive-search`: `/` and a typed label, posted as SDL events, narrow the list of the
window to the 1 match of 5. A pick made first stays listed, so 2 rows show. A break on purpose,
with `/` wired to nothing, fails it: nothing typed, 5 listed. A second, with the selection not kept,
fails it too: 1 row, and the pick is not listed.

**The list of the window lays out only the rows that a reader sees or a key can reach** (repository
issue 1746). Each other row leaves its height as room, so the list scrolls as far as before.

Tab moves the keyboard between the controls that a frame lays out. So a list that left out each row
off screen would send Tab to a wrong row, or to none. These rows stay for the keyboard:

- the row that holds it, wherever the reader scrolls, with the row before it and the row after it;
- the first row and the last one, which Tab reaches from the controls above the list and under it.

`handle_focused` keeps its row once the keyboard leaves the list. Rejected: one view more at each
edge, because a row past it still loses the keyboard.

**The height of a row is read off its text, and never derived.** Coefficients wrap to the width of
the list, so rows differ in height. `scene.revisionPlacingAt` stamps each height, so an edit asks
for its own row again. A row that no reader came near stands for one line of coefficients, until it
stands within one view. Where such a row stands above the view, the scroll moves with it, as in a
browser. The row open for edit has a height of its own, and its shut height stands meanwhile.

Rejected: one height for each row, as the clipper of Dear ImGui takes, because the list then drifts
from its rows.

At 5,038 objects, the panels fell from 38.5 to 1.5 ms. The frame fell from 51.4 to 12.4 ms. Those
are medians of 120 frames, with 2 runs after the change, by `--timings` on 4 cores and software GL,
2026-12-25. A frame that lays out the whole list still takes 40 ms in the panels.

*Checked.* Verified by `--drive-list`, over a scene filled to capacity. It scrolls the list by its
bar and by its wheel. Off screen, it edits a row, opens one and closes it. After each of these, it
compares the list with a frame that lays out every row. The pixels and the length are equal, and 15
of 5,040 rows at most are laid out.

Then it presses 18 keys twice, once with rows left out and once with none. The keyboard reaches the
same rows and the list scrolls as far, from the search to its first rows, and from its foot back.
So it does from a row that the pointer pressed and the wheel scrolled away. Each turn of the wheel
has to move the list.

Three faults put in on purpose, 2026-12-25, each fail it. One lays out no row beside the one in
focus, and one neither end of the list. One keeps no height for a row while it stands open. No check
drives the scroll that moves with a taller row above the view.

The page keeps the rows near the view. As the window does, it also keeps the row that holds the
keyboard, with one row on either side (`runsStanding`). A browser forgets the focus of an element
that goes. The arrows would then turn the view, where the window goes on through the list. A button
that the mouse pressed takes no keys, so its row goes on both sides.

The first row and the last one stand near the view alone, so the page brings one back before Tab
lands there. A control whose row was built again takes the focus back (`restoreFocus`).

*Checked.* Verified by `driveListTabbed` at 5,038 objects. Tab enters at the first row and at the
last one, and walks on from a row out of view. Space on the box of a row leaves the focus there.

The eight states `row-held…` of `SCRIPT_HELD` scroll by keys, press and Tab on from a row two views
away. Without this rule, seven of them part. The state `marks-form-far` holds a row that the mouse
pressed.

## Hold feedback, help and keys

**A touch hold shows itself.** `interaction` owns `SECONDS_LONG_PRESS`, a `Hold`, and `progressHold`
with `isHoldMature`, and the indicator is the outline itself drawn part-built. Progress is **linear,
and never eased**: it shows a clock, and an eased clock seems to stall just before it fires.

Both front-ends carry a `?` in the bottom-right corner, at least 44 px, which opens the same table
`help.LUT_ENTRIES_BY_LANGUAGE`, and both render that table. Construct rows derive from `arming` and
`isMenuRevealedOn`, and keyboard rows from `motionFor` and `actionFor`. The `operations` tab is
generated from the catalogue, so it cannot fall behind.

**Tabbed by how the reader is working**: `drag`, `select`, `menu`, `panel`, `camera`, `keys` and
`operations`. `ENTRIES_MAX_PATH` is 8 for each tab, with `ENTRIES_MAX_PATH_KEYS` at 14 and
`ENTRIES_MAX_PATH_CATALOGUE` at the operation count. It is asserted at compile time and in the
suite, and it is a **proxy, named as one**. The real constraint is the rendered height, measured as
the overflow of `.help-rows` for each tab. In Chromium at 320×568 on 2026-12-26, `drag` is 94 px
over, `select` 86, `panel` 11, `camera` 121 and `keys` 553. Those tabs are left to scroll on
purpose, on the one screen with no keyboard.

`camera` carries a row for the twist of two fingers, which rolls the view, and that row is 40 px
tall. Rows say what an input does with a selection in one clause, to hold that cost down. **Every
row makes sense with the rows above covered up.** What a two-column row cannot carry goes in
`description`, one sentence for each tab, which crosses as `nimHelpDescriptions`. One word, one
meaning: objects are **selected**, and operations **chosen**.

The two columns of the browser are one grid over the whole table. `.help-rows` is the grid, and each
row is `display: contents`, so a column is one width down the table. Both tracks carry a 122 px
floor, measured. Without the outcome floor the actions took 208 of the 262 px that a 320 px phone
leaves. Rejected: the action track at bare `max-content`, which put `drag` 533 px over.

Rows are hidden by attribute, which needs `.help-row[hidden] { display: none }`. The desktop
measures its outcome column off the widest action of the open tab, in the mono font face that draws
it. Rejected: the widest action of every tab, which laid the panel over the objects list at 1,440
px.

The desktop measures that column **only while the panel is open**. To measure every frame changed
which glyphs Dear ImGui rasterised into the atlas, and moved single pixels of panel text in the
storyboard. **The help stays open until it is closed.**

**Keyboard.** `Escape` sheds one thing for each press, in one order on both front-ends. The order is
help, the top menu, a drag or a hold, an edit, the selection menu, then the selection.
`interaction.BackOut` holds that order, and `backOut` names the first of what stands. The page reads
its members through the declarations that the build derives, as it reads wording keys. On the
desktop Escape does not quit, because `ctrl+Q` does.

The view is one ordinary tab stop, and **Tab is not rebound**, because that would trap the reader
(WCAG 2.1.2). Traversal is on the brackets.

| Key | Does | Kind |
|---|---|---|
| `w` `a` `s` `d` | fly the view, or orbit whatever is selected | held |
| `q` / `e` | roll to either side | held |
| `space` / `ctrl` | raise / lower it, or orbit whatever is selected | held |
| arrows | turn the view, or orbit whatever is selected | held |
| `-` / `+` | dolly out / in | held |
| `shift` | multiply every rate by `FACTOR_HASTE` | held |
| `[` / `]` | focus the previous / next object | press |
| `enter` | select it, or add it where shift is held | press |
| `f` | frame whatever is selected | press |
| `home` | put the camera back where it started | press |
| `/` | search the objects list, opening it where shut | press |

`motionFor` and `actionFor` split by **kind**. A motion runs in every frame that its key is down
(`driveHeld`), and an action runs once at the press. The bindings follow Unity, Unreal, Godot and
Blender: WASD, shift for faster, and F to frame.

**Every motion key reads by state, and an empty selection is what picks the state.** With nothing
selected the camera flies, and with a selection every motion orbits the sphere about it. `driveHeld`
takes the state as a parameter, because the selection belongs to each front-end and not to
`interaction`. Roll is the exception, and reaches either state. Q and E roll, the sixth degree of
freedom that free flight opens, because a hand already rests on those two keys.

Space and control raise and lower. The own press of control carries the modifier that it is, so
both guards let that press through, and it lowers while held. Both control keys and both shift keys
are bound, and the accelerators read the modifier bitmask, so the binding takes nothing from them.
A view key under alt is refused on both front-ends, because alt belongs to the system.

**Undo and redo read the printed key**, as `e.key` and the SDL keycode name it. So control with the
key printed Z undoes on any layout. `releaseKeysAll` empties the held set on a blur, when the tab is
hidden, and when a control or a field takes the keys. Save reads it too: `ctrl+s` writes the image
of the view on both, because `s` flies. The page keeps that key from the browser everywhere, since
the browser would save the page itself. In a field it saves nothing, on both, and a held key saves
once.

**Tab reaches every control on both, and brings the keys of the view to a stop there** (Travel of
the keyboard). `isKeyOfView` keeps each key from Dear ImGui that the window answers itself. While
a reader types or a list stands open, Dear ImGui gets every key but Tab, so Escape closes the list
alone. Undo, redo, `/` and Escape work from a control in focus too, as on the page.

**A camera move is not a hover.** `isMovingCamera` is the own drag flag of each front-end, plus
`keys_held` through `motionFor`. Movement raises it, not the press, or a click reads a suppressed
hover. **Focus is its own state** (`index_focus`), pruned by liveness and drawn as the hover
outline.

*Checked.* Verified by `--drive-keys`: focus walked, enter selected, and azimuth, elevation and
distance each moved by exactly their own constant. The last Tab lands on a control. One Escape
closes an open colour list and sheds nothing.

Verified by `--drive-escape` and the page's `driveEscape`, 2026-10-22, with all six standing. Each
press shed one, in order, and a seventh shed nothing. Both read `HMGEPS`, `MGEPS`, `GEPS`, `EPS`,
`PS`, `S`, then nothing twice.

Verified by `--drive-chords` and the page's `driveKeysChorded`, the same day. Control alone lowered
the view 3.0544 units against 3.0544 for space on the desktop, and 3.0116 against 3.1843 on the
page, each straight opposite. W under alt moved nothing, and control with the key printed Z undid,
and with the key printed Y redid.

The page holds each key for half a second of its clock, which spans 30 frames or 31, as the clock
falls against the frame. The last frame of the speed ramp travels about 6% of the hold, so the check
allows a tenth between the two rates. The desktop steps by whole frames, and reads them equal.

Verified by browser drive: real key events, and Tab from the canvas moving to the next control and
back. A blur mid-hold moves the pivot 0.0000 further, and `[]-+` typed into a label reaches it.

## Style guide

Two documents sit at the root of the repository. `CONSTITUTION.md` is the coding constitution. Its
articles cover exposition, derivation, notation, build-time safety, naming, documentation, cost,
honesty, tests, form, the record, and claims and evidence. Its precedence clause names the gated
mechanisms. `STYLE.md` is the Nim expression guide.

Every comment is in the register of the `pga` library. That is a one-line imperative summary that
ends in a period, then elaboration as a hanging outline, one claim to a line. It carries no
articles, no history and no figures, and the history and the figures live here. `koch check-files`
holds that register mechanically over every authored language.

**Foreign bindings are marked `sideEffect`, and that is what makes `func` mean anything here.** Nim
assumes that an imported body is pure, so without the mark every GL draw and every Dear ImGui layout
compiles as a `func`. The mark is on every binding in `gui`, `opengl`, `sdl3`, `image` and
`timings`, and on the `importjs` lines of the bridge. `format.snprintf` alone keeps `noSideEffect`
(Render paths). A `func` in this tree means the compiler checked that it reaches no effect.

**A layman knows these acronyms, so they stay in names (V.9).** They are UI, RGB and RGBA, GIF and
PNG, FOV, GL, GUI, DOM and fps, which the root glossary lists. The unit symbols that the root
glossary names under `## Standards`, such as `ms`, `px` and `mib`, stay as well (V.6). Every other
acronym that a field or a library coined is spelled out in its name. So are the astronomical unit,
the cyclic redundancy check, Lempel–Ziv–Welch and model-view-projection.

**Left as they are on purpose**, each against a rule that the reader might expect to see applied:

- the binding names in `opengl.nim` and `sdl3.nim` keep the own verbs of the foreign API. A reader
  greps the SDL and GL references by those names, and the bare-noun rule of V.3 is for this
  project's own properties;
- `nimCameraPivot`, `nimOverlayMetrics`, `nimInkColor` and the scene-listing exports return
  sequences, because something asks them on the UI tick or once, rather than for each frame;
- the FFI-boundary cases of the bridge translate through one `SLOT_NONE` at the return of each proc;
- browser scripts and `shell.html` use snake_case for data bindings and camelCase for callables.

The six overlay exports for each frame answer from module flat buffers. An array literal handed to
an `openArray` parameter is a `new Float32Array` for each call, so the fills are templates. The pool
strip answers from one too, since a kept `seq` copies itself and its 15,120 floats as it returns.

The `pga` library is unmodified by request. There is one substantive deviation. `pga.nim:28` asserts
that its own module doc is the source of truth for names, which makes the notation trap easy to fall
into (Operation notation).

*Checked.* Verified: `koch check-files` reports 0 findings. The compiler, and not a reading, decides
which funcs stay funcs. The six exports for each frame allocate nothing, read off the emitted JS,
and the gain is **unmeasured**, an allocation count rather than a millisecond. **Unverified**: no
human has read the result.

## Dependencies and vendoring

**The PGA library is a pinned dependency, and never a copy.** It lives in
[replications][replications], which carries no nimble file and holds the library three directories
inside it. So the requirement in `pga_visualiser.nimble` names the repository by URL and commit.
`atlas.lock` records the resolved commit, and `nim.cfg` names the subdirectory that Atlas restores
it to. `koch fetch-deps` replays that lock, and nothing is committed (Article XI.3).

Both projects are under the Prosperity Public License 3.0.0. Rejected: a project subcommand that
clones it, because koch restores the lock before each subcommand that compiles the code of a
project.

**This project tracks the head of pga, and says so when it cannot.** The standing instruction of the
Architect is to take the latest pga. Where the latest does not work, pin the most recent commit that
does, record which and why, and move forward when it works again. Every pull request states which
commit of pga it builds against, and whether that is head. The pin stands at
`681633c6aa369902092d157e0cfa48ca1a4f6f39`, which was the head of the library on 2026-12-17.

**The pin does not wait on a fix of the library, and two faults of the library stand at the pin.**
The generic `+` copies its constant set of bases at each call on JavaScript. The lattice adds 80,906
copies to 9 moving frames, the library's among them. The counted drive holds those copies to their
baseline (Counts of the machine). A product takes only the full multivector, so the project reads a
plane whole where three bases serve. Issue 734 waits on the library for typed products.

**The `head` subcommand holds the pin to the head, and only a daily run reads it.** `nim r
tools/build.nim head` compares the directory of the library at the pin with the same directory at
the head of `replications`. It compares trees and not commits, because a commit elsewhere in that
repository changes nothing here. A finding exits 1, and `head.yml` then keeps one issue open for
this project while the pin lags. No merge waits on the subcommand, because its verdict moves with
the library.

**So each new head of the library reaches the issue once.** The finding names the head, and the
issue gains a comment only where the finding changes. So the day the library takes a fix, a
comment names that head. The pin then moves straight to that head, once every check passes there.

`tools/head.nim` holds the comparison as pure functions, so the suite reads it on both backends. The
build script holds git and the network, and it compiles no project code. Rejected: a comparison of
commits, which opens an issue for each commit to another directory of `replications`. Rejected: the
subcommand in `check.yml`, where each merge would wait on a library that moves without a commit
here.

**AccessKit arrives as archives that its own project built** (Words said aloud). `accesskit` of
`tools/build.nim` fetches the release 0.24.0 of `AccessKit/accesskit-c`, of 2026-12-06, and refuses
each byte that its SHA-256 does not name. It takes the header, one archive for Linux and one for
Windows, and two licences, into `build/accesskit`. The licence is MIT or Apache 2.0, and a part from
Chromium has a BSD licence. The zip for Windows holds the text of both.

The archive brings parts of Rust that offer the same licence, by the list of crates in its names and
from memory of each. It also brings a part of musl under MIT. The linker keeps none of that, by
`nm` of the program with its names left in (2026-12-28).

- The library is Rust, so its source needs a toolchain that nothing else here needs. Rejected: a
  build from source. Cost: the bytes stand on the word of its project, as a compiler's do.
- Cost: a cold tree fetches 72 MB. The program for Windows grows from 7.4 to 8.0 MB, and its zip
  from 4.9 to 5.2 MB.
- The release serves both systems on x86-64 alone. On another machine `desktop` builds a window that
  tells a reader nothing, and `--drive-speech` fails there by name.
- Rejected: an answer to each system by hand, which is two protocols that this project exists to
  look past.

**The profiler is a package of this repository.** `curator/tallier` times and counts the stages of
the window (Stages of a frame). `atlas.config` maps its name to its folder, and the requirement
names one commit of `main`. `nim.cfg` holds the path by hand, as `curator/assayer` does for
knoller. It is under the licence of the repository, Prosperity 3.0.0.

`atlas install` finds no release that fits, because the PGA library carries no nimble file. So a
new pin is a checkout by hand in `dependencies/tallier`, then `atlas pin`. Verified by `atlas rep`
of Atlas 0.16.3 in an empty copy, 2026-12-25: it restored both commits, and left `nim.cfg` as it
was.

**The compiler is pinned to release 2.4.4, a patch release of the first series that lexes the
operators of head.** Head spells its operators in prefix and compound form (`☆m`, `m ∧☆ n`). That
needs seven Unicode operator characters, `⟑ ⟇ ⩓ ⩔ ■ □ ☆`, which Nim gained in pull request 26074.
Release 2.4.0 carries them first. The pin is `requires "nim == 2.4.4"`, the pin of
`curator/overseer`, for the fixes of each patch release (`GUIDE.md`, Toolchain). Koch fetches it and
checks its digest.

Rejected: a pin by commit on `devel`. Each machine and each runner then clones and builds the
compiler, in minutes where a tarball takes seconds.

**The releases 2.4.0, 2.4.2 and 2.4.4 reach the own source of this project once.** The lexer reads
`-☆(m)` as one operator `-☆`, so it is spelled `-(☆m)`. Verified by `nim check` of 2.4.0 on
2026-11-29, and of 2.4.2 and 2.4.4 on 2026-12-17: each reads `-☆(3)` as `-☆`.

**The pin carries the four projections, so the project calls them from `pga`.** `projectCentral`,
`projectCentralAnti`, `projectOrthogonal` and `projectOrthogonalAnti` have bodies at the pin. Each
is the definition that the operator table of the library gives. `scene`, `tessellate`, `camera`,
`interaction` and the suite import `pga` itself.

**The multivector `=~` of the pin is generic, so the scalar `=~` of the suite is generic too.** A
generic of the library compiles where its caller instantiates it. There, the private scalar `=~` of
the library and the exported one of the suite are an ambiguous call. A generic over `SomeFloat`
ranks below the exact match of the library, which then wins inside its own `=~`. Everywhere else the
suite reads its own. Rejected: a rename of the scalar `=~` of the suite, which changes each call.

**`atlas pin` writes the lock, in the folder `replications` that Atlas 0.16.3 derives.** A pin moves
the checkout there and leaves `nim.cfg` behind, so `nim.cfg` and `DIRECTORY_REPLICATIONS` of the
build script name that folder. Atlas leaves out the final newline that the audit asks for, so one
follows each pin by hand. The stored nimble of the lock must equal the committed one exactly, or
`rep` reverts the pin silently (repository issue 25). The static pass refuses the difference, and
the suite holds the commit of the lock to the requirement of the nimble file.

*Checked.* Verified by `koch test` at the pin on 2.4.4, 2026-12-17: each suite passes on C, on JS
and at reduced capacities. On 2026-12-12, at `4e2765c`, `atlas pin` of Atlas 0.16.3 on a copy kept
the lock entry, moved a checkout elsewhere to `replications`, and left `nim.cfg`. On 2026-12-17,
`koch fetch-deps` restored `681633c` in a worktree with no `dependencies/`, and left it clean.

Verified by `suites.nim`: the comparison, and the commit of the lock against the nimble file.
Verified by runs of the subcommand on 2026-10-22, 2026-11-15, 2026-11-26, 2026-12-03, 2026-12-12 and
2026-12-17: it exits 0 at the pin. With the lock set to `295bafc`, it exits 1 and names both
commits. With a commit that the checkout lacks, it exits 1 and names the pin.

Verified by `nim --version`, 2026-12-17: the pinned compiler reports `Nim Compiler Version 2.4.4`,
which `compilers.isServedBy` of knoller compares with the pin, and `atlas.lock` records its hash.
Tag `v2.4.0` holds commit `27763495b` of pull request 26074, and tag `v2.2.14`, the latest of 2.2,
does not. Verified by a run: 2.4.0 reads `☆m` and `-☆(m)` as operators, and 2.2.14 refuses `☆m`.

## Comparison mockups

**A decision about feel is tried before it is built.** `tools/build.nim mockup` builds the page
with a panel for one open decision. The panel switches between the options of that decision, and
builds a scene for each scenario where they part. The Architect does the steps of each scenario
under each option, and rules on feel and figures together. The project then builds the chosen option
once. README, Comparison mockups, says how to build the next one.

**The define keeps the comparison out of the page that readers run.** Only `-d:mockup` includes
`src/browser/exports_mockup.nim`, which includes `src/browser/mockup.nim`. The same define holds
the hooks in `bridge.nim`, and the `mockup` subcommand writes its page to
`build/pga_visualiser_mockup.html`. Verified on 2026-11-14: the page from `web` differs from that of
`c2e80da3` in two line numbers alone. Rejected: a switch read at run time, which ships every option
to every reader.

**The hooks stand in the bridge, and the shared modules hold only the design that is.** A hook takes
the place of one call of the bridge, as the wheel zoom does, or runs beside one, as the pinch hooks
do. `mockup.nim` holds each option once, so the comparison reads whole there. Rejected: options in
`interaction.nim` under the define, which leave a decided rule beside the rules it beat.

**Each scenario builds a scene of its own, which holds only what its case needs.** That is a small
system, what the steps aim at, and a star where an option misreads the scale. Verified by the probe
of #846, on the largest demo: a pointer aimed at random misses a far star at 54 of 117 spots. A
scene of its own gives each run the same case.

**The panel is TypeScript, which `tsc` checks while no comparison is open.** Its four calls are
exports of `src/browser/exports_mockup.nim`, each a forward to a routine of the open comparison.
`declare` derives them into `build/bridge_mockup.d.ts`, which only `tsconfig.mockup.json` reads, so
no script of the page that readers run can call them. Rejected: declarations written by hand in the
panel, which a renamed export passes until the browser fails. The cost is four routines in each
comparison in place of four exports, and a third run of `tsc`, which the doc of `types` times.

`tsc` checks no field of the JSON that each export returns, which the measure declares by hand. The
wording sweep of the page that readers run skips the panel and its measure, outside `src/browser/`.

**The measure is pure functions in a script of its own, which a check feeds plain data alone.**
`src/mockup/measure.ts` holds them under `mockupMeasure`, which the panel calls. Rejected: stand-ins
for the four calls, or a test comparison, which state each reading twice. Verified by the check
`measure`, 2026-11-29: the measure before its fixes fails 4 of its 8 cases. Verified by hand on
`044c5accf`, 2026-11-29: the panel reads as it read before the move.

**A diamond of chevrons marks each pixel to aim at, and growing chevrons mark a drag.** It turns
so a corner faces the drag, and the drag runs on from that corner. A still frame shows what to do,
and the pixel stays clear. Rejected: a ring with a cross, which covered that pixel.

**The panel measures each run against what its steps ask.** Its verdicts and their bounds stand in
`src/mockup/measure.ts`, and README, Comparison mockups, gives them. A zoom reads its share of the
scale asked on a log scale, so a notch in and a notch out weigh alike. A run waits, and says why,
where its reading holds nothing to measure. A set-up error stops the run, an empty one too.

No comparison is open. Each closed comparison stands in the history of `src/browser/mockup.nim`.

## Testing

The suite runs from thin entry points that `koch` runs through testament:

| Entry point | Backend | Capacities | Why |
|-------------|---------|-----------|-----|
| `test_4d.nim` | C | Default | The desktop build, as shipped |
| `test_4d_browser.nim` and its parts | JS | Default, 4 history steps | The browser's backend |
| `test_4d_small.nim` | C | 12 objects, 12-char labels, 4 steps | Boundaries a test reaches |

The `endian` subcommand of `tools/build.nim` runs the C entry point on s390x under QEMU, a
big-endian host, by hand. The JS row is not a formality: a rule reached through two mechanisms is
held together only where both run. It keeps 4 history steps, because the History laws say nothing of
the backend. Measured on Node 22 on 2026-09-24, its run took 48 s against 162 s at the default, and
the orrery still runs. The reduced row makes any constant tuned to the default fail, and `LABEL_MAX`
at 12 is under several labels that the suite constructs. Cases that need C, such as `snprintf`, the
encoders, the arena, and save and load, guard themselves with `when not defined(js)`.

A case that walks every pair of handles at 10,000 objects runs ten minutes without output, so the
suite gathers the joiners once instead. Each JS entry point declares `targets: "js"` and no command
of its own. So `koch test` compiles it with the JS backend and runs the result through node. Its
file, `tests/suites.nim`, imports one module for each suite from `tests/suites/`. Top-level tests
compile into the init function of their module, so one module makes the suite one C function. Cold
on four cores, `gcc` took 122 s on that, and the split `test_4d` compiles in 12.6 s (2026-09-24).

**The JS row runs in five parts beside each other**, which `visualiser.suites` names in the matrix
of each file. `koch test` runs four files at once. The parts take 6 to 39 s on a machine with 4
cores, where one run of all took 108 s (2027-01-01). Two suites on the camera take half of that, so
each has a file. Rejected: a release build for them, which ran no faster.

The parts `shapes`, `scene` and `rest` ran as one file before. That file took 27 s here, and 229
and 364 s in two runs on GitHub. Apart, they take 12 to 15, 74 to 77 and 39 to 44 s there, in two
runs of 2027-01-01. Their sum is 128 to 132 s, so none of them alone was slow. The cause is unknown,
and it grows with what one run holds. Node 20, 22 and 24 run that file alike here, and so does one
core.

**The suites test rules, and a second layer drives events** (Driven checks, Desktop driven checks).
A rule bug earns a suite case, and a wiring bug earns a driven check, at the layer that the bug
lived at. A driven check is evidence only for the page just built, so one command rebuilds before it
drives (Article IX.6). A check that leaves state behind taxes every check after it, and says so.

*Checked.* Verified on the pinned commit through `koch test`: every suite on the C backend, on JS
and at reduced capacities. The JS count is lower because the C-only cases skip themselves. Verified
on the runner as well as locally: the C suites bind zlib for the PNG encoder. Their passing proves
that the runner carries that library. Assumed: nothing about the suite itself.

## Known limitations

- Every result is software-rendered and machine-driven, and the page has run on one Android phone.
- Two crossing plane veils drawn against depth order differ by 5.1 of 255 at most, before rounding.
  It is Olive and Cobalt in blue at `ALPHA_VEIL` 0.16, on any backdrop. Verified by `suites.nim`.
- A camera move is not undoable on its own.
- A cut can hold a comet, and rail ends that recede faster than it flip its head (Outline pulse).
- Neither catalogue is checked against its archive by any tool.
- No drive shows the window with longer words, and its label column is 96 px wide (Wording
  catalogue).
- On the Claude host, the host still reads back a chart canvas of Diagnostics where a drag starts
  on it (Claude host).
- On one Android phone, one frame of 48.0 ms held 12.6 ms of the page outside `build`. What held it
  is open (Diagnostics).
- The conformal metric (`IS_CONFORMAL`) is unfinished in the library, and this build is rigid 4D.
- The pinned library copies a set at each `+` on JS, and its products take only the full
  multivector (Dependencies and vendoring).
- Only the `endian` subcommand runs the suite on a big-endian host, and no runner runs it (Testing).
- Only the `wine` subcommand compares the window for Windows with the page, and no runner runs it
  (Window for Windows).
- A page on WebGL1 without `EXT_frag_depth` keeps linear depth. It keeps the fault of the far
  field with it, and the disc of every plane at the depth of its centre.
- The planet inclinations, ring phases and neighbour planes of the demo are stated simplifications.
- Far from the world origin, storage steps: by 17 to 35 m two million units out, as at HD 222237 b
  of the demo. A stance that history restores, and the aim of several objects, step with it
  (Origins, Classification at any scale).

## Open questions

- Does a long animation frame name a script of the runtime of the host? Unknown (Diagnostics).
- What held the 29.0 ms of script in the frame of 55.9 ms? The reads of the host, the pick and the
  end of a construction can each hold it. Expected, 70%: the reads of the host (Diagnostics).
- What held the rest of the frame of 155.6 ms, which two reads of the host do not explain? Unknown
  (Diagnostics).
- Which row of the page held the 12.6 ms outside `build` in the frame of 48.0 ms? Unknown
  (Diagnostics).
- Why did the runner read blank through `readPixels` and white through the compositor? Neither
  Chromium here reproduces it (Driven checks).
- Does a vendor driver of the desktop read the core prelude? It defines the keywords `attribute` and
  `varying`, and the names `gl_FragColor` and `gl_FragDepthEXT`, as macros. Mesa 25.2.8 reads it,
  and the reference compiler of GLSL accepts all nine shaders (glslang 15.1.0, 2026-12-27).
  Expected, 95%: each vendor driver does too (Shader sources).
- What does a real screen reader say of the window on Windows? Unknown. Expected, 85%: the words
  that Orca says on Linux, and `expanded` too, since the library passes that on to Windows. Narrator
  on one machine settles it (Words said aloud).
- What lowered the share of the loop with a sum, from 82 to 94% on 2026-10-22 to 50 to 77% now?
  Unknown. A cheaper product, from Nim 2.4.4 or the cuts of copies, can explain it (PGA share).

[replications]: https://gitlab.com/mraxilus/replications
