# dance_ontology

The words that this project uses for itself. The Architect agreed each one before it was
written. The language is proposed one theme at a time, and a term is written here only once
it is agreed.

## Standards

The root glossary holds the default standards. This project selects four of its own, one for each
language that its pages are written in.

- **HTML Standard**, WHATWG, Living Standard: `html`, the markup of each page.
- **Scalable Vector Graphics (SVG) 2**, W3C, Candidate Recommendation, 2018: `svg`, the markup of
  each picture.
- **CSS Snapshot 2024**, W3C, Group Note, 2025: `css`, the style sheets of each page.
- **ECMAScript 2026 Language Specification**, Ecma International, ECMA-262, 17th edition, 2026:
  `js`, the language of each script that Nim compiles.

## Language

**Lead**:
The dancer whose hands and side are named first, written capitalised.
_Avoid_: leader, man, he, him, his

**Follow**:
The dancer whose hands and side are named second, written in lower case.
_Avoid_: follower, woman, she, her, hers

**Connection**:
A hand of the Lead that holds a hand of the Follow, named by the two hands, such as
`Left to right`.
_Avoid_: grip, link, contact, handhold

**Frame**:
The overall concept of connection between two dancers.
_Avoid_: embrace, shape, position, hold, state

**Frame hold**:
Which hands are connected.
_Avoid_: hold, grip, connections

**Frame position**:
The manner and orientation in which hands are connected. That is facing, which the entry below
names, twist in quarter turns clockwise or anticlockwise, and shorthands such as over and
under.
_Avoid_: orientation, manner, posture

**Facing**:
Which side each dancer turns to the other: face, starboard, back or port. It is named by the side
of the Lead and then the side of the Follow, such as `Face-to-port`, so sixteen names cover sixteen
states.
_Avoid_: orientation, direction, front, Pillion, Sidecar

**Port**:
The left side of a dancer, when it is turned to the other. It names a side of a body, and never a
hand.
_Avoid_: left side, left shoulder

**Starboard**:
The right side of a dancer, when it is turned to the other. It names a side of a body, and never
a hand.
_Avoid_: right side, right shoulder

**Face-to-face**:
The facing where each dancer looks at the other.
_Avoid_: facing, front-to-front, opposed, closed

**Back-to-back**:
The facing where each dancer has their back to the other.
_Avoid_: reversed, apart, turned away, back to front

**Frame state**:
One specific unique instance of a frame hold and a frame position, grip aside.
_Avoid_: posture, configuration, instance

**Mirror twin**:
A frame hold that is another seen in a mirror. Each connection is on the other arm, and the
twist turns the other way.
_Avoid_: mirror pair, counterpart, opposite hold

**Grip**:
The manner in which the Lead holds the hand of the Follow, such as a palm grip or a finger
grip. It is part of a frame position, but no frame state depends on it. Two frames that
differ only in grip are one frame state. It is defined so that the word is not overloaded.
_Avoid_: hold, grasp, handhold, contact point

**Free**:
The frame hold with no hands connected.
_Avoid_: empty, neutral, apart

**Move**:
A change of exactly one connection.
_Avoid_: primitive, step, change

**Collect**:
The move that adds a connection.
_Avoid_: take, grab, catch

**Drop**:
The move that removes a connection.
_Avoid_: release, let go, flick

**Compound move**:
Two moves that a lead leads as one. They change which hands are held, and not how many.
_Avoid_: compound, combination, combo, macro, sequence

**Transition**:
A chain of moves from one frame state to another. Where several exist, the Explorer offers the
shortest.
_Avoid_: route, path, sequence, walk

**Level**:
The height a connection is carried at: low, high or above.
_Avoid_: height, tier, zone

**Modifier**:
What a wound arm ends in: a wrap or a lock.
_Avoid_: blocker, decoration, variant, way

**Twist**:
Stored rotational tension between the pair, which is the rotation of the Follow less the
rotation of the Lead. The agreed count is in quarter turns clockwise or anticlockwise, and the
chain measures the same quantity as a real number of turns. Discrete and continuous are one
concept at two grains.
_Avoid_: wind, rotation, tension, turns

**Low**:
A connection whose joined hands are below the shoulders, about the torso.
_Avoid_: waist, hip

**High**:
A connection whose joined hands are above the shoulders, and below the top of the head.
_Avoid_: chest, shoulder level

**Above**:
A connection whose joined hands are above the top of the head, on the axis that the couple turn
about. It is the one level that carries no modifier, because there is nothing there to wind around.
_Avoid_: overhead, upper, top, crown

**Wrap**:
An arm crossed around the front of its own body, under its other arm when low, over it when
high.
_Avoid_: hug, coil, cuddle

**Lock**:
An arm bent behind its own back when low, or to the shoulder of the same arm when high. A
low lock is entered only from a frame state held low, for safety.
_Avoid_: pin, twist, hammerlock

**Open**:
An arm that lies on neither face of its own body, so it carries no modifier. It says nothing
about the twist. An arm is open at many twists, and a pair in a neutral twist may carry two
wrapped arms.
_Avoid_: free, clear, straight, unwound

**Turn**:
A dancer who rotates, about their own axis or round their partner.
_Avoid_: rotation, spin, revolution

**Manner of turn**:
Which of the four ways the couple can turn. Two are the Follow on their own axis, and the
Lead on theirs. Two are the Follow in orbit of the Lead, and the Lead in orbit of the Follow.
Each one is a
dancer paired with an axis turn or an orbit. "Way" is kept for clockwise against
anticlockwise.
_Avoid_: way of turning, way, mode, style

**Clockwise**:
The way round that a turn goes when it goes the way the hands of a clock do, seen from
above. It is named from above rather than from either dancer, so it means one thing whichever
of them turns.
_Avoid_: cw, right, forward, with the clock

