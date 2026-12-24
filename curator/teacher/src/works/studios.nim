## Hold three works that draw picture, and draw frame of one that person picked.
##   Only picked work moves, so other two keep their place until person comes back.
##   Census runs only while its reader is open, except where fault `Form.Unread` runs it for nobody.

{.experimental: "strictFuncs".}

import ./[attractor, forms, hoards, julia, lace, pictures]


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


func answer*(studio: var Studio, work: WorkDrawn, by: float) =
  ## Turn colours of work and shade it at once, as handler of event does under `Form.Bursting`.
  case work
  of Work.Attractor: studio.attractor.answer(by)
  of Work.Julia: studio.julia.answer(by)
  of Work.Lace: studio.lace.answer(by)


func draw*(
  studio: var Studio,
  work: WorkDrawn,
  seconds: float,
  turns: openArray[float],
  form: Form,
  is_census_open: bool
) =
  ## Draw next frame of work, after seconds, with each turn of colours asked for since.
  if form != Form.Hoarded:
    studio.attractor.hoard.drop
    studio.julia.hoard.drop
    studio.lace.hoard.drop
  case work
  of Work.Attractor: studio.attractor.draw(seconds, turns, form)
  of Work.Julia: studio.julia.draw(seconds, turns, form)
  of Work.Lace: studio.lace.draw(seconds, turns, form)
  if is_census_open or form == Form.Unread: studio.sheet(work).countLevels


func prepare*(studio: var Studio) =
  ## Prepare each work, before its first frame.
  studio.attractor.prepare
  studio.julia.prepare
  studio.lace.prepare
