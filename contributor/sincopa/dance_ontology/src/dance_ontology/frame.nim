## Describe frame two dancers hold, and name it in vocabulary of dance.
##
## *Frame* is everything two bodies hold at one instant.
##   That is which hand of lead holds which hand of follow, and how arms lie where they overlap.
##   It is state of ontology.
##   Every non-rotating move is change of frame, and every change is derived
##       from three physical facts:
##     Hand holds at most one hand, and hand of follow is held by at most one
##         hand of lead.
##     Partners face each other.
##       So lead hand reaches *opposite* hand of follow without crossing midline between bodies.
##       It reaches *same-named* hand only by crossing it.
##     When both connections cross, forearms overlap, so one arm lies over other.
##       Which one is part of state, not decoration.
##       Third fact is why `Left-to-left and Right-to-right` has over/under distinction.
##         Frame `Left-to-right and Right-to-left` has none, since only first pair crosses.
##       Cost of recording arm order in state: two crossing orders are two frames one `cut` apart.
##         So reader asking for *position* must strip order (`position`).
##         Accepted -- merging them would offer move arms forbid.
##
## Only hands connect here.
##   Hand resting on partner's body is real and is deliberately absent:
##     Nothing in hand-to-hand ontology depends on it.
##     Where it does matter is in stopping turn.
##       So it belongs with rotation axis in `rotation.nim`.
##   Cost of leaving body contact out: hand that rests on partner has no frame here.
##     Workbook gives `closed` and `half-closed` as variants of two holds, and says no more.
##     Accepted -- `workbook.nim` keeps those two words, and nothing reads body from them.

{.experimental: "strictFuncs".}

import std/options



#[ Concepts ]#

type  #  Define hands of each dancer, frame they hold, and stretches of its name.
  Side* {.pure.} = enum  ## Define side of body, and so one hand of lead.
    Left, Right

  Site* {.pure.} = enum  ## Define hand of follow that one lead hand can hold.
    LeftHand, RightHand

  Frame* = object  ## Define every connection between two bodies at one instant.
    hold*: array[Side, Option[Site]]  ## Name hand each lead hand holds, where it holds one.
    over*: Option[Side]  ## Name lead arm lying over other, where they overlap.

  # At most one of two hands is ever filled.
  #   Which one is whole of what drawing needs to know to ink word.
  # Model's own two types are what keep dancers' hands apart.
  #   So they are what this hands back, rather than one side and flag beside it.
  Named* = tuple  ## Define one stretch of name, and hand it names.
    text: string  ## Hold letters, as they were written.
    lead: Option[Side]  ## Name lead's hand, where this stretch names one.
    follow: Option[Site]  ## Name follow's hand, where this stretch names one.

const  #  List what each lead hand can hold, and which arm can lie over, for enumeration to walk.
  OPTIONS_SITE = [
    none(Site),
    some(Site.LeftHand),
    some(Site.RightHand),
  ]
  OPTIONS_OVER = [
    none(Side),
    some(Side.Left),
    some(Side.Right),
  ]



#[ Partner Geometry ]#

func siteParallel*(side: Side): Site =
  ## Get follow hand this lead hand reaches without crossing midline.
  case side
  of Side.Left: Site.RightHand
  of Side.Right: Site.LeftHand


func siteCrossed*(side: Side): Site =
  ## Get follow hand this lead hand reaches only by crossing midline.
  case side
  of Side.Left: Site.LeftHand
  of Side.Right: Site.RightHand

func isCrossed*(side: Side, site: Site): bool = site == siteCrossed(side)
  ## Test whether connection crosses midline between bodies.


func other*(side: Side): Side =
  ## Get opposite side of same body.
  case side
  of Side.Left: Side.Right
  of Side.Right: Side.Left


func isOverlapping*(frame: Frame): bool =
  ## Test whether both forearms cross midline and so lie on top of each other.
  frame.hold[Side.Left] == some(siteCrossed(Side.Left)) and
      frame.hold[Side.Right] == some(siteCrossed(Side.Right))



#[ Laws ]#

func countHolds*(frame: Frame): int =
  ## Count connections frame carries.
  for side in Side:
    if frame.hold[side].isSome:
      inc result

func isUsingHand*(frame: Frame, side: Side): bool = frame.hold[side].isSome
  ## Test whether one hand of lead is holding anything.


func holder*(frame: Frame, site: Site): Option[Side] =
  ## Get which hand of lead holds this hand of follow, if either does.
  for side in Side:
    if frame.hold[side] == some(site):
      return some(side)
  none(Side)

func isHeld*(frame: Frame, site: Site): bool = frame.holder(site).isSome
  ## Test whether one hand of follow is held.


