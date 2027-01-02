## cipra lo du'u no selci'a cu fanmo le samtci ki'u lo nu lo gensu'a poi selvau lo gensu'a cu dukse
##   .i ro samtci poi cadzu lo tricu cu gunka pa selci'a poi du le jimte
##   .i le selci'a poi zmadu ri cu se to'e curmi bu'u le stuzi be le pamoi pagbu poi dukse
##   .i le cipra poi selzba ta'i lo nu na sutra cu cipra ji'a lo sorcu
##   .i ki'u bo ri cu sisti bu'u 2000 nu pilno to `nimCallDepthLimit` toi

{.experimental: "strictFuncs".}

import std/[options, strutils, unittest]

import ../../src/browser/tree
import ../../src/ricysoho/[grammar, layers, live, merge, nif, places, prose]


const  # lo stodi pe le cipra pe lo jimte
  SENTENCE = "mi klama "
  PARAGRAPH = "ni'o mi klama "
  LEVELS_READ = 900
    ## lo klani be lo jgena poi ro ke'a cu vasru le bavla'i ne'i lo tricu poi traji lo ka condi gi'e
    ##     se tcidu to `LEVELS_MOST` pe `grammar.nim` toi
  COUNT_PARAGRAPHS_READ = 876
    ## lo te kancu be lo ju'agri poi se lidne lo jufra ku'o ne'i lo selci'a poi du le jimte
  COUNT_PARAGRAPHS_BEFORE = 300
    ## lo te kancu be lo ju'agri poi lidne lo pagbu poi dukse
    ##   .i le mulno tricu na dukse ki'u le te kancu
  DEEP = "ni'o lo " & "nu ".repeat(28) & "klama"
    ## lo ju'agri poi dukse va'o lo nu ri se tcidu ta'i lo nu sepli
  NESTED = "le nu mi klama "  ## lo mintu gensu'a poi selvau lo mintu gensu'a
  COUNT_NESTED_DEEP = 40  ## lo te kancu be lo nu `NESTED` cu rapli ne'i lo pagbu poi dukse
  COUNT_LAHES_DEEP = 68
    ## lo te kancu be lo me zo la'e poi lamji gi'e dukse ki'u lo nu lo kutpoi cu jmina lo jvasni
  START_LAHES_DEEP = 343
    ## lo stuzi be lo valsi poi le pamoi kutpoi poi dukse cu cfari bu'u ke'a
    ##   .i le stuzi cu mintu ca `3b713324` noi cuxna ro kutpoi ca lo nu gunka
  COUNT_LISTED = 2200
    ## lo te kancu be lo cmavo be `PA` be'o poi zmadu lo klani be lo nu pilno
    ##   .i ro da poi cmavo cu cmima pa liste
  COUNT_TUHES_READ = 125
    ## lo te kancu be lo me zo tu'e poi no zo tu'u cu fanmo ke'a ku'o ne'i lo selci'a poi jibni le
    ##     jimte
    ##   .i pa me zo tu'e cu jmina 7 jgena



func levels(node: Node): int =
  ## kancu lo jgena poi ro ke'a cu vasru le bavla'i
  if not node.is_terminal:
    for child in node.children: result = max(result, child.levels)
  inc result



suite "Internal: Depth":
  test "Text of many paragraphs reads in each reader up to its limit, past which it is refused":
    let
      text = SENTENCE & PARAGRAPH.repeat(COUNT_PARAGRAPHS_READ)
      strict = text.readText
    check strict.is_read and strict.tree.levels == LEVELS_READ  # `LEVELS_MOST`
    # ro samtci cu cadzu le tricu
    let
      marked = text.readTextMarked
      nif = marked.toNif
      merged = text.readTextParts.reading.toNifParts.mergeParts
    check strict.toNif == nif  # `D1 c` pe `#859`
    check merged.is_merged and merged.nif == nif  # le flalu pe `merge.nim`
    check marked.toLayers.bars.len > 0  # `LEVELS_MOST`
    check marked.toPlaces.len == COUNT_PARAGRAPHS_READ + 1  # `LEVELS_MOST`
    check nif.toParts.len > 0  # `LEVELS_MOST`
    # lo bavla'i ju'agri cu dukse
    let deep = (text & PARAGRAPH).readText
    check not deep.is_read and deep.refusal == RefusalText.Depth  # `LEVELS_MOST`
    check deep.start == text.len  # `LEVELS_MOST`
    var texts: TextsKept
    check texts.readText(text).is_read  # `LEVELS_MOST`
    let again = texts.readText(text & PARAGRAPH)
    check not again.is_read and again.refusal == RefusalText.Depth  # `LEVELS_MOST`
    check again.start == text.len  # `LEVELS_MOST`
    check (text & PARAGRAPH).readTextMarked.tree.stop.isSome  # `LEVELS_MOST`


  test "Part nested too deep is refused at its own place, however many paragraphs stand before it":
    let
      alone = DEEP.readText
      before = SENTENCE & PARAGRAPH.repeat(COUNT_PARAGRAPHS_BEFORE)
      whole = (before & DEEP).readText
    check not alone.is_read and alone.refusal == RefusalText.Depth  # `DEPTH_MOST`
    check not whole.is_read and whole.refusal == RefusalText.Depth  # `DEPTH_MOST`
    check whole.start == before.len + alone.start  # `DEPTH_MOST`


  test "Empty run counts toward depth of part, at first word whose empty run passes limit":
    # ro me zo la'e cu curmi lo nu claxu zo lu'u
    #   .i lo kutpoi cu jmina lo jvasni gi'e na se cuxna ca lo nu gunka to `LUT_EMPTY_BY_HEAD` toi
    let reading = ("la'e ".repeat(COUNT_LAHES_DEEP) & SENTENCE).readText
    check not reading.is_read and reading.refusal == RefusalText.Depth  # `DEPTH_MOST`
    check reading.start == START_LAHES_DEEP  # `DEPTH_MOST`


  test "Empty text after su reads as empty, though the part before su is nested too deep":
    # lo mulcmi poi stali cu ralte le stuzi poi le pu pagbu cu dukse bu'u ke'a
    let
      text = SENTENCE & NESTED.repeat(COUNT_NESTED_DEEP) & "su"
      parts = text.readTextParts.reading
      ending = parts.tree.children[^1]
    check parts.tree.children[0].stop.isSome  # `DEPTH_MOST`
    check ending.children.len > 0 and ending.stop.isNone  # `chooseTree`
    var live = initReaderLive()
    discard live.push(text)
    discard live.finish
    check live.toNif == parts.toNifParts  # le flalu pe le stedu be `live.nim`


  test "Open tu'e count toward depth of whole text, and parts that join nothing read":
    let
      text = "tu'e ".repeat(COUNT_TUHES_READ) & SENTENCE
      text_deep = "tu'e " & text
      (strict, strict_deep) = (text.readText, text_deep.readText)
    check strict.is_read and strict.tree.levels in LEVELS_READ - 6 .. LEVELS_READ  # `LEVELS_MOST`
    check not strict_deep.is_read and strict_deep.refusal == RefusalText.Depth  # `LEVELS_MOST`
    # no pagbu cu dukse ta'i lo nu sepli
    #   .i se ki'u bo `readTextParts` na sinxa pa srera
    check "srera" notin text_deep.readTextParts.reading.toNifParts  # `LEVELS_MOST`


  test "List longer than any depth reads, since shorter lists are chosen first":
    check ("li " & "pa ".repeat(COUNT_LISTED)).readText.is_read  # `SPAN_LISTED`
