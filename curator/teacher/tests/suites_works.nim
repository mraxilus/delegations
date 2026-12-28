## Verify laws of four works, and that no planted fault changes what work draws.
##   Reference of each law is written apart from code under test, as chain of `⊕` for lace.
##   Most stubs take sheet of 128 cells to side, so each fault runs through every round of lace.
##     Stub `test_works_page.nim` takes sheet and points of page, in C alone.
##   Last tests hold that tallier names each fault, by count and never by time.
##     Reason: count is same on each machine, and time is not (IX.12).
##     Import counts while program runs, and `isGap` lists each fault that it misses.
##       `test_works_inspected.nim` holds that inspection names each of those.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options, random, sequtils, unittest]

import pkg/tallier

import ../app/counts
import ../src/[teacher, works]


when defined(js):
  var  #  Hold what suite counts on page, in wraps of routines that page calls.
    COPIES {.exportc.} = 0  ## Count copies that page takes, each with all that it holds.
    ARRAYS {.exportc.} = 0  ## Count typed arrays that page builds.

  {.emit: """
  const copy_plain = nimCopy;
  let depth_copy = 0;
  nimCopy = function (target, source, kind) {
    if (depth_copy === 0) COPIES += 1;
    depth_copy += 1;
    try { return copy_plain(target, source, kind); } finally { depth_copy -= 1; }
  };
  for (const name of ["Float64Array", "Uint32Array", "Uint8Array"]) {
    globalThis[name] = new Proxy(globalThis[name], {
      construct(kind, given) { ARRAYS += 1; return new kind(...given); }
    });
  }
  """.}
else:
  import std/strutils


const  #  Fix samples, and frames of each comparison.
  SAMPLES = 2_000  ## Count random points and colours of each law.
  SECONDS_FRAME = 0.1  ## Give time of each frame, longest that lace takes at once.
  FRAMES = 30  ## Count frames of attractor, of Julia set and of each fault alone.
  FRAMES_LACE = int((ROUND_LAST - ROUND_FIRST + 4) * SECONDS_ROUND / SECONDS_FRAME)
    ## Count frames that take lace past its last round, and three rounds on.
  GLOW_MAX = 100_000  ## Bound glow that test puts in cell, past brightest level.
  FRAMES_FADED = 120
    ## Count frames that take such glow to ground, since each one takes eighth of it.
  FRAMES_STACKED = 8
    ## Count frames of each stack of faults, since one of them takes up to half second at page.
  FRAMES_COUNTED = 4  ## Count frames whose copies and arrays suite counts.
  TEXTS_FEW = 2_000
    ## Count texts of each search that suite repeats, fewest that give each query chosen one.
  STACKS_RANDOM = 8  ## Count random sets of faults that suite plants beside all at once.
  FAULTS_COPYING = {Fault.Copied, Fault.Grown, Fault.Hoarded}
    ## Hold faults that copy; copy under any other one is fault that nobody planted.
  MOVES_LEAST = 5
    ## Count moves of list that grows from empty to items of any work, by factor at each move.
  MEASURE_MOVES = when defined(useMalloc): Measure.Allocations else: Measure.Copies
    ## Name what counts such move, since C library moves its blocks unseen.
  IS_HELD_KNOWN = not (defined(js) or defined(useMalloc))
    ## Say whether memory comes from allocator of Nim, which alone says what program holds.
    ##   Same allocator hides its blocks from tallier, so each build has one count that other lacks.

type Sign {.pure.} = enum  ## Define what names fault: count of tallier that passes its lean one.
  Copy  ## Say that stage copied more.
  Move  ## Say that stage copied `MOVES_LEAST` times more, as list does that grows step by step.
  Block  ## Say that stage took more blocks of memory, or arrays on page.
  Held  ## Say that stage left more memory held.
  Step  ## Say that stage took more steps.
  Run  ## Say that stage ran more often.
  Added  ## Say that stage ran, and never runs in lean frame.

const LUT_SIGN_BY_FAULT: array[Fault.low..Fault.Hoarded, Sign] = [
  Fault.Copied: Sign.Copy,
  Fault.Built: Sign.Block,
  Fault.Grown: Sign.Move,
  Fault.Filled: Sign.Step,
  Fault.Called: Sign.Step,  # Import counts no calls, so each work is gap here.
  Fault.Overrun: Sign.Step,
  Fault.Repeated: Sign.Step,
  Fault.Unchanged: Sign.Step,
  Fault.Searched: Sign.Step,
  Fault.Unread: Sign.Added,
  Fault.Clocked: Sign.Run,
  Fault.Bursting: Sign.Run,
  Fault.Hoarded: when IS_HELD_KNOWN: Sign.Held else: Sign.Copy,
]
  ## Hold sign that names each fault.


