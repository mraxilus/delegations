## Define parts that acts take, and what each act needs of them.
##   Six kinds follow six acts of Foley, Wallace and Chan (1984), where stroke is called path.
##   Act names kinds of its parts and nothing of any medium, so table of acts is whole interface.
##   Each part has one form in text, and that form stands in line, in file and in answer of page.
##     Cost: medium that knows more than part holds, as pen with its pressure, loses that part.
##     Step of amount opens with `+=` or `-=`, since `-2` is value where amount can be below zero.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ./[amounts, places, texts, words]


type  #  Define parts, and what act needs.
  Kind* {.pure.} = enum  ## Define what part of act is made of.
    Thing, Place, Direction, Stroke, Amount, Text

  Part* = object  ## Define one part that act takes.
    case kind*: Kind
    of Kind.Thing: thing*: string  ## Name thing, or value out of short list.
    of Kind.Place: place*: Point
    of Kind.Direction: direction*: Direction
    of Kind.Stroke: stroke*: seq[Point]
    of Kind.Amount:
      amount*: float
      is_step*: bool  ## Tell whether amount adds to one that thing has.
    of Kind.Text: text*: string

  Slot* = object  ## Define part that act needs.
    kind*: Kind
    low*, high*: float  ## Bound amount; high one bounds letters of text too, where it is above 0.
    step*: float = 1  ## Hold gap between two amounts next to each other.
    is_smooth*: bool  ## Tell whether amount can stand between two steps.

  Needs* = object  ## Define all that act needs, and how it ends.
    slots*: seq[Slot]  ## Hold each part, in order of text.
    is_making*: bool = false  ## Tell whether act makes thing, which file names before its parts.
    is_lasting*: bool = false
      ## Tell whether act waits for its next value once it ran; act that ends in words never does.

  Outcome*[S] = object  ## Define state after act, or why act did nothing.
    state*: S
    thing*: Option[string]  ## Name thing that act touched.
    problem*: Option[Words]  ## Hold reason of refusal.



#[ Constructors ]#

func initThing*(name: string): Part = Part(kind: Kind.Thing, thing: name)
  ## Build part that names thing.

func initPlace*(point: Point): Part = Part(kind: Kind.Place, place: point)
  ## Build part that gives place.

func initDirection*(direction: Direction): Part =
  ## Build part that gives direction.
  Part(kind: Kind.Direction, direction: direction)

func initStroke*(stroke: seq[Point]): Part = Part(kind: Kind.Stroke, stroke: stroke)
  ## Build part that gives stroke.

func initAmount*(amount: float, is_step = false): Part =
  ## Build part that gives amount, or steps that add to one.
  Part(kind: Kind.Amount, amount: amount, is_step: is_step)

func initAmount*(amount: int, is_step = false): Part = initAmount(float(amount), is_step)
  ## Build part that gives whole amount.

func initText*(text: string): Part = Part(kind: Kind.Text, text: text)
  ## Build part that gives words.



#[ Amounts ]#

func scale*(slot: Slot): Scale =
  ## Give amounts that slot takes.
  Scale(low: slot.low, high: slot.high, step: slot.step, is_smooth: slot.is_smooth)


func amountUnfit*(scale: Scale, is_step = false): Words =
  ## Say between which amounts act takes one, and how far apart they are, where that refused it.
  let has_step = is_step or (scale.step != 1 and not scale.is_smooth)
  amountUnfit(scale.low.toText, scale.high.toText, if has_step: scale.step.toText else: "")



#[ Text ]#

func toText*(direction: Direction): string = LUT_NAME_BY_DIRECTION[direction][Language.English]
  ## Write direction as line and file hold it.


func toText*(part: Part): string =
  ## Write part as line and file hold it.
  case part.kind
  of Kind.Thing: part.thing.toWord
  of Kind.Place: part.place.toDigits
  of Kind.Direction: part.direction.toText
  of Kind.Stroke: part.stroke.mapIt(it.toDigits).join(" ")
  of Kind.Amount:
    if not part.is_step: part.amount.toText
    else: (if part.amount < 0: "-=" else: "+=") & abs(part.amount).toText
  of Kind.Text: part.text.toLiteral


func `==`*(a, b: Part): bool = a.kind == b.kind and a.toText == b.toText
  ## Tell whether two parts give same thing.


func toText*(act: string, parts: openArray[Part], name = none(string)): string =
  ## Write act with its parts, as `(move clock 45)`; name goes to thing that act makes.
  ##   Name that opens with no letter takes marks, since reader would take it for first part.
  var words = parts.mapIt(it.toText)
  if name.isSome:
    let is_opened = name.get.len > 0 and name.get[0] in Letters
    words.insert(if is_opened: name.get.toWord else: name.get.toLiteral)
  "(" & (act & words).join(" ") & ")"



#[ Reading ]#

func toPart*(slot: Slot, word: Span): Result[Part] =
  ## Read word of text as part that slot takes, or say what it takes.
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
