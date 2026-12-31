## Hold what finds words that source writes itself, on backend of page and of window.
##   Authorities: HTML Living Standard and WAI-ARIA 1.3, as `literals.nim` names them.
##   Each routine is held to examples of its own, since no authority says what program shows.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]

import ../../src/glazier/literals


const CONVENTIONS = Conventions(
  calls_showing: @[
    ("SceneUnread", ARGUMENTS_ALL), ("cstring", ARGUMENTS_ALL), ("gui.", ARGUMENTS_ALL),
    ("make", 2..2), ("panel.say", ARGUMENTS_ALL), ("toast", ARGUMENTS_ALL),
    ("writeText", 1..1),
  ],
  calls_naming: @["elementById"],
  calls_author: @["log."],
  literals_kept: @["PGAS"]
)
  ## Hold conventions of project that names its helpers.

func script(source: string): seq[string] = source.wordsScript(CONVENTIONS).mapIt(it.text)
  ## List words that script hands over.

func nim(source: string): seq[string] = source.wordsNim(CONVENTIONS).mapIt(it.text)
  ## List words that Nim hands over.

func whole(source: string): seq[string] = source.wordsNimWhole(CONVENTIONS).mapIt(it.text)
  ## List each word of Nim that reader can meet.

func markup(source: string): seq[string] = source.wordsMarkup.mapIt(it.text)
  ## List words of markup.



