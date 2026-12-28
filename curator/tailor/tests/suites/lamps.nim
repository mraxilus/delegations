## Define lamp: smallest program of settings, whose table holds each kind of value.
##   Two settings are on or off, so that line which says "off" alone fits both of them.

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

  Lamp* = Settings[Setting]  ## Define state of lamp.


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
]
  ## Describe each setting of lamp.


func described*(setting: Setting): Described = LUT_DESCRIBED_BY_SETTING[setting]
  ## Read row of table.


static:
  for setting in Setting:
    doAssert setting.described.faults.len == 0,
      "Row of `" & $setting & "` should be whole; got `" & setting.described.faults.join("; ") &
        "`."


func sought*(lamp: Lamp, act: Option[Setting], words: seq[string]): Sought[Setting] =
  ## Lead word "bright" to light, as tag would, and word "soft" to two settings alike.
  for word in words:
    if word == "bright": result.act = some(Setting.Light)
    elif word == "soft": result.between = @[Setting.Light, Setting.Shade]
    else: result.missed.add word
