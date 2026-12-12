## Say when drawing moves, so picture and page agree about it.
##
##   Move is no instant.
##     It is something drawing does, and every drawing says it same way at heart.
##     Mark that says *you are here* leaves frame being held and arrives at frame chosen.
##     That much is shared.
##       It makes two drawings of one ontology read as two views of one movement.
##   How much else drawing has to do around that is its own business.
##     It differs by how much it is showing.
##     Drawing of one frame and its ways out has to clear ways not taken before mark can move.
##       It grows new ones after mark has moved, and needs time to do it.
##     Drawing of whole ontology has every frame already in place and nothing to build.
##       Mark moves, what is within reach changes, and that is whole of it.
##     So each drawing carries its own `Tempo` rather than sharing one schedule.
##     Cost of tempo per drawing: page can assume nothing about timing.
##       It must read each drawing's own numbers.
##       Accepted -- one shared schedule makes whole-ontology drawing wait out clauses it has
##           nothing to say.
##   `Tempo` is what drawing tells page.
##     It says when mark moves, and when drawing has finished saying what it has to say.
##     Page needs that to know when state may move.
##     Style sheet needs same numbers to run animation.
##     Cost of writing times onto drawing as custom properties: style sheet cannot be read alone.
##       Its numbers arrive with markup.
##       Accepted -- written once onto drawing, page and style sheet cannot drift from each other.
##   Whole of move is told in one drawing.
##     Page replaces drawing exactly once, at end, at one instant.
##       At that instant, what is on screen and what would replace it are same picture.
##     Cost of swapping only at seam: page holds old drawing through whole telling.
##       It holds it however long that takes.
##       Accepted -- swap made there cannot be seen, which is why it is made there and nowhere
##           else.
##   Every time is span in milliseconds, of its own type (Article IV.2).
##     It counts from move being asked for, or from clause before it.
##     No time here is reading of clock.
##     Plain count beside it, as pixel or order of spoke, is refused where span is meant.
##     Cost: browser takes plain count, so page converts each span it hands to timer.

{.experimental: "strictFuncs".}

import std/strutils



#[ Phases ]#

type  #  Define time of drawing: span in milliseconds, motion, and tempo of move.
  Milliseconds* = distinct int  ## Define span of time drawing takes, in milliseconds.

  Motion* {.pure.} = enum  ## Define what drawing is doing at one instant.
    Still,  ## Hold still: nothing is moving; drawing shows frame couple hold.
    Leaving,  ## Mark move as chosen, with drawing telling whole of it.
    Arriving  ## Hold frame reached, and grow its own ways.

  Tempo* = object  ## Define when drawing moves, and for how long.
    pass_at*: Milliseconds  ## Hold when mark leaves frame held, from move being asked for.
    pass*: Milliseconds  ## Hold how long mark takes to reach frame chosen.
    settle*: Milliseconds  ## Hold how long after that before drawing may be replaced.
    grown*: Milliseconds  ## Hold how long after *that* before drawing has finished moving.


func phase*(motion: Motion): string =
  ## Name phase for style sheet, which is what selects animation.
  case motion
  of Motion.Still: "still"
  of Motion.Leaving: "leaving"
  of Motion.Arriving: "arriving"



#[ Tempo ]#

func `'ms`*(digits: string): Milliseconds {.compileTime.} =
  ## Read literal span, as `60'ms`.
  Milliseconds(parseInt(digits))


func `+`*(a, b: Milliseconds): Milliseconds {.borrow.}
  ## Add two spans, since clause starts once clauses before it have run.
func `$`*(span: Milliseconds): string {.borrow.}
  ## Write span as count, since style sheet takes it with its unit.


func timeLeave*(tempo: Tempo): Milliseconds = tempo.pass_at + tempo.pass + tempo.settle
  ## Get when page may replace drawing and let state move with it.


func timeMove*(tempo: Tempo): Milliseconds = tempo.timeLeave + tempo.grown
  ## Get when everything one move set going has finished.


func timeLeadOn*(tempo: Tempo): Milliseconds = tempo.timeMove
  ## Get when second move of compound move may start.
  ##   Not before first has finished being told.
  ##     Lead thinks of two as one thing, but ontology knows frame between them is real.
  ##     Drawing might begin unsaying it before it had finished saying it.
  ##       That drawing would be claiming couple were never there.


func stylePass*(tempo: Tempo): string =
  ## Write shared times onto drawing, for style sheet to spend.
  "--pass-at: " & $tempo.pass_at & "ms; --pass: " & $tempo.pass & "ms"


const MARGIN_SEAM* = 60'ms
  ## Set room every drawing leaves between its last movement ending and page
  ##   replacing it.
  ##   Animation's clock starts when browser first draws element.
  ##     That is frame or two after page asked for phase.
  ##     So anything timed to end exactly when drawing is replaced is in fact still running then.
  ##       It is cut off wherever it had got to.
  ##   Nothing is moving during margin, so it costs reader nothing.
