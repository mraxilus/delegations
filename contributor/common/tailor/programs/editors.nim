## Define editor whose settings one table describes: program that tests module on settings.
##   Page shows short Lojban text, and each setting changes how that text looks.
##   Project keeps topics and plain descriptions in text of its own (`curations.nim`).
##     Setting that nobody described stands in no menu, and answers to nothing here.
##     Four settings wait so, for person who tries to add one on page.
##   State holds values and text of project, so undo gives both back.
##     Text of person stays out of state, so undo keeps comments that person wrote since.
##   Lojban name of setting is what its first description gives, from wide to narrow.
##     `colour of the words` is `valsi skari`, which is how tanru reads; suite holds two alike.
##   Lojban here is choice of model, and no skilled reader has checked it.
##   Cost: routines of settings are forwarded here one by one, since state holds more than settings.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ../src/tailor

import ./[curations, findings]


type  #  Define settings, and state of page.
  Setting* {.pure.} = enum  ## Define each setting, by name that file and line give it.
    Theme = "theme"
    Typeface = "typeface"
    Size = "size"
    Spacing = "spacing"
    Glosses = "glosses"
    Bars = "bars"
    Labels = "labels"
    Colours = "colours"
    Heading = "heading"
    Weight = "weight"
    Slant = "slant"
    Width = "width"
    Edge = "edge"

  Editor* = object  ## Define value of each setting, and where project places it.
    settings*: Settings[Setting]
    places*: string  ## Hold text of project.
    curation*: Curation[Setting]  ## Hold that text as read.


