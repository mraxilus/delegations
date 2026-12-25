## Hold three works that draw picture, and draw frame of one that person picked.
##   Only picked work moves, so other two keep their place until person comes back.
##   Census runs only while its reader is open, except where fault `Form.Unread` runs it for nobody.

{.experimental: "strictFuncs".}

import ./[attractor, forms, hoards, julia, lace, pictures, stages]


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


template answerStaged*(studio: var Studio, work: WorkDrawn, by: float, timed: untyped) =
  ## Turn colours of work and shade it at once, as handler of event does under `Form.Bursting`.
  let drawn: WorkDrawn = work  # Else `case` over `Work` of caller asks for `Work.Texts`.
  case drawn
  of Work.Attractor: studio.attractor.answerStaged(by, timed)
  of Work.Julia: studio.julia.answerStaged(by, timed)
  of Work.Lace: studio.lace.answerStaged(by, timed)


func forget*(studio: var Studio, form: Form) =
  ## Drop past states that no form but `Form.Hoarded` keeps.
  if form == Form.Hoarded: return
  studio.attractor.hoard.drop
  studio.julia.hoard.drop
  studio.lace.hoard.drop


template drawStaged*(
  studio: var Studio;
  work: WorkDrawn;
  seconds: float;
  turns: openArray[float];
  form: Form;
  is_census_open: bool;
  timed: untyped
) =
  ## Draw next frame of work, after seconds, with each turn of colours asked for since.
  ##   Each stage runs through `timed`, which takes its name and count of its steps.
  studio.forget(form)
  let drawn: WorkDrawn = work  # Else `case` over `Work` of caller asks for `Work.Texts`.
  case drawn
  of Work.Attractor: studio.attractor.drawStaged(seconds, turns, form, timed)
  of Work.Julia: studio.julia.drawStaged(seconds, turns, form, timed)
  of Work.Lace: studio.lace.drawStaged(seconds, turns, form, timed)
  if is_census_open or form == Form.Unread: timed(Stage.Census, studio.sheet(drawn).countLevels)


func draw*(
  studio: var Studio,
  work: WorkDrawn,
  seconds: float,
  turns: openArray[float],
  form: Form,
  is_census_open: bool
) =
  ## Draw next frame as `drawStaged` does, with no stage timed.
  studio.drawStaged(work, seconds, turns, form, is_census_open, untimed)


func prepare*(studio: var Studio) =
  ## Prepare each work, before its first frame.
  studio.attractor.prepare
  studio.julia.prepare
  studio.lace.prepare
