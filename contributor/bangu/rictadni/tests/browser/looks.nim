## Look at each text page shows: none stands outside table of words, and no box cuts one.
##   Suite of page looks after each of its tests, and wherever test opens panel or card.
##
##   |-------------|---------------------------------------------------------------------------|
##   | Look        | What it finds                                                             |
##   |-------------|---------------------------------------------------------------------------|
##   | stray words | text in no bracket, on page whose messages come in brackets; it reads     |
##   |             | hidden text too, text that style generates, and each attribute that       |
##   |             | shows or speaks words                                                     |
##   | cut words   | text drawn outside its box, i.e. elements that draw border or ground, or  |
##   |             | that hide or scroll what leaves them, and outside window                  |
##   | spilt words | text that overflows element of fixed height, so it covers its neighbour   |
##   |-------------|---------------------------------------------------------------------------|
##   Text that is no message carries mark: `translate="no"`, or `data-report` (`words.nim`).
##   Look reads geometry of each line of text, since box that cuts words still holds them.
##   Data may scroll sideways; message never.
##     Cost: text that style generates has no geometry here, so page shows none.
##   Cost: look sees page as test leaves it, so message that no test reaches passes unread.

{.experimental: "strictFuncs".}

import std/[jsffi, sequtils, strutils]

import ../../app/words
import ./report


type Rect = tuple[left, top, right, bottom: float]  ## Define sides of box, in px of window.

const  #  Fix marks of data, attributes read, and tolerance.
  DATA = "[translate=\"no\"], [data-report], textarea, pre[hidden], script, style, title"
    ## Hold selector of each element whose text is no message.
    ##   Title of page is path of names, and carries no mark, since koch reads `<title>` alone.
  ATTRIBUTES_READ = [
    "alt", "aria-description", "aria-label", "aria-placeholder", "aria-roledescription",
    "aria-valuetext", "label", "placeholder", "title",
  ]
    ## Hold each attribute that shows words, or that screen reader speaks.
  TOLERANCE = 1.0  ## Bound px that text may leave its box by, since browser rounds each.
  TOLERANCE_SPILT = 3
    ## Bound px that text may overflow its element by, since glyph can be taller than its line.
  NODES_TEXT = 4  ## Hold `NodeFilter.SHOW_TEXT` of browser.

let  #  Name globals of browser look reaches.
  WINDOW {.nodecl, importc: "window".}: JsObject  ## Hold window of page.
  DOCUMENT {.nodecl, importc: "document".}: JsObject  ## Hold document of page.

proc toArray(iterable: JsObject): JsObject {.importjs: "Array.from(#)".}
  ## Copy iterable of browser into array.

proc isDrawn(element: JsObject): bool {.importjs:
    "#.checkVisibility({opacityProperty: true, visibilityProperty: true})".}
  ## Test browser draws element.


proc attribute(element: JsObject, name: string): string =
  ## Read attribute of element; empty where it has none.
  let value = element.getAttribute(cstring(name))
  if value.isNull: "" else: $value.to(cstring)


proc isWithin(element: JsObject, selector: string): bool =
  ## Test element or one around it matches selector.
  not element.closest(cstring(selector)).isNull


proc rect(value: JsObject): Rect =
  ## Read sides of rectangle of browser.
  (value.left.to(float), value.top.to(float), value.right.to(float), value.bottom.to(float))


proc nodesText(root: JsObject): seq[JsObject] =
  ## List each node of text under root that holds more than space.
  let walker = DOCUMENT.createTreeWalker(root, NODES_TEXT)
  while not walker.nextNode().isNull:
    if ($walker.currentNode.data.to(cstring)).strip.len > 0: result.add walker.currentNode


func isBracketed(text: string): bool =
  ## Test text is empty, or stands in brackets whole, as each message of stretched page does.
  text.len == 0 or (text.startsWith("[") and text.endsWith("]"))


proc generated(element: JsObject, part: string): string =
  ## Read text that style generates before or after element; empty where it generates none.
  ##   Browser gives it in quotes, and gives word such as `none` elsewhere.
  let content = $WINDOW.getComputedStyle(element, cstring(part)).content.to(cstring)
  if content.len > 2 and content.startsWith("\""): content[1 .. ^2].strip else: ""


