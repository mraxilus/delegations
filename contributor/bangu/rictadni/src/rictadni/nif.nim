## Spell suggestions and resources in NIF, and read them back: one form for tools and page.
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
##   | `(dacti "notes/plan.md" (tcita "notci"))`  | resource: its name, then each tag            |
##   | `(tcita "cukta" "book" 80)`                | tag as tanru, then gloss and confidence of   |
##   |                                            |   suggestion it came from, as `stidi` has    |
##   |                                            |   them                                       |
##   | `(tcita "cukta" "book")`                   | tag whose confidence model gave not          |
##   | `(tcita "cukta" 80)`                       | tag of file written before it kept glosses   |
##   | `(tcita "datni+vreji")`                    | tag alone, as one person typed               |
##   |--------------------------------------------|----------------------------------------------|
##
##   Gloss that is empty is left out, and reader refuses empty one, so each tag has one spelling.
##     Cost: build from before glosses refuses file that holds one, and leaves it as it is.
##       Header names same version still, since each file written before reads as it did.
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
      module: ModuleNif  ## Hold text, and each node of it in one list.
      places: seq[int]  ## Hold place of each outer node after header in that list, in order.
    of false:
      problem: string  ## Tell what is wrong, with place of it where parser names one.

const  #  Fix header and tag of form.
  LANGUAGE = "rictadni-1"  ## Hold name and version of format, which directive `.lang` gives.
  HEADER_NIF* = VERSION & "\n(.lang \"" & LANGUAGE & "\")\n"
    ## Hold lines every text of this form opens with, index file among them.
  TAG_SUGGESTION = "stidi"  ## Hold tag of node of one suggestion.
  TAG_RESOURCE = "dacti"  ## Hold tag of node of one resource.
  TAG_KEPT = "tcita"  ## Hold tag of node of one tag resource keeps.
  FORM_RESOURCE = "(" & TAG_RESOURCE & " name (" & TAG_KEPT & " tanru gloss percent))"
    ## Hold form of node of resource, which refusal names.


func toPercent(confidence: Option[int]): string =
  ## Spell confidence as last child of its node, space before it; empty where there is none.
  if confidence.isSome: " " & $confidence.get else: ""


func isLiteral(module: ModuleNif, k: int): bool = module.nodes[k].kind == KindNif.Literal
  ## Test node at place is text in quote marks.


func isPercent(module: ModuleNif, k: int): bool =
  ## Test node at place is confidence, i.e. whole percent of `CONFIDENCES_READ`.
  module.nodes[k].kind == KindNif.Number and module.nodes[k].number in CONFIDENCES_READ


func readNodes(text: string): NodesRead =
  ## Read text as NIF of this form: header, then place of each node after it.
  ##   Text that is no NIF gives reason of `readModule`, which names place in most cases.
  ##     Whole number past `int` names none, since `parseInt` raises there.
  result = NodesRead(is_read: true)
  try: result.module = text.readModule  # JS copies nodes once here, and `let` would once more.
  except ValueError as error: return NodesRead(is_read: false, problem:
      "Text should read as NIF; reader says `" & error.msg & "`.")
  let
    places = result.module.roots
    parts = if places.len > 1: result.module.children(places[1]) else: @[]
  if parts.len != 1 or not result.module.isNamed(places[1], ".lang") or
      not result.module.isNamed(parts[0], LANGUAGE):
    let found = if parts.len > 0: result.module.text(parts[0]) else: ""
    return NodesRead(is_read: false, problem: "NIF should name its form as `" & LANGUAGE &
        "` in `.lang`; got `" & found.toPrintable(RUNES_SHOWN) & "`.")
  result.places = places[2..^1]  # Past two nodes of header.



#[ Suggestions ]#

func toNif*(suggestions: openArray[Suggestion]): string =
  ## Spell suggestions as one text of NIF, one to line, in order.
  result = HEADER_NIF
  for suggestion in suggestions:
    result.add "(" & TAG_SUGGESTION & " " & ($suggestion.gismu).toLiteral & " " &
        suggestion.gloss.toLiteral & suggestion.confidence.toPercent & ")\n"


func toSuggestion(module: ModuleNif, k: int): Option[Suggestion] =
  ## Read node at place as suggestion; `none` where it is none, or its gismu or confidence breaks
  ##     its rule.
  let parts = module.children(k)  # Only compound has any, so count tells its kind too.
  if not module.isNamed(k, TAG_SUGGESTION) or parts.len notin 2..3 or
      not parts[0..1].allIt(module.isLiteral(it)): return
  let
    gismu = module.text(parts[0]).word
    gloss = module.text(parts[1])
  if gismu.isNone or gismu.get.kind != Kind.Gismu: return
  if parts.len == 2: return some(Suggestion(gismu: gismu.get, gloss: gloss))
  if not module.isPercent(parts[2]): return
  some(Suggestion(gismu: gismu.get, gloss: gloss, confidence: some(module.nodes[parts[2]].number)))


