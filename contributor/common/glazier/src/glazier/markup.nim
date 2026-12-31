## Read markup for words that it writes itself, in place of token that build fills from table.
##   Shared by `literals.nim`, whose findings it gives, and by `roles.nim`; no part of surface.
##     Each `*` below lets one of those two reach name.
##   Words stand in text, in attributes that standard calls translatable, and in style sheet, whose
##       `content` adds text.
##   Element with `translate="no"` passes, with all inside it: it holds data, notation or name.
##     Browser that translates page reads same mark, so one mark serves both.
##   Tags are read by rules of standard, so tag that its author left out still ends its element.
##     Cost: element that stands crossed with another, as `<p><b>`, ends here later than in browser.
##   Text can be fragment, since code writes markup in pieces, so tag may break off at its end.
##
##   Authorities, read on 2026-12-31:
##     HTML Living Standard, 3.2.6.2, translatable attributes; 13.1.2, elements; 13.2.5, tags;
##     WAI-ARIA 1.3, 6.4, translatable attributes.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils]
from std/unicode import isUpper, runeAt

import ./words


type  #  Define words found, and what markup is taken apart into.
  Found* = tuple[at: int, text: string]
    ## Define text found, by index where it stands in what holds it.

  Page* = object  ## Define what markup holds: words that it writes itself, and code that it runs.
    found*, scripts*: seq[Found]

  Element = tuple[name: string, is_kept, is_foreign: bool]
    ## Define element that stands open around place in markup.
    ##   It tells whether it holds data, and whether it stands in SVG or MathML.

  Tag = object  ## Define one tag of markup.
    name: string
    attributes: seq[tuple[at: int, name, value: string]]
    is_closing, is_whole: bool  ## Tell whether it closes element, or opens and closes it at once.
    last: int  ## Hold index of its last character.

const  #  Name where markup puts words in front of reader, and how its elements end.
  VALUE* = '\0'  ## Stand for value that code or build puts in text; no text of page holds it.

  ATTRIBUTES_SHOWN* = [
    "abbr", "alt", "aria-braillelabel", "aria-brailleroledescription", "aria-colindextext",
    "aria-description", "aria-label", "aria-placeholder", "aria-roledescription",
    "aria-rowindextext", "aria-valuetext", "download", "label", "placeholder", "title",
  ]
    ## List attributes that reader or screen reader meets on any element (HTML 3.2.6.2, ARIA 6.4).
    ##   HTML ties most of them to elements that know them, and here they count on each one.
    ##     So element that script defines counts too, and no other element gives them meaning.
    ##   Left out: `style`, whose `content` shows nothing on element itself.

  NAMES_META = [
    "application-name", "apple-mobile-web-app-title", "description", "keywords", "og:description",
    "og:image:alt", "og:site_name", "og:title", "twitter:description", "twitter:image:alt",
    "twitter:title",
  ]
    ## List names whose `content` reader meets, in search or in window of system (HTML 3.2.6.2).

  ELEMENTS_EMPTY = [
    "area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source",
    "track", "wbr",
  ]
    ## List elements that hold nothing, so no tag closes them (HTML 13.1.2).

  ELEMENTS_BLOCK = [
    "address", "article", "aside", "blockquote", "details", "dialog", "div", "dl", "fieldset",
    "figcaption", "figure", "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6", "header",
    "hgroup", "hr", "main", "menu", "nav", "ol", "p", "pre", "search", "section", "table", "ul",
  ]
    ## List elements that end paragraph (HTML 13.1.2.4).

  ELEMENTS_LOOSE = {
    "caption": @["colgroup", "tbody", "tfoot", "thead", "tr"],
    "colgroup": @["tbody", "tfoot", "thead", "tr"], "dd": @["dd", "dt"], "dt": @["dd", "dt"],
    "li": @["li"], "optgroup": @["hr", "optgroup"], "option": @["hr", "optgroup", "option"],
    "p": @ELEMENTS_BLOCK, "rp": @["rp", "rt"], "rt": @["rp", "rt"], "tbody": @["tbody", "tfoot"],
    "td": @["td", "th"], "tfoot": @[], "th": @["td", "th"], "thead": @["tbody", "tfoot"],
    "tr": @["tr"],
  }
    ## List elements whose closing tag author may leave out, each with elements that then end it
    ##     (HTML 13.1.2.4).



#[ Shown Words ]#

func findOrEnd*(text, mark: string; at: int): int =
  ## Find where mark next stands, or end of text where it stands nowhere.
  let found = text.find(mark, at)
  if found < 0: text.len else: found


func readable(text: string): string =
  ## Give text as reader sees it: token and value as `VALUE`, and each reference as its character.
  ##   Token is name in capitals between two `@`, with key after colon or none.
  var i = 0
  while i < text.len:
    if text[i] == '@':
      var last = i + 1
      while last < text.len and text[last] in {'A'..'Z', '_'}: inc last
      if last > i + 1 and last < text.len and text[last] == ':':
        while last < text.len and text[last] notin {'@'} + Whitespace: inc last
      if last > i + 1 and last < text.len and text[last] == '@':
        result.add VALUE
        i = last + 1
        continue
    let closed = text.endReference(i)
    if closed > i: result.add text[i..closed].toShown
    else: result.add text[i]
    i = closed + 1

