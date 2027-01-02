# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-09-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Pruned  | f07b7566aac6619f19090f8341936158bf0e9800 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: built from three sources.

- The workbook of the Architect, `ontology.partnerwork`, as a PDF that the Architect gave on
  2026-12-26. `src/dance_ontology/workbook.nim` holds it as data. The PDF names none of its tables,
  so this record calls them the vocabulary, the states, the transitions and the rotations.
- The 41 rules that the Architect gave the drawing, in the words of the project, in
  `design/README.md`.
- For the body simulation, the ANSUR II medians with the AAOS and NASA-STD-3000 joint ranges, in
  `simulation/rig.nim`.

There is no vendored source.

The Architect says that the workbook may hold slips, and that its idea and its form are what count.
So the audit names each slip, and nothing here follows a row that the notes of the workbook
contradict.

## Data that a number may rest on

**No number in the code rests on data whose terms forbid to sell with it.** The Architect set that
on 2027-01-02, since the app can be sold one day. So each number comes from free data, from a
clinic, or from a choice that gives its reason. Three numbers still rest on CMU, whose terms nobody
read at their source. Reading alone holds this.

| Data | Terms | Use here |
| --- | --- | --- |
| Harmony4D, couples who dance ballroom | MIT, read at its source | sets numbers, and measures |
| CMU, one couple who dances salsa | unconfirmed | sets three numbers, and measures |
| CoMPAS3D, nine couples who dance salsa | CC BY-NC 4.0, read on its card | measures alone |

- **A figure of this record that names CoMPAS3D says how a rule fares on dancers.** It sets no
  number, and so nothing that ships holds anything of that data.
- Unresolved: the terms of the CMU database. One copy quotes them as free for "commercial projects"
  too (Comfort and pain), and other pages disagree. The site itself did not answer on 2027-01-02.
- Cost: the free couples dance no salsa. So the own recordings of the Architect take their place,
  once they stand (#1904).

The table gives what each number that dancers could have set rests on. Probes outside the tree
measured the figures of Harmony4D on 2027-01-02.

| Number | Value | What it rests on |
| --- | --- | --- |
| `limits.BEHIND_LOW` | 60 | AAOS, 60 degrees of extension, in [Table 2 of a study][extension] |
| `limits.BEHIND_LEVEL` | 45 | clinical horizontal abduction, 40 to 45, recalled |
| `holds.HOLDS` | each as common | a choice: shares that were counted gained nothing |
| `holds.CHANGES` | 0.4 a second | a choice: one change for each basic step |
| `attitudes.LAG` | 1 s | 12 forearms of Harmony4D |
| `attitudes.WANDER` | 0.1 | the same forearms, which fare alike from 0.03 to 2 |
| `attitudes.WINDOW` | 20 s | the same forearms, which fare alike from 10 to 40 |
| `poses.SPREAD_BALANCE` | 0.05 m | 13 dances of Harmony4D |
| `poses.WEIGHT_BALANCE` | 0.3 | 27 views of them: settled 5.3 cm off the feet, measured 5.9 |
| `ask.APART_EASE` | 0.62 m | 13 dances of Harmony4D, whose median is 0.66 m |
| `ask.CARRY_DANCE` | bent square | a choice, near 2,155 free arms of Harmony4D |
| `states.isBehindHead` | beside the head | 36 of 37 such hands of Harmony4D |
| `dance.SPEED_MOST` | 13 m/s | CMU, whose fastest arm goes 12.3 m/s |
| `THROW_MOST`, in the tests | 189 m/s² | CMU |
| `FLICK_MOST`, in the tests | 0.94 | CMU |

- Unresolved: the last three, which bound how fast an arm goes. The bodies of Harmony4D were
  measured ten times a second, and that is too seldom for it. A band reads its arm far more often,
  so own recordings can set all three.

[extension]: https://doi.org/10.1186/1758-2555-4-32

## Language

**Every term is agreed with the Architect before it is written.** Each concept is set out with
candidate names and their costs, and only the selected name is written. The audit checks the shape
of the glossary and never its words, so this holds by the reading of the Architect alone.

**The simulation is isolated in code, and not in concepts.** It reuses agreed words wherever one
fits, and coins its own only where none does. Its own words have entries too, such as rig, pose,
discomfort, block, band, sweep, walk, path, style and verdict. What keeps it a witness is that it
imports nothing from `src/` and is told no answer. It is not that it speaks another language.

Care is needed only where the simulation *measures* what the ontology *asserts*. There the
translation stays visible, in one module that is named for it (`simulation/words.nim`), because an
assumed identity would be an echo.

**`wind` is `twist`, and the workbench still says `wind`.** `GLOSSARY.md` lists `wind` under the
_Avoid_ line of Twist. The workbench uses it in about fourteen identifiers for the quantity that the
model calls twist. The Architect confirmed on 2026-09-07 that the two are one. No page says it in
that sense, and the build's own notes still do. The rename comes after the review of the frame
states, so that captions do not move while they are ruled on.

A unit differs where the word does not. The model counts twist in half turns (`HalfTurns`), this
glossary says quarter turns, and the workbench counts turns as a real number. This glossary holds
the quarter turns and the real number as one concept at two grains. So which unit the model keeps is
the second thing that pass settles.

Held back by decision, and not by omission: the ledger waits on the reconciliation of the drawing
rules.

**`GLOSSARY.md` holds the vocabulary as the Architect ruled it.** A contradiction is a word that
meets an agreed entry, or that carries more than one meaning. The rulings of each contradiction, of
2026-10-04, are word for word in [the comment on #226][rulings]. By them, sweep, rest and verdict
each have an entry, with the other words that they ruled on.

[rulings]: https://github.com/mraxilus/delegations/issues/226#issuecomment-5982118469

Stance, moment and room are the method of the simulation rather than dance, and earn no entry.
Neither does the `(led)` mark of the simulation, nor its point where the hands meet, because `Grip`
names the manner of holding instead. The code calls that point the join, and the joint that holds
it the tie (`TIE`), as ruling 7 of #226 asks. So Grip keeps its sense in the code too. The
simulation models every grip from the palm grip to the finger grip (Body rig).

**`Block` describes the code.** The term says that a turn stops where a body or a twist blocks it,
where "no small move holds, and no reachable pose does". In the engine a small move is the engine
carrying the arms on for one moment, and what stops it is one named thing. That thing is decided
once, in `rigid.stoppedBy` or for a free arm in `rigid.stoppedFree`, and read by every sweep, still
and page alike (Article II.1). Verified
by `test_rigid.nim`: the turn that a couple are said to reach is the turn that some distance
carries. Every walk that stops names what stopped it, as kept and as walked again live.

`seen.still` marks a still that holds at no distance and in no plan as stopped, and names no stop.
The rig viewer then says that no pose holds at any distance (`design/rig.nim`). No law stands such a
still, because every still card holds a pose. The law that every card is modelled
(`suites/test_asks.nim`) leaves out eight moving cards. The edge of the shoulder refuses six
(Planned turn), and the swan as drawn refuses two (Planned swan). No still is among them.

The agreed words disagree with the code in the places below, recorded rather than acted on. From the
hand-to-hand half:

- `frame.position` means the opposite of `Frame position`. It strips `over` and returns the frame
  hold said aloud.
- `Frame` holds the frame hold and one part of the frame position, which arm is over.
  `rotation.StateFrame` holds the rest of the frame state beside it.
- `isFacing` returns the parity of twist, where facing has sixteen values, as `Facing` holds them.
- Twist is counted in quarters, where `HalfTurns` is half turns.
- `Compound` is `Compound move`.
- `transition.route` returns a transition, which the avoid line of Transition never calls a route.
- The `wind` of the drawing chain is `Twist`.

From the simulation:

- `Body.One` and `.Two` are Lead and Follow.
- `Aspect.Fore` and `.Aft` are Wrap and Lock.
- `Link` is `Connection`, a word that already sits on its avoid line.
- `Twist` and `Chain` each name something in the simulation that is unrelated to the agreed term of
  the same spelling.

`Band` has an entry of its own, as the height range where the simulation holds a level. Its members
are `Torso`, `Neck` and `Crown`, and the pages and this record say low, high and above. Verified by
a search of the text of every built page on 2026-10-04. There, torso and neck name only parts of a
body, or quote the sheet.

**No string that writes a recorded sweep names a dancer with a gendered word.**
`simulation/verdicts.md` heads the arms of its tables by the lead and the follow, and its own verb
writes it. Verified by `suites/test_glossary.nim`, which reads each string literal of the `.nim`
files under `simulation`, `design`, `app` and `src`. It does not read the report. Verified by hand
with GNU grep 3.11, 2026-10-04: the report holds no word that the glossary rejects for a dancer.

**One translation table, which the report and the laws read.** `simulation/words.nim` holds the
table (Article II.1). Rejected: a copy for each reader, which keeps the translation visible in each,
but drifts until one pose has two answers.

**Each table of words that an enum indexes is an array over that enum** (`LUT_WORD_BY_BAND`,
`LUT_WORD_BY_ASPECT`). So a member of `Band` or `Aspect` without a word fails at build time, and
not at the run that reads its word. Verified 2026-12-11 by a probe outside the tree, with Nim
2.4.0. Its table of four bands names three words, and fails to compile with a type mismatch.

**The report names each rung with the word of the glossary.** Verified by
`suites/test_glossary.nim`, which reads the rungs back out of `simulation/verdicts.md` (Article
IX.5).

That law reads the words of the report, and never its numbers. Nothing in the audit runs the
sweeps again, and the numbers come from readings kept in `simulation/verdicts.json` (Kept answers).
So the report can hold a figure that the physics no longer gives, and only a delegate who runs the
verb will see it.

**The table that the report prints names every phrase that `said` can return.** The report opens
with the translation, so a reader knows what each phrase means. The table is written by hand, and it
is a derived view of `said` (Article I.4). Verified by `suites/test_words.nim`: it walks every
phrase, strikes out each term that the table names, and refuses any residue.

**`open` is what one arm is, and the middle of the chain is a neutral twist.** The word named two
things. One is the middle of the chain, where the pair carries no twist. The other is an arm that
lies on neither face of its own body. Article VI.8 asks for one meaning for each word. The
Architect ruled that `open` keeps the arm, and named the middle of the chain **Neutral**.

Rejected: one concept for both meanings, on the grounds that an open twist means both arms are open.
The sweeps measured below refuse it in both directions.

**Measured** over all 1,469 moments of the twelve low and high sweeps of six frame holds kept at
`d41e790a`, with Python 3.11 on 2026-10-09. The six `above` sweeps are left out, because `said`
answers with the level there. 211 moments have every held arm saying `open`, and 202 of them stand
at a turn that is not nought. `R-r` low reads open out to +0.48 turns, and `L-l` low out to -0.48.
At nought turns, three of the twelve sweeps carry arms that are not open. `R-r` high reads
`wrap high (led)`, and the same-name pair reads `lock` on the arms of the Follow.

A pair holds four arms, and they disagree, which is what breaks the equivalence rather than a
threshold set a little wrong. The same-name pair rests Face-to-back, so the Lead reaches forward
while the Follow reaches behind their own back. One moment of it reads `open`, `lock low (led)`,
`open`, `lock low (led)`.

`neutral` is half of the agreed term, so the avoid line of Open does not hold it. Verified by
`suites/test_glossary.nim`, which reads the ruling from `GLOSSARY.md` rather than restating it. The
old name fails both of its laws. The step says a word the glossary rejects, and it carries no word
the glossary agrees.

Issue #235 holds a table, sweep by sweep, of where every arm reads open on 2026-09-23. Nine of its
twelve rows do not match the twelve low and high sweeps kept at `e1dfe667`.

**An avoid line cannot be held by matching the word.** The glossary rejects `wind` for the quantity
that Twist names. The pages also use `wind` as a verb, where the arms wind, and that use is right.
A check that matched the word would refuse both, so the avoid line of Twist holds by reading alone.
The avoid lines of the chain and of the two dancers hold by law, because every word on them is
wrong in every use.

## Facings

**The model names all sixteen facings, from the side each dancer turns to the other.**
`rotation.Facing` holds sixteen states, and `facing` reads one off where each dancer sees the
other: ahead, right, behind or left. That is the side each turns to the other: face, starboard,
back or port. A name gives the side of the Lead, then the side of the Follow. So a quarter turn by
the Follow to their right is `Face-to-port`. The Architect ruled so (#289).

**Port and starboard name the sides of a body, so a facing never reads as a hold.** Left and right
name hands, as in the hold `Right-to-left`. Side by side, with the Follow at the right of the Lead,
would take that name too, so it is `Starboard-to-port`. Rejected: Pillion and Sidecar kept as
names for groups of states. A group word alone does not say which state, and the glossary gives
each state one name.

**A facing needs the turn of each dancer, and not twist alone.** A dancer who turns on the spot
changes what they see, and nothing that the other sees. Twist is the Follow's turn less the Lead's,
so it is the same for Face-to-face and Back-to-back. That is why a facing takes four bits.

Verified by `suites/test_rotation.nim`, suite "Internal: Facings". The law writes out the table
of #289, and holds each state to the name in it. Each name gives the side of the Lead, then the
side of the Follow, in the words of the glossary. Each law failed on a break made on purpose. The
breaks swapped starboard and port, named the Follow first, and set the side of the Follow in
capitals. One more listed the sides of the glossary in another order.

**The drawings name a facing by reading the pose back through the model.** `facingDrawn` in
`parts.nim` reads a drawn pose back as a facing, from where each dancer sees the other.
`turnedFacing` names the facing that a turn on the spot of each dancer draws from Face-to-face. The
Reference says through it which facing each standard diagram draws.

Verified by `suites/test_marks.nim`, suite "Internal: The sixteen facings, drawn". Its law holds
`turnedFacing` over all sixteen facings. Its domain is `ORIENTATIONS`, which finds in the model
the turns on the spot that reach each facing from Face-to-face.

**The rests and the chain name their facing.** A hold rests where its two connections run parallel
and cross nothing (rule 31). `parts.facingRest` names that facing, read off the pose through the
model: Face-to-face for hand to hand, and Face-to-back for the crossed pair. `parts.facingAt` names
the facing of each step of the chain in the same way. The Reference takes each name from there,
and the rig viewer reads its headings from the Reference.

**The simulation reads its own facing, and `simulation/words.nim` names it.** The simulation imports
nothing from the model, so it cannot be told a facing. `body.quartersTo` reads where each body sees
the other, in quarter turns clockwise from its own front. `words.LUT_FACING_BY_QUARTERS` names each
of the sixteen states from its own words for the four sides. The report names each rest and each
rung of the chain through that table, and prints the table with the rest of the translation.

Each table of words takes the enum that it names as its index, and each other word is one constant
of `words`. The report reads each word of its table from there.

**The simulation rests a couple at two of the sixteen.** It stands them Face-to-face, or with the
follow turned half, which is Face-to-back. Where the hands rest is keyed to twist alone (`up`), and
twist does not tell Back-to-back from Face-to-face. So each card that the simulation is asked
carries its rest as an `asks.Rest`, which holds those two alone. `asks.toRest` refuses every other
facing, and no card asks one. Where the hands rest when a dancer turns a side to the other is not
ruled.

Verified by `suites/test_words.nim`. In each of the sixteen states on a quarter, the name the
simulation gives is the name the model gives. Verified by `suites/test_asks.nim`: each chain rests
where rule 31 says, and the simulation stands each card at the rest that the card names. Verified by
`suites/test_glossary.nim`: each rung of the report stands at the facing that the model gives its
turn. Verified by `suites/test_marks.nim`: the Reference prints the names that the model gives.

**No page and no report names a facing by a name that the glossary replaced.** The entry for Facing
rejects Pillion and Sidecar. `suites/test_glossary.nim` reads the whole report and the shell of the
Explorer for each capitalised word that the entry rejects. It reads every string literal of
`design`, `app`, `simulation` and `src` for them too. The lower-case words of the entry, such as
`front`, are left out, because a page says them in their own sense. The law failed when the label
of one hold said `Pillion`, and when the entry dropped the names.

## Model

**One state and one relation, and everything else derived.** A `Frame` is what each hand of the lead
holds, and how the arms lie where they overlap. A move exists between two frames exactly when their
difference is one connection: `collect` adds it, and `drop` removes it. The two compound moves,
`place` and `cut`, are the pairs of moves that the vocabulary marks with an asterisk. Names,
keys, transitions and reflection are all read off the frame (`frame.nim`, `transition.nim`).

Rejected: to name frames for what a dance calls them, which puts the hand-to-hand frame and the
empty frame under one word (`open`). The empty frame is `free`. Cost: a hand that rests on a body
has no frame here, and waits on a vocabulary for places on the body. The workbook gives `closed` and
`half-closed` as variants of two holds, and says nothing of a body.

Verified by `suites/test_frame.nim` and `suites/test_transition.nim` over every pair of the eight
frames, which is 64 pairs, exhaustive. They cover validity, naming round trips, reversibility,
mirror symmetry, one law for each move, and full connectivity.

**The workbook is data, audited, and never trusted.** `workbook.nim` holds its seven holds and the
16 cells of its transitions as constants. `workbook-states.json` holds the 265 rows of its states,
and the 23 that the Architect ticked. The audit derives findings by kind, from the model and from
the notes of the workbook. Each law stands in `suites/test_workbook.nim`.

**The 16 cells are every move that the model has, and each names the right one.** Nothing is missing
and nothing is spare. The four hand-offs that the vocabulary stars as `place` have no cell.

**A state is named by its arms, as `L-Lock-Low–to–l and R–to–r`.** A capital names an arm of the
lead. A modifier and its height follow the arm that has one, and an open arm shows nothing. So the
list of states has no column for three things, and no row of it can show them:

- the height of a connection whose arms are both open. The level `above` stands in the vocabulary
  alone
- the facing, and the turns of a chain held above
- a hand that rests on a body

The rotations have columns for the height of each connection and for the turns. Two of their cells
are filled, for `Left to left` held low (`rotation.nim`).

**The 23 ticks follow a rule.** They stand on each hold with no modifier, and on each row of
`Left to left` and of `Right to right` with one modifier.

**The rows of two connections break the second note of the workbook in 128 places.** The note allows
one modifier for each dancer. The rows allow one for each connection.

| Kind | Rows | Example |
| --- | --- | --- |
| Two modifiers on one dancer, against the note | 64 | `L-Lock-Low–to–l and R-Lock-Low–to–r` |
| Allowed by the note, with no row | 64 | `L-Lock-Low–to–l-lock-low and R–to–r` |
| Repeated: each plain pair stands twice | 2 | `L–to–l and R–to–r` |

The rule of the note gives 263 states, and the sheet has 263 distinct ones too, since the two slips
are of one size. Each pair of connections has 82 rows, which is 9 times 9 and one more. So a
generator most likely wrote each plain pair again beside the one that the Architect had ticked. That
is inferred, and only the history of the workbook can show it.

**A joined hand is at one height, so 32 rows ask what no couple can hold.** They give one connection
a low modifier at one end and a high one at the other, as `L-Lock-Low–to–l-lock-high`. Half of the
64 missing states do so too. Without them, the note gives 199 states. None of the 23 ticked rows is
one of these, and none breaks the note.

**One hold of the workbook is two frames here.** A note of the workbook leans to one state for
`Left-to-left and Right-to-right`, whichever arm lies over the other, and leaves the question open.
Its rotations still list the two apart, as `Left-to-left over Right-to-right` and the other way. The
model keeps two, since one `cut` joins them. Whether they merge is an open question.

**Rotation is provisional and off the page.** `rotation.nim` holds twist, the three arm heights, the
two blocks, and the modifier that ends a wound arm, a wrap or a lock. It also holds the measured
fact that a low wrap holds half a turn, where everything else holds a whole one. `axle.nim` draws
its frame states as one line, placed by the twist itself.

No page draws the axle, and only `suites/test_axle.nim` calls `renderAxle`. Cost: the module and its
suite compile and run with each build of the suites. A change to the names or the drawing that it
reads must keep it whole, though nobody reads what it draws.

**The model and the drawing hold one `Dancer`, one `Level` and one `Modifier`.** `rotation.nim`
defines them and their words, and `draw/terms.nim` imports and re-exports them (Article II.9).
Rejected: a copy of each in the drawing, which must be kept in step by hand. Cost: the drawing, and
so the script of the Explorer, compiles `rotation.nim` to read three enums. What that costs in
bytes of `app.js` is unmeasured, since no kept check builds the drawing with a copy of each.

**Above, the rules give the turn, and the model follows them (rules 16, 17, 28, 30 and 31).** A
single hand held above turns without end. Its hand turns in the grip and stores nothing, so the
model keeps its orientation alone: rest, or a half turn from it. A pair held above stands on its
chain of seven frame states, from swan to swan, counted from the neutral of its hold. Face-to-face,
the same-name pair crosses once, so each of its two frames stands at a cross. A whole turn passes
it from one cross to the other, through neutral, with no cut.

Each arrangement has one frame state and one key (`canonical`). The neutral of the same-name pair
is written from left over right, the side on which the Reference names it. Low and high keep the
counts of their blocks, measured low and assumed high (`CAPACITY_ARM`). D3 of issue 796 asks how
far they turn.
Verified by `suites/test_rotation.nim`, suite "Internal: Above", and by `suites/test_axle.nim`.

The views do not show it. 141 frame states render as 17 distinct pictures, because level, contact
and twist beyond its parity have no marks, but for one frame. `Left-to-right and Right-to-left`
draws half a turn of twist one way apart from half a turn the other way. Measured on 2026-11-03,
with `renderFrame` over `statesFrame()`. An Explorer whose picture cannot tell two
states apart cannot check them. The capacity constants are witnessed by the simulation
(`simulation/verdicts.md`), which is evidence, and not authority.

## Drawing chain

**One drawing chain serves the Explorer and the workbench, so they cannot drift.**
`draw/` builds the picture of a frame from the couple seen from above. There are two plain circles
with a chevron for facing, and the lead is at the bottom facing up.

Squares stand for the hands of the lead, and circles for the hands of the follow. Each one takes the
hue of its side and the shade of its owner: deep for the lead, and plain for the follow. So shape
and colour say whose hand it is at any size, and no caption is needed.

A connection meets at its middle in the inks of both hands. It goes **round** a body and never
through one. It is a taut string that hugs the rim only where the straight way would cross a body.
Only `above` never hugs a rim, because it is over the head. It runs straight, unless the pair winds
it (`route.wound`) or it bends past a mark (`route.reachCleared`).

The way round of a move is settled once for the whole move (`wayRoundMove`). No two animated frames
can then disagree about which side of a body the line passes. Rejected: per-frame routing with a
side bias and hysteresis. It drew lines that swept straight through a body, in the blend of the
browser between two frames.

Level is a fill on both ends: hollow unsaid, solid low, dotted high, and hatched above. A hand that
has left its default leaves a grey ghost. The lead always faces up, because poses live in world
coordinates and are drawn through `canonicalise`, so every equal configuration is one picture.

Cost: the picture of every frame is built at compile time. The browser then ships finished markup
and none of the routing, at the price of compile time. Verified by `suites/test_diagram.nim`, where
every picture says what its frame is, at any size. Verified by the gates of the workbench
(`design/checks.nim`), which assert on the Reference.

**Rule 24 is measured along the reach, and not only at its sharpest corner.** A settled reach picks
its way past the marks it must not touch. It weighs three candidates on length and turns together
(`costReading`): the taut string, and a bow over each side. `crestReach` measures rule 24 along the
reach. A reach that leaves its chord must crest away from both hands.

Rejected: the taut string taken unweighed where it turns little. It hugs a mark near a hand, so it
bends only at its far end. **Measured** on B04 and B23 of the Reference, 2026-10-08: that hug
crests 0.88 along its chord, with 6.5 degrees at one corner. The bow crests at 0.59 on both, with
0.6 degrees. Other bending reaches crest between 0.40 and 0.60. Rejected: to tune a clearance to
move the hug, which leaves the rule measuring half of itself.

Cost: three relaxations of the string for each settled reach, where one sometimes did, which
takes the mark suite from 20.9 to 23.3 seconds. The bow beats the hug on those two by a hundredth
of a unit of line, so the preference is real but thin. It is the snapshots of the Reference that
keep a flip from passing unseen.

**The chain is walked, and not jumped, so what lies between two frame states is seen.** Past a
whole turn the pair stops sharing its swing evenly. One connection gives its bend up and runs
straight, while the other snakes round it (rule 31).

Rejected: a fast start. It does not bring the third crossing on sooner. It shrinks the straight
connection to a stub for most of the walk, so the swan does not open out of the diamond.

The hand-over is slow at the start and quick at the end. The connection then keeps its bend nearly
all the way, and gives it up at the last. The hand-over is nothing at a whole turn and everything at
a turn and a half. That is exactly where the frame states of the chain sit, so no still depends on
it. Verified by the snapshots of the Reference, which hold every ruled card to what it was drawn as
(`design/reference_page.nim`). `suites/test_marks.nim` builds that page, so the snapshots run with
the suite.

The ease of the hand-over is 7.0 (`EASE_SWAN`). A softer ease lets one arm lie flat over the other
near 1.3 turns. Measured over the stretch at two-hundredths of a turn, the connections cross at
least twice everywhere. A check walks that stretch and holds it.

**A break never leaves a sliver, because a sliver draws a dot, and a dot says the opposite of a
break.** A round cap draws a piece of no length as a disc as wide as the line. At a hand, the dot
reads as a detached connection. Inside a break, it reads as two connections that pass through each
other.

Three places can leave such a piece. One is a crossing near the end of a reach. One is a seam
between two shades of a reach, or between two breaks. The last is the tail of the smoothed curve.
The dash pattern is measured along the polyline and spent along that curve, which is about half a
per cent longer.

`RUN_SEEN` names the least piece that reads as a line. `gapFor` narrows a break rather than drops
it, and keeps that much line at each hand. It gives up only where the gap would be narrower than the
line it hides. The dash pattern gives any shorter piece at a seam to the break, and runs it a stroke
past the end of the polyline.

Rejected: to widen the suppression threshold. That draws more crossings with no break at all, which
is the opposite of what rule 14 asks. Verified by `suites/test_marks.nim`, which drives the build.
Every piece that a break leaves is nothing at all, or at least `RUN_SEEN`, over every frame of every
edge of every manner.

Cost: a break near a hand is shorter than a break in the middle.

**The third crossing arrives once, and the snake pulls in before it opens.** From a whole turn to a
turn and a half the pair gains one crossing. So the picture reads two crossings and then three, and
changes once. A crossing that dives under a hand mark can take no break, so the count falls there.

The two connections do two different things past a whole turn, so they take two shapes rather than
one shared between them. The straight one **hinges**: it gives up its bend late and then all at once
(`EASE_SWAN`). The snake **pulls in** against it while the pair tightens (`PULL_SWAN`,
`EASE_SWAN_PULL`), and only then **opens out** into loops that go round it (`SWING_SWAN`,
`EASE_SWAN_OPEN`).

That order is what does the work. The snake is at its tightest, 0.82 of the swing of one connection,
at 1.42 turns, and opens after. **Measured** every hundredth of a turn with `parts.pairAt` and
`route.crossings`, 2026-10-08: the third crossing arrives at 1.24 turns. There it is 7.74 from the
centre of the nearest hand, against a trim of 7.7. It moves away, then comes back to 12.6 from the
centre of a hand at 1.43, while the snake is still at 0.82. A snake that opens early drives it under
the mark.

Rejected: one width for the whole stretch, which is what a single `SWING_SWAN` is. The widest such
swan that keeps the count monotonic bows 14.1, against the 22 that the Architect had. In that shape,
width and crossing placement are one number.

Cost: the snake gains 0.26 of its swing (`shareWind`) over the last hundredth of a turn. Verified
by `suites/test_route.nim`, suite "Internal: Hand-over to swan". On the page that is about 5.2 of
line, a figure that no run keeps, so it is unmeasured. Looked at frame by frame, 1.43 to 1.50, it
reads as loops opening rather than as a jump. That was verified by looking, 2026-09-08, and not by
test.

Verified by `suites/test_marks.nim`, which drives the build. A gate walks the stretch every
hundredth of a turn, and fails if the count ever falls, or rises other than once. Two more hold the
snake to drawing in before it opens. The swan bows 22 round its straight connection.

**The two connections keep clear of each other where they run alongside.** Where their middles come
closer than the line width, 3.4, the ink merges. One connection then seems to run into the other,
and not across it. The pinch keeps growing past a whole turn (`NIP_WIND_MORE`). Rejected: a cap on
the pinch at one turn, which draws the winding as stopped. The snake pulls in toward `PULL_SWAN`
0.65, and reaches 0.82 at 1.42 turns, before it opens to `SWING_SWAN` 1.50.

**Measured** over the stretch every hundredth of a turn: at 1.37 the middles keep 6.51 apart. The
tightest gap where they do not cross is 4.81. The shallowest crossing is 28.9°, which is well clear
of `GRAZING`. Below `GRAZING` a break cannot cover what it hides. Verified by looking at 1.35, 1.37
and 1.39, 2026-09-08.

**No gate holds this**, and that is a gap rather than an oversight. Every measure of it that runs
over the whole stretch is dominated by two other effects. Those are the width of a break at its own
edge, and the arrival window below. So no threshold separates the drawing once fixed from the faulty
one with any margin. It is stated here so that a later pass knows it is unfenced.

**Amplitude moves a crossing, though a short argument says it cannot.** The argument is that both
connections carry the same sine about the axis of the pair, with opposite sign. So they meet only
where the sine vanishes and the size cancels. It compares the two reaches **at the same point along
each**, which is only their crossing condition where they share a chord.

They do not share one. The two hands of the follow sit up to 40 units apart *along* the axis of the
pair, the full width of the body. That holds wherever the follow has turned off a half turn, so the
two chords differ everywhere between the frame states of the chain.

**Measured**: hold both connections at one common share, and sweep it from 0.5 to 2.0. The count at
1.20 turns moves through 0, 2, 3 and 1. The argument earns its line, because anyone who derives it
again reaches the same wrong place.

**The map and the spokes are the same picture at two distances.** `map.nim` draws the whole ontology
with every line laid down before any word. Names are cut into the line with round caps, and never
painted over. A hole in a line means that a connection passes underneath. The order of the Hasse
diagram and the centre of each frame are laid out once, at compile time (`ORDER_HASSE`,
`LUT_CENTRE_BY_FRAME`). So the matrix and the map read the same way, and no call lays the map out
again.

`spokes.nim` draws only the frame held and every way out of it. `motion.nim` says when each drawing
moves and for how long, so the page waits on the schedule of the drawing itself. Verified by
`test_map.nim` and `test_spokes.nim`. The window that a move ends in is the window that the frame is
given when still. Where it leaves the frame standing is the place that the frame is given when
still. That is what makes the swap of one drawing for the next invisible.

## Explorer

**Three views, in the order that a reader wants them.** Atlas is every frame, drawn and counted, and
the page opens there. Dance is the state machine from `free`. Matrix is every move at once, drawn
rather than tabulated. Both axes carry the pictures of the frames at one size, and a matrix cell is
the same mark that the map uses. Only what the ontology derives can be clicked, and a compound move
dances both its moves in turn.

The close drawing hands its geometry to the style sheet as bare numbers, and takes back one unit.
The style sheet registers those numbers with `@property`, and works the unit out from the width, so
a recentre animates the scale. The unit stops shrinking when names reach 8 px, and the drawing
scrolls instead. `--wide` is the width at which the map is worth opening on. It is written once in
the style sheet, and read by the script.

Keyboard: every control is reachable, focus returns after each move, and a live region outside the
rewritten region announces what was danced. The mark lands in the same place either side of the
swap, to 0.01 px. Verified by hand in Chromium 159, 2026-12-25, on the built page at 390, 600 and
1200 px, by the keys Tab and Enter alone. Whoever next touches the shell drives it again, and writes
the browser and the date down.

**After a move, the focus stands on the frame, since the control that was pressed is gone.** A
redraw finds a reader who stands there, and puts the focus back with no scroll (`holding`,
`focusInPlace`). Without that, the second half of a compound move leaves the focus on the body, and
the next key does nothing. Verified by `tools/drive/focus.ts`, which `drive` runs with real keys. It
takes single and compound moves, under each drawing, with motion and with it reduced. A reader with
a mouse sees no ring and no scroll, by a probe outside the tree at 390 and 1200 px, the same day.

**A choice in the middle of a move is danced, and nothing that the reader did not choose.** Each
control acts from the frame that it shows. Until the move lands, the lists show the frame that the
couple leave. So a choice there takes the place of the move in flight (`danceTo`). The wide drawing
marks the frame that they go to as soon as they leave. So a node pressed there waits for that move
(`danceNode`, `FRAMES_QUEUED`), in place of whatever waited.

The first half of a compound move, chosen by name, is no change of mind. `undo` takes back the move
in flight alone. A new size of the window lets that move go on.

`undo` and `reset` are idle while nothing was danced, and live from the moment that the first move
leaves. An idle one looks dim and does nothing. It carries `aria-disabled` and not `disabled`, by
which a browser would drop the focus of the reader who just pressed it. Verified by
`tools/drive/focus.ts`, which presses each one by a real key before a move and after it. A script
starts the move, and draws the page again while the move leaves.

Verified by `tools/drive/choices.ts`, which `drive` runs over each move from each frame, and each
control in its middle. Its timers run at once, in their own order. Cost: 19 s of `drive`.

It failed on each of three faults put in on purpose, 2026-12-26. In one, timers outlived `undo`. In
one, they outlived a change of the system to reduced motion. In one, a second half was lost where
its first half was asked for twice.

**What never changes is drawn once, at compile time (Article VII.3).** The arms, the key and the
matrix are markup constants of `app/app.nim` (`MARKUP_ARMS`, `MARKUP_KEY`, `MARKUP_MATRIX`), so no
click builds them again. Cost: the three add 37,563 bytes to `app.js`, against a copy of
`app/app.nim` that builds them at each render. Measured on 2026-12-11, with Nim 2.4.0 and
`-d:release`.

Built either way, the script writes the same markup. Measured on 2026-12-11 in Node 22.23.5, on
those two scripts, with a stub of the document. The probe read the Atlas, Dance and Matrix views. It
also read 24 renders: each of eight frames started, then shown under each drawing. Neither the probe
nor the copy is kept.

**A span of time on the page is `Milliseconds` (Article IV.2).** `motion.nim` defines it as a
`distinct int`, and each span of `motion` and `spokes` takes it through the literal `'ms`. The
library grants it `+` and `$`, which the library and the page use, and the doc of each gives its
reason. The page converts a span to `int` only for `setTimeout`, at its three calls in
`app/app.nim`. Without either operation, `nim check` of `app/app.nim` fails, as a run by hand
showed with Nim 2.4.0 at `917554d46`, on 2026-12-11. `suites/test_spokes.nim` holds that a plain
integer is refused for a span.

`suites/test_spokes.nim` borrows `<`, `<=` and `==` for itself, since only its laws order and
compare spans. A helper that the library does not need stays in its suite (Article IX.11).

The shell is the committed file `pages/app/index.html`, copied out by `tools/pages`. The bundle
(`tools/bundle.nim`) folds `app.js` into it as one self-contained file for publishing. It takes
its title from `tools/title.nim`.

**The published page is titled by its whole path** (Pages and build), which the shell lacks. So a
page that somebody serves from their own machine keeps its plain name, and stands alone.

## Costs of the Explorer

**A part at the foot of the Explorer shows what each act costs, and measures only while open.**
`contributor/common/tallier` times the stages that `app/app.nim` names, and `app/costs.nim` writes
them as two tables. The first table has a row for each act of the reader. The second has one for
each stage inside an act. A last line gives the frames of the moves that played.

- **Shut, the tally is stopped.** The page then asks for no frame, and writes no figure. Verified by
  `tools/drive/costs.ts`, which `drive` runs on the built page, with real clicks at the width of a
  phone. It reads the shut part once the last timer of a move ran, since the page writes its figures
  there. It failed on each of six faults put in on purpose, 2026-12-25. One of them asked for a
  frame at that last timer.
- **Figures are written once a move ended and the page was painted.** So the part never slows a
  frame that it tells of. An act in the middle of a move, as a change of view, waits for that end
  too. A part opened while a move plays joins it, and shows it at its end.
- **The last line reads the newest 480 frames of moves** (`costs.FRAMES_KEPT`), and says how many
  it reads. Cost: a slow frame leaves the line after some 8 s of moves.
- **Median and slowest time read the newest 512 acts** (`costs.ACTS_KEPT`), and the column of runs
  counts every act.
- **An act that draws nothing is no act.** The second half of a compound move draws no start where
  the reader left the view of the dance. With reduced motion, the page tells a compound move as one
  change, so it draws it once and counts one landing.
- **Counts of copies stay off.** A small copy takes about three times as long while tallier counts
  it. Cost: the part names a slow stage, and never the copies behind it.
- Rejected: a build flag that leaves the stages out (STYLE.md §3), and a verb that prints the
  figures. A verb measures this machine alone, and the phone of a reader is slower.
- Cost: the part holds 3.0 MB from its first opening on, and shutting it frees none. That is the
  growth of the heap after a collection, in three runs of Chromium 159, 2026-12-25. The 512 acts
  take about 1.4 MB of it, and the 480 frames about 1.3 MB, reckoned from their cells.
- Cost: `app.js` grew from 381,061 to 632,888 bytes, and the published file by 4%, to 6.3 MB. Its
  font faces are most of that file. The cost of the stopped stages is unmeasured.

**The page shows and says what it did before the part came.** The markup and the spoken line were
the same in 893 states, with motion and with reduced motion. That walk took each frame, each move
and compound move from it, under each drawing, and each view and filter. The focus differs only
where the page lost it before (Explorer). Verified by a probe outside the tree on a simulated clock,
Chromium 159, 2026-12-25.

**The browser takes most of the time of an act.** Medians on the map, at 1280 px, as this part gave
them on the built page. Chromium 159 ran without a screen, on four cores of a 2.1 GHz Xeon, on
2026-12-25. The last column slows the processor to a quarter, which stands for a phone. No phone was
measured.

| Act | Runs | Time | At a quarter of the speed |
| --- | ---: | ---: | ---: |
| Open a view | 12 | 4.0 ms | 18.7 ms |
| Start from a frame | 12 | 8.3 ms | 33.8 ms |
| Start a move | 24 | 4.1 ms | 17.4 ms |
| Land a move | 24 | 8.6 ms | 35.9 ms |
| Undo | 12 | 8.3 ms | 35.2 ms |

While a move plays, a frame takes 16.7 ms in the median, which is the pace of the screen. A single
move lands once each movement of its drawing has ended, so a slow landing cuts none of them short.

**A slow landing cuts the ways that grow, in a compound move of the close drawing.** Each timer of a
move starts with the move, and the second half starts at the last one (`motion.timeLeadOn`). No
margin stands between the last way that grows and that timer. So the landing cuts that way short by
about its own length. A reviewer saw 10 ms left to grow at full speed, and 27 ms at a quarter of it,
in one run each on 2026-12-25. The map grows nothing, so it loses nothing.

**Whichever stage asks first pays for the layout of the page.** `focus` lays the page out before it
lands, and no count of tallier shows it. With a size read right before it, the focus fell from
4.0 ms to 0.1 ms, and the read took 3.2 ms. That is 24 runs each, by a probe outside the tree, the
same day. So the focus and the scroll are one stage, `Stage.Restore`.

Trap: where nothing on the page holds the focus, the layout runs after the act. The act then reads
shorter for the same work.

**Nothing here is slow enough to repair.** One landing on the map makes about 7,800 small copies. A
trace of tallier named their cause. `moves` checks each frame again at each call, and `frame.named`
spells each hand again for each word. In the median, an act writes its picture in 1.9 ms and its
lists in 0.9 ms. So a table of moves for each frame would save less than the two together.

**The words of this part stand in one table, by message and language (Article XIII.1).**
`app/words.nim` holds them, in English alone. Each act and stage has a name of its own, the frames
take their plural, and each count takes its groups. Verified by `test_said.nim`, which also holds
the prose to its bounds. The older words of the page stand in no table yet (#1689).

## Design workbench

**The Reference is held to the rules of the drawing.** `design/README.md` says each rule once, by
its number. `checks.nim` asserts what the rules ask of the drawing, of the single-hand turns and of
the hand-to-hand chain.
`checkRulings` asserts what the Reference claims. Both run between the build of its parts and
the write, and the build refuses to write the page where a claim fails.

Rejected: rules that are implemented and not asserted, which quietly stop being true. The section on
the rules of the drawing gives the check of each.

**The parts of the walked turns are built once, and each check reads what the Reference placed.**
The Reference places the single-hand turns and the hand-to-hand chain, and `checkSingleTurns` and
`checkHandTurns` read them. Routing is most of what the build costs, so `marks.nim` keeps the parts
of each that it has built. Each check reads the parts of its own turns, and not the merged parts of
the page. `checkHandTurns` walks every figure that it is given, so the merged parts would widen its
law. What the kept parts save on the Reference alone is unmeasured.

The Reference and the rig viewer are build products under `build/design/`.
`suites/test_marks.nim` drives the build of each page of `marks.PAGES` under testament, so every
check runs with the suites.

**The check of the single-hand turns measures each reach as the Reference draws it.**
`checkSingleTurns` reads the line of each moving figure frame by frame, and the line of each still,
off the markup. It measures the bow of rule 14 on each frame, and on each blend of two frames that
the browser draws. It measures the daylight of rule 22 and the crest of rule 24 on each still. On
the first frame of each move, the straight line runs into a mark, so the exemption of rule 22 is
used for something. Rejected: lines that the check builds itself, which no drawing can fail, since a
straight line built there never bows.

The markup writes each point to one decimal, which moves a point by at most 0.07. Daylight and crest
take that, but turning does not. One decimal can turn a corner of the shortest reach by up to 20
degrees, where a routed corner turns less than 3 degrees. So the check counts the turning of rules
23 and 24 on a route of each settled place. It holds every drawn still to that route within 0.07.

Rejected: turning counted off the markup, which counted a bend in 40 of the 56 straight reaches.
Cost: the check routes each settled place once, as the figure of that place does. The two laws below
run the check five more times. In three runs of each debug build, the marks suite took 8.9 s to 9.6
s without them. With them it took 11.4 s to 12.8 s, on four cores under a load average of 25, on
2026-10-23.

Verified by `suites/test_marks.nim`. One law bows one frame of a transition and of a whole round,
and the check refuses each under rule 14. Another law pulls the reach of three kinds of still
through the chevron of the lead. They are a position, the still of an edge and the still of a round.
The check refuses each under rule 22. Red first on 2026-10-23: the check passed all five changed
figures while it measured lines of its own.

**To dress a page twice gives the same bytes as to dress it once.** `dress()` walks every page under
`build/app` and `build/design`, and not only the pages of the run. So a page that the run did not
write is dressed again. `fontFaceStyle` marks its block `<style data-font-faces>`, and
`dressPage` removes an earlier block before it adds the new one. Rejected: to skip a dressed
page, which keeps old font faces after a font face changes.

Verified by `suites/test_font_faces.nim`, test "dressing is not doubled where it runs twice", which
dresses both shapes of page twice and demands the same bytes. Verified by hand on 2026-10-02: two
`pages` runs over one tree gave pages that compare equal by `cmp`, byte for byte. No verb writes a
page under `build/simulation/`.

**The build makes the font face block once, and puts it in each page.** `dress()` calls
`fontFaceStyle` once, and `dressPage` takes that block for each page. `dressPage` is a `func`, so
the compiler holds that it reads no font face. Rejected: a read and an encode of every font face
for each page, since the block is the same for every page.

On the pages that `pages` writes, `dress()` took a median of 325 ms and 328 ms before, and 214 ms
and 225 ms after. Each median is of five runs of a probe that dresses each page as `dress()` does.
The whole `pages` run took 18.4 s to 19.5 s before and 17.8 s to 18.7 s after, with each compile
warm. So the gain is inside the spread of the whole run. Measured on 2026-12-11, on 4 cores of a
2.1 GHz Xeon at a load of about 1.9.

**The four are a manner of turn, and not a way of turning.** `Manner` and `MANNERS` name the four
through the workbench. The pages, the checks and the rules say "manner". "Way" names clockwise
against anticlockwise, as `wayTurn` and `nameWay` return it. Rejected: one word for both senses.
Rejected: a rename of `Way` as well, which leaves the direction of the turn unnamed.

The lock or wrap of the drawing is `terms.Modifier`, so `Way` names the direction alone
(`rotation.Way`).

Cost: no test reads the `_Avoid_` line of the manner of turn. `test_glossary.nim` reads the
`_Avoid_` lines of the steps of the chain, of the lead and the follow, and of the facing. It also
reads those of the Explorer and the Reference, and no others. So "way" can drift back into the sense
of "manner" without a test noticing.

**The moving sections show a walk whole before they show it in pieces.** Each manner of each hold
takes two cells in sections E, F and G of the Reference. Those are the whole walk, and the same
walk step by step, with a button for each step. Rejected: a cell for each edge, which gives 112
cells of animation to scroll past. Section E holds 64 animated edges, and sections F and G hold 24
each.

`turnWalk` takes `steps` and `has_return`, so one builder makes three things. They are a single
rocking edge, a whole round of four quarters, and a whole chain of six halves out and back. The
round closes on itself and needs no return. The chain does need one, because it has ends.

The switching is a radio button and a sibling rule, so the page stays markup that a browser draws
with nothing running. Rejected: script, which these pages have never needed.

The snapshot covers every drawing in a cell, because a ruling on a cell is a ruling on all of it.

Cost: fewer cells, and a larger page. A walk shown whole is drawn as well as its pieces, and not
instead of them. Of the 10.2 MB of the Reference, the walks shown whole take 4.3 MB. Measured on
2026-10-08, on the page that `suites/test_marks.nim` writes without font faces.

Every animation runs at one pace (`WALK_SECONDS`), so the length of a loop says how far it goes
rather than how fast. The whole chain is six times an edge, which is a long loop.

Verified by `suites/test_marks.nim`, which drives the build and so the gates. The 16 rounds are
counted, and each one is asserted to close where it set off. The whole-walk figures are held to the
same hatch laws as the edges.

**A ruling is given on a picture, so the picture is held as a snapshot.** `reference_page.nim` lays
out every frame state that the project draws as a card. Those are the standard diagrams and the one
anticlockwise counterpart. They are also the distinct single-hand turn frame states, both chains,
and every animated edge of the last two. Each card carries the identifier to quote back, and
whatever has been ruled on it.

**Each identifier is the letter of its section and two digits, from A01 to G08.** So no identifier
reads as a decision of a sign-off, which `GUIDE.md` numbers from `D1`. The Architect ruled this on
2026-10-04. The questions of sections A, C and D take the same names, because each question is keyed
by its card. Verified by `suites/test_marks.nim`, which reads each identifier off the written page.
It failed on 57 of 107 cards, which had one digit.

Rejected: the decisions numbered D01, with the cards left as they were. The Architect chose the
cards.

A rename of the cards changes no answer of the simulation. After it, each recording was the one
before to the last bit, apart from its names and its stamp, compared on 2026-10-04. The store of
answers keys each answer by what it asks, and not by the name of its card (`walk.Store`).

The identifiers that the Architect has approved or rejected are named in the module. What each one
was drawn as when it was ruled on is its snapshot, held as a hash in `design/snapshots_review.json`.
The build refuses to write the page when the drawing of a ruled card has moved.

Rejected: a ruling taken as given on the identifier, because a change that reaches too far then
carries an approval that nobody gave. The guard was proved by a widened clearance on a break. It
then named the twelve approved cards that carry a crossing.

Snapshots are rewritten only by `tools/build.nim snapshots`, which is a deliberate second step. A
ruling and its snapshot are added together or not at all. To run it to quiet a complaint would hand
the approval to the new picture. Cost: the rulings live in the module, so every ruling is a commit.

Verified by `suites/test_marks.nim`, which builds the page under testament. Verified by the tally
being counted off the built page, rather than kept while it is built. What the page says of itself
cannot then drift from what it holds. The page prints that tally where a reader sees it, which is
why no number of it is written here.

## Prose of the pages

**Every page says its prose in Simplified Technical English.** The Architect requires the prose in
the subset of the charter (`GUIDE.md`, Article VI.8). Two rules of that subset can be counted, and
`design/plain.nim` counts them off the markup. A sentence of prose holds at most `WORDS` words, and
a paragraph at most `SENTENCES` sentences. Prose is the text of a `p` or an `li` alone, because a
caption or a swatch label is a fragment rather than a sentence.

The rest of the subset, from the approved word to the active voice, is read rather than counted.

Verified by `suites/test_marks.nim` over each page of `marks.PAGES`, and over the fixed prose of the
rig viewer. Both laws were proved able to fail on the Reference, 2026-10-18. One sentence lengthened
past the bound reddens the page it sits on. A seventh sentence added to a full paragraph reddens it
too.

**The reader of prose steps over a tag that only opens as `p` or `li` does.** A page names each
drawn element with such a tag, as `path` and `line`. A reader that takes one for a paragraph looks
for its closing tag. It finds the closing tag of the next paragraph, and so skips that paragraph.
Verified by `suites/test_plain.nim`, which reads prose off markup with a known count.

**A sentence of a page closes where a sentence of Markdown closes.** One rule, `isClosing`, reads
both. A stop after a letter, a digit, a bracket or a mark closes. The rule steps over a closing
quote and emphasis first. A reader that closes at a bare stop alone runs a quoted rule and the
sentence after it together.

The tag of an element inside a line (`INLINE`) reads as no space. Any other tag reads as a space, as
a browser lays them out. So a stop after `</b>` closes the word it follows, and never counts as a
word. Verified by `suites/test_plain.nim`. It fails on a quoted rule read as one sentence. It also
fails on `b`, `code`, `i` or `span` read as a space, and on `<br>` read as none.

**The sentences that the Explorer and the rig viewer write in the browser are counted.** No page on
disk carries those sentences as prose, so `test_marks` reaches none of them. `test_said.nim` reaches
both, on the JS target, because both pages import `std/dom`.

It reaches them two ways, because they are built two ways. The Explorer builds its markup in pure
functions that return it, so the law calls them and reads what they return (Article IX.5). The
viewer writes its sentences straight into elements, so they are held in one table,
`rig_view.VERDICTS`, which the law reads instead.

Proved able to fail on both paths, by lengthening one sentence of the Explorer and one verdict of
the viewer past the bound.

Nothing the law calls touches the document, so a count for both needs no browser.

**The fixed prose of the rig viewer is counted as the prose of a workbench page is.** `rig_page.nim`
builds the viewer apart from `marks.PAGES`, so `suites/test_marks.nim` holds its prose in a law of
its own. The law reads the header and the panel (`HEAD_BODY`), then the cards that `cardsBody` lays
out from the Reference that the suite writes. The wrapper, the style sheets and the scripts hold no
prose. Red first: the header held a paragraph of seven sentences, and a sentence of 26 words.

Some prose is counted by nothing still. The Explorer writes what its live region says straight into
the element, so no law reaches it. One verdict of the viewer opens `Stops at N turns:` and closes
with a reason the simulation recorded, so it never stands as one whole string. Those reasons come
from `hold.says`, or, for a planned way that ends short, from `design/rig.nim`, and the longest of
them holds eight words.

**The two counted rules are a floor, and only a reading catches a word used outside its meaning.** A
page can stay inside both bounds and still say that a stage `collides` a capsule.

**The READMEs of the project are counted as its pages are.** Article VI.8 binds every Markdown
file, and the `english` check of the repository reads only the three records at the root of a
project. So that check reads neither `simulation/README.md` nor `design/README.md` (issue #239).
`design/plain.nim` reads Markdown as that check does, and `test_readme.nim` holds both READMEs with
the two numbers the pages keep. `WRITTEN` names the files held, and a README joins it when it is
written again.

**The rules of the drawing are prose of the project too, so the two numbers hold them.** A
quotation carries no prose, so neither check counts it. `suites/test_readme.nim` refuses a line of
the README that is marked as quoted, and asks for each rule once and in order.

**The reader of Markdown is copied from the check, and not imported.** A suite compiled against the
check of the curator would break whenever the curator changed that check. Duty 3 forbids the
curator to do that to a project. The cost is two copies that must agree. Verified against the check
on nine documents of the repository: the two agree on all 1158 blocks and all 2746 sentences. The
laws of the suite `Internal: Prose off Markdown` in `test_plain.nim` hold the copy, and each was
broken on purpose and caught its own break.

**`simulation/README.md` points at this record and at `rig.nim`, and does not say the model again.**
A second account of the model goes stale when the design moves. Verified by reading each claim that
`simulation/README.md` keeps against the code or this record.

**No string a page shows says a gendered word for a dancer.** The glossary rejects one for each
dancer, and `test_glossary.nim` reads that ruling rather than restates it. It holds every string
literal of `design`, `app`, `simulation` and `src`, and the page this project writes by hand, the
shell of the Explorer. The suite fails where one of those folders is missing, so it cannot pass on
no literals. Verified by `suites/test_glossary.nim`, which fails on a page string such as `her arm`
or `his reach`.

The suite reads each literal as Nim's own parser does, and takes the label of a case branch as text.
A literal that opens a pair of a table, as `{"stamp": …}`, is a key, so the check steps over it. The
cost: a gendered word written as a key passes.

**No string a page shows calls a page by a word that the glossary rejects for it.** The glossary
rejects validator, app, demo and viewer for the Explorer, and card review and review page for the
Reference. `test_glossary.nim` reads those words from the glossary, and holds every string literal
of `design`, `app`, `simulation` and `src` to them. A literal of one word names an element or a key,
as `app` does, so the check steps over it. The project calls the third page the rig viewer, and that
name holds `viewer`. So the check takes the name out of a string before it reads it.

Verified by `suites/test_glossary.nim`. Red first on 2026-10-21, on the sources before the fix: it
failed at five strings. One was `the app's frame` on card C04, and one was `the viewer` in the prose
of the Reference. Three were messages of the rig viewer that said `Viewer page`.

Cost: the shell of the Explorer is not read. Its markup names the element `app` and the script
`app.js`, and its one line of text is its title. Cost: a word that names a page in a comment or in
the record is held by reading alone.

## Rules of the drawing

**The checks of the workbench hold a drawing to a rule as written.**
`design/README.md` says every rule the drawing was given. `design/checks.nim` checks each standing
rule on every build and prints one line for it. A check verifies that a drawing follows a rule as it
is written. It never verifies that a couple can dance what the drawing shows. The Architect trusts
only a cell of the Reference that is approved, modelled and confirmed, and `CONFIRMED` in
`design/reference_page.nim` names each one.

**A rule that is implemented and not checked stops being true, so each rule drawn has a check.** A
check names its rules in a comment in `checks.nim` that opens `Check rule`. Nothing in the workbench
checks rules 36 to 40, and the simulation reports in their words. The README names the checks of
each rule, and `tests/suites/test_readme.nim` holds that list to the comments of `checks.nim`, both
ways. The law fails where one of the two drops a rule that the other names.

**The README states each rule, in the words of the project, and this record says how the drawing
follows it.** The README quotes nobody (#1549). The words as they arrived stand in git, in
`design/rules.nim` at commit `89a550f77`. Rejected: a constant that holds the rules, since no
program reads them. Cost: a paraphrase can lose a condition that the words had, and only a reader
who opens that commit sees it.

Two comments of `simulation/rigid.nim` still quote the Architect, on arms that pass through bodies
and on hands that rest. A change of that file moves the stamp of the physics, which each recording
carries. So they go with the next change of the physics.

**A moving picture is checked where it is drawn, and not only at its frames (rule 1).** A browser
blends two frames point by point. So two frames that disagree about which side of a body a line
passes are drawn, between them, as a line through that body. `wayRoundMove` in `route.nim` chooses
the way round once for a whole move, and every frame of the move uses it. Verified by `checkRules`,
which samples each blend part way between two frames.

**A hand leaves its side only when its hold names a level and a modifier (rules 2 to 5).** A level
alone does not say which side a hand goes to, so the hold must say lock or wrap as well. A hand
settles in one of six places, each a bearing off its own dancer's facing (rule 3). `OFFSET_SLOT` in
`body.nim` sets them 44 degrees apart, and two marks need 34.9 degrees, so no two marks touch.

Both wraps go round the front to the front of the other hand, and a low lock goes round the back
(rules 4 and 5). A high lock folds the arm in front, so its hand settles in the front slot of its
own side (Architect, 2026-10-22). No rule sends its line round a body, so the line takes the short
way. Rule 6 sent it round the back, and the Architect retired it. Verified by `checkRules`, which
checks where each hold settles, and which way its route sets off where a rule sends it. Red first on
2026-10-22: the check failed against the old settle table, which put a high lock in the back slot.

**A lock or a wrap needs its line to go round the body (rule 7), except a high lock (rule 41).** On
the four single holds, at quarter turns of the follow, the larger arc takes seven values. They are
0, 51, 90, 132, 135, 141 and 180 degrees. So `WRAP_MIN`, at 170 degrees, admits 180 alone. A still
figure refuses to draw a lock or a wrap that rule 7 binds and that falls short. A moving figure asks
no such question, and no page moves a lock or a wrap.

Verified by `checkRules`, on each single hold at each quarter turn of the follow. It checks that
`isDanceable` agrees with the measured arc, for every lock and wrap but a high lock. It prints the
arcs that it meets.

**A high lock stands whatever arc its line hugs (rule 41).** A high lock folds the arm at the elbow,
with the elbow in front of the shoulder. The hand rests on top of the same shoulder (Architect,
2026-10-22). So no line round the body makes it. `terms.isMadeRoundBody` names the locks and wraps
that rule 7 binds, and `isDanceable` asks the arc of those alone. Rejected: a lower threshold for a
high lock, which would still refuse the arcs below it, where rule 41 refuses none.

Verified by `checkRules`, which draws a high lock on each of the four single holds at each quarter
turn of the follow. It prints how many hug less than rule 7 asks, and at which arcs. On 2026-10-22
it was all sixteen, at 0, 48, 51, 87 or 90 degrees, because the line takes the short way. The check
demands at least one such, so it cannot pass while it holds nothing that rule 7 does not. Red first
on 2026-10-22: before the fix, the drawing refused a high lock on Left to left with the follow
turned a quarter.

Cost: the drawing refuses no high lock for its arc. The simulation reads a high lock on the arm of
the follow at half and whole turns (`simulation/verdicts.md`), and no law holds those rows. Nothing
asks it about a high lock at a quarter turn, so nothing says which of the drawn ones a couple can
dance. No page draws a lock or a wrap yet.

Between quarter turns, each lock and wrap that the drawing allows finds a route at each whole degree
of turn, on each single hold. Verified by `checkRules`, which routes all of them. Red first on
2026-10-24, where a low lock on Left to right found no route at 62 degrees. Red first on 2026-10-22
for a high lock, against the back way of rule 6, which the Architect retired.

**Above takes no lock and no wrap, and its line passes over the body (rule 8).** Above is over the
head, so from overhead nothing is under it, and `reachStraight` draws its line straight. Verified by
`checkRules` for that half. No figure moves out of above, so nothing holds where above may go
next. Assumed: the upper wrap of rule 8 is the high wrap. That is a reading, and not the words of
the rule.

**A connection is drawn in the colours of its two hands, which meet at its middle (rule 9).** So the
line says which named hands are joined, where two marks at node size could not. The half of the lead
is in the deep shade, so the line says which end is the lead's when both hands share a hue.
`checkRules` finds both colours in a figure. Nothing reads off a figure that they meet at its
middle.

**Every level is a height (rule 36).** Low is below the shoulders. High is above them and below the
top of the head, and above is over that. Which arm lies over which is part of what a wrap is (rule
38), and not part of the level. Assumed, and read by the simulation rather than by the workbench.

The older simulation offers its high at 1.40 to 1.50 m, with the top of its head at 1.69 m
(`simulation/rig.nim`). So it covers the lower third of high alone.

**Rules 10 to 14 name a rotation page that the workbench does not draw.** Where a later rule
replaces one of them, the README says which. Rule 11 stands on the single-hand turns of the
Reference, whose frame states are frames of the Explorer in their four orientations. Rule 14 stands
as far as nothing wraps a body, and rule 17 moves its level to above. It draws no pigtail, because
rule 16 lifts the limit that the pigtail marks. Both are verified by `checkSingleTurns`.

**The single-hand turns draw each frame state they derive, and each move between two of them
(rules 15 and 16).** The counts are checked against the graph of states, and not against a number
typed in. A single hand held above turns without end either way (rules 16 and 17). So how far it
has turned is not part of its state, and only its orientation is. Verified by `checkSingleTurns`.

**Every turn is drawn above (rules 17 and 21).** Above is the one level rule 8 gives no lock and no
wrap, and the one whose line runs straight over everything. A moving hand carries the above hatch,
as a still one does. Verified by `checkSingleTurns` and `checkHandTurns`, which count the hatch on
every move. Each of them refuses a high dot by the radius that `body` draws it at (`RADIUS_DOT`),
which it reaches through `{.all.}` (Article I.6). So a change of that radius moves both checks.

**A turn by the lead is drawn in two stages (rule 18).** The room holds still while the lead turns.
Then the picture turns back so that the lead faces up. A turn by the follow leaves the lead facing
up already, so it needs one stage, and that is measured. Verified by `checkSingleTurns`.

**Four manners of turn: each dancer turns on their own axis, or goes round the other (rule 19).** An
orbit is marked by a dashed ring while it happens, and nothing else is dashed but the breaks of a
moving reach. An orbiter keeps their side to the centre (rule 32). So an orbit winds the pair as far
as it carries them, and every manner steps one frame state for each half turn. Rule 32 replaces rule
20, under which an orbit wound nothing and two manners did not walk the chain at all. Verified by
`checkSingleTurns` and `checkHandTurns`.

An orbit lands where the axis turn of the other dancer lands. So the four manners walk two rounds of
frame states, and not three. All four are drawn, because which dancer walked is a fact about the
move, and only a moving picture can show it.

**A settled reach passes clear of every mark it does not join (rule 22).** It is a line pulled taut
past both chevrons and every hand but its own two, bent round each and straight elsewhere. The gap
is taken from what is drawn, with half the width of the line added. A moving reach may pass a mark,
as the rule allows. Verified by `checkSingleTurns`, which reads both halves as drawn. The frame
picture does not follow rule 22 yet, because it does not pass `should_clear_marks`.

**A reach is judged on its length and its bends together (rule 23).** The shortest way past the
marks weaves, and a reader must follow each change of way. So a bend costs `COST_BEND` of length,
and the taut line held to each side of the chord is tried as well. Each of those bends once, by
construction. All three are weighed every time, and the one that costs least in length and bends
together is drawn. Verified by `checkSingleTurns`, which checks that no reach bends three times.

**A route that bends is drawn as one smooth curve (rule 24).** The hull of the marks shows where the
bulge goes and how far out it must reach. The line over it is one quadratic curve, widened until it
clears every mark. A curve of that kind turns one way only, so the route still bends once, with no
corner in it. Verified by `checkSingleTurns`, which checks the corner of the stored line.

**A reach is drawn as curves through its sampled points (rule 35).** A reach is held as
`COUNT_ROUTE` points, so that it can move from one shape to the next. Drawn with straight pieces, a
swan turns back inside a few points and shows its facets. So `route.smoothed` makes each sampled
point a control point and draws through the midpoints between them. The ends stay on their hands,
and the checks measure the sampled points, and not the drawn curve. Verified by `checkHandTurns`.

**How wide the swan swings is set by eye, and not by a check (rules 33 to 35).** `SWING_SWAN` in
`route.nim` holds it. Rule 34 took back the width that rule 33 asked for, and rule 35 set it again.
The check on it is a backstop: the snake goes round something and stays inside its figure.

**The turn figures frame on the place of the lead (rule 25).** `canonicalise` turns the world about
an `Anchor`, and the turn figures use `Anchor.Lead`. So the lead holds one spot, and an orbit by the
follow needs no second stage. Only an orbit by the lead takes them off that spot, and there the
picture brings them back. Verified by `checkSingleTurns`.

**The turn back to the lead is quicker and quieter than the turn itself (rule 26).** A `Walk`
carries the time each frame is due, and the markup says so in `keyTimes`. So how long a stage lasts
is a choice of the drawing. The turn back is paced at `PACE_RE_FRAME` of the turn, and
`PAUSE_ARRIVAL` waits a beat where the turn lands. It starts and ends softly, because an abrupt
start would pull the eye to it. Verified by `checkSingleTurns`, which reads the clock in the markup
and checks that the turn back takes less than half the turn.

**A hatched mark moves with its hand (rule 33).** An above fill is a pattern fixed to the drawing,
and not to the shape. So a moving hand is drawn once and carried by a transform, as a body is, and
the hatch travels with the mark. Verified by `checkSingleTurns` and `checkHandTurns`, which check
that a hatched mark moves nothing of its own.

**The sheet of the Architect gives rules 36 to 40, and the workbench checks none of them.** The
simulation reports in their words, through `simulation/words.nim`, and that is not a check. Rule 37
says what a lock is, and bends the arm of a high lock to the shoulder of the same arm. Rule 38 says
a wrap crosses the other arm of its dancer. The drawing does not show that crossing yet, because
rule 22 keeps a settled reach away from that hand.

Rule 39 makes modifiers belong to each arm, for either dancer. The drawing holds one level and one
modifier for each connection. Rule 40 is the one filled rotation row of the sheet.
`simulation/verdicts.md` gives what the simulation finds for Left to left held low, turned from face
to face.

## Rules of the chain

**The holds of two hands walk a chain of seven frame states, a half turn apart (rules 28, 30 and
31).**
The seven are swan, diamond, cross, neutral, cross, diamond and swan. The chain has ends, and is not
a cycle (rule 30). Hand to hand and the crossed pair walk the same chain, and differ only in the
facing where the hold is unwound (rule 31). `parts.facingRest` names that facing, and
`parts.chainFor` lays the seven out from it. Verified by `checkHandTurns`, which measures the chain
of hand to hand alone.

**The twist is measured from the pose, and is not told (rule 28).** Each held hand sits on the rim
of its body, and both bodies stand on the axis of the pair. So the angle a hand makes with that axis
says how far round it has gone. The difference between the two ends is the twist. A reach is the
shadow of a wound arm from above: straight at neutral, a cross at a half, and a diamond at a whole.
Verified by `checkHandTurns`.

**The crossings alternate, so a connection over at one crossing is under at the next (rule 27).**
That is what being wound together means. Rule 28 measures the diamond that rule 27 drew. Verified by
`checkHandTurns`.

**A moving reach shows its breaks as the still does (rule 29).** A still reach is cut where it dives
under its partner. A moving reach keeps one path, because a path whose count of pieces changes
cannot morph from frame to frame. It shows the break as a dash that travels with its crossing. The
crossings are found segment against segment, as the stills find them. Verified by `checkHandTurns`,
which checks that a moving figure and the still it lands on break the same arm.

**Each manner of turn finds its own sense, so no move walks off the end of the chain (rule 30).**
`parts.windSense` turns each manner a quarter from the frame, and reads the twist at the furthest
pose the walk reaches. A quarter, and not a half, because the twist of a half turn lies at the
wrap point of `wrap180` and has no sign. Verified by `checkHandTurns`, which reads the twist on
every frame of every move.

**Past a whole turn, one connection runs straight and the other goes round it (rule 31).** That is
the swan. `route.shareWind` gives the swing of the straight one to the snake. It hands the swing
over, and does not only drop it, or the loops would be too shallow to read as going round. So at a
turn and a half, one reach is the plain chord between its hands.

**The facing at a swan sets its loop, and the loop sets which connection runs straight (Architect,
2026-10-06, #375).** Face-to-face, the snake is on top at the first crossing, so it dives once and
loops down under the straight one. Face-to-back, the snake is under at the first crossing, so it
dives twice and loops up over the straight one. So the same-name chain keeps the arm under straight,
and the cross-name chain keeps the arm over straight (`route.straightArm`). Verified by
`checkHandTurns`, on both chains. The swans that the rig stands follow the same rule (Planned swan).

## The frame picture

**Each hand is drawn in the colour of its side and the shade of its dancer.** Left is blue and right
is orange, for both dancers. The lead's hands are in the deep shade, and the follow's in the plain
one. Each of the four is a named colour with a fallback. So a picture follows the page it is on, and
draws in its own ink when opened alone. Verified by `suites/test_diagram.nim`, which checks that
every ink is a named colour with a fallback.

**The shape of a mark says whose hand it is.** The lead's hands are squares, and the follow's are
circles. The mark carries this itself, so it holds at any size. Where a hand sits on the rim follows
from the way its dancer faces. So the sixteen facings are distinct without a new mark.

**A level is a fill on both ends of a connection.** Hollow is no level, solid is low, a dot at the
centre is high, and hatched is above. A crossed hold keeps its drawn break as well, because the
break still shows at node size. A hand that nobody holds fades to half strength and keeps its hue.
The free frame is four free hands, and to grey them would hide the one thing that shows orientation.

**A body is a plain circle, with a small chevron at its centre for its facing.** The centre is the
one part of a dancer that nothing else uses. The edge is a circle of `RADIUS_BODY`, which
`pointOutline` and `rim` of `body.nim` read, so the routing and the drawing agree on it. The rim
says only that a body is there. It is one quiet stroke, broken round each hand by `GAP_HAND`, and it
carries no colour of a side. Verified by `checkFrame`.

**The rim breaks where a hand is, because a settled hand winds the way its hold sends its line.**
`border` reads where each hand went from how far its arm has wound, and not from where the hand
sits. So a low lock winds round the back to the back slot of the other side, as rule 5 sends its
line (`body.windSettled`). Wound round the front to the same spot, it would draw one stretch through
both hands. A wrap and a high lock wind round the front.

Where two hands stand closer than two hand gaps, the stretch between them is not drawn. A settled
wrap puts its hands 44 degrees apart, so the two stretches tile the rim only where no stretch is
squeezed between two hands. Verified by `checkFrame`, which reads each drawn rim at every settle, on
each single hold at each quarter turn of the follow. It holds every stretch a hand gap off both
hands of its dancer. Red first on 2026-10-23, on the low lock of every single hold.

**The rim shows no progress.** The connection shows the wrap already, so a ring that filled in the
colour of an arm would say the same thing twice. One sign is enough.

**A reach is a taut string.** It starts on the edge of its own hand's mark, and it hugs the rim only
where a straight line would cross a body. Everywhere else it is straight. With nothing said, it
takes the short way, and there is no standing preference for the front of a dancer. Verified by
`checkFrame`, which checks that no reach enters a body and that each ends on its hand.

**The drawing walks a line as far as rule 7 measures it.** In each pass of the walk, each end slides
3 degrees round its rim if the straight stretch still cuts its body. The drawing (`taut`) and the
measure of rule 7 (`arcWrap`) stop at the same limit, `PASSES_MAX`, of 240 passes. So each lock or
wrap that the measure admits is one that the drawing can route. Verified by `checkRules`, which
routes each allowed lock and wrap at each whole degree of the follow's turn.

The most that an allowed lock or wrap takes is 132 passes. That is a low lock on a crossed hold with
the follow turned 85 degrees, where the two ends slide mostly in turn. At 90 passes, below the limit
of the measure, a low lock on a crossed hold finds no route for 24 degrees. Those are 62 to 85
degrees on Left to right, and 275 to 298 on Right to left. Measured 2026-10-24.

Rejected: a refusal of each lock that the drawing cannot route. Its edge would come from a limit of
the drawing, which no rule names. Locks and wraps are a later step of the project, and no page draws
one yet. So the limit keeps the drawing true to rule 7 until then, and changes no rule.

Cost: a lock in that band hugs both bodies far, 156 to 180 degrees of the lead and 198 to 225
degrees of the follow. At 86 degrees on Left to right, the stretch never cuts the follow, so the hug
of the follow falls from 225 degrees to 0. A move across that degree would show the line jump.

**Where a hand has left its place, the place it left is drawn as a grey outline.** So a picture
shows both where a hand is and where it came from (`figure.ghosts`). No check holds this, and none
holds that a mark stays clear of the outline it left.

**The lead always faces up.** A pose lives in world coordinates, and `canonicalise` turns the world
until the lead faces up. So every pose of the same shape is the same picture. The whole state is two
numbers: where the follow stands round from the lead, and how the follow faces. Verified by
`checkFrame`.

**A move is drawn in two stages: the travel, and then the turn back to the lead.** A cycle of go,
home, back and home closes exactly, so a moving picture loops without a jump. Bodies are rigid and
are carried by transforms, on a facing that does not wrap (`geometry.continuous`). A facing that
steps from 179 to minus 179 degrees would be drawn as most of a turn backwards. Verified by
`checkFrame`.

**A frame state cannot tell an orbit from an axis turn.** A quarter orbit lands on the picture that
the quarter axis turn of the other dancer lands on. So which of the two was danced belongs to the
move, and not to the frame state. Verified by `checkFrame`.

## Body rig

**Two bodies of the average adult and their arms, and they share no code with the ontology.** The
rig (`rig.nim`) is mixed-sex midpoints of ANSUR II medians, with AAOS and NASA-STD-3000 joint
ranges. Every number carries its derivation. The ranges are what a dancer will do without pain,
rather than what a joint can be forced to.

A torso is a stadium of its tape round, three quarters as deep as it is broad. A round section of
the girth of a chest stands three centimetres too far out at the front. The neck and head are round.
An arm is three links: upper arm, forearm and hand. They sit on a shoulder that swings and twists,
an elbow that hinges, and a wrist that bends within a cone.

Extension is held to 45 degrees behind the frontal plane, and adduction to the clinical horizontal
figure of 130. The 45 of a hanging arm is what the belly stops. Raised, the arm passes in front of
the chest until the chest stops it. Either way the limit is the trunk, which the engine collides,
and the cap is set where the reading can never bind.

Humeral rotation is 90 in and 105 out, with an ease of 25 degrees at either end. So rotation costs
nothing to 65 in and 80 out, which is about the AAOS figures. It is refused past 90 in, as the AMA
Guides give, and past 105 out, near the 104 of Boone and Azen. The tables disagree by about the
width of the ease, and the ease is where they disagree. Assumed: which table the shoulder of a
dancer follows.

The elbow goes to 140. The flexion and extension of the wrist are taken as one 60 degree cone. The
rotation of the forearm can turn the plane it bends in.

**The shoulder sets an edge on where its upper arm points, from two studies (#611).** The engine
holds every arm to it, the judge stops at it, and the plan keeps inside it (Rigid body engine,
Planned turn). `simulation/shoulder.nim` reads the direction from the moving shoulder joint
to the elbow, in the terms of the chest. There x points out to the side of the arm, y fore and z up.
It reads a left arm in mirror, so one edge serves both arms.

The direction goes onto the mean joint axes of Engin and Chen 1987 (AAMRL-TR-87-011, Table 3.1). A
direction is allowed where one of their ten men reached it by his own effort. That is the largest of
the ten edges of Table 3.3 on its meridian (Equation 3.2.1). On the lower front quarter, from 180 to
270 degrees of meridian, the arms of their men met the trunk (page 55).

There a direction is also allowed where one of the 16 adults of Haering 2015 reached it (Figure
15a). Nowhere else do the adults decide, as the Architect ruled in variant V2.

The print of Table 3.3 has two faults. Printed rows 1 and 2 belong to men 2 and 1. Each row fits
the edge of its own man in Table 3.2, carried onto the mean axes, and no other row does. The worst
own fit is 0.555 degrees, and the nearest other fit is 3.867. C10 of man 10 prints -0.11297, and
the printed mean and variance need -0.12297.

The theta of subject 3 in Table 3.1 prints broken, and the printed mean and deviation need 81.61.
Verified by `suites/test_shoulder.nim`, which holds each of these corrections to the print.

**The edge of the adults comes from the outline of the figure, at compile time.** Step 1 of #611
read the outline of Figure 15a, one degree of plane apart (`OUTLINE_ADULTS`). On each plane of
elevation it gives the largest elevation of the union. The module traces each meridian out from the
pole to where the run of the union ends. It closes each break narrower than 3 degrees, which is
inside the reading error of the figure. Knots stand one degree apart, and a knot goes between two
wherever their chord misses the trace by more than 0.01 degrees.

So the edge keeps the jumps of the run, for example 5.5 degrees near 186.1 degrees of meridian.
Each jump is laid across a millionth of a degree of meridian (`NARROWEST_ADULTS`), a choice. Two
knots then never share one meridian, and the edge between them is a step.

Rejected: a table of the run per half degree, joined straight. Between two rows it leaves the
union by up to 5.5 degrees, from 186.08 to 186.49 degrees of meridian. Cost: about 0.7 s of compile
time in each binary that imports the module. A small importer built in 2.46 s and 2.51 s, against
1.72 s and 1.87 s with the table, on four cores on 2026-10-11. Verified by
`suites/test_shoulder.nim`: a trace of its own, at every hundredth of a degree, lies within 0.05
degrees of the edge.

**The edge is hard, and its margin is polar.** Past the edge a direction is refused, and no ease
leads up to it. The margin is theta less the edge on the same meridian, positive outside
(`Outside.angle`). It is not the shortest arc to the edge. Of the recorded arms within 10 degrees of
the edge, 67 in 100 have an arc less than 0.6 degrees shorter. Beside the seam at 270 degrees, the
arc is up to 8.6 degrees shorter, measured 2026-10-11.

The edge steps at the two seams of the quarter, by how far the adults went past the men there. The
step is 42.1 degrees at 180 and 8.6 at 270. The arm straight up lies 5.16 degrees outside, by the
edge of the men. The arm that hangs plumb lies on the seam at 180, because `y_jt` is horizontal. It
is inside by the adults alone, and one degree behind plumb the men refuse it by about 10 degrees.
Verified by `suites/test_shoulder.nim`.

**An arm, held or free, may lie 2 degrees past the edge and still hold (`GIVE_EDGE`).** That is
the give of the judge on swing, a tenth of the 20 degree ease at either end. An arm that leans on
its wall sits that far past it, and slides along it. The Architect kept this give on the hard edge
(#611, D3).

A law of `suites/test_shoulder.nim` holds every arm-moment of `design/rig.json` to the edge within
this give, and reads no other recording (Rig viewer). It reads all four arms of every sweep and
every still: 4340 arm-moments of the sweeps of the rig, and 228 of its stills. None lies past the
give, and 22 lie past the edge, each in a still. Counted 2026-10-25 by a probe outside the tree that
prints what the law reads. How far the furthest lies past the edge is unmeasured. The twist of the
upper arm is no part of this edge (#622).

Every sweep of the rig is planned, and keeps no moment that gave (Planned sweep). So no sweep of
the rig records an arm that the judge stopped at the edge.

Hands are offered three bands, one for each level: low 1.00 to 1.35 m, high 1.40 to 1.50, and above
1.735 to 2.00. The code names them `Torso`, `Neck` and `Crown`. The band for above starts one radius
of a limb over the head, so a hand carried there clears it by construction.

**The hand has its true size (#440).** It is 0.19 m from the crease of the wrist to the fingertip,
with a palm of 0.11 m. Both are ANSUR II midpoints: hand length 0.193 and 0.180 m, and palm length
0.116 and 0.108 m.

Its section is a stadium, a flat palm and back with round edges. The round of the hand, 0.20 m, and
its breadth, 0.083 m, give a thickness of 0.030 m (`handThick`). Three capsules side by side across
the breadth hold that section within 8.2 mm (`rigid.handCapsules`). Rejected: one capsule as thick
as the hand, which is a third as broad as a hand. Rejected: a ball as broad as the hand, which is
2.8 times as thick.

A palm grip joins two hands at the middle of the palm, 0.055 m past the wrist (`gripAtPalm`). A
finger grip joins them at the end of the hand, 0.175 m past the wrist, where hooked fingers hold
(`gripAtTips`). So the span of an arm with everything straight runs to the fingertips of a finger
grip, 0.735 m. The fingers past the join curl round the hand of the partner, about one thickness of
a hand deep. The capsules of a held hand end there (`handLong`).

Two palms pressed together tilt off facing by up to 30 degrees, and the fingers turn off opposed by
up to 60 degrees (`GRIP_CONE_PALM`, `GRIP_TWIST_PALM`). Held by the fingertips, two hands turn
freely. Between the two, the freedom grows in step with the depth of the grip (`gripFreedom`).

No study measures either figure, so both are derived. The tilt is the slip limit of dry palm skin
pressed flat. The arctan of its friction, 0.5 to 0.62, is 27 to 32 degrees (Derler and Gerhardt
2012; Zhang and Mak 1999). Each hand presses along its own palm onto the other, so the angle between
the palms is the angle of that press.

The turn of 60 degrees is a stop where the two hands meet, and not the end of comfort. The arms turn
the hands by their own joints, so the stop is that of the skin alone. A finger pad twisted on glass
slips whole at 16 to 59 degrees, as the mean of each person (du Bois de Dunilac, 2023). The comfort
of the forearm and the wrist ends near 30 degrees (Kee and Karwowski 2001; Khan 2009). Assumed: the
step between the palm and the fingertips.

**A free hand hangs relaxed, its fingers curled toward its palm (#440).** The Architect ruled so on
2026-10-04. Its fingertip lies 0.15 m from the crease of the wrist, 30 degrees off the line of the
hand toward the palm (`relaxed`, `curled`, `rigid.relaxedCapsules`). The planner lays it the same
way.

Lee and Jung measured the resting middle finger of 40 adults with the arm hanging (2010). Its
three joints rest at 32, 27 and 10 degrees. Garrett measured that a relaxed hanging hand
shortens to 0.77 of its straight length (1971). Curled further to that length, the chain of the
finger reaches 0.15 m. No study measures that distance, so it is derived, and the band of the
derivation is 0.14 to 0.16 m.

**A hand is carried at the centre of its grip, 0.08 m past the wrist, and each band is asked of
that point (`carry`, `pointCarried`).** The tape gives that centre (`rig.nim`). It lies between the
join of a palm grip and that of a finger grip, and neither join serves as that point.

Measured 2026-10-08. Asked of the fingertips, where the hands meet, the band lets the wrist and
elbow of the follow pass at head height. Left to right above then stops by swing at 0.40 to 0.42 of
a turn, from 0.36 to 0.46 m. From 0.48 m it turns free, with the arm of the follow behind the head,
at the end of its swing. Left to right low leaps 244 mm in one moment.

Asked of the middle of the palm, the same-name chain wound half a turn holds from no distance. Asked
of the centre of the grip, both hold.

**Each head carries a face, and every arm keeps clear of every face (#375).** The face is a sphere
of 6 cm radius, half the length of a face from brow to chin (`rigid.faceCapsule`). Its centre sits 6
cm ahead of the axis of the head. It sits 4 cm under the centre of the head, midway from brow to
chin. So its front reaches 12 cm ahead of the axis, where the nose sits by the head length of ANSUR
II, 0.20 and 0.19 m.

The sphere is 12 cm across, about as wide as a face. The head is its own capsule, so an arm that is
clear of both is clear of the face. Assumed: the size and the place of the sphere, which are
estimates and not tape.

The sphere covers the face alone, as the Architect asked on 2026-10-04. Rejected: a sphere of the
radius of the head, 5 cm ahead of the centre of the head. Its front reached 2 cm past the nose, and
beside the head it stood 1.3 cm out of the head. Rejected: no face, under which a raised forearm
lies across its own face.

Verified by `suites/test_asks.nim`: no arm sits more than 5 mm inside a face at any recorded moment
of any still or sweep. That is the slop of the engine. A second law holds the sphere to the face:
its front reaches the nose, and it is no wider than a face.

Rejected: to import anything from `src/`, because a shorthand cannot check itself, and the
simulation is what a shorthand is for. Verified by `suites/test_limb.nim`: the tape and the forward
kinematics of one arm over seeded random arms, and the contact test against a sampled truth.

## Rigid body engine

**A rigid body engine is cloned, and not vendored, and Nim alone speaks to it.** `tools/build.nim`
declares `box3d` in `SOURCES`, with its repository, its commit
`47d7f7cc7e091142c08d11dc7d2e493c5d34f536`, its reason and its licence. The licence is MIT, read
from the `LICENSE` of the repository itself rather than assumed. `engine` clones there into
`dependencies/`, refuses a clone standing at any other commit, compiles its C files, and archives
them into `binaries/libbox3d.a`. The commit is what stands where a checksum stands for a fetched
file.

Nothing of it is committed, because the root ignore file ignores `dependencies/`, where Atlas
checkouts sit too. Rejected: its own CMake. That would be a third build driver in a project
whose registry admits no second. Nothing in its sources needs one, because none is generated.

Cost, stated: the build flags are this project's, `-O2 -std=c17`, rather than those of upstream. On
Linux, the release build of upstream sets `-O3 -DNDEBUG -std=gnu17 -ffp-contract=off` (its
`CMakeLists.txt` and `CMakePresets.json` at the pinned commit). Measured on four cores of a 2.8 GHz
Xeon, 2026-10-10: 32 s cold, and 0.2 s where the archive already stands.

`simulation/engine.nim` is the binding. It is Nim, except for the C assertions that hold the kind of
a body to the header (Closed sets of the simulation).
It links the archive and declares what the rig needs. That is world, body, capsule with its surface
material, ball and hinge joints with their springs, contact manifolds, step and torque. The rig also
needs the readings of a joint, and the place, world point and velocities of a body. A capsule can be
read and laid again, and a joint can take new frames and a limit of its cone.

The binding declares nothing else, since a binding that nothing calls is code with no reader. To
import it builds the archive first, at compile time, so a suite that drives the engine drives its
build too (Article IX.6).

Verified by `test_engine.nim`, which holds it to what the rig needs of it and no more. A body falls
half g t squared, which catches a struct laid out wrong where linking would not. Two limb-thick
capsules started inside one another part to at least two radii. Its law on the contacts of a body
touched by many things is below. The capsule laid again, and the frames and cone of a tie, are held
by `test_plan.nim` and `test_rigid.nim` (Planned grip, Body rig).

**The engine stands Y up and this project stands Z up**, and the binding deliberately does not
translate. Whatever calls it says which way is up, and `simulation/rigid.nim` is the one place that
does.

**What the engine holds, and what it judges.** The hinge of the elbow, the cone of the wrist and the
twist of the shoulder are the limits of the engine itself. The swing of the shoulder is not. The rig
gives extension and adduction as two ranges of their own. The edge of the shoulder bounds the
direction of the upper arm on each meridian round its pole (Body rig). On most meridians it lies
more than 90 degrees from the pole.

A spherical joint offers one symmetric cone about rest, of 90 degrees at most. It would also bound
elevation, and the rig gives no range for that at all. Every hold above would then block at once.

So swing is read back off the pose in the terms of the dancer, and resisted by a torque. The engine
resists the other joints the same way. Past either end of extension and adduction, the torque is
200 newton metres per radian (`SHOULDER_BACK`). That is stiff enough that an arm pressed against its
end stays within `GIVE` of it, rather than sinks through.

An arm rests against a limit and slides along it. It blocks only when forced past by more than
`GIVE`, which is the room that a limit which pushes back needs to push in.

Torque is a pseudovector. Each arm is worked out in the mirrored terms of the body, so one set of
ranges serves both sides. A mirrored frame is left-handed, and to un-mirror a torque as a plain
vector turns the correction into a shove. The mirror law of `test_rigid.nim` catches this, because
the shove then acts on the left arm alone.

The stance travels with the turn step by step. Swing read against a frame that the dancer has
already left judges every arm wrongly. Rejected: to fit a cone to the pair of swing ranges.

**The edge of the shoulder has a wall of its own, and the judge reads every arm against it (#611).**
Past the edge, a torque turns the upper arm toward the pole, along its own meridian (`holdSwing`).
It acts on all four arms, held or free, at every step, steered or not. No source gives an ease for
the edge, so the wall has none to lean through first.

At its give the wall holds what the end of the swing holds at its own give. That is the lean
through the ease and the wall together, 83.8 newton metres at 2 degrees past. So the wall is 2400
newton metres per radian, twelve times `SHOULDER_BACK`. Past the give the torque stays at 83.8,
because there the judge has stopped the walk.

Rejected: the wall at `SHOULDER_BACK`. The carry and the tie pushed the arm of the follow past the
give. Left to right above, from 0.36 m, the arm lay 6.3 degrees past at 0.42 of a turn. There the
wall of 2400 holds it 1.5 degrees past. Measured 2026-10-11 by a probe outside the tree.

A damper takes off the speed at which the arm already moves back toward the pole. It is critical on
the inertia of the upper arm about the shoulder, read off its capsule (`inertiaUpper`). That is
0.0555 kilogram square metres. The damper reads the angular velocity of the upper arm against the
chest (`engine.spinOf`).

Verified by `test_rigid.nim`: the engine weighs each upper link of a couple as `inertiaUpper` does,
to one part in ten thousand. Verified by `test_engine.nim`: a body given an angular velocity reads
it back.

Cost: the forearm and the hand hang on the upper arm, so the whole arm is damped under critical. The
ratio is 0.34 with the arm straight, and 0.43 with the elbow at a right angle. That comes from the
weight that the engine gives each link, on 2026-10-11. How the arm rings at that ratio is
unmeasured.

Rejected: a ratio of two, as the engine damps its own limits. A torque put on once a step is stable
only while `(w h)^2 + 2 z w h` stays under four. Here w is how fast the wall rings, h is the step,
and z is the ratio. On the upper arm alone, a ratio of two gives 4.2, computed and not run on the
recordings. Run on the turn of the six cards that are not modelled, it stops the positive way at
0.70 of a turn (Open questions).

Rejected: no damper. Left to right low, which the leap law walks, then moves a point 181 mm in one
moment. With the damper it moves 137 mm, and the bound is 195 mm. Measured 2026-10-12 by a probe
outside the tree, on the wall with its slope at 270.

The judge stops a connection where one of its arms lies past the edge by more than `GIVE_EDGE`.
It stops a swing past its range by more than `GIVE` the same way (`stoppedBy`, `Stop.Swing`). It
stops a walk and a still at a free arm past the edge too (`stoppedFree`). That stop names the hand
of the free arm, and no connection. The stop says that the upper arm swings no further
(`hold.says`), and the report says "shoulder, swing" (`words.why`).

Verified by `test_plan.nim`: at 64 seeded poses that the plan stands, held and free, the judge stops
at each arm past the give. It names the hand of that arm, held or free. It stops no arm that lies
inside the edge and inside both ranges of the swing. Red first, with no reading of the edge in the
judge.

The wall does not hold every arm within the give. Left to left low, from the stances that the report
tells, stops three times at the edge (`simulation/verdicts.md`, Standing closer, and further). From
0.36 m, the held left arm of the follow lies 4.8 degrees past at -0.46 of a turn. The free right arm
of the follow lies 5.1 past at +0.40, and from 0.50 m it lies 2.3 past at +0.44. Each lies inside
both ranges of the swing. Measured 2026-10-11 by a probe outside the tree.

Rejected: the cone of the engine, aimed at the pole. It is circular and 90 degrees at most, and its
frame carries the zero of the twist, which #622 holds.

**Bodies are solid.** Contact is held at the cap of the engine itself, an eighth of the substep rate
(`CONTACT`, 240 hertz at `HERTZ` 240 and `SUBSTEPS` 8). At the default thirty, the forces of the
simulation itself pressed arms through bodies by 45 mm.

The upper arm meets its own chest, neck and head. It hangs from its girdle, which hangs on a
collarbone hinged to the chest, so it is three joints from the chest. A joint makes the engine skip
only the two bodies that it joins, and no joint here changes that. So the upper arm never meets the
girdle that it hangs from, which it overlaps at the joint by construction.

Every joint but the tie holds at the cap of the engine (`HOLD`, 480 hertz). The tie that joins two
hands alone holds at thirty (`TIE`), which makes it the softest thing in the couple. A hold forced
past what arms can do then gives at the hands, in life as here. At fifteen it fixed one law and cost
every still card.

An arm deeper than a centimetre (`THROUGH`) in a body or in another arm is a stop. That is read off
the manifolds of the engine every moment.

The arms of the two dancers meet each other. Rejected: the arms of the lead pass through the arms of
the follow, since the lead moves an arm out of the way. That reaches the swan only where two arms
hold one place, which no couple does, and the Architect ruled that it made the simulation worse. A
lead who moves an arm away is still open (`rigid.capsule`, its TODO).

The face meets the arms of both dancers and the girdles of the partner (`FACE_BIT`). Its own girdles
share its group, so they pass it. The trunks keep two heads apart. Chest to chest, the two faces
stand 9.5 mm apart, computed from the tape (`rigid.stadium`, `rigid.faceCapsule`), so no face can
meet another. The face sits on the chest and weighs nothing, because the head carries its weight. So
an arm deeper than `THROUGH` in a face is a stop, as in a body.

**Each dancer's own arms cross below the elbow, and their elbows keep their order.** A dancer
crosses their arms at the hands or the forearms, up to just before the elbow. Their elbows rarely if
ever cross over. The Architect said so on 2026-10-04, and ruled the same day that the rule binds the
two arms of one dancer alone. Partners are free of it: a crossed half turn lays the forearm of the
lead on the upper arm of the follow.

So the judge of a still stops two poses (`Stop.Crossed`). In the first, the right elbow of a dancer
passes more than 2 cm to the left of the left elbow (`ELBOWS_APART`). The judge reads left and right
across the chest of that dancer. In the second, one arm of a dancer lies on their other upper arm
(`ON_UPPER`). It lies there more than one radius of an arm before the elbow (`ELBOW_END`).

Measured 2026-10-04. Without the rule, D02 passes the elbows of the follow by 37 mm. It also lays
the upper arms of the follow on each other, 9 cm before the elbow. The crossed half turn stands the
elbows of the follow side by side, 9 to 17 mm past each other. In `design/rig.json`, A17 and C03 lay
the left forearm of the follow across the right elbow, and not on the upper arm before it. Measured
2026-10-11 by a probe outside the tree.

Rejected: elbows kept in order with no slip, since the crossed half turn passes them by up to 17 mm.
Rejected: 9 cm of each upper arm kept clear before the elbow, under which C03 and C05 stood the
other connection over. Rejected: the rule on the arms of both partners, which the Architect ruled
out.

The judge of a walk does not read the rule, as the Architect ruled on 2026-10-04 (D5 on #375). A
walk stays as the engine carries it, and can cross the elbows. The plan keeps the rule on every
path that it plans, and the judge of a still reads it (Planned turn). Each sweep of the rig is
planned, so it keeps the rule too (Planned sweep).

Verified by `suites/test_asks.nim`. In every moment of every still and of every sweep of the rig,
the arms of each dancer cross below the elbow alone. The law reads the recorded capsules, and not
the judge.

The manifolds are read into the room that the engine says a body needs (`touchRoom`). Rejected: a
fixed room for eight, which drops unseen the deepest contact of a forearm that touches nine things.
Verified by `test_engine.nim`: a body touched by ten things reports every one, and eight when given
room for eight.

The capsules of the trunk and both girdles are recorded where the engine has them, so a law reads
the engine and never a copy. Verified by `test_rigid.nim`. No arm sits inside any body in any
moment of the corpus of the laws. Every capsule that the page draws is one that the engine was
given.

Each moment of a walk keeps those capsules for that law alone (`walk.Moment`). The law cannot build
them again after the walk, since the engine is freed when the walk returns and the girdles swing on
springs. A walk keeps them only where it is asked (`should_keep_capsules`), and only the walks of
that law ask. So the search keeps none, and does no work for nobody (VII.3). Verified by
`test_rigid.nim`, which holds that a walk keeps no capsule unless it is asked. Cost: one more mode
in `walked`, `walkedRaw` and `toMoment`, and in the key of each kept walk.

## Wall at the seams

**The edge steps at its two seams, and the wall pushes along each seam.** The meridian runs along
the seam, so the wall never pushes an arm across it.

**At 270 degrees the wall climbs back from the step, one degree for each degree of meridian (#611,
D1).** The step there is an arm across the chest, at the height of the shoulder. On the side of the
adults the edge lies 8.6 degrees further from the pole than the edge of the men past the seam. So
the wall holds an edge of its own (`edgeWall`), which is the edge of the shoulder cut back near the
seam.

At the seam the edge of the wall is the edge of the men. Back from the seam it climbs one degree for
each degree of meridian (`SLOPE_SEAM`).

The judge reads the edge as ruled. An arm that the wall carries across the seam then meets the whole
wall over the give of its travel. That is how an arm meets the edge head on. A wall on the step acts
only after the crossing. So the arm lies past the give at once, and the moment after it stops the
walk.

Verified by `test_rigid.nim`. Left to left above is walked the positive way from each of 50
distances. No arm that crosses the seam at 270 from within the give lands past it, in 109 crossings.
A second law holds that the edge of the wall lies nowhere outside the edge of the shoulder, and does
not step at 270.

Red first, with no wall: 35 of 120 crossings landed 3.7 to 17.0 degrees past. With the wall on the
step, 4 of 96 crossings landed 2.7 to 7.9 degrees past, and each stopped its walk. From 0.46 m that
walk stopped at 0.38 of a turn.

Measured 2026-10-11 and 2026-10-12 by a probe outside the tree, over 200 walks of the two single
holds above, both ways, from every distance. With the wall on the step, 7 walks stop at an arm just
past the seam. With the slope, none does. The walks that stop at the edge fall from 31 to 24, and
those that run free rise from 110 to 117.

Cost: the wall leans on an arm inside the edge of the shoulder, on a wedge beside the seam. The
wedge is 9.5 degrees of meridian wide, and 8.6 degrees deep at the seam. In `design/rig.json`, 40
arm-moments lie within 3 degrees of meridian of that seam, between its two edges. Measured
2026-10-12 on the recordings of this tree, by a probe outside the tree.

The slope moves the holds held above, and L-l and R-r held high, and no hold held low. It
moves 8 of the 18 sweeps of six frame holds at three levels. In `design/rig.json` it moves 3 of the
8 sweeps and 14 of the 95 stills. A17 and C03 move 4.0 mm at most. The stills of single holds in
section B move up to 44.6 mm (`st_lo_0_3`). Measured 2026-10-12 against the wall on the step, on a
recording of the slope alone, by a probe outside the tree.

The slope costs the walk of the chains held above some of their reach. Measured on the same two
recordings, both ways, and walked without the rule that keeps the hands over the crown (Walk and
lift):

- the same-name chain turns to -1.66 from 0.64 m, where an arm meets an arm. On the step it turned
  to -1.88 from 0.72 m, where the wrist of the follow stopped it;
- the cross-name chain turns to 1.60 either way from 0.86 m, where the wrist of the follow stops it.
  On the step it turned to 1.68 from 0.56 m, where an arm met an arm;
- the positive way of the same-name chain turns further, to +1.88 from 0.74 m, where it turned to
  +1.82 from 0.60 m.

The hands over the crown then take more of that reach (Walk and lift).

**At 180 degrees the wall keeps the step of the edge.** The step runs from plumb into the trunk. A
free arm hangs about 13 degrees out of plumb, against its flank. There it lies 5.0 degrees inside
the edge of the men, and the wall never acts on it. Measured in the settle by a probe outside the
tree, 2026-10-11.

No arm-moment of `design/rig.json` lies within 3 degrees of meridian of that seam, between its two
edges. Walks of three holds held low and of the two above make 500 walks from every distance.
No walk of them stops at an arm just past that seam. Measured 2026-10-12 by a probe outside the
tree.

Rejected: the same slope at 180. It leans on arms in front of plumb, over up to 42 degrees of
meridian, and moves the holds held low. Left to right low then moves a point 180 mm in one
moment, where it moves 137 mm. Measured 2026-10-11 by a probe outside the tree.

Rejected, each measured 2026-10-11 by a probe outside the tree:

- the wall with no cap past the give. It grows as the end of the swing does, and holds more arms
  within the give. But it moves the holds held low. Left to right low then moves a point 191 mm
  in one moment, 4 mm under the bound;
- the reaction of the wall on the girdle. Each torque of a joint acts on both links that it joins,
  but there the girdle swings on the soft springs of its collarbone. The turn of the lead under the
  same-name chain above stops at 0.66 of a turn at most, mostly at the wrist;
- a push toward the nearest point of the edge. Fewer walks stop by swing, and more stop by twist,
  by a wrist or with an arm through a body.

**No wall carries the turn of the lead under the same-name chain held above to +1.0, except by
chance (#611, D1).** Each wall below walked that turn to +1.0 from 200 distances, 5 mm apart:

- the wall of this tree, and the wall on the step at 270 that it replaces;
- the wall on the step with no damper, and with a damper on an arm that moves out alone;
- the wall with no cap past the give, 1.5 times as stiff, and 2 and 4 times as stiff past the give;
- the wall with its reaction on the girdle;
- the wall with a slope at both seams, and with a slope and no cap;
- the wall that pushes toward the nearest point of the edge, with a slope.

The walls carry +1.0 from 0 to 4 of the 200 distances. Each of those 26 walks moves a point 395 to
774 mm in one moment. Every other walk stops between 0.08 and 0.90 of a turn. Most stop at 0.48 to
0.50 or at 0.58 to 0.72, by swing, twist, a wrist or arm against arm. The wall with its reaction on
the girdle carries no walk past 0.66.

The wall of this tree carries +1.0 from 1 of the 200, 0.548 m, and from none of the 50 distances
that the search walks. Measured 2026-10-11 and 2026-10-12 by probes outside the tree, on the walk
before it kept the hands over the crown, and unmeasured since. So the edge refuses those cards
(Planned turn).

## Joints that give

**Comfort is a slope inside a range, and not a wall at its end.** The limits of the engine are
walls, and its springs, at one hertz (`EASE`), are nothing. With walls alone, every joint runs to an
end and stays there.

The range of each joint carries an ease before an end, and inside it a torque grows with the lean.
An end with no ease, such as the straight elbow, is a stop that costs nothing to lean on (`Range`).
The edge of the shoulder has no ease either, because no source gives one. Its wall is stiffer to
make up for that (Rigid body engine).

- Swing takes the same 200 newton metres per radian as its wall (`SWING_LEAN`), because at ten the
  arm of the follow still reached the wall.
- Twist takes 25 (`TWIST_LEAN`), which is about the passive stiffness of a shoulder near the end of
  its rotation. At seven, three newton metres at the end of the ease was under what forty newtons of
  lift at full stretch puts on a shoulder. Joints then sat at their ends in most stills.
- The elbow takes 15 (`ELBOW_LEAN`).
- The wrist takes 6 (`WRIST_LEAN`), which rings at six hertz on a hand of true size.

The last three are assumed.

The arms weigh nothing. Weight does one thing to the elbow of a held arm: it turns the elbow toward
hanging below the line from shoulder to wrist. That is put back as one newton metre (`ELBOW_DOWN`).
Nothing else that weight does is put back, so it neither loads the rise nor pulls a hand down.

A free arm gets none of it, and rests with its elbow near straight (`HANG_BEND`, assumed). Rejected:
`ELBOW_DOWN` on a free arm. It twists each hanging arm 29 degrees, where the law of a free couple at
rest allows 15. It swings the arm 2 degrees forward, and the hand hangs 22 mm further off plumb. The
engine spring gives twist next to nothing, because an arm is thin about its own length. Measured
2026-11-03 by a probe outside the tree, against a twist of 0 without it.

Verified by `test_rigid.nim`. A free couple at rest hang every arm near plumb, elbow near straight,
and untwisted. No arm is within its own thickness of the other's. Red first.

The shoulder spring of a free arm is five hertz (`HANG_HERTZ`, assumed). It stands in for the weight
that holds a hanging arm plumb. That is about seventeen newton metres per radian, for five kilograms
of arm at a third of a metre.

Rejected: a softer spring. The friction of the flank then drags the arms of the follow behind a slow
half turn. **Measured** at one, two, three and five hertz, the arms lag 49, 24, 13 and 5 degrees.
After the settle they lag 33, 8, 5 and 4. At one hertz, A02 stands with the hand of the follow 413
mm off plumb.

Verified by `test_rigid.nim`. A free couple wound half a turn either way hang every arm within ten
degrees of plumb, and the hand within 0.2 m of it. Red first.

The spring of the wrist itself is five hertz (`WRIST_EASE`). The engine sizes it from the hand and
the forearm that it joins. On the hand of true size, 0.376 kg, it is 0.89 newton metres per radian,
which is about the passive stiffness of a wrist. At one hertz the wrists sat at their cone at
rest, once the elbow was turned down.

Friction where arm meets body is 0.2 (`FRICTION`), cloth on cloth. At the 0.6 of the engine, an arm
lying over a head was dragged round with it as the follow turned under. That wound the shoulder of
the follow to its end.

Rejected, each one measured and each one worse: gravity on the arms, higher damping, and a ramp on
the elbow. Rejected too: a raised floor for the band of above, and a pull of the hands to a disc
rather than to a point. Verified by `test_rigid.nim`: no arm held above is carried to the end of its
swing. Red first.

**The trunk twists at the waist and does not bend.** The hips are a kinematic body, turned and never
pushed, and they carry nothing. Every trunk capsule and both shoulders ride on a dynamic chest. That
chest is hinged to the hips about the up of the trunk, and sprung to neutral. It is stopped at forty
degrees each way (`Rig.waist`), which is clinical thoracic rotation.

The ease is fifteen, and it is assumed, because the tables give the end and not where it starts to
cost. Inside the ease the chest is turned back toward square at 60 newton metres per radian
(`WAIST_LEAN`). That is about what the passive stiffness of a trunk gives near that end, and it is
assumed. Verified by `test_rigid.nim`: shoulders yaw on hips no further than the thorax turns, and
rest square.

**Each shoulder is a girdle on a collarbone, and both give.** The shoulder joint sits at 0.18 m out
and 1.40 up, which is nine centimetres outside every capsule of its own torso. With nothing there to
give, the arms read as dislocated on the viewer.

Each shoulder is its own body. It is a capsule of radius 0.06 from the side of the neck out to the
joint, which is deltoid and trapezius. `GIRDLE_RADIUS` is an estimate, and not tape.

It hangs on a collarbone, which is a body of its own at the side of the neck (`COLLAR_RADIUS`). Its
capsule has the radius and the length of the girdle's, so the two weigh 2.35 kg each. With a
collarbone of radius 0.01 m, a fiftieth of that mass, both girdles stay on their hinges standing
still. But each shoulder of a free couple at rest then rises 15 degrees, against 7 at the full mass.
Measured 2026-10-09 at `e1dfe667`.

The collarbone is hinged to the chest about the up of the trunk, for protraction and retraction. It
is hinged to the girdle about the fore of the trunk, for elevation and depression (`Collar`). The
two hinges in series are the universal joint that the engine has no one joint for.

Each swing has its clinical range: 25 degrees fore and aft, and 40 up and 10 down, from Kapandji
(`Rig.collar`). The eases are 10 and 5 to 10, and they are assumed. It is sprung to where tape puts
the shoulder at 4.5 hertz (`COLLAR_HERTZ`), which is assumed. The engine sizes that spring from the
inertias of the two bodies that each hinge joins. So it is about 7 newton metres per radian fore and
aft, and 4 up and down, computed from their capsules.

The collarbone is turned back inside its ease at 40 newton metres per radian (`COLLAR_LEAN`), which
is also assumed. A walk can roll a shoulder to an end of its range, as every sweep of
`design/rig.json` does. Measured 2026-10-09.

Rejected: a girdle welded on a linear spring. With a rope at five centimetres, the shoulder sits at
the end of the rope in every pulled still. Without a rope, a pushed arm carries its girdle 251 mm
into its torso.

Hinges also turn the glenoid with the roll of the shoulder, which an arm raised overhead twists by.

The trunk and its own girdles share one collision group (`ownGroup`). A girdle lies through neck and
torso by construction, and, hung on a collarbone, it is two joints from the chest. The engine skips
bodies that one joint joins, and nothing else.

A girdle squeezed between two torsos is a shoulder through a body, and stops the turn as an arm
would. Verified by `test_rigid.nim`: every shoulder joint lies inside some capsule of its own body.
Red first at 90 mm outside.

**Each arm is built links first, then girdle, shoulder, elbow and wrist (`rigid.buildArm`).** The
engine numbers its bodies and joints in the order it makes them, and each joint has a routine of its
own. Another order is expected to move the last bits of the recordings, and that is unmeasured.
Verified by the record of 2026-12-11. Each recording in JSON equals its copy at `64fef8d8c`, before
the split, once each line that holds `"stamp"` is dropped.

## Walk and lift

**Turning is a walk, a fiftieth of a turn at a time.** The hips of one dancer are spun for
200 engine steps in each moment (`walk.BEATS`, `STEP`), which is slow enough to stay quasi-static.
The arms are carried on by the engine. A pose at each moment is the pose before it, carried on, so
an arm that has gone round a body stays round it.

Joined hands rise from where each one settled at rest, to the lower edge of their band. They rise
along a ramp over the first quarter turn of twist (`RAISE`). They are held to the ramp from both
sides, because asked for the band outright a weightless hand crossed 359 mm in one moment. Risen,
the two edges of the band are held (`LIFT` 400 newtons per metre, `FALL` 40 damping it), and
everything between them is free. The band is a bound, and not a preference.

Asked above, the hands are held to the `Torso` band while the couple face each other. They are
held to the `Crown` band from a quarter turn away, and blended between (`up`, `bandNow`,
`height`).

The Architect ruled on A09. That is the same-name chain wound half a turn from its Face-to-back rest
to face to face, with the hands still over the heads. The Architect rules it modelled but
unnatural. Facing, relaxed
hands are at mid torso. Face-to-back or Back-to-back are where they have to be above.
Facing, the arms naturally come down, and the swan may be reached only so, with one connection
straightening out as the arms come down.

`up` is how far the couple are from face to face, with whole turns folded away. So a couple wound a
whole turn have their hands down again.

Going up, the hands rise over the head of the dancer who turns. Coming back, they come forward off
that crown first, to between the two bodies, and then down (`isLeavingCrown`, `over`). Let down
straight from over the crown they pass through the head. The rise from rest keeps a key of its own,
which is the twist (`wound`, `risen`). Rejected: that rise keyed to facing too. It let the hands
down onto the head through the second half of every whole turn.

Facing, a hand over the crown is a hold at some other height, as a hand under its band is
(`FACING`). It has five centimetres of slack over the top of the `Torso` band (`OVER`, assumed).
Wound arms press the hands up against the forty newtons of the lift. Held low, the plans carry the
joined hands up to 1.361 m, 11 mm over 1.35 (Body rig). The same-name chain come round to face to
face carries its first hand at 1.04 m. Read 2026-11-03 from the kept readings of the report.

Asked at a lower level, the hands rise from where they settled, over the first quarter turn of
twist. That rise is whole from the rest for a hold that rests Face-to-back.

The couple keep their rest as a flag (`Couple.is_away`), which `build` sets as it is asked. `risen`
reads the flag, and `wound` reads the twist of the rest from it (`twistRest`). Rejected: the rest
read back from its twist, as `rest_twist != 0.0`, which is an exact compare of a float that stands
for a state (issue 1068). Verified by `test_rigid.nim`: each rest keeps its flag, and the rise is
whole from the rest Face-to-back, at each wind of `WINDS_REST`.

Verified by `test_rigid.nim`. `up` is nought face to face, and one from a quarter turn away, at
every twist up to a turn and a half. The cross-name chain at rest and the same-name chain wound to
face to face hold with every joined hand in the `Torso` band. A09 stands at 0.66 m, with every hand
at 1.35 m, measured 2026-10-11. Red first.

Under this rule no diamond stands. With the hands asked to mid torso after a whole turn they hold at
no distance. The turn gives at a wrist, a twist or a hand under the `Crown` band before it comes
round. Where it comes round, the pose left to stand gives too. Rejected: six centimetres of sag
under the `Crown` band, and not three. Measured, it stands neither diamond.

The same-name chain come round to face to face stands one way about at ease. The other way about,
the carried walk holds it at no distance, so the corpus asks it either way about. A planned turn
stands it the other way at a discomfort of 0.01 (A11 and D03 in `design/rig.json`). Its cards fix
their way about, because each names the connection over (A09 and A11).

One law says that the connections of a diamond cross twice, where the connections of an open hold
run clear. It winds the couple there whether or not the pose holds, because what it claims is the
winding. What the Architect describes, one connection straightening out as the arms come down, is
nothing the hold can do yet, and is the next question.

The lift and the draw are put on as muscle (`muscle`). That is torque at the shoulder, and at the
elbow that carries the wrist. The equal and opposite torque goes on the link inside, and the torque
of the shoulder goes on the girdle. They are never put on as force on a hand. Rejected: force on
links alone, which pulls the chain up through the shoulder. Rejected: torque at the wrist too, which
bends every wrist to its cone early in a rise, because the hand is the lightest link.

What one arm carries its wrist with is capped at forty newtons (`MUSCLE`). That is the weight of the
arm itself, which a dancer lifts an arm against and plainly can, and it is assumed. Uncapped, a hand
twenty centimetres under its rise pulled with eighty.

Hands are drawn toward a point as they rise, weakly (`DRAW`, 40 newtons per metre held low
or high, and 10 held above). Held low or high, that point is between the two bodies. Held above, it
is the axis of whoever turns. A couple setting a hold up put them there, and to pull both to the
midpoint spends the adduction that the turn wants.

What stops a turn is one thing, asked in order over every arm, held or free:

- swing past its range by more than `GIVE`;
- an upper arm, held or free, past the edge of the shoulder by more than `GIVE_EDGE`;
- an arm through a body or through an arm (`Stop.Through`, `Stop.Arms`). A free arm crushed between
  two torsos is as much a stop as a held one;
- then, once the hands have parted by `PARTED`: which of twist, elbow or wrist sits at its end, what
  the arm was against, or span;
- once risen, any joined hand further under the edge of its band than the slack of the lift itself
  (`SAG`, `Stop.Band`). A hold whose hands never rose is a hold at some other height. A still
  reads this from the end of the rise (`height`). A walk reads it only when held above, once the
  couple are not face to face (below).

Each stop names the hand of the arm that it is at, held or free (`Walk.whose`). An arm through a
body or through an arm is the arm whose link sits deepest (`deepest`). Span names the first hand of
its connection by convention, since the two arms fall short together. Where nothing stops, the walk
names no hand.

Verified by `test_rigid.nim`. Hands that are joined stay joined. No joint goes past what the rig
allows while the hold stands. Capsules move where the couple move.

Between two moments, no joint of any held arm, nor its join, leaps more than the length of an arm
plus its own move. That is 195 mm on the corpus of the laws. A law holds every sweep of the rig to
the same bound (Planned sweep). The breadth of the hand is not read
(#605). In L-r low its edge moves 150 mm in one moment, at 0.38 of a turn, where the join moves 137.
Measured 2026-10-11 by a probe outside the tree.

**Held above, a walk keeps the joined hands above the heads once the couple are not face to
face (#611, D2).** The Architect ruled that this holds in every moment of a sweep, as in every
still. A joined hand that sinks under the `Crown` band by more than `SAG` stops the walk. That
holds from a quarter turn away from face to face (`up` whole), at every wind.

One rule serves the still and the walk (`handUnder`). It reads the point where each hand is
carried, as the laws of the stills do, and not the join.

**Face to face ends a quarter of a turn away, as the judge of the walk reads it (pull request
629, D2).** The Architect ruled on 2026-10-12. From a quarter turn away from face to face, the
joined hands must be above, as the judge of the walk reads it. The law of the hands keeps that
reading, and its doc says so. On the way back, the still holds the band from an eighth of a turn
away (`height`), and the walk and the law do not.

The stop has a name of its own, `Stop.Band`, which says that the joined hands leave their band.
The still gives it too. Rejected: the name of a span, which says that the hands pull apart because
the arms are not long enough. A hand that sank has not pulled away from its partner. Rejected:
`Height`, a word that the glossary keeps off a level.

The search for where to stand passes over each distance where a hand sinks. The single holds above
then turn free to 2.5 turns both ways, stood 0.42 to 0.46 m apart, where the carry keeps the hands
up. The same-name chain held above turns to -1.66 and +1.80. The cross-name chain held above turns
to 1.26 either way, from 0.54 m, where a joined hand of the follow leaves its band. Read 2026-10-20
in `simulation/verdicts.md`, which prints each of these walks. The rig keeps the planned turn of
every sweep (Planned sweep).

Cost: on the wall with its slope at 270, walked without this rule, the cross-name chain held above
turns to 1.60, from 0.86 m. Its hands then sit as low as 1.594 m, and under the band at 26 moments
of the rig. The positive way of the same-name chain turns to +1.88 there, from 0.74 m. Measured
2026-10-12 on a recording of that wall alone, by a probe outside the tree. The rig keeps the plan
of each sweep, whatever the walk does (Planned sweep).

Verified by `suites/test_asks.nim`. It reads `design/rig.json` alone (Rig viewer). It reads every
moment that a sweep held above holds, from a quarter turn away. That is 225 moments, on the way
that each sweep turns positive. Each joined hand is carried at 1.7348 m at least, against 1.705 m,
in `Chain, cross name · above` at 1.3075 of a turn. Measured 2026-11-19 by a copy of the reading of
the law in Python 3.11.

Red first, on the recording of the wall alone: 64 of 212 moments of the rig held a joined hand under
the band. Read 2026-10-12.

The law holds the carried point to the lower edge of the band less `SAG`, 1.705 m, as the laws of
the stills do. The ruling quotes the band itself, 1.735 to 2.00 m. Read against 1.735 m, no join of
the rig lies under it. The lowest is in `Chain, cross name · above`, at 1.753 m and 1.3975 of a
turn.

The carried point of 1 moment of the rig lies between 1.705 and 1.735 m. Measured 2026-11-19 by the
same copy of the law.

The law allows for the rounding of the rig, 0.3 mm in `design/rig.json`. Every sweep of the rig is
planned, and keeps no moment that gave (Planned sweep). The law reads the hands of each moment, and
not how far a sweep turns. The law of the planned sweep holds how far (Planned sweep).

## Stance and discomfort

**Where the couple stand is chosen for the turn, and every distance is tried.** The ruling of the
Architect: stand for the turn, hand height for the turn, everything for the turn. Nothing is fixed
but to keep the bodies apart.

Rejected: a stance chosen at rest, wherever the joints sit freest. The couple walk straight out of
it. How far that stance turns the chain over the crown on the rig of this tree is unmeasured.

Every distance from clear of each other (`CLEAR`) outward over a metre (`SPREAD_STANDING`) is swept
whole, two centimetres apart (`SEEK`). The landscape is expected to be plateaus four centimetres
wide, so a grid of half of one steps over none. That width is unmeasured on the rig of this tree.

A card that asks whether the couple carry a turn (`walk.isReaching`) is answered at the first
distance that does. A turn that ends at a swan counts only where it stands that swan as its card
draws it (Planned swan). A sweep shown for its own sake (`furthest`) stands at the nearest distance
that carries the turn as far as any, to one step (`chosen`). It steps out only for a stance whose
arms move less than half as far between moments (`SMOOTHER`). It looks a tenth of a metre on once
the turn runs free (`LOOK`).

The nearest distance that carried a turn was chest to chest, with joined hands pinned between the
torsos and popping up between the heads. That is 189 mm in one moment at 0.36 m held above,
against 86 mm at 0.42, measured 2026-09-18.

To one step, because a stop is decided at the moment something gives, and mirror-image holds give a
moment apart from the same distance. Exact: L-l stood at 0.42 m for 1.00 of a turn held high, and
R-r at 0.38 m for 0.98.

Rejected: of the stances that carry the turn as far, the one whose arms move least, within five
millimetres. The largest leap of a walk is chaotic. Seen in mirror it differs by up to a fifth.
Built from the same source by another compiler, it differs by up to thirty five per cent. That is
125 and 114 mm from one distance, and 121 and 163 from another.

The last bits of two binaries differ, and the engine amplifies them. Five millimetres stood L-l at
0.44 m and R-r at 0.48 for one hold seen in mirror. That rule stands one hold two steps apart, built
twice.

Verified by `test_rigid.nim`. The sums measured that day, put to `chosen`, stand within one step in
five pairs. Those are the mirror pair in each build, each hold built twice, and the pair held high
whose turn reached differs by a step. The stance held above steps out from the pinned hands, to
under half their leap. Red first.

A still stands where its pose sits easiest. Every distance is wound to it, and the one nearest to
ease is kept. A distance at ease outright ends the search, and of two equal ones the nearer is kept.

Rejected: the first distance that holds. It is chest to chest, so a couple asked for `Face-to-back`
crush the free arm of the follow between two torsos.

Discomfort is read as the worst over every joint of every arm, both waists, and the two swings of
every collarbone (`discomfortWorst`, `Discomfort`). It is nought outside every ease, one at some
end, and more past it. A stop with no ease costs nothing to lean on, and counts only past half a
degree (`SLACK`). The engine solves its limits rather than clamps them.

Discomfort does not read the edge of the shoulder. So a still can stand with an arm on that wall and
read at ease. The search for where to stand does not weigh the edge either (Open questions).

The report reads discomfort off a pose alone, from the joints of the held arms. `read.tightest`
names the joint nearest its edge, and that joint gives the discomfort. It reads each arm by
`limb.margins`, against the ranges that the rig states. `limb.joints` reads a left arm in mirror, so
the twist of a left arm is already in the terms of a right arm. So the reader keeps the ends of the
twist as the rig states them, for both arms.

Only the reading of the engine, which is not mirrored, mirrors that range for a left arm
(`rigid.twistRange`). The ends swap and turn sign, and each ease goes with its end (`rig.mirrored`).
So a rig whose two eases differ reads the same discomfort at the same end of either arm.
`test_plan.nim` holds the planner's cost and the worst discomfort to that mirror, and
`test_rigid.nim` holds the judge's room. Each law reads a rig of eases of 10 and 30 degrees. The
laws of the room and the worst discomfort are red where a left arm keeps each ease where the rig
names it.

Verified by `test_read.nim`, over the couples that it settles, one single hold at rest, and arms
that `placed` of `tests/kinematics.nim` builds. Every joint of every held arm has at least the
margin of the joint that `tightest` names. A pose and its mirror image name the same joint, with the
same room, on the mirrored arm. That law sweeps the twist of one held arm from -106 to 106 degrees,
past both ends of its range, -90 and 105. Both laws fail on a reader that swaps the ends of the
twist of a left arm a second time. The first law also fails on a reader that leaves an end of each
connection unread.

A still whose card fixes no way about is wound either way at every distance, and takes whichever way
sits easier (`is_either_way`). Those are the frames of the standard diagram turned half a turn,
which draw the same picture turned either way and name no connection over. The card claims a frame
state and not a turn. For the single hold at half a turn, `simulation/answers.json` keeps where the
couple stand the way asked, and where they stand with either way free. The law below prints each
distance and its discomfort.

Verified by `test_rigid.nim`: the free way is never worse than the way asked, and is at ease. Red
first.

Rejected: to rank distances on a cheaper physics and sweep only the winner. That costs a fifth as
much, and does not rank them the same. Verified by `test_rigid.nim`. No distance carries a turn more
than one step further than the one chosen, and the couple are never offered a place inside each
other. The mirror law holds turn reached within one step, and what stopped it exact.

**A still is wound, and not built.** A card that draws the couple at half a turn or a turn and a
half draws a winding of the arms. No facing says that. Rejected: a still built at the facing. At a
whole turn, the couple then stand as at none, so the diamond reads as neutral and the swan as the
cross.

`walk.stood` turns the couple there from rest, at the pace of the walk itself, with the hands lifted
as they leave face to face. It then lets them stand, from the distance that sits easiest. Verified
by `test_rigid.nim`. A still asked past face to face has every joined hand in its band. The diamond
crosses where the open does not. Both red first.

## Asks of the Reference

**The Reference is asked of the model cell by cell, and the answer is a claim until the Architect
confirms it.** `design/asks.nim` is one list of what every still card asks: which hands, how far
turned, and whose crown the hands go over. `design/modelled` reads it, answers each one, and writes
`design/modelled.json`. `design/rig` reads it and records each still.

Moving cards ask whether the couple carry the turn under one manner of the four.

**A card turns the dancer that it draws turning, and the hands go over their crown.** The simulation
turns one dancer on their own spot, and the partner keeps their facing. A planned turn also steps
the follow nearer or further, on the line between the two (Planned turn). So a lead who turns a
quarter has the follow at their side, and a follow who turns a quarter is still ahead. Who turns is
half of what a card asks.

An orbit keeps the walker facing the centre (rule 32). So the relation of the walker to the
connection never changes, and the dancer at the centre turns against it. Physically, an orbit is
the dancer at the centre turning the other way about. That is the reading of the Architect. The
connection goes round the dancer who turns, so the hands go over their crown. `asks.turner` holds
this one rule for stills and for moving cards.

The page walks each single-hand move clockwise for every manner, as its caption says, and the chain
by the sense of its manner.

Verified by `suites/test_asks.nim`, each law red first. Every single-hand card stands the follow
where its cell draws them, facing as drawn. The two cards of one cell turn one dancer. Every card
carries its hands over the crown of the dancer who turns. Every single-hand move ends where the walk
of its cell ends.

**A crossed pair fixes its way about.** A frame that names one connection over turns whichever way
puts that one over, as the chain names its frame states (`route.armOver`). Its drawing is the same
either way about, because the drawing puts the named connection over whichever way the couple
turned. Rejected: a crossed still asked either way about, which can stand it in the mirror crossing
of its card.

Verified by `suites/test_asks.nim`, both red first. A09 is the D05 of the chain, and A11 its D03.
Every crossed still lays the connection that its card names over, at the crossing of the lead. That
crossing is the one nearest the lead along both connections.

**A still that answers a crossed card lays the connection that the card names over.** The search
for a still keeps only a pose that crosses the arms of the lead as the card draws them
(`walk.standsAt`, `walk.plannedStill`). Each card names the arm of the lead on top in `asks`
(`over`), and a card that draws no crossing names none. A reflected twin names the other arm. The
search reads the crossing as the law reads it (`read.crossings`). So a pose that crosses nothing, or
crosses the other way, is another frame state than the card draws, and does not answer it.

A wound frame of two connections names its arm by its wind, as the chain does (`route.armOver`).
So A16 and A17 name what C05 and C03 name, and each pair is one question. A frame that names its
own connection over winds whichever way puts it over, so its wind names that same arm.

Measured 2026-10-04, under the smaller face. Nearest to ease, C03 and C05 stand 0.44 m apart at a
discomfort of 0.036, and cross nothing. Crossed as their cards draw them, they stand 0.36 m apart at
a discomfort of 0.064. Rejected: the easiest pose, whatever it crosses, which showed C03 and C05
with no crossing. Verified by `suites/test_asks.nim`: the law of the crossed still above fails on
C03 and C05 where the search keeps any pose. It fails on A16 and A17 where they name no arm, and so
does the law that one picture is one question.

The page counts turns clockwise seen from above, and the simulation anticlockwise.
`toTurnsSimulation` flips every twist in one place, before the simulation answers, for every card
and not for the chains alone. Each sense is a type of its own (Turns of the simulation). So a turn
of the page in a slot of the simulation fails at build time. Verified by `suites/test_asks.nim`:
one picture is one question whichever section draws it, A16 being C05 and A17 C03, red first.

The questions are answered on every core at once. Each worker lists the questions for itself and
builds its own worlds. The engine keeps its worlds in one table that it neither locks nor guards, so
to make and destroy them is locked in `simulation/rigid` (`LOCK_WORLDS`). Unlocked, two threads took
one slot for two worlds, and the verb died of an illegal instruction inside the engine every other
run.

Every cell of the Reference carries the badge of the simulation beside that of the Architect. It
reads *not modelled* where the simulation reaches no pose. It reads *unconfirmed* where the
simulation reaches one that the Architect has not yet held against their own body on the viewer.
It reads *modelled* only once they have, by name in `CONFIRMED` beside `APPROVED`.

A confirmation is of one still, so a confirmed cell whose still moves comes out of the list. The
badge sits outside every drawing and moves no snapshot. What the simulation reaches today is counted
off the built page, rather than written here. The A cards, A01 to A17, are confirmed, at the stills
of `4a0ff5fe2` (#1270). The B cards, B01 to B28, are confirmed, at the stills of `fc48a1b34`
(#1400). Each other cell waits for the Architect to hold its still again (#440).

**The two badges of a card stand in a row of their own above its drawing.** That row wraps, so no
badge covers a hand, however long its word is. On the rig viewer a drawing is 130 px wide, and
*modelled* and *approved* do not fit side by side there. Cost: each card is about 23 px taller, or
41 px where its row wraps. Rejected: badges over the top corners of the drawing. They covered part
of each of the 107 drawings.

Verified by `tools/drive/badges.ts` on the Reference and on the viewer, at 390 and 1,280 px. It
reads each page as it stands, and then with the longest words on each card. It fails on the page
that has badges over its drawings.

**Each confirmed cell is held to the still it was confirmed on.** `design/snapshots_confirmed.json`
holds a hash of the points of that still, in `rig.json`, for each ask of the cell. The build of the
Reference stops when a confirmed cell shows another still, or carries no snapshot. A reflected twin
answers to the still of the twin it mirrors. A twin that no other cell answers keeps its own still.

So two cells can share a snapshot. A03 and A13, A05 and A07, and A16 and A17 are mirror twins. In
A04 and A14, A06 and A08, and A10 and A12, the two cards have stills with equal points. B01 and B22
each show the still of A05 four times, so they share a snapshot. B08 and B15 each show the still of
A03 four times, and share one too. Each other B card pairs with one card, whose stills it holds in
reverse order, as B02 with B25.

`tools/build.nim confirmed` writes the snapshots from the built page, as `snapshots` does for the
drawings. To run it again would hand the confirmation to the new still, so it runs only when a cell
is confirmed. Cost: a change that moves a confirmed still fails the build until the Architect sees
that still again.

Verified by `suites/test_marks.nim`, which builds the Reference. Red first, by
`nim r tools/build.nim pages` on 2026-12-12: another hash for A05 or for B05 stops the build, and so
does no snapshot for B01. The check runs on each confirmed card.

**The stills that the C cards show stand as they are, and a watch reports each move (#611).** The
Architect approved C01 to C07 at a first look, and they are not confirmed. Every law holds their
moments as it holds any other. `design/snapshots_watched.json` holds each capsule end of the still
that each of these cards shows, as the rig viewer shows it. So a twin card holds the still that it
names, mirrored, and a card that comes to show another still moves too.

A move past 1 mm fails, and names the card, the capsule, the end, the move and the verb. A card
whose still comes to hold no pose, or to hold one, is named the same way. `tools/build.nim watched`
writes the snapshot again, by hand, in the pull request that moves the stills. So its diff shows
each end before and after, and it never runs to quiet the watch. Verified by `suites/test_asks.nim`.

Cost: a still where no pose holds stops the build of the driver itself, because
`design/reference_page.nim` reads the points of every still at compile time. So the verb cannot
write such a still until that changes.

Two joined pairs of one still may stand close, and may touch. Only pairs that hook or tangle are
connected or interlocked. So A10 stands, where the two pairs almost meet over the head, as the
Architect ruled.

A09 and A11 draw the same-name pair face to face. Rule 31 of the project itself says that there its
two connections cross, one over the other. The pair rests `Face-to-back`, because there they run
parallel and cross nothing. Wound face to face from `Face-to-back` as the card says, the model
stands them at ease, one connection over the other. That agrees with the rule, and is not a number
bent toward the page.

Sections B and E being whole is a weak result. Every card in them is held above, where a single
hold sweeps free past two turns, so they test the model hardly at all. The cards that discriminate
are the chains under twist.

## Rig viewer

**The viewer draws what the engine collides, beside the card it answers.** `design/rig` records
every still and eight sweeps as capsule ends that the engine reports, at the radius it collides on.
`design/rig_page` lays every still card of the built Reference beside the still of the
simulation for it. That card is the drawing, the badges and the caption, cut from the page itself,
so what is compared is what was ruled on. It is one list of entries, walked by two buttons or the
arrow keys. The drawing of the Reference sits next to the joint readouts on the stage.

**One module names the file of the recording (`design/rig_recording`).** `design/record` writes
the recording to that path, and every reader reads it from there. Neither `rig_page` nor
`tests/test_said` imports `design/rig`, since in `rig_page` that import compiles the engine, and
`test_said` runs on JS. Rejected: a copy of the path in each reader, which can drift from the file
that the verb writes. Cost: one module for one constant.

A cold compile of `rig_page` took 1.57 s twice with a copy of the path, and 1.62 s and 1.57 s with
the module. Neither compiled a C file of `simulation/`. A probe that imports `design/rig` beside
the page took 9.17 s and 3.61 s, and compiled the C of `simulation/`. Measured on 2026-12-11 with
Nim 2.4.0 and gcc 13.3.0, on 4 cores of a 2.1 GHz Xeon at a load of 0.5 to 0.7.

A reflected twin card is the still that its mirror twin keeps, mirrored, as `design/rig_page`
folds it in (Mirror twins).

It is orthographic on purpose, so the outline of a capsule is exactly a stadium. Order is the
painter's, by depth. Each capsule is cut into pieces no longer than 40 mm, and each piece is ordered
by the depth of its own middle (`drawOrder`, `DAB`). Rejected: a whole capsule ordered by its nearer
end. It paints a hanging arm over the torso, and from near overhead the arm shows through the torso.

Hue is side, and shade is whose. Each body is lit from its own front (`litAt`, `mixColours`). The
side toward where the dancer faces is light, and the other side is dark. A body that faces the eye
is light all over.

The gradient runs square to each piece (`lightAcross`). Rejected: a gradient along the facing, which
shows stripes on a torso where pieces meet. Rejected: a floor chevron or a shoulder line for facing,
which the Architect rules noise. So facing is read from the body itself.

**The viewer reads its colours once for each scheme.** It reads them from the custom properties of
the page at start, and again at each change of scheme (`readInks`). Then it draws the stage, the
readout and each thumb again. Rejected: a read of the style at each piece, at each tick and at each
drag. Each such read asks the browser for the style of the page again.

**The viewer draws first, and listens for a change of scheme after.** So no failure to listen stops
the first draw. It listens for the `data-theme` of the page first, then for the scheme of the
system (`onSchemeChange`). That query offers `addEventListener` in a current browser, and
`addListener` alone in Safari before 14. So the viewer calls the one that the query offers, and
calls neither where it offers none.

Verified by `test_said.nim` for the call and the handler that it runs, over each shape of the query.
No suite drives the viewer in a browser, so two placeholders there skip. Verified by hand in
headless Google Chrome for Testing 158.0.8127.36, through Playwright, on 2026-12-11. One run took
`addEventListener` off each query, one took `addListener` too, and one made `matchMedia` throw. In
each run the stage and each thumb drew at start, and a change of `data-theme` drew them again. A
change of the scheme of the system drew them again where the query offers either call.

The body takes each stop of its gradient from a table of 256 steps, from shade to light
(`initShades`). A light between two steps takes the nearer step (`level`). So each channel is within
one unit of the exact mix. Verified by `suites/test_drawn.nim`: each step is the exact mix, and each
light between two steps is within one unit of it. A floor in place of the nearer step fails that
law.

Verified by hand in headless Google Chrome for Testing 158.0.8127.36, through Playwright, on
2026-12-11. The probe read the stage and the first five thumbs at the first moment, in each scheme.
It compared them with a page that mixes each stop exactly. The stage moved by one unit at most where
opaque, in both schemes, and so did the thumbs in the light scheme. The dark thumbs have no
reference, since that page never drew its thumbs again on a change of scheme.

A capsule of no length, such as the face, which is a sphere, is filled as a disc. It is not stroked
as a line of no length (`drawn`), because browsers disagree on what that is. Chromium draws the
round caps as a disc, and WebKit draws nothing. Seen in WebKit on A07, on the phone of the
Architect, 2026-09-18. Its length is read at the tolerance, at the scale of one metre, so two ends
that part by rounding alone make a disc.

Verified by `suites/test_drawn.nim`. A capsule of no length is a disc. An arm hanging beside a torso
is painted behind it where it is behind. The front of each body is lighter than its back. Light runs
across each piece and never along it. The first two and the last were red first.

Verified by `suites/test_drawn.nim` too: a capsule whose ends stand half the tolerance apart is a
disc, and twice the tolerance apart is a stroke. Red first on 2026-12-11.

**The caption says how far apart the couple stand at the moment shown.** It reads the distance
between the axes of the two dancers off where the recording has each stand then (`apartAt`). A walk
keeps one distance, and a planned sweep moves the couple as the plan has them (Planned sweep).
Rejected: the distance where a sweep starts (`apart`), which is wrong at most moments of a planned
sweep. Verified by `test_said.nim`, which reads every moment of `design/rig.json` through node. Red
first: 338 of 788 moments said a wrong distance, each in one of the two planned sweeps.

**The verdict of a still says how the simulation reached it.** The verdict of a wound still says
that the simulation wound the couple from rest and let the pose settle (`walk.stood`). The verdict
of a planned still says that the simulation planned every arm, and that the engine stood each moment
of the plan. The viewer reads which kind a still is from its mark `planned` in `design/rig.json`
(Planned turn). A reflected twin card keeps the mark of the still that it mirrors (Mirror twins).

Verified by `test_said.nim`, which runs the caption of the viewer over every still that the page
shows, and reads each verdict back. The caption writes into the document that `std/dom` keeps for
node, so the law needs no browser. Red first: the nine planned stills that the page shows said that
the couple was wound from rest.

**The laws of the sweeps read `design/rig.json` alone (Architect, issue 651, 2026-10-20).** Those
are the laws of the edge, the face, the hands, the planned sweep, the step, the leap, the elbow and
the band. Rejected: a recording of both ways of every hold at every level, which no page reads, and
which each change to the physics records again.

Cost: these laws read no way of a sweep that the viewer does not play. Those are 13 ways:

- the negative way of L-l, L-r and L-l.R-r, held low, high and above;
- the positive way of L-l and L-r, held low and high.

The ways of R-r and R-l reflect those of L-l and L-r, and the negative way of L-r.R-l reflects its
positive way (Mirror twins). So the law of the edge reads 7460 fewer arm-moments, and the law of the
hands reads 733 fewer moments. Counted 2026-10-20 at `2c6c9b62`. No floor holds how far the plan
carries a way that turns negative (`TURNS_PLANNED`). The laws of `tests/test_rigid.nim` read both
ways of the single holds held above, walked alone (`simulation/answers.json`). The report prints
how far the walk carries each way, and no law reads its numbers.

**On the Claude host, a layer over the view takes the drag and the wheel** (`rig_view.surfaceDrag`).
The host reads back each canvas that it finds under a press, which can hold a frame
(`CONTRIBUTOR.md`, Pages and assets). It finds none that takes no pointer event. Off the host, the
canvas takes them itself, since nothing reads it there.

The layer lets no text be selected from it, as a canvas starts no selection. Without that, a drag
that leaves the view selects the text beside it. The browser then takes the next drag for a drag of
that text, and the view never lets go.

Verified by `tools/drive/drags.ts`, which `drive` runs with a real mouse and a finger, with a
stand-in `window.claude` and without. What the layer saves here is unmeasured. At rest, the page
looks the same as without it, on both, at 390 and 1280 px. That is by a probe outside the tree in
Chromium 159, 2026-12-26.

The canvases of the cards keep their pointer events, since none of them takes a drag. Cost: on the
host, a right click on the view offers no image to save. That is inferred.

## Against the floor

**Against the floor, which is the Architect's.** The floor says that everything gets a whole turn
before it blocks, except a low wrap, which gets half. Nothing is tuned to it. Every change is argued
from the rig or from a ruling of the Architect.

`simulation/verdicts.md`, section The floor's claim, prints each claim of the floor beside the
answer of the simulation and what stops it. So a gain and a regression are both seen. A recording
can move any row, so this record cites the report and does not restate it. Where a row disagrees
with the floor, the ruling is the Architect's.

Held above, nothing stops either single hold within a whole turn, either way. Those are the rows of
the floor held above. Verified by `test_rigid.nim`, test "held above, nothing stops single hold
turning". No law holds the rows held low and high, which the report prints alone.

**Verdicts are an instrument run, assumed current.** `simulation/verdicts.nim` asks the simulation
what the sheet asks. It writes `simulation/verdicts.md` in the words of the sheet, through one
visible translation table, wrapped at 100 columns. The chain rungs there are wound to, as stills
are.

No test compares the kept readings with the physics. So the report is current as of its last run,
and stale until it is run again. It is run again in the same delivery as any change to the model.
A law holds the report to the readings that it renders from (Kept answers).

**The crossing reader gives one answer at a knife edge.** `read.crossings` counts where two
connections cross in plan. Two segments cross where each has the ends of the other on opposite sides
of its line. A point within `ON_LINE` of a line counts as on its positive side.

So a vertex that two segments share counts for one of them alone. An arm laid along the other
crosses it once, where it leaves to the far side. Rejected: an intersection read from the two lines
alone, which counts a crossing at a vertex of both connections four times.

Verified by `test_read.nim`, test "crossing reader gives one answer at knife edge". A crossing at a
vertex of both connections reads as one crossing, and so does an arm laid along the other. Each
reads the same in every one of `TRIALS_JITTER` seeded trials, with each point moved up to 1e-13 m in
plan.

## The swan

**The carried walk does not reach the swan, and a planned turn does.** A planned turn reaches the
four swans, which the walk does not (Planned turn). What follows is why the
walk gives short. It is the reason that the planned turn exists.

The corpus law in `test_rigid.nim` holds every still it walks to a discomfort of 0.1 (`AT_EASE`).
That is two degrees of a twenty degree ease. It walks both chains from cross to cross, and the
same-name chain either way about at half. It walks the free frame Face-to-back too, and the single
hold at quarter and half. It stops at the cross. Every other still that the walk holds stands at
ease, or within a fifth of an ease at its worst joint, measured 2026-09-18.

Turned as `walk.stood` turns a still to its facing, the swans give short. The cross-name gives at
0.22 to 1.00 of a turn, from each of the 50 distances that `walk.stands` offers. At 35 of them the
hands sit outside their band, mostly under it. At 14, the arms of one dancer cross above the elbow.
At the last, an arm meets an arm.

The same-name stands at rest from 45 of those distances. D01 gives at 0.04 to 0.50 of a turn, and
D07, turned the other way, at 0.06 to 0.90. Each time, the arms of one dancer cross above the elbow,
or the hands sit outside their band. Under the rule that rests the hands at mid torso facing, the
walk stands no diamond either. Measured 2026-10-09 at `e1dfe66`, by a probe outside the tree that
turns each swan as `walk.stood` does.

The film of the cross-name in that probe shows why. Hands are carried at the lower edge of the band,
45 mm over the crown, which is one radius of an arm (`HUMAN.band`, `HUMAN.limb`). That leaves no
room for a forearm to cross above the head. From 0.76 m out, the hands stay there until they sag
under the band, and no forearm of the follow passes over the head. Nearer, at 15 of 20 distances, a
hand is carried above 1.80 m, and a forearm of the follow crosses over the head at 9. There the arms
of one dancer mostly cross above the elbow.

Carried a hand's breadth higher, or on up through the band, the cross-name swan winds to 1.14 and
the same-name gives early by twist. Those lofts are assumed. The Reference draws the two joins of
the swan at one point, one pair under the other. The two pairs of joined hands gathered together
over the crown that way winds the cross-name to 1.34, with the follow's collarbone at its end.

Eight one-line changes on the lofted model were each measured on both swans at four distances, with
five held stills as control. None stands a swan. A stiffer tie and a finer step carry the
cross-name furthest, to 1.16 and 1.32, with hands parting or the follow's wrist at its cone. A wider
wrist cone and a firmer draw carry the same-name furthest, to 1.42 and 1.38, arm against arm. A
softer collarbone, wider extension or a stronger loft lose a diamond.

Rejected outright: the arms of the lead passing through those of the follow. That reached the swan
by letting two arms occupy one place.

## Planned turn

**A turn that the carried walk does not reach is planned, and the engine stands the plan.** The
carried walk moves the arms only by weak pulls on the hands. So an arm caught on a head or on
another arm stays caught. A dancer chooses the whole arm, and so does the plan. It chooses the
collarbone, the roll of the shoulder, the elbow, the wrist, the waist and where to stand.

Every turn of the Reference is led over the head (#375). Face to face at rest, the hands come down
between the bodies.

`simulation/plan.nim` plans the arms of both dancers a fiftieth of a turn at a time (`STRIDE`). At
each moment it takes the pose nearest to ease, close to the last pose, that keeps five things.

The hands stay joined. Every capsule stays 20 mm clear of every other (`clearance`). Each joint that
the judge stops at stays six degrees inside its end (`margin`), and each waist and collarbone stays
within its range. Each upper arm stays the same six degrees inside the edge of the shoulder, read in
both cost paths from one term (`ArmPlaced.outside`, `marginsArm`). The joined hands stay 30 mm
inside their band (`room`). They turn against each other no further than their grip lets, with the
same six degrees to spare (`gripBroken`, Planned grip).

Each face is a capsule of the plan too. The arms and the girdles of the partner keep clear of it,
as in the engine. Verified by `test_plan.nim`: the plan pairs each face with every capsule that the
face of the engine meets.

The plan keeps the elbow rule of the judge too (Rigid body engine). It adds a cost where the upper
arm of a dancer comes within 1 cm of their other arm (`CROSS_ROOM`). The cost is nought at the end
of the elbow, and it grows over one radius of an arm. So an arm that lies just before the elbow
costs nothing. It adds a cost where the elbows of a dancer come within 1 cm of the order that the
judge holds (`ELBOW_ROOM`).

For an arm on an upper arm, the room under the limit of the judge is the 5 mm slop of the engine
(`CROSS_ROOM`). For the order of the elbows, it is 1 cm (`ELBOW_ROOM`). Verified by `test_plan.nim`:
the cost of each step that the planner keeps is the plain cost, to the last bit, with these terms in
it.

The plan is geometry alone. It uses the capsules, the ranges and the bands of the engine and the
judge. It reads each bound of the judge by name. These are the sag and the room over a band (`SAG`,
`OVER`) and the rise (`RAISE`). They are also the window of facing (`FACING`), and where the couple
may stand (`CLEAR`, `SPREAD_STANDING`). So a change to the judge moves the plan with it.

So the engine meets nothing that the plan did not keep clear. No point of an arm moves more than 60
mm between two moments (`leap`), which is less than the thickness of an arm. `walk.replay` stands
each moment afresh (`standAt`), so between two moments only the leap bounds where an arm goes.

The plan also keeps the arms 40 mm clear where it can, at a cost (`ROOMY`, `slack`). It holds the
hands at the `Torso` band until the couple are a fortieth of a turn from face to face. That is twice
the window of the judge (`FACE_WINDOW`), so the hands are down when the judge reads them.

When the plan stops, it goes back some moments, moves the arms a little, and goes on. At each third
stop it goes back to the last moment that the couple faced each other. It arranges the arms again
there, and then goes on. The way down into facing decides the way up out of it.

**The engine stands every planned moment, and the judge is the one of every still.** `walk.replay`
stands every body where the plan has it at one moment, with nothing moving (`standAt`). It aims
every joint at the plan, lets the engine take two steps to find every contact (`STEPS_STAND`), and
judges (`gives`). Then it takes the next moment. A planned moving card holds where the engine stands
every moment of its plan. A planned still must also hold after the pose settles at its end
(`SETTLE`, `should_stand`).

Each moment is stood afresh from the plan, so the engine judges the plan itself. Sprung after the
plan instead, the answer turned on the drift of the springs. D01 and D07 held or not
on the last bit of one sum.

The lead's turn of the same-name chain to its swan gave at 0.46 to 1.11 of a turn, sprung. It gave
in every style whose plan reached the swan. Stood a moment at a time, with the gap to a palm read
true, every such plan held: 4 of 8 tries each way. Measured 2026-10-02.

The plan holds every capsule clear at each moment, and no point leaps further than its style lets
it between two moments. So the replay judges a path, and not a list of poses.

**Each moment that the engine stands, it aims every joint at the plan.** `steer` aims every joint
with a spring of 30 hertz (`STEER`). The wrist spring is three times as stiff, because the hand is
the lightest link (`WRIST_STEER`). While the couple are steered, the lift, the draw, the weight of
the elbow and the ease torques are off. The plan already holds what they do. The walls past the end
of each swing stay on.

Rejected: the engine sprung after the plan through the whole turn, as a second way to judge a path.
Its answer turns on the drift of the springs (above), and no card reads it. So the simulation holds
no code for it, and no law.

**A planned still stands in the easiest plan that holds.** The planner tries sixteen styles
(`STYLES`). A style sets how hard the two joined pairs are drawn to one point. It also sets how hard
each moment is held near the last, and one of four starts at rest. A hold that is its own mirror
image also tries the mirror image of the plan for the other way about (`mirrored`). A still that
fixes no way about tries both ways.

The engine stands every plan, and the rig viewer shows the one that holds nearest to ease
(`walk.plannedStill`, `seen.still`). The search ends early only at a plan at ease, which no other
plan betters. `design/rig.json` keeps the discomfort of each plan that it tried, and null for a plan
that gave (`tried`). The viewer shows the still alone, and not its discomfort. `design/modelled`
asks only whether a plan holds, so it stops at the first (`isPlannedHolding`).

Cost: a still short of ease stands every candidate. In the full recording of `f39968a8` on four
cores, with four jobs at once, D01 took 383 s, C01 358 s and C02 225 s. With the plain cost on
2026-10-03, they took 12,688 s, 10,856 s and 3,152 s. C07 and C06 take the stills of C01 and C02,
reflected (Mirror twins). D07 rests face to back, and took 29 s, because it plans the 32 paths of
D01, which the run keeps (Kept answers). Measured 2026-10-04.

Rejected: the first plan that holds. It stood C06 with the waist of the follow at its end,
discomfort 1.00, where another path of the same style held at 0.19. Measured 2026-10-03. Verified by
`suites/test_asks.nim`: each still stands at the least discomfort of all that it tried, and a still
short of ease tried every candidate.

**The gap to a point is read from the nearest point of each segment.** The planner holds each face
as a point with a radius, as the engine does. Verified by `test_plan.nim`, red first.

`vector.closest` read the gap from the start of the other segment when that segment was a point. A
palm was a point then. A plan of the drawn D01 kept 5.8 cm between a palm and a forearm, where the
palm sat 5.4 cm inside it. The engine stood that palm 4.3 cm inside the forearm and gave.

The planned turn answers cards that the walk does not, the four swans among them.
`design/rig.json` marks seven stills `planned`: A11, C01, C02, D01, D03, D06 and D07. C06 and C07
take the stills of C02 and C01, reflected (Mirror twins). Which moving cards the plan alone answers
is unmeasured on this physics.

**No plan inside the edge carries the lead's turn of the same-name chain past 0.71 of a turn.** In
each of the 16 styles and their mirror paths, the plan of +1.5 stops between 0.37 and 0.70 of a
turn. With the edge kept at no margin, it stops between 0.38 and 0.71. So do the plans of -1.0 and
-1.5. Measured 2026-10-11 by a probe outside the tree.

With the edge left out of the plan, plans reach +1.5. From about 0.42 of a turn they raise both
upper arms of the follow up and behind the head. By 0.65 of a turn those arms lie up to 57 degrees
past the edge, and by +1.5 up to 90. The engine stops each such plan by swing.

The walk carries one way of that turn, the positive one, to 0.70 of a turn, from 0.54 m. There
the left wrist of the follow stops it. The walk carries the other way to 1.5 turns. Measured
2026-10-12 by a probe outside the tree, on the physics of this tree. So `design/modelled.json`
answers +1.0 and +1.5 no, asked as the turn of the lead and as the orbit of the follow.

**The edge refuses the cards of that turn to +1.0 and +1.5 (#611, D1).** The Architect ruled that a
card that the edge stops is refused, once a better wall is tried for the two cards at +1.0. No wall
carries +1.0 except by chance (Wall at the seams). So the law names six refused cards, each with
its reason (`CARDS_REFUSED` in `suites/test_asks.nim`):

- `pw_la_4` and `pw_fo_4`, the turn to +1.0. No plan inside the edge passes 0.71 of a turn, and no
  wall that was tried carries the walk there except by chance;
- `pc_la`, `pw_la_5`, `pc_fo` and `pw_fo_5`, the turn to +1.5. The plans that reach it lift the
  upper arms of the follow behind the head, up to 90 degrees past the edge.

`la` is the turn of the lead, and `fo` is the orbit of the follow, which asks the same
(`asks.turner`). The Reference reads the same answers. It shows not modelled on G03 and G05, and on
the last two steps of G04 and G06, and on no other cell. Read by a probe outside the tree on the
copy of the Reference that the suites write, 2026-10-12.

The plan of D07 that `design/rig.json` keeps puts the couple 0.52 m apart. It holds its two joins
0.17 m from each other, at 1.26 m and 1.30 m, in the upper third of the `Torso` band. Measured on
2026-11-03.

**No planned still stands at an end, and none is at ease.** Discomfort is nought at ease and one at
an end. In the easiest plan that holds, D03, A11, C02 and C06 read 0.01. D06 reads 0.50, D01 and D07
0.68, and C01 and C07 0.70. Measured on 2026-11-03 from `design/rig.json`.

The discomfort of D06 is a waist: the follow turns the chest 32.5 degrees against the hips. Read off
the facings in `design/rig.json` on 2026-10-11, by a probe outside the tree. The discomfort of each
swan is a wrist of the follow. It is the left in C01 and the right in D01, and mirrored in C07 and
D07. Read on 2026-11-03 by a probe outside the tree that plans each swan as the recording does
(Planned swan).

Rejected: to let the arms settle toward ease at the end of the turn, a leap at a time. With the
engine sprung after the plan, that took C01 from 0.56 to 0.53 and left D07 as it was.

The spring is 30 hertz because of what was measured on D07 on 2026-10-01. At 15 hertz the engine
gave by twist at 1.47 of a turn. At 25, 30 and 40 hertz it stood, with a discomfort of 0.33 to 0.34
at the extension of the left shoulder of the follow.

Rejected, each measured on the cards that the walk does not reach, on 2026-10-01:

- torque that holds the twist of each shoulder to the plan, at 30 and 100 newton metres for each
  radian. C01 gave at the same moments as without it, and D07 gave at 1.26 of a turn, not 1.46;
- a softer spring on the arms of the follow, a tenth and three tenths of the spring of the lead.
  C01 gave between 0.60 and 1.37 of a turn, by an elbow, a swing, a wrist or span;
- arms with no friction. The plan of C01 stopped at the same moment, and D01 gave at 0.96 of a turn,
  against 0.98 with friction;
- two times the engine steps for each moment. D07 gave at the same moments, 0.71 and 1.31 of a turn;
- capsules of true size in the plan alone, 33 mm for the forearm and 16 mm for the palm. Each plan
  of the same-name swans then stopped at 0.59 to 0.70 of a turn. With the capsules of the engine,
  the same plans went to 0.71 to 1.17. That was measured with the gap to a palm read wrongly.

Verified by `test_plan.nim`. The engine stands every joint where the plan places it, and reads the
plan back, within 0.1 mm over 128 poses. A third of them are at rest. The others are 0.3 of a turn
past rest, turned by the follow or by the lead.

The mirror image of a plan stands every point at its reflection. A planned turn of the cross-name
chain to its cross keeps the hands joined, the capsules apart and no point leaping. The engine
stands each moment of that turn as the rig stands it (`walk.replayed`), then stands at the cross.

Each law failed on a break made on purpose. The breaks were the lift read back with the wrong sign,
and a sign kept in the mirror. Others were the joined hands left out of the plan, and the shoulder
aimed outside its rest frame. The last was the bodies placed turning the follow whatever the plan
turns, which put a point 1.25 m off the plan.

`suites/test_asks.nim` holds that the simulation models every card that the Reference draws, except
six that the edge refuses and two of Planned swan. It also holds that each refused card stays
unmodelled, so a change that models one lifts its refusal. 223 of 231 are modelled, read 2026-12-03.

## Planned swan

**A swan is planned to wind one pair round the other, which runs straight through it, as its card
draws.** The card draws three crossings round a straight connection (rule 31). The facing at the
swan sets which pair runs straight (Rules of the chain). So a still of a swan holds only where it
crosses three times in plan (`walk.isSwanDrawn`). Its straight pair must also wind on itself less
than the other, and run no further in plan.

How far a pair winds on itself is its writhe (`vector.writhe`), read from shoulder to shoulder
through the join of the lead. A hoop round a straight line winds, and a line in one plane winds
nowhere. How far a pair runs in plan is in lengths of the straight line between its shoulders
(`vector.runInPlan`). Where its two shoulders stand within tolerance of one point in plan, a pair
has no run there, and no swan is read as drawn. The shoulder girdles of two dancers collide, so
their two shoulders are not expected to stand so.

Verified by `test_read.nim`, suite "Internal: How far one connection winds and runs", over 1000
seeded polylines for each law of the run. Verified for the swan by `test_rigid.nim`, which reads no
swan where the shoulders of a hoop stand within tolerance of one point in plan. It reads a swan
where they stand twice the tolerance apart. Rejected: a hoop with no run read as the one that runs
furthest, the limit of its run. Cost: the reading jumps at the tolerance, from a hoop past any pole
to one that runs nowhere. The girdles collide before that, so no record is expected to reach it.

**Left to itself, the planner hands the hoop to the other pair at each half turn.** At the wind of
C01 and D01, its last half turn gives the hoop to the left pair of the lead in both chains. That is
the ruled hoop of C01, which stands Face-to-back, and the wrong one for D01, which stands
Face-to-face. So every plan that held D01 wound the left pair, at writhe -0.51 to -0.75, where the
right pair wound -0.08 to -0.19. Every plan that held C01 crossed twice in plan. Measured
2026-11-03 over the 32 plans of each still, by a probe outside the tree.

So past a whole turn, the planner draws the hoop round the pair that runs straight (`plan.HOOP`).
It weighs how far the straight pair winds past the hoop, less 0.3 of a turn, squared, at weight 100.
The mirror path draws the hoop round its own straight pair, which is the other arm. The law of the
planner's cost holds this term to the plain cost, to the last bit (Planner's cost).

| Swan | Discomfort | Crossings in plan | Straight pair: writhe, run | Hoop: writhe, run |
| --- | --- | --- | --- | --- |
| C01, before | 1.00 | 2 | +0.01, 1.60 | -0.45, 3.36 |
| C01 | 0.70 | 3 | +0.03, 1.92 | -0.33, 3.42 |
| D01, before | 0.80 | 3 | -0.54, 2.19 | -0.19, 1.69 |
| D01 | 0.68 | 3 | -0.11, 1.96 | -0.70, 2.52 |

C07 is the mirror image of C01, and D07 that of D01. Read from `design/rig.json` by the law in
`test_asks.nim`, "every swan crosses three times round pair that runs straight, as card draws".

Rejected, each measured over the 32 plans of D01 on 2026-11-03:

- A pull of the straight pair toward a straight line in plan, at weights 5 and 20. The couple stood
  0.84 to 1.14 m apart, and both pairs straightened. The left pair still wound more.
- A pull of the grip of the hoop to 10 cm under the grip of the straight pair, at weights 20 and
  200. The grips moved, and the left pair still made the hoop.
- A pull of the straight pair to run shorter in plan than the hoop, at weights 5 to 200. The right
  pair ran further without winding, or wound with the left arm over at the crossing of the lead, or
  crossed five times.
- The pull of this section from a half turn, at weight 20. No plan reached the swan.

**A chain swept over the crown winds its swan as the card draws it.** The rig sweeps each chain on
the way that turns positive, through the swan of C01 or D01 (Planned sweep). Its plan draws the same
hoop past a whole turn (`walk.plannedWay`). Each moment at the wind nearest the swan must stand the
swan as its card draws it (`walk.isSwanDrawn`). A path is cut before the first such moment that
does not (`walk.replayedWay`), because a still of that card holds no such pose. So the furthest way
that the rig keeps winds the swan of the card.

The rig names the swan of each chain by its hold alone (`rig.sweptSwan`), so the chains held high
and low name it too. They stop at 0.65 to 0.865 of a turn, before their swan.

| Sweep over the crown | Turn | Crossings in plan | Straight pair: writhe, run | Hoop: writhe, run |
| --- | --- | --- | --- | --- |
| Cross name, before | +1.4925 | 2 | +0.04, 1.49 | -0.62, 3.26 |
| Cross name | +1.4975 | 3 | +0.02, 1.87 | -0.33, 3.33 |
| Same name, before | +1.4900 | 1 | -0.13, 1.45 | -0.07, 1.50 |
| Same name | +1.4925 | 3 | -0.15, 1.55 | -0.40, 1.75 |

Read from `design/rig.json` by the law in `test_asks.nim`, "every chain rig sweeps over crown winds
its swan as card draws it". The law asks each sweep to reach its swan, and reads each moment at the
wind nearest it. It read the rows before on the recording of `40bee07a`, where it fails, on
2026-11-19.

Near its swan, the same-name chain stands one joint at the end of its range (`rigid.roomAt`). That
holds at each moment read from +1.458 to +1.523 of a turn. Measured 2026-11-19 by a probe outside
the tree.

Cost: the same-name chain swept over the crown stops at 1.6625 of a turn. A plan that names no swan
carries it to 2.5. The cross-name chain goes to 1.71, where a plan that names no swan stops it at
1.5275 (Planned sweep). The floor of the same-name chain is 1.6625, as the Architect ruled on #976
(D1). So the law of the floors does not read +1.78, the regression of `bc656d30`, as short.
#1207 seeks a plan past 2 turns.

The search of the planner ends the furthest plan of the same-name chain, and no joint does. Past
the swan, that plan failed 25 times between +1.57 and +1.67, then stopped (`plan.planPath`). At
each failure of that plan, every joint stayed inside its margin. Joined hands up to 11 mm apart,
parts inside their clearance and hands out of band stayed above the limit of 1 mm² (`plan.KEPT`).

More search does not carry it further. With 200 failures allowed, that plan ended at 0.665 and the
next at 1.0675, since each back-off removes more moments as failures add up. Measured 2026-11-27 by
a probe outside the tree, on styles 1 and 11.

Rejected, each measured 2026-11-19 by a probe outside the tree:

- The hoop with no cut at the swan. The furthest way of the cross-name chain then crosses twice at
  its swan. That of the same-name chain crosses five times, and stops at 1.6725.
- The hoop only up to the swan. The same-name chain then turns to 1.6675, and the cross-name chain
  to 1.6988. At its swan the same-name chain lays the right pair on top at all three crossings,
  where D01 draws right, left and right.

**A moving card that ends at a swan asks for that swan as its card draws it**, as the Architect
ruled on #976. The card names the pair that the still card of its swan draws straight
(`modelled.straightAtSwan`). It reads that pair off the wind of the page at its end, and not off the
turn of the dancer of its manner. Every manner reaches the same seven positions (rule 32), and two
of the four turn the chain the other way. A walk counts only where its moment nearest the swan
stands the swan as drawn (`walk.isSwanStood`).

A plan for such a card winds the hoop round that pair, as the sweep does. It counts only where it
stands the swan as drawn (`walk.isPlannedReaching`). In `pc_fa` the follow turns the same-name chain
on the spot to D07, which draws the right pair of the lead straight:

| Way to -1.5 | Moments | Right pair: writhe, run | Left pair: writhe, run | Counts |
| --- | --- | --- | --- | --- |
| Walk from 0.64 m | 76 | +0.79, 1.84 | +0.03, 1.20 | No: the right pair makes the hoop |
| Plan through the swan | 125 | +0.17, 1.70 | +0.46, 1.88 | Yes |

Measured 2026-11-26 by a probe outside the tree, and the table is the probe's alone. The law
"every moving card that ends at swan asks for swan its card draws" reads the pair that each card
names. It also reads the turns of each card where the follow turns, and counts each card that ends
at a swan. Verified by `suites/test_asks.nim`, in that law.

Of the 24 moving cards that end at a swan, 18 answer yes (`design/modelled.json`). Asked for
no swan, `pw_la_0` and `pw_fo_0` answer yes too. Each is the first edge of the same-name chain, and
ends at D01. No walk stands D01 as drawn there, and no plan through it carries the turn. Read
2026-12-03 in `design/modelled.json`. So the law of every card refuses the two, with a reason of
their own, as the Architect ruled on #976 (D2).

## Planner's cost

**The planner weighs a step of one freedom by what that step moves, and the cost is the same to the
last bit.** The solver finds its gradient by a step of each free freedom in turn. They are 39 of the
pose, and the depth of each held hand. In one plan of D03 on 39 freedoms, its gradients were 99% of
its 543,619 weighings, measured 2026-10-04. A step of an arm freedom moves that arm alone, from the
first link that the freedom moves. A step of how far apart the couple stand, or of either waist,
moves one body and no other.

So the planner keeps every term of the pose (`Reckoning`). A step places again only what it moves.
It reckons again only the pairs and joints that the moved capsules are in. Each sum then runs over
the kept terms in the order of the plain cost.

The planner does not reckon a pair whose two balls keep it further apart than every threshold,
because no sum adds it. A mask of the pairs near enough to add lets each sum skip the rest, in the
same order.

Verified by `test_plan.nim`, suite "Internal: Planner's cost". At 96 seeded poses, each step and a
long step of each freedom and back cost the plain cost to the last bit. Each of seven breaks made on
purpose failed it. Its holds of two hands name a straight pair, and its winds run to a turn and a
half. So it weighs the hoop of a swan too (Planned swan).

The paths of D03 and A11, in six styles and both mirror paths, are those of the plain cost, to the
bit. No law holds them. Verified on 2026-10-04 by a probe outside the tree, which prints every bit
of each planned path. It ran on the tree before this planner and on the tree with it. At `4e54fceb`,
which holds this planner, every kept file was the bytes of those of `9bbf656`, apart from its stamp,
verified 2026-10-04.

The first plan of D03 took 10.73 s, and 0.87 s with this planner on 39 freedoms, measured
2026-10-04. In a run of four planned
stills at once, rig D01 took 12,688 s with the plain cost on 2026-10-03. With this one, it took 544
s on 2026-10-04.

Rejected: a gradient from the derivative of each term. Its speed is unmeasured. It is not the
difference that the solver finds now, so every plan would move, and the Architect would judge every
card again.

**The solver keeps its last eight pairs of step and change in a fixed ring (`plan.solve`).** Each
pair keeps its sᵀy as the solver summed it when it kept the pair. The two loops of the direction
read that sum, and sum it again nowhere. So no iteration makes a list of pairs or of alphas. The
time that the ring saves is unmeasured.

Verified 2026-12-11 by a probe outside the tree, built by Nim 2.4.0 with `-d:danger` on x86-64. It
planned eight paths with the ring and with lists, and their 7788 values give one 64-bit digest. The
paths cover one chain, four styles, and turns at crown and torso. They do not cover a reset of the
ring, another hold, the band at the neck, or a couple stood away. The record of 2026-12-11 verifies
it too. Each recording in JSON equals its copy at `64fef8d8c`, before the ring, once each line that
holds `"stamp"` is dropped.

## Planned grip

**The plan holds how far past the wrist each held hand grips, and the engine stands each hand at
that depth (#440).** Each held hand has one more freedom in the plan, the depth of its grip
(`indexDepth`). It runs from the middle of the palm to the fingertips. A free hand holds nothing,
and it hangs relaxed (Body rig). The grip of the two that is held nearer the fingertips sets how far
two joined hands turn (`rig.gripFreedom`).

The engine sets each tie at the planned depths, and shortens each held hand to its grip
(`rigid.setTie`). It holds the cone of the grip within a quarter turn, where its swing is the tilt
of the plan to the last bit. The plan alone holds a wider cone, and the twist. The engine measures
twist about the second palm after the swing, and the plan as the angle between the finger lines.
With the palms tilted far apart, the two part by up to 35 degrees. A connection that nobody planned
holds at the fingertips, where two hands turn freely, so the engine sets no limit there.

Verified by `test_plan.nim`. Stood at each moment of the planned turn and sprung toward it for one
moment of walk, the engine parts no tie. With the twist limited by the measure of the engine, it
parted the joined hands by 0.84 mm. The engine shortens each held hand to the length of its grip,
within 2 mm, and holds the capsule that the couple records. Two hands held at two depths turn as far
as the one nearer the fingertips lets.

## Planned sweep

**Each sweep of the rig is planned moment by moment, as a still is planned (D5 on #375).** The
Architect ruled on 2026-10-04 that every still and every plan keep the elbow rule (Rigid body
engine). The same ruling asks for a plan of each sweep, moment by moment, as a still is planned. On
2026-10-08 the Architect ruled that the eight sweeps of the rig viewer must look comfortable frame
by frame. So `design/rig.json` keeps the planned way of each of its eight sweeps
(`walk.wayPlanned`). The report and the kept answers read the walk alone (Open questions).

**The rig keeps the plan also where it carries a sweep less far than the walk.** That is how this
record reads D5: each moment of a sweep is a pose that stands as a still stands. The walk turns
`Chain, cross name · high` to 1.20 of a turn, and the plan to 0.8438. That walk leaps, crosses above
the elbow and leaves its band (below). Rejected: the plan only where the walk falls short of all
that a sweep asks. It kept six walks, and each of them breaks a law below.

Each way is planned toward 2.5 turns, whatever stops its walk (`plannedWay`). So the plan answers
every stop of the walk, and not only a hand that sinks (pull request 629, D1 of its notes). Each
style is tried in its order, own path and mirrored path, as a planned still tries them
(`pathsFor`). The engine stands each moment of each path afresh, and the judge of the still reads
it (`replayedWay`, `gives`). A path is cut at its first moment that gives. The furthest path is
kept, and of two as far, the earlier.

**The plan holds the joined hands in the band of the hold (`plan.bandAt`).** Held low, that is the
`Torso` band, 1.00 to 1.35 m, and held high, the `Neck` band, 1.40 to 1.50 m. At every wind, the
plan gives that band the slack of the torso band facing. That is 30 mm under it (`SAG`), and 50 mm
over it (`OVER`). The plan keeps the room of its style inside that slack. Held above, the band goes
from the torso band facing to the crown band away (Planned turn).

The key of each kept plan names its band (`walk.keyOfPlan`), so a plan at one band never answers a
question at another. Rejected: the band above at every level. A plan held low or high then lifts the
hands over the crown from a quarter turn away. So its path is not a path of the hold that the rig
shows. Seen 2026-10-25 by a probe outside the tree.

The plan also holds every upper arm six degrees inside the edge (Planned turn). So a planned way
keeps the hands in their band, and the arms inside the edge, by construction. Held above, its judge
holds the hands over the crown from a quarter turn going out, and from an eighth coming back.

The distance is free, because the plan places the couple at each moment. The rig writes where its
path starts, and the rig viewer says the distance at each moment (Rig viewer). Rejected: the
distance of the walk. There every style tried stalled, at 0.19 to 1.75 turns. Measured 2026-10-11 by
a probe outside the tree, on the physics of that day, and unmeasured on the physics of this tree.

The rig plans the way that turns positive alone, since no page and no law reads the other
(`walk.wayPlanned`). `wayPlanned` plans the way along its step, so a negative step plans the way
that turns negative. A step that turns no way fails at once. The plan reads only the sign of the
step, so an infinite step plans the whole way of its sign.

A twin reflects its own way, as a sweep does (Mirror twins). The rig stands each moment of the kept
path again from its plan (`seen.shown`), and marks the sweep `planned`. A planned way keeps no
moment that gave. So no sweep of the rig keeps the moment of a stop, and no law of the rig has such
a moment to leave out.

A way that ends short of 2.5 turns names nothing that gave, because no planned pose stands further
on. Every chain of the rig ends so, six of the eight sweeps. The rig viewer says "no plan carries
the turn further". Which stop such a way names is open (Open questions).

Rejected: a stop read off the terms of the plan. One solve past the end of the cross-name chain
broke several terms at once, each by about a millimetre. Those were hands apart, arms within their
clearance, and a hand under the edge of its band. Measured 2026-10-12 by a probe outside the
tree.

**A planned way can stand several poses at one turn, and the rig keeps each of them.** When the plan
stops, it goes back, poses the arms again and goes on (Planned turn). The rig keeps each such
moment, at one turn, and the rig viewer plays every moment.

**How far the plan carries each sweep, on the way that turns positive.** Each line gives where its
path starts, its moments and the winds that they stand at. It also gives how far the walk of the
report turns the same hold. Measured 2026-10-25 in `design/rig.json` and `simulation/verdicts.md`,
and the two chains held above 2026-11-19.

- `One hand, same name · above` turns to 2.5, from 1.169 m, in 139 moments at 139 winds. Its walk
  turns to 2.5.
- `One hand, cross name · above` turns to 2.5, from 0.966 m, in 218 moments at 135 winds. Its walk
  turns to 2.5.
- `Chain, cross name · above` turns to 1.71, from 1.123 m, in 149 moments at 106 winds, through its
  swan (Planned swan). Its walk turns to 1.26.
- `Chain, same name · above` turns to 1.6625, from 0.509 m, in 145 moments at 98 winds, through its
  swan. Its walk turns to +1.80.
- `Chain, cross name · high` turns to 0.8438, from 1.115 m, in 127 moments at 47 winds. Its walk
  turns to 1.20.
- `Chain, same name · high` turns to 0.65, from 0.670 m, in 51 moments at 35 winds. Its walk turns
  to +0.10.
- `Chain, cross name · low` turns to 0.865, from 1.105 m, in 145 moments at 50 winds. Its walk turns
  to 0.80.
- `Chain, same name · low` turns to 0.74, from 0.389 m, in 59 moments at 39 winds. Its walk turns to
  +0.48.

The cross-name chain held above stands by style 4, from 1.123 m, and the same-name chain by style 1,
from 0.509 m. `tools/build.nim floors` printed both on 2026-11-19 (`TURNS_PLANNED`). It planned
each single hand held above both ways on 2026-10-12, and the negative way of each reached as far as
its positive way. The negative way of each chain through its swan is unmeasured. Each way that the
rig keeps, held above, high or low, is a row of `TURNS_PLANNED`.

**Held low and high, the plan carries three of the four chains further than the walk.** Held low,
it carries them to 0.865 and 0.74 of a turn, where the walk turns them to 0.80 and 0.48. Held high,
it carries them to 0.8438 and 0.65, where the walk turns them to 1.20 and 0.10. D1 of #698 asks how
far a pair held low or high turns, counted from its rest. Its recommendation reads the walk, which
blocks both pairs held low between 0.48 and 0.80 of a turn. The Architect rules D1.

**Each chain held above ends soon past its swan.** No plan that winds the swan as drawn carries the
cross-name chain past 1.71 of a turn, or the same-name chain past 1.6625 (Planned swan). What ends
the cross-name chain there is unmeasured. Planned swan measures the same-name chain.

Rejected: a plan that names no swan. It crosses twice at the swan of the cross-name chain (Planned
swan). The edge of the shoulder stops it near 1.53 turns there, measured 2026-10-12 by probes
outside the tree.

**Three laws hold every moment of every sweep of the rig, and each reads `design/rig.json` alone.**
Verified by `suites/test_asks.nim`:

- no joint of the arm of a joined hand, nor any join, moves more than 195 mm from one moment to the
  next. That is the bound of every walk (Walk and lift). The joints are the shoulder, the elbow and
  the wrist, each a radius past the end of its capsule (`plan.placeArm`);
- the arms of each dancer cross below the elbow alone, as in every still (Rigid body engine);
- held low or high, each joined hand is carried inside its band. The law allows 30 mm under it,
  50 mm over it, and the rounding of the rig.

Red first, on the rig recording of `b1ff5d83`, where six of the eight sweeps were walks:

- in 19 moments of four sweeps, a joint or a join moved more than 195 mm. The furthest moved 478 mm,
  in `Chain, same name · high` at +0.02 of a turn;
- in 4 moments of `Chain, cross name · high`, the arms of a dancer crossed above the elbow, from
  +0.88 to +0.94 of a turn;
- 151 joined hands lay off their band, in each of the four sweeps held low or high. They were
  carried from 0.878 to 1.597 m.

On the recording of this tree, no joint or join moves more than 70 mm between two moments. Each
joined hand held low is carried from 1.023 to 1.361 m, and held high from 1.400 to 1.507 m. Measured
2026-10-25 by a copy of the reading of the laws in Python 3.11. The law of the face reads every
moment of every sweep too (Body rig). So does the law of the hands over the crown, from a quarter
turn away (Walk and lift).

Verified by `suites/test_asks.nim` too. Every way that the rig keeps holds as far as the plan
carries it (`TURNS_PLANNED`), less half the rounding of the rig. Those are the eight ways that turn
positive: four held above, two held high and two held low. The law reads no other recording (Rig
viewer), and it reads the furthest moment that each way holds.

Red first, on the recordings of `bc656d30`: 2 of the 4 ways held above fell short of the floors of
that day. The cross-name chain held to 1.24, and the same-name chain to +1.78. Against the floors
of this tree, 1.71 and 1.6625, the law reads the first as short, and not the second.

Red first for the ways held low and high, on a copy of the rig recording of `fd756cfb`. The copy
keeps the first half of the moments of each such way. On it the law names all four ways short of
their plans, and no other way. Read 2026-10-29 by a probe outside the tree.

Verified by `suites/test_asks.nim` too: every sweep of the rig starts at rest, and steps no more
than one moment from there to its end. So no way leaves out a moment between rest and where it ends.
It passes on this tree.

A copy of the rig recording of `cd9ec9a8` has the moments from 0.80 to 1.20 of a turn cut out of
`Chain, cross name · above`. On that copy the law names the one gap, from +0.7900 to +1.2125. Read
2026-10-20 by a probe outside the tree. Red first: on such a copy every other law passes, read
2026-10-12.

`tools/build.nim floors` measures each floor again (`design/floors`). It plans each sweep of the rig
at the band of its hold, the way that the rig keeps, which turns positive. It prints the row of
`TURNS_PLANNED` for each sweep, keyed by its card and its level, and the style and start of its
path. Its rows come in the order of `design/rig.SHOWN`.

The table holds the values that `floors` printed on 2026-11-19, on the physics of `032503f2`. For
the six sweeps other than the chains held above, these are the rows, styles and starts that it
printed on 2026-10-29. Their styles are 0 and 2 for the single hands, same name first. They are 1
and 14 for the chains held high, and 11 and 3 for the chains held low, cross name first. Its time
on an idle machine is unmeasured, since the run of 2026-11-19 shared four cores with one probe.

Cost: the law reads each floor as a figure, and does not plan again. A change that carries a chain
less far fails the law. A change that carries it further passes, and its floor stays short until
`floors` runs again. The floor of the same-name chain held above is 1.6625, where a plan that names
no swan carries it to 2.5. The Architect ruled that floor on #976 (Planned swan).

Cost: the rig plans every sweep in every style (`planAhead`). With them, a full
`tools/build.nim record` took 20 min 4 s on 2026-10-25 (Figures).

## Couple as points

`couple/` is a second simulation of the couple, built apart from `simulation/`. It takes the body
measures and the edges of the shoulder from there, and nothing else. It answers the same question
with other mathematics: where four joined arms go as two dancers stand, turn and dance.

**A pose is where points are, and never the angle of a joint.** The points are the elbow and the
wrist of each arm, and the grip of each hand of the lead. With the place of the follow and two
waists, that is 34 numbers. Every length and every gap is then a distance between points, and its
slope is a direction. Two joined hands are one point, so no pose of any kind takes them apart.

Rejected: the joint angles of `simulation/plan.nim`. There the loop of joined hands closes only by
search. Cost: the length of a link is asked of the solver, and holds to 3 mm (`settle.GIVE`).

**A bow, a dip and a nod are asked, as a turn is, and the solver never finds one by itself**
(`figure.Stoop`). The trunk leans ahead and aside about one place between the hips, and the knees
let the hips down. The neck bends at its root, so the head nods, tilts and turns on the chest.

So a follow can duck under an arm that keeps its hold. The shoulders lean with the trunk, and each
limit of a joint is read off the leaning chest. Cost: the back and the neck each bend at one place,
and neither curves. Verified by the suite "Internal: Dancer who bends".

A score can say nothing of the legs. The knees then go straight ahead of the hips as the hips come
down, and each foot stands under its hip. Cost: the thigh grows by up to 52 mm at 0.3 m down.
Verified by the law "knee goes ahead of its hip as hips come down, and thigh keeps its length".

**A state of a chain is a braid, and the braid is a whole number.** Two connections between two
dancers are a braid of two strands. Such a braid is a number of signed crossings, one for each half
turn. So neutral, cross, diamond and swan are 0, 1, 2 and 3. A pose is the right state exactly where
its crossings, read from above, give that number (`braid.isState`). No picture is judged by eye.

A swan has two shapes in one braid, and the same routine asks for the ruled one (Poses that rulings
refused).

The turns of the two dancers **add up** in that number. The pair of arms rises from one dancer and
comes down to the other. So a turn that twists the rising end twists the falling end the same way.
Rejected: the difference of the turns. Carried on from its still, each turn of the lead then arrived
one crossing off. That held at each of the six half turns asked.

**Contact with nothing is not enough for a chain.** Arms above the heads can also slip round the far
side of a head. That route touches nothing, and passes no state that a card draws. So a route of a
chain is refused where any half turn has another braid (`turn.walk`). Verified by the law
"connection held above turns as far as asked, clear, and through every state of its chain" of
`tests/test_couple.nim`.

**A whole motion is settled at once, as an elastic band through its moments** (`band`). Each moment
is pulled toward the moment beside it, so arms pass from one side to the other without a jump.
Rejected: settle moment after moment. The arms then arrive where the next moment has no easy pose
near, and snap to it. Moments touch only their neighbours, so the work grows with their number and
not with its cube. Verified by the law "step of band is step its whole curve asks for".

**Nothing meets between two moments, and that is proved and not sampled** (`clear`). Between two
moments each point runs straight. A gap closes no faster than its two parts move against each other.
So a stretch is clear where the gaps at both ends outlast that movement, and is halved where they do
not.

The proof can refuse a stretch that is clear by less than 0.1 mm. Where much moves, it can refuse
one that is clear by a thousandth of that movement, since it stops at 512 pieces. Verified by the
law "stretch proved clear is clear wherever it is looked at, and stretch that meets is refused".

**Most callers ask yes or no, and not how near two parts come, so they measure less**
(`clear.isClear`). A pair is passed over where its room, two balls round its parts, or its gap at
one end proves it. The answers are the same, so every pose stays the same to the last bit. Cost: two
routes to one answer. The same law holds them equal on 3,000 stretches, some clear and some not.

One play of the social dance took 12.6 billion instructions on 2026-12-24, and 16.3 with every gap
measured. The score is another one since, and its play takes 13.9 billion on 2026-12-25. A turn
gains 0 to 4% alone, since it proves a band once and not at each step.

**Every part of one dancer is kept from every part of the other, and a law counts the pairs.** That
is 256 of the 370 pairs of capsules, legs among them. The other 114 pairs lie within one dancer.
Verified by the law "every part of one dancer is kept from every part of other". Cost: a pair that
is far apart still takes one test of two balls.

Rejected: a list of the pairs that seem likely to meet. Such a list held no pair of legs. The thighs
of the social dance then crossed at 112 of its 1,799 moments, by up to 106 mm. No other measure
showed it.

**A wrap and a lock are turns below the head, and nothing in the code names them.** A connection
held low or high winds round the body as its dancer turns. The turn ends where the arm runs out.

One pair turns 334 to 525 degrees low. High it turns 390 degrees or more, and under one of its eight
turns it went all 1,080 that were asked. The cross-name chain turns 386 low, and 338 to 341 high.
The same-name chain turns 176 to 214 low, and 146 to 514 high. Each figure is the range over both
dancers and both ways, on 2026-12-26.

Such a turn is searched from six stills, and the furthest route is kept (`turn.isBetter`). A
turn that ends short can have set off on the side where the arm runs out sooner. From one still, one
pair ended at 0.74 of a turn, and from six it went 0.93.

**A free arm makes way, by a route through space and time** (`free`). The joined arms go where the
dance takes them (`trace`). A free arm must set off before they come near, as a dancer tucks an arm
in ahead of a turn. Rejected: push the arm once it is touched. It is then caught behind what pushes
it.

A route has a knot each 0.05 s, and a hand goes at most 0.36 m from knot to knot. Each moment
between two knots is proved clear. Rejected: a knot at each moment. A hand then crosses the other
arm within one moment, and the band cannot slow it there. The links of that arm stayed up to 56 mm
too long.

## Poses that rulings refused

**People dance what is comfortable, so no film shows a pose that nobody can take.** So what the
couple model must refuse comes from the rulings of the Architect, and from the clinic (Comfort and
pain). Each item below gives a refusal, its reason and its ruling. The laws that hold them stand in
`tests/test_refused.nim`, except where an item names another place.

**An arm:**

- **The upper arm behind its own neck or back, with the elbow past the spine.** No shoulder goes
  there. The Architect named D07 on #611, and many sweeps of the older simulation showed it too.
  The law "no arm swings behind own back past own spine, whichever way it points" asks each
  direction, one degree apart.
- **An arm of the older simulation that lay behind a back, a neck or a head**, as #611 recorded it.
  Eight such arms are refused by the direction of the upper arm, and one by its twist. Each is 31
  degrees or more past an end. Held by "arm that simulation once laid behind back, neck or head is
  refused by its joint". The law "no shoulder goes past its end in any moment, held arm or free"
  reads each walked turn.
- **A held arm behind the own head, as the hands pass over it.** Nobody lets an arm wrap there
  (#130). Held by "no held arm goes behind own head as hands pass over it", which reads the upper
  arm and the wrist.
- **The elbows of one dancer past each other, or an arm on the own other upper arm.** Own arms cross
  at the hands or the forearms (#375, 2026-10-04). The arms of two partners are free of this. Held
  by "own arms cross below elbow alone, and elbows keep their order".
- **A hand that climbs the own back** (2026-12-26). The Architect called four pictures of it
  painful. Comfort and pain gives the end that refuses it, and the laws that hold it.
- **An arm in a face**, of either dancer. An arm that rests on a face is clear of it (#375,
  2026-10-08). Held by "no arm goes into any face", which holds the size and the place of the face
  first.
- **An upper arm that points straight up.** None of the people who were measured raised it so far
  with the chest still (#611). Held by "no upper arm points straight up, since nobody who was
  measured raised it so far".
- **An arm that hurts a shoulder, in a pose outside the drawings too** (#1405, 2026-12-22). Two laws
  of `tests/test_couple.nim` hold it. One is "arm that would hurt is refused by its joint, and
  solver asked for it stops short". The other is "pose that couple change at random hurts no arm
  wherever solver says it stands".

**The joined hands:**

- **Hands over the heads while the couple are Face-to-face.** It can be done, and it is unnatural,
  since the hands come down to the middle of the torso (A09, #190). Held by "joined hands come down
  between couple once they are Face-to-face again".
- **Hands under the heads from a quarter turn away on**, in a hold above (#611, #629). Held by
  "joined hands stay above heads while couple are turned away".
- **Two pairs that hook or tangle.** Two pairs may touch (#375, 2026-10-05). The braid holds this at
  each half turn, since a tangle crosses more often than the chain does. Verified by "connection
  held above turns as far as asked, clear, and through every state of its chain" of
  `tests/test_couple.nim`.

**A state of the chain:**

- **A swan that winds the connection which the ruling keeps straight** (#375, 2026-10-06). The next
  paragraphs give it.
- **A crossing with the wrong hand over**, as A11 once stood in that of A09 (#375). The sign of the
  braid says which hand of the lead is over, and the laws of the braid hold it.

**A swan is one braid and two shapes, and the hold says which one is danced.** One connection winds
a hoop, and the other runs straight through it. Either one can wind. The ruling goes by the facing,
and each chain has one facing in its swan.

- The cross-name chain stands Face-to-back, and its lower connection loops up round the upper one.
- The same-name chain stands Face-to-face, and its upper connection loops down round the lower one.
- The upper one is on top at the first crossing of the lead.

So `braid.isState` asks for the braid and for that shape, at each half turn of a search. The
connection that winds has more writhe, and runs further from above, as in Planned swan. Verified by
the law "swan winds one connection, and other runs straight through its hoop, as ruled". Rejected:
read the facing. Rounding then settles it for a dancer who stands side on to the other.

Rejected: the braid alone. The follow then turned to D01 and D07 with the wrong connection wound, as
this table shows for D01. Its mirror twin D07 reads the same.

| D01 | Straight one: writhe, run | Other: writhe, run | Joined hands |
| --- | --- | --- | --- |
| By the braid alone | -0.74, 2.20 | -0.03, 1.39 | 1.43 and 1.38 m |
| By braid and shape | -0.05, 1.21 | -0.33, 1.25 | 1.09 and 1.01 m |

The two connections run almost as far as each other in the new one, so its hoop is an open one. The
Architect has not judged it. The couple stand 0.91 m apart there, and 0.54 m in the refused one.

A turn that ends or starts in the swan of the same-name chain is laid two moments apart, and not
four. Laid coarsely, its last arms came out up to 13 mm too long, from each of four seeds. Why is
not measured. Cost: that turn weighs 6,059 poses, and 3,067 before the shape was asked for.

**The ruled shape costs the turns that went on through the refused one.** Each was whole before, and
each figure is of the follow under the same-name chain, on 2026-12-25:

- Past D01, a turn asked to go to 1.6 or 1.75 stops at 1.51 and 1.50 of a turn.
- A turn from D01 all the way to D07 stops at 2.31 turns of 3. Asked as two turns, from D01 to rest
  and on to D07, each one is whole.
- With the lead already round by a whole turn the same way, no route is found for the last half turn
  to D01.

The lead who winds the same-name chain by three half turns stands Back-to-back at the end. The
ruling on #976 asks that turn for the swan of its card too, and `braid.isState` does. The turn stops
one moment short of it, as Limits of the couple model says.

**What the model does not refuse yet:**

- **Left to left held low, past half a turn into the wrap or a whole turn into the lock.** Further
  is uncomfortable, though no joint ends there (#440, 2026-10-04). The model goes on to 0.93 and
  1.46 of a turn. It has no stop by comfort (#601), so the test of it is skipped, and prints both
  figures. A law of `tests/test_couple.nim` still asks more than 0.85 of that wrap, and changes with
  #601. It is "connection held low or high winds round body, past wrap and as far as lock".
- **The arms low behind the back that the ruled edge refuses.** On #611 the adults decide in the
  lower front quarter alone (variant V2). Here they decide everywhere under level, because those
  adults moved free, and the ten men were strapped (Comfort and pain). Of 4,916 arm-moments of the
  turns held low, 321 lie more than 2 degrees past the ruled edge. The furthest lies 32 past it. The
  next paragraph gives what the ruled edge does here, and the Architect rules which edge holds
  (#611D4).
- **A swan whose hoop is held deeper than the fingertips** (#375, 2026-10-03). Each grip lies 0.14 m
  past the wrist, and the fingertips are at 0.175 m.
- **The way into a high lock** (#375, item 6). The map tries its shape in each state, and #796D1
  says which of two rulings on that shape it takes. How the hand comes there is not asked.
- **A hand that comes behind the own neck from above, over the own shoulder.** No state asks for it,
  and no end refuses it. The Architect decides whether such an arm hurts (#796).
  - Four turns of one pair held high end so, with the joined hands 14 to 15 cm behind the middle of
    the head.
  - In 15 states, the pose that the map judges by holds a joined hand there. In seven of them, no
    other pose that the map keeps is at ease. High reaches up to the top of the head, so an open arm
    can go over the own shoulder to a partner behind. Both are measured 2026-12-26 by probes outside
    the tree.
- **A change of level in the middle of a turn.** The model turns at one level, and changes a level
  while both dancers stand still (Changes of height).
- **A chain wound past its swan.** The chain ends at a swan on each side (rules 30 and 31), and the
  cross-name chain still turns two whole turns under the follow. #1207 looks for such a turn in the
  older simulation, so no ruling settles it.

**The ruled edge of #611, put in this model, refuses an arm that hangs a little out from the side.**
An arm 6 degrees out from plumb lies 3.8 degrees past it, and one exactly plumb lies 32 inside,
since the two sources meet there.

The couple suite was run with that edge, on this branch merged with #1787. In the first social dance
77 moments of 1,799 broke a limit, and in the second 76 of 1,801. In the second, 33 moments were
blocked too. Both dances were fitted under the wider edge, and nobody has fitted them again. Each
single hold above still turned two whole turns. Measured 2026-12-25 by probes outside the tree.

**Eight moving cards that the older simulation refuses are no refused poses.** All are the turn of
the lead under the same-name chain held above. Six are refused there because no plan of them stays
inside the edge (Planned turn). The other two end at D01, and nothing stands it as drawn (Planned
swan). A plan that does lifts each refusal, as the rulings on #611 and #976 have it. This model
carries the lead by a whole turn, inside its own edge, and not to the swan.

**These laws have limits.** They read the routes that the search finds, so a refused pose on a route
that it passes over stays unseen. They walk one hold of each pair of mirror twins. Each turn starts
at rest, one dancer turns, and both connections are held at one level.

## Social dance as points

**A score says where an arm goes, where the holds leave it open** (`score.Kept`). A hand can pass
before a back or behind it, with the same holds and the same turns. So a score can take any arm
along stops, free or joined. Each stop is a place from the shoulder of the arm. Between two stops
the hand goes round the outside of its own body, so no way leads through the trunk. Verified by the
law "arm that score takes behind back goes there round outside, held or free".

**A score says which way a free hand points, and which way each link of a leg points**
(`score.Pointed`, `score.Striding`). A free hand bends off its forearm by at most 54 degrees, which
is the end of the wrist less the margin of the solver. A hand that holds or rests takes its place
from the contact, and not from the score. Verified by the law "free hand points where it is asked,
as far as wrist bends, and thigh points there too".

**A leg is a thigh, a shin and a foot, and the score gives all three as the hips see them**
(`figure.Bone`). `figure.leg` finds its joints in the room.

The solver keeps the two pairs of thighs apart. A shin and a foot are drawn and judged, and nothing
pushes them. Cost: the score itself has to keep them off the legs of the partner. A repair moves a
body and its legs with it, so each score is checked for that once more. Verified by the law "legs of
social dance bend as knees do, stand on floor and pass through no other leg".

Rejected: a score that holds the thigh alone. A page then had to guess the shin, and set it opposite
to the thigh. So each thigh behind its hip got a knee that bent backward, and no law could say so.

**A contact has a time, a manner and a place** (`score`). Two joined hands lie palm to palm, or
hook their fingers. They can be kept against either body (`Seated`), as a hand that a lead holds
behind their back. A hand laid on a body slides from place to place (`Rested`). Verified by the law
"joined hands lie palm to palm where score says so, and stay against body that seats them".

**A hand that rests touches, and no air shows between** (`figure.GAP_TOUCH`). Its end stands 3 mm
off the skin, so the proof that nothing passes through still has room. Every other pair of parts
keeps 10 mm. The hand comes in from outside, along the way that the skin faces, until it meets the
first part that is there. So it lies on the chest, the hips or a head that nods onto it, whatever
the bend.

The law "hand that rests touches skin, with no air and nothing inside, all over body and
arms" holds it on every place. The law "hand of social dance touches body wherever film shows it
touch, with no air between" holds it on each video. Where a forearm or the heel of a hand lies on a
body, it asks that part to stand within 2 cm.

Rejected: 15 mm off, as each other part keeps. A partner led by the shoulder was then led by air,
12 to 24 mm of it in the median.

**The fingers of a hand that rests lie along the skin past its palm** (`fingers`). The solver ends
such a hand at the palm, since one straight link lies on a round body at one place alone. The
fingers go on 6 cm as the hand points, and turn with the skin. So a page can show a hand that closes
round a waist, a shoulder or a wrist. Cost: the solver keeps no room for them, and proves nothing of
them. The law "fingers of social dance lie on skin past palm, as long as asked, and meet nothing
else" checks the played dance.

**A hand can rest on the trunk, the neck, a shoulder or an arm, of the partner or of its own
dancer** (`score.Place`). A place on an arm says how far along it lies, and which side of the arm it
touches.

**A hand can hold and rest at once**, as a hand that a lead holds behind the back of the follow. Two
joined hands end at one point. So that point is drawn onto the skin itself, and either hand may come
as near to it. A hand laid over a hand that rests has the hold alone. Cost: no fingers are laid for
a hand that is held, since they close round the other hand.

Rejected: draw the hands to the point where they were read to meet. They then stood 6 to 17 mm off
the skin. The law "hand that is held as it lies on body touches it, though other hand has no rest
there" holds it.

**A hand that leaves skin may stay as near for a quarter of a second** (`score.PART_BY`), as two
hands that part may. Rejected: ask for 10 mm of room at once. The repair then moved a hand 15 cm
off its reading, to throw it off a shoulder within one frame. Verified by the law "hand that leaves
skin may stay as near for moment, and nothing draws it back".

**A forearm, or the heel of a hand, can lie on the trunk of the partner** (`score.Leaned`). So a
lead holds the follow round the waist or across the back. The part is drawn to the nearest part of
the trunk, until only the gap of 10 mm is left (`settle.weighLeaning`). Each part is named by
itself. A hand that rests is on the skin already, so it would hide a forearm that is not.

Rejected: hold the elbow and the wrist alone closely to where they were read. The forearm then stood
30 to 36 mm off the back on 43 moments of the second dance. It stands under 20 mm off at each moment
now. The law "forearm that score lays on partner lies there, and stands off again once it is let go"
holds it.

**Arms, hands and the points where they connect come first, as the Architect asks.** The bend of a
trunk, the turn of a head and the place of a knee serve them. So a change to any other joint has to
leave the arms as near to the film as they were.

A hand that a stop leads is drawn to its next hold only 0.12 s before that hold (`score.drawn`).
Any other hand is drawn 0.5 s before. Rejected: 0.5 s for each hand. The hand then never goes where
the score says, and it stays on the far side of what it must pass.

## Repair of a social dance

**Comfort draws no arm that a score tells of** (`Guide.told`). Comfort is a guess at where an arm
is, for an arm that nothing tells of. A score keeps an arm in its place with a weight of 4 for each
metre. Comfort would pull at it with 0.5 to 0.6 for each radian. The comfort that keeps a held wrist
straight still pulls, with 0.25.

Verified by the law "free arm stands where it is told to, and comfort draws one that nothing tells
of". It asks 259 poses all over the reach of an arm. In the two social dances, one elbow in ten
stands 13 mm off its place or more. Verified by the law "nine elbows in ten of social dance stand
where its score tells them".

- Rejected: let comfort pull there too. One elbow in ten then stands 28 mm off in the first dance,
  and 19 in the second.
- Rejected: keep the arm more firmly. Before any repair, 60 moments then take a joint past its limit
  at twice the weight, and 19 at this one. The ends of the joints are weights too.
- Rejected: weigh speed less. From half of the weight down to a tenth, the count of sure marks that
  the dance misses moves by 2 at most.

**Cost: the score of a social dance tells of each arm at each moment, hidden ones too.** There the
fit stands in for the film, and comfort softens no wrong guess of it. An arm that a reader placed
uneasily stays uneasy, as long as no joint is past its end. The last two rejections were measured on
2026-12-26 by probes outside the tree.

**A dance is played once, and then bettered where something meets** (`dance.bettered`). Only the
stretch round it is played again, and both ends of the stretch stay as they stand. Rejected: play
the whole dance again. A stretch far off then falls out in another way, and can meet something
there.

**What meets is pushed apart, and not sought at random** (`dance.parted`). Two parts that pass
through each other between two moments are each easy at both. So the band never pulls them back. A
push picks a side and moves the arms until every moment is proved clear, and the score takes that
push. Rejected: move the score at random until they miss. Some spots then took 40 tries.

**The score moves as little as will do.** Its slack is 10 degrees, 0.08 m between the two, 0.03 s,
and 0.05 m for a stop. An arm is pushed first. Then the score yields toward where the limits leave
the arms. Then the bodies move by the slopes of the gap, and a random move is last. Cost: stops
move up to their whole slack, where bodies moved before.

The place where a hand rests yields too, by what the links of its arm lack (`dance.slid`). On a
shoulder or an arm the hand goes round it, and along the arm. The place where two joined hands meet
yields to where the dance has them.

Rejected: hold these places as they were read. A hand 3 mm out of reach then had no cure, and the
repair went round in a circle. One spot of the second dance ran for up to 100 s and stayed wrong. It
takes 2.5 s now.

The law "place where joined hands meet yields to what arms reach, within slack of what was read"
holds the one. The law "hand on shoulder or arm of partner slides to what arm reaches, within slack"
holds the other.

**A repaired stretch counts only once the score alone gives it again** (`dance.isSure`). The repair
can start from where the arms are, and a whole play never does. So a score that was repaired from
there alone broke again as the dance was next played. The stretch also keeps a tenth of each limit
in hand, since a whole play settles it a little otherwise. Cost: one more play of 1.4 s of dance for
each spot.

**A whole play also plays each stretch that breaks a limit once more by itself** (`dance.play`).
One pass over the whole dance settles each stretch less closely. Cost: nothing where the first pass
is clean. On 2026-12-25, seeds 5 to 11 each moved the first dance off itself. With the second pass,
it came clean in 1 to 4 rounds of repair. One pass alone took 3 to 11, and two of the seeds were not
clean after 12.

**A repair can be bound to some moments** (`dance.bettered`, `within`). It moves nothing more than
0.7 s from a fault. So a tool repairs spots far apart side by side, and lays them into one score.

**Each repair is written into the score.** Rejected: keep the score where held ends alone bring a
stretch out clean. The next whole play then breaks there again. One play of a repaired score is
often not clean yet, so a tool repeats play and repair, and names the first score as `read`. The
law "social dance that is repaired and played over and over comes out clean in one play" holds it.

A score can play clean and still stand on an edge. So each new score is moved off itself and
repaired before it is committed. A move is drawn by its arm and its time, so a reading put in
elsewhere changes no other move.

Seeds 5, 6 and 7 pick the score, and the laws move it by the same three. So the laws hold the score
to what it was picked by, and only other seeds test it. On 2026-12-25, seeds 8 to 12 came clean too.
The first dance took 1, 4, 4, 1 and 2 rounds, and the second took 1, and 2 for seed 12. The law lets
four rounds pass. So a seed that needs five in the first dance is to be expected.

**What a repair changed goes back into the readings.** The tool rounds each repair as the tables of
`social` hold it, before it plays again. So the committed score needs no repair.

On 2026-12-25, the repair had moved one stop of an arm in a hundred of the first dance by more than
20 mm. In the second dance it was two in a hundred. One in a thousand went more than 50 mm, and the
furthest 106 mm. No facing moved by more than one degree.

## Measure of the couple model

**The measure of this simulation is two real social dances** (`social`). The Architect named both
videos, and holds them. `couple/socials/duck.nim` holds the score of 4.25 to 34.21 s of the first.
`couple/socials/stroll.nim` holds the score of 30 s of the second. Each score is a table, and
`couple/reading.nim` says how it is read.

**No file here says where a film is, shows a picture of one, or names a dancer.** The Architect
asked for that on 2026-12-25 (#1405). Verified by the law "no file of this project says where film
of dance is" of `tests/suites/test_readme.nim`. Cost: the law knows only the names of the sites that
hold films. So the name of a dancer, or of an event, is left to the reader of a change.

Two bodies were fitted to the joints of each frame, and to what readers marked by eye. The law
"social dance read off video is played with nothing touching and every limit kept" plays both.

**The second dance shows what was fitted to the first alone.** It has another camera, other dancers
and other light. The engine had five faults that the first dance could not show, and the laws hold
each of them now:

- A forearm had no place on a body.
- A held hand stood off the skin that it lay on.
- A repair could not move two joined hands, or a hand on a shoulder.
- A repair counted what the next play then broke.
- A repair moved a resting hand with the wrong body.

**The dances measure the limits of the joints, and that is why they are matched.** The Architect set
this aim. Where the ends of the joints are right, the simulation can try each hold, each turn and
each modifier by itself. Then nobody has to check each one by hand. A dance that real people dance
must play inside the ends. So a match shows that no end is too tight, as far as the match is true.

**No dance can show an end that is too loose.** People dance what is comfortable, so a film holds no
pose that must be refused. Such poses come from the rulings of the Architect, from the clinic and
from the second measure of the tests.

**The second dance holds some laws thinly.** A program drew its list of facts off its marks, and
such a program names few places by itself. So the law of where a hand is seen has 40 rows of the
first dance and 1 of the second. The laws of air under a hand, of a raised elbow and of an arm that
passes a back have rows of the first alone. A fault of these kinds in the second dance is left to
the gates of the fit and to viewers.

Three things are counted at each moment: contact, a limit that gives too much, and an arm faster
than 13 m/s. The fastest arm of the captured couple goes 12.3 m/s. Here the lead stands at one
place, since no path over the floor was read. So these speeds hold the turns, the lean and the arms
of a dancer, and leave out the steps. A capture holds them all.

| Played | Moments | Contact | Limit | Speed | Time |
| --- | --- | --- | --- | --- | --- |
| First video as read, once | 1,799 | 0 | 0 | 0 | 2.4 s |
| Second video as read, once | 1,801 | 0 | 0 | 0 | 2.2 s |
| Seven captured dances, once | 6,342 | 28 | 92 | 22 | not taken |
| The same, bettered | 6,342 | 2 | 22 | 2 | 3,019 s more |

The rows of the videos were taken on 2026-12-25, three runs each, and the other two a day before.
The videos hold their repairs already, and the captured dances do not. They are trials 1, 2, 3, 5,
8, 12 and 15 of the capture below. Their contacts are read off the distance between two hands, so
their times have a slack of 0.08 s. The two contacts left are in trials 2 and 12, and 18 of the 22
limits are in trial 8. These stay open.

The time of a repair is that of a processor, beside other work on the four cores. **The aimed
repair is faster on small faults alone.** Eighteen social dances that noise moved took a sixth to a
ninth of what the random repair took. The captured dances took 1,921 s under the random repair, and
no less now. Why is not measured. One guess is that a hold read too late or too early has no push
that repairs it.

Each time is of one core of a 2.1 GHz Xeon, with `-d:danger`
and `-O3`. The rows of the videos have link-time optimisation too, and the other two ran three at
once.

**A still is some thousands of times faster than in `simulation/`, one hand that turns about 700
times, and a chain about 300 times.** Both engines answered the same question on one core of the
container. `simulation/` ran at `4cdd7d6` on 2026-12-22, and `couple/` on 2026-12-24. `simulation/`
asks more. It stands each still of a chain on an engine of rigid bodies, and seeks the easiest plan
of 32.

| Question | `simulation/` | `couple/` | Ratio |
| --- | --- | --- | --- |
| Still of C01, cross-name chain at one turn and a half | 300.1 s | 1.7 ms | 170,000 |
| Still of C02, the same at one turn | 113.3 s | 4.3 ms | 26,000 |
| Still of A17, the same at half a turn | 2.70 s | 0.58 ms | 4,700 |
| One hand, two turns, both ways | 37.3 s | 0.051 s | 700 |
| Cross-name chain, both ways | 34.3 s, 1.24 turns | 0.111 s, 1.5 turns | 300 |

A still is the median of 15 runs, and a turn of five. `couple/` ran with link-time optimisation. The
1000 times that were asked hold for a still, and not yet for a turn. More than half of the poses
that a chain weighs find its still and carry it round the heads.

**The elbow that folds to 150 degrees costs turns a tenth more.** The sixteen turns of
one hand over the heads take 2,928 million instructions, as `callgrind` counts them, and took 2,657
million before. The eight turns of a chain take 7% more. The one turn in the table takes two fifths
more, so it speaks for itself alone.

The comfort of the elbow starts 35 degrees before its end, so it moved with that end. Rejected:
start it at 105 or 110 degrees. The turn in the table then costs what it did, but one chain jams or
two repairs of a dance come out worse.

**A turn above the heads starts from one seed.** One pair is laid out at each moment as if it stood
there. A chain is carried both ways from the still one half turn from rest. Rejected: a blend of the
stills of each half turn, since the arms then pass through a head. Cost: the first seed that is
proved is the route, so an easier one can stay unseen.

**A pair is not measured again until its parts moved as far as they stood apart** (`clear.Rooms`).
Verified by the law "pair passed over for its room is one that measuring would not have pressed".

## Comfort and pain

**The limits of the joints are checked on dancers whose salsa was measured.** The evidence is
CoMPAS3D, 18 dancers through 69 dances, which hold 1.25 million arm-moments. Eight dances of two
more come from the Carnegie Mellon database, as subjects 60 and 61. No limit takes its number from
them (Data that a number may rest on).

**The upper arm keeps the wider edge, since the people who gave it moved free.** The edge that
`simulation/` reads refuses an arm that hangs within some 10 degrees of the side of the body. The
trunks of its ten men were strapped. So the sixteen adults of Haering 2015 decide too, below
horizontal. The dancers agree: 16 of the 18 let an arm hang there. The Architect left this choice to
the delegate, on #611.

| Measure on the 18 dancers | Edge of `simulation/` | Edge here |
| --- | ---: | ---: |
| Arm-moments that it refuses | 0.35% | 0.04% |
| Directions inside it that somebody went into | unmeasured | 97% |

The shoulder was found in two ways that share no mark: off the marks on its skin, and off the turns
of the fitted bodies. The two agree on the middle hanging arm to 1 degree. Measured 2026-12-26 by a
probe outside the tree. The skeleton of the older database gives 30.3% for the edge of
`simulation/`. Its shoulder most likely lies further out, and nobody tested that. So this record
rests no choice on it.

**The furthest of 26 people is no measure of comfort, so an arm also stays within reach of those who
dance.** It goes at most 60 degrees behind its own chest while it hangs, and 45 while it is level
(`limits.behindMost`). Both are what a clinic finds in healthy people. The 60 was read at its
source, and the 45 is recalled. Cost: a dancer as supple as the furthest one is refused some 10
degrees of a level arm.

The furthest arm of the two dancers of the older database goes 60 too. Half way up, the furthest of
the 18 dancers goes 64. With a level arm, the middle one goes 26 and the furthest 55, each at 999
moments in 1,000.

**The end of a turn outward leans with the arm** (`limits.rollUpper`). An arm out to the side turns
125 degrees out, and one that hangs or goes back turns some 80. Rejected: one end for each
direction. It lets the forearm of a hanging arm go 100 degrees out, which hurts a shoulder.

The end also comes in for an arm over level, and for one that points ahead and down. Without that it
lay up to 5.5 degrees past the clinic, and random poses had not shown it. The law "arm turns out no
further than clinic lets it, whichever way it points" reads the end in every direction, one degree
apart.

**A hand behind the own back goes no higher than 19 cm under the shoulder** (`limits.climb`). The
shoulder is turned in and drawn back at once there, so it hurts inside the end of each. The two
dances carry a wrist up to 24 cm under the shoulder. The Architect called four pictures painful on
2026-12-26, and the lowest wrist behind a back in them is 14 cm under. The end stands midway, so it
is a choice between the two and not measured.

It counts as an end of the roll. The solver keeps its margin from it too, so it stands a hand no
higher than about 22 cm under. Cost: the highest hand of the dances has only 1 to 2 cm to spare.

The end gives way as the wrist comes ahead or outside the shoulder, or as the elbow leaves its place
low and behind. So a hand on the own shoulder, across the own front or over the head never meets it.
Verified by the law "hand climbs own back as high as dances take it, and never as high as it hurts".
The law "hand that climbs own back is refused by its joint, and by solver, on either arm" holds the
solver to it.

- Rejected: a bound on the rise of the forearm. The solver then drew the elbow 50 degrees back, kept
  the forearm level and bent the wrist up. So the hand still came between the shoulder blades.
- Rejected: a tighter end of the roll alone. The six arms of the pictures keep 22 to 39 degrees of
  roll there. The locks in the poses that the map keeps have 31 to 62, and half of them under 36.
  Read by `limits.rollInside` over 216 locked arms, 2026-12-26.
- Cost: both dances settle into other poses, though no arm in them comes near this end. A try of the
  solver meets the end on its way, so the next moments start elsewhere. In Duck, no value of a pose
  differs by more than 0.001. In Stroll, 380 of the 1,801 moments differ by more than 0.01, and
  none by more than 0.072. Read by a probe that plays both dances with and without the end,
  2026-12-26.

**The elbow folds to 150 degrees** (`limits.BEND_UPPER`). AAOS gives 150. The middle of the 5th and
the 95th percentile of men in NASA-STD-3000, Figure 3.3.2.3.1-1, is 150 too. A hand on its own
shoulder needs 148, and the film shows one there.

**No arm is thrown harder than the arms of the captured couple, which is that of CMU.** The picture
shows no depth, so an arm can flip toward the camera and back in one frame, and no mark speaks
against it. The capture gives the bound of 189 m/s², read over a twentieth of a second. One of its
moments in ten thousand goes beyond. The law "no arm of social dance is thrown harder than arms of
couple who were captured" holds it.

The capture also bounds how far a hand turns on its wrist and back. The law "no hand of social dance
turns on its wrist and back within sixth of second" holds that.

The turn of the upper arm is read off the middle of the reach of the shoulder. Read off a hanging
arm, that window seemed to change with each direction. A hanging arm is the pole of that reading.

**A neck has ends too, and the score alone moves it** (`limits.roomNeck`). The solver judges it and
never eases it, so a pose with a neck past its end does not stand. The ends are 52 degrees ahead, 84
back, 49 aside and 86 round. Each is the middle of the 5th and the 95th percentile of
NASA-STD-3000, Figure 3.3.2.3.1-1, least of the two sexes and the two sides. That table holds 192
men and 22 women, and reads each way alone. Between two ways the end is that of an ellipsoid, which
is expected and not measured.

**A leg has ends too, and the score alone moves it** (`limits.roomLeg`). The solver judges it as it
judges a neck, so a pose with a leg past its end does not stand. A knee bends one way, by 135
degrees at most. A thigh goes 120 degrees ahead, 30 back, 45 out and 30 in. It turns 45 degrees
either way in its socket.

These are the ranges of AAOS, recalled and not read again. One study aid on the web gives 20 back
and 20 in. The two dances use up to 16 back and 23 in, so that difference is three degrees here.

A thigh that only swings folds its shin straight back. So the way that a shin folds, read about the
line of the thigh, shows how far the thigh is turned. A knee that bends backward then reads as a
thigh turned half round. Rejected: read it off the line from the hip to the ankle. A thigh swung to
its side looked turned there. Cost: a leg bent by less than 10 degrees shows no such way, and its
turn is not judged.

The two dances turn a thigh by 37 degrees at most. The law "leg bends its knee one way alone, and
turns in its hip no further than socket lets it" holds the ends. The law "turn of thigh in its hip
is read about thigh itself, however far thigh swings" holds the reading.

**The legs of a played dance are held to more than their joints.** A shin or a foot passes through
no other leg, of either dancer. One foot at least stands on the floor, and each foot points ahead of
its ankle. A thigh without a shin is refused. Verified by the law "legs of social dance bend as
knees do, stand on floor and pass through no other leg".

**A fit without any end asks the film whether an end is too tight.** A dance fitted under the ends
cannot show that one is wrong, since the fit moves the joint inside. So both dances were fitted
again with no end of any joint, on 2026-12-25. The median distance of an elbow or a wrist from its
mark then falls by 0.4 px in the first dance. In the second it falls by 0.2 px.

- **In 19 of 20 stretches, a pose inside the ends of shoulder and elbow follows the film as well.**
  Without the ends, a joint goes 8 degrees or more past one in 50 stretches of the clear film. In
  the blurred one, it does so in 121. In 2 and 18 of them, a mark comes 10 px closer by it. For
  each of the 20, every pose of that arm inside the ends was then asked. In 19, one of them reaches
  the marks as closely, to 5 px.
- **The one that is left is 2.5 cm off its mark.** It is the left arm of the lead at 13.17 s of the
  blurred film, where the arm is a smear. The best pose inside the ends lies on that smear.
- **What this does not ask.** The body may turn 15 degrees and shift 4 cm from its fit. Neither the
  hold nor the clearance is asked. Nor is the bend of the wrist, which is past its end in three of
  the 20, so those three say nothing of the wrist. Measured 2026-12-26 by a probe outside the tree.
- **Expected, and not tested:** a hold, a neighbour in time or another limb kept the fit from those
  poses. If such a pose would break the hold, the end can still be what costs the mark.
- **This says nothing of an end that is too loose.**

**No pose that the solver accepts hurts a joint, and two measures say so.** The solver takes no pose
that stands past an end. It keeps a margin of 6 degrees before each end, and can give 2 of them. A
folded elbow can give 3.4, since the solver reads its cosine. `settle.roomJoints` reads that room
for any pose, wherever the pose comes from.

In the two dances, the joint nearest its end is a roll. It is 2.0 degrees inside on 2026-12-26, on
an arm bent 16 degrees. An arm bent less than 30 degrees can give more of its roll than another
joint.

A straight arm shows no roll, so roll is weighed by the sine of the bend. By that weight alone, an
arm bent less than 19.5 degrees could stand past its end. The solver therefore also judges roll
against the end itself, from 10 degrees of bend on. Below that bend, nothing judges roll. Verified
by the law "arm bent little, and turned past its end, is refused wherever it is laid".

Rejected: weigh roll in full from 10 degrees on. Hands then wind less far round a body, and the
social dance breaks its limits. Cost: an arm past its end is refused, and is not pushed back harder.

The tests hold a second measure, `pain`, which reads the arm as a clinic does and shares no code
with the first. It is read by the law "pose that couple change at random hurts no arm
wherever solver says it stands". That law asks for poses that nobody would dance. So a pose outside
each drawing can be tried, and the solver refuses it where it would hurt.

No file of the capture is in the repository. It was read in the copy that
`una-dinosauria/cmu-mocap` keeps on GitHub. That copy quotes the terms of the database: "free for
use in research and commercial projects worldwide". The site of the database did not answer on
2026-12-22. So neither the terms nor the files were compared with the original.

The database asks for these thanks: "The data used in this project was obtained from
mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."

## Map of states

**The couple model tries each state that a couple can hold, so that nobody has to check each one by
hand** (`couple/map.nim`, #1405). `couple/states.md` gives what it says of each. A state is a hold,
the height of each connection, the facing at a half turn, and how each held arm lies. There are 152
of them, with a mirror twin and an exchange of the two dancers counted once. Which connection lies
over the other is no part of a state, though rules 13 and 38 speak of it.

**Each state carries a name in the form that the sheet of the Architect uses** (`states.name`), as
`L-Lock-Low–to–l`. A capital names an arm of the lead. The list of states on that sheet has no
column for the facing, or for the height of a connection whose arms have no modifier. So the map
puts both behind the name. The list leaves out 24 of the 152 states, as `L–to–r and
R-Lock-Low–to–l-lock-low`, and the same form names them.
Verified by the law "state is named as sheet of Architect names it, with facing behind".

**The level of a connection is read off the joints of the couple** (`ask.level`). The Architect
gives the two bounds, the shoulders and the top of the head (2026-12-26). In the couple of the map
these are at 1.40 and 1.69 m. So a state that is named above keeps its hands over the heads at each
facing, Face-to-face too. Verified by the law "joined hands are as high as name of state says, by
joints, at each facing".

A turn of the Reference that is led over the heads still brings the hands down Face-to-face, as the
Architect ruled of A09. Couples do both. In each social dance, some joined hands are over the heads
while the couple are Face-to-face, up to 1.80 m high.

- Rejected: let a state above rest its hands between the couple there. They are low then, so the
  name of the state is false.
- Where the two dancers differ in size, the shorter one sets both bounds, since hands that go over a
  head go over that one first. Cost: in the two social dances, 117 connections near a half turn are
  above by the shorter dancer, and high by the taller one. The Architect can still overturn it
  (#1405D9).
- Rejected: hold high to 1.38 to 1.52 m. The top of the head bounds it, and not the neck.

**How far an arm goes round its own body says how it lies, and no picture is judged by eye**
(`states.round`). The partner stands straight ahead or straight behind at a half turn. An open arm
goes there by the short way, a quarter of the way round. A wound arm goes the other way, which is
three quarters. With the partner behind, that is a wrap. With the partner ahead, it is a lock where
it is held low.

**An arm behind the own neck is no state** (`states.isBehindNeck`). A connection held high would lie
there where the sheet has its high lock, whose hand lies on the own shoulder instead (rule 37). The
Architect called such an arm painful where the hand climbs the own back to get there (2026-12-26).
From above, with the elbow up, the couple model finds a pose for it. But nobody lets an arm wrap
behind the own head (#130). That ruling speaks of a wrap, so to read it for each arm held high is an
inference.

Verified by the law "no state asks for arm behind own neck, and half turn that would ask for one
leads nowhere". The law reads what a state asks for, and not where an arm of a pose lies.

**A joined hand held high lies beside the own head, and never behind it** (`states.isBehindHead`).
That holds where the partner is behind, for a hand behind the line of the own head. An open arm
holds it on its own side, and an arm in a wrap on the other side. It lies further out than half the
breadth of the head. A hand ahead of the own body is not asked. Of the 268 such hands in the
stations of the passages, 7 lie ahead and on another side than this.

Real dancers do so. The evidence is 13 dances of Harmony4D, with the partner behind and a joined
hand held high. Of 37 such hands behind the line of the head, 36 lie so, and none lies past it.
Measured 2027-01-02 by a probe outside the tree. The 18 dancers of CoMPAS3D agree: of 1,083 such
hands, 97 in 100 lie so, and 3 in 1,000 past the head (2026-12-27).

- **The solver pushes the hand out to that side** (`settle.weighBeside`), as a wish and no limit.
  The state then judges the pose. A dance takes no such wish, so each dance settles as it did.
- **Rejected: judge the pose alone.** A half turn then arrives with the hand behind the head, and
  nothing moves it aside. Two states lost their way in.
- **Rejected: push to the nearer side.** The hand of an open arm then goes past the head, with the
  forearm behind it.
- **A half turn of a passage asks for the side of the state that it leads to**
  (`states.toAskTurn`). Without it, a new search gives 279 stations and 336 half turns, against 283
  and 345. The map asks for the side of the state that a turn leaves, and finds the same states.
- **Cost:** `L–to–l and R–to–r high, Back-to-back` is refused. One such connection stands alone,
  since the couple shift aside. The two ask for opposite shifts, which is an inference from the
  poses of the one.
- Cost: the law reads the joined hand alone. In 8 kept arms of high wraps Back-to-back, the forearm
  passes over the back of the crown.
- Verified by the law "joined hand held high lies beside own head, and never behind it". It reads
  the hand off the capsule of the head, in each kept pose of each state and of each high lock.

So a half turn changes each arm of the dancer who turns by a half. The state that it leads to
follows from that count alone. Rule 40 gives a wrap by half a turn to one side, and a lock by a
whole turn to the other. The count gives both. Verified by the law "left to left held low wraps by
half turn one way, and locks by whole turn other way". Each law of this section stands in
`tests/test_states.nim`.

Rule 40 speaks of left to left held low alone. That the count holds for each other hold and height
is expected, since the bodies are the same.

**The map asks for no state past the ends that the rulings give.** No chain goes past its swan (rule
30), and no dancer has two modifiers (rule 39). No arm goes past its wrap or its lock. The ruling on
that speaks of the follow under left to left at the waist (#440), and the map takes it for every
arm. So the map cannot say whether such a state would stand.

**The way that a dancer turns decides between a wrap and a lock, and not the size of the turn.** By
half a turn to the other side, the held arm goes straight back to the partner, and is open.
`rotation.modifier` reads the size alone, so it calls that arm a wrap. Both readings give the two
turns of rule 40. The drawings still read the size, and #796 holds that work.

**A state stands where the solver finds a pose that keeps every limit.** Its search lays both arms
round the bodies as the state asks, in 40 ways. Below the head, the state that is hardest to find
comes out of 66 of 200 ways. Were the ways independent, 40 of them would miss it once in 9 million
searches. Where none of the 40 gave a pose, 1,000 more gave none either. Measured 2026-12-28 by a
probe outside the tree.

An open arm that is held high goes to a partner behind in one of two ways. It goes straight out to
the side, or the hand comes over the own shoulder with the elbow up. Half of the 40 ways start so.
Rejected: start each arm round the body with its elbow low. The hand then climbs the own back, and
one state came out of 3 of 200 ways.

**The map asks the solver for room, and not only for a pose** (`Guide.wider`, `states.WIDER`). The
solver keeps each joint 6 degrees inside its end, and is content there. So a pose that presses a
joint shows nothing of the room that its state allows. Where each pose of a state is pressed, the
map asks again with a margin of 10 degrees. The solver may give 2 of them, so 8 are left.

Rejected: call a state near an end where the plain search leaves less than 8. It says so of states
that have a pose with room. Verified by the law "state is called near end only
where solver, asked for more room, finds no pose with it". No dance asks for the wider margin, so
each one settles as before.

**The pose with the most room decides what the map says, and it is always kept** (`states.stands`).
The map keeps six poses of each state, for the walks. Rejected: the six easiest ones. The easiest
pose of a state can press a joint while another one clears it. So a state then reads as pressed at
the half turn, though a pose with room was found. Verified by the law "map keeps
pose with most room that its search finds, and not easiest ones alone".

**Each dancer may stand up to 30 degrees off the half turn** (`states.standOff`). The hips stand
just where the solver is told. So at an exact half turn, the waist takes what a dancer would do with
the feet. At exact half turns, 15 states are refused. With the feet free one is, and one is near an
end. The next facing is nearer from 45 degrees on.

| Verdict | One connection wound round both dancers | Every other state |
| --- | --- | --- |
| At ease at the exact half turn | 20 | 117 |
| At ease 15 or 30 degrees off it | 11 | 2 |
| Near an end | 1 | 0 |
| Refused | 0 | 1 |

**The one state near an end stands Face-to-face**: `L-Lock-Low–to–l-lock-low and R–to–r above`. Its
best pose leaves 6 degrees. The 16 ways at each facing miss it, so 84 more are tried before a state
is refused. Verified by the law "couple stand at ease in each state, but in one with two low locks,
and one refused".

**A half turn that stops short of a state can still show a pose of it** (`map.seek`). No way of
laying the arms out from nothing finds the same-name swan Back-to-back. The half turn toward it
stops 4 degrees short, and its last poses give one at ease, with a dancer 30 degrees off. So a state
is refused only once those poses were tried too.

The room of the states runs on past the mark of 8 degrees with no gap (`states.NEAR`). So the room
says more than the word.

## Half turns of the map

**A half turn is walked from the poses of its state, and must arrive in the state that the count
gives.** No still that starts from nothing has an arm wound the long way, so `turn.walk` takes the
poses of its caller. Each half turn is asked once, and from its other end where it stops short. Of
150 half turns, 130 are danced whole. Of the other 20, 19 lead to or from a state with no pose at
the exact half turn.

Verified by the law "half turn that is danced whole goes from state to state that count gives, clear
all way". It reads both ends and each moment, lifts too.

**A chain comes into a swan only where the hands come down on the way, and are then lifted again**
(`lift.dipped`). With the hands over the heads throughout, none of 18 starts gave a route from a
diamond into a swan. The Architect ruled so of A09: the swan may be reached only as the arms come
down. So such a turn rests the hands lower while the couple are Face-to-face, and raises them there
with both dancers still. The cross-name swan is reached so.

In the same-name swan, that lift winds the connection which the ruling keeps straight (#375). Ten
straight ways to two poses that stand there were tried, and each broke. So the map does not call
that swan reached, and nothing proves that no way leads there.

**A state is in reach where a chain of half turns leads to it, each one joined to the next**
(`map.reach`). In 58 states, the two connections lie over each other in more ways than one. A turn
that arrives one way is never joined to a turn that leaves from another. Where no turn leads to a
state, the search walks on from the very pose that the last turn ended in. Rejected: join the turns
by state alone. That names states as reached that no joined chain has shown.

A state that is still left is laid out in 200 more ways, and each half turn is walked back from
there (`map.WAYS_BACK`). Which connection lies over the other decides whether such a turn joins.
Rejected: keep more poses of each state. With 10 poses in place of 6, or twice the ways to lay a
state out, other states were left each time. Measured 2026-12-27 by a probe outside the tree.

The half turns reach 136 of the 137 states that stand at the exact half turn. They start where a
couple can take hands: each arm is open, and a chain is wound half a turn at most. The one that is
left is the same-name swan, Face-to-face. Verified by the law "half turns reach each state that
stands, from those where every arm is open".

Of the other 15 states, 14 stand off the half turn alone, and a half turn ends at an exact one. So
no half turn was asked to end there. The last one is refused.

**Two other measures agree with the map, and each says less than it seems to.**

- **Two real dances.** Each moment within 30 degrees of a half turn is read again, from its pose
  alone. The 571 moments name 29 states. Each one is at ease in the map, and within reach. In 7
  moments the hands are on their way over a head, and name no state.

  The holds and their order come from film. The poses come from the same solver, under the same
  limits. Only 6 of the 29 have an arm wound, and none has a connection wound round both dancers.
  The dances say nothing of the other 123 states. Verified by the law "each state that two social
  dances pass through is at ease, and within reach".
- **The still cards of the Reference.** Each card is held above. At a half turn, its state stands,
  and at a quarter turn, both states beside it do. The same solver stands them. So this holds the
  list of states to the cards, and says nothing of a hold low or high. Verified by the law "each
  still card of Reference, held above, is state that stands, or lies between two".

**A free hand keeps no state from standing.** In each of the 38 states of one connection, each free
hand comes to the waist and the torso of either dancer. Where it misses a place higher up, the
report names it. Verified by the law "each free hand comes to waist and torso of either dancer, in
each state of one connection".

**Whether a free arm hangs or goes ahead changes no verdict.** One search of those 38 states kept
each free arm by the side, and one kept it ahead of the body. No verdict differs. Ahead leaves up to
8 degrees more room, in `L–to–l-lock-low` and `L-Lock-Low–to–l`. So the map lets them hang, and a
picture for the Architect lays them in front of the connection, as asked. Measured 2026-12-26 by a
probe outside the tree.

**The laws judge the map by measures of their own.** Off the points of a pose, they read the height
of the joined hands and how each arm goes round. They read the crossing of a chain there too. A last
law holds the report to the map, to the last word.

Fourteen breaks were made on purpose on 2026-12-26, and each one failed a law beside that last one.
One counted a turn the other way. One let the hands of a state above come down Face-to-face, and one
kept them up on each turn into a swan. One kept the easiest poses alone. One let the lift refuse
nothing, and one let it jump. The others looked at no height, no arm, no arrival, no stance, no
stop, no room, no pose off the half turn and no crossing.

**What the map does not say:**

- **How a high lock is reached, or turned.** Each one is tried at the facing of a state. How the
  hand comes to the shoulder is not asked, and no half turn is walked with it there.
- **That a half turn is easy on its way.** Of the 130 danced whole, 82 press some joint to within
  8 degrees of its end at some moment. The search asks a route to be clear, and not to be the
  easiest one. Measured 2026-12-28 by a probe outside the tree.
- **How a free hand comes to its place**, or that a turn leaves it there.
- **That a refused state hurts.** It says that this body, of middle size, finds no pose for it.

The map takes about 90 s on one core, measured 2026-12-26. The high locks take some 36 of them.
Cost: `tests/test_states.nim` adds about 120 s to each check.

Rejected: threads for the map. The engine of `simulation/` has a routine for every core at once.
That module brings the whole engine with it, and a copy in `couple/` would have to be named in it. A
change to any file of `simulation/` asks for all its kept answers again, 24 min of work.

## High locks on the map

**A high lock is no state of its own, so the map tries it on each state** (`map.fold`). It folds the
arm at the elbow, and the hand lies on top of the own shoulder with the elbow in front. Rule 37 and
the Architect on 2026-10-22 say so. So it goes round nothing, and no count of turns finds it.

The map lays the held hand there on each open arm that is held high, where that dancer has no other
modifier (rule 39). It does so on one arm, and on one arm of each dancer at once. A state can be its
own mirror twin, so two of its arms ask one question. There are 66 such questions, and each is asked
once (`states.twins`).

| Locked | At ease | At ease 15 or 30 degrees off | Near an end | Refused |
| --- | --- | --- | --- | --- |
| One arm | 41 | 14 | 4 | 1 |
| One arm of each dancer | 3 | 1 | 0 | 2 |

**No connection is locked high at both of its ends**, as in `L-Lock-High–to–l-lock-high`, so the map
does not ask it. The joined hands are in one place, and it would have to be on two shoulders at
once. Those come no nearer than 10 cm where the trunks touch, and the model lets the hand lie 3 cm
off each. Verified by the law "two shoulders never come so near that one joined hand lies on both".
It goes over how upright dancers stand about a half turn. Shoulders that touch side by side lie
outside it.

**The four near an end are one kind.** The couple stand Back-to-back, and the locked connection
joins a left hand to a right one. The partner is in a high wrap on it. Verified by the law "high
lock presses joint only Back-to-back, across two names, with partner in high wrap".

**Two of the three refused ones are tried on a state that is refused itself**, `L–to–l and R–to–r
high, Back-to-back`. The third is `L-Lock-High–to–r and R–to–l-lock-high,
Face-to-back`. No search found a pose of any of them, and nothing shows that none exists. For the
first two, 80 more ways at each facing gave none either (2026-12-26).

**The search lays the arms out in 100 ways at the half turn, and in 30 at each facing off it**
(`map.STARTS_FOLDED`). Rejected: eight ways at each. It called four high locks hard that stand at
ease. With 100 ways off the half turn too, no verdict changes and the search takes twice as long.
Measured 2026-12-26 by a probe outside the tree.

Verified by the law "high lock that is not at ease at half turn stays so, however its arms are laid
out". It tries 40 other ways.

**The verdict leaves out the elbow and the wrist of the locked arm** (`states.initStand`). The shape
itself folds both to within 10 degrees of their ends, wherever it stands. The Architect judged two
pictures of it as danced (2026-12-26), one of the lead and one of the follow. That such a fold hurts
nobody, wherever it stands, is inferred from those two. Verified by the law "high lock has hand on
its own shoulder, with elbow ahead, and state stands as it was".

Rejected: a verdict on every joint. It calls each high lock near an end, so it says nothing of where
one can be danced.

**The hand lies on the front of the top of the shoulder.** No search found a pose with the hand on
the crest. On the back of the top it stands too, but the elbow then goes up over the shoulder. The
map takes no raised elbow, since the ruling puts it in front (`map.isFolded`). Each law of this
section stands in `tests/test_states.nim`.

## Changes of height

**A rise changes the height of one connection, while both dancers stand still** (`couple/rise.nim`).
A half turn of the map keeps every height, so the two together lead from state to state. Each arm
keeps its way round its own body from low to high, and over the heads it goes round nobody
(`states.raised`). A route goes both ways, so a connection also comes down by it.

| From | To | Arms on that connection | Asked | Route found | None found | Not asked |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| low | high | both open | 44 | 39 | 5 | 0 |
| low | above | one or both in a lock | 38 | 0 | 38 | 0 |
| low | high | one in a wrap | 22 | 22 | 0 | 0 |
| low | high | both in a wrap | 8 | 8 | 0 | 0 |
| high | above | both open | 44 | 43 | 0 | 1 |
| high | above | one in a wrap | 22 | 22 | 0 | 0 |
| high | above | both in a wrap | 8 | 8 | 0 | 0 |

A rise is not asked where its two states stand at no facing alike, up to 30 degrees off the half
turn. Nor is it asked where one of them is refused. One is so, out of the refused state (States of
the map). Where a state stands off the half turn alone, the rise is asked there. Where two
connections of a state are twins, one of them is asked for both.

**Each end of a route is in its state, by the height of the joined hands alone.** A law reads both
heights off the joints, against the shoulders and the heads of both dancers (States of the map).
The hands go straight from height to height, so a rise to above ends over the heads at each facing.

**Five rises of open arms have no route, and each lifts the connection of left to left out of low,
Back-to-back.** Right to right is held too, wrapped low, high or above. The rise of right to right
there has a route, so the two connections do not come up alike. Whether a couple can do it is
unverified.

**No route was found over the heads out of a low lock, in any of the 38.** Rule 37
and the workbook say that a low lock is entered from low alone. Verified by the law "arm in low lock
never comes up over heads, as low lock is entered from low alone". That is a search that finds
nothing, and no proof.

The model was told one part of that rule. A hand behind the own back goes no higher than 19 cm under
the shoulder (Comfort and pain). Most of these locked arms stop there first. With that end taken
away, a probe outside the tree raised the hands to 1.62 m at most. It still found no route
(2026-12-26).

**Above leads to a high wrap, in each state where one dancer is wrapped.** Rules 8 and 37 say so
too. Verified by the law "above leads to high wrap of either dancer". Where one connection wraps
both dancers, a route was found for each too.

**Each change of height in the two social dances has a route.** They hold 24 where nothing else
changes. Verified by the law "each change of height in two social dances is one that model finds
route for".

**No change of height reaches the same-name swan Face-to-face either.** No half turn does (Half
turns of the map). The rise of left to left has a route there, and it ends in a cross. None of 60
ways of standing gave a route that ends in the swan. Measured 2026-12-26 by a probe outside the
tree.

**Which way a rise is found depends much on where it starts, so two searches look for it.** A pose
that is carried up goes round the side where it starts, and a body may be in the way there. It gives
131 routes, the last of them at the 57th way of standing. Two trees of poses then grow from both
states, and go round sides that nobody named (`couple/grow.nim`). They give 11 more, ten of them
Back-to-back.

The search runs as an instrument, and each run goes on from where the last one stopped.
`couple/rises.json` keeps the start of each route, or the few poses that it runs through. Verified
by the law "each route that file keeps is walked again, and nothing meets or overruns limit on way".
No point moves 10 cm or more between two of the 49 moments of a route.

- Rejected: search in each check. A run of the search takes some 30 min on four cores.
- Rejected: join a pose of each state by a straight line that is then relaxed. Tried 300 times for
  each open rise, it found a route for three, and the trees found those three too.
- Cost: the file is one more thing to make again, where a change of the model breaks a route.
- Cost: a route that is not found may exist. `couple/rises.md` lists each rise with none, and how
  much was tried.
- Cost: two connections above are a chain, and one winding of it is enough for a route. No row says
  which other windings a rise can lead to.

## Passages between stations

**Each state has a pose where passages into it end, and passages out of it start.** That pose is its
station (`couple/passages.nim`). A passage is a half turn or a change of height that is laid again
with both ends at stations. The map finds each half turn from whatever pose is easiest there. So two
of its turns rarely meet, and a couple who danced both would jump.

A state whose two connections lie over each other in more ways than one has a station for each. So
136 of the 137 states that stand at the exact half turn have 283 stations. The one without is the
same-name swan, Face-to-face, since nothing leads there. Nothing here says whether a couple can go
from one such way to the other. A state that is its own twin has the pose of its
station and the twins of that pose. So a station and a twin together name a pose (`Place`), and a
state alone does not.

**A station is settled on where the first passage into it arrives** (`couple/join.nim`). It takes
the pose of the map with the most room there, where the passage can end in that one. Otherwise it
takes the arrival, eased where that is possible. A later passage bends to the station. Where it does
not hold so, the arms shift before it or after it, while neither dancer turns.

| Between | Found | Joined |
| --- | ---: | ---: |
| states a half turn apart | 130 | 125 |
| states one height apart, at the exact half turn | 133 | 119 |

Two states count as joined where some station of one leads to some station of the other. The file
keeps 345 half turns and 195 changes of height, one for each way that the connections cross. The
rest is left out, and that is no proof that a couple cannot dance it.

**One file serves all four twins of a state, and both ways.** The map asks a state once for itself,
its mirror twin, its exchange and both together. So a passage is kept once, and shown through one of
these four changes (`couple/twin.nim`), forward or back. Two changes in either order give a third,
so a couple can walk on through state after state.

- Verified by the law "couple never jump, from station to station and at each moment between, as any
  twin". It plays each passage from both its ends, for each of the four twins.
- Verified by the law "passage leads to state that map says, from each state and each twin of it".
- Verified by the law "nothing meets on any passage, no joint goes past its end, and hands stay
  joined". It measures each pair of parts at each moment, and half way to the next. The file keeps
  millimetres, so the law lets two parts overlap by half a millimetre.
- Verified by the law "joined hands are as high as name of each station says, by joints, seen
  through any change". It reads each height off the shoulders and the heads.

The first three laws failed on each of 22 faults put in on purpose, 2026-12-26. Between two moments,
a probe looked at three more places, 35,451 in all, 2026-12-28. Two parts overlapped by 0.06 mm at
most, and no joint stood past its end.

**The file leaves a moment out only where no point then moves far in one step, seen from either
dancer.** The room stands on one dancer, so a step of the other moves each point there. A step that
is short seen one way can so be a long one seen the other. Verified by the law "couple never jump,
from station to station and at each moment between, as any twin".

**How two connections cross is read off the pose that the file keeps.** Two ends of them can lie one
over the other. There, half a millimetre of rounding takes a crossing in or out. Two stations read
one crossing before their pose was rounded, and another one after it. Verified by the law "pose seen
through change stands in state seen through it".

The laws take about 6 s. The search takes some 9 min on one core, so it runs as an instrument, and
`couple/passages.json` keeps what it finds, at 0.9 MB.

- Rejected: find each turn in the browser. In Node 22, one half turn took 6 to 14 s, on 2026-12-26.
  The C build took 0.04 to 0.27 s for the same ones.
- Rejected: one passage for each twin. The file would be up to four times as large.
- Rejected: the arrival of the first passage as the station, just as it is. On the map of
  2026-12-26, 50 states then had a joint pressed in each of their stations, and no more states were
  joined.
- Cost: a station has less room than the best pose of the map. The median over the states is 19.9
  degrees against 21.8, and 7 states have a joint pressed in each station, against none. Verified by
  the law "most states have station with room at each joint".
- Cost: the follow steps nearer or further off on a passage. The distance changes by 17 cm in the
  median half turn, and by 59 cm at most. No page shows feet.
- Cost: the walks fall into 14 groups that no passage joins. The two largest hold 928 of the 1132
  places, and a place is a station seen as one twin.
- Cost: a state that stands off the half turn alone has no station, and no passage.

## Field of a joint

**Each joint of an arm has a field: the places where it could go, and what bars the rest**
(`couple/field.nim`). The Architect asked to see that field while a person moves a joint (#1903). A
joint moves on a ball about the joint before it. So a field is one place for each of 720 ways from
there, about eight degrees apart.

| Bar | What it says | Read off |
| --- | --- | --- |
| end | the joint would stand past its stop | the ends of the shoulder and the elbow |
| body | the forearm or a free hand would come too near a part | the pairs that keep clear |
| hold | the joined hands would be out of reach | the length of both arms |

The stop lies 6 degrees inside the end, where the solver stops too. So the room that a place gives
is nought where a drag comes to rest.

**A field is worked out by itself, and held to the figure.** Couples stand in each hold, at four
facings and two heights, and half of the couples are of two sizes.

Two laws put the elbow, and then the wrist, at each seventh place. They read the end and the body
off the figure there, as the solver does. They measure the hold off its points, with both arms laid
straight. A third law asks the solver itself, and it kept a free wrist at each of the 672 open
places that were tried.

An elbow field takes 0.1 ms and a wrist field 0.3 ms. In JavaScript they take 3 ms and 11 ms, so
one can be drawn again in each picture of a drag. Measured 2026-12-26 with Node 22, on a machine
that ran other checks at the time.

Verified by the law "elbow at each place of field stands as far inside its stop as field says".
Verified by the law "wrist at each place of field stands as far inside its stops, and meets what
field says". Verified by the law "solver keeps free wrist at open places, and draws it back from
those far past end".

- Rejected: place the figure for each way. In JavaScript that takes 131 ms for one field, and no
  limit is read yet.
- Rejected: rings of ways round an axis. They crowd at both poles.
- Cost: a field says what one joint can do while all else stays. A drag can go further, because the
  solver moves the rest of the couple out of the way.
- Cost: an arm that is all but straight shows an end of its roll that the solver does not read. That
  is 44 of the 1,210 places far past an end that the law tried.
- Cost: an elbow field does not look at the upper arm. At 3,735 of 47,256 open places, 8 in 100, the
  upper arm comes nearer to a part than its pair allows. The solver then stops the drag short.
- Cost: no field for a knee or an ankle yet.

## Pulls by hand

**A person pulls one joint, and everything else stays where it stood** (`couple/pull.nim`). It is
meant for a page and a window that both call it, so that both answer a drag alike. Nothing but its
suite calls it yet. The solver alone would ease the whole couple toward rest. So each arm, each leg,
each trunk and the place of the follow are asked to stay.

An arm that does not come along moves by less than 1.4 cm in nine of ten small pulls. Verified by
the law "pull leaves arms alone that do not come along".

| Pulled | What comes along | Its end |
| --- | --- | --- |
| Elbow | the lower arm, which gives way where it must | the shoulder |
| Free hand | the elbow, on the side where it was | the shoulder, the elbow and the wrist |
| Joined hand | both hands, and both their arms | each joint of both arms |
| Knee and foot | the rest of that leg | the hip, the knee, the floor and any other leg |
| Head | nothing | the neck |
| Chest, facing, place | the own arms; joined hands stay | the waist, and what the arms let |

- **A joint stops at its end, and joined hands stay joined.** Where a pull breaks a limit that no
  round of easing repairs, the couple stay as they stood in the picture before. Verified by the law
  "pull parts no hands, passes no end and no body, and leads back to where it began".
- **A pull is measured from the couple as they were grabbed.** So out and back leads home, however
  long it takes. Half of such pulls end within 0.7 to 2 cm of the start, and 95 in 100 within 5 cm.
- **A dancer turns and steps by little at each call,** 10 degrees and 10 cm at most. A whole circle
  faces as none does. A solver that is asked for it at once puts a dancer past the arms that bar the
  way. Verified by the law "dancer goes on by little at each call, so nobody is put past what
  bars way".
- **A shin and a foot stop ahead of any other leg.** The solver has no capsule for them, so the pull
  measures the gap itself, as a link 9 cm thick. A leg walks from where it stands, in 16 places, and
  stops at the last open one. The first law of this list holds it too, with a measure of its own.
- **A neck or a leg past its end comes back to it as the couple are grabbed.** The solver judges
  both and moves neither, so a couple with one such neck could not be pulled at all.
- **A target that is no number moves nobody,** as a ray that misses the room gives one.
- **A step is held six times more firmly than elsewhere.** Without that, the joined arms hold a
  follow back, and they go only six tenths of the way. With it they go 0.97 of a short step, and
  0.96 of one of 20 cm, at the median. Verified by the law "pull brings head, chest, dancer and step
  where it asks, and never other way". Cost: the solver reads one more number for it, which is
  49 of the 21 million instructions of a settled pose.
- **The shoulder rides with the elbow**, so both are solved at once, as the field of a joint has
  them. Rejected: a shoulder that stands still. The elbow then lands up to 4 cm off its place.
- **A free arm goes where its field is open.** Of 1,362 open places of a wrist, a pull reaches all
  but 7, within 3 cm. Of 1,456 open places of an elbow, it reaches three in four. The field of an
  elbow does not look at the forearm, which meets a body on the way. Verified by the law "pull takes
  free arm to each place that field leaves open".
- **Joined hands take both arms along loosely.** Rejected: firmly. Then the whole couple moves with
  the hand. Rejected: not at all. Then an elbow wanders, and out and back leaves it 20 cm off.
- **A change of a couple adds up** (`pull.Change`). Each point is told in terms of its own dancer.
  So a share of a change moves another moment of a dance part of the way, however the couple have
  turned. Verified by the law "change fits couple however they have turned".

A pull takes this long at one call, on one core of the machine of a delegate. Measured 2026-12-28 on
283 stations of the map, with 24 calls for each pull of up to 50 cm, each the least of three runs.

| Pulled | Slowest | 99 in 100 | Median |
| --- | ---: | ---: | ---: |
| Facing | 5.6 ms | 3.2 ms | 0.20 ms |
| Elbow | 1.5 ms | 0.5 ms | 0.08 ms |
| Hand | 1.0 ms | 0.5 ms | 0.18 ms |
| Place | 0.9 ms | 0.7 ms | 0.16 ms |
| Head and chest | 0.8 ms | 0.7 ms | 0.15 ms |
| Knee and foot | 0.7 ms | 0.4 ms | 0.21 ms |

A dancer who is held against their arms takes 1.8 ms at the median, and 6.9 ms at most. Four shares
of the turn are tried there. One picture has 16 ms.

- Cost: many grabs drift, since each one starts where the last one ended. An elbow that was grabbed
  20 times, 20 cm up and back, ended 1.4 cm off at the median. It ended 10 cm off for 5 in 100, and
  24 cm at most.
- Cost: a pull reads pictures, and not the way between two of them. An arm can swing round between
  two, or through a body. Of 1,136 drags of a hand over 1 m, 14 did so, by over 1 cm. A proof of the
  way (`clear.clearance`) would refuse them.
- Cost: a couple who are let go need not stand. 7 of 2,264 do not, and then the caller keeps the
  couple of the last picture that did.
- Cost: the feet slide along with a dancer who is moved, since each leg hangs off its hips.
- Unresolved: no trunk can be bent by hand. No limit of this project says how far a trunk leans.

## Limits of the couple model

**What it does not hold.**

- The back and the neck each bend at one place. So a deep dip is stiffer than that of a person.
- A played elbow or wrist stands 8 px from a sure mark of the first video in the median. At the 90th
  percentile it stands 20 px off. In the second video these are 6 and 13 px. One sure mark in a
  thousand of the first is more than 60 px off, and none of the second, on 2026-12-26. The fit read
  the same marks. So this shows that the dance keeps to them, and not that a mark is right.
- The first dance misses 74 of its 1,422 sure marks by 25 px or more. The second misses 2 of 1,179.
  Counted on 2026-12-26 by a probe outside the tree, as is each distance in px above.
- **How far the two dancers stand apart in depth is the least sure part of the place.** A standing
  foot is on the floor, so its place in the picture gives the depth. The follow stands 6 cm from
  where the feet put the body beside the lead, in the median of the first dance. At the 90th
  percentile it is 20 cm. In the second dance these are 7 and 17 cm. The fit read the same feet.
- The size of the bodies in SAM 3D Body gives the depth without the feet. It parts from the played
  dance by 6 cm in the median of the first, and by 15 cm in the second.
- In the first dance, a played palm stands 11 to 14 px from where it was read, in the median of each
  hand. That is about 2 to 3 cm. At most four in a hundred are more than 40 px off. The point where
  two hands meet stands 8 px off in the median, and 17 px at the 90th percentile.
- The lead stands at one place for the whole social dance. Nobody read a path over the floor, so a
  jump of both dancers across the room would break no law.
- The first played dance keeps each hand 2.4 cm from its fit in the median, and 5.8 cm at the 90th
  percentile. At the 99th it is 9.4 cm. The second keeps them at 0.6, 5.6 and 8.6 cm.
- In the first dance, 221 marks of heads, shoulders and hips were read. In 9 stretches, they lie
  half a head or more off the played body. The worst is a face at 34.0 s, 1.4 heads off, and arms
  come before heads. In the second dance, none of 71 such marks does.
- The film gives the height of a touching palm over the waistband of the follow. The played palm of
  the lead lies within 5 cm of it at 21 touches, and just past that at two. Ten touches have no such
  reading, since the film hides the waistband or the palm there.
- At 11.1 s of the first dance, the left hand of the lead is behind the back. The left elbow stands
  some 5 cm outside the sleeve there.
- Four blind viewers compared an earlier score of the first dance with the film on 2026-12-24, at
  360 moments. They named 47 differences. On enlarged film, 30 of them stood, and went into the fit.
  Seven named fingers that no drawing showed, and five named a part of the body wrongly.
- Four others compared an earlier score of the second dance with its film on 2026-12-25, at 450
  moments. They named 41 differences. None was a wrong pair of hands, a missing turn or an arm on
  the wrong side of a head. On enlarged film, 37 stood, and 36 went into the fit.
- Seven more compared the next score of each dance on that day. They named 26 differences in each,
  and 18 of each stood on enlarged film. Of those, 17 of the second dance and 16 of the first went
  into the fit. The other three need what the engine cannot do. None was a wrong pair of hands or a
  missing turn.
- A third round of seven compared the next score of each dance on that day. They named 21
  differences in the first dance and 26 in the second. On enlarged film, 13 and 20 stood, and went
  into the fit. Two rows of the first need what the engine cannot do. None was a wrong pair of hands
  or a missing turn, and one hold parted for three frames that the score had missed.
- A fourth round of four compared the next score of each dance on that day. They named 21 rows over
  both. On enlarged film, 13 stood, and 10 went into the fit. The other three need what the engine
  cannot do. None was a wrong pair of hands or a missing turn.
- **The engine has no place for a hand on a thigh, and none on an arm past its wrist.** The lead
  lays a hand on a thigh of the follow from 7.3 to 7.6 s of the first dance. From 22.6 to 22.9 s,
  the right hand of the lead lies on the fingers of the left one. The score lays it on the wrist.
- No fresh reader has compared either dance since the feet moved the bodies. The arms moved by 4 px
  in the picture in the median of the first dance, and by 2 px in the second. One look at the film
  judged each moment of the first dance that moved over 20 px, and each of the second over 24 px.
  On 2026-12-26, 20 stretches of the first moved so far again, and none of the second. The same look
  found none of them further from the film than before.
- A second reader of bodies stands in for them. SAM 3D Body read both dancers on every frame, and
  gives the legs. Its shoulders at 24 moments, its head at 38 and one of its elbows at 12 went into
  a fit too. Its heads lie 2 to 3 cm from the played heads in the median, as the camera sees them.
- The chests of that network face within 4 to 5 degrees of the played chests in the second dance. In
  the first they face within 6 degrees for the lead and 13 for the follow. It cannot judge a hand,
  since its wrists lie 7.7 cm off in the median.
- It cannot judge hips either. In the first dance it parts from the readers by over 28
  degrees at 18% of the moments. An eye that knew neither answer judged 29 of those on the film. The
  readers were nearer at 24, and stood 10 to 16 degrees off against 45 to 56. In the second dance
  they were nearer at 9 of 16, by 22 degrees against 23. So the hips stay with the readers.
- At 14.5 to 14.8 s of the second dance, two wrists cross with both hands open. The score joins the
  two hands there, since a hand rests by its end alone.
- Where the lead lays a second hand on two joined hands, that hand rests on the forearm beside them.
  The second dance shows it at 8.6 s. The engine cannot hold three hands in one stack.
- The score of the first dance keeps an older reading of the arms of the lead from 25.3 to 26.2 s.
  The newer one put the left hand too far before the body, and the right one off the back of the
  follow. A hand there lies up to 11 cm from the fit.
- A forearm can lie on a trunk, and on nothing else. In the second dance, the arm of the lead lies
  round the neck of the follow from 23.3 s on. It stands 2.5 cm off that neck in the median, and 3.9
  at most.
- The lower half of an upper arm can sink some 40 mm into its own chest. The solver keeps an arm out
  of its own chest from the elbow on, since the shoulder starts inside it.
- The head has no hair, and a foot ends at its ball.
- The legs of the social dances come from one network alone. An eye read which leg is in front at
  one moment, and nothing else of a leg. In the median of the first dance, a played knee, ankle or
  ball stands 12 to 18 px off that network. In the second it stands 7 to 18 px off. A foot slides
  over the floor, since nobody read the path of the couple.
- That network can take the left leg for the right one for a few frames. It can also turn a leg
  toward the camera and back. The fit goes straight over such frames, for 0.21 s at most. From 9.04
  to 9.42 s of the first dance the fault is longer, and the feet are out of the picture. There the
  legs stay as the network has them, so nothing shows whether they are right.
- How far a hidden hand stands from the camera is inferred, from its limbs and its contacts.
- The joined hands of the captured dances stand 17 to 25 cm from where they were captured, in the
  median of each trial. The capture itself reads two joined hands 5 to 30 cm apart.
- The lead who winds the same-name chain by three half turns ends back to back. The arm is then past
  its reach, by 0.1 mm more than the solver gives. The route stops one moment of 144 short.
- The strength of a grip, balance and footwork are absent.

## Reading a dance off video

**A wrong reading can break no law of motion.** A turn held by two hands, and read as held by one,
plays with nothing touching and every limit kept. So the simulation cannot find that fault. These
rules find it, and a law of `tests/test_couple.nim` holds each one that a law can hold.

Write five things for each hand, and leave no moment out:

- the frame where it meets something, and the frame where it parts;
- what it holds or touches;
- the manner: palm to palm, or fingers hooked;
- the place, and how it slides;
- where it goes between two contacts.

### Order of work, with a gate after each step

The aim is a dance that needs no correction from the Architect. So nothing is shown to the Architect
until each gate reads nought. Do not start a step before the gate above it reads nought.

1. Find who is who, and pin both heads by hand, four times a second. **Gate:** on a sheet of every
   frame, no box is on a bystander.
2. Measure the camera: its tilt at each frame, and its focal length. **Gate:** the trunks of both
   dancers lean toward the camera by less than one degree, on average over the stretch.
3. Read the joints with a pose reader. **Gate:** each joint that the reader copied from the dancer
   in front is marked as copied.
4. Let blind readers mark the film, two for each slice. **Gate:** the two agree, or a close look at
   the frames settles each difference.
5. Settle the holds and the rests. **Gate:** no hand is unread for 0.35 s, no rest wanders, and no
   hold ends out of sight. No marked wrist of a joined hand is far from the hand that it holds.
6. Fit both bodies, the holds and the marks at once, under the limits of the engine. **Gate:** no
   seen joint is 60 px off, no body leaps, and nothing meets, on a frame or between two. The hips
   agree with both readers, with the height of the waistband and with where the feet stand. The
   shoulders agree with the pose reader or with the enlarged film. Joined hands stay joined, and
   each hand at rest lies within 1 cm of the place where it was read. No sure face is 30 degrees
   off, no arm is thrown harder than people throw it, and the two joined pairs have one winding
   number.
7. Play the dance in the engine, repair it, and write each repair back into the score. **Gate:** one
   play is clean, so nothing is blocked, overrun or hasty. No touch has 7 mm of air under it, and no
   hand turns on its wrist and back within a sixth of a second. No joint goes past its end, and no
   seen joint of the played dance is 60 px off. No joint that the film hides stands in the open.
   Under each arm that stands in the open, the film has the colour of that arm.
8. Look at the model over the film, at every fourth frame. **Gate:** you find no difference. No gate
   above reads worse than for the version that the page shows, unless the film gives the reason.
   Look at each moment that moved over 20 px beside that version too, since a gate needs a mark.
9. Let fresh blind readers compare the film with the model. **Gate:** they find no difference.

A blind reader gets the frames and the instructions, and never a score, a fit or your view. At step
4, the readers give eight things. They give them 12 times a second or more, and 24 in a spin:

- the elbow and the wrist of each arm, and whether each is seen, blurred or hidden;
- the palm and the end of the fingers of each hand, off crops of that hand alone;
- the point where two joined hands meet, and what every other hand lies on, or that air shows;
- the way that each face points, and how far it nods, off crops of that head alone;
- the facing of the hips, and each whole turn with its direction;
- which hands are joined, from which frame and to which frame;
- where each hidden arm is, and who holds it;
- who stands in front, wherever the two dancers overlap.

Where the engine cannot do what the film shows, change the engine. Never leave the passage out.

A gate shows only what it measures. The marks go into the fit, so the gate of step 6 shows that the
fit took them, and not that they are true. The second reader of step 4 is the check of the marks.

### Measure the camera first

A wrong lens skews every depth and every height, and the bodies of the fit bend to hide it. Under a
guess of 752 px, each trunk leaned 5 degrees toward the camera. The fit of step 6 found 524 px.
Three sources give the camera:

- **The far heads of the crowd give the tilt.** They lie on the horizon where the camera is at the
  height of a head. Read their line by eye twice a second, and track the ceiling between.
- **The upright edges of the room give the focal length.** They meet at one point below the floor.
  The turn of the camera gives it a second time, as it moves the points of the ceiling.
- **The two dancers settle both.** The edges and the turn fit a clean lens of 420 px as well as a
  stretched one of 580 px. So one focal length and one shift of the tilt stay free in the fit.

A reader sees a facing against the line of sight to the dancer, and not against the middle of the
picture. Under a wide lens the two differ by up to 45 degrees at the sides. So the fit adds the
angle of that line to each facing.

## Faults of a reading, and the gate that catches each

Each row is a fault that a first reading makes, with its cause. The last column names the step of
the order of work above whose gate catches it.

| Fault | Cause | Step |
| --- | --- | --- |
| A hidden arm is drawn in front. | The pose reader puts it in front. | 4 |
| A hold ends as the hands go out of sight. | What is hidden is taken as absent. | 5 |
| Two hands hold a turn, and one is read. | One pair hides behind the other. | 4 |
| A turn is missing, or goes the wrong way. | The head is read for the hips. | 4 |
| A fast turn is missing. | A true reading is rejected as too fast. | 4 |
| A passage with a duck is missing. | The engine could not bend. | 7 |
| The two change places, front to back. | No reader said who stands in front. | 4 |
| A body leaps half a metre in one frame. | The fit left out a reading in silence. | 6 |
| A limb passes through a body. | The check looked at frames, and not between them. | 6 |
| A hand rests on a place that wanders. | The contact itself is wrong. | 5 |
| Fifteen stretches are wrong. | The median error was read, and not the worst. | 6, 8 |
| The played dance is 25 px off. | The fit alone was measured, at 3 px. | 7 |
| The Architect finds the fault first. | The reader of the film also judged it. | 9 |
| Bodies lean and bend where none does. | The lens was guessed, and not measured. | 2 |
| The hips face away from both readings. | The readings had too little weight. | 6 |
| A hidden arm lies on the wrong side. | The fit starts there, and cannot cross over. | 6 |
| One arm passes through another. | One reading of an arm is wrong. | 6 |
| A right mark is made wrong by hand. | A hand was taken for an elbow. | 6 |
| Joined hands part where they are hidden. | A mark of one of the two is wrong. | 5 |
| A hand at rest lies on the wrong side. | One place was read for a whole turn. | 5 |
| A shoulder goes past its end. | A hidden hand was read as fallen, and it stayed up. | 7 |
| A hand combs no hair, or stops at the ear. | The neck could not nod under the hand. | 7 |
| A hidden joint stands in the open. | Its mark was dropped, and held nothing. | 7 |
| The chest twists off the hips, or leans. | Only the hips were compared. | 6 |
| Free hands point the wrong way. | The palms were read, and never put into the score. | 7 |
| The thighs of the two dancers cross. | No pair of legs was on the list of the engine. | 7 |
| A raised elbow is drawn at the side. | It was taken for a bystander behind the head. | 4 |
| A hold goes on after its end. | The place of the hand was hidden before, and then empty. | 5 |
| A hidden hand leaps up and down. | Behind a head, no mark and no cost holds it. | 8 |
| An arm is drawn over bare floor. | No mark lies there, and only marks were compared. | 7 |
| The played dance leaves a good fit by 10 cm. | A repair moved more than the miss needed. | 7 |
| Each touch has air under it. | The engine kept a hand 15 mm off, and nothing measured it. | 7 |
| A hand that lies on an arm is dropped. | The score had no such place, and nothing said so. | 7 |
| Joined hands meet beside the place seen. | That point was read on one frame in eight. | 4 |
| A hand that passes in front is read as a touch. | The two overlap in the picture. | 4 |
| The face swings along with the chest in a spin. | No reader gave the face. | 4 |
| A hand flicks for one frame. | The viewers looked eight times a second. | 7 |
| An arm flips in depth for one frame. | The cost of the fit forgives one great leap. | 6 |
| A hold starts late, behind a head. | Its first frame in sight was read as its start. | 5 |
| A hand lies on a back, and hangs free on film. | A rest between two touches was filled in. | 5 |
| A touch on film is left out. | One measure was believed over two readers. | 5 |
| A hand round a wrist is drawn as joined fingers. | The part that is held was not read. | 4 |
| Both hips stand 5 to 18 cm too high or too low. | No reading held the height of a body. | 6 |
| The fit bars a pose that the engine allows. | It held an old copy of the limits. | 6 |
| A forearm across a body is read as a hand on it. | The part that touches was not named. | 4 |
| The chest leaves what all four pose readers give. | A rule had taken their weight away. | 6 |
| A hand on a hip is named on the ribs. | Hand and body were never set side by side. | 6 |
| A right reading never reaches the played dance. | A step used the output of an older run. | 7 |
| A gate names a fault, and the viewers name it again. | The gate was read, and not obeyed. | 9 |
| A bust is marked as the far shoulder. | Four pose readers made one error, and agreed. | 4 |
| A hand on a body looks cut off. | The engine ends it at the palm, and no fingers were drawn. | 8 |
| A dance that got better gets more findings. | Each viewer looks at other things. | 9 |
| A new reading leaves the dance as it was. | The repair gave up, and kept the older score. | 7 |
| A hidden arm copies the arm that is seen. | The pose reader has to put both arms somewhere. | 3 |
| A dancer behind the other turns with the other. | The pose reader copies the partner. | 3 |
| A forearm stands off the body under it. | The score held hands on skin, and no forearm. | 7 |
| An arm leaves its mark near the end of a touch. | The touch was read as longer than it was. | 6 |
| The cuff of a rolled sleeve is marked as an elbow. | Nobody said where the sleeve ends. | 4 |
| Four gates print nought, and judged nothing. | A file that they read did not exist. | 6 |
| A hand is called that of a bystander. | One frame was read, and not the run of frames. | 4 |
| A fast hand cuts the corner of its way. | The marks stood 0.2 s apart. | 4 |
| An arm wanders while it is out of sight. | The reader gave no place for it. | 4 |
| A face looks level where it looks down. | Nobody read the nod, and no gate said so. | 4 |
| A body stands a head's width off its place. | Heads were marked at 19 moments of 900. | 6 |
| A chest turns a tenth of a second too soon. | Faces and hips alone told the turn. | 6 |
| A repair moves a body to keep a hand on skin. | The hand slid round a shoulder. | 7 |
| An arm goes over a shoulder, and not under. | A note of the nearer arm ran too long. | 4 |
| Hips stand 50 degrees off, where readers had them right. | A network was believed unasked. | 6 |
| A knee bends backward, and hips turn past their socket. | The page guessed the shin. | 7 |
| An elbow stands 45 px low, beside its own marks. | The marks had the least weight. | 6 |
| The two dancers stand 25 to 40 cm too near. | No standing foot was held to the floor. | 6 |
| A hand stays 30 cm off the hip that it touches. | A touch pulls no harder past 10 cm. | 6 |
| A hand under an elbow is read as a third hand. | The part under each hand was not named. | 4 |
| A search ends clean, and a law fails. | The search asked less than the laws ask. | 7 |
| Each gate reads better, and an arm stands 100 px off. | No mark was there, so no gate asked. | 8 |
| A hand on a neck lets go for a tenth of a second. | Two places were read, and not the slide. | 5 |

## Rules that the faults gave

Thirty-three rules follow from the rows of the last section:

- **A hold goes on while it is hidden.** It ends only at a frame that shows the two hands apart, or
  that shows an empty place where one of them would be.
- **Say where each hidden hand goes, and not only that it is hidden.** Behind a head or a back, each
  height is hidden alike. An arm that leaves the picture gets a place past its edge. Nine of the 37
  faults that viewers found in the second dance came from a joint with no place.
- **Hidden is a reading too.** A hidden joint has something nearer to the camera over it, so compare
  each hidden mark with the model.
- **Look for a hidden limb behind the head, on both sides of it.** A small patch of skin that moves
  with the dancer, and not with the crowd, belongs to the dancer. Follow it over six frames or more,
  since one frame reads either way.
- **A hand that touches a body moves as one with it, over three frames or more.** The size of a hand
  settles nothing by itself. At 12.3 s a fist looks as long as the waist behind it is wide, and yet
  it touches, since that body stands side on. Two readers had each read the touch.
- **Read each hand by itself, off enlarged crops, and on each frame where it moves fast.** Marks of
  elbows and wrists left the hands 11 to 19 px off in the median, and up to 175. Rows of the hands
  themselves brought that to 5 to 10. A curve between marks 0.2 s apart lands 4.6 px off in the
  median, and 15 to 45 px off where a hand is fastest.
- **List what a step gives up.** Where a fit cannot reach a touch, or a score cannot hold it, the
  step says so by name. Else the fault shows only in the played dance.
- **Repair by the smallest move that serves.** Then measure the played dance against the film again,
  and not only the fit.
- **Never reject a reading because it is fast or odd.** The film decides, and not habit.
- **Report the count over a limit and the worst case.** Never report the median alone.
- **Bound each free variable that nothing measures.** It takes up the errors of all the others.
- **Ask of each freedom of a body which reading holds it.** Marks held the arms and the shoulders,
  and nothing held the hips. The edge of a garment can hold one. The waistband, read by its colour
  alone, took the middle error in the height of the hips from 2.8 to 1.4 cm.
- **Search each side of each arm over the whole stretch at once.** A fit that goes downhill keeps
  the side where it starts, and the wrong side can look nearly as good.
- **Let the body speak against a mark.** The length of an arm and the end of a joint bar some poses.
  Where a mark asks for such a pose, enlarge the film and read again.
- **Name the part that touches.** It is the end of the hand, the palm, the heel of the hand or the
  forearm. Then say where the hand itself is.
- **Set a touching hand against the body it touches, and not against the picture alone.** A hand can
  stand on its mark while the hip under it stands 6 cm too low. Read the palm over the waistband in
  the film, and compare that height with the same height in the model.
- **Settle each reading that a reader doubts, in the same round.** A hold doubted at 50% was kept,
  and the next viewer found it wrong. A new fit does not help there. A driver refitted eight windows
  with no new reading, and one of them came out better.
- **Hold the marks of one arm against its bones.** No picture shows a shoulder and an elbow farther
  apart than the upper arm reaches at that depth. A longer span means that one of the two marks lies
  on something else. Agreement of several pose readers does not settle it, since they share errors.
- **Print each settled reading beside the played dance, by name.** A repair can drop a reading that
  the fit had taken. So the gate lists each row that a reader settled, with the pixels it is off.
- **Judge a round by the gates, and never by the count of findings.** One stretch that had barely
  changed got 6 findings from one viewer, and 19 from the next. Use viewers to find a new kind of
  fault.
- **Each step deletes its own old output before it starts.** Three times, a step that failed left
  the output of an older run in its place, and the next step took it.
- **Start from marks and a fit, and never from a score written by hand.** To patch such a score
  corrects one place at a time, and the next fault of the same kind stays.
- **Look at each doubt of each gate on the film, before you ask a blind viewer.** A joint past its
  limit, a jump, an arm over bare floor and a mark 40 px off are four signs of one wrong reading.
  One tool draws them all on one sheet. That look found eight wrong readings, and each had stood
  through rounds of fits. A round of viewers costs $24, and the sheet costs nothing.
- **Weigh each joint of a pose reader by the outline of its own dancer.** A joint 12 px outside that
  outline keeps a tenth of its weight. So does a joint that nobody saw, and that lies on the same
  joint of the other arm.
- **Follow a thing forward to the frame where it is plain, before you say whose it is.** The hand of
  the lead was called that of a bystander twice. Half a second later it hangs from the sleeve of the
  lead.
- **A gate that judged nothing fails.** Let each gate print how many moments it judged.
- **Set each head and chest beside a reader that took no part in the fit, on every frame.** The
  follow passed behind the lead, and four pose readers of one kind gave the head of the lead for
  both. They made one mistake together, so they count as one witness. A network that is told which
  body to read kept that head within 6 px.
- **Where each start leads a fit back to one wrong pose, look for the reading that bars the right
  one.** List each note that names that limb at that moment, before you try another start.
- **Let a touch go free for up to 0.1 s where the hand slides over an edge of the body.** Else the
  search moves the whole dancer to keep it.
- **Hold in the score each part that a page draws, and let a limit judge it.** A guess of the page
  has no gate. The legs stood wrong in a fifth to a third of all moments, and the Architect saw it
  first.
- **Take the legs whole, from a network that reads one body at a time.** Its joints agree with one
  another, and those of a pose reader, taken one by one, do not.
- **Where two sources part by much, judge a blind sample on the film before you take one.** The hips
  of that network were taken for right, and four laws then failed. It had given a trust of 0.97 to
  hips that stood 50 degrees off.
- **Test each rule on a film that it was not made from.** A rule can hold on one film alone.

### The winding of two joined pairs

**While both pairs of hands hold, the two pairs wind round each other by one whole number.** Close
each pair through the floor, under the two shoulders that it joins. The linking number of the two
loops then changes only where a body turns, or where an arm passes through an arm. Take away the
changes that the turns make, and the number never changes. Three things follow:

- **A stretch with another number than the clear frames is wrong.** Either the reading there is
  wrong, or the fit went through an arm. So print the number for each frame before any search.
- **A whole turn of one body winds the two pairs by one full twist.** A pass over a head does not
  change that, since each loop closes below. So two pairs that are straight before a turn are never
  straight after it.
- **The search of arms takes the number as a cost of each pose.** So it cannot take a side that the
  two holds bar.

**Measured** on 22 December 2026, on the stretch from 28.2 s to the end of the two holds. A fit
without the number drew arms through arms at six places. A fit with it drew none. The number also
showed that one mark was wrong after a correction by hand, and that the mark of the blind reader was
right.

Two things stay with the reader. The number covers no moment where one pair alone holds. It says
nothing of an arm that passes through a body, which the gate of step 6 shows by itself.

### What the second video shows of these rules

Each of 186 recorded lessons of the first video was held against the second, on 2026-12-25:

| Verdict | Lessons |
| --- | --- |
| The cure stood, and a gate or a law judged it. | 140 |
| The way of work was kept. | 28 |
| The fault came again, past its cure. | 11 |
| The way of work was broken. | 2 |
| The second video has no such place. | 5 |

**The eleven that came again share one cause: the cure had been made by hand for one film.** Such a
cure was a list typed for that dance, the colour of its clothes, or a path in a tool. So a cure
counts as closed only where it reads its numbers from the film at hand.

**A fit with no mark of a reader is not yet good enough.** It stands 9 px from the marks in the
picture, where the fit with readers stands 4 px. In space its wrists stand 7.7 cm from that fit in
the median, and over 15 cm on 23% of frames. Readers still gave it the holds, the touches and who
stands in front. So the depth of an arm is what a program lacks most.

## Rules for a reader of a dance

The section Reading a dance off video gives the order of work that these rules serve.

### Rules that a law holds

- **Read each hand at each frame, 24 in a second.** A hold can start and end between two quarter
  seconds. The law "every hand of social dance is read at every moment" fails where a hand goes
  unread for more than 0.35 s.
- **List the hands of each whirl apart from the score.** One pair hides behind the other, or behind
  a head. The law "every whirl of social dance holds hands that are seen to hold through it"
  compares the score with that list. It also fails where a whirl is on no list.
- **Read a hidden arm from where it goes in and where it comes out.** Never take it as in front. The
  pose reader RTMW3D put an arm folded behind the back of the lead 0.21 m before it. The law "hands
  of social dance are played where they are seen" holds each such place.
- **Read the facing of the hips, and never of the head.** In a spin the head whips round first, and
  it led the hips by some 40 degrees. Draw the facing that you read on each frame as a compass, and
  look at each one. Look also for a small turn between two spins, where a dancer opens and closes.
- **Count the whole turns, and give each its direction.** A turn read the other way winds a held arm
  round the wrong side of a body. The law "dancers of social dance turn as they
  are seen to turn" compares the score with a second list of views. It fails where a turn
  is missing, is one too many, or goes the other way.

### Rules that reading alone holds

- **Look at each picture of a film yourself, before the Architect sees the page.** Lay the read
  couple beside the bare picture, one moment each quarter second, and list each mismatch. Then find
  the cause of each kind, cure it, and look at each picture again. Never ask the Architect to check
  pictures. A figure over a whole film hides a body that stands 7 cm too high all the time.
- **Where a played dance blocks at a contact, read those frames again before you change the
  engine.** In the stretch of `social`, three of four such places were misread. One was a fault of
  the engine, which `score.drawn` avoids.
- **Tell whose forearm it is by three marks.** Compare its skin with that of a known arm in the same
  light. Then find the sleeve, and the bracelet or the watch.
- **Read a crossing on every frame, enlarged five times or more.** Start where both arms are free,
  and end where they are free again. Name both ends of a limb before you mark it. A hand seen from
  its back looks like a forearm.
- **Keep the mark of a blind reader until two things speak against it.** These are the enlarged film
  and the winding of the pairs. One of them alone is not enough.
- **Give a hand at rest a new place for each quarter second of a turn.** The body turns under it, so
  one bearing for the whole rest is wrong at both ends.
- **Say what a frame shows, and what you infer.** The header of `couple/reading.nim` says how a
  hidden hand is inferred, and names no single hand.
- **Where a dancer ducks or dips, read the bend, and keep the hold and the turn.** Read how far the
  trunk leans, how far the hips go down, and how the neck nods. The hand keeps its contact.
- **Where each way out of a meeting breaks a joint, doubt the reading, and not the engine.** Ask
  where the hand is seen next. A hidden hand that comes out behind a shoulder was behind it.
- **Before you act on a suspicion, enlarge the frame, and follow the limb to its sleeve.** An arm of
  the dancer in front can look like that of the partner.
- **End a stretch where nothing goes on.** A stretch that ends inside a turn loses that turn.
- **Measure how far apart the couple stand.** By eye, that distance came out 0.1 to 0.3 m short.
  Take the shoulders and the hips of the pose reader, over the length of the trunk.
- **Print each contact of the played dance in words, and read that print against the video.** It
  shows a place that was read and never written down.
- **Draw a page of a played dance in the colours of the drawings.** Left arms are blue and right
  arms are orange, deep for the lead and plain for the follow. The bodies stay neutral. The page
  shows when, how and where each hand holds.

### A correction becomes a check

The Architect corrects a reading by eye, from the page. Then:

1. Find the frames, and read each hand in them again.
2. Put the mistake into a copy of the score, and run the laws. One of them must fail by name.
3. Where none fails, add a row to `WHIRLS`, `FACEDS` or `SEENS`, or write a law. Commit it before
   the fix. A program writes `TOUCHEDS` and `JOINEDS` from what the readers settled, so correct the
   reading there, and never the row. It gives one set of parts to each kind of place. So a hand on
   a neck can also touch the shoulder beside it, and one on an upper arm the whole arm.
4. Correct the score.
5. Look for the same mistake in the rest of the stretch.
6. Name the gate of the order of work that missed it, and add the check there.
7. Where no law can hold the correction, add its rule to the list above.

### Tools

No repository holds the video, or the tools that cut its frames. They stand on the page "Salsa side
by side", an artifact of the Architect. Its file `tools/README.txt` says what each tool does. Its
file `tools/track.json` holds both dancers in each second frame of the 190 s.

Its file `learn/PROCESS.txt` gives the commands of each step of the order of work. The folder
`learn` also holds the raw readings, the marks, the fit and each tool. A later learner can train on
them.

## Steps that still need a hand

The aim is a program that makes the modelled dance from the video alone. So each step that a person
or a reading model still does is listed here, with what can take its place. The last column is a
judgement of how hard that is, and nobody has measured it.

| Step by hand | What can take its place | How hard |
| --- | --- | --- |
| Pin both heads on the first pass. | A tracker that knows the colours of both dancers. | Low |
| Read the horizon and the upright edges. | A learned reader of the camera. | Low |
| Say which arm is nearer at a crossing. | A small network, one question for each crop. | Low |
| List the turns and places that laws hold. | A program that writes them from the readers. | Low |
| Say when each hold starts and ends. | The cheapest path of holds over all of it. | Middle |
| Tell a touch from a hand in front. | A test of whether both move as one. | Middle |
| Settle two readers who differ. | A fit of each, scored by joints and bodies. | Middle |
| Place a hidden hand. | A prior of what hands do, learned from played dances. | Middle |
| Look for differences at the end. | Gates for most of them, then two blind readers. | Middle |
| Mark limbs, hands and faces on crops. | A network for two bodies that touch. | High |
| Teach the engine what it cannot do. | Nothing yet. | High |

- **The marks are the largest gap.** For 30 s of the first film, the readers of marks, hands and
  faces cost about $90 of tokens at list price. A network needs pairs of a frame and a pose, and
  each played dance gives them. The two stretches give 1,628 frames, each with every joint, its
  sight and each touch. The engine can also draw as many made-up pairs as a learner wants.
- **The way that a chest faces needs no reader.** SAM 3D Body gives it on each frame, and no turn of
  the second dance came out otherwise. It costs no tokens, and it needs a graphics card.
- **Three rows are closed, and run without a hand.** One program writes the touches and the holds of
  the laws from what the readers settled. One driver reads the gates, fits the windows that they
  name, and keeps what got better.
- **A second driver takes a new fit into the score.** It takes each stretch that plays clean, and
  keeps the last clean score elsewhere. Then it lays in each stretch that is left, and repairs the
  whole dance round it. It keeps such a stretch only where three moved dances heal too. One stretch
  took one and a half to four minutes on 2026-12-24.
- **Each law of place stands in the fit too, with 3 cm to spare.** Without that, three hands missed
  their laws by 1 to 2 cm, and only the last step showed it.
- **Close the low rows next**, since each tool that they need stands already.
- **The last row cannot be promised away.** Where a gate stays red under readings that are right,
  the engine is wrong. It cannot yet hold three hands in one stack, or lay hip on hip.

The page "Salsa side by side" holds the same list for a program, as `learn/automation_gaps.json`.
Its file `learn/issues.json` holds each fault of the first video. Each record gives the cause, the
cure, the tool that finds the fault, and whether code, a gate or a reader stops it.

## Streams of a recording

**Each source of a dance takes one of two forms, live or recorded** (`capture/`). A source that
speaks at moments is a stream: a camera, a sensor, or a pose that a model gave. A source that lasts
is a set of spans: joined hands, a foot on the floor, the name of a move. The Architect asked for
one clear and fast structure (#1904). A model must give back any source from any others, down to one
camera that moves.

**A stream holds samples in order of time** (`capture/streams.nim`). A sample is a moment, and a
value with its trust for each part. A part is what the source can speak of alone, as one wrist in
one picture.

- **Trust belongs to a part, and not to a sample.** A camera loses one wrist and still sees the
  other. Trust is one over the square of the spread, so a part that nobody saw has none. It then
  adds nothing where readings are weighed together. Verified by the law "part that nobody saw is
  lost alone, and short loss of it is read across".
- **A live source is a recording whose end still moves.** New samples go on the end alone, and
  nothing before them changes. So a reader asks both alike. Verified by the law "live source reads
  as its recording does, at each moment that both have settled".
- **A gap is no sample.** A reader gets nothing across a gap that is longer than the stream allows,
  so nobody takes a filler for a reading. Verified by the law "gap gives no reading, and neither
  does moment outside samples".
- **A hidden part reads as if no source ever saw it, and no sample changes.** So a model learns to
  give a part back, and the source itself judges it. Verified by the law "hidden part reads as if it
  was never seen, and no sample changes".
- **A prediction is a stream of the same parts as its source.** `compared` gives its miss by part,
  and the excess over the spread of the source. An excess of zero says that the prediction is as
  good as the source can tell. Verified by the law "prediction is judged by part, and perfect one of
  noisy source has no excess".
- **A part that the prediction never read has no miss at all.** A miss of zero there would look like
  a perfect one. Verified by the law "prediction that read nothing has no miss, rather than one of
  nought".
- **A number that is no number stops at the door** (`Adding.Wrong`). So does a trust below zero, a
  chance outside zero to one, and a moment further than 73 years from the start of its clock. The
  stream or the spans stay as they were, and the next good sample goes on. Verified by the law
  "sample that holds no number is refused whole, and next good one goes on".

**A curve through four samples reads between them.** The marks of one dance of CoMPAS3D gave the
test, with every second frame left out. A straight line missed the frames left out by 6.1 mm, and
the curve by 3.0 mm. Measured 2026-12-26 by a probe outside the tree. A frame of film does not
blend, so a stream can also let each sample stand until the next one.

**A span keeps the moment when it was last seen** (`capture/spans.nim`). So a reader tells a hold
that goes on from a source that fell silent. A hold is expected to last as long as one basic step
of salsa, which is 2.5 s at 190 beats a minute. A stream at 30 frames a second would say the same
thing some 75 times. Each thing that can last has a lane of its own. Verified by the suite
`Internal: Spans`.

**Two marks set the clock of a device** (`capture/clocks.nim`). Each device counts time by its own
crystal, which runs a little fast or slow. A mark is a moment that the device and the session both
saw, as a clap. Two of them give the start and the rate, and more of them share out what each one
missed. One mark gives the start alone, and the rate is then that of the session.

**Marks can contradict each other, and then they give no clock.** A crystal stays within a
thousandth of the right rate. So a rate past that is taken as the miss of the marks. A start alone
may then miss a mark by 50 ms, which is one and a half frames of a film. Past that, the source has
no clock and does not open. Two claps close together pin no rate either, and they give the start
alone.

The rate that a file names is no clock. The files of CoMPAS3D say 30 frames a second, and their
sound shows 29.97. That is 151 ms after one dance of 2.5 minutes, measured 2026-12-26.

A sample keeps the time of its device, and the stream holds the clock. So a better clock after the
dance costs one field, and rewrites no sample. The two times are two types, and the compiler refuses
one for the other. Verified by the law "finer clock moves every sample at once, and rewrites none"
and the suite `Internal: Clocks`.

A stream takes its storage once, when it opens (Article IV.6). For a sensor, one sample is added in
7 ns and read in 360 ns. For a couple of 52 points, that is 150 ns and 4.7 µs. Measured 2026-12-26
on the machine of a delegate, beside other work, by a probe outside the tree.

- Rejected: one trust for a whole sample. A camera that loses one wrist would then lose both
  dancers.
- Rejected: joined hands as a stream. It says the same thing at each frame, and has no end.
- Rejected: a stream in the time of the session. Each better clock would then rewrite every sample.
- Cost: the longest recording is set beforehand, and a full stream refuses the rest.
- Cost: a reading after the last sample but one can move by its bend, once the next sample comes.
- Cost: a sample that comes out of order is dropped. The caller learns so, and can count it.
- Cost: a crystal that changes its rate within one song is taken as even. Nobody has measured that.
- Cost: a device with one mark drifts as its crystal has it, up to 24 ms in a song of four minutes.

**What this does not hold yet:** a stream from a real device. No page reads a stream.

## The file of a session

**One file holds what every source told, live or recorded** (`capture/sessions.nim`). Two programs
write and read it, and later a phone too. So it is Protocol Buffers, by the schema
`capture/sessions.proto`. The film and the song stay in the files that the devices wrote.

**The file is pieces, and each piece has its own length and checksum.** A piece is one `Session`,
and all pieces together are one `Session` as well. So a live session is written as a recorded one
is, on the end alone. A phone that dies loses its last piece, and no more.

- The reader stops at the first piece that is cut, changed or wrong, and says which. It keeps every
  piece before that. Two laws verify this, over each length of a file and each bit of one:
  - "file that is cut gives every piece that stands whole, and says that it was cut";
  - "no bit that changed passes as what was told".
- A piece that says what no source can tell is refused whole. Verified by the law "piece that no
  source can tell is refused whole, and leaves session as it was", over 33 such pieces.
- **The writer holds each thing that it is told to the rules of the reader** (`Journal.tell`). It
  says no at once, and puts nothing down. So one wrong number of one sensor never costs the pieces
  after it. Verified by the law "what reader would refuse is refused as it is told, and all after it
  still reads".
- **A file that was cut can go on** (`toJournal`). The caller cuts it to the bytes that the reader
  kept, and the journal then knows the sources and the end of each lane. Verified by the law "writer
  goes on with file that was cut, and it reads as if nothing had happened".
- A hold that goes on is told again with its later end, and takes the last chance that it was told.
  Its word never changes. Verified by the law "hold that is told again takes its last chance, and
  never another word".
- The size of a piece changes nothing that is read. Verified by the law "session reads back as it
  was told, however its pieces fall".

**A source is hidden with all that was made from it.** A model learns to give back a source that is
hidden from it (#1904). A pose that was worked out with a sensor on the wrist tells what that sensor
read. So each source names the sources that it was made from, and `hiddenWith` finds them all.
Verified by the law "source that is hidden takes along all that was made from it, and nothing else",
over 200 random sessions.

Neither of them opens while it is hidden, since `toStream` and `toSpans` take the hidden sources
too. A source that a model made has to name one source at least, or the program stops. Verified by
two laws:

- "source that is hidden opens no more, and neither does what was made from it";
- "source that model made says what it was made from".

**A part goes by its name, and never by its number.** So a part that joins the enum later moves no
other part. A part that the file lacks reads as unseen. A part that the reader does not know refuses
the source. Verified by the law "source is given in form that it has, and in no other".

Four minutes of a couple of 52 points, 30 times a second, take 6.0 MB. They were written in 65 ms,
and read back as a stream in 48 ms with every check. One second of them, as a live session tells it,
took 0.2 ms. Measured 2026-12-27 on the machine of a delegate, beside other work, by a probe outside
the tree.

- Rejected: one length and one checksum for the whole file. A live session would then write its
  whole file again each second, or lose everything when it stops short.
- Rejected: one message for each sample. The names of its fields would then take more room than its
  numbers, and each sample would be a decode of its own.
- Rejected: the numbers of the enum in place of its names. An enum that grows in its middle would
  then read each older file wrongly, in silence.
- Cost: `hiddenWith` hides a whole source, though one part of it alone may have come from the hidden
  one. Nothing here follows a single part.
- Cost: a source names what it was made from once, as it is declared. A model that takes in a sensor
  later has to declare a source anew.
- Cost: a mark does not say which other source heard its clap. So the clock of a camera that was set
  by a sensor still tells of that sensor, once the sensor is hidden.
- Cost: the reader holds the whole file in memory, and then the streams beside it.
- Cost: a word that lasted, as the name of a move, stays the text of the file. Its reader has to say
  what the words may be.
- Cost: a checksum finds a fault, and proves no origin. Anybody can write a file that passes.

## What a source must read

**A pose says what each camera and each sensor must read, before anything is learned.** The aim is a
model that gives back a source which is hidden from it (#1904). These readings are the first such
model, and a learned one has to do better.

**A camera is an object in the room** (`capture/cameras.nim`). It stands somewhere, looks some way,
may move and may be rolled. It says where a place falls in its picture. It also names the part of
the couple that hides a place from it. Verified by the law "place that camera sees is found again
from picture and how far off it is". Verified by the law "part hides place just where sight line,
walked in steps, passes through it".

**A motion sensor reads pull and turn in its own axes** (`capture/motions.nim`). Pull holds the
weight too, so a limb at rest reads it upward, and a limb that falls reads none. Three moments of
the limb give both. Verified by the suite `Internal: Motions`, each law of it on a motion whose
reading is known by hand.

- Rejected: a sensor that reads the change of speed alone. No real one can part it from weight.
- Cost: the lens is a pinhole, and a phone bends lines a little near the edges of its picture.
- Cost: no drift and no noise. A real sensor has both, and no board has been measured.
- Cost: a jolt that is shorter than the time between two moments is smoothed away.
- Unresolved: the roll of a sensor about its limb. The couple model holds no roll of the forearm. A
  wrist could take one from the plane of its elbow, and nothing here does that yet.

## What a sensor and a film tell each other

**A sensor on a limb says which way that limb points, once a film has seen it move**
(`capture/attitudes.nim`). One camera sees where a hand falls in its picture, and not whether the
forearm points toward it or away. A sensor on the forearm knows just that, also while a body hides
the hand.

- **The sensor follows its own turn, and leans on its pull.** The turn drifts as it adds up. The
  mean pull of the last half second is weight, so it tells which way is up. An arm that swings there
  and back cancels within that time. Verified by the law "sensor on swinging arm keeps up, through
  drift and noise, for minute".
- **A sensor that fell silent leans back the whole way**, and never past upright. Verified by the
  law "sensor that fell silent comes back toward up, however long it was, and never past it".
- **The film gives what the sensor cannot know.** That is which way it faces, since it has no
  compass, and which way the strap lies on the limb. Both stay the same for some time, so many
  moments of one film give them. Verified by the law "film tells how sensor lies on limb and which
  way it faces, though it gets fifth wrong".
- **The fit tries one angle, and derives the rest.** For each heading, one lay of the strap serves
  all moments best, and a sum gives it. So a scan over the headings finds the best of all for the
  weights of its round. The first round weighs each way alike, and each later one weighs a way less
  where it parts from the fit before. The law above holds that with one way in five wrong. A film
  that errs one way more often than that could still lead the first round astray, and no law tries
  it.
- **The pull says how far the way of the sensor bends,** once its lean and its heading are known. A
  jolt past the range of the chip gives no pull, and then no bend either.
  Three laws verify it:
  - "sensor feels how far way of its limb bends, and nobody tells it place or speed";
  - "bend that sensor felt comes out alike, though third of readings were lost";
  - "bend is none where chip gave no pull for long, and each stretch reads what is its own".
- **A limb that hangs upright all the time leaves the heading open.** The fit then gives none.
  Verified by the law "limb that hangs upright all time leaves heading open, and so does film that
  saw nothing".

**A dance that is over is read both ways, and then says more** (`stretches`). Three things change
against the live form:

- **The pull is smoothed forth and back,** so its mean is not late, and leans the sensor behind no
  limb. The smoothing goes by the time that passed, so a lost reading shifts nothing.
- **The drift of the chip comes off.** Weight stays where it is, so what turns it is drift. Least
  squares find one drift for the stretch, and hold it near nought by what the maker of the chip
  states.
- **A limb that rests for three seconds tells its drift whole,** about the upright too, which weight
  never tells. So a recording starts with a moment of rest. The best rest of a recording serves each
  stretch of it, since the chip stays the same through a break.

These laws verify it:

- "dance that is over tells drift of chip, and how sensor stood far better than live";
- "break starts stretch anew, and reading that chip had no number for breaks nothing";
- "turn that chip had no number for breaks stretch, once that lasts longer than stream spans";
- "limb that rested once tells drift of each stretch, before break and after it";
- "limb that turns evenly is no limb at rest, and weight tells so where chip cannot".

In the first law, a sensor that rested first leans 0.6 degrees off on average. The live form leans
4.5 there.

56 forearms of CoMPAS3D judged this form too, in halves: one half set the settings of that day, and
the other one gave these figures. Each says how many degrees the limb points off. The pull lagged by
0.7 s there, and the drift wandered by 0.13. Measured 2026-12-28, and not again with the settings of
now.

| Way | Drift, degrees a second | Median | 90% within | 99% within |
| --- | --- | --- | --- | --- |
| live form | 0.5 | 3.50 | 10.74 | 46.1 |
| VQF, both ways | 0.5 | 3.07 | 8.52 | 30.4 |
| `stretches` | 0.5 | 3.21 | 8.63 | 28.9 |
| live form | 3 | 5.48 | 14.70 | 47.5 |
| VQF, both ways | 3 | 3.20 | 8.85 | 31.0 |
| `stretches` | 3 | 3.41 | 9.15 | 29.1 |
| live form, after a rest | 3 | 5.81 | 16.08 | 49.4 |
| VQF, both ways, after a rest | 3 | 3.45 | 12.63 | 36.6 |
| `stretches`, after a rest | 3 | 3.54 | 12.39 | 36.3 |

The last three rows put five seconds of rest before the same dances. They also judge the moments of
that rest, so they compare with each other alone.

- Rejected: VQF, the best published way (`https://arxiv.org/abs/2203.17024`). It follows a drift
  that changes, by a Kalman filter each way, and points 0.1 to 0.2 degrees nearer at the median. One
  drift and one solve do nearly as well here, and err less at their worst.
- Cost: one drift serves the whole stretch, though a chip that warms drifts on. A drift that changed
  by some 2 degrees a second over two minutes cost 0.1 degree at the median.
- Cost: 1.3 µs for each reading, on the processor of a delegate, measured 2026-12-28.
- Cost: an even turn about the upright reads as rest, where it lasts three seconds at under 9
  degrees a second. Nothing in the sensor tells one from the other. A limb that truly rests varies
  less, so it wins where a recording holds both. Half that bound would refuse the rest of every
  second chip that drifts as its maker says.
- Unresolved: without a rest, the drift about the upright stays open, so the heading drifts on.

**The settings of the sensor come from 12 forearms of couples of Harmony4D.** A probe outside the
tree laid their dances one after other into three dances of 2.5 to 3.5 minutes, with sensors made
up. They have noise, drift, a scale that is off by a hundredth, and a strap laid at random. The film
got each fifth way wrong, and half of the others more than 20 degrees off. Measured 2027-01-02.

| Mean of the pull lags by | Median | 90% within | 99% within |
| --- | ---: | ---: | ---: |
| 0.5 s | 2.05 | 3.98 | 6.29 |
| 0.7 s | 1.77 | 3.34 | 5.15 |
| 1.0 s, as here | 1.62 | 3.09 | 4.89 |
| 1.4 s | 1.56 | 3.01 | 4.80 |
| 2.0 s | 1.56 | 3.02 | 4.82 |

- Rejected: a lag of 1.4 s. The bend of a limb that swings to and fro once a second then misses by
  more than 1 mm. The law "bend that sensor felt comes out alike, though third of readings were
  lost" refuses that.
- A chip that drifts six times as much gives the same table, within 0.02 degrees.
- Cost: each of four starts of the mean reads the first second whole. That is 0.3% more instructions
  than with 0.7 s, by the probe `followBand`.
- Cost: those dances are ballroom, and their bodies were measured ten times a second. An arm in
  salsa is flung round faster, and then errs more.

An older probe took the 56 forearms of CoMPAS3D through the live form, whose mean runs over half a
second. The way of the limb came out 3.3 degrees off at the median, and under 8.6 degrees nine times
in ten. Measured 2026-12-27. So 3.3 against 1.6 compares two forms and two kinds of dance.

- Rejected: a network that reads the raw pull and turn. Four sensors then brought 3 to 6 mm at the
  wrist, where they bring some 40 mm through their ways (#1904).
- Rejected: a sensor that leans less while its mean pull is far from weight. On the same forearms,
  nine in ten then came out under 9.8 degrees, and one in a hundred passed 46 degrees.
- Cost: the heading drifts by some 9 degrees a minute, so the fit runs again as the dance goes on.
- Cost: an arm that is flung round for longer than half a second leans the sensor over. One moment
  in a hundred was more than 38 degrees off.
- Unresolved: a real sensor. No board has been read, and the noise is that of a data sheet, recalled
  and not verified.

## A band on a limb

**A band is a board on a limb that reads its motion and the loudness of the room** (`boards/`). The
Architect has boards of the kind Arduino Nano 33 BLE Sense, and one that was seen is of the first
version (#2061). The first dance to record takes one on each wrist of the couple, and two phones
that film.

**The program of the board is Nim, and the tools of Arduino build the C++ that Nim makes.** So the
board and its recorder compile one module for the form of a packet, and cannot disagree. The verb
`boards` of `tools/build.nim` writes a sketch for each board, which the Arduino IDE opens.

**One program serves two boards** (`band.board` in `boards/band.nim`). Each board has a module with
its motion chip and its lights, and everything else is one. The Nano serves the first dance. The
small board makes the band that the Architect wants, of the size of a fitness tracker (#2061).

| Board | Module | Core | Storage | Memory |
| --- | --- | --- | ---: | ---: |
| Arduino Nano 33 BLE Sense, either | `boards/nano.nim` | `arduino:mbed_nano` 4.6.0 | 37% | 65% |
| Seeed XIAO nRF52840 Sense Plus | `boards/xiao.nim` | `Seeeduino:mbed` 2.9.3 | 41% | 71% |

Both take `ArduinoBLE` 2.1.1, and the Nano takes `Arduino_BMI270_BMM150` 1.2.4 for its newer chip.
Both were built on 2026-12-31. A Nano of the first version ran program 5 on 2026-12-28, and a phone
linked it. Program 6 ran in an emulator alone, and no small board has run yet. What this section
says of time, radio and power on a board is expected, and unmeasured, where it gives no date.

- **The program of the Nano asks at start which motion chip answers.** The second version carries
  `BMI270`, and the first one `LSM9DS1`. The print on a board of the second version says `REV2`.
- **The older chip is asked each millisecond whether it has a reading.** Nothing that this project
  found says that a wire leads from its pin to the processor. Cost: a tick comes up to 1.2 ms late.
- **The older chip reads 238 times a second by its data sheet,** since its next slower rate is 119.
  The first real one gave 234 to 235, measured 2026-12-28. It counts turn as the small board does,
  and pull by half as much again (`boards/registers_nano.nim`). The suite `Internal: Registers of
  older Nano` holds each value to a table of the data sheet.
- **The older chip can drift up to ten times more.** Its maker gives 30 degrees a second as typical,
  and `attitudes.DRIFT` takes 3. The first real one stood 3.4 off at rest. That stayed within 0.1
  over a minute, measured 2026-12-28. Another chip can stand further off, so whoever reads such a
  band gives the search a wider spread.
- **The axes of the older chip are left-handed,** as Figure 1 of its data sheet draws them. So the
  program turns `y` of both instruments over. Without that, each turn counts the other way round
  against the pull. Verified by the law "turn of older chip carries its pull along, as body that
  turns under its weight does".
  - A real band was shaken through 3,000 degrees in 11 seconds. The way up that its turns gave then
    stood 3.8 degrees off the pull, and 144 with the axes as the chip has them. Measured 2026-12-28.
- **The small board talks to its chip by registers** (`boards/registers.nim`). The suite `Internal:
  Registers` holds each value to a table of the data sheet. Rejected: the library of the maker of
  the board. It raises no pin as a reading is ready.
- **The pin of a reading stays high until the reading is fetched.** The handler of a pin looks at it
  only when it runs, so a short pulse can be gone by then. An edge that was missed would stop
  everything, so the thread waits 20 ms at most. It then throws the late reading away, whose tick
  nobody knows. The newer Nano waits so too.
- **Its chip counts turn in larger steps,** so the board turns its counts into those of a packet.
  Verified by the law "each count of chip comes out as turn that it means, or as end of range".
- **It reads 208 times a second,** where the newer Nano reads 200 times. A packet holds the tick of
  its first reading and its span, so the reader needs no rate.
- **It sleeps two hours after somebody last listened,** and two taps alone wake it. So a dancer can
  leave the phone for a break, and the band links again by itself. Two hours take some 24 mAh,
  expected. A recorder can write another time to the band (`NAME_REST`), and none does yet.
  Verified by the law "band waits for its phone as long as somebody told it, and new one does
  not".
- **A band to which nobody listened yet sleeps after five minutes.** So does one whose part does
  not start, since its cell would run flat otherwise. A band stays awake while it draws from USB,
  since a computer could not reach it otherwise. Rejected: a switch, which is one more part and
  one more hole in the housing.
- **A trap in the files of its maker:** they number the lights one too high. So the pin that they
  call blue light feeds the motion chip. The program names each pin as the processor does. Verified
  by the law "each light stands for its own pin, and none for pin that feeds motion chip".
- **It charges its cell at 100 mA,** which suits the cell of 350 mAh that the band takes.

**Three things run at once on the board** (`boards/band.nim`). An interrupt notes the tick of each
reading, a thread fetches the reading, and the loop hands packets to the radio. The thread of the
chip goes first of all, so a slow radio never delays a reading. What the band decides by its clock
stands in functions that need no board (`boards/paces.nim`), and laws drive those.

- **The loop goes before the thread of the radio, and rests a millisecond after each pass**
  (`rank`). That thread waits without rest, so nothing behind it runs for sure. Three facts of the
  library force the rest of this design:
  - With equal rank, the first real Nano never called out. In 6 seconds, its radio sent 0 times
    beside the thread of the chip, and 711 times without it. A sketch read the state of the radio.
    Measured 2026-12-28.
  - Behind the radio, the loop stood still for up to 187 ms, and the band froze twice in a minute.
    Measured on the same day. The likely cause (80%) stands in the source of the library. The
    reports of the radio ran over their 256 bytes, and the library waits for ever for a lost one.
  - The library also waits for the radio inside a pass, and the radio cannot answer while the loop
    goes first. So the thread of the chip puts the loop behind the radio once a pass takes longer
    than 5 ms (`watchLoop`).
- **In this order, the longest pause in each 5 seconds was 3 to 13 ms.** A steady link lost no
  packet in 3 min 20 s. Both were measured on the first real Nano, 2026-12-28. The law "loop goes
  before radio and rests after each pass, and gives way where pass lasts" reads the order in the
  source. The law "loop is late past what pass usually takes, and frozen past what library ever
  waits" drives the decision itself.
- **A band that stands still for 10 s starts anew by itself, and says so after.** The mark of how it
  ended outlives the start. Cost: it loses what it kept, half a minute at most. No file tells of
  that, so a reader sees a second wearing and the time between. A band that froze was in use, so it
  sleeps after two hours alone, and forgets any other time that somebody told it.
- **A motion chip that gives nothing for 2 s is started anew.** Cost: those 2 seconds are lost.
  Verified by the law "chip that gives nothing for two seconds has stopped, whenever that is".
- **A band says each 5 seconds how it does** (`sayHealth`): its readings, its packets, its longest
  pause, and what the radio holds. A phone reads it over the air, and a computer by its cable. So a
  log of a phone shows which side of a link failed. The cable takes some letters at a time, so a
  computer that never reads it stops nothing.
- **The radio sends each packet in one piece where the phone agrees, and the band asks for that**
  (`askWhole`). The library never asks. The radio then keeps to pieces of 27 bytes, and cuts each
  packet into ten. That default stands in its compiled code (`LmgrConnInit`), read on 2026-12-31.
  The wish goes up to 251 bytes, which is the most that Bluetooth allows.
  - Without it, program 8 fell behind on 6 of 8 links that lasted 5 s or more. Each of the 6 brought
    1 to 8 packets per second of 16, and the phone cut most of them. Two of them said how strong
    they were, -68 to -70 decibels. The other 2 links caught up at 46 and 86 per second, with the
    same band and phone. Measured on the first real Nano and phone, 2026-12-31.
  - So the phone most likely grants one piece for each meeting on some links, and many on others
    (inferred, 85%). Small questions went as quickly on both kinds, which speaks against a weak
    radio.
  - In the emulator, a link that carries 38 pieces per second gave the figures of that log. Program
    7 sent 2 to 6 packets per second there, and its store was full after 30 s. Program 9 kept up on
    the same link. Its store held 41 packets at most, and 0 to 2 once it sent two at a time.
    Measured 2026-12-31.
  - The code of the real radio takes the wish. In the emulator, its memory held 251 bytes and 2,120
    microseconds after the start of program 9. Measured 2026-12-31.
  - Unmeasured: a real link of a band that asks. Open: the length that both sides agree on, since
    the library drops the report of it. A phone that keeps to 27 bytes gets two packets of ten
    pieces at a time.
- **The radio gets two packets at a time, and one for 10 s after it lost one** (`heldMost`). A phone
  that grants one piece for each meeting then gets a packet at each. With one at a time, every
  second meeting carries none.
  - Program 5 gave its radio up to three, and lost every second packet of what the band had kept.
    That was 51 of 103 after a walk out of range, and 56 of 116 after the first link. Measured
    2026-12-28, on the first real Nano. Unresolved: why. It cut each packet into ten pieces, so a
    radio that sends them whole may lose none.
  - Program 8 gave one at a time, and lost none of a recording of 30 s: 466 packets, at -83 to -87
    decibels. Measured 2026-12-31.
  - In the emulator, a radio that lost half of what waited behind another packet lost 25 of 734.
    Each one came again, and none was missing at the end. Measured 2026-12-31.
- **A band whose link stands on with nobody there gets out by itself** (`way`). A library that
  misses the report of an end takes the link as standing for ever, and calls nobody. So the band
  breaks off a link that brings nothing through for 5 s, and one over which nobody asked for packets
  for 60 s. Where that link stands on for 5 s more, the band starts anew. A band that is alone also
  calls out anew each 10 s. Three laws drive that decision over time, and one reads in the source
  what the band then does.
  - In the emulator, program 7 called nobody for the 40 s after such an end. Program 10 was linked
    again 8 s after it, and 63 s after it where nobody had asked for packets. Measured 2026-12-31.
  - The first real phone once found its band no more for 2 minutes, until somebody pressed the
    button. This may be why, and nothing in that log can tell.
  - Cost: a start anew loses what the band kept, half a minute at most.
- **The recorder asks for each packet that never came** (`NAME_MISSING`, `capture/recalls.nim`). The
  band holds half a minute of packets, sent or not, and sends those again before any new one. One
  ask names up to 64 numbers, and the next one goes on where it stopped. Two laws verify this:
  - "each packet comes, though radio loses fifth of them and link breaks for 20 seconds";
  - "packets that band forgot are asked few times, and later gaps are still closed".
- Rejected: to ask for the oldest gaps first until they come. The recorder then ran after what the
  band forgot, and 55 more packets went missing in the minute after a walk of 40 s.
- It reads turn and pull some 200 times a second, over the full ranges of the chip: 2,000 degrees a
  second, and 16 weights. An arm in a fast spin stays inside both. Expected, and unmeasured on
  dancers.
- **A trial of 64 seconds lost nothing.** One Nano sent 998 packets to a phone beside it, and each
  one came. The radio held half of them 24 ms longer than the quickest one, and one of them 127 ms.
  The two clocks parted by 15 millionths. Measured 2026-12-28, with no body between.
- It keeps the loudness of each hundredth of a second, in one byte. No sound that anybody could
  listen to leaves the board. The sound of a film then sets the clock of the band.
- It keeps the packets of half a minute, by the rate of its chip. A limb that whips fills a packet
  with fewer readings, so the band then keeps less. A body between the band and its recorder stops
  the radio for seconds at a time. Verified by the law "store gives packets in order, and leaves
  out oldest ones alone where it is full".
- It sends its last eight packets again once somebody listens anew. A radio whose link breaks loses
  up to four packets that it took, and never says which. The reader drops each copy, and puts one
  that had never come in its place (`capture/tallies.nim`). The page counts its lost packets by the
  same rule. Three laws verify this:
  - "store sends its last packets again, as many as nothing overwrote, and then goes on";
  - "packets that band sends again after its link broke count once";
  - "packet that radio lost as link broke takes its place once band sends it again".
- It sets the count of packets in the radio back to zero as a link breaks. `ArduinoBLE` 2.1.1 never
  does, and it waits for ever once that count reaches four. So the program reaches a field that the
  library keeps to itself. A later library without that field stops the build.
- It counts loudness as 10 ms older than its interrupt. The driver of the microphone gives the
  buffer before the last one, by its source.
- Its light has the colour of its limb. The recorder and the board read it from one table
  (`capture/bands.nim`). It flickers red where a part of the board does not start.

**One packet is one message of the radio, of 239 bytes at most** (`capture/packets.nim`). It holds
15 readings, and eight levels of loudness. Each reading goes as its change from the one before, so
most counts take a byte or two. A limb that whips changes more, and its packet closes with fewer
readings. Two laws verify this:

- "packet comes back as it was packed, whatever limb does";
- "each reading comes out once, whole, in order, and within tenth of its millisecond".

**The board and the page put their Protocol Buffers together from one small module**
(`capture/wires.nim`). The library that sessions use allocates and raises, and does not compile to
JavaScript. Each form stands twice, in code and in a schema, and a law holds each pair together both
ways.

- Rejected: a program in the C++ of Arduino. The form of a packet would then stand in two languages.
- Rejected: MicroPython. Nobody measured whether it keeps 200 readings a second beside a radio.
- Rejected: raw sound over the radio. It takes 32 kB a second for each band, and holds speech.
- Cost: `koch check` makes the C++ and never builds it (`tests/suites/test_band.nim`). No runner has
  the tools of Arduino, or a board.

## The program of a band

**The program of the band runs in an emulator before a person loads it.** Renode 1.16.1 stands for
the board, and a motion chip of our own gives it 238 readings a second. A test build leads the
stream between the program and its radio out of the emulator. There, Bumble 0.0.236 stands for the
radio and for the phone. The files stand outside the repository. The phone was out of reach for 10
seconds in each run, and heard the band for 24 seconds after that:

| The radio loses | Missing from program 5 | Missing from program 6 |
| --- | ---: | ---: |
| every second packet of a heap | 257 of 991 | 0 of 991 |
| one packet in ten | 86 of 989 | 0 of 984 |
| one packet in five | 193 of 992 | 7 of 949 |

The radio takes 20 ms for each packet. The phone still asked for those seven as the last run ended.
Program 6 is that of commit `474e4827a`, and all of this section ran on 2026-12-31.

- The phone in these runs asks by a copy of the rule, in Python. So the table shows what the band
  does, and the suite `Internal: Recalls` holds the rule of the recorder itself.
- The radio loses packets by a rule that was made to match the log of the real band. So the table
  shows that program 6 withstands such a loss, and not that the real radio loses packets that way.
- **A silence before a link is no sign of a stuck radio.** So the band counts it only while
  somebody listens. Verified by the law "loop goes before radio and rests after each pass, and gives
  way where pass lasts".
- A program that stands still started anew after 10 s in it, and said so. A motion chip that died
  gave readings again after 2 s.
- Cost: the radio of the board and its thread are not in it. So it cannot show why the real radio
  loses packets, nor a loop that starves that thread.
- Rejected: the radio that Renode models itself. Each gap in its model that was closed showed the
  next one, and no link came about.

**The Nano takes a new program over the radio, so its cable is for the first one alone**
(`capture/updates.nim`, `boards/programs.nim`). A person who has to open a housing and find a
computer puts each update off.

**Its memory holds two whole programs, and one write of four bytes says which one starts**
(`capture/slots.nim`). A new program goes into the slot that is free, while the old one runs. The
band checks it there, and then adds one line to a record. A small starter reads that record at each
start (`boards/starter.nim`). So nothing is ever copied over a program that runs, and the power can
go at any moment.

| From | Bytes | What |
| --- | ---: | --- |
| `0x00000` | 65,536 | the bootloader of Arduino, which starts whatever stands next |
| `0x10000` | 4,096 | the starter, 1,920 bytes of it used |
| `0x11000` | 8,192 | the record, in two pages that take turns |
| `0x13000` | 483,328 | the first slot |
| `0x89000` | 483,328 | the second slot |

- **The line counts only once its checksum fits the two words before it.** So it needs all three,
  in whatever order they came. Verified by the law "power that goes at any moment leaves band that
  starts old program or new one, whole". It cuts each of 2,000 updates after each write and amid it,
  and lets the band live on with what is left.
- **A mark that was torn counts as made.** So no word is ever written twice. Verified by the law
  "mark that was torn counts as made, so three starts stay three and proof stays proof".
- **A new program starts three times at most before it proves itself, and then the old one comes
  back.** It proves itself once a phone has listened for 10 s, or once somebody offers it a next
  program. Verified by the law "program that never proves itself is started three times, and then
  old one comes back".
  - The app then says that the update did not go through. Verified by the law "band that goes back
    to its old program is told of, and can be given new one again". It says so only where the new
    program sent no packet. One that breaks after its first packets reads as an older program.
  - Cost: a program that stands still at its start does not start anew by itself. Its button has to
    be pressed, three times at most.
  - Cost: a program that sends well and takes no update proves itself too, and only a cable brings
    the next one. So each program updates to another one in the emulator before a person gets it. No
    check holds that.
- **The band writes over its old program only once it starts the new one from then on** (`isKept`).
  Memory can refuse the mark that keeps the new one, so the band reads the record again and refuses
  the update otherwise. Verified by the law "old program is written over only once new one starts
  from then on, whatever comes". No memory has refused a mark in a run.
- **The app takes an update as done once the band runs the new program, whatever it heard before.**
  The band starts that by itself, 2 s after the last byte, so a link that breaks there tells the app
  nothing. Verified by the law "update that went well is told so in end, wherever link broke round
  its last byte".
- **An update waits while something is recorded.** The band starts anew at its end, and then loses
  what it still holds. Verified by the law "update waits while something is recorded, and goes on
  after it". Cost: where the last byte came just before the recording, the band still starts anew,
  and the recording lacks its first seconds.
- The real program did the same in the emulator, on 2026-12-31. The power went at eight moments: at
  three pieces of the new program, at each word of the line, and at both marks. The old program
  came back from the first five, and the new one from the other three. A program that broke at its
  start gave way to the old one by itself.
- There, a band went from program 7 to 8 to 9, from slot to slot, each over a link that broke. Each
  link went on where the last one had ended. It refused a program of a lower number.
- Cost: each program is linked twice, since it runs only where the linker laid it. The app carries
  both, 750 kB, in one file that `capture/bundles.proto` lays out. The file says the number of its
  program, and the verb `app` stops where that is not the number of this tree.
- Cost: a program may take 483,328 bytes, half of what is left. It takes 373,000 now, and nearly all
  of that is the system and the radio of Arduino.
- Rejected: to copy the new program over the old one, as one build before this did. That copy took
  12 s, and a band that lost its power in them had no program at all.
- Rejected: a copy that a starter takes up again after such a loss. It needs one build alone, but
  keeps the 12 s, and no old program is left to go back to.
- A sketch that the Arduino IDE loads has no starter before it, and lies where the record would. So
  it takes no program, and writes no record (`isPlaced`).
- **It takes one only in the two minutes after a hand gave it power or pressed its button.** One
  that it took in them may go on later, over a link that broke. Nothing proves who sent the program.
  Cost: whoever stands by in those minutes, with a tool of their own, can load what they like. The
  start after an update opens it for two minutes more.
  - Rejected: a signature. Somebody would keep its key for ever, and a key that is lost ends each
    update over the radio.
- **It takes no bytes that cannot start the board** (`isBootable`). A checksum proves only that the
  bytes are those that were sent. The first two words of a program say where its stack and its code
  begin, and both have to lie where this slot has them.
- Laws hold what the band takes, above all these four:
  - "program comes whole, each byte once and in order, though answers go missing";
  - "head that is refused ends no update that is under way, or one that is whole";
  - "only bytes that can start board are taken for program";
  - "each page is erased once, before its first byte is written".
- Cost: `band.nim`, `programs.nim` and `starter.nim` need a board, so suites read there only the
  order of steps. The emulator alone drives them, and no check runs it.
- Cost: an older program comes back by the cable alone, once a newer one proved itself.
- Unresolved: whether the real radio stays linked while the board erases its memory. The processor
  stands still at each page then, for 85 ms by
  [one report](https://github.com/nrf-rs/nrf-hal/pull/385). The emulator has no such stop.
- Unresolved: a word that is half written can read as another value at each start, as some makers of
  memory warn. No model here does that.
- The small board takes none. Its bootloader checks a program by a sum of its own, and nobody has
  tried to write that sum from here. Its two slots would hold some 397,000 bytes each, and its
  program takes 340,000.

**Each packet names the board and the program that made it** (`Model`, `PROGRAM`). So a reader of an
old recording knows what it reads. A board keeps its program for as long as nobody loads another
one, and that is a burden on whoever wears it. Programs up to 3 name nothing, and up to 2 gave the
axes of the older chip as they are. Cost: four bytes of each packet. Verified by the law "each
packet says which board and which program made it".

## The app of a phone

**One app records a whole night: the bands, the music, how the phone moves, and a film** (`phone/`).
A person wears the bands, starts it as the night begins, and puts the phone in a pocket. It goes on
while the screen is off. A page in a browser cannot do that, since a phone stops the page.

**All that the app decides stands in one core of Nim, and Android gives it hands and ears alone.**
The Architect ruled so on #2112: Kotlin where Android calls classes of its own, and Nim for the
rest.

| Part | What it does | Language |
| --- | --- | --- |
| `cores.nim` and the modules that it imports | decides everything | Nim |
| `bridge.nim` | lets Android reach the core | Nim |
| `disks.nim` | writes the disk, into files that the phone opened | Nim |
| `view.nim`, `page.nim`, `talks.nim` | the page that a person sees | Nim, in the page |
| `android/` | radio, microphone, camera, motion, place and service | Kotlin |

- **The phone tells what happened, and does what the core asks** (`Event`, `Duty`, `Errand`). So a
  suite runs a whole night with neither a phone nor a band, on a clock that it moves.
- **The core asks one question of one band at a time, and waits for its answer.** Android drops a
  second question that comes while the first one is open.
- **A band that was worn before joins by itself on its limb,** once the search hears it. The phone
  then waits for it through each break, and nobody presses anything. Android drops that wait as its
  Bluetooth goes off, and says nothing. So the core gives it up itself, and starts a new one.
  Verified by the law "try that Android dropped with its Bluetooth is made anew once Bluetooth is on
  again".
- **The search for bands is over before any link opens** (`cores.search`). It takes the whole radio
  of the phone. Beside links, it runs only where a person asks for it, and for a tenth of the time.
  Two laws verify this:
  - "search with whole radio is over before any link opens, and each band is up to date soon";
  - "bands come back by themselves once Bluetooth is on again, and no search runs beside them".
- Cost: a band that is heard first waits for the others, up to 4 s. One that is switched on later
  joins only once a person looks for it.
- Reason: a search with the whole radio leaves little of it for a link (expected). It is not why
  links of the first real phone starved. App 10 ended its search before each link, and they starved
  all the same. Most likely, the radio of the band cut its packets into pieces (The radio sends each
  packet in one piece where the phone agrees).
- **A link that the phone cut itself is tried again after 3 s** (`MS_GONE`). Android says at once
  that such a link ended, but its radio takes longer. A try after 0.3 to 0.5 s got the old link
  back, with nobody on it, 8 times of 8. It died 0.4 to 2.5 s after the cut, and once 7.4 s after
  it. The core then waited for the band in the slow way of Android, for 11 s once. Measured in the
  logs of the first real phone, 2026-12-28 and 2026-12-31.
- **The app gives a band up in three cases alone.** A try for it gets no answer, it is no band, or 5
  links in a row broke before it sent. A band that sent once is never given up. After 5 such links
  in a row, the app tries that one each 10 s. Five laws verify how a link comes back:
  - "link that phone cut is gone before it tries again, so that no try gets dead one";
  - "link that breaks before band sends is tried anew at once, since band is near";
  - "band that is taken off and chosen again soon comes back, over dead link of phone";
  - "band that leaves often through night is back at once each time";
  - "band whose every link breaks before it sends is tried seldom, and given up if it is new".
- **The log says what a link does**, so the next fault tells its cause. It says when a search ran,
  how often the band and the phone talk, and how many packets of a late band come. Verified by the
  law "log says when search ran, how often band and phone talk, and how slowly late band sends".
- **Only *Stop*, or a phone that is nearly full, ends a recording.** A person can refuse the camera
  or the place while it runs, and it goes on without that. Verified by the law "leave that person
  refuses is told: nothing is recorded, or recording goes on without it".
- **The page says before the first night that the app keeps the place,** and one box turns that off.
  Android before 12 gives an app the place together with Bluetooth, and so never asks for it alone.
  A person who refuses the place to Android sees the box without its tick.
- **The page asks the core how all stands, and holds nothing of its own.** Android throws a page
  away as it likes, and a new one shows the same thing at once. Cost: four asks each second.
- Each byte crosses from the page to the core as a letter above 255. A letter of value nought ends a
  string in some code, and no phone was here to show whether it does so on that way.

**The core keeps the raw data as it came.** What an app that dies costs is the last second of its
bands and its sound, and the last file of its film.

- A packet goes into the recording as it came, with the moment at which it came.
- The sound is FLAC, which gives back each sample (`capture/flacs.nim`). A second program,
  `ffmpeg` 6.1, read the same samples out of it on 2026-12-31. A file of sound ends after ten
  minutes, so an app that dies costs less.
- **What the disk refuses goes back to the core, and each second brings a new try.** A recording
  that ended gives up after a minute, and says so. Cost: memory holds the rest meanwhile, up to some
  300 MB each hour, expected.
- A phone with less than 500 MB left stops the recording by itself, and saves it.
- After *Stop*, the app waits until each band has told what it held (`capture/stops.nim`). A band
  that is out of reach gets 45 s, and a person can save without it.

Three laws hold what the core and the disk do of it, and none holds what Android does:

- "night with four bands is recorded whole, over breaks in which bands leave";
- "disk that takes part of file gets rest of it later, in order";
- "disk that refuses everything is told of, and recording ends once it did so for minute".

`tools/drive/phone.ts` drives the built page against the core with four bands, and opens
the page anew while the recording goes on.

**A night of four hours went through the library as a phone calls it, and came back whole.** A
program in Java stood for the phone. It gave the library four bands, sound of 48,000 samples a
second and two motion chips from five threads at once, on 2026-12-31:

| Figure | Value |
| --- | ---: |
| Packets that came, and packets in the file | 768,000 of 768,000 |
| Time to record it | 185 s |
| Memory at most, that of Java included | 195 MB |
| Size of all files | 787 MB |

- That program is outside the repository, and no check runs it. The sound was a hum with little
  noise, so a real night takes more room.

**The app ran on Android 13, and recorded the real program of the band over Bluetooth.** Google's
emulator 37.3 ran Android here, without the help of a fast processor. Its virtual radio joined the
emulator of the band (The program of a band). A test inside the app pressed what the page presses.
All of it ran on 2026-12-31:

| What was tried | What came of it |
| --- | --- |
| 30 s of a band, sound, motion and place | 644 of 644 packets, and each source at its own pace |
| 74 s, of them 20 s out of reach | 1,573 of 1,573 packets, and one break of 22 s |
| 53 s, of them 20 s with the screen off | a whole file, and the app went on |
| 80 s of film, in files of 20 s | three files, with each of the 104 pictures that were counted |
| an app that was killed as it recorded | a file that reads whole up to then |
| a person who refuses place and camera for good | a recording that goes on without them |
| a camera that the system took away after 30 s | a whole film up to then, and a second film |
| Bluetooth off for a minute as the recording ran | a new link 3 s after it was on again |

- **The core of the app updated the real program of the band without that Android.** The software
  radio between them lost one packet in twenty, and the link broke at 91%. The band went on there,
  and came back as program 8. The core also told of a program that broke at its start.
  - Unresolved: the same over a radio of Android. That of the emulated phone did not start on the
    day of this trial.
- A minute without Bluetooth lost 629 packets of the band, some 47 s of them, since the band keeps
  no more than half a minute.
- Each of nine pictures stood within 1 µs of a stamp of the camera itself. That Android had never
  slept, so nothing shows yet that the time slept is added right. A recording keeps both stamps and
  that time, so a reader can tell, and correct it.
- The questions of that Android about leave stayed empty windows. So the refusals were set by hand,
  and no person has pressed them.
- Cost: the virtual radio takes 27 bytes at once, by its own word. A bridge of ours told the band
  251, as the radio of the board does. So these runs do not show how much a real link carries.
- The browser of that Android died at each page, also at one of a single line. So the page is held
  by its drive in Chromium alone.
- **A film takes the largest size that the camera gives, up to full HD.** The camera of that Android
  has no full HD, and refused it. Encoding took 5 to 12 s for each picture there, so the app now
  gives an encoder 30 s for its last ones. Cost: nobody has seen a film of full HD yet.
- The first of these runs led to one rule: **a link that cuts each packet is made anew after 8
  s.** A phone that did not settle on large messages cuts so, and a night of such packets would hold
  nothing. Verified by the law "link that cuts each packet is made anew, until packets come whole".
- **A film that breaks goes from the screen,** and *Film* starts the next one. The recording goes
  on.
- **The library leaves the signals of the processor alone** (`phone/bridge.nim.cfg`). Nim takes
  them for itself by default, and Java needs one of them for its own checks. The first run died of
  that within a second.

**The tools of the app come from the shared store, or from the person who makes it**
(`tools/android.nim`). The compiler of Kotlin and the library of Android come from the store by
their digests, and `drive` compiles the Kotlin at each check. So a call that Android does not have
turns the check red. A whole app needs four things more: the build tools of Google, its native kit,
the program of the band and the key.

- Rejected: Gradle, the usual way. It fetches tools by itself, and this app has six classes.
- Rejected: to write the numbers that cross twice. `phone/codes.nim` writes them for Kotlin, and the
  law "library exports each routine that Kotlin calls, with same arguments, and no other" reads both
  sides.
- `phone/manifest.nim` writes what Android reads of the app, with the reason for each leave.
- A phone takes a new app over an old one only where one key signed both. So the key is never lost,
  and never comes here.
- Cost: no check starts the app, since that Android takes nine minutes to start.
- Unresolved: a real phone. Its microphone, its camera and its habits with an app that nobody looks
  at are its own.

## A recording

**The recorder keeps all that came to it, just as it came, with the moment at which it came**
(`capture/recordings.nim`). It works nothing out. So a later reader can learn a better way, and read
an old dance again. The file stands in pieces as the file of a session does, and one module holds
that form for both (`capture/pieces.nim`).

- **One file holds each source of a phone beside its bands.** They are the motion of the phone, its
  sound, its films with each picture, its place, and what it says in words. Sound and film are files
  of their own, and the recording says when they were taken.
- **Every moment stands on the one clock of the recorder,** which never jumps. A phone tells its
  motion and its samples of sound on one such clock. Android stamps the pictures of a film on
  another one, which stops while the phone sleeps, so the app adds the time slept
  (`phone/android/Film.kt`). On the first real recording, pictures and chip agreed within 3.5 ms
  (A phone in a room). Unresolved: whether that holds after a phone has slept. So three claps still
  show whether pictures and sound agree.
- Each thing is a piece of its own, so a recorder that dies loses the last one alone. Verified by
  the law "file that is cut gives every piece that stands whole".
- A piece that is whole and yet wrong costs itself alone. The reader counts it and goes on. A band
  or a film that is wrong stops it, since later pieces count on the places of those. Two laws verify
  this:
  - "piece that no recorder writes costs itself alone, and is counted";
  - "band or film that is wrong stops reader, since what comes after counts on its place".
- **The type of each thing is its form in the file too.** A field takes its number from its place in
  its type, so one writer and one reader serve all ten kinds. Verified by the law "schema reads what
  recorder writes, and reader takes what schema writes".
- Cost: a new field joins at the end of its type, and none may leave.
- Cost: 20 bytes beside each packet. One band took 2.4 kB a second, and the motion of the phone 6.0.
  That is 34 MB and 86 MB for a night of four hours. Measured 2026-12-28 on one minute of a real
  band and phone. A dance all night fills more bytes, and nobody has measured that.
- Cost: the place where people danced is private. So a recording is as private as its film.

**One page records up to four bands** (`recorder/`). A person connects each band on the card of its
limb, and the light of the band takes the colour of that card. Four bands go on the wrists of both
dancers, or on the wrists and ankles of the lead (`recorder/places.nim`). The Architect asked for
wrists and ankles alone (#2061).

- **It is a file that a person opens from disk.** Only Chromium lets a page reach Bluetooth, and a
  page that claude.ai serves may not. So this page stands in no table of published pages.
- **A band that goes out of reach is linked again by itself,** and then sends what it kept. Verified
  by `tools/drive/recorder.ts`, which takes one band of four out of reach for 5 seconds. Its saved
  file then holds each reading, by `tools/heard.nim`.
- **Stop waits for each band that still holds a part of the dance** (`capture/stops.nim`), and the
  person can save without it. A band that is back closes its gaps first, for 5 s at most, since it
  may have forgotten some.
  - No file of 500 lacked a packet that its band held, at up to a fifth lost. Verified by the law
    "recording that was stopped has all that its band held, however late that comes back".
  - The page itself is held by the same drive. One band there leaves its gaps open for a while, and
    in another recording for good.
- **A packet from before the start belongs to no recording.** A gap can be open as a recording
  starts, and close after. Verified by the law "count that starts anew knows nothing of packets
  before it, and asks for none of them".
- **A band is up to date only once its least wait stands still for a second**
  (`capture/waits.nim`). A band that comes back sends what it kept faster than time goes, so each
  packet waits less than the one before. Verified by the law "band that was away is behind until its
  heap is through, and live second later".
- **That least wait grows by itself, by twice what two crystals part.** Else a band that runs 100
  millionths off reads as half a second behind after 83 minutes. A recording that is stopped then
  waits for it for ever. Verified by the law "band is live through whole night, however its crystal
  parts from that of page". Cost: a band that was away for ten minutes shows 120 ms less than it is
  behind.
- **Bands that stand in for real ones drive the page** (`recorder/stand_ins.nim`). They gather and
  keep packets by the code of the board. Only the radio and the chips are made up, and that radio
  loses each ninth packet. So the page has to ask for those, or its file is not whole. No real band
  has been on the page yet.
- The page draws a strip only after a packet of its band. Verified by the same drive.
- Rejected: a program for the desktop. It would need a Bluetooth library for each system.
- It asks the device to stay awake while it records, and asks again each time a person comes back to
  the page. The browser takes that right away as soon as the page is hidden.
- Cost: a recording stays in memory until it is saved. A page that dies loses the dance.

**A reader turns the recording into a session** (`capture/transcripts.nim`). Each band gives two
sources, its motion and the loudness at it, on the clock of the recorder. A band that woke anew
counts from zero, so it is a source of its own from there on. Verified by the law "band that woke
anew is source of its own, and packets that never came are counted". The phone gives its own motion
in the form that a band has, so one code follows both. Verified by the law "session holds what phone
felt, each reading once and at its moment".

**The packets that waited least set the clock of a band** (`quickest` in `capture/clocks.nim`). The
radio only ever adds time, so no arrival comes before the line that the clock follows. Such lines
are edges of the hull below the arrivals. The longest edge that a crystal can follow gives the
clock. Two laws verify this:

- "device that was away sends its heap at once, and clock still comes from what waited least";
- "session gives each reading of board, at its moment, however radio waited".

The heap of the first law is 30 seconds long, before 20 seconds live. The radio of the second waits
up to 31 ms, and at times 3 seconds. Its clock is within 1.5 ms over one minute, apart from the
least wait itself.

What this costs, and what it leaves:

- Cost: that least wait stays in the clock, and nothing in the packets tells it. The sound that a
  film heard too tells how much longer it is for one band than for another (`capture/sounds.nim`).
- A count at the end of its range is no reading, since the limb was faster than the chip can say.
- The trust of a reading is what the makers say of offset and noise at rest. `stretches` takes the
  offset of the turn off, and nothing takes off that of the pull yet.

**A film takes its clock from the sound that the bands heard too** (`capture/sounds.nim`). A phone
filmed since a moment that nobody knows, by a crystal of its own. Each band keeps how loud each
hundredth of a second was, and the film holds the whole sound. So the film is measured at each
thousandth, and all bands are laid on it at once, by the moments at which the sound rises.

- **It finds the start and the rate of the film together.** The crystals of the law part by 7 to
  10 ms over the song. Verified by the law "four bands set clock of film at both ends, though cloth
  rubs on each".
- **One place has to stand clear of the others, or there is no clock.** Loudness names six places
  where the bands may lie, and the rises say how alike each one is. For another song, the best place
  is hardly better than the next one. Verified by the law "film that heard other song sets no clock,
  and nor does silence or nothing".
- **A song that was played twice fits at two places, so it sets no clock.** That holds where cloth
  rubbed on the bands in one of the two times, and that time looks less alike. Then the second place
  stands clear of the rest. Verified by the law "song that fits at two places sets no clock, though
  cloth rubs on one of them alone".
- **The clock carries the shortest wait of the radio, and no longer one.** Each band takes a place
  of its own, which tells how much later it stands than the others. Verified by the law "band whose
  packets radio held longer is told by how much, and leaves clock alone".
- **One rate serves all bands, and each has its own place while that rate is sought.** Bands may
  have heard different parts of the film, since one slept early or woke late. With one place for
  all, the rate then leaned to make up for the waits. Verified by the law "bands that heard other
  parts of film are told as well, at one rate for all".

A probe outside the tree cut films out of two songs of 190 seconds, 310 for each row. Four made-up
bands heard them through an echo and with cloth that rubs on each. The radio held the packets of
each by up to 8 ms more or less. A film counts as off by its worse end, with the shortest wait taken
off. Measured 2026-12-28.

| Rubs a second, on each band | Length of the film | Films | Placed | Off on average | Off at most |
| ---: | --- | ---: | ---: | ---: | ---: |
| 0 | 31 to 60 s | 180 | 168 | 1.3 ms | 3.1 ms |
| 0 | 90 s and more | 130 | 130 | 1.3 ms | 2.2 ms |
| 3 | 31 to 60 s | 180 | 167 | 1.5 ms | 3.5 ms |
| 3 | 90 s and more | 130 | 130 | 1.3 ms | 2.4 ms |
| 6 | 31 to 60 s | 180 | 116 | 2.0 ms | 7.8 ms |
| 6 | 90 s and more | 130 | 124 | 1.6 ms | 7.0 ms |
| 10 | 31 to 60 s | 180 | 22 | 4.1 ms | 9.3 ms |
| 10 | 90 s and more | 130 | 45 | 2.6 ms | 5.4 ms |

No film of the 1,240 got a wrong place, and no film of the other song got a clock, in 1,240 more. Of
240 films of a song that was played twice, one got a clock, and it was the right one.

A band can stand further off than the film does. Of the 902 films that were placed, 12 had a band
over 5 ms off, and one had a band 19 ms off. In a second probe, two of four bands slept early and
two woke late, in 40 films of 56 seconds. With one place for all bands, 90% of them stood within
4.1 ms, and with a place for each within 0.5 ms.

- Rejected: a bound on how alike the best place is, which stood here first. A review laid the bands
  of one song on films of the other. Of 30 films of 15 seconds, 17 got a clock. A song that was
  played twice got a clock 200 s off in 10 runs of 18.
- Rejected: loudness itself, less its mean, in place of its rises. It came out 3 to 14 ms off on the
  same sound, since the echo of a room fades slowly.
- Rejected: the falls of loudness beside its rises. They placed 8% more films. But a band then stood
  over 9 ms off in five films of 661, and without them in none of 613.
- Rejected: each window of a few seconds placed alone, and a line through those places. A window
  that locks onto a wrong beat leaned that line by up to 47 ms.
- Cost: a film under half a minute gets no clock, and nor does a session of over six hours.
- Cost: a match takes a third of a second for three minutes, and 70 s for an hour. Measured
  2026-12-28.
- Cost: sound takes 3 ms for each metre, and no distance is taken off.
- Unresolved: a song that was played twice, where rubs drowned the time that the film saw. The other
  time then fits alone, and the clock is wrong. A caller that knows when the film began can give the
  bands about that hour alone.
- Unresolved: a real band. The echo and the rubs are made up, and no film was heard with one yet.

## One take

**One take holds all bands and films of a dance, on one clock** (`capture/takes.nim`). The recorder
sets the clock of each band by the packets that the radio held least. Each band still stands late by
a wait of its own. The film whose place in the sound is clearest tells how much longer each one
waited, and `taken` takes that off. Verified by the law "films and bands come on one clock,
though radio held packets of each band another time".

- **Films that know different bands agree through a band that both know.** A film that such a band
  links comes before a clearer one that nothing links yet. Verified by the law "films that know
  other bands agree, though one band slept early and one woke anew".
- **The take says of each band whether the sound told its wait** (`is_tied`). A band that no film
  could tell stays on the clock of the recorder. Verified by the law "film that heard other song has
  no clock, and changes nothing for bands and other film".
- **A film then tells how a band lies on its limb, and the band tells the way of that limb**
  (`told`). It says how far the way bends too, as the window of all sources takes it. Verified by
  the law "band tells way of limb and how it bends, though film gets fifth of ways wrong".
- **The fit runs over a minute, and anew for each ten seconds.** The heading of a band drifts on,
  and each packet that is lost gives it a new one. Verified by the law "heading that drifts is
  followed, through packets that are lost and band that woke anew".
- **A band tells nothing where the film saw too little of its limb.** The ways that agree with the
  fit within 30 degrees have to cover 3 seconds, and to be a quarter of all. Verified by the law
  "band tells nothing past what it read, nor off sight that is short, all noise or none".
- Cost: two films that no band links stand apart by as much as their least waits differ.

A probe outside the tree rehearsed such a dance three times. Four bands on wrists woke before
it, read captured dances of 150 seconds, and sent them by a radio that breaks off. Two films began
seconds before, and saw one way in five wrong, each moment for itself. The table gives how far the
way of a forearm points off. Each figure is the range over 24 fits, of four bands to two films in
three dances. Measured 2026-12-28.

| Fit of band to film runs over | Median | 90% within |
| --- | ---: | ---: |
| 11 s | 2.1 to 3.4 degrees | 3.8 to 7.3 degrees |
| 20 s | 1.7 to 2.8 degrees | 3.0 to 4.8 degrees |
| 60 s | 1.0 to 2.2 degrees | 2.0 to 3.9 degrees |
| 90 s | 0.9 to 2.2 degrees | 1.7 to 3.8 degrees |
| the whole dance | 1.1 to 4.1 degrees | 2.0 to 9.0 degrees |

So the fit runs over 60 seconds, and 90 seconds gain nothing. All stood 2 to 6 ms late together, and
bands and films came within 4 ms of each other. The way of a hand bent 1.7 to 3.2 mm off at the
median. One clock takes 0.6 s, and what a band tells takes 0.06 s for each film.

**A reader of film errs for some moments on end, and the fit still holds.** A second probe took the
poses that the model of one camera gave for 19 stretches of 13 to 30 seconds, off five measured
dances. Its input was what a real reader saw in the real films. One forearm of each dancer is mostly
behind a body, which is the hidden one here. The bands were made up, and stood right but for heading
and lay.

Each figure is how far a way is off, at the median and with 90% within, in degrees. Measured
2026-12-28.

| Limb that the film saw | Film alone | Off 3 s | Off 12 s | Off 30 s |
| --- | ---: | ---: | ---: | ---: |
| hidden forearms, one reader | 28 and 36 | 18 and 46 | 11 and 26 | 7 and 14 |
| other limbs of the arms, one reader | 12 and 17 | 8 and 19 | 6 and 12 | 5 and 8 |
| hidden forearms, with the network of bodies | 21 and 26 | 12 and 30 | 7 and 17 | 5 and 10 |
| other limbs of the arms, with that network | 10 and 13 | 6 and 13 | 4 and 8 | 4 and 6 |

- Off one second, the fit came out worse than the film itself in 25 to 37 cases of 100. Off
  12 seconds that was one case at most.
- As few as 0.36 of the ways of a hidden forearm agree with a right fit over 30 seconds. Ways that
  are noise alone reach 0.23, off 6 seconds or more. So a quarter is asked, and no more.
- Rejected: to ask that three in five agree. It came out better on made-up ways that stood wrong for
  20 seconds on end. On these real ones it would leave the hidden forearm out, where a band gains
  most. That is 26 of 38 cases with one reader, and 6 of 38 with the network.
- Unresolved: a reader that takes the left arm for the right one all through a fit. The band then
  tells a way 46 degrees off at the median, and nothing says so.
- Unresolved: a real band, and a strap that slides.

**One of the two phones stands still, so its path is known** (`Message.StepFilm`). It then says
where the phone that moves truly was. A probe outside the tree took ten captured dances of 150
seconds. The hand that films and the faults of reading are made up. Each figure is how far the path
of the couple over the floor is off. Measured 2026-12-28.

| How the path is found | Median | 90% within |
| --- | ---: | ---: |
| standing feet, and the turn off the room in the picture | 10.7 cm | 20.1 cm |
| standing feet, and the turn off a motion chip on the phone | 10.4 cm | 20.1 cm |
| the same, and the pull that this chip feels | 8.5 cm | 15.4 cm |
| standing feet alone, where the picture shows no room | 16.8 cm | 32.9 cm |
| a phone that stands still | 2.2 cm | 4.6 cm |

- Rejected for now: a fit that needs the motion chip of the phone that moves, or a band on it. The
  turn gains nothing where the picture shows the room, and 6 cm where it does not. The pull gains
  2 cm, and with faults of reading twice as large it lost 3 cm. A recording keeps that motion all
  the same, since a later fit can use it.
- Cost: the still phone of the probe knows its own place and turn exactly. A real one has to find
  them first, and no figure here holds that fault.
- Unresolved: whether this holds on a real film. The first dance to record has both kinds of phone,
  so it can tell.

## A camera on a stand

**A phone on a stand finds its own tilt off the dancers that it films** (`capture/tilts.nim`). A
dancer stands upright on average, and the height of both is known. So the feet say where a dancer
stands, and hips, shoulders and ears have to rise straight over them. Verified by the law "camera on
stand finds its tilt off dancers, and its height where nobody measured it".

- **A mark that lies far off counts for little.** A reader puts some marks on the other dancer.
  Verified by the law "marks that reader put on other dancer count for little".
- **A miss is measured in metres at the body, at a distance that stays fixed while two tilts are
  compared.** Else a steeper tilt brings the dancers nearer, makes each miss smaller, and wins.
  Verified by the law "camera that stands high and far, rolled far, or over dancers finds its tilt".
- **A picture that cannot tell the tilt gives none.** Each half of the dance has to show enough
  bodies with their feet. Most of its marks also have to fit the tilt that this half gives alone.
  Verified by the law "picture that cannot tell tilt gives none: feet alone, few bodies, and one on
  its head".
- **`apart` says whether the two halves agree, and not how near the tilt is.** A stand that somebody
  knocked once shows. An error that both halves share does not. Verified by the law "camera that was
  knocked during dance says that its halves part".

A probe outside the tree tried 20 standing cameras of five measured dances, whose tilt and place are
known. A real reader read the marks, off 129 to 301 moments. Each row gives the worse sign of an
error. Measured 2026-12-28.

| What is known | Tilt off, median | At most | Height off, median | At most |
| --- | ---: | ---: | ---: | ---: |
| both heights, and the height of the lens | 0.4 degrees | 0.9 | – | – |
| the same, with each dancer 2 cm wrong | 0.5 degrees | 1.0 | – | – |
| the same as the first, with the zoom 10% wrong | 0.6 degrees | 1.0 | – | – |
| both heights alone | 0.8 degrees | 2.0 | 5 cm | 16 cm |

A second probe drew 1,080 dances before cameras of nine kinds. They stood 0.2 to 5 m high and 3 to
14 m off. They looked from 20 degrees up to 60 down, and rolled by up to 45. No tilt was over 3.4
degrees off. With the height of the lens told, it was 0.03 to 0.5 at the median of each kind. One
fit in nine gave none, and we expect that the picture cut the dancers off there.

- Rejected: the zoom as a further unknown. It came out 8 to 12% wrong off a guess that was 10%
  wrong, since a longer zoom looks like dancers who stand nearer. A sheet of known size gives it.
- Rejected: more starts than two. Eight of them, from 10 degrees up to 60 down, found nothing more.
- Rejected: a miss sized by the tilt itself. A camera 3 m high and 8 m off then came out 50 degrees
  wrong. One that looks 50 degrees down came out 5 degrees too steep.
- Cost: the height of the lens came out low on each of the 20 cameras, by 5 cm at the median. A body
  whose hips and shoulders stand a little higher than ours takes most of that away.
- Cost: the shares of the body come off the one couple of those five dances, and so do the heights
  that the probe tells. So the figures flatter them.
- Cost: a body that leans one way all through leans the tilt with it.
- Unresolved: those cameras stood 1.3 m high and looked down by 1 to 9 degrees. Every other stand is
  drawn.

## A camera that moves

**A phone that somebody holds finds its place at each moment off the couple that it films**
(`capture/paths.nim`). A phone on a stand has placed both bodies by then. The second phone stands
where its own sights pass nearest to the parts of those bodies. Its film then shows a hand that a
body hides from the first phone. Verified by the law "camera that walks and shakes is found, though
bodies are guesses and some spots stray".

- **A hand that films moves smoothly, so each moment holds the ones beside it.** That carries the
  camera over moments that show nobody. Verified by the law "moments that show nobody, or two parts
  elsewhere, are bridged by ones beside them".
- **The search begins where the picture shows most of the couple.** It tries six bearings round
  them, and follows the camera from there, ahead and back. Then the whole path settles at once.
  Verified by the law "path runs back from moments that show most, as film begins with half of
  couple".
- **A part counts by how sure its reader is of it.** A reader names each part in each picture, even
  where nobody stands. Counted alike, such parts led half of the drawn paths off by a quarter of
  the way to the couple. Two laws verify that:
  - "marks of nobody, which reader hardly believes, neither begin path nor lead it off";
  - "spots that reader itself doubts count for little, though they agree and are most".
- **A film that never shows enough gives no path, and so does one that hardly fits its path.** Ten
  moments in a row have to show eight sure parts, on the mean. Then the picture has to fit the path
  by 0.4. `fit` gives that figure to the caller: how near the sights pass their parts, on the mean,
  where 10 cm off counts for half. Two laws verify that:
  - "film that never shows enough of couple gives no path";
  - "path that picture hardly fits is refused, as one of parts that stand elsewhere".
- **Each moment says how well it fits (`fits`), and nought where it shows nobody.** The camera is
  carried on there, and it is a guess. After 5 s with nobody it stood 2.5 m off, and after 20 s it
  stood 6.5 m off. So a caller takes sights from moments that fit alone.
- **A reader that takes each dancer for the other one is found out,** where the caller says which
  part is whose. The search then tries both namings, and gives the better one back (`is_swapped`).
  On 60 measured windows the true naming fitted better each time, by 0.16 at least. A wrong naming
  fitted 0.5 at the median and 0.67 at most, so `fit` alone does not show it. Verified by the law
  "reader that takes each dancer for other one is found out, and path is same".

A probe outside the tree took 120 windows of measured couples, two seconds each. One phone stood
still. The other walked, by half a metre at the median and 1.8 m at most. It swung meanwhile by 10
degrees at the median, and 21 at most. The marks came from a real reader. One window showed too
little of the couple, so the first phone stands alone there.

Each row gives how far the wrists were off, over both dancers. Measured 2026-12-28.

| What the pose was read off | Wrists off, mean | Median |
| --- | ---: | ---: |
| the phone on the stand alone | 98 mm | 87 mm |
| both phones, the second one placed by this search | 84 mm | 72 mm |
| the same, with its zoom a third too short | 84 mm | 72 mm |
| the same, with its zoom half as long again | 84 mm | 72 mm |
| both phones, the second one placed as it truly was | 83 mm | 72 mm |

**The place itself comes out far off, and the hands do not mind.** The camera stood 42 cm off at the
median, and was turned 4.5 degrees wrong. A step aside and a small turn draw nearly the same
picture from three metres. So the sights still pass near the bodies, and that is all that the pose
asks. With a wrong zoom the camera stands two metres off or more, and the sights still pass there.

A second probe drew 100 walks of each of 18 kinds. They ran from 1.5 to 8 m off and from 0.3 to 3 m
high. Phones were rolled by up to 90 degrees, shook by up to 10, and walked at up to 2 m/s. In 17
kinds, each path was found, and none stood off by a quarter of the way to the couple. In the last
one, the first phone had placed each part some 24 cm wrong, and no path was given.

The picture fitted the path by 0.56 at the worst of those windows.

One window took 8 ms, and three minutes of ten moments each second took 0.2 s. That is a release
build on the machine of a delegate.

- Rejected: a miss sized at a distance that stays fixed, as the tilt of a stand needs (A camera on a
  stand). The bodies already have places here, so no camera gains by coming nearer. The wrists came
  out the same.
- Rejected: twelve bearings at two distances each. They found nothing more, at four times the time.
- Rejected: a second round, where the pose of both phones places the second one again. The wrists
  came out the same.
- Cost: an error of the first phone goes on into the place of the second one. So the second phone
  gains nothing where the first one placed the whole couple wrong.
- Cost: the place of this camera is no measure of where the phone was.
- Cost: dancers whose names change in the midst of a film lead the path off by metres. Those moments
  fit little, and nothing corrects them.
- Cost: a mirrored picture fits by 0.72 at the median, and nothing tells it from a true one. A phone
  that films its owner may write such a picture.
- Cost: each place of the first phone counts alike, however little that phone trusts it.
- Cost: a film that is upside down goes wrong. Of 100 such walks, 29 were found, 64 were refused and
  7 came out wrong. Phones write into a film which way is up, so its reader has to turn it first.
- Unresolved: the walk and the shake of those windows are drawn, and the couples and the marks are
  real. No hand has filmed yet.
- Unresolved: the equations of this search count a look for a hundredth of what its cost counts it
  for (`pressed` and `cost`). So the path is smoothed more than the cost asks. On four drawn walks
  with noise, that was no worse. The place came out 7.2 cm off at the median, and the turn 2.0
  degrees at most. With both alike, they came out 8.0 cm and 2.6 degrees off.

## A camera in a hand

**A phone that films feels which way it looks** (`capture/phones.nim`). Its chip tells turn and
pull, as the chip of a band does, and the same code follows both (`capture/attitudes.nim`). So up is
known at each picture, though a hand moves the phone. Verified by the law "camera is known to look
where hand holds it, up to one heading".

- The hand of that law swings by some two radians a second, and the chip adds 0.3 degrees a second.
  The picture then leaned by under one degree on average, in each of the four ways to hold a phone.
- The moment of a picture is the middle of what its middle row saw. A phone reads its rows one after
  another, some 10 to 20 ms from first to last. Verified by the law "moment of picture is middle of
  what its rows saw, and shots that film dropped count not".
- A film rounds its moments anew, so a picture and its shot lie 1 to 2 µs apart on a real phone. The
  reader takes the two as one within a millisecond (`shotByPicture` of `capture/transcripts.nim`).
- Cost: the heading and the place of the camera stay open here, since the chip alone cannot tell
  them. Where the film shows a room, the next section finds both.

## A phone in a room

**One command finds where the phone was all through a recording, and judges its own answer**
(`tools/rooms.nim`). Nobody looks at a picture. A path that fails one measure is left out of the
session, and the command ends with 1.

    nim r tools/rooms.nim <file.bands> <file.session>

The film tells the shape of the room and no size. The chip tells the size, and which way is up. So
`capture/rooms.nim` solves for both at once, by least squares. It looks for the phone at each fifth
of a second, and for some 1,500 marks of the room. It also looks for what each lens and each chip
adds of its own.

1. **Marks are followed from picture to picture** (`capture/trails.nim`, `capture/greys.nim`). The
   chip says where each mark falls next, so a hand may shake.
2. **A first guess comes out of linear solves,** with no start value. Each next round then counts a
   mark that strays for less, so a person who walks through the picture does no harm alone.
3. **Films are joined by marks that both show** (`capture/returns.nim`). Marks of two films that
   look alike join nothing by themselves, since the pattern of a floor or a door repeats. Fifteen of
   them have to agree on where one picture was taken. Two pictures at least have to join each pair.
4. **Each mark is then looked for in some of the pictures that should show it.** Each picture that
   got few marks so is asked for more. Then the room is solved once more.

**Nothing about the camera is taken as fixed.** Lens, zoom, focus, exposure and pace are read for
each picture, since the hand that films changes them. A mark is found through another lens and at
another zoom, because its patch is read at the size at which both draw alike. Verified by the law
"path of phone is one that was drawn, through both films, each lens and each zoom". Its films part
by 2.8 s, a lens changes in midst of one, the zoom grows, and the light doubles.

- **A picture whose zoom nobody knows is left out.** A phone zooms its wide lens by software before
  it leaves that lens. App 12 and older note the zoom that the hand asked for, and not the real one.
  On the first real recording, 7 of such 13 pictures were zoomed by two. App 13 notes the real zoom.
  Verified by the law "picture that film lacks, or that camera told nothing of, costs itself alone".
- Cost: no measure below found those 7 pictures. Each measure reads a whole film at once, and they
  last a quarter of a second. A wall that was painted out of the film showed them.

### What holds the answer to the truth

- **Drawn rooms, whose path is known** (`tests/chambers.nim`). The phone told no lens of 24 rooms,
  those of seeds 1 to 24. Their paths were off by 0.6 cm on average, each at its median, and by 1.7
  cm in the worst one. Their size was off by 0.9% on average, and by 2.4% at most. Their height over
  the floor was off by 2.5 cm on average. Measured 2027-01-01.
- Cost: probes outside the tree took the figures of drawn rooms and drawn films in this section. The
  laws hold some of them, on fewer seeds.
- **Seven measures, each with a bound** (`capture/verdicts.nim`). On the first real recording, of 30
  s with three films and two lenses:

| Measure | What it asks | Value | Bound |
| --- | --- | ---: | ---: |
| Weight | is the pull of the ground, which nobody tells, right? | 0.4% off | 3% |
| Unseen | do marks fall right in pictures that were left out? | 3.3 px of 1,920 | 6 px |
| Gap | do chip and film agree across waits of 1 s to 8 s? | 0.17 spreads | 3 |
| Upright | do upright edges stand upright? | 0.3 degrees | 1 degree |
| Blind | how long did too few marks hold a phone that moved? | 0.4 s | 1.5 s |
| Late | do the clocks of film and chip agree? | 3.2 ms | 12 ms |
| Silent | how long did the chip say nothing? | 0 s | 0.2 s |

- Gap reads each wait between two solved pictures: a gap between films, and each step of a phone
  that lies still.
- Cost: the solver makes Gap and Late small itself. So they show a fault only where it could not.
  The other five read what it was never told.
- Cost: Unseen reads only marks that the solver kept, so it leans to the good side.
- **Recordings that were broken on purpose are refused.** The bounds stand between the good one and
  the broken ones. Those are a chip that is 20 or 60 ms late, one that weighs 8% too much, and one
  whose pull is upside down. Laws keep two of them, and one on silence:
  - "chip whose readings come late is found out, with nobody to look";
  - "chip that weighs too much is found out, since it would make room too large";
  - "long film holds, and chip that weighs too much is found out there too";
  - "chip that falls silent for half second is found out".
- **A lens that is told 8% too long does no harm,** since the solver finds its length again. The
  path then moved by 0.6 cm at the median in the worst film, and by 1.7 cm at most.
- Cost: one film of 30 s set these bounds. A longer night may need other ones, which nobody
  measured.
- **A film that is black, missing or cut costs itself alone.** Each picture is found by its time in
  the film, which the decoder tells. So a picture that is damaged moves no other one. Three laws
  verify this:
  - "picture that film lacks, or that camera told nothing of, costs itself alone";
  - "film that is black costs itself alone, and recording of such films gives no path";
  - "picture of decoder is found by its time in film", with real films and the real decoder.
- Cost: a film that is black for more than 1.5 s while the phone moves, and not as a whole, makes
  the whole path refused.
- **The path says nothing where the phone may be off by more than 0.5 m.** That is some 7 s from a
  film that is joined to the others. On the first real recording, the chip alone was off by 1 cm
  after 1 s. It was off by 24 cm after 4 s, and by 43 cm after 7 s, each at the median.
- A film that shares no mark with the others stands *loose*. The chip alone can carry the phone into
  it, from a joined film that lies 8 s off or less. Further off it has no path, and the others keep
  theirs. Verified by the law "film of other room is joined to none, so nothing is said of its
  place".

### What a lens does to the size

**A lens that is taken as perfect makes the room 10% too small.** The main lens of the first real
phone throws a mark out by up to 1% of its way from the middle. So the solver finds the bend of each
lens. A probe outside the tree fitted 252 straight edges, with nothing of the room or of the path.
It gave bends of 0.044 and -0.068. The solver finds the same shape, four fifths stronger.

- **The first real room comes out 2% too small.** One thing in it has a known width and height,
  which nobody told the solver. Its width came out 1.9% short, and its height 2.4%. Measured
  2027-01-01.
- **A lens that nobody knows may bend by some 0.05,** since a real one bends by 0.07. At 0.02, and
  with looks that weigh more, the same thing came out 4.6% and 5.2% short.
- The size stays unsure by some 2%, where the phone does not tell where its lens sits. That place
  and the size look alike in one short film. Over 24 drawn rooms, the size was off by up to 2.4%.
  Over six of them, the place of the lens was off by up to 5 cm.
- From version 13 on, the app asks the phone how each lens bends and where it sits. The solver
  starts from that (`told` of `capture/lenses.nim`). Unresolved: whether a real phone tells it.
- The chip is trusted to 2 mm/s for the root of a second. At 5, the pictures outweighed it, and
  drawn rooms came out up to 4% too small.
- **Each look at a mark counts for little,** as if it were 4 points of 1,920 off. Looks at one mark
  miss alike, so many of them tell no more than a few. At 1 point they outweighed the chip, which
  alone tells the size. Six drawn rooms then came out 1.0 cm off on average, and 0.7 cm with this.
  The upright edges of the first real recording stood 0.5 degrees off, and 0.4 with this.
- Unresolved: whether a thing of known size can say, once, where the lens of a phone sits. Each
  later recording of that phone would then have its true size.

## The films of a night

A recording runs through a night, and films are taken now and then. Most of them come from a phone
that somebody laid down, with people who move before it. This goes on from A phone in a room.

### Films that stand hours apart

**Films that stand hours apart get one room.** After some minutes the chip knows neither where the
phone is nor how it is turned. So it says nothing across more than 8 s with no film, and the marks
say all of it (`isCarried` of `capture/rooms.nim`).

- **Each stretch of films is first solved as if there were no other one** (`roughAlone`). It stands
  upright by its own weight. Then each of its pictures is placed among the marks of each other film.
  Two marks tell place and heading, since upright is known (`stances` of `capture/returns.nim`).
  Pictures that have their film turned alike vote together.
- **A phone that lies still cannot tell how far off a mark stands.** So a first guess takes each
  mark to stand 2.5 m off, and lets go of that for the least sign of another distance. Without that,
  4 of 8 such films were joined to none, since their marks came out behind the phone.
- **A film that shares marks with no other one stands as the films of its own stretch,** since the
  chip carried the phone between those. Where none of them shares a mark either, nothing tells how
  it stands.
- Three laws verify how films are laid:
  - "films minutes apart are laid beside each other, though chip wandered, and phone lay still";
  - "film is turned as most marks of its pictures say, and one in no picture shares none";
  - "films stand as first one, through other films that they share marks with".
- **Across a gap of more than 8 s, the phone is carried from one side alone** (`walked` of
  `capture/walks.nim`). That is the nearer film of those that tell the place. So that side alone
  says how sure the path is there. A film that is loose carries the phone nowhere. Verified by the
  law "phone stands no further off than path says, also where chip alone carries it between films".
- A chip that falls silent in such a gap harms nothing, since nothing is carried over it. The first
  of those laws drops a second of it there.
- On 11 drawn hands, in seven settings each, every film was joined. The settings part films by 3 s
  to 20 min, and the phone moves or lies still. Each film was off by 0.4 cm at the median, and by
  1.4 cm in the worst case. The chip alone puts a film 6.2 m off after 30 s. Each of 11 films of
  another room stayed loose. A probe outside the tree took these, with the hands of seeds 11 to 21.
- Rejected: to find how a film leans besides its heading. A chip that adds 0.3 m/s² leans a phone
  that lies still by 2.5 degrees. Such films came out the same without it, on three hands.
- Two drawn nights of 4 h, each with four films an hour or more apart, came out within 0.5 cm. One
  took 24 s and 2.6 GB. Measured 2027-01-01.
- **A drawn night of 4 h with 36 minutes of film came out within 0.1 cm.** It held twelve films of 3
  minutes each. A hand moved the phone for the first two seconds of each film, and then laid it
  down. Two people danced before it. It took 4 minutes on one core, near half of them to follow
  marks. Measured 2027-01-01, on one hand.
- Unresolved: a night with more than 20 minutes of film from a hand that moves. The command leaves
  out what comes after.
- Unresolved: a real night. Furniture moves, lights change, and people stand before the marks.

### A phone that lies still

**The chip says when the phone lies still, and then one solved picture in 4 s holds it** (`addeds`
of `capture/carries.nim`). Most films of a dance come from such a phone. It tells nothing new, and
each solved picture costs time.

- **It lies still where it sways by next to nothing, and turns no more than its chip adds.** The
  sway is 2 mrad and 3 mm within half a second, so a table beside dancers may shake. In the 30 s of
  the first real recording, which a hand held, none counted as still. Three laws verify this:
  - "hand that moves is never still, and its film is cut where too many pictures are chosen";
  - "hand that holds phone as still as it can is not still, though it turns by nought on mean";
  - "chip that falls silent does not say that phone lies still".
- **What the chip reads then is what it adds of its own.** So that is taken off all readings, in a
  straight line between two such times. What it usually adds is the middle of two minutes around
  each time, so a chip may drift far through a night. Verified by the law "phone that lies still for
  hour is solved at few pictures, and what its chip adds is gone".
- **A chip reads the same where the phone slides evenly, so the film alone says where it is.** To
  hold the phone to its place wherever its chip is still was rejected. A phone that slid by 10 cm a
  second then came out up to 18 cm off, and passed every measure. Of 20 drawn films now, at up to
  that pace, each held and was within 0.5 cm at each moment. Verified by the law "phone that slides
  evenly is followed, though its chip reads as if it lay still".
- **In the dark, the solver holds the phone to its place where the light finds it there again**
  (`rests` of `capture/rooms.nim`). That is within 3 cm. So a light that goes out for 8 s leaves
  the path 0.1 cm off. The chip alone leaves it 0.9 to 2.1 cm off on three hands. It is all that is
  left where the phone slid on, and 7 s of dark then left it up to 1.2 cm off. Verified by the law
  "light that goes out over phone that lies still does no harm".
- A drawn phone that was laid down filmed for 200 s. It took 17 s to solve, and 220 s with a
  picture each two fifths of a second. Its path was 0.1 cm off. Measured 2027-01-01.
- A film that lasts 2 s or more is solved at ten pictures or more. A mark asks for three looks, and
  a film of 3 s gave none at one picture in 4 s.
- Cost: a phone that turns evenly for minutes, by less than three degrees a second, passes for one
  that lies still. Its turn is then taken for what the chip adds.
- Unresolved: a real phone that was laid down. None was recorded yet, so the two bounds on sway are
  guesses. Where they are too tight, a film takes longer and comes out the same.

### Films of a dance

**Two people who dance before the phone do no harm.** Marks on them move, so they stray from any one
place in the room, and a mark that strays counts for less. Of 36 drawn films of 8 s, each held, and
each path was within 0.9 cm. The couple hid some 15 to 20% of the view. They go round each other,
spin, bounce and wander. Measured 2027-01-01, by a probe outside the tree with the hands of seeds 11
to 22.

- Ten people who hid a third of the view did no harm either, on two hands. With 20 people who hid
  two thirds, 4 of 8 films were refused, though each path was within 0.8 cm.
- **A phone that never moves finds its place, and not how large its room is.** It sees each mark
  from one place alone. So the room then has no floor, and the command says what to do. The phone
  has to move for some two seconds as the film begins, before somebody lays it down.
- **The room says how high the phone stood over its floor, and how sure that is** (`height` of
  `capture/rooms.nim`). It is the mean over the time of its films, since pictures stand closer while
  a hand holds the phone. The doubt comes out of the equations themselves (`spread`). Over 44 drawn
  recordings, the true error was 1.0 times that doubt at the root of the mean square, and 1.6 times
  at most. The doubt ran from 1.4 to 5.7% of the height. Measured 2027-01-01.
- A floor whose height is unsure by more than a tenth is taken away, so that no page shows a room of
  a wrong size. Of 12 drawn phones that moved for one second and then lay still, 4 had no floor.
- Six laws verify this:
  - "film of two who dance holds, and height of phone is off by no more than room says";
  - "height counts time, though pictures stand closer while hand holds phone";
  - "height counts time of films alone, since nothing shows phone between them";
  - "floor is taken away where nothing tells well how high phone stood";
  - "phone that never moves keeps its place, and its room says no height";
  - "number is said to be off by as much as it strays once each claim is off by one".
- Cost: the chip is taken to measure pull at its true scale. A chip that reads 1% too much makes the
  room 1% too large, and only Weight shows it.
- Cost: to find the doubt solves the equation once more, as one round of the solver does. It is
  damped a little for that. Undamped, rounding alone left one film of ten with no doubt, and so with
  no floor. A solve that was cut short says no doubt either (`is_near` of `capture/equations.nim`).

## What a room costs to solve

**The first real recording takes some 20 s to solve.** A drawn film from a hand takes half to one
and a half times as long as it lasts. Each way in which that was cut is below, with what it gives up
(A phone in a room). Each figure was measured on 2027-01-01, by probes outside the tree, on one core
of a cloud machine.

- The films of that recording last 14 s. Two thirds of the time go to the decoder and to following
  marks, and the decoder alone uses more than one core. The films are read at half their size. The
  path came out the same within 0.5 cm at whole size, in four times the time.
- **Marks are looked for once, and each in up to 32 pictures.** Looks at one mark miss alike, so
  many of them outweigh the chip, which alone tells the size. Three rounds in place of one put the
  path further off in 20 of 24 drawn rooms, by 0.1 cm on average. With three rounds and up to 128
  looks, the drawn film of 4 minutes came out 0.4 cm off, and 0.2 cm with this.
  - **They are looked for again where that moved the path by more than 3 cm on average.** A mark 2 m
    away then lay past the edge of the search, so many marks were missed. Verified by the law "path
    that is bent comes straight, since marks are found again where it moved far".
  - The rough path of the drawn film of 20 minutes was 26 cm off. Its marks, found once, left it 4.7
    cm off, and its own measures refused it. Found twice, they left it 0.3 cm off, and a third time
    0.4 cm.
  - Of 25 other drawn films, of up to 7 minutes, none moved by more than 2.6 cm.
  - Rejected: to ask by how much half of the path moved. The first look moved the film of 20 minutes
    by 22 cm on average, and half of it by 2 cm. So no second look ran, and the film was refused.
    Verified by the law "path counts as moved far where third of it moved, and rest stood".
- **A picture that got fewer than 60 looks so is asked for more, by marks that it still lacks.** A
  phone that lies still sees the same few marks in all of a film. With the limit for each mark
  alone, a longer film then left fewer looks to each picture, and was refused for it. Verified by
  the law "film of phone that lies still holds, though few marks are in view".
  - Cost: such a mark has as many looks as it has pictures, and time grows with them.
- **A long film keeps fewer looks in each picture** (`thinned` of `capture/rooms.nim`), since time
  grows with looks. All of a film of a minute stay, and each picture keeps 150 at least, of the
  marks that most pictures show. Verified by the law "long film keeps looks at marks that stay long,
  and short one keeps all".
  - Rejected: 500 looks in each picture of the drawn film of 20 minutes. It came out 0.2 cm off, and
    each stage took twice as long.
  - Cost: its rough path is further off with fewer looks, so its marks are looked for three times.
- **The big equation is never written down,** since it grows with the square of a film, and its
  split with the cube. Each mark says by itself what it does to a step. The solver goes down one way
  after another, and none undoes those before it (`descend` of `capture/equations.nim`). So time and
  memory grow with the film alone.
- **Two guesses tell each way together** (`Guide`). Each piece of 6 moments is solved by itself.
  Then the whole film is solved as if it bent at joints alone, smoothly between them, as a beam
  does.
  - **Each joint moves as one body,** as a film that slides or turns costs next to nothing. Such
    soft ways are what a solver of this kind finds last. So `capture/rooms.nim` says how each moment
    goes as the film moves so (`standing`). A step of a drawn room then asks for 33 ways. It asks
    for 69 where the joints cannot slide, and for 57 where they cannot turn. Verified by the law
    "step of room asks for few ways, since its claims say how film moves as one body".
  - Rejected: joints that grow too. A film that grows costs little as well, but to name that saved
    no way. Where a phone stands still, to grow is to slide, and rounding then broke the split.
  - One guide serves later rounds, until it asks for 30 ways more than it first did. A new one goes
    on from where that one stands. Verified by the law "guide that tires gives way to new one, which
    asks for no more ways than one that is first".
  - A long film has 200 joints at most, since the split of the whole grows with their cube. Verified
    by the law "film has so many joints at most, however long it is".
  - The laws of `tests/suites/test_equations.nim` verify the step, its guide and its doubt.
  - Rejected: to split the sums whole, as one square. It took as long for one minute of film, and 20
    minutes would ask for a square of 6 GB.
- **A step is done once its last way makes one thousandth of it, and no unknown alone could gain
  more.** The second part stands because a guide that left some unknown nearly free calls a step
  done that is not begun. Verified by the law "step gains what best one does by guide that left some
  unknowns nearly free".
  - What is left of a step is then up to 9 times as much as its last way, on 18 drawn films. The
    next round goes on from there. At one hundredth, one of 13 long films that show few marks came
    out twice as far off.
  - A guide that left some unknowns nearly free can hide more. Such a step gained 98% at least of
    what the best one gains, on 60 drawn films.
  - A step that is cut short says so, and then nothing says how far a number may be off. Verified by
    the law "step that is cut short says so, and then nothing says how far number may be off".
  - Rejected: to stop where the rest gains little of the whole cost. It saved two fifths of the
    time, and left out the soft ways. They gain next to nothing, and they move the path most. A
    phone that lay in the dark came out 1.7 cm off, where it comes out 0.1 cm off.
  - The first guess is solved to one millionth, since no later round repairs it. At one hundredth, 5
    of 13 long films that show few marks came out at twice their size or more.
- **Rounds end where one gains next to nothing** (`settled` of `capture/rooms.nim`).
  - Rejected: to ask besides that its step was whole, and that the claims promise no more. The path
    was the same to the last digit on 69 drawn films, one of them 20 minutes long.
- **The cost that accepts a step weighs each claim as the equations do.** Where the two differ, the
  solver finds steps that its own cost refuses, and creeps. Verified by the law "claims pull each
  unknown just as cost of room falls".
  - Rejected: to move each mark to its best place after each step. It saved a tenth of the tries on
    two films of a phone that lay still, and next to none once both weighed alike.
- Rejected: to follow marks in every second picture alone. It saves a sixth of the time.
- **A mark is compared whole only where 16 numbers leave it open.** They are how far its look goes
  along 15 directions, and what is left. Two marks are never more alike than those allow. Two laws
  verify this:
  - "no two faces are more alike than their gists allow";
  - "mark that looks most like one asked is same one that plain search finds".
- **Each film is placed among the others by 8 to 15 of its pictures,** spread over it, however long
  it is (`PICTURES_MOST`). That work grows with the square of the films. With 32 to 63 pictures, a
  drawn night of 12 films took 288 s in place of 221 s. The path was the same within 0.1 cm.
  - Cost: films then share fewer marks. The same mark stands twice in the room more often, and the
    next stage took 36 s in place of 19 s. All 77 drawn sets of films on 11 hands were joined as
    before, 0.4 cm off at the median and 1.4 cm at worst.
  - Cost: a film of 20 minutes is tried at one picture in some two minutes. So it stays loose where
    it shows for less than that what another film shows. No trial of this was made.
- **A long film is solved at fewer pictures.** Time grows with their count. So up to 300 moments
  stand a fifth of a second apart, and more stand two fifths apart at most. At four fifths, the
  first real recording was refused. Verified by the law "long film is solved at pictures further
  apart, and never past bound".
- **At most 3,000 moments are solved.** That is 20 minutes of film from a hand, and three hours from
  a phone that lies still. Their pictures alone hold 2 GB. The command says how many pictures it
  leaves out. Verified by the law "hand that moves is never still, and its film is cut where too
  many pictures are chosen".
- **A film is begun piece by piece.** The chip turns a phone by some of its own, up to a quarter of
  a degree each second. Over minutes, a guess off the chip alone bends so far that no later round
  puts it right. So pieces of 25 moments each tell how the phone turned. From a hand, that is 5 to
  10 s of film. From a phone that lies still it is up to 100 s, and the chip adds nothing then.
  - Each piece lies on the one before by the moments that both hold. Then one linear solve finds all
    places at once. Verified by the law "long film is begun near its path, though chip turns phone
    by some of its own".
  - Of 40 drawn hands that filmed for 2 minutes, no guess was bent by more than 0.033 radians. With
    pieces of 75 moments, 4 of the first 9 were bent by 0.15 or more.
  - The pull that the chip adds is left open in that guess. To take it off first would hide a chip
    that weighs too much.
  - A mark that strays far still pulls in the first four rounds. Without that, 3 of 7 such films
    came out 7 to 21 cm off, since good marks were dropped before the places had settled. With it,
    11 of 13 come out within 1.4 cm, and the worst 8 cm off. Those films show 20 to 60 marks in each
    picture, where the follower holds some 150 or more in a drawn one.
- Drawn films, whose path is known, on one core, 2027-01-01. The hand is that of seed 11. No law
  holds these, since each run takes minutes:

| Film | Moments | Time to follow and solve | Off at the median | Size off | Verdict |
| ---: | ---: | ---: | ---: | ---: | --- |
| 1 min | 246 | 68 s | 0.2 cm | 0.2% | holds |
| 2.5 min | 359 | 133 s | 0.3 cm | 0.2% | holds |
| 7 min | 988 | 232 s | 0.4 cm | 0.2% | holds |
| 20 min | 2,816 | 1,813 s | 0.4 cm | 0.2% | holds |

- Cost: one or two other jobs ran beside them, on a machine that others share. A second run of the
  same film took up to twice as long.
- Cost: a real film is read at twice the width of a drawn one, so to follow its marks takes longer.
  No long real film exists yet.
- Cost: `greys.nim` lets the C compiler reorder its sums, so the last digits differ by compiler.
- Unresolved: a real film of a dance. Drawn ones hold (Films of a dance).
- Unresolved: a second real recording. Every figure of a real phone here comes from one.
- Rejected: walls and furniture, which were found in a trial. They come after the camera is placed,
  and place nothing. They only show where the camera is wrong.
- Rejected: OpenCV. A page has to run the same code, and could not load it.

## The one pose of all sources

**Everything that was said of some moments gives one pose of the couple** (`capture/poses.nim`). A
learned model gives a guess. Then cameras, sensors, the lengths of the limbs and the joined hands
each add their terms. A source that is not there adds nothing, so one camera goes through the same
code as two cameras and eight sensors. Verified by the law "each source that joins brings hand
nearer to its place".

- **A reading of a camera is right or wrong, and never a little of both.** A right one lies near its
  line of sight. A wrong one is the hand of the other dancer, or a hand behind a body. So a place
  near the line feels all of its pull, and a place far off it feels none. That holds also for a
  reading that its reader calls certain. Verified by the law "sight that is wrong is let go, and one
  that nobody trusts adds nothing".
- **A sight that fits nowhere draws nothing.** That is a line that passes metres off the part, and a
  part that lies behind the camera. Verified by the law "sight that part lies far off, or behind,
  draws nothing and leaves each number whole". The window refuses a number that is none, a chance
  outside zero to one, and a way that is not one long.
- **A sensor puts the tip of its limb off the base, by the length of that limb.** That turns a
  forearm round that the guess has backward. Verified by the law "sensor turns round forearm that
  guess has backward along sight".
- **A sensor says how its limb jolts, and the guess has no say in that.** The pull that a sensor
  feels, less weight, is how speed changes. Added up twice over a tenth of a second, it says how far
  the way of the hand bends (`bend` in `capture/attitudes.nim`). So a moment that the camera saw
  well holds the moments beside it, where the hand was hidden or misread. Verified by the law "hand
  keeps to way that sensor on it felt, where guess wanders and no camera sees".
- **Joined hands stand a palm apart, and never at one place.** The marks of two joined hands stand
  12 cm apart. On two measured couples, the middle half of the holds had them 8 to 14 cm apart. In
  CoMPAS3D it was 14 to 19 cm. Verified by the law "hands that are joined come to palm apart, off
  either side, and others stay".
- **The correction of the guess goes smoothly over time**, and the hand itself may jolt. Verified by
  the law "what is seen at one moment moves moments beside it too, and each further one less".
- **All windows of a dance keep one beat**, and a curve runs between the beats. A window reads ten
  moments a second. Pictures asked at another rate each get a window that reads other frames than
  its neighbour, and then the hands shake. The table below gives the share of hands that jolt by
  over 15 cm from one picture to the next and back. The wrists miss by the same either way.
- **A last window over all pictures clears what the curve cuts through.** The curve between two
  beats knows no body. Alone, it leads a limb over 5 cm into the other body in one picture of six.
  So a second window takes that curve as its guess, 3 cm loose, with the limbs, the solids and the
  holds. No picture is so deep after it. It takes 0.25 s for a film of 28 s (measured
  2026-12-27).
- **No limb stays inside the other body.** Each limb and trunk is a line with a thickness, and two
  that may not meet push each other out. Flesh gives 2 cm before that counts. Verified by the law
  "limb that guess has in body comes out, and one that stands clear stays". Two lines that cross at
  one place part too, square to both, and so do two joined hands. Verified by the law "limbs that
  cross at one place part, and so do joined hands that guess puts at one".
- **A dancer stands in balance, and no source needs to say so.** The weight stands over the feet, or
  between them. Each moment asks that alone, so the last moment of a live dance is held as well as
  each other one. Verified by the law "dancer whose trunk guess has behind feet comes back at each
  moment, as far as trust lets".
- **The answer never fits worse than the guess.** Each round takes a line for each bend and solves
  it, and goes there only where the cost falls.

| Hands that jolt, by share | Clear film | Blurred film |
| --- | ---: | ---: |
| Each picture with a window of its own | 4.1% | 18% |
| All windows on one beat | 0.5% | 4.5% |
| The pose that was set by hand | | 12% |

Measured 2026-12-27 on two films of 28 s, by a probe outside the tree.

A probe outside the tree gave it 180 windows of a measured couple of Harmony4D, for each row below.
The model had never seen that couple. The pictures and their readings are real, and the sensors are
computed off the measured motion. The figure is the mean miss of a wrist, measured 2026-12-27.

| What the window holds | Model alone | Settled | Settled, with eight sensors on the arms |
| --- | ---: | ---: | ---: |
| One camera | 155 mm | 145 mm | 78 mm |
| One camera, and a second reader made up | 107 mm | 100 mm | 57 mm |
| Two cameras, 60 to 130 degrees apart | 113 mm | 94 mm | 55 mm |

**The pull that a band feels brings its hand a tenth to a fifth nearer.** A probe outside the
tree took 600 windows of measured couples, with one moving camera and the network of whole bodies.
The bands are made up. They lean 1.5 degrees off about each level axis, and 5 about the upright.
Each figure is how far a hand is off in the middle of a window. Measured 2026-12-28.

| Bands, and what they say | Lead, joined | Lead, free | Follow, joined | Follow, free |
| --- | ---: | ---: | ---: | ---: |
| None | 70 mm | 125 mm | 70 mm | 146 mm |
| Wrists of the lead: ways alone | 56 mm | 86 mm | 68 mm | 147 mm |
| Wrists of the lead: ways and pull | 48 mm | 71 mm | 67 mm | 146 mm |
| Wrists of both: ways alone | 56 mm | 87 mm | 55 mm | 99 mm |
| Wrists of both: ways and pull | 48 mm | 71 mm | 47 mm | 80 mm |
| Wrists and upper arms of both: ways alone | 48 mm | 67 mm | 47 mm | 74 mm |
| Wrists and upper arms of both: ways and pull | 42 mm | 56 mm | 42 mm | 60 mm |

- **It holds for a worse pull too.** Where the pull alone leans 5 degrees off, and 20 about the
  upright, wrists of both still come 6 to 12 mm nearer. A band that is held to 2 mm of its word
  brings them further off then.
- **The bend itself comes out 2.8 mm off at the median,** and under 7.5 mm nine times in ten. It is
  58 mm long at the median. A probe took 48 forearms through dances of CoMPAS3D, with noise, drift,
  and a scale that is off by a hundredth.
- Unresolved: a real band. One that slides on its strap jolts where the arm does not.

**Balance keeps a pose that a dancer can stand in, and moves no joint nearer to the truth.** The
Architect asked for it on 2026-12-28, since a body that leans out of balance would fall. The table
gives how far the weight stands off the line between the ankles. The windows are the 180 above,
settled with the solids and no sensor, and each of their moments counts.

| Weight off the feet, half of the time and 95 in 100 | One camera | Two cameras |
| --- | ---: | ---: |
| Measured couple | 4.9 and 12.8 cm | 4.7 and 12.4 cm |
| Settled without balance | 6.3 and 13.4 cm | 5.1 and 12.8 cm |
| Settled with balance | 4.6 and 10.6 cm | 4.3 and 11.0 cm |
| Joints off the truth mid-window, without and with | 84.0 and 83.8 mm | 50.5 and 50.5 mm |
| The same at the last moment | 108.4 and 108.4 mm | 59.5 and 59.6 mm |

Measured 2026-12-28 by a probe outside the tree, with a spread of 0.035 m and a weight of 0.15. That
pair pulls as the one of now, within 2 in 100. It was set on these windows, so its likeness here is
a fit. The guess was near balance before, and no table measures a guess that leans far.

- **The spread is that of real dancers.** On 13 dances of Harmony4D, the weight stands 5.9 cm off
  that line half of the time, and under 12.5 cm for 95 in 100. The settled couple of 27 views stands
  5.3 and 11.4 cm off it. Measured 2027-01-02, outside the tree.
- Rejected: move the weight back by what its speed gains, as a push of the floor asks. It suits 70
  dances of CoMPAS3D some 0.5 cm better. But a body that falls speeds up just as its
  lean asks, so it meets that balance at no cost. A dancer whose guess stood 25 cm behind their feet
  then ended 28 to 33 cm behind them at both ends of a window. Of the 180 windows, the last moment
  was 0.3 to 0.4 mm worse than with no balance.
- Rejected: count balance whole at each moment. A dancer leans alike for some moments on end, so
  that counts one fact many times. The weight then stood 2 and 6 cm off, and the ankles went
  5 to 6 mm further from the truth.
- Cost: it knows no hand that holds a dancer up, and no foot that is in the air. It draws a dancer
  who speeds up a little too upright.
- Cost: it asks nothing of a dancer at a moment where a foot, or a part that carries weight, has no
  guess.

**Limbs that stay out of the other body cost no accuracy.** Another probe took 120 windows of each
couple on 2026-12-27, with one camera. The table gives the share of moments with a limb deeper than
5 cm in the other body. The wrists stay within 2 mm of each other in the first two rows. A measured
body is no row of round limbs, so the marks themselves put one so deep at times.

| Limbs deeper than 5 cm, by share | Couple that dances closer | Other couple |
| --- | ---: | ---: |
| Limbs that may pass | 21% | 7% |
| Limbs that push each other out | 1% | 2% |
| The measured bodies | 3 to 8% | 3 to 8% |

**Bodies are firm.** Past the flesh, 1 cm of depth weighs as much as a limb that is 2 cm too long.
No limb is deeper than 5 cm on any beat of the two films. At a third of that firmness, the clear
film has one so deep in 9% of its moments, and the blurred one in 4%. No other figure differs. The
pose that was set by hand has one so deep in 32 and 13% of the moments (measured 2026-12-27).

**The pose can say which of its hands to believe.** A reading backs a hand where it is trusted and
the settled hand lies on it. The table takes the trust, and lets it fall with the distance between
the two. Beside it stands how often the hand was over 15 cm off the pose that was set by hand. It
was measured 2026-12-27 over both films, and that pose is a guide too.

| How far a reading backs the hand | Clear film: share of hands, and wrong | Blurred film |
| --- | ---: | ---: |
| 0.8 or more | 31%, 0% | 27%, 0% |
| 0.5 to 0.8 | 26%, 2% | 22%, 2% |
| 0.2 to 0.5 | 19%, 12% | 17%, 20% |
| Less | 24%, 35% | 34%, 53% |

So a page draws a hand that nothing backs as a guess, and never as something that was seen.

One window of 21 moments takes 74 ms at most, and 19 ms on average. That is a release build on the
machine of a delegate, measured 2026-12-28 over 1,080 windows. Each window holds two cameras, four
pairs of hands and 128 pairs of limbs. So a live dance can settle its last two seconds again for
each moment, at ten moments a second.

**Each step of the solver is first divided by what each part weighs along all moments** (`brace`).
Without that, the same windows took 96 ms at most and 26 on average, and one with four bands that
feel took 60 on average. The places differ by 0.6 mm on average. One in a hundred differs by over
1 cm. We expect that a guess with two rests near it explains those. Two laws verify the solver:

- "eased pull is step that takes pull away, where parts hang on nothing but themselves";
- "solver takes few turns, since all that speaks of part weighs in what eases it".

- Rejected: a step that starts with blurred sights and sharpens them. It gave the same figures
  within 1 mm over 540 windows, at up to four times the time.
- Rejected: solving each round to the last digit. The figures were the same within 1 mm, at four
  times the time.
- Cost: it finds the nearest rest from the guess on. A forearm that the guess has backward stays so,
  where no sensor speaks against it.
- Rejected: a pull of joined hands toward one place. The hands then stand in each other, 5 to 6 cm
  apart. On the clear film, the readings that are trusted most then lie 37 mm off the hands. With
  the palm between, they lie 31 mm off.
- Rejected: a pull that reaches as far as the hands stand apart. It makes no figure better. Hands
  that stay apart do so where the hold counts as doubtful (Holds that last).
- Rejected: less trust for a reading whose hand the pose itself has hidden. A reading that is
  trusted at 93% or more is right in 75 to 87% of the cases behind a body. In sight, it is right in
  96 to 99%. But the lower trust moved the wrists by less than 1 mm.
- Rejected: a mean over all windows that hold a moment. Windows of one beat agree within that
  already, and no figure moved.
- Rejected: a second start, where the reader and the network name one place and the model stands far
  off it. Of 22 hands that were wrong so in both films, 21 stayed wrong.
- Cost: a part that the guess leaves out is not settled.
- Cost: a sight that lies a metre or more off its part draws nothing, even where it is right. So a
  guess has to stand within some half metre of the truth.
- Cost: the spreads are set by hand, on another couple than the one of the tables. The spread of
  balance is measured, and its weight is set on the couple of the tables.
- Rejected for now: ends of the joints. The guess comes from measured couples, so it seldom breaks
  one, and the ends can gain some 3% at most. Measured 2026-12-28, over 600 windows off one camera:
  - Of the hands, 1.2% stood in a trunk, 25 cm or more behind the shoulders, or on an elbow that
    bent past 145 degrees. They hold 1.6% of all that hands are off.
  - Arms that stand further from each measured arm than 999 in 1,000 measured ones hold 3.3%.
- Cost: an elbow can bend back here. The couple model holds the ends of the joints. But it moves the
  joined hands of captured dances by 17 to 25 cm (Limits of the couple model). So no reading goes
  through it whole.

## A body on its sights

**A body that a network reads off a picture first has to go where the camera saw it**
(`capture/lays.nim`). Three errors can take a body off the picture. No figure of the settled pose
shows them, and the pictures do, one by one.

- **The network takes a lens of its own.** On the blurred film it takes one of 490 px, and the
  camera has 544. Laid into the room as it stands, its body falls a median 19 px off the place that
  the network itself names. Its head and feet stand 7 to 10 cm too far out. So the body goes farther
  off, by how the two lenses differ, and then falls 2 px off. Verified by the law "body read through
  other lens covers its own place in picture again, once relaid".
- **The camera can stand too low**, since its height is guessed off the floor and the dancers. The
  model knows how high feet stand, so it lifts both bodies off their sights. The guess is 5 cm too
  low on the clear film, and 7 cm on the blurred one. With that height, the neck of the read pose
  lies 5 to 7 cm off its reading, and with the right one under 2.5 cm. On the measured couples, the
  height is right within 3 cm. The law "body that was moved whole goes back onto its sights,
  whatever wrong ones say" holds the step that finds it.
- **The network doubts itself, and that has to be heard.** For 0.2 s of the blurred film it takes a
  bystander for the follow, and its own trust says so. Moments of low trust, or where a body jumps,
  take the line between their neighbours. They are 4% of the blurred film, and 2% of the clear one.

- Rejected: letting the settling move a dancer whole, along the sight. The bodies of the measured
  couples then left their places. Their wrists got 5 to 6 mm worse.
- Rejected: the place that most readers name, trusted by how many do. Where all seven agree, a hand
  is wrong in 2 to 3% of the cases, and where four or fewer agree, in 64 to 80%. But the readers are
  of one family and err together on the same hard hands. The wrists got 2 and 7 mm worse.
- Unresolved: the limbs of the follow are still told some 4% too long for the blurred film.

## Holds that last

**The hands that stay joined come from the whole dance, and never from one moment**
(`capture/holds.nim`). The model says at each moment how likely each pair of hands is joined. A hold
lasts some two seconds, and the chance of one moment does not know that. So the likeliest run of
holds is taken, and a change has to pay for itself. Verified by the law "run is best of all runs,
each of them weighed", against each of the 16,807 runs of five moments.

- **What is common is taken out of the chance.** The model gives its chance off what it saw and off
  how often it met the pair when it learned. Where a body hides both hands, it says only that the
  pair is rare. Taken as it stands, that counts against the pair at each hidden moment. Without it,
  a hidden pair says nothing, and the hold goes on. Verified by the law "hands that nobody sees stay
  as they were seen last".
- **The caller says how common each pair was where its model learned.** Verified by the law "chance
  that model gives before it looks tells nothing, whatever dances it learned from".
- **The settled pose can refute a hold.** Hands that stay over 0.3 m apart, though the pose was told
  that they are joined, lower the chance of that pair. Then the run is found again. On two measured
  couples, all 425 holds that the model read right settle under 0.2 m. On the clear film this takes
  away a false hold of 1.2 s. Verified by the law "hold whose hands settled pose leaves apart
  is let go, and any other stays".
- **A hold that was decided counts as decided.** At a chance of 0.97, 6.6% of the joined hands of
  the clear film stayed over 0.2 m apart. At 0.999, it was 0.7%.
- **No hand holds two**, so seven holds are all there are.
- **A hold stays by a chance that falls off with time**, so moments may lie however far apart. To
  stay is never less likely than any one change. Verified by two laws. One is "moments however far
  apart are read, and those far apart each speak for themselves". The other is "hold that nobody
  sees for one moment stays, however far moments lie apart".
- **One moment that errs changes no hold.** Verified by the law of that name.

**Each of the seven holds is as common as the others before the model looks.** Shares that were
counted on dances gained nothing, so no dance has to be counted, and another style of dance needs no
other shares. The last column below took the shares of 46 dances of CoMPAS3D in place of even ones.

The table says how often the whole hold was right, all four pairs of hands with it. A probe outside
the tree measured it on 2027-01-02, at ten moments a second and with one camera. The model of that
probe learned from CoMPAS3D, and it stays outside the tree.

| Judged on | Moment by moment | Run of holds | Run, with counted shares |
| --- | ---: | ---: | ---: |
| Eight dances of Harmony4D, 12 views | 91% | 87% | 87% |
| Five dances of other couples of it, 15 views | 70% | 74% | 73% |
| Clear film, 28 s | 45% | 55% | 55% |
| Blurred film, 28 s | 28% | 26% | 26% |

- **How often a hold changes matters little.** From 0.3 to 0.6 changes a second, the first two rows
  move by 1 point at most, and the films do not move. At 0.2, the blurred film falls to 14%.
- Cost: a run gains where hands are hidden, and loses some where the model is sure of each moment.
  The first row shows that loss. The blurred film loses 2 points too, and why is not known.
- **An older probe read more of both films:** 84% of the moments of the clear one, and 77% of the
  blurred one (2026-12-27). It differs in four ways. The pose set by hand gave the lengths of the
  limbs, two chances gave one mean, shares were counted, and each run was refuted once. Which of
  these gave the difference is not measured.

Both films are judged by the holds that people saw. For the last seven seconds of the clear one, the
left arm of the lead runs behind the shoulders of the follow. Its hand comes out on the far side of
the follow, and is seen there. The reader puts that wrist where the arm goes in, and the hold brings
it out again.

That older probe judged each rejection below, and the 62% here. Its chance is the mean of two. The
model gives one off its own guess of where the hands are. The other takes how far apart the settled
pose has them. With the first alone, the blurred film reads 62%.

- Rejected: weighing a pair down where the pose itself has a hand hidden. It gained nothing on the
  clear film, and lost 5 points on the blurred one.
- Rejected: the price of a hold, which is how much worse the rest of the pose fits once that pair is
  brought together. It tells a joined pair from another in 95 and 85 of 100 cases on the two films.
  The model tells it in 97 and 89, and the price adds nothing beside it. Hands that lie together
  across the picture add nothing either.
- Rejected: taking out how common the whole hold is, and not the pair. The clear film then fell
  to 50%.
- Cost: the films are short, with twelve changes of hold in each. One stretch of the blurred film
  turns on a hair.
- Unresolved: what stands wrong on the clear film. The left hands are read as joined from 5.4 to 7.6
  s, and people saw no hold for most of that time. The right hands over the heads are not read from
  1.9 to 3.4 s, nor from 6.6 to 7.1 s.
- Unresolved: what stands wrong on the blurred film. No hold is read from 9.8 to 12.2 s, nor from
  29.2 to 31.8 s, where people saw one or two. In each such stretch of both films, the reader loses
  a hand behind a body. The next gain has to come from the pictures of the hands themselves.
- Cost: a later moment can change an earlier hold, so a live dance names some of them late.

## Pages and build

**The title of every published page is its whole path,** and `Delegations › Síncopa › Dance
Ontology › Explorer` is one. The list of pages and the tab of a browser then say where the page
belongs. `GUIDE.md`, How to build home pages, gives the form.

**On a page to read, the same path stands above the heading, and its steps are links.** They lead to
the page of the repository, to the page of the domain, and to the home page of this project. The
heading itself is short, and holds the name of the page. The home page has the first two links
alone, since its own path ends there.

**The Explorer and the Simulation show no path, since a person uses them as programs.** There, a
line over the name looks out of place. `GUIDE.md`, How to build home pages, asks for that, and the
table of pages in `README.md` gives both the state `tool`. Cost: nobody can go from such a page to
the home page of the project.

**`tools/title.nim` gives the title to three pages:** the Explorer, the Reference and the
Simulation. It gives the links to the Reference alone. Inside the project the third one is the rig
viewer, because simulation already names the body simulation. koch makes the home page, and a probe
outside the tree makes the page of turns. The page of the recorder opens from disk, so it has a
plain title and no path.

- `tests/suites/test_marks.nim` holds the path whole, in the words and the order that
  `koch name-pages` prints, with its three addresses. It holds the title of each of the three pages,
  and the short heading of two. It holds that neither program shows a step of its path. Red on
  2026-12-31, on each of six faults planted in a copy, and on 2027-01-02, on both programs with the
  path put in.
- The heading of the Explorer comes from its script. So the drive holds the heading of each page to
  the last step of its title (`tools/drive/headings.ts`). The same file refuses a path on either
  program, also one that a script writes.
- The hook on each publish refuses another title, and a page to read that lacks one of the
  addresses. It reads neither the words of the path nor its place.
- The three addresses are read while the module compiles, each from the `README.md` of its folder.
  Cost: a build stops where one of them no longer names its page as the module expects.

**A picture stands for each page on its card** (`pages/pictures/`). `curator/overseer` drew the five
of them, and `GUIDE.md`, How to build home pages, gives their size, their colours and their style.
The Reference and the Explorer show holds as their pages draw them, and the home page shows the
crossed one. Where two arms cross, a mask cuts the gap out of the lower arm alone. A stroke in the
colour of the ground cut the ring of the dancer behind it too. Each one was looked at as a card, on
2026-12-31.

Every title reads in title case. `tests/suites/test_marks.nim` holds each page of the workbench to
it. It reads the title that the page was written with, rather than a list. It reads the title of
the rig viewer from its constant (`rig_page.TITLE`). Red first, on a title in sentence case. No law
holds the title of the Explorer to title case.

**The browser comes from the environment, and the declaration says what to install.** `shot` drives
Chromium through Playwright. Rejected: an absolute path for either in `design/shot.nim`, which pins
a version in the least durable place there is (issue 62).

`tools/build.nim` declares each package of the system that the build needs, as data (`SYSTEM`, of
`Package`). Each one says what it is for, and whether an installer takes it. Each field of a
`Package` and of a source clone (`Clone`) is named and required, so an entry cannot leave one out. A
`system` verb prints those that an installer takes, one to a line,
which are all but `chromium`. The `shot` verb prints `chromium` as what the helper needs, since a
person runs the helper by hand. The verb `kotlin` needs the Java runtime and `unzip` (The app of a
phone).

`libbrotli1` serves `koch drive`, which reads the `cmap` of each font face that a page ships
(Drive). The two font faces of Commit Mono ship as `woff2`, which keeps its tables in one Brotli
stream. Verified by a run of `nim r tools/build.nim system` on 2026-12-31, which prints the six
names.

`shot.nim` takes Playwright from `DANCE_PLAYWRIGHT`, or from the bare module name that node
resolves. It takes the browser from `DANCE_CHROMIUM`, then from `chromium` beside the store of
Playwright itself (`PLAYWRIGHT_BROWSERS_PATH`), and otherwise lets Playwright resolve what it
installed. Absent Playwright stops with a finding that names the verb that says what to install,
rather than as a missing file.

`package-lock.json` pins Playwright for `drive`, and `npm ci` installs it where node resolves the
bare module name. So `shot` finds the pinned Playwright with no variable set.

Cost, stated rather than implied: the system packages carry whatever version the machine has.
Verified by a run of four routes on this machine, 2026-09-08, Node 22 and Chromium 1194 of
Playwright. With nothing set and no Playwright in the project, `shot` stops with the finding and
exit 1. `DANCE_PLAYWRIGHT`, `NODE_PATH` and `DANCE_CHROMIUM` each write the screenshots of both
themes. A path that names no browser fails loudly rather than silently. No test drives `shot`, since
`drive` renders pages and takes no screenshot.

**URLs are listed once.** The URL of every published page is in the `README.md` of this project, in
one table. `design/README.md` and `simulation/README.md` point at it rather than repeat it (Article
II.1). A page taken out of use is not listed, and its published copy can be deleted. The repository
does not treat a published copy as its record, because the log does that. Cost: a URL is not beside
the subsystem that builds the page.

**Hand-written pages are committed files, and everything a build emits is not.** The shell of the
Explorer is `pages/app/index.html`, a page that the project stands behind.

`tools/build.nim pages` copies the one shell, that of the Explorer, into `build/app/`, and compiles
the script of the Explorer beside it. It folds the two into a single file with `tools/bundle.nim`.
Generated pages stay uncommittable, because their lines run to thousands of characters.

**The dispatch of the build names each verb as a quoted label.** Koch reads those labels under
`case paramStr(1)` for the verbs that a project carries (`curator/overseer/src/checker.nim`,
`verbsDispatch`). Rejected: an enum of verbs with a case over it, which hides every verb from koch.
Cost: the usage, the dispatch and the table of the header each list the verbs.

Tool binaries land in `binaries/`, and pages land under `build/`. Test binaries land beside their
sources. The root ignore file covers all three at any depth.

Rejected: markup in Nim string constants, which costs one string-literal edit for every change of
style.

Cost: markup read at run time takes a run-time check, and not a compile-time one (Article IV.4).
`tools/bundle.nim` refuses to write the Explorer where its shell does not load the script that it
folds in.

**The verbs of the project live in a compiled driver, and not in make.** `tools/build.nim` takes one
command and runs it from the project directory. The table at the head of the file names and explains
each one except `engine` and `system`.

The verbs are the pages and their assets, the type check of the harness (`types`), and the verb that
renders every page for `koch drive` (`drive`). They are also the recordings that rewrite committed
data nothing else may edit (`modelled`, `rig`, `verdicts`, `answers`), and `record`, which runs them
all. The rest are the snapshots (`snapshots`, `confirmed`, `watched`), the floors of the planned
sweep (`floors`), the engine, the screenshot helper, the system declaration, and `clean`. Koch
drives the tests, and holds no verb for pages.

Rejected: a nimble task, which would put build logic in the virtual machine of the compiler.
Rejected: to ask koch for a verb specific to a project. Cost: the driver runs from the project
directory, because every path in it is relative. Each recording costs minutes, which is why none
runs under `pages`.

## Font faces

**Every page ships the font faces it draws with, inlined.** Headings and titles take Noto Serif,
body text takes Noto Sans, and code and data take Commit Mono. Those are the standard three of the
Architect, and what Article X.8 names. Every heading rule of every style sheet names the serif
stack. Verified by `suites/test_font_faces.nim`, test "every heading takes serif font family".

Labels drawn inside figures take Noto Sans rather than Commit Mono. The "code, data and figures" of
X.8 reads as numbers, and a label that names a hand is interface text. Every label that the code
draws names Noto Sans first. The check in `curator/overseer/src/font_families.nim` joins the
literals that `&` carries across a line end, so it reads each label (#412). It holds a label only to
a first family that X.8 names, so reading alone holds it to Noto Sans. Verified by hand with a
search of the source on 2026-10-18, which finds Noto Sans first in every stack of a label.

**No font family of the three draws every character that the pages draw, so each stack names two
more.** Noto Sans and Noto Serif draw no arrow, and Commit Mono draws no `⇄`. Noto Sans Math draws
all five arrows, and Commit Mono draws marks such as `✓` that the text font families lack. So a
stack names its own font family, then Noto Sans Math, then Commit Mono. That is the merge by
codepoint range of X.8. The maps were read with fontconfig 2.15.0 on 2026-10-03, from the whole
font faces with the digests of the store.

The wiring is verified by `suites/test_font_faces.nim`, test "every stack falls back to font
families that draw what its own font family lacks". The coverage is verified by `koch drive`
(Drive), on every page that `pages` writes, except the Explorer before `bundle` folds its script in.
That page loads `app.js` from beside it, and its hosted copy finds none there. The bundled Explorer,
`app/artifact.html`, is the same page as published, and `drive` renders it.

Rejected: Commit Mono alone, which draws no `⇄`. Rejected: another mark for `place`, which would
change the design.

**Each stack of the workbench ends at its generic family, after the faces that it ships (X.8).** So
no stack names a face that a viewer may lack. The shared sheet of `design/page.nim` holds the one
copy of the three stacks. It also copies the ligature rule of the font faces, since the audit holds
each source that names Commit Mono to it. Verified by
`suites/test_font_faces.nim`, test "every stack of workbench names font families it ships, then
generic family alone". Red first on 2026-12-11.

**Suites write pages apart from the directories that `pages` writes.** A page that a suite writes
carries no font faces. So `test_marks` writes under `build/suites/`, and `pages` dresses only
`build/app` and `build/design`. A suite page that stands where a published page stands could be
published without its font faces. `drive` renders only what `pages` dresses, and the control page
of `koch drive`.

**A dressed page that declares no charset declares UTF-8.** The Reference, the rig viewer and the
bundled Explorer are fragments, and publishing wraps each one in a document. Opened from a file,
a fragment declares no charset, so the browser guesses one from the bytes before the first
non-ASCII byte. The font face block is 5,655,720 bytes of ASCII. Behind it, Chromium 141 reads an
undeclared page as windows-1250.

So `dressPage` puts `<meta charset="utf-8">` first in a page that declares none. Verified by
`suites/test_font_faces.nim`, and by hand in Chromium 141 on 2026-10-02: every page read as UTF-8.

**Each Noto font face ships whole, as the TrueType of its own release.** Noto was chosen so that no
character of a page falls outside its font faces. A Latin subset undoes that (Article X.8, as #425
rules it). Commit Mono is no Noto, and keeps its Latin subset. Each rule declares the media type and
the format of its own file, which `formatDeclared` reads off its extension.

Verified by `suites/test_font_faces.nim`, test "every Noto font face ships whole, as TrueType of its
own release". With the Noto subsets of `@fontsource` back in its rows, that law fails on each of the
six Noto font faces. The test "each font face declares media type and format of its own file" holds
the formats.

**The hinted build of each font face of Noto Sans and Noto Serif ships, by the ruling of the
Architect on 2026-10-03 (#428).** Hinting snaps each letter to the pixel grid at small sizes, so
small text stays sharp on a screen of low density. The unhinted build of the same release holds the
same characters, and lacks the tables `cvt`, `fpgm`, `prep` and `gasp`. It also lacks the
instruction program in each glyph. So it is about 32 percent smaller: Noto Sans Regular is 610,392
bytes hinted and 418,820 unhinted. Rejected: the unhinted build of these five font faces, which
would save about 1.5 MB on each page.

Compared by hand on 2026-10-09, for Noto Sans Regular. fontconfig 2.15.0 reads the same charset from
both builds. Their tables differ in those four, in `glyf`, `head`, `loca` and `maxp`, and in the
version string of `name`.

Noto Sans Math ships its unhinted build, the file that the store declares, and the ruling keeps the
files of the store. From the Noto release 2.539, its hinted build is 966,008 bytes and its unhinted
build 646,728, fetched 2026-10-08.

Eight font faces are fetched by the `assets` verb of `tools/build.nim` into `build/fonts`, and never
committed. Each one is pinned by package or release version *and* SHA-256. The version is pinned
because an unversioned path serves whatever the host resolves that day. The digest is pinned
because the bytes are embedded in what readers open.

`design/font_faces.nim` inlines them as data URIs, and `pages` dresses every page it wrote, once,
after every writer has run. To do it there rather than in each writer is what keeps the suites free
of the network. That is **verified**: every suite passes with `build/` deleted outright.

The two font faces of Commit Mono come from `@fontsource` 5.3.0, by way of `cdn.jsdelivr.net`. The
six Noto font faces come whole from the releases of the Noto project, by the same host. They are
2.013 for Noto Sans and Noto Serif, and 2.539 for Noto Sans Math. All are under the
**SIL Open Font License 1.1**. For Commit Mono that is confirmed from the `LICENSE` of its package,
rather than assumed. For each Noto font face it is confirmed from the licence in its own `name`
table.

Their addresses and checksums are the `ASSETS` table in `curator/overseer/src/assets.nim`, the
shared store (issue 116). `assets` names the eight files it wants, and `koch fetch-assets` gives
their paths. One store stops two projects from pinning one font face twice (Article II.9).

**The digest is the curator's, and the choice is this project's.** The store never says which
font faces a page draws with, so each project keeps its own choice.

The store keys entries by digest, so a font face arrives under a name that is its hash. `assets`
restores the file name on the way into `build/fonts`, because everything downstream reads font faces
by name.

Verified 2026-10-03. All eight arrive, and each one carries the digest that the store declares. To
ask for a font face that the store does not declare fails with a finding that names it, which is
checked rather than assumed.

That check also lives in a suite. A suite reads no network, so it fails on a checkout before
`drive` asks the store.

`test_font_faces.nim` reads the declaration of the store as text, and holds every font face named
here against it. It reads it as text rather than by import. The law then depends on the declaration,
and not on the module of the curator keeping its present shape. It also means that this project
imports no curator source, which none does.

Cost, measured 2026-10-03 on this container: the font face block is **5,655,720 bytes on each
page**, where the Latin subsets made it 535,702. The eight files are 4,240,892 bytes, and the six
whole Noto font faces are 4,145,460 of them. So each page grows by 5,120,018 bytes. Built from
`e1dfe66` on 2026-10-09, the bundled Explorer is 6,014,331 bytes, and the Reference is 15,904,530.

Rejected: to link the copy of the host, which names a font face the reader may lack, and needs the
network at reading time. Rejected: to subset for each page, which trades one shared block for one
on each page, which drift apart.

Commit Mono keeps its ligatures in `calt` rather than `liga`. That is **measured**, on both weights,
over 1932 glyphs in the latin subset. `calt` is on by default only until something sets
`font-variant-ligatures`. So the emitted style sheet sets `contextual` at root, and no later reset
can lose them.

**A shipped label font face makes a card one picture on every machine.** A label in the reader's own
sans draws a card differently on each machine, and X.8 forbids that. Verified by hand in
Chromium 1194, 2026-09-10: none of 97 measured labels sits outside its viewBox.

## Drive

**`koch drive` proves the font faces of every page, as `CONTRIBUTOR.md`, Pages and assets, asks.**
It writes a control page to `build/font-faces/control.html`, then runs `drive`. `drive` builds every
page, and renders each one in Chromium as the publish host serves it. One collector reads each page
and the control page. It writes `build/font-faces/written.json`, in the shape that
`curator/overseer/src/font_stacks.nim` gives, and names the control page `control`. Then
`koch drive` resolves that file, writes `found.json` beside it, and reports each finding.

A character beyond ASCII that a font face of the system draws on a page is a finding. The finding
names the page, the element and the codepoint. A font face that the browser does not load is a
finding too. So is a numeral of the control page that the collector does not read.

**The collector writes each string that a page draws, ASCII included (Architect, D1 b of issue
751).** `koch drive` judges a character beyond ASCII for its font face, and every character for a
bold that the browser synthesises. A run gets that bold where it asks a family for a weight of 600
or more, and the family matches a lighter face. Most bold text on these pages is ASCII, so a
collector that writes characters beyond ASCII alone hides it. A codepoint below the space is a
control character, as the line feed of markup is, and draws no glyph, so it is not written.

Verified by `nim r koch drive contributor/sincopa/dance_ontology` on 2026-11-03, with no finding.
The three pages write 73, 2842 and 1077 strings, and 632 of them ask for 600 or more. No run gets a
synthesised bold. Noto Serif and Noto Sans ship a face of 600, and Commit Mono one of 700. No bold
run draws from Noto Sans Math, which ships 400 alone.

The harness is TypeScript under `tools/drive/`. TypeScript is admitted for the host API of a test
driver. It checks each expression that runs inside the page against the types of the DOM. The
harness resolves no font face and judges none. `koch drive` reads the `cmap` of each font face,
matches each weight and walks each font stack, once for every project.

**The harness judges two laws of its own, on the Explorer.** The part on costs measures only while
it is open (Costs of the Explorer), and the focus stands on the frame after each move (Explorer).
`tools/drive/timers.ts` counts the frames and the timers of the page, and can hold a timer. So the
harness settles on the last timer, and an act falls in the middle of a move on any machine.

**No copy of the check stands here, and this project names no other project (Architect, issue 670,
2026-10-21).** The curator holds the one check of font faces in `koch drive`, for every project
(issue 671). This project keeps its collector, its pages and its choice of font faces.

Rejected: a harness in Nim compiled to JavaScript, as `shot` is, where each of those expressions is
an unchecked string.

**The control page is the curator's, and it proves the collector on each run.** It holds the Chinese
numerals one to five, each in one kind of place where text stands. Those places are a paragraph, the
placeholder of a field, a `::before`, SVG text, and text that a script writes on load. No font face
of the store maps any of them. So each numeral that the collector reads is in `found.json`, and a
numeral that is missing names the place that the collector skips.

`drive` reads the control page as `koch drive` writes it, outside the skeleton of the host. The page
declares its own charset, and the skeleton adds no place where text stands. Where no control page
stands, as when `drive` runs alone on a fresh build, `written.json` holds the pages alone, and
`drive` says so. Verified by a run of `nim r tools/build.nim drive` alone on 2026-10-23.

**Each rule names a file that holds the bytes of its font face.** The resolver of `koch drive` reads
the `cmap` out of a file, and each font face is inlined as a `data:` source. So the collector writes
the bytes of each source once into `build/font-faces/files/`, named by their SHA-256. Then
`koch drive` reads the bytes that a viewer receives, from the page itself and not from the store.

**Each page is rendered inside the document skeleton that the publish host wraps it in.** So the
charset and the viewport are the ones that a viewer gets. `SKELETON_HOST` was read off the
Reference, version 11, on 2026-10-05. It is the host's own, so it can change. The style sheet of the
host is left out, because its body stack leads with font families of the system, which X.8 forbids
here.

No check is lost by that. An element that inherits no stack from its page takes the default of the
browser. That default is a font family of the system too, so `koch drive` finds it either way.

Verified by `suites/test_render.nim`, which holds each page inside the skeleton of the host, and the
skeleton to no font family. Verified by `nim r koch drive contributor/sincopa/dance_ontology` on
2026-12-19, in Chrome Headless Shell 161.0.8219.4 (revision 1260) under Playwright 1.66.1. It gave
no finding. No page that `pages` wrote draws a character from a font face of the system, and every
font face loaded. Each of the five numerals of the control page was in `found.json`, at the element
that holds it.

Two breaks, each made by hand on 2026-10-23 and then reverted, show that the check sees. With the
read of `placeholder` taken out of the collector, `koch drive` fails, and names `U+4E8C` in the
placeholder of a field. With the two font faces of Commit Mono taken out of `FONT_FACES`, it fails
with ten findings. Each one names the page, the element and the codepoint, as `button#next` of
`design-rig` draws `U+2192`.

A third break, made by hand on 2026-11-03 and then reverted, shows that the check sees bold. With
the 600 face of Noto Sans taken out of `FONT_FACES`, `koch drive` fails with 26 findings. One is
`section#chain > p.lede > b` of `design-reference`, which asks Noto Sans for 700 and draws from the
face of 400. The same break gives no finding where the collector writes characters beyond ASCII
alone.

Cost: a page is read at one viewport, in the state it opens on. Text that a script writes only after
the reader acts, as the Explorer writes the moves of a frame, is not read. The `⇄` that the Explorer
writes is such text, and Noto Sans Math alone maps it. So `koch drive` passes with Noto Sans Math
taken out of `FONT_FACES`, and the static check of coverage reports that `⇄` instead. Both were
measured by hand on 2026-10-23.

Cost: the time that `drive` takes over the kept pages is unmeasured.

**`package-lock.json` pins the node tools, and git ignores their checkout.** The project commits
`package.json` and `package-lock.json`, which pin these versions. `typescript` 7.1.2 type-checks the
harness, and `@playwright/test` 1.66.1 drives Chromium. Both are Microsoft's, under Apache-2.0.
`@types/node` 22.20.8 is DefinitelyTyped's, under MIT, and types the node surface that the harness
reaches. The `license` field of each entry in `package-lock.json` gives these licences, and the
licences of what they bring.

`@playwright/test` and `typescript` were the latest releases on 2026-12-19, and `npm audit` found no
advisory. `@types/node` 22.20.8 is the latest of major version 22, and its latest release is
26.6.12. It stays on 22, the major version of node v22.23.5 in the container of this delegate, so it
types no call that this node lacks. The runner takes node from its image, and nothing pins it.
Cost: each run of `koch advisories` names `@types/node` as behind its latest release, and fails
nothing.

**`@types/node` stays on 22 only while no security update is missed.** The Architect accepted the
choice on that condition, on 2026-12-19 (pull request 1520). Three facts hold it, each read on that
date. `@types/node` ships declarations alone, so no code of it runs: `.d.ts` files, a README, a
licence and its package file. Node 22 gets security releases until 2027-04-30, by the release
schedule of Node. The `npm` workflow opens an issue on this role within a week of an advisory on
any package of this lock.

So move `@types/node` to the major version of the node that runs here once node 22 ends, or at
once where an advisory names 22.

**Chromium is the one that Playwright pins, unless `DANCE_CHROMIUM` names one.** `package-lock.json`
pins `@playwright/test`, and that version pins the revision of the browser. `drive` fetches it with
`npx playwright install chromium`. Playwright publishes no checksum, so the bytes arrive on TLS
alone. The run above used revision 1260, which Playwright 1.66.1 pins, with no `DANCE_CHROMIUM` set.

**`tools/build.nim`, `tools/drive/main.ts` and `design/shot.nim` each read `DANCE_CHROMIUM`, under
a copy of the name of their own (Article II.9).** `tools/build.nim` fetches no browser where it is
set, `tools/drive/main.ts` launches the browser that it names, and `design/shot.nim` takes it first.
Each copy names the copies of the other files. Cost: a rename of the variable changes each of these
files, and no check holds their names alike.

No copy can import another. `shot` needs `asyncjs`, which the C backend refuses, and `build` needs
`osproc`, which the JavaScript backend refuses. The harness is TypeScript. Verified by `nim check`
of a probe that imports each Nim copy on the other backend, with Nim 2.4.0, on 2026-12-12.

**`types` compiles this driver, and the project code that it imports, on the compiler of koch.**
The runner builds koch on 2.4.4 (`NIM_VERSION` in `.github/workflows/check.yml`), and the pin of
this project is 2.4.4 too. So one compiler builds the driver, the tests and the pages. Where the
two pins part again, the driver and the code that it imports must compile on both. That is
intended, and `koch check` then shows whether it holds.

## Mirror twins

**Two mirror twins are one question, and the simulation answers it once.** Two frame holds are
mirror twins where each is the other seen in a mirror: each hand on the other arm, at opposite
turns. Of two mirror twins, the simulation answers the one whose first connection is on the left arm
of the lead. It reflects that answer for the other, the reflected twin (`walk.twinAnswering`). Of a
frame hold that is its own mirror, it answers the way that turns positive, and reflects it for the
other way.

The Architect chose this on 2026-10-04, so that a recording walks one twin of each pair. The rig
suite asks one reflected twin raw, R-r held low, so that a law holds the engine to its mirror
(below).

A real couple holds on its left side as it holds on its right. So a hold that is proven for one
mirror twin holds for the other, as the Architect ruled on 2026-10-04. Where the engine stands a
reflected twin raw with other figures, the difference comes from the engine, and not from the
couple.

A frame hold that rests face to back has no twin. Its rest turns the follow half a turn one way
(`rigid.restStance`). So the mirror image of that rest is the rest turned the other way, which is
another rest. The same-name chain at minus half a turn unwinds to face to face. At plus half a turn,
it winds a whole turn. So the simulation answers each way of such a frame hold on its own.

Rejected: a twin for a frame hold that rests face to back too. The same-name chain at minus half a
turn then takes the answer of the plus half, reflected, which held from no distance on 2026-10-09.
That is unmeasured since the edge of the shoulder. Asked on its own, it holds 0.66 m apart
(`simulation/answers.json`, 2026-10-11).

The simulation reflects each answer that a law or the report reads: a sweep, a walk, and the search
of a still (`walk.twinAnswering`). The reflection flips every point across the line of the couple.
Each arm takes the points of the other arm, and each twist turns the other way. That is because the
rig states the ends of the left arm mirrored. The simulation reflects a facing about the way that
its body faces at rest, so a wound turn keeps its laps.

**The rig viewer shows each reflected twin as the still that its mirror twin keeps, mirrored, and
each arm recoloured.** The rig recording keeps each answered still once. A twin card keeps no still
of its own. It names the card that keeps the still that it mirrors (`mirror`). Where no card asks
that answer, the twin card keeps it itself, and names itself. A02, A04 and A06 do so, counted
2026-10-04.

The page builder flips each point of that still across the line of the couple (`design/twins`). It
names the capsules of each arm as those of the other arm, so the page paints them in the colour of
the other arm. The readings of each arm move to the place of the other arm, and the twist and its
two ends turn the other way. The two capsules of each torso trade places, so the left one stays
first (`rigid.trunkCapsules`). The Architect chose this on 2026-10-04. Rejected: a still reflected
by the simulation and kept in the recording, which kept 41 stills that a mirror gives.

Verified on 2026-10-04 by a probe outside the tree, against the recording of `6cfc7bc1`. Each of the
41 twin cards shows the still that the simulation reflected there, field for field. Only the order
of the capsules, of the joined hands and of the discomforts tried differs. Verified by
`suites/test_asks.nim`: each twin card names the card that keeps its answer, and the mirror undoes
itself. Each girdle stands on the side that its arm names, in every still that the page shows. Each
of those laws failed on a break made on purpose: arms not recoloured, points not flipped, and a twin
card that named another card.

Without the trade of the torso, the right of each chest on a twin card points to its left. A law
that reads the face from the chest then finds it behind the head. Verified by
`suites/test_asks.nim`: each still that the page shows lists the left capsule of its torso first.

The engine is not mirror exact, so a reflected twin shows other figures than the engine gives it.
These are the largest differences between the recordings of `9bbf656`, which reflect nothing, and
those of `6cfc7bc1`, which reflect each twin, compared 2026-10-04:

- Held above, L-r.R-l stops at minus 1.06 turns in `9bbf656`, and at minus 1.34 in `6cfc7bc1`, as at
  plus 1.34.
- Held high, at plus one turn, R-r shows the arm of the follow in a lock in `9bbf656`, and in a wrap
  in `6cfc7bc1`.
- Held above, at plus one turn, R-l and R-r have a discomfort of 0.63 and 0.70 in `9bbf656`. In
  `6cfc7bc1`, each stands at the end of a joint.
- In the rig, the still `st_fo_3_1` stands 0.60 m apart in `9bbf656`, and 0.36 m apart in
  `6cfc7bc1`.

Other differences are smaller. In the sweeps of `9bbf656`, shake held low reaches 1.36 turns one
way, and left to right reaches 1.34 turns the other way. In `design/rig.json` there, C05 stands at
ease, where C03 has a discomfort of 0.0019.

In every recording, a reflected twin takes its poses, distances and stops from its mirror twin,
reflected, unless a law asks it raw. But `simulation/verdicts.json` and `simulation/verdicts.md`
hold its discomfort as read again from its own pose (`tightest`). That reader holds both arms to the
same ranges (Stance and discomfort), so a twin reads the discomfort of its mirror twin. In
`simulation/verdicts.md`, the one exception is the rest of L-l and R-r high, at 0.09 and 0.12. Its
couples stand 398 and 358 mm apart, so it is no mirror image. Measured 2026-10-10 on the recording
of `8556fcc0`, and read 2026-10-20 in the report.

Of the 95 stills of the rig, 41 are reflected twins, and 11 rest face to back, counted by
`walk.twinAnswering` on 2026-10-04.

Verified on 2026-10-04 against the recordings of `9bbf656`: every answer that the simulation
computes is the same, to the last bit. Those are 54 stills of the rig, all 231 modelled badges, and
every way of a sweep that it walks. C06 and C07 are the same there too, because the engine stood C01
and C02 mirror exact.

The rig suite asks R-r held low raw, so its search and its walks are those of the engine
(`answers.SWEEPS`). So `test_rigid.nim` holds the engine to its mirror: each way of R-r stands
within one step of the search grid of L-l. It reaches the turn of L-l within one step, and it stops
for the same reason.

A second law holds the kept sweep of shake, a reflected twin, to that of its mirror twin, ways
swapped, to the last bit. That twin is left to right as far as shake. Swept raw, shake gives the
kept sweep of that twin too, ways swapped, to the last bit, measured 2026-10-09. So the law passes
even where the simulation reflects no twin.

Every law that stands a kept still stands each reflected twin as the twin that it reflects
(`standLive`), which is what the simulation answers. With each reflected twin stood raw, every law
of the rig suite passed too on 2026-10-09, before the edge of the shoulder. On this physics one twin
stood raw does not hold (below), so a law that stood it raw would fail.

Cross-name at minus half a turn, stood raw at its kept 0.40 m, holds at ease, and so does its twin.
Right to left at half, either way, stood raw at its kept 0.38 m and wound minus half a turn, does
not hold. Its discomfort is 1.54. Stood as its twin there, it holds at ease. Measured 2026-10-11 by
a probe outside the tree.

In the recordings of `9bbf656`, its own search stood right to left at half, either way, 0.40 m
apart.

## Kept answers

**The rig suite reads where the couple stand, and searches for nothing.** Each sweep, still and
`reaches` that a law asks is a search over every distance the couple may stand at. Its answer
changes only when the simulation changes. So the recorder answers each search once, as a job of its
queue (`design/record.nim`), and writes `simulation/answers.json`. `nim r tools/build.nim answers`
runs it. The questions live in `simulation/answers.nim`, so what is asked and what is answered are
one list.

**Every pose and walk that a law holds is still made live.** Only where to stand is kept. A law
walks or stands the couple at the kept distance, with the code of the tree, and checks what the
simulation does there. `walked` builds its own world, so it walks exactly what the search walked
from that distance.

**The kept answers are held to the tree in two ways.** The stamp is a digest of every
`simulation/*.nim` and of the pinned commit of the engine. A law fails when the answers carry
another stamp, so a simulation that changed and was not answered again cannot pass. And a law walks
every kept sweep and two drawn walks again, live, and asks for the same numbers. Verified by
`test_rigid.nim`, suite "Internal: Answers".

Each of those three laws failed on a break made on purpose. The breaks were a comment added to
`simulation/vector.nim`, a distance moved off the grid by 1 mm, and a kept turn changed by one step.

**The laws that read answers fail when the answers are wrong.** Five breaks were made on purpose,
and each failed the law that reads it. A chosen turn was cut to 0.10, and a `reaches` was flipped.
A still was marked as not holding, a mirror distance was moved by 4 cm, and an answer was deleted.
Verified by `test_rigid.nim`, on 2026-09-24.

**The version of Nim is not stamped.** The verbs of `tools/build.nim` run the `nim` on the path,
and the suite runs the one that koch pins. A stamp with the version would agree on no machine
where the two differ. Answers from Nim 2.2.4 walked the same under 2.2.12, number for number, on
2026-09-24. They walk the same under 2.4.0 too, by the same law, on 2026-10-29.

**The live walks run on every core at once.** They are the fourteen ways of seven sweeps and two
drawn walks. The suite walks each way of a raw sweep raw, as its search walked it. Each worker reads
the holds as constants and gives back numbers alone (`Went`). A list of strings and sequences read
by four threads is what `design/record.nim` records dying of.

When they were the twelve ways of six sweeps, every line the suite printed was the same as when they
ran one after another. That took 38.7 s, where every core at once took 28.6 s, on 2026-09-24.

Cost: a change to any `simulation/*.nim`, words included, asks for the answers again. The full
recording asks them with every other kept file, and took 24 min 8 s on 2026-10-20 (Figures).
A digest of every file is one rule. A list of the files that move the answers would be a second
thing to keep true.

A change to comments alone gives the same answers and a new stamp. Two comments in
`simulation/verdicts.nim` and `simulation/words.nim` changed, and every answer came back the same
number. Of the last 40 commits to `simulation/*.nim` on 2026-09-24, two changed comments alone. So a
stamp that skips comments would rarely save a run.

**The report keeps its readings, and renders its words from them.** `simulation/readings.nim` reads
each sweep and each rung that the report asks for into plain numbers. It keeps them in
`simulation/verdicts.json`, with a stamp of the physics. The stamp leaves out the files that only
say words or ask the questions of the laws (`LEAVING`). The report renders its words from the
readings, and it asks for a reading by rendering. So the list of what it asks is written once.

A change to words alone renders the report again in 2.8 s to 3.9 s, compile included, on four cores
on 2026-10-08.
After a change to the physics, the recorder takes a new reading of each sweep and rung that the
report lacks. Each one is a job (`design/record.nim`). Each job gives its reading as text, and the
report reads each text back to the reading that it was written from.

Verified by `suites/test_words.nim`: the report is what its kept readings render. The law failed on
three breaks made on purpose. One changed a word of the renderer, one deleted a reading, and one
changed a number that the report prints. The law does not read the stamp, so readings of older
physics still render the report they gave.

**The stamp of the kept readings is read before their fields.** A rename in `simulation/` changes
the names of the fields and the stamp. So a kept file of other physics can have other fields.
`keptReadings` reads the stamp from the parsed file, and it converts only a file of this physics. A
file with another stamp gives no readings, whatever its fields, and `verdicts` reads each reading
again. A file with this stamp and other fields still stops the verb, because its stamp says that it
is current.

Rejected: a conversion that allows missing and extra fields. It would also accept a broken file of
this stamp, with zeros for the readings that it lacks.

Verified by `suites/test_words.nim`, suite "Internal: Kept readings of other physics are read
again". Its law of other fields fails with `ValueError` where the file is converted before the
stamp is read.

**The recordings that pages read are kept with a stamp too.** `design/modelled.json` and
`design/rig.json` each carry one (`design/stamps.nim`). Each stamp is a digest of the physics of the
readings of the report, and of the source of its module, `design/rig.nim` or `design/modelled.nim`.
A verb whose stamp is the same records nothing again.

From no recording, the time of each verb alone is unmeasured. With the stamp the same, each verb
took 0.25 s to 0.33 s on four cores on 2026-10-08. Where it compiled first, each took 2.8 s to
3.9 s. All of them from one queue took 24 min 8 s on 2026-10-20 (Figures).

Each question that the verb asks goes into the stamp as text, and not the source of
`design/asks.nim`. So a change to how the questions are listed that asks the same questions records
nothing again. The rig viewer leaves the stamp out, so the page changes only where the recording
does.

A law fails when a recording carries a stamp other than the one that the tree gives. Without it, a
page could show the answers of other physics as those of this tree. Verified by
`suites/test_asks.nim`. Each law failed on a stamp changed in its file, a comment in
`simulation/vector.nim`, and a comment in its module, `design/rig.nim` or `design/modelled.nim`.
Both failed when one question was asked over another crown, and the law of the page failed when the
page kept the stamp. A comment in `simulation/words.nim` failed none of the three.

**The recordings come from one queue, slowest job first, and a stopped run goes on where it stopped
(#447).** `design/record.nim` puts every job of these recordings in one queue:

- the stills and sweeps of the rig viewer
- the modelled badges of the Reference
- the answers of the rig suite
- the readings of the report.

Each worker takes the next job as it ends one. The jobs measured slowest start first (`SLOWEST`), so
the four workers end near the same time. Each result is kept under the stamp of its recording as it
comes, in `build/record/`. A run that stops then asks only the jobs with no result. Each kept file
is assembled in the order of its recording.

Rejected: each verb splits its own jobs by worker. Two slow jobs can then fall to one worker, while
the others stand idle. On 2026-10-03, the time of each job gave that split 8.7 h, where one queue
took 6.3 h.

The order is measured, and it goes stale as the simulation changes. A wrong order costs time, and
never changes an answer. A file renamed into place leaves no result where a worker stops mid-write.
That is intended, because no law stops a worker mid-write.

Verified by `suites/test_record.nim`, on stub jobs. A run in two parts asks each job once, and keeps
the bytes of a run in one. The slowest jobs go first, in their order. Each law failed on a break
made on purpose.

Every kept file is the same bytes from run to run, and with either width of batch, apart from its
stamp. Verified 2026-10-04 by three full runs from no kept file.

**One run asks each question once, and every job that asks it again takes the answer.** The jobs of
the recordings ask the same questions. Rig and modelled stand the same stills, field for field. The
report walks 18 sweeps, six frame holds at three levels. The rig viewer sweeps 8 of those, and takes
each walk that the report asks. D01 and D07 plan the same 32 paths.

So one run keeps each answer by every argument of its question, for every thread
(`walk.keepAnswers`). These are the answers that it keeps:

- each path planned
- each sweep, and each walk from one distance
- each search of distances for a still, and each still itself (`seen.still`)
- each answer of whether a turn is reached
- each answer of whether a planned still holds, or a planned turn reaches.

A job that asks what another job is answering waits for it (`Store`).

Each routine answers from its arguments alone, so the answer kept is the answer that the routine
gives again, to the last bit. A float in a key is its bits, so nought and minus nought are two keys.
The recorder keeps answers. Every law asks afresh, so no law reads an answer that another law made.

**A walk to a lesser turn is the first part of a walk to a greater one.** `walkedRaw` turns one step
at a time from one distance, and `most` only ends its loop. So a walk kept to 2.5 turns gives a walk
to any lesser turn, cut where that walk would end (`cut`). A walk that stopped gives every walk from
that distance. The sweeps of the report and of the rig viewer walk each distance that they try, to
2.5 turns. A question of whether a turn is reached, and the walks of the kept answers, then ask each
distance again, to their own turn.

Verified on 2026-10-04: 36 of 36 walks cut short were the walk asked afresh, at three distances,
both ways and six turns.

**A planned card plans its paths on every core, and folds them in its own order.** `walk.planAhead`
plans every path that the card may try, on every core, before the card tries them. The card then
folds them as one thread would, so the earlier of two equal plans is kept. Each thread passes over a
path that another thread is planning, and the fold waits for it. Rig D01 and D07 ask the same 32
paths, so the threads of both plan them together.

**A search walks its distances on the cores that no job holds.** A search of distances walks the
next distance only when the last one did not give its answer. It walks a batch of distances at once,
each on its own thread (`walk.onEveryCore`), and takes their answers in their order. So its answer
is the answer of one thread, to the last bit. A batch is one distance, and one more for each worker
that found the queue empty (`walk.SPARE`). The searches that do this are these:

- `walk.furthest`, the walk of a sweep from where it carries furthest
- `walk.standingSearched`, the search of distances for a still
- `walk.isReachingSearched`, whether a turn is reached
- `readings.readRung`, the rungs of the report.

While every worker has a job, no core walks a distance past the answer. As the queue empties, the
last jobs take the cores that the other workers leave.

Cost: growing batches made a recording 31 s slower here, 4%, in one run of each from no kept file
on 2026-10-04. Growing batches took 14 min 26 s and 3,224 s of the four cores, at 93% busy. Batches
as wide as the machine took 13 min 55 s and 3,298 s, at 99% busy. A worker that waits on the answer
of another job leaves its core idle, and no batch counts that core.

Rejected: a batch as wide as the machine, for its 74 s more of the four cores. While every worker
has a job, it walks distances past an answer, and growing batches do not. It also runs the square
of the cores in walks at once, as `walk.planAhead` does in both designs. What that costs is
unmeasured. The Architect chose growing batches on 2026-10-04.

**The replay is exact on the runner too.** Its law passed there on `5975d93`, on 2026-09-24, so the
runner walks every kept sweep and both drawn walks to the numbers this container kept.

## Tests

**Testament over `tests/t*.nim` from the project directory, with one binary for each.**
`test_engine.nim`, `test_plan.nim`, `test_read.nim` and `test_rigid.nim` link the C archive of the
engine. `test_said.nim` and `test_browser.nim` compile to JavaScript. `test_suites.nim` imports
every other suite from `tests/suites/`, and each of them runs at import under its own suite name.
`test_suites.nim` links the C archive of the engine too, through `simulation/rigid.nim`, and calls
nothing in it.

**`test_browser.nim` reads the states and the file of passages in JavaScript, with its checks on.**
A whole number has 32 bits there, against 64 in the C build. So a number that the C build holds can
overflow in a page, and no law of the C build sees that. The order of the four twins of a state is
one such number (`states.rank`).

`test_plan.nim`, `test_rigid.nim` and `test_read.nim` add `-d:danger`, because the sweeps are the
slow part and `doAssert` survives it. `test_couple.nim`, `test_repair.nim`, `test_states.nim`,
`test_rises.nim`, `test_passages.nim`, `test_field.nim` and `test_pull.nim` add it too. They link
nothing of the engine.

**`suites/test_callers.nim` builds the window of all sources as an outside program does.** The
suite `test_poses` imports what that module keeps private, so it cannot see a name that no caller
has. A message inside a generic routine looks its names up where the caller stands. So it names
locals alone. Verified by the law "caller who sees exported names alone tells window every source,
and settles it".

**`test_couple.nim`, `test_repair.nim` and `test_refused.nim` link no engine.** They read the couple
as points. They are three binaries, so the refusals of the rulings stand in one place, and each
binary runs alone.

**`test_repair.nim` holds the repair of a dance, since it is slow.** The runner goes through four
files at once, so the longest file sets the time of the whole run. Two laws repair six dances, and
each core repairs its own. On four cores on 2027-01-01, the file ran for 78 s, and `test_couple.nim`
for 58 s. Cost: the suite writes its workers out, as `test_read.nim` does. `walk.onEveryCore` links
the engine, and to move it would change the stamp of the answers (Kept answers).

**`test_read.nim` settles its thirty couples on every core at once.** Each worker builds and settles
its own couple, and gives back the arm poses alone. The laws read them on one thread. Its run took
8.1 s with the couples settled one after another, and takes 2.3 s, on four cores on 2026-09-26. It
prints the same lines. It failed on three breaks made on purpose: the reader of the arm over turned
round, one connection given back twice, and no couple settled.

**The suites that drive no engine and no browser compile once.** Each binary of its own compiles
the standard library and its imports again, and one binary compiles them once. The time that this
saves is unmeasured for the binary as it stands.

**It builds with `-d:release` at `-O1`, because its laws now run for longer than it compiles.** The
runner keeps no cache, so each run compiles cold. That build took 57 s to compile and 25 s to run
here, once, on 2027-01-01. A debug build took 34 s and 70 s. Both passed the same 644 laws.

A release build keeps `doAssert`, `assert`, bounds and overflow checks. So `test_asks` and
`test_limb`, which need them, lose none. Cost: 17 s more in all over the four cores. A law that
fails on an exception that it did not expect prints no trace of where it came from.

**Every failure shows in one run.** `test_suites.nim` leaves out `-d:nimUnittestAbortOnError:on`, as
STYLE.md §6 asks, so a failing check does not stop the suites after it.

Cost: a suite under `tests/suites/` is not run alone by testament. It runs as part of
`test_suites.nim`, or alone by name as an argument to that binary.

**Computed floats compare through `=~` (Article IV.5).** `measure.nim` defines it as STYLE.md §4
does: a relative tolerance with an absolute floor. The drawing, the checks of the Reference, the
simulation and each test compare through it. A value held to a bound takes `isAtLeast`, and a value
held to nought takes `isNought` at the scale of what it measures. Where that scale is one, as for a
sine, a discomfort or a dot of unit directions, `=~ 0.0` holds nought. The `=~` of an angle holds it
at the scale of the round.

`isAtLeast` takes `float` and `TurnsSimulation`, the types whose bounds the library reads. A test
holds a length or an angle to its bound through `float`. A helper that the library does not need
stays out of it (Article IX.11).

**A law that reads a private part of the engine reaches it from the suite (Article I.6).**
`partedAt` of `test_rigid.nim` reads how far each joint of an arm has parted. The joints are private
to `rigid`, since only `build` makes them. So the suite reaches `Couple`, `Figure` and `ArmRig`
through `privateAccess`, and the doc of each type names that reach. Cost: a change to those fields
breaks the build of the suite, and not the build of the library. So a rename in `rigid` must run the
suite.

The `=~` of an angle and of a wind take the same tolerance. `-d:dance_ontology.tolerance_places`
sets the count of places, from 6 to 13, and the default is 9. A static check refuses any other.

`test_suites` ran at each count from 3 to 16 but 4, on 2026-12-28, in a copy of the project. Every
law that computes passes from 6 to 13. The law of the font faces failed at each count, since it
reads a folder that the copy lacked.

At 5, an arm that is folded back on itself reads a twist that it has not. At 14, rounding breaks
`Equation 3.5.1` of `suites/test_shoulder.nim`. `test_places_6.nim` and `test_places_13.nim` run the
suites of those two laws at each end. `test_places_few.nim` and `test_places_many.nim` hold that the
build refuses 5 and 14.

The suites that drive the engine ran at 9 and at 12 places alone, on 2026-12-11. The reader at a
knife edge jitters each point by a tenth of the tolerance, so it follows the count.

A bound with a physical margin stays a bound. Examples are 0.05 m, ten degrees, 1 mm of a measured
girth and a milliradian of a settled chest. It is a law of its own, and not an equality. A value
that a clamp, an empty sum or a stored literal gives exactly keeps `==`. So does a value that the
engine stores and gives back, as the ends of each capsule and a spin. The engine keeps the single
values that it was given.

The cost of each step of the planner keeps `==` against the plain cost too. A recording made either
way must be the same, so the two agree to the last bit (Planner's cost). Cost: a change of the order
of a sum in either path fails `test_plan.nim`, though both costs stay within the tolerance. A value
that arithmetic gives exactly, and no clamp or literal does, takes `=~`. So the full and the dark
light of a body in `suites/test_drawn.nim` compare through it.

Some laws are looser at 9 places than the fixed slack that they replace. The writhe of a mirrored
pose in `test_read.nim` took 1e-12, and `=~` is 1,000 times wider. An angle compared through `=~`
takes the scale of the round, 6.3 times the floor of a scalar. That holds at the grips of
`suites/test_limb.nim`, the mirror law of `suites/test_shoulder.nim` and the curl of
`test_plan.nim`.

The climb of the wall in `test_rigid.nim` took 1e-12, and `=~` is about 6,000 times wider. It reads
0 at each of 952 meridians, measured 2026-12-11. More places tighten each of these laws.

A bound of tolerance that remains a literal is a constant, and names its cause where it is defined.
The engine computes in single floats, so `test_engine.nim` allows one rounding of a single for each
substep (`SINGLE`). A bound that carries out a ruling stays in its law, under the doc that quotes
the ruling. The Architect asked that arms hang down by the sides, and gave no figure. So the bounds
of the hanging arms in `test_rigid.nim` are figures of this project, and not of the ruling. Each
is a margin, unmeasured.

The reader of the joints takes `arccos` of a cosine that rounding leaves a few units of the last
place below one. So it misses a joint set to nought by the root of those units. `READ_AT_NOUGHT` of
`suites/test_limb.nim` allows 8 units, and the worst read is 2. The noise of `arcsin` (`FLAT`) and
the halving of the shoulder's module (`OUTLINE`) name their causes too. Where no figure gives the
cause, the doc of the bound says it is a margin, and unmeasured, as `WRIST_READ` of `test_rigid.nim`
does.

**The suites of the simulation open with `Internal:` too (Article IX.10).** The standards of the
body give values to `simulation/rig.nim`, and no suite mirrors a chapter of them. The suites of
`suites/test_workbook.nim` mirror the workbook, which is an authority, and keep its names. The two
laws that reproduce its rotations cell by cell stand in a suite named for that sheet, in
`suites/test_rotation.nim`. Each other law there tests the model, which no sheet states, so it
stays `Internal:`.

`suites/test_marks.nim` holds each page of the workbench in a law of its own, named by the page. A
law there reads those names off the file and holds them to `PAGES`, so a new page cannot go
unbuilt. It failed when the law of one page was taken out. Cost: each such law is named by a file
and not by a behaviour (Article IX.1). So its name says which page failed, and not which gate.

A law that reads a page builds it once a run, through `writtenPage`, so it runs alone by name. It
never reads a page of an earlier run. A helper of a suite never returns a value in range for a
missing one. `attribute` of `suites/test_map.nim` asserts, and `nearestOn` of `test_read.nim` folds
from `Inf`.

The law of the frame states holds `isHolding` to a literal bound for each count of holds, so it
reads no block that `isHolding` reads. The bound of one hand is measured low and assumed high
(`CAPACITY_ARM`). The bound of a pair is the model's own, since no cell measures it. The arm block
never binds alone there, so the law catches it tightened and never loosened. The mirror law reads
each field of `joints` on both arms, over `SAMPLES_MIRROR` seeded placings. Each assertion of
`suites/test_workbook.nim` cites its source, by the table of the workbook that holds it.

Test binaries inherit the working directory of testament. So `build/suites/design`, where
`test_marks` writes, resolves only from the project directory. The runner of koch runs testament
there, and to run it from the repository root breaks it.

Cost: a model change that leaves a sweep with no moments crashes a danger build, rather than
reddens a law.

**Suites of one binary share a helper, and binaries that cannot share one each keep a copy.**
`suites/test_asks.nim` exports `capsuleAt`, `cardSweep` and `WORST_SHOWN`, and
`suites/test_rotation.nim` exports `heldAbove`, since `test_suites.nim` builds them with the suites
that reach them (Article II.9). `test_rigid.nim` and `test_plan.nim` each keep `asVector`, and each
doc names the other. Each binary links the engine alone, and a module for one line of conversion
costs more than the copy. Cost: a suite that reaches another runs the suites of that one first.
`test_said.nim` names a sweep as the viewer does in its own copy, since it reads JavaScript objects
and not `JsonNode`.

**A law stated beside a pinned figure stays.** `suites/test_transition.nim` holds the relation to
20 edges, and to fewer than every pair. `suites/test_workbook.nim` counts the findings of each kind,
and holds each cell to the move that the model derives. Each pin moves with the model, so each law
beside it is what catches a change that the pin is moved to admit.

**One crossing met twice has no law of its own.** The law over every wavelength of
`suites/test_route.nim` holds it, since its first wavelength, `ON_ZEROS`, meets each crossing twice.

`suites/test_words.nim` holds each line of `simulation/verdicts.md` to 100 columns. The audit holds
the same width, but passes a line that one long token makes wide (`isUnbreakable` of knoller), so
the law stays.

**An `echo` that labels a measured figure stays in a test.** Knoller reads such an `echo` as the
report of a figure, and one under a condition that fails as a diagnostic. Neither is debug output
(`curator/knoller/PROVENANCE.md`, Idioms). The laws of `test_rigid.nim` print the figures that this
record cites.

**A suite that writes files writes them in a folder of its own run.** `suites/test_words.nim` and
`suites/test_font_faces.nim` name the folder by the process id, as `suites/test_record.nim` does,
and clear it at the end. So two runs at once read none of each other's files.

**Each slow law stays, measured.** "Fig. 15a, lower panel" of `suites/test_shoulder.nim` traces
the adults' union along 9001 meridians. Its run took 3.7 s of a whole run of 16.2 s, in the debug
build of `test_suites.nim`.

"still asked past face to face has its joined hands in their band" of `test_rigid.nim` stands
couples live from each distance until one holds. Its run took 2.1 s in the danger build. No other
law stands a couple live at the first distance that holds. `suites/test_asks.nim` reads the
recording, and the law of hands above stands the kept answer.

Both figures come from four cores of a Linux amd64 container with Nim 2.4.0, on 2026-12-12. Each is
the run of that law alone by name, less the time that its binary takes with no law named. That time
is 0.2 s for `test_suites.nim` and 0.004 s for `test_rigid.nim`.

## Probes

**`tests/probes.nim` does once what somebody waits for, and `koch check-costs` counts it.** A
change that makes one of them dearer than `main` fails, unless its commit says what the cost buys.
The count takes 36 s. Counted 2026-12-28, at gcc 13 and `-d:release`:

| What somebody waits for | Instructions |
| --- | ---: |
| the whole map of the Explorer, once a move has landed | 0.4 million |
| the close drawing, once a move is clicked | 0.1 million |
| one pose of a couple who hold both hands above | 21 million |
| two seconds of one arm, off every source | 4 million |
| five seconds of a band, read forth and back | 9 million |
| one packet of a band, on the page that records | 8 thousand |

- Cost: the match of a film to its song stays out, since it needs half a minute of sound. So a
  change that makes it slower is seen by hand alone.
- Cost: whole plays and maps of the couple stay out as well, since each one takes minutes.
- Cost: the check counts C, and both pages run in JavaScript. So what is dear in a page alone, as a
  deep copy, stays unseen.
- Cost: the window of the probe has four parts, and a couple has 32. The count of a whole one would
  take over a minute.

## Figures

- `test_rigid.nim`, danger build, on 2026-09-24, in one session on four cores. Its run took 385.1 s
  with every search, and takes 28.6 s reading kept answers. Under `nim r koch check` it took 40.76
  s, compile included.
- `test_rigid.nim` on the runner, under testament, compile included: 43.71 s on `5975d93`, against
  503.91 s and 504.66 s with every search. The project job took 2 min 29 s in all.
- The whole of `nim r koch check`, with the kept answers, the joined suites and
  `tests/test_plan.nim`: 102 s and 86 s. Those are two runs on four cores, on 2026-10-03.
- `tools/build.nim record`, every recording from one queue, with no result kept, on four cores,
  compile included. With every sweep of the rig planned, one run took 21 min 42 s at `8451b8b95`,
  and 83 min 8 s of user time. It ran on a 2.3 GHz Xeon with Nim 2.4.0, on 2026-12-11, and asked
  all 534 jobs. Static checks of `koch` ran beside it for 1 to 2 minutes.
  With two sweeps planned, it took 24 min 8 s on a 2.8 GHz Xeon on 2026-10-20, and 90 min 9 s of
  user time.
- `tools/build.nim record`, with the shown way of the rig planned alone: 33 min 5 s at
  `b3ae10218`. User time was 100 min 18 s. It ran on four cores of a 2.1 GHz Xeon with Nim 2.4.0,
  on 2026-12-11, and asked all 534 jobs. A second run at `2adb28474`, beside another record on the
  same machine, took 51 min 44 s and 100 min 15 s of user time. Neither is a pair with 21 min 42 s,
  since the machine and its load differ. So the saving of the change is unmeasured.
- `tools/build.nim record` on Nim 2.4.4, with the shown way of the rig planned alone. It took 31 min
  46 s of wall time and 115 min 23 s of user time, at `aa1618064`. It ran on four cores of a 2.1 GHz
  Xeon, on 2026-12-19, and asked all 534 jobs. An install of npm, a run of `tsc` and a download of
  Chromium ran beside it in its first minutes. It is no pair with the run on 2.4.0 above, since the
  load differs.
- `design/record`, rig and modelled alone, with each still planned by the plain cost: 6.3 h on
  four cores on 2026-10-03 (Kept answers).
- `tools/build.nim verdicts`, with its readings kept: 2.8 s to 3.9 s after a change to words,
  compile included, on four cores on 2026-10-08.
- `tools/build.nim pages`, with font faces from the shared store: 15.2 s wall on four cores of a
  2.8 GHz Xeon, 2026-10-18. It wrote the Explorer, the Reference and the rig viewer. Each tool had
  been built on that tree before, and a build from a cold cache is unmeasured.
- `tools/build.nim engine`: 32 s cold, and 0.2 s where the archive stands, on four cores of a
  2.8 GHz Xeon, 2026-10-10.

## Rules deferred

Declared unmet, so the Style row above stays true (Article VIII.1):

- IV.5: `==` is poisoned on five types alone: `Degrees`, `Radians`, `Turns`, `TurnsSimulation` and
  `Metres`. These are the angles of the drawing and of the simulation, the turns of each, and the
  lengths of the simulation. The lengths of the drawing and each coordinate of a `Vector` are plain
  `float`. So is the phase that `rigid.isLeavingCrown` reads, which never leaves its function. Cost:
  a routine can compare two such computed floats exactly, and no check stops it.
- IV.2: some angles of the simulation stay plain `float` (Radians of the simulation):
  - The coordinates of a plan (`plan.Plan`) hold metres and radians in one vector, since the solver
    steps them alike. So do the bounds of `plan.initBounds`, and the angles that `plan.aboutUp`,
    `plan.aboutFore` and `plan.aboutRight` turn by. An angle takes `Radians` where it leaves the
    plan (`plan.facingChest`, `plan.placeArm`, `plan.waists`). Cost: a coordinate in radians can
    reach a slot of metres inside the plan, and no check stops it.
  - The rotations that `rigid.steer`, `rigid.turnAbout` and one form of `rigid.turnVector` read
    from a plan stay plain too. So do those that `rigid.poseVector` and the other form of
    `rigid.turnVector` write into one. A rotation vector is radians times an axis. Cost: as for a
    coordinate of a plan.
  - `shoulder.edgeTraced` writes out its crossings of degrees and radians, since compile time pays
    for each call. Through `toRadians` and `toDegrees`, `nim check` of `simulation/shoulder.nim`
    took 1.48 s to 1.89 s, and written out it took 0.96 s to 1.37 s. That is two series of three
    pairs, with Nim 2.4.0, on four cores of a 2.1 GHz Xeon, on 2026-12-10. The named form was slower
    in each pair. Cost: those crossings are written by hand, apart from the named ones.
  - The rig viewer (`design/rig_view.nim`) reads the angles of `design/rig.json` as plain numbers,
    and writes them in degrees by hand. Cost: an angle of the viewer can reach a slot of metres, and
    no check stops it.
  - The second reading of `suites/test_shoulder.nim` works in plain floats, so that it reads the
    edge apart from the types of the module. Cost: it converts degrees and radians by hand.
  - `vector.linkedBy` sums four arcsines into a solid angle as plain floats, since the sum never
    leaves the routine. Cost: an angle there can reach a slot of metres, and no check stops it.
- IV.2: some lengths of the simulation stay plain `float` (Metres of the simulation):
  - A `Vector` holds three plain floats, for a point or a direction. So `distance`, `norm`,
    `closest` and `axisNear` of `vector` give plain numbers. The point of a body in plan
    (`body.Stance.centre`) is plain too. Each coordinate of a point would take the type, so each
    formula of `vector` would cross a conversion. Cost: a length that a vector gives can reach a
    slot of another unit before a caller converts it, and no check stops it.
  - The distance apart and the four depths of a grip are coordinates of a plan (`plan.Plan`), and
    stay plain as each coordinate does. So do the bounds of `plan.initBounds`. A length takes
    `Metres` where it leaves the plan (`plan.placeArm`, `plan.placings`, `rigid.steer`,
    `walk.builtFor`, `walk.standMoment`, `walk.plannedStill`, `walk.replayedWay`).
    Cost: as for an angle of a plan.
  - A square of a length is no length. So the planner squares each length of its cost as a plain
    float (`plan.leaps`, `plan.cramped`, `plan.violation`, and the reach of `plan.gap`). So does
    `rigid.elbowDown` with its bounds. The law of cosines of `initCircle` in `tests/kinematics.nim`
    and the inertia of `rigid.inertiaUpper` read their lengths as plain floats too. Cost: a length
    there can reach a slot of another unit inside the routine, and no check stops it.
  - A force is no length, so the lift of a shoulder in `rigid` scales a plain offset.
    `contact.partGap` gives its bounds to `vector.axisNear` as plain floats, as a `Vector` takes
    them. Cost: as for a square of a length.
  - The scale of the zero test of a length (`vector.SCALE_BODY`) stays plain, and so do the bounds
    of vector arithmetic (`LENGTH_LEAST`, `DENOMINATOR_PARALLEL`, `FACE_LEAST`, `read.ON_LINE`).
    Each bounds a number that a `Vector` gives. Cost: as for a `Vector`.
  - `read.lyingOn` compares a coordinate of a join with a bound of 0.01 m, as plain floats, since
    the coordinate is plain.
  - The drawing keeps its own lengths. `design/rig.nim` writes each length of the rig recording as a
    plain figure, and the rig viewer reads them so. The laws that read that recording, or a
    distance that they work out from points, keep their bounds plain, as `test_rigid.LEAP` does.
    Cost: a length of the recording can reach a slot of an angle, and no check stops it.
- XIII.9: no drive shows the part on costs with words longer than its table holds. The drive reads
  the real words at 390 px alone. Doubled heads of the tables fit there, by a try of a reviewer on
  2026-12-25. Cost: a language with longer words can push the page sideways, and no check stops it.
  The table of every word of the page (#1689) can lift the deferral.
- IV.2: the halves at which the report reads each sweep (`readings.HALVES`) are plain `int`, where
  a count of halves is `HalfTurns`. Cost: a count of quarters in that list reads twice as far, and
  no check stops it.
- IV.5: four guards of the simulation keep their first bounds, under the tolerance. They are
  `LENGTH_LEAST`, `DENOMINATOR_PARALLEL`, `FACE_LEAST` and `ANGLE_LEAST` (The simulation takes the
  same tolerance, but at four guards). The planner's path follows where each bound falls. Cost:
  these four do not follow the count of places, and a change to one moves the record. A ruling of
  new floors for the chains held above can lift the deferral. So can a planner that carries them
  as far at the tolerance.
- STYLE.md §4: the `=~` of an angle takes a floor of 360, where §4 gives a floor of 1. A bearing is
  taken modulo the round, so the round is the scale that a zero test of an angle tests (Article
  IV.5). Cost: two angles within 3.6e-7 degrees of each other near nought compare equal at 9 places.
- VII.1: emitted code is read for `closest` (The simulation takes the same tolerance, but at four
  guards). It is read for one unwrap of `unit` too (Metres of the simulation). The binding shapes
  of the Explorer and the viewer are unread. Cost: a copy in a hot path may hide there.
- IV.6: the Explorer takes the heap at runtime. `route` and `moves` return a `seq` of moves, and
  `frame.named`, `map.renderMap` and `spokes.spokesFrame` grow a `seq` each. The markup of each
  view is a `string` built at each render, and `HISTORY` of `app/app.nim` grows by one step for each
  move danced. `route` holds its search in arrays bound by `FRAMES.len`. It takes the heap for its
  answer, and through `moves`, which it calls once for each frame that it visits.
  Cost, its memory unmeasured: no arena owns these lifetimes, the collector of the browser frees
  them, and a long session keeps each step it danced.
- IV.2: the drawing holds a hand of the lead and a hand of the follow as one type, `Arm`
  (`terms.Holds`). The model keeps them apart as `Side` and `Site`. The drawing and the
  workbench index both by the side of the body wherever they read `Holds`. Cost: the compiler takes
  a hand of the follow where one of the lead is meant, past `scene.toArm`, and no check stops it.
- IV.4: a distance apart of nought asks for the distance that a couple stands at
  (`walk.isHoldingAt`, `walk.swept`, `verdicts.sweepReading`), where IV.4 asks for an `Option`. Two
  bodies stand no closer than chest to chest, so no caller asks for a walk at nought. Cost: a
  computed distance of nought reads as that ask, and no check stops it.
- IV.6: each paint of the rig viewer allocates on the heap, at each tick of play and at each drag.
  `rig_view.paintOn` builds a `seq` of capsules, and `drawn.drawOrder` builds and sorts a `seq` of
  pieces. On JS each tuple is an object, so fixed arrays of tuples stop only the growth of a `seq`.
  Flat arrays of floats, sized once from the recording, would allocate nothing. But the API of
  `drawn` and its laws would change, since each takes and gives tuples. Cost: each paint leaves
  memory for the collector to free, and its share of the paint is unmeasured.

## Form of the source

**The source follows the charter of #257, rule by rule, except at the sites below.** Every global
is in SCREAMING_SNAKE_CASE, and each mutable one says why it is global. Every type conversion is a
prefix call, as `float(x)` is. A `to<Target>` conversion takes its subject first, and a prefix call
where its argument is compound (STYLE.md §5).

A routine has a doc, or stands in a stack under one group comment (VI.1). A one-line template that
aliases storage says so in a comment instead. A module declares its types in one section, before its
routines.

These modules declare a type after a routine: `simulation/plan.nim`, `simulation/walk.nim`,
`simulation/rigid.nim` and `simulation/readings.nim`. Each declares types in several sections.
Verified by `awk` over each `.nim` file of the project on 2026-12-12, which finds a type section
after a routine in these four modules alone.

**A name spells its words out, but for a few that wait.** The Architect ruled so on #305, past the
closed list of V.6. `Vector`, `Position` and `Quaternion` are in full, and so is each name of the
engine binding. The C name stays in its pragma, as in `vector* {.importc: "v".}`. A name that joins
one-letter symbols is spelled out, as `delta_x` for `dx`. The names that wait are `cond`, a field
of `walk.Store`, and `cu`, `su`, `cf` and `sf`, which join symbols in `rigid.poseVector`.

The planner spells out its names too, as `handedness` and `cost_x`. The search names each product
of its two loops, as `curvature_pair` and `projection_step`. An acronym stays only where a glossary
lists it (V.9).
The glossary of this project lists `Dof` as a term, and `svg`, `html`, `css` and `js` as standards.

**Knoller passes the project except at one line.** Its full run (`knoller --check --full .`)
reports two manual findings of `message-echo`, both at the message of `run` in `tools/build.nim`.
That holds for knoller 0.11.0, built by Nim 2.4.4 from `curator/knoller` at `943f63cd8`, on
2026-12-19.

Where its caller gives a finding, the message of `run` opens with it, as `path:0: claim`. So an
editor goes to that place. Knoller reads that opening as a value, so it asks for backticks and for a
claim before it. The opening is a claim, and it is never empty, so the message keeps it. Cost: each
run of knoller reports those two findings.

Knoller reads no TypeScript, so the form of `tools/drive/*.ts` holds by reading alone.

**A path is a name too.** The simulation is in `simulation/`, and the build folders are
`dependencies/` and `binaries/`. The root ignore file ignores both, so this project has no ignore
file of its own. Verified by `git check-ignore` in git 2.43.0, 2026-09-29. Each test file is
`test_<name>.nim`. That is a full word, and it still matches the `tests/t*.nim` that the runner and
the root ignore file read.

**A one-letter name follows V.6.** A field, an enum value, a parameter and a local that stand for a
word take the word. A symbol of a formula and the index of a short loop stay, such as `a`, `b`, `t`
and `i`. `Arm.Left` and `Arm.Right` keep the letters `L` and `R` as their text, because markup
builds keys from them.

The Architect ruled on the case of a lookup table too. At module level it is in
SCREAMING_SNAKE_CASE, as V.1 says, and not in the lower case of the form in V.5. The example in
STYLE §3 is in SCREAMING_SNAKE_CASE too (`LUT_GRADE_BY_BASIS`).

**A global named after its own type is that type, in Nim.** Nim compares two names by the first
letter exactly, and by the rest with no case and no underscore. So `DRAWING` is `Drawing`, and each
such global takes a qualifier, such as `DRAWING_SHOWN`. The compiler says so as a redefinition.

**Each local, parameter and field is in snake_case, and each boolean says what it is.** The
Architect ruled so on #308, by V.1 and V.4. A boolean value takes `is_`, `as_`, `should_`, `found_`
or `has_`. A function that answers yes or no takes `is...`, as the names check of #371 reads V.4.
So `isOverlapping` says whether two forearms lie on each other. A `proc` that answers reports an
action, so `hasRoomForMap` keeps its name.

One concept keeps one name in each module, such as `is_away`, `is_holding`, `is_stopped` and
`found_rest`.

**A predicate never takes the word of a value that it meets.** Nim reads `is_away` and `isAway` as
one name, as it reads `DRAWING` and `Drawing`. So the routine that says whether a rest is
Face-to-back is `isRestAway`, and the field is `is_away`. `isPressingBody` and `isLeavingCrown`
follow the same rule.

**A name that another program reads stays as that program spells it.** Playwright reads
`colorScheme`, `fullPage` and `executablePath`. Each is a name of that program, and not a name that
this source declares.

**`nimsuggest` misses some uses, so a rename also needs the compiler and a scan of the text.** It
reports a use in a format string at the start of the string. It reports an enum value after its type
one column early. It reads a dynamic field of a browser object as a local of that name, and misses
some fields in constructors. It sees no local inside the `suite` and `test` templates of `unittest`.
A rename of case that keeps the first letter keeps the same name in Nim, so the compiler finds no
missed use.

**A rename in `simulation/` computes every kept file again.** Each stamp is a digest of source text,
so a change of names alone computes the physics again. That is a full recording, which took
24 min 8 s on four cores on 2026-10-20 (Figures).

That is the cost of a stamp that reads text and not the program, and it is accepted. Renames of the
simulation are rare.

A rename alone keeps every kept answer to the last bit, and moves only the stamps and the words.
Verified for the rename of `Stop.Reach` to `Stop.Span`, with jq 1.7 and GNU diff 3.10, on
2026-10-04. There, the rig recording labels its sweeps low and high, and every other figure is the
same. A change of docs alone keeps every kept file to the last bit but its stamp, verified by git
diff on 2026-10-11.

## Types and tolerance

**A count of turns is a type of its own (Article IV.2).** `measure.nim` defines two counts:
`HalfTurns` is the grain of the workbook and of twist, and `QuarterTurns` is the grain that a facing
needs. A count of quarters in the slot of halves reads twice as far, so no operation crosses between
them. Each operation that `HalfTurns` is granted is one that a routine uses, and its doc gives its
reason. Quarter turns are only read, so they are granted their literal alone. Each landmark of
halves is an alias on the type, as `HalfTurns.half` is (Articles V.2 and V.8).

Verified by `suites/test_rotation.nim`, which holds that a count of quarters and a plain integer are
each refused where halves are meant. Cost: an explicit conversion, as `HalfTurns(x)`, still takes a
float or a count of quarters, since Nim lets a distinct type refuse no conversion. Cost: a literal
count takes its suffix, as `3'ht`, and a count read as a plain integer takes a conversion.

**An angle of the drawing is a type of its own, and compares through `=~` alone (Articles IV.2 and
IV.5).** `Degrees` holds each bearing, facing and wind that `draw/` and the checks of the Reference
compute. The workbench winds in whole turns (`Turns`), so an angle in a slot of turns reads 360
times too far. Exact `==` on `Degrees` fails at build time, since a computed angle carries rounding.
No operation divides an angle by a plain number, since `spun / 360` would stay degrees where turns
are meant: a ratio takes an angle under it. Each check of an angle uses `=~`, and none chooses a
bound of its own, such as 1e-6 degrees.

The tolerance of an angle scales with the whole round, and not with one degree. A bearing is taken
modulo the round, so an angle that two bearings give carries their rounding even near nought.
Rejected: a floor of one degree. At 15 places it refuses the phase at which a hold runs parallel
(`phaseChain`), and orbits that face their centre to within 1e-14 degrees.

`wound` takes each angle in degrees, and reads it in radians only inside itself, so no caller
passes radians as a plain number. Verified by `suites/test_route.nim`, which holds each refusal.
Builds of the Reference with `design/marks.nim` at `main` and on this branch, on 2026-12-07, wrote
the same 10,248,093 bytes and printed the same lines. Cost: an angle read as a plain number takes a
conversion, as each message of a check does. Cost: the law holds that `==` does not compile, and
not its message, since a distinct float has no `==` of its own. The key of `relative` stays
`float`, since it rounds to six places so that two poses compare as one key.

**A wind of the drawing is a type of its own, apart from its angles (Articles IV.2 and IV.5).**
`Turns` holds each wind and twist of the drawing and the workbench: a position of a chain, its
phase and a twist of a figure. A wind read as an angle reads 360 times too short. `degrees` and
`turns` cross between the two, with the arithmetic that each crossing had as a plain float. Exact
`==` on `Turns` fails at build time, and its `=~` takes the floor of one turn that STYLE.md §4
gives.

Verified by `suites/test_route.nim`, which refuses a wind where an angle or a plain number is meant.
The law fails where a converter lets a float pass as a wind, or a wind as an angle. Another law
holds `degrees` and `turns` as inverses, at each whole degree from -720 to 720 and at
`SAMPLES_TURN_PAGE` seeded winds. It fails where `turns` divides by 359 degrees.

Cost: `Turns(angle)` and `Degrees(wind)` still compile and read 360 times off, since Nim lets a
distinct type refuse no conversion. Cost: the law holds that `==` does not compile, and not its
message. Cost: a wind written in a message takes a conversion, as `decimal(float(wind), 2)` does.

**A zero test takes the scale of what it tests (Article IV.5).** `isNought` tests a length of the
drawing at the radius of one body, and a run on the map at its own length. `isNoughtSquare` tests a
square as `isNought` tests its root, so `nearestOn` and `crossings` take no root. A square tested at
the tolerance times its scale would pass a root about 31,600 times longer, at 9 places. The floor
that `axisPair` divides by is that tolerance at the scale of one body. Each zero test and compare
of `draw/`, the map and the checks of the Reference takes the tolerance.

Verified by `suites/test_route.nim`. Its law stands each length half the tolerance inside its bound
and twice outside, so it passes at 2, 3, 7 and 9 places. It fails where `isNought` drops its scale,
or where `isNoughtSquare` takes the tolerance once. Builds of the Reference with `design/marks.nim`
at `73f41151d` and `510df792b`, on 2026-12-07, wrote the same 10,248,093 bytes and printed the same
lines.

Rejected: a distinct type for the lengths of the drawing. Each coordinate of a point would take it,
so each formula of `draw/` would cross a conversion. Cost: the lengths stay plain `float`, so `==`
on two of them compiles. Cost: a stretch of the rim narrower than 0.01 degrees now draws, and no
figure of the Reference holds one.

**The simulation takes the same tolerance (Article IV.5), but at four guards.** Each bound of
`simulation/` that absorbs rounding takes the tolerance at the scale of what it tests, where the
planner's path stays the same. A length takes one metre (`vector.SCALE_BODY`), the order of one
body: an arm reaches 0.75 m, and the crown stands at 1.69 m. A square takes the square of its
scale, a sine of unit directions takes one, and an angle in radians takes one turn. The quarters of
a facing compare through `=~`. The rig bounds of `design/drawn.nim` and `design/rig_view.nim` take
the tolerance too, and so does the test of a capsule of no length (`drawn.drawnAs`).

A count of turns reaches its bound through `isAtLeast`, which is one-sided and takes the scale of
the bound alone. `=~` holds infinity near every finite value, and a walk holds negative infinity
where it holds no rest. An infinite bound is reached by infinity alone, since infinity less its
tolerance is no number.

The loops of `walkedRaw`, `cut`, `stood` and `planPath` end at their bound through `isAtLeast`. The
windows of `isSwanStood`, `atSwan` and `momentAt` take the nearest wind within them, and reach their
edge, through `walk.nearestWithin`. The window of `momentAt` is half the step of the walk, since a
way that passes a turn holds a moment that near it. A plan strides at most one step too.

Verified by `test_rigid.nim`, red first, at the loops of `walkedRaw` and `cut` and the window of
`atSwan`, which `isSwanStood` and `momentAt` share. No law was red first at `stood` or `planPath`.
Ten steps of 0.02 sum to 0.19999999999999998, under 0.2. With the bound read exactly, a walk asked
0.2 took an eleventh step, and so did its cut.

With the window read exactly, 11 of the 125 counts of its law fail, from 3 strides on. Three
strides of 0.02 sum to 0.06, and a swan at 0.08 is 0.020000000000000004 from them.

The bounds that an exact loop overruns were computed on 2026-12-08 in Python, which sums doubles as
Nim does. Of each bound to 2.5 turns in steps of 0.0025 or 0.005, steps of 0.02 overrun 0.20 to
0.28 alone. Each of those takes one step more, either way. The record asks none of those bounds.

A bound that is a choice, and not rounding, keeps its value under a name with its reason. These are
the numerics of `solve` (`STEP_GRADIENT`, `DECREASE_SUFFICIENT`, `CURVATURE_LEAST` and
`IMPROVEMENT_LEAST`), and the conditioning sines `SINE_PARALLEL` and `SINE_PLANE`. They are also the
bounds `LINE_SHORTEST`, `OFFSET_SHORTEST` and `SINE_UPRIGHT` of `elbowDown`, and `plan.KEPT`. It is
one square millimetre of violation, so joined hands stay within a millimetre.

Each test of the tolerance is inline, since the planner calls `closest` for each near pair each time
it weighs a pose. The object code of `closest`, read on 2026-12-08, calls `clamp` alone, and no test
of the tolerance and no `^`. It was built at `-d:danger` with Nim 2.4.0 and 2.4.2 and gcc 13.3. Its
C calls the inline tests, and gcc puts their bodies in place.

Four guards keep their first bounds, under the tolerance, and each has a name (Rules deferred).
They are `LENGTH_LEAST` of `unit`, `DENOMINATOR_PARALLEL` of `closest`, `FACE_LEAST` of `linkedBy`
and `ANGLE_LEAST` of `turnAbout`. The planner meets values near each bound thousands of times in
each record, and its search follows the side where each falls. With the tolerance at every site,
those four included, it carried the cross-name chain held above to 1.70, under its floor of 1.71.
It carried the same-name chain to 1.64, under its floor of 1.6625 (`suites/test_asks.nim`). Where
those four alone keep their first bounds, it writes each recording as `main` holds it.

Verified by a record on 2026-12-08, outside the tree, in which the old bounds decided at each site
that it probed. Each probed site logged where a new form would decide otherwise. `unit` logged
73,994 times and `turnAbout` 48,000, each at the form that the tolerance gave it. `linkedBy` logged
30,335 times and `closest` 7,680, at other forms than the record of the tolerance had. At `linkedBy`
the probe tested the face against its two sides, where that record tested it in square metres. At
`closest` it tested the square of a sine, where that record tested the sine.

The seven other probed sites logged none, and that record wrote each recording as `main` holds it,
to the bit, but the stamps. It probed none of the other sites, as the bounds of turns in `walk.nim`
and `plan.nim`, `quartersTo`, `momentAt` and the rig bounds of `design/`. The record of this tree is
the evidence for those.

Verified by the record of this tree too, on 2026-12-08. It wrote each recording as `main` holds it,
but the stamps. Wall time was 27 min 27 s and user time 103 min 52 s, compile included, on four
2.1 GHz Xeon cores.

Verified by `suites/test_limb.nim` too. Its law stands each length and each count of turns half the
tolerance inside its bound and twice outside. `main` fails it, since its point test of `closest`
reads a segment twice the tolerance long as a point. It holds that an infinite bound is reached by
infinity alone. It holds `isAtLeast` alone, and the kept answers hold the calls of the walk and the
plan.

Rejected: the tolerance in each chosen bound. That would change which axis `perpendicular` takes,
when the torque of a bent elbow applies, and when `solve` stops, and each answer with them. Cost: a
hand, 0.19 m long, takes a scale about five times its own. The half thickness of an arm, 0.045 m,
takes a scale 22 times its own. Cost: `=~` still holds infinity near a finite value, and only
`isAtLeast` refuses that.

**A page reads the way of a turn from its sign.** The Reference names the way of a quarter, a wind
and a manner through `wayTurn`, which reads the sign alone. So each passes the sign of its float
times one half turn (`sgn`). A float cut to a whole count reads a wind of a negative quarter turn as
clockwise. Verified by builds of the Reference with `design/marks.nim` before and after, on
2026-12-07, which wrote the same 10,248,093 bytes.

**A value that may be missing is a type that its reader unwraps.** IV.4 and STYLE ask it of
expected absence, and an empty unwrap fails at once. So each of these is an `Option`: the arm that
a card lays over (`over`), and the connection that gave (`Walk.which`). The distance that the
stance search chooses (`chosen`) and the free arm that stops a couple (`stoppedFree`) are too. So
are the weight that the planner may take from its style, and the moment that couple last faced.

The hand that a stop gave at is an `Option` (`Walk.whose`), and so is whose arms cross
(`crossing`). The joint that a reading names (`Tight`) and the joint of the worst discomfort
(`Discomfort`) are too. Each is none where its search found nothing. That is a walk that nothing
stopped, a reading where no arm is held, or a pose where each joint sits in its ease. A waist names
no arm. The rig recording writes `null` for the hand of a sweep or a still that nothing stopped.

Verified by `suites/test_asks.nim`. Each stop of the rig recording and of the readings names a hand,
and each way or still that nothing stopped names none. No entry of the rig names a hand, since its
sweeps are planned and its stills stand. So the readings, whose walks stop, give the law its stops.

Verified by a second full recording of 2026-10-24, compared with the first, stamps dropped. It moved
the hand alone: to `null` at 61 entries of the rig recording and 8 ways of the readings. At 5 ways
that an arm against an arm stops, the readings name the follow's arm, whose link sits deepest.

On the pages, the card of a rig entry and a span of the Reference are each an `Option` too. A
capsule names its owner, trunk, limb or face, and only a limb carries an arm and a part
(`plan.Shape`). Verified by the compiler, and by the full recording of 2026-10-24, which kept every
kept file to the last bit but its stamp.

An empty value stays where the rule allows one, as for the identifier of a rig entry that no card
shows. A bound outside the range stays where a fold reads it as the bound of an empty set, and its
doc says so. So `Inf` stays for the least gap of a link that meets no part. So does `-Inf` for the
turns of a walk that holds no rest. So does `Inf` for the room of a reading where no arm is held,
and for the discomfort of a still that no distance holds. IV.5 lets a module decide that policy.

The crest of a drawn reach is an `Option` too (`crestReach`). It is none where the chord has no
length, or where no point stands off the chord at the scale of a body. Verified by builds of the
Reference with `design/marks.nim` at `main` and on this branch, on 2026-12-08. They wrote the same
10,248,093 bytes and printed the same 38 lines. `suites/test_route.nim` holds each case: a crest, an
offset that rounding could give, and a chord of no length.

**An impossibility is an assertion that names its value (Article IV.4).** A manner that winds
nothing fails `windSense`, since each manner winds after rule 32. A default sense would hide such a
manner. A mark that `tools/bundle.nim` finds nowhere in the markup fails by its name, before any
slice. A static check reads each file of `FONT_FACES` through `formatDeclared`, so a font face of a
kind that no row declares fails the build.

Verified by hand on 2026-12-08. A build with a row of `.otf` stopped and named its file. `bundle` on
markup with no `</style>` stopped and named that mark. `bundle` writes the same 356,713 bytes of the
Explorer as `main` does.

## Bearings of the pages

**A bearing runs clockwise from up, wherever it is drawn (Article IV.2).** `geometry.bearing` reads
it so, and the angle of each spoke of the Explorer (`spokes.Spoke.angle`) takes the same `Degrees`.
`endSpoke` places a spoke through `geometry.polar`, so one function holds the convention. So no
angle of the pages counts from the right of the page instead. The heading of a route
(`route.headingAt`) is `Radians`, and only the difference of two headings is read (`hidesAt`), so
where it starts is free.

Verified on 2026-12-11. A probe places each of the 26 spokes through `endSpoke`, and through an
angle counted from the right of the page. Compiled to C and to JavaScript, each spoke lands on the
same pixel both ways. No coordinate stands nearer than 0.15 px to a half.

`nim r tools/build.nim pages` ran at the base of the change and after it, on the same day. Both
runs give the same SHA-256 for the Reference, the rig viewer and the index of the Explorer. The
artifact page differs only in its compiled script.

**A place of a picture is a key of two integers (Article IV.5).** `parts.placeComparable` reads the
bearing of the follow from the lead, and the facing of the follow against the lead. It counts each
in whole units of the last decimal place that the tolerance keeps. So two places compare exactly,
and a bearing of 360 degrees is the bearing of nought. `onQuarter` reads a quarter only where the
key falls on one. Each check that compares two pictures reads the key.

The stage of each frame of a move reads the key too (`checks.stage`). It compares places and
facings at the tolerance.

Verified by `suites/test_marks.nim`. A facing turned off a quarter by two places of its key names
no facing. A frame whose picture holds its place is never spent on turning, though `pose.relative`
can give one picture as 0 or as 360 degrees. Each law was red first.

Cost: the key is the coarser of the tolerance and the six places that `pose.relative` keeps. A
static check holds the count of places to 16, so that 360 degrees of the key fits in `int`.

## Turns of the simulation

**A count of turns of the simulation is a type of its own, apart from the turns of the page
(Articles IV.2 and IV.5).** The page counts turns clockwise seen from above, and the simulation
anticlockwise. `TurnsSimulation` holds each count of turns that `simulation/` keeps. That is the
step of a walk and of a plan (`walk.STEP`, `plan.STRIDE`), the bound of a sweep (`walk.MOST`), and
the turn of each moment. It is also the turn that a card asks (`asks.StillAsk`,
`modelled.Question`), and the twist that the engine winds (`rigid.wound`, `rigid.awayFrom`).
`Turns` holds the turns of the page alone (Types and tolerance).

So a turn of one sense in a slot of the other fails at build time. So does a count of turns in a
slot of metres or radians, and exact `==` on two of them. Verified by `suites/test_route.nim`, which
refuses a turn of each sense in the slot of the other, beside a call that compiles.
`suites/test_asks.nim` refuses a turn of the page in the slot of the simulation.

`asks.toTurnsSimulation` is the one routine that takes a turn of the page to a turn of the
simulation, and it changes its sign alone. Verified by `suites/test_asks.nim`, which holds each
position of the chain to its negation, to the last bit. No routine takes a turn of the simulation to
the page. The page reads the answers of the simulation as figures of its recordings. Verified by
`grep` over the project on 2026-12-12. It finds no conversion to `Turns` outside `measure.nim` and
the laws, and `turns` reads angles of the drawing alone.

`rigid.wound` and `rigid.awayFrom` each read the twist as turns once, in their own bodies, through
`toTurnsSimulation`. The engine takes a spin in radians, so `rigid.turn` reads the turn there,
through `toRadians` (Radians of the simulation).

Each operation that the simulation uses is granted, with its reason in its doc. `+=` steps a walk
on, and division by a number halves a stride. `min` and `max` bound a stride and a carry. `min`
and `max` borrow the forms of `float`, since the generic forms of `system` read a NaN otherwise.

`Turns` keeps the operations that the page reads, and no other. Verified on 2026-12-12 by
`nim check` of each module that runs, with each operation of both types marked deprecated. Each
operation that either type keeps has a caller outside the laws of that operation.

Rejected: one suffix, `'turns`, for both types, each module importing the one that it reads. A
reader could not tell the sense of a literal. Cost: a literal of the simulation is written with
`'turnsSimulation`, as `0.5'turnsSimulation`, since Nim picks no literal by the type of its slot.
Cost: an explicit conversion, as `TurnsSimulation(float(wind))`, still crosses with no flip, since
Nim lets a distinct type refuse no conversion. So does a chain of routines through `degrees`,
`toRadians` and `toTurnsSimulation`, which no type refuses.

Each sum keeps the value that it had as a float, to the last bit. `toRadians` reads a turn as
`2.0 * PI * turn`, and `body.turned` and `rigid.turn` read a turn through it.
A product with 2.0 is exact. So each order of the three factors rounds their product once, and gives
the same bits.

Each other sum keeps its operations, but for two forms that give the same bits. Those are a product
with its two factors swapped, and a half taken as a product with 0.5. Verified by the record of this
tree (The simulation takes the same tolerance, but at four guards). It wrote each recording as
`main` holds it, but the stamps.

Each compare of turns stays exact, but the bounds that take `isAtLeast` (The simulation takes the
same tolerance, but at four guards) and two noughts. The nought that `walk.isReachingSearched` and
`plan.bandAt` read compares through `=~`, at the scale of one turn. Four exact compares say why
beside them:

- `plan.HOOP_FROM` is a choice, and the planner is chaotic. So a tolerance there is expected,
  unmeasured, to move which moment weighs the hoop near a whole turn, and each plan after it.
  Rounding places a walk of one whole turn on either side of it: 50 full strides sum to
  1.0000000000000004, past the bound.
- The turn at the swan in `walk.replayedWay` is one of the winds of the path (`Path.winds`). A
  plan stands several moments at one of them.
- `rig.keeperTwin` matches one question, as the key of its answer spells it, to the last bit.
- `readings.RungAsk` compares by its key, which spells the turn to the last bit.

A sign picks a way, as `turns >= 0'turnsSimulation` does in `walk`, `plan`, `seen` and `readings`. A
turn near nought walks either way, so no rounding makes a sign wrong. Two choices split a turn: the
half of a phase in `plan.bandAt` and `rigid.isLeavingCrown`, and the shortest stride of
`plan.planPath` (`STRIDE / 16.0`). An order picks the larger or the nearer of two, and a tie keeps
the first. That is the apart of `walk.initSwept`, the way of `walk.plannedWay`, and
`walk.nearestWithin`.

A walk that runs free holds no infinite turn. Its carry holds the turn that it held beside a flag
(`walk.Carry.is_free`). The stance search ranks each free carry above each carry that stopped, by
that flag, however far that one went (`walk.chosen`). Verified by `test_rigid.nim`, which holds that
rank. The record of this tree is the evidence that each distance chosen is the one that `main`
chose.

The writhe of a pair (`vector.writhe`, `plan.HOOP_ROOM`) is counted in turns, but it measures how a
pair coils, and not how far a couple wind. So it stays `float`, and a writhe in a slot of a turn
fails at build time. So do the fractions by which hands rise (`rigid.risen`, `rigid.up`,
`rigid.over`), and the sign of a path (`plan.Path.direction`).

Cost: a turn written in a message or a recording takes a conversion, as `float(way.at)` does.
`answers.nim` writes a count of turns to JSON through a `%` of its own. Cost: a law that compared
two whole readings compares their parts, since `==` on a turn is refused (`suites/test_words.nim`).

## Radians of the simulation

**An angle of the simulation is `Radians` (Articles IV.2 and IV.5).** `Radians` holds each angle
that `simulation/` turns by. That is the facing of a body (`body.Stance.facing`), and each end, ease
and rest of a joint (`rig.Range`). It is also each reading of a joint (`limb.Joints`, `rigid.Pose`,
`seen.Ache`). The meridian and the edge of the shoulder are angles too (`shoulder.Polar`,
`shoulder.Edge`, `shoulder.Outside`), and so is the margin of a plan (`plan.Style.margin`). So an
angle in a slot of degrees, turns or metres fails at build time, and so does exact `==` on two
angles.

Its `=~` takes the whole round, 2π, as its floor, as the `=~` of `Degrees` takes 360. A facing is
taken modulo the round, so the round is the scale of an angle. Verified by `suites/test_route.nim`,
which holds each refusal. It also holds each compare at half and at twice the tolerance off its
bound.

Each operation that the simulation uses is granted, with its reason in its doc. An angle adds to an
angle, and a plain number scales it. A ratio of two angles is a plain number, as the discomfort of a
joint is. `mod` and `floorMod` fold an angle into one round, and `sin` and `cos` take an angle
alone.

Cost: an angle written in a message takes a conversion, as `float(toDegrees(angle))` does. Cost: a
law that compares two readings at a floor of one radian takes them as plain floats.
`suites/test_limb.nim` and `suites/test_shoulder.nim` do so, since the floor of a whole round would
loosen those laws.

**The tables give degrees, and each crossing has a name.** The ranges of the rig and the figures of
the shoulder are `Degrees` (`rig.HUMAN`, `shoulder.POLE`, `shoulder.SPAN_ADULTS`). `toRadians` reads
degrees or a turn of the simulation as an angle, and `toDegrees` and `toTurnsSimulation` read an
angle out. A turn of the page has no `toRadians` of its own, since the page counts the other way
about.
`verdicts.toDegreesWhole` writes each end of a joint for the report.

The engine takes radians of single precision through `rigid.asEngine`, and gives them through
`rigid.asWorld`. These are the two doors of a vector too. Each angle crosses through them, and so
does each angle of a plan (`rigid.steer`, `rigid.poseVector`). So no plain float of the engine
reaches a slot of an angle. A torque reads its angle as `float(angle)`, since a torque is newton
metres and not an angle.

**Each crossing keeps the arithmetic that the simulation had as plain float, to the last bit.**
`toRadians` reads degrees as `x * PI / 180.0`, and a turn as `2.0 * PI * turn`. Verified by
`suites/test_route.nim`, which holds each crossing to its arithmetic at each whole degree from -720
to 720, and at `SAMPLES_TURN_SIMULATION` seeded turns.

Rejected: `degToRad`, which rounds `x * (PI / 180.0)`. At 6 degrees the two differ in the last bit,
and each style of the planner keeps a margin of 6 degrees (`walk.STYLES`). The planner is chaotic,
so that bit is expected to move its path, unmeasured. Cost: the drawing reads degrees through
`degToRad` (`radians`), so one angle in degrees can cross to two radians one bit apart, one for each
side.

Each other sum keeps its operations, but for two forms that give the same bits. Those are a product
with its two factors swapped, and a half taken as a product with 0.5 (`shoulder.edgeTraced`,
`shoulder.knotsTraced`). Verified by the record of this tree, for each path that the record runs,
on 2026-12-10. It wrote each recording as `935d227cb` holds it, but the stamps.

Two exact compares of angles stay, and each says why beside it. `rigid.isLeavingCrown` takes the
tie of a sign as leaving. Near nought, either answer is expected to hold the hands alike, from a
reading of `over`, `height` and the pull, unmeasured. `design/floors.nim` finds the style that a
plan went by, which the planner copies from `walk.STYLES` to the last bit.

Some angles stay plain `float`, each with its reason and its cost (Rules deferred).

## Metres of the simulation

**A length of the simulation is `Metres` (Articles IV.2 and IV.5).** `Metres` holds each length that
`simulation/` keeps. That is each length of the rig (`rig.Rig`), and each gap, radius and band of a
body (`contact.PartShape`). It is also each radius of a capsule (`rigid.Shape`, `vector.Capsule`)
and each depth of a grip (`rigid.Couple.depth`). The distance that a couple stand apart is a length
(`walk.Walk.apart`, `answers.Way.apart`). So is each bound of a style of the planner
(`plan.Style.leap`, `room` and `clearance`).

So a length in a slot of an angle or a wind fails at build time, and so does exact `==` on two
lengths. Its `=~` takes a floor of one metre, as the `=~` of a plain float does (STYLE.md §4).
Verified by `suites/test_route.nim`, which holds each refusal. It also holds each compare at half
and at twice the tolerance off its bound.

Each operation that the simulation uses is granted, with its reason in its doc. A length adds to a
length, and a plain number scales it from the left. A ratio of two lengths is a plain number, as
the freedom of a grip is. `min`, `max` and `abs` borrow the forms of `float`. Rejected: a second
overload of `*` that takes the length first. Cost: a product that reads the length first takes the
number first, as `rig.halfDepth` does, and a swap of two factors gives the same bits.

**A length crosses the engine at two doors.** The engine takes metres of single precision through
`rigid.asEngine`, and gives them through `rigid.asWorldLength`, beside the doors of an angle. The
second door has a name of its own, since Nim picks an overload by its argument, and not
by its result. Each scalar length crosses through them, literals and the depths of a plan
included. A point in the own frame of a link crosses as three plain coordinates, since a `Vector`
stays plain. The ends of each capsule of a hand cross so (`rigid.handCapsules`,
`rigid.relaxedCapsules`).

Verified by `test_rigid.nim`, which holds the two doors to one rounding to single precision, at
`SAMPLES_DOOR` seeded lengths. It also holds that a plain number takes no door to the engine.

**A length read from a vector becomes `Metres` where it leaves into a slot of a length.** A
`Vector` stays three plain floats (Rules deferred). So `distance`, `norm` and the gap of `closest`
give plain numbers, and a caller converts each where it keeps a length, as `plan.gap` does. A
direction times a length (`*` of `vector`) lays the direction out to that length, as each joint of
an arm lies along its link.

**Each operation keeps the arithmetic that the simulation had as plain float, to the last bit.**
Each operation is the operation of `float`, through a borrow or a conversion. Verified by
`suites/test_route.nim`, which holds each operation to the arithmetic of `float` at
`SAMPLES_LENGTH` seeded pairs. Each sum keeps its operations, but for a product with its two
factors swapped, which gives the same bits. Verified by the record of this tree, for each path that
the record runs, on 2026-12-10. It wrote each recording as `802988393` holds it, but the stamps.

Exact compares of lengths stay where the last bit is the claim, and each says why beside it:

- `rigid.trunkCapsules` reads a spread of exactly nought as one capsule, since a flatness of one
  gives that spread.
- `walk.partners` finds the partner of a capsule, which the same formula builds with its side
  mirrored.
- `design/floors.nim` finds the style of a plan, which the planner copies from `walk.STYLES` to the
  last bit.
- `test_rigid.nim` holds a kept distance to the grid of `walk.stands`, and a twin to its other twin,
  to the last bit.
- `suites/test_route.nim` holds each operation on `Metres` to the arithmetic of `float`, and
  `suites/test_words.nim` reads a written length again, each to the last bit.
- `suites/test_limb.nim` reads the gap over the crown as infinity, since nothing there is hit.

`readings.SweepAsk` compares by its key, as `readings.RungAsk` does, and the key spells the
distance to the last bit. Some lengths stay plain `float`, each with its reason and its cost (Rules
deferred). Cost: a length written in a message or a recording takes a conversion, as
`float(way.apart)` does. `answers.nim` writes a length to JSON through a `%` of its own.

**A vector of no length has no direction (Article IV.4).** `vector.unit` gives none under
`LENGTH_LEAST`, so no caller reads the nought vector as a direction. A caller that guards a length
first unwraps the direction behind its guard, and a comment beside it names that guard. Each link
of an arm unwraps on the length that the rig gives it, so a link of no length fails at once. The
laws lay an arm on the circle of its elbow (`tests/kinematics.nim`). That circle holds no axis where
the wrist meets the shoulder (`Circle.axis`), and `posedOn` then hangs the upper arm straight down.

An arm folded back on its upper arm gives no plane either, so `limb.twistShoulder` reads no twist
there, as where the arm is too straight. It reads the fold where the cross of its links falls under
`LENGTH_LEAST`. `vector.linkedBy` unwraps each face behind `FACE_LEAST`, and other callers unwrap
behind `SINE_PARALLEL`. Static checks hold both bounds at `LENGTH_LEAST` or above.

Verified by `suites/test_limb.nim`, which holds `unit` at half and at twice `LENGTH_LEAST`. It also
holds the circle where the wrist meets the shoulder, and a twist of nought on each arm folded back,
at `SAMPLES_FOLDED` seeded wrists.

Rejected: a plain `unit` beside a checked one, which keeps the nought vector in reach of each new
caller. Cost: each caller unwraps an option, on each step of the engine. The C that Nim 2.4.0 emits
for one unwrap in `rigid.holdSwing`, under `-d:danger`, tests the flag of the option once and
copies its 24 bytes. It was read by hand in `@m@d@ssimulation@srigid.nim.c` on 2026-12-10. That
cost in time is unmeasured.

## Closed sets of the simulation

**Each value of the simulation that names one of a few known things holds a closed type.** So a
wrong value does not compile (Article IV.2), and no landmark is a bare number (Article V.8).

- **Arms of the couple.** Each value that the couple holds for each of its four arms takes
  `array[Body, array[Arm, T]]`. That is the depth of each grip (`Couple.depth`), each placed arm of
  a plan (`plan.Placed.arms`), and the eases and margins of the planner. A loop over the arms walks
  `Body`, then `Arm`, in the order of the old index. So each sum adds its terms in the same order.
  Rejected: one enum of the four arms, which would name each pair of two axes again (Article V.7).
- **Layout of the plan.** The plan stays one flat vector of floats (`plan.Plan`), since the solver
  steps each coordinate alike. Its layout takes names: `INDEX_APART`, `INDEX_SIDEWAYS`,
  `WAIST_FIRST`, `ARM_FIRST`, `DEPTH_FIRST` and `SIZE`. Each one after `INDEX_APART` is derived
  from the one before it and the enums.
  `FreedomArm` names the nine freedoms of one arm.
- **Places in the plan.** `indexWaist`, `indexArm` and `indexDepth` locate each place. The private
  `rigid.order` is the one place where the plan turns an arm into a number. Cost: a change of the
  layout must also check `plan.indexCapsule`, which lays out the capsules in that order.
- **Parts of an arm.** `PartArm` names the six capsules of an arm, and `PartHand` the three of the
  hand, thumb's first. The thumb's capsule lies at the negative y of its link on either arm, in
  every pose. The planner turns the palm by the side of the arm, which gives it (`plan.placeArm`).
  That follows from the code, and the rule of the palm in the model is assumed. `plan.LinkArm`
  names the four links that the planner turns, and the last one is `Palm`, as `Limb` and `Mark`
  name it.
- **Capsules of a hand in the engine.** Each shape of the engine names its capsule of the hand
  (`rigid.Shape.part`), and none where it is no hand's. So no reader counts the shapes of a hand in
  their order. `test_plan.nim` holds the three parts of each palm, so a fourth shape of one hand
  fails it.
- **Hand of a shape.** `plan.hand` gives the body and the arm of a shape of a limb, and none for a
  shape of a trunk or a face.
- **Joint of the worst discomfort.** `Discomfort.at` holds a `Joint`, a variant of `KindJoint`: a
  freedom of an arm (`Dof`), a swing of a girdle (`Collar`), or the waist. Each kind of an arm holds
  its arm, so the waist holds none, and no joint of an arm lacks one. Rejected: one flat enum of the
  eight joints, which would name each `Dof` and each `Collar` again (Article II.1).
- **Kind of a body of the engine.** `engine.KindBody` binds `b3BodyType` with the size of a `cint`.
  The binding emits C `_Static_assert` lines (`CHECKS_KIND_BODY`). They hold the size, the count
  and each value to the header at the pin of the engine. Only the C compiler reads those values
  (Article II.9). Each build that binds the engine compiles them, as the tests and the record do,
  and `nim check` never does.
- **Check of the kind.** Verified by hand on 2026-12-11, with a copy of the header whose values
  moved to 1, 2 and 3. The C compile, by gcc 13.3.0, stopped with "expected `b3_staticBody` to be
  `0`". No test holds that case.
- **Other arm.** `body.armOther` gives the arm that a mirror makes of another, in one place.
- **Styles that laws read.** `Style.first` and `Style.firmSoftSecond` name `STYLES[0]` and
  `STYLES[13]`, the two styles that the laws of the planner read (`test_plan.nim`). Four styles
  hold each moment firmly and draw pairs softly, one from each start, so the second alias names its
  start. Each alias stands beside `STYLES` in `walk`, since `plan` defines `Style` and cannot import
  `walk`, which imports `plan`. Cost: an alias names a place in `STYLES`. So a new order of that
  table moves what it names, and the settings that its doc gives then read wrong.
- **What stays a number.** The plan finds the trunk and the face of a body by arithmetic over its
  capsules (`plan.nim`, `ord(who) * trunk + t`). The two ends of a connection, the two bounds of a
  pair in `Bounds`, and the two trunk capsules of a recording keep an index. They are not arms.
  `design/rig_view.nim` and `design/twins.nim` read the arms of the recordings as numbers. They are
  outside the simulation, and the design list of #1068 covers that folder.
- **Keys of kept readings.** `readings.key` writes the body, the band and the arms of an ask as
  numbers. Each reading of `simulation/verdicts.json` is kept under that key. Names there would
  change every key, so the file would no longer equal its copy before the change. Then the record
  could not show by that comparison that each reading stands. Inside a reading, `std/jsonutils`
  writes each body and arm as its number too, and `jsonTo` reads it back as its type.
- **Terms of a sum.** The six eases and the four margins of an arm (`plan.easesArm`,
  `plan.marginsArm`) and the three partings that `test_rigid.nim` reads (`partedAt`) are arrays of
  numbers. Code only adds them or takes their greatest, and no code reads one by its place.

Verified by the record: each of the five recordings equals its copy at `802988393`, once each line
that holds `"stamp"` is dropped. So the closed types keep each figure of the simulation bit for
bit. Their cost in time is unmeasured. The C that Nim 2.4.0 emits for the plan form of `turnVector`
is inline in each caller and writes each element once. It was read by hand on 2026-12-11.

## Toolchain

**The profiler is a package of this repository.** `curator/tallier` times the stages of the Explorer
(Costs of the Explorer), and no other code here imports it. `atlas.config` maps its name to its
folder, `dance_ontology.nimble` names one commit of `main`, and `nim.cfg` holds the path by hand. It
is under the licence of the repository, Prosperity 3.0.0. Atlas 0.16.3 restored it at that commit,
2026-12-28. Cost: every build of this project restores a clone of the repository first.

- `atlas pin` also moves three packages of `protobuf_serialization` to newer releases. So a later
  commit of tallier goes into `atlas.lock` by hand, and `atlas rep` restores from it.

**`protobuf_serialization` reads and writes the file of a session.** The rule of data asks for it
(CONTRIBUTOR.md, Data), and `capture/sessions_schema.nim` alone imports it. Its commit and its six
packages are those of `contributor/bangu/rictadni`, whose record gives the origin and the licence of
each. Verified 2026-12-27 by a comparison of both locks. Cost: each cold build clones seven
repositories more.

- The package writes and reads an enum only where `protobuf_serialization/std/enums` is in scope of
  the caller. So the schema module exports it.

**The compiler is pinned exactly, at 2.4.4.** `requires "nim == 2.4.4"` in `dance_ontology.nimble`.
It is the pin of `curator/overseer`, and the newest release of the 2.4 series on 2026-12-19. The
project moves its pin to each patch release of that series, as `GUIDE.md`, Toolchain, asks.

On 2.4.4, every test file passes, verified 2026-12-19 by `nim r koch test` of this project. Each
recording that `tools/build.nim record` writes on 2.4.4 equals its copy from 2.4.0, once each line
that holds `"stamp"` is dropped. So the move changes no figure of the simulation. Figures gives the
time of that record.

The pages that 2.4.4 builds are those of 2.4.0, verified 2026-12-19 by a comparison of two builds
of `pages`. `design/reference.html` and `app/index.html` are byte for byte the same. The scripts
that the compiler writes differ in three things alone. These are its version in the first line, the
numbers of mangled names, and the lines of the standard library in assertions.

A figure or a reading of emitted code in another section that names Nim 2.4.0 or 2.4.2 holds for
that compiler. It is unmeasured on 2.4.4, unless its own section gives a figure on 2.4.4.

**A float `result` needs no value before `+=`.** From Nim 2.2.8 to 2.2.12, the VM gives an
unassigned float `result` an int register, and then reads `floatVal` from that register. The
compiler then stops with `field 'floatVal' is not accessible for type 'TFullReg' using 'kind =
rkInt'`. The crash occurs only at compile time, and only where the VM reaches the function. That is
`lengthPolyline` in `draw/route.nim`, through `const SCENES = buildScenes()` in `draw/scene.nim`.

Five lines reproduce the crash on 2.2.12 with nothing from this project, verified 2026-09-10 (issue
106). The same five lines run on 2.4.0 and print 3.0, verified 2026-10-29. Koch and the runner
build on 2.4.4, the pin of `curator/overseer`, so no step compiles this project on 2.2.12.
So `lengthPolyline` adds to its `result` with no line before it, verified by `koch check` on
2026-11-03.

`suites/test_route.nim` still takes a run length in a `const`, so the VM computes one on each run of
the suites. `result +=` on a float in `plan.comfort`, `plan.cramped`, `plan.gripBroken`,
`plan.violation` and `checks.inkLength` is safe for the same reason.

## Open questions

- **A crossing that has just arrived cannot carry its break, and five hundredths of a turn are drawn
  without one.** The third crossing enters through the end of a reach. So from 1.24 to 1.28 turns it
  sits between 0.0 and 4.2 along from that end, which is nearer than half a break. `gapFor` gives up
  rather than cut a gap narrower than the line it hides. Those frames draw two connections crossing
  with nothing saying which is over, against the standing rule that every crossing shows one.
- **Measured**: 5 of the 51 hundredths over the stretch, all of them at the arrival. It is not
  obviously fixable by tuning. A crossing that enters through an endpoint is at the endpoint for
  some interval, whatever the construction.
- There are two choices. One is to let the break eat the end, which detaches the line from its hand.
  The other is to hold the crossing hidden until it can be broken, which means to trim the reach
  further, and that reaches every drawing. Left for the Architect to rule on.
- **The drawing does not yet build the chain the way the Architect describes it.** They danced the
  figure and stated the model. One connection **curls around** the other, and the other **hinges
  straight**. That is a right angle at the joined hands, which opens until the two forearms are in
  line. The drawing still gives every connection a sine swung about the axis of the pair, and takes
  the crossings from wherever two such curves meet.
- The count behaves (Drawing chain). So the question is whether the picture is built from the
  movement, or only agrees with it where checked. Rejected: a hinge-and-curl prototype, which gives
  the right counts but draws an X. Anything that replaces the sine is drawn and looked at first.
- **What the swan is in the body.** The Reference draws the cross-name swans, C01 and C07, at
  `Face-to-back`, and the same-name swans, D01 and D07, at `Face-to-face`. All four hands are above
  in both. The lock that the Architect describes is low. The arm goes down, the shoulder rotates in
  as the hand goes behind the back, and the elbow bends behind to an L.
- The model reaches the four swans by a planned turn, and each one waits for the Architect to hold
  it against their own body.
- The drawing of the Reference itself puts both joins at one point, with the right-over-left
  connection under. The planned D07 holds its two joins 0.17 m apart. The carried walk, with its
  hands at the edge of the band, wraps the arms of the follow round the head instead.
- **The swans are reached, but not at ease.** In the easiest plan that holds, C01 and C07 read 0.70,
  and D01 and D07 0.68, in `design/rig.json` (Planned swan).
- **D06 crosses four times in plan, where its card draws two.** The left upper arm of the follow
  crosses the right arm of the lead near the shoulders, with the couple 0.36 m apart. No law holds
  the crossings of a position other than a swan. Measured 2026-11-03 from `design/rig.json`.
- **The figures of a palm grip are derived, and not measured.** No study measures how far two palms
  tilt or turn against each other (Body rig).
- **A relaxed wrist rests at 16 degrees of extension, and the law of a free couple at rest holds it
  within 10.** Lee and Jung measured the 16 degrees with the arm hanging (2010). The wrist of a free
  hand stays straight until the Architect rules which one holds.
- **The same-name chain wound to face to face holds from few distances.** It holds from 1 of 50
  distances, 0.66 m. At 39 others a joined hand leaves its band, and at 9 the arms of one dancer
  cross above the elbow. At 0.48 m an upper arm lies past the edge. Measured 2026-10-11 by a probe
  outside the tree. Before the edge of the shoulder, it held from 2 of 50, 0.82 and 0.84 m.
- **Every still but those of the A and B cards awaits the confirmation of the Architect against
  their own body.** They have said that many are wrong, and will say what is wrong with each, card
  by card on the viewer. The badges read *unconfirmed* until then.
- **The floor held low and high.** `simulation/verdicts.md` prints each claim of the floor
  there beside the answer of the simulation and what stops it (Against the floor). Where the two
  disagree, the ruling is the Architect's. So is whether a high lock goes a whole turn, and what
  moves in the body when it does.
- **Two more results carry a default beside a flag.** Where no distance holds a still, its distance
  and its turns read 0, beside `is_holding` (`Stood`, `answers.Stand`). Past the count of crossings
  in a glance, the connection on top reads 0, beside `crossed` (`Glance.over`). The readings of the
  report keep those zeros in `simulation/verdicts.json`, and the report reads up to the count.
  Typing them changes the shape of the kept files (Types and tolerance).
- **Two recordings still hold discomfort under the key `strain`**, `design/rig.json` and
  `simulation/verdicts.json`. The glossary calls it Discomfort (#2108). A new key changes the shape
  of a format in JSON, and such a format then moves to Protocol Buffers (`CONTRIBUTOR.md`, Data).
  - Gain of that move: one word everywhere, and a schema that the check reads. Cost: a new reader in
    each page, law and verb that reads the two files.
  - So the key changes in the pull request that moves the format. Until then, the field `strain` of
    `readings.Glance` and of `readings.RungRead` keeps the older word.
- **The radius of the girdle, 60 mm, is an estimate and not tape.**
- **The breadth of the hand is not held to the bound of a leap (#605).** In L-r low, the edge of a
  held hand moves 150 mm at most in one moment, at 0.38 of a turn. The join moves 137 there.
  Measured 2026-10-11 by a probe outside the tree. Before the edge of the shoulder, it moved 218 mm
  at 0.58, where the join moved 187, past the bound.
- **Left to left held low meets the stops of the floor only in part (#601).** The floor stops
  the follow at half a turn into the wrap and a whole turn into the lock, because further is
  uncomfortable. The simulation stops the wrap way at 0.84 of a turn, where an arm meets an arm. It
  stops the lock way at 0.94, short of the floor, by the wrist of the follow
  (`simulation/verdicts.md`, L-l low). #601 asks that a turn stop where a joint leaves its
  comfortable range, as a published share of that range. The readings of the shoulder in the rig do
  not give those two stops, and #601 holds the measurement.
- **The cross-name chain, asked still, holds at no distance at its low and high cross.** Before the
  edge of the shoulder, both held at a discomfort of 1.00 (`simulation/verdicts.md`, The chain,
  asked still).
- **The way that reaches is chaotic near the edge.** The negative way of the turn of the lead under
  the same-name chain held above reaches 1.5 turns, and the positive way does not. Its rest is
  wound half a turn, so the two ways are two questions and not mirror images. The answer moves with
  the last bits of the wall. A slope that starts 1e-9 radians past the seam carries +1.0 from
  0.40 m, and +1.5 to 1.48 there. The wall of this tree carries neither, measured 2026-10-11 and
  2026-10-12 by probes outside the tree.
- **A planned way that ends short of all that a sweep asks names no stop.** It ends where its last
  moment stands, with `Stop.None`, and `design/rig` says in its own words that no plan carries the
  turn further. A member of `Stop` for a plan that ends would say only that it ends. A stop read off
  the terms of the plan one solve past its end would say which term gave. But that solve broke
  several terms at once (Planned sweep). The Architect rules which, if either (`walk.plannedWay`).
- **A planned way is kept in a `Walk`, and the glossary says that a walk is carried from one
  distance.** A planned way stands the poses of a plan, each at the distance of the plan. The
  Architect rules whether the glossary widens the term, or a planned way takes a name of its own.
- **The report reads the walk alone, where the rig keeps the planned turn.** The report blocks the
  cross-name chain held above at 1.26, by a hand off its band, and the rig carries it to 1.71.
  The report stops the same-name chain held above at -1.66 and +1.80, and the rig carries it to
  1.6625 on the way that turns positive. Held low and high, the two differ too (Planned sweep). Read
  2026-10-25 in `simulation/verdicts.md`, and 2026-11-19 in `design/rig.json`. The Architect rules
  whether the report reads the planned turn too.

  If it does, its reading of discomfort takes the twist off four points of the arm
  (`read.tightest`). On planned poses that twist lies -101 to +76 degrees from the twist of the
  engine. So the reading gives 1.00 where the engine is well inside the ends. Measured 2026-10-12 by
  a probe outside the tree. Right arms differ too, so the swapped ends of the left arm (#610) are
  not all of it. The reading could take the joint frame of the engine, and a ruling picks whether it
  does.
- **Discomfort, the rig viewer and the report do not read the edge.** `discomfortWorst`,
  `read.tightest`, the joint bars of the viewer and `simulation/verdicts.md` read extension,
  adduction and twist. A still can lean on the wall of the edge and read at ease. The reading needs
  a unit for the edge, which has no ease to count in.
- **One stop names a swing past its range and an arm past the edge.** `Stop.Swing` covers both,
  and says that the upper arm swings no further. In L-l low, from the stances that the report tells,
  all three stops by swing are at the edge (Rigid body engine). A stop of its own for the edge would
  add a member to `Stop`, with words in `hold.says` and `words.why`, and waits on a ruling.
  `Stop.Band` is such a member, for a joined hand off its band, and no ruling names it yet (Walk
  and lift).
- **The roll of a hand is free past the human range, and no page shows it (#612).** No range of the
  rig holds the roll of the forearm. In C01 on 2026-10-09, before the edge of the shoulder moved it,
  the left forearm of the follow sat at 167 degrees of supination. Three equal capsules drew that
  hand as one at 13 to 17 degrees of pronation, as #612 measures it. Both are unmeasured since.
- **The neck of the model pinches to a point where it meets the head (#613).** The neck capsule and
  the head capsule meet at one point, at 1.50 m. So a hand can sit 25 mm inside a neck of its own
  girth, and the engine reads no depth. Measured 2026-10-09, in the high cross-name chain.

**Open in the workbench, and on the side of the Architect.** Each one waits on a ruling, and the
workbench draws the current reading meanwhile.

- **Whether the upper wrap of rule 8 is the high wrap.** The drawing reads it so, and nothing
  confirms that reading.
- **How far round the rim `OFFSET_SLOT` sets front and back from a side.** It is a drawn convention,
  and not something the dance says.
- **Whether an arm carried past some limit is marked at all.** Nothing on the rim counts, and the
  amount is where the hand sits.
- **The bow for contact with the body, what an orbit stores, and when an arm above the head
  blocks.**
- **How the crossing of a wrap with its dancer's other arm is drawn (rule 38).** Rule 22 keeps a
  settled reach away from that hand. So to draw it needs the other arm in the picture, and a ruling
  on how far rule 22 reaches. Until then a low wrap and a high one differ only by their fill.
- **How the drawing holds a modifier for each arm (rule 39).** The Architect says that the list of
  states gives the general idea and the form, and may hold mistakes (2026-12-26). In that form, each
  arm takes a modifier and a height of its own. Rule 39 and the second note of the workbook give
  either dancer one at most, though 64 rows of the list do not. The drawing still holds one level
  and one modifier for each connection, and settles both of its hands. The couple model holds one
  for each arm.
- **Whether the two frames of `Left-to-left and Right-to-right` merge.** They differ in which arm
  lies over the other. A note of the workbook leans to one state, and asks for a clearer definition
  of a frame position first. The rotations of the workbook list the two apart. One frame would take
  a frame, its `cut` and four moves from the Explorer.
