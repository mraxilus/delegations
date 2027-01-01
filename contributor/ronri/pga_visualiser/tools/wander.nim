## Write random script that page and window both walk, to find where they part and nobody looked.
##   `alike.nim` holds states that somebody thought of, and each fault that is left stands between.
##   Seed fixes script, so walk that found fault shows it again until fault is repaired.
##   Few acts are left out, since front ends part there by design, or drive alone parts them:
##     |-----------------------------|----------------------------------------------------------|
##     | Left out                    | Why                                                      |
##     |-----------------------------|----------------------------------------------------------|
##     | keys that turn view         | window holds key for one frame, and driver of browser    |
##     |                             | for no time; both skip those that no control would take  |
##     | pointer over open list      | browser draws it itself, and gives driver no way into it |
##     | `e` and `-` in number       | page tells no text of number that is none                |
##     | section of diagnostics      | its figures are readings, which no two runs share        |
##     | files, pictures, links      | browser and system show dialog of their own              |
##     | drag at edge of drawer      | it scrolls on, and frames of both fall at other times    |
##     |-----------------------------|----------------------------------------------------------|
##   Cost: script knows nothing of what stands on screen, so act can find nothing, and does nothing.
##     Log of each side names it, so they part there too where one side alone finds it.
##   Pure, so suite reaches it.

{.experimental: "strictFuncs".}

import std/[random, strformat, strutils]

import ./alike



#[ Acts ]#

type Act = tuple[text: string, weight: int]  ## Define what act names, and how often it is taken.

const  #  List what person does, in words of `alike.nim`; weights are guesses at what finds faults.
  CLICKS: seq[Act] = @[
    ("PGA Visualiser\t0", 2), ("apply\t0", 4), ("objects\t0", 4), ("view\t0", 4), ("add\t0", 3),
    ("undo\t0", 4), ("redo\t0", 3), ("axes\t0", 1), ("grid\t0", 1), ("☰\t0", 2), ("?\t0", 1),
    ("edit\t0", 4), ("edit\t1", 2), ("edit\t2", 1), ("hide\t0", 3), ("hide\t1", 2),
    ("show\t0", 2), ("delete\t0", 2), ("delete\t1", 1), ("save\t0", 3), ("✕\t0", 3),
    ("◧\t0", 1), ("back\t0", 1), ("search\t0", 3), ("ground\t0", 3), ("o\t0", 3), ("a\t0", 2),
    ("b\t0", 2), ("c\t0", 2), ("select all\t0", 3), ("unary\t0", 2), ("binary\t0", 2),
    ("point\t0", 2), ("0\t0", 3), ("0\t3", 2), ("1\t0", 2), ("0.08\t0", 2), ("60\t0", 2),
    ("Olive\t0", 1), ("Rose\t0", 3), ("𝐦⊖\t0", 4), ("𝐦 ∧ 𝐧\t0", 4), ("—\t0", 2),
    ("touch\t0", 1),
  ]
  FIELDS = ["0\t0", "0\t2", "0.08\t0", "45\t0", "1\t0", "search\t0"]
    ## Name fields by what stands in them, for marks and drags.
  LISTS = ["Rose\t0", "𝐦⊖\t0", "𝐦 ∧ 𝐧\t0", "𝐦 + 𝐧\t0", "a\t0", "ground\t0"]
    ## Name fields that open list by what they show first.
  KEYS_ANYWHERE: seq[Act] = @[
    ("Tab", 6), ("Shift+Tab", 3), ("Enter", 3), ("Escape", 4), ("/", 5),
  ]  ## Press these wherever keyboard is; `/` goes to search.
  KEYS_HELD: seq[Act] = @[
    ("Tab", 6), ("Shift+Tab", 3), ("Enter", 3), ("Escape", 2), ("ArrowDown", 4), ("ArrowUp", 4),
    ("ArrowLeft", 3), ("ArrowRight", 3), ("Home", 2), ("End", 2), ("PageDown", 2), ("PageUp", 2),
    ("Control+a", 4), ("Control+c", 3), ("Control+v", 4), ("Control+x", 2), ("Control+z", 3),
    ("Control+y", 2), ("Delete", 2), ("Backspace", 3), ("Shift+ArrowLeft", 2), ("Shift+Home", 1),
    ("Control+ArrowLeft", 1), ("Control+Backspace", 1),
  ]  ## Press these where control may hold keyboard; drivers skip those that view would take.
  KEYS_LIST = ["ArrowDown", "ArrowDown", "ArrowUp", "End", "Home", "PageDown", "PageUp"]
    ## Press these where list may stand open; first one twice, since person does so most.
  TYPED = ["7", "42", "0.5", "x", "o"]  ## Write these there.
  VIEW = (left: 420, top: 60, right: 1430, foot: 890)  ## Move pointer inside 3D view.
  DRAWER = (left: 10, top: 60, right: 390, foot: 890)  ## Move it inside drawer.
  WORDS = (left: 30, top: 90, right: 380, foot: 870)
    ## Mark words of drawer inside this, clear of its edges, where drag scrolls it.
  TICKS = (left: 17, top: 240, right: 33, foot: 560)
    ## Move it along boxes of rows, which are too small for chance to meet.
  SKY = "700 20"
    ## Name place over view that holds nothing.
    ##   Two clicks on object part by time between them, which each driver sets otherwise.
  REST_CLICK = 12
    ## Let so many frames pass after act that something fades or slides on.
    ##   Each act takes half second by itself, on both sides.
  REST_KEY = 2
  REST_STATE = 30
    ## Let so many frames pass before state, so panel that key sent on stands. Glide takes less.



#[ Walk ]#

