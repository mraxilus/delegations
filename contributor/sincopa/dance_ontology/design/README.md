# The rotation mark workbench

This directory holds the Reference, which draws the marks for rotation before the Explorer draws
them, and the rig viewer. The project stands behind both pages. The reasons are in
`../PROVENANCE.md`, under the rules of the drawing, the frame picture, the design workbench and the
prose of the pages.

**A check holds a drawing to a rule as it is written.** It does not show that a couple can dance
what the drawing shows. The frame states to trust are cells of the Reference that are approved,
modelled and confirmed. `CONFIRMED` in `reference_page.nim` names each confirmed cell.

## Pages

- `reference.html` lays out each frame state the project draws, card by card, for the Architect to
  rule on.
- `rig.html` plays the sweeps and stills that the body simulation recorded. Each sweep is planned
  at the band of its hold.

`../README.md` gives the address where each page is published.

## Build

```
nim r tools/build.nim pages      # checks every standing rule, then writes every page
nim r tools/build.nim rig        # records the sweeps the viewer plays: rig.json
nim r tools/build.nim modelled   # records which cards the simulation reaches: modelled.json
nim r tools/build.nim snapshots  # records what each ruled card is drawn as: snapshots_review.json
nim r tools/build.nim confirmed  # records each confirmed card's still: snapshots_confirmed.json
nim r tools/build.nim watched    # records the stills the C cards show: snapshots_watched.json
nim r tools/build.nim record     # records rig, modelled, answers and the report from one queue
nim r tools/build.nim floors     # prints how far the plan carries each rig sweep
nim r tools/build.nim shot       # builds the helper that screenshots a page
```

The build does not write a page whose checks fail. Each page is a product of the build, under
`build/`, and is not committed. The build reads what `rig`, `modelled`, `snapshots` and `confirmed`
record, and does not write it. Each verb that writes a JSON file is run by hand. `rig` and
`modelled` keep a stamp of the physics with what they record, and record nothing again when it is
the same.

No page reads `snapshots_watched.json`. A law of `../tests/suites/test_asks.nim` holds the stills to
it, and `watched` runs in the pull request that moves them.

## Rules

This section holds each rule that the Architect gave the drawing, in the words of the project. Code
cites a rule by its number, and `../PROVENANCE.md` says how the drawing follows each one. The first
paragraph under a number is the rule. The last one opens with what holds it: the check in
`checks.nim`, or the rule that replaces it, or nothing. A replaced rule stays in the list, so its
number does not move.

Where a rule allows two readings, the text under it gives the reading that the drawing follows. The
rules as they arrived stand in git, in `design/rules.nim` at commit `89a550f77`.

### Rule 1

The hands pass over the circle of a body only where they are held above.

Held by `checkRules` and `checkFrame`, for a connection with no level given. They read the whole
line of the connection, and not the two hands at its ends alone.

### Rule 2

A hand leaves its place at the side of the body only where a level is given.

Held by `checkRules`, which asks for a modifier too. A level alone does not say to which side the
hand goes.

### Rule 3

The places that a hand can take are measured from the way that its dancer faces, and not from the
page.

Held by `checkRules`.

### Rule 4

A high wrap and a low wrap go round to the front of the other hand.

Held by `checkRules`. The drawing sends the line round the front of the body.

### Rule 5

A low lock goes round the back of the body, to the back of the other hand.

Held by `checkRules`.

### Rule 6

The line of a high lock goes round the back of the body that is locked.

Retired by the Architect on 2026-10-22, because a high lock folds the arm in front, with the hand on
top of the same shoulder. The hand settles in the front slot of its own side. No rule sends its line
round a body, so the line takes the short way. `checkRules` holds the drawing to that.

### Rule 7

A lock or a wrap stands only where its line goes round the body for just under half of the
circumference, or for more. Without a line that goes round the body, a lock or a wrap makes no
sense.

Held by `checkRules`, for every lock and wrap but a high lock, which rule 41 frees. It also routes
each lock and wrap that the drawing allows at each whole degree that the follow turns.

### Rule 8

A connection held above takes no lock and no wrap. From above, it goes only to the upper wrap, or
back to the default place. The limits of the body are the cause.

Held by `checkRules` for its first sentence. No figure moves out of above, so nothing holds its
second one. The drawing reads the upper wrap as the high wrap. Nothing confirms that reading.

### Rule 9

A connection takes the colours of its two hands, which meet at its middle. The half of the lead is
in the deep shade.

Held by `checkRules`, for the two colours alone. Nothing reads off a figure that they meet at its
middle.

### Rule 10

The page of rotations shows only the turns that lead from one of its frame states to another. Each
of them is held high, on the assumption that a high turn makes no wrap and no lock.

Replaced by rule 17: a turn is drawn above, and not high.

### Rule 11

Turns add no frame hold and no frame position. They only join those that exist.

Held by `checkSingleTurns`, on the single-hand turns of the Reference.

### Rule 12

