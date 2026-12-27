## Hold that leaves read back whole from their NIF, through reader of parser.
##   Reader of parser follows specification of NIF, and never asks this writer.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, sugar, unittest]

import ricysoho
import ../../src/tsicrepu
import ./[speaker, words]


func toLeaf(module: ModuleNif, k: int): Leaf =
  ## Read node `k` of NIF as leaf, by shape that header of `nif.nim` gives.
  let parts = module.children(k)
  result = Leaf(
    kind: KindLeaf(LUT_TAG_BY_KIND.find(module.text(k))),
    letters: module.text(parts[2]).replace('h', '\''),
    start: module.nodes[parts[0]].number,
    finish: module.nodes[parts[1]].number,
    time_start: Moment(module.nodes[parts[3]].number),
    time_finish: Moment(module.nodes[parts[4]].number),
  )

  # Read stress, and chance of each reason, which stand after times.
  for part in parts[5..^1]:
    let percent = Percent(module.nodes[module.children(part)[0]].number)
    if module.isNamed(part, TAG_STRESS): result.stress = some(percent)
    else: result.chances[Reason(LUT_TAG_BY_REASON.find(module.text(part)))] = percent



suite "Internal: NIF":
  test "Each kind of leaf takes its line":
    var speech = "mi,kl?ma".toHeards
    speech[4].stress = some(Percent(40))  # Unclear vowel shows its stress too.
    check speech.toLeaves.toNif == HEADER & """
(slaka 0 2 "mi" 0 200 (basna 0))
(claxu 3 6 "kl?" 200 500 (basna 40) (savru 60) (smaji 35) (cirko 5))
(slaka 7 9 "ma" 500 700 (basna 0))
(denpa 9 10 "." 700 700)
"""
    check "ko'A".toHeards.toLeaves.toNif.contains("(slaka 2 4 \"hA\" 200 400 (basna 100))")


  test "Leaves of random speech read back whole":
    for speech in speechesRandom():
      let
        leaves = speech.toLeaves
        module = leaves.toNif.readModule
        roots = module.roots.filterIt(not module.text(it).startsWith("."))
      check roots.mapIt(module.toLeaf(it)) == leaves


  test "Parser reads same leaves, each with its times, its stress and its reasons":
    for speech in speechesRandom():
      let leaves = speech.toLeaves
      for (read, leaf) in zip(leaves.toNif.toLeaves, leaves):
        check $read.kind == LUT_TAG_BY_KIND[leaf.kind]
        check (read.start, read.finish, read.letters) == (leaf.start, leaf.finish, leaf.letters)
        check int(read.time_start) == int(leaf.time_start)
        check int(read.time_finish) == int(leaf.time_finish)
        check read.stress.map((x) => int(x)) == leaf.stress.map((x) => int(x))
        check read.reasons.len == leaf.chances.countIt(it > 0)
        for (name, percent) in read.reasons:
          check percent == leaf.chances[Reason(LUT_TAG_BY_REASON.find(name))]
      check leaves.toNif.toLeaves.len == leaves.len


  test "Each reason has its own gismu":
    for (reason, tag) in {
      Reason.Blend: "jbini",  # Stands between two sounds.
      Reason.Cut: "cirko",  # Lost part of its audio.
      Reason.Foreign: "fange",  # Is alien to lojban.
      Reason.Noise: "savru",  # Is hidden by noise.
      Reason.Quiet: "smaji",  # Is quiet.
    }:
      var chances: Chances
      chances[reason] = 100
      let leaf = Leaf(kind: KindLeaf.Missing, letters: "?", finish: 1, chances: chances)
      check leaf.toNif == "(claxu 0 1 \"?\" 0 0 (" & tag & " 100))\n"
      check tag in GISMU


  test "Each other tag is gismu too, and no two are same":
    let tags = @LUT_TAG_BY_KIND & @LUT_TAG_BY_REASON & @[TAG_STRESS]
    for tag in tags: check tag in GISMU
    check tags.deduplicate.len == tags.len


  test "Bytes of leaf hold its letters in text":
    for speech in speechesRandom():
      let
        leaves = speech.toLeaves
        text = leaves.toText
      for leaf in leaves: check text[leaf.start..<leaf.finish] == leaf.letters


  test "Text of leaves given in two parts is text of all":
    var state = initRand(0)
    for speech in speechesRandom():
      let
        leaves = speech.toLeaves
        first = leaves[0..<state.rand(leaves.len)]
        text = first.toText
      check text & leaves[first.len..^1].toText(text.len) == leaves.toText