func isShown*(text: string): bool = text.readable.isWords
  ## Tell whether text puts word in front of reader.

func told*(text: string): string = text.replace($VALUE, "…").splitWhitespace.join(" ")
  ## Give text as finding tells it, on one line.


func opening*(text: string): int =
  ## Find where first word or sign of text stands, behind blanks and values.
  while result < text.high and text[result] in Whitespace + {VALUE}: inc result


func isSentence*(text: string): bool =
  ## Tell whether text reads as sentence: words from capital letter to mark that ends one.
  ##   Value can open one, since code can put name there.
  let sentence = text.strip
  sentence.isShown and ' ' in sentence and
      (sentence[0] == VALUE or sentence.runeAt(0).isUpper) and
      (sentence[^1] in {'.', '!', '?'} or sentence.endsWith("…"))


func isTag(text: string, at: int): bool =
  ## Tell whether tag or comment of markup opens at index, rather than sign of comparison.
  let next = at + 1 + ord(at < text.high and text[at+1] == '/')
  text[at] == '<' and next < text.len and
      (text[next] in Letters or (text[next] in {'!', '?'} and next == at + 1))


func isMarkup*(text: string, is_closing: bool): bool =
  ## Tell whether text holds tag, or tag that closes element.
  for i in 0..text.high:
    if text.isTag(i) and (not is_closing or text[i+1] == '/'): return true
  false


func isInsideTag*(text: string): bool =
  ## Tell whether text opens inside tag that code wrote before it, as `" title="Close it">`.
  for i in 0..text.high:
    if text.isTag(i): return false
    if text[i] == '>': return text[0] in {'"', '\''}
    if i > 0 and text[i] == '=' and i < text.high and text[i+1] in {'"', '\''} and
        text[i-1] in Letters: return not text.isSentence
  false



#[ Tags ]#

func readTag(text: string, at: int): Tag =
  ## Read tag that opens at index, to its last character or to end of text (HTML 13.2.5).
  ##   Of two attributes with one name, first one counts.
  var i = at + 1
  if text[i] == '/':
    result.is_closing = true
    inc i
  while i < text.len and text[i] notin Whitespace + {'/', '>'}:
    result.name.add text[i].toLowerAscii
    inc i
  while i < text.len and text[i] != '>':
    if text[i] in Whitespace + {'/'}:
      result.is_whole = text[i] == '/'
      inc i
      continue

    # Read name of attribute, and value where one stands behind `=`.
    result.is_whole = false
    var (named, value) = ("", "")
    while i < text.len and (text[i] notin Whitespace + {'/', '=', '>'} or named.len == 0):
      named.add text[i].toLowerAscii
      inc i
    var after = i
    while after < text.len and text[after] in Whitespace: inc after
    var opened = i
    if after < text.len and text[after] == '=':
      i = after + 1
      while i < text.len and text[i] in Whitespace: inc i
      let quote = if i < text.len and text[i] in {'"', '\''}: text[i] else: ' '
      if quote != ' ': inc i
      opened = i
      while i < text.len and
          (if quote == ' ': text[i] notin Whitespace + {'>'} else: text[i] != quote):
        value.add text[i]
        inc i
      if quote != ' ': inc i
    if not result.attributes.anyIt(it.name == named): result.attributes.add (opened, named, value)
  result.last = min(i, text.high)


func attribute(tag: Tag, name: string): string =
  ## Read value of attribute, empty where tag lacks it.
  for (_, named, value) in tag.attributes:
    if named == name: return value


func wordsTag(tag: Tag): seq[Found] =
  ## List words that attributes of tag put in front of reader.
  ##   Button of form wears its `value`, where any other field holds data in it.
  let
    is_button = tag.name == "input" and
        tag.attribute("type").toLowerAscii in ["button", "reset", "submit"]
    is_meta = tag.name == "meta" and (
      tag.attribute("name").toLowerAscii in NAMES_META or
      tag.attribute("property").toLowerAscii in NAMES_META
    )
  for (at, name, value) in tag.attributes:
    let is_read = name in ATTRIBUTES_SHOWN or (name == "value" and is_button) or
        (name == "content" and is_meta)
    if is_read and value.isShown: result.add (at, value.told)


func isKept(tag: Tag, is_kept_around: bool): bool =
  ## Tell whether element holds no shown word, by its own mark or by that of element around it.
  for (_, name, value) in tag.attributes:
    if name != "translate": continue
    if cmpIgnoreCase(value, "no") == 0: return true
    if value.len == 0 or cmpIgnoreCase(value, "yes") == 0: return false
  is_kept_around


