## Say what couple is asked to do: which hands are joined, and what may stop turn.
##
##   Kept apart from anything that answers it, so question outlives whichever
##     engine answers.  Solver this project began with is gone; these words are
##     what survived it, and they are named for what dancer feels, not for how
##     engine is built.

{.experimental: "strictFuncs".}

import ./body


type  #  Define connection between two hands, and what ends turn.
  Link* = object  ## Define one connection: which two hands it joins.
    ends*: array[2, Hand]

  Stop* {.pure.} = enum  ## Define what ends turn, one thing at once.
    None,  ## Mark nothing: it holds.
    Span,  ## Mark that hands drew apart with every joint still inside its range.
    Twist,  ## Mark upper arm turned about its own length as far as it goes.
    Elbow,  ## Mark elbow at its bend.
    Wrist,  ## Mark hand as far off forearm as it goes.
    Swing,  ## Mark upper arm too far behind or across body, or past shoulder's edge.
    Through,  ## Mark arm against body.
    Arms,  ## Mark arm against arm.
    Crossed,
      ## Mark that dancer's own arms cross above elbow: elbows out of order, or upper arm on arm.
    Band  ## Mark joined hand off its band: under it once risen, or over it facing.


func says*(stop: Stop): string =
  ## Give what to tell reader when turn ends this way.
  case stop
  of Stop.None: "nothing gives"
  of Stop.Span: "hands pull apart: arms are not long enough"
  of Stop.Twist: "shoulder twists no further"
  of Stop.Elbow: "elbow bends no further"
  of Stop.Wrist: "wrist bends no further"
  of Stop.Swing: "upper arm swings no further"
  of Stop.Through: "arm meets body"
  of Stop.Arms: "arm meets arm"
  of Stop.Crossed: "arms cross above elbow"
  of Stop.Band: "joined hands leave their band"