type Walk = object  ## Define script as it is written, and what its next act has to know.
  random: Rand
  lines: seq[string]
  is_held: bool  ## Tell whether control should hold keyboard now.
  is_listed: bool  ## Tell whether list can stand open now.


proc pick(walk: var Walk, acts: openArray[Act]): string =
  ## Pick one act by its weight.
  var left = 0
  for act in acts: left += act.weight
  left = walk.random.rand(left - 1)
  for act in acts:
    if left < act.weight: return act.text
    left -= act.weight


proc place(walk: var Walk, within: typeof(VIEW)): string =
  ## Pick place of window, as `move` takes it.
  $walk.random.rand(within.left..within.right) & " " & $walk.random.rand(within.top..within.foot)


proc add(walk: var Walk; act, text: string; rest = 0) =
  ## Write one act, and rest after it.
  walk.lines.add act & "\t" & text
  if rest > 0: walk.lines.add "rest\t" & $rest


proc shut(walk: var Walk) =
  ## Shut list that can stand open, before pointer does anything: it could be over that list.
  if walk.is_listed: walk.add("shut", "list", REST_KEY)
  walk.is_listed = false


proc press(walk: var Walk) =
  ## Press one key, or type into what holds keyboard.
  if walk.is_held and walk.random.rand(1.0) < 0.35:
    walk.add("type", walk.random.sample(TYPED), REST_KEY)
    return
  let key = walk.pick(if walk.is_held: KEYS_HELD else: KEYS_ANYWHERE)
  if key == "/":
    for _ in 1..2: walk.add("key", "Escape", REST_KEY)  # Leave field first, which would take it.
  walk.add("key", key, REST_KEY)
  if key == "Enter": walk.is_listed = true
  walk.is_held =
    key == "/" or (key notin ["Enter", "Escape"] and (walk.is_held or "Tab" in key))


proc mark(walk: var Walk) =
  ## Mark words of drawer by drag, or by second or third click, and now and then copy them.
  walk.shut()
  walk.add("move", walk.place(WORDS))
  if walk.random.rand(1.0) < 0.3: walk.add("clicks", $walk.random.rand(2..3), REST_CLICK)
  else:
    walk.add("press", walk.random.sample(["left", "left", "left shift"]))
    walk.add("move", walk.place(WORDS))
    walk.add("lift", "left", REST_CLICK)
  (walk.is_held, walk.is_listed) = (false, true)
  if walk.random.rand(1.0) < 0.2:
    walk.add("key", "Control+c", REST_KEY)
    walk.shut()
    walk.add("over", "search\t0")
    walk.add("press", "left")
    walk.add("lift", "left", REST_CLICK)
    walk.add("key", "Control+v", REST_KEY)
    (walk.is_held, walk.is_listed) = (true, true)


proc drag(walk: var Walk) =
  ## Mark words of field by presses, drag out of it, or drag view.
  walk.shut()
  let is_field = walk.random.rand(1.0) < 0.7
  if is_field:
    walk.add("move", SKY)  # Field that is missed leaves pointer here, where clicks do nothing.
    walk.add("over", walk.random.sample(FIELDS))
  else: walk.add("move", walk.place(VIEW))
  if is_field and walk.random.rand(1.0) < 0.4:
    walk.add("clicks", $walk.random.rand(2..3), REST_CLICK)
  else:
    walk.add("press", "left")
    walk.add("move", walk.place(if is_field and walk.random.rand(1) == 0: DRAWER else: VIEW))
    walk.add("lift", "left", REST_CLICK)
  (walk.is_held, walk.is_listed) = (is_field, true)


proc choose(walk: var Walk) =
  ## Move in list that click may have opened.
  ##   By keys alone: browser draws its entries itself, and no driver can click on them.
  walk.is_listed = true
  if walk.random.rand(1.0) < 0.5:
    for _ in 1..walk.random.rand(1..3): walk.add("key", walk.random.sample(KEYS_LIST), REST_KEY)


proc act(walk: var Walk) =
  ## Write one act of person, whatever stands on screen.
  let share = walk.random.rand(1.0)
  if share < 0.36:
    walk.shut()
    walk.add("click", walk.pick(CLICKS), REST_CLICK)
    walk.choose()
    if walk.random.rand(1.0) < 0.3: walk.add("key", "Enter", REST_KEY)
    walk.is_held = false
  elif share < 0.75: walk.press()
  elif share < 0.82:
    walk.shut()
    let share_place = walk.random.rand(1.0)
    walk.add(
      "move",
      walk.place(if share_place < 0.2: TICKS elif share_place < 0.7: DRAWER else: VIEW),
      REST_CLICK,
    )
  elif share < 0.88:
    walk.shut()
    walk.add("wheel", $walk.random.sample([-3, -1, 1, 3]), REST_CLICK)
  elif share < 0.93:
    walk.shut()
    walk.add("press", "left")
    walk.add("lift", "left", REST_CLICK)
    (walk.is_held, walk.is_listed) = (false, true)
  elif share < 0.965: walk.drag()
  else: walk.mark()


proc wander*(seed, states: Positive): string =
  ## Write script of so many states, few acts apart; same seed writes same one.
  var walk = Walk(random: initRand(seed), is_listed: true)
  walk.add(MARK_CHANCE, "")
  walk.add("rest", "240")
  walk.add("click", "PGA Visualiser\t0", REST_CLICK)
  for state in 1..states:
    for _ in 1..walk.random.rand(2..6): walk.act()
    if walk.random.rand(1.0) < 0.3:  # Show state with list that stands open.
      walk.shut()
      walk.add("click", walk.random.sample(LISTS), REST_CLICK)
      walk.choose()
    walk.add("rest", $REST_STATE)
    walk.add("state", &"wander-{state:02}")
  walk.lines.join("\n") & "\n"