suite "Internal: Literals of Markup":
  test "a text counts with the line where it opens":
    check wordsMarkup("<b>slowest frame</b>") == @[(1, "slowest frame")]
    check wordsMarkup("<p>\n  of which</p>\n<i>\nlast\none</i>") ==
        @[(2, "of which"), (4, "last one")]
    check markup("a &mdash; b 12 &#9654; × <b>x</b>") == newSeq[string]()
    check markup("f&uuml;r") == @["f&uuml;r"]


  test "an attribute that a reader meets counts, however it is written":
    for name in [
      "abbr", "alt", "download", "label", "placeholder", "title",  # HTML 3.2.6.2
      "aria-braillelabel", "aria-brailleroledescription", "aria-colindextext",  # ARIA 6.4
      "aria-description", "aria-label", "aria-placeholder", "aria-roledescription",  # ARIA 6.4
      "aria-rowindextext", "aria-valuetext",  # ARIA 6.4
    ]:
      check markup("<i " & name & "=\"close help\">3</i>") == @["close help"]
      check markup("<i " & name & " = 'close help'>3</i>") == @["close help"]  # HTML 13.1.2.3
      check markup("<i\n" & name.toUpperAscii & "=close>3</i>") == @["close"]  # HTML 13.1.2.3
      check markup("<i data-" & name & "=\"close help\">3</i>").len == 0
      check markup("<i " & name & "=\"a > b\">x</i>").len == 0
      check markup("<i " & name & "=\"close it >\">x</i>") == @["close it >"]
      check markup("<i " & name & "=\"12\" " & name & "=\"close help\">").len == 0  # HTML 13.2.5.33


  test "a button wears its value, and a page its description":
    for kind in ["button", "RESET", "submit"]:  # HTML 3.2.6.2
      check markup("<input type=" & kind & " value='Save it'>") == @["Save it"]
      check markup("<input value='Save it' type=" & kind & ">") == @["Save it"]
    check markup("<input type=range value=two>").len == 0
    check markup("<button value=two>3</button>").len == 0
    for name in [
      "application-name", "apple-mobile-web-app-title", "Description", "keywords",
      "og:description", "og:image:alt", "og:site_name", "og:title", "twitter:description",
      "twitter:image:alt", "twitter:title",
    ]:
      for key in ["name", "property"]:
        check markup("<meta " & key & "='" & name & "' content='Trees of a text'>") ==
            @["Trees of a text"]
    check markup("<meta name=viewport content='width=device-width'>").len == 0


  test "an element that is not translated passes, with its attributes and all inside it":
    # HTML 3.2.6.2, for each check here.
    check markup("<i translate=no title='mesh one'>mesh <b>two</b></i> of which") == @["of which"]
    check markup("<i translate=NO>mesh<i>two</i>three</i> of which") == @["of which"]
    check markup("<i translate=no>mesh <b translate=yes>of which</b> two</i>") == @["of which"]
    check markup("<i translate=no>mesh <b translate>of which</b> two</i>") == @["of which"]
    check markup("<i translate=no><b translate=maybe>mesh</b></i>").len == 0
    check markup("<i translate=no>mesh<b>two</i>of which") == @["of which"]
    check markup("<i translate=no>mesh</b>two</i>of which") == @["of which"]
    check markup("<i data-one=no hidden=no>of which</i>") == @["of which"]


  test "an element that holds nothing ends at once":
    for name in [
      "area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param",
      "source", "track", "wbr",
    ]:  # HTML 13.1.2, and 13.2.6.4.7 for `param`.
      check markup("<" & name & " translate=no>of which") == @["of which"]
    for name in ["math", "svg"]:
      check markup("<" & name & "><x translate=no /><y>of which</y></" & name & ">") ==
          @["of which"]
      check markup("<" & name & "><title translate=no /><y>of which</y></" & name & ">") ==
          @["of which"]
      check markup("<" & name & " translate=no />of which") == @["of which"]
    check markup("<i translate=no />mesh").len == 0  # HTML 13.2.6.4.7: sign counts in SVG alone.


  test "an element ends where its closing tag may be left out":
    for (ended, followers) in {
      "li": @["li"], "dt": @["dt", "dd"], "dd": @["dd", "dt"], "rt": @["rt", "rp"],
      "rp": @["rt", "rp"], "optgroup": @["optgroup", "hr"], "option": @["option", "optgroup", "hr"],
      "p": @["address", "article", "aside", "blockquote", "details", "dialog", "div", "dl",
        "fieldset", "figcaption", "figure", "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6",
        "header", "hgroup", "hr", "main", "menu", "nav", "ol", "p", "pre", "search", "section",
        "table", "ul"],
      "thead": @["tbody", "tfoot"], "tbody": @["tbody", "tfoot"], "tr": @["tr"],
      "td": @["td", "th"], "th": @["td", "th"],
      "caption": @["colgroup", "tbody", "tfoot", "thead", "tr"],
      "colgroup": @["tbody", "tfoot", "thead", "tr"], "tfoot": @[],
    }:  # HTML 13.1.2.4
      for name in followers:
        checkpoint ended & " before " & name
        check markup("<x><" & ended & " translate=no>mesh<" & name & ">of which") == @["of which"]
      check markup("<x><" & ended & " translate=no>mesh<b>two</b></x>of which") == @["of which"]
    check markup("<table><tr translate=no><td>mesh<p>two<tr><td>of which</table>") ==
        @["of which"]
    check markup("<li translate=no>mesh<ul><li>two</ul>three<li>of which") == @["of which"]


  test "a style sheet counts where it writes text":
    check wordsMarkup("<style>\n.a::after { content: \"touch\"; }</style>") == @[(2, "touch")]
    check markup("<style>.a::after{content:'on' counter(a) \"off\"}</style>") == @["on", "off"]
    check markup("<style>.a::after{content:'\\00006fe'}</style>") == @["oe"]
    for text in ["\\9on", "\\6f n", "\\6f\\6e", "\\00006fn", "o\\n", "\\6F \\6E "]:
      checkpoint text
      check markup("<style>.a::after{content:'" & text & "'}</style>") == @["on"]  # CSS 4.3.7
    check markup("<style>.a::after{content:'\\'of'}</style>") == @["'of"]
    check markup("<style>.a::after{CONTENT:'Of'}</style>") == @["Of"]
    check markup("<style translate=no>.a::after{content:'of'}</style>").len == 0
    check markup("<style>/* two */ .a::after{content:'on'} /* mesh */ .b::after{content:'off'}") ==
        @["on", "off"]
    check markup("<style>.a::after{content:'on\\") == @["on"]
    for style in [
      ".a::after { content: attr(data-touch); }", ".a { justify-content: center; }",
      ".a::after { content: url('touch.svg') '×'; }", "/* content: 'touch' */ .a { color: red; }",
      ".a { --content: 'touch'; }", ".content { font-family: 'Noto Sans'; }", "content", "content:",
      "content: 'touch",
    ]:
      checkpoint style
      check markup("<style>" & style & "</style>").len == ord(style == "content: 'touch")


  test "a script inside markup is read as a script, and data there is not":
    check wordsMarkup("<b>\n</b><script>\ntoast('of which');</script>", CONVENTIONS) ==
        @[(3, "of which")]
    check markup("<script>row.title = 'of which';</script>") == @["of which"]
    for kind in ["module", "text/javascript", "application/javascript", "Text/ECMAScript"]:
      check markup("<script type=" & kind & ">row.title = 'of which';</script>") == @["of which"]
    check wordsMarkup("<b>\n<i onclick=\"toast('of which')\">3</i>", CONVENTIONS) ==
        @[(2, "of which")]
    check script("row.innerHTML = \"<script>toast('of which')</script>\";") == @["of which"]
    check markup("<script type='application/json'>{\"a\": \"Say what it is.\"}</script>").len == 0
    check markup("<script>let one = '<b>'; let two = 'of which';</script>").len == 0
    check script("row.innerHTML = '<script>row.title = \"of which\";</script>';") == @["of which"]
    check script("row.innerHTML = '<script>let one = \"of which\";</script>';").len == 0


  test "a title and a field hold text alone":
    check markup("<title>Trees <b>of</b></title>") == @["Trees <b>of</b>"]  # HTML 13.1.2
    check markup("<textarea>Trees <b>of</b></textarea>") == @["Trees <b>of</b>"]
    check markup("<textarea translate=no>Trees <b>of</b></textarea>").len == 0
    check wordsMarkup("<title>\nTrees</title>") == @[(2, "Trees")]
    check markup("<TITLE>Trees</TITLE> of") == @["Trees", "of"]


  test "a token of a build and a comment pass, and a word beside one does not":
    for source in [
      "@WORD:NameSave@", "@BODY@", "<i title=\"@WORD:NameSave@\">@WORD:NameSave@</i>",
      "<!-- slowest frame <b> -->", "<!---->", "<!DOCTYPE html>", "<?xml version='1.0'?>",
    ]:
      checkpoint source
      check markup(source).len == 0
    check markup("<b>@WORD:NameSave@ here</b>") == @["@WORD:NameSave@ here"]
    check markup("<!DOCTYPE html>of which") == @["of which"]
    check markup("<b>me@host and you@host</b>").len == 1


  test "a text that the project keeps passes wherever it stands alone":
    let source = "<b title=PGAS>PGAS</b><style>.a::after{content:'PGAS'}</style>PGAS of which"
    check source.wordsMarkup(CONVENTIONS).mapIt(it.text) == @["PGAS of which"]
    check script("row.innerHTML = '<b>PGAS</b>'; toast('PGAS'); const a = 'It is PGAS.';") ==
        @["It is PGAS."]


  test "words come in the order of the source, whatever holds them":
    let source = "<script>toast('one of')</script>\n<b title='two of'>three of</b>\n" &
        "<i onclick=\"toast('four of')\">five of</i>"
    check source.wordsMarkup(CONVENTIONS) ==
        @[(1, "one of"), (2, "two of"), (2, "three of"), (3, "four of"), (3, "five of")]
    check script("toast(`${'one of'} two of ${'three of'}`); toast('four of');") ==
        @["… two of …", "one of", "three of", "four of"]


  test "a comment passes, and so does what stands in place of a tag":
    for comment in ["<!-- mesh -->", "<!---->", "<!-->", "<!--->", "<!-- a > b -- > -->"]:
      checkpoint comment
      check markup(comment & "of which") == @["of which"]  # HTML 13.2.5.43


  test "a sign that opens no tag is text, and markup that breaks off is read to its end":
    check markup("1 < 2 of which") == @["1 < 2 of which"]
    check markup("x > 1 of <") == @["x > 1 of <"]
    for source in [
      "1 < 2", "x > 1 < 2", "<!-- slowest frame", "<style>.a { color: red; }", "<", "</", "<b",
      "<b title", "<b title=", "<b title='", "", "&", "@",
    ]:
      checkpoint source
      check markup(source).len == 0
    check markup("<b title='close it") == @["close it"]
    check markup("@WORD:") == @["@WORD:"]
    check markup("@AB") == @["@AB"]



