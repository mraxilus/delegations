discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing $options $file"
matrix: "-d:release -d:teacher.modulus=5 -d:works.side=64 -d:works.points=400"
"""
## Verify that poster is picture of moment that frame shows, finer, however many parts draw it.
##   Page draws it as script and terminal as compiled program, so suite runs as both.
##   Reference of each law walks cells in order that no part uses, and writes map apart.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[complex, math, sequtils, unittest]

import ../src/works
import ../src/works/posters


const  #  Fix samples, and bounds of comparison with frame.
  MOMENTS = 3  ## Count moments of each picture that suite takes poster of.
  SECONDS_FRAME = 0.1  ## Give time of each frame, longest that lace takes at once.
  FRAMES = 25  ## Count frames between two moments, so lace stands between two rounds.
  TURN = 0.3  ## Turn colours by this before each moment.
  COUNTS_PARTS = [2, 3, 7, 300]  ## Count parts of each split; last one has parts with no row.
  FRAMES_STILL = 60  ## Count frames whose mean level stands beside that of poster.
  SHARE_LEVEL = 0.05  ## Bound difference of both means, as share of mean of frame.

var  #  Hold works in globals, since their size would cross stack.
  STUDIO_SUITE: Studio
  STUDIO_FRESH: Studio  ## Hold works that draw no frame.


iterator scenes(): Scene =
  ## Give each picture at few moments, with colours turned.
  for work in WorkDrawn.low..WorkDrawn.high:
    for _ in 1..MOMENTS:
      for _ in 1..FRAMES: STUDIO_SUITE.draw(work, SECONDS_FRAME, [], Form.Lean, false)
      STUDIO_SUITE.draw(work, 0, [TURN], Form.Lean, false)
      yield STUDIO_SUITE.toScene(work)

func counted(scene: Scene): Counts = scene.toParts(1)[0].countCells
  ## Count cells of poster in one part.


STUDIO_SUITE.prepare



suite "Posters":
  test "sum of parts is same poster, however many parts share it":
    for scene in scenes():
      let whole = scene.counted
      check whole.len == CELLS_POSTER
      check whole.anyIt(it > 0)
      for count in COUNTS_PARTS:
        var sum = newSeq[int32](CELLS_POSTER)
        for part in scene.toParts(count): sum.merge(part.countCells)
        check sum == whole
      check scene.draw == scene.toPixels(whole)


  test "poster of attractor counts each point where map takes it":
    for scene in scenes():
      if scene.work != Work.Attractor: continue
      let
        whole = scene.counted
        drift = STUDIO_SUITE.attractor.angle.toDrift  # Moment that frame shows.
      var expected = newSeq[int32](CELLS_POSTER)
      for i in countdown(POINTS_LIVE - 1, 0):
        var (x, y) = (initPoint(i).x, initPoint(i).y)
        for round in 1 .. ROUNDS_SETTLE + ROUNDS_LIT:
          (x, y) = (
            sin(drift.a * y) + drift.c * cos(drift.a * x),
            sin(drift.b * x) + drift.d * cos(drift.b * y),
          )
          if round > ROUNDS_SETTLE: inc expected[Point(x: x, y: y).cell(SIDE_POSTER)]
      check whole == expected
      check STUDIO_SUITE.attractor.sheet.palette == scene.palette
      check whole.foldl(a + int(b), 0) == POINTS_LIVE * ROUNDS_LIT


  test "cell of poster lies in cell of sheet under it":
    for i in 0..<POINTS_LIVE:
      var p = initPoint(i)
      for _ in 1 .. i mod ROUNDS_SETTLE: p.move(0.0.toDrift)
      let (fine, coarse) = (p.cell(SIDE_POSTER), p.cell)
      check fine div SIDE_POSTER div SCALE == coarse div SIDE
      check fine mod SIDE_POSTER div SCALE == coarse mod SIDE


  test "point of attractor leaves as much light on poster as in frame that stands still":
    STUDIO_SUITE.draw(Work.Attractor, 0, [], Form.Lean, false)
    let scene = STUDIO_SUITE.toScene(Work.Attractor)
    var frames = 0
    for _ in 1..FRAMES_STILL:
      STUDIO_SUITE.draw(Work.Attractor, 0, [], Form.Lean, false)
      for level in STUDIO_SUITE.attractor.sheet.levels: frames += int(level)
    let
      mean = frames / (FRAMES_STILL * CELLS)
      light = LEVELS_LIT * scene.counted.foldl(a + int(b), 0) / CELLS_POSTER  # Before last level.
    check abs(light - mean) < SHARE_LEVEL * mean


  test "poster of Julia set colours each cell by its turns, and stays same under half turn":
    for scene in scenes():
      if scene.work != Work.Julia: continue
      let
        whole = scene.counted
        pixels = scene.draw
        drift = STUDIO_SUITE.julia.angle.toConstant  # Moment that frame shows.
        c = complex(drift.real, drift.imaginary)
      for cell in countdown(CELLS_POSTER - 1, 0):
        var
          z = complex(
            place(cell mod SIDE_POSTER, SIDE_POSTER), place(cell div SIDE_POSTER, SIDE_POSTER)
          )
          turns = 0
        while turns < TURNS_MAX and abs2(z) < 4:
          z = z * z + c
          inc turns
        check whole[cell] == turns
        check pixels[cell] == STUDIO_SUITE.julia.sheet.palette[LEVELS_TURN*turns]
        check whole[cell] == whole[^(cell+1)]


  test "poster of lace shows each cell of frame as square":
    for scene in scenes():
      if scene.work != Work.Lace: continue
      let pixels = scene.draw
      for row in 0..<SIDE_POSTER:
        for column in 0..<SIDE_POSTER:
          let cell = (row div SCALE) * SIDE + column div SCALE
          check pixels[row*SIDE_POSTER+column] == STUDIO_SUITE.lace.sheet.pixels[cell]


  test "cell with more light than last level shows last colour, and none wraps round":
    let scene = STUDIO_SUITE.toScene(Work.Attractor)
    var counts = newSeq[int32](CELLS_POSTER)
    for cell, count in counts.mpairs: count = int32(cell)
    let pixels = scene.toPixels(counts)
    for cell, pixel in pixels:
      if cell * LEVELS_LIT < LEVELS_MAX: check pixel == scene.palette[cell*LEVELS_LIT]
      else: check pixel == scene.palette[LEVELS_MAX-1]


  test "picture that drew no frame gives no scene":
    STUDIO_FRESH.prepare
    expect AssertionDefect: discard STUDIO_FRESH.toScene(Work.Lace)
