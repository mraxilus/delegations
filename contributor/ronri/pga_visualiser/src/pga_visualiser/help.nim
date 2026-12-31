## Say what every gesture, button and key in this visualiser does, once, for both UIs.
##
## Desktop wrote this in its panel, and browser in hint that vanished after four seconds.
## Two had drifted.
##   Both render this table, so control gaining binding is described in one place or in
##   neither.
## Entries name *user's* action and its outcome, in reader's words, not handler.
##   "Drag one object onto another", not "pointerdown then pointermove".
##   Words are `wording`'s: every cell, title and line is key there.
##     This module holds which cell sits in which row.
##     Cell naming button or key composes through `wording`'s own funcs.
##     So no word reader sees is written here.
##   Binding derived from rule stated elsewhere is read from there.
##     `constructEntries` builds construct rows out of `interaction.arming`.
##     So rebinding button rewrites help.
## Every row has to make sense with rows above it covered up.
##   Reader opens one tab, finds line they need, leaves.
##   Three failures, found by reading rendered panel cold.
##     Circular: `drag one object onto another` → `make whatever the two of them make`.
##     Leaning on neighbour: `the same choice, without needing the other button`.
##     Naming internals reader never met: `the apply section`, `dolly`.
##   What row cannot carry (which menu, what wedge is) goes in `description`.
## One word, one meaning: objects are *selected*, operations are *chosen*.
## Cut by how reader is working, not by what control is.
##   Reader opens this mid-task, and only that task's rows are of use.
##   `HelpPath` is axis, one tab per path.
##   `ENTRIES_MAX_PATH` holds each tab to what fits phone without scrolling.
##     Bound is checked at compile time.
##     Cost: table that outgrows tab fails build until path is split or bound is raised.
##
## Shared between desktop (`main.nim`) and browser (`bridge.nim`) render paths;
## see PROVENANCE.md's "Render paths".

{.experimental: "strictFuncs".}

import std/[options, strformat, strutils]

import ./[interaction, scene, wording]



#[ Type Definitions ]#

const  #  Bound how many entries each help path may hold.
  ENTRIES_MAX_PATH_CATALOGUE* = COUNT_OPERATION
    ## Bound `operations` path at exactly size of catalogue it lists.
    ##   Not height: this tab *is* catalogue, one row per operation.
    ##     Only bound worth checking is that it holds every one.
    ##   Scrolls on any screen; reference list read by lookup.

  ENTRIES_MAX_PATH_KEYS* = 14
    ## Bound how many entries `keys` path may hold, checked at compile time.
    ##   Larger than other paths': keyboard tab describes what phone-sized viewport lacks.
    ##     So fitting it there is wrong trade; measurement in `PROVENANCE.md`.
    ##   Bound stays so tab cannot grow unnoticed; raising it is deliberate.
    ##     Thirteenth is `/`, which reaches objects search.
    ##       Key belongs on keys tab, and tab already scrolls on phone.
    ##     Fourteenth is `ctrl+s`, for same reason.

  ENTRIES_MAX_PATH* = 8
    ## Bound how many entries any other path may hold, checked at compile time.
    ##   Proxy: real constraint is *rendered height*, and count is what compile time checks.
    ##   Measured on 320x568 viewport, each tab asked how far its rows overflow box given;
    ##   figures in `PROVENANCE.md`.
    ##     `select` scrolls by one row, after shortening recovered too little.
    ##       Trade taken for two rows teaching bindings reader cannot discover otherwise.
    ##     `keys` scrolls and is left scrolling; see `ENTRIES_MAX_PATH_KEYS`.
    ##     Other five fit exactly, two only after descriptions were cut.
    ##   Count of rows is not count of lines; path nearing cap prompts re-measurement, never
    ##   trust in number.
    ##   Cap forces question to be asked again, not promise nothing scrolls.
    ##     Splitting path is nearly always better than raising; not here.
    ##       Regrouping keyboard rows onto tabs whose work they do overflowed `camera` and `select`.