proc strays(page: JsObject): seq[string] =
  ## List each text in no bracket: text of node, then each attribute and text of style.
  var depth = 0
  for node in page.nodesText:
    if node.parentElement.isWithin(DATA): continue
    let text = $node.data.to(cstring)
    var is_stray = false
    for c in text:
      if c == '[': inc depth
      elif c == ']': dec depth
      elif depth == 0 and c notin Whitespace: is_stray = true
    if is_stray: result.add text.strip
  for element in page.querySelectorAll(cstring("*")).toArray.to(seq[JsObject]):
    for name in ATTRIBUTES_READ:
      let text = element.attribute(name).strip
      if not text.isBracketed: result.add name & "=" & text
    for part in ["::before", "::after"]:
      let text = element.generated(part)
      if not text.isBracketed: result.add part & "=" & text


proc isBox(style: JsObject): bool =
  ## Test element of style draws box, or hides or scrolls what leaves it.
  let ground = $style.backgroundColor.to(cstring)
  $style.overflowX.to(cstring) != "visible" or $style.overflowY.to(cstring) != "visible" or
      $style.borderLeftWidth.to(cstring) != "0px" or ground != "rgba(0, 0, 0, 0)"


proc isLeaving(line: Rect; element: JsObject; is_data: bool): bool =
  ## Test line of text leaves box around element, up to page, or leaves window.
  var
    (is_across, is_down) = (true, true)  # Side that box scrolls is held by no box around it.
    around = element
  while not around.isNull:
    let style = WINDOW.getComputedStyle(around)
    if style.isBox:
      let
        box = around.getBoundingClientRect().rect
        is_scrolling_across = is_data and $style.overflowX.to(cstring) in ["auto", "scroll"]
      if $style.overflowY.to(cstring) in ["auto", "scroll"]: is_down = false
      if is_scrolling_across: is_across = false
      if is_across and (line.left < box.left - TOLERANCE or line.right > box.right + TOLERANCE):
        return true
      if is_down and (line.top < box.top - TOLERANCE or line.bottom > box.bottom + TOLERANCE):
        return true
    if around.isWithin(".page") and around.parentElement.closest(cstring(".page")).isNull: break
    around = around.parentElement
  let width = DOCUMENT.documentElement.clientWidth.to(float)
  is_across and (line.left < -TOLERANCE or line.right > width + TOLERANCE)


proc cuts(page: JsObject): seq[string] =
  ## List each text drawn outside its box; hidden text of screen reader draws none.
  for node in page.nodesText:
    let element = node.parentElement
    if not element.isDrawn or element.isWithin(".hidden-text"): continue
    let range = DOCUMENT.createRange()
    discard range.selectNodeContents(node)
    let lines = range.getClientRects().toArray.to(seq[JsObject])
    if lines.anyIt(it.rect.isLeaving(element, element.isWithin(DATA))):
      result.add ($node.data.to(cstring)).strip


proc spills(page: JsObject): seq[string] =
  ## List text of each element drawn whose content is higher than element, and which shows it.
  for element in page.querySelectorAll(cstring("*")).toArray.to(seq[JsObject]):
    let (height, height_content) = (element.clientHeight.to(int), element.scrollHeight.to(int))
    if height == 0 or height_content <= height + TOLERANCE_SPILT: continue
    if not element.isDrawn or element.isWithin(".hidden-text"): continue
    if $WINDOW.getComputedStyle(element).overflowY.to(cstring) == "visible":
      result.add ($element.textContent.to(cstring)).strip


proc look*(place: string) =
  ## Look at page as it stands, and report each stray, cut and spilt text, with place of test.
  ##   Sidebar that slides in comes to rest first, since its words start outside window.
  let page = DOCUMENT.querySelector(cstring(".page"))
  for sliding in page.querySelector(cstring(".side")).getAnimations().toArray.to(seq[JsObject]):
    discard sliding.finish()
  for text in page.cuts:
    expectThat false, "box holds its words, " & place & "; got `" & text & "` outside"
  for text in page.spills:
    expectThat false, "element grows with its words, " & place & "; got `" & text & "`"
  when IS_STRETCHED:
    for text in DOCUMENT.body.strays:
      expectThat false, "table of words holds each text, " & place & "; got `" & text & "`"