func isValid*(frame: Frame): bool =
  ## Test two laws every frame obeys.
  ##   No hand is shared.
  ##     One hand of follow cannot be held by both hands of lead.
  ##     Ontology leaves out `Left-to-all` for mirrored reason.
  ##       Hand joined to two things is ambiguous lead.
  ##     It is what makes state space finite.
  ##     Law is what sends hand-off through free frame rather than through
  ##         moment where two hands hold one.
  ##   Arm order is recorded exactly where forearms overlap.
  ##     So two frames that dancer cannot tell apart cannot be different
  ##         values.
  if frame.hold[Side.Left].isSome and frame.hold[Side.Left] == frame.hold[Side.Right]:
    return false
  frame.over.isSome == frame.isOverlapping


func reflect*(frame: Frame): Frame =
  ## Mirror frame through plane between bodies, swapping left and right.
  ##   Reflection is symmetry of physics, so whole ontology is invariant under it.
  ##     Anywhere it is not, asymmetry has come from idiom rather than from bodies.
  for side in Side:
    result.hold[other(side)] =
      if frame.hold[side].isNone:
        none(Site)
      else:
        case frame.hold[side].get
        of Site.LeftHand: some(Site.RightHand)
        of Site.RightHand: some(Site.LeftHand)
  result.over =
    if frame.over.isNone: none(Side) else: some(other(frame.over.get))



#[ Enumeration ]#

func constructFrames(): seq[Frame] {.compileTime.} =
  ## Enumerate every valid frame, ordered by lead's left hand then right.
  for left in OPTIONS_SITE:
    for right in OPTIONS_SITE:
      for over in OPTIONS_OVER:
        var frame = Frame(over: over)
        frame.hold[Side.Left] = left
        frame.hold[Side.Right] = right
        if frame.isValid:
          result.add frame

const FRAMES* = constructFrames()
  ## Hold every frame two facing humanoid bodies can take hand to hand.


func indexFrame*(frame: Frame): Option[int] =
  ## Get position of frame in `FRAMES`, where frame is valid.
  ##   Absence is typed rather than in-range: invalid frame has no position.
  ##     It has no position of -1 that reader must know to test for.
  for index, candidate in FRAMES:
    if candidate == frame:
      return some index
  none(int)



#[ Naming ]#

func nameLead*(side: Side): string =
  ## Name hand of lead, capitalised as ontology writes it.
  ##   Case is whole of how two dancers are told apart in this vocabulary.
  ##     Hand `Left` is lead's and `left` is follow's, in frame's name and in move's alike.
  ##   So nothing anywhere needs to say *whose* hand it means, and nothing should.
  ##     Name that said it would be repeating what its own first letter has already said.
  case side
  of Side.Left: "Left"
  of Side.Right: "Right"


func nameFollow*(site: Site): string =
  ## Name hand of follow, in lower case as ontology writes it.
  ##   Lower case is what marks it as follow's; see `nameLead`.
  case site
  of Site.LeftHand: "left"
  of Site.RightHand: "right"


func describeConnection*(side: Side, site: Site, joiner = "-to-"): string =
  ## Name one connection, as `Left-to-left` or `Left to left`.
  nameLead(side) & joiner & nameFollow(site)

func nameBrief*(side: Side): string = nameLead(side)[0..0]
  ## Abbreviate hand of lead to one letter that says which.

func nameBrief*(site: Site): string = nameFollow(site)[0..0]
  ## Abbreviate hand of follow to one letter that says which.


func named*(said: string): seq[Named] =
  ## Break name into stretches, marking each word that names hand.
  ##   Case is whole of what says whose hand word means.
  ##     Hand `Left` is lead's where `left` is follow's, throughout ontology.
  ##     So name can be *read* for its hands.
  ##       It does not carry them alongside as second thing to keep in step.
  ##     `collect Left to left` says which two hands it joins in letters it is already made of.
  ##   That is why this takes finished name rather than being folded into naming.
  ##     Routines `phrase`, `label` and `nameCompound` all spell hands one way.
  ##     So reader of any of them can be told apart same way.
  ##   Words are stretches of letters.
  ##     Everything else rides along with words it sits between.
  ##       That is spaces, commas, and hyphens in `Left-to-left`.
  ##     So name comes back in order it was written, and joins back into itself exactly.
  var
    plain = ""
    word = ""

  func hand(word: string): Named =
    ## Read one word as hand, where it is one.
    ##   Abbreviations count as much as words.
    ##     Routine `brief` shortens name to its letters precisely because letter has case.
    ##       So letter says whose hand it is on its own.
    ##     In matrix's margin, `L to l` is same sentence as `Left to left` in drawing.
    ##   `L` and `l` are only one-letter words this vocabulary has.
    ##     So nothing else can be caught by reading them.
    for side in Side:
      if word == nameLead(side) or word == nameBrief(side):
        return ("", some side, none(Site))
    for site in Site:
      if word == nameFollow(site) or word == nameBrief(site):
        return ("", none(Side), some site)
    ("", none(Side), none(Site))

  func flush(text: string): seq[Named] =
    ## Close word run so far as one stretch that names no hand.
    if text.len > 0: @[(text, none(Side), none(Site))] else: @[]

  for character in said & " ":
    if character in {'a'..'z', 'A'..'Z'}:
      word.add character
      continue
    let read = hand(word)
    if read.lead.isSome or read.follow.isSome:
      result.add flush(plain)
      result.add (word, read.lead, read.follow)
      plain = ""
    else:
      plain.add word
    plain.add character
    word = ""
  # Trailing space this walked one character past is not part of name.
  plain.setLen(plain.len - 1)
  result.add flush(plain)


