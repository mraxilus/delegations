## Hold texts that other ones took place of, so nobody loses what they wrote.
##   Last one comes back first, and text that stands then goes behind each other one.
##     So person who goes on comes round to each text, and none is lost.
##   Cost: page forgets them at its end.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils]


type Asides* = object  ## Define texts that stand aside, each once, last one at end.
  texts: seq[string]


func len*(asides: Asides): int = asides.texts.len
  ## Count texts that stand aside.


func setAside*(asides: var Asides; text, next: string) =
  ## Hold text that next one takes place of; empty one is none, and next one stands aside no more.
  asides.texts.keepItIf(it notin [text, next])
  if text.strip.len > 0 and text != next: asides.texts.add text


func takeBack*(asides: var Asides, text: string): string =
  ## Give last text of those aside, and hold text that stood behind each other one.
  ##   Caller asks only where one stands aside.
  result = asides.texts.pop
  asides.texts.keepItIf(it != text)
  if text.strip.len > 0: asides.texts.insert(text, 0)