func isGap(work: Work, fault: Fault): bool =
  ## Tell whether no count of import names fault in work.
  case fault
  of Fault.Built: IS_HELD_KNOWN  # Nim takes that memory where no import sees it.
  of Fault.Called: true  # Import counts no call that compiler leaves.
  of Fault.Copied: work == Work.Julia and not defined(js)  # gcc removes that copy.
  of Fault.Filled: work == Work.Texts  # C writes zeros inline, with no call and no loop.
  else: false


func signs(lean, other: Counts): set[Sign] =
  ## Read signs of fault from counts of its frames, beside those of lean ones.
  for stage in StageShown.low..StageShown.high:
    let (before, after) = (lean[stage], other[stage])
    if after.runs > 0 and before.runs == 0: result.incl Sign.Added
    elif after.runs > before.runs: result.incl Sign.Run
    if after.steps.get(0) > before.steps.get(0): result.incl Sign.Step
    if after.whole(Measure.Copies) > before.whole(Measure.Copies): result.incl Sign.Copy
    if after.whole(MEASURE_MOVES) >= before.whole(MEASURE_MOVES) + MOVES_LEAST:
      result.incl Sign.Move
    if after.whole(Measure.Allocations) > before.whole(Measure.Allocations): result.incl Sign.Block
    if after.whole(Measure.BytesHeld) > before.whole(Measure.BytesHeld): result.incl Sign.Held


func `=~`(a, b: float): bool = abs(a - b) <= 1e-9 * max(1.0, max(abs(a), abs(b)))
  ## Compare numbers within tolerance of rounding.

func `=~`(a, b: Colour): bool = a.red =~ b.red and a.green =~ b.green and a.blue =~ b.blue
  ## Compare colours light by light.


iterator coloursRandom(): Colour =
  ## Yield random colours, first of them black, white and each pure light.
  for colour in [Colour(), Colour(red: 1, green: 1, blue: 1), Colour(red: 1), Colour(green: 1),
      Colour(blue: 1)]:
    yield colour
  for _ in 0..<SAMPLES: yield Colour(red: rand(1.0), green: rand(1.0), blue: rand(1.0))


var STUDIO_SUITE: Studio  ## Hold works in global, since their size would cross stack.

randomize(0)


proc prepareAnew(work: WorkDrawn) =
  ## Bring one work back to its opening, and leave rest of studio as it stands.
  case work
  of Work.Attractor:
    STUDIO_SUITE.attractor.reset
    STUDIO_SUITE.attractor.prepare
  of Work.Julia:
    STUDIO_SUITE.julia.reset
    STUDIO_SUITE.julia.prepare
  of Work.Lace:
    STUDIO_SUITE.lace.reset
    STUDIO_SUITE.lace.prepare


iterator stacks(): Faults =
  ## Yield all faults of work at once, then random sets of them.
  yield FAULTS_WORK
  for _ in 0..<STACKS_RANDOM:
    var faults: Faults
    for fault in FAULTS_WORK:
      if rand(1) == 0: faults.incl fault
    yield faults

iterator stacksAndPairs(): Faults =
  ## Yield no fault, each one alone, each two, then stacks.
  yield {}
  for first in FAULTS_WORK:
    for last in FAULTS_WORK:
      if last >= first: yield {first, last}
  for faults in stacks(): yield faults



