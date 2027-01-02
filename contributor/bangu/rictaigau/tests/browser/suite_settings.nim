## cipra ro se cuxna be le prenu .e le vreji be ri ne'i `Chromium` to `#1935` toi
##   .i ro batke .e ro linji be le liste .e ro batke be le skami cu galfi pa vreji
##   .i le cipra cu tcidu le vreji .e ro batke be le papri
##   .i le papri poi za'u re'u kalri cu zvati pa korbi
##   .i ki'u bo ri cu tcidu le mintu vreji ca lo nu cfari

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, options, sequtils, strutils]

import ../../src/browser/[editor, files, settings, text_layers]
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
  WAIT_MOST = 300  ## le traji klani be lo pixra poi pa cipra cu denpa ke'a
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
proc topNow(item: JsObject): float {.importjs: "#.getBoundingClientRect().top".}
  ## le gapru be pa dacti ne'i le se viska
proc selectedIn(field: JsObject): cstring {.importjs:
  "(function(f) { return f.value.slice(f.selectionStart, f.selectionEnd); })(#)".}
  ## le se cuxna ne'i pa stuzi be lo nu ciska


proc filesCaught() {.importjs: "(function() { window.FILES = []; " &
  "var was = HTMLAnchorElement.prototype.click; " &
  "HTMLAnchorElement.prototype.click = function() { if (!this.download) return was.call(this); " &
  "var name = this.download; fetch(this.href).then(function(r) { return r.text(); })" &
  ".then(function(t) { window.FILES.push(name + '|' + t); }); }; })()".}
  ## ralte ro datnyvei poi le papri cu dunda ke'a ta'i pa se jorne
proc fileCaught(at: int): cstring {.importjs: "(window.FILES[#] || '')".}
  ## le cmene be pa datnyvei .e le selci'a be ri
proc countFiles(): int {.importjs: "(window.FILES.length)".}
  ## le klani be lo datnyvei poi le papri pu dunda ke'a
proc hostStood(should_take: bool) {.importjs: "(function(y) { window.claude = { " &
  "use: function() { return Promise.resolve({ save: function(file) { " &
  "return file.data.text().then(function(t) { " &
  "window.FILES.push('host ' + file.filename + '|' + t); " &
  "if (!y) throw { code: 'declined' }; }); } }); } }; })(#)".}
  ## pa bartu papri cu dunda `downloads`
  ##   .i le tarmi cu krasi le se cusku be `describe_capabilities` de'i `2027-01-01`
proc hostRefused() {.importjs:
  "(window.claude = { use: function() { return Promise.resolve(null); } })".}
  ## pa bartu papri cu to'e curmi
proc chooserCaught() {.importjs: "(function() { window.CHOOSERS = 0; " &
  "document.getElementById('settings-file').addEventListener('click', " &
  "function(e) { window.CHOOSERS += 1; e.preventDefault(); }); })()".}
  ## kancu ro nu le papri cu cpedu le liste be lo datnyvei gi'e fanta lo nu ri kalri
proc countChoosers(): int {.importjs: "(window.CHOOSERS)".}
  ## le klani be lo nu cpedu le liste be lo datnyvei
proc fileChosen(input: JsObject, text: cstring) {.importjs: "(function(i, t) { " &
  "var d = new DataTransfer(); d.items.add(new File([t], 'own.txt', { type: 'text/plain' })); " &
  "i.files = d.files; i.dispatchEvent(new Event('change', { bubbles: true })); })(#, #)".}
  ## le prenu cu cuxna pa datnyvei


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


proc lineTyped(text: string) =
  ## kalri le liste gi'e ciska pa linji gi'e danre `Enter`
  if node("#palette-back").hidden.to(bool): discard node("#palette-open").click()
  node("#palette-input").typed(cstring(text))
  node("#palette-input").keyed("Enter", "Enter")


