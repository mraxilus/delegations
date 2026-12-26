## Describe frames couple can hold in partner dance and moves between them.
##
## Ontology has one state, `Frame`, and one relation, move between two
##     frames.
##   Everything else is derived from those: names, transitions and unfinished rotation axis.
##     So is audit of workbook from which model came.
##
## Notation gate is closed: partner dance has no canonical symbolic notation.
##   So plain names are only spelling used.
##
## Umbrella indexes and re-exports model's modules.
##   It forwards no symbol through documented one-liner.
##   Cost of re-exporting instead of forwarding: per-symbol docs live at
##       definitions, one hop away.  Accepted -- index below names that hop,
##       and forwarder layer would restate every signature to say it.
##
##   |--------------|----------------------------------------------------------------------|
##   | Module       | What It Holds                                                        |
##   |--------------|----------------------------------------------------------------------|
##   | `axle`       | rotation axis drawn as one line, with couple's frame states along it |
##   | `diagram`    | one frame drawn from above, for every place that shows one           |
##   | `frame`      | state: `Frame`, its laws, enumeration `FRAMES`, and its names        |
##   | `map`        | whole ontology as one picture: frames as places, moves as ways       |
##   | `motion`     | when drawing moves, so picture and page agree about it               |
##   | `rotation`   | unfinished rotation axis: twist, capacity, wraps and locks           |
##   | `spokes`     | only where couple are and where they can go next                     |
##   | `transition` | relation: moves, compound moves, and transitions between frames      |
##   | `workbook`   | workbook as data, audited against derived model and its own notes    |
##   |--------------|----------------------------------------------------------------------|
##
## Order of module bootstrapping, each module on one line naming all it imports:
##   frame -> transition
##   [frame, measure] -> rotation
##   [frame, rotation, transition] -> workbook
##   measure -> draw/geometry
##   [measure, rotation] -> draw/terms
##   draw/terms -> draw/style
##   `draw/[geometry, terms]` -> draw/pose
##   `draw/[geometry, pose, style, terms]` -> draw/body
##   `draw/[body, geometry, style, terms]` -> draw/route
##   `draw/[body, geometry, pose, route, style, terms]` -> draw/figure
##   [draw/[figure, pose, route, terms], frame, measure] -> draw/scene
##   [draw/[geometry, scene], frame, rotation] -> diagram
##   [diagram, draw/[style, terms], frame, measure, motion, transition] -> map
##   [diagram, draw/[geometry, style], frame, map, measure, motion, transition] -> spokes
##   [diagram, draw/style, map, motion, rotation] -> axle
##   `draw/` chain is indexed by its own umbrella-less imports.
##     It serves pages and Explorer directly, and is not re-exported here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./dance_ontology/[axle, diagram, frame, map, motion, rotation, spokes, transition, workbook]

# Re-export whole surface, so one import serves caller.
export axle, diagram, frame, map, motion, rotation, spokes, transition, workbook
