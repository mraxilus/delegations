## Read what person says aloud: which words name control or line, and which ones work page itself.
##   Line of menu stays line, so voice reaches each act and setting of table (`lines.nim`).
##   Few words beside it name no act, and stand here alone:
##
##   |-----------------------|-----------------------------------------------------------|
##   | Person says           | Page does                                                 |
##   |-----------------------|-----------------------------------------------------------|
##   | `write …`             | adds words to text, and each later line until `done`      |
##   | `scratch that`        | takes last line of text back                              |
##   | `next`, `previous`    | chooses other row of menu, which opens for it             |
##   | `take`                | presses row that menu has chosen                          |
##   | `take two`            | presses that one of list in front                         |
##   | `keep it`, `drop it`  | keeps tag that card reads on thing, or drops it           |
##   | `close`               | closes what stands on top                                 |
##   | `stop`                | stops to hear                                             |
##   |-----------------------|-----------------------------------------------------------|
##
##   Speech of browser writes one sound in many ways, as `take to` for `take two`.
##   Module touches no element of page, so suite holds it with no browser.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, strutils]
from std/unicode import Rune, `==`, isAlpha, runes, toLower, toUTF8


type
  Asked* {.pure.} = enum  ## Define what words ask of page.
    Line, Write, Scratch, Done, Next, Previous, Take, Keep, Drop, Close, Stop

  Heard* = object  ## Define what person said.
    asked*: Asked
    words*: string  ## Hold line, or words for text, as speech wrote them.
    at*: Option[int]  ## Hold place in list that person named, from 0.

const
  MARKS_CLOSING = {'.', ',', '?', '!', ';', ':'}  ## Hold marks that speech writes at end of line.
  LUT_ASKED_BY_WORDS = {
    "scratch that": Asked.Scratch, "done": Asked.Done, "finish": Asked.Done, "stop writing": Asked.Done,
    "next": Asked.Next, "previous": Asked.Previous,
    "take": Asked.Take, "take it": Asked.Take, "okay": Asked.Take, "ok": Asked.Take,
    "keep it": Asked.Keep, "tag it": Asked.Keep, "drop it": Asked.Drop, "remove it": Asked.Drop,
    "close": Asked.Close, "cancel": Asked.Close, "leave": Asked.Close, "never mind": Asked.Close,
    "stop": Asked.Stop, "stop listening": Asked.Stop,
  }
    ## Hold words that work page, those of signals of `tailor` where both have one.
    ##   Word that person says by chance, as `okay`, does something only where page asks.
  ASKED_WRITING = {Asked.Done, Asked.Scratch, Asked.Stop}
    ## Hold what words still ask while person writes; each other line is words of text then.
  NAMES_TAKING = ["take", "number", "pick"]  ## Hold words that open place in list.
  NAMES_PLACE = [
    @["1", "one", "won", "first"], @["2", "two", "to", "too", "second"], @["3", "three", "third"],
    @["4", "four", "for", "fourth"], @["5", "five", "fifth"], @["6", "six", "sixth"],
    @["7", "seven", "seventh"], @["8", "eight", "ate", "eighth"], @["9", "nine", "ninth"],
  ]
    ## Hold each way that speech writes place in list; number past nine goes by its digits.


func toWords*(text: string): seq[string] =
  ## List words of text in small letters, with no mark but apostrophe, as person says them.
  ##   Apostrophe of lojban is one letter, whether speech writes it straight or curved.
  var word = ""
  for rune in (text & " ").runes:
    let letter = if rune == Rune(0x2019): "'" else: rune.toLower.toUTF8
    if rune.isAlpha or letter[0] in Digits + {'\''}: word.add letter
    elif word.len > 0:
      result.add word
      word = ""


func toPlace(word: string): Option[int] =
  ## Read place in list, from 0; `none` where word names none.
  for at, names in NAMES_PLACE:
    if word in names: return some(int(at))
  if word.len in 2..3 and word.allCharsInSet(Digits) and word[0] != '0':
    return some(parseInt(word) - 1)


func toHeard*(text: string, is_writing: bool): Heard =
  ## Read what person said; while they write, each line but those that end it is words of text.
  let
    line = text.strip(leading = false, chars = Whitespace + MARKS_CLOSING).strip
    words = line.toWords
  result = Heard(asked: if is_writing: Asked.Write else: Asked.Line, words: line)
  for (said, asked) in LUT_ASKED_BY_WORDS:
    if said.splitWhitespace == words and (not is_writing or asked in ASKED_WRITING):
      return Heard(asked: asked)
  if is_writing: return Heard(asked: Asked.Write, words: text.strip)
  if words.len > 0 and words[0] == "write":
    return Heard(asked: Asked.Write, words: text.strip[5..^1].strip(chars = Whitespace + {','}))
  if words.len == 2 and words[0] in NAMES_TAKING and words[1].toPlace.isSome:
    return Heard(asked: Asked.Take, at: words[1].toPlace)


func isNaming*(words: openArray[string]; name: string; is_whole: bool): bool =
  ## Tell whether words are name of control as person reads it, or open it where part is enough.
  let named = name.toWords
  if words.len == 0 or named.len < words.len: return
  (named.len == words.len or not is_whole) and named[0..<words.len] == @words