suite "Internal: Literals of Script":
  test "a call of the browser counts, at the argument that a reader meets":
    for call in [
      "alert($)", "confirm($)", "prompt($)", "row.after($)", "row.append(one, $)", "row.before($)",
      "row.prepend($)", "row.replaceChildren($)", "row.replaceWith($)", "new Option($, one)",
      "document.createTextNode($)", "field.setCustomValidity($)", "row.setHTMLUnsafe($)",
      "row.insertAdjacentHTML(one, $)", "row.insertAdjacentText('beforeend', $)",
      "context.fillText($, 0, 0)", "context.strokeText($, 0, 0)", "new Notification($)",
      "row.setAttribute('aria-label', $)", "row.setAttribute(String('aria-label'), $)",
      "row.setAttribute('TITLE', $)", "row.setAttributeNS(null, 'title', $)",
      "row.setAttributeNS('of', String('title'), $)", "document.write($)", "toast?.($)",
      "toast!($)",
      "toast<string>($)", "toast<Map<string, number[]>>($)", "row.append?.($)",
      "row.setAttribute(\n  \"title\",\n  $)",
      "find('.row').append($)", "row?.append($)", "rows[0].append($)",
      "registration.showNotification($)", "new SpeechSynthesisUtterance($)",
    ]:
      for (literal, told) in {
        "'close it'": "close it", "\"close it\"": "close it", "`close it`": "close it",
        "'close ' + name": "close", "count + ' of ' + most": "of", "'close' + ' it'": "close… it",
        "(is_open ? 'close it' : name)": "close it", "`${count} of ${most}`": "… of …",
        "'caf\\u00e9'": "café", "'caf\\xe9'": "café", "'close \\\r\nit'": "close it",
        "'close \\\nit'": "close it", "'clo\\se'": "close", "'\\x73ave'": "save",
        "'it\\'s'": "it's",
        "`${is_open ? 'close it' : ''}`": "close it", "['close it']": "close it",
        "'<b class=\"row\">close it</b>'": "close it", "'<b title=\"close it\"></b>'": "close it",
        "'<b class=\"' + name + '\">close it</b>'": "close it",
      }:
        checkpoint call.replace("$", literal)
        check script(call.replace("$", literal) & ";") == @[told]
        check script(call.replace("$", literal)) == @[told]


  test "a write to a property that a reader meets counts, and a comparison does not":
    for name in [
      "alt", "ariaBrailleLabel", "ariaBrailleRoleDescription", "ariaColIndexText",
      "ariaDescription", "ariaLabel", "ariaPlaceholder", "ariaRoleDescription",
      "ariaRowIndexText", "ariaValueText", "download", "innerHTML", "innerText", "label",
      "nodeValue",
      "outerHTML", "placeholder", "text", "textContent", "title",
    ]:
      for write in ["row.$ = 'close it';", "row.$='close it'", "find('.row').$ += 'close it';",
          "row.$ =\n  'close it';",
          "row.$ = is_open\n? 'close it'\n: name;", "row.$ = is_open\n  ? 'close it'\n  : name;",
          "row!.$ ??= 'close it';", "row.$ ||= 'close it';", "row.$ = is_open\n  && 'close it';",
          "row.$ = name ||\n  'close it';", "row.$ = name\n  .concat('close it');",
          "if (a) { row.$ = 'close it' }"]:
        checkpoint write.replace("$", name)
        check script(write.replace("$", name)) == @["close it"]
      for read in ["if (row.$ === 'close it') a();", "row.$ != 'close it'", "a(row.$, 'close it')",
          "row.$;\nlet a = 'close it';", "row.$ = one\nlet a = 'close it'",
          "row.$ = one\n  let a = 'close it'", "let $ = 'close it';",
          "row.$ = one; let a = 'close it';", "rows.find((row) => row.$ => 'close it');"]:
        checkpoint read.replace("$", name)
        check script(read.replace("$", name)).len == 0


  test "a routine of the project counts by its own conventions, which go first":
    check wordsScript("a;\ntoast('Not saved.');", CONVENTIONS) == @[(2, "Not saved.")]
    check wordsScript("toast('not saved');").len == 0  # No convention names it.
    check script("page.toast('not saved');") == @["not saved"]
    for name in ["roast", "$toast", "_toast", "étoast", "toasts", "toast2"]:
      checkpoint name
      check script(name & "('not saved');").len == 0
    check script("showError('Not saved.');") == @["Not saved."]  # Routine, and no class of error.
    check script("make('span', 'row open', 'close it');") == @["close it"]
    for name in ["", "."]:  # Name that says nothing takes nothing.
      let empty = Conventions(
        calls_showing: @[(name, ARGUMENTS_ALL)],
        calls_naming: @[name],
        calls_author: @[name],
        literals_kept: @[name]
      )
      check wordsScript("toast('of which'); row.title = 'close it';", empty).len == 1
    check script("writeText(elementById('objects-count'), 'of');") == @["of"]
    check script("throw new SceneUnread('File is not a scene file.');") ==
        @["File is not a scene file."]


  test "a whole sentence counts anywhere, and so does text between two tags":
    check script("const told = 'Nothing is left.';\ntoast(told);") == @["Nothing is left."]
    check script("const told = 'Saved ' + count + ' rows.';") == @["Saved … rows."]
    check script("const told = `Saved ${count} rows…`;") == @["Saved … rows…"]
    for told in ["Is it saved?", "Save it now!", "Ça ne marche pas."]:
      check script("const told = ' " & told & " ';") == @[told]
    check script("const told = `${name} was not saved.`;") == @["… was not saved."]
    for source in [
      "row.setAttribute(name, $)", "row.setAttribute('role', $)",
      "row.setAttributeNS(one, two, $)",
      "row.setAttributeNS('title', 'role', $)", "row.setAttributeNS(one, 'role', $)",
      "make($, 'row', one)",
      "new Option(name, $)", "writeText($, one)", "elementById($)",
    ]:
      checkpoint source
      check script(source.replace("$", "'It was not saved.'")) == @["It was not saved."]
      check script(source.replace("$", "'not saved'")).len == 0
    check script("make('b', 'class=\"row\" title=\"close it\"', one)") == @["close it"]
    for source in ["names['It was not saved.']", "if (a === 'It was not saved.') b();"]:
      check script(source).len == 0
    check script("const told = '<b>pinned</b>';") == @["pinned"]
    check script("const told = '\" title=\"close it\">';") == @["close it"]
    check script("const told = '\">of which';") == @["of which"]
    check script("row.innerHTML = '<img alt=\"close it\">';") == @["close it"]
    for source in [
      "const told = 'Nothing';", "const told = 'nothing is left.';", "const told = '12 / 40.';",
      "const told = '<b class=\"row\"></b>';",
      "const told = '\" class=\"row\" style=\"left: 0\">';", "const told = '<path> to file';",
      "const told = 'a=';", "const told = 'Set a=\"b\" here';",
      "const told = 'one > two of it';",
    ]:
      checkpoint source
      check script(source).len == 0


  test "text for a person who works on the code passes, and so does a name":
    for source in [
      "throw new Error('Pool offers no sizes.');", "throw new TypeError('Pool offers none.');",
      "throw new RangeError('Pool offers none.');", "assert(a, 'Pool offers no sizes.');",
      "console.error('Reader gave no bytes.');", "console.log(`Reader gave ${a} bytes.`);",
      "log.warn('Reader gave no bytes.');", "window.console.warn('Reader gave no bytes.');",
      "toast(words(Wording.NoteFull));",
      "toast(document.querySelector('.object-row').title);", "toast(names['build']);",
      "if (kind === toast('close it')) f();",
      "toast(names['build ' + kind]);", "toast(names[kind]['build']);",
      "toast(kind === 'undo' ? one : two);", "toast('undo' !== kind ? one : two);",
      "row.append(document.createElement('span'));", "row.insertAdjacentHTML('beforeend', one);",
      "new Option(name, 'first-kind');", "row.className = 'object-row open';",
      "grid.setAttribute('role', 'tab');", "toast('PGAS');", "toast('&nbsp;');",
      "toast('12 / 40');", "showError(kind);",
      "toast('\\n\\t\\r\\b\\f\\v\\0');", "element.classList.add('show');", "append('close it');",
    ]:
      checkpoint source
      check script(source).len == 0


  test "a literal that a call looks up passes, though the call stands where text is handed over":
    for name in [
      "closest", "createElement", "createElementNS", "getAttribute", "getElementById",
      "getElementsByClassName", "getElementsByTagName", "getItem", "getPropertyValue", "matches",
      "querySelector", "querySelectorAll",
    ]:
      checkpoint name
      check script("toast(row." & name & "('close it'));").len == 0
      check nim("toast(row." & name & "(\"close it\"))").len == 0
      check nim("toast(row." & name & " \"close it\")").len == 0


  test "a comment and a pattern hold no text, and a quote in one opens none":
    for source in [
      "// toast('close it');\n", "/* toast('close it');\n */", "/* ' */", "// '\n",
      "a = b.replace(/'/g, c);", "a = /[/']/;", "a = /\\/'/;", "/'/.test(a);", "a = (/'/);",
      "a = 1 / 2 + '/';", "a = b / c + '/';", "a = f(b) / c + '/';", "a = b[c] / d + '/';",
      "a = b! / c + '/';", "a = b[0]! / c + '/';", "a = f(b)! / c + '/';", "a = !/'/.test(b);",
      "return !/'/.test(b);", "return!/'/.test(b);", "a = 'b' / c + '/';",
      "a = b++ / c + '/';", "a = b-- / c + '/';", "a = $b / c + '/';",
      "a = /b/ / c + '/';", "{ a = 1; }", "}", "a = 1 / 2;\nb = 3 / 4;",
      "const a = /toast\\('/; b.hidden = true;",
      "a = b.replace(/[/'\"]/g, c); // toast('d')\n", "return /'/.test(a) ? 1 / 2 : 'close it';",
      "a = 1 / 2; b = 'close it' / 3;", "a = b / c; // 'd'\n", "a++ / b; c = '/';",
    ]:
      checkpoint source
      check script(source).len == 0
      check script(source & " toast('of which');") == @["of which"]
    for word in [
      "await", "case", "delete", "do", "else", "in", "instanceof", "new", "of", "return", "throw",
      "typeof", "void", "yield",
    ]:
      checkpoint word
      check script(word & " /'/.test(a); toast('of which');") == @["of which"]
    check script("toast(() => { return['of which']; });") == @["of which"]
    check script("a = row[b<c]>(d); const told = 'It is saved.';") == @["It is saved."]
    for hidden in ["/* ) */", "/* ( */", "')'", "'('", "/)/", "`)`", "// )\n", "/* ' */"]:
      checkpoint hidden
      check script("toast(" & hidden & "+ 'of which'); f('close it');").allIt("of which" in it)
      check script("toast(" & hidden & "+ 'of which'); f('close it');").len == 1
    check script("/**/toast('of which')/**/;") == @["of which"]
    check script("toast(`${f({ a: one })} of which`);") == @["… of which"]
    check script("toast(`${`${one} of`} which`);") == @["… which", "… of"]
    check wordsScript("toast(`${f({\n a: one })}\nof which`);", CONVENTIONS) ==
        @[(3, "… of which")]
    check script("a = `${b / 2}${c.replace(/`/g, '')}`; toast('of which');") == @["of which"]