Hand to hand has three frame states that turns lead to.

Replaced. Rule 16 gives a single hold no end, and rules 28 and 31 make the chain of two hands seven
frame states long.

### Rule 13

The crossed pair, Left to left with Right to right, has four frame states. Two of them are left over
right and right over left. The other two add one more twist of the arms, one in each direction.

Replaced by rules 28 and 31: the crossed pair walks the same chain of seven as hand to hand.

### Rule 14

Turns are held high, so no arm goes round a body. The eye sees each twist as clearly as it sees the
cross.

Held by `checkSingleTurns`, which checks that nothing wraps a body. Rule 17 replaces its level: a
turn is drawn above. A crossing and its break say the twist, and never the side of the body that a
line passes.

### Rule 15

Each page of figures gives a still of each frame state that it derives. It also gives a moving
figure of each transition between two of them.

Held by `checkSingleTurns`.

### Rule 16

A hand that is held high turns without end, in either direction. So each of the four single holds
adds only its four facings, a quarter turn apart.

Held by `checkSingleTurns`, for a hand held above. Rule 17 replaces its level: a turn is drawn
above. A hand that turns without end stores nothing, so its facing is all of its frame state.

### Rule 17

Each turn is drawn above, and not high. A turn that is held high or low leads to wraps and locks,
and the drawing leaves those out for now.

Held by `checkSingleTurns` and `checkHandTurns`.

### Rule 18

A turn of the lead keeps its two stages. In the first, the lead turns, and the picture holds still.
In the second, the picture turns until the lead faces up again.

Held by `checkSingleTurns`.

### Rule 19

The drawing shows orbits, and not only axis turns.

Held by `checkSingleTurns` and `checkHandTurns`.

### Rule 20

An orbit keeps the bearing of the dancer who walks it. It adds no axis turn that would keep this
dancer faced to the other.

Replaced by rule 32.

### Rule 21

A moving figure shows the level above as a still does, because above is the only level in use now.

Held by `checkSingleTurns` and `checkHandTurns`.

### Rule 22

An arm does not settle on the mark of a hand that it does not join. It bends round every hand and
every chevron, so that it suggests no connection and hides no facing. While it moves, it may pass
over a mark smoothly, as in a whole turn.

Held by `checkSingleTurns`, on the turns of the Reference. The frame picture does not follow it
yet.

### Rule 23

A route is judged on its length and on its bends together. Fewer bends are better, and one bend is
best. Often a route with one bend is only a little longer.

Held by `checkSingleTurns`.

### Rule 24

A long smooth curve is better than a sharp corner. Often one gentle curve does the work of a route
with corners.

Held by `checkSingleTurns`.

### Rule 25

The lead holds one place in the picture as far as possible. So where the follow orbits, or the lead
turns on their own axis, the second stage does not move the result. Only an orbit by the lead needs
a way back to that place.

Held by `checkSingleTurns`, on the turns of the Reference.

### Rule 26

The second stage draws the eye less than the turn itself. It is quicker, or it uses another means
that good practice recommends.

Held by `checkSingleTurns`. The drawing makes it quicker.

### Rule 27

At each end of the twist, the arms make an overlapping box. The left arm of the lead lies over the
right at one end, and under it at the other. The arms cross twice, once near the lead and once near
the follow. A diamond stands open between the two crossings.

Held by `checkHandTurns`, for crossings that alternate. Rule 28 replaces the diamond it drew with
one measured off the pose. An end of the twist can be an end of the chain, or one of the two
crossings. The drawing holds both: the arm on top changes from one crossing to the next, and from
one end of the chain to the other.

### Rule 28

A moving figure moves smoothly, and does not jump between finished pictures of the diamond. The half
turns between the two outer frame states are frame states too. There the partners face the same way,
and the arms make a cross over the heads. It looks as left over right does where the partners stand
Face-to-face.

Held by `checkHandTurns`.

### Rule 29

A moving figure shows the same breaks as the stills. It follows which arm is over and which is
under, so no arm is drawn in the wrong order.

Held by `checkHandTurns`.

### Rule 30

The chain of turns has ends, and the diamonds are its ends. A double diamond past them is not
allowed.

Held by `checkHandTurns`. Rule 31 puts the ends a half turn further out, at the swans. A swan is one
straight connection with the other round it, and so it is no double diamond.

### Rule 31

Hand to hand and the crossed pair are one pattern, a half turn apart. Hand to hand is neutral where
the partners stand Face-to-face. The crossed pair is neutral where one partner faces away, so that
both face the same way. That is between left over right and right over left. Hand to hand has one
more half turn at both ends, as the crossed pair has.

Held by `checkHandTurns`, on the whole chain of hand to hand, and on the two swans of the crossed
pair.

### Rule 32

An orbit does not keep the bearing of the dancer who walks it. The side that faces the centre stays
toward the centre. Otherwise, a half turn by orbit does not equal a half turn on the axis.