func wordsStyle(style: string, start: int): seq[Found] =
  ## List words that style sheet adds before or after element, through `content`.
  ##   Cost: words that property of project's own holds, which `content` takes by `var`, pass.
  const property = "content"
  var
    plain = style
    at = plain.find("/*")

  # Blank comments, then look for property in small letters, since style sheet takes both cases.
  while at >= 0:
    let last = min(plain.findOrEnd("*/", at + 2) + 1, plain.high)
    for i in at..last:
      if plain[i] != '\n': plain[i] = ' '
    at = plain.find("/*", last)

  # Read each string of value, and pass those of address.
  let lowered = plain.toLowerAscii
  at = lowered.find(property)
  while at >= 0:
    var i = at + property.len
    while i < plain.len and plain[i] in Whitespace: inc i
    if (at == 0 or plain[at-1] notin Letters + Digits + {'-', '_'}) and i < plain.len and
        plain[i] == ':':
      while i < plain.len and plain[i] notin {';', '}'}:
        if plain.continuesWith("url(", i): i = plain.findOrEnd(")", i)
        elif plain[i] in {'"', '\''}:
          let
            quote = plain[i]
            opened = i
          var text = ""
          inc i
          while i < plain.len and plain[i] != quote:
            if plain[i] == '\\':
              if i == plain.high: break
              var digits = 0
              while digits < 6 and i + 1 + digits < plain.len and
                  plain[i+1+digits] in HexDigits: inc digits
              if digits > 0: text.add toShown("&#x" & plain[i+1..i+digits] & ";")
              else: text.add plain[i+1]
              i += max(digits, 1)
              if digits > 0 and i < plain.high and plain[i+1] == ' ': inc i
            else: text.add plain[i]
            inc i
          if text.isShown: result.add (start + opened, text.told)
        inc i
    at = lowered.find(property, at + property.len)


func endLoose(open: var seq[Element], name: string) =
  ## End elements whose closing tag author left out, where element of name opens.
  ##   Cost: element for style of text that is left open too, as `<p><b>`, keeps paragraph open.
  for depth in countdown(open.high, 0):
    var is_loose = false
    for (ended, followers) in ELEMENTS_LOOSE:
      if ended != open[depth].name: continue
      if name in followers:
        open.setLen depth
        return
      is_loose = true
    if not is_loose: return



#[ Pages ]#

func readPage*(source: string): Page =
  ## List words that markup writes itself: in text, in attributes and in style sheets.
  ##   Give its scripts too, and what its attributes run on events.
  ##   Element and its attributes pass where it is not translated, i.e. where it or nearest one
  ##       around it that says so carries `translate="no"` (HTML 3.2.6.2).
  ##   Fragment that ends inside tag is read to its end, since code can join rest to it.
  var
    open: seq[Element]  # Elements that stand open here, outermost first.
    i = 0
  while i < source.len:
    let is_kept = open.len > 0 and open[^1].is_kept
    if not source.isTag(i):
      var last = i
      while last < source.high and not source.isTag(last + 1): inc last
      let text = source[i..last]
      if not is_kept and text.isShown:
        result.found.add (i + text.opening, text.told)
      i = last + 1
      continue
    if source.continuesWith("<!--", i):
      i = source.findOrEnd("-->", i + 2) + 3
      continue
    if source[i+1] in {'!', '?'}:
      i = source.findOrEnd(">", i) + 1
      continue

    # Close element, with each one that stands open inside it.
    let tag = source.readTag(i)
    i = tag.last + 1
    if tag.is_closing:
      for depth in countdown(open.high, 0):
        if open[depth].name != tag.name: continue
        open.setLen depth
        break
      continue

    # Open element, and read its attributes.
    open.endLoose tag.name
    let
      is_kept_around = open.len > 0 and open[^1].is_kept
      is_kept_here = tag.isKept(is_kept_around)
      is_foreign = tag.name in ["math", "svg"] or (open.len > 0 and open[^1].is_foreign)
    if not is_kept_here: result.found.add tag.wordsTag
    for (at, name, value) in tag.attributes:
      if name.startsWith("on"): result.scripts.add (at, value)  # Event runs it (HTML 8.1.8).
    if tag.name notin ELEMENTS_EMPTY and not (tag.is_whole and is_foreign):
      open.add (tag.name, is_kept_here, is_foreign)

    # Read what holds no element: style sheet, script, and text of title or of field.
    if tag.name notin ["script", "style", "textarea", "title"] or (tag.is_whole and is_foreign):
      continue
    var last = i
    while last < source.len and not (
      source[last] == '<' and
      cmpIgnoreCase(source.substr(last + 1, last + 1 + tag.name.len), "/" & tag.name) == 0
    ): inc last
    let held = source[i..<last]
    case tag.name
    of "style":
      if not is_kept_here: result.found.add held.wordsStyle(i)
    of "script":
      let kind = tag.attribute("type").toLowerAscii  # Any other type is data (HTML 4.12.1).
      if kind in ["", "module"] or "javascript" in kind or "ecmascript" in kind:
        result.scripts.add (i, held)
    elif not is_kept_here and held.isShown: result.found.add (i + held.opening, held.told)
    i = last
