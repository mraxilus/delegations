## cipra ro se cuxna be le prenu .e le vreji be ri ne'i `Chromium` to `#1935` toi
##   .i ro batke .e ro linji be le liste .e ro batke be le skami cu galfi pa vreji
##   .i le cipra cu tcidu le vreji .e ro batke be le papri
##   .i le papri poi za'u re'u kalri cu zvati pa korbi
##   .i ki'u bo ri cu tcidu le mintu vreji ca lo nu cfari

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, options, sequtils, strutils]

import ../../src/browser/[editor, settings, text_layers]
import ./[page, report]


const  # lo stodi pe le cipra
  KEY_SETTINGS = cstring("rictaigau.settings")
    ## le vreji poi le papri cu ralte ro se cuxna ne'i ke'a
  TEXT_SHORT = "mi klama le zarci"  ## pa jufra poi ponse vo valsi
  TEXT_OWN = "(.nif27)\n# mi ciska ti #\n(rictaigau 1\n  (bars off)\n  (glosses on)\n" &
      "  (structure on)\n  (view nif)\n  (language jbo)\n  (key \"Alt+1\" (bars flip))\n" &
      "  (key \"Escape\" (close))\n)\n"
    ## pa vreji poi pa prenu cu ciska ri
  LINE_BROKEN = 4  ## le linji be `TEXT_OWN` poi le cipra cu galfi
  ACTIONS_KEYLESS = {Action.View .. Action.Fresh, Action.Scale .. Action.Explain,
      Action.CopyGloss, Action.CopyNif}
    ## ro se zukte poi no batke be le skami cu zukte ke'a ne'i le pamoi vreji
    ##   .i le prenu cu ka'e jmina pa batke ro ri
  ACTIONS_BARE = {Action.Fresh, Action.Times, Action.New, Action.Explain, Action.CopyGloss,
      Action.CopyNif, Action.Keep}
    ## ro se zukte poi ponse pa linji be le liste po'o gi'e ponse no batke bu'u le papri


proc stored(key: cstring): cstring {.importjs: "(localStorage.getItem(#) || '')".}
  ## le vreji be `key` .a lo kunti
proc storedTo(key, value: cstring) {.importjs: "localStorage.setItem(#, #)".}
  ## le samtci cu ralte `value`
proc forgotten() {.importjs: "localStorage.clear()".}
  ## vimcu ro da poi le papri pu ralte ke'a
proc storageHeard(key: cstring) {.importjs:
  "window.dispatchEvent(new StorageEvent('storage', { key: # }))".}
  ## rinka le nu fasnu poi pa drata canko cu rinka
proc isFramed(): bool {.importjs: "(window.parent !== window)".}
  ## jdice lo du'u le papri cu zvati pa korbi pe le cipra
proc framed(): Future[JsObject] {.importjs: "(new Promise(function(done) { " &
  "var f = document.createElement('iframe'); f.style.cssText = 'width:1000px;height:700px'; " &
  "f.onload = function() { done(f); }; f.src = location.href; document.body.append(f); }))".}
  ## kalri le papri ne'i pa korbi
proc keyed(node: JsObject, key, code: cstring, is_alt = false, is_control = false,
    is_repeat = false): bool {.discardable, importjs: "(function(n, k, c, a, t, r) { " &
  "var w = n.ownerDocument.defaultView; return !n.dispatchEvent(new w.KeyboardEvent('keydown', " &
  "{ key: k, code: c, altKey: a, ctrlKey: t, repeat: r, bubbles: true, cancelable: true })); " &
  "})(#, #, #, #, #, #)".}
  ## danre pa batke gi'e jdice lo du'u le papri cu jitro le nu danre
proc typed(node: JsObject, text: cstring) {.importjs: "(function(n, t) { n.value = t; " &
  "n.dispatchEvent(new Event('input', { bubbles: true })); })(#, #)".}
  ## basti le selci'a ne'i pa stuzi be lo nu ciska
proc selectedIn(field: JsObject): cstring {.importjs:
  "(function(f) { return f.value.slice(f.selectionStart, f.selectionEnd); })(#)".}
  ## le se cuxna ne'i pa stuzi be lo nu ciska


proc shownNow(page: JsObject, action: Action): string =
  ## le valsi poi ro batke be `action` cu jarco ke'a .a pa srera
  ##   .i ro batke be pa se cuxna cu cusku le mintu
  var values: seq[string]
  for node in page.querySelectorAll(cstring("[data-setting=\"" & $action & "\"]")):
    let value = node.getAttribute("data-value")
    if node.tagName.to(cstring) == "INPUT": values.add (if node.checked.to(bool): ON else: OFF)
    elif value.isNull: values.add (if node.getAttribute("aria-pressed").to(cstring) == "true": ON
        else: OFF)
    elif cstring("true") in [node.getAttribute("aria-pressed").to(cstring),
        node.getAttribute("aria-selected").to(cstring)]: values.add $value.to(cstring)
  if values.len == 0: "no control" elif values.len > 1: "`" & values.join("`, `") & "`"
  else: values[0]


