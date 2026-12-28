## Verify laws of four works, and that no planted fault changes what work draws.
##   Reference of each law is written apart from code under test, as chain of `⊕` for lace.
##   Sheet has 128 cells to side here, so each form runs through every round of lace.
##     Cost: sheet of page, 512 to side, runs in drive of page alone.
##   Last tests hold that tallier names each fault, by count and never by time.
##     Reason: count is same on each machine, and time is not (IX.12).
##     Gap that no count can close stands as test of its own, which reports itself skipped.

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
  FRAMES = 30  ## Count frames that each form of attractor and Julia set draws.
  FRAMES_LACE = int((ROUND_LAST - ROUND_FIRST + 4) * SECONDS_ROUND / SECONDS_FRAME)
    ## Count frames that take lace past its last round, and three rounds on.
  GLOW_MAX = 100_000  ## Bound glow that test puts in cell, past brightest level.
  FRAMES_FADED = 120
    ## Count frames that take such glow to ground, since each one takes eighth of it.
  FRAMES_COUNTED = 4  ## Count frames whose copies and arrays suite counts.
  TEXTS_FEW = 1_000  ## Count texts of smaller search, whose steps suite compares with double.
  FORMS_WORK = {Form.Lean..Form.Hoarded}  ## Hold forms whose fault stands in work.
  IS_HELD_KNOWN = not (defined(js) or defined(useMalloc))
    ## Say whether memory comes from allocator of Nim, which alone says what program holds.
    ##   Same allocator hides its blocks from tallier, so each build has one count that other lacks.

type Sign {.pure.} = enum  ## Define what names fault: count of tallier that passes its lean one.
  Copy  ## Say that stage copied more.
  Block  ## Say that stage took more blocks of memory, or arrays on page.
  Held  ## Say that stage left more memory held.
  Step  ## Say that stage took more steps.
  Run  ## Say that stage ran more often.
  Added  ## Say that stage ran, and never runs in lean frame.

const LUT_SIGN_BY_FORM: array[Form.Copied..Form.Hoarded, Sign] = [
  Form.Copied: Sign.Copy,
  Form.Built: Sign.Block,
  Form.Filled: Sign.Step,
  Form.Called: Sign.Step,  # Nothing counts calls, so each work is gap here.
  Form.Overrun: Sign.Step,
  Form.Repeated: Sign.Step,
  Form.Searched: Sign.Step,
  Form.Unread: Sign.Added,
  Form.Bursting: Sign.Run,
  Form.Hoarded: when IS_HELD_KNOWN: Sign.Held else: Sign.Copy,
]
  ## Hold sign that names each fault.


func isGap(work: Work, form: Form): bool =
  ## Tell whether no count names fault in work, for reason that its skipped test gives.
  case form
  of Form.Built: IS_HELD_KNOWN
  of Form.Called: true
  of Form.Copied: work == Work.Julia and not defined(js)
  of Form.Filled: work == Work.Texts
  else: false


func signs(lean, other: Counts): set[Sign] =
  ## Read signs of fault from counts of its frames, beside those of lean ones.
  for stage in StageShown.low..StageShown.high:
    let (before, after) = (lean[stage], other[stage])
    if after.runs > 0 and before.runs == 0: result.incl Sign.Added
    elif after.runs > before.runs: result.incl Sign.Run
    if after.steps.get(0) > before.steps.get(0): result.incl Sign.Step
    if after.whole(Measure.Copies) > before.whole(Measure.Copies): result.incl Sign.Copy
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


