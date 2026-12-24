## Look at each text page shows: none stands outside table of words, and no box cuts one.
##   Suite of page looks after each of its tests, and wherever test opens panel or card.
##
##   |-------------|---------------------------------------------------------------------------|
##   | Look        | What it finds                                                             |
##   |-------------|---------------------------------------------------------------------------|
##   | stray words | text in no bracket, on page whose messages come in brackets; it reads     |
##   |             | hidden text too, and each attribute that shows or speaks words            |
##   | cut words   | text drawn outside its box, i.e. nearest elements that draw border or     |
##   |             | ground, or that hide or scroll what leaves them, and outside window       |
##   |-------------|---------------------------------------------------------------------------|
##   Text that is no message carries mark: `translate="no"`, or `data-report` (`words.nim`).
##   Look reads geometry of each line of text, since box that cuts words still holds them.
##   Data may scroll sideways, as command does; message never.
##     Cost: text that generated content draws has no geometry here.
##     So command that is empty is held by its own width alone.

{.experimental: "strictFuncs".}

import std/[jsffi, sequtils, strutils]

import ../../app/words
import ./report


type Rect = tuple[left, top, right, bottom: float]  ## Define sides of box, in px of window.

const  #  Fix marks of data, attributes read, and tolerance.
  DATA = "[translate=\"no\"], [data-report], textarea, pre[hidden]"
    ## Hold selector of each element whose text is no message.
  ATTRIBUTES_READ = ["alt", "aria-label", "data-blank", "placeholder", "title"]
    ## Hold each attribute that shows words, or that screen reader speaks.
  TOLERANCE = 1.0  ## Bound px that text may leave its box by, since browser rounds each.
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


proc strays(page: JsObject): seq[string] =
  ## List each text in no bracket: text of node, then each attribute.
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
      if text.len > 0 and not (text.startsWith("[") and text.endsWith("]")):
        result.add name & "=" & text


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
  let command = DOCUMENT.getElementById(cstring("command"))
  if command.childNodes.length.to(int) == 0 and
      command.scrollWidth.to(int) > command.clientWidth.to(int):
    result.add command.attribute("data-blank")


proc look*(place: string) =
  ## Look at page as it stands, and report each stray and each cut text, with place of test.
  let page = DOCUMENT.querySelector(cstring(".page"))
  for text in page.cuts:
    expectThat false, "box holds its words, " & place & "; got `" & text & "` outside"
  when IS_STRETCHED:
    var texts = page.strays
    let title = $DOCUMENT.title.to(cstring)
    if not title.startsWith("["): texts.add "title=" & title
    for text in texts:
      expectThat false, "table of words holds each text, " & place & "; got `" & text & "`"
