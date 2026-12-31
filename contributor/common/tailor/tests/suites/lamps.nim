## Define lamp: smallest program of settings, whose table holds each kind of value.
##   Two settings are on or off, so that line which says "off" alone fits both of them.
##   Tilt goes below zero by halves, and reach is as wide as distance of `pga_visualiser`.

{.experimental: "strictFuncs".}

import std/[options, strutils]

import ../../src/tailor


type  #  Define lamp by its settings.
  Setting* {.pure.} = enum  ## Define each setting of lamp by its name in text.
    Light = "light"
    Shade = "shade"
    Label = "label"
    Timer = "timer"
    Glow = "glow"
    Tilt = "tilt"
    Reach = "reach"

  Lamp* = Settings[Setting]  ## Define state of lamp.

  Dial* {.pure.} = enum  ## Define dials whose name leads number, or whose digits run alone.
    Point = "point"
    Plus = "plus"
    Share = "share"
    Tone = "tone"
    Depth = "depth"


const LUT_DESCRIBED_BY_SETTING: array[Setting, Described] = [
  Setting.Light: Described(
    shown: ["Light", "gusni"], helps: ["How bright", "lo ni gusni"], said: @["letters"],
    kind: Kind.Amount, low: 0, high: 60, step: 5, steps: @[("brighter", 10)], first: "20"
  ),
  Setting.Shade: Described(
    shown: ["Shade", "gacri"], helps: ["What covers it", "lo gacri"],
    kind: Kind.Thing, first: "paper", values: @[
      Value(name: "paper", shown: ["paper", "pelji"]),
      Value(name: "glass", shown: ["glass", "blaci"], said: @["clear glass"]),
      Value(name: "cloth", shown: ["cloth", "bukpu"]),
    ]
  ),
  Setting.Label: Described(
    shown: ["Label", "tcita"], helps: ["Words on it", "lo valsi"],
    kind: Kind.Text, high: 20, first: "desk"
  ),
  Setting.Timer: Described(
    shown: ["Timer", "tcika"], helps: ["Whether it goes out", "lo nu sisti"],
    kind: Kind.Thing, values: VALUES_SWITCH, first: "off"
  ),
  Setting.Glow: Described(
    shown: ["Glow", "carmi"], helps: ["Whether it glows", "lo nu carmi"],
    kind: Kind.Thing, values: VALUES_SWITCH, first: "on"
  ),
  Setting.Tilt: Described(
    shown: ["Tilt", "salpo"], helps: ["How far it leans", "lo ni salpo"],
    kind: Kind.Amount, low: -3, high: 3, step: 0.5, steps: @[("steeper", 1.5)], first: "0"
  ),
  Setting.Reach: Described(
    shown: ["Reach", "darno"], helps: ["How far it shines", "lo ni darno"],
    kind: Kind.Amount, low: 1e-13, high: 5e8, step: 0.5, is_smooth: true, first: "1"
  ),
]
  ## Describe each setting of lamp.


func described*(setting: Setting): Described = LUT_DESCRIBED_BY_SETTING[setting]
  ## Read row of table.


func described*(dial: Dial): Described =
  ## Give row of dial: two go up to 60, one goes by tenths, one goes below zero, and one is smooth.
  let (low, high, step) =
    case dial
    of Dial.Point, Dial.Plus: (0.0, 60.0, 1.0)
    of Dial.Share: (0.0, 1.0, 0.1)
    of Dial.Tone: (-3.0, 3.0, 1.0)
    of Dial.Depth: (0.0, 5.0, 1.0)
  Described(shown: [$dial, $dial], helps: [$dial, $dial], kind: Kind.Amount, low: low, high: high,
      step: step, is_smooth: dial in {Dial.Point, Dial.Depth}, first: "0")


static:
  for dial in Dial: doAssert dial.described.faults.len == 0, "Row of `" & $dial & "` is whole."
  for setting in Setting:
    doAssert setting.described.faults.len == 0,
      "Row of `" & $setting & "` should be whole; got `" & setting.described.faults.join("; ") &
        "`."


func sought*(lamp: Lamp, action: Option[Setting], words: seq[string]): Sought[Setting] =
  ## Lead word "bright" to light, as tag would, and word "soft" to two settings alike.
  for word in words:
    if word == "bright": result.action = some(Setting.Light)
    elif word == "soft": result.between = @[Setting.Light, Setting.Shade]
    else: result.missed.add word
