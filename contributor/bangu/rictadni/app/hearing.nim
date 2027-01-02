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
##   | `take two`            | presses that one of question, or else of list in front    |
##   | `keep it`, `drop it`  | keeps tag that card reads on thing, or drops it           |
##   | `close`               | closes what stands on top                                 |
##   | `press …`, `open …`   | presses button of that name, or does act of it            |
##   | `stop`                | stops to hear                                             |
##   |-----------------------|-----------------------------------------------------------|
##
##   Speech of browser writes one sound in many ways, as `take to` for `take two`.
##   People say `please`, and `the` before name, so neither one counts, but in words for text.
##   Module touches no element of page, so suite holds it with no browser.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]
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
    "scratch that": Asked.Scratch,
    "done": Asked.Done, "finish": Asked.Done, "stop writing": Asked.Done,
    "next": Asked.Next, "previous": Asked.Previous,
    "take": Asked.Take, "take it": Asked.Take, "okay": Asked.Take, "ok": Asked.Take,
    "keep it": Asked.Keep, "tag it": Asked.Keep, "drop it": Asked.Drop, "remove it": Asked.Drop,
    "close": Asked.Close, "close it": Asked.Close, "close menu": Asked.Close,
    "close card": Asked.Close, "cancel": Asked.Close, "leave": Asked.Close,
    "never mind": Asked.Close,
    "stop": Asked.Stop, "stop listening": Asked.Stop,
  }
    ## Hold words that work page, those of signals of `tailor` where both have one.
    ##   Word that person says by chance, as `okay`, does something only where page asks.
  ASKED_WRITING = {Asked.Done, Asked.Scratch, Asked.Stop}
    ## Hold what words still ask while person writes; each other line is words of text then.
  NAMES_TAKING = ["take", "number", "pick"]  ## Hold words that open place in list.
  NAMES_OPENING = ["open", "show", "press", "click", "choose"]
    ## Hold words that person says before name of button or act.
  ARTICLES = ["the", "a", "an"]  ## Hold words that change no name, whether page or person has them.
  COURTESY = "please"  ## Hold word that asks for nothing at either end of line.
  NAMES_PLACE = [
    @["1", "one", "won", "first"], @["2", "two", "to", "too", "second"], @["3", "three", "third"],
    @["4", "four", "for", "fourth"], @["5", "five", "fifth"], @["6", "six", "sixth"],
    @["7", "seven", "seventh"], @["8", "eight", "ate", "eighth"], @["9", "nine", "ninth"],
    @["10", "ten", "tenth"],
  ]
    ## Hold each way that speech writes place in list; number past ten goes by its digits.


iterator wordsSaid(text: string): string =
  ## Give each word of text in small letters, with no mark but apostrophe, as person says it.
  ##   Apostrophe of lojban is one letter, whether speech writes it straight or curved.
  var word = ""
  for rune in text.runes:
    let letter = if rune == Rune(0x2019): "'" else: rune.toLower.toUTF8
    if rune.isAlpha or letter[0] in Digits + {'\''}: word.add letter
    elif word.len > 0:
      yield word
      word = ""
  if word.len > 0: yield word


func toWords*(text: string): seq[string] =
  ## List words of text as person says them.
  for word in text.wordsSaid: result.add word


func toPlace(word: string): Option[int] =
  ## Read place in list, from 0; `none` where word names none.
  for at, names in NAMES_PLACE:
    if word in names: return some(int(at))
  if word.len in 2..3 and word.allCharsInSet(Digits) and word[0] != '0':
    return some(parseInt(word) - 1)


func toPlace(words: openArray[string]): Option[int] =
  ## Read place out of whole line, as `take two`, `take number two` or `take the second one`.
  if words.len == 0 or words[0] notin NAMES_TAKING: return
  var named = words.filterIt(it notin NAMES_TAKING)
  if named.len == 2 and named[1] == "one": named.setLen 1
  if named.len == 1: result = named[0].toPlace


func bare(line: string): string =
  ## Give line with no mark at its end, and with no courtesy at either end, unless it is all.
  const marks = Whitespace + MARKS_CLOSING
  result = line.strip(leading = false, chars = marks).strip
  for is_front in [true, false]:
    let (words, lower) = (result.toWords, result.toLowerAscii)
    if words.len < 2: return
    if is_front and words[0] == COURTESY and lower.startsWith(COURTESY):
      result = result[COURTESY.len..^1].strip(chars = marks)
    elif not is_front and words[^1] == COURTESY and lower.endsWith(COURTESY):
      result.setLen result.len - COURTESY.len
      result = result.strip(chars = marks)


func toHeard*(text: string, is_writing: bool): Heard =
  ## Read what person said; while they write, each line but those that end it is words of text.
  let
    line = text.bare
    words = line.toWords.filterIt(it != "the")
  for (said, asked) in LUT_ASKED_BY_WORDS:
    if said.splitWhitespace == words and (not is_writing or asked in ASKED_WRITING):
      return Heard(asked: asked)
  if is_writing: return Heard(asked: Asked.Write, words: text.strip)
  if words.len > 0 and words[0] == "write":
    let written = text[text.toLowerAscii.find("write") + "write".len .. ^1]
    return Heard(asked: Asked.Write,
        words: written.strip(trailing = false, chars = Whitespace + MARKS_CLOSING).strip)
  let place = words.toPlace
  if place.isSome: Heard(asked: Asked.Take, at: place)
  else: Heard(asked: Asked.Line, words: line)


func withoutArticles(words: openArray[string]): seq[string] =
  ## List words but each article, since person says `open the menu` for button `Menu`.
  words.filterIt(it notin ARTICLES)


func toOpened*(words: openArray[string]): seq[string] =
  ## List words that follow one that opens, as `menu` in `open the menu`; none where line has none.
  if words.len > 1 and words[0] in NAMES_OPENING: result = words[1..^1].withoutArticles


func isNaming*(words: openArray[string]; name: string; is_whole: bool): bool =
  ## Tell whether words are name of control as person reads it, or open it where part is enough.
  ##   Article counts in neither one.
  ##   First other word ends it, since page asks that of each thing of long index.
  let said = words.withoutArticles
  var at = 0
  for word in name.wordsSaid:
    if word in ARTICLES: continue
    if at == said.len: return at > 0 and not is_whole
    if word != said[at]: return false
    inc at
  at > 0 and at == said.len