type  #  Define path of help, and one entry of help.
  HelpPath* {.pure.} = enum  ## Define which way of working entries belong to.
    ##   What reader is in middle of when opening help.
    ##     Ordered as reader meets them: drag is what visualiser is for, keys are accelerator.
    Drag,  ## Mark building one object out of two by dragging between them.
    Select,  ## Mark saying which objects to work on.
    Menu,  ## Mark what menu beside selection offers.
    Panel,  ## Mark panel and buttons above it.
    Camera,  ## Mark moving view.
    Keys,  ## Mark keyboard.
    Operations,  ## Mark what every operation in catalogue is called.

  HelpEntry* = object  ## Define one thing reader can do and what it does.
    path*: HelpPath  ## Name way of working it belongs to, and so tab it appears under.
    action*: string  ## Say what reader does.
    outcome*: string  ## Say what happens when they do it.
    is_touch*: bool  ## Tell whether this is touch way rather than pointer way.
      ##   Both always listed: laptop with touchscreen is one device.
      ##     Hiding either behind guess about hardware leaves reader believing
      ##         gesture does not exist.


func identifier*(path: HelpPath): string = toLowerAscii($path)
  ## Name one tab as option of command line does, whatever language its title stands in.


func title*(language: Language, path: HelpPath): string =
  ## Name one tab as reader would say what they are doing.
  $wordingText(
    language,
    case path
    of HelpPath.Drag: NameTabDrag
    of HelpPath.Select: NameTabSelect
    of HelpPath.Menu: NameTabMenu
    of HelpPath.Panel: NameTabPanel
    of HelpPath.Camera: NameTabCamera
    of HelpPath.Keys: NameTabKeys
    of HelpPath.Operations: NameTabOperations
  )


func wheelPairs(language: Language): seq[tuple[notation, word: string]] =
  ## Pair each wheel wedge's notation with word it is, for `wording.wheelWordsTaught`.
  ##   `More` is left out.
  ##     Its wedge is bare ellipsis, which needs no decoding.
  ##     Row in this tab already says what it hands over.
  for choice in [DragChoice.Join, DragChoice.Meet, DragChoice.Project]:
    result.add (label(choice), word(language, choice))


func description*(language: Language, path: HelpPath): string =
  ## Say in one sentence what tab is about, for line above its rows.
  ##   Row stands on its own only so far.
  ##     `the … wedge` and `the apply section` name things met *inside* one way of working.
  ##     `menu` rows name five buttons without saying which menu.
  ##   Context stated once, above rows, for reader who has just opened this tab.
  case path
  of HelpPath.Drag:
    # Teach three wedges their words here, where both UIs already read this line.
    #   Wedge wears notation alone (`interaction.label`), which names nothing until
    #   reader is told which operation it is.
    #   Read from `word` and `label` rather than written out, so wedge renamed or
    #   renotated is renamed here too.
    $wordingText(language, NoteTabDrag) & " " & wheelWordsTaught(language, wheelPairs(language))
  of HelpPath.Select: $wordingText(language, NoteTabSelect)
  of HelpPath.Menu: $wordingText(language, NoteTabMenu)
  of HelpPath.Panel: $wordingText(language, NoteTabPanel)
  of HelpPath.Camera: $wordingText(language, NoteTabCamera)
  of HelpPath.Keys: $wordingText(language, NoteTabKeys)
  of HelpPath.Operations: $wordingText(language, NoteTabOperations)



#[ Entry Table ]#

const COUNT_ENTRIES = 43 + COUNT_OPERATION
  ## Count entries of help: hand-written rows, plus catalogue, which is generated.


