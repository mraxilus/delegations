## Describe frames couple can hold in partner dance and moves between them.
##
## Ontology has one state, `Frame`, and one relation, move between two
## frames.
##   Everything else is derived from those: names, transitions, audit of workbook
##     from which model came, and unfinished rotation axis.
##
## Notation gate was evaluated and closed: partner dance has no canonical
## symbolic notation, so plain names are only spelling used.
##
## Umbrella indexes and re-exports model's modules rather than forwarding
## each symbol through documented one-liner.
##   Cost of re-exporting instead of forwarding: per-symbol docs live at
##     definitions, one hop away.  Accepted -- index comments below name that
##     hop, and forwarder layer would restate every signature to say it.
##
## Order of module bootstrapping, each module on one line naming all it imports:
##   frame -> transition
##   [frame, measure] -> rotation
##   [frame, transition] -> workbook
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
##   `draw/` chain is indexed by its own umbrella-less imports: it serves pages
##     and Explorer directly and is not re-exported here.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

## Draw rotation axis as one line, with couple's frame states along it.
import ./dance_ontology/axle
## Draw one frame from above, for every place that shows one.
import ./dance_ontology/diagram
## State: `Frame`, its laws, enumeration `FRAMES`, and its names.
import ./dance_ontology/frame
## Draw whole ontology as one picture: frames as places, moves as ways.
import ./dance_ontology/map
## Say when drawing moves, so picture and page agree about it.
import ./dance_ontology/motion
## Describe unfinished rotation axis: twist, capacity, wraps and locks.
import ./dance_ontology/rotation
## Draw only where couple are and where they can go next.
import ./dance_ontology/spokes
## Define relation: moves, compound moves, and transitions between frames.
import ./dance_ontology/transition
## Hold `base` sheet as data, and audit it against derived model.
import ./dance_ontology/workbook

## Re-export whole surface, so one import serves caller.
export axle, diagram, frame, map, motion, rotation, spokes, transition, workbook
