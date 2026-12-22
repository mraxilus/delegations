## Hold that leaves read back whole from their NIF, through reader of parser.
##   Reader of parser follows specification of NIF, and never asks this writer.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils, unittest]

import ricysoho
import ../../src/tsicrepu
import ./speaker


func toLeaf(node: NodeNif): Leaf =
  ## Read one node of NIF as leaf, by shape that header of `nif.nim` gives.
  Leaf(
    kind: KindLeaf(LUT_TAG_BY_KIND.find(node.text)),
    letters: node.children[2].text.replace('h', '\''),
    start: node.children[0].number,
    finish: node.children[1].number,
    time_start: Moment(node.children[3].number),
    time_finish: Moment(node.children[4].number),
    chances: block:
      var chances: Chances
      for child in node.children[5..^1]:
        chances[parseEnum[Reason](child.text)] = Percent(child.children[0].number)
      chances
  )



suite "Internal: NIF":
  test "Each kind of leaf takes its line":
    let nif = "mi,kl?ma".toHeards.toLeaves.toNif
    check nif == HEADER & """
(slaka 0 2 "mi" 0 200)
(claxu 3 6 "kl?" 200 500 (Noise 60) (Quiet 35) (Cut 5))
(slaka 7 9 "ma" 500 700)
(denpa 9 10 "." 700 700)
"""
    check "ko'A".toHeards.toLeaves.toNif.contains("(slaka 2 4 \"hA\" 200 400)")


  test "Leaves of random speech read back whole":
    for speech in speechesRandom():
      let
        leaves = speech.toLeaves
        nodes = leaves.toNif.readModule.filterIt(not it.text.startsWith("."))
      check nodes.map(toLeaf) == leaves


  test "Bytes of leaf hold its letters in text":
    for speech in speechesRandom():
      let
        leaves = speech.toLeaves
        text = leaves.toText
      for leaf in leaves: check text[leaf.start..<leaf.finish] == leaf.letters
