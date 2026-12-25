## Name what readers see in video of social dance, frame by frame and apart from its score.
##
##   Laws of `test_couple` hold played dance to it, and same laws hold every dance.
##   Times are those of video, in seconds.

{.experimental: "strictFuncs".}

import ../couple/figure


type  #  Define what is seen, and gather all that is seen of one dance.
  Look* {.pure.} = enum  ## Define where hand is seen about one dancer.
    Before, Against, Collar, Flank, Behind, Nape, Aside, Over

  Seen* = tuple[time: float, arm: Arm, who: Dancer, look: Look]

  View* {.pure.} = enum  ## Define what camera sees of dancer: each is quarter turn left of last.
    Front, Right, Back, Left

  Faced* = tuple[time: float, view: View]  ## Define which way hips are seen to face in picture.

  Chested* = tuple[time: float, who: Dancer, facing: float]
    ## Define which way chest is seen to face at moment camera has it side on, in degrees in room.
    ##   Line of shoulders is short in picture there, so it gives facing to some 5 degrees.
    ##   Moment at 21.92 is left out: pose readers have left for right there, four frames long.

  Whirl* = tuple[time_from, time_to: float, links: set[Side]]
    ## Define turn of video, and which hands of lead are seen to hold all through it.

  Joined* = tuple[link, hand: Side, time_from, time_to: float]
    ## Define hold of video, by hand of lead and hand of follow, with frames it starts and ends at.

  Touched* = tuple[time_from, time_to: float, arm: Arm, on: set[Part], is_own: bool]
    ## Define touch of video: hand, parts that it lies on, and whether they are its own dancer's.

  Brushed* = tuple[time_from, time_to: float, arm: Arm, part: Lower]
    ## Define touch of video by lower arm alone, with frames it starts and ends at.

  Moment* = tuple[time: float, arm: Arm]  ## Define moment at which arm is seen to do one thing.

  Watched* = object  ## Define all that readers saw of one dance.
    faceds*: array[Dancer, seq[Faced]]
    chesteds*: seq[Chested]
    lookeds*: seq[Chested]  ## List which way each face points, in room, read off head enlarged.
    whirls*: seq[Whirl]
    joineds*: seq[Joined]
    toucheds*: seq[Touched]
      ## List touches that readers settled; program writes them from what readers gave,
      ##   and never from score, so law compares two sources.
    brusheds*: seq[Brushed]
      ## List touches by forearm or heel of hand, while end of hand stands past body.
    aireds*: seq[Moment]
      ## List moments where readers saw air between hand and body it had touched or was to touch.
    seens*: seq[Seen]
    raiseds*: seq[Moment]  ## List elbows seen above own head, as hand combs hair behind it.
    passeds*: seq[Moment]  ## List hands of lead seen to pass behind own back.


const  #  Name parts that hand is seen to lie on.
  ARMS* = {Part.Upper, Part.Fore, Part.Hand}
  SHOULDERS* = {Part.Girdle, Part.Upper}
  NECKS* = {Part.Neck, Part.Head, Part.Face} + SHOULDERS
