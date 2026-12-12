## Hold viewer, which puts each capsule on canvas by what `drawn` says, to what browsers do.

{.experimental: "strictFuncs".}

import std/[strformat, strutils, unittest]

import ../../design/drawn
from ../../simulation/vector import SCALE_BODY
from ../../src/dance_ontology/measure import `=~`, TOLERANCE_ABS


const SAMPLES_LIGHT = 10 * LEVELS  ## Set lights sampled from nought to one: ten for each step.



suite "Internal: Capsule on canvas":
  test "capsule of no length is put down as disc, never as stroke of no length":
    #  Draw sphere as disc: it is capsule whose two ends are one point, and face is one.
    #    Stroke of no length with round caps is drawn as disc by one browser and as nothing by
    #      another: on Architect's phone every hand vanished, forearms ending 118 mm short of where
    #      they were joined, measured 2026-09-18 on A07, when palm was sphere too.
    #    Disc is drawn by every browser.
    let sphere: Spot = (0.039, 0.211, 0.995)
    check drawnAs(sphere, sphere) == Drawn.Disc
    check drawnAs(sphere, (0.108, 0.244, 1.020)) == Drawn.Stroke


  test "capsule whose ends part by rounding alone is put down as disc":
    #  Read length of capsule at tolerance, at scale of body (Article IV.5).
    #    `drawnAs` compared two computed ends exactly, so sphere whose ends parted by last bit
    #      was put down as stroke of no length, which one browser draws as nothing.
    #    Each end stands half tolerance off, and twice tolerance off, of sphere's centre, at each
    #      axis: half is disc, twice is stroke.
    let sphere: Spot = (0.039, 0.211, 0.995)
    for axis in 0..2:
      for (scale, drawn) in [(0.5, Drawn.Disc), (2.0, Drawn.Stroke)]:
        var off = [sphere.x, sphere.y, sphere.z]
        off[axis] += scale * TOLERANCE_ABS * SCALE_BODY
        checkpoint(&"axis `{axis}`, scale `{scale}`")
        check drawnAs(sphere, (off[0], off[1], off[2])) == drawn


  test "capsule hanging beside another is painted behind it where it is behind":
    #  Answer Architect, on viewer from near overhead: z ordering is messed up at some
    #    angles.
    #    Whole capsule was ordered by depth of its nearer end, so upper arm hanging from shoulder
    #      above torso's top was painted over torso all way down, and its lower half showed through
    #      torso's silhouette (A05).
    #    Painted in pieces, each by its own depth, arm's lower pieces go under
    #      torso's top and its shoulder end stays over it.
    let
      framing: Framing = ([0.0, 0.0, 1.1], 1.0)
      trunk = (a: (0.0, 0.0, 0.925), z: (0.0, 0.0, 1.235))
      arm = (a: (0.0, 0.15, 1.35), z: (0.0, 0.15, 1.05))
      order = drawOrder([trunk, arm], 0.0, 1.2, framing)
    proc place(capsule: int, height: float): int =
      ## Find where in order piece of `capsule` nearest `height` is painted.
      var best = Inf
      for i, piece in order:
        if piece.capsule != capsule: continue
        let offset = abs((piece.a.z + piece.z.z) / 2.0 - height)
        if offset < best:
          best = offset
          result = i
    check place(1, 1.07) < place(0, 1.22)
    check place(1, 1.33) > place(0, 1.22)


  test "each body is lit from its own front":
    #  Answer Architect: see facing easily, without chevrons on floor and lines at
    #    shoulder height.
    #    Side of body toward where dancer faces is lighter than other side, body facing eye is
    #      lighter than one facing away, and colour between shade and light is mixed by that much.
    let across: Seen = (x: 1.0, y: 0.0, depth: 0.0)
    check litAt(across, 1.0) > litAt(across, -1.0)
    check litAt(across, 1.0) > litAt(across, 0.0)
    check litAt((x: 0.0, y: 0.0, depth: 1.0), 0.0) > litAt((x: 0.0, y: 0.0, depth: -1.0), 0.0)
    check litAt((x: 0.0, y: 0.0, depth: 1.0), 0.0) =~ 1.0  # Computed, so through tolerance (IV.5).
    check litAt((x: 0.0, y: 0.0, depth: -1.0), 0.0) =~ 0.0  # At scale of light, which is one.
    check mixColours("#000000", "#ffffff", 0.0) == "rgb(0, 0, 0)"
    check mixColours("#000000", "#ffffff", 1.0) == "rgb(255, 255, 255)"
    check mixColours("#102030", "#ffffff", 0.5) == "rgb(136, 144, 152)"


  test "each step of shades is colour mixed there, and each light between is within one unit":
    #  Hold table viewer paints body from, mixed once for each scheme, to mix it stands for.
    #    Light between two steps takes nearer one, so channel can round one unit other way.
    #    Pairs are shade and light of both schemes, as `design/page` sets them, then black to
    #      white, whose channels part most.
    proc channels(colour: string): array[3, int] =
      ## Read each channel of `rgb(r, g, b)`.
      let parts = colour[4..^2].split(", ")
      for k in 0..2: result[k] = parseInt(parts[k])
    for (dark, light) in [("#9d968b", "#e2ddd5"), ("#33313a", "#7d7889"), ("#000000", "#ffffff")]:
      let shades = initShades(dark, light)
      for step in 0..LEVELS:
        check shades[step] == mixColours(dark, light, step / LEVELS)
      for sample in 0..SAMPLES_LIGHT:
        let
          lit = sample / SAMPLES_LIGHT
          picked = channels(shades[level(lit)])
          exact = channels(mixColours(dark, light, lit))
        for k in 0..2:
          check abs(picked[k] - exact[k]) <= 1

    # Land on exact mix where steps are one unit each, black to white, so nearer step is taken.
    let greys = initShades("#000000", "#ffffff")
    for sample in 0..SAMPLES_LIGHT:
      let lit = sample / SAMPLES_LIGHT
      check greys[level(lit)] == mixColours("#000000", "#ffffff", lit)


  test "light runs across each piece, never along it":
    #  Guard against bands torso showed, lit along facing's image on screen as it fell: each
    #    piece's gradient was centred on its own middle, and where facing's image
    #    ran along piece, one piece's light end met next piece's dark end.
    #    Facing is taken across piece alone, its part along piece dropped.
    let
      along: Seen = (x: 0.0, y: 1.0, depth: 0.0)
      across = lightAcross((x: 0.6, y: 0.8, depth: 0.0), along)
    check across.x =~ 0.6
    check across.y =~ 0.0
    let whole = lightAcross((x: 0.6, y: 0.8, depth: 0.0), (x: 0.0, y: 0.0, depth: 0.0))
    check whole == (x: 0.6, y: 0.8, depth: 0.0)