proc constructEntries(language: Language): array[COUNT_ENTRIES, HelpEntry] {.compileTime.} =
  ## Build every entry two UIs render, grouped by path and in order reader meets them.
  ##   `count` is asserted against length at compile time.
  ##     So adding entry without resizing fails build rather than leaving blank row.
  ##   Entries of one path are written together, asserted below.
  ##     Both front-ends walk this once in order, so split path renders as two tabs of same name.
  ##   Every cell is `wording`'s key, or composed by `wording`'s func from one.
  ##     Row whose action names button or key composes it, so button's name is
  ##       `interaction`'s alone.
  var
    lut: array[COUNT_ENTRIES, HelpEntry]
    count = 0

  func pressed(button: PointerButton, key: Wording): string =
    ## Write cell of `key` as done with `button`.
    withButton(language, nameSpoken(language, button), key)
  func keysJoined(keys: openArray[Key]): string =
    ## List `keys` as reader says each.
    var names: seq[string]
    for key in keys: names.add nameSpoken(language, key)
    namesJoined(language, names)
  proc add(path: HelpPath, action: string, outcome: Wording, is_touch = false) =
    ## Append entry whose action is text, and whose outcome is text of its wording.
    lut[count] = HelpEntry(
      path: path,
      action: action,
      outcome: $wordingText(language, outcome),
      is_touch: is_touch,
    )
    inc count
  proc add(path: HelpPath; action, outcome: Wording; is_touch = false) =
    ## Append entry whose action and outcome are both wordings, read as their text.
    add(path, $wordingText(language, action), outcome, is_touch)

  # Ask `interaction.arming` which button asks and which decides.
  #   Walked in reading order rather than `PointerButton`'s physical left, middle, right.
  for button in [PointerButton.Left, PointerButton.Right, PointerButton.Middle]:
    let arming = arming(button)
    if arming.isNone: continue
    add(
      HelpPath.Drag, pressed(button, HelpDragOnto),
      case arming.get
      of MenuArming.Never: HelpBuildUnasked
      of MenuArming.OnDwell: HelpBuildOrPause
      of MenuArming.Always: HelpOpenWheel,
    )
  # Say "on its own": finger over crowd moves view instead.
  #   See `interaction.isConstructibleByTouch`.
  add(HelpPath.Drag, HelpDragAloneOnto, HelpBuildDefined, is_touch = true)
  # Touch alone, now that mouse decides by button; see `MenuArming`.
  add(HelpPath.Drag, HelpPauseMidDrag, HelpOpenWheelNoButton, is_touch = true)
  add(HelpPath.Drag, wedgeNamed(language, label(DragChoice.More)), HelpHandToPicker)

  # Ask `interaction.isMenuRevealedOn` which button brings menu, as drag rows ask `arming`.
  #   Shift gets one row, not one per button: shift means same thing whichever button.
  #     Four rows overflow phone.
  for button in [PointerButton.Left, PointerButton.Right]:
    add(
      HelpPath.Select, pressed(button, HelpClickObject),
      if isMenuRevealedOn(button): HelpSameAndMenu else: HelpSelectJustOne,
    )
  add(HelpPath.Select, HelpHoldShiftClick, HelpAddOrDrop)
  add(HelpPath.Select, pressed(PointerButton.Right, HelpClickSelected), HelpMenuBack)
  add(HelpPath.Select, HelpClickEmpty, HelpClearOrSky)
  add(HelpPath.Select, HelpPressHold, HelpSelectFills, is_touch = true)
  add(HelpPath.Select, HelpTapAnother, HelpAddToSelection, is_touch = true)
  # Give menu beside selection own tab rather than tail of `select`.
  #   Ten rows on phone wrap and scroll.
  #   Action is button's own key, so button renamed is renamed in its row.
  add(HelpPath.Menu, NamePickApply, HelpRunOperation)
  add(HelpPath.Menu, NamePickEdit, HelpChangeObject)
  add(HelpPath.Menu, NamePickHide, HelpKeepStopDrawing)
  add(HelpPath.Menu, NamePickDelete, HelpDeleteSelection)
  add(HelpPath.Menu, NamePickClose, HelpClearClose)

  # Name rows by button rather than by where it sits.
  #   `add` and toggles are in desktop's top bar and browser's chip row.
  #     So row naming place is false on one build.
  add(HelpPath.Panel, NameChipAdd, HelpCreatePoint)
  add(HelpPath.Panel, sectionNamed(language, NameHeadApply), HelpRunCatalogue)
  add(HelpPath.Panel, sectionNamed(language, NameHeadObjects), HelpEveryObject)
  add(
    HelpPath.Panel,
    namesJoined(
      language,
      [
        pathNamed(language, [NameMenuSave, NameMenuSaveScene]),
        pathNamed(language, [NameMenuLoad, NameMenuLoadScene]),
      ],
    ),
    HelpWriteRead,
  )
  add(
    HelpPath.Panel,
    namesJoined(
      language, [$wordingText(language, NameChipAxes), $wordingText(language, NameChipGrid)]
    ),
    HelpFurniture,
  )

  add(HelpPath.Camera, HelpDragEmpty, HelpOrbit)
  add(
    HelpPath.Camera,
    pressed(PointerButton.Right, HelpDragEmpty),
    HelpSlideSideways,
  )
  add(HelpPath.Camera, HelpWheel, HelpMoveToward)
  # Say `empty space or a crowd`, not just `with one finger`.
  #   Finger starting on *lone* object builds; over several it moves, and zooming in separates them.
  add(HelpPath.Camera, HelpDragEmptyOrCrowd, HelpOrbit, is_touch = true)
  add(HelpPath.Camera, HelpPinch, HelpMoveCloser, is_touch = true)
  add(HelpPath.Camera, HelpDragTwoFingers, HelpSlideSideways, is_touch = true)
  add(HelpPath.Camera, HelpTwistTwoFingers, HelpRoll, is_touch = true)

  add(HelpPath.Keys, HelpEscape, HelpBackOut)
  add(HelpPath.Keys, HelpUndoRedoKeys, HelpUndoRedo)
  add(HelpPath.Keys, HelpSaveKeys, HelpSaveImage)
  add(HelpPath.Keys, HelpTab, HelpMoveFocus)
  add(HelpPath.Keys, HelpSearchKey, HelpSearchObjects)
  # Name keys out of `interaction.nameSpoken`, so key renamed is renamed in its row.
  #   Grouped by job, since reader looks for job first.
  add(HelpPath.Keys, keysJoined([Key.W, Key.A, Key.S, Key.D]), HelpTravel)
  add(HelpPath.Keys, keysJoined([Key.Q, Key.E]), HelpRoll)
  add(HelpPath.Keys, keysJoined([Key.Space, Key.Control]), HelpRaiseLower)
  add(HelpPath.Keys, keysJoined([Key.Left, Key.Right, Key.Up, Key.Down]), HelpOrbit)
  add(HelpPath.Keys, keysJoined([Key.Minus, Key.Plus]), HelpSlowerFaster)
  add(HelpPath.Keys, keysJoined([Key.F]), HelpBackIntoView)
  add(HelpPath.Keys, keysJoined([Key.BracketLeft, Key.BracketRight]), HelpHighlightPrevNext)
  add(HelpPath.Keys, keysJoined([Key.Enter]), HelpSelectHighlighted)
  add(HelpPath.Keys, keysJoined([Key.Home]), HelpCameraHome)
  # Generate whole catalogue: row per operation, named as every picker offers it.
  #   `scene.notationSymbolic`, `scene.notationNamed`; hand-written list falls behind.
  for operation in Operation:
    lut[count] = HelpEntry(
      path: HelpPath.Operations,
      action: notationSymbolic(operation),
      outcome: notationNamed(language, operation),
      is_touch: false,
    )
    inc count

  doAssert count == len(lut),
    &"Every help handle must be filled, adjust the array's size; got `{count}` of `{len(lut)}`."
  lut


