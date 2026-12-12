## Draw frame, once, for every place that shows one.
##
##   Picture is couple seen from above: two bodies as plain circles.
##     Each has small chevron at its centre saying which way it faces.
##     Lead is at bottom, facing up page.
##     Connection runs hand to hand as taut string that goes **round** body rather than through one.
##       So hold that crosses is drawn crossing.
##     Rejected: schematic of two rows of hands with dashed midline between them.
##       There, whether connection crossed is read off which side of line it passes.
##       With bodies in picture, crossing is thing you can see, not convention you have to know.
##   Lead's hands are squares and follow's are circles.
##     So picture drawn too small for word beside it still says which is whose.
##     Each is in **its own side's colour**: Left hand is blue whoever holds it.
##     Each is also in **its owner's shade**: lead's deep, follow's plain.
##     Connection carries both, meeting at its middle.
##       So line itself draws which named hands are joined.
##   Held hand is hollow outline, because hollow is what unsaid level
##       looks like and `Frame` says no level.  Free one is same outline
##       at half strength.  What is held is said by connection running out
##       of it, which is mark that survives being shrunk.
##   Where both connections cross they overlap, and one underneath is
##       drawn with break in it.
##     Cost of break: under connection really is cut -- stretch of its ink is missing.
##       Accepted: masking stroke has to know colour of ground it sits on.
##       These pictures are also written out as standalone files.
##         Those are shown on grounds this module cannot see.
##   Colours come through custom properties with fallbacks, for same reason.
##     Inside page that defines `--left` and `--right`, picture follows page.
##       That includes its light and dark themes.
##     Cost of fallback ink: on its own picture is tuned to neither
##         ground, only readable on either.  Accepted -- standalone file
##         cannot know ground it will be shown on.
##   None of drawing is here.
##     Marks are design workbench's, and live in `draw/`, which workbench and Explorer both read.
##       So two cannot drift.
##     Module `draw/scene` builds every frame's picture at compile time.
##       This module is frame around it.

{.experimental: "strictFuncs".}

import ./[frame, rotation]
import ./draw/[geometry, scene]



#[ Geometry ]#

const  #  Set size of frame picture, and bounds it is drawn in.
  WIDTH = 100
  HEIGHT = 116
    ## Set shape of frame picture's bounds, as everything laid out around one measures it.
    ##   It is twenty-five wide to twenty-nine tall.
  WIDTH_VIEW = 90.0
    ## Set width of bounds themselves, in drawing's own units, which are centred on
    ##     couple's own middle.
    ##   Height follows from same twenty-five to twenty-nine.
    ##     So nothing that places picture has to move.
    ##   Sized to what drawing actually reaches, which is 53.5 across by 98.4 down.
    ##     Measured over all seventeen distinct pictures, with every stroke's cap counted in.
    ##     Probe stood outside tree, 2026-10-23.
    ##   Taller than drawing is wide, and air is left at sides:
    ##     Two bodies one above other make tall picture.
    ##     Cropping to it would make every node on every map tall and thin.
  HEIGHT_VIEW = WIDTH_VIEW * float(HEIGHT) / float(WIDTH)  ## Set height of bounds, by their shape.
  VIEW = numeral(-WIDTH_VIEW / 2) & " " & numeral(-HEIGHT_VIEW / 2) & " " & numeral(WIDTH_VIEW) &
      " " & numeral(HEIGHT_VIEW)
    ## Write bounds as `viewBox` takes them, i.e. `-45 -52.2 90 104.4`.



#[ Frames ]#

func bodyFrame(target: Frame, twist: HalfTurns): string =
  ## Draw contents of frame picture, without frame around them.
  ##   Two things reach drawing, and no more.
  ##     One is whether follow faces.
  ##     Other is which way follow turned, if follow does not face.
  ##       Whole turn puts follow back where follow was.
  ##       So size of twist says nothing past its parity.
  ##       But its *sign* does, wherever turning makes two connections cross.
  ##         There something has to say which of them is over (rule 14).
  ##   Arithmetic is done here because `scene` may not have `rotation`'s
  ##       words; it takes two plain flags.
  "<title>" & target.describe & "</title>" &
      sceneFor(target, isFacing(twist), is_clockwise = twist > HalfTurns.nought)


func heightFrame*(width: int): int =
  ## Get how tall frame picture is when drawn to given width.
  (width * HEIGHT) div WIDTH


func renderFrame*(target: Frame, twist: HalfTurns = HalfTurns.nought): string =
  ## Draw frame as picture that stands on its own.
  ##   Given twist, it draws frame state instead.
  ##     That is same frame, seen with follow turned as far as that twist has turned them.
  "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"" & VIEW &
      "\" class=\"frame\" role=\"img\">" & bodyFrame(target, twist) & "</svg>"


func renderFramePlaced*(
  target: Frame; x, y, width: int; twist: HalfTurns = HalfTurns.nought
): string =
  ## Draw frame picture at place inside larger drawing.
  ##   Same body, given its own viewport.
  ##     Nested picture keeps its own coordinates.
  ##     So drawing around it never has to know how frame is made.
  "<svg x=\"" & $x & "\" y=\"" & $y & "\" width=\"" & $width & "\" height=\"" &
      $heightFrame(width) & "\" viewBox=\"" & VIEW &
      "\" class=\"frame\">" & bodyFrame(target, twist) & "</svg>"