proc kept(action: Action): string = ($stored(KEY_SETTINGS)).taken(CHOICES_FIRST).choices.values[
    action]
  ## le valsi be `action` ne'i le vreji


proc rowRan(action: Action): bool =
  ## kalri le liste gi'e cuxna le linji be `action`
  if node("#palette-back").hidden.to(bool): discard node("#palette-open").click()
  let label = CAPTIONS[action.help][parseEnum[Language](
      $DOCUMENT.documentElement.lang.to(cstring))]
  node("#palette-input").typed(cstring(label))
  soughtNow()
  for row in queryAll("#palette-list [role=option]"):
    if $row.firstElementChild.textContent.to(cstring) == label:
      discard row.click()
      return true


proc storedNow() {.async.} =
  ## denpa lo nu le papri cu ciska le vreji ba lo nu le prenu cu cuxna
  for k in 0..1: await nextTask()


proc opened() {.async.} =
  ## jarco le stuzi be le vreji
  if node("#palette-back").hidden.to(bool): discard node("#palette-open").click()
  if not node("#settings").open.to(bool): discard node("#settings summary").click()
  await storedNow()


proc runSuite() {.async.} =
  ## cipra ro se cuxna .e le vreji be ri
  report "[Suite] Internal: Settings of editor page"
  var failures = countFailures()

  template ended(name: string) =
    report "  [" & (if countFailures() > failures: "FAILED" else: "OK") & "] " & name
    failures = countFailures()

  forgotten()
  wiredPage()
  started(scriptText())
  let editor = node("#editor")
  editor.focused
  selected(0, current().text.len)
  editor.inputted("insertText", TEXT_SHORT)
  await nextFrame()
  for action in ACTIONS_HELD - ACTIONS_BARE:
    if action == Action.Speech: continue
    expectThat DOCUMENT.shownNow(action) == CHOICES_FIRST.values[action],
        "page starts as first text says: " & $action & " is " & DOCUMENT.shownNow(action)
  expectThat stored(KEY_SETTINGS) == "", "page stores no text while person chose nothing"
  ended "Page without text of person starts as first text says, and stores nothing"

  # ro pluta be ro se cuxna cu galfi le vreji .e ro batke
  for action in ACTIONS_HELD:
    let names = action.names
    var was = if stored(KEY_SETTINGS) == "" or action == Action.Speech: $Language.English
      else: kept(action)
    if action != Action.Speech: was = CHOICES_FIRST.values[action]
    for way in ["control", "row", "key"]:
      let goal = names[(names.find(was) + 1) mod names.len]
      var is_done = false
      case way
      of "control":
        for control in queryAll(cstring("[data-setting=\"" & $action & "\"]")):
          if is_done: break
          let value = control.getAttribute("data-value")
          if value.isNull or value.to(cstring) == cstring(goal):
            discard control.click()
            is_done = true
        expectThat is_done == (action notin ACTIONS_BARE), "control turns " & $action
      of "row":
        is_done = rowRan(action)
        expectThat is_done and node("#palette-back").hidden.to(bool),
            "row of list turns " & $action & " and shuts list"
      else:
        let chords = KEYS_FIRST.chords(action)
        expectThat (chords.len == 0) == (action in ACTIONS_KEYLESS), "key turns " & $action
        if chords.len > 0:
          is_done = editor.keyed("", cstring(codeFirst(action)), is_alt = true)
          expectThat is_done, "browser does nothing more with key of " & $action
      if not is_done: continue
      await storedNow()
      expectThat kept(action) == goal, "text holds `" & goal & "` for " & $action & " after " &
          way & "; got `" & kept(action) & "`"
      if action notin ACTIONS_BARE:
        expectThat DOCUMENT.shownNow(action) == goal, "controls show `" & goal & "` for " &
            $action & " after " & way & "; got " & DOCUMENT.shownNow(action)
      was = goal
    while was != (if action == Action.Speech: $Language.English else: CHOICES_FIRST.values[action]):
      discard rowRan(action)
      await storedNow()
      was = kept(action)
  ended "Control, row of list and key each turn the same setting, and text and controls follow"

  # ro se zukte cu se klama ta'i le pevycpu .e lo batke
  for action in Action:
    if action in {Action.Menu, Action.Close}:
      expectThat KEYS_FIRST.chords(action).len > 0 and
          queryAll(cstring("#palette-open[data-keys=\"" & $action & "\"], kbd[data-shortcut=\"" &
          $action & "\"]")).len > 0, "act that stands in no row has key and place: " & $action
      continue
    discard node("#palette-open").click()
    node("#palette-input").typed(cstring(CAPTIONS[action.help][Language.English]))
    soughtNow()
    expectThat queryAll("#palette-list [role=option]").mapIt(
        $it.firstElementChild.textContent.to(cstring)).count(CAPTIONS[action.help][
        Language.English]) == 1, "list holds one row of " & $action
    node("#palette-input").keyed("Escape", "Escape")
  ended "Each act stands in list, which finger, mouse and keys reach alike"

  # pa se jgari batke cu cenba pa roi
  let bars = DOCUMENT.shownNow(Action.Bars)
  editor.keyed("", "KeyR", is_alt = true)
  for k in 0..4: editor.keyed("", "KeyR", is_alt = true, is_repeat = true)
  expectThat DOCUMENT.shownNow(Action.Bars) != bars, "key that stays down turns setting once"
  editor.keyed("", "KeyR", is_alt = true)
  ended "Key that stays down turns its setting once"

  # le glico valsi poi se jarco ki'u pa drata se cuxna cu na klama le vreji
  discard rowRan(Action.Fresh)
  await storedNow()
  expectThat DOCUMENT.shownNow(Action.Glosses) == ON and kept(Action.Glosses) == OFF and
      kept(Action.Fresh) == ON, "glosses show for new words, and text keeps them off"
  discard rowRan(Action.Fresh)
  expectThat DOCUMENT.shownNow(Action.Glosses) == OFF, "glosses go with new words"
  discard rowRan(Action.Fresh)
  editor.keyed("", "KeyG", is_alt = true)
  await storedNow()
  expectThat DOCUMENT.shownNow(Action.Glosses) == OFF and kept(Action.Fresh) == ON,
      "person hides glosses that new words showed"
  discard rowRan(Action.Fresh)
  ended "Glosses that show for new words alone stay off in text"

  # le vreji cu se galfi ta'i lo nu ciska
  await opened()
  let
    field = node("#settings-field")
    faults = node("#settings-faults")
  expectThat field.value.to(cstring) == (if stored(KEY_SETTINGS) == "": cstring(TEXT_FIRST)
      else: stored(KEY_SETTINGS)), "field shows text that browser keeps"
  field.focused
  field.typed(TEXT_OWN)
  for (action, value) in [(Action.Bars, OFF), (Action.Glosses, ON), (Action.Structure, ON),
      (Action.View, "nif"), (Action.Speech, "jbo"), (Action.Quotes, ON)]:
    expectThat DOCUMENT.shownNow(action) == value, "page follows text at once: " & $action &
        " is " & DOCUMENT.shownNow(action)
  expectThat stored(KEY_SETTINGS) == TEXT_OWN and faults.childElementCount.to(int) == 0,
      "browser keeps text as it stands, and no line is at fault"
  expectThat node("kbd[data-shortcut=bars]").textContent.to(cstring) == "Alt+1" and
      node("kbd[data-shortcut=glosses]").hidden.to(bool), "hints follow keys of text"
  # pa linji poi srera cu galfi no drata
  field.typed(cstring(TEXT_OWN.replace("(bars off)", "(bars of)")))
  expectThat DOCUMENT.shownNow(Action.Bars) == OFF and DOCUMENT.shownNow(Action.Glosses) == ON,
      "broken line keeps value from before, and each other line counts"
  expectThat faults.childElementCount.to(int) == 1, "one line is at fault; got `" &
      $faults.textContent.to(cstring) & "`"
  discard faults.querySelector("button").click()
  expectThat field.selectedIn == "  (bars of)" and DOCUMENT.activeElement == field,
      "fault chooses its line; got `" & $field.selectedIn & "`"
  expectThat ($faults.textContent.to(cstring)).contains($LINE_BROKEN), "fault names its line"
  ended "Text takes effect letter by letter, and broken line names itself alone"

  # le stuzi be lo nu ciska cu jgari ro batke be vo'a
  field.typed(cstring(TEXT_OWN.replace("(close))\n", "(close))\n  (key \"Slash\" (menu))\n" &
      "  (key \"Down\" (keep))\n")))
  for (key, code) in [("/", "Slash"), ("ArrowDown", "ArrowDown"), ("Enter", "Enter"),
      ("m", "KeyM")]:
    expectThat not field.keyed(cstring(key), cstring(code)) and
        DOCUMENT.activeElement == field, "field keeps key: " & key
  field.typed(TEXT_OWN)
  field.keyed("1", "Digit1", is_alt = true)
  await storedNow()
  expectThat DOCUMENT.shownNow(Action.Bars) == ON and
      $field.value.to(cstring) == TEXT_OWN.replace("(bars off)", "(bars on)"),
      "key of text acts from field too, and changes one word of text"
  field.keyed("Escape", "Escape")
  expectThat node("#palette-back").hidden.to(bool), "Escape shuts list from field"
  editor.keyed("", "KeyG", is_alt = true)
  expectThat DOCUMENT.shownNow(Action.Glosses) == ON, "key that text lacks does nothing"
  ended "Field keeps its own keys, and keys of text replace first ones"

  # le papri poi za'u re'u kalri cu cfari ta'i le vreji
  let
    frame = await framed()
    page = frame.contentDocument
    after = ($stored(KEY_SETTINGS)).taken(CHOICES_FIRST).choices
  for action in ACTIONS_HELD - ACTIONS_BARE:
    expectThat page.shownNow(action) == after.values[action], "page opens as text says: " &
        $action & " is " & page.shownNow(action) & " for `" & after.values[action] & "`"
  expectThat page.documentElement.lang.to(cstring) == "jbo" and
      not page.getElementById("structure").hidden.to(bool) and
      not page.getElementById("view-nif").hidden.to(bool), "page shows what text says from start"
  ended "Page opens again as text says"

  # re canko cu ponse pa vreji
  #   .i ku'i ro canko cu ponse le se cuxna be vo'a
  page.getElementById("editor").keyed("1", "Digit1", is_alt = true)
  await storedNow()
  storageHeard(KEY_SETTINGS)
  expectThat page.shownNow(Action.Bars) == OFF and DOCUMENT.shownNow(Action.Bars) == ON,
      "setting of one window stays as it is in other one"
  storedTo(KEY_SETTINGS, cstring(($stored(KEY_SETTINGS)).replace("Alt+1", "Alt+2")
      .replace("mi ciska ti", "mi ciska ti za'u re'u")))
  editor.keyed("2", "Digit2", is_alt = true)
  expectThat DOCUMENT.shownNow(Action.Bars) == ON, "window learns key once it hears of it"
  storageHeard(KEY_SETTINGS)
  editor.keyed("2", "Digit2", is_alt = true)
  await storedNow()
  expectThat DOCUMENT.shownNow(Action.Bars) == OFF and "za'u re'u" in $stored(KEY_SETTINGS) and
      kept(Action.Bars) == OFF, "window takes key and remark of other one"
  discard frame.remove()
  ended "Two windows share keys and remarks, and each keeps its own settings"

  # le pamoi vreji cu basti
  #   .i pa batke cu xruti le se basti
  await opened()
  let own = stored(KEY_SETTINGS)
  expectThat node("#settings-before").hidden.to(bool), "nothing stands to bring back at first"
  discard node("#settings-first").click()
  expectThat stored(KEY_SETTINGS) == "" and field.value.to(cstring) == TEXT_FIRST and
      DOCUMENT.shownNow(Action.Structure) == OFF and DOCUMENT.shownNow(Action.Glosses) == OFF,
      "first settings come back, and browser keeps no text"
  expectThat DOCUMENT.documentElement.lang.to(cstring) == "jbo",
      "language that person chose stays with first settings"
  discard node("#settings-before").click()
  expectThat stored(KEY_SETTINGS) == own and DOCUMENT.shownNow(Action.Structure) == ON,
      "text of person comes back whole"
  discard node("#settings-before").click()
  expectThat stored(KEY_SETTINGS) == "", "press goes round over each text"
  node("#palette-input").keyed("Escape", "Escape")
  ended "First settings take place of text, which one button brings back"

  # pa pu papri cu ralte le stuzi be le se ciska ne'i pa drata vreji
  forgotten()
  storedTo("ricysoho-lines", "behind")
  let
    frame_old = await framed()
    page_old = frame_old.contentDocument
  expectThat page_old.shownNow(Action.Lines) == "behind", "page takes choice that older page kept"
  page_old.getElementById("editor").keyed("", "KeyR", is_alt = true)
  await storedNow()
  expectThat kept(Action.Lines) == "behind" and stored("ricysoho-lines") == "",
      "choice of older page goes into text, and its own place empties"
  forgotten()
  ended "Choice that older page kept goes into text"

  reportEnd(if countFailures() > 0: 1 else: 0)


# le cipra cu fasnu ne'i le papri
#   .i le papri ne'i pa korbi cu cfari po'o
if DOCUMENT.jsTypeOf != "undefined":
  if isFramed():
    wiredPage()
    started(scriptText())
  else:
    initReporter()
    discard runSuite()