suite "Internal: Literals of Nim":
  test "a call or a command that hands text over counts, however the text is spelled":
    for call in [
      "gui.text($)", "gui.text $", "gui.text2 $", "gui.overlayLabel(x, y, $)",
      "panel.say $, clock", "row.title =\n $", "row.title =\n  if is_open: name\n  else: $",
      "page.toast($)", "if gui.button($): discard", "of \"KeyW\": cstring($)",
      "row.append($)", "row.textContent = $", "row.title =\n  $", "row.title &= $",
      "row.setAttribute(\"aria-label\", $)", "row.setAttribute(cstring(\"aria-label\"), $)",
      "row.setAttribute(cstring\"title\", $)", "row.title = try: f() except ValueError: $",
      "row.title =\n  try: f()\n  except ValueError: $", "row.title = block: $",
      "gui.text try: name except ValueError: $", "gui.text a of Leaf, $",
      "discard make(\"span\", \"row\", $)",
      "row.title =\n  if is_open: $\n  else: name", "row.title = (if a: name else: $)",
      "toast(\n  $\n)", "toast((if a in [\"b\"]: $ else: name))",
      "rows[0].append $", "find(name).append $", "gui.text a in b, $", "gui.text a notin {b, c}, $",
      "gui.text -a, $", "gui.text <>f($)", "gui.text `a`, $", "gui.text 'a', $",
      "row.title = when a: $ else: name", "row.title =\n  case a\n  of b: $\n  else: name",
      "if a:\n  row.title =\n    b & $", "let a = cstring($)",
      "listen(proc () =\n  panel.say a, $)", "listen(proc () = panel.say(a, $))",
    ]:
      for (literal, told) in {
        "\"close it\"": "close it", "cstring\"close it\"": "close it",
        "r\"close \\it\"": "close \\it", "r\"close \"\"it\"\"\"": "close \"it\"",
        "\"\"\"close \"it\" \"\"\"": "close \"it\"", "&\"close {name}\"": "close …",
        "fmt\"close {name}\"": "close …", "\"close \" & name & \" it\"": "close … it",
        "&\"{{close}} {a:>3}\"": "{close} …", "\"clo\\x73e\"": "close", "\"clo\\115e\"": "close",
        "\"caf\\xC3\\xA9\"": "café", "\"clo\\u0073e\"": "close", "\"clo\\u{73}e\"": "close",
        "\"close\" & \"d\"": "close…d",
        "\"it\\\"s\"": "it\"s", "\"<b class=\\\"row\\\">close it</b>\"": "close it",
        "fmt\"\"\"{(if a: \"close it\" else: \"\")}\"\"\"": "close it",
      }:
        checkpoint call.replace("$", literal)
        check nim(call.replace("$", literal)) == @[told]


  test "an entry point full of options is read only where it hands text over":
    check wordsNim("of \"save\":\n  panel.say(\"Seeds placed\", clock)", CONVENTIONS) ==
        @[(2, "Seeds placed")]
    for source in [
      "of \"screenshot\": echo \"Drew it.\"", "gui.windowBegin(\"##scene\", width)",
      "gui.width + size(\"close it\")", "gui.text(name)\nlet a = \"close it\"",
      "gui.text name\nlet a = \"close it\"", "let a = gui.WIDTH div size(\"close it\")",
      "row.title = name\nlet a = \"close it\"", "make(\"span\", \"row open\", name)",
      "f(row.title == \"close it\")", "toast = \"close it\"", "append(\"close it\")",
      "if a: gui.text name\nelif b: f \"close it\"", "f(gui.text a, \"close it\")",
      "raise newException(OSError,\n  \"Shader must compile.\")",
      "func a(): cstring {.exportc.} =\n  f(\"close it\")",
      "func a(): cstring =\n  f(\"close it\")",
      "if a == cstring\"close it\": b()", "if a != cstring(\"close it\"): b()",
      "cstring(&\"m{SCENE.len}\")", "toast(a == f(\"close it\"))",
      "let a = gui.text\nlet b = \"close it\"", "if a:\n  row.title = b\n  let c = \"close it\"",
    ]:
      checkpoint source
      check nim(source).len == 0
    check nim("let a = cstring\"close it\"") == @["close it"]
    for call in ["\"close it\".toast", "\"close it\".cstring.toast()", "\"close it\".toast(clock)"]:
      check wordsNim(call, Conventions(calls_showing: @[("toast", 0..0)])).len == 1
    check nim("\"close it\".make(one)").len == 0
    check nim("\"close it\".echo").len == 0
    for hidden in ["#[ ) ]#", "#[ ( ]#", "\")\" &", "\"(\" &", "')' &", "# )\n", "f(')') &"]:
      checkpoint hidden
      check nim("toast(" & hidden & " \"of which\"); f(\"close it\")").len == 1


  test "a word that stands between two operands opens no command":
    for word in [
      "and", "as", "div", "do", "elif", "else", "from", "in", "is", "isnot", "mod", "notin", "of",
      "or", "shl", "shr", "xor",
    ]:
      checkpoint word
      check nim("let a = gui.WIDTH " & word & " size(\"close it\")").len == 0
      check nim("let a = gui.WIDTH " & word & " [b] and size(\"close it\")").len == 0
    for sign in ["-", "+", "&", "==", "<", "*", "/"]:
      checkpoint sign
      check nim("let a = gui.WIDTH " & sign & " size(\"close it\")").len == 0
    for opening in ["$", "@[", "(", "[", "not "]:
      checkpoint opening
      check nim("gui.text " & opening & "size(\"close it\")") == @["close it"]


  test "a sentence counts across the lines that code joins it from":
    check wordsNim("let a =\n  \"Say what it is, \" &\n  \"and why.\"") ==
        @[(2, "Say what it is, …and why.")]
    check nim("for one in [\"alt\"]: bar.setAttribute(cstring(one), \"It was not saved.\")") ==
        @["It was not saved."]
    check nim("f \"Say \" & b\ng c & \"why.\"").len == 0  # Line ends statement.
    for sign in [",", ";", ":", "=", ")", " ?"]:
      checkpoint sign
      check nim("f(\"Say \" & b" & sign & " c & \"why.\"").len == 0
      check script("f('Say ' + b" & sign & " c + 'why.'").len == 0
    check nim("f(\"Say \" & b(c, d: e) & \" why.\")") == @["Say … why."]
    check script("f('Say '\n  + b\n  + ' why.')") == @["Say … why."]
    check nim("let a = \"\"\"\n<p>\n  close it</p>\"\"\"") == @["close it"]
    check wordsNimWhole("let a = \"\"\"\nhold it\"\"\"") == @[(2, "hold it")]
    check wordsNim("let a = \"\"\"\n<p>\n  close it</p>\"\"\"") == @[(3, "close it")]


  test "a module that a reader meets whole writes no word at all":
    for (source, told) in {
      "gui.tooltip \"Hide it.\"": "Hide it.", "appendChars(line, cursor, \" fps, \")": "fps,",
      "message: &\"{label} makes nothing.\",": "… makes nothing.",
      "of Key.Enter: \"enter\"": "enter", "page.error(\"no row\")": "no row",
      "const NAME = \"\"\"\nhold it\"\"\"": "hold it", "errorText = \"no row\"": "no row",
      "gui.button(\"Save##first\")": "Save", "for one in [\"save\"]: f(one)": "save",
      "f(a in [\"b\"], \"save\")": "save", "a in [\"cd\"] and f(\"save\")": "save",
      "let a = \"## Save\"": "## Save", "let a = \"Save##\"": "Save##",
      "a in [\"cd\"] or f(\"save\")": "save", "for a in b:\n  if c in [\"d\"]: f \"save\"": "save",
      "for a in b:\n  if c in [\"load\"]: f \"save\"": "save",
    }:
      checkpoint source
      check whole(source) == @[told]
    check wordsNimWhole("discard\ngui.text(\"Hide it.\")") == @[(2, "Hide it.")]


  test "a module keeps its assertions, pragmas, comments, names and hidden ids":
    for source in [
      "doAssert count > 0,\n  \"Count must be positive; got \" &\n  &\"`{count}`.\"",
      "raise newException(ValueError, \"No such row.\")", "echo \"no\", \"row\"",
      "quit(\"no row\")", "macros.error(\"12\")",
      "func `==`(a, b: Text): bool {.error: \"Compare words instead.\".}",
      "proc a() {.importjs: \"document.title\", used.}", "gui.inputText(\"##scene_file\")",
      "gui.inputText(\"###scene\")", "## Say \"words\".\n# Say \"words\".",
      "#[ Say \"words\" #[ and \"more\" ]# of \"them\" ]#", "##[ Say \"words\" ]##",
      "let c = '\"'; let d = '\"'; let e = '\\''; let f = '\\\\'", "let a = 1'u8; let b = {'\"'}",
      "const MAGIC = \"PGAS\"", "appendChars(line, cursor, \" / \")",
      "const NAME = \"\\u{1D7CF}\\n\\x0B\\t\"", "of \"save\", \"load\": discard",
      "if count < 0: raise newException(ValueError, \"Count must be positive.\")",
      "  else: doAssert false, \"No such row.\"", "if name in [\"save\", \"load\"]: discard",
      "  of Kind.Point: assert is_live, \"Handle must stand; got none.\"",
      "let path = getEnv(\"PGA_FONT_MATH\")", "when compileOption(\"assertions\"): check()",
      "if name == \"save\" or \"load\" != name: discard",
      "let a = node{\"title\", \"text\"}.getStr",
      "let a = node[\"title\"]", "log.info \"Drew it\"", "echo (if a: \"drew\" else: \"kept\")",
      "echo if a: \"drew\" else: \"kept\"",
    ]:
      checkpoint source
      check whole(source).len == 0
      check whole(source & "\nlet it = \"of which\"") == @["of which"]


  test "a statement for a person who works on the code keeps its text, as a call or a command":
    for name in [
      "assert", "debugEcho", "doAssert", "doAssertRaises", "echo", "error", "hint",
      "newException", "quit", "raise", "warning",
    ]:
      checkpoint name
      check whole(name & "(\"no row\")").len == 0
      check whole(name & " a, \"no row\"").len == 0
      check whole("if a: " & name & " \"no row\"").len == 0
      check whole(name & " `a` & \"no row\"").len == 0
      check whole(name & " 'a' notin b, \"no row\"").len == 0
      check whole(name & " a,\n  b,\n  \"no row\"\nf \"of which\"") == @["of which"]
      check whole(name & "s(\"no row\")") == @["no row"]


  test "a bracket and a format mark in long text open no comment and no text":
    check whole("let a = fmt\"\"\"{b:#x} of {c[\"key\"]}\"\"\"; let d = \"is\"") ==
        @["… of …", "is"]
    check whole("let a = &\"\"\"{{of}}\"\"\"") == @["{of}"]
    check whole("f('\\'', \"of which\")") == @["of which"]
    check whole("f([\"of which\"], @[\"is\"])") == @["of which", "is"]
    check whole("let a = b&\"{of\"") == @["{of"]  # Sign joins here, and formats nothing.


  test "source that breaks off is read to its end":
    for source in [
      "", "\"", "\"of", "\"\"\"of", "&\"{of", "fmt\"\"\"{of", "'", "'\\", "\"\\", "\"\\u{", "#[ of",
      "f(", "f(\"", "a.title =", "a.title = \"", ")", "}", "]", ",", ":", "a in", "\"a\" &",
    ]:
      checkpoint source
      discard whole(source)
      discard script(source)
      discard script("`${" & source)
      check whole("\"of\";" & source).anyIt(it == "of")
