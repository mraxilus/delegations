## Spell suggestions and entities in NIF, and read them back: one form for tools and page.
##   Lojban projects share their trees in NIF, whose reader `ricysoho` exports.
##   So program that reads tree reads tags too, and page reads both, compiled to JavaScript.
##   NIF is text, so person reads index file too, as Architect ruled in #1673D2.
##     Cost: NIF escapes apostrophe and bracket, so `Alice's` reads `Alice\27s` in file.
##     Rejected: Protocol Buffers, whose Nim library compiles to no JavaScript.
##       Page would need `protobufjs`, and second reader beside this one.
##     Cost: no schema checks field, so laws of `test_nif.nim` and `test_index.nim` hold shape
##         (CONTRIBUTOR.md, Data).
##
##   |--------------------------------------------|----------------------------------------------|
##   | NIF                                        | Meaning                                      |
##   |--------------------------------------------|----------------------------------------------|
##   | `(stidi "cukta" "book" 80)`                | suggestion: gismu, its gloss, its confidence |
##   | `(stidi "cukta" "book")`                   | suggestion whose confidence model gave not   |
##   | `(dacti "notes/plan.md" (tcita "notci"))`  | entity: its name, then each tag              |
##   | `(tcita "cukta" 80)`                       | tag as tanru, and confidence it came with    |
##   | `(tcita "datni+vreji")`                    | tag with no confidence, as one person typed  |
##   |--------------------------------------------|----------------------------------------------|
##
##   Tag of node is one gismu, as parser and `tsicrepu` name node that CLL gives no name.
##     `stidi` suggests, `dacti` is thing that carries tags, and `tcita` is label.
##   Each confidence is whole percent, as `tsicrepu` writes each chance.
##   Header names format and its version, after version directive every NIF opens with.
##     Text of suggestions and index file open so alike, and node tells which one text is.
##   Reader refuses whole text at first bad node, naming its number or text at fault.
##     Writer that kept part would lose rest in silence.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ricysoho

import ./[index, suggestions, tags]


type  #  Define outcomes of reading NIF.
  SuggestionsRead* = object  ## Define outcome of reading suggestions as NIF.
    case is_read*: bool
    of true:
      suggestions*: seq[Suggestion]  ## Hold each suggestion, in order.
    of false:
      problem*: string  ## Tell what is wrong, with place of it where reader names one.

  NodesRead = object  ## Define outcome of reading header of this form, and nodes after it.
    case is_read: bool
    of true:
      nodes: seq[NodeNif]  ## Hold each node after header, in order.
    of false:
      problem: string  ## Tell what is wrong, with place of it where parser names one.

const  #  Fix header and tag of form.
  LANGUAGE = "rictadni-1"  ## Hold name and version of format, which directive `.lang` gives.
  HEADER_NIF* = VERSION & "\n(.lang \"" & LANGUAGE & "\")\n"
    ## Hold lines every text of this form opens with, index file among them.
  TAG_SUGGESTION = "stidi"  ## Hold tag of node of one suggestion.
  TAG_ENTITY = "dacti"  ## Hold tag of node of one entity.
  TAG_KEPT = "tcita"  ## Hold tag of node of one tag entity keeps.
  CONTROLS_LITERAL = {'(', ')', '[', ']', '{', '}', '~', '\'', '"', '\\', '@'}
    ## Hold characters no literal of NIF holds as they are, i.e. control characters of NIF but `#`
    ##   and `:`; copy of what `escaped` of `ricysoho/nif.nim` escapes, which it exports not.


func toLiteral(text: string): string =
  ## Spell text as literal of NIF: each byte it cannot hold as `\` and two capital hex digits.
  ##   Bytes from 128 stay, so UTF-8 stays readable.
  result = "\""
  for c in text:
    if ord(c) < ord(' ') or ord(c) == 127 or c in CONTROLS_LITERAL: result.add "\\" & c.ord.toHex(2)
    else: result.add c
  result.add '"'


func toPercent(confidence: Option[int]): string =
  ## Spell confidence as last child of its node, space before it; empty where there is none.
  if confidence.isSome: " " & $confidence.get else: ""


func isPercent(node: NodeNif): bool =
  ## Test node is confidence, i.e. whole percent of `CONFIDENCES_READ`.
  node.kind == KindNif.Number and node.number in CONFIDENCES_READ


func readNodes(text: string): NodesRead =
  ## Read text as NIF of this form: header, then each node after it.
  ##   Text that is no NIF gives reason of `readModule`, which names place in most cases.
  ##     Whole number past `int` names none, since `parseInt` raises there.
  let nodes =
    try: text.readModule
    except ValueError as error: return NodesRead(is_read: false, problem:
        "Text should read as NIF; reader says `" & error.msg & "`.")
  if nodes.len < 2 or nodes[1].text != ".lang" or nodes[1].children.len != 1 or
      nodes[1].children[0].text != LANGUAGE:
    let found = if nodes.len > 1 and nodes[1].children.len > 0: nodes[1].children[0].text else: ""
    return NodesRead(is_read: false, problem: "NIF should name its form as `" & LANGUAGE &
        "` in `.lang`; got `" & found.toPrintable(RUNES_SHOWN) & "`.")
  NodesRead(is_read: true, nodes: nodes[2..^1])  # past two nodes of header



