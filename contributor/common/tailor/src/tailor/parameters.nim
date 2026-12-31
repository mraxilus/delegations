## Define parameters that actions take, and what each action needs of them.
##   Six kinds follow six tasks of Foley, Wallace and Chan (1984), where stroke is called path.
##   Action names kinds of its parameters and nothing of any modality, so table of actions is whole
##       interface.
##   Each parameter has one form in text, which stands in line, in file and in answer of page.
##     Cost: modality that knows more than parameter holds, as pen with its pressure, loses that.
##     Step of amount opens with `+=` or `-=`, since `-2` is value where amount can be below zero.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ./[amounts, places, texts, words]


type  #  Define parameters, and what action needs.
  Kind* {.pure.} = enum  ## Define what parameter of action is made of.
    Thing, Place, Direction, Stroke, Amount, Text

  Parameter* = object  ## Define one parameter that action takes.
    case kind*: Kind
    of Kind.Thing: thing*: string  ## Name thing, or value out of short list.
    of Kind.Place: place*: Point
    of Kind.Direction: direction*: Direction
    of Kind.Stroke: stroke*: seq[Point]
    of Kind.Amount:
      amount*: float
      is_step*: bool  ## Tell whether amount adds to one that thing has.
    of Kind.Text: text*: string

  Slot* = object  ## Define parameter that action needs.
    kind*: Kind
    low*, high*: float  ## Bound amount; high one bounds letters of text too, where it is above 0.
    step*: float = 1  ## Hold gap between two amounts next to each other.
    is_smooth*: bool  ## Tell whether amount can stand between two steps.

  Needs* = object  ## Define all that action needs, and how it ends.
    slots*: seq[Slot]  ## Hold each parameter, in order of text.
    is_making*: bool = false
      ## Tell whether action makes thing, which file names before its parameters.
    is_lasting*: bool = false
      ## Tell whether action waits for its next value once it ran; one that ends in words does not.

  Outcome*[S] = object  ## Define state after action, or why action did nothing.
    state*: S
    thing*: Option[string]  ## Name thing that action touched.
    problem*: Option[Words]  ## Hold reason of refusal.



#[ Constructors ]#

func initThing*(name: string): Parameter = Parameter(kind: Kind.Thing, thing: name)
  ## Build parameter that names thing.

func initPlace*(point: Point): Parameter = Parameter(kind: Kind.Place, place: point)
  ## Build parameter that gives place.

func initDirection*(direction: Direction): Parameter =
  ## Build parameter that gives direction.
  Parameter(kind: Kind.Direction, direction: direction)

func initStroke*(stroke: seq[Point]): Parameter = Parameter(kind: Kind.Stroke, stroke: stroke)
  ## Build parameter that gives stroke.

func initAmount*(amount: float, is_step = false): Parameter =
  ## Build parameter that gives amount, or steps that add to one.
  Parameter(kind: Kind.Amount, amount: amount, is_step: is_step)

func initAmount*(amount: int, is_step = false): Parameter = initAmount(float(amount), is_step)
  ## Build parameter that gives whole amount.

func initText*(text: string): Parameter = Parameter(kind: Kind.Text, text: text)
  ## Build parameter that gives words.



#[ Amounts ]#

func scale*(slot: Slot): Scale =
  ## Give amounts that slot takes.
  Scale(low: slot.low, high: slot.high, step: slot.step, is_smooth: slot.is_smooth)


func amountUnfit*(scale: Scale, is_step = false): Words =
  ## Say between which amounts action takes one, and how far apart they are, where that refused it.
  let has_step = is_step or (scale.step != 1 and not scale.is_smooth)
  amountUnfit(scale.low.toText, scale.high.toText, if has_step: scale.step.toText else: "")



#[ Text ]#

func toText*(direction: Direction): string = LUT_NAME_BY_DIRECTION[direction][Language.English]
  ## Write direction as line and file hold it.


func toText*(parameter: Parameter): string =
  ## Write parameter as line and file hold it.
  case parameter.kind
  of Kind.Thing: parameter.thing.toWord
  of Kind.Place: parameter.place.toDigits
  of Kind.Direction: parameter.direction.toText
  of Kind.Stroke: parameter.stroke.mapIt(it.toDigits).join(" ")
  of Kind.Amount:
    if not parameter.is_step: parameter.amount.toText
    else: (if parameter.amount < 0: "-=" else: "+=") & abs(parameter.amount).toText
  of Kind.Text: parameter.text.toLiteral


func `==`*(a, b: Parameter): bool = a.kind == b.kind and a.toText == b.toText
  ## Tell whether two parameters give same thing.


func toText*(action: string, parameters: openArray[Parameter], name = none(string)): string =
  ## Write action with its parameters, as `(move clock 45)`; name goes to thing that action makes.
  ##   Name that opens with no letter takes marks, since reader would take it for first parameter.
  var words = parameters.mapIt(it.toText)
  if name.isSome:
    let is_opened = name.get.len > 0 and name.get[0] in Letters
    words.insert(if is_opened: name.get.toWord else: name.get.toLiteral)
  "(" & (action & words).join(" ") & ")"



#[ Reading ]#

func toParameter*(slot: Slot, word: Span): Result[Parameter] =
  ## Read word of text as parameter that slot takes, or say what it takes.
  let text = word.word
  case slot.kind
  of Kind.Thing: result.value = some(initThing(text))
  of Kind.Text: result.value = some(initText(text))
  of Kind.Place, Kind.Stroke:
    let point = text.toPoint
    if point.isSome: result.value = some(initPlace(point.get))
    else: result.problem = Message.PlaceNumber.words
  of Kind.Direction:
    for direction in Direction:
      if direction.toText == text: result.value = some(initDirection(direction))
    if result.value.isNone: result.problem = Message.DirectionUnfit.words
  of Kind.Amount:
    # Sign alone steps amount that never goes below zero, and is part of any other one.
    let
      is_told = text.startsWith("+=") or text.startsWith("-=")
      is_signed = text.len > 0 and text[0] in {'+', '-'}
      bare = if is_told: text[2..^1] else: text
      amount = bare.toAmount
    if amount.isNone or (is_told and bare[0] in {'+', '-'}):
      result.problem = Message.AmountUnfit.words
      return
    let is_below = is_told and text[0] == '-'
    result.value = some(initAmount(if is_below: -amount.get else: amount.get,
      is_step = is_told or (is_signed and slot.low >= 0)))
