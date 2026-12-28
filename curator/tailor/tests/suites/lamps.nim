## Define lamp: smallest program with no places, whose acts last until person leaves them.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ../../src/tailor


type  #  Define lamp, and acts on it.
  Setting* {.pure.} = enum  ## Define each setting of lamp by its name in text.
    Light = "light"
    Shade = "shade"
    Label = "label"

  Lamp* = object  ## Define state of lamp.
    light*: int = 20
    shade*: string = "paper"
    label*: string = "desk"


const SHADES* = ["paper", "glass", "cloth"]  ## List shades that lamp can take.


func needs*(act: Setting): Needs =
  ## Give parts that act takes.
  let slot =
    case act
    of Setting.Light: Slot(kind: Kind.Amount, low: 0, high: 60, step: 5)
    of Setting.Shade: Slot(kind: Kind.Thing)
    of Setting.Label: Slot(kind: Kind.Text)
  Needs(slots: @[slot], is_lasting: true)


func find*(lamp: Lamp, point: Point): Option[string] = none(string)
  ## Name nothing, since lamp has no places.

func place*(lamp: Lamp, name: string): Option[Point] = none(Point)
  ## Give no place, for same reason.


func offers*(lamp: Lamp, act: Option[Setting], given: openArray[Part]): seq[string] =
  ## Name shades where act takes one.
  if act == some(Setting.Shade): SHADES.toSeq else: @[]


func current*(lamp: Lamp, act: Setting, given: openArray[Part]): Option[Part] =
  ## Give value that setting has now.
  case act
  of Setting.Light: some(initAmount(lamp.light))
  of Setting.Shade: some(initThing(lamp.shade))
  of Setting.Label: some(initText(lamp.label))


func ran*(lamp: Lamp, act: Setting, parts: openArray[Part]): Outcome[Lamp] =
  ## Set one value of lamp.
  result.state = lamp
  let part = parts[0]
  case act
  of Setting.Light:
    let light = if part.is_step: lamp.light + part.amount else: part.amount
    if light notin 0..60: result.problem = some("The light goes from 0 to 60.")
    else: result.state.light = light
  of Setting.Shade:
    if part.thing notin SHADES: result.problem = some("A shade is " & SHADES.join(", ") & ".")
    else: result.state.shade = part.thing
  of Setting.Label: result.state.label = part.text