suite "Sheet":
  test "turn of colour keeps sum of its lights, and whole turn brings it back":
    for colour in coloursRandom():
      let turned = colour.turned(rand(1.0))
      check turned.red + turned.green + turned.blue =~ colour.red + colour.green + colour.blue
      check colour.turned(1) =~ colour
      check colour.turned(0.3).turned(-0.3) =~ colour  # inverse


  test "grey stays as it is under each turn":
    for _ in 0..<SAMPLES:
      let
        light = rand(1.0)
        grey = Colour(red: light, green: light, blue: light)
      check grey.turned(rand(1.0)) =~ grey


  test "palette turns each colour of ramp as `turned` does":
    var
      ramp: Ramp
      palette: Palette
      level = 0
    for colour in coloursRandom():
      ramp[level] = colour
      level = (level + 1) mod LEVELS_MAX
    for turn in [0.0, 0.2, 0.5, 0.9]:
      palette.turnTo(ramp, turn)
      check palette[0] == ramp[0].toPixel
      for level in 1..<LEVELS_MAX: check palette[level] == ramp[level].turned(turn).toPixel


  test "ground never turns":
    STUDIO_SUITE.reset
    STUDIO_SUITE.prepare
    for work in Work.Attractor..Work.Lace:
      let ground = STUDIO_SUITE.sheet(work).palette[0]
      STUDIO_SUITE.draw(work, SECONDS_FRAME, [0.37], {}, false)
      check STUDIO_SUITE.sheet(work).palette[0] == ground


  test "ramp leads evenly from stop to stop":

    func even(share: float): float = share
      ## Leave place of level as it is.

    const ramp = constructRamp(
      [Stop(place: 0, code: "000000"), Stop(place: 0.5, code: "ff0000"),
          Stop(place: 1, code: "ffffff")],
      even
    )
    for level in 0..<LEVELS_MAX:
      let place = level / (LEVELS_MAX - 1)
      check ramp[level].red =~ min(2 * place, 1)
      check ramp[level].green =~ max(2 * place - 1, 0)
      check ramp[level].blue =~ max(2 * place - 1, 0)


  test "frame of no time moves nothing, and still turns colours":
    STUDIO_SUITE.reset
    STUDIO_SUITE.prepare
    for work in Work.Attractor..Work.Lace:
      for _ in 0..<FRAMES: STUDIO_SUITE.draw(work, SECONDS_FRAME, [], {}, false)
      let (levels, pixels) = (STUDIO_SUITE.sheet(work).levels, STUDIO_SUITE.sheet(work).pixels)
      for faults in stacks(): STUDIO_SUITE.draw(work, 0, [], faults, false)
      check STUDIO_SUITE.sheet(work).pixels == pixels
      STUDIO_SUITE.draw(work, 0, [0.3], {}, false)
      check STUDIO_SUITE.sheet(work).levels == levels
      check STUDIO_SUITE.sheet(work).pixels != pixels


  test "each work opens on picture that has formed":

    proc countLit(work: WorkDrawn): int =
      ## Count cells of work above ground.
      STUDIO_SUITE.sheet(work).levels.countIt(it > 0)

    STUDIO_SUITE.reset
    STUDIO_SUITE.prepare
    for work in Work.Attractor..Work.Lace:
      STUDIO_SUITE.draw(work, 0, [], {}, false)
      let lit = float(countLit(work))
      for _ in 0..<FRAMES: STUDIO_SUITE.draw(work, SECONDS_FRAME, [], {}, false)
      check lit > 0.5 * float(countLit(work))


  test "census counts cells at each level":
    STUDIO_SUITE.reset
    STUDIO_SUITE.prepare
    for work in Work.Attractor..Work.Lace:
      for _ in 0..<FRAMES: STUDIO_SUITE.draw(work, SECONDS_FRAME, [], {}, true)
      for level in 0..<LEVELS_MAX:
        let counted = STUDIO_SUITE.sheet(work).census[level]
        check counted == STUDIO_SUITE.sheet(work).levels.count(uint8(level))



suite "Attractor":
  test "each point lands inside sheet, wherever drift stands":
    for i in 0..<SAMPLES:
      let drift = toDrift(i / SAMPLES)
      var p = Point(x: rand(-3.0..3.0), y: rand(-1.65..1.65))
      for _ in 0..<8:
        p.move(drift)
        check abs(p.x) <= 1 + abs(drift.c)
        check abs(p.y) <= 1 + abs(drift.d)
        check p.cell in 0..<CELLS


  test "point moves by both equations from its old place":
    for _ in 0..<SAMPLES:
      let
        drift = rand(1.0).toDrift
        (x, y) = (rand(-3.0..3.0), rand(-1.65..1.65))
      var p = Point(x: x, y: y)
      p.move(drift)
      check p.x =~ sin(drift.a * y) + drift.c * cos(drift.a * x)
      check p.y =~ sin(drift.b * x) + drift.d * cos(drift.b * y)


  test "𝑥 runs along row of sheet, and 𝑦 down its column":
    for _ in 0..<SAMPLES:
      let
        p = Point(x: rand(-3.0..3.0), y: rand(-1.65..1.65))
        q = Point(x: rand(-3.0..3.0), y: rand(-1.65..1.65))
        (cell, cell_x, cell_y) = (p.cell, Point(x: q.x, y: p.y).cell, Point(x: p.x, y: q.y).cell)
      check cell div SIDE == cell_x div SIDE
      check cell mod SIDE == cell_y mod SIDE
      if p.x < q.x: check cell <= cell_x
      if p.y < q.y: check cell <= cell_y


  test "glow loses eighth in each frame, and fades to ground once its points left":
    var work: Attractor
    work.prepare
    for _ in 0..<FRAMES: work.draw(SECONDS_FRAME, [], {})
    check max(work.sheet.levels) > 0
    work.bound = 0
    for glow in work.glow.mitems: glow = int32(rand(GLOW_MAX))
    for _ in 0..<FRAMES_FADED:
      let glow_before = work.glow
      work.draw(SECONDS_FRAME, [], {})
      for cell in 0..<CELLS:
        check work.glow[cell] == glow_before[cell] - glow_before[cell] div 8
        check int(work.sheet.levels[cell]) == min(int(glow_before[cell]) div 32, LEVELS_MAX - 1)
    check max(work.sheet.levels) == 0


  test "drift comes back after whole turn":
    let (before, after) = (toDrift(0.2), toDrift(1.2))
    check before.a =~ after.a
    check before.b =~ after.b
    check before.c =~ after.c
    check before.d =~ after.d



