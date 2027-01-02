## Give window colours of page, and looks of its boxes, off one style sheet.
##   Colours are read from `pages/works.html` as compiler runs, so neither target holds copy.
##     Cost: window compiles only where style sheet still names each colour by one property.
##   Sizes of boxes stand beside what draws them, in `panel_window.nim`.
##     Style sheet gives those by flow of browser, which window has not.

{.experimental: "strictFuncs".}

import std/strutils

import glazier/panes

import ../src/works except Colour  # That of window is meant here.
import ./counts


type
  Hue* {.pure.} = enum  ## Define each colour of page, in order that style sheet names them.
    Ground, Raised, Line, Ink, Soft, Accent, OnAccent

  Hues = array[Hue, Colour]


const  #  Name where style sheet stands, and each property in it.
  SHELL = staticRead("../pages/works.html")
  LUT_PROPERTY_BY_HUE: array[Hue, string] = [
    "--ground", "--raised", "--line", "--ink", "--soft", "--accent", "--on-accent",
  ]
    ## Hold property of style sheet that gives each colour.


func rules(opening: string): string =
  ## Give what stands between opening of rule and brace that ends it.
  let at = SHELL.find("\n" & opening & " {")
  doAssert at >= 0, "Style sheet should hold rule; got none for `" & opening & "`."
  let first = at + opening.len + 3
  SHELL[first..<SHELL.find('}', first)]


func colour(rules, property: string): Colour =
  ## Read colour that rules give property, which is six digits after `#`.
  let at = rules.find(property & ": #")
  doAssert at >= 0, "Rule should give colour; got none for `" & property & "`."
  let first = at + property.len + 3

  func light(place: int): float = float(parseHexInt(rules[first+place..first+place+1])) / 255
    ## Read one light of colour.

  Colour(red: light(0), green: light(2), blue: light(4), alpha: 1)


func constructHues(): array[WorkDrawn, Hues] {.compileTime.} =
  ## Read colours of each work; first one has those of root, and each other one names its own.
  for work in WorkDrawn.low..WorkDrawn.high:
    let rules = rules(if work == WorkDrawn.low: ":root" else: ":root[data-work=\"" & $work & "\"]")
    for hue in Hue: result[work][hue] = rules.colour(LUT_PROPERTY_BY_HUE[hue])


func constructDots(): array[StageShown, Colour] {.compileTime.} =
  ## Read colour of each stage, by which row of list and bar of page name it.
  let rules = rules(".cost")
  for stage in StageShown.low..StageShown.high: result[stage] = rules.colour("--" & $stage)


const
  LUT_HUES_BY_WORK* = constructHues()  ## Hold colours that page takes of each picture.
  LUT_COLOUR_BY_STAGE* = constructDots()  ## Hold colour of each stage.
