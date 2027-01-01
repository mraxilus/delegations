## Run `Literals` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../tools/literals



const COUNT_SCRIPTS_LEAST = 16
  ## Hold sweep of scripts to finding every one, since empty folder holds no word either.

when not defined(js):
  const PATH_PROJECT = currentSourcePath.parentDir.parentDir.parentDir
    ## Name root of this project, whatever directory suite runs in.


  proc readProject(path: string): string = readFile(PATH_PROJECT / path)
    ## Read file of this project at run time, so suite reads tree that stands.



suite "Literals":
  test "markup is read for each text and each attribute that a reader meets":
    # Fault: guard read `title` of markup alone, so 61 texts of page stood outside catalogue.
    check wordsMarkup("<b>slowest frame</b>") == @[(1, "slowest frame")]
    check wordsMarkup("<p>\n  of which</p>") == @[(2, "of which")]
    for attribute in ["alt", "aria-label", "placeholder", "title"]:
      check wordsMarkup("<i " & attribute & "=\"close help\"></i>") == @[(1, "close help")]
    check wordsMarkup("<i\n  aria-label=\"menu\">@WORD:NameChipMenu@</i>").len == 1
    # Style sheet writes text too, where nothing that walks texts of page would find it.
    check wordsMarkup("<style>\n.a::after { content: \"touch\"; }</style>") == @[(2, "touch")]
    check wordsMarkup("<style>.a::after { content: attr(data-touch); }</style>").len == 0
    check wordsMarkup("<style>.a { justify-content: center; }</style>").len == 0
    # Button of form wears its value, where field holds data in it.
    check wordsMarkup("<input type=\"button\" value=\"Save it\">") == @[(1, "Save it")]
    check wordsMarkup("<input type=\"range\" value=\"two\">").len == 0
    # Text around token is word too, and token inside attribute is not.
    check wordsMarkup("<b>@WORD:NameHeadView@ here</b>").len == 1
    check wordsMarkup("<i aria-label=\"@WORD:NameHeadView@\">@WORD:NameHeadView@</i>").len == 0


  test "markup passes notation, figures, code and what an element marks as no word":
    for source in [
      "<b>&mdash;</b><b>0</b><b>×</b><b>&#9654;</b>",
      "<!-- slowest frame --><style>.a { color: red; }</style><script>let one = 1;</script>",
      "<i id=\"chip-row\" class=\"brand\" data-title=\"none\"></i>",
      "<span translate=\"no\">camera, <span>framing</span></span>",
      "<style>@EMBED:NotoSans-Regular.ttf@</style>",
    ]:
      check wordsMarkup(source).len == 0
    # Text that only looks like markup ends, and is read to its end.
    for source in ["1 < 2", "x > 1 < 2", "<!-- slowest frame", "<style>.a { color: red; }"]:
      check wordsMarkup(source).len == 0
    # Mark ends with its own element, and not with one of same name inside it.
    check wordsMarkup("<span translate=\"no\"><span>mesh</span>x</span><b>of which</b>") ==
        @[(1, "of which")]


  test "a script is read wherever it hands text to the page, however the text is built":
    for source in [
      "toast('Not saved.');",
      "toast('Saved `' + name + '`.');",
      "writeText(row,\n  count + ' frames');",
      "line.title = is_open ? nimWording(Wording.TipRowEdit) : 'edit';",
      "tab.textContent = `${count} open`;",
      "grid.setAttribute(\n  'aria-label', count + ' handles');",
      "throw new SceneUnread('File is not a scene file.');",
      "context.fillText('fps', 0, 0);",
      "row.append('No objects');",
      "option.text = 'Rose';",
      "picker.add(new Option('all kinds'));",
      "row.textContent += ' hidden';",
      "row.insertAdjacentHTML('beforeend', '<b>pinned</b>');",
      "field.setCustomValidity('Give a number.');",
      "grid.setAttribute('aria-valuetext', count + ' handles');",
      "row.innerHTML = '<span class=\"chev\">open</span>';",
      "const told = is_undo ? word : 'Nothing left to redo.';\ntoast(told);",
    ]:
      check wordsScript(source).len == 1
    check wordsScript("a;\ntoast('Not saved.');") == @[(2, "Not saved.")]


  test "a script keeps its selectors, class names, notation and messages for its author":
    for source in [
      "toast(nimWording(Wording.NoteSceneFull));",
      "writeText(elementById('objects-count'), '(' + count + ')');",
      "row.className = 'object-row open';",
      "if (line.title === 'edit') toast(message);",
      "throw new Error('Pool offers no cell sizes.');",
      "// toast('Not saved.');\n/* toast('Not saved.'); */",
      "grid.setAttribute('role', 'tab');",
      "const mark = /toast\\('/; element.hidden = true;",
      "element_toast.classList.add('show');",
      "writeText(element_phase['build'] ?? null, reading);",
      "writeText(document.querySelector('.object-row'), reading);",
      "toast(nimWording(kind === 'undo' ? Wording.NoteUndoEnd : Wording.NoteRedoEnd));",
      "row.innerHTML = '<span class=\"chev\"></span>';",
      "console.error('Reader gave no bytes.');",
    ]:
      check wordsScript(source).len == 0


  test "a module that a reader meets whole writes no word at all":
    for source in [
      "gui.tooltip \"Hide it.\"",
      "appendChars(line, cursor, \" fps, \")",
      "  message: &\"{label} makes nothing drawable.\",",
      "of Key.Enter: \"enter\"",
      "const NAME = \"\"\"\nhold it\"\"\"",
    ]:
      check wordsModule(source).len == 1
    check wordsModule("discard\ngui.text(\"Hide it.\")") == @[(2, "Hide it.")]


  test "a module keeps its assertions, pragmas, comments and hidden ids":
    for source in [
      "doAssert count > 0,\n  \"Count must be positive; got \" &\n  &\"`{count}`.\"",
      "raise newException(ValueError, \"No such row.\")",
      "func `==`(a, b: Text): bool {.error: \"Compare words instead.\".}",
      "gui.inputText(\"##scene_file\")",
      "## Say \"words\".\n# Say \"words\".",
      "let c = '\"'; let d = '\"'",
      "const MAGIC = \"PGAS\"",
      "appendChars(line, cursor, \" / \")",
      "const NAME = \"\\u{1D7CF}\\n\\x0B\"",
      "if count < 0: raise newException(ValueError, \"Count must be positive.\")",
      "  else: doAssert false, \"No such row.\"",
      "  of Kind.Point: assert is_live, \"Handle must stand; got none.\"",
      "let path = getEnv(\"PGA_FONT_MATH\")",
      "when compileOption(\"assertions\"): check()",
    ]:
      check wordsModule(source).len == 0
    check wordsModule("errorText = \"No such row.\"").len == 1  # Name only opens as `error` does.


  test "an entry point full of options is read only where it hands text over":
    check wordsWindow("of \"screenshot\": panel.say(\"Seeds placed.\", clock)") ==
        @[(1, "Seeds placed.")]
    check wordsWindow("of \"screenshot\": echo \"Drew it.\"").len == 0
    for source in [
      "gui.text(\"Paused.\")",
      "gui.text \"Paused.\"",
      "gui.overlayLabel(x, y, cstring(\"no depth\"))",
      "if gui.button(\"Go on\"): discard",
    ]:
      check wordsWindow(source).len == 1
    check wordsWindow("gui.windowBegin(\"##scene\", width)").len == 0
    # Sentence is read before it reaches call, unless it is for person who works on code.
    for source in ["let note = \"Paused for now.\"", "note = &\"Drew {count} frames.\""]:
      check wordsWindow(source).len == 1
      check wordsBridge(source).len == 1
    check wordsWindow("raise newException(OSError,\n  \"Shader must compile.\")").len == 0
    for source in [
      "of \"KeyW\": cstring(\"touch\")",
      "toShown(\"Loaded the orrery.\")",
      "toShown($count & \" cells of the pool\")",
      "cstring(textShown(\"point\") & \": \")",
      "appendChars(line, cursor, \" objects\")",
    ]:
      check wordsBridge(source).len == 1
    check wordsBridge("of \"KeyW\": cstring(&\"m{SCENE_PAGE.len}\")").len == 0


  test "the page's markup writes no word itself":
    when defined(js): skip()  # JS backend reads no file.
    else: check wordsMarkup(readProject("pages/shell.html")) == newSeq[Finding]()


  test "the path above the name reads alike on the page and in the window":
    # Markup spells it out, since `koch name-pages` prints it so, and window takes its parts.
    when defined(js): skip()  # JS backend reads no file.
    else:
      let
        page = readProject("pages/shell.html")
        path = page[page.find("<nav class=\"path\"") ..< page.find("</nav>")]
      check path.count("href=\"") == len(PLACES_PATH)
      for place in PLACES_PATH:
        check path.count("href=\"" & place.address & "\"") == 1
        check path.contains(">" & place.name & "</a>")
      check path.contains(" aria-hidden=\"true\"> " & MARK_PATH)  # Screen reader hears names alone.
      check path.endsWith(">" & PLACES_PATH[^1].name & "</a>")


  test "no script of the page writes a word itself":
    when defined(js): skip()  # JS backend reads no file.
    else:
      var count = 0
      for path in walkFiles(PATH_PROJECT / "src/browser/*.ts"):
        inc count
        for (line, text) in wordsScript(readFile(path)):
          checkpoint(&"{path.extractFilename}:{line}: {text}")
          fail()
      check count >= COUNT_SCRIPTS_LEAST


  test "the window writes no word itself":
    when defined(js): skip()  # JS backend reads no file.
    else:
      let
        panel = wordsModule(readProject("src/desktop/panel.nim"))
        entry = wordsWindow(readProject("src/desktop/main.nim"))
      check panel == newSeq[Finding]()
      check entry == newSeq[Finding]()


  test "no module both front-ends share writes a word itself, and nor does the bridge":
    when defined(js): skip()  # JS backend reads no file.
    else:
      for name in ["help", "interaction", "scene"]:
        for (line, text) in wordsModule(readProject("src/pga_visualiser" / name & ".nim")):
          checkpoint(&"{name}.nim:{line}: {text}")
          fail()
      check wordsBridge(readProject("src/browser/bridge.nim")) == newSeq[Finding]()