const  #  Describe each setting; every menu, name, limit and file reads this table alone.
  ROOT* = "tailor"  ## Open list of file.
  LUT_DESCRIBED_BY_SETTING: array[Setting, Described] = [
    Setting.Theme: Described(
      shown: ["Theme", "papri skari"],
      helps: ["Ground and ink of the page", "lo skari be lo papri"],
      said: @["background", "colour scheme"], kind: Kind.Thing, first: "auto", values: @[
        Value(name: "auto", shown: ["auto", "zmiku"], said: @["automatic"]),
        Value(name: "light", shown: ["light", "blabi"], said: @["day", "donri", "white"]),
        Value(name: "paper", shown: ["paper", "pelji"], said: @["sepia"]),
        Value(name: "dark", shown: ["dark", "manku"], said: @["black", "nicte", "night", "xekri"]),
      ]
    ),
    Setting.Typeface: Described(
      shown: ["Typeface", "lerfu tarmi"], helps: ["Shape of the letters", "lo tarmi be lo lerfu"],
      said: @["font", "type face"], kind: Kind.Thing, first: "serif", values: @[
        Value(name: "serif", shown: ["serif", "jamfu"]),
        Value(name: "sans", shown: ["sans", "sampu"], said: @["sans serif", "simple"]),
        Value(name: "mono", shown: ["mono", "dunli"], said: @["code", "monospace", "skami"]),
      ]
    ),
    Setting.Size: Described(
      shown: ["Letter size", "lerfu barda"], helps: ["Height of the text", "lo ni barda"],
      said: @["font size", "height", "letters", "text size"], kind: Kind.Amount, low: 14, high: 40,
      unit: "px", first: "26", steps: @[
        ("big", 4), ("bigger", 4), ("cmalu", -4), ("large", 4), ("larger", 4), ("small", -4),
        ("smaller", -4),
      ]
    ),
    Setting.Spacing: Described(
      shown: ["Line spacing", "jufra canlu"],
      helps: ["Room between two sentences", "lo canlu be lo jufra"],
      said: @["gap", "line height", "room"], kind: Kind.Amount, low: 0, high: 3, step: 0.25,
      first: "1", steps: @[
        ("closer", -0.5), ("darno", 0.5), ("jibni", -0.5), ("looser", 0.5), ("tighter", -0.5),
        ("wider", 0.5),
      ]
    ),
    Setting.Glosses: Described(
      shown: ["Glosses", "valsi fanva"], helps: ["English under each word", "lo glico cnita valsi"],
      said: @["english", "gloss", "translation"], kind: Kind.Thing, values: VALUES_SWITCH,
      first: "on"
    ),
    Setting.Bars: Described(
      shown: ["Bars", "pagbu linji"], helps: ["A line under each part", "lo cnita linji"],
      said: @["bar", "lines", "underlines"], kind: Kind.Thing, values: VALUES_SWITCH, first: "on"
    ),
    Setting.Labels: Described(
      shown: ["Bar labels", "pagbu linji cmene"],
      helps: ["What each bar says of its part", "lo cmene be lo linji"], said: @["label"],
      kind: Kind.Thing, first: "meaning", values: @[
        Value(name: "meaning", shown: ["meaning", "smuni"], said: @["meanings"]),
        Value(name: "role", shown: ["role", "bridi"], said: @["roles"]),
      ]
    ),
    Setting.Colours: Described(
      shown: ["Word colours", "valsi skari"],
      helps: ["One colour for each class of word", "lo skari be lo klesi"],
      said: @["color", "colors", "colour", "word colors"], kind: Kind.Thing, values: VALUES_SWITCH,
      first: "off"
    ),
    Setting.Heading: Described(
      shown: ["Heading", "ciska cmene"], helps: ["Words above the text", "lo gapru valsi"],
      said: @["caption", "header", "title"], kind: Kind.Text, high: 40, first: "three sentences"
    ),
    Setting.Weight: Described(
      shown: ["Letter weight", "lerfu rotsu"], helps: ["Thickness of the strokes", "lo ni rotsu"],
      said: @["font weight"], kind: Kind.Amount, low: 0, high: 8, first: "0", steps: @[
        ("bolder", 1), ("heavier", 1), ("thicker", 1), ("thinner", -1),
      ]
    ),
    Setting.Slant: Described(
      shown: ["Letter slant", "lerfu salpo"], helps: ["Lean of the letters", "lo ni salpo"],
      said: @["italic"], kind: Kind.Amount, low: -20, high: 20, step: 2, unit: "°", first: "0"
    ),
    Setting.Width: Described(
      shown: ["Page width", "papri ganra"],
      helps: ["Share of the space that the text fills", "lo ni ganra"], kind: Kind.Amount, low: 40,
      high: 100, step: 5, unit: "%", first: "100"
    ),
    Setting.Edge: Described(
      shown: ["Page edge", "papri korbi"], helps: ["A line around the page", "lo linji sruri"],
      said: @["border", "frame"], kind: Kind.Thing, values: VALUES_SWITCH, first: "off"
    ),
  ]
  TEXT_PLACES* = VERSION & """

(places 1
  #Topics, and the narrower ones in each, as gismu. All else is left out.#
  (topics
    (ciska lerfu valsi pagbu)
    (tarmi skari lerfu))

  #Each setting in plain words. Its tags and its places follow from them.#
  (theme "colour of the page")
  (typeface "shape of the letters" "kind of letter")
  (size "size of the letters" "height of the text")
  (spacing "space between two sentences")
  (glosses "translation of each word" "English under each word")
  (bars "line under each part" "line for the grammar")
  (labels "name of the line under each part" "kind of grammar")
  (colours "colour of the words" "kind of word")
  (heading "name of the text" "head of the page")
)
"""
    ## Hold topics and descriptions as page ships them.
  EXAMPLES*: array[Setting.Weight..Setting.Edge, string] = [
    "weight of the letters", "slant of the letters", "width of the page", "edge around the page"
  ]
    ## Hold description that page offers for each setting which nobody placed yet.


template described*(setting: Setting): Described = LUT_DESCRIBED_BY_SETTING[setting]
  ## Name row of table.
  ##   Routine would copy whole row at each call in browser, since Nim lends no part of constant.


static:
  for setting in Setting:
    doAssert setting.described.faults.len == 0,
      "Row of `" & $setting & "` should be whole; got `" & setting.described.faults.join("; ") &
        "`."