proc saidAt(captions: varargs[Caption]): Future[bool] {.async.} =
  ## denpa lo nu le papri cu cusku pa cmima be `captions` ne'i le stuzi be le vreji
  for k in 0..<WAIT_MOST:
    let text = $node("#settings-said").textContent.to(cstring)
    for caption in captions:
      if text in CAPTIONS[caption]: return true
    await nextFrame()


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
        Language.English]) == (if action == Action.OwnSettings: 0 else: 1),
        "list holds one row of " & $action & ", and none where it can do nothing"
    node("#palette-input").keyed("Escape", "Escape")
  ended "Each act stands in list, which finger, mouse and keys reach alike"

  # pa linji poi le prenu cu ciska ke'a cu cuxna pa valsi
  #   .i le valsi be le vreji cu mintu ne'i ro bangu
  for language in [Language.Lojban, Language.English]:
    lineTyped("language " & $language)
    for action in ACTIONS_HELD:
      if action == Action.Speech: continue
      for value in action.names:
        for line in action.wordings(value, language) & action.toLine(value, language):
          lineTyped(action.wordings(action.names[^1], language)[1])
          lineTyped(line)
          await storedNow()
          expectThat kept(action) == value and node("#palette-back").hidden.to(bool),
              "line `" & line & "` chooses its value; got `" & kept(action) & "`"
      lineTyped(action.wordings(CHOICES_FIRST.values[action], language)[1])
  for action in Action:
    if action in ACTIONS_HELD + ACTIONS_UNLISTED + {Action.OwnSettings}: continue
    discard node("#palette-open").click()
    node("#palette-input").typed(cstring($action))
    soughtNow()
    expectThat $node("#palette-list [role=option]").firstElementChild.textContent.to(cstring) ==
        CAPTIONS[action.help][Language.English], "word of act finds its row first: " & $action
    node("#palette-input").keyed("Escape", "Escape")
  ended "Typed line chooses each value of each setting, in words of page or of text"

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

  # le vreji cu cliva gi'e xruti ta'i pa datnyvei
  filesCaught()
  field.typed(TEXT_OWN)
  expectThat node("#settings-before").hidden.to(bool), "nothing stands to bring back at first"
  expectThat not node("#settings-save").hidden.to(bool), "page that stands alone offers file"
  discard node("#settings-save").click()
  expectThat await saidAt(Caption.Saved), "page says that browser has file"
  for k in 0..<WAIT_MOST:
    if fileCaught(0) != "": break
    await nextFrame()
  expectThat fileCaught(0) == cstring("rictaigau.nif.txt|" & TEXT_OWN), "file holds text whole"
  hostStood(should_take = true)
  whenGiving(proc() = discard)
  await storedNow()
  discard node("#settings-save").click()
  expectThat await saidAt(Caption.Saved), "host takes file"
  expectThat fileCaught(1) == cstring("host rictaigau.nif.txt|" & TEXT_OWN), "host has text whole"
  hostStood(should_take = false)
  whenGiving(proc() = discard)
  await storedNow()
  discard node("#settings-save").click()
  expectThat await saidAt(Caption.Unsaved), "page says that person declined file"
  hostRefused()
  var is_given = false
  whenGiving(proc() = is_given = true)
  await storedNow()
  expectThat not is_given, "page offers no file where host refuses it"
  node("#settings-file").fileChosen("mi klama le zarci")
  expectThat await saidAt(Caption.SettingsForeign), "page names file that holds none of it"
  expectThat stored(KEY_SETTINGS) == TEXT_OWN, "foreign file changes nothing"
  node("#settings-file").fileChosen(cstring(TEXT_OWN.replace("(bars off)", "(bars on)")))
  for k in 0..<WAIT_MOST:
    if DOCUMENT.shownNow(Action.Bars) == ON: break
    await nextFrame()
  expectThat DOCUMENT.shownNow(Action.Bars) == ON and
      $stored(KEY_SETTINGS) == TEXT_OWN.replace("(bars off)", "(bars on)") and
      $node("#settings-said").textContent.to(cstring) == "", "page follows file"
  discard node("#settings-before").click()
  expectThat stored(KEY_SETTINGS) == TEXT_OWN and DOCUMENT.shownNow(Action.Bars) == OFF,
      "text before file comes back"
  ended "Text goes out as file and comes back from one, and foreign file changes nothing"

  # ro batke be le stuzi be le vreji ji'a cu se zukte pa se ciska
  #   .i le stuzi cu kalri ki'u lo nu le prenu cu catlu le jalge
  #   .i ca lo nu le samtci cu basti le liste be lo datnyvei pa sinxa kei le cipra cu tcidu ri
  chooserCaught()
  node("#palette-input").keyed("Escape", "Escape")
  discard node("#palette-open").click()
  let top_input = node("#palette-input").topNow
  for action in ACTIONS_FILE:
    node("#palette-input").keyed("Escape", "Escape")
    node("#settings").open = false
    if action == Action.FirstSettings: field.typed(TEXT_OWN)
    lineTyped($action)
    expectThat not node("#palette-back").hidden.to(bool) and node("#settings").open.to(bool),
        "typed line opens place of text: " & $action
    for is_open in [false, true]:
      if is_open:
        # le stuzi poi pu kalri cu muvdu ji'a
        if action == Action.OwnSettings: continue
        node(".palette-body").scrollTop = 0
        lineTyped($action)
      await nextFrame()
      await nextTask()
      expectThat node("#palette-input").topNow == top_input and
          abs(node("#settings").topNow - node(".palette-body").topNow) < 2,
          "place of text stands under search field, which stays: " & $action & "; got " &
          $node("#settings").topNow & " under " & $node(".palette-body").topNow
    case action
    of Action.Settings: expectThat DOCUMENT.activeElement == field, "typed line leads into text"
    of Action.CopySettings:
      expectThat await saidAt(Caption.Copied, Caption.Uncopied), "typed line copies text"
    of Action.SaveSettings:
      expectThat await saidAt(Caption.Unsaved), "typed line asks host for file"
    of Action.OpenSettings:
      expectThat countChoosers() == 2 and DOCUMENT.activeElement == node("#settings-file"),
          "typed line asks browser for list of files, and button waits for press"
    of Action.FirstSettings:
      expectThat stored(KEY_SETTINGS) == "", "typed line brings first settings back"
    else: expectThat stored(KEY_SETTINGS) == TEXT_OWN, "typed line brings text of person back"
  node("#settings-save").hidden = true
  field.typed(cstring(TEXT_OWN.replace("(key \"Escape\" (close))",
      "(key \"Escape\" (close))\n  (key \"Alt+9\" (savesettings))")))
  let count_files = countFiles()
  editor.keyed("9", "Digit9", is_alt = true)
  expectThat (await saidAt(Caption.Unsaved)) and countFiles() == count_files,
      "key of act says so where page can give no file"
  node("#settings-save").hidden = false
  ended "Typed line does each act of text and of its file, and shows what came of it"

  # le stuzi be lo nu ciska cu jgari ro batke be vo'a
  field.focused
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
  discard node("#settings-first").click()
  expectThat stored(KEY_SETTINGS) == "" and field.value.to(cstring) == TEXT_FIRST and
      DOCUMENT.shownNow(Action.Structure) == OFF and DOCUMENT.shownNow(Action.Glosses) == OFF,
      "first settings come back, and browser keeps no text"
  expectThat DOCUMENT.documentElement.lang.to(cstring) == "jbo",
      "language that person chose stays with first settings"
  discard node("#settings-before").click()
  expectThat stored(KEY_SETTINGS) == own and DOCUMENT.shownNow(Action.Structure) == ON,
      "text of person comes back whole"
  var texts: seq[cstring]
  for k in 0..3:
    discard node("#settings-before").click()
    texts.add stored(KEY_SETTINGS)
  expectThat cstring("") in texts and own in texts, "press goes round over each text"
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
