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

  Bench* {.pure.} = enum  ## Define settings of work bench, some of which share words of values.
    Crack = "crack"
    Leak = "leak"
    Motion = "motion"
    Paint = "paint"
    Heat = "heat"
    Speed = "speed"
    Clear = "clear"

  Turn* {.pure.} = enum  ## Define setting that takes name of signal.
    Take = "take"

  Gate* {.pure.} = enum  ## Define settings of gate, whose program refuses one value itself.
    Port = "port"
    Door = "door"

  Shelf* {.pure.} = enum  ## Define settings of shelf, three actions of words, and two buttons.
    Order = "order"
    Find = "find"
    Lend = "lend"
    Return = "return"
    Clear = "clear"
    Again = "again"
    Mode = "mode"


const WORDS_TAKEN*: Words = ["That port is taken.", "se pilno"]  ## Say why gate refuses port.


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


func described*(bench: Bench): Described =
  ## Give row of bench: "plant" turns two of three switches on, "bare" means other value to paint,
  ##     and "harder" goes by other step for speed than for heat.
  func switch(name: string, off: seq[string] = @[], on: seq[string] = @[]): Described =
    ## Give row that is on or off, with words of its own for both.
    Described(shown: [name, name], helps: [name, name], kind: Kind.Thing, first: "off", values: @[
      Value(name: "off", shown: ["off", "mipri"], said: off),
      Value(name: "on", shown: ["on", "jarco"], said: on),
    ])
  case bench
  of Bench.Crack: "crack".switch(off = @["bare"], on = @["plant"])
  of Bench.Leak: "leak".switch(on = @["plant"])
  of Bench.Motion: "motion".switch
  of Bench.Paint: Described(
    shown: ["paint", "cinta"], helps: ["paint", "cinta"], kind: Kind.Thing, first: "red", values: @[
      Value(name: "red", shown: ["red", "xunre"]),
      Value(name: "none", shown: ["none", "no da"], said: @["bare"]),
    ])
  of Bench.Heat, Bench.Speed: Described(
    shown: [$bench, $bench], helps: [$bench, $bench], kind: Kind.Amount, low: 0, high: 60,
    steps: @[("harder", if bench == Bench.Heat: 2.0 else: 5.0)], first: "20"
  )
  of Bench.Clear:
    Described(shown: ["Clear each fault", "vimcu"], said: @["mend"], has_value: false)


func pressed*(settings: Settings[Bench], action: Bench): Settings[Bench] =
  ## Give each fault of bench its first value, which is all that its one button does.
  settings.withFirst({Bench.Crack, Bench.Leak})


func described*(turn: Turn): Described = Bench.Motion.described
  ## Give row that is on or off.


func described*(gate: Gate): Described =
  ## Give row of gate: one amount, and one switch.
  if gate == Gate.Door: Bench.Motion.described
  else: Described(shown: ["port", "vrogai"], helps: ["port", "vrogai"], kind: Kind.Amount, low: 1,
      high: 90, first: "80")


func described*(shelf: Shelf): Described =
  ## Give row of shelf.
  case shelf
  of Shelf.Order: Bench.Motion.described
  of Shelf.Find: Described(shown: ["find a book", "sisku"], said: @["look for", "search"],
      has_value: false, kind: Kind.Text, high: 12)
  of Shelf.Lend, Shelf.Return: Described(shown: [$shelf & " it", "jbera"], said: @["book"],
      has_value: false, kind: Kind.Text, high: 12)
  of Shelf.Clear: Bench.Clear.described
  of Shelf.Again: Described(shown: ["Find a book again", "sisku krefu"], has_value: false)
  of Shelf.Mode: Described(shown: ["Find mode", "sisku tadji"], helps: ["mode", "tadji"],
      kind: Kind.Thing, first: "off", values: VALUES_SWITCH)


func pressed*(settings: Settings[Shelf], action: Shelf): Settings[Shelf] =
  ## Clear order, as program does that knows no more than how to start.
  if action == Shelf.Clear: initSettings[Shelf]() else: settings


func sought*(
  settings: Settings[Shelf], action: Option[Shelf], words: seq[string]
): Sought[Shelf] =
  ## Lead word `starch` to order, though it is one letter off `search`.
  for word in words:
    if word == "starch": result.action = some(Shelf.Order)
    else: result.missed.add word


func ran*(
  settings: Settings[Gate], action: Gate, parameters: openArray[Parameter]
): Outcome[Settings[Gate]] =
  ## Set one value, save port that is taken already, which no table can say.
  ##   Named type leads to routine of module, which would else call this one again.
  if action == Gate.Port and parameters[0].amount == 25:
    Outcome[Settings[Gate]](state: settings, problem: some(WORDS_TAKEN))
  else: ran[Gate](settings, action, parameters)


static:
  for bench in Bench: doAssert bench.described.faults.len == 0, "Row of `" & $bench & "` is whole."
  doAssert Turn.Take.described.faults.len == 0, "Row of `take` is whole."
  for shelf in Shelf: doAssert shelf.described.faults.len == 0, "Row of `" & $shelf & "` is whole."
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