func spell(frame: Frame, as_brief: bool): string =
  ## Name frame in words or in letters, through one rule that `describe` and `brief` share.
  ##   Frame that holds nothing is `free` either way: already as short as shortest name.

  func connection(side: Side, site: Site, joiner: string, as_brief: bool): string =
    ## Name one connection, in words or in letters.
    ##   Takes `as_brief` rather than closing over it.
    ##     Compiler runs `describe` too (`spokes.boundsSpokes`).
    ##     It failed on closure in binary that also runs it.
    if as_brief: nameBrief(side) & joiner & nameBrief(site)
    else: describeConnection(side, site, joiner)

  case frame.countHolds
  of 0:
    "free"
  of 1:
    let side = if frame.hold[Side.Left].isSome: Side.Left else: Side.Right
    connection(side, frame.hold[side].get, " to ", as_brief)
  else:
    let
      first = if frame.over.isSome: frame.over.get else: Side.Left
      joiner = if frame.over.isSome: " over " else: " and "
    connection(first, frame.hold[first].get, "-to-", as_brief) & joiner &
        connection(other(first), frame.hold[other(first)].get, "-to-", as_brief)


func describe*(frame: Frame): string =
  ## Name frame in vocabulary of ontology.
  ##   Frame that holds nothing is `free`, and not `open`, which is taken.
  ##     Dancers call hand-to-hand frame named here `Left-to-right and Right-to-left` open
  ##         position.
  ##     Reader who knows dance would meet `open` on picture with no connection in it at all.
  ##       They would read it as one with two.
  ##   `free` is what frame already is.
  ##     It says so in word this vocabulary already uses for hand nobody holds.
  ##     It is frame where all four of them are.
  spell(frame, as_brief = false)


func brief*(frame: Frame): string =
  ## Name frame in as few letters as still say which frame it is.
  ##   `Left-to-left over Right-to-right` is name.
  ##     It will not fit down side of matrix, or across top of it.
  ##     There choice is between abbreviating it and wrapping it over three lines.
  ##     Wrapped, reader has to parse paragraph per axis; abbreviated,
  ##         `L-to-l over R-to-r` is read in one glance.
  ##   Nothing is lost, because hand's case is whole of what says whose it is.
  ##     Letter has case: `L` is lead's where `l` is follow's, exactly as words are.
  ##     See `nameLead`.
  ##   Frame that holds nothing is not abbreviated.
  ##     `free` is already as short as shortest of these, so there is nothing to take out of it.
  ##   Spelled by same rule as `describe` (`spell`), so two names cannot disagree.
  spell(frame, as_brief = true)


func position*(frame: Frame): string =
  ## Name frame position: which hands hold what, without order of arms.
  ##   Workbook asks whether two crossing orders are one position or two.
  ##     They are one position and two states.
  ##   No couple can pass between them without `cut`, but by whole turn held above, through
  ##       neutral (`rotation.canonical`).
  ##     So machine that merged them would offer move arms forbid.
  ##     Naming scheme that separated them would report new position every time arm changed
  ##         height.
  ##   Keeping both readings costs one function.
  var plain = frame
  plain.over = none(Side)
  plain.describe


func key*(frame: Frame): string =
  ## Encode frame as short stable identifier for storage and markup.
  for side in Side:
    result.add(
      if frame.hold[side].isNone:
        '-'
      else:
        case frame.hold[side].get
        of Site.LeftHand: 'l'
        of Site.RightHand: 'r'
    )
  result.add(
    if frame.over.isNone: '.'
    elif frame.over.get == Side.Left: 'L'
    else: 'R'
  )


func fromKey*(key: string): Option[Frame] =
  ## Decode frame identifier, rejecting anything that is not valid frame.
  if key.len != 3:
    return none(Frame)
  var frame = Frame()
  for index, side in [Side.Left, Side.Right]:
    frame.hold[side] =
      case key[index]
      of '-': none(Site)
      of 'l': some(Site.LeftHand)
      of 'r': some(Site.RightHand)
      else: return none(Frame)
  frame.over =
    case key[2]
    of '.': none(Side)
    of 'L': some(Side.Left)
    of 'R': some(Side.Right)
    else: return none(Frame)
  if frame.isValid: some(frame) else: none(Frame)