#[ Suggestions ]#

func toNif*(suggestions: openArray[Suggestion]): string =
  ## Spell suggestions as one text of NIF, one to line, in order.
  result = HEADER_NIF
  for suggestion in suggestions:
    result.add "(" & TAG_SUGGESTION & " " & ($suggestion.gismu).toLiteral & " " &
        suggestion.gloss.toLiteral & suggestion.confidence.toPercent & ")\n"


func toSuggestion(node: NodeNif): Option[Suggestion] =
  ## Read node as suggestion; `none` where it is none, or its gismu or confidence breaks its rule.
  let parts = node.children
  if node.kind != KindNif.Compound or node.text != TAG_SUGGESTION or parts.len notin 2..3 or
      not parts[0..1].allIt(it.kind == KindNif.Literal): return
  let gismu = parts[0].text.word
  if gismu.isNone or gismu.get.kind != Kind.Gismu: return
  if parts.len == 2: return some(Suggestion(gismu: gismu.get, gloss: parts[1].text))
  if not parts[2].isPercent: return
  some(Suggestion(gismu: gismu.get, gloss: parts[1].text, confidence: some(parts[2].number)))


func readSuggestions*(text: string): SuggestionsRead =
  ## Read NIF as suggestions, in order; refuse whole text at first node that is none.
  let read = text.readNodes
  if not read.is_read: return SuggestionsRead(is_read: false, problem: read.problem)
  result = SuggestionsRead(is_read: true)
  for k, node in read.nodes:
    let suggestion = node.toSuggestion
    if suggestion.isNone:
      return SuggestionsRead(is_read: false, problem: "Node should be `(" & TAG_SUGGESTION &
          " gismu gloss percent)`, percent in 1..99 where given; got node `" & $(k + 1) & "`.")
    result.suggestions.add suggestion.get



#[ Entities ]#

func toNif*(entities: openArray[Entity]): string =
  ## Spell entities as one text of NIF, one to line, in order; each tag as tanru.
  result = HEADER_NIF
  for entity in entities:
    result.add "(" & TAG_ENTITY & " " & entity.name.toLiteral
    for kept in entity.kept:
      result.add " (" & TAG_KEPT & " " & kept.tag.toTanru.toLiteral & kept.confidence.toPercent &
          ")"
    result.add ")\n"


func toNif*(index: Index): string = index.entities.toNif
  ## Spell index as text of its file.


func isEntity(node: NodeNif): bool =
  ## Test node has shape of entity: name, then nodes of tag, each with percent or none.
  if node.kind != KindNif.Compound or node.text != TAG_ENTITY or node.children.len == 0 or
      node.children[0].kind != KindNif.Literal: return false
  for child in node.children[1..^1]:
    if child.kind != KindNif.Compound or child.text != TAG_KEPT or
        child.children.len notin 1..2 or child.children[0].kind != KindNif.Literal: return false
    if child.children.len == 2 and not child.children[1].isPercent: return false
  true


func readIndexNif(text: string): Loaded =
  ## Read NIF as index; refuse whole text at first node that is no entity, or is out of order.
  func refuse(problem, offending: string): Loaded =
    ## Build outcome of text refused, naming what is at fault.
    Loaded(is_loaded: false, problem: problem & "; got `" & offending.toPrintable(RUNES_SHOWN) &
        "`.")

  let read = text.readNodes
  if not read.is_read: return Loaded(is_loaded: false, problem: read.problem)
  var index: Index
  for k, node in read.nodes:
    if not node.isEntity:
      return Loaded(is_loaded: false, problem: "Node should be `(" & TAG_ENTITY & " name (" &
          TAG_KEPT & " tanru percent))`, percent in 1..99 where given; got node `" & $(k + 1) &
          "`.")
    let name = node.children[0].text
    if not name.isNameValid: return refuse("Name should hold text, and no tab or line break", name)
    if index.entities.len > 0 and index.entities[^1].name >= name:
      return refuse("Names should be distinct and sorted", name)
    if node.children.len == 1: return refuse("Entity should hold at least one tag", name)
    var kept: seq[TagKept]
    for child in node.children[1..^1]:
      let tag = child.children[0].text.readTanru
      if tag.isNone:
        return refuse("Tag should be gismu of list joined by `+`", child.children[0].text)
      let confidence = if child.children.len == 2: some(child.children[1].number) else: none(int)
      kept.add TagKept(tag: tag.get, confidence: confidence)
    index.addTagsKept(name, kept)
  Loaded(is_loaded: true, index: index)


func readIndex*(text: string): Loaded =
  ## Read text of index file: NIF, or form before it, which its first line tells.
  let line = text.split({'\r', '\n'}, maxsplit = 1)[0]  # first alone, so no line is copied
  if line in HEADERS_INDEX_TAB: text.readIndexTab
  elif text.startsWith(VERSION): text.readIndexNif
  else: Loaded(is_loaded: false, line: some(1), problem: "Index should open with `" & VERSION &
      "`, or with `" & HEADERS_INDEX_TAB[0] & "` as before NIF; got `" & line & "`.")