randomize(0)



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
    var studio: Studio
    studio.prepare
    for work in Work.Attractor..Work.Lace:
      let ground = studio.sheet(work).palette[0]
      studio.draw(work, SECONDS_FRAME, [0.37], Form.Lean, false)
      check studio.sheet(work).palette[0] == ground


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
    var studio: Studio
    studio.prepare
    for work in Work.Attractor..Work.Lace:
      for _ in 0..<FRAMES: studio.draw(work, SECONDS_FRAME, [], Form.Lean, false)
      let (levels, pixels) = (studio.sheet(work).levels, studio.sheet(work).pixels)
      for form in FORMS_WORK: studio.draw(work, 0, [], form, false)
      check studio.sheet(work).pixels == pixels
      studio.draw(work, 0, [0.3], Form.Lean, false)
      check studio.sheet(work).levels == levels
      check studio.sheet(work).pixels != pixels


  test "each work opens on picture that has formed":

    proc countLit(studio: var Studio, work: WorkDrawn): int =
      ## Count cells of work above ground.
      studio.sheet(work).levels.countIt(it > 0)

    var studio: Studio
    studio.prepare
    for work in Work.Attractor..Work.Lace:
      studio.draw(work, 0, [], Form.Lean, false)
      let lit = float(studio.countLit(work))
      for _ in 0..<FRAMES: studio.draw(work, SECONDS_FRAME, [], Form.Lean, false)
      check lit > 0.5 * float(studio.countLit(work))


  test "census counts cells at each level":
    var studio: Studio
    studio.prepare
    for work in Work.Attractor..Work.Lace:
      for _ in 0..<FRAMES: studio.draw(work, SECONDS_FRAME, [], Form.Lean, true)
      for level in 0..<LEVELS_MAX:
        check studio.sheet(work).census[level] == studio.sheet(work).levels.count(uint8(level))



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
    for _ in 0..<FRAMES: work.draw(SECONDS_FRAME, [], Form.Lean)
    check max(work.sheet.levels) > 0
    work.bound = 0
    for glow in work.glow.mitems: glow = int32(rand(GLOW_MAX))
    for _ in 0..<FRAMES_FADED:
      let glow_before = work.glow
      work.draw(SECONDS_FRAME, [], Form.Lean)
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
    work.draw(SECONDS_FRAME, [], Form.Lean)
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
      work.draw(SECONDS_FRAME, [], Form.Lean)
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
      work.draw(SECONDS_FRAME, [], Form.Lean)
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
      work.draw(SECONDS_FRAME, [], Form.Lean)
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
        work.draw(seconds, [], Form.Lean)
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
        work.draw([query], Form.Lean)
        var
          found = 0
          rows: seq[int]
        for place in 0..<work.bound:
          if query.toLowerAscii notin work.text(place).toLowerAscii: continue
          inc found
          if rows.len < ROWS_MAX: rows.add place
        check work.found == found
        check work.rows == rows