**Anticlockwise**:
The other way round, seen from above.
_Avoid_: acw, ccw, counterclockwise, left, backward

**Axis turn**:
A turn about the own axis of the dancer, while the partner stands still.
_Avoid_: axis, spin, pivot, solo turn

**Orbit**:
A turn walked round the partner. Whichever side faces the centre keeps facing it, so the
walker turns as far as they travel.
_Avoid_: circle, walk-around, revolution

**Compound turn**:
Two turns danced as one: an orbit with a counter-turn danced into it, so the walker keeps
their own bearing.
_Avoid_: compound, bearing-keeping orbit, locked orbit

**Chain**:
The seven arrangements that two held hands pass through under whole turns, a half turn
apart: swan, diamond, cross, neutral, cross, diamond, swan. It is a chain with ends, and
never a cycle.
_Avoid_: cycle, ring, ladder

**Neutral**:
The twist where nothing is wound, which is the middle of the chain. The pair stands in a neutral
twist, as it stands in a cross twist or a diamond twist.
_Avoid_: open, unwound, zero, twist neutral

**Rest**:
The facing at which a frame hold stands in a neutral twist. Turns are counted from it.
_Avoid_: origin, zero facing, start facing

**Cross**:
Half a turn from neutral, where the pair crosses once.
_Avoid_: x, half box

**Diamond**:
A whole turn from neutral, where the pair crosses twice with a diamond between.
_Avoid_: box, double cross

**Swan**:
A turn and a half from neutral, at either end of the chain. One connection is straight,
and the other snakes around it.
_Avoid_: double box, triple cross, coil

**Explorer**:
The browser page that offers exactly the moves that the ontology derives, so a move it does
not derive cannot be danced.
_Avoid_: validator, app, demo, viewer

**Reference**:
The browser page that lays out each frame state that the project draws, card by card, for the
Architect to rule on. In its general sense, the word names a source that a check holds work to,
such as the workbook.
_Avoid_: card review, review page

**Chevron**:
The mark at the centre of a dancer that says which way they face.
_Avoid_: arrow, nose, pointer, tick

**Rig**:
Every measurement that the simulation stands on: girths, heights, arm lengths, joint ranges and
hand bands, each one with its source.
_Avoid_: body model, skeleton, anthropometry

**Degree of freedom**:
One way in which a joint of the arm moves between two ends, such as the bend of the elbow.
`Dof` names one in code.
_Avoid_: axis, motion, movement

**Pose**:
Where every joint of a held arm is. A search finds the most comfortable arrangement that
holds, and nobody draws it by hand.
_Avoid_: posture, configuration, arm position

**Discomfort**:
How close the worst joint of a pose is to its limit: nought comfortable, one at the edge.
_Avoid_: strain, stress, effort, spent

**Block**:
Where a turn stops, because a body or a twist blocks it: no small move holds, and no reachable
pose does.
_Avoid_: stuck, limit, failure, ceiling

**Band**:
The height range where the simulation holds a level. In code the three are `Torso`, `Neck` and
`Crown`, named for the part of the body at each height, for low, high and above.
_Avoid_: level, zone, tier

**Face**:
The front of a head, from brow to chin, which every arm keeps clear of. A font face, and the
side in a facing name such as `Face-to-port`, are other senses kept in their own places.
_Avoid_: visage, mask, countenance

**Sweep**:
One hold at one level, turned each way until something stops it.
_Avoid_: scan, ramp, survey

**Walk**:
The engine carrying the arms through a turn from one distance, one moment at a time.
_Avoid_: rollout, trial, playback

**Path**:
A planned turn, with one pose for each moment (`plan.Path`).
_Avoid_: trajectory, course, itinerary

**Style**:
One of the sixteen settings that the planner tries for a turn (`plan.Style`).
_Avoid_: manner, mode, strategy

**Verdict**:
What the simulation says of a pose or a turn: the report, and the line of the rig viewer.
_Avoid_: ruling, decision, judgement

**Stamp**:
The stamp of a recording: the short code of the source that made it. The stamp of the charter
keeps the meaning that the root glossary gives it.
_Avoid_: hash, checksum, fingerprint


### Review

**Sheet**:
A table that the Architect gives as a source, such as the states of the workbook.
_Avoid_: tab, worksheet, review sheet

**Cell**:
A cell of a sheet, or the slot on a page that copies it. The matrix of the Explorer says matrix
cell in full.
_Avoid_: box, square, field

**Badge**:
One of the two marks that each cell carries: the ruling of the Architect, and the reading of the
simulation. The reading is modelled, unconfirmed or not modelled.
_Avoid_: tag, sticker, stamp

**Approved**:
The ruling of the Architect that a card is drawn right.
_Avoid_: kept, accepted, passed, confirmed

**Rejected**:
The ruling of the Architect that a card is ruled out.
_Avoid_: dropped, struck, discarded

**Changes requested**:
The ruling of the Architect that a card shows the right frame state in a wrong drawing, with what
to change.
_Avoid_: `mend`, repair, patch, redo

**Snapshot**:
The record of what a card showed as it was ruled on, confirmed or watched. A check compares the card
with it later. The files `design/snapshots_*.json` hold them.
_Avoid_: fixture, pin, golden file


### Drawing

**Hasse diagram**:
Every frame hold stacked by how much is held, free at the foot and both hands at the head.
It fixes every axis that the drawings read down.
_Avoid_: tower, lattice, graph, tree, ladder

**Reach**:
The drawn line of one connection, in the inks of its two hands.
_Avoid_: span, arm length

**Route**:
A drawn connection, laid as a taut string round the bodies from one hand to the other
(`draw/route.nim`).
_Avoid_: path, track, wire
