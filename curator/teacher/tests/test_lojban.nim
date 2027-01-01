discard """
action: run
targets: "c"
cmd: "nim $target --hints:off -d:testing $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Hold that parser of Lojban reads each text of page in that language (XIII.10).
##   Parser tells grammar alone, so wrong meaning passes, and skilled reader still has to judge it.
##   Page writes count as `Topic: value` and joins such pairs by dot, which is no Lojban.
##     So each topic, and each value that is words, stands for itself here.
##   Suite alone imports parser, since program of curator project takes none from there (#2153).
##   Cost: routine that takes value stands here by hand, so new one needs its line.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils, unittest]

import pkg/ricysoho/prose

import ../app/shown
import ../src/works


const
  JBO = Language.Lojban
  NAMES = {Message.Title, Message.NameRepository, Message.NameDomain, Message.NameProject}
    ## List messages that name page and its place, which stay as they are in each language.
  WORDS_SAID = "xruti"  ## Stand for words that page puts into sentence.
  COUNTS = [0, 1, 2, 1_234]
  PIECES_READ = 140  ## Hold fewest pieces that parser should read, so that filter drops few texts.


func pieces(text: string): seq[string] =
  ## Split text at marks that page writes between topics and values, and keep words of Lojban.
  ##   Figure, unit, file name and mark of axis open with no small letter, and ordinal does.
  for pair in text.split(" · "):
    for piece in pair.split(": "):
      if piece.len > 0 and (piece[0] in {'a'..'z'} or "moi " in piece): result.add piece


proc textsShown(): seq[string] =
  ## Give each text that page can show in Lojban.
  for message in Message:
    if message notin NAMES: result.add message.words(JBO)
  for language in Language: result.add language.nameShown
  for count in COUNTS:
    for work in WorkDrawn: result.add JBO.viewShown(count + 1, work, 0.255, count)
    result.add @[
      JBO.arraysShown(count, count),
      JBO.copiesShown(count, count),
      JBO.elementsShown(count),
      JBO.fewShown(count),
      JBO.imageShown(count),
      JBO.plantedShown(count),
      JBO.removalShown(count + 1),
      JBO.runsShown(count),
      JBO.sizesShown(count),
      JBO.slowShown(1.5, count),
      JBO.spanShown(count),
      JBO.windowShown(Work.Julia, count, none(float)),
    ]
  result.add @[
    JBO.axisShown(50),
    JBO.budgetShown(8.3),
    JBO.choicesShown(WORDS_SAID, [WORDS_SAID]),
    JBO.figuresShown(16.7, 1.5, 8.3),
    JBO.givenShown("Lace.png"),
    JBO.idleShown(WORDS_SAID),
    JBO.keyShown("Ctrl+Z", WORDS_SAID),
    JBO.offerShown(WORDS_SAID),
    JBO.pressShown(WORDS_SAID),
    JBO.problemShown(2, WORDS_SAID),
    JBO.splitShown([(name: WORDS_SAID, milliseconds: 1.5)], 8.3),
    JBO.whichShown([WORDS_SAID]),
    JBO.windowShown(Work.Lace, 1, some(1.5)),
  ]



suite "Lojban":
  test "parser reads each text of page":
    let pieces = textsShown().map(pieces).concat.deduplicate.filterIt(it != "English")
    for piece in pieces:
      checkpoint "Text `" & piece & "`."
      check piece.readText.is_read
    check pieces.len >= PIECES_READ


  test "parser refuses text that breaks grammar":
    for text in ["se catlu 2", "linji 2", "le papri cu", "cnino papri dacti be"]:
      check not text.readText.is_read