suite "Julia":
  test "level of each cell counts turns of its own start, with no use of symmetry":

    func turnsReference(z, c: Complex): int =
      ## Count turns of 𝑧 ↦ 𝑧² + 𝑐 from whole numbers, one new 𝑧 at time.
      var z = z
      while result < TURNS_MAX and z.real * z.real + z.imaginary * z.imaginary < 4:
        z = Complex(
          real: z.real * z.real - z.imaginary * z.imaginary + c.real,
          imaginary: 2 * z.real * z.imaginary + c.imaginary
        )
        inc result

    var work: Julia
    work.prepare
    work.draw(SECONDS_FRAME, [], {})
    let c = work.angle.toConstant
    for row in 0..<SIDE:
      for column in 0..<SIDE:
        let turns = turnsReference(Complex(real: column.place, imaginary: row.place), c)
        check int(work.sheet.levels[row*SIDE+column]) == 2 * turns



suite "Lace":

  func woven(grid: Grid): Grid =
    ## Give next round of grid by chain of `⊕`, over cells whose neighbours stand on sheet.
    for row in 1 ..< SIDE - 1:
      for column in 1 ..< SIDE - 1:
        let cell = row * SIDE + column
        result[cell] = uint8(
          (Step(grid[cell]) ⊕ Step(grid[cell-1]) ⊕ Step(grid[cell+1]) ⊕
              Step(grid[cell-SIDE]) ⊕ Step(grid[cell+SIDE])).position
        )


  test "round equals chain of ring sums":
    var grid, next: Grid
    for cell in grid.mitems: cell = uint8(rand(MODULUS - 1))
    next.weave(grid, HALF - 2)
    let reference = grid.woven
    for row in 2 ..< SIDE - 1:
      for column in 2 ..< SIDE - 1:
        check next[row*SIDE+column] == reference[row*SIDE+column]


  test "wide rounds open lace where its rounds one by one lead":
    var walked, opened, spare: Grid
    walked[HALF*SIDE+HALF] = 1
    for _ in 1..ROUND_FIRST: walked = walked.woven
    opened.open(spare)
    check walked == opened


  test "lace opens again after last round, and each round between equals its walk":
    var
      work: Lace
      spare: Grid
      rounds = 0
    work.prepare
    var reference = work.gridNow
    for _ in 0..<FRAMES_LACE:
      let round_before = work.round
      work.draw(SECONDS_FRAME, [], {})
      if work.round == round_before: continue
      inc rounds
      if work.round == ROUND_FIRST: reference.open(spare)
      else: reference = reference.woven
      check work.gridNow == reference
    check rounds > ROUND_LAST - ROUND_FIRST + 1  # opened again


  test "fade leads each cell from its step in round before to its step now":
    var work: Lace
    work.prepare
    for _ in 0..<FRAMES_LACE:
      let (round_before, grid_before) = (work.round, work.gridNow)
      work.draw(SECONDS_FRAME, [], {})
      if work.round == round_before: continue
      for cell in 0..<CELLS:
        let (before, now) = (int(grid_before[cell]), int(work.gridNow[cell]))
        check int(work.sheet.levels[cell]) == before * MODULUS + now


  test "colour of cell goes from step before to step now, slow at both ends":

    func light(pixel: uint32, place: int): int = int(pixel shr (8 * place) and 0xff)
      ## Read one light of pixel, i.e. red, green or blue.

    var
      work: Lace
      seconds = 0.0  # Time since round came, as suite counts it.
    work.prepare
    for _ in 0..<40:
      work.draw(SECONDS_FRAME, [], {})
      seconds += SECONDS_FRAME
      if seconds >= SECONDS_ROUND: seconds -= SECONDS_ROUND
      let share = 3 * (seconds / SECONDS_ROUND)^2 - 2 * (seconds / SECONDS_ROUND)^3
      for before in 0..<MODULUS:
        for now in 0..<MODULUS:

          template colour(before, now: int): uint32 = work.sheet.palette[before*MODULUS+now]
            ## Alias colour of pair; pair of one step twice has colour of that step.

          for place in 0..2:
            let (first, last) = (colour(before, before).light(place), colour(now, now).light(place))
            check abs(float(colour(before, now).light(place)) -
                (float(first) + float(last - first) * share)) <= 1


  test "lace takes at most one round in any second, however long frame lasts":
    for seconds in [1 / 240, 1 / 60, 0.1, 5.0]:  # 5 s, i.e. page that slept
      var
        work: Lace
        seconds_since = SECONDS_ROUND  # Time that viewer saw since last round.
      work.prepare
      for _ in 0..<int(20 / min(seconds, SECONDS_FRAME_MAX)):
        let round_before = work.round
        work.draw(seconds, [], {})
        seconds_since += seconds
        if work.round == round_before: continue
        check seconds_since >= 1  # WCAG 2.2, criterion 2.3.1
        seconds_since = 0



suite "Texts":
  when defined(js):
    test "search finds each text that holds query":
      skip()  # Program in terminal alone searches texts, so page never compiles them.
  else:
    test "search finds each text that holds query, with case ignored":
      var work = initTexts()
      for query in ["rose", "ROSE", "t", "007", "madder sp", "", "no such text"]:
        work.draw([query], {})
        var
          found = 0
          rows: seq[int]
        for place in 0..<work.bound:
          if query.toLowerAscii notin work.text(place).toLowerAscii: continue
          inc found
          if rows.len < ROWS_MAX: rows.add place
        check work.found == found
        check work.rows == rows