suite "Forms":
  test "no planted fault changes picture":
    for work in Work.Attractor..Work.Lace:
      let frames = (if work == Work.Lace: FRAMES_LACE else: FRAMES)
      for form in FORMS_WORK:
        var lean, other: Studio
        lean.prepare
        other.prepare
        for frame in 0..<frames:
          let turns = (if frame mod 5 == 0: @[0.01, 0.02, -0.005] else: @[])
          lean.draw(work, SECONDS_FRAME, turns, Form.Lean, false)
          other.draw(work, SECONDS_FRAME, turns, form, false)
          if lean.sheet(work).pixels == other.sheet(work).pixels: continue
          checkpoint "Form `" & $form & "` of `" & $work & "` changes frame `" & $frame & "`."
          fail()
          break


  test "each stage counts steps that its loops take":
    # Each form has count of its own, worked out here from what work shows and from its bounds.
    for work in WorkDrawn.low..WorkDrawn.high:
      for form in FORMS_WORK:
        var studio: Studio
        studio.prepare
        for _ in 1..FRAMES_COUNTED:
          var steps: array[Stage, int]

          template counted(stage: Stage, steps_stage: untyped) = steps[stage] += steps_stage
            ## Add steps of stage to those of frame.

          studio.drawStaged(work, SECONDS_FRAME, [0.0], form, false, counted)

          proc compared(first, last: int): int =
            ## Count levels that search of palette compares, over rows and columns of span.
            for row in first..last:
              for cell in row * SIDE + first .. row * SIDE + last:
                result += int(studio.sheet(work).levels[cell]) + 1

          var expected: array[Stage, int]
          let answers = (if form == Form.Bursting: 2 else: 1)  # One turn, and frame itself.
          case work
          of Work.Attractor:
            expected[Stage.Light] = POINTS_LIVE + CELLS
            expected[Stage.Compute] =
              case form
              of Form.Filled: 1 + 17 * POINTS_LIVE  # Sixteen zeros, then move.
              of Form.Overrun: 1 + 3 * POINTS_LIVE  # Slots of list, of which third is live.
              of Form.Repeated: 1 + 2 * POINTS_LIVE  # Answer derived, then move.
              else: 1 + POINTS_LIVE
          of Work.Julia:
            var turns = 0
            for cell in 0 ..< CELLS div 2:
              turns += int(studio.julia.sheet.levels[cell]) div LEVELS_TURN
            expected[Stage.Compute] =
              case form
              of Form.Filled: turns + 16 * (CELLS div 2)
              of Form.Overrun: TURNS_MAX * (CELLS div 2)
              of Form.Repeated: 2 * turns  # Mirror half takes same turns.
              else: answers * turns
          of Work.Lace: discard
          if work == Work.Lace:
            let cells = (2 * studio.lace.reach + 1)^2
            expected[Stage.Colour] = answers * MODULUS^2 + (
              case form
              of Form.Built, Form.Filled, Form.Repeated: 2 * cells
              of Form.Overrun: CELLS
              of Form.Searched:
                cells + compared(HALF - studio.lace.reach, HALF + studio.lace.reach)
              else: answers * cells)
          else:
            expected[Stage.Colour] = answers * (LEVELS_MAX + CELLS)
            if form == Form.Searched: expected[Stage.Colour] += compared(0, SIDE - 1)
          if form == Form.Unread: expected[Stage.Census] = LEVELS_MAX + CELLS
          checkpoint "Form `" & $form & "` of `" & $work & "` counts `" & $steps & "`."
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
      work.drawStaged(SECONDS_FRAME, [], Form.Lean, counted)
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
      for form in FORMS_WORK:
        var
          work = initTexts()
          steps: array[Stage, int]

        template counted(stage: Stage, steps_stage: untyped) = steps[stage] += steps_stage
          ## Add steps of stage to those of round.

        work.drawStaged(["r", "ro", "ros"], form, counted)
        let (texts, chosen) = (work.bound, work.bound div TEXTS_CHOSEN)
        var expected: array[Stage, int]
        expected[Stage.Compute] =
          case form
          of Form.Overrun: 1 + 3 * texts
          of Form.Repeated: 1 + 2 * texts
          of Form.Searched:  # Chosen text is found at its own place; others compare each.
            1 + texts + chosen * (texts - chosen) + chosen * (chosen + 1) div 2
          of Form.Bursting: 3 * (1 + texts)
          else: 1 + texts
        if form == Form.Unread:
          for place in 0..<texts: expected[Stage.Census] += work.text(place).len
        checkpoint "Form `" & $form & "` of texts counts `" & $steps & "`."
        check steps == expected


  test "search of chosen list for each text alone grows faster than texts":
    when defined(js): skip()  # Program in terminal alone searches texts.
    else:

      proc countSteps(form: Form, live: int): int =
        ## Count steps of one frame over so many texts.
        var
          work = initTexts(live)
          steps = 0

        template counted(stage: Stage, steps_stage: untyped) = steps += steps_stage
          ## Add steps of each stage.

        work.drawStaged(["rose"], form, counted)
        steps

      for form in FORMS_WORK:
        let growth = countSteps(form, 2 * TEXTS_FEW) / countSteps(form, TEXTS_FEW)
        checkpoint "Form `" & $form & "` grows by `" & $growth & "` where texts double."
        check (growth > 3) == (form == Form.Searched)


  test "copied value alone copies on page, and lean frame copies nothing":
    when not defined(js): skip()  # Tallier counts copies of C, in last tests of this suite.
    else:
      var studio: Studio
      studio.prepare

      proc countCopies(work: WorkDrawn, form: Form): int =
        ## Count copies that `FRAMES_COUNTED` frames of work take.
        COPIES = 0
        for _ in 0..<FRAMES_COUNTED: studio.draw(work, SECONDS_FRAME, [], form, false)
        COPIES

      for work in Work.Attractor..Work.Lace:
        check countCopies(work, Form.Copied) >= FRAMES_COUNTED

        # Hold every other form but hoarded one, whose kept state is copy too.
        for form in FORMS_WORK - {Form.Copied, Form.Hoarded}:
          let copies = countCopies(work, form)
          checkpoint "Form `" & $form & "` of `" & $work & "` takes `" & $copies & "` copies."
          check copies == 0


  test "storage for each item alone builds arrays on page, and lean frame builds none":
    when not defined(js): skip()  # Tallier counts blocks of C, in last tests of this suite.
    else:
      var studio: Studio
      studio.prepare

      proc countArrays(work: WorkDrawn, form: Form): int =
        ## Count typed arrays that `FRAMES_COUNTED` frames of work build.
        let turns: seq[float] = @[]  # Kept here, since `[]` in call is array too.
        ARRAYS = 0
        for _ in 0..<FRAMES_COUNTED: studio.draw(work, SECONDS_FRAME, turns, form, false)
        ARRAYS

      for work in Work.Attractor..Work.Lace:
        check countArrays(work, Form.Lean) == 0
        check countArrays(work, Form.Built) > SIDE
        for form in FORMS_WORK - {Form.Built, Form.Copied, Form.Hoarded}:  # Copy builds too.
          let arrays = countArrays(work, form)
          checkpoint "Form `" & $form & "` of `" & $work & "` builds `" & $arrays & "` arrays."
          check arrays <= FRAMES_COUNTED  # Storage that `Filled` keeps for whole frame.


  test "hoarded states go once their fault does":
    when not IS_HELD_KNOWN: skip()  # Neither node nor C library says what program holds.
    else:
      var studio: Studio
      studio.prepare
      for work in Work.Attractor..Work.Lace:
        studio.draw(work, SECONDS_FRAME, [], Form.Lean, false)
        let occupied = getOccupiedMem()
        for _ in 0..<FRAMES: studio.draw(work, SECONDS_FRAME, [], Form.Hoarded, false)
        check getOccupiedMem() > occupied + CELLS
      let hoarded = getOccupiedMem()
      studio.draw(Work.Attractor, SECONDS_FRAME, [], Form.Lean, false)
      check getOccupiedMem() < hoarded - (Work.Lace.ord + 1) * CELLS


  test "no planted fault changes result of search":
    when defined(js): skip()  # Program in terminal alone searches texts.
    else:
      for form in FORMS_WORK:
        var
          lean = initTexts()
          other = initTexts()
        for queries in [@["r", "ro", "ros", "rose"], @["Teal"], @["9", "99"], @[]]:
          lean.draw(queries, Form.Lean)
          other.draw(queries, form)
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


  test "profiler names each planted fault":

    proc countDrawn(work: WorkDrawn, form: Form): Counts =
      ## Count what few frames of work do, from its opening on.
      var
        studio: Studio
        tally: Tally[Stage]
      studio.prepare

      template timed(name: Stage, steps: untyped) = tally.stageCounted(name, steps)
        ## Run stage under tally, and count its steps.

      tally.start
      for _ in 1..FRAMES_COUNTED:
        tally.run: studio.drawStaged(work, SECONDS_FRAME, [0.1, -0.1], form, false, timed)
      tally.stop
      tally.takeCounts(Unit.Run)

    for work in WorkDrawn.low..WorkDrawn.high:
      let lean = countDrawn(work, Form.Lean)
      for form in Form.Copied..Form.Hoarded:
        let named = signs(lean, countDrawn(work, form))
        checkpoint "Fault `" & $form & "` of `" & $work & "` gives signs `" & $named & "`."
        check (LUT_SIGN_BY_FORM[form] in named) != isGap(work, form)
      check signs(lean, countDrawn(work, Form.Lean)) == {}  # Counts move for fault alone.


  test "profiler names each planted fault of search":
    when defined(js): skip()  # Program in terminal alone searches texts.
    else:

      proc countSearched(form: Form): Counts =
        ## Count what few rounds of search do, from its opening on.
        var
          texts = initTexts()
          tally: Tally[Stage]

        template timed(name: Stage, steps: untyped) = tally.stageCounted(name, steps)
          ## Run stage under tally, and count its steps.

        tally.start
        for _ in 1..FRAMES_COUNTED: tally.run: texts.drawStaged(["r", "ro", "ros"], form, timed)
        tally.stop
        tally.takeCounts(Unit.Run)

      let lean = countSearched(Form.Lean)
      for form in Form.Copied..Form.Hoarded:
        let named = signs(lean, countSearched(form))
        checkpoint "Fault `" & $form & "` of texts gives signs `" & $named & "`."
        check (LUT_SIGN_BY_FORM[form] in named) != isGap(Work.Texts, form)


  test "profiler names storage for each item in program that ships":
    skip()  # Nim takes that memory where no import sees it; `test_works_blocks.nim` names it.


  test "profiler names light step that stays call":
    skip()  # Nothing counts calls that compiler leaves; count of instructions would show them.


  test "profiler names copied value of Julia set in C":
    skip()  # gcc removes that copy, so fault costs nothing there.


  test "profiler names zeros that search writes first":
    skip()  # C writes them inline, where no call and no loop of code exists to count.
