## Find setting by word of its name, so that line needs no whole name: `blur` for its long one.
##   Tailor reads each whole name itself, and asks this module for words that none of them holds.
##   Word that stands in names of several settings fits each one, and page then asks which.

{.experimental: "strictFuncs".}

import std/[options, sequtils]

import pkg/tailor/lines

import ./settings


const PHRASES = settings.phrases(KEPT_FIRST)
  ## Hold words that name each setting and value, worked out as page is built.
  ##   Table is all that they follow from, and tailor would derive them again for each line.


func phrases*(kept: Kept): seq[Phrase[Setting]] = PHRASES
  ## Give those words, in place of routine by which tailor derives them.


func isNamed(setting: Setting, word: string): bool =
  ## Tell whether word stands in name of setting, in any language.
  setting.described.shown.anyIt(word in it.toWords)


func sought*(kept: Kept, action: Option[Setting], words: seq[string]): Sought[Setting] =
  ## Give setting whose name holds each word, or those that do; words that lead nowhere are missed.
  ##   `action` is setting that line names, or one that took last value and waits for next one.
  ##     Word of its own name says nothing new, and word of other name leads there.
  var fitting = Setting.toSeq
  for word in words:
    let named = fitting.filterIt(it.isNamed(word))
    if named.len > 0: fitting = named
    else: result.missed.add word
  if result.missed.len == words.len or (action.isSome and action.get in fitting): return
  if fitting.len == 1: result.action = some(fitting[0])
  else: result.between = fitting
