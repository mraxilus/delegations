## Hold that each text that other one took place of comes back.
##   `tests/browser/suite_page.nim` holds that page gives them to person.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, sequtils, unittest]

import ../../app/asides


const COUNT_TRIALS = 500  ## Count runs of random acts, of 20 each, over four texts and empty one.



suite "Internal: Asides":
  test "last text comes back first, and going on comes round to each":
    var asides: Asides
    asides.setAside("a", next = "b")
    asides.setAside("b", next = "")
    asides.setAside("", next = "c")
    check asides.len == 2
    var
      text = "c"
      seen: seq[string]
    for _ in 1..6:
      text = asides.takeBack(text)
      seen.add text
    check seen == @["b", "a", "c", "b", "a", "c"]


  test "no text that stood goes, whatever person does":
    var random = initRand(2)
    for _ in 1..COUNT_TRIALS:
      var
        asides: Asides
        (text, written) = ("", newSeq[string]())
      for _ in 1..20:
        if random.rand(1) == 0 and asides.len > 0: text = asides.takeBack(text)
        else:
          let next = random.sample(["", "a", "b", "c", "d"])
          asides.setAside(text, next)
          text = next
        if text.len > 0: written.add text

      # Go round texts once: each one that ever stood comes, and none comes twice.
      let count = asides.len
      var seen = if text.len > 0: @[text] else: @[]
      for _ in 1..count:
        text = asides.takeBack(text)
        seen.add text
      check seen.len == seen.deduplicate.len
      for one in written.deduplicate: check one in seen