suite "Faults":

  proc countDrawn(work: WorkDrawn, turns: openArray[float], faults: Faults): Counts =
    ## Count what few frames of work do, from its opening on, with same turns before each.
    var tally: Tally[Stage]
    prepareAnew(work)

    template timed(name: Stage, steps: untyped) = tally.stageCounted(name, steps)
      ## Run stage under tally, and count its steps.

    tally.start
    for _ in 1..FRAMES_COUNTED:
      tally.run: STUDIO_SUITE.drawStaged(work, SECONDS_FRAME, turns, faults, false, timed)
    tally.stop
    tally.takeCounts(Unit.Run)


  when not defined(js):  # Program in terminal alone searches texts.
    proc countSearched(faults: Faults): Counts =
      ## Count what few rounds of search do, from its opening on.
      var
        texts = initTexts(TEXTS_FEW)
        tally: Tally[Stage]

      template timed(name: Stage, steps: untyped) = tally.stageCounted(name, steps)
        ## Run stage under tally, and count its steps.

      tally.start
      for _ in 1..FRAMES_COUNTED: tally.run: texts.drawStaged(["r", "ro", "ros"], faults, timed)
      tally.stop
      tally.takeCounts(Unit.Run)


  test "no planted fault changes picture, and no stack of faults does":

    proc checkSame(work: WorkDrawn; frames: int; faults_at: proc (frame: int): Faults) =
      ## Hold that faults of each frame leave picture as lean frame draws it.
      var lean {.global.}, other {.global.}: Studio
      lean.reset
      other.reset
      lean.prepare
      other.prepare
      for frame in 0..<frames:
        let
          faults = faults_at(frame)
          turns = (if frame mod 5 == 0: @[0.01, 0.02, -0.005] else: @[])
        lean.draw(work, SECONDS_FRAME, turns, {}, false)
        other.draw(work, SECONDS_FRAME, turns, faults, false)
        if lean.sheet(work).pixels == other.sheet(work).pixels: continue
        checkpoint "Faults `" & $faults & "` of `" & $work & "` change frame `" & $frame & "`."
        fail()
        break

    let alone = toSeq(FAULTS_WORK).mapIt({it})
    for work in Work.Attractor..Work.Lace:
      for faults in alone: checkSame(work, FRAMES, proc (frame: int): Faults = faults)
      for faults in stacks(): checkSame(work, FRAMES_STACKED, proc (frame: int): Faults = faults)

      # Take another fault in each frame, as person who picks them does, through each round of lace.
      checkSame(
        work,
        (if work == Work.Lace: FRAMES_LACE else: FRAMES),
        proc (frame: int): Faults = alone[frame mod alone.len]
      )


  test "each stage counts steps that its loops take, under each pair of faults and each stack":
    # Count is worked out here from what work shows, from its bounds and from its faults.
    for work in WorkDrawn.low..WorkDrawn.high:
      for faults in stacksAndPairs():
        prepareAnew(work)

        template times(fault: Fault): int = ord(fault in faults)
          ## Give 1 where fault is planted, and 0 else.

        for frame in 1..FRAMES_COUNTED:
          let turns = newSeq[float](frame mod 2)  # Person turns colours in every other frame.
          var steps: array[Stage, int]

          template counted(stage: Stage, steps_stage: untyped) = steps[stage] += steps_stage
            ## Add steps of stage to those of frame.

          STUDIO_SUITE.drawStaged(work, SECONDS_FRAME, turns, faults, false, counted)
          var expected: array[Stage, int]
          let
            answers = 1 + Fault.Bursting.times * turns.len  # Each turn, and frame itself.
            zeros = 16 * Fault.Filled.times  # Numbers of wide value.

          # Expect walk of attractor and Julia set, whose faults stand there.
          case work
          of Work.Attractor:
            let points = (1 + 2 * Fault.Overrun.times) * POINTS_LIVE  # Third of list is live.
            expected[Stage.Light] = POINTS_LIVE + CELLS
            expected[Stage.Compute] =
              1 + points * (1 + zeros + Fault.Repeated.times + Fault.Grown.times)
          of Work.Julia:
            let halves = 1 + Fault.Repeated.times  # Lower half takes same turns.
            var turns = 0
            for cell in 0 ..< CELLS div 2:
              turns += int(STUDIO_SUITE.julia.sheet.levels[cell]) div LEVELS_TURN
            if Fault.Overrun in faults: turns = TURNS_MAX * (CELLS div 2)
            expected[Stage.Compute] =
              answers * halves * (turns + (zeros + Fault.Grown.times) * (CELLS div 2))
          of Work.Lace:  # No round comes so soon, so only fault pairs both grids.
            expected[Stage.Compute] = Fault.Unchanged.times * (2 * STUDIO_SUITE.lace.reach + 1)^2

          # Expect shading, where faults of lace stand, and search of palette of each work.
          let
            is_part = work == Work.Lace and Fault.Overrun notin faults
            first = (if is_part: HALF - STUDIO_SUITE.lace.reach else: 0)
            last = (if is_part: HALF + STUDIO_SUITE.lace.reach else: SIDE - 1)
          var shaded = (last - first + 1)^2
          if work == Work.Lace:
            shaded *= 1 + Fault.Built.times + Fault.Filled.times + Fault.Repeated.times +
              Fault.Grown.times
          if Fault.Searched in faults:
            for row in first..last:  # Search compares each level up to that of cell.
              for cell in row * SIDE + first .. row * SIDE + last:
                shaded += int(STUDIO_SUITE.sheet(work).levels[cell]) + 1
          let colours =
            if work == Work.Lace: answers * MODULUS^2  # Colours fade in each frame.
            elif turns.len > 0 or Fault.Unchanged in faults: answers * LEVELS_MAX
            else: 0
          expected[Stage.Colour] = colours + answers * shaded
          if Fault.Unread in faults: expected[Stage.Census] = LEVELS_MAX + CELLS
          checkpoint "Faults `" & $faults & "` of `" & $work & "` count `" & $steps & "`."
          check steps == expected


  test "round of lace counts cells that it walks, and other frames count none":
    var
      work: Lace
      rounds = 0
      is_opened = false  # Tell whether lace opened again in last round.
    work.prepare
    for _ in 0..<FRAMES_LACE:
      var steps = 0

      template counted(stage: Stage, steps_stage: untyped) =
        ## Keep steps of round alone.
        let steps_counted = steps_stage
        if stage == Stage.Compute: steps = steps_counted

      let round_before = work.round
      work.drawStaged(SECONDS_FRAME, [], {}, counted)
      if work.round == round_before:
        check steps == 0
        continue
      inc rounds
      if work.round > round_before:
        let widest = (if is_opened: ROUND_LAST else: work.round)  # Clears thread of last round too.
        check steps == 2 * (2 * widest + 1)^2  # Each cell is woven once, and paired once.
        is_opened = false
        continue
      is_opened = true

      # Count wide rounds that open lace again, one by one, then pairs of cells of both grids.
      var
        expected = CELLS + (2 * ROUND_LAST + 1)^2
        (rounds_left, distance, reach) = (ROUND_FIRST, 1, 0)
      while rounds_left > 0:
        for _ in 1 .. rounds_left mod MODULUS:
          expected += CELLS + (2 * reach + 1)^2
          reach += distance
        rounds_left = rounds_left div MODULUS
        distance *= MODULUS
      check steps == expected
    check rounds > ROUND_LAST - ROUND_FIRST


  test "search counts texts that it tests, and places that it compares":
    when defined(js): skip()  # Program in terminal alone searches texts.
    else:
      for faults in stacksAndPairs():
        var
          work = initTexts(TEXTS_FEW)
          steps: array[Stage, int]

        template times(fault: Fault): int = ord(fault in faults)
          ## Give 1 where fault is planted, and 0 else.

        template counted(stage: Stage, steps_stage: untyped) = steps[stage] += steps_stage
          ## Add steps of stage to those of round.

        work.drawStaged(["r", "ro", "ros"], faults, counted)
        let
          chosen = work.bound div TEXTS_CHOSEN
          texts = (1 + 2 * Fault.Overrun.times) * work.bound  # Third of list is live.
          # Chosen text is found at its own place, and each other one compares every place.
          compared = chosen * (texts - chosen) + chosen * (chosen + 1) div 2
          searches = 1 + 2 * Fault.Bursting.times  # Three letters, or last one alone.
        var expected: array[Stage, int]
        expected[Stage.Compute] = searches * (
          1 + texts * (1 + Fault.Repeated.times + Fault.Grown.times) +
          compared * Fault.Searched.times + (work.bound + chosen) * Fault.Unchanged.times
        )
        if Fault.Unread in faults:
          for place in 0..<work.bound: expected[Stage.Census] += work.text(place).len
        checkpoint "Faults `" & $faults & "` of texts count `" & $steps & "`."
        check steps == expected


  test "faults compound: walk that goes too far takes each other fault of its items along":

    proc countSteps(work: Work, faults: Faults): int =
      ## Count steps of one frame after turn of colours and one after none, or of one search.
      var steps = 0

      template counted(stage: Stage, steps_stage: untyped) = steps += steps_stage
        ## Add steps of each stage.

      if work in WORKS_DRAWN:
        prepareAnew(work)
        for turns in [@[0.0], @[]]:
          STUDIO_SUITE.drawStaged(work, SECONDS_FRAME, turns, faults, false, counted)
      else:
        when not defined(js):  # Program in terminal alone searches texts.
          var texts = initTexts(TEXTS_FEW)
          texts.drawStaged(["r", "ro"], faults, counted)
      steps

    for work in Work:
      when defined(js):
        if work notin WORKS_DRAWN: continue
      let lean = countSteps(work, {})
      var added: array[Fault, int]  # Steps that each fault adds where it stands alone.
      for fault in FAULTS_WORK: added[fault] = countSteps(work, {fault}) - lean
      checkpoint "Faults of `" & $work & "` add `" & $added & "` steps one by one."
      check countSteps(work, FAULTS_WORK) - lean > added.sum

      # Each two faults add up at least, so neither one hides other.
      for first in FAULTS_WORK:
        for last in FAULTS_WORK:
          if last <= first: continue
          checkpoint "Faults `" & $first & "` and `" & $last & "` of `" & $work & "`."
          check countSteps(work, {first, last}) - lean >= added[first] + added[last]


  test "copy grows with walk that goes too far":

    func bytesCopied(counts: Counts): int =
      ## Add bytes that each stage copied in one run.
      for stage in StageShown.low..StageShown.high:
        result += counts[stage].whole(Measure.BytesCopied)

    for work in [Work.Attractor, Work.Lace]:
      let
        copied = countDrawn(work, [], {Fault.Copied}).bytesCopied
        both = countDrawn(work, [], {Fault.Copied, Fault.Overrun}).bytesCopied
      checkpoint "Walk of `" & $work & "` copies `" & $copied & "` bytes, then `" & $both & "`."
      check countDrawn(work, [], {Fault.Overrun}).bytesCopied == 0
      check both > copied

    # Julia set copies start of each cell, so its walk goes too far over mirrored cells.
    when defined(js):  # gcc removes that copy.
      let
        copied = countDrawn(Work.Julia, [], {Fault.Copied}).bytesCopied
        both = countDrawn(Work.Julia, [], {Fault.Copied, Fault.Repeated}).bytesCopied
      check both == 2 * copied
    else:
      let
        copied = countSearched({Fault.Copied}).bytesCopied
        both = countSearched({Fault.Copied, Fault.Overrun}).bytesCopied
      check countSearched({Fault.Overrun}).bytesCopied == countSearched({}).bytesCopied
      check both > 2 * copied


  test "walk of attractor that goes too far moves points that nobody draws":
    prepareAnew(Work.Attractor)
    let points = STUDIO_SUITE.attractor.points
    for faults in [Faults({}), {Fault.Overrun}]:
      STUDIO_SUITE.draw(Work.Attractor, SECONDS_FRAME, [], faults, false)
      for i in POINTS_LIVE..<POINTS_MAX:
        let has_moved = STUDIO_SUITE.attractor.points[i].x != points[i].x
        if has_moved == (Fault.Overrun in faults): continue
        checkpoint "Point `" & $i & "` past bound, under `" & $faults & "`."
        fail()
        break


  test "search of chosen list for each text alone grows faster than texts":
    when defined(js): skip()  # Program in terminal alone searches texts.
    else:

      proc countSteps(faults: Faults, live: int): int =
        ## Count steps of one frame over so many texts.
        var
          work = initTexts(live)
          steps = 0

        template counted(stage: Stage, steps_stage: untyped) = steps += steps_stage
          ## Add steps of each stage.

        work.drawStaged(["rose"], faults, counted)
        steps

      for faults in stacksAndPairs():
        let growth = countSteps(faults, 2 * TEXTS_FEW) / countSteps(faults, TEXTS_FEW)
        checkpoint "Faults `" & $faults & "` grow by `" & $growth & "` where texts double."
        check (growth > 3) == (Fault.Searched in faults)


  test "two faults alone copy on page, and lean frame copies nothing":
    when not defined(js): skip()  # Tallier counts copies of C, in last tests of this suite.
    else:
      STUDIO_SUITE.reset
      STUDIO_SUITE.prepare

      proc countCopies(work: WorkDrawn, faults: Faults): int =
        ## Count copies that `FRAMES_COUNTED` frames of work take.
        COPIES = 0
        for _ in 0..<FRAMES_COUNTED: STUDIO_SUITE.draw(work, SECONDS_FRAME, [], faults, false)
        COPIES

      for work in Work.Attractor..Work.Lace:
        for fault in [Fault.Copied, Fault.Grown]:
          check countCopies(work, {fault}) >= FRAMES_COUNTED

        # Hold all others at once, but for hoarded one, whose kept state is copy too.
        for faults in [{}, FAULTS_WORK - FAULTS_COPYING]:
          let copies = countCopies(work, faults)
          checkpoint "Faults `" & $faults & "` of `" & $work & "` take `" & $copies & "` copies."
          check copies == 0


  test "storage for each item alone builds arrays on page, and lean frame builds none":
    when not defined(js): skip()  # Tallier counts blocks of C, in last tests of this suite.
    else:
      STUDIO_SUITE.reset
      STUDIO_SUITE.prepare

      proc countArrays(work: WorkDrawn, faults: Faults): int =
        ## Count typed arrays that `FRAMES_COUNTED` frames of work build.
        let turns: seq[float] = @[]  # Kept here, since `[]` in call is array too.
        ARRAYS = 0
        for _ in 0..<FRAMES_COUNTED: STUDIO_SUITE.draw(work, SECONDS_FRAME, turns, faults, false)
        ARRAYS

      for work in Work.Attractor..Work.Lace:
        check countArrays(work, {Fault.Built}) > SIDE
        for faults in [{}, FAULTS_WORK - {Fault.Built, Fault.Copied, Fault.Hoarded}]:
          # Copy builds too.
          let arrays = countArrays(work, faults)
          checkpoint "Faults `" & $faults & "` of `" & $work & "` build `" & $arrays & "` arrays."
          check arrays == 0


  test "hoarded states go once their fault does":
    when not IS_HELD_KNOWN: skip()  # Neither node nor C library says what program holds.
    else:
      STUDIO_SUITE.reset
      STUDIO_SUITE.prepare
      for work in Work.Attractor..Work.Lace:
        STUDIO_SUITE.draw(work, SECONDS_FRAME, [], {}, false)
        let occupied = getOccupiedMem()
        for _ in 0..<FRAMES:
          STUDIO_SUITE.draw(work, SECONDS_FRAME, [], {Fault.Hoarded}, false)
        check getOccupiedMem() > occupied + CELLS
      let hoarded = getOccupiedMem()
      STUDIO_SUITE.draw(Work.Attractor, SECONDS_FRAME, [], {}, false)
      check getOccupiedMem() < hoarded - (Work.Lace.ord + 1) * CELLS


  test "no planted fault changes result of search, and no stack of faults does":
    when defined(js): skip()  # Program in terminal alone searches texts.
    else:
      for faults in stacksAndPairs():
        var
          lean = initTexts(TEXTS_FEW)
          other = initTexts(TEXTS_FEW)
        for queries in [@["r", "ro", "ros", "rose"], @["Teal"], @["9", "99"], @[]]:
          lean.draw(queries, {})
          other.draw(queries, faults)
          checkpoint "Faults `" & $faults & "` of texts change result."
          check other.found == lean.found
          check other.found_chosen == lean.found_chosen
          check other.rows == lean.rows


  test "count of steps is most of any round, and absent where some round took none":
    var tally: Tally[Stage]
    tally.start
    for steps in [5, 7, 6]:
      tally.run:
        tally.stageCounted(Stage.Compute, steps)
        tally.stageCounted(Stage.Light, (if steps == 7: 0 else: steps))
        tally.stageCounted(Stage.Keep, 0)
    tally.stop
    let counts = tally.takeCounts(Unit.Run)
    check counts[Stage.Compute].steps == some(7)
    check counts[Stage.Light].steps.isNone
    check counts[Stage.Keep].steps.isNone
    check counts[Stage.Light].runs == 1


  test "profiler names each planted fault, alone and inside stack of all":

    for work in WorkDrawn.low..WorkDrawn.high:
      var alone, inside: array[Fault.low..Fault.Hoarded, set[Sign]]
      # Fault of events shows only where colours turn, and fault of unchanged parts where none does.
      for turns in [@[0.1, -0.1], @[]]:
        let (lean, whole) = (countDrawn(work, turns, {}), countDrawn(work, turns, FAULTS_WORK))
        for fault in FAULTS_WORK:
          alone[fault].incl signs(lean, countDrawn(work, turns, {fault}))
          inside[fault].incl signs(countDrawn(work, turns, FAULTS_WORK - {fault}), whole)
        check signs(lean, countDrawn(work, turns, {})) == {}  # Counts move for fault alone.
      for fault in FAULTS_WORK:
        checkpoint "Fault `" & $fault & "` of `" & $work & "` gives signs `" & $alone[fault] &
          "`, and inside stack `" & $inside[fault] & "`."
        check (LUT_SIGN_BY_FAULT[fault] in alone[fault]) != isGap(work, fault)
        check (LUT_SIGN_BY_FAULT[fault] in inside[fault]) != isGap(work, fault)
        if fault notin FAULTS_COPYING: check Sign.Copy notin alone[fault]


  test "profiler names each planted fault of search, alone and inside stack of all":
    when defined(js): skip()  # Program in terminal alone searches texts.
    else:

      let (lean, whole) = (countSearched({}), countSearched(FAULTS_WORK))
      for fault in FAULTS_WORK:
        let
          alone = signs(lean, countSearched({fault}))
          inside = signs(countSearched(FAULTS_WORK - {fault}), whole)
        checkpoint "Fault `" & $fault & "` of texts gives signs `" & $alone &
          "`, and inside stack `" & $inside & "`."
        check (LUT_SIGN_BY_FAULT[fault] in alone) != isGap(Work.Texts, fault)
        check (LUT_SIGN_BY_FAULT[fault] in inside) != isGap(Work.Texts, fault)
        if fault notin FAULTS_COPYING: check Sign.Copy notin alone
