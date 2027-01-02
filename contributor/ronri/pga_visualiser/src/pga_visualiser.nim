## Visualise rigid geometric algebra objects and operations, for either front-end.
##
## Umbrella of shared core: everything here is reachable from browser and desktop alike.
## Nothing here knows which one is drawing (Article II.9).
##   Front-end owns window, input device and graphics API.
##   Core owns geometry, scene and every decision about where mark goes.
##   Facade re-exports coherent surface, so caller writes `import pga_visualiser` (Article I.6).
##     Caller then names no module that it happens to need today.
##
## Order of bootstrapping, by what each module needs before it, one line for each module:
##   Need nothing here:
##     euclid, format, message, motors, neighbourhood, objects, starfield, timings, wording.
##   [euclid, objects] -> boundary
##   euclid -> mesh
##   mesh -> ramp
##   [mesh, timings] -> exceedance
##   [boundary, mesh, timings] -> tessellate
##   [boundary, motors, tessellate] -> camera
##   [boundary, format, motors, tessellate] -> scene
##   [camera, scene] -> history
##   [boundary, camera, euclid, neighbourhood, objects, scene, starfield, tessellate]
##     -> orrery
##   [boundary, camera, euclid, scene, tessellate] -> picking
##   [boundary, scene, tessellate] -> storyboard
##   [boundary, camera, format, picking, scene, tessellate, wording] -> interaction
##   [boundary, camera, picking, tessellate] -> outline
##   [interaction, picking] -> fingers
##   [interaction, scene, wording] -> help
##   [outline, scene] -> selection
##   [boundary, camera, picking, scene, selection, tessellate] -> framing
##
##   |------------------|--------------------------------------------------------------|
##   | Module           | Holds                                                        |
##   |------------------|--------------------------------------------------------------|
##   | `objects`        | Point, line and plane as multivectors, and their shapes      |
##   | `euclid`         | Positions, directions, matrices, tolerance comparison        |
##   | `format`         | Magnitudes and coefficients as text, same on both backends   |
##   | `message`        | What each outcome says, and how long it stands               |
##   | `wording`        | Every word either front-end shows, once and keyed            |
##   | `ramp`           | Colour ramps, and where share of frame stands on them        |
##   | `neighbourhood`  | Nearby-star catalogue as data                                |
##   | `starfield`      | Wider sky, generated from SIMBAD                             |
##   | `timings`        | Frame clocks and their tallies                               |
##   | `exceedance`     | Curve of how often frame runs long: marks, bands and axis    |
##   | `boundary`       | Grid, axes and horizon that frame scene                      |
##   | `mesh`           | Records front-end uploads: ribbons, discs, domes, rings      |
##   | `tessellate`     | Objects into those records, at drawn extent                  |
##   | `motors`         | Rigid motions: turn, slide, screw, and their exp and log     |
##   | `camera`         | Orbit, dolly, pan, projection, screen placement              |
##   | `scene`          | Handles, labels, operations catalogue, save and load         |
##   | `history`        | Undo and redo over scene content                             |
##   | `orrery`         | Demo scenes at three sizes                                   |
##   | `picking`        | Which object pointer is over                                 |
##   | `storyboard`     | Scripted seeds and frames                                    |
##   | `interaction`    | Drags, taps and what release applies                         |
##   | `fingers`        | What fingers on view ask for, from landing to lift           |
##   | `outline`        | Selection rings, rails, comets and label placement           |
##   | `help`           | Rows front-end shows, and keys they name                     |
##   | `selection`      | What is picked, and revision that says so                    |
##   | `framing`        | Aiming camera at what was chosen                             |
##   |------------------|--------------------------------------------------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import ./pga_visualiser/[
  boundary, camera, euclid, exceedance, fingers, format, framing, help, history, interaction, mesh,
  message, neighbourhood, objects, orrery, outline, picking, ramp, scene, selection, starfield,
  storyboard, tessellate, timings, wording,
]

export
  boundary, camera, euclid, exceedance, fingers, format, framing, help, history, interaction, mesh,
  message, neighbourhood, objects, orrery, outline, picking, ramp, scene, selection, starfield,
  storyboard, tessellate, timings, wording
