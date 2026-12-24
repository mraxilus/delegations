## Spell suggestions in NIF, and read them back: one form for tool, server and page.
##   Lojban projects share their trees in NIF, whose reader `ricysoho` exports.
##   So program that reads tree reads tags too, and page reads both, compiled to JavaScript.
##   NIF is text, so person reads it too.
##     Rejected: Protocol Buffers, whose Nim library compiles to no JavaScript.
##       Page would need `protobufjs`, and second reader beside this one.
##     Cost: no schema checks field, so laws of `test_nif.nim` hold shape (CONTRIBUTOR.md, Data).
##
##   |-----------------------------|---------------------------------------------------|
##   | NIF                         | Suggestion                                        |
##   |-----------------------------|---------------------------------------------------|
##   | `(stidi "cukta" "book" 80)` | gismu, its gloss, and its confidence in percent   |
##   | `(stidi "cukta" "book")`    | gismu whose confidence model gave not             |
##   |-----------------------------|---------------------------------------------------|
##
##   Tag of node is one gismu, as parser and `tsicrepu` name node that CLL gives no name.
##     `stidi` suggests.
##   `tsicrepu` writes each chance as whole percent too.
##   Header names format and its version, after version directive every NIF opens with.
##   Reader refuses whole text at first bad node, naming its number, as reader of index names line.
##     Writer that kept part would lose rest in silence.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import ricysoho

import ./suggestions


type SuggestionsRead* = object  ## Define outcome of reading suggestions as NIF.
  case is_read*: bool
  of true:
    suggestions*: seq[Suggestion]  ## Hold each suggestion, in order.
  of false:
    problem*: string  ## Tell what is wrong, with place of it where reader names one.

const  #  Fix header and tag of form.
  LANGUAGE = "rictadni-1"  ## Hold name and version of format, which directive `.lang` gives.
  HEADER_SUGGESTIONS* = VERSION & "\n(.lang \"" & LANGUAGE & "\")\n"
    ## Hold lines every text of suggestions opens with.
  TAG_SUGGESTION = "stidi"  ## Hold tag of node of one suggestion.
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


func toNif*(suggestions: openArray[Suggestion]): string =
  ## Spell suggestions as one text of NIF, one to line, in order.
  result = HEADER_SUGGESTIONS
  for suggestion in suggestions:
    result.add "(" & TAG_SUGGESTION & " " & ($suggestion.gismu).toLiteral & " " &
        suggestion.gloss.toLiteral
    if suggestion.confidence.isSome: result.add " " & $suggestion.confidence.get
    result.add ")\n"


func toSuggestion(node: NodeNif): Option[Suggestion] =
  ## Read node as suggestion; `none` where it is none, or its gismu or confidence breaks its rule.
  let parts = node.children
  if node.kind != KindNif.Compound or node.text != TAG_SUGGESTION or parts.len notin 2..3 or
      not parts[0..1].allIt(it.kind == KindNif.Literal): return
  let gismu = parts[0].text.word
  if gismu.isNone or gismu.get.kind != Kind.Gismu: return
  if parts.len == 2: return some(Suggestion(gismu: gismu.get, gloss: parts[1].text))
  if parts[2].kind != KindNif.Number or parts[2].number notin CONFIDENCES_READ: return
  some(Suggestion(gismu: gismu.get, gloss: parts[1].text, confidence: some(parts[2].number)))


func readSuggestions*(text: string): SuggestionsRead =
  ## Read NIF as suggestions, in order; refuse whole text at first node that is none.
  ##   Text that is no NIF gives reason of `readModule`, which names place in most cases.
  ##     Whole number past `int` names none, since `parseInt` raises there.
  let nodes =
    try: text.readModule
    except ValueError as error: return SuggestionsRead(is_read: false, problem:
        "Text should read as NIF; reader says `" & error.msg & "`.")
  if nodes.len < 2 or nodes[1].text != ".lang" or nodes[1].children.len != 1 or
      nodes[1].children[0].text != LANGUAGE:
    let found = if nodes.len > 1 and nodes[1].children.len > 0: nodes[1].children[0].text else: ""
    return SuggestionsRead(is_read: false, problem: "NIF should name its form as `" & LANGUAGE &
        "` in `.lang`; got `" & found.toPrintable(RUNES_SHOWN) & "`.")
  result = SuggestionsRead(is_read: true)
  for k in 2..<nodes.len:  # past two nodes of header
    let suggestion = nodes[k].toSuggestion
    if suggestion.isNone:
      return SuggestionsRead(is_read: false, problem: "Node should be `(" & TAG_SUGGESTION &
          " gismu gloss percent)`, percent in 1..99 where given; got node `" & $(k - 1) & "`.")
    result.suggestions.add suggestion.get