const KEYS_FIRST* = [
  initKey("Alt+T", Setting.Theme, [initThing(FLIP)]),
  initKey("Alt+F", Setting.Typeface, [initThing(FLIP)]),
  initKey("Alt+Up", Setting.Size, [initAmount(2, is_step = true)]),
  initKey("Alt+Down", Setting.Size, [initAmount(-2, is_step = true)]),
  initKey("Alt+G", Setting.Glosses, [initThing(FLIP)]),
  initKey("Alt+B", Setting.Bars, [initThing(FLIP)]),
  initKey("Alt+L", Setting.Labels, [initThing(FLIP)]),
  initKey("Alt+C", Setting.Colours, [initThing(FLIP)]),
  initKey[Setting]("Ctrl+Z", Signal.Undo),
  initKey[Setting]("Ctrl+Y", Signal.Redo),
  initKey("Alt+Comma", Setting.Spacing, [initAmount(-0.25, is_step = true)], since = 1),
  initKey("Alt+Period", Setting.Spacing, [initAmount(0.25, is_step = true)], since = 1),
]
  ## List keys of new person; each text that browser keeps takes one with `since` once.



#[ State ]#

func withPlaces*(editor: Editor, text: string): Editor =
  ## Take text of project, and place each setting anew.
  Editor(settings: editor.settings, places: text, curation: readCuration[Setting](text))


func initEditor*(places = TEXT_PLACES): Editor =
  ## Build editor of new person, by that text of project.
  Editor(settings: initSettings[Setting]()).withPlaces(places)


func listed*(editor: Editor): seq[Setting] = editor.curation.listed
  ## List settings that stand in menu.


func isAlike*(a, b: Editor): bool = a.settings.isAlike(b.settings) and a.places == b.places
  ## Tell whether page shows both alike, since choice of value that shows already is in file alone.


func actionsOffered*(editor: Editor, actions: typedesc[Setting]): seq[Setting] =
  ## List settings of menu in order of its outline, so steps go down as eyes do.
  editor.curation.tree.order(editor.curation.placed)


func toFile*(editor: Editor): string =
  ## Write whole file of new person, with its keys.
  editor.settings.toFile(ROOT, editor.listed, KEYS_FIRST)



#[ Program ]#

func offers*(editor: Editor, action: Option[Setting], given: openArray[Parameter]): seq[string] =
  ## Name values out of short list, where action takes one.
  editor.settings.offers(action, given)

func current*(editor: Editor, action: Setting, given: openArray[Parameter]): Option[Parameter] =
  ## Give value that setting has now.
  editor.settings.current(action, given)

func find*(editor: Editor, point: Point): Option[string] = none(string)
  ## Name nothing, since editor has no places on surface.

func place*(editor: Editor, name: string): Option[Point] = none(Point)
  ## Give no place, for same reason.

func beside*(
  editor: Editor, name: string, direction: Direction, mover: Option[string]
): Option[Point] = none(Point)
  ## Give no place, for same reason.


func ran*(editor: Editor, action: Setting, parameters: openArray[Parameter]): Outcome[Editor] =
  ## Set one value; setting that stands in no menu is no action here.
  result.state = editor
  if action notin editor.listed:
    result.problem = some(actionUnknown($action))
    return
  let outcome = editor.settings.ran(action, parameters)
  result.state.settings = outcome.state
  result.problem = outcome.problem


func phrases*(editor: Editor): seq[Phrase[Setting]] =
  ## List words of table, and descriptions of project, for settings that stand in menu.
  let listed = editor.listed
  for phrase in editor.settings.phrases:
    if phrase.action.isNone or phrase.action.get in listed: result.add phrase
  for setting in listed:
    for way in editor.curation.ways[setting]:
      result.add Phrase[Setting](words: way.text.toWords, action: some(setting))


func sought*(editor: Editor, action: Option[Setting], words: seq[string]): Sought[Setting] =
  ## Lead words that no phrase holds to settings by their tags.
  editor.curation.initCatalogue.soughtTagged(action, words)