const LUT_ENTRIES_BY_LANGUAGE* = block:
  ## Hold every entry two UIs render, in each language.
  var lut: array[Language, array[COUNT_ENTRIES, HelpEntry]]
  for language in Language: lut[language] = constructEntries(language)
  lut


func countEntries*(path: HelpPath): int =
  ## Count entries one tab holds, for caller sizing or checking one.
  ##   Read off default language, since every language holds same rows.
  for entry in LUT_ENTRIES_BY_LANGUAGE[LANGUAGE_DEFAULT]:
    if entry.path == path: inc result


static:
  # Check two properties front-ends rely on and neither can check for itself.
  var
    seen: set[HelpPath]
    path_last = none(HelpPath)
  for entry in LUT_ENTRIES_BY_LANGUAGE[LANGUAGE_DEFAULT]:
    if path_last != some(entry.path):
      doAssert entry.path notin seen,
        &"Entries of one help path must be written together, or it renders as two tabs; " &
        &"got `{entry.path}` again."
      seen.incl(entry.path)
      path_last = some(entry.path)
  for path in HelpPath:
    doAssert path in seen,
      &"Every help path must hold at least one entry; got none for `{path}`."
    let entries_max =
      case path
      of HelpPath.Operations: ENTRIES_MAX_PATH_CATALOGUE
      of HelpPath.Keys: ENTRIES_MAX_PATH_KEYS
      else: ENTRIES_MAX_PATH
    doAssert countEntries(path) <= entries_max,
      &"Help path `{path}` must fit a phone, split it or raise its own bound " &
      &"deliberately; got `{countEntries(path)}` over `{entries_max}`."
