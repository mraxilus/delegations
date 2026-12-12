## Translate what simulation reads into words dance agreed.
##
##   Simulation names what it measures for body: torso band, fore aspect, elbow
##       forward.  Dance names same readings low, wrap and elbow forward.  This
##       module is only place where one becomes other.
##   Report (`verdicts`) and laws (`test_asks`, `test_words`) read this one table.
##     Rejected: copy in each, which can drift until one pose carries two answers.
##     Cost: module sits under `simulation`, which otherwise puts no word of dance on anything it
##         measures.  Accepted: translation stays visible, in one file that names itself.
##   Words are `GLOSSARY.md`'s, and `tests/suites/test_glossary` holds every string here
##       to it.
##
##   |---------------------------|------------------|
##   | Simulation reads          | Dance says       |
##   |---------------------------|------------------|
##   | Band.Torso                | low              |
##   | Band.Neck                 | high             |
##   | Band.Crown                | above            |
##   | Aspect.Fore               | wrap             |
##   | Aspect.Aft                | lock             |
##   | no reading at all         | open             |
##   | not pressing              | (led)            |
##   | elbow fore, aspect aft    | , elbow forward  |
##   | Body.One                  | lead's           |
##   | Body.Two                  | follow's         |
##   | quarters each sees other  | facing           |
##   |---------------------------|------------------|

{.experimental: "strictFuncs".}

import std/[options, strutils]

import ./[body, hold, read, rig, walk]


const  #  Name each reading as dance names it, and each side one dancer turns to other.
  LUT_WORD_BY_BAND*: array[Band, string] =
    [Band.Torso: "low", Band.Neck: "high", Band.Crown: "above"]
    ## Name height arm is carried at.
    ##   Typed by `Band`, so band without word fails at build.
  LUT_WORD_BY_ASPECT*: array[Aspect, string] = [Aspect.Fore: "wrap", Aspect.Aft: "lock"]
    ## Name face of its own body held hand is carried to.
    ##   Typed by `Aspect`, so aspect without word fails at build.
  WORD_OPEN* = "open"  ## Name arm on neither face of its own body.
  WORD_LED* = "led"  ## Name arm carried to its face but not pressing body.
  WORD_ELBOW_FORE* = "elbow forward"  ## Name elbow in front of body, on arm behind back.
  SIDES = ["Face", "Starboard", "Back", "Port"]
    ## Name side each dancer turns to other, by quarters at which they see other.
    ##   Quarters count clockwise from own front (`body.quartersTo`).
    ##   Port and starboard name sides of body, so facing never reads as hold.

  #  Name each state two stand in to one another, by quarters clockwise (`body.quartersTo`).
  #    Keys are where lead sees follow, then where follow sees lead.
  #    Name gives lead's side, then follow's, as glossary does, such as `Face-to-port`.
  LUT_FACING_BY_QUARTERS* = block:
    var lut: array[0..3, array[0..3, string]]
    for by_lead in 0..3:
      for by_follow in 0..3:
        lut[by_lead][by_follow] = SIDES[by_lead] & "-to-" & SIDES[by_follow].toLowerAscii
    lut


func facingName*(stances: array[Body, Stance]): Option[string] =
  ## Name state two stand in to one another, as dance names it (`LUT_FACING_BY_QUARTERS`).
  ##   None between quarters, where body sees other at no one side.
  let (lead, follow) = (quartersTo(stances, Body.One), quartersTo(stances, Body.Two))
  if lead.isSome and follow.isSome: some(LUT_FACING_BY_QUARTERS[lead.get][follow.get])
  else: none(string)


func whose(hand: Hand): string =
  ## Name dancer whose arm reading is about.
  if hand.body == Body.One: "lead's" else: "follow's"


func said*(lying: Option[Lying], band: Band): string =
  ## Write where held arm lies, in words dance uses.
  ##   Arm over head is on axis couple turn about, so it winds round nothing.
  ##     So it carries no modifier, and band alone answers.
  ##   Elbow forward is named only behind back.
  ##     There it is what lets arm reach at all, and drawing cannot show it.
  if band == Band.Crown:
    return LUT_WORD_BY_BAND[band]
  if lying.isNone:
    return WORD_OPEN
  let
    way = LUT_WORD_BY_ASPECT[lying.get.aspect]
    at = LUT_WORD_BY_BAND[lying.get.band]
    held = if lying.get.is_pressing: "" else: " (" & WORD_LED & ")"
    elbow =
      if lying.get.is_elbow_fore and lying.get.aspect == Aspect.Aft: ", " & WORD_ELBOW_FORE
      else: ""
  way & " " & at & held & elbow


func why*(walk: Walk): string =
  ## Say what refuses, in few words that table cell or page can show.
  ##   Short register.  `hold.says` answers same question in whole sentence,
  ##       for viewer that has room for one.
  if not walk.is_stopped: return "no block"
  case walk.why
  of Stop.None: "holds"
  of Stop.Span: whose(walk.whose.get) & " span"
  of Stop.Twist: whose(walk.whose.get) & " shoulder, twist"
  of Stop.Elbow: whose(walk.whose.get) & " elbow"
  of Stop.Wrist: whose(walk.whose.get) & " wrist"
  of Stop.Swing: whose(walk.whose.get) & " shoulder, swing"
  of Stop.Through: whose(walk.whose.get) & " arm through a body"
  of Stop.Arms: "arm through arm"
  of Stop.Crossed: "arms cross above elbow"
  of Stop.Band: whose(walk.whose.get) & " hand off band"