func readSuggestions*(text: string): SuggestionsRead =
  ## Read NIF as suggestions, in order; refuse whole text at first node that is none.
  let read = text.readNodes
  if not read.is_read: return SuggestionsRead(is_read: false, problem: read.problem)
  result = SuggestionsRead(is_read: true)
  for k, place in read.places:
    let suggestion = read.module.toSuggestion(place)
    if suggestion.isNone:
      return SuggestionsRead(is_read: false, problem: "Node should be `(" & TAG_SUGGESTION &
          " gismu gloss percent)`, percent in 1..99 where given; got node `" & $(k + 1) & "`.")
    result.suggestions.add suggestion.get



#[ Resources ]#

func toNif*(resources: openArray[Resource]): string =
  ## Spell resources as one text of NIF, one to line, in order; each tag as tanru.
  result = HEADER_NIF
  for resource in resources:
    result.add "(" & TAG_RESOURCE & " " & resource.name.toLiteral
    for kept in resource.kept:
      result.add " (" & TAG_KEPT & " " & kept.tag.toTanru.toLiteral &
          (if kept.gloss.len > 0: " " & kept.gloss.toLiteral else: "") &
          kept.confidence.toPercent & ")"
    result.add ")\n"


func toNif*(index: Index): string = index.resources.toNif
  ## Spell index as text of its file.


func isKept(module: ModuleNif, k: int): bool =
  ## Test node at place has shape of tag: tanru, then gloss or none, then percent or none.
  ##   Reader of index finds gloss and percent again, by kind of each field.
  ##     Rejected: record of fields that this routine gives, as JavaScript copies each text of it.
  ##       Page then takes index of 200 things with 5% more words (`tests/costs_page.nim`).
  let fields = module.children(k)  # Only compound has any, so count tells its kind too.
  if not module.isNamed(k, TAG_KEPT) or fields.len notin 1..3 or
      not module.isLiteral(fields[0]): return false
  let
    is_glossed = fields.len > 1 and module.isLiteral(fields[1])
    at_percent = if is_glossed: 2 else: 1
  if is_glossed and module.text(fields[1]).len == 0: return false
  fields.len == at_percent or (fields.len == at_percent + 1 and module.isPercent(fields[^1]))


func isResource(module: ModuleNif, k: int): bool =
  ## Test node at place has shape of resource: name, then nodes of tag.
  let parts = module.children(k)  # Only compound has any, so count tells its kind too.
  if not module.isNamed(k, TAG_RESOURCE) or parts.len == 0 or not module.isLiteral(parts[0]):
    return false
  for part in parts[1..^1]:
    if not module.isKept(part): return false
  true


func readIndexNif(text: string): Loaded =
  ## Read NIF as index; refuse whole text at first node that is no resource, or is out of order.
  func refuse(problem, offending: string): Loaded =
    ## Build outcome of text refused, naming what is at fault.
    Loaded(is_loaded: false, problem: problem & "; got `" & offending.toPrintable(RUNES_SHOWN) &
        "`.")

  let read = text.readNodes
  if not read.is_read: return Loaded(is_loaded: false, problem: read.problem)
  var index: Index
  template module: untyped = read.module
    ## Alias text and its nodes, since `let` copies each node in JS.
  for k, place in read.places:
    if not module.isResource(place):
      return Loaded(is_loaded: false, problem: "Node should be `" & FORM_RESOURCE &
          "`, gloss of some text and percent in 1..99 where given; got node `" & $(k + 1) & "`.")
    let
      parts = module.children(place)
      name = module.text(parts[0])
    if not name.isNameValid: return refuse("Name should hold text, and no tab or line break", name)
    if index.resources.len > 0 and index.resources[^1].name >= name:
      return refuse("Names should be distinct and sorted", name)
    if parts.len == 1: return refuse("Resource should hold at least one tag", name)
    var kept: seq[TagKept]
    for part in parts[1..^1]:
      let
        fields = module.children(part)
        tanru = module.text(fields[0])
        tag = tanru.readTanru
      if tag.isNone: return refuse("Tag should be gismu of list joined by `+`", tanru)
      let
        is_sure = fields.len > 1 and module.isPercent(fields[^1])
        is_glossed = fields.len > 1 and module.isLiteral(fields[1])
      kept.add TagKept(
        tag: tag.get,
        gloss: if is_glossed: module.text(fields[1]) else: "",
        confidence: if is_sure: some(module.nodes[fields[^1]].number) else: none(int),
      )
    index.addTagsKept(name, kept)
  Loaded(is_loaded: true, index: index)


func readIndex*(text: string): Loaded =
  ## Read text of index file: NIF, or form before it, which its first line tells.
  let line = text.split({'\r', '\n'}, maxsplit = 1)[0]  # first alone, so no line is copied
  if line in HEADERS_INDEX_TAB: text.readIndexTab
  elif text.startsWith(VERSION): text.readIndexNif
  else: Loaded(is_loaded: false, line: some(1), problem: "Index should open with `" & VERSION &
      "`, or with `" & HEADERS_INDEX_TAB[0] & "` as before NIF; got `" & line & "`.")
