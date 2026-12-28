## Draw one picture again as poster: `SCALE` times as many cells to side as sheet of frame has.
##   Poster takes longer than frame may, so nobody draws it in one.
##     Page draws it in worker, beside picture that plays on, and terminal on each core at once.
##   Umbrella `works.nim` leaves this module out, so program that draws poster imports it by name.
##     Reason: project that wants no poster then deletes it, and `works.nim` stays as it is.
##   Work splits in parts that share nothing, and sum of their counts is poster.
##     Count of cell is whole number, so sum is same for each count of parts, and in each order.
##
##   |-----------|--------------------------------|--------------------------------------|
##   | Work      | Count of cell                  | Part takes                           |
##   |-----------|--------------------------------|--------------------------------------|
##   | Attractor | points that landed in it       | each point whose number it is due    |
##   | Julia     | turns of its own start         | each row that it is due              |
##   | Lace      | level of cell of sheet over it | each row that it is due              |
##   |-----------|--------------------------------|--------------------------------------|
##
##   Lace knows its cells alone, so poster shows each as square of `SCALE` by `SCALE` pixels.
##   Cost: attractor of poster forms at drift that stands still, where that of frame drifts on.
##     So its cells are finer, and its figure is that of one moment.
##   Cost: each part holds counts of whole poster, i.e. 16 MB at side of 2,048.

{.experimental: "strictFuncs".}

import std/strformat

import ./[attractor, faults, julia, pictures, studios]


const  #  Fix size of poster, and points of attractor in it.
  SCALE* = 4
    ## Count cells of poster along side of one cell of sheet.
    ##   Four makes each poster take many frames, which is what it shows, and file stay below 4 MB.
  SIDE_POSTER* = SCALE * SIDE  ## Count cells along one side of poster.
  CELLS_POSTER* = SIDE_POSTER * SIDE_POSTER
  ROUNDS_SETTLE* = 32  ## Count rounds of map before point leaves its first light, as frame does.
  ROUNDS_LIT* = 256
    ## Count rounds in which each point leaves light.
    ##   Each point then adds 4 of 255 levels, so faint line is smooth; twice as many take twice
    ##       as long.
  LEVELS_LIT* = 64 * SCALE * SCALE div ROUNDS_LIT
    ## Give level for each point that landed in cell, so point leaves as much light as in frame.
    ##   Point in each frame holds cell of sheet at level 64: its glow is 256, eight times over,
    ##       and level is glow by 32.
    ##   Cost: line finer than cell of sheet gathers its light in fewer cells, which reach last
    ##       level, so rest of that light is lost.

type  #  Define what poster is drawn from, and its counts.
  Scene* = object  ## Define all that one picture is drawn from, as value that worker can take.
    work*: WorkDrawn
    angle*: float  ## Hold place on path of drift, in whole turns; lace has none.
    palette*: Palette  ## Hold colour of each level, as person turned it.
    levels*: seq[uint8]  ## Hold level of each cell of sheet for lace, and nothing for others.

  Part* = object  ## Define one part of work, out of all parts.
    scene*: Scene
    number*, count*: int

  Counts* = seq[int32]  ## Define count of each cell of poster, row by row.


func toScene*(studio: var Studio, work: WorkDrawn): Scene =
  ## Take all that picture of work is drawn from, as it stands now.
  ##   Scene shares nothing with studio, so picture plays on while poster is drawn.
  ##   Picture must have drawn frame, since lace colours its levels there.
  result.work = work
  result.palette = studio.sheet(work).palette
  doAssert result.palette[1] != 0,
    &"Picture should draw frame before its poster; got none of `{work}`."
  case work
  of Work.Attractor: result.angle = studio.attractor.angle
  of Work.Julia: result.angle = studio.julia.angle
  of Work.Lace: result.levels = @(studio.lace.sheet.levels)


func toParts*(scene: Scene, count: int): seq[Part] =
  ## Split poster in so many parts.
  for number in 0..<count: result.add Part(scene: scene, number: number, count: count)



#[ Parts ]#

func scatter(counts: var Counts, part: Part) =
  ## Count where points of part land, once each point has settled on figure.
  let drift = part.scene.angle.toDrift
  for i in countup(part.number, POINTS_LIVE - 1, part.count):
    var p = initPoint(i)
    for _ in 1..ROUNDS_SETTLE: p.move(drift)
    for _ in 1..ROUNDS_LIT:
      p.move(drift)
      inc counts[p.cell(SIDE_POSTER)]


func countCells*(part: Part): Counts =
  ## Count cells of part; each cell that other part is due stays 0.
  result.setLen(CELLS_POSTER)
  case part.scene.work
  of Work.Attractor: result.scatter(part)
  of Work.Julia:
    let c = part.scene.angle.toConstant
    for row in countup(part.number, SIDE_POSTER - 1, part.count):
      let y = row.place(SIDE_POSTER)
      for column in 0..<SIDE_POSTER:
        result[row*SIDE_POSTER+column] = int32(turnsLean(column.place(SIDE_POSTER), y, c))
  of Work.Lace:
    for row in countup(part.number, SIDE_POSTER - 1, part.count):
      for column in 0..<SIDE_POSTER:
        result[row*SIDE_POSTER+column] =
          int32(part.scene.levels[(row div SCALE)*SIDE+column div SCALE])


func merge*(counts: var Counts, others: Counts) =
  ## Add counts of other part to these, cell by cell.
  ##   Name is no `add`, since `add` of sequence puts one behind other.
  for cell, count in others: counts[cell] += count



#[ Pixels ]#

func toPixels*(scene: Scene, counts: Counts): seq[uint32] =
  ## Give colour of each cell of poster, from counts of all parts.
  let levels_count = case scene.work  # Levels for each one that cell counts.
    of Work.Attractor: LEVELS_LIT
    of Work.Julia: LEVELS_TURN
    of Work.Lace: 1
  result.setLen(CELLS_POSTER)
  for cell, count in counts:
    result[cell] = scene.palette[min(int(count)*levels_count, LEVELS_MAX-1)]


func draw*(scene: Scene): seq[uint32] =
  ## Give colours of whole poster, drawn as one part, for program that has one core to give.
  scene.toPixels(Part(scene: scene, number: 0, count: 1).countCells)
