## Find words that page shows and no table holds, by page in false language (XIII.9).
##   Page comes from build under `-d:pga_benchmark.words_long` (`words.nim`). There each message
##     stands in brackets, and each datum between marks that draw nothing. So word outside both is
##     literal that some renderer shows.
##   Reads text of page in order, tags apart, since message can hold markup, as link. Reads value
##     of each attribute that person reads too, each on its own.
##   Letter is character of any script, so word past ASCII is found too.
##   Element of code holds names alone, so it passes. Library map passes as well: suites hold each
##     text of it to tokens, notation and names of code.
##   Style and script show nothing by themselves. Walker of map takes its words at compile time, and
##     `drive` reads none of them here.
##   Rejected: check of source. Page code joins tags and words in one literal, and class of style
##     reads there as word does.
##   Cost: second build of every page, in `drive` alone.
##   Cost: literal of one letter passes, and so does literal inside message or datum.

{.experimental: "strictFuncs".}

import std/strutils
from std/unicode import Rune, `$`, isAlpha, runeAt, size

import ../guard
import ./words


const
  ATTRIBUTES_SHOWN* = ["alt", "aria-label", "data-words", "placeholder", "title"]
    ## List attributes whose value person reads; style draws `data-words`.
  ELEMENTS_CODE = ["code", "pre class=\"code\"", "script", "style", "svg"]
    ## List openings of elements whose content is no word of page.
  LETTERS_WORD_MIN = 2  ## Count letters in row that make word, so `D` of `4D` makes none.
  LENGTH_CONTEXT = 48
    ## Bound count of bytes of text that finding quotes from word on.
    ##   Some eight words, enough to search table for, and finding stays on one line (intended).


type Reading = object  ## Define where reading of text stands: how deep in message and in datum.
  message, datum: int


func decoded(text: string): string =
  ## Resolve numeric character references, since built page spells each character past ASCII so.
  var at = 0
  while at < text.len:
    let
      opening = text.find("&#", at)
      closing = if opening < 0: -1 else: text.find(';', opening)
    if closing < 0: break
    let digits = text[opening+2..<closing]
    result.add text[at..<opening]
    if digits.len > 0 and digits.allCharsInSet(Digits): result.add $Rune(parseInt(digits))
    else: result.add text[opening..closing]
    at = closing + 1
  result.add text[at .. ^1]


func quoted(text: string, first: int): string =
  ## Quote text from byte on, up to `LENGTH_CONTEXT` bytes, and end it on whole character.
  var last = min(text.len, first + LENGTH_CONTEXT)
  while last < text.len and (uint8(text[last]) and 0xC0) == 0x80: dec last
  text[first..<last].strip


func literals(text: string; reading: var Reading): seq[string] =
  ## Read runs of words of text that stand outside each message and each datum.
  ##   Each run is quoted from its first word on, up to `LENGTH_CONTEXT` bytes.
  var
    at = 0
    first = 0
    count_letters = 0
    is_reported = false
  while at < text.len:
    var is_mark = true
    if text.continuesWith(MARK_MESSAGE_OPEN, at):
      inc reading.message
      at += MARK_MESSAGE_OPEN.len
    elif text.continuesWith(MARK_MESSAGE_CLOSE, at):
      dec reading.message
      at += MARK_MESSAGE_CLOSE.len
    elif text.continuesWith(MARK_DATA_OPEN, at):
      inc reading.datum
      at += MARK_DATA_OPEN.len
    elif text.continuesWith(MARK_DATA_CLOSE, at):
      dec reading.datum
      at += MARK_DATA_CLOSE.len
    else: is_mark = false
    if is_mark:
      (count_letters, is_reported) = (0, false)
      continue
    if text[at] == '&':  # Named reference, as `&amp;`, spells sign and no word.
      let closing = text.find(';', at)
      if closing > at and text[at+1..<closing].allCharsInSet(Letters):
        at = closing + 1
        count_letters = 0
        continue
    let rune = text.runeAt(at)
    if not rune.isAlpha: count_letters = 0
    else:
      if count_letters == 0: first = at
      inc count_letters
    if count_letters == LETTERS_WORD_MIN and not is_reported and reading == Reading():
      result.add quoted(text, first)
      is_reported = true
    at += rune.size


func valueShown(tag, attribute: string): string =
  ## Read value of attribute of tag; empty where absent.
  let at = tag.find(" " & attribute & "=\"")
  if at < 0: return ""
  let
    first = at + attribute.len + 3
    last = tag.find('"', first)
  if last < 0: "" else: tag[first..<last]


func checkWorded*(page, path: string): seq[Finding] =
  ## Name each word that page shows and no table holds.
  ##   Page is built in false language, and ends each message and datum it opens.
  var
    at = 0
    reading: Reading

  proc add(findings: var seq[Finding]; found: openArray[string]; place: string) =
    ## Turn each run of words into finding.
    for text in found:
      findings.add Finding(
        path: path,
        message: "Page shows words that no table holds, in " & place & "; add message to " &
            "`words.nim`, or mark datum by `toData`; got `" & text & "`.",
      )

  while at < page.len:
    let opening = page.find('<', at)
    if opening < 0: break
    result.add(literals(decoded(page[at..<opening]), reading), "text")
    if page.continuesWith("<!--", opening):
      let ending = page.find("-->", opening)
      at = if ending < 0: page.len else: ending + "-->".len
      continue
    let closing = page.find('>', opening)
    if closing < 0: break
    let tag = page[opening..closing]
    for attribute in ATTRIBUTES_SHOWN:
      var alone: Reading
      result.add(literals(decoded(tag.valueShown(attribute)), alone), "`" & attribute & "`")
    at = closing + 1
    for element in ELEMENTS_CODE:
      if not tag.startsWith("<" & element) or tag[element.len+1] in Letters: continue
      let ending = page.find("</" & element.split(' ')[0] & ">", at)
      if ending >= 0: at = ending
      break
  if reading != Reading():
    result.add Finding(
      path: path,
      message: "Page ends each message and each datum that it opens; got `" & $reading.message &
          "` messages and `" & $reading.datum & "` data open at its end.",
    )
