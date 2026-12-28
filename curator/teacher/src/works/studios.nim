## Hold three works that draw picture, and draw frame of one that person picked.
##   Only picked work moves, so other two keep their place until person comes back.
##   Census runs only while its reader is open, except where `Fault.Unread` runs it for nobody.

{.experimental: "strictFuncs".}

import ./[attractor, faults, hoards, julia, lace, pictures, stages]


type  #  Define studio, and works that it holds.
  WorkDrawn* = range[Work.Attractor..Work.Lace]  ## Define works that draw picture.

  Studio* = object  ## Define state of each work that draws picture.
    attractor*: Attractor
    julia*: Julia
    lace*: Lace


func sheet*(studio: var Studio, work: WorkDrawn): var Sheet =
  ## Reach sheet of work, with no copy.
  case work
  of Work.Attractor: result = studio.attractor.sheet
  of Work.Julia: result = studio.julia.sheet
  of Work.Lace: result = studio.lace.sheet


template answerStaged*(
  studio: var Studio; work: WorkDrawn; by: float; faults: Faults; timed: untyped
) =
  ## Turn colours of work and shade it at once, as handler of event does under `Fault.Bursting`.
  let drawn: WorkDrawn = work  # Else `case` over `Work` of caller asks for `Work.Texts`.
  case drawn
  of Work.Attractor: studio.attractor.answerStaged(by, faults, timed)
  of Work.Julia: studio.julia.answerStaged(by, faults, timed)
  of Work.Lace: studio.lace.answerStaged(by, faults, timed)


func forget*(studio: var Studio, faults: Faults) =
  ## Drop past states, where no fault keeps them (`Fault.Hoarded`).
  if Fault.Hoarded in faults: return
  studio.attractor.hoard.drop
  studio.julia.hoard.drop
  studio.lace.hoard.drop


template drawStaged*(
  studio: var Studio;
  work: WorkDrawn;
  seconds: float;
  turns: openArray[float];
  faults: Faults;
  is_census_open: bool;
  timed: untyped
) =
  ## Draw next frame of work, after seconds, with each turn of colours asked for since.
  ##   Each stage runs through `timed`, which takes its name and count of its steps.
  studio.forget(faults)
  let drawn: WorkDrawn = work  # Else `case` over `Work` of caller asks for `Work.Texts`.
  case drawn
  of Work.Attractor: studio.attractor.drawStaged(seconds, turns, faults, timed)
  of Work.Julia: studio.julia.drawStaged(seconds, turns, faults, timed)
  of Work.Lace: studio.lace.drawStaged(seconds, turns, faults, timed)
  if is_census_open or Fault.Unread in faults:
    timed(Stage.Census, studio.sheet(drawn).countLevels)


func draw*(
  studio: var Studio,
  work: WorkDrawn,
  seconds: float,
  turns: openArray[float],
  faults: Faults,
  is_census_open: bool
) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  studio.drawStaged(work, seconds, turns, faults, is_census_open, untimed)


func restart*(studio: var Studio, work: WorkDrawn) =
  ## Bring one work back to its opening, and leave rest of studio as it stands.
  case work
  of Work.Attractor:
    studio.attractor.reset
    studio.attractor.prepare
  of Work.Julia:
    studio.julia.reset
    studio.julia.prepare
  of Work.Lace:
    studio.lace.reset
    studio.lace.prepare


func prepare*(studio: var Studio) =
  ## Prepare each work, before its first frame.
  studio.attractor.prepare
  studio.julia.prepare
  studio.lace.prepare