Held by `checkSingleTurns` and `checkHandTurns`.

### Rule 33

The swan is tighter, so that it reads better. The hatch of the level above holds still on its mark
while the mark moves.

Held by `checkSingleTurns` and `checkHandTurns`, for the hatch alone. Rule 35 sets the swan.

### Rule 34

The hatch is right. The swan goes back to its older width, because the tighter one looks worse.

Replaced by rule 35.

### Rule 35

The swan is tight again, since both widths had the same fault. The arm that goes round lies closer
to the straight one, and its curve is simpler and smoother, with no sharp corner.

Held by `checkHandTurns`, for the curve alone. The width of the swan is set by eye.

### Rule 36

Above: the joined hands are above the top of the head. High: they are above the shoulders, and below
the top of the head. Low: they are below the shoulders.

The workbench does not check it. The simulation reports levels in its words, through
`../simulation/words.nim`. The Architect gave these bounds on 2026-12-26.

### Rule 37

Lock: the arm of a dancer is bent behind their own back when low, or to the shoulder of the same arm
when high. The couple enter a low lock from low alone, because of the limits of the body and for
safety.

The workbench does not check it. The Architect gave the high lock its shape on 2026-10-22: the arm
folds at the elbow, with the elbow in front of the shoulder. The hand rests on top of the same
shoulder. The simulation reports a hand behind its own back as a lock, and a high lock can end with
the hand slightly behind the neck.

### Rule 38

Wrap: the arm of a dancer is crossed round the front of their own body. It goes under the other arm
of that dancer when low, and over it when high.

The workbench does not check it. It does not draw the crossing with the other arm yet. The
simulation reports a hand across the front of its own body as a wrap.

### Rule 39

The list of combinations of two hands gives each dancer one modifier at most, so a couple has two at
most over their four hands. A combination with two modifiers for one dancer stays out until someone
needs it.

The workbench does not check it. The drawing holds one level and one modifier for each connection,
and not for each arm. `../tests/suites/test_workbook.nim` audits the list of the Architect against
this rule, and counts the rows that break it.

### Rule 40

In half-closed, with Left to left held low, a half turn to the left makes a wrap. A whole turn to
the right makes a lock.

The workbench does not check it. The rule does not say who turns. The model counts the turn of the
follow less the turn of the lead (`../src/dance_ontology/rotation.nim`). It gives a wrap at a half
and a lock at a whole, either way, so its answer is the same whoever turns.
`../tests/suites/test_rotation.nim` holds the model to that. `../simulation/verdicts.md` gives what
the simulation finds for Left to left held low, turned from face to face.

### Rule 41

The second sentence of rule 7, which asks for a line round the body, binds every lock and wrap but a
high lock.

Held by `checkRules`. The drawing reads a high lock as free of the arc in the first sentence of rule
7 too. The check draws one on each single hold at each quarter turn of the follow. It prints how
many of them hug less than rule 7 asks, and at which arcs. The check of rule 7 routes a high lock at
each whole degree that the follow turns, with each other lock and wrap.

## Layout

The drawing is in `../src/dance_ontology/draw/`, because the Explorer draws these marks too. The
workbench imports it from there.

```
../src/dance_ontology/draw/
  terms.nim     what a drawing of a couple is made of: sides, levels, holds
  geometry.nim  scalars and vectors, in the conventions of the drawing
  style.nim     the palette, and the width of a connection
  pose.nim      the couple in world coordinates, and each way to rotate them
  body.nim      one dancer: circle, chevron, spots, hands
  route.nim     a connection, routed as a taut string round two bodies
  figure.nim    whole pictures, still and moving
  scene.nim     each of the Explorer's frames
```

```
design/
  checks.nim             each standing rule, checked on every build
  parts.nim              each figure the Reference places, keyed by name
  page.nim               the style sheet and wrapper the Reference and the rig viewer share
  reference_page.nim     reference.html, and which cards are approved and confirmed
  marks.nim              checks and builds reference.html
  plain.nim              reads prose, and holds it to the two countable rules
  font_faces.nim         the font faces each page embeds
  asks.nim               what each card of the Reference asks of the body simulation
  modelled.nim           which cards the simulation reaches: modelled.json
  record.nim             every recording, asked from one queue of jobs
  stamps.nim             the stamp each recording keeps of what gave it
  floors.nim             how far the plan carries each rig sweep over the crown, printed
  rig.nim                the planned sweeps and the stills the viewer plays: rig.json
  rig_recording.nim      where rig.json is kept, for each reader that compiles no engine
  rig_page.nim           rig.html
  rig_view.nim           the viewer, which draws what the engine collides
  twins.nim              each reflected twin still, mirrored from the still it names
  watch.nim              the stills the C cards show, as watched: snapshots_watched.json
  drawn.nim              where each point of the world lands on the viewer's canvas
  shot.nim               a screenshot of one page, light and dark
  render.nim             each page wrapped as the publish host serves it, for `drive`
```
